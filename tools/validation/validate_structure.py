#!/usr/bin/env python3
import pathlib
import sys
import xml.etree.ElementTree as ET

ROOT = pathlib.Path(__file__).resolve().parents[2]
errors = []

for path in sorted((ROOT / "components").rglob("*.xml")):
    try:
        ET.parse(path)
    except ET.ParseError as exc:
        errors.append(f"XML {path.relative_to(ROOT)}: {exc}")

manifest = ROOT / "manifest"
required = {"title", "major_version", "minor_version", "build_version"}
values = {}
try:
    for raw in manifest.read_text(encoding="utf-8").splitlines():
        line = raw.strip()
        if not line or line.startswith("#") or "=" not in line:
            continue
        key, value = line.split("=", 1)
        values[key.strip()] = value.strip()
    missing = sorted(required - values.keys())
    if missing:
        errors.append("manifest: faltan claves " + ", ".join(missing))
    for key in ("major_version", "minor_version", "build_version"):
        if key in values and not values[key].isdigit():
            errors.append(f"manifest: {key} no es entero")
except (OSError, UnicodeError) as exc:
    errors.append(f"manifest: {exc}")

if errors:
    print("\n".join(errors), file=sys.stderr)
    sys.exit(1)

print(f"XML bien formado: {sum(1 for _ in (ROOT / 'components').rglob('*.xml'))}")
print(f"manifest válido: build_version={values.get('build_version', 'ausente')}")
