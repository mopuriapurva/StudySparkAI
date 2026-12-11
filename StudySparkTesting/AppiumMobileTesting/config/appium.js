const path = require('path');
const fs = require('fs');

function getAndroidCapabilities() {
  const apkPath = path.resolve(
    __dirname,
    process.env.ANDROID_APK_PATH || '../../studyspark_flutter/build/app/outputs/flutter-apk/app-debug.apk',
  );
  const deviceName = process.env.ANDROID_DEVICE_NAME || 'emulator-5554';

  return {
    platformName: 'Android',
    'appium:automationName': 'UiAutomator2',
    'appium:deviceName': deviceName,
    'appium:app': apkPath,
    'appium:appPackage': 'com.studyspark.studyspark_flutter',
    'appium:appActivity': 'com.studyspark.studyspark_flutter.MainActivity',
    'appium:autoGrantPermissions': true,
    'appium:noReset': false,
    'appium:newCommandTimeout': 120,
  };
}

async function captureAppiumFailureScreenshot(driver, title) {
  try {
    const dir = path.join(__dirname, 'screenshots');
    fs.mkdirSync(dir, { recursive: true });
    const safe = title.replace(/[^a-zA-Z0-9_-]/g, '_').slice(0, 60);
    const file = path.join(dir, `FAIL_${Date.now()}_${safe}.png`);
    const b64 = await driver.takeScreenshot();
    fs.writeFileSync(file, b64, 'base64');
    return file;
  } catch (_) {
    return '';
  }
}

module.exports = { getAndroidCapabilities, captureAppiumFailureScreenshot };
