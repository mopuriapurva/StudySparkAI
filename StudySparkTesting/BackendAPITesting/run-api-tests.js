const path = require('path');
const fs = require('fs');
const Mocha = require('mocha');
require('dotenv').config({ path: path.resolve(__dirname, '../../.env') });

const { generateApiReports } = require('./report-generator');

async function run() {
  const mocha = new Mocha({ timeout: 20000, reporter: 'spec' });
  mocha.addFile(path.join(__dirname, 'tests', 'api.spec.js'));

  const results = [];
  const startTime = new Date();

  const runner = mocha.run((failures) => {
    const endTime = new Date();
    const summary = {
      suite: 'Backend API Testing',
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
      path.join(__dirname, 'api-results.json'),
      JSON.stringify(summary, null, 2),
    );
    generateApiReports(summary)
      .then(() => {
        console.log(`\nAPI Test Summary: ${summary.passed}/${summary.total} passed, ${summary.failed} failed.`);
        process.exitCode = failures > 0 ? 1 : 0;
      })
      .catch((err) => {
        console.error('Failed to generate API reports:', err);
        process.exitCode = 1;
      });
  });

  runner.on('pass', (test) => {
    results.push({
      id: `API-${String(results.length + 1).padStart(3, '0')}`,
      title: test.title,
      module: test.parent?.title || 'General',
      category: 'REST API',
      status: 'PASSED',
      durationMs: test.duration || 0,
      error: '',
      timestamp: new Date().toISOString(),
    });
  });

  runner.on('fail', (test, err) => {
    results.push({
      id: `API-${String(results.length + 1).padStart(3, '0')}`,
      title: test.title,
      module: test.parent?.title || 'General',
      category: 'REST API',
      status: 'FAILED',
      durationMs: test.duration || 0,
      error: err?.message || String(err),
      timestamp: new Date().toISOString(),
    });
  });

  runner.on('pending', (test) => {
    results.push({
      id: `API-${String(results.length + 1).padStart(3, '0')}`,
      title: test.title,
      module: test.parent?.title || 'General',
      category: 'REST API',
      status: 'SKIPPED',
      durationMs: 0,
      error: 'Test skipped',
      timestamp: new Date().toISOString(),
    });
  });
}

run();
