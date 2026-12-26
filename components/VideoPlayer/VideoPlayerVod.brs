sub InitializeVideoPlayerVod()
    m.vodProviderBadge = m.top.FindNode("vodProviderBadge")
    m.vodGen = 0
    m.vodPlaybackState = "PLAYBACK_CANCELLED"
    m.top.vodPlaybackState = m.vodPlaybackState
    m.vodDuration = 0
    m.vodStartupTimer = CreateObject("roSGNode", "Timer")
    m.vodStartupTimer.duration = 30
    m.vodStartupTimer.repeat = false
    m.vodStartupTimer.ObserveField("fire", "OnVodStartupTimeout")
    m.vodStartupGeneration = -1
    m.vodStartupStage = ""
    m.lastLoggedVodErrorKey = ""
    m.top.ObserveField("vodContentId", "OnVodContentSet")
    m.top.ObserveField("vodProviderId", "OnVodProviderId")
    m.top.ObserveField("vodUrl", "OnVodUrlSet")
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

function VodSpanishEnglishComposite(value as String) as Boolean
    normalized = LCase(value).Replace(" ", "").Replace("_", "/").Replace("-", "/")
    return Instr(1, normalized, "esp/ingles") > 0 or Instr(1, normalized, "esp/eng") > 0 or Instr(1, normalized, "es/ingles") > 0 or Instr(1, normalized, "es/eng") > 0 or Instr(1, normalized, "spanish/english") > 0 or Instr(1, normalized, "espanol/ingles") > 0 or Instr(1, normalized, "español/ingles") > 0 or Instr(1, normalized, "spa/eng") > 0
end function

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
