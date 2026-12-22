sub init()
    m.top.focusable = true
    m.view = invalid
    m.keyboard = invalid
    m.built = false
    m.searchQuery = ""
    m.liveCatalog = []
    m.liveCatalogLoaded = false
    m.searchPending = false
    m.searchGeneration = 0
    m.searchCancelled = false
    m.resultsFocused = false
    m.focusResultsWhenReady = false
    m.selectingRecent = false
    m.resultIndex = 0
    m.resultStart = 0
    m.results = []
    m.recentSearches = []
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
end sub

sub Open()
    if not m.built then SearchBuildStage()
    m.top.visible = true
    m.top.backPressed = false
    m.resultsFocused = false
    m.focusResultsWhenReady = false
    m.searchQuery = ""
    m.searchPending = false
    m.sources = SearchNewSources()
    m.results = []
    m.resultIndex = 0
    m.resultStart = 0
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
    m.debounce.control = "stop"
    m.searchPending = false
    SearchCancelAll(true)
    for each id in m.sources
        if m.sources[id].status = "loading" then m.sources[id].status = "idle"
    end for
    if m.keyboard <> invalid
        m.keyboard.CallFunc("StopFocusAnimation")
        m.keyboard.SetFocus(false)
    end if
    m.top.SetFocus(false)
    SearchLog("Búsqueda suspendida; tareas y temporizadores detenidos")
end sub

sub Resume()
    m.top.visible = true
    if m.keyboard <> invalid then m.keyboard.visible = true
    if m.resultsFocused
        m.top.SetFocus(true)
    else if m.keyboard <> invalid
        m.keyboard.CallFunc("FocusLast")
    end if
    SearchRenderResults()
    SearchLog("Búsqueda reanudada")
end sub

sub Close()
    m.debounce.control = "stop"
    SearchCancelAll(true)
    m.debounce.control = "stop"
    m.searchGeneration = m.searchGeneration + 1
    m.searchQuery = ""
    m.recentSearches = []
    m.liveCatalog = []
    m.liveCatalogLoaded = false
    m.top.liveCatalog = invalid
    m.results = []
    m.resultsFocused = false
    if m.keyboard <> invalid
        m.keyboard.CallFunc("StopFocusAnimation")
        m.keyboard.SetFocus(false)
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

    logo = m.view.CreateChild("Poster")
    logo.translation = [80, 38]
    logo.width = 190
    logo.height = 76
    logo.uri = "pkg:/images/praxi_logo.png"
    logo.loadDisplayMode = "scaleToFit"

    title = m.view.CreateChild("Label")
    title.translation = [290, 46]
    title.width = 700
    title.height = 62
    title.text = "Búsqueda"
    title.font = SearchFont(42, true)
    title.color = "0x7FD1C7FF"
    title.vertAlign = "center"

    fieldRing = m.view.CreateChild("Rectangle")
    fieldRing.translation = [74, 146]
    fieldRing.width = 1772
    fieldRing.height = 88
    fieldRing.color = "0x7FD1C7FF"
    fieldBg = m.view.CreateChild("Rectangle")
    fieldBg.translation = [80, 152]
    fieldBg.width = 1760
    fieldBg.height = 76
    fieldBg.color = "0x173F42FF"

    searchIcon = m.view.CreateChild("Label")
    searchIcon.translation = [108, 152]
    searchIcon.width = 58
    searchIcon.height = 76
    searchIcon.text = "⌕"
    searchIcon.font = SearchFont(52, false)
    searchIcon.color = "0xF8F5EEFF"
    searchIcon.vertAlign = "center"
    m.searchText = m.view.CreateChild("Label")
    m.searchText.translation = [178, 152]
    m.searchText.width = 1600
    m.searchText.height = 76
    m.searchText.font = SearchFont(34, false)
    m.searchText.color = "0xF8F5EEFF"
    m.searchText.vertAlign = "center"

    resultPanel = m.view.CreateChild("Rectangle")
    resultPanel.translation = [1020, 286]
    resultPanel.width = 820
    resultPanel.height = 610
    resultPanel.color = "0x173F42E6"
    panelAccent = m.view.CreateChild("Rectangle")
    panelAccent.translation = [1020, 286]
    panelAccent.width = 820
    panelAccent.height = 5
    panelAccent.color = "0x3E9C93FF"

    m.resultTitle = m.view.CreateChild("Label")
    m.resultTitle.translation = [1060, 310]
    m.resultTitle.width = 740
    m.resultTitle.height = 42
    m.resultTitle.text = "RESULTADOS"
    m.resultTitle.font = SearchFont(26, true)
    m.resultTitle.color = "0x7FD1C7FF"

    m.resultStatus = m.view.CreateChild("Label")
    m.resultStatus.translation = [1070, 420]
    m.resultStatus.width = 720
    m.resultStatus.height = 140
    m.resultStatus.font = SearchFont(26, false)
    m.resultStatus.color = "0xB9D3CEFF"
    m.resultStatus.horizAlign = "center"
    m.resultStatus.vertAlign = "center"
    m.resultStatus.wrap = true

    m.resultNodes = []
    for i = 0 to 1
        g = m.view.CreateChild("Group")
        g.translation = [1090 + i * 360, 390]
        ring = g.CreateChild("Rectangle")
        ring.translation = [-6, -6]
        ring.width = 294
        ring.height = 416
        ring.color = "0xA6FFF2FF"
        ring.visible = false
        posterBg = g.CreateChild("Rectangle")
        posterBg.width = 282
        posterBg.height = 350
        posterBg.color = "0x25595DFF"
        poster = g.CreateChild("Poster")
        poster.width = 282
        poster.height = 350
        poster.loadWidth = 282
        poster.loadHeight = 350
        poster.loadDisplayMode = "limitSize"
        name = g.CreateChild("Label")
        name.translation = [0, 350]
        name.width = 282
        name.height = 30
        name.font = SearchFont(26, true)
        name.color = "0xF8F5EEFF"
        name.maxLines = 1
        name.wrap = false
        name.ellipsisText = "…"
        name.horizAlign = "left"
        typeLabel = g.CreateChild("Label")
        typeLabel.translation = [0, 380]
        typeLabel.width = 190
        typeLabel.height = 24
        typeLabel.font = SearchFont(19, false)
        typeLabel.color = "0xB9D3CEFF"
        liveLabel = g.CreateChild("Label")
        liveLabel.translation = [188, 380]
        liveLabel.width = 94
        liveLabel.height = 24
        liveLabel.font = SearchFont(17, true)
        liveLabel.color = "0xF2A38CFF"
        liveLabel.horizAlign = "right"
        liveLabel.text = "EN VIVO"
        liveLabel.visible = false
        g.visible = false
        m.resultNodes.Push({ group: g, ring: ring, posterBg: posterBg, poster: poster, name: name, typeLabel: typeLabel, liveLabel: liveLabel })
    end for

    help = m.view.CreateChild("Label")
    help.translation = [80, 956]
    help.width = 1760
    help.height = 42
    help.translation = [210, 956]
    help.width = 1180
    help.text = ">> : Resultados       << : Teclado       Atrás : Salir"
    help.font = SearchFont(24, false)
    help.color = "0x8FB0ABFF"
    help.horizAlign = "center"
    help.vertAlign = "center"
    star = m.view.CreateChild("Poster")
    star.translation = [1450, 962]
    star.width = 28
    star.height = 28
    star.uri = "pkg:/images/profiles/legend_asterisk.png"
    deleteHint = m.view.CreateChild("Label")
    deleteHint.translation = [1488, 956]
    deleteHint.width = 260
    deleteHint.height = 42
    deleteHint.text = ": Borrar"
    deleteHint.font = SearchFont(24, false)
    deleteHint.color = "0x8FB0ABFF"
    deleteHint.vertAlign = "center"

    m.keyboard = CreateObject("roSGNode", "SearchKeyboard")
    if m.keyboard <> invalid
        m.keyboard.translation = [80, 286]
        m.keyboard.visible = true
        m.top.AppendChild(m.keyboard)
        m.keyboard.ObserveField("query", "OnSearchKeyboardQuery")
        m.keyboard.ObserveField("submitRequested", "OnSearchKeyboardSubmit")
        m.keyboard.ObserveField("clearRequested", "OnSearchKeyboardClear")
        m.keyboard.ObserveField("focusResultsRequested", "OnSearchKeyboardFocusResults")
    end if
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
    liveStatus = "idle"
    liveItems = []
    if m.liveCatalogLoaded
        liveStatus = "done"
        liveItems = m.liveCatalog
    else if m.tasks.DoesExist("live")
        liveStatus = "loading"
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
    if m.selectingRecent
        m.focusResultsWhenReady = true
        m.selectingRecent = false
    else
        m.focusResultsWhenReady = false
    end if
    m.debounce.control = "stop"
    SearchCancelAll()
    m.searchGeneration = m.searchGeneration + 1
    m.sources = SearchNewSources()
    m.results = []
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
    SearchUpdateQueryLabel()
    SearchRenderResults()
    SearchLog("Búsqueda limpiada; se muestran las búsquedas recientes de esta sesión")
end sub

sub OnSearchKeyboardSubmit(event as Object)
    if event.GetData() <> true then return
    m.keyboard.submitRequested = false
    m.debounce.control = "stop"
    term = m.searchQuery.Trim()
    if Len(SearchNormalize(term)) < 2
        m.resultStatus.text = "Escribe al menos dos letras para buscar."
        m.resultStatus.visible = true
        return
    end if
    SearchAddRecent(term)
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
    m.resultsFocused = true
    if m.keyboard <> invalid
        m.keyboard.CallFunc("StopFocusAnimation")
        m.keyboard.SetFocus(false)
    end if
    m.top.SetFocus(true)
    SearchRenderResults()
end sub

sub SearchReturnToKeyboard()
    m.focusResultsWhenReady = false
    m.resultsFocused = false
    m.top.SetFocus(false)
    if m.keyboard <> invalid then m.keyboard.CallFunc("FocusLast")
    SearchRenderResults()
end sub

sub OnSearchDebounce(event as Object)
    if event.GetData() <> true then return
    if Len(SearchNormalize(m.searchQuery)) >= 2 then StartSearch(m.searchQuery)
end sub

sub SearchUpdateQueryLabel()
    if m.searchText = invalid then return
    m.searchText.text = m.searchQuery + "|"
end sub

sub SearchAddRecent(term as String)
    clean = term.Trim()
    if clean = "" then return
    updated = [clean]
    for each old in m.recentSearches
        if SearchNormalize(old) <> SearchNormalize(clean) and updated.Count() < 8 then updated.Push(old)
    end for
    m.recentSearches = updated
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
    if Len(SearchNormalize(cleanTerm)) < 2 then return
    SearchCancelAll()
    m.searchPending = false
    m.searchGeneration = m.searchGeneration + 1
    generation = m.searchGeneration
    m.searchQuery = cleanTerm
    m.searchClock.Mark()
    m.sources = SearchNewSources()
    m.results = []
    m.resultIndex = 0
    m.resultStart = 0
    SearchStartHd("hdMovie", "movie", generation)
    SearchStartHd("hdSeries", "series", generation)
    SearchStartHd("anime", "series", generation)
    SearchStartCartoon(generation)
    SearchStartLive(generation)
    m.watchdog.control = "start"
    SearchRenderResults()
    SearchLog("Búsqueda " + generation.ToStr() + " iniciada: " + cleanTerm)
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
    return out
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
    if id = "live" then return "Canal"
    return "Serie"
end function

function SearchCollectResults() as Object
    out = []
    startsWithQuery = []
    containsQuery = []
    seen = {}
    query = SearchNormalize(m.searchQuery)
    ids = ["hdMovie", "hdSeries", "anime", "cartoon", "live"]
    for each id in ids
        src = m.sources[id]
        if src <> invalid and src.status = "done"
            for each item in src.items
                title = SearchNormalize(SearchItemTitle(item))
                if query = "" or Instr(1, title, query) > 0
                    itemType = SearchResultType(id)
                    item["_searchType"] = itemType
                    if id = "live" then item["_isLiveHit"] = true
                    key = itemType + "|" + title
                    if not seen.DoesExist(key)
                        seen[key] = true
                        if Left(title, Len(query)) = query
                            startsWithQuery.Push(item)
                        else
                            containsQuery.Push(item)
                        end if
                    end if
                end if
            end for
        end if
    end for
    for each item in startsWithQuery
        out.Push(item)
    end for
    for each item in containsQuery
        out.Push(item)
    end for
    return out
end function

sub SearchRenderResults()
    if not m.built then return
    if m.resultTitle = invalid or m.resultStatus = invalid then return
    if m.searchQuery = ""
        m.resultTitle.text = "BÚSQUEDAS RECIENTES"
        m.results = []
        for each term in m.recentSearches
            m.results.Push({ _isRecent: true, query: term, cleanTitle: term, _searchType: "Búsqueda reciente" })
        end for
    else if Len(SearchNormalize(m.searchQuery)) < 2
        m.resultTitle.text = "RESULTADOS"
        m.results = []
    else
        m.resultTitle.text = "RESULTADOS"
        m.results = SearchCollectResults()
    end if

    if m.resultIndex >= m.results.Count() then m.resultIndex = m.results.Count() - 1
    if m.resultIndex < 0 then m.resultIndex = 0
    m.resultStart = Int(m.resultIndex / 2) * 2

    if m.searchQuery = "" and m.results.Count() = 0
        m.resultStatus.text = "Tus búsquedas recientes aparecerán aquí."
        m.resultStatus.visible = true
    else if Len(SearchNormalize(m.searchQuery)) = 1
        m.resultStatus.text = "Escribe una segunda letra para buscar."
        m.resultStatus.visible = true
    else if m.searchPending and m.searchQuery <> ""
        m.resultStatus.text = "Preparando búsqueda…"
        m.resultStatus.visible = true
    else if m.searchQuery <> "" and m.results.Count() = 0 and SearchIsLoading()
        m.resultStatus.text = "Buscando en películas, series, anime, caricaturas y canales…"
        m.resultStatus.visible = true
    else if m.searchQuery <> "" and m.results.Count() = 0
        m.resultStatus.text = "No encontramos resultados. Prueba borrar algunas letras."
        m.resultStatus.visible = true
    else
        m.resultStatus.visible = false
    end if

    for slot = 0 to 1
        idx = m.resultStart + slot
        cell = m.resultNodes[slot]
        if idx < m.results.Count()
            item = m.results[idx]
            cell.group.visible = true
            cell.name.text = SearchItemTitle(item)
            cell.typeLabel.text = SearchSafeText(item._searchType)
            if item._isRecent = true
                cell.poster.visible = false
                cell.posterBg.visible = false
                cell.name.text = SearchSafeText(item.query)
                cell.typeLabel.text = "Búsqueda reciente"
                cell.liveLabel.visible = false
            else
                cell.poster.visible = true
                cell.posterBg.visible = true
                cell.poster.uri = SearchItemPoster(item)
                cell.liveLabel.visible = (item._isLiveHit = true)
            end if
        else
            cell.group.visible = false
            cell.ring.visible = false
        end if
    end for
    SearchUpdateResultFocus()
end sub

sub SearchUpdateResultFocus()
    for slot = 0 to 1
        cell = m.resultNodes[slot]
        idx = m.resultStart + slot
        focused = (m.resultsFocused and idx = m.resultIndex and idx < m.results.Count())
        cell.ring.visible = focused
        if focused
            cell.group.scale = [1.0, 1.0]
            cell.group.translation = [1090 + slot * 360, 390]
        else
            cell.group.scale = [1.0, 1.0]
            cell.group.translation = [1090 + slot * 360, 390]
        end if
    end for
end sub

sub SearchMoveResult(direction as Integer)
    nextIndex = m.resultIndex + direction
    if nextIndex < 0
        SearchReturnToKeyboard()
        return
    end if
    if nextIndex >= m.results.Count() then return
    m.resultIndex = nextIndex
    SearchRenderResults()
end sub

sub SearchSelectResult()
    if m.resultIndex < 0 or m.resultIndex >= m.results.Count() then return
    item = m.results[m.resultIndex]
    if item._isRecent = true
        term = SearchSafeText(item.query)
        m.selectingRecent = true
        m.keyboard.CallFunc("SetQuery", term)
        SearchAddRecent(term)
        SearchFocusResults()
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
    if not m.resultsFocused then return false
    if key = "rewind" or key = "fastrewind"
        SearchReturnToKeyboard()
        return true
    end if
    if key = "left"
        if (m.resultIndex mod 2) = 0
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
    if key = "down"
        SearchMoveResult(2)
        return true
    end if
    if key = "up"
        SearchMoveResult(-2)
        return true
    end if
    if key = "OK" or key = "select"
        SearchSelectResult()
        return true
    end if
    return false
end function
