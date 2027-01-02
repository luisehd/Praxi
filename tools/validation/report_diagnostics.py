#!/usr/bin/env python3
import collections
import json
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parents[2]
log_path = pathlib.Path(sys.argv[1])
baseline_path = ROOT / "tools/validation/brighterscript-baseline.json"
text = log_path.read_text(encoding="utf-8", errors="replace") if log_path.exists() else ""
pattern = re.compile(r"^(?P<file>.+?\.brs):(?P<line>\d+):(?P<column>\d+) - (?P<severity>error|warning) (?P<code>BS\d+): (?P<message>.*)$")
actual = []
for raw in text.splitlines():
    clean = re.sub(r"\x1b\[[0-9;]*m", "", raw)
    line = re.sub(r"^.*?Z ", "", clean)
    match = pattern.match(line)
    if match:
        item = match.groupdict()
        item["line"] = int(item["line"])
        item["column"] = int(item["column"])
        actual.append(item)

baseline = json.loads(baseline_path.read_text(encoding="utf-8"))
key = lambda d: (d["file"], d["line"], d["column"], d["severity"], d["code"], d["message"])
expected_counts = collections.Counter(key(d) for d in baseline)
actual_counts = collections.Counter(key(d) for d in actual)
new = actual_counts - expected_counts
missing = expected_counts - actual_counts

print("Diagnósticos BrighterScript por código:")
for code, count in sorted(collections.Counter(d["code"] for d in actual).items()):
    print(f"  {code}: {count}")
print(f"Total actual: {len(actual)} | línea base: {len(baseline)}")
if new:
    print("Diagnósticos nuevos:", file=sys.stderr)
    for item in actual:
        if new[key(item)] > 0:
            print(f"  {item['file']}:{item['line']}:{item['column']} {item['severity']} {item['code']} {item['message']}", file=sys.stderr)
if missing:
    print("Diagnósticos de línea base que ya no aparecen:", file=sys.stderr)
    for item in baseline:
        if missing[key(item)] > 0:
            print(f"  {item['file']}:{item['line']}:{item['column']} {item['severity']} {item['code']} {item['message']}", file=sys.stderr)

found = re.search(r"Found (\d+) errors?", text)
actual_errors = sum(1 for d in actual if d["severity"] == "error")
if found and int(found.group(1)) != actual_errors:
    print(f"El compilador informó {found.group(1)} errores, pero se analizaron {actual_errors} errores.", file=sys.stderr)
    sys.exit(2)
if new:
    sys.exit(1)
if missing:
    print("Diagnósticos de línea base que desaparecieron: mejora sin bloquear la validación.")
print("Sin diagnósticos nuevos; la línea base documentada no se ha ampliado.")
