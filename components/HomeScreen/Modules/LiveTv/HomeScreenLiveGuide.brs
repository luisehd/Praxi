' Módulo HomeScreen: TV en vivo: guía, EPG, categorías y selección.
' Comparte el contexto m del componente HomeScreen; no es un componente SceneGraph autónomo.

function ResolveLiveGuideNodes() as Boolean
    if m.liveGuideRoot = invalid then m.liveGuideRoot = m.top.FindNode("liveGuideRoot")
    if m.liveEntryOverlay = invalid then m.liveEntryOverlay = m.top.FindNode("liveEntryOverlay")
    if m.liveEntrySpinner = invalid then m.liveEntrySpinner = m.top.FindNode("liveEntrySpinner")
    if m.liveEntryTitle = invalid then m.liveEntryTitle = m.top.FindNode("liveEntryTitle")
    if m.liveEntrySubtitle = invalid then m.liveEntrySubtitle = m.top.FindNode("liveEntrySubtitle")
    if m.liveGuideGrid = invalid then m.liveGuideGrid = m.top.FindNode("liveGuideGrid")
    if m.liveGuideTitle = invalid then m.liveGuideTitle = m.top.FindNode("liveGuideTitle")
    if m.liveGuideSubtitle = invalid then m.liveGuideSubtitle = m.top.FindNode("liveGuideSubtitle")
    if m.liveGuideStatus = invalid then m.liveGuideStatus = m.top.FindNode("liveGuideStatus")
    if m.liveGuideScrollIndicator = invalid then m.liveGuideScrollIndicator = m.top.FindNode("liveGuideScrollIndicator")
    if m.liveGuideBackHint = invalid then m.liveGuideBackHint = m.top.FindNode("liveGuideBackHint")
    if m.liveTuneOverlay = invalid then m.liveTuneOverlay = m.top.FindNode("liveTuneOverlay")
    if m.liveTuneSpinner = invalid then m.liveTuneSpinner = m.top.FindNode("liveTuneSpinner")
    if m.liveTuneTitle = invalid then m.liveTuneTitle = m.top.FindNode("liveTuneTitle")
    if m.liveTuneSubtitle = invalid then m.liveTuneSubtitle = m.top.FindNode("liveTuneSubtitle")
    if m.liveLoadingCard = invalid then m.liveLoadingCard = m.top.FindNode("liveLoadingCard")
    if m.liveLoadingSpinner = invalid then m.liveLoadingSpinner = m.top.FindNode("liveLoadingSpinner")
    if m.liveLoadingLabel = invalid then m.liveLoadingLabel = m.top.FindNode("liveLoadingLabel")
    if m.liveGuideRoot = invalid or m.liveEntryOverlay = invalid or m.liveEntrySpinner = invalid or m.liveEntryTitle = invalid or m.liveEntrySubtitle = invalid or m.liveGuideGrid = invalid or m.liveGuideTitle = invalid or m.liveGuideSubtitle = invalid or m.liveGuideStatus = invalid or m.liveGuideScrollIndicator = invalid or m.liveGuideBackHint = invalid or m.liveTuneOverlay = invalid or m.liveTuneSpinner = invalid or m.liveTuneTitle = invalid or m.liveTuneSubtitle = invalid or m.liveLoadingCard = invalid or m.liveLoadingSpinner = invalid or m.liveLoadingLabel = invalid
        PraxiProviderLog("TV", "GUÍA: falta un nodo declarado en HomeScreen.xml; se usa el flujo anterior")
        return false
    end if
    return true
end function

function StartLiveGuide() as Boolean
    if not ResolveLiveGuideNodes() then return false
    guideContent = CreateObject("roSGNode", "ContentNode")
    if guideContent = invalid
        PraxiProviderLog("TV", "GUÍA: no se pudo crear el ContentNode persistente; se usa el flujo anterior")
        return false
    end if
    m.liveGuideContentNode = guideContent
    m.liveGuideActive = true
    m.liveGuideLoadFailed = false
    m.liveGuideGenreSelected = false
    m.liveGuideSelectedIndex = 0
    m.liveSearchProbeMode = false
    m.lastLiveSearch = ""
    m.liveGuideCategories = []
    m.liveLocalLoaded = false
    m.livePopularFirstPartialShown = false
    m.livePopularLastDeltaSequence = 0
    m.livePopularChannelPositions = {}
    m.livePopularCategoryPositions = {}
    m.livePopularEditorialPositions = {}
    m.liveGuideCategoryCounts = {}
    m.livePopularTotalChannels = 0
    m.livePopularPreviewUserSuppressed = false
    m.livePopularListRefreshPending = false
    m.livePopularListSelectionByCategory = {}
    m.liveGuideRestoreChannelKey = ""
    m.liveGuideRestoreSelectedIndex = 0
    m.liveGuideRestoreRowOffset = 0
    m.categories = []
    m.catIdx = 0
    m.liveGuideRoot.visible = true
    if m.menuHintLabel = invalid then m.menuHintLabel = m.top.FindNode("menuHintLabel")
    if m.menuHintLabel <> invalid then m.menuHintLabel.visible = false
    m.liveGuideGrid.visible = false
    m.liveGuideTitle.text = "TV en vivo"
    m.liveGuideSubtitle.text = "Elige una categoría para explorar los canales disponibles."
    m.liveGuideStatus.text = ""
    m.liveGuideStatus.visible = false
    m.liveGuideScrollIndicator.text = ""
    m.liveGuideScrollIndicator.visible = false
    m.liveGuideBackHint.text = ""
    m.liveGuideBackHint.visible = false
    m.liveTuneOverlay.visible = false
    m.liveTuneSpinner.control = "stop"
    m.liveLoadingCard.visible = false
    m.gridArea.visible = false
    m.catRow.visible = false
    m.region = "guide"
    m.pendingEnter = false
    m.menuVisible = false
    if m.menu <> invalid then m.menu.visible = false
    m.items = []
    m.gridState = "loading"
    m.liveListGroup = invalid
    m.liveLoadingTileNode = invalid
    m.content.visible = false
    RenderHeader()
    m.eyebrow.visible = false
    m.sectionTitle.visible = false
    m.sectionSub.visible = false
    ' Preparar la caché antes de construir el menú para que la vista previa pueda arrancar de inmediato.
    m.livePendingSource = "popular"
    m.livePendingKind = "popular"
    m.livePendingIdx = 0
    m.liveEntryTitle.text = "Buscando canales populares"
    m.liveEntrySubtitle.text = "Estamos cargando el contenido, por favor espera."
    PraxiTimeSyncIfStale()
    LiveGuideLoadPopularCache()
    m.liveEpgAwaitingChannels = true
    StartLiveEpgIfNeeded()
    EnsureLivePreviewOverlayTimer()
    ShowLiveEntryOverlay()
    ShowLivePopularTiles()
    StartLiveEntryOverlayTimeout()
    StartLiveCatalogCacheDecision()
    return true
end function

sub EnsureLiveEntryOverlayTimeoutTimer()
    if m.liveEntryOverlayTimeoutTimer <> invalid then return
    m.liveEntryOverlayTimeoutTimer = m.top.CreateChild("Timer")
    if m.liveEntryOverlayTimeoutTimer = invalid then return
    m.liveEntryOverlayTimeoutTimer.duration = 30.0
    m.liveEntryOverlayTimeoutTimer.repeat = false
    m.liveEntryOverlayTimeoutTimer.ObserveField("fire", "OnLiveEntryOverlayTimeout")
end sub

sub StartLiveEntryOverlayTimeout()
    if m.liveGuideActive <> true then return
    if m.liveEntryOverlay = invalid or m.liveEntryOverlay.visible <> true then return
    EnsureLiveEntryOverlayTimeoutTimer()
    if m.liveEntryOverlayTimeoutTimer = invalid then return
    m.liveEntryOverlayTimeoutTimer.control = "stop"
    m.liveEntryOverlayTimeoutTimer.duration = 30.0
    m.liveEntryOverlayTimeoutTimer.repeat = false
    m.liveEntryOverlayTimeoutTimer.control = "start"
    PraxiProviderLog("TV", "TV ENTER: límite visual de carga iniciado · máximo=30 s")
end sub

sub CancelLiveEntryOverlayTimeout()
    if m.liveEntryOverlayTimeoutTimer <> invalid then m.liveEntryOverlayTimeoutTimer.control = "stop"
end sub

sub ReleaseLiveEntryOverlayTimeout()
    CancelLiveEntryOverlayTimeout()
    if m.liveEntryOverlayTimeoutTimer <> invalid
        m.top.RemoveChild(m.liveEntryOverlayTimeoutTimer)
        m.liveEntryOverlayTimeoutTimer = invalid
    end if
end sub

sub OnLiveEntryOverlayTimeout(event as Object)
    firedTimer = event.GetRoSGNode()
    if firedTimer = invalid or m.liveEntryOverlayTimeoutTimer = invalid then return
    if not firedTimer.isSameNode(m.liveEntryOverlayTimeoutTimer) then return
    CancelLiveEntryOverlayTimeout()
    if m.liveGuideActive <> true then return
    if m.liveEntryOverlay = invalid or m.liveEntryOverlay.visible <> true then return
    HideLiveEntryOverlay("límite visual de 30 s")
    if m.liveGuideRoot <> invalid then m.liveGuideRoot.visible = true
    if m.liveGuideGrid <> invalid
        m.liveGuideGrid.visible = true
        m.liveGuideGrid.SetFocus(true)
    end if
    PraxiProviderLog("TV", "TV CARGA: 30 s alcanzados · overlay retirado · descargas y procesamiento continúan en segundo plano")
end sub

sub EnsureLivePreviewOverlayTimer()
    if m.livePreviewOverlayTimer <> invalid then return
    m.livePreviewOverlayTimer = m.top.CreateChild("Timer")
    if m.livePreviewOverlayTimer = invalid then return
    m.livePreviewOverlayTimer.duration = 3.0
    m.livePreviewOverlayTimer.repeat = false
    m.livePreviewOverlayTimer.ObserveField("fire", "OnLivePreviewOverlayTimer")
end sub

sub LivePreviewOverlayCancelTimer()
    if m.livePreviewOverlayTimer <> invalid then m.livePreviewOverlayTimer.control = "stop"
    m.livePreviewOverlayTimerArmed = false
    m.livePreviewOverlayClock = invalid
    m.livePreviewOverlayObservedState = ""
end sub

sub ReleaseLivePreviewOverlayTimer()
    LivePreviewOverlayCancelTimer()
    if m.livePreviewOverlayTimer <> invalid
        m.top.RemoveChild(m.livePreviewOverlayTimer)
        m.livePreviewOverlayTimer = invalid
    end if
end sub

sub StartLivePreviewOverlayDismissTimer()
    if m.liveEntryOverlay = invalid or m.liveEntryOverlay.visible <> true then return
    if m.player = invalid then return
    if SafeStr(m.player.displayMode) <> "preview" then return
    if m.livePreviewOverlayTimerArmed = true then return
    EnsureLivePreviewOverlayTimer()
    if m.livePreviewOverlayTimer = invalid then return
    m.livePreviewOverlayClock = invalid
    m.livePreviewOverlayObservedState = ""
    m.livePreviewOverlayTimer.duration = 0.25
    m.livePreviewOverlayTimer.repeat = false
    m.livePreviewOverlayTimerArmed = true
    m.livePreviewOverlayTimer.control = "start"
    PraxiProviderLog("TV", "VISTA PREVIA: vigilancia de estado iniciada · sondeo=250 ms")
end sub

sub OnLivePreviewOverlayTimer(event as Object)
    if m.livePreviewOverlayTimerArmed <> true then return
    firedTimer = event.GetRoSGNode()
    if firedTimer = invalid or m.livePreviewOverlayTimer = invalid then return
    if not firedTimer.isSameNode(m.livePreviewOverlayTimer) then return
    if m.liveEntryOverlay = invalid or m.liveEntryOverlay.visible <> true
        LivePreviewOverlayCancelTimer()
        return
    end if
    if m.player = invalid or SafeStr(m.player.displayMode) <> "preview"
        LivePreviewOverlayCancelTimer()
        PraxiProviderLog("TV", "VISTA PREVIA: vigilancia cancelada · el reproductor dejó el modo preview")
        return
    end if
    state = SafeStr(m.player.state)
    if state <> SafeStr(m.livePreviewOverlayObservedState)
        m.livePreviewOverlayObservedState = state
        PraxiProviderLog("TV", "VISTA PREVIA: sondeo · estado=" + state)
    end if
    if state <> "playing"
        if m.livePreviewOverlayClock <> invalid
            m.livePreviewOverlayClock = invalid
            PraxiProviderLog("TV", "VISTA PREVIA: playing interrumpido · se reiniciará el conteo")
        end if
        m.livePreviewOverlayTimer.duration = 0.25
        m.livePreviewOverlayTimer.control = "start"
        return
    end if
    if m.livePreviewOverlayClock = invalid
        m.livePreviewOverlayClock = CreateObject("roTimespan")
        if m.livePreviewOverlayClock = invalid
            m.livePreviewOverlayTimer.duration = 0.25
            m.livePreviewOverlayTimer.control = "start"
            PraxiProviderLog("TV", "VISTA PREVIA: no se pudo crear el reloj; se reintentará")
            return
        end if
        m.livePreviewOverlayClock.Mark()
        m.livePreviewOverlayTimer.duration = 3.0
        m.livePreviewOverlayTimer.control = "start"
        PraxiProviderLog("TV", "VISTA PREVIA: playing confirmado por sondeo · comienza espera de 3 s")
        return
    end if
    elapsedMs = m.livePreviewOverlayClock.TotalMilliseconds()
    if elapsedMs < 3000
        remaining = (3000 - elapsedMs) / 1000.0
        if remaining < 0.05 then remaining = 0.05
        m.livePreviewOverlayTimer.duration = remaining
        m.livePreviewOverlayTimer.control = "start"
        return
    end if
    m.livePreviewOverlayTimerArmed = false
    m.livePreviewOverlayClock = invalid
    PraxiProviderLog("TV", "VISTA PREVIA: 3 s continuos en playing · se retira la pantalla de carga")
    HideLiveEntryOverlay("vista previa reproduciendo durante 3 s")
    if m.liveGuideGrid <> invalid then m.liveGuideGrid.SetFocus(true)
end sub

function LiveGuideCategoryIcon(bucket as String) as String
    if bucket = "favoritos" then return "pkg:/images/ui/star_gold.png"
    if bucket = "cine" then return "pkg:/images/nav/movies.png"
    if bucket = "sports" then return "pkg:/images/nav/live.png"
    if bucket = "kids" then return "pkg:/images/nav/kids.png"
    if bucket = "doc" then return "pkg:/images/nav/history.png"
    return "pkg:/images/nav/home.png"
end function

function LiveGuideCategoryColor(bucket as String, index as Integer) as String
    if bucket = "cine" then return "0x124A55FF"
    if bucket = "sports" then return "0x17484FFF"
    if bucket = "kids" then return "0x2B5B4DFF"
    if bucket = "doc" then return "0x1B4651FF"
    if bucket = "novedades" then return "0x3A4F45FF"
    if bucket = "otros" then return "0x0F3B45FF"
    palette = ["0x0F3B45FF", "0x14505CFF", "0x1E5A5CFF", "0x2A5E55FF", "0x1A4550FF", "0x335A4AFF"]
    return palette[index mod palette.Count()]
end function

sub ShowLiveEntryOverlay()
    if m.liveEntryOverlay = invalid or m.liveEntrySpinner = invalid then return
    LivePreviewOverlayCancelTimer()
    ' El reproductor se agrega dinámicamente a HomeScreen; reinsertar el overlay al final garantiza que quede por encima.
    m.top.RemoveChild(m.liveEntryOverlay)
    m.top.AppendChild(m.liveEntryOverlay)
    m.liveGuideLoadFailed = false
    m.liveGuideGrid.visible = false
    m.liveGuideStatus.visible = false
    m.liveEntryOverlay.visible = true
    m.liveEntrySpinner.control = "start"
    m.liveEntryOverlay.SetFocus(true)
    PraxiProviderLog("TV", "TV ENTER: overlay mostrado al frente")
end sub

sub HideLiveEntryOverlay(reason as String)
    CancelLiveEntryOverlayTimeout()
    LivePreviewOverlayCancelTimer()
    if m.liveEntrySpinner <> invalid then m.liveEntrySpinner.control = "stop"
    if m.liveEntryOverlay <> invalid and m.liveEntryOverlay.visible
        m.liveEntryOverlay.visible = false
        PraxiProviderLog("TV", "TV OVERLAY: ocultado, motivo=" + reason)
    end if
end sub

' Quita el aviso de una lista fija y vuelve a mostrar la lista que quedó debajo (solo si el aviso estaba visible).
sub HideLiveFixedNotice(reason as String)
    if m.liveEntryOverlay = invalid or m.liveEntryOverlay.visible <> true then return
    HideLiveEntryOverlay(reason)
    if m.liveTvScreen <> invalid then m.liveTvScreen.visible = true
end sub

sub RetryLiveGuideLoad()
    if m.liveGuideActive <> true or m.liveGuideLoadFailed <> true then return
    if m.liveLocalTask <> invalid then return
    if SafeStr(m.livePendingSource) = "all"
        if LiveGuideOpenSnapshotSelection(m.livePendingKind, m.livePendingIdx) then return
        ShowLiveSourceFailed("snapshot_no_disponible")
        return
    end if
    m.liveGuideLoadFailed = false
    if SafeStr(m.livePendingSource) = "" then return
    LiveGuideApplyTexts()
    m.liveLocalError = ""
    if m.livePendingKind = "popular"
        m.liveEntryTitle.text = "Buscando canales populares"
        m.liveEntrySubtitle.text = "Estamos cargando el contenido, por favor espera."
    else
        m.liveEntryTitle.text = "Cargando canales..."
        m.liveEntrySubtitle.text = "Estamos cargando el contenido, por favor espera."
    end if
    ShowLiveEntryOverlay()
    StartLiveLocalTask(m.livePendingSource)
end sub


sub ApplyLiveGuideRoundedEffect(target as Object, borderWidth as Integer, borderColor as String)
    if target = invalid then return
    if m.liveGuideEffectsChecked <> true
        m.liveGuideEffectsChecked = true
        m.liveGuideEffectsSupported = false
        m.liveGuideEffects = {}
        deviceInfo = CreateObject("roDeviceInfo")
        if deviceInfo <> invalid
            versionText = SafeStr(deviceInfo.GetVersion())
            osMajor = Val(Mid(versionText, 3, 2))
            if osMajor >= 16
                probe = CreateObject("roSGNode", "Effect")
                if probe <> invalid and probe.supported = true then m.liveGuideEffectsSupported = true
            end if
        end if
    end if
    if m.liveGuideEffectsSupported <> true then return
    key = borderWidth.ToStr() + "|" + borderColor
    effect = m.liveGuideEffects[key]
    if effect = invalid
        effect = CreateObject("roSGNode", "Effect")
        if effect = invalid then return
        effect.borderRadius = [16]
        effect.borderWidth = borderWidth
        effect.borderColor = borderColor
        m.liveGuideEffects[key] = effect
    end if
    target.effect = effect
end sub

sub RenderLiveGuideCategories()
    if m.liveGuideGrid = invalid or m.liveGuideCategories = invalid then return
    m.liveGuideGrid.RemoveChildren(m.liveGuideGrid.GetChildren(-1, 0))
    categoryCount = 0
    for each entry in m.liveGuideCategories
        if entry.isPopularCategory = true then categoryCount = categoryCount + 1
    end for
    if categoryCount = 0
        ' Todos los canales, Por país y las listas de países usan la cuadrícula genérica.
        HideLiveRing()
        HideLiveGuideLegend()
        RenderLiveGuideGenericTiles()
        return
    end if
    m.liveGuideGrid.translation = [0, 0]
    if m.liveGuideScrollIndicator <> invalid then m.liveGuideScrollIndicator.visible = false
    focusedCategory = m.liveGuideLastCategoryIndex
    if focusedCategory < 0 or focusedCategory >= categoryCount then focusedCategory = 0
    inCarousel = (m.liveGuideSelectedIndex < categoryCount)
    hasButtons = (m.liveGuideCategories.Count() > categoryCount)
    ' Óvalo: cada categoría ocupa la posición (categoría - enfocada) mod N; la posición 0 es la enfocada.
    BuildLiveRing(focusedCategory, inCarousel, categoryCount)
    if hasButtons
        ' Botones en la franja superior derecha, alineados al margen de 80 px.
        for buttonIndex = 0 to 2
            tileIndex = categoryCount + buttonIndex
            if tileIndex >= m.liveGuideCategories.Count() then exit for
            RenderLiveGuideTopButton(m.liveGuideCategories[tileIndex], 1020 + buttonIndex * 280, (m.liveGuideSelectedIndex = tileIndex))
        end for
    end if
    RenderLiveGuideLegend(inCarousel, hasButtons)
end sub

' Menú de TV en vivo: composición dentro del área segura; conserva el orden editorial.
' Panel [80,216] 966x703; seis tarjetas 119x703 desde x=1066, con paso horizontal de 131 px.
sub LiveGuideLoadPopularCache()
    m.liveGuidePreviewFailedId = ""
    popularCache = LiveSourceCacheGet("popular")
    if popularCache = invalid
        m.liveLocalLoaded = false
        m.allPortalLiveChannels = []
        m.liveChannelsByCategory = {}
        m.liveChannelsById = {}
        return
    end if
    m.allPortalLiveChannels = popularCache.channels
    m.liveChannelsByCategory = popularCache.byCategory
    m.liveChannelsById = popularCache.byId
    m.liveLocalLoaded = true
end sub

sub RenderLiveGuideTopButton(entry as Object, x as Integer, focused as Boolean)
    if entry = invalid then return
    button = m.liveGuideGrid.CreateChild("Group")
    button.translation = [x, 94]
    bg = button.CreateChild("Rectangle")
    bg.width = 260
    bg.height = 56
    bg.color = Tern(focused, "0x1D4E52EB", "0x173F42E6")
    if focused then RenderLiveGuideFrame(button, 0, 0, 260, 56, 6)
    label = button.CreateChild("Label")
    label.text = SafeStr(entry.name)
    label.font = ThemeFont(26, true)
    label.color = "0xF8F5EEFF"
    label.translation = [12, 0]
    label.width = 236
    label.height = 56
    label.horizAlign = "center"
    label.vertAlign = "center"
end sub

' Borde de foco de 6 px con tokens de la paleta (THEME_ACCENT_LT), sin halo.
sub RenderLiveGuideFrame(parent as Object, x as Integer, y as Integer, w as Integer, h as Integer, t as Integer)
    edgeTop = parent.CreateChild("Rectangle")
    edgeTop.translation = [x, y]
    edgeTop.width = w
    edgeTop.height = t
    edgeTop.color = "0x7FD1C7FF"
    edgeBottom = parent.CreateChild("Rectangle")
    edgeBottom.translation = [x, y + h - t]
    edgeBottom.width = w
    edgeBottom.height = t
    edgeBottom.color = "0x7FD1C7FF"
    edgeLeft = parent.CreateChild("Rectangle")
    edgeLeft.translation = [x, y]
    edgeLeft.width = t
    edgeLeft.height = h
    edgeLeft.color = "0x7FD1C7FF"
    edgeRight = parent.CreateChild("Rectangle")
    edgeRight.translation = [x + w - t, y]
    edgeRight.width = t
    edgeRight.height = h
    edgeRight.color = "0x7FD1C7FF"
end sub

sub RenderLiveGuideLegend(inCarousel as Boolean, hasButtons as Boolean)
    strip = m.top.FindNode("liveGuideLegendStrip")
    row = m.top.FindNode("liveGuideLegendRow")
    if strip = invalid or row = invalid then return
    strip.visible = true
    actions = []
    if inCarousel
        actions.Push("Izquierda/Derecha : Cambiar categoría")
        actions.Push("OK : Abrir")
        if hasButtons then actions.Push("Arriba : Botones")
    else
        actions.Push("Izquierda/Derecha : Mover")
        actions.Push("OK : Abrir")
        actions.Push("Abajo : Categorías")
    end if
    RenderProfileHint(row, actions, 1760, 80, 48, 30)
end sub

sub HideLiveGuideLegend()
    strip = m.top.FindNode("liveGuideLegendStrip")
    if strip <> invalid then strip.visible = false
end sub

' Cuadrícula de 3 columnas (520x200 px) para Todos los canales y las listas de países.
sub RenderLiveGuideGenericTiles()
    n = m.liveGuideCategories.Count()
    if n = 0 then return
    cols = LiveGuideCols()
    if n < cols then cols = n
    tileW = 520
    tileH = 200
    gapX = 40
    gapY = 20
    visibleRows = 3
    scrollRows = 0
    selectedRow = Int(m.liveGuideSelectedIndex / cols)
    if selectedRow >= visibleRows then scrollRows = selectedRow - visibleRows + 1
    firstIndex = scrollRows * cols
    lastIndex = (scrollRows + visibleRows) * cols - 1
    if lastIndex >= n then lastIndex = n - 1
    m.liveGuideGrid.translation = [80, 250]
    if m.liveGuideScrollIndicator <> invalid
        indicatorText = ""
        if firstIndex > 0 then indicatorText = "↑  "
        if lastIndex < n - 1 then indicatorText = indicatorText + "↓  "
        if indicatorText <> "" then indicatorText = indicatorText + "Más opciones"
        m.liveGuideScrollIndicator.text = indicatorText
        m.liveGuideScrollIndicator.visible = (indicatorText <> "")
    end if
    totalW = cols * tileW + (cols - 1) * gapX
    startX = Int((1760 - totalW) / 2)
    for i = firstIndex to lastIndex
        category = m.liveGuideCategories[i]
        col = i mod cols
        row = Int(i / cols) - scrollRows
        focused = (i = m.liveGuideSelectedIndex)
        tile = m.liveGuideGrid.CreateChild("Group")
        tile.translation = [startX + col * (tileW + gapX), row * (tileH + gapY)]
        bg = tile.CreateChild("Rectangle")
        bg.width = tileW
        bg.height = tileH
        bg.color = Tern(focused, "0x1D4E52EB", "0x173F42E6")
        if focused then RenderLiveGuideFrame(tile, 0, 0, tileW, tileH, 6)
        title = tile.CreateChild("Label")
        title.text = SafeStr(category.name)
        title.font = ThemeFont(28, true)
        title.color = "0xF8F5EEFF"
        title.translation = [18, 8]
        title.width = tileW - 36
        title.height = tileH - 16
        title.horizAlign = "center"
        title.vertAlign = "center"
        title.wrap = true
        title.maxLines = 3
    end for
end sub

sub MoveLiveGuide(direction as String)
    if m.liveGuideCategories = invalid then return
    n = m.liveGuideCategories.Count()
    if n = 0 then return
    LiveGuideClearFailure()
    animateRing = false
    categoryCount = 0
    for each entry in m.liveGuideCategories
        if entry.isPopularCategory = true then categoryCount = categoryCount + 1
    end for
    idx = m.liveGuideSelectedIndex
    if idx < 0 or idx >= n then idx = 0
    if m.liveGuideMode = "popular"
        if idx < categoryCount
            if direction = "left"
                idx = idx - 1
                if idx < 0 then idx = categoryCount - 1
            else if direction = "right"
                idx = idx + 1
                if idx >= categoryCount then idx = 0
            else if direction = "up" and n > categoryCount
                idx = categoryCount
                StopLivePreview()
            end if
            m.liveGuideSelectedIndex = idx
            if idx < categoryCount then m.liveGuideLastCategoryIndex = idx
            if direction = "left" or direction = "right" then animateRing = true
        else
            if direction = "left"
                idx = idx - 1
                if idx < categoryCount then idx = n - 1
            else if direction = "right"
                idx = idx + 1
                if idx >= n then idx = categoryCount
            else if direction = "down"
                idx = m.liveGuideLastCategoryIndex
            end if
            m.liveGuideSelectedIndex = idx
        end if
    else
        cols = LiveGuideCols()
        if n < cols then cols = n
        if direction = "left"
            if idx mod cols > 0 then m.liveGuideSelectedIndex = idx - 1
        else if direction = "right"
            if idx mod cols < cols - 1 and idx + 1 < n then m.liveGuideSelectedIndex = idx + 1
        else if direction = "up"
            if idx - cols >= 0 then m.liveGuideSelectedIndex = idx - cols
        else if direction = "down"
            if idx + cols < n then m.liveGuideSelectedIndex = idx + cols
        end if
    end if
    if m.liveGuideMode = "popular"
        if m.liveGuideSelectedIndex < categoryCount
            m.livePopularPreviewUserSuppressed = false
        else
            m.livePopularPreviewUserSuppressed = true
        end if
    end if
    ringReady = false
    if m.liveRingCards <> invalid
        if m.liveRingCards.Count() = categoryCount then ringReady = true
    end if
    if animateRing and ringReady and m.liveGuideMode = "popular" and m.liveGuideSelectedIndex < categoryCount
        StopLivePreview()
        AnimateLiveRing(m.liveGuideLastCategoryIndex)
        StartLivePreviewForFocusedCategory()
    else
        RenderLiveGuideCategories()
        if m.liveGuideMode = "popular" and m.liveGuideSelectedIndex < categoryCount
            StopLivePreview()
            StartLivePreviewForFocusedCategory()
        end if
    end if
end sub

' Obtiene las listas propias de TV preparadas desde el snapshot publicado, sin TTL de caché "popular".
function LiveGuidePublishedSnapshotCache() as Object
    snapshot = invalid
    if m.global.GetField("publishedCatalogSnapshot") <> invalid then snapshot = m.global.publishedCatalogSnapshot
    if snapshot = invalid or snapshot.channels = invalid or snapshot.categories = invalid or snapshot.channelIndexes = invalid then return invalid
    if m.liveCatalogCacheApplied <> true
        StartLiveCatalogCacheDecision()
    end if
    if m.liveSourceCache <> invalid and m.liveSourceCache.DoesExist("popular")
        cache = m.liveSourceCache["popular"]
        if cache <> invalid and cache.channels <> invalid and cache.byCategory <> invalid and cache.byId <> invalid
            return cache
        end if
    end if
    return invalid
end function

' Favoritos y Todos los canales consumen el snapshot; nunca generan el catálogo combinado "all".
function LiveGuideOpenSnapshotSelection(kind as String, idx as Integer) as Boolean
    cache = LiveGuidePublishedSnapshotCache()
    if kind = "favorites"
        if cache = invalid then cache = { channels: [] }
        OpenLiveFavoritesList(idx, cache)
        return true
    end if
    if kind = "allChannels"
        if cache = invalid then return false
        m.liveGuideCategoryData = cache.categories
        ShowLiveAllCategoryTiles()
        return true
    end if
    return false
end function

' Elegir una tarjeta del mosaico («Por país» o una categoría) o un país de su lista.
sub SelectLiveGuideGenre(idx as Integer)
    if m.liveGuideCategories = invalid then return
    if idx < 0 or idx >= m.liveGuideCategories.Count() then return
    if m.liveGuideMode = "allCountries"
        SelectLiveAllChannelCountry(m.liveGuideCategories[idx], idx)
        return
    end if
    tile = m.liveGuideCategories[idx]
    if m.liveGuideMode = "popular" and tile.isLiveFavoritesEntry = true
        LiveGuideOpenSnapshotSelection("favorites", idx)
        return
    end if
    if m.liveGuideMode = "popular"
        if tile.isPopularCategory = true and m.livePreviewActive = true and m.livePreviewItem <> invalid and LCase(SafeStr(tile.popularCategory)) = LCase(SafeStr(m.liveActivePopularCategory))
            m.livePreviewHandoff = true
        end if
        if tile.isLiveSearchEntry = true
            ShowLiveChannelSearchDialog()
        else if tile.isAllChannelsEntry = true
            if not LiveGuideOpenSnapshotSelection("allChannels", idx)
                ShowLiveSourceFailed("snapshot_no_disponible")
            end if
        else if tile.isPopularCategory = true
            SelectLivePopularCategory(tile, idx)
        end if
        return
    end if
    if m.liveGuideMode = "allCategories" and tile.isAllCountryEntry = true
        ShowLiveAllCountryTiles(tile)
        return
    end if
    if m.liveGuideMode = "allCategories" and tile.isAllChannelCategory = true
        SelectLiveAllChannelCategory(tile, idx)
        return
    end if
end sub

sub SelectLivePopularCategory(tile as Object, idx as Integer)
    if tile = invalid then return
    categoryId = LCase(SafeStr(tile.popularCategory))
    if categoryId = "" then return
    m.livePendingPopularCategory = categoryId
    m.liveActivePopularCategory = categoryId
    m.liveSearchProbeMode = false
    RequestLiveSelection("popular", "popularCategory", idx)
end sub

function LiveGuideCols() as Integer
    return 3
end function

' Textos del menú principal y de los submenús de Todos los canales.
sub LiveGuideApplyTexts()
    m.liveGuideTitle.text = "TV en vivo"
    if m.liveGuideMode = "allCountries"
        m.liveGuideSubtitle.text = "Elige un país para ver sus canales."
    else if m.liveGuideMode = "popular"
        m.liveGuideSubtitle.text = "Elige una opción para explorar TV en vivo."
    else if m.liveGuideMode = "allCategories"
        m.liveGuideSubtitle.text = "Elige una categoría original de las listas M3U."
    else
        m.liveGuideSubtitle.text = "Menú principal de TV."
    end if
end sub

sub LiveGuideClearFailure()
    if m.liveGuideLoadFailed <> true then return
    m.liveGuideLoadFailed = false
    LiveGuideApplyTexts()
end sub

sub ShowLivePopularTiles()
    m.livePopularPreviewUserSuppressed = false
    m.liveActivePopularCategory = ""
    m.liveSearchProbeMode = false
    m.liveGuideMode = "popular"
    tiles = []
    categoryCatalog = [
        { id: "peliculas", name: "Películas", iconBucket: "cine" }
        { id: "series", name: "Series", iconBucket: "cine" }
        { id: "anime_animacion", name: "Anime/Animación", iconBucket: "cine" }
        { id: "deportes", name: "Deportes", iconBucket: "sports" }
        { id: "infantil", name: "Infantil", iconBucket: "kids" }
        { id: "documentales", name: "Documentales", iconBucket: "doc" }
        { id: "comedia", name: "Comedia y variedades", iconBucket: "otros" }
        { id: "noticias", name: "Noticias", iconBucket: "novedades" }
        { id: "musica", name: "Música", iconBucket: "otros" }
    ]
    for each category in categoryCatalog
        if not PraxiIsKids() or SafeStr(category.id) = "infantil"
            index = tiles.Count()
            iconBucket = SafeStr(category.iconBucket)
            tiles.Push({
                id: -5000 - index,
                columnId: -5000 - index,
                name: SafeStr(category.name),
                isPopularCategory: true,
                popularCategory: SafeStr(category.id),
                guideColor: LiveGuideCategoryColor(iconBucket, index),
                guideIcon: LiveGuideCategoryIcon(iconBucket)
            })
        end if
    end for
    if not PraxiIsKids()
        favoritesIndex = tiles.Count()
        tiles.Push({
            id: -5300,
            columnId: -5300,
            name: "Favoritos",
            isLiveFavoritesEntry: true,
            guideColor: LiveGuideCategoryColor("favoritos", favoritesIndex),
            guideIcon: LiveGuideCategoryIcon("favoritos")
        })
        searchIndex = tiles.Count()
        tiles.Push({
            id: -5100,
            columnId: -5100,
            name: "Búsqueda",
            isLiveSearchEntry: true,
            guideColor: LiveGuideCategoryColor("popular", searchIndex),
            guideIcon: LiveGuideCategoryIcon("popular")
        })
        allIndex = tiles.Count()
        tiles.Push({
            id: -5200,
            columnId: -5200,
            name: "Todos los canales",
            isAllChannelsEntry: true,
            guideColor: LiveGuideCategoryColor("paises", allIndex),
            guideIcon: LiveGuideCategoryIcon("paises")
        })
    end if
    m.liveGuideCategories = tiles
    m.liveGuideSelectedIndex = 0
    m.liveGuideLastCategoryIndex = 0
    m.categories = []
    m.catIdx = 0
    LiveGuideApplyTexts()
    m.liveGuideStatus.visible = false
    m.liveGuideGrid.visible = true
    RenderLiveGuideCategories()
    m.liveGuideGrid.SetFocus(true)
    StartLivePreviewForFocusedCategory()
end sub

sub ShowLiveAllCategoryTiles()
    m.liveActivePopularCategory = ""
    m.liveSearchProbeMode = false
    m.liveGuideMode = "allCategories"
    tiles = []
    sourceCategories = m.liveGuideCategoryData
    if sourceCategories = invalid then sourceCategories = []
    countryGroups = {}
    countryOrder = []
    for each country in LiveCountryCatalog()
        countryOrder.Push(country.code)
    end for
    normalTiles = []
    for each category in sourceCategories
        groupKey = LCase(SafeStr(category.id).Trim())
        countryCode = LCase(SafeStr(category.countryCode).Trim())
        if groupKey <> "" and countryCode = ""
            index = normalTiles.Count()
            normalTiles.Push({
                id: -6000 - index,
                columnId: -6000 - index,
                name: SafeStr(category.label),
                isAllChannelCategory: true,
                allChannelCategoryKey: groupKey,
                guideColor: LiveGuideCategoryColor("otros", index),
                guideIcon: ""
            })
        end if
    end for
    tiles.Push({
        id: -5900,
        columnId: -5900,
        name: "Países",
        isAllCountryEntry: true,
        allCountryOrder: countryOrder,
        allCountryGroups: countryGroups,
        guideColor: LiveGuideCategoryColor("paises", 0),
        guideIcon: ""
    })
    for each normalTile in normalTiles
        tiles.Push(normalTile)
    end for
    m.liveGuideCategories = tiles
    m.liveGuideSelectedIndex = 0
    m.categories = []
    m.catIdx = 0
    LiveGuideApplyTexts()
    m.liveGuideStatus.visible = false
    m.liveGuideGrid.visible = true
    RenderLiveGuideCategories()
    m.liveGuideGrid.SetFocus(true)
end sub

sub ShowLiveAllCountryTiles(parentTile as Object)
    if parentTile = invalid then return
    m.liveActivePopularCategory = ""
    m.liveSearchProbeMode = false
    m.liveGuideMode = "allCountries"
    tiles = []
    countryOrder = parentTile.allCountryOrder
    countryGroups = parentTile.allCountryGroups
    if countryOrder <> invalid
        for each countryCode in countryOrder
            index = tiles.Count()
            countryName = LiveCountryName(SafeStr(countryCode))
            if countryName <> ""
                groupKeys = countryGroups[SafeStr(countryCode)]
                tiles.Push({
                    id: -5800 - index,
                    columnId: -5800 - index,
                    name: countryName,
                    countryCode: SafeStr(countryCode),
                    allChannelCountryGroupKeys: groupKeys,
                    isAllCountryTile: true,
                    guideColor: LiveGuideCategoryColor("paises", index),
                    guideIcon: ""
                })
            end if
        end for
    end if
    m.liveGuideCategories = tiles
    m.liveGuideSelectedIndex = 0
    LiveGuideApplyTexts()
    m.liveGuideStatus.visible = false
    m.liveGuideGrid.visible = true
    RenderLiveGuideCategories()
    m.liveGuideGrid.SetFocus(true)
end sub

sub SelectLiveAllChannelCountry(tile as Object, idx as Integer)
    if tile = invalid then return
    countryCode = LCase(SafeStr(tile.countryCode).Trim())
    if not LiveCountryIsKnown(countryCode) then return
    RequestLiveSelection(countryCode, "country", idx)
end sub

sub SelectLiveAllChannelCategory(tile as Object, idx as Integer)
    if tile = invalid then return
    groupKey = LCase(SafeStr(tile.allChannelCategoryKey).Trim())
    if groupKey = "" then return
    cache = LiveSourceCacheGet("all")
    if cache = invalid then return
    m.liveSearchProbeMode = false
    m.liveActivePopularCategory = ""
    m.allPortalLiveChannels = cache.channels
    m.liveChannelsByCategory = cache.byCategory
    m.liveChannelsById = cache.byId
    m.categories = [{
        id: groupKey,
        label: SafeStr(tile.name),
        isLocalAllChannels: true,
        groupKey: groupKey
    }]
    m.catIdx = 0
    m.liveEntryTitle.text = "Cargando canales..."
    m.liveEntrySubtitle.text = "Estamos cargando el contenido, por favor espera."
    ShowLiveEntryOverlay()
    OpenLiveChannelList(SafeStr(tile.name), idx, false)
end sub

' Abre una tarjeta: si su fuente ya está en memoria se abre al instante; si no, se descarga primero.
sub RequestLiveSelection(sourceKey as String, kind as String, idx as Integer)
    if sourceKey = "" then return
    if sourceKey = "all"
        m.livePendingSource = sourceKey
        m.livePendingKind = kind
        m.livePendingIdx = idx
        if LiveGuideOpenSnapshotSelection(kind, idx) then return
        ShowLiveSourceFailed("snapshot_no_disponible")
        return
    end if
    m.livePendingSource = sourceKey
    m.livePendingKind = kind
    m.livePendingIdx = idx
    m.liveGuideLoadFailed = false
    if kind = "popular"
        m.liveGuideSubtitle.text = "Cargando canales populares…"
        m.liveEntryTitle.text = "Buscando canales populares"
        m.liveEntrySubtitle.text = "Estamos cargando el contenido, por favor espera."
    else if kind = "allChannels"
        m.liveEntryTitle.text = "Cargando todos los canales"
        m.liveEntrySubtitle.text = "Estamos cargando el contenido, por favor espera."
    else if kind = "favorites"
        m.liveEntryTitle.text = "Cargando Favoritos de TV"
        m.liveEntrySubtitle.text = "Estamos cargando el contenido, por favor espera."
    else if kind = "liveSearch"
        m.liveEntryTitle.text = "Preparando la búsqueda"
        m.liveEntrySubtitle.text = "Estamos cargando el contenido, por favor espera."
    else
        m.liveEntryTitle.text = "Cargando canales..."
        m.liveEntrySubtitle.text = "Estamos cargando el contenido, por favor espera."
    end if
    ' El menú de categorías populares permanece visible durante su actualización en segundo plano.
    ' Las listas seleccionadas conservan su aviso de carga habitual.
    if kind <> "popular"
        CancelLiveEntryOverlayTimeout()
        ShowLiveEntryOverlay()
    end if
    if sourceKey = "popular" and kind = "popularCategory" and m.liveLocalTask <> invalid and m.liveLocalLoaded = true
        OpenLivePartialPopularCategory(m.livePendingPopularCategory, idx)
        return
    end if
    if LiveSourceCacheFresh(sourceKey)
        OpenLivePendingSelection()
        return
    end if
    StartLiveLocalTask(sourceKey)
end sub

sub LiveGuidePreparePopularListRestore(categoryId as String)
    m.liveGuideRestoreChannelKey = ""
    m.liveGuideRestoreSelectedIndex = 0
    m.liveGuideRestoreRowOffset = 0
    if m.livePopularListSelectionByCategory = invalid then return
    if not m.livePopularListSelectionByCategory.DoesExist(categoryId) then return
    saved = m.livePopularListSelectionByCategory[categoryId]
    if saved = invalid then return
    m.liveGuideRestoreChannelKey = SafeStr(saved.channelKey)
    if saved.selectedIndex <> invalid then m.liveGuideRestoreSelectedIndex = saved.selectedIndex
    if saved.rowOffset <> invalid then m.liveGuideRestoreRowOffset = saved.rowOffset
end sub

sub OpenLivePartialPopularCategory(categoryId as String, idx as Integer)
    categoryId = LCase(categoryId.Trim())
    if categoryId = "" or m.liveChannelsByCategory = invalid then return
    channels = m.liveChannelsByCategory[categoryId]
    if channels = invalid or channels.Count() = 0 then return
    title = categoryId
    for each tile in m.liveGuideCategories
        if tile.isPopularCategory = true and LCase(SafeStr(tile.popularCategory)) = categoryId
            title = SafeStr(tile.name)
            exit for
        end if
    end for
    m.liveSearchProbeMode = false
    m.liveActivePopularCategory = categoryId
    m.categories = [{ id: categoryId, label: title, isLocalAllChannels: true, groupKey: categoryId }]
    m.catIdx = 0
    m.livePendingSource = "popular"
    m.livePendingKind = "popularCategory"
    m.livePendingPopularCategory = categoryId
    m.livePendingIdx = idx
    LiveGuidePreparePopularListRestore(categoryId)
    OpenLiveChannelList(title, idx, false)
end sub

sub LiveGuideRememberPopularListSelection()
    if m.liveGuideMode <> "popular" then return
    categoryId = SafeStr(m.liveActivePopularCategory)
    if categoryId = "" or m.items = invalid or m.items.Count() = 0 then return
    selectedIndex = 0
    if m.liveTvScreen <> invalid then selectedIndex = m.liveTvScreen.selectedIndex
    if selectedIndex < 0 or selectedIndex >= m.items.Count() then selectedIndex = m.gridIdx
    if selectedIndex < 0 or selectedIndex >= m.items.Count() then selectedIndex = 0
    channelKey = LiveStableId(m.items[selectedIndex])
    if channelKey = "" then return
    if m.livePopularListSelectionByCategory = invalid then m.livePopularListSelectionByCategory = {}
    m.livePopularListSelectionByCategory[categoryId] = { channelKey: channelKey, selectedIndex: selectedIndex, rowOffset: m.rowOffset }
end sub

' Activa la fuente pendiente y abre su lista; cada país usa su M3U exclusiva.
sub OpenLivePendingSelection()
    ' Las listas mantienen el aviso hasta el primer lote validado; los menús lo retiran al quedar listos.
    ' Solo la búsqueda usa el modo de búsqueda; cualquier otra apertura lo desactiva.
    if m.livePendingKind <> "liveSearch" then m.liveSearchProbeMode = false
    cache = m.liveSourceCache[m.livePendingSource]
    if cache = invalid
        HideLiveEntryOverlay("fuente")
        return
    end if
    m.allPortalLiveChannels = cache.channels
    m.liveChannelsByCategory = cache.byCategory
    m.liveChannelsById = cache.byId
    m.liveLocalLoaded = true
    idx = m.livePendingIdx
    if m.livePendingKind = "popular"
        m.liveGuideSubtitle.text = "Canales disponibles · fuentes listas."
        if m.livePreviewActive = true then LivePreviewApplyCatalogDelta()
        if m.player <> invalid then UpdateLivePreviewInfo()
        if m.liveGuideGrid <> invalid then m.liveGuideGrid.visible = true
        return
    else if m.livePendingKind = "popularCategory"
        categoryId = LCase(SafeStr(m.livePendingPopularCategory))
        channels = cache.byCategory[categoryId]
        if channels = invalid then channels = []
        m.liveSearchProbeMode = false
        m.liveActivePopularCategory = categoryId
        m.allPortalLiveChannels = channels
        m.categories = []
        m.catIdx = 0
        title = categoryId
        for each tile in m.liveGuideCategories
            if tile.isPopularCategory = true and LCase(SafeStr(tile.popularCategory)) = categoryId
                title = SafeStr(tile.name)
                exit for
            end if
        end for
        LiveGuidePreparePopularListRestore(categoryId)
        OpenLiveChannelList(title, idx, false)
        return
    else if m.livePendingKind = "allChannels"
        HideLiveEntryOverlay("categorias listas")
        m.liveGuideCategoryData = cache.categories
        ShowLiveAllCategoryTiles()
        return
    else if m.livePendingKind = "country"
        m.liveSearchProbeMode = false
        m.liveActivePopularCategory = ""
        m.categories = []
        m.catIdx = 0
        OpenLiveChannelList(LiveCountryName(m.livePendingSource), idx, false)
        return
    else if m.livePendingKind = "favorites"
        OpenLiveFavoritesList(idx, cache)
        return
    else if m.livePendingKind = "liveSearch"
        m.liveSearchProbeMode = true
        m.liveActivePopularCategory = ""
        m.categories = []
        m.catIdx = 0
        OpenLiveChannelList("Resultados: " + SafeStr(m.lastLiveSearch), idx, false)
        return
    else
        return
    end if
    OpenLiveChannelList(title, idx, false)
end sub

' Guarda los catálogos generales y conserva una caché independiente por cada país.
sub LiveGuideStoreSource(sourceKey as String, result as Object)
    if sourceKey = "" then return
    if m.liveSourceCache = invalid then m.liveSourceCache = {}
    toDelete = []
    for each key in m.liveSourceCache
        if key <> "spa" and key <> "popular" and key <> "all" and not LiveCountryIsKnown(key) and key <> sourceKey then toDelete.Push(key)
    end for
    for each key in toDelete
        m.liveSourceCache.Delete(key)
    end for
    byCategory = {}
    byId = {}
    if result.channelIndexes <> invalid
        if result.channelIndexes.byCategory <> invalid then byCategory = result.channelIndexes.byCategory
        if result.channelIndexes.byId <> invalid then byId = result.channelIndexes.byId
    end if
    channels = result.channels
    if channels = invalid then channels = []
    categories = result.categories
    if categories = invalid then categories = []
    m.liveSourceCache[sourceKey] = { channels: channels, byCategory: byCategory, byId: byId, categories: categories, fetchedAt: PraxiTimeNowEpoch() }
    if sourceKey = "spa" or sourceKey = "all" then m.liveGuideCategoryData = categories
end sub

' Caché de fuentes en memoria: 6 horas; catálogo popular de TV: 24 horas mientras la app esté abierta.
function LiveSourceCacheFresh(sourceKey as String) as Boolean
    return LiveSourceCacheGet(sourceKey) <> invalid
end function

function LiveSourceCacheGet(sourceKey as String) as Object
    if m.liveSourceCache = invalid or not m.liveSourceCache.DoesExist(sourceKey) then return invalid
    entry = m.liveSourceCache[sourceKey]
    if entry = invalid or entry.fetchedAt = invalid then return invalid
    nowEpoch = PraxiTimeNowEpoch()
    if nowEpoch <= 0 then return invalid
    if Int(entry.fetchedAt) <= 0 then return invalid
    ttl = 21600
    if sourceKey = "popular" then ttl = 86400
    age = nowEpoch - Int(entry.fetchedAt)
    if age >= 0 and age < ttl then return entry
    return invalid
end function

' Fallo al cargar una tarjeta: el mosaico queda visible y OK reintenta la misma tarjeta.
sub ShowLiveSourceFailed(reason as String)
    HideLiveEntryOverlay(reason)
    m.liveGuideLoadFailed = true
    m.liveGuideStatus.visible = false
    m.liveGuideSubtitle.text = "No se pudo cargar esta sección. OK: Reintentar"
    m.liveGuideGrid.visible = true
    m.liveGuideGrid.SetFocus(true)
    PraxiProviderLog("TV", "TV FUENTE: fallo, motivo=" + reason)
end sub

' Abre la lista de canales de la tarjeta elegida (la fuente ya está cargada).
sub OpenLiveChannelList(title as String, idx as Integer, snapshotFavorites as Boolean)
    preservePreview = (m.livePreviewHandoff = true and m.player <> invalid and m.player.visible = true)
    m.livePreviewHandoff = false
    if preservePreview
        m.livePreviewPreserveOnProbe = true
        m.livePreviewAwaitingList = true
        m.livePreviewActive = false
        m.liveAutoplayPending = false
        m.player.displayMode = "embedded"
    end if
    m.liveGuideContentNode = CreateObject("roSGNode", "ContentNode")
    m.liveGuideLoadMoreNode = invalid
    if m.liveGuideContentNode = invalid
        m.liveGuideStatus.text = "No se pudo preparar la parrilla de canales."
        m.liveGuideStatus.visible = true
        return
    end if
    m.liveGuideChannelKeys = {}
    m.liveGuideSelectedIndex = idx
    m.liveCatCursor = idx
    m.savedLiveCatIdx = idx
    m.liveGuideGenreSelected = true
    m.region = "liveList"
    m.liveGuideRoot.visible = false
    m.gridArea.visible = false
    m.liveGuideBackHint.visible = false
    m.items = []
    m.gridIdx = 0
    m.rowOffset = 0
    m.gridState = "loading"
    m.liveListGroup = invalid
    m.liveLoadingTileNode = invalid
    m.liveGuideListFocusPending = true
    if m.liveTvScreen <> invalid
        m.liveTvScreen.content = m.liveGuideContentNode
        m.liveTvScreen.selectedIndex = 0
        if not preservePreview
            m.liveTvScreen.channelName = ""
            m.liveTvScreen.statusText = ""
            m.liveTvScreen.isFullscreen = false
        else
            m.liveTvScreen.channelName = SafeStr(m.player.channelName)
            m.liveTvScreen.playerState = SafeStr(m.player.state)
            m.liveTvScreen.statusText = ""
        end if
        m.liveTvScreen.favoritesMode = (m.liveFavoritesMode = true)
        if m.liveFavoritesEditorOverlay = invalid then m.liveFavoritesEditorOverlay = m.liveTvScreen.FindNode("favoritesEditorOverlay")
        if m.liveFavoritesEditorList = invalid then m.liveFavoritesEditorList = m.liveTvScreen.FindNode("favoritesEditorList")
        helpText = ""
        if m.liveFavoritesMode = true
            helpText = "Se muestran los canales disponibles en este momento."
        else if SafeStr(m.liveActivePopularCategory) <> ""
            helpText = "Canales populares de esta categoría. Consulta más en TV en vivo → Todos los canales."
        end if
        m.liveTvScreen.helpText = helpText
        m.liveTvScreen.visible = true
        ' Con el aviso de una lista fija visible, la lista queda oculta hasta que el aviso se quite.
        if m.liveEntryOverlay <> invalid and m.liveEntryOverlay.visible = true then m.liveTvScreen.visible = false
    end if
    m.liveTuneTitle.text = "Sintonizando " + title + "..."
    m.liveTuneSubtitle.text = "Estamos cargando el contenido, por favor espera."
    m.liveTuneOverlay.visible = false
    RenderHeader()
    if snapshotFavorites
        StopLivePreview()
        StopLiveChannelProbe()
        LiveFavoritesFinalizePage()
    else
        StartLiveChannelProbe(false)
    end if
end sub

function TvGuideContext() as Boolean
    if m.liveGuideActive <> true then return false
    if m.liveGuideGenreSelected <> true then return false
    if m.liveTvScreen = invalid then return false
    return true
end function

sub TvFocusList()
    m.region = "liveList"
    if m.liveTvScreen = invalid then return
    m.liveTvScreen.focusTarget = "list"
    listNode = m.liveTvScreen.FindNode("channelList")
    if listNode <> invalid then listNode.SetFocus(true)
end sub

sub TvFocusVideo()
    m.region = "liveVideo"
    if m.liveTvScreen = invalid then return
    m.liveTvScreen.focusTarget = "video"
    videoContainer = m.liveTvScreen.FindNode("videoContainer")
    if videoContainer <> invalid then videoContainer.SetFocus(true)
end sub

sub TvAfterPlayerClosed()
    m.liveFullscreen = false
    m.content.visible = false

    msg = SafeStr(m.tvStatusMessage)
    m.tvStatusMessage = ""
    if m.liveTvScreen <> invalid
        ' ResetLiveTvState borra el contenido al ocultar la pantalla; se restaura la lista guardada.
        if m.liveGuideContentNode <> invalid
            m.liveTvScreen.content = m.liveGuideContentNode
            if m.gridIdx >= 0 and m.gridIdx < m.liveGuideContentNode.GetChildCount()
                selectedIndex = m.gridIdx
                if m.liveFavoritesMode = true and m.liveFavoritesHeaderIndex >= 0 and m.gridIdx >= m.liveFavoritesHeaderIndex
                    selectedIndex = m.gridIdx + 1
                end if
                m.liveTvScreen.selectedIndex = selectedIndex
            end if
        end if
        m.liveTvScreen.visible = true
        m.liveTvScreen.isFullscreen = false
        m.liveTvScreen.playerState = "stopped"
        m.liveTvScreen.statusText = msg
    end if
    TvFocusList()
end sub

sub ReturnToLiveGuide()
    if m.liveGuideMode = "popular" then LiveGuideRememberPopularListSelection()
    if m.player.visible and not m.liveFullscreen then ClosePlayer()
    if m.liveTvScreen <> invalid then m.liveTvScreen.visible = false
    StopLivePreview()
    StopLiveChannelProbe()
    m.liveFavoritesMode = false
    if m.liveTvScreen <> invalid
        m.liveTvScreen.favoritesMode = false
        m.liveTvScreen.helpText = ""
    end if
    if m.liveGuideMode = "popular"
        m.livePopularPreviewUserSuppressed = true
        cache = LiveSourceCacheGet("popular")
        if cache <> invalid
            m.allPortalLiveChannels = cache.channels
            m.liveChannelsByCategory = cache.byCategory
            m.liveChannelsById = cache.byId
            m.livePopularChannelPositions = {}
            m.livePopularCategoryPositions = {}
            m.livePopularEditorialPositions = {}
        end if
        m.categories = []
        m.catIdx = 0
        m.livePendingKind = "popular"
        m.livePendingSource = "popular"
        m.livePendingPopularCategory = ""
    end if
    m.liveSearchProbeMode = false
    m.liveGuideGenreSelected = false
    m.region = "guide"
    m.items = []
    m.gridState = "ready"
    m.gridArea.visible = false
    m.liveGuideRoot.visible = true
    m.liveGuideGrid.visible = true
    m.liveGuideBackHint.visible = false
    m.liveGuideStatus.visible = false
    RenderHeader()
    LiveGuideApplyTexts()
    if m.liveGuideMode = "popular"
        if m.livePopularListRefreshPending = true
            PraxiProviderLog("TV", "ACTUALIZACIONES diferidas aplicadas al regresar al mosaico | categoria=" + SafeStr(m.liveActivePopularCategory) + " | canales=" + SafeStr(m.livePopularTotalChannels) + " | foco=conservado")
            m.livePopularListRefreshPending = false
        end if
    else
        RenderLiveGuideCategories()
    end if
    if m.liveGuideGrid <> invalid then m.liveGuideGrid.SetFocus(true)
end sub

sub CancelLiveGuideLocalTask()
    StopLiveLocalWatchdog()
    if m.liveLocalTask <> invalid
        m.liveGuideCancelledTask = m.liveLocalTask
        m.liveLocalTask.cancelRequested = true
        m.liveLocalTask.control = "STOP"
        m.liveLocalTask = invalid
    end if
end sub

sub ExitLiveGuideToMenu()
    m.liveFavoritesMode = false
    if m.liveTvScreen <> invalid
        m.liveTvScreen.favoritesMode = false
        m.liveTvScreen.helpText = ""
    end if
    StopLivePreview()
    ReleaseLivePreviewOverlayTimer()
    ReleaseLiveEntryOverlayTimeout()
    StopLiveChannelProbe()
    CancelLiveGuideLocalTask()
    m.liveCatalogLocalFallbackPending = false
    HideLiveEntryOverlay("back")
    m.liveGuideActive = false
    m.liveGuideGenreSelected = false
    if m.liveGuideRoot <> invalid then m.liveGuideRoot.visible = false
    if m.liveTuneOverlay <> invalid then m.liveTuneOverlay.visible = false
    if m.liveLoadingCard <> invalid then m.liveLoadingCard.visible = false
    if m.liveGuideBackHint <> invalid then m.liveGuideBackHint.visible = false
    m.gridArea.visible = true
    m.catRow.visible = true
    m.items = []
    m.categories = []
    m.gridState = "empty"
    m.region = "nav"
    m.pendingEnter = false
    m.navCursor = m.navIdx
    m.menuVisible = false
    if m.menu <> invalid then m.menu.visible = false
    ResetLiveScreenForMenu()
    if m.liveCatalogCacheTask <> invalid
        m.liveCatalogCacheTask.control = "STOP"
        m.liveCatalogCacheTask = invalid
    end if
    m.liveCatalogPendingCache = invalid
    m.liveCatalogExpiredFallback = invalid
    m.liveCatalogPendingWrite = invalid
    m.liveCatalogWriteCompletionClock = invalid
    if m.liveSourceCache <> invalid and m.liveSourceCache.DoesExist("popular") then m.liveSourceCache.Delete("popular")
    m.allPortalLiveChannels = invalid
    m.liveChannelsByCategory = {}
    m.liveChannelsById = {}
    m.liveGuideCategoryData = []
    m.livePopularChannelPositions = {}
    m.livePopularCategoryPositions = {}
    m.livePopularEditorialPositions = {}
    m.livePopularTotalChannels = 0
    m.liveProbeQueue = []
    m.liveProbeOk = {}
    m.liveProbeInFlight = {}
    m.liveProbeOrphans = []
    m.liveProbeResultCache = {}
    m.livePlaybackScores = {}
    m.liveProbeLoadedKeys = {}
    m.liveProbeRetryQueue = []
    m.liveProbeRetryInFlight = {}
    m.liveProbeReasons = {}
    m.liveGuideCategoryCounts = {}
    m.liveLocalLoaded = false
    m.liveCatalogCacheApplied = false
    m.liveCatalogCacheMode = false
    m.liveCatalogCacheProvisional = false
    m.liveCatalogCacheGeneratedAt = 0
    m.liveCatalogCacheExpiresAt = 0
    SyncMenuVisibility()
    if m.menuHintLabel <> invalid then m.menuHintLabel.visible = true
end sub

sub AppendLiveGuideContentNode(channel as Object)
    if m.liveGuideContentNode = invalid or channel = invalid then return
    node = CreateObject("roSGNode", "ContentNode")
    if node = invalid then return
    node.title = SafeStr(channel.name)
    node.hdPosterUrl = LiveChannelEffectiveImageUrl(channel)
    node.shortDescriptionLine1 = "EN VIVO"
    LiveGuideQueueNode(node)
end sub


function LiveChannelsForCurrentCategory() as Object
    out = []
    if m.allPortalLiveChannels = invalid then return out
    if m.liveSearchProbeMode
        q = LCase(SafeStr(m.lastLiveSearch).Trim())
        if q = "" then return out
        for each ch in m.allPortalLiveChannels
            if not IsLocked(ch) and Instr(1, LCase(SafeStr(ch.name)), q) > 0 then out.Push(ch)
        end for
        return out
    end if
    if m.categories.Count() = 0 or m.catIdx < 0 or m.catIdx >= m.categories.Count()
        return m.allPortalLiveChannels
    end if
    cat = m.categories[m.catIdx]
    if cat.isLocalAllChannels = true
        groupKey = LCase(SafeStr(cat.groupKey))
        if m.liveChannelsByCategory <> invalid
            indexedChannels = m.liveChannelsByCategory[groupKey]
            if indexedChannels <> invalid then return indexedChannels
        end if
        for each ch in m.allPortalLiveChannels
            if not IsLocked(ch) and LCase(SafeStr(ch.categoryName)) = groupKey then out.Push(ch)
        end for
        return out
    end if
    if cat.isLiveSearchCat = true
        q = LCase(SafeStr(m.lastLiveSearch).Trim())
        if q = "" then return out
        for each ch in m.allPortalLiveChannels
            if not IsLocked(ch) and Instr(1, LCase(SafeStr(ch.name)), q) > 0 then out.Push(ch)
        end for
        return out
    end if
    return m.allPortalLiveChannels
end function
