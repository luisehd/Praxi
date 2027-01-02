' Módulo de navegación general de HomeScreen. Comparte el contexto m del componente.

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
                            if not LiveFavoriteIsInactive(m.items[itemIndex]) then PlayLiveItem(itemIndex, false)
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
                    if SafeStr(m.player.channelCode) = LiveProbeEffectiveChannelCode(m.items[m.gridIdx])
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
        PraxiLogWrite("[Praxi][Navegación] MenuScreen visible")
        m.menu.SetFocus(true)
        PraxiLogWrite("[Praxi][Navegación] MenuScreen solicitud de foco")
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
    PraxiLogWrite("[Praxi][Navegación] Entrada | modulo=" + label)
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
    PraxiLogWrite("[Praxi][YouTube][Open] solicitud recibida")
    if m.youtubeModuleOpening = true
        PraxiLogWrite("[Praxi][YouTube][Open] solicitud ignorada; apertura en curso")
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
    PraxiLogWrite("[Praxi][YouTube][Open] evento open emitido")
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
