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
end sub
