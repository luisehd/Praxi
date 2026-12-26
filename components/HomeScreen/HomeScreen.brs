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



function HasCurrentCategory() as Boolean
    if m.categories = invalid then return false
    if m.categories.Count() = 0 then return false
    if m.catIdx < 0 or m.catIdx >= m.categories.Count() then return false
    return true
end function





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
