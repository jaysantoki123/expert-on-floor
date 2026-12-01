import { Op } from 'sequelize';
import { Booking, User } from '../models/index.js';

/**
 * Checks confirmed bookings between two users and returns which communication
 * modes ('chat', 'audio', 'video') are unlocked.
 */
export async function getAllowedCommunicationModes(userIdA, userIdB) {
  const idA = parseInt(userIdA, 10);
  const idB = parseInt(userIdB, 10);

  if (Number.isNaN(idA) || Number.isNaN(idB)) {
    return {
      hasConfirmedBooking: false,
      allowedModes: [],
      bookings: [],
    };
  }

  // Allow support/admin communication without booking restriction
  const users = await User.findAll({
    where: { id: { [Op.in]: [idA, idB] } },
    attributes: ['id', 'role'],
  });
  if (users.some((u) => u.role === 'admin')) {
    return {
      hasConfirmedBooking: true,
      allowedModes: ['chat', 'audio', 'video'],
      bookings: [],
      isSupport: true,
    };
  }

  const confirmedBookings = await Booking.findAll({
    where: {
      bookingStatus: 'CONFIRMED',
      [Op.or]: [
        { learnerId: idA, expertId: idB },
        { learnerId: idB, expertId: idA },
      ],
    },
    attributes: ['id', 'sessionType', 'date', 'timeSlot', 'durationMinutes', 'topic'],
    order: [['date', 'ASC'], ['timeSlot', 'ASC']],
  });

  const allowedModes = Array.from(
    new Set(
      confirmedBookings
        .map((b) => String(b.sessionType || '').toLowerCase())
        .filter((t) => ['chat', 'audio', 'video'].includes(t))
    )
  );

  return {
    hasConfirmedBooking: confirmedBookings.length > 0,
    allowedModes,
    bookings: confirmedBookings.map((b) => ({
      id: b.id,
      sessionType: b.sessionType,
      date: b.date,
      timeSlot: b.timeSlot,
      durationMinutes: b.durationMinutes,
      topic: b.topic,
    })),
    isSupport: false,
  };
}
