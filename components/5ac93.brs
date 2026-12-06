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
    m.liveOsd     = m.top.FindNode("liveOsd")
    m.liveOsdLogo = m.top.FindNode("liveOsdLogo")
    m.liveOsdTitle = m.top.FindNode("liveOsdTitle")
    m.liveOsdCategory = m.top.FindNode("liveOsdCategory")
    m.liveStatus = m.top.FindNode("liveStatus")
    m.liveStatusLabel = m.top.FindNode("liveStatusLabel")
    m.osdTitle    = m.top.FindNode("osdTitle")
    m.osdProgram  = m.top.FindNode("osdProgram")
    m.osdLogo     = m.top.FindNode("osdLogo")
    m.osdCategory = m.top.FindNode("osdCategory")
    m.vodProviderBadge = m.top.FindNode("vodProviderBadge")
    m.osdClock    = m.top.FindNode("osdClock")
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
    m.slbTask    = invalid
    m.licTask    = invalid
    m.streamTask = invalid
    m.probeTask  = invalid
    m.proxyTask  = invalid
    m.slbData    = invalid
    m.liveAddr   = invalid
    m.streamHeaders = invalid
    m.lastDirectUrl = ""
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
    m.clockTimer = CreateObject("roSGNode", "Timer")
    m.clockTimer.duration = 15
    m.clockTimer.repeat   = true
    m.clockTimer.ObserveField("fire", "UpdateClock")
    m.clockTimer.control  = "start"
    m.playingVod   = false
    m.vodUrls      = invalid
    m.vodUrlIdx    = 0
    m.slbDataVod   = invalid
    m.vodLicense   = invalid
    m.vodMediaCode = ""
    m.vodVariants = []
    m.vodVariantIdx = 0
    m.vodProbeAttempt = 0
    m.vodFallbackTimer = invalid
    m.vodIgnoreTerminal = false
    m.hardwareInfo = Hardware_Detect()
    m.video.ObserveField("state", "OnVideoState")
    m.video.ObserveField("errorMsg", "OnVideoErrorInfo")
    m.video.ObserveField("bufferingStatus", "OnLiveBufferingStatusChanged")
    m.video.ObserveField("position", "OnPosition")
    m.video.ObserveField("videoFormat", "OnVideoFormat")
    m.video.ObserveField("audioFormat", "OnAudioFormat")
    m.video.ObserveField("availableAudioTracks", "OnAvailableAudioTracks")
    m.audioAutoDone = true
    m.top.ObserveField("channelCode",  "OnChannelCodeSet")
    m.top.ObserveField("vodContentId", "OnVodContentSet")
    m.top.ObserveField("vodProviderId", "OnVodProviderId")
    m.top.ObserveField("vodUrl",       "OnVodUrlSet")
    m.top.ObserveField("control",      "OnControlChanged")
    m.top.ObserveField("poke",         "OnPoke")
    m.top.ObserveField("transport",    "OnTransport")
    m.top.ObserveField("displayMode",  "OnDisplayMode")
    m.liveOsdFavGroup = m.top.FindNode("liveOsdFavGroup")
    m.top.ObserveField("statusMessage", "OnStatusMessage")
    m.top.ObserveField("isFavorite", "OnFavoriteChanged")
    m.vodDuration = 0
    m.localLiveUrls = []
    m.localLiveIndex = -1
    m.localLiveActive = false
    m.localLiveTimer = CreateObject("roSGNode", "Timer")
    m.localLiveTimer.duration = 15
    m.localLiveTimer.repeat = false
    m.localLiveTimer.ObserveField("fire", "OnLocalLiveTimeout")
    m.liveValidationTimer = CreateObject("roSGNode", "Timer")
    m.liveValidationTimer.duration = 5
    m.liveValidationTimer.repeat = true
    m.liveValidationTimer.ObserveField("fire", "OnLiveValidationTimeout")
    m.liveValidationDoneGeneration = -1
    m.liveValidationMissingAudioSamples = 0
    m.liveValidationMissingVideoSamples = 0
    m.liveAudioLastStatus = "unknown"
    m.livePrebufferPending = false
    m.livePrebufferGeneration = -1
    m.livePrebufferTimer = CreateObject("roSGNode", "Timer")
    m.livePrebufferTimer.duration = 8
    m.livePrebufferTimer.repeat = false
    m.livePrebufferTimer.ObserveField("fire", "OnLivePrebufferTimeout")
    m.vodStartupTimer = CreateObject("roSGNode", "Timer")
    m.vodStartupTimer.duration = 30
    m.vodStartupTimer.repeat = false
    m.vodStartupTimer.ObserveField("fire", "OnVodStartupTimeout")
    m.vodStartupGeneration = -1
    m.vodStartupStage = ""
    m.lastLoggedVodErrorKey = ""
end sub
sub OnFavoriteChanged(event as Object)
    isFav = (event.GetData() = true)
    if m.liveOsdFavGroup <> invalid
        m.liveOsdFavGroup.visible = isFav
        if m.liveOsdCategory <> invalid
            m.liveOsdCategory.translation = Tern(isFav, [446, 929], [298, 929])
            m.liveOsdCategory.width = Tern(isFav, 560, 708)
        end if
    end if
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
sub OnDisplayMode(event as Object)
    mode = SafeStr(event.GetData())
    if mode = "embedded"
        ' Vista pequeña: mismo cuadro que el marco de la guía de TV (1152x648 en 0,216).
        m.playerBg.translation = [0, 216]
        m.playerBg.width = 1152
        m.playerBg.height = 648
        m.video.translation = [0, 216]
        m.video.width = 1152
        m.video.height = 648
        m.osd.visible = false
        m.liveOsd.visible = false
        ' La barra de estado se centra dentro del cuadro pequeño (misma barra que en pantalla completa).
        m.liveStatus.translation = [196, 782]
        m.liveStatusLabel.translation = [220, 782]
        m.spinner.translation = [536, 490]
    else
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
    if m.liveValidationTimer <> invalid then m.liveValidationTimer.control = "stop"
    if m.localLiveTimer <> invalid then m.localLiveTimer.control = "stop"
    if m.proxyTask <> invalid
        m.proxyTask.control = "STOP"
        m.proxyTask = invalid
    end if
    if m.tvplusTask <> invalid
        m.tvplusTask.control = "STOP"
        m.tvplusTask = invalid
    end if
    if m.probeTask <> invalid
        m.probeTask.control = "STOP"
        m.probeTask = invalid
    end if
end sub

sub OnVodContentSet(event as Object)
    contentId = event.GetData()
    if contentId = "" then return
    mediaKind = "película"
    if SafeStr(m.top.vodSeriesContentId) <> "" then mediaKind = "episodio de serie"
    PraxiAudioTrackLog("Inicio de reproducción: " + mediaKind, "VOD")
    m.previousVideoState = "none"
    StopLivePlaybackForVod()
    StopVodStartupWatchdog()
    m.vodGen = m.vodGen + 1
    m.audioTracksLoggedGeneration = -1
    m.audioTrackIdx = -1
    m.subtitleTrackIdx = -1
    m.livePrebufferPending = false
    if m.livePrebufferTimer <> invalid then m.livePrebufferTimer.control = "stop"
    m.video.control = "stop"
    m.video.content = invalid
    m.video.visible = false
    m.video.visible = false
    SetVodPlaybackState("PLAYBACK_LOADING")
    StartVodStartupWatchdog(25, "consulta de licencia")
    ClearPlaybackError()
    m.acceptLiveVideoEvents = false
    m.osdMode = "vod"
    m.top.detectedVideoCodec = ""
    m.liveOsd.visible = false
    m.spinner.visible = false
    SetBrandLoading(true)
    m.osdTitle.text    = m.top.channelName
    m.osdCategory.text = SafeStr(m.top.channelCategory)
    providerId = SafeStr(m.top.vodProviderId)
    m.vodProviderBadge.text = Tern(providerId <> "", PraxiProviderCode(providerId), "")
    m.vodProviderBadge.color = PraxiProviderColor(providerId)
    m.vodProviderBadge.visible = (providerId <> "")
    m.osdChNumber.text = ""
    m.osdLogo.uri       = SafeStr(m.top.channelLogo)
    m.liveBadge.visible = false
    m.liveBadgeLbl.visible = false
    m.directoBadge.visible = false
    m.directoLbl.visible = false
    m.progressFill.visible = false
    backHint = m.top.FindNode("backHint")
    if backHint <> invalid then backHint.text = "OK: Pausar / anuncio   ·   *: Servidor   ·   ◀/▶: Avanzar   ·   Atrás: Salir"
    m.vodUrls    = invalid
    m.slbDataVod = invalid
    m.vodLicense = invalid
    columnId = m.top.columnId
    if columnId = invalid then columnId = 87026
    seriesContentId = SafeStr(m.top.vodSeriesContentId)   ' "" = película; <serie> = episodio
    op = "playVod"
    args = { contentId: contentId, columnId: columnId }
    if IsValidStr(seriesContentId)
        op = "playVodEp"
        args.seriesContentId = seriesContentId
    end if
    slb = Api_OpTask("slbInfo", {})
    lic = Api_OpTask(op, args)
    if slb = invalid or lic = invalid
        FailVodStartup("No se pudieron iniciar las consultas de reproducción")
        return
    end if
    slb.generation = m.vodGen
    lic.generation = m.vodGen
    if m.slbTask <> invalid then m.slbTask.control = "STOP"
    m.slbTask = slb
    m.slbTask.ObserveField("rawResp", "OnVodSlbResp")
    m.slbTask.ObserveField("error",   "OnVodStreamError")
    m.slbTask.control = "RUN"
    if m.licTask <> invalid then m.licTask.control = "STOP"
    m.licTask = lic
    m.licTask.ObserveField("rawResp", "OnVodLicResp")
    m.licTask.ObserveField("error",   "OnVodStreamError")
    m.licTask.control = "RUN"
end sub
sub OnVodSlbResp(event as Object)
    src = event.GetRoSGNode()
    if src = invalid or src.generation <> m.vodGen then return
    data = Api_ParseOp(event.GetData())
    PraxiAudioTrackLog("Respuesta de servidores CDN recibida", "VOD")
    if data = invalid or data.cdn_list = invalid
        FailVodStartup("Respuesta de servidores CDN inválida")
        return
    end if
    m.slbDataVod = data
    TryStartVod()
end sub
sub OnVodLicResp(event as Object)
    src = event.GetRoSGNode()
    if src = invalid or src.generation <> m.vodGen then return
    lic = ExtractVodLicense(Api_ParseOp(event.GetData()))
    if lic <> invalid then PraxiAudioTrackLog("Licencia recibida · variantes=" + lic.variants.Count().ToStr() + " · subtítulos=" + lic.subs.Count().ToStr(), "VOD")
    if lic = invalid
        FailVodStartup("Respuesta de licencia o fuentes inválida")
        return
    end if
    m.vodVariants  = lic.variants
    m.vodLicense   = lic.variants
    m.vodSubs      = lic.subs        ' [{lang, url}] subtítulos .srt externos
    m.vodDuration  = lic.duration
    TryStartVod()
end sub
function ExtractVodLicense(data as Object) as Dynamic
    if data = invalid or data.episodeList = invalid or data.episodeList.Count() = 0 then return invalid
    ep = data.episodeList[0]
    if ep.totalMovieList = invalid or ep.totalMovieList.Count() = 0 then return invalid
    subs = []
    if ep.subtitleList <> invalid
        for each s in ep.subtitleList
            if s.file <> invalid and s.file.Count() > 0
                subs.Push({ lang: SafeStr(s.language), url: SafeStr(s.file[0].url) })
            end if
        end for
    end if
    variants = []
    seen = {}
    duration = 0
    for each tm in ep.totalMovieList
        if tm.movieList <> invalid
            for each mv in tm.movieList
                mediaCode = SafeStr(mv.contentId)
                license = ""
                if mv.licenseList <> invalid and mv.licenseList.Count() > 0
                    license = SafeStr(mv.licenseList[0].license)
                end if
                if mediaCode <> "" and license <> "" and seen[mediaCode] = invalid
                    seen[mediaCode] = true
                    codec = Hardware_CodecFromMetadata(mv)
                    if codec = "" then codec = Hardware_CodecFromMetadata(tm)
                    if codec = "" then codec = Hardware_CodecFromMetadata(ep)
                    itemDuration = VodDurationOf(mv, ep)
                    if duration = 0 and itemDuration > 0 then duration = itemDuration
                    variants.Push({ mediaCode: mediaCode, license: license, codec: codec, duration: itemDuration })
                end if
            end for
        end if
    end for
    if variants.Count() = 0 then return invalid
    return { variants: variants, subs: subs, duration: duration }
end function
function VodDurationOf(mv as Object, ep as Object) as Integer
    for each src in [mv, ep]
        for each k in ["duration", "timeLen", "totalTime", "time", "playTime", "length"]
            v = src[k]
            if v <> invalid
                n = Int(Val(SafeStr(v)))
                if n > 0 then return n
            end if
        end for
    end for
    return 0
end function
sub TryStartVod()
    if m.slbDataVod = invalid or m.vodLicense = invalid then return
    k = v4a21()
    if k = invalid
        FailVodStartup("No se pudo obtener la configuración de reproducción")
        return
    end if
    ca = invalid
    hosts = []
    for each entry in m.slbDataVod.cdn_list
        if entry.tag = "vod"
            if ca = invalid and entry.url_list <> invalid and entry.url_list.Count() > 0
                ca = entry.url_list[0].url
            end if
            if IsValidStr(entry.main_addr)
                hosts.Push(HostOf(entry.main_addr))
            end if
        end if
    end for
    if ca = invalid or hosts.Count() = 0
        FailVodStartup("No hay servidores disponibles para esta fuente")
        return
    end if
    playableAvc = []
    playableOther = []
    for each variant in m.vodVariants
        urls = []
        format = ""
        for each host in hosts
            url = v4a28(k.vodUrl, { host: host, code: variant.mediaCode })
            if format = "" then format = StreamFormatForUrl(url)
            urls.Push(url)
        end for
        cStr = LCase(SafeStr(variant.codec) + " " + SafeStr(variant.mediaCode))
        is4K = (Instr(1, cStr, "2160") > 0 or Instr(1, cStr, "4k") > 0 or Instr(1, cStr, "uhd") > 0)
        supported = Hardware_CodecSupported(m.hardwareInfo, SafeStr(variant.codec))
        if format <> "" and supported <> false and not is4K
            entryObj = { mediaCode: variant.mediaCode, codec: variant.codec, duration: variant.duration, urls: urls, headers: StreamHeaders(k, ca, variant.license), format: format }
            if SafeStr(variant.codec) = "H.264/AVC"
                playableAvc.Push(entryObj)
            else
                playableOther.Push(entryObj)
            end if
        end if
    end for
    playable = []
    for each pItem in playableAvc
        playable.Push(pItem)
    end for
    for each pItem in playableOther
        playable.Push(pItem)
    end for
    if playable.Count() = 0
        FailVodStartup("No hay una variante compatible para reproducir")
        return
    end if
    PraxiAudioTrackLog("Fuentes compatibles=" + playable.Count().ToStr() + " · servidores CDN=" + hosts.Count().ToStr(), "VOD")
    m.vodVariants = playable
    m.vodVariantIdx = 0
    m.vodUrlIdx = 0
    PlayVodUrl()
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
sub PlayVodUrl()
    if m.vodVariants = invalid or m.vodVariantIdx < 0 or m.vodVariantIdx >= m.vodVariants.Count()
        FailVodStartup("No hay una fuente de reproducción disponible")
        return
    end if
    StartVodStartupWatchdog(30, "verificación de fuente")
    variant = m.vodVariants[m.vodVariantIdx]
    PraxiAudioTrackLog("Verificación de fuente iniciada · variante " + (m.vodVariantIdx + 1).ToStr() + "/" + m.vodVariants.Count().ToStr() + " · URLs=" + variant.urls.Count().ToStr() + " · formato=" + SafeStr(variant.format) + " · codec=" + SafeStr(variant.codec), "VOD")
    m.vodUrls = variant.urls
    m.vodHeaders = variant.headers
    m.vodDuration = variant.duration
    if SafeStr(variant.codec) <> "" then m.top.detectedVideoCodec = SafeStr(variant.codec)
    if m.probeTask <> invalid then m.probeTask.control = "STOP"
    m.vodProbeAttempt = m.vodProbeAttempt + 1
    m.probeTask = createObject("roSGNode", "ProbeTask")
    if m.probeTask = invalid
        FailVodStartup("No se pudo iniciar la verificación de la fuente")
        return
    end if
    m.probeTask.generation = m.vodGen
    m.probeTask.attempt = m.vodProbeAttempt
    m.probeTask.ObserveField("okUrl", "OnVodHostPicked")
    m.probeTask.urls    = m.vodUrls
    m.probeTask.headers = m.vodHeaders
    m.probeTask.control = "RUN"
end sub
sub OnVodHostPicked(event as Object)
    src = event.GetRoSGNode()
    if src = invalid or src.generation <> m.vodGen or src.attempt <> m.vodProbeAttempt then return
    url = SafeStr(event.GetData())
    if url = ""
        FailVodStartup("No se encontró una URL de reproducción disponible")
        return
    end if
    m.vodUrlIdx = 0
    for i = 0 to m.vodUrls.Count() - 1
        if m.vodUrls[i] = url then m.vodUrlIdx = i
    end for
    m.spinner.visible = false
    m.playingVod = true
    PraxiAudioTrackLog("Fuente validada · URL seleccionada " + (m.vodUrlIdx + 1).ToStr() + "/" + m.vodUrls.Count().ToStr() + " · iniciando Video", "VOD")
    PlayUrl(url, m.vodHeaders, false, m.vodVariants[m.vodVariantIdx].format)
end sub
sub PlayVodUrlAt(idx as Integer)
    if m.vodUrls = invalid or idx < 0 or idx >= m.vodUrls.Count()
        FailVodStartup("La fuente alternativa no está disponible")
        return
    end if
    m.playingVod = true
    PraxiAudioTrackLog("Reintento con URL alternativa " + (idx + 1).ToStr() + "/" + m.vodUrls.Count().ToStr(), "VOD")
    PlayUrl(m.vodUrls[idx], m.vodHeaders, false, m.vodVariants[m.vodVariantIdx].format)
end sub
function TryNextVodVariant(reason as String) as Boolean
    nextIdx = m.vodVariantIdx + 1
    if m.vodVariants = invalid then return false
    if nextIdx >= m.vodVariants.Count() then return false
    m.vodVariantIdx = nextIdx
    PraxiAudioTrackLog("Cambio automático de variante · motivo=" + reason + " · variante " + (nextIdx + 1).ToStr() + "/" + m.vodVariants.Count().ToStr(), "VOD")
    m.vodUrlIdx = 0
    m.vodIgnoreTerminal = true
    m.playingVod = false
    SetVodPlaybackState("PLAYBACK_LOADING")
    m.spinner.visible = false
    SetBrandLoading(true)
    if m.vodFallbackTimer <> invalid then m.vodFallbackTimer.control = "stop"
    m.vodFallbackTimer = CreateObject("roSGNode", "Timer")
    m.vodFallbackTimer.duration = 0.25
    m.vodFallbackTimer.repeat = false
    m.vodFallbackTimer.ObserveField("fire", "OnVodFallbackTimer")
    m.vodFallbackTimer.control = "start"
    return true
end function
sub OnVodFallbackTimer(event as Object)
    if m.vodFallbackTimer <> invalid then m.vodFallbackTimer.control = "stop"
    m.vodFallbackTimer = invalid
    PlayVodUrl()
end sub
function LangName(code as String) as String
    c = LCase(code)
    if c = "es" or c = "spa" or Left(c, 3) = "es-" then return "Español"
    if c = "en" or c = "eng" then return "English"
    if c = "pt" or c = "por" then return "Português"
    if c = "fr" or c = "fra" then return "Français"
    if c = "" then return "Idioma"
    return UCase(code)
end function

' Respaldo de idioma: latino primero, español después, entre las pistas que reporta el reproductor.
function VodSpanishTrackRank(track as Object) as Integer
    lang = LCase(SafeStr(track.Language)).Replace("_", "-")
    name = LCase(SafeStr(track.Name))
    if lang = "es-419" or Instr(1, name, "latino") > 0 then return 2
    if lang = "es" or lang = "spa" or Left(lang, 3) = "es-" then return 1
    if Instr(1, name, "español") > 0 or Instr(1, name, "espanol") > 0 or Instr(1, name, "castellano") > 0 then return 1
    return 0
end function

sub PreferSpanishAudio()
    tracks = m.video.availableAudioTracks
    if tracks = invalid or tracks.Count() = 0 then return
    m.audioAutoDone = true
    bestIdx = -1
    bestRank = 0
    for i = 0 to tracks.Count() - 1
        r = VodSpanishTrackRank(tracks[i])
        if r > bestRank and SafeStr(tracks[i].Track) <> ""
            bestRank = r
            bestIdx = i
        end if
    end for
    if bestIdx < 0 then return
    current = SafeStr(m.video.currentAudioTrack)
    for i = 0 to tracks.Count() - 1
        if SafeStr(tracks[i].Track) = current and VodSpanishTrackRank(tracks[i]) >= bestRank then return
    end for
    m.video.audioTrack = tracks[bestIdx].Track
    m.audioTrackIdx = bestIdx
    PraxiAudioTrackLog("Pista en español elegida: " + SafeStr(tracks[bestIdx].Language) + " " + SafeStr(tracks[bestIdx].Name))
end sub

sub OnAvailableAudioTracks(event as Object)
    if m.video.state = "playing" and m.osdMode = "vod" and m.audioAutoDone <> true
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
            code = PraxiProviderCode(providerId)
            if code <> "??" then sourceCode = code
        end if
    end if
    title = SafeStr(m.top.vodTitle)
    if title = "" then title = SafeStr(m.top.channelName)
    if sourceCode = "" then sourceCode = "--"
    if title = "" then title = "--" else title = Left(title, 7)
    line = "[" + sourceCode + "] [" + title + "] " + message
    print line
    PraxiAppendLogEntry(line, category)
end sub

function PraxiLogTimestamp() as String
    dt = CreateObject("roDateTime")
    dt.ToLocalTime()
    return Right("0" + dt.GetDayOfMonth().ToStr(), 2) + "/" + Right("0" + dt.GetMonth().ToStr(), 2) + " " + Right("0" + dt.GetHours().ToStr(), 2) + ":" + Right("0" + dt.GetMinutes().ToStr(), 2) + ":" + Right("0" + dt.GetSeconds().ToStr(), 2)
end function

' Comparte el mismo anillo de 90 registros que los logs de proveedores.
sub PraxiAppendLogEntry(line as String, category = "TV" as String)
    reg = CreateObject("roRegistrySection", "PraxiLogs")
    seqText = reg.Read("seq")
    seq = 0
    if seqText <> "" then seq = Val(seqText)
    if reg.Read("ring90Start") = ""
        if seq > 0
            firstOld = seq - 29
            if firstOld < 1 then firstOld = 1
            for oldSeq = firstOld to seq
                oldLine = reg.Read("entry" + (oldSeq mod 30).ToStr())
                if oldLine <> "" then reg.Write("entry90_" + (oldSeq mod 90).ToStr(), oldLine)
            end for
        end if
        reg.Write("ring90Start", (seq + 1).ToStr())
    end if
    seq = seq + 1
    slot = seq mod 90
    stampedLine = PraxiLogTimestamp() + " " + line
    reg.Write("entry90_" + slot.ToStr(), stampedLine)
    reg.Write("cat90_" + slot.ToStr(), category)
    reg.Write("seq", seq.ToStr())
    reg.Flush()
end sub
sub OnChannelCodeSet(event as Object)
    channelCode = event.GetData()
    if channelCode = "" then return
    m.livePrebufferPending = false
    if m.livePrebufferTimer <> invalid then m.livePrebufferTimer.control = "stop"
    if m.liveValidationTimer <> invalid then m.liveValidationTimer.control = "stop"
    m.top.liveValidationResult = invalid
    m.liveValidationDoneGeneration = -1
    m.liveValidationMissingAudioSamples = 0
    m.liveValidationMissingVideoSamples = 0
    m.liveAudioLastStatus = "unknown"
    StopVodStartupWatchdog()
    m.liveGen = m.top.requestGeneration
    m.vodGen = m.vodGen + 1
    if m.probeTask <> invalid
        m.probeTask.control = "STOP"
        m.probeTask = invalid
    end if
    if m.vodFallbackTimer <> invalid
        m.vodFallbackTimer.control = "stop"
        m.vodFallbackTimer = invalid
    end if
    m.acceptLiveVideoEvents = false
    m.video.control = "stop"
    m.video.content = invalid
    m.video.visible = false
    m.playGeneration = m.playGeneration + 1
    m.playStartedAt = CreateObject("roDateTime").AsSeconds()
    m.osdMode = "live"
    SetBrandLoading(false)
    m.top.statusMessage = ""
    m.osd.visible = false
    m.spinner.visible = true
    m.liveOsdTitle.text = m.top.channelName
    m.liveOsdCategory.text = SafeStr(m.top.channelCategory)
    m.liveOsdLogo.uri = SafeStr(m.top.channelLogo)
    m.osdTitle.text    = m.top.channelName
    m.osdCategory.text = SafeStr(m.top.channelCategory)
    m.osdChNumber.text = "Canal " + SafeStr(m.top.channelNumber)
    m.osdLogo.uri       = SafeStr(m.top.channelLogo)
    m.liveBadge.visible = true
    m.liveBadgeLbl.visible = true
    m.directoBadge.visible = true
    m.directoLbl.visible = true
    m.progressFill.visible = true
    m.slbData  = invalid
    m.liveAddr = invalid
    m.localLiveActive = false
    m.localLiveUrls = []
    m.localLiveIndex = -1
    if m.localLiveTimer <> invalid then m.localLiveTimer.control = "stop"
    if m.top.localLiveUrls <> invalid and m.top.localLiveUrls.Count() > 0
        m.localLiveUrls = m.top.localLiveUrls
        m.localLiveActive = true
        m.localLiveIndex = 0
        m.top.vodHeaders = invalid
        m.top.localLiveExhausted = false
        PlayLocalLiveUrlAt(0)
        return
    end if
    if Left(channelCode, 13) = "DIRECT_MULTI:"
        rawList = Mid(channelCode, 14)
        candUrls = rawList.Split("|")
        httpUrls = []
        tvplusSlug = ""
        for each cu in candUrls
            if Left(cu, 7) = "TVPLUS:"
                if tvplusSlug = "" then tvplusSlug = Mid(cu, 8)
            else if cu <> ""
                httpUrls.Push(cu)
            end if
        end for
        m.liveMultiUrls = httpUrls
        m.liveTvPlusSlug = tvplusSlug
        if httpUrls.Count() > 0
            if m.probeTask <> invalid then m.probeTask.control = "STOP"
            m.probeTask = createObject("roSGNode", "ProbeTask")
            m.probeTask.generation = m.liveGen
            m.probeTask.attempt = 1
            m.probeTask.ObserveField("okUrl", "OnLiveMultiHostPicked")
            m.probeTask.urls = httpUrls
            m.probeTask.headers = {}
            m.probeTask.control = "RUN"
            return
        else if tvplusSlug <> ""
            StartTvPlusLiveResolve(tvplusSlug)
            return
        end if
    end if
    if Left(channelCode, 7) = "DIRECT:"
        directUrl = Mid(channelCode, 8)
        m.spinner.visible = false
        fmt = StreamFormatForUrl(directUrl)
        if fmt = "" then fmt = "hls"
        PlayUrl(directUrl, invalid, true, fmt)
        return
    end if
    columnId = m.top.columnId
    if columnId = invalid then columnId = 76182
    slb = Api_OpTask("slbInfo", {})
    lic = Api_OpTask("startPlayLive", { channelCode: channelCode, columnId: columnId })
    if slb = invalid or lic = invalid
        m.top.stateGeneration = m.liveGen
        m.top.state = "error"
        return
    end if
    slb.generation = m.liveGen
    lic.generation = m.liveGen
    if m.slbTask <> invalid then m.slbTask.control = "STOP"
    m.slbTask = slb
    m.slbTask.ObserveField("rawResp", "OnSlbResp")
    m.slbTask.ObserveField("error",   "OnStreamError")
    m.slbTask.control = "RUN"
    if m.licTask <> invalid then m.licTask.control = "STOP"
    m.licTask = lic
    m.licTask.ObserveField("rawResp", "OnLicResp")
    m.licTask.ObserveField("error",   "OnStreamError")
    m.licTask.control = "RUN"
end sub
' Precarga de 8 s antes de reproducir: TV en vivo, películas, series y fuentes Portal.
sub StartPrebuffer(isLive as Boolean)
    if m.video = invalid then return
    m.livePrebufferPending = true
    m.livePrebufferIsLive = isLive
    m.livePrebufferGeneration = PrebufferGeneration()
    if m.livePrebufferTimer <> invalid
        m.livePrebufferTimer.control = "stop"
        m.livePrebufferTimer.duration = 8
        m.livePrebufferTimer.control = "start"
    end if
    modo = "VOD"
    if isLive then modo = "TV"
    print "[Praxi][" + modo + "] Precarga iniciada; esperando bufferingStatus.prebufferDone (máximo 8 s)"
    m.video.control = "prebuffer"
end sub

' Generación de la reproducción que inició la precarga (TV: liveGen; VOD: vodGen).
function PrebufferGeneration()
    if m.livePrebufferIsLive <> true then return m.vodGen
    return m.liveGen
end function

' Estas funciones sirven a TV y VOD; cada precarga se identifica por livePrebufferPending y su generación.
sub OnLiveBufferingStatusChanged(event as Object)
    if not m.livePrebufferPending then return
    if m.livePrebufferGeneration <> PrebufferGeneration() then return
    status = event.GetData()
    if status = invalid then return
    if status.prebufferDone = true then StartLivePlayback()
end sub

sub OnLivePrebufferTimeout(event as Object)
    if not m.livePrebufferPending then return
    if m.livePrebufferGeneration <> PrebufferGeneration() then return
    print "[Praxi] Precarga excedió 8 s; inicio de respaldo para evitar espera indefinida"
    StartLivePlayback()
end sub

sub StartLivePlayback()
    if not m.livePrebufferPending then return
    if m.livePrebufferGeneration <> PrebufferGeneration() then return
    m.livePrebufferPending = false
    if m.livePrebufferTimer <> invalid then m.livePrebufferTimer.control = "stop"
    m.video.control = "play"
    ' El límite de 15 s por URL ya corre desde PlayLocalLiveUrlAt().
    ' No reiniciarlo al terminar la precarga.
    ShowOSD()
end sub

sub PlayLocalLiveUrlAt(index as Integer)
    if m.localLiveUrls = invalid or index < 0 or index >= m.localLiveUrls.Count() then return
    m.localLiveIndex = index
    url = SafeStr(m.localLiveUrls[index]).Trim()
    if not (Left(LCase(url), 7) = "http://" or Left(LCase(url), 8) = "https://") then return
    if m.localLiveTimer <> invalid
        m.localLiveTimer.control = "stop"
        m.localLiveTimer.duration = 15
        m.localLiveTimer.control = "start"
    end if
    m.livePrebufferPending = false
    if m.livePrebufferTimer <> invalid then m.livePrebufferTimer.control = "stop"
    m.spinner.visible = true
    m.top.statusMessage = ""
    m.top.vodHeaders = invalid
    m.video.control = "stop"
    m.video.content = invalid
    agent = CreateObject("roHttpAgent")
    m.video.SetHttpAgent(agent)
    m.video.enableTrickPlay = false
    m.acceptLiveVideoEvents = true
    content = CreateObject("roSGNode", "ContentNode")
    content.url = url
    content.streamFormat = "hls"
    content.title = SafeStr(m.top.channelName)
    content.live = true
    content.playStart = 0
    m.video.visible = true
    m.video.content = content
    print "[Praxi][TV Local] Alternativa " + (index + 1).ToStr() + "/" + m.localLiveUrls.Count().ToStr() + " | canal=" + SafeStr(m.top.channelName) + " | límite=15 s"
    StartPrebuffer(true)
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
    if m.localLiveTimer <> invalid then m.localLiveTimer.control = "stop"
    m.spinner.visible = false
    m.acceptLiveVideoEvents = false
    print "[Praxi][TV Local] Agotadas URLs para: " + SafeStr(m.top.channelName)
    m.video.control = "stop"
    m.video.content = invalid
    m.top.localLiveExhausted = true
    m.top.stateGeneration = m.liveGen
    m.top.state = "error"
end sub

sub OnLiveValidationTimeout(event as Object)
    if m.osdMode <> "live" or not m.acceptLiveVideoEvents then return
    if m.video.state <> "playing" then return
    if m.liveValidationDoneGeneration = m.liveGen then return

    videoFormat = LCase(SafeStr(m.video.videoFormat))
    audioFormat = LCase(SafeStr(m.video.audioFormat))
    audioTracks = m.video.availableAudioTracks
    audioTrackCount = 0
    if audioTracks <> invalid then audioTrackCount = audioTracks.Count()

    if videoFormat = "none"
        m.liveValidationMissingVideoSamples = m.liveValidationMissingVideoSamples + 1
    else
        m.liveValidationMissingVideoSamples = 0
    end if

    audioMissing = (audioFormat = "none" and audioTrackCount = 0)
    if audioMissing
        m.liveValidationMissingAudioSamples = m.liveValidationMissingAudioSamples + 1
        if m.liveAudioLastStatus <> "missing"
            PraxiAudioTrackLog("Sin audio reportado; se volverá a comprobar en 5 s", "TV/Audio")
            m.liveAudioLastStatus = "missing"
        end if
    else
        if m.liveAudioLastStatus = "missing" and (audioTrackCount > 0 or audioFormat <> "")
            PraxiAudioTrackLog("Audio detectado en una comprobación posterior", "TV/Audio")
        end if
        m.liveAudioLastStatus = "present"
        m.liveValidationMissingAudioSamples = 0
    end if

    failureStatus = ""
    failureMessage = ""
    if m.liveValidationMissingVideoSamples >= 3
        failureStatus = "novideo"
        failureMessage = "Este canal no transmite video"
    else if m.liveValidationMissingAudioSamples >= 3
        failureStatus = "noaudio"
        failureMessage = "Este canal no transmite audio"
        PraxiAudioTrackLog("Sin audio confirmado tras 3 comprobaciones", "TV/Audio")
    end if
    if failureStatus = "" then return

    m.liveValidationDoneGeneration = m.liveGen
    if m.liveValidationTimer <> invalid then m.liveValidationTimer.control = "stop"
    m.acceptLiveVideoEvents = false
    m.spinner.visible = false
    m.top.liveValidationResult = {
        channelCode: SafeStr(m.top.channelCode),
        status: failureStatus,
        message: failureMessage,
        generation: m.liveGen
    }
    m.video.control = "stop"
    m.video.content = invalid
    m.top.stateGeneration = m.liveGen
    m.top.state = "livevalidationerror"
end sub

sub OnLocalLiveTimeout(event as Object)
    if not m.localLiveActive or m.osdMode <> "live" then return
    if m.video.state = "playing" then return
    errorCode = m.video.errorCode
    if errorCode = invalid then errorCode = 0
    print "[Praxi][TV Local] Falló alternativa " + (m.localLiveIndex + 1).ToStr() + "/" + m.localLiveUrls.Count().ToStr() + " | canal=" + SafeStr(m.top.channelName) + " | error=" + errorCode.ToStr() + " | timeout=15 s"
    if not TryNextLocalLiveUrl()
        FinishLocalLiveFailure(errorCode)
    end if
end sub

function IsFormatError() as Boolean
    msg = LCase(SafeStr(m.video.errorMsg))
    if Instr(1, msg, "unsupported") > 0 then return true
    if Instr(1, msg, "format") > 0 then return true
    return false
end function
sub OnStreamError(event as Object)
    src = event.GetRoSGNode()
    if src = invalid then return
    if src.generation <> m.liveGen then return
    m.spinner.visible = false
    m.top.stateGeneration = m.liveGen
    m.top.state = "error"
end sub
sub OnVodStreamError(event as Object)
    src = event.GetRoSGNode()
    if src = invalid or src.generation <> m.vodGen then return
    FailVodStartup("La consulta de reproducción no respondió correctamente")
end sub
sub OnSlbResp(event as Object)
    src = event.GetRoSGNode()
    if src = invalid then return
    if src.generation <> m.liveGen then return
    data = Api_ParseOp(event.GetData())
    if data = invalid or data.cdn_list = invalid
        m.top.stateGeneration = m.liveGen
        m.top.state = "error"
        return
    end if
    m.slbData = data
    TryStartPlayback()
end sub
sub OnLicResp(event as Object)
    src = event.GetRoSGNode()
    if src = invalid then return
    if src.generation <> m.liveGen then return
    data = Api_ParseOp(event.GetData())
    if data = invalid or data.liveAddressList = invalid or data.liveAddressList.Count() = 0
        m.top.stateGeneration = m.liveGen
        m.top.state = "error"
        return
    end if
    m.liveAddr = data.liveAddressList[0]
    TryStartPlayback()
end sub
sub TryStartPlayback()
    if m.slbData = invalid or m.liveAddr = invalid then return
    r = BuildStreamRequest(m.slbData, m.liveAddr)
    m.spinner.visible = false
    if r = invalid
        m.top.stateGeneration = m.liveGen
        m.top.state = "error"
        return
    end if
    StartLive(r.url, r.headers)
end sub
sub StartLive(url as String, headers as Object)
    m.lastDirectUrl = url
    m.streamHeaders = headers
    if m.proxyTask <> invalid then m.proxyTask.control = "STOP"
    m.proxyTask = createObject("roSGNode", "ManifestProxy")
    m.proxyTask.generation = m.liveGen
    m.proxyTask.ObserveField("ready", "OnProxyReady")
    m.proxyTask.ObserveField("error", "OnProxyError")
    m.proxyTask.srcUrl  = url
    m.proxyTask.headers = headers
    m.proxyTask.control = "RUN"
end sub
sub OnProxyReady(event as Object)
    src = event.GetRoSGNode()
    if src = invalid then return
    if src.generation <> m.liveGen then return
    if event.GetData() <> true then return
    url = "http://127.0.0.1:" + PROXY_PORT().ToStr() + "/live.m3u8"
    PlayUrl(url, m.streamHeaders)
end sub
sub OnProxyError(event as Object)
    src = event.GetRoSGNode()
    if src = invalid then return
    if src.generation <> m.liveGen then return
    if m.lastDirectUrl <> invalid and m.lastDirectUrl <> ""
        PlayUrl(m.lastDirectUrl, m.streamHeaders)
    end if
end sub
function BuildStreamRequest(slbData as Object, liveAddr as Object) as Dynamic
    k = v4a21()
    if k = invalid or slbData.cdn_list = invalid then return invalid
    chosen = invalid
    for each entry in slbData.cdn_list
        if entry.tag = "live" and entry.cdn_type = "4" and IsValidStr(entry.main_addr)
            chosen = entry
            exit for
        end if
    end for
    if chosen = invalid then return invalid
    if chosen.url_list = invalid or chosen.url_list.Count() = 0 then return invalid
    mediaCode = SafeStr(liveAddr.playCode)
    if mediaCode = "" then return invalid
    return {
        url:     v4a28(k.liveUrl, { host: HostOf(chosen.main_addr), code: mediaCode }),
        headers: StreamHeaders(k, chosen.url_list[0].url, SafeStr(liveAddr.license))
    }
end function
function StreamHeaders(k as Object, contentAuth as String, license as String) as Object
    h = {}
    if k.streamHeaders <> invalid
        for each name in k.streamHeaders
            h[name] = k.streamHeaders[name]
        end for
    end if
    h["Content-Auth"]    = contentAuth
    h["Content-License"] = license
    return h
end function
function HostOf(mainAddr as String) as String
    h = mainAddr.Replace("https://", "").Replace("http://", "")
    sp = Instr(1, h, "/")
    if sp > 0 then h = Left(h, sp - 1)
    return h
end function
sub OnVodUrlSet(event as Object)
    url = event.GetData()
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
    m.liveOsd.visible = false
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

sub OnLiveMultiHostPicked(event as Object)
    src = event.GetRoSGNode()
    if src = invalid or src.generation <> m.liveGen then return
    url = SafeStr(event.GetData())
    if url = "" and m.liveTvPlusSlug <> invalid and m.liveTvPlusSlug <> ""
        slug = m.liveTvPlusSlug
        m.liveTvPlusSlug = ""
        StartTvPlusLiveResolve(slug)
        return
    end if
    m.spinner.visible = false
    if url = ""
        m.top.stateGeneration = m.liveGen
        m.top.state = "error"
        return
    end if
    fmt = StreamFormatForUrl(url)
    if fmt = "" then fmt = "hls"
    PlayUrl(url, invalid, true, fmt)
end sub

sub StartTvPlusLiveResolve(slug as String)
    if m.tvplusTask <> invalid then m.tvplusTask.control = "STOP"
    m.tvplusTask = CreateObject("roSGNode", "M3UTask")
    m.tvplusTask.tvplusSlug = slug
    m.tvplusTask.ObserveField("result", "OnTvPlusLiveResolved")
    m.tvplusTask.control = "RUN"
end sub

sub OnTvPlusLiveResolved(event as Object)
    res = event.GetData()
    m.spinner.visible = false
    if res <> invalid and res.ok = true and SafeStr(res.resolvedUrl) <> ""
        PlayUrl(SafeStr(res.resolvedUrl), { Referer: "https://deportes.ksdjugfssddeports.com/" }, true, "hls")
        return
    end if
    m.top.stateGeneration = m.liveGen
    m.top.state = "error"
end sub
sub PlayUrl(url as String, headers = invalid as Dynamic, isLive = true as Boolean, fmt = "hls" as String)
    if m.video.state = "error" or m.video.state = "finished"
        m.video.control = "stop"
    end if
    ' Reemplazar siempre el agente evita reutilizar Referer/cookies de otra fuente.
    agent = CreateObject("roHttpAgent")
    if headers <> invalid then agent.SetHeaders(headers)
    m.video.SetHttpAgent(agent)
    if not isLive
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
    StartPrebuffer(isLive)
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
    if m.top.displayMode = "embedded"
        m.osd.visible = false
        m.liveOsd.visible = false
        return
    end if
    if m.osdMode = "live"
        m.osd.visible = false
        m.liveOsd.visible = true
    else
        m.liveOsd.visible = false
        m.osd.visible = true
        UpdateClock(invalid)
    end if
    if m.osdTimer <> invalid then m.osdTimer.control = "stop"
    m.osdTimer = CreateObject("roSGNode", "Timer")
    m.osdTimer.duration = 4
    m.osdTimer.repeat   = false
    m.osdTimer.ObserveField("fire", "HideOSD")
    m.osdTimer.control  = "start"
end sub
sub UpdateClock(event as Object)
    t = CreateObject("roDateTime")
    t.ToLocalTime()
    m.osdClock.text = Right("0" + t.GetHours().ToStr(), 2) + ":" + Right("0" + t.GetMinutes().ToStr(), 2)
end sub
sub HideOSD(event as Object)
    m.osd.visible = false
    m.liveOsd.visible = false
end sub
sub OnVideoState(event as Object)
    state = event.GetData()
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
    end if
    if m.osdMode = "live"
        if state = "playing"
            if m.localLiveActive and m.localLiveTimer <> invalid then m.localLiveTimer.control = "stop"
            if m.liveValidationTimer <> invalid and m.liveValidationDoneGeneration <> m.liveGen
                m.liveValidationTimer.duration = 5
                m.liveValidationTimer.repeat = true
                m.liveValidationTimer.control = "start"
            end if
        else
            if m.liveValidationTimer <> invalid then m.liveValidationTimer.control = "stop"
            m.liveValidationMissingAudioSamples = 0
            m.liveValidationMissingVideoSamples = 0
        end if
        if m.localLiveActive and state = "error" and m.video.state = "error"
            errorCode = m.video.errorCode
            if errorCode = invalid then errorCode = 0
            print "[Praxi][TV Local] Falló alternativa " + (m.localLiveIndex + 1).ToStr() + "/" + m.localLiveUrls.Count().ToStr() + " | canal=" + SafeStr(m.top.channelName) + " | error=" + errorCode.ToStr() + " | timeout=15 s"
            if TryNextLocalLiveUrl() then return
            FinishLocalLiveFailure(errorCode)
            return
        end if
    end if
    if m.osdMode = "vod" and m.vodIgnoreTerminal
        if state = "error" or state = "finished" or state = "stopped" or state = "closed"
            return
        end if
    end if
    if m.osdMode = "vod" and (state = "buffering" or state = "playing") then m.vodIgnoreTerminal = false
    if m.osdMode = "vod" and m.vodPlaybackState = "PLAYBACK_FAILED"
        if state = "finished" or state = "stopped" or state = "closed"
            return
        end if
    end if
    if state = "error" and m.playingVod = true and IsFormatError()
        CapturePlaybackError()
        m.playingVod = false
        if TryNextVodVariant("format") then return
        PraxiAudioTrackLog("Fuentes alternativas agotadas tras error de formato", "VOD")
        SetVodPlaybackState("PLAYBACK_FAILED")
        StopVodStartupWatchdog()
        SetBrandLoading(false)
        m.spinner.visible = false
        m.top.state = "nocodec"
        return
    end if
    if state = "error" and m.playingVod = true and m.vodUrls <> invalid
        m.vodUrlIdx = m.vodUrlIdx + 1
        if m.vodUrlIdx < m.vodUrls.Count()
            m.spinner.visible = false
            SetBrandLoading(true)
            PlayVodUrlAt(m.vodUrlIdx)
            return
        end if
        if TryNextVodVariant("hosts_agotados") then return
        PraxiAudioTrackLog("Fuentes alternativas agotadas", "VOD")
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
    if state = "playing" and m.osdMode = "vod" and m.audioAutoDone <> true
        PreferSpanishAudio()
    end if
    m.top.stateGeneration = m.liveGen
    m.top.state = state
    if state = "playing"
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
        if m.top.vodHandoff = true
            m.top.vodHandoff = false
            return
        end if
        StopVodStartupWatchdog()
        m.vodGen = m.vodGen + 1
        m.liveGen = m.liveGen + 1
        m.acceptLiveVideoEvents = false
        if m.vodPlaybackState <> "PLAYBACK_FAILED" then SetVodPlaybackState("PLAYBACK_CANCELLED")
        if m.slbTask <> invalid then m.slbTask.control = "STOP"
        if m.licTask <> invalid then m.licTask.control = "STOP"
        if m.probeTask <> invalid then m.probeTask.control = "STOP"
        if m.vodFallbackTimer <> invalid then m.vodFallbackTimer.control = "stop"
        if m.livePrebufferTimer <> invalid then m.livePrebufferTimer.control = "stop"
        m.livePrebufferPending = false
        if m.liveValidationTimer <> invalid then m.liveValidationTimer.control = "stop"
        m.slbTask = invalid
        m.licTask = invalid
        m.probeTask = invalid
        m.vodFallbackTimer = invalid
        m.vodIgnoreTerminal = false
        SetBrandLoading(false)
        m.video.control = "stop"
        m.video.content = invalid
        SubOff()
        m.subLangIdx = -1
        if m.proxyTask <> invalid
            m.proxyTask.control = "STOP"
            m.proxyTask = invalid
        end if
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
    if m.slbTask <> invalid then m.slbTask.control = "STOP"
    if m.licTask <> invalid then m.licTask.control = "STOP"
    if m.probeTask <> invalid then m.probeTask.control = "STOP"
    if m.vodFallbackTimer <> invalid then m.vodFallbackTimer.control = "stop"
    if m.livePrebufferTimer <> invalid then m.livePrebufferTimer.control = "stop"
    m.livePrebufferPending = false
    m.slbTask = invalid
    m.licTask = invalid
    m.probeTask = invalid
    m.playingVod = false
    m.vodIgnoreTerminal = false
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

    errorKey = m.vodGen.ToStr() + ":" + AsInt(m.vodVariantIdx).ToStr() + ":" + AsInt(m.vodUrlIdx).ToStr() + ":" + errorCode.ToStr() + ":" + message
    if errorKey <> m.lastLoggedVodErrorKey
        m.lastLoggedVodErrorKey = errorKey
        stage = SafeStr(m.vodStartupStage)
        if stage = "" then stage = "reproducción"
        logMessage = "ERROR del reproductor · código=" + errorCode.ToStr() + " · etapa=" + stage
        if message <> "" then logMessage = logMessage + " · mensaje=" + message
        if detail <> "" then logMessage = logMessage + " · detalle=" + detail
        if m.vodUrls <> invalid then logMessage = logMessage + " · fuente " + (AsInt(m.vodUrlIdx) + 1).ToStr() + "/" + m.vodUrls.Count().ToStr()
        if m.vodVariants <> invalid and m.vodVariants.Count() > 0 then logMessage = logMessage + " · variante " + (AsInt(m.vodVariantIdx) + 1).ToStr() + "/" + m.vodVariants.Count()
        PraxiAudioTrackLog(logMessage, "VOD")
    end if
end sub
sub OnPoke(event as Object)
    ShowOSD()
end sub
