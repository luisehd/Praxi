' Recuperación unificada de señal TV: espera de 12 s, cuatro intentos,
' máximo 15 s para iniciar, 12 s ante buffering posterior y 5 s entre intentos.
function TvRetryMax() as Integer
    return 4
end function
function TvRetryDelay(attempt as Integer) as Integer
    return 5
end function
function TvInitialWaitSeconds() as Integer
    return 12
end function
function TvAttemptStartupSeconds() as Integer
    return 15
end function
function TvAttemptBufferingSeconds() as Integer
    return 12
end function
function TvStableSeconds() as Integer
    return 3
end function
sub TvStableStart()
    TvStableStop()
    t = CreateObject("roSGNode", "Timer")
    if t = invalid then return
    t.AddField("generation", "integer", false)
    t.generation = m.recoveryGeneration
    t.duration = Tern(m.recoveryState = "VERIFYING", TvStableSeconds(), 25)
    t.repeat = false
    t.ObserveField("fire", "OnTvStableTimeout")
    m.tvStableTimer = t
    t.control = "start"
end sub
sub TvStableStop()
    if m.tvStableTimer <> invalid then m.tvStableTimer.control = "stop"
    m.tvStableTimer = invalid
end sub
sub OnTvStableTimeout(event as Object)
    t = event.GetRoSGNode()
    if t = invalid or m.tvStableTimer = invalid then return
    if not t.isSameNode(m.tvStableTimer) then return
    if t.generation <> m.recoveryGeneration then return
    m.tvStableTimer = invalid
    if m.recoveryState = "VERIFYING"
        if m.player.visible <> true then return
        PraxiProviderLog("TV", "SEÑAL: recuperación confirmada tras reproducción estable")
        m.recoveryState = "PLAYING"
        m.tvSignalRetries = 0
        m.tvRecoveryReason = ""
        m.player.statusMessage = ""
    else if m.recoveryState = "PLAYING"
        m.tvSignalRetries = 0
    end if
end sub
sub TvScheduleSignalTimer(seconds as Integer, kind as String)
    if m.tvSignalTimer <> invalid then m.tvSignalTimer.control = "stop"
    t = CreateObject("roSGNode", "Timer")
    if t = invalid
        RecoveryGiveUp("timer_unavailable")
        return
    end if
    t.AddField("generation", "integer", false)
    t.AddField("kind", "string", false)
    t.generation = m.recoveryGeneration
    t.kind = kind
    t.duration = seconds
    t.repeat = false
    t.ObserveField("fire", "OnTvSignalRetry")
    m.tvSignalTimer = t
    t.control = "start"
end sub
function TvSignalRecoveryStart(reason as String) as Boolean
    if m.closingPlayer = true or m.player.visible <> true then return false
    if m.recoveryState = "WAITING" or m.recoveryState = "RECOVERING" or m.recoveryState = "VERIFYING" or m.recoveryState = "BUFFERING"
        return true
    end if
    if m.recoveryState = "LOADING" and AsInt(m.tvSignalRetries) > 0 then return true
    m.recoveryIdx = RecoveryIndexOfPlaying()
    if m.recoveryIdx < 0 then m.recoveryIdx = m.gridIdx
    m.tvSignalRetries = 0
    m.tvRecoveryReason = reason
    StopRecoveryTimers()
    if reason = "buffering"
        m.recoveryState = "BUFFERING"
        m.player.statusMessage = "Señal débil"
        if m.liveTvScreen <> invalid then m.liveTvScreen.playerState = "buffering"
        PraxiProviderLog("TV", "SEÑAL: Señal débil · espera 12 s")
        RecoveryWatch("buffering", TvAttemptBufferingSeconds())
    else
        m.recoveryState = "WAITING"
        m.player.statusMessage = "Señal interrumpida"
        if m.liveTvScreen <> invalid then m.liveTvScreen.playerState = "buffering"
        PraxiProviderLog("TV", "SEÑAL: Señal interrumpida · espera inicial 12 s")
        TvScheduleSignalTimer(TvInitialWaitSeconds(), "initial")
    end if
    return true
end function
sub TvBeginAttempt()
    if m.player.visible <> true or m.closingPlayer = true then return
    if AsInt(m.tvSignalRetries) >= TvRetryMax()
        RecoveryGiveUp("reintentos_agotados")
        return
    end if
    idx = RecoveryIndexOfPlaying()
    if idx < 0
        RecoveryGiveUp("canal_no_disponible")
        return
    end if
    m.tvSignalRetries = AsInt(m.tvSignalRetries) + 1
    m.recoveryState = "RECOVERING"
    m.player.statusMessage = "Recuperando la señal..."
    PraxiProviderLog("TV", "SEÑAL: inicio del intento " + m.tvSignalRetries.ToStr() + " de 4")
    m.recoveryInternal = true
    PlayLiveItem(idx, (m.liveFullscreen = true))
    m.recoveryInternal = false
end sub
sub TvAttemptFailed(reason as String)
    if m.player.visible <> true or m.closingPlayer = true then return
    if m.recoveryState = "IDLE" or m.recoveryState = "PLAYING" then return
    if m.recoveryState = "WAITING" and m.tvSignalTimer <> invalid
        if SafeStr(m.tvSignalTimer.kind) = "next" then return
    end if
    StopRecoveryTimers()
    PraxiProviderLog("TV", "SEÑAL: intento " + AsInt(m.tvSignalRetries).ToStr() + " fallido · " + reason)
    if AsInt(m.tvSignalRetries) <= 0
        m.recoveryState = "WAITING"
        TvBeginAttempt()
        return
    end if
    if AsInt(m.tvSignalRetries) >= TvRetryMax()
        RecoveryGiveUp(reason)
        return
    end if
    m.recoveryState = "WAITING"
    m.player.statusMessage = "Recuperando la señal..."
    delaySeconds = TvRetryDelay(m.tvSignalRetries)
    PraxiProviderLog("TV", "SEÑAL: siguiente intento en " + delaySeconds.ToStr() + " s")
    TvScheduleSignalTimer(delaySeconds, "next")
end sub
sub OnTvSignalRetry(event as Object)
    t = event.GetRoSGNode()
    if t = invalid or m.tvSignalTimer = invalid then return
    if not t.isSameNode(m.tvSignalTimer) then return
    if t.generation <> m.recoveryGeneration then return
    kind = SafeStr(t.kind)
    m.tvSignalTimer = invalid
    if m.recoveryState <> "WAITING" then return
    if kind = "initial" or kind = "next" then TvBeginAttempt()
end sub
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
function RecoveryFailureMessage(reason as String) as String
    return "No se pudo recuperar la señal"
end function
sub RecoveryGiveUp(reason as String)
    if m.player.visible <> true or m.closingPlayer = true then return
    TvStableStop()
    if m.watchTimer <> invalid then m.watchTimer.control = "stop"
    m.watchTimer = invalid
    if m.tvSignalTimer <> invalid then m.tvSignalTimer.control = "stop"
    m.tvSignalTimer = invalid
    m.startupPlayback = false
    PraxiProviderLog("TV", "SEÑAL: sin recuperar tras cuatro intentos · " + reason)
    msg = RecoveryFailureMessage(reason)
    if TvGuideContext()
        m.tvStatusMessage = msg
        ClosePlayer()
    else
        ClosePlayer()
        ShowUiNotice(msg)
    end if
end sub
sub RecoverOrFallback(reason as String)
    if m.recoveryState = "VERIFYING" or (AsInt(m.tvSignalRetries) > 0 and m.recoveryState <> "PLAYING" and m.recoveryState <> "IDLE")
        TvAttemptFailed(reason)
        return
    end if
    if TvSignalRecoveryStart(reason) then return
    RecoveryGiveUp(reason)
end sub
