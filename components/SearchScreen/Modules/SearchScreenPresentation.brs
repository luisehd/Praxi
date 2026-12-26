' Módulo de construcción y presentación de SearchScreen. Comparte el contexto m del componente.

sub SearchBuildStage()
    SearchBuildHeader()
    SearchBuildRecentPanel()
    SearchBuildResultsViewport()
    SearchBuildResultRows()
    SearchBuildResultsVeil()
    SearchBuildFooter()
    SearchBuildKeyboard()
    SearchBuildBrandHeader()
    m.built = true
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
