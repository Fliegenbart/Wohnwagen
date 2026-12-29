"""Fail if an app string is missing a translation or loses an argument."""
from pathlib import Path
import json
import re

root = Path(__file__).resolve().parents[1] / "CamperReady"
catalog = json.loads((root / "Resources/Localizable.xcstrings").read_text())["strings"]
keys = set()
for file in root.rglob("*.swift"):
    keys.update(re.findall(r'\bL\("([^"]+)"', file.read_text()))

errors = [f"Unknown key: {key}" for key in sorted(keys - catalog.keys())]
for key, entry in catalog.items():
    for locale in ("en", "de", "fr", "nl"):
        unit = entry["localizations"].get(locale, {}).get("stringUnit", {})
        value = unit.get("value", "")
        if unit.get("state") != "translated" or not value.strip() or value.count("%@") != key.count("%@"):
            errors.append(f"{locale}: {key}")
if errors:
    raise SystemExit("\n".join(errors))
print(f"{len(keys)} referenced keys, {len(catalog)} entries in four languages")
