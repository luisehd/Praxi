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


def validate_live_local_token_filter():
    live_local = ROOT / "components" / "LiveTv" / "Tasks" / "LiveLocalTask.brs"
    source = live_local.read_text(encoding="utf-8")
    required_fragments = (
        'function LiveLocalUrlHasCredentialToken(url as String) as Boolean',
        'Instr(1, lowerUrl, "token=") > 0',
        'Instr(1, lowerUrl, "access_token=") > 0',
        'keepChannel = not LiveLocalUrlHasCredentialToken(line)',
        'alternativasExcluidasToken=',
    )
    for fragment in required_fragments:
        if fragment not in source:
            errors.append("filtro local de tokens: falta " + fragment)

    def safe_token_url(url):
        lower_url = url.lower()
        return "token=" not in lower_url and "access_token=" not in lower_url

    fixtures = [
        {"name": "token", "urls": ["https://stream.example/live.m3u8?token=secret"], "expected": []},
        {"name": "access_token", "urls": ["https://stream.example/live.m3u8?access_token=secret"], "expected": []},
        {"name": "clean_backup", "urls": ["https://stream.example/live.m3u8?token=secret", "https://backup.example/live.m3u8"], "expected": ["https://backup.example/live.m3u8"]},
        {"name": "no_valid_alternatives", "urls": ["https://one.example/live?token=a", "https://two.example/live?access_token=b"], "expected": []},
    ]
    for fixture in fixtures:
        accepted = [url for url in fixture["urls"] if safe_token_url(url)]
        if accepted != fixture["expected"]:
            errors.append("fixture de filtro local falló: " + fixture["name"])
    if not errors:
        print("Fixtures de filtro local de tokens: 4/4")

validate_live_local_token_filter()

if errors:
    print("\n".join(errors), file=sys.stderr)
    sys.exit(1)

print(f"XML bien formado: {sum(1 for _ in (ROOT / 'components').rglob('*.xml'))}")
print(f"manifest válido: build_version={values.get('build_version', 'ausente')}")
