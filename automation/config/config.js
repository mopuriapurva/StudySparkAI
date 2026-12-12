const path = require('path');
require('dotenv').config({ path: path.resolve(__dirname, '../.env') });

const BASE_URL = (process.env.BASE_URL || '').trim();
if (!BASE_URL) {
  throw new Error(
    'BASE_URL environment variable is required (e.g. BASE_URL=https://mopuriapurva.github.io/StudySparkAI/). Hardcoded URLs are forbidden.',
  );
}

module.exports = {
  baseUrl: BASE_URL.endsWith('/') ? BASE_URL : `${BASE_URL}/`,
  headless: (process.env.HEADLESS || 'true').toLowerCase() !== 'false',
  timeoutMs: Number(process.env.SELENIUM_TIMEOUT_MS || 25000),
  retries: Number(process.env.SELENIUM_RETRIES || 2),
  passThresholdPct: Number(process.env.PASS_THRESHOLD_PCT || 95),
  apiBaseUrl: process.env.API_BASE_URL || '',
};
