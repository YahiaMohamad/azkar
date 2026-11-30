#!/usr/bin/env python3
"""Strict check of assets/azkar against the spec (section 14).

Fails (exit 1) unless the dataset is exactly: 27 categories in the given
order, with the given ids, entry counts and file names, 320 entries and
3,101 total repetitions. Never edits anything.

Usage:  python3 tools/validate_azkar.py [assets/azkar]
"""
import json
import sys
from pathlib import Path

# (display #, id, entries)  — from the spec's table 14.2
EXPECTED = [
    (1, 1, 31), (2, 2, 30), (3, 9, 15), (4, 3, 19), (5, 11, 15), (6, 12, 3),
    (7, 22, 11), (8, 20, 34), (9, 21, 29), (10, 15, 26), (11, 28, 13),
    (12, 14, 42), (13, 5, 9), (14, 6, 3), (15, 10, 2), (16, 4, 2), (17, 7, 2),
    (18, 13, 5), (19, 17, 2), (20, 16, 1), (21, 18, 1), (22, 19, 1),
    (23, 24, 12), (24, 23, 3), (25, 25, 2), (26, 27, 4), (27, 26, 3),
]
TOTAL_ENTRIES = 320
TOTAL_REPS = 3101


def main() -> int:
    root = Path(sys.argv[1] if len(sys.argv) > 1 else "assets/azkar")
    errors: list[str] = []
    index_path = root / "index.json"
    if not index_path.exists():
        print(f"✗ {index_path} غير موجود — بيانات الأذكار مش موجودة.")
        print("  شوف README: «بيانات الأذكار».")
        return 1

    cats = json.loads(index_path.read_text(encoding="utf-8"))["categories"]
    cats = sorted(cats, key=lambda c: c["order"])
    if len(cats) != len(EXPECTED):
        errors.append(f"عدد الأبواب {len(cats)} والمفروض {len(EXPECTED)}")

    total_entries = total_reps = 0
    for cat, (num, cid, n) in zip(cats, EXPECTED):
        tag = f"#{num} (id {cat.get('id')})"
        if cat["id"] != cid:
            errors.append(f"{tag}: id المفروض {cid}")
        if cat["file"] != f"azkar_{cid}.json":
            errors.append(f"{tag}: اسم الملف {cat['file']}")
        if cat["count"] != n:
            errors.append(f"{tag}: count {cat['count']} والمفروض {n}")
        f = root / cat["file"]
        if not f.exists():
            errors.append(f"{tag}: الملف {f} مش موجود")
            continue
        data = json.loads(f.read_text(encoding="utf-8"))
        entries = data.get("entries", [])
        if len(entries) != cat["count"]:
            errors.append(f"{tag}: فيه {len(entries)} ذكر والـ index بيقول {cat['count']}")
        if data.get("title") != cat["title"]:
            errors.append(f"{tag}: العنوان مختلف بين الـ index والملف")
        ids = set()
        for e in entries:
            if not isinstance(e.get("id"), int) or e["id"] in ids:
                errors.append(f"{tag}: id ذكر مكرر أو ناقص: {e.get('id')}")
            ids.add(e.get("id"))
            if not isinstance(e.get("text"), str) or not e["text"].strip():
                errors.append(f"{tag}/{e.get('id')}: النص فاضي")
            c = e.get("count")
            if not isinstance(c, int) or not 1 <= c <= 100:
                errors.append(f"{tag}/{e.get('id')}: count غلط: {c}")
            else:
                total_reps += c
            if e.get("fadl") is not None and not isinstance(e["fadl"], str):
                errors.append(f"{tag}/{e.get('id')}: fadl لازم يكون نص")
        total_entries += len(entries)

    if (root / "azkar_8.json").exists():
        errors.append("azkar_8.json موجود ومينفعش يكون موجود")
    if total_entries != TOTAL_ENTRIES:
        errors.append(f"إجمالي الأذكار {total_entries} والمفروض {TOTAL_ENTRIES}")
    if total_reps != TOTAL_REPS:
        errors.append(f"إجمالي التكرارات {total_reps} والمفروض {TOTAL_REPS}")

    if errors:
        print("✗ بيانات الأذكار مش مطابقة:")
        for e in errors:
            print("  -", e)
        return 1
    print(f"✓ بيانات الأذكار سليمة: {len(cats)} باب، {total_entries} ذكر، {total_reps} تكرار.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
