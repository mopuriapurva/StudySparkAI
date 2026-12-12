const fs = require('fs');
const path = require('path');

const screenshotsDir = path.resolve(__dirname, '../../Test Results/Screenshots');
const localScreenshotsDir = path.resolve(__dirname, '../screenshots');
fs.mkdirSync(screenshotsDir, { recursive: true });
fs.mkdirSync(localScreenshotsDir, { recursive: true });

async function captureScreenshot(driver, testId, testName) {
  try {
    const safe = `${testId}_${testName}`.replace(/[^a-zA-Z0-9_-]/g, '_').slice(0, 70);
    const filename = `${safe}_${Date.now()}.png`;
    const b64 = await driver.takeScreenshot();
    const outPath = path.join(screenshotsDir, filename);
    const localPath = path.join(localScreenshotsDir, filename);
    fs.writeFileSync(outPath, b64, 'base64');
    fs.writeFileSync(localPath, b64, 'base64');
    return outPath;
  } catch (_) {
    return '';
  }
}

module.exports = { captureScreenshot, screenshotsDir };
