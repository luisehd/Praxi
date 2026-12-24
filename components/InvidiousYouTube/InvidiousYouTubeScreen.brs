' Pantalla de YouTube con Invidious (build 353): canal fijado por perfil, videos y listas públicas.
' Sin sesión. Lo que se guarda es sólo el canal fijado (id y handle) en la sección del perfil activo.

sub init()
    m.title = m.top.FindNode("invTitle")
    m.status = m.top.FindNode("invStatus")
    m.list = m.top.FindNode("invList")
    m.player = m.top.FindNode("invPlayer")
    m.keyboard = m.top.FindNode("invKeyboard")
    m.apiTask = m.top.FindNode("invApiTask")
    m.server = m.top.FindNode("invServer")
    m.memTimer = m.top.FindNode("memTimer")
    m.invLoadTimer = m.top.FindNode("invLoadTimer")
    m.retryUrl = ""
    m.retryDone = false
    m.stack = []
    m.menuItems = []
    m.mode = ""
    m.channel = invalid
    m.profileId = ""
    m.pendingAction = ""
    m.pendingHandle = ""
    m.nowTitle = ""
    m.currentIndex = -1
    m.currentVideoId = ""
    m.currentInfo = invalid
    m.list.ObserveField("itemSelected", "OnInvListSelected")
    m.keyboard.ObserveField("result", "OnInvKeyboardResult")
    m.apiTask.ObserveField("result", "OnInvApiResult")
    m.player.ObserveField("state", "OnInvPlayerState")
    m.player.ObserveField("pickVideo", "OnInvPickVideo")
    m.memTimer.ObserveField("fire", "OnInvMemTimer")
    m.invLoadTimer.ObserveField("fire", "OnInvLoadTimer")
    m.bgLoad = false
    m.loadNext = ""
    m.cacheVideos = invalid
    m.cachePlaylists = invalid
end sub

function InvScrStr(val as Dynamic) as String
    if val = invalid then return ""
    if GetInterface(val, "ifString") <> invalid then return val
    return ""
end function

function Open() as Boolean
    m.profileId = PraxiYouTubeActiveProfileId()
    m.channel = PraxiInvChannelRead(m.profileId)
    InvScrMemLog("entrar")
    InvScrStartServer()
    InvScrShowMainMenu()
    InvScrStartLoad()
    return true
end function

function Close() as Boolean
    InvScrStopAll()
    InvScrStopServer()
    InvScrMemLog("salir")
    m.top.action = "close"
    return true
end function

sub InvScrStopAll()
    m.apiTask.control = "STOP"
    m.memTimer.control = "stop"
    m.invLoadTimer.control = "stop"
    m.bgLoad = false
    m.player.CallFunc("HaltStream")
    m.player.visible = false
    m.keyboard.visible = false
    m.pendingAction = ""
end sub

sub InvScrSetItems(items as Object)
    m.menuItems = items
    ' Si alguna fila trae miniatura, la lista usa filas altas (400x225); si no, filas de texto como antes.
    conMiniatura = false
    for each it in items
        if InvScrStr(it.thumb) <> "" then conMiniatura = true
    end for
    if conMiniatura
        m.list.itemSize = [1680, 240]
        m.list.numRows = 3
    else
        m.list.itemSize = [1680, 70]
        m.list.numRows = 10
    end if
    content = CreateObject("roSGNode", "ContentNode")
    for each it in items
        row = content.CreateChild("ContentNode")
        if InvScrStr(it.thumb) <> ""
            row.HDPosterUrl = InvScrStr(it.thumb)
            row.title = InvScrStr(it.title)
            row.shortDescriptionLine1 = InvScrStr(it.sub)
        else
            row.title = it.label
        end if
    end for
    m.list.content = content
    m.list.SetFocus(true)
end sub

sub InvScrShowMainMenu()
    m.stack = []
    m.mode = "menu"
    m.title.text = "YouTube"
    items = []
    if m.profileId = ""
        m.status.text = "No hay perfil activo. Crea o selecciona un perfil en Praxi."
        items.Push({ kind: "back", label: "Volver", id: "" })
    else if m.channel = invalid
        m.status.text = "Fija tu canal de YouTube para ver sus videos y listas públicas. No necesitas iniciar sesión."
        items.Push({ kind: "pin", label: "Fijar canal de YouTube", id: "" })
        items.Push({ kind: "back", label: "Volver", id: "" })
    else
        m.status.text = "Canal fijado: " + InvScrStr(m.channel.handle)
        items.Push({ kind: "videos", label: "Videos del canal", id: "" })
        items.Push({ kind: "lists", label: "Listas públicas", id: "" })
        items.Push({ kind: "reload", label: "Recargar canal y listas", id: "" })
        items.Push({ kind: "pin", label: "Cambiar canal", id: "" })
        items.Push({ kind: "unpin", label: "Quitar canal", id: "" })
        items.Push({ kind: "back", label: "Volver", id: "" })
    end if
    InvScrSetItems(items)
end sub

sub InvScrPushCurrent()
    m.stack.Push({ title: InvScrStr(m.title.text), items: m.menuItems, mode: m.mode })
end sub

sub InvScrPop()
    prev = m.stack.Pop()
    m.mode = prev.mode
    m.title.text = prev.title
    InvScrSetItems(prev.items)
end sub

sub InvScrShowList(title as String, results as Object, mode as String)
    InvScrPushCurrent()
    m.mode = mode
    m.title.text = title
    items = []
    for each r in results
        label = InvScrStr(r.title)
        if InvScrStr(r.sub) <> "" then label = label + "  ·  " + InvScrStr(r.sub)
        items.Push({ kind: InvScrStr(r.kind), label: label, id: InvScrStr(r.id), thumb: InvScrStr(r.thumb), title: InvScrStr(r.title), sub: InvScrStr(r.sub), meta: InvScrStr(r.meta) })
    end for
    if items.Count() = 0
        m.status.text = "No hay resultados públicos en esta lista."
    else
        m.status.text = ""
    end if
    InvScrSetItems(items)
end sub

sub InvScrRun(action as String, data as Object)
    if m.apiTask.state = "run" then return
    m.pendingAction = action
    req = { action: action, channelId: "", id: "", input: "", wantXml: false }
    ' El manifiesto del servidor local sólo se pide cuando la opción de depuración está activa.
    if action = "dashfiltered" then req.wantXml = InvScrLocalServerOn()
    if data.channelId <> invalid then req.channelId = InvScrStr(data.channelId)
    if data.id <> invalid then req.id = InvScrStr(data.id)
    if data.input <> invalid then req.input = InvScrStr(data.input)
    m.status.text = "Consultando la instancia..."
    m.apiTask.request = req
    m.apiTask.control = "RUN"
end sub

sub OnInvListSelected(event as Object)
    idx = event.GetData()
    if idx = invalid or idx < 0 or idx >= m.menuItems.Count() then return
    it = m.menuItems[idx]
    kind = InvScrStr(it.kind)
    if m.bgLoad = true and (kind = "videos" or kind = "lists" or kind = "reload")
        m.status.text = "Espera, cargando videos y listas del canal..."
        return
    end if
    if kind = "back"
        Close()
    else if kind = "reload"
        InvScrStartLoad()
    else if kind = "pin"
        m.keyboard.CallFunc("Open", "")
        m.keyboard.SetFocus(true)
    else if kind = "unpin"
        PraxiInvChannelClear(m.profileId)
        m.channel = invalid
        m.cacheVideos = invalid
        m.cachePlaylists = invalid
        InvScrShowMainMenu()
        m.status.text = "Canal quitado."
    else if kind = "videos"
        m.nowTitle = "Videos del canal"
        if m.cacheVideos <> invalid
            InvScrShowList(m.nowTitle, m.cacheVideos, "videos")
        else
            InvScrRun("videos", { channelId: m.channel.id })
        end if
    else if kind = "lists"
        m.nowTitle = "Listas públicas"
        if m.cachePlaylists <> invalid
            InvScrShowList(m.nowTitle, m.cachePlaylists, "playlists")
        else
            InvScrRun("playlists", { channelId: m.channel.id })
        end if
    else if kind = "playlist"
        m.nowTitle = InvScrStr(it.label)
        InvScrRun("playlist", { id: it.id })
    else if kind = "video"
        m.currentIndex = idx
        m.currentVideoId = InvScrStr(it.id)
        m.nowTitle = InvScrStr(it.label)
        InvScrRun("dashfiltered", { id: it.id })
    end if
end sub

sub OnInvKeyboardResult()
    res = m.keyboard.result
    if res = invalid then return
    m.list.SetFocus(true)
    if res.accepted <> true
        m.status.text = "Cambio de canal cancelado."
        return
    end if
    text = InvScrStr(res.text).Trim()
    if text = ""
        m.status.text = "Escribe un handle o un ID de canal."
        return
    end if
    m.pendingHandle = text
    InvScrRun("resolve", { input: text })
end sub

sub OnInvApiResult()
    res = m.apiTask.result
    if res = invalid then return
    if m.bgLoad = true
        InvScrHandleLoad(res)
        return
    end if
    if res.ok <> true
        m.status.text = InvScrStr(res.error)
        return
    end if
    if res.action = "resolve"
        InvScrSaveChannel(InvScrStr(res.channelId))
    else if res.action = "dashfiltered"
        InvScrPlayFiltered(res)
    else if res.action = "videos"
        InvScrShowList(m.nowTitle, res.items, "videos")
    else if res.action = "playlists"
        InvScrShowList(m.nowTitle, res.items, "playlists")
    else if res.action = "playlist"
        InvScrShowList(m.nowTitle, res.items, "playlist")
    end if
end sub

sub InvScrSaveChannel(channelId as String)
    if channelId = ""
        m.status.text = "No se pudo resolver el canal."
        return
    end if
    ch = { id: channelId, handle: m.pendingHandle, name: m.pendingHandle }
    if PraxiInvChannelWrite(m.profileId, ch) <> true
        m.status.text = "No se pudo guardar el canal."
        return
    end if
    m.channel = ch
    InvScrShowMainMenu()
    InvScrStartLoad()
end sub

sub InvScrPlay(url as String)
    if url = ""
        m.status.text = "No hay URL de reproducción."
        return
    end if
    print "[Praxi][YouTube][Inv] reproduce titulo=" + InvScrStr(m.nowTitle) + " host=" + InvScrHostOf(url)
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
    args = { url: url, title: InvScrStr(m.nowTitle), userAgent: ua, videoId: InvScrStr(m.currentVideoId), profileId: InvScrStr(m.profileId), description: desc, related: related, queue: queue, length: secs }
    m.player.visible = true
    m.memTimer.control = "start"
    m.player.CallFunc("PlayStream", args)
end sub

function InvScrHostOf(url as String) as String
    parts = url.Split("/")
    if parts.Count() >= 3 then return parts[2]
    return ""
end function

sub InvScrStopPlayer()
    m.memTimer.control = "stop"
    m.player.CallFunc("HaltStream")
    m.player.visible = false
    m.list.SetFocus(true)
end sub

sub InvScrStartServer()
    if m.server.state <> "run" and InvScrLocalServerOn()
        m.server.stopRequested = false
        m.server.control = "RUN"
    end if
end sub

sub InvScrStopServer()
    m.server.stopRequested = true
end sub

' Orden de arranque (build 391): URL directa primero; si falla, reintento con la URL de la instancia (local=true).
sub InvScrPlayFiltered(res as Object)
    m.retryUrl = InvScrStr(res.url)
    m.retryDone = false
    m.currentInfo = { title: InvScrStr(res.title), description: InvScrStr(res.description), related: res.related, queue: InvScrQueue(), length: res.length }
    xmlText = InvScrStr(res.xml)
    direct = InvScrStr(res.directUrl)
    if direct = "" then direct = InvScrStr(res.url)
    if InvScrLocalServerOn() and xmlText <> "" and m.server.listening = true
        m.server.manifestText = xmlText
        InvScrPlay("http://127.0.0.1:8899/dash.mpd")
    else
        InvScrPlay(direct)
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
    ' Predeterminado: activado (como en Playlet). Sólo se desactiva si el usuario lo guardó en false.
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
sub InvScrStartLoad()
    m.cacheVideos = invalid
    m.cachePlaylists = invalid
    m.bgLoad = false
    if m.channel = invalid then return
    m.bgLoad = true
    m.loadNext = "videos"
    m.status.text = "Cargando videos y listas del canal..."
    m.invLoadTimer.control = "stop"
    m.invLoadTimer.control = "start"
end sub

sub OnInvLoadTimer()
    if m.bgLoad <> true or m.channel = invalid then return
    InvScrRun(m.loadNext, { channelId: InvScrStr(m.channel.id) })
end sub

sub InvScrHandleLoad(res as Object)
    if res.ok <> true
        m.bgLoad = false
        m.status.text = "No se pudo cargar el canal: " + InvScrStr(res.error)
        return
    end if
    if res.action = "videos"
        m.cacheVideos = res.items
        m.loadNext = "playlists"
        m.invLoadTimer.control = "stop"
        m.invLoadTimer.control = "start"
        return
    end if
    if res.action = "playlists"
        m.cachePlaylists = res.items
        m.bgLoad = false
        if m.mode = "menu" then InvScrShowMainMenu()
        m.status.text = "Canal: " + InvScrStr(m.channel.handle) + "  ·  " + m.cacheVideos.Count().ToStr() + " videos  ·  " + m.cachePlaylists.Count().ToStr() + " listas"
    end if
end sub

function InvScrRetryDirect() as Boolean
    if m.retryDone = true or m.retryUrl = "" then return false
    m.retryDone = true
    print "[Praxi][YouTube][Inv] reintento con la URL de la instancia (local=true) tras error."
    m.status.text = "Reintentando con la fuente alterna..."
    InvScrPlay(m.retryUrl)
    return true
end function

sub OnInvMemTimer()
    InvScrMemLog("video")
end sub

sub OnInvPlayerState()
    st = InvScrStr(m.player.state)
    print "[Praxi][YouTube][Inv] estado=" + st + " titulo=" + InvScrStr(m.nowTitle) + " codigo=" + m.player.errorCode.ToStr() + " mensaje=" + InvScrStr(m.player.errorMessage)
    if st = "error"
        if InvScrRetryDirect() then return
    end if
    if st = "finished"
        InvScrAfterFinished()
    else if st = "error"
        m.status.text = "No se pudo reproducir el video (código " + m.player.errorCode.ToStr() + ")."
        InvScrStopPlayer()
    end if
end sub

function OnKeyEvent(key as String, press as Boolean) as Boolean
    if press <> true then return false
    if m.player.visible = true
        if key = "back"
            InvScrStopPlayer()
            return true
        end if
        return false
    end if
    if key = "back"
        if m.keyboard.visible = true then return false
        if m.stack.Count() > 0
            InvScrPop()
            return true
        end if
        Close()
        return true
    end if
    return false
end function
