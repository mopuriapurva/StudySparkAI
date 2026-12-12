# StudySpark – Smart Student Productivity Platform

StudySpark is a full-stack student productivity platform built with **Flutter (Web & Android)**, a **Dart Shelf REST API backend**, and **PostgreSQL**, accompanied by independent **Backend API**, **Grafana k6 Load**, **Selenium Web**, and **Appium Android** test automation suites with **ExcelJS** and **HTML** reporting.

## Architecture & Project Structure

```
StudySpark/
├── studyspark_flutter/      # Flutter Web + Android application (Material 3 + Riverpod)
├── studyspark_backend/      # Independent Dart Shelf REST API + JWT Auth + PostgreSQL
├── database/                # PostgreSQL schema, migrations, and dev seeds
├── StudySparkTesting/
│   ├── BackendAPITesting/   # Node.js + Axios + Mocha + Chai + ExcelJS
│   ├── K6LoadTesting/       # Grafana k6 (100 VUs / 1m) + Excel/HTML reports
│   ├── SeleniumWebTesting/  # Page Object Model (575 cases) for Flutter Web
│   ├── AppiumMobileTesting/ # Separate Appium 2 + UiAutomator2 (320 cases) for Android APK
│   └── MasterReports/       # Combined Master Excel workbook & HTML dashboard
├── automation/              # CI/CD Live GitHub Pages Selenium Framework (470+ cases, BASE_URL-driven)
├── selenium-tests/          # Web Login & E2E Selenium suite (315 cases) + Excel report
├── appium-tests/            # Mobile Appium E2E suite (315 cases) + Excel report
├── Test Results/            # CI/CD output (Excel/, HTML/, Screenshots/, Logs/, JSON/, Summary/)
├── .github/workflows/       # GitHub Actions deploy-and-test.yml (GitHub Pages + Live E2E)
├── scripts/                 # PowerShell environment, server, and test orchestration scripts
├── docs/                    # API & architecture documentation
├── docker-compose.yml       # PostgreSQL 16 container definition
└── .env.example             # Environment configuration template
```

## Core Application Modules
1. **Authentication** – Registration, login, logout, forgot/reset password, PBKDF2-SHA256 hashing, JWT access + refresh token rotation.
2. **Dashboard** – Daily study hours, weekly progress chart, today's schedule, pending tasks, upcoming assignments & exams, recent activity, quick actions.
3. **Smart Study Planning & Subjects** – Subject CRUD, study blocks, auto-generated daily schedules from available hours, interactive monthly calendar.
4. **Task Management** – CRUD, priority levels, due dates, categories, completion toggles, search, and multi-filter support.
5. **Assignment Management** – Coursework deadlines, grade weights, submission links, status tracking.
6. **Examinations & Revision** – Exam countdown badges, syllabus topics, revision planner with confidence ratings and progress bar.
7. **Focus & Productivity** – Pomodoro (25/5), Deep Work (50/10), Custom timers, break mode, PostgreSQL session history, study streaks.
8. **AI Learning Assistance** – Backend-routed study suggestions, task breakdown, revision recommendations, academic Q&A, and personalized study planning with transparent fallback mode when `AI_API_KEY` is unconfigured.
9. **Productivity Analytics** – Daily/weekly/monthly hours, subject breakdown, task completion rate, 7d/14d/30d/90d filters.
10. **Profile & Settings** – Profile updates, password change, Light/Dark/System theme persistence, notification preferences.

## Setup & Execution

### 1. Environment Configuration
Copy `.env.example` to `.env` and set your PostgreSQL and JWT settings:
```powershell
Copy-Item .env.example .env
```

### 2. Start PostgreSQL
Option A (Docker Compose):
```powershell
docker compose up -d
```
Option B (Existing local PostgreSQL):
Create the `studyspark` database and user matching `.env`. Schema migrations run automatically on backend startup.

### 3. Start the Dart Backend
```powershell
.\scripts\start-backend.ps1
```
API listens on `http://localhost:8080`.

### 4. Build & Run Flutter Web
```powershell
.\scripts\start-web.ps1
```
Or `cd studyspark_flutter; flutter run -d chrome`.

### 5. Build & Run Flutter Android APK
```powershell
cd studyspark_flutter
flutter build apk --debug
# Output: build/app/outputs/flutter-apk/app-debug.apk
```
To connect an Android emulator to localhost backend: `http://10.0.2.2:8080` is used automatically on Android (or configure via Server URL icon on Login).

## Running Tests & Generating Reports

- **Dart Backend Unit Tests**: `cd studyspark_backend; dart analyze; dart test`
- **Flutter Unit & Widget Tests**: `cd studyspark_flutter; flutter analyze; flutter test`
- **Backend API Tests**: `cd StudySparkTesting\BackendAPITesting; npm test`
- **k6 Load Test (100 VUs / 1m)**: `cd StudySparkTesting\K6LoadTesting; k6 run load-test.js; npm run report`
- **Selenium Web E2E Tests**: `cd StudySparkTesting\SeleniumWebTesting; npm test`
- **Appium Mobile E2E Tests**: `cd StudySparkTesting\AppiumMobileTesting; npm test`
- **Master Combined Report**: `cd StudySparkTesting\MasterReports; npm run generate`
- **CI/CD Live Deployment E2E Suite**: `cd automation; $env:BASE_URL="https://mopuriapurva.github.io/StudySparkAI/"; npm test`
- **Full Pipeline**: `.\scripts\run-all-tests.ps1`

## CI/CD & GitHub Pages
See [docs/CICD_GUIDE.md](docs/CICD_GUIDE.md) and [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md) for GitHub Pages configuration, workflow permissions, and live deployment verification.
