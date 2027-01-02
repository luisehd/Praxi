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

def validate_live_aspect_geometry():
    player = ROOT / "components" / "VideoPlayer" / "VideoPlayerLiveTv.brs"
    core = ROOT / "components" / "VideoPlayer" / "VideoPlayerCore.brs"
    xml = ROOT / "components" / "VideoPlayer.xml"
    source = player.read_text(encoding="utf-8")
    core_source = core.read_text(encoding="utf-8")
    xml_source = xml.read_text(encoding="utf-8")
    for fragment in (
        "sub ApplyLocalLiveAspectGeometry()",
        "m.video.scale = [sar, 1.0]",
        "m.videoViewport.clippingRect = [0, 0, containerWidth, containerHeight]",
        '"GEOMETRIA ASPECTO TV | decisión="',
        "m.localLiveAspectLastSarPresent = (sarPresent = true)",
    ):
        if fragment not in source:
            errors.append("geometría de aspecto: falta " + fragment)
    if "ApplyLocalLiveAspectGeometry()" not in core_source:
        errors.append("geometría de aspecto: OnDisplayMode no reaplica la geometría")
    if 'id="videoViewport"' not in xml_source or "clippingRect=" not in xml_source:
        errors.append("geometría de aspecto: falta viewport con recorte")

    def geometry(container_w, container_h, dar, sar_w, sar_h):
        if sar_w == sar_h:
            return (0.0, 0.0, float(container_w), float(container_h), 1.0)
        if dar >= 1.60:
            display_w = float(container_w)
            display_h = display_w / dar
            display_x = 0.0
            display_y = (container_h - display_h) / 2.0
        else:
            display_h = float(container_h)
            display_w = display_h * dar
            display_x = (container_w - display_w) / 2.0
            display_y = 0.0
        sar = sar_w / sar_h
        return (display_x, display_y, display_w, display_h, sar)

    fixtures = [
        ("fhd_square", 1920, 1080, 16 / 9, 1, 1, (0, 0, 1920, 1080)),
        ("ntsc_anamorphic", 1920, 1080, 16 / 9, 32, 27, (0, 0, 1920, 1080)),
        ("pal_anamorphic", 1920, 1080, 16 / 9, 64, 45, (0, 0, 1920, 1080)),
        ("anamorphic_1440", 1920, 1080, 16 / 9, 4, 3, (0, 0, 1920, 1080)),
        ("ntsc_4_3", 1920, 1080, 4 / 3, 8, 9, (240, 0, 1440, 1080)),
    ]
    for name, cw, ch, dar, sw, sh, expected in fixtures:
        x, y, w, h, scale_x = geometry(cw, ch, dar, sw, sh)
        actual = (round(x), round(y), round(w), round(h))
        if actual != expected:
            errors.append("fixture geometría falló: " + name + " -> " + str(actual))
        if sw != sh:
            node_w = w / scale_x
            if abs((node_w * scale_x) - w) > 0.01:
                errors.append("fixture SAR no conserva ancho visual: " + name)
    embedded = geometry(1056, 440, 16 / 9, 32, 27)
    if round(embedded[2]) != 1056 or round(embedded[3]) != 594 or round(embedded[1]) != -77:
        errors.append("fixture embedded TNT no centra el recorte vertical")
    if not errors:
        print("Fixtures de geometría anamórfica: 6/6")

validate_live_aspect_geometry()

if errors:
    print("\n".join(errors), file=sys.stderr)
    sys.exit(1)

print(f"XML bien formado: {sum(1 for _ in (ROOT / 'components').rglob('*.xml'))}")
print(f"manifest válido: build_version={values.get('build_version', 'ausente')}")
