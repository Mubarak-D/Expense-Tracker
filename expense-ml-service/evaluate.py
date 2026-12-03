"""Fixed evaluation harness. Do not change while comparing model variants."""
import sys

import numpy as np
import pandas as pd
from sklearn.base import clone
from sklearn.metrics import accuracy_score, f1_score, log_loss
from sklearn.model_selection import RepeatedStratifiedKFold

from train_model import BASE_DIR, build_model, load_training_data

THRESHOLD = 0.60  # same value the app and backend use for "low confidence"


def _metrics(y, proba, classes):
    pred = classes[proba.argmax(axis=1)]
    sure = proba.max(axis=1) >= THRESHOLD
    return {
        "acc": accuracy_score(y, pred),
        "f1": f1_score(y, pred, average="macro"),
        "logloss": log_loss(y, proba, labels=classes),
        "low_conf": 1 - sure.mean(),
        "acc_sure": accuracy_score(y[sure], pred[sure]) if sure.any() else float("nan"),
    }


def cross_validate(model, data):
    x, y = data["description"].to_numpy(), data["category"].to_numpy()
    folds = RepeatedStratifiedKFold(n_splits=5, n_repeats=10, random_state=0)
    rows = []
    for train, test in folds.split(x, y):
        fitted = clone(model).fit(x[train], y[train])
        rows.append(_metrics(y[test], fitted.predict_proba(x[test]), fitted.classes_))
    return {key: float(np.nanmean([row[key] for row in rows])) for key in rows[0]}


def holdout(model, data):
    """Hand-written unseen descriptions. Sanity check only, never used to pick a model."""
    unseen = pd.read_csv(BASE_DIR / "data" / "holdout.csv")
    fitted = clone(model).fit(data["description"], data["category"])
    return _metrics(
        unseen["category"].to_numpy(),
        fitted.predict_proba(unseen["description"]),
        fitted.classes_,
    )


def show(result):
    return "  ".join(f"{key}={value:.4f}" for key, value in result.items())


if __name__ == "__main__":
    data, model = load_training_data(), build_model()
    print("cv      ", show(cross_validate(model, data)))
    print("holdout ", show(holdout(model, data)))
    sys.exit(0)
