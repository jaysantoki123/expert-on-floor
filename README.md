# Expert on Floor

> **Digital marketplace connecting industrial businesses and learners with specialized shop-floor experts.**  
> Full-stack platform powered by **Node.js + Express 5 + MySQL (Sequelize) + Socket.IO** on the backend and **Flutter** on mobile/web.

[![Node.js](https://img.shields.io/badge/Node.js-20%2B-339933?logo=node.js&logoColor=white)](https://nodejs.org/)
[![Express](https://img.shields.io/badge/Express-5.x-000000?logo=express&logoColor=white)](https://expressjs.com/)
[![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white)](https://flutter.dev/)
[![MySQL](https://img.shields.io/badge/MySQL-8.x-4479A1?logo=mysql&logoColor=white)](https://www.mysql.com/)
[![Socket.IO](https://img.shields.io/badge/Socket.IO-4.x-010101?logo=socket.io&logoColor=white)](https://socket.io/)
[![WebRTC](https://img.shields.io/badge/WebRTC-Real--Time%20Calls-333333?logo=webrtc&logoColor=white)](https://webrtc.org/)
[![License: ISC](https://img.shields.io/badge/License-ISC-blue.svg)](expert-on-floor-main/package.json)

---

## Table of Contents

- [Overview](#overview)
- [Key Features](#key-features)
- [Architecture & Tech Stack](#architecture--tech-stack)
- [Project Structure](#project-structure)
- [Getting Started](#getting-started)
- [Environment Variables](#environment-variables)
- [API Overview](#api-overview)
- [Running Tests](#running-tests)
- [Contributors](#contributors)

---

## Overview

**Expert on Floor** is a two-sided mentorship and consulting marketplace built for industrial domains and technical learners:

- **Clients / Learners** can discover verified specialists, generate AI-assisted learning roadmaps, book 1:1 sessions, pay securely via Razorpay, chat in real time, join WebRTC audio/video calls, access shared learning resources, and engage in community Q&A.
- **Experts / Mentors** can manage service packages, skills, and weekly availability schedules, track learner progress and session notes, complete 3-tab KYC & certificate verification, view booking analytics, and withdraw earnings via RazorpayX.
- **Admins** can oversee platform users, verification requests, and content.

---

## Key Features

### Authentication & Profiles
- Email/password registration with OTP verification, password reset, and Google Sign-In
- JWT access & refresh token rotation with secure storage on Flutter
- Role-based access control (`admin`, `expert`, `client` / `learner`)
- Cloudinary avatar & media uploads

### Expert Workspace
- **Dynamic Dashboard & Analytics**: Revenue, session metrics, and booking insights
- **Service Packages & Skills**: Create/manage consulting packages and expertise tags
- **Availability Scheduling**: Day-by-day time-slot configuration and toggleable availability
- **Earnings & Payouts**: RazorpayX payout methods (bank/UPI) and withdrawal workflows
- **Verification & KYC**: 3-tab verification flow (profile, certificates, identity proof)
- **Learners & Session Notes**: Track learner roadmap progress and write mentor notes
- **Shared Learning Resources**: Upload and share guides/files per session

### Learner & Real-Time Experience
- **Booking Lifecycle & Payments**: Browse experts, schedule slots, and pay via Razorpay
- **Socket.IO Real-Time Chat**: Booking-gated conversations with persistent message history
- **WebRTC Video & Voice Calls**: Signaling over Socket.IO with STUN/TURN support
- **Gemini AI Roadmaps**: AI-generated personalized learning roadmaps with phase tracking and fallback support
- **Community Q&A & Reviews**: Public questions, expert answers, and verified session reviews
- **Push Notifications**: Firebase Cloud Messaging (FCM) + local notifications

---

## Architecture & Tech Stack

| Layer | Technology |
| :--- | :--- |
| **Mobile / Web Client** | Flutter (Dart SDK `^3.10.7`), `provider`, `http`, `socket_io_client`, `flutter_webrtc`, `razorpay_flutter`, `firebase_messaging`, `flutter_secure_storage` |
| **Backend API** | Node.js (ESM), Express `5.x`, Helmet, CORS, Express Rate Limit, Swagger (`swagger-jsdoc` + `swagger-ui-express`) |
| **Database & ORM** | MySQL `8.x` via Sequelize `6.x` (+ Mongoose dependency support) |
| **Real-Time & Calls** | Socket.IO `4.x`, WebRTC signaling (`STUN` / `TURN`) |
| **Payments & Payouts** | Razorpay & RazorpayX |
| **AI & Media** | Google Generative AI (`@google/generative-ai`), Cloudinary, Multer |
| **Notifications & Auth** | Firebase Admin SDK, Google Auth Library, Nodemailer, JWT, bcryptjs |

---

## Project Structure

```text
expert-on-floor/
├── README.md
└── expert-on-floor-main/
    ├── config/                 # Database (Sequelize) and Firebase Admin configuration
    ├── controllers/            # Route handlers (auth, booking, call, chat, earnings, etc.)
    ├── middleware/             # JWT auth, role guards, upload & validation middleware
    ├── models/                 # Sequelize models (User, Expert, Booking, Payment, etc.)
    ├── routes/                 # Express v1 API route modules
    ├── seeders/                # Database seed scripts
    ├── services/               # Cron scheduler and background services
    ├── test/                   # Backend API & WebRTC/Socket verification suites
    ├── frontend/               # Flutter application (Android, iOS, Web)
    │   ├── lib/
    │   │   ├── core/           # Exceptions, theme, network helpers
    │   │   ├── models/         # Dart data models
    │   │   ├── providers/      # Provider state management
    │   │   ├── repositories/   # API repository layer
    │   │   ├── screens/        # Auth, learner, expert, chat, and call screens
    │   │   ├── services/       # Auth, booking, chat, FCM, roadmap services
    │   │   ├── utils/          # API constants and validators
    │   │   └── widgets/        # Reusable UI components
    │   ├── test/               # Flutter widget and unit tests
    │   └── pubspec.yaml
    ├── expert-on-floor.sql     # SQL schema dump
    ├── package.json
    └── server.js               # Express + Socket.IO entry point
```

---

## Getting Started

### Prerequisites
- **Node.js** `>= 20.x` and **npm**
- **MySQL** `8.x`
- **Flutter SDK** `>= 3.x` (Dart `^3.10.7`)

### 1. Backend Setup

```bash
cd expert-on-floor-main
npm install
```

Create a `.env` file in `expert-on-floor-main/` (see [Environment Variables](#environment-variables)), then import the schema or sync models and optionally seed data:

```bash
npm run seed
npm run dev
```

The API server starts with Express + Socket.IO and exposes Swagger documentation at `/api-docs` (when enabled in `server.js`).

### 2. Flutter Frontend Setup

```bash
cd expert-on-floor-main/frontend
flutter pub get
flutter run
```

---

## Environment Variables

Configure these variables in `expert-on-floor-main/.env` (never commit `.env` to version control):

| Variable | Description |
| :--- | :--- |
| `PORT` | Server port (default `5000`) |
| `NODE_ENV` | `development` or `production` |
| `CORS_ORIGINS` | Comma-separated allowed origins |
| `DB_HOST`, `DB_PORT`, `DB_NAME`, `DB_USER`, `DB_PASSWORD` | MySQL connection settings |
| `JWT_SECRET`, `REFRESH_TOKEN_SECRET` | Secrets for signing JWT access & refresh tokens |
| `GOOGLE_CLIENT_ID` | Google OAuth client ID |
| `GEMINI_API_KEY` | Google Gemini API key for AI roadmap generation |
| `RAZORPAY_KEY`, `RAZORPAY_SECRET`, `RAZORPAYX_ACCOUNT_NUMBER` | Razorpay payments and RazorpayX payout credentials |
| `CLOUDINARY_CLOUD_NAME`, `CLOUDINARY_API_KEY`, `CLOUDINARY_API_SECRET` | Cloudinary media upload credentials |
| `MAIL_HOST`, `MAIL_PORT`, `MAIL_USER`, `MAIL_PASS` | SMTP credentials for OTP and transactional emails |
| `STUN_URL`, `TURN_URL`, `TURN_USERNAME`, `TURN_CREDENTIAL` | WebRTC ICE server configuration |

---

## API Overview

All primary REST endpoints are mounted under `/v1`:

- `/v1/auth` — Registration, login, OTP verification, token refresh, Google Sign-In
- `/v1/experts` — Expert profiles, skills, service packages, availability, dashboard analytics, earnings, payouts, learners, verification
- `/v1/clients` — Client/learner profiles and preferences
- `/v1/bookings` — Session booking lifecycle and status updates
- `/v1/payments` — Razorpay order creation, verification, and payment history
- `/v1/chat` — Conversations and message history (backed by Socket.IO)
- `/v1/calls` — WebRTC call signaling and logs
- `/v1/ai` — Gemini AI learning roadmap generation and phase tracking
- `/v1/community` — Community Q&A posts and expert answers
- `/v1/notifications` — Push and in-app notifications
- `/v1/admin` — Administrative management endpoints

---

## Running Tests

### Backend Verification Scripts
```bash
cd expert-on-floor-main
node test/services_api_verification.test.js
node test/availability_api_verification.test.js
node test/analytics_api_verification.test.js
node test/earnings_withdraw_verification.test.js
```

### Flutter Tests
```bash
cd expert-on-floor-main/frontend
flutter test
```

---

## Contributors

- **[jaimiltrived](https://github.com/jaimiltrived)** — Architecture, core backend & database, expert services, availability, bookings, payments, analytics, and community features
- **[jaysantoki123](https://github.com/jaysantoki123)** — Authentication, Cloudinary media, Socket.IO chat, WebRTC calls, Gemini AI roadmaps, and Android/Flutter UI
- **[anasshaikhh2006-lgtm](https://github.com/anasshaikhh2006-lgtm)** — Earnings & RazorpayX payouts, learner progress & session notes, shared resources, 3-tab KYC verification, and integration test suites
