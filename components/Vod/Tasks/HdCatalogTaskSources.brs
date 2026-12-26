' Módulo extraído de components/Vod/Tasks/HdCatalogTask.brs.
' Comparte el contexto SceneGraph/Task m con el coordinador.

function rpHdTaskResolveItem(item as object, provider as string, answer as object, fetcher as dynamic, decoderAccept as dynamic, retry as integer) as object
    ' Bound the initial player API so it cannot consume the whole operation.
    rpHdTaskBeginSlice(4)
    endpoint = rpHdOnlineEndpoint(provider,"player",{id:item.providerId})
    response = rpHdTaskFetchJson(endpoint,fetcher)
    m.hdProviderDeadline = 0
    if not response.ok then return rpHdTaskFailure(answer,response)
    embeds = rpHdOnlineEmbeds(response.data)
    return rpHdTaskResolveEmbeds(embeds,provider,answer,fetcher,decoderAccept,retry)
end function

function rpHdTaskResolveEmbeds(embeds as object, provider as string, answer as object, fetcher as dynamic, decoderAccept as dynamic, retry = 0 as integer, embedReferer = "" as string, mediaReferer = "https://vimeos.net/" as string) as object
    count = embeds.count()
    if count > 6 then count = 6
    answer.embedAttempts = 0
    answer.variantAttempts = 0
    embedOffset = 0
    if count > 0 then embedOffset = retry mod count
    if embedReferer = "" then embedReferer = rpHdTaskProviderReferer(provider)
    for i = 0 to count-1
        embedIndex = (i+embedOffset) mod count
        embed = embeds[embedIndex]
        answer.embedAttempts++
        rpHdTaskBeginSlice(count-i)
        response = fetcher(embed.url,"embed",embedReferer)
        if response.cancelled then return rpHdTaskFailure(answer,response)
        if response.ok
            masterUrl = rpHdOnlineMediaUrl(response.body)
            if masterUrl <> ""
                response = fetcher(masterUrl,"media",mediaReferer)
                if response.cancelled then return rpHdTaskFailure(answer,response)
                if response.ok
                    master = rpHdOnlineMaster(response.body,masterUrl)
                    candidates = {variants:[],audioTracks:master.audioTracks,encrypted:false}
                    for each variant in master.variants
                        candidates.variants.push(variant)
                    end for
                    choices = rpHdTaskStableVariants(candidates,decoderAccept)
                    variantOffset = 0
                    if choices.count() > 0 then variantOffset = (retry \ count) mod choices.count()
                    for qualityAttempt = 0 to choices.count()-1
                        if rpHdTaskSliceExpired() then exit for
                        variantIndex = (qualityAttempt+variantOffset) mod choices.count()
                        selected = choices[variantIndex]
                        answer.variantAttempts++
                        child = fetcher(selected.url,"media",mediaReferer)
                        if child.cancelled then return rpHdTaskFailure(answer,child)
                        playable = child.ok and (rpHdTaskMediaManifest(child.body,selected.url) or instr(1, child.body, "#EXTM3U") > 0)
                        if playable
                            answer.url = selected.url
                            answer.streamFormat = "hls"
                            answer.mediaHeaders = {Referer:mediaReferer, "User-Agent":rpHdTaskUserAgent()}
                            answer.description = "H.264 · "+selected.height.toStr()+"p"
                            answer.language = embed.language
                            answer.width = selected.width
                            answer.height = selected.height
                            answer.codecs = selected.codecs
                            answer.seekSupport = "native-hls"
                            answer.attemptUsed = embedIndex+variantIndex*count
                            answer.ok = true
                            answer.message = ""
                            m.hdProviderDeadline = 0
                            return answer
                        end if
                    end for
                end if
            end if
        end if
    end for
    m.hdProviderDeadline = 0
    answer.message = "No hay una fuente H.264 compatible disponible para este título. Prueba otra opción."
    return answer
end function

function rpHdTaskStableVariants(master as object, decoderAccept as dynamic) as object
    choices = []
    candidates = {variants:master.variants,encrypted:master.encrypted}
    for attempt = 1 to 4
        selected = rpHdTaskSelectStableVariant(candidates,decoderAccept)
        if selected = invalid then exit for
        choices.push(selected)
        remaining = []
        for each variant in candidates.variants
            if variant.url <> selected.url then remaining.push(variant)
        end for
        candidates.variants = remaining
    end for
    return choices
end function

function rpHdTaskSelectStableVariant(master as object, decoderAccept as dynamic) as dynamic
    preferred = {variants:[],encrypted:master.encrypted}
    for each variant in master.variants
        height = orbitInteger(variant.height,1080)
        bandwidth = orbitInteger(variant.bandwidth,100000000)
        if height <= 720 and (bandwidth <= 4000000 or bandwidth = 0)
            preferred.variants.push(variant)
        end if
    end for
    selected = rpHdOnlineSelectVariant(preferred,decoderAccept)
    if selected <> invalid then return selected
    lower = {variants:[],encrypted:master.encrypted}
    for each variant in master.variants
        if variant.height <= 720 then lower.variants.push(variant)
    end for
    selected = rpHdOnlineSelectVariant(lower,decoderAccept)
    if selected <> invalid then return selected
    return rpHdOnlineSelectVariant(master,decoderAccept)
end function

function rpHdExtractDirectFromEmbedHtml(html as string, baseUrl as string, fetcher as dynamic, decoderAccept as dynamic, retry as integer) as object
    res = { ok: false, url: "", mediaHeaders: {} }
    if html = "" then return res

    ifr = rpHdCinehaxIframe(html)
    if ifr <> ""
        rpResetTimerBudget()
        ans = { ok: false, cancelled: false, message: "" }
        resolved = rpHdTaskResolveEmbeds([{ url: ifr, language: "Español Latino", quality: "1080p" }], "cinehax", ans, fetcher, decoderAccept, retry, baseUrl, "https://vimeos.net/")
        if resolved.ok and orbitText(resolved.url, 4000) <> ""
            return resolved
        end if
    end if

    quotes = chr(34) + "'"
    rxVim = CreateObject("roRegex", "(https://(?:[a-z0-9-]+\.)?(?:vimeos\.(?:net|zip)|fastream\.to)/(?:embed-)?[a-zA-Z0-9_-]+(?:\.html)?(?:\?[^" + quotes + "<>#\s\]*)?)", "i")
    mVim = rxVim.match(html)
    if mVim.count() > 1
        rpResetTimerBudget()
        embUrl = mVim[1].replace("&amp;", "&")
        mRef = "https://vimeos.net/"
        if instr(1, lcase(embUrl), "fastream") > 0 then mRef = "https://fastream.to/"
        ans = { ok: false, cancelled: false, message: "" }
        resolved = rpHdTaskResolveEmbeds([{ url: embUrl, language: "Español Latino", quality: "1080p" }], "cinehax", ans, fetcher, decoderAccept, retry, baseUrl, mRef)
        if resolved.ok and orbitText(resolved.url, 4000) <> ""
            return resolved
        end if
    end if

    rxB64 = CreateObject("roRegex", "data-src\s*=\s*[" + quotes + "]([A-Za-z0-9+/=]{20,4096})[" + quotes + "]", "i")
    mB64 = rxB64.match(html)
    if mB64.count() > 1
        decUrl = rpHdCinecalidadBase64(mB64[1])
        if left(decUrl, 8) = "https://" and not rpIsBlockedAdUrl(decUrl)
            rpResetTimerBudget()
            ans = { ok: false, cancelled: false, message: "" }
            resolved = rpHdTaskResolveEmbeds([{ url: decUrl, language: "Español Latino", quality: "1080p" }], "cinecalidad", ans, fetcher, decoderAccept, retry, baseUrl, "https://vimeos.net/")
            if resolved.ok and orbitText(resolved.url, 4000) <> ""
                return resolved
            end if
        end if
    end if

    unpacked = rpHdOnlineUnpack(html)
    rxM3u8 = CreateObject("roRegex", "(https?://[^" + quotes + "\s<>\]+?\.(?:m3u8|mp4)(?:\?[^" + quotes + "\s<>\]*)?)", "i")
    matches = rxM3u8.matchAll(unpacked)
    for each mHit in matches
        if mHit.count() > 1
            cand = mHit[1].replace("\/", "/")
            if not rpIsBlockedAdUrl(cand) and instr(1, lcase(cand), "2160") = 0 and instr(1, lcase(cand), "4k") = 0
                return {
                    ok: true,
                    url: cand,
                    streamFormat: "hls",
                    mediaHeaders: { Referer: baseUrl, "User-Agent": rpHdTaskUserAgent() }
                }
            end if
        end if
    end for

    return res
end function

function rpHdWaterfallResolveTask(request as object, fetcher as dynamic, decoderAccept as dynamic) as object
    ' Un solo plazo para toda la resolución, aunque cambie de proveedor o URL.
    m.hdOverallElapsed = CreateObject("roTimespan")
    m.hdOverallElapsed.mark()
    rpResetTimerBudget()
    answer = { ok: false, cancelled: false, message: "Buscando en repositorios de respaldo...", url: "", mediaHeaders: {} }
    rawItem = request.item
    if type(rawItem) <> "roAssociativeArray" then return answer
    kind = orbitText(rawItem.kind, 10)
    if kind <> "episode" then kind = "movie"
    prov = orbitText(rawItem.provider, 30)
    retry = orbitInteger(request.attempt, 999, 0)
    tmdbId = rpSafeNumStr(rawItem.tmdbId)
    if tmdbId = "" then tmdbId = rpSafeNumStr(rawItem.providerTmdbId)
    jkSlug = orbitText(rawItem.jkSlug, 150)
    if jkSlug = "" and prov = "jkanime" then jkSlug = orbitText(rawItem.providerSlug, 150)
    title = orbitText(rawItem.title, 200)
    seriesTitle = orbitText(rawItem.seriesTitle, 200)
    origTitle = orbitText(rawItem.originalTitle, 200)
    searchMain = title
    if kind = "episode" and seriesTitle <> "" then searchMain = seriesTitle
    pPos = instr(1, searchMain, "(")
    if pPos > 1 then searchMain = left(searchMain, pPos - 1).trim()
    bPos = instr(1, searchMain, "[")
    if bPos > 1 then searchMain = left(searchMain, bPos - 1).trim()
    seasonNum = orbitInteger(rawItem.season, 999, 1)
    if seasonNum < 1 then seasonNum = 1
    epNum = orbitInteger(rawItem.episode, 9999, 1)
    if epNum < 1 then epNum = 1

    if jkSlug <> "" or prov = "jkanime" or left(orbitText(rawItem.id, 40), 3) = "jk-" or left(orbitText(rawItem.id, 40), 5) = "jkep-"
        slugToTry = jkSlug
        if slugToTry = "" then slugToTry = orbitText(rawItem.providerSlug, 150)
        if slugToTry <> ""
            jkHit = rpResolveJkAnimeSlugEp(slugToTry, epNum, fetcher, decoderAccept, retry)
            if jkHit.ok
                answer.ok = true
                answer.url = jkHit.url
                answer.mediaHeaders = jkHit.mediaHeaders
                answer.provider = "jkanime"
                return answer
            end if
        end if
    end if

    if prov = "lamovie" or prov = "allcalidad" or prov = "cinehax" or prov = "seriesmetro" or prov = "cinecalidad"
        rpResetTimerBudget()
        nativeReq = { operation: "resolve", kind: kind, provider: prov, item: rawItem, attempt: retry, requestId: request.requestId }
        nativeAns = rpHdTaskExecute(nativeReq, fetcher, decoderAccept, invalid)
        if nativeAns.ok and orbitText(nativeAns.url, 4000) <> ""
            return nativeAns
        end if
    end if

    if tmdbId <> ""
        rpResetTimerBudget()
        vappUrl = "https://videoapp.mov/e/movie/" + tmdbId
        if kind = "episode"
            vappUrl = "https://videoapp.mov/e/tv/" + tmdbId + "/" + seasonNum.toStr() + "/" + epNum.toStr()
        end if
        vResp = fetcher(vappUrl, "player", "https://cinehax.org/")
        if vResp.ok and vResp.body <> ""
            hit = rpHdExtractDirectFromEmbedHtml(vResp.body, "https://videoapp.mov/", fetcher, decoderAccept, retry)
            if hit.ok
                answer.ok = true
                answer.url = hit.url
                answer.mediaHeaders = hit.mediaHeaders
                answer.provider = "videoapp"
                return answer
            end if
        end if
    end if

    if tmdbId <> ""
        for each fxSrv in ["barbarian", "archer", "goblin", "pekka"]
            rpResetTimerBudget()
            fxPath = "/embed/" + tmdbId + "?autoplay=1&muted=0&server=" + fxSrv
            if kind = "episode"
                fxPath = "/embed/" + tmdbId + "/" + seasonNum.toStr() + "/" + epNum.toStr() + "?autoplay=1&muted=0&server=" + fxSrv
            end if
            fxResp = fetcher("https://framextv.xyz" + fxPath, "page", "https://framextv.cc/")
            if fxResp.ok and fxResp.body <> ""
                hit = rpHdExtractDirectFromEmbedHtml(fxResp.body, "https://framextv.xyz/", fetcher, decoderAccept, retry)
                if hit.ok
                    answer.ok = true
                    answer.url = hit.url
                    answer.mediaHeaders = hit.mediaHeaders
                    answer.provider = "framextv"
                    return answer
                end if
            end if
        end for
    end if

    queries = []
    if searchMain <> "" then queries.push(searchMain)
    if origTitle <> "" and lcase(origTitle) <> lcase(searchMain) then queries.push(origTitle)

    repoList = ["lamovie", "allcalidad", "cinecalidad", "seriesmetro", "cinehax"]
    if kind = "episode" then repoList = ["lamovie", "allcalidad", "seriesmetro", "cinehax"]

    for each qTerm in queries
        for each rProv in repoList
            rpResetTimerBudget()
            catKind = "movie"
            if kind = "episode" then catKind = "series"
            catPage = rpHdTaskCatalogPage(rProv, catKind, 1, qTerm, fetcher)
            if catPage.ok and type(catPage.items) = "roArray" and catPage.items.count() > 0
                candItem = catPage.items[0]
                if kind = "movie"
                    rpResetTimerBudget()
                    resReq = { operation: "resolve", kind: "movie", provider: rProv, item: candItem, attempt: retry, requestId: request.requestId }
                    resAns = rpHdTaskExecute(resReq, fetcher, decoderAccept, invalid)
                    if resAns.ok and orbitText(resAns.url, 4000) <> ""
                        return resAns
                    end if
                else
                    candTmdb = rpSafeNumStr(candItem.providerTmdbId)
                    if candTmdb <> "" and candTmdb <> tmdbId
                        rpResetTimerBudget()
                        vUrl2 = "https://videoapp.mov/e/tv/" + candTmdb + "/" + seasonNum.toStr() + "/" + epNum.toStr()
                        vResp2 = fetcher(vUrl2, "player", "https://cinehax.org/")
                        if vResp2.ok and vResp2.body <> ""
                            hit2 = rpHdExtractDirectFromEmbedHtml(vResp2.body, "https://videoapp.mov/", fetcher, decoderAccept, retry)
                            if hit2.ok
                                answer.ok = true
                                answer.url = hit2.url
                                answer.mediaHeaders = hit2.mediaHeaders
                                answer.provider = "videoapp"
                                return answer
                            end if
                        end if
                    end if
                    rpResetTimerBudget()
                    metaReq = { operation: "meta", kind: "series", provider: rProv, item: candItem, season: seasonNum, requestId: request.requestId }
                    metaAns = rpHdTaskExecute(metaReq, fetcher, decoderAccept, invalid)
                    if metaAns.ok and metaAns.item <> invalid and type(metaAns.item.seasons) = "roArray"
                        chosenEp = invalid
                        for each sObj in metaAns.item.seasons
                            if type(sObj.episodes) = "roArray" and sObj.episodes.count() > 0
                                if chosenEp = invalid then chosenEp = sObj.episodes[0]
                                if orbitInteger(sObj.number, 999, 1) = seasonNum
                                    for each epCandidate in sObj.episodes
                                        if orbitInteger(epCandidate.episode, 9999, 1) = epNum
                                            chosenEp = epCandidate
                                            exit for
                                        end if
                                    end for
                                end if
                            end if
                        end for
                        if chosenEp <> invalid
                            rpResetTimerBudget()
                            epReq = { operation: "resolve", kind: "episode", provider: rProv, item: chosenEp, attempt: retry, requestId: request.requestId }
                            epAns = rpHdTaskExecute(epReq, fetcher, decoderAccept, invalid)
                            if epAns.ok and orbitText(epAns.url, 4000) <> ""
                                return epAns
                            end if
                        end if
                    end if
                end if
            end if
        end for
    end for

    if kind = "episode" and searchMain <> ""
        rpResetTimerBudget()
        jkSUrl = "https://jkanime.net/buscar/" + rpHdOnlineEscape(searchMain) + "/1/"
        jkSResp = fetcher(jkSUrl, "page", "https://jkanime.net/")
        if jkSResp.ok and jkSResp.body <> ""
            mSlug = CreateObject("roRegex", "href=" + chr(34) + "https?://jkanime\.net/([a-z0-9-]+)/" + chr(34), "i").match(jkSResp.body)
            if mSlug.count() > 1
                foundSlug = orbitText(mSlug[1], 150)
                if foundSlug <> "" and foundSlug <> "directorio" and foundSlug <> "buscar"
                    jkHit2 = rpResolveJkAnimeSlugEp(foundSlug, epNum, fetcher, decoderAccept, retry)
                    if jkHit2.ok
                        answer.ok = true
                        answer.url = jkHit2.url
                        answer.mediaHeaders = jkHit2.mediaHeaders
                        answer.provider = "jkanime"
                        return answer
                    end if
                end if
            end if
        end if
    end if

    answer.message = "No se encontró transmisión H.264 1080p disponible en los repositorios para este título."
    return answer
end function
