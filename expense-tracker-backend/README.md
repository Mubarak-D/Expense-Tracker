# ETML Backend API

Node.js/Express API for ETML. It handles authentication, expense storage,
ML category prediction calls, dashboard statistics, and feedback export for
future model retraining.

## Setup

```bash
npm install
cp .env.example .env
# set JWT_SECRET in .env (the server will not start with the placeholder):
node -e "console.log(require('crypto').randomBytes(48).toString('hex'))"
npm run dev
```

## Tests

```bash
npm test

# also run the database integration test (use a throwaway database; it is dropped)
MONGO_URI_TEST=mongodb://localhost:27017/etml_test npm test
```

Seed a complete demo account for local demos and screenshots:

```bash
npm run seed:demo
```

Default demo login:

```text
demo@etml.app
password123
```

Example `.env`:

```text
MONGO_URI=mongodb://localhost:27017/etml
JWT_SECRET=<your random secret>
JWT_EXPIRES_IN=7d
ML_SERVICE_URL=http://127.0.0.1:8000
PORT=5000
# optional
CORS_ORIGIN=http://localhost:8080
AUTH_RATE_LIMIT=20
```

Stack traces appear in error responses only when `NODE_ENV=development`. Auth
routes are rate limited per IP (in memory, per process); behind a reverse proxy
configure Express `trust proxy` so clients are not counted as one IP.

## Endpoints

Authentication:

```http
POST /api/auth/register
POST /api/auth/login
```

Expenses:

```http
GET    /api/expenses
POST   /api/expenses
POST   /api/expenses/predict
PUT    /api/expenses/:id
DELETE /api/expenses/:id
```

Dashboard and feedback:

```http
GET /api/expenses/stats
GET /api/expenses/feedback/export
GET /api/expenses/feedback/summary
```

All expense, stats, and feedback endpoints require:

```http
Authorization: Bearer <token>
```

Amounts must be greater than 0 and descriptions at most 200 characters.

`POST /api/expenses/predict` takes `{ "description": "..." }` and returns
`{ category, confidence, all_probabilities, available }`. If the ML service is
down it returns `Other`, `0`, `{}` and `available: false`.

`POST /api/recurring-expenses/:id/post` returns 409 for inactive templates and
for concurrent duplicate posts.

## ML Feedback Rules

When ML prediction is accepted:

```json
{
  "corrected": false,
  "correctionSource": "ml",
  "correctedAt": null
}
```

When the user manually changes the category:

```json
{
  "corrected": true,
  "correctionSource": "manual",
  "correctedAt": "2026-04-28T10:30:00.000Z"
}
```

The backend preserves the original `predictedCategory` and
`predictionConfidence` so corrections can be exported for future offline
retraining.

No correction is recorded when the ML service gave no prediction, or for
automatic recurring posts. Editing a description keeps a user-chosen category.
