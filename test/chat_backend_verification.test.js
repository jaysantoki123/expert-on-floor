import dotenv from 'dotenv';
dotenv.config();

import sequelize from '../config/database.js';
import { User, Conversation, Message } from '../models/index.js';
import jwt from 'jsonwebtoken';
import http from 'http';
import express from 'express';
import chatRoutes from '../routes/chat_routes.js';
import { initSocket, getIO } from '../config/socket.js';
import assert from 'assert';
import { Op } from 'sequelize';

async function runTests() {
  console.log('🧪 Starting Chat Backend Verification Tests (Phase 1)...\n');
  let server;
  let testUser1, testUser2, testUser3;

  try {
    await sequelize.authenticate();
    console.log('✅ Database connected');

    // Fetch or create 3 test users
    const users = await User.findAll({ limit: 3 });
    if (users.length < 2) {
      throw new Error('Database must have at least 2 users for chat testing');
    }
    testUser1 = users[0];
    testUser2 = users[1];
    testUser3 = users.length >= 3 ? users[2] : null;

    console.log(`👤 Test User 1: ID ${testUser1.id} (${testUser1.name})`);
    console.log(`👤 Test User 2: ID ${testUser2.id} (${testUser2.name})`);
    if (testUser3) {
      console.log(`👤 Test User 3: ID ${testUser3.id} (${testUser3.name})`);
    }

    const jwtSecret = process.env.JWT_SECRET;
    assert(jwtSecret, 'process.env.JWT_SECRET must be defined');

    const token1 = jwt.sign(
      { id: testUser1.id, email: testUser1.email, role: testUser1.role },
      jwtSecret,
      { expiresIn: '1h', algorithm: 'HS256' }
    );

    const token2 = jwt.sign(
      { id: testUser2.id, email: testUser2.email, role: testUser2.role },
      jwtSecret,
      { expiresIn: '1h', algorithm: 'HS256' }
    );

    const expiredToken = jwt.sign(
      { id: testUser1.id, email: testUser1.email, role: testUser1.role },
      jwtSecret,
      { expiresIn: '-1s', algorithm: 'HS256' }
    );

    // Setup Express & HTTP Server
    const app = express();
    app.use(express.json());
    app.use('/v1', chatRoutes);

    server = http.createServer(app);
    initSocket(server);

    await new Promise((resolve) => server.listen(5007, resolve));
    const baseUrl = 'http://localhost:5007/v1';

    // ==========================================
    // 1. REST Endpoint: POST /v1/conversations/with/:userId
    // ==========================================
    console.log('\n--- 1. REST API: getOrCreateConversation ---');

    // Test 1.1: 401 Unauthorized without token
    console.log('Test 1.1: Reject request without Authorization token');
    let res = await fetch(`${baseUrl}/conversations/with/${testUser2.id}`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' }
    });
    assert.strictEqual(res.status, 401);
    console.log('  ✅ Passed (401 Unauthorized)');

    // Test 1.2: 400 Self-chat rejection
    console.log('Test 1.2: Reject self-chat request');
    res = await fetch(`${baseUrl}/conversations/with/${testUser1.id}`, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'Authorization': `Bearer ${token1}`
      }
    });
    assert.strictEqual(res.status, 400);
    const selfChatBody = await res.json();
    assert.strictEqual(selfChatBody.success, false);
    assert.match(selfChatBody.message, /Cannot start conversation with yourself/i);
    console.log('  ✅ Passed (400 Self-chat rejected)');

    // Test 1.3: 404 Non-existent user
    console.log('Test 1.3: Reject conversation with non-existent user');
    res = await fetch(`${baseUrl}/conversations/with/99999999`, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'Authorization': `Bearer ${token1}`
      }
    });
    assert.strictEqual(res.status, 404);
    console.log('  ✅ Passed (404 User not found)');

    // Test 1.4: Successful get-or-create conversation
    console.log('Test 1.4: Successful getOrCreateConversation returns valid conversation');
    res = await fetch(`${baseUrl}/conversations/with/${testUser2.id}`, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'Authorization': `Bearer ${token1}`
      }
    });
    assert([200, 201].includes(res.status), `Expected 200 or 201, got ${res.status}`);
    const convBody1 = await res.json();
    assert.strictEqual(convBody1.success, true);
    assert(convBody1.data.id, 'Conversation should have an ID');
    assert.strictEqual(convBody1.data.participant.id, testUser2.id);
    const convId = convBody1.data.id;
    console.log(`  ✅ Passed (Conversation ID: ${convId})`);

    // Test 1.5: Idempotency of getOrCreateConversation (subsequent call returns identical conversation ID)
    console.log('Test 1.5: Subsequent getOrCreateConversation returns exact same conversation');
    res = await fetch(`${baseUrl}/conversations/with/${testUser2.id}`, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'Authorization': `Bearer ${token1}`
      }
    });
    assert.strictEqual(res.status, 200);
    const convBody2 = await res.json();
    assert.strictEqual(convBody2.data.id, convId, 'Conversation ID must match existing conversation');
    console.log('  ✅ Passed (Same Conversation ID returned)');

    // Test 1.6: Verify database normalization (participant1Id < participant2Id)
    console.log('Test 1.6: Verify DB row has normalized participant ordering');
    const dbConv = await Conversation.findByPk(convId);
    assert(dbConv, 'Conversation must exist in DB');
    const minId = Math.min(testUser1.id, testUser2.id);
    const maxId = Math.max(testUser1.id, testUser2.id);
    assert.strictEqual(dbConv.participant1Id, minId, `participant1Id must be ${minId}`);
    assert.strictEqual(dbConv.participant2Id, maxId, `participant2Id must be ${maxId}`);
    console.log(`  ✅ Passed (participant1Id: ${dbConv.participant1Id} < participant2Id: ${dbConv.participant2Id})`);

    // ==========================================
    // 2. REST API: sendMessage (Idempotency and Validation)
    // ==========================================
    console.log('\n--- 2. REST API: sendMessage ---');

    // Test 2.1: Empty message rejected
    console.log('Test 2.1: Reject empty message text');
    res = await fetch(`${baseUrl}/messages`, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'Authorization': `Bearer ${token1}`
      },
      body: JSON.stringify({ conversationId: convId, text: '   ' })
    });
    assert.strictEqual(res.status, 400);
    console.log('  ✅ Passed (400 Empty text rejected)');

    // Test 2.2: Text too long (> 4000 chars) rejected
    console.log('Test 2.2: Reject message exceeding 4000 characters');
    res = await fetch(`${baseUrl}/messages`, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'Authorization': `Bearer ${token1}`
      },
      body: JSON.stringify({ conversationId: convId, text: 'A'.repeat(4001) })
    });
    assert.strictEqual(res.status, 400);
    console.log('  ✅ Passed (400 Text too long rejected)');

    // Test 2.3: Idempotent message sending via REST
    console.log('Test 2.3: Send message with clientMessageId and verify idempotency');
    const testClientMsgId = `test_rest_${Date.now()}_${Math.random().toString(36).slice(2, 8)}`;
    
    // First send
    res = await fetch(`${baseUrl}/messages`, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'Authorization': `Bearer ${token1}`
      },
      body: JSON.stringify({
        conversationId: convId,
        text: 'Hello from test 2.3',
        clientMessageId: testClientMsgId
      })
    });
    assert([200, 201].includes(res.status));
    const msg1 = await res.json();
    assert.strictEqual(msg1.success, true);
    const serverMsgId = msg1.data.id;

    // Second send with same clientMessageId
    res = await fetch(`${baseUrl}/messages`, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'Authorization': `Bearer ${token1}`
      },
      body: JSON.stringify({
        conversationId: convId,
        text: 'Hello from test 2.3 (duplicate attempt)',
        clientMessageId: testClientMsgId
      })
    });
    assert.strictEqual(res.status, 200);
    const msg2 = await res.json();
    assert.strictEqual(msg2.success, true);
    assert.strictEqual(msg2.duplicate, true);
    assert.strictEqual(msg2.data.id, serverMsgId, 'Duplicate send must return original message ID');

    // Verify DB count for this clientMessageId is exactly 1
    const countInDb = await Message.count({
      where: { conversationId: convId, clientMessageId: testClientMsgId }
    });
    assert.strictEqual(countInDb, 1, 'Only one record should exist in DB');
    console.log('  ✅ Passed (Idempotency verified: duplicate returns existing record)');

    // ==========================================
    // 3. Socket.io Middleware Verification
    // ==========================================
    console.log('\n--- 3. Socket.io Middleware Verification ---');
    const io = getIO();
    assert(io, 'Socket.io instance must be initialized');

    const authMiddleware = io._nsps.get('/')?._fns[0];
    assert(authMiddleware, 'Socket auth middleware must be registered');

    // Test 3.1: Missing token
    console.log('Test 3.1: Reject socket handshake missing auth token with AUTH_MISSING');
    let fakeSocket = { handshake: { auth: {}, query: {} } };
    let middlewareErr = null;
    await authMiddleware(fakeSocket, (err) => { middlewareErr = err; });
    assert(middlewareErr && middlewareErr.message === 'AUTH_MISSING', `Expected AUTH_MISSING, got ${middlewareErr?.message}`);
    console.log('  ✅ Passed (AUTH_MISSING)');

    // Test 3.2: Expired token
    console.log('Test 3.2: Reject socket handshake with expired token with AUTH_EXPIRED');
    fakeSocket = { handshake: { auth: { token: expiredToken }, query: {} } };
    middlewareErr = null;
    await authMiddleware(fakeSocket, (err) => { middlewareErr = err; });
    assert(middlewareErr && middlewareErr.message === 'AUTH_EXPIRED', `Expected AUTH_EXPIRED, got ${middlewareErr?.message}`);
    console.log('  ✅ Passed (AUTH_EXPIRED)');

    // Test 3.3: Invalid token
    console.log('Test 3.3: Reject socket handshake with invalid token with AUTH_INVALID');
    fakeSocket = { handshake: { auth: { token: 'invalid.jwt.token' }, query: {} } };
    middlewareErr = null;
    await authMiddleware(fakeSocket, (err) => { middlewareErr = err; });
    assert(middlewareErr && middlewareErr.message === 'AUTH_INVALID', `Expected AUTH_INVALID, got ${middlewareErr?.message}`);
    console.log('  ✅ Passed (AUTH_INVALID)');

    // Test 3.4: Raw valid token
    console.log('Test 3.4: Accept socket handshake with raw token');
    fakeSocket = { handshake: { auth: { token: token1 }, query: {} } };
    middlewareErr = null;
    await authMiddleware(fakeSocket, (err) => { middlewareErr = err; });
    assert.strictEqual(middlewareErr, undefined);
    assert.strictEqual(fakeSocket.user.id, testUser1.id);
    console.log('  ✅ Passed (Raw token accepted)');

    // Test 3.5: Bearer prefix token
    console.log('Test 3.5: Accept socket handshake with Bearer prefixed token');
    fakeSocket = { handshake: { auth: { token: `Bearer ${token1}` }, query: {} } };
    middlewareErr = null;
    await authMiddleware(fakeSocket, (err) => { middlewareErr = err; });
    assert.strictEqual(middlewareErr, undefined);
    assert.strictEqual(fakeSocket.user.id, testUser1.id);
    console.log('  ✅ Passed (Bearer token accepted)');

    // ==========================================
    // 4. Socket Handler Logic (Events, Ack, Authorization & Idempotency)
    // ==========================================
    console.log('\n--- 4. Socket Handler Logic Verification ---');

    // Create a mock socket for user 1
    const joinedRoomsUser1 = new Set();
    const mockSocketUser1 = {
      user: testUser1,
      join: (room) => joinedRoomsUser1.add(room),
      leave: (room) => joinedRoomsUser1.delete(room),
      on: function(event, handler) { this.handlers[event] = handler; },
      handlers: {}
    };

    // Register connection handler
    const connectionHandler = io._nsps.get('/')?._events['connection'] || io._events?.connection;
    assert(connectionHandler, 'Socket connection handler must be registered');
    await connectionHandler(mockSocketUser1);

    // Test 4.1: Auto-join user room and conversation room
    console.log('Test 4.1: Verify connection handler auto-joins user room and conversation rooms');
    assert(joinedRoomsUser1.has(`user_${testUser1.id}`), `Must join user_${testUser1.id}`);
    assert(joinedRoomsUser1.has(`conversation_${convId}`), `Must auto-join conversation_${convId}`);
    console.log(`  ✅ Passed (Auto-joined user_${testUser1.id} and conversation_${convId})`);

    // Test 4.2: join_conversation authorization
    console.log('Test 4.2: join_conversation returns success for legitimate participant');
    let ackResult = null;
    await mockSocketUser1.handlers['join_conversation']({ conversationId: convId }, (res) => {
      ackResult = res;
    });
    assert(ackResult && ackResult.success === true, 'Authorized user should join successfully');
    console.log('  ✅ Passed (join_conversation allowed)');

    // Test 4.3: Unauthorized join_conversation rejected
    if (testUser3) {
      console.log('Test 4.3: join_conversation rejected with FORBIDDEN for non-participant');
      const mockSocketUser3 = {
        user: testUser3,
        join: () => {},
        leave: () => {},
        on: function(event, handler) { this.handlers[event] = handler; },
        handlers: {}
      };
      await connectionHandler(mockSocketUser3);
      let forbiddenAck = null;
      await mockSocketUser3.handlers['join_conversation']({ conversationId: convId }, (res) => {
        forbiddenAck = res;
      });
      assert(forbiddenAck && forbiddenAck.error === 'FORBIDDEN', `Expected FORBIDDEN, got ${JSON.stringify(forbiddenAck)}`);
      console.log('  ✅ Passed (FORBIDDEN for unauthorized user)');
    }

    // Test 4.4: send_message with ack callback and idempotency
    console.log('Test 4.4: send_message with ack callback and clientMessageId idempotency');
    const socketClientMsgId = `test_socket_${Date.now()}_${Math.random().toString(36).slice(2, 8)}`;
    
    let sendAck1 = null;
    await mockSocketUser1.handlers['send_message']({
      conversationId: convId,
      text: 'Hello via Socket with Ack!',
      clientMessageId: socketClientMsgId
    }, (res) => {
      sendAck1 = res;
    });

    assert(sendAck1 && sendAck1.success === true, 'Send message ack must succeed');
    assert(sendAck1.message && sendAck1.message.id, 'Ack must contain created message with ID');
    const createdSocketMsgId = sendAck1.message.id;

    // Send again with the SAME clientMessageId
    let sendAck2 = null;
    await mockSocketUser1.handlers['send_message']({
      conversationId: convId,
      text: 'Hello via Socket (duplicate attempt)',
      clientMessageId: socketClientMsgId
    }, (res) => {
      sendAck2 = res;
    });

    assert(sendAck2 && sendAck2.success === true, 'Duplicate send message ack must succeed');
    assert.strictEqual(sendAck2.duplicate, true, 'Ack must indicate duplicate: true');
    assert.strictEqual(sendAck2.message.id, createdSocketMsgId, 'Duplicate must return existing message ID');

    // Check DB count for this socketClientMsgId
    const socketMsgCount = await Message.count({
      where: { conversationId: convId, clientMessageId: socketClientMsgId }
    });
    assert.strictEqual(socketMsgCount, 1, 'Only one record should exist in DB for socket message');
    console.log('  ✅ Passed (Socket message sent with ack, duplicate handled idempotently)');

    console.log('\n=========================================');
    console.log('🎉 ALL PHASE 1 BACKEND VERIFICATION TESTS PASSED!');
    console.log('=========================================\n');

  } finally {
    if (server) {
      server.close();
    }
  }
}

runTests().catch((err) => {
  console.error('\n❌ Test failed with error:', err);
  process.exit(1);
});
