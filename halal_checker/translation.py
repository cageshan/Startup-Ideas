"""Language detection and translation helpers."""
from __future__ import annotations

import locale
from typing import Optional

try:
    from googletrans import Translator  # type: ignore
except Exception:  # pragma: no cover - optional dependency
    Translator = None  # type: ignore

try:
    from langdetect import detect
except Exception:  # pragma: no cover
    detect = None  # type: ignore

_FALLBACK_TRANSLATIONS = {
    ("zh-cn", "en"): {
        "明胶": "gelatin",
        "起酥油": "shortening",
    },
    ("en", "zh-cn"): {
        "gelatin": "明胶",
        "shortening": "起酥油",
    },
}


def detect_language(text: str) -> str:
    if detect is None:
        return "auto"
    try:
        return detect(text)
    except Exception:
        return "auto"


def translate_text(text: str, dest: Optional[str] = None, src: Optional[str] = None) -> str:
    dest_lang = dest or (locale.getdefaultlocale()[0] if locale.getdefaultlocale() else "en")
    src_lang = src or "auto"

    if Translator is None:
        return _fallback_translation(text, src_lang, dest_lang)

    try:
        translator = Translator()
        result = translator.translate(text, src=src_lang, dest=dest_lang)
        return result.text
    except Exception:
        return _fallback_translation(text, src_lang, dest_lang)


def _fallback_translation(text: str, src: str, dest: str) -> str:
    key = (src.lower(), dest.lower())
    mapping = _FALLBACK_TRANSLATIONS.get(key, {})
    return mapping.get(text.lower(), text)
