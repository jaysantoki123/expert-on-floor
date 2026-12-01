# Contributing to Expert on Floor

Thank you for your interest in contributing to **Expert on Floor**!

## Getting Started

1. **Fork** the repository and clone your fork locally.
2. **Copy environment variables**:
   ```bash
   cp .env.example .env
   ```
3. **Install backend dependencies**:
   ```bash
   npm install
   ```
4. **Install Flutter dependencies**:
   ```bash
   cd frontend && flutter pub get
   ```

## Branching & Commit Guidelines

- Create a descriptive branch from `main`:
  - `feat/<short-description>` for new features
  - `fix/<short-description>` for bug fixes
  - `docs/<short-description>` for documentation updates
- Keep commits focused and write clear, imperative commit messages.
- **Never commit `.env`, API keys, or secret credentials.**

## Pull Request Process

1. Ensure backend syntax and verification scripts pass.
2. Run `flutter analyze` and `flutter test` if you modified `frontend/`.
3. Fill out the Pull Request template with a clear summary and testing notes.
