' Praxi · HomeScreen · HomeScreenDiagnostics.
' Script del mismo componente SceneGraph; comparte el contexto m de HomeScreen.

sub OnSearchScreenLog(event as Object)
    PraxiProviderLog("SEARCH", SafeStr(event.GetData()))
end sub

' Diagnóstico de memoria (build 338): memoria disponible de la app con roAppMemoryMonitor (KB, % de uso y límite de primer plano).
' El límite requiere Roku OS 13.0 o superior; en versiones anteriores el registro indica "no disponible".
sub PraxiMemLog(stage as String)
    detail = "no disponible"
    osMajor = 0
    di = CreateObject("roDeviceInfo")
    if di <> invalid
        osVersion = di.GetOSVersion()
        if osVersion <> invalid then osMajor = Val(SafeStr(osVersion.major))
    end if
    if osMajor >= 13
        mon = CreateObject("roAppMemoryMonitor")
        if mon <> invalid
            detail = "disponible=" + PraxiMemNumText(mon.GetChannelAvailableMemory()) + " KB · uso=" + PraxiMemNumText(mon.GetMemoryLimitPercent()) + "%"
            lim = mon.GetChannelMemoryLimit()
            if lim <> invalid then detail = detail + " · límiteFG=" + PraxiMemNumText(lim.maxForegroundMemory)
        end if
    end if
    line = "[MEM] " + stage + " · " + detail
    PraxiLogWrite(line)
    PraxiAppendTvLogEntry(line)
end sub

function PraxiMemNumText(value as Dynamic) as String
    if value = invalid then return "?"
    return value.ToStr()
end function

sub PraxiProviderLog(providerId as String, message as String, category = "" as String)
    if category = ""
        if UCase(providerId) = "TV"
            category = "TV"
        else if SafeStr(m.vodDetailMode) = "series" or SafeStr(m.vodDetailMode) = "episode"
            category = "Series"
        else
            category = "Peliculas"
        end if
    end if
    sourceCode = ""
    if UCase(providerId) = "TV"
        if m.player <> invalid then sourceCode = SafeStr(m.player.channelCode)
        if Len(sourceCode) > 4 then sourceCode = ""
    else
        sourceCode = PraxiProviderLogCode(providerId)
    end if
    title = ""
    if category = "TV"
        if m.player <> invalid then title = SafeStr(m.player.channelName)
    else if m.lastVodPlaybackItem <> invalid
        title = SafeStr(m.lastVodPlaybackItem.name)
    end if
    if title = "" and m.player <> invalid then title = SafeStr(m.player.channelName)
    line = PraxiHomeLogPrefix(sourceCode, title) + message
    PraxiLogWrite(line)
    if category = "TV"
        PraxiAppendTvLogEntry(line)
    else
        PraxiAppendLogEntry(line, category)
    end if
end sub

function PraxiHomeLogPrefix(sourceCode as String, title as String) as String
    if sourceCode = "" then sourceCode = "--"
    if title = "" then title = "--" else title = Left(title, 7)
    return "[" + sourceCode + "] [" + title + "] "
end function

function PraxiLogTimestamp() as String
    dt = CreateObject("roDateTime")
    dt.ToLocalTime()
    return Right("0" + dt.GetDayOfMonth().ToStr(), 2) + "/" + Right("0" + dt.GetMonth().ToStr(), 2) + " " + Right("0" + dt.GetHours().ToStr(), 2) + ":" + Right("0" + dt.GetMinutes().ToStr(), 2) + ":" + Right("0" + dt.GetSeconds().ToStr(), 2)
end function

sub PraxiAppendLogEntry(line as String, category = "Peliculas" as String)
    reg = CreateObject("roRegistrySection", "PraxiLogs")
    seq = 0
    seqText = reg.Read("seq")
    if seqText <> "" then seq = Val(seqText)
    seq = seq + 1
    slot = seq mod 90
    stampedLine = PraxiLogTimestamp() + " " + line
    reg.Write("entry90_" + slot.ToStr(), stampedLine)
    reg.Write("cat90_" + slot.ToStr(), category)
    reg.Write("seq", seq.ToStr())
    reg.Flush()
end sub

sub PraxiAppendTvLogEntry(line as String)
    reg = CreateObject("roRegistrySection", "PraxiTvLogs")
    seq = 0
    seqText = reg.Read("seq")
    if seqText <> "" then seq = Val(seqText)
    seq = seq + 1
    reg.Write("entry_" + (seq mod 200).ToStr(), PraxiLogTimestamp() + " " + PraxiTvLogClean(line))
    reg.Write("seq", seq.ToStr())
    reg.Flush()
end sub

function PraxiTvLogClean(text as String) as String
    out = ""
    for each part in text.Split(" ")
        low = LCase(part)
        if Instr(1, low, "://") = 0 and Instr(1, low, "http") = 0 and Instr(1, low, "direct_multi") = 0
            out = out + part + " "
        end if
    end for
    return out.Trim()
end function
