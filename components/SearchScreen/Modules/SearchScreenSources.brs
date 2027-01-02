' Praxi SearchScreen - coordinación de consultas y proveedores.
' Comparte el contexto m del componente SearchScreen.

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
    task = CreateObject("roSGNode", "LiveSourceTask")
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
