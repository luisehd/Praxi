' Módulo HomeScreen: TV en vivo: selección y reproducción.
' Comparte el contexto m del componente HomeScreen; no es un componente SceneGraph autónomo.

sub OnLiveTvSelectionChanged(event as Object)
    idx = event.GetData()
    if idx = invalid or idx < 0 then return
    if m.liveFavoritesMode = true
        headerIndex = m.liveFavoritesHeaderIndex
        if headerIndex >= 0
            if idx = headerIndex then return
            if idx > headerIndex then idx = idx - 1
        end if
    end if
    if idx < m.items.Count() then m.gridIdx = idx
end sub

sub PlayLiveItem(idx as Integer, fullscreen as Boolean)
    isPreview = (m.livePreviewStartPending = true or (m.livePreviewActive = true and m.region = "guide"))
    m.livePreviewStartPending = false
    wasFullscreen = (m.liveFullscreen = true)
    isSplitEntry = (m.liveSplitEntry = true)
    m.liveSplitEntry = false
    if m.NAV = invalid or m.navIdx < 0 or m.navIdx >= m.NAV.Count() then return
    if idx < 0 or idx >= m.items.Count() then return
    RecoveryCancel()
    m.localLiveNoPlayingFailureHandled = false
    if m.liveReconnecting <> true then m.liveReconnectCount = 0
    m.liveReconnectIdx = idx
    m.liveReconnectFullscreen = fullscreen
    it = m.items[idx]
    if m.liveGuideContentNode <> invalid
        guideNodes = m.liveGuideContentNode.GetChildren(-1, 0)
        for each guideNode in guideNodes
            guideNode.shortDescriptionLine2 = ""
        end for
        if idx >= 0 and idx < guideNodes.Count() then guideNodes[idx].shortDescriptionLine2 = "playing"
    end if
    StopLivePreview()
    LiveProbeInterrupt()
    m.tvStatusMessage = ""
    m.gridIdx = idx
    m.player.displayMode = Tern(isPreview, "preview", Tern(fullscreen, "fullscreen", "embedded"))
    m.liveFullscreen = fullscreen

    m.content.visible = false
    if m.liveTvScreen <> invalid
        if isPreview
            m.liveTvScreen.visible = false
        else
            m.liveTvScreen.visible = true
            m.liveTvScreen.isFullscreen = fullscreen
            selectedListIndex = idx
            if m.liveFavoritesMode = true and m.liveFavoritesHeaderIndex >= 0 and idx >= m.liveFavoritesHeaderIndex
                selectedListIndex = idx + 1
            end if
            m.liveTvScreen.selectedIndex = selectedListIndex
            m.liveTvScreen.channelName = SafeStr(it.name)
            UpdateLiveTvEpgForItem(it, fullscreen, isPreview)
            m.liveTvScreen.playerState = "buffering"
            m.liveTvScreen.statusText = "Cargando canal..."
            m.liveTvScreen.loadingTitle = "Cargando " + SafeStr(it.name) + "..."
            m.liveTvScreen.loadingSubtitle = "Preparando la transmisión."
            m.liveTvScreen.loadingVisible = (isSplitEntry and not fullscreen)
        end if
    end if
    m.player.visible = true
    if fullscreen then m.top.SetFocus(true)
    m.player.channelName = SafeStr(it.name)
    m.player.channelLogo = LiveChannelEffectiveImageUrl(it)
    catName = "TV en vivo"
    columnId = 76182
    if m.catIdx >= 0 and m.catIdx < m.categories.Count()
        catName = SafeStr(m.categories[m.catIdx].name)
        if catName = "" then catName = SafeStr(m.categories[m.catIdx].label)
        columnId = GetCatId(m.categories[m.catIdx])
    end if
    if columnId <= 0 then columnId = 76182
    m.player.channelCategory = catName
    m.player.channelNumber = (idx + 1).ToStr()
    m.player.columnId = columnId
    m.player.localLiveExhausted = false
    m.player.localLiveChannelKey = LiveProbeKeyOf(it)
    m.player.localLivePlaybackMetrics = invalid
    m.player.localLiveUrls = []
    m.player.localLiveHeaders = []
    m.player.localLiveSourceCodes = []
    effectiveCandidateUrls = LiveProbeChannelField(it, "candidateUrls")
    if it._isLocalLive = true and effectiveCandidateUrls <> invalid and effectiveCandidateUrls.Count() > 0
        playbackOptions = LiveApplyPlaybackScoreOrder(it)
        m.player.localLiveChannelKey = LiveProbeKeyOf(it)
        if playbackOptions <> invalid
            m.player.localLiveUrls = playbackOptions.urls
            m.player.localLiveHeaders = playbackOptions.headers
            m.player.localLiveSourceCodes = playbackOptions.sources
        end if
    end if
    m.recoveryGeneration = m.recoveryGeneration + 1
    m.player.requestGeneration = m.recoveryGeneration
    m.recoveryState = "LOADING"
    m.switchingLive = true
    m.player.channelCode = LiveProbeEffectiveChannelCode(it)
    m.tvBufferLogged = false
    m.liveLoadClock = CreateObject("roTimespan")
    m.liveLoadClock.Mark()
    PraxiProviderLog("TV", "SELECCIÓN: " + SafeStr(it.name) + " · categoría " + catName)
    PraxiProviderLog("TV", "OPCIONES: orden de fuentes" + LiveSourceCodesText(m.player.localLiveSourceCodes))
    PraxiProviderLog("TV", "CARGA: iniciada")
    if fullscreen then m.player.poke = true
    if isPreview
        m.livePreviewActive = true
        m.livePreviewChannelKey = LiveProbeKeyOf(it)
        m.livePreviewItem = it
        UpdateLivePreviewInfo()
        ' Iniciar la vigilancia desde la solicitud de preview; no depender de que ObserveField(state) llegue al padre.
        StartLivePreviewOverlayDismissTimer()
    end if
end sub

' Código interno de la fuente de una opción de TV en vivo (S1, S2, S3 o C-XX). Nunca se registran nombres ni URLs.
function LiveSourceCodeAt(codes as Dynamic, index as Integer) as String
    if type(codes) <> "roArray" then return "--"
    if index < 0 or index >= codes.Count() then return "--"
    code = SafeStr(codes[index]).Trim()
    if code = "" then return "--"
    return code
end function

' Orden de fuentes de las opciones de un canal, por ejemplo " 1:S2 2:S1 3:S3".
function LiveSourceCodesText(codes as Dynamic) as String
    if type(codes) <> "roArray" then return " --"
    text = ""
    for i = 0 to codes.Count() - 1
        text = text + " " + (i + 1).ToStr() + ":" + LiveSourceCodeAt(codes, i)
    end for
    if text = "" then return " --"
    return text
end function

sub ChangeLiveAlternative(direction as Integer)
    if m.player = invalid or not m.player.visible then return
    alternativeCount = m.player.localLiveAlternativeCount
    currentIndex = m.player.localLiveAlternativeIndex
    if alternativeCount = invalid or alternativeCount <= 1 then return
    if currentIndex = invalid or currentIndex < 0 then currentIndex = 0
    targetIndex = currentIndex + direction
    if targetIndex < 0 then targetIndex = alternativeCount - 1
    if targetIndex >= alternativeCount then targetIndex = 0
    if targetIndex = currentIndex then return
    optionText = "Cambiando a opción " + (targetIndex + 1).ToStr() + "/" + alternativeCount.ToStr() + "..."
    m.switchingLive = true
    m.recoveryState = "LOADING"
    m.player.statusMessage = optionText
    if m.liveTvScreen <> invalid then m.liveTvScreen.statusText = optionText
    m.player.localLiveSelectAlternative = targetIndex
end sub

sub RecoveryCancel()
    m.recoveryGeneration = m.recoveryGeneration + 1
    CancelLiveLocalRefresh()
    m.recoveryState = "IDLE"
    if m.player <> invalid then m.player.statusMessage = ""
    if m.liveTvScreen <> invalid then m.liveTvScreen.loadingVisible = false
    CancelLiveReconnect()
end sub
sub LogLivePlaybackFailure(reason as String)
    state = SafeStr(m.player.state)
    message = SafeStr(m.player.lastErrorMessage)
    detail = SafeStr(m.player.lastErrorDetail)
    errorCode = m.player.lastErrorCode
    if errorCode = invalid then errorCode = 0
    fase = "no determinada"
    detailLower = LCase(detail)
    if InStr(1, detailLower, "fase=posterior a playing") > 0
        fase = "posterior a playing"
    else if InStr(1, detailLower, "fase=antes de playing") > 0
        fase = "antes de playing"
    end if
    line = "CORTE: " + reason + " · estado=" + state + " · código=" + errorCode.ToStr() + " · fase=" + fase
    alternativeIndex = m.player.localLiveAlternativeIndex
    alternativeCount = m.player.localLiveAlternativeCount
    if alternativeIndex <> invalid and alternativeCount <> invalid and alternativeIndex >= 0 and alternativeIndex < alternativeCount
        line = line + " · alternativa=" + (alternativeIndex + 1).ToStr() + "/" + alternativeCount.ToStr() + " · fuente=" + LiveSourceCodeAt(m.player.localLiveSourceCodes, alternativeIndex)
    end if
    if message <> "" then line = line + " · mensaje=" + message
    if detail <> "" then line = line + " · detalle=" + detail
    PraxiProviderLog("TV", line)
end sub

' Reintento de un canal tras un error definitivo del reproductor: 2 intentos (a los 2 s y a los 5 s).
' Solo se activa desde OnPlayerState; no hay temporizadores en segundo plano.
sub LiveReconnectSchedule(textoEstado as String)
    m.liveReconnectCount = m.liveReconnectCount + 1
    pausa = 2.0
    segundos = "2"
    if m.liveReconnectCount > 1
        pausa = 5.0
        segundos = "5"
    end if
    PraxiProviderLog("TV", "RECONEXIÓN: intento " + m.liveReconnectCount.ToStr() + " de 2 en " + segundos + " s")
    m.liveReconnectPending = true
    m.switchingLive = true
    m.player.statusMessage = textoEstado
    if m.liveTvScreen <> invalid
        m.liveTvScreen.playerState = "buffering"
        m.liveTvScreen.loadingVisible = false
        m.liveTvScreen.statusText = textoEstado
    end if
    if m.liveReconnectTimer = invalid
        m.liveReconnectTimer = CreateObject("roSGNode", "Timer")
        m.liveReconnectTimer.repeat = false
        m.liveReconnectTimer.ObserveField("fire", "OnLiveReconnectTimer")
    end if
    m.liveReconnectTimer.control = "stop"
    m.liveReconnectTimer.duration = pausa
    m.liveReconnectTimer.control = "start"
end sub

sub OnLiveReconnectTimer(event as Object)
    if m.liveReconnectPending <> true then return
    m.liveReconnectPending = false
    idx = m.liveReconnectIdx
    if idx < 0 or idx >= m.items.Count()
        LiveReconnectGiveUp()
        return
    end if
    if idx >= 0 and idx < m.items.Count() and m.items[idx]._isLocalLive = true
        if StartLiveLocalRefresh(idx) then return
    end if
    ExecuteLiveReconnect(idx)
end sub

sub ExecuteLiveReconnect(idx as Integer)
    if idx < 0 or idx >= m.items.Count()
        LiveReconnectGiveUp()
        return
    end if
    m.liveReconnecting = true
    PraxiProviderLog("TV", "RECONEXIÓN: ejecutando intento " + m.liveReconnectCount.ToStr() + " · índice=" + idx.ToStr())
    PlayLiveItem(idx, m.liveReconnectFullscreen)
    m.liveReconnecting = false
end sub

function StartLiveLocalRefresh(idx as Integer) as Boolean
    if idx < 0 or idx >= m.items.Count() then return false
    CancelLiveLocalRefresh()
    task = CreateObject("roSGNode", "LiveSourceTask")
    if task = invalid
        PraxiProviderLog("TV", "RECONEXIÓN: no se pudo crear tarea de actualización de fuentes; se usará la fuente actual")
        return false
    end if
    m.liveLocalRefreshGeneration = m.liveLocalRefreshGeneration + 1
    task.refreshGeneration = m.liveLocalRefreshGeneration
    task.playbackGeneration = m.recoveryGeneration
    ' La lista se vuelve a descargar de la misma fuente del canal (idioma o país).
    refreshSource = SafeStr(m.items[idx].countryCode)
    if refreshSource = "" then refreshSource = "spa"
    task.sourceKey = refreshSource
    task.refreshChannelId = LiveReconnectIdentityKey(m.items[idx])
    ' El índice solo identifica el objeto publicado; la tarea no recibe ni conserva su referencia.
    task.refreshChannelIndex = LiveProbeSnapshotIndexOf(m.items[idx])
    task.cancelRequested = false
    task.ObserveField("result", "OnLiveLocalRefreshResult")
    m.liveLocalRefreshTask = task
    PraxiProviderLog("TV", "RECONEXIÓN: actualizando fuentes locales desde M3U antes de repetir el canal")
    task.control = "RUN"
    return true
end function

sub CancelLiveLocalRefresh()
    m.liveLocalRefreshGeneration = m.liveLocalRefreshGeneration + 1
    if m.liveLocalRefreshTask <> invalid
        m.liveLocalRefreshTask.cancelRequested = true
        m.liveLocalRefreshTask.control = "STOP"
        m.liveLocalRefreshTask = invalid
    end if
end sub

function LiveReconnectIdentityKey(channel as Object) as String
    if channel = invalid then return ""
    normalizedName = LiveFavoriteNormalizeName(SafeStr(channel.name))
    region = LiveFavoriteRegion(channel)
    if normalizedName <> "" then return "name:" + normalizedName + ":" + region
    tvgId = LCase(SafeStr(channel.tvgId).Trim())
    if tvgId <> "" then return "tvg:" + tvgId
    channelId = LCase(SafeStr(channel.id).Trim())
    if channelId <> "" then return "id:" + channelId
    return ""
end function

sub LiveReconnectApplyDelta(existingChannel as Object, refreshedChannel as Object)
    if existingChannel = invalid or refreshedChannel = invalid then return
    arrayFields = ["candidateUrls", "candidateQualities", "candidateSources", "candidateDeclaredSpanish", "candidateDeclaredDual", "candidateSourceNames"]
    for each fieldName in arrayFields
        if refreshedChannel.DoesExist(fieldName)
            LiveChannelRuntimeSet(existingChannel, fieldName, LiveProbeCopyArray(refreshedChannel[fieldName]))
        end if
    end for
    if refreshedChannel.DoesExist("candidateHeaders")
        LiveChannelRuntimeSet(existingChannel, "candidateHeaders", LiveProbeCopyHeaders(refreshedChannel.candidateHeaders))
    end if
    if refreshedChannel.candidateUrls <> invalid and refreshedChannel.candidateUrls.Count() > 0
        sourceIndexes = []
        for sourceIndex = 0 to refreshedChannel.candidateUrls.Count() - 1
            sourceIndexes.Push(sourceIndex)
        end for
        LiveChannelRuntimeSet(existingChannel, "candidateSourceIndexes", sourceIndexes)
        LiveChannelRuntimeSet(existingChannel, "playbackSourceOrder", LiveProbeCopyArray(sourceIndexes))
        LiveChannelRuntimeSet(existingChannel, "effectiveChannelCode", "DIRECT_MULTI:" + SafeStr(refreshedChannel.candidateUrls[0]))
    end if
    if LiveChannelEffectiveImageUrl(existingChannel) = ""
        refreshedImage = FirstImageUrl(refreshedChannel)
        if refreshedImage <> "" then LiveChannelRuntimeSet(existingChannel, "effectiveImageUrl", refreshedImage)
    end if
end sub

sub OnLiveLocalRefreshResult(event as Object)
    task = event.GetRoSGNode()
    if task = invalid or m.liveLocalRefreshTask = invalid then return
    if not task.isSameNode(m.liveLocalRefreshTask) then return
    if task.refreshGeneration <> m.liveLocalRefreshGeneration or task.playbackGeneration <> m.recoveryGeneration
        m.liveLocalRefreshTask = invalid
        return
    end if
    m.liveLocalRefreshTask = invalid
    wantedId = SafeStr(task.refreshChannelId)
    wantedSnapshotIndex = -1
    if task.refreshChannelIndex <> invalid then wantedSnapshotIndex = Int(task.refreshChannelIndex)
    idx = -1
    if wantedId <> "" and wantedSnapshotIndex >= 0
        ' Un canal publicado se resuelve por índice y se valida además su identidad estable.
        for itemIndex = 0 to m.items.Count() - 1
            currentChannel = m.items[itemIndex]
            if currentChannel <> invalid and currentChannel._snapshotIndex <> invalid
                if Int(currentChannel._snapshotIndex) = wantedSnapshotIndex
                    currentId = LiveReconnectIdentityKey(currentChannel)
                    if LCase(currentId) = LCase(wantedId)
                        idx = itemIndex
                        exit for
                    end if
                end if
            end if
        end for
    else if wantedId <> ""
        ' Los favoritos sintéticos no tienen índice de snapshot: se resuelven por identidad.
        for itemIndex = 0 to m.items.Count() - 1
            currentId = LiveReconnectIdentityKey(m.items[itemIndex])
            if LCase(currentId) = LCase(wantedId)
                idx = itemIndex
                exit for
            end if
        end for
    end if
    if idx < 0
        PraxiProviderLog("TV", "RECONEXIÓN: resultado descartado; la identidad del canal ya no está en la lista")
        LiveReconnectGiveUp()
        return
    end if
    m.liveReconnectIdx = idx
    result = event.GetData()
    refreshed = invalid
    if result <> invalid and result.ok = true and result.channels <> invalid
        for each candidate in result.channels
            candidateId = LiveReconnectIdentityKey(candidate)
            if wantedId <> "" and LCase(candidateId) = LCase(wantedId)
                refreshed = candidate
                exit for
            end if
        end for
    end if
    if refreshed <> invalid and refreshed.candidateUrls <> invalid and refreshed.candidateUrls.Count() > 0
        previous = m.items[idx]
        urlsChanged = false
        previousUrls = LiveProbeChannelField(previous, "candidateUrls")
        if previousUrls = invalid or previousUrls.Count() <> refreshed.candidateUrls.Count()
            urlsChanged = true
        else
            for urlIndex = 0 to refreshed.candidateUrls.Count() - 1
                if SafeStr(previousUrls[urlIndex]) <> SafeStr(refreshed.candidateUrls[urlIndex])
                    urlsChanged = true
                    exit for
                end if
            end for
        end if
        LiveReconnectApplyDelta(previous, refreshed)
        if urlsChanged
            PraxiProviderLog("TV", "RECONEXIÓN: M3U renovada; alternativas URL actualizadas=" + refreshed.candidateUrls.Count().ToStr())
        else
            PraxiProviderLog("TV", "RECONEXIÓN: M3U renovada; la URL publicada no cambió")
        end if
    else
        PraxiProviderLog("TV", "RECONEXIÓN: no se encontró una fuente renovada para el canal; se conserva la URL anterior")
    end if
    ExecuteLiveReconnect(idx)
end sub

sub LiveReconnectGiveUp()
    m.liveReconnectPending = false
    guideContext = TvGuideContext()
    msg = "Sin señal en este canal. Elige otro canal."
    if guideContext then m.tvStatusMessage = msg
    if m.liveTvScreen <> invalid then m.liveTvScreen.statusText = msg
    ClosePlayer()
    if not guideContext then ShowUiNotice(msg)
end sub

' Cancela un reintento pendiente. RecoveryCancel y StopLiveChannelProbe lo llaman cuando el usuario
' cambia de canal, cierra el reproductor, abre paneles o sale de TV.
sub CancelLiveReconnect()
    if m.liveReconnectTimer <> invalid then m.liveReconnectTimer.control = "stop"
    if m.liveReconnectPending = true
        m.liveReconnectPending = false
        m.switchingLive = false
        if m.liveTvScreen <> invalid then m.liveTvScreen.statusText = ""
    end if
    m.liveReconnectIdx = -1
end sub

sub OnLocalLiveFailure(event as Object)
    if m.player = invalid or event = invalid then return
    generation = event.GetData()
    if generation = invalid then return
    if generation <> m.recoveryGeneration
        PraxiProviderLog("TV", "RECUPERACIÓN: notificación local obsoleta descartada · generación=" + generation.ToStr() + " · solicitud=" + m.recoveryGeneration.ToStr())
        return
    end if
    if m.livePreviewActive = true and SafeStr(m.player.displayMode) = "preview"
        PraxiProviderLog("TV", "VISTA PREVIA: agotadas las alternativas del canal; se prueba el siguiente candidato")
        LivePreviewPlayNextCandidate()
        return
    end if
    if m.NAV = invalid or m.navIdx < 0 or m.navIdx >= m.NAV.Count() then return
    if not IsLiveSection(m.NAV[m.navIdx].id) or not m.player.visible then return
    if m.player.localLiveExhausted <> true then return
    PraxiProviderLog("TV", "RECUPERACIÓN: notificación independiente de fallo local recibida · generación=" + generation.ToStr())
    HandleLivePlaybackError("fallo local notificado")
end sub

sub HandleLivePlaybackError(reason as String)
    if m.NAV = invalid or m.navIdx < 0 or m.navIdx >= m.NAV.Count() then return
    if not IsLiveSection(m.NAV[m.navIdx].id) then return
    if InStr(1, LCase(SafeStr(m.player.lastErrorDetail)), "motivo=sin_playing") > 0
        if m.localLiveNoPlayingFailureHandled = true then return
        m.localLiveNoPlayingFailureHandled = true
        if m.liveReconnectTimer <> invalid then m.liveReconnectTimer.control = "stop"
        m.liveReconnectPending = false
        m.switchingLive = false
        PraxiProviderLog("TV", "RECUPERACIÓN: última opción sin playing; se muestra fallo final sin reiniciar el ciclo")
        LiveReconnectGiveUp()
        return
    end if
    if m.liveReconnectPending = true then return
    m.switchingLive = false
    LogLivePlaybackFailure(reason)
    if m.liveReconnectCount < 2 and m.liveReconnectIdx >= 0 and m.liveReconnectIdx < m.items.Count()
        LiveReconnectSchedule("Reconectando...")
        return
    end if
    if m.liveReconnectCount > 0 then PraxiProviderLog("TV", "RECONEXIÓN: sin éxito tras " + m.liveReconnectCount.ToStr() + " intentos")
    LiveReconnectGiveUp()
end sub


sub RequestFullLiveChannel(idx as Integer)
    RecoveryCancel()
    if m.items.Count() = 0 then return
    if idx < 0 then idx = m.items.Count() - 1
    if idx >= m.items.Count() then idx = 0
    protected = false
    if m.catIdx >= 0 and m.catIdx < m.categories.Count()
        protected = IsCatAdult(m.categories[m.catIdx])
    end if
    if IsLocked(m.items[idx]) then protected = true
    if protected and not m.adultUnlocked
        m.pinContext = "fullchannel"
        m.adultPendingIdx = idx
        PinDispatch()
        return
    end if
    PlayLiveItem(idx, true)
end sub
sub SelectFullLiveCategory()
    RecoveryCancel()
    if m.categories = invalid then return
    idx = m.fullPanelCursor
    if idx < 0 or idx >= m.categories.Count() then return
    if m.catIdx >= 0 and m.catIdx < m.categories.Count()
        if IsCatAdult(m.categories[m.catIdx]) and idx <> m.catIdx then m.adultUnlocked = false
    end if
    if IsCatAdult(m.categories[idx]) and not m.adultUnlocked
        m.pinContext = "fullcategory"
        m.adultPendingCat = idx
        m.adultPendingIdx = -1
        PinDispatch()
        return
    end if
    if idx = m.catIdx and m.items.Count() > 0
        m.fullPanelMode = "channels"
        CalculateFullPanelWidth("channels")
        m.fullPanelWaiting = false
        m.fullPanelCursor = m.gridIdx
        key = GetCatId(m.categories[idx]).ToStr()
        if m.fullPanelPositions[key] <> invalid then m.fullPanelCursor = m.fullPanelPositions[key]
        if m.fullPanelCursor < 0 or m.fullPanelCursor >= m.items.Count() then m.fullPanelCursor = 0
        RenderFullLivePanel()
        return
    end if
    m.catIdx = idx
    m.savedLiveCatIdx = idx
    m.fullPanelMode = "loading"
    m.fullPanelWaiting = true
    RenderFullLivePanel()
    LoadItemsForCurrentCategory()
end sub
sub ExitLiveFullscreen()
    RecoveryCancel()
    CloseFullLivePanel()
    m.liveFullscreen = false
    LiveProbeInterrupt()
    m.player.displayMode = "embedded"
    m.content.visible = false

    if m.liveTvScreen <> invalid
        m.liveTvScreen.visible = true
        m.liveTvScreen.isFullscreen = false
        m.liveTvScreen.channelName = SafeStr(m.player.channelName)
        videoNode = m.player.FindNode("video")
        bgNode = m.player.FindNode("playerBg")
        if videoNode <> invalid
            videoNode.translation = [0, 216]
            videoNode.width = 1152
            videoNode.height = 480
        end if
        if bgNode <> invalid
            bgNode.translation = [0, 216]
            bgNode.width = 1152
            bgNode.height = 480
        end if
        if m.liveReconnectIdx >= 0 and m.liveReconnectIdx < m.items.Count()
            UpdateLiveTvEpgForItem(m.items[m.liveReconnectIdx], false, false)
        end if
        TvFocusList()
    end if
end sub
function HandleFullLiveKey(key as String) as Boolean
    if m.NAV = invalid then return false
    if m.navIdx < 0 then return false
    if m.navIdx >= m.NAV.Count() then return false
    if m.fullPanelMode = ""
        if key = "up"
            RequestFullLiveChannel(m.gridIdx - 1)
        else if key = "down"
            RequestFullLiveChannel(m.gridIdx + 1)
        else if key = "OK" or key = "left" or key = "right"
            OpenFullLivePanel()
        else if key = "back"
            ExitLiveFullscreen()
            SyncMenuVisibility() : RenderHeader() : RenderGrid()
        else
            m.player.poke = true
        end if
        return true
    end if
    if key = "back"
        if m.fullPanelMode = "channels" or m.fullPanelMode = "loading"
            if m.fullPanelMode = "channels" and m.catIdx >= 0 and m.catIdx < m.categories.Count()
                m.fullPanelPositions[GetCatId(m.categories[m.catIdx]).ToStr()] = m.fullPanelCursor
            end if
            m.fullPanelMode = "categories"
            CalculateFullPanelWidth("categories")
            m.fullPanelWaiting = false
            m.fullPanelCursor = m.catIdx
            RenderFullLivePanel()
        else
            CloseFullLivePanel()
        end if
        return true
    end if
    if m.fullPanelMode = "loading" then return true
    count = m.categories.Count()
    if m.fullPanelMode = "channels" then count = m.items.Count()
    if key = "up" and m.fullPanelCursor > 0
        m.fullPanelCursor = m.fullPanelCursor - 1
        RenderFullLivePanel()
    else if key = "down" and m.fullPanelCursor < count - 1
        m.fullPanelCursor = m.fullPanelCursor + 1
        RenderFullLivePanel()
    else if key = "left" and m.fullPanelMode = "channels"
        if m.NAV[m.navIdx].id = "vivo" and HasCurrentCategory()
            m.fullPanelPositions[GetCatId(m.categories[m.catIdx]).ToStr()] = m.fullPanelCursor
            m.fullPanelMode = "categories"
            CalculateFullPanelWidth("categories")
            m.fullPanelWaiting = false
            m.fullPanelCursor = m.catIdx
            RenderFullLivePanel()
        end if
    else if key = "right" and m.fullPanelMode = "categories"
        SelectFullLiveCategory()
    else if key = "OK"
        if m.fullPanelMode = "categories"
            SelectFullLiveCategory()
        else if m.fullPanelMode = "channels" and m.items.Count() > 0
            idx = m.fullPanelCursor
            if m.catIdx >= 0 and m.catIdx < m.categories.Count()
                m.fullPanelPositions[GetCatId(m.categories[m.catIdx]).ToStr()] = idx
            end if
            CloseFullLivePanel()
            RequestFullLiveChannel(idx)
        end if
    end if
    return true
end function