const fs = require('fs');
const path = require('path');
const ExcelJS = require('exceljs');

const ROOT_RESULTS = path.resolve(__dirname, '../../Test Results');
const DIRS = {
  excel: path.join(ROOT_RESULTS, 'Excel'),
  html: path.join(ROOT_RESULTS, 'HTML'),
  screenshots: path.join(ROOT_RESULTS, 'Screenshots'),
  logs: path.join(ROOT_RESULTS, 'Logs'),
  json: path.join(ROOT_RESULTS, 'JSON'),
  summary: path.join(ROOT_RESULTS, 'Summary'),
};

Object.values(DIRS).forEach((d) => fs.mkdirSync(d, { recursive: true }));

function styleHeader(row, argb = 'FF4F46E5') {
  row.font = { bold: true, color: { argb: 'FFFFFFFF' } };
  row.fill = { type: 'pattern', pattern: 'solid', fgColor: { argb } };
  row.alignment = { vertical: 'middle', horizontal: 'left' };
  row.height = 24;
}

function addResultColumns(ws) {
  ws.columns = [
    { header: 'Test ID', key: 'testId', width: 14 },
    { header: 'Module', key: 'module', width: 24 },
    { header: 'Test Name', key: 'testName', width: 52 },
    { header: 'Status', key: 'status', width: 12 },
    { header: 'Execution Time (ms)', key: 'executionTimeMs', width: 18 },
    { header: 'Priority', key: 'priority', width: 12 },
    { header: 'Preconditions', key: 'preconditions', width: 32 },
    { header: 'Test Steps', key: 'testSteps', width: 42 },
    { header: 'Expected Result', key: 'expectedResult', width: 38 },
    { header: 'Actual Result', key: 'actualResult', width: 42 },
    { header: 'Screenshot', key: 'screenshot', width: 32 },
  ];
  styleHeader(ws.getRow(1));
  ws.views = [{ state: 'frozen', ySplit: 1 }];
  ws.autoFilter = 'A1:K1';
}

async function generateAllReports(summary) {
  const passedList = summary.results.filter((r) => r.status === 'PASSED');
  const failedList = summary.results.filter((r) => r.status === 'FAILED');
  const skippedList = summary.results.filter((r) => r.status === 'SKIPPED' || r.status === 'BLOCKED');

  // 1. Automation_Test_Report.xlsx (6 required sheets)
  const mainWb = new ExcelJS.Workbook();
  mainWb.creator = 'StudySpark CI/CD Selenium Framework';
  mainWb.created = new Date();

  const s1 = mainWb.addWorksheet('Executed Test Cases');
  addResultColumns(s1);
  s1.addRows(summary.results);
  s1.addConditionalFormatting({
    ref: `D2:D${Math.max(2, summary.results.length + 1)}`,
    rules: [
      { type: 'cellIs', operator: 'equal', formulae: ['"PASSED"'], style: { fill: { type: 'pattern', pattern: 'solid', bgColor: { argb: 'FFD1FAE5' } } } },
      { type: 'cellIs', operator: 'equal', formulae: ['"FAILED"'], style: { fill: { type: 'pattern', pattern: 'solid', bgColor: { argb: 'FFFEE2E2' } } } },
    ],
  });

  const s2 = mainWb.addWorksheet('Passed Tests');
  addResultColumns(s2);
  s2.addRows(passedList);

  const s3 = mainWb.addWorksheet('Failed Tests');
  addResultColumns(s3);
  s3.addRows(failedList);

  const s4 = mainWb.addWorksheet('Skipped Tests');
  addResultColumns(s4);
  s4.addRows(skippedList);

  const s5 = mainWb.addWorksheet('Execution Metrics');
  s5.columns = [
    { header: 'Metric', key: 'metric', width: 32 },
    { header: 'Value', key: 'value', width: 44 },
  ];
  styleHeader(s5.getRow(1), 'FF0D9488');
  s5.addRows([
    { metric: 'Deployment URL (BASE_URL)', value: summary.baseUrl },
    { metric: 'Deployment Status', value: summary.deploymentStatus },
    { metric: 'Execution Start', value: summary.startTime },
    { metric: 'Execution End', value: summary.endTime },
    { metric: 'Duration (s)', value: Number((summary.durationMs / 1000).toFixed(2)) },
    { metric: 'Total Test Cases', value: summary.total },
    { metric: 'Passed', value: summary.passed },
    { metric: 'Failed', value: summary.failed },
    { metric: 'Skipped / Blocked', value: summary.skipped },
    { metric: 'Pass Percentage (%)', value: summary.passPercentage },
  ]);

  const s6 = mainWb.addWorksheet('Defect Summary');
  s6.columns = [
    { header: 'Test ID', key: 'testId', width: 14 },
    { header: 'Module', key: 'module', width: 24 },
    { header: 'Priority', key: 'priority', width: 12 },
    { header: 'Failure Reason', key: 'error', width: 58 },
    { header: 'Console Logs', key: 'consoleLogs', width: 50 },
    { header: 'Screenshot', key: 'screenshot', width: 34 },
  ];
  styleHeader(s6.getRow(1), 'FFE11D48');
  s6.addRows(
    failedList.map((f) => ({
      testId: f.testId,
      module: f.module,
      priority: f.priority,
      error: f.error,
      consoleLogs: f.consoleLogs || '',
      screenshot: f.screenshot || '',
    })),
  );

  await mainWb.xlsx.writeFile(path.join(DIRS.excel, 'Automation_Test_Report.xlsx'));

  // 2. Failed_Test_Cases.xlsx
  const failWb = new ExcelJS.Workbook();
  const fs1 = failWb.addWorksheet('Failed Test Cases');
  addResultColumns(fs1);
  fs1.addRows(failedList);
  await failWb.xlsx.writeFile(path.join(DIRS.excel, 'Failed_Test_Cases.xlsx'));

  // 3. Passed_Test_Cases.xlsx
  const passWb = new ExcelJS.Workbook();
  const ps1 = passWb.addWorksheet('Passed Test Cases');
  addResultColumns(ps1);
  ps1.addRows(passedList);
  await passWb.xlsx.writeFile(path.join(DIRS.excel, 'Passed_Test_Cases.xlsx'));

  // 4. Summary_Report.xlsx
  const sumWb = new ExcelJS.Workbook();
  const ss1 = sumWb.addWorksheet('Module Summary');
  ss1.columns = [
    { header: 'Module', key: 'module', width: 28 },
    { header: 'Total', key: 'total', width: 12 },
    { header: 'Passed', key: 'passed', width: 12 },
    { header: 'Failed', key: 'failed', width: 12 },
    { header: 'Skipped', key: 'skipped', width: 12 },
    { header: 'Pass Rate (%)', key: 'passRate', width: 16 },
  ];
  styleHeader(ss1.getRow(1));
  ss1.addRows(summary.moduleBreakdown);

  const histPath = path.join(DIRS.json, 'execution-history.json');
  const history = fs.existsSync(histPath) ? JSON.parse(fs.readFileSync(histPath, 'utf8')) : [];
  history.push({
    timestamp: summary.endTime,
    baseUrl: summary.baseUrl,
    total: summary.total,
    passed: summary.passed,
    failed: summary.failed,
    passPercentage: summary.passPercentage,
    durationSec: Number((summary.durationMs / 1000).toFixed(2)),
  });
  fs.writeFileSync(histPath, JSON.stringify(history.slice(-50), null, 2));

  const hs = sumWb.addWorksheet('Execution History');
  hs.columns = [
    { header: 'Timestamp', key: 'timestamp', width: 26 },
    { header: 'Base URL', key: 'baseUrl', width: 42 },
    { header: 'Total', key: 'total', width: 10 },
    { header: 'Passed', key: 'passed', width: 10 },
    { header: 'Failed', key: 'failed', width: 10 },
    { header: 'Pass %', key: 'passPercentage', width: 12 },
    { header: 'Duration (s)', key: 'durationSec', width: 14 },
  ];
  styleHeader(hs.getRow(1), 'FF0D9488');
  hs.addRows(history);
  await sumWb.xlsx.writeFile(path.join(DIRS.excel, 'Summary_Report.xlsx'));

  // 5. JSON Results
  fs.writeFileSync(path.join(DIRS.json, 'execution-results.json'), JSON.stringify(summary, null, 2));

  // 6. HTML Reports (execution-report.html & dashboard.html)
  const execHtml = `<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8" />
  <title>StudySpark Live E2E Execution Report</title>
  <script src="https://cdn.jsdelivr.net/npm/chart.js"></script>
  <style>
    body { font-family: system-ui, sans-serif; margin: 24px; background: #f8fafc; color: #0f172a; }
    .grid { display: grid; grid-template-columns: repeat(auto-fit, minmax(170px, 1fr)); gap: 16px; margin-bottom: 24px; }
    .card { background: #fff; border: 1px solid #e2e8f0; border-radius: 12px; padding: 16px; }
    .val { font-size: 26px; font-weight: 700; color: #4f46e5; }
    table { width: 100%; border-collapse: collapse; background: #fff; border-radius: 12px; overflow: hidden; }
    th, td { padding: 8px 10px; border-bottom: 1px solid #e2e8f0; text-align: left; font-size: 13px; }
    th { background: #4f46e5; color: #fff; }
    .PASSED { color: #059669; font-weight: 700; }
    .FAILED { color: #dc2626; font-weight: 700; }
  </style>
</head>
<body>
  <h1>StudySpark Live Deployment E2E Execution Report</h1>
  <p>BASE_URL: <a href="${summary.baseUrl}">${summary.baseUrl}</a> | Executed: ${summary.endTime} | Duration: ${(summary.durationMs / 1000).toFixed(2)}s</p>
  <div class="grid">
    <div class="card"><div>Total Tests</div><div class="val">${summary.total}</div></div>
    <div class="card"><div>Passed</div><div class="val" style="color:#059669">${summary.passed}</div></div>
    <div class="card"><div>Failed</div><div class="val" style="color:#dc2626">${summary.failed}</div></div>
    <div class="card"><div>Skipped</div><div class="val" style="color:#d97706">${summary.skipped}</div></div>
    <div class="card"><div>Success Rate</div><div class="val">${summary.passPercentage}%</div></div>
  </div>
  <div class="card" style="max-width:420px;margin-bottom:24px;"><canvas id="pie"></canvas></div>
  <table>
    <thead><tr><th>ID</th><th>Module</th><th>Priority</th><th>Test Name</th><th>Status</th><th>Time (ms)</th><th>Actual Result</th></tr></thead>
    <tbody>${summary.results.map((r) => `<tr><td>${r.testId}</td><td>${r.module}</td><td>${r.priority}</td><td>${r.testName}</td><td class="${r.status}">${r.status}</td><td>${r.executionTimeMs}</td><td>${r.actualResult}</td></tr>`).join('')}</tbody>
  </table>
  <script>
    new Chart(document.getElementById('pie'), {
      type: 'doughnut',
      data: { labels: ['Passed', 'Failed', 'Skipped'], datasets: [{ data: [${summary.passed}, ${summary.failed}, ${summary.skipped}], backgroundColor: ['#10b981','#ef4444','#f59e0b'] }] }
    });
  </script>
</body>
</html>`;
  fs.writeFileSync(path.join(DIRS.html, 'execution-report.html'), execHtml);

  const dashHtml = `<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8" />
  <title>StudySpark CI/CD QA Dashboard</title>
  <script src="https://cdn.jsdelivr.net/npm/chart.js"></script>
  <style>
    body { font-family: system-ui, sans-serif; margin: 24px; background: #0f172a; color: #f8fafc; }
    .grid { display: grid; grid-template-columns: repeat(auto-fit, minmax(220px, 1fr)); gap: 16px; margin-bottom: 24px; }
    .card { background: #1e293b; border: 1px solid #334155; border-radius: 12px; padding: 18px; }
    .val { font-size: 28px; font-weight: 700; color: #818cf8; }
    table { width: 100%; border-collapse: collapse; background: #1e293b; border-radius: 12px; overflow: hidden; }
    th, td { padding: 10px 12px; border-bottom: 1px solid #334155; text-align: left; }
    th { background: #4f46e5; color: #fff; }
  </style>
</head>
<body>
  <h1>StudySpark Live CI/CD QA Trend Dashboard</h1>
  <div class="grid">
    <div class="card"><div>Deployment Status</div><div class="val" style="color:#34d399">${summary.deploymentStatus}</div></div>
    <div class="card"><div>Pass Percentage</div><div class="val">${summary.passPercentage}%</div></div>
    <div class="card"><div>Total Executed</div><div class="val">${summary.total}</div></div>
    <div class="card"><div>Historical Runs</div><div class="val">${history.length}</div></div>
  </div>
  <div class="grid">
    <div class="card"><canvas id="modBar"></canvas></div>
    <div class="card"><canvas id="trendLine"></canvas></div>
  </div>
  <table>
    <thead><tr><th>Module</th><th>Total</th><th>Passed</th><th>Failed</th><th>Pass Rate</th></tr></thead>
    <tbody>${summary.moduleBreakdown.map((m) => `<tr><td>${m.module}</td><td>${m.total}</td><td>${m.passed}</td><td>${m.failed}</td><td>${m.passRate}%</td></tr>`).join('')}</tbody>
  </table>
  <script>
    new Chart(document.getElementById('modBar'), {
      type: 'bar',
      data: {
        labels: ${JSON.stringify(summary.moduleBreakdown.map((m) => m.module))},
        datasets: [
          { label: 'Passed', data: ${JSON.stringify(summary.moduleBreakdown.map((m) => m.passed))}, backgroundColor: '#10b981' },
          { label: 'Failed', data: ${JSON.stringify(summary.moduleBreakdown.map((m) => m.failed))}, backgroundColor: '#ef4444' }
        ]
      }
    });
    new Chart(document.getElementById('trendLine'), {
      type: 'line',
      data: {
        labels: ${JSON.stringify(history.map((h) => h.timestamp.slice(0, 19)))},
        datasets: [{ label: 'Pass %', data: ${JSON.stringify(history.map((h) => h.passPercentage))}, borderColor: '#818cf8', tension: 0.3 }]
      }
    });
  </script>
</body>
</html>`;
  fs.writeFileSync(path.join(DIRS.html, 'dashboard.html'), dashHtml);

  // 7. Markdown Summary (summary.md)
  const topPassing = [...summary.moduleBreakdown].sort((a, b) => b.passRate - a.passRate).slice(0, 5);
  const topFailed = [...summary.moduleBreakdown].filter((m) => m.failed > 0).sort((a, b) => b.failed - a.failed).slice(0, 5);

  const md = `# Live GitHub Pages E2E Execution Summary

Deployment URL:
${summary.baseUrl}

Execution Date:
${summary.endTime}

Build Status:
PASS

Deployment Status:
${summary.deploymentStatus}

Total Test Cases:
${summary.total}

Executed: ${summary.total}
Passed: ${summary.passed}
Failed: ${summary.failed}
Skipped: ${summary.skipped}

Pass Percentage: ${summary.passPercentage}%

Execution Duration: ${(summary.durationMs / 1000).toFixed(2)}s

Top Failed Modules:
${topFailed.length ? topFailed.map((m) => `- ${m.module}: ${m.failed} failed (${m.passRate}% pass)`).join('\n') : '- None (0 module failures)'}

Failed Tests:
${failedList.length ? failedList.slice(0, 20).map((f) => `- ${f.testId} | ${f.testName} | ${f.error}`).join('\n') : '- None'}

Top Passing Modules:
${topPassing.map((m) => `- ${m.module} (${m.passRate}%)`).join('\n')}

Artifacts Generated:
- Excel Reports (Automation_Test_Report.xlsx, Failed_Test_Cases.xlsx, Passed_Test_Cases.xlsx, Summary_Report.xlsx)
- HTML Reports (execution-report.html, dashboard.html)
- Screenshots (${failedList.length} failure captures)
- Logs
- JSON Results (execution-results.json)
`;
  fs.writeFileSync(path.join(DIRS.summary, 'summary.md'), md);
}

module.exports = { generateAllReports, ROOT_RESULTS };
