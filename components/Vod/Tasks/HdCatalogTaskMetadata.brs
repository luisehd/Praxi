' Módulo extraído de components/Vod/Tasks/HdCatalogTask.brs.
' Comparte el contexto SceneGraph/Task m con el coordinador.

function rpHdTmdbDiscoverTask(request as object, fetcher as dynamic) as object
    rpResetTimerBudget()
    kind = orbitText(request.kind, 10)
    if kind <> "series" then kind = "movie"
    skip = orbitInteger(request.skip, 200000)
    page = (skip \ 20) + 1
    if page < 1 then page = 1
    mode = orbitText(request.provider, 40)
    query = orbitText(request.query, 120).trim()
    isFramex = (instr(1, mode, "framextv") > 0)
    isAnime = (instr(1, mode, "anime") > 0)
    providerIds = rpHdOnlineProviderIds()
    startIndex = orbitInteger(request.providerStartIndex, 5)
    if startIndex < 0 or startIndex >= providerIds.count() then startIndex = 0
    providerOrder = []
    for offset = 0 to providerIds.count() - 1
        providerOrder.push(providerIds[(startIndex + offset) mod providerIds.count()])
    end for

    items = []
    seen = {}

    if mode = "anime_jkanime"
        if query <> ""
            rpResetTimerBudget()
            jkSearchUrl = "https://jkanime.net/buscar/" + rpHdOnlineEscape(query) + "/" + page.toStr() + "/"
            jkResp = fetcher(jkSearchUrl, "page", "https://jkanime.net/")
            if jkResp.ok and jkResp.body <> ""
                rpScrapeJkAnimeHtml(jkResp.body, seen, items)
            end if
        else
            pStart = (page - 1) * 2 + 1
            for pCur = pStart to pStart + 1
                rpResetTimerBudget()
                jkUrl = "https://jkanime.net/directorio?p=" + pCur.toStr()
                jkResp = fetcher(jkUrl, "page", "https://jkanime.net/")
                if jkResp.ok and jkResp.body <> ""
                    rpScrapeJkAnimeHtml(jkResp.body, seen, items)
                end if
            end for
        end if
        return {
            ok: (items.count() > 0),
            cancelled: false,
            operation: "tmdb_discover",
            kind: "series",
            provider: mode,
            items: items,
            hasMore: (items.count() >= 10),
            nextSkip: page * 20,
            total: 2400,
            totalKnown: false,
            message: ""
        }
    end if

    if isFramex
        if kind = "series" and page = 1 and query = ""
            rpResetTimerBudget()
            flashSearch = rpHdTaskCatalogPage("cinehax", "series", 1, "The Flash", fetcher)
            flashAdded = false
            if flashSearch.ok and type(flashSearch.items) = "roArray"
                for each fItem in flashSearch.items
                    if type(fItem) = "roAssociativeArray"
                        fItem.isFramex = true
                        fItem.tmdbId = orbitText(fItem.providerTmdbId, 20)
                        if fItem.tmdbId = "" then fItem.tmdbId = "60735"
                        items.push(fItem)
                        seen[fItem.id] = true
                        flashAdded = true
                        exit for
                    end if
                end for
            end if
            if not flashAdded
                items.push({
                    id: "fx-tv-60735",
                    tmdbId: "60735",
                    providerTmdbId: "60735",
                    kind: "series",
                    provider: "framextv",
                    providerId: 60735,
                    providerSlug: "the-flash",
                    title: "The Flash (2014)",
                    originalTitle: "The Flash",
                    description: "Barry Allen obtiene supervelocidad tras la explosión del acelerador de partículas de S.T.A.R. Labs y defiende Central City como Flash (FrameXTV /tv/60735).",
                    poster: "https://static.tvmaze.com/uploads/images/original_untouched/448/1121792.jpg",
                    background: "https://static.tvmaze.com/uploads/images/original_untouched/448/1121792.jpg",
                    year: "2014",
                    isFramex: true
                })
                seen["fx-tv-60735"] = true
            end if
        end if

        if mode = "framextv_anime"
            rpResetTimerBudget()
            chUrl = "https://cinehax.org/api/rest/v1/listing?kind=anime&order=recent&limit=20&page=" + page.toStr()
            chResp = rpHdTaskFetchCatalog(chUrl, "cinehax", fetcher)
            if chResp.ok and type(chResp.data) = "roAssociativeArray"
                chCat = rpHdCinehaxCatalog(chResp.data, "series", page)
                for each it in chCat.items
                    it.isFramex = true
                    it.tmdbId = orbitText(it.providerTmdbId, 20)
                    if not seen.doesExist(it.id)
                        seen[it.id] = true
                        items.push(it)
                    end if
                end for
            end if
            rpResetTimerBudget()
            jkUrl = "https://jkanime.net/directorio?p=" + page.toStr()
            jkResp = fetcher(jkUrl, "page", "https://jkanime.net/")
            if jkResp.ok and jkResp.body <> ""
                rpScrapeJkAnimeHtml(jkResp.body, seen, items)
            end if
        else
            ' Catálogo inicial equilibrado: contenido de varios proveedores, sin que uno solo
            ' consuma el límite de tarjetas antes de consultar a los demás.
            providerPages = []
            remainingProviders = 6
            if kind = "series" then remainingProviders = 5
            for each srcProv in providerOrder
                if kind <> "series" or srcProv <> "cinecalidad"
                    rpHdTaskBeginSlice(remainingProviders)
                    catPage = rpHdTaskCatalogPage(srcProv, kind, page, query, fetcher)
                    remainingProviders = remainingProviders - 1
                    if catPage.ok and type(catPage.items) = "roArray"
                        providerPages.push(catPage.items)
                    end if
                end if
            end for
            for row = 0 to 19
                for each entries in providerPages
                    if row < entries.count()
                        it = entries[row]
                        if type(it) = "roAssociativeArray"
                            it.isFramex = true
                            if orbitText(it.providerTmdbId, 20) <> ""
                                it.tmdbId = orbitText(it.providerTmdbId, 20)
                            end if
                            if not seen.doesExist(it.id)
                                seen[it.id] = true
                                items.push(it)
                            end if
                        end if
                    end if
                end for
                if items.count() >= 36 then exit for
            end for
        end if

        return {
            ok: (items.count() > 0),
            cancelled: false,
            operation: "tmdb_discover",
            kind: kind,
            provider: mode,
            items: items,
            hasMore: (items.count() >= 12),
            nextSkip: page * 20,
            total: 1000,
            totalKnown: false,
            message: ""
        }
    end if

    providerPages = []
    remainingProviders = 6
    if kind = "series" then remainingProviders = 5
    for each srcProv in providerOrder
        if kind <> "series" or srcProv <> "cinecalidad"
            rpHdTaskBeginSlice(remainingProviders)
            catPage = rpHdTaskCatalogPage(srcProv, kind, page, query, fetcher)
            remainingProviders = remainingProviders - 1
            if catPage.ok and type(catPage.items) = "roArray"
                providerPages.push(catPage.items)
            end if
        end if
    end for
    for row = 0 to 19
        for each entries in providerPages
            if row < entries.count()
                it = entries[row]
                if type(it) = "roAssociativeArray" and not seen.doesExist(it.id)
                    seen[it.id] = true
                    items.push(it)
                end if
            end if
        end for
        if items.count() >= 30 then exit for
    end for

    return {
        ok: (items.count() > 0),
        cancelled: false,
        operation: "tmdb_discover",
        kind: kind,
        provider: mode,
        items: items,
        hasMore: (items.count() >= 12),
        nextSkip: page * 20,
        total: items.count() * 10,
        totalKnown: false,
        message: ""
    }
end function

function rpHdTmdbMetaTask(request as object, fetcher as dynamic) as object
    rpResetTimerBudget()
    m.hdOverallElapsed = CreateObject("roTimespan")
    m.hdOverallElapsed.mark()
    answer = { ok: false, cancelled: false, message: "No se pudieron cargar los detalles." }
    rawItem = request.item
    if type(rawItem) <> "roAssociativeArray" then return answer
    kind = orbitText(rawItem.kind, 10)
    prov = orbitText(rawItem.provider, 30)
    tmdbId = rpSafeNumStr(rawItem.tmdbId)
    if tmdbId = "" then tmdbId = rpSafeNumStr(rawItem.providerTmdbId)
    title = orbitText(rawItem.title, 200)
    origTitle = orbitText(rawItem.originalTitle, 200)

    if prov = "jkanime" or orbitText(rawItem.jkSlug, 150) <> ""
        slug = orbitText(rawItem.providerSlug, 150)
        if slug = "" then slug = orbitText(rawItem.jkSlug, 150)
        if slug <> ""
            rpResetTimerBudget()
            jkDet = fetcher("https://jkanime.net/" + slug + "/", "page", "https://jkanime.net/")
            epCount = 24
            if jkDet.ok and jkDet.body <> ""
                mEpCnt = CreateObject("roRegex", "Episodios:\s*</span>\s*([0-9]+)", "i").match(jkDet.body)
                if mEpCnt.count() > 1 then epCount = orbitInteger(mEpCnt[1], 500, 24)
                mLastEp = CreateObject("roRegex", "href=" + chr(34) + "#pag([0-9]+)" + chr(34) + "[^>]*>\s*[0-9]+\s*-\s*([0-9]+)\s*</a>", "i")
                allPages = mLastEp.matchAll(jkDet.body)
                for each pgMatch in allPages
                    if pgMatch.count() > 2
                        hi = orbitInteger(pgMatch[2], 1200, 0)
                        if hi > epCount then epCount = hi
                    end if
                end for
            end if
            if epCount < 1 then epCount = 24
            if epCount > 300 then epCount = 300
            eps = []
            for eNum = 1 to epCount
                eps.push({
                    id: "jkep-" + slug + "-" + eNum.toStr(),
                    kind: "episode",
                    provider: "jkanime",
                    providerSlug: slug,
                    jkSlug: slug,
                    title: "Episodio " + eNum.toStr() + " - " + title,
                    seriesTitle: title,
                    season: 1,
                    episode: eNum,
                    poster: orbitText(rawItem.poster, 600),
                    description: orbitText(rawItem.description, 1000),
                    year: orbitText(rawItem.year, 4)
                })
            end for
            rawItem.seasons = [{ number: 1, episodes: eps, loaded: true }]
            answer.item = rawItem
            answer.ok = true
            answer.message = ""
            return answer
        end if
    end if

    if prov = "cinehax" or prov = "lamovie" or prov = "allcalidad" or prov = "seriesmetro" or prov = "cinecalidad"
        rpResetTimerBudget()
        subReq = { operation: "meta", kind: kind, provider: prov, item: rawItem, requestId: request.requestId }
        subAns = rpHdTaskExecute(subReq, fetcher, rpHdTaskCanDecode, invalid)
        if subAns.ok and subAns.item <> invalid
            return subAns
        end if
    end if

    if kind <> "series"
        answer.item = rawItem
        answer.ok = true
        answer.message = ""
        return answer
    end if

    queries = []
    cleanT = title
    pPos = instr(1, cleanT, "(")
    if pPos > 1 then cleanT = left(cleanT, pPos - 1).trim()
    bPos = instr(1, cleanT, "[")
    if bPos > 1 then cleanT = left(cleanT, bPos - 1).trim()
    if cleanT <> "" then queries.push(cleanT)
    if origTitle <> "" and lcase(origTitle) <> lcase(cleanT) then queries.push(origTitle)

    for each qStr in queries
        for each sProv in ["cinehax", "lamovie", "allcalidad", "seriesmetro"]
            rpResetTimerBudget()
            catPage = rpHdTaskCatalogPage(sProv, "series", 1, qStr, fetcher)
            if catPage.ok and type(catPage.items) = "roArray" and catPage.items.count() > 0
                cand = catPage.items[0]
                rpResetTimerBudget()
                metaReq = { operation: "meta", kind: "series", provider: sProv, item: cand, requestId: request.requestId }
                metaAns = rpHdTaskExecute(metaReq, fetcher, rpHdTaskCanDecode, invalid)
                if metaAns.ok and metaAns.item <> invalid and type(metaAns.item.seasons) = "roArray" and metaAns.item.seasons.count() > 0
                    if tmdbId <> ""
                        metaAns.item.tmdbId = tmdbId
                        metaAns.item.providerTmdbId = tmdbId
                    end if
                    return metaAns
                end if
            end if
        end for
    end for

    for each qStr in queries
        rpResetTimerBudget()
        tvmUrl = "https://api.tvmaze.com/singlesearch/shows?q=" + rpHdOnlineEscape(qStr) + "&embed=episodes"
        tvmResp = fetcher(tvmUrl, "api", "https://www.tvmaze.com/")
        if tvmResp.ok and tvmResp.body <> ""
            tvmData = ParseJson(tvmResp.body)
            if type(tvmData) = "roAssociativeArray"
                if type(tvmData.image) = "roAssociativeArray"
                    imgU = orbitText(tvmData.image.original, 600)
                    if imgU = "" then imgU = orbitText(tvmData.image.medium, 600)
                    if imgU <> "" and orbitText(rawItem.poster, 600) = "" then rawItem.poster = imgU
                end if
                if type(tvmData._embedded) = "roAssociativeArray" and type(tvmData._embedded.episodes) = "roArray"
                    seasonMap = {}
                    seasonNums = []
                    for each epObj in tvmData._embedded.episodes
                        if type(epObj) = "roAssociativeArray"
                            sNum = orbitInteger(epObj.season, 99, 1)
                            eNum = orbitInteger(epObj.number, 9999, 1)
                            if sNum >= 1 and sNum <= 10 and eNum >= 1
                                sKey = sNum.toStr()
                                if not seasonMap.doesExist(sKey)
                                    seasonMap[sKey] = []
                                    seasonNums.push(sNum)
                                end if
                                epPoster = orbitText(rawItem.poster, 600)
                                if type(epObj.image) = "roAssociativeArray" and orbitText(epObj.image.medium, 600) <> ""
                                    epPoster = orbitText(epObj.image.medium, 600)
                                end if
                                epName = orbitText(epObj.name, 200)
                                if epName = "" then epName = "Episodio " + eNum.toStr()
                                seasonMap[sKey].push({
                                    id: "tvm-ep-" + sKey + "-" + eNum.toStr(),
                                    tmdbId: tmdbId,
                                    providerTmdbId: tmdbId,
                                    kind: "episode",
                                    provider: "multirepo",
                                    title: "Ep. " + eNum.toStr() + " - " + epName,
                                    seriesTitle: cleanT,
                                    originalTitle: origTitle,
                                    season: sNum,
                                    episode: eNum,
                                    poster: epPoster,
                                    description: orbitText(epObj.summary, 1000).replace("<p>", "").replace("</p>", ""),
                                    year: left(orbitText(epObj.airdate, 20), 4)
                                })
                            end if
                        end if
                    end for
                    seasonsArr = []
                    for each sN in seasonNums
                        sK = sN.toStr()
                        if seasonMap.doesExist(sK) and seasonMap[sK].count() > 0
                            seasonsArr.push({ number: sN, episodes: seasonMap[sK], loaded: true })
                        end if
                    end for
                    if seasonsArr.count() > 0
                        rawItem.seasons = seasonsArr
                        answer.item = rawItem
                        answer.ok = true
                        answer.message = ""
                        return answer
                    end if
                end if
            end if
        end if
    end for

    return answer
end function
