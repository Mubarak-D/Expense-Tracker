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
|   `-- model_loader.py
|-- data/
|   |-- expenses.csv
|   `-- holdout.csv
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
python evaluate.py
```

This runs 5-fold stratified cross-validation repeated 10 times, plus a check on
48 hand-written descriptions in `data/holdout.csv` that are never trained on.

| Metric | Old model | Current model |
|---|---|---|
| CV accuracy | 0.683 | 0.706 |
| CV macro-F1 | 0.682 | 0.705 |
| CV log loss | 1.501 | 0.929 |
| CV predictions below 0.60 confidence | 100% | 27% |
| CV accuracy at 0.60 confidence or above | (almost none) | 81% |
| Hand-written set accuracy (48 rows) | 0.938 | 0.896 |

The dataset is small (about 500 synthetic rows), so treat all of these as rough.
The hand-written set uses familiar wording and is too small to rank models.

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
