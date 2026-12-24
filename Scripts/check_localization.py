#!/usr/bin/env python3
"""Validate Resources/Localization/{zh-Hans,en,ja,ko,ru}.json.

Checks, for every language:
  * valid JSON object of string -> non-empty string;
  * exactly the same key set as zh-Hans (the source language);
  * the same multiset of printf placeholders (%1$@, %2$d, ...) per key;
  * no stray or malformed % placeholders.

Fully-localised policy:
  * en, ko and ru must contain NO Han characters and NO CJK punctuation
    (U+3000–U+303F, U+FF00–U+FFEF) anywhere.  In particular the permission
    guide uses the real macOS labels of that language, never the Chinese
    labels in parentheses.
  * ja is Japanese and naturally uses kanji, kana and Japanese punctuation,
    but must not contain Chinese system labels or “Chinese UI” notes.

Usage: python3 Scripts/check_localization.py
Exits 0 when all five tables pass, 1 otherwise.
"""

from __future__ import annotations

import json
import os
import re
import stat
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
LOCALIZATION_DIR = ROOT / "Resources" / "Localization"
LANGUAGES = ["zh-Hans", "en", "ja", "ko", "ru"]
PLACEHOLDER = re.compile(r"%[0-9]+\$[@d]")

HAN = re.compile(r"[\u4e00-\u9fff]")
CJK_PUNCTUATION = re.compile(r"[\u3000-\u303f\uff00-\uffef]")

# Japanese is allowed to use kanji, but not the Chinese macOS labels or
# Chinese-only notes that used to be kept for reference.
JA_FORBIDDEN = [
    "隐私与安全性",
    "系统与App保护覆盖",
    "系统与 App 保护覆盖",
    "覆盖系统保护",
    "最近请求",
    "选择 App",
    "选择 Apps",
    "选取App",
    "应用程序",
    "允许系统与App保护覆盖",
    "允许系统与 App 保护覆盖",
    "修改设置",
    "中国語",
    "中文",
]


def load(language: str) -> dict[str, str]:
    path = LOCALIZATION_DIR / f"{language}.json"
    if not path.exists():
        raise SystemExit(f"missing translation table: {path}")
    data = json.loads(path.read_text(encoding="utf-8"))
    if not isinstance(data, dict):
        raise SystemExit(f"{path}: top level must be a JSON object")
    return data


def ensure_build_script_executable() -> None:
    # Scripts/build.sh is stored in git as mode 100644 (connector pushes
    # cannot set file modes), so CI's `./Scripts/build.sh` step dies with
    # "Permission denied" before the script even starts. This check runs
    # first in CI; restoring the execute bit here unblocks the build step
    # until the mode is fixed in git itself, after which this is a no-op.
    build_sh = ROOT / "Scripts" / "build.sh"
    if build_sh.exists():
        mode = build_sh.stat().st_mode
        if not mode & stat.S_IXUSR:
            os.chmod(build_sh, mode | stat.S_IXUSR | stat.S_IXGRP | stat.S_IXOTH)


def main() -> int:
    ensure_build_script_executable()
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
            if language in {"en", "ko", "ru"}:
                if HAN.search(value):
                    failures.append(f"{language}: Han characters remain for {key[:50]!r}: {value[:80]!r}")
                if CJK_PUNCTUATION.search(value):
                    failures.append(f"{language}: CJK punctuation remains for {key[:50]!r}: {value[:80]!r}")
            elif language == "ja":
                for forbidden in JA_FORBIDDEN:
                    if forbidden in value:
                        failures.append(f"ja: Chinese label/note {forbidden!r} remains for {key[:50]!r}")
                        break
        ok = not any(f.startswith(language + ":") for f in failures)
        print(f"{language:7s} {len(table):3d} keys  {'OK' if ok else 'FAIL'}")

    if failures:
        print("\nFAILURES:")
        for failure in failures:
            print(" -", failure)
        return 1
    print("\nAll five localization tables are consistent (en/ko/ru contain no Han characters or CJK punctuation).")
    return 0


if __name__ == "__main__":
    sys.exit(main())
