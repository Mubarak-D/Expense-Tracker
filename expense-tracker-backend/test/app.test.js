// HTTP-level tests with no database and no ML service.
const test = require('node:test');
const assert = require('node:assert/strict');

process.env.JWT_SECRET = 'test-secret';
process.env.ML_SERVICE_URL = 'http://127.0.0.1:1';
process.env.AUTH_RATE_LIMIT = '8';
delete process.env.NODE_ENV;

const app = require('../src/app');
const User = require('../src/models/User');
const generateToken = require('../src/utils/generateToken');

let server;
let base;

test.before(async () => {
  server = app.listen(0);
  await new Promise((resolve) => server.once('listening', resolve));
  base = `http://127.0.0.1:${server.address().port}`;
});
test.after(() => server.close());

const call = async (path, { body, raw, token, method = body || raw ? 'POST' : 'GET' } = {}) => {
  const response = await fetch(base + path, {
    method,
    headers: {
      'Content-Type': 'application/json',
      ...(token && { Authorization: `Bearer ${token}` }),
    },
    body: raw ?? (body && JSON.stringify(body)),
  });
  return { status: response.status, body: await response.json() };
};

const asUser = (t) => {
  t.mock.method(User, 'findById', async () => ({ _id: '0123456789abcdef01234567' }));
  return generateToken('0123456789abcdef01234567');
};

test('protected routes need a valid token', async () => {
  assert.equal((await call('/api/expenses')).status, 401);
  assert.equal((await call('/api/expenses', { token: 'junk' })).status, 401);
});

test('database faults are 500 with no detail or stack', async (t) => {
  const token = asUser(t);
  User.findById.mock.mockImplementation(async () => {
    throw new Error('secret db detail');
  });
  t.mock.method(console, 'error', () => {});
  const result = await call('/api/expenses', { token });
  assert.equal(result.status, 500);
  assert.deepEqual(result.body, { success: false, message: 'Server error' });
});

test('predict falls back when the ML service is down', async (t) => {
  const result = await call('/api/expenses/predict', {
    token: asUser(t),
    body: { description: 'lunch' },
  });
  assert.equal(result.status, 200);
  assert.deepEqual(result.body, {
    category: 'Other',
    confidence: 0,
    all_probabilities: {},
    available: false,
  });
});

test('expense input is validated', async (t) => {
  const token = asUser(t);
  const bad = [
    { description: 123 },
    { description: ['a'] },
    { description: '   ' },
    { description: 'x'.repeat(201) },
  ];
  for (const body of bad) {
    assert.equal((await call('/api/expenses/predict', { token, body })).status, 400);
  }
  for (const amount of [0, -1, 1e12, [5], 'abc']) {
    const result = await call('/api/expenses', { token, body: { amount, description: 'ok' } });
    assert.equal(result.status, 400, `amount ${JSON.stringify(amount)}`);
  }
  const category = await call('/api/expenses', {
    token,
    body: { amount: 1, description: 'ok', category: ['Food'] },
  });
  assert.equal(category.status, 400);
});

test('auth validates types, hides stacks and is rate limited', async () => {
  const typed = await call('/api/auth/login', {
    body: { email: 'a@b.co', password: { $ne: null } },
  });
  assert.equal(typed.status, 400);

  const malformed = await call('/api/auth/login', { raw: '{bad' });
  assert.equal(malformed.status, 400);
  assert.equal(malformed.body.stack, undefined);

  let last;
  for (let attempt = 0; attempt < 10; attempt += 1) {
    last = await call('/api/auth/login', { body: {} });
  }
  assert.equal(last.status, 429);
  assert.equal(last.body.success, false);
});
