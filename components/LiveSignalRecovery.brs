' Recuperación de señal para TV en vivo (todas las vistas: guía con lista,
' vista pequeña y pantalla completa). Ante error, corte, bloqueo o falta de
' carga, reintenta el MISMO canal hasta 3 veces con esperas de 2, 3 y 4 s,
' mostrando "Recuperando la señal..." en la barra de estado del reproductor.
' Si ninguna de las 3 recupera la señal, RecoveryGiveUp aplica el respaldo de
' cada vista (pantalla completa pasa al siguiente canal; las otras cierran).

function TvRetryMax() as Integer
    return 3
end function

function TvRetryDelay(attempt as Integer) as Integer
    delays = [2, 3, 4]
    if attempt < 0 or attempt >= delays.Count() then return delays[delays.Count() - 1]
    return delays[attempt]
end function

function TvSignalRecoveryStart(reason as String) as Boolean
    ' Un reintento ya programado absorbe los eventos repetidos del mismo fallo.
    if m.recoveryState = "RECOVERING" then return true
    if m.recoveryState = "FAILED" then return false
    if m.closingPlayer = true then return false
    if m.player.visible <> true then return false
    attempt = AsInt(m.tvSignalRetries)
    maxRetries = TvRetryMax()
    if attempt >= maxRetries then return false
    m.tvSignalRetries = attempt + 1
    delay = TvRetryDelay(attempt)
    PraxiProviderLog("TV", "SEÑAL: reintento " + m.tvSignalRetries.ToStr() + " de " + maxRetries.ToStr() + " en " + delay.ToStr() + " s · motivo " + reason)
    m.recoveryIdx = m.gridIdx
    m.recoveryState = "RECOVERING"
    StopRecoveryTimers()
    m.player.statusMessage = "Recuperando la señal..."
    ' Durante la espera la guía de TV sigue mostrando el cuadro en carga, sin tapar el video.
    if m.liveTvScreen <> invalid then m.liveTvScreen.playerState = "buffering"
    t = CreateObject("roSGNode", "Timer")
    t.duration = delay
    t.repeat = false
    t.ObserveField("fire", "OnTvSignalRetry")
    m.tvSignalTimer = t
    t.control = "start"
    return true
end function

sub OnTvSignalRetry(event as Object)
    if m.player.visible <> true or m.closingPlayer = true then return
    if m.recoveryState <> "RECOVERING" then return
    idx = RecoveryIndexOfPlaying()
    if idx < 0
        m.recoveryState = "IDLE"
        RecoveryGiveUp("canal_no_disponible")
        return
    end if
    m.recoveryInternal = true
    PlayLiveItem(idx, (m.liveFullscreen = true))
    m.recoveryInternal = false
end sub

' Índice en la lista actual del canal que se estaba reproduciendo (la lista puede cambiar durante la espera).
function RecoveryIndexOfPlaying() as Integer
    if m.items = invalid then return -1
    code = SafeStr(m.player.channelCode)
    if code = "" then return -1
    idx = AsInt(m.recoveryIdx)
    if idx >= 0 and idx < m.items.Count()
        if SafeStr(m.items[idx].channelCode) = code then return idx
    end if
    for i = 0 to m.items.Count() - 1
        if SafeStr(m.items[i].channelCode) = code then return i
    end for
    return -1
end function

' Se llama cuando ya no quedan reintentos. Cada vista aplica su respaldo.
sub RecoveryGiveUp(reason as String)
    if m.player.visible <> true or m.closingPlayer = true then return
    if m.startupPlayback = true
        if TryStartupFallback()
            m.startupPlayback = false
            return
        end if
    end if
    m.startupPlayback = false
    maxRetries = TvRetryMax()
    if m.liveFullscreen = true
        PraxiProviderLog("TV", "SEÑAL: sin recuperar tras " + maxRetries.ToStr() + " reintentos · motivo " + reason + " · pasa al siguiente canal")
        RecoveryQueue(reason)
        return
    end if
    PraxiProviderLog("TV", "SEÑAL: sin recuperar tras " + maxRetries.ToStr() + " reintentos · motivo " + reason)
    msg = "No se pudo reproducir este canal. Elige otro."
    if TvGuideContext()
        m.tvStatusMessage = msg
        ClosePlayer()
    else
        ClosePlayer()
        ShowUiNotice(msg)
    end if
end sub

' Punto único de entrada para cualquier fallo de reproducción en TV en vivo.
sub RecoverOrFallback(reason as String)
    if TvSignalRecoveryStart(reason) then return
    RecoveryGiveUp(reason)
end sub
