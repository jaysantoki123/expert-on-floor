<div align="center">

<img src=".github/assets/banner.svg" alt="Expert on Floor Banner" width="100%" />

<br />

**Digital marketplace connecting industrial businesses and learners with specialized shop-floor experts.**

Full-stack mentorship & consulting platform powered by **Node.js + Express 5 + MySQL (Sequelize) + Socket.IO + WebRTC** on the backend and **Flutter** on mobile & web.

<p>
  <a href="https://github.com/jaysantoki123/expert-on-floor/actions/workflows/ci.yml"><img src="https://img.shields.io/github/actions/workflow/status/jaysantoki123/expert-on-floor/ci.yml?branch=main&style=for-the-badge&logo=githubactions&logoColor=white&label=CI" alt="CI Status" /></a>
  <a href="https://nodejs.org/"><img src="https://img.shields.io/badge/Node.js-20%2B-339933?style=for-the-badge&logo=node.js&logoColor=white" alt="Node.js" /></a>
  <a href="https://expressjs.com/"><img src="https://img.shields.io/badge/Express-5.x-000000?style=for-the-badge&logo=express&logoColor=white" alt="Express 5" /></a>
  <a href="https://flutter.dev/"><img src="https://img.shields.io/badge/Flutter-3.x-02569B?style=for-the-badge&logo=flutter&logoColor=white" alt="Flutter" /></a>
  <a href="https://www.mysql.com/"><img src="https://img.shields.io/badge/MySQL-8.x-4479A1?style=for-the-badge&logo=mysql&logoColor=white" alt="MySQL" /></a>
</p>
<p>
  <a href="https://socket.io/"><img src="https://img.shields.io/badge/Socket.IO-4.x-010101?style=for-the-badge&logo=socket.io&logoColor=white" alt="Socket.IO" /></a>
  <a href="https://webrtc.org/"><img src="https://img.shields.io/badge/WebRTC-Real--Time%20Calls-333333?style=for-the-badge&logo=webrtc&logoColor=white" alt="WebRTC" /></a>
  <a href="https://ai.google.dev/"><img src="https://img.shields.io/badge/Gemini%20AI-Roadmaps-4285F4?style=for-the-badge&logo=googlegemini&logoColor=white" alt="Gemini AI" /></a>
  <a href="https://razorpay.com/"><img src="https://img.shields.io/badge/Razorpay-Payments%20%26%20Payouts-0C2451?style=for-the-badge&logo=razorpay&logoColor=white" alt="Razorpay" /></a>
  <a href="CONTRIBUTING.md"><img src="https://img.shields.io/badge/PRs-Welcome-brightgreen?style=for-the-badge" alt="PRs Welcome" /></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-ISC-blue?style=for-the-badge" alt="License: ISC" /></a>
</p>

[Overview](#overview) • [Features](#key-features) • [Architecture](#architecture--tech-stack) • [Structure](#project-structure) • [Quick Start](#getting-started) • [API](#api-overview) • [Tests](#running-tests) • [Contributors](#contributors)

</div>

---

## Overview

**Expert on Floor** is a two-sided mentorship and consulting marketplace built for industrial domains and technical learners:

- **Clients & Learners** — Discover verified shop-floor specialists, generate AI-assisted learning roadmaps, book 1:1 sessions, pay securely via Razorpay, chat in real time, join WebRTC audio/video calls, access shared learning resources, and engage in community Q&A.
- **Experts & Mentors** — Manage service packages, skills, and weekly availability schedules, track learner progress and session notes, complete 3-tab KYC & certificate verification, monitor booking analytics, and withdraw earnings via RazorpayX.
- **Admins** — Oversee platform users, verification requests, payouts, and community content.

---

## Key Features

<table>
<tr>
<td width="50%" valign="top">

### Authentication & Security
- Email/password registration with OTP verification, password reset, and Google Sign-In
- JWT access & refresh token rotation with secure storage on Flutter
- Role-based access control (`admin`, `expert`, `client` / `learner`)
- Helmet, CORS, XSS sanitization, and rate-limiting middleware
- Cloudinary avatar & media uploads

### Expert Workspace
- **Dynamic Dashboard & Analytics**: Revenue, session metrics, and booking insights
- **Service Packages & Skills**: Create and manage consulting packages and expertise tags
- **Availability Scheduling**: Day-by-day time-slot configuration and toggleable availability
- **Earnings & Payouts**: RazorpayX payout methods (bank/UPI) and withdrawal workflows
- **Verification & KYC**: 3-tab verification flow (profile, certificates, identity proof)
- **Learners & Session Notes**: Track learner roadmap progress and write mentor notes
- **Shared Learning Resources**: Upload and share guides/files per session

</td>
<td width="50%" valign="top">

### Learner & Real-Time Experience
- **Booking Lifecycle & Payments**: Browse experts, schedule slots, and pay via Razorpay
- **Socket.IO Real-Time Chat**: Booking-gated conversations with persistent message history
- **WebRTC Video & Voice Calls**: Signaling over Socket.IO with STUN/TURN support
- **Gemini AI Roadmaps**: Personalized learning roadmaps with phase tracking and fallback support
- **Community Q&A & Reviews**: Public questions, expert answers, and verified session reviews
- **Push Notifications**: Firebase Cloud Messaging (FCM) + local notifications

### Automation & Docs
- **Cron Scheduler**: Automated booking reminders and session status transitions
- **Swagger / OpenAPI**: Interactive API documentation at `/api-docs`
- **Verification Suites**: End-to-end API, WebRTC, and Socket.IO verification scripts

</td>
</tr>
</table>

---

## Architecture & Tech Stack

```mermaid
flowchart LR
    Client["Flutter App\n(Android · iOS · Web)"] -->|REST / HTTPS| API["Express 5 API\n(JWT · RBAC · Swagger)"]
    Client <-->|WebSocket| Socket["Socket.IO\n(Chat · WebRTC Signaling)"]
    Client <-->|Peer-to-Peer| WebRTC["WebRTC\n(STUN / TURN)"]

    API --> MySQL[("MySQL 8.x\nSequelize ORM")]
    Socket --> MySQL
    API --> Gemini["Google Gemini AI\n(Learning Roadmaps)"]
    API --> Razorpay["Razorpay & RazorpayX\n(Payments & Payouts)"]
    API --> Cloudinary["Cloudinary\n(Media & Avatars)"]
    API --> FCM["Firebase Admin\n(Push Notifications)"]
```

| Layer | Technology |
| :--- | :--- |
| **Mobile / Web Client** | Flutter (Dart SDK `^3.10.7`), `provider`, `http`, `socket_io_client`, `flutter_webrtc`, `razorpay_flutter`, `firebase_messaging`, `flutter_secure_storage` |
| **Backend API** | Node.js (ESM), Express `5.x`, Helmet, CORS, Express Rate Limit, Swagger (`swagger-jsdoc` + `swagger-ui-express`) |
| **Database & ORM** | MySQL `8.x` via Sequelize `6.x` (+ Mongoose support) |
| **Real-Time & Calls** | Socket.IO `4.x`, WebRTC signaling (`STUN` / `TURN`) |
| **Payments & Payouts** | Razorpay & RazorpayX |
| **AI & Media** | Google Generative AI (`@google/generative-ai`), Cloudinary, Multer |
| **Notifications & Auth** | Firebase Admin SDK, Google Auth Library, Nodemailer, JWT, bcryptjs |

---

## Project Structure

```text
expert-on-floor/
├── config/                 # Database (Sequelize) and Firebase Admin configuration
├── controllers/            # Route handlers (auth, booking, call, chat, earnings, etc.)
├── middleware/             # JWT auth, role guards, upload & validation middleware
├── models/                 # Sequelize models (User, Expert, Booking, Payment, etc.)
├── routes/                 # Express v1 API route modules
├── seeders/                # Database seed scripts
├── services/               # Cron scheduler, Cloudinary, RazorpayX, communication gates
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
├── server.js               # Express + Socket.IO entry point
├── .env.example            # Environment variable template
└── LICENSE                 # ISC License
```

---

## Getting Started

### Prerequisites
- **Node.js** `>= 20.x` and **npm**
- **MySQL** `8.x`
- **Flutter SDK** `>= 3.x` (Dart `^3.10.7`)

### 1. Backend Setup

```bash
# Install dependencies
npm install

# Configure environment variables
cp .env.example .env

# Seed database (optional) and start dev server
npm run seed
npm run dev
```

The API server starts with Express + Socket.IO on port `5000` and exposes Swagger documentation at `/api-docs`.

### 2. Flutter Frontend Setup

```bash
cd frontend
flutter pub get
flutter run
```

---

## Environment Variables

Copy `.env.example` to `.env` and configure your credentials (never commit `.env` to version control):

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

| Prefix | Description |
| :--- | :--- |
| `/v1/auth` | Registration, login, OTP verification, token refresh, Google Sign-In |
| `/v1/experts` | Expert profiles, skills, service packages, availability, analytics, earnings, payouts, learners, KYC verification |
| `/v1/clients` | Client/learner profiles and preferences |
| `/v1/bookings` | Session booking lifecycle and status updates |
| `/v1/payments` | Razorpay order creation, verification, and payment history |
| `/v1/chat` | Conversations and message history (backed by Socket.IO) |
| `/v1/calls` | WebRTC call signaling and logs |
| `/v1/ai` | Gemini AI learning roadmap generation and phase tracking |
| `/v1/community` | Community Q&A posts and expert answers |
| `/v1/notifications` | Push and in-app notifications |
| `/v1/admin` | Administrative management endpoints |

---

## Running Tests

### Backend Verification Scripts
```bash
node test/services_api_verification.test.js
node test/availability_api_verification.test.js
node test/analytics_api_verification.test.js
node test/earnings_withdraw_verification.test.js
```

### Flutter Tests
```bash
cd frontend
flutter test
```

---

## Contributors

<table>
  <tr>
    <td align="center">
      <a href="https://github.com/jaimiltrived">
        <img src="https://github.com/jaimiltrived.png?size=80" width="80px;" alt="jaimiltrived" /><br />
        <sub><b>jaimiltrived</b></sub>
      </a><br />
      <sub>Architecture, Backend & DB, Services, Availability, Bookings, Payments, Analytics & Community</sub>
    </td>
    <td align="center">
      <a href="https://github.com/jaysantoki123">
        <img src="https://github.com/jaysantoki123.png?size=80" width="80px;" alt="jaysantoki123" /><br />
        <sub><b>jaysantoki123</b></sub>
      </a><br />
      <sub>Auth, Cloudinary Media, Socket.IO Chat, WebRTC Calls, Gemini AI Roadmaps & Flutter UI</sub>
    </td>
    <td align="center">
      <a href="https://github.com/anasshaikhh2006-lgtm">
        <img src="https://github.com/anasshaikhh2006-lgtm.png?size=80" width="80px;" alt="anasshaikhh2006-lgtm" /><br />
        <sub><b>anasshaikhh2006-lgtm</b></sub>
      </a><br />
      <sub>Earnings & RazorpayX Payouts, Learner Notes, Shared Resources, 3-Tab KYC & Integration Tests</sub>
    </td>
  </tr>
</table>

---

## Contributing & Community

Contributions are welcome and appreciated! Whether you're fixing a bug, improving Flutter UI, adding API tests, or enhancing documentation:

1. **Star the repo** to show support and help others discover it.
2. **Check open issues** or open a [Feature Request](.github/ISSUE_TEMPLATE/feature_request.md) / [Bug Report](.github/ISSUE_TEMPLATE/bug_report.md).
3. **Read the [Contributing Guide](CONTRIBUTING.md)**, [Code of Conduct](CODE_OF_CONDUCT.md), and [Security Policy](SECURITY.md) before opening a pull request.

---

<div align="center">
  <sub>Built with care by the Expert on Floor team • Licensed under the <a href="LICENSE">ISC License</a></sub>
</div>
