const express = require('express');
const { body, param } = require('express-validator');

const {
  editRecurringExpense,
  getRecurringExpenses,
  postNow,
  removeRecurringExpense,
  saveRecurringExpense,
} = require('../controllers/recurringExpenseController');
const { protect } = require('../middleware/authMiddleware');
const validateRequest = require('../middleware/validateRequest');
const {
  amountField,
  categoryField,
  dateField,
  descriptionField,
} = require('../utils/validators');

const router = express.Router();

router.use(protect);

const idValidator = param('id').isMongoId().withMessage('Invalid recurring expense id');
const recurringValidators = [
  amountField('amount', 'Amount must be greater than 0'),
  descriptionField(),
  categoryField(),
  dateField('nextRunDate', 'Next run date must be a valid ISO date'),
];

router.get('/', getRecurringExpenses);
router.post('/', recurringValidators, validateRequest, saveRecurringExpense);
router.post('/:id/post', [idValidator], validateRequest, postNow);
router.put(
  '/:id',
  [
    idValidator,
    amountField('amount', 'Amount must be greater than 0', { optional: true }),
    descriptionField({ optional: true }),
    categoryField(),
    dateField('nextRunDate', 'Next run date must be a valid ISO date', { optional: true }),
    body('active').optional().isBoolean().withMessage('Active must be true or false'),
  ],
  validateRequest,
  editRecurringExpense
);
router.delete('/:id', [idValidator], validateRequest, removeRecurringExpense);

module.exports = router;
