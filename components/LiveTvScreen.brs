sub init()
    m.channelList = m.top.FindNode("channelList")
    m.videoContainer = m.top.FindNode("videoContainer")
    m.noSignalScrim = m.top.FindNode("noSignalScrim")
    m.noSignalPoster = m.top.FindNode("noSignalPoster")
    m.noSignalLabel = m.top.FindNode("noSignalLabel")
    m.focusRing = m.top.FindNode("focusRing")
    m.channelBar = m.top.FindNode("channelBar")
    m.channelNameLabel = m.top.FindNode("channelNameLabel")
    m.channelHintLabel = m.top.FindNode("channelHintLabel")
    m.channelPanel = m.top.FindNode("channelPanel")
    m.brandLogo = m.top.FindNode("praxiBrandLogo")
    m.guardTimer = m.top.FindNode("guardTimer")
    m.userIndex = 0
    m.guardActive = false
    m.freezingFocus = false
    m.top.ObserveField("content", "OnContentChanged")
    m.top.ObserveField("selectedIndex", "OnSelectedIndexChanged")
    m.top.ObserveField("channelName", "OnChannelNameChanged")
    m.top.ObserveField("isFullscreen", "OnFullscreenChanged")
    m.top.ObserveField("statusText", "OnStatusTextChanged")
    m.top.ObserveField("focusTarget", "OnFocusTargetChanged")
    m.top.ObserveField("contentRevision", "OnContentRevisionChanged")
    m.top.ObserveField("visible", "OnVisibilityChanged")
    m.top.ObserveField("playerNode", "OnPlayerNodeChanged")
    AttachPlayerNode(m.top.playerNode)
    if m.guardTimer <> invalid then m.guardTimer.ObserveField("fire", "OnGuardTimeout")
    if m.channelList <> invalid
        m.channelList.ObserveField("itemFocused", "OnItemFocused")
    end if
    UpdateNoSignal()
    UpdateFocusVisuals()
end sub

sub OnPlayerNodeChanged(event as Object)
    AttachPlayerNode(event.GetData())
end sub

sub AttachPlayerNode(playerNode as Object)
    if m.player <> invalid
        m.player.UnobserveField("state")
        m.player.UnobserveField("visible")
    end if
    m.player = playerNode
    if m.player <> invalid
        m.player.ObserveField("state", "OnPlayerStateChanged")
        m.player.ObserveField("visible", "OnPlayerVisibleChanged")
    end if
    SyncVisiblePlayerState()
end sub

sub OnVisibilityChanged(event as Object)
    if event.GetData() <> true
        ResetLiveTvState()
        return
    end if
    SyncVisiblePlayerState()
end sub

sub SyncVisiblePlayerState()
    if m.player = invalid then return
    m.top.playerState = SafeLiveTvString(m.player.state)
    UpdateNoSignal()
end sub

' Limpieza visual al ocultar la pantalla; conserva la selección para restaurarla al volver.
sub ResetLiveTvState()
    if m.guardTimer <> invalid then m.guardTimer.control = "stop"
    m.guardActive = false
    m.freezingFocus = false
    if m.top <> invalid
        m.top.isFullscreen = false
        m.top.statusText = ""
        m.top.channelName = ""
        m.top.playerState = "stopped"
        m.top.focusTarget = "list"
        m.top.content = invalid
    end if
end sub

sub OnContentChanged(event as Object)
    if m.channelList = invalid then return
    m.channelList.content = event.GetData()
    if m.top.selectedIndex < 0 then m.top.selectedIndex = 0
    m.userIndex = m.top.selectedIndex
    m.channelList.jumpToItem = m.top.selectedIndex
end sub

sub OnSelectedIndexChanged(event as Object)
    if m.channelList = invalid then return
    idx = event.GetData()
    if idx < 0 then idx = 0
    if idx = m.userIndex then return
    m.userIndex = idx
    m.channelList.jumpToItem = idx
end sub

' 17c82/LiveGuideBatch avisa antes (< 0) y después (> 0) de modificar el contenido.
' Congela m.userIndex durante la mutación y restaura la posición para evitar saltos al inicio.
sub OnContentRevisionChanged(event as Object)
    rev = event.GetData()
    m.guardActive = true
    if m.guardTimer <> invalid
        m.guardTimer.control = "stop"
        m.guardTimer.control = "start"
    end if
    if rev <> invalid and rev < 0
        m.freezingFocus = true
        return
    end if
    m.freezingFocus = false
    if m.channelList = invalid then return
    count = 0
    if m.channelList.content <> invalid then count = m.channelList.content.GetChildCount()
    if count > 0 and m.userIndex >= 0 and m.userIndex < count
        m.top.selectedIndex = m.userIndex
        if m.channelList.itemFocused <> m.userIndex then m.channelList.jumpToItem = m.userIndex
    end if
end sub

sub OnGuardTimeout(event as Object)
    m.freezingFocus = false
    m.guardActive = false
end sub

sub OnChannelNameChanged(event as Object)
    if m.channelNameLabel <> invalid
        name = SafeLiveTvString(event.GetData())
        if name = "" then name = "TV EN VIVO"
        m.channelNameLabel.text = name
    end if
end sub

sub OnFullscreenChanged(event as Object)
    fullscreen = (event.GetData() = true)
    if m.channelPanel <> invalid then m.channelPanel.visible = not fullscreen
    if m.videoContainer <> invalid then m.videoContainer.visible = not fullscreen
    if m.channelBar <> invalid then m.channelBar.visible = not fullscreen
    if m.brandLogo <> invalid then m.brandLogo.visible = not fullscreen
    UpdateFocusVisuals()
end sub

sub OnFocusTargetChanged(event as Object)
    UpdateFocusVisuals()
end sub

sub OnStatusTextChanged(event as Object)
    UpdateNoSignal()
end sub

sub OnItemFocused(event as Object)
    idx = event.GetData()
    if idx = invalid then return
    if idx < 0 then return
    if m.freezingFocus = true then return
    if m.guardActive = true and m.userIndex > 0 and (idx = 0 or Abs(idx - m.userIndex) > 1)
        m.channelList.jumpToItem = m.userIndex
        return
    end if
    m.userIndex = idx
    m.top.selectedIndex = idx
end sub


' El estado del reproductor solo se refleja en playerState; el aviso del cuadro depende de la
' visibilidad del reproductor (UpdateNoSignal), no de estos estados transitorios.
sub OnPlayerStateChanged(event as Object)
    if m.top.visible <> true then return
    m.top.playerState = SafeLiveTvString(event.GetData())
    UpdateNoSignal()
end sub

' El aviso solo aparece cuando no hay reproductor activo (sin canal, o tras cerrarlo con un
' mensaje). Con el reproductor visible —cargando, reproduciendo, reintentando o en error— el
' cuadro queda libre y el estado va en la barra del reproductor. Así "Selecciona un canal"
' no aparece durante un reintento ni después de recuperar la señal.
sub UpdateNoSignal()
    playerVisible = (m.player <> invalid and m.player.visible = true)
    playerState = SafeLiveTvString(m.top.playerState)
    playerActive = (playerState = "playing" or playerState = "buffering")
    showOverlay = (not playerVisible and not playerActive)
    text = SafeLiveTvString(m.top.statusText)
    if text = "" then text = "Selecciona un canal para comenzar"
    if m.noSignalLabel <> invalid then m.noSignalLabel.text = text
    if m.noSignalScrim <> invalid then m.noSignalScrim.visible = showOverlay
    if m.noSignalPoster <> invalid then m.noSignalPoster.visible = showOverlay
    if m.noSignalLabel <> invalid then m.noSignalLabel.visible = showOverlay
end sub

sub OnPlayerVisibleChanged(event as Object)
    UpdateNoSignal()
end sub

sub UpdateFocusVisuals()
    target = SafeLiveTvString(m.top.focusTarget)
    fullscreen = (m.top.isFullscreen = true)
    if m.focusRing <> invalid then m.focusRing.visible = ((target = "video") and (not fullscreen))
    if m.channelHintLabel <> invalid
        if target = "video"
            m.channelHintLabel.text = "OK: pantalla completa  ·  Derecha: lista de canales"
        else
            m.channelHintLabel.text = "OK: reproducir  ·  Izquierda: video"
        end if
    end if
end sub

function SafeLiveTvString(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function
