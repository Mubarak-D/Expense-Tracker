const { Expense } = require('../models/Expense');
const { RecurringExpense } = require('../models/RecurringExpense');
const { applyTemplateCategory } = require('./feedbackService');
const { predictCategory } = require('./mlService');

const addMonths = (date, months = 1, anchorDay = new Date(date).getUTCDate()) => {
  const next = new Date(date);
  next.setUTCDate(1);
  next.setUTCMonth(next.getUTCMonth() + months);
  const lastDay = new Date(
    Date.UTC(next.getUTCFullYear(), next.getUTCMonth() + 1, 0)
  ).getUTCDate();
  next.setUTCDate(Math.min(anchorDay, lastDay));
  return next;
};

const listRecurringExpenses = (userId) => {
  return RecurringExpense.find({ userId }).sort({
    active: -1,
    nextRunDate: 1,
    createdAt: -1,
  });
};

const createRecurringExpense = async ({
  userId,
  amount,
  description,
  category,
  nextRunDate,
}) => {
  const template = new RecurringExpense({
    userId,
    amount,
    description,
    category,
    nextRunDate,
    anchorDay: new Date(nextRunDate).getUTCDate(),
  });

  return template.save();
};

const updateRecurringExpense = async ({ userId, id, updates }) => {
  if (updates.nextRunDate) {
    updates.anchorDay = new Date(updates.nextRunDate).getUTCDate();
  }

  return RecurringExpense.findOneAndUpdate(
    { _id: id, userId },
    { $set: updates },
    { new: true, runValidators: true }
  );
};

const deleteRecurringExpense = (userId, id) => {
  return RecurringExpense.findOneAndDelete({ _id: id, userId });
};

const conflict = (message) => Object.assign(new Error(message), { statusCode: 409 });

const postRecurringExpense = async ({ userId, id, date = new Date() }) => {
  const template = await RecurringExpense.findOne({ _id: id, userId });

  if (!template) {
    return null;
  }

  if (!template.active) {
    throw conflict('Recurring expense is inactive');
  }

  const prediction = await predictCategory(template.description);
  const anchorDay = template.anchorDay || template.nextRunDate.getUTCDate();
  const nextRunDate = addMonths(template.nextRunDate, 1, anchorDay);

  // Claim this period atomically: only one concurrent request can move nextRunDate on.
  const claimed = await RecurringExpense.findOneAndUpdate(
    { _id: id, userId, active: true, nextRunDate: template.nextRunDate },
    { $set: { nextRunDate, anchorDay, lastPostedAt: date } },
    { new: true }
  );

  if (!claimed) {
    throw conflict('Recurring expense was already posted');
  }

  const expense = new Expense({
    userId,
    amount: claimed.amount,
    description: claimed.description,
    date,
  });
  applyTemplateCategory(expense, prediction, claimed.category);

  try {
    await expense.save();
  } catch (error) {
    // Release the claim so the period can be posted again.
    await RecurringExpense.updateOne(
      { _id: id, userId, nextRunDate },
      { $set: { nextRunDate: template.nextRunDate, lastPostedAt: template.lastPostedAt } }
    );
    throw error;
  }

  return { expense, recurringExpense: claimed };
};

module.exports = {
  addMonths,
  createRecurringExpense,
  deleteRecurringExpense,
  listRecurringExpenses,
  postRecurringExpense,
  updateRecurringExpense,
};
