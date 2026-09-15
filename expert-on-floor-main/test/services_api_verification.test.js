import dotenv from 'dotenv';
dotenv.config();

import http from 'http';
import express from 'express';
import jwt from 'jsonwebtoken';
import {
  sequelize,
  syncDB,
  User,
  Expert,
  ExpertService
} from '../models/index.js';
import expertRoutes from '../routes/expert_routes.js';
import { seedDefaultServicesForExperts } from '../seeders/seed.js';

const JWT_SECRET = process.env.JWT_SECRET || 'test_jwt_secret';

async function runServicesVerificationTests() {
  console.log('🧪 =========================================================');
  console.log('🧪 Starting Expert Services API Full Verification Suite');
  console.log('🧪 =========================================================\n');

  let server;
  let exitCode = 0;

  try {
    // 1. Database Connection & Schema Sync
    console.log('📦 Step 1: Connecting to database & syncing models...');
    await syncDB();
    console.log('  ✅ Database connected and models synchronized.\n');

    // 2. Setup Test Users (Expert 1, Expert 2, Learner)
    console.log('👤 Step 2: Preparing test user accounts...');
    let [expertUser1] = await User.findOrCreate({
      where: { email: 'test_expert_svc1@example.com' },
      defaults: {
        name: 'Dr. Test Expert One',
        email: 'test_expert_svc1@example.com',
        phone: '9870000001',
        password: 'hashed_password_123',
        role: 'expert',
        isEmailVerified: true
      }
    });

    let [expertProfile1] = await Expert.findOrCreate({
      where: { userId: expertUser1.id },
      defaults: {
        userId: expertUser1.id,
        title: 'Principal Cloud Architect',
        category: 'Cloud & DevOps',
        experienceYears: 10,
        pricePerHour: 1500,
        skills: ['AWS', 'Kubernetes', 'Terraform']
      }
    });

    let [expertUser2] = await User.findOrCreate({
      where: { email: 'test_expert_svc2@example.com' },
      defaults: {
        name: 'Prof. Test Expert Two',
        email: 'test_expert_svc2@example.com',
        phone: '9870000002',
        password: 'hashed_password_123',
        role: 'expert',
        isEmailVerified: true
      }
    });

    let [expertProfile2] = await Expert.findOrCreate({
      where: { userId: expertUser2.id },
      defaults: {
        userId: expertUser2.id,
        title: 'Staff Mobile Engineer',
        category: 'Mobile Development',
        experienceYears: 8,
        pricePerHour: 1200,
        skills: ['Flutter', 'iOS', 'Clean Architecture']
      }
    });

    let [learnerUser] = await User.findOrCreate({
      where: { email: 'test_learner_svc@example.com' },
      defaults: {
        name: 'Test Learner User',
        email: 'test_learner_svc@example.com',
        phone: '9870000003',
        password: 'hashed_password_123',
        role: 'learner',
        isEmailVerified: true
      }
    });

    console.log(`  ✅ Expert 1 ID: ${expertUser1.id} (Profile: ${expertProfile1.id})`);
    console.log(`  ✅ Expert 2 ID: ${expertUser2.id} (Profile: ${expertProfile2.id})`);
    console.log(`  ✅ Learner User ID: ${learnerUser.id}\n`);

    // Clean any previous test-specific services for expertUser1 & expertUser2
    await ExpertService.destroy({
      where: { expertId: [expertUser1.id, expertUser2.id] }
    });

    // 3. Generate JWT Tokens
    const expertToken1 = jwt.sign(
      { id: expertUser1.id, email: expertUser1.email, role: 'expert' },
      JWT_SECRET,
      { expiresIn: '1h' }
    );

    const expertToken2 = jwt.sign(
      { id: expertUser2.id, email: expertUser2.email, role: 'expert' },
      JWT_SECRET,
      { expiresIn: '1h' }
    );

    const learnerToken = jwt.sign(
      { id: learnerUser.id, email: learnerUser.email, role: 'learner' },
      JWT_SECRET,
      { expiresIn: '1h' }
    );

    // 4. Spin up Ephemeral Test Server
    console.log('📡 Step 3: Spinning up ephemeral Express test server...');
    const app = express();
    app.use(express.json());
    app.use('/v1/experts', expertRoutes);

    server = http.createServer(app);
    await new Promise((resolve) => server.listen(0, resolve));
    const port = server.address().port;
    const baseUrl = `http://127.0.0.1:${port}/v1/experts`;
    console.log(`  ✅ Ephemeral test server listening on ${baseUrl}\n`);

    // ---------------------------------------------------------
    // TEST SUITE EXECUTION
    // ---------------------------------------------------------

    // Test 1: Security - 401 Unauthorized for unauthenticated GET /services
    console.log('--- Test 1: GET /v1/experts/services without token (Expect 401) ---');
    let res = await fetch(`${baseUrl}/services`);
    let data = await res.json();
    console.log(`  Status: ${res.status}, Success: ${data.success}`);
    if (res.status !== 401 || data.success !== false) {
      throw new Error(`Expected 401 Unauthorized, got ${res.status}`);
    }
    console.log('  ✅ 401 Unauthorized correctly enforced.\n');

    // Test 2: Security - 403 Forbidden for learner role accessing /services
    console.log('--- Test 2: GET /v1/experts/services with learner token (Expect 403) ---');
    res = await fetch(`${baseUrl}/services`, {
      headers: { Authorization: `Bearer ${learnerToken}` }
    });
    data = await res.json();
    console.log(`  Status: ${res.status}, Success: ${data.success}`);
    if (res.status !== 403 || data.success !== false) {
      throw new Error(`Expected 403 Forbidden for learner, got ${res.status}`);
    }
    console.log('  ✅ 403 Forbidden correctly enforced for non-expert.\n');

    // Test 3: POST /v1/experts/services - Create new service
    console.log('--- Test 3: POST /v1/experts/services - Create Service ---');
    const newServicePayload = {
      title: 'Enterprise Cloud Architecture Review',
      description: 'Comprehensive review of AWS infrastructure and microservices topology.',
      durationMinutes: 60,
      price: 1499.00,
      category: 'Technical',
      isActive: true,
      deliverables: ['Full Architecture Diagram Review', 'Infrastructure Cost Optimization Report', 'Follow-up Call']
    };

    res = await fetch(`${baseUrl}/services`, {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${expertToken1}`,
        'Content-Type': 'application/json'
      },
      body: JSON.stringify(newServicePayload)
    });
    data = await res.json();
    console.log(`  Status: ${res.status}, Success: ${data.success}`);
    if (res.status !== 201 || !data.success || !data.data?.id) {
      throw new Error(`POST /services failed: status=${res.status}, message=${data.message}`);
    }
    const createdServiceId = data.data.id;
    console.log(`  ✅ Service created successfully with ID: ${createdServiceId}`);
    if (data.data.title !== newServicePayload.title || Number(data.data.price) !== 1499) {
      throw new Error('Created service data does not match payload');
    }
    console.log(`  ✅ Verified title: "${data.data.title}", price: ${data.data.price}\n`);

    // Test 4: Validation errors on POST & PUT
    console.log('--- Test 4: POST & PUT /v1/experts/services - Validation Error Handling ---');
    // Missing title
    res = await fetch(`${baseUrl}/services`, {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${expertToken1}`,
        'Content-Type': 'application/json'
      },
      body: JSON.stringify({ title: '   ', price: 500 })
    });
    data = await res.json();
    if (res.status !== 400 || data.success !== false) {
      throw new Error(`Expected 400 on empty title, got ${res.status}`);
    }
    console.log('  ✅ Empty title rejected with 400 Bad Request.');

    // Title exceeding 150 chars (POST)
    res = await fetch(`${baseUrl}/services`, {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${expertToken1}`,
        'Content-Type': 'application/json'
      },
      body: JSON.stringify({ title: 'A'.repeat(151), price: 500 })
    });
    data = await res.json();
    if (res.status !== 400 || data.success !== false || data.message !== 'Service title cannot exceed 150 characters') {
      throw new Error(`Expected 400 for title > 150 chars, got ${res.status}: ${JSON.stringify(data)}`);
    }
    console.log('  ✅ Title exceeding 150 chars on POST rejected with 400 Bad Request.');

    // Title exceeding 150 chars (PUT)
    res = await fetch(`${baseUrl}/services/${createdServiceId}`, {
      method: 'PUT',
      headers: {
        Authorization: `Bearer ${expertToken1}`,
        'Content-Type': 'application/json'
      },
      body: JSON.stringify({ title: 'B'.repeat(151) })
    });
    data = await res.json();
    if (res.status !== 400 || data.success !== false || data.message !== 'Service title cannot exceed 150 characters') {
      throw new Error(`Expected 400 on PUT for title > 150 chars, got ${res.status}: ${JSON.stringify(data)}`);
    }
    console.log('  ✅ Title exceeding 150 chars on PUT rejected with 400 Bad Request.');

    // Negative price
    res = await fetch(`${baseUrl}/services`, {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${expertToken1}`,
        'Content-Type': 'application/json'
      },
      body: JSON.stringify({ title: 'Valid Title', price: -10 })
    });
    data = await res.json();
    if (res.status !== 400 || data.success !== false) {
      throw new Error(`Expected 400 on negative price, got ${res.status}`);
    }
    console.log('  ✅ Negative price rejected with 400 Bad Request.\n');

    // Test 4b: Security - XSS Sanitization in Deliverables & Category
    console.log('--- Test 4b: Security - XSS Sanitization in Deliverables & Category ---');
    const xssPayload = {
      title: 'XSS Sanitization Test Service',
      description: 'Testing XSS sanitization in deliverables and category',
      durationMinutes: 30,
      price: 299.00,
      category: '<script>alert("category_xss")</script>Consulting',
      deliverables: [
        '<script>alert("xss_deliverables")</script>',
        '<img src="x" onerror="alert(1)">',
        'Legitimate Deliverable Item'
      ]
    };
    res = await fetch(`${baseUrl}/services`, {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${expertToken1}`,
        'Content-Type': 'application/json'
      },
      body: JSON.stringify(xssPayload)
    });
    data = await res.json();
    if (res.status !== 201 || !data.success || !data.data?.deliverables) {
      throw new Error(`POST with XSS payload failed: ${res.status}`);
    }
    const xssServiceId = data.data.id;
    for (const item of data.data.deliverables) {
      if (item.includes('<script>') || item.includes('onerror=')) {
        throw new Error(`XSS payload was not sanitized in deliverables: ${item}`);
      }
    }
    if (data.data.category.includes('<script>')) {
      throw new Error(`XSS payload was not sanitized in category: ${data.data.category}`);
    }
    console.log('  ✅ POST deliverables & category sanitized via xss() (no raw tags).');

    // Also test PUT deliverables XSS sanitization
    res = await fetch(`${baseUrl}/services/${xssServiceId}`, {
      method: 'PUT',
      headers: {
        Authorization: `Bearer ${expertToken1}`,
        'Content-Type': 'application/json'
      },
      body: JSON.stringify({
        deliverables: ['<script>alert("updated_xss")</script>', 'Clean Deliverable']
      })
    });
    data = await res.json();
    if (res.status !== 200 || !data.success) {
      throw new Error(`PUT with XSS deliverables failed: ${res.status}`);
    }
    for (const item of data.data.deliverables) {
      if (item.includes('<script>')) {
        throw new Error(`XSS payload was not sanitized in PUT deliverables: ${item}`);
      }
    }
    console.log('  ✅ PUT deliverables sanitized via xss() (no raw tags).');

    // Clean up temporary test service
    await fetch(`${baseUrl}/services/${xssServiceId}`, {
      method: 'DELETE',
      headers: { Authorization: `Bearer ${expertToken1}` }
    });
    console.log('  ✅ Cleaned up temporary XSS test service.\n');

    // Test 5: GET /v1/experts/services - Fetch authenticated expert's services
    console.log('--- Test 5: GET /v1/experts/services - List Expert Services ---');
    res = await fetch(`${baseUrl}/services`, {
      headers: { Authorization: `Bearer ${expertToken1}` }
    });
    data = await res.json();
    console.log(`  Status: ${res.status}, Count: ${data.data?.length}`);
    if (res.status !== 200 || !data.success || !Array.isArray(data.data)) {
      throw new Error('GET /services failed');
    }
    const foundCreated = data.data.find(s => s.id === createdServiceId);
    if (!foundCreated) {
      throw new Error(`Created service ID ${createdServiceId} not found in expert list`);
    }
    console.log(`  ✅ Created service verified in expert's list.\n`);

    // Test 6: PUT /v1/experts/services/:id - Update Service
    console.log(`--- Test 6: PUT /v1/experts/services/${createdServiceId} - Update Service ---`);
    const updatePayload = {
      title: 'Advanced Cloud & DevOps Architecture Review',
      price: 1899.00,
      durationMinutes: 75
    };
    res = await fetch(`${baseUrl}/services/${createdServiceId}`, {
      method: 'PUT',
      headers: {
        Authorization: `Bearer ${expertToken1}`,
        'Content-Type': 'application/json'
      },
      body: JSON.stringify(updatePayload)
    });
    data = await res.json();
    console.log(`  Status: ${res.status}, Success: ${data.success}`);
    if (res.status !== 200 || !data.success || data.data.title !== updatePayload.title) {
      throw new Error('PUT /services/:id failed');
    }
    if (Number(data.data.price) !== 1899 || data.data.durationMinutes !== 75) {
      throw new Error('PUT /services/:id updated values mismatch');
    }
    console.log(`  ✅ Service updated: "${data.data.title}", price: ${data.data.price}, duration: ${data.data.durationMinutes}m\n`);

    // Test 7: PATCH /v1/experts/services/:id/toggle - Toggle Status
    console.log(`--- Test 7: PATCH /v1/experts/services/${createdServiceId}/toggle - Toggle Active Status ---`);
    res = await fetch(`${baseUrl}/services/${createdServiceId}/toggle`, {
      method: 'PATCH',
      headers: { Authorization: `Bearer ${expertToken1}` }
    });
    data = await res.json();
    console.log(`  Status: ${res.status}, isActive: ${data.data?.isActive}`);
    if (res.status !== 200 || !data.success || data.data.isActive !== false) {
      throw new Error(`Expected isActive to be false after toggle, got ${data.data?.isActive}`);
    }
    console.log('  ✅ Service isActive successfully toggled to FALSE.\n');

    // Test 8: Public Active Services Filtering (Dual ID Resolution)
    console.log('--- Test 8: Public Route GET /v1/experts/:id/services (Filter Inactive) ---');
    // Using Profile ID
    res = await fetch(`${baseUrl}/${expertProfile1.id}/services`);
    data = await res.json();
    console.log(`  Public GET via profileId (${expertProfile1.id}) - Count: ${data.data?.length}`);
    if (res.status !== 200 || !data.success) {
      throw new Error('Public GET by profileId failed');
    }
    const inactiveFound = data.data.find(s => s.id === createdServiceId);
    if (inactiveFound) {
      throw new Error('Inactive service appeared in public services listing!');
    }
    console.log('  ✅ Inactive service correctly excluded from public listing.');

    // Using User ID
    res = await fetch(`${baseUrl}/${expertUser1.id}/services`);
    data = await res.json();
    console.log(`  Public GET via userId (${expertUser1.id}) - Count: ${data.data?.length}`);
    if (res.status !== 200 || !data.success) {
      throw new Error('Public GET by userId failed');
    }
    console.log('  ✅ Dual ID resolution (Expert profile ID & User ID) works seamlessly.');

    // Toggle back to active
    res = await fetch(`${baseUrl}/services/${createdServiceId}/toggle`, {
      method: 'PATCH',
      headers: { Authorization: `Bearer ${expertToken1}` }
    });
    data = await res.json();
    if (data.data?.isActive !== true) {
      throw new Error('Failed to toggle service back to active');
    }
    console.log('  ✅ Toggled back to active: isActive = true.');

    // Re-verify in public listing
    res = await fetch(`${baseUrl}/${expertProfile1.id}/services`);
    data = await res.json();
    const activeFound = data.data.find(s => s.id === createdServiceId);
    if (!activeFound) {
      throw new Error('Active service not returned in public listing');
    }
    console.log(`  ✅ Active service ${createdServiceId} now visible publicly!\n`);

    // Test 9: Security - Cross-Expert Modification Forbidden (403)
    console.log('--- Test 9: Security - Cross-Expert Modification Prevention (Expect 403) ---');
    // Expert 2 attempts PUT on Expert 1's service
    res = await fetch(`${baseUrl}/services/${createdServiceId}`, {
      method: 'PUT',
      headers: {
        Authorization: `Bearer ${expertToken2}`,
        'Content-Type': 'application/json'
      },
      body: JSON.stringify({ title: 'Hacked by Expert 2' })
    });
    data = await res.json();
    if (res.status !== 403 || data.success !== false) {
      throw new Error(`Expected 403 on cross-expert PUT, got ${res.status}`);
    }
    console.log('  ✅ Cross-expert PUT forbidden (403).');

    // Expert 2 attempts PATCH toggle
    res = await fetch(`${baseUrl}/services/${createdServiceId}/toggle`, {
      method: 'PATCH',
      headers: { Authorization: `Bearer ${expertToken2}` }
    });
    data = await res.json();
    if (res.status !== 403 || data.success !== false) {
      throw new Error(`Expected 403 on cross-expert PATCH, got ${res.status}`);
    }
    console.log('  ✅ Cross-expert PATCH toggle forbidden (403).');

    // Expert 2 attempts DELETE
    res = await fetch(`${baseUrl}/services/${createdServiceId}`, {
      method: 'DELETE',
      headers: { Authorization: `Bearer ${expertToken2}` }
    });
    data = await res.json();
    if (res.status !== 403 || data.success !== false) {
      throw new Error(`Expected 403 on cross-expert DELETE, got ${res.status}`);
    }
    console.log('  ✅ Cross-expert DELETE forbidden (403).\n');

    // Test 10: DELETE /v1/experts/services/:id - Delete Service
    console.log(`--- Test 10: DELETE /v1/experts/services/${createdServiceId} ---`);
    res = await fetch(`${baseUrl}/services/${createdServiceId}`, {
      method: 'DELETE',
      headers: { Authorization: `Bearer ${expertToken1}` }
    });
    data = await res.json();
    console.log(`  Status: ${res.status}, Success: ${data.success}`);
    if (res.status !== 200 || !data.success) {
      throw new Error('DELETE /services/:id failed');
    }
    // Verify it is gone from database
    const dbCheck = await ExpertService.findByPk(createdServiceId);
    if (dbCheck !== null) {
      throw new Error('Deleted service still exists in database!');
    }
    console.log('  ✅ Service permanently deleted and verified in DB.\n');

    // Test 11: 404 for Non-Existent Resources
    console.log('--- Test 11: 404 Handling for Non-Existent Services ---');
    res = await fetch(`${baseUrl}/services/9999999`, {
      method: 'PUT',
      headers: {
        Authorization: `Bearer ${expertToken1}`,
        'Content-Type': 'application/json'
      },
      body: JSON.stringify({ title: 'Non existent' })
    });
    if (res.status !== 404) throw new Error(`Expected 404 on missing PUT, got ${res.status}`);

    res = await fetch(`${baseUrl}/services/9999999/toggle`, {
      method: 'PATCH',
      headers: { Authorization: `Bearer ${expertToken1}` }
    });
    if (res.status !== 404) throw new Error(`Expected 404 on missing PATCH, got ${res.status}`);

    res = await fetch(`${baseUrl}/services/9999999`, {
      method: 'DELETE',
      headers: { Authorization: `Bearer ${expertToken1}` }
    });
    if (res.status !== 404) throw new Error(`Expected 404 on missing DELETE, got ${res.status}`);

    res = await fetch(`${baseUrl}/9999999/services`);
    if (res.status !== 404) throw new Error(`Expected 404 on missing expert public GET, got ${res.status}`);
    console.log('  ✅ 404 Not Found correctly returned for non-existent entities.\n');

    // Test 12: Seeder Idempotency & Default Packages Verification
    console.log('--- Test 12: Seeder Idempotent Package Population ---');
    const seededCount = await seedDefaultServicesForExperts([expertUser1]);
    console.log(`  Seeded package count for expert: ${seededCount}`);
    if (seededCount !== 4) {
      throw new Error(`Expected 4 default packages to be seeded, got ${seededCount}`);
    }

    // Call seed again to verify idempotency (should seed 0 new)
    const idempotentCount = await seedDefaultServicesForExperts([expertUser1]);
    console.log(`  Second run package count (idempotency check): ${idempotentCount}`);
    if (idempotentCount !== 0) {
      throw new Error(`Expected 0 packages on idempotent re-seed, got ${idempotentCount}`);
    }

    // Verify seeded services returned via API
    res = await fetch(`${baseUrl}/services`, {
      headers: { Authorization: `Bearer ${expertToken1}` }
    });
    data = await res.json();
    console.log(`  Total seeded services for expertUser1: ${data.data?.length}`);
    if (data.data?.length < 4) {
      throw new Error('Expected at least 4 seeded packages in expert services list');
    }
    console.log('  ✅ Seeded packages verified:');
    data.data.forEach(s => console.log(`     - [${s.category}] ${s.title} (₹${s.price}, ${s.durationMinutes}m)`));
    console.log('  ✅ Seeder verification and idempotency confirmed.\n');

    console.log('=========================================================');
    console.log('🎉 ALL EXPERT SERVICES VERIFICATION TESTS PASSED!');
    console.log('=========================================================\n');
  } catch (err) {
    console.error('\n❌ VERIFICATION TEST FAILED:', err);
    exitCode = 1;
  } finally {
    if (server) {
      server.close();
    }
    process.exit(exitCode);
  }
}

runServicesVerificationTests();
