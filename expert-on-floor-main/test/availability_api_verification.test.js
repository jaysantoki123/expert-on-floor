import dotenv from 'dotenv';
dotenv.config();

import sequelize from '../config/database.js';
import { User, Expert } from '../models/index.js';
import expertRoutes from '../routes/expert_routes.js';
import bookingRoutes from '../routes/booking_routes.js';
import jwt from 'jsonwebtoken';
import http from 'http';
import express from 'express';

async function runAvailabilityTests() {
  console.log('🧪 Starting Expert Availability API Verification Tests...');

  let server;
  try {
    await sequelize.authenticate();
    console.log('✅ Database connected');

    // Create or find isolated test users so seeded experts remain untouched
    let expertUser = await User.findOne({ where: { email: 'test_avail_expert@example.com' } });
    if (!expertUser) {
      expertUser = await User.create({
        name: 'Test Availability Expert',
        email: 'test_avail_expert@example.com',
        password: 'hashedpassword123',
        role: 'expert'
      });
    }

    let learnerUser = await User.findOne({ where: { email: 'test_avail_learner@example.com' } });
    if (!learnerUser) {
      learnerUser = await User.create({
        name: 'Test Availability Learner',
        email: 'test_avail_learner@example.com',
        password: 'hashedpassword123',
        role: 'learner'
      });
    }

    // Reset expert profile to legacy format first to verify legacy normalization
    let expertProfile = await Expert.findOne({ where: { userId: expertUser.id } });
    if (!expertProfile) {
      expertProfile = await Expert.create({
        userId: expertUser.id,
        title: 'Test Expert',
        category: 'Technology',
        experienceYears: 5,
        pricePerHour: 1000,
        skills: ['Flutter'],
        isAvailable: true,
        availability: {
          monday: ['10:00-12:00'],
          friday: ['14:00-17:00']
        }
      });
    } else {
      expertProfile.isAvailable = true;
      expertProfile.availability = {
        monday: ['10:00-12:00'],
        friday: ['14:00-17:00']
      };
      await expertProfile.save();
    }

    const secret = process.env.JWT_SECRET || 'test_jwt_secret';
    const expertToken = jwt.sign({ id: expertUser.id, email: expertUser.email, role: 'expert' }, secret, { expiresIn: '1h' });
    const learnerToken = jwt.sign({ id: learnerUser.id, email: learnerUser.email, role: 'learner' }, secret, { expiresIn: '1h' });

    const app = express();
    app.use(express.json());
    app.use('/v1/experts', expertRoutes);
    app.use('/v1/bookings', bookingRoutes);

    server = http.createServer(app);
    await new Promise((resolve) => server.listen(0, resolve));
    const port = server.address().port;
    const baseUrl = `http://localhost:${port}/v1`;
    console.log(`📡 Test server listening on port ${port}`);

    // 1. GET /v1/experts/availability (Self endpoint normalizing legacy format)
    console.log('\n--- 1. GET /v1/experts/availability (legacy normalization) ---');
    let res = await fetch(`${baseUrl}/experts/availability`, {
      headers: { Authorization: `Bearer ${expertToken}` }
    });
    let data = await res.json();
    if (res.status !== 200 || !data.success) throw new Error(`GET /experts/availability failed: ${JSON.stringify(data)}`);
    if (data.data.weeklySchedule?.monday?.[0] !== '10:00-12:00' || data.data.vacationMode !== false) {
      throw new Error(`Unexpected normalized data: ${JSON.stringify(data.data)}`);
    }
    console.log('  ✅ Normalized legacy schedule properly.');

    // 2. PUT /v1/experts/availability (Update weekly schedule, dateOverrides, blockedDates)
    console.log('\n--- 2. PUT /v1/experts/availability ---');
    const payload = {
      vacationMode: false,
      weeklySchedule: {
        monday: ['09:00-12:00', '14:00-17:00'],
        tuesday: ['10:00-16:00'],
        wednesday: [],
        thursday: ['11:00-15:00'],
        friday: ['09:00-13:00'],
        saturday: [],
        sunday: []
      },
      blockedDates: ['2026-12-25'],
      dateOverrides: {
        '2026-12-20': ['10:00-14:00']
      }
    };
    res = await fetch(`${baseUrl}/experts/availability`, {
      method: 'PUT',
      headers: {
        Authorization: `Bearer ${expertToken}`,
        'Content-Type': 'application/json'
      },
      body: JSON.stringify(payload)
    });
    data = await res.json();
    if (res.status !== 200 || !data.success) throw new Error(`PUT /experts/availability failed: ${JSON.stringify(data)}`);
    if (data.data.weeklySchedule.monday.length !== 2 || data.data.blockedDates[0] !== '2026-12-25') {
      throw new Error(`PUT response mismatch: ${JSON.stringify(data.data)}`);
    }
    console.log('  ✅ Saved structured availability successfully.');

    // 3. Invalid time range validation
    console.log('\n--- 3. Validate invalid time range rejection ---');
    res = await fetch(`${baseUrl}/experts/availability`, {
      method: 'PUT',
      headers: {
        Authorization: `Bearer ${expertToken}`,
        'Content-Type': 'application/json'
      },
      body: JSON.stringify({
        weeklySchedule: { monday: ['17:00-09:00'] }
      })
    });
    if (res.status !== 400) throw new Error(`Expected 400 for invalid range, got ${res.status}`);
    console.log('  ✅ Invalid range correctly rejected with 400.');

    // 4. POST & DELETE /v1/experts/availability/block-date
    console.log('\n--- 4. POST & DELETE /v1/experts/availability/block-date ---');
    res = await fetch(`${baseUrl}/experts/availability/block-date`, {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${expertToken}`,
        'Content-Type': 'application/json'
      },
      body: JSON.stringify({ date: '2026-12-26' })
    });
    data = await res.json();
    if (res.status !== 200 || !data.data.blockedDates.includes('2026-12-26')) {
      throw new Error(`Block date failed: ${JSON.stringify(data)}`);
    }

    // Verify Learner booking is rejected on blocked date
    res = await fetch(`${baseUrl}/bookings`, {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${learnerToken}`,
        'Content-Type': 'application/json'
      },
      body: JSON.stringify({
        expertId: expertProfile.id,
        sessionType: 'video',
        date: '2026-12-26',
        timeSlot: '10:00:00',
        durationMinutes: 60,
        topic: 'Test blocked date'
      })
    });
    data = await res.json();
    if (res.status !== 400 || !data.message.toLowerCase().includes('blocked')) {
      throw new Error(`Expected blocked date rejection on booking, got ${res.status}: ${JSON.stringify(data)}`);
    }
    console.log('  ✅ Blocked date enforced in booking creation.');

    // Unblock 2026-12-26
    res = await fetch(`${baseUrl}/experts/availability/block-date/2026-12-26`, {
      method: 'DELETE',
      headers: { Authorization: `Bearer ${expertToken}` }
    });
    data = await res.json();
    if (res.status !== 200 || data.data.blockedDates.includes('2026-12-26')) {
      throw new Error(`Unblock date failed: ${JSON.stringify(data)}`);
    }
    console.log('  ✅ Date unblocked successfully.');

    // 5. PATCH /v1/experts/availability/vacation-mode
    console.log('\n--- 5. PATCH /v1/experts/availability/vacation-mode ---');
    res = await fetch(`${baseUrl}/experts/availability/vacation-mode`, {
      method: 'PATCH',
      headers: {
        Authorization: `Bearer ${expertToken}`,
        'Content-Type': 'application/json'
      },
      body: JSON.stringify({ vacationMode: true })
    });
    data = await res.json();
    if (res.status !== 200 || data.data.vacationMode !== true || data.data.isAvailable !== false) {
      throw new Error(`Enable vacation mode failed: ${JSON.stringify(data)}`);
    }

    // Verify booking rejected when on vacation
    res = await fetch(`${baseUrl}/bookings`, {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${learnerToken}`,
        'Content-Type': 'application/json'
      },
      body: JSON.stringify({
        expertId: expertProfile.id,
        sessionType: 'video',
        date: '2026-12-28',
        timeSlot: '10:00:00',
        durationMinutes: 60,
        topic: 'Test vacation mode'
      })
    });
    data = await res.json();
    if (res.status !== 400 || !data.message.toLowerCase().includes('vacation')) {
      throw new Error(`Expected vacation mode rejection on booking, got ${res.status}: ${JSON.stringify(data)}`);
    }

    // Disable vacation mode
    res = await fetch(`${baseUrl}/experts/availability/vacation-mode`, {
      method: 'PATCH',
      headers: {
        Authorization: `Bearer ${expertToken}`,
        'Content-Type': 'application/json'
      },
      body: JSON.stringify({ vacationMode: false })
    });
    data = await res.json();
    if (res.status !== 200 || data.data.vacationMode !== false || data.data.isAvailable !== true) {
      throw new Error(`Disable vacation mode failed: ${JSON.stringify(data)}`);
    }
    console.log('  ✅ Vacation mode toggle and booking enforcement passed.');

    // 6. GET /v1/experts/:id/availability works with BOTH expertProfile.id AND expertUser.id
    console.log('\n--- 6. GET /v1/experts/:id/availability (by profileId and userId) ---');
    for (const lookupId of [expertProfile.id, expertUser.id]) {
      res = await fetch(`${baseUrl}/experts/${lookupId}/availability`);
      data = await res.json();
      if (res.status !== 200 || !data.success || data.data.weeklySchedule?.tuesday?.[0] !== '10:00-16:00') {
        throw new Error(`GET /experts/${lookupId}/availability failed: ${JSON.stringify(data)}`);
      }
    }
    console.log('  ✅ Lookup works cleanly for both expertProfile.id and userId.');

    server.close();
    console.log('\n=================================================');
    console.log('🎉 ALL EXPERT AVAILABILITY API TESTS PASSED!');
    console.log('=================================================');
    process.exit(0);
  } catch (err) {
    console.error('❌ Test failed:', err);
    if (server) server.close();
    process.exit(1);
  }
}

runAvailabilityTests();
