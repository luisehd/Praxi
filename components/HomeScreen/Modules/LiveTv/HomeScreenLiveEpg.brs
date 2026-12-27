' Servicio EPG de TV en vivo: carga, ciclo de vida y actualización de datos.
' Comparte el contexto m de HomeScreen.

function LiveEpgEnabled() as Boolean
    return true
end function

sub StartLiveEpgIfNeeded()
    if LiveEpgEnabled() <> true then return
    nowSec = CreateObject("roDateTime").AsSeconds()
    if m.liveEpg <> invalid
        ttl = 21600
        if m.liveEpg.ok <> true then ttl = 300
        if nowSec - m.liveEpg.fetchedAt < ttl then return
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
    if names.Count() = 0 then return
    m.liveEpgTask = CreateObject("roSGNode", "LiveEpgTask")
    m.liveEpgTask.ObserveField("result", "OnLiveEpgResult")
    m.liveEpgTask.urls = LiveEpgUrls()
    m.liveEpgTask.channelNames = names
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
        "https://epgshare01.online/epgshare01/epg_ripper_MX1.xml.gz",
        "https://iptv-epg.org/files/epg-mx.xml"
    ]
end function

sub OnLiveEpgResult()
    task = m.liveEpgTask
    m.liveEpgTask = invalid
    if task = invalid then return
    res = task.result
    if res = invalid then return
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

' Muestra el programa actual y los siguientes de la categoría preestablecida activa.
' La tarea ya descargó la guía; cambiar de canal solo consulta la caché en memoria.
sub UpdateLiveTvEpgForItem(item as Object, fullscreen as Boolean, isPreview as Boolean)
    rows = []
    allowed = (item <> invalid and fullscreen <> true and isPreview <> true and m.liveGuideMode = "popular" and m.liveActivePopularCategory <> "" and m.liveFavoritesMode <> true and m.liveSearchProbeMode <> true and m.player <> invalid and m.player.displayMode = "embedded" and m.liveTvScreen <> invalid and m.liveTvScreen.visible = true)
    if allowed and m.liveEpg <> invalid and m.liveEpg.ok = true and m.liveEpg.programs <> invalid
        key = SafeStr(item.name).Trim()
        programmes = m.liveEpg.programs[key]
        nowSec = CreateObject("roDateTime").AsSeconds()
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
            programmeData = m.liveEpg.programs[key]
            prog = invalid
            if type(programmeData) = "roArray"
                nowSec = CreateObject("roDateTime").AsSeconds()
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
    dt = CreateObject("roDateTime")
    dt.FromSeconds(sec)
    dt.ToLocalTime()
    return Right("0" + dt.GetHours().ToStr(), 2) + ":" + Right("0" + dt.GetMinutes().ToStr(), 2)
end function

' Carga la caché popular antes de mostrar el menú: la vista previa lee las listas de aquí.
