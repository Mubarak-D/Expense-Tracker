# ETML - Expense Tracker with ML Categorization

ETML is a full-stack expense tracker with machine-learning category
prediction, manual correction feedback, and a polished Flutter dashboard.

The project is organized as a monorepo:

```text
ETML/
|-- expense-ml-service/       FastAPI + scikit-learn categorization service
|-- expense-tracker-backend/  Node.js/Express/MongoDB API
|-- etml_mobile/              Flutter app
|-- PHASE2_FEEDBACK_PIPELINE.md
|-- PHASE3_INSIGHTS_DASHBOARD.md
|-- PHASE4_BUDGET_GOALS.md
|-- PHASE5_RECURRING_EXPENSES.md
|-- PHASE6_LEDGER_FILTERS.md
|-- PHASE7_DEMO_SEED_DATA.md
|-- DEMO_DATA.md
`-- README.md
```

## Current Features

- User registration and login with JWT authentication
- Secure token storage in the Flutter app
- Expense creation, editing, deletion and transaction listing
- ML category prediction from expense descriptions
- Manual category correction
- Correction metadata for future retraining
- Feedback export and summary endpoints
- Flutter ML feedback card and export action
- Flutter Insights dashboard with monthly totals, category breakdown, and
  last-30-days trend
- Monthly budget goals with progress and achievement states
- Recurring expense templates that can be posted into the ledger
- Local ledger search and category filters
- Demo seed data for portfolio screenshots, walkthroughs, and QA

## Architecture

```text
Flutter app
   |
   | REST + JWT
   v
Node.js backend
   |
   | /predict
   v
FastAPI ML service (called only by the backend)
   |
   v
scikit-learn expense classifier
```

The model does not retrain automatically when a user corrects a category.
Corrections are stored as feedback data and can be exported for future offline
retraining.

## Backend

```bash
cd expense-tracker-backend
npm install
cp .env.example .env
# set JWT_SECRET in .env: the server refuses to start with the placeholder
npm run dev
```

Load a realistic demo account:

```bash
cd expense-tracker-backend
npm run seed:demo
```

Default demo login:

```text
demo@etml.app
password123
```

Important endpoints:

```http
POST /api/auth/register
POST /api/auth/login
GET  /api/expenses
POST /api/expenses
POST /api/expenses/predict
PUT  /api/expenses/:id
DELETE /api/expenses/:id
GET  /api/expenses/stats
GET  /api/expenses/feedback/export
GET  /api/expenses/feedback/summary
POST /api/goals
GET  /api/goals/current
GET  /api/recurring-expenses
POST /api/recurring-expenses
POST /api/recurring-expenses/:id/post
DELETE /api/recurring-expenses/:id
```

## ML Service

```bash
cd expense-ml-service
python -m venv venv
source venv/bin/activate        # Windows: .\venv\Scripts\Activate.ps1
pip install -r requirements.txt
python train_model.py
uvicorn app.main:app --reload
```

Default service URL:

```text
http://127.0.0.1:8000
```

## Flutter App

```bash
cd etml_mobile
flutter pub get
flutter run -d chrome
```

For web builds:

```bash
flutter build web
```

## Verification

Useful checks:

```bash
cd etml_mobile
flutter analyze
flutter test
flutter build web
```

```bash
cd expense-tracker-backend
npm test    # set MONGO_URI_TEST to a throwaway database to include the integration test
```

```bash
cd expense-ml-service
pip install -r requirements-dev.txt
python train_model.py
python -m pytest -q
```

GitHub Actions runs all three on every push and pull request.

## Documentation

- `PHASE2_FEEDBACK_PIPELINE.md` documents correction metadata, export, and
  summary behavior.
- `PHASE3_INSIGHTS_DASHBOARD.md` documents the Flutter Insights dashboard.
- `PHASE4_BUDGET_GOALS.md` documents monthly budget goals and progress.
- `PHASE5_RECURRING_EXPENSES.md` documents recurring expense templates.
- `PHASE6_LEDGER_FILTERS.md` documents local ledger search and filters.
- `PHASE7_DEMO_SEED_DATA.md` documents the demo seed data workflow.
- `DEMO_DATA.md` documents the launch-ready demo account and verification flow.
