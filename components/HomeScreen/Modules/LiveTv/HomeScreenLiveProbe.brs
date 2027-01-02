' Motor de sondeo, aprendizaje y disponibilidad de canales de TV en vivo.
' Comparte el contexto m de HomeScreen.


function LivePopularDeltaKey(channel as Object) as String
    if channel = invalid then return ""
    key = SafeStr(channel.id).Trim()
    if key = "" then key = SafeStr(channel.channelCode).Trim()
    return LCase(key)
end function

function LivePopularDeltaEditorialKey(channel as Object) as String
    if channel = invalid then return ""
    return SafeStr(LiveChannelRuntimeGet(channel, "_popularEditorialKey", SafeStr(channel._popularEditorialKey))).Trim()
end function

function LivePopularDeltaBefore(leftChannel as Object, rightChannel as Object) as Boolean
    leftFill = (LiveChannelRuntimeGet(leftChannel, "isPopularFill", leftChannel.isPopularFill) = true)
    rightFill = (LiveChannelRuntimeGet(rightChannel, "isPopularFill", rightChannel.isPopularFill) = true)
    if leftFill <> rightFill then return not leftFill
    if not leftFill
        leftCatalogOrder = LiveChannelRuntimeGet(leftChannel, "_popularCatalogOrder", 999999)
        rightCatalogOrder = LiveChannelRuntimeGet(rightChannel, "_popularCatalogOrder", 999999)
        if leftCatalogOrder <> rightCatalogOrder then return leftCatalogOrder < rightCatalogOrder
    end if
    leftSourceOrder = LiveChannelRuntimeGet(leftChannel, "_popularSourceOrder", 999)
    rightSourceOrder = LiveChannelRuntimeGet(rightChannel, "_popularSourceOrder", 999)
    leftEntryOrder = LiveChannelRuntimeGet(leftChannel, "_popularEntryOrder", 999999)
    rightEntryOrder = LiveChannelRuntimeGet(rightChannel, "_popularEntryOrder", 999999)
    if leftSourceOrder <> rightSourceOrder then return leftSourceOrder < rightSourceOrder
    if leftEntryOrder <> rightEntryOrder then return leftEntryOrder < rightEntryOrder
    return false
end function

function LivePopularInsertCategoryChannel(categoryChannels as Object, channel as Object, existingIndex as Integer) as Integer
    updateStart = -1
    if existingIndex >= 0 and existingIndex < categoryChannels.Count()
        updateStart = existingIndex
        categoryChannels.Delete(existingIndex)
    end if
    categoryChannels.Push(channel)
    insertIndex = categoryChannels.Count() - 1
    while insertIndex > 0
        previousChannel = categoryChannels[insertIndex - 1]
        if not LivePopularDeltaBefore(channel, previousChannel) then exit while
        categoryChannels[insertIndex] = previousChannel
        insertIndex = insertIndex - 1
    end while
    categoryChannels[insertIndex] = channel
    if updateStart < 0 or insertIndex < updateStart then updateStart = insertIndex
    for mapIndex = updateStart to categoryChannels.Count() - 1
        mappedKey = LivePopularDeltaKey(categoryChannels[mapIndex])
        if mappedKey <> "" then m.livePopularCategoryPositions[mappedKey] = mapIndex
    end for
    return insertIndex
end function

sub LivePopularApplyChannelDelta(existingChannel as Object, incomingChannel as Object)
    if existingChannel = invalid or incomingChannel = invalid then return
    arrayFields = ["candidateUrls", "candidateQualities", "candidateSources", "candidateDeclaredSpanish", "candidateDeclaredDual", "candidateSourceNames", "candidateSpanish", "candidateBands", "candidateHeights", "candidateAspectRanks", "candidateElapsed", "sourceNames"]
    for each fieldName in arrayFields
        if incomingChannel.DoesExist(fieldName)
            LiveChannelRuntimeSet(existingChannel, fieldName, LiveProbeCopyArray(incomingChannel[fieldName]))
        end if
    end for
    if incomingChannel.DoesExist("candidateHeaders")
        LiveChannelRuntimeSet(existingChannel, "candidateHeaders", LiveProbeCopyHeaders(incomingChannel.candidateHeaders))
    end if
    for each fieldName in ["_popularCatalogOrder", "_popularSourceOrder", "_popularEntryOrder", "_popularEditorialKey", "isPopularFill", "spanishTag", "sourceName"]
        if incomingChannel.DoesExist(fieldName) then LiveChannelRuntimeSet(existingChannel, fieldName, incomingChannel[fieldName])
    end for
    if incomingChannel.channelCode <> invalid
        LiveChannelRuntimeSet(existingChannel, "effectiveChannelCode", SafeStr(incomingChannel.channelCode))
    end if
    LiveChannelRuntimeSet(existingChannel, "candidateSourceIndexes", [])
    LiveChannelRuntimeSet(existingChannel, "playbackSourceOrder", [])
    LiveProbeSetChannelRank(existingChannel, invalid)
    cacheKey = LiveProbeKeyOf(existingChannel)
    if cacheKey <> "" and m.liveProbeResultCache <> invalid then m.liveProbeResultCache.Delete(cacheKey)
end sub

sub LivePopularRebuildPositions()
    m.livePopularChannelPositions = {}
    m.livePopularCategoryPositions = {}
    m.livePopularEditorialPositions = {}
    m.liveChannelsById = {}
    if m.allPortalLiveChannels <> invalid
        for globalIndex = 0 to m.allPortalLiveChannels.Count() - 1
            channel = m.allPortalLiveChannels[globalIndex]
            key = LivePopularDeltaKey(channel)
            if key <> ""
                m.livePopularChannelPositions[key] = globalIndex
                m.liveChannelsById[key] = channel
            end if
        end for
    end if
    if m.liveChannelsByCategory <> invalid
        for each categoryId in m.liveChannelsByCategory
            categoryChannels = m.liveChannelsByCategory[categoryId]
            if categoryChannels <> invalid
                for categoryIndex = 0 to categoryChannels.Count() - 1
                    channel = categoryChannels[categoryIndex]
                    key = LivePopularDeltaKey(channel)
                    if key <> "" then m.livePopularCategoryPositions[key] = categoryIndex
                    editorialKey = LivePopularDeltaEditorialKey(channel)
                    if editorialKey <> "" and key <> "" then m.livePopularEditorialPositions[editorialKey] = key
                    if key <> "" and not m.liveChannelsById.DoesExist(key) then m.liveChannelsById[key] = channel
                end for
            end if
        end for
    end if
end sub

sub LivePopularRemoveChannelFromWorkLists(channelKey as String)
    key = LCase(SafeStr(channelKey).Trim())
    if key = "" then return
    globalIndex = -1
    if m.livePopularChannelPositions <> invalid and m.livePopularChannelPositions.DoesExist(key) then globalIndex = m.livePopularChannelPositions[key]
    if globalIndex >= 0 and m.allPortalLiveChannels <> invalid and globalIndex < m.allPortalLiveChannels.Count()
        m.allPortalLiveChannels.Delete(globalIndex)
    end if
    if m.liveChannelsByCategory <> invalid
        for each categoryId in m.liveChannelsByCategory
            categoryChannels = m.liveChannelsByCategory[categoryId]
            if categoryChannels <> invalid
                index = 0
                while index < categoryChannels.Count()
                    if LivePopularDeltaKey(categoryChannels[index]) = key
                        categoryChannels.Delete(index)
                    else
                        index = index + 1
                    end if
                end while
            end if
        end for
    end if
    if m.liveChannelsById <> invalid and m.liveChannelsById.DoesExist(key) then m.liveChannelsById.Delete(key)
    LivePopularRebuildPositions()
end sub


sub LivePopularUpdateCategoryCounts(counts as Object)
    m.liveGuideCategoryCounts = {}
    if counts <> invalid
        for each categoryId in counts
            m.liveGuideCategoryCounts[categoryId] = counts[categoryId]
        end for
    end if
    if m.liveGuideCategories = invalid then return
    for each tile in m.liveGuideCategories
        if tile <> invalid and tile.isPopularCategory = true
            categoryId = LCase(SafeStr(tile.popularCategory))
            count = 0
            if m.liveGuideCategoryCounts.DoesExist(categoryId) then count = m.liveGuideCategoryCounts[categoryId]
            tile.channelCount = count
        end if
    end for
end sub

sub LivePopularApplyPartialResult(result as Object)
    if result = invalid then return
    if m.allPortalLiveChannels = invalid then m.allPortalLiveChannels = []
    if m.liveChannelsByCategory = invalid then m.liveChannelsByCategory = {}
    if m.liveChannelsById = invalid then m.liveChannelsById = {}
    if m.livePopularChannelPositions = invalid then m.livePopularChannelPositions = {}
    if m.livePopularCategoryPositions = invalid then m.livePopularCategoryPositions = {}
    if m.livePopularEditorialPositions = invalid then m.livePopularEditorialPositions = {}
    if m.livePopularChannelPositions.Count() = 0 then LivePopularRebuildPositions()
    deltaChannels = result.deltaChannels
    if deltaChannels <> invalid
        for each incomingChannel in deltaChannels
            if incomingChannel <> invalid
                stableKey = LivePopularDeltaKey(incomingChannel)
                if stableKey = "" then stableKey = LCase(LiveProbeKeyOf(incomingChannel))
                if stableKey <> ""
                    categoryId = LCase(SafeStr(incomingChannel.categoryName).Trim())
                    if categoryId = "" then categoryId = "otros"
                    categoryChannels = m.liveChannelsByCategory[categoryId]
                    if categoryChannels = invalid then categoryChannels = []
                    globalIndex = -1
                    if m.livePopularChannelPositions.DoesExist(stableKey)
                        globalIndex = m.livePopularChannelPositions[stableKey]
                    else if m.liveChannelsById.DoesExist(stableKey)
                        for scanIndex = 0 to m.allPortalLiveChannels.Count() - 1
                            if LivePopularDeltaKey(m.allPortalLiveChannels[scanIndex]) = stableKey
                                globalIndex = scanIndex
                                exit for
                            end if
                        end for
                    end if
                    categoryIndex = -1
                    if m.livePopularCategoryPositions.DoesExist(stableKey)
                        categoryIndex = m.livePopularCategoryPositions[stableKey]
                        if categoryIndex < 0 or categoryIndex >= categoryChannels.Count()
                            categoryIndex = -1
                        else if LivePopularDeltaKey(categoryChannels[categoryIndex]) <> stableKey
                            categoryIndex = -1
                        end if
                    end if
                    if categoryIndex < 0
                        for scanCategoryIndex = 0 to categoryChannels.Count() - 1
                            if LivePopularDeltaKey(categoryChannels[scanCategoryIndex]) = stableKey
                                categoryIndex = scanCategoryIndex
                                exit for
                            end if
                        end for
                    end if
                    editorialKey = LivePopularDeltaEditorialKey(incomingChannel)
                    existingEditorialKey = ""
                    if editorialKey <> "" and m.livePopularEditorialPositions.DoesExist(editorialKey)
                        existingEditorialKey = SafeStr(m.livePopularEditorialPositions[editorialKey])
                    end if
                    skipIncomingChannel = false
                    if existingEditorialKey <> "" and existingEditorialKey <> stableKey
                        existingEditorialChannel = m.liveChannelsById[existingEditorialKey]
                        if existingEditorialChannel <> invalid and not LivePopularDeltaBefore(incomingChannel, existingEditorialChannel)
                            skipIncomingChannel = true
                        else
                            LivePopularRemoveChannelFromWorkLists(existingEditorialKey)
                            globalIndex = -1
                            if m.livePopularChannelPositions.DoesExist(stableKey) then globalIndex = m.livePopularChannelPositions[stableKey]
                            categoryIndex = -1
                            categoryChannels = m.liveChannelsByCategory[categoryId]
                            if categoryChannels = invalid then categoryChannels = []
                        end if
                    end if
                    if not skipIncomingChannel
                        channelRef = invalid
                        if globalIndex >= 0 and globalIndex < m.allPortalLiveChannels.Count()
                            channelRef = m.allPortalLiveChannels[globalIndex]
                            LivePopularApplyChannelDelta(channelRef, incomingChannel)
                        else
                            channelRef = incomingChannel
                            globalIndex = m.allPortalLiveChannels.Count()
                            m.allPortalLiveChannels.Push(channelRef)
                        end if
                        m.livePopularChannelPositions[stableKey] = globalIndex
                        insertedIndex = LivePopularInsertCategoryChannel(categoryChannels, channelRef, categoryIndex)
                        m.livePopularCategoryPositions[stableKey] = insertedIndex
                        m.liveChannelsByCategory[categoryId] = categoryChannels
                        m.liveChannelsById[stableKey] = channelRef
                        if editorialKey <> "" then m.livePopularEditorialPositions[editorialKey] = stableKey
                    end if
                end if
            end if
        end for
    end if
    visibleCounts = {}
    for each categoryId in m.liveChannelsByCategory
        categoryChannels = m.liveChannelsByCategory[categoryId]
        if categoryChannels <> invalid then visibleCounts[categoryId] = categoryChannels.Count()
    end for
    LivePopularUpdateCategoryCounts(visibleCounts)
    m.livePopularTotalChannels = m.allPortalLiveChannels.Count()
    m.liveLocalLoaded = true
end sub


sub LivePopularUpdateFinalCategoryCounts(result as Object)
    counts = {}
    if result <> invalid
        if result.channelIndexes <> invalid
            if result.channelIndexes.byCategory <> invalid
                for each categoryId in result.channelIndexes.byCategory
                    categoryChannels = result.channelIndexes.byCategory[categoryId]
                    if categoryChannels <> invalid then counts[categoryId] = categoryChannels.Count()
                end for
            end if
        end if
    end if
    LivePopularUpdateCategoryCounts(counts)
end sub

sub LiveGuideRestorePopularListSelection()
    if m.liveUserMoved = true
        m.liveGuideRestoreChannelKey = ""
        return
    end if
    if SafeStr(m.liveGuideRestoreChannelKey) = "" or m.items = invalid then return
    targetKey = SafeStr(m.liveGuideRestoreChannelKey)
    for itemIndex = 0 to m.items.Count() - 1
        if LiveProbeKeyOf(m.items[itemIndex]) = targetKey
            m.gridIdx = itemIndex
            m.rowOffset = m.liveGuideRestoreRowOffset
            if m.liveTvScreen <> invalid then m.liveTvScreen.selectedIndex = itemIndex
            m.liveGuideRestoreChannelKey = ""
            PraxiProviderLog("TV", "LISTA popular restaurada | canalId=coincidente | selectedIndex=" + itemIndex.ToStr() + " | rowOffset=" + m.rowOffset.ToStr())
            return
        end if
    end for
    if m.liveProbeBatchActive <> true and not LiveProbeHasMore()
        fallbackIndex = m.liveGuideRestoreSelectedIndex
        if fallbackIndex < 0 then fallbackIndex = 0
        if m.items.Count() > 0 and fallbackIndex >= m.items.Count() then fallbackIndex = m.items.Count() - 1
        if m.items.Count() > 0
            m.gridIdx = fallbackIndex
            m.rowOffset = m.liveGuideRestoreRowOffset
            if m.liveTvScreen <> invalid then m.liveTvScreen.selectedIndex = fallbackIndex
        end if
        m.liveGuideRestoreChannelKey = ""
        PraxiProviderLog("TV", "LISTA popular restaurada | canalId=no_disponible | selectedIndex=" + fallbackIndex.ToStr() + " | rowOffset=" + m.rowOffset.ToStr())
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

function LiveProbeChannelField(channel as Object, fieldName as String) as Dynamic
    if channel = invalid then return invalid
    return LiveChannelRuntimeGet(channel, fieldName, channel[fieldName])
end function

function LiveProbeEffectiveChannelCode(channel as Object) as String
    if channel = invalid then return ""
    return SafeStr(LiveChannelRuntimeGet(channel, "effectiveChannelCode", SafeStr(channel.channelCode)))
end function

function LiveProbeUrlOf(channel as Object) as String
    urls = LiveProbeChannelField(channel, "candidateUrls")
    if urls <> invalid and urls.Count() > 0 then return SafeStr(urls[0])
    return SafeStr(channel.url)
end function

' Comprueba todas las URLs HTTP/HTTPS; los manifiestos HLS permiten además filtrar códecs declarados.
function LiveProbeNeedsCheck(url as String) as Boolean
    low = LCase(url.Trim())
    return Left(low, 7) = "http://" or Left(low, 8) = "https://"
end function

sub LiveProbeRestoreSourceChannelState(channel as Object)
    if channel = invalid then return
    for each fieldName in ["candidateUrls", "candidateQualities", "candidateSources", "candidateDeclaredSpanish", "candidateDeclaredDual"]
        if channel.DoesExist(fieldName)
            LiveChannelRuntimeSet(channel, fieldName, LiveProbeCopyArray(channel[fieldName]))
        end if
    end for
    if channel.DoesExist("candidateHeaders")
        LiveChannelRuntimeSet(channel, "candidateHeaders", LiveProbeCopyHeaders(channel.candidateHeaders))
    end if
    LiveChannelRuntimeSet(channel, "candidateSpanish", [])
    LiveChannelRuntimeSet(channel, "candidateBands", [])
    LiveChannelRuntimeSet(channel, "candidateHeights", [])
    LiveChannelRuntimeSet(channel, "candidateAspectRanks", [])
    LiveChannelRuntimeSet(channel, "candidateElapsed", [])
    LiveChannelRuntimeSet(channel, "candidateSourceIndexes", [])
    LiveChannelRuntimeSet(channel, "effectiveChannelCode", SafeStr(channel.channelCode))
    LiveProbeSetChannelRank(channel, invalid)
end sub

function BuildLiveProbeCandidates() as Object
    filterClock = CreateObject("roTimespan")
    if filterClock <> invalid then filterClock.Mark()
    out = []
    sourceCount = 0
    filteredCount = 0
    m.liveProbePrevalidated = {}
    if m.liveFavoritesMode = true
        if m.liveFavoritesCurrentPageMatches <> invalid then out = m.liveFavoritesCurrentPageMatches
        filterMs = 0
        if filterClock <> invalid then filterMs = Int(filterClock.TotalMilliseconds())
        PraxiProviderLog("TV", "[Cache TV] etapa=filtrar | ms=" + filterMs.ToStr() + " | categoria_inicial=favoritos | entrada=" + out.Count().ToStr() + " | salida=" + out.Count().ToStr() + " | overlay=" + LiveChannelStateCount().ToStr())
        return out
    end if
    sourceChannels = LiveChannelsForCurrentCategory()
    if sourceChannels = invalid then sourceChannels = []
    sourceCount = sourceChannels.Count()
    useCache = LiveFixedListActive()
    if m.liveProbeSkippedRegistry = invalid then m.liveProbeSkippedRegistry = 0
    for each channel in sourceChannels
        if channel <> invalid and not IsLocked(channel) and not PraxiLiveChannelExcluded(SafeStr(channel.name), "", "")
            key = LiveProbeKeyOf(channel)
            if key <> "" and m.liveProbeLoadedKeys[key] <> true
                if useCache and LiveNoResponseIsRegistered(channel)
                    m.liveProbeSkippedRegistry = m.liveProbeSkippedRegistry + 1
                    m.liveProbeLoadedKeys[key] = true
                else
                    cached = invalid
                    if useCache and m.liveProbeResultCache <> invalid then cached = m.liveProbeResultCache[key]
                    if cached <> invalid and LiveProbeCacheMatches(channel, cached)
                        LiveProbeApplySessionCache(channel, cached)
                        if cached.show = true
                            m.liveProbePrevalidated[key] = true
                            out.Push(channel)
                        else
                            m.liveProbeLoadedKeys[key] = true
                        end if
                    else
                        if cached <> invalid
                            m.liveProbeResultCache.Delete(key)
                            LiveProbeRestoreSourceChannelState(channel)
                        end if
                        out.Push(channel)
                    end if
                end if
            end if
        else
            filteredCount = filteredCount + 1
        end if
    end for
    filteredCount = sourceCount - out.Count()
    filterMs = 0
    if filterClock <> invalid then filterMs = Int(filterClock.TotalMilliseconds())
    categoryLabel = SafeStr(m.liveActivePopularCategory)
    if categoryLabel = "" and m.liveGuideCategories <> invalid and m.liveGuideLastCategoryIndex >= 0 and m.liveGuideLastCategoryIndex < m.liveGuideCategories.Count()
        categoryLabel = SafeStr(m.liveGuideCategories[m.liveGuideLastCategoryIndex].name)
    end if
    if categoryLabel = "" then categoryLabel = "actual"
    PraxiProviderLog("TV", "[Cache TV] etapa=filtrar | ms=" + filterMs.ToStr() + " | categoria_inicial=" + categoryLabel + " | entrada=" + sourceCount.ToStr() + " | salida=" + out.Count().ToStr() + " | descartados=" + filteredCount.ToStr() + " | overlay=" + LiveChannelStateCount().ToStr())
    ' Los candidatos con caché válida permanecen en la misma cola que los nuevos; se conserva el orden editorial.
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
            LiveFavoriteSetInactive(ch, true)
            m.liveFavoritesCurrentPageInactive.Push(ch)
        else
            m.liveProbeOk[seq.ToStr()] = ch
            m.liveProbeOkCount = m.liveProbeOkCount + 1
            m.liveProbeUnchecked = m.liveProbeUnchecked + 1
        end if
    end while
    if m.liveProbeInFlight.Count() = 0 then LiveProbeFinishBatch()
end sub

' Listas fijas: Películas 80 canales durante la prueba temporal (después volver a 40); otras categorías 40 (Anime/Animación, 53; Música, 10). El aviso se quita al llegar a 20 válidos (Música, al total).
function LiveFixedListTotal() as Integer
    if m.liveGuideMode <> "popular" or m.liveSearchProbeMode = true then return 0
    categoryId = LCase(SafeStr(m.liveActivePopularCategory))
    if categoryId = "musica" then return 10
    if categoryId = "anime_animacion" then return 53
    if categoryId = "peliculas" then return 40
    if categoryId = "series" or categoryId = "deportes" or categoryId = "infantil" or categoryId = "documentales" or categoryId = "comedia" or categoryId = "noticias" then return 40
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
    if LiveFixedListActive() then return 150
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

function LiveProbeResolveChannel(snapshotIndex as Integer, channelKey as String) as Object
    if snapshotIndex >= 0 and m.allPortalLiveChannels <> invalid
        for each candidate in m.allPortalLiveChannels
            if candidate <> invalid and candidate._snapshotIndex <> invalid
                if Int(candidate._snapshotIndex) = snapshotIndex then return candidate
            end if
        end for
    end if
    normalizedKey = LCase(SafeStr(channelKey).Trim())
    if normalizedKey = "" then return invalid
    if m.liveChannelsById <> invalid and m.liveChannelsById.DoesExist(normalizedKey)
        return m.liveChannelsById[normalizedKey]
    end if
    if m.allPortalLiveChannels <> invalid
        for each candidate in m.allPortalLiveChannels
            if candidate <> invalid and LCase(LiveProbeKeyOf(candidate)) = normalizedKey then return candidate
        end for
    end if
    if m.items <> invalid
        for each candidate in m.items
            if candidate <> invalid and LCase(LiveProbeKeyOf(candidate)) = normalizedKey then return candidate
        end for
    end if
    if m.liveFavoritesCurrentPageMatches <> invalid
        for each candidate in m.liveFavoritesCurrentPageMatches
            if candidate <> invalid and LCase(LiveProbeKeyOf(candidate)) = normalizedKey then return candidate
        end for
    end if
    if m.liveFavoritesCurrentPageInactive <> invalid
        for each candidate in m.liveFavoritesCurrentPageInactive
            if candidate <> invalid and LCase(LiveProbeKeyOf(candidate)) = normalizedKey then return candidate
        end for
    end if
    if m.liveFavoritesCurrentPageActive <> invalid
        for each candidate in m.liveFavoritesCurrentPageActive
            if candidate <> invalid and LCase(LiveProbeKeyOf(candidate)) = normalizedKey then return candidate
        end for
    end if
    return invalid
end function

function LiveProbeSnapshotIndexOf(channel as Object) as Integer
    if channel = invalid or channel._snapshotIndex = invalid then return -1
    return Int(channel._snapshotIndex)
end function

sub LiveProbeLaunch(seq as Integer, ch as Object, url as String)
    task = CreateObject("roSGNode", "LiveChannelProbeTask")
    if task = invalid
        if m.liveFavoritesMode = true and ch <> invalid
            LiveFavoriteSetInactive(ch, true)
            m.liveFavoritesCurrentPageInactive.Push(ch)
        end if
        LiveProbeCountReason("red")
        return
    end if
    task.url = SafeStr(url)
    taskUrls = LiveProbeChannelField(ch, "candidateUrls")
    taskHeaders = LiveProbeChannelField(ch, "candidateHeaders")
    taskQualities = LiveProbeChannelField(ch, "candidateQualities")
    taskSources = LiveProbeChannelField(ch, "candidateSources")
    taskDeclaredSpanish = LiveProbeChannelField(ch, "candidateDeclaredSpanish")
    taskDeclaredDual = LiveProbeChannelField(ch, "candidateDeclaredDual")
    if taskUrls <> invalid then task.candidateUrls = LiveProbeCopyArray(taskUrls)
    if taskHeaders <> invalid then task.candidateHeaders = LiveProbeCopyHeaders(taskHeaders)
    if taskQualities <> invalid then task.candidateQualities = LiveProbeCopyArray(taskQualities)
    if taskSources <> invalid then task.candidateSources = LiveProbeCopyArray(taskSources)
    if taskDeclaredSpanish <> invalid then task.candidateDeclaredSpanish = LiveProbeCopyArray(taskDeclaredSpanish)
    if taskDeclaredDual <> invalid then task.candidateDeclaredDual = LiveProbeCopyArray(taskDeclaredDual)
    task.spanishTag = (ch.spanishTag = true)
    task.seq = seq.ToStr()
    task.generation = m.liveProbeGen
    task.ObserveField("result", "OnLiveProbeTaskResult")
    m.liveProbeInFlight[seq.ToStr()] = {
        channelIndex: LiveProbeSnapshotIndexOf(ch),
        channelKey: LiveProbeKeyOf(ch),
        generation: m.liveProbeGen,
        task: task,
        fixedList: LiveFixedListActive()
    }
    task.control = "RUN"
end sub

sub OnLiveProbeTaskResult(event as Object)
    res = event.GetData()
    if res = invalid or m.liveProbeInFlight = invalid then return
    key = SafeStr(res.seq)
    if not m.liveProbeInFlight.DoesExist(key) then return
    entry = m.liveProbeInFlight[key]
    m.liveProbeInFlight.Delete(key)
    if res.generation <> m.liveProbeGen or entry.generation <> m.liveProbeGen then return
    channel = LiveProbeResolveChannel(entry.channelIndex, entry.channelKey)
    if channel = invalid then return
    LiveProbeLogLanguages(channel, res)
    urls = LiveProbeChannelField(channel, "candidateUrls")
    if urls <> invalid and urls.Count() > 0
        urls = LiveProbeCopyArray(urls)
        headers = []
        qualities = []
        sources = []
        declaredSpanish = []
        declaredDual = []
        allIndexes = []
        originalSpanish = []
        for i = 0 to urls.Count() - 1
            allIndexes.Push(i)
            originalSpanish.Push(false)
            isDeclaredSpanish = false
            declaredSpanishSource = LiveProbeChannelField(channel, "candidateDeclaredSpanish")
            if declaredSpanishSource <> invalid and i < declaredSpanishSource.Count()
                isDeclaredSpanish = (declaredSpanishSource[i] = true)
            end if
            declaredSpanish.Push(isDeclaredSpanish)
            isDeclaredDual = false
            declaredDualSource = LiveProbeChannelField(channel, "candidateDeclaredDual")
            if declaredDualSource <> invalid and i < declaredDualSource.Count()
                isDeclaredDual = (declaredDualSource[i] = true)
            end if
            declaredDual.Push(isDeclaredDual)
            headerSource = LiveProbeChannelField(channel, "candidateHeaders")
            if headerSource <> invalid and i < headerSource.Count()
                headerCopy = LiveProbeCopyHeaders([headerSource[i]])
                headers.Push(headerCopy[0])
            else
                headers.Push({})
            end if
            qualitySource = LiveProbeChannelField(channel, "candidateQualities")
            sourceSource = LiveProbeChannelField(channel, "candidateSources")
            if qualitySource <> invalid and i < qualitySource.Count() then qualities.Push(qualitySource[i]) else qualities.Push("other")
            if sourceSource <> invalid and i < sourceSource.Count() then sources.Push(sourceSource[i]) else sources.Push("--")
        end for
        order = allIndexes
        successes = []
        spanish = []
        elapsed = {}
        heights = {}
        if res.show = true
            if res.orderedIndexes <> invalid then order = LiveProbeCopyArray(res.orderedIndexes)
            if res.successfulIndexes <> invalid then successes = LiveProbeCopyArray(res.successfulIndexes)
            if res.spanishIndexes <> invalid then spanish = LiveProbeCopyArray(res.spanishIndexes)
            if res.elapsedByIndex <> invalid then elapsed = res.elapsedByIndex
            if res.heightByIndex <> invalid then heights = res.heightByIndex
        end if
        aspectRanks = {}
        if res.show = true and res.aspectRankByIndex <> invalid then aspectRanks = res.aspectRankByIndex
        for each spanishIndex in spanish
            if spanishIndex >= 0 and spanishIndex < originalSpanish.Count() then originalSpanish[spanishIndex] = true
        end for
        cache = {
            show: (res.show = true),
            channelKey: entry.channelKey,
            originalUrls: urls,
            originalHeaders: headers,
            originalQualities: qualities,
            originalSources: sources,
            originalDeclaredSpanish: declaredSpanish,
            originalDeclaredDual: declaredDual,
            originalSpanish: originalSpanish,
            allIndexes: allIndexes,
            successfulIndexes: successes,
            spanishIndexes: spanish,
            elapsedByIndex: elapsed,
            heightByIndex: heights,
            aspectRankByIndex: aspectRanks,
            retryDone: false
        }
        LiveProbeCacheSetOrder(cache, order)
        LiveProbeApplySessionCache(channel, cache)
        if entry.fixedList = true then m.liveProbeResultCache[entry.channelKey] = cache
    end if
    if res.show = true
        m.liveProbeOk[key] = channel
        m.liveProbeOkCount = m.liveProbeOkCount + 1
        if entry.fixedList = true then LiveNoResponseClear(channel)
    else
        if m.liveFavoritesMode = true
            LiveFavoriteSetInactive(channel, true)
            m.liveFavoritesCurrentPageInactive.Push(channel)
        end if
        LiveProbeCountReason(SafeStr(res.reason))
        if entry.fixedList = true and (SafeStr(res.reason) = "tiempo" or SafeStr(res.reason) = "red")
            LiveNoResponseStrike(channel, SafeStr(m.liveProbeLoadTag))
        end if
    end if
    if entry.fixedList = true and res.show = true and res.timedOutIndexes <> invalid and res.timedOutIndexes.Count() > 0
        LiveProbeScheduleTimeoutRetry(channel, res.timedOutIndexes)
    end if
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

' Campos de orden de una alternativa: nivel jerárquico, disponibilidad, métricas, calidad y aprendizaje final.
function LiveAltItem(channel as Object, channelKey as String, index as Integer) as Object
    urls = LiveProbeChannelField(channel, "candidateUrls")
    qualities = LiveProbeChannelField(channel, "candidateQualities")
    sources = LiveProbeChannelField(channel, "candidateSources")
    spanishValues = LiveProbeChannelField(channel, "candidateSpanish")
    bandValues = LiveProbeChannelField(channel, "candidateBands")
    heightValues = LiveProbeChannelField(channel, "candidateHeights")
    elapsedValues = LiveProbeChannelField(channel, "candidateElapsed")
    aspectValues = LiveProbeChannelField(channel, "candidateAspectRanks")
    band = 3
    if bandValues <> invalid and index < bandValues.Count() then band = bandValues[index]
    available = (band < 3)
    spanish = false
    if spanishValues <> invalid and index < spanishValues.Count() then spanish = (spanishValues[index] = true)
    height = 0
    if heightValues <> invalid and index < heightValues.Count() then height = heightValues[index]
    elapsed = -1.0
    if elapsedValues <> invalid and index < elapsedValues.Count() then elapsed = elapsedValues[index]
    quality = 2
    if qualities <> invalid and index < qualities.Count() then quality = LiveQualityRankOf(SafeStr(qualities[index]))
    learned = LivePlaybackLearnedScore(channelKey, SafeStr(urls[index]))
    bestElapsed = -1.0
    bestHeight = 0
    for candidateIndex = 0 to urls.Count() - 1
        candidateBand = 3
        if bandValues <> invalid and candidateIndex < bandValues.Count() then candidateBand = bandValues[candidateIndex]
        candidateElapsed = -1.0
        if elapsedValues <> invalid and candidateIndex < elapsedValues.Count() then candidateElapsed = elapsedValues[candidateIndex]
        candidateHeight = 0
        if heightValues <> invalid and candidateIndex < heightValues.Count() then candidateHeight = heightValues[candidateIndex]
        if candidateBand < 3 and candidateElapsed >= 0 and (bestElapsed < 0 or candidateElapsed < bestElapsed) then bestElapsed = candidateElapsed
        if candidateBand < 3 and candidateHeight > bestHeight then bestHeight = candidateHeight
    end for
    source = "--"
    if sources <> invalid and index < sources.Count() then source = SafeStr(sources[index])
    aspectRank = 1
    if aspectValues <> invalid and index < aspectValues.Count() then aspectRank = aspectValues[index]
    priority = LiveAlternativePriorityTier(spanish, source, elapsed, height, bestElapsed, bestHeight)
    return { index: index, seq: index, band: band, elapsed: elapsed, available: available, spanish: spanish, learned: learned, height: height, aspectRank: aspectRank, quality: quality, priority: priority }
end function

' Reordena las alternativas de un canal para reproducir: la primera es la que se abre.
function LiveProbeCopyArray(source as Dynamic) as Object
    copied = []
    if source = invalid then return copied
    for each value in source
        copied.Push(value)
    end for
    return copied
end function

function LiveProbeCopyHeaders(source as Dynamic) as Object
    copied = []
    if source = invalid then return copied
    for each sourceHeaders in source
        headerCopy = {}
        if sourceHeaders <> invalid and Type(sourceHeaders) = "roAssociativeArray"
            for each headerName in sourceHeaders
                headerCopy[headerName] = sourceHeaders[headerName]
            end for
        end if
        copied.Push(headerCopy)
    end for
    return copied
end function

function LiveApplyPlaybackScoreOrder(channel as Object) as Object
    urlsSource = LiveProbeChannelField(channel, "candidateUrls")
    if channel = invalid then return { urls: [], headers: [], sources: [], channelCode: "" }
    if urlsSource = invalid or urlsSource.Count() = 0
        LiveChannelRuntimeSet(channel, "playbackSourceOrder", [])
        LiveChannelRuntimeSet(channel, "effectiveChannelCode", SafeStr(channel.channelCode))
        return { urls: [], headers: [], sources: [], channelCode: SafeStr(channel.channelCode) }
    end if
    channelKey = LiveProbeKeyOf(channel)
    items = []
    for i = 0 to urlsSource.Count() - 1
        items.Push(LiveAltItem(channel, channelKey, i))
    end for
    LiveAltSort(items)
    headersSource = LiveProbeChannelField(channel, "candidateHeaders")
    sourcesSource = LiveProbeChannelField(channel, "candidateSources")
    sourceIndexes = LiveProbeChannelField(channel, "candidateSourceIndexes")
    urls = []
    headers = []
    sources = []
    playbackOrder = []
    for each item in items
        index = item.index
        urls.Push(urlsSource[index])
        if headersSource <> invalid and index < headersSource.Count() then headers.Push(headersSource[index]) else headers.Push({})
        if sourcesSource <> invalid and index < sourcesSource.Count() then sources.Push(sourcesSource[index]) else sources.Push("--")
        sourceIndex = index
        if sourceIndexes <> invalid and index < sourceIndexes.Count() then sourceIndex = sourceIndexes[index]
        playbackOrder.Push(sourceIndex)
    end for
    effectiveCode = "DIRECT_MULTI:" + SafeStr(urls[0])
    LiveChannelRuntimeSet(channel, "playbackSourceOrder", playbackOrder)
    LiveChannelRuntimeSet(channel, "effectiveChannelCode", effectiveCode)
    return { urls: urls, headers: headers, sources: sources, channelCode: effectiveCode, sourceOrder: playbackOrder }
end function

function LiveProbeArrayHasIndex(items as Object,target as Integer) as Boolean
    if items=invalid then return false
    for each item in items
        if item=target then return true
    end for
    return false
end function
function LiveProbeCacheMatches(channel as Object,cache as Object) as Boolean
    channelUrls = LiveProbeChannelField(channel, "candidateUrls")
    if channel=invalid or cache=invalid or channelUrls=invalid or cache.originalUrls=invalid then return false
    if channelUrls.Count()<>cache.originalUrls.Count() then return false
    for each url in channelUrls
        found=false
        for each originalUrl in cache.originalUrls
            if SafeStr(url)=SafeStr(originalUrl) then found=true
        end for
        if not found then return false
    end for
    return true
end function
sub LiveProbeCacheSetOrder(cache as Object,order as Object)
    urls=[]:headers=[]:qualities=[]:sources=[]:declaredSpanish=[]:declaredDual=[]:spanish=[]:bands=[]:heights=[]:aspectRanks=[]:elapsed=[]
    for each index in order
        if index>=0 and index<cache.originalUrls.Count()
            urls.Push(cache.originalUrls[index]):headers.Push(cache.originalHeaders[index]):qualities.Push(cache.originalQualities[index]):sources.Push(cache.originalSources[index])
            isDeclaredSpanish = false
            if cache.originalDeclaredSpanish <> invalid and index < cache.originalDeclaredSpanish.Count() then isDeclaredSpanish = cache.originalDeclaredSpanish[index]
            declaredSpanish.Push(isDeclaredSpanish)
            isDeclaredDual = false
            if cache.originalDeclaredDual <> invalid and index < cache.originalDeclaredDual.Count() then isDeclaredDual = cache.originalDeclaredDual[index]
            declaredDual.Push(isDeclaredDual)
            isSpanish=false
            if cache.originalSpanish<>invalid and index<cache.originalSpanish.Count() then isSpanish=cache.originalSpanish[index]
            spanish.Push(isSpanish)
            bands.Push(LiveBandOfIndex(cache,index))
            heights.Push(LiveHeightOfIndex(cache,index))
            aspectRanks.Push(LiveAspectRankOfIndex(cache,index))
            elapsed.Push(LiveElapsedOfIndex(cache,index))
        end if
    end for
    cache.urls=urls:cache.headers=headers:cache.qualities=qualities:cache.sources=sources:cache.declaredSpanish=declaredSpanish:cache.declaredDual=declaredDual:cache.spanish=spanish:cache.bands=bands:cache.heights=heights:cache.aspectRanks=aspectRanks:cache.elapsed=elapsed:cache.orderedIndexes=order
end sub
sub LiveProbeApplySessionCache(channel as Object,cache as Object)
    if channel=invalid or cache=invalid or cache.urls=invalid or cache.urls.Count()=0 then return
    LiveChannelRuntimeSet(channel, "candidateUrls", LiveProbeCopyArray(cache.urls))
    LiveChannelRuntimeSet(channel, "candidateHeaders", LiveProbeCopyHeaders(cache.headers))
    LiveChannelRuntimeSet(channel, "candidateQualities", LiveProbeCopyArray(cache.qualities))
    LiveChannelRuntimeSet(channel, "candidateSources", LiveProbeCopyArray(cache.sources))
    LiveChannelRuntimeSet(channel, "candidateDeclaredSpanish", LiveProbeCopyArray(cache.declaredSpanish))
    LiveChannelRuntimeSet(channel, "candidateDeclaredDual", LiveProbeCopyArray(cache.declaredDual))
    LiveChannelRuntimeSet(channel, "candidateSpanish", LiveProbeCopyArray(cache.spanish))
    LiveChannelRuntimeSet(channel, "candidateBands", LiveProbeCopyArray(cache.bands))
    LiveChannelRuntimeSet(channel, "candidateHeights", LiveProbeCopyArray(cache.heights))
    LiveChannelRuntimeSet(channel, "candidateAspectRanks", LiveProbeCopyArray(cache.aspectRanks))
    LiveChannelRuntimeSet(channel, "candidateElapsed", LiveProbeCopyArray(cache.elapsed))
    LiveChannelRuntimeSet(channel, "candidateSourceIndexes", LiveProbeCopyArray(cache.orderedIndexes))
    LiveChannelRuntimeSet(channel, "effectiveChannelCode", "DIRECT_MULTI:" + SafeStr(cache.urls[0]))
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
    if channel = invalid or indexes = invalid or indexes.Count() = 0 then return
    key = LiveProbeKeyOf(channel)
    cache = m.liveProbeResultCache[key]
    if cache = invalid or cache.retryDone = true then return
    cache.retryDone = true
    m.liveProbeResultCache[key] = cache
    m.liveProbeRetryQueue.Push({
        channelIndex: LiveProbeSnapshotIndexOf(channel),
        channelKey: key,
        indexes: LiveProbeCopyArray(indexes),
        key: key
    })
    LiveProbeRetryPump()
end sub

sub LiveProbeRetryPump()
    while m.liveProbeRetryInFlight.Count() < 2 and m.liveProbeRetryQueueNext < m.liveProbeRetryQueue.Count()
        item = m.liveProbeRetryQueue[m.liveProbeRetryQueueNext]
        m.liveProbeRetryQueueNext = m.liveProbeRetryQueueNext + 1
        cache = m.liveProbeResultCache[item.key]
        channel = LiveProbeResolveChannel(item.channelIndex, item.channelKey)
        if cache <> invalid and channel <> invalid
            task = CreateObject("roSGNode", "LiveChannelProbeTask")
            if task <> invalid
                task.url = SafeStr(cache.originalUrls[0])
                task.candidateUrls = LiveProbeCopyArray(cache.originalUrls)
                task.candidateHeaders = LiveProbeCopyHeaders(cache.originalHeaders)
                task.candidateQualities = LiveProbeCopyArray(cache.originalQualities)
                task.candidateSources = LiveProbeCopyArray(cache.originalSources)
                task.candidateDeclaredSpanish = LiveProbeCopyArray(cache.originalDeclaredSpanish)
                task.candidateDeclaredDual = LiveProbeCopyArray(cache.originalDeclaredDual)
                task.spanishTag = (channel.spanishTag = true)
                task.candidateRetryIndexes = LiveProbeCopyArray(item.indexes)
                m.liveProbeRetrySeq = m.liveProbeRetrySeq + 1
                seq = "retry-" + m.liveProbeRetrySeq.ToStr()
                task.seq = seq
                task.generation = m.liveProbeRetryGeneration
                task.ObserveField("result", "OnLiveProbeRetryTaskResult")
                m.liveProbeRetryInFlight[seq] = {
                    channelIndex: item.channelIndex,
                    channelKey: item.channelKey,
                    cacheKey: item.key,
                    generation: m.liveProbeRetryGeneration,
                    task: task
                }
                task.control = "RUN"
            end if
        end if
    end while
    if m.liveProbeRetryQueueNext >= m.liveProbeRetryQueue.Count()
        m.liveProbeRetryQueue = []
        m.liveProbeRetryQueueNext = 0
    end if
end sub

sub OnLiveProbeRetryTaskResult(event as Object)
    res = event.GetData()
    if res = invalid or m.liveProbeRetryInFlight = invalid then return
    seq = SafeStr(res.seq)
    if not m.liveProbeRetryInFlight.DoesExist(seq) then return
    entry = m.liveProbeRetryInFlight[seq]
    m.liveProbeRetryInFlight.Delete(seq)
    if res.generation <> m.liveProbeRetryGeneration or entry.generation <> m.liveProbeRetryGeneration then return
    channel = LiveProbeResolveChannel(entry.channelIndex, entry.channelKey)
    if channel = invalid then return
    LiveProbeLogLanguages(channel, res, "SONDEO IDIOMAS REINTENTO:")
    cache = m.liveProbeResultCache[entry.cacheKey]
    if cache <> invalid and res.show = true
        if cache.elapsedByIndex = invalid then cache.elapsedByIndex = {}
        if res.elapsedByIndex <> invalid
            for each elapsedKey in res.elapsedByIndex
                cache.elapsedByIndex[elapsedKey] = res.elapsedByIndex[elapsedKey]
            end for
        end if
        if cache.heightByIndex = invalid then cache.heightByIndex = {}
        if res.heightByIndex <> invalid
            for each heightKey in res.heightByIndex
                cache.heightByIndex[heightKey] = res.heightByIndex[heightKey]
            end for
        end if
        if cache.aspectRankByIndex = invalid then cache.aspectRankByIndex = {}
        if res.aspectRankByIndex <> invalid
            for each aspectKey in res.aspectRankByIndex
                cache.aspectRankByIndex[aspectKey] = res.aspectRankByIndex[aspectKey]
            end for
        end if
        cache.successfulIndexes = LiveProbeMergeIndexes(cache.successfulIndexes, res.successfulIndexes)
        cache.spanishIndexes = LiveProbeMergeIndexes(cache.spanishIndexes, res.spanishIndexes)
        if cache.originalSpanish = invalid then cache.originalSpanish = []
        for spanishPos = 0 to cache.originalUrls.Count() - 1
            if spanishPos >= cache.originalSpanish.Count() then cache.originalSpanish.Push(false)
        end for
        for each spanishIndex in cache.spanishIndexes
            if spanishIndex >= 0 and spanishIndex < cache.originalSpanish.Count() then cache.originalSpanish[spanishIndex] = true
        end for
        order = LiveProbeRetryMergedOrder(cache, res)
        cache.show = true
        LiveProbeCacheSetOrder(cache, order)
        m.liveProbeResultCache[entry.cacheKey] = cache
        LiveProbeApplySessionCache(channel, cache)
        if m.items <> invalid
            for each currentChannel in m.items
                if LiveProbeKeyOf(currentChannel) = entry.channelKey
                    LiveProbeApplySessionCache(currentChannel, cache)
                end if
            end for
        end if
    end if
    LiveProbeRetryPump()
end sub

sub StopLiveProbeRetries()
    m.liveProbeRetryGeneration = m.liveProbeRetryGeneration + 1
    if m.liveProbeRetryInFlight <> invalid
        for each key in m.liveProbeRetryInFlight
            entry = m.liveProbeRetryInFlight[key]
            if entry.task <> invalid then entry.task.control = "STOP"
        end for
    end if
    m.liveProbeRetryInFlight = {}
    m.liveProbeRetryQueue = []
    m.liveProbeRetryQueueNext = 0
    m.liveProbeResultCache = {}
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
    PraxiLogWrite(line)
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
    nodeClock = CreateObject("roTimespan")
    if nodeClock <> invalid then nodeClock.Mark()
    ' Los resultados de las listas fijas se presentan en el mismo orden editorial de la cola, sin ordenarlos por tiempo de respuesta.
    for each item in batchItems
        ch = item.channel
        AppendLiveProbeChannelToList(ch, LiveProbeKeyOf(ch))
    end for
    shown = m.items.Count() - before
    nodeMs = 0
    if nodeClock <> invalid then nodeMs = Int(nodeClock.TotalMilliseconds())
    nodeCategory = SafeStr(m.liveActivePopularCategory)
    if m.liveGuideCategories <> invalid and m.liveGuideLastCategoryIndex >= 0 and m.liveGuideLastCategoryIndex < m.liveGuideCategories.Count()
        visibleTile = m.liveGuideCategories[m.liveGuideLastCategoryIndex]
        if visibleTile <> invalid and SafeStr(visibleTile.popularCategory) <> "" then nodeCategory = SafeStr(visibleTile.popularCategory)
    end if
    if nodeCategory = "" then nodeCategory = "actual"
    PraxiProviderLog("TV", "[Cache TV] etapa=construir_nodos | ms=" + nodeMs.ToStr() + " | categoria_inicial=" + nodeCategory + " | nodos=" + shown.ToStr() + " | canales=" + m.items.Count().ToStr() + " | overlay=" + LiveChannelStateCount().ToStr())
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
        LiveGuideRestorePopularListSelection()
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
            channel = LiveProbeResolveChannel(entry.channelIndex, entry.channelKey)
            if channel <> invalid then back.Push(channel)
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
    ' Se conserva el punto de entrada de ciclo de vida; la carga local ya no usa watchdog.
end sub

' Descarga y combina las fuentes registradas para "spa" o para el código de un país.
sub StartLiveLocalTask(sourceKey as String)
    if m.liveLocalTask <> invalid then return
    if sourceKey = "all"
        snapshot = invalid
        if m.global.GetField("publishedCatalogSnapshot") <> invalid then snapshot = m.global.publishedCatalogSnapshot
        blockReason = "generacion_all_reservada_a_MainScene"
        if snapshot <> invalid and snapshot.channels <> invalid and snapshot.categories <> invalid and snapshot.channelIndexes <> invalid
            blockReason = "snapshot_publicado_disponible"
        end if
        PraxiProviderLog("TV", "[Cache TV] tarea_local=bloqueada | fuente=all | motivo=" + blockReason + " | tarea_local=no")
        if not LiveGuideOpenSnapshotSelection(m.livePendingKind, m.livePendingIdx)
            ShowLiveSourceFailed("snapshot_no_disponible")
        end if
        return
    end if
    if sourceKey = "popular"
        if m.global.GetField("publishedCatalogRefreshRequest") <> invalid
            m.global.publishedCatalogRefreshRequest = { reason: "TV_respaldo_local_solicitado" }
        end if
        PraxiProviderLog("TV", "CACHE catálogo | respaldo_local=solicitado_al_coordinador | origen=MainScene")
        return
    end if
    m.liveLocalError = ""
    m.liveLocalTask = CreateObject("roSGNode", "LiveSourceTask")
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
    m.liveLocalTaskClock = CreateObject("roTimespan")
    if m.liveLocalTaskClock <> invalid then m.liveLocalTaskClock.Mark()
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
    result = event.GetData()
    if result <> invalid and result.partial = true
        if m.liveGuideActive = true and SafeStr(result.sourceKey) = "popular"
            sequence = 0
            if result.deltaSequence <> invalid then sequence = result.deltaSequence
            if sequence > m.livePopularLastDeltaSequence
                LivePopularApplyPartialResult(result)
                m.livePopularLastDeltaSequence = sequence
                elapsedSeconds = 0
                if m.liveLocalTaskClock <> invalid then elapsedSeconds = Int((m.liveLocalTaskClock.TotalMilliseconds() + 500) / 1000)
                categoryCount = 0
                if m.liveGuideCategoryCounts <> invalid then categoryCount = m.liveGuideCategoryCounts.Count()
                if m.livePopularFirstPartialShown <> true and categoryCount > 0
                    m.livePopularFirstPartialShown = true
                    PraxiProviderLog("TV", "CATEGORIAS parciales mostradas | fuentesOk=" + SafeStr(result.successfulSources) + " | canales=" + m.livePopularTotalChannels.ToStr() + " | categorias=" + categoryCount.ToStr() + " | transcurrido=" + elapsedSeconds.ToStr() + "s")
                end if
                if m.region = "guide"
                    if m.livePendingKind = "popularCategory"
                        OpenLivePartialPopularCategory(SafeStr(m.livePendingPopularCategory), m.livePendingIdx)
                    else if m.livePendingKind = "popular"
                        if m.livePreviewActive = true
                            LivePreviewApplyCatalogDelta()
                        else if m.livePreviewStartPending <> true and m.livePopularPreviewUserSuppressed <> true and m.liveGuideSelectedIndex < 9
                            StartLivePreviewForFocusedCategory()
                        end if
                        if m.player <> invalid then UpdateLivePreviewInfo()
                        m.liveGuideSubtitle.text = "Canales disponibles · Actualizando fuentes…"
                    end if
                else if m.region = "liveList"
                    m.livePopularListRefreshPending = true
                end if
                PraxiProviderLog("TV", "ACTUALIZACION parcial aplicada | fuentesOk=" + SafeStr(result.successfulSources) + " | canales=" + m.livePopularTotalChannels.ToStr() + " | preview=sin_reinicio | foco=conservado")
                PraxiMemLog("TV parcial aplicado · fuentesOk=" + SafeStr(result.successfulSources) + " · canales=" + m.livePopularTotalChannels.ToStr())
            end if
        end if
        return
    end if
    elapsedSeconds = 0
    if m.liveLocalTaskClock <> invalid then elapsedSeconds = Int(m.liveLocalTaskClock.TotalMilliseconds() / 1000)
    localSourceKey = ""
    if m.liveLocalTask <> invalid then localSourceKey = SafeStr(m.liveLocalTask.sourceKey)
    m.liveLocalTaskClock = invalid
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
    PraxiMemLog("TV tarea: fin · canales=" + channelCount.ToStr() + " · transcurrido=" + elapsedSeconds.ToStr() + " s")
    resultFailed = (result = invalid)
    if result <> invalid
        resultFailed = (result.ok <> true)
        if SafeStr(result.sourceKey) = "popular" and channelCount = 0 then resultFailed = true
    end if
    if resultFailed
        existingChannels = 0
        if m.allPortalLiveChannels <> invalid then existingChannels = m.allPortalLiveChannels.Count()
        if m.liveCatalogExpiredFallback <> invalid and channelCount = 0 and existingChannels = 0
            fallback = m.liveCatalogExpiredFallback
            m.liveCatalogExpiredFallback = invalid
            LiveCatalogApplyCachedResult(fallback, "respaldo_vencido")
            PraxiProviderLog("TV", "CACHE catálogo | respaldo=respaldo_vencido | motivo=proceso_nuevo_sin_catalogo_utilizable | canales=" + SafeStr(fallback.channelCount))
            return
        end if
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
        if loadedKey = "popular"
            LiveGuideStoreSource(loadedKey, result)
            m.liveCatalogExpiredFallback = invalid
            ' El catálogo publicado se persiste exclusivamente desde MainScene.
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
            m.livePopularTotalChannels = channelCount
            m.livePopularChannelPositions = {}
            m.livePopularCategoryPositions = {}
            m.livePopularEditorialPositions = {}
            m.livePopularLastDeltaSequence = 0
            LivePopularUpdateFinalCategoryCounts(result)
            if m.region = "liveList"
                m.livePopularListRefreshPending = true
            else if m.livePendingKind = "popularCategory"
                OpenLivePendingSelection()
            else if m.region = "guide"
                m.liveGuideSubtitle.text = "Canales disponibles · fuentes listas."
                if m.livePreviewActive = true
                    LivePreviewApplyCatalogDelta()
                else if m.livePreviewStartPending <> true and m.livePopularPreviewUserSuppressed <> true and m.liveGuideSelectedIndex < 9
                    StartLivePreviewForFocusedCategory()
                end if
                if m.player <> invalid then UpdateLivePreviewInfo()
            end if
            viewState = "mosaico_reutilizado"
            if m.region = "liveList" then viewState = "lista_conservada"
            PraxiProviderLog("TV", "RESULTADO final aplicado | canales=" + channelCount.ToStr() + " | categorias=" + categoryCount.ToStr() + " | vista=" + viewState + " | preview=sin_reinicio | foco=conservado")
            PraxiMemLog("TV resultado final aplicado · canales=" + channelCount.ToStr())
            StartLiveEpgIfNeeded()
            return
        end if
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
