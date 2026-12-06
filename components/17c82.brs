sub init()
    m.menu        = m.top.FindNode("menu")
    if m.menu = invalid
        PraxiProviderLog("INIT", "Falta el nodo MenuScreen en HomeScreen.xml")
        return
    end if
    m.menuVisible = false
    m.liveStartupPending = false
    m.menu.ObserveField("pickId", "OnMenuPick")
    m.menu.ObserveField("backPressed", "OnMenuBackPressed")
    m.top.ObserveField("profile", "OnProfileChanged")
    m.content     = m.top.FindNode("content")
    m.eyebrow      = m.top.FindNode("eyebrow")
    m.sectionTitle = m.top.FindNode("sectionTitle")
    m.sectionSub   = m.top.FindNode("sectionSub")
    m.clockLabel   = m.top.FindNode("clockLabel")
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
    m.gridArea  = m.top.FindNode("gridArea")
    m.player    = m.top.FindNode("player")
    m.liveTvScreen = m.top.FindNode("liveTvScreen")
    requiredNodes = [m.content, m.eyebrow, m.sectionTitle, m.sectionSub, m.clockLabel, m.titleAccent, m.hardwareLabel, m.hardwareSummary, m.hardwareModel, m.hardwareResolution, m.hardwareCompat1, m.hardwareCompat2, m.catRow, m.liveCatOverlay, m.fullPanelSlide, m.vodDetailOverlay, m.gridArea, m.player, m.liveTvScreen]
    for each requiredNode in requiredNodes
        if requiredNode = invalid
            PraxiProviderLog("INIT", "Falta un nodo requerido en HomeScreen.xml; se detiene la inicialización para evitar un acceso inválido")
            return
        end if
    end for
    ' Conectar explícitamente el reproductor: LiveTvScreen no busca nodos fuera de su componente.
    m.liveTvScreen.playerNode = m.player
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
        { id: "lacartoons", label: "Infantil",        rootCol: 0,     vodCol: 76180 }
        { id: "search",     label: "Buscar",          rootCol: 0,     vodCol: 0 }
        { id: "history",    label: "Historial",       rootCol: 0,     vodCol: 0 }
        { id: "settings",   label: "Ajustes",         rootCol: 0,     vodCol: 0 }
    ]
    m.VOD_GENRES = [
        { name: "Catálogo completo", tag: "" }
        { name: "Buscar por título",      tag: "__SEARCH_VOD__", isSectionSearchCat: true, searchKind: "movie" }
    ]
    m.MOVIES_GENRES = [
        { name: "Catálogo completo",       tag: "" }
        { name: "Buscar películas",   tag: "__SEARCH_MOV__", isSectionSearchCat: true, searchKind: "movie" }
    ]
    m.SERIES_GENRES = [
        { name: "Catálogo completo",       tag: "" }
        { name: "Buscar series",      tag: "__SEARCH_SER__", isSectionSearchCat: true, searchKind: "series" }
    ]
    m.ANIME_GENRES = [
        { name: "Catálogo completo",       tag: "Animación" }
        { name: "Catálogo de JKAnime", tag: "__AN_JK__",       isTmdbDiscover: true, tmdbMode: "anime_jkanime", tmdbGenre: "", forceKind: "series" }
        { name: "Buscar anime",      tag: "__SEARCH_ANIME__", isSectionSearchCat: true, searchKind: "anime" }
    ]
    m.LACARTOONS_GENRES = [
        { name: "Todas las caricaturas",   tag: "__LAC_ALL__",    isLacartoons: true, lacCat: "all" }
        { name: "Buscar caricaturas", tag: "__SEARCH_LAC__", isSectionSearchCat: true, searchKind: "lacartoons" }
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
    m.section     = "vivo"
    m.navIdx      = 0
    m.navCursor   = 0
    m.pendingEnter = false
    m.region      = "nav"
    m.categories  = []
    m.catIdx      = 0
    m.liveCatCursor = 0
    m.savedLiveCatIdx = 2
    m.items       = []
    m.gridIdx     = 0
    m.rowOffset   = 0
    m.gridState   = "ready"
    m.previewBtnIdx = 0
    m.fullPanelFavFocus = false
    m.favList     = []
    m.favs        = {}
    m.favToastTimer = invalid
    m.uiNotice      = ""
    m.uiNoticeTimer = invalid
    FavLoad()
    m.catCache    = {}
    m.itemCache   = {}
    m.vodCodecCache = {}
    m.vodAudioCache = {}
    m.activeVodCodecKey = ""
    m.codecWarningDlg = invalid
    m.codecPendingIdx = -1
    m.codecPendingKey = ""
    m.codecWarningAcceptedKey = ""
    m.exitConfirmDlg = invalid
    m.errorDetail = ""
    m.catTask     = invalid
    m.itemTask    = invalid
    m.liveLocalTask = invalid
    m.liveLocalWatchdog = invalid
    m.liveEntryOverlay = invalid
    m.liveEntrySpinner = invalid
    m.liveGuideLoadFailed = false
    m.liveGuideCategoryData = []
    m.liveLocalLoaded = false
    m.liveLocalError = ""
    m.liveLocalSkippedNoDirect = 0
    m.liveChannelStatus = {}
    m.liveProbeQueue = []
    m.liveProbeTasks = []
    m.liveProbeActive = false
    m.liveProbeHasCompleted = false
    m.liveProbeLastRun = 0
    m.liveProbeDeadlineTimer = invalid
    m.liveProbeInsertTimer = invalid
    m.liveProbeOverlayTimer = invalid
    m.liveProbeOverlayNode = invalid
    m.liveProbeOverlaySpinner = invalid
    m.liveProbeOverlayVisible = false
    m.liveProbeOverlayExpired = false
    m.liveProbeGeneration = 0
    m.liveProbeInitialReady = false
    m.liveProbeInsertPaused = false
    m.liveProbePendingChannels = []
    m.liveProbePendingKeys = {}
    m.liveProbeLoadedKeys = {}
    m.liveGuideLoadMoreNode = invalid
    m.liveStartupCategoryLoading = false
    m.liveSearchProbeMode = false
    m.allPortalLiveChannels = invalid
    m.liveChannelsByCategory = {}
    m.liveChannelsById = {}
    m.liveGuideChannelKeys = {}
    m.started = false
    m.startupActive = false
    m.startupRecord = LastLiveLoad()
    m.startupTriedCats = {}
    m.startupPlayback = false
    m.pendingLiveSave = invalid
    m.lastSavedSignature = ""
    m.liveSessionChannelId = ""
    m.liveSessionCatId = ""
    m.resumeLiveOnLoad = false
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
    m.livePreviewEnabled = true
    m.livePreviewFailed = {}
    m.livePreviewCandidates = []
    m.livePreviewUrlIndex = 0
    m.livePreviewKey = ""
    m.livePreviewTargetIndex = -1
    m.livePreviewDebounceTimer = invalid
    m.livePreviewTimeoutTimer = invalid
    m.livePreviewVideo = invalid
    m.livePreviewCard = invalid
    m.livePreviewUi = invalid
    previewReg = CreateObject("roRegistrySection", "PraxiLive")
    if previewReg.Read("previewEnabled") = "0" then m.livePreviewEnabled = false
    m.top.livePreviewEnabled = m.livePreviewEnabled
    m.top.ObserveField("livePreviewEnabled", "OnLivePreviewPreferenceChanged")
    m.player.ObserveField("state", "OnPlayerState")
    m.liveTvScreen.ObserveField("selectedIndex", "OnLiveTvSelectionChanged")
    m.player.ObserveField("detectedVideoCodec", "OnDetectedVideoCodec")
    m.player.ObserveField("detectedAudioFormat", "OnDetectedAudioFormat")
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
    m.tvSignalRetries = 0
    m.recoveryIdx = -1
    m.liveGuidePending = []
    m.liveGuidePendingOwner = invalid
    m.liveGuideFlushScheduled = false
    m.recoveryInternal = false
    m.recoveryWasPlaying = false
    m.recoveryRetryUsed = false
    m.watchTimer = invalid
    m.top.hardwareInfo = Hardware_Detect()
    RenderHardwareSummary()
    m.top.ObserveField("start", "OnStart")
    m.top.ObserveField("halt",  "OnHalt")
    m.clockTimer = CreateObject("roSGNode", "Timer")
    m.clockTimer.duration = 15
    m.clockTimer.repeat   = true
    m.clockTimer.ObserveField("fire", "OnClockTick")
    m.clockTimer.control  = "start"
    UpdateClock()
    RenderRail()
    RenderHeader()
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
sub OnClockTick(event as Object)
    if m.NAV = invalid then return
    if m.navIdx < 0 then return
    if m.navIdx >= m.NAV.Count() then return
    UpdateClock()
end sub
sub UpdateClock()
    t = CreateObject("roDateTime")
    t.ToLocalTime()
    m.clockLabel.text = Right("0" + t.GetHours().ToStr(), 2) + ":" + Right("0" + t.GetMinutes().ToStr(), 2)
end sub
sub OnStart(event as Object)
    if event.GetData() <> true then return
    if m.started then return
    m.started = true
    m.top.SetFocus(true)
    m.liveStartupPending = true
    m.region = "nav"
    m.menuVisible = false
    RenderRail()
end sub
sub OnHalt(event as Object)
    if event.GetData() <> true then return
    StopLivePreview()
    StopLiveChannelProbe()
    StopLiveLocalWatchdog()
    if m.liveEntryOverlay <> invalid then m.liveEntryOverlay.visible = false
    if m.liveEntrySpinner <> invalid then m.liveEntrySpinner.control = "stop"
    if m.liveLocalTask <> invalid
        m.liveLocalTask.cancelRequested = true
        m.liveLocalTask.control = "STOP"
        m.liveLocalTask = invalid
    end if
    ClosePlayer()
end sub
function IsVodSection(id as String) as Boolean
    return id = "home" or id = "vod" or id = "anime" or id = "lacartoons" or id = "framextv" or id = "fxseries"
end function
function IsLiveSection(id as String) as Boolean
    return id = "vivo" or id = "favs"
end function
function PreviewBtnCount() as Integer
    if m.NAV = invalid then return 0
    if m.navIdx < 0 then return 0
    if m.navIdx >= m.NAV.Count() then return 0
    if m.NAV[m.navIdx].id = "vivo" then return 4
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
    if nav.id = "favs"
        m.categories = [{ id: -99, columnId: -99, name: "Mis Favoritos", isFavCat: true }]
        m.catIdx = 0
        m.liveCatCursor = 0
        m.items = FavItems()
        m.gridIdx = 0
        m.rowOffset = 0
        if m.items.Count() = 0
            if m.player.visible and not m.liveFullscreen then ClosePlayer()
            m.gridState = "empty"
        else
            m.gridState = "ready"
            playingCode = SafeStr(m.player.channelCode)
            if m.player.visible and playingCode <> ""
                for idxFav = 0 to m.items.Count() - 1
                    if SafeStr(m.items[idxFav].channelCode) = playingCode
                        m.gridIdx = idxFav
                        exit for
                    end if
                end for
            end if
            EnsureLiveChannelVisible()
            if not m.player.visible
                PlayLiveItem(m.gridIdx, false)
            end if
        end if
        RenderHeader() : RenderCategories() : RenderGrid()
        MaybeEnterPending()
        return
    end if
    if nav.id = "youtube"
        m.categories = []
        m.items = []
        m.catIdx = 0
        m.gridIdx = 0
        m.rowOffset = 0
        m.gridState = "maintenance"
        RenderHeader() : RenderCategories() : RenderGrid()
        MaybeEnterPending()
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
        if LiveGuideEnabled()
            if StartLiveGuide() then return
        end if
        m.categories = ProfileLiveCategories()
        m.catCache["vivo"] = m.categories
        m.catIdx = m.savedLiveCatIdx
        if m.categories.Count() = 0
            m.catIdx = 0
        else
            if m.catIdx < 0 or m.catIdx >= m.categories.Count() then m.catIdx = Tern(m.categories.Count() > 2, 2, 0)
            if m.categories.Count() > 2 and m.favList.Count() = 0
                if m.catIdx >= 0 and m.catIdx < m.categories.Count()
                    if IsFavCat(m.categories[m.catIdx]) or m.categories[m.catIdx].isLiveSearchCat = true then m.catIdx = 2
                end if
            end if
        end if
        m.liveCatCursor = m.catIdx
        RefreshFavCategoryLabel()
        RenderHeader() : RenderCategories()
        if m.liveLocalLoaded
            if not m.liveProbeHasCompleted and not m.liveProbeActive
                if m.startupActive
                    m.liveChannelStatus = {}
                    BeginLiveStartup()
                else
                    StartLiveChannelProbe(true)
                end if
                return
            end if
            if not m.liveProbeActive then StartLiveChannelProbe(false)
            if m.startupActive then BeginLiveStartup() else LoadItemsForCurrentCategory()
        else
            StartLiveProbeOverlay(true)
            m.gridState = "loading"
            RenderGrid()
            StartLiveLocalTask()
        end if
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
    if m.catCache[nav.id] <> invalid
        m.categories = m.catCache[nav.id]
        RefreshFavCategoryLabel()
        if nav.id = "vivo" and m.startupActive
            BeginLiveStartup()
            return
        end if
        if nav.id = "vivo"
            m.catIdx = m.savedLiveCatIdx
            if m.categories.Count() = 0
                m.catIdx = 0
            else
                if m.catIdx < 0 or m.catIdx >= m.categories.Count() then m.catIdx = Tern(m.categories.Count() > 1, 1, 0)
                if m.categories.Count() > 2
                    if m.catIdx >= 0 and m.catIdx < m.categories.Count()
                        if IsFavCat(m.categories[m.catIdx]) or m.categories[m.catIdx].isLiveSearchCat = true then m.catIdx = 2
                    end if
                end if
            end if
        else
            m.catIdx = 0
        end if
        m.liveCatCursor = m.catIdx
        RenderHeader() : RenderCategories()
        LoadItemsForCurrentCategory()
        return
    end if
    m.gridState = "loading"
    RenderHeader() : RenderCategories() : RenderGrid()
    if m.catTask <> invalid then m.catTask.control = "STOP"
    m.catTask = Api_OpTask("columns", { columnId: nav.rootCol })
    if m.catTask = invalid
        SetGridError("columns", "operación ausente en kit") : return
    end if
    m.catTask.ObserveField("rawResp", "OnCategoriesResp")
    m.catTask.ObserveField("error",   "OnCategoriesError")
    m.catTask.control = "RUN"
end sub
sub OnCategoriesResp(event as Object)
    if m.NAV = invalid then return
    if m.navIdx < 0 then return
    if m.navIdx >= m.NAV.Count() then return
    raw = event.GetData()
    data = Api_ParseOp(raw)
    if data = invalid
        SetGridError("columns", "respuesta inválida: " + Left(SafeStr(raw), 220))
        return
    end if
    cats = []
    if data <> invalid
        if data.childColumnList <> invalid then cats = data.childColumnList
        if data.list <> invalid and cats.Count() = 0 then cats = data.list
    end if
    if m.NAV = invalid then return
    if m.navIdx < 0 then return
    if m.navIdx >= m.NAV.Count() then return
    nav = m.NAV[m.navIdx]
    if nav.id = "vivo" then cats = InjectFavCategory(cats)
    m.catCache[nav.id] = cats
    m.categories = cats
    RefreshFavCategoryLabel()
    if nav.id = "vivo" and m.startupActive
        BeginLiveStartup()
        return
    end if
    m.catIdx = Tern(nav.id = "vivo", m.savedLiveCatIdx, 0)
    if m.catIdx < 0 or m.catIdx >= cats.Count() then m.catIdx = Tern(nav.id = "vivo" and cats.Count() > 1, 1, 0)
    if nav.id = "vivo" and cats.Count() > 2 and m.favList.Count() = 0
        if m.catIdx >= 0 and m.catIdx < cats.Count()
            if IsFavCat(cats[m.catIdx]) or cats[m.catIdx].isLiveSearchCat = true then m.catIdx = 2
        end if
    end if
    m.liveCatCursor = m.catIdx
    RenderHeader() : RenderCategories()
    LoadItemsForCurrentCategory()
end sub
sub OnCategoriesError(event as Object)
    if Api_LicenseGone(event.GetData()) then return
    SetGridError("columns", event.GetData())
end sub
sub LoadVodPage(page as Integer)
    if m.NAV = invalid then return
    if m.navIdx < 0 then return
    if m.navIdx >= m.NAV.Count() then return
    nav = m.NAV[m.navIdx]
    if not HasCurrentCategory() then return
    cat = m.categories[m.catIdx]
    if cat <> invalid and cat.isSectionSearchCat = true
        ShowSectionSearchDialog(SafeStr(cat.searchKind))
        return
    end if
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
    if m.itemTask <> invalid then m.itemTask.control = "STOP"
    m.itemTask = Api_OpTask("filter", { columnId: nav.vodCol, tag: SafeStr(cat.tag), page: page })
    if m.itemTask = invalid
        m.vodLoadingMore = false
        if m.items.Count() = 0 then m.gridState = "error" : RenderGrid()
        return
    end if
    m.itemTask.ObserveField("rawResp", "OnVodPageResp")
    m.itemTask.ObserveField("error",   "OnVodPageError")
    m.itemTask.control = "RUN"
end sub
sub OnVodPageResp(event as Object)
    raw = event.GetData()
    data = Api_ParseOp(raw)
    if data = invalid
        m.vodLoadingMore = false
        if m.items.Count() = 0 then SetGridError("filter", "respuesta inválida: " + Left(SafeStr(raw), 220))
        return
    end if
    newItems = []
    if data <> invalid and data.assetList <> invalid then newItems = data.assetList
    if data <> invalid and data.totalSize <> invalid then m.vodTotal = data.totalSize
    accepted = 0
    for each a in newItems
        m.items.Push(a)
        accepted++
    end for
    m.vodLoadingMore = false
    if accepted = 0 and m.items.Count() = 0 and m.vodPage < 5
        m.vodLoadingMore = true
        m.vodPage = m.vodPage + 1
        LoadVodPage(m.vodPage)
        return
    end if
    m.gridState = Tern(m.items.Count() > 0, "ready", "empty")
    RenderHeader() : RenderGrid()
    MaybeEnterPending()
end sub
sub OnVodPageError(event as Object)
    if Api_LicenseGone(event.GetData()) then return
    m.vodLoadingMore = false
    if m.items.Count() = 0
        SetGridError("filter página " + m.vodPage.ToStr(), event.GetData())
    end if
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
        m.items = FilterVerifiedLiveChannels(m.allPortalLiveChannels)
        m.gridIdx = 0
        m.rowOffset = 0
        m.gridState = Tern(m.items.Count() > 0, "ready", "empty")
        RenderHeader() : RenderGrid()
        if m.liveProbeActive and not m.liveProbeHasCompleted then return
        MaybeEnterPending()
        FullCategoryLoaded()
        ContinueLiveStartup()
        ContinueLiveResume()
        return
    end if
    if cat.isPortalBucket = true
        LoadPortalBucketCategory(SafeStr(cat.portalBucket))
        return
    end if
    if IsFavCat(cat)
        m.items = FilterVerifiedLiveChannels(FavItems())
        m.gridIdx = 0
        m.rowOffset = 0
        if m.items.Count() = 0
            if m.player.visible and not m.liveFullscreen then ClosePlayer()
            m.gridState = "empty"
        else
            m.gridState = "ready"
        end if
        RenderHeader() : RenderGrid()
        if m.liveProbeActive and not m.liveProbeHasCompleted then return
        MaybeEnterPending()
        FullCategoryLoaded()
        ContinueLiveStartup()
        ContinueLiveResume()
        return
    end if
    if IsVodSection(nav.id)
        m.items = []
        m.gridIdx = 0
        m.rowOffset = 0
        m.vodPage = 1
        if nav.id = "framextv" and SafeStr(cat.tmdbMode) = "framextv_movies" and cat.isSectionSearchCat <> true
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
    cacheKey = nav.id + ":" + GetCatId(cat).ToStr()
    if m.itemCache[cacheKey] <> invalid
        m.items = m.itemCache[cacheKey]
        m.gridIdx = 0
        m.rowOffset = 0
        m.gridState = Tern(m.items.Count() > 0, "ready", "empty")
        RenderHeader() : RenderGrid()
        MaybeEnterPending()
        FullCategoryLoaded()
        ContinueLiveStartup()
        ContinueLiveResume()
        return
    end if
    m.gridState = "loading"
    RenderGrid()
    if m.itemTask <> invalid then m.itemTask.control = "STOP"
    m.activeItemCacheKey = cacheKey
    m.itemTask = Api_OpTask("channels", { columnId: GetCatId(cat) })
    if m.itemTask = invalid
        SetGridError("channelList", "operación ausente en kit") : return
    end if
    m.itemTask.ObserveField("rawResp", "OnItemsResp")
    m.itemTask.ObserveField("error",   "OnItemsError")
    m.itemTask.control = "RUN"
end sub
sub OnItemsResp(event as Object)
    raw = event.GetData()
    data = Api_ParseOp(raw)
    if data = invalid
        SetGridError("channelList", "respuesta inválida: " + Left(SafeStr(raw), 220))
        return
    end if
    items = []
    if data <> invalid
        if data.channelList <> invalid then items = data.channelList
        if data.liveList <> invalid and items.Count() = 0 then items = data.liveList
        if data.list <> invalid and items.Count() = 0 then items = data.list
    end if
    if m.allPortalLiveChannels = invalid
        m.allPortalLiveChannels = items
    else
        if items.Count() > m.allPortalLiveChannels.Count() then m.allPortalLiveChannels = items
    end if
    if m.activeItemCacheKey <> invalid and m.activeItemCacheKey <> ""
        m.itemCache[m.activeItemCacheKey] = items
    end if
    if m.pendingPortalBucket <> invalid and m.pendingPortalBucket <> ""
        bName = m.pendingPortalBucket
        m.pendingPortalBucket = ""
        items = FilterPortalChannelsByBucket(m.allPortalLiveChannels, bName)
    else if m.pendingPortalSearch <> invalid and m.pendingPortalSearch <> ""
        sTerm = m.pendingPortalSearch
        m.pendingPortalSearch = ""
        items = FilterPortalChannelsBySearch(m.allPortalLiveChannels, sTerm)
    end if
    m.items     = items
    m.gridIdx   = 0
    m.rowOffset = 0
    m.gridState = Tern(items.Count() > 0, "ready", "empty")
    RenderHeader() : RenderGrid()
    MaybeEnterPending()
    FullCategoryLoaded()
    ContinueLiveStartup()
    ContinueLiveResume()
end sub
sub OnVodItemsResp(event as Object)
    data = Api_ParseOp(event.GetData())
    items = []
    seen = {}
    if data <> invalid and data.recommendList <> invalid
        for each row in data.recommendList
            if row.assetList <> invalid
                for each a in row.assetList
                    code = SafeStr(a.contentId)
                    if code <> "" and seen[code] = invalid
                        seen[code] = true
                        items.Push(a)
                    end if
                end for
            end if
        end for
    end if
    m.items     = items
    m.gridIdx   = 0
    m.rowOffset = 0
    m.gridState = Tern(items.Count() > 0, "ready", "empty")
    RenderHeader() : RenderGrid()
end sub
sub OnItemsError(event as Object)
    if Api_LicenseGone(event.GetData()) then return
    if m.startupActive
        if TryNextStartupCategory() then return
        m.startupActive = false
    end if
    if m.fullPanelWaiting
        m.fullPanelWaiting = false
        m.fullPanelMode = "categories"
        RenderFullLivePanel()
    end if
    SetGridError("channelList", event.GetData())
end sub
function VisRows() as Integer
    if m.NAV = invalid then return 0
    if m.navIdx < 0 then return 0
    if m.navIdx >= m.NAV.Count() then return 0
    id = m.NAV[m.navIdx].id
    if IsVodSection(id) or id = "search" or id = "history" then return 2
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
    if cat.id <> invalid then return cat.id
    if cat.columnId <> invalid then return cat.columnId
    return 0
end function
function LastLiveLoad() as Dynamic
    reg = CreateObject("roRegistrySection", "jglcustoms")
    if not reg.Exists("lastLive") then return invalid
    data = ParseJSON(reg.Read("lastLive"))
    if data = invalid or Type(data) <> "roAssociativeArray" then return invalid
    return data
end function
function LiveProviderId() as String
    s = v4a25()
    return SafeStr(s.portalCode)
end function
function LiveStableId(it as Object) as String
    if it = invalid then return ""
    if IsValidStr(SafeStr(it.id)) then return SafeStr(it.id)
    if IsValidStr(SafeStr(it.channelCode)) then return SafeStr(it.channelCode)
    return ""
end function
function FindLiveCategory(catId as String, catName as String) as Integer
    for i = 0 to m.categories.Count() - 1
        cat = m.categories[i]
        if not IsCatAdult(cat)
            if IsFavCat(cat)
                if catId = "-99" and m.favList.Count() > 0 then return i
            else
                if catId <> "" and GetCatId(cat).ToStr() = catId then return i
                if catName <> "" and LCase(SafeStr(cat.name)) = LCase(catName) then return i
            end if
        end if
    end for
    return -1
end function
sub StartLiveCategory(idx as Integer)
    if idx < 0 or idx >= m.categories.Count() then return
    m.startupTriedCats["c" + idx.ToStr()] = true
    m.catIdx = idx
    m.savedLiveCatIdx = idx
    m.liveCatCursor = idx
    m.gridIdx = 0 : m.rowOffset = 0
    RenderHeader() : RenderCategories()
    if m.liveLocalLoaded and not m.liveProbeActive
        m.liveStartupCategoryLoading = true
        StartLiveChannelProbe(false)
        m.liveStartupCategoryLoading = false
    end if
    LoadItemsForCurrentCategory()
end sub
sub BeginLiveStartup()
    if not m.startupActive then return
    if m.categories = invalid then return
    idx = -1
    rec = m.startupRecord
    if rec <> invalid
        if SafeStr(rec.provider) = "" or SafeStr(rec.provider) = LiveProviderId()
            idx = FindLiveCategory(SafeStr(rec.categoryId), SafeStr(rec.categoryName))
        end if
    end if
    shouldFindStartupCategory = false
    if idx < 0 then
        shouldFindStartupCategory = true
    else
        if idx >= m.categories.Count()
            shouldFindStartupCategory = true
        else
            if m.categories[idx].isLiveSearchCat = true or m.categories[idx].isPortalBucket = true
                shouldFindStartupCategory = true
            end if
        end if
    end if
    if shouldFindStartupCategory
        for i = 0 to m.categories.Count() - 1
            if not IsCatAdult(m.categories[i]) and not IsFavCat(m.categories[i]) and m.categories[i].isLiveSearchCat <> true and m.categories[i].isPortalBucket <> true
                idx = i
                exit for
            end if
        end for
    end if
    if idx < 0 and m.categories.Count() > 0
        if IsFavCat(m.categories[0]) and m.favList.Count() > 0 then idx = 0
    end if
    if idx < 0
        m.startupActive = false
        m.gridState = "empty"
        RenderGrid()
        return
    end if
    StartLiveCategory(idx)
end sub
function TryNextStartupCategory() as Boolean
    if m.categories = invalid then return false
    for i = 0 to m.categories.Count() - 1
        if m.startupTriedCats["c" + i.ToStr()] = invalid and not IsCatAdult(m.categories[i]) and (not IsFavCat(m.categories[i]) or m.favList.Count() > 0)
            StartLiveCategory(i)
            return true
        end if
    end for
    m.startupActive = false
    return false
end function
function FindStartupChannel() as Integer
    if not HasCurrentCategory() then return -1
    if m.items = invalid then return -1
    wanted = ""
    rec = m.startupRecord
    if rec <> invalid
        if SafeStr(rec.categoryId) = GetCatId(m.categories[m.catIdx]).ToStr() or LCase(SafeStr(rec.categoryName)) = LCase(SafeStr(m.categories[m.catIdx].name))
            wanted = SafeStr(rec.channelId)
        end if
    end if
    if wanted <> ""
        for i = 0 to m.items.Count() - 1
            same = (LiveStableId(m.items[i]) = wanted)
            if not same and SafeStr(rec.apiId) <> "" then same = (SafeStr(m.items[i].id) = SafeStr(rec.apiId))
            if not same and SafeStr(rec.channelCode) <> "" then same = (SafeStr(m.items[i].channelCode) = SafeStr(rec.channelCode))
            if same and not IsLocked(m.items[i]) then return i
        end for
    end if
    for i = 0 to m.items.Count() - 1
        if not IsLocked(m.items[i]) then return i
    end for
    return -1
end function
sub ContinueLiveStartup()
    if not m.startupActive then return
    if m.items.Count() = 0
        if not TryNextStartupCategory()
            m.gridState = "empty" : RenderGrid()
        end if
        return
    end if
    idx = FindStartupChannel()
    if idx < 0
        if not TryNextStartupCategory()
            m.gridState = "empty" : RenderGrid()
        end if
        return
    end if
    m.startupActive = false
    m.startupPlayback = true
    m.region = "grid"
    m.gridIdx = idx : m.rowOffset = 0
    EnsureLiveChannelVisible()
    RenderRail() : RenderCategories() : RenderGrid()
    PlayLiveItem(idx, false)
end sub
sub SavePendingLive()
    data = m.pendingLiveSave
    m.pendingLiveSave = invalid
    if data = invalid or data.protected = true then return
    sig = SafeStr(data.provider) + "|" + SafeStr(data.categoryId) + "|" + SafeStr(data.channelId)
    m.liveSessionChannelId = SafeStr(data.channelId)
    m.liveSessionCatId = SafeStr(data.categoryId)
    m.savedLiveCatIdx = m.catIdx
    if sig = m.lastSavedSignature then return
    reg = CreateObject("roRegistrySection", "jglcustoms")
    existing = ""
    if reg.Exists("lastLive") then existing = reg.Read("lastLive")
    encoded = FormatJson(data)
    if existing <> encoded
        reg.Write("lastLive", encoded)
        reg.Flush()
    end if
    m.lastSavedSignature = sig
    m.startupRecord = data
end sub
sub ContinueLiveResume()
    if not m.resumeLiveOnLoad then return
    m.resumeLiveOnLoad = false
    if m.liveSessionChannelId = "" then return
    for i = 0 to m.items.Count() - 1
        if LiveStableId(m.items[i]) = m.liveSessionChannelId and not IsLocked(m.items[i])
            m.region = "grid" : m.gridIdx = i : m.rowOffset = 0
            EnsureLiveChannelVisible()
            RenderRail() : RenderCategories() : RenderGrid()
            PlayLiveItem(i, false)
            return
        end if
    end for
end sub
sub FavLoad()
    m.favList = []
    m.favs = {}
    reg = CreateObject("roRegistrySection", "jglcustoms")
    if not reg.Exists("favorites") then return
    arr = ParseJSON(reg.Read("favorites"))
    if arr = invalid or Type(arr) <> "roArray" then return
    for each it in arr
        code = ItemCode(it)
        if code <> "" and not IsLocked(it) and m.favs[code] = invalid
            m.favList.Push(it)
            m.favs[code] = it
        end if
    end for
end sub
sub FavSave()
    reg = CreateObject("roRegistrySection", "jglcustoms")
    reg.Write("favorites", FormatJson(m.favList))
    reg.Flush()
end sub
function FavItems() as Object
    out = []
    for each it in m.favList
        out.Push(it)
    end for
    return out
end function
function IsChannelFav(it as Object) as Boolean
    if it = invalid then return false
    code = ItemCode(it)
    return (code <> "" and m.favs[code] <> invalid)
end function
function IsFavCat(cat as Object) as Boolean
    if cat = invalid then return false
    return (GetCatId(cat) = -99 or cat.isFavCat = true)
end function
function InjectFavCategory(cats as Object) as Object
    out = [
        { id: -99, columnId: -99, name: "Favoritos (" + m.favList.Count().ToStr() + ")", isFavCat: true },
        { id: -98, columnId: -98, name: "Buscar canales", isLiveSearchCat: true }
    ]
    firstPortalAdded = false
    remainingPortal = []
    if cats <> invalid
        for each c in cats
            if not IsFavCat(c) and c.isLiveSearchCat <> true and c.isPortalBucket <> true
                if not firstPortalAdded
                    firstPortalAdded = true
                    m.masterPortalColId = GetCatId(c)
                    otrosCat = {}
                    for each k in c
                        otrosCat[k] = c[k]
                    end for
                    otrosCat["name"] = "Otros canales"
                    otrosCat["isMasterPortal"] = true
                    out.Push(otrosCat)
                else
                    remainingPortal.Push(c)
                end if
            end if
        end for
    end if
    out.Push({ id: -201, columnId: -201, name: "Cine y series", isPortalBucket: true, portalBucket: "cine" })
    out.Push({ id: -202, columnId: -202, name: "Deportes",      isPortalBucket: true, portalBucket: "sports" })
    out.Push({ id: -203, columnId: -203, name: "Infantil",      isPortalBucket: true, portalBucket: "kids" })
    out.Push({ id: -204, columnId: -204, name: "Documentales",           isPortalBucket: true, portalBucket: "doc" })
    out.Push({ id: -205, columnId: -205, name: "Novedades",     isPortalBucket: true, portalBucket: "novedades" })
    for each rc in remainingPortal
        out.Push(rc)
    end for
    return out
end function
sub RefreshFavCategoryLabel()
    if m.NAV = invalid then return
    if m.navIdx < 0 then return
    if m.navIdx >= m.NAV.Count() then return
    if m.catCache <> invalid
        if m.catCache["vivo"] <> invalid
            vivoCats = m.catCache["vivo"]
            if vivoCats.Count() > 0
                if IsFavCat(vivoCats[0])
                    vivoCats[0].name = "Favoritos (" + m.favList.Count().ToStr() + ")"
                end if
            end if
        end if
    end if
    if m.categories <> invalid
        if m.categories.Count() > 0
            if IsFavCat(m.categories[0]) and m.NAV[m.navIdx].id = "vivo"
                m.categories[0].name = "Favoritos (" + m.favList.Count().ToStr() + ")"
            end if
        end if
    end if

end sub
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
sub ShowFavToast(msg as String)
    m.player.statusMessage = msg
    if m.favToastTimer <> invalid then m.favToastTimer.control = "stop"
    t = CreateObject("roSGNode", "Timer")
    t.duration = 2.4
    t.repeat = false
    t.ObserveField("fire", "OnFavToastHide")
    m.favToastTimer = t
    t.control = "start"
end sub
sub OnFavToastHide(event as Object)
    if m.recoveryState <> "RECOVERING" and m.recoveryState <> "FAILED"
        m.player.statusMessage = ""
    end if
end sub
function ToggleFavItem(it as Object) as Boolean
    if it = invalid or IsLocked(it) then return false
    code = ItemCode(it)
    if code = "" then return false
    added = false
    if m.favs[code] <> invalid
        m.favs.Delete(code)
        filtered = []
        for each existing in m.favList
            if ItemCode(existing) <> code then filtered.Push(existing)
        end for
        m.favList = filtered
    else
        copy = ParseJSON(FormatJson(it))
        if copy = invalid then return false
        if copy._favColumnId = invalid or AsInt(copy._favColumnId) <= 0
            colId = 76182
            catNm = "TV en vivo"
            if HasCurrentCategory()
                if not IsFavCat(m.categories[m.catIdx])
                    colId = GetCatId(m.categories[m.catIdx])
                    catNm = SafeStr(m.categories[m.catIdx].name)
                else if it._historyColumnId <> invalid and AsInt(it._historyColumnId) > 0
                    colId = AsInt(it._historyColumnId)
                end if
            else if it._historyColumnId <> invalid and AsInt(it._historyColumnId) > 0
                colId = AsInt(it._historyColumnId)
            end if
            copy["_favColumnId"] = colId
            copy["_favCategoryName"] = catNm
        end if
        m.favList.Unshift(copy)
        m.favs[code] = copy
        added = true
    end if
    FavSave()
    RefreshFavCategoryLabel()
    return added
end function
function HistoryItems() as Object
    reg = CreateObject("roRegistrySection", "jglcustoms")
    if not reg.Exists("history") then return []
    items = ParseJSON(reg.Read("history"))
    if items = invalid or Type(items) <> "roArray" then return []
    safe = []
    for each item in items
        if not IsLocked(item) then safe.Push(item)
    end for
    return safe
end function
sub HistoryAdd(it as Object, kind as String)
    if IsLocked(it) then return
    if kind = "live" and HasCurrentCategory()
        if IsCatAdult(m.categories[m.catIdx]) then return
    end if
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
    reg = CreateObject("roRegistrySection", "jglcustoms")
    reg.Write("history", FormatJson(out))
    reg.Flush()
end sub
sub RenderRail()
    ' La barra lateral heredada fue retirada; se conserva la sincronización del menú principal.
    SyncMenuVisibility()
    RefreshFavCategoryLabel()
end sub
sub RenderHeader()
    if m.NAV = invalid then return
    if m.navIdx < 0 then return
    if m.navIdx >= m.NAV.Count() then return
    nav = m.NAV[m.navIdx]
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
    m.eyebrow.text = UCase(nav.label)
    m.eyebrow.color = Tern(nav.id = "favs", THEME_GOLD(), THEME_ACCENT_LT())
    m.sectionTitle.visible = true
    m.titleAccent.visible = true
    m.sectionSub.visible = true
    m.sectionSub.translation = [0, 98]
    m.catRow.translation = [60, 160]
    m.gridArea.translation = [60, 250]
    if nav.id = "home"
        m.eyebrow.text = "PRAXI"
        m.sectionTitle.text = "Recomendados"
        m.sectionTitle.visible = true
        m.titleAccent.visible = true
        m.sectionSub.translation = [0, 98]
        m.gridArea.translation = [60, 142]
    else if IsLiveSection(nav.id)
        m.eyebrow.text = Tern(nav.id = "favs", "MIS FAVORITOS", "PRAXI · EN VIVO")
        m.sectionTitle.visible = false
        m.titleAccent.visible = false
        m.sectionSub.translation = [0, 40]
        m.catRow.translation = [20, 110]
        m.gridArea.translation = [0, 0]
    else if nav.id = "history"
        m.sectionTitle.text = "Visto recientemente"
    else if nav.id = "settings"
        m.sectionTitle.text = "Ajustes de Praxi"
    else if nav.id = "search"
        m.sectionTitle.text = Tern(m.lastSearch <> invalid and SafeStr(m.lastSearch) <> "", "Resultados: " + SafeStr(m.lastSearch), "Buscar contenido")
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
    if m.liveProbeActive and nav.id = "vivo"
        m.sectionSub.color = THEME_ACCENT_LT()
        m.sectionSub.text = "Verificando canales..."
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
        m.sectionSub.text = Tern(nav.id = "favs", "En un canal, pulsa Derecha y luego OK para guardarlo aquí", "No hay contenido disponible")
    else if IsLiveSection(nav.id)
        catTxt = ""
        if nav.id = "vivo" and m.catIdx >= 0 and m.catIdx < m.categories.Count()
            catTxt = SafeStr(m.categories[m.catIdx].name) + "  ·  "
        end if
        favCount = m.favList.Count()
        favTxt = Tern(favCount > 0 and nav.id = "vivo", "  ·  " + favCount.ToStr() + " en Favoritos", "")
        if nav.id = "favs" then favTxt = "  ·  Derecha + OK para quitar"
        m.sectionSub.text = catTxt + count.ToStr() + Tern(count = 1, " canal", " canales") + favTxt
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
    if nav.id = "favs" or nav.id = "home" or nav.id = "history" or nav.id = "settings" or nav.id = "search" or nav.id = "youtube" or nav.id = "framextv" or nav.id = "fxseries"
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
            bg.uri = Tern(focused or i = m.catIdx, "pkg:/images/ui/nexora_pill_focus.png", "pkg:/images/ui/nexora_pill_idle.png")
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
            bg.color = Tern(focused, "0x173F42FF", Tern(selected, "0x0F2B2EFF", "0x0F2B2EFF"))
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
    PANEL_X = 24
    PANEL_Y = 74
    PANEL_W = m.fullPanelWidth
    PANEL_H = 932
    ROW_X = 44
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
        emptyMsg.text = "No hay canales favoritos. En cualquier canal, pulsa Derecha y selecciona la estrella para guardarlo."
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
        isFavCatRow = (m.fullPanelMode = "categories" and IsFavCat(entry))
        if focusedRow and not (m.fullPanelMode = "channels" and m.fullPanelFavFocus)
            bg.color = Tern(isFavCatRow, THEME_GOLD(), THEME_ACCENT())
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
        else if isFavCatRow
            stCat = row.CreateChild("Poster")
            stCat.uri = Tern(focusedRow, "pkg:/images/ui/star_dark.png", "pkg:/images/ui/star_gold.png")
            stCat.translation = [15, 20] : stCat.width = 24 : stCat.height = 24 : stCat.loadDisplayMode = "scaleToFit"
            xText = 48
        else
            dot = row.CreateChild("Rectangle")
            dot.translation = [18, 27] : dot.width = 8 : dot.height = 8
            dot.color = Tern(focusedRow, "0xFFFFFFFF", THEME_ACCENT())
            xText = 46
        end if
        textWidth = mainW - xText - 14
        if m.fullPanelMode = "categories" then textWidth = textWidth - 42
        needsScroll = (m.fullPanelMode = "channels" and focusedRow and not m.fullPanelFavFocus and TextW(SafeStr(entry.name), 17) > textWidth)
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
            label.ellipsisText = "..." : label.font = ThemeFont(20, focusedRow or isFavCatRow)
            if focusedRow and isFavCatRow
                label.color = "0x3B2A27FF"
            else if not focusedRow and isFavCatRow
                label.color = THEME_GOLD()
            else
                label.color = "0xFFFFFFFF"
            end if
        end if
        if m.fullPanelMode = "channels"
            chFav = IsChannelFav(entry)
            favCellFocused = (focusedRow and m.fullPanelFavFocus)
            favBg = row.CreateChild("Rectangle")
            favBg.translation = [mainW + 6, 0]
            favBg.width = 58 : favBg.height = 64
            if favCellFocused
                favBg.color = Tern(chFav, THEME_GOLD(), THEME_ACCENT())
            else if chFav
                favBg.color = "0x3B2A27EB"
            else
                favBg.color = "0x3B2A27EB"
            end if
            favIcon = row.CreateChild("Poster")
            if favCellFocused and chFav
                favIcon.uri = "pkg:/images/ui/star_dark.png"
            else if favCellFocused
                favIcon.uri = "pkg:/images/ui/star_white.png"
            else if chFav
                favIcon.uri = "pkg:/images/ui/star_gold.png"
            else
                favIcon.uri = "pkg:/images/ui/star_outline.png"
            end if
            favIcon.width = 28 : favIcon.height = 28
            favIcon.translation = [mainW + 21, 18]
            favIcon.loadDisplayMode = "scaleToFit"
        else if m.fullPanelMode = "categories" and IsCatAdult(entry)
            lockBadge = row.CreateChild("Label")
            lockBadge.text = "+18" : lockBadge.translation = [ROW_W - 54, 0] : lockBadge.width = 48 : lockBadge.height = 64
            lockBadge.vertAlign = "center" : lockBadge.horizAlign = "center"
            lockBadge.font = ThemeFont(18, true) : lockBadge.color = THEME_GOLD()
        else if m.fullPanelMode = "categories"
            arrow = row.CreateChild("Label")
            arrow.text = ">" : arrow.translation = [ROW_W - 36, 0] : arrow.width = 28 : arrow.height = 64
            arrow.vertAlign = "center" : arrow.horizAlign = "center"
            arrow.font = ThemeFont(20, true) : arrow.color = Tern(focusedRow, Tern(isFavCatRow, "0x3B2A27FF", "0xFFFFFFFF"), THEME_MUTED())
        end if
    end for
    help = m.liveCatOverlay.CreateChild("Label")
    help.translation = [ROW_X, 958] : help.width = ROW_W : help.height = 26
    help.font = ThemeFont(17, false) : help.color = THEME_MUTED()
    backLbl = Tern(m.NAV[m.navIdx].id = "favs", "Atrás Cerrar", "Atrás Categorías")
    if m.fullPanelMode = "channels"
        help.text = Tern(m.fullPanelFavFocus, "OK Guardar/Quitar Favorito  ·  ◀ Canal", "OK Ver  ·  ▶ Favorito  ·  " + backLbl)
    else
        help.text = "OK Abrir carpeta  ·  Atrás Cerrar"
    end if
end sub
sub OpenFullLivePanel(focusFav = false as Boolean)
    RecoveryCancel()
    m.fullPanelFavFocus = focusFav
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
    m.fullPanelFavFocus = false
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
    m.liveProbeOverlayNode = invalid
    m.liveProbeOverlaySpinner = invalid
    RenderHeader()
    if m.liveGuideActive = true and m.liveProbeActive and m.items.Count() = 0
        MakeStatusLabel(Tern(m.liveProbeOverlayVisible, "Sintonizando canales...", "Aún no hay canales verificados"))
        RenderLiveProbeLoadingCard()
        RenderLiveProbeOverlay()
        return
    end if
    if m.liveProbeActive and m.items.Count() = 0 and m.NAV[m.navIdx].id = "vivo"
        MakeStatusLabel(Tern(m.liveProbeOverlayVisible, "Sintonizando canales...", "Aún no hay canales verificados"))
        RenderLiveProbeLoadingCard()
        RenderLiveProbeOverlay()
        return
    end if
    if m.gridState = "loading"
        MakeStatusLabel(Tern(m.liveProbeActive, "Verificando canales...", "Cargando..."))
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
        ScheduleLivePreview()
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
    isFav = IsChannelFav(it)
    playingCode = SafeStr(m.player.channelCode)
    isSelectedPlaying = (m.player.visible and playingCode <> "" and SafeStr(it.channelCode) = playingCode)
    preview = m.gridArea.CreateChild("Group")
    preview.translation = [40, 80]
    panel = preview.CreateChild("Rectangle")
    panel.width = 1044 : panel.height = 796
    panel.color = "0x0F2B2EFF"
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
    actions = ["Ver canal", Tern(isFav, "Quitar de favoritos", "Agregar a favoritos")]
    widths = [300, 360]
    x = 28
    for i = 0 to 1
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
    stepX = TILE_W() + GRID_GAP()
    stepY = tileH + TILE_LABEL_H() + GRID_GAP()
    for row = 0 to VisRows() - 1
        for col = 0 to GRID_COLS() - 1
            sk = m.gridArea.CreateChild("Poster")
            sk.width  = TILE_W()
            sk.height = tileH + TILE_LABEL_H()
            sk.translation = [col * stepX, row * stepY]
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
    isFavEmpty = (nav.id = "favs")
    if nav.id = "vivo" and HasCurrentCategory()
        if IsFavCat(m.categories[m.catIdx]) then isFavEmpty = true
    end if
    g = m.gridArea.CreateChild("Group")
    g.translation = [0, 170]
    badge = g.CreateChild("Rectangle")
    badge.width = 92
    badge.height = 92
    badge.translation = [795, 0]
    badge.color = THEME_SURFACE()
    if isFavEmpty
        starEmpty = g.CreateChild("Poster")
        starEmpty.uri = "pkg:/images/ui/star_gold.png"
        starEmpty.width = 48
        starEmpty.height = 48
        starEmpty.translation = [817, 22]
        starEmpty.loadDisplayMode = "scaleToFit"
    else
        icon = g.CreateChild("Label")
        icon.text = "—"
        icon.font = ThemeFont(38, true)
        icon.color = THEME_ACCENT_LT()
        icon.translation = [795, 0]
        icon.width = 92
        icon.height = 92
        icon.horizAlign = "center"
        icon.vertAlign  = "center"
    end if
    title = g.CreateChild("Label")
    title.font = ThemeFont(30, true)
    title.color = THEME_TEXT()
    title.translation = [0, 116]
    title.width = 1682
    title.horizAlign = "center"
    if isFavEmpty
        title.text = "Todavía no tienes favoritos"
    else if nav.id = "vivo" and HasCurrentCategory()
        if m.categories[m.catIdx].isPortalBucket = true
            title.text = "No hay canales disponibles en esta categoría en este momento"
        else
            title.text = Tern(nav.id = "history", "Aún no has visto contenido", "Todavía no hay contenido")
        end if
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
    if isFavEmpty
        sub_.text = "En TV en vivo, selecciona un canal y pulsa Derecha para elegir Agregar a favoritos."
    else
        sub_.text = Tern(nav.id = "history", "Aquí aparecerá lo que reproduzcas para que puedas retomarlo.", "Prueba con otra categoría.")
    end if
end sub
sub MakeTileGrid(isPoster as Boolean)
    if m.NAV = invalid then return
    if m.navIdx < 0 then return
    if m.navIdx >= m.NAV.Count() then return
    tileH   = Tern(isPoster, POSTER_TILE_H(), CH_TILE_H())
    labelH  = TILE_LABEL_H()
    stepX   = TILE_W() + GRID_GAP()
    stepY   = tileH + labelH + GRID_GAP()
    cols    = GRID_COLS()
    firstIdx = m.rowOffset * cols
    lastIdx  = firstIdx + (VisRows() * cols) - 1
    if lastIdx > m.items.Count() - 1 then lastIdx = m.items.Count() - 1
    for i = firstIdx to lastIdx
        it = m.items[i]
        col = i mod cols
        row = Int(i / cols) - m.rowOffset
        focused = (m.region = "grid") and (i = m.gridIdx)
        tile = m.gridArea.CreateChild("Group")
        tile.translation = [col * stepX, row * stepY]
        if focused
            ring = tile.CreateChild("Rectangle")
            ring.width  = TILE_W() + 12
            ring.height = tileH + labelH + 12
            ring.translation = [-6, -6]
            ring.color = THEME_ACCENT()
        end if
        wrap = tile.CreateChild("Poster")
        wrap.width = TILE_W()
        wrap.height = tileH + labelH
        wrap.loadDisplayMode = "scaleToFill"
        wrap.uri = Tern(isPoster, "pkg:/images/ui/glass_tile_poster.png", "pkg:/images/ui/glass_tile_land.png")
        posterUri = SafeStr(it._historyPoster)
        if posterUri = "" then posterUri = PosterImageUrl(it, TILE_W())
        if m.NAV[m.navIdx].id = "history"
            titleCard = tile.CreateChild("Rectangle")
            titleCard.width = TILE_W()
            titleCard.height = tileH
            titleCard.color = "0x173F42FF"
            titleLbl = tile.CreateChild("Label")
            titleLbl.translation = [12, 12]
            titleLbl.width = TILE_W() - 24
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
        SetRemotePoster(img, TILE_W(), tileH, posterUri)
        if isPoster and SafeStr(it.audioLanguage) <> ""
            audioBg = tile.CreateChild("Rectangle")
            audioBg.width = 122 : audioBg.height = 30 : audioBg.translation = [8, 8]
            audioBg.color = "0x0F2B2EEE"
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
                codecBg.translation = [TILE_W() - 128, 8]
                codecBg.color = "0x3B2A27E8"
                codecLbl = tile.CreateChild("Label")
                codecLbl.text = codecText.Replace("H.264/", "").Replace("H.265/", "")
                codecLbl.font = ThemeFont(15, true)
                codecLbl.color = "0xE9E4D6FF"
                codecLbl.translation = [TILE_W() - 128, 8]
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
                lockBg.translation = [TILE_W() - 42, 6]
                lockBg.color = "0x3B2A27CC"
                lockLbl = tile.CreateChild("Label")
                lockLbl.text = "+18"
                lockLbl.font = ThemeFont(13, true)
                lockLbl.color = THEME_GOLD()
                lockLbl.translation = [TILE_W() - 42, 6]
                lockLbl.width = 34
                lockLbl.height = 22
                lockLbl.horizAlign = "center"
                lockLbl.vertAlign  = "center"
            end if
        end if
        code = ItemCode(it)
        isFav = (code <> "" and m.favs[code] <> invalid)
        name = tile.CreateChild("Label")
        name.text = SafeStr(it.name)
        name.font = ThemeFont(26, true)
        name.color = THEME_TEXT()
        name.translation = [11, tileH]
        name.width  = TILE_W() - Tern(isFav, 40, 22)
        name.height = labelH
        name.vertAlign = "center"
        name.ellipsisText = "..."
        if isFav
            favPic = tile.CreateChild("Poster")
            favPic.uri = "pkg:/images/ui/star_gold.png"
            favPic.width = 22
            favPic.height = 22
            favPic.translation = [TILE_W() - 30, tileH + 16]
            favPic.loadDisplayMode = "scaleToFit"
        end if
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
function HasSpanishAudioMetadata(item as Dynamic) as Boolean
    if item = invalid then return false
    for each key in ["audioLanguage", "audioLanguages", "audio_language", "audio_languages", "audioTrackLanguages", "audio_track_languages", "dubbedLanguage", "dubbed_language", "audioTracks", "audio_tracks", "dubbing"]
        value = item[key]
        if value <> invalid
            if GetInterface(value, "ifArray") <> invalid
                for each row in value
                    if type(row) = "roAssociativeArray"
                        for each field in ["language", "Language", "name", "Name", "label", "Label", "code", "Code"]
                            if IsSpanishAudioLabel(row[field]) then return true
                        end for
                    else if IsSpanishAudioLabel(row)
                        return true
                    end if
                end for
            else if type(value) = "roAssociativeArray"
                for each field in value
                    if IsSpanishAudioLabel(value[field]) then return true
                end for
            else if IsSpanishAudioLabel(value)
                return true
            end if
        end if
    end for
    return false
end function
function IsVodSearchResult(item as Dynamic) as Boolean
    if item = invalid then return false
    kind = LCase(SafeStr(item.kind))
    programType = LCase(SafeStr(item.programType))
    return kind = "movie" or kind = "series" or programType = "movie" or programType = "teleplay" or programType = "vod"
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
    bg.translation = [x, y] : bg.width = width : bg.height = 44 : bg.color = "0x0F2B2EEE"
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
sub BuildVodSeasons(episodes as Object)
    groups = []
    positions = {}
    for each ep in episodes
        key = EpisodeSeasonKey(ep)
        mapKey = key
        if mapKey = "" then mapKey = "__episodes"
        idxValue = positions[mapKey]
        if idxValue = invalid
            label = "Episodios"
            if key <> "" then label = "Temporada " + key
            groups.Push({ key: key, name: label, episodes: [] })
            idxValue = groups.Count() - 1
            positions[mapKey] = idxValue
        end if
        groups[idxValue].episodes.Push(ep)
    end for
    m.vodDetailSeasons = groups
    if m.vodDetailSeasonIdx >= groups.Count() then m.vodDetailSeasonIdx = 0
    m.vodDetailEpisodeIdx = 0
end sub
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
    m.detailTask = Api_OpTask("itemData", { contentId: SafeStr(item.contentId) })
    if m.detailTask = invalid
        m.vodDetailLoading = false
        RenderVodDetail()
        return
    end if
    m.detailTask.ObserveField("rawResp", "OnVodDetailResp")
    m.detailTask.ObserveField("error", "OnVodDetailError")
    m.detailTask.control = "RUN"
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

sub OnVodDetailResp(event as Object)
    taskNode = event.GetRoSGNode()
    if taskNode = invalid or m.detailTask = invalid then return
    if not taskNode.isSameNode(m.detailTask) then return
    data = Api_ParseOp(event.GetData())
    if data <> invalid
        ad = data.assetData
        if ad = invalid then ad = data
        m.vodDetailData = ad
        if m.vodDetailMode = "series" and ad.simpleProgramList <> invalid
            m.vodDetailSeriesData = ad
            m.vodDetailEpisodes = ad.simpleProgramList
            for each ep in m.vodDetailEpisodes
                if FirstImageUrl(ep) = "" then ep.posterUrl = FirstImageUrl(m.vodDetailSeries)
            end for
            BuildVodSeasons(m.vodDetailEpisodes)
        end if
    end if
    m.vodDetailLoading = false
    RenderVodDetail()
end sub
sub OnVodDetailError(event as Object)
    taskNode = event.GetRoSGNode()
    if taskNode = invalid or m.detailTask = invalid then return
    if not taskNode.isSameNode(m.detailTask) then return
    m.vodDetailLoading = false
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

    m.top.SetFocus(true)
end sub
sub RenderVodDetail()
    g = m.vodDetailOverlay
    g.RemoveChildren(g.GetChildren(-1, 0))
    if m.vodDetailMode = "" and not m.vodErrorActive then g.visible = false : return
    g.visible = true
    bg = g.CreateChild("Rectangle")
    bg.width = 1920 : bg.height = 1080 : bg.color = "0x0F2B2EFF"
    card = g.CreateChild("Rectangle")
    card.translation = [64, 54] : card.width = 1792 : card.height = 972 : card.color = "0x0F2B2EFF"
    accentRail = g.CreateChild("Rectangle")
    accentRail.translation = [64, 54] : accentRail.width = 8 : accentRail.height = 972 : accentRail.color = THEME_ACCENT()
    if m.vodDetailMode = "series"
        RenderVodSeriesDetail(g)
    else if m.vodDetailMode <> ""
        RenderVodPlayableDetail(g)
    end if
    ' Popup superpuesto: spinner animado y mensaje mientras queden proveedores pendientes.
    if m.vodDetailMode = "movie" and m.hdOptionTasks <> invalid and m.hdOptionTasks.Count() > 0
        searchShade = g.CreateChild("Rectangle")
        searchShade.width = 1920 : searchShade.height = 1080
        searchShade.color = "0x0F2B2E88"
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
    playBg = g.CreateChild("Rectangle")
    playBg.translation = [570, 824] : playBg.width = 500 : playBg.height = 96
    playBg.color = Tern(m.vodDetailRegion = "play", THEME_ACCENT(), "0x1D4E52FF")
    play = g.CreateChild("Label")
    play.translation = [570, 824] : play.width = 500 : play.height = 96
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
sub OnVodDetailWarning(event as Object)
    if event.GetData() = 0 then StartVodDetailPlayback()
    if m.vodDetailWarning <> invalid then m.vodDetailWarning.UnobserveField("buttonSelected")
    m.vodDetailWarning = invalid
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
sub OpenSeries(it as Object)
    m.savedGrid = { items: m.items, gridIdx: m.gridIdx, rowOffset: m.rowOffset, title: m.sectionTitle.text }
    m.seriesContentId = SafeStr(it.contentId)
    m.seriesPoster    = FirstImageUrl(it)
    m.seriesMode      = true
    m.gridIdx   = 0
    m.rowOffset = 0
    m.gridState = "loading"
    m.sectionTitle.text = SafeStr(it.name)
    RenderHeader() : RenderGrid()
    if m.itemTask <> invalid then m.itemTask.control = "STOP"
    m.itemTask = Api_OpTask("itemData", { contentId: m.seriesContentId })
    if m.itemTask = invalid
        SetGridError("itemData", "operación ausente en kit") : return
    end if
    m.itemTask.ObserveField("rawResp", "OnEpisodesResp")
    m.itemTask.ObserveField("error",   "OnItemsError")
    m.itemTask.control = "RUN"
end sub
sub OnEpisodesResp(event as Object)
    data = Api_ParseOp(event.GetData())
    eps = []
    if data <> invalid
        ad = data.assetData
        if ad = invalid then ad = data
        if ad.simpleProgramList <> invalid then eps = ad.simpleProgramList
    end if
    for each e in eps
        if FirstImageUrl(e) = "" then e.posterUrl = m.seriesPoster
    end for
    m.items     = eps
    m.gridIdx   = 0
    m.rowOffset = 0
    m.gridState = Tern(eps.Count() > 0, "ready", "empty")
    RenderHeader() : RenderGrid()
end sub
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
            m.fullPanelFavFocus = false
            m.fullPanelWaiting = false
            m.content.visible = false

            m.liveCatOverlay.visible = false
            m.player.displayMode = "fullscreen"
            m.player.poke = true
        else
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
    m.player.columnId = Tern(seriesMode, 0, 87026)
    m.player.vodSeriesContentId = Tern(seriesMode, seriesId, "")
    m.player.vodContentId = SafeStr(it.contentId)
    it["_historySeriesMode"] = seriesMode
    it["_historySeriesContentId"] = seriesId
    HistoryAdd(it, "vod")
end sub
sub ShowExitConfirmDialog()
    if m.exitConfirmDlg <> invalid then return
    dlg = CreateObject("roSGNode", "StandardMessageDialog")
    if dlg = invalid then return
    dlg.title = "Salir de Praxi"
    dlg.message = "¿Deseas salir de la aplicación?"
    dlg.buttons = ["Salir", "Cancelar"]
    m.exitConfirmDlg = dlg
    dlg.ObserveField("buttonSelected", "OnExitConfirmButton")
    dlg.ObserveField("wasClosed", "OnExitConfirmClosed")
    scene = m.top.GetScene()
    if scene <> invalid then scene.dialog = dlg
end sub

sub OnExitConfirmButton(event as Object)
    dlg = event.GetRoSGNode()
    if dlg = invalid or m.exitConfirmDlg = invalid then return
    if not dlg.isSameNode(m.exitConfirmDlg) then return
    shouldExit = (event.GetData() = 0)
    dlg.UnobserveField("buttonSelected")
    dlg.UnobserveField("wasClosed")
    dlg.close = true
    m.exitConfirmDlg = invalid
    if shouldExit
        scene = m.top.GetScene()
        if scene <> invalid then scene.exitApp = true
    else
        m.top.SetFocus(true)
    end if
end sub

sub OnExitConfirmClosed(event as Object)
    dlg = event.GetRoSGNode()
    if dlg = invalid or m.exitConfirmDlg = invalid then return
    if not dlg.isSameNode(m.exitConfirmDlg) then return
    dlg.UnobserveField("buttonSelected")
    dlg.UnobserveField("wasClosed")
    m.exitConfirmDlg = invalid
    m.top.SetFocus(true)
end sub

sub ShowCodecWarning(idx as Integer, codec as String, codecKey as String)
    dlg = CreateObject("roSGNode", "StandardMessageDialog")
    dlg.title = "Formato de video no compatible"
    dlg.message = "Este Roku no pudo reproducir el formato " + codec + " de este título. Puedes intentar continuar de todos modos."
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
    if idx <> invalid and idx >= 0 and (idx < m.items.Count() or (idx = m.items.Count() and LiveProbeHasLoadMore()))
        m.gridIdx = idx
    end if
end sub

sub PlayLiveItem(idx as Integer, fullscreen as Boolean)
    if m.NAV = invalid then return
    if m.navIdx < 0 then return
    if m.navIdx >= m.NAV.Count() then return
    if idx < 0 or idx >= m.items.Count() then return
    ' Una reproducción nueva invalida cualquier reanudación pendiente del canal anterior.
    m.resumeLiveOnLoad = false
    if not m.recoveryInternal
        RecoveryCancel()
        m.recoveryRetryUsed = false
        m.tvSignalRetries = 0
    end if
    it = m.items[idx]
    if m.liveGuideContentNode <> invalid
        guideNodes = m.liveGuideContentNode.GetChildren(-1, 0)
        for each guideNode in guideNodes
            guideNode.shortDescriptionLine2 = ""
        end for
        if idx >= 0 and idx < guideNodes.Count()
            guideNodes[idx].shortDescriptionLine2 = "playing"
        end if
    end if
    StopLivePreview()
    PauseLiveProbesForPlayback()
    PauseLiveChannelInsertionForPlayback()
    m.tvStatusMessage = ""
    m.gridIdx = idx
    m.player.displayMode = Tern(fullscreen, "fullscreen", "embedded")
    m.liveFullscreen = fullscreen
    if fullscreen then PauseLiveChannelInsertionForFullscreen()
    m.content.visible = false

    if m.liveTvScreen <> invalid
        m.liveTvScreen.visible = true
        m.liveTvScreen.isFullscreen = fullscreen
        m.liveTvScreen.selectedIndex = idx
        m.liveTvScreen.channelName = SafeStr(it.name)
        m.liveTvScreen.playerState = "buffering"
        m.liveTvScreen.statusText = "Sintonizando " + SafeStr(it.name) + "..."
    end if
    m.player.visible = true
    if fullscreen then m.top.SetFocus(true)
    ' La geometría de cada modo la fija VideoPlayer (OnDisplayMode), no esta función.
    m.player.channelName = SafeStr(it.name)
    m.player.channelLogo = FirstImageUrl(it)
    catName = "TV en vivo"
    columnId = 76182
    inFavContext = (m.NAV[m.navIdx].id = "favs")
    if m.catIdx >= 0 and m.catIdx < m.categories.Count()
        catName = SafeStr(m.categories[m.catIdx].name)
        columnId = GetCatId(m.categories[m.catIdx])
        if IsFavCat(m.categories[m.catIdx]) then inFavContext = true
    end if
    if columnId <= 0
        if it._favColumnId <> invalid and AsInt(it._favColumnId) > 0
            columnId = AsInt(it._favColumnId)
        else if it._historyColumnId <> invalid and AsInt(it._historyColumnId) > 0
            columnId = AsInt(it._historyColumnId)
        else
            columnId = 76182
        end if
        if IsValidStr(SafeStr(it._favCategoryName)) then catName = SafeStr(it._favCategoryName)
    end if
    m.player.isFavorite = IsChannelFav(it)
    protected = IsLocked(it)
    if m.catIdx >= 0 and m.catIdx < m.categories.Count()
        if IsCatAdult(m.categories[m.catIdx]) then protected = true
    end if
    m.pendingLiveSave = invalid
    if not protected
        saveCatId = Tern(inFavContext, "-99", columnId.ToStr())
        m.pendingLiveSave = {
            channelId: LiveStableId(it), channelCode: SafeStr(it.channelCode), apiId: SafeStr(it.id),
            categoryId: saveCatId, categoryName: catName, provider: LiveProviderId(), protected: false
        }
    end if
    m.player.channelCategory = catName
    m.player.channelNumber = (idx + 1).ToStr()
    m.player.columnId = columnId
    m.player.localLiveExhausted = false
    if it._isLocalLive = true and it.candidateUrls <> invalid
        m.player.localLiveUrls = it.candidateUrls
    else
        m.player.localLiveUrls = []
    end if
    m.recoveryGeneration = m.recoveryGeneration + 1
    m.player.requestGeneration = m.recoveryGeneration
    m.recoveryState = "LOADING"
    m.recoveryWasPlaying = false
    m.switchingLive = true
    startupWatchSeconds = TvAttemptStartupSeconds()
    if it._isLocalLive = true and it.candidateUrls <> invalid
        ' Cada URL local dispone de 15 s completos, también durante la recuperación automática.
        startupWatchSeconds = it.candidateUrls.Count() * TvAttemptStartupSeconds() + 3
        if startupWatchSeconds < TvAttemptStartupSeconds() then startupWatchSeconds = TvAttemptStartupSeconds()
    end if
    RecoveryWatch("startup", startupWatchSeconds)
    m.player.channelCode = it.channelCode
    it["_historyColumnId"] = columnId
    HistoryAdd(it, "live")
    if fullscreen then m.player.poke = true
end sub
sub StopRecoveryTimers()
    if m.watchTimer <> invalid then m.watchTimer.control = "stop"
    m.watchTimer = invalid
    if m.tvSignalTimer <> invalid then m.tvSignalTimer.control = "stop"
    m.tvSignalTimer = invalid
    TvStableStop()
end sub
sub RecoveryCancel()
    StopRecoveryTimers()
    m.recoveryGeneration = m.recoveryGeneration + 1
    m.recoveryState = "IDLE"
    m.tvRecoveryReason = ""
    m.tvSignalRetries = 0
    m.player.statusMessage = ""
end sub
sub RecoveryWatch(kind as String, seconds as Integer)
    if m.watchTimer <> invalid then m.watchTimer.control = "stop"
    t = CreateObject("roSGNode", "Timer")
    t.AddField("generation", "integer", false)
    t.AddField("kind", "string", false)
    t.generation = m.recoveryGeneration
    t.kind = kind
    t.duration = seconds
    t.repeat = false
    t.ObserveField("fire", "OnRecoveryWatch")
    m.watchTimer = t
    t.control = "start"
end sub
sub OnRecoveryWatch(event as Object)
    t = event.GetRoSGNode()
    if t = invalid or m.watchTimer = invalid then return
    if not t.isSameNode(m.watchTimer) then return
    if t.generation <> m.recoveryGeneration then return
    kind = SafeStr(t.kind)
    m.watchTimer = invalid
    if kind = "startup"
        PraxiProviderLog("TV", "SEÑAL: venció el plazo de inicio")
        if AsInt(m.tvSignalRetries) > 0
            TvAttemptFailed("timeout_inicio")
        else
            TvSignalRecoveryStart("error")
        end if
    else if kind = "buffering"
        PraxiProviderLog("TV", "SEÑAL: venció el plazo de buffering")
        if AsInt(m.tvSignalRetries) > 0
            TvAttemptFailed("timeout_buffering")
        else
            TvBeginAttempt()
        end if
    end if
end sub
sub OnPlayerState(event as Object)
    if m.NAV = invalid then return
    if m.navIdx < 0 then return
    if m.navIdx >= m.NAV.Count() then return
    state = event.GetData()
    liveFull = (IsLiveSection(m.NAV[m.navIdx].id) and m.liveFullscreen and m.player.visible)
    if liveFull and m.player.stateGeneration <> m.recoveryGeneration then return
    if state = "playing"
        if m.watchTimer <> invalid then m.watchTimer.control = "stop"
        m.watchTimer = invalid
        if m.recoveryState = "WAITING" and m.tvSignalTimer <> invalid
            m.tvSignalTimer.control = "stop"
            m.tvSignalTimer = invalid
        end if
        if m.recoveryState = "WAITING" or m.recoveryState = "RECOVERING" or m.recoveryState = "BUFFERING" or (m.recoveryState = "LOADING" and AsInt(m.tvSignalRetries) > 0)
            m.recoveryState = "VERIFYING"
        else
            m.recoveryState = "PLAYING"
        end if
        m.recoveryWasPlaying = true
        TvStableStart()
        m.player.statusMessage = ""
        m.switchingLive = false
        if m.liveTvScreen <> invalid
            m.liveTvScreen.playerState = "playing"
            m.liveTvScreen.statusText = ""
        end if
        if TvGuideContext()
            m.liveProbeOverlayVisible = false
            m.liveProbeOverlayExpired = true
            if m.liveProbeOverlayTimer <> invalid
                m.liveProbeOverlayTimer.control = "stop"
                m.liveProbeOverlayTimer = invalid
            end if
            if m.liveTuneOverlay <> invalid then m.liveTuneOverlay.visible = false
            if m.liveTuneSpinner <> invalid then m.liveTuneSpinner.control = "stop"
        end if
        if m.pendingLiveSave <> invalid then SavePendingLive()
        m.startupPlayback = false
    else if state = "buffering" and IsLiveSection(m.NAV[m.navIdx].id) and m.player.visible
        if m.recoveryState = "PLAYING"
            TvSignalRecoveryStart("buffering")
        else if m.recoveryState = "VERIFYING"
            TvStableStop()
            m.recoveryState = "BUFFERING"
            m.player.statusMessage = "Recuperando la señal..."
            RecoveryWatch("buffering", TvAttemptBufferingSeconds())
        else if m.recoveryState = "WAITING"
            if m.tvSignalTimer <> invalid and SafeStr(m.tvSignalTimer.kind) = "next" then return
            TvStableStop()
            if m.tvSignalTimer <> invalid then m.tvSignalTimer.control = "stop"
            m.tvSignalTimer = invalid
            m.recoveryState = "BUFFERING"
            m.player.statusMessage = "Señal débil"
            RecoveryWatch("buffering", TvAttemptBufferingSeconds())
        else if m.recoveryState = "LOADING" and AsInt(m.tvSignalRetries) > 0
            ' En fuentes locales se conserva el plazo agregado de 15 s por alternativa.
            localAlternativesPending = false
            if m.player.localLiveUrls <> invalid
                if m.player.localLiveUrls.Count() > 0 and m.player.localLiveExhausted <> true then localAlternativesPending = true
            end if
            if not localAlternativesPending
                TvStableStop()
                m.recoveryState = "BUFFERING"
                m.player.statusMessage = "Recuperando la señal..."
                if m.liveTvScreen <> invalid then m.liveTvScreen.playerState = "buffering"
                PraxiProviderLog("TV", "SEÑAL: buffering durante intento " + AsInt(m.tvSignalRetries).ToStr() + " · plazo 12 s")
                RecoveryWatch("buffering", TvAttemptBufferingSeconds())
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
        m.switchingLive = false
        m.pendingLiveSave = invalid
        if IsLiveSection(m.NAV[m.navIdx].id)
            if m.recoveryState = "VERIFYING" or (AsInt(m.tvSignalRetries) > 0 and m.recoveryState <> "PLAYING" and m.recoveryState <> "IDLE")
                TvAttemptFailed("error")
            else
                RecoverOrFallback("error")
            end if
            return
        end if
        if TryAutoBridgeVodOnError() then return
        if m.vodErrorActive then return
        ShowVodPlaybackError(false)
    else if (state = "stopped" or state = "closed" or state = "finished") and m.player.visible
        if IsLiveSection(m.NAV[m.navIdx].id)
            if not m.switchingLive
                if m.recoveryState = "VERIFYING" or (AsInt(m.tvSignalRetries) > 0 and m.recoveryState <> "PLAYING" and m.recoveryState <> "IDLE")
                    TvAttemptFailed("interrupted")
                else
                    RecoverOrFallback("interrupted")
                end if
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
        if m.portalFbTask <> invalid then m.portalFbTask.control = "STOP" : m.portalFbTask = invalid
        if m.portalFbEpTask <> invalid then m.portalFbEpTask.control = "STOP" : m.portalFbEpTask = invalid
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
    if not m.player.visible or m.closingPlayer then return
    tvContext = TvGuideContext()
    ClosePlayerCore()
    if tvContext then TvAfterPlayerClosed()
end sub

sub ClosePlayerCore()
    if not m.player.visible or m.closingPlayer then return
    m.closingPlayer = true
    RecoveryCancel()
    if m.liveTvScreen <> invalid
        m.liveTvScreen.visible = false
        m.liveTvScreen.isFullscreen = false
    end if
    m.player.visible = false
    m.switchingLive = false
    m.pendingLiveSave = invalid
    m.startupPlayback = false
    if m.hdResolveTask <> invalid then m.hdResolveTask.control = "STOP" : m.hdResolveTask = invalid
    if m.lacResolveTask <> invalid then m.lacResolveTask.control = "STOP" : m.lacResolveTask = invalid
    if m.portalFbTask <> invalid then m.portalFbTask.control = "STOP" : m.portalFbTask = invalid
    if m.portalFbEpTask <> invalid then m.portalFbEpTask.control = "STOP" : m.portalFbEpTask = invalid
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
    m.top.SetFocus(true)
    if m.vodDetailMode <> "" then RenderVodDetail() else RenderGrid()
    m.closingPlayer = false
end sub
function PinLoad() as String
    if v4a10() then return "configured"
    return ""
end function
sub PinSave(pin as String)
    if v4a11(pin) then m.adultPin = "configured"
end sub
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
sub OnPinCreateChange(event as Object)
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
sub OnPinVerifyChange(event as Object)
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
        RenderRail()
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
    dlg.message = msg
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
    m.lastSearch = invalid
end sub
sub ClearFavoritesMemory()
    if m.NAV = invalid then return
    if m.navIdx < 0 then return
    if m.navIdx >= m.NAV.Count() then return
    m.favList = []
    m.favs = {}
    RefreshFavCategoryLabel()
    if m.player.visible then m.player.isFavorite = false
    inFavList = (m.NAV[m.navIdx].id = "favs")
    if m.NAV[m.navIdx].id = "vivo" and HasCurrentCategory()
        if IsFavCat(m.categories[m.catIdx]) then inFavList = true
    end if
    if inFavList
        if m.player.visible and not m.liveFullscreen then ClosePlayer()
        m.items = []
        m.gridIdx = 0 : m.rowOffset = 0 : m.gridState = "empty"
    end if
    RenderRail() : RenderHeader() : RenderGrid()
end sub
sub ToggleFav()
    if m.NAV = invalid then return
    if m.navIdx < 0 then return
    if m.navIdx >= m.NAV.Count() then return
    navId = m.NAV[m.navIdx].id
    if (m.region <> "grid" and m.region <> "grid_fav" and m.region <> "preview") or IsVodSection(navId) or navId = "search" then return
    if m.gridIdx < 0 or m.gridIdx >= m.items.Count() then return
    it = m.items[m.gridIdx]
    if navId = "history" and SafeStr(it._historyKind) = "vod" then return
    if IsLocked(it) then return
    if HasCurrentCategory()
        if IsCatAdult(m.categories[m.catIdx]) then return
    end if
    added = ToggleFavItem(it)
    if m.player.visible and SafeStr(m.player.channelCode) <> "" and SafeStr(m.player.channelCode) = SafeStr(it.channelCode)
        m.player.isFavorite = added
    end if
    ShowUiNotice(Tern(added, "Agregado a Favoritos: " + SafeStr(it.name), "Quitado de Favoritos: " + SafeStr(it.name)))
    viewingFavs = (navId = "favs")
    if navId = "vivo" and HasCurrentCategory()
        if IsFavCat(m.categories[m.catIdx]) then viewingFavs = true
    end if
    if viewingFavs
        m.items = FavItems()
        if m.items.Count() = 0
            if m.player.visible and not m.liveFullscreen then ClosePlayer()
            m.gridIdx = 0
            m.rowOffset = 0
            m.gridState = "empty"
            m.region = "nav"
        else
            if m.gridIdx >= m.items.Count() then m.gridIdx = m.items.Count() - 1
            EnsureLiveChannelVisible()
        end if
    end if
    RenderRail() : RenderCategories() : RenderGrid()
end sub
sub ResetLiveScreenForMenu()
    ' Desmontar TV y restaurar la capa de catálogo al volver a navegación.
    StopLiveChannelProbe()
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
    leavingLive = (IsLiveSection(m.NAV[m.navIdx].id) and not IsLiveSection(m.NAV[i].id))
    if m.NAV[m.navIdx].id = "vivo" and m.catIdx >= 0 and m.catIdx < m.categories.Count()
        if not IsCatAdult(m.categories[m.catIdx]) then m.savedLiveCatIdx = m.catIdx
    end if
    if leavingLive
        StopLivePreview()
        if m.player.visible then ClosePlayer()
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
    end if
    m.navIdx     = i
    m.navCursor  = i
    m.section    = m.NAV[i].id
    m.catIdx     = Tern(m.NAV[i].id = "vivo", m.savedLiveCatIdx, 0)
    m.liveCatCursor = m.catIdx
    if m.NAV[i].id = "vivo" and not m.player.visible and m.liveSessionChannelId <> "" then m.resumeLiveOnLoad = true
    m.gridIdx    = 0
    m.region     = "nav"
    m.adultUnlocked   = false   ' al cambiar de sección se resetea el desbloqueo
    m.adultPendingCat = -1
    RenderRail()
    LoadCategoriesForSection()
end sub
sub EnterContent()
    if m.NAV = invalid then return
    if m.navIdx < 0 then return
    if m.navIdx >= m.NAV.Count() then return
    if m.region = "nav" and m.navCursor <> m.navIdx
        if m.navCursor < 0 or m.navCursor >= m.NAV.Count() then return
        target = m.NAV[m.navCursor]
        if target.id = "search"
            StopLivePreview()
            m.navIdx = m.navCursor
            m.section = target.id
            RenderRail() : RenderHeader()
            ShowSearchDialog()
            return
        else if target.id = "settings"
            StopLivePreview()
            m.navIdx = m.navCursor
            m.section = target.id
            RenderRail() : RenderHeader()
            scene = m.top.GetScene()
            if scene <> invalid then scene.showSettings = true
            return
        end if
        m.pendingEnter = true
        SetSection(m.navCursor)
        return
    end if
    id = m.NAV[m.navIdx].id
    if id = "search"
        ShowSearchDialog()
        return
    else if id = "settings"
        scene = m.top.GetScene()
        if scene <> invalid then scene.showSettings = true
        return
    else if id = "home" or id = "history" or id = "framextv" or id = "fxseries"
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
    RenderRail()
    RenderCategories()
    RenderGrid()
    if m.region = "grid" then FocusContentGrid()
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
    if m.region = "nav" then RenderRail()
end sub
sub ShowSearchDialog()
    StopLivePreview()
    dlg = CreateObject("roSGNode", "KeyboardDialog")
    dlg.title = "Buscar películas o series"
    dlg.buttons = ["Buscar", "Cancelar"]
    m.searchText = ""
    if m.lastSearch <> invalid
        dlg.text = m.lastSearch
        m.searchText = m.lastSearch
    end if
    m.searchCancel = false
    m.searchDlg = dlg
    dlg.ObserveField("text",           "OnSearchText")
    dlg.ObserveField("buttonSelected", "OnSearchButton")
    dlg.ObserveField("wasClosed",      "OnSearchClosed")
    m.top.GetScene().dialog = dlg
end sub
sub OnSearchText(event as Object)
    m.searchText = SafeStr(event.GetData())
end sub
sub OnSearchButton(event as Object)
    idx = event.GetData()
    if idx = 1 then m.searchCancel = true   ' "Cancelar"
    if m.searchDlg <> invalid then m.searchDlg.close = true
end sub
sub OnSearchClosed(event as Object)
    term = m.searchText
    cancel = m.searchCancel
    m.searchDlg = invalid
    m.top.SetFocus(true)   ' devolver el foco a HomeScreen tras cerrar el teclado
    if not cancel and term <> invalid and Len(term) > 0 then RunSearch(term)
end sub
sub RunSearch(term as String)
    m.lastSearch = term
    m.region = "grid"
    m.gridIdx = 0
    m.rowOffset = 0
    m.items = []
    m.gridState = "loading"
    m.sectionTitle.text = "Resultados: " + term
    RenderHeader() : RenderRail() : RenderGrid()
    StartMultiSourceSearch(term)
    if m.searchTask <> invalid then m.searchTask.control = "STOP"
    m.searchTask = Api_OpTask("search", { value: term, page: 1 })
    if m.searchTask = invalid
        return
    end if
    m.searchTask.ObserveField("rawResp", "OnSearchResp")
    m.searchTask.ObserveField("error",   "OnSearchErr")
    m.searchTask.control = "RUN"
end sub
sub OnSearchResp(event as Object)
    raw = event.GetData()
    data = Api_ParseOp(raw)
    if data = invalid
        SetGridError("search", "respuesta inválida: " + Left(SafeStr(raw), 220))
        return
    end if
    items = []
    if data <> invalid and data.resourceResult <> invalid and data.resourceResult.resourceList <> invalid
        items = data.resourceResult.resourceList
    end if
    if data <> invalid and data.seriesResult <> invalid and data.seriesResult.seriesList <> invalid
        for each s in data.seriesResult.seriesList
            items.Push(s)
        end for
    end if
    safeItems = []
    for each result in items
        if not IsLocked(result)
            if IsVodSearchResult(result)
                if HasSpanishAudioMetadata(result) then safeItems.Push(result)
            else
                safeItems.Push(result)
            end if
        end if
    end for
    MergeSearchItems(safeItems)
end sub
sub OnSearchErr(event as Object)
    if Api_LicenseGone(event.GetData()) then return
    SetGridError("search", event.GetData())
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
    if m.NAV[m.navIdx].id = "vivo" and m.liveLocalLoaded
        StopLiveChannelProbe()
        StartLiveChannelProbe(false)
    end if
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

function StartVodSeekHold(key as String) as Boolean
    if m.seekHoldKey <> ""
        if m.seekHoldKey <> key then return false
        return true
    end if
    m.seekHoldKey = key
    m.seekHoldTier = 0

    m.seekHoldTimer5 = CreateObject("roSGNode", "Timer")
    if m.seekHoldTimer5 <> invalid
        m.seekHoldTimer5.duration = 5.0
        m.seekHoldTimer5.repeat = false
        m.seekHoldTimer5.ObserveField("fire", "OnVodSeekHold5Elapsed")
        m.seekHoldTimer5.control = "start"
    end if

    m.seekHoldTimer10 = CreateObject("roSGNode", "Timer")
    if m.seekHoldTimer10 <> invalid
        m.seekHoldTimer10.duration = 10.0
        m.seekHoldTimer10.repeat = false
        m.seekHoldTimer10.ObserveField("fire", "OnVodSeekHold10Elapsed")
        m.seekHoldTimer10.control = "start"
    end if
    return true
end function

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

sub OnVodSeekHold5Elapsed(event as Object)
    timer = event.GetRoSGNode()
    if timer = invalid or m.seekHoldTimer5 = invalid then return
    if not timer.isSameNode(m.seekHoldTimer5) then return
    timer.UnobserveField("fire")
    m.seekHoldTimer5 = invalid
    if m.seekHoldKey <> "" and m.player <> invalid and m.player.visible
        m.seekHoldTier = 1
    end if
end sub

sub OnVodSeekHold10Elapsed(event as Object)
    timer = event.GetRoSGNode()
    if timer = invalid or m.seekHoldTimer10 = invalid then return
    if not timer.isSameNode(m.seekHoldTimer10) then return
    timer.UnobserveField("fire")
    m.seekHoldTimer10 = invalid
    if m.seekHoldKey <> "" and m.player <> invalid and m.player.visible
        m.seekHoldTier = 2
    end if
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
    PauseLiveChannelInsertionAfterFullscreen()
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
            videoNode.height = 648
        end if
        if bgNode <> invalid
            bgNode.translation = [0, 216]
            bgNode.width = 1152
            bgNode.height = 648
        end if
        TvFocusVideo()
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
        else if key = "OK" or key = "left"
            OpenFullLivePanel(false)
        else if key = "right"
            OpenFullLivePanel(true)
        else if key = "options"
            if m.gridIdx >= 0 and m.gridIdx < m.items.Count()
                cur = m.items[m.gridIdx]
                adultCategory = false
                if HasCurrentCategory()
                    if IsCatAdult(m.categories[m.catIdx]) then adultCategory = true
                end if
                if not IsLocked(cur) and not adultCategory
                    added = ToggleFavItem(cur)
                    m.player.isFavorite = added
                    m.player.poke = true
                    ShowFavToast(Tern(added, "Agregado a Favoritos: " + SafeStr(cur.name), "Quitado de Favoritos: " + SafeStr(cur.name)))
                end if
            end if
        else if key = "back"
            ExitLiveFullscreen()
            RenderRail() : RenderHeader() : RenderGrid()
        else
            m.player.poke = true
        end if
        return true
    end if
    if key = "back"
        if m.fullPanelMode = "channels" and m.fullPanelFavFocus
            m.fullPanelFavFocus = false
            RenderFullLivePanel()
            return true
        end if
        if m.NAV[m.navIdx].id = "favs"
            CloseFullLivePanel()
            return true
        end if
        if m.fullPanelMode = "channels" or m.fullPanelMode = "loading"
            m.fullPanelFavFocus = false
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
    else if key = "right" and m.fullPanelMode = "channels" and m.items.Count() > 0
        m.fullPanelFavFocus = true
        RenderFullLivePanel()
    else if key = "left" and m.fullPanelMode = "channels"
        if m.fullPanelFavFocus
            m.fullPanelFavFocus = false
            RenderFullLivePanel()
        else if m.NAV[m.navIdx].id = "vivo" and HasCurrentCategory()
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
            if m.fullPanelFavFocus
                if m.fullPanelCursor < 0 or m.fullPanelCursor >= m.items.Count() then m.fullPanelCursor = 0
                cur = m.items[m.fullPanelCursor]
                adultCategory = false
                if HasCurrentCategory()
                    if IsCatAdult(m.categories[m.catIdx]) then adultCategory = true
                end if
                if not IsLocked(cur) and not adultCategory
                    added = ToggleFavItem(cur)
                    if SafeStr(m.player.channelCode) = SafeStr(cur.channelCode) then m.player.isFavorite = added
                    ShowFavToast(Tern(added, "Agregado a Favoritos: " + SafeStr(cur.name), "Quitado de Favoritos: " + SafeStr(cur.name)))
                    isFavContext = (m.NAV[m.navIdx].id = "favs")
                    if m.NAV[m.navIdx].id = "vivo" and HasCurrentCategory()
                        if IsFavCat(m.categories[m.catIdx]) then isFavContext = true
                    end if
                    if isFavContext
                        m.items = FavItems()
                        if m.items.Count() = 0
                            ExitLiveFullscreen()
                            ClosePlayer()
                            m.gridState = "empty"
                            m.region = "nav"
                            RenderRail() : RenderHeader() : RenderGrid()
                            return true
                        else if m.fullPanelCursor >= m.items.Count()
                            m.fullPanelCursor = m.items.Count() - 1
                        end if
                    end if
                    RenderFullLivePanel()
                end if
            else
                idx = m.fullPanelCursor
                if m.catIdx >= 0 and m.catIdx < m.categories.Count()
                    m.fullPanelPositions[GetCatId(m.categories[m.catIdx]).ToStr()] = idx
                end if
                CloseFullLivePanel()
                RequestFullLiveChannel(idx)
            end if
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
            ExitLiveGuideToMenu()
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
        if key = "back"
            ReturnToLiveGuide()
            return true
        end if
        if m.region = "liveVideo"
            if key = "right"
                TvFocusList()
                return true
            else if key = "OK"
                if not m.player.visible
                    m.liveTvScreen.statusText = "Elige un canal de la lista"
                    TvFocusList()
                    return true
                end if
                m.liveFullscreen = true
                PauseLiveChannelInsertionForFullscreen()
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
                if idx = m.items.Count() and LiveProbeHasLoadMore()
                    LoadMoreLiveChannels()
                else if idx >= 0 and idx < m.items.Count()
                    PlayLiveItem(idx, false)
                end if
                return true
            else if key = "up" or key = "down"
                idx = m.liveTvScreen.selectedIndex
                if key = "up" then idx = idx - 1 else idx = idx + 1
                if idx < 0 then idx = 0
                listCount = m.items.Count()
                if LiveProbeHasLoadMore() then listCount = listCount + 1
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
        if key = "back"
            m.pendingEnter = false
            ShowExitConfirmDialog()
        end if
        return true
    end if
    if m.vodErrorActive then return HandleVodErrorKey(key)
    if m.player.visible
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
        else if isVod and key = "options"
            if SafeStr(m.player.statusMessage) <> ""
                if TryAutoBridgeVodOnError() then return true
            else
                m.player.transport = "cycleaudio"
            end if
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
        if m.region = "nav"
            if CountStarPress() then return true
        else
            ToggleFav()
        end if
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
    if m.region = "nav"
        if m.NAV[m.navIdx].id = "vivo" and m.navCursor = m.navIdx and m.categories.Count() > 0
            m.liveCatCursor = m.catIdx
            m.region = "cats"
            RenderRail() : RenderCategories() : RenderGrid()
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
                RenderRail() : RenderCategories() : RenderGrid()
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
            RenderRail()
            RenderCategories()
            RenderGrid()
        end if
    else if m.region = "grid_fav"
        ToggleFav()
    else if m.region = "preview"
        if IsLiveSection(m.NAV[m.navIdx].id)
            if m.previewBtnIdx = 1
                ToggleFav()
            else if m.previewBtnIdx = 2 and m.NAV[m.navIdx].id = "vivo" and m.categories.Count() > 0
                m.liveCatCursor = m.catIdx
                m.region = "cats"
                RenderRail() : RenderCategories() : RenderGrid()
            else if m.previewBtnIdx = 3 and m.NAV[m.navIdx].id = "vivo"
                ShowLiveChannelSearchDialog()
            else if m.player.visible and SafeStr(m.player.channelCode) <> ""
                if m.gridIdx >= 0 and m.gridIdx < m.items.Count()
                    if SafeStr(m.player.channelCode) = SafeStr(m.items[m.gridIdx].channelCode)
                        m.liveFullscreen = true
                        PauseLiveChannelInsertionForFullscreen()
                        m.fullPanelMode = ""
                        m.fullPanelFavFocus = false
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
            OpenItem(m.gridIdx)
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
        ExitLiveGuideToMenu()
        return true
    end if
    if m.region = "grid_fav"
        m.region = "grid"
        RenderGrid()
        return true
    else if m.region = "grid"
        if m.seriesMode
            ExitSeries()
            return true
        end if
        if IsLiveSection(m.NAV[m.navIdx].id)
            m.region = "nav"
        else if m.NAV[m.navIdx].id = "home" or m.NAV[m.navIdx].id = "history" or m.NAV[m.navIdx].id = "search" or m.NAV[m.navIdx].id = "framextv" or m.NAV[m.navIdx].id = "fxseries"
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
    else if m.region = "preview"
        m.region = "nav"
    else
        return false ' ya estamos en "nav": dejar que suba (salir de la app)
    end if
    if m.region = "nav" and IsLiveSection(m.NAV[m.navIdx].id) then ResetLiveScreenForMenu()
    RenderRail()
    RenderCategories()
    RenderGrid()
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
    if r = "nav"
        if d = "up"
            if m.navCursor > 0
                m.navCursor = m.navCursor - 1
                RenderRail()
            end if
        else if d = "down"
            if m.navCursor < m.NAV.Count() - 1
                m.navCursor = m.navCursor + 1
                RenderRail()
            end if
        else if d = "right"
            if IsLiveSection(m.NAV[m.navIdx].id) and m.navCursor = m.navIdx and m.gridState = "ready" and m.items.Count() > 0
                m.region = "preview"
                m.previewBtnIdx = 0
                RenderRail() : RenderCategories() : RenderGrid()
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
                RenderRail() : RenderCategories()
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
                RenderRail()
                RenderCategories()
                RenderGrid()
            end if
        end if
        return
    end if
    if r = "grid_fav"
        n = m.items.Count()
        if d = "left"
            m.region = "grid"
            RenderGrid()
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
    if r = "grid"
        if m.gridState <> "ready"
            if d = "left"
                m.region = "nav"
                RenderRail()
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
                else
                    m.region = "grid_fav"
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
        RenderRail() : RenderCategories() : RenderGrid()
        return
    end if
end sub
function PraxiMenuItems() as Object
    out = []
    if PraxiIsKids()
        out.Push({ id: "vivo", label: "TV en vivo", icon: "pkg:/images/nav/live.png" })
        out.Push({ id: "lacartoons", label: "Caricaturas", icon: "pkg:/images/nav/kids.png" })
    else
        out.Push({ id: "vivo", label: "TV en vivo", icon: "pkg:/images/nav/live.png" })
        out.Push({ id: "framextv", label: "Películas", icon: "pkg:/images/nav/movies.png" })
        out.Push({ id: "fxseries", label: "Series", icon: "pkg:/images/nav/series.png" })
        out.Push({ id: "youtube", label: "Youtube Premium", icon: "pkg:/images/nav/home.png" })
        out.Push({ id: "lacartoons", label: "Infantil", icon: "pkg:/images/nav/kids.png" })
        out.Push({ id: "search", label: "Buscar", icon: "pkg:/images/nav/search.png" })
        out.Push({ id: "history", label: "Historial", icon: "pkg:/images/nav/history.png" })
        out.Push({ id: "settings", label: "Ajustes", icon: "pkg:/images/nav/settings.png" })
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
        if m.player.visible then ClosePlayer()
        m.menu.items = PraxiMenuItems()
        m.menu.cursorId = m.NAV[m.navIdx].id
        m.menu.visible = true
        m.menu.SetFocus(true)
    else if m.menuVisible = true
        m.menuVisible = false
        m.menu.visible = false
        m.top.SetFocus(true)
    end if
end sub

sub RefocusMenu()
    if m.menuVisible = true then m.menu.SetFocus(true)
end sub

sub OnMenuBackPressed(event as Object)
    if event.GetData() <> true then return
    m.menu.backPressed = false
    if m.menuVisible = true and m.region = "nav"
        ShowExitConfirmDialog()
    end if
end sub

sub OnMenuPick(event as Object)
    id = SafeStr(event.GetData())
    if id = "" then return
    if id = "switch"
        StopLivePreview()
        if m.player.visible then ClosePlayer()
        m.top.showProfile = true
        return
    end if
    idx = NavIndexOf(id)
    if idx < 0 then return
    if id = "search"
        StopLivePreview()
        m.navIdx = idx
        m.navCursor = idx
        m.section = id
        RenderRail() : RenderHeader()
        ShowSearchDialog()
        return
    end if
    if id = "settings"
        StopLivePreview()
        m.navIdx = idx
        m.navCursor = idx
        m.section = id
        RenderRail() : RenderHeader()
        scene = m.top.GetScene()
        if scene <> invalid then scene.showSettings = true
        return
    end if
    if id = "vivo" and m.liveStartupPending = true
        m.liveStartupPending = false
        m.startupActive = true
        m.startupTriedCats = {}
    end if
    m.gridState = "loading"
    m.navCursor = idx
    m.pendingEnter = true
    SetSection(idx)
end sub

sub OnProfileChanged(event as Object)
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
    m.catCache = {}
    m.itemCache = {}
    m.savedLiveCatIdx = Tern(PraxiIsKids(), 0, 2)
    m.pendingEnter = false
    m.adultUnlocked = false
    m.adultPendingCat = -1
    m.adultPendingIdx = -1
    m.categories = []
    m.items = []
    m.catIdx = 0
    m.gridIdx = 0
    m.rowOffset = 0
    m.gridState = "ready"
    m.region = "nav"
    m.menuVisible = false
    StopLivePreview()
    if m.player.visible then ClosePlayer()
    RenderRail()
end sub

function ProfileLiveCategories() as Object
    cats = LocalLiveCategories()
    if not PraxiIsKids() then return cats
    out = []
    for each c in cats
        if c.isPortalBucket = true and SafeStr(c.portalBucket) = "kids" then out.Push(c)
    end for
    return out
end function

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
            if TryPortalVodFallback(m.lastVodPlaybackItem) then return true
        end if
    end if
    return false
end function

function TryPortalVodFallback(it as Object) as Boolean
    if it = invalid then return false
    q = SafeStr(it.cleanTitle)
    if q = "" and it._hdRawItem <> invalid then q = SafeStr(it._hdRawItem.seriesTitle)
    if q = "" and it._hdRawItem <> invalid then q = SafeStr(it._hdRawItem.title)
    if q = "" then q = CleanSearchTitleForBridge(SafeStr(it.name))
    if q = "" then return false
    m.player.statusMessage = "Tú solo disfruta. Nosotros nos encargamos de todo."
    m.portalFallbackTarget = it
    if m.portalFbTask <> invalid then m.portalFbTask.control = "STOP"
    m.portalFbTask = Api_OpTask("search", { value: q, page: 1 })
    if m.portalFbTask = invalid then return false
    m.portalFbTask.ObserveField("rawResp", "OnPortalVodFallbackSearchResp")
    m.portalFbTask.ObserveField("error",   "OnPortalVodFallbackErr")
    m.portalFbTask.control = "RUN"
    return true
end function

sub OnPortalVodFallbackSearchResp(event as Object)
    if m.vodErrorActive then return
    data = Api_ParseOp(event.GetData())
    hits = []
    if data <> invalid and data.assetList <> invalid then hits = data.assetList
    if data <> invalid and data.list <> invalid and hits.Count() = 0 then hits = data.list
    if hits.Count() = 0
        ShowVodPlaybackError(false)
        return
    end if
    firstHit = hits[0]
    cId = SafeStr(firstHit.contentId)
    if cId = "" then cId = SafeStr(firstHit.id)
    if cId = ""
        ShowVodPlaybackError(false)
        return
    end if
    if IsSeries(firstHit)
        m.portalFbSeriesId = cId
        if m.portalFbEpTask <> invalid then m.portalFbEpTask.control = "STOP"
        m.portalFbEpTask = Api_OpTask("itemData", { contentId: cId })
        if m.portalFbEpTask = invalid
            ShowVodPlaybackError(false)
            return
        end if
        m.portalFbEpTask.ObserveField("rawResp", "OnPortalVodFallbackEpResp")
        m.portalFbEpTask.ObserveField("error",   "OnPortalVodFallbackErr")
        m.portalFbEpTask.control = "RUN"
        return
    end if
    m.player.statusMessage = ""
    m.player.columnId = 87026
    m.player.vodSeriesContentId = ""
    m.player.vodContentId = cId
end sub

sub OnPortalVodFallbackEpResp(event as Object)
    if m.vodErrorActive then return
    data = Api_ParseOp(event.GetData())
    eps = []
    if data <> invalid
        ad = data.assetData
        if ad = invalid then ad = data
        if ad <> invalid and ad.simpleProgramList <> invalid then eps = ad.simpleProgramList
    end if
    if eps.Count() = 0
        ShowVodPlaybackError(false)
        return
    end if
    wantedEp = 1
    if m.portalFallbackTarget <> invalid
        wantedEp = AsInt(m.portalFallbackTarget.episodeNumber)
        if wantedEp <= 0 and m.portalFallbackTarget._hdRawItem <> invalid
            wantedEp = AsInt(m.portalFallbackTarget._hdRawItem.episode)
        end if
    end if
    if wantedEp < 1 then wantedEp = 1
    idx = wantedEp - 1
    if idx < 0 then idx = 0
    if idx >= eps.Count() then idx = 0
    chosen = eps[idx]
    epCid = SafeStr(chosen.contentId)
    if epCid = "" then epCid = SafeStr(chosen.id)
    if epCid = ""
        ShowVodPlaybackError(false)
        return
    end if
    m.player.statusMessage = ""
    m.player.columnId = 0
    m.player.vodSeriesContentId = SafeStr(m.portalFbSeriesId)
    m.player.vodContentId = epCid
end sub

sub OnPortalVodFallbackErr(event as Object)
    if m.vodErrorActive then return
    ShowVodPlaybackError(false)
end sub

function ClassifyPortalChannelBucket(ch as Object) as String
    nm = LCase(SafeStr(ch.name) + " " + SafeStr(ch.categoryName) + " " + SafeStr(ch.group))
    for each kw in ["espn", "fox sport", "tudn", "tyc", "directv", "dsport", "win ", "gol", "futbol", "fútbol", "ufc", "wwe", "nba", "nfl", "mlb", "f1", "formula", "dazn", "bein", "claro sport", "sky sport", "afizzionados", "aym", "px ", "adrenalina", "tnt sport", "tenis", "box", "fight", "deport", "sport", "liga", "champions", "motor"]
        if Instr(1, nm, kw) > 0 then return "sports"
    end for
    for each kw in ["cartoon", "disney", "nick", "junior", "boomerang", "tooncast", "cartoonito", "baby", "dreamworks", "bitme", "discovery kids", "clan", "pakapaka", "semillitas", "plim", "pocoyo", "peppa", "infantil", "kid", "niñ", "locomotion", "etc tv", "senpai", "animax"]
        if Instr(1, nm, kw) > 0 then return "kids"
    end for
    for each kw in ["discovery", "history", "nat geo", "national geographic", "animal planet", "investigacion", "id ", "turbo", "science", "h&h", "home & health", "tlc", "gourmet", "food", "cocina", "love nature", "smithsonian", "odisea", "cultura", "once", "unam", "dw", "nasa", "curiosity", "wild", "planeta", "mundo", "biograf", "arte", "doc"]
        if Instr(1, nm, kw) > 0 then return "doc"
    end for
    for each kw in ["space", "cinecanal", "tnt", "star", "warner", "hbo", "cinemax", "golden", "de pelicula", "de película", "multipremier", "axn", "fx", "amc", "sony", "universal", "studio", "paramount", "syfy", "comedy", "tcm", "a&e", "lifetime", "cinelatino", "europa", "sundance", "hollywood", "cine", "movie", "pelicula", "película", "film", "serie", "novela", "tlnovelas", "pasiones", "atreseries", "distrito", "mc ", "dhe", "azi"]
        if Instr(1, nm, kw) > 0 then return "cine"
    end for
    return "novedades"
end function

function LiveChannelIsVerified(ch as Object) as Boolean
    if ch = invalid then return false
    channelId = SafeStr(ch.id)
    if channelId = "" then channelId = SafeStr(ch.channelCode)
    if channelId = "" then return false
    return SafeStr(m.liveChannelStatus[channelId]) = "ok"
end function

function FilterVerifiedLiveChannels(allChannels as Object) as Object
    out = []
    if allChannels = invalid then return out
    for each ch in allChannels
        if not PraxiLiveChannelExcluded(SafeStr(ch.name), "", "") and not IsLocked(ch) and LiveChannelIsVerified(ch) then out.Push(ch)
    end for
    return out
end function

function FilterPortalChannelsByBucket(allChannels as Object, bucket as String) as Object
    out = []
    if allChannels = invalid then return out
    for each ch in allChannels
        if not IsLocked(ch) and LiveChannelIsVerified(ch)
            b = ClassifyPortalChannelBucket(ch)
            if m.liveGuideActive = true then b = LiveGuideBucket(ch)
            if b = bucket then out.Push(ch)
        end if
    end for
    return out
end function

function FilterPortalChannelsBySearch(allChannels as Object, query as String) as Object
    out = []
    q = LCase(query.Trim())
    if allChannels = invalid or q = "" then return out
    for each ch in allChannels
        if not IsLocked(ch) and LiveChannelIsVerified(ch)
            nm = LCase(SafeStr(ch.name))
            if Instr(1, nm, q) > 0 then out.Push(ch)
        end if
    end for
    return out
end function

function LocalLiveCategories() as Object
    return [
        { id: -99, columnId: -99, name: "Mis Favoritos", isFavCat: true },
        { id: -98, columnId: -98, name: "Buscar canales", isLiveSearchCat: true },
        { id: -206, columnId: -206, name: "Todos los canales", isLocalAllChannels: true },
        { id: -201, columnId: -201, name: "Cine y series", isPortalBucket: true, portalBucket: "cine" },
        { id: -202, columnId: -202, name: "Deportes", isPortalBucket: true, portalBucket: "sports" },
        { id: -203, columnId: -203, name: "Infantil", isPortalBucket: true, portalBucket: "kids" },
        { id: -204, columnId: -204, name: "Documentales", isPortalBucket: true, portalBucket: "doc" },
        { id: -205, columnId: -205, name: "Novedades", isPortalBucket: true, portalBucket: "novedades" }
    ]
end function

function LiveGuideEnabled() as Boolean
    return true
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
    if m.liveGuideGrid = invalid then m.liveGuideGrid = m.top.FindNode("liveGuideGrid")
    if m.liveGuideTitle = invalid then m.liveGuideTitle = m.top.FindNode("liveGuideTitle")
    if m.liveGuideSubtitle = invalid then m.liveGuideSubtitle = m.top.FindNode("liveGuideSubtitle")
    if m.liveGuideStatus = invalid then m.liveGuideStatus = m.top.FindNode("liveGuideStatus")
    if m.liveGuideBackHint = invalid then m.liveGuideBackHint = m.top.FindNode("liveGuideBackHint")
    if m.liveTuneOverlay = invalid then m.liveTuneOverlay = m.top.FindNode("liveTuneOverlay")
    if m.liveTuneSpinner = invalid then m.liveTuneSpinner = m.top.FindNode("liveTuneSpinner")
    if m.liveTuneTitle = invalid then m.liveTuneTitle = m.top.FindNode("liveTuneTitle")
    if m.liveTuneSubtitle = invalid then m.liveTuneSubtitle = m.top.FindNode("liveTuneSubtitle")
    if m.liveLoadingCard = invalid then m.liveLoadingCard = m.top.FindNode("liveLoadingCard")
    if m.liveLoadingSpinner = invalid then m.liveLoadingSpinner = m.top.FindNode("liveLoadingSpinner")
    if m.liveLoadingLabel = invalid then m.liveLoadingLabel = m.top.FindNode("liveLoadingLabel")
    if m.liveGuideRoot = invalid or m.liveEntryOverlay = invalid or m.liveEntrySpinner = invalid or m.liveGuideGrid = invalid or m.liveGuideTitle = invalid or m.liveGuideSubtitle = invalid or m.liveGuideStatus = invalid or m.liveGuideBackHint = invalid or m.liveTuneOverlay = invalid or m.liveTuneSpinner = invalid or m.liveTuneTitle = invalid or m.liveTuneSubtitle = invalid or m.liveLoadingCard = invalid or m.liveLoadingSpinner = invalid or m.liveLoadingLabel = invalid
        PraxiProviderLog("TV", "GUÍA: falta un nodo declarado en HomeScreen.xml; se usa el flujo anterior")
        return false
    end if
    return true
end function

function StartLiveGuide() as Boolean
    if not ResolveLiveGuideNodes() then return false
    TintLiveGuideSpinners()
    guideContent = CreateObject("roSGNode", "ContentNode")
    if guideContent = invalid
        PraxiProviderLog("TV", "GUÍA: no se pudo crear el ContentNode persistente; se usa el flujo anterior")
        return false
    end if
    m.liveGuideContentNode = guideContent
    m.liveGuideActive = true
    m.liveGuideLoadFailed = false
    m.startupActive = false
    m.liveStartupCategoryLoading = false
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
    m.liveGuideTitle.text = "TV EN VIVO"
    m.liveGuideSubtitle.text = "Elige una categoría para explorar los canales disponibles."
    m.liveGuideStatus.text = ""
    m.liveGuideStatus.visible = false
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
    if m.liveLocalLoaded and m.liveGuideCategoryData <> invalid and m.liveGuideCategoryData.Count() > 0
        BuildLiveGuideCategories(m.liveGuideCategoryData)
        if m.liveGuideCategories.Count() > 0
            m.liveGuideGrid.visible = true
            m.liveGuideGrid.SetFocus(true)
            PraxiProviderLog("TV", "TV MOSAIC: construido con " + m.liveGuideCategories.Count().ToStr() + " tarjetas")
        else
            ShowLiveGuideEmpty("cache")
        end if
    else
        m.liveLocalLoaded = false
        ShowLiveEntryOverlay()
        StartLiveLocalTask()
    end if
    return true
end function

function LiveGuideBucket(channel as Object) as String
    raw = LCase(Trim(SafeStr(channel.categoryName)))
    if raw = "" then return ClassifyPortalChannelBucket(channel)
    if Instr(1, raw, "cine") > 0 or raw = "movies" then return "cine"
    if Instr(1, raw, "deport") > 0 or raw = "sports" then return "sports"
    if Instr(1, raw, "infantil") > 0 or Instr(1, raw, "kids") > 0 then return "kids"
    if Instr(1, raw, "document") > 0 or raw = "doc" then return "doc"
    if Instr(1, raw, "novedad") > 0 then return "novedades"
    return raw
end function

function LiveGuideCategoryName(bucket as String) as String
    if bucket = "cine" then return "Cine y series"
    if bucket = "sports" then return "Deportes"
    if bucket = "kids" then return "Infantil"
    if bucket = "doc" then return "Documentales"
    if bucket = "novedades" then return "Novedades"
    if bucket = "otros" then return "Otros"
    return bucket
end function

function LiveGuideCategoryIcon(bucket as String) as String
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

sub BuildLiveGuideCategories(taskCategories as Dynamic)
    m.liveGuideCategories = []
    m.categories = []
    if taskCategories = invalid then taskCategories = []
    index = 0
    for each taskCategory in taskCategories
        if taskCategory <> invalid
            bucket = LCase(SafeStr(taskCategory.id).Trim())
            if bucket = "" then bucket = "otros"
            if not (PraxiIsKids() and bucket <> "kids")
                label = SafeStr(taskCategory.label)
                if label = "" then label = LiveGuideCategoryName(bucket)
                count = AsInt(taskCategory.count)
                if count > 0
                    category = {
                        id: -3000 - index,
                        columnId: -3000 - index,
                        name: label,
                        isPortalBucket: true,
                        portalBucket: bucket,
                        channelCount: count,
                        guideColor: LiveGuideCategoryColor(bucket, index),
                        guideIcon: LiveGuideCategoryIcon(bucket)
                    }
                    m.liveGuideCategories.Push(category)
                    m.categories.Push(category)
                    index = index + 1
                end if
            end if
        end if
    end for
    m.catIdx = 0
    m.liveCatCursor = 0
    m.liveGuideSelectedIndex = 0
    if m.categories.Count() = 0
        m.liveGuideGrid.visible = false
        m.liveGuideStatus.text = "No se pudieron cargar las categorías. OK: Reintentar"
        m.liveGuideStatus.visible = true
        m.liveGuideLoadFailed = true
    else
        m.liveGuideGrid.visible = true
        m.liveGuideStatus.text = ""
        m.liveGuideStatus.visible = false
        RenderLiveGuideCategories()
    end if
end sub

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

sub ShowLiveGuideEmpty(reason as String)
    HideLiveEntryOverlay(reason)
    m.liveGuideLoadFailed = true
    m.liveGuideGrid.visible = false
    if m.liveGuideStatus <> invalid
        m.liveGuideStatus.text = "No se pudieron cargar las categorías. OK: Reintentar"
        m.liveGuideStatus.visible = true
    end if
    m.top.SetFocus(true)
    PraxiProviderLog("TV", "TV EMPTY: mostrado, motivo=" + reason)
end sub

sub RetryLiveGuideLoad()
    if m.liveGuideActive <> true or m.liveGuideLoadFailed <> true then return
    if m.liveLocalTask <> invalid then return
    m.liveLocalLoaded = false
    m.liveGuideLoadFailed = false
    m.liveGuideCategoryData = []
    m.liveLocalError = ""
    ShowLiveEntryOverlay()
    StartLiveLocalTask()
end sub

sub TintLiveGuideSpinners()
    if m.liveTuneSpinner <> invalid
        tunePoster = m.liveTuneSpinner.poster
        if tunePoster <> invalid then tunePoster.blendColor = "0xF5C451FF"
    end if
    if m.liveLoadingSpinner <> invalid
        loadingPoster = m.liveLoadingSpinner.poster
        if loadingPoster <> invalid then loadingPoster.blendColor = "0xF5C451FF"
    end if
    if m.liveEntrySpinner <> invalid
        entryPoster = m.liveEntrySpinner.poster
        if entryPoster <> invalid then entryPoster.blendColor = "0xF5C451FF"
    end if
end sub

sub ApplyLiveGuideRoundedEffect(target as Object, borderWidth as Integer, borderColor as String)
    if target = invalid then return
    if m.liveGuideEffectsChecked <> true
        m.liveGuideEffectsChecked = true
        m.liveGuideEffectsSupported = false
        deviceInfo = CreateObject("roDeviceInfo")
        if deviceInfo <> invalid
            versionText = SafeStr(deviceInfo.GetVersion())
            osMajor = Val(Mid(versionText, 3, 2))
            if osMajor >= 16
                m.liveGuideEffectIdle = CreateObject("roSGNode", "Effect")
                m.liveGuideEffectFocus = CreateObject("roSGNode", "Effect")
                if m.liveGuideEffectIdle <> invalid
                    if m.liveGuideEffectFocus <> invalid
                        if m.liveGuideEffectIdle.supported = true and m.liveGuideEffectFocus.supported = true
                            m.liveGuideEffectsSupported = true
                            m.liveGuideEffectIdle.borderRadius = [16]
                            m.liveGuideEffectIdle.borderWidth = 1
                            m.liveGuideEffectIdle.borderColor = "0x2A6470FF"
                            m.liveGuideEffectFocus.borderRadius = [16]
                            m.liveGuideEffectFocus.borderWidth = 3
                            m.liveGuideEffectFocus.borderColor = "0xF5C451FF"
                        end if
                    end if
                end if
            end if
        end if
    end if
    if m.liveGuideEffectsSupported = true
        if borderWidth > 1
            target.effect = m.liveGuideEffectFocus
        else
            target.effect = m.liveGuideEffectIdle
        end if
    end if
end sub

sub RenderLiveGuideCategories()
    if m.liveGuideGrid = invalid then return
    if m.liveGuideCategories = invalid then return
    m.liveGuideGrid.RemoveChildren(m.liveGuideGrid.GetChildren(-1, 0))
    n = m.liveGuideCategories.Count()
    if n = 0 then return
    cols = 3
    if n < cols then cols = n
    tileW = 520
    tileH = 240
    gapX = 40
    gapY = 24
    totalW = cols * tileW + (cols - 1) * gapX
    startX = Int((1760 - totalW) / 2)
    for i = 0 to n - 1
        category = m.liveGuideCategories[i]
        col = i mod cols
        row = Int(i / cols)
        tile = m.liveGuideGrid.CreateChild("Group")
        tile.translation = [startX + col * (tileW + gapX), row * (tileH + gapY)]
        focused = (i = m.liveGuideSelectedIndex)
        tile.scaleRotateCenter = [tileW / 2, tileH / 2]
        tile.scale = Tern(focused, [1.03, 1.03], [1.0, 1.0])
        glow = tile.CreateChild("Rectangle")
        glow.translation = [-8, -8]
        glow.width = tileW + 16
        glow.height = tileH + 16
        glow.color = "0xF5C45130"
        glow.visible = focused
        bg = tile.CreateChild("Rectangle")
        bg.width = tileW
        bg.height = tileH
        bg.color = SafeStr(category.guideColor)
        ApplyLiveGuideRoundedEffect(bg, Tern(focused, 3, 1), Tern(focused, "0xF5C451FF", "0x2A6470FF"))
        if focused or m.liveGuideEffectsSupported <> true
            edgeColor = Tern(focused, "0xF5C451FF", "0x2A6470FF")
            edgeSize = Tern(focused, 4, 1)
            for edgeIndex = 0 to 3
                edge = tile.CreateChild("Rectangle")
                edge.color = edgeColor
                if edgeIndex = 0
                    edge.width = tileW : edge.height = edgeSize
                else if edgeIndex = 1
                    edge.translation = [0, tileH - edgeSize]
                    edge.width = tileW : edge.height = edgeSize
                else if edgeIndex = 2
                    edge.width = edgeSize : edge.height = tileH
                else
                    edge.translation = [tileW - edgeSize, 0]
                    edge.width = edgeSize : edge.height = tileH
                end if
            end for
        end if
        accent = tile.CreateChild("Rectangle")
        accent.width = tileW
        accent.height = 6
        accent.color = Tern(focused, "0xF5C451FF", "0x9DB7A2FF")
        icon = tile.CreateChild("Poster")
        icon.uri = SafeStr(category.guideIcon)
        icon.width = 100
        icon.height = 100
        icon.translation = [210, 28]
        icon.loadDisplayMode = "scaleToFit"
        title = tile.CreateChild("Label")
        title.text = SafeStr(category.name)
        title.font = ThemeFont(40, true)
        title.color = "0xF4F1E8FF"
        title.translation = [18, 158]
        title.width = tileW - 36
        title.height = 58
        title.horizAlign = "center"
        title.vertAlign = "center"

    end for
end sub

sub MoveLiveGuide(direction as String)
    if m.liveGuideCategories = invalid then return
    n = m.liveGuideCategories.Count()
    if n = 0 then return
    cols = 3
    if n < cols then cols = n
    idx = m.liveGuideSelectedIndex
    if idx < 0 or idx >= n then idx = 0
    if direction = "left"
        if idx mod cols > 0 then m.liveGuideSelectedIndex = idx - 1
    else if direction = "right"
        if idx mod cols < cols - 1 and idx + 1 < n then m.liveGuideSelectedIndex = idx + 1
    else if direction = "up"
        if idx - cols >= 0 then m.liveGuideSelectedIndex = idx - cols
    else if direction = "down"
        if idx + cols < n then m.liveGuideSelectedIndex = idx + cols
    end if
    RenderLiveGuideCategories()
end sub

sub SelectLiveGuideGenre(idx as Integer)
    if m.liveGuideCategories = invalid then return
    if idx < 0 or idx >= m.liveGuideCategories.Count() then return
    m.liveGuideContentNode = CreateObject("roSGNode", "ContentNode")
    m.liveGuideLoadMoreNode = invalid
    if m.liveGuideContentNode = invalid
        m.liveGuideStatus.text = "No se pudo preparar la parrilla de canales."
        m.liveGuideStatus.visible = true
        return
    end if
    m.liveGuideChannelKeys = {}
    m.liveGuideSelectedIndex = idx
    m.catIdx = idx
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
    if m.liveTvScreen <> invalid
        m.liveTvScreen.content = m.liveGuideContentNode
        m.liveTvScreen.selectedIndex = 0
        m.liveTvScreen.channelName = ""
        m.liveTvScreen.statusText = ""
        m.liveTvScreen.isFullscreen = false
        m.liveTvScreen.visible = true
        TvFocusList()
    end if
    m.liveTuneTitle.text = "Sintonizando " + SafeStr(m.liveGuideCategories[idx].name) + "..."
    m.liveTuneSubtitle.text = "Preparando los canales disponibles."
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
                m.liveTvScreen.selectedIndex = m.gridIdx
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
    RenderRail()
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
    if m.categories.Count() = 0 or m.catIdx < 0 or m.catIdx >= m.categories.Count()
        return m.allPortalLiveChannels
    end if

    if m.liveSearchProbeMode
        q = LCase(SafeStr(m.lastLiveSearch).Trim())
        if q = "" then return out
        for each ch in m.allPortalLiveChannels
            if not IsLocked(ch) and Instr(1, LCase(SafeStr(ch.name)), q) > 0 then out.Push(ch)
        end for
        return out
    end if
    cat = m.categories[m.catIdx]
    if IsFavCat(cat)
        return FavItems()
    end if
    if cat.isPortalBucket = true
        bucket = SafeStr(cat.portalBucket)
        if m.liveGuideActive = true and m.liveChannelsByCategory <> invalid
            indexedChannels = m.liveChannelsByCategory[bucket]
            if indexedChannels <> invalid then return indexedChannels
        end if
        for each ch in m.allPortalLiveChannels
            b = ClassifyPortalChannelBucket(ch)
            if m.liveGuideActive = true then b = LiveGuideBucket(ch)
            if not IsLocked(ch) and b = bucket then out.Push(ch)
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
    if cat.isLocalAllChannels = true then return m.allPortalLiveChannels
    return m.allPortalLiveChannels
end function

sub RefreshLiveGridFromProbe()
    if m.NAV = invalid then return
    if m.navIdx < 0 then return
    if m.navIdx >= m.NAV.Count() then return
    if m.NAV[m.navIdx].id <> "vivo" then return
    if not HasCurrentCategory() then return
    if m.liveProbeInitialReady = true and m.liveProbeInsertPaused = true then return
    oldIndex = m.gridIdx
    oldOffset = m.rowOffset
    selectedCode = ""
    if oldIndex >= 0 and oldIndex < m.items.Count() then selectedCode = SafeStr(m.items[oldIndex].channelCode)
    if m.liveSearchProbeMode
        m.items = FilterPortalChannelsBySearch(m.allPortalLiveChannels, SafeStr(m.lastLiveSearch))
    else
        cat = m.categories[m.catIdx]
        if cat.isLocalAllChannels = true
            m.items = FilterVerifiedLiveChannels(m.allPortalLiveChannels)
        else if cat.isPortalBucket = true
            bucketChannels = m.allPortalLiveChannels
            if m.liveGuideActive = true and m.liveChannelsByCategory <> invalid
                indexedChannels = m.liveChannelsByCategory[SafeStr(cat.portalBucket)]
                if indexedChannels <> invalid
                    m.items = FilterVerifiedLiveChannels(indexedChannels)
                else
                    m.items = FilterPortalChannelsByBucket(bucketChannels, SafeStr(cat.portalBucket))
                end if
            else
                m.items = FilterPortalChannelsByBucket(bucketChannels, SafeStr(cat.portalBucket))
            end if
        else if IsFavCat(cat)
            m.items = FilterVerifiedLiveChannels(FavItems())
        else if cat.isLiveSearchCat = true
            m.items = FilterPortalChannelsBySearch(m.allPortalLiveChannels, SafeStr(m.lastLiveSearch))
        else
            m.items = FilterVerifiedLiveChannels(m.allPortalLiveChannels)
        end if
    end if
    m.liveProbeLoadedKeys = {}
    for each indexedChannel in m.items
        indexedKey = LiveStableId(indexedChannel)
        if indexedKey = "" then indexedKey = SafeStr(indexedChannel.id)
        if indexedKey = "" then indexedKey = SafeStr(indexedChannel.channelCode)
        if indexedKey <> "" then m.liveProbeLoadedKeys[indexedKey] = true
    end for
    if m.liveGuideActive = true
        m.liveGuideChannelKeys = {}
        for each indexedChannel in m.items
            indexedKey = LiveStableId(indexedChannel)
            if indexedKey <> "" then m.liveGuideChannelKeys[indexedKey] = true
        end for
    end if
    m.gridIdx = -1
    if selectedCode <> "" and m.items.Count() > 0
        for i = 0 to m.items.Count() - 1
            if SafeStr(m.items[i].channelCode) = selectedCode
                m.gridIdx = i
                exit for
            end if
        end for
    end if
    if m.gridIdx < 0 then m.gridIdx = oldIndex
    if m.gridIdx >= m.items.Count() then m.gridIdx = m.items.Count() - 1
    if m.gridIdx < 0 then m.gridIdx = 0
    m.rowOffset = oldOffset
    maxOffset = m.items.Count() - Tern(m.liveProbeActive, 10, 11)
    if maxOffset < 0 then maxOffset = 0
    if m.rowOffset > maxOffset then m.rowOffset = maxOffset
    EnsureLiveChannelVisible()
    m.gridState = Tern(m.items.Count() > 0, "ready", Tern(m.liveProbeActive, "loading", "empty"))
    RenderHeader()
    RenderGrid()
end sub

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
    bg.color = "0x0F2B2EFF"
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
    bg.color = Tern(focused, "0x173F42FF", "0x0F2B2EFF")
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
    favFocused = (m.region = "grid_fav" and index = m.gridIdx)
    favorite = IsChannelFav(channel)
    bg = card.CreateChild("Rectangle")
    bg.width = 564 : bg.height = 200
    bg.color = Tern(focused, "0x173F42FF", "0x0F2B2EFF")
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
    logoPanel.color = "0x0F2B2EFF"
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
    if favorite
        star = card.CreateChild("Poster")
        star.uri = "pkg:/images/ui/star_gold.png"
        star.width = 28 : star.height = 28
        star.translation = [520, 14]
        star.loadDisplayMode = "scaleToFit"
    end if
    if focused
        ui = card.CreateChild("Group")
        ui.id = "livePreviewUi"
        ui.translation = [16, 194]
        ui.visible = false
        spinner = ui.CreateChild("BusySpinner")
        spinner.id = "livePreviewSpinner"
        spinner.translation = [188, 160]
        spinner.width = 24 : spinner.height = 24
        spinner.poster.blendColor = "0x7FD1C7FF"
        spinner.spinInterval = 1.0
        spinner.control = "stop"
        previewText = ui.CreateChild("Label")
        previewText.id = "livePreviewText"
        previewText.text = "Vista previa"
        previewText.font = ThemeFont(22, true)
        previewText.color = "0xF8F5EEFF"
        previewText.translation = [220, 154]
        previewText.width = 190 : previewText.height = 34
        previewBadge = ui.CreateChild("Group")
        previewBadge.id = "livePreviewBadge"
        previewBadge.visible = false
        dot = previewBadge.CreateChild("Poster")
        dot.uri = "pkg:/images/ui/circle.png"
        dot.width = 10 : dot.height = 10
        dot.translation = [0, 12]
        dot.blendColor = "0xA3CFA6FF"
        badgeText = previewBadge.CreateChild("Label")
        badgeText.text = "EN VIVO · VISTA PREVIA"
        badgeText.font = ThemeFont(19, true)
        badgeText.color = "0xA3CFA6FF"
        badgeText.translation = [16, 0]
        badgeText.width = 272 : badgeText.height = 34
        muteIcon = previewBadge.CreateChild("Group")
        muteIcon.translation = [292, 7]
        speaker = muteIcon.CreateChild("Rectangle")
        speaker.width = 8 : speaker.height = 14
        speaker.translation = [0, 4]
        speaker.color = "0x7FD1C7FF"
        slash = muteIcon.CreateChild("Rectangle")
        slash.width = 3 : slash.height = 24
        slash.translation = [13, 0]
        slash.rotation = 45
        slash.color = "0x7FD1C7FF"
        m.liveCardNodes[index.ToStr()] = card
    end if
    if favFocused
        fav = card.CreateChild("Rectangle")
        fav.translation = [506, 0]
        fav.width = 58 : fav.height = 200
        fav.color = "0x7FD1C7FF"
        favText = card.CreateChild("Label")
        favText.text = "★"
        favText.font = ThemeFont(30, true)
        favText.color = "0x0F2B2EFF"
        favText.translation = [506, 70]
        favText.width = 58 : favText.height = 60
        favText.horizAlign = "center" : favText.vertAlign = "center"
    end if
end sub

sub OnLivePreviewPreferenceChanged(event as Object)
    if m.NAV = invalid then return
    if m.navIdx < 0 then return
    if m.navIdx >= m.NAV.Count() then return
    enabled = (event.GetData() = true)
    m.livePreviewEnabled = enabled
    if not enabled
        StopLivePreview()
    else if not m.top.halt and IsLiveSection(m.NAV[m.navIdx].id)
        RenderGrid()
    end if
end sub

function ResumeLivePreview() as Boolean
    if m.NAV = invalid then return false
    if m.navIdx < 0 then return false
    if m.navIdx >= m.NAV.Count() then return false
    if m.top.halt then m.top.halt = false
    if IsLiveSection(m.NAV[m.navIdx].id) then RenderGrid()
    return true
end function

function CanStartLivePreview() as Boolean
    if m.NAV = invalid then return false
    if m.navIdx < 0 then return false
    if m.navIdx >= m.NAV.Count() then return false
    if not m.livePreviewEnabled or m.top.halt then return false
    if m.region <> "grid" or m.gridState <> "ready" then return false
    if m.navIdx < 0 or m.navIdx >= m.NAV.Count() then return false
    if not IsLiveSection(m.NAV[m.navIdx].id) then return false
    if m.items.Count() = 0 or m.gridIdx < 0 or m.gridIdx >= m.items.Count() then return false
    if m.liveProbeActive or m.liveProbeOverlayVisible or m.player.visible then return false
    return true
end function

function LivePreviewKey(channel as Object, index as Integer) as String
    key = LiveStableId(channel)
    if key = "" then key = "index_" + index.ToStr()
    return key
end function

function LivePreviewUrlExists(urls as Object, url as String) as Boolean
    for each savedUrl in urls
        if savedUrl = url then return true
    end for
    return false
end function

function GetLivePreviewUrls(channel as Object) as Object
    urls = []
    if channel.candidateUrls <> invalid
        for each candidate in channel.candidateUrls
            url = SafeStr(candidate).Trim()
            if (Left(LCase(url), 7) = "http://" or Left(LCase(url), 8) = "https://") and not LivePreviewUrlExists(urls, url)
                urls.Push(url)
                if urls.Count() >= 2 then exit for
            end if
        end for
    end if
    if urls.Count() = 0
        code = SafeStr(channel.channelCode)
        if Left(code, 13) = "DIRECT_MULTI:"
            code = Mid(code, 14)
        else if Left(code, 7) = "DIRECT:"
            code = Mid(code, 8)
        end if
        for each part in code.Split("|")
            url = SafeStr(part).Trim()
            if (Left(LCase(url), 7) = "http://" or Left(LCase(url), 8) = "https://") and not LivePreviewUrlExists(urls, url)
                urls.Push(url)
                if urls.Count() >= 2 then exit for
            end if
        end for
    end if
    return urls
end function

sub ScheduleLivePreview()
    if not CanStartLivePreview() then return
    key = LivePreviewKey(m.items[m.gridIdx], m.gridIdx)
    if m.livePreviewFailed[key] = true then return
    card = m.liveCardNodes[m.gridIdx.ToStr()]
    if card = invalid then return
    ui = card.FindNode("livePreviewUi")
    if ui = invalid then return
    m.livePreviewTargetIndex = m.gridIdx
    m.livePreviewKey = key
    m.livePreviewCard = card
    m.livePreviewUi = ui
    ui.visible = true
    spinner = ui.FindNode("livePreviewSpinner")
    if spinner <> invalid then spinner.control = "start" : spinner.visible = true
    label = ui.FindNode("livePreviewText")
    if label <> invalid then label.visible = true
    badge = ui.FindNode("livePreviewBadge")
    if badge <> invalid then badge.visible = false
    timer = CreateObject("roSGNode", "Timer")
    timer.duration = 0.7
    timer.repeat = false
    timer.ObserveField("fire", "OnLivePreviewDebounce")
    m.livePreviewDebounceTimer = timer
    timer.control = "start"
end sub

sub OnLivePreviewDebounce(event as Object)
    timer = event.GetRoSGNode()
    if m.livePreviewDebounceTimer = invalid then return
    if timer = invalid then return
    if not timer.isSameNode(m.livePreviewDebounceTimer) then return
    m.livePreviewDebounceTimer = invalid
    if not CanStartLivePreview()
        StopLivePreview()
        return
    end if
    if m.livePreviewTargetIndex < 0 or m.livePreviewTargetIndex >= m.items.Count()
        StopLivePreview()
        return
    end if
    channel = m.items[m.livePreviewTargetIndex]
    m.livePreviewCandidates = GetLivePreviewUrls(channel)
    m.livePreviewUrlIndex = 0
    if m.livePreviewCandidates.Count() = 0
        LivePreviewFail()
        return
    end if
    StartLivePreviewAttempt()
end sub

sub StartLivePreviewAttempt()
    if m.livePreviewUrlIndex < 0 or m.livePreviewUrlIndex >= m.livePreviewCandidates.Count()
        LivePreviewFail()
        return
    end if
    if m.livePreviewVideo = invalid
        video = m.livePreviewCard.CreateChild("Video")
        if video = invalid
            LivePreviewFail()
            return
        end if
        video.width = 168 : video.height = 95
        video.translation = [0, 52]
        video.enableUI = false
        video.enableTrickPlay = false
        video.mute = true
        video.ObserveField("state", "OnLivePreviewVideoState")
        m.livePreviewVideo = video
    else
        m.livePreviewVideo.control = "stop"
    end if
    content = CreateObject("roSGNode", "ContentNode")
    content.url = m.livePreviewCandidates[m.livePreviewUrlIndex]
    content.streamFormat = "hls"
    content.title = "Vista previa"
    m.livePreviewVideo.content = content
    m.livePreviewVideo.mute = true
    m.livePreviewVideo.control = "play"
    if m.livePreviewTimeoutTimer <> invalid then m.livePreviewTimeoutTimer.control = "stop"
    timeout = CreateObject("roSGNode", "Timer")
    timeout.duration = 4
    timeout.repeat = false
    timeout.ObserveField("fire", "OnLivePreviewTimeout")
    m.livePreviewTimeoutTimer = timeout
    timeout.control = "start"
end sub

sub OnLivePreviewVideoState(event as Object)
    video = event.GetRoSGNode()
    if video = invalid then return
    if m.livePreviewVideo = invalid then return
    if not video.isSameNode(m.livePreviewVideo) then return
    if m.livePreviewUi = invalid then return
    state = LCase(SafeStr(event.GetData()))
    if state = "playing"
        if m.livePreviewTimeoutTimer <> invalid then m.livePreviewTimeoutTimer.control = "stop"
        m.livePreviewTimeoutTimer = invalid
        spinner = m.livePreviewUi.FindNode("livePreviewSpinner")
        if spinner <> invalid then spinner.control = "stop" : spinner.visible = false
        label = m.livePreviewUi.FindNode("livePreviewText")
        if label <> invalid then label.visible = false
        badge = m.livePreviewUi.FindNode("livePreviewBadge")
        if badge <> invalid then badge.visible = true
    else if state = "error" or state = "finished"
        LivePreviewTryNext()
    end if
end sub

sub OnLivePreviewTimeout(event as Object)
    timer = event.GetRoSGNode()
    if m.livePreviewTimeoutTimer = invalid then return
    if timer = invalid then return
    if not timer.isSameNode(m.livePreviewTimeoutTimer) then return
    m.livePreviewTimeoutTimer = invalid
    LivePreviewTryNext()
end sub

sub LivePreviewTryNext()
    if m.livePreviewTimeoutTimer <> invalid then m.livePreviewTimeoutTimer.control = "stop"
    m.livePreviewTimeoutTimer = invalid
    if m.livePreviewVideo <> invalid then m.livePreviewVideo.control = "stop"
    m.livePreviewUrlIndex = m.livePreviewUrlIndex + 1
    if m.livePreviewUrlIndex >= m.livePreviewCandidates.Count()
        LivePreviewFail()
    else
        StartLivePreviewAttempt()
    end if
end sub

sub LivePreviewFail()
    if m.livePreviewKey <> "" then m.livePreviewFailed[m.livePreviewKey] = true
    StopLivePreview()
end sub

sub StopLivePreview()
    if m.livePreviewDebounceTimer <> invalid
        m.livePreviewDebounceTimer.control = "stop"
        m.livePreviewDebounceTimer = invalid
    end if
    if m.livePreviewTimeoutTimer <> invalid
        m.livePreviewTimeoutTimer.control = "stop"
        m.livePreviewTimeoutTimer = invalid
    end if
    if m.livePreviewVideo <> invalid
        m.livePreviewVideo.control = "stop"
        if m.livePreviewCard <> invalid
            for i = 0 to m.livePreviewCard.GetChildCount() - 1
                child = m.livePreviewCard.GetChild(i)
                if child <> invalid
                    if child.isSameNode(m.livePreviewVideo)
                        m.livePreviewCard.RemoveChildIndex(i)
                        exit for
                    end if
                end if
            end for
        end if
        m.livePreviewVideo = invalid
    end if
    if m.livePreviewUi <> invalid
        m.livePreviewUi.visible = false
        spinner = m.livePreviewUi.FindNode("livePreviewSpinner")
        if spinner <> invalid then spinner.control = "stop"
    end if
    m.livePreviewCard = invalid
    m.livePreviewUi = invalid
    m.livePreviewKey = ""
    m.livePreviewTargetIndex = -1
    m.livePreviewCandidates = []
    m.livePreviewUrlIndex = 0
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
    if IsChannelFav(channel)
        star = card.CreateChild("Poster")
        star.uri = "pkg:/images/ui/star_gold.png"
        star.width = 24 : star.height = 24
        star.translation = [526, 12]
        star.loadDisplayMode = "scaleToFit"
    end if
    if focused
        ui = card.CreateChild("Group")
        ui.id = "livePreviewUi"
        ui.translation = [16, 194]
        ui.visible = false
        spinner = ui.CreateChild("BusySpinner")
        spinner.id = "livePreviewSpinner"
        spinner.translation = [12, 4]
        spinner.width = 24 : spinner.height = 24
        spinner.poster.blendColor = "0x35D5DEFF"
        spinner.spinInterval = 1.0
        spinner.control = "stop"
        previewText = ui.CreateChild("Label")
        previewText.id = "livePreviewText"
        previewText.text = "Vista previa"
        previewText.font = ThemeFont(18, true)
        previewText.color = "0xF2F7FFFF"
        previewText.translation = [42, 0]
        previewText.width = 150 : previewText.height = 32
        previewBadge = ui.CreateChild("Group")
        previewBadge.id = "livePreviewBadge"
        previewBadge.visible = false
        badgeText = previewBadge.CreateChild("Label")
        badgeText.text = "EN VIVO · VISTA PREVIA"
        badgeText.font = ThemeFont(16, true)
        badgeText.color = "0x22C55EFF"
        badgeText.translation = [0, 0]
        badgeText.width = 220 : badgeText.height = 32
        m.liveCardNodes[index.ToStr()] = card
    end if
end sub

sub AppendLiveChannels(newItems as Object)
    if newItems = invalid or newItems.Count() = 0 then return
    if m.liveProbePendingChannels = invalid then m.liveProbePendingChannels = []
    if m.liveProbePendingKeys = invalid then m.liveProbePendingKeys = {}
    if m.liveProbeLoadedKeys = invalid then m.liveProbeLoadedKeys = {}
    for each channel in newItems
        key = LiveStableId(channel)
        if key = "" then key = SafeStr(channel.id)
        if key = "" then key = SafeStr(channel.channelCode)
        if key <> "" and m.liveProbeLoadedKeys[key] = invalid and m.liveProbePendingKeys[key] = invalid
            if m.liveProbeInsertPaused = true and (m.items.Count() > 0 or m.liveFullscreen = true)
                m.liveProbePendingChannels.Push(channel)
                m.liveProbePendingKeys[key] = true
            else
                AppendLiveProbeChannelToList(channel, key)
            end if
        end if
    end for
    UpdateLiveLoadMoreControl()
end sub

sub AppendLiveProbeChannelToList(channel as Object, key as String)
    if channel = invalid or key = "" then return
    if m.liveProbeLoadedKeys = invalid then m.liveProbeLoadedKeys = {}
    if m.liveProbeLoadedKeys[key] = true then return
    oldCount = m.items.Count()
    m.liveProbeLoadedKeys[key] = true
    m.items.Push(channel)
    newIndex = m.items.Count() - 1
    if oldCount = 0 and m.liveProbeInitialReady = true and m.liveFullscreen <> true
        m.liveProbeInsertPaused = true
    end if
    if m.liveGuideActive = true
        if m.liveGuideChannelKeys = invalid then m.liveGuideChannelKeys = {}
        m.liveGuideChannelKeys[key] = true
        AppendLiveGuideContentNode(channel)
        if m.items.Count() > 0 then m.gridState = "ready"
    else
        if oldCount = 0
            m.gridState = "ready"
            m.gridIdx = 0
            m.rowOffset = 0
            if m.liveProbeOverlayVisible <> true then RenderGrid()
        else if m.liveListGroup <> invalid and newIndex >= m.rowOffset and newIndex < m.rowOffset + 9
            AppendLiveChannelRow(m.liveListGroup, channel, newIndex, Int((newIndex - m.rowOffset) / 3) * 228)
        end if
    end if
end sub

function LiveProbeHasLoadMore() as Boolean
    if m.liveProbeInitialReady <> true then return false
    if m.liveProbeInsertPaused <> true or m.liveFullscreen = true then return false
    if m.liveProbePendingChannels <> invalid
        if m.liveProbePendingChannels.Count() > 0 then return true
    end if
    if m.liveProbeActive = true
        if m.liveProbeQueue <> invalid and m.liveProbeQueue.Count() > 0 then return true
        if m.liveProbeTasks <> invalid and m.liveProbeTasks.Count() > 0 then return true
    end if
    return false
end function

sub UpdateLiveLoadMoreControl()
    if not LiveProbeHasLoadMore()
        if m.liveGuideActive = true
            LiveGuideRemoveLoadMoreNode()
        else
            RemoveLiveLoadingTile()
        end if
        return
    end if
    if m.liveGuideActive = true and TvGuideContext()
        LiveGuideAddLoadMoreNode()
    else if m.liveGuideActive <> true
        AddLiveLoadingTile()
    end if
end sub

sub DrainLiveProbePendingChannels()
    if m.liveProbePendingChannels = invalid then return
    if m.liveProbePendingChannels.Count() = 0 then return
    if m.liveGuideActive = true then LiveGuideRemoveLoadMoreNode() else RemoveLiveLoadingTile()
    pending = m.liveProbePendingChannels
    m.liveProbePendingChannels = []
    m.liveProbePendingKeys = {}
    for each channel in pending
        key = LiveStableId(channel)
        if key = "" then key = SafeStr(channel.id)
        if key = "" then key = SafeStr(channel.channelCode)
        if key <> "" and m.liveProbeLoadedKeys[key] <> true
            AppendLiveProbeChannelToList(channel, key)
        end if
    end for
    if m.liveGuideActive = true
        LiveGuideFlush()
    else
        AddLiveLoadingTile()
    end if
    if m.fullPanelMode = "channels" and m.liveFullscreen then RenderFullLivePanel()
end sub

sub LoadMoreLiveChannels()
    if not LiveProbeHasLoadMore() then return
    StartLiveProbeInsertWindow()
end sub

sub StartLiveProbeInsertWindow()
    if m.liveProbeInsertTimer <> invalid
        m.liveProbeInsertTimer.control = "stop"
        m.liveProbeInsertTimer = invalid
    end if
    m.liveProbeInsertPaused = false
    if m.liveGuideActive = true then LiveGuideRemoveLoadMoreNode() else RemoveLiveLoadingTile()
    DrainLiveProbePendingChannels()
    if m.liveGuideActive = true then LiveGuideFlush()
    ResumeLiveProbesAfterPlayback()
    m.liveProbeInsertTimer = CreateObject("roSGNode", "Timer")
    if m.liveProbeInsertTimer = invalid
        m.liveProbeInsertPaused = true
        UpdateLiveLoadMoreControl()
        return
    end if
    m.liveProbeInsertTimer.duration = Tern(m.liveGuideActive = true, 5.2, 10)
    m.liveProbeInsertTimer.repeat = false
    m.liveProbeInsertTimer.ObserveField("fire", "OnLiveProbeInsertTimeout")
    m.liveProbeInsertTimer.control = "start"
    UpdateLiveLoadMoreControl()
end sub

sub OnLiveProbeInsertTimeout(event as Object)
    timer = event.GetRoSGNode()
    if m.liveProbeInsertTimer = invalid or timer = invalid then return
    if not timer.isSameNode(m.liveProbeInsertTimer) then return
    m.liveProbeInsertTimer = invalid
    m.liveProbeInsertPaused = true
    UpdateLiveLoadMoreControl()
end sub

sub PauseLiveChannelInsertionForPlayback()
    if m.liveProbeInsertTimer <> invalid
        m.liveProbeInsertTimer.control = "stop"
        m.liveProbeInsertTimer = invalid
    end if
    if m.liveProbeOverlayTimer <> invalid
        m.liveProbeOverlayTimer.control = "stop"
        m.liveProbeOverlayTimer = invalid
    end if
    m.liveProbeOverlayVisible = false
    m.liveProbeOverlayExpired = true
    m.liveProbeInitialReady = true
    m.liveProbeInsertPaused = true
    if m.liveGuideActive = true
        if m.liveTuneOverlay <> invalid then m.liveTuneOverlay.visible = false
        if m.liveTuneSpinner <> invalid then m.liveTuneSpinner.control = "stop"
        LiveGuideCancelFlushTimer()
    end if
    if m.liveProbeOverlayNode <> invalid then m.liveProbeOverlayNode.visible = false
    if m.liveProbeOverlaySpinner <> invalid then m.liveProbeOverlaySpinner.control = "stop"
    UpdateLiveLoadMoreControl()
end sub

sub PauseLiveChannelInsertionForFullscreen()
    if m.liveProbeInsertTimer <> invalid
        m.liveProbeInsertTimer.control = "stop"
        m.liveProbeInsertTimer = invalid
    end if
    m.liveProbeInsertPaused = true
    PauseLiveProbesForPlayback()
    UpdateLiveLoadMoreControl()
end sub

sub PauseLiveChannelInsertionAfterFullscreen()
    if m.liveProbeInsertTimer <> invalid
        m.liveProbeInsertTimer.control = "stop"
        m.liveProbeInsertTimer = invalid
    end if
    m.liveProbeInsertPaused = true
    UpdateLiveLoadMoreControl()
end sub

sub StartLiveProbeOverlay(restart as Boolean)
    if restart then m.liveProbeOverlayExpired = false
    if not restart and m.liveProbeOverlayExpired then return
    m.liveProbeOverlayVisible = true
    if not restart and m.liveProbeOverlayTimer <> invalid then return
    if m.liveProbeOverlayTimer <> invalid then m.liveProbeOverlayTimer.control = "stop"
    if m.liveGuideActive = true and m.liveGuideGenreSelected = true
        if m.liveTuneOverlay <> invalid then m.liveTuneOverlay.visible = true
        if m.liveTuneSpinner <> invalid then m.liveTuneSpinner.control = "start"
    end if
    m.liveProbeOverlayTimer = CreateObject("roSGNode", "Timer")
    if m.liveProbeOverlayTimer <> invalid
        m.liveProbeOverlayTimer.duration = Tern(m.liveGuideActive = true, 5.2, 10)
        m.liveProbeOverlayTimer.repeat = false
        m.liveProbeOverlayTimer.ObserveField("fire", "OnLiveProbeOverlayTimeout")
        m.liveProbeOverlayTimer.control = "start"
    end if
end sub

sub OnLiveProbeOverlayTimeout(event as Object)
    if m.NAV = invalid then return
    if m.navIdx < 0 then return
    if m.navIdx >= m.NAV.Count() then return
    timer = event.GetRoSGNode()
    if m.liveProbeOverlayTimer = invalid then return
    if timer = invalid then return
    if not timer.isSameNode(m.liveProbeOverlayTimer) then return
    m.liveProbeOverlayVisible = false
    m.liveProbeOverlayExpired = true
    m.liveProbeInitialReady = true
    m.liveProbeInsertPaused = true
    m.liveProbeOverlayTimer = invalid
    if m.liveGuideActive = true
        if m.liveTuneOverlay <> invalid then m.liveTuneOverlay.visible = false
        if m.liveTuneSpinner <> invalid then m.liveTuneSpinner.control = "stop"
    end if
    if m.liveProbeOverlayNode <> invalid then m.liveProbeOverlayNode.visible = false
    if m.liveProbeOverlaySpinner <> invalid then m.liveProbeOverlaySpinner.control = "stop"
    PauseLiveProbesForPlayback()
    UpdateLiveLoadMoreControl()
end sub

sub RenderLiveProbeOverlay()
    if m.NAV = invalid then return
    if m.navIdx < 0 then return
    if m.navIdx >= m.NAV.Count() then return
    if m.liveGuideActive = true and m.liveGuideGenreSelected = true
        if m.liveTuneOverlay <> invalid
            m.liveTuneOverlay.visible = m.liveProbeOverlayVisible
            if m.liveProbeOverlayVisible
                genreName = "canales"
                if m.liveGuideCategories <> invalid
                    if m.catIdx >= 0 and m.catIdx < m.liveGuideCategories.Count()
                        genreName = SafeStr(m.liveGuideCategories[m.catIdx].name)
                    end if
                end if
                m.liveTuneTitle.text = "Sintonizando " + genreName + "..."
                m.liveTuneSubtitle.text = "Preparando los canales disponibles."
                m.liveTuneSpinner.control = "start"
            else
                m.liveTuneSpinner.control = "stop"
            end if
        end if
        return
    end if
    if not m.liveProbeOverlayVisible or m.NAV[m.navIdx].id <> "vivo" then return
    overlay = m.gridArea.CreateChild("Group")
    m.liveProbeOverlayNode = overlay
    overlay.translation = [-80, -220]
    scrim = overlay.CreateChild("Rectangle")
    scrim.width = 1920 : scrim.height = 1080
    scrim.color = "0x0F2B2EE6"
    panel = overlay.CreateChild("Rectangle")
    panel.translation = [300, 360]
    panel.width = 1320 : panel.height = 240
    panel.color = "0x0F2B2EFF"
    edge = overlay.CreateChild("Rectangle")
    edge.translation = [300, 360]
    edge.width = 1320 : edge.height = 4
    edge.color = "0x7FD1C7FF"
    spinner = overlay.CreateChild("BusySpinner")
    m.liveProbeOverlaySpinner = spinner
    spinner.translation = [390, 430]
    spinner.width = 96 : spinner.height = 96
    spinner.poster.blendColor = "0x7FD1C7FF"
    spinner.spinInterval = 1.1
    spinner.control = "start"
    mainText = overlay.CreateChild("Label")
    mainText.text = "Sintonizando canales en vivo..."
    mainText.font = ThemeFont(44, true)
    mainText.color = "0xF8F5EEFF"
    mainText.translation = [530, 410]
    mainText.width = 1000 : mainText.height = 64
    mainText.vertAlign = "center"
    detail = overlay.CreateChild("Label")
    detail.text = "Mostrando los disponibles mientras verificamos el resto."
    detail.font = ThemeFont(28, false)
    detail.color = "0xCFE3DFFF"
    detail.translation = [530, 482]
    detail.width = 1000 : detail.height = 54
    detail.vertAlign = "center"
end sub

sub StartLiveChannelProbe(resetCache as Boolean)
    if not m.liveLocalLoaded then return
    StopLivePreview()
    if m.liveProbeActive then StopLiveChannelProbe()
    if resetCache then m.liveChannelStatus = {}

    m.liveProbeGeneration = m.liveProbeGeneration + 1
    m.liveProbePaused = (m.player.visible = true)
    m.liveProbeInitialReady = false
    m.liveProbeInsertPaused = false
    if m.liveProbeInsertTimer <> invalid
        m.liveProbeInsertTimer.control = "stop"
        m.liveProbeInsertTimer = invalid
    end if
    m.liveProbePendingChannels = []
    m.liveProbePendingKeys = {}
    m.liveProbeLoadedKeys = {}
    m.liveProbeQueue = []
    m.liveProbeTasks = []
    probeChannels = LiveChannelsForCurrentCategory()
    if probeChannels <> invalid
        for each channel in probeChannels
            channelId = SafeStr(channel.id)
            if channelId = "" then channelId = SafeStr(channel.channelCode)
            probeUrl = ""
            if channel.candidateUrls <> invalid
                if channel.candidateUrls.Count() > 0
                    probeUrl = SafeStr(channel.candidateUrls[0])
                end if
            end if
            if probeUrl = ""
                code = SafeStr(channel.channelCode)
                if Left(code, 13) = "DIRECT_MULTI:"
                    code = Mid(code, 14)
                else if Left(code, 7) = "DIRECT:"
                    code = Mid(code, 8)
                end if
                urls = code.Split("|")
                if urls.Count() > 0 then probeUrl = SafeStr(urls[0])
            end if
            cachedStatus = SafeStr(m.liveChannelStatus[channelId])
            if channelId <> "" and probeUrl <> "" and cachedStatus = ""
                m.liveProbeQueue.Push({ channelId: channelId, url: probeUrl })
            end if
        end for
    end if

    m.liveProbeActive = true
    m.liveProbeHasCompleted = false
    if m.liveGuideActive = true and resetCache
        m.liveGuideContentNode = CreateObject("roSGNode", "ContentNode")
        if m.liveTvScreen <> invalid then m.liveTvScreen.content = m.liveGuideContentNode
        m.liveGuideChannelKeys = {}
        m.liveGuideLoadMoreNode = invalid
        m.items = []
        m.gridIdx = 0
        m.rowOffset = 0
    end if
    StartLiveProbeOverlay(false)
    m.liveProbeLastRun = CreateObject("roDateTime").AsSeconds()
    StartLiveProbeDeadline()
    RenderHeader()
    if not resetCache or not m.liveProbeHasCompleted then RefreshLiveGridFromProbe()
    if m.liveGuideActive = true and m.liveGuideContentNode <> invalid
        for each cachedChannel in m.items
            AppendLiveGuideContentNode(cachedChannel)
        end for
    end if
    AddLiveLoadingTile()
    StartNextLiveChannelProbes()
end sub

sub StartLiveProbeDeadline()
    if m.liveProbeDeadlineTimer <> invalid
        m.liveProbeDeadlineTimer.control = "stop"
        m.liveProbeDeadlineTimer = invalid
    end if
    m.liveProbeDeadlineTimer = CreateObject("roSGNode", "Timer")
    if m.liveProbeDeadlineTimer <> invalid
        m.liveProbeDeadlineTimer.duration = 35
        m.liveProbeDeadlineTimer.repeat = false
        m.liveProbeDeadlineTimer.ObserveField("fire", "OnLiveChannelProbeTimeout")
        m.liveProbeDeadlineTimer.control = "start"
    end if
end sub

sub PauseLiveProbesForPlayback()
    if m.liveProbeDeadlineTimer <> invalid
        m.liveProbeDeadlineTimer.control = "stop"
        m.liveProbeDeadlineTimer = invalid
    end if
    if m.liveProbeActive <> true then return
    if m.liveProbePaused = true then return
    m.liveProbePaused = true
    ' Invalida callbacks de tareas HTTP que terminen después de solicitar STOP.
    m.liveProbeGeneration = m.liveProbeGeneration + 1
    for each task in m.liveProbeTasks
        probeUrl = SafeStr(task.url)
        if probeUrl <> ""
            m.liveProbeQueue.Unshift({ channelId: SafeStr(task.channelId), url: probeUrl })
        end if
        task.control = "STOP"
    end for
    m.liveProbeTasks = []
end sub

sub ResumeLiveProbesAfterPlayback()
    if m.liveProbePaused <> true then return
    m.liveProbePaused = false
    if m.liveProbeActive = true
        if m.liveProbeQueue <> invalid and m.liveProbeQueue.Count() > 0 then StartLiveProbeDeadline()
        StartNextLiveChannelProbes()
    end if
end sub

sub StartNextLiveChannelProbes()
    if not m.liveProbeActive then return
    if m.liveProbePaused = true then return
    while m.liveProbeQueue.Count() > 0 and m.liveProbeTasks.Count() < 6
        queued = m.liveProbeQueue[0]
        m.liveProbeQueue.Delete(0)
        task = CreateObject("roSGNode", "LiveChannelProbeTask")
        if task = invalid
            m.liveChannelStatus[queued.channelId] = "offline"
        else
            task.url = queued.url
            task.channelId = queued.channelId
            task.generation = m.liveProbeGeneration
            task.ObserveField("result", "OnLiveChannelProbeResult")
            m.liveProbeTasks.Push(task)
            task.control = "RUN"
        end if
    end while
    if m.liveProbeQueue.Count() = 0 and m.liveProbeTasks.Count() = 0 then FinishLiveChannelProbe()
end sub

sub OnLiveChannelProbeResult(event as Object)
    if not m.liveProbeActive then return
    result = event.GetData()
    if result = invalid then return
    if result.generation <> m.liveProbeGeneration then return
    channelId = SafeStr(result.channelId)
    status = SafeStr(result.status)
    if status = "noaudio"
        codecsText = SafeStr(result.codecsText)
        if codecsText = "" then codecsText = "(sin CODECS)"
        PraxiProviderLog(channelId, "PROBE SIN AUDIO: " + channelId + " | CODECS: " + codecsText)
    else if status <> "ok"
        if result.eventReceived = true
            responseCode = result.responseCode
            probeUrl = SafeStr(result.url)
            PraxiProviderLog(channelId, "PROBE FALLÓ: " + channelId + " | HTTP: " + responseCode.ToStr() + " | URL: " + probeUrl)
        else
            failureReason = SafeStr(result.failureReason)
            if failureReason = "" then failureReason = "sin detalle de error"
            PraxiProviderLog(channelId, "PROBE ERROR: " + channelId + " | Motivo: " + failureReason)
        end if
    end if
    if channelId <> ""
        if status <> "ok" and status <> "noaudio" then status = "offline"
        m.liveChannelStatus[channelId] = status
        if status = "ok"
            candidate = invalid
            if m.liveChannelsById <> invalid then candidate = m.liveChannelsById[LCase(channelId)]
            if candidate <> invalid
                AppendLiveChannels([candidate])
            else
                candidates = LiveChannelsForCurrentCategory()
                for each fallbackCandidate in candidates
                    candidateId = SafeStr(fallbackCandidate.id)
                    if candidateId = "" then candidateId = SafeStr(fallbackCandidate.channelCode)
                    if candidateId = channelId
                        AppendLiveChannels([fallbackCandidate])
                        exit for
                    end if
                end for
            end if
            if m.startupActive then ContinueLiveStartup()
            if m.resumeLiveOnLoad then ContinueLiveResume()
        end if
    end if
    remaining = []
    for each task in m.liveProbeTasks
        if SafeStr(task.channelId) <> channelId then remaining.Push(task)
    end for
    m.liveProbeTasks = remaining
    StartNextLiveChannelProbes()
end sub

sub OnLiveChannelProbeTimeout(event as Object)
    timer = event.GetRoSGNode()
    if m.liveProbeDeadlineTimer = invalid then return
    if timer = invalid then return
    if not timer.isSameNode(m.liveProbeDeadlineTimer) then return
    if not m.liveProbeActive then return
    if m.liveProbePaused = true
        m.liveProbeDeadlineTimer = invalid
        return
    end if
    FinishLiveChannelProbe()
end sub

sub FinishLiveChannelProbe()
    if m.NAV = invalid then return
    if m.navIdx < 0 then return
    if m.navIdx >= m.NAV.Count() then return
    if not m.liveProbeActive then return
    m.liveProbeActive = false
    if m.liveProbeDeadlineTimer <> invalid
        m.liveProbeDeadlineTimer.control = "stop"
        m.liveProbeDeadlineTimer = invalid
    end if
    for each task in m.liveProbeTasks
        task.control = "STOP"
    end for
    m.liveProbeTasks = []
    m.liveProbeQueue = []
    m.liveProbeHasCompleted = true
    m.liveProbeLastRun = CreateObject("roDateTime").AsSeconds()
    UpdateLiveLoadMoreControl()
    if m.liveGuideActive = true
        if m.items.Count() = 0
            m.gridState = "empty"
            RenderGrid()
        end if
        ContinueLiveResume()
        return
    end if
    if m.items.Count() = 0 and m.NAV[m.navIdx].id = "vivo"
        m.gridState = "empty"
        RenderGrid()
    end if
    if m.startupActive and m.NAV[m.navIdx].id = "vivo"
        if not m.liveStartupCategoryLoading
            if m.startupTriedCats.Count() = 0
                BeginLiveStartup()
            else
                ContinueLiveStartup()
            end if
        end if
    else
        if m.liveGuideActive <> true
            UpdateLiveLoadMoreControl()
        else if m.items.Count() = 0
            m.gridState = "empty"
            RenderGrid()
        end if
        ContinueLiveResume()
    end if
end sub

sub StopLiveChannelProbe()
    if m.liveGuideActive = true then LiveGuideRemoveLoadMoreNode() else RemoveLiveLoadingTile()
    if m.liveProbeInsertTimer <> invalid
        m.liveProbeInsertTimer.control = "stop"
        m.liveProbeInsertTimer = invalid
    end if
    m.liveProbePaused = false
    m.liveProbePendingChannels = []
    m.liveProbePendingKeys = {}
    m.liveProbeLoadedKeys = {}
    m.liveProbeInitialReady = false
    m.liveProbeInsertPaused = false
    m.liveProbeActive = false
    m.liveProbeOverlayVisible = false
    m.liveProbeOverlayExpired = false
    if m.liveGuideActive = true
        if m.liveTuneOverlay <> invalid then m.liveTuneOverlay.visible = false
        if m.liveTuneSpinner <> invalid then m.liveTuneSpinner.control = "stop"
    end if
    if m.liveProbeOverlayTimer <> invalid
        m.liveProbeOverlayTimer.control = "stop"
        m.liveProbeOverlayTimer = invalid
    end if
    if m.liveProbeDeadlineTimer <> invalid
        m.liveProbeDeadlineTimer.control = "stop"
        m.liveProbeDeadlineTimer = invalid
    end if
    for each task in m.liveProbeTasks
        task.control = "STOP"
    end for
    m.liveProbeTasks = []
    m.liveProbeQueue = []
end sub

sub ApplyLiveChannelFilterToCurrentView()
    if m.NAV = invalid then return
    if m.navIdx < 0 then return
    if m.navIdx >= m.NAV.Count() then return
    nav = m.NAV[m.navIdx]
    if nav.id = "vivo"
        if m.pendingPortalBucket <> invalid then m.pendingPortalBucket = ""
        if m.pendingPortalSearch <> invalid then m.pendingPortalSearch = ""
        if m.categories.Count() > 0 and m.catIdx >= 0 and m.catIdx < m.categories.Count()
            cat = m.categories[m.catIdx]
            if cat.isLocalAllChannels = true
                m.items = FilterVerifiedLiveChannels(m.allPortalLiveChannels)
            else if cat.isPortalBucket = true
                m.items = FilterPortalChannelsByBucket(m.allPortalLiveChannels, SafeStr(cat.portalBucket))
            else if IsFavCat(cat)
                m.items = FilterVerifiedLiveChannels(FavItems())
            else if cat.isLiveSearchCat = true
                m.items = FilterPortalChannelsBySearch(m.allPortalLiveChannels, SafeStr(m.lastLiveSearch))
            else
                m.items = FilterVerifiedLiveChannels(m.allPortalLiveChannels)
            end if
        end if
    else
        return
    end if
    if m.gridIdx >= m.items.Count() then m.gridIdx = m.items.Count() - 1
    if m.gridIdx < 0 then m.gridIdx = 0
    m.rowOffset = 0
    m.gridState = Tern(m.items.Count() > 0, "ready", "empty")
    RenderHeader()
    RenderGrid()
    MaybeEnterPending()
    FullCategoryLoaded()
    ContinueLiveStartup()
    ContinueLiveResume()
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
    timer.duration = 15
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
    m.liveLocalError = "La carga superó 15 segundos."
    m.liveLocalLoaded = false
    ShowLiveGuideEmpty("timeout")
    PraxiProviderLog("TV", "TV TASK: timeout de 15 segundos; tarea cancelada")
end sub

sub StartLiveLocalTask()
    if m.liveLocalLoaded then return
    if m.liveLocalTask <> invalid
        if m.liveGuideActive = true and m.liveLocalWatchdog = invalid
            StartLiveLocalWatchdog()
            if m.liveLocalWatchdog = invalid
                m.liveGuideCancelledTask = m.liveLocalTask
                m.liveLocalTask.cancelRequested = true
                m.liveLocalTask.control = "STOP"
                m.liveLocalTask = invalid
                ShowLiveGuideEmpty("watchdog")
            end if
        end if
        return
    end if
    StopLiveLocalWatchdog()
    m.liveLocalError = ""
    m.liveLocalTask = CreateObject("roSGNode", "LiveLocalTask")
    if m.liveLocalTask = invalid
        m.liveLocalError = "No se pudo crear la tarea de parrilla local."
        m.startupActive = false
        if m.liveGuideActive = true
            ShowLiveGuideEmpty("error")
        else
            SetGridError("TV en vivo", m.liveLocalError)
        end if
        PraxiProviderLog("TV", "GUÍA: no se pudo crear LiveLocalTask")
        return
    end if
    m.liveLocalTask.cancelRequested = false
    m.liveLocalTask.ObserveField("result", "OnLiveLocalTaskResult")
    if m.liveGuideActive = true
        StartLiveLocalWatchdog()
        if m.liveLocalWatchdog = invalid
            m.liveLocalTask = invalid
            ShowLiveGuideEmpty("watchdog")
            return
        end if
    end if
    m.liveLocalTask.guideEnabled = (m.liveGuideActive = true)
    PraxiProviderLog("TV", "TV TASK: iniciada")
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
    if result = invalid or result.ok <> true
        m.liveLocalLoaded = false
        m.liveLocalError = "No se pudo cargar la parrilla local."
        if result <> invalid and SafeStr(result.message) <> "" then m.liveLocalError = SafeStr(result.message)
        m.startupActive = false
        if m.liveGuideActive = true
            ShowLiveGuideEmpty("error")
        else
            SetGridError("TV en vivo", m.liveLocalError)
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
    m.liveLocalSkippedNoDirect = 0
    if result.skippedNoDirect <> invalid then m.liveLocalSkippedNoDirect = result.skippedNoDirect
    m.liveLocalLoaded = true
    if m.liveGuideActive = true
        if m.NAV = invalid or m.navIdx < 0 or m.navIdx >= m.NAV.Count() then return
        if m.NAV[m.navIdx].id = "vivo"
            if m.liveGuideCategoryData.Count() = 0
                ShowLiveGuideEmpty("sin-categorias")
                return
            end if
            BuildLiveGuideCategories(m.liveGuideCategoryData)
            if m.liveGuideCategories.Count() = 0
                ShowLiveGuideEmpty("sin-categorias-visibles")
                return
            end if
            PraxiProviderLog("TV", "TV MOSAIC: construido con " + m.liveGuideCategories.Count().ToStr() + " tarjetas")
            HideLiveEntryOverlay("resultado")
            m.liveGuideGrid.visible = true
            m.liveGuideGrid.SetFocus(true)
            return
        end if
    end if
    if m.startupActive
        m.liveChannelStatus = {}
        BeginLiveStartup()
    else
        StartLiveChannelProbe(true)
    end if
end sub

sub LoadPortalBucketCategory(bucket as String)
    if m.liveLocalLoaded
        m.items = FilterPortalChannelsByBucket(m.allPortalLiveChannels, bucket)
        m.gridIdx = 0
        m.rowOffset = 0
        m.gridState = Tern(m.items.Count() > 0, "ready", "empty")
        RenderHeader() : RenderGrid()
        if m.liveProbeActive and not m.liveProbeHasCompleted then return
        MaybeEnterPending()
        FullCategoryLoaded()
        ContinueLiveStartup()
        ContinueLiveResume()
        return
    end if
    m.pendingPortalBucket = bucket
    m.gridState = "loading"
    RenderGrid()
    StartLiveLocalTask()
end sub

sub ShowLiveChannelSearchDialog()
    dlg = CreateObject("roSGNode", "KeyboardDialog")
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
    m.top.SetFocus(true)
    if not cancel and term <> invalid and Len(term.Trim()) > 0
        RunLiveChannelSearch(term.Trim())
    else if m.items.Count() = 0 and m.categories.Count() > 2
        m.catIdx = 2
        RenderCategories()
        LoadItemsForCurrentCategory()
    end if
end sub

sub RunLiveChannelSearch(term as String)
    m.lastLiveSearch = term
    m.region = "grid"
    m.gridIdx = 0
    m.rowOffset = 0
    m.liveSearchProbeMode = true
    if m.liveLocalLoaded
        StopLiveChannelProbe()
        StartLiveChannelProbe(false)
        m.items = FilterPortalChannelsBySearch(m.allPortalLiveChannels, term)
        m.gridState = Tern(m.items.Count() > 0, "ready", "empty")
        RenderHeader() : RenderCategories() : RenderGrid()
        return
    end if
    m.pendingPortalSearch = term
    m.gridState = "loading"
    RenderHeader() : RenderCategories() : RenderGrid()
    StartLiveLocalTask()
end sub

sub ShowSectionSearchDialog(searchKind as String)
    dlg = CreateObject("roSGNode", "KeyboardDialog")
    m.activeSectionSearchKind = searchKind
    if searchKind = "movie"
        dlg.title = "Buscar películas"
    else if searchKind = "series"
        dlg.title = "Buscar series"
    else if searchKind = "anime"
        dlg.title = "Buscar anime"
    else if searchKind = "lacartoons"
        dlg.title = "Buscar caricaturas"
    else if searchKind = "framextv"
        dlg.title = "Buscar en Cine y series"
    else
        dlg.title = "Buscar contenido"
    end if
    dlg.buttons = ["Buscar", "Cancelar"]
    m.secSearchText = ""
    if m.lastSecSearchText <> invalid
        dlg.text = m.lastSecSearchText
        m.secSearchText = m.lastSecSearchText
    end if
    m.secSearchCancel = false
    m.secSearchDlg = dlg
    dlg.ObserveField("text", "OnSecSearchText")
    dlg.ObserveField("buttonSelected", "OnSecSearchButton")
    dlg.ObserveField("wasClosed", "OnSecSearchClosed")
    m.top.GetScene().dialog = dlg
end sub

sub OnSecSearchText(event as Object)
    m.secSearchText = SafeStr(event.GetData())
end sub

sub OnSecSearchButton(event as Object)
    if event.GetData() = 1 then m.secSearchCancel = true
    if m.secSearchDlg <> invalid then m.secSearchDlg.close = true
end sub

sub OnSecSearchClosed(event as Object)
    term = m.secSearchText
    cancel = m.secSearchCancel
    sKind = SafeStr(m.activeSectionSearchKind)
    m.secSearchDlg = invalid
    m.top.SetFocus(true)
    if not cancel and term <> invalid and Len(term.Trim()) > 0
        RunSectionSearch(sKind, term.Trim())
    else if m.items.Count() = 0 and m.categories.Count() > 0
        m.catIdx = 0
        RenderCategories()
        LoadItemsForCurrentCategory()
    end if
end sub

sub RunSectionSearch(sKind as String, term as String)
    m.lastSecSearchText = term
    m.region = "grid"
    m.items = []
    m.searchSeenIds = {}
    m.gridIdx = 0
    m.rowOffset = 0
    m.gridState = "loading"
    RenderHeader() : RenderCategories() : RenderGrid()

    if sKind = "lacartoons"
        LoadLacartoonsCatalog("all", term)
        return
    end if

    if sKind = "anime"
        LoadTmdbDiscoverCatalog("anime_jkanime", true, 1, term)
        return
    end if

    if sKind = "framextv"
        LoadTmdbDiscoverCatalog("framextv_movies", false, 1, term)
        if m.searchHdSerTask <> invalid then m.searchHdSerTask.control = "STOP"
        m.searchHdSerTask = CreateObject("roSGNode", "HdCatalogTask")
        if m.searchHdSerTask <> invalid
            m.searchHdSerTask.operation = "tmdb_discover"
            m.searchHdSerTask.kind = "series"
            m.searchHdSerTask.provider = "framextv_series"
            m.searchHdSerTask.query = term
            m.searchHdSerTask.skip = 0
            m.searchHdSerTask.ObserveField("result", "OnSearchHdResp")
            m.searchHdSerTask.control = "RUN"
        end if
        return
    end if

    if m.searchTask <> invalid then m.searchTask.control = "STOP"
    m.searchTask = Api_OpTask("search", { value: term, page: 1 })
    if m.searchTask <> invalid
        m.searchTask.ObserveField("rawResp", "OnSearchResp")
        m.searchTask.ObserveField("error",   "OnSearchErr")
        m.searchTask.control = "RUN"
    end if

    if m.searchHdMovTask <> invalid then m.searchHdMovTask.control = "STOP"
    m.searchHdMovTask = CreateObject("roSGNode", "HdCatalogTask")
    if m.searchHdMovTask <> invalid
        m.searchHdMovTask.operation = "tmdb_discover"
        m.searchHdMovTask.kind = Tern(sKind = "series", "series", "movie")
        m.searchHdMovTask.provider = "framextv_movies"
        m.searchHdMovTask.query = term
        m.searchHdMovTask.skip = 0
        m.searchHdMovTask.ObserveField("result", "OnSearchHdResp")
        m.searchHdMovTask.control = "RUN"
    end if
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
    if m.hdCatTask <> invalid then m.hdCatTask.control = "STOP"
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
    if raw.isFramex = true
        badge = "FrameXTV · Sin Ads"
    else if SafeStr(raw.provider) = "jkanime"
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
    StopHdOptionTasks()
    seq = 1
    if m.hdOptionSeq <> invalid then seq = m.hdOptionSeq + 1
    m.hdOptionSeq = seq
    m.hdOptionKey = key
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

function HasSourceOption(item as Object, prov as String) as Boolean
    if item.sourceOptions = invalid then return false
    for each opt in item.sourceOptions
        if SafeStr(opt.provider) = prov then return true
    end for
    return false
end function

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

sub StartMultiSourceSearch(term as String)
    m.searchSeenIds = {}
    if m.allPortalLiveChannels <> invalid
        if m.allPortalLiveChannels.Count() > 0
            liveMatches = FilterPortalChannelsBySearch(m.allPortalLiveChannels, term)
            liveHits = []
            for each ch in liveMatches
                hit = {}
                for each k in ch
                    hit[k] = ch[k]
                end for
                hit["name"] = "[TV EN VIVO] " + SafeStr(ch.name)
                hit["_isLiveHit"] = true
                liveHits.Push(hit)
                if liveHits.Count() >= 40 then exit for
            end for
            if liveHits.Count() > 0 then MergeSearchItems(liveHits)
        end if
    end if

    if m.searchLacTask <> invalid then m.searchLacTask.control = "STOP"
    m.searchLacTask = CreateObject("roSGNode", "LacartoonsTask")
    if m.searchLacTask <> invalid
        m.searchLacTask.operation = "catalog"
        m.searchLacTask.categoryFilter = "all"
        m.searchLacTask.searchQuery = term
        m.searchLacTask.ObserveField("result", "OnSearchLacResp")
        m.searchLacTask.control = "RUN"
    end if

    if m.searchHdMovTask <> invalid then m.searchHdMovTask.control = "STOP"
    m.searchHdMovTask = CreateObject("roSGNode", "HdCatalogTask")
    if m.searchHdMovTask <> invalid
        m.searchHdMovTask.operation = "tmdb_discover"
        m.searchHdMovTask.kind = "movie"
        m.searchHdMovTask.provider = "framextv_movies"
        m.searchHdMovTask.query = term
        m.searchHdMovTask.skip = 0
        m.searchHdMovTask.ObserveField("result", "OnSearchHdResp")
        m.searchHdMovTask.control = "RUN"
    end if

    if m.searchHdSerTask <> invalid then m.searchHdSerTask.control = "STOP"
    m.searchHdSerTask = CreateObject("roSGNode", "HdCatalogTask")
    if m.searchHdSerTask <> invalid
        m.searchHdSerTask.operation = "tmdb_discover"
        m.searchHdSerTask.kind = "series"
        m.searchHdSerTask.provider = "framextv_series"
        m.searchHdSerTask.query = term
        m.searchHdSerTask.skip = 0
        m.searchHdSerTask.ObserveField("result", "OnSearchHdResp")
        m.searchHdSerTask.control = "RUN"
    end if
end sub

sub OnSearchLacResp(event as Object)
    res = event.GetData()
    if res = invalid or res.items = invalid then return
    if res.items.Count() > 0 then MergeSearchItems(res.items)
end sub

sub OnSearchHdResp(event as Object)
    res = event.GetData()
    if res = invalid or res.ok <> true or res.items = invalid then return
    hdHits = []
    for each raw in res.items
        hdHits.Push(ConvertHdOnlineItem(raw))
    end for
    if hdHits.Count() > 0 then MergeSearchItems(hdHits)
end sub

sub MergeSearchItems(newItems as Object)
    if m.searchSeenIds = invalid then m.searchSeenIds = {}
    if m.items = invalid then m.items = []
    for each it in newItems
        key = ItemCode(it)
        if key = "" then key = SafeStr(it.name)
        if key <> "" and m.searchSeenIds[key] = invalid
            m.searchSeenIds[key] = true
            m.items.Push(it)
        end if
    end for
    m.gridState = Tern(m.items.Count() > 0, "ready", "empty")
    RenderHeader() : RenderGrid()
end sub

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
        code = PraxiProviderCode(providerId)
        if code <> "??" then sourceCode = code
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
    PraxiAppendLogEntry(line, category)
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

' Búfer circular persistente ampliado de 30 a 90 entradas.
' Migra las entradas antiguas antes de escribir en el nuevo espacio.
sub PraxiAppendLogEntry(line as String, category = "TV" as String)
    reg = CreateObject("roRegistrySection", "PraxiLogs")
    seqText = reg.Read("seq")
    seq = 0
    if seqText <> "" then seq = Val(seqText)
    if reg.Read("ring90Start") = ""
        if seq > 0
            firstOld = seq - 29
            if firstOld < 1 then firstOld = 1
            for oldSeq = firstOld to seq
                oldLine = reg.Read("entry" + (oldSeq mod 30).ToStr())
                if oldLine <> "" then reg.Write("entry90_" + (oldSeq mod 90).ToStr(), oldLine)
            end for
        end if
        reg.Write("ring90Start", (seq + 1).ToStr())
    end if
    seq = seq + 1
    slot = seq mod 90
    stampedLine = PraxiLogTimestamp() + " " + line
    reg.Write("entry90_" + slot.ToStr(), stampedLine)
    reg.Write("cat90_" + slot.ToStr(), category)
    reg.Write("seq", seq.ToStr())
    reg.Flush()
end sub
