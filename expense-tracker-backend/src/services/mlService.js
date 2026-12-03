const axios = require('axios');

const { EXPENSE_CATEGORIES } = require('../models/Expense');

const fallbackPrediction = {
  category: 'Other',
  confidence: 0,
  allProbabilities: {},
  available: false,
};

const predictCategory = async (description) => {
  try {
    const baseUrl = process.env.ML_SERVICE_URL || 'http://localhost:8000';
    const response = await axios.post(
      `${baseUrl}/predict`,
      { description },
      {
        timeout: 5000,
      }
    );

    const category = response.data?.category;

    if (!EXPENSE_CATEGORIES.includes(category)) {
      return fallbackPrediction;
    }

    const confidence = Number(response.data?.confidence);

    return {
      category,
      confidence: Number.isFinite(confidence) ? Math.min(Math.max(confidence, 0), 1) : 0,
      allProbabilities: response.data?.all_probabilities || {},
      available: true,
    };
  } catch (error) {
    return fallbackPrediction;
  }
};

module.exports = {
  predictCategory,
};
