import sequelize from '../config/database.js';
import User from './User.js';
import Expert from './Expert.js';
import Booking from './Booking.js';
import Review from './Review.js';
import Payment from './Payment.js';
import CommunityPost from './CommunityPost.js';
import Answer from './Answer.js';
import Roadmap from './Roadmap.js';
import Notification from './Notification.js';
import Conversation from './Conversation.js';
import Message from './Message.js';
import SessionHistory from './SessionHistory.js';
import ExpertService from './ExpertService.js';
import PayoutMethod from './PayoutMethod.js';
import Withdrawal from './Withdrawal.js';
import MentorNote from './MentorNote.js';
import LearningResource from './LearningResource.js';
import ExpertCertificate from './ExpertCertificate.js';

// Associations
User.hasOne(Expert, { foreignKey: 'userId', as: 'expertProfile' });
Expert.belongsTo(User, { foreignKey: 'userId', as: 'user' });

User.hasMany(ExpertService, { foreignKey: 'expertId', as: 'services' });
ExpertService.belongsTo(User, { foreignKey: 'expertId', as: 'expert' });
Expert.hasMany(ExpertService, { foreignKey: 'expertId', sourceKey: 'userId', as: 'services' });
ExpertService.belongsTo(Expert, { foreignKey: 'expertId', targetKey: 'userId', as: 'expertProfile' });

User.hasMany(SessionHistory, { foreignKey: 'learnerId', as: 'sessions' });
SessionHistory.belongsTo(User, { foreignKey: 'learnerId', as: 'learner' });


User.hasMany(Booking, { foreignKey: 'learnerId', as: 'learnerBookings' });
User.hasMany(Booking, { foreignKey: 'expertId', as: 'expertBookings' });
Booking.belongsTo(User, { foreignKey: 'learnerId', as: 'learner' });
Booking.belongsTo(User, { foreignKey: 'expertId', as: 'expert' });

Booking.hasOne(Review, { foreignKey: 'bookingId', as: 'review' });
Review.belongsTo(Booking, { foreignKey: 'bookingId', as: 'booking' });

User.hasMany(Review, { foreignKey: 'learnerId', as: 'givenReviews' });
User.hasMany(Review, { foreignKey: 'expertId', as: 'receivedReviews' });
Review.belongsTo(User, { foreignKey: 'learnerId', as: 'learner' });
Review.belongsTo(User, { foreignKey: 'expertId', as: 'expert' });

Booking.hasOne(Payment, { foreignKey: 'bookingId', as: 'payment' });
Payment.belongsTo(Booking, { foreignKey: 'bookingId', as: 'booking' });

User.hasMany(CommunityPost, { foreignKey: 'authorId', as: 'posts' });
CommunityPost.belongsTo(User, { foreignKey: 'authorId', as: 'author' });

CommunityPost.hasMany(Answer, { foreignKey: 'postId', as: 'answers' });
Answer.belongsTo(CommunityPost, { foreignKey: 'postId', as: 'post' });

User.hasMany(Answer, { foreignKey: 'authorId', as: 'answers' });
Answer.belongsTo(User, { foreignKey: 'authorId', as: 'author' });

User.hasMany(Roadmap, { foreignKey: 'userId', as: 'roadmaps' });
Roadmap.belongsTo(User, { foreignKey: 'userId', as: 'user' });

User.hasMany(Notification, { foreignKey: 'userId', as: 'notifications' });
Notification.belongsTo(User, { foreignKey: 'userId', as: 'user' });

Booking.hasMany(Notification, { foreignKey: 'bookingId', as: 'notifications' });
Notification.belongsTo(Booking, { foreignKey: 'bookingId', as: 'booking' });

User.hasMany(PayoutMethod, { foreignKey: 'userId', as: 'payoutMethods' });
PayoutMethod.belongsTo(User, { foreignKey: 'userId', as: 'user' });
User.hasMany(Withdrawal, { foreignKey: 'userId', as: 'withdrawals' });
Withdrawal.belongsTo(User, { foreignKey: 'userId', as: 'user' });
PayoutMethod.hasMany(Withdrawal, { foreignKey: 'payoutMethodId', as: 'withdrawals' });
Withdrawal.belongsTo(PayoutMethod, { foreignKey: 'payoutMethodId', as: 'payoutMethod' });

User.hasMany(MentorNote, { foreignKey: 'expertId', as: 'writtenMentorNotes' });
User.hasMany(MentorNote, { foreignKey: 'learnerId', as: 'receivedMentorNotes' });
MentorNote.belongsTo(User, { foreignKey: 'expertId', as: 'expert' });
MentorNote.belongsTo(User, { foreignKey: 'learnerId', as: 'learner' });

User.hasMany(LearningResource, { foreignKey: 'expertId', as: 'sharedResources' });
LearningResource.belongsTo(User, { foreignKey: 'expertId', as: 'expert' });
Booking.hasMany(LearningResource, { foreignKey: 'bookingId', as: 'resources' });
LearningResource.belongsTo(Booking, { foreignKey: 'bookingId', as: 'booking' });

User.hasMany(ExpertCertificate, { foreignKey: 'expertId', as: 'certificates' });
ExpertCertificate.belongsTo(User, { foreignKey: 'expertId', as: 'expert' });
Expert.hasMany(ExpertCertificate, { foreignKey: 'expertId', sourceKey: 'userId', as: 'certificates' });
ExpertCertificate.belongsTo(Expert, { foreignKey: 'expertId', targetKey: 'userId', as: 'expertProfile' });

// Chat Associations
Conversation.belongsTo(User, { foreignKey: 'participant1Id', as: 'participant1' });
Conversation.belongsTo(User, { foreignKey: 'participant2Id', as: 'participant2' });
Conversation.hasMany(Message, { foreignKey: 'conversationId', as: 'messages' });
Message.belongsTo(Conversation, { foreignKey: 'conversationId', as: 'conversation' });
Message.belongsTo(User, { foreignKey: 'senderId', as: 'sender' });

const syncDB = async () => {
  try {
    await sequelize.authenticate();
    console.log('Database connected...');

    const env = process.env.NODE_ENV || 'development';

    if (env === 'production') {
      await sequelize.sync();
      console.log('Tables verified (production)...');
    } else {
      try {
        await sequelize.sync({ alter: true });
        console.log(`Tables synchronized (${env})...`);
      } catch (alterErr) {
        console.warn('Sequelize alter warning, falling back to standard sync:', alterErr.message);
        await sequelize.sync();
        console.log(`Tables synchronized with standard sync (${env})...`);
      }
    }
  } catch (err) {
    console.error('Sequelize sync error:', err);
    throw err; 
  }
};

export {
  sequelize,
  User,
  Expert,
  Booking,
  Review,
  Payment,
  CommunityPost,
  Answer,
  Roadmap,
  Notification,
  Conversation,
  Message,
  SessionHistory,
  ExpertService,
  PayoutMethod,
  Withdrawal,
  MentorNote,
  LearningResource,
  ExpertCertificate,
  syncDB
};
