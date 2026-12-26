sub init()
    ' HomeScreen procesa las teclas tanto en categorías como en la cuadrícula.
    m.top.focusable = true
    m.menu        = m.top.FindNode("menu")
    if m.menu = invalid
        PraxiProviderLog("INIT", "Falta el nodo MenuScreen en HomeScreen.xml")
        return
    end if
    m.menuVisible = false
    m.menu.ObserveField("pickId", "OnMenuPick")
    m.menu.ObserveField("backPressed", "OnMenuBackPressed")
    m.top.ObserveField("profile", "OnProfileChanged")
    m.content     = m.top.FindNode("content")
    m.eyebrow      = m.top.FindNode("eyebrow")
    m.sectionTitle = m.top.FindNode("sectionTitle")
    m.sectionSub   = m.top.FindNode("sectionSub")
    m.titleAccent  = m.top.FindNode("titleAccent")
    m.hardwareLabel = m.top.FindNode("hardwareLabel")
    m.hardwareSummary = m.top.FindNode("hardwareSummary")
    m.hardwareModel = m.top.FindNode("hardwareModel")
    m.hardwareResolution = m.top.FindNode("hardwareResolution")
    m.hardwareCompat1 = m.top.FindNode("hardwareCompat1")
    m.hardwareCompat2 = m.top.FindNode("hardwareCompat2")
    m.catRow    = m.top.FindNode("catRow")
    m.liveCatOverlay = m.top.FindNode("liveCatOverlay")
    m.fullPanelSlide = m.top.FindNode("fullPanelSlide")
    m.vodDetailOverlay = m.top.FindNode("vodDetailOverlay")
    for each screenNodeId in ["vodDetailOverlay", "liveCatOverlay", "liveGuideRoot"]
        screenNode = m.top.FindNode(screenNodeId)
        if screenNode <> invalid then screenNode.ObserveField("visible", "OnChildScreenVisible")
    end for
    m.gridArea  = m.top.FindNode("gridArea")
    m.fxSearchField = m.top.FindNode("fxSearchField")
    if m.fxSearchField <> invalid then m.fxSearchField.scaleRotateCenter = [300, 36]
    m.fxSearchPillIdle = m.top.FindNode("fxSearchPillIdle")
    m.fxSearchPillFocus = m.top.FindNode("fxSearchPillFocus")
    m.fxSearchLabel = m.top.FindNode("fxSearchLabel")
    m.fxLogo = m.top.FindNode("fxLogo")
    m.fxTitle = m.top.FindNode("fxTitle")
    m.fxScaleTimer = m.top.FindNode("fxScaleTimer")
    if m.fxScaleTimer <> invalid then m.fxScaleTimer.ObserveField("fire", "OnFxScaleTick")
    m.fxTiles = {}
    m.fxTweens = []
    m.fxClock = invalid
    m.fxSnap = invalid
    m.fxReturnToMovies = false
    m.hdOptionCache = {}
    m.player = invalid
    m.liveTvScreen = invalid
    m.searchScreen = invalid
    requiredNodes = [m.content, m.eyebrow, m.sectionTitle, m.sectionSub, m.titleAccent, m.hardwareLabel, m.hardwareSummary, m.hardwareModel, m.hardwareResolution, m.hardwareCompat1, m.hardwareCompat2, m.catRow, m.liveCatOverlay, m.fullPanelSlide, m.vodDetailOverlay, m.gridArea]
    for each requiredNode in requiredNodes
        if requiredNode = invalid
            PraxiProviderLog("INIT", "Falta un nodo requerido en HomeScreen.xml; se detiene la inicialización para evitar un acceso inválido")
            return
        end if
    end for
    m.seekHoldTimer5 = invalid
    m.seekHoldTimer10 = invalid
    m.seekHoldKey = ""
    m.seekHoldTier = 0
    m.seekBurstKey = ""
    m.seekBurstCount = 0
    m.seekBurstTimer = invalid
    m.framextvMovieProviderStartIndex = 0
    m.NAV = [
        { id: "vivo",       label: "TV en vivo",      rootCol: 76175, vodCol: 0 }
        { id: "youtube",    label: "Youtube Premium", rootCol: 0,     vodCol: 0 }
        { id: "framextv",   label: "Películas",       rootCol: 0,     vodCol: 76177 }
        { id: "fxseries",   label: "Series",          rootCol: 0,     vodCol: 0 }
        { id: "anime",      label: "Anime",           rootCol: 0,     vodCol: 0 }
        { id: "lacartoons", label: "Infantil",        rootCol: 0,     vodCol: 76180 }
        { id: "search",     label: "Buscar",          rootCol: 0,     vodCol: 0 }
        { id: "history",    label: "Historial",       rootCol: 0,     vodCol: 0 }
        { id: "settings",   label: "Ajustes",         rootCol: 0,     vodCol: 0 }
    ]
    m.VOD_GENRES = [
        { name: "Catálogo completo", tag: "" }
    ]
    m.MOVIES_GENRES = [
        { name: "Catálogo completo", tag: "" }
    ]
    m.SERIES_GENRES = [
        { name: "Catálogo completo", tag: "" }
    ]
    m.ANIME_GENRES = [
        { name: "Catálogo de JKAnime", tag: "__AN_JK__",       isTmdbDiscover: true, tmdbMode: "anime_jkanime", tmdbGenre: "", forceKind: "series" }
    ]
    m.LACARTOONS_GENRES = [
        { name: "Todas las caricaturas",   tag: "__LAC_ALL__",    isLacartoons: true, lacCat: "all" }
        { name: "Cartoon Network",              tag: "__LAC_CN__",     isLacartoons: true, lacCat: "cn" }
        { name: "Nickelodeon",                  tag: "__LAC_NICK__",   isLacartoons: true, lacCat: "nick" }
        { name: "Fox Kids y Jetix",             tag: "__LAC_FOX__",    isLacartoons: true, lacCat: "fox" }
        { name: "Hanna-Barbera",                tag: "__LAC_HB__",     isLacartoons: true, lacCat: "hb" }
        { name: "Disney Clásico",               tag: "__LAC_DISNEY__", isLacartoons: true, lacCat: "disney" }
        { name: "Warner",               tag: "__LAC_WARNER__", isLacartoons: true, lacCat: "warner" }
        { name: "Marvel y DC",                  tag: "__LAC_MARVEL__", isLacartoons: true, lacCat: "marvel" }
    ]
    m.FRAMEXTV_MOVIES = [
        { name: "Películas", tag: "__FX_MOV__", isTmdbDiscover: true, tmdbMode: "framextv_movies", tmdbGenre: "", forceKind: "movie" }
    ]
    m.FRAMEXTV_SERIES = [
        { name: "Series", tag: "__FX_SER__", isTmdbDiscover: true, tmdbMode: "framextv_series", tmdbGenre: "", forceKind: "series" }
    ]
    m.section     = ""
    m.navIdx      = 0
    m.navCursor   = 0
    m.pendingEnter = false
    m.region      = "nav"
    m.categories  = []
    m.catIdx      = 0
    m.liveCatCursor = 0
    m.savedLiveCatIdx = 1
    m.items       = []
    m.gridIdx     = 0
    m.rowOffset   = 0
    m.gridState   = "ready"
    m.previewBtnIdx = 0
    m.uiNotice      = ""
    m.uiNoticeTimer = invalid
    m.vodCodecCache = {}
    m.vodAudioCache = {}
    m.activeVodCodecKey = ""
    m.codecWarningDlg = invalid
    m.codecPendingIdx = -1
    m.codecPendingKey = ""
    m.codecWarningAcceptedKey = ""
    m.exitConfirmDlg = invalid
    m.errorDetail = ""
    m.liveLocalTask = invalid
    m.liveLocalRefreshTask = invalid
    m.liveLocalRefreshGeneration = 0
    m.liveLocalWatchdog = invalid
    m.liveEntryOverlay = invalid
    m.liveEntrySpinner = invalid
    m.liveGuideLoadFailed = false
    m.liveGuideCategoryData = []
    m.liveGuideLastCategoryIndex = 0
    m.livePreviewActive = false
    m.livePreviewStartPending = false
    m.livePreviewHandoff = false
    m.livePreviewPreserveOnProbe = false
    m.livePreviewAwaitingList = false
    m.livePreviewChannelKey = ""
    m.livePreviewItem = invalid
    m.liveEpgPreviewDiagKey = ""
    m.livePreviewCandidateIndexes = []
    m.livePreviewNextCandidate = 0
    m.livePreviewCategoryId = ""
    m.livePreviewKeepCandidates = false
    m.liveLocalLoaded = false
    m.liveLocalError = ""
    m.liveSourceCache = {}
    m.livePendingSource = ""
    m.livePendingKind = ""
    m.livePendingIdx = 0
    m.livePendingPopularCategory = ""
    m.liveActivePopularCategory = ""
    m.liveGuideMode = "popular"
    m.liveProbeActive = false
    m.liveProbeBatchActive = false
    m.liveProbeGen = 0
    m.liveProbeQueue = []
    m.liveProbeNext = 0
    m.liveProbeBatchStarted = 0
    m.liveProbeOk = {}
    m.liveProbeOkCount = 0
    m.liveProbeInFlight = {}
    m.liveProbeOrphans = []
    m.liveProbeShownTotal = 0
    m.liveProbeUnchecked = 0
    m.liveProbeReasons = {}
    m.liveProbeLoadedKeys = {}
    m.liveProbeResultCache = {}
    m.livePlaybackScores = {}
    m.liveProbeRetryInFlight = {}
    m.liveProbeRetryQueue = []
    m.liveProbeRetryQueueNext = 0
    m.liveProbeRetrySeq = 0
    m.liveProbeRetryGeneration = 0
    m.liveGuideLoadMoreNode = invalid
    m.liveSearchProbeMode = false
    m.allPortalLiveChannels = invalid
    m.liveChannelsByCategory = {}
    m.liveChannelsById = {}
    m.liveGuideChannelKeys = {}
    m.started = false
    m.searchReturnToScreen = false
    m.adultPin        = PinLoad()
    m.adultUnlocked   = false
    m.adultPendingIdx = -1
    m.adultPendingCat = -1
    m.pinDlg          = invalid
    m.pinMode         = ""
    m.pinEntry1       = ""
    m.pinEntry2       = ""
    m.pinVerifyEntry  = ""
    m.pinResetTimer   = invalid
    m.pinResetDlg     = invalid
    m.pinResetMessage = ""
    m.seriesMode      = false
    m.seriesContentId = ""
    m.seriesPoster    = ""
    m.shuffleVodInitialPage = false
    m.savedGrid       = invalid
    m.liveListGroup = invalid
    m.liveListTitle = invalid
    m.liveLoadingTileNode = invalid
    m.liveCardNodes = {}
    m.liveReconnectCount = 0
    m.liveReconnectIdx = -1
    m.liveReconnectFullscreen = false
    m.liveReconnectPending = false
    m.liveReconnecting = false
    m.liveReconnectTimer = invalid
    m.closingPlayer = false
    m.liveFullscreen = false
    m.fullPanelMode = ""
    m.fullPanelCursor = 0
    m.fullPanelWaiting = false
    m.fullPanelPositions = {}
    m.fullPanelWidth = 500
    m.fullPanelWidthKey = ""
    m.vodDetailMode = ""
    m.vodDetailItem = invalid
    m.vodDetailData = invalid
    m.vodDetailSeries = invalid
    m.vodDetailSeriesData = invalid
    m.vodDetailEpisodes = []
    m.vodDetailSeasons = []
    m.vodDetailSeasonIdx = 0
    m.vodDetailEpisodeIdx = 0
    m.vodDetailRegion = "play"
    m.vodDetailSources = []
    m.vodDetailSourceIdx = 0
    m.vodDetailLoading = false
    m.detailTask = invalid
    m.vodErrorActive = false
    m.vodErrorFormat = false
    m.vodErrorChoice = 0
    m.vodErrorCode = "VOD-002"
    m.lastVodPlaybackItem = invalid
    m.lastVodPlaybackSeriesMode = false
    m.lastVodPlaybackSeriesId = ""
    m.pinContext = ""
    m.switchingLive = false
    m.recoveryState = "IDLE"
    m.recoveryGeneration = 0
    m.liveGuidePending = []
    m.liveGuidePendingOwner = invalid
    m.top.ObserveField("start", "OnStart")
    m.top.ObserveField("halt",  "OnHalt")
    m.profileSwitchTimer = m.top.FindNode("profileSwitchTimer")
    if m.profileSwitchTimer <> invalid then m.profileSwitchTimer.ObserveField("fire", "OnProfileSwitchFired")
    SyncMenuVisibility()
    RenderHeader()
    ' La detección de hardware (pruebas de decodificación) se difiere para que el menú principal aparezca antes.
    m.hardwareDetectTimer = m.top.FindNode("hardwareDetectTimer")
    if m.hardwareDetectTimer <> invalid
        m.hardwareDetectTimer.ObserveField("fire", "OnHardwareDetectTimer")
        m.hardwareDetectTimer.control = "start"
    else
        m.top.hardwareInfo = Hardware_Detect()
        RenderHardwareSummary()
    end if
end sub
sub OnHardwareDetectTimer(event as Object)
    m.top.hardwareInfo = Hardware_Detect()
    RenderHardwareSummary()
end sub
function EnsurePlayer() as Boolean
    if m.player <> invalid then return true
    node = CreateObject("roSGNode", "VideoPlayer")
    if node = invalid then return false
    node.visible = false
    m.player = node
    m.top.AppendChild(node)
    m.player.ObserveField("visible", "OnChildScreenVisible")
    m.player.ObserveField("state", "OnPlayerState")
    m.player.ObserveField("localLiveFailureGeneration", "OnLocalLiveFailure")
    m.player.ObserveField("localLivePlaybackMetrics", "OnLocalLivePlaybackMetrics")
    m.player.ObserveField("detectedVideoCodec", "OnDetectedVideoCodec")
    m.player.ObserveField("detectedAudioFormat", "OnDetectedAudioFormat")
    return true
end function

function EnsureLiveTvScreen() as Boolean
    if m.liveTvScreen <> invalid then return true
    if not EnsurePlayer() then return false
    node = CreateObject("roSGNode", "LiveTvScreen")
    if node = invalid then return false
    node.visible = false
    node.playerNode = m.player
    m.liveTvScreen = node
    m.top.AppendChild(node)
    m.liveTvScreen.ObserveField("selectedIndex", "OnLiveTvSelectionChanged")
    m.liveTvScreen.ObserveField("visible", "OnChildScreenVisible")
    return true
end function

function EnsureSearchScreen() as Boolean
    if m.searchScreen <> invalid then return true
    node = CreateObject("roSGNode", "SearchScreen")
    if node = invalid then return false
    node.visible = false
    m.searchScreen = node
    m.searchScreen.ObserveField("selectedItem", "OnSearchScreenItemSelected")
    m.searchScreen.ObserveField("backPressed", "OnSearchScreenBack")
    m.searchScreen.ObserveField("logLine", "OnSearchScreenLog")
    m.searchScreen.ObserveField("visible", "OnChildScreenVisible")
    m.top.AppendChild(node)
    return true
end function

' Cambio de pantalla interna: MainScene desvanece la pantalla con la transición de la intro a perfiles.
sub OnChildScreenVisible(event as Object)
    if event.GetData() = true then m.top.screenFlip = m.top.screenFlip + 1
end sub

sub DestroySearchScreen()
    m.searchReturnToScreen = false
    m.fxReturnToMovies = false
    if m.searchScreen = invalid then return
    m.searchScreen.CallFunc("Close")
    m.searchScreen.UnobserveField("selectedItem")
    m.searchScreen.UnobserveField("backPressed")
    m.searchScreen.visible = false
    m.top.RemoveChild(m.searchScreen)
    m.searchScreen = invalid
    PraxiProviderLog("SEARCH", "Pantalla de busqueda liberada al salir")
end sub






sub OnSearchScreenLog(event as Object)
    PraxiProviderLog("SEARCH", SafeStr(event.GetData()))
end sub

sub DestroyLiveTvScreen()
    CancelLiveReconnect()
    if m.liveTvScreen = invalid then return
    m.liveTvScreen.visible = false
    m.liveTvScreen.UnobserveField("selectedIndex")
    m.top.RemoveChild(m.liveTvScreen)
    m.liveTvScreen = invalid
end sub

sub DestroyPlayer()
    CancelLiveReconnect()
    if m.player = invalid then return
    m.player.UnobserveField("state")
    m.player.UnobserveField("detectedVideoCodec")
    m.player.UnobserveField("detectedAudioFormat")
    m.player.control = "stop"
    m.top.RemoveChild(m.player)
    m.player = invalid
end sub

sub StopSectionTasks()
    if m.detailTask <> invalid then m.detailTask.control = "STOP" : m.detailTask = invalid
    StopHdCatalogTask()
    if m.hdResolveTask <> invalid then m.hdResolveTask.control = "STOP" : m.hdResolveTask = invalid
    if m.lacResolveTask <> invalid then m.lacResolveTask.control = "STOP" : m.lacResolveTask = invalid
    if m.lacTask <> invalid then m.lacTask.control = "STOP" : m.lacTask = invalid
    StopHdOptionTasks()
    m.vodDetailLoading = false
    m.vodDetailMode = ""
    m.seriesMode = false
    m.seriesContentId = ""
    if m.vodDetailOverlay <> invalid
        m.vodDetailOverlay.visible = false
        m.vodDetailOverlay.RemoveChildren(m.vodDetailOverlay.GetChildren(-1, 0))
    end if
end sub

sub LeaveCurrentModuleForOverlay()
    if m.NAV = invalid or m.navIdx < 0 or m.navIdx >= m.NAV.Count() then return
    if m.section = "" then return
    StopSectionTasks()
    DestroySearchScreen()
    if IsLiveSection(m.NAV[m.navIdx].id)
        ExitLiveGuideToMenu()
        DestroyLiveTvScreen()
    else
        if m.player <> invalid and m.player.visible then ClosePlayer()
        m.categories = []
        m.items = []
        m.catIdx = 0
        m.gridIdx = 0
        m.rowOffset = 0
    end if
end sub

function CountStarPress() as Boolean
    now = CreateObject("roDateTime").AsSeconds()
    if m.lastStar = invalid or (now - m.lastStar) > 3
        m.starCount = 1
    else
        m.starCount = m.starCount + 1
    end if
    m.lastStar = now
    if m.starCount < 5 then return false
    m.starCount = 0
    sc = m.top.getScene()
    if sc = invalid then return false
    sc.showDebug = true
    return true
end function
sub OnStart(event as Object)
    if event.GetData() <> true then return
    if m.started then return
    m.started = true
    if m.hardwareDetectTimer <> invalid and m.top.hardwareInfo = invalid then m.hardwareDetectTimer.control = "start"
    m.top.SetFocus(true)
    ' La entrada después de elegir perfil siempre abre el menú principal de Praxi.
    ' Ningún módulo se carga hasta que el usuario seleccione una tarjeta.
    m.section = ""
    m.navIdx = 0
    m.navCursor = 0
    m.pendingEnter = false
    m.region = "nav"
    m.categories = []
    m.items = []
    m.gridState = "ready"
    m.menuVisible = false
    SyncMenuVisibility()
    RenderHeader()
    RenderCategories()
    RenderGrid()
    activeId = PraxiProfileActiveId()
    activeProfile = invalid
    if activeId <> "" then activeProfile = PraxiProfileRead(activeId)
    activeName = "desconocido"
    if activeProfile <> invalid then activeName = SafeStr(activeProfile.name)
    print "[Praxi][Navegación] Entrada | pantalla=Principal | perfil=" + activeName
end sub
sub OnHalt(event as Object)
    if event.GetData() <> true then return
    if m.profileSwitchTimer <> invalid then m.profileSwitchTimer.control = "stop"
    if m.hardwareDetectTimer <> invalid then m.hardwareDetectTimer.control = "stop"
    if m.uiNoticeTimer <> invalid then m.uiNoticeTimer.control = "stop"
    if m.liveReconnectTimer <> invalid then m.liveReconnectTimer.control = "stop"
    if m.pinResetTimer <> invalid then m.pinResetTimer.control = "stop"
    if m.fxScaleTimer <> invalid then m.fxScaleTimer.control = "stop"
    if m.fullPanelSlide <> invalid then m.fullPanelSlide.control = "stop"
    StopVodSeekHold()
    if m.seekBurstTimer <> invalid
        m.seekBurstTimer.control = "stop"
        m.seekBurstTimer.UnobserveField("fire")
        m.seekBurstTimer = invalid
    end if
    StopLivePreview()
    DestroySearchScreen()
    StopLiveChannelProbe()
    StopLiveProbeRetries()
    StopLiveLocalWatchdog()
    CancelLiveLocalRefresh()
    CancelLiveGuideLocalTask()
    StopLiveEpgTask()
    if m.liveEntryOverlay <> invalid then m.liveEntryOverlay.visible = false
    if m.liveEntrySpinner <> invalid then m.liveEntrySpinner.control = "stop"
    if m.liveLocalTask <> invalid
        m.liveLocalTask.cancelRequested = true
        m.liveLocalTask.control = "STOP"
        m.liveLocalTask = invalid
    end if
    if m.player <> invalid and m.player.visible then ClosePlayer()
    StopSectionTasks()
    if m.liveGuideActive = true then ResetLiveScreenForMenu()
    DestroyLiveTvScreen()
    DestroyPlayer()
    m.liveGuideActive = false
    m.liveGuideGenreSelected = false
    m.categories = []
    m.items = []
    m.catIdx = 0
    m.gridIdx = 0
    m.rowOffset = 0
    m.navIdx = 0
    m.navCursor = 0
    m.section = ""
    m.region = "nav"
    m.pendingEnter = false
    m.menuVisible = false
    if m.menu <> invalid then m.menu.visible = false
    if m.content <> invalid then m.content.visible = true
    m.started = false
end sub
function IsVodSection(id as String) as Boolean
    return id = "home" or id = "vod" or id = "anime" or id = "lacartoons" or id = "framextv" or id = "fxseries"
end function
function IsLiveSection(id as String) as Boolean
    return id = "vivo"
end function
function PreviewBtnCount() as Integer
    if m.NAV = invalid then return 0
    if m.navIdx < 0 then return 0
    if m.navIdx >= m.NAV.Count() then return 0
    if m.NAV[m.navIdx].id = "vivo" then return 3
    return 2
end function
sub SetGridError(context as String, detail as Dynamic)
    m.errorDetail = context + ": " + SafeStr(detail)
    if m.errorDetail = context + ": " then m.errorDetail = context + ": error desconocido"
    m.gridState = "error"
    RenderGrid()
end sub
sub LoadCategoriesForSection()
    if m.NAV = invalid then return
    if m.navIdx < 0 then return
    if m.navIdx >= m.NAV.Count() then return
    m.seriesMode      = false
    m.seriesContentId = ""
    m.savedGrid       = invalid
    nav = m.NAV[m.navIdx]
    if nav.id = "youtube"
        OpenYouTubeModule()
        return
    end if
    if nav.id = "history"
        m.categories = []
        m.items      = HistoryItems()
        m.gridState  = Tern(m.items.Count() > 0, "ready", "empty")
        RenderHeader() : RenderCategories() : RenderGrid()
        MaybeEnterPending()
        return
    end if
    if nav.id = "settings"
        m.categories = []
        m.items = []
        m.gridState = "empty"
        RenderHeader() : RenderCategories() : RenderGrid()
        return
    end if
    if nav.id = "vivo"
        if StartLiveGuide() then return
        PraxiProviderLog("TV", "TV EN VIVO: no se pudo abrir la guía")
        m.categories = []
        m.items = []
        m.gridState = "empty"
        RenderHeader() : RenderCategories() : RenderGrid()
        m.sectionSub.text = "No se pudo abrir TV en vivo"
        return
    end if
    if IsVodSection(nav.id)
        if nav.id = "lacartoons"
            m.categories = m.LACARTOONS_GENRES
        else if nav.id = "framextv"
            m.categories = m.FRAMEXTV_MOVIES
        else if nav.id = "fxseries"
            m.categories = m.FRAMEXTV_SERIES
        else if nav.id = "anime"
            m.categories = m.ANIME_GENRES
        else if nav.vodCol = 76178
            m.categories = m.SERIES_GENRES
        else
            m.categories = m.MOVIES_GENRES
        end if
        m.catIdx = 0
        RenderHeader() : RenderCategories()
        LoadItemsForCurrentCategory()
        return
    end if
    ' Esta sección no tiene catálogo local: no hay categorías que cargar.
    m.categories = []
    m.items = []
    m.gridState = "empty"
    RenderHeader() : RenderCategories() : RenderGrid()
end sub
sub OpenSearchScreen()
    idx = NavIndexOf("search")
    if idx < 0 then return
    if not EnsureSearchScreen()
        PraxiProviderLog("SEARCH", "No se pudo crear SearchScreen")
        return
    end if
    StopLivePreview()
    m.navIdx = idx
    m.navCursor = idx
    m.section = "search"
    m.region = "grid"
    m.searchReturnToScreen = false
    m.menuVisible = false
    if m.menu <> invalid then m.menu.visible = false
    SyncMenuVisibility() : RenderHeader()
    m.searchScreen.CallFunc("Open")
    PraxiMemLog("Búsqueda: entrada")
end sub

sub OnSearchScreenItemSelected(event as Object)
    raw = event.GetData()
    if raw = invalid then return
    item = raw
    if raw._searchHd = true then item = ConvertHdOnlineItem(raw)
    if not EnsurePlayer()
        PraxiProviderLog("SEARCH", "No se pudo preparar el reproductor para reproducir")
        return
    end if
    if raw._isLiveHit = true
        if not EnsureLiveTvScreen()
            PraxiProviderLog("SEARCH", "No se pudo preparar la pantalla de TV para el canal")
            return
        end if
        catalog = m.searchScreen.liveCatalog
        if catalog <> invalid then LiveGuideStoreSource("all", catalog)
        cache = LiveSourceCacheGet("all")
        if cache <> invalid
            m.allPortalLiveChannels = cache.channels
            m.liveChannelsByCategory = cache.byCategory
            m.liveChannelsById = cache.byId
        end if
        m.categories = [{ id: 76182, columnId: 76182, name: "Búsqueda" }]
        m.catIdx = 0
        m.liveGuideActive = false
        m.liveGuideGenreSelected = false
        m.liveSearchProbeMode = false
        m.liveFavoritesMode = false
        m.liveGuideContentNode = CreateObject("roSGNode", "ContentNode")
        if m.liveGuideContentNode = invalid
            PraxiProviderLog("SEARCH", "No se pudo preparar la lista temporal del canal")
            return
        end if
        liveNode = CreateObject("roSGNode", "ContentNode")
        if liveNode = invalid then return
        liveNode.title = SafeStr(item.name)
        liveNode.hdPosterUrl = FirstImageUrl(item)
        liveNode.shortDescriptionLine1 = "EN VIVO"
        m.liveGuideContentNode.AppendChild(liveNode)
        m.liveTvScreen.content = m.liveGuideContentNode
        m.liveTvScreen.selectedIndex = 0
    end if
    m.navIdx = NavIndexOf("search")
    if m.navIdx < 0 then return
    m.navCursor = m.navIdx
    m.section = "search"
    m.region = "grid"
    m.items = [item]
    m.gridIdx = 0
    m.rowOffset = 0
    m.gridState = "ready"
    m.seriesMode = false
    m.searchReturnToScreen = true
    m.searchScreen.CallFunc("Pause")
    PraxiMemLog("Búsqueda: suspensión para reproducción")
    m.searchScreen.visible = false
    m.searchScreen.SetFocus(false)
    m.top.SetFocus(true)
    m.content.visible = true
    if raw._isLiveHit = true
        OpenItem(0)
    else
        ' Películas, series y anime: primero el resumen con las opciones de reproducción.
        OpenVodDetail(item)
    end if
    if m.vodDetailMode = "" and raw._isLiveHit <> true
        m.searchReturnToScreen = false
        m.searchScreen.CallFunc("Resume")
    end if
end sub

sub OnSearchScreenBack(event as Object)
    if event.GetData() <> true or m.searchScreen = invalid then return
    m.searchScreen.backPressed = false
    returnToMovies = (m.fxReturnToMovies = true)
    DestroySearchScreen()
    PraxiMemLog("Búsqueda: salida")
    if m.player <> invalid and not m.player.visible then DestroyPlayer()
    if returnToMovies
        FxRestoreMoviesAfterSearch()
        return
    end if
    m.top.SetFocus(true)
    m.region = "grid"
    MoveBack()
end sub

sub LoadVodPage(page as Integer)
    if m.NAV = invalid then return
    if m.navIdx < 0 then return
    if m.navIdx >= m.NAV.Count() then return
    nav = m.NAV[m.navIdx]
    if not HasCurrentCategory() then return
    cat = m.categories[m.catIdx]
    if cat <> invalid and cat.isLacartoons = true
        LoadLacartoonsCatalog(SafeStr(cat.lacCat), "")
        return
    end if
    if cat <> invalid and cat.isTmdbDiscover = true
        isSer = (nav.vodCol = 76178 or nav.id = "anime")
        if SafeStr(cat.forceKind) <> ""
            isSer = (SafeStr(cat.forceKind) = "series")
        end if
        gParam = SafeStr(cat.tmdbGenre)
        if isSer and SafeStr(cat.tvGenre) <> "" then gParam = SafeStr(cat.tvGenre)
        LoadTmdbDiscoverCatalog(SafeStr(cat.tmdbMode), isSer, page, gParam)
        return
    end if
    ' Esta categoría no tiene catálogo local: no hay páginas que cargar.
    m.vodLoadingMore = false
    if m.items.Count() = 0 then m.gridState = "empty" : RenderGrid()
end sub
sub MaybeLoadMoreVod()
    if m.NAV = invalid then return
    if m.navIdx < 0 then return
    if m.navIdx >= m.NAV.Count() then return
    if not IsVodSection(m.NAV[m.navIdx].id) then return
    if m.seriesMode then return   ' los episodios vienen todos de una (getItemData)
    if m.vodLoadingMore = true then return
    if m.items.Count() >= m.vodTotal then return
    if m.gridIdx >= m.items.Count() - (GRID_COLS() * 2)
        m.vodLoadingMore = true
        m.vodPage = m.vodPage + 1
        LoadVodPage(m.vodPage)
    end if
end sub
sub LoadItemsForCurrentCategory()
    if m.NAV = invalid then return
    if m.navIdx < 0 then return
    if m.navIdx >= m.NAV.Count() then return
    m.shuffleVodInitialPage = false
    nav = m.NAV[m.navIdx]
    if m.categories.Count() = 0 or not HasCurrentCategory()
        m.items     = []
        m.gridState = "empty"
        RenderGrid()
        return
    end if
    cat = m.categories[m.catIdx]
    nav = m.NAV[m.navIdx]
    if cat.isLiveSearchCat = true
        ShowLiveChannelSearchDialog()
        return
    end if
    if cat.isLocalAllChannels = true
        StartLiveChannelProbe(true)
        return
    end if
    if IsVodSection(nav.id)
        m.items = []
        m.gridIdx = 0
        m.rowOffset = 0
        m.vodPage = 1
        if nav.id = "framextv" and SafeStr(cat.tmdbMode) = "framextv_movies"
            m.framextvMovieProviderStartIndex = Rnd(6) - 1
            m.vodPage = Rnd(8)
            m.shuffleVodInitialPage = true
        end if
        m.vodTotal = 0
        m.vodLoadingMore = false
        m.gridState = "loading"
        RenderGrid()
        LoadVodPage(m.vodPage)
        return
    end if
    ' Las categorías que no son VOD no tienen catálogo local.
    m.items = []
    m.gridState = "empty"
    RenderGrid()
    MaybeEnterPending()
end sub
function PraxiSafeTileWidth() as Integer
    return 275
end function

function VisRows() as Integer
    if m.NAV = invalid then return 0
    if m.navIdx < 0 then return 0
    if m.navIdx >= m.NAV.Count() then return 0
    id = m.NAV[m.navIdx].id
    if IsVodSection(id) or id = "search" or id = "history" then return 1
    return VISIBLE_ROWS()
end function
sub EnsureRowVisible()
    row = Int(m.gridIdx / GRID_COLS())
    if row < m.rowOffset
        m.rowOffset = row
    else if row > m.rowOffset + VisRows() - 1
        m.rowOffset = row - VisRows() + 1
    end if
    MaybeLoadMoreVod()   ' paginación infinita del catálogo VOD
end sub
function GetCatId(cat as Object) as Integer
    if cat = invalid then return 0
    if cat.columnId <> invalid
        columnType = Type(cat.columnId)
        if columnType = "Integer" or columnType = "Float" then return Int(cat.columnId)
    end if
    if cat.id <> invalid
        idType = Type(cat.id)
        if idType = "Integer" or idType = "Float" then return Int(cat.id)
    end if
    return 0
end function
function LiveStableId(it as Object) as String
    if it = invalid then return ""
    if IsValidStr(SafeStr(it.id)) then return SafeStr(it.id)
    if IsValidStr(SafeStr(it.channelCode)) then return SafeStr(it.channelCode)
    return ""
end function
sub ShowUiNotice(msg as String)
    m.uiNotice = msg
    RenderHeader()
    if m.uiNoticeTimer <> invalid then m.uiNoticeTimer.control = "stop"
    t = CreateObject("roSGNode", "Timer")
    t.duration = 2.6
    t.repeat = false
    t.ObserveField("fire", "OnUiNoticeHide")
    m.uiNoticeTimer = t
    t.control = "start"
end sub
sub OnUiNoticeHide(event as Object)
    m.uiNotice = ""
    RenderHeader()
end sub
function HistoryItems() as Object
    reg = PraxiProfileSection()
    if reg = invalid or not reg.Exists("praxi.history") then return []
    items = ParseJSON(reg.Read("praxi.history"))
    if items = invalid or Type(items) <> "roArray" then return []
    safe = []
    for each item in items
        if not IsLocked(item) and SafeStr(item._historyKind) <> "live" then safe.Push(item)
    end for
    return safe
end function
sub HistoryAdd(it as Object, kind as String)
    if IsLocked(it) then return
    reg = PraxiProfileSection()
    if reg = invalid then return
    copy = ParseJSON(FormatJson(it))
    if copy = invalid then return
    copy["_historyKind"] = kind
    copy["_historyPoster"] = PosterImageUrl(it, 360)
    key = ItemCode(copy)
    if key = "" then key = SafeStr(copy.contentId)
    out = [copy]
    history = HistoryItems()
    for each old in history
        oldKey = ItemCode(old)
        if oldKey = "" then oldKey = SafeStr(old.contentId)
        if oldKey <> key and out.Count() < 10 then out.Push(old)
    end for
    reg.Write("praxi.history", FormatJson(out))
    reg.Flush()
end sub
sub RenderHeader()
    if m.NAV = invalid then return
    if m.navIdx < 0 then return
    if m.navIdx >= m.NAV.Count() then return
    nav = m.NAV[m.navIdx]
    if m.fxLogo <> invalid then m.fxLogo.visible = (nav.id = "framextv")
    if m.fxTitle <> invalid then m.fxTitle.visible = (nav.id = "framextv")
    m.eyebrow.font = ThemeFont(30, true)
    m.sectionTitle.font = ThemeFont(42, true)
    m.sectionSub.font = ThemeFont(25, false)
    m.hardwareLabel.visible = false
    m.content.translation = [0, 0]

    liveBackground = m.top.FindNode("liveBackground")
    if IsLiveSection(nav.id)
        if liveBackground <> invalid then liveBackground.visible = true
        m.eyebrow.font = ThemeFont(54, true)
        m.sectionSub.font = ThemeFont(30, false)
        m.sectionSub.translation = [0, 62]
        m.catRow.translation = [80, 116]
        m.gridArea.translation = [80, 220]
    else
        if liveBackground <> invalid then liveBackground.visible = false
    end if
    m.hardwareSummary.visible = IsLiveSection(nav.id)
    if IsLiveSection(nav.id)
        ' El estado del dispositivo ocupa una segunda línea para no invadir el título ni los accesos.
        m.hardwareSummary.translation = [80, 112]
    else
        m.hardwareSummary.translation = [420, 2]
    end if
    if m.fxSearchField <> invalid
        m.fxSearchField.visible = (nav.id = "framextv")
        if nav.id = "framextv"
            FxSetFieldFocus(m.region = "fxsearch")
        end if
    end if
    m.eyebrow.text = UCase(nav.label)
    m.eyebrow.color = THEME_ACCENT_LT()
    if nav.id = "framextv"
        m.eyebrow.text = "PRAXI"
    end if
    m.sectionTitle.visible = true
    m.titleAccent.visible = true
    m.sectionSub.visible = true
    m.sectionSub.translation = [0, 98]
    m.catRow.translation = [80, 188]
    m.gridArea.translation = [80, 278]
    if nav.id = "framextv"
        ' Películas: hero y filas en coordenadas absolutas; logo y título en la cabecera.
        m.gridArea.translation = [0, 0]
        m.eyebrow.visible = false
        m.sectionTitle.visible = false
        m.titleAccent.visible = false
        m.sectionSub.visible = false
        if m.fxLogo <> invalid then m.fxLogo.visible = true
        if m.fxTitle <> invalid then m.fxTitle.visible = true
    else
        m.gridArea.translation = [80, 278]
        m.eyebrow.visible = true
        if m.fxLogo <> invalid then m.fxLogo.visible = false
        if m.fxTitle <> invalid then m.fxTitle.visible = false
    end if
    if nav.id = "home"
        m.eyebrow.text = "PRAXI"
        m.sectionTitle.text = "Recomendados"
        m.sectionTitle.visible = true
        m.titleAccent.visible = true
        m.sectionSub.translation = [0, 98]
        m.gridArea.translation = [80, 196]
    else if IsLiveSection(nav.id)
        m.eyebrow.text = "PRAXI · EN VIVO"
        m.sectionTitle.visible = false
        m.titleAccent.visible = false
        m.sectionSub.translation = [0, 20]
        m.catRow.translation = [80, 116]
        m.gridArea.translation = [80, 220]
    else if nav.id = "history"
        m.sectionTitle.text = "Visto recientemente"
    else if nav.id = "settings"
        m.sectionTitle.text = "Ajustes de Praxi"
    else if nav.id = "search"
        m.sectionTitle.text = "Buscar contenido"
    else if HasCurrentCategory() and not m.seriesMode
        m.sectionTitle.text = SafeStr(m.categories[m.catIdx].name)
    else if not m.seriesMode
        m.sectionTitle.text = nav.label
    end if
    if m.liveGuideActive = true
        if m.menuHintLabel = invalid then m.menuHintLabel = m.top.FindNode("menuHintLabel")
        if m.menuHintLabel <> invalid then m.menuHintLabel.visible = false
        if m.liveGuideGenreSelected = true
            m.eyebrow.visible = true
            m.eyebrow.text = "TV EN VIVO"
            m.sectionTitle.visible = false
            m.titleAccent.visible = false
            m.sectionSub.visible = true
            m.sectionSub.translation = [0, 42]
            m.gridArea.translation = [80, 220]
            if m.liveGuideBackHint <> invalid
                m.liveGuideBackHint.text = "ATRÁS: GÉNEROS"
                m.liveGuideBackHint.visible = true
            end if
        else
            m.eyebrow.visible = false
            m.sectionTitle.visible = false
            m.titleAccent.visible = false
            m.sectionSub.visible = false
            m.gridArea.visible = false
            if m.liveGuideBackHint <> invalid then m.liveGuideBackHint.visible = false
        end if
        return
    end if
    if m.uiNotice <> ""
        m.sectionSub.color = THEME_GOLD()
        m.sectionSub.text = m.uiNotice
        return
    end if
    m.sectionSub.color = THEME_MUTED()
    count = m.items.Count()
    if m.gridState = "loading"
        m.sectionSub.text = "Cargando contenido…"
    else if m.gridState = "error"
        m.sectionSub.text = "No se pudo cargar el contenido"
    else if count = 0
        m.sectionSub.text = "No hay contenido disponible"
    else if IsLiveSection(nav.id)
        catTxt = ""
        if nav.id = "vivo" and m.catIdx >= 0 and m.catIdx < m.categories.Count()
            catTxt = SafeStr(m.categories[m.catIdx].name) + "  ·  "
        end if
        m.sectionSub.text = catTxt + count.ToStr() + Tern(count = 1, " canal", " canales")
    else
        unidad = Tern(IsVodSection(nav.id) or nav.id = "search" or nav.id = "history", " títulos", " canales")
        totalRows = Int((count - 1) / GRID_COLS()) + 1
        rowTxt = ""
        if totalRows > VisRows()
            curRow = m.rowOffset + 1
            rowTxt = "  ·  fila " + curRow.ToStr() + " de " + totalRows.ToStr()
        end if
        m.sectionSub.text = count.ToStr() + unidad + rowTxt
    end if
end sub
sub SetHardwareIndicator(prefix as String, value as Dynamic)
    isYes = (value = true)
    isNo = (value = false)
    checkShort = m.top.FindNode(prefix + "CheckShort")
    checkLong = m.top.FindNode(prefix + "CheckLong")
    checkX1 = m.top.FindNode(prefix + "X1")
    checkX2 = m.top.FindNode(prefix + "X2")
    checkUnknown = m.top.FindNode(prefix + "Unknown")
    if checkShort <> invalid then checkShort.visible = isYes
    if checkLong <> invalid then checkLong.visible = isYes
    if checkX1 <> invalid then checkX1.visible = isNo
    if checkX2 <> invalid then checkX2.visible = isNo
    if checkUnknown <> invalid then checkUnknown.visible = (value = invalid)
end sub
sub RenderHardwareSummary()
    info = m.top.hardwareInfo
    if info = invalid then return
    name = SafeStr(info.modelName)
    if name = "" then name = "Roku " + SafeStr(info.model)
    resolution = SafeStr(info.videoMode)
    if resolution = "" then resolution = "No determinado"
    m.hardwareModel.text = name
    m.hardwareResolution.text = resolution
    SetHardwareIndicator("avc", info.avc)
    SetHardwareIndicator("hevc", info.hevc)
    m.hardwareCompat2.text = ""
    if info.avc = true and info.hevc = true
        m.hardwareCompat1.color = "0xA3CFA6FF"
        m.hardwareCompat1.text = "Este Roku reproduce contenido compatible con H.264 y H.265."
        else if info.avc = true and info.hevc = false
        m.hardwareCompat1.color = "0xF2A38CFF"
        m.hardwareCompat1.text = "H.264 disponible · Modo de compatibilidad activo."
        m.hardwareCompat2.color = "0xB9D3CEFF"
        m.hardwareCompat2.text = "Praxi probará automáticamente fuentes alternativas compatibles." 
    else if info.avc = invalid or info.hevc = invalid
        m.hardwareCompat1.color = "0xB9D3CEFF"
        m.hardwareCompat1.text = "No se pudo comprobar la compatibilidad de video."
    else
        m.hardwareCompat1.color = "0xF2A38CFF"
        m.hardwareCompat1.text = "Este Roku no confirmó compatibilidad con H.264 ni H.265."
    end if
end sub
sub RenderCategories()
    if m.NAV = invalid then return
    if m.navIdx < 0 then return
    if m.navIdx >= m.NAV.Count() then return
    m.catRow.RemoveChildren(m.catRow.GetChildren(-1, 0))
    m.liveCatOverlay.RemoveChildren(m.liveCatOverlay.GetChildren(-1, 0))
    m.liveCatOverlay.visible = false
    nav = m.NAV[m.navIdx]
    m.catRow.visible = true
    if nav.id = "vivo"
        if m.liveGuideActive = true
            m.catRow.visible = false
            return
        end if
        RenderLiveCategories()
        return
    end if
    if nav.id = "home" or nav.id = "history" or nav.id = "settings" or nav.id = "search" or nav.id = "youtube" or nav.id = "framextv" or nav.id = "fxseries" or nav.id = "anime"
        m.catRow.visible = false
        return
    end if
    CHIP_H = 58 : FS = 20 : AVAIL_W = 1760
    widths = []
    for i = 0 to m.categories.Count() - 1
        widths.Push(52 + TextW(SafeStr(m.categories[i].name), FS) + 22)
    end for
    shift = 0
    if m.catIdx > 0
        endX = 0
        for i = 0 to m.catIdx
            endX = endX + widths[i] + 12
        end for
        if endX > AVAIL_W - 40 then shift = AVAIL_W - endX - 40
    end if
    x = shift
    for i = 0 to m.categories.Count() - 1
        label = SafeStr(m.categories[i].name) : w = widths[i]
        if x + w > -50 and x < AVAIL_W + 50
            chip = m.catRow.CreateChild("Group")
            chip.translation = [x, 0]
            focused = (m.region = "cats") and (i = m.catIdx)
            bg = chip.CreateChild("Poster")
            bg.width = w : bg.height = CHIP_H
            bg.loadDisplayMode = "scaleToFill"
            bg.uri = Tern(focused or i = m.catIdx, "pkg:/images/ui/praxi_pill_focus.png", "pkg:/images/ui/praxi_pill_idle.png")
            txt = chip.CreateChild("Label")
            txt.text = label : txt.font = ThemeFont(FS, true)
            txt.color = Tern(focused or i = m.catIdx, "0xFFFFFFFF", "0xE9E4D6FF")
            txt.translation = [52, 0] : txt.height = CHIP_H : txt.vertAlign = "center"
        end if
        x = x + w + 12
    end for
end sub

sub RenderLiveCategories()
    m.catRow.visible = true
    if m.categories.Count() = 0 then return
    widths = []
    cursor = m.catIdx
    if m.region = "cats" then cursor = m.liveCatCursor
    for i = 0 to m.categories.Count() - 1
        w = TextW(SafeStr(m.categories[i].name), 32) + 56
        if w < 180 then w = 180
        if w > 460 then w = 460
        widths.Push(w)
    end for
    shift = 0
    endX = 0
    for i = 0 to cursor
        endX = endX + widths[i] + 20
    end for
    if endX > 1740 then shift = 1740 - endX
    x = shift
    for i = 0 to m.categories.Count() - 1
        w = widths[i]
        if x + w > -40 and x < 1800
            chip = m.catRow.CreateChild("Group")
            chip.translation = [x, 0]
            focused = (m.region = "cats" and i = m.liveCatCursor)
            selected = (i = m.catIdx)
            bg = chip.CreateChild("Rectangle")
            bg.width = w : bg.height = 84
            bg.color = Tern(focused, "0x173F42FF", Tern(selected, "0x0D242AFF", "0x0D242AFF"))
            edge = chip.CreateChild("Rectangle")
            edge.width = w : edge.height = 3
            edge.color = Tern(focused or selected, "0x7FD1C7FF", "0x1D4E52FF")
            label = chip.CreateChild("Label")
            label.text = SafeStr(m.categories[i].name)
            label.font = ThemeFont(32, true)
            label.color = Tern(focused or selected, "0xF8F5EEFF", "0xCFE3DFFF")
            label.translation = [18, 0]
            label.width = w - 36 : label.height = 84
            label.horizAlign = "center" : label.vertAlign = "center"
        end if
        x = x + w + 20
    end for
end sub

sub CalculateFullPanelWidth(mode as String)
    widthKey = "sections"
    if mode = "channels" and m.catIdx >= 0 and m.catIdx < m.categories.Count()
        widthKey = "channels:" + GetCatId(m.categories[m.catIdx]).ToStr()
    end if
    if widthKey = m.fullPanelWidthKey then return
    widest = 0
    if mode = "channels"
        for each entry in m.items
            w = TextW(SafeStr(entry.name), 17)
            if w > widest then widest = w
        end for
        m.fullPanelWidth = widest + 196
        if m.catIdx >= 0 and m.catIdx < m.categories.Count()
            headingWidth = TextW(UCase(SafeStr(m.categories[m.catIdx].name)), 25) + 60
            if headingWidth > m.fullPanelWidth then m.fullPanelWidth = headingWidth
        end if
        if m.fullPanelWidth < 460 then m.fullPanelWidth = 460
        if m.fullPanelWidth > 650 then m.fullPanelWidth = 650
    else
        for each entry in m.categories
            w = TextW(SafeStr(entry.name), 17)
            if w > widest then widest = w
        end for
        m.fullPanelWidth = widest + 112
        if m.fullPanelWidth < 390 then m.fullPanelWidth = 390
        if m.fullPanelWidth > 540 then m.fullPanelWidth = 540
    end if
    m.fullPanelWidthKey = widthKey
end sub
sub RenderFullLivePanel()
    if m.NAV = invalid then return
    if m.navIdx < 0 then return
    if m.navIdx >= m.NAV.Count() then return
    m.liveCatOverlay.RemoveChildren(m.liveCatOverlay.GetChildren(-1, 0))
    if m.fullPanelMode = ""
        m.liveCatOverlay.visible = false
        return
    end if
    m.liveCatOverlay.visible = true
    PANEL_X = 80
    PANEL_Y = 54
    PANEL_W = m.fullPanelWidth
    PANEL_H = 972
    ROW_X = 100
    ROW_W = PANEL_W - 40
    shade = m.liveCatOverlay.CreateChild("Rectangle")
    shade.width = 1920 : shade.height = 1080 : shade.color = "0x00000066"
    panel = m.liveCatOverlay.CreateChild("Rectangle")
    panel.translation = [PANEL_X, PANEL_Y] : panel.width = PANEL_W : panel.height = PANEL_H : panel.color = "0x3B2A27F2"
    borderTop = m.liveCatOverlay.CreateChild("Rectangle")
    borderTop.translation = [PANEL_X, PANEL_Y] : borderTop.width = PANEL_W : borderTop.height = 2 : borderTop.color = "0x3B2A27FF"
    accent = m.liveCatOverlay.CreateChild("Rectangle")
    accent.translation = [PANEL_X, PANEL_Y] : accent.width = 5 : accent.height = PANEL_H : accent.color = THEME_ACCENT()
    eyebrow = m.liveCatOverlay.CreateChild("Label")
    eyebrow.translation = [ROW_X, 98] : eyebrow.width = ROW_W : eyebrow.height = 26
    eyebrow.font = ThemeFont(16, true) : eyebrow.color = THEME_ACCENT_LT()
    eyebrow.text = "PRAXI · TV EN VIVO"
    title = m.liveCatOverlay.CreateChild("Label")
    title.translation = [ROW_X, 126] : title.width = ROW_W : title.height = 44
    title.font = ThemeFont(25, true) : title.color = THEME_TEXT()
    title.ellipsisText = "..."
    if m.fullPanelMode = "channels" and m.catIdx >= 0 and m.catIdx < m.categories.Count()
        title.text = UCase(SafeStr(m.categories[m.catIdx].name))
    else
        title.text = "CATEGORÍAS"
    end if
    if m.fullPanelMode = "loading"
        title.text = "Cargando canales…"
        return
    end if
    source = m.categories
    if m.fullPanelMode = "channels" then source = m.items
    if source.Count() = 0
        emptyMsg = m.liveCatOverlay.CreateChild("Label")
        emptyMsg.translation = [ROW_X, 230] : emptyMsg.width = ROW_W : emptyMsg.height = 100
        emptyMsg.wrap = true : emptyMsg.font = ThemeFont(20, false) : emptyMsg.color = THEME_MUTED()
        emptyMsg.text = "No hay canales disponibles en esta categoría."
        helpEmpty = m.liveCatOverlay.CreateChild("Label")
        helpEmpty.translation = [ROW_X, 956] : helpEmpty.width = ROW_W : helpEmpty.height = 26
        helpEmpty.font = ThemeFont(17, false) : helpEmpty.color = THEME_MUTED()
        helpEmpty.text = "Atrás · Cerrar"
        return
    end if
    VISIBLE = 9
    startI = m.fullPanelCursor - Int(VISIBLE / 2)
    if startI < 0 then startI = 0
    maxStart = source.Count() - VISIBLE
    if maxStart < 0 then maxStart = 0
    if startI > maxStart then startI = maxStart
    lastI = startI + VISIBLE - 1
    if lastI > source.Count() - 1 then lastI = source.Count() - 1
    if lastI < startI then return
    for i = startI to lastI
        entry = source[i]
        row = m.liveCatOverlay.CreateChild("Group")
        row.translation = [ROW_X, 194 + (i - startI) * 74]
        focusedRow = (i = m.fullPanelCursor)
        mainW = Tern(m.fullPanelMode = "channels", ROW_W - 64, ROW_W)
        bg = row.CreateChild("Rectangle")
        bg.width = mainW : bg.height = 64
        active = (m.fullPanelMode = "channels" and i = m.gridIdx)
        if focusedRow
            bg.color = THEME_ACCENT()
        else if active
            bg.color = "0x3B2A27FF"
        else
            bg.color = "0x3B2A27EB"
        end if
        marker = row.CreateChild("Rectangle")
        marker.width = 4 : marker.height = 64
        marker.color = Tern(active and not focusedRow, THEME_ACCENT_LT(), "0x00000000")
        xText = 22
        if m.fullPanelMode = "channels"
            logo = row.CreateChild("Poster")
            logo.uri = FirstImageUrl(entry) : logo.translation = [14, 9]
            logo.width = 56 : logo.height = 46 : logo.loadDisplayMode = "scaleToFit"
            xText = 82
        else
            dot = row.CreateChild("Rectangle")
            dot.translation = [18, 27] : dot.width = 8 : dot.height = 8
            dot.color = Tern(focusedRow, "0xFFFFFFFF", THEME_ACCENT())
            xText = 46
        end if
        textWidth = mainW - xText - 14
        if m.fullPanelMode = "categories" then textWidth = textWidth - 42
        needsScroll = (m.fullPanelMode = "channels" and focusedRow and TextW(SafeStr(entry.name), 17) > textWidth)
        if needsScroll
            label = row.CreateChild("ScrollingLabel")
            label.text = SafeStr(entry.name) : label.translation = [xText, 0]
            label.maxWidth = textWidth : label.height = 64 : label.vertAlign = "center"
            label.scrollSpeed = 48 : label.repeatCount = -1
            label.font = ThemeFont(20, true) : label.color = "0xFFFFFFFF"
        else
            label = row.CreateChild("Label")
            label.text = SafeStr(entry.name) : label.translation = [xText, 0]
            label.width = textWidth : label.height = 64 : label.vertAlign = "center"
            label.ellipsisText = "..." : label.font = ThemeFont(20, focusedRow)
            label.color = "0xFFFFFFFF"
        end if
        if m.fullPanelMode = "categories" and IsCatAdult(entry)
            lockBadge = row.CreateChild("Label")
            lockBadge.text = "+18" : lockBadge.translation = [ROW_W - 54, 0] : lockBadge.width = 48 : lockBadge.height = 64
            lockBadge.vertAlign = "center" : lockBadge.horizAlign = "center"
            lockBadge.font = ThemeFont(18, true) : lockBadge.color = THEME_GOLD()
        else if m.fullPanelMode = "categories"
            arrow = row.CreateChild("Label")
            arrow.text = ">" : arrow.translation = [ROW_W - 36, 0] : arrow.width = 28 : arrow.height = 64
            arrow.vertAlign = "center" : arrow.horizAlign = "center"
            arrow.font = ThemeFont(20, true) : arrow.color = Tern(focusedRow, "0xFFFFFFFF", THEME_MUTED())
        end if
    end for
    help = m.liveCatOverlay.CreateChild("Label")
    help.translation = [ROW_X, 958] : help.width = ROW_W : help.height = 26
    help.font = ThemeFont(17, false) : help.color = THEME_MUTED()
    if m.fullPanelMode = "channels"
        help.text = "OK Ver  ·  Atrás Categorías"
    else
        help.text = "OK Abrir carpeta  ·  Atrás Cerrar"
    end if
end sub
sub OpenFullLivePanel()
    RecoveryCancel()
    if m.items.Count() > 0
        m.fullPanelMode = "channels"
        CalculateFullPanelWidth("channels")
        m.fullPanelCursor = m.gridIdx
        if m.fullPanelCursor < 0 or m.fullPanelCursor >= m.items.Count() then m.fullPanelCursor = 0
    else
        m.fullPanelMode = "categories"
        CalculateFullPanelWidth("categories")
        m.fullPanelCursor = m.catIdx
    end if
    m.fullPanelWaiting = false
    RenderFullLivePanel()
    if m.fullPanelSlide <> invalid then m.fullPanelSlide.control = "start"
end sub
sub CloseFullLivePanel()
    m.fullPanelMode = ""
    m.fullPanelWaiting = false
    RenderFullLivePanel()
end sub
sub FullCategoryLoaded()
    if not m.fullPanelWaiting or not HasCurrentCategory() then return
    m.fullPanelWaiting = false
    m.fullPanelMode = "channels"
    CalculateFullPanelWidth("channels")
    m.fullPanelCursor = 0
    key = GetCatId(m.categories[m.catIdx]).ToStr()
    if m.fullPanelPositions[key] <> invalid then m.fullPanelCursor = m.fullPanelPositions[key]
    if m.fullPanelCursor < 0 or m.fullPanelCursor >= m.items.Count() then m.fullPanelCursor = 0
    RenderFullLivePanel()
end sub
sub RenderGrid()
    if m.NAV = invalid then return
    if m.navIdx < 0 then return
    if m.navIdx >= m.NAV.Count() then return
    if m.liveGuideActive = true and m.liveGuideGenreSelected <> true then return
    if m.liveGuideActive = true and m.liveLoadingCard <> invalid then m.liveLoadingCard.visible = false
    if PraxiIsKids() then KidsFilterGrid()
    StopLivePreview()
    m.liveListGroup = invalid
    m.liveListTitle = invalid
    m.liveLoadingTileNode = invalid
    m.liveCardNodes = {}
    m.gridArea.RemoveChildren(m.gridArea.GetChildren(-1, 0))
    m.fxTiles = {}
    FxClearTweens()
    RenderHeader()
    if m.liveGuideActive = true and m.liveProbeActive and m.items.Count() = 0
        RenderLiveProbeLoadingCard()
        RenderLiveProbeOverlay()
        return
    end if
    if m.liveProbeActive and m.items.Count() = 0 and m.NAV[m.navIdx].id = "vivo"
        RenderLiveProbeLoadingCard()
        RenderLiveProbeOverlay()
        return
    end if
    if m.gridState = "loading"
        MakeStatusLabel(Tern(m.liveProbeActive, "Cargando canales...", "Cargando..."))
        RenderLiveProbeOverlay()
        return
    else if m.gridState = "locked"
        MakeLockedState()
        RenderLiveProbeOverlay()
        return
    else if m.gridState = "error"
        MakeErrorState()
        RenderLiveProbeOverlay()
        return
    else if m.gridState = "empty"
        MakeEmptyState()
        RenderLiveProbeOverlay()
        return
    else if m.gridState = "maintenance"
        MakeMaintenanceState()
        RenderLiveProbeOverlay()
        return
    else if m.gridState = "nohevc"
        MakeNoHevcState()
        RenderLiveProbeOverlay()
        return
    end if
    nav = m.NAV[m.navIdx]
    if IsLiveSection(nav.id)
        MakeLiveBrowser()
        RenderLiveProbeOverlay()
        return
    end if
    if FxIsMovies()
        FxRenderRows()
        RenderLiveProbeOverlay()
        return
    end if
    if IsVodSection(nav.id) or nav.id = "search" or nav.id = "history"
        MakeTileGrid(true)
    else
        MakeTileGrid(false)
    end if
    RenderLiveProbeOverlay()
end sub
sub MakeLiveBrowser()
    if m.region = "preview"
        MakeLivePreview()
        return
    end if
    if m.items.Count() = 0 then return
    if m.gridIdx < 0 then m.gridIdx = 0
    maxLiveIndex = m.items.Count() - 1
    if LiveProbeHasLoadMore() then maxLiveIndex = m.items.Count()
    if m.gridIdx > maxLiveIndex then m.gridIdx = maxLiveIndex
    firstRow = Int(m.rowOffset / 3)
    currentRow = Int(m.gridIdx / 3)
    if currentRow < firstRow then firstRow = currentRow
    if currentRow >= firstRow + 3 then firstRow = currentRow - 2
    if firstRow < 0 then firstRow = 0
    m.rowOffset = firstRow * 3
    last = m.rowOffset + 8
    if last > m.items.Count() - 1 then last = m.items.Count() - 1
    m.liveListGroup = m.gridArea
    for i = m.rowOffset to last
        AppendLiveChannelRow(m.gridArea, m.items[i], i, Int((i - m.rowOffset) / 3) * Tern(m.liveGuideActive = true, 260, 228))
    end for
    AddLiveLoadingTile()
end sub

sub MakeLivePreview()
    if m.items.Count() = 0 then return
    if m.gridIdx < 0 then m.gridIdx = 0
    if m.gridIdx > m.items.Count() - 1 then m.gridIdx = m.items.Count() - 1
    it = m.items[m.gridIdx]
    playingCode = SafeStr(m.player.channelCode)
    isSelectedPlaying = (m.player.visible and playingCode <> "" and SafeStr(it.channelCode) = playingCode)
    preview = m.gridArea.CreateChild("Group")
    preview.translation = [40, 80]
    panel = preview.CreateChild("Rectangle")
    panel.width = 1044 : panel.height = 726
    panel.color = "0x0D242AFF"
    edge = preview.CreateChild("Rectangle")
    edge.width = 1044 : edge.height = 4
    edge.color = "0x7FD1C7FF"
    art = preview.CreateChild("Poster")
    art.uri = FirstImageUrl(it)
    art.width = 430 : art.height = 290
    art.translation = [307, 110]
    art.loadDisplayMode = "scaleToFit"
    state = preview.CreateChild("Label")
    state.text = Tern(isSelectedPlaying, "EN VIVO", "CANAL " + (m.gridIdx + 1).ToStr())
    state.font = ThemeFont(26, true)
    state.color = "0x7FD1C7FF"
    state.translation = [28, 440]
    state.width = 300 : state.height = 42
    name = preview.CreateChild("Label")
    name.text = SafeStr(it.name)
    name.font = ThemeFont(40, true)
    name.color = "0xF8F5EEFF"
    name.translation = [28, 500]
    name.width = 988 : name.height = 58
    name.ellipsisText = "..."
    actions = ["Ver canal"]
    widths = [300]
    x = 28
    for i = 0 to actions.Count() - 1
        focused = (m.region = "preview" and m.previewBtnIdx = i)
        btn = preview.CreateChild("Rectangle")
        btn.translation = [x, 650]
        btn.width = widths[i] : btn.height = 64
        btn.color = Tern(focused, "0x3E9C93FF", "0x173F42FF")
        label = preview.CreateChild("Label")
        label.text = actions[i]
        label.font = ThemeFont(26, true)
        label.color = "0xF8F5EEFF"
        label.translation = [x, 650]
        label.width = widths[i] : label.height = 64
        label.horizAlign = "center" : label.vertAlign = "center"
        x = x + widths[i] + 24
    end for
    m.liveListGroup = invalid
end sub

sub EnsureLiveChannelVisible()
    currentRow = Int(m.gridIdx / 3)
    firstRow = Int(m.rowOffset / 3)
    if currentRow < firstRow
        firstRow = currentRow
    else if currentRow >= firstRow + 3
        firstRow = currentRow - 2
    end if
    if firstRow < 0 then firstRow = 0
    m.rowOffset = firstRow * 3
end sub

sub MakeStatusLabel(msg as String)
    if m.NAV = invalid then return
    if m.navIdx < 0 then return
    if m.navIdx >= m.NAV.Count() then return
    id = m.NAV[m.navIdx].id
    tileH = Tern(IsVodSection(id) or id = "search" or id = "history", POSTER_TILE_H(), CH_TILE_H())
    stepX = PraxiSafeTileWidth() + 19.6
    startX = 86
    stepY = tileH + TILE_LABEL_H() + GRID_GAP()
    for row = 0 to VisRows() - 1
        for col = 0 to GRID_COLS() - 1
            sk = m.gridArea.CreateChild("Poster")
            sk.width  = PraxiSafeTileWidth()
            sk.height = tileH + TILE_LABEL_H()
            sk.translation = [startX + col * stepX, row * stepY]
            sk.loadDisplayMode = "scaleToFill"
            sk.uri = Tern(IsVodSection(id) or id = "search", "pkg:/images/ui/glass_tile_poster.png", "pkg:/images/ui/glass_tile_land.png")
            sk.opacity = 0.65
        end for
    end for
    lbl = m.gridArea.CreateChild("Label")
    lbl.text = msg
    lbl.font = ThemeFont(24, true)
    lbl.color = THEME_MUTED()
    lbl.translation = [0, 640]
    lbl.width = 1682
    lbl.horizAlign = "center"
end sub
sub MakeLockedState()
    g = m.gridArea.CreateChild("Group")
    g.translation = [0, 130]
    lockBg = g.CreateChild("Rectangle")
    lockBg.width  = 104
    lockBg.height = 104
    lockBg.translation = [789, 0]
    lockBg.color = "0x3B2A27FF"
    lockPic = g.CreateChild("Poster")
    lockPic.uri = "pkg:/images/ui/lock.png"
    lockPic.width = 58
    lockPic.height = 58
    lockPic.translation = [812, 23]
    lockPic.loadDisplayMode = "scaleToFit"
    title = g.CreateChild("Label")
    title.text = "Contenido para mayores de 18"
    title.font = ThemeFont(32, true)
    title.color = THEME_TEXT()
    title.translation = [0, 128]
    title.width = 1682
    title.horizAlign = "center"
    sub1 = g.CreateChild("Label")
    sub1.text = "Esta sección está protegida por el control parental."
    sub1.font = ThemeFont(20, false)
    sub1.color = THEME_MUTED()
    sub1.translation = [341, 178]
    sub1.width = 1000
    sub1.horizAlign = "center"
    sub1.wrap = true
    sub2 = g.CreateChild("Label")
    sub2.text = "Pulsa OK e introduce tu PIN para continuar."
    sub2.font = ThemeFont(21, false)
    sub2.color = THEME_MUTED()
    sub2.translation = [341, 214]
    sub2.width = 1000
    sub2.horizAlign = "center"
    sub2.wrap = true
    btn = g.CreateChild("Rectangle")
    btn.width  = 310
    btn.height = 58
    btn.translation = [686, 276]
    btn.color = THEME_ACCENT()
    btnLbl = g.CreateChild("Label")
    btnLbl.text = "Desbloquear · OK"
    btnLbl.font = ThemeFont(21, true)
    btnLbl.color = "0xFFFFFFFF"
    btnLbl.translation = [686, 276]
    btnLbl.width  = 310
    btnLbl.height = 58
    btnLbl.horizAlign = "center"
    btnLbl.vertAlign  = "center"
end sub
sub MakeNoHevcState()
    g = m.gridArea.CreateChild("Group")
    g.translation = [0, 150]
    title = g.CreateChild("Label")
    title.text = "Este Roku no puede reproducir este formato"
    title.font = ThemeFont(30, true)
    title.color = THEME_TEXT()
    title.translation = [0, 110]
    title.width = 1682
    title.horizAlign = "center"
    sub_ = g.CreateChild("Label")
    sub_.text = "No se pudo reproducir este título. Otros títulos pueden usar formatos compatibles."
    sub_.font = ThemeFont(23, false)
    sub_.color = THEME_MUTED()
    sub_.translation = [431, 158]
    sub_.width = 820
    sub_.horizAlign = "center"
    sub_.wrap = true
end sub
sub MakeErrorState()
    if m.NAV = invalid then return
    if m.navIdx < 0 then return
    if m.navIdx >= m.NAV.Count() then return
    g = m.gridArea.CreateChild("Group")
    g.translation = [0, 150]
    badge = g.CreateChild("Rectangle")
    badge.width = 84
    badge.height = 84
    badge.translation = [799, 0]
    badge.color = THEME_ERR_BG()
    icon = g.CreateChild("Label")
    icon.text = "!"
    icon.font = ThemeFont(46, true)
    icon.color = THEME_ERR_ICON()
    icon.translation = [799, 0]
    icon.width = 84
    icon.height = 84
    icon.horizAlign = "center"
    icon.vertAlign  = "center"
    title = g.CreateChild("Label")
    nav = m.NAV[m.navIdx]
    title.text = Tern(IsLiveSection(nav.id), "No se pudo cargar esta sección", "No se pudo cargar el contenido")
    title.font = ThemeFont(30, true)
    title.color = THEME_TEXT()
    title.translation = [0, 110]
    title.width = 1682
    title.horizAlign = "center"
    sub_ = g.CreateChild("Label")
    sub_.text = "Revisa tu conexión o inténtalo de nuevo. Aquí tienes el detalle del error."
    sub_.font = ThemeFont(23, false)
    sub_.color = THEME_MUTED()
    sub_.translation = [431, 158]
    sub_.width = 820
    sub_.horizAlign = "center"
    sub_.wrap = true
    detailBg = g.CreateChild("Rectangle")
    detailBg.width = 1000
    detailBg.height = 96
    detailBg.translation = [341, 210]
    detailBg.color = "0x3B2A27FF"
    detail = g.CreateChild("Label")
    detail.text = m.errorDetail
    detail.font = ThemeFont(19, false)
    detail.color = "0xF2A38CFF"
    detail.translation = [365, 224]
    detail.width = 952
    detail.height = 70
    detail.wrap = true
    detail.maxLines = 3
    btn = g.CreateChild("Rectangle")
    btn.width = 240
    btn.height = 54
    btn.translation = [721, 334]
    btn.color = THEME_ACCENT()
    btnLbl = g.CreateChild("Label")
    btnLbl.text = "Reintentar · OK"
    btnLbl.font = ThemeFont(20, true)
    btnLbl.color = "0xFFFFFFFF"
    btnLbl.translation = [721, 334]
    btnLbl.width = 240
    btnLbl.height = 54
    btnLbl.horizAlign = "center"
    btnLbl.vertAlign  = "center"
end sub
sub MakeMaintenanceState()
    lbl = m.gridArea.CreateChild("Label")
    lbl.translation = [0, 380]
    lbl.width = 1700
    lbl.text = "Mantenimiento"
    lbl.font = ThemeFont(40, true)
    lbl.color = THEME_TEXT()
    lbl.horizAlign = "center"
end sub

sub MakeEmptyState()
    if m.NAV = invalid then return
    if m.navIdx < 0 then return
    if m.navIdx >= m.NAV.Count() then return
    nav = m.NAV[m.navIdx]
    g = m.gridArea.CreateChild("Group")
    g.translation = [0, 170]
    badge = g.CreateChild("Rectangle")
    badge.width = 92
    badge.height = 92
    badge.translation = [795, 0]
    badge.color = THEME_SURFACE()
    icon = g.CreateChild("Label")
    icon.text = "—"
    icon.font = ThemeFont(38, true)
    icon.color = THEME_ACCENT_LT()
    icon.translation = [795, 0]
    icon.width = 92
    icon.height = 92
    icon.horizAlign = "center"
    icon.vertAlign  = "center"
    title = g.CreateChild("Label")
    title.font = ThemeFont(30, true)
    title.color = THEME_TEXT()
    title.translation = [0, 116]
    title.width = 1682
    title.horizAlign = "center"
    if nav.id = "vivo" and HasCurrentCategory()
        title.text = Tern(nav.id = "history", "Aún no has visto contenido", "Todavía no hay contenido")
    else
        title.text = Tern(nav.id = "history", "Aún no has visto contenido", "Todavía no hay contenido")
    end if
    sub_ = g.CreateChild("Label")
    sub_.font = ThemeFont(23, false)
    sub_.color = THEME_MUTED()
    sub_.translation = [381, 166]
    sub_.width = 920
    sub_.horizAlign = "center"
    sub_.wrap = true
    sub_.text = Tern(nav.id = "history", "Aquí aparecerá lo que reproduzcas para que puedas retomarlo.", "Prueba con otra categoría.")
end sub
sub MakeTileGrid(isPoster as Boolean)
    if m.NAV = invalid then return
    if m.navIdx < 0 then return
    if m.navIdx >= m.NAV.Count() then return
    tileH   = Tern(isPoster, POSTER_TILE_H(), CH_TILE_H())
    labelH  = TILE_LABEL_H()
    stepX   = PraxiSafeTileWidth() + 19.6
    startX = 86
    stepY   = tileH + labelH + GRID_GAP()
    cols    = GRID_COLS()
    isMovies = FxIsMovies()
    firstIdx = m.rowOffset * cols
    lastIdx  = firstIdx + (VisRows() * cols) - 1
    if lastIdx > m.items.Count() - 1 then lastIdx = m.items.Count() - 1
    for i = firstIdx to lastIdx
        it = m.items[i]
        col = i mod cols
        row = Int(i / cols) - m.rowOffset
        focused = (m.region = "grid") and (i = m.gridIdx)
        tile = m.gridArea.CreateChild("Group")
        tile.translation = [startX + col * stepX, row * stepY]
        tile.scaleRotateCenter = [PraxiSafeTileWidth() / 2.0, (tileH + labelH) / 2.0]
        if isMovies and focused
            tile.scale = [FxFocusScale(), FxFocusScale()]
        end if
        if focused or isMovies
            ring = tile.CreateChild("Rectangle")
            ring.width  = PraxiSafeTileWidth() + 12
            ring.height = tileH + labelH + 12
            ring.translation = [-6, -6]
            ring.color = THEME_ACCENT()
            ring.visible = focused
            if isMovies
                m.fxTiles[i.ToStr()] = { group: tile, ring: ring }
            end if
        end if
        wrap = tile.CreateChild("Poster")
        wrap.width = PraxiSafeTileWidth()
        wrap.height = tileH + labelH
        wrap.loadDisplayMode = "scaleToFill"
        wrap.uri = Tern(isPoster, "pkg:/images/ui/glass_tile_poster.png", "pkg:/images/ui/glass_tile_land.png")
        posterUri = SafeStr(it._historyPoster)
        if posterUri = "" then posterUri = PosterImageUrl(it, PraxiSafeTileWidth())
        if m.NAV[m.navIdx].id = "history"
            titleCard = tile.CreateChild("Rectangle")
            titleCard.width = PraxiSafeTileWidth()
            titleCard.height = tileH
            titleCard.color = "0x173F42FF"
            titleLbl = tile.CreateChild("Label")
            titleLbl.translation = [12, 12]
            titleLbl.width = PraxiSafeTileWidth() - 24
            titleLbl.height = tileH - 24
            titleLbl.wrap = true
            titleLbl.maxLines = 4
            titleLbl.horizAlign = "center"
            titleLbl.vertAlign = "center"
            titleLbl.font = ThemeFont(22, true)
            titleLbl.color = THEME_TEXT()
            titleLbl.text = SafeStr(it.name)
        end if
        img = tile.CreateChild("Poster")
        SetRemotePoster(img, PraxiSafeTileWidth(), tileH, posterUri)
        if isPoster and SafeStr(it.audioLanguage) <> ""
            audioBg = tile.CreateChild("Rectangle")
            audioBg.width = 122 : audioBg.height = 30 : audioBg.translation = [8, 8]
            audioBg.color = "0x0D242AEE"
            audioLbl = tile.CreateChild("Label")
            audioLbl.text = "AUDIO ESPAÑOL"
            audioLbl.font = ThemeFont(14, true) : audioLbl.color = "0xF8F5EEFF"
            audioLbl.translation = [8, 8] : audioLbl.width = 122 : audioLbl.height = 30
            audioLbl.horizAlign = "center" : audioLbl.vertAlign = "center"
        end if
        if isPoster
            codecText = VodCodecForItem(it)
            if codecText <> ""
                codecBg = tile.CreateChild("Rectangle")
                codecBg.width = 120
                codecBg.height = 30
                codecBg.translation = [PraxiSafeTileWidth() - 128, 8]
                codecBg.color = "0x3B2A27E8"
                codecLbl = tile.CreateChild("Label")
                codecLbl.text = codecText.Replace("H.264/", "").Replace("H.265/", "")
                codecLbl.font = ThemeFont(15, true)
                codecLbl.color = "0xE9E4D6FF"
                codecLbl.translation = [PraxiSafeTileWidth() - 128, 8]
                codecLbl.width = 120
                codecLbl.height = 30
                codecLbl.horizAlign = "center"
                codecLbl.vertAlign = "center"
            end if
        end if
        if not isPoster
            liveBg = tile.CreateChild("Rectangle")
            liveBg.width = 68
            liveBg.height = 22
            liveBg.translation = [8, 6]
            liveBg.color = THEME_LIVE()
            liveLbl = tile.CreateChild("Label")
            liveLbl.text = "EN VIVO"
            liveLbl.font = ThemeFont(13, true)
            liveLbl.color = "0xFFFFFFFF"
            liveLbl.translation = [8, 6]
            liveLbl.width = 68
            liveLbl.height = 22
            liveLbl.horizAlign = "center"
            liveLbl.vertAlign  = "center"
            if IsLocked(it)
                lockBg = tile.CreateChild("Rectangle")
                lockBg.width = 34
                lockBg.height = 22
                lockBg.translation = [PraxiSafeTileWidth() - 42, 6]
                lockBg.color = "0x3B2A27CC"
                lockLbl = tile.CreateChild("Label")
                lockLbl.text = "+18"
                lockLbl.font = ThemeFont(13, true)
                lockLbl.color = THEME_GOLD()
                lockLbl.translation = [PraxiSafeTileWidth() - 42, 6]
                lockLbl.width = 34
                lockLbl.height = 22
                lockLbl.horizAlign = "center"
                lockLbl.vertAlign  = "center"
            end if
        end if
        name = tile.CreateChild("Label")
        name.text = SafeStr(it.name)
        name.font = ThemeFont(26, true)
        name.color = THEME_TEXT()
        name.translation = [11, tileH]
        name.width  = PraxiSafeTileWidth() - 22
        name.height = labelH
        name.vertAlign = "center"
        name.ellipsisText = "..."
    end for
end sub
function IsSpanishAudioLabel(value as Dynamic) as Boolean
    label = LCase(SafeStr(value)).Replace("_", "-").Trim()
    if label = "es" or label = "spa" or label = "es-419" or label = "es-mx" or label = "es-es" then return true
    for each token in ["español", "espanol", "spanish", "latino", "castellano"]
        if Instr(1, label, token) > 0 then return true
    end for
    return false
end function
function PosterImageUrl(item as Dynamic, targetWidth as Integer) as String
    url = FirstImageUrl(item)
    prefix = "https://image.tmdb.org/t/p/w500/"
    if Left(url, Len(prefix)) = prefix
        if targetWidth <= 130 then return "https://image.tmdb.org/t/p/w185/" + Mid(url, Len(prefix)+1)
        if targetWidth <= 360 then return "https://image.tmdb.org/t/p/w342/" + Mid(url, Len(prefix)+1)
    end if
    return url
end function
sub SetRemotePoster(poster as Object, width as Integer, height as Integer, uri as String)
    poster.width = width
    poster.height = height
    poster.loadWidth = width
    poster.loadHeight = height
    poster.loadDisplayMode = "limitSize"
    poster.uri = uri
end sub

function FirstImageUrl(it as Object) as String
    if it = invalid then return ""
    for each field in ["showIconUrl", "posterUrl", "showPosterUrl", "poster", "image", "logo", "icon", "background"]
        u = SafeStr(it[field]).Trim()
        if Left(u, 2) = "//" then u = "https:" + u
        if u <> "" then return u
    end for
    if it.posterList <> invalid
        if it.posterList.Count() > 0
        icon = ""
        first = ""
        for each p in it.posterList
            u = SafeStr(p.fileUrl)
            if first = "" then first = u
            if p.fileType = "icon" then icon = u
        end for
        if icon <> "" then return icon
        return first
        end if
    end if
    return ""
end function
function IsLocked(it as Object) as Boolean
    if it.isLock = true then return true
    if SafeStr(it.restricted) = "1" then return true
    return false
end function
function ItemCode(it as Object) as String
    if it.channelCode <> invalid then return SafeStr(it.channelCode)
    if it.contentId <> invalid then return SafeStr(it.contentId)
    if it.id <> invalid then return SafeStr(it.id)
    return ""
end function
function VodContentVersion(it as Object) as String
    for each key in ["contentVersion", "mediaVersion", "assetVersion", "updateTime", "modifyTime", "version"]
        value = SafeStr(it[key])
        if value <> "" then return value
    end for
    return ""
end function
function VodCodecKey(it as Object) as String
    id = ItemCode(it)
    if id = "" then return ""
    return id + "|" + VodContentVersion(it)
end function
function VodCodecForItem(it as Object) as String
    fromApi = Hardware_CodecFromMetadata(it)
    if fromApi <> "" then return fromApi
    key = VodCodecKey(it)
    if key <> "" and m.vodCodecCache[key] <> invalid then return SafeStr(m.vodCodecCache[key])
    return ""
end function
sub OnDetectedVideoCodec(event as Object)
    codec = Hardware_CodecLabel(event.GetData())
    if codec = "" or m.activeVodCodecKey = "" then return
    m.vodCodecCache[m.activeVodCodecKey] = codec
end sub
sub OnDetectedAudioFormat(event as Object)
    audio = SafeStr(event.GetData())
    if audio = "" or m.activeVodCodecKey = "" then return
    m.vodAudioCache[m.activeVodCodecKey] = audio
end sub
function VodAudioForItem(it as Object, data as Dynamic) as String
    fromApi = VodTextValue(data, it, ["audioCodec", "audioFormat", "audio_codec", "soundFormat"])
    if fromApi <> "" then return fromApi
    key = VodCodecKey(it)
    if key <> "" and m.vodAudioCache[key] <> invalid then return SafeStr(m.vodAudioCache[key])
    return ""
end function
function VodRawValue(primary as Dynamic, secondary as Dynamic, keys as Object) as Dynamic
    for each source in [primary, secondary]
        if source <> invalid
            for each key in keys
                value = source[key]
                if value <> invalid
                    if GetInterface(value, "ifArray") <> invalid then return value
                    if SafeStr(value) <> "" then return value
                end if
            end for
        end if
    end for
    return invalid
end function
function VodTextValue(primary as Dynamic, secondary as Dynamic, keys as Object) as String
    value = VodRawValue(primary, secondary, keys)
    if value = invalid then return ""
    if GetInterface(value, "ifArray") <> invalid
        out = ""
        for each part in value
            text = SafeStr(part)
            if text <> ""
                if out <> "" then out = out + " · "
                out = out + text
            end if
        end for
        return out
    end if
    return SafeStr(value)
end function
function VodSynopsis(item as Object, data as Dynamic) as String
    return VodTextValue(data, item, ["synopsis", "summary", "description", "introduce", "introduction", "plot", "programDesc"])
end function
function VodSecondaryLine(item as Object, data as Dynamic) as String
    out = ""
    year = VodTextValue(data, item, ["releaseYear", "year", "premiereYear", "publishYear"])
    genre = VodTextValue(data, item, ["genres", "genre", "genreName", "categoryName"])
    duration = VodTextValue(data, item, ["duration", "timeLen", "totalTime", "playTime", "length"])
    for each value in [year, genre, duration]
        if value <> ""
            if out <> "" then out = out + "  ·  "
            out = out + value
        end if
    end for
    return out
end function
function AddVodTag(root as Object, text as String, x as Integer, y as Integer) as Integer
    if text = "" then return x
    width = TextW(text, 21) + 38
    if width < 104 then width = 104
    bg = root.CreateChild("Rectangle")
    bg.translation = [x, y] : bg.width = width : bg.height = 44 : bg.color = "0x0D242AEE"
    label = root.CreateChild("Label")
    label.translation = [x, y] : label.width = width : label.height = 44
    label.text = text : label.font = ThemeFont(21, true) : label.color = "0xE9E4D6FF"
    label.horizAlign = "center" : label.vertAlign = "center"
    return x + width + 12
end function
sub AddVodTechnicalTags(root as Object, item as Object, data as Dynamic, x as Integer, y as Integer)
    codec = Hardware_CodecFromMetadata(data)
    if codec = "" then codec = VodCodecForItem(item)
    resolution = VodTextValue(data, item, ["resolution", "videoResolution", "definition", "quality"])
    audio = VodAudioForItem(item, data)
    audioLanguage = VodTextValue(data, item, ["audioLanguage", "audioLanguages", "audio_language", "audio_languages", "dubbedLanguage", "dubbed_language"])
    duration = VodTextValue(data, item, ["duration", "timeLen", "totalTime", "playTime", "length"])
    x = AddVodTag(root, codec, x, y)
    x = AddVodTag(root, resolution, x, y)
    if audioLanguage <> "" then x = AddVodTag(root, "AUDIO: " + audioLanguage, x, y)
    x = AddVodTag(root, audio, x, y)
    x = AddVodTag(root, duration, x, y)
end sub
function EpisodeSeasonKey(ep as Object) as String
    return VodTextValue(ep, invalid, ["seasonNumber", "season", "seasonNum", "seasonNo", "seriesNo"])
end function
function EpisodeNumberText(ep as Object) as String
    return VodTextValue(ep, invalid, ["episodeNumber", "episode", "episodeNum", "episodeNo", "seriesEpisode"])
end function
sub OpenVodDetail(item as Object)
    m.vodDetailSources = []
    m.vodDetailSourceIdx = 0
    preferredProvider = SafeStr(item.provider)
    if item.sourceOptions <> invalid and item.sourceOptions.Count() > 0
        for each sourceOption in item.sourceOptions
            m.vodDetailSources.Push(ConvertHdOnlineItem(sourceOption))
            if preferredProvider <> "" and SafeStr(sourceOption.provider) = preferredProvider
                m.vodDetailSourceIdx = m.vodDetailSources.Count()-1
            end if
        end for
    end if
    ' Incluso cuando el catálogo entrega una sola fuente sin sourceOptions,
    ' conservarla para mostrar la tarjeta OPCIÓN 1 en la ficha.
    if m.vodDetailSources.Count() = 0
        if item._isHdOnline = true and item._hdRawItem <> invalid
            m.vodDetailSources.Push(ConvertHdOnlineItem(item._hdRawItem))
        else
            m.vodDetailSources.Push(item)
        end if
    end if
    SortVodDetailSources()
    if m.vodDetailSources.Count() > 0 then item = m.vodDetailSources[m.vodDetailSourceIdx]
    m.vodDetailItem = item
    m.vodDetailData = invalid
    m.vodDetailSeries = invalid
    m.vodDetailSeriesData = invalid
    m.vodDetailEpisodes = []
    m.vodDetailSeasons = []
    m.vodDetailSeasonIdx = 0
    m.vodDetailEpisodeIdx = 0
    m.vodDetailMode = Tern(IsSeries(item), "series", "movie")
    if m.vodDetailMode = "series" then m.vodDetailSeries = item
    m.vodDetailRegion = Tern(m.vodDetailMode = "series", "seasons", "play")
    if m.vodDetailMode = "series" and m.vodDetailSources.Count() > 1 then m.vodDetailRegion = "sources"
    m.vodDetailLoading = true
    m.content.visible = false

    m.vodDetailOverlay.visible = true
    RenderVodDetail()
    if m.detailTask <> invalid then m.detailTask.control = "STOP"
    m.detailTask = invalid
    if item._isLacartoons = true
        m.vodDetailData = item
        lacTask = CreateObject("roSGNode", "LacartoonsTask")
        if lacTask <> invalid
            lacTask.operation = "episodes"
            lacTask.serieId = SafeStr(item.lacSerieId)
            lacTask.tmdbId = SafeStr(item.tmdbId)
            lacTask.jkSlug = SafeStr(item.jkSlug)
            lacTask.serieTitle = SafeStr(item.cleanTitle)
            lacTask.originalTitle = SafeStr(item.originalTitle)
            m.detailTask = lacTask
            m.detailTask.ObserveField("result", "OnLacartoonsEpisodesResp")
            m.detailTask.control = "RUN"
            return
        end if
    end if
    if item._isHdStatic = true
        m.vodDetailData = item
        if m.vodDetailMode = "series" and item.seasons <> invalid
            m.vodDetailSeriesData = item
            m.vodDetailSeasons = item.seasons
        end if
        m.vodDetailLoading = false
        RenderVodDetail()
        return
    end if
    if item._isHdOnline = true and SafeStr(item.kind) = "movie" and m.vodDetailSwitching <> true
        StartHdMovieOptionSearch(item)
    end if
    if item._isHdOnline = true
        m.vodDetailData = item
        hdTask = CreateObject("roSGNode", "HdCatalogTask")
        if hdTask <> invalid
            hdTask.operation = "tmdb_meta"
            hdTask.kind = SafeStr(item.kind)
            hdTask.provider = SafeStr(item.provider)
            hdTask.item = item._hdRawItem
            m.detailTask = hdTask
            m.detailTask.ObserveField("result", "OnHdDetailResp")
            m.detailTask.control = "RUN"
            return
        end if
    end if
    ' Sin fuente local para este título: se cierra la ficha y se informa al usuario.
    m.vodDetailLoading = false
    CloseVodDetail()
    ShowUiNotice("Este título no está disponible.")
end sub
sub SelectVodDetailSource(index as Integer)
    if m.vodDetailSources = invalid or m.vodDetailSources.Count() < 2 then return
    if index < 0 then index = m.vodDetailSources.Count()-1
    if index >= m.vodDetailSources.Count() then index = 0

    ' Cambiar de proveedor no debe reconstruir la ficha ni perder las opciones.
    selected = m.vodDetailSources[index]
    m.vodDetailSourceIdx = index
    m.vodDetailItem = selected
    m.vodDetailData = invalid
    m.vodDetailLoading = true
    if m.vodDetailMode = "series"
        m.vodDetailSeries = selected
        m.vodDetailSeriesData = invalid
        m.vodDetailSeasons = []
        m.vodDetailEpisodes = []
        m.vodDetailRegion = "sources"
    end if

    if m.detailTask <> invalid then m.detailTask.control = "STOP"
    m.detailTask = invalid
    hdTask = CreateObject("roSGNode", "HdCatalogTask")
    if hdTask = invalid
        m.vodDetailLoading = false
        RenderVodDetail()
        return
    end if
    hdTask.operation = "tmdb_meta"
    hdTask.kind = SafeStr(selected.kind)
    hdTask.provider = SafeStr(selected.provider)
    hdTask.item = selected._hdRawItem
    m.detailTask = hdTask
    m.detailTask.ObserveField("result", "OnHdDetailResp")
    m.detailTask.control = "RUN"
    RenderVodDetail()
end sub

sub CloseVodDetail()
    if m.detailTask <> invalid then m.detailTask.control = "STOP"
    m.detailTask = invalid
    StopHdOptionTasks()
    m.hdOptionKey = ""
    m.vodDetailMode = ""
    m.vodDetailSources = []
    m.vodDetailSourceIdx = 0
    m.vodDetailOverlay.visible = false
    m.vodDetailOverlay.RemoveChildren(m.vodDetailOverlay.GetChildren(-1, 0))
    m.seriesMode = false
    m.seriesContentId = ""
    m.content.visible = true
    if m.searchReturnToScreen and m.searchScreen <> invalid
        m.searchReturnToScreen = false
        m.searchScreen.CallFunc("Resume")
        PraxiMemLog("Búsqueda: retorno desde detalle")
    else
        m.top.SetFocus(true)
    end if
end sub
sub RenderVodDetail()
    g = m.vodDetailOverlay
    g.RemoveChildren(g.GetChildren(-1, 0))
    if m.vodDetailMode = "" and not m.vodErrorActive then g.visible = false : return
    g.visible = true
    if m.vodDetailMode = "movie" and m.vodDetailItem <> invalid
        FxRenderMovieBackdrop(g)
    else
        bg = g.CreateChild("Rectangle")
        bg.width = 1920 : bg.height = 1080 : bg.color = "0x0D242AFF"
        card = g.CreateChild("Rectangle")
        card.translation = [64, 54] : card.width = 1792 : card.height = 972 : card.color = "0x0D242AFF"
    end if
    if m.vodDetailMode = "series"
        RenderVodSeriesDetail(g)
    else if m.vodDetailMode <> ""
        RenderVodPlayableDetail(g)
    end if
    ' Popup superpuesto: spinner animado y mensaje mientras queden proveedores pendientes.
    if m.vodDetailMode = "movie" and m.hdOptionTasks <> invalid and m.hdOptionTasks.Count() > 0
        searchShade = g.CreateChild("Rectangle")
        searchShade.width = 1920 : searchShade.height = 1080
        searchShade.color = "0x0D242A88"
        searchPanel = g.CreateChild("Rectangle")
        searchPanel.translation = [500, 398] : searchPanel.width = 920 : searchPanel.height = 252
        searchPanel.color = "0x173F42FF"
        searchAccent = g.CreateChild("Rectangle")
        searchAccent.translation = [500, 398] : searchAccent.width = 8 : searchAccent.height = 252
        searchAccent.color = THEME_ACCENT()
        searchSpinner = g.CreateChild("BusySpinner")
        searchSpinner.translation = [918, 426]
        searchSpinner.uri = "theme:ActionHudSpinner"
        searchSpinner.spinInterval = 1.4
        searchSpinner.control = "start"
        searching = g.CreateChild("Label")
        searching.translation = [550, 548] : searching.width = 820 : searching.height = 54
        searching.text = "Estamos buscando en múltiples fuentes..."
        searching.font = ThemeFont(27, true) : searching.color = THEME_TEXT()
        searching.horizAlign = "center" : searching.vertAlign = "center"
    end if
    if m.vodErrorActive then RenderVodErrorPanel(g)
end sub
sub RenderVodErrorPanel(g as Object)
    help = Help_Get(m.vodErrorCode)

    ' Pantalla editorial de error: composición asimétrica, sin imágenes heredadas.
    bg = g.CreateChild("Rectangle")
    bg.width = 1920 : bg.height = 1080
    bg.color = "0x07111CFF"

    leftPanel = g.CreateChild("Rectangle")
    leftPanel.width = 610 : leftPanel.height = 1080
    leftPanel.color = "0x102433FF"

    topRule = g.CreateChild("Rectangle")
    topRule.translation = [700, 86] : topRule.width = 1110 : topRule.height = 3
    topRule.color = "0x36515EFF"

    brand = g.CreateChild("Label")
    brand.translation = [72, 72] : brand.width = 450 : brand.height = 48
    brand.text = "PRAXI  /  REPRODUCTOR"
    brand.font = ThemeFont(25, true) : brand.color = "0xB8D0D7FF"
    brand.vertAlign = "center"

    ' Ilustración de falta de conexión con el servidor: nube blanca con ojos en X.
    cloudArt = g.CreateChild("Poster")
    cloudArt.uri = "pkg:/images/ui/error_cloud.png"
    cloudArt.translation = [92, 196] : cloudArt.width = 430 : cloudArt.height = 350
    cloudArt.loadDisplayMode = "scaleToFit"

    leftEyebrow = g.CreateChild("Label")
    leftEyebrow.translation = [76, 690] : leftEyebrow.width = 470 : leftEyebrow.height = 42
    leftEyebrow.text = "ESTADO DE REPRODUCCIÓN"
    leftEyebrow.font = ThemeFont(23, true) : leftEyebrow.color = "0x9BB7C1FF"

    leftStatus = g.CreateChild("Label")
    leftStatus.translation = [72, 738] : leftStatus.width = 470 : leftStatus.height = 92
    leftStatus.text = "No disponible"
    leftStatus.font = ThemeFont(54, true) : leftStatus.color = "0xFFFFFFFF"
    leftStatus.vertAlign = "center"

    leftDivider = g.CreateChild("Rectangle")
    leftDivider.translation = [76, 874] : leftDivider.width = 450 : leftDivider.height = 2
    leftDivider.color = "0x45606CFF"

    codeLabel = g.CreateChild("Label")
    codeLabel.translation = [76, 904] : codeLabel.width = 450 : codeLabel.height = 44
    codeLabel.text = "CÓDIGO  " + SafeStr(help.code)
    codeLabel.font = ThemeFont(24, true) : codeLabel.color = "0xB8D0D7FF"
    codeLabel.vertAlign = "center"

    eyebrow = g.CreateChild("Label")
    eyebrow.translation = [700, 122] : eyebrow.width = 1100 : eyebrow.height = 42
    eyebrow.text = "NO SE PUDO COMPLETAR LA REPRODUCCIÓN"
    eyebrow.font = ThemeFont(25, true) : eyebrow.color = THEME_ACCENT()
    eyebrow.vertAlign = "center"

    title = g.CreateChild("Label")
    title.translation = [696, 192] : title.width = 1120 : title.height = 112
    title.text = "No se pudo reproducir"
    title.font = ThemeFont(68, true) : title.color = "0xFFFFFFFF"
    title.vertAlign = "center"

    message = g.CreateChild("Label")
    message.translation = [700, 326] : message.width = 1080 : message.height = 112
    message.text = SafeStr(help.description)
    if message.text = "" then message.text = "Esta película no pudo iniciar."
    message.font = ThemeFont(36, false) : message.color = "0xD5E0E5FF"
    message.wrap = true : message.maxLines = 2

    separator = g.CreateChild("Rectangle")
    separator.translation = [700, 476] : separator.width = 1110 : separator.height = 2
    separator.color = "0x36515EFF"

    causeTitle = g.CreateChild("Label")
    causeTitle.translation = [700, 516] : causeTitle.width = 1060 : causeTitle.height = 40
    causeTitle.text = "QUÉ OCURRIÓ"
    causeTitle.font = ThemeFont(24, true) : causeTitle.color = THEME_ACCENT()
    causeTitle.vertAlign = "center"

    causeText = g.CreateChild("Label")
    causeText.translation = [700, 562] : causeText.width = 1080 : causeText.height = 84
    causeText.text = SafeStr(help.cause)
    causeText.font = ThemeFont(31, false) : causeText.color = "0xF0F4F5FF"
    causeText.wrap = true : causeText.maxLines = 2

    actionTitle = g.CreateChild("Label")
    actionTitle.translation = [700, 666] : actionTitle.width = 1060 : actionTitle.height = 40
    actionTitle.text = "QUÉ PUEDES HACER"
    actionTitle.font = ThemeFont(24, true) : actionTitle.color = THEME_ACCENT()
    actionTitle.vertAlign = "center"

    actionText = g.CreateChild("Label")
    actionText.translation = [700, 712] : actionText.width = 1080 : actionText.height = 90
    actionText.text = SafeStr(help.action)
    actionText.font = ThemeFont(30, false) : actionText.color = "0xD5E0E5FF"
    actionText.wrap = true : actionText.maxLines = 2

    retryBg = g.CreateChild("Rectangle")
    retryBg.translation = [700, 858] : retryBg.width = 510 : retryBg.height = 86
    retryBg.color = Tern(m.vodErrorChoice = 0, THEME_ACCENT(), "0x203946FF")
    retry = g.CreateChild("Label")
    retry.translation = [700, 858] : retry.width = 510 : retry.height = 86
    retry.text = "REINTENTAR"
    retry.font = ThemeFont(30, true) : retry.color = "0xFFFFFFFF"
    retry.horizAlign = "center" : retry.vertAlign = "center"

    backBg = g.CreateChild("Rectangle")
    backBg.translation = [1230, 858] : backBg.width = 510 : backBg.height = 86
    backBg.color = Tern(m.vodErrorChoice = 1, THEME_ACCENT(), "0x203946FF")
    back = g.CreateChild("Label")
    back.translation = [1230, 858] : back.width = 510 : back.height = 86
    back.text = "VOLVER AL CATÁLOGO"
    back.font = ThemeFont(28, true) : back.color = "0xFFFFFFFF"
    back.horizAlign = "center" : back.vertAlign = "center"

    hint = g.CreateChild("Label")
    hint.translation = [700, 974] : hint.width = 1110 : hint.height = 42
    hint.text = "◀ / ▶ Cambiar opción     ·     OK Seleccionar     ·     Atrás Regresar"
    hint.font = ThemeFont(23, false) : hint.color = "0x9BB0B9FF"
    hint.horizAlign = "center" : hint.vertAlign = "center"
end sub
sub RenderVodPlayableDetail(g as Object)
    item = m.vodDetailItem
    data = m.vodDetailData
    poster = g.CreateChild("Poster")
    poster.translation = [100, 112]
    SetRemotePoster(poster, 420, 630, PosterImageUrl(item, 420))
    title = g.CreateChild("Label")
    title.translation = [570, 100] : title.width = 1190 : title.height = 112
    title.text = SafeStr(item.name) : title.font = ThemeFont(60, true) : title.color = THEME_TEXT()
    title.ellipsisText = "..."
    meta = g.CreateChild("Label")
    meta.translation = [570, 220] : meta.width = 1190 : meta.height = 54
    meta.text = VodSecondaryLine(item, data) : meta.font = ThemeFont(32, true) : meta.color = THEME_MUTED()
    synopsis = g.CreateChild("Label")
    synopsis.translation = [570, 296] : synopsis.width = 1190 : synopsis.height = 220
    synopsis.text = VodSynopsis(item, data)
    if synopsis.text = "" then synopsis.text = "Sinopsis no disponible."
    synopsis.font = ThemeFont(33, false) : synopsis.color = "0xF8F5EEFF"
    synopsis.wrap = true : synopsis.maxLines = 5
    AddVodTechnicalTags(g, item, data, 570, 540)
    if m.vodDetailMode = "movie" and m.vodDetailSources.Count() > 0
        sourceTitle = g.CreateChild("Label")
        sourceTitle.translation = [570, 610] : sourceTitle.width = 560 : sourceTitle.height = 48
        sourceTitle.text = "OPCIONES DE REPRODUCCIÓN"
        sourceTitle.font = ThemeFont(29, true) : sourceTitle.color = THEME_TEXT()
        sourceHint = g.CreateChild("Label")
        sourceHint.translation = [1160, 614] : sourceHint.width = 600 : sourceHint.height = 42
        sourceHint.text = Tern(m.vodDetailSources.Count() > 1, "↑ / ↓  ELEGIR  ·  "+m.vodDetailSources.Count().ToStr()+" OPCIONES", "1 FUENTE DISPONIBLE")
        sourceHint.font = ThemeFont(22, true) : sourceHint.color = THEME_MUTED()
        firstSource = 0
        if m.vodDetailSources.Count() > 3
            firstSource = m.vodDetailSourceIdx-1
            if firstSource < 0 then firstSource = 0
            if firstSource > m.vodDetailSources.Count()-3 then firstSource = m.vodDetailSources.Count()-3
        end if
        lastSource = firstSource+2
        if lastSource >= m.vodDetailSources.Count() then lastSource = m.vodDetailSources.Count()-1
        for sourceIndex = firstSource to lastSource
            cardX = 570+(sourceIndex-firstSource)*390
            selectedSource = (sourceIndex = m.vodDetailSourceIdx)
            sourceBg = g.CreateChild("Rectangle")
            sourceBg.translation = [cardX, 666] : sourceBg.width = 370 : sourceBg.height = 112
            badge = PraxiProviderBadge(SafeStr(m.vodDetailSources[sourceIndex].provider))
            sourceBg.color = badge.tint
            sourceAccent = g.CreateChild("Rectangle")
            sourceAccent.translation = [cardX, 666] : sourceAccent.width = 8 : sourceAccent.height = 112
            sourceAccent.color = badge.color
            sourceText = g.CreateChild("Label")
            sourceText.translation = [cardX+18, 672] : sourceText.width = 246 : sourceText.height = 48
            sourceText.text = "Opción "+(sourceIndex+1).ToStr()
            sourceText.font = ThemeFont(31, true) : sourceText.color = "0xFFFFFFFF"
            sourceText.vertAlign = "center"
            sourceCode = g.CreateChild("Label")
            sourceCode.translation = [cardX+270, 678] : sourceCode.width = 82 : sourceCode.height = 36
            sourceCode.text = badge.code : sourceCode.font = ThemeFont(25, true) : sourceCode.color = badge.color
            sourceCode.horizAlign = "center" : sourceCode.vertAlign = "center"
            sourceState = g.CreateChild("Label")
            sourceState.translation = [cardX+18, 724] : sourceState.width = 334 : sourceState.height = 42
            sourceState.text = Tern(selectedSource, "SELECCIONADA", "PULSA ↑ / ↓ PARA ELEGIR")
            sourceState.font = ThemeFont(21, true) : sourceState.color = "0xF8F5EEFF"
            sourceState.vertAlign = "center"
        end for
    end if
    if m.vodDetailMode = "episode"
        ep = EpisodeNumberText(item) : season = EpisodeSeasonKey(item)
        episodeLine = ""
        if season <> "" then episodeLine = "Temporada " + season
        if ep <> ""
            if episodeLine <> "" then episodeLine = episodeLine + "  ·  "
            episodeLine = episodeLine + "Episodio " + ep
        end if
        info = g.CreateChild("Label")
        info.translation = [550, 650] : info.width = 1210 : info.height = 46
        info.text = episodeLine : info.font = ThemeFont(27, true) : info.color = THEME_MUTED()
    end if
    playFocused = (m.vodDetailRegion = "play")
    playGroup = g.CreateChild("Group")
    playGroup.translation = [570, 824]
    playGroup.scaleRotateCenter = [250, 48]
    if playFocused
        playGroup.scale = [FxFocusScale(), FxFocusScale()]
    end if
    playBg = playGroup.CreateChild("Poster")
    playBg.width = 500 : playBg.height = 96
    playBg.loadDisplayMode = "scaleToFill"
    playBg.uri = Tern(playFocused, "pkg:/images/ui/praxi_pill_focus.png", "pkg:/images/ui/praxi_pill_idle.png")
    play = playGroup.CreateChild("Label")
    play.translation = [0, 0] : play.width = 500 : play.height = 96
    play.text = ">  REPRODUCIR" : play.font = ThemeFont(35, true) : play.color = "0xFFFFFFFF"
    play.horizAlign = "center" : play.vertAlign = "center"
    if m.vodDetailMode = "movie"
        audioHint = g.CreateChild("Label")
        audioHint.translation = [570, 782] : audioHint.width = 1190 : audioHint.height = 34
        audioHint.text = "↑ CAMBIAR AUDIO  ·  ↓ CAMBIAR SUBTÍTULOS"
        audioHint.font = ThemeFont(22, true) : audioHint.color = THEME_ACCENT()
    end if
    hint = g.CreateChild("Label")
    hint.translation = [570, 950] : hint.width = 1190 : hint.height = 42
    hint.text = Tern(m.vodDetailMode = "movie" and m.vodDetailSources.Count() > 1, "↑ / ↓  ELEGIR OPCIÓN     ·     OK  REPRODUCIR     ·     ATRÁS  VOLVER", "OK  REPRODUCIR     ·     ATRÁS  VOLVER")
    hint.font = ThemeFont(23, true) : hint.color = THEME_MUTED()
end sub
sub RenderVodSeriesDetail(g as Object)
    item = m.vodDetailSeries
    data = m.vodDetailData
    poster = g.CreateChild("Poster")
    poster.translation = [104, 92]
    SetRemotePoster(poster, 300, 450, PosterImageUrl(item, 300))
    title = g.CreateChild("Label")
    title.translation = [440, 96] : title.width = 1310 : title.height = 78
    title.text = SafeStr(item.name) : title.font = ThemeFont(44, true) : title.color = THEME_TEXT()
    meta = g.CreateChild("Label")
    meta.translation = [440, 176] : meta.width = 1310 : meta.height = 44
    meta.text = VodSecondaryLine(item, data) : meta.font = ThemeFont(24, false) : meta.color = THEME_MUTED()
    synopsis = g.CreateChild("Label")
    synopsis.translation = [440, 228] : synopsis.width = 1310 : synopsis.height = 184
    synopsis.text = VodSynopsis(item, data)
    if synopsis.text = "" then synopsis.text = "Sinopsis no disponible."
    synopsis.font = ThemeFont(24, false) : synopsis.color = "0xF8F5EEFF"
    synopsis.wrap = true : synopsis.maxLines = 6
    AddVodTechnicalTags(g, item, data, 440, 420)
    if m.vodDetailSources.Count() > 1
        sourceLabel = g.CreateChild("Label")
        sourceLabel.translation = [104, 462] : sourceLabel.width = 1580 : sourceLabel.height = 30
        sourceLabel.text = "FUENTE: OPCIÓN "+(m.vodDetailSourceIdx+1).ToStr()+" DE "+m.vodDetailSources.Count().ToStr()+"  ·  ↑/↓ CAMBIAR  ·  OK CONTINUAR"
        sourceLabel.font = ThemeFont(19, true) : sourceLabel.color = Tern(m.vodDetailRegion = "sources", THEME_ACCENT(), THEME_MUTED())
        seriesProviderBadge = g.CreateChild("Label")
        seriesProviderBadge.translation = [1500, 462] : seriesProviderBadge.width = 150 : seriesProviderBadge.height = 30
        seriesProviderBadge.text = PraxiProviderCode(SafeStr(m.vodDetailSeries.provider))
        seriesProviderBadge.font = ThemeFont(22, true) : seriesProviderBadge.color = PraxiProviderColor(SafeStr(m.vodDetailSeries.provider))
    end if
    seasonsTitle = g.CreateChild("Label")
    seasonsTitle.translation = [104, 500] : seasonsTitle.width = 330 : seasonsTitle.height = 46
    seasonsTitle.text = "TEMPORADAS" : seasonsTitle.font = ThemeFont(24, true) : seasonsTitle.color = THEME_TEXT()
    episodesTitle = g.CreateChild("Label")
    episodesTitle.translation = [470, 500] : episodesTitle.width = 1240 : episodesTitle.height = 46
    episodesTitle.text = "EPISODIOS" : episodesTitle.font = ThemeFont(24, true) : episodesTitle.color = THEME_TEXT()
    if m.vodDetailLoading
        loading = g.CreateChild("Label")
        loading.translation = [104, 590] : loading.width = 900 : loading.height = 48
        loading.text = "Cargando detalles…" : loading.font = ThemeFont(24, false) : loading.color = THEME_MUTED()
        return
    end if
    if m.vodDetailSeasons.Count() = 0
        empty = g.CreateChild("Label")
        empty.translation = [104, 590] : empty.width = 1100 : empty.height = 48
        empty.text = "No hay episodios disponibles." : empty.font = ThemeFont(24, false) : empty.color = THEME_MUTED()
        return
    end if
    firstSeason = m.vodDetailSeasonIdx - 3
    if firstSeason < 0 then firstSeason = 0
    lastSeason = firstSeason + 6
    if lastSeason >= m.vodDetailSeasons.Count() then lastSeason = m.vodDetailSeasons.Count() - 1
    for i = firstSeason to lastSeason
        row = g.CreateChild("Rectangle")
        row.translation = [104, 550 + (i - firstSeason) * 60] : row.width = 320 : row.height = 54
        focused = (m.vodDetailRegion = "seasons" and i = m.vodDetailSeasonIdx)
        row.color = Tern(focused, THEME_ACCENT(), Tern(i = m.vodDetailSeasonIdx, "0x3B2A27FF", "0x3B2A27FF"))
        label = g.CreateChild("Label")
        label.translation = [122, 550 + (i - firstSeason) * 60] : label.width = 282 : label.height = 54
        label.text = SafeStr(m.vodDetailSeasons[i].name) : label.font = ThemeFont(23, focused) : label.color = "0xFFFFFFFF"
        label.vertAlign = "center" : label.ellipsisText = "..."
    end for
    eps = m.vodDetailSeasons[m.vodDetailSeasonIdx].episodes
    if m.vodDetailEpisodeIdx >= eps.Count() then m.vodDetailEpisodeIdx = 0
    firstEp = m.vodDetailEpisodeIdx - 3
    if firstEp < 0 then firstEp = 0
    lastEp = firstEp + 5
    if lastEp >= eps.Count() then lastEp = eps.Count() - 1
    for i = firstEp to lastEp
        ep = eps[i]
        y = 550 + (i - firstEp) * 76
        row = g.CreateChild("Rectangle")
        row.translation = [470, y] : row.width = 1240 : row.height = 68
        focused = (m.vodDetailRegion = "episodes" and i = m.vodDetailEpisodeIdx)
        row.color = Tern(focused, THEME_ACCENT(), "0x3B2A27FF")
        thumb = g.CreateChild("Poster")
        thumb.translation = [482, y + 8]
        SetRemotePoster(thumb, 96, 52, PosterImageUrl(ep, 96))
        epNo = EpisodeNumberText(ep)
        epName = SafeStr(ep.name)
        if epNo <> "" then epName = "E" + epNo + "  ·  " + epName
        label = g.CreateChild("Label")
        label.translation = [600, y] : label.width = 810 : label.height = 68
        label.text = epName : label.font = ThemeFont(23, focused) : label.color = "0xFFFFFFFF"
        label.vertAlign = "center" : label.ellipsisText = "..."
        codec = VodCodecForItem(ep)
        if codec <> ""
            tag = g.CreateChild("Label")
            tag.translation = [1430, y] : tag.width = 250 : tag.height = 62
            tag.text = codec : tag.font = ThemeFont(17, true) : tag.color = "0xE9E4D6FF"
            tag.horizAlign = "right" : tag.vertAlign = "center"
        end if
    end for
end sub
sub OpenVodEpisodeDetail(ep as Object)
    m.vodDetailSeriesData = m.vodDetailData
    m.vodDetailItem = ep
    m.vodDetailData = ep
    m.vodDetailMode = "episode"
    m.vodDetailRegion = "play"
    RenderVodDetail()
end sub
sub ReturnToVodSeriesDetail()
    m.vodDetailMode = "series"
    m.vodDetailItem = m.vodDetailSeries
    m.vodDetailData = m.vodDetailSeriesData
    m.vodDetailRegion = "episodes"
    RenderVodDetail()
end sub
sub StartVodDetailPlayback()
    it = m.vodDetailItem
    seriesPlayback = (m.vodDetailMode = "episode")
    seriesId = ""
    if seriesPlayback and m.vodDetailSeries <> invalid then seriesId = SafeStr(m.vodDetailSeries.contentId)
    m.vodDetailOverlay.visible = false
    StartVodPlayback(it, seriesPlayback, seriesId)
end sub
sub PlayVodDetail()
    StartVodDetailPlayback()
end sub
function HandleVodDetailKey(key as String) as Boolean
    if m.vodErrorActive then return HandleVodErrorKey(key)
    if m.vodDetailMode = "movie" or m.vodDetailMode = "episode"
        if m.vodDetailMode = "movie" and m.vodDetailSources.Count() > 1 and key = "up"
            SelectVodDetailSource(m.vodDetailSourceIdx-1)
        else if m.vodDetailMode = "movie" and m.vodDetailSources.Count() > 1 and key = "down"
            SelectVodDetailSource(m.vodDetailSourceIdx+1)
        else if key = "OK" or key = "play"
            PlayVodDetail()
        else if key = "back"
            if m.vodDetailMode = "episode" then ReturnToVodSeriesDetail() else CloseVodDetail()
        end if
        return true
    end if
    if m.vodDetailMode <> "series" then return false
    if m.vodDetailRegion = "sources"
        if key = "back"
            CloseVodDetail()
        else if key = "up"
            SelectVodDetailSource(m.vodDetailSourceIdx-1)
        else if key = "down"
            SelectVodDetailSource(m.vodDetailSourceIdx+1)
        else if key = "right" or key = "OK"
            m.vodDetailRegion = "seasons"
            RenderVodDetail()
        end if
        return true
    end if
    if key = "back"
        CloseVodDetail()
        return true
    end if
    if m.vodDetailSeasons.Count() = 0 then return true
    if key = "left"
        m.vodDetailRegion = "seasons"
    else if key = "right"
        m.vodDetailRegion = "episodes"
    else if key = "up"
        if m.vodDetailRegion = "seasons" and m.vodDetailSeasonIdx > 0
            m.vodDetailSeasonIdx = m.vodDetailSeasonIdx - 1 : m.vodDetailEpisodeIdx = 0
        else if m.vodDetailRegion = "episodes" and m.vodDetailEpisodeIdx > 0
            m.vodDetailEpisodeIdx = m.vodDetailEpisodeIdx - 1
        end if
    else if key = "down"
        if m.vodDetailRegion = "seasons" and m.vodDetailSeasonIdx < m.vodDetailSeasons.Count() - 1
            m.vodDetailSeasonIdx = m.vodDetailSeasonIdx + 1 : m.vodDetailEpisodeIdx = 0
        else if m.vodDetailRegion = "episodes"
            eps = m.vodDetailSeasons[m.vodDetailSeasonIdx].episodes
            if m.vodDetailEpisodeIdx < eps.Count() - 1 then m.vodDetailEpisodeIdx = m.vodDetailEpisodeIdx + 1
        end if
    else if key = "OK"
        if m.vodDetailRegion = "seasons"
            m.vodDetailRegion = "episodes"
            m.vodDetailEpisodeIdx = 0
        else
            eps = m.vodDetailSeasons[m.vodDetailSeasonIdx].episodes
            if m.vodDetailEpisodeIdx >= 0 and m.vodDetailEpisodeIdx < eps.Count()
                OpenVodEpisodeDetail(eps[m.vodDetailEpisodeIdx])
                return true
            end if
        end if
    end if
    RenderVodDetail()
    return true
end function
function HandleVodErrorKey(key as String) as Boolean
    if key = "left" or key = "right" or key = "up" or key = "down"
        m.vodErrorChoice = 1 - m.vodErrorChoice
        RenderVodDetail()
    else if key = "OK" or key = "play"
        if m.vodErrorChoice = 0 and m.lastVodPlaybackItem <> invalid
            m.vodErrorActive = false
            StartVodPlayback(m.lastVodPlaybackItem, m.lastVodPlaybackSeriesMode, m.lastVodPlaybackSeriesId)
        else
            m.vodErrorActive = false
            if m.vodDetailMode <> ""
                CloseVodDetail()
            else
                m.vodDetailOverlay.visible = false
                m.vodDetailOverlay.RemoveChildren(m.vodDetailOverlay.GetChildren(-1, 0))
                m.content.visible = true

                RenderGrid()
            end if
        end if
    else if key = "back"
        m.vodErrorActive = false
        if m.vodDetailMode <> ""
            RenderVodDetail()
        else
            m.vodDetailOverlay.visible = false
            m.vodDetailOverlay.RemoveChildren(m.vodDetailOverlay.GetChildren(-1, 0))
            m.content.visible = true

            RenderGrid()
        end if
        m.top.SetFocus(true)
    end if
    return true
end function
function IsSeries(it as Object) as Boolean
    return LCase(SafeStr(it.programType)) = "teleplay" or LCase(SafeStr(it.kind)) = "series" or it._isLacartoons = true
end function
sub ExitSeries()
    m.seriesMode      = false
    m.seriesContentId = ""
    if m.savedGrid <> invalid
        m.items     = m.savedGrid.items
        m.gridIdx   = m.savedGrid.gridIdx
        m.rowOffset = m.savedGrid.rowOffset
        m.sectionTitle.text = m.savedGrid.title
        m.savedGrid = invalid
    end if
    m.gridState = Tern(m.items.Count() > 0, "ready", "empty")
    RenderHeader() : RenderGrid()
end sub
sub OpenItem(idx as Integer)
    if m.NAV = invalid then return
    if m.navIdx < 0 then return
    if m.navIdx >= m.NAV.Count() then return
    if idx < 0 or idx >= m.items.Count() then return
    it = m.items[idx]
    nav = m.NAV[m.navIdx]
        vodContext = IsVodSection(nav.id) or (nav.id = "search" and it._isLiveHit <> true)
    if nav.id = "history" then vodContext = SafeStr(it._historyKind) = "vod"
    if vodContext and not CanPlayVod()
        m.gridState = "nohevc"
        RenderGrid()
        return
    end if
    if vodContext and not m.seriesMode
        OpenVodDetail(it)
        return
    end if
    if vodContext
        codec = VodCodecForItem(it)
        codecKey = VodCodecKey(it)
        supported = Hardware_CodecSupported(m.top.hardwareInfo, codec)
        if codec <> "" and supported = false and m.codecWarningAcceptedKey <> codecKey
            ShowCodecWarning(idx, codec, codecKey)
            return
        end if
    end if
    if IsLocked(it) and not m.adultUnlocked
        m.adultPendingIdx = idx
        if not v4a10()
            PinShowCreate()   ' primera vez: crear PIN
        else
            PinShowVerify()   ' ya tiene PIN: verificar
        end if
        return
    end if
    DoOpenItem(idx)
end sub
sub DoOpenItem(idx as Integer)
    if m.NAV = invalid then return
    if m.navIdx < 0 then return
    if m.navIdx >= m.NAV.Count() then return
    if idx < 0 or idx >= m.items.Count() then return
    it = m.items[idx]
    nav = m.NAV[m.navIdx]
        vodContext = IsVodSection(nav.id) or (nav.id = "search" and it._isLiveHit <> true)
    if nav.id = "history" then vodContext = SafeStr(it._historyKind) = "vod"
    if not vodContext
        if not IsLiveSection(nav.id)
            PlayLiveItem(idx, true)
            return
        end if
        samePlaying = (m.player.visible and not m.liveFullscreen and SafeStr(m.player.channelCode) <> "" and SafeStr(m.player.channelCode) = SafeStr(it.channelCode))
        if samePlaying
            m.liveFullscreen = true
            m.fullPanelMode = ""
            m.fullPanelWaiting = false
            m.content.visible = false

            m.liveCatOverlay.visible = false
            m.player.displayMode = "fullscreen"

            m.player.poke = true
        else
            m.liveSplitEntry = true
            PlayLiveItem(idx, false)
            RenderGrid()
        end if
        return
    end if
    seriesMode = m.seriesMode
    seriesId = m.seriesContentId
    if nav.id = "history"
        seriesMode = (it._historySeriesMode = true)
        seriesId = SafeStr(it._historySeriesContentId)
    end if
    StartVodPlayback(it, seriesMode, seriesId)
end sub
sub StartVodPlayback(it as Object, seriesMode as Boolean, seriesId as String)
    wasPlayerVisible = (m.player <> invalid and m.player.visible = true)
    if m.hdResolveTask <> invalid then m.hdResolveTask.control = "STOP"
    if m.lacResolveTask <> invalid then m.lacResolveTask.control = "STOP"
    m.player.vodHandoff = true
    m.player.control = "stop"
    m.player.streamFormat = ""
    m.player.statusMessage = "Tú solo disfruta. Nosotros nos encargamos de todo."
    m.lastVodPlaybackItem = it
    m.player.vodProviderId = SafeStr(it.provider)
    m.player.vodSeriesContentId = Tern(seriesMode, seriesId, "")
    m.lastVodPlaybackSeriesMode = seriesMode
    m.lastVodPlaybackSeriesId = seriesId
    m.vodErrorActive = false
    m.seriesMode = seriesMode
    m.seriesContentId = seriesId
    m.activeVodCodecKey = VodCodecKey(it)
    m.player.displayMode = "fullscreen"
    m.liveFullscreen = false
    m.content.visible = false

    m.liveCatOverlay.visible = false
    m.vodDetailOverlay.visible = false
    if m.liveTvScreen <> invalid
        m.liveTvScreen.visible = false
        m.liveTvScreen.isFullscreen = false
    end if
    m.player.visible = true
    m.player.channelName = SafeStr(it.name)
    m.player.channelLogo = FirstImageUrl(it)
    m.player.channelCategory = m.sectionTitle.text
    m.player.channelNumber = ""
    m.vodWaterfallAttempt = 0
    if it._isLiveHit = true or Left(SafeStr(it.channelCode), 7) = "DIRECT:" or Left(SafeStr(it.channelCode), 13) = "DIRECT_MULTI:" or IsValidStr(SafeStr(it.channelCode))
        PlayLiveItem(m.gridIdx, true)
        return
    end if

    if IsValidStr(SafeStr(it.directUrl))
        m.player.vodHeaders = invalid
        m.player.vodTitle = SafeStr(it.name)
        m.player.vodUrl = SafeStr(it.directUrl)
        HistoryAdd(it, "vod")
        return
    end if
    if it._isLacartoonsEp = true
        StartLacartoonsEpPlayback(it)
        HistoryAdd(it, "vod")
        return
    end if
    if it._isHdOnline = true
        StartOnlineHdPlayback(it)
        HistoryAdd(it, "vod")
        return
    end if
    detectedCodec = VodCodecForItem(it)
    if detectedCodec = "" and m.vodDetailData <> invalid
        detectedCodec = Hardware_CodecFromMetadata(m.vodDetailData)
    end if
    tvNoHevc = (m.top.hardwareInfo <> invalid and m.top.hardwareInfo.hevc = false)
    if tvNoHevc and detectedCodec = "H.265/HEVC"
        BridgePortalItemToH264(it, seriesMode)
        HistoryAdd(it, "vod")
        return
    end if
    ' Ningún proveedor local puede reproducir este título: se informa y se vuelve a la sección.
    m.player.control = "stop"
    m.player.visible = false
    m.player.vodHandoff = false
    m.content.visible = true
    m.top.SetFocus(true)
    ShowUiNotice("Este título no está disponible.")
end sub

sub ShowCodecWarning(idx as Integer, codec as String, codecKey as String)
    dlg = CreateObject("roSGNode", "StandardMessageDialog")
    dlg.title = "Formato de video no compatible"
    dlg.message = ["Este Roku no pudo reproducir el formato " + codec + " de este título. Puedes intentar continuar de todos modos."]
    dlg.buttons = ["Probar de todos modos", "Cancelar"]
    m.codecPendingIdx = idx
    m.codecPendingKey = codecKey
    m.codecWarningDlg = dlg
    dlg.ObserveField("buttonSelected", "OnCodecWarningButton")
    dlg.ObserveField("wasClosed", "OnCodecWarningClosed")
    m.top.GetScene().dialog = dlg
end sub
sub OnCodecWarningButton(event as Object)
    dlg = event.GetRoSGNode()
    if dlg = invalid or m.codecWarningDlg = invalid then return
    if not dlg.isSameNode(m.codecWarningDlg) then return
    idx = m.codecPendingIdx
    accepted = (event.GetData() = 0)
    dlg.UnobserveField("buttonSelected")
    dlg.UnobserveField("wasClosed")
    dlg.close = true
    m.codecWarningDlg = invalid
    m.codecPendingIdx = -1
    if accepted
        m.codecWarningAcceptedKey = m.codecPendingKey
        DoOpenItem(idx)
    else
        m.top.SetFocus(true)
    end if
end sub
sub OnCodecWarningClosed(event as Object)
    dlg = event.GetRoSGNode()
    if dlg = invalid or m.codecWarningDlg = invalid then return
    if not dlg.isSameNode(m.codecWarningDlg) then return
    dlg.UnobserveField("buttonSelected")
    dlg.UnobserveField("wasClosed")
    m.codecWarningDlg = invalid
    m.codecPendingIdx = -1
    m.top.SetFocus(true)
end sub
sub OnLiveTvSelectionChanged(event as Object)
    idx = event.GetData()
    if idx = invalid or idx < 0 then return
    if m.liveFavoritesMode = true
        headerIndex = m.liveFavoritesHeaderIndex
        if headerIndex >= 0
            if idx = headerIndex then return
            if idx > headerIndex then idx = idx - 1
        end if
    end if
    if idx < m.items.Count() then m.gridIdx = idx
end sub

sub PlayLiveItem(idx as Integer, fullscreen as Boolean)
    isPreview = (m.livePreviewStartPending = true or (m.livePreviewActive = true and m.region = "guide"))
    m.livePreviewStartPending = false
    wasFullscreen = (m.liveFullscreen = true)
    isSplitEntry = (m.liveSplitEntry = true)
    m.liveSplitEntry = false
    if m.NAV = invalid or m.navIdx < 0 or m.navIdx >= m.NAV.Count() then return
    if idx < 0 or idx >= m.items.Count() then return
    RecoveryCancel()
    if m.liveReconnecting <> true then m.liveReconnectCount = 0
    m.liveReconnectIdx = idx
    m.liveReconnectFullscreen = fullscreen
    it = m.items[idx]
    if m.liveGuideContentNode <> invalid
        guideNodes = m.liveGuideContentNode.GetChildren(-1, 0)
        for each guideNode in guideNodes
            guideNode.shortDescriptionLine2 = ""
        end for
        if idx >= 0 and idx < guideNodes.Count() then guideNodes[idx].shortDescriptionLine2 = "playing"
    end if
    StopLivePreview()
    LiveProbeInterrupt()
    m.tvStatusMessage = ""
    m.gridIdx = idx
    m.player.displayMode = Tern(isPreview, "preview", Tern(fullscreen, "fullscreen", "embedded"))
    m.liveFullscreen = fullscreen

    m.content.visible = false
    if m.liveTvScreen <> invalid
        if isPreview
            m.liveTvScreen.visible = false
        else
            m.liveTvScreen.visible = true
            m.liveTvScreen.isFullscreen = fullscreen
            selectedListIndex = idx
            if m.liveFavoritesMode = true and m.liveFavoritesHeaderIndex >= 0 and idx >= m.liveFavoritesHeaderIndex
                selectedListIndex = idx + 1
            end if
            m.liveTvScreen.selectedIndex = selectedListIndex
            m.liveTvScreen.channelName = SafeStr(it.name)
            UpdateLiveTvEpgForItem(it, fullscreen, isPreview)
            m.liveTvScreen.playerState = "buffering"
            m.liveTvScreen.statusText = "Cargando canal..."
            m.liveTvScreen.loadingTitle = "Cargando " + SafeStr(it.name) + "..."
            m.liveTvScreen.loadingSubtitle = "Preparando la transmisión."
            m.liveTvScreen.loadingVisible = (isSplitEntry and not fullscreen)
        end if
    end if
    m.player.visible = true
    if fullscreen then m.top.SetFocus(true)
    m.player.channelName = SafeStr(it.name)
    m.player.channelLogo = FirstImageUrl(it)
    catName = "TV en vivo"
    columnId = 76182
    if m.catIdx >= 0 and m.catIdx < m.categories.Count()
        catName = SafeStr(m.categories[m.catIdx].name)
        if catName = "" then catName = SafeStr(m.categories[m.catIdx].label)
        columnId = GetCatId(m.categories[m.catIdx])
    end if
    if columnId <= 0 then columnId = 76182
    m.player.channelCategory = catName
    m.player.channelNumber = (idx + 1).ToStr()
    m.player.columnId = columnId
    m.player.localLiveExhausted = false
    m.player.localLiveChannelKey = LiveProbeKeyOf(it)
    m.player.localLivePlaybackMetrics = invalid
    m.player.localLiveUrls = []
    m.player.localLiveHeaders = []
    m.player.localLiveSourceCodes = []
    if it._isLocalLive = true and it.candidateUrls <> invalid and it.candidateUrls.Count() > 0
        LiveApplyPlaybackScoreOrder(it)
        m.player.localLiveChannelKey = LiveProbeKeyOf(it)
        m.player.localLiveUrls = it.candidateUrls
        if it.candidateHeaders <> invalid then m.player.localLiveHeaders = it.candidateHeaders
        if it.candidateSources <> invalid then m.player.localLiveSourceCodes = it.candidateSources
    end if
    m.recoveryGeneration = m.recoveryGeneration + 1
    m.player.requestGeneration = m.recoveryGeneration
    m.recoveryState = "LOADING"
    m.switchingLive = true
    m.player.channelCode = it.channelCode
    m.tvBufferLogged = false
    m.liveLoadClock = CreateObject("roTimespan")
    m.liveLoadClock.Mark()
    PraxiProviderLog("TV", "SELECCIÓN: " + SafeStr(it.name) + " · categoría " + catName)
    PraxiProviderLog("TV", "OPCIONES: orden de fuentes" + LiveSourceCodesText(it.candidateSources))
    PraxiProviderLog("TV", "CARGA: iniciada")
    if fullscreen then m.player.poke = true
    if isPreview
        m.livePreviewActive = true
        m.livePreviewChannelKey = LiveProbeKeyOf(it)
        m.livePreviewItem = it
        UpdateLivePreviewInfo()
    end if
end sub

' Código interno de la fuente de una opción de TV en vivo (S1, S2, S3 o C-XX). Nunca se registran nombres ni URLs.
function LiveSourceCodeAt(codes as Dynamic, index as Integer) as String
    if type(codes) <> "roArray" then return "--"
    if index < 0 or index >= codes.Count() then return "--"
    code = SafeStr(codes[index]).Trim()
    if code = "" then return "--"
    return code
end function

' Orden de fuentes de las opciones de un canal, por ejemplo " 1:S2 2:S1 3:S3".
function LiveSourceCodesText(codes as Dynamic) as String
    if type(codes) <> "roArray" then return " --"
    text = ""
    for i = 0 to codes.Count() - 1
        text = text + " " + (i + 1).ToStr() + ":" + LiveSourceCodeAt(codes, i)
    end for
    if text = "" then return " --"
    return text
end function

sub ChangeLiveAlternative(direction as Integer)
    if m.player = invalid or not m.player.visible then return
    alternativeCount = m.player.localLiveAlternativeCount
    currentIndex = m.player.localLiveAlternativeIndex
    if alternativeCount = invalid or alternativeCount <= 1 then return
    if currentIndex = invalid or currentIndex < 0 then currentIndex = 0
    targetIndex = currentIndex + direction
    if targetIndex < 0 then targetIndex = alternativeCount - 1
    if targetIndex >= alternativeCount then targetIndex = 0
    if targetIndex = currentIndex then return
    optionText = "Cambiando a opción " + (targetIndex + 1).ToStr() + "/" + alternativeCount.ToStr() + "..."
    m.switchingLive = true
    m.recoveryState = "LOADING"
    m.player.statusMessage = optionText
    if m.liveTvScreen <> invalid then m.liveTvScreen.statusText = optionText
    PraxiProviderLog("TV", "CAMBIO MANUAL DE FUENTE: opción " + (targetIndex + 1).ToStr() + "/" + alternativeCount.ToStr() + " · fuente=" + LiveSourceCodeAt(m.player.localLiveSourceCodes, targetIndex) + " · canal=" + SafeStr(m.player.channelName))
    m.player.localLiveSelectAlternative = targetIndex
end sub

sub RecoveryCancel()
    m.recoveryGeneration = m.recoveryGeneration + 1
    CancelLiveLocalRefresh()
    m.recoveryState = "IDLE"
    if m.player <> invalid then m.player.statusMessage = ""
    if m.liveTvScreen <> invalid then m.liveTvScreen.loadingVisible = false
    CancelLiveReconnect()
end sub
sub LogLivePlaybackFailure(reason as String)
    state = SafeStr(m.player.state)
    message = SafeStr(m.player.lastErrorMessage)
    detail = SafeStr(m.player.lastErrorDetail)
    errorCode = m.player.lastErrorCode
    if errorCode = invalid then errorCode = 0
    fase = "no determinada"
    detailLower = LCase(detail)
    if InStr(1, detailLower, "fase=posterior a playing") > 0
        fase = "posterior a playing"
    else if InStr(1, detailLower, "fase=antes de playing") > 0
        fase = "antes de playing"
    end if
    line = "CORTE: " + reason + " · estado=" + state + " · código=" + errorCode.ToStr() + " · fase=" + fase
    alternativeIndex = m.player.localLiveAlternativeIndex
    alternativeCount = m.player.localLiveAlternativeCount
    if alternativeIndex <> invalid and alternativeCount <> invalid and alternativeIndex >= 0 and alternativeIndex < alternativeCount
        line = line + " · alternativa=" + (alternativeIndex + 1).ToStr() + "/" + alternativeCount.ToStr() + " · fuente=" + LiveSourceCodeAt(m.player.localLiveSourceCodes, alternativeIndex)
    end if
    if message <> "" then line = line + " · mensaje=" + message
    if detail <> "" then line = line + " · detalle=" + detail
    PraxiProviderLog("TV", line)
end sub

' Reintento de un canal tras un error definitivo del reproductor: 2 intentos (a los 2 s y a los 5 s).
' Solo se activa desde OnPlayerState; no hay temporizadores en segundo plano.
sub LiveReconnectSchedule(textoEstado as String)
    m.liveReconnectCount = m.liveReconnectCount + 1
    pausa = 2.0
    segundos = "2"
    if m.liveReconnectCount > 1
        pausa = 5.0
        segundos = "5"
    end if
    PraxiProviderLog("TV", "RECONEXIÓN: intento " + m.liveReconnectCount.ToStr() + " de 2 en " + segundos + " s")
    m.liveReconnectPending = true
    m.switchingLive = true
    m.player.statusMessage = textoEstado
    if m.liveTvScreen <> invalid
        m.liveTvScreen.playerState = "buffering"
        m.liveTvScreen.loadingVisible = false
        m.liveTvScreen.statusText = textoEstado
    end if
    if m.liveReconnectTimer = invalid
        m.liveReconnectTimer = CreateObject("roSGNode", "Timer")
        m.liveReconnectTimer.repeat = false
        m.liveReconnectTimer.ObserveField("fire", "OnLiveReconnectTimer")
    end if
    m.liveReconnectTimer.control = "stop"
    m.liveReconnectTimer.duration = pausa
    m.liveReconnectTimer.control = "start"
end sub

sub OnLiveReconnectTimer(event as Object)
    if m.liveReconnectPending <> true then return
    m.liveReconnectPending = false
    idx = m.liveReconnectIdx
    if idx < 0 or idx >= m.items.Count()
        LiveReconnectGiveUp()
        return
    end if
    if idx >= 0 and idx < m.items.Count() and m.items[idx]._isLocalLive = true
        if StartLiveLocalRefresh(idx) then return
    end if
    ExecuteLiveReconnect(idx)
end sub

sub ExecuteLiveReconnect(idx as Integer)
    if idx < 0 or idx >= m.items.Count()
        LiveReconnectGiveUp()
        return
    end if
    m.liveReconnecting = true
    PraxiProviderLog("TV", "RECONEXIÓN: ejecutando intento " + m.liveReconnectCount.ToStr() + " · índice=" + idx.ToStr())
    PlayLiveItem(idx, m.liveReconnectFullscreen)
    m.liveReconnecting = false
end sub

function StartLiveLocalRefresh(idx as Integer) as Boolean
    if idx < 0 or idx >= m.items.Count() then return false
    CancelLiveLocalRefresh()
    task = CreateObject("roSGNode", "LiveLocalTask")
    if task = invalid
        PraxiProviderLog("TV", "RECONEXIÓN: no se pudo crear tarea de actualización de fuentes; se usará la fuente actual")
        return false
    end if
    m.liveLocalRefreshGeneration = m.liveLocalRefreshGeneration + 1
    task.refreshGeneration = m.liveLocalRefreshGeneration
    task.playbackGeneration = m.recoveryGeneration
    ' La lista se vuelve a descargar de la misma fuente del canal (idioma o país).
    refreshSource = SafeStr(m.items[idx].countryCode)
    if refreshSource = "" then refreshSource = "spa"
    task.sourceKey = refreshSource
    task.refreshChannelId = SafeStr(m.items[idx].id)
    if task.refreshChannelId = "" then task.refreshChannelId = SafeStr(m.items[idx].tvgId)
    task.cancelRequested = false
    task.ObserveField("result", "OnLiveLocalRefreshResult")
    m.liveLocalRefreshTask = task
    PraxiProviderLog("TV", "RECONEXIÓN: actualizando fuentes locales desde M3U antes de repetir el canal")
    task.control = "RUN"
    return true
end function

sub CancelLiveLocalRefresh()
    m.liveLocalRefreshGeneration = m.liveLocalRefreshGeneration + 1
    if m.liveLocalRefreshTask <> invalid
        m.liveLocalRefreshTask.cancelRequested = true
        m.liveLocalRefreshTask.control = "STOP"
        m.liveLocalRefreshTask = invalid
    end if
end sub

sub OnLiveLocalRefreshResult(event as Object)
    task = event.GetRoSGNode()
    if task = invalid or m.liveLocalRefreshTask = invalid then return
    if not task.isSameNode(m.liveLocalRefreshTask) then return
    if task.refreshGeneration <> m.liveLocalRefreshGeneration or task.playbackGeneration <> m.recoveryGeneration
        m.liveLocalRefreshTask = invalid
        return
    end if
    m.liveLocalRefreshTask = invalid
    idx = m.liveReconnectIdx
    if idx < 0 or idx >= m.items.Count()
        LiveReconnectGiveUp()
        return
    end if
    result = event.GetData()
    refreshed = invalid
    wantedId = SafeStr(task.refreshChannelId)
    if result <> invalid and result.ok = true and result.channels <> invalid
        for each candidate in result.channels
            candidateId = SafeStr(candidate.id)
            if candidateId = "" then candidateId = SafeStr(candidate.tvgId)
            if wantedId <> "" and LCase(candidateId) = LCase(wantedId)
                refreshed = candidate
                exit for
            end if
        end for
    end if
    if refreshed <> invalid and refreshed.candidateUrls <> invalid and refreshed.candidateUrls.Count() > 0
        previous = m.items[idx]
        urlsChanged = false
        if previous.candidateUrls = invalid or previous.candidateUrls.Count() <> refreshed.candidateUrls.Count()
            urlsChanged = true
        else
            for urlIndex = 0 to refreshed.candidateUrls.Count() - 1
                if SafeStr(previous.candidateUrls[urlIndex]) <> SafeStr(refreshed.candidateUrls[urlIndex])
                    urlsChanged = true
                    exit for
                end if
            end for
        end if
        if FirstImageUrl(refreshed) = "" and FirstImageUrl(previous) <> ""
            refreshed.showIconUrl = FirstImageUrl(previous)
            refreshed.posterUrl = FirstImageUrl(previous)
        end if
        m.items[idx] = refreshed
        if urlsChanged
            PraxiProviderLog("TV", "RECONEXIÓN: M3U renovada; alternativas URL actualizadas=" + refreshed.candidateUrls.Count().ToStr())
        else
            PraxiProviderLog("TV", "RECONEXIÓN: M3U renovada; la URL publicada no cambió")
        end if
    else
        PraxiProviderLog("TV", "RECONEXIÓN: no se encontró una fuente renovada para el canal; se conserva la URL anterior")
    end if
    ExecuteLiveReconnect(idx)
end sub

sub LiveReconnectGiveUp()
    m.liveReconnectPending = false
    guideContext = TvGuideContext()
    msg = "Sin señal en este canal. Elige otro canal."
    if guideContext then m.tvStatusMessage = msg
    if m.liveTvScreen <> invalid then m.liveTvScreen.statusText = msg
    ClosePlayer()
    if not guideContext then ShowUiNotice(msg)
end sub

' Cancela un reintento pendiente. RecoveryCancel y StopLiveChannelProbe lo llaman cuando el usuario
' cambia de canal, cierra el reproductor, abre paneles o sale de TV.
sub CancelLiveReconnect()
    if m.liveReconnectTimer <> invalid then m.liveReconnectTimer.control = "stop"
    if m.liveReconnectPending = true
        m.liveReconnectPending = false
        m.switchingLive = false
        if m.liveTvScreen <> invalid then m.liveTvScreen.statusText = ""
    end if
    m.liveReconnectIdx = -1
end sub

sub OnLocalLiveFailure(event as Object)
    if m.player = invalid or event = invalid then return
    generation = event.GetData()
    if generation = invalid then return
    if generation <> m.recoveryGeneration
        PraxiProviderLog("TV", "RECUPERACIÓN: notificación local obsoleta descartada · generación=" + generation.ToStr() + " · solicitud=" + m.recoveryGeneration.ToStr())
        return
    end if
    if m.livePreviewActive = true and SafeStr(m.player.displayMode) = "preview"
        PraxiProviderLog("TV", "VISTA PREVIA: agotadas las alternativas del canal; se prueba el siguiente candidato")
        LivePreviewPlayNextCandidate()
        return
    end if
    if m.NAV = invalid or m.navIdx < 0 or m.navIdx >= m.NAV.Count() then return
    if not IsLiveSection(m.NAV[m.navIdx].id) or not m.player.visible then return
    if m.player.localLiveExhausted <> true then return
    PraxiProviderLog("TV", "RECUPERACIÓN: notificación independiente de fallo local recibida · generación=" + generation.ToStr())
    HandleLivePlaybackError("fallo local notificado")
end sub

sub HandleLivePlaybackError(reason as String)
    if m.NAV = invalid or m.navIdx < 0 or m.navIdx >= m.NAV.Count() then return
    if not IsLiveSection(m.NAV[m.navIdx].id) then return
    if m.liveReconnectPending = true then return
    m.switchingLive = false
    LogLivePlaybackFailure(reason)
    if m.liveReconnectCount < 2 and m.liveReconnectIdx >= 0 and m.liveReconnectIdx < m.items.Count()
        LiveReconnectSchedule("Reconectando...")
        return
    end if
    if m.liveReconnectCount > 0 then PraxiProviderLog("TV", "RECONEXIÓN: sin éxito tras " + m.liveReconnectCount.ToStr() + " intentos")
    LiveReconnectGiveUp()
end sub

sub OnPlayerState(event as Object)
    state = SafeStr(event.GetData())
    if m.livePreviewActive = true and m.player <> invalid and SafeStr(m.player.displayMode) = "preview"
        if state <> SafeStr(m.player.state) then return
        if state = "error" or state = "finished" or state = "closed" or state = "stalled" or state = "nocodec"
            PraxiProviderLog("TV", "VISTA PREVIA: canal no reproducible; se prueba el siguiente candidato · estado=" + state)
            LivePreviewPlayNextCandidate()
        else if state = "stopped" and m.player.visible <> true
            StopLivePreview()
            RenderLiveGuideCategories()
        end if
        return
    end if
    if m.NAV = invalid or m.navIdx < 0 or m.navIdx >= m.NAV.Count() then return
    liveActive = (IsLiveSection(m.NAV[m.navIdx].id) and m.player.visible)
    localLiveFailure = (state = "error" and m.player.localLiveExhausted = true)
    if liveActive and m.player.stateGeneration <> m.recoveryGeneration
        if localLiveFailure
            PraxiProviderLog("TV", "RECUPERACIÓN: error local aceptado pese a generación desfasada · estadoGen=" + SafeStr(m.player.stateGeneration) + " · solicitudGen=" + m.recoveryGeneration.ToStr())
        else
            PraxiProviderLog("TV", "ESTADO DESCARTADO: generación desfasada · estado=" + state + " · estadoGen=" + SafeStr(m.player.stateGeneration) + " · solicitudGen=" + m.recoveryGeneration.ToStr())
            return
        end if
    end if
    if state = "playing"
        if IsLiveSection(m.NAV[m.navIdx].id)
            if m.liveReconnectCount > 0
                PraxiProviderLog("TV", "RECONEXIÓN: reproducción recuperada; contador reiniciado")
            end if
            m.liveReconnectCount = 0
        end if
        m.recoveryState = "PLAYING"
        if m.liveReconnectPending = true
            m.liveReconnectPending = false
            if m.liveReconnectTimer <> invalid then m.liveReconnectTimer.control = "stop"
        end if
        if m.liveTvScreen <> invalid then m.liveTvScreen.loadingVisible = false
        m.player.statusMessage = ""
        m.switchingLive = false
        if m.liveTvScreen <> invalid
            m.liveTvScreen.playerState = "playing"
            m.liveTvScreen.statusText = ""
        end if
        if IsLiveSection(m.NAV[m.navIdx].id) and m.liveLoadClock <> invalid
            segundos = Int(m.liveLoadClock.TotalMilliseconds() / 1000)
            PraxiProviderLog("TV", "REPRODUCE: " + segundos.ToStr() + " s desde la selección")
            m.liveLoadClock = invalid
        end if
        m.tvBufferLogged = false
    else if state = "buffering" and IsLiveSection(m.NAV[m.navIdx].id) and m.player.visible
        if m.recoveryState = "LOADING"
            m.player.statusMessage = "Sintonizando..."
        else
            m.player.statusMessage = "Señal interrumpida"
            if m.liveTvScreen <> invalid then m.liveTvScreen.statusText = "Señal interrumpida"
            if m.tvBufferLogged <> true
                m.tvBufferLogged = true
                PraxiProviderLog("TV", "SEÑAL DÉBIL: reproducción en buffering")
            end if
        end if
    else if state = "nocodec"
        m.switchingLive = false
        if IsLiveSection(m.NAV[m.navIdx].id)
            if TvGuideContext() then m.tvStatusMessage = "Este canal usa un formato no compatible con este equipo."
            ClosePlayer()
            m.gridState = "nohevc"
            RenderGrid()
            return
        end if
        if TryAutoBridgeVodOnError() then return
        if m.vodErrorActive then return
        ShowVodPlaybackError(true)
    else if state = "error"
        if IsLiveSection(m.NAV[m.navIdx].id)
            HandleLivePlaybackError("error definitivo del reproductor")
            return
        end if
        if TryAutoBridgeVodOnError() then return
        if m.vodErrorActive then return
        ShowVodPlaybackError(false)
    else if state = "stalled"
        if IsLiveSection(m.NAV[m.navIdx].id)
            if m.liveReconnectPending = true then return
            m.switchingLive = false
            if m.liveTvScreen <> invalid then m.liveTvScreen.loadingVisible = false
            LogLivePlaybackFailure("sin progreso durante 10 s después de play")
            if m.liveReconnectCount < 2 and m.liveReconnectIdx >= 0 and m.liveReconnectIdx < m.items.Count()
                LiveReconnectSchedule("Esta transmisión tarda más de lo normal. Reconectando...")
                return
            end if
            if m.liveReconnectCount > 0 then PraxiProviderLog("TV", "RECONEXIÓN: sin éxito tras " + m.liveReconnectCount.ToStr() + " intentos")
            LiveReconnectGiveUp()
        end if
    else if (state = "stopped" or state = "closed" or state = "finished") and m.player.visible
        if IsLiveSection(m.NAV[m.navIdx].id)
            if not m.switchingLive
                PraxiProviderLog("TV", "CORTE: reproducción interrumpida, estado=" + state)
                guideContext = TvGuideContext()
                msg = "La reproducción se interrumpió. Elige otro canal."
                if guideContext then m.tvStatusMessage = msg
                ClosePlayer()
                if not guideContext then ShowUiNotice(msg)
            end if
            return
        end if
        if not m.switchingLive then ClosePlayer()
    end if
end sub
sub ShowVodPlaybackError(formatError as Boolean)
    ' Every definitive VOD failure closes playback and cancels pending resolvers.
    m.vodErrorActive = true
    m.vodErrorFormat = formatError
    m.vodErrorCode = Tern(formatError, "VOD-005", "VOD-002")
    m.vodErrorChoice = 0
    if m.player.visible
        ClosePlayer()
    else
        RecoveryCancel()
        if m.hdResolveTask <> invalid then m.hdResolveTask.control = "STOP" : m.hdResolveTask = invalid
        if m.lacResolveTask <> invalid then m.lacResolveTask.control = "STOP" : m.lacResolveTask = invalid
        if m.liveTvScreen <> invalid
            m.liveTvScreen.visible = false
            m.liveTvScreen.isFullscreen = false
        end if
        m.player.statusMessage = ""
        m.player.control = "stop"
        m.player.visible = false
    end if
    ' Render the error overlay even when playback began outside a detail screen.
    m.vodDetailOverlay.visible = true
    m.content.visible = false

    RenderVodDetail()
    m.top.SetFocus(true)
end sub
sub ClosePlayer()
    if m.player = invalid then return
    if not m.player.visible or m.closingPlayer then return
    tvContext = TvGuideContext()
    ClosePlayerCore()
    if tvContext then TvAfterPlayerClosed()
end sub

sub ClosePlayerCore()
    if m.player = invalid then return
    if not m.player.visible or m.closingPlayer then return
    m.closingPlayer = true
    RecoveryCancel()

    if m.liveTvScreen <> invalid
        m.liveTvScreen.visible = false
        m.liveTvScreen.isFullscreen = false
    end if
    m.player.visible = false
    m.switchingLive = false
    if m.hdResolveTask <> invalid then m.hdResolveTask.control = "STOP" : m.hdResolveTask = invalid
    if m.lacResolveTask <> invalid then m.lacResolveTask.control = "STOP" : m.lacResolveTask = invalid
    m.player.statusMessage = ""
    m.player.control = "stop"
    m.player.detectedVideoFormat = ""
    m.player.detectedVideoCodec = ""
    m.player.detectedAudioFormat = ""
    m.activeVodCodecKey = ""
    m.player.displayMode = "fullscreen"
    m.liveFullscreen = false
    m.fullPanelMode = ""
    m.fullPanelWaiting = false
    m.liveCatOverlay.visible = false
    if m.vodDetailMode <> ""
        m.vodDetailOverlay.visible = true
        m.content.visible = false

    else
        m.content.visible = (m.liveGuideActive <> true)

    end if
    m.adultUnlocked = false
    if HasCurrentCategory()
        if IsCatAdult(m.categories[m.catIdx]) then m.gridState = "locked"
    end if
    if m.vodDetailMode = "" and m.searchReturnToScreen and m.searchScreen <> invalid
        m.searchReturnToScreen = false
        m.content.visible = false
        m.searchScreen.CallFunc("Resume")
        PraxiMemLog("Búsqueda: retorno desde reproductor")
        m.closingPlayer = false
        return
    end if
    m.top.SetFocus(true)
    if m.vodDetailMode <> "" then RenderVodDetail() else RenderGrid()
    m.closingPlayer = false
end sub
function PinLoad() as String
    if v4a10() then return "configured"
    return ""
end function
sub PinShowCreate()
    dlg = CreateObject("roSGNode", "PinDialog")
    dlg.title     = "Crear PIN para contenido +18"
    dlg.message   = "Elige un PIN de 4 dígitos para proteger esta sección."
    dlg.buttons   = ["Aceptar", "Cancelar"]
    m.pinDlg      = dlg
    if m.pinMode <> "create_confirm" then m.pinMode = "create"
    dlg.ObserveField("buttonSelected", "OnPinCreateButton")
    dlg.ObserveField("wasClosed", "OnPinCreateClosed")
    m.top.GetScene().dialog = dlg
end sub
sub OnPinCreateButton(event as Object)
    dlg = event.GetRoSGNode()
    if dlg = invalid then return
    if m.pinDlg = invalid then return
    if not dlg.isSameNode(m.pinDlg) then return
    btn = event.GetData()
    if btn = 0 ' Aceptar
        pin = SafeStr(dlg.pin)
        if Len(pin) = 4
            if m.pinMode = "create"
                dlg.UnobserveField("buttonSelected")
                dlg.UnobserveField("wasClosed")
                dlg.close = true
                m.pinDlg = invalid
                m.pinEntry1 = pin
                m.pinMode = "create_confirm"
                PinShowCreate()
                if m.pinDlg <> invalid
                    m.pinDlg.title = "Confirmar PIN parental"
                    m.pinDlg.message = "Escribe el PIN otra vez."
                end if
            else if pin = m.pinEntry1 and v4a11(pin)
                dlg.UnobserveField("buttonSelected")
                dlg.UnobserveField("wasClosed")
                dlg.close = true
                m.pinDlg = invalid
                m.adultPin = "configured"
                m.pinEntry1 = ""
                v4a15()
                UnlockAndOpenPending()
            else
                PinScheduleReset(dlg, "Los PIN no coinciden. Inténtalo de nuevo.")
            end if
        else
            PinScheduleReset(dlg, "El PIN debe tener 4 dígitos.")
        end if
    else ' Cancelar
        dlg.UnobserveField("pin")
        dlg.UnobserveField("buttonSelected")
        dlg.UnobserveField("wasClosed")
        dlg.close = true
        m.pinDlg = invalid
        PinCancel()
    end if
end sub
sub OnPinCreateClosed(event as Object)
    dlg = event.GetRoSGNode()
    if dlg <> invalid
        if m.pinDlg <> invalid
            if dlg.isSameNode(m.pinDlg)
        dlg.UnobserveField("pin")
        dlg.UnobserveField("buttonSelected")
        dlg.UnobserveField("wasClosed")
            else
                return
            end if
        else
            return
        end if
    else
        return
    end if
    m.pinDlg = invalid
    PinCancel()
end sub
sub PinShowVerify()
    remain = v4a13()
    if remain > 0
        PinShowError("Demasiados intentos. Espera " + remain.ToStr() + " segundos.")
        return
    end if
    dlg = CreateObject("roSGNode", "PinDialog")
    dlg.title     = "Introduce tu PIN parental"
    dlg.message   = "Escribe tu PIN de 4 dígitos para continuar."
    dlg.buttons   = ["Aceptar", "Cancelar"]
    m.pinDlg      = dlg
    m.pinMode     = "verify"
    dlg.ObserveField("buttonSelected", "OnPinVerifyButton")
    dlg.ObserveField("wasClosed", "OnPinVerifyClosed")
    m.top.GetScene().dialog = dlg
end sub
sub OnPinVerifyButton(event as Object)
    dlg = event.GetRoSGNode()
    if dlg = invalid then return
    if m.pinDlg = invalid then return
    if not dlg.isSameNode(m.pinDlg) then return
    btn = event.GetData()
    if btn = 0 ' Aceptar
        pin = SafeStr(dlg.pin)
        if Len(pin) = 4
            remain = v4a13()
            if remain > 0
                PinScheduleReset(dlg, "Demasiados intentos. Espera " + remain.ToStr() + " segundos.")
            else if v4a12(pin)
                dlg.UnobserveField("buttonSelected")
                dlg.UnobserveField("wasClosed")
                dlg.close = true
                m.pinDlg = invalid
                v4a15()
                UnlockAndOpenPending()
            else
                remain = v4a14()
                if remain > 0
                    PinScheduleReset(dlg, "Demasiados intentos. Espera " + remain.ToStr() + " segundos.")
                else
                    PinScheduleReset(dlg, "PIN incorrecto. Inténtalo nuevamente.")
                end if
            end if
        else
            PinScheduleReset(dlg, "El PIN debe tener 4 dígitos.")
        end if
    else ' Cancelar
        dlg.UnobserveField("pin")
        dlg.UnobserveField("buttonSelected")
        dlg.UnobserveField("wasClosed")
        dlg.close = true
        m.pinDlg = invalid
        PinCancel()
    end if
end sub
sub OnPinVerifyClosed(event as Object)
    dlg = event.GetRoSGNode()
    if dlg = invalid then return
    if m.pinDlg = invalid then return
    if dlg.isSameNode(m.pinDlg)
        dlg.UnobserveField("pin")
        dlg.UnobserveField("buttonSelected")
        dlg.UnobserveField("wasClosed")
    else
        return
    end if
    m.pinDlg = invalid
    PinCancel()
end sub
sub PinScheduleReset(dlg as Object, message as String)
    if dlg = invalid then return
    if m.pinDlg = invalid then return
    if not dlg.isSameNode(m.pinDlg) then return
    if m.pinResetTimer <> invalid then m.pinResetTimer.control = "stop"
    m.pinResetDlg = dlg
    m.pinResetMessage = message
    timer = CreateObject("roSGNode", "Timer")
    timer.duration = 0.05
    timer.repeat = false
    timer.ObserveField("fire", "OnPinResetFire")
    m.pinResetTimer = timer
    timer.control = "start"
end sub
sub OnPinResetFire(event as Object)
    timer = event.GetRoSGNode()
    if timer <> invalid then timer.UnobserveField("fire")
    m.pinResetTimer = invalid
    dlg = m.pinResetDlg
    m.pinResetDlg = invalid
    if dlg = invalid then return
    if m.pinDlg = invalid then return
    if not dlg.isSameNode(m.pinDlg) then return
    dlg.message = m.pinResetMessage
    dlg.messageColor = "0xF2A38CFF"
    dlg.pin = ""
    dlg.pinPadFocused = true
    if dlg.pinPad <> invalid then dlg.pinPad.SetFocus(true)
end sub
sub UnlockAndOpenPending()
    m.adultUnlocked = true
    idx = m.adultPendingIdx
    cat = m.adultPendingCat
    context = m.pinContext
    m.pinContext = ""
    m.adultPendingIdx = -1
    m.adultPendingCat = -1
    m.pinMode = ""
    m.top.SetFocus(true)
    if context = "fullchannel"
        PlayLiveItem(idx, true)
        return
    else if context = "fullcategory"
        if cat >= 0 and cat < m.categories.Count()
            m.catIdx = cat
            m.savedLiveCatIdx = cat
            m.fullPanelMode = "loading"
            m.fullPanelWaiting = true
            RenderFullLivePanel()
            LoadItemsForCurrentCategory()
        end if
        return
    end if
    if idx >= 0
        DoOpenItem(idx)
    else
        targetCat = cat
        if targetCat < 0 then targetCat = m.catIdx
        if targetCat >= 0 and targetCat < m.categories.Count()
            m.catIdx = targetCat
            m.savedLiveCatIdx = targetCat
        end if
        m.gridState = "loading"
        m.region    = "grid"
        m.gridIdx   = 0
        m.rowOffset = 0
        SyncMenuVisibility()
        RenderCategories()
        RenderGrid()
        LoadItemsForCurrentCategory()
    end if
end sub
sub PinCancel()
    if m.NAV = invalid then return
    if m.navIdx < 0 then return
    if m.navIdx >= m.NAV.Count() then return
    if m.pinResetTimer <> invalid then m.pinResetTimer.control = "stop"
    m.pinResetTimer = invalid
    m.pinResetDlg = invalid
    m.adultPendingIdx = -1
    m.adultPendingCat = -1
    m.pinMode         = ""
    pinWasFullscreen = (m.pinContext = "fullchannel" or m.pinContext = "fullcategory")
    m.pinContext = ""
    if IsLiveSection(m.NAV[m.navIdx].id) and m.gridState = "locked"
        m.catIdx = m.savedLiveCatIdx
        m.liveCatCursor = m.catIdx
        m.gridState = Tern(m.items.Count() > 0, "ready", "empty")
    end if
    m.top.SetFocus(true)
    if pinWasFullscreen
        RenderFullLivePanel()
    else
        RenderCategories() : RenderGrid()
    end if
end sub
sub PinShowError(msg as String)
    dlg = CreateObject("roSGNode", "StandardMessageDialog")
    dlg.title   = "No se pudo validar el PIN"
    dlg.message = [msg]
    dlg.buttons = ["Aceptar"]
    dlg.ObserveField("wasClosed", "OnErrorDlgClosed")
    dlg.ObserveField("buttonSelected", "OnErrorDlgClosed")
    m.top.GetScene().dialog = dlg
end sub
sub OnErrorDlgClosed(event as Object)
    dlg = event.GetRoSGNode()
    if dlg <> invalid
        dlg.UnobserveField("wasClosed")
        dlg.UnobserveField("buttonSelected")
        dlg.close = true
    end if
    PinCancel()
end sub
sub ClearHistoryMemory()
    if m.NAV = invalid then return
    if m.navIdx < 0 then return
    if m.navIdx >= m.NAV.Count() then return
    if m.NAV[m.navIdx].id = "history"
        m.items = []
        m.gridIdx = 0 : m.rowOffset = 0 : m.gridState = "empty"
        RenderHeader() : RenderGrid()
    end if
end sub
sub ResetLiveScreenForMenu()
    ' Desmontar TV y restaurar la capa de catálogo al volver a navegación.
    StopLiveChannelProbe()
    StopLivePreview()
    CancelLiveGuideLocalTask()
    RecoveryCancel()
    ClearLiveSessionLists()
    if m.player <> invalid
        m.player.control = "stop"
        m.player.visible = false
    end if
    if m.liveTvScreen <> invalid
        m.liveTvScreen.visible = false
        m.liveTvScreen.isFullscreen = false
        m.liveTvScreen.statusText = ""
        m.liveTvScreen.playerState = "stopped"
        m.liveTvScreen.focusTarget = "list"
        m.liveTvScreen.selectedIndex = 0
    end if
    if m.content <> invalid then m.content.visible = true
    if m.gridArea <> invalid then m.gridArea.visible = true
    if m.catRow <> invalid then m.catRow.visible = true
    if m.liveGuideRoot <> invalid then m.liveGuideRoot.visible = false
    if m.liveTuneOverlay <> invalid then m.liveTuneOverlay.visible = false
    if m.liveLoadingCard <> invalid then m.liveLoadingCard.visible = false
    m.top.SetFocus(true)
end sub

sub SetSection(i as Integer)
    if m.NAV = invalid then return
    if m.navIdx < 0 then return
    if m.navIdx >= m.NAV.Count() then return
    if i < 0 or i >= m.NAV.Count() then return
    targetId = m.NAV[i].id
    if targetId = "vivo"
        PraxiMemLog("entrada a TV en vivo")
        if not EnsureLiveTvScreen() then return
    else if IsVodSection(targetId) or targetId = "history"
        if not EnsurePlayer() then return
    end if
    if m.NAV[m.navIdx].id <> targetId
        StopSectionTasks()
        if m.NAV[m.navIdx].id = "search" then DestroySearchScreen()
    end if
    leavingLive = (m.section <> "" and IsLiveSection(m.NAV[m.navIdx].id) and not IsLiveSection(targetId))
    if m.NAV[m.navIdx].id = "vivo" and m.catIdx >= 0 and m.catIdx < m.categories.Count()
        if not IsCatAdult(m.categories[m.catIdx]) then m.savedLiveCatIdx = m.catIdx
    end if
    if leavingLive
        StopLivePreview()
        if m.player <> invalid and m.player.visible then ClosePlayer()
        ' Cerrar primero el reproductor: TvAfterPlayerClosed puede reactivar la capa TV.
        ' El reinicio posterior prevalece y restaura el contenedor VOD.
        ResetLiveScreenForMenu()
        if m.liveGuideActive = true
            HideLiveEntryOverlay("back")
            CancelLiveGuideLocalTask()
            if m.liveGuideRoot <> invalid then m.liveGuideRoot.visible = false
            if m.liveTuneOverlay <> invalid then m.liveTuneOverlay.visible = false
            if m.liveLoadingCard <> invalid then m.liveLoadingCard.visible = false
            m.liveGuideActive = false
            m.liveGuideGenreSelected = false
        end if
        DestroyLiveTvScreen()
    else if m.player <> invalid and m.player.visible
        ClosePlayer()
    end if
    m.fxSnap = invalid
    m.navIdx     = i
    m.navCursor  = i
    m.section    = m.NAV[i].id
    m.catIdx     = Tern(m.NAV[i].id = "vivo", m.savedLiveCatIdx, 0)
    m.liveCatCursor = m.catIdx
    m.gridIdx    = 0
    m.region     = "nav"
    m.adultUnlocked   = false   ' al cambiar de sección se resetea el desbloqueo
    m.adultPendingCat = -1
    SyncMenuVisibility()
    LoadCategoriesForSection()
end sub
sub EnterContent()
    if m.NAV = invalid then return
    if m.navIdx < 0 then return
    if m.navIdx >= m.NAV.Count() then return
    if m.region = "nav" and m.navCursor <> m.navIdx
        if m.navCursor < 0 or m.navCursor >= m.NAV.Count() then return
        target = m.NAV[m.navCursor]
        if target.id = "youtube"
            OpenYouTubeModule()
            return
        else if target.id = "search"
            LeaveCurrentModuleForOverlay()
            StopLivePreview()
            m.navIdx = m.navCursor
            m.section = target.id
            m.region = "grid"
            m.menuVisible = false
            if m.menu <> invalid then m.menu.visible = false
            SyncMenuVisibility() : RenderHeader()
            OpenSearchScreen()
            return
        else if target.id = "settings"
            LeaveCurrentModuleForOverlay()
            StopLivePreview()
            m.navIdx = m.navCursor
            m.section = target.id
            SyncMenuVisibility() : RenderHeader()
            scene = m.top.GetScene()
            if scene <> invalid then scene.showSettings = true
            return
        end if
        m.pendingEnter = true
        SetSection(m.navCursor)
        return
    end if
    id = m.NAV[m.navIdx].id
    if id = "youtube"
        OpenYouTubeModule()
        return
    else if id = "search"
        OpenSearchScreen()
        return
    else if id = "settings"
        scene = m.top.GetScene()
        if scene <> invalid then scene.showSettings = true
        return
    else if id = "home" or id = "history" or id = "framextv" or id = "fxseries" or id = "anime"
        if m.gridState <> "ready" then return
    if m.items = invalid then return
    if m.items.Count() = 0 then return
        ' La selección ya terminó de cargar: retirar primero el menú y su foco.
        if m.menu <> invalid then m.menu.visible = false
        m.menuVisible = false
        m.section = id
        m.region = "grid"
        m.gridIdx = 0
        m.rowOffset = 0
    else if IsLiveSection(id)
        if m.gridState <> "ready" then return
    if m.items = invalid then return
    if m.items.Count() = 0 then return
        if m.menu <> invalid then m.menu.visible = false
        m.menuVisible = false
        m.section = id
        m.region = "grid"
        if m.gridIdx < 0 or m.gridIdx >= m.items.Count() then m.gridIdx = 0
        EnsureLiveChannelVisible()
    else
        if m.categories = invalid then return
    if m.categories.Count() = 0 then return
        if m.menu <> invalid then m.menu.visible = false
        m.menuVisible = false
        m.section = id
        m.region = "cats"
    end if
    SyncMenuVisibility()
    RenderCategories()
    RenderGrid()
    if m.region = "grid"
        FocusContentGrid()
    else if m.region = "cats"
        ' La navegación de categorías se procesa en HomeScreen; recuperar el foco al terminar la carga asíncrona.
        m.top.SetFocus(true)
    end if
end sub

sub FocusContentGrid()
    if m.menu <> invalid then m.menu.visible = false
    m.menuVisible = false
    if m.gridArea = invalid
        PraxiProviderLog("UI", "FOCO: gridArea no existe; se cancela el cambio de foco")
        return
    end if
    m.gridArea.SetFocus(true)
end sub
sub MaybeEnterPending()
    if not m.pendingEnter then return
    if m.gridState = "loading" then return
    m.pendingEnter = false
    if m.gridState = "ready" or m.gridState = "locked" then EnterContent()
    ' si la sección no pudo entrar (vacía, error o sin desbloquear), se devuelve el menú para no dejar la pantalla sin foco
    if m.region = "nav" then SyncMenuVisibility()
end sub
function IsCatAdult(cat as Object) as Boolean
    name = LCase(SafeStr(cat.name))
    if InStr(name, "18") > 0 then return true
    if InStr(name, "adult") > 0 then return true
    if InStr(name, "xxx") > 0 then return true
    return false
end function
sub ChooseCat(i as Integer)
    if m.NAV = invalid then return
    if m.categories = invalid then return
    if m.navIdx < 0 then return
    if m.navIdx >= m.NAV.Count() then return
    if i < 0 or i >= m.categories.Count() then return
    cat = m.categories[i]
    if m.catIdx >= 0 and m.catIdx < m.categories.Count()
        if IsCatAdult(m.categories[m.catIdx]) and i <> m.catIdx then m.adultUnlocked = false
    end if
    if IsCatAdult(cat) and not m.adultUnlocked
        if m.player.visible and not m.liveFullscreen then ClosePlayer()
        m.catIdx = i
        m.adultPendingCat = i
        m.adultPendingIdx = -1
        m.gridState = "locked"
        RenderCategories()
        RenderGrid()
        return
    end if
    m.catIdx = i
    m.liveSearchProbeMode = false
    RenderCategories()
    LoadItemsForCurrentCategory()
end sub
function onKeyEvent(key as String, press as Boolean) as Boolean
    if not press
        if m.player <> invalid and m.player.visible and (key = "left" or key = "right")
            if m.seekHoldKey = key then StopVodSeekHold()
            return true
        end if
        return false
    end if
    scene = m.top.GetScene()
    if scene <> invalid and scene.dialog <> invalid
        if scene.dialog.visible = true then return false
    end if
    return HandleRemoteKey(key)
end function

sub ApplyVodSeekBurst(key as String)
    if key <> m.seekBurstKey
        m.seekBurstKey = key
        m.seekBurstCount = 0
    end if
    m.seekBurstCount = m.seekBurstCount + 1
    if m.seekBurstCount > 5 then m.seekBurstCount = 5
    if m.seekBurstTimer <> invalid
        m.seekBurstTimer.control = "stop"
        m.seekBurstTimer.UnobserveField("fire")
    end if
    m.seekBurstTimer = CreateObject("roSGNode", "Timer")
    if m.seekBurstTimer <> invalid
        m.seekBurstTimer.duration = 1.4
        m.seekBurstTimer.repeat = false
        m.seekBurstTimer.ObserveField("fire", "OnVodSeekBurstTimeout")
        m.seekBurstTimer.control = "start"
    end if
    steps = [120, 120, 240, 240, 480]
    seconds = steps[m.seekBurstCount - 1]
    m.player.seekBurstSeconds = seconds
    if key = "right"
        m.player.transport = "seekfwd"
    else
        m.player.transport = "seekback"
    end if
end sub
sub OnVodSeekBurstTimeout(event as Object)
    timer = event.GetRoSGNode()
    if timer <> invalid and m.seekBurstTimer <> invalid and timer.isSameNode(m.seekBurstTimer)
        timer.UnobserveField("fire")
        m.seekBurstTimer = invalid
    end if
    m.seekBurstKey = ""
    m.seekBurstCount = 0
end sub

sub StopVodSeekHold()
    if m.seekHoldTimer5 <> invalid
        m.seekHoldTimer5.control = "stop"
        m.seekHoldTimer5.UnobserveField("fire")
    end if
    if m.seekHoldTimer10 <> invalid
        m.seekHoldTimer10.control = "stop"
        m.seekHoldTimer10.UnobserveField("fire")
    end if
    m.seekHoldTimer5 = invalid
    m.seekHoldTimer10 = invalid
    m.seekHoldKey = ""
    m.seekHoldTier = 0
end sub

sub RequestFullLiveChannel(idx as Integer)
    RecoveryCancel()
    if m.items.Count() = 0 then return
    if idx < 0 then idx = m.items.Count() - 1
    if idx >= m.items.Count() then idx = 0
    protected = false
    if m.catIdx >= 0 and m.catIdx < m.categories.Count()
        protected = IsCatAdult(m.categories[m.catIdx])
    end if
    if IsLocked(m.items[idx]) then protected = true
    if protected and not m.adultUnlocked
        m.pinContext = "fullchannel"
        m.adultPendingIdx = idx
        PinDispatch()
        return
    end if
    PlayLiveItem(idx, true)
end sub
sub SelectFullLiveCategory()
    RecoveryCancel()
    if m.categories = invalid then return
    idx = m.fullPanelCursor
    if idx < 0 or idx >= m.categories.Count() then return
    if m.catIdx >= 0 and m.catIdx < m.categories.Count()
        if IsCatAdult(m.categories[m.catIdx]) and idx <> m.catIdx then m.adultUnlocked = false
    end if
    if IsCatAdult(m.categories[idx]) and not m.adultUnlocked
        m.pinContext = "fullcategory"
        m.adultPendingCat = idx
        m.adultPendingIdx = -1
        PinDispatch()
        return
    end if
    if idx = m.catIdx and m.items.Count() > 0
        m.fullPanelMode = "channels"
        CalculateFullPanelWidth("channels")
        m.fullPanelWaiting = false
        m.fullPanelCursor = m.gridIdx
        key = GetCatId(m.categories[idx]).ToStr()
        if m.fullPanelPositions[key] <> invalid then m.fullPanelCursor = m.fullPanelPositions[key]
        if m.fullPanelCursor < 0 or m.fullPanelCursor >= m.items.Count() then m.fullPanelCursor = 0
        RenderFullLivePanel()
        return
    end if
    m.catIdx = idx
    m.savedLiveCatIdx = idx
    m.fullPanelMode = "loading"
    m.fullPanelWaiting = true
    RenderFullLivePanel()
    LoadItemsForCurrentCategory()
end sub
sub ExitLiveFullscreen()
    RecoveryCancel()
    CloseFullLivePanel()
    m.liveFullscreen = false
    LiveProbeInterrupt()
    m.player.displayMode = "embedded"
    m.content.visible = false

    if m.liveTvScreen <> invalid
        m.liveTvScreen.visible = true
        m.liveTvScreen.isFullscreen = false
        m.liveTvScreen.channelName = SafeStr(m.player.channelName)
        videoNode = m.player.FindNode("video")
        bgNode = m.player.FindNode("playerBg")
        if videoNode <> invalid
            videoNode.translation = [0, 216]
            videoNode.width = 1152
            videoNode.height = 480
        end if
        if bgNode <> invalid
            bgNode.translation = [0, 216]
            bgNode.width = 1152
            bgNode.height = 480
        end if
        if m.liveReconnectIdx >= 0 and m.liveReconnectIdx < m.items.Count()
            UpdateLiveTvEpgForItem(m.items[m.liveReconnectIdx], false, false)
        end if
        TvFocusList()
    end if
end sub
function HandleFullLiveKey(key as String) as Boolean
    if m.NAV = invalid then return false
    if m.navIdx < 0 then return false
    if m.navIdx >= m.NAV.Count() then return false
    if m.fullPanelMode = ""
        if key = "up"
            RequestFullLiveChannel(m.gridIdx - 1)
        else if key = "down"
            RequestFullLiveChannel(m.gridIdx + 1)
        else if key = "OK" or key = "left" or key = "right"
            OpenFullLivePanel()
        else if key = "back"
            ExitLiveFullscreen()
            SyncMenuVisibility() : RenderHeader() : RenderGrid()
        else
            m.player.poke = true
        end if
        return true
    end if
    if key = "back"
        if m.fullPanelMode = "channels" or m.fullPanelMode = "loading"
            if m.fullPanelMode = "channels" and m.catIdx >= 0 and m.catIdx < m.categories.Count()
                m.fullPanelPositions[GetCatId(m.categories[m.catIdx]).ToStr()] = m.fullPanelCursor
            end if
            m.fullPanelMode = "categories"
            CalculateFullPanelWidth("categories")
            m.fullPanelWaiting = false
            m.fullPanelCursor = m.catIdx
            RenderFullLivePanel()
        else
            CloseFullLivePanel()
        end if
        return true
    end if
    if m.fullPanelMode = "loading" then return true
    count = m.categories.Count()
    if m.fullPanelMode = "channels" then count = m.items.Count()
    if key = "up" and m.fullPanelCursor > 0
        m.fullPanelCursor = m.fullPanelCursor - 1
        RenderFullLivePanel()
    else if key = "down" and m.fullPanelCursor < count - 1
        m.fullPanelCursor = m.fullPanelCursor + 1
        RenderFullLivePanel()
    else if key = "left" and m.fullPanelMode = "channels"
        if m.NAV[m.navIdx].id = "vivo" and HasCurrentCategory()
            m.fullPanelPositions[GetCatId(m.categories[m.catIdx]).ToStr()] = m.fullPanelCursor
            m.fullPanelMode = "categories"
            CalculateFullPanelWidth("categories")
            m.fullPanelWaiting = false
            m.fullPanelCursor = m.catIdx
            RenderFullLivePanel()
        end if
    else if key = "right" and m.fullPanelMode = "categories"
        SelectFullLiveCategory()
    else if key = "OK"
        if m.fullPanelMode = "categories"
            SelectFullLiveCategory()
        else if m.fullPanelMode = "channels" and m.items.Count() > 0
            idx = m.fullPanelCursor
            if m.catIdx >= 0 and m.catIdx < m.categories.Count()
                m.fullPanelPositions[GetCatId(m.categories[m.catIdx]).ToStr()] = idx
            end if
            CloseFullLivePanel()
            RequestFullLiveChannel(idx)
        end if
    end if
    return true
end function
function HandleRemoteKey(key as String) as Boolean
    if m.NAV = invalid then return false
    if m.navIdx < 0 then return false
    if m.navIdx >= m.NAV.Count() then return false
    if m.liveGuideActive = true and m.region = "guide"
        if key = "back"
            if m.liveGuideMode = "allCountries"
                ShowLiveAllCategoryTiles()
            else if m.liveGuideMode = "allCategories"
                ShowLivePopularTiles()
            else
                ExitLiveGuideToMenu()
            end if
        else if m.liveGuideLoadFailed = true and key = "OK"
            RetryLiveGuideLoad()
        else if m.liveEntryOverlay <> invalid and m.liveEntryOverlay.visible
            return true
        else if key = "OK"
            SelectLiveGuideGenre(m.liveGuideSelectedIndex)
        else if key = "left" or key = "right" or key = "up" or key = "down"
            MoveLiveGuide(key)
        end if
        return true
    end if
    if m.liveGuideActive = true and m.region = "grid" and key = "back" and not m.liveFullscreen
        ReturnToLiveGuide()
        return true
    end if
    if m.liveTvScreen <> invalid and m.liveTvScreen.visible and m.liveGuideGenreSelected = true
        if m.liveFullscreen
            if key = "back" or key = "OK"
                ExitLiveFullscreen()
            else if key = "up"
                RequestFullLiveChannel(m.gridIdx - 1)
            else if key = "down"
                RequestFullLiveChannel(m.gridIdx + 1)
            end if
            return true
        end if
        if m.liveFavoritesEditorOverlay <> invalid and m.liveFavoritesEditorOverlay.visible = true
            if key = "back"
                CloseLiveFavoritesEditor()
            else if key = "up" or key = "down"
                if m.liveFavoritesEditorList <> invalid
                    count = 0
                    if m.liveFavoritesEditorList.content <> invalid then count = m.liveFavoritesEditorList.content.GetChildCount()
                    idx = m.liveFavoritesEditorList.itemFocused
                    if idx = invalid or idx < 0 then idx = 0
                    if key = "up" then idx = idx - 1 else idx = idx + 1
                    if idx < 0 then idx = 0
                    if count > 0 and idx >= count then idx = count - 1
                    if count > 0 then m.liveFavoritesEditorList.jumpToItem = idx
                end if
            else if key = "OK"
                if m.liveFavoritesEditorList <> invalid
                    idx = m.liveFavoritesEditorList.itemFocused
                    if idx = invalid then idx = 0
                    LiveFavoritesEditorSelectIndex(idx)
                end if
            end if
            return true
        end if
        if key = "options"
            if m.liveFavoritesMode = true
                ShowLiveFavoritesEditor()
            else
                ToggleLiveFavoriteForCurrentChannel()
            end if
            return true
        end if
        if key = "back"
            ReturnToLiveGuide()
            return true
        end if
        if m.region = "liveVideo"
            if key = "right"
                TvFocusList()
                return true
            else if key = "up" or key = "down"
                direction = -1
                if key = "down" then direction = 1
                ChangeLiveAlternative(direction)
                return true
            else if key = "OK"
                if not m.player.visible
                    m.liveTvScreen.statusText = "Elige un canal de la lista"
                    TvFocusList()
                    return true
                end if
                m.liveFullscreen = true
                LiveProbeInterrupt()
                m.liveTvScreen.isFullscreen = true
                m.player.displayMode = "fullscreen"

                m.top.SetFocus(true)
                return true
            end if
        else if m.region = "liveList"
            if key = "left"
                TvFocusVideo()
                return true
            else if key = "OK"
                idx = m.liveTvScreen.selectedIndex
                m.liveUserMoved = true
                if m.liveFavoritesMode = true
                    headerIndex = m.liveFavoritesHeaderIndex
                    tailIndex = m.items.Count()
                    if headerIndex >= 0 then tailIndex = tailIndex + 1
                    if LiveGuideTailActive() and idx = tailIndex
                        LoadMoreLiveChannels()
                    else if headerIndex >= 0 and idx = headerIndex
                        if idx + 1 < tailIndex then m.liveTvScreen.selectedIndex = idx + 1
                    else
                        itemIndex = idx
                        if headerIndex >= 0 and idx > headerIndex then itemIndex = idx - 1
                        if itemIndex >= 0 and itemIndex < m.items.Count()
                            if m.items[itemIndex]._favoriteInactive <> true then PlayLiveItem(itemIndex, false)
                        end if
                    end if
                else
                    if idx = m.items.Count() and LiveProbeHasLoadMore()
                        LoadMoreLiveChannels()
                    else if idx >= 0 and idx < m.items.Count()
                        PlayLiveItem(idx, false)
                    end if
                end if
                return true
            else if key = "up" or key = "down"
                idx = m.liveTvScreen.selectedIndex
                m.liveUserMoved = true
                direction = -1
                if key = "down" then direction = 1
                idx = idx + direction
                if idx < 0 then idx = 0
                listCount = m.items.Count()
                if m.liveFavoritesMode = true and m.liveFavoritesHeaderIndex >= 0
                    listCount = listCount + 1
                    if idx = m.liveFavoritesHeaderIndex
                        idx = idx + direction
                        if idx < 0 then idx = m.liveFavoritesHeaderIndex + 1
                    end if
                end if
                if LiveGuideTailActive() then listCount = listCount + 1
                if listCount > 0 and idx >= listCount then idx = listCount - 1
                m.liveTvScreen.selectedIndex = idx
                return true
            end if
        end if
        return true
    end if
    if m.menuVisible = true and not m.menu.hasFocus()
        m.menu.SetFocus(true)
        return true
    end if
    if m.region = "nav" and m.menuVisible <> true
        if key = "back" then m.pendingEnter = false
        return true
    end if
    if m.vodErrorActive then return HandleVodErrorKey(key)
    if m.player <> invalid and m.player.visible
        navId = m.NAV[m.navIdx].id
        isVod = IsVodSection(navId) or navId = "search"
        if navId = "history" and m.gridIdx >= 0 and m.gridIdx < m.items.Count()
            isVod = SafeStr(m.items[m.gridIdx]._historyKind) = "vod"
        end if
        if IsLiveSection(navId) and m.liveFullscreen
            return HandleFullLiveKey(key)
        end if
        embeddedLive = (IsLiveSection(navId) and not m.liveFullscreen)
        if embeddedLive
            keepNavigating = true
        else if key = "back"
            StopVodSeekHold()
            ClosePlayer()
        else if isVod and (key = "OK" or key = "play")
            if SafeStr(m.player.statusMessage) <> ""
                if TryAutoBridgeVodOnError() then return true
            else
                m.player.transport = "playpause"
            end if
        else if isVod and key = "right"
            ApplyVodSeekBurst("right")
        else if isVod and key = "left"
            ApplyVodSeekBurst("left")
        else if isVod and key = "up"
            m.player.transport = "cycleaudio"
        else if isVod and key = "down"
            m.player.transport = "cyclesub"
        else if isVod and key = "rewind"
            m.player.transport = "subearlier"
        else if isVod and key = "fastforward"
            m.player.transport = "sublater"
        else if key = "OK" or key = "play"
            m.player.poke = true
        end if
        if not embeddedLive then return true
    end if
    if m.vodDetailMode <> "" then return HandleVodDetailKey(key)
    if key = "options"
        if m.region = "nav" then CountStarPress()
        return true
    else if key = "back"
        return MoveBack()
    else if key = "OK"
        Select_()
        return true
    else if key = "up"
        Move("up")
        return true
    else if key = "down"
        Move("down")
        return true
    else if key = "left"
        Move("left")
        return true
    else if key = "right"
        Move("right")
        return true
    end if
    return false
end function
sub Select_()
    if m.NAV = invalid then return
    if m.navIdx < 0 then return
    if m.navIdx >= m.NAV.Count() then return
    if m.liveGuideActive = true and m.region = "guide"
        SelectLiveGuideGenre(m.liveGuideSelectedIndex)
        return
    end if
    if m.region = "fxsearch"
        OpenFxSearchFromMovies()
        return
    end if
    if m.region = "nav"
        if m.NAV[m.navIdx].id = "vivo" and m.navCursor = m.navIdx and m.categories.Count() > 0
            m.liveCatCursor = m.catIdx
            m.region = "cats"
            SyncMenuVisibility() : RenderCategories() : RenderGrid()
        else
            EnterContent()
        end if
    else if m.region = "cats"
        if m.NAV[m.navIdx].id = "vivo"
            target = m.liveCatCursor
            ChooseCat(target)
            if m.gridState = "locked"
                m.adultPendingCat = target
                PinDispatch()
            else
                m.savedLiveCatIdx = target
                m.region = "grid"
                m.gridIdx = 0
                m.rowOffset = 0
                SyncMenuVisibility() : RenderCategories() : RenderGrid()
            end if
            return
        end if
        if m.gridState = "locked"
            if m.adultUnlocked
                m.region    = "grid"
                m.gridState = "loading"
                RenderGrid()
                LoadItemsForCurrentCategory()
            else
                m.adultPendingCat = m.catIdx
                PinDispatch()
            end if
        else if m.gridState = "ready" and m.items.Count() > 0
            m.region  = "grid"
            m.gridIdx = 0
            m.rowOffset = 0
            SyncMenuVisibility()
            RenderCategories()
            RenderGrid()
        end if
        if m.region = "grid" then FocusContentGrid()
    else if m.region = "preview"
        if IsLiveSection(m.NAV[m.navIdx].id)
            if m.previewBtnIdx = 1 and m.NAV[m.navIdx].id = "vivo" and m.categories.Count() > 0
                m.liveCatCursor = m.catIdx
                m.region = "cats"
                SyncMenuVisibility() : RenderCategories() : RenderGrid()
            else if m.previewBtnIdx = 2 and m.NAV[m.navIdx].id = "vivo"
                ShowLiveChannelSearchDialog()
            else if m.player.visible and SafeStr(m.player.channelCode) <> ""
                if m.gridIdx >= 0 and m.gridIdx < m.items.Count()
                    if SafeStr(m.player.channelCode) = SafeStr(m.items[m.gridIdx].channelCode)
                        m.liveFullscreen = true
                        LiveProbeInterrupt()
                        m.fullPanelMode = ""
                        m.fullPanelWaiting = false
                        m.content.visible = false

                        m.liveCatOverlay.visible = false
                        m.player.displayMode = "fullscreen"

                        m.player.poke = true
                    else if m.gridState = "ready"
                        OpenItem(m.gridIdx)
                    end if
                else if m.gridState = "ready"
                    OpenItem(m.gridIdx)
                end if
            else if m.gridState = "ready"
                OpenItem(m.gridIdx)
            end if
        end if
    else if m.region = "grid"
        if IsLiveSection(m.NAV[m.navIdx].id) and m.gridIdx = m.items.Count() and LiveProbeHasLoadMore()
            LoadMoreLiveChannels()
            return
        end if
        if m.gridState = "locked"
            if m.adultUnlocked
                m.gridState = "loading"
                RenderGrid()
                LoadItemsForCurrentCategory()
            else
                m.adultPendingCat = m.catIdx
                PinDispatch()
            end if
        else if m.gridState = "error"
            LoadItemsForCurrentCategory()
        else if m.gridState = "ready"
            if FxIsMovies()
                FxOpenRowItem()
            else
                OpenItem(m.gridIdx)
            end if
        end if
    end if
end sub
sub PinDispatch()
    if m.adultPendingCat < 0
        m.adultPendingCat = m.catIdx
    end if
    if not v4a10()
        PinShowCreate()
    else
        PinShowVerify()
    end if
end sub
function MoveBack() as Boolean
    if m.NAV = invalid then return false
    if m.navIdx < 0 then return false
    if m.navIdx >= m.NAV.Count() then return false
    if m.liveGuideActive = true and m.region = "grid" and not m.liveFullscreen
        ReturnToLiveGuide()
        return true
    else if m.liveGuideActive = true and m.region = "guide"
        if m.liveGuideMode = "allCountries"
            ShowLiveAllCategoryTiles()
        else if m.liveGuideMode = "allCategories"
            ShowLivePopularTiles()
        else
            ExitLiveGuideToMenu()
        end if
        return true
    end if
    if m.region = "grid"
        if m.seriesMode
            ExitSeries()
            return true
        end if
        if IsLiveSection(m.NAV[m.navIdx].id)
            m.region = "nav"
        else if m.NAV[m.navIdx].id = "home" or m.NAV[m.navIdx].id = "history" or m.NAV[m.navIdx].id = "search" or m.NAV[m.navIdx].id = "framextv" or m.NAV[m.navIdx].id = "fxseries" or m.NAV[m.navIdx].id = "anime"
            m.region = "nav"
        else
            m.region = "cats"
        end if
    else if m.region = "cats"
        if m.NAV[m.navIdx].id = "vivo"
            m.liveCatCursor = m.catIdx
            m.region = "grid"
        else
            m.region = "nav"
        end if
    else if m.region = "fxsearch"
        m.region = "nav"
    else if m.region = "preview"
        m.region = "nav"
    else
        return false ' ya estamos en "nav": dejar que suba (salir de la app)
    end if
    if m.region = "nav" and IsLiveSection(m.NAV[m.navIdx].id) then ResetLiveScreenForMenu()
    SyncMenuVisibility()
    RenderCategories()
    RenderGrid()
    if m.region = "cats" then m.top.SetFocus(true)
    return true
end function
sub Move(d as String)
    if m.NAV = invalid then return
    if m.navIdx < 0 then return
    if m.navIdx >= m.NAV.Count() then return
    r = m.region
    if r = "guide"
        MoveLiveGuide(d)
        return
    end if
    if r = "fxsearch"
        FxMoveFromSearchField(d)
        return
    end if
    if r = "nav"
        if d = "up"
            if m.navCursor > 0
                m.navCursor = m.navCursor - 1
                SyncMenuVisibility()
            end if
        else if d = "down"
            if m.navCursor < m.NAV.Count() - 1
                m.navCursor = m.navCursor + 1
                SyncMenuVisibility()
            end if
        else if d = "right"
            if IsLiveSection(m.NAV[m.navIdx].id) and m.navCursor = m.navIdx and m.gridState = "ready" and m.items.Count() > 0
                m.region = "preview"
                m.previewBtnIdx = 0
                SyncMenuVisibility() : RenderCategories() : RenderGrid()
            else
                EnterContent()
            end if
        end if
        return
    end if
    if r = "cats"
        maxI = m.categories.Count() - 1
        if m.NAV[m.navIdx].id = "vivo"
            if d = "left" and m.liveCatCursor > 0
                m.liveCatCursor = m.liveCatCursor - 1
                RenderCategories()
            else if d = "right" and m.liveCatCursor < maxI
                m.liveCatCursor = m.liveCatCursor + 1
                RenderCategories()
            else if d = "down"
                Select_()
            else if d = "up"
                m.region = "nav"
                SyncMenuVisibility() : RenderCategories()
            end if
            return
        else if d = "left"
            if m.catIdx > 0
                ChooseCat(m.catIdx - 1)
            else
                MoveBack()
            end if
        else if d = "right"
            if m.catIdx < maxI then ChooseCat(m.catIdx + 1)
        else if d = "down"
            if m.gridState = "locked"
                PinDispatch()
            else if m.gridState = "ready"
                m.region  = "grid"
                m.gridIdx = 0
                m.rowOffset = 0
                SyncMenuVisibility()
                RenderCategories()
                RenderGrid()
                FocusContentGrid()
            end if
        end if
        return
    end if
    if r = "grid"
        if m.gridState <> "ready"
            if d = "left"
                m.region = "nav"
                SyncMenuVisibility()
                RenderCategories()
                RenderGrid()
            end if
            return
        end if
        n = m.items.Count()
        if IsLiveSection(m.NAV[m.navIdx].id)
            if LiveProbeHasLoadMore() then n = n + 1
            if LiveProbeHasLoadMore() and m.gridIdx = m.items.Count()
                if d = "left" and m.gridIdx > 0
                    m.gridIdx = m.gridIdx - 1
                    EnsureLiveChannelVisible()
                    RenderGrid()
                else if d = "up" and m.gridIdx - 3 >= 0
                    m.gridIdx = m.gridIdx - 3
                    EnsureLiveChannelVisible()
                    RenderGrid()
                end if
                return
            end if
            colLive = m.gridIdx mod 3
            if d = "left"
                if colLive > 0
                    m.gridIdx = m.gridIdx - 1
                    EnsureLiveChannelVisible()
                    RenderGrid()
                else
                    m.region = "preview"
                    m.previewBtnIdx = PreviewBtnCount() - 1
                    RenderGrid()
                end if
            else if d = "right"
                if colLive < 2 and m.gridIdx + 1 < n
                    m.gridIdx = m.gridIdx + 1
                    EnsureLiveChannelVisible()
                    RenderGrid()
                end if
            else if d = "up" and m.gridIdx - 3 >= 0
                m.gridIdx = m.gridIdx - 3
                EnsureLiveChannelVisible()
                RenderGrid()
            else if d = "down" and m.gridIdx + 3 < n
                m.gridIdx = m.gridIdx + 3
                EnsureLiveChannelVisible()
                RenderGrid()
            end if
            return
        end if
        if FxIsMovies()
            FxMoveRows(d)
            return
        end if
        cols = GRID_COLS()
        i = m.gridIdx
        col = i mod cols
        if d = "left"
            if col > 0
                m.gridIdx = i - 1
                EnsureRowVisible()
                RenderGrid()
            else
                MoveBack()
            end if
        else if d = "right"
            if col < cols - 1 and i + 1 < n
                m.gridIdx = i + 1
                EnsureRowVisible()
                RenderGrid()
            end if
        else if d = "up"
            if i - cols >= 0
                m.gridIdx = i - cols
                EnsureRowVisible()
                RenderGrid()
            end if
        else if d = "down"
            if i + cols < n
                m.gridIdx = i + cols
                EnsureRowVisible()
                RenderGrid()
            end if
        end if
        return
    end if
    if r = "preview"
        maxBtn = PreviewBtnCount() - 1
        if d = "left"
            if m.previewBtnIdx > 0
                m.previewBtnIdx = m.previewBtnIdx - 1
            else
                m.region = "nav"
            end if
        else if d = "right"
            if m.previewBtnIdx < maxBtn
                m.previewBtnIdx = m.previewBtnIdx + 1
            else
                m.region = "grid"
            end if
        else if d = "up" and m.gridIdx > 0
            m.gridIdx = m.gridIdx - 1
            EnsureLiveChannelVisible()
        else if d = "down" and m.gridIdx < m.items.Count() - 1
            m.gridIdx = m.gridIdx + 1
            EnsureLiveChannelVisible()
        end if
        SyncMenuVisibility() : RenderCategories() : RenderGrid()
        return
    end if
end sub
function PraxiMenuItems() as Object
    out = []
    if PraxiIsKids()
        ' El menú infantil conserva sus opciones y su orden actuales.
        out.Push({ id: "vivo", label: "TV en vivo", icon: "pkg:/images/nav/live.png" })
        out.Push({ id: "lacartoons", label: "Caricaturas", icon: "pkg:/images/nav/kids.png" })
    else
        ' Orden de la cuadrícula principal (build 239): dos columnas, de izquierda a derecha y de arriba abajo.
        out.Push({ id: "vivo", label: "TV en vivo", icon: "pkg:/images/nav/live.png" })
        out.Push({ id: "youtube", label: "YouTube", icon: "pkg:/images/nav/home.png" })
        out.Push({ id: "framextv", label: "Películas", icon: "pkg:/images/nav/movies.png" })
        out.Push({ id: "fxseries", label: "Series", icon: "pkg:/images/nav/series.png" })
        out.Push({ id: "anime", label: "Anime", icon: "pkg:/images/nav/anime.png" })
        out.Push({ id: "lacartoons", label: "Infantil", icon: "pkg:/images/nav/kids.png" })
        out.Push({ id: "search", label: "Buscar", icon: "pkg:/images/nav/search.png" })
        out.Push({ id: "history", label: "Historial", icon: "pkg:/images/nav/history.png" })
    end if
    out.Push({ id: "switch", label: "Cambiar perfil", icon: "" })
    return out
end function

function NavIndexOf(id as String) as Integer
    for i = 0 to m.NAV.Count() - 1
        if m.NAV[i].id = id then return i
    end for
    return -1
end function

function MenuShouldShow() as Boolean
    if not m.top.visible then return false
    if m.region <> "nav" then return false
    if m.pendingEnter = true then return false
    return true
end function

sub SyncMenuVisibility()
    if m.NAV = invalid then return
    if m.navIdx < 0 then return
    if m.navIdx >= m.NAV.Count() then return
    if MenuShouldShow()
        if m.menuVisible = true then return
        m.menuVisible = true
        StopLivePreview()
        if m.player <> invalid and m.player.visible then ClosePlayer()
        m.menu.items = PraxiMenuItems()
        m.menu.cursorId = m.NAV[m.navIdx].id
        m.menu.visible = true
        print "[Praxi][Navegación] MenuScreen visible"
        m.menu.SetFocus(true)
        print "[Praxi][Navegación] MenuScreen solicitud de foco"
    else if m.menuVisible = true
        m.menuVisible = false
        m.menu.visible = false
        m.top.SetFocus(true)
    end if
end sub

sub RefocusMenu()
    if m.menuVisible = true then m.menu.SetFocus(true)
end sub

sub LogPraxiModuleEntry(id as String)
    label = id
    if id = "vivo" then label = "TV en vivo"
    if id = "framextv" then label = "Películas"
    if id = "fxseries" then label = "Series"
    if id = "anime" then label = "Anime"
    if id = "lacartoons" then label = "Infantil"
    if id = "search" then label = "Búsqueda"
    if id = "history" then label = "Historial"
    if id = "settings" then label = "Ajustes"
    if id = "youtube" then label = "YouTube Premium"
    print "[Praxi][Navegación] Entrada | modulo=" + label
end sub

sub OnProfileSwitchFired(event as Object)
    m.top.showProfile = true
end sub

sub OnMenuBackPressed(event as Object)
    if event.GetData() <> true then return
    m.menu.backPressed = false
    ' Atrás en la pantalla principal se consume sin abrir el diálogo de salida.
end sub

sub OnMenuPick(event as Object)
    id = SafeStr(event.GetData())
    if id = "" then return
    if id = "youtube"
        LogPraxiModuleEntry(id)
        OpenYouTubeModule()
        return
    end if
    if id = "switch"
        ' El menú se oculta y el cambio a perfiles se difiere al temporizador,
        ' fuera de este evento del menú, para no congelar la app.
        m.menuVisible = false
        if m.menu <> invalid then m.menu.visible = false
        if m.profileSwitchTimer <> invalid
            m.profileSwitchTimer.control = "start"
        else
            m.top.showProfile = true
        end if
        return
    end if
    idx = NavIndexOf(id)
    if idx < 0 then return
    LogPraxiModuleEntry(id)
    if id = "search"
        LeaveCurrentModuleForOverlay()
        StopLivePreview()
        m.navIdx = idx
        m.navCursor = idx
        m.section = id
        m.region = "grid"
        m.menuVisible = false
        if m.menu <> invalid then m.menu.visible = false
        SyncMenuVisibility() : RenderHeader()
        OpenSearchScreen()
        return
    end if
    if id = "settings"
        LeaveCurrentModuleForOverlay()
        StopLivePreview()
        m.navIdx = idx
        m.navCursor = idx
        m.section = id
        SyncMenuVisibility() : RenderHeader()
        scene = m.top.GetScene()
        if scene <> invalid then scene.showSettings = true
        return
    end if
    m.gridState = "loading"
    m.navCursor = idx
    m.pendingEnter = true
    SetSection(idx)
end sub

sub OpenYouTubeModule()
    print "[Praxi][YouTube][Open] solicitud recibida"
    if m.youtubeModuleOpening = true
        print "[Praxi][YouTube][Open] solicitud ignorada; apertura en curso"
        return
    end if
    m.youtubeModuleOpening = true
    LeaveCurrentModuleForOverlay()
    StopLivePreview()
    idx = NavIndexOf("youtube")
    if idx >= 0
        m.navIdx = idx
        m.navCursor = idx
    end if
    m.section = "youtube"
    m.region = "grid"
    m.pendingEnter = false
    m.categories = []
    m.items = []
    m.gridState = "ready"
    m.menuVisible = false
    if m.menu <> invalid then m.menu.visible = false
    SyncMenuVisibility()
    m.top.youtubeAction = "open"
    print "[Praxi][YouTube][Open] evento open emitido"
    m.youtubeModuleOpening = false
end sub

sub OnProfileChanged(event as Object)
    DestroySearchScreen()
    StopSectionTasks()
    StopLiveChannelProbe()
    StopLiveLocalWatchdog()
    CancelLiveGuideLocalTask()
    m.searchReturnToScreen = false
    if m.liveGuideActive = true
        StopLiveChannelProbe()
        CancelLiveGuideLocalTask()
        HideLiveEntryOverlay("error")
        if m.liveGuideRoot <> invalid then m.liveGuideRoot.visible = false
        if m.liveTuneOverlay <> invalid then m.liveTuneOverlay.visible = false
        if m.liveLoadingCard <> invalid then m.liveLoadingCard.visible = false
        m.liveGuideActive = false
        m.liveGuideGenreSelected = false
    end if
    m.savedLiveCatIdx = Tern(PraxiIsKids(), 0, 2)
    m.pendingEnter = false
    m.adultUnlocked = false
    m.adultPendingCat = -1
    m.adultPendingIdx = -1
    m.categories = []
    m.items = []
    m.liveFavoritesRecords = []
    m.liveFavoritesDirty = false
    m.catIdx = 0
    m.gridIdx = 0
    m.rowOffset = 0
    m.gridState = "ready"
    m.region = "nav"
    m.menuVisible = false
    StopLivePreview()
    if m.player <> invalid and m.player.visible then ClosePlayer()
    DestroyLiveTvScreen()
    DestroyPlayer()
    SyncMenuVisibility()
end sub

sub KidsFilterGrid()
    if m.items = invalid then return
    keep = []
    for each it in m.items
        if not IsLocked(it) then keep.Push(it)
    end for
    if keep.Count() = m.items.Count() then return
    m.items = keep
    if m.gridIdx >= keep.Count() then m.gridIdx = Max(0, keep.Count() - 1)
    m.rowOffset = 0
    if keep.Count() = 0 and m.gridState = "ready" then m.gridState = "empty"
end sub

function Max(a as Integer, b as Integer) as Integer
    if a > b then return a
    return b
end function
function Min(a as Integer, b as Integer) as Integer
    if a < b then return a
    return b
end function



function TryAutoBridgeVodOnError() as Boolean
    if m.lastVodPlaybackItem <> invalid
        if m.vodWaterfallAttempt = invalid then m.vodWaterfallAttempt = 0
        if m.vodWaterfallAttempt < 2
            m.vodWaterfallAttempt = m.vodWaterfallAttempt + 1
            m.vodErrorActive = false
            m.player.statusMessage = ""
            if m.lastVodPlaybackItem._isHdOnline = true or m.lastVodPlaybackItem._isLacartoonsEp = true
                if m.lastVodPlaybackItem._isLacartoonsEp = true and m.lastVodPlaybackItem._hdRawItem = invalid
                    it = m.lastVodPlaybackItem
                    epUse = AsInt(it.episodeNumber)
                    if SafeStr(it.jkSlug) <> "" and AsInt(it.globalEpisode) > 0 then epUse = AsInt(it.globalEpisode)
                    m.lastVodPlaybackItem["_hdRawItem"] = {
                        kind: "episode",
                        provider: "multirepo",
                        tmdbId: SafeStr(it.tmdbId),
                        providerTmdbId: SafeStr(it.tmdbId),
                        jkSlug: SafeStr(it.jkSlug),
                        title: SafeStr(it.name),
                        seriesTitle: SafeStr(it.cleanTitle),
                        originalTitle: SafeStr(it.originalTitle),
                        season: AsInt(it.seasonNumber),
                        episode: epUse
                    }
                    m.lastVodPlaybackItem["kind"] = "episode"
                    m.lastVodPlaybackItem["provider"] = "multirepo"
                end if
                StartOnlineHdPlaybackWithAttempt(m.lastVodPlaybackItem, m.vodWaterfallAttempt)
                return true
            else if m.lastVodPlaybackItem._bridgedH264 <> true
                m.lastVodPlaybackItem["_bridgedH264"] = true
                BridgePortalItemToH264(m.lastVodPlaybackItem, m.lastVodPlaybackSeriesMode)
                return true
            end if
        else if m.vodWaterfallAttempt = 2
            m.vodWaterfallAttempt = 3
            m.vodErrorActive = false
        end if
    end if
    return false
end function





function HasCurrentCategory() as Boolean
    if m.categories = invalid then return false
    if m.categories.Count() = 0 then return false
    if m.catIdx < 0 or m.catIdx >= m.categories.Count() then return false
    return true
end function


function ResolveLiveGuideNodes() as Boolean
    if m.liveGuideRoot = invalid then m.liveGuideRoot = m.top.FindNode("liveGuideRoot")
    if m.liveEntryOverlay = invalid then m.liveEntryOverlay = m.top.FindNode("liveEntryOverlay")
    if m.liveEntrySpinner = invalid then m.liveEntrySpinner = m.top.FindNode("liveEntrySpinner")
    if m.liveEntryTitle = invalid then m.liveEntryTitle = m.top.FindNode("liveEntryTitle")
    if m.liveEntrySubtitle = invalid then m.liveEntrySubtitle = m.top.FindNode("liveEntrySubtitle")
    if m.liveGuideGrid = invalid then m.liveGuideGrid = m.top.FindNode("liveGuideGrid")
    if m.liveGuideTitle = invalid then m.liveGuideTitle = m.top.FindNode("liveGuideTitle")
    if m.liveGuideSubtitle = invalid then m.liveGuideSubtitle = m.top.FindNode("liveGuideSubtitle")
    if m.liveGuideStatus = invalid then m.liveGuideStatus = m.top.FindNode("liveGuideStatus")
    if m.liveGuideScrollIndicator = invalid then m.liveGuideScrollIndicator = m.top.FindNode("liveGuideScrollIndicator")
    if m.liveGuideBackHint = invalid then m.liveGuideBackHint = m.top.FindNode("liveGuideBackHint")
    if m.liveTuneOverlay = invalid then m.liveTuneOverlay = m.top.FindNode("liveTuneOverlay")
    if m.liveTuneSpinner = invalid then m.liveTuneSpinner = m.top.FindNode("liveTuneSpinner")
    if m.liveTuneTitle = invalid then m.liveTuneTitle = m.top.FindNode("liveTuneTitle")
    if m.liveTuneSubtitle = invalid then m.liveTuneSubtitle = m.top.FindNode("liveTuneSubtitle")
    if m.liveLoadingCard = invalid then m.liveLoadingCard = m.top.FindNode("liveLoadingCard")
    if m.liveLoadingSpinner = invalid then m.liveLoadingSpinner = m.top.FindNode("liveLoadingSpinner")
    if m.liveLoadingLabel = invalid then m.liveLoadingLabel = m.top.FindNode("liveLoadingLabel")
    if m.liveGuideRoot = invalid or m.liveEntryOverlay = invalid or m.liveEntrySpinner = invalid or m.liveEntryTitle = invalid or m.liveEntrySubtitle = invalid or m.liveGuideGrid = invalid or m.liveGuideTitle = invalid or m.liveGuideSubtitle = invalid or m.liveGuideStatus = invalid or m.liveGuideScrollIndicator = invalid or m.liveGuideBackHint = invalid or m.liveTuneOverlay = invalid or m.liveTuneSpinner = invalid or m.liveTuneTitle = invalid or m.liveTuneSubtitle = invalid or m.liveLoadingCard = invalid or m.liveLoadingSpinner = invalid or m.liveLoadingLabel = invalid
        PraxiProviderLog("TV", "GUÍA: falta un nodo declarado en HomeScreen.xml; se usa el flujo anterior")
        return false
    end if
    return true
end function

function StartLiveGuide() as Boolean
    if not ResolveLiveGuideNodes() then return false
    guideContent = CreateObject("roSGNode", "ContentNode")
    if guideContent = invalid
        PraxiProviderLog("TV", "GUÍA: no se pudo crear el ContentNode persistente; se usa el flujo anterior")
        return false
    end if
    m.liveGuideContentNode = guideContent
    m.liveGuideActive = true
    m.liveGuideLoadFailed = false
    m.liveGuideGenreSelected = false
    m.liveGuideSelectedIndex = 0
    m.liveSearchProbeMode = false
    m.lastLiveSearch = ""
    m.liveGuideCategories = []
    m.categories = []
    m.catIdx = 0
    m.liveGuideRoot.visible = true
    if m.menuHintLabel = invalid then m.menuHintLabel = m.top.FindNode("menuHintLabel")
    if m.menuHintLabel <> invalid then m.menuHintLabel.visible = false
    m.liveGuideGrid.visible = false
    m.liveGuideTitle.text = "TV en vivo"
    m.liveGuideSubtitle.text = "Elige una categoría para explorar los canales disponibles."
    m.liveGuideStatus.text = ""
    m.liveGuideStatus.visible = false
    m.liveGuideScrollIndicator.text = ""
    m.liveGuideScrollIndicator.visible = false
    m.liveGuideBackHint.text = ""
    m.liveGuideBackHint.visible = false
    m.liveTuneOverlay.visible = false
    m.liveTuneSpinner.control = "stop"
    m.liveLoadingCard.visible = false
    m.gridArea.visible = false
    m.catRow.visible = false
    m.region = "guide"
    m.pendingEnter = false
    m.menuVisible = false
    if m.menu <> invalid then m.menu.visible = false
    m.items = []
    m.gridState = "loading"
    m.liveListGroup = invalid
    m.liveLoadingTileNode = invalid
    m.content.visible = false
    RenderHeader()
    m.eyebrow.visible = false
    m.sectionTitle.visible = false
    m.sectionSub.visible = false
    ' Entrar a TV descarga las listas generales, o usa la caché vigente de 6 h, antes de mostrar el menú.
    ShowLivePopularTiles()
    LiveGuideLoadPopularCache()
    if LiveSourceCacheFresh("popular")
        HideLiveEntryOverlay("menú principal de TV")
    else
        RequestLiveSelection("popular", "popular", 0)
    end if
    return true
end function

function LiveGuideCategoryIcon(bucket as String) as String
    if bucket = "favoritos" then return "pkg:/images/ui/star_gold.png"
    if bucket = "cine" then return "pkg:/images/nav/movies.png"
    if bucket = "sports" then return "pkg:/images/nav/live.png"
    if bucket = "kids" then return "pkg:/images/nav/kids.png"
    if bucket = "doc" then return "pkg:/images/nav/history.png"
    return "pkg:/images/nav/home.png"
end function

function LiveGuideCategoryColor(bucket as String, index as Integer) as String
    if bucket = "cine" then return "0x124A55FF"
    if bucket = "sports" then return "0x17484FFF"
    if bucket = "kids" then return "0x2B5B4DFF"
    if bucket = "doc" then return "0x1B4651FF"
    if bucket = "novedades" then return "0x3A4F45FF"
    if bucket = "otros" then return "0x0F3B45FF"
    palette = ["0x0F3B45FF", "0x14505CFF", "0x1E5A5CFF", "0x2A5E55FF", "0x1A4550FF", "0x335A4AFF"]
    return palette[index mod palette.Count()]
end function

sub ShowLiveEntryOverlay()
    if m.liveEntryOverlay = invalid or m.liveEntrySpinner = invalid then return
    m.liveGuideLoadFailed = false
    m.liveGuideGrid.visible = false
    m.liveGuideStatus.visible = false
    m.liveEntryOverlay.visible = true
    m.liveEntrySpinner.control = "start"
    m.liveEntryOverlay.SetFocus(true)
    PraxiProviderLog("TV", "TV ENTER: overlay mostrado")
end sub

sub HideLiveEntryOverlay(reason as String)
    if m.liveEntrySpinner <> invalid then m.liveEntrySpinner.control = "stop"
    if m.liveEntryOverlay <> invalid and m.liveEntryOverlay.visible
        m.liveEntryOverlay.visible = false
        PraxiProviderLog("TV", "TV OVERLAY: ocultado, motivo=" + reason)
    end if
end sub

' Quita el aviso de una lista fija y vuelve a mostrar la lista que quedó debajo (solo si el aviso estaba visible).
sub HideLiveFixedNotice(reason as String)
    if m.liveEntryOverlay = invalid or m.liveEntryOverlay.visible <> true then return
    HideLiveEntryOverlay(reason)
    if m.liveTvScreen <> invalid then m.liveTvScreen.visible = true
end sub

sub RetryLiveGuideLoad()
    if m.liveGuideActive <> true or m.liveGuideLoadFailed <> true then return
    if m.liveLocalTask <> invalid then return
    m.liveGuideLoadFailed = false
    if SafeStr(m.livePendingSource) = "" then return
    LiveGuideApplyTexts()
    m.liveLocalError = ""
    if m.livePendingKind = "popular"
        m.liveEntryTitle.text = "Buscando canales populares"
        m.liveEntrySubtitle.text = "Estamos cargando el contenido, por favor espera."
    else
        m.liveEntryTitle.text = "Cargando canales..."
        m.liveEntrySubtitle.text = "Estamos cargando el contenido, por favor espera."
    end if
    ShowLiveEntryOverlay()
    StartLiveLocalTask(m.livePendingSource)
end sub


sub ApplyLiveGuideRoundedEffect(target as Object, borderWidth as Integer, borderColor as String)
    if target = invalid then return
    if m.liveGuideEffectsChecked <> true
        m.liveGuideEffectsChecked = true
        m.liveGuideEffectsSupported = false
        m.liveGuideEffects = {}
        deviceInfo = CreateObject("roDeviceInfo")
        if deviceInfo <> invalid
            versionText = SafeStr(deviceInfo.GetVersion())
            osMajor = Val(Mid(versionText, 3, 2))
            if osMajor >= 16
                probe = CreateObject("roSGNode", "Effect")
                if probe <> invalid and probe.supported = true then m.liveGuideEffectsSupported = true
            end if
        end if
    end if
    if m.liveGuideEffectsSupported <> true then return
    key = borderWidth.ToStr() + "|" + borderColor
    effect = m.liveGuideEffects[key]
    if effect = invalid
        effect = CreateObject("roSGNode", "Effect")
        if effect = invalid then return
        effect.borderRadius = [16]
        effect.borderWidth = borderWidth
        effect.borderColor = borderColor
        m.liveGuideEffects[key] = effect
    end if
    target.effect = effect
end sub

sub RenderLiveGuideCategories()
    if m.liveGuideGrid = invalid or m.liveGuideCategories = invalid then return
    m.liveGuideGrid.RemoveChildren(m.liveGuideGrid.GetChildren(-1, 0))
    categoryCount = 0
    for each entry in m.liveGuideCategories
        if entry.isPopularCategory = true then categoryCount = categoryCount + 1
    end for
    if categoryCount = 0
        ' Todos los canales, Por país y las listas de países usan la cuadrícula genérica.
        HideLiveRing()
        HideLiveGuideLegend()
        RenderLiveGuideGenericTiles()
        return
    end if
    m.liveGuideGrid.translation = [0, 0]
    if m.liveGuideScrollIndicator <> invalid then m.liveGuideScrollIndicator.visible = false
    focusedCategory = m.liveGuideLastCategoryIndex
    if focusedCategory < 0 or focusedCategory >= categoryCount then focusedCategory = 0
    inCarousel = (m.liveGuideSelectedIndex < categoryCount)
    hasButtons = (m.liveGuideCategories.Count() > categoryCount)
    ' Óvalo: cada categoría ocupa la posición (categoría - enfocada) mod N; la posición 0 es la enfocada.
    BuildLiveRing(focusedCategory, inCarousel, categoryCount)
    if hasButtons
        ' Botones en la franja superior derecha, alineados al margen de 80 px.
        for buttonIndex = 0 to 2
            tileIndex = categoryCount + buttonIndex
            if tileIndex >= m.liveGuideCategories.Count() then exit for
            RenderLiveGuideTopButton(m.liveGuideCategories[tileIndex], 1020 + buttonIndex * 280, (m.liveGuideSelectedIndex = tileIndex))
        end for
    end if
    RenderLiveGuideLegend(inCarousel, hasButtons)
end sub

' Menú de TV en vivo: composición dentro del área segura; conserva el orden editorial.
' Panel [80,216] 966x703; seis tarjetas 119x703 desde x=1066, con paso horizontal de 131 px.
function LiveRingRect(j as Integer) as Object
    if j = 0 then return [80, 216, 966, 703, 1.0]
    if j >= 1 and j <= 6 then return [1066 + (j - 1) * 131, 216, 119, 703, 1.0]
    return [-400, 216, 119, 703, 1.0]
end function

sub HideLiveRing()
    ring = m.top.FindNode("liveRing")
    if ring <> invalid then ring.visible = false
end sub

' Construye el panel y las tarjetas cuando cambia la lista o la categoría enfocada.
sub BuildLiveRing(focused as Integer, inCarousel as Boolean, slotCount as Integer)
    ring = m.top.FindNode("liveRing")
    cards = m.top.FindNode("liveRingCards")
    anim = m.top.FindNode("liveRingAnim")
    if ring = invalid or cards = invalid or anim = invalid then return
    anim.control = "stop"
    cards.RemoveChildren(cards.GetChildren(-1, 0))
    m.liveRingCards = []
    m.liveRingRects = []
    for c = 0 to slotCount - 1
        category = m.liveGuideCategories[c]
        j = (c - focused + slotCount) mod slotCount
        rect = LiveRingRect(j)
        artId = LiveRingArtId(category)
        card = cards.CreateChild("Group")
        art = card.CreateChild("Poster")
        art.loadDisplayMode = "scaleToZoom"
        if artId = ""
            art.uri = "pkg:/images/ui/placeholder_gradient.png"
        else
            if j = 0
                art.uri = "pkg:/images/cats/" + artId + "_panel.jpg"
            else
                art.uri = "pkg:/images/cats/" + artId + ".png"
            end if
        end if
        label = card.CreateChild("Label")
        label.text = SafeStr(category.name)
        label.font = ThemeFont(32, true)
        label.color = "0xF8F5EEFF"
        label.wrap = false
        label.horizAlign = "left"
        label.vertAlign = "top"
        icon = card.CreateChild("Poster")
        icon.width = 36
        icon.height = 36
        if artId <> "" then icon.uri = "pkg:/images/cats/icons/" + artId + ".png"
        m.liveRingCards.Push(card)
        m.liveRingRects.Push(rect)
        SetLiveRingCardPose(card, rect, j)
    end for
    m.liveRingFocus = focused
    RebuildLiveRingOverlay(focused, inCarousel)
    ring.visible = true
    StartLiveEpgIfNeeded()
end sub

' Identificador de la ilustración de una categoría (images/cats/<id>.png), tomado del id del catálogo.
function LiveRingArtId(category as Object) as String
    return LCase(SafeStr(category.popularCategory)).Trim()
end function

' Posiciona una tarjeta. El panel (j = 0) no muestra nombre ni icono: lo cubre el reproductor.
' Las tarjetas leen de abajo hacia arriba. El nombre empieza 74 px encima del borde inferior: 24 px de margen, icono de 36 px y 14 px de separación.
sub SetLiveRingCardPose(card as Object, rect as Object, j as Integer)
    card.translation = [rect[0], rect[1]]
    art = card.GetChild(0)
    art.width = rect[2]
    art.height = rect[3]
    label = card.GetChild(1)
    icon = card.GetChild(2)
    if j = 0
        label.visible = false
        icon.visible = false
        return
    end if
    shown = (j <= 6)
    label.visible = shown
    icon.visible = shown
    label.width = rect[3] - 48
    label.height = rect[2] - 40
    label.rotation = 1.5707963
    label.translation = [42, rect[3] - 74]
    icon.translation = [44, rect[3] - 60]
end sub

' Al girar, el menú se reconstruye en la nueva posición (sin animación de óvalo).
sub AnimateLiveRing(newFocused as Integer)
    if m.liveRingCards = invalid then return
    m.liveGuidePreviewFailedId = ""
    BuildLiveRing(newFocused, true, m.liveRingCards.Count())
end sub

' Panel con la franja de información del menú. Con la vista previa, la franja la dibuja VideoPlayer encima; aquí cubre el caso sin vista previa (aviso de falla y botón «Ver lista de canales»).
sub RebuildLiveRingOverlay(focused as Integer, inCarousel as Boolean)
    overlay = m.top.FindNode("liveRingOverlay")
    if overlay = invalid then return
    overlay.RemoveChildren(overlay.GetChildren(-1, 0))
    if not inCarousel or m.liveGuideCategories = invalid then return
    if focused < 0 or focused >= m.liveGuideCategories.Count() then return
    panel = LiveRingRect(0)
    category = m.liveGuideCategories[focused]
    failedId = SafeStr(m.liveGuidePreviewFailedId)
    failed = (failedId <> "" and LCase(SafeStr(category.popularCategory)) = failedId)
    corners = overlay.CreateChild("Poster")
    corners.uri = "pkg:/images/ui/panel_corner_mask.png"
    corners.translation = [panel[0], panel[1]]
    corners.width = panel[2]
    corners.height = panel[3]
    scrim = overlay.CreateChild("Poster")
    scrim.uri = "pkg:/images/ui/preview_category_gradient.png"
    scrim.translation = [panel[0], panel[1] + 280]
    scrim.width = panel[2]
    scrim.height = 423
    x = panel[0] + 32
    eyebrow = overlay.CreateChild("Label")
    eyebrow.text = "CATEGORÍA · TV EN VIVO"
    eyebrow.font = ThemeFont(22, true)
    eyebrow.color = "0x7FD1C7FF"
    eyebrow.translation = [x, panel[1] + 436]
    eyebrow.width = 951
    eyebrow.height = 28
    titleLbl = overlay.CreateChild("Label")
    titleLbl.text = SafeStr(category.name)
    titleLbl.font = ThemeFont(56, true)
    titleLbl.color = "0xF8F5EEFF"
    titleLbl.translation = [x, panel[1] + 462]
    titleLbl.width = 951
    titleLbl.height = 68
    if failed
        hint = overlay.CreateChild("Label")
        hint.text = "Vista previa no disponible"
        hint.font = ThemeFont(28, false)
        hint.color = "0xB9D3CEFF"
        hint.translation = [x, panel[1] + 536]
        hint.width = 951
        hint.height = 40
    end if
    btn = overlay.CreateChild("Group")
    btn.translation = [x, panel[1] + 646]
    bg = btn.CreateChild("Poster")
    bg.uri = "pkg:/images/ui/live_btn_accent.png"
    bg.width = 300
    bg.height = 48
    lbl = btn.CreateChild("Label")
    lbl.text = "OK  Ver lista de canales"
    lbl.font = ThemeFont(22, true)
    lbl.color = "0x0D242AFF"
    lbl.translation = [0, 0]
    lbl.width = 300
    lbl.height = 48
    lbl.horizAlign = "center"
    lbl.vertAlign = "center"
end sub

' Programación actual (XMLTV). Se pide una vez cada 6 horas y se guarda en memoria mientras la app esté abierta.
' Interruptor del EPG (build 339): false desactiva la descarga de la guía XMLTV. Volver a true la reactiva sin más cambios.
function LiveEpgEnabled() as Boolean
    return true
end function

sub StartLiveEpgIfNeeded()
    if LiveEpgEnabled() <> true then return
    nowSec = CreateObject("roDateTime").AsSeconds()
    if m.liveEpg <> invalid
        ttl = 7200
        if m.liveEpg.ok <> true then ttl = 300
        if nowSec - m.liveEpg.fetchedAt < ttl then return
    end if
    if m.liveEpgTask <> invalid then return
    names = []
    seen = {}
    if m.allPortalLiveChannels <> invalid
        for each ch in m.allPortalLiveChannels
            appName = SafeStr(ch.name).Trim()
            if appName <> "" and seen[appName] = invalid
                seen[appName] = true
                names.Push(appName)
            end if
        end for
    end if
    if names.Count() = 0 then return
    m.liveEpgTask = CreateObject("roSGNode", "LiveEpgTask")
    m.liveEpgTask.ObserveField("result", "OnLiveEpgResult")
    m.liveEpgTask.urls = LiveEpgUrls()
    m.liveEpgTask.channelNames = names
    m.liveEpgTask.control = "RUN"
end sub

' Detiene la descarga del EPG al salir de TV en vivo (build 340), para no retener memoria fuera de la pantalla.
sub StopLiveEpgTask()
    task = m.liveEpgTask
    m.liveEpgTask = invalid
    if task = invalid then return
    task.cancelRequested = true
    task.control = "STOP"
end sub

' Guía XMLTV en uso (build 340): epg-mx.xml, leída por fragmentos (Range) desde LiveEpgTask.
function LiveEpgUrls() as Object
    return [
        "https://iptv-epg.org/files/epg-mx.xml"
    ]
end function

sub OnLiveEpgResult()
    task = m.liveEpgTask
    m.liveEpgTask = invalid
    if task = invalid then return
    res = task.result
    if res = invalid then return
    epgOkText = "no"
    if res.ok = true then epgOkText = "sí"
    PraxiMemLog("EPG recibida · ok=" + epgOkText)
    matchedText = SafeStr(res.matched).Trim()
    guideText = SafeStr(res.guideChannels).Trim()
    fragmentsText = SafeStr(res.fragments).Trim()
    uniqueText = SafeStr(res.uniqueMatches).Trim()
    ambiguousIdsText = SafeStr(res.ambiguousGuideIds).Trim()
    ambiguousApps = 0
    if res.ambiguousChannels <> invalid then ambiguousApps = res.ambiguousChannels.Count()
    PraxiProviderLog("TV", "EPG: ok=" + epgOkText + " · fragmentos=" + fragmentsText + " · canales guía=" + guideText + " · coincidencias únicas=" + uniqueText + " · canales ambiguos=" + ambiguousApps.ToStr() + " · IDs ambiguos=" + ambiguousIdsText + " · canales con programación=" + matchedText)
    m.liveEpg = { programs: res.programs, ambiguousChannels: res.ambiguousChannels, fetchedAt: res.fetchedAt, ok: (res.ok = true) }
    UpdateLivePreviewInfo()
    if m.liveReconnectIdx >= 0 and m.liveReconnectIdx < m.items.Count()
        UpdateLiveTvEpgForItem(m.items[m.liveReconnectIdx], m.liveFullscreen, false)
    else if m.liveTvScreen <> invalid
        m.liveTvScreen.epgRows = []
    end if
end sub

' Muestra el programa actual y los siguientes de la categoría preestablecida activa.
' La tarea ya descargó la guía; cambiar de canal solo consulta la caché en memoria.
sub UpdateLiveTvEpgForItem(item as Object, fullscreen as Boolean, isPreview as Boolean)
    rows = []
    allowed = (item <> invalid and fullscreen <> true and isPreview <> true and m.liveGuideMode = "popular" and m.liveActivePopularCategory <> "" and m.liveFavoritesMode <> true and m.liveSearchProbeMode <> true and m.player <> invalid and m.player.displayMode = "embedded" and m.liveTvScreen <> invalid and m.liveTvScreen.visible = true)
    if allowed and m.liveEpg <> invalid and m.liveEpg.ok = true and m.liveEpg.programs <> invalid
        key = SafeStr(item.name).Trim()
        programmes = m.liveEpg.programs[key]
        nowSec = CreateObject("roDateTime").AsSeconds()
        if type(programmes) = "roArray"
            for each programme in programmes
                if programme <> invalid and programme.stop > nowSec and programme.start <= nowSec + 7200 and rows.Count() < 3
                    rows.Push({ time: EpgClock(programme.start) + " - " + EpgClock(programme.stop), title: SafeStr(programme.title) })
                end if
            end for
        else if type(programmes) = "roAssociativeArray"
            if programmes.stop > nowSec
                rows.Push({ time: EpgClock(programmes.start) + " - " + EpgClock(programmes.stop), title: SafeStr(programmes.title) })
            end if
        end if
    end if
    if m.liveTvScreen <> invalid then m.liveTvScreen.epgRows = rows
end sub

' Textos del panel de vista previa (build 340): solo el título del programa en curso, si la guía lo tiene para este canal.
' Sin coincidencia en la guía, el texto queda vacío. Sin hora, sin barra de progreso y sin texto de fuente.
sub UpdateLivePreviewInfo()
    if m.player = invalid then return
    item = m.livePreviewItem
    info = ""
    timeText = ""
    progress = 0.0
    sourceText = ""
    if item <> invalid
        info = SafeStr(item.name)
        if LiveEpgEnabled() = true and m.liveEpg <> invalid and m.liveEpg.programs <> invalid and m.liveEpg.ok = true
            key = SafeStr(item.name).Trim()
            programmeData = m.liveEpg.programs[key]
            prog = invalid
            if type(programmeData) = "roArray"
                nowSec = CreateObject("roDateTime").AsSeconds()
                for each candidate in programmeData
                    if candidate <> invalid and nowSec >= candidate.start and nowSec < candidate.stop
                        prog = candidate
                        exit for
                    end if
                end for
            else if type(programmeData) = "roAssociativeArray"
                prog = programmeData
            end if
            matchState = "sin coincidencia"
            if prog <> invalid
                info = SafeStr(prog.title)
                matchState = "coincidencia única"
            else if m.liveEpg.ambiguousChannels <> invalid and m.liveEpg.ambiguousChannels[key] = true
                matchState = "asociación ambigua"
            end if
            diagKey = key + "|" + matchState
            if diagKey <> m.liveEpgPreviewDiagKey
                PraxiProviderLog("TV", "EPG vista previa | canal=" + key + " | estado=" + matchState)
                m.liveEpgPreviewDiagKey = diagKey
            end if
        end if
    end if
    countText = ""
    categoryId = SafeStr(m.livePreviewCategoryId)
    if categoryId <> "" and m.liveChannelsByCategory <> invalid
        channels = m.liveChannelsByCategory[categoryId]
        if channels <> invalid then countText = channels.Count().ToStr() + " canales"
    end if
    m.player.previewInfo = info
    m.player.previewTime = timeText
    m.player.previewProgress = progress
    m.player.previewSource = sourceText
    m.player.previewCount = countText
end sub

function EpgClock(sec as Integer) as String
    dt = CreateObject("roDateTime")
    dt.FromSeconds(sec)
    dt.ToLocalTime()
    return Right("0" + dt.GetHours().ToStr(), 2) + ":" + Right("0" + dt.GetMinutes().ToStr(), 2)
end function

' Carga la caché popular antes de mostrar el menú: la vista previa lee las listas de aquí.
sub LiveGuideLoadPopularCache()
    m.liveGuidePreviewFailedId = ""
    popularCache = LiveSourceCacheGet("popular")
    if popularCache = invalid
        m.liveChannelsByCategory = {}
        return
    end if
    m.allPortalLiveChannels = popularCache.channels
    m.liveChannelsByCategory = popularCache.byCategory
    m.liveChannelsById = popularCache.byId
end sub

sub LiveRingPreviewFailed(categoryId as String)
    StopLivePreview()
    m.liveGuidePreviewFailedId = categoryId
    RebuildLiveRingOverlay(m.liveRingFocus, true)
end sub

sub RenderLiveGuideTopButton(entry as Object, x as Integer, focused as Boolean)
    if entry = invalid then return
    button = m.liveGuideGrid.CreateChild("Group")
    button.translation = [x, 94]
    bg = button.CreateChild("Rectangle")
    bg.width = 260
    bg.height = 56
    bg.color = Tern(focused, "0x1D4E52EB", "0x173F42E6")
    if focused then RenderLiveGuideFrame(button, 0, 0, 260, 56, 6)
    label = button.CreateChild("Label")
    label.text = SafeStr(entry.name)
    label.font = ThemeFont(26, true)
    label.color = "0xF8F5EEFF"
    label.translation = [12, 0]
    label.width = 236
    label.height = 56
    label.horizAlign = "center"
    label.vertAlign = "center"
end sub

' Borde de foco de 6 px con tokens de la paleta (THEME_ACCENT_LT), sin halo.
sub RenderLiveGuideFrame(parent as Object, x as Integer, y as Integer, w as Integer, h as Integer, t as Integer)
    edgeTop = parent.CreateChild("Rectangle")
    edgeTop.translation = [x, y]
    edgeTop.width = w
    edgeTop.height = t
    edgeTop.color = "0x7FD1C7FF"
    edgeBottom = parent.CreateChild("Rectangle")
    edgeBottom.translation = [x, y + h - t]
    edgeBottom.width = w
    edgeBottom.height = t
    edgeBottom.color = "0x7FD1C7FF"
    edgeLeft = parent.CreateChild("Rectangle")
    edgeLeft.translation = [x, y]
    edgeLeft.width = t
    edgeLeft.height = h
    edgeLeft.color = "0x7FD1C7FF"
    edgeRight = parent.CreateChild("Rectangle")
    edgeRight.translation = [x + w - t, y]
    edgeRight.width = t
    edgeRight.height = h
    edgeRight.color = "0x7FD1C7FF"
end sub

sub RenderLiveGuideLegend(inCarousel as Boolean, hasButtons as Boolean)
    strip = m.top.FindNode("liveGuideLegendStrip")
    row = m.top.FindNode("liveGuideLegendRow")
    if strip = invalid or row = invalid then return
    strip.visible = true
    actions = []
    if inCarousel
        actions.Push("Izquierda/Derecha : Cambiar categoría")
        actions.Push("OK : Abrir")
        if hasButtons then actions.Push("Arriba : Botones")
    else
        actions.Push("Izquierda/Derecha : Mover")
        actions.Push("OK : Abrir")
        actions.Push("Abajo : Categorías")
    end if
    RenderProfileHint(row, actions, 1760, 80, 48, 30)
end sub

sub HideLiveGuideLegend()
    strip = m.top.FindNode("liveGuideLegendStrip")
    if strip <> invalid then strip.visible = false
end sub

' Cuadrícula de 3 columnas (520x200 px) para Todos los canales y las listas de países.
sub RenderLiveGuideGenericTiles()
    n = m.liveGuideCategories.Count()
    if n = 0 then return
    cols = LiveGuideCols()
    if n < cols then cols = n
    tileW = 520
    tileH = 200
    gapX = 40
    gapY = 20
    visibleRows = 3
    scrollRows = 0
    selectedRow = Int(m.liveGuideSelectedIndex / cols)
    if selectedRow >= visibleRows then scrollRows = selectedRow - visibleRows + 1
    firstIndex = scrollRows * cols
    lastIndex = (scrollRows + visibleRows) * cols - 1
    if lastIndex >= n then lastIndex = n - 1
    m.liveGuideGrid.translation = [80, 250]
    if m.liveGuideScrollIndicator <> invalid
        indicatorText = ""
        if firstIndex > 0 then indicatorText = "↑  "
        if lastIndex < n - 1 then indicatorText = indicatorText + "↓  "
        if indicatorText <> "" then indicatorText = indicatorText + "Más opciones"
        m.liveGuideScrollIndicator.text = indicatorText
        m.liveGuideScrollIndicator.visible = (indicatorText <> "")
    end if
    totalW = cols * tileW + (cols - 1) * gapX
    startX = Int((1760 - totalW) / 2)
    for i = firstIndex to lastIndex
        category = m.liveGuideCategories[i]
        col = i mod cols
        row = Int(i / cols) - scrollRows
        focused = (i = m.liveGuideSelectedIndex)
        tile = m.liveGuideGrid.CreateChild("Group")
        tile.translation = [startX + col * (tileW + gapX), row * (tileH + gapY)]
        bg = tile.CreateChild("Rectangle")
        bg.width = tileW
        bg.height = tileH
        bg.color = Tern(focused, "0x1D4E52EB", "0x173F42E6")
        if focused then RenderLiveGuideFrame(tile, 0, 0, tileW, tileH, 6)
        title = tile.CreateChild("Label")
        title.text = SafeStr(category.name)
        title.font = ThemeFont(28, true)
        title.color = "0xF8F5EEFF"
        title.translation = [18, 8]
        title.width = tileW - 36
        title.height = tileH - 16
        title.horizAlign = "center"
        title.vertAlign = "center"
        title.wrap = true
        title.maxLines = 3
    end for
end sub

sub MoveLiveGuide(direction as String)
    if m.liveGuideCategories = invalid then return
    n = m.liveGuideCategories.Count()
    if n = 0 then return
    LiveGuideClearFailure()
    animateRing = false
    categoryCount = 0
    for each entry in m.liveGuideCategories
        if entry.isPopularCategory = true then categoryCount = categoryCount + 1
    end for
    idx = m.liveGuideSelectedIndex
    if idx < 0 or idx >= n then idx = 0
    if m.liveGuideMode = "popular"
        if idx < categoryCount
            if direction = "left"
                idx = idx - 1
                if idx < 0 then idx = categoryCount - 1
            else if direction = "right"
                idx = idx + 1
                if idx >= categoryCount then idx = 0
            else if direction = "up" and n > categoryCount
                idx = categoryCount
                StopLivePreview()
            end if
            m.liveGuideSelectedIndex = idx
            if idx < categoryCount then m.liveGuideLastCategoryIndex = idx
            if direction = "left" or direction = "right" then animateRing = true
        else
            if direction = "left"
                idx = idx - 1
                if idx < categoryCount then idx = n - 1
            else if direction = "right"
                idx = idx + 1
                if idx >= n then idx = categoryCount
            else if direction = "down"
                idx = m.liveGuideLastCategoryIndex
            end if
            m.liveGuideSelectedIndex = idx
        end if
    else
        cols = LiveGuideCols()
        if n < cols then cols = n
        if direction = "left"
            if idx mod cols > 0 then m.liveGuideSelectedIndex = idx - 1
        else if direction = "right"
            if idx mod cols < cols - 1 and idx + 1 < n then m.liveGuideSelectedIndex = idx + 1
        else if direction = "up"
            if idx - cols >= 0 then m.liveGuideSelectedIndex = idx - cols
        else if direction = "down"
            if idx + cols < n then m.liveGuideSelectedIndex = idx + cols
        end if
    end if
    ringReady = false
    if m.liveRingCards <> invalid
        if m.liveRingCards.Count() = categoryCount then ringReady = true
    end if
    if animateRing and ringReady and m.liveGuideMode = "popular" and m.liveGuideSelectedIndex < categoryCount
        StopLivePreview()
        AnimateLiveRing(m.liveGuideLastCategoryIndex)
        StartLivePreviewForFocusedCategory()
    else
        RenderLiveGuideCategories()
        if m.liveGuideMode = "popular" and m.liveGuideSelectedIndex < categoryCount
            StopLivePreview()
            StartLivePreviewForFocusedCategory()
        end if
    end if
end sub

' Elegir una tarjeta del mosaico («Por país» o una categoría) o un país de su lista.
sub SelectLiveGuideGenre(idx as Integer)
    if m.liveGuideCategories = invalid then return
    if idx < 0 or idx >= m.liveGuideCategories.Count() then return
    if m.liveGuideMode = "allCountries"
        SelectLiveAllChannelCountry(m.liveGuideCategories[idx], idx)
        return
    end if
    tile = m.liveGuideCategories[idx]
    if m.liveGuideMode = "popular" and tile.isLiveFavoritesEntry = true
        records = LiveFavoritesLoad()
        cache = LiveSourceCacheGet("all")
        if records.Count() = 0
            if cache = invalid then cache = { channels: [] }
            OpenLiveFavoritesList(idx, cache)
        else if cache <> invalid
            OpenLiveFavoritesList(idx, cache)
        else
            RequestLiveSelection("all", "favorites", idx)
        end if
        return
    end if
    if m.liveGuideMode = "popular"
        if tile.isPopularCategory = true and m.livePreviewActive = true and m.livePreviewItem <> invalid and LCase(SafeStr(tile.popularCategory)) = LCase(SafeStr(m.liveActivePopularCategory))
            m.livePreviewHandoff = true
        end if
        if tile.isLiveSearchEntry = true
            ShowLiveChannelSearchDialog()
        else if tile.isAllChannelsEntry = true
            RequestLiveSelection("all", "allChannels", idx)
        else if tile.isPopularCategory = true
            SelectLivePopularCategory(tile, idx)
        end if
        return
    end if
    if m.liveGuideMode = "allCategories" and tile.isAllCountryEntry = true
        ShowLiveAllCountryTiles(tile)
        return
    end if
    if m.liveGuideMode = "allCategories" and tile.isAllChannelCategory = true
        SelectLiveAllChannelCategory(tile, idx)
        return
    end if
end sub

sub SelectLivePopularCategory(tile as Object, idx as Integer)
    if tile = invalid then return
    categoryId = LCase(SafeStr(tile.popularCategory))
    if categoryId = "" then return
    m.livePendingPopularCategory = categoryId
    m.liveActivePopularCategory = categoryId
    m.liveSearchProbeMode = false
    RequestLiveSelection("popular", "popularCategory", idx)
end sub

function LiveGuideCols() as Integer
    return 3
end function

' Textos del menú principal y de los submenús de Todos los canales.
sub LiveGuideApplyTexts()
    m.liveGuideTitle.text = "TV en vivo"
    if m.liveGuideMode = "allCountries"
        m.liveGuideSubtitle.text = "Elige un país para ver sus canales."
    else if m.liveGuideMode = "popular"
        m.liveGuideSubtitle.text = "Elige una opción para explorar TV en vivo."
    else if m.liveGuideMode = "allCategories"
        m.liveGuideSubtitle.text = "Elige una categoría original de las listas M3U."
    else
        m.liveGuideSubtitle.text = "Menú principal de TV."
    end if
end sub

sub LiveGuideClearFailure()
    if m.liveGuideLoadFailed <> true then return
    m.liveGuideLoadFailed = false
    LiveGuideApplyTexts()
end sub

sub ShowLivePopularTiles()
    m.liveActivePopularCategory = ""
    m.liveSearchProbeMode = false
    m.liveGuideMode = "popular"
    tiles = []
    categoryCatalog = [
        { id: "peliculas", name: "Películas", iconBucket: "cine" }
        { id: "series", name: "Series", iconBucket: "cine" }
        { id: "anime_animacion", name: "Anime/Animación", iconBucket: "cine" }
        { id: "deportes", name: "Deportes", iconBucket: "sports" }
        { id: "infantil", name: "Infantil", iconBucket: "kids" }
        { id: "documentales", name: "Documentales", iconBucket: "doc" }
        { id: "comedia", name: "Comedia y variedades", iconBucket: "otros" }
        { id: "noticias", name: "Noticias", iconBucket: "novedades" }
        { id: "musica", name: "Música", iconBucket: "otros" }
    ]
    for each category in categoryCatalog
        if not PraxiIsKids() or SafeStr(category.id) = "infantil"
            index = tiles.Count()
            iconBucket = SafeStr(category.iconBucket)
            tiles.Push({
                id: -5000 - index,
                columnId: -5000 - index,
                name: SafeStr(category.name),
                isPopularCategory: true,
                popularCategory: SafeStr(category.id),
                guideColor: LiveGuideCategoryColor(iconBucket, index),
                guideIcon: LiveGuideCategoryIcon(iconBucket)
            })
        end if
    end for
    if not PraxiIsKids()
        favoritesIndex = tiles.Count()
        tiles.Push({
            id: -5300,
            columnId: -5300,
            name: "Favoritos",
            isLiveFavoritesEntry: true,
            guideColor: LiveGuideCategoryColor("favoritos", favoritesIndex),
            guideIcon: LiveGuideCategoryIcon("favoritos")
        })
        searchIndex = tiles.Count()
        tiles.Push({
            id: -5100,
            columnId: -5100,
            name: "Búsqueda",
            isLiveSearchEntry: true,
            guideColor: LiveGuideCategoryColor("popular", searchIndex),
            guideIcon: LiveGuideCategoryIcon("popular")
        })
        allIndex = tiles.Count()
        tiles.Push({
            id: -5200,
            columnId: -5200,
            name: "Todos los canales",
            isAllChannelsEntry: true,
            guideColor: LiveGuideCategoryColor("paises", allIndex),
            guideIcon: LiveGuideCategoryIcon("paises")
        })
    end if
    m.liveGuideCategories = tiles
    m.liveGuideSelectedIndex = 0
    m.liveGuideLastCategoryIndex = 0
    m.categories = []
    m.catIdx = 0
    LiveGuideApplyTexts()
    m.liveGuideStatus.visible = false
    m.liveGuideGrid.visible = true
    RenderLiveGuideCategories()
    m.liveGuideGrid.SetFocus(true)
    StartLivePreviewForFocusedCategory()
end sub

sub ShowLiveAllCategoryTiles()
    m.liveActivePopularCategory = ""
    m.liveSearchProbeMode = false
    m.liveGuideMode = "allCategories"
    tiles = []
    sourceCategories = m.liveGuideCategoryData
    if sourceCategories = invalid then sourceCategories = []
    countryGroups = {}
    countryOrder = []
    for each country in LiveCountryCatalog()
        countryOrder.Push(country.code)
    end for
    normalTiles = []
    for each category in sourceCategories
        groupKey = LCase(SafeStr(category.id).Trim())
        countryCode = LCase(SafeStr(category.countryCode).Trim())
        if groupKey <> "" and countryCode = ""
            index = normalTiles.Count()
            normalTiles.Push({
                id: -6000 - index,
                columnId: -6000 - index,
                name: SafeStr(category.label),
                isAllChannelCategory: true,
                allChannelCategoryKey: groupKey,
                guideColor: LiveGuideCategoryColor("otros", index),
                guideIcon: ""
            })
        end if
    end for
    tiles.Push({
        id: -5900,
        columnId: -5900,
        name: "Países",
        isAllCountryEntry: true,
        allCountryOrder: countryOrder,
        allCountryGroups: countryGroups,
        guideColor: LiveGuideCategoryColor("paises", 0),
        guideIcon: ""
    })
    for each normalTile in normalTiles
        tiles.Push(normalTile)
    end for
    m.liveGuideCategories = tiles
    m.liveGuideSelectedIndex = 0
    m.categories = []
    m.catIdx = 0
    LiveGuideApplyTexts()
    m.liveGuideStatus.visible = false
    m.liveGuideGrid.visible = true
    RenderLiveGuideCategories()
    m.liveGuideGrid.SetFocus(true)
end sub

sub ShowLiveAllCountryTiles(parentTile as Object)
    if parentTile = invalid then return
    m.liveActivePopularCategory = ""
    m.liveSearchProbeMode = false
    m.liveGuideMode = "allCountries"
    tiles = []
    countryOrder = parentTile.allCountryOrder
    countryGroups = parentTile.allCountryGroups
    if countryOrder <> invalid
        for each countryCode in countryOrder
            index = tiles.Count()
            countryName = LiveCountryName(SafeStr(countryCode))
            if countryName <> ""
                groupKeys = countryGroups[SafeStr(countryCode)]
                tiles.Push({
                    id: -5800 - index,
                    columnId: -5800 - index,
                    name: countryName,
                    countryCode: SafeStr(countryCode),
                    allChannelCountryGroupKeys: groupKeys,
                    isAllCountryTile: true,
                    guideColor: LiveGuideCategoryColor("paises", index),
                    guideIcon: ""
                })
            end if
        end for
    end if
    m.liveGuideCategories = tiles
    m.liveGuideSelectedIndex = 0
    LiveGuideApplyTexts()
    m.liveGuideStatus.visible = false
    m.liveGuideGrid.visible = true
    RenderLiveGuideCategories()
    m.liveGuideGrid.SetFocus(true)
end sub

sub SelectLiveAllChannelCountry(tile as Object, idx as Integer)
    if tile = invalid then return
    countryCode = LCase(SafeStr(tile.countryCode).Trim())
    if not LiveCountryIsKnown(countryCode) then return
    RequestLiveSelection(countryCode, "country", idx)
end sub

sub SelectLiveAllChannelCategory(tile as Object, idx as Integer)
    if tile = invalid then return
    groupKey = LCase(SafeStr(tile.allChannelCategoryKey).Trim())
    if groupKey = "" then return
    cache = LiveSourceCacheGet("all")
    if cache = invalid then return
    m.liveSearchProbeMode = false
    m.liveActivePopularCategory = ""
    m.allPortalLiveChannels = cache.channels
    m.liveChannelsByCategory = cache.byCategory
    m.liveChannelsById = cache.byId
    m.categories = [{
        id: groupKey,
        label: SafeStr(tile.name),
        isLocalAllChannels: true,
        groupKey: groupKey
    }]
    m.catIdx = 0
    m.liveEntryTitle.text = "Cargando canales..."
    m.liveEntrySubtitle.text = "Estamos cargando el contenido, por favor espera."
    ShowLiveEntryOverlay()
    OpenLiveChannelList(SafeStr(tile.name), idx)
end sub

' Abre una tarjeta: si su fuente ya está en memoria se abre al instante; si no, se descarga primero.
sub RequestLiveSelection(sourceKey as String, kind as String, idx as Integer)
    if sourceKey = "" then return
    m.livePendingSource = sourceKey
    m.livePendingKind = kind
    m.livePendingIdx = idx
    m.liveGuideLoadFailed = false
    if kind = "popular"
        m.liveEntryTitle.text = "Buscando canales populares"
        m.liveEntrySubtitle.text = "Estamos cargando el contenido, por favor espera."
    else if kind = "allChannels"
        m.liveEntryTitle.text = "Cargando todos los canales"
        m.liveEntrySubtitle.text = "Estamos cargando el contenido, por favor espera."
    else if kind = "favorites"
        m.liveEntryTitle.text = "Cargando Favoritos de TV"
        m.liveEntrySubtitle.text = "Estamos cargando el contenido, por favor espera."
    else if kind = "liveSearch"
        m.liveEntryTitle.text = "Preparando la búsqueda"
        m.liveEntrySubtitle.text = "Estamos cargando el contenido, por favor espera."
    else
        m.liveEntryTitle.text = "Cargando canales..."
        m.liveEntrySubtitle.text = "Estamos cargando el contenido, por favor espera."
    end if
    ' Mostrarlo en cada entrada, también cuando la fuente ya está en caché.
    ShowLiveEntryOverlay()
    if LiveSourceCacheFresh(sourceKey)
        OpenLivePendingSelection()
        return
    end if
    StartLiveLocalTask(sourceKey)
end sub

' Activa la fuente pendiente y abre su lista; cada país usa su M3U exclusiva.
sub OpenLivePendingSelection()
    ' Las listas mantienen el aviso hasta el primer lote validado; los menús lo retiran al quedar listos.
    ' Solo la búsqueda usa el modo de búsqueda; cualquier otra apertura lo desactiva.
    if m.livePendingKind <> "liveSearch" then m.liveSearchProbeMode = false
    cache = m.liveSourceCache[m.livePendingSource]
    if cache = invalid
        HideLiveEntryOverlay("fuente")
        return
    end if
    m.allPortalLiveChannels = cache.channels
    m.liveChannelsByCategory = cache.byCategory
    m.liveChannelsById = cache.byId
    m.liveLocalLoaded = true
    idx = m.livePendingIdx
    if m.livePendingKind = "popular"
        HideLiveEntryOverlay("categorias listas")
        m.categories = []
        m.catIdx = 0
        ShowLivePopularTiles()
        return
    else if m.livePendingKind = "popularCategory"
        categoryId = LCase(SafeStr(m.livePendingPopularCategory))
        channels = cache.byCategory[categoryId]
        if channels = invalid then channels = []
        m.liveSearchProbeMode = false
        m.liveActivePopularCategory = categoryId
        m.allPortalLiveChannels = channels
        m.categories = []
        m.catIdx = 0
        title = categoryId
        for each tile in m.liveGuideCategories
            if tile.isPopularCategory = true and LCase(SafeStr(tile.popularCategory)) = categoryId
                title = SafeStr(tile.name)
                exit for
            end if
        end for
        OpenLiveChannelList(title, idx)
        return
    else if m.livePendingKind = "allChannels"
        HideLiveEntryOverlay("categorias listas")
        m.liveGuideCategoryData = cache.categories
        ShowLiveAllCategoryTiles()
        return
    else if m.livePendingKind = "country"
        m.liveSearchProbeMode = false
        m.liveActivePopularCategory = ""
        m.categories = []
        m.catIdx = 0
        OpenLiveChannelList(LiveCountryName(m.livePendingSource), idx)
        return
    else if m.livePendingKind = "favorites"
        OpenLiveFavoritesList(idx, cache)
        return
    else if m.livePendingKind = "liveSearch"
        m.liveSearchProbeMode = true
        m.liveActivePopularCategory = ""
        m.categories = []
        m.catIdx = 0
        OpenLiveChannelList("Resultados: " + SafeStr(m.lastLiveSearch), idx)
        return
    else
        return
    end if
    OpenLiveChannelList(title, idx)
end sub

' Guarda los catálogos generales y conserva una caché independiente por cada país.
sub LiveGuideStoreSource(sourceKey as String, result as Object)
    if sourceKey = "" then return
    if m.liveSourceCache = invalid then m.liveSourceCache = {}
    toDelete = []
    for each key in m.liveSourceCache
        if key <> "spa" and key <> "popular" and key <> "all" and not LiveCountryIsKnown(key) and key <> sourceKey then toDelete.Push(key)
    end for
    for each key in toDelete
        m.liveSourceCache.Delete(key)
    end for
    byCategory = {}
    byId = {}
    if result.channelIndexes <> invalid
        if result.channelIndexes.byCategory <> invalid then byCategory = result.channelIndexes.byCategory
        if result.channelIndexes.byId <> invalid then byId = result.channelIndexes.byId
    end if
    channels = result.channels
    if channels = invalid then channels = []
    categories = result.categories
    if categories = invalid then categories = []
    m.liveSourceCache[sourceKey] = { channels: channels, byCategory: byCategory, byId: byId, categories: categories, fetchedAt: CreateObject("roDateTime").AsSeconds() }
    if sourceKey = "spa" or sourceKey = "all" then m.liveGuideCategoryData = categories
end sub

' Caché de fuentes en memoria: vale 6 horas mientras la app esté abierta.
function LiveSourceCacheFresh(sourceKey as String) as Boolean
    return LiveSourceCacheGet(sourceKey) <> invalid
end function

function LiveSourceCacheGet(sourceKey as String) as Object
    if m.liveSourceCache = invalid or not m.liveSourceCache.DoesExist(sourceKey) then return invalid
    entry = m.liveSourceCache[sourceKey]
    if entry = invalid or entry.fetchedAt = invalid then return invalid
    if CreateObject("roDateTime").AsSeconds() - entry.fetchedAt < 21600 then return entry
    return invalid
end function

' Fallo al cargar una tarjeta: el mosaico queda visible y OK reintenta la misma tarjeta.
sub ShowLiveSourceFailed(reason as String)
    HideLiveEntryOverlay(reason)
    m.liveGuideLoadFailed = true
    m.liveGuideStatus.visible = false
    m.liveGuideSubtitle.text = "No se pudo cargar esta sección. OK: Reintentar"
    m.liveGuideGrid.visible = true
    m.liveGuideGrid.SetFocus(true)
    PraxiProviderLog("TV", "TV FUENTE: fallo, motivo=" + reason)
end sub

' Abre la lista de canales de la tarjeta elegida (la fuente ya está cargada).
sub OpenLiveChannelList(title as String, idx as Integer)
    preservePreview = (m.livePreviewHandoff = true and m.player <> invalid and m.player.visible = true)
    m.livePreviewHandoff = false
    if preservePreview
        m.livePreviewPreserveOnProbe = true
        m.livePreviewAwaitingList = true
        m.livePreviewActive = false
        m.liveAutoplayPending = false
        m.player.displayMode = "embedded"
    end if
    m.liveGuideContentNode = CreateObject("roSGNode", "ContentNode")
    m.liveGuideLoadMoreNode = invalid
    if m.liveGuideContentNode = invalid
        m.liveGuideStatus.text = "No se pudo preparar la parrilla de canales."
        m.liveGuideStatus.visible = true
        return
    end if
    m.liveGuideChannelKeys = {}
    m.liveGuideSelectedIndex = idx
    m.liveCatCursor = idx
    m.savedLiveCatIdx = idx
    m.liveGuideGenreSelected = true
    m.region = "liveList"
    m.liveGuideRoot.visible = false
    m.gridArea.visible = false
    m.liveGuideBackHint.visible = false
    m.items = []
    m.gridIdx = 0
    m.rowOffset = 0
    m.gridState = "loading"
    m.liveListGroup = invalid
    m.liveLoadingTileNode = invalid
    m.liveGuideListFocusPending = true
    if m.liveTvScreen <> invalid
        m.liveTvScreen.content = m.liveGuideContentNode
        m.liveTvScreen.selectedIndex = 0
        if not preservePreview
            m.liveTvScreen.channelName = ""
            m.liveTvScreen.statusText = ""
            m.liveTvScreen.isFullscreen = false
        else
            m.liveTvScreen.channelName = SafeStr(m.player.channelName)
            m.liveTvScreen.playerState = SafeStr(m.player.state)
            m.liveTvScreen.statusText = ""
        end if
        m.liveTvScreen.favoritesMode = (m.liveFavoritesMode = true)
        if m.liveFavoritesEditorOverlay = invalid then m.liveFavoritesEditorOverlay = m.liveTvScreen.FindNode("favoritesEditorOverlay")
        if m.liveFavoritesEditorList = invalid then m.liveFavoritesEditorList = m.liveTvScreen.FindNode("favoritesEditorList")
        helpText = ""
        if m.liveFavoritesMode = true
            helpText = "Se muestran los canales disponibles en este momento."
        else if SafeStr(m.liveActivePopularCategory) <> ""
            helpText = "Canales populares de esta categoría. Consulta más en TV en vivo → Todos los canales."
        end if
        m.liveTvScreen.helpText = helpText
        m.liveTvScreen.visible = true
        ' Con el aviso de una lista fija visible, la lista queda oculta hasta que el aviso se quite.
        if m.liveEntryOverlay <> invalid and m.liveEntryOverlay.visible = true then m.liveTvScreen.visible = false
    end if
    m.liveTuneTitle.text = "Sintonizando " + title + "..."
    m.liveTuneSubtitle.text = "Estamos cargando el contenido, por favor espera."
    m.liveTuneOverlay.visible = false
    RenderHeader()
    StartLiveChannelProbe(false)
end sub

function TvGuideContext() as Boolean
    if m.liveGuideActive <> true then return false
    if m.liveGuideGenreSelected <> true then return false
    if m.liveTvScreen = invalid then return false
    return true
end function

sub TvFocusList()
    m.region = "liveList"
    if m.liveTvScreen = invalid then return
    m.liveTvScreen.focusTarget = "list"
    listNode = m.liveTvScreen.FindNode("channelList")
    if listNode <> invalid then listNode.SetFocus(true)
end sub

sub TvFocusVideo()
    m.region = "liveVideo"
    if m.liveTvScreen = invalid then return
    m.liveTvScreen.focusTarget = "video"
    videoContainer = m.liveTvScreen.FindNode("videoContainer")
    if videoContainer <> invalid then videoContainer.SetFocus(true)
end sub

sub TvAfterPlayerClosed()
    m.liveFullscreen = false
    m.content.visible = false

    msg = SafeStr(m.tvStatusMessage)
    m.tvStatusMessage = ""
    if m.liveTvScreen <> invalid
        ' ResetLiveTvState borra el contenido al ocultar la pantalla; se restaura la lista guardada.
        if m.liveGuideContentNode <> invalid
            m.liveTvScreen.content = m.liveGuideContentNode
            if m.gridIdx >= 0 and m.gridIdx < m.liveGuideContentNode.GetChildCount()
                selectedIndex = m.gridIdx
                if m.liveFavoritesMode = true and m.liveFavoritesHeaderIndex >= 0 and m.gridIdx >= m.liveFavoritesHeaderIndex
                    selectedIndex = m.gridIdx + 1
                end if
                m.liveTvScreen.selectedIndex = selectedIndex
            end if
        end if
        m.liveTvScreen.visible = true
        m.liveTvScreen.isFullscreen = false
        m.liveTvScreen.playerState = "stopped"
        m.liveTvScreen.statusText = msg
    end if
    TvFocusList()
end sub

sub ReturnToLiveGuide()
    if m.player.visible and not m.liveFullscreen then ClosePlayer()
    if m.liveTvScreen <> invalid then m.liveTvScreen.visible = false
    StopLivePreview()
    StopLiveChannelProbe()
    m.liveFavoritesMode = false
    if m.liveTvScreen <> invalid
        m.liveTvScreen.favoritesMode = false
        m.liveTvScreen.helpText = ""
    end if
    if m.liveGuideMode = "popular"
        cache = invalid
        cache = LiveSourceCacheGet("popular")
        if cache <> invalid
            m.allPortalLiveChannels = cache.channels
            m.liveChannelsByCategory = cache.byCategory
            m.liveChannelsById = cache.byId
        end if
        m.categories = []
        m.catIdx = 0
    end if
    m.liveSearchProbeMode = false
    m.liveGuideGenreSelected = false
    m.region = "guide"
    m.items = []
    m.gridState = "ready"
    m.gridArea.visible = false
    m.liveGuideRoot.visible = true
    m.liveGuideGrid.visible = true
    m.liveGuideBackHint.visible = false
    m.liveGuideStatus.visible = false
    RenderHeader()
    LiveGuideApplyTexts()
    RenderLiveGuideCategories()
    m.liveGuideGrid.SetFocus(true)
end sub

sub CancelLiveGuideLocalTask()
    StopLiveLocalWatchdog()
    if m.liveLocalTask <> invalid
        m.liveGuideCancelledTask = m.liveLocalTask
        m.liveLocalTask.cancelRequested = true
        m.liveLocalTask.control = "STOP"
        m.liveLocalTask = invalid
    end if
end sub

sub ExitLiveGuideToMenu()
    m.liveFavoritesMode = false
    if m.liveTvScreen <> invalid
        m.liveTvScreen.favoritesMode = false
        m.liveTvScreen.helpText = ""
    end if
    StopLivePreview()
    StopLiveChannelProbe()
    CancelLiveGuideLocalTask()
    HideLiveEntryOverlay("back")
    m.liveGuideActive = false
    m.liveGuideGenreSelected = false
    if m.liveGuideRoot <> invalid then m.liveGuideRoot.visible = false
    if m.liveTuneOverlay <> invalid then m.liveTuneOverlay.visible = false
    if m.liveLoadingCard <> invalid then m.liveLoadingCard.visible = false
    if m.liveGuideBackHint <> invalid then m.liveGuideBackHint.visible = false
    m.gridArea.visible = true
    m.catRow.visible = true
    m.items = []
    m.categories = []
    m.gridState = "empty"
    m.region = "nav"
    m.pendingEnter = false
    m.navCursor = m.navIdx
    m.menuVisible = false
    if m.menu <> invalid then m.menu.visible = false
    ResetLiveScreenForMenu()
    SyncMenuVisibility()
    if m.menuHintLabel <> invalid then m.menuHintLabel.visible = true
end sub

sub AppendLiveGuideContentNode(channel as Object)
    if m.liveGuideContentNode = invalid or channel = invalid then return
    node = CreateObject("roSGNode", "ContentNode")
    if node = invalid then return
    node.title = SafeStr(channel.name)
    node.hdPosterUrl = FirstImageUrl(channel)
    node.shortDescriptionLine1 = "EN VIVO"
    LiveGuideQueueNode(node)
end sub


function LiveChannelsForCurrentCategory() as Object
    out = []
    if m.allPortalLiveChannels = invalid then return out
    if m.liveSearchProbeMode
        q = LCase(SafeStr(m.lastLiveSearch).Trim())
        if q = "" then return out
        for each ch in m.allPortalLiveChannels
            if not IsLocked(ch) and Instr(1, LCase(SafeStr(ch.name)), q) > 0 then out.Push(ch)
        end for
        return out
    end if
    if m.categories.Count() = 0 or m.catIdx < 0 or m.catIdx >= m.categories.Count()
        return m.allPortalLiveChannels
    end if
    cat = m.categories[m.catIdx]
    if cat.isLocalAllChannels = true
        groupKey = LCase(SafeStr(cat.groupKey))
        if m.liveChannelsByCategory <> invalid
            indexedChannels = m.liveChannelsByCategory[groupKey]
            if indexedChannels <> invalid then return indexedChannels
        end if
        for each ch in m.allPortalLiveChannels
            if not IsLocked(ch) and LCase(SafeStr(ch.categoryName)) = groupKey then out.Push(ch)
        end for
        return out
    end if
    if cat.isLiveSearchCat = true
        q = LCase(SafeStr(m.lastLiveSearch).Trim())
        if q = "" then return out
        for each ch in m.allPortalLiveChannels
            if not IsLocked(ch) and Instr(1, LCase(SafeStr(ch.name)), q) > 0 then out.Push(ch)
        end for
        return out
    end if
    return m.allPortalLiveChannels
end function

sub RenderLiveProbeLoadingCard()
    if m.liveGuideActive = true
        if TvGuideContext() then
            if m.liveLoadingCard <> invalid then m.liveLoadingCard.visible = false
            return
        end if
        if m.liveLoadingCard <> invalid
            m.liveLoadingCard.translation = [650, 360]
            m.liveLoadingLabel.text = "Buscando canales disponibles..."
            m.liveLoadingCard.visible = true
            m.liveLoadingSpinner.control = "start"
        end if
        return
    end if
    tile = m.gridArea.CreateChild("Group")
    tile.translation = [600, 340]
    bg = tile.CreateChild("Rectangle")
    bg.width = 720 : bg.height = 220
    bg.color = "0x0D242AFF"
    edge = tile.CreateChild("Rectangle")
    edge.width = 720 : edge.height = 4
    edge.color = "0x7FD1C7FF"
    spinner = tile.CreateChild("BusySpinner")
    spinner.translation = [60, 58]
    spinner.width = 96 : spinner.height = 96
    spinner.poster.blendColor = "0x7FD1C7FF"
    spinner.spinInterval = 1.1
    spinner.control = "start"
    label = tile.CreateChild("Label")
    label.text = "Buscando canales disponibles..."
    label.font = ThemeFont(32, true)
    label.color = "0xF8F5EEFF"
    label.translation = [190, 70]
    label.width = 490 : label.height = 80
    label.vertAlign = "center"
end sub

sub RemoveLiveLoadingTile()
    if m.liveGuideActive = true
        if m.liveGuideLoadMoreNode <> invalid then LiveGuideRemoveLoadMoreNode()
        if m.liveLoadingCard <> invalid
            if m.liveLoadingCard.hasFocus() and m.items.Count() > 0
                m.gridIdx = m.items.Count() - 1
                if m.gridArea <> invalid then m.gridArea.SetFocus(true)
            end if
            m.liveLoadingCard.visible = false
        end if
        if m.liveLoadingSpinner <> invalid then m.liveLoadingSpinner.control = "stop"
        m.liveLoadingTileNode = invalid
        return
    end if
    if m.liveLoadingTileNode = invalid or m.liveListGroup = invalid
        m.liveLoadingTileNode = invalid
        return
    end if
    parent = m.liveListGroup
    for i = 0 to parent.GetChildCount() - 1
        child = parent.GetChild(i)
        if child <> invalid
            if child.isSameNode(m.liveLoadingTileNode)
                parent.RemoveChildIndex(i)
                exit for
            end if
        end if
    end for
    m.liveLoadingTileNode = invalid
end sub

sub AddLiveLoadingTile()
    if m.liveGuideActive = true
        if TvGuideContext() then return
        if m.liveLoadingCard = invalid then return
        if not LiveProbeHasLoadMore()
            m.liveLoadingCard.visible = false
            if m.liveLoadingSpinner <> invalid then m.liveLoadingSpinner.control = "stop"
            return
        end if
        idxGuide = m.items.Count()
        if idxGuide < m.rowOffset or idxGuide >= m.rowOffset + 9
            m.liveLoadingCard.visible = false
            return
        end if
        colGuide = idxGuide mod 3
        rowGuide = Int((idxGuide - m.rowOffset) / 3)
        m.liveLoadingCard.translation = [80 + colGuide * 596, 220 + rowGuide * 260]
        m.liveLoadingLabel.text = "Cargar más..."
        m.liveLoadingCard.visible = true
        if m.liveLoadingSpinner <> invalid then m.liveLoadingSpinner.control = "stop"
        return
    end if
    if m.liveListGroup = invalid or not LiveProbeHasLoadMore() then return
    if m.liveLoadingTileNode <> invalid then return
    first = m.rowOffset
    idx = m.items.Count()
    if idx < first or idx >= first + 9 then return
    tile = m.liveListGroup.CreateChild("Group")
    tile.id = "liveLoadingTile"
    tile.translation = [(idx mod 3) * 596, Int((idx - first) / 3) * 228]
    m.liveLoadingTileNode = tile
    focused = (m.region = "grid" and m.gridIdx = idx)
    bg = tile.CreateChild("Rectangle")
    bg.width = 564 : bg.height = 200
    bg.color = Tern(focused, "0x173F42FF", "0x0D242AFF")
    edge = tile.CreateChild("Rectangle")
    edge.width = 564 : edge.height = 3
    edge.color = "0x7FD1C7FF"
    if focused
        focusBar = tile.CreateChild("Rectangle")
        focusBar.width = 6 : focusBar.height = 200
        focusBar.color = "0x7FD1C7FF"
    end if
    label = tile.CreateChild("Label")
    label.text = "Cargar más..."
    label.font = ThemeFont(32, true)
    label.color = "0xF8F5EEFF"
    label.translation = [24, 70]
    label.width = 516 : label.height = 60
    label.horizAlign = "center" : label.vertAlign = "center"
end sub

sub AppendLiveChannelRow(list as Object, channel as Object, index as Integer, y as Integer)
    if m.liveGuideActive = true
        AppendLiveGuideChannelCard(list, channel, index, y)
        return
    end if
    card = list.CreateChild("Group")
    card.translation = [(index mod 3) * 596, y]
    playing = (m.player.visible and SafeStr(m.player.channelCode) <> "" and SafeStr(channel.channelCode) = SafeStr(m.player.channelCode))
    focused = (m.region = "grid" and index = m.gridIdx)
    bg = card.CreateChild("Rectangle")
    bg.width = 564 : bg.height = 200
    bg.color = Tern(focused, "0x173F42FF", "0x0D242AFF")
    edge = card.CreateChild("Rectangle")
    edge.width = 564 : edge.height = 3
    edge.color = Tern(focused, "0x7FD1C7FF", Tern(playing, "0xA3CFA6FF", "0x1D4E52FF"))
    if focused
        focusBar = card.CreateChild("Rectangle")
        focusBar.width = 6 : focusBar.height = 200
        focusBar.color = "0x7FD1C7FF"
    end if
    logoPanel = card.CreateChild("Rectangle")
    logoPanel.width = 168 : logoPanel.height = 200
    logoPanel.color = "0x0D242AFF"
    logo = card.CreateChild("Poster")
    logo.uri = FirstImageUrl(channel)
    logo.width = 144 : logo.height = 150
    logo.translation = [12, 25]
    logo.loadDisplayMode = "scaleToFit"
    if SafeStr(FirstImageUrl(channel)) = ""
        monogram = card.CreateChild("Label")
        monogram.text = UCase(Left(SafeStr(channel.name), 1))
        monogram.font = ThemeFont(44, true)
        monogram.color = "0x7FD1C7FF"
        monogram.translation = [12, 0]
        monogram.width = 144 : monogram.height = 200
        monogram.horizAlign = "center" : monogram.vertAlign = "center"
    end if
    number = card.CreateChild("Label")
    number.text = (index + 1).ToStr()
    number.font = ThemeFont(22, true)
    number.color = "0xCFE3DFFF"
    number.translation = [188, 16]
    number.width = 50 : number.height = 30
    name = card.CreateChild("Label")
    name.text = SafeStr(channel.name)
    name.font = ThemeFont(34, true)
    name.color = "0xF8F5EEFF"
    name.translation = [188, 52]
    name.width = 348 : name.height = 54
    name.ellipsisText = "..."
    category = SafeStr(channel.groupTitle)
    if category = "" then category = SafeStr(channel.group)
    if category = "" then category = "Televisión en vivo"
    meta = card.CreateChild("Label")
    meta.text = category
    meta.font = ThemeFont(26, false)
    meta.color = "0xCFE3DFFF"
    meta.translation = [188, 110]
    meta.width = 348 : meta.height = 38
    meta.ellipsisText = "..."
    pill = card.CreateChild("Rectangle")
    pill.translation = [188, 158]
    pill.width = 112 : pill.height = 30
    pill.color = Tern(playing, "0x1D4E52FF", "0x1D4E52FF")
    live = card.CreateChild("Label")
    live.text = Tern(playing, "EN VIVO", "TV EN VIVO")
    live.font = ThemeFont(22, true)
    live.color = Tern(playing, "0xA3CFA6FF", "0x7FD1C7FF")
    live.translation = [188, 158]
    live.width = 112 : live.height = 30
    live.horizAlign = "center" : live.vertAlign = "center"
    if focused
        m.liveCardNodes[index.ToStr()] = card
    end if
end sub

sub StopLivePreview()
    if m.livePreviewPreserveOnProbe = true
        m.livePreviewPreserveOnProbe = false
        m.livePreviewActive = false
        m.livePreviewStartPending = false
        return
    end if
    isPreview = (m.livePreviewActive = true or m.livePreviewStartPending = true)
    if m.player <> invalid and SafeStr(m.player.displayMode) = "preview" then isPreview = true
    if isPreview and m.player <> invalid
        m.player.control = "stop"
        m.player.visible = false
        m.player.displayMode = "embedded"
    end if
    m.livePreviewActive = false
    m.livePreviewStartPending = false
    if m.livePreviewKeepCandidates = true then return
    m.livePreviewChannelKey = ""
    m.livePreviewItem = invalid
    m.livePreviewCandidateIndexes = []
    m.livePreviewNextCandidate = 0
    m.livePreviewCategoryId = ""
end sub

sub StartLivePreviewForFocusedCategory()
    if m.liveGuideActive <> true or m.liveGuideMode <> "popular" then return
    if m.liveGuideCategories = invalid then return
    if m.liveGuideSelectedIndex < 0 then return
    categoryIndex = m.liveGuideLastCategoryIndex
    if categoryIndex < 0 or categoryIndex >= m.liveGuideCategories.Count() then return
    category = m.liveGuideCategories[categoryIndex]
    if category.isPopularCategory <> true then return
    categoryId = LCase(SafeStr(category.popularCategory))
    if m.livePreviewActive = true and m.livePreviewCategoryId = categoryId then return
    channels = invalid
    if m.liveChannelsByCategory <> invalid then channels = m.liveChannelsByCategory[categoryId]
    if channels = invalid or channels.Count() = 0
        LiveRingPreviewFailed(categoryId)
        return
    end if
    if not EnsurePlayer() then return
    StopLivePreview()
    m.liveGuidePreviewFailedId = ""
    m.liveActivePopularCategory = categoryId
    m.items = channels
    m.categories = []
    m.catIdx = 0
    m.player.previewCategory = SafeStr(category.name)
    m.livePreviewCategoryId = categoryId
    m.livePreviewCandidateIndexes = []
    m.livePreviewNextCandidate = 0
    ' channels ya llega ordenado por el catálogo editorial; se conserva ese orden y se incluyen los canales de relleno al final.
    for i = 0 to channels.Count() - 1
        candidate = channels[i]
        if candidate <> invalid and not IsLocked(candidate) and not PraxiLiveChannelExcluded(SafeStr(candidate.name), "", "")
            key = LiveProbeKeyOf(candidate)
            url = LiveProbeUrlOf(candidate)
            if key <> "" and url <> "" and not LiveNoResponseIsRegistered(candidate)
                cached = invalid
                if m.liveProbeResultCache <> invalid then cached = m.liveProbeResultCache[key]
                knownUnavailable = false
                if cached <> invalid and LiveProbeCacheMatches(candidate, cached)
                    knownUnavailable = (cached.show <> true)
                end if
                if not knownUnavailable then m.livePreviewCandidateIndexes.Push(i)
            end if
        end if
    end for
    LivePreviewPlayNextCandidate()
end sub

sub LivePreviewPlayNextCandidate()
    if m.livePreviewCategoryId = "" or m.livePreviewCandidateIndexes = invalid then return
    while m.livePreviewNextCandidate < m.livePreviewCandidateIndexes.Count()
        idx = m.livePreviewCandidateIndexes[m.livePreviewNextCandidate]
        m.livePreviewNextCandidate = m.livePreviewNextCandidate + 1
        if idx >= 0 and idx < m.items.Count()
            candidate = m.items[idx]
            if candidate <> invalid
                key = LiveProbeKeyOf(candidate)
                if key <> "" and LiveProbeUrlOf(candidate) <> ""
                    m.livePreviewKeepCandidates = true
                    m.livePreviewStartPending = true
                    PraxiMemLog("vista previa: intento " + m.livePreviewNextCandidate.ToStr() + "/" + m.livePreviewCandidateIndexes.Count().ToStr() + " · canal " + idx.ToStr())
                    PlayLiveItem(idx, false)
                    m.livePreviewKeepCandidates = false
                    if m.livePreviewActive = true
                        PraxiProviderLog("TV", "VISTA PREVIA: intento " + m.livePreviewNextCandidate.ToStr() + "/" + m.livePreviewCandidateIndexes.Count().ToStr() + " · esperando playing")
                        return
                    end if
                end if
            end if
        end if
    end while
    categoryId = m.livePreviewCategoryId
    LiveRingPreviewFailed(categoryId)
end sub

sub AppendLiveGuideChannelCard(list as Object, channel as Object, index as Integer, y as Integer)
    cardW = 564
    cardH = 230
    card = list.CreateChild("Group")
    card.translation = [(index mod 3) * 596, y]
    focused = (m.region = "grid" and index = m.gridIdx)
    card.scaleRotateCenter = [cardW / 2, cardH / 2]
    card.scale = Tern(focused, [1.035, 1.035], [1.0, 1.0])
    bg = card.CreateChild("Rectangle")
    bg.width = cardW : bg.height = cardH
    bg.color = Tern(focused, "0x14263FFF", "0x0E1B30FF")
    ApplyLiveGuideRoundedEffect(bg, Tern(focused, 3, 1), Tern(focused, "0x35D5DEFF", "0x1E3352FF"))
    if focused or m.liveGuideEffectsSupported <> true
        edgeColor = Tern(focused, "0x35D5DEFF", "0x1E3352FF")
        edgeSize = Tern(focused, 3, 1)
        for edgeIndex = 0 to 3
            edge = card.CreateChild("Rectangle")
            edge.color = edgeColor
            if edgeIndex = 0
                edge.width = cardW : edge.height = edgeSize
            else if edgeIndex = 1
                edge.translation = [0, cardH - edgeSize]
                edge.width = cardW : edge.height = edgeSize
            else if edgeIndex = 2
                edge.width = edgeSize : edge.height = cardH
            else
                edge.translation = [cardW - edgeSize, 0]
                edge.width = edgeSize : edge.height = cardH
            end if
        end for
    end if
    panel = card.CreateChild("Rectangle")
    panel.translation = [12, 10]
    panel.width = 540 : panel.height = 142
    panel.color = "0x0A1424FF"
    logoUrl = FirstImageUrl(channel)
    if logoUrl <> ""
        logo = card.CreateChild("Poster")
        logo.uri = logoUrl
        logo.width = 500 : logo.height = 126
        logo.translation = [32, 18]
        logo.loadDisplayMode = "scaleToFit"
    else
        monogram = card.CreateChild("Label")
        monogram.text = UCase(Left(SafeStr(channel.name), 2))
        monogram.font = ThemeFont(44, true)
        monogram.color = "0xF2F7FFFF"
        monogram.translation = [20, 18]
        monogram.width = 524 : monogram.height = 126
        monogram.horizAlign = "center" : monogram.vertAlign = "center"
    end if
    liveDot = card.CreateChild("Poster")
    liveDot.uri = "pkg:/images/ui/circle.png"
    liveDot.translation = [440, 18]
    liveDot.width = 12 : liveDot.height = 12
    liveDot.blendColor = "0x22C55EFF"
    liveLabel = card.CreateChild("Label")
    liveLabel.text = "EN VIVO"
    liveLabel.font = ThemeFont(17, true)
    liveLabel.color = "0x22C55EFF"
    liveLabel.translation = [458, 8]
    liveLabel.width = 86 : liveLabel.height = 32
    liveLabel.horizAlign = "center" : liveLabel.vertAlign = "center"
    name = card.CreateChild("Label")
    name.text = SafeStr(channel.name)
    name.font = ThemeFont(30, true)
    name.color = "0xF2F7FFFF"
    name.translation = [18, 158]
    name.width = 528 : name.height = 64
    name.horizAlign = "center" : name.vertAlign = "center"
    name.wrap = true
    name.maxLines = 2
    name.ellipsisText = "..."
    if focused
        m.liveCardNodes[index.ToStr()] = card
    end if
end sub

sub AppendLiveProbeChannelToList(channel as Object, key as String)
    if channel = invalid or key = "" then return
    if m.liveProbeLoadedKeys = invalid then m.liveProbeLoadedKeys = {}
    if m.liveProbeLoadedKeys[key] = true then return
    oldCount = m.items.Count()
    m.liveProbeLoadedKeys[key] = true
    m.items.Push(channel)
    newIndex = m.items.Count() - 1
    if m.liveGuideActive = true
        if m.liveGuideChannelKeys = invalid then m.liveGuideChannelKeys = {}
        m.liveGuideChannelKeys[key] = true
        AppendLiveGuideContentNode(channel)
        if m.livePreviewAwaitingList = true and key = SafeStr(m.livePreviewChannelKey)
            if m.liveTvScreen <> invalid then m.liveTvScreen.selectedIndex = newIndex
            m.livePreviewAwaitingList = false
        end if
        if m.items.Count() > 0 then m.gridState = "ready"
    else
        if oldCount = 0
            m.gridState = "ready"
            m.gridIdx = 0
            m.rowOffset = 0
        else if m.liveListGroup <> invalid and newIndex >= m.rowOffset and newIndex < m.rowOffset + 9
            AppendLiveChannelRow(m.liveListGroup, channel, newIndex, Int((newIndex - m.rowOffset) / 3) * 228)
        end if
    end if
end sub

function LiveProbeHasMore() as Boolean
    if m.liveProbeQueue = invalid then return false
    return m.liveProbeNext < m.liveProbeQueue.Count()
end function

' «Cargar más...» aparece solo con el lote terminado y candidatos sin comprobar.
function LiveProbeHasLoadMore() as Boolean
    if m.liveFullscreen = true then return false
    if m.liveProbeBatchActive = true then return false
    if m.liveFavoritesMode = true
        return (m.liveFavoritesPageEnd < m.liveFavoritesRecords.Count())
    end if
    if m.liveSearchProbeMode = true then return LiveProbeHasMore()
    if m.liveGuideActive = true and m.liveGuideMode <> "allCategories" and m.liveGuideMode <> "allCountries" then return false
    return LiveProbeHasMore()
end function

function LiveGuideTailActive() as Boolean
    return m.liveGuideLoadMoreNode <> invalid
end function

function LiveProbeKeyOf(channel as Object) as String
    key = LiveStableId(channel)
    if key = "" then key = SafeStr(channel.id)
    if key = "" then key = SafeStr(channel.channelCode)
    return key
end function

function LiveProbeUrlOf(channel as Object) as String
    if channel.candidateUrls <> invalid and channel.candidateUrls.Count() > 0 then return SafeStr(channel.candidateUrls[0])
    return SafeStr(channel.url)
end function

' Comprueba todas las URLs HTTP/HTTPS; los manifiestos HLS permiten además filtrar códecs declarados.
function LiveProbeNeedsCheck(url as String) as Boolean
    low = LCase(url.Trim())
    return Left(low, 7) = "http://" or Left(low, 8) = "https://"
end function

function BuildLiveProbeCandidates() as Object
    out=[]
    m.liveProbePrevalidated = {}
    if m.liveFavoritesMode=true
        if m.liveFavoritesCurrentPageMatches<>invalid then return m.liveFavoritesCurrentPageMatches
        return out
    end if
    sourceChannels=LiveChannelsForCurrentCategory()
    if sourceChannels=invalid then return out
    useCache=LiveFixedListActive()
    if m.liveProbeSkippedRegistry = invalid then m.liveProbeSkippedRegistry=0
    for each channel in sourceChannels
        if channel<>invalid and not IsLocked(channel) and not PraxiLiveChannelExcluded(SafeStr(channel.name),"","")
            key=LiveProbeKeyOf(channel)
            if key<>"" and m.liveProbeLoadedKeys[key]<>true
                if useCache and LiveNoResponseIsRegistered(channel)
                    m.liveProbeSkippedRegistry=m.liveProbeSkippedRegistry+1
                    m.liveProbeLoadedKeys[key]=true
                else
                    cached=invalid
                    if useCache and m.liveProbeResultCache<>invalid then cached=m.liveProbeResultCache[key]
                    if cached<>invalid and LiveProbeCacheMatches(channel,cached)
                        LiveProbeApplySessionCache(channel,cached)
                        if cached.show=true
                            m.liveProbePrevalidated[key] = true
                            out.Push(channel)
                        else
                            m.liveProbeLoadedKeys[key]=true
                        end if
                    else
                        if cached<>invalid then m.liveProbeResultCache.Delete(key)
                        out.Push(channel)
                    end if
                end if
            end if
        end if
    end for
    ' Los candidatos con caché válida permanecen en la misma cola que los nuevos; el resultado se presenta por orden editorial.
    return out
end function

sub LiveProbeStartLoad()
    if m.liveProbeLoadSeq = invalid then m.liveProbeLoadSeq = 0
    m.liveProbeLoadSeq = m.liveProbeLoadSeq + 1
    m.liveProbeLoadTag = LiveNoResponseNowText() + "-" + m.liveProbeLoadSeq.ToStr()
    m.liveProbeSkippedRegistry = 0
    m.liveUserMoved = false
    fixedList = (LiveFixedListActive() and m.liveFavoritesMode <> true)
    m.liveAutoplayPending = fixedList
    if m.liveTvScreen <> invalid then m.liveTvScreen.stopAtTop = fixedList
end sub

' Primera reproducción de una lista fija: al retirar el aviso, en pantalla dividida y sin que el usuario haya movido el foco.
sub LiveFixedAutoplayCheck()
    if m.livePreviewActive = true or m.livePreviewAwaitingList = true then return
    if m.liveAutoplayPending <> true then return
    if m.liveProbeShownTotal < LiveFixedFirstMilestone() and LiveProbeHasMore() then return
    m.liveAutoplayPending = false
    if m.liveUserMoved = true or m.liveFullscreen = true then return
    if m.items = invalid or m.items.Count() = 0 then return
    if m.liveTvScreen <> invalid and m.liveTvScreen.selectedIndex <> 0 then return
    PlayLiveItem(0, false)
end sub

' Fila final de la guía según el estado del lote y de la lista.
sub UpdateLiveLoadMoreControl()
    if m.liveProbeBatchActive = true then return
    if m.liveFavoritesMode = true
        if m.liveFavoritesRecords <> invalid and m.liveFavoritesPageEnd < m.liveFavoritesRecords.Count()
            LiveGuideSetTail("more")
        else
            LiveGuideRemoveLoadMoreNode()
        end if
        return
    end if
    if m.liveGuideActive = true
        if not TvGuideContext() then return
        if m.liveSearchProbeMode <> true and m.liveGuideMode <> "allCategories" and m.liveGuideMode <> "allCountries"
            LiveGuideRemoveLoadMoreNode()
            return
        end if
        if LiveProbeHasLoadMore()
            LiveGuideSetTail("more")
        else if m.liveProbeShownTotal > 0
            LiveGuideSetTail("end")
        else
            LiveGuideRemoveLoadMoreNode()
            if m.liveTvScreen <> invalid then m.liveTvScreen.statusText = "No hay canales disponibles en esta categoría."
        end if
        return
    end if
    if LiveProbeHasLoadMore()
        AddLiveLoadingTile()
    else
        RemoveLiveLoadingTile()
    end if
end sub

sub LoadMoreLiveChannels()
    if not LiveProbeHasLoadMore() then return
    if m.liveFavoritesMode = true
        LiveFavoritesLoadNextPage()
        return
    end if
    LiveProbeStartBatch()
end sub

sub RenderLiveProbeOverlay()
end sub

sub StartLiveChannelProbe(resetCache as Boolean)
    if not m.liveLocalLoaded then return
    StopLivePreview()
    StopLiveChannelProbe()
    if m.liveGuideActive = true and m.liveFavoritesMode <> true
        m.liveGuideContentNode = CreateObject("roSGNode", "ContentNode")
        if m.liveGuideContentNode = invalid then return
        if m.liveTvScreen <> invalid then m.liveTvScreen.content = m.liveGuideContentNode
        m.liveGuideChannelKeys = {}
    end if
    if m.liveFavoritesMode <> true then m.items = []
    m.gridIdx = 0
    m.rowOffset = 0
    m.liveProbeShownTotal = 0
    LiveProbeStartLoad()
    m.liveProbeQueue = BuildLiveProbeCandidates()
    m.liveProbeNext = 0
    RenderHeader()
    LiveProbeStartBatch()
    if m.liveProbeBatchActive <> true
        if m.items.Count() > 0 then m.gridState = "ready" else m.gridState = "empty"
        if m.liveFavoritesMode = true
            LiveFavoritesFinalizePage()
            return
        end if
        if LiveFixedListActive()
            HideLiveFixedNotice("sesión")
        else if m.liveEntryOverlay <> invalid and m.liveEntryOverlay.visible = true
            HideLiveEntryOverlay("sin candidatos")
            if m.liveTvScreen <> invalid then m.liveTvScreen.visible = true
        end if
        UpdateLiveLoadMoreControl()
        MaybeEnterPending()
        FullCategoryLoaded()
        LiveGuideCompleteInitialFocus()
        LiveFixedAutoplayCheck()
    end if
    if m.liveGuideActive <> true then RenderGrid()
end sub

sub LiveGuideCompleteInitialFocus()
    if m.liveGuideListFocusPending <> true then return
    m.liveGuideListFocusPending = false
    if m.liveTvScreen <> invalid
        m.liveTvScreen.selectedIndex = 0
        TvFocusList()
    end if
end sub

' Inicia un lote: hasta LiveProbeTargetBatchSize() canales válidos, LiveProbeCandidateCap() candidatos como máximo y 6 comprobaciones en paralelo.
sub LiveProbeStartBatch()
    if m.liveProbeBatchActive = true then return
    if not LiveProbeHasMore() then return
    m.liveProbeBatchActive = true
    m.liveProbeActive = true
    m.liveProbeGen = m.liveProbeGen + 1
    m.liveProbeBatchStarted = 0
    m.liveProbeOk = {}
    m.liveProbeOkCount = 0
    m.liveProbeInFlight = {}
    m.liveProbeOrphans = []
    m.liveProbeUnchecked = 0
    m.liveProbeReasons = {}
    m.liveProbeClock = CreateObject("roTimespan")
    if m.liveProbeClock <> invalid then m.liveProbeClock.Mark()
    if m.liveGuideActive = true and (m.liveFavoritesMode = true or m.liveGuideMode = "allCategories" or m.liveGuideMode = "allCountries" or m.liveSearchProbeMode = true)
        LiveGuideSetTail("loading")
    else if m.liveGuideActive = true and LiveFixedListActive() and m.liveProbeShownTotal > 0
        LiveGuideSetTail("popularMore")
    else if m.liveGuideActive = true
        LiveGuideRemoveLoadMoreNode()
    else if m.items.Count() = 0
        m.gridState = "loading"
    end if
    LiveProbePump()
end sub

sub LiveProbePump()
    if m.liveProbeBatchActive <> true then return
    while m.liveProbeInFlight.Count() < 6 and LiveProbeHasMore() and m.liveProbeBatchStarted < LiveProbeCandidateCap() and (m.liveProbeOkCount + m.liveProbeInFlight.Count()) < LiveProbeTargetBatchSize()
        ch = m.liveProbeQueue[m.liveProbeNext]
        m.liveProbeNext = m.liveProbeNext + 1
        seq = m.liveProbeBatchStarted
        m.liveProbeBatchStarted = seq + 1
        url = LiveProbeUrlOf(ch)
        key = LiveProbeKeyOf(ch)
        if m.liveProbePrevalidated <> invalid and m.liveProbePrevalidated[key] = true
            m.liveProbeOk[seq.ToStr()] = ch
            m.liveProbeOkCount = m.liveProbeOkCount + 1
        else if LiveProbeNeedsCheck(url)
            LiveProbeLaunch(seq, ch, url)
        else if m.liveFavoritesMode = true and url.Trim() = ""
            ch["_favoriteInactive"] = true
            m.liveFavoritesCurrentPageInactive.Push(ch)
        else
            m.liveProbeOk[seq.ToStr()] = ch
            m.liveProbeOkCount = m.liveProbeOkCount + 1
            m.liveProbeUnchecked = m.liveProbeUnchecked + 1
        end if
    end while
    if m.liveProbeInFlight.Count() = 0 then LiveProbeFinishBatch()
end sub

' Listas fijas: 40 canales (Anime/Animación, 53; Música, 10). El aviso se quita al llegar a 20 válidos (Música, al total).
function LiveFixedListTotal() as Integer
    if m.liveGuideMode <> "popular" or m.liveSearchProbeMode = true then return 0
    categoryId = LCase(SafeStr(m.liveActivePopularCategory))
    if categoryId = "musica" then return 10
    if categoryId = "anime_animacion" then return 53
    if categoryId = "peliculas" or categoryId = "series" or categoryId = "deportes" or categoryId = "infantil" or categoryId = "documentales" or categoryId = "comedia" or categoryId = "noticias" then return 40
    return 0
end function

function LiveFixedListActive() as Boolean
    return LiveFixedListTotal() > 0
end function

function LiveFixedFirstMilestone() as Integer
    total = LiveFixedListTotal()
    if total > 20 then return 20
    return total
end function

function LiveProbeCandidateCap() as Integer
    if LiveFixedListActive() then return 120
    return 60
end function

' Canales válidos que busca el siguiente lote: en listas fijas, primero hasta el hito de 20 y después hasta el total.
function LiveProbeTargetBatchSize() as Integer
    if m.liveFavoritesMode = true
        if m.liveFavoritesCurrentPageMatches = invalid then return 0
        return m.liveFavoritesCurrentPageMatches.Count()
    end if
    if m.liveSearchProbeMode = true then return 25
    total = LiveFixedListTotal()
    if total > 0
        milestone = LiveFixedFirstMilestone()
        if m.liveProbeShownTotal < milestone then return milestone - m.liveProbeShownTotal
        return total - m.liveProbeShownTotal
    end if
    return 20
end function

sub LiveProbeLaunch(seq as Integer, ch as Object, url as String)
    task = CreateObject("roSGNode", "LiveChannelProbeTask")
    if task = invalid
        if m.liveFavoritesMode = true and ch <> invalid
            ch["_favoriteInactive"] = true
            m.liveFavoritesCurrentPageInactive.Push(ch)
        end if
        LiveProbeCountReason("red")
        return
    end if
    task.url = url
    if ch.candidateUrls <> invalid then task.candidateUrls = ch.candidateUrls
    if ch.candidateHeaders <> invalid then task.candidateHeaders = ch.candidateHeaders
    if ch.candidateQualities <> invalid then task.candidateQualities = ch.candidateQualities
    if ch.candidateSources <> invalid then task.candidateSources = ch.candidateSources
    task.spanishTag = (ch.spanishTag = true)
    task.seq = seq.ToStr()
    task.generation = m.liveProbeGen
    task.ObserveField("result", "OnLiveProbeTaskResult")
    m.liveProbeInFlight[seq.ToStr()] = { channel: ch, task: task, fixedList: LiveFixedListActive() }
    task.control = "RUN"
end sub

sub OnLiveProbeTaskResult(event as Object)
    res=event.GetData()
    if res=invalid or m.liveProbeInFlight=invalid then return
    if res.generation<>m.liveProbeGen then return
    key=SafeStr(res.seq)
    if not m.liveProbeInFlight.DoesExist(key) then return
    entry=m.liveProbeInFlight[key]
    m.liveProbeInFlight.Delete(key)
    LiveProbeLogLanguages(entry.channel,res)
    if entry.channel.candidateUrls<>invalid and entry.channel.candidateUrls.Count()>0
        urls=entry.channel.candidateUrls
        headers=[]
        qualities=[]
        sources=[]
        allIndexes=[]
        originalSpanish=[]
        for i=0 to urls.Count()-1
            allIndexes.Push(i)
            declaredSpanish = (entry.channel.spanishTag = true)
            originalSpanish.Push(declaredSpanish)
            if entry.channel.candidateHeaders<>invalid and i<entry.channel.candidateHeaders.Count() then headers.Push(entry.channel.candidateHeaders[i]) else headers.Push({})
            if entry.channel.candidateQualities<>invalid and i<entry.channel.candidateQualities.Count() then qualities.Push(entry.channel.candidateQualities[i]) else qualities.Push("other")
            if entry.channel.candidateSources<>invalid and i<entry.channel.candidateSources.Count() then sources.Push(entry.channel.candidateSources[i]) else sources.Push("--")
        end for
        order=allIndexes
        successes=[]
        spanish=[]
        elapsed={}
        heights={}
        if res.show=true
            if res.orderedIndexes<>invalid then order=res.orderedIndexes
            if res.successfulIndexes<>invalid then successes=res.successfulIndexes
            if res.spanishIndexes<>invalid then spanish=res.spanishIndexes
            if res.elapsedByIndex<>invalid then elapsed=res.elapsedByIndex
            if res.heightByIndex<>invalid then heights=res.heightByIndex
        end if
        for each spanishIndex in spanish
            if spanishIndex >= 0 and spanishIndex < originalSpanish.Count() then originalSpanish[spanishIndex] = true
        end for
        cache={show:(res.show=true),channelKey:LiveProbeKeyOf(entry.channel),originalUrls:urls,originalHeaders:headers,originalQualities:qualities,originalSources:sources,originalSpanish:originalSpanish,allIndexes:allIndexes,successfulIndexes:successes,spanishIndexes:spanish,elapsedByIndex:elapsed,heightByIndex:heights,retryDone:false}
        LiveProbeCacheSetOrder(cache,order)
        LiveProbeApplySessionCache(entry.channel,cache)
        if entry.fixedList=true then m.liveProbeResultCache[LiveProbeKeyOf(entry.channel)]=cache
    end if
    if res.show=true
        m.liveProbeOk[key]=entry.channel
        m.liveProbeOkCount=m.liveProbeOkCount+1
        if entry.fixedList=true then LiveNoResponseClear(entry.channel)
    else
        if m.liveFavoritesMode=true and entry.channel<>invalid
            entry.channel["_favoriteInactive"]=true
            m.liveFavoritesCurrentPageInactive.Push(entry.channel)
        end if
        LiveProbeCountReason(SafeStr(res.reason))
        if entry.fixedList=true and (SafeStr(res.reason)="tiempo" or SafeStr(res.reason)="red") then LiveNoResponseStrike(entry.channel,SafeStr(m.liveProbeLoadTag))
    end if
    if entry.fixedList=true and res.show=true and res.timedOutIndexes<>invalid and res.timedOutIndexes.Count()>0 then LiveProbeScheduleTimeoutRetry(entry.channel,res.timedOutIndexes)
    LiveProbePump()
end sub



' Aprende del rendimiento real de cada alternativa sin alterar la reproducción activa.
sub OnLocalLivePlaybackMetrics(event as Object)
    metrics = event.GetData()
    if metrics = invalid then return
    channelKey = SafeStr(metrics.channelKey)
    url = SafeStr(metrics.url)
    if channelKey = "" or url = "" then return
    samples = Val(SafeStr(metrics.segmentCount))
    if samples < 2 then return
    score = LivePlaybackMetricScore(metrics)
    if m.livePlaybackScores = invalid then m.livePlaybackScores = {}
    key = channelKey + Chr(30) + url
    previous = m.livePlaybackScores[key]
    if previous <> invalid and previous.samples > samples then return
    m.livePlaybackScores[key] = { score: score, samples: samples, width: Val(SafeStr(metrics.width)), height: Val(SafeStr(metrics.height)), startSeconds: Val(SafeStr(metrics.startSeconds)), averageBitrateBps: Val(SafeStr(metrics.averageBitrateBps)), averageDownloadBps: Val(SafeStr(metrics.averageDownloadBps)), underruns: Val(SafeStr(metrics.underruns)), rebufferCount: Val(SafeStr(metrics.rebufferCount)), segmentErrors: Val(SafeStr(metrics.segmentErrors)) }
end sub

function LivePlaybackMetricScore(metrics as Object) as Float
    startSeconds = Val(SafeStr(metrics.startSeconds))
    width = Val(SafeStr(metrics.width))
    height = Val(SafeStr(metrics.height))
    pixels = width * height
    bitrate = Val(SafeStr(metrics.averageBitrateBps))
    downloadSpeed = Val(SafeStr(metrics.averageDownloadBps))
    if downloadSpeed <= 0 then downloadSpeed = Val(SafeStr(metrics.measuredNetworkBitrateBps))
    underruns = Val(SafeStr(metrics.underruns))
    rebuffers = Val(SafeStr(metrics.rebufferCount))
    errors = Val(SafeStr(metrics.segmentErrors))
    score = 0.0

    if startSeconds > 0 then
        if startSeconds <= 1.5 then
            score = score + 18
        else
            if startSeconds <= 3 then
                score = score + 14
            else
                if startSeconds <= 6 then
                    score = score + 8
                else
                    score = score + 2
                end if
            end if
        end if
    else
        score = score + 6
    end if

    if pixels >= 2073600 then
        score = score + 30
    else
        if pixels >= 921600 then
            score = score + 24
        else
            if pixels >= 409920 then
                score = score + 16
            else
                if pixels > 0 then
                    score = score + 8
                end if
            end if
        end if
    end if

    if bitrate >= 5000000 then
        score = score + 22
    else
        if bitrate >= 3000000 then
            score = score + 18
        else
            if bitrate >= 1500000 then
                score = score + 13
            else
                if bitrate >= 800000 then
                    score = score + 7
                else
                    if bitrate > 0 then
                        score = score + 3
                    end if
                end if
            end if
        end if
    end if

    if downloadSpeed > 0 and bitrate > 0 then
        ratio = downloadSpeed / bitrate
        if ratio >= 2.5 then
            score = score + 20
        else
            if ratio >= 1.5 then
                score = score + 16
            else
                if ratio >= 1.0 then
                    score = score + 10
                else
                    if ratio >= 0.75 then
                        score = score + 4
                    end if
                end if
            end if
        end if
    else
        score = score + 8
    end if

    stabilityPenalty = underruns * 12 + rebuffers * 15 + errors * 4
    score = score + 10 - stabilityPenalty
    if score < 0 then score = 0
    if score > 100 then score = 100
    return score
end function

' Rendimiento aprendido de una alternativa en esta sesión; -1 si no hay al menos 2 muestras.
function LivePlaybackLearnedScore(channelKey as String, url as String) as Float
    if m.livePlaybackScores = invalid then return -1.0
    learned = m.livePlaybackScores[channelKey + Chr(30) + url]
    if learned = invalid or learned.samples < 2 then return -1.0
    return learned.score
end function

' Campos de orden de una alternativa: banda, español, rendimiento aprendido, altura, calidad y orden de cola.
function LiveAltItem(channel as Object, channelKey as String, index as Integer) as Object
    band = 3
    if channel.candidateBands <> invalid and index < channel.candidateBands.Count() then band = channel.candidateBands[index]
    available = (band < 3)
    spanish = false
    if channel.candidateSpanish <> invalid and index < channel.candidateSpanish.Count() then spanish = (channel.candidateSpanish[index] = true)
    height = 0
    if channel.candidateHeights <> invalid and index < channel.candidateHeights.Count() then height = channel.candidateHeights[index]
    elapsed = -1.0
    if channel.candidateElapsed <> invalid and index < channel.candidateElapsed.Count() then elapsed = channel.candidateElapsed[index]
    quality = 2
    if channel.candidateQualities <> invalid and index < channel.candidateQualities.Count() then quality = LiveQualityRankOf(SafeStr(channel.candidateQualities[index]))
    learned = LivePlaybackLearnedScore(channelKey, SafeStr(channel.candidateUrls[index]))
    return { index: index, seq: index, band: band, elapsed: elapsed, available: available, spanish: spanish, learned: learned, height: height, quality: quality }
end function

' Reordena las alternativas de un canal para reproducir: la primera es la que se abre.
sub LiveApplyPlaybackScoreOrder(channel as Object)
    if channel = invalid or channel.candidateUrls = invalid or channel.candidateUrls.Count() < 2 then return
    channelKey = LiveProbeKeyOf(channel)
    items = []
    for i = 0 to channel.candidateUrls.Count() - 1
        items.Push(LiveAltItem(channel, channelKey, i))
    end for
    LiveAltSort(items)
    urls=[]:headers=[]:qualities=[]:sources=[]:spanish=[]:bands=[]:heights=[]:elapsed=[]
    for each item in items
        index = item.index
        urls.Push(channel.candidateUrls[index])
        if channel.candidateHeaders <> invalid and index < channel.candidateHeaders.Count() then headers.Push(channel.candidateHeaders[index]) else headers.Push({})
        if channel.candidateQualities <> invalid and index < channel.candidateQualities.Count() then qualities.Push(channel.candidateQualities[index]) else qualities.Push("other")
        if channel.candidateSources <> invalid and index < channel.candidateSources.Count() then sources.Push(channel.candidateSources[index]) else sources.Push("--")
        isSpanish = false
        if channel.candidateSpanish <> invalid and index < channel.candidateSpanish.Count() then isSpanish = channel.candidateSpanish[index]
        spanish.Push(isSpanish)
        band = 3
        if channel.candidateBands <> invalid and index < channel.candidateBands.Count() then band = channel.candidateBands[index]
        bands.Push(band)
        height = 0
        if channel.candidateHeights <> invalid and index < channel.candidateHeights.Count() then height = channel.candidateHeights[index]
        heights.Push(height)
        elapsedMs = -1.0
        if channel.candidateElapsed <> invalid and index < channel.candidateElapsed.Count() then elapsedMs = channel.candidateElapsed[index]
        elapsed.Push(elapsedMs)
    end for
    channel.candidateUrls=urls:channel.candidateHeaders=headers:channel.candidateQualities=qualities:channel.candidateSources=sources:channel.candidateSpanish=spanish:channel.candidateBands=bands:channel.candidateHeights=heights:channel.candidateElapsed=elapsed
    channel.channelCode="DIRECT_MULTI:"+SafeStr(urls[0])
end sub

function LiveProbeArrayHasIndex(items as Object,target as Integer) as Boolean
    if items=invalid then return false
    for each item in items
        if item=target then return true
    end for
    return false
end function
function LiveProbeCacheMatches(channel as Object,cache as Object) as Boolean
    if channel=invalid or cache=invalid or channel.candidateUrls=invalid or cache.originalUrls=invalid then return false
    if channel.candidateUrls.Count()<>cache.originalUrls.Count() then return false
    for each url in channel.candidateUrls
        found=false
        for each originalUrl in cache.originalUrls
            if SafeStr(url)=SafeStr(originalUrl) then found=true
        end for
        if not found then return false
    end for
    return true
end function
sub LiveProbeCacheSetOrder(cache as Object,order as Object)
    urls=[]:headers=[]:qualities=[]:sources=[]:spanish=[]:bands=[]:heights=[]:elapsed=[]
    for each index in order
        if index>=0 and index<cache.originalUrls.Count()
            urls.Push(cache.originalUrls[index]):headers.Push(cache.originalHeaders[index]):qualities.Push(cache.originalQualities[index]):sources.Push(cache.originalSources[index])
            isSpanish=false
            if cache.originalSpanish<>invalid and index<cache.originalSpanish.Count() then isSpanish=cache.originalSpanish[index]
            spanish.Push(isSpanish)
            bands.Push(LiveBandOfIndex(cache,index))
            heights.Push(LiveHeightOfIndex(cache,index))
            elapsed.Push(LiveElapsedOfIndex(cache,index))
        end if
    end for
    cache.urls=urls:cache.headers=headers:cache.qualities=qualities:cache.sources=sources:cache.spanish=spanish:cache.bands=bands:cache.heights=heights:cache.elapsed=elapsed:cache.orderedIndexes=order
end sub
sub LiveProbeApplySessionCache(channel as Object,cache as Object)
    if channel=invalid or cache=invalid or cache.urls=invalid or cache.urls.Count()=0 then return
    channel.candidateUrls=cache.urls:channel.candidateHeaders=cache.headers:channel.candidateQualities=cache.qualities:channel.candidateSources=cache.sources:channel.candidateSpanish=cache.spanish:channel.candidateBands=cache.bands:channel.candidateHeights=cache.heights:channel.candidateElapsed=cache.elapsed
    channel.channelCode="DIRECT_MULTI:"+SafeStr(cache.urls[0])
    LiveProbeSetChannelRank(channel,cache)
end sub
function LiveProbeMergeIndexes(a as Object,b as Object) as Object
    out=[]
    if a<>invalid
        for each v in a
            if not LiveProbeArrayHasIndex(out,v) then out.Push(v)
        end for
    end if
    if b<>invalid
        for each v in b
            if not LiveProbeArrayHasIndex(out,v) then out.Push(v)
        end for
    end if
    return out
end function
' Orden tras un reintento de alternativas: banda, español, altura, calidad y orden de cola; luego las que no respondieron.
function LiveProbeRetryMergedOrder(cache as Object,res as Object) as Object
    successes=LiveProbeMergeIndexes(cache.successfulIndexes,res.successfulIndexes)
    spanish=LiveProbeMergeIndexes(cache.spanishIndexes,res.spanishIndexes)
    items=[]
    for each v in successes
        item=LiveProbeItemFromCache(cache,v)
        item.spanish=LiveProbeArrayHasIndex(spanish,v)
        if cache.originalSpanish<>invalid and v>=0 and v<cache.originalSpanish.Count() and cache.originalSpanish[v]=true then item.spanish=true
        items.Push(item)
    end for
    LiveRankSort(items)
    order=[]
    for each item in items
        order.Push(item.index)
    end for
    for each v in cache.allIndexes
        if not LiveProbeArrayHasIndex(successes,v) then order.Push(v)
    end for
    return order
end function
sub LiveProbeScheduleTimeoutRetry(channel as Object,indexes as Object)
    if channel=invalid or indexes=invalid or indexes.Count()=0 then return
    key=LiveProbeKeyOf(channel):cache=m.liveProbeResultCache[key]
    if cache=invalid or cache.retryDone=true then return
    cache.retryDone=true:m.liveProbeResultCache[key]=cache
    m.liveProbeRetryQueue.Push({channel:channel,key:key,indexes:indexes})
    LiveProbeRetryPump()
end sub
sub LiveProbeRetryPump()
    while m.liveProbeRetryInFlight.Count()<2 and m.liveProbeRetryQueueNext<m.liveProbeRetryQueue.Count()
        item=m.liveProbeRetryQueue[m.liveProbeRetryQueueNext]:m.liveProbeRetryQueueNext=m.liveProbeRetryQueueNext+1
        cache=m.liveProbeResultCache[item.key]
        if cache<>invalid
            task=CreateObject("roSGNode","LiveChannelProbeTask")
            if task<>invalid
                task.url=SafeStr(cache.originalUrls[0]):task.candidateUrls=cache.originalUrls:task.candidateHeaders=cache.originalHeaders:task.candidateQualities=cache.originalQualities:task.candidateSources=cache.originalSources
                task.spanishTag = (item.channel.spanishTag = true)
                task.candidateRetryIndexes=item.indexes
                m.liveProbeRetrySeq=m.liveProbeRetrySeq+1:seq="retry-"+m.liveProbeRetrySeq.ToStr()
                task.seq=seq:task.generation=m.liveProbeRetryGeneration
                task.ObserveField("result","OnLiveProbeRetryTaskResult")
                m.liveProbeRetryInFlight[seq]={channel:item.channel,key:item.key,task:task}
                task.control="RUN"
            end if
        end if
    end while
    if m.liveProbeRetryQueueNext>=m.liveProbeRetryQueue.Count() then m.liveProbeRetryQueue=[]:m.liveProbeRetryQueueNext=0
end sub
sub OnLiveProbeRetryTaskResult(event as Object)
    res=event.GetData()
    if res=invalid or m.liveProbeRetryInFlight=invalid then return
    if res.generation<>m.liveProbeRetryGeneration then return
    key=SafeStr(res.seq)
    if not m.liveProbeRetryInFlight.DoesExist(key) then return
    entry=m.liveProbeRetryInFlight[key]
    m.liveProbeRetryInFlight.Delete(key)
    LiveProbeLogLanguages(entry.channel,res,"SONDEO IDIOMAS REINTENTO:")
    cache=m.liveProbeResultCache[entry.key]
    if cache<>invalid and res.show=true
        if cache.elapsedByIndex=invalid then cache.elapsedByIndex={}
        if res.elapsedByIndex<>invalid
            for each elapsedKey in res.elapsedByIndex
                cache.elapsedByIndex[elapsedKey]=res.elapsedByIndex[elapsedKey]
            end for
        end if
        if cache.heightByIndex=invalid then cache.heightByIndex={}
        if res.heightByIndex<>invalid
            for each heightKey in res.heightByIndex
                cache.heightByIndex[heightKey]=res.heightByIndex[heightKey]
            end for
        end if
        order=LiveProbeRetryMergedOrder(cache,res)
        cache.successfulIndexes=LiveProbeMergeIndexes(cache.successfulIndexes,res.successfulIndexes)
        cache.spanishIndexes=LiveProbeMergeIndexes(cache.spanishIndexes,res.spanishIndexes)
        if cache.originalSpanish = invalid then cache.originalSpanish = []
        for spanishPos = 0 to cache.originalUrls.Count() - 1
            if spanishPos >= cache.originalSpanish.Count() then cache.originalSpanish.Push(false)
        end for
        for each spanishIndex in cache.spanishIndexes
            if spanishIndex >= 0 and spanishIndex < cache.originalSpanish.Count() then cache.originalSpanish[spanishIndex] = true
        end for
        cache.show=true
        LiveProbeCacheSetOrder(cache,order)
        m.liveProbeResultCache[entry.key]=cache
        LiveProbeApplySessionCache(entry.channel,cache)
        if m.items<>invalid
            for each currentChannel in m.items
                if LiveProbeKeyOf(currentChannel)=entry.key
                    LiveProbeApplySessionCache(currentChannel,cache)
                    if m.liveProbeOk<>invalid and m.liveProbeOk.DoesExist(entry.key) then m.liveProbeOk[entry.key]=currentChannel
                end if
            end for
        end if
    end if
    LiveProbeRetryPump()
end sub
sub StopLiveProbeRetries()
    m.liveProbeRetryGeneration=m.liveProbeRetryGeneration+1
    if m.liveProbeRetryInFlight<>invalid
        for each key in m.liveProbeRetryInFlight
            entry=m.liveProbeRetryInFlight[key]
            if entry.task<>invalid then entry.task.control="STOP"
        end for
    end if
    m.liveProbeRetryInFlight={}
    m.liveProbeRetryQueue=[]
    m.liveProbeRetryQueueNext=0
    m.liveProbeResultCache={}
end sub

' Diagnóstico de idiomas por opción sondeada: solo códigos de fuente e idioma, sin URLs ni nombres de pistas.
sub LiveProbeLogLanguages(channel as Object, res as Object, label = "SONDEO IDIOMAS:" as String)
    if channel = invalid or res = invalid then return
    if res.diag = invalid or res.diag.Count() = 0 then return
    text = ""
    for each item in res.diag
        text = text + " " + SafeStr(item)
    end for
    title = SafeStr(channel.name)
    if title = "" then title = "--" else title = Left(title, 7)
    line = "[--] [" + title + "] " + label + text
    print line
    PraxiAppendTvLogEntry(line)
end sub

sub LiveProbeCountReason(reason as String)
    key = "red"
    if reason = "sin-video" or reason = "sin-audio" or reason = "audio-ingles" or reason = "formato-cuadrado" or reason = "tiempo" then key = reason
    if m.liveProbeReasons.DoesExist(key)
        m.liveProbeReasons[key] = m.liveProbeReasons[key] + 1
    else
        m.liveProbeReasons[key] = 1
    end if
end sub

function LiveProbeReasonText() as String
    text = ""
    for each key in ["sin-video", "sin-audio", "audio-ingles", "formato-cuadrado", "tiempo", "red"]
        if m.liveProbeReasons.DoesExist(key)
            label = "error de red"
            if key = "sin-video" then label = "sin video"
            if key = "sin-audio" then label = "sin audio"
            if key = "audio-ingles" then label = "audio en inglés"
            if key = "formato-cuadrado" then label = "formato cuadrado"
            if key = "tiempo" then label = "sin respuesta"
            if text <> "" then text = text + ", "
            text = text + label + " " + m.liveProbeReasons[key].ToStr()
        end if
    end for
    return text
end function

sub LiveProbeFinishBatch()
    if m.liveFavoritesMode = true
        batchStarted = m.liveProbeBatchStarted
        for i = 0 to batchStarted - 1
            key = i.ToStr()
            if m.liveProbeOk.DoesExist(key)
                m.liveFavoritesCurrentPageActive.Push(m.liveProbeOk[key])
            end if
        end for
        LiveProbeLogBatch(m.liveProbeOkCount)
        m.liveProbeOk = {}
        m.liveProbeOkCount = 0
        m.liveProbeInFlight = {}
        m.liveProbeBatchStarted = 0
        m.liveProbeBatchActive = false
        m.liveProbeActive = false
        LiveFavoritesFinalizePage()
        return
    end if
    before = m.items.Count()
    batchItems = []
    for i = 0 to m.liveProbeBatchStarted - 1
        key = i.ToStr()
        if m.liveProbeOk.DoesExist(key)
            batchItems.Push(LiveBatchItem(m.liveProbeOk[key], i))
        end if
    end for
    ' Los resultados de las listas fijas se presentan en el mismo orden editorial de la cola, sin ordenarlos por tiempo de respuesta.
    for each item in batchItems
        ch = item.channel
        AppendLiveProbeChannelToList(ch, LiveProbeKeyOf(ch))
    end for
    shown = m.items.Count() - before
    LiveProbeLogBatch(shown)
    m.liveProbeOk = {}
    m.liveProbeOkCount = 0
    m.liveProbeInFlight = {}
    m.liveProbeBatchStarted = 0
    m.liveProbeBatchActive = false
    m.liveProbeActive = false
    m.liveProbeShownTotal = m.liveProbeShownTotal + shown
    ' Listas fijas conservan el aviso hasta 25 válidos; las demás listas lo quitan al terminar su primer lote.
    if LiveFixedListActive()
        if m.liveProbeShownTotal >= LiveFixedFirstMilestone() or not LiveProbeHasMore() then HideLiveFixedNotice("fijos")
    else if m.liveEntryOverlay <> invalid and m.liveEntryOverlay.visible = true
        HideLiveEntryOverlay("primer lote")
        if m.liveTvScreen <> invalid then m.liveTvScreen.visible = true
    end if
    if m.liveGuideActive = true
        LiveGuideFlush()
        LiveGuideCompleteInitialFocus()
    end if
    m.gridState = Tern(m.items.Count() > 0, "ready", "empty")
    UpdateLiveLoadMoreControl()
    if m.liveGuideActive <> true then RenderGrid()
    MaybeEnterPending()
    FullCategoryLoaded()
    if m.fullPanelMode = "channels" and m.liveFullscreen then RenderFullLivePanel()
    LiveNoResponseFlush()
    ' Listas fijas: el tope de Arriba en el primer canal solo se mantiene hasta terminar la carga.
    if LiveFixedListActive() and (m.liveProbeShownTotal >= LiveFixedListTotal() or not LiveProbeHasMore()) and m.liveTvScreen <> invalid then m.liveTvScreen.stopAtTop = false
    ' Listas fijas: primer canal al llegar al primer hito; no se activa si el lote se interrumpió por reproducción.
    if LiveFixedListActive() and m.liveProbeSuppressContinue <> true then LiveFixedAutoplayCheck()
    ' Listas fijas: la carga continúa sola hasta el total o hasta agotar las fuentes (sin «Cargar más...»).
    if LiveFixedListActive() and m.liveProbeSuppressContinue <> true and m.liveProbeShownTotal < LiveFixedListTotal() and LiveProbeHasMore()
        LiveProbeStartBatch()
    end if
end sub

sub LiveProbeLogBatch(shown as Integer)
    secs = 0
    if m.liveProbeClock <> invalid then secs = Int(m.liveProbeClock.TotalMilliseconds() / 1000)
    text = "COMPROBACIÓN: " + shown.ToStr() + " canales en " + secs.ToStr() + " s"
    hidden = 0
    for each key in m.liveProbeReasons
        hidden = hidden + m.liveProbeReasons[key]
    end for
    if hidden > 0 then text = text + " · ocultos " + hidden.ToStr() + " (" + LiveProbeReasonText() + ")"
    if m.liveProbeUnchecked > 0 then text = text + " · sin comprobar " + m.liveProbeUnchecked.ToStr()
    if m.liveProbeSkippedRegistry <> invalid and m.liveProbeSkippedRegistry > 0 then text = text + " · omitidos por registro " + m.liveProbeSkippedRegistry.ToStr()
    remaining = m.liveProbeQueue.Count() - m.liveProbeNext
    text = text + " · pendientes " + remaining.ToStr()
    PraxiProviderLog("TV", text)
end sub

' Reproducir durante un lote: se conservan los canales ya validados y los pendientes vuelven a la cola.
sub LiveProbeInterrupt()
    if m.liveProbeBatchActive <> true then return
    m.liveProbeGen = m.liveProbeGen + 1
    back = []
    for i = 0 to m.liveProbeBatchStarted - 1
        key = i.ToStr()
        if m.liveProbeInFlight.DoesExist(key)
            entry = m.liveProbeInFlight[key]
            back.Push(entry.channel)
            m.liveProbeOrphans.Push(entry.task)
        end if
    end for
    for i = m.liveProbeNext to m.liveProbeQueue.Count() - 1
        back.Push(m.liveProbeQueue[i])
    end for
    m.liveProbeQueue = back
    m.liveProbeNext = 0
    PraxiProviderLog("TV", "COMPROBACIÓN: lote interrumpido al reproducir")
    m.liveProbeSuppressContinue = true
    LiveProbeFinishBatch()
    m.liveProbeSuppressContinue = false
end sub

sub StopLiveChannelProbe()
    CancelLiveReconnect()
    m.liveProbeGen = m.liveProbeGen + 1
    if m.liveProbeInFlight <> invalid
        for each key in m.liveProbeInFlight
            entry = m.liveProbeInFlight[key]
            m.liveProbeOrphans.Push(entry.task)
        end for
    end if
    m.liveProbeInFlight = {}
    m.liveProbeOk = {}
    m.liveProbeOkCount = 0
    m.liveProbeQueue = []
    m.liveProbeNext = 0
    m.liveProbeBatchStarted = 0
    m.liveProbeBatchActive = false
    m.liveProbeActive = false
    m.liveProbeShownTotal = 0
    m.liveProbeLoadedKeys = {}
    m.liveAutoplayPending = false
    if m.liveGuideActive = true then LiveGuideRemoveLoadMoreNode() else RemoveLiveLoadingTile()
    m.liveGuidePending = []
    m.liveGuidePendingOwner = invalid
end sub

sub StopLiveLocalWatchdog()
    if m.liveLocalWatchdog <> invalid
        m.liveLocalWatchdog.control = "stop"
        m.liveLocalWatchdog = invalid
    end if
end sub

sub StartLiveLocalWatchdog()
    StopLiveLocalWatchdog()
    timer = CreateObject("roSGNode", "Timer")
    if timer = invalid
        PraxiProviderLog("TV", "GUÍA: no se pudo crear el watchdog de carga local")
        return
    end if
    timer.duration = 45
    timer.repeat = false
    timer.ObserveField("fire", "OnLiveLocalWatchdog")
    m.liveLocalWatchdog = timer
    timer.control = "start"
end sub

sub OnLiveLocalWatchdog(event as Object)
    timer = event.GetRoSGNode()
    if timer = invalid then return
    if m.liveLocalWatchdog = invalid then return
    if not timer.isSameNode(m.liveLocalWatchdog) then return
    m.liveLocalWatchdog = invalid
    timer.control = "stop"
    if m.liveGuideActive <> true then return
    if m.liveLocalTask <> invalid
        m.liveGuideCancelledTask = m.liveLocalTask
        m.liveLocalTask.cancelRequested = true
        m.liveLocalTask.control = "STOP"
        m.liveLocalTask = invalid
    end if
    m.liveLocalError = "La carga combinada superó 45 segundos."
    m.liveLocalLoaded = false
    ShowLiveSourceFailed("timeout")
    PraxiProviderLog("TV", "TV TASK: timeout de 45 segundos; tarea cancelada")
end sub

' Descarga y combina las fuentes registradas para "spa" o para el código de un país.
sub StartLiveLocalTask(sourceKey as String)
    if m.liveLocalTask <> invalid
        if m.liveGuideActive = true and m.liveLocalWatchdog = invalid
            StartLiveLocalWatchdog()
            if m.liveLocalWatchdog = invalid
                m.liveGuideCancelledTask = m.liveLocalTask
                m.liveLocalTask.cancelRequested = true
                m.liveLocalTask.control = "STOP"
                m.liveLocalTask = invalid
                ShowLiveSourceFailed("watchdog")
            end if
        end if
        return
    end if
    StopLiveLocalWatchdog()
    m.liveLocalError = ""
    m.liveLocalTask = CreateObject("roSGNode", "LiveLocalTask")
    if m.liveLocalTask = invalid
        m.liveLocalError = "No se pudo crear la tarea de parrilla local."
        if m.liveGuideActive = true
            ShowLiveSourceFailed("error")
        else
            SetGridError("TV en vivo", m.liveLocalError)
        end if
        PraxiProviderLog("TV", "GUÍA: no se pudo crear LiveLocalTask")
        return
    end if
    m.liveLocalTask.sourceKey = sourceKey
    m.liveLocalTask.cancelRequested = false
    m.liveLocalTask.ObserveField("result", "OnLiveLocalTaskResult")
    if m.liveGuideActive = true
        StartLiveLocalWatchdog()
        if m.liveLocalWatchdog = invalid
            m.liveLocalTask = invalid
            ShowLiveSourceFailed("watchdog")
            return
        end if
    end if
    PraxiProviderLog("TV", "TV TASK: iniciada, fuente=" + sourceKey)
    PraxiMemLog("TV tarea: inicio · fuente=" + sourceKey)
    m.liveLocalTask.control = "RUN"
end sub

sub OnLiveLocalTaskResult(event as Object)
    if m.NAV = invalid then return
    if m.navIdx < 0 or m.navIdx >= m.NAV.Count() then return
    task = invalid
    if m.liveGuideCancelledTask <> invalid or m.liveGuideActive = true then task = event.GetRoSGNode()
    if m.liveGuideCancelledTask <> invalid
        if task <> invalid
            if task.isSameNode(m.liveGuideCancelledTask)
                m.liveGuideCancelledTask = invalid
                return
            end if
        end if
    end if
    if m.liveGuideActive = true
        if task = invalid or m.liveLocalTask = invalid then return
        if not task.isSameNode(m.liveLocalTask) then return
    end if
    StopLiveLocalWatchdog()
    result = event.GetData()
    m.liveLocalTask = invalid
    channelCount = 0
    categoryCount = 0
    sourceName = "local"
    resultOk = false
    if result <> invalid
        resultOk = (result.ok = true)
        if result.channels <> invalid then channelCount = result.channels.Count()
        if result.categories <> invalid then categoryCount = result.categories.Count()
        if SafeStr(result.source) <> "" then sourceName = SafeStr(result.source)
    end if
    resultFlag = "false"
    if resultOk then resultFlag = "true"
    PraxiProviderLog("TV", "TV TASK: resultado ok=" + resultFlag + " canales=" + channelCount.ToStr() + " categorias=" + categoryCount.ToStr() + " source=" + sourceName)
    PraxiMemLog("TV tarea: fin · canales=" + channelCount.ToStr())
    if result = invalid or result.ok <> true
        m.liveLocalLoaded = false
        m.liveLocalError = "No se pudo cargar la parrilla local."
        if result <> invalid and SafeStr(result.message) <> "" then m.liveLocalError = SafeStr(result.message)
        if m.liveGuideActive = true
            ShowLiveSourceFailed("error")
        else
            SetGridError("TV en vivo", m.liveLocalError)
        end if
        return
    end if
    if m.liveGuideActive = true
        loadedKey = SafeStr(result.sourceKey)
        if loadedKey = "" then loadedKey = SafeStr(m.livePendingSource)
        LiveGuideStoreSource(loadedKey, result)
        m.liveLocalLoaded = true
        if loadedKey <> "" and loadedKey = SafeStr(m.livePendingSource)
            OpenLivePendingSelection()
        else
            HideLiveEntryOverlay("resultado")
        end if
        return
    end if
    m.allPortalLiveChannels = result.channels
    if m.allPortalLiveChannels = invalid then m.allPortalLiveChannels = []
    m.liveChannelsByCategory = {}
    m.liveChannelsById = {}
    if result.channelIndexes <> invalid
        if result.channelIndexes.byCategory <> invalid then m.liveChannelsByCategory = result.channelIndexes.byCategory
        if result.channelIndexes.byId <> invalid then m.liveChannelsById = result.channelIndexes.byId
    end if
    m.liveGuideCategoryData = result.categories
    if m.liveGuideCategoryData = invalid then m.liveGuideCategoryData = []
    m.liveLocalLoaded = true
    StartLiveChannelProbe(true)
end sub

sub ShowLiveChannelSearchDialog()
    dlg = CreateObject("roSGNode", "PraxiKeyboard")
    dlg.title = "Buscar canales de TV"
    dlg.buttons = ["Buscar", "Cancelar"]
    m.liveSearchText = ""
    if m.lastLiveSearch <> invalid
        dlg.text = m.lastLiveSearch
        m.liveSearchText = m.lastLiveSearch
    end if
    m.liveSearchCancel = false
    m.liveSearchDlg = dlg
    dlg.ObserveField("text", "OnLiveSearchText")
    dlg.ObserveField("buttonSelected", "OnLiveSearchButton")
    dlg.ObserveField("wasClosed", "OnLiveSearchClosed")
    dlg.callFunc("Open", m.top.GetScene().focusedChild)
    m.top.GetScene().dialog = dlg
end sub

sub OnLiveSearchText(event as Object)
    m.liveSearchText = SafeStr(event.GetData())
end sub

sub OnLiveSearchButton(event as Object)
    if event.GetData() = 1 then m.liveSearchCancel = true
    if m.liveSearchDlg <> invalid then m.liveSearchDlg.close = true
end sub

sub OnLiveSearchClosed(event as Object)
    term = m.liveSearchText
    cancel = m.liveSearchCancel
    m.liveSearchDlg = invalid
    if not cancel and term <> invalid and Len(term.Trim()) > 0
        RunLiveChannelSearch(term.Trim())
    else if m.liveGuideGrid <> invalid
        m.liveGuideGrid.SetFocus(true)
    else
        m.top.SetFocus(true)
    end if
end sub

sub RunLiveChannelSearch(term as String)
    m.lastLiveSearch = term
    m.liveSearchProbeMode = true
    m.liveActivePopularCategory = ""
    cache = invalid
    cache = LiveSourceCacheGet("all")
    if cache = invalid
        RequestLiveSelection("all", "liveSearch", m.liveGuideSelectedIndex)
        return
    end if
    m.allPortalLiveChannels = cache.channels
    m.liveChannelsByCategory = cache.byCategory
    m.liveChannelsById = cache.byId
    m.categories = []
    m.catIdx = 0
    m.liveEntryTitle.text = "Preparando la búsqueda"
    m.liveEntrySubtitle.text = "Estamos cargando el contenido, por favor espera."
    ShowLiveEntryOverlay()
    OpenLiveChannelList("Resultados: " + term, m.liveGuideSelectedIndex)
end sub

sub LoadLacartoonsCatalog(lacCat as String, query as String)
    if m.lacTask <> invalid then m.lacTask.control = "STOP"
    m.lacTask = CreateObject("roSGNode", "LacartoonsTask")
    if m.lacTask = invalid
        LoadStaticHdCatalog(true, query)
        return
    end if
    m.lacTask.operation = "catalog"
    m.lacTask.categoryFilter = lacCat
    m.lacTask.searchQuery = query
    m.lacTask.ObserveField("result", "OnLacartoonsCatalogResp")
    m.lacTask.control = "RUN"
end sub

sub OnLacartoonsCatalogResp(event as Object)
    res = event.GetData()
    items = []
    if res <> invalid and res.items <> invalid then items = res.items
    m.items = items
    m.vodTotal = items.Count()
    m.vodLoadingMore = false
    m.gridIdx = 0
    m.rowOffset = 0
    m.gridState = Tern(items.Count() > 0, "ready", "empty")
    RenderHeader() : RenderGrid()
    MaybeEnterPending()
end sub

sub OnLacartoonsEpisodesResp(event as Object)
    taskNode = event.GetRoSGNode()
    if taskNode = invalid or m.detailTask = invalid then return
    if not taskNode.isSameNode(m.detailTask) then return
    res = event.GetData()
    if res <> invalid
        if SafeStr(res.enrichedPoster) <> "" and m.vodDetailSeries <> invalid
            m.vodDetailSeries.posterUrl = SafeStr(res.enrichedPoster)
            m.vodDetailSeries.showPosterUrl = SafeStr(res.enrichedPoster)
        end if
        if SafeStr(res.enrichedSynopsis) <> "" and m.vodDetailData <> invalid
            m.vodDetailData.synopsis = SafeStr(res.enrichedSynopsis)
        end if
    end if
    if res <> invalid and res.ok = true and res.seasons <> invalid and res.seasons.Count() > 0
        m.vodDetailSeasons = res.seasons
        m.vodDetailLoading = false
        RenderVodDetail()
        return
    end if
    sTitle = ""
    sTmdb = ""
    sJk = ""
    sOrig = ""
    if m.vodDetailSeries <> invalid
        sTitle = SafeStr(m.vodDetailSeries.cleanTitle)
        sTmdb = SafeStr(m.vodDetailSeries.tmdbId)
        sJk = SafeStr(m.vodDetailSeries.jkSlug)
        sOrig = SafeStr(m.vodDetailSeries.originalTitle)
        if sTitle = "" then sTitle = SafeStr(m.vodDetailSeries.name)
    end if
    if sTitle <> ""
        BridgeSerieEpisodesToH264(sTitle, sOrig, sTmdb, sJk)
        return
    end if
    m.vodDetailLoading = false
    RenderVodDetail()
end sub

sub StartLacartoonsEpPlayback(it as Object)
    if m.lacResolveTask <> invalid then m.lacResolveTask.control = "STOP"
    m.lacResolveTask = CreateObject("roSGNode", "LacartoonsTask")
    m.lacResolveTask.operation = "resolve"
    m.lacResolveTask.episodeUrl = SafeStr(it.episodeUrl)
    m.lacResolveTask.tmdbId = SafeStr(it.tmdbId)
    m.lacResolveTask.jkSlug = SafeStr(it.jkSlug)
    m.lacResolveTask.seasonNumber = AsInt(it.seasonNumber)
    m.lacResolveTask.episodeNumber = AsInt(it.episodeNumber)
    m.lacResolveTask.serieTitle = SafeStr(it.cleanTitle)
    m.lacResolveTask.originalTitle = SafeStr(it.originalTitle)
    m.lacResolveTask.ObserveField("result", "OnLacartoonsResolveResp")
    m.lacResolveTask.control = "RUN"
end sub

sub OnLacartoonsResolveResp(event as Object)
    if m.vodErrorActive then return
    res = event.GetData()
    if res <> invalid and res.ok = true and SafeStr(res.url) <> ""
        refHdr = SafeStr(res.referer)
        if refHdr = "" then refHdr = "https://www.lacartoons.com/"
        m.player.vodHeaders = { Referer: refHdr, "User-Agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36" }
        m.player.vodTitle = SafeStr(m.player.channelName)
        m.player.vodUrl = SafeStr(res.url)
        return
    end if
    if m.lastVodPlaybackItem <> invalid
        it = m.lastVodPlaybackItem
        epUse = AsInt(it.episodeNumber)
        if SafeStr(it.jkSlug) <> "" and AsInt(it.globalEpisode) > 0
            epUse = AsInt(it.globalEpisode)
        end if
        wfItem = {
            kind: "episode",
            provider: Tern(SafeStr(it.jkSlug) <> "", "jkanime", "multirepo"),
            tmdbId: SafeStr(it.tmdbId),
            providerTmdbId: SafeStr(it.tmdbId),
            jkSlug: SafeStr(it.jkSlug),
            providerSlug: SafeStr(it.jkSlug),
            title: SafeStr(it.name),
            seriesTitle: SafeStr(it.cleanTitle),
            originalTitle: SafeStr(it.originalTitle),
            season: AsInt(it.seasonNumber),
            episode: epUse
        }
        StartOnlineHdPlayback({
            kind: "episode",
            provider: Tern(SafeStr(it.jkSlug) <> "", "jkanime", "multirepo"),
            _hdRawItem: wfItem
        })
    else
        ShowVodPlaybackError(false)
    end if
end sub

function CleanSearchTitleForBridge(rawTitle as String) as String
    t = rawTitle
    bracketPos = Instr(1, t, "[")
    if bracketPos > 1 then t = Left(t, bracketPos - 1)
    parenPos = Instr(1, t, "(")
    if parenPos > 1 then t = Left(t, parenPos - 1)
    return t.Trim()
end function

sub BridgePortalItemToH264(it as Object, isSeriesMode as Boolean)
    rawName = SafeStr(it.cleanTitle)
    if rawName = "" and m.vodDetailSeries <> invalid and isSeriesMode
        rawName = SafeStr(m.vodDetailSeries.name)
    end if
    if rawName = "" then rawName = SafeStr(it.name)
    q = CleanSearchTitleForBridge(rawName)
    sNum = AsInt(EpisodeSeasonKey(it))
    if sNum <= 0 then sNum = 1
    eNum = AsInt(EpisodeNumberText(it))
    if eNum <= 0 then eNum = 1

    wfRaw = {
        kind: Tern(isSeriesMode, "episode", "movie"),
        provider: "multirepo",
        tmdbId: SafeStr(it.tmdbId),
        providerTmdbId: SafeStr(it.tmdbId),
        title: q,
        seriesTitle: q,
        originalTitle: SafeStr(it.originalTitle),
        season: sNum,
        episode: eNum
    }
    StartOnlineHdPlayback({
        kind: Tern(isSeriesMode, "episode", "movie"),
        provider: "multirepo",
        _hdRawItem: wfRaw
    })
end sub

sub BridgeSerieEpisodesToH264(title as String, origTitle as String, tmdbId as String, jkSlug as String)
    q = CleanSearchTitleForBridge(title)
    if m.detailTask <> invalid then m.detailTask.control = "STOP"
    hdTask = CreateObject("roSGNode", "HdCatalogTask")
    hdTask.operation = "tmdb_meta"
    hdTask.kind = "series"
    hdTask.provider = Tern(jkSlug <> "", "jkanime", "multirepo")
    hdTask.item = {
        kind: "series",
        provider: Tern(jkSlug <> "", "jkanime", "multirepo"),
        tmdbId: tmdbId,
        providerTmdbId: tmdbId,
        jkSlug: jkSlug,
        providerSlug: jkSlug,
        title: q,
        originalTitle: origTitle
    }
    m.detailTask = hdTask
    m.detailTask.ObserveField("result", "OnHdDetailResp")
    m.detailTask.control = "RUN"
end sub

' ---------- Películas (build 302): campo de búsqueda, foco animado y caché de opciones ----------
function FxIsMovies()
    if m.NAV = invalid then return false
    if m.navIdx < 0 then return false
    if m.navIdx >= m.NAV.Count() then return false
    return (m.NAV[m.navIdx].id = "framextv")
end function

function FxFocusScale()
    return 1.06
end function

function FxFocusMs()
    return 500.0
end function

function FxNowMs()
    if m.fxClock = invalid then m.fxClock = CreateObject("roTimespan")
    return m.fxClock.TotalMilliseconds()
end function

function FxNowSeconds()
    dt = CreateObject("roDateTime")
    return dt.AsSeconds()
end function

function FxNodeScale(node as Object)
    sc = node.scale
    if sc = invalid then return 1.0
    return sc[0]
end function

' Transición de escala outCubic de 0.50 s. Siempre parte de la escala actual del nodo,
' así que una pulsación nueva redirige la transición sin saltos.
sub FxTweenTo(node as Object, target)
    if node = invalid then return
    startScale = FxNodeScale(node)
    kept = []
    for each tw in m.fxTweens
        if not tw.node.isSameNode(node) then kept.Push(tw)
    end for
    delta = startScale - target
    if delta < 0 then delta = -delta
    if delta < 0.001
        node.scale = [target, target]
        m.fxTweens = kept
        if kept.Count() = 0 and m.fxScaleTimer <> invalid then m.fxScaleTimer.control = "stop"
        return
    end if
    kept.Push({ node: node, startScale: startScale, endScale: target, t0: FxNowMs() })
    m.fxTweens = kept
    if m.fxScaleTimer <> invalid then m.fxScaleTimer.control = "start"
end sub

sub OnFxScaleTick(event as Object)
    if m.fxClock = invalid then return
    now = FxNowMs()
    kept = []
    for each tw in m.fxTweens
        p = (now - tw.t0) / FxFocusMs()
        s = tw.endScale
        if p < 1.0
            q = 1.0 - p
            s = tw.startScale + (tw.endScale - tw.startScale) * (1.0 - q * q * q)
            kept.Push(tw)
        end if
        tw.node.scale = [s, s]
    end for
    m.fxTweens = kept
    if kept.Count() = 0 and m.fxScaleTimer <> invalid then m.fxScaleTimer.control = "stop"
end sub

sub FxClearTweens()
    m.fxTweens = []
    if m.fxScaleTimer <> invalid then m.fxScaleTimer.control = "stop"
end sub

sub FxSetFieldFocus(focused as Boolean)
    if m.fxSearchField = invalid then return
    if m.fxSearchPillIdle <> invalid then m.fxSearchPillIdle.visible = (focused = false)
    if m.fxSearchPillFocus <> invalid then m.fxSearchPillFocus.visible = focused
    if m.fxSearchLabel <> invalid
        m.fxSearchLabel.color = Tern(focused, THEME_TEXT(), THEME_MUTED())
    end if
    FxTweenTo(m.fxSearchField, Tern(focused, FxFocusScale(), 1.0))
end sub

' Aplica el foco actual a las carátulas y al campo sin reconstruir la cuadrícula.
sub FxApplyFocus()
    if not FxIsMovies() then return
    FxApplyRowsFocus()
end sub

sub FxMoveFromSearchField(d as String)
    if d = "down" and m.gridState = "ready"
        m.region = "grid"
        FxApplyFocus()
        FocusContentGrid()
    else if d = "left"
        MoveBack()
    end if
end sub

sub OpenFxSearchFromMovies()
    if m.gridState = "ready" and m.items <> invalid and m.items.Count() > 0
        m.fxSnap = { items: m.items, vodTotal: m.vodTotal, vodPage: m.vodPage, gridIdx: m.gridIdx, rowOffset: m.rowOffset }
    else
        m.fxSnap = invalid
    end if
    StopHdCatalogTask()
    m.vodLoadingMore = false
    m.fxReturnToMovies = true
    OpenSearchScreen()
    if m.section <> "search"
        m.fxReturnToMovies = false
        m.fxSnap = invalid
        if m.gridState = "loading" then LoadItemsForCurrentCategory()
    end if
end sub

' Al cerrar Buscar abierto desde Películas se vuelve a la misma cuadrícula, no a la pantalla principal.
sub FxRestoreMoviesAfterSearch()
    idx = NavIndexOf("framextv")
    if idx < 0
        m.top.SetFocus(true)
        m.region = "grid"
        MoveBack()
        return
    end if
    snap = m.fxSnap
    m.fxSnap = invalid
    m.navIdx = idx
    m.navCursor = idx
    m.section = "framextv"
    m.categories = m.FRAMEXTV_MOVIES
    m.catIdx = 0
    m.seriesMode = false
    m.region = "fxsearch"
    m.top.SetFocus(true)
    SyncMenuVisibility()
    RenderHeader()
    RenderCategories()
    if snap <> invalid
        m.items = snap.items
        m.vodTotal = snap.vodTotal
        m.vodPage = snap.vodPage
        m.vodLoadingMore = false
        m.gridIdx = snap.gridIdx
        m.rowOffset = snap.rowOffset
        m.gridState = "ready"
        RenderGrid()
        FxApplyFocus()
    else
        LoadItemsForCurrentCategory()
        FxApplyFocus()
    end if
end sub

sub FxRenderMovieBackdrop(g as Object)
    backdrop = g.CreateChild("Poster")
    SetRemotePoster(backdrop, 1920, 1080, PosterImageUrl(m.vodDetailItem, 360))
    backdrop.loadDisplayMode = "scaleToZoom"
    backdrop.opacity = 0.35
    shade = g.CreateChild("Rectangle")
    shade.width = 1920 : shade.height = 1080
    shade.color = "0x0D242AE0"
end sub

sub StopHdCatalogTask()
    if m.hdCatTask <> invalid
        m.hdCatTask.cancelRequested = true
        m.hdCatTask.UnobserveField("result")
        m.hdCatTask.control = "STOP"
    end if
    m.hdCatTask = invalid
end sub

' Caché de opciones de reproducción por título durante 10 minutos (solo búsquedas completas).
function FxOptionCacheHit(key as String)
    if m.hdOptionCache = invalid then return false
    if not m.hdOptionCache.DoesExist(key) then return false
    entry = m.hdOptionCache[key]
    if entry.done <> true then return false
    return (FxNowSeconds() - entry.at) < 600
end function

sub FxOptionCacheStart(key as String)
    if m.hdOptionCache = invalid then m.hdOptionCache = {}
    m.hdOptionCache[key] = { at: FxNowSeconds(), done: false, items: [] }
end sub

sub FxOptionCachePush(raw as Object)
    key = SafeStr(m.hdOptionKey)
    if key = "" or m.hdOptionCache = invalid then return
    if not m.hdOptionCache.DoesExist(key) then return
    m.hdOptionCache[key].items.Push(raw)
end sub

sub FxOptionCacheDone()
    key = SafeStr(m.hdOptionKey)
    if key = "" or m.hdOptionCache = invalid then return
    if m.hdOptionCache.DoesExist(key) then m.hdOptionCache[key].done = true
end sub

sub FxOptionCacheApply(key as String)
    entry = m.hdOptionCache[key]
    if m.vodDetailSources = invalid then m.vodDetailSources = []
    for each raw in entry.items
        opt = ConvertHdOnlineItem(raw)
        alreadyExists = false
        for each current in m.vodDetailSources
            if SafeStr(current.provider) = SafeStr(opt.provider) then alreadyExists = true : exit for
        end for
        if not alreadyExists then m.vodDetailSources.Push(opt)
    end for
    SortVodDetailSources()
end sub

sub LoadStaticHdCatalog(isSeriesSection as Boolean, query as String)
    raw = ReadAsciiFile("pkg:/data/hd-library.json")
    parsed = ParseJSON(raw)
    out = []
    q = LCase(query.Trim())
    if parsed <> invalid
        srcList = Tern(isSeriesSection, parsed.series, parsed.movies)
        if srcList <> invalid
            for each entry in srcList
                title = SafeStr(entry.title)
                desc = SafeStr(entry.description)
                if q = "" or Instr(1, LCase(title + " " + desc), q) > 0
                    out.Push({
                        id: SafeStr(entry.id),
                        contentId: SafeStr(entry.id),
                        name: title + " [1080p]",
                        posterUrl: SafeStr(entry.poster),
                        showPosterUrl: SafeStr(entry.poster),
                        directUrl: SafeStr(entry.directUrl),
                        synopsis: desc,
                        releaseYear: SafeStr(entry.year),
                        kind: Tern(isSeriesSection, "series", "movie"),
                        programType: Tern(isSeriesSection, "teleplay", "movie"),
                        videoCodec: "H.264/AVC",
                        resolution: "1080p FHD",
                        _isHdStatic: true
                    })
                end if
            end for
        end if
    end if
    m.items = out
    m.vodTotal = out.Count()
    m.vodLoadingMore = false
    m.gridIdx = 0
    m.rowOffset = 0
    m.gridState = Tern(out.Count() > 0, "ready", "empty")
    RenderHeader() : RenderGrid()
end sub

sub LoadTmdbDiscoverCatalog(mode as String, isSeriesSection as Boolean, page as Integer, genreId as String)
    StopHdCatalogTask()
    m.hdCatTask = CreateObject("roSGNode", "HdCatalogTask")
    if m.hdCatTask = invalid
        LoadStaticHdCatalog(isSeriesSection, "")
        return
    end if
    m.hdCatTask.operation = "tmdb_discover"
    m.hdCatTask.kind = Tern(isSeriesSection, "series", "movie")
    m.hdCatTask.provider = mode
    m.hdCatTask.providerStartIndex = 0
    if mode = "framextv_movies" then m.hdCatTask.providerStartIndex = m.framextvMovieProviderStartIndex
    m.hdCatTask.query = genreId
    m.hdCatTask.skip = (page - 1) * 20
    m.hdCatTask.ObserveField("result", "OnOnlineHdCatalogResp")
    m.hdCatTask.control = "RUN"
end sub

function ConvertHdOnlineItem(raw as Object) as Object
    knd = SafeStr(raw.kind)
    badge = "1080p"
    if SafeStr(raw.provider) = "jkanime"
        badge = "JKAnime 1080p"
    end if
    tId = SafeStr(raw.tmdbId)
    if tId = "" then tId = SafeStr(raw.providerTmdbId)
    return {
        id: SafeStr(raw.id),
        contentId: SafeStr(raw.id),
        tmdbId: tId,
        jkSlug: SafeStr(raw.jkSlug),
        name: SafeStr(raw.title),
        cleanTitle: SafeStr(raw.title),
        sourceBadge: badge,
        audioLanguage: SafeStr(raw.audioLanguage),
        originalTitle: SafeStr(raw.originalTitle),
        posterUrl: SafeStr(raw.poster),
        showPosterUrl: SafeStr(raw.poster),
        backdropUrl: SafeStr(raw.background),
        synopsis: SafeStr(raw.description),
        releaseYear: SafeStr(raw.year),
        kind: knd,
        programType: Tern(knd = "series", "teleplay", "movie"),
        provider: SafeStr(raw.provider),
        sourceOptions: raw.sourceOptions,
        videoCodec: "H.264/AVC",
        resolution: "1080p FHD",
        _isHdOnline: true,
        _hdRawItem: raw
    }
end function

sub OnOnlineHdCatalogResp(event as Object)
    taskNode = event.GetRoSGNode()
    if taskNode = invalid or m.hdCatTask = invalid then return
    if not taskNode.isSameNode(m.hdCatTask) then return
    res = event.GetData()
    m.vodLoadingMore = false
    if res = invalid or res.ok <> true or res.items = invalid or res.items.Count() = 0
        m.shuffleVodInitialPage = false
        m.items = []
        m.vodLoadingMore = false
        m.gridState = "empty"
        RenderHeader() : RenderGrid()
        MaybeEnterPending()
        return
    end if
    catalogItems = res.items
    if m.shuffleVodInitialPage = true
        catalogItems = ShuffleHdCatalogItems(res.items)
        m.shuffleVodInitialPage = false
    end if
    for each raw in catalogItems
        m.items.Push(ConvertHdOnlineItem(raw))
    end for
    if m.items.Count() = 0
        m.gridState = "empty"
        RenderHeader() : RenderGrid()
        return
    end if
    if res.hasMore = true
        m.vodTotal = m.items.Count() + 20
    else
        m.vodTotal = m.items.Count()
    end if
    m.gridState = Tern(m.items.Count() > 0, "ready", "empty")
    RenderHeader() : RenderGrid()
    MaybeEnterPending()
end sub


function ShuffleHdCatalogItems(items as Object) as Object
    shuffled = []
    for each item in items
        shuffled.Push(item)
    end for
    if shuffled.Count() > 1
        for i = shuffled.Count() - 1 to 1 step -1
            j = Rnd(i + 1) - 1
            swapItem = shuffled[i]
            shuffled[i] = shuffled[j]
            shuffled[j] = swapItem
        end for
    end if
    return shuffled
end function


' Identidad estable de una película: TMDB primero; título y año como alternativa.
function HdOnlineCatalogIdentity(it as Object) as String
    raw = it
    if it._hdRawItem <> invalid then raw = it._hdRawItem
    kind = SafeStr(raw.kind)
    tmdbId = SafeStr(raw.tmdbId)
    if tmdbId = "" then tmdbId = SafeStr(raw.providerTmdbId)
    if tmdbId <> "" then return kind+"|tmdb|"+tmdbId
    rawTitle = SafeStr(raw.title).Trim()
    year = SafeStr(raw.year)
    yearMatch = CreateObject("roRegex","\\(([0-9]{4})\\)","").Match(rawTitle)
    if year = "" and yearMatch.Count() > 1 then year = yearMatch[1]
    title = CreateObject("roRegex","\\s*[\\(\\[][^\\)\\]]*[\\)\\]]","").ReplaceAll(rawTitle,"")
    title = LCase(title.Trim())
    for each pair in [["á","a"],["é","e"],["í","i"],["ó","o"],["ú","u"],["ü","u"],["ñ","n"]]
        title = title.Replace(pair[0],pair[1])
    end for
    title = CreateObject("roRegex","[^a-z0-9]","").ReplaceAll(title,"")
    if title = "" then return ""
    return kind+"|"+title+"|"+year
end function

function HdProviderPriority(provider as String) as Integer
    p = LCase(SafeStr(provider))
    if p = "lamovie" then return 0
    if p = "allcalidad" then return 1
    if p = "cinecalidad" then return 2
    if p = "seriesmetro" then return 3
    if p = "cinehax" then return 4
    return 99
end function

' El metadato de audio del catálogo es lo único conocido al ordenar; la pista real se confirma al reproducir.
function VodSourceAudioIsForeign(item as Dynamic) as Boolean
    value = LCase(SafeStr(item.audioLanguage)).Replace("_", "-").Trim()
    if value = "" then return false
    if IsSpanishAudioLabel(value) then return false
    for each part in value.Replace("/", ",").Split(",")
        if IsSpanishAudioLabel(part.Trim()) then return false
    end for
    return true
end function

function VodSourceRank(item as Dynamic) as Integer
    rank = HdProviderPriority(SafeStr(item.provider))
    if VodSourceAudioIsForeign(item) then rank = rank + 100
    return rank
end function

sub SortVodDetailSources()
    if m.vodDetailSources = invalid or m.vodDetailSources.Count() < 2 then return
    selectedProvider = ""
    if m.vodDetailSourceIdx >= 0 and m.vodDetailSourceIdx < m.vodDetailSources.Count()
        selectedProvider = SafeStr(m.vodDetailSources[m.vodDetailSourceIdx].provider)
    end if
    for i = 0 to m.vodDetailSources.Count()-2
        for j = i+1 to m.vodDetailSources.Count()-1
            if VodSourceRank(m.vodDetailSources[j]) < VodSourceRank(m.vodDetailSources[i])
                swapItem = m.vodDetailSources[i]
                m.vodDetailSources[i] = m.vodDetailSources[j]
                m.vodDetailSources[j] = swapItem
            end if
        end for
    end for
    m.vodDetailSourceIdx = 0
    if selectedProvider <> ""
        for i = 0 to m.vodDetailSources.Count()-1
            if SafeStr(m.vodDetailSources[i].provider) = selectedProvider
                m.vodDetailSourceIdx = i
                exit for
            end if
        end for
    end if
end sub

sub StartHdMovieOptionSearch(item as Object)
    key = HdOnlineCatalogIdentity(item)
    if key = "" or item._hdRawItem = invalid then return
    if m.hdOptionKey = key and m.hdOptionTasks <> invalid and m.hdOptionTasks.Count() > 0 then return
    if FxOptionCacheHit(key)
        StopHdOptionTasks()
        FxOptionCacheApply(key)
        RenderVodDetail()
        return
    end if
    StopHdOptionTasks()
    seq = 1
    if m.hdOptionSeq <> invalid then seq = m.hdOptionSeq + 1
    m.hdOptionSeq = seq
    m.hdOptionKey = key
    FxOptionCacheStart(key)
    m.hdOptionRequestId = seq.ToStr()
    m.hdOptionTasks = []
    m.hdOptionExpectedCount = 0
    m.hdOptionRespondedCount = 0
    m.hdOptionSuccessCount = 0
    raw = item._hdRawItem

    ' Preparar todas las tareas antes de iniciarlas para que el indicador
    ' refleje el conjunto completo de proveedores pendientes.
    for each prov in ["lamovie", "allcalidad", "cinecalidad", "seriesmetro", "cinehax"]
        if prov <> SafeStr(raw.provider)
            t = CreateObject("roSGNode", "HdCatalogTask")
            if t <> invalid
                t.operation = "movie_option"
                t.kind = "movie"
                t.provider = prov
                t.item = raw
                t.requestId = m.hdOptionRequestId
                t.ObserveField("result", "OnHdOptionResp")
                m.hdOptionTasks.Push(t)
            else
                PraxiProviderLog(prov, "No se pudo crear tarea", "Peliculas")
            end if
        end if
    end for

    m.hdOptionExpectedCount = m.hdOptionTasks.Count()
    for each optionTask in m.hdOptionTasks
        PraxiProviderLog(SafeStr(optionTask.provider), "Búsqueda iniciada", "Peliculas")
    end for
    if m.hdOptionTasks.Count() > 0 then RenderVodDetail()
    for each optionTask in m.hdOptionTasks
        optionTask.control = "RUN"
    end for
end sub

sub StopHdOptionTasks()
    if m.hdOptionTasks <> invalid
        for each t in m.hdOptionTasks
            if t <> invalid then t.control = "STOP"
        end for
    end if
    m.hdOptionTasks = []
    m.hdOptionRequestId = ""
end sub

sub OnHdOptionResp(event as Object)
    taskNode = event.GetRoSGNode()
    wasActive = false
    if taskNode <> invalid and m.hdOptionTasks <> invalid
        remainingTasks = []
        for each activeTask in m.hdOptionTasks
            if activeTask <> invalid and activeTask.isSameNode(taskNode)
                wasActive = true
            else if activeTask <> invalid
                remainingTasks.Push(activeTask)
            end if
        end for
        m.hdOptionTasks = remainingTasks
    end if
    res = event.GetData()
    if not wasActive then return

    m.hdOptionRespondedCount = m.hdOptionRespondedCount + 1
    taskProvider = ""
    if taskNode <> invalid then taskProvider = SafeStr(taskNode.provider)
    responseOk = false
    if res <> invalid
        if SafeStr(res.provider) <> "" then taskProvider = SafeStr(res.provider)
        responseOk = (res.ok = true)
    end if
    if responseOk then m.hdOptionSuccessCount = m.hdOptionSuccessCount + 1
    PraxiProviderLog(taskProvider, "Respuesta ok=" + responseOk.ToStr() + " (" + m.hdOptionRespondedCount.ToStr() + "/" + m.hdOptionExpectedCount.ToStr() + ")")
    if responseOk then PraxiProviderLog(taskProvider, "Fuente disponible")

    if res = invalid or SafeStr(res.requestId) <> SafeStr(m.hdOptionRequestId)
        if m.vodDetailMode = "movie" then RenderVodDetail()
        return
    end if
    if res.ok = true and res.item <> invalid
        FxOptionCachePush(res.item)
    end if
    if res.ok = true and res.item <> invalid and m.vodDetailMode = "movie" and m.vodDetailSources <> invalid
        opt = ConvertHdOnlineItem(res.item)
        alreadyExists = false
        for each current in m.vodDetailSources
            if SafeStr(current.provider) = SafeStr(opt.provider) then alreadyExists = true : exit for
        end for
        if not alreadyExists then m.vodDetailSources.Push(opt)
        SortVodDetailSources()
    end if
    if m.hdOptionTasks.Count() = 0
        if m.hdOptionSuccessCount > 0 then FxOptionCacheDone()
        PraxiProviderLog(taskProvider, "Búsqueda finalizada; " + m.hdOptionSuccessCount.ToStr() + " fuentes disponibles de " + m.hdOptionExpectedCount.ToStr())
    end if
    if m.vodDetailMode = "movie" then RenderVodDetail()
end sub

sub OnHdDetailResp(event as Object)
    taskNode = event.GetRoSGNode()
    if taskNode = invalid or m.detailTask = invalid then return
    if not taskNode.isSameNode(m.detailTask) then return
    res = event.GetData()
    if res <> invalid and res.ok = true and res.item <> invalid
        it = res.item
        m.vodDetailData = {
            synopsis: SafeStr(it.description),
            releaseYear: SafeStr(it.year),
            videoCodec: "H.264/AVC",
            resolution: "1080p FHD · Sin Anuncios",
            audioLanguage: SafeStr(it.audioLanguage)
        }
        if m.vodDetailMode = "series" and it.seasons <> invalid
            m.vodDetailSeriesData = m.vodDetailData
            seasonsOut = []
            for each s in it.seasons
                epsOut = []
                if s.episodes <> invalid
                    for each ep in s.episodes
                        tId = SafeStr(ep.tmdbId)
                        if tId = "" then tId = SafeStr(ep.providerTmdbId)
                        epsOut.Push({
                            id: SafeStr(ep.id),
                            contentId: SafeStr(ep.id),
                            tmdbId: tId,
                            jkSlug: SafeStr(ep.jkSlug),
                            name: SafeStr(ep.title),
                            cleanTitle: SafeStr(ep.seriesTitle),
                            originalTitle: SafeStr(ep.originalTitle),
                            posterUrl: Tern(SafeStr(ep.poster) <> "", SafeStr(ep.poster), FirstImageUrl(m.vodDetailSeries)),
                            showPosterUrl: Tern(SafeStr(ep.poster) <> "", SafeStr(ep.poster), FirstImageUrl(m.vodDetailSeries)),
                            synopsis: SafeStr(ep.description),
                            releaseYear: SafeStr(ep.year),
                            seasonNumber: SafeStr(ep.season),
                            episodeNumber: SafeStr(ep.episode),
                            kind: "episode",
                            provider: SafeStr(ep.provider),
                            videoCodec: "H.264/AVC",
                            resolution: "1080p FHD",
                            _isHdOnline: true,
                            _hdRawItem: ep
                        })
                    end for
                end if
                if epsOut.Count() > 0
                    seasonsOut.Push({
                        key: SafeStr(s.number),
                        name: "Temporada " + SafeStr(s.number),
                        episodes: epsOut
                    })
                end if
            end for
            m.vodDetailSeasons = seasonsOut
        end if
    end if
    m.vodDetailLoading = false
    RenderVodDetail()
end sub

sub StartOnlineHdPlayback(it as Object)
    StartOnlineHdPlaybackWithAttempt(it, 0)
end sub

sub StartOnlineHdPlaybackWithAttempt(it as Object, attemptNum as Integer)
    if m.hdResolveTask <> invalid then m.hdResolveTask.control = "STOP"
    m.player.vodHeaders = invalid
    m.player.streamFormat = ""
    m.hdResolveTask = CreateObject("roSGNode", "HdCatalogTask")
    if m.hdResolveTask = invalid
        ShowVodPlaybackError(false)
        return
    end if
    m.hdResolveTask.operation = "waterfall_resolve"
    m.hdResolveTask.kind = Tern(SafeStr(it.kind) = "episode", "episode", "movie")
    m.hdResolveTask.provider = SafeStr(it.provider)
    m.hdResolveTask.item = it._hdRawItem
    m.hdResolveTask.attempt = attemptNum
    m.hdResolveTask.ObserveField("result", "OnHdResolveResp")
    m.hdResolveTask.control = "RUN"
end sub

sub OnHdResolveResp(event as Object)
    taskNode = event.GetRoSGNode()
    if taskNode = invalid or m.hdResolveTask = invalid then return
    if not taskNode.isSameNode(m.hdResolveTask) then return
    if m.vodErrorActive then return
    res = event.GetData()
    if res = invalid or res.ok <> true or SafeStr(res.url) = ""
        if TryAutoBridgeVodOnError() then return
        ShowVodPlaybackError(false)
        return
    end if
    m.player.statusMessage = ""
    playbackHeaders = {}
    if type(res.mediaHeaders) = "roAssociativeArray"
        for each headerName in res.mediaHeaders
            playbackHeaders[headerName] = res.mediaHeaders[headerName]
        end for
    end if
    if SafeStr(playbackHeaders["User-Agent"]) = ""
        playbackHeaders["User-Agent"] = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36"
    end if
    m.player.vodHeaders = playbackHeaders
    m.player.streamFormat = "hls"
    m.player.vodTitle = SafeStr(m.player.channelName)
    m.player.vodUrl = SafeStr(res.url)
end sub


' Diagnóstico de memoria (build 338): memoria disponible de la app con roAppMemoryMonitor (KB, % de uso y límite de primer plano).
' El límite requiere Roku OS 13.0 o superior; en versiones anteriores el registro indica "no disponible".
sub PraxiMemLog(stage as String)
    detail = "no disponible"
    osMajor = 0
    di = CreateObject("roDeviceInfo")
    if di <> invalid
        osVersion = di.GetOSVersion()
        if osVersion <> invalid then osMajor = Val(SafeStr(osVersion.major))
    end if
    if osMajor >= 13
        mon = CreateObject("roAppMemoryMonitor")
        if mon <> invalid
            detail = "disponible=" + PraxiMemNumText(mon.GetChannelAvailableMemory()) + " KB · uso=" + PraxiMemNumText(mon.GetMemoryLimitPercent()) + "%"
            lim = mon.GetChannelMemoryLimit()
            if lim <> invalid then detail = detail + " · límiteFG=" + PraxiMemNumText(lim.maxForegroundMemory)
        end if
    end if
    line = "[MEM] " + stage + " · " + detail
    print line
    PraxiAppendTvLogEntry(line)
end sub

function PraxiMemNumText(value as Dynamic) as String
    if value = invalid then return "?"
    return value.ToStr()
end function

sub PraxiProviderLog(providerId as String, message as String, category = "" as String)
    if category = ""
        if UCase(providerId) = "TV"
            category = "TV"
        else if SafeStr(m.vodDetailMode) = "series" or SafeStr(m.vodDetailMode) = "episode"
            category = "Series"
        else
            category = "Peliculas"
        end if
    end if
    sourceCode = ""
    if UCase(providerId) = "TV"
        if m.player <> invalid then sourceCode = SafeStr(m.player.channelCode)
        if Len(sourceCode) > 4 then sourceCode = ""
    else
        sourceCode = PraxiProviderLogCode(providerId)
    end if
    title = ""
    if category = "TV"
        if m.player <> invalid then title = SafeStr(m.player.channelName)
    else if m.lastVodPlaybackItem <> invalid
        title = SafeStr(m.lastVodPlaybackItem.name)
    end if
    if title = "" and m.player <> invalid then title = SafeStr(m.player.channelName)
    line = PraxiHomeLogPrefix(sourceCode, title) + message
    print line
    if category = "TV"
        PraxiAppendTvLogEntry(line)
    else
        PraxiAppendLogEntry(line, category)
    end if
end sub

function PraxiHomeLogPrefix(sourceCode as String, title as String) as String
    if sourceCode = "" then sourceCode = "--"
    if title = "" then title = "--" else title = Left(title, 7)
    return "[" + sourceCode + "] [" + title + "] "
end function

function PraxiLogTimestamp() as String
    dt = CreateObject("roDateTime")
    dt.ToLocalTime()
    return Right("0" + dt.GetDayOfMonth().ToStr(), 2) + "/" + Right("0" + dt.GetMonth().ToStr(), 2) + " " + Right("0" + dt.GetHours().ToStr(), 2) + ":" + Right("0" + dt.GetMinutes().ToStr(), 2) + ":" + Right("0" + dt.GetSeconds().ToStr(), 2)
end function

sub PraxiAppendLogEntry(line as String, category = "Peliculas" as String)
    reg = CreateObject("roRegistrySection", "PraxiLogs")
    seq = 0
    seqText = reg.Read("seq")
    if seqText <> "" then seq = Val(seqText)
    seq = seq + 1
    slot = seq mod 90
    stampedLine = PraxiLogTimestamp() + " " + line
    reg.Write("entry90_" + slot.ToStr(), stampedLine)
    reg.Write("cat90_" + slot.ToStr(), category)
    reg.Write("seq", seq.ToStr())
    reg.Flush()
end sub

sub PraxiAppendTvLogEntry(line as String)
    reg = CreateObject("roRegistrySection", "PraxiTvLogs")
    seq = 0
    seqText = reg.Read("seq")
    if seqText <> "" then seq = Val(seqText)
    seq = seq + 1
    reg.Write("entry_" + (seq mod 200).ToStr(), PraxiLogTimestamp() + " " + PraxiTvLogClean(line))
    reg.Write("seq", seq.ToStr())
    reg.Flush()
end sub

function PraxiTvLogClean(text as String) as String
    out = ""
    for each part in text.Split(" ")
        low = LCase(part)
        if Instr(1, low, "://") = 0 and Instr(1, low, "http") = 0 and Instr(1, low, "direct_multi") = 0
            out = out + part + " "
        end if
    end for
    return out.Trim()
end function


function LiveFavoriteRegion(channel as Object) as String
    if channel = invalid then return ""
    channelId = SafeStr(channel.id)
    lastColon = 0
    for i = 1 to Len(channelId)
        if Mid(channelId, i, 1) = ":" then lastColon = i
    end for
    if lastColon > 0 and lastColon < Len(channelId)
        region = LCase(Mid(channelId, lastColon + 1).Trim())
        if Left(channelId, 4) = "all:" or Left(channelId, 8) = "popular:"
            return region
        end if
        tvgId = SafeStr(channel.tvgId)
        if tvgId <> "" and Left(channelId, Len(tvgId) + 1) = tvgId + ":"
            return region
        end if
        for each known in ["mexico", "argentina", "colombia", "chile", "peru", "venezuela", "ecuador", "usa", "spain", "dominican_republic", "el_salvador", "guatemala", "honduras", "costa_rica", "panama", "uruguay", "paraguay", "bolivia", "brazil", "nicaragua", "cuba", "puerto_rico", "latin_america_south", "latin_america", "central_america", "south_america", "north_america", "latino", "latam"]
            if region = known then return region
        end for
    end if
    return LCase(SafeStr(channel.countryCode).Trim())
end function

function LiveFavoriteNormalizeName(value as String) as String
    low = LCase(value.Trim())
    for each quality in [" hd ", " sd ", " fhd ", " uhd ", " 4k ", " 1080p ", " 720p ", " 2160p "]
        low = low.Replace(quality, " ")
    end for
    low = low.Replace(" hd", " ").Replace(" sd", " ").Replace(" fhd", " ").Replace(" uhd", " ").Replace(" 4k", " ").Replace(" 1080p", " ").Replace(" 720p", " ").Replace(" 2160p", " ")
    low = low.Replace("á", "a").Replace("é", "e").Replace("í", "i").Replace("ó", "o").Replace("ú", "u").Replace("ü", "u").Replace("ñ", "n")
    regions = ["latin america south", "latin america", "central america", "south america", "north america", "latino", "latam", "mexico", "argentina", "colombia", "chile", "peru", "venezuela", "ecuador", "usa", "spain", "espana", "guatemala", "honduras", "el salvador", "costa rica", "panama", "dominican republic", "republica dominicana", "uruguay", "paraguay", "bolivia", "brasil", "brazil", "nicaragua", "cuba", "puerto rico"]
    for each regionSuffix in regions
        suffix = " " + regionSuffix
        if Right(low, Len(suffix)) = suffix
            low = Left(low, Len(low) - Len(suffix)).Trim()
            exit for
        end if
    end for
    for each separator in ["-", "_", ".", "(", ")", "[", "]", ":", "/", "|", ",", "&"]
        low = low.Replace(separator, " ")
    end for
    normalized = ""
    for each token in low.Tokenize(" ")
        word = token.Trim()
        if word <> "" and word <> "hd" and word <> "sd" and word <> "fhd" and word <> "uhd" and word <> "4k" and word <> "1080p" and word <> "720p" and word <> "2160p"
            if normalized <> "" then normalized = normalized + " "
            normalized = normalized + word
        end if
    end for
    if normalized = "sony" then normalized = "sony channel"
    return normalized.Trim()
end function

function LiveFavoriteKey(channel as Object) as String
    if channel = invalid then return ""
    savedKey = SafeStr(channel._favoriteKey)
    if savedKey <> "" then return savedKey
    region = LiveFavoriteRegion(channel)
    name = LiveFavoriteNormalizeName(SafeStr(channel.name))
    if name <> "" then return "name:" + name + ":" + region
    tvgId = LCase(SafeStr(channel.tvgId).Trim())
    if tvgId = "" then tvgId = LCase(SafeStr(channel.channelCode))
    if tvgId = "" then return ""
    return "id:" + tvgId + ":" + region
end function

function LiveFavoriteRecordFromChannel(channel as Object) as Object
    if channel = invalid then return invalid
    key = LiveFavoriteKey(channel)
    if key = "" then return invalid
    return {
        favoriteKey: key,
        name: SafeStr(channel.name),
        tvgId: SafeStr(channel.tvgId),
        region: LiveFavoriteRegion(channel),
        groupTitle: SafeStr(channel.groupTitle),
        categoryName: SafeStr(channel.categoryName),
        countryCode: SafeStr(channel.countryCode),
        logo: FirstImageUrl(channel)
    }
end function

function LiveFavoritesLoad() as Object
    out = []
    reg = PraxiProfileSection()
    if reg = invalid then return out
    count = Val(SafeStr(reg.Read("tv.favorites.count")))
    if count < 0 then count = 0
    for i = 0 to count - 1
        prefix = "tv.favorites.item_" + i.ToStr() + "_"
        key = SafeStr(reg.Read(prefix + "key"))
        name = SafeStr(reg.Read(prefix + "name"))
        if key <> "" and name <> ""
            out.Push({
                favoriteKey: key,
                name: name,
                tvgId: SafeStr(reg.Read(prefix + "tvgId")),
                region: SafeStr(reg.Read(prefix + "region")),
                groupTitle: SafeStr(reg.Read(prefix + "groupTitle")),
                categoryName: SafeStr(reg.Read(prefix + "categoryName")),
                countryCode: SafeStr(reg.Read(prefix + "countryCode")),
                logo: SafeStr(reg.Read(prefix + "logo"))
            })
        end if
    end for
    return out
end function

sub LiveFavoritesSave(records as Object)
    if records = invalid then return
    reg = PraxiProfileSection()
    if reg = invalid then return
    oldCount = Val(SafeStr(reg.Read("tv.favorites.count")))
    if oldCount < 0 then oldCount = 0
    for i = 0 to records.Count() - 1
        prefix = "tv.favorites.item_" + i.ToStr() + "_"
        record = records[i]
        reg.Write(prefix + "key", SafeStr(record.favoriteKey))
        reg.Write(prefix + "name", SafeStr(record.name))
        reg.Write(prefix + "tvgId", SafeStr(record.tvgId))
        reg.Write(prefix + "region", SafeStr(record.region))
        reg.Write(prefix + "groupTitle", SafeStr(record.groupTitle))
        reg.Write(prefix + "categoryName", SafeStr(record.categoryName))
        reg.Write(prefix + "countryCode", SafeStr(record.countryCode))
        reg.Write(prefix + "logo", SafeStr(record.logo))
    end for
    if oldCount > records.Count()
        for i = records.Count() to oldCount - 1
            prefix = "tv.favorites.item_" + i.ToStr() + "_"
            reg.Delete(prefix + "key")
            reg.Delete(prefix + "name")
            reg.Delete(prefix + "tvgId")
            reg.Delete(prefix + "region")
            reg.Delete(prefix + "groupTitle")
            reg.Delete(prefix + "categoryName")
            reg.Delete(prefix + "countryCode")
            reg.Delete(prefix + "logo")
        end for
    end if
    reg.Write("tv.favorites.count", records.Count().ToStr())
    reg.Flush()
end sub

function LiveFavoriteFindIndex(records as Object, key as String) as Integer
    if records = invalid or key = "" then return -1
    for i = 0 to records.Count() - 1
        if SafeStr(records[i].favoriteKey) = key then return i
    end for
    return -1
end function

function LiveFavoriteMatches(record as Object, channel as Object) as Boolean
    if record = invalid or channel = invalid then return false
    favoriteRegion = LCase(SafeStr(record.region))
    channelRegion = LiveFavoriteRegion(channel)
    if favoriteRegion <> "" and channelRegion <> "" and favoriteRegion <> channelRegion then return false
    favoriteId = LCase(SafeStr(record.tvgId).Trim())
    channelId = LCase(SafeStr(channel.tvgId).Trim())
    if favoriteId <> "" and channelId <> "" and favoriteId = channelId then return true
    return LiveFavoriteNormalizeName(SafeStr(record.name)) = LiveFavoriteNormalizeName(SafeStr(channel.name))
end function

function LiveFavoritesFindCurrentChannel(record as Object) as Object
    if record = invalid or m.liveFavoritesSourceChannels = invalid then return invalid
    fallback = invalid
    for each channel in m.liveFavoritesSourceChannels
        if channel <> invalid and LiveFavoriteMatches(record, channel)
            if fallback = invalid then fallback = channel
            if not IsLocked(channel) and not PraxiLiveChannelExcluded(SafeStr(channel.name), "", "")
                if channel.candidateUrls <> invalid and channel.candidateUrls.Count() > 0 then return channel
                fallback = channel
            end if
        end if
    end for
    return fallback
end function

function LiveFavoriteInactiveSnapshot(record as Object) as Object
    if record = invalid then return invalid
    return {
        id: SafeStr(record.favoriteKey),
        name: SafeStr(record.name),
        tvgId: SafeStr(record.tvgId),
        groupTitle: SafeStr(record.groupTitle),
        categoryName: SafeStr(record.categoryName),
        countryCode: SafeStr(record.countryCode),
        showIconUrl: SafeStr(record.logo),
        posterUrl: SafeStr(record.logo),
        candidateUrls: [],
        candidateHeaders: [],
        channelCode: "",
        _favoriteKey: SafeStr(record.favoriteKey),
        _favoriteInactive: true
    }
end function

sub OpenLiveFavoritesList(idx as Integer, cache as Object)
    m.liveFavoritesRecords = LiveFavoritesLoad()
    m.liveFavoritesSourceChannels = []
    if cache <> invalid and cache.channels <> invalid then m.liveFavoritesSourceChannels = cache.channels
    m.liveLocalLoaded = true
    m.liveFavoritesMode = true
    m.liveFavoritesPageStart = 0
    m.liveFavoritesPageEnd = 0
    m.liveFavoritesHeaderIndex = -1
    m.liveFavoritesActiveItems = []
    m.liveFavoritesInactiveItems = []
    m.liveFavoritesCurrentPageActive = []
    m.liveFavoritesCurrentPageInactive = []
    m.liveFavoritesCurrentPageMatches = []
    m.liveFavoritesFailedBySeq = {}
    m.liveSearchProbeMode = false
    m.liveActivePopularCategory = ""
    m.categories = []
    m.catIdx = 0
    m.allPortalLiveChannels = m.liveFavoritesSourceChannels
    if m.liveFavoritesRecords.Count() > 0 then LiveFavoritesPreparePage()
    OpenLiveChannelList("Favoritos", idx)
end sub

sub LiveFavoritesPreparePage()
    if m.liveFavoritesRecords = invalid then m.liveFavoritesRecords = []
    startIndex = m.liveFavoritesPageEnd
    endIndex = startIndex + 40
    if endIndex > m.liveFavoritesRecords.Count() then endIndex = m.liveFavoritesRecords.Count()
    m.liveFavoritesPageStart = startIndex
    m.liveFavoritesPageEnd = endIndex
    m.liveFavoritesCurrentPageMatches = []
    m.liveFavoritesCurrentPageInactive = []
    m.liveFavoritesCurrentPageActive = []
    m.liveFavoritesFailedBySeq = {}
    for i = startIndex to endIndex - 1
        record = m.liveFavoritesRecords[i]
        channel = LiveFavoritesFindCurrentChannel(record)
        isInactive = false
        if channel = invalid
            isInactive = true
        else if IsLocked(channel)
            isInactive = true
        else if PraxiLiveChannelExcluded(SafeStr(channel.name), "", "")
            isInactive = true
        end if
        if isInactive
            inactive = LiveFavoriteInactiveSnapshot(record)
            if inactive <> invalid then m.liveFavoritesCurrentPageInactive.Push(inactive)
        else
            channel["_favoriteKey"] = SafeStr(record.favoriteKey)
            channel["_favoriteInactive"] = false
            m.liveFavoritesCurrentPageMatches.Push(channel)
        end if
    end for
end sub

sub LiveFavoritesLoadNextPage()
    if m.liveFavoritesMode <> true or m.liveFavoritesRecords = invalid then return
    if m.liveFavoritesPageEnd >= m.liveFavoritesRecords.Count() then return
    LiveFavoritesPreparePage()
    StartLiveChannelProbe(true)
end sub

sub LiveFavoritesFinalizePage()
    if m.liveFavoritesCurrentPageActive <> invalid
        for each channel in m.liveFavoritesCurrentPageActive
            if LiveFavoriteFindIndex(m.liveFavoritesRecords, LiveFavoriteKey(channel)) >= 0
                m.liveFavoritesActiveItems.Push(channel)
            end if
        end for
    end if
    if m.liveFavoritesCurrentPageInactive <> invalid
        for i = 0 to m.liveFavoritesCurrentPageInactive.Count() - 2
            for j = i + 1 to m.liveFavoritesCurrentPageInactive.Count() - 1
                leftIndex = LiveFavoriteFindIndex(m.liveFavoritesRecords, LiveFavoriteKey(m.liveFavoritesCurrentPageInactive[i]))
                rightIndex = LiveFavoriteFindIndex(m.liveFavoritesRecords, LiveFavoriteKey(m.liveFavoritesCurrentPageInactive[j]))
                if rightIndex >= 0 and (leftIndex < 0 or rightIndex < leftIndex)
                    swap = m.liveFavoritesCurrentPageInactive[i]
                    m.liveFavoritesCurrentPageInactive[i] = m.liveFavoritesCurrentPageInactive[j]
                    m.liveFavoritesCurrentPageInactive[j] = swap
                end if
            end for
        end for
        for each channel in m.liveFavoritesCurrentPageInactive
            if LiveFavoriteFindIndex(m.liveFavoritesRecords, LiveFavoriteKey(channel)) >= 0
                channel["_favoriteInactive"] = true
                m.liveFavoritesInactiveItems.Push(channel)
            end if
        end for
    end if
    m.liveFavoritesCurrentPageActive = []
    m.liveFavoritesCurrentPageInactive = []
    m.liveProbeShownTotal = m.liveFavoritesPageEnd
    if m.liveEntryOverlay <> invalid and m.liveEntryOverlay.visible = true then HideLiveEntryOverlay("favoritos")
    if m.liveTvScreen <> invalid then m.liveTvScreen.visible = true
    LiveFavoritesRebuildContent()
    m.gridState = Tern(m.items.Count() > 0, "ready", "empty")
    UpdateLiveLoadMoreControl()
    LiveGuideCompleteInitialFocus()
    if m.liveFavoritesHeaderIndex = 0 and m.items.Count() > 0 and m.liveTvScreen <> invalid
        m.liveTvScreen.selectedIndex = 1
    end if
end sub

sub LiveFavoritesRebuildContent()
    selectedKey = ""
    if m.liveTvScreen <> invalid
        oldIndex = m.liveTvScreen.selectedIndex
        oldItemIndex = oldIndex
        if m.liveFavoritesHeaderIndex >= 0
            if oldIndex = m.liveFavoritesHeaderIndex then oldItemIndex = -1
            if oldIndex > m.liveFavoritesHeaderIndex then oldItemIndex = oldIndex - 1
        end if
        if oldItemIndex >= 0 and oldItemIndex < m.items.Count()
            selectedKey = LiveFavoriteKey(m.items[oldItemIndex])
        end if
    end if
    m.items = []
    m.liveGuideLoadMoreNode = invalid
    m.liveFavoritesHeaderIndex = -1
    m.liveGuideContentNode = CreateObject("roSGNode", "ContentNode")
    if m.liveGuideContentNode = invalid then return
    if m.liveTvScreen <> invalid
        m.liveTvScreen.contentRevision = -1
        m.liveTvScreen.content = m.liveGuideContentNode
    end if
    for each channel in m.liveFavoritesActiveItems
        m.items.Push(channel)
        node = CreateObject("roSGNode", "ContentNode")
        node.title = SafeStr(channel.name)
        node.hdPosterUrl = FirstImageUrl(channel)
        node.shortDescriptionLine1 = "EN VIVO"
        m.liveGuideContentNode.AppendChild(node)
    end for
    if m.liveFavoritesInactiveItems.Count() > 0
        m.liveFavoritesHeaderIndex = m.items.Count()
        header = CreateObject("roSGNode", "ContentNode")
        header.title = "NO ACTIVOS"
        header.shortDescriptionLine1 = "__PRAXI_INACTIVE_HEADER__"
        m.liveGuideContentNode.AppendChild(header)
        for each channel in m.liveFavoritesInactiveItems
            channel["_favoriteInactive"] = true
            m.items.Push(channel)
            node = CreateObject("roSGNode", "ContentNode")
            node.title = SafeStr(channel.name)
            node.hdPosterUrl = FirstImageUrl(channel)
            node.shortDescriptionLine1 = "__PRAXI_INACTIVE__"
            m.liveGuideContentNode.AppendChild(node)
        end for
    end if
    if m.liveFavoritesRecords.Count() = 0
        emptyNode = CreateObject("roSGNode", "ContentNode")
        emptyNode.title = "Aún no tienes favoritos. Reproduce un canal en otra pantalla dividida y pulsa * para agregarlo."
        emptyNode.shortDescriptionLine1 = "__PRAXI_EMPTY__"
        m.liveGuideContentNode.AppendChild(emptyNode)
    end if
    if m.liveTvScreen <> invalid
        m.liveTvScreen.contentRevision = 1
        newIndex = 0
        if m.liveFavoritesHeaderIndex = 0 and m.items.Count() > 0 then newIndex = 1
        if selectedKey <> ""
            for i = 0 to m.items.Count() - 1
                if LiveFavoriteKey(m.items[i]) = selectedKey
                    newIndex = i
                    if m.liveFavoritesHeaderIndex >= 0 and i >= m.liveFavoritesHeaderIndex then newIndex = i + 1
                    exit for
                end if
            end for
        end if
        m.liveTvScreen.selectedIndex = newIndex
    end if
end sub

sub ToggleLiveFavoriteForCurrentChannel()
    if m.player = invalid
        ShowLiveFavoriteNotice("Selecciona y reproduce un canal antes de usar Favoritos.")
        return
    end if
    if m.player.visible <> true
        ShowLiveFavoriteNotice("Selecciona y reproduce un canal antes de usar Favoritos.")
        return
    end if
    channel = invalid
    idx = m.liveReconnectIdx
    if idx >= 0 and idx < m.items.Count()
        candidate = m.items[idx]
        if candidate <> invalid and SafeStr(candidate.name) = SafeStr(m.liveTvScreen.channelName) then channel = candidate
    end if
    if channel = invalid
        for each candidate in m.items
            if candidate <> invalid and SafeStr(candidate.name) = SafeStr(m.liveTvScreen.channelName)
                channel = candidate
                exit for
            end if
        end for
    end if
    if channel = invalid
        ShowLiveFavoriteNotice("No se pudo identificar el canal en reproducción.")
        return
    end if
    record = LiveFavoriteRecordFromChannel(channel)
    if record = invalid then return
    records = LiveFavoritesLoad()
    existing = LiveFavoriteFindIndex(records, SafeStr(record.favoriteKey))
    if existing < 0
        for i = 0 to records.Count() - 1
            if LiveFavoriteMatches(records[i], channel)
                existing = i
                exit for
            end if
        end for
    end if
    action = "add"
    if existing >= 0
        action = "remove"
        record = records[existing]
    end if
    ShowLiveFavoriteConfirmation(action, record)
end sub

sub ShowLiveFavoriteConfirmation(action as String, record as Object)
    if record = invalid or m.liveFavoriteConfirmDlg <> invalid then return
    channelName = SafeStr(record.name)
    dlg = CreateObject("roSGNode", "StandardMessageDialog")
    if dlg = invalid then return
    dlg.title = "Favoritos de TV"
    if action = "add"
        dlg.message = ["¿Agregar " + channelName + " a Favoritos?"]
        dlg.buttons = ["Agregar", "Cancelar"]
    else
        dlg.message = ["¿Eliminar " + channelName + " de Favoritos?"]
        dlg.buttons = ["Eliminar", "Cancelar"]
    end if
    m.liveFavoritePendingAction = action
    m.liveFavoritePendingRecord = record
    m.liveFavoriteConfirmDlg = dlg
    dlg.ObserveField("buttonSelected", "OnLiveFavoriteConfirmButton")
    dlg.ObserveField("wasClosed", "OnLiveFavoriteConfirmClosed")
    scene = m.top.GetScene()
    if scene <> invalid then scene.dialog = dlg
end sub

sub OnLiveFavoriteConfirmButton(event as Object)
    dlg = event.GetRoSGNode()
    if dlg = invalid or m.liveFavoriteConfirmDlg = invalid then return
    if not dlg.isSameNode(m.liveFavoriteConfirmDlg) then return
    if event.GetData() = 0
        action = SafeStr(m.liveFavoritePendingAction)
        record = m.liveFavoritePendingRecord
        records = LiveFavoritesLoad()
        key = SafeStr(record.favoriteKey)
        existing = LiveFavoriteFindIndex(records, key)
        if action = "add" and existing < 0
            records.Push(record)
            LiveFavoritesSave(records)
        else if action = "remove" and existing >= 0
            updated = []
            for i = 0 to records.Count() - 1
                if i <> existing then updated.Push(records[i])
            end for
            records = updated
            LiveFavoritesSave(records)
            if m.liveFavoritesMode = true
                playingKey = ""
                if m.player <> invalid
                    if m.player.visible = true and m.liveReconnectIdx >= 0 and m.liveReconnectIdx < m.items.Count()
                        playingKey = LiveFavoriteKey(m.items[m.liveReconnectIdx])
                    end if
                end if
                if existing < m.liveFavoritesPageEnd then m.liveFavoritesPageEnd = m.liveFavoritesPageEnd - 1
                m.liveFavoritesActiveItems = LiveFavoritesFilterKey(m.liveFavoritesActiveItems, key)
                m.liveFavoritesInactiveItems = LiveFavoritesFilterKey(m.liveFavoritesInactiveItems, key)
                m.liveFavoritesRecords = records
                if m.liveFavoritesPageEnd > records.Count() then m.liveFavoritesPageEnd = records.Count()
                LiveFavoritesRebuildContent()
                if playingKey <> ""
                    foundPlaying = false
                    for i = 0 to m.items.Count() - 1
                        if LiveFavoriteKey(m.items[i]) = playingKey
                            m.liveReconnectIdx = i
                            m.gridIdx = i
                            foundPlaying = true
                            exit for
                        end if
                    end for
                    if not foundPlaying
                        m.liveReconnectIdx = -1
                        m.gridIdx = 0
                    end if
                end if
                UpdateLiveLoadMoreControl()
            end if
        end if
        if m.liveFavoritesEditorOverlay <> invalid and m.liveFavoritesEditorOverlay.visible = true
            m.liveFavoritesRecords = LiveFavoritesLoad()
            RefreshLiveFavoritesEditor()
        end if
    end if
    dlg.UnobserveField("buttonSelected")
    dlg.UnobserveField("wasClosed")
    dlg.close = true
    m.liveFavoriteConfirmDlg = invalid
    m.liveFavoritePendingAction = ""
    m.liveFavoritePendingRecord = invalid
    if m.liveFavoritesEditorOverlay <> invalid and m.liveFavoritesEditorOverlay.visible = true
        if m.liveFavoritesRecords.Count() = 0
            CloseLiveFavoritesEditor()
        else if m.liveFavoritesEditorList <> invalid
            m.liveFavoritesEditorList.SetFocus(true)
        end if
    else if m.liveTvScreen <> invalid
        if m.region = "liveVideo" then TvFocusVideo() else TvFocusList()
    end if
end sub

sub OnLiveFavoriteConfirmClosed(event as Object)
    dlg = event.GetRoSGNode()
    if dlg = invalid or m.liveFavoriteConfirmDlg = invalid then return
    if not dlg.isSameNode(m.liveFavoriteConfirmDlg) then return
    dlg.UnobserveField("buttonSelected")
    dlg.UnobserveField("wasClosed")
    m.liveFavoriteConfirmDlg = invalid
    m.liveFavoritePendingAction = ""
    m.liveFavoritePendingRecord = invalid
    if m.liveFavoritesEditorOverlay <> invalid and m.liveFavoritesEditorOverlay.visible = true
        if m.liveFavoritesEditorList <> invalid then m.liveFavoritesEditorList.SetFocus(true)
    else if m.liveTvScreen <> invalid
        if m.region = "liveVideo" then TvFocusVideo() else TvFocusList()
    end if
end sub

function LiveFavoritesFilterKey(items as Object, key as String) as Object
    out = []
    if items = invalid then return out
    for each channel in items
        if LiveFavoriteKey(channel) <> key then out.Push(channel)
    end for
    return out
end function

sub ShowLiveFavoritesEditor()
    if m.liveFavoritesEditorOverlay = invalid or m.liveTvScreen = invalid then return
    m.liveFavoritesEditorReturnRegion = m.region
    m.liveFavoritesRecords = LiveFavoritesLoad()
    RefreshLiveFavoritesEditor()
    m.liveFavoritesEditorOverlay.visible = true
    m.region = "favoritesEditor"
    if m.liveFavoritesEditorList <> invalid then m.liveFavoritesEditorList.SetFocus(true)
end sub

sub RefreshLiveFavoritesEditor()
    if m.liveFavoritesEditorList = invalid then return
    content = CreateObject("roSGNode", "ContentNode")
    if content = invalid then return
    if m.liveFavoritesRecords.Count() = 0
        node = CreateObject("roSGNode", "ContentNode")
        node.title = "No hay favoritos guardados."
        node.shortDescriptionLine1 = "__PRAXI_EMPTY__"
        content.AppendChild(node)
    else
        for each record in m.liveFavoritesRecords
            node = CreateObject("roSGNode", "ContentNode")
            node.title = SafeStr(record.name)
            node.hdPosterUrl = SafeStr(record.logo)
            content.AppendChild(node)
        end for
    end if
    m.liveFavoritesEditorList.content = content
    m.liveFavoritesEditorList.jumpToItem = 0
end sub

sub LiveFavoritesEditorSelectIndex(idx as Integer)
    if idx < 0 then return
    records = LiveFavoritesLoad()
    if idx >= records.Count() then return
    ShowLiveFavoriteConfirmation("remove", records[idx])
end sub

sub CloseLiveFavoritesEditor()
    if m.liveFavoritesEditorOverlay <> invalid then m.liveFavoritesEditorOverlay.visible = false
    m.region = SafeStr(m.liveFavoritesEditorReturnRegion)
    if m.region <> "liveVideo" then m.region = "liveList"
    if m.liveTvScreen <> invalid
        if m.region = "liveVideo" then TvFocusVideo() else TvFocusList()
    end if
end sub

sub ShowLiveFavoriteNotice(message as String)
    dlg = CreateObject("roSGNode", "StandardMessageDialog")
    if dlg = invalid then return
    dlg.title = "Favoritos de TV"
    dlg.message = [message]
    dlg.buttons = ["Aceptar"]
    dlg.ObserveField("buttonSelected", "OnLiveFavoriteNoticeButton")
    scene = m.top.GetScene()
    if scene <> invalid then scene.dialog = dlg
    m.liveFavoriteNoticeDlg = dlg
end sub

sub OnLiveFavoriteNoticeButton(event as Object)
    dlg = event.GetRoSGNode()
    if dlg <> invalid
        dlg.UnobserveField("buttonSelected")
        dlg.close = true
    end if
    m.liveFavoriteNoticeDlg = invalid
    if m.liveTvScreen <> invalid
        if m.region = "liveVideo" then TvFocusVideo() else TvFocusList()
    end if
end sub

sub ClearLiveSessionLists()
    ' Al salir del módulo de TV se descartan las listas de sesión; las fuentes en caché conservan 6 horas mientras la app esté abierta.
    CancelLiveLocalRefresh()
    m.allPortalLiveChannels = invalid
    m.liveChannelsByCategory = {}
    m.liveChannelsById = {}
    m.liveGuideCategoryData = []
    m.liveLocalLoaded = false
    m.livePendingSource = ""
end sub
