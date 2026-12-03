from typing import Annotated

from pydantic import BaseModel, StringConstraints


class PredictionRequest(BaseModel):
    description: Annotated[str, StringConstraints(strip_whitespace=True, max_length=200)]


class PredictionResponse(BaseModel):
    category: str
    confidence: float
    all_probabilities: dict[str, float]
