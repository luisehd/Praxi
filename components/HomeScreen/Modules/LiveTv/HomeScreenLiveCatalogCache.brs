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

function LiveCatalogBuildConsumerSnapshot(snapshot as Object) as Object
    if snapshot = invalid or snapshot.channels = invalid or snapshot.categories = invalid or snapshot.channelIndexes = invalid then return invalid
    ' Los arreglos y mapas son propiedad del consumidor; los canales conservan la referencia inmutable del snapshot.
    channels = []
    for each sourceChannel in snapshot.channels
        if sourceChannel <> invalid then channels.Push(sourceChannel)
    end for
    ' Los tiles/metadata de categoría son objetos propios; los valores anidados se comparten en solo lectura.
    categories = []
    for each sourceCategory in snapshot.categories
        if sourceCategory = invalid
            categories.Push(invalid)
        else
            copiedCategory = {}
            for each fieldName in sourceCategory
                copiedCategory[fieldName] = sourceCategory[fieldName]
            end for
            categories.Push(copiedCategory)
        end if
    end for
    byCategory = {}
    sourceByCategory = snapshot.channelIndexes.byCategory
    if sourceByCategory <> invalid
        for each categoryKey in sourceByCategory
            ordered = []
            sourceOrdered = sourceByCategory[categoryKey]
            if sourceOrdered <> invalid
                for each sourceChannel in sourceOrdered
                    if sourceChannel <> invalid then ordered.Push(sourceChannel)
                end for
            end if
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
            if normalizedKey <> "" and sourceById[key] <> invalid then byId[normalizedKey] = sourceById[key]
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
        entrySha = overlaySha
        PraxiProviderLog("TV", "[Cache TV] entrada | sha=" + entrySha + " | canales=" + snapshot.channels.Count().ToStr() + " | overlay=" + LiveChannelStateCount().ToStr())
        started = CreateObject("roTimespan")
        if started <> invalid then started.Mark()
        consumerSnapshot = LiveCatalogBuildConsumerSnapshot(snapshot)
        prepareReferenceMs = 0
        if started <> invalid then prepareReferenceMs = Int(started.TotalMilliseconds())
        PraxiProviderLog("TV", "[Cache TV] etapa=preparar_referencias | ms=" + prepareReferenceMs.ToStr() + " | canales=" + snapshot.channels.Count().ToStr() + " | overlay=" + LiveChannelStateCount().ToStr())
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
        totalApplyMs = prepareReferenceMs + elapsedMs
        exitSha = SafeStr(snapshot.sha256)
        if exitSha = "" then exitSha = SafeStr(snapshot.runtimeSha256)
        shaSame = "no"
        if exitSha = entrySha then shaSame = "si"
        PraxiProviderLog("TV", "[Cache TV] etapa=total_aplicacion | ms=" + totalApplyMs.ToStr() + " | canales=" + snapshot.channels.Count().ToStr() + " | overlay=" + LiveChannelStateCount().ToStr())
        PraxiProviderLog("TV", "[Cache TV] salida | sha=" + exitSha + " | sha_entrada=" + entrySha + " | sha_igual=" + shaSame + " | canales=" + snapshot.channels.Count().ToStr() + " | overlay=" + LiveChannelStateCount().ToStr() + " | total_ms=" + totalApplyMs.ToStr())
        PraxiProviderLog("TV", "CACHE catálogo | origen=memoria_global | decisión=usar_snapshot | canales=" + snapshot.channels.Count().ToStr() + " | ms=" + totalApplyMs.ToStr())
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
    if m.liveFavoritesMode = true
        m.liveFavoritesSourceChannels = channels
        LiveFavoritesRefreshSnapshotList()
    end if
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
        nodeClock = CreateObject("roTimespan")
        if nodeClock <> invalid then nodeClock.Mark()
        initialCategory = SafeStr(m.liveActivePopularCategory)
        if m.liveGuideCategories <> invalid and m.liveGuideLastCategoryIndex >= 0 and m.liveGuideLastCategoryIndex < m.liveGuideCategories.Count()
            visibleTile = m.liveGuideCategories[m.liveGuideLastCategoryIndex]
            if visibleTile <> invalid and SafeStr(visibleTile.popularCategory) <> "" then initialCategory = SafeStr(visibleTile.popularCategory)
        end if
        if initialCategory = "" then initialCategory = "sin_categoria_visible"
        if m.livePreviewActive <> true and m.livePreviewStartPending <> true and m.livePopularPreviewUserSuppressed <> true
            StartLivePreviewForFocusedCategory()
        end if
        if m.player <> invalid then UpdateLivePreviewInfo()
        nodeMs = 0
        if nodeClock <> invalid then nodeMs = Int(nodeClock.TotalMilliseconds())
        PraxiProviderLog("TV", "[Cache TV] etapa=construir_nodos | ms=" + nodeMs.ToStr() + " | categoria_inicial=" + initialCategory + " | canales=" + channels.Count().ToStr() + " | overlay=" + LiveChannelStateCount().ToStr())
        StartLiveEpgIfNeeded()
    end if
end sub
