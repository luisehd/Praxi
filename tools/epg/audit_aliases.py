#!/usr/bin/env python3
"""Auditoría de candidatos XMLTV MX1; no crea aliases."""
import csv,difflib,gzip,io,os,re,sys,unicodedata,urllib.request
import xml.etree.ElementTree as ET
from collections import defaultdict
from datetime import datetime,timedelta,timezone
from pathlib import Path
URL="https://epgshare01.online/epgshare01/epg_ripper_MX1.xml.gz"
BEFORE=timedelta(hours=2);AFTER=timedelta(hours=72);MIN_SCORE=60;LIMIT=5;MAX_GAP=5400
REMOVE={"hd","sd","fhd","uhd","4k","mx","mex","mexico"}
NO_PROGRAM={"Canal El Heraldo TV (México)","Azteca Uno -1 Hora","Aprende","Más Chic Latinoamérica","TeenNick","Paramount Channel (México)","Fox Sports (México)","Fox Sports 2 (México)","Fox Sports 3 (México)","MTV Hits","MTV 80s","MTV 00s","Canal 22 Internacional"}
CONTROLS=(("praxi:espn_2","ESPN.2.mx"),("praxi:espn_3","ESPN.3.mx"),("praxi:fox_sports_premium","FOX.SPORTS.PREMIUM.mx"))
FIELDS="praxi_id nombre_editorial listas_origen variantes_crudas rango_candidato xmltv_id display_name puntuacion tipo_coincidencia programas_72h horas_cobertura programa_vigente primer_programa_utc ultimo_programa_utc huecos_mayores_90min ambiguo excluido motivo_exclusion".split()
UFIELDS="xmltv_id display_name programas_72h horas_cobertura".split()
ATTR=re.compile(r'([A-Za-z0-9_-]+)\s*=\s*"([^"]*)"')
OFFSET=re.compile(r"(?:\+\s*[12]\b|\b(?:plus|mas)\s*[12]\b|\bdelay\b|\btimeshift\b|\btime[\s_-]*shift\b)",re.I)
def log(s):print("[EPG-AUDIT] "+s,flush=True)
def norm(s):
 s=unicodedata.normalize("NFKD",s or "")
 s="".join(c for c in s if not unicodedata.combining(c)).lower()
 return re.sub(r"_+","_",re.sub(r"[^a-z0-9]+","_",s)).strip("_")
def toks(s):return tuple(x for x in norm(s).split("_") if x and x not in REMOVE)
def score(a,b,display):
 x,y=norm(a),norm(b)
 if not x or not y:return 0,"sin_coincidencia"
 if x==y:return (100,"display_exacta") if display else (99,"id_exacta")
 ta,tb=toks(a),toks(b)
 if ta and ta==tb:return 95,"normalizada_sin_calidad_pais"
 sa,sb=set(ta),set(tb)
 if sa and sb and sa==sb:return 90,"mismos_tokens_orden_distinto"
 if sa and sb and (sa<=sb or sb<=sa):return min(89,80+round(9*min(len(sa),len(sb))/max(len(sa),len(sb)))),"contencion_tokens"
 r=difflib.SequenceMatcher(None,x,y).ratio()
 if r>=.75:return min(79,max(60,round(60+(r-.75)*76))),"secuencia_aproximada"
 return 0,"sin_coincidencia"
def read_m3u(path):
 out=[]
 with path.open(encoding="utf-8-sig",errors="replace") as f:
  for line in f:
   if line.startswith("#EXTINF:"):
    p=line[len("#EXTINF:"):];i=p.find(",");head=p[:i] if i>=0 else p;tail=p[i+1:].strip() if i>=0 else ""
    a={k.lower():v for k,v in ATTR.findall(head)};name=a.get("tvg-name","").strip() or tail
    if name:out.append(name)
 return out
def editorials(root):
 alln={};counts={}
 for label,path in (("mexico",root/"Cat/mexico.m3u8"),("all_latin_america",root/"Cat/all_latin_america.m3u8")):
  u=defaultdict(set)
  for raw in read_m3u(path):
   if norm(raw):u[norm(raw)].add(raw)
  counts[label]=len(u)
  for k,v in u.items():
   e=alln.setdefault(k,{"raw":set(),"lists":set()});e["raw"].update(v);e["lists"].add(label)
 result=[]
 for k,v in sorted(alln.items()):
  raw=sorted(v["raw"],key=lambda z:(len(z),z.casefold()))
  result.append({"id":"praxi:"+k,"name":raw[0],"raw":sorted(v["raw"],key=str.casefold),"lists":sorted(v["lists"])})
 return result,counts
def download():
 error=None
 for url in (URL,URL.replace("https://","http://",1)):
  scheme="HTTPS" if url.startswith("https:") else "HTTP"
  try:
   q=urllib.request.Request(url,headers={"User-Agent":"Praxi-EPG-Alias-Audit/1.0"})
   with urllib.request.urlopen(q,timeout=120) as r:
    body=r.read();ct=r.headers.get("Content-Type","");ce=r.headers.get("Content-Encoding","")
    log(f"descarga={scheme} Content-Type={ct or '(ausente)'} Content-Encoding={ce or '(ausente)'} bytes_comprimidos={len(body)}")
    xml=gzip.decompress(body);log(f"bytes_descomprimidos={len(xml)}")
    return xml,scheme,ct,ce,len(body)
  except Exception as e:error=e;log(f"fallo_descarga={scheme}: {type(e).__name__}: {e}")
 raise RuntimeError(f"fallaron HTTPS y HTTP: {error}")
def xmltime(s):
 m=re.match(r"^(\d{14})(?:\s*([+-]\d{4}))?",(s or "").strip())
 if not m:return None
 d=datetime.strptime(m.group(1),"%Y%m%d%H%M%S");o=m.group(2)
 if o:
  sign=1 if o[0]=="+" else -1;tz=timezone(timedelta(minutes=sign*(int(o[1:3])*60+int(o[3:5]))))
 else:tz=timezone.utc
 return d.replace(tzinfo=tz).astimezone(timezone.utc)
def parse_xml(xml):
 ch={};pr=defaultdict(list);nc=np=0
 try:
  for _,e in ET.iterparse(io.BytesIO(xml),events=("end",)):
   if e.tag=="channel":
    xid=e.attrib.get("id","").strip()
    if xid:ch[xid]=[(x.text or "").strip() for x in e.findall("display-name") if (x.text or "").strip()];nc+=1
    e.clear()
   elif e.tag=="programme":
    np+=1;xid=e.attrib.get("channel","").strip();a=xmltime(e.attrib.get("start",""));z=xmltime(e.attrib.get("stop",""))
    if xid and a and z and z>a:pr[xid].append((a,z))
    e.clear()
 except ET.ParseError as e:raise RuntimeError(f"XMLTV inválido/incompleto: {e}") from e
 return ch,pr,nc,np
def metrics(intervals,now):
 lo,hi=now-BEFORE,now+AFTER;parts=[];selected=[];n=0;current=False
 for a,b in intervals:
  if b<=lo or a>=hi:continue
  n+=1;current=current or a<=now<b;selected.append((a,b));parts.append((max(a,lo),min(b,hi)))
 if not parts:return n,0.0,current,"","",0
 parts.sort();merged=[]
 for a,b in parts:
  if not merged or a>merged[-1][1]:merged.append([a,b])
  elif b>merged[-1][1]:merged[-1][1]=b
 hours=sum((b-a).total_seconds() for a,b in merged)/3600
 gaps=sum(1 for x,y in zip(merged,merged[1:]) if (y[0]-x[1]).total_seconds()>MAX_GAP)
 first=min(a for a,_ in selected).strftime("%Y-%m-%dT%H:%M:%SZ");last=max(b for _,b in selected).strftime("%Y-%m-%dT%H:%M:%SZ")
 return n,hours,current,first,last,gaps
def excluded(xid,ds,name):
 xid_tokens=set(toks(xid));display_tokens=[set(toks(v)) for v in ds]
 for known in NO_PROGRAM:
  kt=set(toks(known))
  if kt and (kt==xid_tokens or any(kt==dt for dt in display_tokens)):
   return "ID conocido sin programas"
 joined=" ".join([xid]+ds)
 name_tokens=set(toks(name))
 if {"canal","5"}<=name_tokens and re.search(r"\b(?:xhgc|xhpn[h]?)\b",joined,re.I):
  return "Canal 5 ambiguo: XHGC/XHPNH"
 if OFFSET.search(joined):return "desplazamiento horario (+1/+2/delay/timeshift)"
 return ""
def cross(items,channels,programs,now):
 xm={x:metrics(programs.get(x,[]),now) for x in channels};rows=[];groups={};matched=set()
 for item in items:
  found=[]
  for xid,ds in channels.items():
   best=(0,"sin_coincidencia",ds[0] if ds else xid)
   for label,disp in [(d,True) for d in ds]+[(xid,False)]:
    p,k=score(item["name"],label,disp)
    if p>best[0] or (p==best[0] and disp and best[1].startswith("id_")):best=(p,k,label if disp else (ds[0] if ds else xid))
   p,k,shown=best
   if p>=MIN_SCORE:found.append({"xid":xid,"display":shown,"score":p,"kind":k,"m":xm.get(xid,(0,0,False,"","",0)),"reason":excluded(xid,ds,item["name"])})
  found.sort(key=lambda c:(-c["score"],-c["m"][1],c["xid"].casefold()));found=found[:LIMIT];groups[item["id"]]=found
  for rank,c in enumerate(found,1):
   matched.add(c["xid"]);n,h,cur,first,last,gaps=c["m"]
   vals=[item["id"],item["name"],"|".join(item["lists"])," || ".join(item["raw"]),rank,c["xid"],c["display"],c["score"],c["kind"],n,f"{h:.2f}","si" if cur else "no",first,last,gaps,"si" if c["reason"].startswith("Canal 5 ambiguo") else "no","si" if c["reason"] else "no",c["reason"]]
   rows.append(dict(zip(FIELDS,vals)))
 return rows,groups,matched,xm
def main():
 root=Path(os.environ.get("GITHUB_WORKSPACE",Path(__file__).resolve().parents[2]));out=root/"audit-output";out.mkdir(parents=True,exist_ok=True)
 now=datetime.now(timezone.utc);base_items,counts=editorials(root);items=list(base_items)
 control_names={"praxi:espn_2":"ESPN 2","praxi:espn_3":"ESPN 3","praxi:fox_sports_premium":"FOX SPORTS PREMIUM","praxi:canal_5":"Canal 5"}
 for pid,display in control_names.items():
  if not any(x["id"]==pid for x in items):
   source="control_ambiguo" if pid=="praxi:canal_5" else "control_previo"
   items.append({"id":pid,"name":display,"raw":[display],"lists":[source]})
 log(f"nombres_unicos_mexico={counts['mexico']} nombres_unicos_all_latin_america={counts['all_latin_america']} nombres_unicos_combinados={len(base_items)}")
 xml,scheme,ct,ce,compressed=download();channels,programs,nc,np=parse_xml(xml);log(f"XMLTV_validado=si canales_xmltv={nc} programas_totales={np}")
 rows,groups,matched,xm=cross(items,channels,programs,now)
 with (out/"aliases_candidates.csv").open("w",encoding="utf-8-sig",newline="") as f:w=csv.DictWriter(f,fieldnames=FIELDS);w.writeheader();w.writerows(rows)
 unmatched=[]
 for xid,ds in channels.items():
  m=xm.get(xid,(0,0,False,"","",0))
  if xid not in matched and m[0]>0:unmatched.append(dict(zip(UFIELDS,[xid,ds[0] if ds else "",m[0],f"{m[1]:.2f}"])))
 with (out/"unmatched_xmltv.csv").open("w",encoding="utf-8-sig",newline="") as f:w=csv.DictWriter(f,fieldnames=UFIELDS);w.writeheader();w.writerows(sorted(unmatched,key=lambda x:x["xmltv_id"].casefold()))
 best=[groups[x["id"]][0] if groups[x["id"]] else None for x in base_items]
 bands=[sum(1 for c in best if c and lo<=c["score"]<=hi) for lo,hi in ((100,100),(95,99),(90,94),(80,89),(60,79))]
 no=sum(c is None for c in best)
 amb=sum(1 for item in items if any(c["reason"].startswith("Canal 5 ambiguo") for c in groups[item["id"]]))
 exc=sum(1 for item in items if any(c["reason"] for c in groups[item["id"]]))
 controls=[];fail=[]
 for pid,xid in CONTROLS:
  ok=any(r["praxi_id"]==pid and r["xmltv_id"]==xid and int(r["puntuacion"])==100 for r in rows)
  controls.append(f"{pid} <- {xid}: {'OK' if ok else 'FALLO'}")
  if not ok:fail.append(pid+" <- "+xid)
 summary=["# Auditoría XMLTV MX1",f"- Editoriales únicas México: **{counts['mexico']}**",f"- Editoriales únicas Latinoamérica: **{counts['all_latin_america']}**",f"- Editoriales únicas combinadas: **{len(base_items)}**",f"- Canales XMLTV: **{nc}**",f"- Programas totales: **{np}**",f"- Candidato 100: **{bands[0]}**",f"- Candidato 95–99: **{bands[1]}**",f"- Candidato 90–94: **{bands[2]}**",f"- Candidato 80–89: **{bands[3]}**",f"- Candidato 60–79: **{bands[4]}**",f"- Sin candidato: **{no}**",f"- Ambiguos Canal 5: **{amb}**",f"- Con candidato excluido: **{exc}**",f"- Filas CSV: **{len(rows)}**",f"- XMLTV con programas sin candidato: **{len(unmatched)}**",f"- Transporte: {scheme}; Content-Type {ct or '(ausente)'}; Content-Encoding {ce or '(ausente)'}; comprimido {compressed} bytes; descomprimido {len(xml)} bytes","","## Controles exactos",*[f"- {x}" for x in controls],"","Candidatos informativos; no se fijan aliases automáticamente."]
 for x in summary[1:17]:log(x.replace("- ","").replace("**",""))
 for x in controls:log("CONTROL "+x)
 dest=os.environ.get("GITHUB_STEP_SUMMARY")
 if dest:
  with open(dest,"a",encoding="utf-8") as f:f.write("\n".join(summary)+"\n")
 if fail:log("FALLO_CONTROLES="+"; ".join(fail));return 2
 log("AUDITORIA_COMPLETADA=si");return 0
if __name__=="__main__":sys.exit(main())
