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
    m.rowStarts = { movie: 0, series: 0, anime: 0, cartoon: 0 }
    m.fontCache = {}
    m.stageReady = false
    m.stageStarted = false
    m.stageOpenPending = false
    m.stageRowIndex = 0
    m.stageCardIndex = 0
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
    m.stageTimer = CreateObject("roSGNode", "Timer")
    m.stageTimer.duration = 0.03
    m.stageTimer.repeat = true
    m.stageTimer.ObserveField("fire", "OnSearchStageBuild")
    m.top.AppendChild(m.stageTimer)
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
    if not m.stageReady
        m.stageOpenPending = true
        if not m.stageStarted
            SearchLog("Preparacion visual: inicio")
            SearchBuildStage()
            m.stageStarted = true
            SearchLog("Preparacion visual: estructura creada; tarjetas pendientes")
        end if
        m.rowsGroup.visible = false
        m.hintLabel.visible = true
        m.hintLabel.text = "Busca películas, series, anime y caricaturas desde un solo lugar."
        m.searchBoxRing.visible = true
        m.searchText.text = "Escribe el título que quieres encontrar"
        m.searchText.color = "0xB9D3CEFF"
        m.stageTimer.control = "start"
        SearchLog("Temporizador de tarjetas iniciado; teclado disponible")
        ShowSearchKeyboard()
        return
    end if
    CompleteSearchOpen()
end sub

sub CompleteSearchOpen()
    if not m.top.visible then return
    m.stageOpenPending = false
    SearchLog("Preparacion visual: completa")
    RenderSearch()
    if m.searchQuery = "" and m.searchDialog = invalid then ShowSearchKeyboard()
end sub

sub OnSearchStageBuild(event as Object)
    if event.GetData() <> true then return
    if not m.top.visible
        m.stageTimer.control = "stop"
        return
    end if
    kinds = SearchRowKinds()
    if m.stageRowIndex >= kinds.Count()
        m.stageTimer.control = "stop"
        m.stageReady = true
        SearchLog("Preparacion visual: 20/20 tarjetas; temporizador detenido")
        if m.stageOpenPending then CompleteSearchOpen()
        return
    end if
    kind = kinds[m.stageRowIndex]
    SearchBuildCard(kind, m.stageCardIndex)
    m.stageCardIndex = m.stageCardIndex + 1
    builtCount = m.stageRowIndex * 5 + m.stageCardIndex
    if builtCount = 1 or builtCount = 5 or builtCount = 10 or builtCount = 15
        SearchLog("Preparacion visual: " + builtCount.ToStr() + "/20 tarjetas")
    end if
    if m.stageCardIndex >= 5
        m.stageCardIndex = 0
        m.stageRowIndex = m.stageRowIndex + 1
    end if
    if m.stageRowIndex >= kinds.Count()
        m.stageTimer.control = "stop"
        m.stageReady = true
        SearchLog("Preparacion visual: 20/20 tarjetas; temporizador detenido")
        if m.stageOpenPending then CompleteSearchOpen()
    end if
end sub

sub Close()
    m.closing = true
    m.openPending = false
    m.stageOpenPending = false
    m.stageTimer.control = "stop"
    m.searchGeneration = m.searchGeneration + 1
    SearchReset()
    if m.searchDialog <> invalid
        m.dialogCanceled = true
        m.searchDialog.close = true
    else
        m.closing = false
    end if
    m.top.backPressed = false
    m.top.visible = false
    m.top.SetFocus(false)
    SearchLog("Pantalla de busqueda cerrada")
end sub

sub ShowSearchKeyboard()
    if m.searchDialog <> invalid then return
    dlg = CreateObject("roSGNode", "PraxiKeyboard")
    if dlg = invalid
        SearchLog("Teclado: no se pudo crear PraxiKeyboard")
        return
    end if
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
    if scene = invalid
        m.searchDialog = invalid
        SearchLog("Teclado: no se pudo obtener Scene")
        return
    end if
    dlg.callFunc("Open", scene.focusedChild)
    scene.dialog = dlg
    SearchLog("Teclado: abierto y foco transferido")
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
    SearchLog("Teclado: cerrado")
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
    for each id in ["hdMovie", "hdSeries", "anime", "cartoon"]
        sources[id] = { status: "idle", items: [], ms: 0, reason: "" }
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
    m.rowStarts = { movie: 0, series: 0, anime: 0, cartoon: 0 }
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
    m.rowStarts = { movie: 0, series: 0, anime: 0, cartoon: 0 }
    m.sources = SearchNewSources()
    m.sourceClock = {}
    m.searchClock = SearchNewClock()
    SearchLog("Busqueda " + m.searchGeneration.ToStr() + " iniciada")
    SearchStartHd("hdMovie", "movie")
    SearchStartHd("hdSeries", "series")
    SearchStartHd("anime", "series")
    SearchStartCartoon()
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


sub OnSearchWatchdog(event as Object)
    if event.GetData() <> true then return
    for each id in ["hdMovie", "hdSeries", "anime", "cartoon"]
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
    src.reason = reason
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
        { kind: "cartoon", title: "Caricaturas" }
    ]
end function



function SearchRowItems(kind as String) as Object
    if kind = "movie" then return m.sources["hdMovie"].items
    if kind = "series" then return m.sources["hdSeries"].items
    if kind = "anime" then return m.sources["anime"].items
    if kind = "cartoon" then return m.sources["cartoon"].items
    return []
end function

' ---------- Interfaz persistente: los nodos se crean una vez y las tarjetas se reciclan ----------
sub SearchBuildStage()
    base = m.view.CreateChild("Rectangle")
    base.width = 1920 : base.height = 1080
    base.color = "0x07101FFF"
    m.bg = m.view.CreateChild("Rectangle")
    m.bg.width = 1920 : m.bg.height = 1080
    m.bg.color = "0x0D242AFF"
    shade = m.view.CreateChild("Rectangle")
    shade.width = 1920 : shade.height = 1080
    shade.color = "0x0D242AE8"
    accent = m.view.CreateChild("Rectangle")
    accent.width = 1920 : accent.height = 5
    accent.color = "0x7FD1C7FF"

    title = m.view.CreateChild("Label")
    title.translation = [80, 42] : title.width = 1000 : title.height = 54
    title.text = "BUSCAR"
    title.font = SearchFont(40, true) : title.color = "0x7FD1C7FF"
    subtitle = m.view.CreateChild("Label")
    subtitle.translation = [80, 94] : subtitle.width = 1200 : subtitle.height = 32
    subtitle.text = "Películas  ·  Series  ·  Anime  ·  Caricaturas"
    subtitle.font = SearchFont(22, false) : subtitle.color = "0xB9D3CEFF"

    m.searchBoxRing = m.view.CreateChild("Rectangle")
    m.searchBoxRing.translation = [74, 132] : m.searchBoxRing.width = 1772 : m.searchBoxRing.height = 84
    m.searchBoxRing.color = "0x7FD1C7FF"
    m.searchBoxRing.visible = false
    searchBg = m.view.CreateChild("Rectangle")
    searchBg.translation = [80, 138] : searchBg.width = 1760 : searchBg.height = 72
    searchBg.color = "0x173F42FF"
    m.searchText = m.view.CreateChild("Label")
    m.searchText.translation = [108, 138] : m.searchText.width = 1400 : m.searchText.height = 72
    m.searchText.font = SearchFont(27, true)
    m.searchText.vertAlign = "center"
    searchHint = m.view.CreateChild("Label")
    searchHint.translation = [1510, 138] : searchHint.width = 300 : searchHint.height = 72
    searchHint.text = "OK  ·  Editar búsqueda"
    searchHint.font = SearchFont(19, true) : searchHint.color = "0x7FD1C7FF"
    searchHint.horizAlign = "right" : searchHint.vertAlign = "center"

    m.hintLabel = m.view.CreateChild("Label")
    m.hintLabel.translation = [120, 390] : m.hintLabel.width = 1680 : m.hintLabel.height = 100
    m.hintLabel.font = SearchFont(32, true) : m.hintLabel.color = "0xF8F5EEFF"
    m.hintLabel.horizAlign = "center" : m.hintLabel.vertAlign = "center"

    navHint = m.view.CreateChild("Label")
    navHint.translation = [80, 218] : navHint.width = 1760 : navHint.height = 32
    navHint.text = "← / → Recorrer resultados     ↑ / ↓ Cambiar categoría     OK Abrir título"
    navHint.font = SearchFont(20, true) : navHint.color = "0xD4E5E1FF"
    navHint.horizAlign = "center" : navHint.vertAlign = "center"

    m.rowsGroup = m.view.CreateChild("Group")
    m.rowsGroup.translation = [0, 260]
    m.rowsGroup.visible = false
    m.rowNodes = {}
    m.rowScroll = 0
    for each def in SearchRowDefs()
        rowGroup = m.rowsGroup.CreateChild("Group")
        rowGroup.visible = false
        headingLabel = rowGroup.CreateChild("Label")
        headingLabel.translation = [80, 0] : headingLabel.width = 700 : headingLabel.height = 34
        headingLabel.text = def.title
        headingLabel.font = SearchFont(29, true) : headingLabel.color = "0xF8F5EEFF"
        countLabel = rowGroup.CreateChild("Label")
        countLabel.translation = [750, 0] : countLabel.width = 700 : countLabel.height = 34
        countLabel.font = SearchFont(20, false) : countLabel.color = "0x9DB7A2FF"
        messageLabel = rowGroup.CreateChild("Label")
        messageLabel.translation = [80, 70] : messageLabel.width = 1700 : messageLabel.height = 64
        messageLabel.font = SearchFont(24, false) : messageLabel.color = "0xB9D3CEFF"
        leftArrow = rowGroup.CreateChild("Label")
        leftArrow.translation = [78, 190] : leftArrow.width = 72 : leftArrow.height = 76
        leftArrow.text = "‹" : leftArrow.font = SearchFont(54, true)
        leftArrow.color = "0x7FD1C7FF" : leftArrow.horizAlign = "center" : leftArrow.vertAlign = "center"
        leftArrow.visible = false
        rightArrow = rowGroup.CreateChild("Label")
        rightArrow.translation = [1770, 190] : rightArrow.width = 72 : rightArrow.height = 76
        rightArrow.text = "›" : rightArrow.font = SearchFont(54, true)
        rightArrow.color = "0x7FD1C7FF" : rightArrow.horizAlign = "center" : rightArrow.vertAlign = "center"
        rightArrow.visible = false
        m.rowNodes[def.kind] = { groupNode: rowGroup, headingLabel: headingLabel, countLabel: countLabel, messageLabel: messageLabel, leftArrow: leftArrow, rightArrow: rightArrow, cards: [] }
    end for
end sub

sub SearchBuildCard(kind as String, col as Integer)
    node = m.rowNodes[kind]
    if node = invalid or col < 0 or col > 4 then return
    cardNode = node.groupNode.CreateChild("Group")
    cardNode.translation = [211 + col * 304, 42]
    ringNode = cardNode.CreateChild("Rectangle")
    ringNode.translation = [-6, -6] : ringNode.width = 294 : ringNode.height = 416
    ringNode.color = "0x7FD1C7FF"
    ringNode.visible = false
    cardBg = cardNode.CreateChild("Rectangle")
    cardBg.width = 282 : cardBg.height = 404
    cardBg.color = "0x173F42FF"
    skeletonNode = cardNode.CreateChild("Rectangle")
    skeletonNode.width = 282 : skeletonNode.height = 350
    skeletonNode.color = "0x25595DFF"
    posterNode = cardNode.CreateChild("Poster")
    posterNode.width = 282 : posterNode.height = 350
    posterNode.loadWidth = 282 : posterNode.loadHeight = 350
    posterNode.loadDisplayMode = "limitSize"
    nameNode = cardNode.CreateChild("Label")
    nameNode.translation = [12, 350] : nameNode.width = 258 : nameNode.height = 54
    nameNode.font = SearchFont(26, true) : nameNode.color = "0xF8F5EEFF"
    nameNode.maxLines = 2 : nameNode.wrap = true
    nameNode.ellipsisText = "…"
    nameNode.horizAlign = "left" : nameNode.vertAlign = "center"
    node.cards.Push({ cardNode: cardNode, ringNode: ringNode, skeletonNode: skeletonNode, posterNode: posterNode, nameNode: nameNode })
end sub

function SearchRowKinds() as Object
    return ["movie", "series", "anime", "cartoon"]
end function

function SearchNonEmptyKinds() as Object
    out = []
    for each kind in SearchRowKinds()
        if SearchRowItems(kind).Count() > 0 then out.Push(kind)
    end for
    return out
end function

function SearchIndexOf(list as Object, value as String) as Integer
    for i = 0 to list.Count() - 1
        if list[i] = value then return i
    end for
    return -1
end function

function SearchRowSourceIds(kind as String) as Object
    if kind = "movie" then return ["hdMovie"]
    if kind = "series" then return ["hdSeries"]
    if kind = "anime" then return ["anime"]
    if kind = "cartoon" then return ["cartoon"]
    return []
end function

function SearchRowLoading(kind as String) as Boolean
    for each id in SearchRowSourceIds(kind)
        if m.sources[id].status = "loading" then return true
    end for
    return false
end function

' Una fila falla solo si todas sus fuentes terminaron con error y ninguna quedo bien.
function SearchRowFailed(kind as String) as Boolean
    failed = false
    for each id in SearchRowSourceIds(kind)
        st = m.sources[id].status
        if st = "done" then return false
        if st = "error" then failed = true
    end for
    return failed
end function

function SearchRowFailureText(kind as String) as String
    for each id in SearchRowSourceIds(kind)
        if m.sources[id].reason = "tiempo agotado" then return "Tiempo agotado: esta fuente tardó demasiado."
    end for
    return "No se pudo consultar esta fuente."
end function

sub RenderSearch()
    if not m.stageReady
        m.rowsGroup.visible = false
        m.hintLabel.visible = true
        if m.searchQuery = ""
            m.searchText.text = "Escribe el título que quieres encontrar"
            m.searchText.color = "0xB9D3CEFF"
            m.hintLabel.text = "Busca películas, series, anime y caricaturas desde un solo lugar."
        else
            m.searchText.text = m.searchQuery
            m.searchText.color = "0xF8F5EEFF"
            m.hintLabel.text = "Preparando las categorías de resultados…"
        end if
        m.focusSearch = true
        if m.searchBoxRing <> invalid then m.searchBoxRing.visible = true
        return
    end if
    if m.searchQuery = ""
        m.searchText.text = "Escribe el título que quieres encontrar"
        m.searchText.color = "0xB9D3CEFF"
    else
        m.searchText.text = m.searchQuery
        m.searchText.color = "0xF8F5EEFF"
    end if
    if m.searchQuery = ""
        m.rowsGroup.visible = false
        m.hintLabel.visible = true
        m.hintLabel.text = "Busca películas, series, anime y caricaturas desde un solo lugar."
        m.focusSearch = true
        UpdateSearchFocus()
        return
    end if
    m.rowsGroup.visible = true
    m.hintLabel.visible = false
    SearchEnsureFocus()
    m.rowScroll = SearchRowScroll()
    rowIndex = 0
    for each kind in SearchRowKinds()
        SearchRenderRow(kind, rowIndex)
        rowIndex = rowIndex + 1
    end for
    UpdateSearchFocus()
end sub

sub SearchEnsureFocus()
    if m.focusSearch then return
    kinds = SearchNonEmptyKinds()
    if kinds.Count() = 0
        m.focusSearch = true
        return
    end if
    if SearchIndexOf(kinds, m.focusKind) < 0
        m.focusKind = kinds[0]
        m.focusIndex = 0
    end if
    count = SearchRowItems(m.focusKind).Count()
    if m.focusIndex >= count then m.focusIndex = count - 1
    if m.focusIndex < 0 then m.focusIndex = 0
end sub

' La categoría enfocada ocupa la primera fila; la siguiente queda parcialmente visible.
function SearchRowScroll() as Integer
    return 0
end function

sub SearchRenderRow(kind as String, rowIndex as Integer)
    node = m.rowNodes[kind]
    activeKind = m.focusKind
    if activeKind = "" then activeKind = "movie"
    kinds = SearchNonEmptyKinds()
    activePosition = SearchIndexOf(kinds, activeKind)
    if kinds.Count() = 0 and SearchRowLoading("movie")
        activePosition = 0
        kinds = ["movie"]
    end if
    previewKind = ""
    if activePosition >= 0
        if activePosition + 1 < kinds.Count()
            previewKind = kinds[activePosition + 1]
        else if activePosition > 0
            previewKind = kinds[activePosition - 1]
        end if
    end if
    isActive = (kind = activeKind)
    isPreview = (kind = previewKind)
    node.groupNode.visible = (isActive or isPreview)
    if isActive
        node.groupNode.translation = [0, 0]
    else
        node.groupNode.translation = [0, 470]
    end if

    items = SearchRowItems(kind)
    loading = SearchRowLoading(kind)
    start = m.rowStarts[kind]
    if start = invalid then start = 0
    if start > items.Count() - 1 then start = items.Count() - 1
    if start < 0 then start = 0
    m.rowStarts[kind] = start

    countText = ""
    if items.Count() > 0
        lastVisible = start + 5
        if lastVisible > items.Count() then lastVisible = items.Count()
        countText = (start + 1).ToStr() + "–" + lastVisible.ToStr() + " de " + items.Count().ToStr() + " resultados"
        if loading then countText = countText + "  ·  buscando…"
    else if loading
        countText = "Buscando…"
    end if
    node.countLabel.text = countText
    node.leftArrow.visible = isActive and start > 0
    node.rightArrow.visible = isActive and (start + 5 < items.Count())
    node.messageLabel.visible = false
    if items.Count() = 0 and not loading
        node.messageLabel.visible = true
        node.messageLabel.text = "Sin resultados"
        if SearchRowFailed(kind) then node.messageLabel.text = SearchRowFailureText(kind)
    end if

    for col = 0 to 4
        cell = node.cards[col]
        idx = start + col
        if idx < items.Count()
            cell.cardNode.visible = true
            cell.skeletonNode.visible = false
            cell.posterNode.visible = true
            cell.posterNode.uri = SearchItemPoster(items[idx])
            cell.nameNode.text = SearchItemTitle(items[idx])
        else if loading and items.Count() = 0 and col < 5
            cell.cardNode.visible = true
            cell.skeletonNode.visible = true
            cell.posterNode.visible = false
            cell.nameNode.text = ""
        else
            cell.cardNode.visible = false
            cell.ringNode.visible = false
        end if
    end for
end sub

sub UpdateSearchFocus()
    if m.searchBoxRing <> invalid then m.searchBoxRing.visible = m.focusSearch
    for each kind in SearchRowKinds()
        node = m.rowNodes[kind]
        start = m.rowStarts[kind]
        if start = invalid then start = 0
        for col = 0 to 4
            cell = node.cards[col]
            cell.ringNode.visible = (not m.focusSearch and kind = m.focusKind and (start + col) = m.focusIndex and cell.cardNode.visible)
        end for
    end for
end sub

sub SearchKeepFocusVisible()
    start = m.rowStarts[m.focusKind]
    if start = invalid then start = 0
    if m.focusIndex < start then start = m.focusIndex
    if m.focusIndex >= start + 5 then start = m.focusIndex - 4
    m.rowStarts[m.focusKind] = start
end sub

sub MoveSearchRow(direction as Integer)
    kinds = SearchNonEmptyKinds()
    rowPosition = SearchIndexOf(kinds, m.focusKind)
    if rowPosition < 0 then return
    target = rowPosition + direction
    if target < 0
        m.focusSearch = true
        UpdateSearchFocus()
        return
    end if
    if target >= kinds.Count() then return
    m.focusKind = kinds[target]
    count = SearchRowItems(m.focusKind).Count()
    if m.focusIndex >= count then m.focusIndex = count - 1
    if m.focusIndex < 0 then m.focusIndex = 0
    SearchKeepFocusVisible()
    RenderSearch()
end sub

sub MoveSearchItem(direction as Integer)
    count = SearchRowItems(m.focusKind).Count()
    nextIndex = m.focusIndex + direction
    if nextIndex < 0 or nextIndex >= count then return
    m.focusIndex = nextIndex
    SearchKeepFocusVisible()
    SearchRenderRow(m.focusKind, SearchIndexOf(SearchRowKinds(), m.focusKind))
    UpdateSearchFocus()
end sub

sub SelectSearchItem()
    items = SearchRowItems(m.focusKind)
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
            kinds = SearchNonEmptyKinds()
            if kinds.Count() > 0
                m.focusSearch = false
                m.focusKind = kinds[0]
                m.focusIndex = 0
                RenderSearch()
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
