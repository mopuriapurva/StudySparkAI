const fs = require('fs');
const path = require('path');
const ExcelJS = require('exceljs');

const summaryPath = path.join(__dirname, 'k6-summary.json');
if (!fs.existsSync(summaryPath)) {
  console.error('k6-summary.json not found. Run k6 run load-test.js first.');
  process.exit(1);
}

const raw = JSON.parse(fs.readFileSync(summaryPath, 'utf8'));
const m = raw.metrics || {};
const reqs = m.http_reqs?.values || {};
const dur = m.http_req_duration?.values || {};
const failed = m.http_req_failed?.values || {};
const checks = m.checks?.values || {};
const vus = m.vus_max?.values || m.vus?.values || {};

const rows = [
  {
    metric: 'Total Requests',
    value: reqs.count ?? 0,
    unit: 'requests',
    explanation: 'Total HTTP requests executed across all virtual users during the 1-minute test.',
  },
  {
    metric: 'Requests Per Second (RPS)',
    value: Number((reqs.rate ?? 0).toFixed(2)),
    unit: 'req/s',
    explanation: 'Sustained throughput achieved by the StudySpark Dart Shelf + PostgreSQL backend.',
  },
  {
    metric: 'Max Virtual Users',
    value: vus.max ?? vus.value ?? 100,
    unit: 'VUs',
    explanation: 'Peak concurrent virtual users simulating active student traffic.',
  },
  {
    metric: 'Average Response Time',
    value: Number((dur.avg ?? 0).toFixed(2)),
    unit: 'ms',
    explanation: 'Mean HTTP request round-trip latency.',
  },
  {
    metric: 'Minimum Response Time',
    value: Number((dur.min ?? 0).toFixed(2)),
    unit: 'ms',
    explanation: 'Fastest observed HTTP response latency.',
  },
  {
    metric: 'Median Response Time (p50)',
    value: Number((dur.med ?? 0).toFixed(2)),
    unit: 'ms',
    explanation: '50th percentile response time; half of all requests completed faster than this.',
  },
  {
    metric: 'p90 Latency',
    value: Number((dur['p(90)'] ?? 0).toFixed(2)),
    unit: 'ms',
    explanation: '90% of requests completed within this latency.',
  },
  {
    metric: 'p95 Latency (Threshold < 1500ms)',
    value: Number((dur['p(95)'] ?? 0).toFixed(2)),
    unit: 'ms',
    explanation: '95% of requests completed within this latency; SLA threshold is < 1500ms.',
  },
  {
    metric: 'Maximum Response Time',
    value: Number((dur.max ?? 0).toFixed(2)),
    unit: 'ms',
    explanation: 'Slowest observed HTTP request latency.',
  },
  {
    metric: 'Failed Request Rate (Threshold < 5%)',
    value: Number(((failed.rate ?? 0) * 100).toFixed(4)),
    unit: '%',
    explanation: 'Percentage of HTTP requests that failed or returned non-2xx/3xx status.',
  },
  {
    metric: 'Assertion Check Pass Rate',
    value: Number((((checks.passes ?? 0) / Math.max(1, (checks.passes ?? 0) + (checks.fails ?? 0))) * 100).toFixed(2)),
    unit: '%',
    explanation: 'Percentage of k6 response status assertions that passed.',
  },
];

async function generate() {
  const wb = new ExcelJS.Workbook();
  const ws = wb.addWorksheet('k6 Load Test Summary');
  ws.columns = [
    { header: 'Metric', key: 'metric', width: 38 },
    { header: 'Measured Value', key: 'value', width: 18 },
    { header: 'Unit', key: 'unit', width: 12 },
    { header: 'Metric Explanation', key: 'explanation', width: 72 },
  ];
  const header = ws.getRow(1);
  header.font = { bold: true, color: { argb: 'FFFFFFFF' } };
  header.fill = { type: 'pattern', pattern: 'solid', fgColor: { argb: 'FF4F46E5' } };
  ws.views = [{ state: 'frozen', ySplit: 1 }];
  ws.autoFilter = 'A1:D1';
  ws.addRows(rows);

  const thSheet = wb.addWorksheet('Threshold Evaluation');
  thSheet.columns = [
    { header: 'Metric', key: 'metric', width: 28 },
    { header: 'Threshold', key: 'threshold', width: 22 },
    { header: 'Observed', key: 'observed', width: 20 },
    { header: 'Status', key: 'status', width: 14 },
  ];
  thSheet.getRow(1).font = { bold: true, color: { argb: 'FFFFFFFF' } };
  thSheet.getRow(1).fill = { type: 'pattern', pattern: 'solid', fgColor: { argb: 'FF0D9488' } };
  const p95 = dur['p(95)'] ?? 0;
  const failRate = failed.rate ?? 0;
  thSheet.addRows([
    {
      metric: 'http_req_failed',
      threshold: 'rate < 0.05',
      observed: Number(failRate.toFixed(5)),
      status: failRate < 0.05 ? 'PASS' : 'FAIL',
    },
    {
      metric: 'http_req_duration',
      threshold: 'p(95) < 1500ms',
      observed: `${p95.toFixed(2)} ms`,
      status: p95 < 1500 ? 'PASS' : 'FAIL',
    },
  ]);

  await wb.xlsx.writeFile(path.join(__dirname, 'k6-load-test-report.xlsx'));

  const html = `<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8" />
  <title>StudySpark k6 Load Test Report</title>
  <script src="https://cdn.jsdelivr.net/npm/chart.js"></script>
  <style>
    body { font-family: system-ui, sans-serif; margin: 24px; background: #f8fafc; color: #0f172a; }
    .grid { display: grid; grid-template-columns: repeat(auto-fit, minmax(190px, 1fr)); gap: 16px; margin-bottom: 24px; }
    .card { background: #fff; border: 1px solid #e2e8f0; border-radius: 12px; padding: 16px; }
    .val { font-size: 26px; font-weight: 700; color: #4f46e5; }
    table { width: 100%; border-collapse: collapse; background: #fff; border-radius: 12px; overflow: hidden; margin-top: 20px; }
    th, td { padding: 10px 12px; border-bottom: 1px solid #e2e8f0; text-align: left; font-size: 14px; }
    th { background: #4f46e5; color: #fff; }
  </style>
</head>
<body>
  <h1>StudySpark k6 Baseline Load Test Report (100 VUs / 1 Minute)</h1>
  <div class="grid">
    <div class="card"><div>Total Requests</div><div class="val">${reqs.count ?? 0}</div></div>
    <div class="card"><div>Throughput</div><div class="val">${(reqs.rate ?? 0).toFixed(2)} req/s</div></div>
    <div class="card"><div>p95 Latency</div><div class="val">${p95.toFixed(2)} ms</div></div>
    <div class="card"><div>Failed Rate</div><div class="val">${(failRate * 100).toFixed(3)}%</div></div>
  </div>
  <div class="card" style="max-width:650px"><canvas id="latencyChart"></canvas></div>
  <table>
    <thead><tr><th>Metric</th><th>Value</th><th>Unit</th><th>Explanation</th></tr></thead>
    <tbody>${rows.map((r) => `<tr><td>${r.metric}</td><td><strong>${r.value}</strong></td><td>${r.unit}</td><td>${r.explanation}</td></tr>`).join('')}</tbody>
  </table>
  <script>
    new Chart(document.getElementById('latencyChart'), {
      type: 'bar',
      data: {
        labels: ['Min', 'Median (p50)', 'Average', 'p90', 'p95', 'Max'],
        datasets: [{
          label: 'Latency (ms)',
          data: [${(dur.min ?? 0).toFixed(2)}, ${(dur.med ?? 0).toFixed(2)}, ${(dur.avg ?? 0).toFixed(2)}, ${(dur['p(90)'] ?? 0).toFixed(2)}, ${(dur['p(95)'] ?? 0).toFixed(2)}, ${(dur.max ?? 0).toFixed(2)}],
          backgroundColor: '#4f46e5'
        }]
      }
    });
  </script>
</body>
</html>`;
  fs.writeFileSync(path.join(__dirname, 'k6-load-test-report.html'), html);
  console.log('Generated k6-load-test-report.xlsx and k6-load-test-report.html');
}

generate();
