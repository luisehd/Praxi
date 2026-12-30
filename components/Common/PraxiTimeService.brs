sub init()
    m.syncTask = m.top.FindNode("syncTask")
    m.refreshTimer = m.top.FindNode("refreshTimer")
    m.syncEpoch = 0
    m.syncClock = invalid
    m.syncInFlight = false
    if m.syncTask <> invalid then m.syncTask.ObserveField("result", "OnPraxiTimeSyncResult")
    if m.refreshTimer <> invalid
        m.refreshTimer.ObserveField("fire", "OnPraxiTimeRefreshTimer")
        m.refreshTimer.control = "start"
    end if
    SyncIfStale()
end sub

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

sub OnPraxiTimeSyncResult(event as Object)
    m.syncInFlight = false
    result = event.GetData()
    if result = invalid or result.ok <> true
        reason = "resultado_invalido"
        if result <> invalid and result.reason <> invalid then reason = result.reason
        PraxiLogWrite("[Praxi][Hora] sincronización fallida | motivo=" + reason + " | respaldo=reloj_internet_anterior_si_existe")
        return
    end if
    epoch = Int(result.epoch)
    if epoch < 1577836800 or epoch > 2051222400
        PraxiLogWrite("[Praxi][Hora] sincronización rechazada | motivo=epoch_fuera_de_rango")
        return
    end if
    m.syncEpoch = epoch
    m.syncClock = CreateObject("roTimespan")
    m.syncClock.Mark()
    m.top.ready = true
    m.top.syncVersion = m.top.syncVersion + 1
    source = SafeStr(result.source)
    cdmx = SafeStr(result.cdmx)
    elapsed = 0
    if result.elapsedMs <> invalid then elapsed = result.elapsedMs
    PraxiLogWrite("[Praxi][Hora] sincronizada | fuente=" + source + " | epoch=" + epoch.ToStr() + " | CDMX=" + cdmx + " | offset=-06:00 | msSolicitud=" + elapsed.ToStr())
end sub
