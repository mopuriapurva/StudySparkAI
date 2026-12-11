const path = require('path');
const fs = require('fs');
const ExcelJS = require('exceljs');

function styleHeader(row, argb = 'FF4F46E5') {
  row.font = { bold: true, color: { argb: 'FFFFFFFF' } };
  row.fill = { type: 'pattern', pattern: 'solid', fgColor: { argb } };
  row.alignment = { vertical: 'middle', horizontal: 'left' };
  row.height = 24;
}

async function generateSeleniumReports(summary) {
  const wb = new ExcelJS.Workbook();
  wb.creator = 'StudySpark Selenium Automation';
  wb.created = new Date();

  const passRate = summary.total === 0 ? 0 : Number(((summary.passed / summary.total) * 100).toFixed(2));
  const avgDuration =
    summary.total === 0
      ? 0
      : Number((summary.results.reduce((s, r) => s + (r.durationMs || 0), 0) / summary.total).toFixed(2));

  // 1. Executive Summary
  const exec = wb.addWorksheet('Executive Summary');
  exec.columns = [
    { header: 'Metric', key: 'metric', width: 32 },
    { header: 'Value', key: 'value', width: 42 },
  ];
  styleHeader(exec.getRow(1));
  exec.views = [{ state: 'frozen', ySplit: 1 }];
  exec.addRows([
    { metric: 'Suite Name', value: 'StudySpark Selenium Web E2E Suite' },
    { metric: 'Target URL', value: summary.targetUrl },
    { metric: 'Browser Mode', value: summary.headless ? 'Headless Chrome' : 'Headed Chrome' },
    { metric: 'Execution Start', value: summary.startTime },
    { metric: 'Execution End', value: summary.endTime },
    { metric: 'Total Duration (s)', value: Number((summary.durationMs / 1000).toFixed(2)) },
    { metric: 'Total Test Cases', value: summary.total },
    { metric: 'Passed', value: summary.passed },
    { metric: 'Failed', value: summary.failed },
    { metric: 'Skipped', value: summary.skipped },
    { metric: 'Pass Rate (%)', value: passRate },
    { metric: 'Average Test Duration (ms)', value: avgDuration },
  ]);

  // 2. Detailed Test Results
  const detail = wb.addWorksheet('Detailed Test Results');
  detail.columns = [
    { header: 'Test ID', key: 'id', width: 14 },
    { header: 'Module', key: 'module', width: 26 },
    { header: 'Category', key: 'category', width: 22 },
    { header: 'Test Case Title', key: 'title', width: 58 },
    { header: 'Status', key: 'status', width: 12 },
    { header: 'Duration (ms)', key: 'durationMs', width: 14 },
    { header: 'Error / Details', key: 'error', width: 48 },
    { header: 'Screenshot', key: 'screenshot', width: 36 },
    { header: 'Timestamp', key: 'timestamp', width: 26 },
  ];
  styleHeader(detail.getRow(1));
  detail.views = [{ state: 'frozen', ySplit: 1 }];
  detail.autoFilter = 'A1:I1';
  detail.addRows(summary.results);
  detail.addConditionalFormatting({
    ref: `E2:E${Math.max(2, summary.results.length + 1)}`,
    rules: [
      {
        type: 'cellIs',
        operator: 'equal',
        formulae: ['"PASSED"'],
        style: { fill: { type: 'pattern', pattern: 'solid', bgColor: { argb: 'FFD1FAE5' } } },
      },
      {
        type: 'cellIs',
        operator: 'equal',
        formulae: ['"FAILED"'],
        style: { fill: { type: 'pattern', pattern: 'solid', bgColor: { argb: 'FFFEE2E2' } } },
      },
    ],
  });

  // 3. Module-wise Analysis
  const modSheet = wb.addWorksheet('Module-wise Analysis');
  modSheet.columns = [
    { header: 'Module', key: 'module', width: 30 },
    { header: 'Total', key: 'total', width: 12 },
    { header: 'Passed', key: 'passed', width: 12 },
    { header: 'Failed', key: 'failed', width: 12 },
    { header: 'Skipped', key: 'skipped', width: 12 },
    { header: 'Pass Rate (%)', key: 'passRate', width: 16 },
    { header: 'Avg Duration (ms)', key: 'avgMs', width: 18 },
  ];
  styleHeader(modSheet.getRow(1));
  modSheet.views = [{ state: 'frozen', ySplit: 1 }];
  modSheet.autoFilter = 'A1:G1';
  const modMap = {};
  for (const r of summary.results) {
    modMap[r.module] = modMap[r.module] || { module: r.module, total: 0, passed: 0, failed: 0, skipped: 0, sumMs: 0 };
    modMap[r.module].total++;
    modMap[r.module].sumMs += r.durationMs || 0;
    if (r.status === 'PASSED') modMap[r.module].passed++;
    else if (r.status === 'FAILED') modMap[r.module].failed++;
    else modMap[r.module].skipped++;
  }
  const modRows = Object.values(modMap).map((m) => ({
    module: m.module,
    total: m.total,
    passed: m.passed,
    failed: m.failed,
    skipped: m.skipped,
    passRate: m.total ? Number(((m.passed / m.total) * 100).toFixed(2)) : 0,
    avgMs: m.total ? Number((m.sumMs / m.total).toFixed(2)) : 0,
  }));
  modSheet.addRows(modRows);

  // 4. Category-wise Analysis
  const catSheet = wb.addWorksheet('Category-wise Analysis');
  catSheet.columns = [
    { header: 'Category', key: 'category', width: 28 },
    { header: 'Total', key: 'total', width: 12 },
    { header: 'Passed', key: 'passed', width: 12 },
    { header: 'Failed', key: 'failed', width: 12 },
    { header: 'Pass Rate (%)', key: 'passRate', width: 16 },
  ];
  styleHeader(catSheet.getRow(1));
  catSheet.views = [{ state: 'frozen', ySplit: 1 }];
  const catMap = {};
  for (const r of summary.results) {
    catMap[r.category] = catMap[r.category] || { category: r.category, total: 0, passed: 0, failed: 0 };
    catMap[r.category].total++;
    if (r.status === 'PASSED') catMap[r.category].passed++;
    if (r.status === 'FAILED') catMap[r.category].failed++;
  }
  catSheet.addRows(
    Object.values(catMap).map((c) => ({
      ...c,
      passRate: c.total ? Number(((c.passed / c.total) * 100).toFixed(2)) : 0,
    })),
  );

  // 5. Pass Fail Statistics
  const pfSheet = wb.addWorksheet('Pass Fail Statistics');
  pfSheet.columns = [
    { header: 'Outcome', key: 'outcome', width: 22 },
    { header: 'Count', key: 'count', width: 14 },
    { header: 'Percentage (%)', key: 'pct', width: 18 },
  ];
  styleHeader(pfSheet.getRow(1));
  pfSheet.addRows([
    { outcome: 'PASSED', count: summary.passed, pct: summary.total ? Number(((summary.passed / summary.total) * 100).toFixed(2)) : 0 },
    { outcome: 'FAILED', count: summary.failed, pct: summary.total ? Number(((summary.failed / summary.total) * 100).toFixed(2)) : 0 },
    { outcome: 'SKIPPED', count: summary.skipped, pct: summary.total ? Number(((summary.skipped / summary.total) * 100).toFixed(2)) : 0 },
  ]);

  // 6. Failed Test Analysis
  const failSheet = wb.addWorksheet('Failed Test Analysis');
  failSheet.columns = [
    { header: 'Test ID', key: 'id', width: 14 },
    { header: 'Module', key: 'module', width: 26 },
    { header: 'Test Case', key: 'title', width: 52 },
    { header: 'Error Message', key: 'error', width: 65 },
    { header: 'Screenshot Path', key: 'screenshot', width: 45 },
  ];
  styleHeader(failSheet.getRow(1), 'FFE11D48');
  failSheet.views = [{ state: 'frozen', ySplit: 1 }];
  failSheet.addRows(summary.results.filter((r) => r.status === 'FAILED'));

  // 7. Execution History
  const histPath = path.join(__dirname, 'execution-history.json');
  const history = fs.existsSync(histPath) ? JSON.parse(fs.readFileSync(histPath, 'utf8')) : [];
  history.push({
    runTimestamp: summary.endTime,
    total: summary.total,
    passed: summary.passed,
    failed: summary.failed,
    passRate,
    durationSec: Number((summary.durationMs / 1000).toFixed(2)),
    browser: summary.headless ? 'Headless Chrome' : 'Headed Chrome',
  });
  fs.writeFileSync(histPath, JSON.stringify(history.slice(-30), null, 2));

  const histSheet = wb.addWorksheet('Execution History');
  histSheet.columns = [
    { header: 'Run Timestamp', key: 'runTimestamp', width: 28 },
    { header: 'Total', key: 'total', width: 12 },
    { header: 'Passed', key: 'passed', width: 12 },
    { header: 'Failed', key: 'failed', width: 12 },
    { header: 'Pass Rate (%)', key: 'passRate', width: 16 },
    { header: 'Duration (s)', key: 'durationSec', width: 14 },
    { header: 'Browser', key: 'browser', width: 20 },
  ];
  styleHeader(histSheet.getRow(1));
  histSheet.addRows(history);

  // 8. Performance Analysis
  const perfSheet = wb.addWorksheet('Performance Analysis');
  perfSheet.columns = [
    { header: 'Test ID', key: 'id', width: 14 },
    { header: 'Module', key: 'module', width: 26 },
    { header: 'Test Case', key: 'title', width: 52 },
    { header: 'Duration (ms)', key: 'durationMs', width: 16 },
  ];
  styleHeader(perfSheet.getRow(1), 'FF0D9488');
  const slowest = [...summary.results].sort((a, b) => (b.durationMs || 0) - (a.durationMs || 0)).slice(0, 50);
  perfSheet.addRows(slowest);

  await wb.xlsx.writeFile(path.join(__dirname, 'selenium-complete-test-report.xlsx'));

  const html = `<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8" />
  <title>StudySpark Selenium Web E2E Report</title>
  <script src="https://cdn.jsdelivr.net/npm/chart.js"></script>
  <style>
    body { font-family: system-ui, sans-serif; margin: 24px; background: #f8fafc; color: #0f172a; }
    .grid { display: grid; grid-template-columns: repeat(auto-fit, minmax(170px, 1fr)); gap: 16px; margin-bottom: 24px; }
    .card { background: #fff; border: 1px solid #e2e8f0; border-radius: 12px; padding: 16px; }
    .val { font-size: 26px; font-weight: 700; color: #4f46e5; }
    .charts { display: grid; grid-template-columns: repeat(auto-fit, minmax(340px, 1fr)); gap: 16px; margin-bottom: 24px; }
    table { width: 100%; border-collapse: collapse; background: #fff; border-radius: 12px; overflow: hidden; }
    th, td { padding: 8px 10px; border-bottom: 1px solid #e2e8f0; text-align: left; font-size: 13px; }
    th { background: #4f46e5; color: #fff; }
    .PASSED { color: #059669; font-weight: 700; }
    .FAILED { color: #dc2626; font-weight: 700; }
  </style>
</head>
<body>
  <h1>StudySpark Selenium Web E2E Report</h1>
  <p>Target: ${summary.targetUrl} | Browser: ${summary.headless ? 'Headless Chrome' : 'Headed Chrome'} | Completed: ${summary.endTime}</p>
  <div class="grid">
    <div class="card"><div>Total Tests</div><div class="val">${summary.total}</div></div>
    <div class="card"><div>Passed</div><div class="val" style="color:#059669">${summary.passed}</div></div>
    <div class="card"><div>Failed</div><div class="val" style="color:#dc2626">${summary.failed}</div></div>
    <div class="card"><div>Pass Rate</div><div class="val">${passRate}%</div></div>
    <div class="card"><div>Duration</div><div class="val">${(summary.durationMs / 1000).toFixed(1)}s</div></div>
  </div>
  <div class="charts">
    <div class="card"><canvas id="pfChart"></canvas></div>
    <div class="card"><canvas id="modChart"></canvas></div>
  </div>
  <h2>Module Summary</h2>
  <table style="margin-bottom:24px;">
    <thead><tr><th>Module</th><th>Total</th><th>Passed</th><th>Failed</th><th>Pass Rate</th><th>Avg ms</th></tr></thead>
    <tbody>${modRows.map((m) => `<tr><td>${m.module}</td><td>${m.total}</td><td>${m.passed}</td><td>${m.failed}</td><td>${m.passRate}%</td><td>${m.avgMs}</td></tr>`).join('')}</tbody>
  </table>
  <h2>Detailed Results (First 550 Shown)</h2>
  <table>
    <thead><tr><th>ID</th><th>Module</th><th>Category</th><th>Test Case</th><th>Status</th><th>Duration</th><th>Error</th></tr></thead>
    <tbody>${summary.results.slice(0, 550).map((r) => `<tr><td>${r.id}</td><td>${r.module}</td><td>${r.category}</td><td>${r.title}</td><td class="${r.status}">${r.status}</td><td>${r.durationMs}ms</td><td>${r.error || '-'}</td></tr>`).join('')}</tbody>
  </table>
  <script>
    new Chart(document.getElementById('pfChart'), {
      type: 'doughnut',
      data: { labels: ['Passed', 'Failed', 'Skipped'], datasets: [{ data: [${summary.passed}, ${summary.failed}, ${summary.skipped}], backgroundColor: ['#10b981','#ef4444','#f59e0b'] }] }
    });
    new Chart(document.getElementById('modChart'), {
      type: 'bar',
      data: { labels: ${JSON.stringify(modRows.map((m) => m.module))}, datasets: [{ label: 'Passed', data: ${JSON.stringify(modRows.map((m) => m.passed))}, backgroundColor: '#4f46e5' }, { label: 'Failed', data: ${JSON.stringify(modRows.map((m) => m.failed))}, backgroundColor: '#ef4444' }] }
    });
  </script>
</body>
</html>`;
  fs.writeFileSync(path.join(__dirname, 'selenium-execution-report.html'), html);
}

module.exports = { generateSeleniumReports };
