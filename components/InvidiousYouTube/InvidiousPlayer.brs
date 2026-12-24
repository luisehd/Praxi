' Reproductor propio para YouTube con Invidious (build 379).
' Sólo lo usa el módulo Invidious; el VideoPlayer compartido de Praxi no se toca.
' Controles: OK pausa/reanuda; izquierda/derecha ±10 s; adelante/atrás ±30 s;
' arriba/abajo muestran los controles. Atrás lo gestiona la pantalla padre.
' Reanudación por video en el registro "inv_positions" del perfil activo.
' Ciclo de vida: PlayStream inicia todo; HaltStream detiene y libera.

sub init()
    m.vid = m.top.FindNode("ipVideo")
    m.controls = m.top.FindNode("ipControls")
    m.title = m.top.FindNode("ipTitle")
    m.fill = m.top.FindNode("ipFill")
    m.knob = m.top.FindNode("ipKnob")
    m.elapsed = m.top.FindNode("ipElapsed")
    m.total = m.top.FindNode("ipTotal")
    m.preview = m.top.FindNode("ipPreview")
    m.busy = m.top.FindNode("ipBusy")
    m.hideTimer = m.top.FindNode("ipHideTimer")
    m.saveTimer = m.top.FindNode("ipSaveTimer")
    m.trackWidth = 1680
    m.active = false
    m.videoId = ""
    m.profileId = ""
    m.seekTarget = -1.0
    m.vid.ObserveField("state", "OnIplState")
    m.vid.ObserveField("position", "OnIplPosition")
    m.vid.ObserveField("duration", "OnIplDuration")
    m.hideTimer.ObserveField("fire", "OnIplHideTimer")
    m.saveTimer.ObserveField("fire", "OnIplSaveTimer")
    m.controls.visible = false
    m.preview.visible = false
    m.busy.visible = false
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

' ---------- Interfaz ----------

sub IplRenderProgress()
    curPos = IplCurrentPos()
    dur = IplNum(m.vid.duration)
    w = Int(m.trackWidth * IplFrac(curPos, dur))
    m.fill.width = w
    m.knob.translation = [112 + w, 902]
    m.elapsed.text = IplClock(curPos)
    m.total.text = IplClock(dur)
end sub

sub IplPlacePreview(curPos as Float, dur as Float)
    x = 120 + Int(m.trackWidth * IplFrac(curPos, dur)) - 100
    if x < 20 then x = 20
    if x > 1700 then x = 1700
    m.preview.translation = [x, 846]
end sub

sub IplShowControls(show as Boolean)
    m.controls.visible = show
    m.hideTimer.control = "stop"
    if show
        IplRenderProgress()
        m.hideTimer.control = "start"
    else
        m.preview.visible = false
    end if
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
    IplShowControls(true)
end sub

' ---------- API pública (CallFunc) ----------

function PlayStream(args as Object) as Boolean
    if m.active = true then IplSaveNow()
    m.active = true
    m.vid.control = "stop"
    m.seekTarget = -1.0
    m.videoId = IplStr(args.videoId)
    m.profileId = IplStr(args.profileId)
    m.top.errorCode = 0
    m.top.errorMessage = ""
    m.title.text = IplStr(args.title)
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
    m.vid.SetFocus(true)
    IplShowControls(true)
    return true
end function

function HaltStream() as Boolean
    if m.active = true then IplSaveNow()
    m.active = false
    m.saveTimer.control = "stop"
    m.hideTimer.control = "stop"
    m.vid.control = "stop"
    m.vid.content = invalid
    m.busy.visible = false
    m.controls.visible = false
    m.preview.visible = false
    return true
end function

' ---------- Observadores y temporizadores ----------

sub OnIplState()
    if m.active <> true then return
    st = IplStr(m.vid.state)
    if st = "buffering" then m.busy.visible = true
    if st = "playing" or st = "paused" then m.busy.visible = false
    if st = "error"
        m.top.errorCode = IplInt(m.vid.errorCode)
        m.top.errorMessage = IplStr(m.vid.errorMsg)
    end if
    if st = "finished"
        m.saveTimer.control = "stop"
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

sub OnIplHideTimer()
    m.controls.visible = false
    m.preview.visible = false
end sub

sub OnIplSaveTimer()
    IplSaveNow()
end sub

' ---------- Teclas ----------

function OnKeyEvent(key as String, press as Boolean) as Boolean
    if press <> true or m.active <> true then return false
    if key = "OK" or key = "play"
        IplTogglePause()
        IplShowControls(true)
        return true
    else if key = "left"
        IplSeekBy(-10)
        return true
    else if key = "right"
        IplSeekBy(10)
        return true
    else if key = "rev"
        IplSeekBy(-30)
        return true
    else if key = "fwd"
        IplSeekBy(30)
        return true
    else if key = "up" or key = "down"
        IplShowControls(true)
        return true
    end if
    return false
end function
