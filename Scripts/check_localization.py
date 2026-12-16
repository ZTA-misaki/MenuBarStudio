#!/usr/bin/env python3
"""Validate Resources/Localization/{zh-Hans,en,ja,ko,ru}.json.

Checks, for every language:
  * valid JSON object of string -> non-empty string;
  * exactly the same key set as zh-Hans (the source language);
  * the same multiset of printf placeholders (%1$@, %2$d, ...) per key;
  * no stray or malformed % placeholders.

Usage: python3 Scripts/check_localization.py
Exits 0 when all five tables pass, 1 otherwise.
"""

from __future__ import annotations

import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
LOCALIZATION_DIR = ROOT / "Resources" / "Localization"
LANGUAGES = ["zh-Hans", "en", "ja", "ko", "ru"]
PLACEHOLDER = re.compile(r"%[0-9]+\$[@d]")

# Han characters are allowed in non-Chinese values only inside 「…」 (the
# macOS 27.3 System Settings labels kept verbatim for the permission guide).
HAN = re.compile(r"[\u4e00-\u9fff]")


def strip_quoted_labels(value: str) -> str:
    return re.sub(r"「[^」]*」", "", value)


def load(language: str) -> dict[str, str]:
    path = LOCALIZATION_DIR / f"{language}.json"
    if not path.exists():
        raise SystemExit(f"missing translation table: {path}")
    data = json.loads(path.read_text(encoding="utf-8"))
    if not isinstance(data, dict):
        raise SystemExit(f"{path}: top level must be a JSON object")
    return data


def main() -> int:
    zh = load("zh-Hans")
    if "中文" in zh:
        print("note: zh-Hans still contains the unused key '中文' (from a comment)")
    failures: list[str] = []

    for language in LANGUAGES:
        table = load(language)
        if set(table) != set(zh):
            missing = sorted(set(zh) - set(table))
            extra = sorted(set(table) - set(zh))
            failures.append(f"{language}: key mismatch; missing={missing[:5]} extra={extra[:5]}")

        for key, source in zh.items():
            value = table.get(key)
            if not isinstance(value, str) or not value.strip():
                failures.append(f"{language}: empty/missing value for {key[:50]!r}")
                continue
            if sorted(PLACEHOLDER.findall(key)) != sorted(PLACEHOLDER.findall(value)):
                failures.append(f"{language}: placeholder mismatch for {key[:50]!r}")
            stripped = PLACEHOLDER.sub("", value)
            if "%" in stripped:
                failures.append(f"{language}: stray % for {key[:50]!r}: {value[:80]!r}")
            if language != "zh-Hans" and language != "ja":
                if HAN.search(strip_quoted_labels(value)):
                    failures.append(f"{language}: Han text outside 「…」 for {key[:50]!r}")
        print(f"{language:7s} {len(table):3d} keys  OK" if not any(f.startswith(language + ":") for f in failures) else f"{language:7s} FAIL")

    if failures:
        print("\nFAILURES:")
        for failure in failures:
            print(" -", failure)
        return 1
    print("\nAll five localization tables are consistent.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
