import argparse
import json
from pathlib import Path

import joblib
import pandas as pd
from sklearn.calibration import CalibratedClassifierCV
from sklearn.feature_extraction.text import TfidfVectorizer
from sklearn.metrics import accuracy_score, classification_report
from sklearn.model_selection import train_test_split
from sklearn.naive_bayes import MultinomialNB
from sklearn.pipeline import Pipeline

from app.text import normalise


BASE_DIR = Path(__file__).resolve().parent
DATA_PATH = BASE_DIR / "data" / "expenses.csv"
MODEL_DIR = BASE_DIR / "models"
MODEL_PATH = MODEL_DIR / "expense_classifier.joblib"


def load_training_data(feedback_path: str | None = None) -> pd.DataFrame:
    """Load the CSV, optionally merged with the backend's feedback export."""
    data = pd.read_csv(DATA_PATH)
    if feedback_path is None:
        return data

    items = json.loads(Path(feedback_path).read_text(encoding="utf-8"))["data"]
    categories = set(data["category"])
    rows = [
        {"description": item["description"].strip(), "category": item["correctedCategory"]}
        for item in items
        if str(item.get("description") or "").strip()
        and item.get("correctedCategory") in categories
    ]
    print(f"Feedback rows used: {len(rows)} of {len(items)}")
    merged = pd.concat([data, pd.DataFrame(rows, columns=data.columns)], ignore_index=True)
    # A user correction wins over an older label for the same text.
    # The export is sorted newest first, so reverse it before keeping the last one.
    merged = pd.concat([merged.iloc[: len(data)], merged.iloc[len(data) :].iloc[::-1]])
    key = merged["description"].str.lower()
    return merged[~key.duplicated(keep="last")].reset_index(drop=True)


def build_model() -> Pipeline:
    # Text normalisation lives in the vectorizer, so training and serving cannot drift.
    # Settings were picked with evaluate.py (repeated stratified cross-validation).
    return Pipeline(
        steps=[
            ("tfidf", TfidfVectorizer(preprocessor=normalise)),
            (
                "classifier",
                CalibratedClassifierCV(
                    MultinomialNB(alpha=0.1), method="sigmoid", cv=5, ensemble=False
                ),
            ),
        ]
    )


def train_model(feedback_path: str | None = None) -> Pipeline:
    data = load_training_data(feedback_path)

    x_train, x_test, y_train, y_test = train_test_split(
        data["description"],
        data["category"],
        test_size=0.2,
        random_state=42,
        stratify=data["category"],
    )
    model = build_model().fit(x_train, y_train)
    predictions = model.predict(x_test)
    print(f"Accuracy: {accuracy_score(y_test, predictions):.4f}")
    print("\nClassification Report:")
    print(classification_report(y_test, predictions))

    # The split above is only for the report. Ship a model trained on every row.
    model = build_model().fit(data["description"], data["category"])
    MODEL_DIR.mkdir(exist_ok=True)
    temporary = MODEL_PATH.with_suffix(".tmp")
    joblib.dump(model, temporary)
    temporary.replace(MODEL_PATH)  # atomic: a running service never reads half a file
    print(f"\nModel saved to: {MODEL_PATH}")

    return model


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description="Train the expense classifier.")
    parser.add_argument("--feedback", help="JSON from GET /api/expenses/feedback/export")
    train_model(parser.parse_args().feedback)
