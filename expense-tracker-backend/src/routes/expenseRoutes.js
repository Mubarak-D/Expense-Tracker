const express = require('express');
const { param, query } = require('express-validator');

const {
  createExpense,
  deleteExpense,
  exportExpenseFeedback,
  getExpenseFeedbackSummary,
  getExpenses,
  getExpenseStats,
  predictExpenseCategory,
  updateExpense,
} = require('../controllers/expenseController');
const { protect } = require('../middleware/authMiddleware');
const validateRequest = require('../middleware/validateRequest');
const {
  amountField,
  categoryField,
  dateField,
  descriptionField,
  monthField,
} = require('../utils/validators');

const router = express.Router();

router.use(protect);

router.get('/stats', getExpenseStats);
router.get('/feedback/export', exportExpenseFeedback);
router.get('/feedback/summary', getExpenseFeedbackSummary);

router.get(
  '/',
  [
    monthField(),
    categoryField(query),
    query('sort').optional().isIn(['asc', 'desc']).withMessage('Sort must be asc or desc'),
  ],
  validateRequest,
  getExpenses
);

router.post('/predict', [descriptionField()], validateRequest, predictExpenseCategory);

router.post(
  '/',
  [
    amountField('amount', 'Amount must be a number greater than 0'),
    descriptionField(),
    categoryField(),
    dateField('date', 'Date must be a valid ISO date', { optional: true }),
  ],
  validateRequest,
  createExpense
);

router.put(
  '/:id',
  [
    param('id').isMongoId().withMessage('Invalid expense id'),
    amountField('amount', 'Amount must be a number greater than 0', { optional: true }),
    descriptionField({ optional: true }),
    categoryField(),
    dateField('date', 'Date must be a valid ISO date', { optional: true }),
  ],
  validateRequest,
  updateExpense
);

router.delete(
  '/:id',
  [param('id').isMongoId().withMessage('Invalid expense id')],
  validateRequest,
  deleteExpense
);

module.exports = router;
