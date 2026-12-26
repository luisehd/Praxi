' Coordinación de reproducción de YouTube/Invidious: flujos, servidor local, alternativas y autoplay.
' Comparte el contexto m de PraxiYouTubeScreen.

sub InvScrPlaybackInitialize()
    m.serverRestartPending = false
    m.server.ObserveField("state", "OnInvServerState")
    m.retryQueue = []
    m.retryIndex = 0
    m.streamReachedPlaying = false
    m.backupAttempted = false
    m.player.ObserveField("state", "OnInvPlayerState")
    m.player.ObserveField("pickVideo", "OnInvPickVideo")
    m.memTimer.ObserveField("fire", "OnInvMemTimer")
end sub


sub InvScrPlay(url as String, streamFormat as String)
    m.streamReachedPlaying = false
    if url = ""
        m.status.text = "No hay URL de reproducción."
        return
    end if
    print "[Praxi][YouTube][Inv] reproduce titulo=" + InvScrStr(m.nowTitle) + " formato=" + UCase(streamFormat)
    ua = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36"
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
    m.player.CallFunc("PlayStream", args)
end sub

sub InvScrStopPlayer()
    m.memTimer.control = "stop"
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

sub OnInvServerState(event as Object)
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

' Prioridad de reproducción: HLS de Invidious; DASH directo y manifiesto local como alternativas.
sub InvScrPlayFiltered(res as Object)
    m.retryQueue = []
    m.retryIndex = 0
    if res.backupAttempted = true or InvScrStr(res.instance) = "https://invidious.nerdvpn.de" then m.backupAttempted = true
    if InvScrStr(m.nowTitle) = "" then m.nowTitle = InvScrStr(res.title)
    m.currentIsLive = (res.isLive = true)
    liveLength = res.length
    if m.currentIsLive then liveLength = 0
    m.currentInfo = { title: InvScrStr(res.title), description: InvScrStr(res.description), related: res.related, queue: InvScrQueue(), length: liveLength }
    xmlText = InvScrStr(res.xml)
    hls = InvScrStr(res.hlsUrl)
    direct = InvScrStr(res.directUrl)
    localUrl = InvScrStr(res.localUrl)
    if direct = "" then direct = InvScrStr(res.url)
    localReady = (not m.currentIsLive and InvScrLocalServerOn() and xmlText <> "" and m.server.listening = true)
    localManifest = "http://127.0.0.1:8899/dash.mpd"
    if localReady then m.server.manifestText = xmlText

    if m.currentIsLive
        if hls <> ""
            InvScrPlay(hls, "hls")
        else if localUrl <> ""
            ' Directo sin HLS: primero local=true (Invidious sirve los segmentos); luego el enlace directo original.
            print "[Praxi][YouTube][Inv] emisión DASH: primer intento con local=true."
            InvScrRetryAdd(direct, "dash", localUrl)
            InvScrPlay(localUrl, "dash")
        else if direct <> ""
            InvScrPlay(direct, "dash")
        else
            m.status.text = "La emisión no tiene un flujo HLS o DASH válido."
        end if
        return
    end if

    if hls <> ""
        InvScrRetryAdd(direct, "dash", hls)
        if localReady
            InvScrRetryAdd(localManifest, "dash", hls)
        else
            InvScrRetryAdd(localUrl, "dash", hls)
        end if
        InvScrPlay(hls, "hls")
        return
    end if

    if localReady
        InvScrRetryAdd(direct, "dash", localManifest)
        InvScrRetryAdd(localUrl, "dash", localManifest)
        InvScrPlay(localManifest, "dash")
    else
        InvScrRetryAdd(localUrl, "dash", direct)
        InvScrPlay(direct, "dash")
    end if
end sub

sub InvScrMemLog(etapa as String)
    mon = CreateObject("roAppMemoryMonitor")
    if mon = invalid then return
    print "[Praxi][YouTube][Inv][MEM] " + etapa + " disponible=" + InvScrNumText(mon.GetChannelAvailableMemory()) + " KB uso=" + InvScrNumText(mon.GetMemoryLimitPercent()) + "%"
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
            cola.Push({ id: InvScrStr(it.id), title: InvScrStr(it.title), thumb: InvScrStr(it.thumb), author: InvScrStr(it.sub), meta: InvScrStr(it.meta), index: i })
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
    print "[Praxi][YouTube][Inv] alternativas agotadas; se consulta instancia de respaldo id=" + m.currentVideoId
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
            print "[Praxi][YouTube][Inv] fallo de flujo; se prueba alternativa formato=" + UCase(InvScrStr(alt.format))
            m.status.text = "Reintentando con un formato alternativo..."
            InvScrPlay(InvScrStr(alt.url), InvScrStr(alt.format))
            return true
        end if
    end while
    return false
end function

sub OnInvMemTimer()
    InvScrMemLog("video")
end sub

sub OnInvPlayerState()
    st = InvScrStr(m.player.state)
    print "[Praxi][YouTube][Inv] estado=" + st + " titulo=" + InvScrStr(m.nowTitle) + " codigo=" + m.player.errorCode.ToStr() + " mensaje=" + InvScrStr(m.player.errorMessage)
    if st = "playing"
        m.streamReachedPlaying = true
        print "[Praxi][YouTube][Inv] reproduccion confirmada id=" + m.currentVideoId
        return
    end if
    if st = "finished" and m.streamReachedPlaying <> true
        print "[Praxi][YouTube][Inv] finalizacion prematura; el flujo nunca llego a playing id=" + m.currentVideoId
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

' ---------- Pestañas: Mis listas y Búsqueda ----------

' La línea de canal ya no se muestra en el módulo; el estado queda vacío salvo errores.
