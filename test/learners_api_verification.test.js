import dotenv from 'dotenv';
dotenv.config();

import assert from 'assert';
import express from 'express';
import http from 'http';
import jwt from 'jsonwebtoken';
import sequelize from '../config/database.js';
import { Booking, Expert, MentorNote, Roadmap, User } from '../models/index.js';
import expertRoutes from '../routes/expert_routes.js';

async function runLearnersApiVerificationTests() {
  console.log('🧪 Starting Expert Learners & Mentees Backend Verification Tests...');
  let server;
  const cleanupIds = {
    bookingIds: [],
    roadmapIds: [],
    mentorNoteIds: [],
    expertIds: [],
    userIds: [],
  };

  try {
    await sequelize.authenticate();
    await MentorNote.sync({ alter: true });
    console.log('✅ Database connected and mentor_notes table ready');

    const suffix = Date.now();
    const expertUser = await User.create({
      name: 'Learners Test Expert',
      email: `test_learners_expert_${suffix}@example.com`,
      phone: '9876511101',
      password: 'hashedpassword123',
      role: 'expert',
    });
    cleanupIds.userIds.push(expertUser.id);

    const expertProfile = await Expert.create({
      userId: expertUser.id,
      title: 'Principal Mobile Architect',
      category: 'Technology',
      experienceYears: 9,
      pricePerHour: 1500,
      skills: ['Flutter', 'Node.js'],
      avgRating: 4.8,
      totalReviews: 10,
    });
    cleanupIds.expertIds.push(expertProfile.id);

    const otherExpertUser = await User.create({
      name: 'Other Test Expert',
      email: `test_other_expert_${suffix}@example.com`,
      phone: '9876511102',
      password: 'hashedpassword123',
      role: 'expert',
    });
    cleanupIds.userIds.push(otherExpertUser.id);

    const learner1 = await User.create({
      name: 'Aarav Sharma',
      email: `aarav_${suffix}@example.com`,
      phone: '9876511103',
      password: 'hashedpassword123',
      role: 'learner',
      profileImage: 'https://res.cloudinary.com/demo/image/upload/v1/aarav.jpg',
    });
    cleanupIds.userIds.push(learner1.id);

    const learner2 = await User.create({
      name: 'Meera Nair',
      email: `meera_${suffix}@example.com`,
      phone: '9876511104',
      password: 'hashedpassword123',
      role: 'learner',
    });
    cleanupIds.userIds.push(learner2.id);

    const unrelatedLearner = await User.create({
      name: 'Unrelated Learner',
      email: `unrelated_${suffix}@example.com`,
      phone: '9876511105',
      password: 'hashedpassword123',
      role: 'learner',
    });
    cleanupIds.userIds.push(unrelatedLearner.id);

    const roadmap1 = await Roadmap.create({
      userId: learner1.id,
      goal: 'Master Flutter Architecture',
      title: 'Flutter Pro Track',
      progressPercent: 50,
      phases: [
        { title: 'Dart Basics', isCompleted: true },
        { title: 'State Management', isCompleted: true },
        { title: 'Offline Sync with Hive', isCompleted: false },
        { title: 'CI/CD Deployment', isCompleted: false },
      ],
    });
    cleanupIds.roadmapIds.push(roadmap1.id);

    const tomorrow = new Date(Date.now() + 24 * 60 * 60 * 1000).toISOString().split('T')[0];
    const yesterday = new Date(Date.now() - 24 * 60 * 60 * 1000).toISOString().split('T')[0];

    const b1 = await Booking.create({
      learnerId: learner1.id,
      expertId: expertUser.id,
      sessionType: 'video',
      date: yesterday,
      timeSlot: '10:00:00',
      durationMinutes: 60,
      topic: 'Flutter Provider Deep Dive',
      bookingStatus: 'COMPLETED',
      paymentStatus: 'PAID',
      amount: 1500,
    });
    const b2 = await Booking.create({
      learnerId: learner1.id,
      expertId: expertUser.id,
      sessionType: 'video',
      date: tomorrow,
      timeSlot: '15:30:00',
      durationMinutes: 60,
      topic: 'Clean Architecture Review',
      bookingStatus: 'CONFIRMED',
      paymentStatus: 'PAID',
      amount: 1500,
    });
    const b3 = await Booking.create({
      learnerId: learner2.id,
      expertId: expertUser.id,
      sessionType: 'audio',
      date: yesterday,
      timeSlot: '12:00:00',
      durationMinutes: 45,
      topic: 'System Design Mock',
      bookingStatus: 'COMPLETED',
      paymentStatus: 'PAID',
      amount: 1200,
    });
    const bUnrelated = await Booking.create({
      learnerId: unrelatedLearner.id,
      expertId: otherExpertUser.id,
      sessionType: 'chat',
      date: tomorrow,
      timeSlot: '11:00:00',
      durationMinutes: 30,
      topic: 'Other Expert Session',
      bookingStatus: 'CONFIRMED',
      paymentStatus: 'PAID',
      amount: 500,
    });
    cleanupIds.bookingIds.push(b1.id, b2.id, b3.id, bUnrelated.id);

    const token = jwt.sign(
      { id: expertUser.id, role: 'expert', email: expertUser.email },
      process.env.JWT_SECRET,
      { expiresIn: '1h', algorithm: 'HS256' }
    );

    const app = express();
    app.use(express.json());
    app.use('/v1/experts', expertRoutes);

    server = http.createServer(app);
    await new Promise((resolve) => server.listen(0, '127.0.0.1', resolve));
    const { port } = server.address();
    const baseUrl = `http://127.0.0.1:${port}/v1/experts`;

    // 1. GET /v1/experts/learners
    console.log('1️⃣ Testing GET /v1/experts/learners aggregation & stats...');
    const res1 = await fetch(`${baseUrl}/learners`, {
      headers: { Authorization: `Bearer ${token}` },
    });
    const body1 = await res1.json();
    assert.strictEqual(res1.status, 200);
    assert.strictEqual(body1.success, true);
    assert.strictEqual(body1.data.length, 2, 'Must exclude unrelated learner');
    assert.strictEqual(body1.stats.totalMentees, 2);
    assert.strictEqual(body1.stats.activeNow, 1);
    assert.strictEqual(body1.stats.totalMilestones, 3); // 2 roadmap + 1 completed topic fallback
    assert.strictEqual(body1.stats.satisfactionRating, 4.8);

    const l1 = body1.data.find((x) => x.learnerId === learner1.id);
    assert.ok(l1);
    assert.strictEqual(l1.name, 'Aarav Sharma');
    assert.strictEqual(l1.goal, 'Master Flutter Architecture');
    assert.strictEqual(l1.completedSessions, 1);
    assert.strictEqual(l1.upcomingSessions, 1);
    assert.strictEqual(l1.roadmapProgress, 0.5);
    assert.strictEqual(l1.status, 'Active');
    assert.deepStrictEqual(l1.completedMilestones, ['Dart Basics', 'State Management']);

    const l2 = body1.data.find((x) => x.learnerId === learner2.id);
    assert.ok(l2);
    assert.strictEqual(l2.status, 'Completed');
    console.log('✅ Learners list & summary stats verified');

    // 2. Query filters (?filter=completed & ?search=...)
    console.log('2️⃣ Testing search & filter query parameters...');
    const resFiltered = await fetch(`${baseUrl}/learners?filter=completed`, {
      headers: { Authorization: `Bearer ${token}` },
    });
    const bodyFiltered = await resFiltered.json();
    assert.strictEqual(resFiltered.status, 200);
    assert.strictEqual(bodyFiltered.data.length, 1);
    assert.strictEqual(bodyFiltered.data[0].learnerId, learner2.id);
    assert.strictEqual(bodyFiltered.stats.totalMentees, 2);

    const resSearched = await fetch(`${baseUrl}/learners?search=Flutter`, {
      headers: { Authorization: `Bearer ${token}` },
    });
    const bodySearched = await resSearched.json();
    assert.strictEqual(bodySearched.data.length, 1);
    assert.strictEqual(bodySearched.data[0].learnerId, learner1.id);
    console.log('✅ Search and filter parameters verified');

    // 3. PUT /v1/experts/learners/:id/note
    console.log('3️⃣ Testing PUT /v1/experts/learners/:id/note persistence & IDOR guard...');
    const resNote = await fetch(`${baseUrl}/learners/${learner1.id}/note`, {
      method: 'PUT',
      headers: {
        Authorization: `Bearer ${token}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        note: 'Strong progress on Provider architecture',
        assignedTasks: ['Implement Hive offline sync', 'Add widget tests'],
      }),
    });
    const bodyNote = await resNote.json();
    assert.strictEqual(resNote.status, 200);
    assert.strictEqual(bodyNote.data.mentorNote, 'Strong progress on Provider architecture');
    assert.deepStrictEqual(bodyNote.data.assignedTasks, [
      'Implement Hive offline sync',
      'Add widget tests',
    ]);

    const noteRecord = await MentorNote.findOne({
      where: { expertId: expertUser.id, learnerId: learner1.id },
    });
    assert.ok(noteRecord);
    cleanupIds.mentorNoteIds.push(noteRecord.id);

    const resIdor = await fetch(`${baseUrl}/learners/${unrelatedLearner.id}/note`, {
      method: 'PUT',
      headers: {
        Authorization: `Bearer ${token}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({ note: 'Should fail' }),
    });
    assert.strictEqual(resIdor.status, 404);
    console.log('✅ Mentor note persistence & IDOR protection verified');

    // 4. GET /v1/experts/learners/:id/progress
    console.log('4️⃣ Testing GET /v1/experts/learners/:id/progress...');
    const resProg = await fetch(`${baseUrl}/learners/${learner1.id}/progress`, {
      headers: { Authorization: `Bearer ${token}` },
    });
    const bodyProg = await resProg.json();
    assert.strictEqual(resProg.status, 200);
    assert.strictEqual(bodyProg.data.mentorNote, 'Strong progress on Provider architecture');
    assert.strictEqual(bodyProg.data.recentSessions.length, 2);
    assert.strictEqual(bodyProg.data.roadmap.phases.length, 4);
    console.log('✅ Individual learner progress endpoint verified');

    console.log('\n🎉 ALL EXPERT LEARNERS & MENTEES BACKEND TESTS PASSED!');
  } finally {
    if (cleanupIds.mentorNoteIds.length) {
      await MentorNote.destroy({ where: { id: cleanupIds.mentorNoteIds } }).catch(() => {});
    }
    if (cleanupIds.roadmapIds.length) {
      await Roadmap.destroy({ where: { id: cleanupIds.roadmapIds } }).catch(() => {});
    }
    if (cleanupIds.bookingIds.length) {
      await Booking.destroy({ where: { id: cleanupIds.bookingIds } }).catch(() => {});
    }
    if (cleanupIds.expertIds.length) {
      await Expert.destroy({ where: { id: cleanupIds.expertIds } }).catch(() => {});
    }
    if (cleanupIds.userIds.length) {
      await User.destroy({ where: { id: cleanupIds.userIds } }).catch(() => {});
    }
    if (server) {
      await new Promise((resolve) => server.close(resolve));
    }
    await sequelize.close();
  }
}

runLearnersApiVerificationTests().catch((err) => {
  console.error('❌ Test failed:', err);
  process.exit(1);
});
