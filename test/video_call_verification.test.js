import dotenv from 'dotenv';
dotenv.config();

import assert from 'assert';
import http from 'http';
import express from 'express';
import jwt from 'jsonwebtoken';
import path from 'path';
import { User, Booking, Conversation } from '../models/index.js';
import callRoutes from '../routes/call_routes.js';
import { initSocket, getIO, getActiveCallForUser } from '../config/socket.js';

async function runVideoCallVerification() {
  console.log('🎥 Starting WebRTC Video Call Backend Verification...\n');
  let server;

  // Stub Sequelize lookups so verification runs without requiring a live MySQL server
  const caller = { id: 101, name: 'Test Learner', email: 'learner@test.local', role: 'learner', profileImage: null };
  const recipient = { id: 202, name: 'Test Expert', email: 'expert@test.local', role: 'learner', profileImage: null };
  const outsider = { id: 303, name: 'Outsider', email: 'outsider@test.local', role: 'learner', profileImage: null };

  const origUserFindByPk = User.findByPk;
  const origBookingFindByPk = Booking.findByPk;
  const origConvFindAll = Conversation.findAll;

  User.findByPk = async (id) => [caller, recipient, outsider].find((u) => u.id === Number(id)) || null;
  Conversation.findAll = async () => [];
  Booking.findByPk = async (id) => {
    if (Number(id) === 55) {
      return {
        id: 55,
        learnerId: caller.id,
        expertId: recipient.id,
        sessionType: 'video',
        bookingStatus: 'CONFIRMED',
        learner: caller,
        expert: recipient
      };
    }
    if (Number(id) === 56) {
      return {
        id: 56,
        learnerId: caller.id,
        expertId: recipient.id,
        sessionType: 'audio',
        bookingStatus: 'CONFIRMED',
        learner: caller,
        expert: recipient
      };
    }
    return null;
  };

  try {
    const jwtSecret = process.env.JWT_SECRET || 'test_jwt_secret_for_verification';
    process.env.JWT_SECRET = jwtSecret;

    const callerToken = jwt.sign({ id: caller.id, role: caller.role }, jwtSecret, { expiresIn: '1h', algorithm: 'HS256' });
    const outsiderToken = jwt.sign({ id: outsider.id, role: outsider.role }, jwtSecret, { expiresIn: '1h', algorithm: 'HS256' });

    const app = express();
    app.use(express.json());
    app.use('/v1/calls', callRoutes);
    app.get('/video-call-test', (req, res) => {
      res.sendFile(path.resolve('public/video-call.html'));
    });
    app.get('/voice-call-test', (req, res) => {
      res.sendFile(path.resolve('public/video-call.html'));
    });

    server = http.createServer(app);
    initSocket(server);
    await new Promise((resolve) => server.listen(0, resolve));
    const { port } = server.address();
    const baseUrl = `http://127.0.0.1:${port}`;

    // 1. Test /v1/calls/config
    const configRes = await fetch(`${baseUrl}/v1/calls/config`, {
      headers: { Authorization: `Bearer ${callerToken}` }
    });
    assert.strictEqual(configRes.status, 200, 'GET /v1/calls/config should return 200');
    const configJson = await configRes.json();
    assert.strictEqual(configJson.success, true);
    assert(Array.isArray(configJson.data.supportedCallTypes) && configJson.data.supportedCallTypes.includes('audio') && configJson.data.supportedCallTypes.includes('video'), 'Should support video and audio call types');
    assert(Array.isArray(configJson.data.iceServers) && configJson.data.iceServers.length >= 2, 'Should return STUN ICE servers');
    console.log('  ✅ GET /v1/calls/config returned ICE servers:', configJson.data.iceServers.length);

    // 2. Test /v1/calls/active (idle)
    const activeRes = await fetch(`${baseUrl}/v1/calls/active`, {
      headers: { Authorization: `Bearer ${callerToken}` }
    });
    assert.strictEqual(activeRes.status, 200);
    const activeJson = await activeRes.json();
    assert.strictEqual(activeJson.data, null, 'Active call should initially be null');
    console.log('  ✅ GET /v1/calls/active returned null when idle');

    // 3. Test /v1/calls/booking/:id/access (authorized + unauthorized)
    const accessOk = await fetch(`${baseUrl}/v1/calls/booking/55/access`, {
      headers: { Authorization: `Bearer ${callerToken}` }
    });
    assert.strictEqual(accessOk.status, 200, 'Authorized booking participant should get 200');
    const accessOkJson = await accessOk.json();
    assert.strictEqual(accessOkJson.data.roomId, 'booking_55');
    assert.strictEqual(accessOkJson.data.peer.id, recipient.id);

    const accessForbidden = await fetch(`${baseUrl}/v1/calls/booking/55/access`, {
      headers: { Authorization: `Bearer ${outsiderToken}` }
    });
    assert.strictEqual(accessForbidden.status, 403, 'Outsider should get 403');

    const audioBookingOk = await fetch(`${baseUrl}/v1/calls/booking/56/access`, {
      headers: { Authorization: `Bearer ${callerToken}` }
    });
    assert.strictEqual(audioBookingOk.status, 200, 'Audio booking participant should get 200');
    const audioBookingJson = await audioBookingOk.json();
    assert.strictEqual(audioBookingJson.data.sessionType, 'audio');
    console.log('  ✅ GET /v1/calls/booking/:id/access enforces booking participant auth (video & audio)');

    // 4. Test /video-call-test and /voice-call-test pages
    const pageRes = await fetch(`${baseUrl}/video-call-test`);
    assert.strictEqual(pageRes.status, 200, 'GET /video-call-test should return 200');
    const html = await pageRes.text();
    assert(html.includes('RTCPeerConnection') && html.includes('/socket.io/socket.io.js') && html.includes('remoteAudio'), 'Test page should contain WebRTC, Socket.IO client, and audio element');
    const voicePageRes = await fetch(`${baseUrl}/voice-call-test`);
    assert.strictEqual(voicePageRes.status, 200, 'GET /voice-call-test should return 200');
    console.log('  ✅ GET /video-call-test and /voice-call-test served WebRTC test UI');

    // 5. Verify Socket.IO WebRTC signaling + active call tracking
    const io = getIO();
    const connectionHandler = io._nsps.get('/')?._events['connection'] || io._events?.connection;
    assert(typeof connectionHandler === 'function', 'Socket.IO connection handler should be registered');

    const makeMockSocket = (user) => ({
      id: `sock_${user.id}`,
      user,
      rooms: new Set(),
      eventsReceived: [],
      join(room) {
        this.rooms.add(room);
        if (!io.sockets.adapter.rooms.has(room)) {
          io.sockets.adapter.rooms.set(room, new Set());
        }
        io.sockets.adapter.rooms.get(room).add(this.id);
      },
      leave(room) {
        this.rooms.delete(room);
        io.sockets.adapter.rooms.get(room)?.delete(this.id);
      },
      emit(event, data) {
        this.eventsReceived.push({ event, data });
      },
      handlers: {},
      on(event, handler) {
        this.handlers[event] = handler;
      }
    });

    const callerSocket = makeMockSocket(caller);
    const recipientSocket = makeMockSocket(recipient);
    await connectionHandler(callerSocket);
    await connectionHandler(recipientSocket);

    // Initiate call
    let ackResult = null;
    callerSocket.handlers['call_user'](
      {
        recipientId: recipient.id,
        callType: 'video',
        offer: { type: 'offer', sdp: 'v=0\r\n...' }
      },
      (res) => {
        ackResult = res;
      }
    );

    assert(ackResult?.success === true && ackResult?.callId, 'call_user ack should succeed with callId');
    assert(getActiveCallForUser(caller.id)?.status === 'ringing', 'Caller active call should be ringing');
    assert(getActiveCallForUser(recipient.id)?.status === 'ringing', 'Recipient active call should be ringing');
    console.log('  ✅ Socket call_user created ringing call:', ackResult.callId);

    // Busy check: outsider tries to call recipient while ringing
    const outsiderSocket = makeMockSocket(outsider);
    await connectionHandler(outsiderSocket);
    let busyAck = null;
    outsiderSocket.handlers['call_user'](
      {
        recipientId: recipient.id,
        callType: 'video',
        offer: { type: 'offer', sdp: 'v=0\r\n...' }
      },
      (res) => {
        busyAck = res;
      }
    );
    assert.strictEqual(busyAck?.success, false);
    assert.strictEqual(busyAck?.error, 'USER_BUSY');
    console.log('  ✅ Socket call_user rejects calls to busy users (USER_BUSY)');

    // Answer call
    let answerAck = null;
    recipientSocket.handlers['answer_call'](
      {
        callerId: caller.id,
        callId: ackResult.callId,
        answer: { type: 'answer', sdp: 'v=0\r\n...' }
      },
      (res) => {
        answerAck = res;
      }
    );
    assert(answerAck?.success === true, 'answer_call ack should succeed');
    assert(getActiveCallForUser(caller.id)?.status === 'connected', 'Call status should transition to connected');
    console.log('  ✅ Socket answer_call transitioned call to connected');

    // Disconnect cleanup check
    callerSocket.leave(`user_${caller.id}`);
    callerSocket.handlers['disconnect']();
    assert.strictEqual(getActiveCallForUser(caller.id), null, 'Caller active call should be cleared on disconnect');
    assert.strictEqual(getActiveCallForUser(recipient.id), null, 'Recipient active call should be cleared on peer disconnect');
    console.log('  ✅ Socket disconnect cleans up active call state');

    // Voice-only (audio) call flow check
    await connectionHandler(callerSocket);
    let voiceAck = null;
    callerSocket.handlers['call_user'](
      {
        recipientId: recipient.id,
        callType: 'audio',
        offer: { type: 'offer', sdp: 'v=0\r\n...' }
      },
      (res) => {
        voiceAck = res;
      }
    );
    assert(voiceAck?.success === true && voiceAck?.callId, 'Audio call_user ack should succeed');
    assert.strictEqual(getActiveCallForUser(caller.id)?.callType, 'audio', 'Active callType should be audio');
    callerSocket.handlers['hangup']({ targetId: recipient.id, callId: voiceAck.callId });
    assert.strictEqual(getActiveCallForUser(caller.id), null, 'Audio call should clear on hangup');
    console.log('  ✅ Socket audio-only voice call flow verified');

    console.log('\n🎉 ALL VIDEO CALL VERIFICATION CHECKS PASSED!');
  } finally {
    User.findByPk = origUserFindByPk;
    Booking.findByPk = origBookingFindByPk;
    Conversation.findAll = origConvFindAll;
    if (server) {
      await new Promise((resolve) => server.close(resolve));
    }
  }
}

runVideoCallVerification().catch((err) => {
  console.error('❌ Verification failed:', err);
  process.exit(1);
});
