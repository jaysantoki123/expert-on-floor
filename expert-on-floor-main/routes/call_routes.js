import express from 'express';
import { authMiddleware } from '../middleware/auth.js';
import { getCallConfig, getBookingCallAccess, getActiveCall, getCommunicationAccessWithUser } from '../controllers/call_controller.js';

const router = express.Router();
router.use(authMiddleware);

router.get('/config', getCallConfig);
router.get('/active', getActiveCall);
router.get('/access-with/:userId', getCommunicationAccessWithUser);
router.get('/booking/:bookingId/access', getBookingCallAccess);

export default router;
