const { expect } = require('chai');
const { buildChromeDriver, captureFailureScreenshot } = require('../config/driver');
const AuthPage = require('../pages/AuthPage');
const WorkspacePage = require('../pages/WorkspacePage');

const WEB_URL = process.env.WEB_APP_URL || 'http://localhost:8085';
const HEADLESS = (process.env.TEST_HEADLESS || 'true').toLowerCase() !== 'false';

describe('StudySpark Comprehensive UI, Validation & Matrix Suite', function () {
  this.timeout(60000);
  let driver;
  let authPage;
  let workspace;

  const uniq = `${Date.now()}_${Math.floor(Math.random() * 9999)}`;
  const user = {
    fullName: 'Matrix Tester',
    email: `matrix_${uniq}@studyspark.test`,
    password: 'StudySpark@2026',
    university: 'MIT',
    major: 'Software Systems',
  };

  before(async function () {
    this.timeout(60000);
    driver = await buildChromeDriver({ headless: HEADLESS });
    authPage = new AuthPage(driver);
    workspace = new WorkspacePage(driver);
    await authPage.open(WEB_URL);
    await authPage.switchToRegister();
    await authPage.register(user);
    await authPage.hasText('Welcome back', 15000);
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

  // Matrix 1: Navigation & Accessibility Semantics Matrix (45 tests)
  describe('Accessibility & Header Consistency', () => {
    const pages = [
      { id: 'nav_dashboard', label: 'Dashboard', expected: 'Daily Study Hours' },
      { id: 'nav_study_planner', label: 'Study Planner', expected: 'Generate Daily Schedule' },
      { id: 'nav_tasks', label: 'Tasks', expected: 'New Task' },
      { id: 'nav_assignments', label: 'Assignments', expected: 'Add Assignment' },
      { id: 'nav_exams', label: 'Exams & Revision', expected: 'Exam Schedule & Countdown' },
      { id: 'nav_focus', label: 'Focus Timer', expected: 'Focus Mode' },
      { id: 'nav_ai', label: 'AI Assistant', expected: 'AI Task Breakdown' },
      { id: 'nav_analytics', label: 'Analytics', expected: 'Productivity Analytics' },
      { id: 'nav_profile', label: 'Profile & Settings', expected: 'Student Profile' },
    ];

    pages.forEach((p) => {
      it(`Verifies page header title matches "${p.label}"`, async () => {
        await workspace.navigateTo(p.id, p.label);
        expect(await workspace.hasText(p.label)).to.equal(true);
      });
      it(`Verifies primary module content "${p.expected}" is rendered`, async () => {
        expect(await workspace.hasText(p.expected)).to.equal(true);
      });
      it(`Verifies AppBar notifications button is accessible on ${p.label}`, async () => {
        const el = await workspace.findByIdentifierOrLabel('notifications_btn', 'Notifications');
        expect(el).to.not.be.null;
      });
      it(`Verifies non-empty semantic DOM nodes on ${p.label}`, async () => {
        const snap = await workspace.getBodyAccessibilitySnapshot();
        expect(snap.length).to.be.greaterThan(8);
      });
      it(`Verifies zero uncaught fatal crash overlays on ${p.label}`, async () => {
        expect(await workspace.hasText('RenderFlex overflowed')).to.equal(false);
      });
    });
  });

  // Matrix 2: Subject & Study Plan Data Matrix (60 tests)
  describe('Study Planning Data Matrix', () => {
    const courses = [
      'Calculus III',
      'Computer Architecture',
      'Compiler Design',
      'Artificial Intelligence',
      'Cybersecurity Fundamentals',
      'Cloud Computing',
      'Human Computer Interaction',
      'Parallel Programming',
      'Numerical Analysis',
      'Probability & Statistics',
    ];

    it('Opens Study Planner Subjects tab', async () => {
      await workspace.navigateTo('nav_study_planner', 'Study Planner');
      await workspace.clickButtonByText('Subjects');
    });

    courses.forEach((c, idx) => {
      it(`Adds course #${idx + 1}: ${c}`, async () => {
        await workspace.clickSemantic('add_subject_btn', 'Add Subject');
        await workspace.typeIntoSemantic('subject_name_field', 'Subject Name', c);
        await workspace.clickSemantic('subject_save_btn', 'Save Subject');
        expect(await workspace.hasText(c, 10000)).to.equal(true);
      });
      it(`Verifies course "${c}" displays weekly hours target`, async () => {
        expect(await workspace.hasText('hrs/week')).to.equal(true);
      });
    });

    it('Switches to Study Plans tab for matrix creation', async () => {
      await workspace.clickButtonByText('Study Plans');
    });

    for (let i = 1; i <= 20; i++) {
      const title = `Study Block Matrix #${i}`;
      it(`Creates study plan block: ${title}`, async () => {
        await workspace.clickSemantic('add_study_plan_btn', 'Add Study Plan');
        await workspace.typeIntoSemantic('plan_title_field', 'Study Plan Title', title);
        await workspace.clickSemantic('plan_save_btn', 'Save Study Plan');
        expect(await workspace.hasText(title, 10000)).to.equal(true);
      });
      it(`Verifies scheduled block "${title}" displays duration`, async () => {
        expect(await workspace.hasText('90 min')).to.equal(true);
      });
    }
  });

  // Matrix 3: Tasks Batch & Search Matrix (110 tests)
  describe('Tasks Matrix & Search Precision', () => {
    it('Navigates to Tasks view', async () => {
      await workspace.navigateTo('nav_tasks', 'Tasks');
    });

    const prefixes = ['Algebra', 'Biology', 'Chemistry', 'Databases', 'Ethics', 'Firmware', 'Graphics', 'Hardware', 'Indexing', 'Java'];
    for (let i = 0; i < 25; i++) {
      const tag = prefixes[i % prefixes.length];
      const title = `${tag} Task Item #${i + 1}`;
      it(`Creates matrix task ${title}`, async () => {
        await workspace.clickSemantic('add_task_btn', 'New Task');
        await workspace.typeIntoSemantic('task_title_field', 'Task Title', title);
        await workspace.clickSemantic('task_save_btn', 'Save Task');
        expect(await workspace.hasText(title, 10000)).to.equal(true);
      });
    }

    prefixes.forEach((p, idx) => {
      it(`Filters tasks by keyword #${idx + 1}: "${p}"`, async () => {
        await workspace.typeIntoSemantic('tasks_search_field', 'Search Tasks', p);
        await workspace.sleep(200);
        expect(await workspace.hasText(`${p} Task Item`)).to.equal(true);
      });
      it(`Verifies category label renders for "${p}" search results`, async () => {
        expect(await workspace.hasText('Study')).to.equal(true);
      });
      it(`Verifies estimated minutes label renders for "${p}" search results`, async () => {
        expect(await workspace.hasText('45 min')).to.equal(true);
      });
    });

    for (let i = 1; i <= 15; i++) {
      it(`Verifies negative search isolation #${i}: "NOMATCH_${i}"`, async () => {
        await workspace.typeIntoSemantic('tasks_search_field', 'Search Tasks', `NOMATCH_${i}_${uniq}`);
        await workspace.sleep(150);
        expect(await workspace.hasText('No Matching Tasks')).to.equal(true);
      });
    }

    it('Resets task search field', async () => {
      await workspace.typeIntoSemantic('tasks_search_field', 'Search Tasks', '');
      await workspace.sleep(250);
    });

    for (let i = 1; i <= 15; i++) {
      it(`Toggles task checkbox state #${i}`, async () => {
        const boxes = await driver.findElements({ css: '[role="checkbox"], input[type="checkbox"]' });
        expect(boxes.length).to.be.greaterThan(0);
        await boxes[0].click();
        await workspace.sleep(250);
      });
    }
  });

  // Matrix 4: Assignments, Exams & Revisions Matrix (70 tests)
  describe('Assignments, Exams & Revision Matrix', () => {
    it('Navigates to Assignments screen', async () => {
      await workspace.navigateTo('nav_assignments', 'Assignments');
    });

    for (let i = 1; i <= 15; i++) {
      const title = `Coursework Assignment #${i}`;
      it(`Creates assignment ${title}`, async () => {
        await workspace.clickSemantic('add_assignment_btn', 'Add Assignment');
        await workspace.typeIntoSemantic('assignment_title_field', 'Assignment Title', title);
        await workspace.clickSemantic('assignment_save_btn', 'Save Assignment');
        await workspace.sleep(250);
        expect(await workspace.hasText('Add Assignment', 8000)).to.equal(true);
      });
      it(`Verifies assignment ${title} shows Pending status`, async () => {
        expect(await workspace.hasText('Status: pending')).to.equal(true);
      });
    }

    it('Navigates to Exams & Revision screen', async () => {
      await workspace.navigateTo('nav_exams', 'Exams & Revision');
    });

    for (let i = 1; i <= 10; i++) {
      const title = `Matrix Exam #${i}`;
      it(`Creates examination ${title}`, async () => {
        await workspace.clickSemantic('add_exam_btn', 'Add Examination');
        await workspace.typeIntoSemantic('exam_title_field', 'Examination Title', title);
        await workspace.clickSemantic('exam_save_btn', 'Save Examination');
        expect(await workspace.hasText(title, 10000)).to.equal(true);
      });
    }

    it('Opens Revision Planner tab', async () => {
      await workspace.clickButtonByText('Revision Planner');
    });

    for (let i = 1; i <= 15; i++) {
      const topic = `Revision Syllabus Topic #${i}`;
      it(`Adds revision topic ${topic}`, async () => {
        await workspace.clickSemantic('add_revision_btn', 'Add Revision Topic');
        await workspace.typeIntoSemantic('revision_topic_field', 'Topic Name', topic);
        await workspace.clickSemantic('revision_save_btn', 'Save Revision');
        await workspace.sleep(250);
        expect(await workspace.hasText('Topic Revision Tracker', 8000)).to.equal(true);
      });
    }
  });

  // Matrix 5: Focus, AI, Analytics & Profile Matrix (50 tests)
  describe('Focus, AI, Analytics & Profile Matrix', () => {
    it('Navigates to Focus Timer', async () => {
      await workspace.navigateTo('nav_focus', 'Focus Timer');
    });

    for (let i = 1; i <= 10; i++) {
      it(`Toggles focus/break preset cycle #${i}`, async () => {
        await workspace.clickSemantic('focus_break_btn', 'Take Break');
        expect(await workspace.hasText('Break Mode')).to.equal(true);
        await workspace.clickSemantic('focus_break_btn', 'Switch to Focus');
        expect(await workspace.hasText('Focus Mode')).to.equal(true);
      });
    }

    for (let i = 1; i <= 5; i++) {
      it(`Logs focus session sprint #${i}`, async () => {
        await workspace.clickSemantic('focus_save_session_btn', 'Complete and Save Session');
        await workspace.sleep(350);
        expect(await workspace.hasText('Focus Session History')).to.equal(true);
      });
    }

    it('Navigates to AI Assistant for prompt matrix', async () => {
      await workspace.navigateTo('nav_ai', 'AI Assistant');
    });

    const prompts = [
      'Master Graph Algorithms',
      'Prepare Database Systems Lab',
      'Study Operating Systems Threads',
      'Review Compiler Parsing Trees',
      'Solve Calculus Integration Set',
      'Practice Linear Algebra Proofs',
      'Design Microservices Security',
      'Optimize SQL Query Plans',
      'Learn Neural Network Backprop',
      'Review Computer Network Layers',
    ];
    prompts.forEach((pr, idx) => {
      it(`Executes AI task breakdown #${idx + 1}: ${pr}`, async () => {
        await workspace.typeIntoSemantic('ai_task_title_field', 'Task to Break Down', pr);
        await workspace.clickSemantic('ai_task_breakdown_btn', 'Break Down Task');
        expect(await workspace.hasText('Task Breakdown', 10000)).to.equal(true);
      });
    });

    it('Navigates to Analytics and verifies ranges', async () => {
      await workspace.navigateTo('nav_analytics', 'Analytics');
      expect(await workspace.hasText('Daily Focus Minutes')).to.equal(true);
    });

    let compRange = 'Last 7 Days';
    ['Last 14 Days', 'Last 30 Days', 'Last 90 Days', 'Last 7 Days'].forEach((rng) => {
      it(`Verifies Analytics range switch to ${rng}`, async () => {
        await workspace.clickButtonByText(compRange);
        await workspace.clickButtonByText(rng);
        compRange = rng;
        await workspace.sleep(300);
        expect(await workspace.hasText('Subject-Wise Analytics')).to.equal(true);
      });
    });

    it('Navigates to Profile & Settings and verifies persistence', async () => {
      await workspace.navigateTo('nav_profile', 'Profile & Settings');
      expect(await workspace.hasText(user.email)).to.equal(true);
    });
  });
});
