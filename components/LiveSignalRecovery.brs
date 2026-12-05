' Recuperación de señal para la vista dividida de TV en vivo (módulo independiente).
' Si el canal se corta o marca error, reintenta el mismo canal hasta 3 veces
' mostrando "Recuperando la señal...". La pantalla completa conserva su propia lógica.
function TvSignalRecoveryStart(reason as String) as Boolean
    if not TvGuideContext() then return false
    if m.liveFullscreen = true then return false
    if m.player.visible <> true then return false
    if m.closingPlayer = true then return false
    if m.recoveryState = "FAILED" then return false
    if m.player.localLiveExhausted = true then return false
    if AsInt(m.tvSignalRetries) >= 3
        PraxiProviderLog("TV", "SEÑAL: sin recuperar tras 3 reintentos · motivo " + reason)
        ClosePlayerCore()
        ExitLiveGuideToMenu()
        ShowUiNotice("No se pudo recuperar la señal de este canal.")
        return true
    end if
    m.tvSignalRetries = AsInt(m.tvSignalRetries) + 1
    PraxiProviderLog("TV", "SEÑAL: reintento " + m.tvSignalRetries.ToStr() + " · motivo " + reason)
    m.recoveryState = "RECOVERING"
    StopRecoveryTimers()
    if m.liveTvScreen <> invalid then m.liveTvScreen.statusText = "Recuperando la señal..."
    t = CreateObject("roSGNode", "Timer")
    t.duration = 2
    t.repeat = false
    t.ObserveField("fire", "OnTvSignalRetry")
    m.tvSignalTimer = t
    t.control = "start"
    return true
end function

sub OnTvSignalRetry(event as Object)
    if not TvGuideContext() then return
    if m.player.visible <> true or m.closingPlayer = true then return
    if m.recoveryState <> "RECOVERING" then return
    m.recoveryInternal = true
    PlayLiveItem(m.gridIdx, false)
    m.recoveryInternal = false
    if m.liveTvScreen <> invalid then m.liveTvScreen.statusText = "Recuperando la señal..."
end sub
