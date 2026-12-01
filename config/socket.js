import { Server } from 'socket.io';
import jwt from 'jsonwebtoken';
import { User, Conversation, Message } from '../models/index.js';
import { Op } from 'sequelize';
import xss from 'xss';
import { getAllowedCommunicationModes } from '../services/communication_access.js';

let io = null;

// In-memory active WebRTC call tracking: callId -> call session, userId -> callId
const activeCalls = new Map();
const userActiveCall = new Map();

function clearCall(callId) {
  const call = activeCalls.get(callId);
  if (!call) return null;
  if (userActiveCall.get(call.callerId) === callId) {
    userActiveCall.delete(call.callerId);
  }
  if (userActiveCall.get(call.recipientId) === callId) {
    userActiveCall.delete(call.recipientId);
  }
  activeCalls.delete(callId);
  return call;
}

export const getActiveCallForUser = (userId) => {
  const callId = userActiveCall.get(userId);
  if (!callId) return null;
  return activeCalls.get(callId) || null;
};

export const initSocket = (server) => {
  const allowedOrigins = (process.env.CORS_ORIGINS || 'http://localhost:3000,http://localhost:5173,http://localhost:63377')
    .split(',')
    .map(o => o.trim())
    .filter(Boolean);

  const isOriginAllowed = (origin) => {
    if (!origin) return true;
    if (allowedOrigins.includes(origin)) return true;
    // Support local development on dynamic ports strictly in non-production environments
    if (process.env.NODE_ENV !== 'production' && /^https?:\/\/(localhost|127\.0\.0\.1)(:\d+)?$/.test(origin)) {
      return true;
    }
    return false;
  };

  io = new Server(server, {
    cors: {
      origin: (origin, callback) => {
        if (isOriginAllowed(origin)) {
          return callback(null, true);
        }
        return callback(new Error(`Origin ${origin} not allowed by CORS`));
      },
      methods: ['GET', 'POST'],
      credentials: true
    }
  });


  io.use(async (socket, next) => {
    try {
      let token = socket.handshake.auth?.token || socket.handshake.query?.token;
      if (!token) {
        return next(new Error('AUTH_MISSING'));
      }
      if (typeof token === 'string' && token.startsWith('Bearer ')) {
        token = token.slice(7).trim();
      }

      const decoded = jwt.verify(token, process.env.JWT_SECRET, { algorithms: ['HS256'] });
      const userId = decoded.id ?? decoded.userId ?? decoded.sub;
      const user = await User.findByPk(userId);
      if (!user) {
        return next(new Error('AUTH_INVALID'));
      }

      socket.user = user;
      next();
    } catch (err) {
      if (err.name === 'TokenExpiredError') {
        return next(new Error('AUTH_EXPIRED'));
      }
      return next(new Error('AUTH_INVALID'));
    }
  });

  io.on('connection', async (socket) => {
    const uid = socket.user.id;
    console.log(`🔌 User connected to socket: ${socket.user.name} (${uid})`);

    socket.join(`user_${uid}`);

    // Auto-join all conversation rooms where user is a participant
    try {
      const userConvs = await Conversation.findAll({
        where: {
          [Op.or]: [
            { participant1Id: uid },
            { participant2Id: uid }
          ]
        },
        attributes: ['id']
      });
      userConvs.forEach((c) => socket.join(`conversation_${c.id}`));
      console.log(`💬 Auto-joined ${userConvs.length} conversation room(s) for user ${uid}`);
    } catch (e) {
      console.error(`Failed to auto-join conversation rooms for user ${uid}:`, e);
    }
  
    socket.on('join_conversation', async (data, ack) => {
      const reply = typeof ack === 'function' ? ack : (typeof data === 'function' ? data : () => {});
      const conversationId = typeof data === 'object' && data !== null ? data.conversationId : data;
      try {
        const conversation = await Conversation.findByPk(conversationId);
        if (!conversation) {
          return reply({ success: false, error: 'NOT_FOUND', message: 'Conversation not found' });
        }
        if (conversation.participant1Id !== socket.user.id && conversation.participant2Id !== socket.user.id) {
          return reply({ success: false, error: 'FORBIDDEN', message: 'Not authorized to join this conversation' });
        }
        socket.join(`conversation_${conversationId}`);
        console.log(`💬 User ${socket.user.id} joined conversation: ${conversationId}`);
        reply({ success: true });
      } catch (err) {
        reply({ success: false, error: 'SERVER_ERROR', message: 'Failed to join conversation' });
      }
    });
    
    socket.on('leave_conversation', (data) => {
      const conversationId = typeof data === 'object' && data !== null ? data.conversationId : data;
      socket.leave(`conversation_${conversationId}`);
      console.log(`💬 User ${socket.user.id} left conversation: ${conversationId}`);
    });

    // Handle real-time messaging with ack and idempotency
    socket.on('send_message', async (data, ack) => {
      const reply = typeof ack === 'function' ? ack : () => {};
      try {
        const { conversationId, text, clientMessageId } = data || {};
        const trimmed = (text || '').trim();

        if (!trimmed) {
          return reply({ success: false, error: 'INVALID_TEXT', message: 'Message text cannot be empty' });
        }
        if (trimmed.length > 4000) {
          return reply({ success: false, error: 'TEXT_TOO_LONG', message: 'Message exceeds 4000 character limit' });
        }
        if (!conversationId) {
          return reply({ success: false, error: 'MISSING_CONVERSATION', message: 'Conversation ID is required' });
        }

        const convId = parseInt(conversationId, 10);
        const conversation = await Conversation.findByPk(convId);
        if (!conversation) {
          return reply({ success: false, error: 'NOT_FOUND', message: 'Conversation not found' });
        }
        if (conversation.participant1Id !== socket.user.id && conversation.participant2Id !== socket.user.id) {
          return reply({ success: false, error: 'FORBIDDEN', message: 'Not authorized to send messages in this conversation' });
        }

        const otherParticipantId = conversation.participant1Id === socket.user.id
          ? conversation.participant2Id
          : conversation.participant1Id;

        const access = await getAllowedCommunicationModes(socket.user.id, otherParticipantId);
        if (!access.allowedModes.includes('chat')) {
          return reply({
            success: false,
            error: 'BOOKING_REQUIRED',
            message: 'Chat is only available when you have a confirmed Chat session booked.'
          });
        }

        // Idempotency check via clientMessageId
        if (clientMessageId) {
          const existing = await Message.findOne({
            where: { conversationId: convId, clientMessageId }
          });
          if (existing) {
            const existingData = {
              ...existing.toJSON(),
              sender: {
                name: socket.user.name,
                profileImage: socket.user.profileImage
              }
            };
            return reply({ success: true, message: existingData, duplicate: true });
          }
        }

        const safeText = xss(trimmed);

        // Ensure both users are joined to the conversation room
        socket.join(`conversation_${convId}`);
        io.in(`user_${otherParticipantId}`).socketsJoin(`conversation_${convId}`);

        // Save message to database
        const message = await Message.create({
          conversationId: convId,
          senderId: socket.user.id,
          text: safeText,
          clientMessageId: clientMessageId || null,
          type: 'text'
        });

        // Update last message metadata
        await Conversation.update(
          { lastMessage: safeText, lastMessageAt: new Date() },
          { where: { id: convId } }
        );

        const sender = {
          name: socket.user.name,
          profileImage: socket.user.profileImage
        };

        const messageData = {
          ...message.toJSON(),
          sender
        };

        // Broadcast ONCE to conversation room members (both sender and recipient)
        io.to(`conversation_${convId}`).emit('new_message', messageData);

        // Check if recipient is connected and notify sender of delivery
        const recipientSockets = io.sockets.adapter.rooms.get(`user_${otherParticipantId}`);
        if (recipientSockets && recipientSockets.size > 0) {
          io.to(`user_${socket.user.id}`).emit('message_delivered', {
            conversationId: convId,
            messageId: message.id,
            clientMessageId: message.clientMessageId
          });
        }

        // Notify both participants' personal rooms with preview updates for conversation list
        const updatePayload = {
          conversationId: convId,
          lastMessage: safeText,
          lastMessageAt: message.createdAt,
          senderId: socket.user.id
        };
        io.to(`user_${socket.user.id}`).to(`user_${otherParticipantId}`).emit('conversation_updated', updatePayload);

        // Acknowledge back to sender
        reply({ success: true, message: messageData });
      } catch (err) {
        console.error('Error sending message via socket:', err);
        reply({ success: false, error: 'SERVER_ERROR', message: 'Failed to send message' });
      }
    });

    socket.on('message_delivered', async (data) => {
      try {
        const conversationId = typeof data === 'object' && data !== null ? data.conversationId : null;
        if (!conversationId) return;
        const convId = parseInt(conversationId, 10);
        if (isNaN(convId)) return;

        const conversation = await Conversation.findByPk(convId);
        if (!conversation) return;

        const otherParticipantId = conversation.participant1Id === socket.user.id
          ? conversation.participant2Id
          : conversation.participant1Id;

        const access = await getAllowedCommunicationModes(socket.user.id, otherParticipantId);
        if (!access.allowedModes.includes('chat')) {
          return reply({
            success: false,
            error: 'BOOKING_REQUIRED',
            message: 'Chat is only available when you have a confirmed Chat session booked.'
          });
        }

        const payload = {
          conversationId: convId,
          messageId: data.messageId,
          clientMessageId: data.clientMessageId,
          deliveredTo: socket.user.id
        };

        io.to(`user_${otherParticipantId}`).emit('message_delivered', payload);
        io.to(`conversation_${convId}`).emit('message_delivered', payload);
      } catch (e) {
        console.error('Error handling message_delivered:', e);
      }
    });

    socket.on('mark_read', async (data, ack) => {
      const reply = typeof ack === 'function' ? ack : () => {};
      const conversationId = typeof data === 'object' && data !== null ? data.conversationId : data;
      if (!conversationId) return reply({ success: false });

      const convId = parseInt(conversationId, 10);
      if (isNaN(convId)) return reply({ success: false });

      try {
        const conversation = await Conversation.findByPk(convId);
        if (!conversation) return reply({ success: false });

        if (conversation.participant1Id !== socket.user.id && conversation.participant2Id !== socket.user.id) {
          return reply({ success: false, error: 'FORBIDDEN' });
        }

        const otherParticipantId = conversation.participant1Id === socket.user.id
          ? conversation.participant2Id
          : conversation.participant1Id;

        const access = await getAllowedCommunicationModes(socket.user.id, otherParticipantId);
        if (!access.allowedModes.includes('chat')) {
          return reply({
            success: false,
            error: 'BOOKING_REQUIRED',
            message: 'Chat is only available when you have a confirmed Chat session booked.'
          });
        }

        await Message.update(
          { isRead: true },
          { where: { conversationId: convId, senderId: otherParticipantId, isRead: false } }
        );

        const readPayload = {
          conversationId: convId,
          readerId: socket.user.id,
          readAt: new Date().toISOString()
        };

        io.to(`conversation_${convId}`).emit('messages_read', readPayload);
        io.to(`user_${otherParticipantId}`).emit('messages_read', readPayload);

        reply({ success: true });
      } catch (e) {
        console.error('Error marking messages as read:', e);
        reply({ success: false });
      }
    });

    // ── WebRTC Signaling Events ───────────────────

    // Caller initiates a call to a recipient
    socket.on('call_user', async (data, ack) => {
      const reply = typeof ack === 'function' ? ack : () => {};
      const { recipientId, conversationId, bookingId, callerName, callType, offer } = data || {};
      const recId = parseInt(recipientId, 10);

      if (Number.isNaN(recId)) {
        return reply({ success: false, error: 'INVALID_RECIPIENT', message: 'Valid recipientId is required' });
      }
      if (recId === socket.user.id) {
        return reply({ success: false, error: 'SELF_CALL', message: 'Cannot call yourself' });
      }
      if (!offer) {
        return reply({ success: false, error: 'MISSING_OFFER', message: 'WebRTC SDP offer is required' });
      }

      const resolvedCallType = callType === 'audio' ? 'audio' : 'video';
      const access = await getAllowedCommunicationModes(socket.user.id, recId);
      if (!access.allowedModes.includes(resolvedCallType)) {
        const label = resolvedCallType === 'video' ? 'Video Call' : 'Audio Call';
        const msg = `You need a confirmed ${label} session booking to start a ${label.toLowerCase()}.`;
        io.to(`user_${socket.user.id}`).emit('call_unavailable', {
          recipientId: recId,
          reason: 'booking_required',
          message: msg
        });
        return reply({ success: false, error: 'BOOKING_REQUIRED', message: msg });
      }

      const recipientSockets = io.sockets.adapter.rooms.get(`user_${recId}`);
      if (!recipientSockets || recipientSockets.size === 0) {
        io.to(`user_${socket.user.id}`).emit('call_unavailable', {
          recipientId: recId,
          reason: 'offline'
        });
        return reply({ success: false, error: 'USER_OFFLINE', message: 'Recipient is currently offline' });
      }

      if (userActiveCall.has(recId)) {
        io.to(`user_${socket.user.id}`).emit('call_unavailable', {
          recipientId: recId,
          reason: 'busy'
        });
        return reply({ success: false, error: 'USER_BUSY', message: 'Recipient is already in another call' });
      }

      if (userActiveCall.has(socket.user.id)) {
        return reply({ success: false, error: 'CALLER_BUSY', message: 'You are already in an active call' });
      }

      const callId = `call_${Date.now()}_${socket.user.id}_${recId}`;

      activeCalls.set(callId, {
        callId,
        callerId: socket.user.id,
        recipientId: recId,
        conversationId: conversationId || null,
        bookingId: bookingId || null,
        callType: resolvedCallType,
        status: 'ringing',
        startedAt: new Date().toISOString()
      });
      userActiveCall.set(socket.user.id, callId);
      userActiveCall.set(recId, callId);

      console.log(`📞 Socket: User ${socket.user.id} (${socket.user.name}) is calling User ${recId} [${resolvedCallType}] (${callId})`);
      io.to(`user_${recId}`).emit('call_received', {
        callId,
        callerId: socket.user.id,
        callerName: callerName || socket.user.name,
        callerImage: socket.user.profileImage || null,
        conversationId: conversationId || null,
        bookingId: bookingId || null,
        callType: resolvedCallType,
        offer
      });

      return reply({ success: true, callId });
    });

    // Recipient answers the call
    socket.on('answer_call', (data, ack) => {
      const reply = typeof ack === 'function' ? ack : () => {};
      const { callerId, answer, callId } = data || {};
      const cId = parseInt(callerId, 10);
      if (Number.isNaN(cId) || !answer) {
        return reply({ success: false, error: 'INVALID_ANSWER', message: 'callerId and answer are required' });
      }

      const activeCallId = callId || userActiveCall.get(socket.user.id);
      if (activeCallId && activeCalls.has(activeCallId)) {
        const call = activeCalls.get(activeCallId);
        call.status = 'connected';
        call.answeredAt = new Date().toISOString();
      }

      console.log(`📞 Socket: User ${socket.user.id} answered call from User ${cId}`);
      io.to(`user_${cId}`).emit('call_answered', {
        callId: activeCallId || null,
        recipientId: socket.user.id,
        answer
      });

      return reply({ success: true, callId: activeCallId || null });
    });

    // Exchange ICE candidates
    socket.on('ice_candidate', (data) => {
      const { targetId, candidate, callId } = data || {};
      const tId = parseInt(targetId, 10);
      if (Number.isNaN(tId) || !candidate) return;
      io.to(`user_${tId}`).emit('ice_candidate_received', {
        callId: callId || null,
        senderId: socket.user.id,
        candidate
      });
    });

    // Notify peer when local mic or camera is muted/unmuted
    socket.on('media_toggle', (data) => {
      const { targetId, kind, enabled, callId } = data || {};
      const tId = parseInt(targetId, 10);
      if (Number.isNaN(tId)) return;
      io.to(`user_${tId}`).emit('peer_media_toggled', {
        callId: callId || null,
        senderId: socket.user.id,
        kind: kind === 'audio' ? 'audio' : 'video',
        enabled: Boolean(enabled)
      });
    });

    // Recipient rejects the call
    socket.on('reject_call', (data, ack) => {
      const reply = typeof ack === 'function' ? ack : () => {};
      const { callerId, callId, reason } = data || {};
      const cId = parseInt(callerId, 10);
      const activeCallId = callId || userActiveCall.get(socket.user.id);
      if (activeCallId) {
        clearCall(activeCallId);
      }
      if (!Number.isNaN(cId)) {
        console.log(`📞 Socket: User ${socket.user.id} rejected call from User ${cId}`);
        io.to(`user_${cId}`).emit('call_rejected', {
          callId: activeCallId || null,
          recipientId: socket.user.id,
          reason: reason || 'declined'
        });
      }
      return reply({ success: true });
    });

    // Either party hangs up
    socket.on('hangup', (data, ack) => {
      const reply = typeof ack === 'function' ? ack : () => {};
      const { targetId, callId } = data || {};
      const tId = parseInt(targetId, 10);
      const activeCallId = callId || userActiveCall.get(socket.user.id);
      if (activeCallId) {
        clearCall(activeCallId);
      }
      if (!Number.isNaN(tId)) {
        console.log(`📞 Socket: Call hung up between User ${socket.user.id} and User ${tId}`);
        io.to(`user_${tId}`).emit('call_hungup', {
          callId: activeCallId || null,
          senderId: socket.user.id,
          reason: 'hangup'
        });
      }
      return reply({ success: true });
    });

    socket.on('disconnect', () => {
      console.log(`🔌 User disconnected from socket: ${socket.user.name}`);
      // If user has no remaining open sockets and is in a call, notify peer & clean up
      const remainingSockets = io.sockets.adapter.rooms.get(`user_${uid}`);
      if (!remainingSockets || remainingSockets.size === 0) {
        const activeCallId = userActiveCall.get(uid);
        if (activeCallId) {
          const endedCall = clearCall(activeCallId);
          if (endedCall) {
            const peerId = endedCall.callerId === uid ? endedCall.recipientId : endedCall.callerId;
            io.to(`user_${peerId}`).emit('call_hungup', {
              callId: activeCallId,
              senderId: uid,
              reason: 'disconnected'
            });
          }
        }
      }
    });
  });

  return io;
};

export const getIO = () => {
  return io;
};
