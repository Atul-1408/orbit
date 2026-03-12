# Orbit

Orbit is a full-stack personal growth platform built with Flutter and FastAPI. It combines journaling, health tracking, finance insights, career progress, and community circles in a single product experience.

## Overview

The repository contains:

- A Flutter client for mobile, web, and desktop targets
- A FastAPI backend with modular domain routes
- Local persistence and offline-oriented client storage
- Authentication, analytics, and domain-specific tracking flows

## Core Features

- Journal entries with mood context and sentiment-oriented insights
- Health tracking for sleep, hydration, and daily steps
- Finance tracking for income, expenses, and category summaries
- Career learning progress with courses and tasks
- Community circles for discussion and peer engagement
- Analytics and insights endpoints for dashboard experiences

## Tech Stack

**Frontend**

- Flutter
- Riverpod
- GoRouter
- Dio
- Hive and Isar

**Backend**

- FastAPI
- SQLAlchemy
- SQLite for local development
- `python-jose` and `passlib` for auth
- Sentry support for production monitoring

## Repository Structure

```text
orbit/
|- lib/                 Flutter application source
|- backend/             FastAPI application source
|- test/                Flutter tests
|- android/ ios/ web/   Platform targets
|- linux/ macos/ windows/
|- pubspec.yaml         Flutter dependencies and app config
```

## Getting Started

### Prerequisites

- Flutter SDK
- Dart SDK
- Python 3.10+
- Git

### 1. Clone the Repository

```bash
git clone https://github.com/Atul-1408/orbit.git
cd orbit
```

### 2. Start the Backend

```bash
cd backend
python -m venv .venv
```

**Windows**

```bash
.venv\Scripts\activate
```

**macOS / Linux**

```bash
source .venv/bin/activate
```

Install dependencies:

```bash
pip install -r requirements.txt
```

Create environment variables:

```bash
Copy-Item .env.example .env
```

If you are not on Windows, use:

```bash
cp .env.example .env
```

Run the API:

```bash
uvicorn main:app --reload
```

The backend will be available at `http://127.0.0.1:8000`.

### 3. Start the Flutter App

From the repository root:

```bash
flutter pub get
flutter run
```

## Configuration Notes

- The Flutter app currently targets `http://127.0.0.1:8000/api/v1` on web and `http://10.0.2.2:8000/api/v1` on Android emulators.
- For a physical device, update `lib/core/api_config.dart` with your machine's local IP.
- Backend environment setup is documented in `backend/ENV_SETUP_GUIDE.md`.

## API Summary

The backend exposes versioned routes under `/api/v1`, including:

- `auth`
- `journal`
- `finance`
- `health`
- `insights`
- `analytics`
- `career`
- `circles`

Health endpoints are also available at:

- `/`
- `/health`

## Testing

### Flutter

```bash
flutter test
```

### Backend

```bash
cd backend
pytest
```

## Development Notes

- SQLite is used by default for local backend development.
- Seed data is created on backend startup for selected entities.
- Sensitive values should be stored in `.env` and never committed.

## Roadmap Direction

- Production deployment hardening
- Expanded automated test coverage
- Improved environment-based configuration for frontend builds
- Better separation of demo seed data from application startup

## License

This project currently does not declare a license. Add one before distributing or accepting external contributions.
