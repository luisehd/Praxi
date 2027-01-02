' Módulo HomeScreen: TV en vivo: favoritos y su editor.
' Comparte el contexto m del componente HomeScreen; no es un componente SceneGraph autónomo.

function LiveFavoriteRegion(channel as Object) as String
    if channel = invalid then return ""
    channelId = SafeStr(channel.id)
    lastColon = 0
    for i = 1 to Len(channelId)
        if Mid(channelId, i, 1) = ":" then lastColon = i
    end for
    if lastColon > 0 and lastColon < Len(channelId)
        region = LCase(Mid(channelId, lastColon + 1).Trim())
        if Left(channelId, 4) = "all:" or Left(channelId, 8) = "popular:"
            return region
        end if
        tvgId = SafeStr(channel.tvgId)
        if tvgId <> "" and Left(channelId, Len(tvgId) + 1) = tvgId + ":"
            return region
        end if
        for each known in ["mexico", "argentina", "colombia", "chile", "peru", "venezuela", "ecuador", "usa", "spain", "dominican_republic", "el_salvador", "guatemala", "honduras", "costa_rica", "panama", "uruguay", "paraguay", "bolivia", "brazil", "nicaragua", "cuba", "puerto_rico", "latin_america_south", "latin_america", "central_america", "south_america", "north_america", "latino", "latam"]
            if region = known then return region
        end for
    end if
    return LCase(SafeStr(channel.countryCode).Trim())
end function

function LiveFavoriteNormalizeName(value as String) as String
    low = LCase(value.Trim())
    for each quality in [" hd ", " sd ", " fhd ", " uhd ", " 4k ", " 1080p ", " 720p ", " 2160p "]
        low = low.Replace(quality, " ")
    end for
    low = low.Replace(" hd", " ").Replace(" sd", " ").Replace(" fhd", " ").Replace(" uhd", " ").Replace(" 4k", " ").Replace(" 1080p", " ").Replace(" 720p", " ").Replace(" 2160p", " ")
    low = low.Replace("á", "a").Replace("é", "e").Replace("í", "i").Replace("ó", "o").Replace("ú", "u").Replace("ü", "u").Replace("ñ", "n")
    regions = ["latin america south", "latin america", "central america", "south america", "north america", "latino", "latam", "mexico", "argentina", "colombia", "chile", "peru", "venezuela", "ecuador", "usa", "spain", "espana", "guatemala", "honduras", "el salvador", "costa rica", "panama", "dominican republic", "republica dominicana", "uruguay", "paraguay", "bolivia", "brasil", "brazil", "nicaragua", "cuba", "puerto rico"]
    for each regionSuffix in regions
        suffix = " " + regionSuffix
        if Right(low, Len(suffix)) = suffix
            low = Left(low, Len(low) - Len(suffix)).Trim()
            exit for
        end if
    end for
    for each separator in ["-", "_", ".", "(", ")", "[", "]", ":", "/", "|", ",", "&"]
        low = low.Replace(separator, " ")
    end for
    normalized = ""
    for each token in low.Tokenize(" ")
        word = token.Trim()
        if word <> "" and word <> "hd" and word <> "sd" and word <> "fhd" and word <> "uhd" and word <> "4k" and word <> "1080p" and word <> "720p" and word <> "2160p"
            if normalized <> "" then normalized = normalized + " "
            normalized = normalized + word
        end if
    end for
    if normalized = "sony" then normalized = "sony channel"
    return normalized.Trim()
end function

function LiveFavoriteKey(channel as Object) as String
    if channel = invalid then return ""
    if channel._snapshotIndex <> invalid
        overlayKey = SafeStr(LiveChannelStateGet(Int(channel._snapshotIndex), "favoriteKey", ""))
        if overlayKey <> "" then return overlayKey
    end if
    savedKey = SafeStr(channel._favoriteKey)
    if savedKey <> "" then return savedKey
    region = LiveFavoriteRegion(channel)
    name = LiveFavoriteNormalizeName(SafeStr(channel.name))
    if name <> "" then return "name:" + name + ":" + region
    tvgId = LCase(SafeStr(channel.tvgId).Trim())
    if tvgId = "" then tvgId = LCase(SafeStr(channel.channelCode))
    if tvgId = "" then return ""
    return "id:" + tvgId + ":" + region
end function

function LiveFavoriteIsInactive(channel as Object) as Boolean
    if channel = invalid then return false
    if channel._snapshotIndex <> invalid
        return LiveChannelStateGet(Int(channel._snapshotIndex), "favoriteInactive", false) = true
    end if
    syntheticKey = "favorite|" + LiveFavoriteKey(channel)
    return LiveSyntheticStateGet(syntheticKey, "favoriteInactive", false) = true
end function

sub LiveFavoriteSetInactive(channel as Object, inactive as Boolean)
    if channel = invalid then return
    if channel._snapshotIndex <> invalid
        LiveChannelStateSet(Int(channel._snapshotIndex), "favoriteInactive", inactive)
    else
        syntheticKey = "favorite|" + LiveFavoriteKey(channel)
        LiveSyntheticStateSet(syntheticKey, "favoriteInactive", inactive)
    end if
end sub

function LiveFavoriteRecordFromChannel(channel as Object) as Object
    if channel = invalid then return invalid
    key = LiveFavoriteKey(channel)
    if key = "" then return invalid
    return {
        favoriteKey: key,
        name: SafeStr(channel.name),
        tvgId: SafeStr(channel.tvgId),
        region: LiveFavoriteRegion(channel),
        groupTitle: SafeStr(channel.groupTitle),
        categoryName: SafeStr(channel.categoryName),
        countryCode: SafeStr(channel.countryCode),
        logo: LiveChannelEffectiveImageUrl(channel)
    }
end function

function LiveFavoritesLoad() as Object
    out = []
    reg = PraxiProfileSection()
    if reg = invalid then return out
    count = Val(SafeStr(reg.Read("tv.favorites.count")))
    if count < 0 then count = 0
    for i = 0 to count - 1
        prefix = "tv.favorites.item_" + i.ToStr() + "_"
        key = SafeStr(reg.Read(prefix + "key"))
        name = SafeStr(reg.Read(prefix + "name"))
        if key <> "" and name <> ""
            out.Push({
                favoriteKey: key,
                name: name,
                tvgId: SafeStr(reg.Read(prefix + "tvgId")),
                region: SafeStr(reg.Read(prefix + "region")),
                groupTitle: SafeStr(reg.Read(prefix + "groupTitle")),
                categoryName: SafeStr(reg.Read(prefix + "categoryName")),
                countryCode: SafeStr(reg.Read(prefix + "countryCode")),
                logo: SafeStr(reg.Read(prefix + "logo"))
            })
        end if
    end for
    return out
end function

sub LiveFavoritesSave(records as Object)
    if records = invalid then return
    reg = PraxiProfileSection()
    if reg = invalid then return
    oldCount = Val(SafeStr(reg.Read("tv.favorites.count")))
    if oldCount < 0 then oldCount = 0
    for i = 0 to records.Count() - 1
        prefix = "tv.favorites.item_" + i.ToStr() + "_"
        record = records[i]
        reg.Write(prefix + "key", SafeStr(record.favoriteKey))
        reg.Write(prefix + "name", SafeStr(record.name))
        reg.Write(prefix + "tvgId", SafeStr(record.tvgId))
        reg.Write(prefix + "region", SafeStr(record.region))
        reg.Write(prefix + "groupTitle", SafeStr(record.groupTitle))
        reg.Write(prefix + "categoryName", SafeStr(record.categoryName))
        reg.Write(prefix + "countryCode", SafeStr(record.countryCode))
        reg.Write(prefix + "logo", SafeStr(record.logo))
    end for
    if oldCount > records.Count()
        for i = records.Count() to oldCount - 1
            prefix = "tv.favorites.item_" + i.ToStr() + "_"
            reg.Delete(prefix + "key")
            reg.Delete(prefix + "name")
            reg.Delete(prefix + "tvgId")
            reg.Delete(prefix + "region")
            reg.Delete(prefix + "groupTitle")
            reg.Delete(prefix + "categoryName")
            reg.Delete(prefix + "countryCode")
            reg.Delete(prefix + "logo")
        end for
    end if
    reg.Write("tv.favorites.count", records.Count().ToStr())
    reg.Flush()
end sub

function LiveFavoriteFindIndex(records as Object, key as String) as Integer
    if records = invalid or key = "" then return -1
    for i = 0 to records.Count() - 1
        if SafeStr(records[i].favoriteKey) = key then return i
    end for
    return -1
end function

function LiveFavoriteMatches(record as Object, channel as Object) as Boolean
    if record = invalid or channel = invalid then return false
    favoriteRegion = LCase(SafeStr(record.region))
    channelRegion = LiveFavoriteRegion(channel)
    if favoriteRegion <> "" and channelRegion <> "" and favoriteRegion <> channelRegion then return false
    favoriteId = LCase(SafeStr(record.tvgId).Trim())
    channelId = LCase(SafeStr(channel.tvgId).Trim())
    if favoriteId <> "" and channelId <> "" and favoriteId = channelId then return true
    return LiveFavoriteNormalizeName(SafeStr(record.name)) = LiveFavoriteNormalizeName(SafeStr(channel.name))
end function

function LiveFavoritesFindCurrentChannel(record as Object) as Object
    if record = invalid then return invalid
    sourceChannels = m.liveFavoritesSourceChannels
    if sourceChannels = invalid
        if m.livePublishedCatalogSnapshotRef <> invalid then sourceChannels = m.livePublishedCatalogSnapshotRef.channels
    end if
    if sourceChannels <> invalid
        if sourceChannels.Count() = 0
            if m.livePublishedCatalogSnapshotRef <> invalid then sourceChannels = m.livePublishedCatalogSnapshotRef.channels
        end if
    end if
    if sourceChannels = invalid or (sourceChannels <> invalid and sourceChannels.Count() = 0)
        if m.liveSourceCache <> invalid and m.liveSourceCache.DoesExist("popular")
            publishedCache = m.liveSourceCache["popular"]
            if publishedCache <> invalid then sourceChannels = publishedCache.channels
        end if
    end if
    if sourceChannels = invalid then sourceChannels = m.allPortalLiveChannels
    if sourceChannels = invalid then return invalid
    fallback = invalid
    savedKey = SafeStr(record.favoriteKey)
    for each channel in sourceChannels
        if channel <> invalid
            if savedKey <> "" and LiveFavoriteKey(channel) = savedKey then return channel
            if LiveFavoriteMatches(record, channel)
                if fallback = invalid then fallback = channel
                if not IsLocked(channel) and not PraxiLiveChannelExcluded(SafeStr(channel.name), "", "") then return channel
            end if
        end if
    end for
    return fallback
end function

function LiveFavoriteInactiveSnapshot(record as Object) as Object
    if record = invalid then return invalid
    return {
        id: SafeStr(record.favoriteKey),
        name: SafeStr(record.name),
        tvgId: SafeStr(record.tvgId),
        groupTitle: SafeStr(record.groupTitle),
        categoryName: SafeStr(record.categoryName),
        countryCode: SafeStr(record.countryCode),
        showIconUrl: SafeStr(record.logo),
        posterUrl: SafeStr(record.logo),
        candidateUrls: [],
        candidateHeaders: [],
        channelCode: "",
        _favoriteKey: SafeStr(record.favoriteKey)
    }
end function

sub OpenLiveFavoritesList(idx as Integer, cache as Object)
    m.liveFavoritesRecords = LiveFavoritesLoad()
    m.liveFavoritesSourceChannels = []
    if cache <> invalid and cache.channels <> invalid then m.liveFavoritesSourceChannels = cache.channels
    m.liveLocalLoaded = true
    m.liveFavoritesMode = true
    m.liveFavoritesPageStart = 0
    m.liveFavoritesPageEnd = 0
    m.liveFavoritesHeaderIndex = -1
    m.liveFavoritesActiveItems = []
    m.liveFavoritesInactiveItems = []
    m.liveFavoritesCurrentPageActive = []
    m.liveFavoritesCurrentPageInactive = []
    m.liveFavoritesCurrentPageMatches = []
    m.liveFavoritesFailedBySeq = {}
    m.liveSearchProbeMode = false
    m.liveActivePopularCategory = ""
    m.categories = []
    m.catIdx = 0
    m.allPortalLiveChannels = m.liveFavoritesSourceChannels
    if m.liveFavoritesRecords.Count() > 0 then LiveFavoritesPreparePage()
    m.liveFavoritesCurrentPageActive = m.liveFavoritesCurrentPageMatches
    OpenLiveChannelList("Favoritos", idx, true)
end sub

sub LiveFavoritesPreparePage()
    if m.liveFavoritesRecords = invalid then m.liveFavoritesRecords = []
    startIndex = m.liveFavoritesPageEnd
    endIndex = startIndex + 40
    if endIndex > m.liveFavoritesRecords.Count() then endIndex = m.liveFavoritesRecords.Count()
    m.liveFavoritesPageStart = startIndex
    m.liveFavoritesPageEnd = endIndex
    m.liveFavoritesCurrentPageMatches = []
    m.liveFavoritesCurrentPageInactive = []
    m.liveFavoritesCurrentPageActive = []
    m.liveFavoritesFailedBySeq = {}
    for i = startIndex to endIndex - 1
        record = m.liveFavoritesRecords[i]
        channel = LiveFavoritesFindCurrentChannel(record)
        isInactive = false
        if channel = invalid
            isInactive = true
        else if IsLocked(channel)
            isInactive = true
        else if PraxiLiveChannelExcluded(SafeStr(channel.name), "", "")
            isInactive = true
        end if
        if isInactive
            if channel <> invalid
                matchedKey = LiveFavoriteKey(channel)
                LiveChannelRuntimeSet(channel, "favoriteKey", SafeStr(record.favoriteKey))
                LiveFavoriteSetInactive(channel, true)
                resolution = "identidad_compatible"
                if matchedKey = SafeStr(record.favoriteKey) then resolution = "clave_directa"
                PraxiProviderLog("TV", "[Cache TV] favorito_resuelto | canal=" + SafeStr(record.name) + " | resultado=inactivo_en_snapshot | resolucion=" + resolution + " | clave_guardada=" + SafeStr(record.favoriteKey) + " | clave_snapshot=" + matchedKey)
            else
                PraxiProviderLog("TV", "[Cache TV] favorito_resuelto | canal=" + SafeStr(record.name) + " | resultado=ausente_snapshot | resolucion=sin_coincidencia | clave_guardada=" + SafeStr(record.favoriteKey))
            end if
            inactive = LiveFavoriteInactiveSnapshot(record)
            if inactive <> invalid then m.liveFavoritesCurrentPageInactive.Push(inactive)
        else
            matchedKey = LiveFavoriteKey(channel)
            LiveChannelRuntimeSet(channel, "favoriteKey", SafeStr(record.favoriteKey))
            LiveFavoriteSetInactive(channel, false)
            m.liveFavoritesCurrentPageMatches.Push(channel)
            resolution = "identidad_compatible"
            if matchedKey = SafeStr(record.favoriteKey) then resolution = "clave_directa"
            PraxiProviderLog("TV", "[Cache TV] favorito_resuelto | canal=" + SafeStr(record.name) + " | resultado=activo | resolucion=" + resolution + " | clave_guardada=" + SafeStr(record.favoriteKey) + " | clave_snapshot=" + matchedKey)
        end if
    end for
    pageInput = m.liveFavoritesPageEnd - m.liveFavoritesPageStart
    pageOutput = m.liveFavoritesCurrentPageMatches.Count() + m.liveFavoritesCurrentPageInactive.Count()
    PraxiProviderLog("TV", "[Cache TV] etapa=filtrar | categoria_inicial=favoritos | entrada=" + pageInput.ToStr() + " | salida=" + pageOutput.ToStr() + " | activos=" + m.liveFavoritesCurrentPageMatches.Count().ToStr() + " | inactivos=" + m.liveFavoritesCurrentPageInactive.Count().ToStr() + " | overlay=" + LiveChannelStateCount().ToStr())
end sub

sub LiveFavoritesLoadNextPage()
    if m.liveFavoritesMode <> true or m.liveFavoritesRecords = invalid then return
    if m.liveFavoritesPageEnd >= m.liveFavoritesRecords.Count() then return
    LiveFavoritesPreparePage()
    m.liveFavoritesCurrentPageActive = m.liveFavoritesCurrentPageMatches
    LiveFavoritesFinalizePage()
end sub

sub LiveFavoritesRefreshSnapshotList()
    if m.liveFavoritesMode <> true then return
    playingKey = ""
    if m.player <> invalid and m.player.visible = true and m.liveReconnectIdx >= 0 and m.liveReconnectIdx < m.items.Count()
        playingKey = LiveFavoriteKey(m.items[m.liveReconnectIdx])
    end if
    m.liveFavoritesRecords = LiveFavoritesLoad()
    m.liveFavoritesPageStart = 0
    m.liveFavoritesPageEnd = 0
    m.liveFavoritesActiveItems = []
    m.liveFavoritesInactiveItems = []
    LiveFavoritesPreparePage()
    m.liveFavoritesCurrentPageActive = m.liveFavoritesCurrentPageMatches
    LiveFavoritesFinalizePage()
    if playingKey <> ""
        foundPlaying = false
        for i = 0 to m.items.Count() - 1
            if LiveFavoriteKey(m.items[i]) = playingKey
                m.liveReconnectIdx = i
                m.gridIdx = i
                foundPlaying = true
                exit for
            end if
        end for
        if not foundPlaying
            m.liveReconnectIdx = -1
            m.gridIdx = 0
        end if
    end if
end sub

sub LiveFavoritesFinalizePage()
    if m.liveFavoritesCurrentPageActive <> invalid
        for each channel in m.liveFavoritesCurrentPageActive
            if LiveFavoriteFindIndex(m.liveFavoritesRecords, LiveFavoriteKey(channel)) >= 0
                m.liveFavoritesActiveItems.Push(channel)
            end if
        end for
    end if
    if m.liveFavoritesCurrentPageInactive <> invalid
        for i = 0 to m.liveFavoritesCurrentPageInactive.Count() - 2
            for j = i + 1 to m.liveFavoritesCurrentPageInactive.Count() - 1
                leftIndex = LiveFavoriteFindIndex(m.liveFavoritesRecords, LiveFavoriteKey(m.liveFavoritesCurrentPageInactive[i]))
                rightIndex = LiveFavoriteFindIndex(m.liveFavoritesRecords, LiveFavoriteKey(m.liveFavoritesCurrentPageInactive[j]))
                if rightIndex >= 0 and (leftIndex < 0 or rightIndex < leftIndex)
                    swap = m.liveFavoritesCurrentPageInactive[i]
                    m.liveFavoritesCurrentPageInactive[i] = m.liveFavoritesCurrentPageInactive[j]
                    m.liveFavoritesCurrentPageInactive[j] = swap
                end if
            end for
        end for
        for each channel in m.liveFavoritesCurrentPageInactive
            if LiveFavoriteFindIndex(m.liveFavoritesRecords, LiveFavoriteKey(channel)) >= 0
                LiveFavoriteSetInactive(channel, true)
                m.liveFavoritesInactiveItems.Push(channel)
            end if
        end for
    end if
    m.liveFavoritesCurrentPageActive = []
    m.liveFavoritesCurrentPageInactive = []
    m.liveProbeShownTotal = m.liveFavoritesPageEnd
    if m.liveEntryOverlay <> invalid and m.liveEntryOverlay.visible = true then HideLiveEntryOverlay("favoritos")
    if m.liveTvScreen <> invalid then m.liveTvScreen.visible = true
    LiveFavoritesRebuildContent()
    m.gridState = Tern(m.items.Count() > 0, "ready", "empty")
    UpdateLiveLoadMoreControl()
    LiveGuideCompleteInitialFocus()
    if m.liveFavoritesHeaderIndex = 0 and m.items.Count() > 0 and m.liveTvScreen <> invalid
        m.liveTvScreen.selectedIndex = 1
    end if
end sub

sub LiveFavoritesRebuildContent()
    nodeClock = CreateObject("roTimespan")
    if nodeClock <> invalid then nodeClock.Mark()
    selectedKey = ""
    if m.liveTvScreen <> invalid
        oldIndex = m.liveTvScreen.selectedIndex
        oldItemIndex = oldIndex
        if m.liveFavoritesHeaderIndex >= 0
            if oldIndex = m.liveFavoritesHeaderIndex then oldItemIndex = -1
            if oldIndex > m.liveFavoritesHeaderIndex then oldItemIndex = oldIndex - 1
        end if
        if oldItemIndex >= 0 and oldItemIndex < m.items.Count()
            selectedKey = LiveFavoriteKey(m.items[oldItemIndex])
        end if
    end if
    m.items = []
    m.liveGuideLoadMoreNode = invalid
    m.liveFavoritesHeaderIndex = -1
    m.liveGuideContentNode = CreateObject("roSGNode", "ContentNode")
    if m.liveGuideContentNode = invalid then return
    if m.liveTvScreen <> invalid
        m.liveTvScreen.contentRevision = -1
        m.liveTvScreen.content = m.liveGuideContentNode
    end if
    for each channel in m.liveFavoritesActiveItems
        m.items.Push(channel)
        node = CreateObject("roSGNode", "ContentNode")
        node.title = SafeStr(channel.name)
        node.hdPosterUrl = LiveChannelEffectiveImageUrl(channel)
        node.shortDescriptionLine1 = "EN VIVO"
        m.liveGuideContentNode.AppendChild(node)
    end for
    if m.liveFavoritesInactiveItems.Count() > 0
        m.liveFavoritesHeaderIndex = m.items.Count()
        header = CreateObject("roSGNode", "ContentNode")
        header.title = "NO ACTIVOS"
        header.shortDescriptionLine1 = "__PRAXI_INACTIVE_HEADER__"
        m.liveGuideContentNode.AppendChild(header)
        for each channel in m.liveFavoritesInactiveItems
            LiveFavoriteSetInactive(channel, true)
            m.items.Push(channel)
            node = CreateObject("roSGNode", "ContentNode")
            node.title = SafeStr(channel.name)
            node.hdPosterUrl = LiveChannelEffectiveImageUrl(channel)
            node.shortDescriptionLine1 = "__PRAXI_INACTIVE__"
            m.liveGuideContentNode.AppendChild(node)
        end for
    end if
    if m.liveFavoritesRecords.Count() = 0
        emptyNode = CreateObject("roSGNode", "ContentNode")
        emptyNode.title = "Aún no tienes favoritos. Reproduce un canal en otra pantalla dividida y pulsa * para agregarlo."
        emptyNode.shortDescriptionLine1 = "__PRAXI_EMPTY__"
        m.liveGuideContentNode.AppendChild(emptyNode)
    end if
    if m.liveTvScreen <> invalid
        m.liveTvScreen.contentRevision = 1
        newIndex = 0
        if m.liveFavoritesHeaderIndex = 0 and m.items.Count() > 0 then newIndex = 1
        if selectedKey <> ""
            for i = 0 to m.items.Count() - 1
                if LiveFavoriteKey(m.items[i]) = selectedKey
                    newIndex = i
                    if m.liveFavoritesHeaderIndex >= 0 and i >= m.liveFavoritesHeaderIndex then newIndex = i + 1
                    exit for
                end if
            end for
        end if
        m.liveTvScreen.selectedIndex = newIndex
    end if
    nodeMs = 0
    if nodeClock <> invalid then nodeMs = Int(nodeClock.TotalMilliseconds())
    PraxiProviderLog("TV", "[Cache TV] etapa=construir_nodos | ms=" + nodeMs.ToStr() + " | categoria_inicial=favoritos | nodos=" + m.items.Count().ToStr() + " | overlay=" + LiveChannelStateCount().ToStr())
end sub

function LiveFavoritesSnapshotCounts(records as Object) as Object
    activeCount = 0
    inactiveCount = 0
    if records <> invalid
        for each record in records
            channel = LiveFavoritesFindCurrentChannel(record)
            if channel = invalid or IsLocked(channel) or PraxiLiveChannelExcluded(SafeStr(channel.name), "", "")
                inactiveCount = inactiveCount + 1
            else
                activeCount = activeCount + 1
            end if
        end for
    end if
    return { active: activeCount, inactive: inactiveCount }
end function

sub LiveFavoritesLogChange(action as String, record as Object)
    records = LiveFavoritesLoad()
    channel = LiveFavoritesFindCurrentChannel(record)
    snapshotIndex = -1
    if channel <> invalid and channel._snapshotIndex <> invalid then snapshotIndex = Int(channel._snapshotIndex)
    counts = LiveFavoritesSnapshotCounts(records)
    channelName = ""
    if record <> invalid then channelName = SafeStr(record.name)
    PraxiProviderLog("TV", "[Cache TV] favorito | accion=" + action + " | canal=" + channelName + " | indice_snapshot=" + snapshotIndex.ToStr() + " | activos=" + counts.active.ToStr() + " | inactivos=" + counts.inactive.ToStr() + " | tarea_local=no")
end sub

sub ToggleLiveFavoriteForCurrentChannel()
    if m.player = invalid
        ShowLiveFavoriteNotice("Selecciona y reproduce un canal antes de usar Favoritos.")
        return
    end if
    if m.player.visible <> true
        ShowLiveFavoriteNotice("Selecciona y reproduce un canal antes de usar Favoritos.")
        return
    end if
    channel = invalid
    idx = m.liveReconnectIdx
    if idx >= 0 and idx < m.items.Count()
        candidate = m.items[idx]
        if candidate <> invalid and SafeStr(candidate.name) = SafeStr(m.liveTvScreen.channelName) then channel = candidate
    end if
    if channel = invalid
        for each candidate in m.items
            if candidate <> invalid and SafeStr(candidate.name) = SafeStr(m.liveTvScreen.channelName)
                channel = candidate
                exit for
            end if
        end for
    end if
    if channel = invalid
        ShowLiveFavoriteNotice("No se pudo identificar el canal en reproducción.")
        return
    end if
    record = LiveFavoriteRecordFromChannel(channel)
    if record = invalid then return
    records = LiveFavoritesLoad()
    existing = LiveFavoriteFindIndex(records, SafeStr(record.favoriteKey))
    if existing < 0
        for i = 0 to records.Count() - 1
            if LiveFavoriteMatches(records[i], channel)
                existing = i
                exit for
            end if
        end for
    end if
    action = "add"
    if existing >= 0
        action = "remove"
        record = records[existing]
    end if
    ShowLiveFavoriteConfirmation(action, record)
end sub

sub ShowLiveFavoriteConfirmation(action as String, record as Object)
    if record = invalid or m.liveFavoriteConfirmDlg <> invalid then return
    channelName = SafeStr(record.name)
    dlg = CreateObject("roSGNode", "StandardMessageDialog")
    if dlg = invalid then return
    dlg.title = "Favoritos de TV"
    if action = "add"
        dlg.message = ["¿Agregar " + channelName + " a Favoritos?"]
        dlg.buttons = ["Agregar", "Cancelar"]
    else
        dlg.message = ["¿Eliminar " + channelName + " de Favoritos?"]
        dlg.buttons = ["Eliminar", "Cancelar"]
    end if
    m.liveFavoritePendingAction = action
    m.liveFavoritePendingRecord = record
    m.liveFavoriteConfirmDlg = dlg
    dlg.ObserveField("buttonSelected", "OnLiveFavoriteConfirmButton")
    dlg.ObserveField("wasClosed", "OnLiveFavoriteConfirmClosed")
    scene = m.top.GetScene()
    if scene <> invalid then scene.dialog = dlg
end sub

sub OnLiveFavoriteConfirmButton(event as Object)
    dlg = event.GetRoSGNode()
    if dlg = invalid or m.liveFavoriteConfirmDlg = invalid then return
    if not dlg.isSameNode(m.liveFavoriteConfirmDlg) then return
    if event.GetData() = 0
        action = SafeStr(m.liveFavoritePendingAction)
        record = m.liveFavoritePendingRecord
        records = LiveFavoritesLoad()
        key = SafeStr(record.favoriteKey)
        existing = LiveFavoriteFindIndex(records, key)
        changed = false
        if action = "add" and existing < 0
            records.Push(record)
            LiveFavoritesSave(records)
            changed = true
        else if action = "remove" and existing >= 0
            updated = []
            for i = 0 to records.Count() - 1
                if i <> existing then updated.Push(records[i])
            end for
            records = updated
            LiveFavoritesSave(records)
            changed = true
        end if
        if changed
            if m.liveFavoritesMode = true then LiveFavoritesRefreshSnapshotList()
            LiveFavoritesLogChange(Tern(action = "add", "agregar", "quitar"), record)
        end if
        if m.liveFavoritesEditorOverlay <> invalid and m.liveFavoritesEditorOverlay.visible = true
            m.liveFavoritesRecords = LiveFavoritesLoad()
            RefreshLiveFavoritesEditor()
        end if
    end if
    dlg.UnobserveField("buttonSelected")
    dlg.UnobserveField("wasClosed")
    dlg.close = true
    m.liveFavoriteConfirmDlg = invalid
    m.liveFavoritePendingAction = ""
    m.liveFavoritePendingRecord = invalid
    if m.liveFavoritesEditorOverlay <> invalid and m.liveFavoritesEditorOverlay.visible = true
        if m.liveFavoritesRecords.Count() = 0
            CloseLiveFavoritesEditor()
        else if m.liveFavoritesEditorList <> invalid
            m.liveFavoritesEditorList.SetFocus(true)
        end if
    else if m.liveTvScreen <> invalid
        if m.region = "liveVideo" then TvFocusVideo() else TvFocusList()
    end if
end sub

sub OnLiveFavoriteConfirmClosed(event as Object)
    dlg = event.GetRoSGNode()
    if dlg = invalid or m.liveFavoriteConfirmDlg = invalid then return
    if not dlg.isSameNode(m.liveFavoriteConfirmDlg) then return
    dlg.UnobserveField("buttonSelected")
    dlg.UnobserveField("wasClosed")
    m.liveFavoriteConfirmDlg = invalid
    m.liveFavoritePendingAction = ""
    m.liveFavoritePendingRecord = invalid
    if m.liveFavoritesEditorOverlay <> invalid and m.liveFavoritesEditorOverlay.visible = true
        if m.liveFavoritesEditorList <> invalid then m.liveFavoritesEditorList.SetFocus(true)
    else if m.liveTvScreen <> invalid
        if m.region = "liveVideo" then TvFocusVideo() else TvFocusList()
    end if
end sub

function LiveFavoritesFilterKey(items as Object, key as String) as Object
    out = []
    if items = invalid then return out
    for each channel in items
        if LiveFavoriteKey(channel) <> key then out.Push(channel)
    end for
    return out
end function

sub ShowLiveFavoritesEditor()
    if m.liveFavoritesEditorOverlay = invalid or m.liveTvScreen = invalid then return
    m.liveFavoritesEditorReturnRegion = m.region
    m.liveFavoritesRecords = LiveFavoritesLoad()
    RefreshLiveFavoritesEditor()
    m.liveFavoritesEditorOverlay.visible = true
    m.region = "favoritesEditor"
    if m.liveFavoritesEditorList <> invalid then m.liveFavoritesEditorList.SetFocus(true)
end sub

sub RefreshLiveFavoritesEditor()
    if m.liveFavoritesEditorList = invalid then return
    content = CreateObject("roSGNode", "ContentNode")
    if content = invalid then return
    if m.liveFavoritesRecords.Count() = 0
        node = CreateObject("roSGNode", "ContentNode")
        node.title = "No hay favoritos guardados."
        node.shortDescriptionLine1 = "__PRAXI_EMPTY__"
        content.AppendChild(node)
    else
        for each record in m.liveFavoritesRecords
            node = CreateObject("roSGNode", "ContentNode")
            node.title = SafeStr(record.name)
            node.hdPosterUrl = SafeStr(record.logo)
            content.AppendChild(node)
        end for
    end if
    m.liveFavoritesEditorList.content = content
    m.liveFavoritesEditorList.jumpToItem = 0
end sub

sub LiveFavoritesEditorSelectIndex(idx as Integer)
    if idx < 0 then return
    records = LiveFavoritesLoad()
    if idx >= records.Count() then return
    ShowLiveFavoriteConfirmation("remove", records[idx])
end sub

sub CloseLiveFavoritesEditor()
    if m.liveFavoritesEditorOverlay <> invalid then m.liveFavoritesEditorOverlay.visible = false
    m.region = SafeStr(m.liveFavoritesEditorReturnRegion)
    if m.region <> "liveVideo" then m.region = "liveList"
    if m.liveTvScreen <> invalid
        if m.region = "liveVideo" then TvFocusVideo() else TvFocusList()
    end if
end sub

sub ShowLiveFavoriteNotice(message as String)
    dlg = CreateObject("roSGNode", "StandardMessageDialog")
    if dlg = invalid then return
    dlg.title = "Favoritos de TV"
    dlg.message = [message]
    dlg.buttons = ["Aceptar"]
    dlg.ObserveField("buttonSelected", "OnLiveFavoriteNoticeButton")
    scene = m.top.GetScene()
    if scene <> invalid then scene.dialog = dlg
    m.liveFavoriteNoticeDlg = dlg
end sub

sub OnLiveFavoriteNoticeButton(event as Object)
    dlg = event.GetRoSGNode()
    if dlg <> invalid
        dlg.UnobserveField("buttonSelected")
        dlg.close = true
    end if
    m.liveFavoriteNoticeDlg = invalid
    if m.liveTvScreen <> invalid
        if m.region = "liveVideo" then TvFocusVideo() else TvFocusList()
    end if
end sub
