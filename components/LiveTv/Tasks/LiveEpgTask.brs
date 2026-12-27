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

' Registra todos los nombres XMLTV, pero solo conserva candidatos de asociación no ambiguos.
sub EpgRememberChannel(block as String, st as Object)
    headEnd = Instr(1, block, ">")
    if headEnd = 0 then return
    id = LCase(EpgAttr(Left(block, headEnd), "id").Trim())
    if id = "" then return
    if st.guideIdsSeen[id] = invalid
        st.guideIdsSeen[id] = true
        st.guideChannelCount = st.guideChannelCount + 1
    end if
    scanFrom = 1
    while scanFrom <= Len(block)
        dn = Instr(scanFrom, block, "<display-name")
        if dn = 0 then exit while
        gt = Instr(dn, block, ">")
        if gt = 0 then exit while
        closeTag = Instr(gt + 1, block, "</display-name>")
        if closeTag = 0 then exit while
        key = EpgNormalizeName(EpgUnescape(Mid(block, gt + 1, closeTag - gt - 1)))
        if key <> ""
            appNames = st.wanted[key]
            if appNames <> invalid
                if appNames.Count() = 1
                    appName = appNames[0]
                    if st.guideCandidatesById[id] = invalid then st.guideCandidatesById[id] = {}
                    st.guideCandidatesById[id][appName] = true
                    if st.guideIdsByApp[appName] = invalid then st.guideIdsByApp[appName] = {}
                    st.guideIdsByApp[appName][id] = true
                else
                    for each appName in appNames
                        st.ambiguousApps[appName] = true
                    end for
                end if
            end if
        end if
        scanFrom = closeTag + Len("</display-name>")
    end while
end sub

' Confirma asociaciones uno a uno: un ID XMLTV por canal de Praxi y un canal de Praxi por ID.
sub EpgFinalizeChannelMatches(st as Object)
    if st.matchesFinalized = true then return
    st.matchesFinalized = true
    for each guideId in st.guideCandidatesById
        candidates = st.guideCandidatesById[guideId]
        if candidates.Count() = 1
            appName = ""
            for each candidateName in candidates
                appName = candidateName
            end for
            guideIds = st.guideIdsByApp[appName]
            if guideIds <> invalid and guideIds.Count() = 1 and st.ambiguousApps[appName] <> true
                st.idNames[guideId] = appName
                st.uniqueMatches = st.uniqueMatches + 1
            else
                st.ambiguousGuideIds = st.ambiguousGuideIds + 1
                st.ambiguousApps[appName] = true
            end if
        else
            st.ambiguousGuideIds = st.ambiguousGuideIds + 1
            for each candidateName in candidates
                st.ambiguousApps[candidateName] = true
            end for
        end if
    end for
end sub

' Solo asigna el programa cuando el ID XMLTV ya fue validado como una asociación única.
sub EpgMatchProgramme(block as String, st as Object)
    headEnd = Instr(1, block, ">")
    if headEnd = 0 then return
    head = Left(block, headEnd)
    chanId = LCase(EpgAttr(head, "channel").Trim())
    if chanId = "" then return
    appName = st.idNames[chanId]
    if appName = invalid then return
    if st.ambiguousApps[appName] = true then return
    startSec = EpgToSeconds(EpgAttr(head, "start"))
    stopSec = EpgToSeconds(EpgAttr(head, "stop"))
    ' Conserva el programa actual y los siguientes dentro de una ventana de dos horas.
    if stopSec <= st.nowSec or startSec > st.nowSec + 7200 then return
    if stopSec <= startSec then return
    title = EpgTitle(block)
    if title = "" then return
    if st.programs[appName] = invalid then st.programs[appName] = []
    channelPrograms = st.programs[appName]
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
    st = { nowSec: nowSec, channelsDone: false, matchesFinalized: false, idNames: {}, wanted: {}, programs: {}, guideIdsSeen: {}, guideChannelCount: 0, guideCandidatesById: {}, guideIdsByApp: {}, ambiguousApps: {}, uniqueMatches: 0, ambiguousGuideIds: 0 }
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
    return st
end function

sub runLiveEpg()
    started = CreateObject("roDateTime").AsSeconds()
    nowSec = started
    names = m.top.channelNames
    st = EpgCreateState(names, nowSec)
    downloadComplete = false
    fragments = 0
    totalBytes = 0
    urls = m.top.urls
    if urls <> invalid and st.wanted.Count() > 0
        for each url in urls
            st = EpgCreateState(names, nowSec)
            fragments = 0
            totalBytes = 0
            urlText = SafeText(url)
            if LCase(Right(urlText, 7)) = ".xml.gz"
                full = EpgDownloadFull(urlText)
                print "[Praxi][EPG] respuesta completa | codigo=" + full.code.ToStr() + " | bytes=" + full.size.ToStr() + " | contentEncoding=" + full.encoding + " | ms=" + full.elapsedMs.ToStr()
                if full.code = 200 and full.size > 0 and full.size <= EpgMaxBytes() and full.path <> ""
                    downloadComplete = EpgConsumeFile(full.path, st)
                    totalBytes = full.size
                    if downloadComplete then fragments = 1
                    if not downloadComplete then print "[Praxi][EPG] fuente gzip rechazada | el cuerpo recibido no es XMLTV válido y decodificado"
                else
                    print "[Praxi][EPG] fuente gzip rechazada | HTTP fallido, archivo vacío o límite de 16 MB excedido"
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
                    print "[Praxi][EPG] respuesta | desde=" + fromByte.ToStr() + " | codigo=" + part.code.ToStr() + " | bytes=" + part.size.ToStr()
                    if part.code = 206
                        if part.rangeValid <> true
                            print "[Praxi][EPG] fragmento rechazado | Content-Range ausente/inconsistente o tamaño distinto"
                            exit while
                        end if
                        if expectedTotal = 0 then expectedTotal = part.totalBytes
                        if part.totalBytes <> expectedTotal or expectedTotal > EpgMaxBytes()
                            print "[Praxi][EPG] descarga detenida | tamaño total inválido o superior al límite"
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
                        totalBytes = fromByte
                        if part.complete = true
                            if documentStarted and Instr(1, LCase(documentTail), "</tv>") > 0
                                downloadComplete = true
                            else
                                print "[Praxi][EPG] documento XMLTV incompleto: falta la etiqueta de cierre"
                            end if
                            exit while
                        end if
                    else if part.code = 200
                        print "[Praxi][EPG] servidor ignora Range | lectura completa limitada a " + EpgMaxBytes().ToStr() + " bytes"
                        if part.size <= EpgMaxBytes() and part.path <> ""
                            downloadComplete = EpgConsumeFile(part.path, st)
                            totalBytes = part.size
                            if downloadComplete then fragments = fragments + 1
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
                if not downloadComplete and totalBytes >= EpgMaxBytes()
                    print "[Praxi][EPG] descarga detenida | alcanzó el límite sin completar XMLTV"
                end if
            end if
            if downloadComplete then exit for
            print "[Praxi][EPG] fuente sin datos procesables; se intenta la siguiente fuente"
            if CreateObject("roDateTime").AsSeconds() - started >= EpgTotalSeconds() then exit for
        end for
    end if
    if st.channelsDone <> true then EpgFinalizeChannelMatches(st)
    matched = st.programs.Count()
    guideChannels = st.guideChannelCount
    ambiguousApps = st.ambiguousApps.Count()
    completeText = "no"
    if downloadComplete then completeText = "si"
    print "[Praxi][EPG] fin | completa=" + completeText + " | bytes=" + totalBytes.ToStr() + " | fragmentos=" + fragments.ToStr() + " | canalesGuia=" + guideChannels.ToStr() + " | coincidenciasUnicas=" + st.uniqueMatches.ToStr() + " | canalesAmbiguos=" + ambiguousApps.ToStr() + " | idsAmbiguos=" + st.ambiguousGuideIds.ToStr() + " | canalesConProgramacion=" + matched.ToStr()
    m.top.result = { ok: downloadComplete, complete: downloadComplete, programs: st.programs, ambiguousChannels: st.ambiguousApps, uniqueMatches: st.uniqueMatches, ambiguousGuideIds: st.ambiguousGuideIds, matched: matched, guideChannels: guideChannels, fragments: fragments, totalBytes: totalBytes, fetchedAt: nowSec }
end sub

