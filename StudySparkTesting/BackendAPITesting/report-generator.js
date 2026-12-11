const path = require('path');
const fs = require('fs');
const ExcelJS = require('exceljs');

function styleHeader(row) {
  row.font = { bold: true, color: { argb: 'FFFFFFFF' } };
  row.fill = { type: 'pattern', pattern: 'solid', fgColor: { argb: 'FF4F46E5' } };
  row.alignment = { vertical: 'middle', horizontal: 'left' };
  row.height = 24;
}

async function generateApiReports(summary) {
  const xlsxPath = path.join(__dirname, 'backend-api-test-report.xlsx');
  const htmlPath = path.join(__dirname, 'backend-api-execution-report.html');

  const wb = new ExcelJS.Workbook();
  wb.creator = 'StudySpark QA Automation';
  wb.created = new Date();

  const passRate = summary.total === 0 ? 0 : ((summary.passed / summary.total) * 100).toFixed(2);

  // Sheet 1: Executive Summary
  const exec = wb.addWorksheet('Executive Summary');
  exec.columns = [
    { header: 'Metric', key: 'metric', width: 30 },
    { header: 'Value', key: 'value', width: 40 },
  ];
  styleHeader(exec.getRow(1));
  exec.addRows([
    { metric: 'Suite Name', value: summary.suite },
    { metric: 'Execution Start', value: summary.startTime },
    { metric: 'Execution End', value: summary.endTime },
    { metric: 'Total Duration (ms)', value: summary.durationMs },
    { metric: 'Total Test Cases', value: summary.total },
    { metric: 'Passed', value: summary.passed },
    { metric: 'Failed', value: summary.failed },
    { metric: 'Skipped', value: summary.skipped },
    { metric: 'Pass Rate (%)', value: Number(passRate) },
  ]);

  // Sheet 2: Detailed Test Results
  const detail = wb.addWorksheet('Detailed Test Results');
  detail.columns = [
    { header: 'ID', key: 'id', width: 12 },
    { header: 'Module', key: 'module', width: 32 },
    { header: 'Test Case', key: 'title', width: 58 },
    { header: 'Status', key: 'status', width: 14 },
    { header: 'Duration (ms)', key: 'durationMs', width: 15 },
    { header: 'Error', key: 'error', width: 45 },
    { header: 'Timestamp', key: 'timestamp', width: 26 },
  ];
  styleHeader(detail.getRow(1));
  detail.views = [{ state: 'frozen', ySplit: 1 }];
  detail.autoFilter = 'A1:G1';
  detail.addRows(summary.results);
  detail.addConditionalFormatting({
    ref: `D2:D${Math.max(2, summary.results.length + 1)}`,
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

  // Sheet 3: Module-wise Analysis
  const modSheet = wb.addWorksheet('Module-wise Analysis');
  modSheet.columns = [
    { header: 'Module', key: 'module', width: 35 },
    { header: 'Total', key: 'total', width: 12 },
    { header: 'Passed', key: 'passed', width: 12 },
    { header: 'Failed', key: 'failed', width: 12 },
    { header: 'Pass Rate (%)', key: 'rate', width: 16 },
  ];
  styleHeader(modSheet.getRow(1));
  const byMod = {};
  for (const r of summary.results) {
    byMod[r.module] = byMod[r.module] || { module: r.module, total: 0, passed: 0, failed: 0 };
    byMod[r.module].total++;
    if (r.status === 'PASSED') byMod[r.module].passed++;
    if (r.status === 'FAILED') byMod[r.module].failed++;
  }
  modSheet.addRows(
    Object.values(byMod).map((m) => ({
      ...m,
      rate: m.total ? Number(((m.passed / m.total) * 100).toFixed(2)) : 0,
    })),
  );

  // Sheet 4: Failed Test Analysis
  const failSheet = wb.addWorksheet('Failed Test Analysis');
  failSheet.columns = [
    { header: 'ID', key: 'id', width: 12 },
    { header: 'Module', key: 'module', width: 30 },
    { header: 'Test Case', key: 'title', width: 50 },
    { header: 'Error Message', key: 'error', width: 65 },
  ];
  styleHeader(failSheet.getRow(1));
  failSheet.addRows(summary.results.filter((r) => r.status === 'FAILED'));

  await wb.xlsx.writeFile(xlsxPath);

  const html = `<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8" />
  <title>StudySpark Backend API Test Report</title>
  <script src="https://cdn.jsdelivr.net/npm/chart.js"></script>
  <style>
    body { font-family: system-ui, -apple-system, sans-serif; margin: 24px; background: #f8fafc; color: #0f172a; }
    .grid { display: grid; grid-template-columns: repeat(auto-fit, minmax(180px, 1fr)); gap: 16px; margin-bottom: 24px; }
    .card { background: #fff; border: 1px solid #e2e8f0; border-radius: 12px; padding: 16px; }
    .val { font-size: 28px; font-weight: 700; color: #4f46e5; }
    table { width: 100%; border-collapse: collapse; background: #fff; border-radius: 12px; overflow: hidden; }
    th, td { padding: 10px 12px; border-bottom: 1px solid #e2e8f0; text-align: left; font-size: 14px; }
    th { background: #4f46e5; color: #fff; }
    .PASSED { color: #059669; font-weight: 700; }
    .FAILED { color: #dc2626; font-weight: 700; }
  </style>
</head>
<body>
  <h1>StudySpark Backend API Execution Report</h1>
  <p>Generated: ${summary.endTime} | Duration: ${summary.durationMs} ms</p>
  <div class="grid">
    <div class="card"><div>Total Tests</div><div class="val">${summary.total}</div></div>
    <div class="card"><div>Passed</div><div class="val" style="color:#059669">${summary.passed}</div></div>
    <div class="card"><div>Failed</div><div class="val" style="color:#dc2626">${summary.failed}</div></div>
    <div class="card"><div>Pass Rate</div><div class="val">${passRate}%</div></div>
  </div>
  <div class="card" style="max-width:420px;margin-bottom:24px;"><canvas id="chart"></canvas></div>
  <table>
    <thead><tr><th>ID</th><th>Module</th><th>Test Case</th><th>Status</th><th>Duration</th><th>Error</th></tr></thead>
    <tbody>
      ${summary.results
        .map(
          (r) =>
            `<tr><td>${r.id}</td><td>${r.module}</td><td>${r.title}</td><td class="${r.status}">${r.status}</td><td>${r.durationMs} ms</td><td>${r.error || '-'}</td></tr>`,
        )
        .join('')}
    </tbody>
  </table>
  <script>
    new Chart(document.getElementById('chart'), {
      type: 'doughnut',
      data: {
        labels: ['Passed', 'Failed', 'Skipped'],
        datasets: [{ data: [${summary.passed}, ${summary.failed}, ${summary.skipped}], backgroundColor: ['#10b981', '#ef4444', '#f59e0b'] }]
      }
    });
  </script>
</body>
</html>`;
  fs.writeFileSync(htmlPath, html);
}

module.exports = { generateApiReports };
