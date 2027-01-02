sub init()
    m.top.functionName = "runLiveCatalogCache"
end sub

sub LiveCatalogCacheTaskLog(message as String)
    if m.top.globalProcess = true
        marker = "[Praxi][TV] CACHE catálogo | "
        if Left(message, Len(marker)) = marker then message = Mid(message, Len(marker) + 1)
        PraxiCacheTvLog(message)
    else
        PraxiLogWrite(message)
    end if
end sub

function LiveCatalogCacheTern(condition as Boolean, trueValue as String, falseValue as String) as String
    if condition then return trueValue
    return falseValue
end function


sub LiveCatalogCacheWriteStage(stageName as String, totalClock as Object, stageClock as Object, detail = "" as String)
    stageMs = 0 : totalMs = 0
    previousStage = SafeStr(m.top.stage)
    if previousStage = "" then previousStage = "inicio"
    if stageClock <> invalid then stageMs = Int(stageClock.TotalMilliseconds())
    if totalClock <> invalid then totalMs = Int(totalClock.TotalMilliseconds())
    m.top.stage = stageName
    LiveCatalogCacheTaskLog("[Praxi][TV] CACHE catálogo | escritura etapa=" + stageName + " | etapaAnterior=" + previousStage + " | msEtapaAnterior=" + stageMs.ToStr() + " | msTotal=" + totalMs.ToStr() + detail)
    if stageClock <> invalid then stageClock.Mark()
end sub

function LiveCatalogCacheIsStringType(valueType as String) as Boolean
    return valueType = "String" or valueType = "roString"
end function

function LiveCatalogCacheIsIntegerType(valueType as String) as Boolean
    return valueType = "Integer" or valueType = "roInteger" or valueType = "roInt" or valueType = "LongInteger" or valueType = "roLongInteger"
end function

function LiveCatalogCacheIsDecimalType(valueType as String) as Boolean
    return valueType = "Float" or valueType = "roFloat" or valueType = "Double" or valueType = "roDouble"
end function

function LiveCatalogCacheExactInteger(value as Dynamic) as Dynamic
    if value = invalid then return 0
    valueType = Type(value)
    if valueType = "Integer" or valueType = "roInteger" or valueType = "roInt" then return Int(value)
    if valueType = "LongInteger" or valueType = "roLongInteger" then return value + 0&
    if valueType = "Double" or valueType = "roDouble"
        if (value MOD 1) <> 0 or value > 9007199254740991# or value < -9007199254740991# then return invalid
        return value + 0&
    end if
    return invalid
end function

function LiveCatalogCacheParseLongText(valueText as String) as Dynamic
    textValue = valueText.Trim()
    if textValue = "" then return invalid
    negative = false
    if Left(textValue, 1) = "-"
        negative = true
        textValue = Mid(textValue, 2)
    end if
    if textValue = "" then return invalid
    parsedValue = 0&
    for digitIndex = 1 to Len(textValue)
        digit = Instr(1, "0123456789", Mid(textValue, digitIndex, 1)) - 1
        if digit < 0 then return invalid
        parsedValue = parsedValue * 10& + digit
        if parsedValue > 9007199254740991& then return invalid
    end for
    if negative then parsedValue = 0& - parsedValue
    return parsedValue
end function

function LiveCatalogCacheExactLongStatus(value as Dynamic) as Object
    valueType = Type(value)
    status = { ok: false, value: 0&, valueType: valueType, reason: "tipo_no_entero_exacto" }
    if value = invalid then return status
    if not LiveCatalogCacheIsIntegerType(valueType) and valueType <> "Double" and valueType <> "roDouble" then return status
    if (valueType = "Double" or valueType = "roDouble")
        if (value MOD 1) <> 0
            status.reason = "double_no_entero"
            return status
        end if
        if value > 9007199254740991# or value < -9007199254740991#
            status.reason = "fuera_de_rango_seguro"
            return status
        end if
        normalizedText = value.ToStr("%.0f")
    else
        normalizedText = value.ToStr()
    end if
    normalizedValue = LiveCatalogCacheParseLongText(normalizedText)
    if normalizedValue = invalid
        status.reason = "conversion_longinteger_fallida"
        return status
    end if
    status.value = normalizedValue
    status.ok = true
    status.reason = ""
    return status
end function

function LiveCatalogCacheIntegerEqualStatus(expectedValue as Dynamic, actualValue as Dynamic) as Object
    expected = LiveCatalogCacheExactLongStatus(expectedValue)
    actual = LiveCatalogCacheExactLongStatus(actualValue)
    return { equal: expected.ok and actual.ok and expected.value = actual.value, expectedOk: expected.ok, actualOk: actual.ok, expectedType: expected.valueType, actualType: actual.valueType, expectedValue: expected.value, actualValue: actual.value, reasonExpected: expected.reason, reasonActual: actual.reason }
end function

function LiveCatalogCacheEpoch(value as Dynamic) as Dynamic
    canonical = LiveCatalogCacheCanonicalIntegerValue(value)
    if not canonical.ok then return 0&
    exactEpoch = LiveCatalogCacheParseLongText(canonical.text)
    if exactEpoch = invalid then return 0&
    return exactEpoch
end function

function LiveCatalogCacheIsNumericType(valueType as String) as Boolean
    return LiveCatalogCacheIsIntegerType(valueType) or LiveCatalogCacheIsDecimalType(valueType)
end function

function LiveCatalogCacheIsBooleanType(valueType as String) as Boolean
    return valueType = "Boolean" or valueType = "roBoolean"
end function

function LiveCatalogCacheIsJsonPrimitiveType(valueType as String) as Boolean
    return LiveCatalogCacheIsStringType(valueType) or LiveCatalogCacheIsNumericType(valueType) or LiveCatalogCacheIsBooleanType(valueType)
end function

function LiveCatalogCacheInt(value as Dynamic) as Integer
    if value = invalid then return 0
    if not LiveCatalogCacheIsNumericType(Type(value)) then return 0
    return Int(value)
end function

function LiveCatalogCacheDecimal(value as Dynamic, fallback as Float) as Float
    if value = invalid then return fallback
    return Val(LiveCatalogCacheString(value, fallback.ToStr()))
end function

function LiveCatalogCachePath() as String
    return "cachefs:/praxi_tv_catalog_cache.json"
end function

function LiveCatalogCacheString(value as Dynamic, fallback as String) as String
    if value = invalid then return fallback
    valueType = Type(value)
    if LiveCatalogCacheIsStringType(valueType) then return value
    if LiveCatalogCacheIsNumericType(valueType) then return SafeStr(value)
    if LiveCatalogCacheIsBooleanType(valueType)
        if value then return "true"
        return "false"
    end if
    return fallback
end function

function LiveCatalogCacheBool(value as Dynamic) as Boolean
    if value = invalid then return false
    if LiveCatalogCacheIsBooleanType(Type(value))
        if value then return true
        return false
    end if
    textValue = LCase(LiveCatalogCacheString(value, ""))
    return textValue = "true" or textValue = "1" or textValue = "si"
end function

function LiveCatalogCacheValidateOptionalArray(sourceArray as Dynamic, maxCount as Integer, keyPath as String, expectedKind as String, state as Object) as Boolean
    if sourceArray = invalid then return true
    if not LiveCatalogCacheIsArrayType(Type(sourceArray))
        state.failed = true : state.foundType = Type(sourceArray) : state.foundPath = keyPath
        return false
    end if
    if sourceArray.Count() > maxCount
        state.failed = true : state.foundType = "conteo_mayor_al_de_opciones" : state.foundPath = keyPath
        return false
    end if
    itemIndex = 0
    for each sourceValue in sourceArray
        if sourceValue <> invalid
            valueType = Type(sourceValue)
            validItem = false
            if expectedKind = "string" then validItem = LiveCatalogCacheIsStringType(valueType)
            if expectedKind = "boolean" then validItem = LiveCatalogCacheIsBooleanType(valueType)
            if expectedKind = "integer" then validItem = LiveCatalogCacheIsIntegerType(valueType)
            if expectedKind = "number" then validItem = LiveCatalogCacheIsNumericType(valueType)
            if not validItem
                state.failed = true : state.foundType = valueType : state.foundPath = keyPath + "[" + itemIndex.ToStr() + "]"
                return false
            end if
        end if
        itemIndex = itemIndex + 1
    end for
    return true
end function

function LiveCatalogCacheCopyStringArray(sourceArray as Dynamic, state as Object, keyPath as String) as Object
    copied = []
    if sourceArray = invalid then return copied
    if not LiveCatalogCacheIsArrayType(Type(sourceArray))
        state.failed = true
        state.foundType = Type(sourceArray)
        state.foundPath = keyPath
        return copied
    end if
    itemIndex = 0
    for each sourceValue in sourceArray
        if sourceValue = invalid
            copied.Push("")
        else
            valueType = Type(sourceValue)
            if not LiveCatalogCacheIsStringType(valueType) and not LiveCatalogCacheIsNumericType(valueType)
                state.failed = true
                state.foundType = valueType
                state.foundPath = keyPath + "[" + itemIndex.ToStr() + "]"
                return copied
            end if
            copied.Push(LiveCatalogCacheString(sourceValue, ""))
        end if
        itemIndex = itemIndex + 1
    end for
    return copied
end function

function LiveCatalogCacheCopyBoolArray(sourceArray as Dynamic, state as Object, keyPath as String) as Object
    copied = []
    if sourceArray = invalid then return copied
    if not LiveCatalogCacheIsArrayType(Type(sourceArray))
        state.failed = true
        state.foundType = Type(sourceArray)
        state.foundPath = keyPath
        return copied
    end if
    itemIndex = 0
    for each sourceValue in sourceArray
        if sourceValue = invalid
            copied.Push(false)
        elseif LiveCatalogCacheIsBooleanType(Type(sourceValue))
            if sourceValue then copied.Push(true) else copied.Push(false)
        else
            state.failed = true
            state.foundType = Type(sourceValue)
            state.foundPath = keyPath + "[" + itemIndex.ToStr() + "]"
            return copied
        end if
        itemIndex = itemIndex + 1
    end for
    return copied
end function

function LiveCatalogCacheCloneHeaders(sourceHeaders as Dynamic, state as Object, keyPath as String) as Object
    copied = {}
    if sourceHeaders = invalid then return copied
    if not LiveCatalogCacheIsAssociativeArrayType(Type(sourceHeaders))
        state.failed = true
        state.foundType = Type(sourceHeaders)
        state.foundPath = keyPath
        return copied
    end if
    for each headerKey in sourceHeaders
        headerName = LiveCatalogCacheString(headerKey, "")
        headerValue = sourceHeaders[headerKey]
        if headerName <> "" and headerValue <> invalid
            valueType = Type(headerValue)
            if LiveCatalogCacheIsJsonPrimitiveType(valueType)
                copied[headerName] = LiveCatalogCacheString(headerValue, "")
            else
                state.failed = true
                state.foundType = valueType
                state.foundPath = keyPath + "." + headerName
                return copied
            end if
        end if
    end for
    return copied
end function

function LiveCatalogCacheBuildOptions(channel as Object, channelIndex as Integer, state as Object) as Object
    options = []
    urls = channel.candidateUrls
    if urls = invalid then return options
    if not LiveCatalogCacheIsArrayType(Type(urls))
        state.failed = true
        state.foundType = Type(urls)
        state.foundPath = "channels[" + channelIndex.ToStr() + "].candidateUrls"
        return options
    end if
    headersList = channel.candidateHeaders
    qualities = channel.candidateQualities
    sources = channel.candidateSources
    declaredSpanish = channel.candidateDeclaredSpanish
    declaredDual = channel.candidateDeclaredDual
    sourceNames = channel.candidateSourceNames
    spanishValues = channel.candidateSpanish
    bands = channel.candidateBands
    heights = channel.candidateHeights
    aspectRanks = channel.candidateAspectRanks
    elapsedValues = channel.candidateElapsed
    if not LiveCatalogCacheValidateOptionalArray(qualities, urls.Count(), "candidateQualities", "string", state) then return options
    if not LiveCatalogCacheValidateOptionalArray(sources, urls.Count(), "candidateSources", "string", state) then return options
    if not LiveCatalogCacheValidateOptionalArray(declaredSpanish, urls.Count(), "candidateDeclaredSpanish", "boolean", state) then return options
    if not LiveCatalogCacheValidateOptionalArray(declaredDual, urls.Count(), "candidateDeclaredDual", "boolean", state) then return options
    if not LiveCatalogCacheValidateOptionalArray(sourceNames, urls.Count(), "candidateSourceNames", "string", state) then return options
    if not LiveCatalogCacheValidateOptionalArray(spanishValues, urls.Count(), "candidateSpanish", "boolean", state) then return options
    if not LiveCatalogCacheValidateOptionalArray(bands, urls.Count(), "candidateBands", "integer", state) then return options
    if not LiveCatalogCacheValidateOptionalArray(heights, urls.Count(), "candidateHeights", "integer", state) then return options
    if not LiveCatalogCacheValidateOptionalArray(aspectRanks, urls.Count(), "candidateAspectRanks", "integer", state) then return options
    if not LiveCatalogCacheValidateOptionalArray(elapsedValues, urls.Count(), "candidateElapsed", "number", state) then return options
    if headersList <> invalid
        if not LiveCatalogCacheIsArrayType(Type(headersList))
            state.failed = true : state.foundType = Type(headersList) : state.foundPath = "candidateHeaders"
            return options
        end if
        if headersList.Count() > urls.Count()
            state.failed = true : state.foundType = "conteo_mayor_al_de_opciones" : state.foundPath = "candidateHeaders"
            return options
        end if
    end if
    for optionIndex = 0 to urls.Count() - 1
        urlValue = urls[optionIndex]
        if urlValue = invalid
            state.failed = true
            state.foundType = "Invalid"
            state.foundPath = "channels[" + channelIndex.ToStr() + "].options[" + optionIndex.ToStr() + "].url"
            return options
        elseif LiveCatalogCacheIsStringType(Type(urlValue))
            urlText = LiveCatalogCacheString(urlValue, "")
        else
            state.failed = true
            state.foundType = Type(urlValue)
            state.foundPath = "channels[" + channelIndex.ToStr() + "].options[" + optionIndex.ToStr() + "].url"
            return options
        end if
        if urlText.Trim() = ""
            state.failed = true
            state.foundType = "url_vacia"
            state.foundPath = "channels[" + channelIndex.ToStr() + "].options[" + optionIndex.ToStr() + "].url"
            return options
        end if
        headers = {}
        if headersList <> invalid
            if not LiveCatalogCacheIsArrayType(Type(headersList)) or optionIndex >= headersList.Count()
                state.failed = true
                state.foundType = Type(headersList)
                state.foundPath = "channels[" + channelIndex.ToStr() + "].candidateHeaders"
                return options
            end if
            headers = LiveCatalogCacheCloneHeaders(headersList[optionIndex], state, "channels[" + channelIndex.ToStr() + "].options[" + optionIndex.ToStr() + "].headers")
            if state.failed then return options
        end if
        quality = "other" : sourceCode = "" : sourceName = ""
        if qualities <> invalid and optionIndex < qualities.Count() then quality = LiveCatalogCacheString(qualities[optionIndex], "other")
        if sources <> invalid and optionIndex < sources.Count() then sourceCode = LiveCatalogCacheString(sources[optionIndex], "")
        if sourceNames <> invalid and optionIndex < sourceNames.Count() then sourceName = LiveCatalogCacheString(sourceNames[optionIndex], "")
        isSpanish = false : isDual = false : candidateSpanish = false
        if declaredSpanish <> invalid and optionIndex < declaredSpanish.Count() then isSpanish = LiveCatalogCacheBool(declaredSpanish[optionIndex])
        if declaredDual <> invalid and optionIndex < declaredDual.Count() then isDual = LiveCatalogCacheBool(declaredDual[optionIndex])
        if spanishValues <> invalid and optionIndex < spanishValues.Count() then candidateSpanish = LiveCatalogCacheBool(spanishValues[optionIndex])
        band = 3
        if bands <> invalid and optionIndex < bands.Count() then band = LiveCatalogCacheExactInteger(bands[optionIndex])
        height = 0 : aspectRank = 1 : elapsed = -1.0
        if heights <> invalid and optionIndex < heights.Count() then height = LiveCatalogCacheExactInteger(heights[optionIndex])
        if aspectRanks <> invalid and optionIndex < aspectRanks.Count() then aspectRank = LiveCatalogCacheExactInteger(aspectRanks[optionIndex])
        if elapsedValues <> invalid and optionIndex < elapsedValues.Count() then elapsed = LiveCatalogCacheDecimal(elapsedValues[optionIndex], -1.0)
        userAgent = ""
        if headers.DoesExist("User-Agent") then userAgent = LiveCatalogCacheString(headers["User-Agent"], "")
        options.Push({
            "url": urlText, "headers": headers, "userAgent": userAgent, "quality": quality, "source": sourceCode,
            "sourceName": sourceName, "declaredSpanish": isSpanish, "declaredDual": isDual,
            "spanish": candidateSpanish, "band": band, "height": height, "aspectRank": aspectRank, "elapsed": elapsed
        })
    end for
    return options
end function

function LiveCatalogCacheCopyWithoutRuntimeFields(channel as Object) as Object
    if channel = invalid then return invalid
    copied = {}
    for each fieldName in channel
        isRuntimeField = (fieldName = "_snapshotIndex" or fieldName = "_favoriteKey" or fieldName = "_favoriteInactive" or fieldName = "probeBand" or fieldName = "probeElapsed" or fieldName = "probeSpanish" or fieldName = "probeHeight" or fieldName = "probeQuality" or fieldName = "probeAspectRank" or fieldName = "candidateSourceIndexes" or fieldName = "playbackSourceOrder" or fieldName = "effectiveChannelCode" or fieldName = "effectiveImageUrl" or fieldName = "_effectiveChannel")
        if not isRuntimeField then copied[fieldName] = channel[fieldName]
    end for
    return copied
end function

function LiveCatalogCacheCloneChannel(channel as Object, channelIndex as Integer, state as Object) as Object
    channel = LiveCatalogCacheCopyWithoutRuntimeFields(channel)
    if channel = invalid or not LiveCatalogCacheIsAssociativeArrayType(Type(channel))
        state.failed = true
        state.foundType = Type(channel)
        state.foundPath = "channels[" + channelIndex.ToStr() + "]"
        return invalid
    end if
    stringFields = ["id", "name", "tvgId", "tvgName", "tvgCountry", "tvgLanguage", "logo", "groupTitle", "categoryName", "group", "category", "restricted", "channelCode", "countryCode", "sourceName", "_popularEditorialKey", "showIconUrl", "posterUrl"]
    booleanFields = ["spanishTag", "isPopularFill", "_isLocalLive", "isLock"]
    integerFields = ["_popularCatalogOrder", "_popularSourceOrder", "_popularEntryOrder"]
    for each metadataKey in stringFields
        fieldValue = channel[metadataKey]
        if fieldValue <> invalid and not LiveCatalogCacheIsStringType(Type(fieldValue))
            state.failed = true : state.foundType = Type(fieldValue)
            state.foundPath = "channels[" + channelIndex.ToStr() + "]." + metadataKey
            return invalid
        end if
    end for
    for each metadataKey in booleanFields
        fieldValue = channel[metadataKey]
        if fieldValue <> invalid and not LiveCatalogCacheIsBooleanType(Type(fieldValue))
            state.failed = true : state.foundType = Type(fieldValue)
            state.foundPath = "channels[" + channelIndex.ToStr() + "]." + metadataKey
            return invalid
        end if
    end for
    for each metadataKey in integerFields
        fieldValue = channel[metadataKey]
        if fieldValue <> invalid and not LiveCatalogCacheIsIntegerType(Type(fieldValue))
            state.failed = true : state.foundType = Type(fieldValue)
            state.foundPath = "channels[" + channelIndex.ToStr() + "]." + metadataKey
            return invalid
        end if
    end for
    copied = {
        "id": LiveCatalogCacheString(channel.id, ""),
        "name": LiveCatalogCacheString(channel.name, ""),
        "tvgId": LiveCatalogCacheString(channel.tvgId, ""),
        "tvgName": LiveCatalogCacheString(channel.tvgName, ""),
        "tvgCountry": LiveCatalogCacheString(channel.tvgCountry, ""),
        "tvgLanguage": LiveCatalogCacheString(channel.tvgLanguage, ""),
        "logo": LiveCatalogCacheString(channel.logo, ""),
        "groupTitle": LiveCatalogCacheString(channel.groupTitle, ""),
        "categoryName": LiveCatalogCacheString(channel.categoryName, ""),
        "group": LiveCatalogCacheString(channel.group, ""),
        "category": LiveCatalogCacheString(channel.category, ""),
        "restricted": LiveCatalogCacheString(channel.restricted, ""),
        "channelCode": LiveCatalogCacheString(channel.channelCode, ""),
        "countryCode": LiveCatalogCacheString(channel.countryCode, ""),
        "sourceName": LiveCatalogCacheString(channel.sourceName, ""),
        "spanishTag": LiveCatalogCacheBool(channel.spanishTag),
        "isPopularFill": LiveCatalogCacheBool(channel.isPopularFill),
        "isLocalLive": LiveCatalogCacheBool(channel._isLocalLive),
        "isLock": LiveCatalogCacheBool(channel.isLock),
        "popularEditorialKey": LiveCatalogCacheString(channel._popularEditorialKey, ""),
        "showIconUrl": LiveCatalogCacheString(channel.showIconUrl, ""),
        "posterUrl": LiveCatalogCacheString(channel.posterUrl, "")
    }
    copied["popularCatalogOrder"] = channelIndex
    copied["popularSourceOrder"] = 999
    copied["popularEntryOrder"] = 999999
    if channel._popularCatalogOrder <> invalid then copied["popularCatalogOrder"] = LiveCatalogCacheExactInteger(channel._popularCatalogOrder)
    if channel._popularSourceOrder <> invalid then copied["popularSourceOrder"] = LiveCatalogCacheExactInteger(channel._popularSourceOrder)
    if channel._popularEntryOrder <> invalid then copied["popularEntryOrder"] = LiveCatalogCacheExactInteger(channel._popularEntryOrder)
    copied["sourceNames"] = LiveCatalogCacheCopyStringArray(channel.sourceNames, state, "channels[" + channelIndex.ToStr() + "].sourceNames")
    if state.failed then return invalid
    copied["options"] = LiveCatalogCacheBuildOptions(channel, channelIndex, state)
    if state.failed then return invalid
    if copied["options"].Count() = 0
        state.failed = true : state.foundType = "opciones_vacias"
        state.foundPath = "channels[" + channelIndex.ToStr() + "].options"
        return invalid
    end if
    if copied.id = "" and copied.channelCode = ""
        state.failed = true
        state.foundType = "identidad_vacia"
        state.foundPath = "channels[" + channelIndex.ToStr() + "].id"
        return invalid
    end if
    return copied
end function

function LiveCatalogCacheCloneCategory(category as Object, categoryIndex as Integer, state as Object) as Object
    if category = invalid or not LiveCatalogCacheIsAssociativeArrayType(Type(category))
        state.failed = true
        state.foundType = Type(category)
        state.foundPath = "categories[" + categoryIndex.ToStr() + "]"
        return invalid
    end if
    for each categoryKey in ["id", "label", "countryCode"]
        fieldValue = category[categoryKey]
        if fieldValue <> invalid and not LiveCatalogCacheIsStringType(Type(fieldValue))
            state.failed = true : state.foundType = Type(fieldValue)
            state.foundPath = "categories[" + categoryIndex.ToStr() + "]." + categoryKey
            return invalid
        end if
    end for
    if category.count <> invalid and not LiveCatalogCacheIsIntegerType(Type(category.count))
        state.failed = true : state.foundType = Type(category.count)
        state.foundPath = "categories[" + categoryIndex.ToStr() + "].count"
        return invalid
    end if
    categoryId = LiveCatalogCacheString(category.id, "")
    label = LiveCatalogCacheString(category.label, "")
    if categoryId = "" or label = ""
        state.failed = true
        state.foundType = "categoria_sin_identidad_o_conteo_invalido"
        state.foundPath = "categories[" + categoryIndex.ToStr() + "].id/label"
        return invalid
    end if
    if category.count = invalid
        state.failed = true
        state.foundType = "categoria_sin_identidad_o_conteo_invalido"
        state.foundPath = "categories[" + categoryIndex.ToStr() + "].count"
        return invalid
    end if
    if category.count <= 0
        state.failed = true
        state.foundType = "categoria_sin_identidad_o_conteo_invalido"
        state.foundPath = "categories[" + categoryIndex.ToStr() + "].count"
        return invalid
    end if
    return {
        "id": categoryId, "label": label, "count": LiveCatalogCacheExactInteger(category.count),
        "countryCode": LiveCatalogCacheString(category.countryCode, "")
    }
end function

function LiveCatalogCacheBuildIndexes(channels as Object) as Object
    byCategory = {}
    byId = {}
    for each channel in channels
        if channel <> invalid and channel.isLock <> true and SafeStr(channel.restricted) <> "1"
            bucket = LCase(SafeStr(channel.categoryName).Trim())
            if bucket = "" then bucket = "otros"
            items = byCategory[bucket]
            if items = invalid then items = []
            items.Push(channel)
            byCategory[bucket] = items
            key = SafeStr(channel.id).Trim()
            if key = "" then key = SafeStr(channel.channelCode).Trim()
            if key <> "" then byId[LCase(key)] = channel
        end if
    end for
    return { byCategory: byCategory, byId: byId }
end function

function LiveCatalogCacheRestoreChannels(dtoChannels as Object, state as Object) as Object
    channels = []
    for each dtoChannel in dtoChannels
        if dtoChannel = invalid or not LiveCatalogCacheIsAssociativeArrayType(Type(dtoChannel))
            state.failed = true
            state.foundType = "estructura_canal_invalida"
            state.foundPath = "channels"
            return []
        end if
        if not LiveCatalogCacheIsArrayType(Type(dtoChannel.options))
            state.failed = true
            state.foundType = Type(dtoChannel.options)
            state.foundPath = "channels[].options"
            return []
        end if
        urls = [] : headers = [] : qualities = [] : sources = []
        declaredSpanish = [] : declaredDual = [] : sourceNames = []
        spanishValues = [] : bands = [] : heights = [] : aspectRanks = [] : elapsedValues = []
        for each dtoOption in dtoChannel.options
            if dtoOption = invalid or not LiveCatalogCacheIsAssociativeArrayType(Type(dtoOption)) or not LiveCatalogCacheIsAssociativeArrayType(Type(dtoOption.headers))
                state.failed = true
                state.foundType = "estructura_opcion_invalida"
                state.foundPath = "channels[].options[]"
                return []
            end if
            optionUrl = LiveCatalogCacheString(dtoOption.url, "")
            if optionUrl = ""
                state.failed = true
                state.foundType = "url_opcion_vacia"
                state.foundPath = "channels[].options[].url"
                return []
            end if
            optionHeaders = dtoOption.headers
            optionAgent = LiveCatalogCacheString(dtoOption.userAgent, "")
            if optionAgent <> "" and not optionHeaders.DoesExist("User-Agent") then optionHeaders["User-Agent"] = optionAgent
            urls.Push(optionUrl) : headers.Push(optionHeaders)
            qualities.Push(LiveCatalogCacheString(dtoOption.quality, "other"))
            sources.Push(LiveCatalogCacheString(dtoOption.source, ""))
            declaredSpanish.Push(LiveCatalogCacheBool(dtoOption.declaredSpanish))
            declaredDual.Push(LiveCatalogCacheBool(dtoOption.declaredDual))
            sourceNames.Push(LiveCatalogCacheString(dtoOption.sourceName, ""))
            spanishValues.Push(LiveCatalogCacheBool(dtoOption.spanish))
            bands.Push(LiveCatalogCacheExactInteger(dtoOption.band))
            heights.Push(LiveCatalogCacheExactInteger(dtoOption.height))
            aspectRanks.Push(LiveCatalogCacheExactInteger(dtoOption.aspectRank))
            elapsedValues.Push(LiveCatalogCacheDecimal(dtoOption.elapsed, -1.0))
        end for
        dtoChannel.candidateUrls = urls
        dtoChannel.candidateHeaders = headers
        dtoChannel.candidateQualities = qualities
        dtoChannel.candidateSources = sources
        dtoChannel.candidateDeclaredSpanish = declaredSpanish
        dtoChannel.candidateDeclaredDual = declaredDual
        dtoChannel.candidateSourceNames = sourceNames
        dtoChannel.candidateSpanish = spanishValues
        dtoChannel.candidateBands = bands
        dtoChannel.candidateHeights = heights
        dtoChannel.candidateAspectRanks = aspectRanks
        dtoChannel.candidateElapsed = elapsedValues
        dtoChannel._isLocalLive = LiveCatalogCacheBool(dtoChannel.isLocalLive)
        if dtoChannel.popularCatalogOrder <> 999999 then dtoChannel._popularCatalogOrder = LiveCatalogCacheExactInteger(dtoChannel.popularCatalogOrder)
        if dtoChannel.popularSourceOrder <> 999 then dtoChannel._popularSourceOrder = LiveCatalogCacheExactInteger(dtoChannel.popularSourceOrder)
        if dtoChannel.popularEntryOrder <> 999999 then dtoChannel._popularEntryOrder = LiveCatalogCacheExactInteger(dtoChannel.popularEntryOrder)
        dtoChannel._popularEditorialKey = LiveCatalogCacheString(dtoChannel.popularEditorialKey, "")
        dtoChannel.Delete("options")
        dtoChannel.Delete("isLocalLive")
        dtoChannel.Delete("popularCatalogOrder")
        dtoChannel.Delete("popularSourceOrder")
        dtoChannel.Delete("popularEntryOrder")
        dtoChannel.Delete("popularEditorialKey")
        channels.Push(dtoChannel)
    end for
    return channels
end function

function LiveCatalogCacheIsArrayType(valueType as String) as Boolean
    return valueType = "roArray" or valueType = "Array"
end function

function LiveCatalogCacheIsAssociativeArrayType(valueType as String) as Boolean
    return valueType = "roAssociativeArray" or valueType = "AssociativeArray"
end function

function LiveCatalogCacheTypeMatches(valueType as String, expectedKind as String) as Boolean
    if expectedKind = "array" then return LiveCatalogCacheIsArrayType(valueType)
    if expectedKind = "associative_array" then return LiveCatalogCacheIsAssociativeArrayType(valueType)
    if expectedKind = "string" then return LiveCatalogCacheIsStringType(valueType)
    if expectedKind = "boolean" then return LiveCatalogCacheIsBooleanType(valueType)
    if expectedKind = "integer" then return LiveCatalogCacheIsIntegerType(valueType)
    if expectedKind = "number" then return LiveCatalogCacheIsNumericType(valueType)
    return false
end function

function LiveCatalogCacheExpectedTypeName(expectedKind as String) as String
    if expectedKind = "array" then return "roArray|Array"
    if expectedKind = "associative_array" then return "roAssociativeArray|AssociativeArray"
    if expectedKind = "string" then return "String|roString"
    if expectedKind = "boolean" then return "Boolean|roBoolean"
    if expectedKind = "integer" then return "Integer|roInteger|roInt|LongInteger|roLongInteger"
    if expectedKind = "number" then return "Integer|roInteger|roInt|LongInteger|roLongInteger|Float|roFloat|Double|roDouble"
    return expectedKind
end function

function LiveCatalogCacheStructureFailure(indexValue as Integer, fieldName as String, detailText as String, expectedType as String, actualType as String) as Object
    if expectedType = "" then expectedType = "tipo_esperado_no_disponible"
    if actualType = "" then actualType = "tipo_leido_no_disponible"
    return { ok: false, indiceCanal: indexValue, campo: fieldName, detalle: detailText, tipoEsperado: expectedType, tipoLeido: actualType }
end function

function LiveCatalogCacheStructureKeys(value as Dynamic) as String
    if value = invalid then return "no_disponible"
    if not LiveCatalogCacheIsAssociativeArrayType(Type(value)) then return "no_es_AA"
    names = ""
    for each keyName in value
        if names <> "" then names = names + ","
        names = names + SafeStr(keyName)
    end for
    if names = "" then names = "(sin_claves)"
    return names
end function

function LiveCatalogCacheStructureFieldStatus(value as Object, fieldName as String, expectedKind as String, indexValue as Integer, pathPrefix as String) as Object
    if value.DoesExist(fieldName) <> true
        return LiveCatalogCacheStructureFailure(indexValue, pathPrefix + fieldName, "clave_ausente", LiveCatalogCacheExpectedTypeName(expectedKind), "ausente")
    end if
    fieldValue = value[fieldName]
    actualType = "invalid"
    if fieldValue <> invalid then actualType = Type(fieldValue)
    if not LiveCatalogCacheTypeMatches(actualType, expectedKind)
        return LiveCatalogCacheStructureFailure(indexValue, pathPrefix + fieldName, "tipo_no_equivalente", LiveCatalogCacheExpectedTypeName(expectedKind), actualType)
    end if
    return { ok: true, indiceCanal: indexValue, campo: "", detalle: "", tipoEsperado: "", tipoLeido: "" }
end function

function LiveCatalogCacheCategoriesStatus(categories as Dynamic, expectedCount as Integer) as Object
    if not LiveCatalogCacheIsArrayType(Type(categories))
        return LiveCatalogCacheStructureFailure(0, "categories", "contenedor_no_es_arreglo", "roArray|Array", Type(categories))
    end if
    if categories.Count() = 0
        return LiveCatalogCacheStructureFailure(0, "categories", "arreglo_vacio", "roArray_no_vacio", "roArray_vacio")
    end if
    for categoryIndex = 0 to categories.Count() - 1
        category = categories[categoryIndex]
        if category = invalid or not LiveCatalogCacheIsAssociativeArrayType(Type(category))
            return LiveCatalogCacheStructureFailure(categoryIndex, "categories[" + categoryIndex.ToStr() + "]", "categoria_no_es_AA", "roAssociativeArray|AssociativeArray", Type(category))
        end if
        for each categoryField in ["id", "label", "countryCode"]
            fieldStatus = LiveCatalogCacheStructureFieldStatus(category, categoryField, "string", categoryIndex, "categories[].")
            if not fieldStatus.ok then return fieldStatus
        end for
        if SafeStr(category.id) = "" or SafeStr(category.label) = ""
            return LiveCatalogCacheStructureFailure(categoryIndex, "categories[].id/label", "identidad_vacia", "String_no_vacio", "String_vacio")
        end if
        countStatus = LiveCatalogCacheStructureFieldStatus(category, "count", "integer", categoryIndex, "categories[].")
        if not countStatus.ok then return countStatus
        countExact = LiveCatalogCacheExactLongStatus(category.count)
        if not countExact.ok or countExact.value <= 0
            return LiveCatalogCacheStructureFailure(categoryIndex, "categories[].count", "conteo_no_positivo_o_no_entero_exacto", "entero_positivo", Type(category.count))
        end if
    end for
    countComparison = LiveCatalogCacheIntegerEqualStatus(expectedCount, categories.Count())
    if not countComparison.equal
        return LiveCatalogCacheStructureFailure(0, "categories.Count", "conteo_incoherente_con_DTO", "Integer", Type(categories.Count()))
    end if
    return { ok: true, indiceCanal: 0, campo: "", detalle: "", tipoEsperado: "", tipoLeido: "" }
end function

function LiveCatalogCacheChannelsStatus(channels as Dynamic, expectedCount as Integer, expectedOptionCount as Integer) as Object
    if not LiveCatalogCacheIsArrayType(Type(channels))
        return LiveCatalogCacheStructureFailure(0, "channels", "contenedor_no_es_arreglo", "roArray|Array", Type(channels))
    end if
    if channels.Count() = 0
        return LiveCatalogCacheStructureFailure(0, "channels", "arreglo_vacio", "roArray_no_vacio", "roArray_vacio")
    end if
    totalOptions = 0
    for channelIndex = 0 to channels.Count() - 1
        channel = channels[channelIndex]
        if channel = invalid or not LiveCatalogCacheIsAssociativeArrayType(Type(channel))
            return LiveCatalogCacheStructureFailure(channelIndex, "channels[]", "canal_no_es_AA", "roAssociativeArray|AssociativeArray", Type(channel))
        end if
        for each stringKey in ["id", "name", "tvgId", "tvgName", "tvgCountry", "tvgLanguage", "logo", "groupTitle", "categoryName", "group", "category", "restricted", "channelCode", "countryCode", "sourceName", "popularEditorialKey", "showIconUrl", "posterUrl"]
            fieldStatus = LiveCatalogCacheStructureFieldStatus(channel, stringKey, "string", channelIndex, "channels[].")
            if not fieldStatus.ok then return fieldStatus
        end for
        for each boolKey in ["spanishTag", "isPopularFill", "isLocalLive", "isLock"]
            fieldStatus = LiveCatalogCacheStructureFieldStatus(channel, boolKey, "boolean", channelIndex, "channels[].")
            if not fieldStatus.ok then return fieldStatus
        end for
        for each intKey in ["popularCatalogOrder", "popularSourceOrder", "popularEntryOrder"]
            fieldStatus = LiveCatalogCacheStructureFieldStatus(channel, intKey, "integer", channelIndex, "channels[].")
            if not fieldStatus.ok then return fieldStatus
            integerFieldExact = LiveCatalogCacheExactLongStatus(channel[intKey])
            if not integerFieldExact.ok
                return LiveCatalogCacheStructureFailure(channelIndex, "channels[]." + intKey, "entero_no_exacto", "entero_exacto", Type(channel[intKey]))
            end if
        end for
        fieldStatus = LiveCatalogCacheStructureFieldStatus(channel, "sourceNames", "array", channelIndex, "channels[].")
        if not fieldStatus.ok then return fieldStatus
        for each sourceNameValue in channel.sourceNames
            if not LiveCatalogCacheIsStringType(Type(sourceNameValue))
                return LiveCatalogCacheStructureFailure(channelIndex, "channels[].sourceNames[]", "elemento_no_texto", "String|roString", Type(sourceNameValue))
            end if
        end for
        if SafeStr(channel.id) = "" and SafeStr(channel.channelCode) = ""
            return LiveCatalogCacheStructureFailure(channelIndex, "channels[].id/channelCode", "identidad_vacia", "String_no_vacio", "String_vacio")
        end if
        fieldStatus = LiveCatalogCacheStructureFieldStatus(channel, "options", "array", channelIndex, "channels[].")
        if not fieldStatus.ok then return fieldStatus
        if channel.options.Count() = 0
            return LiveCatalogCacheStructureFailure(channelIndex, "channels[].options", "arreglo_de_opciones_vacio", "roArray_no_vacio", "roArray_vacio")
        end if
        totalOptions = totalOptions + channel.options.Count()
        for optionIndex = 0 to channel.options.Count() - 1
            option = channel.options[optionIndex]
            if option = invalid or not LiveCatalogCacheIsAssociativeArrayType(Type(option))
                return LiveCatalogCacheStructureFailure(channelIndex, "channels[].options[]", "opcion_no_es_AA", "roAssociativeArray|AssociativeArray", Type(option))
            end if
            for each optionStringKey in ["url", "userAgent", "quality", "source", "sourceName"]
                fieldStatus = LiveCatalogCacheStructureFieldStatus(option, optionStringKey, "string", channelIndex, "channels[].options[].")
                if not fieldStatus.ok then return fieldStatus
            end for
            if SafeStr(option.url) = ""
                return LiveCatalogCacheStructureFailure(channelIndex, "channels[].options[].url", "url_vacia", "String_no_vacio", "String_vacio")
            end if
            fieldStatus = LiveCatalogCacheStructureFieldStatus(option, "headers", "associative_array", channelIndex, "channels[].options[].")
            if not fieldStatus.ok then return fieldStatus
            for each headerKey in option.headers
                if not LiveCatalogCacheIsStringType(Type(option.headers[headerKey]))
                    return LiveCatalogCacheStructureFailure(channelIndex, "channels[].options[].headers[]", "valor_de_cabecera_no_texto", "String|roString", Type(option.headers[headerKey]))
                end if
            end for
            for each optionBoolKey in ["declaredSpanish", "declaredDual", "spanish"]
                fieldStatus = LiveCatalogCacheStructureFieldStatus(option, optionBoolKey, "boolean", channelIndex, "channels[].options[].")
                if not fieldStatus.ok then return fieldStatus
            end for
            for each optionIntKey in ["band", "height", "aspectRank"]
                fieldStatus = LiveCatalogCacheStructureFieldStatus(option, optionIntKey, "integer", channelIndex, "channels[].options[].")
                if not fieldStatus.ok then return fieldStatus
                optionIntegerExact = LiveCatalogCacheExactLongStatus(option[optionIntKey])
                if not optionIntegerExact.ok
                    return LiveCatalogCacheStructureFailure(channelIndex, "channels[].options[]." + optionIntKey, "entero_no_exacto", "entero_exacto", Type(option[optionIntKey]))
                end if
            end for
            fieldStatus = LiveCatalogCacheStructureFieldStatus(option, "elapsed", "number", channelIndex, "channels[].options[].")
            if not fieldStatus.ok then return fieldStatus
        end for
    end for
    countComparison = LiveCatalogCacheIntegerEqualStatus(expectedCount, channels.Count())
    if not countComparison.equal
        return LiveCatalogCacheStructureFailure(0, "channels.Count", "conteo_incoherente_con_DTO", "Integer", Type(channels.Count()))
    end if
    optionComparison = LiveCatalogCacheIntegerEqualStatus(expectedOptionCount, totalOptions)
    if not optionComparison.equal
        return LiveCatalogCacheStructureFailure(0, "channels[].options.Count", "conteo_incoherente_con_DTO", "Integer", Type(totalOptions))
    end if
    return { ok: true, indiceCanal: 0, campo: "", detalle: "", tipoEsperado: "", tipoLeido: "" }
end function

function LiveCatalogCacheCategoriesValid(categories as Object) as Boolean
    if categories = invalid or not LiveCatalogCacheIsArrayType(Type(categories)) then return false
    status = LiveCatalogCacheCategoriesStatus(categories, categories.Count())
    return status.ok
end function

function LiveCatalogCacheChannelsValid(channels as Object) as Boolean
    if channels = invalid or not LiveCatalogCacheIsArrayType(Type(channels)) then return false
    status = LiveCatalogCacheChannelsStatus(channels, channels.Count(), LiveCatalogCacheOptionCount(channels))
    return status.ok
end function

function LiveCatalogCacheOptionCount(channels as Object) as Integer
    total = 0
    if channels = invalid or not LiveCatalogCacheIsArrayType(Type(channels)) then return total
    for each channel in channels
        if channel <> invalid and LiveCatalogCacheIsAssociativeArrayType(Type(channel))
            if LiveCatalogCacheIsArrayType(Type(channel.options)) then total = total + channel.options.Count()
        end if
    end for
    return total
end function

function LiveCatalogCacheCompareSuccess() as Object
    return { equal: true, campo: "", detalle: "", tipoDto: "equivalente", tipoJson: "equivalente", indiceCanal: -1, indiceCategoria: -1, valorDto: "", valorJson: "" }
end function

function LiveCatalogCacheCompareType(value as Dynamic, exists as Boolean) as String
    if not exists then return "ausente"
    if value = invalid then return "invalid"
    return Type(value)
end function

function LiveCatalogCacheFindKeyInsensitive(value as Object, keyName as String) as Object
    wanted = LCase(keyName)
    for each candidateKey in value
        if LCase(SafeStr(candidateKey)) = wanted then return { found: true, key: SafeStr(candidateKey) }
    end for
    return { found: false, key: "" }
end function

function LiveCatalogCacheValueSummary(value as Dynamic, fieldPath as String) as String
    if value = invalid then return "invalid"
    loweredPath = LCase(fieldPath)
    sensitive = Instr(1, loweredPath, "url") > 0 or Instr(1, loweredPath, "headers") > 0 or Instr(1, loweredPath, "useragent") > 0 or Instr(1, loweredPath, "token") > 0 or Instr(1, loweredPath, "cookie") > 0 or Instr(1, loweredPath, "password") > 0 or Instr(1, loweredPath, "secret") > 0
    if sensitive then return "longitud=" + Len(SafeStr(value)).ToStr()
    valueType = Type(value)
    if LiveCatalogCacheIsAssociativeArrayType(valueType) then return "claves=" + value.Count().ToStr()
    if LiveCatalogCacheIsArrayType(valueType) then return "elementos=" + value.Count().ToStr()
    summary = SafeStr(value)
    if Len(summary) > 48 then summary = Left(summary, 48) + "..."
    return summary
end function

function LiveCatalogCacheCompareFailure(fieldPath as String, detailText as String, dtoType as String, jsonType as String, channelIndex as Integer, categoryIndex as Integer, dtoValue as Dynamic, jsonValue as Dynamic) as Object
    if dtoType = "" then dtoType = "tipo_dto_no_disponible"
    if jsonType = "" then jsonType = "tipo_json_no_disponible"
    return {
        equal: false, campo: fieldPath, detalle: detailText,
        tipoDto: dtoType, tipoJson: jsonType,
        indiceCanal: channelIndex, indiceCategoria: categoryIndex,
        valorDto: LiveCatalogCacheValueSummary(dtoValue, fieldPath),
        valorJson: LiveCatalogCacheValueSummary(jsonValue, fieldPath)
    }
end function

function LiveCatalogCacheExactNumericWholeStatus(value as Dynamic) as Object
    valueType = Type(value)
    status = { ok: false, value: 0&, reason: "no_entero_exacto" }
    if value = invalid then return status
    if LiveCatalogCacheIsIntegerType(valueType) then return LiveCatalogCacheExactLongStatus(value)
    if not LiveCatalogCacheIsDecimalType(valueType) then return status
    if (value MOD 1) <> 0 then return status
    if value > 9007199254740991# or value < -9007199254740991# then return status
    normalizedText = value.ToStr("%.0f")
    normalizedValue = LiveCatalogCacheParseLongText(normalizedText)
    if normalizedValue = invalid then return status
    status.ok = true
    status.value = normalizedValue
    status.reason = ""
    return status
end function

function LiveCatalogCacheNumbersEquivalent(dtoValue as Dynamic, jsonValue as Dynamic) as Boolean
    dtoType = Type(dtoValue) : jsonType = Type(jsonValue)
    dtoInteger = LiveCatalogCacheIsIntegerType(dtoType)
    jsonInteger = LiveCatalogCacheIsIntegerType(jsonType)
    if dtoInteger and jsonInteger
        dtoExact = LiveCatalogCacheExactLongStatus(dtoValue)
        jsonExact = LiveCatalogCacheExactLongStatus(jsonValue)
        if dtoExact.ok and jsonExact.ok then return dtoExact.value = jsonExact.value
        return dtoValue = jsonValue
    end if
    dtoWhole = (dtoValue MOD 1) = 0
    jsonWhole = (jsonValue MOD 1) = 0
    if dtoWhole and jsonWhole
        dtoExactWhole = LiveCatalogCacheExactNumericWholeStatus(dtoValue)
        jsonExactWhole = LiveCatalogCacheExactNumericWholeStatus(jsonValue)
        if dtoExactWhole.ok and jsonExactWhole.ok then return dtoExactWhole.value = jsonExactWhole.value
        if dtoInteger or jsonInteger then return false
        return dtoValue = jsonValue
    end if
    if dtoInteger
        dtoExact = LiveCatalogCacheExactLongStatus(dtoValue)
        if not dtoExact.ok then return false
    end if
    if jsonInteger
        jsonExact = LiveCatalogCacheExactLongStatus(jsonValue)
        if not jsonExact.ok then return false
    end if
    difference = dtoValue - jsonValue
    if difference < 0 then difference = 0 - difference
    magnitude = dtoValue
    if magnitude < 0 then magnitude = 0 - magnitude
    jsonMagnitude = jsonValue
    if jsonMagnitude < 0 then jsonMagnitude = 0 - jsonMagnitude
    if jsonMagnitude > magnitude then magnitude = jsonMagnitude
    if magnitude > 9007199254740991# then return dtoValue = jsonValue
    tolerance = 0.000001
    if magnitude > 1 then tolerance = magnitude * 0.000000000001
    return difference <= tolerance
end function

function LiveCatalogCacheFirstDifference(dtoValue as Dynamic, jsonValue as Dynamic, fieldPath as String, depth as Integer, channelIndex as Integer, categoryIndex as Integer) as Object
    if depth > 64
        return LiveCatalogCacheCompareFailure(fieldPath, "tipo_distinto", LiveCatalogCacheCompareType(dtoValue, true), LiveCatalogCacheCompareType(jsonValue, true), channelIndex, categoryIndex, dtoValue, jsonValue)
    end if
    if dtoValue = invalid or jsonValue = invalid
        if dtoValue = invalid and jsonValue = invalid then return LiveCatalogCacheCompareSuccess()
        return LiveCatalogCacheCompareFailure(fieldPath, "tipo_distinto", LiveCatalogCacheCompareType(dtoValue, true), LiveCatalogCacheCompareType(jsonValue, true), channelIndex, categoryIndex, dtoValue, jsonValue)
    end if
    dtoType = Type(dtoValue) : jsonType = Type(jsonValue)
    dtoString = LiveCatalogCacheIsStringType(dtoType) : jsonString = LiveCatalogCacheIsStringType(jsonType)
    if dtoString or jsonString
        if not dtoString or not jsonString
            return LiveCatalogCacheCompareFailure(fieldPath, "tipo_distinto", dtoType, jsonType, channelIndex, categoryIndex, dtoValue, jsonValue)
        end if
        if SafeStr(dtoValue) <> SafeStr(jsonValue)
            return LiveCatalogCacheCompareFailure(fieldPath, "valor_distinto", dtoType, jsonType, channelIndex, categoryIndex, dtoValue, jsonValue)
        end if
        return LiveCatalogCacheCompareSuccess()
    end if
    dtoNumeric = LiveCatalogCacheIsNumericType(dtoType) : jsonNumeric = LiveCatalogCacheIsNumericType(jsonType)
    if dtoNumeric or jsonNumeric
        if not dtoNumeric or not jsonNumeric
            return LiveCatalogCacheCompareFailure(fieldPath, "tipo_distinto", dtoType, jsonType, channelIndex, categoryIndex, dtoValue, jsonValue)
        end if
        if not LiveCatalogCacheNumbersEquivalent(dtoValue, jsonValue)
            return LiveCatalogCacheCompareFailure(fieldPath, "valor_distinto", dtoType, jsonType, channelIndex, categoryIndex, dtoValue, jsonValue)
        end if
        return LiveCatalogCacheCompareSuccess()
    end if
    dtoBoolean = LiveCatalogCacheIsBooleanType(dtoType) : jsonBoolean = LiveCatalogCacheIsBooleanType(jsonType)
    if dtoBoolean or jsonBoolean
        if not dtoBoolean or not jsonBoolean
            return LiveCatalogCacheCompareFailure(fieldPath, "tipo_distinto", dtoType, jsonType, channelIndex, categoryIndex, dtoValue, jsonValue)
        end if
        if LiveCatalogCacheBool(dtoValue) <> LiveCatalogCacheBool(jsonValue)
            return LiveCatalogCacheCompareFailure(fieldPath, "valor_distinto", dtoType, jsonType, channelIndex, categoryIndex, dtoValue, jsonValue)
        end if
        return LiveCatalogCacheCompareSuccess()
    end if
    dtoAA = LiveCatalogCacheIsAssociativeArrayType(dtoType) : jsonAA = LiveCatalogCacheIsAssociativeArrayType(jsonType)
    if dtoAA or jsonAA
        if not dtoAA or not jsonAA
            return LiveCatalogCacheCompareFailure(fieldPath, "tipo_distinto", dtoType, jsonType, channelIndex, categoryIndex, dtoValue, jsonValue)
        end if
        for each dtoKey in dtoValue
            keyText = SafeStr(dtoKey)
            jsonKey = LiveCatalogCacheFindKeyInsensitive(jsonValue, keyText)
            dtoChild = dtoValue[dtoKey]
            if jsonKey.found
                jsonChild = jsonValue[jsonKey.key]
                childDiff = LiveCatalogCacheFirstDifference(dtoChild, jsonChild, fieldPath + "." + keyText, depth + 1, channelIndex, categoryIndex)
                if not childDiff.equal then return childDiff
            elseif dtoChild <> invalid
                return LiveCatalogCacheCompareFailure(fieldPath + "." + keyText, "ausente_en_json", LiveCatalogCacheCompareType(dtoChild, true), "ausente", channelIndex, categoryIndex, dtoChild, invalid)
            end if
        end for
        for each jsonKeyName in jsonValue
            keyText = SafeStr(jsonKeyName)
            dtoKey = LiveCatalogCacheFindKeyInsensitive(dtoValue, keyText)
            if not dtoKey.found
                jsonChild = jsonValue[jsonKeyName]
                if jsonChild <> invalid
                    return LiveCatalogCacheCompareFailure(fieldPath + "." + keyText, "ausente_en_dto", "ausente", LiveCatalogCacheCompareType(jsonChild, true), channelIndex, categoryIndex, invalid, jsonChild)
                end if
            end if
        end for
        return LiveCatalogCacheCompareSuccess()
    end if
    dtoArray = LiveCatalogCacheIsArrayType(dtoType) : jsonArray = LiveCatalogCacheIsArrayType(jsonType)
    if dtoArray or jsonArray
        if not dtoArray or not jsonArray
            return LiveCatalogCacheCompareFailure(fieldPath, "tipo_distinto", dtoType, jsonType, channelIndex, categoryIndex, dtoValue, jsonValue)
        end if
        dtoCount = dtoValue.Count() : jsonCount = jsonValue.Count()
        if dtoCount <> jsonCount
            mismatchIndex = dtoCount
            if jsonCount < mismatchIndex then mismatchIndex = jsonCount
            nextChannel = channelIndex : nextCategory = categoryIndex
            if fieldPath = "channels" then nextChannel = mismatchIndex
            if fieldPath = "categories" then nextCategory = mismatchIndex
            return LiveCatalogCacheCompareFailure(fieldPath + ".Count", "conteo_distinto", dtoType, jsonType, nextChannel, nextCategory, dtoCount, jsonCount)
        end if
        for arrayIndex = 0 to dtoCount - 1
            nextChannel = channelIndex : nextCategory = categoryIndex
            if fieldPath = "channels" then nextChannel = arrayIndex
            if fieldPath = "categories" then nextCategory = arrayIndex
            childDiff = LiveCatalogCacheFirstDifference(dtoValue[arrayIndex], jsonValue[arrayIndex], fieldPath + "[" + arrayIndex.ToStr() + "]", depth + 1, nextChannel, nextCategory)
            if not childDiff.equal then return childDiff
        end for
        return LiveCatalogCacheCompareSuccess()
    end if
    if dtoType <> jsonType
        return LiveCatalogCacheCompareFailure(fieldPath, "tipo_distinto", dtoType, jsonType, channelIndex, categoryIndex, dtoValue, jsonValue)
    end if
    if SafeStr(dtoValue) <> SafeStr(jsonValue)
        return LiveCatalogCacheCompareFailure(fieldPath, "valor_distinto", dtoType, jsonType, channelIndex, categoryIndex, dtoValue, jsonValue)
    end if
    return LiveCatalogCacheCompareSuccess()
end function

function LiveCatalogCacheSafeArrayCount(value as Dynamic) as Integer
    if value = invalid or not LiveCatalogCacheIsArrayType(Type(value)) then return 0
    return value.Count()
end function

function LiveCatalogCacheChannelOptionCount(channels as Dynamic, channelIndex as Integer) as Integer
    if channels = invalid or not LiveCatalogCacheIsArrayType(Type(channels)) then return 0
    if channelIndex < 0 or channelIndex >= channels.Count() then return 0
    channel = channels[channelIndex]
    if channel = invalid or not LiveCatalogCacheIsAssociativeArrayType(Type(channel)) then return 0
    return LiveCatalogCacheSafeArrayCount(channel.options)
end function

function LiveCatalogCacheJsonWhitespace(charValue as String) as Boolean
    return charValue = " " or charValue = Chr(9) or charValue = Chr(10) or charValue = Chr(13)
end function

function LiveCatalogCacheJsonTokenIsInteger(token as String) as Boolean
    if token = "" then return false
    firstDigit = 1
    if Left(token, 1) = "-" then firstDigit = 2
    if firstDigit > Len(token) then return false
    for digitIndex = firstDigit to Len(token)
        if Instr(1, "0123456789", Mid(token, digitIndex, 1)) = 0 then return false
    end for
    return true
end function

function LiveCatalogCacheNormalizeIntegerText(valueText as String) as Object
    textValue = valueText.Trim()
    status = { ok: false, text: "", reason: "texto_no_entero" }
    if textValue = "" then return status
    negative = false
    if Left(textValue, 1) = "-"
        negative = true
        textValue = Mid(textValue, 2)
    end if
    if textValue = "" then return status
    for digitIndex = 1 to Len(textValue)
        if Instr(1, "0123456789", Mid(textValue, digitIndex, 1)) = 0 then return status
    end for
    while Len(textValue) > 1 and Left(textValue, 1) = "0"
        textValue = Mid(textValue, 2)
    end while
    if negative and textValue <> "0" then textValue = "-" + textValue
    status.ok = true
    status.text = textValue
    status.reason = ""
    return status
end function

function LiveCatalogCacheCanonicalIntegerValue(value as Dynamic) as Object
    valueType = Type(value)
    status = { ok: false, text: "", valueType: valueType, reason: "tipo_no_entero" }
    if value = invalid then return status
    if LiveCatalogCacheIsStringType(valueType) then return LiveCatalogCacheNormalizeIntegerText(value)
    if LiveCatalogCacheIsIntegerType(valueType)
        return LiveCatalogCacheNormalizeIntegerText(value.ToStr())
    end if
    if LiveCatalogCacheIsDecimalType(valueType)
        if (value MOD 1) <> 0
            status.reason = "decimal_no_integral"
            return status
        end if
        if value > 9007199254740991# or value < -9007199254740991#
            status.reason = "decimal_fuera_de_rango_seguro"
            return status
        end if
        return LiveCatalogCacheNormalizeIntegerText(value.ToStr("%.0f"))
    end if
    return status
end function

function LiveCatalogCacheJsonIntegerTokenStatus(token as String) as Object
    status = { ok: false, text: "", reason: "token_no_entero" }
    tokenText = token.Trim()
    if tokenText = "" then return status
    if Left(tokenText, 1) = Chr(34)
        if Len(tokenText) < 2 or Right(tokenText, 1) <> Chr(34) then return status
        return LiveCatalogCacheNormalizeIntegerText(Mid(tokenText, 2, Len(tokenText) - 2))
    end if
    negative = false
    if Left(tokenText, 1) = "-"
        negative = true
        tokenText = Mid(tokenText, 2)
    end if
    if tokenText = "" then return status
    exponent = 0
    exponentPosition = Instr(1, LCase(tokenText), "e")
    if exponentPosition > 0
        exponentText = Mid(tokenText, exponentPosition + 1)
        tokenText = Left(tokenText, exponentPosition - 1)
        exponentNegative = false
        if Left(exponentText, 1) = "-"
            exponentNegative = true
            exponentText = Mid(exponentText, 2)
        elseif Left(exponentText, 1) = "+"
            exponentText = Mid(exponentText, 2)
        end if
        if exponentText = "" or Len(exponentText) > 2 then return status
        for exponentIndex = 1 to Len(exponentText)
            if Instr(1, "0123456789", Mid(exponentText, exponentIndex, 1)) = 0 then return status
        end for
        exponent = Val(exponentText)
        if exponent > 32 then return status
        if exponentNegative then exponent = 0 - exponent
    end if
    decimalPosition = Instr(1, tokenText, ".")
    integerPart = tokenText
    fractionPart = ""
    if decimalPosition > 0
        if Instr(decimalPosition + 1, tokenText, ".") > 0 then return status
        integerPart = Left(tokenText, decimalPosition - 1)
        fractionPart = Mid(tokenText, decimalPosition + 1)
        if fractionPart = "" then return status
    end if
    if integerPart = "" then integerPart = "0"
    for integerIndex = 1 to Len(integerPart)
        if Instr(1, "0123456789", Mid(integerPart, integerIndex, 1)) = 0 then return status
    end for
    for fractionIndex = 1 to Len(fractionPart)
        if Instr(1, "0123456789", Mid(fractionPart, fractionIndex, 1)) = 0 then return status
    end for
    digitsText = integerPart + fractionPart
    shift = exponent - Len(fractionPart)
    if shift < 0
        removeCount = 0 - shift
        if removeCount > Len(digitsText) then return status
        for trailingIndex = Len(digitsText) - removeCount + 1 to Len(digitsText)
            if Mid(digitsText, trailingIndex, 1) <> "0" then return status
        end for
        digitsText = Left(digitsText, Len(digitsText) - removeCount)
        if digitsText = "" then digitsText = "0"
    else
        if Len(digitsText) + shift > 32 then return status
        for zeroIndex = 1 to shift
            digitsText = digitsText + "0"
        end for
    end if
    if negative and digitsText <> "0" then digitsText = "-" + digitsText
    return LiveCatalogCacheNormalizeIntegerText(digitsText)
end function

function LiveCatalogCacheCanonicalIntegerEqualStatus(expectedValue as Dynamic, actualValue as Dynamic) as Object
    expected = LiveCatalogCacheCanonicalIntegerValue(expectedValue)
    actual = LiveCatalogCacheCanonicalIntegerValue(actualValue)
    expectedLong = 0&
    actualLong = 0&
    if expected.ok then expectedLong = LiveCatalogCacheParseLongText(expected.text)
    if actual.ok then actualLong = LiveCatalogCacheParseLongText(actual.text)
    return {
        equal: expected.ok and actual.ok and expected.text = actual.text,
        expectedType: Type(expectedValue), actualType: Type(actualValue),
        expectedText: expected.text, actualText: actual.text,
        expectedValue: expectedLong, actualValue: actualLong,
        expectedOk: expected.ok, actualOk: actual.ok
    }
end function

function LiveCatalogCacheJsonIntegerFieldStatus(jsonText as String, fieldName as String, expectedValue as Dynamic, actualValue as Dynamic) as Object
    actualType = Type(actualValue)
    expectedType = Type(expectedValue)
    status = { found: false, key: "clave_ausente", token: "clave_ausente", isInteger: false, matches: false, typeTokenLeido: actualType, typeExpected: expectedType }
    marker = Chr(34) + fieldName + Chr(34)
    actualKey = fieldName
    keyStart = Instr(1, jsonText, marker)
    if keyStart <= 0
        actualKey = LCase(fieldName)
        marker = Chr(34) + actualKey + Chr(34)
        keyStart = Instr(1, jsonText, marker)
    end if
    if keyStart <= 0 then return status
    previous = keyStart - 1
    while previous > 0
        if not LiveCatalogCacheJsonWhitespace(Mid(jsonText, previous, 1)) then exit while
        previous = previous - 1
    end while
    if previous <= 0 then return status
    previousChar = Mid(jsonText, previous, 1)
    if previousChar <> "{" and previousChar <> "," then return status
    status.found = true
    status.key = actualKey
    cursor = keyStart + Len(marker)
    while cursor <= Len(jsonText)
        if not LiveCatalogCacheJsonWhitespace(Mid(jsonText, cursor, 1)) then exit while
        cursor = cursor + 1
    end while
    if cursor > Len(jsonText) then return status
    if Mid(jsonText, cursor, 1) <> ":" then return status
    cursor = cursor + 1
    while cursor <= Len(jsonText)
        if not LiveCatalogCacheJsonWhitespace(Mid(jsonText, cursor, 1)) then exit while
        cursor = cursor + 1
    end while
    if cursor > Len(jsonText) then return status
    token = ""
    tokenLength = 0
    while cursor <= Len(jsonText) and tokenLength < 64
        charValue = Mid(jsonText, cursor, 1)
        if charValue = "," or charValue = "}" or charValue = "]" or LiveCatalogCacheJsonWhitespace(charValue) then exit while
        token = token + charValue
        tokenLength = tokenLength + 1
        cursor = cursor + 1
    end while
    status.token = token
    if tokenLength = 64 and cursor <= Len(jsonText)
        charValue = Mid(jsonText, cursor, 1)
        if charValue <> "," and charValue <> "}" and charValue <> "]" and not LiveCatalogCacheJsonWhitespace(charValue) then return status
    end if
    tokenCanonical = LiveCatalogCacheJsonIntegerTokenStatus(token)
    expectedCanonical = LiveCatalogCacheCanonicalIntegerValue(expectedValue)
    actualCanonical = LiveCatalogCacheCanonicalIntegerValue(actualValue)
    status.isInteger = tokenCanonical.ok
    status.matches = status.found and tokenCanonical.ok and expectedCanonical.ok and actualCanonical.ok
    if status.matches
        status.matches = tokenCanonical.text = expectedCanonical.text and actualCanonical.text = expectedCanonical.text
    end if
    return status
end function

function LiveCatalogCacheSafeFieldType(value as Dynamic, fieldName as String) as String
    if value = invalid then return "invalid"
    if not LiveCatalogCacheIsAssociativeArrayType(Type(value)) then return "invalid"
    if not value.DoesExist(fieldName) then return "ausente"
    fieldValue = value[fieldName]
    if fieldValue = invalid then return "invalid"
    return Type(fieldValue)
end function

function LiveCatalogCacheTopLevelKeys(value as Dynamic) as String
    if value = invalid or not LiveCatalogCacheIsAssociativeArrayType(Type(value)) then return "no_disponible"
    names = ""
    for each keyName in value
        if names <> "" then names = names + ","
        names = names + SafeStr(keyName)
    end for
    return names
end function

function LiveCatalogCacheFileDocumentStatus(path as String, fs as Object, expectedSchema as Integer) as Object
    status = { exists: false, valid: false, generated: 0&, reason: "ausente" }
    if fs.Exists(path) <> true then return status
    status.exists = true
    textValue = ReadAsciiFile(path)
    if textValue = ""
        status.exists = fs.Exists(path) = true
        status.reason = "lectura_vacia"
        return status
    end if
    parsedValue = ParseJson(textValue)
    if parsedValue = invalid or not LiveCatalogCacheIsAssociativeArrayType(Type(parsedValue))
        status.reason = "json_invalido"
        return status
    end if
    generatedValue = parsedValue.generatedAtEpoch
    expiresValue = parsedValue.expiresAtEpoch
    generatedEpoch = LiveCatalogCacheEpoch(generatedValue)
    expiresEpoch = LiveCatalogCacheEpoch(expiresValue)
    schemaComparison = LiveCatalogCacheCanonicalIntegerEqualStatus(expectedSchema, parsedValue.schemaVersion)
    generatedComparison = LiveCatalogCacheCanonicalIntegerValue(generatedValue)
    expiresComparison = LiveCatalogCacheCanonicalIntegerValue(expiresValue)
    schemaToken = LiveCatalogCacheJsonIntegerFieldStatus(textValue, "schemaVersion", expectedSchema, parsedValue.schemaVersion)
    generatedToken = LiveCatalogCacheJsonIntegerFieldStatus(textValue, "generatedAtEpoch", generatedEpoch, generatedValue)
    expiresToken = LiveCatalogCacheJsonIntegerFieldStatus(textValue, "expiresAtEpoch", expiresEpoch, expiresValue)
    valid = schemaComparison.equal and schemaToken.matches
    fingerprint = SafeStr(parsedValue.sourcesFingerprint)
    legacyFingerprint = SafeStr(m.top.legacySourcesFingerprint)
    legacyCache = (legacyFingerprint <> "" and fingerprint = legacyFingerprint)
    valid = valid and (fingerprint = SafeStr(m.top.sourcesFingerprint) or legacyCache)
    valid = valid and LiveCatalogCacheChannelsValid(parsedValue.channels) and LiveCatalogCacheCategoriesValid(parsedValue.categories)
    valid = valid and generatedComparison.ok and expiresComparison.ok
    valid = valid and generatedEpoch > 0 and expiresEpoch > generatedEpoch
    cacheDuration = expiresEpoch - generatedEpoch
    valid = valid and (cacheDuration = 43200& or cacheDuration = 86400& or cacheDuration = 691200&)
    valid = valid and generatedToken.matches and expiresToken.matches
    effectiveExpiresEpoch = expiresEpoch
    if legacyCache and (cacheDuration = 43200& or cacheDuration = 86400&)
        effectiveExpiresEpoch = generatedEpoch + 691200&
    end if
    if valid and m.top.nowEpoch > 0
        valid = m.top.nowEpoch < effectiveExpiresEpoch and generatedEpoch <= m.top.nowEpoch + 300
    end if
    textValue = invalid : parsedValue = invalid
    status.exists = fs.Exists(path) = true
    status.valid = valid and status.exists
    if status.valid
        status.generated = generatedEpoch
        status.reason = "valido"
    else
        status.reason = "documento_invalido"
    end if
    return status
end function

function LiveCatalogCacheFileSnapshot(fs as Object, cachePath as String, newPath as String, backupPath as String, expectedSchema as Integer) as Object
    cacheState = LiveCatalogCacheFileDocumentStatus(cachePath, fs, expectedSchema)
    newState = LiveCatalogCacheFileDocumentStatus(newPath, fs, expectedSchema)
    backupState = LiveCatalogCacheFileDocumentStatus(backupPath, fs, expectedSchema)
    return { cache: cacheState, nuevo: newState, respaldo: backupState }
end function

function LiveCatalogCacheFileStateText(label as String, state as Object) as String
    existsText = "no_existe" : validText = "invalido"
    generated = 0&
    if state <> invalid
        if state.exists then existsText = "existe"
        if state.valid
            validText = "valido"
            generated = state.generated
        end if
    end if
    return label + "=" + existsText + " | " + label + "_validez=" + validText + " | " + label + "_generated=" + generated.ToStr()
end function

sub LiveCatalogCacheLogFileSnapshot(stageName as String, snapshot as Object)
    if snapshot = invalid then return
    detail = LiveCatalogCacheFileStateText("Cache", snapshot.cache)
    detail = detail + " | " + LiveCatalogCacheFileStateText("Nuevo", snapshot.nuevo)
    detail = detail + " | " + LiveCatalogCacheFileStateText("respaldo", snapshot.respaldo)
    LiveCatalogCacheTaskLog("[Praxi][TV] CACHE catálogo | archivos=" + stageName + " | " + detail)
end sub

function LiveCatalogCacheBestPrevious(snapshot as Object) as String
    if snapshot = invalid then return "ausente"
    if snapshot.cache <> invalid and snapshot.cache.valid then return "Cache"
    if snapshot.nuevo <> invalid and snapshot.nuevo.valid then return "Nuevo"
    if snapshot.respaldo <> invalid and snapshot.respaldo.valid then return "respaldo"
    return "ausente"
end function



sub LiveCatalogCacheRead()
    cachePath = LiveCatalogCachePath()
    newPath = cachePath + "_nuevo"
    backupPath = "cachefs:/praxi_tv_catalog_cache.bak"
    fs = CreateObject("roFileSystem")
    if fs = invalid
        m.top.result = { ok: false, exists: false, reason: "filesystem_no_disponible" }
        return
    end if
    cacheCandidate = LiveCatalogCacheFileDocumentStatus(cachePath, fs, Int(m.top.schemaVersion))
    newCandidate = LiveCatalogCacheFileDocumentStatus(newPath, fs, Int(m.top.schemaVersion))
    cacheExists = cacheCandidate.exists
    newExists = newCandidate.exists
    backupCandidate = { exists: fs.Exists(backupPath) = true, valid: false, generated: 0&, reason: "no_evaluado" }
    cacheValid = cacheCandidate.valid
    newValid = newCandidate.valid
    if not cacheValid and not newValid then backupCandidate = LiveCatalogCacheFileDocumentStatus(backupPath, fs, Int(m.top.schemaVersion))
    backupExists = backupCandidate.exists
    backupValid = backupCandidate.valid
    LiveCatalogCacheTaskLog("ruta heredada | cache=" + cachePath + " | existe=" + LiveCatalogCacheTern(cacheExists, "si", "no") + " | motivo=" + cacheCandidate.reason)
    LiveCatalogCacheTaskLog("ruta heredada | nuevo=" + newPath + " | existe=" + LiveCatalogCacheTern(newExists, "si", "no") + " | motivo=" + newCandidate.reason)
    LiveCatalogCacheTaskLog("ruta heredada | respaldo=" + backupPath + " | existe=" + LiveCatalogCacheTern(backupExists, "si", "no") + " | motivo=" + backupCandidate.reason)
    if not cacheExists and not newExists and not backupExists
        LiveCatalogCacheTaskLog("migración heredada no aplicada | motivo=ningun_archivo_en_rutas_conocidas | acción=no_borrar")
    else if not cacheValid and not newValid and not backupValid
        LiveCatalogCacheTaskLog("migración heredada no aplicada | motivo=archivos_presentes_pero_invalidos | acción=no_borrar")
    end if
    cacheGenerated = cacheCandidate.generated
    newGenerated = newCandidate.generated
    backupGenerated = backupCandidate.generated
    path = "" : origin = "" : selectedGenerated = 0&
    if cacheValid
        path = cachePath : origin = "cache" : selectedGenerated = cacheGenerated
    end if
    if newValid and (path = "" or newGenerated > selectedGenerated)
        path = newPath : origin = "nuevo_cache_rescatado" : selectedGenerated = newGenerated
    end if
    if path = "" and backupValid
        path = backupPath : origin = "respaldo_heredado_rescatado" : selectedGenerated = backupGenerated
    end if
    nowEpoch = m.top.nowEpoch
    if cacheExists
        candidateAge = "desconocida"
        if nowEpoch > 0 and cacheGenerated > 0 then candidateAge = (nowEpoch - cacheGenerated).ToStr()
        LiveCatalogCacheTaskLog("[Praxi][TV] CACHE catálogo | candidato_lectura | archivo=Cache | generated=" + cacheGenerated.ToStr() + " | edadSeg=" + candidateAge + " | validez=" + LiveCatalogCacheTern(cacheValid, "valido", "invalido"))
    end if
    if newExists
        candidateAge = "desconocida"
        if nowEpoch > 0 and newGenerated > 0 then candidateAge = (nowEpoch - newGenerated).ToStr()
        LiveCatalogCacheTaskLog("[Praxi][TV] CACHE catálogo | candidato_lectura | archivo=Nuevo | generated=" + newGenerated.ToStr() + " | edadSeg=" + candidateAge + " | validez=" + LiveCatalogCacheTern(newValid, "valido", "invalido"))
    end if
    if path = "" and backupExists
        LiveCatalogCacheTaskLog("[Praxi][TV] CACHE catálogo | candidato_lectura | archivo=respaldo_heredado | generated=" + backupGenerated.ToStr() + " | validez=" + LiveCatalogCacheTern(backupValid, "valido", "invalido"))
    end if
    if path = ""
        m.top.result = { ok: false, exists: cacheExists or newExists or backupExists, reason: LiveCatalogCacheTern(cacheExists or newExists or backupExists, "ningun_cache_valido", "ausente") }
        return
    end if
    LiveCatalogCacheTaskLog("[Praxi][TV] CACHE catálogo | archivo_elegido=" + origin + " | generated=" + selectedGenerated.ToStr() + " | edadSeg=" + LiveCatalogCacheTern(nowEpoch > 0, (nowEpoch - selectedGenerated).ToStr(), "desconocida") + " | validez=valido")
    if fs.Exists(path) <> true
        m.top.result = { ok: false, exists: true, reason: "candidato_desaparecio_antes_de_leer" }
        return
    end if
    readClock = CreateObject("roTimespan")
    readClock.Mark()
    raw = ReadAsciiFile(path)
    readMs = readClock.TotalMilliseconds()
    if raw = ""
        m.top.result = { ok: false, exists: true, reason: "lectura_vacia", readMs: readMs }
        return
    end if
    if Len(raw) > 12000000
        m.top.result = { ok: false, exists: true, reason: "cache_supera_12MB", bytes: Len(raw), readMs: readMs }
        raw = invalid
        return
    end if
    parseClock = CreateObject("roTimespan")
    parseClock.Mark()
    parsed = ParseJson(raw)
    parseMs = parseClock.TotalMilliseconds()
    bytes = Len(raw)
    if not LiveCatalogCacheIsAssociativeArrayType(Type(parsed))
        m.top.result = { ok: false, exists: true, reason: "json_corrupto", bytes: bytes, readMs: readMs, parseMs: parseMs }
        return
    end if
    ' Elimina residuos runtime heredados de builds de prueba antes de validar el DTO.
    if LiveCatalogCacheIsArrayType(Type(parsed.channels))
        for each parsedChannel in parsed.channels
            if LiveCatalogCacheIsAssociativeArrayType(Type(parsedChannel))
                for each runtimeField in ["_snapshotIndex", "_favoriteKey", "_favoriteInactive", "probeBand", "probeElapsed", "probeSpanish", "probeHeight", "probeQuality", "probeAspectRank", "candidateSourceIndexes", "playbackSourceOrder", "effectiveChannelCode", "effectiveImageUrl", "_effectiveChannel"]
                    if parsedChannel.DoesExist(runtimeField) then parsedChannel.Delete(runtimeField)
                end for
            end if
        end for
    end if
    schemaReadComparison = LiveCatalogCacheCanonicalIntegerEqualStatus(m.top.schemaVersion, parsed.schemaVersion)
    schemaToken = LiveCatalogCacheJsonIntegerFieldStatus(raw, "schemaVersion", m.top.schemaVersion, parsed.schemaVersion)
    if not schemaReadComparison.equal or not schemaToken.matches
        m.top.result = { ok: false, exists: true, stage: "validar_schemaVersion_json_leido", reason: "schema_incompatible", campo: "schemaVersion", esperado: SafeStr(m.top.schemaVersion), leido: schemaToken.token, tokenLeido: schemaToken.token, tipoEsperado: schemaToken.typeExpected, tipoLeido: schemaToken.typeTokenLeido, tipoTokenLeido: schemaToken.typeTokenLeido, bytes: bytes, readMs: readMs, parseMs: parseMs }
        raw = invalid : parsed = invalid
        return
    end if
    legacyCache = (SafeStr(m.top.legacySourcesFingerprint) <> "" and SafeStr(parsed.sourcesFingerprint) = SafeStr(m.top.legacySourcesFingerprint))
    if SafeStr(parsed.sourcesFingerprint) <> SafeStr(m.top.sourcesFingerprint) and not legacyCache
        m.top.result = { ok: false, exists: true, reason: "huella_fuentes_distinta", bytes: bytes, readMs: readMs, parseMs: parseMs }
        return
    end if
    generatedValue = parsed.generatedAtEpoch
    expiresValue = parsed.expiresAtEpoch
    parsedGenerated = LiveCatalogCacheEpoch(generatedValue)
    parsedExpires = LiveCatalogCacheEpoch(expiresValue)
    expectedExpiresEpoch = parsedExpires
    generatedToken = LiveCatalogCacheJsonIntegerFieldStatus(raw, "generatedAtEpoch", parsedGenerated, generatedValue)
    expiresToken = LiveCatalogCacheJsonIntegerFieldStatus(raw, "expiresAtEpoch", expectedExpiresEpoch, expiresValue)
    LiveCatalogCacheTaskLog("[Praxi][TV] CACHE catálogo | lectura tipos | schemaVersion tipoEsperado=" + Type(m.top.schemaVersion) + " tipoTokenLeido=" + schemaToken.typeTokenLeido + " | generatedAtEpoch tipoEsperado=" + Type(parsedGenerated) + " tipoTokenLeido=" + generatedToken.typeTokenLeido + " | expiresAtEpoch tipoEsperado=" + Type(expectedExpiresEpoch) + " tipoTokenLeido=" + expiresToken.typeTokenLeido)
    if not generatedToken.matches or parsedGenerated <= 0
        m.top.result = { ok: false, exists: true, stage: "validar_generatedAtEpoch_json_leido", reason: "generated_at_epoch_json_distinto", campo: "generatedAtEpoch", esperado: parsedGenerated.ToStr(), leido: generatedToken.token, tokenLeido: generatedToken.token, tipoEsperado: generatedToken.typeExpected, tipoLeido: generatedToken.typeTokenLeido, tipoTokenLeido: generatedToken.typeTokenLeido, bytes: bytes, readMs: readMs, parseMs: parseMs }
        raw = invalid : parsed = invalid
        return
    end if
    if not expiresToken.matches
        m.top.result = { ok: false, exists: true, stage: "validar_expiresAtEpoch_json_leido", reason: "expires_at_epoch_json_distinto", campo: "expiresAtEpoch", esperado: expectedExpiresEpoch.ToStr(), leido: expiresToken.token, tokenLeido: expiresToken.token, tipoEsperado: expiresToken.typeExpected, tipoLeido: expiresToken.typeTokenLeido, tipoTokenLeido: expiresToken.typeTokenLeido, bytes: bytes, readMs: readMs, parseMs: parseMs }
        raw = invalid : parsed = invalid
        return
    end if
    generatedReadExact = LiveCatalogCacheCanonicalIntegerValue(generatedValue)
    expiresReadExact = LiveCatalogCacheCanonicalIntegerValue(expiresValue)
    deltaReadSeconds = parsedExpires - parsedGenerated
    deltaReadValid = (deltaReadSeconds = 43200& or deltaReadSeconds = 86400& or deltaReadSeconds = 691200&)
    if not generatedReadExact.ok or not expiresReadExact.ok or parsedGenerated <= 0 or not deltaReadValid
        m.top.result = { ok: false, exists: true, stage: "validar_diferenciaEpoch", reason: "diferencia_epoch_distinta", campo: "expiresAtEpoch-generatedAtEpoch", esperado: "duracion_permitida", leido: deltaReadSeconds.ToStr(), tipoEsperado: "LongInteger", tipoLeido: Type(expiresValue), tipoTokenLeido: Type(expiresValue), bytes: bytes, readMs: readMs, parseMs: parseMs }
        raw = invalid : parsed = invalid
        return
    end if
    if legacyCache and (deltaReadSeconds = 43200& or deltaReadSeconds = 86400&)
        parsedExpires = parsedGenerated + 691200&
    end if
    raw = invalid
    dtoChannels = parsed.channels
    categories = parsed.categories
    readCategoryCount = 0
    if LiveCatalogCacheIsArrayType(Type(categories)) then readCategoryCount = categories.Count()
    readCategoryStructure = LiveCatalogCacheCategoriesStatus(categories, readCategoryCount)
    if not readCategoryStructure.ok
        m.top.result = { ok: false, exists: true, stage: "validar_estructura_categorias", reason: "estructura_catalogo_invalida", indiceCategoria: readCategoryStructure.indiceCanal, campo: readCategoryStructure.campo, detalle: readCategoryStructure.detalle, tipoEsperado: readCategoryStructure.tipoEsperado, tipoLeido: readCategoryStructure.tipoLeido, bytes: bytes, readMs: readMs, parseMs: parseMs }
        dtoChannels = invalid : categories = invalid : parsed = invalid
        return
    end if
    readChannelCount = 0 : readOptionCount = 0
    if LiveCatalogCacheIsArrayType(Type(dtoChannels))
        readChannelCount = dtoChannels.Count()
        readOptionCount = LiveCatalogCacheOptionCount(dtoChannels)
    end if
    readChannelStructure = LiveCatalogCacheChannelsStatus(dtoChannels, readChannelCount, readOptionCount)
    if not readChannelStructure.ok
        m.top.result = { ok: false, exists: true, stage: "validar_estructura_canales", reason: "estructura_catalogo_invalida", indiceCanal: readChannelStructure.indiceCanal, campo: readChannelStructure.campo, detalle: readChannelStructure.detalle, tipoEsperado: readChannelStructure.tipoEsperado, tipoLeido: readChannelStructure.tipoLeido, bytes: bytes, readMs: readMs, parseMs: parseMs }
        dtoChannels = invalid : categories = invalid : parsed = invalid
        return
    end if
    restoreState = { failed: false, foundType: "", foundPath: "" }
    channels = LiveCatalogCacheRestoreChannels(dtoChannels, restoreState)
    dtoChannels = invalid
    if restoreState.failed
        m.top.result = { ok: false, exists: true, reason: "opciones_cache_invalidas", bytes: bytes, readMs: readMs, parseMs: parseMs }
        dtoChannels = invalid : categories = invalid : parsed = invalid
        return
    end if
    indexes = LiveCatalogCacheBuildIndexes(channels)
    generatedAt = parsedGenerated
    generatedCdmx = SafeStr(parsed.generatedAtCdmx)
    catalogSha256 = SafeStr(parsed.catalogSha256)
    catalogBytes = LiveCatalogCacheInt(parsed.catalogBytes)
    lastCheckEpoch = LiveCatalogCacheEpoch(parsed.lastCheckEpoch)
    parsed = invalid
    m.top.result = {
        ok: true, exists: true, reason: "",
        schemaVersion: m.top.schemaVersion, sourcesFingerprint: m.top.sourcesFingerprint,
        generatedAtEpoch: generatedAt, expiresAtEpoch: parsedExpires, generatedAtCdmx: generatedCdmx,
        channels: channels, categories: categories, channelIndexes: indexes,
        bytes: bytes, readMs: readMs, parseMs: parseMs,
        channelCount: channels.Count(), categoryCount: categories.Count(), origin: origin,
        catalogSha256: catalogSha256, catalogBytes: catalogBytes, lastCheckEpoch: lastCheckEpoch
    }
end sub

function LiveCatalogCacheVerifyFile(path as String, fs as Object, expectedBytes as Integer, expectedSha as String) as Object
    status = { ok: false, reason: "archivo_ausente", bytes: 0, sha256: "" }
    if fs = invalid or fs.Exists(path) <> true then return status
    stat = fs.Stat(path)
    if stat = invalid or stat.type <> "file"
        status.reason = "stat_invalido"
        return status
    end if
    actualBytes = Int(stat.size)
    status.bytes = actualBytes
    if actualBytes <> expectedBytes
        status.reason = "tamano_distinto"
        return status
    end if
    content = ReadAsciiFile(path)
    if content = ""
        status.reason = "lectura_vacia"
        return status
    end if
    bytes = CreateObject("roByteArray")
    if bytes = invalid
        status.reason = "bytearray_no_disponible"
        return status
    end if
    bytes.FromAsciiString(content)
    if bytes.Count() <> expectedBytes
        status.reason = "bytes_leidos_distintos"
        return status
    end if
    digest = CreateObject("roEVPDigest")
    if digest = invalid or digest.Setup("sha256") <> 0
        status.reason = "sha256_no_disponible"
        return status
    end if
    actualSha = LCase(SafeStr(digest.Process(bytes)))
    status.sha256 = actualSha
    if actualSha = "" or actualSha <> LCase(expectedSha)
        status.reason = "sha256_distinto"
        return status
    end if
    status.ok = true
    status.reason = "verificado"
    return status
end function

function LiveCatalogCacheHashFile(path as String, fs as Object) as Object
    status = { ok: false, reason: "archivo_ausente", bytes: 0, sha256: "" }
    if fs = invalid or fs.Exists(path) <> true then return status
    stat = fs.Stat(path)
    if stat = invalid or stat.type <> "file"
        status.reason = "stat_invalido"
        return status
    end if
    content = ReadAsciiFile(path)
    if content = ""
        status.reason = "lectura_vacia"
        return status
    end if
    bytes = CreateObject("roByteArray")
    if bytes = invalid
        status.reason = "bytearray_no_disponible"
        return status
    end if
    bytes.FromAsciiString(content)
    if bytes.Count() <> Int(stat.size)
        status.reason = "bytes_leidos_distintos"
        return status
    end if
    digest = CreateObject("roEVPDigest")
    if digest = invalid or digest.Setup("sha256") <> 0
        status.reason = "sha256_no_disponible"
        return status
    end if
    status.bytes = bytes.Count()
    status.sha256 = LCase(SafeStr(digest.Process(bytes)))
    if status.sha256 = ""
        status.reason = "sha256_vacio"
        return status
    end if
    status.ok = true
    status.reason = "hash_calculado"
    return status
end function

function LiveCatalogCacheRestoreBackup(fs as Object, path as String, newPath as String, backupPath as String, hadOld as Boolean, oldBytes as Integer, oldSha as String, writeClock as Object, stageClock as Object) as Object
    LiveCatalogCacheWriteStage("restaurar_respaldo", writeClock, stageClock)
    result = { ok: false, reason: "filesystem_no_disponible" }
    if fs <> invalid
        nuevoLimpio = true
        if fs.Exists(newPath) then nuevoLimpio = fs.Delete(newPath)
        if hadOld
            if fs.Exists(backupPath)
                backupVerification = LiveCatalogCacheVerifyFile(backupPath, fs, oldBytes, oldSha)
                if backupVerification.ok
                    cacheRemoved = true
                    if fs.Exists(path) then cacheRemoved = fs.Delete(path)
                    if cacheRemoved
                        moved = MoveFile(backupPath, path)
                        if moved
                            restoredVerification = LiveCatalogCacheVerifyFile(path, fs, oldBytes, oldSha)
                            if restoredVerification.ok
                                backupRemoved = true
                                if fs.Exists(backupPath) then backupRemoved = fs.Delete(backupPath)
                                result = { ok: (nuevoLimpio and backupRemoved), reason: "respaldo_restaurado" }
                            else
                                result.reason = "cache_restaurado_no_verificado"
                            end if
                        else
                            result.reason = "mover_respaldo_fallo"
                        end if
                    else
                        result.reason = "cache_nuevo_no_eliminable"
                    end if
                else
                    currentVerification = LiveCatalogCacheVerifyFile(path, fs, oldBytes, oldSha)
                    if currentVerification.ok
                        backupRemoved = fs.Delete(backupPath)
                        result = { ok: (nuevoLimpio and backupRemoved), reason: "cache_anterior_conservada" }
                    else
                        result.reason = "respaldo_sha256_invalido_y_cache_anterior_ausente"
                    end if
                end if
            else
                currentVerification = LiveCatalogCacheVerifyFile(path, fs, oldBytes, oldSha)
                if currentVerification.ok
                    result = { ok: nuevoLimpio, reason: "cache_anterior_conservada" }
                else
                    result.reason = "respaldo_ausente_y_cache_anterior_no_verificado"
                end if
            end if
        else
            cacheRemoved = true
            if fs.Exists(path) then cacheRemoved = fs.Delete(path)
            result = { ok: (nuevoLimpio and cacheRemoved), reason: "sin_cache_anterior" }
        end if
        if not nuevoLimpio then result.ok = false : result.reason = "nuevo_no_eliminable"
    end if
    LiveCatalogCacheWriteStage("restauracion_finalizada", writeClock, stageClock)
    return result
end function

sub LiveCatalogCacheWrite()
    writeClock = CreateObject("roTimespan")
    writeClock.Mark()
    stageClock = CreateObject("roTimespan")
    stageClock.Mark()
    LiveCatalogCacheWriteStage("iniciada", writeClock, stageClock)
    catalog = m.top.catalog
    m.top.catalog = invalid
    path = LiveCatalogCachePath()
    newPath = path + "_nuevo"
    tempPath = "cachefs:/praxi_tv_catalog_cache.tmp"
    backupPath = "cachefs:/praxi_tv_catalog_cache.bak"
    fs = CreateObject("roFileSystem")
    if fs = invalid
        m.top.result = { ok: false, stage: "preparar", reason: "filesystem_no_disponible", cacheAnterior: "desconocida" }
        return
    end if
    LiveCatalogCacheWriteStage("seleccionar_cache_anterior", writeClock, stageClock)
    initialSnapshot = LiveCatalogCacheFileSnapshot(fs, path, newPath, backupPath, Int(m.top.schemaVersion))
    LiveCatalogCacheLogFileSnapshot("seleccionar", initialSnapshot)
    cacheValid = initialSnapshot.cache.valid
    newValid = initialSnapshot.nuevo.valid
    backupValid = initialSnapshot.respaldo.valid
    cacheGenerated = initialSnapshot.cache.generated
    newGenerated = initialSnapshot.nuevo.generated
    backupGenerated = initialSnapshot.respaldo.generated
    selectedPath = "" : selectedGenerated = 0&
    if cacheValid
        selectedPath = path : selectedGenerated = cacheGenerated
    end if
    if newValid and (selectedPath = "" or newGenerated > selectedGenerated)
        selectedPath = newPath : selectedGenerated = newGenerated
    end if
    if backupValid and (selectedPath = "" or backupGenerated > selectedGenerated)
        selectedPath = backupPath : selectedGenerated = backupGenerated
    end if
    cacheAnterior = "ausente"
    if selectedPath <> "" then cacheAnterior = "conservada"
    priorCacheText = ""
    if cacheValid and fs.Exists(path)
        priorCacheText = ReadAsciiFile(path)
        if priorCacheText = ""
            m.top.result = { ok: false, stage: "respaldar_cache_anterior", reason: "cache_anterior_no_legible", cacheAnterior: "Cache" }
            return
        end if
    end if
    if fs.Exists(tempPath) and not fs.Delete(tempPath)
        currentSnapshot = LiveCatalogCacheFileSnapshot(fs, path, newPath, backupPath, Int(m.top.schemaVersion))
        LiveCatalogCacheLogFileSnapshot("fallo_limpiar_temporal", currentSnapshot)
        m.top.result = { ok: false, stage: "limpiar_temporal_heredado", reason: "temporal_no_eliminable", cacheAnterior: LiveCatalogCacheBestPrevious(currentSnapshot) }
        return
    end if
    for each candidatePath in [path, newPath, backupPath]
        if candidatePath <> selectedPath and fs.Exists(candidatePath)
            if not fs.Delete(candidatePath)
                currentSnapshot = LiveCatalogCacheFileSnapshot(fs, path, newPath, backupPath, Int(m.top.schemaVersion))
                LiveCatalogCacheLogFileSnapshot("fallo_limpiar_redundante", currentSnapshot)
                if priorCacheText <> "" and fs.Exists(path) <> true then WriteAsciiFile(path, priorCacheText)
                m.top.result = { ok: false, stage: "limpiar_cache_redundante", reason: "archivo_redundante_no_eliminable", cacheAnterior: LiveCatalogCacheBestPrevious(currentSnapshot) }
                return
            end if
        end if
    end for
    if selectedPath <> "" and selectedPath <> path
        if fs.Exists(selectedPath) <> true
            currentSnapshot = LiveCatalogCacheFileSnapshot(fs, path, newPath, backupPath, Int(m.top.schemaVersion))
            LiveCatalogCacheLogFileSnapshot("fallo_preparar_cache_anterior", currentSnapshot)
            if priorCacheText <> "" and fs.Exists(path) <> true then WriteAsciiFile(path, priorCacheText)
            m.top.result = { ok: false, stage: "rescatar_cache_anterior", reason: "candidato_seleccionado_ausente", cacheAnterior: LiveCatalogCacheBestPrevious(currentSnapshot) }
            return
        end if
        movedPrior = MoveFile(selectedPath, path)
        if not movedPrior or fs.Exists(path) <> true
            currentSnapshot = LiveCatalogCacheFileSnapshot(fs, path, newPath, backupPath, Int(m.top.schemaVersion))
            LiveCatalogCacheLogFileSnapshot("fallo_rescatar_cache_anterior", currentSnapshot)
            if priorCacheText <> ""
                if fs.Exists(path) then fs.Delete(path)
                WriteAsciiFile(path, priorCacheText)
            end if
            m.top.result = { ok: false, stage: "rescatar_cache_anterior", reason: "movimiento_previo_fallido", cacheAnterior: LiveCatalogCacheBestPrevious(currentSnapshot) }
            return
        end if
    end if
    preparedSnapshot = LiveCatalogCacheFileSnapshot(fs, path, newPath, backupPath, Int(m.top.schemaVersion))
    LiveCatalogCacheLogFileSnapshot("seleccion_preparada", preparedSnapshot)
    hadOld = preparedSnapshot.cache.valid = true
    if selectedPath <> "" and hadOld <> true
        if priorCacheText <> ""
            if fs.Exists(path) then fs.Delete(path)
            WriteAsciiFile(path, priorCacheText)
        end if
        m.top.result = { ok: false, stage: "preparar_cache_anterior", reason: "cache_anterior_no_valido_tras_seleccion", cacheAnterior: LiveCatalogCacheBestPrevious(preparedSnapshot) }
        return
    end if
    if hadOld
        cacheAnterior = "Cache"
        LiveCatalogCacheTaskLog("[Praxi][TV] CACHE catálogo | cache_anterior=conservada | archivo=Cache | generated=" + preparedSnapshot.cache.generated.ToStr())
    else
        cacheAnterior = "ausente"
        LiveCatalogCacheTaskLog("[Praxi][TV] CACHE catálogo | cache_anterior=ausente")
    end if
    oldCacheBytes = 0
    oldCacheSha = ""
    if hadOld
        oldCacheIdentity = LiveCatalogCacheHashFile(path, fs)
        if not oldCacheIdentity.ok
            m.top.result = { ok: false, stage: "respaldar_cache_anterior", reason: oldCacheIdentity.reason, cacheAnterior: "Cache" }
            return
        end if
        oldCacheBytes = oldCacheIdentity.bytes
        oldCacheSha = oldCacheIdentity.sha256
    end if
    priorCacheText = invalid
    if catalog = invalid
        m.top.result = { ok: false, stage: "validar_entrada", reason: "catalogo_invalid", cacheAnterior: cacheAnterior }
        return
    end if
    if not LiveCatalogCacheIsArrayType(Type(catalog.channels)) or not LiveCatalogCacheIsArrayType(Type(catalog.categories))
        m.top.result = { ok: false, stage: "validar_entrada", reason: "estructura_catalogo_invalida", cacheAnterior: cacheAnterior }
        return
    end if
    if catalog.channels.Count() = 0 or catalog.categories.Count() = 0
        m.top.result = { ok: false, stage: "validar_entrada", reason: "catalogo_vacio", cacheAnterior: cacheAnterior }
        return
    end if
    epoch = LiveCatalogCacheEpoch(m.top.generatedAtEpoch)
    generatedCdmx = SafeStr(m.top.generatedAtCdmx)
    if epoch <= 0 or generatedCdmx = ""
        m.top.result = { ok: false, stage: "validar_entrada", reason: "timestamp_invalido", cacheAnterior: cacheAnterior }
        return
    end if
    LiveCatalogCacheWriteStage("normalizar", writeClock, stageClock, " | estrategia=DTO_validado_sin_copia_profunda")
    dtoState = { failed: false, failureReason: "", foundType: "", foundPath: "" }
    LiveCatalogCacheWriteStage("construir_dto", writeClock, stageClock)
    safeChannels = []
    optionCount = 0
    channelIndex = 0
    for each channel in catalog.channels
        safeChannel = LiveCatalogCacheCloneChannel(channel, channelIndex, dtoState)
        if dtoState.failed or safeChannel = invalid
            m.top.result = { ok: false, stage: "validar_dto", reason: "tipo_no_serializable", tipo: dtoState.foundType, ruta: dtoState.foundPath, cacheAnterior: cacheAnterior }
            safeChannels = invalid : catalog = invalid
            return
        end if
        optionCount = optionCount + safeChannel.options.Count()
        safeChannels.Push(safeChannel)
        channelIndex = channelIndex + 1
    end for
    safeCategories = []
    categoryIndex = 0
    for each category in catalog.categories
        safeCategory = LiveCatalogCacheCloneCategory(category, categoryIndex, dtoState)
        if dtoState.failed or safeCategory = invalid
            m.top.result = { ok: false, stage: "validar_dto", reason: "tipo_no_serializable", tipo: dtoState.foundType, ruta: dtoState.foundPath, cacheAnterior: cacheAnterior }
            safeChannels = invalid : safeCategories = invalid : catalog = invalid
            return
        end if
        safeCategories.Push(safeCategory)
        categoryIndex = categoryIndex + 1
    end for
    document = {
        "schemaVersion": LiveCatalogCacheInt(m.top.schemaVersion),
        "generatedAtEpoch": epoch,
        "expiresAtEpoch": epoch + 691200&,
        "generatedAtCdmx": generatedCdmx,
        "catalogSha256": SafeStr(m.top.catalogSha256),
        "catalogBytes": LiveCatalogCacheInt(m.top.catalogBytes),
        "lastCheckEpoch": LiveCatalogCacheEpoch(m.top.lastCheckEpoch),
        "sourcesFingerprint": SafeStr(m.top.sourcesFingerprint),
        "categories": safeCategories,
        "channels": safeChannels
    }
    clavesPrimerNivelDto = LiveCatalogCacheTopLevelKeys(document)
    safeChannels = invalid : safeCategories = invalid
    LiveCatalogCacheWriteStage("serializando", writeClock, stageClock)
    json = FormatJson(document)
    if json = invalid or json = ""
        serialType = dtoState.foundType : serialPath = dtoState.foundPath
        if serialType = "" then serialType = "FormatJson"
        if serialPath = "" then serialPath = "$"
        m.top.result = { ok: false, stage: "serializar", reason: "formatjson_vacio", tipo: serialType, ruta: serialPath, canales: document.channels.Count(), categorias: document.categories.Count(), opciones: optionCount, cacheAnterior: cacheAnterior }
        json = invalid : document = invalid : catalog = invalid
        return
    end if
    jsonBytes = CreateObject("roByteArray")
    if jsonBytes = invalid
        m.top.result = { ok: false, stage: "serializar", reason: "bytearray_no_disponible", cacheAnterior: cacheAnterior }
        return
    end if
    jsonBytes.FromAsciiString(json)
    bytesJson = jsonBytes.Count()
    digest = CreateObject("roEVPDigest")
    if digest = invalid or digest.Setup("sha256") <> 0
        m.top.result = { ok: false, stage: "hash_json", reason: "sha256_no_disponible", cacheAnterior: cacheAnterior }
        return
    end if
    expectedJsonSha = LCase(SafeStr(digest.Process(jsonBytes)))
    jsonBytes = invalid
    if expectedJsonSha = ""
        m.top.result = { ok: false, stage: "hash_json", reason: "sha256_vacio", cacheAnterior: cacheAnterior }
        return
    end if
    LiveCatalogCacheWriteStage("serializar", writeClock, stageClock, " | bytesJson=" + bytesJson.ToStr() + " | sha256=" + Left(expectedJsonSha, 12))
    expectedGeneratedEpoch = LiveCatalogCacheEpoch(document.generatedAtEpoch)
    expectedExpiresEpoch = expectedGeneratedEpoch + 691200&
    LiveCatalogCacheWriteStage("escribir_nuevo", writeClock, stageClock)
    if fs.Exists(newPath) and not fs.Delete(newPath)
        m.top.result = { ok: false, stage: "escribir_nuevo", reason: "nuevo_previo_no_eliminable", cacheAnterior: cacheAnterior }
        return
    end if
    wrote = WriteAsciiFile(newPath, json)
    if wrote <> true
        m.top.result = { ok: false, stage: "escribir_nuevo", reason: "writeasciifile_false", cacheAnterior: cacheAnterior }
        if fs.Exists(newPath) then fs.Delete(newPath)
        return
    end if
    LiveCatalogCacheWriteStage("verificar_nuevo", writeClock, stageClock)
    newVerification = LiveCatalogCacheVerifyFile(newPath, fs, bytesJson, expectedJsonSha)
    if not newVerification.ok
        if fs.Exists(newPath) then fs.Delete(newPath)
        LiveCatalogCacheWriteStage("verificar_nuevo_fallido", writeClock, stageClock)
        m.top.result = { ok: false, stage: "verificar_nuevo", reason: newVerification.reason, bytesEsperados: bytesJson, bytesArchivo: newVerification.bytes, sha256Esperado: expectedJsonSha, sha256Leido: newVerification.sha256, cacheAnterior: cacheAnterior }
        return
    end if

    LiveCatalogCacheWriteStage("mover_cache_respaldo", writeClock, stageClock)
    if hadOld
        if fs.Exists(backupPath)
            m.top.result = { ok: false, stage: "mover_cache_respaldo", reason: "respaldo_ocupado", cacheAnterior: cacheAnterior }
            if fs.Exists(newPath) then fs.Delete(newPath)
            return
        end if
        movedBackup = MoveFile(path, backupPath)
        if not movedBackup or fs.Exists(path) or fs.Exists(backupPath) <> true
            restoreResult = LiveCatalogCacheRestoreBackup(fs, path, newPath, backupPath, hadOld, oldCacheBytes, oldCacheSha, writeClock, stageClock)
            m.top.result = { ok: false, stage: "mover_cache_respaldo", reason: "movimiento_respaldo_fallido", restaurado: restoreResult.ok, detalle: restoreResult.reason, cacheAnterior: cacheAnterior }
            return
        end if
    end if

    LiveCatalogCacheWriteStage("mover_nuevo_cache", writeClock, stageClock)
    movedCache = MoveFile(newPath, path)
    if not movedCache or fs.Exists(newPath) or fs.Exists(path) <> true
        restoreResult = LiveCatalogCacheRestoreBackup(fs, path, newPath, backupPath, hadOld, oldCacheBytes, oldCacheSha, writeClock, stageClock)
        m.top.result = { ok: false, stage: "mover_nuevo_cache", reason: "promocion_nuevo_fallida", restaurado: restoreResult.ok, detalle: restoreResult.reason, cacheAnterior: cacheAnterior }
        return
    end if

    LiveCatalogCacheWriteStage("verificar_cache", writeClock, stageClock)
    cacheVerification = LiveCatalogCacheVerifyFile(path, fs, bytesJson, expectedJsonSha)
    if not cacheVerification.ok
        restoreResult = LiveCatalogCacheRestoreBackup(fs, path, newPath, backupPath, hadOld, oldCacheBytes, oldCacheSha, writeClock, stageClock)
        m.top.result = { ok: false, stage: "verificar_cache", reason: cacheVerification.reason, restaurado: restoreResult.ok, detalle: restoreResult.reason, bytesEsperados: bytesJson, bytesArchivo: cacheVerification.bytes, sha256Esperado: expectedJsonSha, sha256Leido: cacheVerification.sha256, cacheAnterior: cacheAnterior }
        return
    end if

    LiveCatalogCacheWriteStage("limpiar_respaldo", writeClock, stageClock)
    if fs.Exists(backupPath) and not fs.Delete(backupPath)
        restoreResult = LiveCatalogCacheRestoreBackup(fs, path, newPath, backupPath, hadOld, oldCacheBytes, oldCacheSha, writeClock, stageClock)
        m.top.result = { ok: false, stage: "limpiar_respaldo", reason: "respaldo_no_eliminable", restaurado: restoreResult.ok, detalle: restoreResult.reason, cacheAnterior: cacheAnterior }
        return
    end if
    if fs.Exists(newPath)
        if not fs.Delete(newPath)
            restoreResult = LiveCatalogCacheRestoreBackup(fs, path, newPath, backupPath, hadOld, oldCacheBytes, oldCacheSha, writeClock, stageClock)
            m.top.result = { ok: false, stage: "limpiar_respaldo", reason: "nuevo_residual_no_eliminable", restaurado: restoreResult.ok, detalle: restoreResult.reason, cacheAnterior: cacheAnterior }
            return
        end if
    end if
    if fs.Exists(newPath) or fs.Exists(backupPath)
        restoreResult = LiveCatalogCacheRestoreBackup(fs, path, newPath, backupPath, hadOld, oldCacheBytes, oldCacheSha, writeClock, stageClock)
        m.top.result = { ok: false, stage: "limpiar_respaldo", reason: "archivos_residuales_no_eliminados", restaurado: restoreResult.ok, detalle: restoreResult.reason, cacheAnterior: cacheAnterior }
        return
    end if
    LiveCatalogCacheWriteStage("resultado_final", writeClock, stageClock)

    writeMs = Int(writeClock.TotalMilliseconds())
    m.top.result = {
        ok: true, motivo: "", reason: "",
        channels: document.channels, categories: document.categories,
        channelIndexes: LiveCatalogCacheBuildIndexes(document.channels),
        generatedAtEpoch: expectedGeneratedEpoch, expiresAtEpoch: expectedExpiresEpoch,
        lastCheckEpoch: LiveCatalogCacheEpoch(m.top.lastCheckEpoch),
        sha256: SafeStr(m.top.catalogSha256), catalogSha256: SafeStr(m.top.catalogSha256),
        bytes: bytesJson, catalogBytes: LiveCatalogCacheInt(m.top.catalogBytes),
        channelCount: document.channels.Count(), categoryCount: document.categories.Count(),
        options: optionCount, generatedAtCdmx: generatedCdmx,
        cacheFileSha256: expectedJsonSha, ms: writeMs,
        cacheFinal: "validado", nuevoFinal: "limpio", respaldoCleanup: "ok"
    }
    json = invalid : document = invalid : catalog = invalid
    safeChannels = invalid : safeCategories = invalid : dtoState = invalid
end sub

function LiveCatalogCacheNormalizeResult(rawResult as Object) as Object
    ok = (rawResult <> invalid and rawResult.ok = true)
    reason = "resultado_invalido"
    if rawResult <> invalid
        reason = SafeStr(rawResult.motivo)
        if reason = "" then reason = SafeStr(rawResult.reason)
    end if
    channels = [] : categories = [] : indexes = {}
    generated = 0 : expires = 0 : lastCheck = 0 : bytes = 0 : sha = ""
    if ok
        if LiveCatalogCacheIsArrayType(Type(rawResult.channels)) then channels = rawResult.channels
        if LiveCatalogCacheIsArrayType(Type(rawResult.categories)) then categories = rawResult.categories
        if LiveCatalogCacheIsAssociativeArrayType(Type(rawResult.channelIndexes)) then indexes = rawResult.channelIndexes else indexes = LiveCatalogCacheBuildIndexes(channels)
        generated = LiveCatalogCacheEpoch(rawResult.generatedAtEpoch)
        expires = LiveCatalogCacheEpoch(rawResult.expiresAtEpoch)
        lastCheck = LiveCatalogCacheEpoch(rawResult.lastCheckEpoch)
        bytes = LiveCatalogCacheInt(rawResult.catalogBytes)
        if bytes <= 0 then bytes = LiveCatalogCacheInt(rawResult.bytes)
        sha = SafeStr(rawResult.sha256)
        if sha = "" then sha = SafeStr(rawResult.catalogSha256)
        reason = ""
    end if
    return {
        ok: ok,
        motivo: reason,
        channels: channels,
        categories: categories,
        channelIndexes: indexes,
        generatedAtEpoch: generated,
        expiresAtEpoch: expires,
        lastCheckEpoch: lastCheck,
        sha256: sha,
        bytes: bytes
    }
end function

sub runLiveCatalogCache()
    action = LCase(SafeStr(m.top.action))
    runClock = CreateObject("roTimespan")
    if runClock <> invalid then runClock.Mark()
    if action = "write"
        LiveCatalogCacheWrite()
    else
        LiveCatalogCacheRead()
    end if
    if m.top.result = invalid then m.top.result = { ok: false, stage: SafeStr(m.top.stage), reason: "tarea_sin_resultado" }
    elapsedMs = 0
    if runClock <> invalid then elapsedMs = Int(runClock.TotalMilliseconds())
    rawResult = m.top.result
    failureStage = SafeStr(rawResult.stage)
    failureReason = SafeStr(rawResult.motivo)
    if failureReason = "" then failureReason = SafeStr(rawResult.reason)
    cacheAnterior = SafeStr(rawResult.cacheAnterior)
    finalResult = LiveCatalogCacheNormalizeResult(rawResult)
    if action = "write"
        if finalResult.ok = true
            LiveCatalogCacheTaskLog("[Praxi][TV] CACHE catálogo | escritura=ok | msTotal=" + elapsedMs.ToStr())
        else
            LiveCatalogCacheTaskLog("[Praxi][TV] CACHE catálogo | escritura=fallida | etapa=" + failureStage + " | motivo=" + failureReason + " | cache_anterior=" + cacheAnterior + " | msTotal=" + elapsedMs.ToStr())
        end if
        m.top.stage = "resultado_final"
    end if
    m.top.result = finalResult
end sub