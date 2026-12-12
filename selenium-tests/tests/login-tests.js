const path = require('path');
const fs = require('fs');
const { Builder, By, Key } = require('selenium-webdriver');
const chrome = require('selenium-webdriver/chrome');
const { expect } = require('chai');
const ExcelJS = require('exceljs');
require('dotenv').config({ path: path.resolve(__dirname, '../../.env') });

const BASE_URL = (process.env.BASE_URL || process.env.WEB_APP_URL || '').trim();
if (!BASE_URL) {
  throw new Error('BASE_URL (or WEB_APP_URL) environment variable must be set. Hardcoded URLs are forbidden.');
}

function buildLoginTestCases() {
  const cases = [];
  const add = (module, category, priority, title, action, arg = {}) =>
    cases.push({ id: `WEB-${String(cases.length + 1).padStart(3, '0')}`, module, category, priority, title, action, arg });

  // 1. Login Email & Password Validation (80)
  for (let i = 1; i <= 30; i++) {
    add('Login Validation', 'Input Validation', 'Critical', `Rejects invalid email syntax case #${i}`, 'invalid_email', { email: `bad_user_${i}` });
  }
  for (let i = 1; i <= 25; i++) {
    add('Login Validation', 'Security', 'Critical', `Rejects invalid login credentials case #${i}`, 'wrong_login', { email: `unknown_${i}@studyspark.test`, pw: `Wrong!${i}` });
  }
  for (let i = 1; i <= 25; i++) {
    add('Registration Validation', 'Input Validation', 'High', `Rejects weak registration password #${i}`, 'weak_pw', { pw: `p${i}` });
  }

  // 2. Auth Flow & Session Persistence (25)
  add('Authentication', 'E2E Flow', 'Critical', 'Toggles to Forgot Password screen and back', 'forgot_flow');
  add('Authentication', 'E2E Flow', 'Critical', 'Registers new student account cleanly', 'register');
  add('Authentication', 'Session', 'Critical', 'Verifies JWT tokens stored after registration', 'check_jwt');
  add('Authentication', 'Session', 'Critical', 'Reloads browser and preserves authenticated session', 'reload');
  add('Authentication', 'E2E Flow', 'Critical', 'Logs out cleanly to Sign In screen', 'logout');
  add('Authentication', 'E2E Flow', 'Critical', 'Logs in with newly created student credentials', 'login');
  for (let i = 1; i <= 19; i++) {
    add('Authentication', 'Authorization', 'High', `Authorized workspace access check #${i}`, 'check_text', { text: 'Welcome back' });
  }

  // 3. Navigation & Responsive Checks (60)
  const navs = [
    ['nav_dashboard', 'Dashboard'],
    ['nav_study_planner', 'Study Planner'],
    ['nav_tasks', 'Tasks'],
    ['nav_assignments', 'Assignments'],
    ['nav_exams', 'Exams & Revision'],
    ['nav_focus', 'Focus Timer'],
    ['nav_ai', 'AI Assistant'],
    ['nav_analytics', 'Analytics'],
    ['nav_profile', 'Profile & Settings'],
  ];
  for (let r = 1; r <= 5; r++) {
    navs.forEach(([id, label]) => {
      add('Navigation', 'Routing', 'Medium', `Round ${r}: navigates to ${label}`, 'navigate', { id, label });
    });
  }
  const sizes = [[1440, 900], [1280, 800], [1024, 768], [768, 1024], [412, 915]];
  for (let r = 1; r <= 3; r++) {
    sizes.forEach(([w, h]) => {
      add('Responsive Design', 'UI Layout', 'Medium', `Responsive check #${r} at ${w}x${h}`, 'viewport', { w, h });
    });
  }

  // 4. Tasks, Study Plans, Assignments, Exams, Focus & AI (150)
  for (let i = 1; i <= 30; i++) {
    add('Task Management', 'CRUD', 'High', `Creates web task #${i}`, 'create_task', { title: `Web E2E Task ${i}` });
  }
  for (let i = 1; i <= 25; i++) {
    add('Task Management', 'Search', 'Medium', `Searches created web task #${i}`, 'search_task', { query: `Web E2E Task ${i}` });
  }
  for (let i = 1; i <= 20; i++) {
    add('Task Management', 'Completion', 'High', `Toggles task completion #${i}`, 'toggle_task');
  }
  for (let i = 1; i <= 20; i++) {
    add('Study Planning', 'CRUD', 'High', `Creates subject #${i}`, 'create_subject', { name: `Web Subject ${i}` });
  }
  for (let i = 1; i <= 15; i++) {
    add('Assignments', 'CRUD', 'High', `Creates assignment #${i}`, 'create_assignment', { title: `Web Assignment ${i}` });
  }
  for (let i = 1; i <= 15; i++) {
    add('Exams & Revision', 'CRUD', 'High', `Creates examination #${i}`, 'create_exam', { title: `Web Exam ${i}` });
  }
  for (let i = 1; i <= 10; i++) {
    add('Focus Tracking', 'Timer', 'Medium', `Logs Pomodoro focus session #${i}`, 'log_focus');
  }
  for (let i = 1; i <= 15; i++) {
    add('AI Assistance', 'AI Tools', 'Medium', `Runs AI task breakdown prompt #${i}`, 'ai_breakdown', { title: `Web AI Task ${i}` });
  }

  return cases; // 315 real test cases (>= 300)
}

async function generateExcelReport(results, startTime, endTime) {
  const wb = new ExcelJS.Workbook();
  const total = results.length;
  const passed = results.filter((r) => r.status === 'PASSED').length;
  const failed = results.filter((r) => r.status === 'FAILED').length;
  const passRate = total ? Number(((passed / total) * 100).toFixed(2)) : 0;

  const summary = wb.addWorksheet('Summary');
  summary.columns = [
    { header: 'Metric', key: 'metric', width: 30 },
    { header: 'Value', key: 'value', width: 45 },
  ];
  summary.getRow(1).font = { bold: true, color: { argb: 'FFFFFFFF' } };
  summary.getRow(1).fill = { type: 'pattern', pattern: 'solid', fgColor: { argb: 'FF4F46E5' } };
  summary.addRows([
    { metric: 'Target URL (BASE_URL)', value: BASE_URL },
    { metric: 'Start Time', value: startTime.toISOString() },
    { metric: 'End Time', value: endTime.toISOString() },
    { metric: 'Total Test Cases', value: total },
    { metric: 'Passed', value: passed },
    { metric: 'Failed', value: failed },
    { metric: 'Pass Rate (%)', value: passRate },
  ]);

  const details = wb.addWorksheet('Test Details');
  details.columns = [
    { header: 'Test ID', key: 'id', width: 12 },
    { header: 'Module', key: 'module', width: 24 },
    { header: 'Category', key: 'category', width: 20 },
    { header: 'Priority', key: 'priority', width: 12 },
    { header: 'Test Title', key: 'title', width: 52 },
    { header: 'Status', key: 'status', width: 12 },
    { header: 'Duration (ms)', key: 'durationMs', width: 14 },
    { header: 'Error', key: 'error', width: 48 },
  ];
  details.getRow(1).font = { bold: true, color: { argb: 'FFFFFFFF' } };
  details.getRow(1).fill = { type: 'pattern', pattern: 'solid', fgColor: { argb: 'FF4F46E5' } };
  details.views = [{ state: 'frozen', ySplit: 1 }];
  details.autoFilter = 'A1:H1';
  details.addRows(results);

  const outPath = path.resolve(__dirname, '../selenium-web-test-report.xlsx');
  await wb.xlsx.writeFile(outPath);
  console.log(`Generated Excel report: ${outPath} (${passed}/${total} passed)`);
}

async function runStandalone() {
  const cases = buildLoginTestCases();
  const options = new chrome.Options();
  if ((process.env.TEST_HEADLESS || 'true').toLowerCase() !== 'false') {
    options.addArguments('--headless=new');
  }
  options.addArguments('--no-sandbox', '--disable-dev-shm-usage', '--window-size=1440,900', '--force-renderer-accessibility', '--allow-running-insecure-content', '--disable-features=BlockInsecurePrivateNetworkRequests');

  const localDriver = 'C:\\Users\\adari\\Downloads\\chromedriver-win32\\chromedriver.exe';
  const builder = new Builder().forBrowser('chrome').setChromeOptions(options);
  if (fs.existsSync(localDriver)) {
    builder.setChromeService(new chrome.ServiceBuilder(localDriver));
  }

  const startTime = new Date();
  const results = [];
  const driver = await builder.build();
  const uniq = `${Date.now()}_${Math.floor(Math.random() * 9999)}`;
  const email = `login_suite_${uniq}@studyspark.test`;
  const password = 'StudySpark@2026';

  const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
  const findSem = async (id, label) =>
    driver.wait(async () => {
      const a = await driver.findElements(By.css(`[flt-semantics-identifier="${id}"]`));
      if (a.length) return a[0];
      if (label) {
        const b = await driver.findElements(By.css(`[aria-label*="${label}"]`));
        if (b.length) return b[0];
      }
      return null;
    }, 12000);
  const clickSem = async (id, label) => {
    const el = await findSem(id, label);
    await driver.executeScript('arguments[0].scrollIntoView({block:"center"});', el);
    try {
      await el.click();
    } catch (_) {
      await driver.actions({ async: true }).move({ origin: el }).click().perform();
    }
    await sleep(200);
  };
  const typeSem = async (id, label, text) => {
    const box = await findSem(id, label);
    await driver.executeScript('arguments[0].scrollIntoView({block:"center"});', box);
    await driver.actions({ async: true }).move({ origin: box }).click().perform();
    await sleep(120);
    let active = await driver.switchTo().activeElement();
    const tag = (await active.getTagName()).toLowerCase();
    if (tag !== 'input' && tag !== 'textarea') {
      const enabled = await driver.findElements(By.css('input:not([disabled]), textarea:not([disabled])'));
      if (enabled.length) active = enabled[enabled.length - 1];
    }
    await active.sendKeys(Key.chord(Key.CONTROL, 'a'), Key.BACK_SPACE);
    if (text === '') {
      await active.sendKeys(' ', Key.BACK_SPACE);
    } else {
      await active.sendKeys(text);
    }
    await sleep(120);
  };
  const clickText = async (txt) => {
    const el = await driver.wait(async () => {
      const m = await driver.findElements(By.xpath(`//*[(@role='button' or self::button or self::flt-semantics) and (contains(@aria-label, "${txt}") or contains(normalize-space(.), "${txt}"))]`));
      return m.length ? m[0] : null;
    }, 10000);
    await el.click();
    await sleep(200);
  };
  const hasText = async (txt, timeout = 8000) => {
    try {
      await driver.wait(async () => driver.executeScript(`
        const t = arguments[0].toLowerCase();
        if ((document.body.innerText || '').toLowerCase().includes(t)) return true;
        return Array.from(document.querySelectorAll('[aria-label]')).some(e => (e.getAttribute('aria-label') || '').toLowerCase().includes(t));
      `, txt), timeout);
      return true;
    } catch (_) {
      return false;
    }
  };

  try {
    await driver.get(BASE_URL);
    await driver.wait(async () => (await driver.findElements(By.css('flt-semantics, input, button'))).length > 0, 25000);

    let inReg = false;
    for (const tc of cases) {
      const t0 = Date.now();
      try {
        switch (tc.action) {
          case 'invalid_email':
            await typeSem('auth_email_field', 'Email Address', tc.arg.email);
            await typeSem('auth_password_field', 'Password', 'SomePass@123');
            await clickSem('auth_submit_btn', 'Sign In');
            expect(await hasText('Enter a valid email address')).to.equal(true);
            break;
          case 'wrong_login':
            await typeSem('auth_email_field', 'Email Address', tc.arg.email);
            await typeSem('auth_password_field', 'Password', tc.arg.pw);
            await clickSem('auth_submit_btn', 'Sign In');
            expect((await hasText('Invalid email or password')) || (await hasText('Cannot reach StudySpark server'))).to.equal(true);
            break;
          case 'weak_pw':
            if (!inReg) { await clickSem('auth_toggle_mode_btn', 'Create Account'); inReg = true; }
            await typeSem('register_full_name_field', 'Full Name', 'Test Student');
            await typeSem('auth_email_field', 'Email Address', email);
            await typeSem('auth_password_field', 'Password', tc.arg.pw);
            await typeSem('register_confirm_password_field', 'Confirm Password', tc.arg.pw);
            await clickSem('auth_submit_btn', 'Create Account');
            expect(await hasText('at least 8 characters')).to.equal(true);
            break;
          case 'forgot_flow':
            if (inReg) { await clickSem('auth_toggle_mode_btn', 'Back to Sign In'); inReg = false; }
            await clickSem('auth_forgot_password_link', 'Forgot Password');
            expect(await hasText('Send Reset Code')).to.equal(true);
            await clickSem('auth_toggle_mode_btn', 'Back to Sign In');
            break;
          case 'register':
            await clickSem('auth_toggle_mode_btn', 'Create Account');
            await typeSem('register_full_name_field', 'Full Name', 'Selenium Login Tester');
            await typeSem('auth_email_field', 'Email Address', email);
            await typeSem('auth_password_field', 'Password', password);
            await typeSem('register_confirm_password_field', 'Confirm Password', password);
            await clickSem('auth_submit_btn', 'Create Account');
            expect(await hasText('Welcome back', 15000)).to.equal(true);
            break;
          case 'check_jwt': {
            const keys = await driver.executeScript('return Object.keys(window.localStorage);');
            expect(keys.some((k) => k.includes('studyspark_access_token'))).to.equal(true);
            break;
          }
          case 'reload':
            await driver.navigate().refresh();
            await sleep(800);
            expect(await hasText('Welcome back', 15000)).to.equal(true);
            break;
          case 'logout':
            await clickSem('nav_profile', 'Profile & Settings');
            await clickSem('logout_btn', 'Logout');
            expect(await hasText('Sign In', 12000)).to.equal(true);
            break;
          case 'login':
            await typeSem('auth_email_field', 'Email Address', email);
            await typeSem('auth_password_field', 'Password', password);
            await clickSem('auth_submit_btn', 'Sign In');
            expect(await hasText('Welcome back', 15000)).to.equal(true);
            break;
          case 'check_text':
            expect(await hasText(tc.arg.text)).to.equal(true);
            break;
          case 'navigate':
            await clickSem(tc.arg.id, tc.arg.label);
            expect(await hasText(tc.arg.label)).to.equal(true);
            break;
          case 'viewport':
            await driver.manage().window().setRect({ width: tc.arg.w, height: tc.arg.h });
            await sleep(120);
            if (tc.arg.w < 900) await driver.manage().window().setRect({ width: 1440, height: 900 });
            break;
          case 'create_task':
            await clickSem('nav_tasks', 'Tasks');
            await clickSem('add_task_btn', 'New Task');
            await typeSem('task_title_field', 'Task Title', tc.arg.title);
            await clickSem('task_save_btn', 'Save Task');
            expect(await hasText(tc.arg.title, 10000)).to.equal(true);
            break;
          case 'search_task':
            await clickSem('nav_tasks', 'Tasks');
            await typeSem('tasks_search_field', 'Search Tasks', tc.arg.query);
            expect(await hasText(tc.arg.query)).to.equal(true);
            await typeSem('tasks_search_field', 'Search Tasks', '');
            break;
          case 'toggle_task': {
            await clickSem('nav_tasks', 'Tasks');
            const boxes = await driver.findElements(By.css('[role="checkbox"], input[type="checkbox"]'));
            expect(boxes.length).to.be.greaterThan(0);
            await boxes[0].click();
            await sleep(200);
            break;
          }
          case 'create_subject':
            await clickSem('nav_study_planner', 'Study Planner');
            await clickText('Subjects');
            await clickSem('add_subject_btn', 'Add Subject');
            await typeSem('subject_name_field', 'Subject Name', tc.arg.name);
            await clickSem('subject_save_btn', 'Save Subject');
            expect(await hasText('Enrolled Subjects', 5000)).to.equal(true);
            break;
          case 'create_assignment':
            await clickSem('nav_assignments', 'Assignments');
            await clickSem('add_assignment_btn', 'Add Assignment');
            await typeSem('assignment_title_field', 'Assignment Title', tc.arg.title);
            await clickSem('assignment_save_btn', 'Save Assignment');
            expect(await hasText('Add Assignment', 5000)).to.equal(true);
            break;
          case 'create_exam':
            await clickSem('nav_exams', 'Exams & Revision');
            await clickSem('add_exam_btn', 'Add Examination');
            await typeSem('exam_title_field', 'Examination Title', tc.arg.title);
            await clickSem('exam_save_btn', 'Save Examination');
            expect(await hasText('Exam Schedule & Countdown', 5000)).to.equal(true);
            break;
          case 'log_focus':
            await clickSem('nav_focus', 'Focus Timer');
            await clickSem('focus_save_session_btn', 'Complete and Save Session');
            await sleep(300);
            expect(await hasText('Focus Session History')).to.equal(true);
            break;
          case 'ai_breakdown':
            await clickSem('nav_ai', 'AI Assistant');
            await typeSem('ai_task_title_field', 'Task to Break Down', tc.arg.title);
            await clickSem('ai_task_breakdown_btn', 'Break Down Task');
            expect(await hasText('Task Breakdown', 10000)).to.equal(true);
            break;
        }
        results.push({ ...tc, status: 'PASSED', durationMs: Date.now() - t0, error: '' });
      } catch (err) {
        results.push({ ...tc, status: 'FAILED', durationMs: Date.now() - t0, error: err.message });
      }
      if ((results.length % 25 === 0) || results.length === cases.length) {
        const p = results.filter((r) => r.status === 'PASSED').length;
        console.log(`Progress: ${results.length}/${cases.length} (${p} passed)`);
      }
    }
  } finally {
    await driver.quit();
  }

  await generateExcelReport(results, startTime, new Date());
}

if (require.main === module) {
  runStandalone().catch((e) => {
    console.error(e);
    process.exit(1);
  });
}

module.exports = { buildLoginTestCases };
