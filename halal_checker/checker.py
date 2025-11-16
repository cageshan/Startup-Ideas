"""Core logic for evaluating ingredient lists."""
from __future__ import annotations

import csv
import locale
import pathlib
import re
from dataclasses import dataclass
from typing import Dict, Iterable, List, Optional

from .translation import detect_language, translate_text


@dataclass
class IngredientRecord:
    name: str
    halal_status: str
    source: str
    notes: str


class IngredientChecker:
    """Load reference data and match against user ingredients."""

    def __init__(self, reference_csv: Optional[str] = None) -> None:
        base_dir = pathlib.Path(__file__).resolve().parent
        default_csv = base_dir / "data" / "halal_reference.csv"
        self.reference_path = pathlib.Path(reference_csv or default_csv)
        if not self.reference_path.exists():
            raise FileNotFoundError(f"Reference file not found: {self.reference_path}")
        self._records = self._load_records(self.reference_path)

    @staticmethod
    def _load_records(path: pathlib.Path) -> Dict[str, IngredientRecord]:
        records: Dict[str, IngredientRecord] = {}
        with path.open(newline="", encoding="utf-8") as fp:
            reader = csv.DictReader(fp)
            for row in reader:
                name = row["ingredient"].strip().lower()
                records[name] = IngredientRecord(
                    name=name,
                    halal_status=row.get("halal_status", "unknown"),
                    source=row.get("source", ""),
                    notes=row.get("notes", ""),
                )
        return records

    def analyze(self, ingredient_text: str, system_language: Optional[str] = None) -> List[Dict[str, str]]:
        raw_items = [item.strip() for item in re.split(r"[,\n;]", ingredient_text) if item.strip()]
        report: List[Dict[str, str]] = []
        for item in raw_items:
            key = item.lower()
            record = self._records.get(key)
            if record:
                status = record.halal_status
                source = record.source
                notes = record.notes
            else:
                status = "not in reference"
                source = "未在参考表中找到，建议联系厂家或当地清真机构确认。"
                notes = ""

            detected_lang = detect_language(item)
            system_lang = system_language or locale.getdefaultlocale()[0] if locale.getdefaultlocale() else "en"
            translated_item = translate_text(item, src=detected_lang, dest=system_lang)

            report.append(
                {
                    "original": item,
                    "translated": translated_item,
                    "status": status,
                    "source": source,
                    "notes": notes,
                }
            )
        return report


def format_report(entries: Iterable[Dict[str, str]]) -> str:
    lines: List[str] = []
    for entry in entries:
        lines.append(
            (
                f"配料: {entry['original']}\n"
                f"翻译: {entry['translated']}\n"
                f"清真状态: {entry['status']}\n"
                f"原料来源: {entry['source']}\n"
                f"备注: {entry['notes'] or '—'}"
            ).strip()
        )
        lines.append("-" * 40)
    return "\n".join(lines[:-1]) if lines else "未找到任何配料信息。"
