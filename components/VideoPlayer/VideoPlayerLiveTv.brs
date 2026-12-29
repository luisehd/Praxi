sub InitializeVideoPlayerLiveTv()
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
    m.localLiveAspectInvalidStreak = 0
    m.localLiveAspectDecision = false
    m.localLiveAspectLastSequence = ""
    m.localLiveSegmentGeneration = -1
    m.localLiveSegmentAttempt = -1
    m.localLiveSegmentDiag = { streamingCount: 0, streamingWidth: 0, streamingHeight: 0, streamingSegType: -1, downloadedCount: 0, downloadedWidth: 0, downloadedHeight: 0, downloadedSegType: -1 }
    m.localLiveSegmentDiagLogged = false
    m.localLiveAspectProbeTask = invalid
    m.localLiveAspectProbeGeneration = -1
    m.localLiveAspectProbeIndex = -1
    m.localLiveAspectProbePending = false
    m.localLiveSegmentAspectTask = invalid
    m.localLiveSegmentAspectTaskContext = invalid
    m.localLiveSegmentAspectTaskResultHandled = false
    m.localLiveSegmentAspectQueue = []
    m.localLiveSegmentAspectSeen = {}
    m.localLiveSegmentAspectNoUrlSeen = {}
    m.localLiveSegmentAspectProbeCount = 0
    m.localLiveAttemptContext = invalid
    m.localLiveAspectProbeContext = invalid
    m.localLiveAspectTimerContext = invalid
    m.localLiveAspectStateByIndex = {}
    m.localLiveOptionChangeLogged = {}
    m.localLiveAspectNoticeShown = false
    m.localLiveAspectTimerExpiredPending = false
    m.localLiveAspectLastSarWidth = 1
    m.localLiveAspectLastSarHeight = 1
    m.localLiveAspectCoverActive = false
    m.localLiveAspectTimer = CreateObject("roSGNode", "Timer")
    m.localLiveAspectTimerStarted = false
    m.localLiveAspectTimerGeneration = -1
    m.localLiveAspectTimerAttempt = -1
    m.localLiveAspectTimedOut = false
    m.localLiveAspectUnknownRevealed = false
    m.localLiveAspectUnknownLogged = false
    m.localLiveAspectLastKind = "unknown"
    m.localLiveAspectLastWidth = 0
    m.localLiveAspectLastHeight = 0
    m.localLiveAspectLastRatio = 0.0
    if m.localLiveAspectTimer <> invalid
        m.localLiveAspectTimer.duration = 6
        m.localLiveAspectTimer.repeat = false
        m.localLiveAspectTimer.ObserveField("fire", "OnLocalLiveAspectTimeout")
    end if
    m.localLiveLastBufferSignature = ""
    m.localLiveMetricState = {}
    m.localLiveMetricsUrl = ""
    m.localLiveUnderrunActive = false
    m.livePreviewWatching = false
    m.livePreviewFrozen = false
    m.livePreviewLastPosition = -1
    m.livePreviewLastStreamingSignature = ""
    m.livePreviewLastDownloadedSignature = ""
    m.livePreviewLastProgressSource = "--"
    m.livePreviewFreezeClock = invalid
    m.localLiveStartGeneration = -1
    m.localLiveStartTimer = CreateObject("roSGNode", "Timer")
    if m.localLiveStartTimer <> invalid
        m.localLiveStartTimer.duration = 0.25
        m.localLiveStartTimer.repeat = false
        m.localLiveStartTimer.ObserveField("fire", "OnLocalLiveStartTimer")
    end if
    m.livePrebufferPending = false
    m.livePrebufferGeneration = -1
    m.video.ObserveField("bufferingStatus", "OnLiveBufferingStatusChanged")
    m.video.ObserveField("streamInfo", "OnLocalLiveStreamInfoChanged")
    m.video.ObserveField("streamingSegment", "OnLocalLiveStreamingSegmentChanged")
    m.video.ObserveField("downloadedSegment", "OnLocalLiveDownloadedSegment")
    m.video.ObserveField("state", "OnLocalLiveVideoStateChanged")
    m.top.ObserveField("displayMode", "OnLocalLiveDisplayModeChanged")
    m.top.ObserveField("channelCode", "OnChannelCodeSet")
    m.top.ObserveField("localLiveSelectAlternative", "OnLocalLiveSelectAlternative")
    m.top.ObserveField("previewCategory", "OnPreviewCategory")
    m.top.ObserveField("previewInfo", "OnPreviewInfo")
    m.top.ObserveField("previewTime", "OnPreviewTime")
    m.top.ObserveField("previewProgress", "OnPreviewProgress")
    m.top.ObserveField("previewSource", "OnPreviewSource")
    m.top.ObserveField("previewCount", "OnPreviewCount")
end sub

function CanShowTvControlLegend() as Boolean
    if m.liveTvView = invalid then return false
    if m.osdMode <> "live" or m.top.displayMode <> "fullscreen" then return false
    if m.video.state <> "playing" or m.acceptLiveVideoEvents <> true then return false
    return true
end function

sub CancelTvControlLegend()
    if m.liveTvView <> invalid then m.liveTvView.legendAllowed = false
end sub

sub StartTvControlLegend()
    if not CanShowTvControlLegend() or m.liveTvView = invalid then return
    m.liveTvView.legendAllowed = true
    m.liveTvView.legendRequest = m.liveTvView.legendRequest + 1
end sub

sub OnPreviewCategory(event as Object)
    LiveTvViewSet("previewCategory", SafeStr(event.GetData()))
end sub
sub OnPreviewInfo(event as Object)
    LiveTvViewSet("previewInfo", SafeStr(event.GetData()))
end sub
sub OnPreviewTime(event as Object)
    LiveTvViewSet("previewTime", SafeStr(event.GetData()))
end sub
sub OnPreviewProgress(event as Object)
    LiveTvViewSet("previewProgress", event.GetData())
end sub
sub OnPreviewSource(event as Object)
    LiveTvViewSet("previewSource", SafeStr(event.GetData()))
end sub
sub OnPreviewCount(event as Object)
    LiveTvViewSet("previewCount", SafeStr(event.GetData()))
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
    if m.localLiveActive and m.localLiveIndex >= 0 then LocalLiveSegmentDiagLog(m.localLiveIndex)
    CancelLocalLiveSegmentAspectTask("canal")
    m.localLiveSegmentAspectQueue = []
    m.localLiveSegmentAspectSeen = {}
    m.localLiveSegmentAspectNoUrlSeen = {}
    m.localLiveSegmentAspectProbeCount = 0
    m.localLiveAttemptContext = invalid
    m.localLiveAspectProbeContext = invalid
    m.localLiveAspectTimerContext = invalid
    m.localLiveAspectStateByIndex = {}
    m.localLiveOptionChangeLogged = {}
    m.localLiveAspectNoticeShown = false
    LiveTvViewSet("aspectNotice", "")
    m.localLiveAttempt = 0
    m.localLiveSegmentGeneration = -1
    m.localLiveSegmentAttempt = -1
    CancelLocalLiveAspectProbe()
    StopLocalLiveAspectTimer()
    RestoreLocalLiveVideoGeometry()
    m.video.opacity = 1.0
    m.localLiveAspectCoverActive = false
    CancelTvControlLegend()
    LivePreviewProgressStop()
    m.top.localLiveAlternativeIndex = -1
    m.top.localLiveAlternativeCount = 0
    m.top.localLiveSelectAlternative = -1
    m.livePrebufferPending = false
    if m.localLiveStartTimer <> invalid then m.localLiveStartTimer.control = "stop"
    m.localLiveStartGeneration = -1
    StopVodStartupWatchdog()
    VodControllerRequest("cancel")
    LiveTvControllerLifecycle("begin", m.top.requestGeneration)
    m.liveGen = m.top.requestGeneration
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
    VodViewSet("osdVisible", false)
    m.spinner.visible = true
    VodViewSet("title", SafeStr(m.top.channelName))
    VodViewSet("category", SafeStr(m.top.channelCategory))
    VodViewSet("channelNumber", "Canal " + SafeStr(m.top.channelNumber))
    VodViewSet("logoUri", SafeStr(m.top.channelLogo))
    VodViewSet("liveBadgeVisible", true)
    VodViewSet("directoBadgeVisible", true)
    VodViewSet("progressVisible", true)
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
        m.localLiveIndex = -1
        m.localLiveAspectCoverActive = true
        m.video.opacity = 0.0
        m.top.localLiveAlternativeCount = m.localLiveUrls.Count()
        m.top.vodHeaders = invalid
        m.top.localLiveExhausted = false
        m.localLiveStartGeneration = m.liveGen
        if m.localLiveStartTimer <> invalid
            m.localLiveStartTimer.control = "stop"
            m.localLiveStartTimer.duration = 0.25
            m.localLiveStartTimer.control = "start"
        else
            StartLocalLiveAspectProbe(0)
        end if
        return
    end if
    if Left(channelCode, 13) = "DIRECT_MULTI:"
        rawList = Mid(channelCode, 14)
        candUrls = rawList.Split("|")
        for each cu in candUrls
            if Left(LCase(cu), 7) = "http://" or Left(LCase(cu), 8) = "https://"
                directUrl = SafeStr(cu)
                m.video.opacity = 1.0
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
        m.video.opacity = 1.0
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
    if isLive
        LiveTvControllerWatchdog("start", "prebuffer", limite, m.livePrebufferGeneration, "precarga")
    else
        StartVodPrebufferWatchdog(limite)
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
        LiveTvControllerWatchdog("stop", "prebuffer", 0, m.livePrebufferGeneration, "")
        m.video.control = "play"
        return
    end if
    StartPrebuffer(isLive)
end sub

function PrebufferGeneration()
    if m.livePrebufferIsLive <> true
        return m.vodLifecycleSequence
    end if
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
    data = event.GetData()
    if data = invalid or SafeStr(data.kind) <> "prebuffer" then return
    if data.generation <> m.livePrebufferGeneration then return
    if m.liveTvController <> invalid and data.sequence <> m.liveTvController.prebufferSequence then return
    if not m.livePrebufferPending then return
    if m.livePrebufferGeneration <> PrebufferGeneration() then return
    print "[Praxi] Precarga excedió " + SafeStr(m.livePrebufferLimit) + " s; inicio de respaldo para evitar espera indefinida"
    StartLivePlayback()
end sub

sub StartLivePlayback()
    if not m.livePrebufferPending then return
    if m.livePrebufferGeneration <> PrebufferGeneration() then return
    m.livePrebufferPending = false
    if m.osdMode = "live"
        LiveTvControllerWatchdog("stop", "prebuffer", 0, m.livePrebufferGeneration, "")
    else
        StopVodPrebufferWatchdog()
    end if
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
    PraxiAppendTvLogEntry("INICIO: sesión anterior liberada; sondeando aspecto de la primera alternativa")
    StartLocalLiveAspectProbe(0, "inicial", "seleccion_inicial")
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

function LocalLiveSafeChannelCode(code as String) as String
    value = code.Trim()
    lowerValue = LCase(value)
    if Left(lowerValue, 7) = "http://" or Left(lowerValue, 8) = "https://" then return "directo"
    if Left(value, 7) = "DIRECT:" then return "directo"
    if Left(value, 13) = "DIRECT_MULTI:" then return "directo_multi"
    return PraxiSafeLogErrorText(value)
end function

function LocalLiveCaptureAttemptContext(index as Integer, selectionType as String, reason as String, attemptNumber as Integer) as Object
    channelName = SafeStr(m.top.channelName)
    channelCode = LocalLiveSafeChannelCode(SafeStr(m.top.channelCode))
    sourceCode = LocalLiveSourceCodeAt(m.localLiveSourceCodes, index)
    alternativeUrl = ""
    if m.localLiveUrls <> invalid and index >= 0 and index < m.localLiveUrls.Count()
        alternativeUrl = SafeStr(m.localLiveUrls[index])
    end if
    return {
        channelName: channelName,
        channelCode: channelCode,
        sourceCode: sourceCode,
        optionIndex: index,
        optionNumber: index + 1,
        optionCount: m.localLiveUrls.Count(),
        generation: m.liveGen,
        attempt: attemptNumber,
        selectionType: selectionType,
        reason: reason,
        alternativeUrl: alternativeUrl,
        declaredCodec: LocalLiveDeclaredCodec()
    }
end function

function LocalLiveDeclaredCodec() as String
    value = ""
    if m.top <> invalid and m.top.HasField("detectedVideoCodec") then value = SafeStr(m.top.detectedVideoCodec)
    if value = "" and m.video <> invalid and m.video.HasField("videoFormat") then value = SafeStr(m.video.GetField("videoFormat"))
    if value = "" or value = "invalid" then value = "no_declarado"
    return PraxiSafeLogErrorText(value)
end function

function LocalLiveAttemptContextText(ctx as Dynamic) as String
    if ctx = invalid then return "contexto=invalid"
    return "canal=" + PraxiSafeLogErrorText(ctx.channelName) + " | código=" + ctx.channelCode + " | fuente=" + ctx.sourceCode + " | opción=" + ctx.optionNumber.ToStr() + "/" + ctx.optionCount.ToStr() + " | generación=" + ctx.generation.ToStr() + " | intento=" + ctx.attempt.ToStr() + " | tipo=" + ctx.selectionType + " | motivo=" + ctx.reason
end function

function LocalLiveAttemptContextCurrent(ctx as Dynamic) as Boolean
    if ctx = invalid or m.localLiveActive <> true then return false
    if ctx.generation <> m.liveGen then return false
    if ctx.channelCode <> LocalLiveSafeChannelCode(SafeStr(m.top.channelCode)) then return false
    if ctx.optionIndex <> m.localLiveIndex then return false
    if ctx.attempt <> m.localLiveAttempt then return false
    return true
end function

function LocalLiveAttemptContextKey(ctx as Dynamic) as String
    if ctx = invalid then return ""
    return ctx.generation.ToStr() + "|" + ctx.attempt.ToStr()
end function

sub LocalLiveLogOptionChange(ctx as Dynamic, reason as String)
    if ctx = invalid then return
    key = LocalLiveAttemptContextKey(ctx)
    if key = "" then return
    if m.localLiveOptionChangeLogged = invalid then m.localLiveOptionChangeLogged = {}
    if m.localLiveOptionChangeLogged.DoesExist(key) then return
    m.localLiveOptionChangeLogged[key] = true
    line = "CAMBIO OPCION | tipo=" + ctx.selectionType + " | motivo=" + reason + " | " + LocalLiveAttemptContextText(ctx)
    PraxiAppendTvLogEntry(line)
    print "[Praxi][TV Local] " + line
end sub

function LocalLiveAllOptionsNarrow() as Boolean
    if m.localLiveUrls = invalid or m.localLiveUrls.Count() = 0 or m.localLiveAspectStateByIndex = invalid then return false
    for index = 0 to m.localLiveUrls.Count() - 1
        key = index.ToStr()
        if not m.localLiveAspectStateByIndex.DoesExist(key) then return false
        if SafeStr(m.localLiveAspectStateByIndex[key]) <> "narrow" then return false
    end for
    return true
end function

sub LocalLiveShowNarrowNotice(ctx as Dynamic)
    if m.localLiveAspectNoticeShown then return
    m.localLiveAspectNoticeShown = true
    LiveTvViewSet("aspectNotice", "Imagen estrecha detectada. No hay otra opción panorámica.")
    PraxiAppendTvLogEntry("AVISO ASPECTO TV | motivo=fin_opciones_sin_panorama | " + LocalLiveAttemptContextText(ctx))
end sub

function LocalLiveSegmentTypeText(info as Dynamic) as String
    if info = invalid or type(info) <> "roAssociativeArray" then return ""
    if info.DoesExist("segType")
        numericType = Val(SafeStr(info.segType))
        if numericType = 0 then return "video"
        if numericType = 2 then return "mux"
        return "tipo_" + numericType.ToStr()
    end if
    if info.DoesExist("SegType")
        numericType = Val(SafeStr(info.SegType))
        if numericType = 0 then return "video"
        if numericType = 2 then return "mux"
        return "tipo_" + numericType.ToStr()
    end if
    if info.DoesExist("segTypeStr") then return LCase(SafeStr(info.segTypeStr))
    if info.DoesExist("SegTypeStr") then return LCase(SafeStr(info.SegTypeStr))
    return ""
end function

function LocalLiveSegmentIdentity(info as Dynamic, segmentUrl as String, segmentType as String) as Object
    sequence = ""
    startValue = ""
    duration = ""
    if info <> invalid and type(info) = "roAssociativeArray"
        if info.DoesExist("segSequence") then sequence = SafeStr(info.segSequence)
        if info.DoesExist("SegSequence") then sequence = SafeStr(info.SegSequence)
        if info.DoesExist("segStart") then startValue = SafeStr(info.segStart)
        if info.DoesExist("SegStart") then startValue = SafeStr(info.SegStart)
        if info.DoesExist("segDuration") then duration = SafeStr(info.segDuration)
        if info.DoesExist("SegDuration") then duration = SafeStr(info.SegDuration)
    end if
    label = "secuencia=" + sequence + ",inicio=" + startValue + ",duración=" + duration + ",tipo=" + segmentType
    if sequence = "" and startValue = "" and segmentUrl = "" then return { key: "", label: label }
    key = sequence + "|" + startValue + "|" + duration + "|" + segmentType + "|" + segmentUrl
    return { key: key, label: label }
end function

sub LocalLiveProbeNoStart(segmentContext as Dynamic, reason as String)
    if segmentContext = invalid then return
    attemptContext = segmentContext.attemptContext
    line = "SONDEO SPS NO INICIADO | " + LocalLiveAttemptContextText(attemptContext) + " | origen=" + segmentContext.origin + " | segType=" + segmentContext.segmentType + " | segmento=" + segmentContext.segmentLabel + " | motivo=" + reason
    PraxiAppendTvLogEntry(line)
end sub


sub CancelLocalLiveSegmentAspectTask(reason as String)
    m.localLiveSegmentAspectPending = invalid
    m.localLiveSegmentAspectLast = invalid
    if m.localLiveSegmentAspectTask <> invalid
        if m.localLiveSegmentAspectTask.cancelRequested <> true
            ctx = m.localLiveSegmentAspectTaskContext
            if ctx <> invalid then ctx.cancelRequested = true
            m.localLiveSegmentAspectTask.cancelRequested = true
            if ctx <> invalid
                line = "SONDEO SEGMENTO SPS: cancelación solicitada | canal=" + PraxiSafeLogErrorText(ctx.channelName) + " | generación=" + ctx.generation.ToStr() + " | alternativa=" + (ctx.alternativeIndex + 1).ToStr() + " | intento=" + ctx.attempt.ToStr() + " | motivo=" + reason
                PraxiAppendTvLogEntry(line)
            end if
        end if
    end if
end sub

function LocalLiveSegmentAspectUrlValue(info as Dynamic) as String
    if info = invalid or type(info) <> "roAssociativeArray" then return ""
    if info.DoesExist("segUrl") then return SafeStr(info.segUrl).Trim()
    if info.DoesExist("SegUrl") then return SafeStr(info.SegUrl).Trim()
    if info.DoesExist("segurl") then return SafeStr(info.segurl).Trim()
    return ""
end function

function LocalLiveResolveSegmentUrl(segmentUrl as String, playlistUrl as String) as String
    segment = segmentUrl.Trim()
    playlist = playlistUrl.Trim()
    if segment = "" or playlist = "" then return ""
    lowerSegment = LCase(segment)
    if Left(lowerSegment, 7) = "http://" or Left(lowerSegment, 8) = "https://" then return segment
    schemeEnd = Instr(1, playlist, "://")
    if schemeEnd <= 0 then return ""
    scheme = Left(playlist, schemeEnd - 1)
    if Left(segment, 2) = "//" then return scheme + ":" + segment
    authorityStart = schemeEnd + 3
    pathStart = Instr(authorityStart, playlist, "/")
    queryStart = Instr(authorityStart, playlist, "?")
    if pathStart = 0 or (queryStart > 0 and queryStart < pathStart)
        root = playlist
        if queryStart > 0 then root = Left(playlist, queryStart - 1)
        if Left(segment, 1) = "/" then return root + segment
        return root + "/" + segment
    end if
    root = Left(playlist, pathStart - 1)
    if Left(segment, 1) = "/" then return root + segment
    pathEnd = Len(playlist) + 1
    queryAt = Instr(1, playlist, "?")
    fragmentAt = Instr(1, playlist, "#")
    if queryAt > 0 and queryAt < pathEnd then pathEnd = queryAt
    if fragmentAt > 0 and fragmentAt < pathEnd then pathEnd = fragmentAt
    cleanPlaylist = Left(playlist, pathEnd - 1)
    lastSlash = 0
    for i = 1 to Len(cleanPlaylist)
        if Mid(cleanPlaylist, i, 1) = "/" then lastSlash = i
    end for
    if lastSlash <= 0 then return root + "/" + segment
    return Left(cleanPlaylist, lastSlash) + segment
end function

function LocalLiveSegmentAspectUrlInfo(url as String) as Object
    host = "--"
    extension = "--"
    schemeEnd = Instr(1, url, "://")
    if schemeEnd > 0
        hostStart = schemeEnd + 3
        hostEnd = Len(url) + 1
        for i = hostStart to Len(url)
            ch = Mid(url, i, 1)
            if ch = "/" or ch = "?" or ch = "#"
                hostEnd = i
                exit for
            end if
        end for
        if hostEnd > hostStart then host = Mid(url, hostStart, hostEnd - hostStart)
        atSign = Instr(1, host, "@")
        if atSign > 0 then host = Mid(host, atSign + 1)
    end if
    pathEnd = Len(url) + 1
    queryAt = Instr(1, url, "?")
    fragmentAt = Instr(1, url, "#")
    if queryAt > 0 and queryAt < pathEnd then pathEnd = queryAt
    if fragmentAt > 0 and fragmentAt < pathEnd then pathEnd = fragmentAt
    cleanUrl = Left(url, pathEnd - 1)
    slashAt = 0
    dotAt = 0
    for i = 1 to Len(cleanUrl)
        ch = Mid(cleanUrl, i, 1)
        if ch = "/" then slashAt = i
        if ch = "." then dotAt = i
    end for
    if dotAt > slashAt and dotAt < Len(cleanUrl)
        extension = LCase(Mid(cleanUrl, dotAt + 1))
    end if
    return { host: host, extension: extension }
end function

function LocalLiveSegmentAspectRequestHeaders(index as Integer) as Object
    sourceHeaders = {}
    if m.localLiveHeaders <> invalid and index >= 0 and index < m.localLiveHeaders.Count()
        if type(m.localLiveHeaders[index]) = "roAssociativeArray" then sourceHeaders = m.localLiveHeaders[index]
    end if
    requestHeaders = {}
    userAgent = ""
    originalCount = sourceHeaders.Count()
    for each headerName in sourceHeaders
        key = SafeStr(headerName).Trim()
        value = SafeStr(sourceHeaders[headerName])
        lowerKey = LCase(key)
        if lowerKey = "user-agent"
            userAgent = value
        else if lowerKey <> "range" and key <> "" and value <> ""
            requestHeaders[key] = value
        end if
    end for
    if originalCount = 0 then userAgent = LocalLiveBrowserUserAgent()
    return { headers: requestHeaders, userAgent: userAgent }
end function

function LocalLiveSegmentAspectContextCurrent(ctx as Dynamic) as Boolean
    if ctx = invalid or not m.localLiveActive then return false
    if ctx.generation <> m.liveGen then return false
    if ctx.channelCode <> SafeStr(m.top.channelCode) then return false
    if ctx.alternativeIndex <> m.localLiveIndex then return false
    if ctx.attempt <> m.localLiveAttempt then return false
    if ctx.cancelRequested = true then return false
    return true
end function

sub LocalLiveQueueSegmentAspectProbe(ctx as Object)
    if not LocalLiveSegmentAspectContextCurrent(ctx) then return
    if m.localLiveAspectDecision then return
    if ctx.alternativeIndex < 0 or ctx.alternativeIndex >= m.localLiveUrls.Count() then return
    cacheKey = SafeStr(m.localLiveUrls[ctx.alternativeIndex])
    if m.localLiveSegmentAspectCache <> invalid and m.localLiveSegmentAspectCache.DoesExist(cacheKey)
        cached = m.localLiveSegmentAspectCache[cacheKey]
        PraxiAppendTvLogEntry("SONDEO SEGMENTO SPS: caché de sesión | canal=" + PraxiSafeLogErrorText(ctx.channelName) + " | fuente=" + ctx.sourceCode + " | alternativa=" + (ctx.alternativeIndex + 1).ToStr() + " | clasificación=" + cached.classification + " | ancho=" + cached.width.ToStr() + " | alto=" + cached.height.ToStr() + " | SAR=" + cached.sarWidth.ToStr() + ":" + cached.sarHeight.ToStr() + " | DAR=" + cached.dar.ToStr())
        LocalLiveAspectCheck(cached.width, cached.height, invalid, "segmento_sps", cached.dar, cached.sarWidth, cached.sarHeight)
        return
    end if
    if m.localLiveSegmentAspectTask <> invalid
        activeContext = m.localLiveSegmentAspectTaskContext
        if activeContext <> invalid
            if activeContext.generation = ctx.generation and activeContext.alternativeIndex = ctx.alternativeIndex and activeContext.attempt = ctx.attempt
                return
            end if
        end if
        m.localLiveSegmentAspectPending = ctx
        if m.localLiveSegmentAspectTask.cancelRequested <> true
            activeContext.cancelRequested = true
            m.localLiveSegmentAspectTask.cancelRequested = true
            PraxiAppendTvLogEntry("SONDEO SEGMENTO SPS: cancelación solicitada | motivo=nuevo_contexto | generación=" + ctx.generation.ToStr() + " | alternativa=" + (ctx.alternativeIndex + 1).ToStr() + " | intento=" + ctx.attempt.ToStr())
        end if
        return
    end if
    if m.localLiveSegmentAspectTriedAttempt = ctx.attempt then return
    LocalLiveStartSegmentAspectProbe(ctx)
end sub

sub LocalLiveStartSegmentAspectProbe(ctx as Object)
    if not LocalLiveSegmentAspectContextCurrent(ctx) or m.localLiveAspectDecision then return
    if m.localLiveSegmentAspectTriedAttempt = ctx.attempt then return
    m.localLiveSegmentAspectTriedAttempt = ctx.attempt
    playlistUrl = SafeStr(m.localLiveUrls[ctx.alternativeIndex])
    resolvedUrl = LocalLiveResolveSegmentUrl(ctx.segmentUrl, playlistUrl)
    urlInfo = { host: "--", extension: "--" }
    if resolvedUrl <> "" then urlInfo = LocalLiveSegmentAspectUrlInfo(resolvedUrl)
    ctx.host = urlInfo.host
    ctx.extension = urlInfo.extension
    line = "SONDEO SEGMENTO SPS INICIO: canal=" + PraxiSafeLogErrorText(ctx.channelName) + " | fuente=" + ctx.sourceCode + " | alternativa=" + (ctx.alternativeIndex + 1).ToStr() + " | generación=" + ctx.generation.ToStr() + " | intento=" + ctx.attempt.ToStr() + " | segType=" + ctx.segType.ToStr() + " | host=" + ctx.host + " | extensión=" + ctx.extension + " | timeout=8000ms | Range=0-262143"
    PraxiAppendTvLogEntry(line)
    if resolvedUrl = ""
        PraxiAppendTvLogEntry("SONDEO SEGMENTO SPS FIN: canal=" + PraxiSafeLogErrorText(ctx.channelName) + " | fuente=" + ctx.sourceCode + " | alternativa=" + (ctx.alternativeIndex + 1).ToStr() + " | generación=" + ctx.generation.ToStr() + " | intento=" + ctx.attempt.ToStr() + " | segType=" + ctx.segType.ToStr() + " | contenedor=desconocido | codec=desconocido | ancho=0 | alto=0 | SAR=1:1 | DAR=0 | clasificación=desconocida | ms=0 | bytes=0 | HTTP=0 | HTTP1=0 | HTTP2=0 | reintento=false | motivo=url_segmento_no_resoluble")
        if m.localLiveAspectTimerExpiredPending
            m.localLiveAspectTimedOut = true
            m.localLiveAspectTimerExpiredPending = false
            LocalLiveAspectRevealUnknown("url_segmento_no_resoluble")
        end if
        return
    end if
    request = LocalLiveSegmentAspectRequestHeaders(ctx.alternativeIndex)
    task = CreateObject("roSGNode", "LiveSegmentAspectTask")
    if task = invalid
        PraxiAppendTvLogEntry("SONDEO SEGMENTO SPS FIN: canal=" + PraxiSafeLogErrorText(ctx.channelName) + " | fuente=" + ctx.sourceCode + " | alternativa=" + (ctx.alternativeIndex + 1).ToStr() + " | generación=" + ctx.generation.ToStr() + " | intento=" + ctx.attempt.ToStr() + " | segType=" + ctx.segType.ToStr() + " | contenedor=desconocido | codec=desconocido | ancho=0 | alto=0 | SAR=1:1 | DAR=0 | clasificación=desconocida | ms=0 | bytes=0 | HTTP=0 | HTTP1=0 | HTTP2=0 | reintento=false | motivo=task_no_disponible")
        if m.localLiveAspectTimerExpiredPending
            m.localLiveAspectTimedOut = true
            m.localLiveAspectTimerExpiredPending = false
            LocalLiveAspectRevealUnknown("task_no_disponible")
        end if
        return
    end if
    m.localLiveSegmentAspectTask = task
    m.localLiveSegmentAspectTaskContext = ctx
    m.localLiveSegmentAspectTaskResultHandled = false
    task.ObserveField("result", "OnLocalLiveSegmentAspectResult")
    task.ObserveField("state", "OnLocalLiveSegmentAspectTaskState")
    task.segmentUrl = resolvedUrl
    task.headers = request.headers
    task.userAgent = request.userAgent
    task.generation = ctx.generation
    task.alternativeIndex = ctx.alternativeIndex
    task.attempt = ctx.attempt
    task.cancelRequested = false
    task.control = "run"
end sub

sub OnLocalLiveSegmentAspectResult(event as Object)
    task = event.GetRoSGNode()
    if task = invalid or m.localLiveSegmentAspectTask = invalid then return
    if not task.isSameNode(m.localLiveSegmentAspectTask) then return
    LocalLiveHandleSegmentAspectResult(task, event.GetData())
end sub

sub OnLocalLiveSegmentAspectTaskState(event as Object)
    task = event.GetRoSGNode()
    if task = invalid or m.localLiveSegmentAspectTask = invalid then return
    if not task.isSameNode(m.localLiveSegmentAspectTask) then return
    if SafeStr(event.GetData()) <> "stop" then return
    if m.localLiveSegmentAspectTaskResultHandled then return
    result = task.result
    if result = invalid
        result = { ok: false, cancelled: false, retried: false, container: "desconocido", codec: "desconocido", width: 0, height: 0, sarWidth: 1, sarHeight: 1, dar: 0.0, httpCode: 0, httpFirstCode: 0, httpRetryCode: 0, bytesRead: 0, reason: "task_sin_resultado", generation: task.generation, alternativeIndex: task.alternativeIndex, attempt: task.attempt, elapsedMs: 0 }
    end if
    LocalLiveHandleSegmentAspectResult(task, result)
end sub

sub LocalLiveHandleSegmentAspectResult(task as Object, result as Dynamic)
    if m.localLiveSegmentAspectTask = invalid or not task.isSameNode(m.localLiveSegmentAspectTask) then return
    ctx = m.localLiveSegmentAspectTaskContext
    m.localLiveSegmentAspectTaskResultHandled = true
    if result = invalid
        result = { ok: false, cancelled: false, retried: false, container: "desconocido", codec: "desconocido", width: 0, height: 0, sarWidth: 1, sarHeight: 1, dar: 0.0, httpCode: 0, httpFirstCode: 0, httpRetryCode: 0, bytesRead: 0, reason: "resultado_invalido", generation: task.generation, alternativeIndex: task.alternativeIndex, attempt: task.attempt, elapsedMs: 0 }
    end if
    current = LocalLiveSegmentAspectContextCurrent(ctx)
    if task.cancelRequested = true then current = false
    if result.generation <> m.liveGen or result.alternativeIndex <> m.localLiveIndex or result.attempt <> m.localLiveAttempt then current = false
    classification = "desconocida"
    if result.cancelled = true
        classification = "cancelada"
    else if result.ok = true and result.dar > 0
        if result.dar < 1.7777
            classification = "estrecha"
        else if result.dar <= 2.40
            classification = "ancha"
        end if
    end if
    line = "SONDEO SEGMENTO SPS FIN: canal=" + PraxiSafeLogErrorText(ctx.channelName) + " | fuente=" + ctx.sourceCode + " | alternativa=" + (ctx.alternativeIndex + 1).ToStr() + " | generación=" + ctx.generation.ToStr() + " | intento=" + ctx.attempt.ToStr() + " | segType=" + ctx.segType.ToStr() + " | host=" + ctx.host + " | extensión=" + ctx.extension + " | contenedor=" + SafeStr(result.container) + " | codec=" + SafeStr(result.codec) + " | ancho=" + SafeStr(result.width) + " | alto=" + SafeStr(result.height) + " | SAR=" + SafeStr(result.sarWidth) + ":" + SafeStr(result.sarHeight) + " | DAR=" + SafeStr(result.dar) + " | clasificación=" + classification + " | ms=" + SafeStr(result.elapsedMs) + " | bytes=" + SafeStr(result.bytesRead) + " | HTTP=" + SafeStr(result.httpCode) + " | HTTP1=" + SafeStr(result.httpFirstCode) + " | HTTP2=" + SafeStr(result.httpRetryCode) + " | reintento=" + SafeStr(result.retried) + " | motivo=" + SafeStr(result.reason)
    PraxiAppendTvLogEntry(line)
    m.localLiveSegmentAspectTask = invalid
    m.localLiveSegmentAspectTaskContext = invalid
    m.localLiveSegmentAspectTaskResultHandled = false
    if not current
        PraxiAppendTvLogEntry("SONDEO SEGMENTO SPS DESCARTADO: motivo=generación_canal_alternativa_o_intento_cambiados | generaciónResultado=" + SafeStr(result.generation) + " | generaciónActual=" + m.liveGen.ToStr() + " | alternativaResultado=" + SafeStr(result.alternativeIndex) + " | alternativaActual=" + m.localLiveIndex.ToStr() + " | intentoResultado=" + SafeStr(result.attempt) + " | intentoActual=" + m.localLiveAttempt.ToStr())
    else if result.cancelled = true
        if m.localLiveAspectTimerExpiredPending
            m.localLiveAspectTimedOut = true
            m.localLiveAspectTimerExpiredPending = false
            LocalLiveAspectRevealUnknown("sondeo_segmento_cancelado")
        end if
    else if result.ok = true and result.width > 0 and result.height > 0 and result.dar > 0
        if classification = "estrecha" or classification = "ancha"
            cacheKey = SafeStr(m.localLiveUrls[ctx.alternativeIndex])
            m.localLiveSegmentAspectCache[cacheKey] = { classification: classification, width: result.width, height: result.height, sarWidth: result.sarWidth, sarHeight: result.sarHeight, dar: result.dar }
        end if
        LocalLiveAspectCheck(result.width, result.height, invalid, "segmento_sps", result.dar, result.sarWidth, result.sarHeight)
    else
        m.localLiveAspectLastKind = "unknown"
        if m.localLiveAspectTimerExpiredPending
            m.localLiveAspectTimedOut = true
            m.localLiveAspectTimerExpiredPending = false
            LocalLiveAspectRevealUnknown("sondeo_segmento_sin_clasificar_" + SafeStr(result.reason))
        end if
    end if
    pending = m.localLiveSegmentAspectPending
    m.localLiveSegmentAspectPending = invalid
    if pending <> invalid
        if LocalLiveSegmentAspectContextCurrent(pending) and not m.localLiveAspectDecision
            LocalLiveQueueSegmentAspectProbe(pending)
        end if
    end if
end sub

sub LocalLiveAspectRevealUnknown(reason as String)
    if not m.localLiveAspectUnknownLogged
        LocalLiveAspectLog("desconocida", m.localLiveAspectLastWidth, m.localLiveAspectLastHeight, 0.0, reason, -1, "temporizador")
        m.localLiveAspectUnknownLogged = true
    end if
    m.localLiveAspectUnknownRevealed = true
    LocalLiveAspectReveal()
end sub


sub CancelLocalLiveAspectProbe()
    if m.localLiveAspectProbeTask <> invalid then m.localLiveAspectProbeTask.control = "STOP"
    m.localLiveAspectProbeTask = invalid
    m.localLiveAspectProbeGeneration = -1
    m.localLiveAspectProbeIndex = -1
    m.localLiveAspectProbePending = false
end sub

sub StopLocalLiveAspectTimer()
    if m.localLiveAspectTimer <> invalid then m.localLiveAspectTimer.control = "stop"
    m.localLiveAspectTimerStarted = false
    m.localLiveAspectTimerExpiredPending = false
    m.localLiveAspectTimerGeneration = -1
    m.localLiveAspectTimerAttempt = -1
end sub

function LocalLiveIsPreflightNarrow(index as Integer) as Boolean
    for each narrowIndex in m.localLiveNarrowIndexes
        if narrowIndex = index then return true
    end for
    return false
end function

sub StartLocalLiveAspectProbe(index as Integer)
    if not m.localLiveActive or m.localLiveUrls = invalid then return
    CancelLocalLiveSegmentAspectTask("alternativa")
    if m.localLiveIndex >= 0 and m.localLiveIndex <> index then LocalLiveSegmentDiagLog(m.localLiveIndex)
    LocalLiveSegmentDiagReset()
    m.localLiveSegmentGeneration = -1
    m.localLiveSegmentAttempt = -1
    if index >= m.localLiveUrls.Count()
        if not StartLocalLiveAspectFallback(-1) then FinishLocalLiveFailure(0)
        return
    end if
    CancelLocalLiveAspectProbe()
    StopLocalLiveAspectTimer()
    RestoreLocalLiveVideoGeometry()
    m.localLiveAspectCoverActive = true
    m.video.opacity = 0.0
    m.video.visible = false
    m.video.control = "stop"
    m.video.content = invalid
    m.spinner.visible = true
    m.localLiveAspectProbeIndex = index
    m.localLiveAspectProbeGeneration = m.liveGen
    task = CreateObject("roSGNode", "LiveChannelProbeTask")
    if task = invalid
        PraxiAppendTvLogEntry("ASPECTO TV: sondeo previo no disponible; alternativa conservada bajo cubierta | canal=" + SafeStr(m.top.channelName) + " | fuente=" + LocalLiveSourceCodeAt(m.localLiveSourceCodes, index))
        PlayLocalLiveUrlAt(index)
        return
    end if
    m.localLiveAspectProbeTask = task
    m.localLiveAspectProbePending = true
    task.ObserveField("result", "OnLocalLiveAspectProbeResult")
    task.candidateUrls = m.localLiveUrls
    task.candidateHeaders = m.localLiveHeaders
    task.candidateSources = m.localLiveSourceCodes
    task.candidateQualities = []
    task.candidateRetryIndexes = [index]
    task.seq = "ASPECT_PREFLIGHT"
    task.generation = m.liveGen
    task.control = "RUN"
end sub

sub OnLocalLiveAspectProbeResult(event as Object)
    task = event.GetRoSGNode()
    if task = invalid or m.localLiveAspectProbeTask = invalid then return
    if not task.isSameNode(m.localLiveAspectProbeTask) then return
    if m.localLiveAspectProbeGeneration <> m.liveGen then return
    index = m.localLiveAspectProbeIndex
    if index < 0 or index >= m.localLiveUrls.Count() then return
    result = event.GetData()
    state = "unknown"
    width = 0
    height = 0
    ratio = 0.0
    variantCount = 0
    resolutions = "--"
    httpStatus = "sin_respuesta"
    truncated = false
    if result <> invalid and type(result) = "roAssociativeArray"
        if result.aspectStateByIndex <> invalid
            key = index.ToStr()
            if result.aspectStateByIndex.DoesExist(key) then state = SafeStr(result.aspectStateByIndex[key])
            if result.aspectWidthByIndex <> invalid and result.aspectWidthByIndex.DoesExist(key) then width = result.aspectWidthByIndex[key]
            if result.aspectHeightByIndex <> invalid and result.aspectHeightByIndex.DoesExist(key) then height = result.aspectHeightByIndex[key]
            if result.aspectRatioByIndex <> invalid and result.aspectRatioByIndex.DoesExist(key) then ratio = result.aspectRatioByIndex[key]
            if result.aspectVariantCountByIndex <> invalid and result.aspectVariantCountByIndex.DoesExist(key) then variantCount = result.aspectVariantCountByIndex[key]
            if result.aspectResolutionsByIndex <> invalid and result.aspectResolutionsByIndex.DoesExist(key) then resolutions = SafeStr(result.aspectResolutionsByIndex[key])
            if result.aspectHttpByIndex <> invalid and result.aspectHttpByIndex.DoesExist(key) then httpStatus = SafeStr(result.aspectHttpByIndex[key])
            if result.aspectTruncatedByIndex <> invalid and result.aspectTruncatedByIndex.DoesExist(key) then truncated = (result.aspectTruncatedByIndex[key] = true)
        end if
    end if
    classificationLine = "SONDEO ASPECTO TV: canal=" + SafeStr(m.top.channelName) + " | fuente=" + LocalLiveSourceCodeAt(m.localLiveSourceCodes, index) + " | alternativa=" + (index + 1).ToStr() + "/" + m.localLiveUrls.Count().ToStr() + " | variantes=" + variantCount.ToStr() + " | resoluciones=" + resolutions + " | clasificación=" + state + " | HTTP=" + httpStatus
    if truncated then classificationLine = classificationLine + " | manifiesto=truncado"
    PraxiAppendTvLogEntry(classificationLine)
    print "[Praxi][TV Local] " + classificationLine
    m.localLiveAspectProbeTask = invalid
    m.localLiveAspectProbeGeneration = -1
    m.localLiveAspectProbeIndex = -1
    m.localLiveAspectProbePending = false
    if state = "narrow"
        LocalLiveSegmentDiagLog(index)
        if not LocalLiveIsPreflightNarrow(index) then m.localLiveNarrowIndexes.Push(index)
        LocalLiveAspectLog("saltada", width, height, ratio, "sonda_previa=variantes_todas_estrechas", index, "sondeo")
        StartLocalLiveAspectProbe(index + 1)
        return
    end if
    PlayLocalLiveUrlAt(index)
    if state = "valid"
        m.localLiveAspectDecision = true
        m.localLiveAspectLastKind = "valid"
        m.localLiveAspectLastWidth = width
        m.localLiveAspectLastHeight = height
        m.localLiveAspectLastRatio = ratio
        m.localLiveAspectUnknownLogged = false
        StopLocalLiveAspectTimer()
        RestoreLocalLiveVideoGeometry()
        LocalLiveAspectLog("aceptada", width, height, ratio, "todas_las_variantes_declaradas_validas", index, "sondeo")
        LocalLiveAspectReveal()
    else if state = "wide"
        LocalLiveAspectLog("desconocida", width, height, ratio, "sondeo_demasiado_ancha;_se_conserva_comportamiento_vigente", index, "sondeo")
    else if state = "mixed" or state = "unknown"
        LocalLiveAspectLog("desconocida", width, height, ratio, "sondeo_clasificación=" + state, index, "sondeo")
    end if
end sub

function StartLocalLiveAspectFallback(skipIndex = -1 as Integer) as Boolean
    if m.localLiveNarrowIndexes = invalid or m.localLiveNarrowIndexes.Count() = 0 then return false
    for each fallbackIndex in m.localLiveNarrowIndexes
        if fallbackIndex <> skipIndex
            m.localLiveFallbackActive = true
            PlayLocalLiveUrlAt(fallbackIndex)
            return true
        end if
    end for
    return false
end function

sub LocalLiveAspectLog(decision as String, width as Float, height as Float, ratio as Float, detail = "" as String, sourceIndex = -1 as Integer, origin = "streamingSegment" as String, sarWidth = 1 as Integer, sarHeight = 1 as Integer)
    logIndex = m.localLiveIndex
    if sourceIndex >= 0 then logIndex = sourceIndex
    widthText = "0"
    heightText = "0"
    if width > 0 then widthText = Int(width).ToStr()
    if height > 0 then heightText = Int(height).ToStr()
    ratioText = "desconocida"
    if ratio > 0 then ratioText = ratio.ToStr()
    line = "ASPECTO TV: canal=" + SafeStr(m.top.channelName) + " | fuente=" + LocalLiveSourceCodeAt(m.localLiveSourceCodes, logIndex) + " | ancho=" + widthText + " | alto=" + heightText + " | relación=" + ratioText + " | decisión=" + decision
    if detail <> "" then line = line + " | detalle=" + detail
    line = line + " | origen=" + origin
    if origin = "segmento_sps"
        line = line + " | SAR=" + sarWidth.ToStr() + ":" + sarHeight.ToStr() + " | DAR=" + ratio.ToStr()
    end if
    PraxiAppendTvLogEntry(line)
    print "[Praxi][TV Local] " + line
end sub

sub LocalLiveAspectReveal()
    if m.localLiveAspectCoverActive
        m.localLiveAspectCoverActive = false
        m.video.visible = true
        m.video.opacity = 1.0
        m.spinner.visible = false
    end if
end sub

sub OnLocalLiveVideoStateChanged(event as Object)
    state = SafeStr(event.GetData())
    if state <> "playing" or not m.localLiveActive then return
    m.localLiveSegmentGeneration = m.liveGen
    m.localLiveSegmentAttempt = m.localLiveAttempt
    if not m.localLiveAspectCoverActive or m.localLiveAspectDecision then return
    if m.localLiveAspectTimerStarted then return
    if m.localLiveAspectTimer = invalid
        if m.localLiveSegmentAspectTask <> invalid
            m.localLiveAspectTimerExpiredPending = true
            return
        end if
        m.localLiveAspectTimedOut = true
        m.localLiveAspectUnknownRevealed = true
        if not m.localLiveAspectUnknownLogged
            LocalLiveAspectLog("desconocida", m.localLiveAspectLastWidth, m.localLiveAspectLastHeight, 0.0, "temporizador_no_disponible", -1, "temporizador")
            m.localLiveAspectUnknownLogged = true
        end if
        LocalLiveAspectReveal()
        return
    end if
    m.localLiveAspectTimer.duration = 6
    m.localLiveAspectTimer.repeat = false
    m.localLiveAspectTimerGeneration = m.liveGen
    m.localLiveAspectTimerAttempt = m.localLiveAttempt
    m.localLiveAspectTimerStarted = true
    m.spinner.visible = true
    m.localLiveAspectTimer.control = "start"
end sub

sub OnLocalLiveAspectTimeout(event as Object)
    timer = event.GetRoSGNode()
    if timer = invalid or m.localLiveAspectTimer = invalid then return
    if not timer.isSameNode(m.localLiveAspectTimer) then return
    if not m.localLiveActive or m.localLiveAspectTimerGeneration <> m.liveGen then return
    if m.localLiveAspectTimerAttempt <> m.localLiveAttempt then return
    if not m.localLiveAspectCoverActive or m.localLiveAspectDecision then return
    m.localLiveAspectTimerStarted = false
    if m.localLiveSegmentAspectTask <> invalid
        m.localLiveAspectTimerExpiredPending = true
        PraxiAppendTvLogEntry("ASPECTO TV: decisión pendiente | motivo=sondeo_segmento_sps_activo | generación=" + m.liveGen.ToStr() + " | intento=" + m.localLiveAttempt.ToStr())
        return
    end if
    if m.localLiveSegmentAspectPending <> invalid
        m.localLiveAspectTimerExpiredPending = true
        LocalLiveQueueSegmentAspectProbe(m.localLiveSegmentAspectPending)
        if m.localLiveAspectDecision or m.localLiveSegmentAspectTask <> invalid then return
    end if
    if m.localLiveSegmentAspectLast <> invalid and m.localLiveSegmentAspectTriedAttempt <> m.localLiveAttempt
        m.localLiveAspectTimerExpiredPending = true
        LocalLiveQueueSegmentAspectProbe(m.localLiveSegmentAspectLast)
        if m.localLiveAspectDecision or m.localLiveSegmentAspectTask <> invalid then return
    end if
    m.localLiveAspectTimedOut = true
    m.localLiveAspectTimerExpiredPending = false
    LocalLiveAspectRevealUnknown("sin_relación_confiable_tras_6s_desde_playing")
    if m.localLiveFallbackActive and SafeStr(m.top.displayMode) = "preview"
        FlashAV("Imagen estrecha detectada; no hay más señales en formato válido")
    end if
end sub

sub OnLocalLiveDisplayModeChanged(event as Object)
    mode = SafeStr(event.GetData())
    if mode <> "fullscreen"
        ' VideoPlayerCore ya restauró el rectángulo del modo de destino.
        m.localLiveAspectZoomApplied = false
        m.localLiveZoomBaseWidth = 0
        m.localLiveZoomBaseHeight = 0
        m.localLiveZoomBaseTranslation = [0, 0]
        if mode = "preview" and m.localLiveActive and m.localLiveAspectDecision and m.localLiveAspectLastKind = "narrow"
            FlashAV("Imagen estrecha detectada; no hay más señales en formato válido")
        end if
        return
    end if
    if m.localLiveActive and m.localLiveAspectDecision and m.localLiveAspectLastKind = "narrow"
        LocalLiveAspectApplyZoom(m.localLiveAspectLastWidth, m.localLiveAspectLastHeight, m.localLiveAspectLastRatio)
    end if
end sub

sub RestoreLocalLiveVideoGeometry()
    if not m.localLiveAspectZoomApplied then return
    m.video.width = m.localLiveZoomBaseWidth
    m.video.height = m.localLiveZoomBaseHeight
    m.video.translation = m.localLiveZoomBaseTranslation
    m.localLiveAspectZoomApplied = false
    m.localLiveZoomBaseWidth = 0
    m.localLiveZoomBaseHeight = 0
    m.localLiveZoomBaseTranslation = [0, 0]
end sub

sub LocalLiveAspectApplyZoom(width as Float, height as Float, ratio as Float)
    if SafeStr(m.top.displayMode) <> "fullscreen" or ratio <= 0 then return
    if m.localLiveAspectZoomApplied then return
    screenWidth = m.video.width
    screenHeight = m.video.height
    if screenWidth <= 0 or screenHeight <= 0 then return
    translation = m.video.translation
    baseX = 0
    baseY = 0
    if translation <> invalid and translation.Count() >= 2
        baseX = translation[0]
        baseY = translation[1]
    end if
    m.localLiveZoomBaseWidth = screenWidth
    m.localLiveZoomBaseHeight = screenHeight
    m.localLiveZoomBaseTranslation = [baseX, baseY]
    zoomHeight = screenWidth / ratio
    zoomY = (screenHeight - zoomHeight) / 2.0
    m.video.width = screenWidth
    m.video.height = zoomHeight
    m.video.translation = [0, zoomY]
    m.localLiveAspectZoomApplied = true
    geometry = "resoluciónInterfaz=" + screenWidth.ToStr() + "x" + screenHeight.ToStr() + " | rectánguloPantalla=" + screenWidth.ToStr() + "x" + screenHeight.ToStr() + " | video=" + screenWidth.ToStr() + "x" + zoomHeight.ToStr() + " | x=0 | y=" + zoomY.ToStr()
    LocalLiveAspectLog("ampliada_zoom", width, height, ratio, geometry, -1, "streamingSegment")
end sub

sub PlayLocalLiveUrlAt(index as Integer)
    if m.localLiveUrls = invalid or index < 0 or index >= m.localLiveUrls.Count() then return
    CancelLocalLiveSegmentAspectTask("nuevo_intento")
    if m.localLiveIndex >= 0 and m.localLiveIndex <> index then LocalLiveSegmentDiagLog(m.localLiveIndex)
    LivePreviewProgressStop()
    StopLocalLiveAspectTimer()
    RestoreLocalLiveVideoGeometry()
    m.localLiveIndex = index
    m.localLiveFallbackActive = LocalLiveIsPreflightNarrow(index)
    m.localLiveAspectCoverActive = true
    m.localLiveAspectTimedOut = false
    m.localLiveAspectUnknownRevealed = false
    m.localLiveAspectUnknownLogged = false
    m.localLiveAspectLastKind = "unknown"
    m.localLiveAspectLastWidth = 0
    m.localLiveAspectLastHeight = 0
    m.localLiveAspectLastRatio = 0.0
    m.localLiveAttempt = m.localLiveAttempt + 1
    m.previousVideoState = "none"
    m.top.localLiveAlternativeIndex = index
    m.top.localLiveAlternativeCount = m.localLiveUrls.Count()
    m.localLiveEverPlayed = false
    m.localLivePlayingAt = 0
    m.localLiveLastBufferSignature = ""
    m.localLiveMetricState = { startSeconds: 0, maxWidth: 0, maxHeight: 0, bitrateSum: 0, bitrateSamples: 0, downloadSpeedSum: 0, downloadSpeedSamples: 0, segmentCount: 0, segmentErrors: 0, underruns: 0, rebufferCount: 0, measuredNetworkBitrateBps: 0 }
    m.localLiveAspectInvalidStreak = 0
    m.localLiveAspectDecision = false
    m.localLiveAspectLastSequence = ""
    m.localLiveAspectDecision = false
    m.localLiveAspectInvalidStreak = 0
    m.localLiveAspectTimerStarted = false
    m.localLiveAspectTimerExpiredPending = false
    m.localLiveAspectLastSarWidth = 1
    m.localLiveAspectLastSarHeight = 1
    m.localLiveSegmentGeneration = m.liveGen
    m.localLiveSegmentAttempt = m.localLiveAttempt
    m.localLiveSegmentDiag = { streamingCount: 0, streamingWidth: 0, streamingHeight: 0, streamingSegType: -1, downloadedCount: 0, downloadedWidth: 0, downloadedHeight: 0, downloadedSegType: -1 }
    m.localLiveSegmentDiagLogged = false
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
    LiveTvControllerWatchdog("stop", "stall", 0, m.liveGen, "")
    m.livePrebufferPending = false
    LiveTvControllerWatchdog("stop", "prebuffer", 0, m.liveGen, "")
    m.spinner.visible = true
    m.top.statusMessage = ""
    m.top.vodHeaders = invalid
    m.video.control = "stop"
    m.video.content = invalid
    m.video.opacity = 0.0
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
    m.video.opacity = 0.0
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
    StartLocalLiveAspectProbe(requestedIndex)
end sub

function TryNextLocalLiveUrl(allowNarrowFallback = true as Boolean) as Boolean
    if not m.localLiveActive or m.localLiveUrls = invalid then return false
    if m.localLiveFallbackActive
        if allowNarrowFallback
            for each fallbackIndex in m.localLiveNarrowIndexes
                if fallbackIndex > m.localLiveIndex
                    PlayLocalLiveUrlAt(fallbackIndex)
                    return true
                end if
            end for
        end if
        return false
    end if
    nextIndex = m.localLiveIndex + 1
    while nextIndex < m.localLiveUrls.Count() and LocalLiveIsPreflightNarrow(nextIndex)
        nextIndex = nextIndex + 1
    end while
    if nextIndex < m.localLiveUrls.Count()
        StartLocalLiveAspectProbe(nextIndex)
        return true
    end if
    if allowNarrowFallback and StartLocalLiveAspectFallback(m.localLiveIndex) then return true
    return false
end function

sub FinishLocalLiveFailure(errorCode as Integer)
    if not m.localLiveActive then return
    if m.localLiveIndex >= 0 then LocalLiveSegmentDiagLog(m.localLiveIndex)
    CancelLocalLiveSegmentAspectTask("fallo_local")
    CancelLocalLiveAspectProbe()
    StopLocalLiveAspectTimer()
    RestoreLocalLiveVideoGeometry()
    m.video.opacity = 1.0
    m.localLiveActive = false
    m.localLiveStartGeneration = -1
    CancelLocalLiveAspectProbe()
    StopLocalLiveAspectTimer()
    RestoreLocalLiveVideoGeometry()
    m.video.opacity = 1.0
    if m.localLiveStartTimer <> invalid then m.localLiveStartTimer.control = "stop"
    LivePreviewProgressStop()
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
    m.liveStallClock = CreateObject("roTimespan")
    m.liveStallClock.Mark()
    LiveTvControllerWatchdog("start", "stall", 10, m.liveGen, "sin progreso")
end sub

sub LiveStallDisarm()
    m.liveStallWatching = false
    LiveTvControllerWatchdog("stop", "stall", 0, m.liveGen, "")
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
    info = event.GetData()
    LivePreviewSegmentProgress("streamingSegment", info)
    if not m.localLiveActive then return
    if m.localLiveSegmentGeneration <> m.liveGen or m.localLiveSegmentAttempt <> m.localLiveAttempt then return
    if info = invalid or type(info) <> "roAssociativeArray" then return
    LocalLiveSegmentDiagRecord("streamingSegment", info)
    width = LocalLiveMetricValue(info, "width", "Width")
    height = LocalLiveMetricValue(info, "height", "Height")
    if width > 0 and height > 0
        LocalLiveAspectCheck(width, height, info, "streamingSegment")
        if width * height > m.localLiveMetricState.maxWidth * m.localLiveMetricState.maxHeight
            m.localLiveMetricState.maxWidth = width
            m.localLiveMetricState.maxHeight = height
            LocalLivePublishMetrics()
        end if
    end if
end sub

sub LocalLiveSegmentDiagRecord(kind as String, info as Dynamic)
    if m.localLiveSegmentDiag = invalid then return
    width = LocalLiveMetricValue(info, "width", "Width")
    height = LocalLiveMetricValue(info, "height", "Height")
    if kind = "streamingSegment"
        m.localLiveSegmentDiag.streamingCount = m.localLiveSegmentDiag.streamingCount + 1
        if m.localLiveSegmentDiag.streamingCount = 1
            m.localLiveSegmentDiag.streamingWidth = width
            m.localLiveSegmentDiag.streamingHeight = height
            m.localLiveSegmentDiag.streamingSegType = LocalLiveMetricValue(info, "segType", "SegType")
        end if
    else if kind = "downloadedSegment"
        m.localLiveSegmentDiag.downloadedCount = m.localLiveSegmentDiag.downloadedCount + 1
        if m.localLiveSegmentDiag.downloadedCount = 1
            m.localLiveSegmentDiag.downloadedWidth = width
            m.localLiveSegmentDiag.downloadedHeight = height
            m.localLiveSegmentDiag.downloadedSegType = LocalLiveMetricValue(info, "segType", "SegType")
        end if
    end if
end sub

sub LocalLiveSegmentDiagLog(index as Integer)
    if m.localLiveSegmentDiagLogged or m.localLiveSegmentDiag = invalid then return
    m.localLiveSegmentDiagLogged = true
    streamWidth = m.localLiveSegmentDiag.streamingWidth
    streamHeight = m.localLiveSegmentDiag.streamingHeight
    downloadWidth = m.localLiveSegmentDiag.downloadedWidth
    downloadHeight = m.localLiveSegmentDiag.downloadedHeight
    streamState = "cero"
    if streamWidth > 0 and streamHeight > 0 then streamState = "con_dimensiones"
    downloadState = "cero"
    if downloadWidth > 0 and downloadHeight > 0 then downloadState = "con_dimensiones"
    line = "SEGMENTOS ASPECTO TV: canal=" + SafeStr(m.top.channelName) + " | fuente=" + LocalLiveSourceCodeAt(m.localLiveSourceCodes, index) + " | alternativa=" + (index + 1).ToStr() + "/" + m.localLiveUrls.Count().ToStr() + " | generación=" + m.liveGen.ToStr() + " | intento=" + m.localLiveAttempt.ToStr() + " | streamingSegment_eventos=" + m.localLiveSegmentDiag.streamingCount.ToStr() + " | primero=" + streamWidth.ToStr() + "x" + streamHeight.ToStr() + " | dimensiones=" + streamState + " | downloadedSegment_eventos=" + m.localLiveSegmentDiag.downloadedCount.ToStr() + " | primero=" + downloadWidth.ToStr() + "x" + downloadHeight.ToStr() + " | dimensiones=" + downloadState + " | streamingSegment_segType=" + m.localLiveSegmentDiag.streamingSegType.ToStr() + " | downloadedSegment_segType=" + m.localLiveSegmentDiag.downloadedSegType.ToStr()
    PraxiAppendTvLogEntry(line)
    print "[Praxi][TV Local] " + line
end sub

sub LocalLiveSegmentDiagReset()
    m.localLiveSegmentDiag = { streamingCount: 0, streamingWidth: 0, streamingHeight: 0, streamingSegType: -1, downloadedCount: 0, downloadedWidth: 0, downloadedHeight: 0, downloadedSegType: -1 }
    m.localLiveSegmentDiagLogged = false
end sub

function LocalLiveIsAmbiguousSd(width as Integer, height as Integer) as Boolean
    if width = 720 and height = 480 then return true
    if width = 704 and height = 480 then return true
    if width = 720 and height = 576 then return true
    if width = 704 and height = 576 then return true
    return false
end function

sub LocalLiveAspectCheck(width as Float, height as Float, info as Dynamic, origin as String, aspectRatio = 0.0 as Float, sarWidth = 1 as Integer, sarHeight = 1 as Integer)
    if m.localLiveAspectDecision = true then return
    if width <= 0 or height <= 0 then return
    sequence = ""
    if type(info) = "roAssociativeArray" and info.DoesExist("segSequence") then sequence = SafeStr(info.segSequence)
    sequenceKey = origin + ":" + sequence
    if sequence <> "" and sequenceKey = m.localLiveAspectLastSequence then return
    if sequence <> "" then m.localLiveAspectLastSequence = sequenceKey
    m.localLiveAspectLastWidth = width
    m.localLiveAspectLastHeight = height
    if origin = "segmento_sps"
        m.localLiveAspectLastSarWidth = sarWidth
        m.localLiveAspectLastSarHeight = sarHeight
    end if
    if LocalLiveIsAmbiguousSd(Int(width), Int(height)) and aspectRatio <= 0
        m.localLiveAspectLastKind = "unknown"
        m.localLiveAspectLastRatio = 0.0
        if m.localLiveSegmentAspectTask <> invalid then return
        if m.localLiveAspectTimedOut
            if not m.localLiveAspectUnknownLogged
                LocalLiveAspectLog("desconocida", width, height, 0.0, "SD_anamórfica_sin_relación_de_visualización", -1, origin)
                m.localLiveAspectUnknownLogged = true
            end if
            LocalLiveAspectReveal()
        end if
        return
    end if
    ratio = width / height
    if aspectRatio > 0 then ratio = aspectRatio
    m.localLiveAspectLastRatio = ratio
    if ratio < 1.7777
        m.localLiveAspectDecision = true
        m.localLiveAspectLastKind = "narrow"
        decision = "saltada"
        if m.localLiveAspectTimedOut or m.localLiveAspectUnknownRevealed then decision = "tardía"
        LocalLiveAspectLog(decision, width, height, ratio, "relación_menor_que_1.7777", -1, origin, sarWidth, sarHeight)
        StopLocalLiveAspectTimer()
        if m.localLiveFallbackActive
            if SafeStr(m.top.displayMode) = "fullscreen"
                LocalLiveAspectApplyZoom(width, height, ratio)
                LocalLiveAspectReveal()
            else
                LocalLiveAspectReveal()
                FlashAV("Imagen estrecha detectada; no hay más señales en formato válido")
            end if
            return
        end if
        LocalLiveSegmentDiagLog(m.localLiveIndex)
        if m.localLiveIndex + 1 < m.localLiveUrls.Count()
            if not LocalLiveIsPreflightNarrow(m.localLiveIndex) then m.localLiveNarrowIndexes.Push(m.localLiveIndex)
        end if
        if TryNextLocalLiveUrl(true)
            FlashAV("Formato estrecho; probando otra señal")
            return
        end if
        m.localLiveFallbackActive = true
        if SafeStr(m.top.displayMode) = "fullscreen"
            LocalLiveAspectApplyZoom(width, height, ratio)
            LocalLiveAspectReveal()
        else
            LocalLiveAspectReveal()
            FlashAV("Imagen estrecha detectada; no hay más señales en formato válido")
        end if
        return
    end if
    if ratio <= 2.40
        m.localLiveAspectDecision = true
        m.localLiveAspectLastKind = "valid"
        LocalLiveAspectLog("aceptada", width, height, ratio, "panorámica_válida", -1, origin, sarWidth, sarHeight)
        StopLocalLiveAspectTimer()
        RestoreLocalLiveVideoGeometry()
        LocalLiveAspectReveal()
        return
    end if
    m.localLiveAspectLastKind = "wide"
    if m.localLiveSegmentAspectTask <> invalid then return
    if not m.localLiveAspectUnknownLogged
        LocalLiveAspectLog("desconocida", width, height, ratio, "demasiado_ancha;_se_conserva_comportamiento_vigente", -1, origin, sarWidth, sarHeight)
        m.localLiveAspectUnknownLogged = true
    end if
    m.localLiveAspectUnknownRevealed = true
    LocalLiveAspectReveal()
    if not m.localLiveEverPlayed then return
    m.localLiveAspectInvalidStreak = m.localLiveAspectInvalidStreak + 1
    if m.localLiveAspectInvalidStreak < 3 then return
    m.localLiveAspectDecision = true
    LocalLiveAspectLog("saltada", width, height, ratio, "demasiado_ancha;_3_muestras_consecutivas", -1, origin, sarWidth, sarHeight)
    LocalLiveSegmentDiagLog(m.localLiveIndex)
    if TryNextLocalLiveUrl(false)
        FlashAV("Formato no válido; probando otra señal")
    else
        PraxiAppendTvLogEntry("FORMATO NO VÁLIDO: no hay más alternativas · se conserva la señal actual")
        FlashAV("Imagen estrecha detectada; no hay más señales en formato válido")
    end if
end sub

sub OnLocalLiveDownloadedSegment(event as Object)
    info = event.GetData()
    LivePreviewSegmentProgress("downloadedSegment", info)
    if not m.localLiveActive then return
    if m.localLiveSegmentGeneration <> m.liveGen or m.localLiveSegmentAttempt <> m.localLiveAttempt then return
    if info = invalid or type(info) <> "roAssociativeArray" then return
    LocalLiveSegmentDiagRecord("downloadedSegment", info)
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
    segmentUrl = LocalLiveSegmentAspectUrlValue(info)
    segmentContext = invalid
    if segmentUrl <> ""
        segmentContext = { segmentUrl: segmentUrl, segType: Int(segmentType), generation: m.liveGen, channelCode: SafeStr(m.top.channelCode), alternativeIndex: m.localLiveIndex, attempt: m.localLiveAttempt, channelName: SafeStr(m.top.channelName), sourceCode: LocalLiveSourceCodeAt(m.localLiveSourceCodes, m.localLiveIndex), alternativeUrl: SafeStr(m.localLiveUrls[m.localLiveIndex]), cancelRequested: false }
        m.localLiveSegmentAspectLast = segmentContext
    end if
    shouldProbe = (width <= 0 or height <= 0)
    if width > 0 and height > 0
        rawRatio = width / height
        if LocalLiveIsAmbiguousSd(Int(width), Int(height)) or rawRatio > 2.40 then shouldProbe = true
    end if
    if segmentContext <> invalid and shouldProbe and not m.localLiveAspectDecision then LocalLiveQueueSegmentAspectProbe(segmentContext)
    if width > 0 and height > 0 then LocalLiveAspectCheck(width, height, info, "downloadedSegment")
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

sub LivePreviewProgressStart()
    if SafeStr(m.top.displayMode) <> "preview" or m.osdMode <> "live" then return
    if SafeStr(m.video.state) <> "playing" then return
    if m.livePreviewWatching = true then return
    m.livePreviewWatching = true
    m.livePreviewFrozen = false
    m.livePreviewLastPosition = Val(SafeStr(m.video.position))
    m.livePreviewLastStreamingSignature = ""
    m.livePreviewLastDownloadedSignature = ""
    m.livePreviewLastProgressSource = "inicio"
    m.livePreviewFreezeClock = invalid
    LiveTvControllerWatchdog("start", "stall", 15, m.liveGen, "preview_progreso")
    PraxiAppendTvLogEntry("VISTA PREVIA: vigilancia iniciada | umbral=15 s | generación=" + m.liveGen.ToStr())
end sub

sub LivePreviewProgressStop()
    if m.livePreviewWatching = true
        LiveTvControllerWatchdog("stop", "stall", 0, m.liveGen, "")
    end if
    m.livePreviewWatching = false
    m.livePreviewFrozen = false
    m.livePreviewFreezeClock = invalid
    m.livePreviewLastPosition = -1
    m.livePreviewLastStreamingSignature = ""
    m.livePreviewLastDownloadedSignature = ""
    m.livePreviewLastProgressSource = "--"
end sub

sub LivePreviewProgressObserved(source as String)
    if m.livePreviewWatching <> true then return
    if SafeStr(m.top.displayMode) <> "preview" or m.osdMode <> "live" or SafeStr(m.video.state) <> "playing" then return
    if m.livePreviewFrozen = true
        elapsedMs = 0
        if m.livePreviewFreezeClock <> invalid then elapsedMs = m.livePreviewFreezeClock.TotalMilliseconds()
        elapsedText = (Int(elapsedMs / 1000)).ToStr() + "." + Right("00" + (elapsedMs mod 1000).ToStr(), 3)
        PraxiAppendTvLogEntry("VISTA PREVIA: progreso recuperado | segundosSinProgreso=" + elapsedText + " | señal=" + source + " | generación=" + m.liveGen.ToStr())
        m.livePreviewFrozen = false
        m.livePreviewFreezeClock = invalid
    end if
    m.livePreviewLastProgressSource = source
    LiveTvControllerWatchdog("start", "stall", 15, m.liveGen, "preview_progreso")
end sub

sub LivePreviewPositionProgress(position as Dynamic)
    if m.livePreviewWatching <> true or position = invalid then return
    currentPosition = Val(SafeStr(position))
    if m.livePreviewLastPosition < 0
        m.livePreviewLastPosition = currentPosition
        return
    end if
    if Abs(currentPosition - m.livePreviewLastPosition) >= 0.1
        m.livePreviewLastPosition = currentPosition
        LivePreviewProgressObserved("position")
    end if
end sub

sub LivePreviewSegmentProgress(kind as String, info as Dynamic)
    if m.livePreviewWatching <> true or info = invalid or type(info) <> "roAssociativeArray" then return
    if SafeStr(m.top.displayMode) <> "preview" or m.osdMode <> "live" or SafeStr(m.video.state) <> "playing" then return
    if kind = "downloadedSegment"
        if LocalLiveMetricValue(info, "status", "Status") <> 0 then return
        if LocalLiveMetricValue(info, "width", "Width") <= 0 or LocalLiveMetricValue(info, "height", "Height") <= 0 then return
    end if
    signature = LocalLiveInfoFields(info, ["segSequence", "segStart", "segDuration", "segType", "segTypeStr", "status", "width", "height"])
    if signature = "" then return
    if kind = "streamingSegment"
        if signature = m.livePreviewLastStreamingSignature then return
        m.livePreviewLastStreamingSignature = signature
    else
        if signature = m.livePreviewLastDownloadedSignature then return
        m.livePreviewLastDownloadedSignature = signature
    end if
    LivePreviewProgressObserved(kind)
end sub

sub LivePreviewProgressTimeout(data as Object)
    if data = invalid or SafeStr(data.stage) <> "preview_progreso" then return
    if data.generation <> m.liveGen then return
    if m.liveTvController <> invalid and data.sequence <> m.liveTvController.stallSequence then return
    if m.livePreviewWatching <> true or m.livePreviewFrozen = true then return
    if SafeStr(m.top.displayMode) <> "preview" or m.osdMode <> "live" then return
    if SafeStr(m.video.state) <> "playing"
        LivePreviewProgressStop()
        return
    end if
    m.livePreviewFrozen = true
    m.livePreviewFreezeClock = CreateObject("roTimespan")
    m.livePreviewFreezeClock.Mark()
    positionText = SafeStr(m.video.position)
    if positionText = "" then positionText = "no_disponible"
    streamText = Left(m.livePreviewLastStreamingSignature, 100)
    downloadText = Left(m.livePreviewLastDownloadedSignature, 100)
    if streamText = "" then streamText = "sin_datos"
    if downloadText = "" then downloadText = "sin_datos"
    line = "VISTA PREVIA: posible congelamiento | estado=playing | sin progreso observable durante 15 s | posicion=" + positionText + " | streamingSegment=" + streamText + " | downloadedSegment=" + downloadText + " | últimaSeñal=" + m.livePreviewLastProgressSource + " | generación=" + m.liveGen.ToStr()
    print "[Praxi][TV Preview] " + line
    PraxiAppendTvLogEntry(line)
end sub

sub OnLocalLiveTimeout(event as Object)
    data = event.GetData()
    if data = invalid or SafeStr(data.kind) <> "stall" then return
    if data.generation <> m.liveGen then return
    if m.liveTvController <> invalid and data.sequence <> m.liveTvController.stallSequence then return
    if SafeStr(data.stage) = "preview_progreso"
        LivePreviewProgressTimeout(data)
        return
    end if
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
