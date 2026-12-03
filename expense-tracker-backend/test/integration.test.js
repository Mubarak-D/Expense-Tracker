// Runs only against a throwaway database: MONGO_URI_TEST=mongodb://localhost:27017/etml_test npm test
const test = require('node:test');
const assert = require('node:assert/strict');

const uri = process.env.MONGO_URI_TEST;

test('API against MongoDB', { skip: !uri && 'MONGO_URI_TEST not set' }, async (t) => {
  process.env.JWT_SECRET = 'test-secret';
  process.env.ML_SERVICE_URL = 'http://127.0.0.1:1';

  const mongoose = require('mongoose');
  const app = require('../src/app');

  await mongoose.connect(uri, { serverSelectionTimeoutMS: 5000 });
  await mongoose.connection.dropDatabase();
  const server = app.listen(0);
  await new Promise((resolve) => server.once('listening', resolve));

  t.after(async () => {
    server.close();
    await mongoose.connection.dropDatabase();
    await mongoose.disconnect();
  });

  const call = async (method, path, token, body) => {
    const response = await fetch(`http://127.0.0.1:${server.address().port}${path}`, {
      method,
      headers: {
        'Content-Type': 'application/json',
        ...(token && { Authorization: `Bearer ${token}` }),
      },
      body: body && JSON.stringify(body),
    });
    return { status: response.status, body: await response.json() };
  };

  const register = async (email) => {
    const result = await call('POST', '/api/auth/register', null, {
      name: 'Test',
      email,
      password: 'password123',
    });
    assert.equal(result.status, 201);
    return result.body.token;
  };

  const alice = await register('alice@example.com');
  const bob = await register('bob@example.com');

  const created = await call('POST', '/api/expenses', alice, {
    amount: 12.5,
    description: 'electric bill',
    category: 'Bills',
  });
  assert.equal(created.status, 201);
  assert.equal(created.body.expense.category, 'Bills');
  assert.equal(created.body.expense.corrected, false);
  const { _id } = created.body.expense;

  const edited = await call('PUT', `/api/expenses/${_id}`, alice, { description: 'water bill' });
  assert.equal(edited.body.expense.category, 'Bills');
  assert.equal(edited.body.expense.corrected, false);

  const predicted = await call('POST', '/api/expenses/predict', alice, { description: 'taxi' });
  assert.equal(predicted.body.available, false);

  const template = await call('POST', '/api/recurring-expenses', alice, {
    amount: 100,
    description: 'rent',
    category: 'Bills',
    nextRunDate: '2026-01-31T12:00:00.000Z',
  });
  assert.equal(template.status, 201);
  const path = `/api/recurring-expenses/${template.body.recurringExpense._id}`;

  const posts = await Promise.all([
    call('POST', `${path}/post`, alice),
    call('POST', `${path}/post`, alice),
  ]);
  assert.deepEqual(posts.map((p) => p.status).sort(), [201, 409]);
  const posted = posts.find((p) => p.status === 201).body;
  assert.equal(posted.expense.category, 'Bills');
  assert.equal(posted.expense.corrected, false);
  assert.match(posted.recurringExpense.nextRunDate, /^2026-02-28T12/);
  const march = await call('POST', `${path}/post`, alice);
  assert.match(march.body.recurringExpense.nextRunDate, /^2026-03-31T12/);

  await call('PUT', path, alice, { active: false });
  assert.equal((await call('POST', `${path}/post`, alice)).status, 409);

  assert.equal((await call('GET', '/api/expenses', bob)).body.expenses.length, 0);
  assert.equal((await call('PUT', `/api/expenses/${_id}`, bob, { amount: 1 })).status, 404);
  assert.equal((await call('DELETE', `/api/expenses/${_id}`, bob)).status, 404);
  assert.equal((await call('POST', `${path}/post`, bob)).status, 404);
  assert.equal((await call('DELETE', path, bob)).status, 404);
  assert.equal((await call('GET', '/api/expenses', alice)).body.expenses.length, 3);

  const summary = await call('GET', '/api/expenses/feedback/summary', alice);
  assert.equal(summary.body.totalCorrections, 0);
});
