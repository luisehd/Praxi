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

function LiveLocalCategoryLabel(bucket as String) as String
    if bucket = "cine" then return "Cine y series"
    if bucket = "sports" then return "Deportes"
    if bucket = "kids" then return "Infantil"
    if bucket = "doc" then return "Documentales"
    if bucket = "novedades" then return "Novedades"
    return "Otros"
end function

function LiveLocalBuildChannelIndexes(channels as Object) as Object
    byCategory = {}
    byId = {}
    if channels = invalid then return { byCategory: byCategory, byId: byId }
    for each channel in channels
        if m.top.cancelRequested then return { byCategory: {}, byId: {} }
        if channel <> invalid
            locked = (channel.isLock = true or LiveLocalText(channel.restricted) = "1")
            if not locked
                bucket = LCase(LiveLocalText(channel.categoryName).Trim())
                if bucket = ""
                    bucket = "otros"
                end if
                bucketChannels = byCategory[bucket]
                if bucketChannels = invalid then bucketChannels = []
                bucketChannels.Push(channel)
                byCategory[bucket] = bucketChannels
                channelId = LiveLocalText(channel.id).Trim()
                if channelId = "" then channelId = LiveLocalText(channel.channelCode).Trim()
                if channelId <> "" then byId[LCase(channelId)] = channel
            end if
        end if
    end for
    return { byCategory: byCategory, byId: byId }
end function

function LiveLocalBuildCategories(channels as Object) as Object
    counts = {}
    order = []
    for each channel in channels
        if m.top.cancelRequested then return []
        if channel <> invalid
            locked = (channel.isLock = true or LiveLocalText(channel.restricted) = "1")
            if not locked
                bucket = LCase(LiveLocalText(channel.categoryName).Trim())
                if bucket = ""
                    bucket = "otros"
                end if
                if counts[bucket] = invalid
                    counts[bucket] = 0
                    order.Push(bucket)
                end if
                counts[bucket] = counts[bucket] + 1
            end if
        end if
    end for
    categories = []
    for each bucket in order
        if m.top.cancelRequested then return []
        if counts[bucket] > 0
            categories.Push({ id: bucket, label: LiveLocalCategoryLabel(bucket), count: counts[bucket] })
        end if
    end for
    return categories
end function

function LiveLocalNeedsLogos(channels as Object) as Boolean
    for each channel in channels
        if m.top.cancelRequested then return false
        if LiveLocalText(channel.showIconUrl).Trim() = "" then return true
    end for
    return false
end function

function LiveLocalLoadLogos() as Object
    if m.top.cancelRequested then return {}
    raw = ReadAsciiFile("pkg:/data/channel-logos.json")
    if raw = "" or m.top.cancelRequested then return {}
    parsed = ParseJSON(raw)
    if parsed = invalid then return {}
    return parsed
end function

sub LiveLocalApplyLogos(channels as Object, logos as Object)
    if logos = invalid then return
    for each channel in channels
        if m.top.cancelRequested then return
        if LiveLocalText(channel.showIconUrl).Trim() = ""
            logo = LiveLocalLogo(channel, logos)
            if logo <> ""
                channel["showIconUrl"] = logo
                channel["posterUrl"] = logo
            end if
        end if
    end for
end sub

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

function LiveLocalSafeHeaderValue(value as Dynamic) as String
    out = LiveLocalText(value).Replace(Chr(13), "").Replace(Chr(10), "").Trim()
    if Len(out) > 2048 then out = Left(out, 2048)
    return out
end function

sub LiveLocalApplyVlcHeader(headers as Object, optionText as String)
    splitPos = Instr(1, optionText, "=")
    if splitPos <= 1 then return
    optionName = LCase(Left(optionText, splitPos - 1).Trim())
    optionValue = Mid(optionText, splitPos + 1).Trim()
    if Len(optionValue) >= 2
        if Left(optionValue, 1) = Chr(34) and Right(optionValue, 1) = Chr(34)
            optionValue = Mid(optionValue, 2, Len(optionValue) - 2)
        end if
    end if
    headerName = ""
    if optionName = "http-user-agent"
        headerName = "User-Agent"
    else if optionName = "http-referrer" or optionName = "http-referer"
        headerName = "Referer"
    else if optionName = "http-origin"
        headerName = "Origin"
    else if optionName = "http-cookie"
        headerName = "Cookie"
    else if optionName = "http-authorization"
        headerName = "Authorization"
    end if
    safeValue = LiveLocalSafeHeaderValue(optionValue)
    if headerName <> "" and safeValue <> "" then headers[headerName] = safeValue
end sub

sub LiveLocalApplyExtHttp(headers as Object, jsonText as String)
    parsed = ParseJSON(jsonText)
    if type(parsed) <> "roAssociativeArray" then return
    for each headerName in parsed
        safeName = LiveLocalSafeHeaderValue(headerName)
        safeValue = LiveLocalSafeHeaderValue(parsed[headerName])
        if safeName <> "" and safeValue <> "" and Len(safeName) <= 128
            headers[safeName] = safeValue
        end if
    end for
end sub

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

' Devuelve la posición de la coma que separa los atributos del nombre del canal.
' Ignora las comas dentro de comillas (por ejemplo, en un User-Agent como "KHTML, like Gecko").
function LiveLocalExtinfCommaPos(line as String) as Integer
    inQuotes = false
    for charPos = 1 to Len(line)
        ch = Mid(line, charPos, 1)
        if ch = Chr(34)
            inQuotes = not inQuotes
        else if ch = "," and not inQuotes
            return charPos
        end if
    end for
    return 0
end function

function ParseM3uContent(content as String) as Object
    channels = []
    lines = content.Replace(Chr(13), "").Split(Chr(10))
    currentChannel = invalid
    currentHeaders = {}
    for each rawLine in lines
        if m.top.cancelRequested then return []
        line = rawLine.Trim()
        if Left(line, 8) = "#EXTINF:"
            commaPos = LiveLocalExtinfCommaPos(line)
            if commaPos = 0 then commaPos = Instr(1, line, ",")
            if commaPos > 0
                channelName = Mid(line, commaPos + 1).Trim()
                tvgId = LiveLocalM3uAttribute(line, "tvg-id")
                tvgName = LiveLocalM3uAttribute(line, "tvg-name")
                tvgLogo = LiveLocalM3uAttribute(line, "tvg-logo")
                groupTitle = LiveLocalM3uAttribute(line, "group-title")
                tvgCountry = LiveLocalM3uAttribute(line, "tvg-country")
                tvgLanguage = LiveLocalM3uAttribute(line, "tvg-language")
                if channelName = "" then channelName = tvgName
                if channelName = "" then channelName = tvgId
                currentChannel = {
                    id: tvgId,
                    tvgId: tvgId,
                    name: channelName,
                    logo: tvgLogo,
                    groupTitle: groupTitle,
                    tvgCountry: tvgCountry,
                    tvgLanguage: tvgLanguage,
                    headers: {},
                    url: ""
                }
                currentHeaders = {}
            else
                currentChannel = invalid
                currentHeaders = {}
            end if
        else if currentChannel <> invalid and Left(UCase(line), 11) = "#EXTVLCOPT:"
            LiveLocalApplyVlcHeader(currentHeaders, Mid(line, 12))
            currentChannel.headers = currentHeaders
        else if currentChannel <> invalid and Left(UCase(line), 9) = "#EXTHTTP:"
            LiveLocalApplyExtHttp(currentHeaders, Mid(line, 10))
            currentChannel.headers = currentHeaders
        else if line <> "" and Left(line, 1) <> "#" and currentChannel <> invalid
            currentChannel.url = line
            currentChannel.headers = currentHeaders
            channels.Push(currentChannel)
            currentChannel = invalid
            currentHeaders = {}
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
    if Instr(1, low, "novedad") > 0 or Instr(1, low, "new") > 0 then return "novedades"
    return "otros"
end function

' countryCode vacío = lista de idioma (spa); con código = lista de ese país.
function BuildLiveLocalM3uChannels(m3uContent as String, logos as Object, countryCode as String) as Object
    channels = []
    seenIds = {}
    parsedChannels = ParseM3uContent(m3uContent)
    for each item in parsedChannels
        if m.top.cancelRequested then exit for
        if channels.Count() >= 2000 then exit for
        url = LiveLocalText(item.url).Trim()
        channelId = LiveLocalText(item.id).Trim()
        channelName = LiveLocalText(item.name).Trim()
        if channelId = "" then channelId = channelName
        if channelName = "" then channelName = channelId
        if (not PraxiLiveChannelExcluded(channelName, LiveLocalText(item.tvgCountry), LiveLocalText(item.tvgLanguage))) and LiveLocalIsHttp(url) and channelId <> ""
            channelKey = LCase(channelId)
            existingIndex = seenIds[channelKey]
            if existingIndex <> invalid
                ' Un mismo tvg-id puede publicar varias URLs; conservarlas como alternativas del canal.
                existingChannel = channels[existingIndex]
                urlExists = false
                for urlIndex = 0 to existingChannel.candidateUrls.Count() - 1
                    if existingChannel.candidateUrls[urlIndex] = url
                        urlExists = true
                        exit for
                    end if
                end for
                if not urlExists
                    existingChannel.candidateUrls.Push(url)
                    headers = item.headers
                    if type(headers) <> "roAssociativeArray" then headers = {}
                    existingChannel.candidateHeaders.Push(headers)
                end if
            else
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
                    candidateHeaders: [item.headers],
                    channelCode: "DIRECT_MULTI:" + url,
                    countryCode: countryCode,
                    _isLocalLive: true
                }
                logo = LiveLocalLogo(item, logos)
                channel["showIconUrl"] = logo
                channel["posterUrl"] = logo
                channels.Push(channel)
                seenIds[channelKey] = channels.Count() - 1
            end if
        end if
    end for
    return {
        channels: channels,
        categories: LiveLocalBuildCategories(channels)
    }
end function

function DownloadLiveLocalM3u(sourceKey as String) as String
    m3uUrl = LiveSourceUrl(sourceKey)
    if m3uUrl = "" then return ""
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
    if m.top.cancelRequested then return
    sourceKey = LCase(LiveLocalText(m.top.sourceKey).Trim())
    if sourceKey = "" then sourceKey = "spa"
    countryCode = ""
    if sourceKey <> "spa" then countryCode = sourceKey
    m3uContent = DownloadLiveLocalM3u(sourceKey)
    if m.top.cancelRequested then return
    if m3uContent <> ""
        remoteData = BuildLiveLocalM3uChannels(m3uContent, {}, countryCode)
        if m.top.cancelRequested then return
        ' Una lista descargada sin canales válidos sigue siendo correcta: el país muestra "sin canales".
        if remoteData.channels.Count() > 0 or m3uContent <> ""
            if LiveLocalNeedsLogos(remoteData.channels)
                logos = LiveLocalLoadLogos()
                if m.top.cancelRequested then return
                LiveLocalApplyLogos(remoteData.channels, logos)
            end if
            if m.top.cancelRequested then return
            m.top.result = {
                ok: true,
                sourceKey: sourceKey,
                message: "Lista M3U cargada desde internet.",
                channels: remoteData.channels,
                categories: remoteData.categories,
                channelIndexes: LiveLocalBuildChannelIndexes(remoteData.channels),
                source: "remote",
                refreshGeneration: m.top.refreshGeneration,
                refreshChannelId: m.top.refreshChannelId
            }
            return
        end if
    end if
    if m.top.cancelRequested then return
    msg = "No se pudo descargar la lista de canales de iptv-org."
    if m3uContent <> "" then msg = "La lista de canales de iptv-org no tiene canales disponibles."
    m.top.result = {
        ok: false,
        sourceKey: sourceKey,
        message: msg,
        channels: [],
        categories: [],
        channelIndexes: {},
        source: "remote",
        refreshGeneration: m.top.refreshGeneration,
        refreshChannelId: m.top.refreshChannelId
    }
end sub
