from functools import lru_cache
from pathlib import Path

import joblib


MODEL_PATH = Path(__file__).resolve().parents[1] / "models" / "expense_classifier.joblib"


@lru_cache(maxsize=1)
def _load(path: Path, modified_ns: int):
    return joblib.load(path)


def load_model():
    """Return the classifier, cached until the file changes. None if not trained yet."""
    try:
        modified_ns = MODEL_PATH.stat().st_mtime_ns
    except FileNotFoundError:
        return None
    return _load(MODEL_PATH, modified_ns)
