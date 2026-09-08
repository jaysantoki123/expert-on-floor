import { Booking, User } from '../models/index.js';
import { getActiveCallForUser } from '../config/socket.js';
import { getAllowedCommunicationModes } from '../services/communication_access.js';

/**
 * Build WebRTC ICE server configuration from environment variables with public STUN fallbacks.
 */
export function buildIceServers() {
  const iceServers = [
    { urls: 'stun:stun.l.google.com:19302' },
    { urls: 'stun:stun1.l.google.com:19302' }
  ];

  if (process.env.STUN_URL) {
    iceServers.push({ urls: process.env.STUN_URL });
  }

  if (process.env.TURN_URL) {
    const turnConfig = { urls: process.env.TURN_URL };
    if (process.env.TURN_USERNAME) turnConfig.username = process.env.TURN_USERNAME;
    if (process.env.TURN_CREDENTIAL) turnConfig.credential = process.env.TURN_CREDENTIAL;
    iceServers.push(turnConfig);
  }

  return iceServers;
}

/**
 * GET /v1/calls/config
 * Returns ICE servers and Socket.IO signaling metadata for WebRTC clients.
 */
export const getCallConfig = async (req, res) => {
  try {
    return res.json({
      success: true,
      data: {
        supportedCallTypes: ['video', 'audio'],
        iceServers: buildIceServers(),
        signaling: {
          transport: 'socket.io',
          events: {
            outgoing: ['call_user', 'answer_call', 'ice_candidate', 'reject_call', 'hangup', 'media_toggle'],
            incoming: ['call_received', 'call_answered', 'ice_candidate_received', 'call_rejected', 'call_hungup', 'peer_media_toggled']
          }
        }
      }
    });
  } catch (error) {
    console.error('Error fetching call config:', error);
    return res.status(500).json({ success: false, message: 'Failed to load call configuration' });
  }
};

/**
 * GET /v1/calls/booking/:bookingId/access
 * Validates whether the authenticated user can join a video/audio call for a booking,
 * returning peer info and ICE server config.
 */
export const getBookingCallAccess = async (req, res) => {
  try {
    const bookingId = parseInt(req.params.bookingId, 10);
    if (Number.isNaN(bookingId)) {
      return res.status(400).json({ success: false, message: 'Invalid booking ID' });
    }

    const booking = await Booking.findByPk(bookingId, {
      include: [
        { model: User, as: 'learner', attributes: ['id', 'name', 'profileImage'] },
        { model: User, as: 'expert', attributes: ['id', 'name', 'profileImage'] }
      ]
    });

    if (!booking) {
      return res.status(404).json({ success: false, message: 'Booking not found' });
    }

    const userId = req.user.id;
    const isLearner = booking.learnerId === userId;
    const isExpert = booking.expertId === userId;

    if (!isLearner && !isExpert) {
      return res.status(403).json({ success: false, message: 'Not authorized to join this booking call' });
    }

    if (booking.sessionType === 'chat') {
      return res.status(400).json({ success: false, message: 'This booking is a chat-only session' });
    }

    const blockedStatuses = ['CANCELLED', 'EXPERT_CANCELLED', 'REJECTED', 'PAYMENT_EXPIRED', 'NO_SHOW', 'COMPLETED'];
    if (blockedStatuses.includes(booking.bookingStatus)) {
      return res.status(400).json({
        success: false,
        message: `Cannot join call for booking with status ${booking.bookingStatus}`
      });
    }

    const allowUnconfirmed = process.env.NODE_ENV !== 'production' || process.env.ALLOW_UNCONFIRMED_CALLS === 'true';
    if (booking.bookingStatus !== 'CONFIRMED' && !allowUnconfirmed) {
      return res.status(403).json({
        success: false,
        message: 'Booking must be CONFIRMED before joining the call'
      });
    }

    const peer = isLearner ? booking.expert : booking.learner;

    return res.json({
      success: true,
      data: {
        bookingId: booking.id,
        roomId: `booking_${booking.id}`,
        sessionType: booking.sessionType,
        bookingStatus: booking.bookingStatus,
        isTestMode: booking.bookingStatus !== 'CONFIRMED',
        peer: peer
          ? { id: peer.id, name: peer.name, profileImage: peer.profileImage }
          : { id: isLearner ? booking.expertId : booking.learnerId, name: 'Participant', profileImage: null },
        iceServers: buildIceServers()
      }
    });
  } catch (error) {
    console.error('Error checking booking call access:', error);
    return res.status(500).json({ success: false, message: 'Failed to verify call access' });
  }
};

/**
 * GET /v1/calls/active
 * Returns the authenticated user's current active/ringing call state, if any.
 */
export const getActiveCall = async (req, res) => {
  try {
    const activeCall = getActiveCallForUser(req.user.id);
    return res.json({
      success: true,
      data: activeCall || null
    });
  } catch (error) {
    console.error('Error fetching active call:', error);
    return res.status(500).json({ success: false, message: 'Failed to fetch active call' });
  }
};

/**
 * GET /v1/calls/access-with/:userId
 * Returns allowed communication modes ('chat', 'audio', 'video') based on confirmed bookings.
 */
export const getCommunicationAccessWithUser = async (req, res) => {
  try {
    const targetUserId = parseInt(req.params.userId, 10);
    if (Number.isNaN(targetUserId)) {
      return res.status(400).json({ success: false, message: 'Invalid user ID' });
    }
    const access = await getAllowedCommunicationModes(req.user.id, targetUserId);
    return res.json({
      success: true,
      data: access
    });
  } catch (error) {
    console.error('Error checking communication access:', error);
    return res.status(500).json({ success: false, message: 'Failed to check communication access' });
  }
};
