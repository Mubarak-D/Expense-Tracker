const test = require('node:test');
const assert = require('node:assert/strict');

const assertEnv = require('../src/config/assertEnv');
const {
  applyCategoryFeedback,
  applyDescriptionChange,
  applyTemplateCategory,
} = require('../src/services/feedbackService');
const { getCurrentMonth, getStatus } = require('../src/services/goalService');
const { addMonths } = require('../src/services/recurringExpenseService');

const day = (value) => value.toISOString().slice(0, 10);
const up = { category: 'Food', confidence: 0.9, available: true };
const down = { category: 'Other', confidence: 0, available: false };
const predicted = (extra) => ({
  category: 'Food',
  predictedCategory: 'Food',
  predictionConfidence: 0.9,
  corrected: false,
  correctionSource: 'ml',
  ...extra,
});

test('addMonths keeps the anchor day across short months', () => {
  const feb = addMonths(new Date('2026-01-31T12:00:00Z'), 1, 31);
  assert.equal(day(feb), '2026-02-28');
  assert.equal(day(addMonths(feb, 1, 31)), '2026-03-31');
  assert.equal(day(addMonths(new Date('2028-01-31T12:00:00Z'))), '2028-02-29');
  assert.equal(day(addMonths(new Date('2026-12-15T12:00:00Z'))), '2027-01-15');
});

test('category feedback records corrections only against a real prediction', () => {
  const real = predicted();
  applyCategoryFeedback(real, 'Bills');
  assert.equal(real.corrected, true);

  const none = predicted({ predictedCategory: 'Other', predictionConfidence: 0 });
  applyCategoryFeedback(none, 'Bills');
  assert.equal(none.corrected, false);
  assert.equal(none.correctionSource, 'manual');
});

test('description change never loses the user category', () => {
  const corrected = predicted({ category: 'Bills', corrected: true, correctionSource: 'manual' });
  applyDescriptionChange(corrected, { ...up, category: 'Health' });
  assert.equal(corrected.category, 'Bills');
  assert.equal(corrected.corrected, true);

  const auto = predicted();
  applyDescriptionChange(auto, { ...up, category: 'Health' });
  assert.equal(auto.category, 'Health');

  const offline = predicted();
  applyDescriptionChange(offline, down);
  assert.equal(offline.category, 'Food');
  assert.equal(offline.corrected, false);
  applyDescriptionChange(offline, down, 'Bills');
  assert.equal(offline.category, 'Bills');
  assert.equal(offline.corrected, false);
});

test('recurring posts keep the template category and are never corrections', () => {
  for (const prediction of [up, down]) {
    const expense = {};
    applyTemplateCategory(expense, prediction, 'Bills');
    assert.equal(expense.category, 'Bills');
    assert.equal(expense.corrected, false);
    assert.equal(expense.correctionSource, 'manual');
  }
});

test('goal status thresholds and UTC month key', () => {
  assert.deepEqual([79, 80, 100, 101].map(getStatus), ['on_track', 'warning', 'warning', 'over_budget']);
  assert.equal(getCurrentMonth(new Date('2026-01-31T23:59:59Z')), '2026-01');
});

test('startup rejects a missing or placeholder JWT secret', () => {
  assert.throws(() => assertEnv({}));
  assert.throws(() => assertEnv({ JWT_SECRET: 'replace_with_secure_secret' }));
  assert.doesNotThrow(() => assertEnv({ JWT_SECRET: 'a-real-secret' }));
});
