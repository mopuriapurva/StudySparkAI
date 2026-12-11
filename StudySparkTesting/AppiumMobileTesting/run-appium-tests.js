const path = require('path');
const fs = require('fs');
const { execSync } = require('child_process');
const Mocha = require('mocha');
require('dotenv').config({ path: path.resolve(__dirname, '../../.env') });

const { generateAppiumReports } = require('./report-generator');
const { listPlannedMobileTestCases } = require('./tests/studyspark.mobile.spec');

function checkAdbDevice() {
  try {
    const adb = process.env.ADB_PATH || path.join(process.env.LOCALAPPDATA || '', 'Android', 'Sdk', 'platform-tools', 'adb.exe');
    const cmd = fs.existsSync(adb) ? `"${adb}" devices` : 'adb devices';
    const out = execSync(cmd, { encoding: 'utf8', stdio: ['ignore', 'pipe', 'pipe'] });
    const lines = out.split(/\r?\n/).filter((l) => /\tdevice$/.test(l.trim()));
    return lines.map((l) => l.split('\t')[0].trim());
  } catch (_) {
    return [];
  }
}

async function run() {
  const apkPath = path.resolve(
    __dirname,
    process.env.ANDROID_APK_PATH || '../../studyspark_flutter/build/app/outputs/flutter-apk/app-debug.apk',
  );
  const startTime = new Date();
  const devices = checkAdbDevice();
  const deviceName = devices[0] || process.env.ANDROID_DEVICE_NAME || 'emulator-5554';

  if (!fs.existsSync(apkPath) || devices.length === 0) {
    const blocker = !fs.existsSync(apkPath)
      ? `Android APK not found at ${apkPath}. Build APK first.`
      : 'No Android emulator or physical Android device attached via ADB (`adb devices` returned 0 connected devices).';

    const planned = listPlannedMobileTestCases();
    const results = planned.map((tc, i) => ({
      id: `APP-${String(i + 1).padStart(4, '0')}`,
      module: tc.module,
      category: tc.category,
      title: tc.title,
      status: 'BLOCKED',
      durationMs: 0,
      error: blocker,
      screenshot: '',
    }));
    const summary = {
      suite: 'Appium Mobile Testing',
      apkPath,
      deviceName,
      executionStatus: 'BLOCKED',
      blocker,
      startTime: startTime.toISOString(),
      endTime: new Date().toISOString(),
      total: results.length,
      passed: 0,
      failed: 0,
      skipped: results.length,
      results,
    };
    fs.writeFileSync(path.join(__dirname, 'appium-results.json'), JSON.stringify(summary, null, 2));
    await generateAppiumReports(summary);
    console.warn(`APPIUM BLOCKED: ${blocker} (${results.length} test cases recorded as BLOCKED honestly).`);
    process.exitCode = 1;
    return;
  }

  const mocha = new Mocha({ timeout: 90000, reporter: 'spec' });
  mocha.addFile(path.join(__dirname, 'tests', 'studyspark.mobile.spec.js'));

  const results = [];
  const runner = mocha.run((failures) => {
    const summary = {
      suite: 'Appium Mobile Testing',
      apkPath,
      deviceName,
      executionStatus: failures > 0 ? 'COMPLETED_WITH_FAILURES' : 'PASSED',
      blocker: '',
      startTime: startTime.toISOString(),
      endTime: new Date().toISOString(),
      total: results.length,
      passed: results.filter((r) => r.status === 'PASSED').length,
      failed: results.filter((r) => r.status === 'FAILED').length,
      skipped: results.filter((r) => r.status === 'SKIPPED').length,
      results,
    };
    fs.writeFileSync(path.join(__dirname, 'appium-results.json'), JSON.stringify(summary, null, 2));
    generateAppiumReports(summary).then(() => {
      process.exitCode = failures > 0 ? 1 : 0;
    });
  });

  runner.on('pass', (test) => {
    results.push({
      id: `APP-${String(results.length + 1).padStart(4, '0')}`,
      module: test.parent?.title || 'Mobile',
      category: 'Android E2E',
      title: test.title,
      status: 'PASSED',
      durationMs: test.duration || 0,
      error: '',
      screenshot: '',
    });
  });

  runner.on('fail', (test, err) => {
    results.push({
      id: `APP-${String(results.length + 1).padStart(4, '0')}`,
      module: test.parent?.title || 'Mobile',
      category: 'Android E2E',
      title: test.title,
      status: 'FAILED',
      durationMs: test.duration || 0,
      error: err?.message || String(err),
      screenshot: global.__LAST_APPIUM_SCREENSHOT__ || '',
    });
    global.__LAST_APPIUM_SCREENSHOT__ = '';
  });
}

run();
