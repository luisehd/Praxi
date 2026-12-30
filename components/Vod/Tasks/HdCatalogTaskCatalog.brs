' Módulo extraído de components/Vod/Tasks/HdCatalogTask.brs.
' Comparte el contexto SceneGraph/Task m con el coordinador.

function rpHdTaskCatalogIdentity(item as dynamic) as string
    if type(item) <> "roAssociativeArray" then return ""
    title = lcase(orbitText(item.title,200).trim())
    for each pair in [["á","a"],["é","e"],["í","i"],["ó","o"],["ú","u"],["ü","u"],["ñ","n"]]
        title = title.replace(pair[0],pair[1])
    end for
    title = CreateObject("roRegex","[^a-z0-9]","").replaceAll(title,"")
    if title = "" then return ""
    return orbitText(item.kind,10)+"|"+title+"|"+orbitText(item.year,4)
end function

function rpHdTaskCopyCatalogItem(item as object) as object
    copy = {}
    for each key in item
        copy[key] = item[key]
    end for
    return copy
end function

function rpHdTaskMovieOption(request as object, answer as object, fetcher as dynamic) as object
    m.hdOverallElapsed = CreateObject("roTimespan")
    m.hdOverallElapsed.mark()
    rawItem = request.item
    provider = orbitText(answer.provider,30)
    if type(rawItem) <> "roAssociativeArray" or provider = "" or provider = "all" then return answer
    if orbitText(rawItem.kind,10) <> "movie" then return answer
    PraxiLogWrite("[Praxi][VOD] Tarea iniciada · fuente=" + PraxiProviderLogCode(provider))
    queries = []
    cleanT = rpHdTaskCleanTitle(orbitText(rawItem.title,200))
    if cleanT <> "" then queries.push(cleanT)
    origT = rpHdTaskCleanTitle(orbitText(rawItem.originalTitle,200))
    if origT <> "" and lcase(origT) <> lcase(cleanT) then queries.push(origT)
    for each qTerm in queries
        if rpHdTaskMovieOptionExpired()
            PraxiLogWrite("[Praxi][VOD] Tiempo agotado · fuente=" + PraxiProviderLogCode(provider))
            exit for
        end if
        catPage = rpHdTaskCatalogPage(provider,"movie",1,qTerm,fetcher)
        if catPage.ok and type(catPage.items) = "roArray"
            for each cand in catPage.items
                if type(cand) = "roAssociativeArray" and rpHdTaskSameMovie(rawItem,cand)
                    answer.ok = true
                    answer.item = cand
                    answer.message = ""
                    PraxiLogWrite("[Praxi][VOD] Coincidencia encontrada · fuente=" + PraxiProviderLogCode(provider))
                    return answer
                end if
            end for
        end if
    end for
    answer.message = "Esta fuente no tiene esta película."
    return answer
end function

function rpHdTaskMovieOptionExpired() as boolean
    if m.hdOverallElapsed <> invalid and m.hdOverallElapsed.totalMilliseconds() >= 60000 then return true
    if m.hdElapsed <> invalid and m.hdElapsed.totalMilliseconds() >= 60000 then return true
    return false
end function

function rpHdTaskSameMovie(card as object, cand as object) as boolean
    cardTmdb = orbitText(card.tmdbId,20)
    if cardTmdb = "" then cardTmdb = orbitText(card.providerTmdbId,20)
    candTmdb = orbitText(cand.tmdbId,20)
    if candTmdb = "" then candTmdb = orbitText(cand.providerTmdbId,20)
    if cardTmdb <> "" and candTmdb <> "" and cardTmdb = candTmdb then return true
    ' Los IDs pueden ser propios de cada proveedor; si difieren, validar título y año.
    cardYear = rpHdTaskMovieYear(card)
    candYear = rpHdTaskMovieYear(cand)
    if cardYear <> "" and candYear <> "" and cardYear <> candYear then return false
    cardKey = rpHdTaskTitleKey(orbitText(card.title,200))
    if cardKey = "" then return false
    candKey = rpHdTaskTitleKey(orbitText(cand.title,200))
    candOrig = rpHdTaskTitleKey(orbitText(cand.originalTitle,200))
    cardOrig = rpHdTaskTitleKey(orbitText(card.originalTitle,200))
    if cardKey = candKey then return true
    if candOrig <> "" and candOrig = cardKey then return true
    if cardOrig <> "" and cardOrig = candKey then return true
    return false
end function

function rpHdTaskMovieYear(item as object) as string
    year = orbitText(item.year,4)
    if year <> "" then return year
    title = orbitText(item.title,200)
    match = CreateObject("roRegex","\\(([0-9]{4})\\)","").Match(title)
    if match.Count() > 1 then return match[1]
    return ""
end function

function rpHdTaskCleanTitle(text as string) as string
    clean = CreateObject("roRegex","\\s*[\\(\\[][^\\)\\]]*[\\)\\]]","").replaceAll(text,"")
    return clean.trim()
end function

function rpHdTaskTitleKey(text as string) as string
    key = lcase(rpHdTaskCleanTitle(text))
    for each pair in [["á","a"],["é","e"],["í","i"],["ó","o"],["ú","u"],["ü","u"],["ñ","n"]]
        key = key.replace(pair[0],pair[1])
    end for
    return CreateObject("roRegex","[^a-z0-9]","").replaceAll(key,"")
end function

function rpHdTaskCombinedCatalog(request as object, answer as object, fetcher as dynamic, sources = invalid as dynamic) as object
    skip = orbitInteger(request.skip,200000)
    page = (skip \ 20)+1
    query = rpHdOnlineSearchQuery(request.query)
    if type(sources) <> "roArray" then sources = rpHdOnlineProviderIds()
    applicable = []
    for each value in sources
        source = rpHdOnlineProvider(value)
        if source <> "" and source <> "all"
            ' A movies-only adapter must not mask failures of every series source.
            if source <> "cinecalidad" or answer.kind <> "series" then applicable.push(source)
        end if
    end for
    sources = applicable
    pages = []
    failures = []
    successes = []
    total = 0
    totalKnown = true
    more = false
    rows = 0
    nextSkip = page*20
    count = sources.count()
    if count > 8 then count = 8
    for i = 0 to count-1
        source = rpHdOnlineProvider(sources[i])
        if source <> "" and source <> "all"
            rpHdTaskBeginSlice(count-i)
            response = rpHdTaskCatalogPage(source,answer.kind,page,query,fetcher)
            m.hdProviderDeadline = 0
            if response.cancelled then return rpHdTaskFailure(answer,response)
            if response.ok
                catalog = response
                if response.nextSkip > nextSkip then nextSkip = response.nextSkip
                pages.push(catalog.items)
                if catalog.items.count() > rows then rows = catalog.items.count()
                successes.push(source)
                total += catalog.total
                if catalog.totalKnown = false then totalKnown = false
                if catalog.total = 0 and (catalog.items.count() > 0 or catalog.hasMore) then totalKnown = false
                if catalog.hasMore then more = true
            else
                failures.push(source)
            end if
        end if
    end for
    answer.items = []
    seen = {}
    if rows > 200 then rows = 200
    for row = 0 to rows-1
        for each entries in pages
            if row < entries.count()
                item = entries[row]
                identity = rpHdTaskCatalogIdentity(item)
                if identity <> ""
                    if not seen.doesExist(identity)
                        item.sourceOptions = [rpHdTaskCopyCatalogItem(item)]
                        answer.items.push(item)
                        seen[identity] = answer.items.count()-1
                    else
                        existing = answer.items[seen[identity]]
                        duplicate = true
                        for each sourceOption in existing.sourceOptions
                            if sourceOption.provider = item.provider then duplicate = false
                        end for
                        if duplicate then existing.sourceOptions.push(rpHdTaskCopyCatalogItem(item))
                    end if
                end if
            end if
        end for
    end for
    answer.sourceFailures = failures
    answer.sourcesSearched = successes
    answer.partial = failures.count() > 0
    if failures.count() > 0 then totalKnown = false
    answer.totalKnown = totalKnown
    answer.total = 0
    if totalKnown then answer.total = total
    answer.hasMore = more
    answer.nextSkip = nextSkip
    answer.ok = successes.count() > 0
    if answer.ok
        answer.message = ""
        if answer.partial then answer.message = "Algunas fuentes no respondieron. Se muestran las opciones disponibles."
    else
        answer.message = "Ninguna fuente HD respondió. Vuelve a intentar la búsqueda."
    end if
    return answer
end function

function rpHdTaskCatalogPage(provider as string, kind as string, page as integer, query as string, fetcher as dynamic) as object
    currentPage = page
    catalog = {items:[],hasMore:false,nextPage:page+1,total:0}
    filtered = []
    for scan = 1 to 2
        if provider = "seriesmetro"
            response = rpHdSeriesmetroCatalogRequest({operation:"catalog",provider:provider,kind:kind,skip:(currentPage-1)*20,query:query},fetcher)
            if not response.ok then return response
            catalog = response
        else if provider = "cinecalidad"
            response = rpHdCinecalidadCatalogRequest({operation:"catalog",provider:provider,kind:kind,skip:(currentPage-1)*20,query:query},fetcher)
            if not response.ok then return response
            catalog = response
        else
            action = "catalog"
            if query <> "" then action = "search"
            endpoint = rpHdOnlineEndpoint(provider,action,{kind:kind,page:currentPage,query:query})
            response = rpHdTaskFetchCatalog(endpoint,provider,fetcher)
            if not response.ok then return response
            catalog = rpHdOnlineCatalog(response.data,provider,kind,currentPage)
        end if
        filtered = catalog.items
        if filtered.count() > 0 or not catalog.hasMore then exit for
        nextPage = orbitInteger(catalog.nextPage,100000,currentPage+1)
        if nextPage <= currentPage then exit for
        currentPage = nextPage
    end for
    nextPage = orbitInteger(catalog.nextPage,100000,currentPage+1)
    if nextPage <= currentPage then nextPage = currentPage+1
    return {ok:true,cancelled:false,message:"",items:filtered,hasMore:catalog.hasMore,nextSkip:(nextPage-1)*20,total:0,totalKnown:false}
end function

sub rpHdTaskBeginSlice(remaining as integer)
    m.hdProviderDeadline = 0
    if remaining < 1 then remaining = 1
    if m.hdElapsed <> invalid
        now = m.hdElapsed.totalMilliseconds()
        budget = (40000-now) \ remaining
        if budget < 0 then budget = 0
        m.hdProviderDeadline = now+budget
    end if
end sub

function rpHdTaskSliceExpired() as boolean
    ' El límite global no se reinicia al iniciar otra petición HTTP.
    if m.hdOverallElapsed <> invalid and m.hdOverallElapsed.totalMilliseconds() >= 40000 then return true
    if m.hdElapsed = invalid then return false
    now = m.hdElapsed.totalMilliseconds()
    if now >= 40000 then return true
    if GetInterface(m.hdProviderDeadline,"ifInt") <> invalid
        if m.hdProviderDeadline > 0 and now >= m.hdProviderDeadline then return true
    end if
    return false
end function

function rpHdTaskLoadEpisodes(parent as object, season as integer, fetcher as dynamic) as object
    answer = {ok:false,cancelled:false,message:"No se pudieron cargar los episodios HD.",seasons:[],seasonNumbers:[]}
    provider = parent.provider
    pages = []
    declared = []
    page = 1
    complete = false
    for attempt = 1 to 12
        endpoint = rpHdOnlineEndpoint(provider,"episodes",{id:parent.providerId,season:season,page:page})
        response = rpHdTaskFetchJson(endpoint,fetcher)
        if not response.ok then return rpHdTaskFailure(answer,response)
        normalized = rpHdOnlineEpisodes(response.data,provider,parent)
        pages.push(normalized.seasons)
        for each number in normalized.seasonNumbers
            if not rpHdTaskHasNumber(declared,number) then declared.push(number)
        end for
        if not normalized.hasMore or provider = "allcalidad"
            complete = true
            exit for
        end if
        if normalized.nextPage <= page then exit for
        page = normalized.nextPage
    end for
    if not complete
        answer.message = "Esta temporada es demasiado extensa para cargarla ahora. Vuelve a intentar."
        return answer
    end if
    merged = rpHdTaskMergeSeasons(pages,declared,season,provider = "allcalidad")
    answer.seasons = merged.seasons
    answer.seasonNumbers = merged.seasonNumbers
    answer.ok = answer.seasons.count() > 0
    if answer.ok then answer.message = ""
    return answer
end function

function rpHdTaskMergeSeasons(pages as object, declared as object, requested as integer, allLoaded as boolean) as object
    map = {}
    seen = {}
    for each page in pages
        for each season in page
            key = season.number.toStr()
            if not map.doesExist(key) then map[key] = {number:season.number,episodes:[],loaded:true}
            for each item in season.episodes
                if not seen.doesExist(item.id)
                    map[key].episodes.push(item)
                    seen[item.id] = true
                end if
            end for
        end for
    end for
    for each number in declared
        key = number.toStr()
        if not map.doesExist(key) then map[key] = {number:number,episodes:[],loaded:allLoaded or number = requested}
    end for
    answer = {seasons:[],seasonNumbers:[]}
    for number = 0 to 999
        key = number.toStr()
        if map.doesExist(key)
            map[key].episodes.sortBy("episode")
            answer.seasons.push(map[key])
            answer.seasonNumbers.push(number)
        end if
    end for
    return answer
end function

function rpHdTaskHasNumber(numbers as object, value as integer) as boolean
    for each number in numbers
        if number = value then return true
    end for
    return false
end function

function rpHdTaskInputItem(value as dynamic, provider as string) as dynamic
    if type(value) <> "roAssociativeArray" or provider = "" or provider = "all" then return invalid
    number = orbitInteger(value.providerId,999999999)
    kind = orbitText(value.kind,10)
    if number < 1 or rpHdOnlineProvider(value.provider) <> provider then return invalid
    if kind <> "movie" and kind <> "series" and kind <> "episode" then return invalid
    id = "hdo-"+provider+"-"+number.toStr()
    if value.id <> id then return invalid
    return {
        id:id,imdbId:"",kind:kind,library:"hd-online",provider:provider,providerId:number
        providerSlug:orbitText(value.providerSlug,200),title:orbitText(value.title,200)
        poster:orbitHttpsUrl(value.poster),background:orbitHttpsUrl(value.background)
        description:orbitText(value.description),year:orbitText(value.year,4)
        runtime:orbitInteger(value.runtime,86400),language:"",seasons:[]
        season:orbitInteger(value.season,999),episode:orbitInteger(value.episode,9999)
        seriesTitle:orbitText(value.seriesTitle,200)
    }
end function
