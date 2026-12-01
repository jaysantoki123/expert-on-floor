import dotenv from 'dotenv';
dotenv.config();

import assert from 'assert';
import fs from 'fs';
import path from 'path';
import express from 'express';
import http from 'http';
import jwt from 'jsonwebtoken';
import sequelize from '../config/database.js';
import { User } from '../models/index.js';
import authRoutes from '../routes/auth_routes.js';
import { deleteCloudinaryImage } from '../services/cloudinary.js';

// Minimal valid 1x1 transparent PNG
const VALID_1X1_PNG = Buffer.from(
  '89504E470D0A1A0A0000000D49484452000000010000000108060000001F15C4890000000D49444154789C63000100000500010D0A2DB40000000049454E44AE426082',
  'hex'
);

async function runAvatarCloudinaryTests() {
  console.log('🧪 Starting Avatar Cloudinary Upload Verification Tests...');
  let server;
  let uploadedPublicId = null;
  let createdTestUser = false;
  let testUser = null;

  try {
    await sequelize.authenticate();
    console.log('✅ Database connected');

    testUser = await User.findOne({ where: { email: 'test_avatar_cloudinary@example.com' } });
    if (!testUser) {
      testUser = await User.create({
        name: 'Test Avatar User',
        email: 'test_avatar_cloudinary@example.com',
        phone: '9876500001',
        password: 'hashedpassword123',
        role: 'expert'
      });
      createdTestUser = true;
    }

    const token = jwt.sign(
      { id: testUser.id, role: testUser.role, email: testUser.email },
      process.env.JWT_SECRET,
      { expiresIn: '1h', algorithm: 'HS256' }
    );

    const app = express();
    app.use(express.json());
    app.use('/v1/auth', authRoutes);

    server = http.createServer(app);
    await new Promise((resolve) => server.listen(0, '127.0.0.1', resolve));
    const { port } = server.address();
    const baseUrl = `http://127.0.0.1:${port}/v1/auth`;

    const profilesDir = path.resolve('uploads/profiles');
    const filesBefore = fs.existsSync(profilesDir) ? new Set(fs.readdirSync(profilesDir)) : new Set();

    // Test 1: Upload valid PNG sent with mobile-like application/octet-stream + .png filename
    console.log('1️⃣ Testing live Cloudinary upload via POST /v1/auth/upload-avatar...');
    const form1 = new FormData();
    form1.append('profileImage', new Blob([VALID_1X1_PNG], { type: 'application/octet-stream' }), 'avatar_test.png');

    const res1 = await fetch(`${baseUrl}/upload-avatar`, {
      method: 'POST',
      headers: { Authorization: `Bearer ${token}` },
      body: form1
    });
    const body1 = await res1.json();
    assert.strictEqual(res1.status, 200, `Expected 200, got ${res1.status}: ${JSON.stringify(body1)}`);
    assert.strictEqual(body1.success, true);
    assert.ok(
      typeof body1.fileUrl === 'string' && body1.fileUrl.startsWith('https://res.cloudinary.com/'),
      `Expected Cloudinary HTTPS URL, got: ${body1.fileUrl}`
    );
    assert.strictEqual(body1.data?.user?.profileImage, body1.fileUrl);
    uploadedPublicId = body1.publicId;

    await testUser.reload();
    assert.strictEqual(testUser.profileImage, body1.fileUrl, 'DB profileImage should persist Cloudinary URL');
    console.log(`✅ Live Cloudinary upload & DB persistence verified: ${body1.fileUrl}`);

    // Test 2: Spoofed PDF bytes disguised as .png should be rejected with 400
    console.log('2️⃣ Testing magic-byte spoof rejection...');
    const form2 = new FormData();
    form2.append(
      'profileImage',
      new Blob([Buffer.from('%PDF-1.4 fake')], { type: 'image/png' }),
      'spoofed.png'
    );
    const res2 = await fetch(`${baseUrl}/upload-avatar`, {
      method: 'POST',
      headers: { Authorization: `Bearer ${token}` },
      body: form2
    });
    const body2 = await res2.json();
    assert.strictEqual(res2.status, 400, `Expected 400 for spoofed image, got ${res2.status}`);
    assert.strictEqual(body2.success, false);
    await testUser.reload();
    assert.strictEqual(testUser.profileImage, body1.fileUrl, 'Spoofed upload must not overwrite profileImage');
    console.log('✅ Spoofed file rejected with 400');

    // Test 3: Disallowed file extension returns clean 400 JSON (not 500 HTML)
    console.log('3️⃣ Testing disallowed file extension JSON error...');
    const form3 = new FormData();
    form3.append(
      'profileImage',
      new Blob([Buffer.from('MZ9000')], { type: 'application/octet-stream' }),
      'malware.exe'
    );
    const res3 = await fetch(`${baseUrl}/upload-avatar`, {
      method: 'POST',
      headers: { Authorization: `Bearer ${token}` },
      body: form3
    });
    const body3 = await res3.json();
    assert.strictEqual(res3.status, 400, `Expected 400 for .exe, got ${res3.status}`);
    assert.strictEqual(body3.success, false);
    console.log('✅ Disallowed extension rejected with clean JSON 400');

    // Test 4: Temp local file cleanup check
    const filesAfter = fs.existsSync(profilesDir) ? new Set(fs.readdirSync(profilesDir)) : new Set();
    const leakedFiles = [...filesAfter].filter((f) => !filesBefore.has(f));
    assert.strictEqual(leakedFiles.length, 0, `Expected 0 temp files left behind, found: ${leakedFiles.join(', ')}`);
    console.log('✅ Temporary local upload files cleaned up properly');

    // Test 5: PUT /v1/auth/me updates name & returns sanitized user without sensitive fields
    console.log('4️⃣ Testing PUT /v1/auth/me response sanitization...');
    const res4 = await fetch(`${baseUrl}/me`, {
      method: 'PUT',
      headers: {
        Authorization: `Bearer ${token}`,
        'Content-Type': 'application/json'
      },
      body: JSON.stringify({
        name: 'Updated Avatar Expert',
        phone: '9876500001',
        avatar: body1.fileUrl
      })
    });
    const body4 = await res4.json();
    assert.strictEqual(res4.status, 200);
    assert.strictEqual(body4.data?.name, 'Updated Avatar Expert');
    assert.strictEqual(body4.data?.profileImage, body1.fileUrl);
    assert.strictEqual(body4.data?.password, undefined);
    assert.strictEqual(body4.data?.refreshToken, undefined);
    console.log('✅ PUT /v1/auth/me sanitized & synced profileImage');

    console.log('\n🎉 ALL AVATAR CLOUDINARY VERIFICATION TESTS PASSED!');
  } finally {
    if (uploadedPublicId) {
      await deleteCloudinaryImage(uploadedPublicId).catch((err) => {
        console.warn('⚠️ Cleanup warning deleting Cloudinary test image:', err.message);
      });
    }
    if (createdTestUser && testUser) {
      await testUser.destroy().catch(() => {});
    }
    if (server) {
      await new Promise((resolve) => server.close(resolve));
    }
    await sequelize.close();
  }
}

runAvatarCloudinaryTests().catch((err) => {
  console.error('❌ Test failed:', err);
  process.exit(1);
});
