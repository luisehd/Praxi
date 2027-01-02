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
    m.global.ObserveField("publishedCatalogRefreshRequest", "OnPublishedCatalogRefreshRequest")
    m.global.publishedCatalogRefreshActive = false
    m.global.publishedCatalogCacheValid = false
    m.global.publishedCatalogState = "cargando"
    m.global.liveLocalFallbackActive = false
    m.global.ObserveField("liveLocalFallbackActive", "OnLiveLocalFallbackActiveChanged")
    m.publishedCatalogRefreshDeferred = false
    m.startupReady = true
    m.startupStarted = false
    m.publishedCatalogCacheReadTask = invalid
    m.publishedCatalogTask = invalid
    m.publishedCatalogWriteTask = invalid
    m.publishedCatalogPendingMeta = invalid
    m.publishedCatalogCacheValid = false
    m.publishedCatalogPreviousCount = 0
    m.publishedCatalogPreviousHash = ""
    m.publishedCatalogPreviousGeneratedAt = 0
    m.publishedCatalogLastCheckEpoch = 0
    m.publishedCatalogStartupReady = false
    m.publishedCatalogState = "cargando"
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
    PraxiCacheTvLog("inicio | comprobando caché global | vigencia=691200s | refresco=21600s")
    service = m.top.FindNode("praxiTimeService")
    if service <> invalid then service.CallFunc("SyncIfStale")
    if m.publishedCatalogRefreshTimer <> invalid then m.publishedCatalogRefreshTimer.control = "start"
    SetPublishedCatalogState("cargando")
    StartPublishedCatalogCacheRead()
    CompletePublishedCatalogStartup()
end sub

sub SetPublishedCatalogState(state as String)
    m.publishedCatalogState = state
    m.global.publishedCatalogState = state
    PraxiCacheTvLog("estado catálogo=" + state + " | cacheValido=" + MainSceneTern(m.publishedCatalogCacheValid, "si", "no"))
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
    task = CreateObject("roSGNode", "LiveCatalogCacheTask")
    if task = invalid
        m.global.publishedCatalogCacheValid = false
        PraxiCacheTvLog("lectura inicial fallida | motivo=tarea_no_disponible")
        SetPublishedCatalogState("cargando")
        StartPublishedCatalogRefresh("inicio_sin_cache")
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

function PublishPublishedCatalogSnapshot(result as Object, origin as String, publish as Boolean) as Object
    if result = invalid or result.channels = invalid or result.categories = invalid or result.channelIndexes = invalid then return invalid
    snapshotHash = SafeStr(result.sha256)
    if snapshotHash = "" then snapshotHash = SafeStr(result.catalogSha256)
    snapshot = {
        channels: result.channels,
        categories: result.categories,
        channelIndexes: result.channelIndexes,
        generatedAtEpoch: Int(result.generatedAtEpoch),
        expiresAtEpoch: Int(result.expiresAtEpoch),
        lastCheckEpoch: Int(result.lastCheckEpoch),
        sha256: snapshotHash,
        bytes: Int(result.bytes),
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
        snapshot = PublishPublishedCatalogSnapshot(result, SafeStr(result.origin), cacheFresh)
        if cacheFresh
            registry = CreateObject("roRegistrySection", "PraxiTvCatalog")
            if registry <> invalid and m.publishedCatalogPreviousHash <> ""
                storedCheck = Int(Val(registry.Read("lastCheckEpoch")))
                if storedCheck > m.publishedCatalogLastCheckEpoch then m.publishedCatalogLastCheckEpoch = storedCheck
            end if
            m.publishedCatalogMeta = { lastUpdateEpoch: generated, hash: m.publishedCatalogPreviousHash, count: m.publishedCatalogPreviousCount, bytes: snapshot.bytes }
            PraxiCacheTvLog("caché disponible | canales=" + m.publishedCatalogPreviousCount.ToStr() + " | edadMax=8d | origen=" + snapshot.origin)
            SetPublishedCatalogState("listo")
        else
            m.publishedCatalogCacheValid = false
            m.global.publishedCatalogCacheValid = false
            PraxiCacheTvLog("caché estructural conservada como emergencia | canales=" + result.channels.Count().ToStr() + " | origen=" + snapshot.origin + " | decisión=no_publicar_vencido")
            SetPublishedCatalogState("cargando")
        end if
        nowEpoch = MainSceneNowEpoch()
        lastCheck = m.publishedCatalogLastCheckEpoch
        CompletePublishedCatalogStartup()
        if not cacheFresh or lastCheck <= 0 or nowEpoch <= 0 or nowEpoch - lastCheck >= 21600 or nowEpoch < lastCheck - 300
            StartPublishedCatalogRefresh("inicio_app")
        end if
    else
        reason = "resultado_invalido"
        if result <> invalid then reason = SafeStr(result.reason)
        m.publishedCatalogCacheValid = false
        m.global.publishedCatalogCacheValid = false
        m.global.publishedCatalogSnapshot = invalid
        m.global.publishedCatalogEmergencySnapshot = invalid
        m.publishedCatalogPreviousCount = 0
        m.publishedCatalogPreviousHash = ""
        PraxiCacheTvLog("sin caché vigente | motivo=" + reason + " | decisión=descargar_en_segundo_plano")
        SetPublishedCatalogState("cargando")
        StartPublishedCatalogRefresh("inicio_sin_cache")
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
    StartPublishedCatalogRefresh(reason)
end sub

sub StartPublishedCatalogRefresh(reason as String)
    if m.global.liveLocalFallbackActive = true
        m.publishedCatalogRefreshDeferred = true
        PraxiCacheTvLog("refresco pospuesto | motivo=generacion_local_en_curso")
        return
    end if
    if m.publishedCatalogTask <> invalid or m.publishedCatalogWriteTask <> invalid
        PraxiCacheTvLog("refresco omitido | motivo=en_curso | solicitud=" + reason)
        return
    end if
    m.global.publishedCatalogRefreshActive = true
    task = CreateObject("roSGNode", "PublishedCatalogTask")
    if task = invalid
        m.global.publishedCatalogRefreshActive = false
        PraxiCacheTvLog("refresco fallido | etapa=crear_tarea | motivo=tarea_no_disponible")
        if not m.publishedCatalogStartupReady then CompletePublishedCatalogStartup()
        SetPublishedCatalogState(MainSceneTern(m.publishedCatalogCacheValid, "listo", "fallido"))
        return
    end if
    task.ObserveField("result", "OnPublishedCatalogRefreshResult")
    m.publishedCatalogTask = task
    PraxiCacheTvLog("descarga iniciada | motivo=" + reason)
    task.control = "RUN"
end sub

sub OnPublishedCatalogRefreshTimer(event as Object)
    nowEpoch = MainSceneNowEpoch()
    if m.publishedCatalogCacheValid = true and m.publishedCatalogPreviousGeneratedAt > 0 and nowEpoch > 0 and nowEpoch - m.publishedCatalogPreviousGeneratedAt >= 691200
        m.publishedCatalogCacheValid = false
        m.global.publishedCatalogCacheValid = false
        SetPublishedCatalogState("cargando")
        PraxiCacheTvLog("caché vencido | edadMayorA=8d | decisión=refrescar")
    end if
    StartPublishedCatalogRefresh("programada_6h")
end sub

sub OnLiveLocalFallbackActiveChanged(event as Object)
    if event.GetData() = true then return
    if m.publishedCatalogRefreshDeferred <> true then return
    m.publishedCatalogRefreshDeferred = false
    StartPublishedCatalogRefresh("reprogramada_tras_respaldo_local")
end sub

sub OnPublishedCatalogRefreshResult(event as Object)
    task = event.GetRoSGNode()
    if task = invalid or m.publishedCatalogTask = invalid then return
    if not task.isSameNode(m.publishedCatalogTask) then return
    m.publishedCatalogTask = invalid
    result = event.GetData()
    if result = invalid or result.ok <> true
        m.global.publishedCatalogRefreshActive = false
        reason = "resultado_invalido"
        if result <> invalid then reason = SafeStr(result.reason)
        PraxiCacheTvLog("descarga fallida | motivo=" + reason + " | cacheAnterior=" + MainSceneTern(m.publishedCatalogCacheValid, "conservada", "ausente") + " | respaldoLocal=al_entrar_a_TV")
        SetPublishedCatalogState(MainSceneTern(m.publishedCatalogCacheValid, "listo", "fallido"))
        if not m.publishedCatalogStartupReady then CompletePublishedCatalogStartup()
        return
    end if
    nowEpoch = MainSceneNowEpoch()
    generated = Int(result.generatedAtEpoch)
    if generated <= 0 or (nowEpoch > 0 and generated > nowEpoch + 300)
        m.global.publishedCatalogRefreshActive = false
        PraxiCacheTvLog("publicación rechazada | motivo=fecha_generacion_futura_o_invalida")
        SetPublishedCatalogState(MainSceneTern(m.publishedCatalogCacheValid, "listo", "fallido"))
        result.catalog = invalid
        if not m.publishedCatalogStartupReady then CompletePublishedCatalogStartup()
        return
    end if
    newCount = Int(result.channelCount)
    if nowEpoch > 0 and nowEpoch - generated > 691200
        m.global.publishedCatalogRefreshActive = false
        PraxiCacheTvLog("publicación rechazada | motivo=manifiesto_mayor_a_8_días")
        SetPublishedCatalogState(MainSceneTern(m.publishedCatalogCacheValid, "listo", "fallido"))
        result.catalog = invalid
        if not m.publishedCatalogStartupReady then CompletePublishedCatalogStartup()
        return
    end if
    if m.publishedCatalogCacheValid = true and m.publishedCatalogPreviousCount > 0 and newCount * 100 < m.publishedCatalogPreviousCount * 90
        m.global.publishedCatalogRefreshActive = false
        PraxiCacheTvLog("publicación rechazada | motivo=caida_mayor_al_10_por_ciento | canalesAnteriores=" + m.publishedCatalogPreviousCount.ToStr() + " | canalesNuevos=" + newCount.ToStr())
        SetPublishedCatalogState(MainSceneTern(m.publishedCatalogCacheValid, "listo", "fallido"))
        result.catalog = invalid
        if not m.publishedCatalogStartupReady then CompletePublishedCatalogStartup()
        return
    end if
    newHash = SafeStr(result.sha256)
    result.lastCheckEpoch = nowEpoch
    PublishPublishedCatalogSnapshot(result, "descarga_publicada", true)
    if m.publishedCatalogCacheValid and newHash <> "" and newHash = m.publishedCatalogPreviousHash and generated <= m.publishedCatalogPreviousGeneratedAt
        m.global.publishedCatalogRefreshActive = false
        if nowEpoch > 0 then MainScenePersistCatalogMeta(m.publishedCatalogPreviousGeneratedAt, newHash, Int(result.catalogBytes), newCount, nowEpoch)
        m.publishedCatalogLastCheckEpoch = nowEpoch
        PraxiCacheTvLog("sin cambios | canales=" + newCount.ToStr() + " | sha256=coincidente | caché=conservada")
        SetPublishedCatalogState("listo")
        result.catalog = invalid
        return
    end if
    if nowEpoch <= 0 then nowEpoch = generated
    cacheTask = CreateObject("roSGNode", "LiveCatalogCacheTask")
    if cacheTask = invalid
        m.global.publishedCatalogRefreshActive = false
        PraxiCacheTvLog("escritura fallida | etapa=crear_tarea | motivo=tarea_no_disponible")
        SetPublishedCatalogState(MainSceneTern(m.publishedCatalogCacheValid, "listo", "fallido"))
        result.catalog = invalid
        if not m.publishedCatalogStartupReady then CompletePublishedCatalogStartup()
        return
    end if
    cacheTask.action = "write"
    cacheTask.globalProcess = true
    cacheTask.schemaVersion = 2
    cacheTask.nowEpoch = nowEpoch
    cacheTask.sourcesFingerprint = "published:schema2"
    cacheTask.legacySourcesFingerprint = "schema1:b1a3a820dafb20fffde7df46908b068dc5cf521f42fdfdb6020ce78fe0ea9efd"
    cacheTask.generatedAtEpoch = generated
    cacheTask.generatedAtCdmx = PraxiTimeCdmxIso(generated)
    cacheTask.lastCheckEpoch = nowEpoch
    cacheTask.catalogSha256 = newHash
    cacheTask.catalogBytes = Int(result.bytes)
    cacheTask.catalog = { channels: result.channels, categories: result.categories }
    result.catalog = invalid
    m.publishedCatalogPendingMeta = { generatedAtEpoch: generated, sha256: newHash, bytes: Int(result.catalogBytes), count: newCount, categoryCount: Int(result.categoryCount), sourceCount: Int(result.sourceCount), lastCheckEpoch: nowEpoch }
    cacheTask.ObserveField("result", "OnPublishedCatalogWriteResult")
    m.publishedCatalogWriteTask = cacheTask
    PraxiCacheTvLog("catálogo verificado | canales=" + newCount.ToStr() + " | categorías=" + SafeStr(result.categoryCount) + " | fuentes=" + SafeStr(result.sourceCount) + "/4 | bytes=" + SafeStr(result.catalogBytes) + " | persistencia=iniciada")
    cacheTask.control = "RUN"
end sub

sub OnPublishedCatalogWriteResult(event as Object)
    task = event.GetRoSGNode()
    if task = invalid or m.publishedCatalogWriteTask = invalid then return
    if not task.isSameNode(m.publishedCatalogWriteTask) then return
    m.publishedCatalogWriteTask = invalid
    m.global.publishedCatalogRefreshActive = false
    result = event.GetData()
    pending = m.publishedCatalogPendingMeta
    m.publishedCatalogPendingMeta = invalid
    if result <> invalid and result.ok = true and pending <> invalid
        m.publishedCatalogCacheValid = true
        m.global.publishedCatalogCacheValid = true
        m.publishedCatalogPreviousCount = pending.count
        m.publishedCatalogPreviousHash = pending.sha256
        m.publishedCatalogPreviousGeneratedAt = pending.generatedAtEpoch
        m.publishedCatalogLastCheckEpoch = pending.lastCheckEpoch
        m.publishedCatalogMeta = { lastUpdateEpoch: pending.generatedAtEpoch, hash: pending.sha256, count: pending.count, bytes: pending.bytes }
        MainScenePersistCatalogMeta(pending.generatedAtEpoch, pending.sha256, pending.bytes, pending.count, pending.lastCheckEpoch)
        PraxiCacheTvLog("catálogo publicado persistido | canales=" + pending.count.ToStr() + " | categorías=" + pending.categoryCount.ToStr() + " | sha256=" + Left(pending.sha256, 12) + " | vigencia=8d")
        SetPublishedCatalogState("listo")
    else
        reason = "resultado_invalido"
        if result <> invalid then reason = SafeStr(result.reason)
        PraxiCacheTvLog("persistencia publicada no confirmada | motivo=" + reason + " | cacheAnterior=" + MainSceneTern(m.publishedCatalogCacheValid, "conservada", "ausente"))
        SetPublishedCatalogState(MainSceneTern(m.publishedCatalogCacheValid, "listo", "fallido"))
    end if
    if not m.publishedCatalogStartupReady then CompletePublishedCatalogStartup()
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
