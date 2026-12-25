sub init()
    m.video       = m.top.FindNode("video")
    m.playerBg    = m.top.FindNode("playerBg")
    m.spinner     = m.top.FindNode("spinner")
    m.brandLoading = m.top.FindNode("brandLoading")
    m.brandLoadingAnimations = [
        m.top.FindNode("brandParticleAnim0"), m.top.FindNode("brandParticleAnim1"),
        m.top.FindNode("brandParticleAnim2"), m.top.FindNode("brandParticleAnim3"),
        m.top.FindNode("brandParticleAnim4"), m.top.FindNode("brandParticleAnim5"),
        m.top.FindNode("brandParticleAnim6"), m.top.FindNode("brandParticleAnim7")
    ]
    m.brandMessageAnimation = m.top.FindNode("brandMessageAnimation")
    m.osd         = m.top.FindNode("osd")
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
    m.osdTitle    = m.top.FindNode("osdTitle")
    m.osdProgram  = m.top.FindNode("osdProgram")
    m.osdLogo     = m.top.FindNode("osdLogo")
    m.osdCategory = m.top.FindNode("osdCategory")
    m.vodProviderBadge = m.top.FindNode("vodProviderBadge")
    m.osdChNumber = m.top.FindNode("osdChNumber")
    m.liveBadge   = m.top.FindNode("liveBadge")
    m.liveBadgeLbl= m.top.FindNode("liveBadgeLbl")
    m.directoBadge= m.top.FindNode("directoBadge")
    m.directoLbl  = m.top.FindNode("directoLbl")
    m.progressFill= m.top.FindNode("progressFill")
    m.avInfo      = m.top.FindNode("avInfo")
    m.subGroup    = m.top.FindNode("subGroup")
    m.subLabel    = m.top.FindNode("subLabel")
    m.subShadow   = m.top.FindNode("subShadow")
    m.vodSubs     = []
    m.subTracks   = []
    m.subCues     = []
    m.subCache    = {}
    m.subLangIdx  = -1        ' -1 = apagado
    m.audioTrackIdx = -1
    m.subtitleTrackIdx = -1
    m.audioTracksLoggedGeneration = -1
    m.subCueIdx   = 0         ' cursor: última cue mostrada
    m.subOffset   = 2.0
    m.srtTask     = invalid
    m.streamTask = invalid
    m.osdMode = "live"
    m.playGeneration = 0
    m.playStartedAt = 0
    m.previousVideoState = "none"
    m.liveGen = 0
    m.vodGen = 0
    m.vodPlaybackState = "PLAYBACK_CANCELLED"
    m.top.vodPlaybackState = m.vodPlaybackState
    m.acceptLiveVideoEvents = true
    m.video.enableUI = false
    m.video.enableTrickPlay = false
    m.playingVod   = false
    m.hardwareInfo = Hardware_Detect()
    m.video.ObserveField("state", "OnVideoState")
    m.video.ObserveField("errorMsg", "OnVideoErrorInfo")
    m.video.ObserveField("bufferingStatus", "OnLiveBufferingStatusChanged")
    m.video.ObserveField("position", "OnPosition")
    m.video.ObserveField("videoFormat", "OnVideoFormat")
    m.video.ObserveField("audioFormat", "OnAudioFormat")
    m.video.ObserveField("availableAudioTracks", "OnAvailableAudioTracks")
    m.video.ObserveField("streamInfo", "OnLocalLiveStreamInfoChanged")
    m.video.ObserveField("streamingSegment", "OnLocalLiveStreamingSegmentChanged")
    m.video.ObserveField("downloadedSegment", "OnLocalLiveDownloadedSegment")
    m.liveAudioDiagPending = false
    m.audioAutoDone = true
    m.top.ObserveField("channelCode",  "OnChannelCodeSet")
    m.top.ObserveField("vodContentId", "OnVodContentSet")
    m.top.ObserveField("vodProviderId", "OnVodProviderId")
    m.top.ObserveField("vodUrl",       "OnVodUrlSet")
    m.top.ObserveField("control",      "OnControlChanged")
    m.top.ObserveField("poke",         "OnPoke")
    m.top.ObserveField("transport",    "OnTransport")
    m.top.ObserveField("displayMode",  "OnDisplayMode")
    m.top.ObserveField("previewInfo", "OnPreviewInfo")
    m.top.ObserveField("previewTime", "OnPreviewTime")
    m.top.ObserveField("previewProgress", "OnPreviewProgress")
    m.top.ObserveField("previewSource", "OnPreviewSource")
    m.top.ObserveField("previewCount", "OnPreviewCount")
    m.top.ObserveField("statusMessage", "OnStatusMessage")
    m.top.ObserveField("localLiveSelectAlternative", "OnLocalLiveSelectAlternative")
    m.vodDuration = 0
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
    m.vodStartupTimer = CreateObject("roSGNode", "Timer")
    m.vodStartupTimer.duration = 30
    m.vodStartupTimer.repeat = false
    m.vodStartupTimer.ObserveField("fire", "OnVodStartupTimeout")
    m.vodStartupGeneration = -1
    m.vodStartupStage = ""
    m.lastLoggedVodErrorKey = ""
    m.praxiMemSampleTimer = m.top.FindNode("praxiMemSampleTimer")
    if m.praxiMemSampleTimer <> invalid then m.praxiMemSampleTimer.ObserveField("fire", "OnPraxiMemSampleTimer")
end sub
sub OnStatusMessage(event as Object)
    msg = SafeStr(event.GetData())
    if msg = "Tú solo disfruta. Nosotros nos encargamos de todo."
        m.liveStatus.visible = false
        SetBrandLoading(true)
        return
    end if
    if m.osdMode = "vod"
        m.liveStatus.visible = false
        if msg <> "" then SetBrandLoading(true)
        return
    end if
    m.liveStatusLabel.text = msg
    ' Igual en vista pequeña y pantalla completa: la barra muestra el mismo mensaje.
    m.liveStatus.visible = (msg <> "")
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
' Texto del programa o canal del panel de vista previa.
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

' Barra de progreso del programa en curso: 0 a 1, ancho máximo de 260 px.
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

sub OnDisplayMode(event as Object)
    mode = SafeStr(event.GetData())
    if mode = "preview" then PraxiMemLog("vista previa: entrada en modo preview")
    if m.video <> invalid then m.video.mute = (mode = "preview")
    capsule = m.top.FindNode("previewLiveCapsule")
    previewTitleGroup = m.top.FindNode("previewCategoryGroup")
    previewLabel = m.top.FindNode("previewCategoryLabel")
    if capsule <> invalid then capsule.visible = (mode = "preview")
    if previewTitleGroup <> invalid then previewTitleGroup.visible = (mode = "preview")
    if previewLabel <> invalid then previewLabel.text = SafeStr(m.top.previewCategory)
    if m.previewLivePulse <> invalid
        if mode = "preview"
            m.previewLivePulse.control = "start"
        else
            m.previewLivePulse.control = "stop"
            if capsule <> invalid then capsule.opacity = 1.0
        end if
    end if
    if m.previewLiveHaloAnim <> invalid
        if mode = "preview"
            m.previewLiveHaloAnim.control = "start"
        else
            m.previewLiveHaloAnim.control = "stop"
        end if
    end if
    if mode = "preview" then m.spinner.visible = (SafeStr(m.video.state) <> "playing")
    m.top.scaleRotateCenter = [0, 0]
    m.top.scale = [1.0, 1.0]
    if mode = "preview"
        ' Panel de vista previa dentro del área segura: 966x703 px en [80,216].
        m.top.translation = [80, 216]
        m.playerBg.translation = [0, 0]
        m.playerBg.width = 966
        m.playerBg.height = 703
        m.video.translation = [0, 0]
        m.video.width = 966
        m.video.height = 703
        previewMask = m.top.FindNode("previewCornerMask")
        if previewMask <> invalid then previewMask.width = 966
        previewBg = m.top.FindNode("previewCategoryBg")
        if previewBg <> invalid then previewBg.width = 966
        for each nodeId in ["previewEyebrow", "previewCategoryLabel", "previewInfoLabel", "previewSourceLabel"]
            node = m.top.FindNode(nodeId)
            if node <> invalid then node.width = 902
        end for
        previewCountBg = m.top.FindNode("previewCountBg")
        if previewCountBg <> invalid then previewCountBg.translation = [772, 24]
        previewCountLabel = m.top.FindNode("previewCountLabel")
        if previewCountLabel <> invalid then previewCountLabel.translation = [772, 24]
        m.osd.visible = false
        m.liveStatus.translation = [0, 250]
        m.liveStatusLabel.translation = [0, 250]
        m.spinner.translation = [355, 224]
    else if mode = "embedded"
        m.top.translation = [0, 0]
        ' Vista embebida: cuadro de 1152x480 en [0,216], con programación debajo.
        m.playerBg.translation = [80, 216]
        m.playerBg.width = 1056
        m.playerBg.height = 440
        m.video.translation = [80, 216]
        m.video.width = 1056
        m.video.height = 440
        m.osd.visible = false
        ' Los indicadores permanecen dentro del cuadro de reproducción reducido.
        m.liveStatus.translation = [228, 594]
        m.liveStatusLabel.translation = [252, 594]
        m.spinner.translation = [568, 386]
    else
        m.top.translation = [0, 0]
        m.playerBg.translation = [0, 0]
        m.playerBg.width = 1920
        m.playerBg.height = 1080
        m.video.translation = [0, 0]
        m.video.width = 1920
        m.video.height = 1080
        m.liveStatus.translation = [580, 820]
        m.liveStatusLabel.translation = [604, 820]
        m.spinner.translation = [920, 490]
    end if
    m.liveStatus.visible = (SafeStr(m.top.statusMessage) <> "")
    if mode = "embedded"
        CancelTvControlLegend()
    else if m.osdMode = "live" and m.video.state = "playing"
        StartTvControlLegend()
    end if
end sub
sub OnTransport(event as Object)
    cmd = event.GetData()
    if cmd = "cyclesub"
        CycleSubtitleTrack()
    else if cmd = "cycleaudio"
        CycleAudioTrack()
    else if cmd = "playpause"
        if m.video.state = "paused"
            m.video.control = "resume"
            FlashAV("Reproduciendo")
        else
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
sub NudgeSub(delta as Float)
    m.subOffset = m.subOffset + delta
    RenderSubAt(CurPos())
    sign = "+"
    if m.subOffset < 0 then sign = ""
    FlashAV("Subtítulos: " + sign + Str(m.subOffset).Trim() + " s")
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
sub OnVodProviderId(event as Object)
    providerId = SafeStr(event.GetData())
    if providerId = ""
        m.vodProviderBadge.text = ""
        m.vodProviderBadge.visible = false
        return
    end if
    m.vodProviderBadge.text = PraxiProviderCode(providerId)
    m.vodProviderBadge.color = PraxiProviderColor(providerId)
    m.vodProviderBadge.visible = true
end sub

sub StopLivePlaybackForVod()
    m.localLiveActive = false
    m.livePrebufferPending = false
    if m.livePrebufferTimer <> invalid then m.livePrebufferTimer.control = "stop"
    if m.localLiveTimer <> invalid then m.localLiveTimer.control = "stop"
end sub

sub OnVodContentSet(event as Object)
    contentId = event.GetData()
    CancelTvControlLegend()
    if contentId = "" then return
    m.previousVideoState = "none"
    StopLivePlaybackForVod()
    StopVodStartupWatchdog()
    m.vodGen = m.vodGen + 1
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

' Detecta etiquetas compuestas que declaran audio español/inglés en una misma pista.
function VodSpanishEnglishComposite(value as String) as Boolean
    normalized = LCase(value).Replace(" ", "").Replace("_", "/").Replace("-", "/")
    return Instr(1, normalized, "esp/ingles") > 0 or Instr(1, normalized, "esp/eng") > 0 or Instr(1, normalized, "es/ingles") > 0 or Instr(1, normalized, "es/eng") > 0 or Instr(1, normalized, "spanish/english") > 0 or Instr(1, normalized, "espanol/ingles") > 0 or Instr(1, normalized, "español/ingles") > 0 or Instr(1, normalized, "spa/eng") > 0
end function

' Respaldo de idioma: latino primero, español después, entre las pistas que reporta el reproductor.
function VodSpanishTrackRank(track as Object) as Integer
    lang=LCase(SafeStr(track.Language)).Replace("_","-")
    name=LCase(SafeStr(track.Name))
    if VodSpanishEnglishComposite(lang) or VodSpanishEnglishComposite(name)
        if lang="es-419" or Instr(1,name,"latino")>0 or Instr(1,name,"latam")>0 then return 2
        return 1
    end if
    if lang="spanish" or lang="español" or lang="espanol" or lang="castellano" then lang="es"
    if lang="latino" or lang="latam" then lang="es-419"
    if lang="english" or lang="inglés" or lang="ingles" then lang="en"
    if lang<>"" and lang<>"und" and lang<>"unknown"
        if lang="es-419" or ((lang="es" or lang="spa" or Left(lang,3)="es-") and (Instr(1,name,"latino")>0 or Instr(1,name,"latam")>0)) then return 2
        if lang="es" or lang="spa" or Left(lang,3)="es-" then return 1
        return 0
    end if
    if Instr(1,name,"latino")>0 or Instr(1,name,"latam")>0 then return 2
    if Instr(1,name,"español")>0 or Instr(1,name,"espanol")>0 or Instr(1,name,"castellano")>0 or Instr(1,name,"spanish")>0 then return 1
    return 0
end function

sub PreferSpanishAudio()
    tracks=m.video.availableAudioTracks
    if tracks=invalid or tracks.Count()=0 then return
    bestIdx=-1
    bestRank=0
    for i=0 to tracks.Count()-1
        rank=VodSpanishTrackRank(tracks[i])
        if rank>bestRank and SafeStr(tracks[i].Track)<>""
            bestRank=rank
            bestIdx=i
        end if
    end for
    if bestIdx<0 then return
    current=SafeStr(m.video.currentAudioTrack)
    for i=0 to tracks.Count()-1
        if SafeStr(tracks[i].Track)=current and VodSpanishTrackRank(tracks[i])>=bestRank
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
    print line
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
    print line
    if category = "TV"
        PraxiAppendTvLogEntry(line)
    else
        PraxiAppendLogEntry(line, category)
    end if
end sub

function PraxiLogTimestamp() as String
    dt = CreateObject("roDateTime")
    dt.ToLocalTime()
    return Right("0" + dt.GetDayOfMonth().ToStr(), 2) + "/" + Right("0" + dt.GetMonth().ToStr(), 2) + " " + Right("0" + dt.GetHours().ToStr(), 2) + ":" + Right("0" + dt.GetMinutes().ToStr(), 2) + ":" + Right("0" + dt.GetSeconds().ToStr(), 2)
end function

sub PraxiAppendLogEntry(line as String, category = "Peliculas" as String)
    reg = CreateObject("roRegistrySection", "PraxiLogs")
    seq = 0
    seqText = reg.Read("seq")
    if seqText <> "" then seq = Val(seqText)
    seq = seq + 1
    slot = seq mod 90
    stampedLine = PraxiLogTimestamp() + " " + line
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
    reg.Write("entry_" + (seq mod 200).ToStr(), PraxiLogTimestamp() + " " + PraxiTvLogClean(line))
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
' Precarga antes de reproducir (sección 19 de reglas): TV en vivo 6 s máximo; películas, series, caricaturas, anime y demás fuentes VOD 15 s máximo.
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

' En la vista previa del menú de TV no hay precarga: el canal se pide al reproductor en cuanto arranca.
sub StartLiveOrPrebuffer(isLive as Boolean)
    if isLive and SafeStr(m.top.displayMode) = "preview"
        m.livePrebufferPending = false
        if m.livePrebufferTimer <> invalid then m.livePrebufferTimer.control = "stop"
        m.video.control = "play"
        return
    end if
    StartPrebuffer(isLive)
end sub

' Generación de la reproducción que inició la precarga (TV: liveGen; VOD: vodGen).
function PrebufferGeneration()
    if m.livePrebufferIsLive <> true then return m.vodGen
    return m.liveGen
end function

' Estas funciones sirven a TV y VOD; cada precarga se identifica por livePrebufferPending y su generación.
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

' User-Agent de navegador para canales locales sin encabezados declarados (mismo valor que usa la sonda de canales).
function LocalLiveBrowserUserAgent() as String
    return "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36"
end function

' Código interno de la fuente de una opción (S1, S2, S3 o C-XX). Nunca se registran nombres ni URLs.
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

' Vigilancia de atasco en TV en vivo: 10 s sin progreso de bufferingStatus después de "play".
' Solo corre durante la carga inicial. Se apaga al llegar a "playing", al cambiar de canal y al cerrar.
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

' Cada cambio en bufferingStatus es progreso: reinicia el conteo de 10 s.
sub LiveStallProgress(status as Dynamic)
    if type(status) = "roAssociativeArray"
        if status.DoesExist("percentage") then m.liveStallLastPct = status.percentage
    end if
    LiveStallRestart()
end sub


' Métricas de rendimiento de la alternativa que realmente se está reproduciendo.
' No se registran URLs ni se ejecutan solicitudes adicionales.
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
    m.vodGen = m.vodGen + 1
    SetVodPlaybackState("PLAYBACK_LOADING")
    ClearPlaybackError()
    m.acceptLiveVideoEvents = false
    m.playingVod = true
    m.osdMode = "vod"
    SetBrandLoading(true)
    m.spinner.visible = false
    m.osdTitle.text = m.top.vodTitle
    m.osdCategory.text = SafeStr(m.top.channelCategory)
    m.osdChNumber.text = ""
    m.osdLogo.uri = SafeStr(m.top.channelLogo)
    m.liveBadge.visible = false
    m.liveBadgeLbl.visible = false
    m.directoBadge.visible = false
    m.directoLbl.visible = false
    fmt = SafeStr(m.top.streamFormat)
    if fmt = "" then fmt = StreamFormatForUrl(url)
    if fmt = "" then fmt = "hls"
    PlayUrl(url, m.top.vodHeaders, false, fmt)
end sub






sub PlayUrl(url as String, headers = invalid as Dynamic, isLive = true as Boolean, fmt = "hls" as String)
    if m.video.state = "error" or m.video.state = "finished"
        m.video.control = "stop"
    end if
    ' Reemplazar siempre el agente evita reutilizar Referer/cookies de otra fuente.
    agent = CreateObject("roHttpAgent")
    if headers <> invalid then agent.SetHeaders(headers)
    m.video.SetHttpAgent(agent)
    if isLive
        m.liveAudioDiagPending = true
        m.audioAutoDone = false
        m.audioTrackIdx = -1
        m.top.lastErrorCode = 0
        m.top.lastErrorMessage = ""
        m.top.lastErrorDetail = ""
    else
        PraxiAudioTrackLog("URL entregada al reproductor · formato=" + fmt + " · duración=" + SafeStr(m.vodDuration), "VOD")
        m.video.audioSelectionPreferences = { values: [{ language: ["es-419", "es", "spa", "es-*"] }], overrideSystem: true }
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
        m.progressFill.width = 0
        m.progressFill.visible = true
    end if
    if isLive then m.acceptLiveVideoEvents = true
    m.top.statusMessage = ""
    m.liveStatus.visible = false
    m.video.visible = true
    m.video.content = content
    if not isLive then StartVodStartupWatchdog(30, "inicio de reproducción")
    StartLiveOrPrebuffer(isLive)
    ShowOSD()
end sub
sub CycleSub()
    n = 0
    if m.vodSubs <> invalid then n = m.vodSubs.Count()
    if n = 0
        FlashAV("Sin subtítulos")
        return
    end if
    m.subLangIdx = m.subLangIdx + 1
    if m.subLangIdx >= n
        m.subLangIdx = -1
        SubOff()
        FlashAV("Subtítulos: Off")
    else
        sub_ = m.vodSubs[m.subLangIdx]
        lang = SafeStr(sub_.lang)
        FlashAV("Subtítulos: " + LangName(lang))
        LoadSub(SafeStr(sub_.url))
    end if
end sub
sub SubOff()
    m.subCues = []
    m.subCueIdx = 0
    m.subLabel.text = ""
    m.subShadow.text = ""
    m.subGroup.visible = false
end sub
sub LoadSub(url as String)
    if url = "" then return
    m.subCueIdx = 0
    m.subLabel.text = ""
    m.subShadow.text = ""
    cached = m.subCache[url]
    if cached <> invalid
        m.subCues = cached
        m.subGroup.visible = true
        RenderSubAt(CurPos())
        return
    end if
    m.subPendingUrl = url
    m.srtTask = CreateObject("roSGNode", "SrtTask")
    m.srtTask.ObserveField("cues", "OnSrtParsed")
    m.srtTask.url = url
    m.srtTask.control = "RUN"
end sub
sub OnSrtParsed(event as Object)
    cues = event.GetData()
    if cues = invalid then cues = []
    if m.subPendingUrl <> invalid then m.subCache[m.subPendingUrl] = cues
    m.subCues = cues
    m.subCueIdx = 0
    if cues.Count() = 0
        FlashAV("Subtítulo vacío")
        m.subGroup.visible = false
        return
    end if
    m.subGroup.visible = true
    RenderSubAt(CurPos())
end sub
function CurPos() as Integer
    p = m.video.position
    if p = invalid then return 0
    return p
end function
sub RenderSubAt(posn as Integer)
    if m.subLangIdx < 0 or m.subCues.Count() = 0 then return
    look = posn - m.subOffset
    if look < 0 then look = 0
    if m.subCueIdx >= m.subCues.Count() then m.subCueIdx = 0
    if m.subCues[m.subCueIdx].s > look then m.subCueIdx = 0
    txt = ""
    i = m.subCueIdx
    while i < m.subCues.Count()
        c = m.subCues[i]
        if look < c.s
            exit while
        else if look <= c.e
            txt = c.t
            m.subCueIdx = i
            exit while
        end if
        i = i + 1
    end while
    if m.subLabel.text <> txt
        m.subLabel.text = txt
        m.subShadow.text = txt
    end if
end sub
sub FlashAV(msg as String)
    m.avInfo.text = msg
    m.avInfo.visible = true
    ShowOSD()
    m.avTimer = CreateObject("roSGNode", "Timer")
    m.avTimer.duration = 3
    m.avTimer.repeat = false
    m.avTimer.ObserveField("fire", "HideAV")
    m.avTimer.control = "start"
end sub
sub HideAV(event as Object)
    m.avInfo.visible = false
end sub
sub ShowOSD()
    if m.osdMode = "live"
        m.osd.visible = false
        if m.osdTimer <> invalid
            m.osdTimer.control = "stop"
            m.osdTimer = invalid
        end if
        return
    end if
    if m.top.displayMode = "embedded"
        m.osd.visible = false
        return
    end if
    m.osd.visible = true
    if m.osdTimer <> invalid then m.osdTimer.control = "stop"
    m.osdTimer = CreateObject("roSGNode", "Timer")
    m.osdTimer.duration = 4
    m.osdTimer.repeat   = false
    m.osdTimer.ObserveField("fire", "HideOSD")
    m.osdTimer.control  = "start"
end sub
sub HideOSD(event as Object)
    m.osd.visible = false
end sub
sub OnVideoState(event as Object)
    state = event.GetData()
    if m.osdMode = "live" and m.localLiveActive
        currentState = SafeStr(m.video.state)
        if SafeStr(state) <> currentState
            print "[Praxi][TV Local] Evento de estado obsoleto descartado | recibido=" + SafeStr(state) + " | actual=" + currentState + " | alternativa=" + (m.localLiveIndex + 1).ToStr() + "/" + m.localLiveUrls.Count().ToStr() + " | intento=" + m.localLiveAttempt.ToStr()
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
        opGen = m.vodGen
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
        if m.livePrebufferTimer <> invalid then m.livePrebufferTimer.control = "stop"
        LiveStallDisarm()
    end if
    if m.osdMode = "live"
        if state = "playing" then LiveStallDisarm()
        if state = "error" and m.video.state = "error"
            if m.localLiveActive then LocalLivePublishMetrics()
            CaptureLivePlaybackError("error informado por el reproductor", previousState)
        end if
        if m.localLiveActive and state = "error" and m.video.state = "error"
            errorCode = m.video.errorCode
            if errorCode = invalid then errorCode = 0
            fase = "antes de playing"
            if m.localLiveEverPlayed then fase = "posterior a playing"
            print "[Praxi][TV Local] Falló alternativa " + (m.localLiveIndex + 1).ToStr() + "/" + m.localLiveUrls.Count().ToStr() + " | fuente=" + LocalLiveSourceCodeAt(m.localLiveSourceCodes, m.localLiveIndex) + " | canal=" + SafeStr(m.top.channelName) + " | error=" + errorCode.ToStr() + " | fase=" + fase
            if TryNextLocalLiveUrl() then return
            FinishLocalLiveFailure(errorCode)
            return
        end if
    end if
    if m.osdMode = "vod" and m.vodPlaybackState = "PLAYBACK_FAILED"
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
    if state = "playing" and m.osdMode = "vod" and m.audioTracksLoggedGeneration <> m.vodGen
        m.audioTracksLoggedGeneration = m.vodGen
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
    RenderSubAt(posn)
    if m.vodDuration = invalid or m.vodDuration <= 0 then return
    if not m.osd.visible then return
    frac = posn / m.vodDuration
    if frac < 0 then frac = 0
    if frac > 1 then frac = 1
    m.progressFill.width = Int(1500 * frac)
    m.osdProgram.text = FmtTime(posn) + " / " + FmtTime(m.vodDuration)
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
        StopVodStartupWatchdog()
        if m.localLiveStartTimer <> invalid then m.localLiveStartTimer.control = "stop"
        m.localLiveStartGeneration = -1
        LiveStallDisarm()
        m.localLiveActive = false
        if m.osdTimer <> invalid
            m.osdTimer.control = "stop"
            m.osdTimer = invalid
        end if
        if m.avTimer <> invalid
            m.avTimer.control = "stop"
            m.avTimer = invalid
        end if
        m.osd.visible = false
        m.avInfo.visible = false
        m.vodGen = m.vodGen + 1
        m.liveGen = m.liveGen + 1
        m.acceptLiveVideoEvents = false
        if m.vodPlaybackState <> "PLAYBACK_FAILED" then SetVodPlaybackState("PLAYBACK_CANCELLED")
        if m.livePrebufferTimer <> invalid then m.livePrebufferTimer.control = "stop"
        m.livePrebufferPending = false
        SetBrandLoading(false)
        m.video.control = "stop"
        m.video.content = invalid
        SubOff()
        m.subLangIdx = -1
    end if
end sub
sub SetVodPlaybackState(value as String)
    m.vodPlaybackState = value
    m.top.vodPlaybackState = value
end sub

sub StartVodStartupWatchdog(seconds as Integer, stage as String)
    if m.vodStartupTimer = invalid
        m.vodStartupTimer = CreateObject("roSGNode", "Timer")
        if m.vodStartupTimer = invalid then return
        m.vodStartupTimer.ObserveField("fire", "OnVodStartupTimeout")
    end if
    m.vodStartupTimer.control = "stop"
    m.vodStartupTimer.duration = seconds
    m.vodStartupTimer.repeat = false
    m.vodStartupGeneration = m.vodGen
    m.vodStartupStage = stage
    m.vodStartupTimer.control = "start"
end sub

sub StopVodStartupWatchdog()
    if m.vodStartupTimer <> invalid then m.vodStartupTimer.control = "stop"
    m.vodStartupStage = ""
end sub

sub OnVodStartupTimeout(event as Object)
    timer = event.GetRoSGNode()
    if timer = invalid or m.vodStartupTimer = invalid then return
    if not timer.isSameNode(m.vodStartupTimer) then return
    if m.vodStartupGeneration <> m.vodGen then return
    if m.osdMode <> "vod" or m.vodPlaybackState <> "PLAYBACK_LOADING" then return
    stage = m.vodStartupStage
    FailVodStartup("Tiempo agotado durante " + stage)
end sub

sub FailVodStartup(reason as String)
    StopVodStartupWatchdog()
    PraxiAudioTrackLog("Fallo controlado: " + reason, "VOD")
    m.vodGen = m.vodGen + 1
    if m.livePrebufferTimer <> invalid then m.livePrebufferTimer.control = "stop"
    m.livePrebufferPending = false
    m.playingVod = false
    SetVodPlaybackState("PLAYBACK_FAILED")
    m.top.lastErrorMessage = reason
    m.top.lastErrorDetail = reason
    m.video.control = "stop"
    m.video.content = invalid
    m.spinner.visible = false
    SetBrandLoading(false)
    m.top.state = "error"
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

' Los campos de segmento del reproductor pueden conservar valores de un intento anterior.
' Si llegan idénticos al error registrado antes, se marca para no interpretarlos como datos nuevos.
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

    errorKey = m.vodGen.ToStr() + ":" + errorCode.ToStr() + ":" + message
    if errorKey <> m.lastLoggedVodErrorKey
        m.lastLoggedVodErrorKey = errorKey
        stage = SafeStr(m.vodStartupStage)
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
