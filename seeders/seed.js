import bcrypt from 'bcryptjs';
import { fileURLToPath } from 'url';
import {
  sequelize,
  syncDB,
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
  ExpertService
} from '../models/index.js';

export async function seedDefaultServicesForExperts(targetExperts) {
  const defaultTemplates = [
    {
      title: '1-on-1 Mentorship & Career Guidance',
      description: 'Personalized career roadmap, skill gap analysis, and tailored guidance to achieve your professional milestones.',
      durationMinutes: 45,
      price: 999.00,
      category: 'Mentorship',
      isActive: true,
      deliverables: ['Custom Career Roadmap', 'Session Recording & Summary', 'Follow-up Action Items']
    },
    {
      title: 'Code & Architecture Review',
      description: 'In-depth review of your code repository, architecture design patterns, scalability, and code quality.',
      durationMinutes: 60,
      price: 1499.00,
      category: 'Technical',
      isActive: true,
      deliverables: ['Line-by-line PR Review', 'Architecture Assessment Report', 'Security & Performance Checklist']
    },
    {
      title: 'Technical Mock Interview',
      description: 'Rigorous domain-specific mock interview with live coding, system design questions, and instant actionable feedback.',
      durationMinutes: 45,
      price: 1199.00,
      category: 'Interview',
      isActive: true,
      deliverables: ['Structured Evaluation Scorecard', 'Strengths & Weaknesses Analysis', 'Curated Preparation Plan']
    },
    {
      title: 'Resume & Portfolio Critique',
      description: 'Comprehensive review and ATS optimization of your resume and technical portfolio to stand out to hiring managers.',
      durationMinutes: 30,
      price: 599.00,
      category: 'Career',
      isActive: true,
      deliverables: ['Annotated Resume PDF', 'Portfolio Optimization Notes', 'ATS Keyword Strategy Guide']
    }
  ];

  let createdCount = 0;
  for (const expert of targetExperts) {
    const existingCount = await ExpertService.count({ where: { expertId: expert.id } });
    if (existingCount === 0) {
      for (const tpl of defaultTemplates) {
        await ExpertService.create({
          expertId: expert.id,
          ...tpl
        });
        createdCount++;
      }
    }
  }
  return createdCount;
}

async function seedDatabase() {
  console.log('🌱 Starting database seeding for ExpertMentor...');

  try {
    // 1. Ensure database connection and tables exist
    await syncDB();

    // 2. Temporarily disable foreign key checks for clean wiping
    console.log('🧹 Cleaning existing tables...');
    await sequelize.query('SET FOREIGN_KEY_CHECKS = 0;');
    await Review.destroy({ where: {}, force: true });
    await Payment.destroy({ where: {}, force: true });
    await SessionHistory.destroy({ where: {}, force: true });
    await Notification.destroy({ where: {}, force: true });
    await Message.destroy({ where: {}, force: true });
    await Conversation.destroy({ where: {}, force: true });
    await Answer.destroy({ where: {}, force: true });
    await CommunityPost.destroy({ where: {}, force: true });
    await Roadmap.destroy({ where: {}, force: true });
    await Booking.destroy({ where: {}, force: true });
    await ExpertService.destroy({ where: {}, force: true });
    await Expert.destroy({ where: {}, force: true });
    await User.destroy({ where: {}, force: true });
    await sequelize.query('SET FOREIGN_KEY_CHECKS = 1;');
    console.log('✅ Tables cleaned successfully.');

    // 3. Password hashes
    const defaultPasswordHash = await bcrypt.hash('Password@123', 10);
    const jayPasswordHash = await bcrypt.hash('jay@1234', 10); // Matches credentials from app screen
    const adminPasswordHash = await bcrypt.hash('Admin@1234', 10);

    // 4. Create Users (Learners, Experts, Admin)
    console.log('👤 Creating users...');
    
    // Learners (3)
    const learner1 = await User.create({
      name: 'Jay Santoki',
      email: 'jaysantoki786@gmail.com',
      phone: '9876543210',
      password: jayPasswordHash,
      role: 'learner',
      isEmailVerified: true,
      profileImage: 'https://images.unsplash.com/photo-1535713875002-d1d0cf377fde?auto=format&fit=crop&w=400&q=80'
    });

    const learner2 = await User.create({
      name: 'Aarav Sharma',
      email: 'aarav.sharma@example.com',
      phone: '9876543211',
      password: defaultPasswordHash,
      role: 'learner',
      isEmailVerified: true,
      profileImage: 'https://images.unsplash.com/photo-1570295999919-56ceb5ecca61?auto=format&fit=crop&w=400&q=80'
    });

    const learner3 = await User.create({
      name: 'Priya Patel',
      email: 'priya.patel@example.com',
      phone: '9876543212',
      password: defaultPasswordHash,
      role: 'learner',
      isEmailVerified: true,
      profileImage: 'https://images.unsplash.com/photo-1494790108377-be9c29b29330?auto=format&fit=crop&w=400&q=80'
    });

    // Experts (5)
    const expertUser1 = await User.create({
      name: 'Dr. Rajesh Mehta',
      email: 'rajesh.mehta@example.com',
      phone: '9876543220',
      password: defaultPasswordHash,
      role: 'expert',
      isEmailVerified: true,
      profileImage: 'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?auto=format&fit=crop&w=400&q=80'
    });

    const expertUser2 = await User.create({
      name: 'Ananya Verma',
      email: 'ananya.verma@example.com',
      phone: '9876543221',
      password: defaultPasswordHash,
      role: 'expert',
      isEmailVerified: true,
      profileImage: 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?auto=format&fit=crop&w=400&q=80'
    });

    const expertUser3 = await User.create({
      name: 'Vikramaditya Roy',
      email: 'vikram.roy@example.com',
      phone: '9876543222',
      password: defaultPasswordHash,
      role: 'expert',
      isEmailVerified: true,
      profileImage: 'https://images.unsplash.com/photo-1500648767791-00dcc994a43e?auto=format&fit=crop&w=400&q=80'
    });

    const expertUser4 = await User.create({
      name: 'Sneha Kulkarni',
      email: 'sneha.kulkarni@example.com',
      phone: '9876543223',
      password: defaultPasswordHash,
      role: 'expert',
      isEmailVerified: true,
      profileImage: 'https://images.unsplash.com/photo-1580489944761-15a19d654956?auto=format&fit=crop&w=400&q=80'
    });

    const expertUser5 = await User.create({
      name: 'Arjun Nair',
      email: 'arjun.nair@example.com',
      phone: '9876543224',
      password: defaultPasswordHash,
      role: 'expert',
      isEmailVerified: true,
      profileImage: 'https://images.unsplash.com/photo-1519085360753-af0119f7cbe7?auto=format&fit=crop&w=400&q=80'
    });

    // Admin (1)
    await User.create({
      name: 'System Admin',
      email: 'admin@expertmentor.in',
      phone: '9876543200',
      password: adminPasswordHash,
      role: 'admin',
      isEmailVerified: true,
      profileImage: 'https://images.unsplash.com/photo-1472099645785-5658abf4ff4e?auto=format&fit=crop&w=400&q=80'
    });

    console.log('✅ Users created.');

    // 5. Create Expert Profiles (5 distinct domains)
    console.log('🎓 Creating expert profiles...');
    
    await Expert.create({
      userId: expertUser1.id,
      title: 'Senior Cloud Solutions Architect & DevOps Lead',
      category: 'Cloud & DevOps',
      experienceYears: 12,
      pricePerHour: 1500,
      isAvailable: true,
      skills: ['AWS', 'Kubernetes', 'Docker', 'Terraform', 'CI/CD Pipelines', 'GCP'],
      achievements: [
        'AWS Certified Solutions Architect - Professional',
        'Migrated 200+ enterprise workloads to Kubernetes',
        'Keynote speaker at DevOps India Summit'
      ],
      bio: 'Over 12 years of hands-on experience designing resilient cloud infrastructure on AWS and GCP. Mentoring engineers in Terraform, Helm, and GitOps workflows.',
      totalSessions: 45,
      avgRating: 4.9,
      totalReviews: 38,
      availability: {
        monday: ['10:00-12:00', '14:00-18:00'],
        wednesday: ['10:00-12:00', '15:00-19:00'],
        friday: ['11:00-17:00']
      },
      verificationStatus: 'verified',
      isFeatured: true
    });

    await Expert.create({
      userId: expertUser2.id,
      title: 'Staff Mobile Engineer (Flutter & iOS)',
      category: 'Mobile Development',
      experienceYears: 8,
      pricePerHour: 1200,
      isAvailable: true,
      skills: ['Flutter', 'Dart', 'Swift', 'Riverpod', 'Bloc', 'Clean Architecture'],
      achievements: [
        'Google Developer Expert in Flutter',
        'Published 15+ production apps with 10M+ downloads',
        'Core maintainer of open-source mobile utility libraries'
      ],
      bio: 'Staff Mobile Engineer specializing in scalable Flutter architectures, state management patterns, memory profiling, and cross-platform native plugins.',
      totalSessions: 60,
      avgRating: 4.8,
      totalReviews: 52,
      availability: {
        tuesday: ['11:00-14:00', '16:00-20:00'],
        thursday: ['11:00-14:00', '16:00-20:00'],
        saturday: ['10:00-16:00']
      },
      verificationStatus: 'verified',
      isFeatured: true
    });

    await Expert.create({
      userId: expertUser3.id,
      title: 'Principal AI/ML Research Scientist',
      category: 'Artificial Intelligence',
      experienceYears: 10,
      pricePerHour: 2000,
      isAvailable: true,
      skills: ['Python', 'PyTorch', 'LLMs', 'RAG Pipelines', 'Vector Databases', 'Fine-Tuning'],
      achievements: [
        'Ph.D. in Computer Science (Generative AI)',
        'Published 12 papers in NeurIPS, ICML, and CVPR',
        'Built enterprise hybrid search RAG deployed for Fortune 500'
      ],
      bio: 'AI researcher and practitioner focused on Large Language Models, embeddings, prompt engineering, and production RAG systems with LangChain and LlamaIndex.',
      totalSessions: 35,
      avgRating: 5.0,
      totalReviews: 29,
      availability: {
        monday: ['15:00-19:00'],
        tuesday: ['15:00-19:00'],
        wednesday: ['15:00-19:00'],
        friday: ['14:00-18:00']
      },
      verificationStatus: 'verified',
      isFeatured: true
    });

    await Expert.create({
      userId: expertUser4.id,
      title: 'Lead Full Stack Engineer & System Design Mentor',
      category: 'Full Stack & Architecture',
      experienceYears: 9,
      pricePerHour: 1400,
      isAvailable: true,
      skills: ['Node.js', 'React', 'TypeScript', 'System Design', 'PostgreSQL', 'Redis', 'Microservices'],
      achievements: [
        'Scaled fintech high-throughput transaction platform to 50k req/s',
        'Mentored 100+ engineers into FAANG and Tier-1 product companies',
        'Ex-Senior SDE at Uber and Razorpay'
      ],
      bio: 'Lead Engineer passionate about high-throughput distributed architectures, database indexing strategies, low-latency caching, and full-stack web platforms.',
      totalSessions: 50,
      avgRating: 4.9,
      totalReviews: 44,
      availability: {
        wednesday: ['18:00-21:00'],
        saturday: ['10:00-18:00'],
        sunday: ['10:00-16:00']
      },
      verificationStatus: 'verified',
      isFeatured: false
    });

    await Expert.create({
      userId: expertUser5.id,
      title: 'Cybersecurity Consultant & Ethical Hacker (OSCP)',
      category: 'Cybersecurity',
      experienceYears: 7,
      pricePerHour: 1600,
      isAvailable: true,
      skills: ['Penetration Testing', 'OWASP Top 10', 'DevSecOps', 'API Security', 'Cryptography', 'Audit'],
      achievements: [
        'Offensive Security Certified Professional (OSCP)',
        'Top 100 researcher on HackerOne & Bugcrowd',
        'Secured infrastructure for 40+ fintech startups'
      ],
      bio: 'Cybersecurity consultant specializing in web/mobile penetration testing, API vulnerability remediation, secure code auditing, and DevSecOps compliance.',
      totalSessions: 28,
      avgRating: 4.7,
      totalReviews: 22,
      availability: {
        monday: ['12:00-16:00'],
        thursday: ['12:00-16:00'],
        friday: ['14:00-19:00']
      },
      verificationStatus: 'verified',
      isFeatured: false
    });

    console.log('✅ Expert profiles created.');

    // 5b. Create Default Services for Experts
    console.log('💼 Seeding default expert services...');
    await seedDefaultServicesForExperts([expertUser1, expertUser2, expertUser3, expertUser4, expertUser5]);
    console.log('✅ Default expert services seeded.');

    // Helper dates
    const today = new Date();
    const formatDate = (offsetDays) => {
      const d = new Date(today);
      d.setDate(d.getDate() + offsetDays);
      return d.toISOString().split('T')[0];
    };

    // 6. Create Bookings (3 Past + 3 Upcoming)
    console.log('📅 Creating bookings...');

    // Past 1: Jay Santoki with Dr. Rajesh Mehta
    const pastBooking1 = await Booking.create({
      learnerId: learner1.id,
      expertId: expertUser1.id,
      sessionType: 'video',
      date: formatDate(-5),
      timeSlot: '10:00:00',
      durationMinutes: 60,
      topic: 'Architecting AWS EKS with Terraform & GitOps',
      bookingStatus: 'COMPLETED',
      paymentStatus: 'PAID',
      paymentId: 'pay_past_001',
      amount: 1500,
      razorpayOrderId: 'order_past_001'
    });

    // Past 2: Aarav Sharma with Ananya Verma
    const pastBooking2 = await Booking.create({
      learnerId: learner2.id,
      expertId: expertUser2.id,
      sessionType: 'video',
      date: formatDate(-8),
      timeSlot: '14:00:00',
      durationMinutes: 60,
      topic: 'Flutter Clean Architecture and Riverpod State Management',
      bookingStatus: 'COMPLETED',
      paymentStatus: 'PAID',
      paymentId: 'pay_past_002',
      amount: 1200,
      razorpayOrderId: 'order_past_002'
    });

    // Past 3: Priya Patel with Vikramaditya Roy
    const pastBooking3 = await Booking.create({
      learnerId: learner3.id,
      expertId: expertUser3.id,
      sessionType: 'chat',
      date: formatDate(-12),
      timeSlot: '16:00:00',
      durationMinutes: 45,
      topic: 'Optimizing RAG Pipeline Chunking and Embedding Retrieval',
      bookingStatus: 'COMPLETED',
      paymentStatus: 'PAID',
      paymentId: 'pay_past_003',
      amount: 1500,
      razorpayOrderId: 'order_past_003'
    });

    // Upcoming 1: Jay Santoki with Ananya Verma (2 days ahead)
    const upcomingBooking1 = await Booking.create({
      learnerId: learner1.id,
      expertId: expertUser2.id,
      sessionType: 'video',
      date: formatDate(2),
      timeSlot: '11:00:00',
      durationMinutes: 60,
      topic: 'Production CI/CD pipelines for Flutter apps via Fastlane & GitHub Actions',
      bookingStatus: 'CONFIRMED',
      paymentStatus: 'PAID',
      paymentId: 'pay_up_001',
      amount: 1200,
      razorpayOrderId: 'order_up_001'
    });

    // Upcoming 2: Aarav Sharma with Sneha Kulkarni (4 days ahead)
    const upcomingBooking2 = await Booking.create({
      learnerId: learner2.id,
      expertId: expertUser4.id,
      sessionType: 'video',
      date: formatDate(4),
      timeSlot: '18:00:00',
      durationMinutes: 60,
      topic: 'High-level System Design: Designing Distributed Cache with Redis',
      bookingStatus: 'CONFIRMED',
      paymentStatus: 'PAID',
      paymentId: 'pay_up_002',
      amount: 1400,
      razorpayOrderId: 'order_up_002'
    });

    // Upcoming 3: Priya Patel with Arjun Nair (6 days ahead)
    const upcomingBooking3 = await Booking.create({
      learnerId: learner3.id,
      expertId: expertUser5.id,
      sessionType: 'audio',
      date: formatDate(6),
      timeSlot: '15:00:00',
      durationMinutes: 45,
      topic: 'Securing REST & GraphQL APIs against OWASP Top 10 vulnerabilities',
      bookingStatus: 'CONFIRMED',
      paymentStatus: 'PAID',
      paymentId: 'pay_up_003',
      amount: 1200,
      razorpayOrderId: 'order_up_003'
    });

    console.log('✅ Bookings created.');

    // 7. Create Payments for bookings
    console.log('💳 Creating payments...');
    const bookingsForPayment = [
      { booking: pastBooking1, orderId: 'order_past_001', payId: 'pay_past_001', amount: 1500, userId: learner1.id },
      { booking: pastBooking2, orderId: 'order_past_002', payId: 'pay_past_002', amount: 1200, userId: learner2.id },
      { booking: pastBooking3, orderId: 'order_past_003', payId: 'pay_past_003', amount: 1500, userId: learner3.id },
      { booking: upcomingBooking1, orderId: 'order_up_001', payId: 'pay_up_001', amount: 1200, userId: learner1.id },
      { booking: upcomingBooking2, orderId: 'order_up_002', payId: 'pay_up_002', amount: 1400, userId: learner2.id },
      { booking: upcomingBooking3, orderId: 'order_up_003', payId: 'pay_up_003', amount: 1200, userId: learner3.id },
    ];

    for (const item of bookingsForPayment) {
      await Payment.create({
        bookingId: item.booking.id,
        userId: item.userId,
        razorpayOrderId: item.orderId,
        razorpayPaymentId: item.payId,
        amount: item.amount,
        status: 'success'
      });
    }
    console.log('✅ Payments created.');

    // 8. Create Session History for past sessions
    console.log('📜 Creating session history records...');
    await SessionHistory.create({
      learnerId: learner1.id,
      bookingId: pastBooking1.id,
      expertId: expertUser1.id,
      expertName: expertUser1.name,
      expertRole: 'Senior Cloud Solutions Architect',
      topic: 'Architecting AWS EKS with Terraform & GitOps',
      date: formatDate(-5),
      time: '10:00 AM',
      duration: '60 mins',
      type: 'video',
      status: 'completed',
      price: 1500,
      rating: 5.0,
      review: 'Dr. Rajesh provided exceptional guidance on production Kubernetes clusters and Terraform infrastructure modules.',
      hasRecording: true,
      tags: ['AWS', 'Kubernetes', 'DevOps']
    });

    await SessionHistory.create({
      learnerId: learner2.id,
      bookingId: pastBooking2.id,
      expertId: expertUser2.id,
      expertName: expertUser2.name,
      expertRole: 'Staff Mobile Engineer (Flutter & iOS)',
      topic: 'Flutter Clean Architecture and Riverpod State Management',
      date: formatDate(-8),
      time: '02:00 PM',
      duration: '60 mins',
      type: 'video',
      status: 'completed',
      price: 1200,
      rating: 5.0,
      review: 'Ananya cleared all confusion regarding riverpod family providers, state notifier, and clean layered separation.',
      hasRecording: true,
      tags: ['Flutter', 'Riverpod', 'Clean Architecture']
    });

    await SessionHistory.create({
      learnerId: learner3.id,
      bookingId: pastBooking3.id,
      expertId: expertUser3.id,
      expertName: expertUser3.name,
      expertRole: 'Principal AI/ML Research Scientist',
      topic: 'Optimizing RAG Pipeline Chunking and Embedding Retrieval',
      date: formatDate(-12),
      time: '04:00 PM',
      duration: '45 mins',
      type: 'chat',
      status: 'completed',
      price: 1500,
      rating: 5.0,
      review: 'Clear, mathematically rigorous breakdown of vector embeddings, cosine distance, and hybrid re-ranking.',
      hasRecording: false,
      tags: ['AI', 'RAG', 'Vector Embeddings']
    });
    console.log('✅ Session histories created.');

    // 9. Create Reviews for past bookings
    console.log('⭐ Creating reviews...');
    await Review.create({
      bookingId: pastBooking1.id,
      learnerId: learner1.id,
      expertId: expertUser1.id,
      rating: 5,
      comment: 'Dr. Rajesh is extraordinary! He broke down Kubernetes ingress controllers and Terraform state management with real production examples. Highly recommended!',
      likes: 4,
      likedBy: [learner2.id, learner3.id]
    });

    await Review.create({
      bookingId: pastBooking2.id,
      learnerId: learner2.id,
      expertId: expertUser2.id,
      rating: 5,
      comment: 'Ananya is one of the best Flutter architects I have ever consulted. She solved our app performance drops in 30 minutes. Amazing session!',
      likes: 6,
      likedBy: [learner1.id, learner3.id]
    });

    await Review.create({
      bookingId: pastBooking3.id,
      learnerId: learner3.id,
      expertId: expertUser3.id,
      rating: 5,
      comment: 'Deep scientific insights into RAG chunking and vector distance metrics. Vikramaditya explained everything clearly with practical benchmark code.',
      likes: 3,
      likedBy: [learner1.id]
    });
    console.log('✅ Reviews created.');

    // 10. Create Community Posts
    console.log('💬 Creating community questions...');
    const post1 = await CommunityPost.create({
      authorId: learner1.id,
      question: 'What is the recommended strategy for managing state in large-scale Flutter applications in 2026? Should I choose Riverpod or Bloc?',
      tag: 'Flutter',
      likes: 12,
      answersCount: 2,
      likedBy: [learner2.id, expertUser2.id]
    });

    const post2 = await CommunityPost.create({
      authorId: learner2.id,
      question: 'How do you effectively prevent NoSQL / SQL injection and prototype pollution in Express.js microservices?',
      tag: 'Backend',
      likes: 9,
      answersCount: 1,
      likedBy: [learner1.id, expertUser4.id]
    });

    const post3 = await CommunityPost.create({
      authorId: learner3.id,
      question: 'What are the key trade-offs between fine-tuning a foundational LLM vs implementing a Hybrid Search RAG architecture?',
      tag: 'AI & ML',
      likes: 15,
      answersCount: 1,
      likedBy: [learner1.id, learner2.id, expertUser3.id]
    });
    console.log('✅ Community posts created.');

    // 11. Create Answers to Community Posts
    console.log('✍️ Creating answers...');
    await Answer.create({
      postId: post1.id,
      authorId: expertUser2.id,
      answer: 'Both Bloc and Riverpod are excellent, but they shine in slightly different contexts. Bloc is strict, event-driven, and enforces structured unidirectional data flow, which enterprise teams love for auditability. Riverpod is more declarative, compile-safe, eliminates BuildContext lookups, and reduces boilerplate with auto-dispose and family modifiers. For most modern apps, Riverpod 2.x offers faster velocity without sacrificing testability.',
      likes: 8,
      likedBy: [learner1.id, learner2.id]
    });

    await Answer.create({
      postId: post1.id,
      authorId: expertUser4.id,
      answer: 'I evaluate based on team experience. If engineers are coming from Redux or RxJava, Bloc feels natural. If your application heavily consumes asynchronous backend streams and you want seamless AsyncValue handling (loading/data/error states), Riverpod is practically unmatched.',
      likes: 4,
      likedBy: [learner1.id]
    });

    await Answer.create({
      postId: post2.id,
      authorId: expertUser5.id,
      answer: 'Three essential defenses: 1. Always use parameterized queries (via ORMs like Sequelize or prepared statements) rather than string concatenation. 2. Strictly sanitize request payload keys to reject prototype pollution attempts (__proto__, constructor, prototype). 3. Apply schema validation (Zod/Joi) with strict whitelisting to strip unknown query parameters.',
      likes: 6,
      likedBy: [learner2.id, learner3.id]
    });

    await Answer.create({
      postId: post3.id,
      authorId: expertUser3.id,
      answer: 'RAG injects dynamic, verifiable external knowledge at inference time, drastically reducing hallucinations and keeping information up to date without costly model training cycles. Fine-tuning modifies model behavior, style, and domain grammar. For 90% of business knowledge retrieval, Hybrid Search (Dense vector embeddings + BM25 keyword search) RAG with a re-ranking model delivers far higher accuracy at a fraction of the cost.',
      likes: 11,
      likedBy: [learner1.id, learner3.id]
    });
    console.log('✅ Answers created.');

    // 12. Create Live Chat Conversations & Messages
    console.log('💬 Creating sample conversations and messages...');
    const conv1 = await Conversation.create({
      participant1Id: learner1.id,
      participant2Id: expertUser2.id,
      lastMessage: 'Looking forward to our upcoming CI/CD session on Thursday!',
      lastMessageAt: new Date()
    });

    await Message.create({
      conversationId: conv1.id,
      senderId: learner1.id,
      text: 'Hi Ananya! I wanted to check what prerequisites I should install before our Flutter Fastlane session.',
      isRead: true
    });

    await Message.create({
      conversationId: conv1.id,
      senderId: expertUser2.id,
      text: 'Hi Jay! Please make sure you have Ruby and Bundler installed, along with your Google Play Console service account JSON.',
      isRead: true
    });

    await Message.create({
      conversationId: conv1.id,
      senderId: learner1.id,
      text: 'Looking forward to our upcoming CI/CD session on Thursday!',
      isRead: false
    });
    console.log('✅ Conversations created.');

    // 13. Create Notifications
    console.log('🔔 Creating notifications...');
    await Notification.create({
      userId: learner1.id,
      type: 'booking_confirmed',
      title: 'Booking Confirmed!',
      body: 'Your session "Production CI/CD pipelines for Flutter apps" with Ananya Verma has been confirmed.',
      bookingId: upcomingBooking1.id,
      isRead: false
    });

    await Notification.create({
      userId: learner1.id,
      type: 'session_reminder',
      title: 'Upcoming Session in 2 Days',
      body: 'Reminder: You have an upcoming session on Thursday at 11:00 AM.',
      bookingId: upcomingBooking1.id,
      isRead: false
    });

    await Notification.create({
      userId: expertUser1.id,
      type: 'review_received',
      title: 'New 5-Star Review Received!',
      body: 'Jay Santoki left a 5-star review for your recent Cloud Architecture session.',
      bookingId: pastBooking1.id,
      isRead: true
    });
    console.log('✅ Notifications created.');

    // 14. Create Sample Career Roadmap for Learner 1
    console.log('🗺️ Creating sample roadmap...');
    await Roadmap.create({
      userId: learner1.id,
      goal: 'Master Cloud & Mobile Engineering',
      title: 'Full Stack Flutter & DevOps Architect Roadmap',
      description: 'Comprehensive 12-week roadmap covering scalable Flutter architecture, Node.js backend hardening, and AWS DevOps deployment.',
      totalWeeks: 12,
      currentLevel: 'intermediate',
      timeAvailableWeekly: 10,
      progressPercent: 35,
      phases: [
        {
          phaseNumber: 1,
          title: 'Advanced Flutter State & Architecture',
          durationWeeks: 4,
          topics: ['Riverpod 2.x', 'Clean Architecture', 'Offline Sync with SQLite', 'Secure Storage'],
          isCompleted: true
        },
        {
          phaseNumber: 2,
          title: 'Backend Security & Microservices',
          durationWeeks: 4,
          topics: ['JWT Authentication & Rotation', 'Rate Limiting', 'SQL/NoSQL Protection', 'Dockerization'],
          isCompleted: false
        },
        {
          phaseNumber: 3,
          title: 'Cloud Deployment & CI/CD',
          durationWeeks: 4,
          topics: ['AWS EKS & Terraform', 'Fastlane Automation', 'GitHub Actions', 'Monitoring with Prometheus'],
          isCompleted: false
        }
      ]
    });
    console.log('✅ Roadmap created.');

    console.log('\n======================================================');
    console.log('🎉 SEEDING COMPLETED SUCCESSFULLY!');
    console.log('======================================================');
    console.log('Test Accounts Available:');
    console.log('1. Learner 1:  jaysantoki786@gmail.com  | Password: jay@1234');
    console.log('2. Learner 2:  aarav.sharma@example.com  | Password: Password@123');
    console.log('3. Learner 3:  priya.patel@example.com   | Password: Password@123');
    console.log('4. Expert 1:   rajesh.mehta@example.com  | Password: Password@123  (Cloud & DevOps)');
    console.log('5. Expert 2:   ananya.verma@example.com  | Password: Password@123  (Mobile Dev / Flutter)');
    console.log('6. Expert 3:   vikram.roy@example.com    | Password: Password@123  (Artificial Intelligence)');
    console.log('7. Expert 4:   sneha.kulkarni@example.com| Password: Password@123  (Full Stack Architecture)');
    console.log('8. Expert 5:   arjun.nair@example.com    | Password: Password@123  (Cybersecurity)');
    console.log('9. Admin:      admin@expertmentor.in     | Password: Admin@1234');
    console.log('======================================================\n');

    process.exit(0);
  } catch (error) {
    console.error('❌ Error during database seeding:', error);
    process.exit(1);
  }
}

const isDirectExecution = process.argv[1] && (
  process.argv[1].endsWith('seed.js') ||
  process.argv[1] === fileURLToPath(import.meta.url)
);

if (isDirectExecution) {
  seedDatabase();
}

export { seedDatabase };
