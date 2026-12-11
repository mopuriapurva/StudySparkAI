const fs = require('fs');
const path = require('path');
const ExcelJS = require('exceljs');

function readJsonSafe(filePath) {
  if (!fs.existsSync(filePath)) return null;
  try {
    return JSON.parse(fs.readFileSync(filePath, 'utf8'));
  } catch (_) {
    return null;
  }
}

function styleHeader(row, argb = 'FF4F46E5') {
  row.font = { bold: true, color: { argb: 'FFFFFFFF' } };
  row.fill = { type: 'pattern', pattern: 'solid', fgColor: { argb } };
  row.alignment = { vertical: 'middle', horizontal: 'left' };
  row.height = 24;
}

async function generateMasterReport() {
  const sel = readJsonSafe(path.join(__dirname, '../SeleniumWebTesting/selenium-results.json'));
  const app = readJsonSafe(path.join(__dirname, '../AppiumMobileTesting/appium-results.json'));
  const api = readJsonSafe(path.join(__dirname, '../BackendAPITesting/api-results.json'));
  const k6 = readJsonSafe(path.join(__dirname, '../K6LoadTesting/k6-summary.json'));

  const wb = new ExcelJS.Workbook();
  wb.creator = 'StudySpark QA Lead Automation';
  wb.created = new Date();

  const suites = [
    {
      name: 'Selenium Web Testing',
      status: sel ? (sel.failed > 0 ? 'COMPLETED_WITH_FAILURES' : 'PASSED') : 'NOT EXECUTED',
      total: sel?.total ?? 0,
      passed: sel?.passed ?? 0,
      failed: sel?.failed ?? 0,
      skipped: sel?.skipped ?? 0,
      durationSec: sel ? Number((sel.durationMs / 1000).toFixed(2)) : 0,
    },
    {
      name: 'Appium Mobile Testing',
      status: app?.executionStatus || 'NOT EXECUTED',
      total: app?.total ?? 0,
      passed: app?.passed ?? 0,
      failed: app?.failed ?? 0,
      skipped: app?.skipped ?? 0,
      durationSec: 0,
    },
    {
      name: 'Backend API Testing',
      status: api ? (api.failed > 0 ? 'COMPLETED_WITH_FAILURES' : 'PASSED') : 'NOT EXECUTED',
      total: api?.total ?? 0,
      passed: api?.passed ?? 0,
      failed: api?.failed ?? 0,
      skipped: api?.skipped ?? 0,
      durationSec: api ? Number((api.durationMs / 1000).toFixed(2)) : 0,
    },
  ];

  // 1. Overall Executive Summary
  const exec = wb.addWorksheet('Overall Executive Summary');
  exec.columns = [
    { header: 'Test Suite', key: 'name', width: 28 },
    { header: 'Execution Status', key: 'status', width: 24 },
    { header: 'Total Cases', key: 'total', width: 14 },
    { header: 'Passed', key: 'passed', width: 12 },
    { header: 'Failed', key: 'failed', width: 12 },
    { header: 'Blocked / Skipped', key: 'skipped', width: 18 },
    { header: 'Pass Rate (%)', key: 'passRate', width: 16 },
    { header: 'Duration (s)', key: 'durationSec', width: 14 },
  ];
  styleHeader(exec.getRow(1));
  exec.views = [{ state: 'frozen', ySplit: 1 }];
  exec.addRows(
    suites.map((s) => ({
      ...s,
      passRate: s.total ? Number(((s.passed / s.total) * 100).toFixed(2)) : 0,
    })),
  );

  // 2. Selenium Analysis
  const selSheet = wb.addWorksheet('Selenium Analysis');
  selSheet.columns = [
    { header: 'ID', key: 'id', width: 14 },
    { header: 'Module', key: 'module', width: 28 },
    { header: 'Title', key: 'title', width: 54 },
    { header: 'Status', key: 'status', width: 12 },
    { header: 'Duration (ms)', key: 'durationMs', width: 14 },
    { header: 'Error', key: 'error', width: 48 },
  ];
  styleHeader(selSheet.getRow(1));
  if (sel?.results) selSheet.addRows(sel.results);

  // 3. Appium Analysis
  const appSheet = wb.addWorksheet('Appium Analysis');
  appSheet.columns = [
    { header: 'ID', key: 'id', width: 14 },
    { header: 'Module', key: 'module', width: 28 },
    { header: 'Title', key: 'title', width: 54 },
    { header: 'Status', key: 'status', width: 14 },
    { header: 'Error / Blocker', key: 'error', width: 55 },
  ];
  styleHeader(appSheet.getRow(1));
  if (app?.results) appSheet.addRows(app.results);

  // 4. Backend API Analysis
  const apiSheet = wb.addWorksheet('Backend API Analysis');
  apiSheet.columns = [
    { header: 'ID', key: 'id', width: 12 },
    { header: 'Module', key: 'module', width: 30 },
    { header: 'Title', key: 'title', width: 54 },
    { header: 'Status', key: 'status', width: 12 },
    { header: 'Duration (ms)', key: 'durationMs', width: 14 },
    { header: 'Error', key: 'error', width: 48 },
  ];
  styleHeader(apiSheet.getRow(1));
  if (api?.results) apiSheet.addRows(api.results);

  // 5. Load Testing Analysis
  const k6Sheet = wb.addWorksheet('Load Testing Analysis');
  k6Sheet.columns = [
    { header: 'Metric', key: 'metric', width: 32 },
    { header: 'Value', key: 'value', width: 22 },
  ];
  styleHeader(k6Sheet.getRow(1), 'FF0D9488');
  if (k6?.metrics) {
    const dur = k6.metrics.http_req_duration?.values || {};
    const reqs = k6.metrics.http_reqs?.values || {};
    const fail = k6.metrics.http_req_failed?.values || {};
    k6Sheet.addRows([
      { metric: 'Total HTTP Requests', value: reqs.count ?? 0 },
      { metric: 'Requests Per Second', value: Number((reqs.rate ?? 0).toFixed(2)) },
      { metric: 'Average Latency (ms)', value: Number((dur.avg ?? 0).toFixed(2)) },
      { metric: 'Median Latency (ms)', value: Number((dur.med ?? 0).toFixed(2)) },
      { metric: 'p90 Latency (ms)', value: Number((dur['p(90)'] ?? 0).toFixed(2)) },
      { metric: 'p95 Latency (ms)', value: Number((dur['p(95)'] ?? 0).toFixed(2)) },
      { metric: 'Min Latency (ms)', value: Number((dur.min ?? 0).toFixed(2)) },
      { metric: 'Max Latency (ms)', value: Number((dur.max ?? 0).toFixed(2)) },
      { metric: 'Failed Request Rate (%)', value: Number(((fail.rate ?? 0) * 100).toFixed(4)) },
    ]);
  } else {
    k6Sheet.addRow({ metric: 'Status', value: 'NOT EXECUTED' });
  }

  // 6. Module-wise Comparison
  const modSheet = wb.addWorksheet('Module-wise Comparison');
  modSheet.columns = [
    { header: 'Suite', key: 'suite', width: 24 },
    { header: 'Module', key: 'module', width: 32 },
    { header: 'Total', key: 'total', width: 12 },
    { header: 'Passed', key: 'passed', width: 12 },
    { header: 'Failed', key: 'failed', width: 12 },
    { header: 'Blocked/Skipped', key: 'skipped', width: 16 },
  ];
  styleHeader(modSheet.getRow(1));
  const aggregateBySuite = (suiteName, list) => {
    const map = {};
    for (const r of list || []) {
      map[r.module] = map[r.module] || { suite: suiteName, module: r.module, total: 0, passed: 0, failed: 0, skipped: 0 };
      map[r.module].total++;
      if (r.status === 'PASSED') map[r.module].passed++;
      else if (r.status === 'FAILED') map[r.module].failed++;
      else map[r.module].skipped++;
    }
    return Object.values(map);
  };
  modSheet.addRows([
    ...aggregateBySuite('Selenium', sel?.results),
    ...aggregateBySuite('Appium', app?.results),
    ...aggregateBySuite('Backend API', api?.results),
  ]);

  // 7. Failure Analysis
  const failSheet = wb.addWorksheet('Failure Analysis');
  failSheet.columns = [
    { header: 'Suite', key: 'suite', width: 20 },
    { header: 'ID', key: 'id', width: 14 },
    { header: 'Module', key: 'module', width: 26 },
    { header: 'Test Case', key: 'title', width: 50 },
    { header: 'Status', key: 'status', width: 12 },
    { header: 'Error / Blocker', key: 'error', width: 60 },
  ];
  styleHeader(failSheet.getRow(1), 'FFE11D48');
  const allFailures = [
    ...(sel?.results || []).filter((r) => r.status !== 'PASSED').map((r) => ({ suite: 'Selenium', ...r })),
    ...(app?.results || []).filter((r) => r.status !== 'PASSED').map((r) => ({ suite: 'Appium', ...r })),
    ...(api?.results || []).filter((r) => r.status !== 'PASSED').map((r) => ({ suite: 'Backend API', ...r })),
  ];
  failSheet.addRows(allFailures);

  // 8. Performance Metrics
  const perfSheet = wb.addWorksheet('Performance Metrics');
  perfSheet.columns = [
    { header: 'Source', key: 'source', width: 22 },
    { header: 'Metric', key: 'metric', width: 38 },
    { header: 'Value', key: 'value', width: 24 },
  ];
  styleHeader(perfSheet.getRow(1));
  const dur = k6?.metrics?.http_req_duration?.values || {};
  perfSheet.addRows([
    { source: 'k6 (100 VUs / 1m)', metric: 'p95 Response Time (ms)', value: dur['p(95)'] ?? 'N/A' },
    { source: 'k6 (100 VUs / 1m)', metric: 'Average Response Time (ms)', value: dur.avg ?? 'N/A' },
    { source: 'k6 (100 VUs / 1m)', metric: 'Requests/sec', value: k6?.metrics?.http_reqs?.values?.rate ?? 'N/A' },
    { source: 'Selenium Web', metric: 'Total Suite Duration (s)', value: sel ? Number((sel.durationMs / 1000).toFixed(2)) : 'N/A' },
    { source: 'Backend API', metric: 'Total Suite Duration (s)', value: api ? Number((api.durationMs / 1000).toFixed(2)) : 'N/A' },
  ]);

  // 9. Execution History
  const histSheet = wb.addWorksheet('Execution History');
  histSheet.columns = [
    { header: 'Suite', key: 'suite', width: 24 },
    { header: 'Timestamp', key: 'timestamp', width: 28 },
    { header: 'Total', key: 'total', width: 12 },
    { header: 'Passed', key: 'passed', width: 12 },
    { header: 'Failed', key: 'failed', width: 12 },
    { header: 'Skipped/Blocked', key: 'skipped', width: 16 },
  ];
  styleHeader(histSheet.getRow(1));
  histSheet.addRows([
    ...(sel ? [{ suite: 'Selenium Web', timestamp: sel.endTime, total: sel.total, passed: sel.passed, failed: sel.failed, skipped: sel.skipped }] : []),
    ...(app ? [{ suite: 'Appium Android', timestamp: app.endTime, total: app.total, passed: app.passed, failed: app.failed, skipped: app.skipped }] : []),
    ...(api ? [{ suite: 'Backend API', timestamp: api.endTime, total: api.total, passed: api.passed, failed: api.failed, skipped: api.skipped }] : []),
  ]);

  await wb.xlsx.writeFile(path.join(__dirname, 'studyspark-master-testing-analysis.xlsx'));

  const html = `<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8" />
  <title>StudySpark Master Testing Dashboard</title>
  <script src="https://cdn.jsdelivr.net/npm/chart.js"></script>
  <style>
    body { font-family: system-ui, sans-serif; margin: 24px; background: #f1f5f9; color: #0f172a; }
    .grid { display: grid; grid-template-columns: repeat(auto-fit, minmax(220px, 1fr)); gap: 16px; margin-bottom: 24px; }
    .card { background: #fff; border: 1px solid #cbd5e1; border-radius: 12px; padding: 18px; }
    .val { font-size: 28px; font-weight: 700; color: #4f46e5; }
    table { width: 100%; border-collapse: collapse; background: #fff; border-radius: 12px; overflow: hidden; margin-bottom: 24px; }
    th, td { padding: 10px 12px; border-bottom: 1px solid #e2e8f0; text-align: left; }
    th { background: #4f46e5; color: #fff; }
  </style>
</head>
<body>
  <h1>StudySpark Master QA & Performance Dashboard</h1>
  <p>Generated: ${new Date().toISOString()}</p>
  <div class="grid">
    ${suites.map((s) => `<div class="card"><div><strong>${s.name}</strong></div><div class="val">${s.passed}/${s.total}</div><div>Status: ${s.status} | Failed: ${s.failed} | Blocked: ${s.skipped}</div></div>`).join('')}
    <div class="card"><div><strong>k6 Load Test (100 VUs / 1m)</strong></div><div class="val">${k6 ? `${(k6.metrics.http_reqs?.values?.rate ?? 0).toFixed(1)} req/s` : 'NOT RUN'}</div><div>p95: ${k6 ? `${(dur['p(95)'] ?? 0).toFixed(1)} ms` : 'N/A'}</div></div>
  </div>
  <div class="card" style="max-width:720px;margin-bottom:24px;"><canvas id="masterChart"></canvas></div>
  <table>
    <thead><tr><th>Suite</th><th>Status</th><th>Total</th><th>Passed</th><th>Failed</th><th>Blocked/Skipped</th><th>Duration (s)</th></tr></thead>
    <tbody>${suites.map((s) => `<tr><td>${s.name}</td><td>${s.status}</td><td>${s.total}</td><td>${s.passed}</td><td>${s.failed}</td><td>${s.skipped}</td><td>${s.durationSec}</td></tr>`).join('')}</tbody>
  </table>
  <script>
    new Chart(document.getElementById('masterChart'), {
      type: 'bar',
      data: {
        labels: ${JSON.stringify(suites.map((s) => s.name))},
        datasets: [
          { label: 'Passed', data: ${JSON.stringify(suites.map((s) => s.passed))}, backgroundColor: '#10b981' },
          { label: 'Failed', data: ${JSON.stringify(suites.map((s) => s.failed))}, backgroundColor: '#ef4444' },
          { label: 'Blocked/Skipped', data: ${JSON.stringify(suites.map((s) => s.skipped))}, backgroundColor: '#f59e0b' }
        ]
      }
    });
  </script>
</body>
</html>`;
  fs.writeFileSync(path.join(__dirname, 'master-testing-dashboard.html'), html);
  console.log('Generated studyspark-master-testing-analysis.xlsx and master-testing-dashboard.html');
}

generateMasterReport();
