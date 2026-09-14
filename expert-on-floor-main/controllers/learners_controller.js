import { Op } from 'sequelize';
import xss from 'xss';
import { Booking, Expert, MentorNote, Roadmap, Review, User } from '../models/index.js';

const ACTIVE_BOOKING_STATUSES = ['CONFIRMED', 'COMPLETED', 'PENDING', 'PAYMENT_PENDING'];
const UPCOMING_STATUSES = ['CONFIRMED', 'PENDING', 'PAYMENT_PENDING'];

const formatRelativeTime = (dateValue) => {
  if (!dateValue) return 'Recently';
  const dt = new Date(dateValue);
  if (Number.isNaN(dt.getTime())) return 'Recently';

  const diffMs = Date.now() - dt.getTime();
  if (diffMs < 60 * 1000) return 'Just now';
  const diffMins = Math.floor(diffMs / (60 * 1000));
  if (diffMins < 60) return `${diffMins} min${diffMins === 1 ? '' : 's'} ago`;
  const diffHours = Math.floor(diffMins / 60);
  if (diffHours < 24) return `${diffHours} hour${diffHours === 1 ? '' : 's'} ago`;
  const diffDays = Math.floor(diffHours / 24);
  if (diffDays < 30) return `${diffDays} day${diffDays === 1 ? '' : 's'} ago`;
  return dt.toISOString().split('T')[0];
};

const formatNextSession = (booking) => {
  if (!booking) return 'None scheduled';
  const rawTime = String(booking.timeSlot || '').slice(0, 5);
  return rawTime ? `${booking.date}, ${rawTime}` : String(booking.date || 'Scheduled');
};

const extractRoadmapDetails = (roadmap, fallbackCompletedTopics = []) => {
  const completedMilestones = [];
  const pendingRoadmapTasks = [];

  if (roadmap && Array.isArray(roadmap.phases)) {
    roadmap.phases.forEach((phase, index) => {
      const label =
        (phase && (phase.title || phase.name || phase.topic || phase.milestone)) ||
        `Phase ${index + 1}`;
      if (phase && phase.isCompleted) {
        completedMilestones.push(String(label));
      } else {
        if (phase && Array.isArray(phase.tasks) && phase.tasks.length > 0) {
          phase.tasks.slice(0, 2).forEach((t) => {
            const text = typeof t === 'string' ? t : t?.title || t?.name;
            if (text) pendingRoadmapTasks.push(String(text));
          });
        } else {
          pendingRoadmapTasks.push(String(label));
        }
      }
    });
  }

  if (completedMilestones.length === 0 && fallbackCompletedTopics.length > 0) {
    for (const topic of fallbackCompletedTopics) {
      if (topic && !completedMilestones.includes(topic)) {
        completedMilestones.push(topic);
      }
    }
  }

  return { completedMilestones, pendingRoadmapTasks };
};

const buildLearnerSummary = ({
  learnerUser,
  learnerBookings,
  roadmap,
  mentorNoteRecord,
}) => {
  const sortedBookings = [...learnerBookings].sort((a, b) => {
    const aKey = `${a.date || ''} ${a.timeSlot || ''}`;
    const bKey = `${b.date || ''} ${b.timeSlot || ''}`;
    return bKey.localeCompare(aKey);
  });

  const completedBookings = sortedBookings.filter((b) => b.bookingStatus === 'COMPLETED');
  const todayStr = new Date().toISOString().split('T')[0];

  const upcomingBookings = sortedBookings
    .filter(
      (b) =>
        UPCOMING_STATUSES.includes(b.bookingStatus) &&
        (!b.date || String(b.date) >= todayStr)
    )
    .sort((a, b) => `${a.date} ${a.timeSlot}`.localeCompare(`${b.date} ${b.timeSlot}`));

  const nextBooking = upcomingBookings[0] || sortedBookings.find((b) => UPCOMING_STATUSES.includes(b.bookingStatus));
  const completedTopics = completedBookings.map((b) => b.topic).filter(Boolean);

  const { completedMilestones, pendingRoadmapTasks } = extractRoadmapDetails(
    roadmap,
    completedTopics
  );

  const rawProgressPercent = roadmap
    ? Number(roadmap.progressPercent || 0)
    : completedBookings.length > 0
      ? 100
      : 0;
  const clampedProgress = Math.max(0, Math.min(100, rawProgressPercent));
  const roadmapProgress = Number((clampedProgress / 100).toFixed(2));

  const assignedTasks =
    mentorNoteRecord && Array.isArray(mentorNoteRecord.assignedTasks) && mentorNoteRecord.assignedTasks.length > 0
      ? mentorNoteRecord.assignedTasks.map((t) => String(t))
      : pendingRoadmapTasks.slice(0, 4);

  const latestActivityDate =
    learnerUser.lastLogin ||
    sortedBookings[0]?.updatedAt ||
    learnerUser.updatedAt;

  const isCompleted =
    upcomingBookings.length === 0 &&
    completedBookings.length > 0 &&
    (!roadmap || clampedProgress >= 100);

  const goal =
    roadmap?.goal ||
    roadmap?.title ||
    sortedBookings[0]?.topic ||
    '1:1 Mentorship';

  return {
    id: String(learnerUser.id),
    learnerId: learnerUser.id,
    name: learnerUser.name,
    email: learnerUser.email,
    avatarUrl: learnerUser.profileImage || null,
    goal,
    completedSessions: completedBookings.length,
    upcomingSessions: upcomingBookings.length,
    totalSessions: sortedBookings.length,
    nextSession: formatNextSession(nextBooking),
    roadmapProgress,
    lastActive: formatRelativeTime(latestActivityDate),
    status: isCompleted ? 'Completed' : 'Active',
    completedMilestones,
    currentTasks: assignedTasks,
    mentorNote: mentorNoteRecord?.note || '',
  };
};

export const getExpertLearners = async (req, res) => {
  try {
    const expertId = req.user.id;
    const search = String(req.query.search || '').trim().toLowerCase();
    const filter = String(req.query.filter || 'all').trim().toLowerCase();

    const [bookings, expertProfile, reviewStats] = await Promise.all([
      Booking.findAll({
        where: {
          expertId,
          bookingStatus: { [Op.in]: ACTIVE_BOOKING_STATUSES },
        },
        include: [
          {
            model: User,
            as: 'learner',
            attributes: ['id', 'name', 'email', 'profileImage', 'lastLogin', 'updatedAt'],
          },
        ],
        order: [
          ['date', 'DESC'],
          ['timeSlot', 'DESC'],
        ],
      }),
      Expert.findOne({ where: { userId: expertId } }),
      Review.findAll({ where: { expertId }, attributes: ['rating'] }),
    ]);

    const bookingsByLearner = new Map();
    const userByLearner = new Map();

    for (const b of bookings) {
      if (!b.learnerId || !b.learner) continue;
      if (!bookingsByLearner.has(b.learnerId)) {
        bookingsByLearner.set(b.learnerId, []);
        userByLearner.set(b.learnerId, b.learner);
      }
      bookingsByLearner.get(b.learnerId).push(b);
    }

    const learnerIds = Array.from(bookingsByLearner.keys());

    const [roadmaps, mentorNotes] = learnerIds.length
      ? await Promise.all([
          Roadmap.findAll({
            where: { userId: { [Op.in]: learnerIds } },
            order: [['updatedAt', 'DESC']],
          }),
          MentorNote.findAll({
            where: {
              expertId,
              learnerId: { [Op.in]: learnerIds },
            },
          }),
        ])
      : [[], []];

    const roadmapByUser = new Map();
    for (const r of roadmaps) {
      if (!roadmapByUser.has(r.userId)) {
        roadmapByUser.set(r.userId, r);
      }
    }

    const noteByLearner = new Map();
    for (const n of mentorNotes) {
      noteByLearner.set(n.learnerId, n);
    }

    const allLearners = learnerIds.map((learnerId) =>
      buildLearnerSummary({
        learnerUser: userByLearner.get(learnerId),
        learnerBookings: bookingsByLearner.get(learnerId),
        roadmap: roadmapByUser.get(learnerId) || null,
        mentorNoteRecord: noteByLearner.get(learnerId) || null,
      })
    );

    const activeNow = allLearners.filter((l) => l.status === 'Active').length;
    const totalMilestones = allLearners.reduce(
      (sum, l) => sum + l.completedMilestones.length,
      0
    );

    let satisfactionRating = Number(expertProfile?.avgRating || 0);
    if ((!satisfactionRating || Number.isNaN(satisfactionRating)) && reviewStats.length > 0) {
      const avg =
        reviewStats.reduce((sum, r) => sum + Number(r.rating || 0), 0) / reviewStats.length;
      satisfactionRating = Math.round(avg * 10) / 10;
    } else {
      satisfactionRating = Math.round(satisfactionRating * 10) / 10;
    }

    const filteredLearners = allLearners.filter((l) => {
      if (search) {
        const matches =
          l.name.toLowerCase().includes(search) ||
          l.goal.toLowerCase().includes(search) ||
          (l.email || '').toLowerCase().includes(search);
        if (!matches) return false;
      }

      if (filter === 'active') return l.status === 'Active';
      if (filter === 'completed') return l.status === 'Completed';
      if (filter === 'roadmap in-progress' || filter === 'roadmap_in_progress') {
        return l.roadmapProgress > 0 && l.roadmapProgress < 1.0;
      }
      return true;
    });

    return res.json({
      success: true,
      data: filteredLearners,
      stats: {
        totalMentees: allLearners.length,
        activeNow,
        totalMilestones,
        satisfactionRating,
      },
    });
  } catch (error) {
    console.error('getExpertLearners error:', error);
    return res.status(500).json({
      success: false,
      message: 'Failed to load learners and mentees',
    });
  }
};

export const getExpertLearnerProgress = async (req, res) => {
  try {
    const expertId = req.user.id;
    const learnerId = Number.parseInt(req.params.id, 10);
    if (Number.isNaN(learnerId) || learnerId <= 0) {
      return res.status(400).json({ success: false, message: 'Invalid learner id' });
    }

    const bookings = await Booking.findAll({
      where: {
        expertId,
        learnerId,
        bookingStatus: { [Op.in]: ACTIVE_BOOKING_STATUSES },
      },
      include: [
        {
          model: User,
          as: 'learner',
          attributes: ['id', 'name', 'email', 'profileImage', 'lastLogin', 'updatedAt'],
        },
      ],
      order: [
        ['date', 'DESC'],
        ['timeSlot', 'DESC'],
      ],
    });

    if (bookings.length === 0 || !bookings[0].learner) {
      return res.status(404).json({
        success: false,
        message: 'Learner not found for this expert',
      });
    }

    const [roadmap, mentorNoteRecord] = await Promise.all([
      Roadmap.findOne({ where: { userId: learnerId }, order: [['updatedAt', 'DESC']] }),
      MentorNote.findOne({ where: { expertId, learnerId } }),
    ]);

    const summary = buildLearnerSummary({
      learnerUser: bookings[0].learner,
      learnerBookings: bookings,
      roadmap,
      mentorNoteRecord,
    });

    const recentSessions = bookings.slice(0, 10).map((b) => ({
      id: b.id,
      date: b.date,
      timeSlot: b.timeSlot,
      durationMinutes: b.durationMinutes,
      sessionType: b.sessionType,
      topic: b.topic || 'Mentorship Session',
      status: b.bookingStatus,
      amount: b.amount,
    }));

    return res.json({
      success: true,
      data: {
        ...summary,
        assignedTasks: summary.currentTasks,
        recentSessions,
        roadmap: roadmap
          ? {
              id: roadmap.id,
              title: roadmap.title,
              goal: roadmap.goal,
              progressPercent: roadmap.progressPercent,
              phases: roadmap.phases || [],
            }
          : null,
      },
    });
  } catch (error) {
    console.error('getExpertLearnerProgress error:', error);
    return res.status(500).json({
      success: false,
      message: 'Failed to load learner progress',
    });
  }
};

export const upsertLearnerMentorNote = async (req, res) => {
  try {
    const expertId = req.user.id;
    const learnerId = Number.parseInt(req.params.id, 10);
    if (Number.isNaN(learnerId) || learnerId <= 0) {
      return res.status(400).json({ success: false, message: 'Invalid learner id' });
    }

    const existingBooking = await Booking.findOne({
      where: {
        expertId,
        learnerId,
        bookingStatus: { [Op.in]: ACTIVE_BOOKING_STATUSES },
      },
    });
    if (!existingBooking) {
      return res.status(404).json({
        success: false,
        message: 'Learner not found for this expert',
      });
    }

    const noteInput =
      req.body?.note !== undefined
        ? req.body.note
        : req.body?.mentorNote !== undefined
          ? req.body.mentorNote
          : '';
    const sanitizedNote = xss(String(noteInput ?? '').trim());

    let sanitizedTasks;
    if (Array.isArray(req.body?.assignedTasks)) {
      sanitizedTasks = req.body.assignedTasks
        .map((t) => xss(String(t ?? '').trim()))
        .filter((t) => t.length > 0);
    }

    const [record, created] = await MentorNote.findOrCreate({
      where: { expertId, learnerId },
      defaults: {
        expertId,
        learnerId,
        note: sanitizedNote,
        assignedTasks: sanitizedTasks ?? [],
      },
    });

    if (!created) {
      record.note = sanitizedNote;
      if (sanitizedTasks !== undefined) {
        record.assignedTasks = sanitizedTasks;
      }
      await record.save();
    }

    return res.json({
      success: true,
      message: 'Mentor notes updated',
      data: {
        learnerId,
        mentorNote: record.note || '',
        assignedTasks: Array.isArray(record.assignedTasks) ? record.assignedTasks : [],
      },
    });
  } catch (error) {
    console.error('upsertLearnerMentorNote error:', error);
    return res.status(500).json({
      success: false,
      message: 'Failed to save mentor note',
    });
  }
};
