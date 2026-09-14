import dotenv from 'dotenv';
import path from 'path';
import { fileURLToPath } from 'url';

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);
dotenv.config({ path: path.resolve(__dirname, '../.env') });

import assert from 'assert';
import axios from 'axios';
import express from 'express';
import http from 'http';
import jwt from 'jsonwebtoken';
import sequelize from '../config/database.js';
import { Roadmap, User } from '../models/index.js';
import aiRoutes from '../routes/ai_routes.js';

async function runRoadmapE2ETest() {
  console.log('🧪 Starting Live Gemini Roadmap & Phase Completion E2E Test...');
  let server;
  const cleanup = { userIds: [], roadmapIds: [] };

  try {
    await sequelize.authenticate();
    const suffix = Date.now();
    const user = await User.create({
      name: 'Roadmap Tester',
      email: `roadmap_tester_${suffix}@example.com`,
      password: 'hashedpassword',
      role: 'learner',
    });
    cleanup.userIds.push(user.id);

    const token = jwt.sign(
      { id: user.id, role: 'learner', email: user.email },
      process.env.JWT_SECRET || 'your-secret-key-change-in-production',
      { expiresIn: '1h', algorithm: 'HS256' }
    );

    const app = express();
    app.use(express.json());
    app.use('/v1/roadmap', aiRoutes);

    server = http.createServer(app);
    await new Promise((resolve) => server.listen(0, resolve));
    const port = server.address().port;
    const client = axios.create({
      baseURL: `http://127.0.0.1:${port}/v1/roadmap`,
      headers: { Authorization: `Bearer ${token}` },
      timeout: 60000,
    });

    // 1. Live Gemini roadmap generation
    console.log('\n--- 1. Calling POST /v1/roadmap/generate (Live Gemini API) ---');
    const genRes = await client.post('/generate', {
      goal: 'Flutter Mobile App Developer',
      currentLevel: 'Beginner',
      timeAvailableWeekly: 10,
    });
    assert.strictEqual(genRes.status, 200);
    assert.strictEqual(genRes.data.success, true);
    const roadmap = genRes.data.data;
    cleanup.roadmapIds.push(roadmap.id);

    assert.ok(roadmap.title && roadmap.title.length > 0, 'title present');
    assert.ok(Array.isArray(roadmap.phases) && roadmap.phases.length >= 2, 'phases generated');
    assert.strictEqual(roadmap.progressPercent, 0);
    assert.strictEqual(roadmap.phases[0].id, 1);
    assert.strictEqual(roadmap.phases[0].isCompleted, false);
    console.log(`✅ Generated roadmap "${roadmap.title}" with ${roadmap.phases.length} phases (${roadmap.totalWeeks} weeks)`);

    // 2. Get phase detail
    console.log('\n--- 2. Calling GET /v1/roadmap/phase/1 ---');
    const detailRes = await client.get('/phase/1');
    assert.strictEqual(detailRes.status, 200);
    assert.strictEqual(detailRes.data.data.id, 1);
    console.log(`✅ Phase 1 detail loaded: "${detailRes.data.data.title}"`);

    // 3. Complete Phase 1 and verify persistence + progressPercent
    console.log('\n--- 3. Calling PATCH /v1/roadmap/phase/1 (Complete Phase) ---');
    const compRes = await client.patch('/phase/1');
    assert.strictEqual(compRes.status, 200);
    assert.strictEqual(compRes.data.success, true);
    const expectedProgress = Math.round((1 / roadmap.phases.length) * 100);
    assert.strictEqual(compRes.data.progressPercent, expectedProgress);
    assert.strictEqual(compRes.data.data.progressPercent, expectedProgress);
    assert.strictEqual(compRes.data.data.completedCount, 1);
    console.log(`✅ Phase 1 marked complete. Returned progressPercent = ${expectedProgress}%`);

    // 4. Reload my-roadmap from DB to verify persistence
    console.log('\n--- 4. Calling GET /v1/roadmap/my-roadmap (Verify MySQL Persistence) ---');
    const myRes = await client.get('/my-roadmap');
    assert.strictEqual(myRes.status, 200);
    assert.strictEqual(myRes.data.data.progressPercent, expectedProgress);
    assert.strictEqual(myRes.data.data.phases[0].isCompleted, true);
    assert.ok(myRes.data.data.phases[0].completedAt, 'completedAt persisted');
    console.log(`✅ MySQL persisted phase 1 completion & progressPercent = ${myRes.data.data.progressPercent}%`);

    console.log('\n🎉 LIVE GEMINI ROADMAP & PHASE COMPLETION E2E TEST PASSED!');
  } finally {
    if (server) await new Promise((resolve) => server.close(resolve));
    try {
      if (cleanup.roadmapIds.length) {
        await Roadmap.destroy({ where: { id: cleanup.roadmapIds } });
      }
      if (cleanup.userIds.length) {
        await User.destroy({ where: { id: cleanup.userIds } });
      }
    } catch (_) {}
  }
}

runRoadmapE2ETest()
  .then(() => process.exit(0))
  .catch((err) => {
    console.error('❌ E2E Test failed:', err?.response?.data || err);
    process.exit(1);
  });
