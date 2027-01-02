#!/usr/bin/env python3
import collections
import pathlib
import re
import sys

path = pathlib.Path(sys.argv[1])
text = path.read_text(encoding="utf-8", errors="replace") if path.exists() else ""
codes = collections.Counter()
for line in text.splitlines():
    match = re.search(r"\b(?:error|warning)\s+(BS\d{4})\b", line, re.IGNORECASE)
    if match:
        codes[match.group(1).upper()] += 1

print("Diagnósticos BrighterScript por código:")
if not codes:
    print("  0 (no se detectaron líneas con código BS####; revisar el log completo)")
else:
    for code, count in sorted(codes.items()):
        print(f"  {code}: {count}")
print(f"Total de diagnósticos identificados: {sum(codes.values())}")
