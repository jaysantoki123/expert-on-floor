import dotenv from 'dotenv';
dotenv.config();

import assert from 'assert';
import axios from 'axios';
import express from 'express';
import fs from 'fs';
import http from 'http';
import jwt from 'jsonwebtoken';
import path from 'path';
import sequelize from '../config/database.js';
import { Booking, Expert, LearningResource, User } from '../models/index.js';
import bookingRoutes from '../routes/booking_routes.js';
import expertRoutes from '../routes/expert_routes.js';

async function runLearningResourcesVerification() {
  console.log('🧪 Starting Shared Learning Resources API Verification Tests...');
  const originalAxiosPost = axios.post;
  let server;
  const cleanup = {
    resourceIds: [],
    bookingIds: [],
    expertIds: [],
    userIds: [],
  };

  try {
    await sequelize.authenticate();
    await Booking.sync({ alter: true });
    await LearningResource.sync({ alter: true });
    console.log('✅ Database connected and tables synced');

    const suffix = Date.now();
    const expertUser = await User.create({
      name: 'Resource Expert',
      email: `res_expert_${suffix}@example.com`,
      phone: '9876522201',
      password: 'hashedpassword123',
      role: 'expert',
    });
    cleanup.userIds.push(expertUser.id);

    const expertProfile = await Expert.create({
      userId: expertUser.id,
      title: 'Staff Systems Architect',
      category: 'Technology',
      experienceYears: 8,
      pricePerHour: 2000,
      skills: ['Flutter', 'Node.js'],
    });
    cleanup.expertIds.push(expertProfile.id);

    const learnerUser = await User.create({
      name: 'Booked Learner',
      email: `res_learner_${suffix}@example.com`,
      phone: '9876522202',
      password: 'hashedpassword123',
      role: 'learner',
    });
    const strangerUser = await User.create({
      name: 'Unbooked Learner',
      email: `res_stranger_${suffix}@example.com`,
      phone: '9876522203',
      password: 'hashedpassword123',
      role: 'learner',
    });
    cleanup.userIds.push(learnerUser.id, strangerUser.id);

    const booking = await Booking.create({
      learnerId: learnerUser.id,
      expertId: expertUser.id,
      sessionType: 'video',
      date: '2026-11-24',
      timeSlot: '16:00:00',
      durationMinutes: 60,
      topic: 'Clean Architecture Deep Dive',
      sessionSummary: 'Reviewed repository abstractions, offline sync, and automated test coverage.',
      bookingStatus: 'COMPLETED',
      paymentStatus: 'PAID',
      amount: 2000,
    });
    cleanup.bookingIds.push(booking.id);

    const expertToken = jwt.sign(
      { id: expertUser.id, role: 'expert', email: expertUser.email },
      process.env.JWT_SECRET,
      { expiresIn: '1h', algorithm: 'HS256' }
    );
    const learnerToken = jwt.sign(
      { id: learnerUser.id, role: 'learner', email: learnerUser.email },
      process.env.JWT_SECRET,
      { expiresIn: '1h', algorithm: 'HS256' }
    );
    const strangerToken = jwt.sign(
      { id: strangerUser.id, role: 'learner', email: strangerUser.email },
      process.env.JWT_SECRET,
      { expiresIn: '1h', algorithm: 'HS256' }
    );

    const app = express();
    app.use(express.json());
    app.use('/v1/experts', expertRoutes);
    app.use('/v1/bookings', bookingRoutes);

    server = http.createServer(app);
    await new Promise((resolve) => server.listen(0, '127.0.0.1', resolve));
    const { port } = server.address();
    const baseUrl = `http://127.0.0.1:${port}/v1`;

    // 1. Upload resource PDF via /v1/experts/resources/upload (stubbed Cloudinary transport)
    console.log('1️⃣ Testing POST /v1/experts/resources/upload + temp file cleanup...');
    const resourcesDir = path.resolve('uploads/resources');
    const beforeFiles = fs.existsSync(resourcesDir) ? new Set(fs.readdirSync(resourcesDir)) : new Set();

    axios.post = async (url, formData) => {
      assert.ok(url.includes('/raw/upload'));
      assert.strictEqual(formData.get('folder'), 'expert_on_floor/resources');
      return {
        data: {
          secure_url: 'https://res.cloudinary.com/demo/raw/upload/v1/notes.pdf',
          public_id: 'expert_on_floor/resources/res_test.pdf',
          bytes: 2048,
          resource_type: 'raw',
        },
      };
    };

    const form = new FormData();
    form.append(
      'resourceFile',
      new Blob([Buffer.from('%PDF-1.4\n1 0 obj<<>>endobj\ntrailer<<>>\n%%EOF')], {
        type: 'application/pdf',
      }),
      'notes.pdf'
    );
    const uploadRes = await fetch(`${baseUrl}/experts/resources/upload`, {
      method: 'POST',
      headers: { Authorization: `Bearer ${expertToken}` },
      body: form,
    });
    const uploadBody = await uploadRes.json();
    assert.strictEqual(uploadRes.status, 200);
    assert.strictEqual(uploadBody.success, true);
    assert.strictEqual(
      uploadBody.data.fileUrl,
      'https://res.cloudinary.com/demo/raw/upload/v1/notes.pdf'
    );
    assert.strictEqual(uploadBody.data.fileType, 'pdf');

    const afterFiles = fs.existsSync(resourcesDir) ? new Set(fs.readdirSync(resourcesDir)) : new Set();
    const leaked = [...afterFiles].filter((f) => !beforeFiles.has(f));
    assert.strictEqual(leaked.length, 0, 'Temporary resource file must be unlinked after upload');
    console.log('✅ File upload & temp cleanup verified');

    // 2. Expert publishes Public & Mentees-Only resources
    console.log('2️⃣ Testing POST / GET / PUT / DELETE /v1/experts/resources...');
    const createPrivate = await fetch(`${baseUrl}/experts/resources`, {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${expertToken}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        title: 'Clean Arch Cheat Sheet PDF',
        description: 'Key layer boundaries and test doubles guide.',
        category: 'Architecture',
        fileType: 'pdf',
        url: uploadBody.data.fileUrl,
        fileSizeLabel: uploadBody.data.fileSizeLabel,
        isMenteeOnly: true,
        bookingId: booking.id,
      }),
    });
    const privBody = await createPrivate.json();
    assert.strictEqual(createPrivate.status, 201);
    cleanup.resourceIds.push(privBody.data.id);

    const createPublic = await fetch(`${baseUrl}/experts/resources`, {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${expertToken}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        title: 'Flutter Starter Repo',
        description: 'Open-source repository template.',
        category: 'Code Templates',
        fileType: 'code',
        url: 'https://github.com/example/flutter-starter',
        isMenteeOnly: false,
      }),
    });
    const pubBody = await createPublic.json();
    assert.strictEqual(createPublic.status, 201);
    cleanup.resourceIds.push(pubBody.data.id);

    const listRes = await fetch(`${baseUrl}/experts/resources`, {
      headers: { Authorization: `Bearer ${expertToken}` },
    });
    const listBody = await listRes.json();
    assert.strictEqual(listRes.status, 200);
    assert.strictEqual(listBody.data.length, 2);
    assert.strictEqual(listBody.stats.totalItems, 2);
    assert.strictEqual(listBody.stats.menteeOnlyCount, 1);

    // 3. Learner fetches session summary + shared resources via GET /v1/bookings/:id/resources
    console.log('3️⃣ Testing GET /v1/bookings/:id/resources for booked learner vs stranger...');
    const learnerBookingRes = await fetch(`${baseUrl}/bookings/${booking.id}/resources`, {
      headers: { Authorization: `Bearer ${learnerToken}` },
    });
    const learnerBookingBody = await learnerBookingRes.json();
    assert.strictEqual(learnerBookingRes.status, 200);
    assert.strictEqual(
      learnerBookingBody.data.sessionSummary,
      'Reviewed repository abstractions, offline sync, and automated test coverage.'
    );
    assert.strictEqual(learnerBookingBody.data.resources.length, 2);

    const strangerBookingRes = await fetch(`${baseUrl}/bookings/${booking.id}/resources`, {
      headers: { Authorization: `Bearer ${strangerToken}` },
    });
    assert.strictEqual(strangerBookingRes.status, 403);
    console.log('✅ Session resources endpoint & authorization verified');

    // 4. Download tracking authorization & atomic increment
    console.log('4️⃣ Testing POST /v1/experts/resources/:id/download...');
    const strangerDl = await fetch(`${baseUrl}/experts/resources/${privBody.data.id}/download`, {
      method: 'POST',
      headers: { Authorization: `Bearer ${strangerToken}` },
    });
    assert.strictEqual(strangerDl.status, 403);

    const learnerDl = await fetch(`${baseUrl}/experts/resources/${privBody.data.id}/download`, {
      method: 'POST',
      headers: { Authorization: `Bearer ${learnerToken}` },
    });
    const learnerDlBody = await learnerDl.json();
    assert.strictEqual(learnerDl.status, 200);
    assert.strictEqual(learnerDlBody.data.downloads, 1);
    console.log('✅ Download tracking & private resource guard verified');

    // 5. Update visibility & Delete
    const updRes = await fetch(`${baseUrl}/experts/resources/${privBody.data.id}`, {
      method: 'PUT',
      headers: {
        Authorization: `Bearer ${expertToken}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({ isMenteeOnly: false }),
    });
    const updBody = await updRes.json();
    assert.strictEqual(updRes.status, 200);
    assert.strictEqual(updBody.data.isMenteeOnly, false);

    const delRes = await fetch(`${baseUrl}/experts/resources/${pubBody.data.id}`, {
      method: 'DELETE',
      headers: { Authorization: `Bearer ${expertToken}` },
    });
    assert.strictEqual(delRes.status, 200);
    cleanup.resourceIds = cleanup.resourceIds.filter((id) => id !== pubBody.data.id);
    console.log('✅ Resource visibility toggle & deletion verified');

    console.log('\n🎉 ALL SHARED LEARNING RESOURCES BACKEND TESTS PASSED!');
  } finally {
    axios.post = originalAxiosPost;
    if (cleanup.resourceIds.length) {
      await LearningResource.destroy({ where: { id: cleanup.resourceIds } }).catch(() => {});
    }
    if (cleanup.bookingIds.length) {
      await Booking.destroy({ where: { id: cleanup.bookingIds } }).catch(() => {});
    }
    if (cleanup.expertIds.length) {
      await Expert.destroy({ where: { id: cleanup.expertIds } }).catch(() => {});
    }
    if (cleanup.userIds.length) {
      await User.destroy({ where: { id: cleanup.userIds } }).catch(() => {});
    }
    if (server) {
      await new Promise((resolve) => server.close(resolve));
    }
    await sequelize.close();
  }
}

runLearningResourcesVerification().catch((err) => {
  console.error('❌ Test failed:', err);
  process.exit(1);
});
