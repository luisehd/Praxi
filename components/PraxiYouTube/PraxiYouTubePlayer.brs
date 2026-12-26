' Reproductor de YouTube con Invidious (build 401). Sólo lo usa el módulo Invidious.
' Al iniciar sólo se ve el video. Con las flechas u OK aparecen el título, la barra de progreso y hasta dos filas:
'   "Siguientes en la lista" (sólo si el video viene de una playlist) y "Recomendados".
' Zonas: descripción (arriba), barra, cola y recomendados. Arriba/abajo cambian de zona;
' izquierda/derecha mueven la barra (±10 s) o recorren la fila; OK pausa o elige lo enfocado.
' El foco de una miniatura es un borde cian. La fila avanza al llegar a la penúltima miniatura visible.
' Adelante/atrás ±30 s. Atrás cierra la descripción y luego oculta los controles; con los controles
' ocultos la pantalla padre detiene el video. La franja se oculta a los 5 s sin actividad.
' Indicador de carga: tres puntos color Praxi con fundido de 0,3 s.
' La línea de tiempo se actualiza con un temporizador (cada 0,5 s) mientras el reproductor está activo.
' Reanudación por video en el registro "inv_positions" del perfil activo.
' Ciclo de vida: PlayStream inicia todo; HaltStream detiene y libera.

sub init()
    m.vid = m.top.FindNode("ipVideo")
    m.controls = m.top.FindNode("ipControls")
    m.shade = m.top.FindNode("ipShade")
    m.title = m.top.FindNode("ipTitle")
    m.descBtn = m.top.FindNode("ipDescBtn")
    m.desc = m.top.FindNode("ipDesc")
    m.queueHeader = m.top.FindNode("ipQueueHeader")
    m.queueRow = m.top.FindNode("ipQueueRow")
    m.recHeader = m.top.FindNode("ipRecHeader")
    m.sugRow = m.top.FindNode("ipSugRow")
    m.fill = m.top.FindNode("ipFill")
    m.knob = m.top.FindNode("ipKnob")
    m.elapsed = m.top.FindNode("ipElapsed")
    m.total = m.top.FindNode("ipTotal")
    m.preview = m.top.FindNode("ipPreview")
    m.busy = m.top.FindNode("ipBusy")
    m.dotAnim = m.top.FindNode("ipDotAnim")
    m.fadeIn = m.top.FindNode("ipFadeIn")
    m.fadeOut = m.top.FindNode("ipFadeOut")
    m.hideTimer = m.top.FindNode("ipHideTimer")
    m.saveTimer = m.top.FindNode("ipSaveTimer")
    m.tickTimer = m.top.FindNode("ipTickTimer")
    m.trackWidth = 1680
    m.bar = m.top.FindNode("ipBar")
    m.rowVisible = 3
    m.rowStep = 600
    m.blockH = 541
    m.blockGap = 24
    m.rowTileOff = 46
    m.rowContentH = 495
    m.rowBottomY = 1026
    m.rowBaseY = 415
    m.ctlFade = m.top.FindNode("ipCtlFadeAnim")
    m.ctlFadeInterp = m.top.FindNode("ipCtlFadeInterp")
    m.ctlFadeTarget = 0.0
    m.ctlShown = false
    m.queueFade = m.top.FindNode("ipQueueFadeAnim")
    m.queueFadeHeader = m.top.FindNode("ipQueueFadeHeader")
    m.queueFadeRow = m.top.FindNode("ipQueueFadeRow")
    m.queueFadeTarget = 1.0
    m.stage = 1
    m.rowsTarget = invalid
    m.rows = m.top.FindNode("ipRows")
    m.rowsAnim = m.top.FindNode("ipRowsAnim")
    m.rowsInterp = m.top.FindNode("ipRowsInterp")
    m.active = false
    m.isLive = false
    m.videoId = ""
    m.profileId = ""
    m.sourceClass = ""
    m.seekTarget = -1.0
    m.seekPendingTicks = 0
    m.resumeTarget = 0.0
    m.resumePending = false
    m.zone = ""
    m.descOpen = false
    m.busyHiding = false
    m.queueIds = []
    m.queueTitles = []
    m.queueMenu = []
    m.queueTiles = []
    m.queueIndex = 0
    m.queueStart = 0
    m.sugIds = []
    m.sugTitles = []
    m.sugTiles = []
    m.sugIndex = 0
    m.sugStart = 0
    m.tickCount = 0
    m.positionEventCount = 0
    m.positionInfoEventCount = 0
    m.streamingSegmentEventCount = 0
    m.downloadedSegmentEventCount = 0
    m.vid.ObserveField("state", "OnIplState")
    m.vid.ObserveField("position", "OnIplPosition")
    m.vid.ObserveField("duration", "OnIplDuration")
    m.vid.ObserveField("positionInfo", "OnIplPositionInfo")
    m.vid.ObserveField("streamingSegment", "OnIplStreamingSegment")
    m.vid.ObserveField("downloadedSegment", "OnIplDownloadedSegment")
    m.hideTimer.ObserveField("fire", "OnIplHideTimer")
    m.saveTimer.ObserveField("fire", "OnIplSaveTimer")
    m.tickTimer.ObserveField("fire", "OnIplTick")
    m.fadeOut.ObserveField("state", "OnIplFadeOutDone")
    m.controls.visible = false
    m.controls.opacity = 0.0
    m.preview.visible = false
    m.queueRow.visible = false
    m.queueHeader.visible = false
    m.sugRow.visible = false
    m.recHeader.visible = false
    m.desc.visible = false
    m.descBtn.visible = false
    m.effectsSupported = DetectPlayerEffects()
    m.thumbFx = invalid
    if m.effectsSupported
        m.thumbFx = m.top.CreateChild("Effect")
        m.thumbFx.borderRadius = [16]
    end if
    IplBuildShade()
end sub

function IplStr(val as Dynamic) as String
    if val = invalid then return ""
    if GetInterface(val, "ifString") <> invalid then return val
    return ""
end function

function IplNum(val as Dynamic) as Float
    if val = invalid then return 0.0
    if GetInterface(val, "ifFloat") <> invalid then return val
    ' Roku entrega position, duration y length como Double; ifFloat no los admite (solo Float).
    if GetInterface(val, "ifDouble") <> invalid
        convertido! = val
        return convertido!
    end if
    if GetInterface(val, "ifInt") <> invalid then return val + 0.0
    if GetInterface(val, "ifStringToInt") <> invalid or GetInterface(val, "ifString") <> invalid
        return Val(IplStr(val))
    end if
    return 0.0
end function

function IplInt(val as Dynamic) as Integer
    if val = invalid then return 0
    if GetInterface(val, "ifInt") <> invalid then return val
    return 0
end function

function IplSourceClass(url as String, streamFormat as String) as String
    if LCase(streamFormat) = "hls" then return "HLS"
    if Instr(1, LCase(url), "127.0.0.1:8899/dash.mpd") > 0 then return "DASH_LOCAL"
    return "DASH_DIRECT"
end function

' Registra la existencia, tipo declarado y valor real del campo length sin modificarlo.
sub IplLogContentLength(stage as String, node as Dynamic)
    if node = invalid
        print "[Praxi][YouTube][Inv][TL] contentLength etapa=" + stage + " nodo=invalid"
        return
    end if
    hasLength = node.hasField("length")
    nodeType = node.subtype()
    if hasLength
        fieldType = node.getFieldType("length")
        rawLength = node.getField("length")
        print "[Praxi][YouTube][Inv][TL] contentLength etapa=" + stage + " subtype=" + nodeType + " hasField=true fieldType=" + fieldType + " valueType=" + Type(rawLength) + " value=" + IplNum(rawLength).ToStr()
    else
        print "[Praxi][YouTube][Inv][TL] contentLength etapa=" + stage + " subtype=" + nodeType + " hasField=false"
    end if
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
        print "[Praxi][YouTube][Inv][TL] seek confirmado objetivo=" + m.seekTarget.ToStr() + " posicion=" + actual.ToStr()
        m.seekTarget = -1.0
        m.seekPendingTicks = 0
    end if
end sub

' ---------- Degradado de lectura ----------

function DetectPlayerEffects() as Boolean
    fx = CreateObject("roSGNode", "Effect")
    supported = false
    if fx <> invalid then supported = (fx.supported = true)
    return supported
end function

' Con Effect: un solo rectángulo con gradiente lineal (transparente arriba, oscuro abajo).
' Sin Effect: franjas finas de respaldo.
sub IplBuildShade()
    m.shade.RemoveChildren(m.shade.GetChildren(-1, 0))
    ' Degradado superior: oscuro arriba (para el título) y transparente hacia abajo.
    topSteps = 52
    for i = 0 to topSteps - 1
        r = m.shade.CreateChild("Rectangle")
        r.translation = [0, i * 5]
        r.width = 1920
        r.height = 6
        r.color = "0x0D242AFF"
        g = 1.0 - (i + 0.0) / topSteps
        r.opacity = 0.9 * g * (2 - g)
    end for
    ' Degradado inferior: transparente desde y=460 y oscuro abajo (para filas y barra).
    botSteps = 124
    for i = 0 to botSteps - 1
        r = m.shade.CreateChild("Rectangle")
        r.translation = [0, 460 + i * 5]
        r.width = 1920
        if i = botSteps - 1
            r.height = 1080 - (460 + i * 5)
        else
            r.height = 6
        end if
        r.color = "0x0D242AFF"
        f = (i + 1.0) / botSteps
        r.opacity = 0.92 * f * (2 - f)
    end for
end sub

' ---------- Indicador de carga (fundido de 0,3 s) ----------

sub IplBusyShow()
    m.busyHiding = false
    m.fadeOut.control = "stop"
    if m.busy.visible <> true
        m.busy.visible = true
        m.busy.opacity = 0.0
    end if
    m.dotAnim.control = "start"
    m.fadeIn.control = "stop"
    m.fadeIn.control = "start"
end sub

sub IplBusyHide()
    if m.busy.visible <> true then return
    m.fadeIn.control = "stop"
    m.busyHiding = true
    m.fadeOut.control = "stop"
    m.fadeOut.control = "start"
end sub

sub OnIplFadeOutDone()
    if m.busyHiding <> true then return
    if m.fadeOut.state <> "stopped" then return
    m.busyHiding = false
    m.dotAnim.control = "stop"
    m.busy.visible = false
    m.busy.opacity = 0.0
end sub

' ---------- Registro de posiciones ----------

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

sub IplSetInfo(desc as String, related as Dynamic, queue as Dynamic)
    m.desc.text = desc
    m.descOpen = false
    m.descBtn.visible = (desc <> "")
    IplBuildQueue(queue)
    IplBuildSuggestions(related)
end sub

' Crea una miniatura 400x225 con borde de foco (visible sólo cuando está enfocada).
function IplFont(size as Integer, bold as Boolean) as Object
    f = CreateObject("roSGNode", "Font")
    if bold
        f.uri = "font:BoldSystemFontFile"
    else
        f.uri = "font:SystemFontFile"
    end if
    f.size = size
    return f
end function

' Miniatura 400x225 con borde de foco y, debajo, título (2 líneas), autor y vistas/fecha.
function IplMakeTile(parent as Object, thumb as String, title as String, author as String, meta as String) as Object
    tile = parent.CreateChild("Group")
    focus = tile.CreateChild("Rectangle")
    focus.translation = [-6, -6]
    focus.width = 572
    focus.height = 327
    focus.color = "0x4FE0F0FF"
    focus.visible = false
    back = tile.CreateChild("Rectangle")
    back.width = 560
    back.height = 315
    back.color = "0x173F42FF"
    pic = tile.CreateChild("Poster")
    pic.width = 560
    pic.height = 315
    pic.loadWidth = 560
    pic.loadHeight = 315
    pic.loadDisplayMode = "scaleToZoom"
    pic.uri = thumb
    ' La máscara PNG mantiene las esquinas redondeadas también en Roku sin Effect.supported.
    mask = tile.CreateChild("Poster")
    mask.width = 560
    mask.height = 315
    mask.uri = "pkg:/components/PraxiYouTube/images/mask_560x315.png"
    if m.thumbFx <> invalid
        focus.effect = m.thumbFx
        back.effect = m.thumbFx
        pic.effect = m.thumbFx
    end if
    tTitle = tile.CreateChild("Label")
    tTitle.translation = [0, 327]
    tTitle.width = 560
    tTitle.height = 84
    tTitle.wrap = true
    tTitle.maxLines = 2
    tTitle.color = "0xF8F5EEFF"
    tTitle.font = IplFont(34, true)
    tTitle.text = title
    tAuthor = tile.CreateChild("Label")
    tAuthor.translation = [0, 419]
    tAuthor.width = 560
    tAuthor.height = 36
    tAuthor.color = "0xB8C4C2FF"
    tAuthor.font = IplFont(30, false)
    tAuthor.text = author
    tMeta = tile.CreateChild("Label")
    tMeta.translation = [0, 459]
    tMeta.width = 560
    tMeta.height = 36
    tMeta.color = "0xB8C4C2FF"
    tMeta.font = IplFont(30, false)
    tMeta.text = meta
    return { node: tile, focus: focus }
end function

sub IplBuildQueue(list as Dynamic)
    m.queueRow.RemoveChildren(m.queueRow.GetChildren(-1, 0))
    m.queueIds = []
    m.queueTitles = []
    m.queueMenu = []
    m.queueTiles = []
    m.queueIndex = 0
    m.queueStart = 0
    if type(list) = "roArray"
        for each r in list
            if m.queueIds.Count() >= 10 then exit for
            if type(r) = "roAssociativeArray" and IplStr(r.id) <> ""
                m.queueIds.Push(IplStr(r.id))
                m.queueTitles.Push(IplStr(r.title))
                m.queueMenu.Push(IplInt(r.index))
                m.queueTiles.Push(IplMakeTile(m.queueRow, IplStr(r.thumb), IplStr(r.title), IplStr(r.author), IplStr(r.meta)))
            end if
        end for
    end if
    m.queueRow.visible = (m.queueIds.Count() > 0)
end sub

sub IplBuildSuggestions(list as Dynamic)
    m.sugRow.RemoveChildren(m.sugRow.GetChildren(-1, 0))
    m.sugIds = []
    m.sugTitles = []
    m.sugTiles = []
    m.sugIndex = 0
    m.sugStart = 0
    if type(list) = "roArray"
        for each r in list
            if m.sugIds.Count() >= 10 then exit for
            if type(r) = "roAssociativeArray" and IplStr(r.id) <> ""
                m.sugIds.Push(IplStr(r.id))
                m.sugTitles.Push(IplStr(r.title))
                m.sugTiles.Push(IplMakeTile(m.sugRow, IplStr(r.thumb), IplStr(r.title), IplStr(r.author), IplStr(r.meta)))
            end if
        end for
    end if
    m.sugRow.visible = (m.sugIds.Count() > 0)
end sub

' Ventana de cuatro miniaturas. Al llegar a la penúltima visible, la fila avanza; al retroceder, deja una anterior visible.
function IplNewStart(index as Integer, start as Integer, count as Integer) as Integer
    if count <= m.rowVisible then return 0
    if index - start >= m.rowVisible - 2 then start = index - (m.rowVisible - 2)
    if index < start + 1 and start > 0 then start = index - 1
    if start < 0 then start = 0
    if start > count - m.rowVisible then start = count - m.rowVisible
    return start
end function

sub IplLayoutRow(tiles as Object, start as Integer, focusIndex as Integer, focused as Boolean)
    for i = 0 to tiles.Count() - 1
        tile = tiles[i]
        tile.node.visible = (i >= start and i < start + m.rowVisible)
        tile.node.translation = [(i - start) * m.rowStep, 0]
        tile.focus.visible = (focused and i = focusIndex)
    end for
end sub

' ---------- Zonas, foco y visibilidad ----------

function IplRowsVisible() as Boolean
    return m.descOpen <> true
end function

sub IplRenderFocus()
    m.desc.visible = (m.descOpen = true)
    m.descBtn.color = "0xB8C4C2FF"
    if m.zone = "desc" then m.descBtn.color = "0xF8F5EEFF"
    showQueue = (IplRowsVisible() and m.queueIds.Count() > 0)
    showSug = (IplRowsVisible() and m.sugIds.Count() > 0)
    m.queueRow.visible = showQueue
    m.queueHeader.visible = showQueue
    IplFadeQueue(showQueue and m.stage <> 3)
    m.sugRow.visible = showSug
    m.recHeader.visible = showSug
    ' Etapas: 1 = controles y parte de la primera fila; 2 = sólo filas (primera completa y parte de la segunda);
    ' 3 = sólo la segunda fila (las filas suben). Con descripción abierta la barra sube para dejar espacio.
    barY = 764
    if m.descOpen = true then barY = 280
    m.bar.translation = [0, barY]
    m.bar.visible = (m.stage = 1 and m.isLive <> true)
    sugTop = 0
    if showSug and showQueue then sugTop = m.blockH + m.blockGap
    ' La última fila visible se pega al margen inferior (54 px): su texto termina en rowBottomY.
    lastRowOff = m.rowTileOff
    if showSug then lastRowOff = sugTop + m.rowTileOff
    pinnedY = m.rowBottomY - (lastRowOff + m.rowContentH)
    rowsY = 874
    if m.stage <> 1
        rowsY = m.rowBaseY
        if m.stage = 3 or not showSug then rowsY = pinnedY
    end if
    m.queueHeader.translation = [80, 0]
    m.queueRow.translation = [80, m.rowTileOff]
    m.recHeader.translation = [80, sugTop]
    m.sugRow.translation = [80, sugTop + m.rowTileOff]
    IplAnimateRows(rowsY)
    m.queueStart = IplNewStart(m.queueIndex, m.queueStart, m.queueIds.Count())
    m.sugStart = IplNewStart(m.sugIndex, m.sugStart, m.sugIds.Count())
    IplLayoutRow(m.queueTiles, m.queueStart, m.queueIndex, m.zone = "queue")
    IplLayoutRow(m.sugTiles, m.sugStart, m.sugIndex, m.zone = "sug")
    IplRenderHeaders()
end sub

' Encabezado de cada fila; la fila enfocada muestra el título del video enfocado.
sub IplRenderHeaders()
    m.queueHeader.text = "Siguientes en la lista"
    m.recHeader.text = "Recomendados"
end sub

' Fundido de los controles (barra, título y filas) de 0,3 s al mostrarse y al ocultarse.
sub IplControlsFade(showCtl as Boolean)
    endOpacity = 0.0
    if showCtl then endOpacity = 1.0
    if m.ctlFadeTarget = endOpacity then return
    startOpacity = m.controls.opacity + 0.0
    m.ctlFadeTarget = endOpacity
    m.ctlFade.control = "stop"
    m.ctlFadeInterp.keyValue = [startOpacity, endOpacity]
    m.ctlFade.control = "start"
end sub

sub IplShowControls()
    m.controls.visible = true
    m.ctlShown = true
    IplControlsFade(true)
    if m.zone = "" then m.zone = "bar"
    IplRenderFocus()
    IplRenderProgress()
    m.hideTimer.control = "stop"
    m.hideTimer.control = "start"
end sub

sub IplHideControls()
    m.hideTimer.control = "stop"
    m.ctlShown = false
    ' Al ocultar, las filas regresan de inmediato a su posición inicial (sin animación).
    m.rowsAnim.control = "stop"
    m.rowsTarget = 874
    m.rows.translation = [0, 874]
    IplControlsFade(false)
    m.preview.visible = false
    m.zone = ""
    m.stage = 1
    m.descOpen = false
    m.desc.visible = false
end sub

' Primera fila disponible debajo de la barra.
function IplFirstRow() as String
    if IplRowsVisible() and m.queueIds.Count() > 0 then return "queue"
    if IplRowsVisible() and m.sugIds.Count() > 0 then return "sug"
    return "bar"
end function

sub IplMove(key as String)
    if m.zone = "bar"
        if key = "left" then IplSeekBy(-10)
        if key = "right" then IplSeekBy(10)
        if key = "up" and m.descBtn.visible = true then m.zone = "desc"
        if key = "down" then m.zone = IplFirstRow()
    else if m.zone = "queue"
        if key = "left" and m.queueIndex > 0 then m.queueIndex = m.queueIndex - 1
        if key = "right" and m.queueIndex < m.queueIds.Count() - 1 then m.queueIndex = m.queueIndex + 1
        if key = "up" then m.zone = "bar"
        if key = "down" and m.sugIds.Count() > 0 and IplRowsVisible() then m.zone = "sug"
    else if m.zone = "sug"
        if key = "left" and m.sugIndex > 0 then m.sugIndex = m.sugIndex - 1
        if key = "right" and m.sugIndex < m.sugIds.Count() - 1 then m.sugIndex = m.sugIndex + 1
        if key = "up"
            m.zone = "bar"
            if m.queueIds.Count() > 0 and IplRowsVisible() then m.zone = "queue"
        end if
    else if m.zone = "desc"
        if key = "down" then m.zone = "bar"
    end if
    m.stage = IplStageFor(m.zone)
    IplShowControls()
end sub

' Etapa según la fila con foco: 1 = barra y parte de la primera fila; 2 = sólo filas (primera completa); 3 = sólo la segunda fila.
function IplStageFor(zone as String) as Integer
    if zone = "" or zone = "bar" or zone = "desc" then return 1
    if zone = "sug" and m.queueIds.Count() > 0 and IplRowsVisible() then return 3
    return 2
end function

' Fundido de la primera fila (encabezado y miniaturas): se oculta en la etapa 3 y reaparece al salir de ella.
sub IplFadeQueue(showRow as Boolean)
    endOpacity = 0.0
    if showRow then endOpacity = 1.0
    if m.queueFadeTarget = endOpacity then return
    startOpacity = m.queueRow.opacity + 0.0
    m.queueFadeTarget = endOpacity
    m.queueFade.control = "stop"
    m.queueFadeHeader.keyValue = [startOpacity, endOpacity]
    m.queueFadeRow.keyValue = [startOpacity, endOpacity]
    m.queueFade.control = "start"
end sub

' Desplaza el bloque de filas con una animación vertical corta.
sub IplAnimateRows(targetY as Integer)
    if m.rowsTarget = invalid
        m.rowsTarget = targetY
        m.rows.translation = [0, targetY]
        return
    end if
    if m.rowsTarget = targetY then return
    fromY = m.rowsTarget + 0.0
    toY = targetY + 0.0
    m.rowsAnim.control = "stop"
    m.rows.translation = [0.0, fromY]
    m.rowsInterp.keyValue = [[0.0, fromY], [0.0, toY]]
    m.rowsTarget = targetY
    m.rowsAnim.control = "start"
end sub

sub IplActivate()
    if m.zone = "desc"
        m.descOpen = not m.descOpen
    else if m.zone = "queue"
        IplPickQueue()
        return
    else if m.zone = "sug"
        IplPickSuggestion()
        return
    else
        IplTogglePause()
    end if
    IplShowControls()
end sub

' Elegir un video de la cola: el reproductor avisa a la pantalla con su posición en la lista.
sub IplPickQueue()
    if m.queueIndex < 0 or m.queueIndex >= m.queueIds.Count() then return
    m.top.pickVideo = { source: "queue", id: m.queueIds[m.queueIndex], title: m.queueTitles[m.queueIndex], index: m.queueMenu[m.queueIndex] }
end sub

sub IplPickSuggestion()
    if m.sugIndex < 0 or m.sugIndex >= m.sugIds.Count() then return
    m.top.pickVideo = { source: "related", id: m.sugIds[m.sugIndex], title: m.sugTitles[m.sugIndex], index: -1 }
end sub

' ---------- Barra de progreso y tiempo ----------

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

sub IplTogglePause()
    if m.vid.state = "paused"
        m.vid.control = "resume"
    else
        m.vid.control = "pause"
    end if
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
    print "[Praxi][YouTube][Inv][TL] seek solicitado objetivo=" + target.ToStr() + " posicionActual=" + IplActualPos().ToStr()
    m.preview.text = IplClock(target)
    m.preview.visible = true
    IplPlacePreview(target, dur)
    IplShowControls()
end sub

' ---------- API pública (CallFunc) ----------

function PlayStream(args as Object) as Boolean
    if m.active = true then IplSaveNow()
    m.active = true
    m.vid.control = "stop"
    m.seekTarget = -1.0
    m.seekPendingTicks = 0
    m.resumeTarget = 0.0
    m.resumePending = false
    m.tickCount = 0
    m.positionEventCount = 0
    m.positionInfoEventCount = 0
    m.streamingSegmentEventCount = 0
    m.downloadedSegmentEventCount = 0
    m.videoId = IplStr(args.videoId)
    m.profileId = IplStr(args.profileId)
    m.top.errorCode = 0
    m.top.errorMessage = ""
    m.title.text = IplStr(args.title)
    related = []
    if type(args.related) = "roArray" then related = args.related
    queue = []
    if type(args.queue) = "roArray" then queue = args.queue
    IplSetInfo(IplStr(args.description), related, queue)
    IplHideControls()
    IplBusyShow()
    agent = CreateObject("roHttpAgent")
    ua = IplStr(args.userAgent)
    if ua <> ""
        headers = { "User-Agent": ua }
        agent.SetHeaders(headers)
    end if
    m.vid.SetHttpAgent(agent)
    content = CreateObject("roSGNode", "ContentNode")
    streamUrl = IplStr(args.url)
    streamFormat = LCase(IplStr(args.streamFormat))
    if streamFormat <> "hls" then streamFormat = "dash"
    m.sourceClass = IplSourceClass(streamUrl, streamFormat)
    content.url = streamUrl
    content.streamformat = streamFormat
    print "[Praxi][YouTube][Inv] fuente configurada tipo=" + m.sourceClass + " formato=" + UCase(streamFormat)
    content.title = IplStr(args.title)
    m.isLive = (args.isLive = true)
    secs = IplNum(args.length)
    if m.isLive
        m.knownLength = 0.0
    else
        ' No usar PlayStart: fija el límite inicial de la sesión y puede impedir retroceder.
        ' La reanudación se solicita con Video.seek después de confirmar playing.
        m.resumeTarget = IplResumeAt(m.profileId, m.videoId)
        m.resumePending = (m.resumeTarget > 0.0)
        m.knownLength = secs
        if secs > 0 then content.length = secs
    end if
    m.vid.seekMode = "accurate"
    m.vid.enableTrickPlay = false
    m.vid.notificationInterval = 0.5
    IplLogContentLength("nuevo antes de asignar Video.content", content)
    IplLogContentLength("anterior antes de asignar Video.content", m.vid.content)
    print "[Praxi][YouTube][Inv][TL] asignacion previa fuente=" + m.sourceClass + " api=" + secs.ToStr() + " videoDurationPrevio=" + IplNum(m.vid.duration).ToStr()
    m.vid.content = content
    IplLogContentLength("Video.content después de asignar", m.vid.content)
    print "[Praxi][YouTube][Inv][TL] asignacion completada fuente=" + m.sourceClass + " videoDuration=" + IplNum(m.vid.duration).ToStr()
    m.vid.control = "play"
    m.saveTimer.control = "stop"
    m.saveTimer.control = "start"
    m.tickTimer.control = "stop"
    m.tickTimer.control = "start"
    m.vid.SetFocus(true)
    return true
end function

function HaltStream() as Boolean
    if m.active = true and m.isLive <> true then IplSaveNow()
    m.active = false

    ' Detener toda la actividad antes de limpiar los nodos dinámicos.
    m.hideTimer.control = "stop"
    m.saveTimer.control = "stop"
    m.tickTimer.control = "stop"
    m.ctlFade.control = "stop"
    m.queueFade.control = "stop"
    m.rowsAnim.control = "stop"
    m.fadeIn.control = "stop"
    m.fadeOut.control = "stop"
    m.dotAnim.control = "stop"

    m.vid.control = "stop"
    m.vid.content = invalid
    m.vid.SetFocus(false)

    ' Restablecer la presentación sin iniciar nuevos fundidos.
    m.ctlFadeTarget = 0.0
    m.controls.opacity = 0.0
    m.controls.visible = false
    m.queueFadeTarget = 1.0
    m.queueRow.opacity = 1.0
    m.queueHeader.opacity = 1.0
    m.rowsTarget = 874
    m.rows.translation = [0, 874]
    m.bar.translation = [0, 764]
    m.bar.visible = false
    m.preview.visible = false
    m.preview.text = ""
    m.fill.width = 0
    m.knob.translation = [112, -4]
    m.elapsed.text = "00:00"
    m.total.text = "00:00"
    m.title.text = ""
    m.desc.text = ""
    m.desc.visible = false
    m.descBtn.visible = false
    m.queueHeader.visible = false
    m.recHeader.visible = false
    m.queueRow.visible = false
    m.sugRow.visible = false
    m.queueRow.RemoveChildren(m.queueRow.GetChildren(-1, 0))
    m.sugRow.RemoveChildren(m.sugRow.GetChildren(-1, 0))
    m.busyHiding = false
    m.busy.visible = false
    m.busy.opacity = 0.0

    ' Liberar colecciones y restablecer todo el estado propio de la reproducción.
    m.queueIds = []
    m.queueTitles = []
    m.queueMenu = []
    m.queueTiles = []
    m.queueIndex = 0
    m.queueStart = 0
    m.sugIds = []
    m.sugTitles = []
    m.sugTiles = []
    m.sugIndex = 0
    m.sugStart = 0
    m.videoId = ""
    m.profileId = ""
    m.sourceClass = ""
    m.knownLength = 0.0
    m.isLive = false
    m.seekTarget = -1.0
    m.seekPendingTicks = 0
    m.resumeTarget = 0.0
    m.resumePending = false
    m.zone = ""
    m.stage = 1
    m.descOpen = false
    m.ctlShown = false
    m.tickCount = 0
    m.top.state = ""
    m.top.errorCode = 0
    m.top.errorMessage = ""
    m.top.pickVideo = invalid
    m.top.SetFocus(false)
    return true
end function

' ---------- Observadores y temporizadores ----------

sub OnIplState()
    if m.active <> true then return
    st = IplStr(m.vid.state)
    print "[Praxi][YouTube][Inv] reproductor estado=" + st
    if st = "buffering" then IplBusyShow()
    if st = "playing"
        playingContentLength = invalid
        if m.vid.content <> invalid then playingContentLength = m.vid.content.length
        print "[Praxi][YouTube][Inv][TL] playing fuente=" + m.sourceClass + " videoFormat=" + IplStr(m.vid.videoFormat) + " duration=" + IplNum(m.vid.duration).ToStr() + " contentLengthTipo=" + Type(playingContentLength) + " contentLength=" + IplNum(playingContentLength).ToStr() + " api=" + IplNum(m.knownLength).ToStr() + " timeToStartStreaming=" + IplNum(m.vid.timeToStartStreaming).ToStr()
        if m.resumePending = true
            resumeAt = m.resumeTarget
            m.resumePending = false
            m.seekTarget = resumeAt
            m.seekPendingTicks = 0
            m.vid.seek = resumeAt
            print "[Praxi][YouTube][Inv][TL] reanudacion solicitada tras playing objetivo=" + resumeAt.ToStr()
        end if
    end if
    if st = "playing" or st = "paused" then IplBusyHide()
    if st = "error"
        IplBusyHide()
        m.top.errorCode = IplInt(m.vid.errorCode)
        m.top.errorMessage = IplStr(m.vid.errorMsg)
    end if
    if st = "finished"
        m.saveTimer.control = "stop"
        m.tickTimer.control = "stop"
        if m.isLive <> true then IplForget()
    end if
    m.top.state = st
end sub

sub OnIplPosition()
    if m.active <> true then return
    m.positionEventCount = m.positionEventCount + 1
    if m.tickCount <= 20
        rawPosition = m.vid.position
        print "[Praxi][YouTube][Inv][TL] evento position #" + m.positionEventCount.ToStr() + " tipo=" + Type(rawPosition) + " valor=" + IplNum(rawPosition).ToStr() + " estado=" + IplStr(m.vid.state)
    end if
    IplConfirmSeek()
    IplRenderProgress()
end sub

sub OnIplDuration()
    if m.active <> true then return
    if m.tickCount <= 20
        rawDuration = m.vid.duration
        print "[Praxi][YouTube][Inv][TL] evento duration tipo=" + Type(rawDuration) + " valor=" + IplNum(rawDuration).ToStr() + " api=" + IplNum(m.knownLength).ToStr()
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
        print "[Praxi][YouTube][Inv][TL] evento positionInfo #" + m.positionInfoEventCount.ToStr() + " tipo=" + Type(info) + " video=" + infoVideo.ToStr() + " audio=" + infoAudio.ToStr() + " epoch=" + infoEpoch.ToStr() + " clip=" + infoClip.ToStr()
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
        print "[Praxi][YouTube][Inv][TL] evento streamingSegment #" + m.streamingSegmentEventCount.ToStr() + " tipo=" + Type(seg) + " segStart=" + segStart.ToStr() + " secuencia=" + segSequence.ToStr() + " segType=" + segType + " resolucion=" + segWidth.ToStr() + "x" + segHeight.ToStr()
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
        print "[Praxi][YouTube][Inv][TL] evento downloadedSegment #" + m.downloadedSegmentEventCount.ToStr() + " tipo=" + Type(seg) + " status=" + segStatus.ToStr() + " secuencia=" + segSequence.ToStr() + " segStart=" + segStart.ToStr() + " duracionMs=" + segDuration + " descargaMs=" + downloadDuration.ToStr() + " segType=" + segType.ToStr()
    end if
end sub

sub OnIplTick()
    if m.active <> true then return
    if m.isLive = true then return
    IplConfirmSeek()
    if m.seekTarget >= 0
        m.seekPendingTicks = m.seekPendingTicks + 1
        if m.seekPendingTicks >= 16
            print "[Praxi][YouTube][Inv][TL] seek sin confirmar objetivo=" + m.seekTarget.ToStr() + " posicionActual=" + IplActualPos().ToStr() + " estado=" + IplStr(m.vid.state)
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
        print "[Praxi][YouTube][Inv][TL] tick=" + m.tickCount.ToStr() + " estado=" + IplStr(m.vid.state) + " posTipo=" + Type(rawPosition) + " pos=" + IplNum(rawPosition).ToStr() + " durTipo=" + Type(rawDuration) + " dur=" + IplNum(rawDuration).ToStr() + " lengthTipo=" + Type(rawLength) + " length=" + IplNum(rawLength).ToStr() + " api=" + IplNum(m.knownLength).ToStr() + " seek=" + m.seekTarget.ToStr() + " eventosPos=" + m.positionEventCount.ToStr() + " infoTipo=" + Type(rawInfo) + " infoVideo=" + infoVideo.ToStr() + " epoch=" + infoEpoch.ToStr() + " eventosInfo=" + m.positionInfoEventCount.ToStr() + " segStart=" + segStart.ToStr() + " segSecuencia=" + segSequence.ToStr() + " segType=" + segType + " eventosSeg=" + m.streamingSegmentEventCount.ToStr() + " eventosDescarga=" + m.downloadedSegmentEventCount.ToStr() + " videoFormat=" + IplStr(m.vid.videoFormat) + " inicioStream=" + IplNum(m.vid.timeToStartStreaming).ToStr() + " frac=" + IplFrac(IplCurrentPos(), IplDuration()).ToStr() + " fill=" + m.fill.width.ToStr()
    end if
end sub

sub OnIplHideTimer()
    IplHideControls()
end sub

sub OnIplSaveTimer()
    IplSaveNow()
end sub

' ---------- Teclas ----------
' Atrás sólo se consume si hay controles visibles; si no, la pantalla padre detiene el video.

function OnKeyEvent(key as String, press as Boolean) as Boolean
    if press <> true or m.active <> true then return false
    if key = "back"
        if m.ctlShown <> true then return false
        if m.descOpen = true
            m.descOpen = false
            IplShowControls()
        else
            IplHideControls()
        end if
        return true
    end if
    if key = "rev"
        IplSeekBy(-30)
        return true
    end if
    if key = "fwd"
        IplSeekBy(30)
        return true
    end if
    if key = "play"
        IplTogglePause()
        IplShowControls()
        return true
    end if
    if key = "OK"
        if m.ctlShown <> true
            IplTogglePause()
            IplShowControls()
        else
            IplActivate()
        end if
        return true
    end if
    if key = "left" or key = "right" or key = "up" or key = "down"
        if m.ctlShown <> true
            IplShowControls()
            if key = "left" then IplSeekBy(-10)
            if key = "right" then IplSeekBy(10)
            return true
        end if
        IplMove(key)
        return true
    end if
    return false
end function