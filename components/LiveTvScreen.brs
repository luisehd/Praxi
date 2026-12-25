sub init()
    m.channelList = m.top.FindNode("channelList")
    m.videoContainer = m.top.FindNode("videoContainer")
    m.noSignalScrim = m.top.FindNode("noSignalScrim")
    m.noSignalPoster = m.top.FindNode("noSignalPoster")
    m.noSignalLabel = m.top.FindNode("noSignalLabel")
    m.focusRing = m.top.FindNode("focusRing")
    m.channelBar = m.top.FindNode("channelBar")
    m.liveEpgPanel = m.top.FindNode("liveEpgPanel")
    m.epgTimeLabels = [m.top.FindNode("epgTime1"), m.top.FindNode("epgTime2"), m.top.FindNode("epgTime3")]
    m.epgTitleLabels = [m.top.FindNode("epgTitle1"), m.top.FindNode("epgTitle2"), m.top.FindNode("epgTitle3")]
    m.channelNameLabel = m.top.FindNode("channelNameLabel")
    m.altLabel = m.top.FindNode("altLabel")
    m.liveBadge = m.top.FindNode("liveBadge")
    m.legendStrip = m.top.FindNode("legendStrip")
    m.legendRow = m.top.FindNode("legendRow")
    m.editorLegendRow = m.top.FindNode("editorLegendRow")
    m.legendKey = ""
    m.channelHelpLabel = m.top.FindNode("channelHelpLabel")
    m.channelPanel = m.top.FindNode("channelPanel")
    m.channelPanelTitle = m.top.FindNode("channelPanelTitle")
    m.brandLogo = m.top.FindNode("praxiBrandLogo")
    m.praxiHeader = m.top.FindNode("praxiHeader")
    m.guardTimer = m.top.FindNode("guardTimer")
    m.userIndex = 0
    m.guardActive = false
    m.freezingFocus = false
    m.top.ObserveField("content", "OnContentChanged")
    m.top.ObserveField("selectedIndex", "OnSelectedIndexChanged")
    m.top.ObserveField("channelName", "OnChannelNameChanged")
    m.top.ObserveField("isFullscreen", "OnFullscreenChanged")
    m.top.ObserveField("epgRows", "OnEpgRowsChanged")
    m.top.ObserveField("statusText", "OnStatusTextChanged")
    m.top.ObserveField("focusTarget", "OnFocusTargetChanged")
    m.top.ObserveField("contentRevision", "OnContentRevisionChanged")
    m.top.ObserveField("visible", "OnVisibilityChanged")
    m.top.ObserveField("playerNode", "OnPlayerNodeChanged")
    m.statusLayer = m.top.FindNode("statusLayer")
    m.statusScrim = m.top.FindNode("statusScrim")
    m.statusLabel = m.top.FindNode("statusLabel")
    m.loadingOverlay = m.top.FindNode("loadingOverlay")
    m.loadingSpinner = m.top.FindNode("loadingSpinner")
    m.loadingTitleLabel = m.top.FindNode("loadingTitleLabel")
    m.loadingSubtitleLabel = m.top.FindNode("loadingSubtitleLabel")
    m.top.ObserveField("loadingVisible", "OnLoadingChanged")
    m.top.ObserveField("loadingTitle", "OnLoadingChanged")
    m.top.ObserveField("loadingSubtitle", "OnLoadingChanged")
    m.top.ObserveField("favoritesMode", "OnHelpTextChanged")
    m.top.ObserveField("helpText", "OnHelpTextChanged")
    AttachPlayerNode(m.top.playerNode)
    if m.guardTimer <> invalid then m.guardTimer.ObserveField("fire", "OnGuardTimeout")
    if m.channelList <> invalid
        m.channelList.ObserveField("itemFocused", "OnItemFocused")
    end if
    UpdateNoSignal()
    UpdateLoadingOverlay()
    UpdateEpgRows()
    if m.channelHelpLabel <> invalid then m.channelHelpLabel.text = SafeLiveTvString(m.top.helpText)
    RenderEditorLegend()
    UpdateLiveBadge()
    UpdateFocusVisuals()
end sub

sub OnPlayerNodeChanged(event as Object)
    AttachPlayerNode(event.GetData())
end sub

sub AttachPlayerNode(playerNode as Object)
    if m.player <> invalid
        m.player.UnobserveField("state")
        m.player.UnobserveField("visible")
        m.player.UnobserveField("localLiveAlternativeIndex")
        m.player.UnobserveField("localLiveAlternativeCount")
    end if
    m.player = playerNode
    if m.player <> invalid
        m.player.ObserveField("state", "OnPlayerStateChanged")
        m.player.ObserveField("visible", "OnPlayerVisibleChanged")
        m.player.ObserveField("localLiveAlternativeIndex", "OnPlayerAlternativeChanged")
        m.player.ObserveField("localLiveAlternativeCount", "OnPlayerAlternativeChanged")
    end if
    SyncVisiblePlayerState()
end sub

sub OnVisibilityChanged(event as Object)
    if event.GetData() <> true
        ResetLiveTvState()
        AttachPlayerNode(invalid)
        return
    end if
    AttachPlayerNode(m.top.playerNode)
    UpdateEpgRows()
    SyncVisiblePlayerState()
end sub

sub SyncVisiblePlayerState()
    if m.player = invalid then return
    m.top.playerState = SafeLiveTvString(m.player.state)
    SyncPraxiHeader()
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
        SyncPraxiHeader()
        m.top.focusTarget = "list"
        m.top.content = invalid
        m.top.epgRows = []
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
    if count > 0 and m.top.visible = true and m.top.focusTarget = "list"
        m.channelList.SetFocus(true)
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
    UpdateLiveBadge()
end sub

' La cabecera de Praxi no se muestra mientras hay un canal reproduciéndose o en pantalla completa.
sub SyncPraxiHeader()
    if m.praxiHeader = invalid then return
    playerState = SafeLiveTvString(m.top.playerState)
    playing = (playerState = "playing" or playerState = "buffering")
    m.praxiHeader.visible = not (m.top.isFullscreen = true or playing)
end sub

sub OnFullscreenChanged(event as Object)
    fullscreen = (event.GetData() = true)
    SyncPraxiHeader()
    if m.channelPanel <> invalid then m.channelPanel.visible = not fullscreen
    if m.videoContainer <> invalid then m.videoContainer.visible = not fullscreen
    if m.channelBar <> invalid then m.channelBar.visible = not fullscreen
    if m.brandLogo <> invalid then m.brandLogo.visible = not fullscreen
    if m.legendStrip <> invalid then m.legendStrip.visible = not fullscreen
    UpdateEpgRows()
    UpdateNoSignal()
    UpdateFocusVisuals()
end sub

sub OnFocusTargetChanged(event as Object)
    UpdateFocusVisuals()
end sub

sub OnEpgRowsChanged(event as Object)
    UpdateEpgRows()
end sub

sub UpdateEpgRows()
    rows = m.top.epgRows
    count = 0
    if type(rows) = "roArray" then count = rows.Count()
    show = (m.top.visible = true and m.top.isFullscreen <> true and count > 0)
    if m.liveEpgPanel <> invalid then m.liveEpgPanel.visible = show
    for i = 0 to 2
        timeText = ""
        titleText = ""
        if i < count
            row = rows[i]
            if row <> invalid
                timeText = SafeLiveTvString(row.time)
                titleText = SafeLiveTvString(row.title)
            end if
        end if
        if m.epgTimeLabels <> invalid and m.epgTimeLabels[i] <> invalid then m.epgTimeLabels[i].text = timeText
        if m.epgTitleLabels <> invalid and m.epgTitleLabels[i] <> invalid then m.epgTitleLabels[i].text = titleText
    end for
end sub

sub OnHelpTextChanged(event as Object)
    if m.channelHelpLabel <> invalid then m.channelHelpLabel.text = SafeLiveTvString(m.top.helpText)
    if m.channelPanelTitle <> invalid
        if m.top.favoritesMode = true
            m.channelPanelTitle.text = "FAVORITOS"
        else
            m.channelPanelTitle.text = "CANALES"
        end if
    end if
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
    ' Listas fijas de TV: Arriba en el primer canal no pasa al último; el foco se queda en el primero.
    if m.top.stopAtTop = true and m.userIndex = 0 and m.channelList <> invalid and m.channelList.content <> invalid
        count = m.channelList.content.GetChildCount()
        if count > 2 and idx = count - 1
            m.channelList.jumpToItem = 0
            return
        end if
    end if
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
    state = SafeLiveTvString(event.GetData())
    if state = "error" and m.player <> invalid and m.player.localLiveExhausted = true
        m.top.playerState = "buffering"
        SyncPraxiHeader()
        if m.top.statusText = "" or m.top.statusText = "Cargando canal..."
            m.top.statusText = "Reconectando..."
        end if
    else
        m.top.playerState = state
        SyncPraxiHeader()
    end if
    UpdateNoSignal()
end sub

' El aviso solo aparece cuando no hay reproductor activo (sin canal, o tras cerrarlo con un
' mensaje). Con el reproductor visible —cargando, reproduciendo, reintentando o en error— el
' cuadro queda libre y el estado va en la barra del reproductor. Así "Selecciona un canal"
' no aparece durante un reintento ni después de recuperar la señal.
sub UpdateNoSignal()
    playerVisible = (m.player <> invalid and m.player.visible = true)
    playerState = SafeLiveTvString(m.top.playerState)
    playing = (playerState = "playing")
    playerActive = (playing or playerState = "buffering")
    showOverlay = (not playerVisible and not playerActive)
    text = SafeLiveTvString(m.top.statusText)
    if text = "" then text = "Selecciona un canal para comenzar"
    if m.noSignalLabel <> invalid then m.noSignalLabel.text = text
    if m.noSignalScrim <> invalid then m.noSignalScrim.visible = showOverlay
    if m.noSignalPoster <> invalid then m.noSignalPoster.visible = showOverlay
    if m.noSignalLabel <> invalid then m.noSignalLabel.visible = showOverlay
    UpdateStatusLayer(playerVisible, playing, SafeLiveTvString(m.top.statusText))
end sub

' Texto de estado sobre el video mientras no está en "playing". En pantalla dividida cubre el cuadro
' del video; en pantalla completa cubre toda la pantalla (el contenedor del video se oculta ahí).
sub UpdateStatusLayer(playerVisible as Boolean, playing as Boolean, text as String)
    if m.statusLayer = invalid then return
    if m.top.playerState = "error" and text = "Cargando canal..."
        text = "La señal no respondió. Reintentando..."
    end if
    m.statusLayer.visible = (playerVisible and not playing and text <> "")
    if m.statusLabel <> invalid then m.statusLabel.text = text
    fullscreen = (m.top.isFullscreen = true)
    if m.statusScrim <> invalid
        if fullscreen
            m.statusScrim.translation = [0, 0]
            m.statusScrim.width = 1920
            m.statusScrim.height = 1080
        else
            m.statusScrim.translation = [80, 265]
            m.statusScrim.width = 1056
            m.statusScrim.height = 440
        end if
    end if
    if m.statusLabel <> invalid
        if fullscreen
            m.statusLabel.translation = [160, 440]
            m.statusLabel.width = 1600
        else
            m.statusLabel.translation = [128, 336]
            m.statusLabel.width = 960
        end if
    end if
end sub

sub OnLoadingChanged(event as Object)
    UpdateLoadingOverlay()
end sub

' Aviso de pantalla completa al entrar a pantalla dividida, con el mismo diseño del aviso del mosaico.
sub UpdateLoadingOverlay()
    show = (m.top.loadingVisible = true)
    if m.loadingOverlay <> invalid then m.loadingOverlay.visible = show
    if m.loadingTitleLabel <> invalid then m.loadingTitleLabel.text = SafeLiveTvString(m.top.loadingTitle)
    if m.loadingSubtitleLabel <> invalid then m.loadingSubtitleLabel.text = SafeLiveTvString(m.top.loadingSubtitle)
    if m.loadingSpinner <> invalid
        if show
            m.loadingSpinner.control = "start"
        else
            m.loadingSpinner.control = "stop"
        end if
    end if
end sub

sub OnPlayerVisibleChanged(event as Object)
    UpdateNoSignal()
end sub

sub OnPlayerAlternativeChanged(event as Object)
    UpdateFocusVisuals()
end sub

sub UpdateFocusVisuals()
    target = SafeLiveTvString(m.top.focusTarget)
    fullscreen = (m.top.isFullscreen = true)
    if m.focusRing <> invalid then m.focusRing.visible = ((target = "video") and (not fullscreen))
    alternativeCount = 0
    alternativeIndex = -1
    if m.player <> invalid
        alternativeCount = m.player.localLiveAlternativeCount
        alternativeIndex = m.player.localLiveAlternativeIndex
    end if
    hasAlternatives = (alternativeCount <> invalid and alternativeCount > 1 and alternativeIndex <> invalid and alternativeIndex >= 0)
    ' La posición de la señal («Opción 2/3») va en la barra del canal, no en la leyenda.
    if m.altLabel <> invalid
        m.altLabel.text = ""
        if target = "video" and hasAlternatives
            m.altLabel.text = "Opción " + (alternativeIndex + 1).ToStr() + "/" + alternativeCount.ToStr()
        end if
    end if
    actions = []
    if not fullscreen
        if target = "video"
            if hasAlternatives then actions.Push("Arriba/Abajo: cambiar señal")
            actions.Push("OK: pantalla completa")
            actions.Push("Derecha: canales")
        else
            actions.Push("OK: reproducir")
            actions.Push("Izquierda: video")
        end if
        if m.top.favoritesMode = true
            actions.Push("asterisco : Editar favoritos")
        else
            actions.Push("asterisco : Agregar/quitar favorito")
        end if
    end if
    SetLiveTvLegend(actions)
end sub

' Insignia EN VIVO: visible mientras hay un canal seleccionado.
sub UpdateLiveBadge()
    if m.liveBadge = invalid then return
    m.liveBadge.visible = (SafeLiveTvString(m.top.channelName) <> "")
end sub

' Leyenda de la franja inferior (mismo renderizado que la leyenda de pantalla completa).
' Solo se reconstruye cuando cambian las acciones.
sub SetLiveTvLegend(actions as Object)
    if m.legendRow = invalid then return
    key = ""
    for each action in actions
        key = key + action + "|"
    end for
    if key = m.legendKey then return
    m.legendKey = key
    RenderProfileHint(m.legendRow, actions, 1760, 80, 48, 30)
end sub

' Leyenda fija del editor de favoritos.
sub RenderEditorLegend()
    if m.editorLegendRow = invalid then return
    RenderProfileHint(m.editorLegendRow, ["Atrás : Cerrar"], 1760, 80, 48, 30)
end sub

function SafeLiveTvString(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function
