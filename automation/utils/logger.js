const fs = require('fs');
const path = require('path');

const logsDir = path.resolve(__dirname, '../../Test Results/Logs');
const localLogsDir = path.resolve(__dirname, '../logs');
fs.mkdirSync(logsDir, { recursive: true });
fs.mkdirSync(localLogsDir, { recursive: true });

const runLogFile = path.join(logsDir, `execution-${Date.now()}.log`);

function log(level, message) {
  const line = `[${new Date().toISOString()}] [${level}] ${message}`;
  console.log(line);
  fs.appendFileSync(runLogFile, `${line}\n`);
}

module.exports = {
  info: (msg) => log('INFO', msg),
  warn: (msg) => log('WARN', msg),
  error: (msg) => log('ERROR', msg),
  runLogFile,
};
