import http from 'k6/http';
import { check, sleep } from 'k6';

const BASE_URL = __ENV.API_BASE_URL || 'http://localhost:8080';

export const options = {
  vus: Number(__ENV.K6_VUS || 100),
  duration: __ENV.K6_DURATION || '1m',
  thresholds: {
    http_req_failed: ['rate<0.05'],
    http_req_duration: ['p(95)<1500'],
  },
};

export function setup() {
  const email = `k6_load_${Date.now()}@studyspark.test`;
  const password = 'K6LoadTest@2026';
  const regRes = http.post(
    `${BASE_URL}/api/auth/register`,
    JSON.stringify({
      full_name: 'k6 Load User',
      email,
      password,
      university: 'LoadTest University',
    }),
    { headers: { 'Content-Type': 'application/json' } },
  );

  let token = '';
  if (regRes.status === 201) {
    token = regRes.json('data.access_token');
    // Seed 2 safe records for realistic read traffic
    http.post(
      `${BASE_URL}/api/subjects`,
      JSON.stringify({ name: 'Load Test Subject', code: 'LT101' }),
      { headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${token}` } },
    );
    http.post(
      `${BASE_URL}/api/tasks`,
      JSON.stringify({ title: 'k6 Baseline Task', priority: 'medium' }),
      { headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${token}` } },
    );
  }
  return { token };
}

export default function (data) {
  const headers = {
    'Content-Type': 'application/json',
    Authorization: `Bearer ${data.token}`,
  };

  const health = http.get(`${BASE_URL}/api/health`);
  check(health, { 'health status 200': (r) => r.status === 200 });

  if (data.token) {
    const dash = http.get(`${BASE_URL}/api/dashboard`, { headers });
    check(dash, { 'dashboard status 200': (r) => r.status === 200 });

    const tasks = http.get(`${BASE_URL}/api/tasks?limit=20`, { headers });
    check(tasks, { 'tasks status 200': (r) => r.status === 200 });

    const analytics = http.get(`${BASE_URL}/api/analytics?range=7d`, { headers });
    check(analytics, { 'analytics status 200': (r) => r.status === 200 });

    const focus = http.get(`${BASE_URL}/api/focus-sessions/stats`, { headers });
    check(focus, { 'focus stats status 200': (r) => r.status === 200 });
  }

  sleep(0.5);
}

export function handleSummary(data) {
  return {
    'k6-summary.json': JSON.stringify(data, null, 2),
  };
}
