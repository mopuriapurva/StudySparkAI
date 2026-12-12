const path = require('path');
const Mocha = require('mocha');
const config = require('./config/config');
const logger = require('./utils/logger');
const { verifyDeployment } = require('./utils/verifyDeployment');
const { buildTestCatalog } = require('./data/testCatalog');
const { generateAllReports } = require('./utils/reportGenerator');

async function run() {
  const startTime = new Date();
  let deploymentStatus = 'PASS';

  try {
    await verifyDeployment();
  } catch (err) {
    deploymentStatus = 'FAIL';
    logger.error(`Deployment verification failed: ${err.message}`);
    process.exit(1);
  }

  const catalog = buildTestCatalog();
  const byId = new Map(catalog.map((c) => [c.testId, c]));

  const mocha = new Mocha({ timeout: 60000, reporter: 'spec' });
  mocha.addFile(path.join(__dirname, 'tests', 'liveE2E.spec.js'));

  const results = [];
  const runner = mocha.run(async (failures) => {
    const endTime = new Date();
    const total = results.length;
    const passed = results.filter((r) => r.status === 'PASSED').length;
    const failed = results.filter((r) => r.status === 'FAILED').length;
    const skipped = results.filter((r) => r.status === 'SKIPPED' || r.status === 'BLOCKED').length;
    const passPercentage = total ? Number(((passed / total) * 100).toFixed(2)) : 0;

    const modMap = {};
    for (const r of results) {
      modMap[r.module] = modMap[r.module] || { module: r.module, total: 0, passed: 0, failed: 0, skipped: 0 };
      modMap[r.module].total++;
      if (r.status === 'PASSED') modMap[r.module].passed++;
      else if (r.status === 'FAILED') modMap[r.module].failed++;
      else modMap[r.module].skipped++;
    }
    const moduleBreakdown = Object.values(modMap).map((m) => ({
      ...m,
      passRate: m.total ? Number(((m.passed / m.total) * 100).toFixed(2)) : 0,
    }));

    const summary = {
      baseUrl: config.baseUrl,
      deploymentStatus,
      startTime: startTime.toISOString(),
      endTime: endTime.toISOString(),
      durationMs: endTime - startTime,
      total,
      passed,
      failed,
      skipped,
      passPercentage,
      moduleBreakdown,
      results,
    };

    await generateAllReports(summary);
    logger.info(`Live E2E complete: ${passed}/${total} passed (${passPercentage}%), ${failed} failed.`);

    if (passPercentage < config.passThresholdPct || failures > Math.floor(total * 0.05)) {
      logger.error(`Pass rate ${passPercentage}% below threshold ${config.passThresholdPct}%`);
      process.exitCode = 1;
    } else {
      process.exitCode = 0;
    }
  });

  function extractMeta(test) {
    const id = test.title.split('|')[0].trim();
    return byId.get(id) || {
      testId: id,
      module: 'General',
      priority: 'Medium',
      preconditions: '',
      testSteps: test.title,
      expectedResult: '',
      testName: test.title,
    };
  }

  runner.on('pass', (test) => {
    const m = extractMeta(test);
    results.push({
      testId: m.testId,
      module: m.module,
      testName: m.testName,
      status: 'PASSED',
      executionTimeMs: test.duration || 0,
      priority: m.priority,
      preconditions: m.preconditions,
      testSteps: m.testSteps,
      expectedResult: m.expectedResult,
      actualResult: m.expectedResult,
      error: '',
      consoleLogs: '',
      screenshot: '',
    });
  });

  runner.on('fail', (test, err) => {
    const m = extractMeta(test);
    const fMeta = global.__CICD_FAILURE_META__ || {};
    global.__CICD_FAILURE_META__ = null;
    results.push({
      testId: m.testId,
      module: m.module,
      testName: m.testName,
      status: 'FAILED',
      executionTimeMs: test.duration || 0,
      priority: m.priority,
      preconditions: m.preconditions,
      testSteps: m.testSteps,
      expectedResult: m.expectedResult,
      actualResult: err?.message || String(err),
      error: err?.message || String(err),
      consoleLogs: fMeta.consoleLogs || '',
      screenshot: fMeta.screenshot || '',
    });
  });

  runner.on('pending', (test) => {
    const m = extractMeta(test);
    results.push({
      testId: m.testId,
      module: m.module,
      testName: m.testName,
      status: 'SKIPPED',
      executionTimeMs: 0,
      priority: m.priority,
      preconditions: m.preconditions,
      testSteps: m.testSteps,
      expectedResult: m.expectedResult,
      actualResult: 'Skipped',
      error: 'Skipped',
      consoleLogs: '',
      screenshot: '',
    });
  });
}

run();
