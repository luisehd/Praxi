' Coordinación de reproducción de YouTube/Invidious: flujos, servidor local, alternativas y autoplay.
' Comparte el contexto m de PraxiYouTubeScreen.

sub InvScrPlaybackInitialize()
    m.serverRestartPending = false
    m.retryQueue = []
    m.retryIndex = 0
    m.streamReachedPlaying = false
    m.backupAttempted = false
    m.bufferAttemptFormat = ""
    m.bufferAttemptOrigin = ""
    m.liveManifestUrl = ""
    m.liveRefreshFailed = false
    m.liveInstance = ""
    m.routeOrigin = ""
end sub


' Observadores de reproducción, servidor y temporizadores: los conecta InvScrObserveAll al entrar.
sub InvScrPlaybackObserve()
    m.server.ObserveField("state", "OnInvServerState")
    m.player.ObserveField("state", "OnInvPlayerState")
    m.player.ObserveField("pickVideo", "OnInvPickVideo")
    m.memTimer.ObserveField("fire", "OnInvMemTimer")
    m.liveTimer.ObserveField("fire", "OnInvLiveTimer")
    m.invBufferTimer.ObserveField("fire", "OnInvBufferTimeout")
    m.liveApiTask.ObserveField("result", "OnInvLiveResult")
end sub

sub InvScrPlaybackUnobserve()
    m.server.UnobserveField("state")
    m.player.UnobserveField("state")
    m.player.UnobserveField("pickVideo")
    m.memTimer.UnobserveField("fire")
    m.liveTimer.UnobserveField("fire")
    m.invBufferTimer.UnobserveField("fire")
    m.liveApiTask.UnobserveField("result")
end sub

sub InvScrPlay(url as String, streamFormat as String)
    m.streamReachedPlaying = false
    m.liveTimer.control = "stop"
    if url = ""
        m.status.text = "No hay URL de reproducción."
        return
    end if
    origenRuta = InvScrOrigenText(url, streamFormat)
    m.routeOrigin = origenRuta
    PraxiLogWrite("[Praxi][YouTube][Inv] reproduce titulo=" + InvScrStr(m.nowTitle) + " formato=" + UCase(streamFormat) + " origen=" + origenRuta + " instancia=" + InvScrPapel(streamFormat))
    ua = InvScrPlayerUa()
    desc = ""
    related = []
    queue = []
    secs = 0
    if m.currentInfo <> invalid
        if m.currentInfo.length <> invalid then secs = m.currentInfo.length
        desc = InvScrStr(m.currentInfo.description)
        if type(m.currentInfo.related) = "roArray" then related = m.currentInfo.related
        if type(m.currentInfo.queue) = "roArray" then queue = m.currentInfo.queue
    end if
    args = { url: url, streamFormat: streamFormat, title: InvScrStr(m.nowTitle), userAgent: ua, videoId: InvScrStr(m.currentVideoId), profileId: InvScrStr(m.profileId), description: desc, related: related, queue: queue, length: secs, isLive: m.currentIsLive }
    m.player.visible = true
    m.memTimer.control = "start"
    m.bufferAttemptFormat = streamFormat
    if url = InvScrLocalManifestUrl()
        m.bufferAttemptOrigin = "local"
    else if Instr(1, LCase(url), "local=true") > 0
        m.bufferAttemptOrigin = "instancia local=true"
    else
        m.bufferAttemptOrigin = "instancia"
    end if
    m.invBufferTimer.control = "stop"
    m.invBufferTimer.control = "start"
    m.player.CallFunc("PlayStream", args)
    if m.currentIsLive = true and url = InvScrLocalManifestUrl() then m.liveTimer.control = "start"
end sub

function InvScrLocalManifestUrl() as String
    return "http://127.0.0.1:8899/dash.mpd"
end function

sub InvScrStopPlayer()
    m.memTimer.control = "stop"
    m.liveTimer.control = "stop"
    m.invBufferTimer.control = "stop"
    m.pendingDashId = ""
    m.retryQueue = []
    m.retryIndex = 0
    m.currentIsLive = false
    m.player.CallFunc("HaltStream")
    m.player.visible = false
    InvScrRestoreFocus()
end sub

sub InvScrStartServer()
    if m.server = invalid or not InvScrLocalServerOn() then return
    if m.server.state = "run"
        ' Si la sesión anterior está cerrando, esperar a que libere el socket.
        if m.server.stopRequested = true then m.serverRestartPending = true
        return
    end if
    m.serverRestartPending = false
    m.server.stopRequested = false
    m.server.control = "RUN"
end sub

sub InvScrStopServer()
    if m.server = invalid then return
    m.serverRestartPending = false
    if m.server.state = "run"
        ' Cierre cooperativo: la Task sale del bucle y cierra conexiones y socket.
        ' No usar control = "STOP", porque interrumpe esa limpieza.
        m.server.stopRequested = true
    end if
end sub

sub OnInvServerState()
    if m.server = invalid or m.server.state = "run" then return
    if m.sessionActive = true and m.serverRestartPending = true
        m.serverRestartPending = false
        InvScrStartServer()
    end if
end sub

' Añade alternativas distintas; evita repetir la fuente principal o una URL ya en la cola.
sub InvScrRetryAdd(url as String, streamFormat as String, primaryUrl as String)
    if url = "" or url = primaryUrl then return
    for each existing in m.retryQueue
        if type(existing) = "roAssociativeArray" and InvScrStr(existing.url) = url then return
    end for
    m.retryQueue.Push({ url: url, format: streamFormat })
end sub

' Prioridad VOD: DASH filtrado en el servidor local si está listo; si no, HLS. Directo: HLS (principal o respaldo) y después DASH.
sub InvScrPlayFiltered(res as Object)
    m.retryQueue = []
    m.retryIndex = 0
    if res.backupAttempted = true then m.backupAttempted = true
    if InvScrStr(m.nowTitle) = "" then m.nowTitle = InvScrStr(res.title)
    m.currentIsLive = (res.isLive = true)
    liveLength = res.length
    if m.currentIsLive then liveLength = 0
    m.currentInfo = { title: InvScrStr(res.title), description: InvScrStr(res.description), related: res.related, queue: InvScrQueue(), length: liveLength }
    xmlText = InvScrStr(res.xml)
    hls = InvScrStr(res.hlsUrl)
    hlsLocal = InvScrStr(res.hlsLocalUrl)
    direct = InvScrStr(res.directUrl)
    localUrl = InvScrStr(res.localUrl)
    if direct = "" then direct = InvScrStr(res.url)
    localReady = (InvScrLocalServerOn() and xmlText <> "" and m.server.listening = true)
    m.streamRole = InvScrStr(res.instanceRole)
    m.hlsRole = InvScrStr(res.hlsRole)
    PraxiLogWrite("[Praxi][YouTube][Inv] ajustes: servidor local=" + InvScrEstadoServidor() + "; instancia personalizada=" + InvScrInstanciaPersonalizada())
    if InvScrLocalServerOn() and localReady <> true
        if xmlText = ""
            PraxiLogWrite("[Praxi][YouTube][Inv] servidor local: no se usa; motivo=sin manifiesto DASH")
        else
            PraxiLogWrite("[Praxi][YouTube][Inv] servidor local: no se usa; motivo=el servidor no escucha")
        end if
    end if
    localManifest = InvScrLocalManifestUrl()
    if localReady then m.server.manifestText = xmlText
    m.liveManifestUrl = ""
    m.liveRefreshFailed = false
    m.liveInstance = ""
    if localReady and m.currentIsLive
        m.liveManifestUrl = localUrl
        m.liveInstance = InvScrStr(res.instance)
    end if

    if m.currentIsLive
        InvScrPlayLive(hls, hlsLocal, direct, localUrl, localReady, localManifest)
        return
    end if

    if localReady
        ' VOD: DASH filtrado (servidor local) primero; HLS, DASH directo y local=true como alternativas.
        InvScrRetryAdd(hls, "hls", localManifest)
        InvScrRetryAdd(direct, "dash", localManifest)
        InvScrRetryAdd(localUrl, "dash", localManifest)
        InvScrPlay(localManifest, "dash")
        InvScrVodDiag(hls, direct, localUrl)
        return
    end if
    if hls <> ""
        InvScrRetryAdd(direct, "dash", hls)
        InvScrRetryAdd(localUrl, "dash", hls)
        InvScrPlay(hls, "hls")
        InvScrVodDiag(hls, direct, localUrl)
        return
    end if

    InvScrRetryAdd(localUrl, "dash", direct)
    InvScrPlay(direct, "dash")
    InvScrVodDiag(hls, direct, localUrl)
end sub

' Directo: HLS primero (principal o respaldo), después HLS con local=true y luego DASH. Sin HLS: DASH filtrado en 127.0.0.1 si existe, después local=true y el enlace directo.
sub InvScrPlayLive(hls as String, hlsLocal as String, direct as String, localUrl as String, localReady as Boolean, localManifest as String)
    if hls <> ""
        ' Build 564: tras fallar el HLS directo, la misma playlist con local=true va antes de las alternativas DASH.
        InvScrRetryAdd(hlsLocal, "hls", hls)
        if localReady then InvScrRetryAdd(localManifest, "dash", hls)
        InvScrRetryAdd(localUrl, "dash", hls)
        InvScrRetryAdd(direct, "dash", hls)
        InvScrPlay(hls, "hls")
        InvScrHlsDiag(hls, direct)
        return
    end if
    if localReady
        InvScrRetryAdd(localUrl, "dash", localManifest)
        InvScrRetryAdd(direct, "dash", localManifest)
        InvScrPlay(localManifest, "dash")
        return
    end if
    if localUrl <> ""
        ' Directo sin HLS: primero local=true (Invidious sirve los segmentos); luego el enlace directo original.
        PraxiLogWrite("[Praxi][YouTube][Inv] emisión DASH: primer intento con local=true.")
        InvScrRetryAdd(direct, "dash", localUrl)
        InvScrPlay(localUrl, "dash")
        return
    end if
    if direct <> ""
        InvScrPlay(direct, "dash")
        return
    end if
    m.status.text = "La emisión no tiene un flujo HLS o DASH válido."
end sub

' Diagnóstico de directos (build 562): una consulta en segundo plano que solo registra; no cambia la reproducción.
sub InvScrHlsDiag(hls as String, direct as String)
    InvScrHlsDiagStop()
    m.invDiagTask = CreateObject("roSGNode", "PraxiYouTubeApiTask")
    m.invDiagTask.request = { action: "livediag", url: hls, directUrl: direct, ua: InvScrPlayerUa() }
    m.invDiagTask.control = "RUN"
end sub

sub InvScrHlsDiagStop()
    if m.invDiagTask <> invalid
        m.invDiagTask.control = "STOP"
        m.invDiagTask = invalid
    end if
end sub

' Diagnóstico de video grabado (build 564): sondas en segundo plano que solo registran; no cambian la reproducción.
sub InvScrVodDiag(hls as String, direct as String, localUrl as String)
    InvScrHlsDiagStop()
    m.invDiagTask = CreateObject("roSGNode", "PraxiYouTubeApiTask")
    m.invDiagTask.request = { action: "voddiag", url: hls, directUrl: direct, localUrl: localUrl, ua: InvScrPlayerUa() }
    m.invDiagTask.control = "RUN"
end sub

' Segmentos descargados por la ruta actual del reproductor (build 564). Solo video grabado; los directos no se cuentan.
sub InvScrLogVodRoute(estado as String)
    if m.currentIsLive = true or m.player = invalid then return
    PraxiLogWrite("[Praxi][YouTube][Inv][VOD] segmentos descargados en la ruta=" + InvScrNumText(m.player.CallFunc("IplDownloadedCount")) + " formato=" + UCase(InvScrStr(m.bufferAttemptFormat)) + " origen=" + InvScrStr(m.routeOrigin) + " estado=" + estado)
end sub

' User-Agent del reproductor. La reproducción y las sondas de diagnóstico usan el mismo valor.
function InvScrPlayerUa() as String
    return "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36"
end function

' Origen de una fuente para el log, sin URL: servidor local, Invidious con local=true, Invidious directo o HLS.
function InvScrOrigenText(url as String, streamFormat as String) as String
    if LCase(streamFormat) = "hls"
        if Instr(1, LCase(url), "local=true") > 0 then return "Invidious HLS local=true"
        return "Invidious HLS"
    end if
    if Instr(1, LCase(url), "127.0.0.1:8899/dash.mpd") > 0 then return "local 127.0.0.1"
    if Instr(1, LCase(url), "local=true") > 0 then return "Invidious local=true"
    return "Invidious directo"
end function

' Papel de la instancia que dio la fuente: principal o respaldo. El HLS puede venir de otra instancia que el DASH.
function InvScrPapel(streamFormat as String) as String
    papel = InvScrStr(m.streamRole)
    if LCase(streamFormat) = "hls" then papel = InvScrStr(m.hlsRole)
    if papel = "" then return "n/d"
    return papel
end function

' Valor de la instancia personalizada guardada en Ajustes; vacío si no hay ninguna. La tarea de API la valida antes de usarla.
function InvScrValorInstanciaPersonalizada() as String
    if m.profileId = "" then return ""
    section = CreateObject("roRegistrySection", "PraxiYouTube_" + m.profileId)
    if section = invalid then return ""
    raw = section.Read("user_prefs")
    if raw = invalid or raw = "" then return ""
    parsed = ParseJson(raw)
    if parsed = invalid or Type(parsed) <> "roAssociativeArray" then return ""
    if parsed.DoesExist("invidious.instance") <> true then return ""
    valor = InvScrStr(parsed["invidious.instance"])
    return valor.Trim()
end function

' Solo indica si los ajustes guardan una instancia personalizada; nunca registra su valor.
function InvScrInstanciaPersonalizada() as String
    if InvScrValorInstanciaPersonalizada() = "" then return "no guardada"
    return "guardada (se prueba primero en reproducción)"
end function

' Estado del servidor local según el ajuste del usuario.
function InvScrEstadoServidor() as String
    if InvScrLocalServerOn() then return "activado"
    return "desactivado"
end function

sub InvScrMemLog(etapa as String)
    mon = CreateObject("roAppMemoryMonitor")
    if mon = invalid then return
    PraxiLogWrite("[Praxi][YouTube][Inv][MEM] " + etapa + " disponible=" + InvScrNumText(mon.GetChannelAvailableMemory()) + " KB uso=" + InvScrNumText(mon.GetMemoryLimitPercent()) + "%")
end sub

function InvScrNumText(val as Dynamic) as String
    if val = invalid then return "n/d"
    if GetInterface(val, "ifInt") <> invalid then return val.ToStr()
    return "n/d"
end function

function InvScrLocalServerOn() as Boolean
    ' Predeterminado: activado. Sólo se desactiva si el usuario lo guardó en false.
    if m.profileId = "" then return true
    section = CreateObject("roRegistrySection", "PraxiYouTube_" + m.profileId)
    if section = invalid then return true
    raw = section.Read("user_prefs")
    if raw = invalid or raw = "" then return true
    parsed = ParseJson(raw)
    if parsed = invalid or Type(parsed) <> "roAssociativeArray" then return true
    if parsed.DoesExist("dev.invidious_local_server") <> true then return true
    return parsed["dev.invidious_local_server"] <> false
end function

' Build 542: tope de altura del video en el DASH local. "Automática" usa la resolución de la TV (1080p por defecto);
' una opción manual fija el tope aunque supere la TV. Sólo afecta al DASH local de video grabado, no a directos ni HLS.
function InvScrVideoMaxHeight() as Integer
    tv = 1080
    calidad = "auto"
    if m.profileId <> ""
        section = CreateObject("roRegistrySection", "PraxiYouTube_" + m.profileId)
        if section <> invalid
            raw = section.Read("user_prefs")
            if raw <> invalid and raw <> ""
                parsed = ParseJson(raw)
                if parsed <> invalid and Type(parsed) = "roAssociativeArray"
                    if parsed.DoesExist("playback.tv_max") and parsed["playback.tv_max"] = "2160" then tv = 2160
                    if parsed.DoesExist("playback.quality") then calidad = InvScrStr(parsed["playback.quality"])
                end if
            end if
        end if
    end if
    if calidad = "auto" or calidad = "" then return tv
    return calidad.ToInt()
end function

function InvScrAutoplayOn() as Boolean
    if m.profileId = "" then return true
    section = CreateObject("roRegistrySection", "PraxiYouTube_" + m.profileId)
    if section = invalid then return true
    raw = section.Read("user_prefs")
    if raw = invalid or raw = "" then return true
    parsed = ParseJson(raw)
    if parsed = invalid or Type(parsed) <> "roAssociativeArray" then return true
    if parsed.DoesExist("playback.autoplay") <> true then return true
    return parsed["playback.autoplay"] <> false
end function

function InvScrNextIndex() as Integer
    i = m.currentIndex + 1
    while i >= 0 and i < m.menuItems.Count()
        if InvScrStr(m.menuItems[i].kind) = "video" then return i
        i = i + 1
    end while
    return -1
end function

sub InvScrAfterFinished()
    if InvScrAutoplayOn()
        nxt = InvScrNextIndex()
        if m.currentIndex >= 0 and nxt >= 0
            m.memTimer.control = "stop"
            m.currentIndex = nxt
            m.currentVideoId = InvScrStr(m.menuItems[nxt].id)
            m.nowTitle = InvScrStr(m.menuItems[nxt].label)
            m.status.text = "Siguiente video..."
            InvScrRun("dashfiltered", { id: m.currentVideoId })
            return
        end if
        ' Video elegido desde los sugeridos: continúa con el primer sugerido del video actual.
        if m.currentIndex < 0 and InvScrRelatedCount() > 0
            first = m.currentInfo.related[0]
            InvScrPlaySuggested(InvScrStr(first.id), InvScrStr(first.title))
            return
        end if
    end if
    InvScrStopPlayer()
end sub

function InvScrRelatedCount() as Integer
    if m.currentInfo = invalid then return 0
    if type(m.currentInfo.related) <> "roArray" then return 0
    return m.currentInfo.related.Count()
end function

sub InvScrPlaySuggested(id as String, title as String)
    if id = "" then return
    m.memTimer.control = "stop"
    m.currentIndex = -1
    m.currentVideoId = id
    m.nowTitle = title
    m.status.text = "Cargando video sugerido..."
    InvScrRun("dashfiltered", { id: id })
end sub

' El reproductor avisa cuando el usuario elige un video sugerido.
sub OnInvPickVideo()
    pick = m.player.pickVideo
    if type(pick) <> "roAssociativeArray" then return
    if InvScrStr(pick.source) = "queue"
        m.memTimer.control = "stop"
        m.currentIndex = pick.index
        m.currentVideoId = InvScrStr(pick.id)
        m.nowTitle = InvScrStr(pick.title)
        m.status.text = "Cargando video de la lista..."
        InvScrRun("dashfiltered", { id: m.currentVideoId })
        return
    end if
    InvScrPlaySuggested(InvScrStr(pick.id), InvScrStr(pick.title))
end sub

' Cola de reproducción: sólo si el video viene de una playlist. Son los siguientes videos de la lista (máximo 10).
function InvScrQueue() as Object
    cola = []
    if m.mode <> "playlist" or m.currentIndex < 0 then return cola
    i = m.currentIndex + 1
    while i < m.menuItems.Count() and cola.Count() < 10
        it = m.menuItems[i]
        if InvScrStr(it.kind) = "video"
            cola.Push({ id: InvScrStr(it.id), title: InvScrStr(it.title), thumb: InvScrStr(it.thumb), author: InvScrStr(it["sub"]), meta: InvScrStr(it.meta), index: i })
        end if
        i = i + 1
    end while
    return cola
end function

' Carga en segundo plano de videos y listas del canal fijado (al entrar y con «Recargar»).
' Se encadena con un temporizador para no chocar con la tarea de API que aún está terminando.

function InvScrTryBackup() as Boolean
    if m.backupAttempted = true or m.currentVideoId = "" then return false
    m.backupAttempted = true
    PraxiLogWrite("[Praxi][YouTube][Inv] alternativas agotadas; se consulta instancia de respaldo id=" + m.currentVideoId)
    m.status.text = "Probando otra instancia de reproducción..."
    InvScrRun("dashbackup", { id: m.currentVideoId })
    return true
end function

function InvScrRetryNext() as Boolean
    if m.retryIndex < 0 then m.retryIndex = 0
    while m.retryIndex < m.retryQueue.Count()
        alt = m.retryQueue[m.retryIndex]
        m.retryIndex = m.retryIndex + 1
        if type(alt) = "roAssociativeArray" and InvScrStr(alt.url) <> ""
            PraxiLogWrite("[Praxi][YouTube][Inv] fallo de flujo; se prueba alternativa formato=" + UCase(InvScrStr(alt.format)))
            m.status.text = "Reintentando con un formato alternativo..."
            InvScrPlay(InvScrStr(alt.url), InvScrStr(alt.format))
            return true
        end if
    end while
    return false
end function

' Directo con manifiesto filtrado: pide a la tarea propia de directos (invLiveTask) un manifiesto nuevo para el video actual.
sub OnInvLiveTimer()
    if m.currentIsLive <> true or m.player.visible <> true or InvScrStr(m.liveManifestUrl) = "" or InvScrStr(m.currentVideoId) = ""
        m.liveTimer.control = "stop"
        return
    end if
    if m.liveApiTask.state = "run" then return
    m.liveApiTask.request = { action: "dashlive", id: m.currentVideoId, url: m.liveManifestUrl, inst: InvScrStr(m.liveInstance) }
    m.liveApiTask.control = "RUN"
end sub

' Resultado de la actualización: sustituye el manifiesto del servidor local solo si el video sigue siendo el actual.
sub InvScrApplyLive(res as Object)
    if m.currentIsLive <> true or InvScrStr(res.videoId) <> m.currentVideoId then return
    if res.ok = true and InvScrStr(res.xml) <> ""
        m.server.manifestText = InvScrStr(res.xml)
        if InvScrStr(res.localUrl) <> "" then m.liveManifestUrl = InvScrStr(res.localUrl)
        m.liveRefreshFailed = false
        return
    end if
    if m.liveRefreshFailed <> true
        PraxiLogWrite("[Praxi][YouTube][Inv] directo: actualización del manifiesto sin éxito codigo=" + InvScrNumText(res.code))
        m.liveRefreshFailed = true
    end if
end sub

' Resultado de la tarea propia de directos; no pasa por la cola de la pantalla.
sub OnInvLiveResult()
    res = m.liveApiTask.result
    if res = invalid then return
    InvScrApplyLive(res)
end sub

sub OnInvMemTimer()
    InvScrMemLog("video")
end sub

sub OnInvPlayerState()
    st = InvScrStr(m.player.state)
    if st = "" then st = "sin_estado"
    PraxiLogWrite("[Praxi][YouTube][Inv] estado=" + st + " titulo=" + InvScrStr(m.nowTitle) + " codigo=" + m.player.errorCode.ToStr() + " mensaje=" + InvScrStr(m.player.errorMessage))
    if st = "playing" or st = "error" or st = "finished" then m.invBufferTimer.control = "stop"
    if st = "playing"
        if m.streamReachedPlaying <> true then InvScrLogVodRoute("playing")
        m.streamReachedPlaying = true
        PraxiLogWrite("[Praxi][YouTube][Inv] reproduccion confirmada id=" + m.currentVideoId)
        return
    end if
    if st = "finished" and m.streamReachedPlaying <> true
        PraxiLogWrite("[Praxi][YouTube][Inv] finalizacion prematura; el flujo nunca llego a playing id=" + m.currentVideoId)
        InvScrLogVodRoute("finalizacion sin playing")
        if InvScrRetryNext() then return
        if InvScrTryBackup() then return
        m.status.text = "El flujo terminó antes de iniciar la reproducción."
        InvScrStopPlayer()
        return
    end if
    if st = "error"
        ' Protección: ignorar eventos de error si el contexto del video ya fue limpiado
        if InvScrStr(m.nowTitle) = "" then 
            InvScrStopPlayer()
            return
        end if
        InvScrLogVodRoute("error")
        if InvScrRetryNext() then return
        if InvScrTryBackup() then return
        m.status.text = "No se pudo reproducir el video (código " + m.player.errorCode.ToStr() + ")."
        InvScrStopPlayer()
        return
    end if
    if st = "finished"
        if m.currentIsLive
            if InvScrRetryNext() then return
            if InvScrTryBackup() then return
            m.status.text = "La emisión terminó o dejó de estar disponible."
            InvScrStopPlayer()
            return
        end if
        InvScrAfterFinished()
    end if
end sub

' Vigilancia de inicio (build 510): si una fuente no llega a playing en 20 s, pasa a la siguiente alternativa y después a la instancia de respaldo.
sub OnInvBufferTimeout()
    if m.streamReachedPlaying = true then return
    if m.player.visible <> true then return
    if InvScrStr(m.player.state) = "playing" then return
    modelo = ""
    sistema = ""
    dev = CreateObject("roDeviceInfo")
    if dev <> invalid
        modelo = InvScrStr(dev.GetModel())
        sistema = InvScrStr(dev.GetVersion())
    end if
    PraxiLogWrite("[Praxi][YouTube][Inv] sin playing tras 20 s; estado=" + InvScrStr(m.player.state) + " origen=" + InvScrStr(m.bufferAttemptOrigin) + " formato=" + UCase(InvScrStr(m.bufferAttemptFormat)) + " modelo=" + modelo + " sistema=" + sistema)
    InvScrLogVodRoute("sin playing en 20 s")
    if InvScrRetryNext() then return
    if InvScrTryBackup() then return
    m.status.text = "No se pudo iniciar la reproducción. Intenta de nuevo."
    InvScrStopPlayer()
end sub

' ---------- Pestañas: Mis listas y Búsqueda ----------

' La línea de canal ya no se muestra en el módulo; el estado queda vacío salvo errores.
