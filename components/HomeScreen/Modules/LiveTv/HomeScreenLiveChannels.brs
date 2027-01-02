' Módulo HomeScreen: TV en vivo: catálogo, canales, sondeos, fuentes y búsqueda.
' Comparte el contexto m del componente HomeScreen; no es un componente SceneGraph autónomo.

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

function LiveChannelEffectiveImageUrl(channel as Object) as String
    if channel = invalid then return ""
    effectiveImage = SafeStr(LiveChannelRuntimeGet(channel, "effectiveImageUrl", "")).Trim()
    if effectiveImage <> "" then return effectiveImage
    return FirstImageUrl(channel)
end function

sub AppendLiveChannelRow(list as Object, channel as Object, index as Integer, y as Integer)
    if m.liveGuideActive = true
        AppendLiveGuideChannelCard(list, channel, index, y)
        return
    end if
    card = list.CreateChild("Group")
    card.translation = [(index mod 3) * 596, y]
    playing = (m.player.visible and SafeStr(m.player.channelCode) <> "" and LiveProbeEffectiveChannelCode(channel) = SafeStr(m.player.channelCode))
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
    logo.uri = LiveChannelEffectiveImageUrl(channel)
    logo.width = 144 : logo.height = 150
    logo.translation = [12, 25]
    logo.loadDisplayMode = "scaleToFit"
    if SafeStr(LiveChannelEffectiveImageUrl(channel)) = ""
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
    LivePreviewOverlayCancelTimer()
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
    m.livePreviewCandidatesFinalized = false
    m.livePreviewChannelKey = ""
    m.livePreviewItem = invalid
    m.livePreviewCandidateIndexes = []
    m.livePreviewNextCandidate = 0
    m.livePreviewCategoryId = ""
end sub

sub LivePreviewApplyCatalogDelta()
    if m.livePreviewActive <> true then return
    categoryId = SafeStr(m.livePreviewCategoryId)
    if categoryId = "" or m.liveChannelsByCategory = invalid then return
    channels = m.liveChannelsByCategory[categoryId]
    if channels = invalid then return
    currentKey = SafeStr(m.livePreviewChannelKey)
    LivePreviewRefreshCandidatePool(channels)
    if currentKey <> "" then m.livePreviewChannelKey = currentKey
end sub

sub LivePreviewRefreshCandidatePool(channels as Object)
    if channels = invalid then return
    currentKey = SafeStr(m.livePreviewChannelKey)
    candidateIndexes = []
    currentCandidatePosition = -1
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
                if not knownUnavailable
                    candidateIndexes.Push(i)
                    if key = currentKey then currentCandidatePosition = candidateIndexes.Count() - 1
                end if
            end if
        end if
    end for
    m.items = channels
    m.livePreviewCandidateIndexes = candidateIndexes
    m.livePreviewNextCandidate = 0
    if currentCandidatePosition >= 0 then m.livePreviewNextCandidate = currentCandidatePosition + 1
    m.livePreviewCandidatesFinalized = true
end sub

sub StartLivePreviewForFocusedCategory()
    if m.liveGuideActive <> true or m.liveGuideMode <> "popular" then return
    if m.liveGuideCategories = invalid then return
    if m.liveGuideSelectedIndex < 0 then return
    categoryIndex = m.liveGuideLastCategoryIndex
    if categoryIndex < 0 or categoryIndex >= m.liveGuideCategories.Count() then return
    category = m.liveGuideCategories[categoryIndex]
    if category.isPopularCategory <> true then return
    if m.liveLocalLoaded <> true then return
    categoryId = LCase(SafeStr(category.popularCategory))
    if m.livePreviewCategoryId = categoryId and m.livePreviewCandidatesFinalized = true and m.livePreviewActive <> true and m.livePreviewStartPending <> true
        m.livePreviewCandidatesFinalized = false
        m.liveActivePopularCategory = categoryId
        m.items = m.liveChannelsByCategory[categoryId]
        LivePreviewPlayNextCandidate()
        return
    end if
    if m.livePreviewCategoryId = categoryId
        if m.livePreviewActive = true or m.livePreviewStartPending = true then return
        if m.liveLocalTask <> invalid then return
    end if
    channels = invalid
    if m.liveChannelsByCategory <> invalid then channels = m.liveChannelsByCategory[categoryId]
    if channels = invalid or channels.Count() = 0
        if m.liveLocalTask <> invalid then return
        LiveRingPreviewFailed(categoryId)
        return
    end if
    if not EnsurePlayer()
        LiveRingPreviewFailed(categoryId)
        return
    end if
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
    LivePreviewOverlayCancelTimer()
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
    if m.liveLocalTask <> invalid
        m.livePreviewActive = false
        m.livePreviewStartPending = false
        if m.player <> invalid and SafeStr(m.player.displayMode) = "preview"
            m.player.control = "stop"
            m.player.visible = false
            m.player.displayMode = "embedded"
        end if
        PraxiProviderLog("TV", "VISTA PREVIA: esperando más candidatos de las fuentes")
        return
    end if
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
    logoUrl = LiveChannelEffectiveImageUrl(channel)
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
    nodeClock = CreateObject("roTimespan")
    if nodeClock <> invalid then nodeClock.Mark()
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
    nodeMs = 0
    if nodeClock <> invalid then nodeMs = Int(nodeClock.TotalMilliseconds())
    if m.liveCacheNodeBuildMs = invalid then m.liveCacheNodeBuildMs = 0
    if m.liveCacheNodeBuildCount = invalid then m.liveCacheNodeBuildCount = 0
    m.liveCacheNodeBuildMs = m.liveCacheNodeBuildMs + nodeMs
    m.liveCacheNodeBuildCount = m.liveCacheNodeBuildCount + 1
end sub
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

sub LiveGuideCompleteInitialFocus()
    if m.liveGuideListFocusPending <> true then return
    m.liveGuideListFocusPending = false
    if m.liveTvScreen <> invalid
        m.liveTvScreen.selectedIndex = 0
        TvFocusList()
    end if
end sub

' Inicia un lote: hasta LiveProbeTargetBatchSize() canales válidos, LiveProbeCandidateCap() candidatos como máximo y 6 comprobaciones en paralelo.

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
    OpenLiveChannelList("Resultados: " + term, m.liveGuideSelectedIndex, false)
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
    isSelectedPlaying = (m.player.visible and playingCode <> "" and LiveProbeEffectiveChannelCode(it) = playingCode)
    preview = m.gridArea.CreateChild("Group")
    preview.translation = [40, 80]
    panel = preview.CreateChild("Rectangle")
    panel.width = 1044 : panel.height = 726
    panel.color = "0x0D242AFF"
    edge = preview.CreateChild("Rectangle")
    edge.width = 1044 : edge.height = 4
    edge.color = "0x7FD1C7FF"
    art = preview.CreateChild("Poster")
    art.uri = LiveChannelEffectiveImageUrl(it)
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

function LiveStableId(it as Object) as String
    if it = invalid then return ""
    if IsValidStr(SafeStr(it.id)) then return SafeStr(it.id)
    if IsValidStr(SafeStr(it.channelCode)) then return SafeStr(it.channelCode)
    return ""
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
    m.livePopularChannelPositions = {}
    m.livePopularCategoryPositions = {}
    m.livePopularEditorialPositions = {}
    m.liveGuideCategoryCounts = {}
    m.livePopularTotalChannels = 0
    m.livePopularPreviewUserSuppressed = false
    m.livePopularListRefreshPending = false
    m.livePopularListSelectionByCategory = {}
    m.liveGuideRestoreChannelKey = ""
end sub
