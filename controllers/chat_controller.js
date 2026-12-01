import { Conversation, Message, User } from '../models/index.js';
import { Op } from 'sequelize';
import { getIO } from '../config/socket.js';
import xss from 'xss';
import { getAllowedCommunicationModes } from '../services/communication_access.js';

export const getConversations = async (req, res) => {
  try {
    const conversations = await Conversation.findAll({
      where: {
        [Op.or]: [
          { participant1Id: req.user.id },
          { participant2Id: req.user.id }
        ]
      },
      include: [
        { model: User, as: 'participant1', attributes: ['id', 'name', 'profileImage', 'role'] },
        { model: User, as: 'participant2', attributes: ['id', 'name', 'profileImage', 'role'] }
      ],
      order: [['lastMessageAt', 'DESC']]
    });

    const data = await Promise.all(conversations.map(async c => {
      const otherParticipant = c.participant1Id === req.user.id ? c.participant2 : c.participant1;
      const access = otherParticipant
        ? await getAllowedCommunicationModes(req.user.id, otherParticipant.id)
        : { hasConfirmedBooking: false, allowedModes: [] };
      return {
        id: c.id,
        participant: otherParticipant,
        lastMessage: { text: c.lastMessage, timestamp: c.lastMessageAt },
        unreadCount: 0, // Simplified
        hasConfirmedBooking: access.hasConfirmedBooking,
        allowedModes: access.allowedModes
      };
    }));

    res.json({ success: true, data });
  } catch (error) {
    res.status(500).json({ success: false, message: 'An internal error occurred' });
  }
};

export const getMessages = async (req, res) => {
  try {
    const { id } = req.params;
    const { before, limit = 50 } = req.query;

    // Verify the requesting user is a participant in this conversation
    const conversation = await Conversation.findByPk(id);
    if (!conversation) return res.status(404).json({ success: false, message: 'Conversation not found' });

    if (conversation.participant1Id !== req.user.id && conversation.participant2Id !== req.user.id) {
      return res.status(403).json({ success: false, message: 'Not authorized to view this conversation' });
    }

    const otherParticipantId = conversation.participant1Id === req.user.id
      ? conversation.participant2Id
      : conversation.participant1Id;

    // Automatically mark other participant's messages as read when viewing message history
    const [updatedCount] = await Message.update(
      { isRead: true },
      { where: { conversationId: id, senderId: otherParticipantId, isRead: false } }
    );

    if (updatedCount > 0) {
      const io = getIO();
      if (io) {
        const readPayload = {
          conversationId: parseInt(id, 10),
          readerId: req.user.id,
          readAt: new Date().toISOString()
        };
        io.to(`conversation_${id}`).emit('messages_read', readPayload);
        io.to(`user_${otherParticipantId}`).emit('messages_read', readPayload);
      }
    }

    const where = { conversationId: id };
    if (before) {
      where.createdAt = { [Op.lt]: new Date(before) };
    }

    const messages = await Message.findAll({
      where,
      limit: parseInt(limit),
      order: [['createdAt', 'DESC']],
      include: [{ model: User, as: 'sender', attributes: ['name', 'profileImage'] }]
    });

    res.json({ success: true, data: messages });
  } catch (error) {
    res.status(500).json({ success: false, message: 'An internal error occurred' });
  }
};

export const markMessagesAsRead = async (req, res) => {
  try {
    const { id } = req.params;
    const conversation = await Conversation.findByPk(id);
    if (!conversation) return res.status(404).json({ success: false, message: 'Conversation not found' });

    if (conversation.participant1Id !== req.user.id && conversation.participant2Id !== req.user.id) {
      return res.status(403).json({ success: false, message: 'Not authorized' });
    }

    const otherParticipantId = conversation.participant1Id === req.user.id
      ? conversation.participant2Id
      : conversation.participant1Id;

    await Message.update(
      { isRead: true },
      { where: { conversationId: id, senderId: otherParticipantId, isRead: false } }
    );

    const io = getIO();
    if (io) {
      const readPayload = {
        conversationId: parseInt(id, 10),
        readerId: req.user.id,
        readAt: new Date().toISOString()
      };
      io.to(`conversation_${id}`).emit('messages_read', readPayload);
      io.to(`user_${otherParticipantId}`).emit('messages_read', readPayload);
    }

    res.json({ success: true, message: 'Messages marked as read' });
  } catch (error) {
    res.status(500).json({ success: false, message: 'An internal error occurred' });
  }
};

export const getOrCreateConversation = async (req, res) => {
  try {
    const targetUserId = parseInt(req.params.userId, 10);
    if (isNaN(targetUserId)) {
      return res.status(400).json({ success: false, message: 'Invalid user ID' });
    }

    if (targetUserId === req.user.id) {
      return res.status(400).json({ success: false, message: 'Cannot start conversation with yourself' });
    }

    const targetUser = await User.findByPk(targetUserId, {
      attributes: ['id', 'name', 'profileImage', 'role']
    });
    if (!targetUser) {
      return res.status(404).json({ success: false, message: 'User not found' });
    }

    const access = await getAllowedCommunicationModes(req.user.id, targetUserId);
    if (!access.hasConfirmedBooking) {
      return res.status(403).json({
        success: false,
        code: 'BOOKING_REQUIRED',
        message: 'You can only communicate with an expert after booking and confirming a session.'
      });
    }

    // Normalized pair: participant1Id is always the smaller integer
    const p1 = Math.min(req.user.id, targetUserId);
    const p2 = Math.max(req.user.id, targetUserId);

    const [conversation, created] = await Conversation.findOrCreate({
      where: {
        participant1Id: p1,
        participant2Id: p2
      },
      defaults: {
        participant1Id: p1,
        participant2Id: p2,
        lastMessage: '',
        lastMessageAt: new Date()
      }
    });

    const io = getIO();
    if (io) {
      // Auto-join any connected sockets of both users to this conversation room
      io.in(`user_${p1}`).socketsJoin(`conversation_${conversation.id}`);
      io.in(`user_${p2}`).socketsJoin(`conversation_${conversation.id}`);
    }

    res.status(created ? 201 : 200).json({
      success: true,
      data: {
        id: conversation.id,
        participant: {
          id: targetUser.id,
          name: targetUser.name,
          profileImage: targetUser.profileImage,
          role: targetUser.role
        },
        lastMessage: {
          text: conversation.lastMessage || '',
          timestamp: conversation.lastMessageAt || conversation.createdAt
        },
        unreadCount: 0,
        hasConfirmedBooking: access.hasConfirmedBooking,
        allowedModes: access.allowedModes
      }
    });
  } catch (error) {
    console.error('getOrCreateConversation error:', error);
    res.status(500).json({ success: false, message: 'An internal error occurred' });
  }
};

export const sendMessage = async (req, res) => {
  try {
    const { conversationId, text, recipientId, clientMessageId } = req.body;
    const trimmed = (text || '').trim();

    if (!trimmed) {
      return res.status(400).json({ success: false, message: 'Message text cannot be empty' });
    }
    if (trimmed.length > 4000) {
      return res.status(400).json({ success: false, message: 'Message exceeds 4000 character limit' });
    }

    const safeText = xss(trimmed);
    let convId = conversationId ? parseInt(conversationId, 10) : null;
    let finalRecipientId = recipientId ? parseInt(recipientId, 10) : null;

    if (!convId && finalRecipientId) {
      if (finalRecipientId === req.user.id) {
        return res.status(400).json({ success: false, message: 'Cannot message yourself' });
      }

      const p1 = Math.min(req.user.id, finalRecipientId);
      const p2 = Math.max(req.user.id, finalRecipientId);

      const [conversation] = await Conversation.findOrCreate({
        where: { participant1Id: p1, participant2Id: p2 },
        defaults: {
          participant1Id: p1,
          participant2Id: p2,
          lastMessage: safeText,
          lastMessageAt: new Date()
        }
      });
      convId = conversation.id;
    } else if (convId) {
      const conversation = await Conversation.findByPk(convId);
      if (!conversation) {
        return res.status(404).json({ success: false, message: 'Conversation not found' });
      }
      if (conversation.participant1Id !== req.user.id && conversation.participant2Id !== req.user.id) {
        return res.status(403).json({ success: false, message: 'Not authorized to send messages in this conversation' });
      }
      finalRecipientId = conversation.participant1Id === req.user.id
        ? conversation.participant2Id
        : conversation.participant1Id;
    } else {
      return res.status(400).json({ success: false, message: 'conversationId or recipientId is required' });
    }

    if (finalRecipientId) {
      const access = await getAllowedCommunicationModes(req.user.id, finalRecipientId);
      if (!access.allowedModes.includes('chat')) {
        return res.status(403).json({
          success: false,
          code: 'CHAT_NOT_BOOKED',
          message: 'Chat is only available when you have a confirmed Chat session booked.'
        });
      }
    }

    // Idempotency check via clientMessageId
    if (clientMessageId) {
      const existing = await Message.findOne({
        where: { conversationId: convId, clientMessageId }
      });
      if (existing) {
        return res.status(200).json({
          success: true,
          data: existing,
          duplicate: true
        });
      }
    }

    const message = await Message.create({
      conversationId: convId,
      senderId: req.user.id,
      text: safeText,
      clientMessageId: clientMessageId || null,
      type: 'text'
    });

    await Conversation.update(
      { lastMessage: safeText, lastMessageAt: new Date() },
      { where: { id: convId } }
    );

    const io = getIO();
    if (io) {
      const sender = {
        name: req.user.name,
        profileImage: req.user.profileImage
      };
      const messageData = {
        ...message.toJSON(),
        sender
      };

      // Ensure both participants' sockets are in the room
      io.in(`user_${req.user.id}`).socketsJoin(`conversation_${convId}`);
      if (finalRecipientId) {
        io.in(`user_${finalRecipientId}`).socketsJoin(`conversation_${convId}`);
      }

      // Single room broadcast
      io.to(`conversation_${convId}`).emit('new_message', messageData);

      // Preview update for conversation lists
      const updatePayload = {
        conversationId: convId,
        lastMessage: safeText,
        lastMessageAt: message.createdAt,
        senderId: req.user.id
      };
      io.to(`user_${req.user.id}`).emit('conversation_updated', updatePayload);
      if (finalRecipientId) {
        io.to(`user_${finalRecipientId}`).emit('conversation_updated', updatePayload);
      }
    }

    res.status(201).json({ success: true, data: message });
  } catch (error) {
    console.error('sendMessage error:', error);
    res.status(500).json({ success: false, message: 'An internal error occurred' });
  }
};
