sub init()
    m.top.focusable = true
    m.view = invalid
    m.content = invalid
    m.keyboard = invalid
    m.built = false
    m.searchQuery = ""
    m.liveCatalog = []
    m.liveCatalogLoaded = false
    m.searchLiveEnabled = false
    m.resultsVeil = invalid
    m.resultsVeilAnimation = invalid
    m.resultsVeilInterpolator = invalid
    m.resultsFadePending = false
    m.resultsFadeTimer = invalid
    m.searchPending = false
    m.searchGeneration = 0
    m.searchCancelled = false
    m.resultsFocused = false
    m.recentFocused = false
    m.recentIndex = 0
    m.recentNodes = []
    m.recentClear = invalid
    m.recentEmpty = invalid
    m.searchClearIcon = invalid
    m.recentDialog = invalid
    m.recentColumn = 0
    m.recentReturnRow = 0
    m.recentReturnCol = 0
    m.recentReturnArea = "keys"
    m.focusResultsWhenReady = false
    m.selectingRecent = false
    m.resultIndex = 0
    m.resultStart = 0
    m.results = []
    m.recentSearches = []
    m.recentStart = 0
    m.categoryIds = ["hdMovie", "hdSeries", "anime", "cartoon", "live"]
    m.categoryNames = ["Películas", "Series", "Anime", "Caricaturas", "TV en vivo"]
    m.categoryResultIndices = {}
    m.categoryResultStarts = {}
    m.lastSavedSearchNormalized = ""
    SearchResetCategoryPositions()
    m.resultSections = []
    m.activeCategory = 0
    m.leftArrow = invalid
    m.rightArrow = invalid
    m.searchHelp = invalid
    m.headerView = invalid
    m.resultViewport = invalid
    m.resultScrollAnimation = invalid
    m.resultScrollInterpolator = invalid
    m.resultFocusRing = invalid
    m.resultFocusAnimation = invalid
    m.resultFocusInterpolator = invalid
    m.resultFocusTarget = invalid
    m.tasks = {}
    m.sources = SearchNewSources()
    m.fontCache = {}
    m.searchClock = CreateObject("roTimespan")
    m.watchdog = CreateObject("roSGNode", "Timer")
    m.watchdog.duration = 30
    m.watchdog.repeat = false
    m.watchdog.ObserveField("fire", "OnSearchWatchdog")
    m.top.AppendChild(m.watchdog)
    m.debounce = CreateObject("roSGNode", "Timer")
    m.debounce.duration = 0.45
    m.debounce.repeat = false
    m.debounce.ObserveField("fire", "OnSearchDebounce")
    m.top.AppendChild(m.debounce)
    m.resultsFadeTimer = CreateObject("roSGNode", "Timer")
    m.resultsFadeTimer.duration = 0.40
    m.resultsFadeTimer.repeat = false
    m.resultsFadeTimer.ObserveField("fire", "OnSearchResultsFadeTimer")
    m.top.AppendChild(m.resultsFadeTimer)
end sub

sub Open()
    if not m.built then SearchBuildStage()
    m.top.visible = true
    m.top.backPressed = false
    m.resultsFocused = false
    m.recentFocused = false
    m.recentIndex = 0
    m.recentStart = 0
    m.focusResultsWhenReady = false
    m.searchQuery = ""
    m.searchPending = false
    m.searchLiveEnabled = SearchLoadLivePreference()
    m.sources = SearchNewSources()
    m.results = []
    m.resultSections = []
    m.activeCategory = 0
    m.resultIndex = 0
    m.resultStart = 0
    SearchResetCategoryPositions()
    m.lastSavedSearchNormalized = ""
    SearchLoadRecents()
    SearchRenderRecentPanel()
    SearchSetResultsMode(false)
    SearchUpdateQueryLabel()
    SearchRenderResults()
    if m.keyboard <> invalid
        m.keyboard.visible = true
        m.keyboard.CallFunc("SetQuery", "")
        m.keyboard.CallFunc("FocusA")
    end if
    SearchLog("Pantalla de búsqueda abierta; foco inicial en A")
end sub

sub Pause()
    m.watchdog.control = "stop"
    m.debounce.control = "stop"
    if m.resultScrollAnimation <> invalid then m.resultScrollAnimation.control = "stop"
    if m.resultFocusAnimation <> invalid then m.resultFocusAnimation.control = "stop"
    if m.resultsFadeTimer <> invalid then m.resultsFadeTimer.control = "stop"
    if m.resultsVeilAnimation <> invalid then m.resultsVeilAnimation.control = "stop"
    m.resultsFadePending = false
    if m.resultsVeil <> invalid
        m.resultsVeil.visible = false
        m.resultsVeil.opacity = 0.0
    end if
    m.searchPending = false
    SearchCancelAll(true)
    for each id in m.sources
        if m.sources[id].status = "loading" then m.sources[id].status = "idle"
    end for
    if m.keyboard <> invalid then m.keyboard.CallFunc("SetActive", false)
    m.top.SetFocus(false)
    SearchLog("Búsqueda suspendida; tareas y temporizadores detenidos")
end sub

sub Resume()
    m.top.visible = true
    if m.resultsFocused
        SearchSetResultsMode(true)
        m.top.SetFocus(true)
        SearchUpdateResultFocus()
    else
        SearchSetResultsMode(false)
        if m.recentFocused
            if m.keyboard <> invalid then m.keyboard.CallFunc("SetActive", false)
            m.top.SetFocus(true)
            SearchRenderRecentPanel()
        else if m.keyboard <> invalid
            m.keyboard.CallFunc("FocusLast")
        end if
    end if
    SearchRenderResults()
    SearchLog("Búsqueda reanudada")
end sub

sub Close()
    m.watchdog.control = "stop"
    m.debounce.control = "stop"
    SearchCancelAll(true)
    m.debounce.control = "stop"
    m.searchGeneration = m.searchGeneration + 1
    m.searchQuery = ""
    m.recentSearches = []
    m.recentStart = 0
    m.liveCatalog = []
    m.liveCatalogLoaded = false
    m.top.liveCatalog = invalid
    m.results = []
    m.resultSections = []
    m.resultsFocused = false
    m.recentFocused = false
    if m.resultScrollAnimation <> invalid then m.resultScrollAnimation.control = "stop"
    if m.resultFocusAnimation <> invalid then m.resultFocusAnimation.control = "stop"
    if m.resultsFadeTimer <> invalid then m.resultsFadeTimer.control = "stop"
    if m.resultsVeilAnimation <> invalid then m.resultsVeilAnimation.control = "stop"
    m.resultsFadePending = false
    if m.resultsVeil <> invalid
        m.resultsVeil.visible = false
        m.resultsVeil.opacity = 0.0
    end if
    if m.content <> invalid then m.content.translation = [0, 0]
    if m.resultViewport <> invalid then m.resultViewport.translation = [0, 198]
    if m.headerView <> invalid
        m.headerView.visible = true
        m.headerView.opacity = 1.0
    end if
    if m.keyboard <> invalid
        m.keyboard.CallFunc("SetActive", false)
        m.keyboard.opacity = 1.0
        m.keyboard.translation = [972, 312]
        m.keyboard.visible = false
    end if
    m.top.backPressed = false
    m.top.visible = false
    m.top.SetFocus(false)
    SearchLog("Pantalla de búsqueda cerrada; tareas y temporizadores detenidos")
end sub

sub SearchBuildStage()
    m.view = m.top.CreateChild("Group")
    base = m.view.CreateChild("Rectangle")
    base.width = 1920
    base.height = 1080
    base.color = "0x0F2B2EFF"

    m.content = m.view.CreateChild("Group")
    m.content.id = "searchContent"
    m.headerView = m.content.CreateChild("Group")
    m.headerView.id = "searchHeader"
    m.headerView.translation = [0, 100]

    fieldRing = m.headerView.CreateChild("Rectangle")
    fieldRing.translation = [80, 112]
    fieldRing.width = 1760
    fieldRing.height = 76
    fieldRing.color = "0x7FD1C766"
    fieldBg = m.headerView.CreateChild("Rectangle")
    fieldBg.translation = [86, 118]
    fieldBg.width = 1748
    fieldBg.height = 64
    fieldBg.color = "0x173F42FF"

    searchIcon = m.headerView.CreateChild("Poster")
    searchIcon.translation = [108, 133]
    searchIcon.width = 34
    searchIcon.height = 34
    searchIcon.uri = "pkg:/images/ui/search_icon.png"
    searchIcon.loadDisplayMode = "scaleToFit"
    m.searchText = m.headerView.CreateChild("Label")
    m.searchText.translation = [164, 112]
    m.searchText.width = 1600
    m.searchText.height = 76
    m.searchText.font = SearchFont(34, false)
    m.searchText.color = "0xF8F5EEFF"
    m.searchText.vertAlign = "center"
    m.searchPlaceholder = m.headerView.CreateChild("Label")
    m.searchPlaceholder.translation = [164, 112]
    m.searchPlaceholder.width = 1600
    m.searchPlaceholder.height = 76
    m.searchPlaceholder.text = "Buscar películas, series o canales"
    m.searchPlaceholder.font = SearchFont(34, false)
    m.searchPlaceholder.color = "0x8FB0ABFF"
    m.searchPlaceholder.vertAlign = "center"
    m.searchClearIcon = m.headerView.CreateChild("Poster")
    m.searchClearIcon.translation = [1798, 130]
    m.searchClearIcon.width = 40
    m.searchClearIcon.height = 40
    m.searchClearIcon.uri = "pkg:/images/search/clear_icon.png"
    m.searchClearIcon.loadDisplayMode = "scaleToFit"
    m.searchClearIcon.visible = false

    recentPanel = m.headerView.CreateChild("Poster")
    recentPanel.translation = [80, 212]
    recentPanel.width = 860
    recentPanel.height = 428
    recentPanel.uri = "pkg:/images/search/keyboard_panel.png"
    recentPanel.blendColor = "0x173F42FF"
    recentPanel.opacity = 0.98
    recentPanel.loadDisplayMode = "scaleToFill"
    recentTitle = m.headerView.CreateChild("Label")
    recentTitle.translation = [100, 232]
    recentTitle.width = 500
    recentTitle.height = 36
    recentTitle.text = "Búsquedas recientes"
    recentTitle.font = SearchFont(30, true)
    recentTitle.color = "0xF8F5EEFF"

    m.liveToggle = m.headerView.CreateChild("Group")
    m.liveToggle.translation = [620, 224]
    m.liveToggleBg = m.liveToggle.CreateChild("Poster")
    m.liveToggleBg.width = 240
    m.liveToggleBg.height = 48
    m.liveToggleBg.uri = "pkg:/images/ui/praxi_pill_idle.png"
    m.liveToggleBg.loadDisplayMode = "scaleToFill"
    m.liveToggleLabel = m.liveToggle.CreateChild("Label")
    m.liveToggleLabel.translation = [10, 0]
    m.liveToggleLabel.width = 220
    m.liveToggleLabel.height = 48
    m.liveToggleLabel.font = SearchFont(20, true)
    m.liveToggleLabel.color = "0xF8F5EEFF"
    m.liveToggleLabel.horizAlign = "center"
    m.liveToggleLabel.vertAlign = "center"

    m.recentNodes = []
    for i = 0 to 7
        row = Int(i / 2)
        col = i mod 2
        g = m.headerView.CreateChild("Group")
        g.translation = [100 + col * 418, 284 + row * 70]
        bg = g.CreateChild("Poster")
        bg.width = 402
        bg.height = 58
        bg.uri = "pkg:/images/ui/praxi_pill_idle.png"
        bg.loadDisplayMode = "scaleToFill"
        bg.visible = true
        clock = g.CreateChild("Poster")
        clock.translation = [14, 15]
        clock.width = 28
        clock.height = 28
        clock.uri = "pkg:/images/nav/history.png"
        clock.loadDisplayMode = "scaleToFit"
        label = g.CreateChild("Label")
        label.translation = [54, 0]
        label.width = 334
        label.height = 58
        label.font = SearchFont(28, false)
        label.color = "0xF8F5EEFF"
        label.vertAlign = "center"
        label.maxLines = 1
        label.wrap = false
        label.ellipsisText = "…"
        m.recentNodes.Push({ group: g, bg: bg, clock: clock, label: label })
    end for

    m.recentEmpty = m.headerView.CreateChild("Label")
    m.recentEmpty.translation = [100, 360]
    m.recentEmpty.width = 820
    m.recentEmpty.height = 80
    m.recentEmpty.text = "Sin búsquedas recientes"
    m.recentEmpty.font = SearchFont(28, false)
    m.recentEmpty.color = "0x8FB0ABFF"
    m.recentEmpty.horizAlign = "center"
    m.recentEmpty.vertAlign = "center"
    m.recentEmpty.visible = false

    m.recentClear = m.headerView.CreateChild("Group")
    m.recentClear.translation = [100, 568]
    clearBg = m.recentClear.CreateChild("Poster")
    clearBg.width = 820
    clearBg.height = 54
    clearBg.uri = "pkg:/images/ui/praxi_pill_idle.png"
    clearBg.loadDisplayMode = "scaleToFill"
    clearBg.visible = true
    clearIcon = m.recentClear.CreateChild("Poster")
    clearIcon.translation = [278, 13]
    clearIcon.width = 28
    clearIcon.height = 28
    clearIcon.uri = "pkg:/images/search/trash_icon.png"
    clearIcon.loadDisplayMode = "scaleToFit"
    clearLabel = m.recentClear.CreateChild("Label")
    clearLabel.translation = [318, 0]
    clearLabel.width = 360
    clearLabel.height = 54
    clearLabel.text = "Borrar búsquedas recientes"
    clearLabel.font = SearchFont(24, true)
    clearLabel.color = "0x8FB0ABFF"
    clearLabel.vertAlign = "center"
    m.recentClearBg = clearBg
    m.recentClearIcon = clearIcon
    m.recentClearLabel = clearLabel

    m.resultViewport = m.content.CreateChild("Group")
    m.resultViewport.id = "searchResultViewport"
    m.resultViewport.translation = [0, 198]
    m.resultScrollAnimation = m.view.CreateChild("Animation")
    m.resultScrollAnimation.duration = 0.55
    m.resultScrollAnimation.repeat = false
    m.resultScrollAnimation.easeFunction = "inOutCubic"
    m.resultScrollInterpolator = m.resultScrollAnimation.CreateChild("Vector2DFieldInterpolator")
    m.resultScrollInterpolator.key = [0.0, 1.0]
    m.resultScrollInterpolator.fieldToInterp = "searchContent.translation"
    m.resultScrollInterpolator.keyValue = [[0.0, 0.0], [0.0, -460.0]]

    m.resultFocusAnimation = m.view.CreateChild("Animation")
    m.resultFocusAnimation.duration = 0.18
    m.resultFocusAnimation.repeat = false
    m.resultFocusAnimation.easeFunction = "outCubic"
    m.resultFocusInterpolator = m.resultFocusAnimation.CreateChild("Vector2DFieldInterpolator")
    m.resultFocusInterpolator.key = [0.0, 1.0]
    m.resultFocusInterpolator.fieldToInterp = "searchResultFocusRing.translation"
    m.resultFocusInterpolator.keyValue = [[80.0, 602.0], [80.0, 602.0]]

    m.resultTitle = m.resultViewport.CreateChild("Label")
    m.resultTitle.translation = [80, 562]
    m.resultTitle.width = 1760
    m.resultTitle.height = 38
    m.resultTitle.text = ""
    m.resultTitle.visible = false
    m.resultTitle.font = SearchFont(32, true)
    m.resultTitle.color = "0xF8F5EEFF"

    m.resultStatus = m.resultViewport.CreateChild("Label")
    m.resultStatus.translation = [80, 620]
    m.resultStatus.width = 1760
    m.resultStatus.height = 70
    m.resultStatus.font = SearchFont(24, false)
    m.resultStatus.color = "0xB9D3CEFF"
    m.resultStatus.horizAlign = "center"
    m.resultStatus.vertAlign = "center"
    m.resultStatus.wrap = true

    m.resultFocusRing = m.resultViewport.CreateChild("Rectangle")
    m.resultFocusRing.id = "searchResultFocusRing"
    m.resultFocusRing.translation = [80, 602]
    m.resultFocusRing.width = 347
    m.resultFocusRing.height = 427
    m.resultFocusRing.color = "0xA6FFF2FF"
    m.resultFocusRing.visible = false
    m.resultFocusTarget = [80, 602]

    m.resultRowNodes = []
    m.resultRowTitles = []
    posterGap = (1760 - (5 * 347)) / 4.0
    for categoryIndex = 0 to 4
        rowY = 602 + categoryIndex * 540
        rowTitle = m.resultViewport.CreateChild("Label")
        rowTitle.translation = [80, 562 + categoryIndex * 540]
        rowTitle.width = 1760
        rowTitle.height = 38
        rowTitle.text = m.categoryNames[categoryIndex]
        rowTitle.visible = false
        rowTitle.font = SearchFont(32, true)
        rowTitle.color = "0xF8F5EEFF"
        m.resultRowTitles.Push(rowTitle)
        rowNodes = []
        for i = 0 to 4
            x = 80 + i * (347 + posterGap)
            g = m.resultViewport.CreateChild("Group")
            g.translation = [x, rowY]
            ring = g.CreateChild("Rectangle")
            ring.translation = [0, 0]
            ring.width = 347
            ring.height = 427
            ring.color = "0xA6FFF2FF"
            ring.visible = false
            posterBg = g.CreateChild("Rectangle")
            posterBg.translation = [6, 6]
            posterBg.width = 335
            posterBg.height = 415
            posterBg.color = "0x25595DFF"
            poster = g.CreateChild("Poster")
            poster.translation = [6, 6]
            poster.width = 335
            poster.height = 415
            poster.loadWidth = 335
            poster.loadHeight = 415
            poster.loadDisplayMode = "limitSize"
            mask = g.CreateChild("Poster")
            mask.translation = [6, 6]
            mask.width = 335
            mask.height = 415
            mask.uri = "pkg:/images/search/poster_corner_mask.png"
            mask.loadDisplayMode = "scaleToFill"
            name = g.CreateChild("Label")
            name.translation = [6, 434]
            name.width = 335
            name.height = 34
            name.font = SearchFont(26, true)
            name.color = "0xF8F5EEFF"
            name.maxLines = 1
            name.wrap = false
            name.ellipsisText = "…"
            name.horizAlign = "left"
            typeLabel = g.CreateChild("Label")
            typeLabel.translation = [6, 470]
            typeLabel.width = 335
            typeLabel.height = 22
            typeLabel.font = SearchFont(20, false)
            typeLabel.color = "0xB9D3CEFF"
            liveLabel = g.CreateChild("Label")
            liveLabel.translation = [237, 470]
            liveLabel.width = 98
            liveLabel.height = 22
            liveLabel.font = SearchFont(16, true)
            liveLabel.color = "0xF2A38CFF"
            liveLabel.horizAlign = "right"
            liveLabel.text = "EN VIVO"
            liveLabel.visible = false
            g.visible = false
            rowNodes.Push({ group: g, ring: ring, posterBg: posterBg, poster: poster, name: name, typeLabel: typeLabel, liveLabel: liveLabel, baseX: x, baseY: rowY })
        end for
        m.resultRowNodes.Push(rowNodes)
    end for

    m.leftArrow = m.resultViewport.CreateChild("Label")
    m.leftArrow.translation = [80, 770]
    m.leftArrow.width = 48
    m.leftArrow.height = 90
    m.leftArrow.text = "‹"
    m.leftArrow.horizAlign = "center"
    m.leftArrow.vertAlign = "center"
    m.leftArrow.color = "0x7FD1C7FF"
    m.leftArrow.font = SearchFont(76, true)
    m.leftArrow.visible = false

    m.rightArrow = m.resultViewport.CreateChild("Label")
    m.rightArrow.translation = [1792, 770]
    m.rightArrow.width = 48
    m.rightArrow.height = 90
    m.rightArrow.text = "›"
    m.rightArrow.horizAlign = "center"
    m.rightArrow.vertAlign = "center"
    m.rightArrow.color = "0x7FD1C7FF"
    m.rightArrow.font = SearchFont(76, true)
    m.rightArrow.visible = false

    m.resultsVeil = m.resultViewport.CreateChild("Rectangle")
    m.resultsVeil.id = "searchResultsVeil"
    m.resultsVeil.translation = [80, 590]
    m.resultsVeil.width = 1760
    m.resultsVeil.height = 490
    m.resultsVeil.color = "0x0D242AFF"
    m.resultsVeil.opacity = 0.0
    m.resultsVeil.visible = false
    m.resultsVeilAnimation = m.view.CreateChild("Animation")
    m.resultsVeilAnimation.duration = 0.35
    m.resultsVeilAnimation.repeat = false
    m.resultsVeilAnimation.easeFunction = "outCubic"
    m.resultsVeilInterpolator = m.resultsVeilAnimation.CreateChild("FloatFieldInterpolator")
    m.resultsVeilInterpolator.key = [0.0, 1.0]
    m.resultsVeilInterpolator.fieldToInterp = "searchResultsVeil.opacity"
    m.resultsVeilInterpolator.keyValue = [1.0, 0.0]

    footer = m.view.CreateChild("Group")
    help = footer.CreateChild("Label")
    help.translation = [420, 990]
    help.width = 1050
    help.height = 36
    help.text = ">> : Resultados       << : Teclado       Atrás : Salir"
    m.searchHelp = help
    help.font = SearchFont(30, false)
    help.color = "0x8FB0ABFF"
    help.horizAlign = "center"
    help.vertAlign = "center"
    star = footer.CreateChild("Poster")
    star.translation = [1490, 995]
    star.width = 26
    star.height = 26
    star.uri = "pkg:/images/profiles/legend_asterisk.png"
    deleteHint = footer.CreateChild("Label")
    deleteHint.translation = [1522, 990]
    deleteHint.width = 300
    deleteHint.height = 36
    deleteHint.text = ": Borrar"
    deleteHint.font = SearchFont(30, false)
    deleteHint.color = "0x8FB0ABFF"
    deleteHint.vertAlign = "center"

    m.keyboard = CreateObject("roSGNode", "SearchKeyboard")
    if m.keyboard <> invalid
        m.keyboard.id = "searchKeyboard"
        m.keyboard.translation = [972, 312]
        m.keyboard.visible = true
        m.content.AppendChild(m.keyboard)
        m.keyboard.ObserveField("query", "OnSearchKeyboardQuery")
        m.keyboard.ObserveField("submitRequested", "OnSearchKeyboardSubmit")
        m.keyboard.ObserveField("clearRequested", "OnSearchKeyboardClear")
        m.keyboard.ObserveField("focusResultsRequested", "OnSearchKeyboardFocusResults")
        m.keyboard.ObserveField("focusRecentRequested", "OnSearchKeyboardFocusRecent")
    end if
    m.content.RemoveChild(m.headerView)
    m.content.AppendChild(m.headerView)
    brandHeader = m.view.CreateChild("Group")
    brandBg = brandHeader.CreateChild("Rectangle")
    brandBg.translation = [0, 0]
    brandBg.width = 1920
    brandBg.height = 200
    brandBg.color = "0x0D242AFF"
    logo = brandHeader.CreateChild("Poster")
    logo.translation = [80, 54]
    logo.width = 209
    logo.height = 137
    logo.uri = "pkg:/images/praxi_logo.png"
    logo.loadDisplayMode = "scaleToFit"
    title = brandHeader.CreateChild("Label")
    title.translation = [320, 96]
    title.width = 1520
    title.height = 56
    title.text = "Búsqueda"
    title.font = SearchFont(44, true)
    title.color = "0xF8F5EEFF"
    title.vertAlign = "center"
    m.built = true
end sub
sub SearchLog(message as String)
    m.top.logLine = message
end sub

function SearchFont(size as Integer, bold as Boolean) as Object
    key = size.ToStr() + "_regular"
    if bold then key = size.ToStr() + "_bold"
    cached = m.fontCache[key]
    if cached <> invalid then return cached
    font = CreateObject("roSGNode", "Font")
    font.uri = "font:SystemFontFile"
    if bold then font.uri = "font:BoldSystemFontFile"
    font.size = size
    m.fontCache[key] = font
    return font
end function

function SearchNewSources() as Object
    liveStatus = "done"
    liveItems = []
    if m.searchLiveEnabled
        liveStatus = "idle"
        if m.liveCatalogLoaded
            liveStatus = "done"
            liveItems = m.liveCatalog
        else if m.tasks.DoesExist("live")
            liveStatus = "loading"
        end if
    end if
    return {
        hdMovie: { status: "idle", items: [], reason: "" },
        hdSeries: { status: "idle", items: [], reason: "" },
        anime: { status: "idle", items: [], reason: "" },
        cartoon: { status: "idle", items: [], reason: "" },
        live: { status: liveStatus, items: liveItems, reason: "" }
    }
end function

sub OnSearchKeyboardQuery(event as Object)
    m.searchQuery = SearchSafeText(event.GetData())
    SearchUpdateQueryLabel()
    m.resultIndex = 0
    m.resultStart = 0
    m.activeCategory = 0
    SearchResetCategoryPositions()
    m.focusResultsWhenReady = false
    m.debounce.control = "stop"
    SearchCancelAll()
    m.searchGeneration = m.searchGeneration + 1
    m.sources = SearchNewSources()
    m.results = []
    m.resultSections = []
    if Len(SearchNormalize(m.searchQuery)) < 2
        m.searchPending = false
        SearchRenderResults()
        return
    end if
    m.searchPending = true
    m.debounce.control = "start"
    SearchRenderResults()
end sub

sub OnSearchKeyboardClear(event as Object)
    if event.GetData() <> true then return
    m.keyboard.clearRequested = false
    m.searchQuery = ""
    m.searchPending = false
    m.debounce.control = "stop"
    SearchCancelAll()
    m.searchGeneration = m.searchGeneration + 1
    m.sources = SearchNewSources()
    m.results = []
    m.resultSections = []
    SearchUpdateQueryLabel()
    SearchRenderResults()
    SearchLog("Búsqueda limpiada")
end sub

sub OnSearchKeyboardSubmit(event as Object)
    if event.GetData() <> true then return
    m.keyboard.submitRequested = false
    m.debounce.control = "stop"
    term = m.searchQuery.Trim()
    if SearchNormalize(term) = ""
        m.resultStatus.text = ""
        m.resultStatus.visible = false
        return
    end if
    SearchAddRecent(term)
    m.resultIndex = 0
    m.resultStart = 0
    m.activeCategory = 0
    m.focusResultsWhenReady = true
    StartSearch(term)
    SearchFocusResults()
end sub

sub OnSearchKeyboardFocusResults(event as Object)
    if event.GetData() <> true then return
    m.keyboard.focusResultsRequested = false
    SearchFocusResults()
end sub

sub SearchFocusResults()
    m.recentFocused = false
    m.resultsFocused = true
    if m.keyboard <> invalid then m.keyboard.CallFunc("SetActive", false)
    if not SearchIsLoading() and m.results.Count() = 0 then SearchSetFirstAvailableCategory()
    SearchSetResultsMode(true)
    m.top.SetFocus(true)
    SearchRenderResultWindow()
    SearchRenderRecentPanel()
end sub

sub SearchSetResultsMode(focused as Boolean)
    if m.resultTitle <> invalid then m.resultTitle.visible = false
    if m.resultRowTitles <> invalid
        for each rowTitle in m.resultRowTitles
            rowTitle.visible = focused and rowTitle.text <> ""
        end for
    end if
    if m.searchHelp <> invalid
        if focused
            m.searchHelp.text = "↑/↓ : Categorías       ↑/← : Teclado       Atrás : Salir"
        else
            m.searchHelp.text = ">> : Resultados       << : Teclado       Atrás : Salir"
        end if
    end if
    if m.resultViewport <> invalid
        if focused
            if m.headerView <> invalid then m.headerView.visible = true
            if m.keyboard <> invalid
                m.keyboard.visible = true
                m.keyboard.opacity = 1.0
                m.keyboard.CallFunc("SetActive", false)
            end if
            if m.headerView <> invalid
                m.headerView.visible = true
                m.headerView.opacity = 1.0
            end if
            SearchUpdateResultsLayout()
        else
            SearchAnimateContent(0.0)
            if m.headerView <> invalid
                m.headerView.visible = true
                m.headerView.opacity = 1.0
            end if
            if m.keyboard <> invalid
                m.keyboard.visible = true
                m.keyboard.opacity = 1.0
            end if
        end if
    else
        if m.headerView <> invalid then m.headerView.visible = not focused
        if m.keyboard <> invalid then m.keyboard.visible = true
    end if
end sub

sub SearchUpdateResultArrows()
    if m.leftArrow = invalid or m.rightArrow = invalid then return
    m.leftArrow.visible = (m.resultsFocused and m.resultStart > 0)
    m.rightArrow.visible = (m.resultsFocused and m.resultStart + 5 < m.results.Count())
    visibleSlot = SearchVisibleCategorySlot(m.activeCategory)
    if visibleSlot >= 0
        arrowY = 770 + visibleSlot * 540
        m.leftArrow.translation = [80, arrowY]
        m.rightArrow.translation = [1792, arrowY]
    end if
end sub

sub SearchRefreshSections()
    m.resultSections = []
    seenTitles = {}
    for i = 0 to m.categoryIds.Count() - 1
        categoryId = m.categoryIds[i]
        categoryItems = SearchCollectResults(categoryId)
        unique = []
        for each hit in categoryItems
            key = SearchCompactKey(SearchItemTitle(hit))
            if key = "" or not seenTitles.DoesExist(key)
                if key <> "" then seenTitles[key] = true
                unique.Push(hit)
            end if
        end for
        m.resultSections.Push({ id: categoryId, name: m.categoryNames[i], items: unique })
    end for
end sub

function SearchTotalResultCount() as Integer
    total = 0
    if m.resultSections = invalid then return total
    for each section in m.resultSections
        total = total + section.items.Count()
    end for
    return total
end function

function SearchVisibleCategorySlot(categoryIndex as Integer) as Integer
    if m.resultSections = invalid or categoryIndex < 0 then return -1
    visibleSlot = 0
    for i = 0 to categoryIndex
        if i < m.resultSections.Count() and m.resultSections[i].items.Count() > 0
            if i = categoryIndex then return visibleSlot
            visibleSlot = visibleSlot + 1
        end if
    end for
    return -1
end function

sub SearchShowResultsVeil()
    if m.resultsVeil = invalid then return
    if m.resultsFadeTimer <> invalid then m.resultsFadeTimer.control = "stop"
    if m.resultsVeilAnimation <> invalid then m.resultsVeilAnimation.control = "stop"
    m.resultsFadePending = false
    m.resultsVeil.opacity = 1.0
    m.resultsVeil.visible = true
end sub

sub SearchBeginResultsVeilFade()
    if m.resultsVeil = invalid or not m.resultsVeil.visible
        if m.resultsFocused then SearchUpdateResultsLayout()
        return
    end if
    if m.resultsFadePending then return
    m.resultsFadePending = true
    if m.resultsVeilAnimation <> invalid
        m.resultsVeilAnimation.control = "stop"
        m.resultsVeilInterpolator.keyValue = [m.resultsVeil.opacity, 0.0]
        m.resultsVeilAnimation.control = "start"
    else
        m.resultsVeil.opacity = 0.0
    end if
    if m.resultsFadeTimer <> invalid then m.resultsFadeTimer.control = "start"
end sub

sub OnSearchResultsFadeTimer(event as Object)
    if not m.resultsFadePending then return
    m.resultsFadePending = false
    if m.resultsVeil <> invalid
        m.resultsVeil.opacity = 0.0
        m.resultsVeil.visible = false
    end if
    if m.resultsFocused and not m.searchPending and not SearchIsLoading()
        SearchUpdateResultsLayout()
    end if
end sub

sub SearchAnimateContent(targetY as Float)
    if m.content = invalid then return
    current = m.content.translation
    target = [0.0, targetY]
    if m.resultScrollAnimation <> invalid and m.resultScrollInterpolator <> invalid
        m.resultScrollAnimation.control = "stop"
        m.resultScrollInterpolator.keyValue = [[current[0], current[1]], target]
        m.resultScrollAnimation.control = "start"
    else
        m.content.translation = target
    end if
end sub

sub SearchUpdateResultsLayout()
    if not m.resultsFocused or m.searchPending or SearchIsLoading() or m.resultsFadePending then return
    if m.resultsVeil <> invalid and m.resultsVeil.visible then return
    visibleSlot = SearchVisibleCategorySlot(m.activeCategory)
    if visibleSlot < 0 then visibleSlot = 0
    targetY = -460.0 - (visibleSlot * 540.0)
    SearchAnimateContent(targetY)
end sub

sub SearchScrollToActiveCategory()
    if m.content = invalid or not m.resultsFocused then return
    SearchUpdateResultsLayout()
end sub

function SearchSetFirstAvailableCategory() as Boolean
    if m.resultSections = invalid or m.resultSections.Count() = 0 then return false
    for i = 0 to m.resultSections.Count() - 1
        if m.resultSections[i].items.Count() > 0
            m.activeCategory = i
            m.results = m.resultSections[i].items
            categoryId = m.categoryIds[i]
            savedIndex = m.categoryResultIndices[categoryId]
            if savedIndex = invalid then savedIndex = 0
            if savedIndex >= m.results.Count() then savedIndex = m.results.Count() - 1
            if savedIndex < 0 then savedIndex = 0
            m.resultIndex = savedIndex
            savedStart = m.categoryResultStarts[categoryId]
            if savedStart = invalid then savedStart = 0
            m.resultStart = savedStart
            return true
        end if
    end for
    m.results = []
    return false
end function

sub SearchResetCategoryPositions()
    m.categoryResultIndices = {}
    m.categoryResultStarts = {}
    for each categoryId in m.categoryIds
        m.categoryResultIndices[categoryId] = 0
        m.categoryResultStarts[categoryId] = 0
    end for
end sub

sub SearchMoveCategory(direction as Integer)
    if m.resultSections = invalid or m.resultSections.Count() = 0 then return
    if m.activeCategory < 0 or m.activeCategory >= m.categoryIds.Count() then return
    currentId = m.categoryIds[m.activeCategory]
    m.categoryResultIndices[currentId] = m.resultIndex
    m.categoryResultStarts[currentId] = m.resultStart
    nextCategory = m.activeCategory + direction
    while nextCategory >= 0 and nextCategory < m.resultSections.Count()
        if m.resultSections[nextCategory].items.Count() > 0
            m.activeCategory = nextCategory
            nextId = m.categoryIds[nextCategory]
            m.results = m.resultSections[nextCategory].items
            savedIndex = m.categoryResultIndices[nextId]
            if savedIndex = invalid then savedIndex = 0
            if savedIndex >= m.results.Count() then savedIndex = m.results.Count() - 1
            if savedIndex < 0 then savedIndex = 0
            m.resultIndex = savedIndex
            savedStart = m.categoryResultStarts[nextId]
            if savedStart = invalid then savedStart = 0
            m.resultStart = savedStart
            SearchScrollToActiveCategory()
            SearchRenderResultWindow()
            return
        end if
        nextCategory = nextCategory + direction
    end while
end sub

sub SearchFocusRecent()
    m.recentFocused = true
    m.resultsFocused = false
    if m.recentIndex < -1 or m.recentIndex > m.recentSearches.Count() then m.recentIndex = 0
    SearchSetResultsMode(false)
    if m.keyboard <> invalid then m.keyboard.CallFunc("SetActive", false)
    m.top.SetFocus(true)
    SearchRenderRecentPanel()
end sub

sub OnSearchKeyboardFocusRecent(event as Object)
    if event.GetData() <> true then return
    m.keyboard.focusRecentRequested = false
    m.recentReturnRow = m.keyboard.focusRecentRow
    m.recentReturnCol = m.keyboard.focusRecentCol
    m.recentReturnArea = m.keyboard.focusRecentArea
    if m.recentReturnRow >= 4
        m.recentIndex = m.recentSearches.Count()
        m.recentColumn = 0
    else
        m.recentIndex = m.recentReturnRow * 2 + 1
        if m.recentIndex >= m.recentSearches.Count() then m.recentIndex = m.recentSearches.Count() - 1
        m.recentColumn = m.recentIndex mod 2
    end if
    SearchFocusRecent()
end sub

sub SearchReturnToKeyboard()
    wasRecent = m.recentFocused
    m.focusResultsWhenReady = false
    m.resultsFocused = false
    m.recentFocused = false
    SearchSetResultsMode(false)
    m.top.SetFocus(false)
    if m.keyboard <> invalid
        if wasRecent
            m.keyboard.CallFunc("FocusAt", m.recentReturnRow, m.recentReturnCol, m.recentReturnArea)
        else
            m.keyboard.CallFunc("FocusLast")
        end if
    end if
    SearchRenderRecentPanel()
    SearchUpdateResultFocus()
end sub

sub OnSearchDebounce(event as Object)
    if event.GetData() <> true then return
    if Len(SearchNormalize(m.searchQuery)) >= 2 then StartSearch(m.searchQuery)
end sub

sub SearchUpdateQueryLabel()
    if m.searchText = invalid then return
    if m.searchLiveEnabled
        m.searchPlaceholder.text = "Buscar películas, series, anime, caricaturas o canales"
    else
        m.searchPlaceholder.text = "Buscar películas, series, anime o caricaturas"
    end if
    if m.searchQuery = ""
        m.searchText.text = ""
        m.searchPlaceholder.visible = true
        if m.searchClearIcon <> invalid then m.searchClearIcon.visible = false
    else
        m.searchPlaceholder.visible = false
        m.searchText.text = m.searchQuery + "|"
        if m.searchClearIcon <> invalid then m.searchClearIcon.visible = true
    end if
end sub

function SearchLoadLivePreference() as Boolean
    reg = PraxiProfileSection()
    if reg = invalid then return false
    return LCase(reg.Read("search_live_enabled")) = "true"
end function

sub SearchSaveLivePreference()
    reg = PraxiProfileSection()
    if reg = invalid
        SearchLog("No se guardó la preferencia de canales: no hay un perfil activo.")
        return
    end if
    value = "false"
    if m.searchLiveEnabled then value = "true"
    reg.Write("search_live_enabled", value)
    if not reg.Flush() then SearchLog("ERROR: no se pudo guardar la preferencia de canales del perfil.")
end sub

sub SearchToggleLivePreference()
    m.searchLiveEnabled = not m.searchLiveEnabled
    SearchSaveLivePreference()
    SearchRenderRecentPanel()
    SearchUpdateQueryLabel()
    if not m.searchLiveEnabled and m.tasks.DoesExist("live")
        liveTask = m.tasks.live
        if liveTask <> invalid
            liveTask.cancelRequested = true
            liveTask.control = "STOP"
        end if
        m.tasks.Delete("live")
    end if
    if Len(SearchNormalize(m.searchQuery)) >= 2
        m.debounce.control = "stop"
        StartSearch(m.searchQuery)
    else
        m.sources = SearchNewSources()
        SearchRenderResults()
    end if
    SearchLog("Preferencia de búsqueda de canales de TV actualizada para el perfil.")
end sub

sub SearchLoadRecents()
    m.recentSearches = []
    m.recentStart = 0
    reg = PraxiProfileSection()
    if reg = invalid then return
    count = Val(reg.Read("search_recent_count"))
    if count < 0 then count = 0
    if count > 8 then count = 8
    for i = 0 to count - 1
        term = reg.Read("search_recent_" + i.ToStr()).Trim()
        if term <> ""
            duplicate = false
            for each old in m.recentSearches
                if SearchNormalize(old) = SearchNormalize(term)
                    duplicate = true
                    exit for
                end if
            end for
            if not duplicate and m.recentSearches.Count() < 8 then m.recentSearches.Push(term)
        end if
    end for
    SearchLog("Búsquedas recientes cargadas del perfil activo: " + m.recentSearches.Count().ToStr())
end sub

sub SearchSaveRecents()
    reg = PraxiProfileSection()
    if reg = invalid
        SearchLog("No se guardaron búsquedas: no hay un perfil activo.")
        return
    end if
    oldCount = Val(reg.Read("search_recent_count"))
    if oldCount < 0 then oldCount = 0
    if oldCount > 8 then oldCount = 8
    count = m.recentSearches.Count()
    if count > 8 then count = 8
    for i = 0 to 7
        key = "search_recent_" + i.ToStr()
        if i < count
            reg.Write(key, m.recentSearches[i])
        else if i < oldCount
            reg.Delete(key)
        end if
    end for
    reg.Write("search_recent_count", count.ToStr())
    if not reg.Flush() then SearchLog("ERROR: no se pudieron guardar las búsquedas recientes del perfil.")
end sub

sub SearchAddRecent(term as String)
    clean = term.Trim()
    if clean = "" then return
    normalized = SearchNormalize(clean)
    if normalized = "" or normalized = m.lastSavedSearchNormalized then return
    m.lastSavedSearchNormalized = normalized
    updated = [clean]
    for each old in m.recentSearches
        if SearchNormalize(old) <> SearchNormalize(clean) and updated.Count() < 8 then updated.Push(old)
    end for
    m.recentSearches = updated
    m.recentIndex = 0
    m.recentStart = 0
    SearchSaveRecents()
    SearchRenderRecentPanel()
end sub

sub SearchClearRecents()
    m.recentSearches = []
    m.lastSavedSearchNormalized = ""
    m.recentIndex = 0
    m.recentStart = 0
    SearchSaveRecents()
    m.recentFocused = false
    SearchRenderRecentPanel()
    if m.keyboard <> invalid then m.keyboard.CallFunc("FocusA")
    SearchLog("Búsquedas recientes eliminadas del perfil activo")
end sub

sub SearchSelectRecent()
    if m.recentIndex < 0 or m.recentIndex >= m.recentSearches.Count() then return
    term = m.recentSearches[m.recentIndex]
    if SearchNormalize(term) = "" then return
    m.searchQuery = term
    m.keyboard.CallFunc("SetQuerySilent", term)
    SearchUpdateQueryLabel()
    SearchAddRecent(term)
    m.resultIndex = 0
    m.resultStart = 0
    m.activeCategory = 0
    SearchResetCategoryPositions()
    m.debounce.control = "stop"
    m.focusResultsWhenReady = true
    StartSearch(term)
    SearchFocusResults()
end sub

sub SearchRenderRecentPanel()
    if m.recentNodes = invalid or m.recentClear = invalid then return
    count = m.recentSearches.Count()
    if m.recentEmpty <> invalid then m.recentEmpty.visible = (count = 0)
    m.recentClear.visible = (count > 0)
    for idx = 0 to 7
        cell = m.recentNodes[idx]
        visible = (idx < count)
        cell.group.visible = visible
        if visible
            recentText = SearchSafeText(m.recentSearches[idx])
            if cell.label.text <> recentText then cell.label.text = recentText
            focused = (m.recentFocused and m.recentIndex = idx)
            cell.bg.visible = true
            if focused
                cell.bg.uri = "pkg:/images/ui/praxi_pill_focus.png"
                cell.clock.opacity = 1.0
                cell.label.color = "0x0D242AFF"
            else
                cell.bg.uri = "pkg:/images/ui/praxi_pill_idle.png"
                cell.clock.opacity = 0.72
                cell.label.color = "0xF8F5EEFF"
            end if
        else
            cell.bg.visible = false
        end if
    end for
    toggleFocused = (m.recentFocused and m.recentIndex = -1)
    if m.liveToggleBg <> invalid
        if toggleFocused
            m.liveToggleBg.uri = "pkg:/images/ui/praxi_pill_focus.png"
            m.liveToggleLabel.color = "0x0D242AFF"
        else
            m.liveToggleBg.uri = "pkg:/images/ui/praxi_pill_idle.png"
            m.liveToggleLabel.color = "0xF8F5EEFF"
        end if
    end if
    if m.liveToggleLabel <> invalid
        toggleText = "Buscar canales: Desactivado"
        if m.searchLiveEnabled then toggleText = "Buscar canales: Activado"
        m.liveToggleLabel.text = toggleText
    end if
    if m.searchHelp <> invalid and m.recentFocused
        if toggleFocused
            m.searchHelp.text = "OK : Activar/desactivar canales       ↑/↓ : Mover       Atrás : Teclado"
        else
            m.searchHelp.text = "OK : Buscar       ↑/↓ : Mover       Atrás : Teclado"
        end if
    end if
    clearFocused = (m.recentFocused and count > 0 and m.recentIndex = count)
    m.recentClearBg.visible = (count > 0)
    if clearFocused
        m.recentClearBg.uri = "pkg:/images/ui/praxi_pill_focus.png"
        m.recentClearIcon.opacity = 1.0
        m.recentClearLabel.color = "0x0D242AFF"
    else
        m.recentClearBg.uri = "pkg:/images/ui/praxi_pill_idle.png"
        m.recentClearIcon.opacity = 0.72
        m.recentClearLabel.color = "0xF8F5EEFF"
    end if
end sub

sub SearchAskClearRecents()
    if m.recentSearches.Count() = 0 or m.recentDialog <> invalid then return
    dialog = CreateObject("roSGNode", "Dialog")
    dialog.title = "Borrar búsquedas recientes"
    dialog.message = "¿Borrar búsquedas recientes?"
    dialog.buttons = ["Cancelar", "Borrar"]
    dialog.ObserveField("buttonSelected", "OnSearchRecentDialogButton")
    m.recentDialog = dialog
    m.top.GetScene().dialog = dialog
end sub

sub OnSearchRecentDialogButton(event as Object)
    if m.recentDialog = invalid then return
    selected = event.GetData()
    m.recentDialog = invalid
    m.top.GetScene().dialog = invalid
    if selected = 1
        SearchClearRecents()
    else
        m.recentFocused = true
        SearchRenderRecentPanel()
        m.top.SetFocus(true)
    end if
end sub

sub SearchCancelAll(cancelLive = false as Boolean)
    toDelete = []
    for each id in m.tasks
        task = m.tasks[id]
        if task <> invalid and (id <> "live" or cancelLive)
            if id <> "cartoon" then task.cancelRequested = true
            task.control = "STOP"
            toDelete.Push(id)
        end if
    end for
    for each id in toDelete
        m.tasks.Delete(id)
    end for
    if m.watchdog <> invalid then m.watchdog.control = "stop"
end sub

sub StartSearch(term as String)
    cleanTerm = term.Trim()
    if SearchNormalize(cleanTerm) = "" then return
    SearchCancelAll()
    m.searchPending = false
    m.searchGeneration = m.searchGeneration + 1
    generation = m.searchGeneration
    m.searchQuery = cleanTerm
    m.searchClock.Mark()
    m.sources = SearchNewSources()
    m.results = []
    m.resultSections = []
    m.activeCategory = 0
    m.resultIndex = 0
    m.resultStart = 0
    SearchShowResultsVeil()
    SearchStartHd("hdMovie", "movie", generation)
    SearchStartHd("hdSeries", "series", generation)
    SearchStartHd("anime", "series", generation)
    SearchStartCartoon(generation)
    if m.searchLiveEnabled
        SearchStartLive(generation)
    else
        m.sources.live.status = "done"
        m.sources.live.items = []
    end if
    m.watchdog.control = "start"
    SearchRenderResults()
    if not SearchIsLoading() then SearchBeginResultsVeilFade()
    SearchLog("Búsqueda " + m.searchGeneration.ToStr() + " iniciada: " + cleanTerm)
end sub

sub SearchStartHd(id as String, kind as String, generation as Integer)
    task = CreateObject("roSGNode", "HdCatalogTask")
    if task = invalid
        m.sources[id].status = "error"
        m.sources[id].reason = "No se pudo crear la tarea."
        return
    end if
    task.operation = "catalog"
    task.kind = kind
    task.provider = "all"
    if id = "anime"
        task.operation = "tmdb_discover"
        task.provider = "anime_jkanime"
    end if
    task.query = SearchNormalize(m.searchQuery)
    task.skip = 0
    task.providerStartIndex = 0
    task.requestId = generation.ToStr() + ":" + id
    task.cancelRequested = false
    m.tasks[id] = task
    m.sources[id].status = "loading"
    task.ObserveField("result", "OnHdSourceResult")
    task.control = "RUN"
end sub

sub SearchStartCartoon(generation as Integer)
    task = CreateObject("roSGNode", "LacartoonsTask")
    if task = invalid
        m.sources.cartoon.status = "error"
        m.sources.cartoon.reason = "No se pudo crear la tarea."
        return
    end if
    task.operation = "catalog"
    task.categoryFilter = "all"
    task.searchQuery = m.searchQuery
    m.tasks.cartoon = task
    m.sources.cartoon.status = "loading"
    task.ObserveField("result", "OnCartoonSourceResult")
    task.control = "RUN"
end sub

sub SearchStartLive(generation as Integer)
    if not m.searchLiveEnabled
        m.sources.live.status = "done"
        m.sources.live.items = []
        return
    end if
    if m.liveCatalogLoaded
        m.sources.live.status = "done"
        m.sources.live.items = m.liveCatalog
        return
    end if
    if m.tasks.DoesExist("live")
        m.sources.live.status = "loading"
        return
    end if
    task = CreateObject("roSGNode", "LiveLocalTask")
    if task = invalid
        m.sources.live.status = "error"
        m.sources.live.reason = "No se pudo crear la tarea."
        return
    end if
    task.sourceKey = "all"
    task.cancelRequested = false
    m.tasks.live = task
    m.sources.live.status = "loading"
    task.ObserveField("result", "OnLiveSearchSourceResult")
    task.control = "RUN"
end sub

function SearchIsCurrentTask(id as String, taskNode as Object) as Boolean
    current = m.tasks[id]
    if current = invalid or taskNode = invalid then return false
    return taskNode.isSameNode(current)
end function

sub OnHdSourceResult(event as Object)
    taskNode = event.GetRoSGNode()
    if taskNode = invalid then return
    for each id in ["hdMovie", "hdSeries", "anime"]
        if SearchIsCurrentTask(id, taskNode)
            res = event.GetData()
            items = []
            ok = false
            if res <> invalid and type(res.items) = "roArray"
                items = res.items
                ok = true
            end if
            SearchSourceFinished(id, ok, items, "")
            return
        end if
    end for
end sub

sub OnCartoonSourceResult(event as Object)
    taskNode = event.GetRoSGNode()
    if not SearchIsCurrentTask("cartoon", taskNode) then return
    res = event.GetData()
    items = []
    ok = false
    if res <> invalid and type(res.items) = "roArray"
        items = res.items
        ok = true
    end if
    SearchSourceFinished("cartoon", ok, items, "")
end sub

sub OnLiveSearchSourceResult(event as Object)
    taskNode = event.GetRoSGNode()
    if not SearchIsCurrentTask("live", taskNode) then return
    res = event.GetData()
    items = []
    ok = false
    reason = ""
    if res <> invalid and res.ok = true and type(res.channels) = "roArray"
        ok = true
        m.top.liveCatalog = res
        items = res.channels
        for each item in items
            if item <> invalid
                item["_isLiveHit"] = true
                item["_searchType"] = "Canal"
                item["_searchPoster"] = SearchSafeText(item.showIconUrl)
            end if
        end for
    else
        reason = "No se pudo cargar el catálogo de canales."
    end if
    SearchSourceFinished("live", ok, items, reason)
end sub

sub OnSearchWatchdog(event as Object)
    if event.GetData() <> true then return
    for each id in ["hdMovie", "hdSeries", "anime", "cartoon", "live"]
        if m.sources[id].status = "loading"
            SearchSourceFinished(id, false, [], "tiempo agotado")
        end if
    end for
end sub

sub SearchSourceFinished(id as String, ok as Boolean, items as Object, reason as String)
    if m.sources[id] = invalid or m.sources[id].status <> "loading" then return
    task = m.tasks[id]
    if task <> invalid
        if id <> "cartoon" then task.cancelRequested = true
        task.control = "STOP"
        m.tasks.Delete(id)
    end if
    tagged = []
    for each item in items
        if item <> invalid
            if id = "hdMovie" or id = "hdSeries" or id = "anime" then item["_searchHd"] = true
            if id = "live"
                item["_isLiveHit"] = true
                item["_searchType"] = "Canal"
            end if
            tagged.Push(item)
        end if
    end for
    if ok
        m.sources[id].status = "done"
    else
        m.sources[id].status = "error"
    end if
    m.sources[id].items = tagged
    m.sources[id].reason = reason
    if id = "live" and ok
        m.liveCatalog = tagged
        m.liveCatalogLoaded = true
    end if
    SearchRenderResults()
    if not SearchIsLoading()
        m.watchdog.control = "stop"
        SearchLog("Búsqueda " + m.searchGeneration.ToStr() + " finalizada en " + Int(m.searchClock.TotalMilliseconds()).ToStr() + " ms")
        SearchBeginResultsVeilFade()
        if m.focusResultsWhenReady
            m.focusResultsWhenReady = false
            SearchFocusResults()
        end if
    end if
end sub

function SearchIsLoading() as Boolean
    for each id in m.sources
        if m.sources[id].status = "loading" then return true
    end for
    return false
end function

function SearchNormalize(value as String) as String
    out = LCase(value)
    out = out.Replace("á","a").Replace("à","a").Replace("ä","a").Replace("â","a")
    out = out.Replace("é","e").Replace("è","e").Replace("ë","e").Replace("ê","e")
    out = out.Replace("í","i").Replace("ì","i").Replace("ï","i").Replace("î","i")
    out = out.Replace("ó","o").Replace("ò","o").Replace("ö","o").Replace("ô","o")
    out = out.Replace("ú","u").Replace("ù","u").Replace("ü","u").Replace("û","u")
    out = out.Replace("ñ","n")
    out = CreateObject("roRegex","[^a-z0-9 ]","").replaceAll(out," ")
    out = CreateObject("roRegex","\s+","").replaceAll(out," ").trim()
    return out
end function

function SearchCompactKey(value as String) as String
    return CreateObject("roRegex","[^a-z0-9]","").replaceAll(SearchNormalize(value),"")
end function

function SearchApproximateMatch(leftKey as String, rightKey as String) as Boolean
    if leftKey = "" or rightKey = "" then return false
    size = Len(leftKey)
    if size < 5 then return false
    limit = 1
    if size >= 9 then limit = 2
    if Abs(size - Len(rightKey)) > limit then return false
    return SearchDamerauDistance(leftKey,rightKey,limit) <= limit
end function

function SearchDamerauDistance(leftKey as String, rightKey as String, limit as Integer) as Integer
    lenLeft = Len(leftKey)
    lenRight = Len(rightKey)
    if lenLeft = 0 then return lenRight
    if lenRight = 0 then return lenLeft
    if Abs(lenLeft - lenRight) > limit then return limit + 1
    matrix = []
    firstRow = []
    for j = 0 to lenRight
        firstRow.Push(j)
    end for
    matrix.Push(firstRow)
    for i = 1 to lenLeft
        currentRow = [i]
        for j = 1 to lenRight
            cost = 0
            if Mid(leftKey,i,1) <> Mid(rightKey,j,1) then cost = 1
            deletion = matrix[i - 1][j] + 1
            insertion = currentRow[j - 1] + 1
            substitution = matrix[i - 1][j - 1] + cost
            best = deletion
            if insertion < best then best = insertion
            if substitution < best then best = substitution
            if i > 1 and j > 1
                if Mid(leftKey,i,1) = Mid(rightKey,j - 1,1) and Mid(leftKey,i - 1,1) = Mid(rightKey,j,1)
                    transposition = matrix[i - 2][j - 2] + 1
                    if transposition < best then best = transposition
                end if
            end if
            currentRow.Push(best)
        end for
        matrix.Push(currentRow)
    end for
    return matrix[lenLeft][lenRight]
end function

function SearchFuzzyWordsMatch(queryText as String, titleText as String) as Boolean
    queryWords = queryText.Split(" ")
    titleWords = titleText.Split(" ")
    queryKey = SearchCompactKey(queryText)
    if queryWords.Count() = 1
        for each word in titleWords
            if SearchApproximateMatch(queryKey,SearchCompactKey(word)) then return true
        end for
        return false
    end if
    if titleWords.Count() < queryWords.Count() then return false
    for start = 0 to titleWords.Count() - queryWords.Count()
        windowText = ""
        for offset = 0 to queryWords.Count() - 1
            if windowText <> "" then windowText += " "
            windowText += titleWords[start + offset]
        end for
        if SearchApproximateMatch(queryKey,SearchCompactKey(windowText)) then return true
    end for
    return false
end function

function SearchItemMatchRank(item as Dynamic, queryText as String) as Integer
    queryKey = SearchCompactKey(queryText)
    if queryKey = "" then return 0
    bestRank = 0
    candidates = [SearchItemTitle(item),SearchSafeText(item.originalTitle)]
    for each candidate in candidates
        candidateText = SearchNormalize(candidate)
        candidateKey = SearchCompactKey(candidateText)
        if candidateKey <> ""
            if Instr(1,candidateKey,queryKey) > 0
                if Left(candidateKey,Len(queryKey)) = queryKey then return 1
                if bestRank < 2 then bestRank = 2
            else if SearchFuzzyWordsMatch(queryText,candidateText)
                if bestRank < 3 then bestRank = 3
            end if
        end if
    end for
    return bestRank
end function

function SearchItemYear(item as Dynamic) as String
    year = SearchSafeText(item.year)
    if year = "" then year = SearchSafeText(item.releaseYear)
    return year
end function

function SearchItemTitle(item as Dynamic) as String
    if item = invalid then return "Sin título"
    value = SearchSafeText(item.cleanTitle)
    if value = "" then value = SearchSafeText(item.title)
    if value = "" then value = SearchSafeText(item.name)
    if value = "" then value = "Sin título"
    return value
end function

function SearchItemPoster(item as Dynamic) as String
    if item = invalid then return ""
    for each key in ["_searchPoster", "_historyPoster", "showIconUrl", "posterUrl", "showPosterUrl", "poster", "image", "background"]
        value = SearchSafeText(item[key])
        if Left(value, 2) = "//" then value = "https:" + value
        if Left(LCase(value), 4) = "http" or Left(value, 6) = "pkg:/"
            return value
        end if
    end for
    return ""
end function

function SearchSafeText(value as Dynamic) as String
    if value = invalid then return ""
    if GetInterface(value, "ifString") <> invalid then return value
    if GetInterface(value, "ifInt") <> invalid then return value.ToStr()
    return ""
end function

function SearchResultType(id as String) as String
    if id = "hdMovie" then return "Película"
    if id = "hdSeries" then return "Serie"
    if id = "anime" then return "Anime"
    if id = "cartoon" then return "Caricatura"
    if id = "live" then return "Canal"
    return "Contenido"
end function

function SearchCollectResults(categoryId as String) as Object
    out = []
    if categoryId = "live" and not m.searchLiveEnabled then return out
    startsWithQuery = []
    containsQuery = []
    approximateQuery = []
    seen = {}
    query = SearchNormalize(m.searchQuery)
    src = m.sources[categoryId]
    if src <> invalid and src.status = "done"
        for each item in src.items
            matchRank = SearchItemMatchRank(item,query)
            if query = "" then matchRank = 1
            if matchRank > 0
                itemType = SearchResultType(categoryId)
                item["_searchType"] = itemType
                item["_searchCategory"] = categoryId
                if categoryId = "live" then item["_isLiveHit"] = true
                title = SearchItemTitle(item)
                identity = SearchCompactKey(title)
                year = SearchItemYear(item)
                key = itemType + "|" + identity + "|" + year
                if identity <> "" and not seen.DoesExist(key)
                    seen[key] = true
                    if matchRank = 1
                        startsWithQuery.Push(item)
                    else if matchRank = 2
                        containsQuery.Push(item)
                    else
                        approximateQuery.Push(item)
                    end if
                end if
            end if
        end for
    end if
    for each item in startsWithQuery
        out.Push(item)
    end for
    for each item in containsQuery
        out.Push(item)
    end for
    for each item in approximateQuery
        out.Push(item)
    end for
    return out
end function

sub SearchRenderResults()
    if not m.built then return
    if m.resultTitle = invalid or m.resultStatus = invalid then return
    if m.searchQuery = ""
        m.results = []
        m.resultSections = []
        m.activeCategory = 0
    else if Len(SearchNormalize(m.searchQuery)) < 2
        m.results = []
        m.resultSections = []
        m.activeCategory = 0
    else
        SearchRefreshSections()
        if m.resultsFocused
            if not SearchIsLoading()
                if m.activeCategory < 0 or m.activeCategory >= m.resultSections.Count()
                    if not SearchSetFirstAvailableCategory() then m.activeCategory = 0
                else if m.resultSections[m.activeCategory].items.Count() = 0
                    if not SearchSetFirstAvailableCategory() then m.activeCategory = 0
                end if
            end if
        else
            if not SearchSetFirstAvailableCategory() then m.activeCategory = 0
        end if
        if m.activeCategory >= 0 and m.activeCategory < m.resultSections.Count()
            m.results = m.resultSections[m.activeCategory].items
        else
            m.results = []
        end if
    end if
    m.resultTitle.text = ""
    m.resultTitle.visible = false
    totalResults = SearchTotalResultCount()
    if m.searchQuery = ""
        m.resultStatus.text = "Escribe para buscar películas, series, anime y caricaturas."
        if m.searchLiveEnabled then m.resultStatus.text += " También puedes buscar canales."
        m.resultStatus.visible = true
    else if Len(SearchNormalize(m.searchQuery)) = 1
        m.resultStatus.text = "Escribe una segunda letra para buscar."
        m.resultStatus.visible = true
    else if m.searchPending and m.searchQuery <> ""
        m.resultStatus.text = "Preparando búsqueda…"
        m.resultStatus.visible = true
    else if m.searchQuery <> "" and totalResults = 0 and SearchIsLoading()
        m.resultStatus.text = "Buscando en películas, series, anime y caricaturas…"
        if m.searchLiveEnabled then m.resultStatus.text = "Buscando en películas, series, anime, caricaturas y canales…"
        m.resultStatus.visible = true
    else if m.searchQuery <> "" and totalResults = 0
        m.resultStatus.text = "No encontramos resultados. Prueba borrar algunas letras."
        m.resultStatus.visible = true
    else
        m.resultStatus.visible = false
    end if
    if m.resultsFocused then SearchScrollToActiveCategory()
    SearchRenderResultWindow()
    SearchRenderRecentPanel()
end sub

sub SearchRenderResultWindow()
    if m.resultRowNodes = invalid then return
    visibleSlot = 0
    for categoryIndex = 0 to 4
        if categoryIndex < m.resultSections.Count()
            rowItems = m.resultSections[categoryIndex].items
        else
            rowItems = []
        end if
        categoryId = m.categoryIds[categoryIndex]
        savedIndex = m.categoryResultIndices[categoryId]
        if savedIndex = invalid then savedIndex = 0
        if categoryIndex = m.activeCategory then savedIndex = m.resultIndex
        if savedIndex >= rowItems.Count() then savedIndex = rowItems.Count() - 1
        if savedIndex < 0 then savedIndex = 0
        maxStart = rowItems.Count() - 5
        if maxStart < 0 then maxStart = 0
        savedStart = m.categoryResultStarts[categoryId]
        if savedStart = invalid then savedStart = 0
        if categoryIndex = m.activeCategory then savedStart = savedIndex - 2
        if savedStart < 0 then savedStart = 0
        if savedStart > maxStart then savedStart = maxStart
        if categoryIndex = m.activeCategory
            m.resultIndex = savedIndex
            m.resultStart = savedStart
        end if
        m.categoryResultIndices[categoryId] = savedIndex
        m.categoryResultStarts[categoryId] = savedStart
        titleNode = m.resultRowTitles[categoryIndex]
        titleNode.text = m.categoryNames[categoryIndex]
        if rowItems.Count() > 0
            rowY = 602 + visibleSlot * 540
            titleNode.translation = [80, 562 + visibleSlot * 540]
            titleNode.visible = m.resultsFocused
            for slot = 0 to 4
                idx = savedStart + slot
                cell = m.resultRowNodes[categoryIndex][slot]
                cell.baseY = rowY
                cell.group.translation = [cell.baseX, rowY]
                if idx < rowItems.Count()
                    item = rowItems[idx]
                    signature = SearchItemTitle(item) + "|" + SearchItemPoster(item) + "|" + SearchSafeText(item._searchType)
                    if cell.signature <> signature
                        cell.name.text = SearchItemTitle(item)
                        cell.typeLabel.text = SearchSafeText(item._searchType)
                        cell.poster.uri = SearchItemPoster(item)
                        cell.signature = signature
                    end if
                    cell.group.visible = true
                    cell.poster.visible = true
                    cell.posterBg.visible = true
                    cell.liveLabel.visible = (item._isLiveHit = true)
                else
                    cell.group.visible = false
                    cell.ring.visible = false
                    cell.signature = ""
                end if
            end for
            visibleSlot = visibleSlot + 1
        else
            titleNode.visible = false
            for slot = 0 to 4
                cell = m.resultRowNodes[categoryIndex][slot]
                cell.group.visible = false
                cell.ring.visible = false
                cell.signature = ""
            end for
        end if
    end for
    SearchUpdateResultFocus()
    SearchUpdateResultArrows()
end sub

sub SearchUpdateResultFocus()
    focusedTarget = invalid
    for categoryIndex = 0 to 4
        for slot = 0 to 4
            cell = m.resultRowNodes[categoryIndex][slot]
            idx = m.categoryResultStarts[m.categoryIds[categoryIndex]] + slot
            focused = false
            if categoryIndex < m.resultSections.Count()
                focused = (m.resultsFocused and categoryIndex = m.activeCategory and idx = m.resultIndex and idx < m.resultSections[categoryIndex].items.Count())
            end if
            cell.ring.visible = false
            cell.group.scale = [1.0, 1.0]
            cell.group.translation = [cell.baseX, cell.baseY]
            if focused then focusedTarget = [cell.baseX, cell.baseY]
        end for
    end for
    if m.resultFocusRing = invalid then return
    if focusedTarget = invalid
        m.resultFocusRing.visible = false
        m.resultFocusTarget = invalid
    else
        m.resultFocusRing.visible = true
        changed = false
        if m.resultFocusTarget = invalid
            changed = true
        else if m.resultFocusTarget[0] <> focusedTarget[0] or m.resultFocusTarget[1] <> focusedTarget[1]
            changed = true
        end if
        if changed
            current = m.resultFocusRing.translation
            m.resultFocusAnimation.control = "stop"
            m.resultFocusInterpolator.keyValue = [[current[0], current[1]], focusedTarget]
            m.resultFocusTarget = focusedTarget
            m.resultFocusAnimation.control = "start"
        end if
    end if
end sub
sub SearchMoveResult(direction as Integer)
    nextIndex = m.resultIndex + direction
    if nextIndex < 0
        SearchReturnToKeyboard()
        return
    end if
    if nextIndex >= m.results.Count() then return
    m.resultIndex = nextIndex
    SearchRenderResultWindow()
end sub

sub SearchSelectResult()
    if m.resultIndex < 0 or m.resultIndex >= m.results.Count() then return
    item = m.results[m.resultIndex]
    if item._isRecent = true
        term = SearchSafeText(item.query)
        if Len(SearchNormalize(term)) >= 2
            m.searchQuery = term
            m.keyboard.CallFunc("SetQuerySilent", term)
            SearchUpdateQueryLabel()
            m.resultIndex = 0
            m.resultStart = 0
            m.activeCategory = 0
            SearchResetCategoryPositions()
            m.debounce.control = "stop"
            m.focusResultsWhenReady = true
            StartSearch(term)
            SearchFocusResults()
        end if
        return
    end if
    SearchAddRecent(m.searchQuery)
    m.top.selectedItem = item
end sub

function onKeyEvent(key as String, press as Boolean) as Boolean
    if not press or not m.top.visible then return false
    if key = "back"
        m.top.backPressed = true
        return true
    end if
    if m.recentFocused
        count = m.recentSearches.Count()
        if m.recentIndex = -1
            if key = "left" or key = "right"
                SearchReturnToKeyboard()
            else if key = "down"
                if count > 0
                    m.recentIndex = 0
                    m.recentColumn = 0
                    SearchRenderRecentPanel()
                else
                    SearchReturnToKeyboard()
                end if
            else if key = "OK" or key = "select"
                SearchToggleLivePreference()
            end if
            return true
        end if
        if key = "up"
            if m.recentIndex < 2
                m.recentIndex = -1
            else
                m.recentIndex = m.recentIndex - 2
                m.recentColumn = m.recentIndex mod 2
            end if
            SearchRenderRecentPanel()
            return true
        end if
        if key = "right"
            if m.recentIndex < count and (m.recentIndex mod 2) = 0
                candidate = m.recentIndex + 1
                if candidate < count
                    m.recentIndex = candidate
                    m.recentColumn = 1
                else
                    SearchReturnToKeyboard()
                end if
            else if m.recentIndex = count
                SearchReturnToKeyboard()
            else
                SearchReturnToKeyboard()
            end if
            SearchRenderRecentPanel()
            return true
        end if
        if key = "left"
            if m.recentIndex < count and (m.recentIndex mod 2) = 1
                m.recentIndex = m.recentIndex - 1
                m.recentColumn = 0
            end if
            SearchRenderRecentPanel()
            return true
        end if
        if key = "up"
            if m.recentIndex = count
                candidate = count - 1
                if m.recentColumn = 1 and count > 1 then candidate = count - 2
                if candidate >= 0 then m.recentIndex = candidate
            else if m.recentIndex >= 2
                m.recentIndex = m.recentIndex - 2
                m.recentColumn = m.recentIndex mod 2
            end if
            SearchRenderRecentPanel()
            return true
        end if
        if key = "down"
            if m.recentIndex < count
                if m.recentIndex + 2 < count
                    m.recentIndex = m.recentIndex + 2
                    m.recentColumn = m.recentIndex mod 2
                else
                    m.recentColumn = m.recentIndex mod 2
                    m.recentIndex = count
                end if
            end if
            SearchRenderRecentPanel()
            return true
        end if
        if key = "options" or key = "Backspace"
            if m.keyboard <> invalid then m.keyboard.CallFunc("DeleteLast")
            return true
        end if
        if key = "OK" or key = "select"
            if m.recentIndex = count
                SearchAskClearRecents()
            else
                SearchSelectRecent()
            end if
            return true
        end if
        return true
    end if
    if not m.resultsFocused then return false
    if key = "rewind" or key = "fastrewind"
        SearchReturnToKeyboard()
        return true
    end if
    if key = "options" or key = "Backspace"
        if m.keyboard <> invalid then m.keyboard.CallFunc("DeleteLast")
        return true
    end if
    if key = "up"
        if SearchVisibleCategorySlot(m.activeCategory) = 0
            SearchReturnToKeyboard()
        else
            SearchMoveCategory(-1)
        end if
        return true
    end if
    if key = "down"
        SearchMoveCategory(1)
        return true
    end if
    if key = "left"
        if m.resultIndex = 0
            SearchReturnToKeyboard()
        else
            SearchMoveResult(-1)
        end if
        return true
    end if
    if key = "right"
        SearchMoveResult(1)
        return true
    end if
    if key = "OK" or key = "select"
        SearchSelectResult()
        return true
    end if
    return true
end function
