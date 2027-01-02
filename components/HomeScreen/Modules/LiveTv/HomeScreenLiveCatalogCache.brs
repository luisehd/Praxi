' Caché persistente del catálogo popular de TV y refresco no intrusivo.
' Toda validación temporal usa PraxiTime; la duración de tareas usa roTimespan.

' Refresco global: se ejecuta desde HomeScreen, sin depender de abrir la guía TV.
sub StartLiveCatalogGlobalRefresh(reason as String)
    if m.liveCatalogGlobalProcess = true or m.liveCatalogGlobalCacheTask <> invalid or m.liveCatalogGlobalTask <> invalid or m.liveCatalogCacheWriteTask <> invalid or m.liveCatalogRefreshTask <> invalid or m.liveLocalTask <> invalid
        PraxiCacheTvLog("actualización omitida | motivo=en_curso | solicitud=" + reason)
        return
    end if
    m.liveCatalogGlobalProcess = true
    m.liveCatalogGlobalReason = reason
    PraxiCacheTvLog("actualización iniciada | motivo=" + reason)
    readTask = CreateObject("roSGNode", "LiveCatalogCacheTask")
    if readTask = invalid
        PraxiCacheTvLog("actualización fallida | etapa=leer_cache | motivo=tarea_no_disponible")
        m.liveCatalogGlobalProcess = false
        return
    end if
    readTask.action = "read"
    readTask.globalProcess = true
    readTask.schemaVersion = 2
    readTask.nowEpoch = PraxiTimeNowEpoch()
    readTask.sourcesFingerprint = LiveCatalogSourcesFingerprint()
    readTask.legacySourcesFingerprint = LiveCatalogLegacySourcesFingerprint()
    readTask.ObserveField("result", "OnLiveCatalogGlobalCacheReadResult")
    m.liveCatalogGlobalCacheTask = readTask
    readTask.control = "RUN"
end sub

sub OnLiveCatalogGlobalTimer(event as Object)
    StartLiveCatalogGlobalRefresh("programada_6h")
    PraxiCacheTvLog("próxima actualización programada | intervalo=21600s")
end sub

sub OnLiveCatalogGlobalCacheReadResult(event as Object)
    task = event.GetRoSGNode()
    if task = invalid or m.liveCatalogGlobalCacheTask = invalid then return
    if not task.isSameNode(m.liveCatalogGlobalCacheTask) then return
    m.liveCatalogGlobalCacheTask = invalid
    result = event.GetData()
    if result <> invalid and result.ok = true and result.channels <> invalid and result.channelIndexes <> invalid
        byCategory = result.channelIndexes.byCategory
        byId = result.channelIndexes.byId
        if byCategory = invalid then byCategory = {}
        if byId = invalid then byId = {}
        categories = result.categories
        if categories = invalid then categories = []
        m.liveSourceCache["popular"] = { channels: result.channels, byCategory: byCategory, byId: byId, categories: categories, fetchedAt: result.generatedAtEpoch }
        nowEpoch = PraxiTimeNowEpoch()
        generated = result.generatedAtEpoch
        expires = result.expiresAtEpoch
        if nowEpoch > 0 and generated > 0 and expires > generated and nowEpoch < expires and nowEpoch - generated >= -300
            LiveCatalogApplyCachedResult(result, "valido")
        end if
        PraxiCacheTvLog("caché anterior leída | canales=" + result.channels.Count().ToStr() + " | generatedAtEpoch=" + SafeStr(result.generatedAtEpoch))
    else
        reason = "resultado_invalido"
        if result <> invalid then reason = SafeStr(result.reason)
        PraxiCacheTvLog("lectura de caché no disponible | motivo=" + reason + " | se_intenta_actualizar=si")
    end if
    task = CreateObject("roSGNode", "LiveLocalTask")
    if task = invalid
        PraxiCacheTvLog("actualización fallida | etapa=crear_refresco | motivo=tarea_no_disponible")
        m.liveCatalogGlobalProcess = false
        return
    end if
    task.sourceKey = "popular"
    task.cancelRequested = false
    task.ObserveField("result", "OnLiveCatalogGlobalRefreshResult")
    m.liveCatalogGlobalTask = task
    task.control = "RUN"
end sub

sub OnLiveCatalogGlobalRefreshResult(event as Object)
    task = event.GetRoSGNode()
    if task = invalid or m.liveCatalogGlobalTask = invalid then return
    if not task.isSameNode(m.liveCatalogGlobalTask) then return
    result = event.GetData()
    if result <> invalid and result.partial = true then return
    m.liveCatalogGlobalTask = invalid
    if result = invalid or result.ok <> true or result.channels = invalid or result.channels.Count() = 0
        reason = "resultado_invalido"
        if result <> invalid and result.message <> invalid then reason = SafeStr(result.message)
        PraxiCacheTvLog("actualización fallida | etapa=descargar_fuentes | motivo=" + reason)
        m.liveCatalogGlobalProcess = false
        return
    end if
    successful = 0
    if result.successfulSources <> invalid then successful = result.successfulSources
    previousCount = 0
    previous = m.liveSourceCache["popular"]
    if previous <> invalid and previous.channels <> invalid then previousCount = previous.channels.Count()
    newCount = result.channels.Count()
    if successful < 3 or (previousCount > 0 and newCount * 100 < previousCount * 80)
        reason = "fuentes_insuficientes"
        if successful >= 3 then reason = "canales_menores_al_80_por_ciento"
        PraxiCacheTvLog("actualización fallida | etapa=validar_catalogo | motivo=" + reason + " | fuentesOk=" + successful.ToStr() + "/5 | canalesAnteriores=" + previousCount.ToStr() + " | canalesNuevos=" + newCount.ToStr() + " | decisión=conservar_cache")
        m.liveCatalogGlobalProcess = false
        return
    end if
    LiveCatalogApplyRefreshResult(result)
    if m.liveGuideActive = true then HideLiveEntryOverlay("cache_actualizado_global")
    PraxiCacheTvLog("actualización completada | canales=" + newCount.ToStr() + " | fuentesOk=" + successful.ToStr() + "/4")
    LiveCatalogQueueCacheWrite(result)
end sub

function LiveCatalogSourcesFingerprint() as String
    return "published:schema2"
end function

function LiveCatalogLegacySourcesFingerprint() as String
    return "schema1:b1a3a820dafb20fffde7df46908b068dc5cf521f42fdfdb6020ce78fe0ea9efd"
end function

function PraxiTimeServiceNode() as Object
    scene = m.top.getScene()
    if scene = invalid then return invalid
    return scene.FindNode("praxiTimeService")
end function

function PraxiTimeNowEpoch() as Integer
    service = PraxiTimeServiceNode()
    if service = invalid then return 0
    return service.CallFunc("GetNowEpoch")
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
    OnPraxiTimeSynchronized()
end sub

sub OnPraxiTimeSynchronized()
    nowEpoch = PraxiTimeNowEpoch()
    if m.liveCatalogPendingCache <> invalid and m.liveCatalogCacheApplied <> true
        LiveCatalogEvaluatePendingCache(false)
    else if m.liveCatalogCacheProvisional = true and nowEpoch > 0
        generated = m.liveCatalogCacheGeneratedAt
        expires = m.liveCatalogCacheExpiresAt
        if expires = invalid then expires = generated + 691200
        if expires <= generated then expires = generated + 691200
        age = nowEpoch - generated
        if nowEpoch >= expires or age < -300
            PraxiProviderLog("TV", "CACHE catálogo provisional revalidado | validez=desconocida_sin_hora_internet | resultado=" + Tern(nowEpoch >= expires, "vencido", "timestamp_futuro") + " | canales=conservados_durante_actualizacion")
        else
            if age < 0 then age = 0
            PraxiProviderLog("TV", "CACHE catálogo provisional revalidado | validez=vigente | edadSeg=" + age.ToStr())
        end if
        m.liveCatalogCacheProvisional = false
    end if
    if m.liveCatalogPendingWrite <> invalid then LiveCatalogTryWrite()
    if m.liveGuideActive = true
        StartLiveEpgIfNeeded()
        if m.player <> invalid then UpdateLivePreviewInfo()
    end if
end sub

sub StartLiveCatalogCacheDecision()
    if m.liveCatalogGlobalProcess = true
        if m.liveLocalLoaded = true then HideLiveEntryOverlay("cache_en_memoria")
        return
    end if
    if m.liveCatalogRefreshTask <> invalid and m.liveLocalLoaded = true
        HideLiveEntryOverlay("cache_en_memoria")
        PraxiProviderLog("TV", "CACHE catálogo | origen=memoria | decisión=usar | refresco=ya_en_curso | canales=" + m.allPortalLiveChannels.Count().ToStr())
        return
    end if
    if m.liveLocalLoaded = true and m.liveSourceCache <> invalid and m.liveSourceCache.DoesExist("popular")
        HideLiveEntryOverlay("cache_en_memoria")
        memoryEntry = m.liveSourceCache["popular"]
        memoryAge = PraxiTimeNowEpoch() - Int(memoryEntry.fetchedAt)
        m.liveCatalogCacheGeneratedAt = Int(memoryEntry.fetchedAt)
        m.liveCatalogCacheExpiresAt = Int(memoryEntry.fetchedAt) + 691200
        if memoryAge < 0 then memoryAge = 0
        PraxiProviderLog("TV", "CACHE catálogo | origen=memoria | decisión=usar_y_actualizar | validez=valido | edadSeg=" + memoryAge.ToStr() + " | canales=" + m.allPortalLiveChannels.Count().ToStr())
        m.liveCatalogCacheApplied = true
        m.liveCatalogCacheMode = true
        return
    end if
    if PraxiTimeNowEpoch() <= 0 and m.liveSourceCache <> invalid and m.liveSourceCache.DoesExist("popular")
        entry = m.liveSourceCache["popular"]
        if entry <> invalid and entry.channels <> invalid and entry.byCategory <> invalid
            m.liveCatalogPendingCache = {
                ok: true, channels: entry.channels, categories: entry.categories,
                channelIndexes: { byCategory: entry.byCategory, byId: entry.byId },
                generatedAtEpoch: entry.fetchedAt, expiresAtEpoch: Int(entry.fetchedAt) + 691200, channelCount: entry.channels.Count(),
                categoryCount: 0, bytes: 0, readMs: 0, parseMs: 0
            }
            if entry.categories <> invalid then m.liveCatalogPendingCache.categoryCount = entry.categories.Count()
            if m.liveCatalogCacheDecisionTimer = invalid
                m.liveCatalogCacheDecisionTimer = m.top.CreateChild("Timer")
                m.liveCatalogCacheDecisionTimer.duration = 3.0
                m.liveCatalogCacheDecisionTimer.repeat = false
                m.liveCatalogCacheDecisionTimer.ObserveField("fire", "OnLiveCatalogCacheDecisionTimeout")
            end if
            m.liveCatalogCacheDecisionTimer.control = "stop"
            m.liveCatalogCacheDecisionTimer.control = "start"
            return
        end if
    end if
    if m.liveCatalogCacheTask <> invalid then return
    task = CreateObject("roSGNode", "LiveCatalogCacheTask")
    if task = invalid
        PraxiProviderLog("TV", "CACHE catálogo | lectura=no_disponible | decisión=procesar_desde_cero")
        if m.liveGuideActive = true then StartLiveCatalogLocalFallbackIfNeeded()
        return
    end if
    task.action = "read"
    task.globalProcess = true
    task.schemaVersion = 2
    task.nowEpoch = PraxiTimeNowEpoch()
    task.sourcesFingerprint = LiveCatalogSourcesFingerprint()
    task.legacySourcesFingerprint = LiveCatalogLegacySourcesFingerprint()
    task.ObserveField("result", "OnLiveCatalogCacheReadResult")
    m.liveCatalogCacheTask = task
    task.control = "RUN"
end sub

sub OnLiveCatalogCacheReadResult(event as Object)
    task = event.GetRoSGNode()
    if task = invalid or m.liveCatalogCacheTask = invalid then return
    if not task.isSameNode(m.liveCatalogCacheTask) then return
    m.liveCatalogCacheTask = invalid
    result = event.GetData()
    if result = invalid or result.ok <> true
        reason = "resultado_invalido"
        if result <> invalid then reason = SafeStr(result.reason)
        bytes = 0 : readMs = 0 : parseMs = 0
        tokenDetail = ""
        if result <> invalid
            if result.bytes <> invalid then bytes = result.bytes
            if result.readMs <> invalid then readMs = result.readMs
            if result.parseMs <> invalid then parseMs = result.parseMs
            if result.tipoEsperado <> invalid then tokenDetail = " | tipoEsperado=" + SafeStr(result.tipoEsperado)
            if result.tipoTokenLeido <> invalid then tokenDetail = tokenDetail + " | tipoTokenLeido=" + SafeStr(result.tipoTokenLeido)
            if result.tipoLeido <> invalid then tokenDetail = tokenDetail + " | tipoLeido=" + SafeStr(result.tipoLeido)
            if result.tokenLeido <> invalid then tokenDetail = tokenDetail + " | tokenLeido=" + SafeStr(result.tokenLeido)
            if result.stage <> invalid then tokenDetail = " | etapa=" + SafeStr(result.stage) + tokenDetail
            if result.campo <> invalid then tokenDetail = tokenDetail + " | campo=" + SafeStr(result.campo)
            if result.indiceCanal <> invalid then tokenDetail = tokenDetail + " | indiceCanal=" + SafeStr(result.indiceCanal)
            if result.indiceCategoria <> invalid then tokenDetail = tokenDetail + " | indiceCategoria=" + SafeStr(result.indiceCategoria)
            if result.detalle <> invalid then tokenDetail = tokenDetail + " | detalle=" + SafeStr(result.detalle)
            if result.clavesCanalDto <> invalid then tokenDetail = tokenDetail + " | clavesCanalDto=" + SafeStr(result.clavesCanalDto)
            if result.clavesCanalJson <> invalid then tokenDetail = tokenDetail + " | clavesCanalJson=" + SafeStr(result.clavesCanalJson)
            if result.clavesOpcionDto <> invalid then tokenDetail = tokenDetail + " | clavesOpcionDto=" + SafeStr(result.clavesOpcionDto)
            if result.clavesOpcionJson <> invalid then tokenDetail = tokenDetail + " | clavesOpcionJson=" + SafeStr(result.clavesOpcionJson)
            if result.esperado <> invalid then tokenDetail = tokenDetail + " | esperado=" + SafeStr(result.esperado)
        end if
        PraxiProviderLog("TV", "CACHE catálogo | existe=" + Tern(result <> invalid and result.exists = true, "si", "no") + " | decisión=procesar_desde_cero | motivo=" + reason + tokenDetail + " | bytes=" + bytes.ToStr() + " | lecturaMs=" + readMs.ToStr() + " | parseoMs=" + parseMs.ToStr())
        if m.liveGuideActive = true then StartLiveCatalogLocalFallbackIfNeeded()
        return
    end if
    m.liveCatalogPendingCache = result
    nowEpoch = PraxiTimeNowEpoch()
    if nowEpoch <= 0
        if m.liveCatalogCacheDecisionTimer = invalid
            m.liveCatalogCacheDecisionTimer = m.top.CreateChild("Timer")
            m.liveCatalogCacheDecisionTimer.duration = 3.0
            m.liveCatalogCacheDecisionTimer.repeat = false
            m.liveCatalogCacheDecisionTimer.ObserveField("fire", "OnLiveCatalogCacheDecisionTimeout")
        end if
        m.liveCatalogCacheDecisionTimer.control = "stop"
        m.liveCatalogCacheDecisionTimer.control = "start"
        return
    end if
    LiveCatalogEvaluatePendingCache(false)
end sub

sub OnLiveCatalogCacheDecisionTimeout(event as Object)
    LiveCatalogEvaluatePendingCache(true)
end sub

sub LiveCatalogEvaluatePendingCache(forceProvisional as Boolean)
    result = m.liveCatalogPendingCache
    if result = invalid then return
    nowEpoch = PraxiTimeNowEpoch()
    if nowEpoch <= 0 and forceProvisional <> true then return
    if m.liveCatalogCacheDecisionTimer <> invalid then m.liveCatalogCacheDecisionTimer.control = "stop"
    m.liveCatalogPendingCache = invalid
    if nowEpoch <= 0
        if m.global.publishedCatalogCacheValid = false
            m.liveCatalogExpiredFallback = invalid
            if m.liveGuideActive = true then StartLiveCatalogLocalFallbackIfNeeded()
            return
        end if
        m.liveCatalogExpiredFallback = invalid
        m.liveCatalogCacheProvisional = true
        m.liveCatalogCacheGeneratedAt = result.generatedAtEpoch
        m.liveCatalogCacheExpiresAt = result.expiresAtEpoch
        LiveCatalogApplyCachedResult(result, "provisional")
        PraxiProviderLog("TV", "CACHE catálogo | origen=" + SafeStr(result.origin) + " | validez=desconocida_sin_hora_internet | decisión=usar_provisional_y_actualizar | bytes=" + SafeStr(result.bytes) + " | lecturaMs=" + SafeStr(result.readMs) + " | parseoMs=" + SafeStr(result.parseMs))
            return
    end if
    generated = result.generatedAtEpoch
    expires = result.expiresAtEpoch
    age = nowEpoch - generated
    if generated <= 0 or expires <= generated or age < -300
        PraxiProviderLog("TV", "CACHE catálogo | decisión=procesar_desde_cero | motivo=timestamp_futuro_o_invalido")
        if m.liveGuideActive = true then StartLiveCatalogLocalFallbackIfNeeded()
        return
    end if
    if age < 0 then age = 0
    if nowEpoch >= expires
        m.liveCatalogExpiredFallback = result
        PraxiProviderLog("TV", "CACHE catálogo | decisión=procesar_desde_cero | validez=vencido | edadSeg=" + age.ToStr() + " | canales=" + SafeStr(result.channelCount) + " | categorias=" + SafeStr(result.categoryCount))
        if m.liveGuideActive = true then StartLiveCatalogLocalFallbackIfNeeded()
        return
    end if
    m.liveCatalogCacheProvisional = false
    m.liveCatalogCacheGeneratedAt = generated
    m.liveCatalogCacheExpiresAt = expires
    LiveCatalogApplyCachedResult(result, "valido")
    PraxiProviderLog("TV", "CACHE catálogo | decisión=usar_y_actualizar | origen=" + SafeStr(result.origin) + " | validez=valido | edadSeg=" + age.ToStr() + " | bytes=" + SafeStr(result.bytes) + " | lecturaMs=" + SafeStr(result.readMs) + " | parseoMs=" + SafeStr(result.parseMs) + " | canales=" + SafeStr(result.channelCount) + " | categorias=" + SafeStr(result.categoryCount))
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

sub StartLiveCatalogLocalFallbackIfNeeded()
    if m.liveCatalogLocalFallbackPending = true then return
    if m.liveLocalTask <> invalid then return
    catalogState = "fallido"
    if m.global.GetField("publishedCatalogState") <> invalid then catalogState = SafeStr(m.global.publishedCatalogState)
    if catalogState = "cargando" and m.global.publishedCatalogCacheValid <> true
        m.liveCatalogLocalFallbackPending = true
        PraxiProviderLog("TV", "CACHE catálogo | respaldo_local=esperando_descarga_publicada | estado=" + catalogState)
        return
    end if
    m.liveCatalogLocalFallbackPending = false
    StartLiveLocalTask("popular")
end sub

sub OnPublishedCatalogRefreshActiveChanged(event as Object)
    if event.GetData() = true then return
    OnPublishedCatalogStateChanged(event)
end sub

sub OnPublishedCatalogStateChanged(event as Object)
    catalogState = "fallido"
    if m.global.GetField("publishedCatalogState") <> invalid then catalogState = SafeStr(m.global.publishedCatalogState)
    if catalogState = "cargando" then return
    if m.liveCatalogLocalFallbackPending <> true or m.liveGuideActive <> true then return
    m.liveCatalogLocalFallbackPending = false
    PraxiProviderLog("TV", "CACHE catálogo | respaldo_local=revalidar_cache_tras_refresco | estado=" + catalogState)
    StartLiveCatalogCacheDecision()
end sub

sub StartLiveCatalogRefreshIfAllowed()
    if m.liveCatalogCacheApplied <> true then return
    if m.liveCatalogRefreshTask <> invalid then return
    if m.liveCatalogRetryClock <> invalid
        if m.liveCatalogRetryClock.TotalMilliseconds() < 600000
            PraxiProviderLog("TV", "CACHE catálogo | refresco=omitido | motivo=espera_minima_10m")
            return
        end if
    end if
    task = CreateObject("roSGNode", "LiveLocalTask")
    if task = invalid
        PraxiProviderLog("TV", "CACHE catálogo | refresco=no_iniciado | motivo=LiveLocalTask_no_disponible")
        return
    end if
    task.sourceKey = "popular"
    task.cancelRequested = false
    task.ObserveField("result", "OnLiveCatalogRefreshResult")
    m.liveCatalogRefreshClock = CreateObject("roTimespan")
    m.liveCatalogRefreshClock.Mark()
    m.liveCatalogRefreshTask = task
    PraxiProviderLog("TV", "CACHE catálogo | refresco=iniciado | canalesCache=" + m.allPortalLiveChannels.Count().ToStr() + " | parciales=descartados")
    task.control = "RUN"
end sub

sub OnLiveCatalogRefreshResult(event as Object)
    task = event.GetRoSGNode()
    if task = invalid or m.liveCatalogRefreshTask = invalid then return
    if not task.isSameNode(m.liveCatalogRefreshTask) then return
    result = event.GetData()
    if result <> invalid and result.partial = true then return
    m.liveCatalogRefreshTask = invalid
    if result = invalid or result.ok <> true or result.channels = invalid or result.channels.Count() = 0
        m.liveCatalogRetryClock = CreateObject("roTimespan")
        m.liveCatalogRetryClock.Mark()
        PraxiProviderLog("TV", "CACHE catálogo | refresco=fallido | decisión=conservar_cache_y_timestamp | espera=600s")
        return
    end if
    previousCount = 0
    previous = m.liveSourceCache["popular"]
    if previous <> invalid and previous.channels <> invalid then previousCount = previous.channels.Count()
    newCount = result.channels.Count()
    successful = 0
    if result.successfulSources <> invalid then successful = result.successfulSources
    if successful < 4 or previousCount <= 0 or newCount * 100 < previousCount * 80
        m.liveCatalogRetryClock = CreateObject("roTimespan")
        m.liveCatalogRetryClock.Mark()
        reason = "fuentes_insuficientes"
        if successful >= 3 then reason = "canales_menores_al_80_por_ciento"
        PraxiProviderLog("TV", "CACHE catálogo | refresco=degradado | motivo=" + reason + " | fuentesOk=" + successful.ToStr() + "/5 | canalesAnteriores=" + previousCount.ToStr() + " | canalesNuevos=" + newCount.ToStr() + " | decisión=conservar_catalogo_y_timestamp")
        return
    end if
    LiveCatalogApplyRefreshResult(result)
    LiveCatalogQueueCacheWrite(result)
end sub

sub LiveCatalogApplyRefreshResult(result as Object)
    LiveGuideStoreSource("popular", result)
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
    m.livePopularChannelPositions = {}
    m.livePopularCategoryPositions = {}
    m.livePopularEditorialPositions = {}
    m.livePopularLastDeltaSequence = 0
    m.liveLocalLoaded = true
    m.livePopularTotalChannels = m.allPortalLiveChannels.Count()
    m.liveCatalogMeta = { lastUpdateEpoch: PraxiTimeNowEpoch(), hash: "", count: m.livePopularTotalChannels, bytes: 0 }
    LivePopularUpdateFinalCategoryCounts(result)
    if m.liveGuideActive = true
        if m.region = "liveList"
            m.livePopularListRefreshPending = true
        else if m.region = "guide"
            if m.livePreviewActive = true
                LivePreviewApplyCatalogDelta()
            else if m.livePreviewStartPending <> true and m.livePopularPreviewUserSuppressed <> true and m.liveGuideSelectedIndex < 9
                StartLivePreviewForFocusedCategory()
            end if
            if m.player <> invalid then UpdateLivePreviewInfo()
            StartLiveEpgIfNeeded()
        end if
    end if
    previewState = "sin_reinicio"
    if m.livePreviewActive = true
        categoryId = SafeStr(m.livePreviewCategoryId)
        channels = m.liveChannelsByCategory[categoryId]
        found = false
        if channels <> invalid
            for each channel in channels
                if LiveProbeKeyOf(channel) = SafeStr(m.livePreviewChannelKey) then found = true
            end for
        end if
        if not found then previewState = "canal_anterior_ausente_reproduccion_conservada"
    end if
    PraxiProviderLog("TV", "CACHE catálogo | refresco=aplicado | canales=" + m.livePopularTotalChannels.ToStr() + " | preview=" + previewState + " | foco=identidad_conservada")
end sub

sub LiveCatalogQueueCacheWrite(result as Object)
    if result = invalid or result.channels = invalid or result.categories = invalid then return
    successful = 0
    if result.successfulSources <> invalid then successful = result.successfulSources
    if successful < 3
        PraxiProviderLog("TV", "CACHE catálogo | escritura=omitida | motivo=menos_de_3_fuentes_correctas | fuentesOk=" + successful.ToStr() + "/4")
        return
    end if
    diagnostics = result.sourceDiagnostics
    hasS1 = false : hasS2 = false : validatedSources = 0
    if diagnostics <> invalid
        for each sourceDiag in diagnostics
            if sourceDiag <> invalid and SafeStr(sourceDiag.downloadStatus) = "OK" and sourceDiag.m3uValid = true
                sourceCode = SafeStr(sourceDiag.code)
                if sourceCode = "S1" then hasS1 = true
                if sourceCode = "S2" then hasS2 = true
                if sourceCode = "S1" or sourceCode = "S2" or sourceCode = "S3" or sourceCode = "S5" then validatedSources = validatedSources + 1
            end if
        end for
    end if
    if not hasS1 or not hasS2 or validatedSources < 3
        PraxiProviderLog("TV", "CACHE catálogo | escritura=omitida | motivo=fuentes_base_no_disponibles | S1=" + Tern(hasS1, "si", "no") + " | S2=" + Tern(hasS2, "si", "no") + " | fuentesOk=" + validatedSources.ToStr() + "/4")
        return
    end if
    previousCount = 0
    if m.liveCatalogMeta <> invalid then previousCount = Int(m.liveCatalogMeta.count)
    if m.liveCatalogCacheApplied = true and previousCount > 0 and result.channels.Count() * 100 < previousCount * 90
        PraxiProviderLog("TV", "CACHE catálogo | escritura=omitida | motivo=caida_mayor_al_10_por_ciento | canalesAnteriores=" + previousCount.ToStr() + " | canalesNuevos=" + result.channels.Count().ToStr())
        return
    end if
    m.liveCatalogPendingWrite = { channels: result.channels, categories: result.categories }
    m.liveCatalogWriteCompletionClock = CreateObject("roTimespan")
    m.liveCatalogWriteCompletionClock.Mark()
    LiveCatalogTryWrite()
end sub

sub LiveCatalogTryWrite()
    if m.liveCatalogPendingWrite = invalid or m.liveCatalogCacheWriteTask <> invalid then return
    nowEpoch = PraxiTimeNowEpoch()
    if nowEpoch <= 0
        PraxiProviderLog("TV", "CACHE catálogo | escritura=pendiente | motivo=sin_hora_internet_fiable")
        return
    end if
    elapsedSeconds = 0
    if m.liveCatalogWriteCompletionClock <> invalid
        elapsedSeconds = Int(m.liveCatalogWriteCompletionClock.TotalMilliseconds() / 1000)
    end if
    generated = nowEpoch - elapsedSeconds
    if generated <= 0 then return
    if m.liveSourceCache <> invalid and m.liveSourceCache.DoesExist("popular")
        m.liveSourceCache["popular"].fetchedAt = generated
    end if
    m.liveCatalogCacheGeneratedAt = generated
    task = CreateObject("roSGNode", "LiveCatalogCacheTask")
    if task = invalid
        PraxiCacheTvLog("escritura=fallida | etapa=crear_tarea | motivo=tarea_no_disponible | cache_anterior=no_modificada")
        if m.liveCatalogGlobalProcess = true then m.liveCatalogGlobalProcess = false
        return
    end if
    task.action = "write"
    task.schemaVersion = 2
    task.nowEpoch = nowEpoch
    task.sourcesFingerprint = LiveCatalogSourcesFingerprint()
    task.generatedAtEpoch = generated
    task.generatedAtCdmx = PraxiTimeCdmxIso(generated)
    task.catalogSha256 = ""
    task.catalogBytes = 0
    task.lastCheckEpoch = 0
    task.catalog = m.liveCatalogPendingWrite
    task.globalProcess = true
    task.ObserveField("stage", "OnLiveCatalogCacheWriteStage")
    task.ObserveField("result", "OnLiveCatalogCacheWriteResult")
    m.liveCatalogCacheWriteTask = task
    m.liveCatalogWriteLastStage = "iniciada"
    m.liveCatalogWriteTimedOut = false
    m.liveCatalogWriteClock = CreateObject("roTimespan")
    m.liveCatalogWriteClock.Mark()
    if m.liveCatalogWriteWatchdogTimer = invalid
        m.liveCatalogWriteWatchdogTimer = m.top.CreateChild("Timer")
        if m.liveCatalogWriteWatchdogTimer <> invalid
            m.liveCatalogWriteWatchdogTimer.duration = 30.0
            m.liveCatalogWriteWatchdogTimer.repeat = false
            m.liveCatalogWriteWatchdogTimer.ObserveField("fire", "OnLiveCatalogCacheWriteWatchdog")
        end if
    end if
    if m.liveCatalogWriteWatchdogTimer <> invalid
        m.liveCatalogWriteWatchdogTimer.control = "stop"
        m.liveCatalogWriteWatchdogTimer.control = "start"
    else
        PraxiProviderLog("TV", "CACHE catálogo | escritura=vigilancia_no_disponible")
    end if
    task.control = "RUN"
end sub

sub OnLiveCatalogCacheWriteStage(event as Object)
    task = event.GetRoSGNode()
    if task = invalid or m.liveCatalogCacheWriteTask = invalid then return
    if not task.isSameNode(m.liveCatalogCacheWriteTask) then return
    m.liveCatalogWriteLastStage = SafeStr(event.GetData())
end sub

sub OnLiveCatalogCacheWriteWatchdog(event as Object)
    if m.liveCatalogCacheWriteTask = invalid or m.liveCatalogWriteTimedOut = true then return
    elapsedMs = 0
    if m.liveCatalogWriteClock <> invalid then elapsedMs = Int(m.liveCatalogWriteClock.TotalMilliseconds())
    lastStage = SafeStr(m.liveCatalogWriteLastStage)
    if lastStage = "" then lastStage = "sin_etapa"
    m.liveCatalogWriteTimedOut = true
    PraxiCacheTvLog("escritura=sin_respuesta | ultimaEtapa=" + lastStage + " | msTranscurridos=" + elapsedMs.ToStr())
end sub

sub OnLiveCatalogCacheWriteResult(event as Object)
    task = event.GetRoSGNode()
    if task = invalid or m.liveCatalogCacheWriteTask = invalid then return
    if not task.isSameNode(m.liveCatalogCacheWriteTask) then return
    result = event.GetData()
    if m.liveCatalogWriteWatchdogTimer <> invalid then m.liveCatalogWriteWatchdogTimer.control = "stop"
    elapsedMs = 0
    if m.liveCatalogWriteClock <> invalid then elapsedMs = Int(m.liveCatalogWriteClock.TotalMilliseconds())
    wasLate = (m.liveCatalogWriteTimedOut = true)
    m.liveCatalogCacheWriteTask = invalid
    if wasLate
        lateOutcome = "fallida"
        if result <> invalid and result.ok = true then lateOutcome = "ok"
        PraxiCacheTvLog("persistencia tardía confirmada | resultado=" + lateOutcome + " | msTotal=" + elapsedMs.ToStr())
    end if
    m.liveCatalogWriteClock = invalid
    m.liveCatalogWriteTimedOut = false
    if result <> invalid and result.ok = true
        generatedCdmx = SafeStr(result.generatedAtCdmx)
        expiresCdmx = PraxiTimeCdmxIso(Int(result.expiresAtEpoch))
        writeMs = 0
        if result.ms <> invalid then writeMs = Int(result.ms)
        epochJsonDetail = ""
        if result.generatedAtJsonKey <> invalid and result.generatedAtJsonToken <> invalid
            epochJsonDetail = " | epochJsonKey=" + SafeStr(result.generatedAtJsonKey) + " | generatedAtToken=" + SafeStr(result.generatedAtJsonToken)
        end if
        if result.expiresAtJsonKey <> invalid and result.expiresAtJsonToken <> invalid
            epochJsonDetail = epochJsonDetail + " | expiresAtJsonKey=" + SafeStr(result.expiresAtJsonKey) + " | expiresAtToken=" + SafeStr(result.expiresAtJsonToken)
        end if
        PraxiCacheTvLog("persistencia local completada | Cache=" + SafeStr(result.cacheFinal) + " | Nuevo=" + SafeStr(result.nuevoFinal) + " | bytes=" + SafeStr(result.bytes) + " | canales=" + SafeStr(result.channels) + " | categorias=" + SafeStr(result.categories) + epochJsonDetail + " | generadoCDMX=" + generatedCdmx + " | venceCDMX=" + expiresCdmx + " | ms=" + writeMs.ToStr())
        m.liveCatalogPendingWrite = invalid
        m.liveCatalogWriteCompletionClock = invalid
        if m.liveCatalogGlobalProcess = true then m.liveCatalogGlobalProcess = false
    else
        stage = "desconocida" : reason = "resultado_invalido" : cacheAnterior = "ausente" : detail = ""
        if result <> invalid
            if result.stage <> invalid then stage = SafeStr(result.stage)
            if result.reason <> invalid then reason = SafeStr(result.reason)
            if result.cacheAnterior <> invalid then cacheAnterior = SafeStr(result.cacheAnterior)
            if result.campo = "sourcesFingerprint"
                detail = " | coincide=no"
            else if result.campo <> invalid and SafeStr(result.campo) <> ""
                detail = " | campo=" + SafeStr(result.campo)
                if result.esperado <> invalid and SafeStr(result.esperado) <> "" then detail = detail + " | esperado=" + SafeStr(result.esperado)
                if result.leido <> invalid and SafeStr(result.leido) <> "" then detail = detail + " | leido=" + SafeStr(result.leido)
            end if
            if result.indiceCanal <> invalid then detail = detail + " | indiceCanal=" + SafeStr(result.indiceCanal)
            if result.detalle <> invalid and SafeStr(result.detalle) <> "" then detail = detail + " | detalle=" + SafeStr(result.detalle)
            if result.tipoEsperado <> invalid and SafeStr(result.tipoEsperado) <> "" then detail = detail + " | tipoEsperado=" + SafeStr(result.tipoEsperado)
            if result.tipoLeido <> invalid and SafeStr(result.tipoLeido) <> "" then detail = detail + " | tipoLeido=" + SafeStr(result.tipoLeido)
            if result.tipoTokenLeido <> invalid and SafeStr(result.tipoTokenLeido) <> "" then detail = detail + " | tipoTokenLeido=" + SafeStr(result.tipoTokenLeido)
            if result.tipoDto <> invalid and SafeStr(result.tipoDto) <> "" then detail = detail + " | tipoDto=" + SafeStr(result.tipoDto)
            if result.tipoJson <> invalid and SafeStr(result.tipoJson) <> "" then detail = detail + " | tipoJson=" + SafeStr(result.tipoJson)
            if result.canalesDto <> invalid then detail = detail + " | canalesDto=" + SafeStr(result.canalesDto)
            if result.canalesJson <> invalid then detail = detail + " | canalesJson=" + SafeStr(result.canalesJson)
            if result.opcionesDto <> invalid then detail = detail + " | opcionesDto=" + SafeStr(result.opcionesDto)
            if result.opcionesJson <> invalid then detail = detail + " | opcionesJson=" + SafeStr(result.opcionesJson)
            if result.categoriasDto <> invalid then detail = detail + " | categoriasDto=" + SafeStr(result.categoriasDto)
            if result.categoriasJson <> invalid then detail = detail + " | categoriasJson=" + SafeStr(result.categoriasJson)
            if result.clavesCanalDto <> invalid then detail = detail + " | clavesCanalDto=" + SafeStr(result.clavesCanalDto)
            if result.clavesCanalJson <> invalid then detail = detail + " | clavesCanalJson=" + SafeStr(result.clavesCanalJson)
            if result.clavesOpcionDto <> invalid then detail = detail + " | clavesOpcionDto=" + SafeStr(result.clavesOpcionDto)
            if result.clavesOpcionJson <> invalid then detail = detail + " | clavesOpcionJson=" + SafeStr(result.clavesOpcionJson)
            if result.tokenLeido <> invalid then detail = detail + " | tokenLeido=" + SafeStr(result.tokenLeido)
            if result.clavesPrimerNivel <> invalid then detail = detail + " | clavesPrimerNivel=" + SafeStr(result.clavesPrimerNivel)
            if result.tipo <> invalid then detail = detail + " | tipo=" + SafeStr(result.tipo) + " | ruta=" + SafeStr(result.ruta)
            if result.canales <> invalid then detail = detail + " | canales=" + SafeStr(result.canales)
            if result.categorias <> invalid then detail = detail + " | categorias=" + SafeStr(result.categorias)
            if result.opciones <> invalid then detail = detail + " | opciones=" + SafeStr(result.opciones)
            if result.bytesJson <> invalid then detail = detail + " | bytesJson=" + SafeStr(result.bytesJson)
            if result.bytesEsperados <> invalid then detail = detail + " | bytesEsperados=" + SafeStr(result.bytesEsperados)
            if result.bytesArchivo <> invalid then detail = detail + " | bytesArchivo=" + SafeStr(result.bytesArchivo)
            if result.bytesLeidos <> invalid then detail = detail + " | bytesLeidos=" + SafeStr(result.bytesLeidos)
            if result.resultado <> invalid then detail = detail + " | resultado=" + SafeStr(result.resultado)
        end if
        PraxiCacheTvLog("detalle de persistencia | etapa=" + stage + " | motivo=" + reason + detail + " | cache_anterior=" + cacheAnterior)
        if m.liveCatalogGlobalProcess = true then m.liveCatalogGlobalProcess = false
    end if
end sub
