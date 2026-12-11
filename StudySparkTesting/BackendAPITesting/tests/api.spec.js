const axios = require('axios');
const { expect } = require('chai');

const BASE_URL = process.env.API_BASE_URL || 'http://localhost:8080';
const client = axios.create({
  baseURL: BASE_URL,
  timeout: 15000,
  validateStatus: () => true,
});

describe('StudySpark Backend REST API Suite', function () {
  const unique = `${Date.now()}_${Math.floor(Math.random() * 10000)}`;
  const userA = {
    full_name: 'Alice Scholar',
    email: `alice_${unique}@studyspark.test`,
    password: 'StrongPass@2026',
    university: 'MIT',
    major: 'Computer Science',
  };
  const userB = {
    full_name: 'Bob Isolated',
    email: `bob_${unique}@studyspark.test`,
    password: 'StrongPass@2026',
  };

  let tokenA = '';
  let refreshA = '';
  let tokenB = '';
  let subjectId = '';
  let studyPlanId = '';
  let taskId = '';
  let assignmentId = '';
  let examId = '';
  let revisionId = '';
  let focusId = '';
  let notifId = '';
  let resetCode = '';

  describe('Health & Documentation', () => {
    it('GET /api/health returns healthy database connection', async () => {
      const res = await client.get('/api/health');
      expect(res.status).to.equal(200);
      expect(res.data.success).to.equal(true);
      expect(res.data.data.database).to.equal('connected');
    });

    it('GET /api/docs returns API endpoint inventory', async () => {
      const res = await client.get('/api/docs');
      expect(res.status).to.equal(200);
      expect(res.data.data.endpoints).to.be.an('array').that.is.not.empty;
    });

    it('Unknown route returns 404 JSON error', async () => {
      const res = await client.get('/api/non-existent-endpoint');
      expect(res.status).to.equal(404);
      expect(res.data.success).to.equal(false);
    });
  });

  describe('Authentication & Security', () => {
    it('Rejects registration with weak password (422)', async () => {
      const res = await client.post('/api/auth/register', {
        full_name: 'Short',
        email: `weak_${unique}@studyspark.test`,
        password: '123',
      });
      expect(res.status).to.equal(422);
      expect(res.data.success).to.equal(false);
    });

    it('Rejects registration with invalid email (422)', async () => {
      const res = await client.post('/api/auth/register', {
        full_name: 'Bad Email',
        email: 'not-an-email',
        password: 'StrongPass@2026',
      });
      expect(res.status).to.equal(422);
    });

    it('Registers User A and returns JWT access + refresh tokens', async () => {
      const res = await client.post('/api/auth/register', userA);
      expect(res.status).to.equal(201);
      expect(res.data.data.access_token).to.be.a('string').and.not.empty;
      expect(res.data.data.refresh_token).to.be.a('string').and.not.empty;
      tokenA = res.data.data.access_token;
      refreshA = res.data.data.refresh_token;
    });

    it('Rejects duplicate email registration (409)', async () => {
      const res = await client.post('/api/auth/register', userA);
      expect(res.status).to.equal(409);
      expect(res.data.error.code).to.equal('EMAIL_EXISTS');
    });

    it('Registers User B for isolation testing', async () => {
      const res = await client.post('/api/auth/register', userB);
      expect(res.status).to.equal(201);
      tokenB = res.data.data.access_token;
    });

    it('Rejects login with wrong password (401)', async () => {
      const res = await client.post('/api/auth/login', {
        email: userA.email,
        password: 'WrongPassword123',
      });
      expect(res.status).to.equal(401);
    });

    it('Logs in User A with valid credentials', async () => {
      const res = await client.post('/api/auth/login', {
        email: userA.email,
        password: userA.password,
      });
      expect(res.status).to.equal(200);
      tokenA = res.data.data.access_token;
      refreshA = res.data.data.refresh_token;
    });

    it('Rejects protected endpoint without Authorization header (401)', async () => {
      const res = await client.get('/api/tasks');
      expect(res.status).to.equal(401);
    });

    it('Rejects protected endpoint with tampered token (401)', async () => {
      const res = await client.get('/api/tasks', {
        headers: { Authorization: 'Bearer invalid.jwt.token' },
      });
      expect(res.status).to.equal(401);
    });

    it('GET /api/auth/me returns authenticated user profile', async () => {
      const res = await client.get('/api/auth/me', {
        headers: { Authorization: `Bearer ${tokenA}` },
      });
      expect(res.status).to.equal(200);
      expect(res.data.data.email).to.equal(userA.email);
    });

    it('Rotates refresh token and revokes old refresh token', async () => {
      const oldRefresh = refreshA;
      const res = await client.post('/api/auth/refresh', { refresh_token: oldRefresh });
      expect(res.status).to.equal(200);
      tokenA = res.data.data.access_token;
      refreshA = res.data.data.refresh_token;

      const replay = await client.post('/api/auth/refresh', { refresh_token: oldRefresh });
      expect(replay.status).to.equal(401);
    });

    it('Supports forgot-password and reset-password flow', async () => {
      const forgot = await client.post('/api/auth/forgot-password', { email: userB.email });
      expect(forgot.status).to.equal(200);
      resetCode = forgot.data.data.reset_code;
      expect(resetCode).to.be.a('string').and.not.empty;

      const reset = await client.post('/api/auth/reset-password', {
        email: userB.email,
        reset_code: resetCode,
        new_password: 'NewStrongPass@2026',
      });
      expect(reset.status).to.equal(200);

      const loginNew = await client.post('/api/auth/login', {
        email: userB.email,
        password: 'NewStrongPass@2026',
      });
      expect(loginNew.status).to.equal(200);
      tokenB = loginNew.data.data.access_token;
    });
  });

  describe('Subjects & Study Planning', () => {
    it('Creates a subject in PostgreSQL', async () => {
      const res = await client.post(
        '/api/subjects',
        { name: 'Algorithms', code: 'CS301', credits: 4, target_hours_per_week: 6 },
        { headers: { Authorization: `Bearer ${tokenA}` } },
      );
      expect(res.status).to.equal(201);
      subjectId = res.data.data.id;
    });

    it('Rejects duplicate subject name for same user (409)', async () => {
      const res = await client.post(
        '/api/subjects',
        { name: 'Algorithms', code: 'CS301' },
        { headers: { Authorization: `Bearer ${tokenA}` } },
      );
      expect(res.status).to.equal(409);
    });

    it('Creates and updates a study plan block', async () => {
      const today = new Date().toISOString().slice(0, 10);
      const create = await client.post(
        '/api/study-plans',
        {
          subject_id: subjectId,
          title: 'Dynamic Programming Practice',
          topic: 'Knapsack & Memoization',
          priority: 'high',
          planned_date: today,
          start_time: '09:00',
          end_time: '10:30',
          allocated_minutes: 90,
        },
        { headers: { Authorization: `Bearer ${tokenA}` } },
      );
      expect(create.status).to.equal(201);
      studyPlanId = create.data.data.id;

      const update = await client.put(
        `/api/study-plans/${studyPlanId}`,
        {
          subject_id: subjectId,
          title: 'Dynamic Programming Mastery',
          topic: 'Knapsack & DAG DP',
          priority: 'urgent',
          planned_date: today,
          start_time: '09:00',
          end_time: '11:00',
          allocated_minutes: 120,
          status: 'in_progress',
        },
        { headers: { Authorization: `Bearer ${tokenA}` } },
      );
      expect(update.status).to.equal(200);
      expect(update.data.data.title).to.equal('Dynamic Programming Mastery');
    });

    it('Auto-generates daily study schedule from available hours', async () => {
      const res = await client.post(
        '/api/study-plans/generate',
        { available_hours: 3, topics: ['Graph Theory', 'Greedy Algorithms'] },
        { headers: { Authorization: `Bearer ${tokenA}` } },
      );
      expect(res.status).to.equal(201);
      expect(res.data.data).to.be.an('array').with.lengthOf(2);
    });
  });

  describe('Tasks CRUD, Filtering & Data Isolation', () => {
    it('Creates a task and verifies persistence', async () => {
      const res = await client.post(
        '/api/tasks',
        {
          subject_id: subjectId,
          title: 'Solve 5 LeetCode DP Problems',
          description: 'Focus on state transitions',
          category: 'Practice',
          priority: 'high',
          estimated_minutes: 90,
        },
        { headers: { Authorization: `Bearer ${tokenA}` } },
      );
      expect(res.status).to.equal(201);
      taskId = res.data.data.id;
    });

    it('Searches and filters tasks accurately', async () => {
      const res = await client.get('/api/tasks?q=LeetCode&priority=high', {
        headers: { Authorization: `Bearer ${tokenA}` },
      });
      expect(res.status).to.equal(200);
      expect(res.data.data.some((t) => t.id === taskId)).to.equal(true);
    });

    it('Enforces user data isolation: User B cannot view or delete User A task', async () => {
      const getB = await client.get(`/api/tasks/${taskId}`, {
        headers: { Authorization: `Bearer ${tokenB}` },
      });
      expect(getB.status).to.equal(404);

      const delB = await client.delete(`/api/tasks/${taskId}`, {
        headers: { Authorization: `Bearer ${tokenB}` },
      });
      expect(delB.status).to.equal(404);
    });

    it('Rejects malformed UUID parameter (400)', async () => {
      const res = await client.get('/api/tasks/not-a-valid-uuid', {
        headers: { Authorization: `Bearer ${tokenA}` },
      });
      expect(res.status).to.equal(400);
    });

    it('Toggles task completion status', async () => {
      const res = await client.patch(
        `/api/tasks/${taskId}/complete`,
        { completed: true },
        { headers: { Authorization: `Bearer ${tokenA}` } },
      );
      expect(res.status).to.equal(200);
      expect(res.data.data.status).to.equal('completed');
    });
  });

  describe('Assignments, Examinations & Revision', () => {
    it('Creates and submits an assignment', async () => {
      const res = await client.post(
        '/api/assignments',
        {
          subject_id: subjectId,
          title: 'Lab 3: Shortest Paths',
          priority: 'high',
          due_date: new Date(Date.now() + 5 * 86400000).toISOString(),
          grade_weight: 20,
        },
        { headers: { Authorization: `Bearer ${tokenA}` } },
      );
      expect(res.status).to.equal(201);
      assignmentId = res.data.data.id;

      const sub = await client.patch(
        `/api/assignments/${assignmentId}/submit`,
        { submission_link: 'https://github.com/example/lab3' },
        { headers: { Authorization: `Bearer ${tokenA}` } },
      );
      expect(sub.status).to.equal(200);
      expect(sub.data.data.status).to.equal('completed');
    });

    it('Creates examination and linked revision topic', async () => {
      const exam = await client.post(
        '/api/examinations',
        {
          subject_id: subjectId,
          title: 'Algorithms Midterm',
          exam_type: 'Midterm',
          exam_date: new Date(Date.now() + 14 * 86400000).toISOString(),
          location: 'Hall B',
        },
        { headers: { Authorization: `Bearer ${tokenA}` } },
      );
      expect(exam.status).to.equal(201);
      examId = exam.data.data.id;

      const rev = await client.post(
        '/api/revisions',
        {
          subject_id: subjectId,
          examination_id: examId,
          topic_name: 'Dijkstra & Bellman-Ford',
          confidence_level: 3,
        },
        { headers: { Authorization: `Bearer ${tokenA}` } },
      );
      expect(rev.status).to.equal(201);
      revisionId = rev.data.data.id;

      const toggled = await client.patch(
        `/api/revisions/${revisionId}/toggle`,
        { is_completed: true },
        { headers: { Authorization: `Bearer ${tokenA}` } },
      );
      expect(toggled.status).to.equal(200);
      expect(toggled.data.data.is_completed).to.equal(true);
    });
  });

  describe('Focus Tracking, Dashboard, Analytics & AI', () => {
    it('Logs focus session and updates stats', async () => {
      const res = await client.post(
        '/api/focus-sessions',
        {
          subject_id: subjectId,
          mode: 'pomodoro',
          planned_minutes: 25,
          completed_minutes: 25,
          break_minutes: 5,
          status: 'completed',
        },
        { headers: { Authorization: `Bearer ${tokenA}` } },
      );
      expect(res.status).to.equal(201);
      focusId = res.data.data.id;

      const stats = await client.get('/api/focus-sessions/stats', {
        headers: { Authorization: `Bearer ${tokenA}` },
      });
      expect(stats.status).to.equal(200);
      expect(stats.data.data.total_minutes).to.be.at.least(25);
    });

    it('GET /api/dashboard returns unified productivity summary', async () => {
      const res = await client.get('/api/dashboard', {
        headers: { Authorization: `Bearer ${tokenA}` },
      });
      expect(res.status).to.equal(200);
      expect(res.data.data).to.have.property('today_schedule');
      expect(res.data.data).to.have.property('weekly_progress');
    });

    it('GET /api/analytics returns 7d and 30d analytics', async () => {
      const r7 = await client.get('/api/analytics?range=7d', {
        headers: { Authorization: `Bearer ${tokenA}` },
      });
      expect(r7.status).to.equal(200);
      expect(r7.data.data.daily_series).to.have.lengthOf(7);

      const r30 = await client.get('/api/analytics?range=30d', {
        headers: { Authorization: `Bearer ${tokenA}` },
      });
      expect(r30.status).to.equal(200);
      expect(r30.data.data.daily_series).to.have.lengthOf(30);
    });

    it('AI Assistance endpoints work and honestly disclose fallback mode if unconfigured', async () => {
      const sug = await client.post(
        '/api/ai/study-suggestions',
        { goal: 'Ace midterms' },
        { headers: { Authorization: `Bearer ${tokenA}` } },
      );
      expect(sug.status).to.equal(200);
      expect(sug.data.data).to.have.property('ai_connected');

      const brk = await client.post(
        '/api/ai/task-breakdown',
        { task_title: 'Write Research Paper', estimated_minutes: 120 },
        { headers: { Authorization: `Bearer ${tokenA}` } },
      );
      expect(brk.status).to.equal(200);
      expect(brk.data.data.steps).to.be.an('array').that.is.not.empty;
    });
  });

  describe('Profile, Settings, Notifications & Cleanup', () => {
    it('Updates profile and settings', async () => {
      const prof = await client.put(
        '/api/profile',
        {
          full_name: 'Alice Updated',
          university: 'MIT',
          major: 'AI & Systems',
          daily_study_goal_hours: 5.5,
        },
        { headers: { Authorization: `Bearer ${tokenA}` } },
      );
      expect(prof.status).to.equal(200);
      expect(prof.data.data.full_name).to.equal('Alice Updated');

      const set = await client.put(
        '/api/settings',
        { theme_mode: 'dark', pomodoro_work_minutes: 30 },
        { headers: { Authorization: `Bearer ${tokenA}` } },
      );
      expect(set.status).to.equal(200);
      expect(set.data.data.theme_mode).to.equal('dark');
    });

    it('Creates, reads, and deletes notification', async () => {
      const create = await client.post(
        '/api/notifications',
        { title: 'Exam Reminder', message: 'Midterm in 14 days', category: 'exam' },
        { headers: { Authorization: `Bearer ${tokenA}` } },
      );
      expect(create.status).to.equal(201);
      notifId = create.data.data.id;

      const read = await client.patch(
        `/api/notifications/${notifId}/read`,
        {},
        { headers: { Authorization: `Bearer ${tokenA}` } },
      );
      expect(read.status).to.equal(200);

      const del = await client.delete(`/api/notifications/${notifId}`, {
        headers: { Authorization: `Bearer ${tokenA}` },
      });
      expect(del.status).to.equal(200);
    });

    it('Deletes created entities and logs out cleanly', async () => {
      expect((await client.delete(`/api/focus-sessions/${focusId}`, { headers: { Authorization: `Bearer ${tokenA}` } })).status).to.equal(200);
      expect((await client.delete(`/api/revisions/${revisionId}`, { headers: { Authorization: `Bearer ${tokenA}` } })).status).to.equal(200);
      expect((await client.delete(`/api/examinations/${examId}`, { headers: { Authorization: `Bearer ${tokenA}` } })).status).to.equal(200);
      expect((await client.delete(`/api/assignments/${assignmentId}`, { headers: { Authorization: `Bearer ${tokenA}` } })).status).to.equal(200);
      expect((await client.delete(`/api/tasks/${taskId}`, { headers: { Authorization: `Bearer ${tokenA}` } })).status).to.equal(200);
      expect((await client.delete(`/api/study-plans/${studyPlanId}`, { headers: { Authorization: `Bearer ${tokenA}` } })).status).to.equal(200);
      expect((await client.delete(`/api/subjects/${subjectId}`, { headers: { Authorization: `Bearer ${tokenA}` } })).status).to.equal(200);

      const logout = await client.post(
        '/api/auth/logout',
        { refresh_token: refreshA },
        { headers: { Authorization: `Bearer ${tokenA}` } },
      );
      expect(logout.status).to.equal(200);
    });
  });
});
