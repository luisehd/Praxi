' LiveEpgTask.brs
' Lee la programación actual (XMLTV) de las guías declaradas por las listas M3U.
' Descarga solo los primeros 4 MB de cada guía (cabecera Range) para no agotar la memoria del Roku.
' Devuelve programas en curso por tvg-id: { ok, programs: { "<id>": { title, start, stop } } }.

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

' Descarga la primera parte de una guía. Devuelve el texto o "" si falla.
function EpgDownload(url as String) as String
    transfer = CreateObject("roUrlTransfer")
    port = CreateObject("roMessagePort")
    transfer.setMessagePort(port)
    transfer.setCertificatesFile("common:/certs/ca-bundle.crt")
    transfer.initClientCertificates()
    transfer.addHeader("User-Agent", "PraxiRoku/1.0 (app de Roku; github.com/luisehd/Praxi)")
    transfer.addHeader("Range", "bytes=0-4194303")
    transfer.SetUrl(url)
    transfer.AsyncGetToString()
    msg = wait(20000, port)
    if type(msg) = "roUrlEvent"
        code = msg.GetResponseCode()
        if code = 200 or code = 206 then return SafeText(msg.GetString())
    end if
    transfer.AsyncCancel()
    return ""
end function

function SafeText(val as Dynamic) as String
    if val = invalid then return ""
    if GetInterface(val, "ifString") <> invalid then return val
    return ""
end function

' Plazo total de la descarga de guías. Al cumplirse, la tarea devuelve lo que tenga; así la vista previa nunca se queda en «Cargando».
function EpgTotalSeconds() as Integer
    return 45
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

' Recorre la guía con búsqueda de texto lineal (sin expresiones regulares sobre el bloque completo)
' y guarda el programa en curso de cada canal pedido.
sub EpgScanText(text as String, wanted as Object, nowSec as Integer, programs as Object)
    scanFrom = 1
    while scanFrom > 0
        p = Instr(scanFrom, text, "<programme ")
        if p = 0 then exit while
        e = Instr(p, text, "</programme>")
        if e = 0 then exit while
        scanFrom = e + 12
        block = Mid(text, p, e - p)
        tagEnd = Instr(1, block, ">")
        if tagEnd > 0
            head = Left(block, tagEnd)
            chanKey = LCase(EpgAttr(head, "channel").Trim())
            if chanKey <> "" and wanted[chanKey] = true and programs[chanKey] = invalid
                startSec = EpgToSeconds(EpgAttr(head, "start"))
                stopSec = EpgToSeconds(EpgAttr(head, "stop"))
                if nowSec >= startSec and nowSec < stopSec
                    programs[chanKey] = { title: EpgTitle(block), start: startSec, stop: stopSec }
                end if
            end if
        end if
    end while
end sub

sub runLiveEpg()
    started = CreateObject("roDateTime").AsSeconds()
    nowSec = started
    wanted = {}
    ids = m.top.channelIds
    if ids <> invalid
        for each id in ids
            key = LCase(SafeText(id).Trim())
            if key <> "" then wanted[key] = true
        end for
    end if
    programs = {}
    ok = false
    urls = m.top.urls
    if urls <> invalid and wanted.Count() > 0
        for each url in urls
            if CreateObject("roDateTime").AsSeconds() - started >= EpgTotalSeconds() then exit for
            text = EpgDownload(SafeText(url))
            if text <> ""
                ok = true
                EpgScanText(text, wanted, nowSec, programs)
            end if
        end for
    end if
    m.top.result = { ok: ok, programs: programs, fetchedAt: nowSec }
end sub
