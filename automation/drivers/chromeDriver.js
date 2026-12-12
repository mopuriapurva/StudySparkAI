const { Builder } = require('selenium-webdriver');
const chrome = require('selenium-webdriver/chrome');
const fs = require('fs');
const config = require('../config/config');

async function createChromeDriver() {
  const options = new chrome.Options();
  if (config.headless) {
    options.addArguments('--headless=new');
  }
  options.addArguments(
    '--no-sandbox',
    '--disable-dev-shm-usage',
    '--disable-gpu',
    '--window-size=1440,900',
    '--force-renderer-accessibility',
    '--allow-running-insecure-content',
    '--disable-features=BlockInsecurePrivateNetworkRequests',
  );
  options.setLoggingPrefs({ browser: 'ALL' });

  const localDriver = 'C:\\Users\\adari\\Downloads\\chromedriver-win32\\chromedriver.exe';
  const builder = new Builder().forBrowser('chrome').setChromeOptions(options);
  if (fs.existsSync(localDriver)) {
    builder.setChromeService(new chrome.ServiceBuilder(localDriver));
  }
  return builder.build();
}

async function getBrowserConsoleLogs(driver) {
  try {
    const entries = await driver.manage().logs().get('browser');
    return entries.map((e) => `[${e.level.name}] ${e.message}`).slice(-20);
  } catch (_) {
    return [];
  }
}

module.exports = { createChromeDriver, getBrowserConsoleLogs };
