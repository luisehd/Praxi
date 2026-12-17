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

sub runLiveEpg()
    nowSec = CreateObject("roDateTime").AsSeconds()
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
        patternText = "<programme\s+start=""(\d{14}[^""]*)""\s+stop=""(\d{14}[^""]*)""\s+channel=""([^""]*)""[^>]*>\s*<title[^>]*>([^<]*)</title>"
        regex = CreateObject("roRegex", patternText, "is")
        for each url in urls
            text = EpgDownload(SafeText(url))
            if text <> ""
                ok = true
                matches = regex.MatchAll(text)
                for each m1 in matches
                    if m1.Count() >= 5
                        chanKey = LCase(m1[3].Trim())
                        if wanted[chanKey] = true
                            startSec = EpgToSeconds(m1[1])
                            stopSec = EpgToSeconds(m1[2])
                            if nowSec >= startSec and nowSec < stopSec
                                if programs[chanKey] = invalid
                                    programs[chanKey] = { title: EpgUnescape(m1[4]), start: startSec, stop: stopSec }
                                end if
                            end if
                        end if
                    end if
                end for
            end if
        end for
    end if
    m.top.result = { ok: ok, programs: programs, fetchedAt: nowSec }
end sub
