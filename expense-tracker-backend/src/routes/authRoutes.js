const express = require('express');
const { body } = require('express-validator');
const { rateLimit } = require('express-rate-limit');

const { login, register } = require('../controllers/authController');
const validateRequest = require('../middleware/validateRequest');
const { stringField } = require('../utils/validators');

const router = express.Router();

// ponytail: in-memory, per-process counter; use a shared store if running several instances.
router.use(
  rateLimit({
    windowMs: 15 * 60 * 1000,
    limit: Number(process.env.AUTH_RATE_LIMIT) || 20,
    standardHeaders: 'draft-7',
    legacyHeaders: false,
    message: { success: false, message: 'Too many attempts, please try again later' },
  })
);

const emailField = () =>
  body('email')
    .isString()
    .withMessage('Valid email is required')
    .bail()
    .isEmail()
    .withMessage('Valid email is required')
    .normalizeEmail();

router.post(
  '/register',
  [
    stringField('name', 'Name', 100),
    emailField(),
    body('password')
      .isString()
      .withMessage('Password must be at least 6 characters')
      .bail()
      .isLength({ min: 6 })
      .withMessage('Password must be at least 6 characters'),
  ],
  validateRequest,
  register
);

router.post(
  '/login',
  [
    emailField(),
    body('password')
      .isString()
      .withMessage('Password is required')
      .bail()
      .notEmpty()
      .withMessage('Password is required'),
  ],
  validateRequest,
  login
);

module.exports = router;
