import dotenv from 'dotenv';
dotenv.config();

import sequelize from '../config/database.js';
import { User, Expert } from '../models/index.js';
import expertRoutes from '../routes/expert_routes.js';
import jwt from 'jsonwebtoken';
import http from 'http';
import express from 'express';

async function runSkillsTests() {
  console.log('🧪 Starting Expert Skills API Verification Tests...');

  try {
    await sequelize.authenticate();
    console.log('✅ Database connected');

    // Find or create test expert user
    let user = await User.findOne({ where: { role: 'expert' } });
    if (!user) {
      user = await User.create({
        name: 'Test Expert Mentor',
        email: 'testexpert_skills@example.com',
        password: 'hashedpassword123',
        role: 'expert'
      });
    }

    const token = jwt.sign(
      { id: user.id, email: user.email, role: 'expert' },
      process.env.JWT_SECRET || 'test_jwt_secret',
      { expiresIn: '1h' }
    );

    const app = express();
    app.use(express.json());
    app.use('/v1/experts', expertRoutes);

    const server = http.createServer(app);
    await new Promise((resolve) => server.listen(0, resolve));
    const port = server.address().port;
    const baseUrl = `http://localhost:${port}/v1`;

    console.log(`📡 Test server running on port ${port}`);

    // Test 1: GET /v1/experts/skills
    console.log('\n--- 1. GET /v1/experts/skills ---');
    let res = await fetch(`${baseUrl}/experts/skills`, {
      headers: { Authorization: `Bearer ${token}` }
    });
    let data = await res.json();
    console.log('GET skills status:', res.status, 'success:', data.success);
    if (!data.success) throw new Error('GET /experts/skills failed');
    console.log('  ✅ GET /experts/skills succeeded.');

    // Test 2: PUT /v1/experts/skills with updated skills
    console.log('\n--- 2. PUT /v1/experts/skills ---');
    const newSkills = [
      { name: 'Flutter Advanced', level: 'Expert' },
      { name: 'Dart Metaprogramming', level: 'Expert' },
      { name: 'GraphQL & WebSockets', level: 'Advanced' }
    ];
    res = await fetch(`${baseUrl}/experts/skills`, {
      method: 'PUT',
      headers: {
        Authorization: `Bearer ${token}`,
        'Content-Type': 'application/json'
      },
      body: JSON.stringify({ skills: newSkills })
    });
    data = await res.json();
    console.log('PUT skills status:', res.status, 'success:', data.success);
    if (!data.success) throw new Error('PUT /experts/skills failed');
    console.log('  ✅ PUT /experts/skills succeeded. Saved skills count:', data.data?.length);

    // Test 3: Verify GET /v1/experts/skills returns the updated skills
    console.log('\n--- 3. Verify GET /v1/experts/skills returns updated skills ---');
    res = await fetch(`${baseUrl}/experts/skills`, {
      headers: { Authorization: `Bearer ${token}` }
    });
    data = await res.json();
    if (!data.success || data.data.length !== 3 || data.data[0].name !== 'Flutter Advanced') {
      throw new Error('Skills mismatch after update');
    }
    console.log('  ✅ GET returned exact updated skills:', data.data.map(s => s.name));

    // Test 4: Verify learner endpoint GET /v1/experts/:id reflects skills in real time
    console.log('\n--- 4. Verify learner endpoint GET /v1/experts reflects skills in real-time ---');
    const expertRow = await Expert.findOne({ where: { userId: user.id } });
    res = await fetch(`${baseUrl}/experts/${expertRow.id}`);
    data = await res.json();
    console.log('GET expert by ID status:', res.status, 'skills count:', data.data?.skills?.length);
    if (!data.success || !data.data?.skills || data.data.skills.length !== 3) {
      throw new Error('Learner endpoint did not reflect updated skills in real time');
    }
    console.log('  ✅ Learner endpoint reflects updated skills in real time!');

    server.close();
    console.log('\n=========================================');
    console.log('🎉 ALL EXPERT SKILLS API TESTS PASSED!');
    console.log('=========================================');
    process.exit(0);
  } catch (err) {
    console.error('❌ Test failed with error:', err);
    process.exit(1);
  }
}

runSkillsTests();
