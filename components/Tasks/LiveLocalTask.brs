sub init()
    m.top.functionName = "runLiveLocalRequest"
end sub

function LiveLocalText(value as Dynamic) as String
    if value = invalid then return ""
    if GetInterface(value, "ifString") <> invalid then return value
    if GetInterface(value, "ifInt") <> invalid then return value.ToStr()
    if GetInterface(value, "ifFloat") <> invalid then return value.ToStr()
    return ""
end function

function LiveLocalIsHttp(url as String) as Boolean
    low = LCase(url.Trim())
    return Left(low, 7) = "http://" or Left(low, 8) = "https://"
end function

function LiveLocalBucket(category as String) as String
    low = LCase(category)
    if low = "sports" or Instr(1, low, "sport") > 0 or Instr(1, low, "deport") > 0 then return "sports"
    if low = "kids" or Instr(1, low, "kid") > 0 or Instr(1, low, "infantil") > 0 then return "kids"
    if low = "doc" or Instr(1, low, "document") > 0 then return "doc"
    if low = "cine" or Instr(1, low, "cine") > 0 or Instr(1, low, "movie") > 0 then return "cine"
    return "novedades"
end function

function LiveLocalUrls(item as Object) as Object
    urls = []
    seen = {}
    source = item.candidateUrls
    if source <> invalid and source.Count() > 0
        for each rawUrl in source
            url = LiveLocalText(rawUrl).Trim()
            if LiveLocalIsHttp(url)
                key = LCase(url)
                if seen[key] = invalid
                    seen[key] = true
                    urls.Push(url)
                end if
            end if
        end for
    else
        code = LiveLocalText(item.channelCode).Trim()
        if Left(code, 13) = "DIRECT_MULTI:"
            code = Mid(code, 14)
        else if Left(code, 7) = "DIRECT:"
            code = Mid(code, 8)
        end if
        for each rawUrl in code.Split("|")
            url = rawUrl.Trim()
            if LiveLocalIsHttp(url)
                key = LCase(url)
                if seen[key] = invalid
                    seen[key] = true
                    urls.Push(url)
                end if
            end if
        end for
    end if
    return urls
end function

function LiveLocalLogo(item as Object, logos as Object) as String
    for each field in ["showIconUrl", "posterUrl", "showPosterUrl", "logo", "icon", "image", "poster"]
        value = LiveLocalText(item[field]).Trim()
        if (Left(LCase(value), 7) = "http://" or Left(LCase(value), 8) = "https://" or Left(value, 6) = "pkg:/") and value <> "pkg:/images/cats/cat_pluto.png"
            return value
        end if
    end for
    if logos <> invalid
        for each field in ["logoId", "tvgId", "channelId", "id", "portalMatchHint", "name"]
            key = LiveLocalText(item[field]).Trim()
            if key <> ""
                logo = LiveLocalText(logos[key]).Trim()
                if Left(LCase(logo), 7) = "http://" or Left(LCase(logo), 8) = "https://" or Left(logo, 6) = "pkg:/"
                    return logo
                end if
            end if
        end for
    end if
    return ""
end function

function LiveLocalJoin(urls as Object) as String
    joined = ""
    for each url in urls
        if joined <> "" then joined = joined + "|"
        joined = joined + url
    end for
    return joined
end function

sub runLiveLocalRequest()
    channels = []
    byCategory = {}
    skippedNoDirect = 0
    raw = ReadAsciiFile("pkg:/data/cable_premium.json")
    if raw = ""
        m.top.result = { ok: false, message: "No se encontró data/cable_premium.json.", channels: channels, skippedNoDirect: 0, byCategory: byCategory }
        return
    end if
    cable = ParseJSON(raw)
    if cable = invalid
        m.top.result = { ok: false, message: "No se pudo interpretar data/cable_premium.json.", channels: channels, skippedNoDirect: 0, byCategory: byCategory }
        return
    end if
    logoRaw = ReadAsciiFile("pkg:/data/channel-logos.json")
    logos = {}
    if logoRaw <> ""
        parsedLogos = ParseJSON(logoRaw)
        if parsedLogos <> invalid then logos = parsedLogos
    end if

    categoryKeys = []
    for each key in cable
        if LCase(LiveLocalText(key)) <> "all" then categoryKeys.Push(key)
    end for
    if cable.all <> invalid then categoryKeys.Push("all")
    seenIds = {}
    for each categoryKey in categoryKeys
        if m.top.cancelRequested
            m.top.result = { ok: false, message: "Carga local cancelada.", channels: channels, skippedNoDirect: skippedNoDirect, byCategory: byCategory }
            return
        end if
        entries = cable[categoryKey]
        if entries <> invalid
            bucket = LiveLocalBucket(LiveLocalText(categoryKey))
            for each item in entries
                if m.top.cancelRequested
                    m.top.result = { ok: false, message: "Carga local cancelada.", channels: channels, skippedNoDirect: skippedNoDirect, byCategory: byCategory }
                    return
                end if
                if channels.Count() >= 2000 then exit for
                if item <> invalid
                    channelId = LiveLocalText(item.id).Trim()
                    if channelId = "" then channelId = LiveLocalText(item.name).Trim()
                    if channelId <> "" and seenIds[channelId] = invalid
                        urls = LiveLocalUrls(item)
                        if urls.Count() = 0
                            skippedNoDirect = skippedNoDirect + 1
                            seenIds[channelId] = true
                        else
                            channel = {}
                            for each field in item
                                channel[field] = item[field]
                            end for
                            channel["id"] = channelId
                            channel["name"] = LiveLocalText(item.name)
                            channel["categoryName"] = bucket
                            channel["group"] = bucket
                            channel["candidateUrls"] = urls
                            channel["channelCode"] = "DIRECT_MULTI:" + LiveLocalJoin(urls)
                            channel["_isLocalLive"] = true
                            logo = LiveLocalLogo(item, logos)
                            channel["showIconUrl"] = logo
                            channel["posterUrl"] = logo
                            channels.Push(channel)
                            seenIds[channelId] = true
                            if byCategory[bucket] = invalid then byCategory[bucket] = 0
                            byCategory[bucket] = byCategory[bucket] + 1
                        end if
                    end if
                end if
            end for
        end if
        if channels.Count() >= 2000 then exit for
    end for
    m.top.result = { ok: true, message: "Parrilla local cargada.", channels: channels, skippedNoDirect: skippedNoDirect, byCategory: byCategory }
end sub
