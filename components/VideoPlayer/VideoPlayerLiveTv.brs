sub InitializeVideoPlayerLiveTv()
    m.liveGen = 0
    m.acceptLiveVideoEvents = true
    m.liveAudioDiagPending = false
    m.streamTask = invalid
    m.localLiveUrls = []
    m.localLiveHeaders = []
    m.localLiveIndex = -1
    m.localLiveAttempt = 0
    m.localLiveStartWatchdogActive = false
    m.localLiveStartWatchdogPaused = false
    m.localLiveStartWatchdogContext = invalid
    m.localLiveActive = false
    m.localLiveEverPlayed = false
    m.localLivePlayingAt = 0
    m.localLiveSegmentSeen = {}
    m.localLiveAspectInvalidStreak = 0
    m.localLiveAspectDecision = false
    m.localLiveAspectLastSequence = ""
    m.localLiveLastDownloadedSequence = ""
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
    m.localLiveSegmentAspectNoStartSeen = {}
    m.localLiveSegmentAspectProbeCount = 0
    m.localLiveSegmentAspectCandidateCount = 0
    m.localLiveSegmentAspectLastNoStartReason = ""
    m.localLiveSegmentAspectLastResultReason = ""
    m.localLiveSegmentAspectAttemptHadEvent = false
    m.localLiveSegmentAspectAttemptNoStartLogged = false
    m.localLiveAttemptContext = invalid
    m.localLiveAspectProbeContext = invalid
    m.localLiveAspectTimerContext = invalid
    m.localLiveAspectStateByIndex = {}
    m.localLiveDeclaredCodecByIndex = {}
    m.localLiveOptionChangeLogged = {}
    m.localLiveAspectNoticeShown = false
    m.localLiveAspectTimerExpiredPending = false
    m.localLiveAspectLastSarWidth = 1
    m.localLiveAspectLastSarHeight = 1
    m.localLiveAspectLastSarPresent = false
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
    LocalLiveStartWatchdogStop()
    if channelCode = "" then return
    if m.localLiveActive and m.localLiveIndex >= 0 then LocalLiveSegmentDiagLog(m.localLiveAttemptContext)
    CancelLocalLiveSegmentAspectTask("canal")
    m.localLiveSegmentAspectQueue = []
    m.localLiveSegmentAspectSeen = {}
    m.localLiveSegmentAspectNoUrlSeen = {}
    m.localLiveSegmentAspectNoStartSeen = {}
    m.localLiveSegmentAspectProbeCount = 0
    m.localLiveSegmentAspectCandidateCount = 0
    m.localLiveSegmentAspectLastNoStartReason = ""
    m.localLiveSegmentAspectLastResultReason = ""
    m.localLiveSegmentAspectAttemptHadEvent = false
    m.localLiveSegmentAspectAttemptNoStartLogged = false
    m.localLiveAttemptContext = invalid
    m.localLiveAspectProbeContext = invalid
    m.localLiveAspectTimerContext = invalid
    m.localLiveAspectStateByIndex = {}
    m.localLiveDeclaredCodecByIndex = {}
    m.localLiveOptionChangeLogged = {}
    m.localLiveAspectNoticeShown = false
    LiveTvViewSet("aspectNotice", "")
    m.localLiveAttempt = 0
    m.localLiveSegmentGeneration = -1
    m.localLiveSegmentAttempt = -1
    CancelLocalLiveAspectProbe()
    StopLocalLiveAspectTimer()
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
            StartLocalLiveAspectProbe(0, "inicial", "seleccion_inicial")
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
    PraxiLogWrite("[Praxi][" + modo + "] Precarga iniciada; esperando bufferingStatus.prebufferDone (máximo " + limite.ToStr() + " s)")
    if isLive
        PraxiAppendTvLogEntry("PREBUFFER SOLICITADO | " + LocalLiveAttemptContextText(m.localLiveAttemptContext) + " | límite=" + limite.ToStr() + "s")
    end if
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
    ctx = m.localLiveAttemptContext
    if m.osdMode = "live" and m.localLiveActive and LocalLiveAttemptContextCurrent(ctx)
        underrunNow = false
        if type(status) = "roAssociativeArray" and status.DoesExist("isUnderrun")
            underrunNow = (status.isUnderrun = true)
        end if
        if underrunNow and not m.localLiveUnderrunActive
            m.localLiveMetricState.underruns = m.localLiveMetricState.underruns + 1
            LocalLivePublishMetrics()
        end if
        m.localLiveUnderrunActive = underrunNow
        if status <> invalid
            summary = LocalLiveBufferingSummary(status)
            if summary <> m.localLiveLastBufferSignature
                m.localLiveLastBufferSignature = summary
                fase = "antes de playing"
                if m.localLiveEverPlayed then fase = "posterior a playing"
                PraxiAppendTvLogEntry("BUFFERING LOCAL | " + LocalLiveAttemptContextText(ctx) + " | resumen=" + summary + " | estado=" + SafeStr(m.video.state) + " | fase=" + fase)
            end if
        end if
    end if
    if m.liveStallWatching = true then LiveStallProgress(status)
    if not m.livePrebufferPending then return
    if m.livePrebufferGeneration <> PrebufferGeneration() then return
    if status = invalid then return
    if status.prebufferDone = true
        if m.livePrebufferIsLive
            ctx = m.localLiveAttemptContext
            PraxiAppendTvLogEntry("PREBUFFER COMPLETADO | " + LocalLiveAttemptContextText(ctx))
        end if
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
    PraxiLogWrite("[Praxi] Precarga excedió " + SafeStr(m.livePrebufferLimit) + " s; inicio de respaldo para evitar espera indefinida")
    StartLivePlayback()
end sub

sub StartLivePlayback()
    if not m.livePrebufferPending then return
    if m.livePrebufferGeneration <> PrebufferGeneration() then return
    m.livePrebufferPending = false
    if m.osdMode = "live"
        LiveTvControllerWatchdog("stop", "prebuffer", 0, m.livePrebufferGeneration, "")
        PraxiAppendTvLogEntry("PLAY ORDEN | " + LocalLiveAttemptContextText(m.localLiveAttemptContext) + " | estado_previo=" + SafeStr(m.video.state))
    else
        StopVodPrebufferWatchdog()
    end if
    m.video.control = "play"
    if m.osdMode = "live" and not m.localLiveActive then LiveStallArm()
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

function LocalLiveSafeChannelName(name as String) as String
    value = name.Trim()
    lowerValue = LCase(value)
    if Instr(1, lowerValue, "://") > 0 or Instr(1, value, "@") > 0 or Instr(1, value, "?") > 0 then return "canal_directo"
    return PraxiSafeLogErrorText(value)
end function

function LocalLiveSafeChannelCode(code as String) as String
    value = code.Trim()
    lowerValue = LCase(value)
    if Instr(1, lowerValue, "://") > 0 or Instr(1, value, "?") > 0 or Instr(1, value, "@") > 0 then return "directo"
    if Left(value, 7) = "DIRECT:" then return "directo"
    if Left(value, 13) = "DIRECT_MULTI:" then return "directo_multi"
    return PraxiSafeLogErrorText(value)
end function

function LocalLiveCaptureAttemptContext(index as Integer, selectionType as String, reason as String, attemptNumber as Integer) as Object
    channelName = LocalLiveSafeChannelName(SafeStr(m.top.channelName))
    channelCode = LocalLiveSafeChannelCode(SafeStr(m.top.channelCode))
    sourceCode = LocalLiveSafeChannelCode(LocalLiveSourceCodeAt(m.localLiveSourceCodes, index))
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
        displayMode: SafeStr(m.top.displayMode),
        alternativeUrl: alternativeUrl,
        declaredCodec: LocalLiveDeclaredCodec(index)
    }
end function

function LocalLiveDeclaredCodec(index as Integer) as String
    if m.localLiveDeclaredCodecByIndex <> invalid
        key = index.ToStr()
        if m.localLiveDeclaredCodecByIndex.DoesExist(key)
            declared = SafeStr(m.localLiveDeclaredCodecByIndex[key])
            if declared <> "" and declared <> "no_declarado" then return PraxiSafeLogErrorText(declared)
        end if
    end if
    return "no_declarado"
end function

function LocalLiveAttemptContextText(ctx as Dynamic) as String
    if ctx = invalid then return "contexto=invalid"
    return "canal=" + PraxiSafeLogErrorText(ctx.channelName) + " | código=" + ctx.channelCode + " | fuente=" + ctx.sourceCode + " | opción=" + ctx.optionNumber.ToStr() + "/" + ctx.optionCount.ToStr() + " | generación=" + ctx.generation.ToStr() + " | intento=" + ctx.attempt.ToStr() + " | tipo=" + ctx.selectionType + " | motivo_capturado=" + ctx.reason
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
    return ctx.generation.ToStr() + "|" + ctx.attempt.ToStr() + "|" + ctx.channelCode + "|" + ctx.sourceCode + "|" + ctx.optionIndex.ToStr()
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
    PraxiLogWrite("[Praxi][TV Local] " + line)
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
    rawType = ""
    if info.DoesExist("segType") and info.segType <> invalid then rawType = SafeStr(info.segType)
    if rawType = "" and info.DoesExist("SegType") and info.SegType <> invalid then rawType = SafeStr(info.SegType)
    normalized = LCase(rawType.Trim())
    if normalized = "video" or normalized = "0" or normalized = "0.0" then return "video"
    if normalized = "mux" or normalized = "2" or normalized = "2.0" then return "mux"
    if normalized <> "" then return "tipo_" + PraxiSafeLogErrorText(normalized)
    if info.DoesExist("segTypeStr") and info.segTypeStr <> invalid then return LCase(SafeStr(info.segTypeStr))
    if info.DoesExist("SegTypeStr") and info.SegTypeStr <> invalid then return LCase(SafeStr(info.SegTypeStr))
    return ""
end function

function LocalLiveBuildSegmentAspectContext(info as Dynamic, origin as String, attemptContext as Dynamic) as Dynamic
    if info = invalid or type(info) <> "roAssociativeArray" then return invalid
    if not LocalLiveAttemptContextCurrent(attemptContext) then return invalid
    segmentUrl = LocalLiveSegmentAspectUrlValue(info)
    segmentType = LocalLiveSegmentTypeText(info)
    identity = LocalLiveSegmentIdentity(info, segmentUrl, segmentType)
    identityKey = LocalLiveAttemptContextKey(attemptContext) + "|" + identity.key
    urlInfo = LocalLiveSegmentAspectUrlInfo(segmentUrl)
    return { attemptContext: attemptContext, segmentUrl: segmentUrl, segmentType: segmentType, identityKey: identityKey, segmentLabel: identity.label, origin: origin, cancelRequested: false, extension: urlInfo.extension, declaredCodec: attemptContext.declaredCodec }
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
    if sequence <> ""
        key = "seq|" + sequence + "|" + segmentType
    else if startValue <> ""
        key = "start|" + startValue + "|" + duration + "|" + segmentType
    else
        key = "url|" + segmentUrl + "|" + segmentType
    end if
    return { key: key, label: label }
end function

function LocalLiveProbePendingFields(ctx as Dynamic) as String
    if ctx = invalid then return "codecDeclarado=no_declarado | codecDetectado=pendiente | contenedor=desconocido | extensión=-- | segType=desconocido | HTTP=0 | HTTP1=0 | HTTP2=0 | bytes=0 | firma=-- | SPS=false | ancho=0 | alto=0 | SAR=1:1 | SAR_explicito=false | DAR=0"
    extension = SafeStr(ctx.extension)
    if extension = "" then extension = "--"
    return "codecDeclarado=" + SafeStr(ctx.attemptContext.declaredCodec) + " | codecDetectado=pendiente | contenedor=desconocido | extensión=" + extension + " | segType=" + SafeStr(ctx.segmentType) + " | HTTP=0 | HTTP1=0 | HTTP2=0 | bytes=0 | firma=-- | SPS=false | ancho=0 | alto=0 | SAR=1:1 | SAR_explicito=false | DAR=0"
end function

function LocalLiveProbeResultFields(result as Dynamic) as String
    if result = invalid then return "codecDeclarado=no_declarado | codecDetectado=desconocido | contenedor=desconocido | extensión=-- | segType=desconocido | HTTP=0 | HTTP1=0 | HTTP2=0 | bytes=0 | firma=-- | SPS=false | ancho=0 | alto=0 | SAR=1:1 | SAR_explicito=false | DAR=0"
    return "codecDeclarado=" + SafeStr(result.declaredCodec) + " | codecDetectado=" + SafeStr(result.codec) + " | contenedor=" + SafeStr(result.container) + " | extensión=" + SafeStr(result.segmentExtension) + " | segType=" + SafeStr(result.segmentType) + " | HTTP=" + SafeStr(result.httpCode) + " | HTTP1=" + SafeStr(result.httpFirstCode) + " | HTTP2=" + SafeStr(result.httpRetryCode) + " | bytes=" + SafeStr(result.bytesRead) + " | firma=" + SafeStr(result.signature) + " | SPS=" + SafeStr(result.spsFound) + " | encabezadoVideo=" + SafeStr(result.headerVideo) + " | ancho=" + SafeStr(result.width) + " | alto=" + SafeStr(result.height) + " | aspect_ratio_information=" + SafeStr(result.aspectRatioInformation) + " | display_ancho=" + SafeStr(result.displayWidth) + " | display_alto=" + SafeStr(result.displayHeight) + " | SAR=" + SafeStr(result.sarWidth) + ":" + SafeStr(result.sarHeight) + " | SAR_explicito=" + SafeStr(result.sarPresent) + " | DAR=" + SafeStr(result.dar) + " | clasificación=" + SafeStr(result.classification) + " | motivoMPEG=" + SafeStr(result.mpegReason)
end function

sub LocalLiveSpsLog(line as String)
    PraxiAppendTvLogEntry(line)
    PraxiLogWrite("[Praxi][TV Local] " + line)
end sub

sub LocalLiveSpsAttemptNoStart(ctx as Dynamic, origin as String, reason as String)
    if ctx = invalid or m.localLiveSegmentAspectAttemptNoStartLogged then return
    m.localLiveSegmentAspectAttemptNoStartLogged = true
    m.localLiveSegmentAspectLastNoStartReason = reason
    line = "SONDEO SEGMENTO SPS NO INICIADO | " + LocalLiveAttemptContextText(ctx) + " | origen=" + origin + " | codecDeclarado=" + SafeStr(ctx.declaredCodec) + " | codecDetectado=desconocido | contenedor=desconocido | extensión=-- | segType=desconocido | HTTP=0 | bytes=0 | firma=-- | SPS=false | ancho=0 | alto=0 | SAR=1:1 | SAR_explicito=false | DAR=0 | motivo=" + reason
    LocalLiveSpsLog(line)
end sub

sub LocalLiveProbeNoStart(segmentContext as Dynamic, reason as String)
    if segmentContext = invalid then return
    attemptContext = segmentContext.attemptContext
    key = LocalLiveAttemptContextKey(attemptContext) + "|" + segmentContext.origin + "|" + segmentContext.segmentLabel + "|" + reason
    if reason = "decision_de_aspecto_ya_confirmada" or reason = "limite_3_segmentos_por_intento"
        key = LocalLiveAttemptContextKey(attemptContext) + "|" + reason
    end if
    if m.localLiveSegmentAspectNoStartSeen.DoesExist(key) then return
    m.localLiveSegmentAspectNoStartSeen[key] = true
    m.localLiveSegmentAspectLastNoStartReason = reason
    line = "SONDEO SEGMENTO SPS NO INICIADO | " + LocalLiveAttemptContextText(attemptContext) + " | origen=" + segmentContext.origin + " | segmento=" + segmentContext.segmentLabel + " | " + LocalLiveProbePendingFields(segmentContext) + " | motivo=" + reason
    LocalLiveSpsLog(line)
end sub


sub LocalLiveDiscardQueuedSegmentAspectProbes(reason as String)
    if m.localLiveSegmentAspectQueue = invalid or m.localLiveSegmentAspectQueue.Count() = 0 then return
    for each queuedContext in m.localLiveSegmentAspectQueue
        LocalLiveSpsLog("SONDEO SEGMENTO SPS DESCARTADO | " + LocalLiveAttemptContextText(queuedContext.attemptContext) + " | origen=" + queuedContext.origin + " | segmento=" + queuedContext.segmentLabel + " | " + LocalLiveProbePendingFields(queuedContext) + " | motivo=" + reason)
    end for
    m.localLiveSegmentAspectQueue = []
end sub

sub CancelLocalLiveSegmentAspectTask(reason as String)
    if m.localLiveSegmentAspectTask <> invalid and m.localLiveSegmentAspectTask.cancelRequested <> true
        ctx = m.localLiveSegmentAspectTaskContext
        if ctx <> invalid
            ctx.cancelRequested = true
            m.localLiveSegmentAspectTask.cancelReason = reason
            LocalLiveSpsLog("SONDEO SEGMENTO SPS CANCELACION SOLICITADA | " + LocalLiveAttemptContextText(ctx.attemptContext) + " | origen=" + ctx.origin + " | segmento=" + ctx.segmentLabel + " | " + LocalLiveProbePendingFields(ctx) + " | motivo=" + reason)
        end if
        m.localLiveSegmentAspectTask.cancelRequested = true
    end if
    if m.localLiveSegmentAspectQueue <> invalid
        for each queuedContext in m.localLiveSegmentAspectQueue
            LocalLiveSpsLog("SONDEO SEGMENTO SPS DESCARTADO | " + LocalLiveAttemptContextText(queuedContext.attemptContext) + " | origen=" + queuedContext.origin + " | segmento=" + queuedContext.segmentLabel + " | " + LocalLiveProbePendingFields(queuedContext) + " | motivo=" + reason)
        end for
    end if
    m.localLiveSegmentAspectQueue = []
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
    extension = "--"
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
    return { extension: extension }
end function

function LocalLivePlaybackHeaders(index as Integer) as Object
    requestHeaders = {}
    sourceHeaders = {}
    if m.localLiveHeaders <> invalid and index >= 0 and index < m.localLiveHeaders.Count()
        if type(m.localLiveHeaders[index]) = "roAssociativeArray" then sourceHeaders = m.localLiveHeaders[index]
    end if
    for each rawName in sourceHeaders
        key = LCase(SafeStr(rawName).Trim())
        rawValue = sourceHeaders[rawName]
        if Type(rawValue) <> "String" and Type(rawValue) <> "roString" then continue for
        value = rawValue
        if value.Trim() = "" or Len(value) > 2048 then continue for
        if Instr(1, value, Chr(10)) > 0 or Instr(1, value, Chr(13)) > 0 then continue for
        if key = "user-agent" or key = "http-user-agent"
            requestHeaders["User-Agent"] = value
        else if key = "referer" or key = "referrer" or key = "http-referrer" or key = "http-referer"
            requestHeaders["Referer"] = value
        end if
    end for
    return requestHeaders
end function

function LocalLiveSegmentAspectRequestHeaders(index as Integer) as Object
    sourceHeaders = LocalLivePlaybackHeaders(index)
    requestHeaders = {}
    userAgent = ""
    originalCount = sourceHeaders.Count()
    for each headerName in sourceHeaders
        key = SafeStr(headerName).Trim()
        value = SafeStr(sourceHeaders[headerName])
        if LCase(key) = "user-agent"
            userAgent = value
        else if LCase(key) = "referer"
            requestHeaders["Referer"] = value
        end if
    end for
    if userAgent = "" then userAgent = LocalLiveBrowserUserAgent()
    return { headers: requestHeaders, userAgent: userAgent }
end function

function LocalLiveSegmentAspectContextCurrent(ctx as Dynamic) as Boolean
    if ctx = invalid or ctx.attemptContext = invalid then return false
    if not LocalLiveAttemptContextCurrent(ctx.attemptContext) then return false
    if ctx.cancelRequested = true then return false
    return true
end function

sub LocalLiveQueueSegmentAspectProbe(ctx as Object)
    if ctx = invalid then return
    if not LocalLiveAttemptContextCurrent(ctx.attemptContext)
        LocalLiveProbeNoStart(ctx, "contexto_obsoleto")
        return
    end if
    if ctx.segmentUrl = ""
        noUrlKey = LocalLiveAttemptContextKey(ctx.attemptContext) + "|" + ctx.origin + "|" + ctx.segmentLabel
        if not m.localLiveSegmentAspectNoUrlSeen.DoesExist(noUrlKey)
            m.localLiveSegmentAspectNoUrlSeen[noUrlKey] = true
            LocalLiveProbeNoStart(ctx, "sin_seg_url")
        end if
        return
    end if
    if ctx.segmentType <> "video" and ctx.segmentType <> "mux"
        LocalLiveProbeNoStart(ctx, "tipo_segmento_no_elegible")
        return
    end if
    if ctx.identityKey = ""
        LocalLiveProbeNoStart(ctx, "identidad_segmento_incompleta")
        return
    end if
    if m.localLiveAspectDecision
        LocalLiveProbeNoStart(ctx, "decision_de_aspecto_ya_confirmada")
        return
    end if
    if m.localLiveSegmentAspectSeen.DoesExist(ctx.identityKey)
        LocalLiveProbeNoStart(ctx, "segmento_duplicado")
        return
    end if
    if m.localLiveSegmentAspectCandidateCount >= 6
        LocalLiveProbeNoStart(ctx, "limite_6_candidatos_por_intento")
        return
    end if
    m.localLiveSegmentAspectSeen[ctx.identityKey] = true
    m.localLiveSegmentAspectCandidateCount = m.localLiveSegmentAspectCandidateCount + 1
    if m.localLiveSegmentAspectTask <> invalid
        m.localLiveSegmentAspectQueue.Push(ctx)
        LocalLiveSpsLog("SONDEO SEGMENTO SPS ENCOLADO | " + LocalLiveAttemptContextText(ctx.attemptContext) + " | origen=" + ctx.origin + " | segmento=" + ctx.segmentLabel + " | " + LocalLiveProbePendingFields(ctx) + " | candidato=" + m.localLiveSegmentAspectCandidateCount.ToStr() + "/6 | cupo_util=" + m.localLiveSegmentAspectProbeCount.ToStr() + "/3")
        return
    end if
    LocalLiveStartSegmentAspectProbe(ctx)
end sub

sub LocalLiveStartNextSegmentAspectProbe()
    if m.localLiveSegmentAspectTask <> invalid then return
    while m.localLiveSegmentAspectQueue <> invalid and m.localLiveSegmentAspectQueue.Count() > 0
        ctx = m.localLiveSegmentAspectQueue[0]
        remaining = []
        if m.localLiveSegmentAspectQueue.Count() > 1
            for i = 1 to m.localLiveSegmentAspectQueue.Count() - 1
                remaining.Push(m.localLiveSegmentAspectQueue[i])
            end for
        end if
        m.localLiveSegmentAspectQueue = remaining
        if LocalLiveSegmentAspectContextCurrent(ctx)
            LocalLiveStartSegmentAspectProbe(ctx)
            if m.localLiveSegmentAspectTask <> invalid then return
        else
            LocalLiveSpsLog("SONDEO SEGMENTO SPS DESCARTADO | " + LocalLiveAttemptContextText(ctx.attemptContext) + " | origen=" + ctx.origin + " | segmento=" + ctx.segmentLabel + " | " + LocalLiveProbePendingFields(ctx) + " | motivo=cola_obsoleta")
        end if
    end while
end sub

sub LocalLiveStartSegmentAspectProbe(ctx as Object)
    if m.localLiveAspectDecision
        LocalLiveProbeNoStart(ctx, "decision_de_aspecto_ya_confirmada")
        return
    end if
    if m.localLiveSegmentAspectProbeCount >= 3
        LocalLiveProbeNoStart(ctx, "limite_3_segmentos_utiles_por_intento")
        return
    end if
    if not LocalLiveSegmentAspectContextCurrent(ctx)
        LocalLiveProbeNoStart(ctx, "contexto_obsoleto_antes_de_inicio")
        return
    end if
    playlistUrl = ctx.attemptContext.alternativeUrl
    resolvedUrl = LocalLiveResolveSegmentUrl(ctx.segmentUrl, playlistUrl)
    if resolvedUrl = ""
        LocalLiveProbeNoStart(ctx, "url_segmento_no_resoluble")
        return
    end if
    urlInfo = LocalLiveSegmentAspectUrlInfo(resolvedUrl)
    request = LocalLiveSegmentAspectRequestHeaders(ctx.attemptContext.optionIndex)
    task = CreateObject("roSGNode", "LiveSegmentAspectTask")
    if task = invalid
        LocalLiveProbeNoStart(ctx, "task_no_disponible")
        return
    end if
    ctx.extension = urlInfo.extension
    ctx.declaredCodec = ctx.attemptContext.declaredCodec
    m.localLiveSegmentAspectProbeCount = m.localLiveSegmentAspectProbeCount + 1
    m.localLiveSegmentAspectTask = task
    m.localLiveSegmentAspectTaskContext = ctx
    m.localLiveSegmentAspectTaskResultHandled = false
    task.ObserveField("result", "OnLocalLiveSegmentAspectResult")
    task.ObserveField("state", "OnLocalLiveSegmentAspectTaskState")
    task.segmentUrl = resolvedUrl
    task.headers = request.headers
    task.userAgent = request.userAgent
    task.generation = ctx.attemptContext.generation
    task.alternativeIndex = ctx.attemptContext.optionIndex
    task.attempt = ctx.attemptContext.attempt
    task.segmentExtension = ctx.extension
    task.segmentType = ctx.segmentType
    task.declaredCodec = ctx.declaredCodec
    task.segmentIdentity = ctx.segmentLabel
    task.cancelRequested = false
    task.cancelReason = "solicitud_externa"
    line = "SONDEO SEGMENTO SPS INICIO | " + LocalLiveAttemptContextText(ctx.attemptContext) + " | origen=" + ctx.origin + " | segmento=" + ctx.segmentLabel + " | " + LocalLiveProbePendingFields(ctx) + " | candidato=" + m.localLiveSegmentAspectCandidateCount.ToStr() + "/6 | cupo_util=" + m.localLiveSegmentAspectProbeCount.ToStr() + "/3 | timeout=8000ms"
    LocalLiveSpsLog(line)
    task.control = "RUN"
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
        result = { ok: false, cancelled: false, container: "desconocido", codec: "desconocido", declaredCodec: task.declaredCodec, segmentExtension: task.segmentExtension, segmentType: task.segmentType, segmentIdentity: task.segmentIdentity, signature: "--", spsFound: false, headerVideo: false, aspectRatioInformation: 0, displayWidth: 0, displayHeight: 0, classification: "desconocida", mpegReason: "", sarPresent: false, width: 0, height: 0, sarWidth: 1, sarHeight: 1, dar: 0.0, httpCode: 0, httpFirstCode: 0, httpRetryCode: 0, retried: false, bytesRead: 0, reason: "task_sin_resultado", generation: task.generation, alternativeIndex: task.alternativeIndex, attempt: task.attempt, elapsedMs: 0 }
    end if
    LocalLiveHandleSegmentAspectResult(task, result)
end sub

sub LocalLiveHandleSegmentAspectResult(task as Object, result as Dynamic)
    if m.localLiveSegmentAspectTask = invalid or not task.isSameNode(m.localLiveSegmentAspectTask) then return
    ctx = m.localLiveSegmentAspectTaskContext
    if ctx = invalid then ctx = { attemptContext: invalid, origin: "desconocido", segmentLabel: "--", cancelRequested: true, extension: "--", segmentType: "desconocido" }
    m.localLiveSegmentAspectTaskResultHandled = true
    if result = invalid
        result = { ok: false, cancelled: false, container: "desconocido", codec: "desconocido", declaredCodec: task.declaredCodec, segmentExtension: task.segmentExtension, segmentType: task.segmentType, segmentIdentity: task.segmentIdentity, signature: "--", spsFound: false, headerVideo: false, aspectRatioInformation: 0, displayWidth: 0, displayHeight: 0, classification: "desconocida", mpegReason: "", sarPresent: false, width: 0, height: 0, sarWidth: 1, sarHeight: 1, dar: 0.0, httpCode: 0, httpFirstCode: 0, httpRetryCode: 0, retried: false, bytesRead: 0, reason: "resultado_invalido", generation: task.generation, alternativeIndex: task.alternativeIndex, attempt: task.attempt, elapsedMs: 0 }
    end if
    attemptContext = invalid
    if ctx <> invalid then attemptContext = ctx.attemptContext
    current = LocalLiveSegmentAspectContextCurrent(ctx)
    if task.cancelRequested = true then current = false
    classification = "desconocida"
    if result.cancelled = true or task.cancelRequested = true
        classification = "cancelada"
    else if result.ok = true and result.spsFound = true and result.sarPresent = true and result.dar > 0
        if result.dar < 1.60
            classification = "estrecha"
        else if result.dar <= 2.40
            classification = "panoramica"
        else
            classification = "DAR_fuera_intervalo"
        end if
    else if result.ok = true and result.codec = "mpeg2" and result.headerVideo = true and result.sarPresent = true and result.dar > 0
        if result.dar < 1.60
            classification = "estrecha"
        else if result.dar <= 2.40
            classification = "panoramica"
        else
            classification = "DAR_fuera_intervalo"
        end if
    end if
    m.localLiveSegmentAspectLastResultReason = SafeStr(result.reason)
    line = "SONDEO SEGMENTO SPS FIN | " + LocalLiveAttemptContextText(attemptContext) + " | origen=" + SafeStr(ctx.origin) + " | segType=" + SafeStr(result.segmentType) + " | segmento=" + SafeStr(result.segmentIdentity) + " | extensión=" + SafeStr(result.segmentExtension) + " | contenedor=" + SafeStr(result.container) + " | codecDeclarado=" + SafeStr(result.declaredCodec) + " | codecDetectado=" + SafeStr(result.codec) + " | HTTP=" + SafeStr(result.httpCode) + " | HTTP1=" + SafeStr(result.httpFirstCode) + " | HTTP2=" + SafeStr(result.httpRetryCode) + " | bytes=" + SafeStr(result.bytesRead) + " | firma=" + SafeStr(result.signature) + " | SPS=" + SafeStr(result.spsFound) + " | encabezadoVideo=" + SafeStr(result.headerVideo) + " | ancho=" + SafeStr(result.width) + " | alto=" + SafeStr(result.height) + " | aspect_ratio_information=" + SafeStr(result.aspectRatioInformation) + " | display_ancho=" + SafeStr(result.displayWidth) + " | display_alto=" + SafeStr(result.displayHeight) + " | SAR=" + SafeStr(result.sarWidth) + ":" + SafeStr(result.sarHeight) + " | SAR_explicito=" + SafeStr(result.sarPresent) + " | DAR=" + SafeStr(result.dar) + " | clasificación=" + classification + " | ms=" + SafeStr(result.elapsedMs) + " | reintento=" + SafeStr(result.retried) + " | motivo=" + SafeStr(result.reason)
    LocalLiveSpsLog(line)
    if result.reason = "segmento_demasiado_corto"
        if m.localLiveSegmentAspectProbeCount > 0 then m.localLiveSegmentAspectProbeCount = m.localLiveSegmentAspectProbeCount - 1
        LocalLiveSpsLog("SONDEO SEGMENTO SPS CANDIDATO CORTO | " + LocalLiveAttemptContextText(attemptContext) + " | origen=" + SafeStr(ctx.origin) + " | segmento=" + SafeStr(ctx.segmentLabel) + " | bytes=" + SafeStr(result.bytesRead) + " | firma=" + SafeStr(result.signature) + " | cupo_util=liberado | contador=" + m.localLiveSegmentAspectProbeCount.ToStr() + "/3 | candidatos=" + m.localLiveSegmentAspectCandidateCount.ToStr() + "/6 | motivo=segmento_demasiado_corto")
    end if
    if result.cancelled = true or task.cancelRequested = true
        LocalLiveSpsLog("SONDEO SEGMENTO SPS CANCELACION COMPLETADA | " + LocalLiveAttemptContextText(attemptContext) + " | origen=" + SafeStr(ctx.origin) + " | segmento=" + SafeStr(ctx.segmentLabel) + " | " + LocalLiveProbeResultFields(result) + " | motivo=" + SafeStr(result.reason))
    end if
    m.localLiveSegmentAspectTask = invalid
    m.localLiveSegmentAspectTaskContext = invalid
    m.localLiveSegmentAspectTaskResultHandled = false
    if not current
        LocalLiveSpsLog("SONDEO SEGMENTO SPS DESCARTADO | " + LocalLiveAttemptContextText(attemptContext) + " | origen=" + SafeStr(ctx.origin) + " | segmento=" + SafeStr(ctx.segmentLabel) + " | " + LocalLiveProbeResultFields(result) + " | motivo=contexto_de_reproduccion_no_vigente")
    else if m.localLiveAspectDecision
        LocalLiveSpsLog("SONDEO SEGMENTO SPS DESCARTADO | " + LocalLiveAttemptContextText(attemptContext) + " | origen=" + SafeStr(ctx.origin) + " | segmento=" + SafeStr(ctx.segmentLabel) + " | " + LocalLiveProbeResultFields(result) + " | motivo=decision_de_aspecto_ya_confirmada")
    else if result.cancelled = true
        if m.localLiveAspectTimerExpiredPending and m.localLiveSegmentAspectQueue.Count() = 0
            m.localLiveAspectTimedOut = true
            m.localLiveAspectTimerExpiredPending = false
            LocalLiveAspectRevealUnknown("sondeo_cancelado", attemptContext)
        end if
    else if classification = "estrecha"
        m.localLiveAspectStateByIndex[attemptContext.optionIndex.ToStr()] = "narrow"
        aspectOrigin = "segmento_sps"
        if result.codec = "mpeg2" then aspectOrigin = "segmento_mpeg2"
        LocalLiveAspectCheck(result.width, result.height, result.dar, result.sarWidth, result.sarHeight, true, aspectOrigin, attemptContext)
    else if classification = "panoramica"
        m.localLiveAspectStateByIndex[attemptContext.optionIndex.ToStr()] = "panoramic"
        aspectOrigin = "segmento_sps"
        if result.codec = "mpeg2" then aspectOrigin = "segmento_mpeg2"
        LocalLiveAspectCheck(result.width, result.height, result.dar, result.sarWidth, result.sarHeight, true, aspectOrigin, attemptContext)
    else if classification = "DAR_fuera_intervalo"
        aspectOrigin = "segmento_sps"
        if result.codec = "mpeg2" then aspectOrigin = "segmento_mpeg2"
        LocalLiveAspectCheck(result.width, result.height, result.dar, result.sarWidth, result.sarHeight, true, aspectOrigin, attemptContext)
    else
        m.localLiveAspectLastKind = "unknown"
    end if
    if m.localLiveSegmentAspectQueue.Count() > 0
        LocalLiveStartNextSegmentAspectProbe()
        return
    end if
    if current and not m.localLiveAspectDecision
        if m.localLiveAspectTimerExpiredPending or m.localLiveSegmentAspectProbeCount >= 3 or m.localLiveSegmentAspectCandidateCount >= 6
            unknownReason = LocalLiveAspectUnknownReason(result)
            m.localLiveAspectTimedOut = true
            m.localLiveAspectTimerExpiredPending = false
            LocalLiveAspectRevealUnknown(unknownReason, attemptContext)
        end if
    end if
end sub

function LocalLiveAspectUnknownReason(result as Dynamic) as String
    reason = "resultado_sin_dar_clasificable"
    if result <> invalid
        reason = SafeStr(result.reason)
        if reason = "" or reason = "ok"
            if result.spsFound = true and result.sarPresent <> true
                reason = "sps_sin_sar_explicito"
            else
                reason = "resultado_sin_dar_clasificable"
            end if
        end if
    end if
    if m.localLiveSegmentAspectProbeCount >= 3
        reason = "limite_3_segmentos_utiles;ultimo_resultado=" + reason
    else if m.localLiveSegmentAspectCandidateCount >= 6
        reason = "limite_6_candidatos;ultimo_resultado=" + reason
    end if
    if m.localLiveAspectTimerExpiredPending then reason = "temporizador_vencido_con_sondeo_pendiente;resultado=" + reason
    return reason
end function

function LocalLiveAspectNoStartReason() as String
    if m.localLiveSegmentAspectLastNoStartReason <> "" then return m.localLiveSegmentAspectLastNoStartReason
    if m.localLiveSegmentAspectProbeCount >= 3 then return "limite_3_segmentos_utiles"
    if m.localLiveSegmentAspectCandidateCount >= 6 then return "limite_6_candidatos"
    if m.localLiveSegmentAspectLastResultReason <> "" then return m.localLiveSegmentAspectLastResultReason
    if m.localLiveSegmentAspectAttemptHadEvent <> true then return "sin_evento_segmento"
    return "sondeo_no_iniciado"
end function

sub LocalLiveAspectRevealUnknown(reason as String, ctx as Dynamic)
    if ctx = invalid then ctx = m.localLiveAttemptContext
    if not LocalLiveAttemptContextCurrent(ctx) then return
    if m.localLiveSegmentAspectProbeCount = 0 and m.localLiveSegmentAspectLastNoStartReason = "" and m.localLiveSegmentAspectAttemptNoStartLogged <> true
        LocalLiveSpsAttemptNoStart(ctx, "temporizador", reason)
    end if
    if not m.localLiveAspectUnknownLogged
        LocalLiveAspectLog("desconocida", m.localLiveAspectLastWidth, m.localLiveAspectLastHeight, 0.0, reason, "temporizador", ctx, false, 1, 1)
        m.localLiveAspectUnknownLogged = true
    end if
    m.localLiveAspectUnknownRevealed = true
    StopLocalLiveAspectTimer()
    LocalLiveLogOptionChange(ctx, ctx.reason)
    LocalLiveAspectReveal()
end sub


sub CancelLocalLiveAspectProbe()
    if m.localLiveAspectProbeTask <> invalid
        ctx = m.localLiveAspectProbeContext
        if ctx <> invalid
            PraxiAppendTvLogEntry("SONDEO LISTA TV CANCELACION | " + LocalLiveAttemptContextText(ctx) + " | motivo=nueva_seleccion")
        end if
        m.localLiveAspectProbeTask.control = "STOP"
    end if
    m.localLiveAspectProbeTask = invalid
    m.localLiveAspectProbeGeneration = -1
    m.localLiveAspectProbeIndex = -1
    m.localLiveAspectProbePending = false
    m.localLiveAspectProbeContext = invalid
end sub

sub StopLocalLiveAspectTimer()
    if m.localLiveAspectTimer <> invalid then m.localLiveAspectTimer.control = "stop"
    m.localLiveAspectTimerStarted = false
    m.localLiveAspectTimerExpiredPending = false
    m.localLiveAspectTimerGeneration = -1
    m.localLiveAspectTimerAttempt = -1
    m.localLiveAspectTimerContext = invalid
end sub



sub StartLocalLiveAspectProbe(index as Integer, selectionType = "automatico" as String, reason = "imagen_estrecha" as String)
    if not m.localLiveActive or m.localLiveUrls = invalid then return
    if index < 0 or index >= m.localLiveUrls.Count() then return
    CancelLocalLiveSegmentAspectTask("nueva_opcion")
    if m.localLiveAttemptContext <> invalid then LocalLiveSegmentDiagLog(m.localLiveAttemptContext)
    m.localLiveAttemptContext = invalid
    LocalLiveSegmentDiagReset()
    m.localLiveSegmentGeneration = -1
    m.localLiveSegmentAttempt = -1
    CancelLocalLiveAspectProbe()
    StopLocalLiveAspectTimer()
    m.localLiveAspectCoverActive = true
    m.video.opacity = 0.0
    m.video.visible = false
    m.video.control = "stop"
    m.video.content = invalid
    m.spinner.visible = true
    m.localLiveAspectProbeIndex = index
    m.localLiveAspectProbeGeneration = m.liveGen
    ctx = LocalLiveCaptureAttemptContext(index, selectionType, reason, m.localLiveAttempt + 1)
    m.localLiveAspectProbeContext = ctx
    task = CreateObject("roSGNode", "LiveChannelProbeTask")
    if task = invalid
        PraxiAppendTvLogEntry("SONDEO LISTA TV NO INICIADO | " + LocalLiveAttemptContextText(ctx) + " | motivo=task_no_disponible")
        PlayLocalLiveUrlAt(index, selectionType, reason, ctx)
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
    task.aspectPolicy = true
    task.seq = "ASPECT_PREFLIGHT"
    task.generation = ctx.generation
    task.control = "RUN"
end sub

sub OnLocalLiveAspectProbeResult(event as Object)
    task = event.GetRoSGNode()
    if task = invalid or m.localLiveAspectProbeTask = invalid then return
    if not task.isSameNode(m.localLiveAspectProbeTask) then return
    ctx = m.localLiveAspectProbeContext
    result = event.GetData()
    state = "unknown"
    width = 0
    height = 0
    variantCount = 0
    resolutions = "--"
    httpStatus = "sin_respuesta"
    aspectReason = "sin_resolucion"
    declaredCodec = "no_declarado"
    truncated = false
    if result <> invalid and type(result) = "roAssociativeArray"
        key = ""
        if ctx <> invalid then key = ctx.optionIndex.ToStr()
        if result.aspectStateByIndex <> invalid and key <> ""
            if result.aspectStateByIndex.DoesExist(key) then state = SafeStr(result.aspectStateByIndex[key])
            if result.aspectWidthByIndex <> invalid and result.aspectWidthByIndex.DoesExist(key) then width = result.aspectWidthByIndex[key]
            if result.aspectHeightByIndex <> invalid and result.aspectHeightByIndex.DoesExist(key) then height = result.aspectHeightByIndex[key]
            if result.aspectVariantCountByIndex <> invalid and result.aspectVariantCountByIndex.DoesExist(key) then variantCount = result.aspectVariantCountByIndex[key]
            if result.aspectResolutionsByIndex <> invalid and result.aspectResolutionsByIndex.DoesExist(key) then resolutions = SafeStr(result.aspectResolutionsByIndex[key])
            if result.aspectHttpByIndex <> invalid and result.aspectHttpByIndex.DoesExist(key) then httpStatus = SafeStr(result.aspectHttpByIndex[key])
            if result.aspectTruncatedByIndex <> invalid and result.aspectTruncatedByIndex.DoesExist(key) then truncated = (result.aspectTruncatedByIndex[key] = true)
            if result.aspectReasonByIndex <> invalid and result.aspectReasonByIndex.DoesExist(key) then aspectReason = SafeStr(result.aspectReasonByIndex[key])
            if result.aspectCodecByIndex <> invalid and result.aspectCodecByIndex.DoesExist(key)
                if m.localLiveDeclaredCodecByIndex = invalid then m.localLiveDeclaredCodecByIndex = {}
                m.localLiveDeclaredCodecByIndex[key] = SafeStr(result.aspectCodecByIndex[key])
                declaredCodec = SafeStr(result.aspectCodecByIndex[key])
            end if
        end if
    end if
    line = "SONDEO LISTA TV FIN | " + LocalLiveAttemptContextText(ctx) + " | variantes=" + variantCount.ToStr() + " | resoluciones=" + resolutions + " | clasificación=" + state + " | HTTP=" + httpStatus + " | codecDeclarado=" + declaredCodec + " | motivo=" + aspectReason
    if truncated then line = line + " | manifiesto=truncado"
    PraxiAppendTvLogEntry(line)
    m.localLiveAspectProbeTask = invalid
    m.localLiveAspectProbeGeneration = -1
    m.localLiveAspectProbeIndex = -1
    m.localLiveAspectProbePending = false
    m.localLiveAspectProbeContext = invalid
    if ctx = invalid or ctx.generation <> m.liveGen or ctx.channelCode <> LocalLiveSafeChannelCode(SafeStr(m.top.channelCode)) or ctx.attempt <> m.localLiveAttempt + 1
        PraxiAppendTvLogEntry("SONDEO LISTA TV DESCARTADO | " + LocalLiveAttemptContextText(ctx) + " | motivo=contexto_de_seleccion_obsoleto")
        return
    end if
    PlayLocalLiveUrlAt(ctx.optionIndex, ctx.selectionType, ctx.reason, ctx)
end sub



sub LocalLiveAspectLog(decision as String, width as Float, height as Float, ratio as Float, detail as String, origin as String, ctx as Dynamic, sarPresent as Boolean, sarWidth as Integer, sarHeight as Integer)
    if ctx = invalid then ctx = m.localLiveAttemptContext
    if ctx = invalid then return
    widthText = "0"
    heightText = "0"
    if width > 0 then widthText = Int(width).ToStr()
    if height > 0 then heightText = Int(height).ToStr()
    ratioText = "desconocida"
    if ratio > 0 then ratioText = ratio.ToStr()
    line = "ASPECTO TV | " + LocalLiveAttemptContextText(ctx) + " | ancho=" + widthText + " | alto=" + heightText + " | DAR=" + ratioText + " | decisión=" + decision + " | origen=" + origin
    if sarPresent then line = line + " | SAR=" + sarWidth.ToStr() + ":" + sarHeight.ToStr()
    if detail <> "" then line = line + " | detalle=" + detail
    PraxiAppendTvLogEntry(line)
    PraxiLogWrite("[Praxi][TV Local] " + line)
end sub

sub LocalLiveAspectReveal()
    if m.localLiveAspectDecision then ApplyLocalLiveAspectGeometry()
    if m.localLiveAspectCoverActive
        m.localLiveAspectCoverActive = false
        m.video.visible = true
        m.video.opacity = 1.0
        m.spinner.visible = false
    end if
end sub

sub OnLocalLiveVideoStateChanged(event as Object)
    state = SafeStr(event.GetData())
    ctx = m.localLiveAttemptContext
    if not LocalLiveAttemptContextCurrent(ctx) then return
    if state <> "playing" then return
    LocalLiveStartWatchdogStop()
    m.localLiveSegmentGeneration = ctx.generation
    m.localLiveSegmentAttempt = ctx.attempt
    if not m.localLiveAspectCoverActive or m.localLiveAspectDecision then return
    if m.localLiveAspectTimerStarted then return
    if m.localLiveAspectTimer = invalid
        m.localLiveAspectTimedOut = true
        LocalLiveAspectRevealUnknown("temporizador_no_disponible", ctx)
        return
    end if
    m.localLiveAspectTimer.duration = 6
    m.localLiveAspectTimer.repeat = false
    m.localLiveAspectTimerGeneration = ctx.generation
    m.localLiveAspectTimerAttempt = ctx.attempt
    m.localLiveAspectTimerContext = ctx
    m.localLiveAspectTimerStarted = true
    m.spinner.visible = true
    m.localLiveAspectTimer.control = "start"
end sub

sub OnLocalLiveAspectTimeout(event as Object)
    timer = event.GetRoSGNode()
    if timer = invalid or m.localLiveAspectTimer = invalid then return
    if not timer.isSameNode(m.localLiveAspectTimer) then return
    ctx = m.localLiveAspectTimerContext
    if not LocalLiveAttemptContextCurrent(ctx) then return
    if m.localLiveAspectTimerGeneration <> ctx.generation or m.localLiveAspectTimerAttempt <> ctx.attempt then return
    if not m.localLiveAspectCoverActive or m.localLiveAspectDecision then return
    m.localLiveAspectTimerStarted = false
    if m.localLiveSegmentAspectTask <> invalid or m.localLiveSegmentAspectQueue.Count() > 0
        m.localLiveAspectTimerExpiredPending = true
        LocalLiveSpsLog("SONDEO SEGMENTO SPS TEMPORIZADOR VENCIDO | " + LocalLiveAttemptContextText(ctx) + " | tarea_activa=" + Tern(m.localLiveSegmentAspectTask <> invalid, "si", "no") + " | segmentos_en_cola=" + m.localLiveSegmentAspectQueue.Count().ToStr() + " | motivo=temporizador_vencido_con_sondeo_pendiente;clasificacion_provisional")
        LocalLiveSpsLog("ASPECTO TV PROVISIONAL | " + LocalLiveAttemptContextText(ctx) + " | motivo=sondeo_en_curso;clasificacion_desconocida_no_final;se_conserva_aplicacion_tardia")
        return
    end if
    m.localLiveAspectTimedOut = true
    m.localLiveAspectTimerExpiredPending = false
    LocalLiveAspectRevealUnknown(LocalLiveAspectNoStartReason(), ctx)
end sub





sub PlayLocalLiveUrlAt(index as Integer, selectionType = "automatico" as String, reason = "imagen_estrecha" as String, selectionContext = invalid as Dynamic)
    if m.localLiveUrls = invalid or index < 0 or index >= m.localLiveUrls.Count() then return
    LocalLiveStartWatchdogStop()
    CancelLocalLiveSegmentAspectTask("nuevo_intento")
    if m.localLiveAttemptContext <> invalid then LocalLiveSegmentDiagLog(m.localLiveAttemptContext)
    LivePreviewProgressStop()
    StopLocalLiveAspectTimer()
    m.localLiveIndex = index
    m.localLiveAspectCoverActive = true
    m.localLiveAspectTimedOut = false
    m.localLiveAspectUnknownRevealed = false
    m.localLiveAspectUnknownLogged = false
    m.localLiveAspectLastKind = "unknown"
    m.localLiveAspectLastWidth = 0
    m.localLiveAspectLastHeight = 0
    m.localLiveAspectLastRatio = 0.0
    m.localLiveLastDownloadedSequence = ""
    m.localLiveAttempt = m.localLiveAttempt + 1
    if selectionContext = invalid or selectionContext.attempt <> m.localLiveAttempt
        selectionContext = LocalLiveCaptureAttemptContext(index, selectionType, reason, m.localLiveAttempt)
    end if
    selectionType = selectionContext.selectionType
    reason = selectionContext.reason
    selectionContext = LocalLiveCaptureAttemptContext(index, selectionType, reason, m.localLiveAttempt)
    m.localLiveAttemptContext = selectionContext
    m.localLiveAspectProbeContext = invalid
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
    m.localLiveAspectTimerStarted = false
    m.localLiveAspectTimerExpiredPending = false
    m.localLiveAspectTimerContext = invalid
    m.localLiveAspectLastSarWidth = 1
    m.localLiveAspectLastSarHeight = 1
    m.localLiveAspectLastSarPresent = false
    ApplyLocalLiveAspectGeometry()
    m.localLiveSegmentGeneration = selectionContext.generation
    m.localLiveSegmentAttempt = selectionContext.attempt
    m.localLiveSegmentAspectQueue = []
    m.localLiveSegmentAspectSeen = {}
    m.localLiveSegmentAspectNoUrlSeen = {}
    m.localLiveSegmentAspectNoStartSeen = {}
    m.localLiveSegmentAspectProbeCount = 0
    m.localLiveSegmentAspectCandidateCount = 0
    m.localLiveSegmentAspectLastNoStartReason = ""
    m.localLiveSegmentAspectLastResultReason = ""
    m.localLiveSegmentAspectAttemptHadEvent = false
    m.localLiveSegmentAspectAttemptNoStartLogged = false
    m.localLiveSegmentDiag = { streamingCount: 0, streamingWidth: 0, streamingHeight: 0, streamingSegType: -1, downloadedCount: 0, downloadedWidth: 0, downloadedHeight: 0, downloadedSegType: -1 }
    m.localLiveSegmentDiagLogged = false
    m.localLiveMetricsUrl = SafeStr(m.localLiveUrls[index]).Trim()
    m.localLiveUnderrunActive = false
    m.top.localLivePlaybackMetrics = invalid
    m.liveAudioDiagPending = true
    m.top.lastErrorCode = 0
    m.top.lastErrorMessage = ""
    m.top.lastErrorDetail = ""
    if selectionContext.reason = "recuperacion" or selectionContext.reason = "error" or selectionContext.reason = "sin_playing"
        LocalLiveLogOptionChange(selectionContext, selectionContext.reason)
    end if
    url = SafeStr(m.localLiveUrls[index]).Trim()
    if not (Left(LCase(url), 7) = "http://" or Left(LCase(url), 8) = "https://")
        LocalLiveLogOptionChange(selectionContext, "error")
        return
    end if
    LiveStallDisarm()
    LiveTvControllerWatchdog("stop", "stall", 0, selectionContext.generation, "")
    m.livePrebufferPending = false
    LiveTvControllerWatchdog("stop", "prebuffer", 0, selectionContext.generation, "")
    m.spinner.visible = true
    m.top.statusMessage = ""
    m.top.vodHeaders = invalid
    m.video.control = "stop"
    m.video.content = invalid
    m.video.opacity = 0.0
    agent = CreateObject("roHttpAgent")
    headers = LocalLivePlaybackHeaders(index)
    declaredHeaderCount = headers.Count()
    uaSource = "declarado"
    if declaredHeaderCount = 0
        uaSource = "navegador"
        headers["User-Agent"] = LocalLiveBrowserUserAgent()
    end if
    agent.SetHeaders(headers)
    m.video.SetHttpAgent(agent)
    m.video.enableTrickPlay = false
    m.acceptLiveVideoEvents = true
    content = CreateObject("roSGNode", "ContentNode")
    content.url = url
    content.streamFormat = "hls"
    content.title = selectionContext.channelName
    content.live = true
    content.playStart = 9999
    m.video.visible = true
    m.video.opacity = 0.0
    m.video.content = content
    deadlineArmed = LocalLiveStartWatchdogStart(selectionContext)
    vigilanceText = "excluida_preview"
    if deadlineArmed then vigilanceText = "plazo_absoluto_15s_solicitado"
    if SafeStr(selectionContext.displayMode) <> "preview" and not deadlineArmed then vigilanceText = "no_disponible"
    PraxiLogWrite("[Praxi][TV Local] " + LocalLiveAttemptContextText(selectionContext) + " | encabezados=" + declaredHeaderCount.ToStr() + " | userAgent=" + uaSource + " | modo=" + SafeStr(selectionContext.displayMode) + " | vigilancia=" + vigilanceText)
    StartLiveOrPrebuffer(true)
end sub

sub OnLocalLiveSelectAlternative(event as Object)
    if not m.localLiveActive or m.localLiveUrls = invalid then return
    requestedIndex = event.GetData()
    if requestedIndex = invalid or requestedIndex < 0 or requestedIndex >= m.localLiveUrls.Count() then return
    if requestedIndex = m.localLiveIndex then return
    LocalLiveStartWatchdogStop()
    LocalLivePublishMetrics()
    StartLocalLiveAspectProbe(requestedIndex, "manual", "usuario")
end sub

function TryNextLocalLiveUrl(reason as String, ctx as Dynamic) as Boolean
    if not LocalLiveAttemptContextCurrent(ctx) then return false
    nextIndex = ctx.optionIndex + 1
    if nextIndex >= ctx.optionCount then return false
    PlayLocalLiveUrlAt(nextIndex, "automatico", reason)
    return true
end function

sub FinishLocalLiveFailure(errorCode as Integer)
    if not m.localLiveActive then return
    LocalLiveStartWatchdogStop()
    ctx = m.localLiveAttemptContext
    if ctx <> invalid then LocalLiveSegmentDiagLog(ctx)
    LocalLiveLogOptionChange(ctx, "error")
    CancelLocalLiveSegmentAspectTask("fallo_local")
    CancelLocalLiveAspectProbe()
    StopLocalLiveAspectTimer()
    m.video.opacity = 1.0
    m.localLiveActive = false
    m.localLiveStartGeneration = -1
    if m.localLiveStartTimer <> invalid then m.localLiveStartTimer.control = "stop"
    LivePreviewProgressStop()
    LiveStallDisarm()
    m.spinner.visible = false
    m.acceptLiveVideoEvents = false
    PraxiAppendTvLogEntry("FALLO LOCAL | " + LocalLiveAttemptContextText(ctx) + " | opciones_agotadas=true | código=" + errorCode.ToStr())
    PraxiLogWrite("[Praxi][TV Local] Agotadas opciones para " + SafeStr(ctx.channelName))
    m.video.control = "stop"
    m.video.content = invalid
    m.top.localLiveExhausted = true
    m.top.stateGeneration = ctx.generation
    m.top.state = "error"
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
    ctx = m.localLiveAttemptContext
    if not LocalLiveAttemptContextCurrent(ctx) then return
    if info = invalid or type(info) <> "roAssociativeArray"
        LocalLiveSpsAttemptNoStart(ctx, "streamingSegment", "evento_segmento_no_asociativo")
        return
    end if
    m.localLiveSegmentAspectAttemptHadEvent = true
    LocalLiveSegmentDiagRecord("streamingSegment", info)
    segmentContext = LocalLiveBuildSegmentAspectContext(info, "streamingSegment", ctx)
    if segmentContext <> invalid then LocalLiveQueueSegmentAspectProbe(segmentContext)
    width = LocalLiveMetricValue(info, "width", "Width")
    height = LocalLiveMetricValue(info, "height", "Height")
    if width > 0 and height > 0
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

sub LocalLiveSegmentDiagLog(ctx as Dynamic)
    if m.localLiveSegmentDiagLogged or m.localLiveSegmentDiag = invalid or ctx = invalid then return
    m.localLiveSegmentDiagLogged = true
    streamWidth = m.localLiveSegmentDiag.streamingWidth
    streamHeight = m.localLiveSegmentDiag.streamingHeight
    downloadWidth = m.localLiveSegmentDiag.downloadedWidth
    downloadHeight = m.localLiveSegmentDiag.downloadedHeight
    streamState = "cero"
    if streamWidth > 0 and streamHeight > 0 then streamState = "con_dimensiones"
    downloadState = "cero"
    if downloadWidth > 0 and downloadHeight > 0 then downloadState = "con_dimensiones"
    line = "SEGMENTOS ASPECTO TV | " + LocalLiveAttemptContextText(ctx) + " | streamingSegment_eventos=" + m.localLiveSegmentDiag.streamingCount.ToStr() + " | primero=" + streamWidth.ToStr() + "x" + streamHeight.ToStr() + " | dimensiones=" + streamState + " | downloadedSegment_eventos=" + m.localLiveSegmentDiag.downloadedCount.ToStr() + " | primero=" + downloadWidth.ToStr() + "x" + downloadHeight.ToStr() + " | dimensiones=" + downloadState + " | streamingSegment_segType=" + m.localLiveSegmentDiag.streamingSegType.ToStr() + " | downloadedSegment_segType=" + m.localLiveSegmentDiag.downloadedSegType.ToStr()
    PraxiAppendTvLogEntry(line)
    PraxiLogWrite("[Praxi][TV Local] " + line)
end sub

sub LocalLiveSegmentDiagReset()
    m.localLiveSegmentDiag = { streamingCount: 0, streamingWidth: 0, streamingHeight: 0, streamingSegType: -1, downloadedCount: 0, downloadedWidth: 0, downloadedHeight: 0, downloadedSegType: -1 }
    m.localLiveSegmentDiagLogged = false
end sub



' Aplica SAR explícito sin reiniciar el stream ni alterar el foco.
' El Video node usa la geometría de píxel codificada (DAR/SAR); el padre recorta al viewport.
' El rectángulo visual final conserva el DAR declarado.
sub ApplyLocalLiveAspectGeometry()
    if m.video = invalid or m.videoViewport = invalid then return
    mode = SafeStr(m.top.displayMode)
    containerWidth = 1920
    containerHeight = 1080
    if mode = "preview"
        containerWidth = 966
        containerHeight = 703
    else if mode = "embedded"
        containerWidth = 1056
        containerHeight = 440
    end if
    m.videoViewport.clippingRect = [0, 0, containerWidth, containerHeight]
    sarWidth = m.localLiveAspectLastSarWidth
    sarHeight = m.localLiveAspectLastSarHeight
    sarPresent = (m.localLiveAspectLastSarPresent = true)
    if not m.localLiveAspectDecision or not sarPresent or sarWidth <= 0 or sarHeight <= 0 or m.localLiveAspectLastRatio <= 0
        m.video.translation = [0, 0]
        m.video.width = containerWidth
        m.video.height = containerHeight
        m.video.scaleRotateCenter = [0, 0]
        m.video.scale = [1.0, 1.0]
        return
    end if
    if sarWidth = sarHeight
        m.video.translation = [0, 0]
        m.video.width = containerWidth
        m.video.height = containerHeight
        m.video.scaleRotateCenter = [0, 0]
        m.video.scale = [1.0, 1.0]
        decision = m.localLiveAspectLastKind
        if decision = "valid" then decision = "panoramica"
        if decision = "narrow" then decision = "estrecha"
        line = "GEOMETRIA ASPECTO TV | decisión=" + decision + " | guardado=" + Int(m.localLiveAspectLastWidth).ToStr() + "x" + Int(m.localLiveAspectLastHeight).ToStr() + " | SAR=1:1 | DAR=" + m.localLiveAspectLastRatio.ToStr() + " | contenedor=" + containerWidth.ToStr() + "x" + containerHeight.ToStr() + " | rectFinal=0,0," + containerWidth.ToStr() + "," + containerHeight.ToStr() + " | nodoVideo=0,0," + containerWidth.ToStr() + "," + containerHeight.ToStr() + " | scaleX=1"
        PraxiLogWrite("[Praxi][TV Local] " + line)
        return
    end if
    sar = sarWidth / sarHeight
    dar = m.localLiveAspectLastRatio
    displayWidth = containerWidth
    displayHeight = containerWidth / dar
    displayX = 0.0
    displayY = (containerHeight - displayHeight) / 2.0
    if dar < 1.60
        displayHeight = containerHeight
        displayWidth = containerHeight * dar
        displayX = (containerWidth - displayWidth) / 2.0
        displayY = 0.0
    end if
    nodeWidth = displayWidth / sar
    nodeHeight = displayHeight
    nodeX = displayX + ((displayWidth - nodeWidth) / 2.0)
    nodeY = displayY
    m.video.translation = [nodeX, nodeY]
    m.video.width = nodeWidth
    m.video.height = nodeHeight
    m.video.scaleRotateCenter = [nodeWidth / 2.0, nodeHeight / 2.0]
    m.video.scale = [sar, 1.0]
    decision = m.localLiveAspectLastKind
    if decision = "valid" then decision = "panoramica"
    if decision = "narrow" then decision = "estrecha"
    line = "GEOMETRIA ASPECTO TV | decisión=" + decision + " | guardado=" + Int(m.localLiveAspectLastWidth).ToStr() + "x" + Int(m.localLiveAspectLastHeight).ToStr() + " | SAR=" + sarWidth.ToStr() + ":" + sarHeight.ToStr() + " | DAR=" + dar.ToStr() + " | contenedor=" + containerWidth.ToStr() + "x" + containerHeight.ToStr() + " | rectFinal=" + Int(displayX).ToStr() + "," + Int(displayY).ToStr() + "," + Int(displayWidth).ToStr() + "," + Int(displayHeight).ToStr() + " | nodoVideo=" + Int(nodeX).ToStr() + "," + Int(nodeY).ToStr() + "," + Int(nodeWidth).ToStr() + "," + Int(nodeHeight).ToStr() + " | scaleX=" + sar.ToStr()
    PraxiLogWrite("[Praxi][TV Local] " + line)
end sub

sub LocalLiveAspectCheck(width as Float, height as Float, ratio as Float, sarWidth as Integer, sarHeight as Integer, sarPresent as Boolean, origin as String, ctx as Dynamic)
    if not LocalLiveAttemptContextCurrent(ctx) or m.localLiveAspectDecision then return
    m.localLiveAspectLastWidth = width
    m.localLiveAspectLastHeight = height
    m.localLiveAspectLastRatio = ratio
    m.localLiveAspectLastSarWidth = sarWidth
    m.localLiveAspectLastSarHeight = sarHeight
    m.localLiveAspectLastSarPresent = (sarPresent = true)
    if sarPresent <> true or ratio <= 0
        m.localLiveAspectLastKind = "unknown"
        return
    end if
    if ratio < 1.60
        m.localLiveAspectDecision = true
        LocalLiveDiscardQueuedSegmentAspectProbes("decision_de_aspecto_ya_confirmada")
        m.localLiveAspectLastKind = "narrow"
        m.localLiveAspectStateByIndex[ctx.optionIndex.ToStr()] = "narrow"
        if ctx.selectionType = "manual"
            LocalLiveAspectLog("manual_respetada", width, height, ratio, "opción_manual_conservada", origin, ctx, true, sarWidth, sarHeight)
        else
            LocalLiveAspectLog("estrecha", width, height, ratio, "DAR_confiable_menor_que_1.60", origin, ctx, true, sarWidth, sarHeight)
        end if
        StopLocalLiveAspectTimer()
        if ctx.selectionType = "manual"
            LocalLiveLogOptionChange(ctx, "manual_respetada")
            LocalLiveAspectReveal()
            if LocalLiveAllOptionsNarrow() then LocalLiveShowNarrowNotice(ctx)
            return
        end if
        if ctx.optionIndex + 1 < ctx.optionCount
            LocalLiveLogOptionChange(ctx, ctx.reason)
            LocalLiveSegmentDiagLog(ctx)
            if TryNextLocalLiveUrl("imagen_estrecha", ctx) then return
        end if
        if LocalLiveAllOptionsNarrow()
            LocalLiveLogOptionChange(ctx, "fin_opciones_sin_panorama")
            LocalLiveAspectReveal()
            LocalLiveShowNarrowNotice(ctx)
        else
            LocalLiveLogOptionChange(ctx, ctx.reason)
            LocalLiveAspectReveal()
        end if
        return
    end if
    if ratio <= 2.40
        m.localLiveAspectDecision = true
        LocalLiveDiscardQueuedSegmentAspectProbes("decision_de_aspecto_ya_confirmada")
        m.localLiveAspectLastKind = "valid"
        m.localLiveAspectStateByIndex[ctx.optionIndex.ToStr()] = "panoramic"
        LocalLiveAspectLog("panoramica", width, height, ratio, "DAR_confiable_entre_1.60_y_2.40", origin, ctx, true, sarWidth, sarHeight)
        StopLocalLiveAspectTimer()
        LocalLiveLogOptionChange(ctx, ctx.reason)
        LocalLiveAspectReveal()
        return
    end if
    m.localLiveAspectLastKind = "unknown"
    if not m.localLiveAspectUnknownLogged
        LocalLiveAspectLog("desconocida", width, height, ratio, "DAR_fuera_del_intervalo_de_clasificacion", origin, ctx, true, sarWidth, sarHeight)
        m.localLiveAspectUnknownLogged = true
    end if
end sub

sub OnLocalLiveDownloadedSegment(event as Object)
    info = event.GetData()
    LivePreviewSegmentProgress("downloadedSegment", info)
    if not m.localLiveActive then return
    ctx = m.localLiveAttemptContext
    if not LocalLiveAttemptContextCurrent(ctx) then return
    if info = invalid or type(info) <> "roAssociativeArray"
        LocalLiveSpsAttemptNoStart(ctx, "downloadedSegment", "evento_segmento_no_asociativo")
        return
    end if
    sequence = ""
    if info.DoesExist("segSequence") then sequence = SafeStr(info.segSequence)
    if sequence = "" and info.DoesExist("SegSequence") then sequence = SafeStr(info.SegSequence)
    if sequence <> "" then m.localLiveLastDownloadedSequence = sequence
    m.localLiveSegmentAspectAttemptHadEvent = true
    LocalLiveSegmentDiagRecord("downloadedSegment", info)
    segmentContext = LocalLiveBuildSegmentAspectContext(info, "downloadedSegment", ctx)
    status = LocalLiveMetricValue(info, "status", "Status")
    if status <> 0
        if segmentContext <> invalid then LocalLiveProbeNoStart(segmentContext, "segmento_no_descargado")
        if segmentContext = invalid then LocalLiveSpsAttemptNoStart(ctx, "downloadedSegment", "contexto_de_sondeo_no_disponible")
        m.localLiveMetricState.segmentErrors = m.localLiveMetricState.segmentErrors + 1
        LocalLivePublishMetrics()
        return
    end if
    if segmentContext <> invalid then LocalLiveQueueSegmentAspectProbe(segmentContext)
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

sub LivePreviewProgressStart()
    if SafeStr(m.top.displayMode) <> "preview" or m.osdMode <> "live" then return
    if SafeStr(m.video.state) <> "playing" then return
    if m.livePreviewWatching = true then return
    ctx = m.localLiveAttemptContext
    if not LocalLiveAttemptContextCurrent(ctx) then return
    m.livePreviewWatching = true
    m.livePreviewFrozen = false
    m.livePreviewLastPosition = Val(SafeStr(m.video.position))
    m.livePreviewLastStreamingSignature = ""
    m.livePreviewLastDownloadedSignature = ""
    m.livePreviewLastProgressSource = "inicio"
    m.livePreviewFreezeClock = invalid
    LiveTvControllerWatchdog("start", "stall", 15, ctx.generation, "preview_progreso")
    PraxiAppendTvLogEntry("VISTA PREVIA VIGILANCIA INICIO | " + LocalLiveAttemptContextText(ctx) + " | umbral=15s")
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
    ctx = m.localLiveAttemptContext
    if not LocalLiveAttemptContextCurrent(ctx) then return
    if m.livePreviewFrozen = true
        elapsedMs = 0
        if m.livePreviewFreezeClock <> invalid then elapsedMs = m.livePreviewFreezeClock.TotalMilliseconds()
        elapsedText = (Int(elapsedMs / 1000)).ToStr() + "." + Right("00" + (elapsedMs mod 1000).ToStr(), 3)
        PraxiAppendTvLogEntry("VISTA PREVIA PROGRESO RECUPERADO | " + LocalLiveAttemptContextText(ctx) + " | segundos_sin_progreso=" + elapsedText + " | señal=" + source)
        m.livePreviewFrozen = false
        m.livePreviewFreezeClock = invalid
    end if
    m.livePreviewLastProgressSource = source
    LiveTvControllerWatchdog("start", "stall", 15, ctx.generation, "preview_progreso")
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
    ctx = m.localLiveAttemptContext
    if not LocalLiveAttemptContextCurrent(ctx) then return
    if data.generation <> ctx.generation then return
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
    line = "VISTA PREVIA POSIBLE CONGELAMIENTO | " + LocalLiveAttemptContextText(ctx) + " | estado=playing | sin_progreso=15s | posicion=" + positionText + " | streamingSegment=" + streamText + " | downloadedSegment=" + downloadText + " | últimaSeñal=" + m.livePreviewLastProgressSource
    PraxiLogWrite("[Praxi][TV Preview] " + line)
    PraxiAppendTvLogEntry(line)
end sub


sub LiveTvControllerDeadline(action as String, ctx as Dynamic)
    if m.liveTvController = invalid then return
    command = { action: action }
    if ctx <> invalid
        command.context = ctx
        command.generation = ctx.generation
    else
        command.generation = m.liveGen
    end if
    m.liveTvController.absoluteDeadlineCommand = command
end sub

function LocalLiveStartWatchdogCurrent(ctx as Dynamic) as Boolean
    if m.localLiveStartWatchdogActive <> true or ctx = invalid then return false
    if not LocalLiveAttemptContextCurrent(ctx) then return false
    if ctx.generation <> m.top.requestGeneration then return false
    if m.top.localLiveAlternativeIndex <> ctx.optionIndex then return false
    mode = SafeStr(ctx.displayMode)
    if mode <> "embedded" and mode <> "fullscreen" then return false
    if LocalLiveAttemptContextKey(ctx) <> LocalLiveAttemptContextKey(m.localLiveStartWatchdogContext) then return false
    return true
end function

sub LocalLiveStartWatchdogReject(reason as String)
    line = "VIGILANCIA SIN PLAYING RECHAZADA | motivo=" + reason
    PraxiAppendTvLogEntry(line)
    PraxiLogWrite("[Praxi][TV Local] " + line)
end sub

function LocalLiveStartWatchdogStart(ctx as Dynamic) as Boolean
    if ctx = invalid then return false
    mode = SafeStr(ctx.displayMode)
    if mode <> "embedded" and mode <> "fullscreen" then return false
    LocalLiveStartWatchdogStop()
    if m.liveTvController = invalid
        line = "VIGILANCIA SIN PLAYING NO INICIADA | " + LocalLiveAttemptContextText(ctx) + " | modo=" + mode + " | motivo=controlador_no_disponible"
        PraxiAppendTvLogEntry(line)
        PraxiLogWrite("[Praxi][TV Local] " + line)
        return false
    end if
    if m.liveTvController.absoluteDeadlineReady <> true
        line = "VIGILANCIA SIN PLAYING NO INICIADA | " + LocalLiveAttemptContextText(ctx) + " | modo=" + mode + " | motivo=timer_dedicado_no_disponible"
        PraxiAppendTvLogEntry(line)
        PraxiLogWrite("[Praxi][TV Local] " + line)
        return false
    end if
    if SafeStr(m.liveTvController.sessionState) <> "ACTIVE"
        line = "VIGILANCIA SIN PLAYING NO INICIADA | " + LocalLiveAttemptContextText(ctx) + " | modo=" + mode + " | motivo=sesion_no_activa"
        PraxiAppendTvLogEntry(line)
        PraxiLogWrite("[Praxi][TV Local] " + line)
        return false
    end if
    if m.liveTvController.generation <> ctx.generation
        line = "VIGILANCIA SIN PLAYING NO INICIADA | " + LocalLiveAttemptContextText(ctx) + " | modo=" + mode + " | motivo=generacion_no_vigente"
        PraxiAppendTvLogEntry(line)
        PraxiLogWrite("[Praxi][TV Local] " + line)
        return false
    end if
    m.localLiveStartWatchdogActive = true
    m.localLiveStartWatchdogPaused = false
    m.localLiveStartWatchdogContext = ctx
    LiveTvControllerDeadline("start", ctx)
    startLine = "VIGILANCIA SIN PLAYING SOLICITADA | " + LocalLiveAttemptContextText(ctx) + " | modo=" + mode + " | plazo=15000ms | timer=dedicado"
    PraxiAppendTvLogEntry(startLine)
    PraxiLogWrite("[Praxi][TV Local] " + startLine)
    return true
end function

sub LocalLiveStartWatchdogPause()
    if m.localLiveStartWatchdogActive <> true or m.localLiveStartWatchdogPaused = true then return
    m.localLiveStartWatchdogPaused = true
    LiveTvControllerDeadline("pause", m.localLiveStartWatchdogContext)
end sub

sub LocalLiveStartWatchdogResume()
    if m.localLiveStartWatchdogActive <> true or m.localLiveStartWatchdogPaused <> true then return
    ctx = m.localLiveStartWatchdogContext
    if not LocalLiveStartWatchdogCurrent(ctx)
        LocalLiveStartWatchdogStop()
        return
    end if
    m.localLiveStartWatchdogPaused = false
    LiveTvControllerDeadline("resume", ctx)
end sub

sub LocalLiveStartWatchdogStop()
    ctx = m.localLiveStartWatchdogContext
    if m.liveTvController <> invalid then LiveTvControllerDeadline("stop", ctx)
    m.localLiveStartWatchdogActive = false
    m.localLiveStartWatchdogPaused = false
    m.localLiveStartWatchdogContext = invalid
end sub

sub LocalLiveStartWatchdogTimeout(data as Dynamic)
    savedCtx = invalid
    if data <> invalid then savedCtx = data.context
    state = SafeStr(m.video.state)
    savedGeneration = -1
    savedAttempt = -1
    savedOption = "no_disponible"
    savedChannel = "no_disponible"
    savedMode = "no_disponible"
    if savedCtx <> invalid
        savedGeneration = savedCtx.generation
        savedAttempt = savedCtx.attempt
        savedOption = savedCtx.optionNumber.ToStr() + "/" + savedCtx.optionCount.ToStr()
        savedChannel = savedCtx.channelName
        savedMode = SafeStr(savedCtx.displayMode)
    end if
    currentAttempt = m.localLiveAttempt
    currentOption = "no_disponible"
    if m.localLiveIndex >= 0 then currentOption = (m.localLiveIndex + 1).ToStr()
    explicitPause = "no"
    if m.localLiveStartWatchdogPaused = true then explicitPause = "si"
    elapsed = 15000
    if data <> invalid
        if data.elapsedMs <> invalid then elapsed = data.elapsedMs
    end if
    expiredLine = "VIGILANCIA SIN PLAYING VENCIDA | canal=" + savedChannel + " | opción_guardada=" + savedOption + " | generación_guardada=" + savedGeneration.ToStr() + " | intento_guardado=" + savedAttempt.ToStr() + " | generación_actual=" + m.liveGen.ToStr() + " | intento_actual=" + currentAttempt.ToStr() + " | opción_actual=" + currentOption + " | estado=" + state + " | pausa_explicita=" + explicitPause + " | modo_guardado=" + savedMode + " | transcurrido_ms=" + Int(elapsed).ToStr()
    PraxiAppendTvLogEntry(expiredLine)
    PraxiLogWrite("[Praxi][TV Local] " + expiredLine)
    if data = invalid
        LocalLiveStartWatchdogReject("payload_invalid")
        return
    end if
    if savedCtx = invalid
        LocalLiveStartWatchdogReject("contexto_invalid")
        return
    end if
    if state = "playing" and LocalLiveAttemptContextCurrent(savedCtx)
        LocalLiveStartWatchdogStop()
        decisionLine = "VIGILANCIA SIN PLAYING DECISION | decision=playing_confirmado"
        PraxiAppendTvLogEntry(decisionLine)
        PraxiLogWrite("[Praxi][TV Local] " + decisionLine)
        return
    end if
    if data.generation <> savedCtx.generation or savedCtx.generation <> m.liveGen or savedCtx.generation <> m.top.requestGeneration
        LocalLiveStartWatchdogReject("generacion_cambiada")
        return
    end if
    if savedCtx.optionIndex <> m.localLiveIndex or m.top.localLiveAlternativeIndex <> savedCtx.optionIndex
        LocalLiveStartWatchdogReject("opcion_cambiada")
        return
    end if
    if state = "error" and LocalLiveAttemptContextCurrent(savedCtx)
        LocalLiveStartWatchdogReject("error_entregado_al_manejador_de_estado")
        LocalLiveStartWatchdogStop()
        return
    end if
    if not LocalLiveAttemptContextCurrent(savedCtx)
        LocalLiveStartWatchdogReject("canal_o_intento_obsoleto")
        return
    end if
    if LocalLiveAttemptContextKey(savedCtx) <> LocalLiveAttemptContextKey(m.localLiveStartWatchdogContext)
        LocalLiveStartWatchdogReject("contexto_obsoleto")
        return
    end if
    if m.localLiveStartWatchdogActive <> true
        LocalLiveStartWatchdogReject("temporizador_ya_cancelado")
        return
    end if
    if m.liveTvController <> invalid
        if data.sequence <> m.liveTvController.absoluteDeadlineSequence
            LocalLiveStartWatchdogReject("secuencia_obsoleta")
            return
        end if
    end if
    if savedMode <> "embedded" and savedMode <> "fullscreen"
        LocalLiveStartWatchdogReject("modo_guardado_no_elegible")
        LocalLiveStartWatchdogStop()
        return
    end if
    if m.localLiveStartWatchdogPaused = true
        LocalLiveStartWatchdogReject("pausa_explicita")
        return
    end if
    aspect = "sin_decision"
    if m.localLiveAspectDecision = true
        aspect = m.localLiveAspectLastKind
        if aspect = "valid" then aspect = "panoramica"
        if aspect = "narrow" then aspect = "estrecha"
        if aspect = "unknown" then aspect = "desconocida"
    end if
    sequence = m.localLiveLastDownloadedSequence
    if sequence = "" then sequence = "no_disponible"
    buffering = LocalLiveBufferingSummary(m.video.bufferingStatus)
    line = "SIN PLAYING | canal=" + savedCtx.channelName + " | fuente=" + savedCtx.sourceCode + " | opción=" + savedCtx.optionNumber.ToStr() + "/" + savedCtx.optionCount.ToStr() + " | generación=" + savedCtx.generation.ToStr() + " | intento=" + savedCtx.attempt.ToStr() + " | tipo=" + savedCtx.selectionType + " | motivo_capturado=" + savedCtx.reason + " | transcurrido_ms=" + Int(elapsed).ToStr() + " | estado=" + state + " | pausa_explicita=no | modo=" + savedMode + " | bufferingStatus=" + buffering + " | decision_aspecto=" + aspect + " | ultimo_downloadedSegment=" + sequence
    PraxiAppendTvLogEntry(line)
    PraxiLogWrite("[Praxi][TV Local] " + line)
    LocalLiveStartWatchdogStop()
    if TryNextLocalLiveUrl("sin_playing", savedCtx) then return
    m.top.lastErrorCode = m.video.errorCode
    if m.top.lastErrorCode = invalid then m.top.lastErrorCode = 0
    m.top.lastErrorMessage = "No se alcanzó playing dentro de 15 segundos"
    m.top.lastErrorDetail = "motivo=sin_playing | plazo=15000ms | estado=" + state
    FinishLocalLiveFailure(m.top.lastErrorCode)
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
    if m.liveStallClock <> invalid and m.liveStallClock.TotalMilliseconds() < 9500 then return
    LiveStallDisarm()
    if m.osdMode <> "live" or m.video.state = "playing" then return
    if m.localLiveActive = true
        ctx = m.localLiveAttemptContext
        if not LocalLiveAttemptContextCurrent(ctx) then return
        LocalLivePublishMetrics()
        errorCode = m.video.errorCode
        if errorCode = invalid then errorCode = 0
        PraxiAppendTvLogEntry("ATASCO LOCAL | " + LocalLiveAttemptContextText(ctx) + " | sin_progreso=10s | estado=" + SafeStr(m.video.state) + " | último_porcentaje=" + SafeStr(m.liveStallLastPct))
        PraxiLogWrite("[Praxi][TV Local] Sin progreso en opción " + ctx.optionNumber.ToStr() + "/" + ctx.optionCount.ToStr() + "; probando la siguiente")
        if TryNextLocalLiveUrl("recuperacion", ctx) then return
        LocalLiveLogOptionChange(ctx, "error")
        FinishLocalLiveFailure(errorCode)
        return
    end if
    PraxiAppendTvLogEntry("ATASCO VOD | sin progreso durante 10 s después de play | estado=" + SafeStr(m.video.state) + " | último porcentaje=" + SafeStr(m.liveStallLastPct))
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
        fields = LocalLiveInfoFields(m.video.GetField("errorInfo"), ["category", "errcode", "drmerrcode", "ignored", "clipId"])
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
        ctx = m.localLiveAttemptContext
        if LocalLiveAttemptContextCurrent(ctx)
            fase = "antes de playing"
            if m.localLiveEverPlayed then fase = "posterior a playing"
            if detail <> "" then detail = detail + " · "
            detail = detail + "fase=" + fase + " · estado previo=" + SafeStr(previousState) + " · buffering=" + LocalLiveBufferingSummary(m.video.bufferingStatus)
            errorLogLine = "ERROR LOCAL | " + LocalLiveAttemptContextText(ctx) + " | código=" + errorCode.ToStr() + " | fase=" + fase + " | mensaje=" + message + " | detalle=" + detail
            PraxiLogWrite("[Praxi][TV Local] " + PraxiTvLogClean(errorLogLine))
            PraxiAppendTvLogEntry(errorLogLine)
            LocalLiveLogOptionChange(ctx, "error")
        end if
    end if
    m.top.lastErrorCode = errorCode
    m.top.lastErrorMessage = message
    m.top.lastErrorDetail = detail
end sub
