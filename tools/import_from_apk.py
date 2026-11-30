#!/usr/bin/env python3
"""Copy the azkar JSON files out of an APK of the old app into assets/azkar.

The old أذكار app bundles the exact dataset under
assets/flutter_assets/assets/azkar/. This copies those bytes unchanged
(no re-encoding, no "cleanup"), then runs the validator.

Usage:  python3 tools/import_from_apk.py path/to/old-app.apk
"""
import subprocess
import sys
import zipfile
from pathlib import Path

PREFIX = "assets/flutter_assets/assets/azkar/"


def main() -> int:
    if len(sys.argv) != 2:
        print(__doc__)
        return 2
    out = Path(__file__).resolve().parent.parent / "assets" / "azkar"
    out.mkdir(parents=True, exist_ok=True)
    n = 0
    with zipfile.ZipFile(sys.argv[1]) as z:
        for name in z.namelist():
            if name.startswith(PREFIX) and name.endswith(".json"):
                rel = name[len(PREFIX):]
                if "/" in rel:
                    continue
                (out / rel).write_bytes(z.read(name))
                n += 1
    print(f"اتنسخ {n} ملف إلى {out}")
    if n == 0:
        print("✗ مفيش ملفات أذكار جوه الـ APK ده.")
        return 1
    return subprocess.call([sys.executable, str(Path(__file__).with_name("validate_azkar.py")), str(out)])


if __name__ == "__main__":
    sys.exit(main())
