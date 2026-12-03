import json

import pytest
from fastapi.testclient import TestClient

from app import model_loader
from app.main import app
from train_model import build_model, load_training_data

client = TestClient(app)


@pytest.fixture
def trained(tmp_path, monkeypatch):
    import joblib

    data = load_training_data()
    path = tmp_path / "model.joblib"
    joblib.dump(build_model().fit(data["description"], data["category"]), path)
    monkeypatch.setattr(model_loader, "MODEL_PATH", path)


def test_predict(trained):
    body = client.post("/predict", json={"description": "  UBER ride home!! "}).json()
    assert body["category"] == "Transport"
    assert body["confidence"] == max(body["all_probabilities"].values())
    assert sum(body["all_probabilities"].values()) == pytest.approx(1, abs=0.01)
    assert client.get("/health").status_code == 200
    assert model_loader.load_model() is model_loader.load_model()


def test_rejects_bad_descriptions(trained):
    assert client.post("/predict", json={"description": "   "}).status_code == 400
    assert client.post("/predict", json={"description": "x" * 201}).status_code == 422
    assert client.post("/predict", json={"description": " " + "x" * 200 + " "}).status_code == 200


def test_missing_model_does_not_leak_path(tmp_path, monkeypatch):
    monkeypatch.setattr(model_loader, "MODEL_PATH", tmp_path / "nope.joblib")
    response = client.post("/predict", json={"description": "coffee"})
    assert response.status_code == 503
    assert str(tmp_path) not in response.text
    assert client.get("/health").status_code == 503


def test_feedback_merge(tmp_path):
    base = load_training_data()
    path = tmp_path / "feedback.json"
    items = [  # newest first, like the backend export
        {"description": "Mystery Vendor", "correctedCategory": "Health"},
        {"description": "mystery vendor", "correctedCategory": "Food"},
        {"description": "bad label", "correctedCategory": "Nope"},
        {"description": " ", "correctedCategory": "Food"},
    ]
    path.write_text(json.dumps({"count": len(items), "data": items}))
    merged = load_training_data(str(path))
    assert len(merged) == len(base) + 1
    assert merged.iloc[-1].to_dict() == {"description": "Mystery Vendor", "category": "Health"}

    path.write_text(json.dumps({"count": 0, "data": []}))
    assert len(load_training_data(str(path))) == len(base)


@pytest.mark.parametrize(
    ("description", "category"),
    [
        ("McDonald's drive thru", "Food"),
        ("Keells super", "Food"),
        ("PickMe ride", "Transport"),
        ("CEB electricity", "Bills"),
        ("Asiri hospital", "Health"),
    ],
)
def test_everyday_descriptions(trained, description, category):
    body = client.post("/predict", json={"description": description}).json()
    assert body["category"] == category


@pytest.mark.parametrize("description", ["!!!", "12345", "asdfgh qwerty", "\u0d9a\u0dd1\u0db8"])
def test_unknown_text_asks_the_user(trained, description):
    # Below the app's 0.60 threshold, so nothing is saved without a prompt.
    assert client.post("/predict", json={"description": description}).json()["confidence"] < 0.60
