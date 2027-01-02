' PraxiYouTubeSearch — responsabilidad modular de PraxiYouTubeScreen; comparte el contexto m.

sub OnInvSearchQuery(event as Object)
    m.queryLabel.text = InvScrQueryText(InvScrStr(event.GetData()))
end sub

sub OnInvSearchSubmit(event as Object)
    if event.GetData() <> true then return
    m.searchKb.submitRequested = false
    InvScrDoSearch(InvScrStr(m.searchKb.query))
end sub

sub OnInvSearchFocusResults(event as Object)
    if event.GetData() <> true then return
    m.searchKb.focusResultsRequested = false
    if m.homeFlat = invalid or m.homeFlat.Count() = 0 then return
    m.searchKb.CallFunc("SetActive", false)
    m.homeRows.focusTarget.SetFocus(true)
end sub

sub OnInvSearchFocusRecent(event as Object)
    if event.GetData() <> true then return
    m.searchKb.focusRecentRequested = false
    if m.recents.Count() = 0 then return
    m.searchKb.CallFunc("SetActive", false)
    m.recentList.SetFocus(true)
end sub

sub OnInvSearchFocusTop(event as Object)
    if event.GetData() <> true then return
    m.searchKb.focusTopRequested = false
    InvScrFocusTabs()
end sub

sub OnInvRecentSelected(event as Object)
    idx = event.GetData()
    if idx = invalid or idx < 0 or idx >= m.recents.Count() then return
    term = m.recents[idx]
    m.searchKb.CallFunc("SetQuery", term)
    InvScrDoSearch(term)
end sub

sub InvScrDoSearch(term as String)
    q = term.Trim()
    if q = ""
        m.status.text = "Escribe algo para buscar."
        return
    end if
    InvScrRecentAdd(q)
    m.nowTitle = "Resultados para: " + q
    InvScrRun("search", { input: q })
end sub

sub InvScrSearchResult(res as Object)
    if res.ok <> true
        if m.tabActual = "search" then m.status.text = InvScrStr(res.error)
        return
    end if
    ' Si el usuario cambió de pestaña durante la consulta, los resultados se guardan para la búsqueda.
    if m.tabActual <> "search"
        m.tabSaves["search"] = { items: res.items, stack: [], mode: "search", title: InvScrStr(m.nowTitle), status: "" }
        if res.items.Count() > 0 then m.rowsByTab["search"] = [{ title: "Resultados", items: res.items }]
        return
    end if
    InvScrShowSearch(res.items)
end sub

sub InvScrShowSearch(items as Object)
    m.stack = []
    m.mode = "search"
    m.title.text = InvScrStr(m.nowTitle)
    m.homeData = []
    if items.Count() = 0
        m.status.text = "No se encontraron videos ni canales."
    else
        m.status.text = ""
        m.homeData = [{ title: "Resultados", items: items }]
    end if
    InvScrHomeRender()
    InvScrShowHomeRows(true)
    if items.Count() = 0 then InvScrFocusKeyboard()
    if m.tabFocus = true then m.focusSink.SetFocus(true)
end sub
