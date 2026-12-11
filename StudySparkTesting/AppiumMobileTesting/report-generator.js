const path = require('path');
const fs = require('fs');
const ExcelJS = require('exceljs');

function styleHeader(row, argb = 'FF4F46E5') {
  row.font = { bold: true, color: { argb: 'FFFFFFFF' } };
  row.fill = { type: 'pattern', pattern: 'solid', fgColor: { argb } };
  row.alignment = { vertical: 'middle', horizontal: 'left' };
  row.height = 24;
}

async function generateAppiumReports(summary) {
  const wb = new ExcelJS.Workbook();
  wb.creator = 'StudySpark Appium Mobile QA';
  wb.created = new Date();

  const passRate = summary.total === 0 ? 0 : Number(((summary.passed / summary.total) * 100).toFixed(2));

  // 1. Executive Summary
  const exec = wb.addWorksheet('Executive Summary');
  exec.columns = [
    { header: 'Metric', key: 'metric', width: 32 },
    { header: 'Value', key: 'value', width: 55 },
  ];
  styleHeader(exec.getRow(1));
  exec.addRows([
    { metric: 'Suite Name', value: 'StudySpark Appium Mobile E2E Suite' },
    { metric: 'Automation Engine', value: 'Appium 2 + WebdriverIO + UiAutomator2' },
    { metric: 'Target APK', value: summary.apkPath },
    { metric: 'Target Device', value: summary.deviceName },
    { metric: 'Execution Status', value: summary.executionStatus },
    { metric: 'Blocker Reason (if any)', value: summary.blocker || 'None' },
    { metric: 'Execution Start', value: summary.startTime },
    { metric: 'Execution End', value: summary.endTime },
    { metric: 'Total Test Cases', value: summary.total },
    { metric: 'Passed', value: summary.passed },
    { metric: 'Failed', value: summary.failed },
    { metric: 'Blocked / Skipped', value: summary.skipped },
    { metric: 'Pass Rate (%)', value: passRate },
  ]);

  // 2. Detailed Test Cases
  const detail = wb.addWorksheet('Detailed Test Cases');
  detail.columns = [
    { header: 'Test ID', key: 'id', width: 14 },
    { header: 'Module', key: 'module', width: 26 },
    { header: 'Category', key: 'category', width: 22 },
    { header: 'Test Case', key: 'title', width: 56 },
    { header: 'Status', key: 'status', width: 14 },
    { header: 'Duration (ms)', key: 'durationMs', width: 14 },
    { header: 'Error / Blocker', key: 'error', width: 52 },
    { header: 'Screenshot', key: 'screenshot', width: 36 },
  ];
  styleHeader(detail.getRow(1));
  detail.views = [{ state: 'frozen', ySplit: 1 }];
  detail.autoFilter = 'A1:H1';
  detail.addRows(summary.results);
  detail.addConditionalFormatting({
    ref: `E2:E${Math.max(2, summary.results.length + 1)}`,
    rules: [
      { type: 'cellIs', operator: 'equal', formulae: ['"PASSED"'], style: { fill: { type: 'pattern', pattern: 'solid', bgColor: { argb: 'FFD1FAE5' } } } },
      { type: 'cellIs', operator: 'equal', formulae: ['"FAILED"'], style: { fill: { type: 'pattern', pattern: 'solid', bgColor: { argb: 'FFFEE2E2' } } } },
      { type: 'cellIs', operator: 'equal', formulae: ['"BLOCKED"'], style: { fill: { type: 'pattern', pattern: 'solid', bgColor: { argb: 'FFFEF3C7' } } } },
    ],
  });

  // 3. Module-wise Analysis
  const modSheet = wb.addWorksheet('Module-wise Analysis');
  modSheet.columns = [
    { header: 'Module', key: 'module', width: 30 },
    { header: 'Total', key: 'total', width: 12 },
    { header: 'Passed', key: 'passed', width: 12 },
    { header: 'Failed', key: 'failed', width: 12 },
    { header: 'Blocked/Skipped', key: 'skipped', width: 16 },
    { header: 'Pass Rate (%)', key: 'passRate', width: 16 },
  ];
  styleHeader(modSheet.getRow(1));
  const modMap = {};
  for (const r of summary.results) {
    modMap[r.module] = modMap[r.module] || { module: r.module, total: 0, passed: 0, failed: 0, skipped: 0 };
    modMap[r.module].total++;
    if (r.status === 'PASSED') modMap[r.module].passed++;
    else if (r.status === 'FAILED') modMap[r.module].failed++;
    else modMap[r.module].skipped++;
  }
  const modRows = Object.values(modMap).map((m) => ({
    ...m,
    passRate: m.total ? Number(((m.passed / m.total) * 100).toFixed(2)) : 0,
  }));
  modSheet.addRows(modRows);

  // 4. Category-wise Analysis
  const catSheet = wb.addWorksheet('Category-wise Analysis');
  catSheet.columns = [
    { header: 'Category', key: 'category', width: 28 },
    { header: 'Total', key: 'total', width: 12 },
    { header: 'Passed', key: 'passed', width: 12 },
    { header: 'Failed', key: 'failed', width: 12 },
    { header: 'Blocked/Skipped', key: 'skipped', width: 16 },
  ];
  styleHeader(catSheet.getRow(1));
  const catMap = {};
  for (const r of summary.results) {
    catMap[r.category] = catMap[r.category] || { category: r.category, total: 0, passed: 0, failed: 0, skipped: 0 };
    catMap[r.category].total++;
    if (r.status === 'PASSED') catMap[r.category].passed++;
    else if (r.status === 'FAILED') catMap[r.category].failed++;
    else catMap[r.category].skipped++;
  }
  catSheet.addRows(Object.values(catMap));

  // 5. Device Compatibility
  const devSheet = wb.addWorksheet('Device Compatibility');
  devSheet.columns = [
    { header: 'Device / Target', key: 'device', width: 28 },
    { header: 'Platform', key: 'platform', width: 16 },
    { header: 'Automation Driver', key: 'driver', width: 20 },
    { header: 'Status', key: 'status', width: 20 },
    { header: 'Notes', key: 'notes', width: 52 },
  ];
  styleHeader(devSheet.getRow(1));
  devSheet.addRow({
    device: summary.deviceName,
    platform: 'Android',
    driver: 'UiAutomator2',
    status: summary.executionStatus,
    notes: summary.blocker || 'Executed successfully on target Android device',
  });

  // 6. Failed Test Analysis
  const failSheet = wb.addWorksheet('Failed Test Analysis');
  failSheet.columns = [
    { header: 'Test ID', key: 'id', width: 14 },
    { header: 'Module', key: 'module', width: 26 },
    { header: 'Test Case', key: 'title', width: 52 },
    { header: 'Status', key: 'status', width: 14 },
    { header: 'Error / Blocker', key: 'error', width: 65 },
  ];
  styleHeader(failSheet.getRow(1), 'FFE11D48');
  failSheet.addRows(summary.results.filter((r) => r.status === 'FAILED' || r.status === 'BLOCKED'));

  // 7. Execution History
  const histPath = path.join(__dirname, 'execution-history.json');
  const history = fs.existsSync(histPath) ? JSON.parse(fs.readFileSync(histPath, 'utf8')) : [];
  history.push({
    runTimestamp: summary.endTime,
    status: summary.executionStatus,
    total: summary.total,
    passed: summary.passed,
    failed: summary.failed,
    blocked: summary.skipped,
    device: summary.deviceName,
  });
  fs.writeFileSync(histPath, JSON.stringify(history.slice(-30), null, 2));
  const histSheet = wb.addWorksheet('Execution History');
  histSheet.columns = [
    { header: 'Run Timestamp', key: 'runTimestamp', width: 28 },
    { header: 'Status', key: 'status', width: 18 },
    { header: 'Total', key: 'total', width: 12 },
    { header: 'Passed', key: 'passed', width: 12 },
    { header: 'Failed', key: 'failed', width: 12 },
    { header: 'Blocked', key: 'blocked', width: 12 },
    { header: 'Device', key: 'device', width: 24 },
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
  perfSheet.addRows([...summary.results].sort((a, b) => (b.durationMs || 0) - (a.durationMs || 0)).slice(0, 50));

  await wb.xlsx.writeFile(path.join(__dirname, 'appium-complete-test-report.xlsx'));

  const html = `<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8" />
  <title>StudySpark Appium Android Test Report</title>
  <script src="https://cdn.jsdelivr.net/npm/chart.js"></script>
  <style>
    body { font-family: system-ui, sans-serif; margin: 24px; background: #f8fafc; color: #0f172a; }
    .grid { display: grid; grid-template-columns: repeat(auto-fit, minmax(170px, 1fr)); gap: 16px; margin-bottom: 24px; }
    .card { background: #fff; border: 1px solid #e2e8f0; border-radius: 12px; padding: 16px; }
    .val { font-size: 26px; font-weight: 700; color: #4f46e5; }
    .alert { background: #fef3c7; border: 1px solid #f59e0b; padding: 14px; border-radius: 10px; margin-bottom: 20px; }
    table { width: 100%; border-collapse: collapse; background: #fff; border-radius: 12px; overflow: hidden; }
    th, td { padding: 8px 10px; border-bottom: 1px solid #e2e8f0; text-align: left; font-size: 13px; }
    th { background: #4f46e5; color: #fff; }
    .PASSED { color: #059669; font-weight: 700; }
    .FAILED { color: #dc2626; font-weight: 700; }
    .BLOCKED { color: #d97706; font-weight: 700; }
  </style>
</head>
<body>
  <h1>StudySpark Appium Mobile E2E Report</h1>
  <p>APK: ${summary.apkPath} | Device: ${summary.deviceName} | Status: <strong>${summary.executionStatus}</strong></p>
  ${summary.blocker ? `<div class="alert"><strong>Execution Blocker:</strong> ${summary.blocker}</div>` : ''}
  <div class="grid">
    <div class="card"><div>Total Tests</div><div class="val">${summary.total}</div></div>
    <div class="card"><div>Passed</div><div class="val" style="color:#059669">${summary.passed}</div></div>
    <div class="card"><div>Failed</div><div class="val" style="color:#dc2626">${summary.failed}</div></div>
    <div class="card"><div>Blocked/Skipped</div><div class="val" style="color:#d97706">${summary.skipped}</div></div>
  </div>
  <div class="card" style="max-width:420px;margin-bottom:24px;"><canvas id="chart"></canvas></div>
  <table>
    <thead><tr><th>ID</th><th>Module</th><th>Category</th><th>Test Case</th><th>Status</th><th>Error/Blocker</th></tr></thead>
    <tbody>${summary.results.slice(0, 350).map((r) => `<tr><td>${r.id}</td><td>${r.module}</td><td>${r.category}</td><td>${r.title}</td><td class="${r.status}">${r.status}</td><td>${r.error || '-'}</td></tr>`).join('')}</tbody>
  </table>
  <script>
    new Chart(document.getElementById('chart'), {
      type: 'doughnut',
      data: { labels: ['Passed', 'Failed', 'Blocked/Skipped'], datasets: [{ data: [${summary.passed}, ${summary.failed}, ${summary.skipped}], backgroundColor: ['#10b981','#ef4444','#f59e0b'] }] }
    });
  </script>
</body>
</html>`;
  fs.writeFileSync(path.join(__dirname, 'appium-execution-report.html'), html);
}

module.exports = { generateAppiumReports };
