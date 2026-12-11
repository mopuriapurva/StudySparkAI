# StudySpark REST API Documentation

Base URL: `http://localhost:8080` (configurable via `SERVER_PORT` in `.env`)

All responses use a unified envelope:
- Success: `{ "success": true, "data": ..., "meta": ... }`
- Error: `{ "success": false, "error": { "code": "...", "message": "..." } }`

## 1. Health & Docs
- `GET /api/health` — Database & AI provider connectivity check
- `GET /api/docs` — Endpoint inventory

## 2. Authentication
- `POST /api/auth/register` — Create student account, returns `user`, `access_token`, `refresh_token`
- `POST /api/auth/login` — Authenticate with email/password
- `POST /api/auth/refresh` — Rotate refresh token and issue fresh access token
- `POST /api/auth/logout` — Revoke refresh token
- `POST /api/auth/forgot-password` — Generate 30-minute reset code
- `POST /api/auth/reset-password` — Reset password using reset code
- `POST /api/auth/change-password` — Authenticated password update
- `GET /api/auth/me` — Authenticated user profile

## 3. Core Productivity Endpoints (Bearer JWT Required)
- **Dashboard**: `GET /api/dashboard`
- **Subjects**: `GET /api/subjects`, `POST /api/subjects`, `PUT /api/subjects/:id`, `DELETE /api/subjects/:id`
- **Study Plans**: `GET /api/study-plans`, `POST /api/study-plans`, `POST /api/study-plans/generate`, `PUT /api/study-plans/:id`, `DELETE /api/study-plans/:id`
- **Tasks**: `GET /api/tasks?q=&status=&priority=&category=&page=&limit=`, `POST /api/tasks`, `GET /api/tasks/:id`, `PUT /api/tasks/:id`, `PATCH /api/tasks/:id/complete`, `DELETE /api/tasks/:id`
- **Assignments**: `GET /api/assignments`, `POST /api/assignments`, `PUT /api/assignments/:id`, `PATCH /api/assignments/:id/submit`, `DELETE /api/assignments/:id`
- **Examinations**: `GET /api/examinations`, `POST /api/examinations`, `PUT /api/examinations/:id`, `DELETE /api/examinations/:id`
- **Revisions**: `GET /api/revisions`, `POST /api/revisions`, `PUT /api/revisions/:id`, `PATCH /api/revisions/:id/toggle`, `DELETE /api/revisions/:id`
- **Focus Sessions**: `GET /api/focus-sessions`, `GET /api/focus-sessions/stats`, `POST /api/focus-sessions`, `PUT /api/focus-sessions/:id`, `DELETE /api/focus-sessions/:id`
- **Analytics**: `GET /api/analytics?range=7d|14d|30d|90d`
- **AI Assistance**: `POST /api/ai/study-suggestions`, `POST /api/ai/task-breakdown`, `POST /api/ai/revision-recommendations`, `POST /api/ai/ask`, `POST /api/ai/study-plan`
- **Profile & Settings**: `GET/PUT /api/profile`, `GET/PUT /api/settings`
- **Notifications**: `GET/POST /api/notifications`, `PATCH /api/notifications/:id/read`, `POST /api/notifications/read-all`, `DELETE /api/notifications/:id`
