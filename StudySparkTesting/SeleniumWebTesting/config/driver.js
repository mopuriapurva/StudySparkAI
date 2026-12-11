const { Builder } = require('selenium-webdriver');
const chrome = require('selenium-webdriver/chrome');
const fs = require('fs');
const path = require('path');

function buildChromeDriver({ headless = true } = {}) {
  const options = new chrome.Options();
  if (headless) {
    options.addArguments('--headless=new');
  }
  options.addArguments(
    '--no-sandbox',
    '--disable-dev-shm-usage',
    '--disable-gpu',
    '--window-size=1440,900',
    '--force-renderer-accessibility',
  );

  // Use local chromedriver if present in Downloads, otherwise Selenium Manager handles it
  const localDriver = 'C:\\Users\\adari\\Downloads\\chromedriver-win32\\chromedriver.exe';
  const builder = new Builder().forBrowser('chrome').setChromeOptions(options);
  if (fs.existsSync(localDriver)) {
    builder.setChromeService(new chrome.ServiceBuilder(localDriver));
  }
  return builder.build();
}

async function captureFailureScreenshot(driver, testTitle) {
  try {
    const dir = path.join(__dirname, '..', 'screenshots');
    fs.mkdirSync(dir, { recursive: true });
    const safe = testTitle.replace(/[^a-zA-Z0-9_-]/g, '_').slice(0, 60);
    const file = path.join(dir, `FAIL_${Date.now()}_${safe}.png`);
    const b64 = await driver.takeScreenshot();
    fs.writeFileSync(file, b64, 'base64');
    return file;
  } catch (_) {
    return '';
  }
}

module.exports = { buildChromeDriver, captureFailureScreenshot };
