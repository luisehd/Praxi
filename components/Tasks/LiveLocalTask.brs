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

function LiveLocalM3uAttribute(line as String, attribute as String) as String
    token = LCase(attribute) + "="
    startPos = Instr(1, LCase(line), token)
    if startPos = 0 then return ""
    valueStart = startPos + Len(token)
    if Mid(line, valueStart, 1) = Chr(34)
        valueStart = valueStart + 1
        valueEnd = Instr(valueStart, line, Chr(34))
    else
        valueEnd = Instr(valueStart, line, " ")
        if valueEnd = 0 then valueEnd = Len(line) + 1
    end if
    if valueEnd <= valueStart then return ""
    return Mid(line, valueStart, valueEnd - valueStart).Trim()
end function

function ParseM3uContent(content as String) as Object
    channels = []
    lines = content.Replace(Chr(13), "").Split(Chr(10))
    currentChannel = invalid
    for each rawLine in lines
        line = rawLine.Trim()
        if Left(line, 8) = "#EXTINF:"
            commaPos = Instr(1, line, ",")
            if commaPos > 0
                channelName = Mid(line, commaPos + 1).Trim()
                tvgId = LiveLocalM3uAttribute(line, "tvg-id")
                tvgName = LiveLocalM3uAttribute(line, "tvg-name")
                tvgLogo = LiveLocalM3uAttribute(line, "tvg-logo")
                groupTitle = LiveLocalM3uAttribute(line, "group-title")
                if channelName = "" then channelName = tvgName
                if channelName = "" then channelName = tvgId
                currentChannel = {
                    id: tvgId,
                    tvgId: tvgId,
                    name: channelName,
                    logo: tvgLogo,
                    groupTitle: groupTitle,
                    url: ""
                }
            else
                currentChannel = invalid
            end if
        else if line <> "" and Left(line, 1) <> "#" and currentChannel <> invalid
            currentChannel.url = line
            channels.Push(currentChannel)
            currentChannel = invalid
        end if
    end for
    return channels
end function

function MapCategory(group as String) as String
    low = LCase(group)
    if Instr(1, low, "deporte") > 0 or Instr(1, low, "sport") > 0 then return "sports"
    if Instr(1, low, "película") > 0 or Instr(1, low, "pelicula") > 0 or Instr(1, low, "movie") > 0 or Instr(1, low, "cine") > 0 then return "cine"
    if Instr(1, low, "niño") > 0 or Instr(1, low, "nino") > 0 or Instr(1, low, "kid") > 0 or Instr(1, low, "infantil") > 0 then return "kids"
    if Instr(1, low, "documental") > 0 or Instr(1, low, "documentary") > 0 then return "doc"
    return "novedades"
end function

function BuildLiveLocalM3uChannels(m3uContent as String, logos as Object) as Object
    channels = []
    byCategory = {}
    skippedNoDirect = 0
    seenIds = {}
    parsedChannels = ParseM3uContent(m3uContent)
    for each item in parsedChannels
        if channels.Count() >= 2000 then exit for
        url = LiveLocalText(item.url).Trim()
        channelId = LiveLocalText(item.id).Trim()
        channelName = LiveLocalText(item.name).Trim()
        if channelId = "" then channelId = channelName
        if channelName = "" then channelName = channelId
        if not LiveLocalIsHttp(url)
            skippedNoDirect = skippedNoDirect + 1
        else if channelId <> "" and seenIds[LCase(channelId)] = invalid
            bucket = MapCategory(LiveLocalText(item.groupTitle))
            channel = {
                id: channelId,
                name: channelName,
                tvgId: LiveLocalText(item.tvgId),
                groupTitle: LiveLocalText(item.groupTitle),
                categoryName: bucket,
                group: bucket,
                category: bucket,
                candidateUrls: [url],
                channelCode: "DIRECT_MULTI:" + url,
                _isLocalLive: true
            }
            logo = LiveLocalLogo(item, logos)
            channel["showIconUrl"] = logo
            channel["posterUrl"] = logo
            channels.Push(channel)
            seenIds[LCase(channelId)] = true
            if byCategory[bucket] = invalid then byCategory[bucket] = 0
            byCategory[bucket] = byCategory[bucket] + 1
        end if
    end for
    return {
        channels: channels,
        skippedNoDirect: skippedNoDirect,
        byCategory: byCategory
    }
end function

function DownloadLiveLocalM3u() as String
    m3uUrl = "https://iptv-org.github.io/iptv/languages/spa.m3u"
    tempFile = "tmp:/iptv_temp.m3u"
    port = CreateObject("roMessagePort")
    transfer = CreateObject("roUrlTransfer")
    transfer.setUrl(m3uUrl)
    transfer.setMessagePort(port)
    transfer.addHeader("User-Agent", "Praxi/6.0")
    transfer.enableEncodings(true)
    transfer.setCertificatesFile("common:/certs/ca-bundle.crt")
    transfer.initClientCertificates()
    downloaded = false
    m3uContent = ""
    if transfer.asyncGetToFile(tempFile)
        msg = wait(10000, port)
        if type(msg) = "roUrlEvent" and msg.getResponseCode() = 200
            m3uContent = ReadAsciiFile(tempFile)
            if m3uContent <> "" then downloaded = true
        else
            transfer.asyncCancel()
        end if
    end if
    DeleteFile(tempFile)
    if downloaded then return m3uContent
    return ""
end function

sub runLiveLocalRequest()
    channels = []
    byCategory = {}
    skippedNoDirect = 0
    logoRaw = ReadAsciiFile("pkg:/data/channel-logos.json")
    logos = {}
    if logoRaw <> ""
        parsedLogos = ParseJSON(logoRaw)
        if parsedLogos <> invalid then logos = parsedLogos
    end if

    if not m.top.cancelRequested
        m3uContent = DownloadLiveLocalM3u()
        if m3uContent <> ""
            remoteData = BuildLiveLocalM3uChannels(m3uContent, logos)
            if remoteData.channels.Count() > 0
                m.top.result = {
                    ok: true,
                    message: "Lista M3U cargada desde internet.",
                    channels: remoteData.channels,
                    skippedNoDirect: remoteData.skippedNoDirect,
                    byCategory: remoteData.byCategory
                }
                return
            end if
        end if
    end if

    raw = ReadAsciiFile("pkg:/data/cable_premium.json")
    if raw = ""
        m.top.result = { ok: false, message: "No se pudo cargar la lista M3U de internet ni data/cable_premium.json.", channels: channels, skippedNoDirect: 0, byCategory: byCategory }
        return
    end if
    cable = ParseJSON(raw)
    if cable = invalid
        m.top.result = { ok: false, message: "La lista M3U de internet falló y no se pudo interpretar data/cable_premium.json.", channels: channels, skippedNoDirect: 0, byCategory: byCategory }
        return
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
    m.top.result = {
        ok: channels.Count() > 0,
        message: "Lista M3U de internet no disponible; parrilla local cargada como fallback.",
        channels: channels,
        skippedNoDirect: skippedNoDirect,
        byCategory: byCategory
    }
end sub
