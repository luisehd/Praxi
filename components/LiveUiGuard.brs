' Guard de foco y recuperacion para la pantalla de TV en vivo.
' Este script se incluye en HomeScreen; los nodos pertenecen a LiveTvScreen.

sub LiveUiInit(sectionRoot as Object, videoBox as Object, channelList as Object, genreGrid as Object, playerNode as Object, videoW as Integer, videoH as Integer)
    if sectionRoot = invalid or videoBox = invalid then return
    if m.liveUi <> invalid
        if m.liveUi.root <> invalid
            if m.liveUi.root.isSameNode(sectionRoot)
                m.liveUi.videoBox = videoBox
                m.liveUi.channelList = channelList
                m.liveUi.genreGrid = genreGrid
                m.liveUi.player = playerNode
                m.liveUi.videoW = videoW
                m.liveUi.videoH = videoH
                m.liveUi.active = true
                if m.liveUi.guardTimer <> invalid then m.liveUi.guardTimer.control = "start"
                if m.liveUi.legend <> invalid then m.liveUi.legend.visible = not m.liveUi.fullscreen
                if not m.liveUi.focusObserved
                    videoBox.ObserveField("focused", "LiveUiOnVideoFocusEvent")
                    m.liveUi.focusObserved = true
                end if
                return
            end if
        end if
        LiveUiDeactivate()
    end if
    m.liveUi = {
        root: sectionRoot, videoBox: videoBox, channelList: channelList,
        genreGrid: genreGrid, player: playerNode, videoW: videoW, videoH: videoH,
        fullscreen: false, active: true, focusObserved: false,
        ring: invalid, legend: invalid, errorLabel: invalid, hint: invalid,
        guardTimer: invalid, errorTimer: invalid
    }
    if sectionRoot.HasField("isFullscreen")
        m.liveUi.fullscreen = (sectionRoot.isFullscreen = true)
    end if
    videoBox.ObserveField("focused", "LiveUiOnVideoFocusEvent")
    m.liveUi.focusObserved = true
    LiveUiBuildRing()
    LiveUiBuildHint()
    LiveUiBuildLegend()
    LiveUiBuildErrorLabel()
    LiveUiBuildTimers()
end sub

sub LiveUiBuildRing()
    if m.liveUi = invalid then return
    box = m.liveUi.videoBox
    if box = invalid then return
    ring = CreateObject("roSGNode", "Group")
    if ring = invalid then return
    ring.id = "liveUiVideoFocusRing"
    ring.translation = [-6, -6]
    ring.visible = false
    thickness = 5
    topEdge = ring.CreateChild("Rectangle")
    bottomEdge = ring.CreateChild("Rectangle")
    leftEdge = ring.CreateChild("Rectangle")
    rightEdge = ring.CreateChild("Rectangle")
    if topEdge <> invalid
        topEdge.width = m.liveUi.videoW + 12
        topEdge.height = thickness
        topEdge.color = "0x35D5DEFF"
    end if
    if bottomEdge <> invalid
        bottomEdge.width = m.liveUi.videoW + 12
        bottomEdge.height = thickness
        bottomEdge.translation = [0, m.liveUi.videoH + 7]
        bottomEdge.color = "0x35D5DEFF"
    end if
    if leftEdge <> invalid
        leftEdge.width = thickness
        leftEdge.height = m.liveUi.videoH + 12
        leftEdge.color = "0x35D5DEFF"
    end if
    if rightEdge <> invalid
        rightEdge.width = thickness
        rightEdge.height = m.liveUi.videoH + 12
        rightEdge.translation = [m.liveUi.videoW + 7, 0]
        rightEdge.color = "0x35D5DEFF"
    end if
    box.appendChild(ring)
    m.liveUi.ring = ring
end sub

sub LiveUiBuildHint()
    if m.liveUi = invalid then return
    box = m.liveUi.videoBox
    if box = invalid then return
    hint = CreateObject("roSGNode", "Label")
    if hint = invalid then return
    hint.id = "liveUiVideoHint"
    hint.text = "OK: pantalla completa"
    hint.width = m.liveUi.videoW
    hint.height = 36
    hint.horizAlign = "right"
    hint.translation = [0, m.liveUi.videoH - 44]
    hint.font = "font:SmallBoldSystemFont"
    hint.color = "0x35D5DEFF"
    hint.visible = false
    box.appendChild(hint)
    m.liveUi.hint = hint
end sub

sub LiveUiBuildLegend()
    if m.liveUi = invalid then return
    root = m.liveUi.root
    box = m.liveUi.videoBox
    if root = invalid or box = invalid then return
    legend = CreateObject("roSGNode", "Group")
    if legend = invalid then return
    legend.id = "liveUiNavLegend"
    legend.visible = not m.liveUi.fullscreen
    baseX = 0
    baseY = 0
    if box.translation <> invalid
        baseX = box.translation[0]
        baseY = box.translation[1]
    end if
    legend.translation = [baseX, baseY + m.liveUi.videoH + 20]
    lines = [
        "Izquierda / Derecha: cambiar entre TV y lista de canales",
        "Arriba / Abajo: recorrer canales",
        "OK en TV: pantalla completa  |  OK en canal: reproducir",
        "ATRAS: volver"
    ]
    offsetY = 0
    for each lineText in lines
        lbl = CreateObject("roSGNode", "Label")
        if lbl <> invalid
            lbl.text = lineText
            lbl.width = m.liveUi.videoW
            lbl.height = 30
            lbl.horizAlign = "left"
            lbl.translation = [0, offsetY]
            lbl.font = "font:SmallSystemFont"
            lbl.color = "0x9FB3CFFF"
            legend.appendChild(lbl)
        end if
        offsetY = offsetY + 32
    end for
    root.appendChild(legend)
    m.liveUi.legend = legend
end sub

sub LiveUiBuildErrorLabel()
    if m.liveUi = invalid then return
    root = m.liveUi.root
    box = m.liveUi.videoBox
    if root = invalid or box = invalid then return
    lbl = CreateObject("roSGNode", "Label")
    if lbl = invalid then return
    lbl.id = "liveUiErrorLabel"
    lbl.width = m.liveUi.videoW
    lbl.height = 72
    lbl.horizAlign = "center"
    lbl.vertAlign = "center"
    lbl.wrap = true
    lbl.numLines = 2
    baseX = 0
    baseY = 0
    if box.translation <> invalid
        baseX = box.translation[0]
        baseY = box.translation[1]
    end if
    lbl.translation = [baseX, baseY + 40]
    lbl.font = "font:MediumBoldSystemFont"
    lbl.color = "0xF59E0BFF"
    lbl.visible = false
    root.appendChild(lbl)
    m.liveUi.errorLabel = lbl
end sub

sub LiveUiBuildTimers()
    if m.liveUi = invalid then return
    root = m.liveUi.root
    if root = invalid then return
    guard = CreateObject("roSGNode", "Timer")
    if guard <> invalid
        guard.id = "liveUiFocusGuardTimer"
        guard.repeat = true
        guard.duration = 0.7
        guard.ObserveField("fire", "LiveUiOnFocusGuardTick")
        root.appendChild(guard)
        guard.control = "start"
        m.liveUi.guardTimer = guard
    end if
    errTimer = CreateObject("roSGNode", "Timer")
    if errTimer <> invalid
        errTimer.id = "liveUiErrorTimer"
        errTimer.repeat = false
        errTimer.duration = 6
        errTimer.ObserveField("fire", "LiveUiOnErrorTimerTick")
        root.appendChild(errTimer)
        m.liveUi.errorTimer = errTimer
    end if
end sub

sub LiveUiOnFocusGuardTick()
    LiveUiEnsureFocus()
end sub

sub LiveUiOnErrorTimerTick()
    if m.liveUi = invalid then return
    if m.liveUi.errorLabel <> invalid then m.liveUi.errorLabel.visible = false
end sub

sub LiveUiOnVideoFocusEvent(event as Object)
    if event = invalid then return
    LiveUiOnVideoFocusChanged(event.GetData() = true)
end sub

sub LiveUiEnsureFocus()
    if m.liveUi = invalid then return
    if not m.liveUi.active then return
    root = m.liveUi.root
    if root = invalid then return
    if root.visible <> true then return
    scene = invalid
    if m.top <> invalid then scene = m.top.GetScene()
    if scene <> invalid
        if scene.dialog <> invalid then return
    end if
    if root.isInFocusChain() then return
    target = invalid
    if m.liveUi.fullscreen
        if m.top <> invalid then m.top.SetFocus(true)
        return
    else if LiveUiCanFocusList()
        target = m.liveUi.channelList
    else if m.liveUi.genreGrid <> invalid and m.liveUi.genreGrid.visible
        target = m.liveUi.genreGrid
    else if m.liveUi.videoBox <> invalid and m.liveUi.videoBox.visible
        target = m.liveUi.videoBox
    end if
    if target <> invalid
        target.SetFocus(true)
        LiveUiLog("FOCO: restaurado a " + target.id)
    end if
end sub

function LiveUiCanFocusList() as Boolean
    if m.liveUi = invalid then return false
    listNode = m.liveUi.channelList
    if listNode = invalid then return false
    if not listNode.visible then return false
    listContent = listNode.content
    if listContent = invalid then return false
    children = listContent.GetChildren(-1, 0)
    if children = invalid then return false
    return children.Count() > 0
end function

sub LiveUiOnVideoFocusChanged(focused as Boolean)
    if m.liveUi = invalid then return
    showRing = focused and not m.liveUi.fullscreen and m.liveUi.active
    if m.liveUi.ring <> invalid then m.liveUi.ring.visible = showRing
    if m.liveUi.hint <> invalid then m.liveUi.hint.visible = showRing
end sub

sub LiveUiSetFullscreen(flag as Boolean)
    if m.liveUi = invalid then return
    m.liveUi.fullscreen = flag
    root = m.liveUi.root
    if root <> invalid
        if root.HasField("isFullscreen") then root.isFullscreen = flag
    end if
    if m.liveUi.ring <> invalid then m.liveUi.ring.visible = false
    if m.liveUi.hint <> invalid then m.liveUi.hint.visible = false
    if m.liveUi.legend <> invalid then m.liveUi.legend.visible = not flag
    if m.liveUi.errorLabel <> invalid and flag then m.liveUi.errorLabel.visible = false
end sub

sub LiveUiShowError(message as String)
    if m.liveUi = invalid then return
    if m.liveUi.errorLabel = invalid then return
    m.liveUi.errorLabel.text = message
    m.liveUi.errorLabel.visible = not m.liveUi.fullscreen
    if m.liveUi.errorTimer <> invalid
        m.liveUi.errorTimer.control = "stop"
        m.liveUi.errorTimer.control = "start"
    end if
end sub

sub LiveUiRecover(reason as String)
    if m.liveUi = invalid then return
    if not m.liveUi.active then return
    LiveUiLog("RECOVER: " + reason)
    m.liveUi.fullscreen = false
    m.liveFullscreen = false
    m.region = "liveList"
    root = m.liveUi.root
    if root <> invalid
        root.visible = true
        if root.HasField("isFullscreen") then root.isFullscreen = false
    end if
    if m.liveUi.player <> invalid
        m.liveUi.player.displayMode = "embedded"
        m.liveUi.player.statusMessage = ""
        m.liveUi.player.visible = true
    end if
    if m.liveUi.videoBox <> invalid then m.liveUi.videoBox.visible = true
    if root <> invalid
        panel = root.FindNode("channelPanel")
        if panel <> invalid then panel.visible = true
    end if
    if m.liveUi.channelList <> invalid then m.liveUi.channelList.visible = true
    if m.liveUi.legend <> invalid then m.liveUi.legend.visible = true
    if m.liveUi.ring <> invalid then m.liveUi.ring.visible = false
    if m.liveUi.hint <> invalid then m.liveUi.hint.visible = false
    LiveUiShowError("No se pudo mantener la señal. Elige otro canal o reintenta.")
    if LiveUiCanFocusList()
        m.liveUi.channelList.SetFocus(true)
    else if m.liveUi.videoBox <> invalid
        m.liveUi.videoBox.SetFocus(true)
    else
        LiveUiEnsureFocus()
    end if
end sub

function LiveUiBackHandled() as Boolean
    if m.liveUi = invalid then return false
    if not m.liveUi.active then return false
    if m.liveUi.fullscreen
        ExitLiveFullscreen()
        return true
    end if
    return false
end function

sub LiveUiDeactivate()
    if m.liveUi = invalid then return
    m.liveUi.active = false
    if m.liveUi.guardTimer <> invalid then m.liveUi.guardTimer.control = "stop"
    if m.liveUi.errorTimer <> invalid then m.liveUi.errorTimer.control = "stop"
    if m.liveUi.videoBox <> invalid and m.liveUi.focusObserved
        m.liveUi.videoBox.UnobserveField("focused")
        m.liveUi.focusObserved = false
    end if
    if m.liveUi.ring <> invalid then m.liveUi.ring.visible = false
    if m.liveUi.hint <> invalid then m.liveUi.hint.visible = false
    if m.liveUi.legend <> invalid then m.liveUi.legend.visible = false
    if m.liveUi.errorLabel <> invalid then m.liveUi.errorLabel.visible = false
end sub

sub LiveUiLog(message as String)
    print "LiveUi " + message
end sub
