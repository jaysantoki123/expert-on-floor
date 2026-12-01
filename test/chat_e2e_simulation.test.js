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

async function runE2ESimulation() {
  console.log('🧪 Starting Chat End-to-End Two-Client Simulation...\n');
  let server;

  try {
    await sequelize.authenticate();

    // 1. Fetch test users (User 1: Learner, User 2: Expert)
    const users = await User.findAll({ limit: 2 });
    assert(users.length >= 2, 'Need at least 2 users');
    const learner = users[0];
    const expert = users[1];

    console.log(`👤 Client 1 (Learner): ID ${learner.id} (${learner.name})`);
    console.log(`👤 Client 2 (Expert):  ID ${expert.id} (${expert.name})`);

    const jwtSecret = process.env.JWT_SECRET;
    assert(jwtSecret, 'JWT_SECRET required');

    const learnerToken = jwt.sign(
      { id: learner.id, email: learner.email, role: learner.role },
      jwtSecret,
      { expiresIn: '1h', algorithm: 'HS256' }
    );

    const expertToken = jwt.sign(
      { id: expert.id, email: expert.email, role: expert.role },
      jwtSecret,
      { expiresIn: '1h', algorithm: 'HS256' }
    );

    // 2. Setup Server
    const app = express();
    app.use(express.json());
    app.use('/v1', chatRoutes);

    server = http.createServer(app);
    initSocket(server);

    await new Promise((resolve) => server.listen(5008, resolve));
    const baseUrl = 'http://localhost:5008/v1';

    const io = getIO();
    const connectionHandler = io._nsps.get('/')?._events['connection'] || io._events?.connection;

    // 3. Step 1: Learner opens chat with Expert via getOrCreateConversation
    console.log('\nStep 1: Learner initiates chat with Expert (POST /v1/conversations/with/:userId)...');
    let res = await fetch(`${baseUrl}/conversations/with/${expert.id}`, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'Authorization': `Bearer ${learnerToken}`
      }
    });
    assert([200, 201].includes(res.status), `Expected 200/201, got ${res.status}`);
    const initData = await res.json();
    assert.strictEqual(initData.success, true);
    const convId = initData.data.id;
    console.log(`  ✅ Conversation established: ID ${convId}`);

    // Verify DB pair normalization
    const convInDb = await Conversation.findByPk(convId);
    assert.strictEqual(convInDb.participant1Id, Math.min(learner.id, expert.id));
    assert.strictEqual(convInDb.participant2Id, Math.max(learner.id, expert.id));
    console.log(`  ✅ Verified DB normalization: participant1Id=${convInDb.participant1Id}, participant2Id=${convInDb.participant2Id}`);

    // 4. Step 2: Simulate live sockets for Learner and Expert
    console.log('\nStep 2: Connecting simulated sockets for Learner and Expert...');
    const learnerSocket = {
      user: learner,
      rooms: new Set(),
      eventsReceived: [],
      join: function(r) { this.rooms.add(r); },
      leave: function(r) { this.rooms.delete(r); },
      emit: function(e, d) { this.eventsReceived.push({ event: e, data: d }); },
      handlers: {},
      on: function(e, h) { this.handlers[e] = h; }
    };

    const expertSocket = {
      user: expert,
      rooms: new Set(),
      eventsReceived: [],
      join: function(r) { this.rooms.add(r); },
      leave: function(r) { this.rooms.delete(r); },
      emit: function(e, d) { this.eventsReceived.push({ event: e, data: d }); },
      handlers: {},
      on: function(e, h) { this.handlers[e] = h; }
    };

    await connectionHandler(learnerSocket);
    await connectionHandler(expertSocket);

    // Verify both sockets auto-joined the conversation room
    assert(learnerSocket.rooms.has(`conversation_${convId}`), 'Learner must auto-join conversation room');
    assert(expertSocket.rooms.has(`conversation_${convId}`), 'Expert must auto-join conversation room');
    console.log(`  ✅ Both sockets auto-joined conversation_${convId}`);

    // 5. Step 3: Learner sends message to Expert with clientMessageId
    console.log('\nStep 3: Learner sends message with ack and clientMessageId...');
    const clientMsgId1 = `cmsg_learner_${Date.now()}`;
    let ackResult = null;

    // Hook io.to to route room emits to our mock sockets
    const originalTo = io.to.bind(io);
    const originalIn = io.in.bind(io);

    // Broadcast spy
    const broadcastEvents = [];
    io.to = function(room) {
      const self = this;
      return {
        to: function(nextRoom) {
          return self.to([room, nextRoom].flat());
        },
        emit: function(event, payload) {
          broadcastEvents.push({ room, event, payload });
          const roomList = Array.isArray(room) ? room : [room];
          for (const r of roomList) {
            if (learnerSocket.rooms.has(r)) learnerSocket.emit(event, payload);
            if (expertSocket.rooms.has(r)) expertSocket.emit(event, payload);
          }
        }
      };
    };

    await learnerSocket.handlers['send_message']({
      conversationId: convId,
      text: 'Hi Expert, need help with Flutter!',
      clientMessageId: clientMsgId1
    }, (ack) => {
      ackResult = ack;
    });

    assert(ackResult && ackResult.success === true, 'Ack must report success');
    assert(ackResult.message && ackResult.message.id, 'Ack must include server message ID');
    console.log(`  ✅ Learner received ack with server message ID: ${ackResult.message.id}`);

    // Verify Expert received new_message event
    const expertNewMsg = expertSocket.eventsReceived.find(e => e.event === 'new_message');
    assert(expertNewMsg, 'Expert socket must receive new_message event');
    assert.strictEqual(expertNewMsg.data.text, 'Hi Expert, need help with Flutter!');
    assert.strictEqual(expertNewMsg.data.clientMessageId, clientMsgId1);
    console.log('  ✅ Expert received new_message in real time');

    // Verify conversation_updated was dispatched
    const convUpdated = expertSocket.eventsReceived.find(e => e.event === 'conversation_updated');
    assert(convUpdated, 'Expert socket must receive conversation_updated event');
    assert.strictEqual(convUpdated.data.conversationId, convId);
    console.log('  ✅ Expert received conversation_updated preview');

    // 6. Step 4: Verify Idempotency (Learner sends same clientMessageId again)
    console.log('\nStep 4: Verify Idempotency on duplicate send...');
    let dupAckResult = null;
    await learnerSocket.handlers['send_message']({
      conversationId: convId,
      text: 'Hi Expert, need help with Flutter! (duplicate retry)',
      clientMessageId: clientMsgId1
    }, (ack) => {
      dupAckResult = ack;
    });

    assert(dupAckResult && dupAckResult.success === true);
    assert.strictEqual(dupAckResult.duplicate, true, 'Ack must indicate duplicate: true');
    assert.strictEqual(dupAckResult.message.id, ackResult.message.id, 'Duplicate send must return original message');

    const totalMsgsInDb = await Message.count({ where: { conversationId: convId, clientMessageId: clientMsgId1 } });
    assert.strictEqual(totalMsgsInDb, 1, 'Database must contain exactly 1 row');
    console.log('  ✅ Idempotency verified: zero duplicate rows created in DB');

    // 7. Step 5: Expert replies to Learner
    console.log('\nStep 5: Expert replies to Learner...');
    const clientMsgId2 = `cmsg_expert_${Date.now()}`;
    let expertAck = null;

    await expertSocket.handlers['send_message']({
      conversationId: convId,
      text: 'Happy to help! Let us schedule a call.',
      clientMessageId: clientMsgId2
    }, (ack) => {
      expertAck = ack;
    });

    assert(expertAck && expertAck.success === true);
    const learnerReplyMsg = learnerSocket.eventsReceived.find(
      e => e.event === 'new_message' && e.data.clientMessageId === clientMsgId2
    );
    assert(learnerReplyMsg, 'Learner must receive reply in real time');
    assert.strictEqual(learnerReplyMsg.data.text, 'Happy to help! Let us schedule a call.');
    console.log('  ✅ Learner received reply in real time');

    // 8. Step 6: Test Reconnection Auto-join
    console.log('\nStep 6: Simulating Learner reconnect...');
    const reconnectedLearnerSocket = {
      user: learner,
      rooms: new Set(),
      eventsReceived: [],
      join: function(r) { this.rooms.add(r); },
      leave: function(r) { this.rooms.delete(r); },
      emit: function(e, d) { this.eventsReceived.push({ event: e, data: d }); },
      handlers: {},
      on: function(e, h) { this.handlers[e] = h; }
    };

    await connectionHandler(reconnectedLearnerSocket);
    assert(reconnectedLearnerSocket.rooms.has(`conversation_${convId}`), 'Reconnected socket must automatically join conversation room');
    console.log('  ✅ Reconnected socket automatically joined conversation room without client join call');

    // 9. Step 7: Test Read Status Indicator (mark_read socket event & messages_read broadcast)
    console.log('\nStep 7: Testing mark_read socket event (Status Indicator - Read)...');
    let markReadAck = null;
    await expertSocket.handlers['mark_read'](convId, (ack) => {
      markReadAck = ack;
    });
    assert(markReadAck && markReadAck.success === true, 'mark_read socket ack must be successful');

    // Verify messages in DB from learner are now isRead: true
    const unreadFromLearner = await Message.count({
      where: { conversationId: convId, senderId: learner.id, isRead: false }
    });
    assert.strictEqual(unreadFromLearner, 0, 'All learner messages should be marked isRead: true in DB');

    // Verify Learner received messages_read event via socket
    const messagesReadEvent = learnerSocket.eventsReceived.find(e => e.event === 'messages_read');
    assert(messagesReadEvent, 'Learner socket must receive messages_read event');
    assert.strictEqual(messagesReadEvent.data.conversationId, convId);
    assert.strictEqual(messagesReadEvent.data.readerId, expert.id);
    console.log('  ✅ mark_read updated database and broadcast messages_read to sender socket');

    // 10. Step 8: Test REST markMessagesAsRead endpoint
    console.log('\nStep 8: Testing REST POST /v1/conversations/:id/read endpoint...');
    // Create an unread message from expert
    const unreadExpertMsg = await Message.create({
      conversationId: convId,
      senderId: expert.id,
      text: 'Unread test message',
      isRead: false
    });

    const readRes = await fetch(`${baseUrl}/conversations/${convId}/read`, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'Authorization': `Bearer ${learnerToken}`
      }
    });
    assert.strictEqual(readRes.status, 200, `Expected 200, got ${readRes.status}`);
    const readBody = await readRes.json();
    assert.strictEqual(readBody.success, true);

    const recheckedMsg = await Message.findByPk(unreadExpertMsg.id);
    assert.strictEqual(recheckedMsg.isRead, true, 'Message must be marked as read');
    console.log('  ✅ REST mark as read verified');

    console.log('\n=========================================');
    console.log('🎉 ALL INTEGRATION SIMULATION SCENARIOS PASSED!');
    console.log('=========================================\n');

  } finally {
    if (server) server.close();
  }
}

runE2ESimulation().catch(err => {
  console.error('\n❌ E2E Simulation Failed:', err);
  process.exit(1);
});
