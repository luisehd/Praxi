sub init()
    ' Praxi funciona en local: solo existe la pantalla de selección de perfil al inicio.
    m.profileScreen = m.top.FindNode("profileScreen")
    if m.profileScreen = invalid
        PraxiLogWrite("[Praxi] Falta la pantalla de selección de perfil")
        m.startupReady = false
        return
    end if

    if m.global.GetField("publishedCatalogRefreshActive") = invalid then m.global.AddField("publishedCatalogRefreshActive", "boolean", true)
    if m.global.GetField("liveLocalFallbackActive") = invalid then m.global.AddField("liveLocalFallbackActive", "boolean", true)
    if m.global.GetField("publishedCatalogCacheValid") = invalid then m.global.AddField("publishedCatalogCacheValid", "boolean", true)
    if m.global.GetField("publishedCatalogState") = invalid then m.global.AddField("publishedCatalogState", "string", true)
    if m.global.GetField("publishedCatalogSnapshot") = invalid then m.global.AddField("publishedCatalogSnapshot", "assocarray", true)
    if m.global.GetField("publishedCatalogEmergencySnapshot") = invalid then m.global.AddField("publishedCatalogEmergencySnapshot", "assocarray", true)
    if m.global.GetField("publishedCatalogRefreshRequest") = invalid then m.global.AddField("publishedCatalogRefreshRequest", "assocarray", true)
    if m.global.GetField("publishedCatalogCacheValidity") = invalid then m.global.AddField("publishedCatalogCacheValidity", "string", true)
    if m.global.GetField("publishedCatalogRefreshing") = invalid then m.global.AddField("publishedCatalogRefreshing", "boolean", true)
    if m.global.GetField("publishedCatalogPersisting") = invalid then m.global.AddField("publishedCatalogPersisting", "boolean", true)
    if m.global.GetField("publishedCatalogLastCheckEpoch") = invalid then m.global.AddField("publishedCatalogLastCheckEpoch", "integer", true)
    if m.global.GetField("publishedCatalogNextRefreshEpoch") = invalid then m.global.AddField("publishedCatalogNextRefreshEpoch", "integer", true)
    if m.global.GetField("publishedCatalogOrigin") = invalid then m.global.AddField("publishedCatalogOrigin", "string", true)
    if m.global.GetField("publishedCatalogGeneratedAtEpoch") = invalid then m.global.AddField("publishedCatalogGeneratedAtEpoch", "integer", true)
    if m.global.GetField("publishedCatalogSha256") = invalid then m.global.AddField("publishedCatalogSha256", "string", true)
    m.global.ObserveField("publishedCatalogRefreshRequest", "OnPublishedCatalogRefreshRequest")
    m.global.publishedCatalogRefreshActive = false
    m.global.publishedCatalogRefreshing = false
    m.global.publishedCatalogPersisting = false
    m.global.publishedCatalogCacheValid = false
    m.global.publishedCatalogCacheValidity = "desconocido"
    m.global.publishedCatalogState = "sin_iniciar"
    m.global.publishedCatalogLastCheckEpoch = 0
    m.global.publishedCatalogNextRefreshEpoch = 0
    m.global.liveLocalFallbackActive = false
    m.startupReady = true
    m.startupStarted = false
    m.publishedCatalogCacheReadTask = invalid
    m.publishedCatalogTask = invalid
    m.publishedCatalogWriteTask = invalid
    m.publishedCatalogPendingMeta = invalid
    m.publishedCatalogCacheValid = false
    m.publishedCatalogLocalTask = invalid
    m.publishedCatalogRefreshQueued = false
    m.publishedCatalogPendingSnapshot = invalid
    m.publishedCatalogLastCheckEpoch = 0
    m.publishedCatalogNextRefreshEpoch = 0
    m.publishedCatalogPreviousCount = 0
    m.publishedCatalogPreviousHash = ""
    m.publishedCatalogPreviousGeneratedAt = 0
    m.publishedCatalogLastCheckEpoch = 0
    m.publishedCatalogStartupReady = false
    m.publishedCatalogState = "sin_iniciar"
    m.publishedCatalogRefreshTimer = m.top.FindNode("publishedCatalogRefreshTimer")
    m.publishedCatalogLoading = m.top.FindNode("publishedCatalogLoading")
    if m.publishedCatalogRefreshTimer <> invalid then m.publishedCatalogRefreshTimer.ObserveField("fire", "OnPublishedCatalogRefreshTimer")
    if m.publishedCatalogLoading <> invalid then m.publishedCatalogLoading.visible = false
    m.homeScreen = invalid
    m.introScreen = invalid
    m.debugScreen = invalid
    m.settingsScreen = invalid
    m.profileChosen = false
    m.profileFade = m.top.FindNode("profileFadeIn")
    m.invYouTubeScreen = m.top.FindNode("invYouTubeScreen")
    if m.invYouTubeScreen <> invalid then m.invYouTubeScreen.ObserveField("action", "OnYouTubeScreenAction")

    m.profileScreen.ObserveField("choice", "OnProfileChosen")
    m.profileScreen.ObserveField("action", "OnProfileAction")
    m.profileScreen.ObserveField("visible", "OnScreenVisibleChanged")
    m.skipScreenVeil = false
    m.top.ObserveField("showDebug", "OnShowDebug")
    m.top.ObserveField("showSettings", "OnShowSettings")
end sub

' Se invoca desde Main() después de screen.show(), cuando la escena ya está
' conectada al árbol de foco de roSGScreen.
sub StartApp()
    if m.startupReady <> true or m.startupStarted = true then return
    m.startupStarted = true
    StartPublishedCatalogStartup()
end sub

function MainSceneTern(condition as Boolean, trueValue as String, falseValue as String) as String
    if condition then return trueValue
    return falseValue
end function

sub StartPublishedCatalogStartup()
    PraxiCacheTvLog("inicio | comprobando caché global | vigencia=691200s | refresco=21600s | cacheValido=desconocido")
    service = m.top.FindNode("praxiTimeService")
    if service <> invalid then service.CallFunc("SyncIfStale")
    if m.publishedCatalogRefreshTimer <> invalid then m.publishedCatalogRefreshTimer.control = "start"
    SetPublishedCatalogState("leyendo_cache")
    StartPublishedCatalogCacheRead()
    CompletePublishedCatalogStartup()
end sub

sub SetPublishedCatalogState(state as String)
    m.publishedCatalogState = state
    m.global.publishedCatalogState = state
    validity = SafeStr(m.global.publishedCatalogCacheValidity)
    if validity = "" then validity = "desconocido"
    PraxiCacheTvLog("estado catálogo=" + state + " | cacheValido=" + validity)
end sub

function MainSceneNowEpoch() as Integer
    service = m.top.FindNode("praxiTimeService")
    if service <> invalid
        epoch = service.CallFunc("GetNowEpoch")
        if epoch <> invalid and epoch > 0 then return Int(epoch)
    end if
    dateTime = CreateObject("roDateTime")
    if dateTime = invalid then return 0
    return Int(dateTime.AsSeconds())
end function

sub StartPublishedCatalogCacheRead()
    if m.publishedCatalogCacheReadTask <> invalid
        m.publishedCatalogRefreshQueued = true
        PraxiCacheTvLog("solicitud_coalescida | operación=lectura_cache")
        return
    end if
    SetPublishedCatalogState("leyendo_cache")
    task = CreateObject("roSGNode", "LiveCatalogCacheTask")
    if task = invalid
        m.global.publishedCatalogCacheValid = false
        m.global.publishedCatalogCacheValidity = "no"
        PraxiCacheTvLog("lectura inicial fallida | motivo=tarea_no_disponible")
        StartPublishedCatalogRefresh("lectura_no_disponible")
        return
    end if
    task.action = "read"
    task.globalProcess = true
    task.schemaVersion = 2
    task.nowEpoch = MainSceneNowEpoch()
    task.sourcesFingerprint = "published:schema2"
    task.legacySourcesFingerprint = "schema1:b1a3a820dafb20fffde7df46908b068dc5cf521f42fdfdb6020ce78fe0ea9efd"
    task.ObserveField("result", "OnPublishedCatalogCacheReadResult")
    m.publishedCatalogCacheReadTask = task
    task.control = "RUN"
end sub

function PublishedCatalogIsRuntimeField(fieldName as String) as Boolean
    return (fieldName = "_snapshotIndex" or fieldName = "_favoriteKey" or fieldName = "_favoriteInactive" or fieldName = "probeBand" or fieldName = "probeElapsed" or fieldName = "probeSpanish" or fieldName = "probeHeight" or fieldName = "probeQuality" or fieldName = "probeAspectRank" or fieldName = "candidateSourceIndexes" or fieldName = "playbackSourceOrder" or fieldName = "effectiveChannelCode" or fieldName = "effectiveImageUrl" or fieldName = "_effectiveChannel")
end function

function PublishedCatalogCanonicalValue(value as Dynamic) as Dynamic
    valueType = Type(value)
    if valueType = "roArray"
        copiedArray = []
        for each item in value
            copiedArray.Push(PublishedCatalogCanonicalValue(item))
        end for
        return copiedArray
    else if valueType = "roAssociativeArray"
        keys = []
        for each key in value
            keys.Push(key)
        end for
        for i = 0 to keys.Count() - 2
            for j = i + 1 to keys.Count() - 1
                if LCase(SafeStr(keys[j])) < LCase(SafeStr(keys[i]))
                    swapKey = keys[i]
                    keys[i] = keys[j]
                    keys[j] = swapKey
                end if
            end for
        end for
        copiedObject = {}
        for each key in keys
            copiedObject[key] = PublishedCatalogCanonicalValue(value[key])
        end for
        return copiedObject
    end if
    return value
end function

function PublishedCatalogRuntimeContentSha(result as Object) as String
    if result = invalid or result.channels = invalid or result.categories = invalid then return ""
    cleanChannels = []
    for each sourceChannel in result.channels
        if sourceChannel <> invalid
            cleanChannel = {}
            for each fieldName in sourceChannel
                if not PublishedCatalogIsRuntimeField(fieldName) then cleanChannel[fieldName] = sourceChannel[fieldName]
            end for
            cleanChannels.Push(cleanChannel)
        end if
    end for
    payload = FormatJson(PublishedCatalogCanonicalValue({ channels: cleanChannels, categories: result.categories }))
    if payload = invalid or payload = "" then return ""
    bytes = CreateObject("roByteArray")
    digest = CreateObject("roEVPDigest")
    if bytes = invalid or digest = invalid or digest.Setup("sha256") <> 0 then return ""
    bytes.FromAsciiString(payload)
    return LCase(SafeStr(digest.Process(bytes)))
end function

function PublishPublishedCatalogSnapshot(result as Object, origin as String, publish as Boolean) as Object
    if result = invalid or result.channels = invalid or result.categories = invalid or result.channelIndexes = invalid then return invalid
    snapshotHash = SafeStr(result.sha256)
    if snapshotHash = "" then snapshotHash = SafeStr(result.catalogSha256)
    snapshotBytes = result.bytes
    if snapshotBytes = invalid then snapshotBytes = result.catalogBytes
    runtimeSnapshotHash = snapshotHash
    if runtimeSnapshotHash = "" then runtimeSnapshotHash = PublishedCatalogRuntimeContentSha(result)
    ' Índice runtime asignado tras validar y obtener/verificar SHA; nunca se serializa.
    for snapshotIndex = 0 to result.channels.Count() - 1
        channel = result.channels[snapshotIndex]
        if channel <> invalid then channel["_snapshotIndex"] = snapshotIndex
    end for
    snapshot = {
        channels: result.channels,
        categories: result.categories,
        channelIndexes: result.channelIndexes,
        generatedAtEpoch: Int(result.generatedAtEpoch),
        expiresAtEpoch: Int(result.expiresAtEpoch),
        lastCheckEpoch: Int(result.lastCheckEpoch),
        sha256: snapshotHash,
        runtimeSha256: runtimeSnapshotHash,
        bytes: Int(snapshotBytes),
        origin: origin
    }
    m.global.publishedCatalogEmergencySnapshot = snapshot
    if publish
        m.global.publishedCatalogSnapshot = snapshot
        m.publishedCatalogCacheValid = true
        m.global.publishedCatalogCacheValid = true
        m.publishedCatalogPreviousCount = snapshot.channels.Count()
        m.publishedCatalogPreviousHash = snapshot.sha256
        m.publishedCatalogPreviousGeneratedAt = snapshot.generatedAtEpoch
        m.publishedCatalogLastCheckEpoch = snapshot.lastCheckEpoch
        m.global.publishedCatalogOrigin = origin
        m.global.publishedCatalogGeneratedAtEpoch = snapshot.generatedAtEpoch
        m.global.publishedCatalogSha256 = snapshot.sha256
        m.global.publishedCatalogLastCheckEpoch = snapshot.lastCheckEpoch
    end if
    return snapshot
end function

sub OnPublishedCatalogCacheReadResult(event as Object)
    task = event.GetRoSGNode()
    if task = invalid or m.publishedCatalogCacheReadTask = invalid then return
    if not task.isSameNode(m.publishedCatalogCacheReadTask) then return
    m.publishedCatalogCacheReadTask = invalid
    result = event.GetData()
    if result <> invalid and result.ok = true and result.channels <> invalid and result.categories <> invalid and result.channelIndexes <> invalid
        nowEpoch = MainSceneNowEpoch()
        generated = Int(result.generatedAtEpoch)
        expires = Int(result.expiresAtEpoch)
        cacheFresh = (generated > 0 and expires > generated and nowEpoch > 0 and nowEpoch < expires and nowEpoch - generated >= -300)
        registry = CreateObject("roRegistrySection", "PraxiTvCatalog")
        if registry <> invalid
            storedCheck = Int(Val(registry.Read("lastCheckEpoch")))
            if storedCheck > Int(result.lastCheckEpoch) then result.lastCheckEpoch = storedCheck
        end if
        m.publishedCatalogLastCheckEpoch = Int(result.lastCheckEpoch)
        m.global.publishedCatalogLastCheckEpoch = m.publishedCatalogLastCheckEpoch
        cacheOrigin = SafeStr(result.origin)
        if cacheOrigin = "" then cacheOrigin = "cachefs"
        snapshot = PublishPublishedCatalogSnapshot(result, cacheOrigin, cacheFresh)
        if cacheFresh
            m.global.publishedCatalogCacheValidity = "si"
            m.global.publishedCatalogCacheValid = true
            m.publishedCatalogCacheValid = true
            m.publishedCatalogMeta = { lastUpdateEpoch: generated, hash: m.publishedCatalogPreviousHash, count: m.publishedCatalogPreviousCount, bytes: snapshot.bytes }
            PraxiCacheTvLog("caché disponible | canales=" + m.publishedCatalogPreviousCount.ToStr() + " | edadMax=8d | origen=" + snapshot.origin)
            SetPublishedCatalogState("listo")
        else
            m.publishedCatalogCacheValid = false
            m.global.publishedCatalogCacheValid = false
            m.global.publishedCatalogCacheValidity = "no"
            PraxiCacheTvLog("caché estructural conservada como emergencia | canales=" + result.channels.Count().ToStr() + " | origen=" + snapshot.origin + " | decisión=no_publicar_vencido")
            SetPublishedCatalogState("descargando")
        end if
        nowEpoch = MainSceneNowEpoch()
        if m.publishedCatalogLastCheckEpoch <= 0 or (nowEpoch > 0 and nowEpoch - m.publishedCatalogLastCheckEpoch >= 21600) or not cacheFresh
            StartPublishedCatalogRefresh("inicio_app")
        else
            m.publishedCatalogNextRefreshEpoch = m.publishedCatalogLastCheckEpoch + 21600
            m.global.publishedCatalogNextRefreshEpoch = m.publishedCatalogNextRefreshEpoch
            CompletePublishedCatalogStartup()
        end if
    else
        reason = "resultado_invalido"
        if result <> invalid
            reason = SafeStr(result.motivo)
            if reason = "" then reason = SafeStr(result.reason)
        end if
        m.publishedCatalogCacheValid = false
        m.global.publishedCatalogCacheValid = false
        m.global.publishedCatalogCacheValidity = "no"
        PraxiCacheTvLog("sin caché vigente | motivo=" + reason + " | decisión=descargar_en_segundo_plano")
        SetPublishedCatalogState("descargando")
        StartPublishedCatalogRefresh("inicio_sin_cache")
    end if
    CompletePublishedCatalogStartup()
    if m.publishedCatalogRefreshQueued = true
        m.publishedCatalogRefreshQueued = false
        StartPublishedCatalogRefresh("solicitud_coalescida_lectura")
    end if
end sub

sub CompletePublishedCatalogStartup()
    if m.publishedCatalogStartupReady then return
    m.publishedCatalogStartupReady = true
    if m.publishedCatalogLoading <> invalid then m.publishedCatalogLoading.visible = false
    ShowIntro()
end sub

sub OnPublishedCatalogRefreshRequest(event as Object)
    request = event.GetData()
    if request = invalid then return
    reason = SafeStr(request.reason)
    if reason = "" then reason = "solicitud_consumidor"
    m.global.publishedCatalogRefreshRequest = invalid
    if m.publishedCatalogCacheReadTask <> invalid
        m.publishedCatalogRefreshQueued = true
        PraxiCacheTvLog("solicitud_coalescida | operación=lectura_cache | motivo=" + reason)
        return
    end if
    StartPublishedCatalogRefresh(reason)
end sub

sub StartPublishedCatalogRefresh(reason as String)
    if m.publishedCatalogCacheReadTask <> invalid
        m.publishedCatalogRefreshQueued = true
        PraxiCacheTvLog("solicitud_coalescida | operación=lectura_cache | motivo=" + reason)
        return
    end if
    if m.publishedCatalogTask <> invalid
        PraxiCacheTvLog("solicitud_coalescida | operación=descarga | motivo=" + reason)
        return
    end if
    if m.publishedCatalogLocalTask <> invalid
        PraxiCacheTvLog("solicitud_coalescida | operación=respaldo_local | motivo=" + reason)
        return
    end if
    nowEpoch = MainSceneNowEpoch()
    lastCheck = m.publishedCatalogLastCheckEpoch
    due = (lastCheck <= 0 or nowEpoch <= 0 or nowEpoch - lastCheck >= 21600 or nowEpoch < lastCheck - 300)
    nextEpoch = lastCheck + 21600
    if due and nowEpoch > 0 then nextEpoch = nowEpoch + 21600
    if lastCheck <= 0 and nowEpoch > 0 then nextEpoch = nowEpoch + 21600
    m.publishedCatalogNextRefreshEpoch = nextEpoch
    m.global.publishedCatalogNextRefreshEpoch = nextEpoch
    if not due and m.global.publishedCatalogSnapshot <> invalid
        nextCdmx = "desconocida"
        if nextEpoch > 0 then nextCdmx = PraxiTimeCdmxIso(nextEpoch)
        PraxiCacheTvLog("decisión=no_toca | motivo=" + reason + " | nextRefreshEpoch=" + nextEpoch.ToStr() + " | nextRefreshCDMX=" + nextCdmx)
        return
    end if
    nextCdmx = "desconocida"
    if nextEpoch > 0 then nextCdmx = PraxiTimeCdmxIso(nextEpoch)
    PraxiCacheTvLog("decisión=toca | motivo=" + reason + " | nextRefreshEpoch=" + nextEpoch.ToStr() + " | nextRefreshCDMX=" + nextCdmx)
    m.global.publishedCatalogRefreshActive = true
    m.global.publishedCatalogRefreshing = true
    if m.global.publishedCatalogSnapshot = invalid then SetPublishedCatalogState("descargando")
    task = CreateObject("roSGNode", "PublishedCatalogTask")
    if task = invalid
        m.global.publishedCatalogRefreshActive = false
        m.global.publishedCatalogRefreshing = false
        PraxiCacheTvLog("refresco fallido | etapa=crear_tarea | motivo=tarea_no_disponible")
        if not PublishEmergencyPublishedCatalogSnapshot("tarea_descarga_no_disponible")
            if m.global.publishedCatalogSnapshot = invalid
                SetPublishedCatalogState("fallido")
                StartPublishedCatalogLocalFallback()
            end if
        end if
        if not m.publishedCatalogStartupReady then CompletePublishedCatalogStartup()
        return
    end if
    task.ObserveField("result", "OnPublishedCatalogRefreshResult")
    m.publishedCatalogTask = task
    PraxiCacheTvLog("descarga iniciada | motivo=" + reason)
    task.control = "RUN"
end sub

sub OnPublishedCatalogRefreshTimer(event as Object)
    StartPublishedCatalogRefresh("programada_6h")
end sub



sub OnPublishedCatalogRefreshResult(event as Object)
    task = event.GetRoSGNode()
    if task = invalid or m.publishedCatalogTask = invalid then return
    if not task.isSameNode(m.publishedCatalogTask) then return
    m.publishedCatalogTask = invalid
    m.global.publishedCatalogRefreshActive = false
    m.global.publishedCatalogRefreshing = false
    result = event.GetData()
    nowEpoch = MainSceneNowEpoch()
    if nowEpoch > 0
        m.publishedCatalogLastCheckEpoch = nowEpoch
        m.global.publishedCatalogLastCheckEpoch = nowEpoch
        m.publishedCatalogNextRefreshEpoch = nowEpoch + 21600
        m.global.publishedCatalogNextRefreshEpoch = m.publishedCatalogNextRefreshEpoch
        MainScenePersistLastCheckEpoch(nowEpoch)
    end if
    if result = invalid or result.ok <> true
        reason = "resultado_invalido"
        if result <> invalid
            reason = SafeStr(result.motivo)
            if reason = "" then reason = SafeStr(result.reason)
        end if
        PraxiCacheTvLog("descarga fallida | motivo=" + reason + " | cacheAnterior=" + MainSceneTern(m.publishedCatalogCacheValid, "conservada", "ausente"))
        if not PublishEmergencyPublishedCatalogSnapshot(reason)
            if m.global.publishedCatalogSnapshot = invalid
                SetPublishedCatalogState("fallido")
                StartPublishedCatalogLocalFallback()
            else
                SetPublishedCatalogState("listo")
            end if
        end if
        if not m.publishedCatalogStartupReady then CompletePublishedCatalogStartup()
        return
    end if
    generated = Int(result.generatedAtEpoch)
    if generated <= 0 or (nowEpoch > 0 and generated > nowEpoch + 300)
        PraxiCacheTvLog("publicación rechazada | motivo=fecha_generacion_futura_o_invalida")
        if not PublishEmergencyPublishedCatalogSnapshot("fecha_generacion_invalida")
            if m.global.publishedCatalogSnapshot = invalid
                SetPublishedCatalogState("fallido")
                StartPublishedCatalogLocalFallback()
            else
                SetPublishedCatalogState("listo")
            end if
        end if
        if not m.publishedCatalogStartupReady then CompletePublishedCatalogStartup()
        return
    end if
    newCount = result.channels.Count()
    if nowEpoch > 0 and nowEpoch - generated > 691200
        PraxiCacheTvLog("publicación rechazada | motivo=manifiesto_mayor_a_8_días")
        if not PublishEmergencyPublishedCatalogSnapshot("manifiesto_vencido")
            if m.global.publishedCatalogSnapshot = invalid
                SetPublishedCatalogState("fallido")
                StartPublishedCatalogLocalFallback()
            else
                SetPublishedCatalogState("listo")
            end if
        end if
        if not m.publishedCatalogStartupReady then CompletePublishedCatalogStartup()
        return
    end if
    if m.publishedCatalogCacheValid and m.publishedCatalogPreviousCount > 0 and newCount * 100 < m.publishedCatalogPreviousCount * 90
        PraxiCacheTvLog("publicación rechazada | motivo=caida_mayor_al_10_por_ciento | canalesAnteriores=" + m.publishedCatalogPreviousCount.ToStr() + " | canalesNuevos=" + newCount.ToStr())
        if not PublishEmergencyPublishedCatalogSnapshot("caida_catalogo_degradada")
            if m.global.publishedCatalogSnapshot = invalid
                SetPublishedCatalogState("fallido")
                StartPublishedCatalogLocalFallback()
            else
                SetPublishedCatalogState("listo")
            end if
        end if
        if not m.publishedCatalogStartupReady then CompletePublishedCatalogStartup()
        return
    end if
    newHash = SafeStr(result.sha256)
    if newHash = "" then newHash = SafeStr(result.catalogSha256)
    if nowEpoch <= 0 then nowEpoch = generated
    result.lastCheckEpoch = nowEpoch
    snapshot = PublishPublishedCatalogSnapshot(result, "descarga_publicada", true)
    m.publishedCatalogLastCheckEpoch = nowEpoch
    m.global.publishedCatalogLastCheckEpoch = nowEpoch
    m.publishedCatalogNextRefreshEpoch = nowEpoch + 21600
    m.global.publishedCatalogNextRefreshEpoch = m.publishedCatalogNextRefreshEpoch
    m.global.publishedCatalogCacheValid = true
    m.publishedCatalogCacheValid = true
    m.global.publishedCatalogRefreshActive = false
    m.global.publishedCatalogRefreshing = false
    m.publishedCatalogMeta = { lastUpdateEpoch: generated, hash: newHash, count: newCount, bytes: Int(result.bytes) }
    MainScenePersistLastCheckEpoch(nowEpoch)
    SetPublishedCatalogState("listo")
    PraxiCacheTvLog("snapshot publicado | canales=" + newCount.ToStr() + " | sha256=" + Left(newHash, 12) + " | persistencia=asíncrona")
    QueuePublishedCatalogPersistence(snapshot)
    if not m.publishedCatalogStartupReady then CompletePublishedCatalogStartup()
end sub

sub OnPublishedCatalogWriteResult(event as Object)
    task = event.GetRoSGNode()
    if task = invalid or m.publishedCatalogWriteTask = invalid then return
    if not task.isSameNode(m.publishedCatalogWriteTask) then return
    m.publishedCatalogWriteTask = invalid
    m.global.publishedCatalogPersisting = false
    result = event.GetData()
    pending = m.publishedCatalogPendingMeta
    m.publishedCatalogPendingMeta = invalid
    if result <> invalid and result.ok = true and pending <> invalid
        m.publishedCatalogCacheValid = true
        m.global.publishedCatalogCacheValid = true
        m.global.publishedCatalogCacheValidity = "si"
        m.publishedCatalogPreviousCount = pending.count
        m.publishedCatalogPreviousHash = pending.sha256
        m.publishedCatalogPreviousGeneratedAt = pending.generatedAtEpoch
        m.publishedCatalogLastCheckEpoch = pending.lastCheckEpoch
        m.global.publishedCatalogLastCheckEpoch = pending.lastCheckEpoch
        m.publishedCatalogMeta = { lastUpdateEpoch: pending.generatedAtEpoch, hash: pending.sha256, count: pending.count, bytes: pending.bytes }
        MainScenePersistCatalogMeta(pending.generatedAtEpoch, pending.sha256, pending.bytes, pending.count, pending.lastCheckEpoch)
        PraxiCacheTvLog("persistencia confirmada | canales=" + pending.count.ToStr() + " | sha256=" + Left(pending.sha256, 12))
    else
        reason = "resultado_invalido"
        if result <> invalid
            reason = SafeStr(result.motivo)
            if reason = "" then reason = SafeStr(result.reason)
        end if
        PraxiCacheTvLog("persistencia fallida | motivo=" + reason + " | snapshot=conservado_en_memoria")
    end if
    if m.publishedCatalogPendingSnapshot <> invalid
        nextSnapshot = m.publishedCatalogPendingSnapshot
        m.publishedCatalogPendingSnapshot = invalid
        StartPublishedCatalogCacheWrite(nextSnapshot)
    end if
end sub

function PublishEmergencyPublishedCatalogSnapshot(reason as String) as Boolean
    if m.global.publishedCatalogSnapshot <> invalid then return false
    emergency = m.global.publishedCatalogEmergencySnapshot
    if emergency = invalid then return false
    nowEpoch = MainSceneNowEpoch()
    emergency.lastCheckEpoch = nowEpoch
    snapshot = PublishPublishedCatalogSnapshot(emergency, "cache_vencido_emergencia", true)
    if snapshot = invalid then return false
    m.publishedCatalogCacheValid = false
    m.global.publishedCatalogCacheValid = false
    m.global.publishedCatalogCacheValidity = "no"
    m.global.publishedCatalogRefreshing = false
    m.global.publishedCatalogRefreshActive = false
    SetPublishedCatalogState("listo")
    PraxiCacheTvLog("emergencia publicada | origen=cache_vencido | motivo=" + reason + " | decisión=evitar_respaldo_local")
    return true
end function

sub StartPublishedCatalogLocalFallback()
    if m.global.publishedCatalogSnapshot <> invalid then return
    if SafeStr(m.global.publishedCatalogState) <> "fallido" then return
    if m.publishedCatalogLocalTask <> invalid
        PraxiCacheTvLog("solicitud_coalescida | operación=respaldo_local")
        return
    end if
    task = CreateObject("roSGNode", "LiveLocalTask")
    if task = invalid
        m.global.liveLocalFallbackActive = false
        PraxiCacheTvLog("respaldo_local fallido | etapa=crear_tarea | motivo=tarea_no_disponible")
        return
    end if
    task.sourceKey = "popular"
    task.cancelRequested = false
    task.ObserveField("result", "OnPublishedCatalogLocalFallbackResult")
    m.publishedCatalogLocalTask = task
    m.global.liveLocalFallbackActive = true
    PraxiCacheTvLog("respaldo_local iniciado | motivo=fallido_sin_snapshot")
    task.control = "RUN"
end sub

sub OnPublishedCatalogLocalFallbackResult(event as Object)
    task = event.GetRoSGNode()
    if task = invalid or m.publishedCatalogLocalTask = invalid then return
    if not task.isSameNode(m.publishedCatalogLocalTask) then return
    m.publishedCatalogLocalTask = invalid
    m.global.liveLocalFallbackActive = false
    result = event.GetData()
    if result = invalid or result.ok <> true or result.channels = invalid or result.categories = invalid or result.channelIndexes = invalid or result.channels.Count() = 0
        reason = "resultado_invalido"
        if result <> invalid then reason = SafeStr(result.message)
        PraxiCacheTvLog("respaldo_local fallido | motivo=" + reason)
        SetPublishedCatalogState("fallido")
        return
    end if
    generated = MainSceneNowEpoch()
    if generated <= 0 then generated = Int(CreateObject("roDateTime").AsSeconds())
    fallbackDto = {
        channels: result.channels,
        categories: result.categories,
        channelIndexes: result.channelIndexes,
        generatedAtEpoch: generated,
        expiresAtEpoch: generated + 691200,
        lastCheckEpoch: m.publishedCatalogLastCheckEpoch,
        sha256: "",
        bytes: 0
    }
    snapshot = PublishPublishedCatalogSnapshot(fallbackDto, "respaldo_local", true)
    m.publishedCatalogCacheValid = false
    m.global.publishedCatalogCacheValid = false
    m.global.publishedCatalogCacheValidity = "no"
    m.global.publishedCatalogRefreshActive = false
    m.global.publishedCatalogRefreshing = false
    SetPublishedCatalogState("listo")
    PraxiCacheTvLog("respaldo_local publicado en memoria | canales=" + snapshot.channels.Count().ToStr() + " | persistencia=no")
end sub

sub QueuePublishedCatalogPersistence(snapshot as Object)
    if snapshot = invalid then return
    if m.publishedCatalogWriteTask <> invalid
        m.publishedCatalogPendingSnapshot = snapshot
        PraxiCacheTvLog("persistencia en curso | cola=1 | decisión=reemplazar_por_snapshot_más_nuevo")
        return
    end if
    StartPublishedCatalogCacheWrite(snapshot)
end sub

sub StartPublishedCatalogCacheWrite(snapshot as Object)
    if snapshot = invalid then return
    if m.publishedCatalogWriteTask <> invalid
        m.publishedCatalogPendingSnapshot = snapshot
        PraxiCacheTvLog("persistencia en curso | cola=1 | decisión=reemplazar_por_snapshot_más_nuevo")
        return
    end if
    nowEpoch = MainSceneNowEpoch()
    if nowEpoch <= 0 then nowEpoch = snapshot.lastCheckEpoch
    task = CreateObject("roSGNode", "LiveCatalogCacheTask")
    if task = invalid
        PraxiCacheTvLog("escritura fallida | etapa=crear_tarea | motivo=tarea_no_disponible")
        return
    end if
    task.action = "write"
    task.globalProcess = true
    task.schemaVersion = 2
    task.nowEpoch = nowEpoch
    task.sourcesFingerprint = "published:schema2"
    task.legacySourcesFingerprint = "schema1:b1a3a820dafb20fffde7df46908b068dc5cf521f42fdfdb6020ce78fe0ea9efd"
    task.generatedAtEpoch = snapshot.generatedAtEpoch
    task.generatedAtCdmx = PraxiTimeCdmxIso(snapshot.generatedAtEpoch)
    task.lastCheckEpoch = snapshot.lastCheckEpoch
    task.catalogSha256 = snapshot.sha256
    task.catalogBytes = snapshot.bytes
    task.catalog = { channels: snapshot.channels, categories: snapshot.categories, channelIndexes: snapshot.channelIndexes }
    m.publishedCatalogPendingMeta = { generatedAtEpoch: snapshot.generatedAtEpoch, sha256: snapshot.sha256, bytes: snapshot.bytes, count: snapshot.channels.Count(), lastCheckEpoch: snapshot.lastCheckEpoch }
    task.ObserveField("result", "OnPublishedCatalogWriteResult")
    m.publishedCatalogWriteTask = task
    m.global.publishedCatalogPersisting = true
    PraxiCacheTvLog("persistencia iniciada | canales=" + snapshot.channels.Count().ToStr() + " | origen=" + snapshot.origin)
    task.control = "RUN"
end sub

sub MainScenePersistLastCheckEpoch(lastCheck as Integer)
    if lastCheck <= 0 then return
    registry = CreateObject("roRegistrySection", "PraxiTvCatalog")
    if registry = invalid then return
    registry.Write("lastCheckEpoch", lastCheck.ToStr())
    registry.Flush()
end sub

sub MainScenePersistCatalogMeta(generated as Integer, sha256 as String, bytes as Integer, count as Integer, lastCheck as Integer)
    registry = CreateObject("roRegistrySection", "PraxiTvCatalog")
    if registry = invalid then return
    registry.Write("generatedAtEpoch", generated.ToStr())
    registry.Write("catalogSha256", sha256)
    registry.Write("catalogBytes", bytes.ToStr())
    registry.Write("channelCount", count.ToStr())
    registry.Write("lastCheckEpoch", lastCheck.ToStr())
    registry.Flush()
end sub

' Intro de inicio: se muestra en cada apertura antes del selector de perfiles.
function EnsureIntroScreen() as Boolean
    if m.introScreen <> invalid then return true
    node = CreateObject("roSGNode", "IntroScreen")
    if node = invalid
        PraxiLogWrite("[Praxi] No se pudo crear IntroScreen")
        return false
    end if
    m.introScreen = node
    m.introScreen.visible = false
    m.introScreen.ObserveField("done", "OnIntroDone")
    ' Encima de todo: la intro se muestra sobre el fondo y el selector.
    m.top.AppendChild(m.introScreen)
    return true
end function

function PraxiIntroVideoEnabled() as Boolean
    section = CreateObject("roRegistrySection", "PraxiDeviceSettings")
    if section = invalid then return true
    stored = section.Read("intro_video_enabled")
    if stored = "" then return true
    return stored = "true"
end function

sub ShowIntro()
    if not PraxiIntroVideoEnabled()
        ShowHome()
        return
    end if
    if not EnsureIntroScreen()
        ShowHome()
        return
    end if
    m.introScreen.visible = true
    m.introScreen.CallFunc("StartIntro")
end sub

' Al terminar la intro, el selector de perfiles entra con un fundido de 0.8 s (opacidad 0 → 1)
' sobre el fondo sólido que dejó el velo de salida de la intro (la intro ya se retiró).
' Con perfil activo, o si falta el fundido, se muestra directamente.
sub OnIntroDone(event as Object)
    if event.GetData() <> true then return
    if m.profileChosen or m.profileScreen = invalid or m.profileFade = invalid
        DestroyIntroScreen()
        ShowHome()
        return
    end if
    DestroyIntroScreen()
    m.profileScreen.opacity = 0
    m.skipScreenVeil = true
    ShowHome()
    m.skipScreenVeil = false
    m.profileFade.control = "start"
end sub

' Transición de cambio de pantalla: la capa screenVeil (color del fondo) se desvanece de 1 a 0
' en 1.2 s con inOutQuad, la misma curva que la aparición de perfiles desde la intro.
sub OnScreenVisibleChanged(event as Object)
    if event.GetData() = true then PlayScreenVeil()
end sub

sub OnScreenFlip(event as Object)
    PlayScreenVeil()
end sub

sub PlayScreenVeil()
    if m.skipScreenVeil = true then return
    veil = m.top.FindNode("screenVeil")
    fade = m.top.FindNode("screenVeilFade")
    if veil = invalid or fade = invalid then return
    fade.control = "stop"
    veil.opacity = 1.0
    m.top.RemoveChild(veil)
    m.top.AppendChild(veil)
    fade.control = "start"
end sub

sub DestroyIntroScreen()
    if m.introScreen = invalid then return
    m.introScreen.UnobserveField("done")
    m.introScreen.CallFunc("StopIntro")
    m.top.RemoveChild(m.introScreen)
    m.introScreen = invalid
end sub

function EnsureHomeScreen() as Boolean
    if m.homeScreen <> invalid then return true
    node = CreateObject("roSGNode", "HomeScreen")
    if node = invalid
        PraxiLogWrite("[Praxi] No se pudo crear HomeScreen")
        return false
    end if
    m.homeScreen = node
    m.homeScreen.visible = false
    m.homeScreen.ObserveField("showProfile", "OnShowProfile")
    m.homeScreen.ObserveField("youtubeAction", "OnYouTubeAction")
    m.homeScreen.ObserveField("visible", "OnScreenVisibleChanged")
    m.homeScreen.ObserveField("screenFlip", "OnScreenFlip")
    m.top.AppendChild(m.homeScreen)
    return true
end function

sub OnYouTubeAction(event as Object)
    action = SafeStr(event.GetData())
    PraxiLogWrite("[Praxi][YouTube][MainScene] evento recibido action=" + action)
    if action <> "open" then return
    OpenInvYouTubeScreen()
end sub

sub StopYouTubeModule()
    if m.invYouTubeScreen = invalid then return
    if m.invYouTubeScreen.visible = true then m.invYouTubeScreen.CallFunc("Shutdown")
    m.invYouTubeScreen.visible = false
    m.invYouTubeScreen.SetFocus(false)
end sub

sub OpenInvYouTubeScreen()
    DestroySettingsScreen()
    DestroyDebugScreen()
    if m.profileScreen <> invalid then m.profileScreen.visible = false
    if m.homeScreen <> invalid
        m.homeScreen.youtubeAction = ""
        m.homeScreen.halt = true
        m.homeScreen.visible = false
    end if
    if m.invYouTubeScreen = invalid
        PraxiLogWrite("[Praxi][InvYouTube] PraxiYouTubeScreen no disponible")
        return
    end if
    m.invYouTubeScreen.CallFunc("Shutdown")
    m.invYouTubeScreen.visible = true
    m.invYouTubeScreen.CallFunc("Open")
    m.invYouTubeScreen.SetFocus(true)
end sub

' Ajustes del módulo YouTube: cierra el módulo y abre la pantalla principal de Ajustes en la categoría YouTube.
sub OpenSettingsFromYouTube()
    StopYouTubeModule()
    DestroyDebugScreen()
    if m.profileScreen <> invalid then m.profileScreen.visible = false
    if m.homeScreen <> invalid then m.homeScreen.halt = true
    if not EnsureSettingsScreen() then return
    m.settingsScreen.startCategory = 3
    m.settingsScreen.visible = true
    m.settingsScreen.SetFocus(true)
end sub

sub OnYouTubeScreenAction(event as Object)
    accion = SafeStr(event.GetData())
    if accion = "settings"
        OpenSettingsFromYouTube()
        return
    end if
    if accion <> "close" then return
    if m.invYouTubeScreen <> invalid
        m.invYouTubeScreen.visible = false
        m.invYouTubeScreen.SetFocus(false)
    end if
    if m.homeScreen <> invalid
        m.homeScreen.halt = false
        m.homeScreen.visible = true
        m.homeScreen.SetFocus(true)
        m.homeScreen.start = true
        m.homeScreen.CallFunc("RefocusMenu")
    end if
end sub

function EnsureSettingsScreen() as Boolean
    if m.settingsScreen <> invalid then return true
    node = CreateObject("roSGNode", "SettingsScreen")
    if node = invalid then return false
    m.settingsScreen = node
    m.settingsScreen.visible = false
    m.settingsScreen.ObserveField("action", "OnSettingsAction")
    m.settingsScreen.ObserveField("visible", "OnScreenVisibleChanged")
    m.top.AppendChild(m.settingsScreen)
    return true
end function

function EnsureDebugScreen() as Boolean
    if m.debugScreen <> invalid then return true
    node = CreateObject("roSGNode", "DebugScreen")
    if node = invalid then return false
    m.debugScreen = node
    m.debugScreen.visible = false
    m.debugScreen.ObserveField("visible", "OnScreenVisibleChanged")
    m.debugScreen.ObserveField("action", "OnDebugAction")
    m.top.AppendChild(m.debugScreen)
    return true
end function

sub DestroySettingsScreen()
    if m.settingsScreen = invalid then return
    m.settingsScreen.CallFunc("Shutdown")
    m.settingsScreen.visible = false
    m.settingsScreen.SetFocus(false)
    m.settingsScreen.UnobserveField("action")
    m.settingsScreen.UnobserveField("visible")
    m.top.RemoveChild(m.settingsScreen)
    m.settingsScreen = invalid
end sub

sub DestroyDebugScreen()
    if m.debugScreen = invalid then return
    m.debugScreen.visible = false
    m.debugScreen.SetFocus(false)
    m.debugScreen.UnobserveField("action")
    m.debugScreen.UnobserveField("visible")
    m.top.RemoveChild(m.debugScreen)
    m.debugScreen = invalid
end sub

sub OnShowSettings(event as Object)
    if event.GetData() <> true then return
    m.top.showSettings = false
    StopYouTubeModule()
    DestroyDebugScreen()
    if m.profileScreen <> invalid then m.profileScreen.visible = false
    if not EnsureSettingsScreen() then return
    if m.homeScreen <> invalid then m.homeScreen.halt = true
    m.settingsScreen.visible = true
    m.settingsScreen.SetFocus(true)
end sub

sub OnSettingsAction(event as Object)
    action = SafeStr(event.GetData())
    if action = "historyCleared"
        if m.homeScreen <> invalid then m.homeScreen.CallFunc("ClearHistoryMemory")
    else if action = "close"
        DestroySettingsScreen()
        StopYouTubeModule()
        if m.homeScreen <> invalid
            m.homeScreen.visible = true
            m.homeScreen.SetFocus(true)
            m.homeScreen.start = true
            m.homeScreen.CallFunc("RefocusMenu")
        end if
    end if
end sub

sub ShowHome()
    if not m.profileChosen
        ShowProfile()
        return
    end if
    StopYouTubeModule()
    DestroySettingsScreen()
    DestroyDebugScreen()
    if m.profileScreen <> invalid then m.profileScreen.visible = false
    if not EnsureHomeScreen() then return
    m.homeScreen.visible = true
    m.homeScreen.SetFocus(true)
    m.homeScreen.start = true
end sub

sub ShowProfile()
    if m.homeScreen <> invalid
        m.homeScreen.halt = true
        m.homeScreen.visible = false
    end if
    StopYouTubeModule()
    DestroySettingsScreen()
    DestroyDebugScreen()
    if m.profileScreen = invalid then return
    m.profileScreen.allowBack = m.profileChosen
    m.profileScreen.visible = true
    m.profileScreen.SetFocus(true)
end sub

sub OnProfileChosen(event as Object)
    profileId = SafeStr(event.GetData())
    if profileId = "" then return
    if not EnsureHomeScreen()
        if m.profileScreen <> invalid
            m.profileScreen.visible = true
            m.profileScreen.SetFocus(true)
        end if
        return
    end if
    m.homeScreen.visible = false
    m.homeScreen.halt = true
    StopYouTubeModule()
    DestroySettingsScreen()
    DestroyDebugScreen()
    m.profileChosen = true
    m.profileScreen.visible = false
    PraxiLogWrite("[Praxi][Navegación] Transición | selector=Perfil | destino=Principal")
    m.homeScreen.profile = profileId
    m.homeScreen.halt = false
    ' Hacer visible HomeScreen antes de emitir start: OnStart evalúa top.visible
    ' al sincronizar MenuScreen y, si aún es false, deja el menú oculto.
    m.homeScreen.visible = true
    PraxiLogWrite("[Praxi][Navegación] HomeScreen visible")
    m.homeScreen.SetFocus(true)
    m.homeScreen.start = true
end sub

sub OnProfileAction(event as Object)
    action = SafeStr(event.GetData())
    if action = "back" and m.profileChosen
        m.profileScreen.visible = false
        if m.homeScreen <> invalid
            m.homeScreen.halt = false
            m.homeScreen.visible = true
            m.homeScreen.SetFocus(true)
            m.homeScreen.start = true
            m.homeScreen.CallFunc("RefocusMenu")
        end if
    else if action = "profileRemoved"
        m.profileChosen = false
        if m.homeScreen <> invalid
            m.homeScreen.halt = true
            m.homeScreen.visible = false
        end if
        m.profileScreen.allowBack = false
        m.profileScreen.SetFocus(true)
    end if
end sub

sub OnShowProfile(event as Object)
    if event.GetData() <> true then return
    ShowProfile()
end sub

sub OnShowDebug(event as Object)
    if event.GetData() <> true then return
    m.top.showDebug = false
    StopYouTubeModule()
    DestroySettingsScreen()
    if m.profileScreen <> invalid then m.profileScreen.visible = false
    if m.homeScreen <> invalid then m.homeScreen.halt = true
    if not EnsureDebugScreen() then return
    m.debugScreen.visible = true
    m.debugScreen.SetFocus(true)
end sub

sub OnDebugAction(event as Object)
    action = SafeStr(event.GetData())
    if action = "close"
        CloseDebug()
        ShowHome()
    end if
end sub

sub CloseDebug()
    DestroyDebugScreen()
end sub
