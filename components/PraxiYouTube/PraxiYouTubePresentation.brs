' PraxiYouTubePresentation — responsabilidad modular de PraxiYouTubeScreen; comparte el contexto m.

sub InvScrSetItems(items as Object)
    m.menuItems = items
    ' Si alguna fila trae miniatura, la lista usa filas altas (560x315 + textos); si no, filas de texto como antes.
    conMiniatura = false
    for each it in items
        if InvScrStr(it.thumb) <> "" or InvScrStr(it.kind) = "video" then conMiniatura = true
    end for
    if conMiniatura
        m.list.itemSize = [m.contentW, 480]
        m.list.numRows = 2
    else if m.tab = "search"
        m.list.itemSize = [m.contentW, 64]
        m.list.numRows = 6
    else
        m.list.itemSize = [m.contentW, 70]
        m.list.numRows = 10
    end if
    content = CreateObject("roSGNode", "ContentNode")
    for each it in items
        row = content.CreateChild("ContentNode")
        if InvScrStr(it.thumb) <> ""
            row.HDPosterUrl = InvScrStr(it.thumb)
            row.title = InvScrStr(it.title)
            row.shortDescriptionLine1 = InvScrStr(it.sub)
            row.shortDescriptionLine2 = InvScrStr(it.meta)
        else
            row.title = it.label
        end if
        row.AddFields({ durationText: InvScrStr(it.duration), itemKind: InvScrStr(it.kind) })
    end for
    m.list.content = content
    m.list.SetFocus(true)
end sub

sub InvScrShowMainMenu()
    m.stack = []
    m.mode = "menu"
    m.title.text = "Mis listas"
    items = []
    if m.profileId = ""
        m.status.text = "No hay perfil activo. Crea o selecciona un perfil en Praxi."
        items.Push({ kind: "back", label: "Volver", id: "" })
    else if m.channel = invalid
        m.status.text = "Fija tu canal de YouTube para ver sus videos y listas públicas. No necesitas iniciar sesión."
        items.Push({ kind: "pin", label: "Fijar canal de YouTube", id: "" })
        items.Push({ kind: "back", label: "Volver", id: "" })
    else
        m.status.text = ""
        items.Push({ kind: "videos", label: "Videos del canal", id: "" })
        items.Push({ kind: "lists", label: "Listas públicas", id: "" })
        items.Push({ kind: "reload", label: "Recargar canal y listas", id: "" })
        items.Push({ kind: "pin", label: "Cambiar canal", id: "" })
        items.Push({ kind: "unpin", label: "Quitar canal", id: "" })
        items.Push({ kind: "back", label: "Volver", id: "" })
    end if
    InvScrSetItems(items)
end sub

sub InvScrPushCurrent()
    m.stack.Push({ title: InvScrStr(m.title.text), items: m.menuItems, mode: m.mode })
end sub

sub InvScrPop()
    prev = m.stack.Pop()
    m.mode = prev.mode
    m.title.text = prev.title
    InvScrSetItems(prev.items)
end sub

sub InvScrShowList(title as String, results as Object, mode as String)
    InvScrPushCurrent()
    InvScrPresent(title, results, mode)
end sub

sub InvScrShowHomeRows(on as Boolean)
    m.homeRows.visible = on
    m.list.visible = not on
end sub

sub InvScrRowsSave()
    if m.homeData <> invalid then m.rowsByTab[m.tab] = m.homeData
end sub

sub InvScrRowsLoad(name as String)
    saved = m.rowsByTab[name]
    if saved <> invalid
        m.homeData = saved
    else
        m.homeData = []
    end if
    InvScrHomeRender()
end sub

sub InvScrHomeStart()
    m.homeData = []
    m.homeFlat = []
    m.rowsByTab["home"] = []
    specs = [
        { label: "Tendencias", q: "", trend: "default" },
        { label: "Videojuegos", q: "", trend: "gaming" },
        { label: "En vivo", q: "", trend: "livestreams" },
        { label: "Música", q: "música", trend: "" },
        { label: "Noticias", q: "noticias", trend: "" },
        { label: "Deportes", q: "deportes", trend: "" },
        { label: "Tecnología", q: "tecnología", trend: "" }
    ]
    m.homeOk = 0
    m.homeFail = 0
    m.homePending = specs.Count()
    m.homeTimer = CreateObject("roTimespan")
    m.homeTimer.Mark()
    for each spec in specs
        InvScrListAdd("homerow", { input: spec.q, id: spec.label, channelId: spec.trend })
    end for
    InvScrHomeRender()
    InvScrListPump()
end sub

sub InvScrHomeAddRow(label as String, items as Object)
    if items.Count() = 0 then return
    rows = m.rowsByTab["home"]
    if type(rows) <> "roArray" then rows = []
    rows.Push({ title: label, items: items })
    m.rowsByTab["home"] = rows
    if m.tab = "home"
        m.homeData = rows
        InvScrHomeRender()
    end if
end sub

sub InvScrHomeRender()
    content = CreateObject("roSGNode", "ContentNode")
    flat = []
    for each row in m.homeData
        rn = content.CreateChild("ContentNode")
        rn.title = row.title
        for each it in row.items
            cn = rn.CreateChild("ContentNode")
            cn.HDPosterUrl = InvScrStr(it.thumb)
            cn.title = InvScrStr(it.title)
            cn.shortDescriptionLine1 = InvScrStr(it.sub)
            cn.shortDescriptionLine2 = InvScrStr(it.meta)
            cn.AddFields({ durationText: InvScrStr(it.duration) })
            flat.Push(it)
        end for
    end for
    m.homeFlat = flat
    m.homeRows.content = content
end sub

sub InvScrPresent(title as String, results as Object, mode as String)
    InvScrShowHomeRows(false)
    m.mode = mode
    m.title.text = title
    items = []
    for each r in results
        label = InvScrStr(r.title)
        if InvScrStr(r.sub) <> "" then label = label + "  ·  " + InvScrStr(r.sub)
        items.Push({ kind: InvScrStr(r.kind), label: label, id: InvScrStr(r.id), thumb: InvScrStr(r.thumb), title: InvScrStr(r.title), sub: InvScrStr(r.sub), meta: InvScrStr(r.meta), duration: InvScrStr(r.duration) })
    end for
    if items.Count() = 0
        if mode = "search"
            m.status.text = "No se encontraron videos ni canales."
        else
            m.status.text = "No hay resultados públicos en esta lista."
        end if
    else
        m.status.text = ""
    end if
    InvScrSetItems(items)
end sub

sub InvScrSaveTab()
    if m.tab = "" then return
    savedStatus = InvScrStr(m.status.text)
    if (m.tab = "home" or m.tab = "shorts") and m.listBusy = true then savedStatus = ""
    m.tabSaves[m.tab] = { items: m.menuItems, stack: m.stack, mode: m.mode, title: InvScrStr(m.title.text), status: savedStatus }
end sub

sub InvScrSwitchTab(name as String)
    if m.tab = name then return
    InvScrSaveTab()
    InvScrRowsSave()
    m.tab = name
    InvScrRowsLoad(name)
    InvScrSetTabHighlight()
    if name = "search"
        InvScrLayoutSearch()
    else
        InvScrLayoutLists()
    end if
    if name <> "search" and name <> "home" and name <> "shorts"
        InvScrShowMaintenance(name)
        return
    end if
    st = m.tabSaves[name]
    if st = invalid
        if name = "search"
            InvScrShowSearchStart()
        else if name = "shorts"
            InvScrStartShorts()
        else
            InvScrStartHome()
        end if
        return
    end if
    m.stack = st.stack
    m.mode = st.mode
    m.title.text = st.title
    InvScrSetItems(st.items)
    m.status.text = st.status
    InvScrShowHomeRows(name = "home" or name = "search" or name = "shorts")
    if name = "shorts" then InvScrShortsResume()
end sub

' Pestaña Shorts: pantalla propia después de Inicio, con las consultas en la cola de listas.
sub InvScrStartShorts()
    m.title.visible = false
    m.maintenanceGroup.visible = false
    m.stack = []
    m.mode = "shorts"
    m.title.text = "Shorts"
    m.homeData = []
    InvScrHomeRender()
    InvScrShowHomeRows(true)
    InvScrShortsResume()
end sub

' Muestra los Shorts ya cargados o pide la lista si todavía no hay resultados para esta pestaña.
sub InvScrShortsResume()
    if m.homeData.Count() > 0
        m.status.text = ""
        return
    end if
    m.status.text = "Cargando Shorts..."
    InvScrShortsRequest()
end sub

' Encola una sola consulta de Shorts a la vez; una petición ya pendiente no se repite.
sub InvScrShortsRequest()
    if m.shortsPending = true then return
    m.shortsPending = true
    InvScrListAdd("shorts", {})
    InvScrListPump()
end sub

sub InvScrShowShorts(items as Object)
    m.stack = []
    m.mode = "shorts"
    m.title.text = "Shorts"
    m.homeData = []
    if items.Count() = 0
        m.status.text = "No se encontraron Shorts en esta instancia."
    else
        m.status.text = ""
        m.homeData = [{ title: "Shorts", items: items }]
    end if
    InvScrHomeRender()
    InvScrShowHomeRows(true)
    if m.tabFocus = true then m.focusSink.SetFocus(true)
end sub

sub InvScrLayoutLists()
    m.title.visible = false
    m.maintenanceGroup.visible = false
    m.list.visible = true
    m.homeRows.translation = [0, 0]
    m.searchKb.CallFunc("SetActive", false)
    m.searchKb.visible = false
    m.queryLabel.visible = false
    m.recentTitle.visible = false
    m.recentList.visible = false
    m.list.translation = [0, 0]
end sub

sub InvScrLayoutSearch()
    m.title.visible = false
    m.maintenanceGroup.visible = false
    m.list.visible = true
    m.list.translation = [0, 450]
    m.homeRows.translation = [0, 450]
    m.searchKb.visible = true
    m.queryLabel.visible = true
    m.recentTitle.visible = true
    m.recentList.visible = true
    m.queryLabel.text = InvScrQueryText(InvScrStr(m.searchKb.query))
    InvScrRenderRecents()
end sub

function InvScrQueryText(q as String) as String
    if q = "" then return "Escribe para buscar"
    return "Buscar: " + q
end function

sub InvScrShowSearchStart()
    m.title.visible = false
    m.maintenanceGroup.visible = false
    m.list.visible = true
    m.stack = []
    m.mode = "search"
    m.title.text = "Búsqueda"
    m.status.text = "Escribe lo que buscas y pulsa Buscar."
    m.homeData = []
    InvScrHomeRender()
    InvScrShowHomeRows(true)
end sub

sub InvScrShowMaintenance(name as String)
    titles = {
        music: "Música",
        movies: "Películas y programas",
        news: "Noticias",
        gaming: "Videojuegos",
        subscriptions: "Suscripciones",
        library: "Biblioteca",
        account: "Cuenta",
        settings: "Ajustes"
    }
    pageTitle = "Mantenimiento"
    if titles.DoesExist(name) then pageTitle = titles[name]
    m.stack = []
    m.mode = "maintenance"
    m.title.text = pageTitle
    m.title.visible = true
    m.status.text = ""
    InvScrShowHomeRows(false)
    m.list.visible = false
    m.searchKb.visible = false
    m.queryLabel.visible = false
    m.recentTitle.visible = false
    m.recentList.visible = false
    m.maintenance.text = "Mantenimiento"
    m.maintenanceGroup.visible = true
end sub

function InvScrChannelLine() as String
    return ""
end function
