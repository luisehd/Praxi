sub InitializeVideoPlayerLiveTv()
    m.liveStatus = m.top.FindNode("liveStatus")
    m.previewLivePulse = m.top.FindNode("previewLivePulse")
    m.previewLiveHaloAnim = m.top.FindNode("previewLiveHaloAnim")
    m.liveStatusLabel = m.top.FindNode("liveStatusLabel")
    m.tvControlLegend = m.top.FindNode("tvControlLegend")
    m.tvControlLegendRow = m.top.FindNode("tvControlLegendRow")
    m.tvControlLegendEnter = m.top.FindNode("tvControlLegendEnter")
    m.tvControlLegendExit = m.top.FindNode("tvControlLegendExit")
    if m.tvControlLegendEnter <> invalid and m.tvControlLegendEnter.GetChildCount() > 0
        m.tvControlLegendEnter.GetChild(0).keyValue = [[0, 1080], [0, 942]]
    end if
    if m.tvControlLegendExit <> invalid and m.tvControlLegendExit.GetChildCount() > 0
        m.tvControlLegendExit.GetChild(0).keyValue = [[0, 942], [0, 1080]]
    end if
    m.tvControlLegendTimer = CreateObject("roSGNode", "Timer")
    if m.tvControlLegendTimer <> invalid
        m.tvControlLegendTimer.repeat = false
        m.tvControlLegendTimer.ObserveField("fire", "OnTvControlLegendTimer")
    end if
    m.tvControlLegendPhase = "idle"
    m.tvControlLegendGeneration = -1
    legendActions = []
    legendActions = AppendProfileHint(legendActions, "Atrás : Salir de pantalla completa")
    legendActions = AppendProfileHint(legendActions, "↑↓ : Cambiar de canal")
    legendActions = AppendProfileHint(legendActions, "asterisco : Brillo e idioma del audio")
    RenderProfileHint(m.tvControlLegendRow, legendActions, 1760, 80, 48, 30)
    m.liveGen = 0
    m.acceptLiveVideoEvents = true
    m.liveAudioDiagPending = false
    m.streamTask = invalid
    m.localLiveUrls = []
    m.localLiveHeaders = []
    m.localLiveIndex = -1
    m.localLiveAttempt = 0
    m.localLiveActive = false
    m.localLiveEverPlayed = false
    m.localLivePlayingAt = 0
    m.localLiveSegmentSeen = {}
    m.localLiveLastBufferSignature = ""
    m.localLiveMetricState = {}
    m.localLiveMetricsUrl = ""
    m.localLiveUnderrunActive = false
    m.localLiveStartGeneration = -1
    m.localLiveStartTimer = CreateObject("roSGNode", "Timer")
    if m.localLiveStartTimer <> invalid
        m.localLiveStartTimer.duration = 0.25
        m.localLiveStartTimer.repeat = false
        m.localLiveStartTimer.ObserveField("fire", "OnLocalLiveStartTimer")
    end if
    m.localLiveTimer = CreateObject("roSGNode", "Timer")
    m.localLiveTimer.duration = 15
    m.localLiveTimer.repeat = false
    m.localLiveTimer.ObserveField("fire", "OnLocalLiveTimeout")
    m.livePrebufferPending = false
    m.livePrebufferGeneration = -1
    m.livePrebufferTimer = CreateObject("roSGNode", "Timer")
    m.livePrebufferTimer.duration = 6
    m.livePrebufferTimer.repeat = false
    m.livePrebufferTimer.ObserveField("fire", "OnLivePrebufferTimeout")
    m.video.ObserveField("bufferingStatus", "OnLiveBufferingStatusChanged")
    m.video.ObserveField("streamInfo", "OnLocalLiveStreamInfoChanged")
    m.video.ObserveField("streamingSegment", "OnLocalLiveStreamingSegmentChanged")
    m.video.ObserveField("downloadedSegment", "OnLocalLiveDownloadedSegment")
    m.top.ObserveField("channelCode", "OnChannelCodeSet")
    m.top.ObserveField("localLiveSelectAlternative", "OnLocalLiveSelectAlternative")
    m.top.ObserveField("previewInfo", "OnPreviewInfo")
    m.top.ObserveField("previewTime", "OnPreviewTime")
    m.top.ObserveField("previewProgress", "OnPreviewProgress")
    m.top.ObserveField("previewSource", "OnPreviewSource")
    m.top.ObserveField("previewCount", "OnPreviewCount")
end sub

function CanShowTvControlLegend() as Boolean
    if m.tvControlLegend = invalid or m.tvControlLegendTimer = invalid then return false
    if m.osdMode <> "live" or m.top.displayMode <> "fullscreen" then return false
    if m.video.state <> "playing" or m.acceptLiveVideoEvents <> true then return false
    return true
end function

sub CancelTvControlLegend()
    if m.tvControlLegendTimer <> invalid then m.tvControlLegendTimer.control = "stop"
    if m.tvControlLegendEnter <> invalid then m.tvControlLegendEnter.control = "stop"
    if m.tvControlLegendExit <> invalid then m.tvControlLegendExit.control = "stop"
    if m.tvControlLegend <> invalid
        m.tvControlLegend.opacity = 0.0
        m.tvControlLegend.translation = [0, 1080]
        m.tvControlLegend.visible = false
    end if
    m.tvControlLegendPhase = "idle"
    m.tvControlLegendGeneration = -1
end sub

sub StartTvControlLegend()
    if not CanShowTvControlLegend() then return
    CancelTvControlLegend()
    m.tvControlLegendGeneration = m.liveGen
    m.tvControlLegendPhase = "delay"
    m.tvControlLegendTimer.duration = 2
    m.tvControlLegendTimer.repeat = false
    m.tvControlLegendTimer.control = "start"
end sub

sub OnTvControlLegendTimer(event as Object)
    if not CanShowTvControlLegend() or m.tvControlLegendGeneration <> m.liveGen
        CancelTvControlLegend()
        return
    end if

    if m.tvControlLegendPhase = "delay"
        m.tvControlLegend.visible = true
        m.tvControlLegend.opacity = 0.0
        m.tvControlLegend.translation = [0, 1080]
        m.tvControlLegendEnter.control = "start"
        m.tvControlLegendPhase = "enter"
        m.tvControlLegendTimer.duration = 0.5
        m.tvControlLegendTimer.control = "start"
    else if m.tvControlLegendPhase = "enter"
        m.tvControlLegend.opacity = 1.0
        m.tvControlLegend.translation = [0, 942]
        m.tvControlLegendPhase = "hold"
        m.tvControlLegendTimer.duration = 8
        m.tvControlLegendTimer.control = "start"
    else if m.tvControlLegendPhase = "hold"
        m.tvControlLegendExit.control = "start"
        m.tvControlLegendPhase = "exit"
        m.tvControlLegendTimer.duration = 0.5
        m.tvControlLegendTimer.control = "start"
    else if m.tvControlLegendPhase = "exit"
        CancelTvControlLegend()
    else
        CancelTvControlLegend()
    end if
end sub

sub OnPreviewInfo(event as Object)
    infoLabel = m.top.FindNode("previewInfoLabel")
    if infoLabel <> invalid then infoLabel.text = SafeStr(event.GetData())
end sub

sub OnPreviewTime(event as Object)
    text = SafeStr(event.GetData())
    label = m.top.FindNode("previewTimeLabel")
    if label <> invalid then label.text = text
    ' La barra de progreso solo aparece cuando hay un programa en curso.
    hasProgram = (text <> "")
    bar = m.top.FindNode("previewProgressBg")
    if bar <> invalid then bar.visible = hasProgram
    fill = m.top.FindNode("previewProgressFill")
    if fill <> invalid then fill.visible = hasProgram
end sub

sub OnPreviewProgress(event as Object)
    fill = m.top.FindNode("previewProgressFill")
    if fill = invalid then return
    p = event.GetData()
    if p < 0 then p = 0
    if p > 1 then p = 1
    fill.width = Int(p * 260)
end sub

sub OnPreviewSource(event as Object)
    label = m.top.FindNode("previewSourceLabel")
    if label <> invalid then label.text = SafeStr(event.GetData())
end sub

sub OnPreviewCount(event as Object)
    label = m.top.FindNode("previewCountLabel")
    if label <> invalid then label.text = SafeStr(event.GetData())
end sub

sub LogLiveAudioLanguages(reason as String)
    tracks = m.video.availableAudioTracks
    count = 0
    if tracks <> invalid then count = tracks.Count()
    if count = 0 then return
    m.liveAudioDiagPending = false
    current = SafeStr(m.video.currentAudioTrack)
    langs = ""
    active = "--"
    for i = 0 to count - 1
        lang = Left(SafeStr(tracks[i].Language), 8)
        if lang = "" then lang = "sin-idioma"
        if langs <> "" then langs = langs + "+"
        langs = langs + lang
        if SafeStr(tracks[i].Track) = current then active = lang
    end for
    if langs = "" then langs = "--"
    PraxiAudioTrackLog("IDIOMAS REPRODUCCION (" + reason + ") | pistas=" + count.ToStr() + " | idiomas=" + langs + " | activa=" + active, "TV/Audio")
end sub

sub OnChannelCodeSet(event as Object)
    channelCode = event.GetData()
    if channelCode = "" then return
    CancelTvControlLegend()
    m.top.localLiveAlternativeIndex = -1
    m.top.localLiveAlternativeCount = 0
    m.top.localLiveSelectAlternative = -1
    m.livePrebufferPending = false
    if m.livePrebufferTimer <> invalid then m.livePrebufferTimer.control = "stop"
    if m.localLiveStartTimer <> invalid then m.localLiveStartTimer.control = "stop"
    m.localLiveStartGeneration = -1
    StopVodStartupWatchdog()
    m.liveGen = m.top.requestGeneration
    m.vodGen = m.vodGen + 1
    m.acceptLiveVideoEvents = false
    m.video.control = "stop"
    m.video.content = invalid
    m.video.visible = false
    m.previousVideoState = "none"
    m.playGeneration = m.playGeneration + 1
    m.playStartedAt = CreateObject("roDateTime").AsSeconds()
    m.osdMode = "live"
    SetBrandLoading(false)
    m.top.statusMessage = ""
    m.osd.visible = false
    m.spinner.visible = true
    m.osdTitle.text    = m.top.channelName
    m.osdCategory.text = SafeStr(m.top.channelCategory)
    m.osdChNumber.text = "Canal " + SafeStr(m.top.channelNumber)
    m.osdLogo.uri       = SafeStr(m.top.channelLogo)
    m.liveBadge.visible = true
    m.liveBadgeLbl.visible = true
    m.directoBadge.visible = true
    m.directoLbl.visible = true
    m.progressFill.visible = true
    m.localLiveActive = false
    m.localLiveUrls = []
    m.localLiveHeaders = []
    m.localLiveSourceCodes = []
    m.localLiveIndex = -1
    LiveStallDisarm()
    if m.top.localLiveUrls <> invalid and m.top.localLiveUrls.Count() > 0
        m.localLiveUrls = m.top.localLiveUrls
        if m.top.localLiveHeaders <> invalid then m.localLiveHeaders = m.top.localLiveHeaders
        if m.top.localLiveSourceCodes <> invalid then m.localLiveSourceCodes = m.top.localLiveSourceCodes
        m.localLiveActive = true
        m.localLiveIndex = 0
        m.top.localLiveAlternativeCount = m.localLiveUrls.Count()
        m.top.vodHeaders = invalid
        m.top.localLiveExhausted = false
        m.localLiveStartGeneration = m.liveGen
        if m.localLiveStartTimer <> invalid
            m.localLiveStartTimer.control = "stop"
            m.localLiveStartTimer.duration = 0.25
            m.localLiveStartTimer.control = "start"
        else
            PlayLocalLiveUrlAt(0)
        end if
        return
    end if
    if Left(channelCode, 13) = "DIRECT_MULTI:"
        rawList = Mid(channelCode, 14)
        candUrls = rawList.Split("|")
        for each cu in candUrls
            if Left(LCase(cu), 7) = "http://" or Left(LCase(cu), 8) = "https://"
                directUrl = SafeStr(cu)
                m.spinner.visible = false
                fmt = StreamFormatForUrl(directUrl)
                if fmt = "" then fmt = "hls"
                PlayUrl(directUrl, invalid, true, fmt)
                return
            end if
        end for
        m.spinner.visible = false
        m.top.stateGeneration = m.liveGen
        m.top.state = "error"
        return
    end if
    if Left(channelCode, 7) = "DIRECT:"
        directUrl = Mid(channelCode, 8)
        m.spinner.visible = false
        fmt = StreamFormatForUrl(directUrl)
        if fmt = "" then fmt = "hls"
        PlayUrl(directUrl, invalid, true, fmt)
        return
    end if
    m.spinner.visible = false
    m.top.stateGeneration = m.liveGen
    m.top.state = "error"
end sub

sub StartPrebuffer(isLive as Boolean)
    if m.video = invalid then return
    limite = Tern(isLive, 6, 15)
    m.livePrebufferPending = true
    m.livePrebufferIsLive = isLive
    m.livePrebufferLimit = limite
    m.livePrebufferGeneration = PrebufferGeneration()
    if m.livePrebufferTimer <> invalid
        m.livePrebufferTimer.control = "stop"
        m.livePrebufferTimer.duration = limite
        m.livePrebufferTimer.control = "start"
    end if
    modo = "VOD"
    if isLive then modo = "TV"
    print "[Praxi][" + modo + "] Precarga iniciada; esperando bufferingStatus.prebufferDone (máximo " + limite.ToStr() + " s)"
    if isLive then PraxiAppendTvLogEntry("PREBUFFER: solicitado · generación=" + m.liveGen.ToStr() + " · intento=" + m.localLiveAttempt.ToStr() + " · estado=" + SafeStr(m.video.state))
    m.video.control = "prebuffer"
end sub

sub StartLiveOrPrebuffer(isLive as Boolean)
    if isLive and SafeStr(m.top.displayMode) = "preview"
        m.livePrebufferPending = false
        if m.livePrebufferTimer <> invalid then m.livePrebufferTimer.control = "stop"
        m.video.control = "play"
        return
    end if
    StartPrebuffer(isLive)
end sub

function PrebufferGeneration()
    if m.livePrebufferIsLive <> true then return m.vodGen
    return m.liveGen
end function

function LocalLiveBufferingSummary(status as Dynamic) as String
    if status = invalid then return "invalid"
    if type(status) <> "roAssociativeArray" then return "tipo=" + type(status)
    summary = ""
    if status.DoesExist("percentage") then summary = summary + "porcentaje=" + SafeStr(status.percentage)
    if status.DoesExist("isUnderrun")
        if summary <> "" then summary = summary + " · "
        summary = summary + "underrun=" + SafeStr(status.isUnderrun)
    end if
    if status.DoesExist("isInProgress")
        if summary <> "" then summary = summary + " · "
        summary = summary + "enProgreso=" + SafeStr(status.isInProgress)
    end if
    if status.DoesExist("prebufferDone")
        if summary <> "" then summary = summary + " · "
        summary = summary + "prebufferDone=" + SafeStr(status.prebufferDone)
    end if
    if summary = "" then summary = "sin campos reconocidos"
    return summary
end function

sub OnLiveBufferingStatusChanged(event as Object)
    status = event.GetData()
    if m.osdMode = "live" and m.localLiveActive
        underrunNow = false
        if type(status) = "roAssociativeArray" and status.DoesExist("isUnderrun")
            underrunNow = (status.isUnderrun = true)
        end if
        if underrunNow and not m.localLiveUnderrunActive
            m.localLiveMetricState.underruns = m.localLiveMetricState.underruns + 1
            LocalLivePublishMetrics()
        end if
        m.localLiveUnderrunActive = underrunNow
    end if
    if m.osdMode = "live" and m.localLiveActive and status <> invalid
        summary = LocalLiveBufferingSummary(status)
        if summary <> m.localLiveLastBufferSignature
            m.localLiveLastBufferSignature = summary
            fase = "antes de playing"
            if m.localLiveEverPlayed then fase = "posterior a playing"
            PraxiAppendTvLogEntry("BUFFERING LOCAL: " + summary + " · estado=" + SafeStr(m.video.state) + " · fase=" + fase + " · generación=" + m.liveGen.ToStr())
        end if
    end if
    if m.liveStallWatching = true then LiveStallProgress(status)
    if not m.livePrebufferPending then return
    if m.livePrebufferGeneration <> PrebufferGeneration() then return
    if status = invalid then return
    if status.prebufferDone = true
        if m.livePrebufferIsLive then PraxiAppendTvLogEntry("PREBUFFER: completado · generación=" + m.liveGen.ToStr())
        StartLivePlayback()
    end if
end sub

sub OnLivePrebufferTimeout(event as Object)
    timer = event.GetRoSGNode()
    if timer = invalid or m.livePrebufferTimer = invalid then return
    if not timer.isSameNode(m.livePrebufferTimer) then return
    if not m.livePrebufferPending then return
    if m.livePrebufferGeneration <> PrebufferGeneration() then return
    print "[Praxi] Precarga excedió " + SafeStr(m.livePrebufferLimit) + " s; inicio de respaldo para evitar espera indefinida"
    StartLivePlayback()
end sub

sub StartLivePlayback()
    if not m.livePrebufferPending then return
    if m.livePrebufferGeneration <> PrebufferGeneration() then return
    m.livePrebufferPending = false
    if m.livePrebufferTimer <> invalid then m.livePrebufferTimer.control = "stop"
    if m.osdMode = "live"
        PraxiAppendTvLogEntry("PLAY: orden enviado · generación=" + m.liveGen.ToStr() + " · intento=" + m.localLiveAttempt.ToStr() + " · estado previo=" + SafeStr(m.video.state))
    end if
    m.video.control = "play"
    if m.osdMode = "live" then LiveStallArm()
    ShowOSD()
end sub

sub OnLocalLiveStartTimer(event as Object)
    timer = event.GetRoSGNode()
    if timer = invalid or m.localLiveStartTimer = invalid then return
    if not timer.isSameNode(m.localLiveStartTimer) then return
    if m.localLiveActive <> true then return
    if m.localLiveStartGeneration <> m.liveGen then return
    if m.localLiveStartGeneration <> m.top.requestGeneration then return
    if m.osdMode <> "live" then return
    m.localLiveStartGeneration = -1
    PraxiAppendTvLogEntry("INICIO: sesión anterior liberada; iniciando canal local")
    PlayLocalLiveUrlAt(0)
end sub

function LocalLiveBrowserUserAgent() as String
    return "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36"
end function

function LocalLiveSourceCodeAt(codes as Dynamic, index as Integer) as String
    if type(codes) <> "roArray" then return "--"
    if index < 0 or index >= codes.Count() then return "--"
    code = SafeStr(codes[index]).Trim()
    if code = "" then return "--"
    return code
end function

sub PlayLocalLiveUrlAt(index as Integer)
    if m.localLiveUrls = invalid or index < 0 or index >= m.localLiveUrls.Count() then return
    m.localLiveIndex = index
    m.localLiveAttempt = m.localLiveAttempt + 1
    m.previousVideoState = "none"
    m.top.localLiveAlternativeIndex = index
    m.top.localLiveAlternativeCount = m.localLiveUrls.Count()
    m.localLiveEverPlayed = false
    m.localLivePlayingAt = 0
    m.localLiveLastBufferSignature = ""
    m.localLiveMetricState = { startSeconds: 0, maxWidth: 0, maxHeight: 0, bitrateSum: 0, bitrateSamples: 0, downloadSpeedSum: 0, downloadSpeedSamples: 0, segmentCount: 0, segmentErrors: 0, underruns: 0, rebufferCount: 0, measuredNetworkBitrateBps: 0 }
    m.localLiveMetricsUrl = SafeStr(m.localLiveUrls[index]).Trim()
    m.localLiveUnderrunActive = false
    m.top.localLivePlaybackMetrics = invalid
    m.liveAudioDiagPending = true
    m.top.lastErrorCode = 0
    m.top.lastErrorMessage = ""
    m.top.lastErrorDetail = ""
    url = SafeStr(m.localLiveUrls[index]).Trim()
    if not (Left(LCase(url), 7) = "http://" or Left(LCase(url), 8) = "https://") then return
    LiveStallDisarm()
    if m.localLiveTimer <> invalid then m.localLiveTimer.control = "stop"
    m.localLiveTimer = CreateObject("roSGNode", "Timer")
    if m.localLiveTimer <> invalid
        m.localLiveTimer.duration = 10
        m.localLiveTimer.repeat = false
        m.localLiveTimer.ObserveField("fire", "OnLocalLiveTimeout")
    end if
    m.livePrebufferPending = false
    if m.livePrebufferTimer <> invalid then m.livePrebufferTimer.control = "stop"
    m.livePrebufferTimer = CreateObject("roSGNode", "Timer")
    if m.livePrebufferTimer <> invalid
        m.livePrebufferTimer.duration = 6
        m.livePrebufferTimer.repeat = false
        m.livePrebufferTimer.ObserveField("fire", "OnLivePrebufferTimeout")
    end if
    m.spinner.visible = true
    m.top.statusMessage = ""
    m.top.vodHeaders = invalid
    m.video.control = "stop"
    m.video.content = invalid
    agent = CreateObject("roHttpAgent")
    headers = invalid
    if m.localLiveHeaders <> invalid and index < m.localLiveHeaders.Count()
        headers = m.localLiveHeaders[index]
    end if
    declaredHeaderCount = 0
    if type(headers) = "roAssociativeArray" then declaredHeaderCount = headers.Count()
    uaSource = "declarado"
    if declaredHeaderCount = 0
        uaSource = "navegador"
        headers = {}
        headers["User-Agent"] = LocalLiveBrowserUserAgent()
    end if
    agent.SetHeaders(headers)
    m.video.SetHttpAgent(agent)
    m.video.enableTrickPlay = false
    m.acceptLiveVideoEvents = true
    content = CreateObject("roSGNode", "ContentNode")
    content.url = url
    content.streamFormat = "hls"
    content.title = SafeStr(m.top.channelName)
    content.live = true
    content.playStart = 9999
    m.video.visible = true
    m.video.content = content
    print "[Praxi][TV Local] Alternativa " + (index + 1).ToStr() + "/" + m.localLiveUrls.Count().ToStr() + " | fuente=" + LocalLiveSourceCodeAt(m.localLiveSourceCodes, index) + " | canal=" + SafeStr(m.top.channelName) + " | intento=" + m.localLiveAttempt.ToStr() + " | encabezados=" + declaredHeaderCount.ToStr() + " | userAgent=" + uaSource + " | vigilancia=solo inicio hasta playing"
    StartLiveOrPrebuffer(true)
end sub

sub OnLocalLiveSelectAlternative(event as Object)
    if not m.localLiveActive or m.localLiveUrls = invalid then return
    requestedIndex = event.GetData()
    if requestedIndex = invalid or requestedIndex < 0 or requestedIndex >= m.localLiveUrls.Count() then return
    if requestedIndex = m.localLiveIndex then return
    LocalLivePublishMetrics()
    PraxiAppendTvLogEntry("CAMBIO MANUAL: alternativa " + (requestedIndex + 1).ToStr() + "/" + m.localLiveUrls.Count().ToStr() + " · fuente=" + LocalLiveSourceCodeAt(m.localLiveSourceCodes, requestedIndex) + " · generación=" + m.liveGen.ToStr())
    print "[Praxi][TV Local] Cambio manual a alternativa " + (requestedIndex + 1).ToStr() + "/" + m.localLiveUrls.Count().ToStr() + " | fuente=" + LocalLiveSourceCodeAt(m.localLiveSourceCodes, requestedIndex) + " | canal=" + SafeStr(m.top.channelName)
    PlayLocalLiveUrlAt(requestedIndex)
end sub

function TryNextLocalLiveUrl() as Boolean
    if not m.localLiveActive or m.localLiveUrls = invalid then return false
    nextIndex = m.localLiveIndex + 1
    if nextIndex >= m.localLiveUrls.Count()
        return false
    end if
    PlayLocalLiveUrlAt(nextIndex)
    return true
end function

sub FinishLocalLiveFailure(errorCode as Integer)
    if not m.localLiveActive then return
    m.localLiveActive = false
    m.localLiveStartGeneration = -1
    if m.localLiveStartTimer <> invalid then m.localLiveStartTimer.control = "stop"
    LiveStallDisarm()
    m.spinner.visible = false
    m.acceptLiveVideoEvents = false
    PraxiAppendTvLogEntry("FALLO LOCAL: URLs agotadas · generación=" + m.liveGen.ToStr() + " · último intento=" + m.localLiveAttempt.ToStr() + " · código=" + errorCode.ToStr())
    print "[Praxi][TV Local] Agotadas URLs para: " + SafeStr(m.top.channelName)
    m.video.control = "stop"
    m.video.content = invalid
    m.top.localLiveExhausted = true
    m.top.stateGeneration = m.liveGen
    m.top.state = "error"
    ' Notifica el fallo aunque state ya tuviera el valor "error".
    m.top.localLiveFailureGeneration = m.top.requestGeneration
end sub

sub LiveStallArm()
    m.liveStallWatching = true
    m.liveStallLastPct = -1
    LiveStallRestart()
end sub

sub LiveStallRestart()
    if m.localLiveTimer = invalid then return
    m.liveStallClock = CreateObject("roTimespan")
    m.liveStallClock.Mark()
    m.localLiveTimer.control = "stop"
    m.localLiveTimer.duration = 10
    m.localLiveTimer.control = "start"
end sub

sub LiveStallDisarm()
    m.liveStallWatching = false
    if m.localLiveTimer <> invalid then m.localLiveTimer.control = "stop"
end sub

sub LiveStallProgress(status as Dynamic)
    if type(status) = "roAssociativeArray"
        if status.DoesExist("percentage") then m.liveStallLastPct = status.percentage
    end if
    LiveStallRestart()
end sub

function LocalLiveMetricValue(info as Dynamic, key as String, alternateKey = "" as String) as Float
    if info = invalid or type(info) <> "roAssociativeArray" then return 0
    if info.DoesExist(key)
        if info[key] <> invalid then return Val(SafeStr(info[key]))
    end if
    if alternateKey <> "" and info.DoesExist(alternateKey)
        if info[alternateKey] <> invalid then return Val(SafeStr(info[alternateKey]))
    end if
    return 0
end function

sub OnLocalLiveStreamInfoChanged(event as Object)
    if not m.localLiveActive then return
    info = event.GetData()
    measured = LocalLiveMetricValue(info, "measuredBItrate", "measuredBitrate")
    if measured > 0
        m.localLiveMetricState.measuredNetworkBitrateBps = measured
        LocalLivePublishMetrics()
    end if
end sub

sub OnLocalLiveStreamingSegmentChanged(event as Object)
    if not m.localLiveActive then return
    info = event.GetData()
    width = LocalLiveMetricValue(info, "width", "Width")
    height = LocalLiveMetricValue(info, "height", "Height")
    if width > 0 and height > 0 and width * height > m.localLiveMetricState.maxWidth * m.localLiveMetricState.maxHeight
        m.localLiveMetricState.maxWidth = width
        m.localLiveMetricState.maxHeight = height
        LocalLivePublishMetrics()
    end if
end sub

sub OnLocalLiveDownloadedSegment(event as Object)
    if not m.localLiveActive then return
    info = event.GetData()
    if info = invalid or type(info) <> "roAssociativeArray" then return
    status = LocalLiveMetricValue(info, "status", "Status")
    if status <> 0
        m.localLiveMetricState.segmentErrors = m.localLiveMetricState.segmentErrors + 1
        LocalLivePublishMetrics()
        return
    end if
    segmentType = LocalLiveMetricValue(info, "segType", "SegType")
    if segmentType <> 0 and segmentType <> 2 then return
    width = LocalLiveMetricValue(info, "width", "Width")
    height = LocalLiveMetricValue(info, "height", "Height")
    if width > 0 and height > 0 and width * height > m.localLiveMetricState.maxWidth * m.localLiveMetricState.maxHeight
        m.localLiveMetricState.maxWidth = width
        m.localLiveMetricState.maxHeight = height
    end if
    bitrate = LocalLiveMetricValue(info, "bitrateBPS", "BitrateBPS")
    if bitrate > 0
        m.localLiveMetricState.bitrateSum = m.localLiveMetricState.bitrateSum + bitrate
        m.localLiveMetricState.bitrateSamples = m.localLiveMetricState.bitrateSamples + 1
    end if
    sizeBytes = LocalLiveMetricValue(info, "segSize", "SegSize")
    downloadMs = LocalLiveMetricValue(info, "downloadDuration", "DownloadDuration")
    if sizeBytes > 0 and downloadMs > 0
        speed = (sizeBytes * 8 * 1000) / downloadMs
        m.localLiveMetricState.downloadSpeedSum = m.localLiveMetricState.downloadSpeedSum + speed
        m.localLiveMetricState.downloadSpeedSamples = m.localLiveMetricState.downloadSpeedSamples + 1
    end if
    m.localLiveMetricState.segmentCount = m.localLiveMetricState.segmentCount + 1
    LocalLivePublishMetrics()
end sub

sub LocalLivePublishMetrics()
    if not m.localLiveActive or m.localLiveMetricState = invalid then return
    averageBitrate = 0
    if m.localLiveMetricState.bitrateSamples > 0
        averageBitrate = m.localLiveMetricState.bitrateSum / m.localLiveMetricState.bitrateSamples
    end if
    averageDownloadSpeed = 0
    if m.localLiveMetricState.downloadSpeedSamples > 0
        averageDownloadSpeed = m.localLiveMetricState.downloadSpeedSum / m.localLiveMetricState.downloadSpeedSamples
    end if
    m.top.localLivePlaybackMetrics = {
        channelKey: SafeStr(m.top.localLiveChannelKey),
        url: m.localLiveMetricsUrl,
        startSeconds: m.localLiveMetricState.startSeconds,
        width: m.localLiveMetricState.maxWidth,
        height: m.localLiveMetricState.maxHeight,
        averageBitrateBps: averageBitrate,
        averageDownloadBps: averageDownloadSpeed,
        segmentCount: m.localLiveMetricState.segmentCount,
        segmentErrors: m.localLiveMetricState.segmentErrors,
        underruns: m.localLiveMetricState.underruns,
        rebufferCount: m.localLiveMetricState.rebufferCount,
        measuredNetworkBitrateBps: m.localLiveMetricState.measuredNetworkBitrateBps
    }
end sub

sub OnLocalLiveTimeout(event as Object)
    timer = event.GetRoSGNode()
    if timer = invalid or m.localLiveTimer = invalid then return
    if not timer.isSameNode(m.localLiveTimer) then return
    if m.liveStallWatching <> true then return
    ' Un disparo que ya estaba en cola antes de un reinicio por progreso se ignora.
    if m.liveStallClock <> invalid and m.liveStallClock.TotalMilliseconds() < 9500 then return
    LiveStallDisarm()
    if m.osdMode <> "live" or m.video.state = "playing" then return
    if m.localLiveActive = true
        LocalLivePublishMetrics()
        errorCode = m.video.errorCode
        if errorCode = invalid then errorCode = 0
        alternativeNumber = m.localLiveIndex + 1
        alternativeTotal = m.localLiveUrls.Count()
        PraxiAppendTvLogEntry("ATASCO LOCAL: alternativa " + alternativeNumber.ToStr() + "/" + alternativeTotal.ToStr() + " sin progreso durante 10 s · intento=" + m.localLiveAttempt.ToStr() + " · estado=" + SafeStr(m.video.state) + " · último porcentaje=" + SafeStr(m.liveStallLastPct))
        print "[Praxi][TV Local] Sin progreso en alternativa " + alternativeNumber.ToStr() + "/" + alternativeTotal.ToStr() + "; probando la siguiente"
        if TryNextLocalLiveUrl() then return
        FinishLocalLiveFailure(errorCode)
        return
    end if
    PraxiAppendTvLogEntry("ATASCO: sin progreso durante 10 s después de play · estado=" + SafeStr(m.video.state) + " · último porcentaje=" + SafeStr(m.liveStallLastPct))
    m.top.stateGeneration = m.liveGen
    m.top.state = "stalled"
end sub

function LocalLiveInfoFields(info as Dynamic, keys as Object) as String
    if info = invalid or type(info) <> "roAssociativeArray" then return ""
    out = ""
    for each key in keys
        if info.DoesExist(key)
            value = SafeStr(info[key])
            if value <> "" and value <> "invalid"
                if out <> "" then out = out + ", "
                out = out + key + "=" + PraxiSafeLogErrorText(value)
            end if
        end if
    end for
    return out
end function

function LocalLiveSegmentStamp(key as String, fields as String) as String
    if fields = "" then return ""
    if m.localLiveSegmentSeen = invalid then m.localLiveSegmentSeen = {}
    previous = m.localLiveSegmentSeen[key]
    m.localLiveSegmentSeen[key] = fields
    if previous <> invalid
        if previous = fields then return fields + ", sinCambioDesdeErrorAnterior=si"
    end if
    return fields
end function

function LocalLiveDiagnosticSummary() as String
    summary = ""
    if m.video.HasField("errorInfo")
        fields = LocalLiveInfoFields(m.video.GetField("errorInfo"), ["category", "errcode", "source", "drmerrcode", "ignored", "clipId", "dbgmsg"])
        if fields <> "" then summary = "errorInfo{" + fields + "}"
    end if
    if m.video.HasField("completedStreamInfo")
        fields = LocalLiveSegmentStamp("completedStream", LocalLiveInfoFields(m.video.GetField("completedStreamInfo"), ["isFullResult", "isUnderrun", "streamBitrate", "measuredBItrate"]))
        if fields <> ""
            if summary <> "" then summary = summary + " · "
            summary = summary + "completedStream{" + fields + "}"
        end if
    end if
    if m.video.HasField("streamingSegment")
        fields = LocalLiveSegmentStamp("streamingSegment", LocalLiveInfoFields(m.video.GetField("streamingSegment"), ["segSequence", "segTypeStr", "segBitrateBps", "width", "height", "segStart", "latency", "hdrModeStr"]))
        if fields <> ""
            if summary <> "" then summary = summary + " · "
            summary = summary + "streamingSegment{" + fields + "}"
        end if
    end if
    if m.video.HasField("downloadedSegment")
        fields = LocalLiveSegmentStamp("downloadedSegment", LocalLiveInfoFields(m.video.GetField("downloadedSegment"), ["segSequence", "segType", "segDuration", "segSize", "downloadDuration", "status", "bitrateBPS", "width", "height"]))
        if fields <> ""
            if summary <> "" then summary = summary + " · "
            summary = summary + "downloadedSegment{" + fields + "}"
        end if
    end if
    if m.video.HasField("videoFormat")
        value = SafeStr(m.video.GetField("videoFormat"))
        if value <> "" and value <> "invalid"
            if summary <> "" then summary = summary + " · "
            summary = summary + "videoFormat=" + PraxiSafeLogErrorText(value)
        end if
    end if
    if m.video.HasField("audioFormat")
        value = SafeStr(m.video.GetField("audioFormat"))
        if value <> "" and value <> "invalid"
            if summary <> "" then summary = summary + " · "
            summary = summary + "audioFormat=" + PraxiSafeLogErrorText(value)
        end if
    end if
    if Len(summary) > 900 then summary = Left(summary, 900) + "..."
    return summary
end function

sub CaptureLivePlaybackError(reason as String, previousState as String)
    errorCode = m.video.errorCode
    if errorCode = invalid then errorCode = 0
    message = PraxiSafeLogErrorText(SafeStr(m.video.errorMsg))
    detail = ""
    if m.video.HasField("errorStr") then detail = PraxiSafeLogErrorText(SafeStr(m.video.GetField("errorStr")))
    if detail = "" and m.video.HasField("errorInfo") then detail = PraxiSafeLogErrorText(SafeStr(m.video.GetField("errorInfo")))
    diagnostics = LocalLiveDiagnosticSummary()
    if diagnostics <> ""
        if detail <> "" then detail = detail + " · "
        detail = detail + "diagnóstico=" + diagnostics
    end if
    if reason <> ""
        if detail <> "" then detail = reason + " · " + detail else detail = reason
    end if
    if m.localLiveActive
        fase = "antes de playing"
        if m.localLiveEverPlayed then fase = "posterior a playing"
        if detail <> "" then detail = detail + " · "
        detail = detail + "fase=" + fase + " · estado previo=" + SafeStr(previousState) + " · buffering=" + LocalLiveBufferingSummary(m.video.bufferingStatus)
        if m.localLiveUrls <> invalid
            localSource = "alternativa " + (m.localLiveIndex + 1).ToStr() + "/" + m.localLiveUrls.Count().ToStr() + " · fuente=" + LocalLiveSourceCodeAt(m.localLiveSourceCodes, m.localLiveIndex)
            detail = detail + " · " + localSource
        end if
        tiempoPlaying = ""
        if m.localLiveEverPlayed and m.localLivePlayingAt > 0
            tiempoPlaying = " · segundos desde playing=" + (CreateObject("roDateTime").AsSeconds() - m.localLivePlayingAt).ToStr()
        end if
        errorLogLine = "ERROR LOCAL: código=" + errorCode.ToStr() + " · fase=" + fase + " · estado previo=" + SafeStr(previousState) + " · mensaje=" + message + " · detalle=" + detail + tiempoPlaying
        print "[Praxi][TV Local] " + PraxiTvLogClean(errorLogLine)
        PraxiAppendTvLogEntry(errorLogLine)
    end if
    m.top.lastErrorCode = errorCode
    m.top.lastErrorMessage = message
    m.top.lastErrorDetail = detail
end sub
