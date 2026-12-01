import express from 'express';
import { getExperts, getExpertById, updateExpertProfile, getExpertReviews, submitReview, registerExpert, getExpertAvailability, updateExpertAvailability, getMyAvailability, toggleVacationMode, blockDate, unblockDate, getExpertDashboard, getTodaySessions, toggleLikeReview, getMyReviews, getExpertVerificationDocument, getMyExpertProfile, getMySkills, updateMySkills, getExpertBookingAnalytics } from '../controllers/expert_controller.js';
import { getMyServices, createService, updateService, toggleServiceActive, deleteService, getExpertPublicServices } from '../controllers/service_controller.js';
import { getExpertEarnings, getPayoutMethods, addPayoutMethod, deletePayoutMethod, setDefaultPayoutMethod, requestWithdrawal, getWithdrawalsHistory, getWithdrawalReceipt } from '../controllers/earnings_controller.js';
import { getExpertLearners, getExpertLearnerProgress, upsertLearnerMentorNote } from '../controllers/learners_controller.js';
import { getMyResources, createResource, updateResource, deleteResource, uploadResourceFile, recordResourceDownload } from '../controllers/resources_controller.js';
import { getVerificationOverview, uploadCertificate, deleteCertificate, addAchievement, deleteAchievement, submitMilestone, uploadIdentityProof, uploadPanCard } from '../controllers/verification_controller.js';
import { authMiddleware, roleMiddleware } from '../middleware/auth.js';
import upload, { uploadResource, validateMagicBytes } from '../middleware/upload.js';

const router = express.Router();

/**
 * @swagger
 * tags:
 *   - name: Experts
 *     description: Expert profiles, search, reviews & availability
 *
 * /experts/dashboard:
 *   get:
 *     summary: Get expert dashboard aggregated data
 *     tags: [Experts]
 *     security:
 *       - bearerAuth: []
 *     responses:
 *       200:
 *         description: Dashboard data including earnings, sessions, and reviews
 *         content:
 *           application/json:
 *             example:
 *               success: true
 *               data:
 *                 totalEarnings: 15000
 *                 upcomingSessions: 3
 *                 completedSessions: 12
 *                 avgRating: 4.8
 *                 totalReviews: 24
 *
 * /experts:
 *   get:
 *     summary: Search and filter experts
 *     tags: [Experts]
 *     parameters:
 *       - in: query
 *         name: category
 *         schema:
 *           type: string
 *         description: e.g. Mobile Dev, AI/ML, Design
 *       - in: query
 *         name: skill
 *         schema:
 *           type: string
 *         description: Skill keyword e.g. Flutter, React
 *       - in: query
 *         name: minRating
 *         schema:
 *           type: number
 *         description: Minimum rating 1-5
 *       - in: query
 *         name: maxPrice
 *         schema:
 *           type: number
 *         description: Max price per hour in INR
 *       - in: query
 *         name: available
 *         schema:
 *           type: boolean
 *         description: true = only available experts
 *       - in: query
 *         name: sort
 *         schema:
 *           type: string
 *           enum: [rating, price_asc, price_desc, sessions]
 *       - in: query
 *         name: page
 *         schema:
 *           type: integer
 *           default: 1
 *       - in: query
 *         name: limit
 *         schema:
 *           type: integer
 *           default: 20
 *     responses:
 *       200:
 *         description: List of experts
 *         content:
 *           application/json:
 *             example:
 *               success: true
 *               data:
 *                 - id: 1
 *                   name: Rahul Sharma
 *                   category: Mobile Dev
 *                   rating: 4.9
 *                   pricePerHour: 999
 *               meta:
 *                 page: 1
 *                 total: 42
 *                 pages: 3
 *
 * /experts/top-rated:
 *   get:
 *     summary: Get top-rated experts
 *     tags: [Experts]
 *     responses:
 *       200:
 *         description: Top rated expert list
 *
 * /experts/categories:
 *   get:
 *     summary: Get available expert categories
 *     tags: [Experts]
 *     responses:
 *       200:
 *         description: Category list
 *         content:
 *           application/json:
 *             example:
 *               success: true
 *               data: [Technology, Manufacturing, Logistics, Quality Control, Safety]
 *
 * /experts/{id}:
 *   get:
 *     summary: Get full expert profile
 *     tags: [Experts]
 *     parameters:
 *       - in: path
 *         name: id
 *         required: true
 *         schema:
 *           type: integer
 *         description: Expert user ID
 *     responses:
 *       200:
 *         description: Full expert profile
 *         content:
 *           application/json:
 *             example:
 *               success: true
 *               data:
 *                 id: 1
 *                 name: Rahul Sharma
 *                 title: Senior Flutter Developer
 *                 bio: Ex-Google engineer...
 *                 skills: [Flutter, Dart, Firebase]
 *                 rating: 4.9
 *                 pricePerHour: 999
 *       404:
 *         description: Expert not found
 *
 * /experts/register:
 *   post:
 *     summary: Register the current user as an expert
 *     tags: [Experts]
 *     security:
 *       - bearerAuth: []
 *     requestBody:
 *       required: true
 *       content:
 *         application/json:
 *           schema:
 *             type: object
 *             required: [title, category, experienceYears, pricePerHour, skills]
 *             properties:
 *               title:
 *                 type: string
 *                 example: Senior Flutter Developer
 *               category:
 *                 type: string
 *                 example: Mobile Dev
 *               experienceYears:
 *                 type: integer
 *                 example: 8
 *               pricePerHour:
 *                 type: integer
 *                 example: 999
 *               skills:
 *                 type: array
 *                 items:
 *                   type: string
 *                 example: [Flutter, Dart, Firebase]
 *               bio:
 *                 type: string
 *               achievements:
 *                 type: array
 *                 items:
 *                   type: string
 *     responses:
 *       201:
 *         description: Expert profile created
 *
 * /experts/profile:
 *   put:
 *     summary: Expert updates their own profile
 *     tags: [Experts]
 *     security:
 *       - bearerAuth: []
 *     requestBody:
 *       content:
 *         application/json:
 *           schema:
 *             type: object
 *             properties:
 *               title:
 *                 type: string
 *               bio:
 *                 type: string
 *               pricePerHour:
 *                 type: integer
 *               skills:
 *                 type: array
 *                 items:
 *                   type: string
 *               isAvailable:
 *                 type: boolean
 *     responses:
 *       200:
 *         description: Profile updated
 *
 * /experts/{id}/reviews:
 *   get:
 *     summary: Get paginated reviews of an expert
 *     tags: [Experts]
 *     parameters:
 *       - in: path
 *         name: id
 *         required: true
 *         schema:
 *           type: integer
 *       - in: query
 *         name: page
 *         schema:
 *           type: integer
 *       - in: query
 *         name: limit
 *         schema:
 *           type: integer
 *     responses:
 *       200:
 *         description: List of reviews
 *   post:
 *     summary: Submit a review after completing a session
 *     tags: [Experts]
 *     security:
 *       - bearerAuth: []
 *     parameters:
 *       - in: path
 *         name: id
 *         required: true
 *         schema:
 *           type: integer
 *     requestBody:
 *       required: true
 *       content:
 *         application/json:
 *           schema:
 *             type: object
 *             required: [bookingId, rating]
 *             properties:
 *               bookingId:
 *                 type: integer
 *                 example: 42
 *               rating:
 *                 type: integer
 *                 minimum: 1
 *                 maximum: 5
 *                 example: 5
 *               comment:
 *                 type: string
 *                 example: Excellent session! Very clear explanations.
 *     responses:
 *       201:
 *         description: Review submitted
 *
 * /experts/{id}/availability:
 *   get:
 *     summary: Get available time slots for an expert
 *     tags: [Experts]
 *     security:
 *       - bearerAuth: []
 *     parameters:
 *       - in: path
 *         name: id
 *         required: true
 *         schema:
 *           type: integer
 *       - in: query
 *         name: startDate
 *         schema:
 *           type: string
 *           format: date
 *         example: "2026-05-15"
 *     responses:
 *       200:
 *         description: Available slots
 *         content:
 *           application/json:
 *             example:
 *               success: true
 *               data:
 *                 2026-05-15: [09:00, 10:00, 14:00]
 *   post:
 *     summary: Expert sets their availability slots
 *     tags: [Experts]
 *     security:
 *       - bearerAuth: []
 *     parameters:
 *       - in: path
 *         name: id
 *         required: true
 *         schema:
 *           type: integer
 *     requestBody:
 *       required: true
 *       content:
 *         application/json:
 *           schema:
 *             type: object
 *             properties:
 *               availability:
 *                 type: object
 *                 example:
 *                   2026-05-15: [09:00, 10:00, 14:00]
 *     responses:
 *       200:
 *         description: Availability updated
 */

router.get('/', getExperts);
router.get('/top-rated', getExperts);
router.get('/categories', (req, res) => res.json({ success: true, data: ['Technology', 'Manufacturing', 'Logistics', 'Quality Control', 'Safety'] }));
router.get('/dashboard', authMiddleware, roleMiddleware(['expert']), getExpertDashboard);
router.get('/analytics', authMiddleware, roleMiddleware(['expert']), getExpertBookingAnalytics);
router.get('/today-sessions', authMiddleware, roleMiddleware(['expert']), getTodaySessions);
router.get('/my-reviews', authMiddleware, getMyReviews);
router.get('/profile', authMiddleware, roleMiddleware(['expert']), getMyExpertProfile);
router.put('/profile', authMiddleware, roleMiddleware(['expert']), updateExpertProfile);
router.get('/skills', authMiddleware, roleMiddleware(['expert']), getMySkills);
router.put('/skills', authMiddleware, roleMiddleware(['expert']), updateMySkills);

// Expert Services Management (Must precede /:id to prevent route shadowing)
router.get('/services', authMiddleware, roleMiddleware(['expert']), getMyServices);
router.post('/services', authMiddleware, roleMiddleware(['expert']), createService);
router.put('/services/:id', authMiddleware, roleMiddleware(['expert']), updateService);
router.patch('/services/:id/toggle', authMiddleware, roleMiddleware(['expert']), toggleServiceActive);
router.delete('/services/:id', authMiddleware, roleMiddleware(['expert']), deleteService);

// Expert Availability Management (Must precede /:id to prevent route shadowing)
router.get('/availability', authMiddleware, roleMiddleware(['expert']), getMyAvailability);
router.put('/availability', authMiddleware, roleMiddleware(['expert']), updateExpertAvailability);
router.patch('/availability/vacation-mode', authMiddleware, roleMiddleware(['expert']), toggleVacationMode);
router.post('/availability/block-date', authMiddleware, roleMiddleware(['expert']), blockDate);
router.delete('/availability/block-date/:date', authMiddleware, roleMiddleware(['expert']), unblockDate);

// Expert Earnings, Payout Methods & Withdrawals (Must precede /:id)
router.get('/earnings', authMiddleware, roleMiddleware(['expert']), getExpertEarnings);
router.get('/payout-methods', authMiddleware, roleMiddleware(['expert']), getPayoutMethods);
router.post('/payout-methods', authMiddleware, roleMiddleware(['expert']), addPayoutMethod);
router.delete('/payout-methods/:id', authMiddleware, roleMiddleware(['expert']), deletePayoutMethod);
router.patch('/payout-methods/:id/default', authMiddleware, roleMiddleware(['expert']), setDefaultPayoutMethod);
router.post('/withdraw', authMiddleware, roleMiddleware(['expert']), requestWithdrawal);
router.get('/withdrawals', authMiddleware, roleMiddleware(['expert']), getWithdrawalsHistory);
router.get('/withdrawals/:id/receipt', authMiddleware, roleMiddleware(['expert']), getWithdrawalReceipt);

// Expert Learners & Mentees Management (Must precede /:id)
router.get('/learners', authMiddleware, roleMiddleware(['expert']), getExpertLearners);
router.get('/learners/:id/progress', authMiddleware, roleMiddleware(['expert']), getExpertLearnerProgress);
router.put('/learners/:id/note', authMiddleware, roleMiddleware(['expert']), upsertLearnerMentorNote);

const handleResourceMulter = (req, res, next) => {
  uploadResource.single('resourceFile')(req, res, (err) => {
    if (err) {
      return res.status(400).json({
        success: false,
        message: err.message || 'Invalid resource file upload',
      });
    }
    return next();
  });
};

// Shared Learning Resources Management (Must precede /:id)
router.get('/resources', authMiddleware, roleMiddleware(['expert']), getMyResources);
router.post('/resources', authMiddleware, roleMiddleware(['expert']), createResource);
router.post('/resources/upload', authMiddleware, roleMiddleware(['expert']), handleResourceMulter, uploadResourceFile);
router.put('/resources/:id', authMiddleware, roleMiddleware(['expert']), updateResource);
router.delete('/resources/:id', authMiddleware, roleMiddleware(['expert']), deleteResource);
router.post('/resources/:id/download', authMiddleware, recordResourceDownload);

// Verification & Trust Badges, Certificates & Achievements (Must precede /:id)
const handleCertificateMulter = (req, res, next) => {
  upload.fields([{ name: 'certificate', maxCount: 1 }, { name: 'document', maxCount: 1 }])(req, res, (err) => {
    if (err) {
      return res.status(400).json({
        success: false,
        message: err.message || 'Invalid certificate file upload',
      });
    }
    if (req.files) {
      if (req.files.certificate && req.files.certificate.length > 0) {
        req.file = req.files.certificate[0];
      } else if (req.files.document && req.files.document.length > 0) {
        req.file = req.files.document[0];
      }
    }
    return next();
  });
};

router.get('/verification', authMiddleware, roleMiddleware(['expert']), getVerificationOverview);
router.post('/verification/certificate', authMiddleware, roleMiddleware(['expert']), handleCertificateMulter, validateMagicBytes, uploadCertificate);
router.post('/verification/upload', authMiddleware, roleMiddleware(['expert']), handleCertificateMulter, validateMagicBytes, uploadCertificate);
router.delete('/verification/certificate/:id', authMiddleware, roleMiddleware(['expert']), deleteCertificate);
router.post('/verification/achievement', authMiddleware, roleMiddleware(['expert']), addAchievement);
router.delete('/verification/achievement/:id', authMiddleware, roleMiddleware(['expert']), deleteAchievement);
router.post('/verification/milestone', authMiddleware, roleMiddleware(['expert']), submitMilestone);
router.post('/verification/identity', authMiddleware, roleMiddleware(['expert']), handleCertificateMulter, validateMagicBytes, uploadIdentityProof);
router.post('/verification/pan', authMiddleware, roleMiddleware(['expert']), handleCertificateMulter, validateMagicBytes, uploadPanCard);

router.get('/:id', getExpertById);
router.get('/:id/services', getExpertPublicServices);
router.get('/:id/reviews', getExpertReviews);
router.get('/:id/availability', getExpertAvailability);

router.post('/register', authMiddleware, registerExpert);
router.post('/:id/reviews', authMiddleware, submitReview);
router.post('/:id/availability', authMiddleware, roleMiddleware(['expert']), updateExpertAvailability);
router.post('/reviews/:id/like', authMiddleware, toggleLikeReview);
router.get('/documents/:filename', authMiddleware, getExpertVerificationDocument);

export default router;
