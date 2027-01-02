' Módulo HomeScreen: VOD: catálogos, detalles, temporadas, episodios y reproducción.
' Comparte el contexto m del componente HomeScreen; no es un componente SceneGraph autónomo.

sub LoadVodPage(page as Integer)
    if m.NAV = invalid then return
    if m.navIdx < 0 then return
    if m.navIdx >= m.NAV.Count() then return
    nav = m.NAV[m.navIdx]
    if not HasCurrentCategory() then return
    cat = m.categories[m.catIdx]
    if cat <> invalid and cat.isLacartoons = true
        LoadLacartoonsCatalog(SafeStr(cat.lacCat), "")
        return
    end if
    if cat <> invalid and cat.isTmdbDiscover = true
        isSer = (nav.vodCol = 76178 or nav.id = "anime")
        if SafeStr(cat.forceKind) <> ""
            isSer = (SafeStr(cat.forceKind) = "series")
        end if
        gParam = SafeStr(cat.tmdbGenre)
        if isSer and SafeStr(cat.tvGenre) <> "" then gParam = SafeStr(cat.tvGenre)
        LoadTmdbDiscoverCatalog(SafeStr(cat.tmdbMode), isSer, page, gParam)
        return
    end if
    ' Esta categoría no tiene catálogo local: no hay páginas que cargar.
    m.vodLoadingMore = false
    if m.items.Count() = 0 then m.gridState = "empty" : RenderGrid()
end sub
sub MaybeLoadMoreVod()
    if m.NAV = invalid then return
    if m.navIdx < 0 then return
    if m.navIdx >= m.NAV.Count() then return
    if not IsVodSection(m.NAV[m.navIdx].id) then return
    if m.seriesMode then return   ' los episodios vienen todos de una (getItemData)
    if m.vodLoadingMore = true then return
    if m.items.Count() >= m.vodTotal then return
    if m.gridIdx >= m.items.Count() - (GRID_COLS() * 2)
        m.vodLoadingMore = true
        m.vodPage = m.vodPage + 1
        LoadVodPage(m.vodPage)
    end if
end sub

function IsSpanishAudioLabel(value as Dynamic) as Boolean
    label = LCase(SafeStr(value)).Replace("_", "-").Trim()
    if label = "es" or label = "spa" or label = "es-419" or label = "es-mx" or label = "es-es" then return true
    for each token in ["español", "espanol", "spanish", "latino", "castellano"]
        if Instr(1, label, token) > 0 then return true
    end for
    return false
end function
function PosterImageUrl(item as Dynamic, targetWidth as Integer) as String
    url = FirstImageUrl(item)
    prefix = "https://image.tmdb.org/t/p/w500/"
    if Left(url, Len(prefix)) = prefix
        if targetWidth <= 130 then return "https://image.tmdb.org/t/p/w185/" + Mid(url, Len(prefix)+1)
        if targetWidth <= 360 then return "https://image.tmdb.org/t/p/w342/" + Mid(url, Len(prefix)+1)
    end if
    return url
end function
sub SetRemotePoster(poster as Object, width as Integer, height as Integer, uri as String)
    poster.width = width
    poster.height = height
    poster.loadWidth = width
    poster.loadHeight = height
    poster.loadDisplayMode = "limitSize"
    poster.uri = uri
end sub

function FirstImageUrl(it as Object) as String
    if it = invalid then return ""
    for each field in ["showIconUrl", "posterUrl", "showPosterUrl", "poster", "image", "logo", "icon", "background"]
        u = SafeStr(it[field]).Trim()
        if Left(u, 2) = "//" then u = "https:" + u
        if u <> "" then return u
    end for
    if it.posterList <> invalid
        if it.posterList.Count() > 0
        icon = ""
        first = ""
        for each p in it.posterList
            u = SafeStr(p.fileUrl)
            if first = "" then first = u
            if p.fileType = "icon" then icon = u
        end for
        if icon <> "" then return icon
        return first
        end if
    end if
    return ""
end function
function IsLocked(it as Object) as Boolean
    if it.isLock = true then return true
    if SafeStr(it.restricted) = "1" then return true
    return false
end function
function ItemCode(it as Object) as String
    if it.channelCode <> invalid then return SafeStr(it.channelCode)
    if it.contentId <> invalid then return SafeStr(it.contentId)
    if it.id <> invalid then return SafeStr(it.id)
    return ""
end function
function VodContentVersion(it as Object) as String
    for each key in ["contentVersion", "mediaVersion", "assetVersion", "updateTime", "modifyTime", "version"]
        value = SafeStr(it[key])
        if value <> "" then return value
    end for
    return ""
end function
function VodCodecKey(it as Object) as String
    id = ItemCode(it)
    if id = "" then return ""
    return id + "|" + VodContentVersion(it)
end function
function VodCodecForItem(it as Object) as String
    fromApi = Hardware_CodecFromMetadata(it)
    if fromApi <> "" then return fromApi
    key = VodCodecKey(it)
    if key <> "" and m.vodCodecCache[key] <> invalid then return SafeStr(m.vodCodecCache[key])
    return ""
end function
sub OnDetectedVideoCodec(event as Object)
    codec = Hardware_CodecLabel(event.GetData())
    if codec = "" or m.activeVodCodecKey = "" then return
    m.vodCodecCache[m.activeVodCodecKey] = codec
end sub
sub OnDetectedAudioFormat(event as Object)
    audio = SafeStr(event.GetData())
    if audio = "" or m.activeVodCodecKey = "" then return
    m.vodAudioCache[m.activeVodCodecKey] = audio
end sub
function VodAudioForItem(it as Object, data as Dynamic) as String
    fromApi = VodTextValue(data, it, ["audioCodec", "audioFormat", "audio_codec", "soundFormat"])
    if fromApi <> "" then return fromApi
    key = VodCodecKey(it)
    if key <> "" and m.vodAudioCache[key] <> invalid then return SafeStr(m.vodAudioCache[key])
    return ""
end function
function VodRawValue(primary as Dynamic, secondary as Dynamic, keys as Object) as Dynamic
    for each source in [primary, secondary]
        if source <> invalid
            for each key in keys
                value = source[key]
                if value <> invalid
                    if GetInterface(value, "ifArray") <> invalid then return value
                    if SafeStr(value) <> "" then return value
                end if
            end for
        end if
    end for
    return invalid
end function
function VodTextValue(primary as Dynamic, secondary as Dynamic, keys as Object) as String
    value = VodRawValue(primary, secondary, keys)
    if value = invalid then return ""
    if GetInterface(value, "ifArray") <> invalid
        out = ""
        for each part in value
            text = SafeStr(part)
            if text <> ""
                if out <> "" then out = out + " · "
                out = out + text
            end if
        end for
        return out
    end if
    return SafeStr(value)
end function
function VodSynopsis(item as Object, data as Dynamic) as String
    return VodTextValue(data, item, ["synopsis", "summary", "description", "introduce", "introduction", "plot", "programDesc"])
end function
function VodSecondaryLine(item as Object, data as Dynamic) as String
    out = ""
    year = VodTextValue(data, item, ["releaseYear", "year", "premiereYear", "publishYear"])
    genre = VodTextValue(data, item, ["genres", "genre", "genreName", "categoryName"])
    duration = VodTextValue(data, item, ["duration", "timeLen", "totalTime", "playTime", "length"])
    for each value in [year, genre, duration]
        if value <> ""
            if out <> "" then out = out + "  ·  "
            out = out + value
        end if
    end for
    return out
end function
sub AddVodDetailTagModel(tags as Object, text as String)
    if text = "" then return
    width = TextW(text, 21) + 38
    if width < 104 then width = 104
    tags.Push({ text: text, width: width })
end sub

function EpisodeSeasonKey(ep as Object) as String
    return VodTextValue(ep, invalid, ["seasonNumber", "season", "seasonNum", "seasonNo", "seriesNo"])
end function
function EpisodeNumberText(ep as Object) as String
    return VodTextValue(ep, invalid, ["episodeNumber", "episode", "episodeNum", "episodeNo", "seriesEpisode"])
end function

function BuildVodDetailTags(item as Object, data as Dynamic) as Object
    tags = []
    codec = Hardware_CodecFromMetadata(data)
    if codec = "" then codec = VodCodecForItem(item)
    resolution = VodTextValue(data, item, ["resolution", "videoResolution", "definition", "quality"])
    audio = VodAudioForItem(item, data)
    audioLanguage = VodTextValue(data, item, ["audioLanguage", "audioLanguages", "audio_language", "audio_languages", "dubbedLanguage", "dubbed_language"])
    duration = VodTextValue(data, item, ["duration", "timeLen", "totalTime", "playTime", "length"])
    AddVodDetailTagModel(tags, codec)
    AddVodDetailTagModel(tags, resolution)
    if audioLanguage <> "" then AddVodDetailTagModel(tags, "AUDIO: " + audioLanguage)
    AddVodDetailTagModel(tags, audio)
    AddVodDetailTagModel(tags, duration)
    return tags
end function

sub OpenVodDetail(item as Object)
    m.vodDetailSources = []
    m.vodDetailSourceIdx = 0
    preferredProvider = SafeStr(item.provider)
    if item.sourceOptions <> invalid and item.sourceOptions.Count() > 0
        for each sourceOption in item.sourceOptions
            m.vodDetailSources.Push(ConvertHdOnlineItem(sourceOption))
            if preferredProvider <> "" and SafeStr(sourceOption.provider) = preferredProvider
                m.vodDetailSourceIdx = m.vodDetailSources.Count()-1
            end if
        end for
    end if
    ' Incluso cuando el catálogo entrega una sola fuente sin sourceOptions,
    ' conservarla para mostrar la tarjeta OPCIÓN 1 en la ficha.
    if m.vodDetailSources.Count() = 0
        if item._isHdOnline = true and item._hdRawItem <> invalid
            m.vodDetailSources.Push(ConvertHdOnlineItem(item._hdRawItem))
        else
            m.vodDetailSources.Push(item)
        end if
    end if
    SortVodDetailSources()
    if m.vodDetailSources.Count() > 0 then item = m.vodDetailSources[m.vodDetailSourceIdx]
    m.vodDetailItem = item
    m.vodDetailData = invalid
    m.vodDetailSeries = invalid
    m.vodDetailSeriesData = invalid
    m.vodDetailEpisodes = []
    m.vodDetailSeasons = []
    m.vodDetailSeasonIdx = 0
    m.vodDetailEpisodeIdx = 0
    m.vodDetailMode = Tern(IsSeries(item), "series", "movie")
    if m.vodDetailMode = "series" then m.vodDetailSeries = item
    m.vodDetailRegion = Tern(m.vodDetailMode = "series", "seasons", "play")
    if m.vodDetailMode = "series" and m.vodDetailSources.Count() > 1 then m.vodDetailRegion = "sources"
    m.vodDetailLoading = true
    m.content.visible = false

    m.vodDetailOverlay.visible = true
    RenderVodDetail()
    if m.detailTask <> invalid then m.detailTask.control = "STOP"
    m.detailTask = invalid
    if item._isLacartoons = true
        m.vodDetailData = item
        lacTask = CreateObject("roSGNode", "LacartoonsTask")
        if lacTask <> invalid
            lacTask.operation = "episodes"
            lacTask.serieId = SafeStr(item.lacSerieId)
            lacTask.tmdbId = SafeStr(item.tmdbId)
            lacTask.jkSlug = SafeStr(item.jkSlug)
            lacTask.serieTitle = SafeStr(item.cleanTitle)
            lacTask.originalTitle = SafeStr(item.originalTitle)
            m.detailTask = lacTask
            m.detailTask.ObserveField("result", "OnLacartoonsEpisodesResp")
            m.detailTask.control = "RUN"
            return
        end if
    end if
    if item._isHdStatic = true
        m.vodDetailData = item
        if m.vodDetailMode = "series" and item.seasons <> invalid
            m.vodDetailSeriesData = item
            m.vodDetailSeasons = item.seasons
        end if
        m.vodDetailLoading = false
        RenderVodDetail()
        return
    end if
    if item._isHdOnline = true and SafeStr(item.kind) = "movie" and m.vodDetailSwitching <> true
        StartHdMovieOptionSearch(item)
    end if
    if item._isHdOnline = true
        m.vodDetailData = item
        hdTask = CreateObject("roSGNode", "HdCatalogTask")
        if hdTask <> invalid
            hdTask.operation = "tmdb_meta"
            hdTask.kind = SafeStr(item.kind)
            hdTask.provider = SafeStr(item.provider)
            hdTask.item = item._hdRawItem
            m.detailTask = hdTask
            m.detailTask.ObserveField("result", "OnHdDetailResp")
            m.detailTask.control = "RUN"
            return
        end if
    end if
    ' Sin fuente local para este título: se cierra la ficha y se informa al usuario.
    m.vodDetailLoading = false
    CloseVodDetail()
    ShowUiNotice("Este título no está disponible.")
end sub
sub SelectVodDetailSource(index as Integer)
    if m.vodDetailSources = invalid or m.vodDetailSources.Count() < 2 then return
    if index < 0 then index = m.vodDetailSources.Count()-1
    if index >= m.vodDetailSources.Count() then index = 0

    ' Cambiar de proveedor no debe reconstruir la ficha ni perder las opciones.
    selected = m.vodDetailSources[index]
    m.vodDetailSourceIdx = index
    m.vodDetailItem = selected
    m.vodDetailData = invalid
    m.vodDetailLoading = true
    if m.vodDetailMode = "series"
        m.vodDetailSeries = selected
        m.vodDetailSeriesData = invalid
        m.vodDetailSeasons = []
        m.vodDetailEpisodes = []
        m.vodDetailRegion = "sources"
    end if

    if m.detailTask <> invalid then m.detailTask.control = "STOP"
    m.detailTask = invalid
    hdTask = CreateObject("roSGNode", "HdCatalogTask")
    if hdTask = invalid
        m.vodDetailLoading = false
        RenderVodDetail()
        return
    end if
    hdTask.operation = "tmdb_meta"
    hdTask.kind = SafeStr(selected.kind)
    hdTask.provider = SafeStr(selected.provider)
    hdTask.item = selected._hdRawItem
    m.detailTask = hdTask
    m.detailTask.ObserveField("result", "OnHdDetailResp")
    m.detailTask.control = "RUN"
    RenderVodDetail()
end sub

sub CloseVodDetail()
    if m.detailTask <> invalid then m.detailTask.control = "STOP"
    m.detailTask = invalid
    StopHdOptionTasks()
    m.hdOptionKey = ""
    m.vodDetailMode = ""
    m.vodDetailSources = []
    m.vodDetailSourceIdx = 0
    m.vodDetailOverlay.visible = false
    m.vodDetailOverlay.viewModel = invalid
    m.seriesMode = false
    m.seriesContentId = ""
    m.content.visible = true
    if m.searchReturnToScreen and m.searchScreen <> invalid
        m.searchReturnToScreen = false
        m.searchScreen.CallFunc("Resume")
        PraxiMemLog("Búsqueda: retorno desde detalle")
    else
        m.top.SetFocus(true)
    end if
end sub
function BuildVodDetailViewModel() as Dynamic
    if m.vodDetailMode = "" and not m.vodErrorActive then return invalid
    item = m.vodDetailItem
    if m.vodDetailMode = "series" then item = m.vodDetailSeries
    if item = invalid and not m.vodErrorActive then return invalid
    data = m.vodDetailData
    posterWidth = 420
    if m.vodDetailMode = "series" then posterWidth = 300
    posterUri = ""
    backdropUri = ""
    title = ""
    metadata = ""
    synopsis = ""
    tags = []
    if item <> invalid
        posterUri = PosterImageUrl(item, posterWidth)
        title = SafeStr(item.name)
        metadata = VodSecondaryLine(item, data)
        synopsis = VodSynopsis(item, data)
        tags = BuildVodDetailTags(item, data)
        if m.vodDetailMode = "movie" then backdropUri = PosterImageUrl(item, 360)
    end if

    sources = []
    if m.vodDetailSources <> invalid
        for each source in m.vodDetailSources
            badge = PraxiProviderBadge(SafeStr(source.provider))
            sources.Push({ code: badge.code, color: badge.color, tint: badge.tint })
        end for
    end if

    seasons = []
    seasonIndex = m.vodDetailSeasonIdx
    episodeIndex = m.vodDetailEpisodeIdx
    if m.vodDetailMode = "series" and m.vodDetailSeasons <> invalid
        for each season in m.vodDetailSeasons
            episodes = []
            if season <> invalid and season.episodes <> invalid
                for each ep in season.episodes
                    epNo = EpisodeNumberText(ep)
                    epName = SafeStr(ep.name)
                    if epNo <> "" then epName = "E" + epNo + "  ·  " + epName
                    episodes.Push({
                        name: epName,
                        posterUri: PosterImageUrl(ep, 96),
                        codec: VodCodecForItem(ep)
                    })
                end for
            end if
            seasonName = ""
            if season <> invalid then seasonName = SafeStr(season.name)
            seasons.Push({ name: seasonName, episodes: episodes })
        end for
    end if
    if seasons.Count() > 0
        if seasonIndex < 0 or seasonIndex >= seasons.Count() then seasonIndex = 0
        currentEpisodes = seasons[seasonIndex].episodes
        if currentEpisodes.Count() = 0
            episodeIndex = 0
        else if episodeIndex < 0 or episodeIndex >= currentEpisodes.Count()
            episodeIndex = 0
        end if
        m.vodDetailSeasonIdx = seasonIndex
        m.vodDetailEpisodeIdx = episodeIndex
    else
        seasonIndex = 0 : episodeIndex = 0
    end if

    episodeLine = ""
    if m.vodDetailMode = "episode" and item <> invalid
        epNo = EpisodeNumberText(item)
        seasonNo = EpisodeSeasonKey(item)
        if seasonNo <> "" then episodeLine = "Temporada " + seasonNo
        if epNo <> ""
            if episodeLine <> "" then episodeLine = episodeLine + "  ·  "
            episodeLine = episodeLine + "Episodio " + epNo
        end if
    end if

    errorCode = "" : errorDescription = "" : errorCause = "" : errorAction = ""
    if m.vodErrorActive
        help = Help_Get(m.vodErrorCode)
        if help <> invalid
            errorCode = SafeStr(help.code)
            errorDescription = SafeStr(help.description)
            errorCause = SafeStr(help.cause)
            errorAction = SafeStr(help.action)
        end if
    end if

    seriesProviderCode = "" : seriesProviderColor = ""
    if m.vodDetailSeries <> invalid
        providerId = SafeStr(m.vodDetailSeries.provider)
        seriesProviderCode = PraxiProviderCode(providerId)
        seriesProviderColor = PraxiProviderColor(providerId)
    end if

    pendingOptions = false
    if m.vodDetailMode = "movie" and m.hdOptionTasks <> invalid then pendingOptions = (m.hdOptionTasks.Count() > 0)
    return {
        mode: m.vodDetailMode,
        title: title,
        posterUri: posterUri,
        backdropUri: backdropUri,
        metadata: metadata,
        synopsis: synopsis,
        tags: tags,
        sources: sources,
        sourceIndex: m.vodDetailSourceIdx,
        region: m.vodDetailRegion,
        episodeLine: episodeLine,
        seriesProviderCode: seriesProviderCode,
        seriesProviderColor: seriesProviderColor,
        loading: m.vodDetailLoading,
        seasons: seasons,
        seasonIndex: seasonIndex,
        episodeIndex: episodeIndex,
        pendingOptions: pendingOptions,
        errorActive: m.vodErrorActive,
        errorCode: errorCode,
        errorDescription: errorDescription,
        errorCause: errorCause,
        errorAction: errorAction,
        errorChoice: m.vodErrorChoice
    }
end function

sub RenderVodDetail()
    if m.vodDetailOverlay = invalid then return
    model = BuildVodDetailViewModel()
    m.vodDetailOverlay.viewModel = model
    m.vodDetailOverlay.visible = (model <> invalid)
end sub

sub OpenVodEpisodeDetail(ep as Object)
    m.vodDetailSeriesData = m.vodDetailData
    m.vodDetailItem = ep
    m.vodDetailData = ep
    m.vodDetailMode = "episode"
    m.vodDetailRegion = "play"
    RenderVodDetail()
end sub
sub ReturnToVodSeriesDetail()
    m.vodDetailMode = "series"
    m.vodDetailItem = m.vodDetailSeries
    m.vodDetailData = m.vodDetailSeriesData
    m.vodDetailRegion = "episodes"
    RenderVodDetail()
end sub
sub StartVodDetailPlayback()
    it = m.vodDetailItem
    seriesPlayback = (m.vodDetailMode = "episode")
    seriesId = ""
    if seriesPlayback and m.vodDetailSeries <> invalid then seriesId = SafeStr(m.vodDetailSeries.contentId)
    m.vodDetailOverlay.visible = false
    StartVodPlayback(it, seriesPlayback, seriesId)
end sub
sub PlayVodDetail()
    StartVodDetailPlayback()
end sub
function HandleVodDetailKey(key as String) as Boolean
    if m.vodErrorActive then return HandleVodErrorKey(key)
    if m.vodDetailMode = "movie" or m.vodDetailMode = "episode"
        if m.vodDetailMode = "movie" and m.vodDetailSources.Count() > 1 and key = "up"
            SelectVodDetailSource(m.vodDetailSourceIdx-1)
        else if m.vodDetailMode = "movie" and m.vodDetailSources.Count() > 1 and key = "down"
            SelectVodDetailSource(m.vodDetailSourceIdx+1)
        else if key = "OK" or key = "play"
            PlayVodDetail()
        else if key = "back"
            if m.vodDetailMode = "episode" then ReturnToVodSeriesDetail() else CloseVodDetail()
        end if
        return true
    end if
    if m.vodDetailMode <> "series" then return false
    if m.vodDetailRegion = "sources"
        if key = "back"
            CloseVodDetail()
        else if key = "up"
            SelectVodDetailSource(m.vodDetailSourceIdx-1)
        else if key = "down"
            SelectVodDetailSource(m.vodDetailSourceIdx+1)
        else if key = "right" or key = "OK"
            m.vodDetailRegion = "seasons"
            RenderVodDetail()
        end if
        return true
    end if
    if key = "back"
        CloseVodDetail()
        return true
    end if
    if m.vodDetailSeasons.Count() = 0 then return true
    if key = "left"
        m.vodDetailRegion = "seasons"
    else if key = "right"
        m.vodDetailRegion = "episodes"
    else if key = "up"
        if m.vodDetailRegion = "seasons" and m.vodDetailSeasonIdx > 0
            m.vodDetailSeasonIdx = m.vodDetailSeasonIdx - 1 : m.vodDetailEpisodeIdx = 0
        else if m.vodDetailRegion = "episodes" and m.vodDetailEpisodeIdx > 0
            m.vodDetailEpisodeIdx = m.vodDetailEpisodeIdx - 1
        end if
    else if key = "down"
        if m.vodDetailRegion = "seasons" and m.vodDetailSeasonIdx < m.vodDetailSeasons.Count() - 1
            m.vodDetailSeasonIdx = m.vodDetailSeasonIdx + 1 : m.vodDetailEpisodeIdx = 0
        else if m.vodDetailRegion = "episodes"
            eps = m.vodDetailSeasons[m.vodDetailSeasonIdx].episodes
            if m.vodDetailEpisodeIdx < eps.Count() - 1 then m.vodDetailEpisodeIdx = m.vodDetailEpisodeIdx + 1
        end if
    else if key = "OK"
        if m.vodDetailRegion = "seasons"
            m.vodDetailRegion = "episodes"
            m.vodDetailEpisodeIdx = 0
        else
            eps = m.vodDetailSeasons[m.vodDetailSeasonIdx].episodes
            if m.vodDetailEpisodeIdx >= 0 and m.vodDetailEpisodeIdx < eps.Count()
                OpenVodEpisodeDetail(eps[m.vodDetailEpisodeIdx])
                return true
            end if
        end if
    end if
    RenderVodDetail()
    return true
end function
function HandleVodErrorKey(key as String) as Boolean
    if key = "left" or key = "right" or key = "up" or key = "down"
        m.vodErrorChoice = 1 - m.vodErrorChoice
        RenderVodDetail()
    else if key = "OK" or key = "play"
        if m.vodErrorChoice = 0 and m.lastVodPlaybackItem <> invalid
            m.vodErrorActive = false
            StartVodPlayback(m.lastVodPlaybackItem, m.lastVodPlaybackSeriesMode, m.lastVodPlaybackSeriesId)
        else
            m.vodErrorActive = false
            if m.vodDetailMode <> ""
                CloseVodDetail()
            else
                m.vodDetailOverlay.visible = false
                m.vodDetailOverlay.viewModel = invalid
                m.content.visible = true

                RenderGrid()
            end if
        end if
    else if key = "back"
        m.vodErrorActive = false
        if m.vodDetailMode <> ""
            RenderVodDetail()
        else
            m.vodDetailOverlay.visible = false
            m.vodDetailOverlay.viewModel = invalid
            m.content.visible = true

            RenderGrid()
        end if
        m.top.SetFocus(true)
    end if
    return true
end function
function IsSeries(it as Object) as Boolean
    return LCase(SafeStr(it.programType)) = "teleplay" or LCase(SafeStr(it.kind)) = "series" or it._isLacartoons = true
end function
sub ExitSeries()
    m.seriesMode      = false
    m.seriesContentId = ""
    if m.savedGrid <> invalid
        m.items     = m.savedGrid.items
        m.gridIdx   = m.savedGrid.gridIdx
        m.rowOffset = m.savedGrid.rowOffset
        m.sectionTitle.text = m.savedGrid.title
        m.savedGrid = invalid
    end if
    m.gridState = Tern(m.items.Count() > 0, "ready", "empty")
    RenderHeader() : RenderGrid()
end sub

sub StartVodPlayback(it as Object, seriesMode as Boolean, seriesId as String)
    wasPlayerVisible = (m.player <> invalid and m.player.visible = true)
    if m.hdResolveTask <> invalid then m.hdResolveTask.control = "STOP"
    if m.lacResolveTask <> invalid then m.lacResolveTask.control = "STOP"
    m.player.vodHandoff = true
    m.player.control = "stop"
    m.player.streamFormat = ""
    m.player.statusMessage = "Tú solo disfruta. Nosotros nos encargamos de todo."
    m.lastVodPlaybackItem = it
    m.player.vodProviderId = SafeStr(it.provider)
    m.player.vodSeriesContentId = Tern(seriesMode, seriesId, "")
    m.lastVodPlaybackSeriesMode = seriesMode
    m.lastVodPlaybackSeriesId = seriesId
    m.vodErrorActive = false
    m.seriesMode = seriesMode
    m.seriesContentId = seriesId
    m.activeVodCodecKey = VodCodecKey(it)
    m.player.displayMode = "fullscreen"
    m.liveFullscreen = false
    m.content.visible = false

    m.liveCatOverlay.visible = false
    m.vodDetailOverlay.visible = false
    if m.liveTvScreen <> invalid
        m.liveTvScreen.visible = false
        m.liveTvScreen.isFullscreen = false
    end if
    m.player.visible = true
    m.player.channelName = SafeStr(it.name)
    m.player.channelLogo = FirstImageUrl(it)
    m.player.channelCategory = m.sectionTitle.text
    m.player.channelNumber = ""
    m.vodWaterfallAttempt = 0
    effectiveChannelCode = LiveProbeEffectiveChannelCode(it)
    if it._isLiveHit = true or Left(effectiveChannelCode, 7) = "DIRECT:" or Left(effectiveChannelCode, 13) = "DIRECT_MULTI:" or IsValidStr(effectiveChannelCode)
        PlayLiveItem(m.gridIdx, true)
        return
    end if

    if IsValidStr(SafeStr(it.directUrl))
        m.player.vodHeaders = invalid
        m.player.vodTitle = SafeStr(it.name)
        m.player.vodUrl = SafeStr(it.directUrl)
        HistoryAdd(it, "vod")
        return
    end if
    if it._isLacartoonsEp = true
        StartLacartoonsEpPlayback(it)
        HistoryAdd(it, "vod")
        return
    end if
    if it._isHdOnline = true
        StartOnlineHdPlayback(it)
        HistoryAdd(it, "vod")
        return
    end if
    detectedCodec = VodCodecForItem(it)
    if detectedCodec = "" and m.vodDetailData <> invalid
        detectedCodec = Hardware_CodecFromMetadata(m.vodDetailData)
    end if
    tvNoHevc = (m.top.hardwareInfo <> invalid and m.top.hardwareInfo.hevc = false)
    if tvNoHevc and detectedCodec = "H.265/HEVC"
        BridgePortalItemToH264(it, seriesMode)
        HistoryAdd(it, "vod")
        return
    end if
    ' Ningún proveedor local puede reproducir este título: se informa y se vuelve a la sección.
    m.player.control = "stop"
    m.player.visible = false
    m.player.vodHandoff = false
    m.content.visible = true
    m.top.SetFocus(true)
    ShowUiNotice("Este título no está disponible.")
end sub

sub ShowCodecWarning(idx as Integer, codec as String, codecKey as String)
    dlg = CreateObject("roSGNode", "StandardMessageDialog")
    dlg.title = "Formato de video no compatible"
    dlg.message = ["Este Roku no pudo reproducir el formato " + codec + " de este título. Puedes intentar continuar de todos modos."]
    dlg.buttons = ["Probar de todos modos", "Cancelar"]
    m.codecPendingIdx = idx
    m.codecPendingKey = codecKey
    m.codecWarningDlg = dlg
    dlg.ObserveField("buttonSelected", "OnCodecWarningButton")
    dlg.ObserveField("wasClosed", "OnCodecWarningClosed")
    m.top.GetScene().dialog = dlg
end sub
sub OnCodecWarningButton(event as Object)
    dlg = event.GetRoSGNode()
    if dlg = invalid or m.codecWarningDlg = invalid then return
    if not dlg.isSameNode(m.codecWarningDlg) then return
    idx = m.codecPendingIdx
    accepted = (event.GetData() = 0)
    dlg.UnobserveField("buttonSelected")
    dlg.UnobserveField("wasClosed")
    dlg.close = true
    m.codecWarningDlg = invalid
    m.codecPendingIdx = -1
    if accepted
        m.codecWarningAcceptedKey = m.codecPendingKey
        DoOpenItem(idx)
    else
        m.top.SetFocus(true)
    end if
end sub
sub OnCodecWarningClosed(event as Object)
    dlg = event.GetRoSGNode()
    if dlg = invalid or m.codecWarningDlg = invalid then return
    if not dlg.isSameNode(m.codecWarningDlg) then return
    dlg.UnobserveField("buttonSelected")
    dlg.UnobserveField("wasClosed")
    m.codecWarningDlg = invalid
    m.codecPendingIdx = -1
    m.top.SetFocus(true)
end sub

sub ShowVodPlaybackError(formatError as Boolean)
    ' Every definitive VOD failure closes playback and cancels pending resolvers.
    m.vodErrorActive = true
    m.vodErrorFormat = formatError
    m.vodErrorCode = Tern(formatError, "VOD-005", "VOD-002")
    m.vodErrorChoice = 0
    if m.player.visible
        ClosePlayer()
    else
        RecoveryCancel()
        if m.hdResolveTask <> invalid then m.hdResolveTask.control = "STOP" : m.hdResolveTask = invalid
        if m.lacResolveTask <> invalid then m.lacResolveTask.control = "STOP" : m.lacResolveTask = invalid
        if m.liveTvScreen <> invalid
            m.liveTvScreen.visible = false
            m.liveTvScreen.isFullscreen = false
        end if
        m.player.statusMessage = ""
        m.player.control = "stop"
        m.player.visible = false
    end if
    ' Render the error overlay even when playback began outside a detail screen.
    m.vodDetailOverlay.visible = true
    m.content.visible = false

    RenderVodDetail()
    m.top.SetFocus(true)
end sub

sub ApplyVodSeekBurst(key as String)
    if key <> m.seekBurstKey
        m.seekBurstKey = key
        m.seekBurstCount = 0
    end if
    m.seekBurstCount = m.seekBurstCount + 1
    if m.seekBurstCount > 5 then m.seekBurstCount = 5
    if m.seekBurstTimer <> invalid
        m.seekBurstTimer.control = "stop"
        m.seekBurstTimer.UnobserveField("fire")
    end if
    m.seekBurstTimer = CreateObject("roSGNode", "Timer")
    if m.seekBurstTimer <> invalid
        m.seekBurstTimer.duration = 1.4
        m.seekBurstTimer.repeat = false
        m.seekBurstTimer.ObserveField("fire", "OnVodSeekBurstTimeout")
        m.seekBurstTimer.control = "start"
    end if
    steps = [120, 120, 240, 240, 480]
    seconds = steps[m.seekBurstCount - 1]
    m.player.seekBurstSeconds = seconds
    if key = "right"
        m.player.transport = "seekfwd"
    else
        m.player.transport = "seekback"
    end if
end sub
sub OnVodSeekBurstTimeout(event as Object)
    timer = event.GetRoSGNode()
    if timer <> invalid and m.seekBurstTimer <> invalid and timer.isSameNode(m.seekBurstTimer)
        timer.UnobserveField("fire")
        m.seekBurstTimer = invalid
    end if
    m.seekBurstKey = ""
    m.seekBurstCount = 0
end sub

sub StopVodSeekHold()
    if m.seekHoldTimer5 <> invalid
        m.seekHoldTimer5.control = "stop"
        m.seekHoldTimer5.UnobserveField("fire")
    end if
    if m.seekHoldTimer10 <> invalid
        m.seekHoldTimer10.control = "stop"
        m.seekHoldTimer10.UnobserveField("fire")
    end if
    m.seekHoldTimer5 = invalid
    m.seekHoldTimer10 = invalid
    m.seekHoldKey = ""
    m.seekHoldTier = 0
end sub

function TryAutoBridgeVodOnError() as Boolean
    if m.lastVodPlaybackItem <> invalid
        if m.vodWaterfallAttempt = invalid then m.vodWaterfallAttempt = 0
        if m.vodWaterfallAttempt < 2
            m.vodWaterfallAttempt = m.vodWaterfallAttempt + 1
            m.vodErrorActive = false
            m.player.statusMessage = ""
            if m.lastVodPlaybackItem._isHdOnline = true or m.lastVodPlaybackItem._isLacartoonsEp = true
                if m.lastVodPlaybackItem._isLacartoonsEp = true and m.lastVodPlaybackItem._hdRawItem = invalid
                    it = m.lastVodPlaybackItem
                    epUse = AsInt(it.episodeNumber)
                    if SafeStr(it.jkSlug) <> "" and AsInt(it.globalEpisode) > 0 then epUse = AsInt(it.globalEpisode)
                    m.lastVodPlaybackItem["_hdRawItem"] = {
                        kind: "episode",
                        provider: "multirepo",
                        tmdbId: SafeStr(it.tmdbId),
                        providerTmdbId: SafeStr(it.tmdbId),
                        jkSlug: SafeStr(it.jkSlug),
                        title: SafeStr(it.name),
                        seriesTitle: SafeStr(it.cleanTitle),
                        originalTitle: SafeStr(it.originalTitle),
                        season: AsInt(it.seasonNumber),
                        episode: epUse
                    }
                    m.lastVodPlaybackItem["kind"] = "episode"
                    m.lastVodPlaybackItem["provider"] = "multirepo"
                end if
                StartOnlineHdPlaybackWithAttempt(m.lastVodPlaybackItem, m.vodWaterfallAttempt)
                return true
            else if m.lastVodPlaybackItem._bridgedH264 <> true
                m.lastVodPlaybackItem["_bridgedH264"] = true
                BridgePortalItemToH264(m.lastVodPlaybackItem, m.lastVodPlaybackSeriesMode)
                return true
            end if
        else if m.vodWaterfallAttempt = 2
            m.vodWaterfallAttempt = 3
            m.vodErrorActive = false
        end if
    end if
    return false
end function

sub InitializeHomeScreenVodState()
    m.hdOptionCache = {}
    m.seekHoldTimer5 = invalid
    m.seekHoldTimer10 = invalid
    m.seekHoldKey = ""
    m.seekHoldTier = 0
    m.seekBurstKey = ""
    m.seekBurstCount = 0
    m.seekBurstTimer = invalid
    m.VOD_GENRES = [
        { name: "Catálogo completo", tag: "" }
    ]
    m.SERIES_GENRES = [
        { name: "Catálogo completo", tag: "" }
    ]
    m.ANIME_GENRES = [
        { name: "Catálogo de JKAnime", tag: "__AN_JK__",       isTmdbDiscover: true, tmdbMode: "anime_jkanime", tmdbGenre: "", forceKind: "series" }
    ]
    m.LACARTOONS_GENRES = [
        { name: "Todas las caricaturas",   tag: "__LAC_ALL__",    isLacartoons: true, lacCat: "all" }
        { name: "Cartoon Network",              tag: "__LAC_CN__",     isLacartoons: true, lacCat: "cn" }
        { name: "Nickelodeon",                  tag: "__LAC_NICK__",   isLacartoons: true, lacCat: "nick" }
        { name: "Fox Kids y Jetix",             tag: "__LAC_FOX__",    isLacartoons: true, lacCat: "fox" }
        { name: "Hanna-Barbera",                tag: "__LAC_HB__",     isLacartoons: true, lacCat: "hb" }
        { name: "Disney Clásico",               tag: "__LAC_DISNEY__", isLacartoons: true, lacCat: "disney" }
        { name: "Warner",               tag: "__LAC_WARNER__", isLacartoons: true, lacCat: "warner" }
        { name: "Marvel y DC",                  tag: "__LAC_MARVEL__", isLacartoons: true, lacCat: "marvel" }
    ]
    m.vodCodecCache = {}
    m.vodAudioCache = {}
    m.activeVodCodecKey = ""
    m.codecWarningDlg = invalid
    m.codecPendingIdx = -1
    m.codecPendingKey = ""
    m.codecWarningAcceptedKey = ""
    m.seriesMode      = false
    m.seriesContentId = ""
    m.seriesPoster    = ""
    m.shuffleVodInitialPage = false
    m.vodDetailMode = ""
    m.vodDetailItem = invalid
    m.vodDetailData = invalid
    m.vodDetailSeries = invalid
    m.vodDetailSeriesData = invalid
    m.vodDetailEpisodes = []
    m.vodDetailSeasons = []
    m.vodDetailSeasonIdx = 0
    m.vodDetailEpisodeIdx = 0
    m.vodDetailRegion = "play"
    m.vodDetailSources = []
    m.vodDetailSourceIdx = 0
    m.vodDetailLoading = false
    m.detailTask = invalid
    m.vodErrorActive = false
    m.vodErrorFormat = false
    m.vodErrorChoice = 0
    m.vodErrorCode = "VOD-002"
    m.lastVodPlaybackItem = invalid
    m.lastVodPlaybackSeriesMode = false
    m.lastVodPlaybackSeriesId = ""
end sub
