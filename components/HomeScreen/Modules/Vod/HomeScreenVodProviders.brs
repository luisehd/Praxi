' Servicios de catálogo, proveedores y resolución de fuentes VOD.
' Comparte el contexto m de HomeScreen.







sub LoadLacartoonsCatalog(lacCat as String, query as String)
    if m.lacTask <> invalid then m.lacTask.control = "STOP"
    m.lacTask = CreateObject("roSGNode", "LacartoonsTask")
    if m.lacTask = invalid
        LoadStaticHdCatalog(true, query)
        return
    end if
    m.lacTask.operation = "catalog"
    m.lacTask.categoryFilter = lacCat
    m.lacTask.searchQuery = query
    m.lacTask.ObserveField("result", "OnLacartoonsCatalogResp")
    m.lacTask.control = "RUN"
end sub

sub OnLacartoonsCatalogResp(event as Object)
    res = event.GetData()
    items = []
    if res <> invalid and res.items <> invalid then items = res.items
    m.items = items
    m.vodTotal = items.Count()
    m.vodLoadingMore = false
    m.gridIdx = 0
    m.rowOffset = 0
    m.gridState = Tern(items.Count() > 0, "ready", "empty")
    RenderHeader() : RenderGrid()
    MaybeEnterPending()
end sub

sub OnLacartoonsEpisodesResp(event as Object)
    taskNode = event.GetRoSGNode()
    if taskNode = invalid or m.detailTask = invalid then return
    if not taskNode.isSameNode(m.detailTask) then return
    res = event.GetData()
    if res <> invalid
        if SafeStr(res.enrichedPoster) <> "" and m.vodDetailSeries <> invalid
            m.vodDetailSeries.posterUrl = SafeStr(res.enrichedPoster)
            m.vodDetailSeries.showPosterUrl = SafeStr(res.enrichedPoster)
        end if
        if SafeStr(res.enrichedSynopsis) <> "" and m.vodDetailData <> invalid
            m.vodDetailData.synopsis = SafeStr(res.enrichedSynopsis)
        end if
    end if
    if res <> invalid and res.ok = true and res.seasons <> invalid and res.seasons.Count() > 0
        m.vodDetailSeasons = res.seasons
        m.vodDetailLoading = false
        RenderVodDetail()
        return
    end if
    sTitle = ""
    sTmdb = ""
    sJk = ""
    sOrig = ""
    if m.vodDetailSeries <> invalid
        sTitle = SafeStr(m.vodDetailSeries.cleanTitle)
        sTmdb = SafeStr(m.vodDetailSeries.tmdbId)
        sJk = SafeStr(m.vodDetailSeries.jkSlug)
        sOrig = SafeStr(m.vodDetailSeries.originalTitle)
        if sTitle = "" then sTitle = SafeStr(m.vodDetailSeries.name)
    end if
    if sTitle <> ""
        BridgeSerieEpisodesToH264(sTitle, sOrig, sTmdb, sJk)
        return
    end if
    m.vodDetailLoading = false
    RenderVodDetail()
end sub

sub StartLacartoonsEpPlayback(it as Object)
    if m.lacResolveTask <> invalid then m.lacResolveTask.control = "STOP"
    m.lacResolveTask = CreateObject("roSGNode", "LacartoonsTask")
    m.lacResolveTask.operation = "resolve"
    m.lacResolveTask.episodeUrl = SafeStr(it.episodeUrl)
    m.lacResolveTask.tmdbId = SafeStr(it.tmdbId)
    m.lacResolveTask.jkSlug = SafeStr(it.jkSlug)
    m.lacResolveTask.seasonNumber = AsInt(it.seasonNumber)
    m.lacResolveTask.episodeNumber = AsInt(it.episodeNumber)
    m.lacResolveTask.serieTitle = SafeStr(it.cleanTitle)
    m.lacResolveTask.originalTitle = SafeStr(it.originalTitle)
    m.lacResolveTask.ObserveField("result", "OnLacartoonsResolveResp")
    m.lacResolveTask.control = "RUN"
end sub

sub OnLacartoonsResolveResp(event as Object)
    if m.vodErrorActive then return
    res = event.GetData()
    if res <> invalid and res.ok = true and SafeStr(res.url) <> ""
        refHdr = SafeStr(res.referer)
        if refHdr = "" then refHdr = "https://www.lacartoons.com/"
        m.player.vodHeaders = { Referer: refHdr, "User-Agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36" }
        m.player.vodTitle = SafeStr(m.player.channelName)
        m.player.vodUrl = SafeStr(res.url)
        return
    end if
    if m.lastVodPlaybackItem <> invalid
        it = m.lastVodPlaybackItem
        epUse = AsInt(it.episodeNumber)
        if SafeStr(it.jkSlug) <> "" and AsInt(it.globalEpisode) > 0
            epUse = AsInt(it.globalEpisode)
        end if
        wfItem = {
            kind: "episode",
            provider: Tern(SafeStr(it.jkSlug) <> "", "jkanime", "multirepo"),
            tmdbId: SafeStr(it.tmdbId),
            providerTmdbId: SafeStr(it.tmdbId),
            jkSlug: SafeStr(it.jkSlug),
            providerSlug: SafeStr(it.jkSlug),
            title: SafeStr(it.name),
            seriesTitle: SafeStr(it.cleanTitle),
            originalTitle: SafeStr(it.originalTitle),
            season: AsInt(it.seasonNumber),
            episode: epUse
        }
        StartOnlineHdPlayback({
            kind: "episode",
            provider: Tern(SafeStr(it.jkSlug) <> "", "jkanime", "multirepo"),
            _hdRawItem: wfItem
        })
    else
        ShowVodPlaybackError(false)
    end if
end sub

function CleanSearchTitleForBridge(rawTitle as String) as String
    t = rawTitle
    bracketPos = Instr(1, t, "[")
    if bracketPos > 1 then t = Left(t, bracketPos - 1)
    parenPos = Instr(1, t, "(")
    if parenPos > 1 then t = Left(t, parenPos - 1)
    return t.Trim()
end function

sub BridgePortalItemToH264(it as Object, isSeriesMode as Boolean)
    rawName = SafeStr(it.cleanTitle)
    if rawName = "" and m.vodDetailSeries <> invalid and isSeriesMode
        rawName = SafeStr(m.vodDetailSeries.name)
    end if
    if rawName = "" then rawName = SafeStr(it.name)
    q = CleanSearchTitleForBridge(rawName)
    sNum = AsInt(EpisodeSeasonKey(it))
    if sNum <= 0 then sNum = 1
    eNum = AsInt(EpisodeNumberText(it))
    if eNum <= 0 then eNum = 1

    wfRaw = {
        kind: Tern(isSeriesMode, "episode", "movie"),
        provider: "multirepo",
        tmdbId: SafeStr(it.tmdbId),
        providerTmdbId: SafeStr(it.tmdbId),
        title: q,
        seriesTitle: q,
        originalTitle: SafeStr(it.originalTitle),
        season: sNum,
        episode: eNum
    }
    StartOnlineHdPlayback({
        kind: Tern(isSeriesMode, "episode", "movie"),
        provider: "multirepo",
        _hdRawItem: wfRaw
    })
end sub

sub BridgeSerieEpisodesToH264(title as String, origTitle as String, tmdbId as String, jkSlug as String)
    q = CleanSearchTitleForBridge(title)
    if m.detailTask <> invalid then m.detailTask.control = "STOP"
    hdTask = CreateObject("roSGNode", "HdCatalogTask")
    hdTask.operation = "tmdb_meta"
    hdTask.kind = "series"
    hdTask.provider = Tern(jkSlug <> "", "jkanime", "multirepo")
    hdTask.item = {
        kind: "series",
        provider: Tern(jkSlug <> "", "jkanime", "multirepo"),
        tmdbId: tmdbId,
        providerTmdbId: tmdbId,
        jkSlug: jkSlug,
        providerSlug: jkSlug,
        title: q,
        originalTitle: origTitle
    }
    m.detailTask = hdTask
    m.detailTask.ObserveField("result", "OnHdDetailResp")
    m.detailTask.control = "RUN"
end sub


sub StopHdCatalogTask()
    if m.hdCatTask <> invalid
        m.hdCatTask.cancelRequested = true
        m.hdCatTask.UnobserveField("result")
        m.hdCatTask.control = "STOP"
    end if
    m.hdCatTask = invalid
end sub

' Caché de opciones de reproducción por título durante 10 minutos (solo búsquedas completas).
function FxOptionCacheHit(key as String)
    if m.hdOptionCache = invalid then return false
    if not m.hdOptionCache.DoesExist(key) then return false
    entry = m.hdOptionCache[key]
    if entry.done <> true then return false
    return (FxNowSeconds() - entry.at) < 600
end function

sub FxOptionCacheStart(key as String)
    if m.hdOptionCache = invalid then m.hdOptionCache = {}
    m.hdOptionCache[key] = { at: FxNowSeconds(), done: false, items: [] }
end sub

sub FxOptionCachePush(raw as Object)
    key = SafeStr(m.hdOptionKey)
    if key = "" or m.hdOptionCache = invalid then return
    if not m.hdOptionCache.DoesExist(key) then return
    m.hdOptionCache[key].items.Push(raw)
end sub

sub FxOptionCacheDone()
    key = SafeStr(m.hdOptionKey)
    if key = "" or m.hdOptionCache = invalid then return
    if m.hdOptionCache.DoesExist(key) then m.hdOptionCache[key].done = true
end sub

sub FxOptionCacheApply(key as String)
    entry = m.hdOptionCache[key]
    if m.vodDetailSources = invalid then m.vodDetailSources = []
    for each raw in entry.items
        opt = ConvertHdOnlineItem(raw)
        alreadyExists = false
        for each current in m.vodDetailSources
            if SafeStr(current.provider) = SafeStr(opt.provider) then alreadyExists = true : exit for
        end for
        if not alreadyExists then m.vodDetailSources.Push(opt)
    end for
    SortVodDetailSources()
end sub

sub LoadStaticHdCatalog(isSeriesSection as Boolean, query as String)
    raw = ReadAsciiFile("pkg:/data/hd-library.json")
    parsed = ParseJSON(raw)
    out = []
    q = LCase(query.Trim())
    if parsed <> invalid
        srcList = Tern(isSeriesSection, parsed.series, parsed.movies)
        if srcList <> invalid
            for each entry in srcList
                title = SafeStr(entry.title)
                desc = SafeStr(entry.description)
                if q = "" or Instr(1, LCase(title + " " + desc), q) > 0
                    out.Push({
                        id: SafeStr(entry.id),
                        contentId: SafeStr(entry.id),
                        name: title + " [1080p]",
                        posterUrl: SafeStr(entry.poster),
                        showPosterUrl: SafeStr(entry.poster),
                        directUrl: SafeStr(entry.directUrl),
                        synopsis: desc,
                        releaseYear: SafeStr(entry.year),
                        kind: Tern(isSeriesSection, "series", "movie"),
                        programType: Tern(isSeriesSection, "teleplay", "movie"),
                        videoCodec: "H.264/AVC",
                        resolution: "1080p FHD",
                        _isHdStatic: true
                    })
                end if
            end for
        end if
    end if
    m.items = out
    m.vodTotal = out.Count()
    m.vodLoadingMore = false
    m.gridIdx = 0
    m.rowOffset = 0
    m.gridState = Tern(out.Count() > 0, "ready", "empty")
    RenderHeader() : RenderGrid()
end sub

sub LoadTmdbDiscoverCatalog(mode as String, isSeriesSection as Boolean, page as Integer, genreId as String)
    StopHdCatalogTask()
    m.hdCatTask = CreateObject("roSGNode", "HdCatalogTask")
    if m.hdCatTask = invalid
        LoadStaticHdCatalog(isSeriesSection, "")
        return
    end if
    m.hdCatTask.operation = "tmdb_discover"
    m.hdCatTask.kind = Tern(isSeriesSection, "series", "movie")
    m.hdCatTask.provider = mode
    m.hdCatTask.providerStartIndex = 0
    if mode = "framextv_movies" then m.hdCatTask.providerStartIndex = m.framextvMovieProviderStartIndex
    m.hdCatTask.query = genreId
    m.hdCatTask.skip = (page - 1) * 20
    m.hdCatTask.ObserveField("result", "OnOnlineHdCatalogResp")
    m.hdCatTask.control = "RUN"
end sub

function ConvertHdOnlineItem(raw as Object) as Object
    knd = SafeStr(raw.kind)
    badge = "1080p"
    if SafeStr(raw.provider) = "jkanime"
        badge = "JKAnime 1080p"
    end if
    tId = SafeStr(raw.tmdbId)
    if tId = "" then tId = SafeStr(raw.providerTmdbId)
    return {
        id: SafeStr(raw.id),
        contentId: SafeStr(raw.id),
        tmdbId: tId,
        jkSlug: SafeStr(raw.jkSlug),
        name: SafeStr(raw.title),
        cleanTitle: SafeStr(raw.title),
        sourceBadge: badge,
        audioLanguage: SafeStr(raw.audioLanguage),
        originalTitle: SafeStr(raw.originalTitle),
        posterUrl: SafeStr(raw.poster),
        showPosterUrl: SafeStr(raw.poster),
        backdropUrl: SafeStr(raw.background),
        synopsis: SafeStr(raw.description),
        releaseYear: SafeStr(raw.year),
        kind: knd,
        programType: Tern(knd = "series", "teleplay", "movie"),
        provider: SafeStr(raw.provider),
        sourceOptions: raw.sourceOptions,
        videoCodec: "H.264/AVC",
        resolution: "1080p FHD",
        _isHdOnline: true,
        _hdRawItem: raw
    }
end function

sub OnOnlineHdCatalogResp(event as Object)
    taskNode = event.GetRoSGNode()
    if taskNode = invalid or m.hdCatTask = invalid then return
    if not taskNode.isSameNode(m.hdCatTask) then return
    res = event.GetData()
    m.vodLoadingMore = false
    if res = invalid or res.ok <> true or res.items = invalid or res.items.Count() = 0
        m.shuffleVodInitialPage = false
        m.items = []
        m.vodLoadingMore = false
        m.gridState = "empty"
        RenderHeader() : RenderGrid()
        MaybeEnterPending()
        return
    end if
    catalogItems = res.items
    if m.shuffleVodInitialPage = true
        catalogItems = ShuffleHdCatalogItems(res.items)
        m.shuffleVodInitialPage = false
    end if
    for each raw in catalogItems
        m.items.Push(ConvertHdOnlineItem(raw))
    end for
    if m.items.Count() = 0
        m.gridState = "empty"
        RenderHeader() : RenderGrid()
        return
    end if
    if res.hasMore = true
        m.vodTotal = m.items.Count() + 20
    else
        m.vodTotal = m.items.Count()
    end if
    m.gridState = Tern(m.items.Count() > 0, "ready", "empty")
    RenderHeader() : RenderGrid()
    MaybeEnterPending()
end sub


function ShuffleHdCatalogItems(items as Object) as Object
    shuffled = []
    for each item in items
        shuffled.Push(item)
    end for
    if shuffled.Count() > 1
        for i = shuffled.Count() - 1 to 1 step -1
            j = Rnd(i + 1) - 1
            swapItem = shuffled[i]
            shuffled[i] = shuffled[j]
            shuffled[j] = swapItem
        end for
    end if
    return shuffled
end function


' Identidad estable de una película: TMDB primero; título y año como alternativa.
function HdOnlineCatalogIdentity(it as Object) as String
    raw = it
    if it._hdRawItem <> invalid then raw = it._hdRawItem
    kind = SafeStr(raw.kind)
    tmdbId = SafeStr(raw.tmdbId)
    if tmdbId = "" then tmdbId = SafeStr(raw.providerTmdbId)
    if tmdbId <> "" then return kind+"|tmdb|"+tmdbId
    rawTitle = SafeStr(raw.title).Trim()
    year = SafeStr(raw.year)
    yearMatch = CreateObject("roRegex","\\(([0-9]{4})\\)","").Match(rawTitle)
    if year = "" and yearMatch.Count() > 1 then year = yearMatch[1]
    title = CreateObject("roRegex","\\s*[\\(\\[][^\\)\\]]*[\\)\\]]","").ReplaceAll(rawTitle,"")
    title = LCase(title.Trim())
    for each pair in [["á","a"],["é","e"],["í","i"],["ó","o"],["ú","u"],["ü","u"],["ñ","n"]]
        title = title.Replace(pair[0],pair[1])
    end for
    title = CreateObject("roRegex","[^a-z0-9]","").ReplaceAll(title,"")
    if title = "" then return ""
    return kind+"|"+title+"|"+year
end function

function HdProviderPriority(provider as String) as Integer
    p = LCase(SafeStr(provider))
    if p = "lamovie" then return 0
    if p = "allcalidad" then return 1
    if p = "cinecalidad" then return 2
    if p = "seriesmetro" then return 3
    if p = "cinehax" then return 4
    return 99
end function

' El metadato de audio del catálogo es lo único conocido al ordenar; la pista real se confirma al reproducir.
function VodSourceAudioIsForeign(item as Dynamic) as Boolean
    value = LCase(SafeStr(item.audioLanguage)).Replace("_", "-").Trim()
    if value = "" then return false
    if IsSpanishAudioLabel(value) then return false
    for each part in value.Replace("/", ",").Split(",")
        if IsSpanishAudioLabel(part.Trim()) then return false
    end for
    return true
end function

function VodSourceRank(item as Dynamic) as Integer
    rank = HdProviderPriority(SafeStr(item.provider))
    if VodSourceAudioIsForeign(item) then rank = rank + 100
    return rank
end function

sub SortVodDetailSources()
    if m.vodDetailSources = invalid or m.vodDetailSources.Count() < 2 then return
    selectedProvider = ""
    if m.vodDetailSourceIdx >= 0 and m.vodDetailSourceIdx < m.vodDetailSources.Count()
        selectedProvider = SafeStr(m.vodDetailSources[m.vodDetailSourceIdx].provider)
    end if
    for i = 0 to m.vodDetailSources.Count()-2
        for j = i+1 to m.vodDetailSources.Count()-1
            if VodSourceRank(m.vodDetailSources[j]) < VodSourceRank(m.vodDetailSources[i])
                swapItem = m.vodDetailSources[i]
                m.vodDetailSources[i] = m.vodDetailSources[j]
                m.vodDetailSources[j] = swapItem
            end if
        end for
    end for
    m.vodDetailSourceIdx = 0
    if selectedProvider <> ""
        for i = 0 to m.vodDetailSources.Count()-1
            if SafeStr(m.vodDetailSources[i].provider) = selectedProvider
                m.vodDetailSourceIdx = i
                exit for
            end if
        end for
    end if
end sub

sub StartHdMovieOptionSearch(item as Object)
    key = HdOnlineCatalogIdentity(item)
    if key = "" or item._hdRawItem = invalid then return
    if m.hdOptionKey = key and m.hdOptionTasks <> invalid and m.hdOptionTasks.Count() > 0 then return
    if FxOptionCacheHit(key)
        StopHdOptionTasks()
        FxOptionCacheApply(key)
        RenderVodDetail()
        return
    end if
    StopHdOptionTasks()
    seq = 1
    if m.hdOptionSeq <> invalid then seq = m.hdOptionSeq + 1
    m.hdOptionSeq = seq
    m.hdOptionKey = key
    FxOptionCacheStart(key)
    m.hdOptionRequestId = seq.ToStr()
    m.hdOptionTasks = []
    m.hdOptionExpectedCount = 0
    m.hdOptionRespondedCount = 0
    m.hdOptionSuccessCount = 0
    raw = item._hdRawItem

    ' Preparar todas las tareas antes de iniciarlas para que el indicador
    ' refleje el conjunto completo de proveedores pendientes.
    for each prov in ["lamovie", "allcalidad", "cinecalidad", "seriesmetro", "cinehax"]
        if prov <> SafeStr(raw.provider)
            t = CreateObject("roSGNode", "HdCatalogTask")
            if t <> invalid
                t.operation = "movie_option"
                t.kind = "movie"
                t.provider = prov
                t.item = raw
                t.requestId = m.hdOptionRequestId
                t.ObserveField("result", "OnHdOptionResp")
                m.hdOptionTasks.Push(t)
            else
                PraxiProviderLog(prov, "No se pudo crear tarea", "Peliculas")
            end if
        end if
    end for

    m.hdOptionExpectedCount = m.hdOptionTasks.Count()
    for each optionTask in m.hdOptionTasks
        PraxiProviderLog(SafeStr(optionTask.provider), "Búsqueda iniciada", "Peliculas")
    end for
    if m.hdOptionTasks.Count() > 0 then RenderVodDetail()
    for each optionTask in m.hdOptionTasks
        optionTask.control = "RUN"
    end for
end sub

sub StopHdOptionTasks()
    if m.hdOptionTasks <> invalid
        for each t in m.hdOptionTasks
            if t <> invalid then t.control = "STOP"
        end for
    end if
    m.hdOptionTasks = []
    m.hdOptionRequestId = ""
end sub

sub OnHdOptionResp(event as Object)
    taskNode = event.GetRoSGNode()
    wasActive = false
    if taskNode <> invalid and m.hdOptionTasks <> invalid
        remainingTasks = []
        for each activeTask in m.hdOptionTasks
            if activeTask <> invalid and activeTask.isSameNode(taskNode)
                wasActive = true
            else if activeTask <> invalid
                remainingTasks.Push(activeTask)
            end if
        end for
        m.hdOptionTasks = remainingTasks
    end if
    res = event.GetData()
    if not wasActive then return

    m.hdOptionRespondedCount = m.hdOptionRespondedCount + 1
    taskProvider = ""
    if taskNode <> invalid then taskProvider = SafeStr(taskNode.provider)
    responseOk = false
    if res <> invalid
        if SafeStr(res.provider) <> "" then taskProvider = SafeStr(res.provider)
        responseOk = (res.ok = true)
    end if
    if responseOk then m.hdOptionSuccessCount = m.hdOptionSuccessCount + 1
    PraxiProviderLog(taskProvider, "Respuesta ok=" + responseOk.ToStr() + " (" + m.hdOptionRespondedCount.ToStr() + "/" + m.hdOptionExpectedCount.ToStr() + ")")
    if responseOk then PraxiProviderLog(taskProvider, "Fuente disponible")

    if res = invalid or SafeStr(res.requestId) <> SafeStr(m.hdOptionRequestId)
        if m.vodDetailMode = "movie" then RenderVodDetail()
        return
    end if
    if res.ok = true and res.item <> invalid
        FxOptionCachePush(res.item)
    end if
    if res.ok = true and res.item <> invalid and m.vodDetailMode = "movie" and m.vodDetailSources <> invalid
        opt = ConvertHdOnlineItem(res.item)
        alreadyExists = false
        for each current in m.vodDetailSources
            if SafeStr(current.provider) = SafeStr(opt.provider) then alreadyExists = true : exit for
        end for
        if not alreadyExists then m.vodDetailSources.Push(opt)
        SortVodDetailSources()
    end if
    if m.hdOptionTasks.Count() = 0
        if m.hdOptionSuccessCount > 0 then FxOptionCacheDone()
        PraxiProviderLog(taskProvider, "Búsqueda finalizada; " + m.hdOptionSuccessCount.ToStr() + " fuentes disponibles de " + m.hdOptionExpectedCount.ToStr())
    end if
    if m.vodDetailMode = "movie" then RenderVodDetail()
end sub

sub OnHdDetailResp(event as Object)
    taskNode = event.GetRoSGNode()
    if taskNode = invalid or m.detailTask = invalid then return
    if not taskNode.isSameNode(m.detailTask) then return
    res = event.GetData()
    if res <> invalid and res.ok = true and res.item <> invalid
        it = res.item
        m.vodDetailData = {
            synopsis: SafeStr(it.description),
            releaseYear: SafeStr(it.year),
            videoCodec: "H.264/AVC",
            resolution: "1080p FHD · Sin Anuncios",
            audioLanguage: SafeStr(it.audioLanguage)
        }
        if m.vodDetailMode = "series" and it.seasons <> invalid
            m.vodDetailSeriesData = m.vodDetailData
            seasonsOut = []
            for each s in it.seasons
                epsOut = []
                if s.episodes <> invalid
                    for each ep in s.episodes
                        tId = SafeStr(ep.tmdbId)
                        if tId = "" then tId = SafeStr(ep.providerTmdbId)
                        epsOut.Push({
                            id: SafeStr(ep.id),
                            contentId: SafeStr(ep.id),
                            tmdbId: tId,
                            jkSlug: SafeStr(ep.jkSlug),
                            name: SafeStr(ep.title),
                            cleanTitle: SafeStr(ep.seriesTitle),
                            originalTitle: SafeStr(ep.originalTitle),
                            posterUrl: Tern(SafeStr(ep.poster) <> "", SafeStr(ep.poster), FirstImageUrl(m.vodDetailSeries)),
                            showPosterUrl: Tern(SafeStr(ep.poster) <> "", SafeStr(ep.poster), FirstImageUrl(m.vodDetailSeries)),
                            synopsis: SafeStr(ep.description),
                            releaseYear: SafeStr(ep.year),
                            seasonNumber: SafeStr(ep.season),
                            episodeNumber: SafeStr(ep.episode),
                            kind: "episode",
                            provider: SafeStr(ep.provider),
                            videoCodec: "H.264/AVC",
                            resolution: "1080p FHD",
                            _isHdOnline: true,
                            _hdRawItem: ep
                        })
                    end for
                end if
                if epsOut.Count() > 0
                    seasonsOut.Push({
                        key: SafeStr(s.number),
                        name: "Temporada " + SafeStr(s.number),
                        episodes: epsOut
                    })
                end if
            end for
            m.vodDetailSeasons = seasonsOut
        end if
    end if
    m.vodDetailLoading = false
    RenderVodDetail()
end sub

sub StartOnlineHdPlayback(it as Object)
    StartOnlineHdPlaybackWithAttempt(it, 0)
end sub

sub StartOnlineHdPlaybackWithAttempt(it as Object, attemptNum as Integer)
    if m.hdResolveTask <> invalid then m.hdResolveTask.control = "STOP"
    m.player.vodHeaders = invalid
    m.player.streamFormat = ""
    m.hdResolveTask = CreateObject("roSGNode", "HdCatalogTask")
    if m.hdResolveTask = invalid
        ShowVodPlaybackError(false)
        return
    end if
    m.hdResolveTask.operation = "waterfall_resolve"
    m.hdResolveTask.kind = Tern(SafeStr(it.kind) = "episode", "episode", "movie")
    m.hdResolveTask.provider = SafeStr(it.provider)
    m.hdResolveTask.item = it._hdRawItem
    m.hdResolveTask.attempt = attemptNum
    m.hdResolveTask.ObserveField("result", "OnHdResolveResp")
    m.hdResolveTask.control = "RUN"
end sub

sub OnHdResolveResp(event as Object)
    taskNode = event.GetRoSGNode()
    if taskNode = invalid or m.hdResolveTask = invalid then return
    if not taskNode.isSameNode(m.hdResolveTask) then return
    if m.vodErrorActive then return
    res = event.GetData()
    if res = invalid or res.ok <> true or SafeStr(res.url) = ""
        if TryAutoBridgeVodOnError() then return
        ShowVodPlaybackError(false)
        return
    end if
    m.player.statusMessage = ""
    playbackHeaders = {}
    if type(res.mediaHeaders) = "roAssociativeArray"
        for each headerName in res.mediaHeaders
            playbackHeaders[headerName] = res.mediaHeaders[headerName]
        end for
    end if
    if SafeStr(playbackHeaders["User-Agent"]) = ""
        playbackHeaders["User-Agent"] = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36"
    end if
    m.player.vodHeaders = playbackHeaders
    m.player.streamFormat = "hls"
    m.player.vodTitle = SafeStr(m.player.channelName)
    m.player.vodUrl = SafeStr(res.url)
end sub
