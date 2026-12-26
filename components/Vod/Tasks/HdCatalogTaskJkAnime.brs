' Módulo extraído de components/Vod/Tasks/HdCatalogTask.brs.
' Comparte el contexto SceneGraph/Task m con el coordinador.

function rpScrapeJkAnimeHtml(html as string, seen as object, items as object) as integer
    added = 0
    if html = "" then return 0
    rxJk = CreateObject("roRegex", "var\s+animes\s*=\s*(\{.*?\});", "s")
    mJk = rxJk.match(html)
    if mJk.count() > 1
        jkJson = ParseJson(mJk[1])
        if type(jkJson) = "roAssociativeArray" and type(jkJson.data) = "roArray"
            for each row in jkJson.data
                if type(row) = "roAssociativeArray"
                    slug = orbitText(row.slug, 150)
                    title = orbitText(row.title, 200)
                    if slug <> "" and title <> ""
                        id = "jk-" + slug
                        if not seen.doesExist(id)
                            seen[id] = true
                            img = orbitText(row.image, 600)
                            if left(img, 2) = "//" then img = "https:" + img
                            if left(img, 1) = "/" then img = "https://cdn.jkdesu.com" + img
                            items.push({
                                id: id,
                                tmdbId: "",
                                jkSlug: slug,
                                kind: "series",
                                provider: "jkanime",
                                providerId: orbitInteger(row.id, 999999999, 1),
                                providerSlug: slug,
                                title: title,
                                originalTitle: title,
                                description: orbitText(row.synopsis, 1200),
                                poster: img,
                                background: img,
                                year: "",
                                isFramex: false
                            })
                            added = added + 1
                        end if
                    end if
                end if
            end for
        end if
    end if
    if added = 0
        quotes = chr(34) + "'"
        rxCard = CreateObject("roRegex", "href=[" + quotes + "]https?://jkanime\.net/([a-z0-9-]+)/[" + quotes + "][^>]*>[\s\S]{1,600}?<img[^>]+src=[" + quotes + "](https?://[^" + quotes + "]+)[" + quotes + "]", "i")
        matches = rxCard.matchAll(html)
        for each mh in matches
            if mh.count() > 2
                slug = orbitText(mh[1], 150)
                img = orbitText(mh[2], 600)
                if slug <> "" and slug <> "directorio" and slug <> "buscar" and slug <> "horario" and slug <> "top"
                    id = "jk-" + slug
                    if not seen.doesExist(id)
                        seen[id] = true
                        pretty = slug.replace("-", " ")
                        items.push({
                            id: id,
                            tmdbId: "",
                            jkSlug: slug,
                            kind: "series",
                            provider: "jkanime",
                            providerId: 1,
                            providerSlug: slug,
                            title: pretty,
                            originalTitle: pretty,
                            description: "Anime disponible en el repositorio completo de JKAnime en 1080p.",
                            poster: img,
                            background: img,
                            year: "",
                            isFramex: false
                        })
                        added = added + 1
                    end if
                end if
            end if
        end for
    end if
    return added
end function

function rpResolveJkAnimeSlugEp(slug as string, epNum as integer, fetcher as dynamic, decoderAccept as dynamic, retry as integer) as object
    res = { ok: false, url: "", mediaHeaders: {} }
    if slug = "" then return res
    rpResetTimerBudget()
    jkEpUrl = "https://jkanime.net/" + slug + "/" + epNum.toStr() + "/"
    jkResp = fetcher(jkEpUrl, "page", "https://jkanime.net/")
    if jkResp.ok and jkResp.body <> ""
        rxPlayer = CreateObject("roRegex", "https://jkanime\.net/(jkplayer/[^" + chr(34) + "'\s>]+)", "i")
        pMatches = rxPlayer.matchAll(jkResp.body)
        for each pm in pMatches
            if pm.count() > 1
                rpResetTimerBudget()
                pUrl = "https://jkanime.net/" + pm[1].replace("&amp;", "&")
                pResp = fetcher(pUrl, "page", jkEpUrl)
                if pResp.ok and pResp.body <> ""
                    mAtob = CreateObject("roRegex", "atob\(\s*[" + chr(34) + "']([A-Za-z0-9+/=]{16,})[" + chr(34) + "']\s*\)", "i").match(pResp.body)
                    if mAtob.count() > 1
                        decM3u = rpHdCinecalidadBase64(mAtob[1])
                        if left(decM3u, 4) = "http"
                            res.ok = true
                            res.url = decM3u
                            res.mediaHeaders = { Referer: "https://jkanime.net/", "User-Agent": rpHdTaskUserAgent() }
                            return res
                        end if
                    end if
                    dirHit = rpHdExtractDirectFromEmbedHtml(pResp.body, "https://jkanime.net/", fetcher, decoderAccept, retry)
                    if dirHit.ok
                        res.ok = true
                        res.url = dirHit.url
                        res.mediaHeaders = dirHit.mediaHeaders
                        return res
                    end if
                end if
            end if
        end for
    end if
    return res
end function
