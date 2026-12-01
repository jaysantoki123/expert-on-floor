import dotenv from 'dotenv';
dotenv.config();

import assert from 'assert';
import crypto from 'crypto';
import fs from 'fs';
import path from 'path';
import axios from 'axios';
import express from 'express';
import http from 'http';
import jwt from 'jsonwebtoken';
import sequelize from '../config/database.js';
import { User } from '../models/index.js';
import authRoutes from '../routes/auth_routes.js';
import { buildCloudinarySignature, getCloudinaryConfig } from '../services/cloudinary.js';

const VALID_1X1_PNG = Buffer.from(
  '89504E470D0A1A0A0000000D49484452000000010000000108060000001F15C4890000000D49444154789C63000100000500010D0A2DB40000000049454E44AE426082',
  'hex'
);

async function runAvatarPipelineUnitTests() {
  console.log('🧪 Starting Avatar Upload Pipeline Unit & Integration Tests...');
  const originalAxiosPost = axios.post;
  let server;
  let testUser;
  let createdTestUser = false;

  try {
    // 1. Signature test
    const sig = buildCloudinarySignature(
      { timestamp: 1700000000, folder: 'expert_on_floor/avatars', public_id: 'user_1' },
      'my_secret'
    );
    const expectedSig = crypto
      .createHash('sha1')
      .update('folder=expert_on_floor/avatars&public_id=user_1&timestamp=1700000000my_secret')
      .digest('hex');
    assert.strictEqual(sig, expectedSig, 'Cloudinary signature must sort params alphabetically');
    console.log('✅ Cloudinary SHA-1 signature verified');

    // 2. Env / CLOUDINARY_URL parsing test
    const prevName = process.env.CLOUDINARY_NAME;
    const prevKey = process.env.CLOUDINARY_API_KEY;
    const prevSecret = process.env.CLOUDINARY_API_SECRET;
    const prevUrl = process.env.CLOUDINARY_URL;
    try {
      delete process.env.CLOUDINARY_NAME;
      delete process.env.CLOUDINARY_API_KEY;
      delete process.env.CLOUDINARY_API_SECRET;
      process.env.CLOUDINARY_URL = 'cloudinary://123456:sec_ret@myrealcloud';
      const parsed = getCloudinaryConfig();
      assert.strictEqual(parsed.cloudName, 'myrealcloud');
      assert.strictEqual(parsed.apiKey, '123456');
      assert.strictEqual(parsed.apiSecret, 'sec_ret');
    } finally {
      if (prevName !== undefined) process.env.CLOUDINARY_NAME = prevName;
      if (prevKey !== undefined) process.env.CLOUDINARY_API_KEY = prevKey;
      if (prevSecret !== undefined) process.env.CLOUDINARY_API_SECRET = prevSecret;
      if (prevUrl !== undefined) process.env.CLOUDINARY_URL = prevUrl;
      else delete process.env.CLOUDINARY_URL;
    }
    console.log('✅ Cloudinary config & CLOUDINARY_URL parsing verified');

    // 3. Full Express + Multer + MagicBytes + Cloudinary Stub + Sequelize DB flow
    await sequelize.authenticate();
    testUser = await User.findOne({ where: { email: 'test_avatar_pipeline@example.com' } });
    if (!testUser) {
      testUser = await User.create({
        name: 'Pipeline Test User',
        email: 'test_avatar_pipeline@example.com',
        phone: '9876500002',
        password: 'hashedpassword123',
        role: 'learner'
      });
      createdTestUser = true;
    }

    const token = jwt.sign(
      { id: testUser.id, role: testUser.role, email: testUser.email },
      process.env.JWT_SECRET,
      { expiresIn: '1h', algorithm: 'HS256' }
    );

    const mockCloudinaryUrl =
      'https://res.cloudinary.com/demo-cloud/image/upload/v1700000000/expert_on_floor/avatars/test_user.png';
    let capturedEndpoint = '';
    axios.post = async (url, formData) => {
      capturedEndpoint = url;
      assert.ok(formData instanceof FormData, 'Expected FormData upload payload');
      assert.strictEqual(formData.get('folder'), 'expert_on_floor/avatars');
      assert.ok(formData.get('signature'), 'Expected signed upload request');
      return {
        data: {
          secure_url: mockCloudinaryUrl,
          public_id: 'expert_on_floor/avatars/test_user',
          width: 1,
          height: 1,
          format: 'png',
          bytes: VALID_1X1_PNG.length
        }
      };
    };

    const app = express();
    app.use(express.json());
    app.use('/v1/auth', authRoutes);

    server = http.createServer(app);
    await new Promise((resolve) => server.listen(0, '127.0.0.1', resolve));
    const { port } = server.address();
    const baseUrl = `http://127.0.0.1:${port}/v1/auth`;

    const profilesDir = path.resolve('uploads/profiles');
    const filesBefore = fs.existsSync(profilesDir) ? new Set(fs.readdirSync(profilesDir)) : new Set();

    // Valid PNG sent as application/octet-stream (matching Flutter http.MultipartFile)
    const formValid = new FormData();
    formValid.append(
      'profileImage',
      new Blob([VALID_1X1_PNG], { type: 'application/octet-stream' }),
      'avatar_test.png'
    );
    const res1 = await fetch(`${baseUrl}/upload-avatar`, {
      method: 'POST',
      headers: { Authorization: `Bearer ${token}` },
      body: formValid
    });
    const body1 = await res1.json();
    assert.strictEqual(res1.status, 200);
    assert.strictEqual(body1.success, true);
    assert.strictEqual(body1.fileUrl, mockCloudinaryUrl);
    assert.strictEqual(body1.data?.user?.profileImage, mockCloudinaryUrl);
    assert.ok(capturedEndpoint.includes('/image/upload'));

    await testUser.reload();
    assert.strictEqual(testUser.profileImage, mockCloudinaryUrl);
    console.log('✅ Express /upload-avatar -> Cloudinary -> MySQL User.profileImage verified');

    // Spoofed PDF bytes disguised as PNG must return 400
    const formSpoof = new FormData();
    formSpoof.append(
      'profileImage',
      new Blob([Buffer.from('%PDF-1.4 fake')], { type: 'image/png' }),
      'spoof.png'
    );
    const res2 = await fetch(`${baseUrl}/upload-avatar`, {
      method: 'POST',
      headers: { Authorization: `Bearer ${token}` },
      body: formSpoof
    });
    assert.strictEqual(res2.status, 400);
    console.log('✅ Spoofed magic bytes rejected with 400');

    // Disallowed extension must return clean JSON 400
    const formExe = new FormData();
    formExe.append(
      'profileImage',
      new Blob([Buffer.from('MZ9000')], { type: 'application/octet-stream' }),
      'malware.exe'
    );
    const res3 = await fetch(`${baseUrl}/upload-avatar`, {
      method: 'POST',
      headers: { Authorization: `Bearer ${token}` },
      body: formExe
    });
    const body3 = await res3.json();
    assert.strictEqual(res3.status, 400);
    assert.strictEqual(body3.success, false);
    console.log('✅ Disallowed extension rejected with clean JSON 400');

    // Verify no leaked temp files in uploads/profiles
    const filesAfter = fs.existsSync(profilesDir) ? new Set(fs.readdirSync(profilesDir)) : new Set();
    const leaked = [...filesAfter].filter((f) => !filesBefore.has(f));
    assert.strictEqual(leaked.length, 0, `Expected temp files cleaned up, found: ${leaked.join(', ')}`);
    console.log('✅ Temporary multer files cleaned up cleanly');

    console.log('\n🎉 ALL AVATAR PIPELINE UNIT & INTEGRATION TESTS PASSED!');
  } finally {
    axios.post = originalAxiosPost;
    if (createdTestUser && testUser) {
      await testUser.destroy().catch(() => {});
    }
    if (server) {
      await new Promise((resolve) => server.close(resolve));
    }
    await sequelize.close();
  }
}

runAvatarPipelineUnitTests().catch((err) => {
  console.error('❌ Pipeline test failed:', err);
  process.exit(1);
});
