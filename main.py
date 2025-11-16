"""Command line utility for checking halal status of ingredient list."""
from __future__ import annotations

import argparse
import locale
import sys

from halal_checker import IngredientChecker, extract_text_from_image, format_report


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description="Scan ingredient list and check halal status")
    parser.add_argument("--text", help="Ingredient text, separated by commas", default="")
    parser.add_argument("--image", help="Path to ingredient label image", default="")
    parser.add_argument("--reference", help="Path to halal reference csv", default="")
    parser.add_argument("--language", help="Override output language (e.g. zh-CN)")
    return parser.parse_args()


def main() -> int:
    args = parse_args()
    if not args.text and not args.image:
        print("请提供 --text 或 --image 参数。", file=sys.stderr)
        return 1

    ingredient_text = args.text
    if args.image:
        try:
            ingredient_text = extract_text_from_image(args.image)
        except Exception as exc:  # pragma: no cover - depends on environment
            print(f"OCR 失败: {exc}", file=sys.stderr)
            return 2

    system_lang = args.language or (locale.getdefaultlocale()[0] if locale.getdefaultlocale() else "en")
    checker = IngredientChecker(reference_csv=args.reference or None)
    report = checker.analyze(ingredient_text, system_language=system_lang)
    print(format_report(report))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
