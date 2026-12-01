import dotenv from 'dotenv';
dotenv.config();

import sequelize from '../config/database.js';
import { User, Expert, Booking } from '../models/index.js';
import expertRoutes from '../routes/expert_routes.js';
import jwt from 'jsonwebtoken';
import http from 'http';
import express from 'express';

function daysAgoStr(daysAgo) {
  const d = new Date(Date.now() - daysAgo * 86400000);
  return d.toISOString().split('T')[0];
}

async function runAnalyticsTests() {
  console.log('🧪 Starting Expert Booking Analytics API Verification Tests...');
  let server;
  try {
    await sequelize.authenticate();
    console.log('✅ Database connected');

    let expertUser = await User.findOne({ where: { email: 'test_analytics_expert@example.com' } });
    if (!expertUser) {
      expertUser = await User.create({
        name: 'Test Analytics Expert',
        email: 'test_analytics_expert@example.com',
        password: 'hashedpassword123',
        role: 'expert'
      });
    }

    let learner1 = await User.findOne({ where: { email: 'test_analytics_learner1@example.com' } });
    if (!learner1) {
      learner1 = await User.create({
        name: 'Analytics Learner One',
        email: 'test_analytics_learner1@example.com',
        password: 'hashedpassword123',
        role: 'learner'
      });
    }

    let learner2 = await User.findOne({ where: { email: 'test_analytics_learner2@example.com' } });
    if (!learner2) {
      learner2 = await User.create({
        name: 'Analytics Learner Two',
        email: 'test_analytics_learner2@example.com',
        password: 'hashedpassword123',
        role: 'learner'
      });
    }

    let expertProfile = await Expert.findOne({ where: { userId: expertUser.id } });
    if (!expertProfile) {
      expertProfile = await Expert.create({
        userId: expertUser.id,
        title: 'Analytics Mentor',
        category: 'Technology',
        experienceYears: 6,
        pricePerHour: 1000,
        skills: ['Architecture']
      });
    }

    // Clear previous test bookings for clean assertions
    await Booking.destroy({ where: { expertId: expertUser.id }, force: true });

    // Seed controlled bookings within Last 30 Days
    await Booking.bulkCreate([
      {
        learnerId: learner1.id,
        expertId: expertUser.id,
        sessionType: 'video',
        date: daysAgoStr(2),
        timeSlot: '14:00:00',
        durationMinutes: 60,
        topic: 'System Design',
        bookingStatus: 'COMPLETED',
        paymentStatus: 'PAID',
        amount: 1500
      },
      {
        learnerId: learner1.id,
        expertId: expertUser.id,
        sessionType: 'video',
        date: daysAgoStr(8),
        timeSlot: '14:00:00',
        durationMinutes: 60,
        topic: 'Follow-up Architecture',
        bookingStatus: 'CONFIRMED',
        paymentStatus: 'PAID',
        amount: 1500
      },
      {
        learnerId: learner2.id,
        expertId: expertUser.id,
        sessionType: 'chat',
        date: daysAgoStr(15),
        timeSlot: '10:00:00',
        durationMinutes: 30,
        topic: 'Quick Code Review',
        bookingStatus: 'COMPLETED',
        paymentStatus: 'PAID',
        amount: 750
      },
      {
        learnerId: learner2.id,
        expertId: expertUser.id,
        sessionType: 'audio',
        date: daysAgoStr(20),
        timeSlot: '16:00:00',
        durationMinutes: 45,
        topic: 'Career Advice',
        bookingStatus: 'REJECTED',
        paymentStatus: 'UNPAID',
        amount: 1000
      }
    ]);

    // Seed 1 older booking in Last Quarter (60 days ago, outside 30d)
    const oldBooking = await Booking.create({
      learnerId: learner2.id,
      expertId: expertUser.id,
      sessionType: 'video',
      date: daysAgoStr(60),
      timeSlot: '11:00:00',
      durationMinutes: 60,
      topic: 'Legacy Audit',
      bookingStatus: 'COMPLETED',
      paymentStatus: 'PAID',
      amount: 2000
    });
    // Backdate createdAt outside 30d window so OR condition won't pull it into 30d
    await sequelize.query(
      'UPDATE bookings SET created_at = :oldDate WHERE id = :id',
      {
        replacements: {
          oldDate: new Date(Date.now() - 60 * 86400000),
          id: oldBooking.id
        }
      }
    );

    const secret = process.env.JWT_SECRET || 'test_jwt_secret';
    const token = jwt.sign({ id: expertUser.id, email: expertUser.email, role: 'expert' }, secret, { expiresIn: '1h' });

    const app = express();
    app.use(express.json());
    app.use('/v1/experts', expertRoutes);

    server = http.createServer(app);
    await new Promise((resolve) => server.listen(0, resolve));
    const port = server.address().port;
    const baseUrl = `http://localhost:${port}/v1`;
    console.log(`📡 Test server listening on port ${port}`);

    // 1. Test range=30d
    console.log('\n--- 1. GET /v1/experts/analytics?range=30d ---');
    let res = await fetch(`${baseUrl}/experts/analytics?range=30d`, {
      headers: { Authorization: `Bearer ${token}` }
    });
    let body = await res.json();
    if (res.status !== 200 || !body.success) throw new Error(`30d failed: ${JSON.stringify(body)}`);
    const d30 = body.data;
    if (d30.summary.totalBookings !== 4) throw new Error(`Expected 4 bookings in 30d, got ${d30.summary.totalBookings}`);
    if (d30.summary.acceptanceRate !== 75.0) throw new Error(`Expected 75.0 acceptanceRate, got ${d30.summary.acceptanceRate}`);
    if (d30.summary.averageDurationMinutes !== 49) throw new Error(`Expected avg duration 49, got ${d30.summary.averageDurationMinutes}`);
    if (d30.summary.totalRevenue !== 3750) throw new Error(`Expected revenue 3750, got ${d30.summary.totalRevenue}`);
    if (d30.summary.repeatLearnerRate !== 100.0) throw new Error(`Expected repeatLearnerRate 100, got ${d30.summary.repeatLearnerRate}`);
    if (d30.insights.peakTimeSlot !== '14:00:00') throw new Error(`Expected peakTimeSlot 14:00:00, got ${d30.insights.peakTimeSlot}`);
    if (d30.timeline.length !== 4) throw new Error(`Expected 4 weekly buckets, got ${d30.timeline.length}`);
    console.log('  ✅ 30d analytics metrics verified accurately.');

    // 2. Test range=90d
    console.log('\n--- 2. GET /v1/experts/analytics?range=90d ---');
    res = await fetch(`${baseUrl}/experts/analytics?range=90d`, {
      headers: { Authorization: `Bearer ${token}` }
    });
    body = await res.json();
    if (res.status !== 200 || body.data.summary.totalBookings !== 5) {
      throw new Error(`Expected 5 bookings in 90d, got ${JSON.stringify(body.data)}`);
    }
    if (body.data.timeline.length !== 3) throw new Error('Expected 3 monthly buckets in 90d');
    console.log('  ✅ 90d analytics metrics verified accurately.');

    // 3. Test custom invalid validation
    console.log('\n--- 3. GET /v1/experts/analytics?range=custom validation ---');
    res = await fetch(`${baseUrl}/experts/analytics?range=custom`, {
      headers: { Authorization: `Bearer ${token}` }
    });
    if (res.status !== 400) throw new Error(`Expected 400 for missing custom dates, got ${res.status}`);
    console.log('  ✅ Custom date validation passed.');

    // Cleanup test bookings
    await Booking.destroy({ where: { expertId: expertUser.id }, force: true });

    server.close();
    console.log('\n=================================================');
    console.log('🎉 ALL EXPERT BOOKING ANALYTICS API TESTS PASSED!');
    console.log('=================================================');
    process.exit(0);
  } catch (err) {
    console.error('❌ Test failed:', err);
    if (server) server.close();
    process.exit(1);
  }
}

runAnalyticsTests();
