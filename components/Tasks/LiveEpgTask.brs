' LiveEpgTask.brs (build 340)
' Lee la programación actual (XMLTV) de la guía declarada, por fragmentos de 256 KB (cabecera Range),
' para no cargar el archivo completo en memoria. Une los canales de la guía con los nombres de la app
' por nombre normalizado (coincidencia exacta de palabras). Devuelve el programa en curso por nombre de canal de la app:
' { ok, programs: { "<nombre de la app>": { title, start, stop } }, matched, guideChannels, fragments, fetchedAt }.

sub init()
    m.top.functionName = "runLiveEpg"
end sub

function EpgInt(s as String) as Integer
    return Val(s)
end function

' Días desde 1970-01-01 (algoritmo de calendario gregoriano; válido para fechas posteriores a 1970).
function EpgDaysFromCivil(y as Integer, mo as Integer, d as Integer) as Integer
    if mo <= 2 then y = y - 1
    era = Int(y / 400)
    yoe = y - era * 400
    mp = mo + 9
    if mo > 2 then mp = mo - 3
    doy = Int((153 * mp + 2) / 5) + d - 1
    doe = yoe * 365 + Int(yoe / 4) - Int(yoe / 100) + doy
    return era * 146097 + doe - 719468
end function

' Convierte «AAAAMMDDHHMMSS +HHMM» a segundos Unix (UTC).
function EpgToSeconds(stamp as String) as Integer
    if Len(stamp) < 14 then return 0
    y = EpgInt(Mid(stamp, 1, 4))
    mo = EpgInt(Mid(stamp, 5, 2))
    d = EpgInt(Mid(stamp, 7, 2))
    hh = EpgInt(Mid(stamp, 9, 2))
    mi = EpgInt(Mid(stamp, 11, 2))
    ss = EpgInt(Mid(stamp, 13, 2))
    secs = EpgDaysFromCivil(y, mo, d) * 86400 + hh * 3600 + mi * 60 + ss
    rest = Mid(stamp, 15).Trim()
    if Len(rest) >= 5
        sign = 1
        if Left(rest, 1) = "-" then sign = -1
        off = EpgInt(Mid(rest, 2, 2)) * 3600 + EpgInt(Mid(rest, 4, 2)) * 60
        secs = secs - sign * off
    end if
    return secs
end function

function EpgUnescape(s as String) as String
    t = s
    t = CreateObject("roRegex", "&amp;", "").ReplaceAll(t, "&")
    t = CreateObject("roRegex", "&quot;", "").ReplaceAll(t, chr(34))
    t = CreateObject("roRegex", "&apos;", "").ReplaceAll(t, "'")
    t = CreateObject("roRegex", "&lt;", "").ReplaceAll(t, "<")
    t = CreateObject("roRegex", "&gt;", "").ReplaceAll(t, ">")
    return t.Trim()
end function

function SafeText(val as Dynamic) as String
    if val = invalid then return ""
    if GetInterface(val, "ifString") <> invalid then return val
    return ""
end function

' Tamaño de cada fragmento pedido a la guía, en bytes.
function EpgChunkBytes() as Integer
    return 262144
end function

' Tope de lectura por guía (16 MB), para no seguir descargando si el archivo es muy grande.
function EpgMaxBytes() as Integer
    return 16777216
end function

' Plazo total de la descarga de la guía. Al cumplirse, la tarea devuelve lo que tenga.
function EpgTotalSeconds() as Integer
    return 150
end function

' Valor de un atributo de una etiqueta de apertura (p. ej. start="…"). Devuelve "" si no existe.
function EpgAttr(head as String, name as String) as String
    key = " " + name + "=" + chr(34)
    p = Instr(1, head, key)
    if p = 0 then return ""
    valueStart = p + Len(key)
    valueEnd = Instr(valueStart, head, chr(34))
    if valueEnd = 0 then return ""
    return Mid(head, valueStart, valueEnd - valueStart)
end function

' Texto de la primera etiqueta <title> de un programa.
function EpgTitle(block as String) as String
    t = Instr(1, block, "<title")
    if t = 0 then return ""
    gt = Instr(t, block, ">")
    if gt = 0 then return ""
    closeTag = Instr(gt, block, "</title>")
    if closeTag = 0 then return ""
    return EpgUnescape(Mid(block, gt + 1, closeTag - gt - 1))
end function

' Pide un fragmento Range y escribe la respuesta en tmp:/ para no retener cuerpos grandes en una cadena.
' Con 206 devuelve solo el fragmento (máximo 256 KB); con 200 conserva la ruta para lectura incremental.
function EpgDownloadRange(url as String, fromByte as Integer, toByte as Integer) as Object
    path = "tmp:/praxi_epg_range.xml"
    fs = CreateObject("roFileSystem")
    fs.Delete(path)
    transfer = CreateObject("roUrlTransfer")
    port = CreateObject("roMessagePort")
    transfer.setMessagePort(port)
    transfer.setCertificatesFile("common:/certs/ca-bundle.crt")
    transfer.initClientCertificates()
    transfer.addHeader("User-Agent", "PraxiRoku/1.0 (app de Roku; github.com/luisehd/Praxi)")
    transfer.addHeader("Range", "bytes=" + fromByte.ToStr() + "-" + toByte.ToStr())
    transfer.SetUrl(url)
    if transfer.AsyncGetToFile(path) <> true then return { code: -2, text: "", size: 0, path: "" }
    msg = wait(20000, port)
    if type(msg) <> "roUrlEvent"
        transfer.AsyncCancel()
        fs.Delete(path)
        return { code: -1, text: "", size: 0, path: "" }
    end if
    code = msg.GetResponseCode()
    stat = fs.Stat(path)
    size = 0
    if stat <> invalid and stat.type = "file" then size = stat.size
    if code = 206
        if size <= 0 or size > EpgChunkBytes()
            fs.Delete(path)
            return { code: code, text: "", size: size, path: "" }
        end if
        partText = ReadAsciiFile(path)
        fs.Delete(path)
        if partText = "" then return { code: code, text: "", size: size, path: "" }
        return { code: code, text: partText, size: size, path: "" }
    end if
    if code = 200 and size > 0 then return { code: code, text: "", size: size, path: path }
    fs.Delete(path)
    return { code: code, text: "", size: size, path: "" }
end function

' Indica si una palabra está en una lista.
function EpgListHas(list as Object, word as String) as Boolean
    for each item in list
        if item = word then return true
    end for
    return false
end function

' Nombre normalizado para comparar canales: minúsculas, sin acentos ni separadores, sin calidad (HD, FHD…)
' y sin prefijo o sufijo de región (MX, México, Latino). «MX - HBO Plus México» = «HBO Plus» = «hbo plus».
function EpgNormalizeName(value as String) as String
    low = LCase(value)
    low = low.Replace("á", "a")
    low = low.Replace("é", "e")
    low = low.Replace("í", "i")
    low = low.Replace("ó", "o")
    low = low.Replace("ú", "u")
    low = low.Replace("ü", "u")
    low = low.Replace("ñ", "n")
    for each sep in ["-", "_", ".", "(", ")", "[", "]", ":", "/", "|", ",", "&"]
        low = low.Replace(sep, " ")
    end for
    words = CreateObject("roRegex", "\s+", "").Split(low.Trim())
    qualities = ["hd", "fhd", "uhd", "sd", "4k", "1080p", "720p", "2160p", "hevc", "h265"]
    regions = ["mx", "mexico", "latino", "latam", "latin"]
    clean = []
    for each w in words
        if w <> "" and not EpgListHas(qualities, w) then clean.Push(w)
    end for
    first = 0
    if clean.Count() > 0
        if EpgListHas(regions, clean[0]) then first = 1
    end if
    last = clean.Count() - 1
    while last >= first
        if not EpgListHas(regions, clean[last]) then exit while
        last = last - 1
    end while
    out = ""
    for i = first to last
        if out <> "" then out = out + " "
        out = out + clean[i]
    end for
    return out
end function

' Guarda el nombre normalizado de un canal de la guía, por su id.
sub EpgRememberChannel(block as String, st as Object)
    headEnd = Instr(1, block, ">")
    if headEnd = 0 then return
    id = LCase(EpgAttr(Left(block, headEnd), "id").Trim())
    if id = "" then return
    dn = Instr(1, block, "<display-name")
    if dn = 0 then return
    gt = Instr(dn, block, ">")
    if gt = 0 then return
    closeTag = Instr(gt, block, "</display-name>")
    if closeTag = 0 then return
    key = EpgNormalizeName(EpgUnescape(Mid(block, gt + 1, closeTag - gt - 1)))
    if key <> "" then st.idNames[id] = key
end sub

' Si el programa está en curso y el canal de la guía coincide con un canal de la app, lo guarda por nombre de la app.
sub EpgMatchProgramme(block as String, st as Object)
    headEnd = Instr(1, block, ">")
    if headEnd = 0 then return
    head = Left(block, headEnd)
    chanId = LCase(EpgAttr(head, "channel").Trim())
    if chanId = "" then return
    guideKey = st.idNames[chanId]
    if guideKey = invalid then return
    appNames = st.wanted[guideKey]
    if appNames = invalid then return
    startSec = EpgToSeconds(EpgAttr(head, "start"))
    stopSec = EpgToSeconds(EpgAttr(head, "stop"))
    if st.nowSec < startSec or st.nowSec >= stopSec then return
    title = EpgTitle(block)
    if title = "" then return
    for each appName in appNames
        if st.programs[appName] = invalid
            st.programs[appName] = { title: title, start: startSec, stop: stopSec }
        end if
    end for
end sub

' Procesa los bloques completos de un fragmento: primero <channel>, luego <programme>.
' Devuelve la parte final incompleta, para unirla con el siguiente fragmento.
function EpgConsume(text as String, st as Object) as String
    scanFrom = 1
    while scanFrom <= Len(text)
        c = 0
        if st.channelsDone <> true then c = Instr(scanFrom, text, "<channel ")
        if c > 0
            e = Instr(c, text, "</channel>")
            if e = 0 then return Mid(text, c)
            EpgRememberChannel(Mid(text, c, e + 10 - c), st)
            scanFrom = e + 10
        else
            p = Instr(scanFrom, text, "<programme ")
            if p = 0 then exit while
            st.channelsDone = true
            e = Instr(p, text, "</programme>")
            if e = 0 then return Mid(text, p)
            EpgMatchProgramme(Mid(text, p, e + 12 - p), st)
            scanFrom = e + 12
        end if
    end while
    return Right(text, 64)
end function

' Procesa una cadena en bloques lógicos de 64 KB y conserva etiquetas incompletas.
' ReadAsciiFile materializa el archivo completo; EpgMaxBytes limita esa cadena.
function EpgConsumeText(data as String, st as Object, carry as String) as Object
    offset = 1
    while offset <= Len(data)
        if m.top.cancelRequested = true then return { carry: carry, ok: false }
        block = Mid(data, offset, 65536)
        carry = EpgConsume(carry + block, st)
        offset = offset + 65536
    end while
    return { carry: carry, ok: true }
end function

' Lee la respuesta HTTP 200 desde el temporal y procesa la cadena en bloques lógicos.
' El archivo completo queda temporalmente en memoria; EpgMaxBytes limita su tamaño.
function EpgConsumeFile(path as String, st as Object) as Boolean
    data = ReadAsciiFile(path)
    if data = "" then return false
    parsed = EpgConsumeText(data, st, "")
    data = invalid
    return parsed.ok
end function

sub runLiveEpg()
    started = CreateObject("roDateTime").AsSeconds()
    nowSec = started
    st = { nowSec: nowSec, channelsDone: false, idNames: {}, wanted: {}, programs: {} }
    names = m.top.channelNames
    if names <> invalid
        for each name in names
            appName = SafeText(name).Trim()
            key = EpgNormalizeName(appName)
            if key <> "" and appName <> ""
                if st.wanted[key] = invalid then st.wanted[key] = []
                st.wanted[key].Push(appName)
            end if
        end for
    end if
    ok = false
    fragments = 0
    urls = m.top.urls
    if urls <> invalid and st.wanted.Count() > 0
        for each url in urls
            carry = ""
            fromByte = 0
            while fromByte < EpgMaxBytes()
                if m.top.cancelRequested = true then exit while
                if CreateObject("roDateTime").AsSeconds() - started >= EpgTotalSeconds() then exit while
                part = EpgDownloadRange(SafeText(url), fromByte, fromByte + EpgChunkBytes() - 1)
                print "[Praxi][EPG] respuesta | desde=" + fromByte.ToStr() + " | código=" + part.code.ToStr() + " | bytes=" + part.size.ToStr()
                if part.code = 206
                    if part.text = "" then exit while
                    ok = true
                    fragments = fragments + 1
                    parsed = EpgConsumeText(part.text, st, carry)
                    carry = parsed.carry
                    if parsed.ok <> true then exit while
                    fromByte = fromByte + part.size
                    if part.size < EpgChunkBytes() then exit while
                else if part.code = 200
                    print "[Praxi][EPG] servidor ignora Range | lectura completa limitada a " + EpgMaxBytes().ToStr() + " bytes"
                    if part.size <= EpgMaxBytes() and part.path <> ""
                        ok = EpgConsumeFile(part.path, st)
                        if ok then fragments = fragments + 1
                    else
                        print "[Praxi][EPG] respuesta completa descartada | excede límite o está vacía"
                    end if
                    if part.path <> "" then CreateObject("roFileSystem").Delete(part.path)
                    exit while
                else
                    print "[Praxi][EPG] descarga detenida | respuesta no utilizable"
                    exit while
                end if
            end while
        end for
    end if
    matched = st.programs.Count()
    guideChannels = st.idNames.Count()
    print "[Praxi][EPG] fin | fragmentos=" + fragments.ToStr() + " | canalesGuia=" + guideChannels.ToStr() + " | programasEnCurso=" + matched.ToStr()
    m.top.result = { ok: ok, programs: st.programs, matched: matched, guideChannels: guideChannels, fragments: fragments, fetchedAt: nowSec }
end sub
