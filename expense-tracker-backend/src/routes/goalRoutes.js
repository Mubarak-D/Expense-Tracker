const express = require('express');
const { body } = require('express-validator');

const { getCurrentGoal, saveGoal } = require('../controllers/goalController');
const { protect } = require('../middleware/authMiddleware');
const validateRequest = require('../middleware/validateRequest');
const { amountField, monthField } = require('../utils/validators');

const router = express.Router();

router.use(protect);

router.post(
  '/',
  [monthField(body), amountField('monthlyLimit', 'Monthly limit must be greater than 0')],
  validateRequest,
  saveGoal
);

router.get('/current', [monthField()], validateRequest, getCurrentGoal);

module.exports = router;
