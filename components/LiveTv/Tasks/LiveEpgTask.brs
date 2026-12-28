' LiveEpgTask.brs (build 349)
' Lee XMLTV por fragmentos Range y asocia canales mediante nombre normalizado.
' Conserva hasta tres programas por canal: el actual y los siguientes dentro de dos horas.
' { ok, programs: { "<nombre de la app>": [{ title, start, stop }, ...] }, matched, guideChannels, fragments, fetchedAt }.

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

function EpgParseContentRange(value as String) as Object
    raw = LCase(value.Trim())
    if Left(raw, 6) <> "bytes " then return { valid: false }
    slashAt = Instr(1, raw, "/")
    dashAt = Instr(1, raw, "-")
    if dashAt <= 6 or slashAt <= dashAt then return { valid: false }
    rangeStart = Val(Mid(raw, 7, dashAt - 7))
    rangeEnd = Val(Mid(raw, dashAt + 1, slashAt - dashAt - 1))
    totalBytes = Val(Mid(raw, slashAt + 1))
    if totalBytes <= 0 or rangeEnd < rangeStart or rangeEnd >= totalBytes then return { valid: false }
    return { valid: true, rangeStart: rangeStart, rangeEnd: rangeEnd, totalBytes: totalBytes }
end function

' Pide un fragmento Range y escribe la respuesta en tmp:/ para no retener cuerpos grandes en una cadena.
' Con 206 devuelve solo el fragmento (máximo 256 KB); con 200 conserva la ruta para lectura incremental.
function EpgDownloadRange(url as String, fromByte as Integer, toByte as Integer) as Object
    path = "tmp:/praxi_epg_range.xml"
    fs = CreateObject("roFileSystem")
    if fs = invalid then return invalid
    fs.Delete(path)
    transfer = CreateObject("roUrlTransfer")
    port = CreateObject("roMessagePort")
    if transfer = invalid or port = invalid then return { code: -2, text: "", size: 0, path: "", rangeValid: false }
    transfer.setMessagePort(port)
    transfer.setCertificatesFile("common:/certs/ca-bundle.crt")
    transfer.initClientCertificates()
    transfer.addHeader("User-Agent", "PraxiRoku/1.0 (app de Roku; github.com/luisehd/Praxi)")
    transfer.addHeader("Range", "bytes=" + fromByte.ToStr() + "-" + toByte.ToStr())
    transfer.enableEncodings(false)
    transfer.SetUrl(url)
    if transfer.AsyncGetToFile(path) <> true then return { code: -2, text: "", size: 0, path: "", rangeValid: false }
    msg = wait(20000, port)
    if type(msg) <> "roUrlEvent"
        transfer.AsyncCancel()
        fs.Delete(path)
        return { code: -1, text: "", size: 0, path: "", rangeValid: false }
    end if
    code = msg.GetResponseCode()
    stat = fs.Stat(path)
    size = 0
    if stat <> invalid and stat.type = "file" then size = stat.size
    if code = 206
        headers = msg.GetResponseHeaders()
        rangeHeader = ""
        if headers <> invalid
            for each headerName in headers
                if LCase(headerName) = "content-range" then rangeHeader = SafeText(headers[headerName])
            end for
        end if
        rangeInfo = EpgParseContentRange(rangeHeader)
        if rangeInfo.valid <> true or rangeInfo.rangeStart <> fromByte or rangeInfo.rangeEnd > toByte
            fs.Delete(path)
            return { code: code, text: "", size: size, path: "", rangeValid: false }
        end if
        expectedBytes = rangeInfo.rangeEnd - rangeInfo.rangeStart + 1
        if size <> expectedBytes or size <= 0 or size > EpgChunkBytes()
            fs.Delete(path)
            return { code: code, text: "", size: size, path: "", rangeValid: false }
        end if
        partText = ReadAsciiFile(path)
        fs.Delete(path)
        if partText = "" then return { code: code, text: "", size: size, path: "", rangeValid: false }
        return { code: code, text: partText, size: size, path: "", rangeValid: true, rangeStart: rangeInfo.rangeStart, rangeEnd: rangeInfo.rangeEnd, totalBytes: rangeInfo.totalBytes, complete: (rangeInfo.rangeEnd + 1 >= rangeInfo.totalBytes) }
    end if
    if code = 200 and size > 0 then return { code: code, text: "", size: size, path: path, rangeValid: true, totalBytes: size, complete: true }
    fs.Delete(path)
    return { code: code, text: "", size: size, path: "", rangeValid: false }
end function

' Descarga completa de una fuente XMLTV comprimida por HTTP; no descomprime archivos .gz estáticos.
' EnableEncodings solo decodifica Content-Encoding HTTP; el cuerpo debe validarse como XMLTV.
function EpgDownloadFull(url as String) as Object
    path = "tmp:/praxi_epg_full.xml"
    fs = CreateObject("roFileSystem")
    fs.Delete(path)
    transfer = CreateObject("roUrlTransfer")
    port = CreateObject("roMessagePort")
    if transfer = invalid or port = invalid then return { code: -2, size: 0, path: "", encoding: "" }
    transfer.setMessagePort(port)
    transfer.setCertificatesFile("common:/certs/ca-bundle.crt")
    transfer.initClientCertificates()
    transfer.addHeader("User-Agent", "PraxiRoku/1.0 (app de Roku; github.com/luisehd/Praxi)")
    transfer.enableEncodings(true)
    transfer.SetUrl(url)
    timer = CreateObject("roTimespan")
    timer.Mark()
    if transfer.AsyncGetToFile(path) <> true
        fs.Delete(path)
        return { code: -2, size: 0, path: "", encoding: "", elapsedMs: timer.TotalMilliseconds() }
    end if
    msg = wait(20000, port)
    if type(msg) <> "roUrlEvent"
        transfer.AsyncCancel()
        fs.Delete(path)
        return { code: -1, size: 0, path: "", encoding: "", elapsedMs: timer.TotalMilliseconds() }
    end if
    code = msg.GetResponseCode()
    encoding = ""
    headers = msg.GetResponseHeaders()
    if headers <> invalid
        for each headerName in headers
            if LCase(headerName) = "content-encoding" then encoding = LCase(SafeText(headers[headerName]).Trim())
        end for
    end if
    stat = fs.Stat(path)
    size = 0
    if stat <> invalid and stat.type = "file" then size = stat.size
    if code <> 200 or size <= 0 then fs.Delete(path)
    resultPath = ""
    if code = 200 and size > 0 then resultPath = path
    return { code: code, size: size, path: resultPath, encoding: encoding, elapsedMs: timer.TotalMilliseconds() }
end function

' Indica si una palabra está en una lista.
function EpgListHas(list as Object, word as String) as Boolean
    for each item in list
        if item = word then return true
    end for
    return false
end function

' Normalización canónica compartida con tools/epg/audit_aliases.py.
' Solo elimina México/MX/MEX y Latin America/Latinoamérica; conserva cualquier otra región.
function EpgCleanPart(value as String) as String
    low = LCase(value)
    low = low.Replace("á", "a")
    low = low.Replace("é", "e")
    low = low.Replace("í", "i")
    low = low.Replace("ó", "o")
    low = low.Replace("ú", "u")
    low = low.Replace("ü", "u")
    low = low.Replace("ñ", "n")
    low = low.Replace("latinoamerica", "latin america")
    low = CreateObject("roRegex", "\(\s*[0-9]{3,4}\s*p\s*\)", "i").ReplaceAll(low, " ")
    low = CreateObject("roRegex", "\[[^\]]*\]", "").ReplaceAll(low, " ")
    low = CreateObject("roRegex", "[^a-z0-9]+", "").ReplaceAll(low, " ")
    words = CreateObject("roRegex", "\s+", "").Split(low.Trim())
    clean = []
    index = 0
    while index < words.Count()
        word = words[index]
        if word = "latin" and index + 1 < words.Count() and words[index + 1] = "america"
            index = index + 2
        else if EpgListHas(["mexico", "mex", "mx", "hd", "sd", "fhd", "uhd", "4k", "canal", "channel", "de", "la", "el", "los", "las", "y"], word)
            index = index + 1
        else
            clean.Push(word)
            index = index + 1
        end if
    end while
    if clean.Count() = 0 then return ""
    last = clean.Count() - 1
    if clean[last] = "tv" and not (clean.Count() >= 2 and clean[clean.Count() - 2] = "mvs")
        clean.Pop()
    end if
    out = ""
    for each word in clean
        if out <> "" then out = out + " "
        out = out + word
    end for
    return out
end function

function EpgCleanName(value as String) as String
    raw = value
    parts = CreateObject("roRegex", ",", "").Split(raw)
    cleanParts = []
    for each part in parts
        cleanParts.Push(EpgCleanPart(part))
    end for
    if cleanParts.Count() > 1
        same = true
        for i = 1 to cleanParts.Count() - 1
            if cleanParts[i] <> cleanParts[0] then same = false
        end for
        if same then return cleanParts[0]
    end if
    out = ""
    for each part in cleanParts
        if part <> ""
            if out <> "" then out = out + " "
            out = out + part
        end if
    end for
    return out
end function

function EpgCanonicalId(value as String) as String
    clean = EpgCleanName(value)
    if clean = "" then return ""
    return "praxi:" + CreateObject("roRegex", "\s+", "").ReplaceAll(clean, "_")
end function

function EpgNormalizeName(value as String) as String
    return EpgCanonicalId(value)
end function

' Excepciones aprobadas para IDs XMLTV cuyo nombre fuente no expresa el nombre editorial completo.
' Disney Junior y Disney Jr. son dos IDs editoriales aprobados para la misma señal XMLTV.
function EpgFallbackAliasIds(sourceId as String) as Object
    id = LCase(sourceId)
    if id = "azteca.deportes.mx" then return ["praxi:azteca_deportes_network"]
    if id = "canal.bbc.world.news.mx" then return ["praxi:bbc_news"]
    if id = "claro.sports.1.mx" then return ["praxi:claro_sports"]
    if id = "canal.e!.entertainment.television.(méxico).mx" then return ["praxi:e_entertainment"]
    if id = "canal.film.and.arts.mx" then return ["praxi:film_arts"]
    if id = "canal.disney.junior.(méxico).mx" then return ["praxi:disney_junior", "praxi:disney_jr"]
    if id = "canal.dw.(latinoamérica).mx" then return ["praxi:dw_espanol"]
    if id = "canal.milenio.tv.mx" then return ["praxi:milenio_television"]
    if id = "canal.ewtn.en.español.mx" then return ["praxi:ewtn"]
    return []
end function

' Registra asociaciones XMLTV por ID canónico. Varios IDs fuente pueden alimentar el mismo canal.
sub EpgRememberChannel(block as String, st as Object)
    headEnd = Instr(1, block, ">")
    if headEnd = 0 then return
    id = LCase(EpgAttr(Left(block, headEnd), "id").Trim())
    if id = "" then return
    if st.guideIdsSeen[id] = invalid
        st.guideIdsSeen[id] = true
        st.guideChannelCount = st.guideChannelCount + 1
    end if
    candidateKeys = {}
    overrides = EpgFallbackAliasIds(id)
    if overrides.Count() > 0
        for each canonicalId in overrides
            if st.wanted[canonicalId] <> invalid then candidateKeys[canonicalId] = true
        end for
        if candidateKeys.Count() > 1 then st.allowedMulti[id] = true
    else
        idKey = EpgNormalizeName(id)
        if idKey <> "" and st.wanted[idKey] <> invalid then candidateKeys[idKey] = true
        scanFrom = 1
        while scanFrom <= Len(block)
            dn = Instr(scanFrom, block, "<display-name")
            if dn = 0 then exit while
            gt = Instr(dn, block, ">")
            if gt = 0 then exit while
            closeTag = Instr(gt + 1, block, "</display-name>")
            if closeTag = 0 then exit while
            displayKey = EpgNormalizeName(EpgUnescape(Mid(block, gt + 1, closeTag - gt - 1)))
            if displayKey <> "" and st.wanted[displayKey] <> invalid then candidateKeys[displayKey] = true
            scanFrom = closeTag + Len("</display-name>")
        end while
    end if
    if candidateKeys.Count() = 0 then return
    if st.guideCandidatesById[id] = invalid then st.guideCandidatesById[id] = {}
    for each canonicalId in candidateKeys
        st.guideCandidatesById[id][canonicalId] = true
        if st.guideIdsByApp[canonicalId] = invalid then st.guideIdsByApp[canonicalId] = {}
        st.guideIdsByApp[canonicalId][id] = true
    end for
end sub

' Confirma IDs XMLTV únicos por clave canónica. Se permiten varios IDs fuente para un mismo canal.
sub EpgFinalizeChannelMatches(st as Object)
    if st.matchesFinalized = true then return
    st.matchesFinalized = true
    for each guideId in st.guideCandidatesById
        candidates = st.guideCandidatesById[guideId]
        if candidates.Count() = 1 or st.allowedMulti[guideId] = true
            canonicalIds = []
            for each canonicalId in candidates
                if st.ambiguousApps[canonicalId] <> true
                    canonicalIds.Push(canonicalId)
                    st.uniqueMatches = st.uniqueMatches + 1
                end if
            end for
            if canonicalIds.Count() > 0 then st.idNames[guideId] = canonicalIds
        else
            st.ambiguousGuideIds = st.ambiguousGuideIds + 1
            for each canonicalId in candidates
                st.ambiguousApps[canonicalId] = true
            end for
        end if
    end for
end sub

' Agrega un programa a una clave canónica, fusionando IDs XMLTV alternativos.
sub EpgAddProgramme(canonicalId as String, startSec as Integer, stopSec as Integer, title as String, st as Object)
    if st.programs[canonicalId] = invalid then st.programs[canonicalId] = []
    channelPrograms = st.programs[canonicalId]
    for each existing in channelPrograms
        if existing.start = startSec and existing.title = title then return
    end for
    programme = { title: title, start: startSec, stop: stopSec }
    if channelPrograms.Count() < 3
        channelPrograms.Push(programme)
    else
        latestIndex = 0
        for i = 1 to channelPrograms.Count() - 1
            if channelPrograms[i].start > channelPrograms[latestIndex].start then latestIndex = i
        end for
        if startSec >= channelPrograms[latestIndex].start then return
        channelPrograms[latestIndex] = programme
    end if
    for i = 0 to channelPrograms.Count() - 2
        for j = i + 1 to channelPrograms.Count() - 1
            if channelPrograms[j].start < channelPrograms[i].start
                swap = channelPrograms[i]
                channelPrograms[i] = channelPrograms[j]
                channelPrograms[j] = swap
            end if
        end for
    end for
end sub

' Solo asigna programas a las claves canónicas confirmadas para el ID XMLTV.
sub EpgMatchProgramme(block as String, st as Object)
    headEnd = Instr(1, block, ">")
    if headEnd = 0 then return
    head = Left(block, headEnd)
    chanId = LCase(EpgAttr(head, "channel").Trim())
    if chanId = "" then return
    canonicalIds = st.idNames[chanId]
    if canonicalIds = invalid then return
    startSec = EpgToSeconds(EpgAttr(head, "start"))
    stopSec = EpgToSeconds(EpgAttr(head, "stop"))
    if stopSec <= st.nowSec or startSec > st.nowSec + 7200 then return
    if stopSec <= startSec then return
    title = EpgTitle(block)
    if title = "" then return
    for each canonicalId in canonicalIds
        if st.ambiguousApps[canonicalId] <> true
            EpgAddProgramme(canonicalId, startSec, stopSec, title, st)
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
            if st.channelsDone <> true
                EpgFinalizeChannelMatches(st)
                st.channelsDone = true
            end if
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
    lowData = LCase(data)
    if Instr(1, lowData, "<tv") = 0 or Instr(1, lowData, "</tv>") = 0 then return false
    parsed = EpgConsumeText(data, st, "")
    data = invalid
    return parsed.ok
end function

' Crea estado independiente para cada fuente: un XMLTV rechazado no contamina el respaldo.
function EpgCreateState(names as Dynamic, nowSec as Integer) as Object
    st = { nowSec: nowSec, channelsDone: false, matchesFinalized: false, idNames: {}, wanted: {}, programs: {}, guideIdsSeen: {}, guideChannelCount: 0, guideCandidatesById: {}, guideIdsByApp: {}, allowedMulti: {}, ambiguousApps: {}, uniqueMatches: 0, ambiguousGuideIds: 0 }
    if names <> invalid
        for each name in names
            appName = SafeText(name).Trim()
            key = EpgNormalizeName(appName)
            if key <> "" and appName <> ""
                if st.wanted[key] = invalid then st.wanted[key] = []
                if not EpgListHas(st.wanted[key], appName) then st.wanted[key].Push(appName)
            end if
        end for
    end if
    return st
end function

' Expande las claves canónicas a los nombres concretos que consume HomeScreen.
function EpgExpandState(st as Object) as Object
    programs = {}
    ambiguous = {}
    for each canonicalId in st.wanted
        appNames = st.wanted[canonicalId]
        if st.ambiguousApps[canonicalId] = true
            for each appName in appNames
                ambiguous[appName] = true
            end for
        else
            channelPrograms = st.programs[canonicalId]
            if channelPrograms <> invalid
                for each appName in appNames
                    programs[appName] = channelPrograms
                end for
            end if
        end if
    end for
    return { programs: programs, ambiguousChannels: ambiguous }
end function

function EpgNumber(value as Dynamic) as Integer
    if value = invalid then return 0
    return Val(value.ToStr())
end function

function EpgJsonValidate(data as Dynamic, nowSec as Integer) as Dynamic
    if data = invalid or type(data) <> "String" then return invalid
    if data = "" or Len(data) > 1000000 then return invalid
    guide = ParseJson(data)
    if guide = invalid or type(guide) <> "roAssociativeArray" then return invalid
    if EpgNumber(guide.version) <> 1 then return invalid
    generated = EpgNumber(guide.generated)
    windowStart = EpgNumber(guide.windowStart)
    windowEnd = EpgNumber(guide.windowEnd)
    if generated <= 0 or generated > nowSec + 300 or nowSec - generated > 21600 then return invalid
    if windowStart > nowSec or windowEnd < nowSec + 7200 then return invalid
    if guide.channels = invalid then return invalid
    if type(guide.channels) <> "roArray" then return invalid
    if guide.channels.Count() = 0 then return invalid
    return guide
end function

function EpgJsonReadFile(path as String, nowSec as Integer) as Dynamic
    data = ReadAsciiFile(path)
    return EpgJsonValidate(data, nowSec)
end function

' Descarga el JSON remoto y conserva una copia local solo después de validarlo.
function EpgJsonFetch(nowSec as Integer) as Dynamic
    path = "tmp:/praxi_epg_remote.json"
    cachePath = "cachefs:/praxi_epg_last_valid.json"
    fs = CreateObject("roFileSystem")
    fs.Delete(path)
    transfer = CreateObject("roUrlTransfer")
    port = CreateObject("roMessagePort")
    if transfer <> invalid and port <> invalid
        transfer.setMessagePort(port)
        transfer.setCertificatesFile("common:/certs/ca-bundle.crt")
        transfer.initClientCertificates()
        transfer.addHeader("User-Agent", "PraxiRoku/1.0 (app de Roku; github.com/luisehd/Praxi)")
        transfer.enableEncodings(true)
        transfer.SetUrl("https://raw.githubusercontent.com/luisehd/Praxi/epg-data/epg.json")
        if transfer.AsyncGetToFile(path) = true
            msg = wait(15000, port)
            if type(msg) = "roUrlEvent"
                if msg.GetResponseCode() = 200
                    stat = fs.Stat(path)
                    size = 0
                    if stat <> invalid
                        if stat.type = "file" then size = stat.size
                    end if
                    if size > 0 and size < 1000000
                        data = ReadAsciiFile(path)
                        guide = EpgJsonValidate(data, nowSec)
                        if guide <> invalid
                            WriteAsciiFile(cachePath, data)
                            fs.Delete(path)
                            return { guide: guide, bytes: size, fromCache: false }
                        end if
                    end if
                end if
            else
                transfer.AsyncCancel()
            end if
        end if
    end if
    fs.Delete(path)
    cached = EpgJsonReadFile(cachePath, nowSec)
    if cached <> invalid
        return { guide: cached, bytes: 0, fromCache: true }
    end if
    return invalid
end function

' Si la descarga falla, reutiliza la última guía local solo mientras siga fresca.
function EpgLoadJson(nowSec as Integer) as Dynamic
    remote = EpgJsonFetch(nowSec)
    if remote <> invalid then return remote
    cached = EpgJsonReadFile("cachefs:/praxi_epg_last_valid.json", nowSec)
    if cached <> invalid then return { guide: cached, bytes: 0, fromCache: true }
    return invalid
end function

' Asocia la guía JSON por ID canónico; los canales sin datos pasan al respaldo XMLTV.
function EpgMapJson(guide as Object, names as Dynamic, nowSec as Integer) as Object
    byId = {}
    for each channel in guide.channels
        channelId = SafeText(channel.id)
        if channelId <> "" then byId[channelId] = channel
    end for
    programs = {}
    unmatched = []
    matched = 0
    if names <> invalid
        for each appNameValue in names
            appName = SafeText(appNameValue).Trim()
            canonicalId = EpgNormalizeName(appName)
            channel = byId[canonicalId]
            selected = []
            if channel <> invalid
                if channel.programs <> invalid and type(channel.programs) = "roArray"
                    for each item in channel.programs
                        startSec = EpgNumber(item.s)
                        stopSec = EpgNumber(item.e)
                        title = SafeText(item.t).Trim()
                        if title <> "" and stopSec > nowSec and startSec <= nowSec + 7200 and stopSec > startSec
                            selected.Push({ title: title, start: startSec, stop: stopSec })
                            if selected.Count() >= 3 then exit for
                        end if
                    end for
                end if
            end if
            if selected.Count() > 0
                programs[appName] = selected
                matched = matched + 1
            else
                unmatched.Push(appName)
            end if
        end for
    end if
    return { programs: programs, unmatchedNames: unmatched, matched: matched }
end function

sub runLiveEpg()
    started = CreateObject("roDateTime").AsSeconds()
    nowSec = started
    allNames = m.top.channelNames
    jsonLoaded = EpgLoadJson(nowSec)
    jsonValid = false
    jsonPrograms = {}
    fallbackNames = allNames
    jsonMatched = 0
    jsonBytes = 0
    fetchedAt = nowSec
    jsonGuideChannels = 0
    if jsonLoaded <> invalid
        jsonValid = true
        guide = jsonLoaded.guide
        mapped = EpgMapJson(guide, allNames, nowSec)
        jsonPrograms = mapped.programs
        fallbackNames = mapped.unmatchedNames
        jsonMatched = mapped.matched
        jsonBytes = jsonLoaded.bytes
        fetchedAt = EpgNumber(guide.generated)
        jsonGuideChannels = guide.channels.Count()
        cacheText = "remoto"
        if jsonLoaded.fromCache = true then cacheText = "caché"
        print "[Praxi][EPG] JSON válido | modo=" + cacheText + " | canales=" + jsonGuideChannels.ToStr() + " | coincidencias=" + jsonMatched.ToStr() + " | sin coincidencia=" + fallbackNames.Count().ToStr() + " | bytes=" + jsonBytes.ToStr()
    else
        print "[Praxi][EPG] JSON no disponible o vencido | se activa respaldo XMLTV"
    end if

    st = EpgCreateState(fallbackNames, nowSec)
    downloadComplete = false
    fragments = 0
    totalBytes = jsonBytes
    urls = m.top.urls
    if fallbackNames <> invalid and fallbackNames.Count() > 0 and urls <> invalid and st.wanted.Count() > 0
        for each url in urls
            st = EpgCreateState(fallbackNames, nowSec)
            fragments = 0
            urlText = SafeText(url)
            if LCase(Right(urlText, 7)) = ".xml.gz"
                full = EpgDownloadFull(urlText)
                print "[Praxi][EPG] respaldo completo | codigo=" + full.code.ToStr() + " | bytes=" + full.size.ToStr() + " | ms=" + full.elapsedMs.ToStr()
                if full.code = 200 and full.size > 0 and full.size <= EpgMaxBytes() and full.path <> ""
                    downloadComplete = EpgConsumeFile(full.path, st)
                    totalBytes = totalBytes + full.size
                    if downloadComplete then fragments = 1
                    if not downloadComplete then print "[Praxi][EPG] respaldo descartado | XMLTV incompleto o no válido"
                else
                    print "[Praxi][EPG] respaldo no disponible | respuesta HTTP o tamaño inválido"
                end if
                if full.path <> "" then CreateObject("roFileSystem").Delete(full.path)
            else
                carry = ""
                fromByte = 0
                expectedTotal = 0
                documentStarted = false
                documentTail = ""
                while fromByte < EpgMaxBytes()
                    if m.top.cancelRequested = true then exit while
                    if CreateObject("roDateTime").AsSeconds() - started >= EpgTotalSeconds() then exit while
                    part = EpgDownloadRange(urlText, fromByte, fromByte + EpgChunkBytes() - 1)
                    print "[Praxi][EPG] respaldo por fragmento | desde=" + fromByte.ToStr() + " | codigo=" + part.code.ToStr() + " | bytes=" + part.size.ToStr()
                    if part.code = 206
                        if part.rangeValid <> true
                            print "[Praxi][EPG] respaldo rechazado | Content-Range inconsistente"
                            exit while
                        end if
                        if expectedTotal = 0 then expectedTotal = part.totalBytes
                        if part.totalBytes <> expectedTotal or expectedTotal > EpgMaxBytes()
                            print "[Praxi][EPG] respaldo detenido | tamaño total inválido"
                            exit while
                        end if
                        if part.rangeStart <> fromByte or part.rangeEnd < fromByte then exit while
                        if part.text = "" then exit while
                        parsed = EpgConsumeText(part.text, st, carry)
                        carry = parsed.carry
                        if parsed.ok <> true then exit while
                        if Instr(1, LCase(part.text), "<tv") > 0 then documentStarted = true
                        documentTail = Right(documentTail + part.text, 512)
                        fragments = fragments + 1
                        fromByte = part.rangeEnd + 1
                        totalBytes = totalBytes + part.size
                        if part.complete = true
                            if documentStarted and Instr(1, LCase(documentTail), "</tv>") > 0
                                downloadComplete = true
                            else
                                print "[Praxi][EPG] respaldo incompleto | falta cierre XMLTV"
                            end if
                            exit while
                        end if
                    else if part.code = 200
                        print "[Praxi][EPG] servidor sin Range | lectura completa limitada"
                        if part.size <= EpgMaxBytes() and part.path <> ""
                            downloadComplete = EpgConsumeFile(part.path, st)
                            totalBytes = totalBytes + part.size
                            if downloadComplete then fragments = fragments + 1
                        else
                            print "[Praxi][EPG] respuesta completa descartada | tamaño inválido"
                        end if
                        if part.path <> "" then CreateObject("roFileSystem").Delete(part.path)
                        exit while
                    else
                        print "[Praxi][EPG] respaldo detenido | respuesta no utilizable"
                        exit while
                    end if
                end while
                if not downloadComplete and totalBytes >= EpgMaxBytes()
                    print "[Praxi][EPG] respaldo detenido | alcanzó límite de lectura"
                end if
            end if
            if downloadComplete then exit for
            print "[Praxi][EPG] respaldo sin datos procesables | se intenta la siguiente URL configurada"
            if CreateObject("roDateTime").AsSeconds() - started >= EpgTotalSeconds() then exit for
        end for
    end if

    if st.channelsDone <> true then EpgFinalizeChannelMatches(st)
    fallback = EpgExpandState(st)
    for each appName in fallback.programs
        jsonPrograms[appName] = fallback.programs[appName]
    end for
    complete = jsonValid or downloadComplete
    matched = jsonPrograms.Count()
    guideChannels = st.guideChannelCount
    if jsonValid then guideChannels = jsonGuideChannels
    ambiguousApps = fallback.ambiguousChannels.Count()
    completeText = "no"
    if complete then completeText = "si"
    print "[Praxi][EPG] fin | completa=" + completeText + " | bytes=" + totalBytes.ToStr() + " | fragmentos=" + fragments.ToStr() + " | canalesGuia=" + guideChannels.ToStr() + " | coincidenciasUnicas=" + (st.uniqueMatches + jsonMatched).ToStr() + " | canalesAmbiguos=" + ambiguousApps.ToStr() + " | idsAmbiguos=" + st.ambiguousGuideIds.ToStr() + " | canalesConProgramacion=" + matched.ToStr()
    m.top.result = { ok: complete, complete: complete, programs: jsonPrograms, ambiguousChannels: fallback.ambiguousChannels, uniqueMatches: st.uniqueMatches + jsonMatched, ambiguousGuideIds: st.ambiguousGuideIds, matched: matched, guideChannels: guideChannels, fragments: fragments, totalBytes: totalBytes, fetchedAt: fetchedAt }
end sub
