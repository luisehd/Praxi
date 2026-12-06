sub init()
    m.top.focusable = true
    m.movieTask = invalid
    m.seriesTask = invalid
    m.cartoonTask = invalid
    m.movieItems = []
    m.seriesItems = []
    m.cartoonItems = []
    m.movieDone = true
    m.seriesDone = true
    m.cartoonDone = true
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
    m.rowStarts = { movie: 0, series: 0, cartoon: 0 }
    m.visibleRows = []
    m.focusRings = []
    m.searchBoxRing = invalid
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
    RenderSearch()
    if m.searchQuery = "" then ShowSearchKeyboard()
end sub

sub Close()
    m.closing = true
    m.openPending = false
    m.searchGeneration = m.searchGeneration + 1
    CancelSearchTasks()
    m.searchQuery = ""
    m.searchCancelled = false
    m.movieItems = []
    m.seriesItems = []
    m.cartoonItems = []
    m.focusSearch = true
    m.focusKind = ""
    m.focusIndex = 0
    m.rowStarts = { movie: 0, series: 0, cartoon: 0 }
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
    m.top.RemoveChildren(m.top.GetChildren(-1, 0))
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
        CancelSearchTasks()
        m.searchQuery = ""
        m.movieItems = []
        m.seriesItems = []
        m.cartoonItems = []
        m.movieDone = true
        m.seriesDone = true
        m.cartoonDone = true
        m.searchCancelled = false
        m.focusSearch = true
        RenderSearch()
        return
    end if
    StartSearch(term)
end sub

sub StartSearch(term as String)
    cleanTerm = term.Trim()
    if cleanTerm = "" then return
    CancelSearchTasks()
    m.searchGeneration = m.searchGeneration + 1
    m.searchQuery = cleanTerm
    m.searchCancelled = false
    m.movieItems = []
    m.seriesItems = []
    m.cartoonItems = []
    m.movieDone = false
    m.seriesDone = false
    m.cartoonDone = false
    m.focusSearch = false
    m.focusKind = ""
    m.focusIndex = 0
    m.rowStarts = { movie: 0, series: 0, cartoon: 0 }
    RenderSearch()
    StartMovieSearch()
    StartSeriesSearch()
    StartCartoonSearch()
end sub

sub CancelSearchTasks()
    if m.movieTask <> invalid
        m.movieTask.cancelRequested = true
        m.movieTask.control = "STOP"
        m.movieTask = invalid
    end if
    if m.seriesTask <> invalid
        m.seriesTask.cancelRequested = true
        m.seriesTask.control = "STOP"
        m.seriesTask = invalid
    end if
    if m.cartoonTask <> invalid
        m.cartoonTask.control = "STOP"
        m.cartoonTask = invalid
    end if
    m.movieDone = true
    m.seriesDone = true
    m.cartoonDone = true
end sub

sub StartMovieSearch()
    task = CreateObject("roSGNode", "HdCatalogTask")
    if task = invalid
        m.movieDone = true
        RenderSearch()
        return
    end if
    task.operation = "catalog"
    task.kind = "movie"
    task.provider = "all"
    task.query = m.searchQuery
    task.skip = 0
    task.requestId = m.searchGeneration.ToStr() + ":movie"
    task.cancelRequested = false
    m.movieTask = task
    task.ObserveField("result", "OnMovieSearchResult")
    task.control = "RUN"
end sub

sub StartSeriesSearch()
    task = CreateObject("roSGNode", "HdCatalogTask")
    if task = invalid
        m.seriesDone = true
        RenderSearch()
        return
    end if
    task.operation = "catalog"
    task.kind = "series"
    task.provider = "all"
    task.query = m.searchQuery
    task.skip = 0
    task.requestId = m.searchGeneration.ToStr() + ":series"
    task.cancelRequested = false
    m.seriesTask = task
    task.ObserveField("result", "OnSeriesSearchResult")
    task.control = "RUN"
end sub

sub StartCartoonSearch()
    task = CreateObject("roSGNode", "LacartoonsTask")
    if task = invalid
        m.cartoonDone = true
        RenderSearch()
        return
    end if
    task.operation = "catalog"
    task.categoryFilter = "all"
    task.searchQuery = m.searchQuery
    m.cartoonTask = task
    task.ObserveField("result", "OnCartoonSearchResult")
    task.control = "RUN"
end sub

sub OnMovieSearchResult(event as Object)
    taskNode = event.GetRoSGNode()
    if taskNode = invalid or m.movieTask = invalid then return
    if not taskNode.isSameNode(m.movieTask) then return
    res = event.GetData()
    if res <> invalid and res.ok = true and type(res.items) = "roArray"
        m.movieItems = res.items
        for each item in m.movieItems
            item["_searchHd"] = true
        end for
    end if
    m.movieTask = invalid
    m.movieDone = true
    RenderSearch()
end sub

sub OnSeriesSearchResult(event as Object)
    taskNode = event.GetRoSGNode()
    if taskNode = invalid or m.seriesTask = invalid then return
    if not taskNode.isSameNode(m.seriesTask) then return
    res = event.GetData()
    if res <> invalid and res.ok = true and type(res.items) = "roArray"
        m.seriesItems = res.items
        for each item in m.seriesItems
            item["_searchHd"] = true
        end for
    end if
    m.seriesTask = invalid
    m.seriesDone = true
    RenderSearch()
end sub

sub OnCartoonSearchResult(event as Object)
    taskNode = event.GetRoSGNode()
    if taskNode = invalid or m.cartoonTask = invalid then return
    if not taskNode.isSameNode(m.cartoonTask) then return
    res = event.GetData()
    if res <> invalid and res.ok = true and type(res.items) = "roArray"
        m.cartoonItems = res.items
    end if
    m.cartoonTask = invalid
    m.cartoonDone = true
    RenderSearch()
end sub

function SearchRows() as Object
    rows = []
    if m.movieItems.Count() > 0 then rows.Push({ kind: "movie", title: "Películas", items: m.movieItems })
    if m.seriesItems.Count() > 0 then rows.Push({ kind: "series", title: "Series", items: m.seriesItems })
    if m.cartoonItems.Count() > 0 then rows.Push({ kind: "cartoon", title: "Caricaturas", items: m.cartoonItems })
    return rows
end function

sub RenderSearch()
    m.top.RemoveChildren(m.top.GetChildren(-1, 0))
    m.focusRings = []
    m.searchBoxRing = invalid
    bg = m.top.CreateChild("Poster")
    bg.uri = "pkg:/images/ui/app-background-calm.png"
    bg.width = 1920 : bg.height = 1080
    bg.loadDisplayMode = "scaleToFill"
    shade = m.top.CreateChild("Rectangle")
    shade.width = 1920 : shade.height = 1080
    shade.color = "0x0F2B2EE8"
    accent = m.top.CreateChild("Rectangle")
    accent.width = 1920 : accent.height = 5
    accent.color = "0x7FD1C7FF"

    title = m.top.CreateChild("Label")
    title.translation = [80, 42] : title.width = 1000 : title.height = 54
    title.text = "BUSCAR"
    title.font = SearchFont(40, true) : title.color = "0x7FD1C7FF"
    subtitle = m.top.CreateChild("Label")
    subtitle.translation = [80, 94] : subtitle.width = 1200 : subtitle.height = 32
    subtitle.text = "Películas  ·  Series  ·  Caricaturas"
    subtitle.font = SearchFont(22, false) : subtitle.color = "0xB9D3CEFF"

    m.searchBoxRing = m.top.CreateChild("Rectangle")
    m.searchBoxRing.translation = [74, 132] : m.searchBoxRing.width = 1772 : m.searchBoxRing.height = 84
    m.searchBoxRing.color = "0x7FD1C7FF"
    m.searchBoxRing.visible = false
    searchBg = m.top.CreateChild("Rectangle")
    searchBg.translation = [80, 138] : searchBg.width = 1760 : searchBg.height = 72
    searchBg.color = "0x173F42FF"
    searchText = m.top.CreateChild("Label")
    searchText.translation = [108, 138] : searchText.width = 1400 : searchText.height = 72
    searchText.font = SearchFont(27, true) : searchText.color = "0xF8F5EEFF"
    searchText.vertAlign = "center"
    if m.searchQuery = ""
        searchText.text = "Escribe el título que quieres encontrar"
        searchText.color = "0xB9D3CEFF"
    else
        searchText.text = m.searchQuery
    end if
    searchHint = m.top.CreateChild("Label")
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
        status = m.top.CreateChild("Label")
        status.translation = [120, 360] : status.width = 1680 : status.height = 100
        status.font = SearchFont(30, true) : status.color = "0xF8F5EEFF"
        status.horizAlign = "center" : status.vertAlign = "center"
        if m.searchQuery = ""
            status.text = "Busca películas, series y caricaturas desde un solo lugar."
        else if not (m.movieDone and m.seriesDone and m.cartoonDone)
            status.text = "Buscando en películas, series y caricaturas…"
        else
            status.text = "No se encontraron resultados para «" + m.searchQuery + "»."
        end if
    else
        if not (m.movieDone and m.seriesDone and m.cartoonDone)
            pending = m.top.CreateChild("Label")
            pending.translation = [80, 216] : pending.width = 1200 : pending.height = 26
            pending.text = "Consultando las categorías restantes…"
            pending.font = SearchFont(17, false) : pending.color = "0x9DB7A2FF"
        end if
        for rowIndex = 0 to m.visibleRows.Count() - 1
            row = m.visibleRows[rowIndex]
            rowY = 244 + rowIndex * 260
            heading = m.top.CreateChild("Label")
            heading.translation = [80, rowY] : heading.width = 700 : heading.height = 34
            heading.text = row.title
            heading.font = SearchFont(25, true) : heading.color = "0xF8F5EEFF"
            count = m.top.CreateChild("Label")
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
                card = m.top.CreateChild("Group")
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
    if kind = "movie" then return m.movieItems
    if kind = "series" then return m.seriesItems
    if kind = "cartoon" then return m.cartoonItems
    return []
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
    selected = items[m.focusIndex]
    if m.focusKind = "movie" or m.focusKind = "series" then selected["_searchHd"] = true
    m.top.selectedItem = selected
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
    for each key in ["posterUrl", "showPosterUrl", "poster", "image", "background"]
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
