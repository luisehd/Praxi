' Servicio EPG de TV en vivo: carga, ciclo de vida y actualización de datos.
' Comparte el contexto m de HomeScreen.

function LiveEpgEnabled() as Boolean
    return true
end function

sub StartLiveEpgIfNeeded()
    if LiveEpgEnabled() <> true then return
    nowSec = PraxiTimeNowEpoch()
    if nowSec <= 0
        if m.liveEpgTimeDeferredLogged <> true
            PraxiProviderLog("TV", "EPG diferido | motivo=hora_internet_no_disponible")
            m.liveEpgTimeDeferredLogged = true
        end if
        return
    end if
    m.liveEpgTimeDeferredLogged = false
    if m.liveEpg <> invalid
        ttl = 21600
        if m.liveEpg.ok <> true then ttl = 300
        if nowSec - m.liveEpg.fetchedAt < ttl then return
    end if
    if m.liveLocalLoaded <> true
        m.liveEpgAwaitingChannels = true
        return
    end if
    if m.liveEpgTask <> invalid then return
    names = []
    seen = {}
    if m.allPortalLiveChannels <> invalid
        for each ch in m.allPortalLiveChannels
            appName = SafeStr(ch.name).Trim()
            if appName <> "" and seen[appName] = invalid
                seen[appName] = true
                names.Push(appName)
            end if
        end for
    end if
    if names.Count() = 0
        m.liveEpgAwaitingChannels = true
        return
    end if
    m.liveEpgAwaitingChannels = false
    m.liveEpgTask = CreateObject("roSGNode", "LiveEpgTask")
    m.liveEpgTask.ObserveField("result", "OnLiveEpgResult")
    m.liveEpgTask.urls = LiveEpgUrls()
    m.liveEpgTask.channelNames = names
    m.liveEpgTask.internetNowEpoch = nowSec
    m.liveEpgTask.control = "RUN"
end sub

' Detiene la descarga del EPG al salir de TV en vivo (build 340), para no retener memoria fuera de la pantalla.
sub StopLiveEpgTask()
    task = m.liveEpgTask
    m.liveEpgTask = invalid
    if task = invalid then return
    task.cancelRequested = true
    task.control = "STOP"
end sub

' Guía XMLTV en uso (build 340): epg-mx.xml, leída por fragmentos (Range) desde LiveEpgTask.
function LiveEpgUrls() as Object
    return [
        "https://iptv-epg.org/files/epg-mx.xml"
    ]
end function

sub OnLiveEpgResult()
    task = m.liveEpgTask
    m.liveEpgTask = invalid
    if task = invalid then return
    res = task.result
    if res = invalid then return
    if res.jsonOnly = true and res.ok <> true
        m.liveEpgAwaitingChannels = true
        PraxiProviderLog("TV", "EPG JSON no disponible; se espera el catálogo de canales para activar el respaldo protegido")
        if m.allPortalLiveChannels <> invalid and m.allPortalLiveChannels.Count() > 0
            StartLiveEpgIfNeeded()
        end if
        return
    end if
    m.liveEpgAwaitingChannels = false
    epgOkText = "no"
    if res.ok = true then epgOkText = "sí"
    PraxiMemLog("EPG recibida · ok=" + epgOkText)
    matchedText = SafeStr(res.matched).Trim()
    guideText = SafeStr(res.guideChannels).Trim()
    fragmentsText = SafeStr(res.fragments).Trim()
    uniqueText = SafeStr(res.uniqueMatches).Trim()
    ambiguousIdsText = SafeStr(res.ambiguousGuideIds).Trim()
    ambiguousApps = 0
    if res.ambiguousChannels <> invalid then ambiguousApps = res.ambiguousChannels.Count()
    PraxiProviderLog("TV", "EPG: ok=" + epgOkText + " · fragmentos=" + fragmentsText + " · canales guía=" + guideText + " · coincidencias únicas=" + uniqueText + " · canales ambiguos=" + ambiguousApps.ToStr() + " · IDs ambiguos=" + ambiguousIdsText + " · canales con programación=" + matchedText)
    m.liveEpg = { programs: res.programs, ambiguousChannels: res.ambiguousChannels, fetchedAt: res.fetchedAt, ok: (res.ok = true) }
    UpdateLivePreviewInfo()
    if m.liveTvScreen <> invalid and m.liveTvScreen.visible = true
        currentIndex = m.liveReconnectIdx
        if currentIndex < 0 or currentIndex >= m.items.Count()
            currentName = ""
            if m.player <> invalid then currentName = LCase(SafeStr(m.player.channelName).Trim())
            if currentName <> ""
                for itemIndex = 0 to m.items.Count() - 1
                    if LCase(SafeStr(m.items[itemIndex].name).Trim()) = currentName
                        currentIndex = itemIndex
                        exit for
                    end if
                end for
            end if
        end if
        if currentIndex >= 0 and currentIndex < m.items.Count()
            UpdateLiveTvEpgForItem(m.items[currentIndex], m.liveFullscreen, false)
        end if
    end if
end sub

function LiveEpgListHas(list as Object, word as String) as Boolean
    for each item in list
        if item = word then return true
    end for
    return false
end function

function LiveEpgCleanPart(value as String) as String
    low = LCase(value)
    low = low.Replace("á", "a")
    low = low.Replace("é", "e")
    low = low.Replace("í", "i")
    low = low.Replace("ó", "o")
    low = low.Replace("ú", "u")
    low = low.Replace("ü", "u")
    low = low.Replace("ñ", "n")
    low = low.Replace("latinoamerica", "latin america")
    low = CreateObject("roRegex", "\(\s*[0-9]{3,4}\s*p\s*\)", "i").ReplaceAll(low, " ")
    low = CreateObject("roRegex", "\[[^\]]*\]", "").ReplaceAll(low, " ")
    low = CreateObject("roRegex", "[^a-z0-9]+", "").ReplaceAll(low, " ")
    words = CreateObject("roRegex", "\s+", "").Split(low.Trim())
    clean = []
    index = 0
    while index < words.Count()
        word = words[index]
        if word = "latin" and index + 1 < words.Count() and words[index + 1] = "america"
            index = index + 2
        else if LiveEpgListHas(["mexico", "mex", "mx", "hd", "sd", "fhd", "uhd", "4k", "canal", "channel", "de", "la", "el", "los", "las", "y"], word)
            index = index + 1
        else
            clean.Push(word)
            index = index + 1
        end if
    end while
    if clean.Count() = 0 then return ""
    last = clean.Count() - 1
    if clean[last] = "tv" and not (clean.Count() >= 2 and clean[clean.Count() - 2] = "mvs")
        clean.Pop()
    end if
    out = ""
    for each word in clean
        if out <> "" then out = out + " "
        out = out + word
    end for
    return out
end function

function LiveEpgCleanName(value as String) as String
    raw = value
    parts = CreateObject("roRegex", ",", "").Split(raw)
    cleanParts = []
    for each part in parts
        cleanParts.Push(LiveEpgCleanPart(part))
    end for
    if cleanParts.Count() > 1
        same = true
        for i = 1 to cleanParts.Count() - 1
            if cleanParts[i] <> cleanParts[0] then same = false
        end for
        if same then return cleanParts[0]
    end if
    out = ""
    for each part in cleanParts
        if part <> ""
            if out <> "" then out = out + " "
            out = out + part
        end if
    end for
    return out
end function

function LiveEpgCanonicalId(value as String) as String
    clean = LiveEpgCleanName(value)
    if clean = "" then return ""
    return "praxi:" + CreateObject("roRegex", "\s+", "").ReplaceAll(clean, "_")
end function

function LiveEpgProgrammesForName(name as String) as Dynamic
    if m.liveEpg = invalid or m.liveEpg.programs = invalid then return invalid
    programmes = m.liveEpg.programs[name.Trim()]
    if programmes = invalid
        canonicalId = LiveEpgCanonicalId(name)
        if canonicalId <> "" then programmes = m.liveEpg.programs[canonicalId]
    end if
    return programmes
end function

' Muestra el programa actual y los siguientes de la categoría preestablecida activa.
' La tarea ya descargó la guía; cambiar de canal solo consulta la caché en memoria.
sub UpdateLiveTvEpgForItem(item as Object, fullscreen as Boolean, isPreview as Boolean)
    rows = []
    allowed = (item <> invalid and fullscreen <> true and isPreview <> true and m.liveGuideMode = "popular" and m.liveActivePopularCategory <> "" and m.liveFavoritesMode <> true and m.liveSearchProbeMode <> true and m.player <> invalid and m.player.displayMode = "embedded" and m.liveTvScreen <> invalid and m.liveTvScreen.visible = true)
    if allowed and m.liveEpg <> invalid and m.liveEpg.ok = true and m.liveEpg.programs <> invalid
        key = SafeStr(item.name).Trim()
        programmes = LiveEpgProgrammesForName(key)
        nowSec = PraxiTimeNowEpoch()
        if type(programmes) = "roArray"
            for each programme in programmes
                if programme <> invalid and programme.stop > nowSec and programme.start <= nowSec + 7200 and rows.Count() < 3
                    rows.Push({ time: EpgClock(programme.start) + " - " + EpgClock(programme.stop), title: SafeStr(programme.title) })
                end if
            end for
        else if type(programmes) = "roAssociativeArray"
            if programmes.stop > nowSec
                rows.Push({ time: EpgClock(programmes.start) + " - " + EpgClock(programmes.stop), title: SafeStr(programmes.title) })
            end if
        end if
    end if
    if m.liveTvScreen <> invalid then m.liveTvScreen.epgRows = rows
end sub

' Textos del panel de vista previa (build 340): solo el título del programa en curso, si la guía lo tiene para este canal.
' Sin coincidencia en la guía, el texto queda vacío. Sin hora, sin barra de progreso y sin texto de fuente.
sub UpdateLivePreviewInfo()
    if m.player = invalid then return
    item = m.livePreviewItem
    info = ""
    timeText = ""
    progress = 0.0
    sourceText = ""
    if item <> invalid
        info = SafeStr(item.name)
        if LiveEpgEnabled() = true and m.liveEpg <> invalid and m.liveEpg.programs <> invalid and m.liveEpg.ok = true
            key = SafeStr(item.name).Trim()
            programmeData = LiveEpgProgrammesForName(key)
            prog = invalid
            if type(programmeData) = "roArray"
                nowSec = PraxiTimeNowEpoch()
                for each candidate in programmeData
                    if candidate <> invalid and nowSec >= candidate.start and nowSec < candidate.stop
                        prog = candidate
                        exit for
                    end if
                end for
            else if type(programmeData) = "roAssociativeArray"
                prog = programmeData
            end if
            matchState = "sin coincidencia"
            if prog <> invalid
                info = SafeStr(prog.title)
                matchState = "coincidencia única"
            else if m.liveEpg.ambiguousChannels <> invalid and m.liveEpg.ambiguousChannels[key] = true
                matchState = "asociación ambigua"
            end if
            diagKey = key + "|" + matchState
            if diagKey <> m.liveEpgPreviewDiagKey
                PraxiProviderLog("TV", "EPG vista previa | canal=" + key + " | estado=" + matchState)
                m.liveEpgPreviewDiagKey = diagKey
            end if
        end if
    end if
    countText = ""
    categoryId = SafeStr(m.livePreviewCategoryId)
    if categoryId <> "" and m.liveChannelsByCategory <> invalid
        channels = m.liveChannelsByCategory[categoryId]
        if channels <> invalid then countText = channels.Count().ToStr() + " canales"
    end if
    m.player.previewInfo = info
    m.player.previewTime = timeText
    m.player.previewProgress = progress
    m.player.previewSource = sourceText
    m.player.previewCount = countText
end sub

function EpgClock(sec as Integer) as String
    parts = PraxiTimeCdmxParts(sec)
    return PraxiTimePad(parts.hour, 2) + ":" + PraxiTimePad(parts.minute, 2)
end function

' Carga la caché popular antes de mostrar el menú: la vista previa lee las listas de aquí.
