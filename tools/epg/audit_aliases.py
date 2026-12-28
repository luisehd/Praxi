#!/usr/bin/env python3
"""Auditoría reproducible de aliases XMLTV MX1. Nunca fija aliases."""
import csv
import difflib
import gzip
import io
import os
import re
import sys
import unicodedata
import urllib.request
import xml.etree.ElementTree as ET
from collections import Counter, defaultdict
from datetime import datetime, timedelta, timezone
from pathlib import Path

URL = "https://epgshare01.online/epgshare01/epg_ripper_MX1.xml.gz"
BEFORE = timedelta(hours=2)
AFTER = timedelta(hours=72)
MIN_SCORE = 60
LIMIT = 5
MAX_GAP_SECONDS = 90 * 60
NO_PROGRAM = (
    "Canal El Heraldo TV (México)", "Azteca Uno -1 Hora", "Aprende",
    "Más Chic Latinoamérica", "TeenNick", "Paramount Channel (México)",
    "Fox Sports (México)", "Fox Sports 2 (México)", "Fox Sports 3 (México)",
    "MTV Hits", "MTV 80s", "MTV 00s", "Canal 22 Internacional",
)
OFFSET = re.compile(
    r"(?:[+-]\s*[12]\b|\b(?:plus|mas|minus|menos)\s*[12]\b|\bdelay\b|\btimeshift\b|\btime[\s_-]*shift\b)",
    re.I,
)
RESOLUTION = re.compile(r"\(\s*\d{3,4}\s*p\s*\)", re.I)
BRACKET_TAG = re.compile(r"\[[^\]]*\]")
ATTR = re.compile(r'([A-Za-z0-9_-]+)\s*=\s*"([^"]*)"')
COUNTRY_WORDS = {
    "mexico": "MX", "mex": "MX", "mx": "MX",
    "colombia": "CO", "co": "CO",
    "argentina": "AR", "ar": "AR",
    "chile": "CL", "cl": "CL",
    "peru": "PE", "pe": "PE",
    "venezuela": "VE", "ve": "VE",
    "ecuador": "EC", "ec": "EC",
    "bolivia": "BO", "bo": "BO",
    "paraguay": "PY", "py": "PY",
    "uruguay": "UY", "uy": "UY",
    "brazil": "BR", "brasil": "BR", "br": "BR",
}
REGION_WORDS = {"andes", "south", "north", "center", "central", "pacific", "atlantic", "east", "west", "sur", "norte", "centro", "oriente", "occidente", "centroamerica", "caribe", "latam", "latino", "latinos", "iberia", "usa", "uk", "spain", "espana"}
QUALITY_WORDS = {"hd", "sd", "fhd", "uhd", "4k"}
GENERIC_WORDS = {"canal", "channel", "de", "la", "el", "los", "las", "y"}
FIELDS = (
    "praxi_id", "nombre_editorial", "listas_origen", "variantes_crudas",
    "rango_candidato", "xmltv_id", "display_name", "puntuacion",
    "tipo_coincidencia", "excepcion_manual", "programas_72h",
    "horas_cobertura", "programa_vigente", "primer_programa_utc",
    "ultimo_programa_utc", "huecos_mayores_90min", "ambiguo", "excluido",
    "motivo_exclusion",
)
UNMATCHED_FIELDS = ("xmltv_id", "display_name", "programas_72h", "horas_cobertura")
UNMATCHED_EDITORIAL_FIELDS = ("praxi_id", "nombre_editorial", "region", "listas_origen", "variantes_crudas", "categorias_catalogo")
XMLTV_FIELDS = (
    "xmltv_id", "display_name", "nombre_limpio", "nombre_desde_id",
    "programas_72h", "horas_cobertura", "programa_vigente",
)

def log(message):
    print("[EPG-AUDIT] " + str(message), flush=True)

def strip_accents(value):
    value = unicodedata.normalize("NFKD", value or "")
    return "".join(char for char in value if not unicodedata.combining(char))

def raw_tokens(value):
    value = strip_accents(value).lower()
    value = value.replace("latinoamerica", "latin america")
    value = re.sub(r"[^a-z0-9]+", " ", value)
    return value.split()

def country_regions(value):
    tokens = raw_tokens(value)
    found = set()
    for token in tokens:
        if token in COUNTRY_WORDS:
            found.add(COUNTRY_WORDS[token])
    return found

def _clean_tokens_single(value, from_id=False):
    value = RESOLUTION.sub(" ", value or "")
    value = BRACKET_TAG.sub(" ", value)
    tokens = raw_tokens(value)
    cleaned = []
    index = 0
    while index < len(tokens):
        token = tokens[index]
        if token == "latin" and index + 1 < len(tokens) and tokens[index + 1] == "america":
            index += 2
            continue
        if token in {"mexico", "mex", "mx"} or token in QUALITY_WORDS or token in GENERIC_WORDS:
            index += 1
            continue
        cleaned.append(token)
        index += 1
    # TV solo es genérico como sufijo; MVS TV es una marca y se conserva.
    if cleaned and cleaned[-1] == "tv" and not (len(cleaned) >= 2 and cleaned[-2] == "mvs"):
        cleaned.pop()
    return tuple(cleaned)


def clean_tokens(value, from_id=False):
    # Algunas listas agrupan dos etiquetas equivalentes separadas por coma.
    # Si ambas se normalizan igual, representan una sola identidad editorial.
    variants = (value or "").split(",") if "," in (value or "") else [value or ""]
    normalized = [_clean_tokens_single(variant, from_id=from_id) for variant in variants]
    if normalized and all(tokens == normalized[0] for tokens in normalized):
        return normalized[0]
    return tuple(token for tokens in normalized for token in tokens)

def clean_name(value, from_id=False):
    return " ".join(clean_tokens(value, from_id=from_id))

def canonical_id(clean_name_value):
    return "praxi:" + re.sub(r"\s+", "_", clean_name_value.strip())

def region_markers(value):
    tokens = raw_tokens(value)
    country_markers = {
        token for token, code in COUNTRY_WORDS.items()
        if code != "MX"
    }
    return set(tokens) & (country_markers | REGION_WORDS)


def region_compatible(editorial_region, candidate_region, editorial_name="", candidate_name=""):
    if editorial_region:
        return candidate_region == editorial_region
    editorial_markers = region_markers(editorial_name)
    candidate_markers = region_markers(candidate_name)
    if editorial_markers:
        return editorial_markers == candidate_markers
    if candidate_markers:
        return False
    # Un editorial sin región puede usar la señal MX o una señal sin región declarada,
    # pero nunca una señal identificada como otro país.
    return not candidate_region or candidate_region == "MX"

def numeric_compatible(editorial_tokens, candidate_tokens, exception):
    editorial_numbers = {token for token in editorial_tokens if token.isdigit()}
    candidate_numbers = {token for token in candidate_tokens if token.isdigit()}
    if editorial_numbers == candidate_numbers:
        return True
    return bool(exception)

def semantic_overlap(editorial_tokens, candidate_tokens, allow_canal5_ambiguity=False):
    if tuple(editorial_tokens) == tuple(candidate_tokens):
        return True
    editorial_words = {token for token in editorial_tokens if not token.isdigit()}
    candidate_words = {token for token in candidate_tokens if not token.isdigit()}
    return bool(editorial_words & candidate_words) or allow_canal5_ambiguity

def manual_exception(item, xid, id_clean):
    if item["clean"] == "claro sports" and id_clean == "claro sports 1":
        return "claro_sports_a_claro_sports_1"
    if item["clean"] == "espn" and item["region"] == "MX" and id_clean == "espn":
        return "espn_latin_america_mexico_a_espn_mx"
    return ""

def similarity_score(left_tokens, right_tokens):
    if not left_tokens or not right_tokens:
        return 0, "sin_coincidencia"
    left = " ".join(left_tokens)
    right = " ".join(right_tokens)
    if left == right:
        return 100, "nombre_limpio_exacto"
    left_set, right_set = set(left_tokens), set(right_tokens)
    if left_set == right_set:
        return 95, "mismos_tokens_orden_distinto"
    if left_set < right_set or right_set < left_set:
        proportion = min(len(left_set), len(right_set)) / max(len(left_set), len(right_set))
        return min(94, 85 + round(9 * proportion)), "contencion_de_tokens"
    dice = (2 * len(left_set & right_set)) / (len(left_set) + len(right_set))
    if dice >= 0.80:
        score = 80 + round(4 * ((dice - 0.80) / 0.20))
        return min(84, max(80, score)), "similitud_dice"
    ratio = difflib.SequenceMatcher(None, left, right).ratio()
    if ratio >= 0.75:
        return min(79, max(60, 60 + round((ratio - 0.75) * 76))), "secuencia_respaldo"
    return 0, "sin_coincidencia"

def read_m3u(path):
    names = []
    with path.open(encoding="utf-8-sig", errors="replace") as stream:
        for line in stream:
            if not line.startswith("#EXTINF:"):
                continue
            payload = line[len("#EXTINF:"):]
            comma = payload.find(",")
            header = payload[:comma] if comma >= 0 else payload
            tail = payload[comma + 1:].strip() if comma >= 0 else ""
            attrs = {key.lower(): value for key, value in ATTR.findall(header)}
            name = attrs.get("tvg-name", "").strip() or tail
            if name:
                names.append(name)
    return names

def read_editorial_catalog(path):
    content = path.read_text(encoding="utf-8", errors="replace")
    pattern = re.compile(
        r'\{\s*name:\s*"([^"]+)"\s*,\s*category:\s*"([^"]+)"',
        re.S,
    )
    return [(match.group(1).strip(), match.group(2).strip()) for match in pattern.finditer(content)]

def editorial_sources(root):
    source_rows = {
        "mexico": read_m3u(root / "Cat/mexico.m3u8"),
        "all_latin_america": read_m3u(root / "Cat/all_latin_america.m3u8"),
    }
    catalog_rows = read_editorial_catalog(root / "components/LiveTv/Tasks/LivePopularChannels.brs")
    grouped = {}
    counts = {}
    for source, names in source_rows.items():
        identities = set()
        for raw in names:
            tokens = clean_tokens(raw)
            if not tokens:
                continue
            clean = " ".join(tokens)
            region_set = country_regions(raw)
            region = next(iter(region_set)) if len(region_set) == 1 else ""
            identity = (clean, region)
            identities.add(identity)
            entry = grouped.setdefault(identity, {
                "clean": clean, "region": region, "raw": set(), "sources": set(),
                "categories": set(),
            })
            entry["raw"].add(raw)
            entry["sources"].add(source)
        counts[source] = len(identities)
    catalog_identities = set()
    for raw, category in catalog_rows:
        tokens = clean_tokens(raw)
        if not tokens:
            continue
        clean = " ".join(tokens)
        region_set = country_regions(raw)
        region = next(iter(region_set)) if len(region_set) == 1 else ""
        identity = (clean, region)
        catalog_identities.add(identity)
        entry = grouped.setdefault(identity, {
            "clean": clean, "region": region, "raw": set(), "sources": set(),
            "categories": set(),
        })
        entry["raw"].add(raw)
        entry["sources"].add("catalogo_editorial")
        entry["categories"].add(category)
    counts["catalogo_editorial"] = len(catalog_identities)
    items = []
    for identity, entry in sorted(grouped.items(), key=lambda pair: (pair[0][0], pair[0][1])):
        raw_values = sorted(entry["raw"], key=lambda value: (len(value), value.casefold()))
        catalog_values = [value for value in raw_values if value in {name for name, _ in catalog_rows}]
        preferred = sorted(catalog_values, key=lambda value: (len(value), value.casefold()))
        name = preferred[0] if preferred else raw_values[0]
        items.append({
            "id": canonical_id(entry["clean"]),
            "name": name,
            "clean": entry["clean"],
            "tokens": tuple(entry["clean"].split()),
            "region": entry["region"],
            "raw": sorted(entry["raw"], key=str.casefold),
            "sources": sorted(entry["sources"]),
            "categories": sorted(entry["categories"]),
        })
    return items, counts, len(catalog_rows), len(catalog_identities)

def download_xmltv():
    last_error = None
    for url in (URL, URL.replace("https://", "http://", 1)):
        scheme = "HTTPS" if url.startswith("https:") else "HTTP"
        try:
            request = urllib.request.Request(url, headers={"User-Agent": "Praxi-EPG-Alias-Audit/2.0"})
            with urllib.request.urlopen(request, timeout=120) as response:
                body = response.read()
                content_type = response.headers.get("Content-Type", "")
                content_encoding = response.headers.get("Content-Encoding", "")
                log(
                    f"descarga={scheme} Content-Type={content_type or '(ausente)'} "
                    f"Content-Encoding={content_encoding or '(ausente)'} "
                    f"bytes_comprimidos={len(body)}"
                )
                xml_bytes = gzip.decompress(body)
                log(f"bytes_descomprimidos={len(xml_bytes)}")
                return xml_bytes, scheme, content_type, content_encoding, len(body)
        except Exception as error:
            last_error = error
            log(f"fallo_descarga={scheme}: {type(error).__name__}: {error}")
    raise RuntimeError(f"fallaron HTTPS y HTTP: {last_error}")

def parse_xmltv_time(value):
    match = re.match(r"^(\d{14})(?:\s*([+-]\d{4}))?", (value or "").strip())
    if not match:
        return None
    naive = datetime.strptime(match.group(1), "%Y%m%d%H%M%S")
    offset = match.group(2)
    if offset:
        sign = 1 if offset[0] == "+" else -1
        zone = timezone(timedelta(minutes=sign * (int(offset[1:3]) * 60 + int(offset[3:5]))))
    else:
        zone = timezone.utc
    return naive.replace(tzinfo=zone).astimezone(timezone.utc)

def parse_xmltv(xml_bytes):
    channels = {}
    programmes = defaultdict(list)
    channel_count = 0
    programme_count = 0
    try:
        for _, element in ET.iterparse(io.BytesIO(xml_bytes), events=("end",)):
            if element.tag == "channel":
                xmltv_id = element.attrib.get("id", "").strip()
                displays = [
                    (child.text or "").strip()
                    for child in element.findall("display-name")
                    if (child.text or "").strip()
                ]
                if xmltv_id:
                    channels[xmltv_id] = displays
                    channel_count += 1
                element.clear()
            elif element.tag == "programme":
                programme_count += 1
                xmltv_id = element.attrib.get("channel", "").strip()
                start = parse_xmltv_time(element.attrib.get("start", ""))
                stop = parse_xmltv_time(element.attrib.get("stop", ""))
                if xmltv_id and start and stop and stop > start:
                    programmes[xmltv_id].append((start, stop))
                element.clear()
    except ET.ParseError as error:
        raise RuntimeError(f"XMLTV inválido/incompleto: {error}") from error
    return channels, programmes, channel_count, programme_count

def channel_metrics(intervals, now):
    window_start, window_end = now - BEFORE, now + AFTER
    clipped = []
    actual = []
    count = 0
    current = False
    for start, stop in intervals:
        if stop <= window_start or start >= window_end:
            continue
        count += 1
        current = current or (start <= now < stop)
        actual.append((start, stop))
        clipped.append((max(start, window_start), min(stop, window_end)))
    if not clipped:
        return count, 0.0, current, "", "", 0
    clipped.sort()
    merged = []
    for start, stop in clipped:
        if not merged or start > merged[-1][1]:
            merged.append([start, stop])
        elif stop > merged[-1][1]:
            merged[-1][1] = stop
    coverage = sum((stop - start).total_seconds() for start, stop in merged) / 3600
    large_gaps = sum(
        1 for previous, following in zip(merged, merged[1:])
        if (following[0] - previous[1]).total_seconds() > MAX_GAP_SECONDS
    )
    first = min(start for start, _ in actual).strftime("%Y-%m-%dT%H:%M:%SZ")
    last = max(stop for _, stop in actual).strftime("%Y-%m-%dT%H:%M:%SZ")
    return count, coverage, current, first, last, large_gaps

def known_without_programmes(xmltv_id, displays, id_clean, display_cleans):
    known_clean = {clean_name(name) for name in NO_PROGRAM}
    candidate_names = {id_clean, *display_cleans}
    return bool(known_clean & candidate_names)

def exclusion_reason(xmltv_id, displays, editorial_name, id_clean, display_cleans):
    if known_without_programmes(xmltv_id, displays, id_clean, display_cleans):
        return "ID conocido sin programas (13 exclusiones históricas)"
    joined = " ".join([xmltv_id] + displays)
    if editorial_name and set(clean_tokens(editorial_name)) == {"5"}:
        if re.search(r"\b(?:xhgc|xhpn[h]?)\b", joined, re.I):
            return "Canal 5 ambiguo: XHGC/XHPNH"
    if OFFSET.search(joined):
        return "Desplazamiento horario (+1/-1/+2/-2/delay/timeshift)"
    if editorial_name and clean_name(editorial_name) == "azteca 7" and re.search(r"XHLAT", joined, re.I):
        return "Variante regional Azteca 7 XHLAT (Nuevo Laredo); no asociar al canal genérico"
    editorial_tokens = clean_tokens(editorial_name)
    if editorial_tokens and editorial_tokens[0] == "multimedios" and "plus" not in editorial_tokens and re.search(r"multimedios.*plus|plus.*multimedios", joined, re.I):
        return "Variante Multimedios Plus; no asociar a Multimedios general"
    return ""

def match_channel(item, xmltv_id, displays):
    id_tokens = clean_tokens(xmltv_id, from_id=True)
    id_clean = " ".join(id_tokens)
    display_options = [(display, clean_tokens(display)) for display in displays]
    display_cleans = [" ".join(tokens) for _, tokens in display_options]
    candidate_region = country_regions(xmltv_id) or country_regions(" ".join(displays))
    if len(candidate_region) > 1:
        candidate_region_value = "MULTI"
    else:
        candidate_region_value = next(iter(candidate_region)) if candidate_region else ""
    exception = manual_exception(item, xmltv_id, id_clean)
    if exception == "espn_latin_america_mexico_a_espn_mx" and candidate_region_value != "MX":
        exception = ""
    if not region_compatible(item["region"], candidate_region_value, item["clean"], " ".join([xmltv_id] + displays)):
        return None
    joined_identity = " ".join([xmltv_id] + displays)
    offset_variant = bool(OFFSET.search(joined_identity))
    best = None
    canal5_ambiguity = item["clean"] == "5" and bool(re.search(r"(?:XHGC|XHPNH)", joined_identity, re.I))
    for index, (display, tokens) in enumerate(display_options):
        if not numeric_compatible(item["tokens"], tokens, exception or offset_variant):
            continue
        if not semantic_overlap(item["tokens"], tokens, canal5_ambiguity):
            continue
        score, kind = similarity_score(item["tokens"], tokens)
        candidate = (score, 1, kind, "display_name", display, tokens)
        if best is None or candidate[:2] > best[:2]:
            best = candidate
    if numeric_compatible(item["tokens"], id_tokens, exception or offset_variant) and semantic_overlap(item["tokens"], id_tokens, canal5_ambiguity):
        score, kind = similarity_score(item["tokens"], id_tokens)
        candidate = (score, 0, kind, "id_limpio", displays[0] if displays else "", id_tokens)
        if best is None or candidate[:2] > best[:2]:
            best = candidate
    if not best or best[0] < MIN_SCORE:
        return None
    score, _, kind, source_name, matched_value, matched_tokens = best
    if exception:
        kind += "_excepcion_manual"
    reason = exclusion_reason(xmltv_id, displays, item["name"], id_clean, display_cleans)
    return {
        "xmltv_id": xmltv_id,
        "display_name": displays[0] if displays else "",
        "score": score,
        "kind": f"{source_name}:{kind}",
        "exception": exception,
        "reason": reason,
    }

def append_known_exclusion_controls(rows, channels, metrics):
    existing = {
        row["xmltv_id"] for row in rows
        if row["motivo_exclusion"].startswith("ID conocido sin programas")
    }
    found = {}
    known_clean = {clean_name(name): name for name in NO_PROGRAM}
    for xmltv_id, displays in channels.items():
        candidate_names = {clean_name(xmltv_id, from_id=True)}
        candidate_names.update(clean_name(display) for display in displays)
        for candidate_name in candidate_names:
            if candidate_name in known_clean:
                found[xmltv_id] = (known_clean[candidate_name], displays)
                break
    for xmltv_id, (known_name, displays) in found.items():
        if xmltv_id in existing:
            continue
        count, coverage, current, first, last, gaps = metrics[xmltv_id]
        display = displays[0] if displays else ""
        rows.append({
            "praxi_id": canonical_id(clean_name(known_name)),
            "nombre_editorial": known_name,
            "listas_origen": "control_exclusion",
            "variantes_crudas": " || ".join(value for value in (known_name, display) if value),
            "rango_candidato": 1,
            "xmltv_id": xmltv_id,
            "display_name": display,
            "puntuacion": 100,
            "tipo_coincidencia": "control_exclusion:identidad_historica_sin_programas",
            "excepcion_manual": "",
            "programas_72h": count,
            "horas_cobertura": f"{coverage:.2f}",
            "programa_vigente": "si" if current else "no",
            "primer_programa_utc": first,
            "ultimo_programa_utc": last,
            "huecos_mayores_90min": gaps,
            "ambiguo": "no",
            "excluido": "si",
            "motivo_exclusion": "ID conocido sin programas (13 exclusiones históricas)",
        })
    return len(found), len(existing | set(found)), sorted(set(known_clean.values()) - {value[0] for value in found.values()})

def cross_catalog(items, channels, programmes, now):
    metrics = {
        xmltv_id: channel_metrics(programmes.get(xmltv_id, []), now)
        for xmltv_id in channels
    }
    rows = []
    groups = {}
    matched_xmltv = set()
    for item in items:
        found = []
        for xmltv_id, displays in channels.items():
            match = match_channel(item, xmltv_id, displays)
            if match:
                match["metrics"] = metrics[xmltv_id]
                found.append(match)
        found.sort(key=lambda candidate: (
            -candidate["score"], -candidate["metrics"][1],
            candidate["xmltv_id"].casefold(),
        ))
        found = found[:LIMIT]
        groups[(item["clean"], item["region"])] = found
        for rank, candidate in enumerate(found, 1):
            matched_xmltv.add(candidate["xmltv_id"])
            count, coverage, current, first, last, gaps = candidate["metrics"]
            rows.append({
                "praxi_id": item["id"],
                "nombre_editorial": item["name"],
                "listas_origen": "|".join(item["sources"]),
                "variantes_crudas": " || ".join(item["raw"]),
                "rango_candidato": rank,
                "xmltv_id": candidate["xmltv_id"],
                "display_name": candidate["display_name"],
                "puntuacion": candidate["score"],
                "tipo_coincidencia": candidate["kind"],
                "excepcion_manual": candidate["exception"],
                "programas_72h": count,
                "horas_cobertura": f"{coverage:.2f}",
                "programa_vigente": "si" if current else "no",
                "primer_programa_utc": first,
                "ultimo_programa_utc": last,
                "huecos_mayores_90min": gaps,
                "ambiguo": "si" if "Canal 5 ambiguo" in candidate["reason"] else "no",
                "excluido": "si" if candidate["reason"] else "no",
                "motivo_exclusion": candidate["reason"],
            })
    return rows, groups, matched_xmltv, metrics

def best_for(item, groups):
    found = groups.get((item["clean"], item["region"]), [])
    return found[0] if found else None

def cohort_summary(items, groups):
    best = [best_for(item, groups) for item in items]
    bands = {
        "100": sum(1 for candidate in best if candidate and candidate["score"] == 100),
        "95_99": sum(1 for candidate in best if candidate and 95 <= candidate["score"] <= 99),
        "90_94": sum(1 for candidate in best if candidate and 90 <= candidate["score"] <= 94),
        "80_89": sum(1 for candidate in best if candidate and 80 <= candidate["score"] <= 89),
        "60_79": sum(1 for candidate in best if candidate and 60 <= candidate["score"] <= 79),
    }
    all_candidates = [groups.get((item["clean"], item["region"]), []) for item in items]
    return {
        "total": len(items),
        "bands": bands,
        "sin_candidato": sum(1 for candidate in best if candidate is None),
        "ambiguos": sum(1 for candidates in all_candidates if any("Canal 5 ambiguo" in candidate["reason"] for candidate in candidates)),
        "excluidos": sum(1 for candidates in all_candidates if any(candidate["reason"] for candidate in candidates)),
    }

def write_csv(path, fields, rows):
    with path.open("w", encoding="utf-8-sig", newline="") as stream:
        writer = csv.DictWriter(stream, fieldnames=fields)
        writer.writeheader()
        writer.writerows(rows)

def main():
    root = Path(os.environ.get("GITHUB_WORKSPACE", Path(__file__).resolve().parents[2]))
    output = root / "audit-output"
    output.mkdir(parents=True, exist_ok=True)
    now = datetime.now(timezone.utc)
    items, source_counts, catalog_rows, catalog_unique = editorial_sources(root)
    m3u_items = [item for item in items if any(source in item["sources"] for source in ("mexico", "all_latin_america"))]
    catalog_items = [item for item in items if "catalogo_editorial" in item["sources"]]
    log(
        "editoriales_unicos_limpios "
        f"mexico={source_counts['mexico']} "
        f"all_latin_america={source_counts['all_latin_america']} "
        f"catalogo_editorial={catalog_unique} "
        f"combinados_m3u={len(m3u_items)} "
        f"combinados_tres_fuentes={len(items)} "
        f"catalogo_registros={catalog_rows}"
    )
    xml_bytes, scheme, content_type, content_encoding, compressed_bytes = download_xmltv()
    channels, programmes, channel_count, programme_count = parse_xmltv(xml_bytes)
    log(f"XMLTV_valido=si canales_xmltv={channel_count} programas_totales={programme_count}")
    rows, groups, matched_xmltv, all_metrics = cross_catalog(items, channels, programmes, now)
    unmatched_editorials = []
    for item in items:
        if not groups.get((item["clean"], item["region"]), []):
            unmatched_editorials.append({
                "praxi_id": item["id"],
                "nombre_editorial": item["name"],
                "region": item["region"],
                "listas_origen": "|".join(item["sources"]),
                "variantes_crudas": " || ".join(item["raw"]),
                "categorias_catalogo": "|".join(item["categories"]),
            })
    write_csv(output / "unmatched_editorial.csv", UNMATCHED_EDITORIAL_FIELDS, unmatched_editorials)
    known_ids_found, known_ids_excluded, known_names_missing = append_known_exclusion_controls(rows, channels, all_metrics)
    _, m3u_groups, m3u_matched_xmltv, _ = cross_catalog(m3u_items, channels, programmes, now)
    m3u_unmatched_xmltv = sum(1 for xmltv_id in channels if all_metrics[xmltv_id][0] > 0 and xmltv_id not in m3u_matched_xmltv)
    write_csv(output / "aliases_candidates.csv", FIELDS, rows)

    unmatched = []
    for xmltv_id, displays in channels.items():
        metric = all_metrics[xmltv_id]
        if xmltv_id not in matched_xmltv and metric[0] > 0:
            unmatched.append({
                "xmltv_id": xmltv_id,
                "display_name": displays[0] if displays else "",
                "programas_72h": metric[0],
                "horas_cobertura": f"{metric[1]:.2f}",
            })
    unmatched.sort(key=lambda row: row["xmltv_id"].casefold())
    write_csv(output / "unmatched_xmltv.csv", UNMATCHED_FIELDS, unmatched)

    xmltv_rows = []
    for xmltv_id, displays in channels.items():
        metric = all_metrics[xmltv_id]
        xmltv_rows.append({
            "xmltv_id": xmltv_id,
            "display_name": displays[0] if displays else "",
            "nombre_limpio": clean_name(displays[0]) if displays else "",
            "nombre_desde_id": clean_name(xmltv_id, from_id=True),
            "programas_72h": metric[0],
            "horas_cobertura": f"{metric[1]:.2f}",
            "programa_vigente": "si" if metric[2] else "no",
        })
    xmltv_rows.sort(key=lambda row: row["xmltv_id"].casefold())
    write_csv(output / "xmltv_channels.csv", XMLTV_FIELDS, xmltv_rows)

    total_summary = cohort_summary(items, groups)
    m3u_summary = cohort_summary(m3u_items, groups)
    catalog_summary = cohort_summary(catalog_items, groups)
    previous = {
        "100": 0, "95_99": 0, "90_94": 0, "80_89": 11,
        "60_79": 7, "sin_candidato": 221, "xmltv_sin_candidato": 142,
    }
    controls = (
        ("praxi:espn_2", "ESPN.2.mx"),
        ("praxi:espn_3", "ESPN.3.mx"),
        ("praxi:fox_sports_premium", "FOX.SPORTS.PREMIUM.mx"),
    )
    control_results = []
    control_failures = []
    for praxi_id, xmltv_id in controls:
        ok = any(
            row["praxi_id"] == praxi_id and row["xmltv_id"] == xmltv_id
            and int(row["puntuacion"]) == 100
            for row in rows
        )
        label = f"{praxi_id} <- {xmltv_id}: {'OK' if ok else 'FALLO'}"
        control_results.append(label)
        if not ok:
            control_failures.append(label)

    summary = [
        "# Auditoría XMLTV MX1 — normalización editorial",
        f"- Nombres editoriales únicos México (limpios): **{source_counts['mexico']}**",
        f"- Nombres editoriales únicos Latinoamérica (limpios): **{source_counts['all_latin_america']}**",
        f"- Catálogo LivePopularCatalog: **{catalog_unique}** nombres únicos limpios en {catalog_rows} registros",
        f"- Editoriales únicas combinadas M3U: **{len(m3u_items)}**",
        f"- Editoriales únicas combinadas M3U + catálogo: **{len(items)}**",
        f"- Canales XMLTV: **{channel_count}**",
        f"- Programas XMLTV totales: **{programme_count}**",
        f"- Editoriales con candidato 100: **{total_summary['bands']['100']}**",
        f"- Editoriales con candidato 95–99: **{total_summary['bands']['95_99']}**",
        f"- Editoriales con candidato 90–94: **{total_summary['bands']['90_94']}**",
        f"- Editoriales con candidato 80–89: **{total_summary['bands']['80_89']}**",
        f"- Editoriales con candidato 60–79: **{total_summary['bands']['60_79']}**",
        f"- Editoriales sin candidato: **{total_summary['sin_candidato']}**",
        f"- Filas unmatched_editorial.csv: **{len(unmatched_editorials)}**",
        f"- Editoriales ambiguas: **{total_summary['ambiguos']}**",
        f"- Editoriales con candidato excluido: **{total_summary['excluidos']}**",
        f"- XMLTV con programas sin candidato editorial: **{len(unmatched)}**",
        f"- IDs históricos sin programas encontrados/marcados: **{known_ids_found}/{len(NO_PROGRAM)}** ({known_ids_excluded} filas excluidas)",
        f"- Filas aliases_candidates.csv: **{len(rows)}**",
        f"- Filas xmltv_channels.csv: **{len(xmltv_rows)}**",
        "",
        "## Comparación de la cohorte Cat (M3U)",
        f"- Corrida anterior: bandas 100={previous['100']}, 95–99={previous['95_99']}, 90–94={previous['90_94']}, 80–89={previous['80_89']}, 60–79={previous['60_79']}; sin candidato={previous['sin_candidato']}; XMLTV sin candidato={previous['xmltv_sin_candidato']}.",
        f"- Corrida actual: bandas 100={m3u_summary['bands']['100']}, 95–99={m3u_summary['bands']['95_99']}, 90–94={m3u_summary['bands']['90_94']}, 80–89={m3u_summary['bands']['80_89']}, 60–79={m3u_summary['bands']['60_79']}; sin candidato={m3u_summary['sin_candidato']}; XMLTV sin candidato M3U={m3u_unmatched_xmltv}.",
        "",
        "## Catálogo editorial de 350 nombres",
        f"- Fuente encontrada: components/LiveTv/Tasks/LivePopularChannels.brs → LivePopularCatalog(): {catalog_rows} registros y {catalog_unique} nombres únicos tras la limpieza de esta auditoría.",
        "- No existe un archivo independiente de catálogo de 350 nombres dentro de data/; el catálogo editorial está embebido en LivePopularCatalog.",
        "",
        "## Controles exactos",
        *[f"- {control}" for control in control_results],
        "",
        f"- Descarga: {scheme}; Content-Type={content_type or '(ausente)'}; Content-Encoding={content_encoding or '(ausente)'}; comprimido={compressed_bytes} bytes; descomprimido={len(xml_bytes)} bytes.",
        "- Ventana de métricas: dos horas antes y 72 horas después de la hora UTC de ejecución; cobertura calculada sin traslapes.",
        "- No se fijan aliases automáticamente.",
    ]
    for line in summary[1:19]:
        log(line.replace("- ", "").replace("**", ""))
    log(f"EXCLUSIONES_HISTORICAS_sin_programas={known_ids_found}/{len(NO_PROGRAM)} filas_excluidas={known_ids_excluded} nombres_sin_id={len(known_names_missing)}")
    if known_names_missing:
        log("EXCLUSIONES_NO_ENCONTRADAS=" + " | ".join(known_names_missing))
    log(
        "COMPARACION_CAT "
        f"anterior_100={previous['100']} actual_100={m3u_summary['bands']['100']} "
        f"anterior_95_99={previous['95_99']} actual_95_99={m3u_summary['bands']['95_99']} "
        f"anterior_90_94={previous['90_94']} actual_90_94={m3u_summary['bands']['90_94']} "
        f"anterior_80_89={previous['80_89']} actual_80_89={m3u_summary['bands']['80_89']} "
        f"anterior_60_79={previous['60_79']} actual_60_79={m3u_summary['bands']['60_79']} "
        f"anterior_sin_candidato={previous['sin_candidato']} actual_sin_candidato={m3u_summary['sin_candidato']} "
        f"anterior_xmltv_sin_candidato={previous['xmltv_sin_candidato']} actual_xmltv_sin_candidato_m3u={m3u_unmatched_xmltv}"
    )
    for control in control_results:
        log("CONTROL " + control)
    summary_path = os.environ.get("GITHUB_STEP_SUMMARY")
    if summary_path:
        with open(summary_path, "a", encoding="utf-8") as stream:
            stream.write("\n".join(summary) + "\n")
    if control_failures:
        log("FALLO_CONTROLES=" + " | ".join(control_failures))
        return 2
    log("AUDITORIA_COMPLETADA=si")
    return 0

if __name__ == "__main__":
    sys.exit(main())
