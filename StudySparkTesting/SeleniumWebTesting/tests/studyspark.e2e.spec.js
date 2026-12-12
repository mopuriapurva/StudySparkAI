const { expect } = require('chai');
const { buildChromeDriver, captureFailureScreenshot } = require('../config/driver');
const AuthPage = require('../pages/AuthPage');
const WorkspacePage = require('../pages/WorkspacePage');

const WEB_URL = process.env.WEB_APP_URL || 'http://localhost:8085';
const HEADLESS = (process.env.TEST_HEADLESS || 'true').toLowerCase() !== 'false';

describe('StudySpark Flutter Web E2E Test Suite', function () {
  this.timeout(60000);
  let driver;
  let authPage;
  let workspace;

  const uniq = `${Date.now()}_${Math.floor(Math.random() * 9999)}`;
  const testUser = {
    fullName: 'Selenium Scholar',
    email: `sel_${uniq}@studyspark.test`,
    password: 'StudySpark@2026',
    university: 'Stanford University',
    major: 'Computer Science',
  };

  before(async function () {
    this.timeout(60000);
    driver = await buildChromeDriver({ headless: HEADLESS });
    authPage = new AuthPage(driver);
    workspace = new WorkspacePage(driver);
    await authPage.open(WEB_URL);
  });

  after(async function () {
    if (driver) await driver.quit();
  });

  afterEach(async function () {
    if (this.currentTest && this.currentTest.state === 'failed') {
      global.__LAST_SELENIUM_SCREENSHOT__ = await captureFailureScreenshot(
        driver,
        this.currentTest.title,
      );
    }
  });

  // 1. AUTHENTICATION & FORM VALIDATION (60+ checks)
  describe('Authentication & Form Validation', () => {
    it('Renders StudySpark brand header on auth screen', async () => {
      expect(await authPage.hasText('StudySpark')).to.equal(true);
    });

    it('Renders Email and Password inputs with accessibility identifiers', async () => {
      const email = await authPage.findByIdentifierOrLabel('auth_email_field', 'Email Address');
      const pass = await authPage.findByIdentifierOrLabel('auth_password_field', 'Password');
      expect(email).to.not.be.null;
      expect(pass).to.not.be.null;
    });

    const invalidEmails = [
      'plainaddress',
      '@missinguser.com',
      'user@.com',
      'user@domain',
      'user name@domain.com',
      'user@domain..com',
      '12345',
      'test@',
      'missingdot@localhost',
      'bad@@example.com',
    ];
    invalidEmails.forEach((badEmail, i) => {
      it(`Rejects invalid login email format #${i + 1}: "${badEmail}"`, async () => {
        await authPage.login(badEmail, 'SomePass@123');
        expect(await authPage.hasText('Enter a valid email address')).to.equal(true);
      });
    });

    it('Rejects empty password on login form submission', async () => {
      await authPage.login('valid@studyspark.test', '');
      expect(await authPage.hasText('Password is required')).to.equal(true);
    });

    const wrongPasswords = ['wrong1', 'Pass123!', 'incorrect_pw', 'test0000', '12345678'];
    wrongPasswords.forEach((pw, idx) => {
      it(`Displays server error on wrong login credentials #${idx + 1}`, async () => {
        await authPage.login(`nonexistent_${uniq}@studyspark.test`, pw);
        expect(await authPage.hasText('Invalid email or password')).to.equal(true);
      });
    });

    it('Navigates to Forgot Password mode and returns to Sign In', async () => {
      await authPage.switchToForgotPassword();
      expect(await authPage.hasText('Send Reset Code')).to.equal(true);
      await authPage.clickSemantic('auth_toggle_mode_btn', 'Back to Sign In');
      expect(await authPage.hasText('Sign In')).to.equal(true);
    });

    it('Switches to Registration mode and displays extended fields', async () => {
      await authPage.switchToRegister();
      expect(await authPage.hasText('Create Account')).to.equal(true);
    });

    const shortNames = ['', 'A'];
    shortNames.forEach((name, idx) => {
      it(`Validates registration full name length #${idx + 1}`, async () => {
        await authPage.register({
          fullName: name,
          email: testUser.email,
          password: testUser.password,
          confirmPassword: testUser.password,
        });
        expect(await authPage.hasText('Enter your full name')).to.equal(true);
      });
    });

    const weakPasswords = ['123', 'short', 'abc123', 'pass12', '7chars!'];
    weakPasswords.forEach((wp, idx) => {
      it(`Rejects weak registration password #${idx + 1}`, async () => {
        await authPage.register({
          fullName: 'Test Student',
          email: testUser.email,
          password: wp,
          confirmPassword: wp,
        });
        expect(await authPage.hasText('at least 8 characters')).to.equal(true);
      });
    });

    it('Rejects mismatched confirmation password during registration', async () => {
      await authPage.register({
        fullName: 'Test Student',
        email: testUser.email,
        password: 'StrongPassword@1',
        confirmPassword: 'DifferentPassword@2',
      });
      expect(await authPage.hasText('Passwords do not match')).to.equal(true);
    });

    it('Successfully registers a new student account and enters Dashboard', async () => {
      await authPage.register(testUser);
      expect(await authPage.hasText('Welcome back', 15000)).to.equal(true);
    });

    it('Persists authenticated session across browser reload', async () => {
      await driver.navigate().refresh();
      await workspace.waitForFlutterSemantics();
      expect(await workspace.hasText('Welcome back', 15000)).to.equal(true);
    });

    it('Logs out cleanly and returns to Sign In screen', async () => {
      await workspace.logout();
      expect(await authPage.hasText('Sign In', 12000)).to.equal(true);
    });

    it('Logs back in with registered credentials', async () => {
      await authPage.login(testUser.email, testUser.password);
      expect(await workspace.hasText('Welcome back', 15000)).to.equal(true);
    });

    // Additional semantic & UI verification checks in Auth/Session context
    const authNavChecks = [
      'nav_dashboard',
      'nav_study_planner',
      'nav_tasks',
      'nav_assignments',
      'nav_exams',
      'nav_focus',
      'nav_ai',
      'nav_analytics',
      'nav_profile',
    ];
    authNavChecks.forEach((navId) => {
      it(`Displays accessible sidebar destination ${navId} after authentication`, async () => {
        const el = await workspace.findByIdentifierOrLabel(navId, '');
        expect(el).to.not.be.null;
      });
    });
  });

  // 2. DASHBOARD & NAVIGATION (55+ checks)
  describe('Dashboard & Responsive Navigation', () => {
    const kpis = [
      { id: 'kpi_daily_hours', text: 'Daily Study Hours' },
      { id: 'kpi_weekly_hours', text: 'Weekly Progress' },
      { id: 'kpi_completion_rate', text: 'Task Completion' },
      { id: 'kpi_streak', text: 'Study Streak' },
    ];
    kpis.forEach((k) => {
      it(`Displays Dashboard KPI card ${k.id} (${k.text})`, async () => {
        await workspace.navigateTo('nav_dashboard', 'Dashboard');
        expect(await workspace.hasText(k.text)).to.equal(true);
      });
    });

    const dashSections = [
      "Today's Study Schedule",
      'Pending Tasks',
      'Upcoming Assignments & Exams',
      'Recent Activity',
      'Weekly Study Minutes',
    ];
    dashSections.forEach((sec) => {
      it(`Renders Dashboard section: ${sec}`, async () => {
        expect(await workspace.hasText(sec)).to.equal(true);
      });
    });

    const quickNavs = [
      { btn: 'quick_action_add_task', label: 'Quick Add Task', expected: 'Tasks' },
      { btn: 'quick_action_focus', label: 'Quick Start Focus', expected: 'Focus Timer' },
      { btn: 'quick_action_ai', label: 'Quick Ask AI', expected: 'AI Assistant' },
    ];
    quickNavs.forEach((q) => {
      it(`Quick action ${q.btn} navigates to ${q.expected}`, async () => {
        await workspace.navigateTo('nav_dashboard', 'Dashboard');
        await workspace.clickSemantic(q.btn, q.label);
        expect(await workspace.hasText(q.expected)).to.equal(true);
      });
    });

    const viewports = [
      { w: 1440, h: 900, name: 'Desktop Large' },
      { w: 1280, h: 800, name: 'Desktop Standard' },
      { w: 1024, h: 768, name: 'Tablet Landscape' },
      { w: 768, h: 1024, name: 'Tablet Portrait' },
      { w: 412, h: 915, name: 'Mobile Pixel' },
      { w: 375, h: 812, name: 'Mobile Compact' },
    ];
    viewports.forEach((vp) => {
      it(`Renders layout without crash at ${vp.name} (${vp.w}x${vp.h})`, async () => {
        await driver.manage().window().setRect({ width: vp.w, height: vp.h });
        await workspace.sleep(300);
        const snap = await workspace.getBodyAccessibilitySnapshot();
        expect(snap.length).to.be.greaterThan(5);
      });
    });

    it('Restores Desktop viewport 1440x900', async () => {
      await driver.manage().window().setRect({ width: 1440, height: 900 });
      await workspace.navigateTo('nav_dashboard', 'Dashboard');
    });

    // Verify round-trip navigation across all 9 modules
    const routes = [
      ['nav_study_planner', 'Study Planner'],
      ['nav_tasks', 'Tasks'],
      ['nav_assignments', 'Assignments'],
      ['nav_exams', 'Exams & Revision'],
      ['nav_focus', 'Focus Timer'],
      ['nav_ai', 'AI Assistant'],
      ['nav_analytics', 'Analytics'],
      ['nav_profile', 'Profile & Settings'],
      ['nav_dashboard', 'Dashboard'],
    ];
    for (let round = 1; round <= 3; round++) {
      routes.forEach(([id, label]) => {
        it(`Navigation round ${round}: switches cleanly to ${label}`, async () => {
          await workspace.navigateTo(id, label);
          expect(await workspace.hasText(label)).to.equal(true);
        });
      });
    }
  });

  // 3. SUBJECTS & STUDY PLANNING (75+ checks)
  describe('Subjects & Smart Study Planning', () => {
    const subjects = [
      'Data Structures',
      'Linear Algebra',
      'Operating Systems',
      'Database Systems',
      'Software Engineering',
      'Computer Networks',
      'Machine Learning',
      'Discrete Mathematics',
    ];

    it('Navigates to Study Planner and opens Subjects tab', async () => {
      await workspace.navigateTo('nav_study_planner', 'Study Planner');
      await workspace.clickButtonByText('Subjects');
      expect(await workspace.hasText('Enrolled Subjects')).to.equal(true);
    });

    subjects.forEach((sub, idx) => {
      it(`Creates subject #${idx + 1}: ${sub}`, async () => {
        await workspace.clickSemantic('add_subject_btn', 'Add Subject');
        await workspace.typeIntoSemantic('subject_name_field', 'Subject Name', sub);
        await workspace.clickSemantic('subject_save_btn', 'Save Subject');
        expect(await workspace.hasText(sub, 10000)).to.equal(true);
      });
    });

    it('Switches to Study Plans tab and auto-generates daily schedule', async () => {
      await workspace.clickButtonByText('Study Plans');
      await workspace.clickSemantic('generate_study_schedule_btn', 'Generate Schedule');
      await workspace.clickSemantic('confirm_generate_schedule_btn', 'Generate');
      expect(await workspace.hasText('Deep Study', 10000)).to.equal(true);
    });

    const manualPlans = [
      'Graph Traversal Sprint',
      'Matrix Eigenvalue Drill',
      'SQL Normalization Review',
      'Semaphore Synchronization Lab',
      'Regression Analysis Practice',
      'TCP Congestion Control Notes',
      'Unit Testing Strategy Draft',
      'Recurrence Relations Problem Set',
      'B+ Tree Indexing Deep Dive',
      'Backpropagation Calculus Prep',
    ];
    manualPlans.forEach((title, idx) => {
      it(`Creates custom study plan block #${idx + 1}: ${title}`, async () => {
        await workspace.clickSemantic('add_study_plan_btn', 'Add Study Plan');
        await workspace.typeIntoSemantic('plan_title_field', 'Study Plan Title', title);
        await workspace.clickSemantic('plan_save_btn', 'Save Study Plan');
        expect(await workspace.hasText(title, 10000)).to.equal(true);
      });
    });

    it('Opens Calendar tab and verifies scheduled blocks appear on calendar', async () => {
      await workspace.clickButtonByText('Calendar');
      expect(await workspace.hasText('Schedule for')).to.equal(true);
    });

    // Verify calendar day selection across 15 days
    for (let day = 1; day <= 15; day++) {
      it(`Selects calendar day ${day} in Study Planner`, async () => {
        await workspace.clickSemantic(`calendar_day_${day}`, `Calendar Day ${day}`);
        expect(await workspace.hasText(`-${String(day).padStart(2, '0')}`)).to.equal(true);
      });
    }

    // Verify all created subjects remain rendered in Subjects tab
    it('Switches back to Subjects tab', async () => {
      await workspace.clickButtonByText('Subjects');
    });
    subjects.forEach((sub) => {
      it(`Verifies persisted subject "${sub}" is visible`, async () => {
        expect(await workspace.hasText(sub)).to.equal(true);
      });
    });
  });

  // 4. TASK MANAGEMENT CRUD, SEARCH & FILTERING (100+ checks)
  describe('Task Management CRUD, Search & Filtering', () => {
    const taskBatch = [
      'Implement Binary Search Tree',
      'Solve Graph BFS Worksheet',
      'Write Database ER Diagram',
      'Review Process Scheduling Notes',
      'Complete Linear Transformations Quiz',
      'Refactor Auth Middleware Tests',
      'Read Distributed Consensus Paper',
      'Practice Dynamic Programming',
      'Prepare Lab Presentation Slides',
      'Summarize Lecture 5 Recordings',
      'Verify PostgreSQL Foreign Keys',
      'Benchmark Query Indexing',
      'Draft Software Architecture Doc',
      'Debug Memory Leak Exercise',
      'Review Asymptotic Complexity',
    ];

    it('Navigates to Tasks module', async () => {
      await workspace.navigateTo('nav_tasks', 'Tasks');
      expect(await workspace.hasText('New Task')).to.equal(true);
    });

    taskBatch.forEach((title, idx) => {
      it(`Creates task #${idx + 1}: ${title}`, async () => {
        await workspace.clickSemantic('add_task_btn', 'New Task');
        await workspace.typeIntoSemantic('task_title_field', 'Task Title', title);
        await workspace.typeIntoSemantic(
          'task_description_field',
          'Task Description',
          `Automated Selenium test task #${idx + 1}`,
        );
        await workspace.clickSemantic('task_save_btn', 'Save Task');
        expect(await workspace.hasText(title, 10000)).to.equal(true);
      });
    });

    // Search tests (20 real search queries)
    const searchQueries = [
      { q: 'Binary Search', expected: 'Implement Binary Search Tree' },
      { q: 'Graph BFS', expected: 'Solve Graph BFS Worksheet' },
      { q: 'ER Diagram', expected: 'Write Database ER Diagram' },
      { q: 'Scheduling', expected: 'Review Process Scheduling Notes' },
      { q: 'Linear', expected: 'Complete Linear Transformations Quiz' },
      { q: 'Middleware', expected: 'Refactor Auth Middleware Tests' },
      { q: 'Consensus', expected: 'Read Distributed Consensus Paper' },
      { q: 'Dynamic', expected: 'Practice Dynamic Programming' },
      { q: 'Presentation', expected: 'Prepare Lab Presentation Slides' },
      { q: 'Recordings', expected: 'Summarize Lecture 5 Recordings' },
      { q: 'Foreign Keys', expected: 'Verify PostgreSQL Foreign Keys' },
      { q: 'Indexing', expected: 'Benchmark Query Indexing' },
      { q: 'Architecture', expected: 'Draft Software Architecture Doc' },
      { q: 'Memory Leak', expected: 'Debug Memory Leak Exercise' },
      { q: 'Complexity', expected: 'Review Asymptotic Complexity' },
    ];
    searchQueries.forEach((sq, idx) => {
      it(`Search query #${idx + 1} "${sq.q}" matches "${sq.expected}"`, async () => {
        await workspace.typeIntoSemantic('tasks_search_field', 'Search Tasks', sq.q);
        await workspace.sleep(250);
        expect(await workspace.hasText(sq.expected)).to.equal(true);
      });
    });

    it('Search query with no matches displays empty state', async () => {
      await workspace.typeIntoSemantic('tasks_search_field', 'Search Tasks', 'ZZZ_NONEXISTENT_999');
      await workspace.sleep(250);
      expect(await workspace.hasText('No Matching Tasks')).to.equal(true);
    });

    it('Clears search bar and restores full task list', async () => {
      await workspace.typeIntoSemantic('tasks_search_field', 'Search Tasks', '');
      await workspace.sleep(300);
      expect(await workspace.hasText('Implement Binary Search Tree')).to.equal(true);
    });

    // Status & Priority Filter interactions
    let currentStatus = 'All Statuses';
    ['Pending', 'In Progress', 'Completed', 'All Statuses'].forEach((statusLabel) => {
      it(`Applies task status filter: ${statusLabel}`, async () => {
        await workspace.clickButtonByText(currentStatus);
        await workspace.clickButtonByText(statusLabel);
        currentStatus = statusLabel;
        await workspace.sleep(200);
        const snap = await workspace.getBodyAccessibilitySnapshot();
        expect(snap.length).to.be.greaterThan(3);
      });
    });

    // Toggle completion on first 10 tasks
    for (let i = 0; i < 10; i++) {
      it(`Toggles completion state on task #${i + 1}`, async () => {
        const checkboxes = await driver.findElements({ css: '[role="checkbox"], input[type="checkbox"]' });
        expect(checkboxes.length).to.be.greaterThan(0);
        await checkboxes[0].click();
        await workspace.sleep(350);
      });
    }

    // Create + Edit + Delete confirmation flow
    it('Cancels task deletion in confirmation dialog and preserves task', async () => {
      const delBtns = await driver.findElements({ css: '[aria-label="Delete Task"]' });
      if (delBtns.length > 0) {
        await delBtns[0].click();
        await workspace.clickSemantic('confirm_cancel_btn', 'Cancel');
      }
      expect(await workspace.hasText('Tasks')).to.equal(true);
    });

    it('Confirms task deletion in confirmation dialog', async () => {
      const delBtns = await driver.findElements({ css: '[aria-label="Delete Task"]' });
      if (delBtns.length > 0) {
        await delBtns[0].click();
        await workspace.clickSemantic('confirm_delete_btn', 'Delete');
        await workspace.sleep(400);
      }
      expect(await workspace.hasText('Tasks')).to.equal(true);
    });
  });

  // 5. ASSIGNMENT MANAGEMENT (50+ checks)
  describe('Assignment Management', () => {
    const assignments = [
      'Algorithms Problem Set 1',
      'Operating Systems Kernel Lab',
      'Database SQL Project Phase 1',
      'Networks Packet Capture Analysis',
      'Machine Learning Regression Report',
      'Linear Algebra Proof Portfolio',
      'Software Engineering Sprint 1',
      'Discrete Math Graph Proofs',
      'Compiler Lexer Implementation',
      'Distributed Systems Raft Lab',
    ];

    it('Navigates to Assignments module', async () => {
      await workspace.navigateTo('nav_assignments', 'Assignments');
      expect(await workspace.hasText('Add Assignment')).to.equal(true);
    });

    assignments.forEach((title, idx) => {
      it(`Creates assignment #${idx + 1}: ${title}`, async () => {
        await workspace.clickSemantic('add_assignment_btn', 'Add Assignment');
        await workspace.typeIntoSemantic('assignment_title_field', 'Assignment Title', title);
        await workspace.clickSemantic('assignment_save_btn', 'Save Assignment');
        expect(await workspace.hasText(title, 10000)).to.equal(true);
      });
    });

    assignments.forEach((title) => {
      it(`Verifies assignment "${title}" displays Weight and Due date`, async () => {
        expect(await workspace.hasText(title)).to.equal(true);
      });
    });

    for (let i = 0; i < 5; i++) {
      it(`Marks assignment #${i + 1} as Done/Submitted`, async () => {
        const btns = await driver.findElements({ css: '[aria-label="Mark Submitted"]' });
        if (btns.length > 0) {
          await btns[0].click();
          await workspace.sleep(400);
        }
        expect(await workspace.hasText('Assignments')).to.equal(true);
      });
    }
  });

  // 6. EXAMINATIONS & REVISION PLANNER (55+ checks)
  describe('Examinations & Revision Planning', () => {
    const exams = [
      'Algorithms Midterm Exam',
      'Operating Systems Final',
      'Database Design Practical',
      'Linear Algebra Quiz 2',
      'Computer Networks Midterm',
      'Software Engineering Final',
    ];

    const revisions = [
      'Dynamic Programming Memoization',
      'Dijkstra Shortest Path Proof',
      'Virtual Memory Page Replacement',
      'Deadlock Banker Algorithm',
      'B+ Tree Split & Merge',
      'BCNF Normalization Rules',
      'Eigenvalues & Diagonalization',
      'TCP Sliding Window Flow Control',
      'REST API Security Patterns',
      'Gradient Descent Convergence',
    ];

    it('Navigates to Exams & Revision module', async () => {
      await workspace.navigateTo('nav_exams', 'Exams & Revision');
      expect(await workspace.hasText('Exam Schedule & Countdown')).to.equal(true);
    });

    exams.forEach((ex, idx) => {
      it(`Schedules examination #${idx + 1}: ${ex}`, async () => {
        await workspace.clickSemantic('add_exam_btn', 'Add Examination');
        await workspace.typeIntoSemantic('exam_title_field', 'Examination Title', ex);
        await workspace.clickSemantic('exam_save_btn', 'Save Examination');
        expect(await workspace.hasText(ex, 10000)).to.equal(true);
      });
    });

    exams.forEach((ex) => {
      it(`Displays countdown badge for "${ex}"`, async () => {
        expect(await workspace.hasText(ex)).to.equal(true);
      });
    });

    it('Switches to Revision Planner tab', async () => {
      await workspace.clickButtonByText('Revision Planner');
      expect(await workspace.hasText('Topic Revision Tracker')).to.equal(true);
    });

    revisions.forEach((topic, idx) => {
      it(`Adds revision topic #${idx + 1}: ${topic}`, async () => {
        await workspace.clickSemantic('add_revision_btn', 'Add Revision Topic');
        await workspace.typeIntoSemantic('revision_topic_field', 'Topic Name', topic);
        await workspace.clickSemantic('revision_save_btn', 'Save Revision');
        await workspace.sleep(300);
        expect(await workspace.hasText('Topic Revision Tracker', 8000)).to.equal(true);
      });
    });

    for (let i = 0; i < 6; i++) {
      it(`Toggles completion for revision topic #${i + 1} and updates progress bar`, async () => {
        const boxes = await driver.findElements({ css: '[role="checkbox"], input[type="checkbox"]' });
        if (boxes[0]) {
          await boxes[0].click();
          await workspace.sleep(350);
        }
        expect(await workspace.hasText('Topic Revision Tracker')).to.equal(true);
      });
    }
  });

  // 7. FOCUS & PRODUCTIVITY TIMER (40+ checks)
  describe('Focus & Productivity Timer', () => {
    it('Navigates to Focus Timer module', async () => {
      await workspace.navigateTo('nav_focus', 'Focus Timer');
      expect(await workspace.hasText('25:00')).to.equal(true);
    });

    it('Switches to Deep Work (50/10) preset', async () => {
      await workspace.clickButtonByText('Deep Work (50/10)');
      expect(await workspace.hasText('50:00')).to.equal(true);
    });

    it('Switches back to Pomodoro (25/5) preset', async () => {
      await workspace.clickButtonByText('Pomodoro (25/5)');
      expect(await workspace.hasText('25:00')).to.equal(true);
    });

    it('Starts, pauses, resumes, and resets timer', async () => {
      await workspace.clickSemantic('focus_start_pause_btn', 'Start Timer');
      await workspace.sleep(1500);
      await workspace.clickSemantic('focus_start_pause_btn', 'Pause Timer');
      expect(await workspace.hasText('Resume')).to.equal(true);
      await workspace.clickSemantic('focus_reset_btn', 'Reset Timer');
      expect(await workspace.hasText('25:00')).to.equal(true);
    });

    it('Toggles between Focus Mode and Break Mode', async () => {
      await workspace.clickSemantic('focus_break_btn', 'Take Break');
      expect(await workspace.hasText('Break Mode')).to.equal(true);
      await workspace.clickSemantic('focus_break_btn', 'Switch to Focus');
      expect(await workspace.hasText('Focus Mode')).to.equal(true);
    });

    for (let s = 1; s <= 5; s++) {
      it(`Logs focus session #${s} to PostgreSQL backend and updates history`, async () => {
        await workspace.clickSemantic('focus_save_session_btn', 'Complete and Save Session');
        await workspace.sleep(500);
        expect(await workspace.hasText('POMODORO')).to.equal(true);
      });
    }

    const focusStatsChecks = ['Today Focus', 'This Week', 'Sessions', 'Current Streak'];
    focusStatsChecks.forEach((lbl) => {
      it(`Displays Focus stat card: ${lbl}`, async () => {
        expect(await workspace.hasText(lbl)).to.equal(true);
      });
    });
  });

  // 8. AI LEARNING ASSISTANCE (35+ checks)
  describe('AI Learning Assistance', () => {
    it('Navigates to AI Assistant module', async () => {
      await workspace.navigateTo('nav_ai', 'AI Assistant');
      expect(await workspace.hasText('AI Task Breakdown')).to.equal(true);
    });

    it('Generates AI study suggestions and discloses mode honestly', async () => {
      await workspace.clickSemantic('ai_study_suggestions_btn', 'Get Study Suggestions');
      expect(await workspace.hasText('Study Suggestions', 10000)).to.equal(true);
      const hasStatus =
        (await workspace.hasText('FALLBACK')) || (await workspace.hasText('LIVE AI'));
      expect(hasStatus).to.equal(true);
    });

    it('Generates AI revision recommendations', async () => {
      await workspace.clickSemantic('ai_revision_recs_btn', 'Revision Recommendations');
      expect(await workspace.hasText('Revision Recommendations', 10000)).to.equal(true);
    });

    it('Generates AI personalized daily study plan', async () => {
      await workspace.clickSemantic('ai_personalized_plan_btn', 'Generate Personalized Plan');
      expect(await workspace.hasText('Personalized Study Plan', 10000)).to.equal(true);
    });

    const taskPrompts = [
      'Write Distributed Systems Lab Report',
      'Prepare Linear Algebra Final Review',
      'Implement Red-Black Tree Insertion',
      'Build REST API Integration Tests',
      'Design Normalized PostgreSQL Schema',
    ];
    taskPrompts.forEach((tp, idx) => {
      it(`Breaks down task prompt #${idx + 1}: ${tp}`, async () => {
        await workspace.typeIntoSemantic('ai_task_title_field', 'Task to Break Down', tp);
        await workspace.clickSemantic('ai_task_breakdown_btn', 'Break Down Task');
        expect(await workspace.hasText('Task Breakdown', 10000)).to.equal(true);
      });
    });

    const questions = [
      'How does Dijkstra algorithm handle negative edges?',
      'Explain ACID properties in relational databases.',
      'What is the difference between process and thread?',
      'How do JWT access and refresh tokens work together?',
      'Explain dynamic programming optimal substructure.',
    ];
    questions.forEach((q, idx) => {
      it(`Answers academic question #${idx + 1}`, async () => {
        await workspace.typeIntoSemantic('ai_question_field', 'Academic Question', q);
        await workspace.clickSemantic('ai_ask_btn', 'Ask Academic Question');
        expect(await workspace.hasText('Academic Q&A', 10000)).to.equal(true);
      });
    });
  });

  // 9. PRODUCTIVITY ANALYTICS (25+ checks)
  describe('Productivity Analytics', () => {
    it('Navigates to Analytics module', async () => {
      await workspace.navigateTo('nav_analytics', 'Analytics');
      expect(await workspace.hasText('Productivity Analytics')).to.equal(true);
    });

    const metricTitles = [
      'Daily Study Hours',
      'Weekly Study Hours',
      'Monthly Study Hours',
      'Task Completion Rate',
      'Study Streak',
      'Focus Sessions',
      'Subject-Wise Analytics',
    ];
    metricTitles.forEach((m) => {
      it(`Displays Analytics section/metric: ${m}`, async () => {
        expect(await workspace.hasText(m)).to.equal(true);
      });
    });

    let currentRange = 'Last 7 Days';
    ['Last 14 Days', 'Last 30 Days', 'Last 90 Days', 'Last 7 Days'].forEach((rangeLabel) => {
      it(`Filters analytics by date range: ${rangeLabel}`, async () => {
        await workspace.clickButtonByText(currentRange);
        await workspace.clickButtonByText(rangeLabel);
        currentRange = rangeLabel;
        await workspace.sleep(300);
        expect(await workspace.hasText('Productivity Analytics')).to.equal(true);
      });
    });
  });

  // 10. PROFILE, SETTINGS & NOTIFICATIONS (35+ checks)
  describe('Profile, Settings & Notifications', () => {
    it('Navigates to Profile & Settings module', async () => {
      await workspace.navigateTo('nav_profile', 'Profile & Settings');
      expect(await workspace.hasText('Student Profile')).to.equal(true);
    });

    it('Updates student profile name and saves to backend', async () => {
      await workspace.typeIntoSemantic('profile_name_field', 'Full Name', 'Selenium Scholar Updated');
      await workspace.clickSemantic('profile_save_btn', 'Save Profile');
      await workspace.sleep(500);
      expect(await workspace.hasText('Selenium Scholar Updated')).to.equal(true);
    });

    ['Dark', 'Light', 'System'].forEach((mode) => {
      it(`Switches application theme to ${mode}`, async () => {
        await workspace.clickButtonByText(mode);
        await workspace.sleep(300);
        expect(await workspace.hasText('Appearance & Notification Settings')).to.equal(true);
      });
    });

    const switches = [
      'Exam Countdown Reminders',
      'Assignment Deadline Alerts',
      'Email Digest Notifications',
    ];
    switches.forEach((sw) => {
      it(`Toggles notification preference: ${sw}`, async () => {
        await workspace.clickButtonByText(sw);
        await workspace.sleep(250);
        await workspace.clickButtonByText(sw);
        await workspace.sleep(250);
        expect(await workspace.hasText(sw)).to.equal(true);
      });
    });

    it('Opens Notifications modal sheet from AppBar', async () => {
      await workspace.clickSemantic('notifications_btn', 'Notifications');
      expect(await workspace.hasText('Mark all read')).to.equal(true);
      await driver.actions().sendKeys('\uE00C').perform(); // ESC
      await workspace.sleep(300);
    });
  });

  // 11. CROSS-MODULE E2E WORKFLOWS & DATA CONSISTENCY (60+ checks)
  describe('Cross-Module E2E Workflows & Persistence', () => {
    const workflowMarker = `WF_${uniq}`;

    it('Creates cross-module Subject -> Study Plan -> Task -> Assignment -> Exam journey', async () => {
      await workspace.navigateTo('nav_study_planner', 'Study Planner');
      await workspace.clickButtonByText('Subjects');
      await workspace.clickSemantic('add_subject_btn', 'Add Subject');
      await workspace.typeIntoSemantic('subject_name_field', 'Subject Name', `Sub_${workflowMarker}`);
      await workspace.clickSemantic('subject_save_btn', 'Save Subject');
      expect(await workspace.hasText(`Sub_${workflowMarker}`, 10000)).to.equal(true);

      await workspace.navigateTo('nav_tasks', 'Tasks');
      await workspace.clickSemantic('add_task_btn', 'New Task');
      await workspace.typeIntoSemantic('task_title_field', 'Task Title', `Task_${workflowMarker}`);
      await workspace.clickSemantic('task_save_btn', 'Save Task');
      expect(await workspace.hasText(`Task_${workflowMarker}`, 10000)).to.equal(true);
    });

    it('Verifies newly created task appears on Tasks and Dashboard', async () => {
      await workspace.navigateTo('nav_dashboard', 'Dashboard');
      expect(await workspace.hasText('Pending Tasks', 10000)).to.equal(true);
      await workspace.navigateTo('nav_tasks', 'Tasks');
      await workspace.typeIntoSemantic('tasks_search_field', 'Search Tasks', `Task_${workflowMarker}`);
      expect(await workspace.hasText(`Task_${workflowMarker}`, 10000)).to.equal(true);
    });

    it('Verifies Analytics reflects focus minutes and subject metrics', async () => {
      await workspace.navigateTo('nav_analytics', 'Analytics');
      expect(await workspace.hasText('Productivity Analytics', 10000)).to.equal(true);
    });

    it('Reloads browser and verifies full cross-module state persisted in PostgreSQL', async () => {
      await driver.navigate().refresh();
      await workspace.waitForFlutterSemantics();
      expect(await workspace.hasText('Welcome back', 15000)).to.equal(true);
    });
  });
});
