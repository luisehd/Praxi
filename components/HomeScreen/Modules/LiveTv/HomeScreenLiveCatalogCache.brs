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

sub StartLiveCatalogCacheDecision()
    snapshot = invalid
    if m.global.GetField("publishedCatalogSnapshot") <> invalid then snapshot = m.global.publishedCatalogSnapshot
    if snapshot <> invalid and snapshot.channels <> invalid and snapshot.categories <> invalid and snapshot.channelIndexes <> invalid
        result = {
            ok: true,
            channels: snapshot.channels,
            categories: snapshot.categories,
            channelIndexes: snapshot.channelIndexes,
            generatedAtEpoch: snapshot.generatedAtEpoch,
            expiresAtEpoch: snapshot.expiresAtEpoch,
            lastCheckEpoch: snapshot.lastCheckEpoch,
            catalogSha256: snapshot.sha256,
            catalogBytes: snapshot.bytes,
            channelCount: snapshot.channels.Count(),
            categoryCount: snapshot.categories.Count(),
            origin: "memoria_global"
        }
        started = CreateObject("roTimespan")
        if started <> invalid then started.Mark()
        LiveCatalogApplyCachedResult(result, "global")
        elapsedMs = 0
        if started <> invalid then elapsedMs = Int(started.TotalMilliseconds())
        PraxiProviderLog("TV", "CACHE catálogo | origen=memoria_global | decisión=usar_snapshot | canales=" + snapshot.channels.Count().ToStr() + " | ms=" + elapsedMs.ToStr())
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
    LivePopularUpdateFinalCategoryCounts({ channelIndexes: indexes })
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
