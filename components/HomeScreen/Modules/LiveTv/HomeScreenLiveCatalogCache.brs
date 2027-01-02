' Consumidor del snapshot global de catálogo publicado. No accede a cachefs ni crea tareas.

function PraxiTimeServiceNode() as Object
    scene = m.top.getScene()
    if scene = invalid then return invalid
    return scene.FindNode("praxiTimeService")
end function

function PraxiTimeNowEpoch() as Integer
    service = PraxiTimeServiceNode()
    if service = invalid then return 0
    epoch = service.CallFunc("GetNowEpoch")
    if epoch = invalid then return 0
    return Int(epoch)
end function

sub PraxiTimeSyncIfStale()
    service = PraxiTimeServiceNode()
    if service = invalid then return
    if m.praxiTimeObserverAdded <> true
        service.ObserveField("syncVersion", "OnPraxiTimeSyncVersionChanged")
        m.praxiTimeObserverAdded = true
    end if
    service.CallFunc("SyncIfStale")
end sub

sub OnPraxiTimeSyncVersionChanged(event as Object)
    if m.liveGuideActive = true
        StartLiveEpgIfNeeded()
        if m.player <> invalid then UpdateLivePreviewInfo()
    end if
end sub

function LiveCatalogDeepCloneValue(value as Dynamic) as Dynamic
    if value = invalid then return invalid
    valueType = Type(value)
    if valueType = "roArray"
        copiedArray = []
        for each item in value
            copiedArray.Push(LiveCatalogDeepCloneValue(item))
        end for
        return copiedArray
    else if valueType = "roAssociativeArray"
        copiedObject = {}
        for each fieldName in value
            copiedObject[fieldName] = LiveCatalogDeepCloneValue(value[fieldName])
        end for
        return copiedObject
    end if
    return value
end function

function LiveCatalogBuildConsumerSnapshot(snapshot as Object) as Object
    if snapshot = invalid or snapshot.channels = invalid or snapshot.categories = invalid or snapshot.channelIndexes = invalid then return invalid
    channels = []
    localById = {}
    for each sourceChannel in snapshot.channels
        copied = LiveCatalogDeepCloneValue(sourceChannel)
        if copied <> invalid
            channels.Push(copied)
            key = SafeStr(copied.id).Trim()
            if key = "" then key = SafeStr(copied.channelCode).Trim()
            if key <> "" then localById[LCase(key)] = copied
        end if
    end for
    categories = []
    for each sourceCategory in snapshot.categories
        categories.Push(LiveCatalogDeepCloneValue(sourceCategory))
    end for
    byCategory = {}
    sourceByCategory = snapshot.channelIndexes.byCategory
    if sourceByCategory <> invalid
        for each categoryKey in sourceByCategory
            ordered = []
            for each sourceChannel in sourceByCategory[categoryKey]
                key = SafeStr(sourceChannel.id).Trim()
                if key = "" then key = SafeStr(sourceChannel.channelCode).Trim()
                if key <> "" and localById.DoesExist(LCase(key)) then ordered.Push(localById[LCase(key)])
            end for
            byCategory[categoryKey] = ordered
        end for
    else
        for each channel in channels
            categoryKey = LCase(SafeStr(channel.categoryName).Trim())
            if categoryKey = "" then categoryKey = "otros"
            ordered = byCategory[categoryKey]
            if ordered = invalid then ordered = []
            ordered.Push(channel)
            byCategory[categoryKey] = ordered
        end for
    end if
    byId = {}
    sourceById = snapshot.channelIndexes.byId
    if sourceById <> invalid
        for each key in sourceById
            normalizedKey = LCase(SafeStr(key).Trim())
            if normalizedKey <> "" and localById.DoesExist(normalizedKey) then byId[normalizedKey] = localById[normalizedKey]
        end for
    end if
    return { channels: channels, categories: categories, channelIndexes: { byCategory: byCategory, byId: byId } }
end function

sub StartLiveCatalogCacheDecision()
    snapshot = invalid
    if m.global.GetField("publishedCatalogSnapshot") <> invalid then snapshot = m.global.publishedCatalogSnapshot
    m.livePublishedCatalogSnapshotRef = snapshot
    if snapshot <> invalid and snapshot.channels <> invalid and snapshot.categories <> invalid and snapshot.channelIndexes <> invalid
        profileId = ""
        if m.global.GetField("praxiProfileId") <> invalid then profileId = SafeStr(m.global.praxiProfileId)
        overlaySha = SafeStr(snapshot.sha256)
        if overlaySha = "" then overlaySha = SafeStr(snapshot.runtimeSha256)
        LiveChannelStateEnsure(overlaySha, profileId)
        started = CreateObject("roTimespan")
        if started <> invalid then started.Mark()
        consumerSnapshot = LiveCatalogBuildConsumerSnapshot(snapshot)
        cloneMs = 0
        if started <> invalid then cloneMs = Int(started.TotalMilliseconds())
        PraxiProviderLog("TV", "[Cache TV] etapa=clonar | ms=" + cloneMs.ToStr() + " | canales=" + snapshot.channels.Count().ToStr() + " | overlay=" + LiveChannelStateCount().ToStr())
        if consumerSnapshot = invalid then return
        result = {
            ok: true,
            channels: consumerSnapshot.channels,
            categories: consumerSnapshot.categories,
            channelIndexes: consumerSnapshot.channelIndexes,
            generatedAtEpoch: snapshot.generatedAtEpoch,
            expiresAtEpoch: snapshot.expiresAtEpoch,
            lastCheckEpoch: snapshot.lastCheckEpoch,
            catalogSha256: snapshot.sha256,
            catalogBytes: snapshot.bytes,
            channelCount: snapshot.channels.Count(),
            categoryCount: snapshot.categories.Count(),
            origin: "memoria_global"
        }
        applyClock = CreateObject("roTimespan")
        if applyClock <> invalid then applyClock.Mark()
        LiveCatalogApplyCachedResult(result, "global")
        elapsedMs = 0
        if applyClock <> invalid then elapsedMs = Int(applyClock.TotalMilliseconds())
        PraxiProviderLog("TV", "[Cache TV] etapa=total_aplicacion | ms=" + (cloneMs + elapsedMs).ToStr() + " | canales=" + snapshot.channels.Count().ToStr() + " | overlay=" + LiveChannelStateCount().ToStr())
        PraxiProviderLog("TV", "CACHE catálogo | origen=memoria_global | decisión=usar_snapshot | canales=" + snapshot.channels.Count().ToStr() + " | ms=" + (cloneMs + elapsedMs).ToStr())
        m.liveCatalogCacheGeneratedAt = Int(snapshot.generatedAtEpoch)
        m.liveCatalogCacheExpiresAt = Int(snapshot.expiresAtEpoch)
        m.liveCatalogCacheProvisional = false
        StartLiveCatalogRefreshIfAllowed()
        return
    end if
    catalogState = "sin_iniciar"
    if m.global.GetField("publishedCatalogState") <> invalid then catalogState = SafeStr(m.global.publishedCatalogState)
    if catalogState = "cargando" or catalogState = "leyendo_cache" or catalogState = "descargando" or catalogState = "sin_iniciar"
        PraxiProviderLog("TV", "CACHE catálogo | decisión=esperar_coordinador | estado=" + catalogState)
    else if catalogState = "fallido"
        PraxiProviderLog("TV", "CACHE catálogo | respaldo_local=gestionado_por_MainScene | snapshot=no_disponible")
    else
        PraxiProviderLog("TV", "CACHE catálogo | decisión=sin_snapshot | estado=" + catalogState)
    end if
end sub

sub OnPublishedCatalogStateChanged(event as Object)
    catalogState = SafeStr(event.GetData())
    if catalogState = "listo" and m.liveGuideActive = true and m.liveCatalogCacheApplied <> true
        StartLiveCatalogCacheDecision()
    else if catalogState = "fallido" and m.liveGuideActive = true and m.liveCatalogCacheApplied <> true
        PraxiProviderLog("TV", "CACHE catálogo | respaldo_local=gestionado_por_MainScene | estado=fallido")
    end if
end sub

sub StartLiveCatalogRefreshIfAllowed()
    if m.liveCatalogCacheApplied <> true then return
    if m.global.GetField("publishedCatalogRefreshRequest") = invalid then return
    m.global.publishedCatalogRefreshRequest = { reason: "TV_solicitud_refresco" }
    PraxiProviderLog("TV", "CACHE catálogo | refresco=solicitado_al_coordinador | canalesCache=" + m.allPortalLiveChannels.Count().ToStr())
end sub

sub LiveCatalogApplyCachedResult(result as Object, validity as String)
    if result = invalid then return
    applyClock = CreateObject("roTimespan")
    if applyClock <> invalid then applyClock.Mark()
    channels = result.channels
    categories = result.categories
    indexes = result.channelIndexes
    if channels = invalid or indexes = invalid then return
    byCategory = indexes.byCategory
    byId = indexes.byId
    if byCategory = invalid then byCategory = {}
    if byId = invalid then byId = {}
    generated = result.generatedAtEpoch
    m.liveSourceCache["popular"] = { channels: channels, byCategory: byCategory, byId: byId, categories: categories, fetchedAt: generated }
    m.liveCatalogMeta = { lastUpdateEpoch: generated, hash: SafeStr(result.catalogSha256), count: channels.Count(), bytes: Int(result.catalogBytes) }
    m.allPortalLiveChannels = channels
    m.liveChannelsByCategory = byCategory
    m.liveChannelsById = byId
    m.liveGuideCategoryData = categories
    m.livePopularChannelPositions = {}
    m.livePopularCategoryPositions = {}
    m.livePopularEditorialPositions = {}
    m.livePopularLastDeltaSequence = 0
    m.liveLocalLoaded = true
    m.liveCatalogCacheApplied = true
    m.liveCatalogCacheMode = true
    m.livePopularTotalChannels = channels.Count()
    listMs = 0
    if applyClock <> invalid then listMs = Int(applyClock.TotalMilliseconds())
    PraxiProviderLog("TV", "[Cache TV] etapa=preparar_listas | ms=" + listMs.ToStr() + " | canales=" + channels.Count().ToStr() + " | overlay=" + LiveChannelStateCount().ToStr())
    categoryClock = CreateObject("roTimespan")
    if categoryClock <> invalid then categoryClock.Mark()
    LivePopularUpdateFinalCategoryCounts({ channelIndexes: indexes })
    categoryMs = 0
    if categoryClock <> invalid then categoryMs = Int(categoryClock.TotalMilliseconds())
    PraxiProviderLog("TV", "[Cache TV] etapa=aplicar_categorias | ms=" + categoryMs.ToStr() + " | canales=" + channels.Count().ToStr() + " | overlay=" + LiveChannelStateCount().ToStr())
    if m.liveGuideActive = true
        m.liveGuideSubtitle.text = "Canales disponibles · Actualizando fuentes…"
        HideLiveEntryOverlay("cache_" + validity)
        if m.livePreviewActive <> true and m.livePreviewStartPending <> true and m.livePopularPreviewUserSuppressed <> true
            StartLivePreviewForFocusedCategory()
        end if
        if m.player <> invalid then UpdateLivePreviewInfo()
        StartLiveEpgIfNeeded()
    end if
end sub
