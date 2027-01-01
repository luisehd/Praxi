sub init()
    m.syncTask = m.top.FindNode("syncTask")
    m.refreshTimer = m.top.FindNode("refreshTimer")
    m.logStampTimer = m.top.FindNode("logStampTimer")
    globalAA = GetGlobalAA()
    if globalAA <> invalid then globalAA.praxiLogPrefix = "[---- --:--:--]"
    if m.global <> invalid
        if m.global.praxiLogPrefix = invalid
            m.global.AddFields({ praxiLogPrefix: "[---- --:--:--]" })
        else
            m.global.praxiLogPrefix = "[---- --:--:--]"
        end if
    end if
    m.syncEpoch = 0
    m.syncClock = invalid
    m.syncInFlight = false
    if m.syncTask <> invalid then m.syncTask.ObserveField("result", "OnPraxiTimeSyncResult")
    if m.refreshTimer <> invalid
        m.refreshTimer.ObserveField("fire", "OnPraxiTimeRefreshTimer")
        m.refreshTimer.control = "start"
    end if
    if m.logStampTimer <> invalid
        m.logStampTimer.ObserveField("fire", "OnPraxiLogStampTimer")
        m.logStampTimer.control = "start"
    end if
    SyncIfStale()
end sub

function PraxiTimeServiceTern(condition as Boolean, trueValue as String, falseValue as String) as String
    if condition then return trueValue
    return falseValue
end function


function PraxiTimeServiceParseEpochText(value as String) as Integer
    textValue = value.Trim()
    if Len(textValue) <> 10 then return 0
    parsed = 0
    for digitIndex = 1 to Len(textValue)
        digitValue = Instr(1, "0123456789", Mid(textValue, digitIndex, 1)) - 1
        if digitValue < 0 then return 0
        parsed = parsed * 10 + digitValue
    end for
    return parsed
end function

function GetNowEpoch() as Integer
    if m.syncClock = invalid then return 0
    return m.syncEpoch + Int(m.syncClock.TotalMilliseconds() / 1000)
end function

sub SyncIfStale()
    if m.syncInFlight = true or m.syncTask = invalid then return
    if m.syncClock <> invalid
        if m.syncClock.TotalMilliseconds() < 900000 then return
    end if
    m.syncInFlight = true
    m.syncTask.control = "RUN"
end sub

sub OnPraxiTimeRefreshTimer(event as Object)
    SyncIfStale()
end sub

sub OnPraxiLogStampTimer(event as Object)
    UpdatePraxiLogPrefix()
end sub

sub UpdatePraxiLogPrefix()
    epoch = GetNowEpoch()
    globalAA = GetGlobalAA()
    if globalAA = invalid and m.global = invalid then return
    if epoch <= 0
        if globalAA <> invalid then globalAA.praxiLogPrefix = "[---- --:--:--]"
        if m.global <> invalid then m.global.praxiLogPrefix = "[---- --:--:--]"
        return
    end if
    parts = PraxiTimeCdmxParts(epoch)
    prefix = "[" + PraxiTimePad(parts.month, 2) + PraxiTimePad(parts.day, 2) + " " + PraxiTimePad(parts.hour, 2) + ":" + PraxiTimePad(parts.minute, 2) + ":" + PraxiTimePad(parts.second, 2) + "]"
    if globalAA <> invalid then globalAA.praxiLogPrefix = prefix
    if m.global <> invalid then m.global.praxiLogPrefix = prefix
end sub

sub OnPraxiTimeSyncResult(event as Object)
    m.syncInFlight = false
    result = event.GetData()
    if result <> invalid
        primaryStatus = SafeStr(result.primaryStatus)
        if primaryStatus = "sincronizada"
            PraxiLogWrite("[Praxi][Hora] intento | fuente=cloudflare_trace | resultado=ok")
        else
            PraxiLogWrite("[Praxi][Hora] intento | fuente=cloudflare_trace | resultado=fallida | motivo=" + primaryStatus)
        end if
        if SafeStr(result.fallbackStatus) <> "no_intentado" and SafeStr(result.fallbackStatus) <> ""
            PraxiLogWrite("[Praxi][Hora] paso a segunda fuente | motivo=" + SafeStr(result.fallbackReason))
            PraxiLogWrite("[Praxi][Hora] intento | fuente=google_generate_204_date_gmt | resultado=" + SafeStr(result.fallbackStatus) + PraxiTimeServiceTern(SafeStr(result.fallbackStatus) = "fallida", " | motivo=" + SafeStr(result.fallbackReason), ""))
        end if
    end if
    if result = invalid or result.ok <> true
        reason = "resultado_invalido"
        if result <> invalid and result.reason <> invalid then reason = result.reason
        conserva = "no"
        if m.syncClock <> invalid then conserva = "si"
        PraxiLogWrite("[Praxi][Hora] sincronización fallida | motivo=" + reason + " | conserva_anterior=" + conserva)
        return
    end if
    epoch = PraxiTimeServiceParseEpochText(SafeStr(result.epochText))
    if epoch < 1577836800 or epoch > 2051222400
        conserva = "no"
        if m.syncClock <> invalid then conserva = "si"
        PraxiLogWrite("[Praxi][Hora] sincronización rechazada | motivo=epoch_fuera_de_rango | conserva_anterior=" + conserva)
        return
    end if
    m.syncEpoch = epoch
    m.syncClock = CreateObject("roTimespan")
    m.syncClock.Mark()
    UpdatePraxiLogPrefix()
    m.top.ready = true
    m.top.syncVersion = m.top.syncVersion + 1
    source = SafeStr(result.source)
    cdmx = PraxiTimeCdmxIso(epoch)
    elapsed = 0
    if result.elapsedMs <> invalid then elapsed = result.elapsedMs
    PraxiLogWrite("[Praxi][Hora] sincronizada | fuente=" + source + " | epoch=" + epoch.ToStr() + " | CDMX=" + cdmx + " | offset=-06:00 | msSolicitud=" + elapsed.ToStr())
end sub
