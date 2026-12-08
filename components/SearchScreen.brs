sub init()
    m.top.focusable = true
    m.view = m.top.CreateChild("Group")
    m.searchQuery = ""
    m.searchGeneration = 0
    m.searchCancelled = false
    m.searchDialog = invalid
    m.dialogText = ""
    m.dialogSubmitted = false
    m.dialogCanceled = false
    m.closing = false
    m.openPending = false
    m.focusSearch = true
    m.focusKind = ""
    m.focusIndex = 0
    m.rowStarts = { movie: 0, series: 0, anime: 0, cartoon: 0, history: 0 }
    m.visibleRows = []
    m.focusRings = []
    m.searchBoxRing = invalid
    m.tasks = {}
    m.sourceClock = {}
    m.searchClock = SearchNewClock()
    m.sources = SearchNewSources()
    m.watchdog = CreateObject("roSGNode", "Timer")
    m.watchdog.duration = 30
    m.watchdog.repeat = false
    m.watchdog.ObserveField("fire", "OnSearchWatchdog")
    m.top.AppendChild(m.watchdog)
    m.top.ObserveField("backendResult", "OnBackendResult")
end sub

sub Open()
    if m.searchDialog <> invalid
        m.openPending = true
        return
    end if
    m.openPending = false
    m.top.visible = true
    m.top.backPressed = false
    m.top.SetFocus(true)
    m.focusSearch = true
    SearchLog("Pantalla de busqueda abierta")
    RenderSearch()
    if m.searchQuery = "" then ShowSearchKeyboard()
end sub

sub Close()
    m.closing = true
    m.openPending = false
    m.searchGeneration = m.searchGeneration + 1
    SearchReset()
    m.visibleRows = []
    m.focusRings = []
    m.searchBoxRing = invalid
    if m.searchDialog <> invalid
        m.dialogCanceled = true
        m.searchDialog.close = true
    else
        m.closing = false
    end if
    m.top.backPressed = false
    m.top.visible = false
    m.top.SetFocus(false)
    m.view.RemoveChildren(m.view.GetChildren(-1, 0))
    SearchLog("Pantalla de busqueda cerrada")
end sub

sub ShowSearchKeyboard()
    if m.searchDialog <> invalid then return
    dlg = CreateObject("roSGNode", "KeyboardDialog")
    if dlg = invalid then return
    dlg.title = "Buscar en Praxi"
    dlg.buttons = ["Buscar", "Cancelar"]
    dlg.text = m.searchQuery
    m.dialogText = m.searchQuery
    m.dialogSubmitted = false
    m.dialogCanceled = false
    m.searchDialog = dlg
    dlg.ObserveField("text", "OnSearchDialogText")
    dlg.ObserveField("buttonSelected", "OnSearchDialogButton")
    dlg.ObserveField("wasClosed", "OnSearchDialogClosed")
    scene = m.top.GetScene()
    if scene <> invalid then scene.dialog = dlg
end sub

sub OnSearchDialogText(event as Object)
    m.dialogText = SearchSafeText(event.GetData())
end sub

sub OnSearchDialogButton(event as Object)
    if event.GetData() = 1
        m.dialogCanceled = true
    else
        m.dialogSubmitted = true
    end if
    if m.searchDialog <> invalid then m.searchDialog.close = true
end sub

sub OnSearchDialogClosed(event as Object)
    term = m.dialogText.Trim()
    submitted = m.dialogSubmitted and not m.dialogCanceled
    m.searchDialog = invalid
    if m.closing
        m.closing = false
        if m.openPending
            m.openPending = false
            Open()
        end if
        return
    end if
    m.top.SetFocus(true)
    if not submitted
        RenderSearch()
        return
    end if
    if term = ""
        SearchReset()
        RenderSearch()
        return
    end if
    StartSearch(term)
end sub

' ---------- Registro y estado de las fuentes ----------

sub SearchLog(message as String)
    m.top.logLine = message
end sub

function SearchNewClock() as Object
    clock = CreateObject("roTimespan")
    clock.Mark()
    return clock
end function

function SearchNewSources() as Object
    sources = {}
    for each id in ["hdMovie", "hdSeries", "anime", "cartoon", "backend", "history"]
        sources[id] = { status: "idle", items: [], ms: 0 }
    end for
    return sources
end function

sub SearchReset()
    SearchCancelAll()
    m.searchQuery = ""
    m.searchCancelled = false
    m.sources = SearchNewSources()
    m.focusSearch = true
    m.focusKind = ""
    m.focusIndex = 0
    m.rowStarts = { movie: 0, series: 0, anime: 0, cartoon: 0, history: 0 }
end sub

function SearchIsLoading() as Boolean
    for each key in m.sources
        if m.sources[key].status = "loading" then return true
    end for
    return false
end function

sub SearchCancelAll()
    for each key in m.tasks
        task = m.tasks[key]
        if task <> invalid
            if key <> "cartoon" then task.cancelRequested = true
            task.control = "STOP"
        end if
    end for
    m.tasks = {}
    m.watchdog.control = "stop"
    m.top.backendRequest = { generation: m.searchGeneration, term: "" }
end sub

sub StartSearch(term as String)
    cleanTerm = term.Trim()
    if cleanTerm = "" then return
    SearchCancelAll()
    m.searchGeneration = m.searchGeneration + 1
    m.searchQuery = cleanTerm
    m.searchCancelled = false
    m.focusSearch = false
    m.focusKind = ""
    m.focusIndex = 0
    m.rowStarts = { movie: 0, series: 0, anime: 0, cartoon: 0, history: 0 }
    m.sources = SearchNewSources()
    m.sourceClock = {}
    m.searchClock = SearchNewClock()
    SearchLog("Busqueda " + m.searchGeneration.ToStr() + " iniciada: " + cleanTerm)
    SearchStartHd("hdMovie", "movie")
    SearchStartHd("hdSeries", "series")
    SearchStartHd("anime", "series")
    SearchStartCartoon()
    SearchStartBackend()
    SearchStartHistory()
    m.watchdog.control = "start"
    RenderSearch()
end sub

sub SearchStartHd(id as String, kind as String)
    task = CreateObject("roSGNode", "HdCatalogTask")
    if task = invalid
        m.sources[id].status = "error"
        SearchLog("Busqueda " + m.searchGeneration.ToStr() + " · " + id + ": no se pudo crear la tarea")
        return
    end if
    task.operation = "catalog"
    task.kind = kind
    task.provider = "all"
    if id = "anime"
        task.operation = "tmdb_discover"
        task.provider = "anime_jkanime"
    end if
    task.query = m.searchQuery
    task.skip = 0
    task.providerStartIndex = 0
    task.requestId = m.searchGeneration.ToStr() + ":" + id
    task.cancelRequested = false
    m.tasks[id] = task
    m.sourceClock[id] = SearchNewClock()
    m.sources[id].status = "loading"
    task.ObserveField("result", "OnHdSourceResult")
    task.control = "RUN"
end sub

sub SearchStartCartoon()
    task = CreateObject("roSGNode", "LacartoonsTask")
    if task = invalid
        m.sources["cartoon"].status = "error"
        SearchLog("Busqueda " + m.searchGeneration.ToStr() + " · cartoon: no se pudo crear la tarea")
        return
    end if
    task.operation = "catalog"
    task.categoryFilter = "all"
    task.searchQuery = m.searchQuery
    m.tasks["cartoon"] = task
    m.sourceClock["cartoon"] = SearchNewClock()
    m.sources["cartoon"].status = "loading"
    task.ObserveField("result", "OnCartoonSourceResult")
    task.control = "RUN"
end sub

sub SearchStartBackend()
    m.sourceClock["backend"] = SearchNewClock()
    m.sources["backend"].status = "loading"
    m.top.backendRequest = { generation: m.searchGeneration, term: m.searchQuery }
end sub

sub SearchStartHistory()
    m.sourceClock["history"] = SearchNewClock()
    m.sources["history"].items = SearchHistoryMatches(m.searchQuery)
    m.sources["history"].status = "done"
    m.sources["history"].ms = m.sourceClock["history"].TotalMilliseconds()
    SearchLog("Busqueda " + m.searchGeneration.ToStr() + " · historial: " + m.sources["history"].items.Count().ToStr() + " resultados")
end sub

function SearchIsCurrentTask(id as String, taskNode as Object) as Boolean
    current = m.tasks[id]
    if current = invalid then return false
    return taskNode.isSameNode(current)
end function

sub OnHdSourceResult(event as Object)
    taskNode = event.GetRoSGNode()
    if taskNode = invalid then return
    for each id in ["hdMovie", "hdSeries", "anime"]
        if SearchIsCurrentTask(id, taskNode)
            res = event.GetData()
            ok = (res <> invalid and res.ok = true and type(res.items) = "roArray")
            items = []
            if ok then items = res.items
            SearchSourceFinished(id, ok, items, "")
            return
        end if
    end for
end sub

sub OnCartoonSourceResult(event as Object)
    taskNode = event.GetRoSGNode()
    if taskNode = invalid or not SearchIsCurrentTask("cartoon", taskNode) then return
    res = event.GetData()
    ok = (res <> invalid and res.ok = true and type(res.items) = "roArray")
    items = []
    if ok then items = res.items
    SearchSourceFinished("cartoon", ok, items, "")
end sub

sub OnBackendResult(event as Object)
    res = event.GetData()
    if res = invalid then return
    if res.generation <> m.searchGeneration then return
    items = []
    if type(res.items) = "roArray" then items = res.items
    SearchSourceFinished("backend", res.ok = true, items, "")
end sub

sub OnSearchWatchdog(event as Object)
    if event.GetData() <> true then return
    for each id in ["hdMovie", "hdSeries", "anime", "cartoon", "backend"]
        if m.sources[id].status = "loading" then SearchSourceFinished(id, false, [], "tiempo agotado")
    end for
    RenderSearch()
end sub

sub SearchSourceFinished(id as String, ok as Boolean, items as Object, reason as String)
    src = m.sources[id]
    if src = invalid or src.status <> "loading" then return
    task = m.tasks[id]
    if task <> invalid
        if id <> "cartoon" then task.cancelRequested = true
        task.control = "STOP"
        m.tasks.Delete(id)
    end if
    ms = 0
    clock = m.sourceClock[id]
    if clock <> invalid then ms = clock.TotalMilliseconds()
    tagged = []
    if type(items) = "roArray"
        for each it in items
            if id = "hdMovie" or id = "hdSeries" or id = "anime" then it["_searchHd"] = true
            tagged.Push(it)
        end for
    end if
    src.status = "done"
    detail = "ok"
    if not ok
        src.status = "error"
        detail = "error"
    end if
    if reason <> "" then detail = reason
    src.items = tagged
    src.ms = ms
    SearchLog("Busqueda " + m.searchGeneration.ToStr() + " · " + id + ": " + detail + ", " + tagged.Count().ToStr() + " resultados, " + Int(ms).ToStr() + " ms")
    if not SearchIsLoading()
        m.watchdog.control = "stop"
        SearchLog("Busqueda " + m.searchGeneration.ToStr() + " terminada en " + Int(m.searchClock.TotalMilliseconds()).ToStr() + " ms")
    end if
    RenderSearch()
end sub

' ---------- Filas por categoria ----------

function SearchRowDefs() as Object
    return [
        { kind: "movie", title: "Películas" },
        { kind: "series", title: "Series" },
        { kind: "anime", title: "Anime" },
        { kind: "cartoon", title: "Caricaturas" },
        { kind: "history", title: "Historial" }
    ]
end function

function SearchBackendOfKind(kind as String) as Object
    out = []
    for each it in m.sources["backend"].items
        if it["_searchKind"] = kind then out.Push(it)
    end for
    return out
end function

function SearchMergeItems(first as Object, second as Object) as Object
    out = []
    seen = {}
    for each part in [first, second]
        for each it in part
            key = LCase(SearchItemTitle(it))
            if not seen.DoesExist(key)
                seen[key] = true
                out.Push(it)
            end if
        end for
    end for
    return out
end function

function SearchRowItems(kind as String) as Object
    if kind = "movie" then return SearchMergeItems(m.sources["hdMovie"].items, SearchBackendOfKind("movie"))
    if kind = "series" then return SearchMergeItems(m.sources["hdSeries"].items, SearchBackendOfKind("series"))
    if kind = "anime" then return m.sources["anime"].items
    if kind = "cartoon" then return m.sources["cartoon"].items
    if kind = "history" then return m.sources["history"].items
    return []
end function

function SearchHistoryMatches(term as String) as Object
    out = []
    hist = m.top.historyItems
    if type(hist) <> "roArray" then return out
    q = LCase(term.Trim())
    for each it in hist
        if Instr(1, LCase(SearchItemTitle(it)), q) > 0 then out.Push(it)
    end for
    return out
end function

function SearchRows() as Object
    rows = []
    for each def in SearchRowDefs()
        items = SearchRowItems(def.kind)
        if items.Count() > 0 then rows.Push({ kind: def.kind, title: def.title, items: items })
    end for
    return rows
end function

sub RenderSearch()
    m.view.RemoveChildren(m.view.GetChildren(-1, 0))
    m.focusRings = []
    m.searchBoxRing = invalid
    bg = m.view.CreateChild("Poster")
    bg.uri = "pkg:/images/ui/app-background-calm.png"
    bg.width = 1920 : bg.height = 1080
    bg.loadDisplayMode = "scaleToFill"
    shade = m.view.CreateChild("Rectangle")
    shade.width = 1920 : shade.height = 1080
    shade.color = "0x0F2B2EE8"
    accent = m.view.CreateChild("Rectangle")
    accent.width = 1920 : accent.height = 5
    accent.color = "0x7FD1C7FF"

    title = m.view.CreateChild("Label")
    title.translation = [80, 42] : title.width = 1000 : title.height = 54
    title.text = "BUSCAR"
    title.font = SearchFont(40, true) : title.color = "0x7FD1C7FF"
    subtitle = m.view.CreateChild("Label")
    subtitle.translation = [80, 94] : subtitle.width = 1200 : subtitle.height = 32
    subtitle.text = "Películas  ·  Series  ·  Anime  ·  Caricaturas  ·  Historial"
    subtitle.font = SearchFont(22, false) : subtitle.color = "0xB9D3CEFF"

    m.searchBoxRing = m.view.CreateChild("Rectangle")
    m.searchBoxRing.translation = [74, 132] : m.searchBoxRing.width = 1772 : m.searchBoxRing.height = 84
    m.searchBoxRing.color = "0x7FD1C7FF"
    m.searchBoxRing.visible = false
    searchBg = m.view.CreateChild("Rectangle")
    searchBg.translation = [80, 138] : searchBg.width = 1760 : searchBg.height = 72
    searchBg.color = "0x173F42FF"
    searchText = m.view.CreateChild("Label")
    searchText.translation = [108, 138] : searchText.width = 1400 : searchText.height = 72
    searchText.font = SearchFont(27, true) : searchText.color = "0xF8F5EEFF"
    searchText.vertAlign = "center"
    if m.searchQuery = ""
        searchText.text = "Escribe el título que quieres encontrar"
        searchText.color = "0xB9D3CEFF"
    else
        searchText.text = m.searchQuery
    end if
    searchHint = m.view.CreateChild("Label")
    searchHint.translation = [1510, 138] : searchHint.width = 300 : searchHint.height = 72
    searchHint.text = "OK  ·  Editar búsqueda"
    searchHint.font = SearchFont(19, true) : searchHint.color = "0x7FD1C7FF"
    searchHint.horizAlign = "right" : searchHint.vertAlign = "center"

    m.visibleRows = SearchRows()
    if m.visibleRows.Count() = 0
        m.focusSearch = true
    else
        foundFocus = false
        for each row in m.visibleRows
            if row.kind = m.focusKind then foundFocus = true
        end for
        if not foundFocus then m.focusKind = m.visibleRows[0].kind
        m.focusSearch = false
        currentItems = SearchItemsForKind(m.focusKind)
        if m.focusIndex < 0 then m.focusIndex = 0
        if m.focusIndex >= currentItems.Count() then m.focusIndex = currentItems.Count() - 1
    end if

    if m.visibleRows.Count() = 0
        status = m.view.CreateChild("Label")
        status.translation = [120, 360] : status.width = 1680 : status.height = 100
        status.font = SearchFont(30, true) : status.color = "0xF8F5EEFF"
        status.horizAlign = "center" : status.vertAlign = "center"
        if m.searchQuery = ""
            status.text = "Busca películas, series, anime, caricaturas e historial desde un solo lugar."
        else if SearchIsLoading()
            status.text = "Buscando en todo el catálogo…"
        else
            status.text = "No se encontraron resultados para «" + m.searchQuery + "»."
        end if
    else
        if SearchIsLoading()
            pending = m.view.CreateChild("Label")
            pending.translation = [80, 216] : pending.width = 1200 : pending.height = 26
            pending.text = "Consultando las fuentes restantes…"
            pending.font = SearchFont(17, false) : pending.color = "0x9DB7A2FF"
        end if
        for rowIndex = 0 to m.visibleRows.Count() - 1
            row = m.visibleRows[rowIndex]
            rowY = 244 + rowIndex * 260
            heading = m.view.CreateChild("Label")
            heading.translation = [80, rowY] : heading.width = 700 : heading.height = 34
            heading.text = row.title
            heading.font = SearchFont(25, true) : heading.color = "0xF8F5EEFF"
            count = m.view.CreateChild("Label")
            count.translation = [750, rowY] : count.width = 240 : count.height = 34
            count.text = row.items.Count().ToStr() + " resultados"
            count.font = SearchFont(17, false) : count.color = "0x9DB7A2FF"
            startAt = m.rowStarts[row.kind]
            if startAt = invalid then startAt = 0
            if startAt < 0 then startAt = 0
            if startAt >= row.items.Count() then startAt = row.items.Count() - 1
            lastAt = startAt + 7
            if lastAt >= row.items.Count() then lastAt = row.items.Count() - 1
            for itemIndex = startAt to lastAt
                col = itemIndex - startAt
                card = m.view.CreateChild("Group")
                card.translation = [80 + col * 214, rowY + 42]
                ring = card.CreateChild("Rectangle")
                ring.translation = [-7, -7] : ring.width = 190 : ring.height = 254
                ring.color = "0x7FD1C7FF"
                ring.visible = false
                m.focusRings.Push({ kind: row.kind, index: itemIndex, node: ring })
                cardBg = card.CreateChild("Rectangle")
                cardBg.width = 176 : cardBg.height = 214
                cardBg.color = "0x173F42FF"
                poster = card.CreateChild("Poster")
                poster.translation = [4, 4] : poster.width = 168 : poster.height = 206
                poster.loadWidth = 168 : poster.loadHeight = 206
                poster.loadDisplayMode = "limitSize"
                poster.uri = SearchItemPoster(row.items[itemIndex])
                name = card.CreateChild("Label")
                name.translation = [0, 218] : name.width = 184 : name.height = 40
                name.text = SearchItemTitle(row.items[itemIndex])
                name.font = SearchFont(17, true) : name.color = "0xF8F5EEFF"
                name.maxLines = 2 : name.wrap = true
                name.ellipsisText = "..."
                name.vertAlign = "top"
            end for
        end for
    end if
    UpdateSearchFocus()
end sub

sub UpdateSearchFocus()
    if m.searchBoxRing <> invalid then m.searchBoxRing.visible = m.focusSearch
    for each entry in m.focusRings
        entry.node.visible = (not m.focusSearch and entry.kind = m.focusKind and entry.index = m.focusIndex)
    end for
end sub

function SearchItemsForKind(kind as String) as Object
    return SearchRowItems(kind)
end function

function SearchRowIndex(kind as String) as Integer
    for i = 0 to m.visibleRows.Count() - 1
        if m.visibleRows[i].kind = kind then return i
    end for
    return -1
end function

sub MoveSearchRow(direction as Integer)
    rowIndex = SearchRowIndex(m.focusKind)
    target = rowIndex + direction
    if target < 0
        m.focusSearch = true
        UpdateSearchFocus()
        return
    end if
    if target >= m.visibleRows.Count() then return
    m.focusKind = m.visibleRows[target].kind
    items = SearchItemsForKind(m.focusKind)
    if m.focusIndex >= items.Count() then m.focusIndex = items.Count() - 1
    if m.focusIndex < 0 then m.focusIndex = 0
    startAt = m.rowStarts[m.focusKind]
    if startAt = invalid then startAt = 0
    if m.focusIndex < startAt then m.rowStarts[m.focusKind] = m.focusIndex
    if m.focusIndex >= startAt + 8 then m.rowStarts[m.focusKind] = m.focusIndex - 7
    RenderSearch()
end sub

sub MoveSearchItem(direction as Integer)
    items = SearchItemsForKind(m.focusKind)
    if items.Count() = 0 then return
    nextIndex = m.focusIndex + direction
    if nextIndex < 0 or nextIndex >= items.Count() then return
    m.focusIndex = nextIndex
    startAt = m.rowStarts[m.focusKind]
    if startAt = invalid then startAt = 0
    if m.focusIndex < startAt
        m.rowStarts[m.focusKind] = m.focusIndex
        RenderSearch()
    else if m.focusIndex >= startAt + 8
        m.rowStarts[m.focusKind] = m.focusIndex - 7
        RenderSearch()
    else
        UpdateSearchFocus()
    end if
end sub

sub SelectSearchItem()
    items = SearchItemsForKind(m.focusKind)
    if m.focusIndex < 0 or m.focusIndex >= items.Count() then return
    m.top.selectedItem = items[m.focusIndex]
end sub

function onKeyEvent(key as String, press as Boolean) as Boolean
    if not press then return false
    if not m.top.visible then return false
    if m.searchDialog <> invalid then return false
    if key = "back"
        m.top.backPressed = true
        return true
    end if
    if key = "OK"
        if m.focusSearch
            ShowSearchKeyboard()
        else
            SelectSearchItem()
        end if
        return true
    end if
    if key = "up"
        if m.focusSearch then return true
        MoveSearchRow(-1)
        return true
    end if
    if key = "down"
        if m.focusSearch
            if m.visibleRows.Count() > 0
                m.focusSearch = false
                m.focusKind = m.visibleRows[0].kind
                m.focusIndex = 0
                UpdateSearchFocus()
            end if
        else
            MoveSearchRow(1)
        end if
        return true
    end if
    if key = "left"
        if not m.focusSearch then MoveSearchItem(-1)
        return true
    end if
    if key = "right"
        if not m.focusSearch then MoveSearchItem(1)
        return true
    end if
    return true
end function

function SearchItemTitle(item as Dynamic) as String
    if item = invalid then return "Sin título"
    value = SearchSafeText(item.name)
    if value = "" then value = SearchSafeText(item.title)
    if value = "" then value = SearchSafeText(item.cleanTitle)
    if value = "" then value = "Sin título"
    return value
end function

function SearchItemPoster(item as Dynamic) as String
    if item = invalid then return ""
    for each key in ["_searchPoster", "_historyPoster", "posterUrl", "showPosterUrl", "poster", "image", "background"]
        value = SearchSafeText(item[key])
        if Left(value, 2) = "//" then value = "https:" + value
        if value <> "" then return value
    end for
    return ""
end function

function SearchSafeText(value as Dynamic) as String
    if value = invalid then return ""
    if GetInterface(value, "ifString") <> invalid then return value
    if GetInterface(value, "ifInt") <> invalid then return value.ToStr()
    return ""
end function

function SearchFont(size as Integer, bold as Boolean) as Object
    font = CreateObject("roSGNode", "Font")
    font.uri = "font:SystemFontFile"
    if bold then font.uri = "font:BoldSystemFontFile"
    font.size = size
    return font
end function
