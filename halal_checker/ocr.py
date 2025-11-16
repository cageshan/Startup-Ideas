"""OCR helper built on top of pytesseract."""
from __future__ import annotations

from typing import Optional

try:
    from PIL import Image
    import pytesseract
except Exception:  # pragma: no cover - optional dependency
    Image = None  # type: ignore
    pytesseract = None  # type: ignore


def extract_text_from_image(image_path: str) -> str:
    if Image is None or pytesseract is None:
        raise ImportError("pytesseract and Pillow are required for OCR functionality")
    image = Image.open(image_path)
    return pytesseract.image_to_string(image)
