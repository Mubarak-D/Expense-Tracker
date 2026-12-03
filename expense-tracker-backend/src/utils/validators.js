const { body, query } = require('express-validator');

const { EXPENSE_CATEGORIES } = require('../models/Expense');

const MAX_DESCRIPTION = 200;
const MAX_AMOUNT = 1e9;

const optionalIf = (chain, optional) => (optional ? chain.optional() : chain);

const amountField = (name, message, { optional = false } = {}) =>
  optionalIf(body(name), optional)
    .not()
    .isArray()
    .withMessage(message)
    .bail()
    .isFloat({ gt: 0, max: MAX_AMOUNT })
    .withMessage(message);

const stringField = (name, label, max, { optional = false } = {}) =>
  optionalIf(body(name), optional)
    .isString()
    .withMessage(`${label} is required`)
    .bail()
    .trim()
    .notEmpty()
    .withMessage(optional ? `${label} cannot be empty` : `${label} is required`)
    .bail()
    .isLength({ max })
    .withMessage(`${label} must be at most ${max} characters`);

const descriptionField = (options) =>
  stringField('description', 'Description', MAX_DESCRIPTION, options);

const categoryField = (location = body) =>
  location('category')
    .optional()
    .isString()
    .withMessage('Invalid category')
    .bail()
    .isIn(EXPENSE_CATEGORIES)
    .withMessage('Invalid category');

const dateField = (name, message, { optional = false } = {}) =>
  optionalIf(body(name), optional)
    .isString()
    .withMessage(message)
    .bail()
    .isISO8601({ strict: true })
    .withMessage(message);

const monthField = (location = query) =>
  location('month')
    .optional()
    .isString()
    .withMessage('Month must be in YYYY-MM format')
    .bail()
    .matches(/^\d{4}-(0[1-9]|1[0-2])$/)
    .withMessage('Month must be in YYYY-MM format');

module.exports = {
  amountField,
  categoryField,
  dateField,
  descriptionField,
  monthField,
  stringField,
};
