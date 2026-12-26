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

sub SearchLog(message as String)
    m.top.logLine = message
end sub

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
