#!/usr/bin/env python3
"""Genera y valida el snapshot EPG MX1 de Praxi."""
import argparse, gzip, io, json, urllib.request, xml.etree.ElementTree as ET
from collections import defaultdict
from datetime import datetime, timezone
from pathlib import Path
from audit_aliases import OFFSET, NO_PROGRAM, canonical_id, clean_name, parse_xmltv_time

URL = "https://epgshare01.online/epgshare01/epg_ripper_MX1.xml.gz"
ALIAS_FILE = Path(__file__).with_name("aliases_mx.json")
BEFORE, AFTER, MAX_BYTES = 7200, 259200, 1_000_000


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--output-dir", default="epg-output")
    out = Path(ap.parse_args().output_dir)
    try:
        data = json.loads(ALIAS_FILE.read_text(encoding="utf-8"))
        rows = data["channels"]
        if rows and isinstance(rows[0], list):
            rows = [dict(zip(data["fields"], r)) for r in rows]
            for r in rows: r["groups"] = r["groups"].split(",") if r["groups"] else []
        ids = [r["id"] for r in rows]
        if data.get("version") != 1 or len(ids) != len(set(ids)) or any(not i.startswith("praxi:") for i in ids):
            raise ValueError("aliases_mx.json inválido: versión o IDs canónicos")
        for r in rows:
            if not r["source_ids"] or not any(canonical_id(clean_name(n)) == r["id"] for n in r["editorial_names"]):
                raise ValueError("Asociación editorial inválida: " + r["id"])
        now = int(datetime.now(timezone.utc).timestamp())
        req = urllib.request.Request(URL, headers={"User-Agent": "Praxi-EPG-Builder/1.0"})
        with urllib.request.urlopen(req, timeout=120) as response:
            if response.status != 200: raise RuntimeError("EPGShare01 HTTP " + str(response.status))
            raw = response.read()
        if raw.startswith(b"\x1f\x8b"): raw = gzip.decompress(raw)
        if b"<tv" not in raw[:4096]: raise RuntimeError("La descarga no contiene XMLTV")
        by_source, source_map = defaultdict(set), defaultdict(set)
        for r in rows:
            for sid in r["source_ids"]: by_source[sid].add(r["id"]); source_map[r["id"]].add(sid)
        programs, xml_ids, excluded, offsets = defaultdict(list), set(), set(), set()
        known = {canonical_id(clean_name(n)) for n in NO_PROGRAM}
        raw_count = 0
        for _, node in ET.iterparse(io.BytesIO(raw), events=("end",)):
            if node.tag == "channel":
                sid = node.attrib.get("id", "").strip()
                if sid:
                    xml_ids.add(sid)
                    names = [(x.text or "").strip() for x in node.findall("display-name") if (x.text or "").strip()]
                    full = " ".join([sid] + names)
                    known_match = canonical_id(clean_name(sid)) in known or any(canonical_id(clean_name(n)) in known for n in names)
                    if sid in by_source and OFFSET.search(full): excluded.add(sid); offsets.add(sid)
                    elif sid in by_source and known_match: excluded.add(sid)
                node.clear(); continue
            if node.tag != "programme": continue
            raw_count += 1
            sid = node.attrib.get("channel", "").strip()
            targets = by_source.get(sid)
            if not targets or sid not in xml_ids or sid in excluded: node.clear(); continue
            a, b = parse_xmltv_time(node.attrib.get("start", "")), parse_xmltv_time(node.attrib.get("stop", ""))
            if not a or not b or b <= a or b.timestamp() <= now-BEFORE or a.timestamp() >= now+AFTER: node.clear(); continue
            titles = [(x.attrib.get("lang", "").lower(), (x.text or "").strip()) for x in node.findall("title")]
            title = next((v for lang, v in titles if v and lang.startswith("es")), "") or next((v for _, v in titles if v), "")
            if title:
                item = {"s": int(a.timestamp()), "e": int(b.timestamp()), "t": title}
                for cid in targets: programs[cid].append(item)
            node.clear()
        channels, under42, total, current = [], [], 0, 0
        for r in rows:
            cid = r["id"]
            unique = {(p["s"], p["e"], p["t"]): p for p in programs.get(cid, [])}
            ordered = sorted(unique.values(), key=lambda p: (p["s"], -p["e"], p["t"].casefold()))
            clean = []
            for p in ordered:
                if p["e"] <= now-BEFORE or p["s"] >= now+AFTER or (clean and p["s"] < clean[-1]["e"]): continue
                clean.append(p)
            if not clean: continue
            intervals = []
            for p in clean:
                a, b = max(p["s"], now-BEFORE), min(p["e"], now+AFTER)
                if not intervals or a > intervals[-1][1]: intervals.append([a,b])
                else: intervals[-1][1] = max(intervals[-1][1],b)
            hours = sum(b-a for a,b in intervals)/3600
            has_current = any(a <= now < b for a,b in intervals)
            current += int(has_current); total += len(clean)
            if hours < 42: under42.append({"id":cid,"coverageHours":round(hours,2)})
            channels.append({"id":cid,"sourceIds":sorted(s for s in source_map[cid] if s in xml_ids),"programs":clean})
        channels.sort(key=lambda c:c["id"])
        included_ids = [c["id"] for c in channels]
        ratio = current/len(channels) if channels else 0
        payload = json.dumps({"version":1,"generated":now,"windowStart":now-BEFORE,"windowEnd":now+AFTER,
            "sources":[{"id":"epgshare01_mx1","name":"EPGShare01","attribution":"EPGShare01 · guía XMLTV México MX1","url":URL}],
            "channels":channels},ensure_ascii=False,separators=(",",":")).encode("utf-8")
        found = sorted({s for r in rows for s in r["source_ids"] if s in xml_ids})
        excluded_aliases = {s for r in rows for s in r["source_ids"] if canonical_id(clean_name(s)) in known or s in excluded}
        offset_aliases = {s for r in rows for s in r["source_ids"] if OFFSET.search(s) or s in offsets}
        checks = {"minimum70Channels":len(channels)>=70,"minimum3000Programmes":total>=3000,
            "atLeast90PercentCurrent":ratio>=.90,"jsonUnder1MB":len(payload)<MAX_BYTES,
            "freshWindow":now-BEFORE<=now<=now+AFTER,"noExcludedIds":not excluded_aliases,
            "noOffsetIds":not offset_aliases,"noDuplicateCanonicalIds":len(ids)==len(set(ids)),
            "noCanal5":"praxi:canal_5" not in included_ids and "praxi:5" not in included_ids}
        failures=[k for k,v in checks.items() if not v]
        report={"generated":now,"generatedUtc":datetime.fromtimestamp(now,timezone.utc).isoformat().replace("+00:00","Z"),
            "source":"EPGShare01 MX1","xmltvChannels":len(xml_ids),"xmltvProgrammes":raw_count,
            "definedAssociations":len(rows),"definedGroupA":sum("A" in r["groups"] for r in rows),
            "definedGroupB":sum("B" in r["groups"] for r in rows),"foundSourceIds":found,"foundSourceIdCount":len(found),
            "missingSourceIds":sorted({s for r in rows for s in r["source_ids"] if s not in found}),
            "excludedXmltvSourceIds":sorted(excluded),"offsetXmltvSourceIds":sorted(offsets),
            "includedChannels":len(channels),"programmesIncluded":total,"channelsWithCurrentProgramme":current,
            "currentProgrammeRatio":round(ratio,4),"channelsUnder42Hours":under42,"jsonBytes":len(payload),
            "validations":checks,"failures":failures}
        out.mkdir(parents=True,exist_ok=True)
        (out/"epg-report.json").write_text(json.dumps(report,ensure_ascii=False,indent=2)+"\n",encoding="utf-8")
        print(f"[EPG-BUILD] asociaciones={len(rows)} A={report['definedGroupA']} B={report['definedGroupB']} IDs_encontrados={len(found)}")
        print(f"[EPG-BUILD] canales={len(channels)} programas={total} bajo_42h={len(under42)} JSON_bytes={len(payload)} vigente={current}/{len(channels)}")
        if failures: raise RuntimeError("Validaciones fallidas: "+", ".join(failures))
        tmp=out/"epg.json.tmp"; tmp.write_bytes(payload); tmp.replace(out/"epg.json")
        print(json.dumps(report,ensure_ascii=False,indent=2)); return 0
    except Exception as error:
        print(f"[EPG-BUILD] ERROR: {type(error).__name__}: {error}",flush=True); return 1


if __name__ == "__main__": raise SystemExit(main())
