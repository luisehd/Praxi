' Línea de tiempo y persistencia de reproducción de YouTube.
' Gestiona progreso, reanudación, seek, eventos temporales y métricas de segmentos.
' Comparte el contexto m de PraxiYouTubePlayer.

sub IplInitializeTimeline()
    m.seekTarget = -1.0
    m.seekPendingTicks = 0
    m.resumeTarget = 0.0
    m.resumePending = false
    m.tickCount = 0
    m.positionEventCount = 0
    m.positionInfoEventCount = 0
    m.streamingSegmentEventCount = 0
    m.downloadedSegmentEventCount = 0
    m.vid.ObserveField("position", "OnIplPosition")
    m.vid.ObserveField("duration", "OnIplDuration")
    m.vid.ObserveField("positionInfo", "OnIplPositionInfo")
    m.vid.ObserveField("streamingSegment", "OnIplStreamingSegment")
    m.vid.ObserveField("downloadedSegment", "OnIplDownloadedSegment")
    m.saveTimer.ObserveField("fire", "OnIplSaveTimer")
    m.tickTimer.ObserveField("fire", "OnIplTick")
end sub


function IplPad(n as Integer) as String
    if n < 10 then return "0" + n.ToStr()
    return n.ToStr()
end function

function IplClock(secs as Float) as String
    total = Int(secs)
    if total < 0 then total = 0
    h = Int(total / 3600)
    rest = total - h * 3600
    mi = Int(rest / 60)
    ss = rest - mi * 60
    if h > 0 then return h.ToStr() + ":" + IplPad(mi) + ":" + IplPad(ss)
    return IplPad(mi) + ":" + IplPad(ss)
end function

function IplFrac(curPos as Float, dur as Float) as Float
    if dur <= 0 then return 0.0
    frac = curPos / dur
    if frac < 0 then frac = 0.0
    if frac > 1 then frac = 1.0
    return frac
end function

' Duración para la línea de tiempo: la del reproductor o, si aún es 0, la de la API (lengthSeconds).
function IplDuration() as Float
    dur = IplNum(m.vid.duration)
    if dur > 0 then return dur
    return IplNum(m.knownLength)
end function

function IplActualPos() as Float
    return IplNum(m.vid.position)
end function

function IplCurrentPos() as Float
    if m.seekTarget >= 0 then return m.seekTarget
    return IplActualPos()
end function

' Mantiene el destino visual sólo mientras Roku confirma la posición solicitada.
sub IplConfirmSeek()
    if m.seekTarget < 0 then return
    actual = IplActualPos()
    delta = actual - m.seekTarget
    if delta < 0 then delta = 0 - delta
    if delta <= 3.0 and (actual > 0 or m.seekTarget = 0)
        PraxiLogWrite("[Praxi][YouTube][Inv][TL] seek confirmado objetivo=" + m.seekTarget.ToStr() + " posicion=" + actual.ToStr())
        m.seekTarget = -1.0
        m.seekPendingTicks = 0
    end if
end sub

' ---------- Degradado de lectura ----------

function IplPositionsRead(profileId as String) as Object
    data = CreateObject("roAssociativeArray")
    if profileId = "" then return data
    section = CreateObject("roRegistrySection", "PraxiYouTube_" + profileId)
    if section = invalid then return data
    raw = section.Read("inv_positions")
    if raw = invalid or raw = "" then return data
    parsed = ParseJson(raw)
    if parsed = invalid or Type(parsed) <> "roAssociativeArray" then return data
    return parsed
end function

sub IplPositionsWrite(profileId as String, data as Object)
    if profileId = "" then return
    section = CreateObject("roRegistrySection", "PraxiYouTube_" + profileId)
    if section = invalid then return
    section.Write("inv_positions", FormatJson(data))
    section.Flush()
end sub

' Mantiene como máximo 200 entradas: elimina la más antigua (campo t).
function IplPositionsTrim(data as Object) as Object
    while data.Count() > 200
        oldestKey = ""
        oldestTs = 0.0
        first = true
        for each k in data
            entry = data[k]
            ts = 0.0
            if Type(entry) = "roAssociativeArray" then ts = IplNum(entry.t)
            if first or ts < oldestTs
                oldestKey = k
                oldestTs = ts
                first = false
            end if
        end for
        if oldestKey = "" then exit while
        data.Delete(oldestKey)
    end while
    return data
end function

function IplResumeAt(profileId as String, videoId as String) as Float
    if profileId = "" or videoId = "" then return 0.0
    data = IplPositionsRead(profileId)
    if data.DoesExist(videoId) <> true then return 0.0
    entry = data[videoId]
    if Type(entry) <> "roAssociativeArray" then return 0.0
    secs = IplNum(entry.s)
    dur = IplNum(entry.d)
    if secs <= 5 then return 0.0
    if dur > 0 and secs >= dur * 0.95 then return 0.0
    return secs
end function

sub IplSaveNow()
    if m.active <> true or m.isLive = true then return
    if m.videoId = "" or m.profileId = "" then return
    dur = IplDuration()
    ' Persistir sólo la posición real reportada por Roku, nunca un destino pendiente de seek.
    curPos = IplActualPos()
    if dur <= 0 then return
    if curPos >= dur * 0.95
        IplForget()
        return
    end if
    if curPos < 5 then return
    data = IplPositionsRead(m.profileId)
    nowSecs = CreateObject("roDateTime").AsSeconds()
    entry = { s: Int(curPos), d: Int(dur), t: nowSecs }
    data[m.videoId] = entry
    IplPositionsWrite(m.profileId, IplPositionsTrim(data))
end sub

sub IplForget()
    if m.videoId = "" or m.profileId = "" then return
    data = IplPositionsRead(m.profileId)
    if data.DoesExist(m.videoId) <> true then return
    data.Delete(m.videoId)
    IplPositionsWrite(m.profileId, data)
end sub

' ---------- Descripción, cola y recomendados ----------

sub IplRenderProgress()
    if m.isLive = true
        m.fill.width = 0
        m.knob.visible = false
        m.elapsed.text = "EN VIVO"
        m.total.text = ""
        return
    end if
    m.knob.visible = true
    curPos = IplCurrentPos()
    dur = IplDuration()
    w = Int(m.trackWidth * IplFrac(curPos, dur))
    m.fill.width = w
    m.knob.translation = [112 + w, -4]
    m.elapsed.text = IplClock(curPos)
    m.total.text = IplClock(dur)
end sub

sub IplPlacePreview(curPos as Float, dur as Float)
    x = 120 + Int(m.trackWidth * IplFrac(curPos, dur)) - 100
    if x < 20 then x = 20
    if x > 1700 then x = 1700
    m.preview.translation = [x, -60]
end sub

sub IplSeekBy(delta as Integer)
    if m.active <> true or m.isLive = true then return
    dur = IplDuration()
    target = IplCurrentPos() + delta
    if target < 0 then target = 0.0
    if dur > 0 and target > dur - 1 then target = dur - 1
    m.resumePending = false
    m.seekTarget = target
    m.seekPendingTicks = 0
    m.vid.seek = target
    PraxiLogWrite("[Praxi][YouTube][Inv][TL] seek solicitado objetivo=" + target.ToStr() + " posicionActual=" + IplActualPos().ToStr())
    m.preview.text = IplClock(target)
    m.preview.visible = true
    IplPlacePreview(target, dur)
    IplShowControls()
end sub

' ---------- API pública (CallFunc) ----------

sub OnIplPosition()
    if m.active <> true then return
    m.positionEventCount = m.positionEventCount + 1
    if m.tickCount <= 20
        rawPosition = m.vid.position
        PraxiLogWrite("[Praxi][YouTube][Inv][TL] evento position #" + m.positionEventCount.ToStr() + " tipo=" + Type(rawPosition) + " valor=" + IplNum(rawPosition).ToStr() + " estado=" + IplStr(m.vid.state))
    end if
    IplConfirmSeek()
    IplRenderProgress()
end sub

sub OnIplDuration()
    if m.active <> true then return
    if m.tickCount <= 20
        rawDuration = m.vid.duration
        PraxiLogWrite("[Praxi][YouTube][Inv][TL] evento duration tipo=" + Type(rawDuration) + " valor=" + IplNum(rawDuration).ToStr() + " api=" + IplNum(m.knownLength).ToStr())
    end if
    IplRenderProgress()
end sub

' Diagnóstico temporal: sondea cada 0,5 s durante los primeros 10 s y después cada 10 s.
' Registra la posición/duración originales, sus tipos, eventos, fracción y ancho realmente dibujado.
sub OnIplPositionInfo()
    if m.active <> true then return
    m.positionInfoEventCount = m.positionInfoEventCount + 1
    if m.tickCount <= 20 or m.tickCount mod 20 = 0
        info = m.vid.positionInfo
        infoVideo = 0.0
        infoAudio = 0.0
        infoEpoch = -1
        infoClip = -1
        if type(info) = "roAssociativeArray"
            infoVideo = IplNum(info.video)
            infoAudio = IplNum(info.audio)
            infoEpoch = IplInt(info.epoch)
            infoClip = IplInt(info.clip_id)
        end if
        PraxiLogWrite("[Praxi][YouTube][Inv][TL] evento positionInfo #" + m.positionInfoEventCount.ToStr() + " tipo=" + Type(info) + " video=" + infoVideo.ToStr() + " audio=" + infoAudio.ToStr() + " epoch=" + infoEpoch.ToStr() + " clip=" + infoClip.ToStr())
    end if
end sub

sub OnIplStreamingSegment()
    if m.active <> true or m.isLive = true then return
    m.streamingSegmentEventCount = m.streamingSegmentEventCount + 1
    if m.tickCount <= 20 or m.tickCount mod 20 = 0
        seg = m.vid.streamingSegment
        segStart = 0.0
        segSequence = -1
        segType = ""
        segWidth = 0
        segHeight = 0
        if type(seg) = "roAssociativeArray"
            segStart = IplNum(seg.segStart)
            segSequence = IplInt(seg.segSequence)
            segType = IplStr(seg.segTypeStr)
            segWidth = IplInt(seg.width)
            segHeight = IplInt(seg.height)
        end if
        PraxiLogWrite("[Praxi][YouTube][Inv][TL] evento streamingSegment #" + m.streamingSegmentEventCount.ToStr() + " tipo=" + Type(seg) + " segStart=" + segStart.ToStr() + " secuencia=" + segSequence.ToStr() + " segType=" + segType + " resolucion=" + segWidth.ToStr() + "x" + segHeight.ToStr())
    end if
end sub

sub OnIplDownloadedSegment()
    if m.active <> true or m.isLive = true then return
    m.downloadedSegmentEventCount = m.downloadedSegmentEventCount + 1
    if m.tickCount <= 20 or m.tickCount mod 20 = 0
        seg = m.vid.downloadedSegment
        segStatus = -1
        segSequence = -1
        segStart = 0.0
        segDuration = ""
        downloadDuration = -1
        segType = -1
        if type(seg) = "roAssociativeArray"
            segStatus = IplInt(seg.Status)
            segSequence = IplInt(seg.SegSequence)
            segStart = IplNum(seg.SegStart)
            segDuration = IplNum(seg.SegDuration).ToStr()
            downloadDuration = IplInt(seg.DownloadDuration)
            segType = IplInt(seg.SegType)
        end if
        PraxiLogWrite("[Praxi][YouTube][Inv][TL] evento downloadedSegment #" + m.downloadedSegmentEventCount.ToStr() + " tipo=" + Type(seg) + " status=" + segStatus.ToStr() + " secuencia=" + segSequence.ToStr() + " segStart=" + segStart.ToStr() + " duracionMs=" + segDuration + " descargaMs=" + downloadDuration.ToStr() + " segType=" + segType.ToStr())
    end if
end sub

sub OnIplTick()
    if m.active <> true then return
    if m.isLive = true then return
    IplConfirmSeek()
    if m.seekTarget >= 0
        m.seekPendingTicks = m.seekPendingTicks + 1
        if m.seekPendingTicks >= 16
            PraxiLogWrite("[Praxi][YouTube][Inv][TL] seek sin confirmar objetivo=" + m.seekTarget.ToStr() + " posicionActual=" + IplActualPos().ToStr() + " estado=" + IplStr(m.vid.state))
            m.seekTarget = -1.0
            m.seekPendingTicks = 0
            m.resumeTarget = 0.0
            IplRenderProgress()
        end if
    end if
    IplRenderProgress()
    m.tickCount = m.tickCount + 1
    if m.tickCount <= 20 or m.tickCount mod 20 = 0
        rawPosition = m.vid.position
        rawDuration = m.vid.duration
        rawLength = invalid
        if m.vid.content <> invalid then rawLength = m.vid.content.length
        rawInfo = m.vid.positionInfo
        infoVideo = 0.0
        infoEpoch = -1
        if type(rawInfo) = "roAssociativeArray"
            infoVideo = IplNum(rawInfo.video)
            infoEpoch = IplInt(rawInfo.epoch)
        end if
        rawSegment = m.vid.streamingSegment
        segStart = 0.0
        segSequence = -1
        segType = ""
        if type(rawSegment) = "roAssociativeArray"
            segStart = IplNum(rawSegment.segStart)
            segSequence = IplInt(rawSegment.segSequence)
            segType = IplStr(rawSegment.segTypeStr)
        end if
        PraxiLogWrite("[Praxi][YouTube][Inv][TL] tick=" + m.tickCount.ToStr() + " estado=" + IplStr(m.vid.state) + " posTipo=" + Type(rawPosition) + " pos=" + IplNum(rawPosition).ToStr() + " durTipo=" + Type(rawDuration) + " dur=" + IplNum(rawDuration).ToStr() + " lengthTipo=" + Type(rawLength) + " length=" + IplNum(rawLength).ToStr() + " api=" + IplNum(m.knownLength).ToStr() + " seek=" + m.seekTarget.ToStr() + " eventosPos=" + m.positionEventCount.ToStr() + " infoTipo=" + Type(rawInfo) + " infoVideo=" + infoVideo.ToStr() + " epoch=" + infoEpoch.ToStr() + " eventosInfo=" + m.positionInfoEventCount.ToStr() + " segStart=" + segStart.ToStr() + " segSecuencia=" + segSequence.ToStr() + " segType=" + segType + " eventosSeg=" + m.streamingSegmentEventCount.ToStr() + " eventosDescarga=" + m.downloadedSegmentEventCount.ToStr() + " videoFormat=" + IplStr(m.vid.videoFormat) + " inicioStream=" + IplNum(m.vid.timeToStartStreaming).ToStr() + " frac=" + IplFrac(IplCurrentPos(), IplDuration()).ToStr() + " fill=" + m.fill.width.ToStr())
    end if
end sub

sub OnIplSaveTimer()
    IplSaveNow()
end sub

' ---------- Teclas ----------
' Atrás sólo se consume si hay controles visibles; si no, la pantalla padre detiene el video.
