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

' Inicio: trece filas en orden. Al entrar se piden las tres primeras; las demás se piden cuando el foco se acerca al final.
sub InvScrHomeStart()
    m.homeSpecs = [
        { label: "Tendencias", q: "", trend: "default" },
        { label: "Videojuegos", q: "", trend: "gaming" },
        { label: "En vivo", q: "", trend: "livestreams" },
        { label: "Música", q: "música", trend: "" },
        { label: "Noticias", q: "noticias", trend: "" },
        { label: "Deportes", q: "deportes", trend: "" },
        { label: "Tecnología", q: "tecnología", trend: "" },
        { label: "Anime", q: "anime", trend: "" },
        { label: "Películas", q: "películas", trend: "" },
        { label: "Humor", q: "humor", trend: "" },
        { label: "Ciencia", q: "ciencia", trend: "" },
        { label: "Cocina", q: "recetas", trend: "" },
        { label: "Documentales", q: "documentales", trend: "" }
    ]
    m.rowsByTab["home"] = []
    m.homeData = m.rowsByTab["home"]
    m.homeFlat = []
    m.homeNext = 0
    m.homeRowsInFlight = 0
    m.homeOk = 0
    m.homeFail = 0
    m.homeTimer = CreateObject("roTimespan")
    m.homeTimer.Mark()
    InvScrHomeRender()
    for i = 1 to 3
        InvScrHomeRequestNext()
    end for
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
            InvScrHomeCardFill(rn.CreateChild("ContentNode"), it)
            flat.Push(it)
        end for
    end for
    m.homeFlat = flat
    m.homeRows.content = content
    InvScrZoomHomeRows()
end sub

' Campos de una tarjeta de Inicio: el mismo contenido al pintar la lista completa y al añadir filas.
sub InvScrHomeCardFill(cn as Object, it as Object)
    cn.HDPosterUrl = InvScrStr(it.thumb)
    cn.title = InvScrStr(it.title)
    cn.shortDescriptionLine1 = InvScrStr(it.sub)
    cn.shortDescriptionLine2 = InvScrStr(it.meta)
    cn.AddFields({ durationText: InvScrStr(it.duration), zoomFactor: 1.0 })
end sub

' Recalcula el tamaño de las filas de Inicio (y de búsqueda, Shorts y listas): la fila con el foco pasa a 135%.
sub InvScrZoomHomeRows()
    InvScrZoomRows(m.homeRows)
end sub

' Aplica el tamaño por fila según rowItemFocused: la enfocada usa zoomFactor 1.35 (tarjeta 756 × 470 px, imagen 756 × 425 px);
' las demás, 1.0 (560 × 470 px). Altura de fila = 470 × zoom + 70 px (540 px sin zoom). Cambio inmediato, sin animación.
sub InvScrZoomRows(lista as Object)
    if lista = invalid or lista.content = invalid then return
    filas = lista.content
    total = filas.GetChildCount()
    if total = 0 then return
    fe = InvScrFocusedRow(lista)
    if fe >= total then fe = 0
    alturas = []
    tamanos = []
    for i = 0 to total - 1
        z = 1.0
        if i = fe then z = InvScrZoomFactor()
        alturas.Push(470.0 * z + 70.0)
        tamanos.Push([560.0 * z, 470.0 * z])
        fila = filas.GetChild(i)
        for j = 0 to fila.GetChildCount() - 1
            fila.GetChild(j).zoomFactor = z
        end for
    end for
    lista.rowHeights = alturas
    lista.rowItemSize = tamanos
end sub

' Fila con el foco según la lista; 0 si todavía no hay foco o el dato no es válido.
function InvScrFocusedRow(lista as Object) as Integer
    foco = lista.rowItemFocused
    if type(foco) = "roArray"
        if foco.Count() >= 1
            fila = foco[0]
            if fila <> invalid then return fila
        end if
    end if
    return 0
end function

function InvScrZoomFactor() as Float
    return 1.35
end function

sub InvScrHomeFlatRebuild()
    flat = []
    for each fila in m.homeData
        for each it in fila.items
            flat.Push(it)
        end for
    end for
    m.homeFlat = flat
end sub

' Fila nueva al final de Inicio. Si Inicio no está en pantalla, la fila solo se guarda para cuando vuelva.
sub InvScrHomeAppendRow(res as Object)
    slot = res.slot
    if slot < 0 or slot >= m.homeSpecs.Count() then return
    ' Como en build 498, una fila sin videos no se muestra.
    if res.items.Count() = 0 then return
    spec = m.homeSpecs[slot]
    fila = { title: InvScrStr(spec.label), q: InvScrStr(spec.q), slot: slot, items: res.items, paginacion: "" }
    if fila.q = "" then fila.paginacion = "no"
    rows = m.rowsByTab["home"]
    if type(rows) <> "roArray" then rows = []
    rows.Push(fila)
    m.rowsByTab["home"] = rows
    if m.tab <> "home" then return
    m.homeData = rows
    if m.homeRows.content = invalid
        InvScrHomeRender()
        return
    end if
    rn = m.homeRows.content.CreateChild("ContentNode")
    rn.title = fila.title
    for each it in fila.items
        InvScrHomeCardFill(rn.CreateChild("ContentNode"), it)
    end for
    InvScrHomeFlatRebuild()
    InvScrZoomHomeRows()
end sub

' Segunda página de una fila de búsqueda: añade al final los videos nuevos, sin ids repetidos y hasta 40 por fila.
sub InvScrHomePageAppend(res as Object)
    rows = m.rowsByTab["home"]
    if type(rows) <> "roArray" then return
    idx = -1
    for i = 0 to rows.Count() - 1
        if rows[i].slot = res.slot then idx = i
    end for
    if idx < 0 then return
    fila = rows[idx]
    fila.paginacion = "hecha"
    if res.ok <> true then return
    vistos = {}
    for each it in fila.items
        vistos[InvScrStr(it.id)] = true
    end for
    nuevos = []
    for each it in res.items
        if fila.items.Count() + nuevos.Count() >= 40 then exit for
        clave = InvScrStr(it.id)
        if vistos.DoesExist(clave) then continue for
        vistos[clave] = true
        nuevos.Push(it)
    end for
    if nuevos.Count() = 0 then return
    for each it in nuevos
        fila.items.Push(it)
    end for
    if m.tab <> "home" then return
    m.homeData = rows
    if m.homeRows.content = invalid
        InvScrHomeRender()
        return
    end if
    rn = m.homeRows.content.GetChild(idx)
    if rn <> invalid
        for each it in nuevos
            InvScrHomeCardFill(rn.CreateChild("ContentNode"), it)
        end for
    end if
    InvScrHomeFlatRebuild()
    InvScrZoomHomeRows()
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
    if m.tab = "home" then InvScrMemLog("inicio salir")
    InvScrGridHide()
    InvScrSaveTab()
    InvScrRowsSave()
    m.tab = name
    if name = "home" then InvScrMemLog("inicio entrar")
    InvScrRowsLoad(name)
    InvScrSetTabHighlight()
    if name = "search"
        InvScrLayoutSearch()
    else
        InvScrLayoutLists()
    end if
    if name = "library"
        InvScrStartLibrary()
        return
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
    InvScrLibHide()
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
    InvScrLibHide()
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
    InvScrLibHide()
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
