const path = require('path');
const fs = require('fs');
const Mocha = require('mocha');
require('dotenv').config({ path: path.resolve(__dirname, '../../.env') });

const { generateSeleniumReports } = require('./report-generator');

async function run() {
  const logsDir = path.join(__dirname, 'logs');
  fs.mkdirSync(logsDir, { recursive: true });

  const mocha = new Mocha({ timeout: 60000, reporter: 'spec' });
  mocha.addFile(path.join(__dirname, 'tests', 'studyspark.e2e.spec.js'));
  mocha.addFile(path.join(__dirname, 'tests', 'studyspark.comprehensive.spec.js'));

  const results = [];
  const startTime = new Date();
  const targetUrl = process.env.WEB_APP_URL || 'http://localhost:8085';
  const headless = (process.env.TEST_HEADLESS || 'true').toLowerCase() !== 'false';

  const runner = mocha.run((failures) => {
    const endTime = new Date();
    const summary = {
      suite: 'Selenium Web Testing',
      targetUrl,
      headless,
      startTime: startTime.toISOString(),
      endTime: endTime.toISOString(),
      durationMs: endTime - startTime,
      total: results.length,
      passed: results.filter((r) => r.status === 'PASSED').length,
      failed: results.filter((r) => r.status === 'FAILED').length,
      skipped: results.filter((r) => r.status === 'SKIPPED').length,
      results,
    };

    fs.writeFileSync(
      path.join(__dirname, 'selenium-results.json'),
      JSON.stringify(summary, null, 2),
    );
    fs.writeFileSync(
      path.join(logsDir, `selenium-run-${Date.now()}.log`),
      results.map((r) => `[${r.status}] ${r.id} (${r.module}) ${r.title} - ${r.durationMs}ms ${r.error}`).join('\n'),
    );

    generateSeleniumReports(summary)
      .then(() => {
        console.log(`\nSelenium Summary: ${summary.passed}/${summary.total} passed, ${summary.failed} failed.`);
        process.exitCode = failures > 0 ? 1 : 0;
      })
      .catch((err) => {
        console.error('Selenium report generation error:', err);
        process.exitCode = 1;
      });
  });

  runner.on('pass', (test) => {
    const mod = test.parent?.title || 'General';
    results.push({
      id: `SEL-${String(results.length + 1).padStart(4, '0')}`,
      module: mod,
      category: mod.includes('Validation') ? 'Validation' : mod.includes('Workflow') ? 'Integration E2E' : 'UI Functional',
      title: test.title,
      status: 'PASSED',
      durationMs: test.duration || 0,
      error: '',
      screenshot: '',
      timestamp: new Date().toISOString(),
    });
  });

  runner.on('fail', (test, err) => {
    const mod = test.parent?.title || 'General';
    results.push({
      id: `SEL-${String(results.length + 1).padStart(4, '0')}`,
      module: mod,
      category: mod.includes('Validation') ? 'Validation' : mod.includes('Workflow') ? 'Integration E2E' : 'UI Functional',
      title: test.title,
      status: 'FAILED',
      durationMs: test.duration || 0,
      error: err?.message || String(err),
      screenshot: global.__LAST_SELENIUM_SCREENSHOT__ || '',
      timestamp: new Date().toISOString(),
    });
    global.__LAST_SELENIUM_SCREENSHOT__ = '';
  });

  runner.on('pending', (test) => {
    const mod = test.parent?.title || 'General';
    results.push({
      id: `SEL-${String(results.length + 1).padStart(4, '0')}`,
      module: mod,
      category: 'UI Functional',
      title: test.title,
      status: 'SKIPPED',
      durationMs: 0,
      error: 'Skipped',
      screenshot: '',
      timestamp: new Date().toISOString(),
    });
  });
}

run();
