' Pantalla de YouTube con Invidious (build 353): canal fijado por perfil, videos y listas públicas.
' Sin sesión. Lo que se guarda es sólo el canal fijado (id y handle) en la sección del perfil activo.

sub init()
    m.title = m.top.FindNode("invTitle")
    m.status = m.top.FindNode("invStatus")
    m.list = m.top.FindNode("invList")
    m.homeRows = m.top.FindNode("invHomeRows")
    m.menuLogo = m.top.FindNode("invMenuLogo")
    m.menuAnim = m.top.FindNode("invMenuAnim")
    m.focusSink = m.top.FindNode("invFocusSink")
    m.menuTitle = m.top.FindNode("invMenuTitle")
    m.menuInterp = m.top.FindNode("invMenuInterp")
    m.player = m.top.FindNode("invPlayer")
    m.keyboard = m.top.FindNode("invKeyboard")
    m.apiTask = m.top.FindNode("invApiTask")
    m.server = m.top.FindNode("invServer")
    m.serverRestartPending = false
    m.server.ObserveField("state", "OnInvServerState")
    m.memTimer = m.top.FindNode("memTimer")
    m.invLoadTimer = m.top.FindNode("invLoadTimer")
    m.retryQueue = []
    m.retryIndex = 0
    m.streamReachedPlaying = false
    m.backupAttempted = false
    m.pendingDashAction = "dashfiltered"
    m.sessionActive = false
    m.stack = []
    m.menuItems = []
    m.mode = ""
    m.channel = invalid
    m.profileId = ""
    m.pendingAction = ""
    m.pendingHandle = ""
    m.nowTitle = ""
    m.currentIndex = -1
    m.currentVideoId = ""
    m.currentIsLive = false
    m.currentInfo = invalid
    m.pendingDashId = ""
    m.list.ObserveField("itemSelected", "OnInvListSelected")
    m.homeRows.ObserveField("rowItemSelected", "OnInvHomeSelected")
    m.homeData = []
    m.homeFlat = []
    m.homeQueue = []
    m.rowsByTab = {}
    m.keyboard.ObserveField("result", "OnInvKeyboardResult")
    m.apiTask.ObserveField("result", "OnInvApiResult")
    m.apiTask.ObserveField("state", "OnInvApiTaskState")
    m.player.ObserveField("state", "OnInvPlayerState")
    m.player.ObserveField("pickVideo", "OnInvPickVideo")
    m.memTimer.ObserveField("fire", "OnInvMemTimer")
    m.invLoadTimer.ObserveField("fire", "OnInvLoadTimer")
    m.bgLoad = false
    m.loadNext = ""
    m.cacheVideos = invalid
    m.cachePlaylists = invalid
    m.menuBg = m.top.FindNode("invMenuBg")
    m.menuList = m.top.FindNode("invMenuList")
    m.content = m.top.FindNode("invContent")
    m.content.clippingRect = [0, -60, 1760, 1080]
    m.contentAnim = m.top.FindNode("invContentAnim")
    m.contentInterp = m.top.FindNode("invContentInterp")
    m.maintenanceGroup = m.top.FindNode("invMaintenanceGroup")
    m.maintenance = m.top.FindNode("invMaintenance")
    m.menuCatalog = {}
    menuEntries = [
        { key: "search", title: "Buscar", icon: "pkg:/images/nav/search.png" },
        { key: "home", title: "Inicio", icon: "pkg:/images/nav/home.png" },
        { key: "music", title: "Música", icon: "pkg:/images/nav/live.png" },
        { key: "movies", title: "Películas y programas", icon: "pkg:/images/nav/movies.png" },
        { key: "news", title: "Noticias", icon: "pkg:/images/nav/history.png" },
        { key: "gaming", title: "Videojuegos", icon: "pkg:/images/nav/anime.png" },
        { key: "subscriptions", title: "Suscripciones", icon: "pkg:/images/nav/series.png" },
        { key: "library", title: "Biblioteca", icon: "pkg:/images/nav/history.png" },
        { key: "account", title: "Cuenta", icon: "pkg:/images/nav/kids.png" },
        { key: "settings", title: "Ajustes", icon: "pkg:/images/nav/live.png" }
    ]
    for each entry in menuEntries
        it = CreateObject("roSGNode", "ContentNode")
        it.title = entry.title
        it.AddFields({ menuKey: entry.key, menuIcon: entry.icon, expanded: false, selected: false })
        m.menuCatalog[entry.key] = it
    end for
    ' Diez filas se crean una sola vez; compacto y expandido muestran los mismos diez accesos.
    m.menuRows = []
    m.menuIndex = 0
    for i = 0 to 9
        row = m.menuList.CreateChild("PraxiYouTubeMenuItem")
        row.translation = [0, i * 72]
        row.visible = false
        m.menuRows.Push(row)
    end for
    m.contentW = 1760
    m.searchKb = m.top.FindNode("invSearchKb")
    m.queryLabel = m.top.FindNode("invQueryLabel")
    m.recentTitle = m.top.FindNode("invRecentTitle")
    m.recentList = m.top.FindNode("invRecentList")
    m.tab = ""
    m.tabFocus = false
    InvScrMenuRefresh()
    m.tabSaves = {}
    m.tabFocus = false
    m.recents = []
    m.runAsBg = false
    m.pendingBg = false
    m.top.focusable = true
    m.searchKb.ObserveField("query", "OnInvSearchQuery")
    m.searchKb.ObserveField("submitRequested", "OnInvSearchSubmit")
    m.searchKb.ObserveField("focusResultsRequested", "OnInvSearchFocusResults")
    m.searchKb.ObserveField("focusRecentRequested", "OnInvSearchFocusRecent")
    m.searchKb.ObserveField("focusTopRequested", "OnInvSearchFocusTop")
    m.recentList.ObserveField("itemSelected", "OnInvRecentSelected")
end sub

function InvScrStr(val as Dynamic) as String
    if val = invalid then return ""
    if GetInterface(val, "ifString") <> invalid then return val
    return ""
end function

function Open() as Boolean
    m.profileId = PraxiYouTubeActiveProfileId()
    m.channel = PraxiInvChannelRead(m.profileId)
    m.sessionActive = true
    InvScrMemLog("entrar")
    InvScrStartServer()
    m.tab = ""
    m.tabFocus = false
    m.tabSaves = {}
    m.recents = InvScrRecentsLoad()
    InvScrSwitchTab("home")
    InvScrRestoreFocus()
    InvScrStartLoad()
    return true
end function

function Close() as Boolean
    Shutdown()
    m.top.action = "close"
    return true
end function

function Shutdown() as Boolean
    if m.sessionActive <> true
        m.top.visible = false
        m.top.SetFocus(false)
        return true
    end if
    InvScrStopAll()
    InvScrStopServer()
    InvScrMemLog("salir")
    m.sessionActive = false
    m.top.visible = false
    m.top.SetFocus(false)
    return true
end function

sub InvScrStopAll()
    if m.apiTask <> invalid then m.apiTask.control = "STOP"
    if m.memTimer <> invalid then m.memTimer.control = "stop"
    if m.invLoadTimer <> invalid then m.invLoadTimer.control = "stop"
    if m.menuAnim <> invalid then m.menuAnim.control = "stop"
    if m.contentAnim <> invalid then m.contentAnim.control = "stop"
    m.bgLoad = false
    m.runAsBg = false
    m.pendingBg = false
    m.loadNext = ""
    if m.player <> invalid
        m.player.CallFunc("HaltStream")
        m.player.visible = false
    end if
    if m.keyboard <> invalid then m.keyboard.visible = false
    if m.searchKb <> invalid
        m.searchKb.CallFunc("SetActive", false)
        m.searchKb.visible = false
    end if
    if m.list <> invalid
        m.list.visible = false
        m.list.content = invalid
    end if
    if m.homeRows <> invalid
        m.homeRows.visible = false
        m.homeRows.content = invalid
    end if
    if m.recentList <> invalid then m.recentList.visible = false
    if m.queryLabel <> invalid then m.queryLabel.visible = false
    if m.recentTitle <> invalid then m.recentTitle.visible = false
    if m.maintenanceGroup <> invalid then m.maintenanceGroup.visible = false
    if m.title <> invalid then m.title.visible = false
    if m.menuBg <> invalid then m.menuBg.width = 96
    if m.content <> invalid
        m.content.translation = [120, 60]
        m.content.clippingRect = [0, -60, 1760, 1080]
    end if
    if m.menuLogo <> invalid then m.menuLogo.visible = false
    if m.menuTitle <> invalid then m.menuTitle.visible = false
    if m.menuRows <> invalid
        for each row in m.menuRows
            row.focusPercent = 0.0
        end for
    end if
    m.stack = []
    m.menuItems = []
    m.homeData = []
    m.homeFlat = []
    m.homeQueue = []
    m.rowsByTab = {}
    m.tabSaves = {}
    m.recents = []
    m.tab = ""
    m.tabFocus = false
    m.mode = ""
    m.currentIndex = -1
    m.currentVideoId = ""
    m.currentIsLive = false
    m.currentInfo = invalid
    m.nowTitle = ""
    m.retryQueue = []
    m.retryIndex = 0
    m.streamReachedPlaying = false
    m.backupAttempted = false
    m.pendingDashAction = "dashfiltered"
    m.pendingAction = ""
    m.pendingHandle = ""
    m.cacheVideos = invalid
    m.cachePlaylists = invalid
    m.top.SetFocus(false)
end sub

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

' Muestra resultados sin apilar la vista anterior.
sub InvScrShowHomeRows(on as Boolean)
    m.homeRows.visible = on
    m.list.visible = not on
end sub

' Filas de cada pestaña (Principal y Búsqueda) para conservarlas al cambiar de pestaña.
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
    m.homeQueue = [
        { label: "Tendencias", q: "", trend: "default" },
        { label: "Videojuegos", q: "", trend: "gaming" },
        { label: "En vivo", q: "", trend: "livestreams" },
        { label: "Música", q: "música", trend: "" },
        { label: "Noticias", q: "noticias", trend: "" },
        { label: "Deportes", q: "deportes", trend: "" },
        { label: "Tecnología", q: "tecnología", trend: "" }
    ]
    InvScrHomeRender()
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

' Pide la siguiente categoría de Principal; una consulta a la vez.
sub InvScrHomeNext()
    if m.homeQueue.Count() = 0
        rows = m.rowsByTab["home"]
        if type(rows) <> "roArray" then rows = []
        if rows.Count() = 0 and m.tab = "home"
            m.status.text = "Esta instancia no devolvió categorías. Revisa la instancia en Ajustes de Praxi."
        end if
        return
    end if
    spec = m.homeQueue[0]
    m.homeQueue.Shift()
    InvScrRun("homerow", { input: spec.q, id: spec.label, channelId: spec.trend })
end sub

sub InvScrHandleHomeRow(res as Object)
    if res.ok = true
        if m.tab = "home" then m.status.text = ""
        InvScrHomeAddRow(InvScrStr(res.label), res.items)
    end if
    ' La cola continúa aunque el usuario cambie de pestaña durante una petición.
    InvScrHomeNext()
end sub

sub OnInvHomeSelected(event as Object)
    celda = event.GetData()
    if celda = invalid or celda.Count() < 2 then return
    flat = 0
    for r = 0 to celda[0] - 1
        flat = flat + m.homeData[r].items.Count()
    end for
    flat = flat + celda[1]
    if flat < 0 or flat >= m.homeFlat.Count() then return
    it = m.homeFlat[flat]
    if InvScrStr(it.kind) = "channel"
        m.nowTitle = InvScrStr(it.title)
        m.status.text = "Cargando videos del canal..."
        InvScrRun("videos", { channelId: InvScrStr(it.id) })
        return
    end if
    m.menuItems = m.homeFlat
    m.currentIndex = flat
    m.currentVideoId = InvScrStr(it.id)
    m.nowTitle = InvScrStr(it.title)
    InvScrRun("dashfiltered", { id: it.id })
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

' Región del contenido: siempre la del dispositivo Roku (cuenta Roku). No es ajustable en Praxi.
function InvScrContentRegion() as String
    region = ""
    dev = CreateObject("roDeviceInfo")
    if dev <> invalid then region = InvScrStr(dev.GetUserCountryCode())
    region = UCase(region.Trim())
    if Len(region) <> 2 then return ""
    return region
end function

' Idioma del contenido: el locale del dispositivo Roku (p. ej. "es_MX"); el API lo usa como hl.
function InvScrContentLang() as String
    lang = ""
    dev = CreateObject("roDeviceInfo")
    if dev <> invalid then lang = InvScrStr(dev.GetCurrentLocale())
    return lang
end function

sub InvScrRun(action as String, data as Object)
    ' Protección: limpiar estado de reproducción solo si no hay solicitud pendiente
    if (action = "dashfiltered" or action = "dashbackup") and m.apiTask.state <> "run"
        if m.player.visible = true
            m.player.CallFunc("HaltStream")
            m.player.visible = false
        end if
        m.retryQueue = []
        m.retryIndex = 0
    end if
    if m.apiTask.state = "run"
        if (action = "dashfiltered" or action = "dashbackup") and data.id <> invalid
            requestedId = InvScrStr(data.id)
            activeId = ""
            activeReq = m.apiTask.request
            if type(activeReq) = "roAssociativeArray" then activeId = InvScrStr(activeReq.id)
            if action = "dashfiltered" and requestedId = activeId
                m.pendingDashId = ""
            else
                m.pendingDashId = requestedId
                m.pendingDashAction = action
            end if
        else if action = "search"
            m.status.text = "Espera un momento y vuelve a buscar."
        else if action = "popular"
            m.status.text = "Espera un momento y vuelve a entrar en Principal."
        end if
        return
    end if
    if action = "dashfiltered" or action = "dashbackup" then m.pendingDashId = ""
    if action = "dashfiltered"
        m.currentIsLive = false
        m.backupAttempted = false
        m.streamReachedPlaying = false
        m.pendingDashAction = "dashfiltered"
    end if
    m.pendingBg = (m.runAsBg = true)
    m.pendingAction = action
    req = { action: action, channelId: "", id: "", input: "", wantXml: false, region: "", lang: "" }
    if action = "homerow" or action = "search"
        req.region = InvScrContentRegion()
        req.lang = InvScrContentLang()
    end if
    ' El manifiesto del servidor local sólo se pide cuando la opción de depuración está activa.
    if action = "dashfiltered" or action = "dashbackup" then req.wantXml = InvScrLocalServerOn()
    if data.channelId <> invalid then req.channelId = InvScrStr(data.channelId)
    if data.id <> invalid then req.id = InvScrStr(data.id)
    if data.input <> invalid then req.input = InvScrStr(data.input)
    if action <> "homerow" or m.tab = "home" then m.status.text = "Consultando la instancia..."
    m.apiTask.request = req
    m.apiTask.control = "RUN"
end sub

sub InvScrRunPendingDash()
    if m.pendingDashId = "" or m.apiTask.state = "run" then return
    requestedId = m.pendingDashId
    m.pendingDashId = ""
    if requestedId <> m.currentVideoId then return
    print "[Praxi][YouTube][Inv] consulta diferida id=" + requestedId
    pendingAction = m.pendingDashAction
    if pendingAction <> "dashbackup" then pendingAction = "dashfiltered"
    InvScrRun(pendingAction, { id: requestedId })
end sub

sub OnInvApiTaskState()
    if m.apiTask.state <> "run" then InvScrRunPendingDash()
end sub

sub OnInvListSelected(event as Object)
    idx = event.GetData()
    if idx = invalid or idx < 0 or idx >= m.menuItems.Count() then return
    it = m.menuItems[idx]
    kind = InvScrStr(it.kind)
    if m.bgLoad = true and (kind = "videos" or kind = "lists" or kind = "reload")
        m.status.text = "Espera, cargando videos y listas del canal..."
        return
    end if
    if kind = "back"
        Close()
    else if kind = "reload"
        InvScrStartLoad()
    else if kind = "pin"
        m.keyboard.CallFunc("Open", "")
        m.keyboard.SetFocus(true)
    else if kind = "unpin"
        PraxiInvChannelClear(m.profileId)
        m.channel = invalid
        m.cacheVideos = invalid
        m.cachePlaylists = invalid
        InvScrShowMainMenu()
        m.status.text = "Canal quitado."
    else if kind = "videos"
        m.nowTitle = "Videos del canal"
        if m.cacheVideos <> invalid
            InvScrShowList(m.nowTitle, m.cacheVideos, "videos")
        else
            InvScrRun("videos", { channelId: m.channel.id })
        end if
    else if kind = "lists"
        m.nowTitle = "Listas públicas"
        if m.cachePlaylists <> invalid
            InvScrShowList(m.nowTitle, m.cachePlaylists, "playlists")
        else
            InvScrRun("playlists", { channelId: m.channel.id })
        end if
    else if kind = "channel"
        m.nowTitle = InvScrStr(it.title)
        m.status.text = "Cargando videos del canal..."
        InvScrRun("videos", { channelId: InvScrStr(it.id) })
    else if kind = "playlist"
        m.nowTitle = InvScrStr(it.label)
        InvScrRun("playlist", { id: it.id })
    else if kind = "video"
        m.currentIndex = idx
        m.currentVideoId = InvScrStr(it.id)
        m.nowTitle = InvScrStr(it.label)
        InvScrRun("dashfiltered", { id: it.id })
    end if
end sub

sub OnInvKeyboardResult()
    res = m.keyboard.result
    if res = invalid then return
    m.list.SetFocus(true)
    if res.accepted <> true
        m.status.text = "Cambio de canal cancelado."
        return
    end if
    text = InvScrStr(res.text).Trim()
    if text = ""
        m.status.text = "Escribe un handle o un ID de canal."
        return
    end if
    m.pendingHandle = text
    InvScrRun("resolve", { input: text })
end sub

sub OnInvApiResult()
    res = m.apiTask.result
    if res = invalid then return
    if (InvScrStr(res.action) = "dashfiltered" or InvScrStr(res.action) = "dashbackup") and InvScrStr(res.videoId) <> m.currentVideoId
        print "[Praxi][YouTube][Inv] respuesta obsoleta descartada solicitado=" + InvScrStr(res.videoId) + " actual=" + m.currentVideoId
        InvScrRunPendingDash()
        return
    end if
    if m.pendingBg = true
        InvScrHandleLoad(res)
        InvScrRunPendingDash()
        return
    end if
    if res.action = "search"
        InvScrSearchResult(res)
        InvScrRunPendingDash()
        return
    end if
    if res.action = "popular"
        InvScrHandlePopular(res)
        InvScrRunPendingDash()
        return
    end if
    if res.action = "homerow"
        InvScrHandleHomeRow(res)
        InvScrRunPendingDash()
        return
    end if
    if res.action = "dashfiltered" or res.action = "dashbackup"
        if res.backupAttempted = true or InvScrStr(res.instance) = "https://invidious.nerdvpn.de" then m.backupAttempted = true
    end if
    if res.ok <> true
        m.status.text = InvScrStr(res.error)
        if res.action = "dashbackup" or (res.action = "dashfiltered" and res.backupAttempted = true)
            InvScrStopPlayer()
        end if
        InvScrRunPendingDash()
        return
    end if
    if res.action = "resolve"
        InvScrSaveChannel(InvScrStr(res.channelId))
    else if res.action = "dashfiltered" or res.action = "dashbackup"
        InvScrPlayFiltered(res)
    else if res.action = "videos"
        InvScrShowList(m.nowTitle, res.items, "videos")
    else if res.action = "playlists"
        InvScrShowList(m.nowTitle, res.items, "playlists")
    else if res.action = "playlist"
        InvScrShowList(m.nowTitle, res.items, "playlist")
    end if
    InvScrRunPendingDash()
end sub

sub InvScrSaveChannel(channelId as String)
    if channelId = ""
        m.status.text = "No se pudo resolver el canal."
        return
    end if
    ch = { id: channelId, handle: m.pendingHandle, name: m.pendingHandle }
    if PraxiInvChannelWrite(m.profileId, ch) <> true
        m.status.text = "No se pudo guardar el canal."
        return
    end if
    m.channel = ch
    InvScrShowMainMenu()
    InvScrStartLoad()
end sub

sub InvScrPlay(url as String, streamFormat as String)
    m.streamReachedPlaying = false
    if url = ""
        m.status.text = "No hay URL de reproducción."
        return
    end if
    print "[Praxi][YouTube][Inv] reproduce titulo=" + InvScrStr(m.nowTitle) + " formato=" + UCase(streamFormat)
    ua = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36"
    desc = ""
    related = []
    queue = []
    secs = 0
    if m.currentInfo <> invalid
        if m.currentInfo.length <> invalid then secs = m.currentInfo.length
        desc = InvScrStr(m.currentInfo.description)
        if type(m.currentInfo.related) = "roArray" then related = m.currentInfo.related
        if type(m.currentInfo.queue) = "roArray" then queue = m.currentInfo.queue
    end if
    args = { url: url, streamFormat: streamFormat, title: InvScrStr(m.nowTitle), userAgent: ua, videoId: InvScrStr(m.currentVideoId), profileId: InvScrStr(m.profileId), description: desc, related: related, queue: queue, length: secs, isLive: m.currentIsLive }
    m.player.visible = true
    m.memTimer.control = "start"
    m.player.CallFunc("PlayStream", args)
end sub

function InvScrHostOf(url as String) as String
    parts = url.Split("/")
    if parts.Count() >= 3 then return parts[2]
    return ""
end function

sub InvScrStopPlayer()
    m.memTimer.control = "stop"
    m.pendingDashId = ""
    m.retryQueue = []
    m.retryIndex = 0
    m.currentIsLive = false
    m.player.CallFunc("HaltStream")
    m.player.visible = false
    InvScrRestoreFocus()
end sub

sub InvScrStartServer()
    if m.server = invalid or not InvScrLocalServerOn() then return
    if m.server.state = "run"
        ' Si la sesión anterior está cerrando, esperar a que libere el socket.
        if m.server.stopRequested = true then m.serverRestartPending = true
        return
    end if
    m.serverRestartPending = false
    m.server.stopRequested = false
    m.server.control = "RUN"
end sub

sub InvScrStopServer()
    if m.server = invalid then return
    m.serverRestartPending = false
    if m.server.state = "run"
        ' Cierre cooperativo: la Task sale del bucle y cierra conexiones y socket.
        ' No usar control = "STOP", porque interrumpe esa limpieza.
        m.server.stopRequested = true
    end if
end sub

sub OnInvServerState(event as Object)
    if m.server = invalid or m.server.state = "run" then return
    if m.sessionActive = true and m.serverRestartPending = true
        m.serverRestartPending = false
        InvScrStartServer()
    end if
end sub

' Añade alternativas distintas; evita repetir la fuente principal o una URL ya en la cola.
sub InvScrRetryAdd(url as String, streamFormat as String, primaryUrl as String)
    if url = "" or url = primaryUrl then return
    for each existing in m.retryQueue
        if type(existing) = "roAssociativeArray" and InvScrStr(existing.url) = url then return
    end for
    m.retryQueue.Push({ url: url, format: streamFormat })
end sub

' Prioridad de reproducción: HLS de Invidious; DASH directo y manifiesto local como alternativas.
sub InvScrPlayFiltered(res as Object)
    m.retryQueue = []
    m.retryIndex = 0
    if res.backupAttempted = true or InvScrStr(res.instance) = "https://invidious.nerdvpn.de" then m.backupAttempted = true
    if InvScrStr(m.nowTitle) = "" then m.nowTitle = InvScrStr(res.title)
    m.currentIsLive = (res.isLive = true)
    liveLength = res.length
    if m.currentIsLive then liveLength = 0
    m.currentInfo = { title: InvScrStr(res.title), description: InvScrStr(res.description), related: res.related, queue: InvScrQueue(), length: liveLength }
    xmlText = InvScrStr(res.xml)
    hls = InvScrStr(res.hlsUrl)
    direct = InvScrStr(res.directUrl)
    localUrl = InvScrStr(res.localUrl)
    if direct = "" then direct = InvScrStr(res.url)
    localReady = (not m.currentIsLive and InvScrLocalServerOn() and xmlText <> "" and m.server.listening = true)
    localManifest = "http://127.0.0.1:8899/dash.mpd"
    if localReady then m.server.manifestText = xmlText

    if m.currentIsLive
        if hls <> ""
            InvScrPlay(hls, "hls")
        else if localUrl <> ""
            ' Directo sin HLS: primero local=true (Invidious sirve los segmentos); luego el enlace directo original.
            print "[Praxi][YouTube][Inv] emisión DASH: primer intento con local=true."
            InvScrRetryAdd(direct, "dash", localUrl)
            InvScrPlay(localUrl, "dash")
        else if direct <> ""
            InvScrPlay(direct, "dash")
        else
            m.status.text = "La emisión no tiene un flujo HLS o DASH válido."
        end if
        return
    end if

    if hls <> ""
        InvScrRetryAdd(direct, "dash", hls)
        if localReady
            InvScrRetryAdd(localManifest, "dash", hls)
        else
            InvScrRetryAdd(localUrl, "dash", hls)
        end if
        InvScrPlay(hls, "hls")
        return
    end if

    if localReady
        InvScrRetryAdd(direct, "dash", localManifest)
        InvScrRetryAdd(localUrl, "dash", localManifest)
        InvScrPlay(localManifest, "dash")
    else
        InvScrRetryAdd(localUrl, "dash", direct)
        InvScrPlay(direct, "dash")
    end if
end sub

sub InvScrMemLog(etapa as String)
    mon = CreateObject("roAppMemoryMonitor")
    if mon = invalid then return
    print "[Praxi][YouTube][Inv][MEM] " + etapa + " disponible=" + InvScrNumText(mon.GetChannelAvailableMemory()) + " KB uso=" + InvScrNumText(mon.GetMemoryLimitPercent()) + "%"
end sub

function InvScrNumText(val as Dynamic) as String
    if val = invalid then return "n/d"
    if GetInterface(val, "ifInt") <> invalid then return val.ToStr()
    return "n/d"
end function

function InvScrLocalServerOn() as Boolean
    ' Predeterminado: activado. Sólo se desactiva si el usuario lo guardó en false.
    if m.profileId = "" then return true
    section = CreateObject("roRegistrySection", "PraxiYouTube_" + m.profileId)
    if section = invalid then return true
    raw = section.Read("user_prefs")
    if raw = invalid or raw = "" then return true
    parsed = ParseJson(raw)
    if parsed = invalid or Type(parsed) <> "roAssociativeArray" then return true
    if parsed.DoesExist("dev.invidious_local_server") <> true then return true
    return parsed["dev.invidious_local_server"] <> false
end function

function InvScrAutoplayOn() as Boolean
    if m.profileId = "" then return true
    section = CreateObject("roRegistrySection", "PraxiYouTube_" + m.profileId)
    if section = invalid then return true
    raw = section.Read("user_prefs")
    if raw = invalid or raw = "" then return true
    parsed = ParseJson(raw)
    if parsed = invalid or Type(parsed) <> "roAssociativeArray" then return true
    if parsed.DoesExist("playback.autoplay") <> true then return true
    return parsed["playback.autoplay"] <> false
end function

function InvScrNextIndex() as Integer
    i = m.currentIndex + 1
    while i >= 0 and i < m.menuItems.Count()
        if InvScrStr(m.menuItems[i].kind) = "video" then return i
        i = i + 1
    end while
    return -1
end function

sub InvScrAfterFinished()
    if InvScrAutoplayOn()
        nxt = InvScrNextIndex()
        if m.currentIndex >= 0 and nxt >= 0
            m.memTimer.control = "stop"
            m.currentIndex = nxt
            m.currentVideoId = InvScrStr(m.menuItems[nxt].id)
            m.nowTitle = InvScrStr(m.menuItems[nxt].label)
            m.status.text = "Siguiente video..."
            InvScrRun("dashfiltered", { id: m.currentVideoId })
            return
        end if
        ' Video elegido desde los sugeridos: continúa con el primer sugerido del video actual.
        if m.currentIndex < 0 and InvScrRelatedCount() > 0
            first = m.currentInfo.related[0]
            InvScrPlaySuggested(InvScrStr(first.id), InvScrStr(first.title))
            return
        end if
    end if
    InvScrStopPlayer()
end sub

function InvScrRelatedCount() as Integer
    if m.currentInfo = invalid then return 0
    if type(m.currentInfo.related) <> "roArray" then return 0
    return m.currentInfo.related.Count()
end function

sub InvScrPlaySuggested(id as String, title as String)
    if id = "" then return
    m.memTimer.control = "stop"
    m.currentIndex = -1
    m.currentVideoId = id
    m.nowTitle = title
    m.status.text = "Cargando video sugerido..."
    InvScrRun("dashfiltered", { id: id })
end sub

' El reproductor avisa cuando el usuario elige un video sugerido.
sub OnInvPickVideo()
    pick = m.player.pickVideo
    if type(pick) <> "roAssociativeArray" then return
    if InvScrStr(pick.source) = "queue"
        m.memTimer.control = "stop"
        m.currentIndex = pick.index
        m.currentVideoId = InvScrStr(pick.id)
        m.nowTitle = InvScrStr(pick.title)
        m.status.text = "Cargando video de la lista..."
        InvScrRun("dashfiltered", { id: m.currentVideoId })
        return
    end if
    InvScrPlaySuggested(InvScrStr(pick.id), InvScrStr(pick.title))
end sub

' Cola de reproducción: sólo si el video viene de una playlist. Son los siguientes videos de la lista (máximo 10).
function InvScrQueue() as Object
    cola = []
    if m.mode <> "playlist" or m.currentIndex < 0 then return cola
    i = m.currentIndex + 1
    while i < m.menuItems.Count() and cola.Count() < 10
        it = m.menuItems[i]
        if InvScrStr(it.kind) = "video"
            cola.Push({ id: InvScrStr(it.id), title: InvScrStr(it.title), thumb: InvScrStr(it.thumb), author: InvScrStr(it.sub), meta: InvScrStr(it.meta), index: i })
        end if
        i = i + 1
    end while
    return cola
end function

' Carga en segundo plano de videos y listas del canal fijado (al entrar y con «Recargar»).
' Se encadena con un temporizador para no chocar con la tarea de API que aún está terminando.
sub InvScrStartLoad()
    m.cacheVideos = invalid
    m.cachePlaylists = invalid
    m.bgLoad = false
    if m.channel = invalid then return
    m.bgLoad = true
    m.loadNext = "videos"
    m.status.text = "Cargando videos y listas del canal..."
    m.invLoadTimer.control = "stop"
    m.invLoadTimer.control = "start"
end sub

sub OnInvLoadTimer()
    if m.bgLoad <> true or m.channel = invalid then return
    m.runAsBg = true
    InvScrRun(m.loadNext, { channelId: InvScrStr(m.channel.id) })
    m.runAsBg = false
end sub

' Principal: videos populares. Si fallan, muestra los videos del canal fijado; si no hay canal, indica el error.
sub InvScrHandlePopular(res as Object)
    okText = "no"
    if res.ok = true then okText = "si"
    print "[Praxi][YouTube][Inv] populares ok=" + okText + " items=" + res.items.Count().ToStr() + " error=" + InvScrStr(res.error)
    if m.tab <> "home" then return
    if res.ok = true
        if res.items.Count() = 0
            m.status.text = "Esta instancia no devolvió videos populares."
            return
        end if
        m.status.text = ""
        InvScrShowHomeRows(true)
        InvScrHomeAddRow("Recomendados", res.items)
        InvScrHomeNext()
        return
    end if
    if m.channel <> invalid and m.channel.id <> invalid
        m.status.text = "Recomendados no disponibles (" + InvScrStr(res.error) + "). Mostrando los videos del canal fijado."
        m.nowTitle = "Principal"
        InvScrRun("videos", { channelId: InvScrStr(m.channel.id) })
        return
    end if
    m.status.text = "No se pudieron cargar los recomendados: " + InvScrStr(res.error) + " Usa Búsqueda o Mis listas."
end sub

sub InvScrHandleLoad(res as Object)
    if res.ok <> true
        m.bgLoad = false
        if m.tab = "lists" then m.status.text = "No se pudo cargar el canal: " + InvScrStr(res.error)
        return
    end if
    if res.action = "videos"
        m.cacheVideos = res.items
        m.loadNext = "playlists"
        m.invLoadTimer.control = "stop"
        m.invLoadTimer.control = "start"
        return
    end if
    if res.action = "playlists"
        m.cachePlaylists = res.items
        m.bgLoad = false
        if m.tab = "lists"
            if m.mode = "menu" then InvScrShowMainMenu()
            m.status.text = InvScrChannelLine()
        end if
    end if
end sub

function InvScrTryBackup() as Boolean
    if m.backupAttempted = true or m.currentVideoId = "" then return false
    m.backupAttempted = true
    print "[Praxi][YouTube][Inv] alternativas agotadas; se consulta instancia de respaldo id=" + m.currentVideoId
    m.status.text = "Probando otra instancia de reproducción..."
    InvScrRun("dashbackup", { id: m.currentVideoId })
    return true
end function

function InvScrRetryNext() as Boolean
    if m.retryIndex < 0 then m.retryIndex = 0
    while m.retryIndex < m.retryQueue.Count()
        alt = m.retryQueue[m.retryIndex]
        m.retryIndex = m.retryIndex + 1
        if type(alt) = "roAssociativeArray" and InvScrStr(alt.url) <> ""
            print "[Praxi][YouTube][Inv] fallo de flujo; se prueba alternativa formato=" + UCase(InvScrStr(alt.format))
            m.status.text = "Reintentando con un formato alternativo..."
            InvScrPlay(InvScrStr(alt.url), InvScrStr(alt.format))
            return true
        end if
    end while
    return false
end function

sub OnInvMemTimer()
    InvScrMemLog("video")
end sub

sub OnInvPlayerState()
    st = InvScrStr(m.player.state)
    print "[Praxi][YouTube][Inv] estado=" + st + " titulo=" + InvScrStr(m.nowTitle) + " codigo=" + m.player.errorCode.ToStr() + " mensaje=" + InvScrStr(m.player.errorMessage)
    if st = "playing"
        m.streamReachedPlaying = true
        print "[Praxi][YouTube][Inv] reproduccion confirmada id=" + m.currentVideoId
        return
    end if
    if st = "finished" and m.streamReachedPlaying <> true
        print "[Praxi][YouTube][Inv] finalizacion prematura; el flujo nunca llego a playing id=" + m.currentVideoId
        if InvScrRetryNext() then return
        if InvScrTryBackup() then return
        m.status.text = "El flujo terminó antes de iniciar la reproducción."
        InvScrStopPlayer()
        return
    end if
    if st = "error"
        ' Protección: ignorar eventos de error si el contexto del video ya fue limpiado
        if InvScrStr(m.nowTitle) = "" then 
            InvScrStopPlayer()
            return
        end if
        if InvScrRetryNext() then return
        if InvScrTryBackup() then return
        m.status.text = "No se pudo reproducir el video (código " + m.player.errorCode.ToStr() + ")."
        InvScrStopPlayer()
        return
    end if
    if st = "finished"
        if m.currentIsLive
            if InvScrRetryNext() then return
            if InvScrTryBackup() then return
            m.status.text = "La emisión terminó o dejó de estar disponible."
            InvScrStopPlayer()
            return
        end if
        InvScrAfterFinished()
    end if
end sub

' ---------- Pestañas: Mis listas y Búsqueda ----------

' La línea de canal ya no se muestra en el módulo; el estado queda vacío salvo errores.
function InvScrChannelLine() as String
    return ""
end function

' Inicio: videos populares de la instancia, a ancho completo.
sub InvScrStartHome()
    m.title.visible = false
    m.maintenanceGroup.visible = false
    m.stack = []
    m.mode = "home"
    m.nowTitle = "Principal"
    m.title.text = "Principal"
    m.status.text = ""
    InvScrShowHomeRows(true)
    InvScrHomeStart()
    InvScrHomeNext()
end sub

sub InvScrSaveTab()
    if m.tab = "" then return
    savedStatus = InvScrStr(m.status.text)
    if m.tab = "home" and m.apiTask.state = "run" and m.pendingAction = "homerow" then savedStatus = ""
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
    if name <> "search" and name <> "home"
        InvScrShowMaintenance(name)
        return
    end if
    st = m.tabSaves[name]
    if st = invalid
        if name = "search"
            InvScrShowSearchStart()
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
    InvScrShowHomeRows(name = "home" or name = "search")
end sub

function InvScrMenuKeys() as Object
    return ["search", "home", "music", "movies", "news", "gaming", "subscriptions", "library", "account", "settings"]
end function

function InvScrTabIndex(name as String) as Integer
    keys = InvScrMenuKeys()
    for i = 0 to keys.Count() - 1
        if keys[i] = name then return i
    end for
    for i = 0 to keys.Count() - 1
        if keys[i] = "home" then return i
    end for
    return 0
end function

sub InvScrSetTabHighlight()
    m.menuIndex = InvScrTabIndex(m.tab)
    InvScrApplyMenuWidth()
    InvScrMenuRefresh()
    InvScrMenuFocusRows()
end sub

' Las diez filas mantienen los mismos iconos en compacto y expandido; sólo cambia la visibilidad de las etiquetas.
sub InvScrMenuRefresh()
    if m.menuCatalog = invalid or m.menuRows = invalid then return
    keys = InvScrMenuKeys()
    m.menuVisibleKeys = keys
    selectedKey = m.tab
    found = false
    for each key in keys
        if key = selectedKey then found = true
    end for
    if not found then selectedKey = "home"
    for i = 0 to m.menuRows.Count() - 1
        row = m.menuRows[i]
        if i < keys.Count()
            key = keys[i]
            item = m.menuCatalog[key]
            item.expanded = (m.tabFocus = true)
            item.selected = (key = selectedKey)
            row.itemContent = item
            row.translation = [0, i * 72]
            row.visible = true
        else
            row.visible = false
        end if
    end for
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
' El menú y el área de contenido se animan en paralelo: el contenido nunca queda debajo del menú.
sub InvScrAnimateMenu(target as Float)
    from = m.menuBg.width
    if from <> target
        m.menuAnim.control = "stop"
        m.menuInterp.keyValue = [from, target]
        m.menuAnim.control = "start"
    end if
end sub

sub InvScrAnimateContent(target as Object)
    from = m.content.translation
    if from[0] = target[0] and from[1] = target[1] then return
    m.contentAnim.control = "stop"
    m.contentInterp.keyValue = [from, target]
    m.contentAnim.control = "start"
end sub

sub InvScrApplyMenuWidth()
    expanded = (m.tabFocus = true)
    if expanded
        InvScrAnimateMenu(360)
        InvScrAnimateContent([384, 60])
        ' Recorta el viewport; no cambia tamaños, itemSize, contenido ni URL de las tarjetas.
        m.content.clippingRect = [0, -60, 1496, 1080]
    else
        InvScrAnimateMenu(96)
        InvScrAnimateContent([120, 60])
        m.content.clippingRect = [0, -60, 1760, 1080]
    end if
    m.menuLogo.visible = expanded
    m.menuTitle.visible = expanded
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

sub InvScrFocusTabs()
    InvScrFocusMenu()
end sub
sub InvScrFocusMenu()
    m.tabFocus = true
    m.searchKb.CallFunc("SetActive", false)
    m.menuIndex = InvScrTabIndex(m.tab)
    InvScrSetTabHighlight()
    InvScrMenuFocusRows()
    m.focusSink.SetFocus(true)
end sub

' Resalta solo la fila con foco del menú (fila fija; el foco no mueve la lista).
sub InvScrMenuFocusRows()
    if m.menuRows = invalid then return
    for i = 0 to m.menuRows.Count() - 1
        if m.menuRows[i].visible = true and i = m.menuIndex and m.tabFocus = true
            m.menuRows[i].focusPercent = 1.0
        else
            m.menuRows[i].focusPercent = 0.0
        end if
    end for
end sub

sub InvScrMenuSelect(idx as Integer)
    names = InvScrMenuKeys()
    if idx < 0 or idx >= names.Count() then return
    InvScrSwitchTab(names[idx])
    m.tabFocus = false
    InvScrSetTabHighlight()
    InvScrMenuFocusRows()
    InvScrFocusContent()
end sub

sub InvScrFocusContent()
    if m.maintenanceGroup.visible = true
        m.maintenanceGroup.SetFocus(true)
    else if m.tab = "search"
        InvScrFocusKeyboard()
    else if m.homeRows.visible = true
        m.homeRows.SetFocus(true)
    else
        m.list.SetFocus(true)
    end if
end sub

sub InvScrFocusKeyboard()
    m.searchKb.CallFunc("SetActive", true)
end sub

sub InvScrRestoreFocus()
    if m.tabFocus = true
        m.focusSink.SetFocus(true)
    else
        InvScrFocusContent()
    end if
end sub

function InvScrKeyTabs(key as String) as Boolean
    if key = "back"
        Close()
        return true
    end if
    if key = "right"
        m.tabFocus = false
        InvScrSetTabHighlight()
        InvScrFocusContent()
        return true
    end if
    if key = "up"
        if m.menuIndex > 0 then m.menuIndex = m.menuIndex - 1
        InvScrMenuFocusRows()
        return true
    end if
    if key = "down"
        if m.menuIndex < m.menuVisibleKeys.Count() - 1 then m.menuIndex = m.menuIndex + 1
        InvScrMenuFocusRows()
        return true
    end if
    if key = "OK"
        InvScrMenuSelect(m.menuIndex)
        return true
    end if
    if key = "left" then return true
    return false
end function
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
    m.homeRows.SetFocus(true)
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
        if m.tab = "search" then m.status.text = InvScrStr(res.error)
        return
    end if
    ' Si el usuario cambió de pestaña durante la consulta, los resultados se guardan para la búsqueda.
    if m.tab <> "search"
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

' Recientes: hasta ocho búsquedas por perfil, en la sección PraxiYouTube_<id> (campos inv_search_count e inv_search_N).
function InvScrRecentsLoad() as Object
    terms = []
    section = PraxiYouTubeProfileSection(m.profileId)
    if section = invalid then return terms
    count = Val(section.Read("inv_search_count"))
    if count < 0 then count = 0
    if count > 8 then count = 8
    for i = 0 to count - 1
        t = InvScrStr(section.Read("inv_search_" + i.ToStr())).Trim()
        if t <> "" then terms.Push(t)
    end for
    return terms
end function

sub InvScrRecentsSave(terms as Object)
    section = PraxiYouTubeProfileSection(m.profileId)
    if section = invalid then return
    oldCount = Val(section.Read("inv_search_count"))
    if oldCount < 0 then oldCount = 0
    if oldCount > 8 then oldCount = 8
    count = terms.Count()
    for i = 0 to 7
        key = "inv_search_" + i.ToStr()
        if i < count
            section.Write(key, terms[i])
        else if i < oldCount
            section.Delete(key)
        end if
    end for
    section.Write("inv_search_count", count.ToStr())
    section.Flush()
end sub

sub InvScrRecentAdd(term as String)
    updated = [term]
    for each old in m.recents
        if LCase(old) <> LCase(term) and updated.Count() < 8 then updated.Push(old)
    end for
    m.recents = updated
    InvScrRecentsSave(updated)
    InvScrRenderRecents()
end sub

sub InvScrRenderRecents()
    content = CreateObject("roSGNode", "ContentNode")
    for each t in m.recents
        row = content.CreateChild("ContentNode")
        row.title = t
    end for
    m.recentList.content = content
    if m.recents.Count() = 0
        m.recentTitle.text = "Sin búsquedas recientes"
    else
        m.recentTitle.text = "Búsquedas recientes"
    end if
end sub

function OnKeyEvent(key as String, press as Boolean) as Boolean
    if press <> true then return false
    if m.player.visible = true
        if key = "back"
            InvScrStopPlayer()
            return true
        end if
        return false
    end if
    if m.tabFocus = true then return InvScrKeyTabs(key)
    if key = "back"
        if m.keyboard.visible = true then return false
        if m.stack.Count() > 0
            InvScrPop()
            return true
        end if
        Close()
        return true
    end if
    if key = "up"
        if m.tab = "search" and m.list.hasFocus() and m.list.itemFocused <= 0
            InvScrFocusKeyboard()
            return true
        end if
        if m.tab = "search" and m.recentList.hasFocus()
            InvScrFocusKeyboard()
            return true
        end if
        if m.tab = "search" and m.homeRows.hasFocus()
            InvScrFocusKeyboard()
            return true
        end if
    end if
    if key = "left" and m.tab = "search" and m.recentList.hasFocus()
        InvScrFocusKeyboard()
        return true
    end if
    if key = "left" and (m.list.hasFocus() or m.recentList.hasFocus() or m.homeRows.hasFocus() or m.maintenanceGroup.hasFocus())
        InvScrFocusMenu()
        return true
    end if
    return false
end function
