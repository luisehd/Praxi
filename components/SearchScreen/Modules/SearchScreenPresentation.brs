' Módulo de construcción y presentación de SearchScreen. Comparte el contexto m del componente.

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

sub SearchResetCategoryPositions()
    m.categoryResultIndices = {}
    m.categoryResultStarts = {}
    for each categoryId in m.categoryIds
        m.categoryResultIndices[categoryId] = 0
        m.categoryResultStarts[categoryId] = 0
    end for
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
