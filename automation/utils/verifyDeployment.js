const https = require('https');
const http = require('http');
const config = require('../config/config');

function fetchUrl(url) {
  return new Promise((resolve, reject) => {
    const lib = url.startsWith('https') ? https : http;
    const req = lib.get(url, { timeout: 15000 }, (res) => {
      let body = '';
      res.on('data', (chunk) => {
        body += chunk;
      });
      res.on('end', () => {
        resolve({ statusCode: res.statusCode, headers: res.headers, body });
      });
    });
    req.on('error', reject);
    req.on('timeout', () => {
      req.destroy(new Error(`Timeout fetching ${url}`));
    });
  });
}

async function verifyDeployment() {
  const target = config.baseUrl;
  console.log(`Verifying live deployment at: ${target}`);
  const rootRes = await fetchUrl(target);
  if (rootRes.statusCode !== 200) {
    throw new Error(`Deployment verification failed: ${target} returned HTTP ${rootRes.statusCode}`);
  }
  if (!rootRes.body.includes('flutter') && !rootRes.body.includes('StudySpark')) {
    throw new Error('Deployment verification failed: index.html missing expected StudySpark/Flutter bootstrap content');
  }

  // Verify Flutter bootstrap JS & manifest assets load with HTTP 200
  const assetUrls = [
    new URL('flutter_bootstrap.js', target).toString(),
    new URL('manifest.json', target).toString(),
    new URL('main.dart.js', target).toString(),
  ];

  const assetResults = [];
  for (const url of assetUrls) {
    try {
      const res = await fetchUrl(url);
      assetResults.push({ url, statusCode: res.statusCode });
      if (res.statusCode >= 400) {
        throw new Error(`Asset ${url} returned HTTP ${res.statusCode}`);
      }
    } catch (err) {
      throw new Error(`Deployment asset check failed for ${url}: ${err.message}`);
    }
  }

  console.log('Deployment verified successfully:', { target, statusCode: rootRes.statusCode, assets: assetResults });
  return { ok: true, target, statusCode: rootRes.statusCode, assets: assetResults };
}

if (require.main === module) {
  verifyDeployment().catch((err) => {
    console.error(err.message);
    process.exit(1);
  });
}

module.exports = { verifyDeployment, fetchUrl };
