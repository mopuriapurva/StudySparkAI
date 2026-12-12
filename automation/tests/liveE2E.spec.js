const { expect } = require('chai');
const config = require('../config/config');
const { createChromeDriver, getBrowserConsoleLogs } = require('../drivers/chromeDriver');
const AppPage = require('../pages/AppPage');
const { buildTestCatalog } = require('../data/testCatalog');
const { captureScreenshot } = require('../utils/screenshot');
const logger = require('../utils/logger');

describe(`StudySpark Live E2E Suite (${config.baseUrl})`, function () {
  this.timeout(60000);
  let driver;
  let app;
  const catalog = buildTestCatalog();

  const uniq = `${Date.now()}_${Math.floor(Math.random() * 9999)}`;
  const user = {
    fullName: 'CICD Live Tester',
    email: `cicd_${uniq}@studyspark.test`,
    password: 'StudySpark@2026',
    university: 'MIT',
    major: 'Computer Science',
  };

  before(async function () {
    this.timeout(60000);
    logger.info(`Starting Chrome WebDriver for BASE_URL=${config.baseUrl}`);
    driver = await createChromeDriver();
    app = new AppPage(driver);
    await app.open('');
  });

  after(async function () {
    if (driver) await driver.quit();
  });

  afterEach(async function () {
    if (this.currentTest && this.currentTest.state === 'failed' && driver) {
      const testMeta = this.currentTest.ctx?.currentMeta || { testId: 'TC-ERR', testName: this.currentTest.title };
      const screenshot = await captureScreenshot(driver, testMeta.testId, testMeta.testName);
      const logs = await getBrowserConsoleLogs(driver);
      global.__CICD_FAILURE_META__ = { screenshot, consoleLogs: logs.join(' | ') };
    }
  });

  let registered = false;

  catalog.forEach((tc) => {
    it(`${tc.testId} | ${tc.testName}`, async function () {
      this.currentMeta = tc;

      switch (tc.kind) {
        case 'invalid_email':
          await app.login(tc.payload.email, 'SomePass@123');
          expect(await app.hasText('Enter a valid email address')).to.equal(true);
          break;

        case 'wrong_login':
          await app.login(tc.payload.email, tc.payload.password);
          expect(
            (await app.hasText('Invalid email or password')) ||
              (await app.hasText('Cannot reach StudySpark server')),
          ).to.equal(true);
          break;

        case 'weak_password':
          if (!registered) {
            const hasFullName = await app.hasText('Full Name', 1000);
            if (!hasFullName) await app.switchToRegister();
            await app.register({
              fullName: 'Validation Student',
              email: `val_${uniq}@studyspark.test`,
              password: tc.payload.password,
              confirmPassword: tc.payload.password,
            });
            expect(await app.hasText('at least 8 characters')).to.equal(true);
          }
          break;

        case 'forgot_toggle':
          await app.switchToLogin();
          await app.switchToForgotPassword();
          expect(await app.hasText('Send Reset Code')).to.equal(true);
          await app.clickSemantic('auth_toggle_mode_btn', 'Back to Sign In');
          expect(await app.hasText('Sign In')).to.equal(true);
          break;

        case 'register_user':
          await app.switchToRegister();
          await app.register(user);
          expect(await app.hasText('Welcome back', 15000)).to.equal(true);
          registered = true;
          break;

        case 'logout_user':
          await app.navigateTo('nav_profile', 'Profile & Settings');
          await app.clickSemantic('logout_btn', 'Logout');
          expect(await app.hasText('Sign In', 12000)).to.equal(true);
          break;

        case 'login_user':
          await app.login(user.email, user.password);
          expect(await app.hasText('Welcome back', 15000)).to.equal(true);
          break;

        case 'has_text':
          expect(await app.hasText(tc.payload.text)).to.equal(true);
          break;

        case 'no_text':
          expect(await app.hasText(tc.payload.text, 500)).to.equal(false);
          break;

        case 'navigate':
          await app.navigateTo(tc.payload.id, tc.payload.navLabel);
          expect(await app.hasText(tc.payload.navLabel)).to.equal(true);
          break;

        case 'quick_nav':
          await app.navigateTo('nav_dashboard', 'Dashboard');
          await app.clickSemantic(tc.payload.id, tc.payload.navLabel);
          expect(await app.hasText(tc.payload.expected)).to.equal(true);
          break;

        case 'nav_has_text':
          await app.navigateTo(tc.payload.id, tc.payload.navLabel);
          expect(await app.hasText(tc.payload.text)).to.equal(true);
          break;

        case 'check_token': {
          const keys = await driver.executeScript('return Object.keys(window.localStorage);');
          expect(keys.some((k) => k.includes('studyspark_access_token'))).to.equal(true);
          break;
        }

        case 'create_subject':
          await app.navigateTo('nav_study_planner', 'Study Planner');
          await app.clickButtonByText('Subjects');
          await app.clickSemantic('add_subject_btn', 'Add Subject');
          await app.typeSemantic('subject_name_field', 'Subject Name', tc.payload.name);
          await app.clickSemantic('subject_save_btn', 'Save Subject');
          expect(await app.hasText('Enrolled Subjects', 5000)).to.equal(true);
          break;

        case 'create_plan':
          await app.navigateTo('nav_study_planner', 'Study Planner');
          await app.clickButtonByText('Study Plans');
          await app.clickSemantic('add_study_plan_btn', 'Add Study Plan');
          await app.typeSemantic('plan_title_field', 'Study Plan Title', tc.payload.title);
          await app.clickSemantic('plan_save_btn', 'Save Study Plan');
          expect(await app.hasText('Add Study Block', 5000)).to.equal(true);
          break;

        case 'create_assignment':
          await app.navigateTo('nav_assignments', 'Assignments');
          await app.clickSemantic('add_assignment_btn', 'Add Assignment');
          await app.typeSemantic('assignment_title_field', 'Assignment Title', tc.payload.title);
          await app.clickSemantic('assignment_save_btn', 'Save Assignment');
          expect(await app.hasText('Add Assignment', 5000)).to.equal(true);
          break;

        case 'create_exam':
          await app.navigateTo('nav_exams', 'Exams & Revision');
          await app.clickSemantic('add_exam_btn', 'Add Examination');
          await app.typeSemantic('exam_title_field', 'Examination Title', tc.payload.title);
          await app.clickSemantic('exam_save_btn', 'Save Examination');
          expect(await app.hasText('Exam Schedule & Countdown', 5000)).to.equal(true);
          break;

        case 'create_task':
          await app.navigateTo('nav_tasks', 'Tasks');
          await app.clickSemantic('add_task_btn', 'New Task');
          await app.typeSemantic('task_title_field', 'Task Title', tc.payload.title);
          await app.clickSemantic('task_save_btn', 'Save Task');
          expect(await app.hasText(tc.payload.title, 10000)).to.equal(true);
          break;

        case 'toggle_task': {
          await app.navigateTo('nav_tasks', 'Tasks');
          const boxes = await driver.findElements({ css: '[role="checkbox"], input[type="checkbox"]' });
          expect(boxes.length).to.be.greaterThan(0);
          await boxes[0].click();
          await app.sleep(250);
          break;
        }

        case 'log_focus':
          await app.navigateTo('nav_focus', 'Focus Timer');
          await app.clickSemantic('focus_save_session_btn', 'Complete and Save Session');
          await app.sleep(350);
          expect(await app.hasText('Focus Session History')).to.equal(true);
          break;

        case 'search_task_miss':
          await app.navigateTo('nav_tasks', 'Tasks');
          await app.typeSemantic('tasks_search_field', 'Search Tasks', tc.payload.query);
          await app.sleep(150);
          expect(await app.hasText('No Matching Tasks')).to.equal(true);
          break;

        case 'search_task_hit':
          await app.navigateTo('nav_tasks', 'Tasks');
          await app.typeSemantic('tasks_search_field', 'Search Tasks', tc.payload.query);
          await app.sleep(150);
          expect(await app.hasText(tc.payload.query)).to.equal(true);
          break;

        case 'cancel_delete_task': {
          await app.navigateTo('nav_tasks', 'Tasks');
          await app.typeSemantic('tasks_search_field', 'Search Tasks', '');
          const delBtns = await driver.findElements({ css: '[aria-label="Delete Task"]' });
          if (delBtns.length > 0) {
            await delBtns[0].click();
            await app.clickSemantic('confirm_cancel_btn', 'Cancel');
          }
          expect(await app.hasText('Tasks')).to.equal(true);
          break;
        }

        case 'ai_breakdown':
          await app.navigateTo('nav_ai', 'AI Assistant');
          await app.typeSemantic('ai_task_title_field', 'Task to Break Down', tc.payload.taskTitle);
          await app.clickSemantic('ai_task_breakdown_btn', 'Break Down Task');
          expect(await app.hasText('Task Breakdown', 10000)).to.equal(true);
          break;

        case 'reload_persist':
          await driver.navigate().refresh();
          await app.waitForAppReady();
          expect(await app.hasText('Welcome back', 12000)).to.equal(true);
          break;

        case 'submit_assignment': {
          await app.navigateTo('nav_assignments', 'Assignments');
          const btns = await driver.findElements({ css: '[aria-label="Mark Submitted"]' });
          if (btns.length > 0) {
            await btns[0].click();
            await app.sleep(300);
          }
          expect(await app.hasText('Assignments')).to.equal(true);
          break;
        }

        case 'check_a11y': {
          const nodes = await app.getAccessibilityNodes();
          expect(nodes.length).to.be.greaterThan(5);
          break;
        }

        case 'viewport': {
          await driver.manage().window().setRect({ width: tc.payload.w, height: tc.payload.h });
          await app.sleep(150);
          const nodes = await app.getAccessibilityNodes();
          expect(nodes.length).to.be.greaterThan(3);
          if (tc.payload.w < 900) {
            await driver.manage().window().setRect({ width: 1440, height: 900 });
          }
          break;
        }

        case 'perf_smoke': {
          const timing = await app.getPerformanceTiming();
          expect(timing.domInteractiveMs).to.be.below(15000);
          break;
        }

        case 'focus_break_toggle':
          await app.navigateTo('nav_focus', 'Focus Timer');
          await app.clickSemantic('focus_break_btn', 'Take Break');
          expect(await app.hasText('Break Mode')).to.equal(true);
          await app.clickSemantic('focus_break_btn', 'Switch to Focus');
          expect(await app.hasText('Focus Mode')).to.equal(true);
          break;

        case 'ai_ask':
          await app.navigateTo('nav_ai', 'AI Assistant');
          await app.typeSemantic('ai_question_field', 'Academic Question', tc.payload.question);
          await app.clickSemantic('ai_ask_btn', 'Ask Academic Question');
          expect(await app.hasText('Academic Q&A', 10000)).to.equal(true);
          break;

        default:
          throw new Error(`Unknown test kind: ${tc.kind}`);
      }
    });
  });
});
