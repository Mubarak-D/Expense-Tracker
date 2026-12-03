# Expense Tracker ML Categorization Service

A Python FastAPI microservice that predicts an expense category from a short text description.

## Tech Stack

- Python
- FastAPI
- scikit-learn
- pandas
- joblib
- uvicorn

## Folder Structure

```text
expense-ml-service/
|-- app/
|   |-- main.py
|   |-- schemas.py
|   |-- text.py
|   `-- model_loader.py
|-- data/
|   |-- expenses.csv
|   |-- holdout.csv
|   |-- dev.csv
|   `-- final.csv
|-- tests/
|-- models/
|   `-- .gitkeep
|-- .gitignore
|-- train_model.py
|-- evaluate.py
|-- requirements.txt
|-- requirements-dev.txt
`-- README.md
```

## Categories

The model predicts one of these categories:

- Food
- Transport
- Bills
- Shopping
- Health
- Entertainment
- Education
- Other

## How The Model Works

`train_model.py` loads labeled descriptions from `data/expenses.csv`, prints a
report on a 20% split, then fits the final model on every row. The pipeline is
`TfidfVectorizer` (which does all text normalisation, so training and serving
match) followed by `MultinomialNB(alpha=0.1)` with sigmoid calibration.

## Evaluation

```bash
python evaluate.py          # cross-validation, holdout and dev sets
python evaluate.py --final  # also the final check; don't tune against it
```

| Set | Metric | Previous model | Current model |
|---|---|---|---|
| Cross-validation | accuracy | 0.706 | 0.720 |
| Cross-validation | confident (0.60+) and wrong | 13.8% | 13.4% |
| `dev.csv` (120 rows) | accuracy | 0.792 | 0.958 |
| `dev.csv` | asks the user to confirm | 25% | 6% |
| `final.csv` (80 rows) | accuracy | 0.863 | 0.988 |
| `final.csv` | confident and wrong | 5.0% | 0% |

The change is 159 more training rows (mostly Sri Lankan merchants and everyday
wording) and apostrophe handling. The hand-written sets were written by the same
author as the new rows and share many merchant names with them, so they show
coverage of familiar wording, not accuracy on unseen merchants. Cross-validation
is the better guide there: about 1 in 4 phrasings the model has never seen is
still wrong. Its folds changed with the new rows, so compare it loosely.

Gym memberships are labelled Health and streaming services Entertainment,
matching the app's demo data.

## Retrain With User Corrections

Save the response of `GET /api/expenses/feedback/export` to a file, then:

```bash
python train_model.py --feedback feedback.json
```

A running service picks up the new model file on its next request.

## Tests

```bash
pip install -r requirements-dev.txt
python -m pytest
```

## Setup

Run these commands from inside the `expense-ml-service` folder:

```bash
python -m venv venv
```

On Windows PowerShell:

```bash
.\venv\Scripts\Activate.ps1
```

On macOS or Linux:

```bash
source venv/bin/activate
```

Install dependencies:

```bash
pip install -r requirements.txt
```

## Train The Model

```bash
python train_model.py
```

This creates:

```text
models/expense_classifier.joblib
```

The trained model file is ignored by Git because it is generated from the dataset and training script.

## Run FastAPI

```bash
uvicorn app.main:app --reload
```

The service will run at:

```text
http://127.0.0.1:8000
```

Interactive API docs are available at:

```text
http://127.0.0.1:8000/docs
```

## API Endpoints

### Health Check

```http
GET /health
```

Returns `{"status": "ok"}`, or HTTP 503 if no trained model is available.

### Predict Category

```http
POST /predict
```

Example request:

```json
{
  "description": "uber ride home"
}
```

Example response:

```json
{
  "category": "Transport",
  "confidence": 0.88,
  "all_probabilities": {
    "Bills": 0.01,
    "Education": 0.01,
    "Entertainment": 0.02,
    "Food": 0.02,
    "Health": 0.01,
    "Other": 0.02,
    "Shopping": 0.03,
    "Transport": 0.88
  }
}
```

## Validation

- Empty descriptions return HTTP 400.
- Descriptions longer than 200 characters (after trimming) return HTTP 422.
- If the trained model file does not exist, `/predict` returns HTTP 503. The
  server log says to run `python train_model.py`.

## Configuration

- `CORS_ORIGINS`: comma-separated browser origins allowed to call the service
  directly. Default: `http://localhost:5500,http://127.0.0.1:5500`.

## Future Improvements

- Add more real transaction data.
- Add merchant normalization.
- Add model versioning.
