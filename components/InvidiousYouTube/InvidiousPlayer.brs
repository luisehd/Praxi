' Reproductor de YouTube con Invidious (build 392). Sólo lo usa el módulo Invidious.
' Al iniciar sólo se ve el video. Con las flechas u OK aparecen la barra, la descripción y los videos sugeridos.
' Zonas: descripción (arriba), barra (centro) y videos sugeridos (abajo). Arriba/abajo cambian de zona;
' izquierda/derecha mueven la barra (±10 s) o recorren los sugeridos; OK pausa o activa lo enfocado.
' Adelante/atrás ±30 s. Atrás cierra la descripción y luego oculta los controles; con los controles
' ocultos la pantalla padre detiene el video. La franja se oculta a los 5 s sin actividad.
' La línea de tiempo se actualiza con un temporizador (cada 0.5 s) mientras el reproductor está activo.
' Reanudación por video en el registro "inv_positions" del perfil activo.
' Ciclo de vida: PlayStream inicia todo; HaltStream detiene y libera.

sub init()
    m.vid = m.top.FindNode("ipVideo")
    m.controls = m.top.FindNode("ipControls")
    m.shade = m.top.FindNode("ipShade")
    m.title = m.top.FindNode("ipTitle")
    m.descBtn = m.top.FindNode("ipDescBtn")
    m.desc = m.top.FindNode("ipDesc")
    m.sugRow = m.top.FindNode("ipSugRow")
    m.fill = m.top.FindNode("ipFill")
    m.knob = m.top.FindNode("ipKnob")
    m.elapsed = m.top.FindNode("ipElapsed")
    m.total = m.top.FindNode("ipTotal")
    m.preview = m.top.FindNode("ipPreview")
    m.busy = m.top.FindNode("ipBusy")
    m.hideTimer = m.top.FindNode("ipHideTimer")
    m.saveTimer = m.top.FindNode("ipSaveTimer")
    m.tickTimer = m.top.FindNode("ipTickTimer")
    m.trackWidth = 1680
    m.active = false
    m.videoId = ""
    m.profileId = ""
    m.seekTarget = -1.0
    m.zone = ""
    m.descOpen = false
    m.sugIndex = 0
    m.sugIds = []
    m.sugTitles = []
    m.sugLabels = []
    m.tickCount = 0
    m.vid.ObserveField("state", "OnIplState")
    m.vid.ObserveField("position", "OnIplPosition")
    m.vid.ObserveField("duration", "OnIplDuration")
    m.hideTimer.ObserveField("fire", "OnIplHideTimer")
    m.saveTimer.ObserveField("fire", "OnIplSaveTimer")
    m.tickTimer.ObserveField("fire", "OnIplTick")
    m.controls.visible = false
    m.preview.visible = false
    m.busy.visible = false
    m.sugRow.visible = false
    m.desc.visible = false
    m.descBtn.visible = false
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
    if GetInterface(val, "ifInt") <> invalid then return val + 0.0
    return 0.0
end function

function IplInt(val as Dynamic) as Integer
    if val = invalid then return 0
    if GetInterface(val, "ifInt") <> invalid then return val
    return 0
end function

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

function IplCurrentPos() as Float
    if m.seekTarget >= 0 then return m.seekTarget
    return IplNum(m.vid.position)
end function

' ---------- Degradado de lectura (abajo hacia arriba) ----------
' Franjas horizontales con opacidad creciente hacia la parte inferior; no depende de Effect.

sub IplBuildShade()
    m.shade.RemoveChildren(m.shade.GetChildren(-1, 0))
    steps = 40
    topY = 470
    stepH = Int((1080 - topY) / steps)
    for i = 0 to steps - 1
        r = m.shade.CreateChild("Rectangle")
        r.translation = [0, topY + i * stepH]
        r.width = 1920
        r.height = stepH + 1
        r.color = "0x0D242AFF"
        f = (i + 1.0) / steps
        r.opacity = 0.92 * f * f
    end for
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
    if m.active <> true then return
    if m.videoId = "" or m.profileId = "" then return
    dur = IplNum(m.vid.duration)
    curPos = IplNum(m.vid.position)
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

' ---------- Descripción y videos sugeridos ----------

sub IplSetInfo(desc as String, related as Dynamic)
    m.desc.text = desc
    m.descOpen = false
    m.descBtn.visible = (desc <> "")
    IplBuildSuggestions(related)
end sub

sub IplBuildSuggestions(list as Dynamic)
    m.sugRow.RemoveChildren(m.sugRow.GetChildren(-1, 0))
    m.sugIds = []
    m.sugTitles = []
    m.sugLabels = []
    m.sugIndex = 0
    if type(list) = "roArray"
        for each r in list
            if m.sugIds.Count() >= 6 then exit for
            if type(r) = "roAssociativeArray" and IplStr(r.id) <> ""
                IplAddSuggestion(r)
            end if
        end for
    end if
    m.sugRow.visible = (m.sugIds.Count() > 0)
end sub

sub IplAddSuggestion(r as Object)
    i = m.sugIds.Count()
    m.sugIds.Push(IplStr(r.id))
    m.sugTitles.Push(IplStr(r.title))
    tile = m.sugRow.CreateChild("Group")
    tile.translation = [i * 280, 0]
    back = tile.CreateChild("Rectangle")
    back.width = 260
    back.height = 146
    back.color = "0x173F42FF"
    pic = tile.CreateChild("Poster")
    pic.width = 260
    pic.height = 146
    pic.loadWidth = 260
    pic.loadHeight = 146
    pic.loadDisplayMode = "scaleToZoom"
    pic.uri = IplStr(r.thumb)
    lbl = tile.CreateChild("Label")
    lbl.translation = [0, 152]
    lbl.width = 260
    lbl.height = 36
    lbl.color = "0xB8C4C2FF"
    fnt = CreateObject("roSGNode", "Font")
    fnt.uri = "font:SystemFontFile"
    fnt.size = 20
    lbl.font = fnt
    lbl.text = IplStr(r.title)
    m.sugLabels.Push(lbl)
end sub

' ---------- Zonas, foco y visibilidad ----------
' El foco de los sugeridos se indica con el color del texto (sin recuadro).

sub IplRenderFocus()
    m.desc.visible = (m.descOpen = true)
    m.descBtn.color = "0xB8C4C2FF"
    if m.zone = "desc" then m.descBtn.color = "0xF8F5EEFF"
    for i = 0 to m.sugLabels.Count() - 1
        m.sugLabels[i].color = "0xB8C4C2FF"
        if m.zone = "sug" and i = m.sugIndex then m.sugLabels[i].color = "0xF8F5EEFF"
    end for
end sub

sub IplShowControls()
    m.controls.visible = true
    if m.zone = "" then m.zone = "bar"
    IplRenderFocus()
    IplRenderProgress()
    m.hideTimer.control = "stop"
    m.hideTimer.control = "start"
end sub

sub IplHideControls()
    m.hideTimer.control = "stop"
    m.controls.visible = false
    m.preview.visible = false
    m.zone = ""
    m.descOpen = false
    m.desc.visible = false
end sub

sub IplMove(key as String)
    if m.zone = "bar"
        if key = "left" then IplSeekBy(-10)
        if key = "right" then IplSeekBy(10)
        if key = "up" and m.descBtn.visible = true then m.zone = "desc"
        if key = "down" and m.sugIds.Count() > 0 then m.zone = "sug"
    else if m.zone = "sug"
        if key = "left" and m.sugIndex > 0 then m.sugIndex = m.sugIndex - 1
        if key = "right" and m.sugIndex < m.sugIds.Count() - 1 then m.sugIndex = m.sugIndex + 1
        if key = "up" then m.zone = "bar"
    else if m.zone = "desc"
        if key = "down" then m.zone = "bar"
    end if
    IplShowControls()
end sub

sub IplActivate()
    if m.zone = "desc"
        m.descOpen = not m.descOpen
    else if m.zone = "sug"
        IplPickSuggestion()
        return
    else
        IplTogglePause()
    end if
    IplShowControls()
end sub

sub IplPickSuggestion()
    if m.sugIndex < 0 or m.sugIndex >= m.sugIds.Count() then return
    m.top.pickVideo = { id: m.sugIds[m.sugIndex], title: m.sugTitles[m.sugIndex] }
end sub

' ---------- Barra de progreso y tiempo ----------

sub IplRenderProgress()
    curPos = IplCurrentPos()
    dur = IplNum(m.vid.duration)
    w = Int(m.trackWidth * IplFrac(curPos, dur))
    m.fill.width = w
    m.knob.translation = [112 + w, 996]
    m.elapsed.text = IplClock(curPos)
    m.total.text = IplClock(dur)
end sub

sub IplPlacePreview(curPos as Float, dur as Float)
    x = 120 + Int(m.trackWidth * IplFrac(curPos, dur)) - 100
    if x < 20 then x = 20
    if x > 1700 then x = 1700
    m.preview.translation = [x, 956]
end sub

sub IplTogglePause()
    if m.vid.state = "paused"
        m.vid.control = "resume"
    else
        m.vid.control = "pause"
    end if
end sub

sub IplSeekBy(delta as Integer)
    if m.active <> true then return
    dur = IplNum(m.vid.duration)
    target = IplCurrentPos() + delta
    if target < 0 then target = 0.0
    if dur > 0 and target > dur - 1 then target = dur - 1
    m.seekTarget = target
    m.vid.seek = target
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
    m.tickCount = 0
    m.videoId = IplStr(args.videoId)
    m.profileId = IplStr(args.profileId)
    m.top.errorCode = 0
    m.top.errorMessage = ""
    m.title.text = IplStr(args.title)
    related = []
    if type(args.related) = "roArray" then related = args.related
    IplSetInfo(IplStr(args.description), related)
    IplHideControls()
    m.busy.visible = true
    agent = CreateObject("roHttpAgent")
    ua = IplStr(args.userAgent)
    if ua <> ""
        headers = { "User-Agent": ua }
        agent.SetHeaders(headers)
    end if
    m.vid.SetHttpAgent(agent)
    content = CreateObject("roSGNode", "ContentNode")
    content.url = IplStr(args.url)
    content.streamformat = "dash"
    content.title = IplStr(args.title)
    content.playStart = IplResumeAt(m.profileId, m.videoId)
    m.vid.enableTrickPlay = false
    m.vid.notificationInterval = 0.5
    m.vid.content = content
    m.vid.control = "play"
    m.saveTimer.control = "stop"
    m.saveTimer.control = "start"
    m.tickTimer.control = "stop"
    m.tickTimer.control = "start"
    m.vid.SetFocus(true)
    return true
end function

function HaltStream() as Boolean
    if m.active = true then IplSaveNow()
    m.active = false
    m.saveTimer.control = "stop"
    m.tickTimer.control = "stop"
    IplHideControls()
    m.vid.control = "stop"
    m.vid.content = invalid
    m.busy.visible = false
    return true
end function

' ---------- Observadores y temporizadores ----------

sub OnIplState()
    if m.active <> true then return
    st = IplStr(m.vid.state)
    print "[Praxi][YouTube][Inv] reproductor estado=" + st
    if st = "buffering" then m.busy.visible = true
    if st = "playing" or st = "paused" then m.busy.visible = false
    if st = "error"
        m.top.errorCode = IplInt(m.vid.errorCode)
        m.top.errorMessage = IplStr(m.vid.errorMsg)
    end if
    if st = "finished"
        m.saveTimer.control = "stop"
        m.tickTimer.control = "stop"
        IplForget()
    end if
    m.top.state = st
end sub

sub OnIplPosition()
    if m.active <> true then return
    m.seekTarget = -1.0
    IplRenderProgress()
end sub

sub OnIplDuration()
    if m.active <> true then return
    IplRenderProgress()
end sub

' Actualiza la línea de tiempo de forma periódica; registra posición y duración cada 10 s para diagnóstico.
sub OnIplTick()
    if m.active <> true then return
    m.seekTarget = -1.0
    IplRenderProgress()
    m.tickCount = m.tickCount + 1
    if m.tickCount mod 20 = 0
        print "[Praxi][YouTube][Inv] tiempo pos=" + IplNum(m.vid.position).ToStr() + " dur=" + IplNum(m.vid.duration).ToStr() + " estado=" + IplStr(m.vid.state)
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
        if m.controls.visible <> true then return false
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
        if m.controls.visible <> true
            IplTogglePause()
            IplShowControls()
        else
            IplActivate()
        end if
        return true
    end if
    if key = "left" or key = "right" or key = "up" or key = "down"
        if m.controls.visible <> true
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
