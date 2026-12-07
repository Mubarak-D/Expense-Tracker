# ETML: Expense Tracker with ML categorisation

A full-stack expense tracker. A Flutter app talks to a Node.js API, and the API asks a small FastAPI service to guess each expense's category from its description.

## Features

- Register and log in with JWT auth. The app keeps the token in secure storage.
- Add, edit, delete and list expenses.
- Category prediction from the description (Food, Transport, Bills, Shopping, Health, Entertainment, Education, Other).
- Manual category correction. Corrections are stored as feedback and can be exported for offline retraining. The model does not retrain on its own.
- Insights screen: monthly totals, category breakdown, last 30 days trend.
- Monthly budget goals with progress.
- Recurring expense templates that you post into the ledger.
- Local search and category filters on the ledger.
- Demo seed data for walkthroughs and QA.

## How it fits together

```text
Flutter app --REST + JWT--> Node.js / Express / MongoDB --/predict--> FastAPI + scikit-learn
```

The ML service is only called by the backend. The model is TF-IDF plus Multinomial Naive Bayes with calibrated probabilities. Cross-validation accuracy is about 0.72, so low-confidence guesses are meant to be confirmed by the user. Details are in `expense-ml-service/README.md`.

## Tech stack

- Mobile/web: Flutter, Riverpod, Dio, flutter_secure_storage
- API: Node.js, Express, Mongoose (MongoDB), express-validator, express-rate-limit
- ML: Python, FastAPI, scikit-learn, pandas, joblib

## Getting started

Start each part in its own terminal. You need MongoDB, Node, Python and Flutter.

```bash
# 1. ML service (http://127.0.0.1:8000)
cd expense-ml-service
python -m venv venv && source venv/bin/activate
pip install -r requirements.txt
python train_model.py
uvicorn app.main:app --reload

# 2. API (port 5000)
cd expense-tracker-backend
npm install
cp .env.example .env     # set JWT_SECRET: the server refuses to start with the placeholder
npm run dev
npm run seed:demo        # optional demo account and data

# 3. App
cd etml_mobile
flutter pub get
flutter run -d chrome
```

Environment variables (backend, names only): `PORT`, `MONGO_URI`, `JWT_SECRET`, `JWT_EXPIRES_IN`, `ML_SERVICE_URL`. Optional: `CORS_ORIGIN`, `AUTH_RATE_LIMIT`, `NODE_ENV`.

## Tests

```bash
cd expense-tracker-backend && npm test          # set MONGO_URI_TEST to include the integration test
cd expense-ml-service && pip install -r requirements-dev.txt && python train_model.py && python -m pytest -q
cd etml_mobile && flutter analyze && flutter test
```

GitHub Actions runs the same checks (plus `flutter build web`) on every push and pull request.

## Project structure

```text
expense-ml-service/       FastAPI service, training and evaluation scripts, datasets
expense-tracker-backend/  Express API: routes, controllers, models, services
etml_mobile/              Flutter app: screens, providers, widgets
PHASE2..PHASE7_*.md       Design notes per feature (feedback, insights, goals, recurring, filters, seed data)
DEMO_DATA.md              Demo account and verification flow
```

## Status

Portfolio project, built in phases. Not deployed as a hosted service.
