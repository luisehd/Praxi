sub init()
    m.top.functionName = "runLiveLocalRequest"
end sub

function LiveLocalStripOptionSuffix(value as String) as String
    if m.liveOptionRegex = invalid
        m.liveOptionRegex = CreateObject("roRegex", "\s*[\(\[]?\s*(opc|opcion|opción)\.?\s*[0-9]*\s*[\)\]]?\s*$", "i")
    end if
    if m.liveOptionRegex = invalid then return value.Trim()
    return m.liveOptionRegex.ReplaceAll(value.Trim(), "")
end function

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

function LiveLocalIsM3uContent(content as String) as Boolean
    if content.Trim() = "" then return false
    waitingForUrl = false
    for each rawLine in content.Replace(Chr(13), "").Split(Chr(10))
        line = rawLine.Trim()
        if Left(UCase(line), 8) = "#EXTINF:"
            waitingForUrl = true
        else if waitingForUrl and line <> "" and Left(line, 1) <> "#"
            if LiveLocalIsHttp(line) then return true
            waitingForUrl = false
        end if
    end for
    return false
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
    labels = {}
    order = []
    isAllChannels = (LCase(LiveLocalText(m.top.sourceKey).Trim()) = "all")
    for each channel in channels
        if m.top.cancelRequested then return []
        if channel <> invalid
            locked = (channel.isLock = true or LiveLocalText(channel.restricted) = "1")
            if not locked
                if isAllChannels
                    label = LiveLocalText(channel.groupTitle).Trim()
                    if label = "" then label = "Sin categoría"
                    bucket = LCase(label)
                else
                    bucket = LCase(LiveLocalText(channel.categoryName).Trim())
                    if bucket = "" then bucket = "otros"
                    label = LiveLocalCategoryLabel(bucket)
                end if
                if counts[bucket] = invalid
                    counts[bucket] = 0
                    labels[bucket] = label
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
            countryCode = ""
            if isAllChannels
                for each country in LiveCountryCatalog()
                    if LiveLocalCountryMatches(country.code, labels[bucket])
                        countryCode = country.code
                        exit for
                    end if
                end for
            end if
            categories.Push({ id: bucket, label: labels[bucket], count: counts[bucket], countryCode: countryCode })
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
        if (Left(LCase(value), 7) = "http://" or Left(LCase(value), 8) = "https://" or Left(value, 6) = "pkg:/")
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

function LiveLocalElapsedText(milliseconds as Integer) as String
    seconds = Int(milliseconds / 1000)
    millis = milliseconds mod 1000
    return seconds.ToStr() + "." + Right("00" + millis.ToStr(), 3)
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

' Idioma español declarado en tvg-language (prefiltro sin red de listas fijas). Se normaliza igual que los nombres.
function LiveLocalSpanishTag(language as String) as Boolean
    return PraxiLiveNameHasWord(language, ["ES", "ESP", "SPA", "LATINO", "ESPANOL", "SPANISH"])
end function

function LiveLocalSpanishEnglishComposite(value as String) as Boolean
    normalized = LCase(value).Replace(" ", "").Replace("_", "/").Replace("-", "/")
    return Instr(1, normalized, "esp/ingles") > 0 or Instr(1, normalized, "esp/eng") > 0 or Instr(1, normalized, "es/ingles") > 0 or Instr(1, normalized, "es/eng") > 0 or Instr(1, normalized, "spanish/english") > 0 or Instr(1, normalized, "espanol/ingles") > 0 or Instr(1, normalized, "español/ingles") > 0 or Instr(1, normalized, "spa/eng") > 0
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

function ParseM3uContent(content as String, popularIndex as Dynamic) as Object
    channels = []
    lines = content.Replace(Chr(13), "").Split(Chr(10))
    currentChannel = invalid
    currentHeaders = {}
    currentExtinf = ""
    for each rawLine in lines
        if m.top.cancelRequested then return []
        line = rawLine.Trim()
        if Left(line, 8) = "#EXTINF:"
            currentExtinf = line
            commaPos = LiveLocalExtinfCommaPos(line)
            if commaPos = 0 then commaPos = Instr(1, line, ",")
            if commaPos > 0
                rawChannelName = Mid(line, commaPos + 1).Trim()
                tvgId = LiveLocalM3uAttribute(line, "tvg-id")
                tvgName = LiveLocalM3uAttribute(line, "tvg-name")
                groupTitle = LiveLocalM3uAttribute(line, "group-title")
                channelName = rawChannelName
                if channelName = "" then channelName = tvgName
                if channelName = "" then channelName = tvgId
                if popularIndex <> invalid
                    currentChannel = {
                        id: tvgId,
                        tvgId: tvgId,
                        tvgName: tvgName,
                        name: channelName,
                        rawName: rawChannelName,
                        groupTitle: groupTitle,
                        headers: {},
                        url: ""
                    }
                else
                    currentChannel = {
                        id: tvgId,
                        tvgId: tvgId,
                        tvgName: tvgName,
                        name: channelName,
                        logo: LiveLocalM3uAttribute(line, "tvg-logo"),
                        groupTitle: groupTitle,
                        tvgCountry: LiveLocalM3uAttribute(line, "tvg-country"),
                        tvgLanguage: LiveLocalM3uAttribute(line, "tvg-language"),
                        headers: {},
                        url: ""
                    }
                end if
                currentHeaders = {}
            else
                currentChannel = invalid
                currentHeaders = {}
                currentExtinf = ""
            end if
        else if currentChannel <> invalid and Left(UCase(line), 11) = "#EXTVLCOPT:"
            LiveLocalApplyVlcHeader(currentHeaders, Mid(line, 12))
            currentChannel.headers = currentHeaders
        else if currentChannel <> invalid and Left(UCase(line), 9) = "#EXTHTTP:"
            LiveLocalApplyExtHttp(currentHeaders, Mid(line, 10))
            currentChannel.headers = currentHeaders
        else if line <> "" and Left(line, 1) <> "#" and currentChannel <> invalid
            keepChannel = true
            if popularIndex <> invalid
                popularMatches = LivePopularMatches(currentChannel, popularIndex)
                fillCandidate = ""
                if popularMatches.Count() = 0
                    fillCandidate = LivePopularFillCategory(LiveLocalText(currentChannel.groupTitle), LiveLocalText(currentChannel.rawName))
                end if
                if popularMatches.Count() = 0 and fillCandidate = "" then keepChannel = false
                if keepChannel
                    currentChannel.popularMatches = popularMatches
                    currentChannel.logo = LiveLocalM3uAttribute(currentExtinf, "tvg-logo")
                    currentChannel.tvgCountry = LiveLocalM3uAttribute(currentExtinf, "tvg-country")
                    currentChannel.tvgLanguage = LiveLocalM3uAttribute(currentExtinf, "tvg-language")
                end if
            end if
            if keepChannel
                currentChannel.url = line
                currentChannel.headers = currentHeaders
                channels.Push(currentChannel)
            end if
            currentChannel = invalid
            currentHeaders = {}
            currentExtinf = ""
        end if
    end for
    return channels
end function

function MapCategory(group as String) as String
    low = LCase(group)
    if Instr(1, low, "deporte") > 0 or Instr(1, low, "sport") > 0 then return "sports"
    if Instr(1, low, "película") > 0 or Instr(1, low, "pelicula") > 0 or Instr(1, low, "movie") > 0 or Instr(1, low, "cine") > 0 or Instr(1, low, "film") > 0 then return "cine"
    if Instr(1, low, "niño") > 0 or Instr(1, low, "nino") > 0 or Instr(1, low, "kid") > 0 or Instr(1, low, "infantil") > 0 or Instr(1, low, "children") > 0 or Instr(1, low, "cartoon") > 0 then return "kids"
    if Instr(1, low, "documental") > 0 or Instr(1, low, "documentary") > 0 then return "doc"
    if Instr(1, low, "novedad") > 0 or Instr(1, low, "new") > 0 or Instr(1, low, "news") > 0 or Instr(1, low, "noticia") > 0 then return "novedades"
    if Instr(1, low, "entertainment") > 0 or Instr(1, low, "series") > 0 then return "cine"
    return "otros"
end function

function LiveLocalCountryMatches(code as String, text as String) as Boolean
    low = LCase(text.Trim())
    if low = "" then return false
    if low = code or Instr(1, low, "[" + code + "]") > 0 then return true
    if Right(low, Len(code) + 1) = "." + code or Right(low, Len(code) + 1) = "-" + code then return true
    countryName = LCase(LiveCountryName(code))
    if countryName <> "" and Instr(1, low, countryName) > 0 then return true
    if code = "do" and Instr(1, low, "dominican republic") > 0 then return true
    if code = "sv" and Instr(1, low, "el salvador") > 0 then return true
    if code = "cr" and Instr(1, low, "costa rica") > 0 then return true
    if code = "gq" and Instr(1, low, "equatorial guinea") > 0 then return true
    if code = "pe" and Instr(1, low, "peru") > 0 then return true
    if code = "pa" and Instr(1, low, "panama") > 0 then return true
    if code = "es" and Instr(1, low, "spain") > 0 then return true
    if code = "mx" and Instr(1, low, "mexico") > 0 then return true
    if code = "mx" and Instr(1, low, "méxico") > 0 then return true
    return false
end function

function LiveLocalCountryItemMatches(item as Object, code as String, includeTvgCountry as Boolean) as Boolean
    if code = "" then return true
    if includeTvgCountry and LiveLocalCountryMatches(code, LiveLocalText(item.tvgCountry)) then return true
    if LiveLocalCountryMatches(code, LiveLocalText(item.groupTitle)) then return true
    if LiveLocalCountryMatches(code, LiveLocalText(item.id)) then return true
    if LiveLocalCountryMatches(code, LiveLocalText(item.name)) then return true
    return false
end function

function LiveLocalStripOptionAndQuality(value as String) as String
    low = LiveLocalStripOptionSuffix(value)
    words = low.Tokenize(" ")
    clean = ""
    for each word in words
        token = LCase(word.Trim().Replace(".", "").Replace(",", "").Replace(":", ""))
        if token <> "" and token <> "hd" and token <> "sd" and token <> "fhd" and token <> "uhd" and token <> "4k" and token <> "1080p" and token <> "720p" and token <> "2160p" and token <> "hevc" and token <> "h265"
            if clean <> "" then clean = clean + " "
            clean = clean + word.Trim()
        end if
    end for
    return clean.Trim()
end function

function LiveLocalNormalizeChannelName(value as String) as String
    return LivePopularNormalize(value)
end function

function LiveLocalCanonicalRegion(value as String) as String
    low = LCase(value.Trim())
    low = low.Replace("á", "a").Replace("é", "e").Replace("í", "i").Replace("ó", "o").Replace("ú", "u").Replace("ü", "u").Replace("ñ", "n")
    if low = "mx" or low = "mex" or low = "mexico" then return "mexico"
    if low = "ar" or low = "arg" or low = "argentina" then return "argentina"
    if low = "co" or low = "col" or low = "colombia" then return "colombia"
    if low = "cl" or low = "chi" or low = "chile" then return "chile"
    if low = "pe" or low = "per" or low = "peru" then return "peru"
    if low = "ve" or low = "ven" or low = "venezuela" then return "venezuela"
    if low = "ec" or low = "ecu" or low = "ecuador" then return "ecuador"
    if low = "us" or low = "usa" or low = "united states" then return "usa"
    if low = "es" or low = "esp" or low = "spain" or low = "espana" then return "spain"
    if low = "do" or low = "dominican republic" or low = "republica dominicana" then return "dominican_republic"
    if low = "sv" or low = "el salvador" then return "el_salvador"
    if low = "gt" or low = "guatemala" then return "guatemala"
    if low = "hn" or low = "honduras" then return "honduras"
    if low = "cr" or low = "costa rica" then return "costa_rica"
    if low = "pa" or low = "panama" then return "panama"
    if low = "uy" or low = "uruguay" then return "uruguay"
    if low = "py" or low = "paraguay" then return "paraguay"
    if low = "bo" or low = "bolivia" then return "bolivia"
    if low = "br" or low = "brazil" or low = "brasil" then return "brazil"
    if low = "ni" or low = "nicaragua" then return "nicaragua"
    if low = "cu" or low = "cuba" then return "cuba"
    if low = "pr" or low = "puerto rico" then return "puerto_rico"
    if low = "latam" or low = "latin america" or low = "latinamerica" or low = "latino america" or low = "latinoamerica" then return "latin_america"
    if low = "central america" then return "central_america"
    if low = "south america" then return "south_america"
    if low = "north america" then return "north_america"
    return low.Replace(" ", "_")
end function

function LiveLocalRegionSuffix(value as String) as String
    clean = LiveLocalStripOptionAndQuality(value)
    low = LCase(clean)
    low = low.Replace("á", "a").Replace("é", "e").Replace("í", "i").Replace("ó", "o").Replace("ú", "u").Replace("ü", "u").Replace("ñ", "n")
    regions = ["latin america south", "latin america", "latinamerica", "latino america", "latinoamerica", "central america", "south america", "north america", "latam", "mexico", "mex", "argentina", "arg", "colombia", "col", "chile", "chi", "peru", "per", "venezuela", "ven", "ecuador", "ecu", "guatemala", "gt", "honduras", "hn", "el salvador", "sv", "costa rica", "cr", "panama", "pa", "dominican republic", "republica dominicana", "do", "uruguay", "uy", "paraguay", "py", "bolivia", "bo", "brazil", "brasil", "br", "nicaragua", "ni", "cuba", "cu", "puerto rico", "pr", "spain", "espana", "esp", "usa", "united states", "us", "mx", "ar", "co", "cl", "pe", "ve", "ec"]
    for each region in regions
        suffix = " " + region
        if Right(low, Len(suffix)) = suffix then return Right(clean, Len(region))
    end for
    return ""
end function

function LiveLocalRegionKey(item as Object, originalName as String) as String
    suffix = LiveLocalRegionSuffix(originalName)
    if suffix = "" then suffix = LiveLocalRegionSuffix(LiveLocalText(item.name))
    if suffix <> "" then return LiveLocalCanonicalRegion(suffix)
    metadata = LiveLocalText(item.tvgCountry).Trim()
    if metadata <> "" then return LiveLocalCanonicalRegion(metadata)
    return ""
end function



function LiveLocalChannelQuality(value as String) as String
    low = " " + LCase(value) + " "
    if Instr(1, low, " hd ") > 0 or Instr(1, low, " fhd ") > 0 or Instr(1, low, " uhd ") > 0 or Instr(1, low, " 4k ") > 0 or Instr(1, low, " 1080p ") > 0 then return "hd"
    if Instr(1, low, " sd ") > 0 then return "sd"
    return "other"
end function

function LiveLocalSourceRank(sourceCode as String) as Integer
    code = UCase(sourceCode.Trim())
    if code = "S1" then return 1
    if code = "S2" then return 2
    if code = "S3" then return 3
    if code = "S5" then return 5
    return 99
end function

' Mantiene alineados URL, encabezados, calidad, idioma y código de fuente.
sub LiveLocalSortChannelAlternatives(channel as Object)
    if channel = invalid or channel.candidateSources = invalid then return
    urls = channel.candidateUrls
    sources = channel.candidateSources
    headers = channel.candidateHeaders
    qualities = channel.candidateQualities
    declaredSpanish = channel.candidateDeclaredSpanish
    declaredDual = channel.candidateDeclaredDual
    sourceNames = channel.candidateSourceNames
    for i = 0 to sources.Count() - 2
        for j = i + 1 to sources.Count() - 1
            if LiveLocalSourceRank(LiveLocalText(sources[j])) < LiveLocalSourceRank(LiveLocalText(sources[i]))
                swapValue = sources[i] : sources[i] = sources[j] : sources[j] = swapValue
                swapValue = urls[i] : urls[i] = urls[j] : urls[j] = swapValue
                swapValue = headers[i] : headers[i] = headers[j] : headers[j] = swapValue
                swapValue = qualities[i] : qualities[i] = qualities[j] : qualities[j] = swapValue
                swapValue = declaredSpanish[i] : declaredSpanish[i] = declaredSpanish[j] : declaredSpanish[j] = swapValue
                swapValue = declaredDual[i] : declaredDual[i] = declaredDual[j] : declaredDual[j] = swapValue
                if sourceNames <> invalid
                    swapValue = sourceNames[i] : sourceNames[i] = sourceNames[j] : sourceNames[j] = swapValue
                end if
            end if
        end for
    end for
    if urls <> invalid and urls.Count() > 0 then channel.channelCode = "DIRECT_MULTI:" + LiveLocalText(urls[0])
    if sourceNames <> invalid and sourceNames.Count() > 0 then channel.sourceName = LiveLocalText(sourceNames[0])
end sub

' El orden de los canales de relleno depende de la posición original de fuente y entrada,
' no del orden variable en que terminan las descargas concurrentes.
function LiveLocalPopularCatalogOrder(channelName as String, category as String) as Integer
    catalog = LivePopularCatalog()
    wantedName = LivePopularNormalize(LivePopularSafeText(channelName))
    for catalogIndex = 0 to catalog.Count() - 1
        if LCase(LivePopularSafeText(catalog[catalogIndex].category)) = LCase(category) and LivePopularNormalize(LivePopularSafeText(catalog[catalogIndex].name)) = wantedName
            return catalogIndex
        end if
    end for
    return 999999
end function

function LiveLocalOrderPopularChannels(channels as Object) as Object
    orderedSources = []
    for each channel in channels
        orderedSources.Push(channel)
    end for
    for i = 0 to orderedSources.Count() - 2
        for j = i + 1 to orderedSources.Count() - 1
            leftSource = 999
            rightSource = 999
            leftEntry = 999999
            rightEntry = 999999
            if orderedSources[i]._popularSourceOrder <> invalid then leftSource = orderedSources[i]._popularSourceOrder
            if orderedSources[j]._popularSourceOrder <> invalid then rightSource = orderedSources[j]._popularSourceOrder
            if orderedSources[i]._popularEntryOrder <> invalid then leftEntry = orderedSources[i]._popularEntryOrder
            if orderedSources[j]._popularEntryOrder <> invalid then rightEntry = orderedSources[j]._popularEntryOrder
            if rightSource < leftSource or (rightSource = leftSource and rightEntry < leftEntry)
                swapValue = orderedSources[i] : orderedSources[i] = orderedSources[j] : orderedSources[j] = swapValue
            end if
        end for
    end for
    return LivePopularSortChannels(orderedSources)
end function

sub LiveLocalPublishPopularPartial(deltaChannels as Object, totalChannels as Integer, categoryCounts as Object, successfulSources as Integer, failedSources as Integer, sourceDiagnostics as Object, deltaSequence as Integer)
    if m.top.cancelRequested or successfulSources <= 0 then return
    countsSnapshot = {}
    if categoryCounts <> invalid
        for each categoryId in categoryCounts
            countsSnapshot[categoryId] = categoryCounts[categoryId]
        end for
    end if
    deltaSnapshot = []
    if deltaChannels <> invalid
        for each channel in deltaChannels
            deltaSnapshot.Push(channel)
        end for
    end if
    m.top.result = {
        ok: true,
        partial: true,
        complete: false,
        sourceKey: "popular",
        deltaChannels: deltaSnapshot,
        totalChannels: totalChannels,
        categoryCounts: countsSnapshot,
        deltaSequence: deltaSequence,
        source: "combined",
        successfulSources: successfulSources,
        failedSources: failedSources,
        sourceDiagnostics: sourceDiagnostics,
        refreshGeneration: m.top.refreshGeneration,
        refreshChannelId: m.top.refreshChannelId
    }
    PraxiLogWriteParts(["[Praxi][TV Popular] DIFERENCIA parcial | secuencia=", deltaSequence, " | fuentesOk=", successfulSources, " | canales=", totalChannels, " | cambios=", deltaSnapshot.Count(), " | categorias=", countsSnapshot.Count()])
end sub

function BuildLiveLocalM3uChannels(m3uContent as String, logos as Object, countryCode as String, channels as Object, seenIds as Object, filterCountry as Boolean, sourceName as String, popularIndex as Object, sourceCode as String, sourceOrder as Integer, categoryCounts as Object) as Object
    sourceKey = LCase(LiveLocalText(m.top.sourceKey).Trim())
    isPopular = (sourceKey = "popular")
    isAllChannels = (sourceKey = "all")
    parseTimer = invalid
    if isPopular
        parseTimer = CreateObject("roTimespan")
        parseTimer.Mark()
    end if
    parseIndex = invalid
    if isPopular then parseIndex = popularIndex
    parsedChannels = ParseM3uContent(m3uContent, parseIndex)
    if isPopular
        PraxiLogWriteParts(["[Praxi][TV Popular] PARSEO+FILTRO terminado | fuente=", sourceCode, " | ms=", parseTimer.TotalMilliseconds(), " | candidatos=", parsedChannels.Count()])
    end if
    aggregationTimer = invalid
    if isPopular
        aggregationTimer = CreateObject("roTimespan")
        aggregationTimer.Mark()
    end if
    addedCount = 0
    changedById = invalid
    if isPopular then changedById = {}
    parsedEntryIndex = 0
    excludedPortugueseCount = 0
    excludedOtherCount = 0
    acceptedEntryCount = 0
    alternateUrlCount = 0
    for each item in parsedChannels
        if m.top.cancelRequested then exit for
        if channels.Count() >= 6000 then exit for
        url = LiveLocalText(item.url).Trim()
        originalId = LiveLocalText(item.id).Trim()
        originalName = LiveLocalText(item.name).Trim()
        tvgName = LiveLocalText(item.tvgName).Trim()
        if tvgName <> "" then originalName = tvgName
        if originalName = "" then originalName = originalId
        if originalId = "" then originalId = originalName
        matches = []
        if isPopular
            matches = item.popularMatches
            if matches = invalid then matches = []
            if matches.Count() = 0
                fillCategory = LivePopularFillCategory(LiveLocalText(item.groupTitle), originalName)
                if fillCategory <> "" then matches.Push({ name: LiveLocalStripOptionAndQuality(originalName), category: fillCategory, isFill: true })
            end if
        else
            matches.Push({ name: LiveLocalStripOptionAndQuality(originalName), category: "" })
        end if
        if matches.Count() = 0 then url = ""
        if filterCountry and not LiveLocalCountryItemMatches(item, countryCode, not isPopular) then url = ""
        exclusionCounted = false
        acceptedCounted = false
        if LiveLocalIsHttp(url)
            for each popularMatch in matches
                channelName = LiveLocalText(popularMatch.name).Trim()
                regionSuffix = LiveLocalRegionSuffix(originalName)
                if regionSuffix = "" then regionSuffix = LiveLocalRegionSuffix(LiveLocalText(item.name))
                if regionSuffix <> "" and LiveLocalRegionSuffix(channelName) = "" then channelName = channelName + " " + regionSuffix
                if popularMatch.isFill <> true then channelName = LiveLocalStripOptionAndQuality(channelName)
                popularCategory = LiveLocalText(popularMatch.category).Trim()
                popularFill = (popularMatch.isFill = true)
                catalogOrder = 999999
                if isPopular and not popularFill then catalogOrder = LiveLocalPopularCatalogOrder(channelName, popularCategory)
                regionKey = LiveLocalRegionKey(item, originalName)
                channelId = originalId + ":" + regionKey
                groupLabel = LiveLocalText(item.groupTitle).Trim()
                bucket = MapCategory(groupLabel + " " + channelName)
                if isAllChannels
                    if groupLabel = "" then groupLabel = "Sin categoría"
                    bucket = LCase(groupLabel)
                    channelId = "all:" + bucket + ":" + originalId + ":" + regionKey
                end if
                if isPopular
                    channelId = "popular:" + popularCategory + ":" + LiveLocalNormalizeChannelName(channelName) + ":" + regionKey
                    bucket = popularCategory
                end if
                countryMetadataForFilter = LiveLocalText(item.tvgCountry)
                if isPopular then countryMetadataForFilter = ""
                exclusionReason = PraxiLiveChannelExclusionReason(channelName, countryMetadataForFilter, LiveLocalText(item.tvgLanguage))
                if exclusionReason <> ""
                    if not exclusionCounted
                        if exclusionReason = "portuguese"
                            excludedPortugueseCount = excludedPortugueseCount + 1
                        else
                            excludedOtherCount = excludedOtherCount + 1
                        end if
                        exclusionCounted = true
                    end if
                else if channelId <> ""
                    if not acceptedCounted
                        acceptedEntryCount = acceptedEntryCount + 1
                        acceptedCounted = true
                    end if
                    idKey = "id:" + LCase(channelId)
                    nameKey = "name:" + LCase(popularCategory) + ":" + LiveLocalNormalizeChannelName(channelName) + ":" + regionKey
                    if not isPopular then nameKey = "name:" + LiveLocalNormalizeChannelName(channelName) + ":" + regionKey
                    if isAllChannels then nameKey = "name:" + bucket + ":" + LiveLocalNormalizeChannelName(channelName) + ":" + regionKey
                    existingIndex = invalid
                    if seenIds.DoesExist(idKey) then existingIndex = seenIds[idKey]
                    if existingIndex = invalid and nameKey <> "name:"
                        if seenIds.DoesExist(nameKey) then existingIndex = seenIds[nameKey]
                    end if
                    headers = item.headers
                    if type(headers) <> "roAssociativeArray" then headers = {}
                    quality = LiveLocalChannelQuality(originalName + " " + LiveLocalText(item.name))
                    if existingIndex <> invalid
                        existingChannel = channels[existingIndex]
                        channelChanged = false
                        sourceNames = existingChannel.sourceNames
                        if sourceNames = invalid then sourceNames = []
                        sourceKnown = false
                        for each knownSource in sourceNames
                            if knownSource = sourceName then sourceKnown = true
                        end for
                        if sourceName <> "" and not sourceKnown
                            sourceNames.Push(sourceName)
                            channelChanged = true
                        end if
                        existingChannel.sourceNames = sourceNames
                        if isPopular
                            if existingChannel._popularCatalogOrder = invalid or existingChannel._popularCatalogOrder <> catalogOrder
                                existingChannel._popularCatalogOrder = catalogOrder
                                channelChanged = true
                            end if
                            if not popularFill
                                editorialKey = LCase(popularCategory) + "|" + LivePopularNormalize(channelName)
                                if LiveLocalText(existingChannel._popularEditorialKey) <> editorialKey
                                    existingChannel._popularEditorialKey = editorialKey
                                    channelChanged = true
                                end if
                            end if
                        end if
                        if existingChannel._popularSourceOrder = invalid
                            existingChannel._popularSourceOrder = sourceOrder
                            existingChannel._popularEntryOrder = parsedEntryIndex
                            channelChanged = true
                        else if sourceOrder < existingChannel._popularSourceOrder
                            existingChannel._popularSourceOrder = sourceOrder
                            existingChannel._popularEntryOrder = parsedEntryIndex
                            channelChanged = true
                        end if
                        if LiveLocalSpanishTag(LiveLocalText(item.tvgLanguage)) and existingChannel.spanishTag <> true
                            existingChannel.spanishTag = true
                            channelChanged = true
                        end if
                        if not popularFill and existingChannel.isPopularFill <> false
                            existingChannel.isPopularFill = false
                            channelChanged = true
                        end if
                        urlExists = false
                        for urlIndex = 0 to existingChannel.candidateUrls.Count() - 1
                            if existingChannel.candidateUrls[urlIndex] = url
                                urlExists = true
                                exit for
                            end if
                        end for
                        if not urlExists
                            alternateUrlCount = alternateUrlCount + 1
                            existingChannel.candidateUrls.Push(url)
                            existingChannel.candidateHeaders.Push(headers)
                            if existingChannel.candidateQualities = invalid then existingChannel.candidateQualities = []
                            existingChannel.candidateQualities.Push(quality)
                            if existingChannel.candidateSources = invalid then existingChannel.candidateSources = []
                            existingChannel.candidateSources.Push(sourceCode)
                            if existingChannel.candidateDeclaredSpanish = invalid then existingChannel.candidateDeclaredSpanish = []
                            existingChannel.candidateDeclaredSpanish.Push(LiveLocalSpanishTag(LiveLocalText(item.tvgLanguage)) or LiveLocalSpanishEnglishComposite(LiveLocalText(item.tvgLanguage)))
                            if existingChannel.candidateDeclaredDual = invalid then existingChannel.candidateDeclaredDual = []
                            existingChannel.candidateDeclaredDual.Push(LiveLocalSpanishEnglishComposite(LiveLocalText(item.tvgLanguage)))
                            if existingChannel.candidateSourceNames = invalid then existingChannel.candidateSourceNames = []
                            existingChannel.candidateSourceNames.Push(sourceName)
                            LiveLocalSortChannelAlternatives(existingChannel)
                            channelChanged = true
                        end if
                        if LiveLocalText(existingChannel.showIconUrl).Trim() = ""
                            logo = LiveLocalLogo(item, logos)
                            if logo <> ""
                                existingChannel["showIconUrl"] = logo
                                existingChannel["posterUrl"] = logo
                                channelChanged = true
                            end if
                        end if
                        if channelChanged and changedById <> invalid then changedById[LCase(channelId)] = existingChannel
                        seenIds[idKey] = existingIndex
                        if nameKey <> "name:" then seenIds[nameKey] = existingIndex
                    else
                        channel = {
                            id: channelId,
                            name: channelName,
                            tvgId: LiveLocalText(item.tvgId),
                            tvgName: tvgName,
                            groupTitle: groupLabel,
                            categoryName: bucket,
                            group: bucket,
                            category: bucket,
                            candidateUrls: [url],
                            candidateHeaders: [headers],
                            candidateQualities: [quality],
                            candidateSources: [sourceCode],
                            candidateDeclaredSpanish: [LiveLocalSpanishTag(LiveLocalText(item.tvgLanguage)) or LiveLocalSpanishEnglishComposite(LiveLocalText(item.tvgLanguage))],
                            candidateDeclaredDual: [LiveLocalSpanishEnglishComposite(LiveLocalText(item.tvgLanguage))],
                            candidateSourceNames: [sourceName],
                            _popularSourceOrder: sourceOrder,
                            _popularEntryOrder: parsedEntryIndex,
                            channelCode: "DIRECT_MULTI:" + url,
                            countryCode: countryCode,
                            sourceName: sourceName,
                            sourceNames: [sourceName],
                            spanishTag: LiveLocalSpanishTag(LiveLocalText(item.tvgLanguage)),
                            isPopularFill: popularFill,
                            _isLocalLive: true
                        }
                        if isPopular
                            channel["_popularCatalogOrder"] = catalogOrder
                            if not popularFill then channel["_popularEditorialKey"] = LCase(popularCategory) + "|" + LivePopularNormalize(channelName)
                        end if
                        logo = LiveLocalLogo(item, logos)
                        channel["showIconUrl"] = logo
                        channel["posterUrl"] = logo
                        channels.Push(channel)
                        if isPopular and categoryCounts <> invalid
                            if categoryCounts.DoesExist(bucket)
                                categoryCounts[bucket] = categoryCounts[bucket] + 1
                            else
                                categoryCounts[bucket] = 1
                            end if
                        end if
                        if changedById <> invalid then changedById[LCase(channelId)] = channel
                        newIndex = channels.Count() - 1
                        seenIds[idKey] = newIndex
                        if nameKey <> "name:" then seenIds[nameKey] = newIndex
                        addedCount = addedCount + 1
                    end if
                end if
            end for
        end if
        parsedEntryIndex = parsedEntryIndex + 1
    end for
    if isPopular
        PraxiLogWriteParts(["[Praxi][TV Popular] AGREGACION terminada | fuente=", sourceCode, " | ms=", aggregationTimer.TotalMilliseconds(), " | canalesAcumulados=", channels.Count(), " | nuevos=", addedCount])
    end if
    changedChannels = []
    if changedById <> invalid
        for each changedKey in changedById
            changedChannels.Push(changedById[changedKey])
        end for
    end if
    return { channels: channels, changedChannels: changedChannels, addedCount: addedCount, stats: { candidates: parsedChannels.Count(), excludedPortuguese: excludedPortugueseCount, excludedOther: excludedOtherCount, accepted: acceptedEntryCount, newChannels: addedCount, alternateUrls: alternateUrlCount } }
end function


' Descarga simultánea exclusiva para «Canales populares».
' Cada fuente se procesa al terminar su transferencia; la tarea publica solo canales nuevos o modificados.
function DownloadLiveLocalM3uSourcesConcurrent(sources as Object, popularIndex as Object, channels as Object, seenIds as Object, downloadedSources as Object, sourceDiagnostics as Object, countryCode as String, categoryCounts as Object) as Object
    port = CreateObject("roMessagePort")
    if port = invalid
        for each source in sources
            PraxiLogWriteParts(["[Praxi][TV] FUENTE | fuente=", LiveLocalText(source.code), " | descarga=ERROR | http=-2 | m3u=no_validada | motivo=puerto"])
        end for
        return { successfulSources: 0, failedSources: sources.Count(), started: 0 }
    end if
    pending = {}
    timer = CreateObject("roTimespan")
    timer.Mark()
    startedCount = 0
    failedCount = 0
    successfulCount = 0
    deltaSequence = 0
    for sourceIndex = 0 to sources.Count() - 1
        if m.top.cancelRequested then exit for
        source = sources[sourceIndex]
        tempFile = "tmp:/iptv_popular_" + sourceIndex.ToStr() + ".m3u"
        DeleteFile(tempFile)
        transfer = CreateObject("roUrlTransfer")
        if transfer <> invalid
            transfer.setUrl(LiveLocalText(source.url))
            transfer.setMessagePort(port)
            transfer.addHeader("User-Agent", "Praxi/6.0")
            transfer.enableEncodings(true)
            transfer.setCertificatesFile("common:/certs/ca-bundle.crt")
            transfer.initClientCertificates()
            if transfer.asyncGetToFile(tempFile)
                identity = transfer.GetIdentity().ToStr()
                sourceTimer = CreateObject("roTimespan")
                sourceTimer.Mark()
                pending[identity] = { index: sourceIndex, path: tempFile, transfer: transfer, timer: sourceTimer }
                startedCount = startedCount + 1
                PraxiLogWriteParts(["[Praxi][TV] DESCARGA iniciada | fuente=", LiveLocalText(source.code)])
            else
                failedCount = failedCount + 1
                DeleteFile(tempFile)
                sourceDiagnostics.Push({ code: LiveLocalText(source.code), downloadStatus: "ERROR", httpCode: -2, m3uValid: false, candidates: 0, accepted: 0, newChannels: 0, alternateUrls: 0 })
                PraxiLogWriteParts(["[Praxi][TV] FUENTE | fuente=", LiveLocalText(source.code), " | descarga=ERROR | http=-2 | m3u=no_validada | motivo=no_iniciada"])
            end if
        else
            failedCount = failedCount + 1
            sourceDiagnostics.Push({ code: LiveLocalText(source.code), downloadStatus: "ERROR", httpCode: -2, m3uValid: false, candidates: 0, accepted: 0, newChannels: 0, alternateUrls: 0 })
            PraxiLogWriteParts(["[Praxi][TV] FUENTE | fuente=", LiveLocalText(source.code), " | descarga=ERROR | http=-2 | m3u=no_validada | motivo=transfer_invalido"])
        end if
    end for
    remaining = pending.Count()
    while remaining > 0 and not m.top.cancelRequested
        msg = wait(1000, port)
        if type(msg) = "roUrlEvent"
            identity = msg.GetSourceIdentity().ToStr()
            if pending.DoesExist(identity)
                transferInfo = pending[identity]
                sourceIndex = transferInfo.index
                responseCode = msg.GetResponseCode()
                elapsedMs = timer.TotalMilliseconds()
                sourceElapsedMs = transferInfo.timer.TotalMilliseconds()
                m3uContent = ""
                if responseCode = 200 then m3uContent = ReadAsciiFile(transferInfo.path)
                if responseCode = 200 and LiveLocalIsM3uContent(m3uContent) and not m.top.cancelRequested
                    successfulCount = successfulCount + 1
                    downloadedSources.Push(LiveLocalText(sources[sourceIndex].name))
                    buildResult = BuildLiveLocalM3uChannels(m3uContent, {}, countryCode, channels, seenIds, sources[sourceIndex].filterCountry = true, LiveLocalText(sources[sourceIndex].name), popularIndex, LiveLocalText(sources[sourceIndex].code), sourceIndex, categoryCounts)
                    stats = buildResult.stats
                    elapsedMs = timer.TotalMilliseconds()
                    sourceElapsedMs = transferInfo.timer.TotalMilliseconds()
                    PraxiLogWriteParts(["[Praxi][TV] FUENTE | fuente=", LiveLocalText(sources[sourceIndex].code), " | descarga=OK | http=200 | m3u=valida | segundos=", LiveLocalElapsedText(sourceElapsedMs), " | msFuente=", sourceElapsedMs, " | msDesdeInicio=", elapsedMs])
                    sourceDiagnostics.Push({ code: LiveLocalText(sources[sourceIndex].code), name: LiveLocalText(sources[sourceIndex].name), downloadStatus: "OK", httpCode: 200, m3uValid: true, elapsedMs: sourceElapsedMs, candidates: stats.candidates, excludedPortuguese: stats.excludedPortuguese, excludedOther: stats.excludedOther, accepted: stats.accepted, newChannels: stats.newChannels, alternateUrls: stats.alternateUrls })
                    PraxiLogWriteParts(["[Praxi][TV] APORTE | fuente=", LiveLocalText(sources[sourceIndex].code), " | candidatos=", stats.candidates, " | aceptados=", stats.accepted, " | canalesNuevos=", stats.newChannels, " | urlsAlternativas=", stats.alternateUrls])
                    deltaSequence = deltaSequence + 1
                    LiveLocalPublishPopularPartial(buildResult.changedChannels, channels.Count(), categoryCounts, successfulCount, failedCount, sourceDiagnostics, deltaSequence)
                else
                    failedCount = failedCount + 1
                    if responseCode = 200
                        sourceDiagnostics.Push({ code: LiveLocalText(sources[sourceIndex].code), name: LiveLocalText(sources[sourceIndex].name), downloadStatus: "OK", httpCode: 200, m3uValid: false, elapsedMs: sourceElapsedMs, candidates: 0, accepted: 0, newChannels: 0, alternateUrls: 0 })
                        PraxiLogWriteParts(["[Praxi][TV] FUENTE | fuente=", LiveLocalText(sources[sourceIndex].code), " | descarga=OK | http=200 | m3u=INVALIDA | motivo=vacia_o_sin_entradas | segundos=", LiveLocalElapsedText(sourceElapsedMs), " | msFuente=", sourceElapsedMs, " | msDesdeInicio=", elapsedMs])
                    else
                        sourceDiagnostics.Push({ code: LiveLocalText(sources[sourceIndex].code), name: LiveLocalText(sources[sourceIndex].name), downloadStatus: "ERROR", httpCode: responseCode, m3uValid: false, elapsedMs: sourceElapsedMs, candidates: 0, accepted: 0, newChannels: 0, alternateUrls: 0 })
                        PraxiLogWriteParts(["[Praxi][TV] FUENTE | fuente=", LiveLocalText(sources[sourceIndex].code), " | descarga=ERROR | http=", responseCode, " | m3u=no_validada | segundos=", LiveLocalElapsedText(sourceElapsedMs), " | msFuente=", sourceElapsedMs, " | msDesdeInicio=", elapsedMs])
                    end if
                end if
                DeleteFile(transferInfo.path)
                pending.Delete(identity)
                remaining = remaining - 1
            end if
        end if
    end while
    for each identity in pending
        pending[identity].transfer.asyncCancel()
        sourceIndex = pending[identity].index
        elapsedMs = timer.TotalMilliseconds()
        sourceElapsedMs = pending[identity].timer.TotalMilliseconds()
        failureReason = "cancelacion"
        PraxiLogWriteParts(["[Praxi][TV] FUENTE | fuente=", LiveLocalText(sources[sourceIndex].code), " | descarga=CANCELADA | http=-1 | m3u=no_validada | motivo=", failureReason, " | segundos=", LiveLocalElapsedText(sourceElapsedMs), " | msFuente=", sourceElapsedMs, " | msDesdeInicio=", elapsedMs])
        sourceDiagnostics.Push({ code: LiveLocalText(sources[sourceIndex].code), name: LiveLocalText(sources[sourceIndex].name), downloadStatus: "CANCELADA", httpCode: -1, m3uValid: false, elapsedMs: sourceElapsedMs, candidates: 0, accepted: 0, newChannels: 0, alternateUrls: 0 })
        DeleteFile(pending[identity].path)
        failedCount = failedCount + 1
    end for
    return { successfulSources: successfulCount, failedSources: failedCount, started: startedCount }
end function

function DownloadLiveLocalM3u(m3uUrl as String, sourceIndex as Integer) as Object
    result = { content: "", code: -2, elapsedMs: 0, status: "no_iniciada" }
    if m3uUrl = "" then return result
    tempFile = "tmp:/iptv_source_" + sourceIndex.ToStr() + ".m3u"
    DeleteFile(tempFile)
    port = CreateObject("roMessagePort")
    transfer = CreateObject("roUrlTransfer")
    if port = invalid or transfer = invalid then return result
    transfer.setUrl(m3uUrl)
    transfer.setMessagePort(port)
    transfer.addHeader("User-Agent", "Praxi/6.0")
    transfer.enableEncodings(true)
    transfer.setCertificatesFile("common:/certs/ca-bundle.crt")
    transfer.initClientCertificates()
    timer = CreateObject("roTimespan")
    timer.Mark()
    if transfer.asyncGetToFile(tempFile)
        msg = invalid
        while not m.top.cancelRequested
            msg = wait(1000, port)
            if type(msg) = "roUrlEvent" then exit while
        end while
        if type(msg) = "roUrlEvent"
            result.code = msg.GetResponseCode()
            if result.code = 200
                result.content = ReadAsciiFile(tempFile)
                if result.content <> "" then result.status = "descargada"
                if result.content = "" then result.status = "vacia"
            else
                result.status = "http_error"
            end if
        else
            transfer.asyncCancel()
            result.code = -1
            result.status = "cancelacion"
        end if
    end if
    result.elapsedMs = timer.TotalMilliseconds()
    DeleteFile(tempFile)
    return result
end function


function LiveParity569Hex(value as Dynamic) as String
    if value = invalid then return ""
    if Type(value) = "String" or Type(value) = "roString"
        hexValue = LCase(value.ToStr())
        if Len(hexValue) = 64 then return hexValue
        return ""
    end if
    output = ""
    for byteIndex = 0 to value.Count() - 1
        output = output + Right("0" + StrI(value[byteIndex], 16), 2)
    end for
    if Len(output) <> 64 then return ""
    return LCase(output)
end function

function LiveParity569Digest(value as String) as String
    bytes = CreateObject("roByteArray")
    if bytes = invalid then return ""
    bytes.FromAsciiString(value)
    digest = CreateObject("roEVPDigest")
    if digest = invalid or digest.Setup("sha256") <> 0 then return ""
    result = digest.Process(bytes)
    return LiveParity569Hex(result)
end function

function LiveParity569ByteCount(value as String) as Integer
    bytes = CreateObject("roByteArray")
    if bytes = invalid then return -1
    bytes.FromAsciiString(value)
    return bytes.Count()
end function

function LiveParity569FixtureSources() as Object
    baseUrl = "https://raw.githubusercontent.com/luisehd/Praxi-Datos/6e0d8448571086ee9850e7a5f2a1305184646e0d/fixtures/"
    return [
        { code: "S1", name: "S1", url: baseUrl + "S1.m3u", filterCountry: false },
        { code: "S2", name: "S2", url: baseUrl + "S2.m3u", filterCountry: false },
        { code: "S3", name: "S3", url: baseUrl + "S3.m3u", filterCountry: false },
        { code: "S5", name: "S5", url: baseUrl + "S5.m3u", filterCountry: false }
    ]
end function

sub LiveParity569Abort(reason as String, sourceCode as String, expectedHash as String, actualHash as String, expectedBytes as Integer, actualBytes as Integer, httpCode as Integer)
    PraxiLogWriteParts(["[Praxi][Parity569][ABORT] motivo=", reason, " | fuente=", sourceCode, " | http=", httpCode, " | shaEsperado=", expectedHash, " | shaRecibido=", actualHash, " | bytesEsperados=", expectedBytes, " | bytesRecibidos=", actualBytes])
    m.top.result = { ok: false, sourceKey: "popular", message: reason, channels: [], categories: [], channelIndexes: {}, successfulSources: 0, failedSources: 1, sourceDiagnostics: [] }
end sub

sub runLiveLocalParity569Request()
    totalTimer = CreateObject("roTimespan")
    totalTimer.Mark()
    referenceDownload = DownloadLiveLocalM3u(LiveLocalText(m.top.parityReferenceUrl), 90)
    if referenceDownload.code <> 200 or referenceDownload.content = ""
        LiveParity569Abort("python_reference_unavailable", "REFERENCE", "", "", 0, LiveParity569ByteCount(referenceDownload.content), referenceDownload.code)
        return
    end if
    reference = ParseJson(referenceDownload.content)
    if reference = invalid or reference.fixtureHashes = invalid or reference.fixtureBytes = invalid or reference.sourceMetrics = invalid or reference.summaryMetrics = invalid
        LiveParity569Abort("python_reference_invalid", "REFERENCE", "", "", 0, LiveParity569ByteCount(referenceDownload.content), referenceDownload.code)
        return
    end if
    if LiveLocalText(reference.praxiMainSha) <> "83d47fc3ee314bd2d0bffcd9ebbb4768a645a3db"
        LiveParity569Abort("reference_not_generated_from_build_567", "REFERENCE", "83d47fc3ee314bd2d0bffcd9ebbb4768a645a3db", LiveLocalText(reference.praxiMainSha), 0, 0, 200)
        return
    end if

    sources = LiveParity569FixtureSources()
    fixtureContents = {}
    sourceHashes = {}
    sourceBytes = {}
    for sourceIndex = 0 to sources.Count() - 1
        if m.top.cancelRequested then return
        source = sources[sourceIndex]
        download = DownloadLiveLocalM3u(LiveLocalText(source.url), sourceIndex)
        if download.code <> 200 or download.content = ""
            LiveParity569Abort("fixture_download_failed", LiveLocalText(source.code), LiveLocalText(reference.fixtureHashes[source.code]), "", reference.fixtureBytes[source.code], LiveParity569ByteCount(download.content), download.code)
            return
        end if
        actualHash = LiveParity569Digest(download.content)
        actualBytes = LiveParity569ByteCount(download.content)
        expectedHash = LiveLocalText(reference.fixtureHashes[source.code])
        expectedBytes = reference.fixtureBytes[source.code]
        hashMatches = actualHash <> "" and actualHash = expectedHash and actualBytes = expectedBytes
        PraxiLogWriteParts(["[Praxi][Parity569][HASH] ", FormatJson({ code: LiveLocalText(source.code), sha256: actualHash, bytes: actualBytes, expectedSha256: expectedHash, expectedBytes: expectedBytes, match: hashMatches })])
        if not hashMatches
            LiveParity569Abort("fixture_hash_or_size_mismatch", LiveLocalText(source.code), expectedHash, actualHash, expectedBytes, actualBytes, download.code)
            return
        end if
        fixtureContents[source.code] = download.content
        sourceHashes[source.code] = actualHash
        sourceBytes[source.code] = actualBytes
    end for

    ' La compuerta queda cerrada hasta validar los cuatro contenidos; solo ahora se ejecuta el parser.
    popularIndex = LivePopularBuildIndex()
    channels = []
    seenIds = {}
    categoryCounts = {}
    diagnostics = []
    candidatesTotal = 0
    acceptedTotal = 0
    alternativesTotal = 0
    for sourceIndex = 0 to sources.Count() - 1
        source = sources[sourceIndex]
        content = fixtureContents[source.code]
        buildResult = BuildLiveLocalM3uChannels(content, {}, "", channels, seenIds, false, LiveLocalText(source.name), popularIndex, LiveLocalText(source.code), sourceIndex, categoryCounts)
        stats = buildResult.stats
        candidatesTotal = candidatesTotal + stats.candidates
        acceptedTotal = acceptedTotal + stats.accepted
        alternativesTotal = alternativesTotal + stats.alternateUrls
        diagnostics.Push({
            code: LiveLocalText(source.code),
            downloadStatus: "OK",
            httpCode: 200,
            m3uValid: true,
            sha256: sourceHashes[source.code],
            bytes: sourceBytes[source.code],
            hashMatch: true,
            candidates: stats.candidates,
            excludedPortuguese: stats.excludedPortuguese,
            excludedOther: stats.excludedOther,
            accepted: stats.accepted,
            newChannels: stats.newChannels,
            alternateUrls: stats.alternateUrls
        })
    end for
    uniqueBeforeOrdering = channels.Count()
    channels = LiveLocalOrderPopularChannels(channels)
    finalAfterOrdering = channels.Count()
    summaryMetrics = {
        candidates: candidatesTotal,
        accepted: acceptedTotal,
        uniqueChannelsBeforeOrdering: uniqueBeforeOrdering,
        alternatives: alternativesTotal,
        finalChannelsAfterOrdering: finalAfterOrdering
    }
    categories = LiveLocalBuildCategories(channels)
    channelIndexes = LiveLocalBuildChannelIndexes(channels)
    identityText = ""
    for identityIndex = 0 to channels.Count() - 1
        if identityIndex > 0 then identityText = identityText + Chr(10)
        identityText = identityText + LiveLocalText(channels[identityIndex].id)
    end for
    identityHash = LiveParity569Digest(identityText)
    m.top.result = {
        ok: true,
        sourceKey: "popular",
        channels: channels,
        categories: categories,
        channelIndexes: channelIndexes,
        successfulSources: sources.Count(),
        failedSources: 0,
        sourceDiagnostics: diagnostics,
        summaryMetrics: summaryMetrics,
        metricDefinitions: reference.metricDefinitions,
        uniqueChannelsBeforeOrdering: uniqueBeforeOrdering,
        identitySha256: identityHash,
        fixtureHashes: sourceHashes,
        fixtureBytes: sourceBytes
    }
    PraxiLogWriteParts(["[Praxi][Parity569] PROCESAMIENTO completo | ms=", totalTimer.TotalMilliseconds(), " | canalesAntesOrden=", uniqueBeforeOrdering, " | canalesFinales=", finalAfterOrdering])
end sub

function LiveParity569BoolText(value as Boolean) as String
    if value then return "true"
    return "false"
end function

sub runLiveLocalRequest()
    if m.top.cancelRequested then return
    if m.top.parityTestMode = true
        runLiveLocalParity569Request()
        return
    end if
    totalTimer = CreateObject("roTimespan")
    totalTimer.Mark()
    sourceKey = LCase(LiveLocalText(m.top.sourceKey).Trim())
    if sourceKey = "" then sourceKey = "spa"
    countryCode = ""
    if sourceKey <> "spa" and sourceKey <> "all" then countryCode = sourceKey
    if sourceKey = "popular"
        sources = LiveSourceList("spa")
    else
        sources = LiveSourceList(sourceKey)
    end if
    channels = []
    seenIds = {}
    successfulSources = 0
    failedSources = 0
    downloadedSources = []
    sourceDiagnostics = []
    categoryCounts = {}
    popularIndex = {}
    if sourceKey = "popular"
        indexTimer = CreateObject("roTimespan")
        indexTimer.Mark()
        popularIndex = LivePopularBuildIndex()
        PraxiLogWriteParts(["[Praxi][TV Popular] INDICE editorial terminado | ms=", indexTimer.TotalMilliseconds()])
        concurrentResult = DownloadLiveLocalM3uSourcesConcurrent(sources, popularIndex, channels, seenIds, downloadedSources, sourceDiagnostics, countryCode, categoryCounts)
        if m.top.cancelRequested then return
        successfulSources = concurrentResult.successfulSources
        failedSources = concurrentResult.failedSources
    else
        for sourceIndex = 0 to sources.Count() - 1
            if m.top.cancelRequested then return
            source = sources[sourceIndex]
            sourceTimer = CreateObject("roTimespan")
            sourceTimer.Mark()
            downloadResult = DownloadLiveLocalM3u(LiveLocalText(source.url), sourceIndex)
            if m.top.cancelRequested
                PraxiLogWriteParts(["[Praxi][TV] FUENTE | fuente=", LiveLocalText(source.code), " | descarga=CANCELADA | http=-1 | m3u=no_validada | motivo=cancelacion | segundos=", LiveLocalElapsedText(downloadResult.elapsedMs), " | ms=", downloadResult.elapsedMs])
                return
            end if
            m3uContent = downloadResult.content
            if downloadResult.code = 200 and LiveLocalIsM3uContent(m3uContent)
                successfulSources = successfulSources + 1
                downloadedSources.Push(LiveLocalText(source.name))
                buildResult = BuildLiveLocalM3uChannels(m3uContent, {}, countryCode, channels, seenIds, source.filterCountry = true, LiveLocalText(source.name), {}, LiveLocalText(source.code), sourceIndex, categoryCounts)
                stats = buildResult.stats
                sourceElapsedMs = sourceTimer.TotalMilliseconds()
                sourceDiagnostics.Push({ code: LiveLocalText(source.code), name: LiveLocalText(source.name), downloadStatus: "OK", httpCode: 200, m3uValid: true, elapsedMs: sourceElapsedMs, candidates: stats.candidates, excludedPortuguese: stats.excludedPortuguese, excludedOther: stats.excludedOther, accepted: stats.accepted, newChannels: stats.newChannels, alternateUrls: stats.alternateUrls })
                PraxiLogWriteParts(["[Praxi][TV] FUENTE | fuente=", LiveLocalText(source.code), " | descarga=OK | http=200 | m3u=valida | segundos=", LiveLocalElapsedText(sourceElapsedMs), " | ms=", sourceElapsedMs])
                PraxiLogWriteParts(["[Praxi][TV] APORTE | fuente=", LiveLocalText(source.code), " | candidatos=", stats.candidates, " | aceptados=", stats.accepted, " | canalesNuevos=", stats.newChannels, " | urlsAlternativas=", stats.alternateUrls, " | segundosTotalFuente=", LiveLocalElapsedText(sourceElapsedMs)])
            else
                failedSources = failedSources + 1
                sourceDiagnostics.Push({ code: LiveLocalText(source.code), name: LiveLocalText(source.name), downloadStatus: downloadResult.status, httpCode: downloadResult.code, m3uValid: false, candidates: 0, accepted: 0, newChannels: 0, alternateUrls: 0 })
                if downloadResult.code = 200
                    PraxiLogWriteParts(["[Praxi][TV] FUENTE | fuente=", LiveLocalText(source.code), " | descarga=OK | http=200 | m3u=INVALIDA | motivo=vacia_o_sin_entradas | segundos=", LiveLocalElapsedText(downloadResult.elapsedMs), " | ms=", downloadResult.elapsedMs])
                else
                    PraxiLogWriteParts(["[Praxi][TV] FUENTE | fuente=", LiveLocalText(source.code), " | descarga=ERROR | http=", downloadResult.code, " | m3u=no_validada | motivo=", downloadResult.status, " | segundos=", LiveLocalElapsedText(downloadResult.elapsedMs), " | ms=", downloadResult.elapsedMs])
                end if
            end if
        end for
    end if
    if m.top.cancelRequested then return
    PraxiLogWriteParts(["[Praxi][TV] RESUMEN | fuentesOk=", successfulSources, "/", sources.Count(), " | fuentesFallidas=", failedSources, " | canalesUnicos=", channels.Count()])
    if successfulSources > 0
        if sourceKey = "popular"
            sortTimer = CreateObject("roTimespan")
            sortTimer.Mark()
            channels = LiveLocalOrderPopularChannels(channels)
            PraxiLogWriteParts(["[Praxi][TV Popular] ORDENACION terminada | ms=", sortTimer.TotalMilliseconds(), " | canales=", channels.Count()])
        end if
        logoTimer = invalid
        if sourceKey = "popular"
            logoTimer = CreateObject("roTimespan")
            logoTimer.Mark()
        end if
        if LiveLocalNeedsLogos(channels)
            logos = LiveLocalLoadLogos()
            if m.top.cancelRequested then return
            LiveLocalApplyLogos(channels, logos)
        end if
        if sourceKey = "popular" then PraxiLogWriteParts(["[Praxi][TV Popular] LOGOTIPOS terminados | ms=", logoTimer.TotalMilliseconds()])
        if m.top.cancelRequested then return
        categoryTimer = invalid
        if sourceKey = "popular"
            categoryTimer = CreateObject("roTimespan")
            categoryTimer.Mark()
        end if
        categories = LiveLocalBuildCategories(channels)
        if sourceKey = "popular" then PraxiLogWriteParts(["[Praxi][TV Popular] CATEGORIAS terminadas | ms=", categoryTimer.TotalMilliseconds()])
        indexTimer = invalid
        if sourceKey = "popular"
            indexTimer = CreateObject("roTimespan")
            indexTimer.Mark()
        end if
        channelIndexes = LiveLocalBuildChannelIndexes(channels)
        if sourceKey <> "popular" then PraxiLogWriteParts(["[Praxi][TV] TAREA completa | segundos=", LiveLocalElapsedText(totalTimer.TotalMilliseconds()), " | ms=", totalTimer.TotalMilliseconds(), " | canales=", channels.Count(), " | fuentesOk=", successfulSources, " | fuentesFallidas=", failedSources])
        if sourceKey = "popular"
            PraxiLogWriteParts(["[Praxi][TV Popular] INDICES de canales terminados | ms=", indexTimer.TotalMilliseconds()])
            PraxiLogWriteParts(["[Praxi][TV Popular] TAREA completa | segundos=", LiveLocalElapsedText(totalTimer.TotalMilliseconds()), " | ms=", totalTimer.TotalMilliseconds(), " | canales=", channels.Count(), " | fuentesOk=", successfulSources, " | fuentesFallidas=", failedSources])
        end if
        m.top.result = { ok: true, sourceKey: sourceKey, message: "Catálogo combinado. Fuentes disponibles: " + successfulSources.ToStr() + "; fallidas: " + failedSources.ToStr(), channels: channels, categories: categories, channelIndexes: channelIndexes, source: "combined", successfulSources: successfulSources, failedSources: failedSources, downloadedSources: downloadedSources, sourceDiagnostics: sourceDiagnostics, refreshGeneration: m.top.refreshGeneration, refreshChannelId: m.top.refreshChannelId }
        return
    end if
    if m.top.cancelRequested then return
    if sourceKey <> "popular" then PraxiLogWriteParts(["[Praxi][TV] TAREA completa | segundos=", LiveLocalElapsedText(totalTimer.TotalMilliseconds()), " | ms=", totalTimer.TotalMilliseconds(), " | canales=", channels.Count(), " | fuentesOk=", successfulSources, " | fuentesFallidas=", failedSources])
    m.top.result = { ok: false, sourceKey: sourceKey, message: "No se pudo descargar ninguna de las fuentes de TV.", channels: [], categories: [], channelIndexes: {}, source: "combined", successfulSources: 0, failedSources: failedSources, sourceDiagnostics: sourceDiagnostics, refreshGeneration: m.top.refreshGeneration, refreshChannelId: m.top.refreshChannelId }
end sub
