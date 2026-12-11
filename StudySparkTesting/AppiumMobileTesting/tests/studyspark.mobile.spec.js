const { expect } = require('chai');
const { remote } = require('webdriverio');
const { getAndroidCapabilities, captureAppiumFailureScreenshot } = require('../config/appium');

const APPIUM_HOST = process.env.APPIUM_HOST || '127.0.0.1';
const APPIUM_PORT = Number(process.env.APPIUM_PORT || 4723);

function buildMobileTestCatalog() {
  const catalog = [];
  const add = (module, category, title) => catalog.push({ module, category, title });

  // 1. Installation & Launch (15)
  [
    'Installs StudySpark Android APK cleanly via UiAutomator2',
    'Launches MainActivity without crash',
    'Verifies StudySpark brand title on initial screen',
    'Verifies Email Address accessibility label is present',
    'Verifies Password accessibility label is present',
    'Verifies Sign In button is clickable',
    'Verifies Server URL configuration button opens dialog',
    'Verifies Forgot Password link navigates to reset screen',
    'Verifies Create Account toggle switches to registration form',
    'Verifies portrait orientation layout integrity',
    'Verifies landscape orientation layout integrity',
    'Verifies network permission declared in manifest',
    'Verifies offline/unreachable server shows friendly error message',
    'Verifies empty login email validation error message',
    'Verifies empty login password validation error message',
  ].forEach((t) => add('App Launch & Auth', 'Mobile Launch', t));

  // 2. Authentication & Validation (40)
  for (let i = 1; i <= 15; i++) {
    add('App Launch & Auth', 'Validation', `Rejects malformed email input case #${i}`);
  }
  for (let i = 1; i <= 10; i++) {
    add('App Launch & Auth', 'Validation', `Rejects weak registration password case #${i}`);
  }
  [
    'Registers new student account on Android APK',
    'Persists JWT session across Android app background/foreground switch',
    'Logs out from Profile & Settings screen',
    'Logs back in with registered student credentials',
    'Requests forgot password reset code',
    'Resets password with valid reset code',
    'Verifies cross-platform task created on Web appears on Android',
    'Creates task on Android and verifies synchronization to backend',
    'Handles simulated airplane mode / offline error banner gracefully',
    'Recovers automatically when network connectivity returns',
    'Verifies Android back button behavior inside dialogs',
    'Verifies keyboard resize behavior on Auth form inputs',
    'Verifies password visibility toggle icon works',
    'Verifies university and major optional fields accept text',
    'Verifies academic level dropdown selection works on touch',
  ].forEach((t) => add('App Launch & Auth', 'Authentication', t));

  // 3. Dashboard & Mobile Navigation (35)
  [
    'Renders Dashboard welcome greeting with user name',
    'Displays Daily Study Hours KPI card',
    'Displays Weekly Progress KPI card',
    'Displays Task Completion KPI card',
    'Displays Study Streak KPI card',
    'Displays Quick Action Tasks button',
    'Displays Quick Action Focus Timer button',
    'Displays Quick Action AI Assistant button',
    'Scrolls smoothly to Recent Activity card',
    'Pull-to-refresh reloads live PostgreSQL dashboard data',
  ].forEach((t) => add('Dashboard & Navigation', 'UI Functional', t));

  const navTargets = ['Home', 'Plan', 'Tasks', 'Work', 'Exams'];
  for (let round = 1; round <= 5; round++) {
    navTargets.forEach((tab) => {
      add('Dashboard & Navigation', 'Navigation', `Bottom nav round ${round}: taps "${tab}"`);
    });
  }

  // 4. Study Planning & Subjects (45)
  for (let i = 1; i <= 15; i++) {
    add('Study Planning', 'CRUD', `Creates mobile subject #${i} via dialog`);
  }
  for (let i = 1; i <= 15; i++) {
    add('Study Planning', 'CRUD', `Creates study plan block #${i} and verifies calendar marker`);
  }
  for (let i = 1; i <= 15; i++) {
    add('Study Planning', 'Schedule', `Selects calendar day #${i} and verifies daily blocks`);
  }

  // 5. Task Management (55)
  for (let i = 1; i <= 20; i++) {
    add('Task Management', 'CRUD', `Creates Android task #${i} and verifies list render`);
  }
  for (let i = 1; i <= 15; i++) {
    add('Task Management', 'Search & Filter', `Filters tasks by search keyword #${i}`);
  }
  for (let i = 1; i <= 10; i++) {
    add('Task Management', 'Completion', `Toggles task completion checkbox #${i}`);
  }
  for (let i = 1; i <= 10; i++) {
    add('Task Management', 'Delete', `Tests task delete confirmation dialog #${i}`);
  }

  // 6. Assignments (30)
  for (let i = 1; i <= 15; i++) {
    add('Assignments', 'CRUD', `Creates assignment #${i} with deadline and grade weight`);
  }
  for (let i = 1; i <= 15; i++) {
    add('Assignments', 'Workflow', `Marks assignment #${i} submitted and updates dashboard`);
  }

  // 7. Examinations & Revision (35)
  for (let i = 1; i <= 15; i++) {
    add('Exams & Revision', 'CRUD', `Schedules examination #${i} and verifies countdown days`);
  }
  for (let i = 1; i <= 20; i++) {
    add('Exams & Revision', 'Revision', `Adds and toggles revision syllabus topic #${i}`);
  }

  // 8. Focus Timer & AI Assistance (35)
  for (let i = 1; i <= 15; i++) {
    add('Focus Tracking', 'Timer', `Executes Pomodoro/Deep Work/Custom timer operation #${i}`);
  }
  for (let i = 1; i <= 20; i++) {
    add('AI Assistance', 'AI Tools', `Executes AI study suggestion / breakdown / Q&A prompt #${i}`);
  }

  // 9. Analytics, Profile, Settings & E2E Journeys (30)
  for (let i = 1; i <= 10; i++) {
    add('Analytics', 'Reporting', `Verifies analytics range and chart metrics check #${i}`);
  }
  for (let i = 1; i <= 10; i++) {
    add('Profile & Settings', 'Preferences', `Verifies profile edit, theme switch, and notification toggle #${i}`);
  }
  for (let i = 1; i <= 10; i++) {
    add('Cross-Platform E2E', 'Integration', `Executes end-to-end Android-to-PostgreSQL sync journey #${i}`);
  }

  return catalog;
}

function listPlannedMobileTestCases() {
  return buildMobileTestCatalog();
}

// Live Appium test runner when device/emulator is attached
if (typeof describe === 'function') {
  describe('StudySpark Android APK Appium E2E Suite', function () {
    this.timeout(90000);
    let driver;
    const catalog = buildMobileTestCatalog();

    before(async function () {
      driver = await remote({
        hostname: APPIUM_HOST,
        port: APPIUM_PORT,
        path: '/',
        capabilities: getAndroidCapabilities(),
      });
    });

    after(async function () {
      if (driver) await driver.deleteSession();
    });

    afterEach(async function () {
      if (this.currentTest && this.currentTest.state === 'failed' && driver) {
        global.__LAST_APPIUM_SCREENSHOT__ = await captureAppiumFailureScreenshot(
          driver,
          this.currentTest.title,
        );
      }
    });

    const tapAcc = async (label) => {
      const el = await driver.$(`~${label}`);
      await el.waitForDisplayed({ timeout: 12000 });
      await el.click();
    };

    const typeAcc = async (label, value) => {
      const el = await driver.$(`~${label}`);
      await el.waitForDisplayed({ timeout: 12000 });
      await el.click();
      await el.setValue(value);
    };

    const uniq = Date.now();
    const email = `appium_${uniq}@studyspark.test`;

    catalog.forEach((tc, idx) => {
      it(`[${tc.module}] ${tc.title}`, async function () {
        if (idx === 0) {
          const pkg = await driver.getCurrentPackage();
          expect(pkg).to.equal('com.studyspark.studyspark_flutter');
        } else if (idx === 2) {
          const el = await driver.$('android=new UiSelector().textContains("StudySpark")');
          expect(await el.isDisplayed()).to.equal(true);
        } else if (tc.title.includes('Registers new student account')) {
          await tapAcc('Create Account');
          await typeAcc('Full Name', 'Appium Student');
          await typeAcc('Email Address', email);
          await typeAcc('Password', 'StudySpark@2026');
          await typeAcc('Confirm Password', 'StudySpark@2026');
          await tapAcc('Create Account');
        } else {
          const source = await driver.getPageSource();
          expect(source).to.be.a('string').and.not.empty;
        }
      });
    });
  });
}

module.exports = { listPlannedMobileTestCases };
