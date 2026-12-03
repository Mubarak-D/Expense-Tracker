import re


def normalise(text: str) -> str:
    """Lower-case and drop apostrophes, so "McDonald's" matches "mcdonalds".

    Lives in app/ because the saved model refers to it by import path.
    """
    return re.sub("['’]", "", text.lower())
