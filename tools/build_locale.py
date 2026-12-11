"""Report untranslated literal strings without overwriting locale/ru.json.

Usage: python tools/build_locale.py
"""
import json
import re
from pathlib import Path

root = Path(__file__).resolve().parents[1]
translations = json.loads((root / "locale" / "ru.json").read_text(encoding="utf-8"))
pattern = re.compile(r'Loc\.t\("((?:[^"\\]|\\.)*)"\)')
keys = {
    json.loads(f'"{key}"')
    for path in (root / "scripts").rglob("*.gd")
    for key in pattern.findall(path.read_text(encoding="utf-8"))
}

missing = sorted(key for key in keys if key not in translations and key.strip())
print(f"Untranslated literal keys: {len(missing)}")
for key in missing:
    print("  ", json.dumps(key, ensure_ascii=False))
