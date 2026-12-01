import { Expert, User, Review, Booking, Payment, SessionHistory, sequelize } from '../models/index.js';
import { Op } from 'sequelize';
import { createNotification } from './notification_controller.js';
import { computeExpertLedger } from './earnings_controller.js';
import xss from 'xss';
import fs from 'fs';
import path from 'path';

export const getExperts = async (req, res) => {
  try {
    const { category, skill, minRating, maxPrice, available, sort, page = 1, limit = 20 } = req.query;
    const where = {};
    
    if (category) where.category = category;
    if (skill) {
      where[Op.and] = sequelize.fn('JSON_CONTAINS', sequelize.col('skills'), JSON.stringify(skill));
    }
    if (minRating) where.avgRating = { [Op.gte]: parseFloat(minRating) };
    if (maxPrice) where.pricePerHour = { [Op.lte]: parseInt(maxPrice) };
    if (available === 'true') where.isAvailable = true;

    let order = [['createdAt', 'DESC']];
    if (sort === 'rating') order = [['avgRating', 'DESC']];
    else if (sort === 'price_asc') order = [['pricePerHour', 'ASC']];
    else if (sort === 'price_desc') order = [['pricePerHour', 'DESC']];
    else if (sort === 'sessions') order = [['totalSessions', 'DESC']];

    const { rows: experts, count: total } = await Expert.findAndCountAll({
      where,
      include: [{ model: User, as: 'user', attributes: ['name', 'profileImage'] }],
      order,
      limit: parseInt(limit),
      offset: (parseInt(page) - 1) * parseInt(limit)
    });

    res.json({
      success: true,
      data: experts,
      meta: {
        page: parseInt(page),
        total,
        pages: Math.ceil(total / limit)
      }
    });
  } catch (error) {
    res.status(500).json({ success: false, message: 'An internal error occurred' });
  }
};

export const getExpertById = async (req, res) => {
  try {
    const expert = await Expert.findByPk(req.params.id, {
      include: [{ model: User, as: 'user', attributes: ['name', 'profileImage'] }]
    });
    if (!expert) return res.status(404).json({ success: false, message: 'Expert not found' });
    
    res.json({ success: true, data: expert });
  } catch (error) {
    res.status(500).json({ success: false, message: 'An internal error occurred' });
  }
};

export const updateExpertProfile = async (req, res) => {
  try {
    const expert = await Expert.findOne({ where: { userId: req.user.id } });
    if (!expert) return res.status(404).json({ success: false, message: 'Expert profile not found' });
    
    // Only allow experts to update their own profile fields — not system-managed ones
    const allowedFields = ['title', 'category', 'experienceYears', 'pricePerHour', 'skills', 'achievements', 'bio'];
    const updates = {};
    for (const field of allowedFields) {
      if (req.body[field] !== undefined) {
        updates[field] = req.body[field];
      }
    }

    await expert.update(updates);
    
    res.json({ success: true, message: 'Profile updated', data: expert });
  } catch (error) {
    res.status(400).json({ success: false, message: 'An internal error occurred' });
  }
};

export const getExpertReviews = async (req, res) => {
  try {
    const { page = 1, limit = 20 } = req.query;
    const { rows: reviews, count: total } = await Review.findAndCountAll({
      where: { expertId: req.params.id },
      include: [{ model: User, as: 'learner', attributes: ['name', 'profileImage'] }],
      limit: parseInt(limit),
      offset: (parseInt(page) - 1) * parseInt(limit),
      order: [['createdAt', 'DESC']]
    });

    res.json({
      success: true,
      data: reviews,
      meta: { page: parseInt(page), total }
    });
  } catch (error) {
    res.status(500).json({ success: false, message: 'An internal error occurred' });
  }
};

export const submitReview = async (req, res) => {
  try {
    const { bookingId, rating, comment } = req.body;
    const safeComment = comment ? xss(comment) : comment;
    const expertId = req.params.id;

    await sequelize.transaction(async (t) => {
      const existingReview = await Review.findOne({ where: { bookingId }, transaction: t });
      if (existingReview) {
        const err = new Error('You have already submitted a review for this session.');
        err.statusCode = 400;
        throw err;
      }

      // Fetch expert WITH a pessimistic row lock (t.LOCK.UPDATE)
      // This prevents the RMW race condition on avgRating/totalReviews
      const expert = await Expert.findByPk(expertId, { lock: t.LOCK.UPDATE, transaction: t });
      if (!expert) {
        const err = new Error('Expert profile not found');
        err.statusCode = 404;
        throw err;
      }

      // Ensure the booking actually exists and belongs to the user
      // Prevents fabricating fake bookings just to submit reviews
      const booking = await Booking.findByPk(bookingId, { transaction: t });
      if (!booking) {
        const err = new Error('Booking not found');
        err.statusCode = 404;
        throw err;
      }
      if (booking.learnerId !== req.user.id) {
        const err = new Error('Unauthorized: You can only review your own bookings');
        err.statusCode = 403;
        throw err;
      }
      if (booking.expertId !== expert.userId) {
        const err = new Error('Booking does not match this expert');
        err.statusCode = 400;
        throw err;
      }

      // Review.expertId is associated with User model, so it expects the expert's User ID (expert.userId)
      await Review.create({
        bookingId,
        learnerId: req.user.id,
        expertId: expert.userId,
        rating,
        comment: safeComment
      }, { transaction: t });
      
      // Update expert rating (safely protected from race conditions by the row lock)
      const prevTotal = expert.totalReviews || 0;
      const prevAvg = parseFloat(expert.avgRating) || 0;
      expert.totalReviews = prevTotal + 1;
      expert.avgRating = ((prevAvg * prevTotal) + rating) / expert.totalReviews;
      await expert.save({ transaction: t });

      // Update SessionHistory if present so session history reflects review
      await SessionHistory.update(
        { rating, review: safeComment },
        { where: { bookingId }, transaction: t }
      );
    });

    res.status(201).json({ success: true, message: 'Review submitted' });
  } catch (error) {
    res.status(error.statusCode || 400).json({ success: false, message: error.message });
  }
};

export const registerExpert = async (req, res) => {
  try {
    const { title, category, experienceYears, pricePerHour, skills, bio, achievements } = req.body;
    
    const existingExpert = await Expert.findOne({ where: { userId: req.user.id } });
    if (existingExpert) return res.status(400).json({ success: false, message: 'Expert profile already exists' });

    const newExpert = await Expert.create({
      userId: req.user.id,
      title,
      category,
      experienceYears,
      pricePerHour,
      skills,
      bio,
      achievements
    });
    
    await User.update({ role: 'expert' }, { where: { id: req.user.id } });
    
    res.status(201).json({ success: true, message: 'Expert profile created', data: newExpert });
  } catch (error) {
    res.status(400).json({ success: false, message: 'An internal error occurred' });
  }
};

const VALID_DAYS = ['monday', 'tuesday', 'wednesday', 'thursday', 'friday', 'saturday', 'sunday'];
const TIME_RANGE_REGEX = /^([01]?\d|2[0-3]):([0-5]\d)\s*-\s*([01]?\d|2[0-3]):([0-5]\d)$/;
const SINGLE_TIME_REGEX = /^([01]?\d|2[0-3]):([0-5]\d)$/;
const DATE_KEY_REGEX = /^\d{4}-\d{2}-\d{2}$/;

function padTime(h, m) {
  return `${String(parseInt(h, 10)).padStart(2, '0')}:${m}`;
}

function validateAndNormalizeRangeList(list, fieldLabel) {
  if (!Array.isArray(list)) {
    const err = new Error(`${fieldLabel} must be an array of time ranges`);
    err.statusCode = 400;
    throw err;
  }

  const normalized = [];
  for (const rawItem of list) {
    const item = String(rawItem || '').trim();
    if (!item) continue;

    const rangeMatch = item.match(TIME_RANGE_REGEX);
    if (rangeMatch) {
      const startMin = parseInt(rangeMatch[1], 10) * 60 + parseInt(rangeMatch[2], 10);
      const endMin = parseInt(rangeMatch[3], 10) * 60 + parseInt(rangeMatch[4], 10);
      if (startMin >= endMin) {
        const err = new Error(`Invalid time range "${item}" in ${fieldLabel}: start time must be before end time`);
        err.statusCode = 400;
        throw err;
      }
      normalized.push(`${padTime(rangeMatch[1], rangeMatch[2])}-${padTime(rangeMatch[3], rangeMatch[4])}`);
      continue;
    }

    const singleMatch = item.match(SINGLE_TIME_REGEX);
    if (singleMatch) {
      normalized.push(padTime(singleMatch[1], singleMatch[2]));
      continue;
    }

    const err = new Error(`Invalid time slot "${item}" in ${fieldLabel}. Expected HH:MM-HH:MM`);
    err.statusCode = 400;
    throw err;
  }
  return normalized;
}

export function normalizeExpertAvailability(expert) {
  const raw = expert?.availability && typeof expert.availability === 'object' && !Array.isArray(expert.availability)
    ? expert.availability
    : {};

  const weeklySchedule = {};
  for (const day of VALID_DAYS) {
    weeklySchedule[day] = [];
  }

  const rawWeekly = raw.weeklySchedule && typeof raw.weeklySchedule === 'object' ? raw.weeklySchedule : null;
  if (rawWeekly) {
    for (const [k, v] of Object.entries(rawWeekly)) {
      const lower = k.toLowerCase();
      if (VALID_DAYS.includes(lower) && Array.isArray(v)) {
        weeklySchedule[lower] = v.map(String);
      }
    }
  } else {
    // Support legacy flat map: { monday: ['10:00-12:00'], ... }
    for (const [k, v] of Object.entries(raw)) {
      const lower = k.toLowerCase();
      if (VALID_DAYS.includes(lower) && Array.isArray(v)) {
        weeklySchedule[lower] = v.map(String);
      }
    }
  }

  const blockedSet = new Set();
  if (Array.isArray(raw.blockedDates)) {
    for (const d of raw.blockedDates) {
      const s = String(d || '').trim().split('T')[0];
      if (DATE_KEY_REGEX.test(s)) blockedSet.add(s);
    }
  }
  const blockedDates = Array.from(blockedSet).sort();

  const dateOverrides = {};
  if (raw.dateOverrides && typeof raw.dateOverrides === 'object') {
    for (const [k, v] of Object.entries(raw.dateOverrides)) {
      const s = String(k || '').trim().split('T')[0];
      if (DATE_KEY_REGEX.test(s) && Array.isArray(v)) {
        dateOverrides[s] = v.map(String);
      }
    }
  } else {
    // Support legacy top-level YYYY-MM-DD keys
    for (const [k, v] of Object.entries(raw)) {
      if (DATE_KEY_REGEX.test(k) && Array.isArray(v)) {
        dateOverrides[k] = v.map(String);
      }
    }
  }

  const vacationMode = expert?.isAvailable === false || raw.vacationMode === true;

  return {
    vacationMode,
    isAvailable: !vacationMode,
    weeklySchedule,
    blockedDates,
    dateOverrides
  };
}

async function getBookedSlotsMap(expertUserId) {
  const todayStr = new Date().toISOString().split('T')[0];
  const bookings = await Booking.findAll({
    where: {
      expertId: expertUserId,
      date: { [Op.gte]: todayStr },
      bookingStatus: { [Op.in]: ['PENDING', 'PAYMENT_PENDING', 'CONFIRMED'] }
    },
    attributes: ['date', 'timeSlot', 'bookingStatus']
  });

  const bookedSlots = {};
  for (const b of bookings) {
    if (!b.date || !b.timeSlot) continue;
    if (!bookedSlots[b.date]) bookedSlots[b.date] = [];
    bookedSlots[b.date].push(b.timeSlot);
  }
  return bookedSlots;
}

export const getMyAvailability = async (req, res) => {
  try {
    let expert = await Expert.findOne({ where: { userId: req.user.id } });
    if (!expert) {
      expert = await Expert.create({
        userId: req.user.id,
        title: 'Technical Expert',
        category: 'Technology',
        experienceYears: 1,
        pricePerHour: 500,
        skills: []
      });
    }

    const normalized = normalizeExpertAvailability(expert);
    const bookedSlots = await getBookedSlotsMap(req.user.id);

    res.json({
      success: true,
      data: {
        ...normalized,
        bookedSlots
      }
    });
  } catch (error) {
    console.error('getMyAvailability error:', error);
    res.status(500).json({ success: false, message: 'An internal error occurred' });
  }
};

export const getExpertAvailability = async (req, res) => {
  try {
    const idParam = req.params.id;
    const expert = await Expert.findOne({
      where: {
        [Op.or]: [{ id: idParam }, { userId: idParam }]
      }
    });
    if (!expert) return res.status(404).json({ success: false, message: 'Expert not found' });

    const normalized = normalizeExpertAvailability(expert);
    const bookedSlots = await getBookedSlotsMap(expert.userId);

    res.json({
      success: true,
      data: {
        ...normalized,
        bookedSlots
      }
    });
  } catch (error) {
    console.error('getExpertAvailability error:', error);
    res.status(500).json({ success: false, message: 'An internal error occurred' });
  }
};

export const updateExpertAvailability = async (req, res) => {
  try {
    let expert = await Expert.findOne({ where: { userId: req.user.id } });
    if (!expert) {
      expert = await Expert.create({
        userId: req.user.id,
        title: 'Technical Expert',
        category: 'Technology',
        experienceYears: 1,
        pricePerHour: 500,
        skills: []
      });
    }

    const current = normalizeExpertAvailability(expert);
    const payload = (req.body?.availability && typeof req.body.availability === 'object')
      ? req.body.availability
      : (req.body || {});

    const nextWeekly = { ...current.weeklySchedule };
    if (payload.weeklySchedule && typeof payload.weeklySchedule === 'object') {
      for (const [k, v] of Object.entries(payload.weeklySchedule)) {
        const lower = k.toLowerCase();
        if (!VALID_DAYS.includes(lower)) {
          return res.status(400).json({ success: false, message: `Invalid weekday key: ${k}` });
        }
        nextWeekly[lower] = validateAndNormalizeRangeList(v, lower);
      }
    } else {
      // Support flat weekday keys if provided
      for (const day of VALID_DAYS) {
        if (payload[day] !== undefined) {
          nextWeekly[day] = validateAndNormalizeRangeList(payload[day], day);
        }
      }
    }

    let nextBlocked = current.blockedDates;
    if (Array.isArray(payload.blockedDates)) {
      const blockedSet = new Set();
      for (const d of payload.blockedDates) {
        const s = String(d || '').trim().split('T')[0];
        if (!DATE_KEY_REGEX.test(s)) {
          return res.status(400).json({ success: false, message: `Invalid blocked date format: ${d}. Expected YYYY-MM-DD` });
        }
        blockedSet.add(s);
      }
      nextBlocked = Array.from(blockedSet).sort();
    }

    let nextOverrides = { ...current.dateOverrides };
    if (payload.dateOverrides && typeof payload.dateOverrides === 'object') {
      nextOverrides = {};
      for (const [k, v] of Object.entries(payload.dateOverrides)) {
        const s = String(k || '').trim().split('T')[0];
        if (!DATE_KEY_REGEX.test(s)) {
          return res.status(400).json({ success: false, message: `Invalid override date format: ${k}. Expected YYYY-MM-DD` });
        }
        const validated = validateAndNormalizeRangeList(v, s);
        if (validated.length > 0) {
          nextOverrides[s] = validated;
        }
      }
    }

    // Remove overrides on dates that are explicitly blocked
    for (const bDate of nextBlocked) {
      delete nextOverrides[bDate];
    }

    const nextVacationMode = typeof payload.vacationMode === 'boolean'
      ? payload.vacationMode
      : (typeof payload.isAvailable === 'boolean' ? !payload.isAvailable : current.vacationMode);

    const updatedAvailability = {
      vacationMode: nextVacationMode,
      weeklySchedule: nextWeekly,
      blockedDates: nextBlocked,
      dateOverrides: nextOverrides
    };

    expert.availability = updatedAvailability;
    expert.isAvailable = !nextVacationMode;
    expert.changed('availability', true);
    await expert.save();

    res.json({
      success: true,
      message: 'Availability updated',
      data: {
        ...updatedAvailability,
        isAvailable: expert.isAvailable
      }
    });
  } catch (error) {
    console.error('updateExpertAvailability error:', error);
    res.status(error.statusCode || 400).json({
      success: false,
      message: error.statusCode ? error.message : 'An internal error occurred'
    });
  }
};

export const toggleVacationMode = async (req, res) => {
  try {
    let expert = await Expert.findOne({ where: { userId: req.user.id } });
    if (!expert) {
      expert = await Expert.create({
        userId: req.user.id,
        title: 'Technical Expert',
        category: 'Technology',
        experienceYears: 1,
        pricePerHour: 500,
        skills: []
      });
    }

    const vacationMode = typeof req.body?.vacationMode === 'boolean'
      ? req.body.vacationMode
      : (typeof req.body?.isAvailable === 'boolean' ? !req.body.isAvailable : !expert.isAvailable);

    const current = normalizeExpertAvailability(expert);
    const updatedAvailability = {
      vacationMode,
      weeklySchedule: current.weeklySchedule,
      blockedDates: current.blockedDates,
      dateOverrides: current.dateOverrides
    };

    expert.isAvailable = !vacationMode;
    expert.availability = updatedAvailability;
    expert.changed('availability', true);
    await expert.save();

    res.json({
      success: true,
      message: vacationMode ? 'Vacation mode enabled' : 'Vacation mode disabled',
      data: {
        vacationMode,
        isAvailable: expert.isAvailable
      }
    });
  } catch (error) {
    console.error('toggleVacationMode error:', error);
    res.status(500).json({ success: false, message: 'An internal error occurred' });
  }
};

export const blockDate = async (req, res) => {
  try {
    const rawDate = req.body?.date;
    const dateStr = String(rawDate || '').trim().split('T')[0];
    if (!DATE_KEY_REGEX.test(dateStr)) {
      return res.status(400).json({ success: false, message: 'Invalid date format. Expected YYYY-MM-DD' });
    }

    let expert = await Expert.findOne({ where: { userId: req.user.id } });
    if (!expert) {
      expert = await Expert.create({
        userId: req.user.id,
        title: 'Technical Expert',
        category: 'Technology',
        experienceYears: 1,
        pricePerHour: 500,
        skills: []
      });
    }

    const current = normalizeExpertAvailability(expert);
    const blockedSet = new Set(current.blockedDates);
    blockedSet.add(dateStr);
    const nextOverrides = { ...current.dateOverrides };
    delete nextOverrides[dateStr];

    const updatedAvailability = {
      vacationMode: current.vacationMode,
      weeklySchedule: current.weeklySchedule,
      blockedDates: Array.from(blockedSet).sort(),
      dateOverrides: nextOverrides
    };

    expert.availability = updatedAvailability;
    expert.changed('availability', true);
    await expert.save();

    res.json({
      success: true,
      message: `Date ${dateStr} blocked`,
      data: {
        ...updatedAvailability,
        isAvailable: expert.isAvailable
      }
    });
  } catch (error) {
    console.error('blockDate error:', error);
    res.status(500).json({ success: false, message: 'An internal error occurred' });
  }
};

export const unblockDate = async (req, res) => {
  try {
    const rawDate = req.params?.date || req.body?.date;
    const dateStr = String(rawDate || '').trim().split('T')[0];
    if (!DATE_KEY_REGEX.test(dateStr)) {
      return res.status(400).json({ success: false, message: 'Invalid date format. Expected YYYY-MM-DD' });
    }

    const expert = await Expert.findOne({ where: { userId: req.user.id } });
    if (!expert) return res.status(404).json({ success: false, message: 'Expert profile not found' });

    const current = normalizeExpertAvailability(expert);
    const nextBlocked = current.blockedDates.filter((d) => d !== dateStr);

    const updatedAvailability = {
      vacationMode: current.vacationMode,
      weeklySchedule: current.weeklySchedule,
      blockedDates: nextBlocked,
      dateOverrides: current.dateOverrides
    };

    expert.availability = updatedAvailability;
    expert.changed('availability', true);
    await expert.save();

    res.json({
      success: true,
      message: `Date ${dateStr} unblocked`,
      data: {
        ...updatedAvailability,
        isAvailable: expert.isAvailable
      }
    });
  } catch (error) {
    console.error('unblockDate error:', error);
    res.status(500).json({ success: false, message: 'An internal error occurred' });
  }
};

export const getExpertDashboard = async (req, res) => {
  try {
    const userId = req.user.id;
    let expert = await Expert.findOne({ where: { userId } });
    
    if (!expert) {
      expert = await Expert.create({
        userId,
        title: 'Technical Expert',
        category: 'Technology',
        experienceYears: 1,
        pricePerHour: 500,
        skills: []
      });
    }

    // Ledger balance (Gross payments minus withdrawals)
    const ledger = await computeExpertLedger(userId);
    const totalEarnings = ledger.availableBalance;

    // Sessions count
    const upcomingSessions = await Booking.count({
      where: {
        expertId: userId,
        bookingStatus: { [Op.in]: ['PENDING', 'PAYMENT_PENDING', 'CONFIRMED'] }
      }
    });
    
    const completedSessions = await Booking.count({
      where: { expertId: userId, bookingStatus: 'COMPLETED' }
    });

    // Recent Reviews
    const recentReviews = await Review.findAll({
      where: { expertId: userId },
      include: [{ model: User, as: 'learner', attributes: ['id', 'name', 'profileImage'] }],
      order: [['createdAt', 'DESC']],
      limit: 5
    });

    // Next upcoming session
    const todayStr = req.query.date || new Date().toISOString().split('T')[0];
    const nextSession = await Booking.findOne({
      where: {
        expertId: userId,
        bookingStatus: {
          [Op.in]: ['CONFIRMED', 'PENDING', 'PAYMENT_PENDING']
        },
        date: {
          [Op.gte]: todayStr
        }
      },
      include: [
        { model: User, as: 'learner', attributes: ['id', 'name', 'profileImage', 'email'] }
      ],
      order: [['date', 'ASC'], ['timeSlot', 'ASC']]
    });

    res.json({
      success: true,
      data: {
        totalEarnings,
        grossEarnings: ledger.totalEarned,
        withdrawnAmount: ledger.withdrawnTotal,
        availableBalance: ledger.availableBalance,
        upcomingSessions,
        completedSessions,
        avgRating: expert.avgRating ? parseFloat(expert.avgRating) : 0,
        totalReviews: expert.totalReviews || 0,
        recentReviews,
        availability: expert.availability,
        nextSession: nextSession || null
      }
    });
  } catch (error) {
    console.error('getExpertDashboard error:', error);
    res.status(500).json({ success: false, message: 'An internal error occurred' });
  }
};

export const getTodaySessions = async (req, res) => {
  try {
    const userId = req.user.id;
    const todayStr = req.query.date || new Date().toISOString().split('T')[0];

    // 1. First check if there are sessions scheduled for the current date
    let bookings = await Booking.findAll({
      where: {
        expertId: userId,
        date: todayStr,
        bookingStatus: {
          [Op.in]: ['PENDING', 'PAYMENT_PENDING', 'CONFIRMED']
        }
      },
      include: [
        { model: User, as: 'learner', attributes: ['id', 'name', 'profileImage', 'email'] }
      ],
      order: [['timeSlot', 'ASC']]
    });

    let isToday = true;

    // 2. If no sessions scheduled for current date, fetch future upcoming sessions
    if (bookings.length === 0 && req.query.strictToday !== 'true') {
      isToday = false;
      bookings = await Booking.findAll({
        where: {
          expertId: userId,
          date: {
            [Op.gt]: todayStr
          },
          bookingStatus: {
            [Op.in]: ['PENDING', 'PAYMENT_PENDING', 'CONFIRMED']
          }
        },
        include: [
          { model: User, as: 'learner', attributes: ['id', 'name', 'profileImage', 'email'] }
        ],
        order: [['date', 'ASC'], ['timeSlot', 'ASC']],
        limit: 10
      });
    }

    res.json({
      success: true,
      data: bookings,
      isToday
    });
  } catch (error) {
    console.error('getTodaySessions error:', error);
    res.status(500).json({ success: false, message: 'An internal error occurred' });
  }
};

export const toggleLikeReview = async (req, res) => {
  try {
    const review = await Review.findByPk(req.params.id);
    if (!review) return res.status(404).json({ success: false, message: 'Review not found' });

    let likedBy = review.likedBy || [];
    const userId = req.user.id;
    const index = likedBy.indexOf(userId);

    let isLikedNow = false;
    if (index === -1) {
      likedBy.push(userId);
      review.likes += 1;
      isLikedNow = true;
    } else {
      likedBy.splice(index, 1);
      review.likes -= 1;
    }

    review.likedBy = [...likedBy];
    review.changed('likedBy', true);
    await review.save();

    // Trigger notification to the author of the review if they are not the liker
    if (isLikedNow && review.learnerId !== userId) {
      const author = await User.findByPk(review.learnerId);
      if (author) {
        await createNotification(
          review.learnerId,
          'Review Liked',
          `${req.user.name} liked your review: "${review.comment ? (review.comment.length > 50 ? review.comment.substring(0, 47) + '...' : review.comment) : 'Starred review'}"`,
          'review_like'
        );
      }
    }

    res.json({ success: true, likes: review.likes, isLiked: isLikedNow });
  } catch (error) {
    res.status(500).json({ success: false, message: 'An internal error occurred' });
  }
};

export const getMyReviews = async (req, res) => {
  try {
    const userId = req.user.id;
    const reviews = await Review.findAll({
      where: { learnerId: userId },
      include: [
        {
          model: User,
          as: 'expert',
          attributes: ['name'],
          include: [{
            model: Expert,
            as: 'expertProfile',
            attributes: ['title', 'category']
          }]
        },
        {
          model: Booking,
          as: 'booking',
          attributes: ['topic', 'sessionType', 'durationMinutes', 'date']
        }
      ],
      order: [['createdAt', 'DESC']]
    });

    res.json({ success: true, data: reviews });
  } catch (error) {
    res.status(500).json({ success: false, message: 'An internal error occurred' });
  }
};

// GET /experts/documents/:filename - Authorized document stream (IDOR protected)
export const getExpertVerificationDocument = async (req, res) => {
  try {
    const filename = path.basename(req.params.filename);
    const resolvedPath = path.resolve('uploads/experts', filename);
    const baseUploadDir = path.resolve('uploads/experts');

    if (!resolvedPath.startsWith(baseUploadDir) || !fs.existsSync(resolvedPath)) {
      return res.status(404).json({ success: false, message: 'Document not found' });
    }

    const isAdmin = req.user.role === 'admin';
    let isOwner = false;
    if (req.user.role === 'expert') {
      const expert = await Expert.findOne({ where: { userId: req.user.id } });
      if (expert && (expert.verificationDocuments || []).some(doc => path.basename(doc) === filename)) {
        isOwner = true;
      }
    }

    if (!isAdmin && !isOwner) {
      return res.status(403).json({ success: false, message: 'Access denied: You do not have permission to view this document' });
    }

    res.sendFile(resolvedPath);
  } catch (error) {
    res.status(500).json({ success: false, message: 'An internal error occurred' });
  }
};

export const getMyExpertProfile = async (req, res) => {
  try {
    let expert = await Expert.findOne({
      where: { userId: req.user.id },
      include: [{ model: User, as: 'user', attributes: ['id', 'name', 'email', 'profileImage'] }]
    });

    if (!expert) {
      expert = await Expert.create({
        userId: req.user.id,
        title: 'Technical Expert',
        category: 'Technology',
        experienceYears: 1,
        pricePerHour: 500,
        skills: []
      });
    }

    res.json({
      success: true,
      data: expert
    });
  } catch (error) {
    console.error('getMyExpertProfile error:', error);
    res.status(500).json({ success: false, message: 'An internal error occurred' });
  }
};

export const getMySkills = async (req, res) => {
  try {
    let expert = await Expert.findOne({ where: { userId: req.user.id } });
    if (!expert) {
      expert = await Expert.create({
        userId: req.user.id,
        title: 'Technical Expert',
        category: 'Technology',
        experienceYears: 1,
        pricePerHour: 500,
        skills: []
      });
    }

    res.json({
      success: true,
      data: expert.skills || []
    });
  } catch (error) {
    console.error('getMySkills error:', error);
    res.status(500).json({ success: false, message: 'An internal error occurred' });
  }
};

export const updateMySkills = async (req, res) => {
  try {
    const { skills } = req.body;
    if (!Array.isArray(skills)) {
      return res.status(400).json({ success: false, message: 'Skills must be an array' });
    }

    let expert = await Expert.findOne({ where: { userId: req.user.id } });
    if (!expert) {
      expert = await Expert.create({
        userId: req.user.id,
        title: 'Technical Expert',
        category: 'Technology',
        experienceYears: 1,
        pricePerHour: 500,
        skills: []
      });
    }

    expert.skills = skills;
    await expert.save();

    res.json({
      success: true,
      message: 'Skills updated successfully',
      data: expert.skills
    });
  } catch (error) {
    console.error('updateMySkills error:', error);
    res.status(500).json({ success: false, message: 'An internal error occurred' });
  }
};

function roundOneDecimal(val) {
  return Math.round(val * 10) / 10;
}

function toDateStr(d) {
  return d.toISOString().split('T')[0];
}

export const getExpertBookingAnalytics = async (req, res) => {
  try {
    const expertUserId = req.user.id;
    const rawRange = String(req.query.range || '30d').toLowerCase();
    const validRanges = ['30d', '90d', 'all', 'custom'];
    const range = validRanges.includes(rawRange) ? rawRange : '30d';

    const now = new Date();
    const todayEnd = new Date(Date.UTC(now.getUTCFullYear(), now.getUTCMonth(), now.getUTCDate(), 23, 59, 59, 999));
    const todayDateOnly = new Date(Date.UTC(now.getUTCFullYear(), now.getUTCMonth(), now.getUTCDate()));

    let startDateObj = null;
    let endDateObj = todayEnd;
    let startDateStr = null;
    let endDateStr = toDateStr(todayDateOnly);
    let priorStartStr = null;
    let priorEndStr = null;
    let priorStartDt = null;
    let priorEndDt = null;

    if (range === 'custom') {
      const qStart = String(req.query.startDate || '').trim();
      const qEnd = String(req.query.endDate || '').trim();
      if (!DATE_KEY_REGEX.test(qStart) || !DATE_KEY_REGEX.test(qEnd)) {
        return res.status(400).json({
          success: false,
          message: 'startDate and endDate (YYYY-MM-DD) are required when range=custom'
        });
      }
      startDateObj = new Date(`${qStart}T00:00:00.000Z`);
      endDateObj = new Date(`${qEnd}T23:59:59.999Z`);
      if (startDateObj > endDateObj) {
        return res.status(400).json({
          success: false,
          message: 'startDate cannot be after endDate'
        });
      }
      startDateStr = qStart;
      endDateStr = qEnd;

      const spanDays = Math.max(1, Math.round((endDateObj - startDateObj) / 86400000));
      priorEndDt = new Date(startDateObj.getTime() - 1);
      priorStartDt = new Date(startDateObj.getTime() - spanDays * 86400000);
      priorStartStr = toDateStr(priorStartDt);
      priorEndStr = toDateStr(priorEndDt);
    } else if (range === '30d' || range === '90d') {
      const days = range === '90d' ? 90 : 30;
      startDateObj = new Date(todayDateOnly.getTime() - (days - 1) * 86400000);
      startDateStr = toDateStr(startDateObj);

      priorEndDt = new Date(startDateObj.getTime() - 1);
      priorStartDt = new Date(startDateObj.getTime() - days * 86400000);
      priorStartStr = toDateStr(priorStartDt);
      priorEndStr = toDateStr(priorEndDt);
    }

    const whereCurrent = { expertId: expertUserId };
    if (range === 'custom') {
      whereCurrent.date = { [Op.between]: [startDateStr, endDateStr] };
    } else if (range === '30d' || range === '90d') {
      whereCurrent[Op.or] = [
        { date: { [Op.between]: [startDateStr, endDateStr] } },
        { createdAt: { [Op.between]: [startDateObj, endDateObj] } }
      ];
    }

    const bookings = await Booking.findAll({
      where: whereCurrent,
      order: [['date', 'ASC'], ['timeSlot', 'ASC']]
    });

    let priorCount = null;
    if (priorStartStr && priorEndStr) {
      const wherePrior = range === 'custom'
        ? { expertId: expertUserId, date: { [Op.between]: [priorStartStr, priorEndStr] } }
        : {
            expertId: expertUserId,
            [Op.or]: [
              { date: { [Op.between]: [priorStartStr, priorEndStr] } },
              { createdAt: { [Op.between]: [priorStartDt, priorEndDt] } }
            ]
          };
      priorCount = await Booking.count({ where: wherePrior });
    }

    const totalBookings = bookings.length;
    const growthPercent = (priorCount !== null && priorCount > 0)
      ? roundOneDecimal(((totalBookings - priorCount) / priorCount) * 100)
      : null;

    let acceptedCount = 0;
    let rejectedCount = 0;
    let completedCount = 0;
    let confirmedCount = 0;
    let pendingCount = 0;
    let cancelledOrRejectedCount = 0;
    let totalDuration = 0;
    let totalRevenue = 0;
    let paidSessionCount = 0;

    const learnerCounts = new Map();
    const typeCounts = { video: 0, audio: 0, chat: 0 };
    const slotCounts = new Map();
    const weekdayCounts = new Map();
    const weekdayNames = ['Sunday', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday'];

    for (const b of bookings) {
      const status = (b.bookingStatus || 'PENDING').toUpperCase();
      if (['PAYMENT_PENDING', 'CONFIRMED', 'COMPLETED'].includes(status)) {
        acceptedCount += 1;
      }
      if (['REJECTED', 'EXPERT_CANCELLED'].includes(status)) {
        rejectedCount += 1;
      }

      if (status === 'COMPLETED') completedCount += 1;
      else if (status === 'CONFIRMED') confirmedCount += 1;
      else if (status === 'PENDING' || status === 'PAYMENT_PENDING') pendingCount += 1;
      else cancelledOrRejectedCount += 1;

      totalDuration += parseInt(b.durationMinutes || 0, 10);

      const isRevenueBearing = b.paymentStatus === 'PAID' || (status === 'COMPLETED' && b.paymentStatus !== 'REFUNDED');
      if (isRevenueBearing) {
        totalRevenue += parseInt(b.amount || 0, 10);
        paidSessionCount += 1;
      }

      if (b.learnerId) {
        learnerCounts.set(b.learnerId, (learnerCounts.get(b.learnerId) || 0) + 1);
      }

      const sType = String(b.sessionType || 'video').toLowerCase();
      if (typeCounts[sType] !== undefined) {
        typeCounts[sType] += 1;
      }

      if (b.timeSlot) {
        slotCounts.set(b.timeSlot, (slotCounts.get(b.timeSlot) || 0) + 1);
      }

      if (b.date) {
        const dObj = new Date(`${b.date}T00:00:00.000Z`);
        if (!Number.isNaN(dObj.getTime())) {
          const dayName = weekdayNames[dObj.getUTCDay()];
          weekdayCounts.set(dayName, (weekdayCounts.get(dayName) || 0) + 1);
        }
      }
    }

    const decidedCount = acceptedCount + rejectedCount;
    const acceptanceRate = decidedCount > 0
      ? roundOneDecimal((acceptedCount / decidedCount) * 100)
      : 0.0;

    const postDecisionTotal = completedCount + confirmedCount + cancelledOrRejectedCount;
    const completionRate = postDecisionTotal > 0
      ? roundOneDecimal((completedCount / postDecisionTotal) * 100)
      : 0.0;

    const averageDurationMinutes = totalBookings > 0
      ? Math.round(totalDuration / totalBookings)
      : 0;

    const uniqueLearners = learnerCounts.size;
    let repeatLearners = 0;
    for (const c of learnerCounts.values()) {
      if (c > 1) repeatLearners += 1;
    }
    const repeatLearnerRate = uniqueLearners > 0
      ? roundOneDecimal((repeatLearners / uniqueLearners) * 100)
      : 0.0;

    // Build timeline buckets
    const timeline = [];
    if (range === '90d') {
      const monthNames = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
      const monthBuckets = [];
      for (let offset = 2; offset >= 0; offset--) {
        const d = new Date(Date.UTC(todayDateOnly.getUTCFullYear(), todayDateOnly.getUTCMonth() - offset, 1));
        const key = `${d.getUTCFullYear()}-${String(d.getUTCMonth() + 1).padStart(2, '0')}`;
        monthBuckets.push({
          key,
          label: monthNames[d.getUTCMonth()],
          count: 0,
          revenue: 0
        });
      }
      for (const b of bookings) {
        const effDate = b.date && b.date <= endDateStr ? b.date : (b.createdAt ? toDateStr(new Date(b.createdAt)) : endDateStr);
        const ym = effDate.slice(0, 7);
        const bucket = monthBuckets.find((m) => m.key === ym) || monthBuckets[monthBuckets.length - 1];
        bucket.count += 1;
        if (b.paymentStatus === 'PAID' || (b.bookingStatus === 'COMPLETED' && b.paymentStatus !== 'REFUNDED')) {
          bucket.revenue += parseInt(b.amount || 0, 10);
        }
      }
      const maxCount = Math.max(0, ...monthBuckets.map((m) => m.count));
      for (const m of monthBuckets) {
        timeline.push({
          label: m.label,
          count: m.count,
          revenue: m.revenue,
          isPeak: maxCount > 0 && m.count === maxCount
        });
      }
    } else {
      // 4 weekly buckets (works cleanly for 30d, custom, and all)
      const effectiveStart = startDateObj || (bookings.length > 0 && bookings[0].date
        ? new Date(`${bookings[0].date}T00:00:00.000Z`)
        : new Date(todayDateOnly.getTime() - 29 * 86400000));
      const effectiveEndMs = Math.max(effectiveStart.getTime() + 4 * 86400000, endDateObj.getTime());
      const totalSpanMs = effectiveEndMs - effectiveStart.getTime();
      const bucketMs = totalSpanMs / 4;

      const weekBuckets = [0, 1, 2, 3].map((idx) => ({
        label: `Week ${idx + 1}`,
        count: 0,
        revenue: 0
      }));

      for (const b of bookings) {
        const rawDateStr = b.date && b.date <= endDateStr
          ? b.date
          : (b.createdAt ? toDateStr(new Date(b.createdAt)) : endDateStr);
        const bMs = new Date(`${rawDateStr}T12:00:00.000Z`).getTime();
        let idx = Math.floor((bMs - effectiveStart.getTime()) / bucketMs);
        if (idx < 0) idx = 0;
        if (idx > 3) idx = 3;
        weekBuckets[idx].count += 1;
        if (b.paymentStatus === 'PAID' || (b.bookingStatus === 'COMPLETED' && b.paymentStatus !== 'REFUNDED')) {
          weekBuckets[idx].revenue += parseInt(b.amount || 0, 10);
        }
      }

      const maxCount = Math.max(0, ...weekBuckets.map((w) => w.count));
      for (const w of weekBuckets) {
        timeline.push({
          label: w.label,
          count: w.count,
          revenue: w.revenue,
          isPeak: maxCount > 0 && w.count === maxCount
        });
      }
    }

    const sessionTypeBreakdown = [
      {
        type: 'video',
        label: 'Video Call',
        count: typeCounts.video,
        percentage: totalBookings > 0 ? roundOneDecimal((typeCounts.video / totalBookings) * 100) : 0.0
      },
      {
        type: 'audio',
        label: 'Audio Call',
        count: typeCounts.audio,
        percentage: totalBookings > 0 ? roundOneDecimal((typeCounts.audio / totalBookings) * 100) : 0.0
      },
      {
        type: 'chat',
        label: 'Chat',
        count: typeCounts.chat,
        percentage: totalBookings > 0 ? roundOneDecimal((typeCounts.chat / totalBookings) * 100) : 0.0
      }
    ];

    let peakTimeSlot = null;
    let peakSlotCount = 0;
    for (const [slot, c] of slotCounts.entries()) {
      if (c > peakSlotCount) {
        peakSlotCount = c;
        peakTimeSlot = slot;
      }
    }

    let peakWeekday = null;
    let peakDayCount = 0;
    for (const [day, c] of weekdayCounts.entries()) {
      if (c > peakDayCount) {
        peakDayCount = c;
        peakWeekday = day;
      }
    }

    const avgRevenuePerSession = paidSessionCount > 0
      ? Math.round(totalRevenue / paidSessionCount)
      : 0;

    res.json({
      success: true,
      data: {
        range,
        startDate: startDateStr,
        endDate: endDateStr,
        summary: {
          totalBookings,
          growthPercent,
          acceptanceRate,
          completionRate,
          averageDurationMinutes,
          totalRevenue,
          uniqueLearners,
          repeatLearners,
          repeatLearnerRate
        },
        timeline,
        sessionTypeBreakdown,
        statusBreakdown: {
          completed: completedCount,
          confirmed: confirmedCount,
          pending: pendingCount,
          cancelledOrRejected: cancelledOrRejectedCount
        },
        insights: {
          peakTimeSlot,
          peakWeekday,
          avgRevenuePerSession
        }
      }
    });
  } catch (error) {
    console.error('getExpertBookingAnalytics error:', error);
    res.status(500).json({ success: false, message: 'An internal error occurred' });
  }
};
