sub init()
    m.video       = m.top.FindNode("video")
    m.videoViewport = m.top.FindNode("videoViewport")
    m.playerBg    = m.top.FindNode("playerBg")
    m.spinner     = m.top.FindNode("spinner")
    m.liveTvView = m.top.FindNode("liveTvView")
    m.vodView = m.top.FindNode("vodView")
    m.vodController = m.top.FindNode("vodController")
    m.liveTvController = m.top.FindNode("liveTvController")
    m.vodPrebufferTimer = invalid
    m.vodPrebufferGeneration = -1
    m.vodLifecycleSequence = 0
    m.liveTvViewModel = {
        displayMode: SafeStr(m.top.displayMode), statusMessage: SafeStr(m.top.statusMessage),
        previewCategory: SafeStr(m.top.previewCategory), previewInfo: "", previewTime: "",
        previewProgress: 0, previewSource: "", previewCount: ""
    }
    m.vodViewModel = {
        osdVisible: false, title: "", program: "", logoUri: "", category: "",
        channelNumber: "", liveBadgeVisible: false, directoBadgeVisible: false,
        progressVisible: false, progressWidth: 10, elapsedText: "0:00", totalText: "0:00",
        avInfoText: "", avInfoVisible: false, providerBadgeText: "",
        providerBadgeColor: "0x8FB0ABFF", providerBadgeVisible: false
    }
    if m.liveTvView <> invalid then m.liveTvView.viewModel = m.liveTvViewModel
    if m.vodView <> invalid then m.vodView.viewModel = m.vodViewModel
    m.brandLoading = m.top.FindNode("brandLoading")
    m.brandLoadingAnimations = [
        m.top.FindNode("brandParticleAnim0"), m.top.FindNode("brandParticleAnim1"),
        m.top.FindNode("brandParticleAnim2"), m.top.FindNode("brandParticleAnim3"),
        m.top.FindNode("brandParticleAnim4"), m.top.FindNode("brandParticleAnim5"),
        m.top.FindNode("brandParticleAnim6"), m.top.FindNode("brandParticleAnim7")
    ]
    m.brandMessageAnimation = m.top.FindNode("brandMessageAnimation")
    m.audioTrackIdx = -1
    m.subtitleTrackIdx = -1
    m.audioTracksLoggedGeneration = -1
    m.osdMode = "live"
    m.playGeneration = 0
    m.playStartedAt = 0
    m.previousVideoState = "none"
    m.video.enableUI = false
    m.video.enableTrickPlay = false
    m.playingVod   = false
    m.hardwareInfo = Hardware_Detect()
    m.video.ObserveField("state", "OnVideoState")
    m.video.ObserveField("errorMsg", "OnVideoErrorInfo")
    m.video.ObserveField("position", "OnPosition")
    m.video.ObserveField("videoFormat", "OnVideoFormat")
    m.video.ObserveField("audioFormat", "OnAudioFormat")
    m.video.ObserveField("availableAudioTracks", "OnAvailableAudioTracks")
    m.audioAutoDone = true
    m.top.ObserveField("control",      "OnControlChanged")
    m.top.ObserveField("poke",         "OnPoke")
    m.top.ObserveField("transport",    "OnTransport")
    m.top.ObserveField("displayMode",  "OnDisplayMode")
    m.top.ObserveField("statusMessage", "OnStatusMessage")
    m.praxiMemSampleTimer = m.top.FindNode("praxiMemSampleTimer")
    if m.praxiMemSampleTimer <> invalid then m.praxiMemSampleTimer.ObserveField("fire", "OnPraxiMemSampleTimer")
    InitializeVideoPlayerSubtitles()
    InitializeVideoPlayerLiveTvController()
    InitializeVideoPlayerLiveTv()
    InitializeVideoPlayerVod()
end sub


sub InitializeVideoPlayerLiveTvController()
    if m.liveTvController = invalid then return
    m.liveTvController.ObserveField("timeout", "OnLiveTvControllerTimeout")
    m.liveTvController.ObserveField("absoluteDeadlineTimeout", "OnLiveTvControllerDeadlineTimeout")
    m.liveTvController.ObserveField("generation", "OnLiveTvControllerGeneration")
end sub

sub OnLiveTvControllerGeneration(event as Object)
    generation = event.GetData()
    if generation = invalid then return
    m.liveGen = generation
end sub

sub LiveTvControllerLifecycle(action as String, generation as Dynamic)
    if m.liveTvController = invalid then return
    request = { action: action }
    if generation <> invalid then request.generation = generation
    if generation <> invalid then m.liveGen = generation
    m.liveTvController.lifecycleRequest = request
end sub

sub LiveTvControllerWatchdog(action as String, kind as String, duration as Dynamic, generation as Integer, stage as String)
    if m.liveTvController = invalid then return
    m.liveTvController.watchdogCommand = {
        action: action, kind: kind, duration: duration,
        generation: generation, stage: stage
    }
end sub

sub OnLiveTvControllerTimeout(event as Object)
    data = event.GetData()
    if data = invalid then return
    if SafeStr(data.kind) = "prebuffer"
        OnLivePrebufferTimeout(event)
    else if SafeStr(data.kind) = "stall"
        OnLocalLiveTimeout(event)
    end if
end sub

sub OnLiveTvControllerDeadlineTimeout(event as Object)
    data = event.GetData()
    if data = invalid then return
    LocalLiveStartWatchdogTimeout(data)
end sub

sub StartVodPrebufferWatchdog(seconds as Integer)
    StopVodPrebufferWatchdog()
    m.vodPrebufferGeneration = m.vodLifecycleSequence
    m.vodPrebufferTimer = CreateObject("roSGNode", "Timer")
    if m.vodPrebufferTimer = invalid then return
    m.vodPrebufferTimer.duration = seconds
    m.vodPrebufferTimer.repeat = false
    m.vodPrebufferTimer.ObserveField("fire", "OnVodPrebufferTimeout")
    m.vodPrebufferTimer.control = "start"
end sub

sub StopVodPrebufferWatchdog()
    if m.vodPrebufferTimer <> invalid then m.vodPrebufferTimer.control = "stop"
    m.vodPrebufferTimer = invalid
    m.vodPrebufferGeneration = -1
end sub

sub OnVodPrebufferTimeout(event as Object)
    timer = event.GetRoSGNode()
    if timer = invalid or m.vodPrebufferTimer = invalid then return
    if not timer.isSameNode(m.vodPrebufferTimer) then return
    if m.vodPrebufferGeneration <> m.vodLifecycleSequence then return
    if m.osdMode <> "vod" or m.livePrebufferPending <> true then return
    m.vodPrebufferTimer = invalid
    m.vodPrebufferGeneration = -1
    StartLivePlayback()
end sub

sub InitializeVideoPlayerVod()
    m.vodDuration = 0
    m.lastLoggedVodErrorKey = ""
    if m.vodController = invalid then return
    m.top.vodPlaybackState = m.vodController.playbackState
    m.vodController.ObserveField("playbackState", "OnVodControllerPlaybackState")
    m.vodController.ObserveField("timeout", "OnVodStartupTimeout")
    m.top.ObserveField("vodContentId", "OnVodContentSet")
    m.top.ObserveField("vodProviderId", "OnVodProviderId")
    m.top.ObserveField("vodUrl", "OnVodUrlSet")
end sub

sub OnVodControllerPlaybackState(event as Object)
    m.top.vodPlaybackState = SafeStr(event.GetData())
end sub

sub VodControllerRequest(action as String, watchdogSeconds = 0 as Integer, watchdogStage = "" as String)
    if m.vodController = invalid then return
    m.vodLifecycleSequence = m.vodLifecycleSequence + 1
    m.vodController.lifecycleRequest = {
        action: action, sequence: m.vodLifecycleSequence,
        watchdogSeconds: watchdogSeconds, watchdogStage: watchdogStage
    }
end sub

sub VodControllerPlaybackUpdate(value as String)
    if m.vodController = invalid then return
    m.vodController.playbackUpdate = { state: value, generation: m.vodController.generation }
end sub

sub OnVodProviderId(event as Object)
    providerId = SafeStr(event.GetData())
    if providerId = ""
        VodViewSet("providerBadgeText", "")
        VodViewSet("providerBadgeVisible", false)
        return
    end if
    VodViewSet("providerBadgeText", PraxiProviderCode(providerId))
    VodViewSet("providerBadgeColor", PraxiProviderColor(providerId))
    VodViewSet("providerBadgeVisible", true)
end sub

sub OnVodContentSet(event as Object)
    contentId = event.GetData()
    CancelTvControlLegend()
    if contentId = "" then return
    m.previousVideoState = "none"
    StopLivePlaybackForVod()
    StopVodStartupWatchdog()
    VodControllerRequest("begin")
    m.acceptLiveVideoEvents = false
    m.osdMode = "vod"
    ClearPlaybackError()
    FailVodStartup("La reproducción por catálogo requiere un resolvedor CDN, retirado del reproductor")
end sub

function StreamFormatForUrl(url as String) as String
    path = LCase(url)
    queryPos = Instr(1, path, "?")
    if queryPos > 0 then path = Left(path, queryPos - 1)
    if Right(path, 5) = ".m3u8" then return "hls"
    if Right(path, 4) = ".mp4" then return "mp4"
    if Right(path, 4) = ".mkv" then return "mkv"
    if Right(path, 4) = ".mpd" then return "dash"
    if Right(path, 3) = ".ts" then return "ts"
    return ""
end function

function LangName(code as String) as String
    c = LCase(code)
    if c = "es" or c = "spa" or Left(c, 3) = "es-" then return "Español"
    if c = "en" or c = "eng" then return "English"
    if c = "pt" or c = "por" then return "Português"
    if c = "fr" or c = "fra" then return "Français"
    if c = "" then return "Idioma"
    return UCase(code)
end function

function VodSpanishEnglishComposite(value as String) as Boolean
    normalized = LCase(value).Replace(" ", "").Replace("_", "/").Replace("-", "/")
    return Instr(1, normalized, "esp/ingles") > 0 or Instr(1, normalized, "esp/eng") > 0 or Instr(1, normalized, "es/ingles") > 0 or Instr(1, normalized, "es/eng") > 0 or Instr(1, normalized, "spanish/english") > 0 or Instr(1, normalized, "espanol/ingles") > 0 or Instr(1, normalized, "español/ingles") > 0 or Instr(1, normalized, "spa/eng") > 0
end function

function VodSpanishTrackRank(track as Object, allowComposite = true as Boolean) as Integer
    lang=LCase(SafeStr(track.Language)).Replace("_","-")
    name=LCase(SafeStr(track.Name))
    if lang="en" or lang="eng" or Left(lang,3)="en-" or lang="english" or lang="inglés" or lang="ingles" then return 0
    if lang="spanish" or lang="español" or lang="espanol" or lang="castellano" then lang="es"
    if lang="latino" or lang="latam" then lang="es-419"
    if lang="es-419" or ((lang="es" or lang="spa" or Left(lang,3)="es-") and (Instr(1,name,"latino")>0 or Instr(1,name,"latam")>0)) then return 2
    if lang="es" or lang="spa" or Left(lang,3)="es-" then return 1
    if VodSpanishEnglishComposite(lang) or VodSpanishEnglishComposite(name)
        if allowComposite then return 1
        return 0
    end if
    if lang<>"" and lang<>"und" and lang<>"unknown" then return 0
    if Instr(1,name,"latino")>0 or Instr(1,name,"latam")>0 then return 2
    if Instr(1,name,"español")>0 or Instr(1,name,"espanol")>0 or Instr(1,name,"castellano")>0 or Instr(1,name,"spanish")>0 then return 1
    return 0
end function

sub PreferSpanishAudio()
    tracks=m.video.availableAudioTracks
    if tracks=invalid or tracks.Count()=0 then return
    bestIdx=-1
    bestRank=0
    allowComposite = (tracks.Count() > 1)
    for i=0 to tracks.Count()-1
        rank=VodSpanishTrackRank(tracks[i], allowComposite)
        if rank>bestRank and SafeStr(tracks[i].Track)<>""
            bestRank=rank
            bestIdx=i
        end if
    end for
    if bestIdx<0 then return
    current=SafeStr(m.video.currentAudioTrack)
    for i=0 to tracks.Count()-1
        if SafeStr(tracks[i].Track)=current and VodSpanishTrackRank(tracks[i], allowComposite)>=bestRank
            m.audioAutoDone=true
            return
        end if
    end for
    m.video.audioTrack=tracks[bestIdx].Track
    m.audioTrackIdx=bestIdx
    m.audioAutoDone=true
    logScope="VOD/Audio"
    if m.osdMode="live" then logScope="TV/Audio"
    PraxiAudioTrackLog("Pista en español elegida: "+SafeStr(tracks[bestIdx].Language),logScope)
end sub

sub OnVodUrlSet(event as Object)
    url = event.GetData()
    CancelTvControlLegend()
    if url = "" or url = invalid
        FailVodStartup("La opción seleccionada no contiene una URL de reproducción")
        return
    end if
    PraxiAudioTrackLog("Fuente directa recibida · iniciando carga", "VOD")
    m.previousVideoState = "none"
    StopLivePlaybackForVod()
    StopVodStartupWatchdog()
    VodControllerRequest("begin", 30, "inicio de reproducción")
    m.acceptLiveVideoEvents = false
    m.playingVod = true
    m.osdMode = "vod"
    ClearPlaybackError()
    SetBrandLoading(true)
    m.spinner.visible = false
    VodViewSet("title", SafeStr(m.top.vodTitle))
    VodViewSet("category", SafeStr(m.top.channelCategory))
    VodViewSet("channelNumber", "")
    VodViewSet("logoUri", SafeStr(m.top.channelLogo))
    VodViewSet("liveBadgeVisible", false)
    VodViewSet("directoBadgeVisible", false)
    fmt = SafeStr(m.top.streamFormat)
    if fmt = "" then fmt = StreamFormatForUrl(url)
    if fmt = "" then fmt = "hls"
    PlayUrl(url, m.top.vodHeaders, false, fmt)
end sub

sub SetVodPlaybackState(value as String)
    VodControllerPlaybackUpdate(value)
end sub

sub StopVodStartupWatchdog()
    if m.vodController = invalid then return
    m.vodController.watchdogCommand = { action: "stop", generation: m.vodController.generation }
end sub

sub OnVodStartupTimeout(event as Object)
    data = event.GetData()
    if data = invalid or m.vodController = invalid then return
    if data.generation <> m.vodController.generation then return
    if m.osdMode <> "vod" or m.vodController.playbackState <> "PLAYBACK_LOADING" then return
    stage = SafeStr(data.stage)
    if stage = "" then stage = "inicio de reproducción"
    FailVodStartup("Tiempo agotado durante " + stage)
end sub

sub FailVodStartup(reason as String)
    StopVodStartupWatchdog()
    PraxiAudioTrackLog("Fallo controlado: " + reason, "VOD")
    VodControllerRequest("fail")
    StopVodPrebufferWatchdog()
    LiveTvControllerWatchdog("stop", "prebuffer", 0, m.liveGen, "")
    m.livePrebufferPending = false
    m.playingVod = false
    m.top.lastErrorMessage = reason
    m.top.lastErrorDetail = reason
    m.video.control = "stop"
    m.video.content = invalid
    m.spinner.visible = false
    SetBrandLoading(false)
    m.top.state = "error"
end sub

sub LiveTvViewSet(fieldName as String, fieldValue as Dynamic)
    if m.liveTvView = invalid then return
    if m.liveTvViewModel = invalid then m.liveTvViewModel = {}
    m.liveTvViewModel[fieldName] = fieldValue
    m.liveTvView.viewModel = m.liveTvViewModel
end sub

sub VodViewSet(fieldName as String, fieldValue as Dynamic)
    if m.vodView = invalid then return
    if m.vodViewModel = invalid then m.vodViewModel = {}
    m.vodViewModel[fieldName] = fieldValue
    m.vodView.viewModel = m.vodViewModel
end sub

sub OnStatusMessage(event as Object)
    msg = SafeStr(event.GetData())
    if msg = "Tú solo disfruta. Nosotros nos encargamos de todo."
        LiveTvViewSet("statusMessage", "")
        SetBrandLoading(true)
        return
    end if
    if m.osdMode = "vod"
        LiveTvViewSet("statusMessage", "")
        if msg <> "" then SetBrandLoading(true)
        return
    end if
    LiveTvViewSet("statusMessage", msg)
end sub
sub SetBrandLoading(show as Boolean)
    if m.brandLoading = invalid then return
    if m.brandLoading.visible = show then return
    m.brandLoading.visible = show
    for each anim in m.brandLoadingAnimations
        if anim <> invalid then anim.control = Tern(show, "start", "stop")
    end for
    if m.brandMessageAnimation <> invalid
        m.brandMessageAnimation.control = Tern(show, "start", "stop")
    end if
end sub
sub OnVideoFormat(event as Object)
    raw = SafeStr(event.GetData())
    m.top.detectedVideoFormat = raw
    codec = Hardware_CodecLabel(raw)
    if codec <> "" then m.top.detectedVideoCodec = codec
end sub
sub OnAudioFormat(event as Object)
    raw = SafeStr(event.GetData())
    if raw <> "" then m.top.detectedAudioFormat = raw
end sub




' Texto del programa o canal del panel de vista previa.


' Barra de progreso del programa en curso: 0 a 1, ancho máximo de 260 px.



sub OnDisplayMode(event as Object)
    mode = SafeStr(event.GetData())
    if mode = "preview" then PraxiMemLog("vista previa: entrada en modo preview")
    if mode = "preview"
        if m.video <> invalid and SafeStr(m.video.state) = "playing" then LivePreviewProgressStart()
    else
        LivePreviewProgressStop()
    end if
    if m.video <> invalid then m.video.mute = (mode = "preview")
    LiveTvViewSet("displayMode", mode)
    LiveTvViewSet("previewCategory", SafeStr(m.top.previewCategory))
    LiveTvViewSet("statusMessage", SafeStr(m.top.statusMessage))
    if mode = "preview" then m.spinner.visible = (SafeStr(m.video.state) <> "playing")
    m.top.scaleRotateCenter = [0, 0]
    m.top.scale = [1.0, 1.0]
    if mode = "preview"
        m.top.translation = [80, 216]
        m.playerBg.translation = [0, 0]
        m.playerBg.width = 966
        m.playerBg.height = 703
        m.videoViewport.translation = [0, 0]
        m.videoViewport.clippingRect = [0, 0, 966, 703]
        m.video.translation = [0, 0]
        m.video.width = 966
        m.video.height = 703
        m.spinner.translation = [355, 224]
        VodViewSet("osdVisible", false)
    else if mode = "embedded"
        m.top.translation = [0, 0]
        m.playerBg.translation = [80, 216]
        m.playerBg.width = 1056
        m.playerBg.height = 440
        m.videoViewport.translation = [80, 216]
        m.videoViewport.clippingRect = [0, 0, 1056, 440]
        m.video.translation = [0, 0]
        m.video.width = 1056
        m.video.height = 440
        m.spinner.translation = [568, 386]
        VodViewSet("osdVisible", false)
    else
        m.top.translation = [0, 0]
        m.playerBg.translation = [0, 0]
        m.playerBg.width = 1920
        m.playerBg.height = 1080
        m.videoViewport.translation = [0, 0]
        m.videoViewport.clippingRect = [0, 0, 1920, 1080]
        m.video.translation = [0, 0]
        m.video.width = 1920
        m.video.height = 1080
        m.spinner.translation = [920, 490]
    end if
    ApplyLocalLiveAspectGeometry()
    if mode <> "fullscreen"
        CancelTvControlLegend()
    else if m.osdMode = "live" and m.video.state = "playing"
        StartTvControlLegend()
    else
        CancelTvControlLegend()
    end if
end sub
sub OnTransport(event as Object)
    cmd = event.GetData()
    if cmd = "cyclesub"
        CycleSubtitleTrack()
    else if cmd = "cycleaudio"
        CycleAudioTrack()
    else if cmd = "playpause"
        if m.video.state = "paused" or (m.localLiveActive and m.localLiveStartWatchdogPaused = true)
            LocalLiveStartWatchdogResume()
            m.video.control = "resume"
            FlashAV("Reproduciendo")
        else
            LocalLiveStartWatchdogPause()
            m.video.control = "pause"
            FlashAV("Pausa")
        end if
    else if cmd = "seekfwd"
        seconds = m.top.seekBurstSeconds
        if seconds = invalid or seconds < 1 then seconds = 120
        SeekBy(seconds)
    else if cmd = "seekback"
        seconds = m.top.seekBurstSeconds
        if seconds = invalid or seconds < 1 then seconds = 120
        SeekBy(-seconds)
    else if cmd = "seekfwdLong"
        SeekBy(240)
    else if cmd = "seekbackLong"
        SeekBy(-240)
    else if cmd = "seekfwdLonger"
        SeekBy(480)
    else if cmd = "seekbackLonger"
        SeekBy(-480)
    else if cmd = "sublater"
        NudgeSub(0.5)
    else if cmd = "subearlier"
        NudgeSub(-0.5)
    end if
    ShowOSD()
end sub
sub SeekBy(secs as Integer)
    posn = m.video.position
    if posn = invalid then posn = 0
    target = posn + secs
    if target < 0 then target = 0
    if m.vodDuration > 0 and target > m.vodDuration - 2 then target = m.vodDuration - 2
    m.video.seek = target
    FlashAV(Tern(secs > 0, "Avance +", "Retroceso -") + Abs(secs).ToStr() + "s")
end sub

sub StopLivePlaybackForVod()
    LivePreviewProgressStop()
    m.localLiveActive = false
    m.livePrebufferPending = false
    StopVodPrebufferWatchdog()
    LiveTvControllerLifecycle("cancel", m.liveGen + 1)
    LiveTvControllerWatchdog("stop", "prebuffer", 0, m.liveGen, "")
    LiveTvControllerWatchdog("stop", "stall", 0, m.liveGen, "")
end sub




















' Detecta etiquetas compuestas que declaran audio español/inglés en una misma pista.

' Respaldo de idioma: latino primero, español después, entre las pistas que reporta el reproductor.


sub OnAvailableAudioTracks(event as Object)
    if m.osdMode = "live" and m.liveAudioDiagPending = true
        availableTracks = m.video.availableAudioTracks
        if availableTracks <> invalid and availableTracks.Count() > 0 then LogLiveAudioLanguages("evento")
    end if
    if m.video.state = "playing" and (m.osdMode = "vod" or m.osdMode = "live") and m.audioAutoDone <> true
        PreferSpanishAudio()
    end if
end sub

sub CycleAudioTrack()
    tracks = m.video.availableAudioTracks
    if tracks = invalid or tracks.Count() = 0
        FlashAV("No hay pistas de audio alternativas")
        return
    end if
    currentTrack = SafeStr(m.video.currentAudioTrack)
    currentIdx = -1
    for i = 0 to tracks.Count() - 1
        if SafeStr(tracks[i].Track) = currentTrack
            currentIdx = i
            exit for
        end if
    end for
    if currentIdx < 0 then currentIdx = m.audioTrackIdx
    nextIdx = currentIdx + 1
    if nextIdx >= tracks.Count() then nextIdx = 0
    selected = tracks[nextIdx]
    if selected <> invalid and SafeStr(selected.Track) <> ""
        m.video.audioTrack = selected.Track
        m.audioTrackIdx = nextIdx
        m.audioAutoDone = true
        label = SafeStr(selected.Name)
        language = SafeStr(selected.Language)
        if label = "" then label = LangName(language)
        if language <> "" then label = label + " (" + language + ")"
        FlashAV("Audio: " + label)
    else
        FlashAV("No se pudo cambiar la pista de audio")
    end if
end sub

sub CycleSubtitleTrack()
    tracks = m.video.availableSubtitleTracks
    if tracks = invalid or tracks.Count() = 0
        FlashAV("No hay pistas de subtítulos alternativas")
        return
    end if
    currentTrack = SafeStr(m.video.subtitleTrack)
    currentIdx = -1
    for i = 0 to tracks.Count() - 1
        if SafeStr(tracks[i].TrackName) = currentTrack
            currentIdx = i
            exit for
        end if
    end for
    if currentIdx < 0 then currentIdx = m.subtitleTrackIdx
    nextIdx = currentIdx + 1
    if nextIdx >= tracks.Count() then nextIdx = 0
    selected = tracks[nextIdx]
    trackName = SafeStr(selected.TrackName)
    if trackName <> ""
        m.video.subtitleTrack = trackName
        m.video.globalCaptionMode = "On"
        m.subtitleTrackIdx = nextIdx
        label = SafeStr(selected.Name)
        language = SafeStr(selected.Language)
        if label = "" then label = trackName
        if language <> "" then label = label + " (" + language + ")"
        FlashAV("Subtítulos: " + label)
    else
        FlashAV("No se pudo cambiar la pista de subtítulos")
    end if
end sub

sub LogAvailableAudioTracks()
    tracks = m.video.availableAudioTracks
    trackCount = 0
    if tracks <> invalid then trackCount = tracks.Count()
    PraxiAudioTrackLog("availableAudioTracks count=" + trackCount.ToStr())
    if trackCount = 0 then return
    for i = 0 to trackCount - 1
        track = tracks[i]
        PraxiAudioTrackLog("Audio[" + i.ToStr() + "] Language=" + SafeStr(track.Language) + " Name=" + SafeStr(track.Name) + " Track=" + SafeStr(track.Track))
    end for
end sub

' Diagnóstico de idioma en vivo: códigos de las pistas que reporta el reproductor, sin nombres de pistas.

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

' Muestra la memoria cada 2 s solo mientras hay reproducción; se detiene en cualquier otro estado.
sub PraxiMemSampleControl(running as Boolean)
    if m.praxiMemSampleTimer = invalid then return
    if running = true
        m.praxiMemSampleTimer.control = "start"
    else
        m.praxiMemSampleTimer.control = "stop"
    end if
end sub

sub OnPraxiMemSampleTimer(event as Object)
    PraxiMemLog("reproduciendo · " + SafeStr(m.top.displayMode))
end sub

sub PraxiAudioTrackLog(message as String, scope = "VOD/Audio" as String)
    category = "Peliculas"
    if scope = "TV/Audio" or Left(scope, 2) = "TV"
        category = "TV"
    else if SafeStr(m.top.vodSeriesContentId) <> ""
        category = "Series"
    end if
    sourceCode = ""
    if category = "TV"
        sourceCode = SafeStr(m.top.channelCode)
        if Len(sourceCode) > 4 then sourceCode = ""
    else
        providerId = SafeStr(m.top.vodProviderId)
        if providerId <> ""
            sourceCode = PraxiProviderLogCode(providerId)
        end if
    end if
    title = SafeStr(m.top.vodTitle)
    if title = "" then title = SafeStr(m.top.channelName)
    if sourceCode = "" then sourceCode = "--"
    if title = "" then title = "--" else title = Left(title, 7)
    line = "[" + sourceCode + "] [" + title + "] " + message
    PraxiLogWrite(line)
    if category = "TV"
        PraxiAppendTvLogEntry(line)
    else
        PraxiAppendLogEntry(line, category)
    end if
end sub

sub PraxiAppendLogEntry(line as String, category = "Peliculas" as String)
    reg = CreateObject("roRegistrySection", "PraxiLogs")
    seq = 0
    seqText = reg.Read("seq")
    if seqText <> "" then seq = Val(seqText)
    seq = seq + 1
    slot = seq mod 90
    stampedLine = PraxiLogPrefix() + " " + line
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
    reg.Write("entry_" + (seq mod 200).ToStr(), PraxiLogPrefix() + " " + PraxiTvLogClean(line))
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
' Precarga antes de reproducir (sección 19 de reglas): TV en vivo 6 s máximo; películas, series, caricaturas, anime y demás fuentes VOD 15 s máximo.

' En la vista previa del menú de TV no hay precarga: el canal se pide al reproductor en cuanto arranca.

' Generación de la reproducción que inició la precarga (TV: liveGen; VOD: vodGen).

' Estas funciones sirven a TV y VOD; cada precarga se identifica por livePrebufferPending y su generación.





' User-Agent de navegador para canales locales sin encabezados declarados (mismo valor que usa la sonda de canales).

' Código interno de la fuente de una opción (S1, S2, S3 o C-XX). Nunca se registran nombres ni URLs.





' Vigilancia de atasco en TV en vivo: 10 s sin progreso de bufferingStatus después de "play".
' Solo corre durante la carga inicial. Se apaga al llegar a "playing", al cambiar de canal y al cerrar.



' Cada cambio en bufferingStatus es progreso: reinicia el conteo de 10 s.


' Métricas de rendimiento de la alternativa que realmente se está reproduciendo.
' No se registran URLs ni se ejecutan solicitudes adicionales.




































sub PlayUrl(url as String, headers = invalid as Dynamic, isLive = true as Boolean, fmt = "hls" as String)
    if m.video.state = "error" or m.video.state = "finished"
        m.video.control = "stop"
    end if
    ' Reemplazar siempre el agente evita reutilizar Referer/cookies de otra fuente.
    agent = CreateObject("roHttpAgent")
    if headers <> invalid then agent.SetHeaders(headers)
    m.video.SetHttpAgent(agent)
    m.video.audioSelectionPreferences = { values: [{ language: ["es-419", "es", "spa", "es-*"] }], overrideSystem: true }
    if isLive
        m.liveAudioDiagPending = true
        m.audioAutoDone = false
        m.audioTrackIdx = -1
        m.top.lastErrorCode = 0
        m.top.lastErrorMessage = ""
        m.top.lastErrorDetail = ""
    else
        PraxiAudioTrackLog("URL entregada al reproductor · formato=" + fmt + " · duración=" + SafeStr(m.vodDuration), "VOD")
        m.video.seamlessAudioTrackSelection = (fmt = "hls")
        m.audioAutoDone = false
        m.audioTrackIdx = -1
        m.subtitleTrackIdx = -1
    end if
    content = CreateObject("roSGNode", "ContentNode")
    content.url          = url
    content.streamformat = fmt      ' "hls" para live, "ts" para el _media.ts de VOD
    content.live = isLive
    if isLive
        content.playStart = 0
        m.video.enableTrickPlay = false
    else
        m.video.enableTrickPlay = true
        m.video.notificationInterval = 0.1
        if m.vodDuration > 0 then content.length = m.vodDuration
    end if
    if not isLive then SubOff()
    m.subLangIdx = -1      ' -1 = subtítulos apagados
    m.audioIdx = 0
    if not isLive and m.vodDuration > 0
        VodViewSet("progressWidth", 0)
        VodViewSet("progressVisible", true)
    end if
    if isLive then m.acceptLiveVideoEvents = true
    m.top.statusMessage = ""
    LiveTvViewSet("statusMessage", "")
    m.video.visible = true
    m.video.content = content
    StartLiveOrPrebuffer(isLive)
    ShowOSD()
end sub
sub FlashAV(msg as String)
    VodViewSet("avInfoText", msg)
    VodViewSet("avInfoVisible", true)
    ShowOSD()
    m.avTimer = CreateObject("roSGNode", "Timer")
    m.avTimer.duration = 3
    m.avTimer.repeat = false
    m.avTimer.ObserveField("fire", "HideAV")
    m.avTimer.control = "start"
end sub
sub HideAV(event as Object)
    VodViewSet("avInfoVisible", false)
end sub
sub ShowOSD()
    if m.osdMode = "live"
        VodViewSet("osdVisible", false)
        if m.osdTimer <> invalid
            m.osdTimer.control = "stop"
            m.osdTimer = invalid
        end if
        return
    end if
    if m.top.displayMode = "embedded"
        VodViewSet("osdVisible", false)
        return
    end if
    VodViewSet("osdVisible", true)
    if m.osdTimer <> invalid then m.osdTimer.control = "stop"
    m.osdTimer = CreateObject("roSGNode", "Timer")
    m.osdTimer.duration = 4
    m.osdTimer.repeat   = false
    m.osdTimer.ObserveField("fire", "HideOSD")
    m.osdTimer.control  = "start"
end sub
sub HideOSD(event as Object)
    VodViewSet("osdVisible", false)
end sub
sub OnVideoState(event as Object)
    state = event.GetData()
    if m.osdMode = "live" and m.localLiveActive
        currentState = SafeStr(m.video.state)
        if SafeStr(state) <> currentState
            PraxiLogWrite("[Praxi][TV Local] Evento de estado obsoleto descartado | recibido=" + SafeStr(state) + " | actual=" + currentState + " | alternativa=" + (m.localLiveIndex + 1).ToStr() + "/" + m.localLiveUrls.Count().ToStr() + " | intento=" + m.localLiveAttempt.ToStr())
            return
        end if
    end if
    if SafeStr(state) = "playing" and SafeStr(m.top.displayMode) = "preview" then PraxiMemLog("vista previa: reproduciendo")
    PraxiMemSampleControl(SafeStr(state) = "playing")
    if m.osdMode = "live" and not m.acceptLiveVideoEvents then return
    elapsed = 0
    if m.playStartedAt > 0 then elapsed = CreateObject("roDateTime").AsSeconds() - m.playStartedAt
    opLabel = "LIVE"
    opGen = m.liveGen
    if m.osdMode = "vod"
        opLabel = "VOD"
        opGen = m.vodController.generation
    end if
    previousState = m.previousVideoState
    m.previousVideoState = state
    if m.osdMode = "live"
        if state = "playing"
            if previousState <> "playing" then StartTvControlLegend()
        else
            CancelTvControlLegend()
        end if
    end if
    if m.osdMode = "live" and m.localLiveActive and state = "buffering" and previousState = "playing" and m.localLiveEverPlayed
        m.localLiveMetricState.rebufferCount = m.localLiveMetricState.rebufferCount + 1
        LocalLivePublishMetrics()
    end if
    if m.osdMode = "live" and m.localLiveActive and state = "playing"
        m.localLiveEverPlayed = true
        m.localLivePlayingAt = CreateObject("roDateTime").AsSeconds()
        startSeconds = m.video.timeToStartStreaming
        if startSeconds <> invalid and startSeconds > 0 then m.localLiveMetricState.startSeconds = startSeconds
        LocalLivePublishMetrics()
        PraxiAppendTvLogEntry("REPRODUCCIÓN LOCAL: estado playing confirmado · generación=" + m.liveGen.ToStr() + " · intento=" + m.localLiveAttempt.ToStr())
    end if
    if m.osdMode = "live" and state <> previousState
        if state = "buffering" or state = "playing" or state = "error" or state = "stopped" or state = "finished" or state = "closed"
            PraxiAppendTvLogEntry("ESTADO: " + state + " a los " + elapsed.ToStr() + " s desde la carga · generación=" + m.liveGen.ToStr() + " · intento=" + m.localLiveAttempt.ToStr() + " · precarga=" + Tern(m.livePrebufferPending, "pendiente", "finalizada"))
        end if
    end if
    if m.osdMode = "vod" and state <> previousState
        if state = "buffering"
            PraxiAudioTrackLog("Reproductor en buffering", "VOD")
        else if state = "playing"
            PraxiAudioTrackLog("Reproducción iniciada correctamente", "VOD")
        else if state = "error"
            CapturePlaybackError()
        else if state = "finished"
            PraxiAudioTrackLog("Reproducción finalizada", "VOD")
        else if state = "stopped" or state = "closed"
            PraxiAudioTrackLog("Reproductor detenido · estado=" + state, "VOD")
        end if
    end if
    if m.osdMode = "vod" and state = "playing" then StopVodStartupWatchdog()
    if state = "error" or state = "finished" or state = "closed"
        m.livePrebufferPending = false
        LiveTvControllerWatchdog("stop", "prebuffer", 0, m.liveGen, "")
        StopVodPrebufferWatchdog()
        LiveStallDisarm()
    end if
    if m.osdMode = "live"
        if state = "playing"
            LocalLiveStartWatchdogStop()
            LiveStallDisarm()
        end if
        if SafeStr(m.top.displayMode) = "preview"
            if state = "playing" then LivePreviewProgressStart() else LivePreviewProgressStop()
        else
            LivePreviewProgressStop()
        end if
        if state = "error" and m.video.state = "error"
            if m.localLiveActive then LocalLiveStartWatchdogStop()
            if m.localLiveActive then LocalLivePublishMetrics()
            CaptureLivePlaybackError("error informado por el reproductor", previousState)
        end if
        if m.localLiveActive and state = "error" and m.video.state = "error"
            errorCode = m.video.errorCode
            if errorCode = invalid then errorCode = 0
            fase = "antes de playing"
            if m.localLiveEverPlayed then fase = "posterior a playing"
            PraxiLogWrite("[Praxi][TV Local] Falló alternativa " + (m.localLiveIndex + 1).ToStr() + "/" + m.localLiveUrls.Count().ToStr() + " | fuente=" + LocalLiveSourceCodeAt(m.localLiveSourceCodes, m.localLiveIndex) + " | canal=" + SafeStr(m.top.channelName) + " | error=" + errorCode.ToStr() + " | fase=" + fase)
            if TryNextLocalLiveUrl("error", m.localLiveAttemptContext) then return
            FinishLocalLiveFailure(errorCode)
            return
        end if
    end if
    if m.osdMode = "vod" and m.vodController.playbackState = "PLAYBACK_FAILED"
        if state = "finished" or state = "stopped" or state = "closed"
            return
        end if
    end if
    if state = "playing" or state = "error" or state = "closed" then m.playingVod = false
    if m.osdMode = "vod"
        if state = "playing"
            SetVodPlaybackState("PLAYBACK_PLAYING")
            StopVodStartupWatchdog()
        else if state = "error"
            CapturePlaybackError()
            SetVodPlaybackState("PLAYBACK_FAILED")
            StopVodStartupWatchdog()
        else if state = "finished"
            SetVodPlaybackState("PLAYBACK_FINISHED")
            StopVodStartupWatchdog()
        end if
    end if
    if state = "playing" and m.osdMode = "vod" and m.audioTracksLoggedGeneration <> m.vodController.generation
        m.audioTracksLoggedGeneration = m.vodController.generation
        LogAvailableAudioTracks()
    end if
    if state = "playing" and m.osdMode = "live" and m.liveAudioDiagPending = true then LogLiveAudioLanguages("playing")
    if state = "playing" and (m.osdMode = "vod" or m.osdMode = "live") and m.audioAutoDone <> true
        PreferSpanishAudio()
    end if
    m.top.stateGeneration = m.liveGen
    m.top.state = state
    if SafeStr(m.top.displayMode) = "preview"
        m.spinner.visible = (state <> "playing")
        if state = "playing" then SetBrandLoading(false)
    else if state = "playing"
        m.spinner.visible = false
        SetBrandLoading(false)
    else if state = "buffering"
        if m.osdMode = "vod"
            m.spinner.visible = false
            SetBrandLoading(true)
        else
            m.spinner.visible = true
        end if
    else if state = "error" or state = "finished" or state = "closed"
        SetBrandLoading(false)
    end if
end sub
sub OnPosition(event as Object)
    posn = event.GetData()
    if posn = invalid then posn = 0
    LivePreviewPositionProgress(posn)
    RenderSubAt(posn)
    if m.vodDuration = invalid or m.vodDuration <= 0 then return
    if m.vodViewModel.osdVisible <> true then return
    frac = posn / m.vodDuration
    if frac < 0 then frac = 0
    if frac > 1 then frac = 1
    VodViewSet("progressWidth", Int(1500 * frac))
    VodViewSet("program", FmtTime(posn) + " / " + FmtTime(m.vodDuration))
end sub
function FmtTime(s as Integer) as String
    if s < 0 then s = 0
    h = s \ 3600
    mn = (s mod 3600) \ 60
    sec = s mod 60
    ss = Right("0" + sec.ToStr(), 2)
    if h > 0
        return h.ToStr() + ":" + Right("0" + mn.ToStr(), 2) + ":" + ss
    end if
    return mn.ToStr() + ":" + ss
end function
sub OnControlChanged(event as Object)
    if event.GetData() = "stop"
        CancelTvControlLegend()
        if m.top.vodHandoff = true
            m.top.vodHandoff = false
            return
        end if
        VodControllerRequest("cancel")
        if m.localLiveStartTimer <> invalid then m.localLiveStartTimer.control = "stop"
        m.localLiveStartGeneration = -1
        LiveStallDisarm()
        LivePreviewProgressStop()
        m.localLiveActive = false
        if m.osdTimer <> invalid
            m.osdTimer.control = "stop"
            m.osdTimer = invalid
        end if
        if m.avTimer <> invalid
            m.avTimer.control = "stop"
            m.avTimer = invalid
        end if
        VodViewSet("osdVisible", false)
        VodViewSet("avInfoVisible", false)
        LiveTvControllerLifecycle("cancel", m.liveGen + 1)
        StopVodPrebufferWatchdog()
        m.acceptLiveVideoEvents = false
        LiveTvControllerWatchdog("stop", "prebuffer", 0, m.liveGen, "")
        m.livePrebufferPending = false
        SetBrandLoading(false)
        m.video.control = "stop"
        m.video.content = invalid
        SubOff()
        m.subLangIdx = -1
    end if
end sub




sub ClearPlaybackError()
    m.top.lastErrorCode = 0
    m.top.lastErrorMessage = ""
    m.top.lastErrorDetail = ""
end sub
sub OnVideoErrorInfo(event as Object)
    if m.osdMode <> "vod" or m.video.state <> "error" then return
    CapturePlaybackError()
end sub

function PraxiSafeLogErrorText(value as String) as String
    safe = value
    lower = LCase(safe)
    httpAt = InStr(1, lower, "http://")
    httpsAt = InStr(1, lower, "https://")
    if httpAt = 0 or (httpsAt > 0 and httpsAt < httpAt) then httpAt = httpsAt
    if httpAt > 0 then safe = Left(safe, httpAt - 1) + "[URL omitida]"
    if Len(safe) > 180 then safe = Left(safe, 180) + "..."
    return safe
end function


' Los campos de segmento del reproductor pueden conservar valores de un intento anterior.
' Si llegan idénticos al error registrado antes, se marca para no interpretarlos como datos nuevos.



sub CapturePlaybackError()
    errorCode = m.video.errorCode
    if errorCode = invalid then errorCode = 0
    message = PraxiSafeLogErrorText(SafeStr(m.video.errorMsg))
    detail = ""
    if m.video.HasField("errorStr") then detail = PraxiSafeLogErrorText(SafeStr(m.video.GetField("errorStr")))
    if detail = "" and m.video.HasField("errorInfo") then detail = PraxiSafeLogErrorText(SafeStr(m.video.GetField("errorInfo")))
    m.top.lastErrorCode = errorCode
    m.top.lastErrorMessage = message
    m.top.lastErrorDetail = detail

    errorKey = m.vodController.generation.ToStr() + ":" + errorCode.ToStr() + ":" + message
    if errorKey <> m.lastLoggedVodErrorKey
        m.lastLoggedVodErrorKey = errorKey
        stage = SafeStr(m.vodController.startupStage)
        if stage = "" then stage = "reproducción"
        logMessage = "ERROR del reproductor · código=" + errorCode.ToStr() + " · etapa=" + stage
        if message <> "" then logMessage = logMessage + " · mensaje=" + message
        if detail <> "" then logMessage = logMessage + " · detalle=" + detail
        PraxiAudioTrackLog(logMessage, "VOD")
    end if
end sub
sub OnPoke(event as Object)
    ShowOSD()
end sub
