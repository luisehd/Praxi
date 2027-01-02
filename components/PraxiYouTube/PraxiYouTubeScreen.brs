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
    m.memTimer = m.top.FindNode("memTimer")
    m.liveTimer = m.top.FindNode("liveTimer")
    m.invBufferTimer = m.top.FindNode("invBufferTimer")
    m.liveApiTask = m.top.FindNode("invLiveTask")
    m.listTask = m.top.FindNode("invHomeTask")
    m.libRows = m.top.FindNode("invLibRows")
    m.grid = m.top.FindNode("invGrid")
    m.zoomTimer = m.top.FindNode("invZoomTimer")
    m.zoomHome = InvZoomNew(m.homeRows)
    m.zoomLib = InvZoomNew(m.libRows)
    m.zoomStates = [m.zoomHome, m.zoomLib]
    InvScrPlaybackInitialize()
    m.invLoadTimer = m.top.FindNode("invLoadTimer")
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
    m.homeData = []
    m.homeFlat = []
    m.rowsByTab = {}
    m.listQueue = []
    m.listBusy = false
    m.listGen = 0
    m.shortsPending = false
    m.homeNext = 0
    m.homeRowsInFlight = 0
    m.homeSpecs = []
    m.homeOk = 0
    m.homeFail = 0
    m.homeTimer = invalid
    m.bgLoad = false
    m.loadNext = ""
    m.cacheVideos = invalid
    m.cachePlaylists = invalid
    m.channels = []
    m.libData = invalid
    m.libShown = []
    m.libPending = 0
    m.gridGen = 0
    m.gridId = ""
    m.gridTitle = ""
    m.gridItems = []
    m.gridSeen = {}
    m.gridPage = 0
    m.gridRaw = 0
    m.gridTotal = 0
    m.gridMore = false
    m.gridLoading = false
    m.gridPendingJump = -1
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
        { key: "library", title: "Biblioteca", icon: "pkg:/images/nav/history.png" },
        { key: "shorts", title: "Shorts", icon: "pkg:/images/nav/movies.png" },
        { key: "music", title: "Música", icon: "pkg:/images/nav/live.png" },
        { key: "movies", title: "Películas y programas", icon: "pkg:/images/nav/movies.png" },
        { key: "news", title: "Noticias", icon: "pkg:/images/nav/history.png" },
        { key: "gaming", title: "Videojuegos", icon: "pkg:/images/nav/anime.png" },
        { key: "subscriptions", title: "Suscripciones", icon: "pkg:/images/nav/series.png" },
        { key: "account", title: "Cuenta", icon: "pkg:/images/nav/kids.png" },
        { key: "settings", title: "Ajustes", icon: "pkg:/images/nav/live.png" }
    ]
    for each entry in menuEntries
        it = CreateObject("roSGNode", "ContentNode")
        it.title = entry.title
        it.AddFields({ menuKey: entry.key, menuIcon: entry.icon, expanded: false, selected: false })
        m.menuCatalog[entry.key] = it
    end for
    ' Once filas se crean una sola vez; compacto y expandido muestran los mismos once accesos.
    m.menuRows = []
    m.menuIndex = 0
    for i = 0 to 10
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
    m.tabActual = ""
    m.tabFocus = false
    InvScrMenuRefresh()
    m.tabSaves = {}
    m.tabFocus = false
    m.recents = []
    m.runAsBg = false
    m.pendingBg = false
    m.top.focusable = true
end sub

' Observadores del módulo: se conectan al entrar y se desconectan al salir, para no dejar nada activo fuera de pantalla.
sub InvScrObserveAll()
    InvScrUnobserveAll()
    m.list.ObserveField("itemSelected", "OnInvListSelected")
    m.homeRows.ObserveField("rowItemSelected", "OnInvHomeSelected")
    m.homeRows.ObserveField("rowItemFocused", "OnInvHomeFocus")
    m.homeRows.ObserveField("predictedRow", "OnInvHomePredict")
    m.keyboard.ObserveField("result", "OnInvKeyboardResult")
    m.apiTask.ObserveField("result", "OnInvApiResult")
    m.apiTask.ObserveField("state", "OnInvApiTaskState")
    m.listTask.ObserveField("result", "OnInvHomeResult")
    m.listTask.ObserveField("state", "OnInvHomeTaskState")
    m.invLoadTimer.ObserveField("fire", "OnInvLoadTimer")
    m.searchKb.ObserveField("query", "OnInvSearchQuery")
    m.searchKb.ObserveField("submitRequested", "OnInvSearchSubmit")
    m.searchKb.ObserveField("focusResultsRequested", "OnInvSearchFocusResults")
    m.searchKb.ObserveField("focusRecentRequested", "OnInvSearchFocusRecent")
    m.searchKb.ObserveField("focusTopRequested", "OnInvSearchFocusTop")
    m.recentList.ObserveField("itemSelected", "OnInvRecentSelected")
    m.libRows.ObserveField("rowItemSelected", "OnInvLibSelected")
    m.libRows.ObserveField("rowItemFocused", "OnInvLibFocus")
    m.libRows.ObserveField("predictedRow", "OnInvLibPredict")
    m.zoomTimer.ObserveField("fire", "OnInvZoomTick")
    m.grid.ObserveField("itemSelected", "OnInvGridSelected")
    m.grid.ObserveField("itemFocused", "OnInvGridFocus")
    InvScrPlaybackObserve()
end sub

sub InvScrUnobserveAll()
    m.list.UnobserveField("itemSelected")
    m.homeRows.UnobserveField("rowItemSelected")
    m.homeRows.UnobserveField("rowItemFocused")
    m.homeRows.UnobserveField("predictedRow")
    m.keyboard.UnobserveField("result")
    m.apiTask.UnobserveField("result")
    m.apiTask.UnobserveField("state")
    m.listTask.UnobserveField("result")
    m.listTask.UnobserveField("state")
    m.invLoadTimer.UnobserveField("fire")
    m.searchKb.UnobserveField("query")
    m.searchKb.UnobserveField("submitRequested")
    m.searchKb.UnobserveField("focusResultsRequested")
    m.searchKb.UnobserveField("focusRecentRequested")
    m.searchKb.UnobserveField("focusTopRequested")
    m.recentList.UnobserveField("itemSelected")
    m.libRows.UnobserveField("rowItemSelected")
    m.libRows.UnobserveField("rowItemFocused")
    m.libRows.UnobserveField("predictedRow")
    m.zoomTimer.UnobserveField("fire")
    m.grid.UnobserveField("itemSelected")
    m.grid.UnobserveField("itemFocused")
    InvScrPlaybackUnobserve()
end sub

function InvScrStr(val as Dynamic) as String
    if val = invalid then return ""
    if GetInterface(val, "ifString") <> invalid then return val
    return ""
end function

function Open() as Boolean
    m.profileId = PraxiYouTubeActiveProfileId()
    m.channel = PraxiInvChannelRead(m.profileId)
    m.channels = PraxiInvChannelsRead(m.profileId)
    m.sessionActive = true
    InvScrObserveAll()
    InvScrMemLog("entrar")
    InvScrStartServer()
    m.tabActual = ""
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
    InvScrUnobserveAll()
    if m.tabActual = "home" then InvScrMemLog("inicio salir")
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
    if m.liveApiTask <> invalid then m.liveApiTask.control = "STOP"
    if m.listTask <> invalid then m.listTask.control = "STOP"
    InvScrHlsDiagStop()
    if m.memTimer <> invalid then m.memTimer.control = "stop"
    if m.liveTimer <> invalid then m.liveTimer.control = "stop"
    if m.invLoadTimer <> invalid then m.invLoadTimer.control = "stop"
    if m.invBufferTimer <> invalid then m.invBufferTimer.control = "stop"
    if m.zoomTimer <> invalid then InvZoomStop()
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
    InvScrLibHide()
    if m.libRows <> invalid then m.libRows.content = invalid
    m.libData = invalid
    m.libShown = []
    m.libPending = 0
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
    m.listQueue = []
    m.listBusy = false
    m.listGen = m.listGen + 1
    m.shortsPending = false
    m.homeNext = 0
    m.homeRowsInFlight = 0
    m.homeSpecs = []
    m.rowsByTab = {}
    m.tabSaves = {}
    m.recents = []
    m.tabActual = ""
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

' Muestra resultados sin apilar la vista anterior.

' Filas de cada pestaña (Principal y Búsqueda) para conservarlas al cambiar de pestaña.

' Cola de listas (Inicio y Shorts): una consulta a la vez en invHomeTask. Así no se pierde ninguna fila
' por coincidir con una reproducción en curso en invApiTask.
sub InvScrListAdd(action as String, data as Object)
    req = { action: action, channelId: "", id: "", input: "", region: InvScrContentRegion(), lang: InvScrContentLang(), gen: m.listGen, slot: -1, page: 1 }
    if data.channelId <> invalid then req.channelId = InvScrStr(data.channelId)
    if data.id <> invalid then req.id = InvScrStr(data.id)
    if data.input <> invalid then req.input = InvScrStr(data.input)
    if data.slot <> invalid then req.slot = data.slot
    if data.page <> invalid then req.page = data.page
    if action = "homerow" and req.slot = 0 and req.page = 1 then PraxiLogWrite("[Praxi][YouTube][Inv] inicio idioma=" + req.lang + " region=" + req.region)
    m.listQueue.Push(req)
end sub

sub InvScrListPump()
    if m.listBusy = true then return
    if m.listTask.state = "run" then return
    if m.listQueue.Count() = 0 then return
    req = m.listQueue[0]
    m.listQueue.Shift()
    m.listBusy = true
    m.listTask.request = req
    m.listTask.control = "RUN"
end sub

' Al terminar la tarea se intenta la siguiente consulta; si el resultado llega antes que el estado, lo hace InvScrListPump desde OnInvHomeResult.
sub OnInvHomeTaskState()
    if m.listTask.state = "run" then return
    InvScrListPump()
end sub

sub OnInvHomeResult()
    res = m.listTask.result
    if res = invalid then return
    ' Resultado de una sesión anterior (la pantalla se detuvo): se descarta sin tocar la cola actual.
    if res.gen <> m.listGen then return
    m.listBusy = false
    if res.action = "homerow"
        InvScrHandleHomeRow(res)
    else if res.action = "shorts"
        InvScrHandleShorts(res)
    else if res.action = "libraryrow"
        InvScrHandleLibraryRow(res)
    else if res.action = "playlistpage"
        InvScrHandleGridPage(res)
    end if
    InvScrListPump()
end sub

' Respuesta de Inicio: una fila nueva o la segunda página de una fila de búsqueda. Nunca reconstruye la lista entera.
sub InvScrHandleHomeRow(res as Object)
    if res.page = 2
        InvScrHomePageAppend(res)
        return
    end if
    if m.homeRowsInFlight > 0 then m.homeRowsInFlight = m.homeRowsInFlight - 1
    if res.ok = true
        m.homeOk = m.homeOk + 1
        if m.tabActual = "home" then m.status.text = ""
        InvScrHomeAppendRow(res)
    else
        m.homeFail = m.homeFail + 1
    end if
    ' Hasta tener tres filas con videos, sigue pidiendo filas (las vacías o fallidas no cuentan).
    if m.homeRowsInFlight <= 0 and InvScrHomeRowCount() < 3 and m.homeNext < m.homeSpecs.Count()
        InvScrHomeRequestNext()
        InvScrListPump()
        return
    end if
    if m.homeRowsInFlight <= 0 then InvScrHomeSummary()
    InvScrHomeFocusLoad()
end sub

' Filas de Inicio con videos guardadas, tenga o no Inicio el foco.
function InvScrHomeRowCount() as Integer
    rows = m.rowsByTab["home"]
    if type(rows) <> "roArray" then return 0
    return rows.Count()
end function

' Resumen en el log cuando no quedan filas en vuelo; avisa si la instancia no devolvió categorías.
sub InvScrHomeSummary()
    if m.homeTimer = invalid then return
    PraxiLogWrite("[Praxi][YouTube][Inv] inicio resumen filas_ok=" + m.homeOk.ToStr() + " filas_fallidas=" + m.homeFail.ToStr() + " ms=" + m.homeTimer.TotalMilliseconds().ToStr())
    if m.homeOk = 0 and m.homeFail >= 3 and m.tabActual = "home"
        m.status.text = "Esta instancia no devolvió categorías. Revisa la instancia en Ajustes de Praxi."
    end if
end sub

' Pide la siguiente fila de Inicio, en orden, a la cola de listas. Cada fila pedida cuenta hasta que responde.
sub InvScrHomeRequestNext()
    if m.homeNext >= m.homeSpecs.Count() then return
    slot = m.homeNext
    spec = m.homeSpecs[slot]
    m.homeNext = slot + 1
    m.homeRowsInFlight = m.homeRowsInFlight + 1
    InvScrListAdd("homerow", { input: spec.q, id: spec.label, channelId: spec.trend, slot: slot, page: 1 })
end sub

' Pide más filas cuando el foco llega a las dos últimas filas cargadas. Solo hay una fila en vuelo a la vez.
sub InvScrHomeMoreRows(filaFoco as Integer)
    if m.homeRowsInFlight > 0 then return
    if m.homeNext >= m.homeSpecs.Count() then return
    if filaFoco < m.homeData.Count() - 2 then return
    InvScrHomeRequestNext()
    InvScrListPump()
end sub

' Pide la segunda página de una fila de búsqueda cuando el foco está a seis videos del final. Tope: 40 por fila.
sub InvScrHomeMorePage(filaFoco as Integer, itemFoco as Integer)
    if filaFoco < 0 or filaFoco >= m.homeData.Count() then return
    fila = m.homeData[filaFoco]
    if fila.paginacion <> "" then return
    if itemFoco < fila.items.Count() - 6 then return
    if fila.items.Count() >= 40 then return
    fila.paginacion = "pedida"
    InvScrListAdd("homerow", { input: fila.q, id: fila.title, channelId: "", slot: fila.slot, page: 2 })
    InvScrListPump()
end sub

' Lee el foco de Inicio y pide lo que haga falta: la siguiente fila o la segunda página de una búsqueda.
sub InvScrHomeFocusLoad()
    if m.tabActual <> "home" then return
    foco = m.homeRows.rowItemFocused
    if type(foco) <> "roArray" then return
    if foco.Count() < 2 then return
    InvScrHomeMoreRows(foco[0])
    InvScrHomeMorePage(foco[0], foco[1])
end sub

sub OnInvHomeFocus()
    InvZoomFocusChanged(m.zoomHome)
    InvScrHomeFocusLoad()
end sub

' Tecla arriba o abajo en Inicio, antes del movimiento de la lista: el zoom arranca con ella.
sub OnInvHomePredict()
    InvZoomPredict(m.zoomHome, m.homeRows.predictedRow)
end sub

sub InvScrHandleShorts(res as Object)
    m.shortsPending = false
    if res.ok <> true
        if m.tabActual = "shorts" then m.status.text = "No se pudieron cargar los Shorts: " + InvScrStr(res.error)
        return
    end if
    if m.tabActual = "shorts"
        InvScrShowShorts(res.items)
    else if res.items.Count() > 0
        m.rowsByTab["shorts"] = [{ title: "Shorts", items: res.items }]
    end if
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

' Build 514: lee una preferencia de YouTube del perfil activo en su sección (la que escribe Ajustes).
' Sin perfil, sin sección, sin valor o con JSON no válido, devuelve "auto".
function InvScrContentPref(clave as String) as String
    if m.profileId = "" then return "auto"
    section = CreateObject("roRegistrySection", "PraxiYouTube_" + m.profileId)
    if section = invalid then return "auto"
    raw = section.Read("user_prefs")
    if raw = invalid or raw = "" then return "auto"
    parsed = ParseJson(raw)
    if parsed = invalid or Type(parsed) <> "roAssociativeArray" then return "auto"
    if parsed.DoesExist(clave) <> true then return "auto"
    valor = InvScrStr(parsed[clave])
    if valor = "" then return "auto"
    return valor
end function

' Región del contenido. Build 514: si Ajustes → YouTube tiene una ubicación distinta de Automático, se usa esa;
' si no, la región de la cuenta Roku (roDeviceInfo.GetUserCountryCode).
function InvScrContentRegion() as String
    elegida = UCase(InvScrContentPref("content.location"))
    if InStr(1, "|MX|AR|BO|BR|CL|CO|CR|CU|EC|SV|GT|HT|HN|NI|PA|PY|PE|DO|UY|VE|ES|US|", "|" + elegida + "|") > 0 then return elegida
    region = ""
    dev = CreateObject("roDeviceInfo")
    if dev <> invalid then region = InvScrStr(dev.GetUserCountryCode())
    region = UCase(region.Trim())
    if Len(region) <> 2 then return ""
    return region
end function

' Idioma del contenido. Build 514: si Ajustes → YouTube tiene un idioma distinto de Automático (es, pt o en), se usa ese;
' si no, el locale del dispositivo Roku (p. ej. "es_MX"); el API lo usa como hl.
function InvScrContentLang() as String
    elegido = InvScrContentPref("content.language")
    if elegido = "es" or elegido = "pt" or elegido = "en" then return elegido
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
                ' Selección nueva con la tarea ocupada: el video actual se detiene antes de la consulta pendiente.
                if action = "dashfiltered"
                    if m.player.visible = true
                        m.player.CallFunc("HaltStream")
                        m.player.visible = false
                    end if
                    m.retryQueue = []
                    m.retryIndex = 0
                    m.currentIsLive = false
                    m.liveManifestUrl = ""
                    m.liveTimer.control = "stop"
                    m.status.text = "Consultando la instancia..."
                end if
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
        m.liveManifestUrl = ""
        m.liveTimer.control = "stop"
        m.backupAttempted = false
        m.streamReachedPlaying = false
        m.pendingDashAction = "dashfiltered"
    end if
    m.pendingBg = (m.runAsBg = true)
    m.pendingAction = action
    req = { action: action, channelId: "", id: "", input: "", wantXml: false, region: "", lang: "" }
    if action = "search"
        req.region = InvScrContentRegion()
        req.lang = InvScrContentLang()
    end if
    ' El manifiesto del servidor local sólo se pide cuando la opción de depuración está activa.
    if action = "dashfiltered" or action = "dashbackup"
        req.wantXml = InvScrLocalServerOn()
        req.maxHeight = InvScrVideoMaxHeight()
    end if
    if action = "dashfiltered" then req.customInstance = InvScrValorInstanciaPersonalizada()
    if data.channelId <> invalid then req.channelId = InvScrStr(data.channelId)
    if data.id <> invalid then req.id = InvScrStr(data.id)
    if data.input <> invalid then req.input = InvScrStr(data.input)
    if m.runAsBg <> true then m.status.text = "Consultando la instancia..."
    m.apiTask.request = req
    m.apiTask.control = "RUN"
end sub

sub InvScrRunPendingDash()
    if m.pendingDashId = "" or m.apiTask.state = "run" then return
    requestedId = m.pendingDashId
    m.pendingDashId = ""
    if requestedId <> m.currentVideoId then return
    PraxiLogWrite("[Praxi][YouTube][Inv] consulta diferida id=" + requestedId)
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
        PraxiInvChannelRemove(m.profileId, 0)
        m.channel = PraxiInvChannelRead(m.profileId)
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
        PraxiLogWrite("[Praxi][YouTube][Inv] respuesta obsoleta descartada solicitado=" + InvScrStr(res.videoId) + " actual=" + m.currentVideoId)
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
    if res.action = "dashfiltered" or res.action = "dashbackup"
        if res.backupAttempted = true then m.backupAttempted = true
    end if
    if res.ok <> true
        if res.action = "dashfiltered" or res.action = "dashbackup"
            papel = InvScrStr(res.instanceRole)
            if papel = "" then papel = "n/d"
            intento = "no"
            if res.backupAttempted = true then intento = "si"
            PraxiLogWrite("[Praxi][YouTube][Inv] consulta de reproducción sin flujos válidos codigo=" + InvScrNumText(res.code) + " motivo=" + InvScrStr(res.error) + " instancia=" + papel + " respaldo intentado=" + intento)
        end if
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
    res = PraxiInvChannelAdd(m.profileId, m.pendingHandle, channelId)
    if res <> "ok"
        m.status.text = PraxiInvChannelMessage(res)
        return
    end if
    m.channels = PraxiInvChannelsRead(m.profileId)
    m.channel = PraxiInvChannelRead(m.profileId)
    InvScrShowMainMenu()
    InvScrStartLoad()
end sub

function InvScrHostOf(url as String) as String
    parts = url.Split("/")
    if parts.Count() >= 3 then return parts[2]
    return ""
end function
sub InvScrStartLoad()
    m.cacheVideos = invalid
    m.cachePlaylists = invalid
    m.bgLoad = false
    if m.channel = invalid or InvScrStr(m.channel.id) = "" then return
    m.bgLoad = true
    m.loadNext = "videos"
    if m.tabActual <> "home" then m.status.text = "Cargando videos y listas del canal..."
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
    PraxiLogWrite("[Praxi][YouTube][Inv] populares ok=" + okText + " items=" + res.items.Count().ToStr() + " error=" + InvScrStr(res.error))
    if m.tabActual <> "home" then return
    if res.ok = true
        if res.items.Count() = 0
            m.status.text = "Esta instancia no devolvió videos populares."
            return
        end if
        m.status.text = ""
        InvScrShowHomeRows(true)
        InvScrHomeAddRow("Recomendados", res.items)
        return
    end if
    if m.channel <> invalid and InvScrStr(m.channel.id) <> ""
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
        if m.tabActual = "lists" then m.status.text = "No se pudo cargar el canal: " + InvScrStr(res.error)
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
        if m.tabActual = "lists"
            if m.mode = "menu" then InvScrShowMainMenu()
            m.status.text = InvScrChannelLine()
        end if
    end if
end sub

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
end sub

' Las once filas mantienen los mismos iconos en compacto y expandido; sólo cambia la visibilidad de las etiquetas.

' El menú y el área de contenido se animan en paralelo: el contenido nunca queda debajo del menú.

' Resalta solo la fila con foco del menú (fila fija; el foco no mueve la lista).

' Recientes: hasta ocho búsquedas por perfil, en la sección PraxiYouTube_<id> (campos inv_search_count e inv_search_N).
