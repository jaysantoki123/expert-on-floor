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
import { Booking, Conversation, Message, User } from '../models/index.js';
import chatRoutes from '../routes/chat_routes.js';
import callRoutes from '../routes/call_routes.js';

async function runBookingGateTests() {
  console.log('🧪 Starting Booking-Gated Communication Tests...');
  let server;
  const cleanup = { userIds: [], bookingIds: [], convIds: [] };

  try {
    await sequelize.authenticate();
    const suffix = Date.now();
    const learner = await User.create({
      name: 'Gate Learner',
      email: `gate_learner_${suffix}@example.com`,
      password: 'hashedpassword',
      role: 'learner',
    });
    const expert = await User.create({
      name: 'Gate Expert',
      email: `gate_expert_${suffix}@example.com`,
      password: 'hashedpassword',
      role: 'expert',
    });
    cleanup.userIds.push(learner.id, expert.id);

    const token = jwt.sign(
      { id: learner.id, role: 'learner', email: learner.email },
      process.env.JWT_SECRET || 'your-secret-key-change-in-production',
      { expiresIn: '1h', algorithm: 'HS256' }
    );

    const app = express();
    app.use(express.json());
    app.use('/v1', chatRoutes);
    app.use('/v1/calls', callRoutes);

    server = http.createServer(app);
    await new Promise((resolve) => server.listen(0, resolve));
    const port = server.address().port;
    const client = axios.create({
      baseURL: `http://127.0.0.1:${port}/v1`,
      headers: { Authorization: `Bearer ${token}` },
      validateStatus: () => true,
    });

    // 1. No booking -> 403 on conversation creation, empty allowedModes
    const access0 = await client.get(`/calls/access-with/${expert.id}`);
    assert.strictEqual(access0.status, 200);
    assert.strictEqual(access0.data.data.hasConfirmedBooking, false);
    assert.deepStrictEqual(access0.data.data.allowedModes, []);

    const conv0 = await client.post(`/conversations/with/${expert.id}`);
    assert.strictEqual(conv0.status, 403);
    assert.strictEqual(conv0.data.code, 'BOOKING_REQUIRED');
    console.log('✅ Blocked unbooked conversation creation with 403 BOOKING_REQUIRED');

    // 2. Confirmed AUDIO booking -> audio allowed, chat blocked
    const audioBooking = await Booking.create({
      learnerId: learner.id,
      expertId: expert.id,
      sessionType: 'audio',
      date: '2026-12-05',
      timeSlot: '10:00:00',
      durationMinutes: 30,
      topic: 'Voice Advice',
      bookingStatus: 'CONFIRMED',
      paymentStatus: 'PAID',
      amount: 500,
    });
    cleanup.bookingIds.push(audioBooking.id);

    const accessAudio = await client.get(`/calls/access-with/${expert.id}`);
    assert.strictEqual(accessAudio.data.data.hasConfirmedBooking, true);
    assert.deepStrictEqual(accessAudio.data.data.allowedModes, ['audio']);

    const convAudio = await client.post(`/conversations/with/${expert.id}`);
    assert.strictEqual(convAudio.status, 201);
    cleanup.convIds.push(convAudio.data.data.id);

    const msgBlocked = await client.post('/messages', {
      conversationId: convAudio.data.data.id,
      text: 'Hello without chat booking',
    });
    assert.strictEqual(msgBlocked.status, 403);
    assert.strictEqual(msgBlocked.data.code, 'CHAT_NOT_BOOKED');
    console.log('✅ Audio booking unlocks audio mode while blocking chat messages (403 CHAT_NOT_BOOKED)');

    // 3. Confirmed CHAT booking -> chat allowed
    const chatBooking = await Booking.create({
      learnerId: learner.id,
      expertId: expert.id,
      sessionType: 'chat',
      date: '2026-12-06',
      timeSlot: '11:00:00',
      durationMinutes: 30,
      topic: 'Chat Advice',
      bookingStatus: 'CONFIRMED',
      paymentStatus: 'PAID',
      amount: 300,
    });
    cleanup.bookingIds.push(chatBooking.id);

    const msgAllowed = await client.post('/messages', {
      conversationId: convAudio.data.data.id,
      text: 'Hello with confirmed chat booking!',
    });
    assert.strictEqual(msgAllowed.status, 201);
    console.log('✅ Confirmed chat booking unlocks messaging (201 Created)');

    console.log('\n🎉 ALL BOOKING-GATED COMMUNICATION TESTS PASSED!');
  } finally {
    if (server) await new Promise((resolve) => server.close(resolve));
    try {
      if (cleanup.convIds.length) {
        await Message.destroy({ where: { conversationId: cleanup.convIds } });
        await Conversation.destroy({ where: { id: cleanup.convIds } });
      }
      if (cleanup.bookingIds.length) {
        await Booking.destroy({ where: { id: cleanup.bookingIds } });
      }
      if (cleanup.userIds.length) {
        await User.destroy({ where: { id: cleanup.userIds } });
      }
    } catch (_) {}
  }
}

runBookingGateTests()
  .then(() => process.exit(0))
  .catch((err) => {
    console.error('❌ Test failed:', err);
    process.exit(1);
  });
