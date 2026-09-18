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

async function runVerificationApiTests() {
  console.log('🧪 Starting Verification & Trust Badges API Integration Tests...');
  const originalAxiosPost = axios.post;
  let server;
  const cleanup = {
    certificateIds: [],
    expertIds: [],
    userIds: [],
  };

  try {
    await sequelize.authenticate();
    await ExpertCertificate.sync({ alter: true });
    console.log('✅ Database connected and ExpertCertificate table synced');

    const suffix = Date.now();
    const expertUser = await User.create({
      name: 'Verification Expert',
      email: `verif_expert_${suffix}@example.com`,
      phone: '9876543210',
      password: 'hashedpassword123',
      role: 'expert',
    });
    cleanup.userIds.push(expertUser.id);

    const expertProfile = await Expert.create({
      userId: expertUser.id,
      title: 'Principal Engineer & Google Developer Expert',
      category: 'Technology',
      experienceYears: 10,
      pricePerHour: 2500,
      skills: ['Flutter', 'Node.js', 'Cloud Architecture'],
      achievements: [
        {
          id: 'ach_init_1',
          title: 'Google Developer Expert 2026',
          category: 'Honor',
          year: '2026',
          description: 'Official Google Developer Expert in Flutter & Dart',
        },
      ],
      verificationStatus: 'verified',
      verificationDocuments: {
        gov_id: { status: 'verified', details: 'Aadhaar Card Verified' },
        linkedin: { status: 'verified', details: 'LinkedIn Profile Verified' },
        pan_tax: { status: 'verified', details: 'PAN Verified' },
      },
    });
    cleanup.expertIds.push(expertProfile.id);

    const token = jwt.sign(
      { id: expertUser.id, role: 'expert', email: expertUser.email },
      process.env.JWT_SECRET,
      { expiresIn: '1h', algorithm: 'HS256' }
    );

    const app = express();
    app.use(express.json());
    app.use(express.urlencoded({ extended: true }));
    app.use('/v1/experts', expertRoutes);

    server = http.createServer(app);
    await new Promise((resolve) => server.listen(0, resolve));
    const port = server.address().port;
    const client = axios.create({
      baseURL: `http://127.0.0.1:${port}/v1/experts`,
      headers: { Authorization: `Bearer ${token}` },
    });

    console.log('\n--- 1. GET /v1/experts/verification ---');
    const getRes = await client.get('/verification');
    assert.strictEqual(getRes.status, 200);
    assert.strictEqual(getRes.data.success, true);
    assert.strictEqual(typeof getRes.data.data.trustScore, 'number');
    assert.ok(getRes.data.data.trustScore >= 70, 'Trust score should reflect verified milestones');
    assert.ok(Array.isArray(getRes.data.data.steps), 'Steps should be an array');
    assert.strictEqual(getRes.data.data.steps.length, 5, 'Should have 5 milestone steps');
    assert.ok(Array.isArray(getRes.data.data.achievements), 'Achievements should be an array');
    assert.strictEqual(getRes.data.data.achievements[0].title, 'Google Developer Expert 2026');
    console.log('✅ GET /verification verified. Trust score:', getRes.data.data.trustScore, 'Tier:', getRes.data.data.tierLabel);

    console.log('\n--- 2. POST /v1/experts/verification/certificate ---');
    // Stub Cloudinary upload
    const mockCertUrl = 'https://res.cloudinary.com/demo/image/upload/v1/expert_on_floor/certificates/aws_arch.pdf';
    axios.post = async (url, data, config) => {
      if (typeof url === 'string' && url.includes('api.cloudinary.com')) {
        return {
          status: 200,
          data: {
            secure_url: mockCertUrl,
            public_id: 'cert_mock_public_id_123',
            bytes: 1024 * 350,
            format: 'pdf',
            resource_type: 'raw',
          },
        };
      }
      return originalAxiosPost(url, data, config);
    };

    // Create a dummy PDF file for upload
    const dummyPdfPath = path.resolve('test_certificate_sample.pdf');
    fs.writeFileSync(dummyPdfPath, '%PDF-1.4 sample certificate document content');

    const form = new FormData();
    form.append('title', 'AWS Certified Solutions Architect Professional');
    form.append('issuer', 'Amazon Web Services');
    form.append('issueDate', '2026-01-15');
    form.append('credentialId', 'AWS-ARCH-998877');
    form.append('certificate', fs.createReadStream(dummyPdfPath));

    const uploadRes = await client.post('/verification/certificate', form, {
      headers: form.getHeaders(),
    });
    assert.strictEqual(uploadRes.status, 201);
    assert.strictEqual(uploadRes.data.success, true);
    assert.strictEqual(uploadRes.data.data.title, 'AWS Certified Solutions Architect Professional');
    assert.strictEqual(uploadRes.data.data.issuer, 'Amazon Web Services');
    assert.strictEqual(uploadRes.data.data.fileUrl, mockCertUrl);
    cleanup.certificateIds.push(uploadRes.data.data.id);
    console.log('✅ POST /verification/certificate verified. Created ID:', uploadRes.data.data.id);

    if (fs.existsSync(dummyPdfPath)) fs.unlinkSync(dummyPdfPath);

    console.log('\n--- 3. Verify Certificate Persistence in DB and GET /verification ---');
    const dbCert = await ExpertCertificate.findByPk(uploadRes.data.data.id);
    assert.ok(dbCert, 'Certificate must exist in database');
    assert.strictEqual(dbCert.title, 'AWS Certified Solutions Architect Professional');

    const refreshedGet = await client.get('/verification');
    assert.strictEqual(refreshedGet.data.data.certificates.length, 1);
    assert.strictEqual(refreshedGet.data.data.certificates[0].id, uploadRes.data.data.id);
    assert.strictEqual(refreshedGet.data.data.certificates[0].issuer, 'Amazon Web Services');
    console.log('✅ Certificate persisted in MySQL and returned in GET overview.');

    console.log('\n--- 4. POST /v1/experts/verification/achievement ---');
    const achRes = await client.post('/verification/achievement', {
      title: 'Keynote Speaker at Flutter Global Summit',
      description: 'Delivered keynote on architecture patterns to 10,000+ engineers',
      category: 'Speaker',
      year: '2026',
    });
    assert.strictEqual(achRes.status, 201);
    assert.strictEqual(achRes.data.success, true);
    assert.strictEqual(achRes.data.data.title, 'Keynote Speaker at Flutter Global Summit');
    const addedAchId = achRes.data.data.id;
    console.log('✅ POST /verification/achievement verified. Created ID:', addedAchId);

    console.log('\n--- 5. DELETE /v1/experts/verification/achievement/:id ---');
    const delAchRes = await client.delete(`/verification/achievement/${addedAchId}`);
    assert.strictEqual(delAchRes.status, 200);
    assert.strictEqual(delAchRes.data.success, true);
    console.log('✅ DELETE /verification/achievement/:id verified.');

    console.log('\n--- 6. POST /v1/experts/verification/milestone ---');
    const milestoneRes = await client.post('/verification/milestone', {
      stepId: 'video_demo',
      details: 'Video introduction URL submitted for review: https://youtube.com/demo',
    });
    assert.strictEqual(milestoneRes.status, 200);
    assert.strictEqual(milestoneRes.data.success, true);
    assert.strictEqual(milestoneRes.data.data.status, 'pending');
    console.log('✅ POST /verification/milestone verified.');

    console.log('\n--- 7. DELETE /v1/experts/verification/certificate/:id ---');
    const delCertRes = await client.delete(`/verification/certificate/${uploadRes.data.data.id}`);
    assert.strictEqual(delCertRes.status, 200);
    assert.strictEqual(delCertRes.data.success, true);

    const checkCert = await ExpertCertificate.findByPk(uploadRes.data.data.id);
    assert.strictEqual(checkCert, null, 'Certificate must be deleted from DB');
    console.log('✅ DELETE /verification/certificate/:id verified.');

    console.log('\n🎉 ALL VERIFICATION & TRUST BADGES API TESTS PASSED SUCCESSFULLY!');
  } finally {
    axios.post = originalAxiosPost;
    if (server) {
      await new Promise((resolve) => server.close(resolve));
    }
    for (const certId of cleanup.certificateIds) {
      await ExpertCertificate.destroy({ where: { id: certId } }).catch(() => {});
    }
    for (const expId of cleanup.expertIds) {
      await Expert.destroy({ where: { id: expId } }).catch(() => {});
    }
    for (const uId of cleanup.userIds) {
      await User.destroy({ where: { id: uId } }).catch(() => {});
    }
  }
}

runVerificationApiTests().catch((err) => {
  console.error('❌ Verification API Test failed:', err);
  process.exit(1);
});
