import dotenv from 'dotenv';
import path from 'path';
import { fileURLToPath } from 'url';

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);
dotenv.config({ path: path.resolve(__dirname, '../.env') });
import assert from 'assert';
import axios from 'axios';
import express from 'express';
import fs from 'fs';
import http from 'http';
import jwt from 'jsonwebtoken';
import FormData from 'form-data';
import sequelize from '../config/database.js';
import { Expert, ExpertCertificate, User } from '../models/index.js';
import expertRoutes from '../routes/expert_routes.js';

async function runIdentityVerificationTests() {
  console.log('🧪 Starting Identity Proof & PAN Verification API Tests...');
  const originalAxiosPost = axios.post;
  let server;
  const cleanup = {
    expertIds: [],
    userIds: [],
  };

  try {
    await sequelize.authenticate();
    console.log('✅ Database connected');

    const suffix = Date.now();
    const expertUser = await User.create({
      name: 'KYC Expert',
      email: `kyc_expert_${suffix}@example.com`,
      phone: '9876543211',
      password: 'hashedpassword123',
      role: 'expert',
    });
    cleanup.userIds.push(expertUser.id);

    const expertProfile = await Expert.create({
      userId: expertUser.id,
      title: 'Senior Solutions Architect',
      category: 'Technology',
      experienceYears: 8,
      pricePerHour: 2000,
      skills: ['Flutter', 'AWS'],
      verificationStatus: 'pending',
      verificationDocuments: {},
    });
    cleanup.expertIds.push(expertProfile.id);

    const token = jwt.sign(
      { id: expertUser.id, role: 'expert', email: expertUser.email },
      process.env.JWT_SECRET || 'your-secret-key-change-in-production',
      { expiresIn: '1h', algorithm: 'HS256' }
    );

    const app = express();
    app.use(express.json());
    app.use('/v1/experts', expertRoutes);

    server = http.createServer(app);
    await new Promise((resolve) => server.listen(0, resolve));
    const port = server.address().port;
    const client = axios.create({
      baseURL: `http://127.0.0.1:${port}/v1/experts`,
      headers: { Authorization: `Bearer ${token}` },
    });

    // 1. Initial Overview check
    console.log('\n--- 1. Testing GET /verification (Initial State) ---');
    const initRes = await client.get('/verification');
    assert.strictEqual(initRes.status, 200);
    assert.strictEqual(initRes.data.success, true);
    assert.ok(initRes.data.data.identityProof, 'identityProof object exists');
    assert.ok(initRes.data.data.panCard, 'panCard object exists');
    console.log('✅ Initial identityProof & panCard structure present in overview');

    // Create a real PNG file for multipart upload
    const samplePngPath = path.resolve(__dirname, `temp_id_sample_${Date.now()}.png`);
    fs.writeFileSync(samplePngPath, Buffer.from('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=', 'base64'));

    // Mock Cloudinary upload to make test fast and offline-reliable
    axios.post = async function (url, data, config) {
      if (typeof url === 'string' && url.includes('api.cloudinary.com')) {
        return {
          status: 200,
          data: {
            secure_url: 'https://res.cloudinary.com/demo/image/upload/v12345/kyc_sample.png',
            public_id: 'expert_on_floor/kyc/sample_123',
            format: 'png',
            resource_type: 'image',
          },
        };
      }
      return originalAxiosPost.apply(this, arguments);
    };

    // 2. Upload Aadhaar Identity Proof
    console.log('\n--- 2. Testing POST /verification/identity (Aadhaar Upload) ---');
    const formId = new FormData();
    formId.append('idType', 'Aadhaar Card');
    formId.append('idNumber', '9876 5432 1098');
    formId.append('nameOnId', 'KYC Expert Name');
    formId.append('document', fs.createReadStream(samplePngPath));

    const idRes = await client.post('/verification/identity', formId, {
      headers: formId.getHeaders(),
    });
    assert.strictEqual(idRes.status, 201);
    assert.strictEqual(idRes.data.success, true);
    assert.strictEqual(idRes.data.data.idType, 'Aadhaar Card');
    assert.strictEqual(idRes.data.data.idNumberMasked, '•••• •••• 1098');
    assert.strictEqual(idRes.data.data.nameOnId, 'KYC Expert Name');
    assert.strictEqual(idRes.data.data.status, 'pending');
    console.log('✅ Identity proof uploaded successfully with masked Aadhaar:', idRes.data.data.idNumberMasked);

    // 3. Test Invalid PAN Rejection
    console.log('\n--- 3. Testing POST /verification/pan (Invalid PAN format validation) ---');
    const badPanForm = new FormData();
    badPanForm.append('panNumber', 'INVALID123');
    badPanForm.append('nameOnPan', 'KYC Expert Name');
    badPanForm.append('document', fs.createReadStream(samplePngPath));

    try {
      await client.post('/verification/pan', badPanForm, { headers: badPanForm.getHeaders() });
      assert.fail('Should have failed with 400 for invalid PAN format');
    } catch (err) {
      assert.strictEqual(err.response.status, 400);
      assert.ok(err.response.data.message.includes('Invalid PAN format'));
      console.log('✅ Correctly rejected invalid PAN format with 400 Bad Request');
    }

    // 4. Test Valid PAN Upload
    console.log('\n--- 4. Testing POST /verification/pan (Valid PAN Card Upload) ---');
    const validPanForm = new FormData();
    validPanForm.append('panNumber', 'ABCDE1234F');
    validPanForm.append('nameOnPan', 'KYC Expert Name');
    validPanForm.append('document', fs.createReadStream(samplePngPath));

    const panRes = await client.post('/verification/pan', validPanForm, {
      headers: validPanForm.getHeaders(),
    });
    assert.strictEqual(panRes.status, 201);
    assert.strictEqual(panRes.data.success, true);
    assert.strictEqual(panRes.data.data.panNumberMasked, 'AB•••••4F');
    assert.strictEqual(panRes.data.data.nameOnPan, 'KYC Expert Name');
    assert.strictEqual(panRes.data.data.status, 'pending');
    console.log('✅ PAN card uploaded successfully with masked PAN:', panRes.data.data.panNumberMasked);

    // 5. Test Updated Overview
    console.log('\n--- 5. Testing GET /verification (Updated State Verification) ---');
    const updatedRes = await client.get('/verification');
    assert.strictEqual(updatedRes.status, 200);
    const updatedData = updatedRes.data.data;
    assert.strictEqual(updatedData.identityProof.idNumberMasked, '•••• •••• 1098');
    assert.strictEqual(updatedData.identityProof.nameOnId, 'KYC Expert Name');
    assert.strictEqual(updatedData.panCard.panNumberMasked, 'AB•••••4F');
    assert.strictEqual(updatedData.panCard.nameOnPan, 'KYC Expert Name');
    console.log('✅ Verification overview successfully reflects updated identity and PAN proof!');

    // Clean up sample file
    if (fs.existsSync(samplePngPath)) fs.unlinkSync(samplePngPath);

    console.log('\n🎉 ALL IDENTITY & PAN VERIFICATION TESTS PASSED SUCCESSFULLY!');
  } finally {
    axios.post = originalAxiosPost;
    if (server) await new Promise((resolve) => server.close(resolve));
    try {
      if (cleanup.expertIds.length > 0) {
        await Expert.destroy({ where: { id: cleanup.expertIds } });
      }
      if (cleanup.userIds.length > 0) {
        await User.destroy({ where: { id: cleanup.userIds } });
      }
    } catch (_) {}
  }
}

runIdentityVerificationTests()
  .then(() => process.exit(0))
  .catch((err) => {
    console.error('❌ Test failed:', err);
    process.exit(1);
  });
