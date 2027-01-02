sub init()
    m.top.functionName = "runPublishedCatalog"
end sub

function PublishedCatalogInteger(value as Dynamic) as Boolean
    if value = invalid then return false
    valueType = Type(value)
    if valueType <> "Integer" and valueType <> "roInteger" and valueType <> "LongInteger" and valueType <> "roLongInteger" and valueType <> "Float" and valueType <> "roFloat" and valueType <> "Double" and valueType <> "roDouble" then return false
    return (value MOD 1) = 0
end function

sub PublishedCatalogLogDownloadFailure(stage as String, reason as String, httpCode as Integer)
    codeText = "no_disponible"
    if httpCode <> 0 then codeText = httpCode.ToStr()
    PraxiCacheTvLog("descarga fallida | etapa=" + stage + " | motivo=" + reason + " | http=" + codeText)
end sub

function PublishedCatalogFetchText(url as String) as Object
    transfer = CreateObject("roUrlTransfer")
    port = CreateObject("roMessagePort")
    if transfer = invalid or port = invalid
        PublishedCatalogLogDownloadFailure("manifiesto", "objetos_http_no_disponibles", 0)
        return { ok: false, reason: "objetos_http_no_disponibles", httpCode: 0, body: "" }
    end if
    transfer.SetMessagePort(port)
    transfer.SetUrl(url)
    transfer.SetCertificatesFile("common:/certs/ca-bundle.crt")
    transfer.InitClientCertificates()
    if transfer.AsyncGetToString() <> true
        transfer = invalid : port = invalid
        PublishedCatalogLogDownloadFailure("manifiesto", "solicitud_no_iniciada", 0)
        return { ok: false, reason: "solicitud_no_iniciada", httpCode: 0, body: "" }
    end if
    event = wait(10000, port)
    if event = invalid
        transfer.AsyncCancel()
        transfer = invalid : port = invalid
        PublishedCatalogLogDownloadFailure("manifiesto", "tiempo_espera_agotado_10s", 0)
        return { ok: false, reason: "tiempo_espera_agotado_10s", httpCode: 0, body: "" }
    end if
    if Type(event) <> "roUrlEvent"
        transfer.AsyncCancel()
        transfer = invalid : port = invalid : event = invalid
        PublishedCatalogLogDownloadFailure("manifiesto", "evento_tipo_invalido", 0)
        return { ok: false, reason: "evento_tipo_invalido", httpCode: 0, body: "" }
    end if
    if event.GetSourceIdentity() <> transfer.GetIdentity()
        transfer.AsyncCancel()
        transfer = invalid : port = invalid : event = invalid
        PublishedCatalogLogDownloadFailure("manifiesto", "evento_identidad_no_coincidente", 0)
        return { ok: false, reason: "evento_identidad_no_coincidente", httpCode: 0, body: "" }
    end if
    code = event.GetResponseCode()
    body = event.GetString()
    transfer = invalid : port = invalid : event = invalid
    if code <> 200
        PublishedCatalogLogDownloadFailure("manifiesto", "http_no_200", code)
        return { ok: false, reason: "http_no_200", httpCode: code, body: "" }
    end if
    if body = invalid or body = ""
        PublishedCatalogLogDownloadFailure("manifiesto", "cuerpo_vacio", code)
        return { ok: false, reason: "cuerpo_vacio", httpCode: code, body: "" }
    end if
    return { ok: true, reason: "", httpCode: code, body: body }
end function

function PublishedCatalogSafeUrl(value as Dynamic) as Boolean
    if value = invalid then return false
    if Type(value) <> "String" and Type(value) <> "roString" then return false
    url = value.Trim()
    if url = "" or url <> value then return false
    if Instr(1, url, " ") > 0 or Instr(1, url, Chr(10)) > 0 or Instr(1, url, Chr(13)) > 0 then return false
    lowerUrl = LCase(url)
    if Left(lowerUrl, 7) <> "http://" and Left(lowerUrl, 8) <> "https://" then return false
    if Instr(1, lowerUrl, "token=") > 0 or Instr(1, lowerUrl, "access_token=") > 0 then return false
    return true
end function

function PublishedCatalogSafeHeaderValue(value as Dynamic) as Boolean
    if value = invalid then return false
    if Type(value) <> "String" and Type(value) <> "roString" then return false
    textValue = value
    if textValue.Trim() = "" then return false
    if Instr(1, textValue, Chr(10)) > 0 or Instr(1, textValue, Chr(13)) > 0 then return false
    return true
end function

function PublishedCatalogHeaderMap(source as Dynamic) as Object
    result = { ok: false, headers: {}, reason: "headers_tipo_invalido" }
    if source = invalid or Type(source) <> "roAssociativeArray" then return result
    for each rawName in source
        name = LCase(SafeStr(rawName).Trim())
        value = source[rawName]
        if name <> "http-referrer" and name <> "http-user-agent"
            result.reason = "header_no_permitido"
            return result
        end if
        if not PublishedCatalogSafeHeaderValue(value)
            result.reason = "header_valor_invalido"
            return result
        end if
        if name = "http-referrer"
            result.headers["Referer"] = value
        else
            result.headers["User-Agent"] = value
        end if
    end for
    result.ok = true
    result.reason = ""
    return result
end function

function PublishedCatalogArrayAligned(channel as Object, fieldName as String, expectedCount as Integer) as Boolean
    value = channel[fieldName]
    if value = invalid then return true
    if Type(value) <> "roArray" then return false
    return value.Count() = expectedCount
end function

function PublishedCatalogValidateSources(manifest as Object) as Object
    result = { ok: false, reason: "fuentes_invalidas", available: 0 }
    sourceIds = manifest.sourceIds
    sourceMap = manifest.sources
    if sourceIds = invalid or Type(sourceIds) <> "roArray" or sourceMap = invalid or Type(sourceMap) <> "roAssociativeArray" then return result
    if sourceIds.Count() < 3 or sourceIds.Count() > 4 then return result
    hasS1 = false : hasS2 = false
    s1Available = false : s2Available = false
    availableCount = 0
    seenSources = {}
    for each sourceId in sourceIds
        sourceCode = SafeStr(sourceId)
        if not PublishedCatalogSourceAllowed(sourceCode) then return result
        if seenSources.DoesExist(sourceCode) then return result
        seenSources[sourceCode] = true
        if sourceCode = "S1" then hasS1 = true
        if sourceCode = "S2" then hasS2 = true
        source = sourceMap[sourceCode]
        if source <> invalid and source.metrics <> invalid and source.metrics.available = true
            availableCount = availableCount + 1
            if sourceCode = "S1" then s1Available = true
            if sourceCode = "S2" then s2Available = true
        end if
    end for
    result.available = availableCount
    if not hasS1 or not hasS2 or not s1Available or not s2Available then return result
    if availableCount < 3 then return result
    result.ok = true
    result.reason = ""
    return result
end function

function PublishedCatalogSourceAllowed(sourceCode as String) as Boolean
    for each allowedSource in ["S1", "S2", "S3", "S5"]
        if sourceCode = allowedSource then return true
    end for
    return false
end function

function PublishedCatalogValidateManifest(manifest as Object) as Object
    result = { ok: false, reason: "manifiesto_invalido", sourceCount: 0 }
    if manifest = invalid or Type(manifest) <> "roAssociativeArray" then return result
    if not PublishedCatalogInteger(manifest.schemaVersion) or manifest.schemaVersion <> 2 then result.reason = "manifiesto_schema_invalido" : return result
    if not PublishedCatalogInteger(manifest.generatedAtEpoch) or manifest.generatedAtEpoch <= 0 then result.reason = "manifiesto_fecha_invalida" : return result
    generatedText = SafeStr(manifest.generatedAt)
    if Len(generatedText) < 20 or Mid(generatedText, 5, 1) <> "-" or Mid(generatedText, 8, 1) <> "-" or Instr(1, generatedText, "T") = 0 then result.reason = "manifiesto_fecha_textual_invalida" : return result
    if not PublishedCatalogInteger(manifest.catalogBytes) or manifest.catalogBytes <= 0 then result.reason = "manifiesto_bytes_invalidos" : return result
    digestText = LCase(SafeStr(manifest.catalogSha256))
    if Len(digestText) <> 64 then result.reason = "manifiesto_sha_invalido" : return result
    for digestIndex = 1 to Len(digestText)
        if Instr(1, "0123456789abcdef", Mid(digestText, digestIndex, 1)) = 0 then result.reason = "manifiesto_sha_invalido" : return result
    end for
    if manifest.counts = invalid or Type(manifest.counts) <> "roAssociativeArray" then result.reason = "manifiesto_conteo_invalido" : return result
    if not PublishedCatalogInteger(manifest.counts.publicChannels) or manifest.counts.publicChannels <= 0 then result.reason = "manifiesto_conteo_invalido" : return result
    sourceStatus = PublishedCatalogValidateSources(manifest)
    if not sourceStatus.ok then result.reason = sourceStatus.reason : return result
    result.ok = true
    result.reason = ""
    result.sourceCount = sourceStatus.available
    return result
end function

function PublishedCatalogBuildIndexes(channels as Object) as Object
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

function PublishedCatalogValidateAndNormalize(manifest as Object, catalog as Object) as Object
    result = { ok: false, reason: "catalogo_invalido", channelCount: 0, categoryCount: 0, sourceCount: 0 }
    manifestStatus = PublishedCatalogValidateManifest(manifest)
    if not manifestStatus.ok then result.reason = manifestStatus.reason : return result
    if catalog = invalid or Type(catalog) <> "roAssociativeArray" then return result
    if not PublishedCatalogInteger(catalog.schemaVersion) or catalog.schemaVersion <> 2 then result.reason = "catalogo_schema_invalido" : return result
    channels = catalog.channels
    categories = catalog.categories
    if channels = invalid or Type(channels) <> "roArray" or channels.Count() = 0 then result.reason = "canales_invalidos" : return result
    if categories = invalid or Type(categories) <> "roArray" or categories.Count() = 0 then result.reason = "categorias_invalidas" : return result
    if channels.Count() <> manifest.counts.publicChannels then result.reason = "conteo_canales_distinto" : return result
    categoryTotal = 0
    categoryIds = {}
    expectedCategoryCounts = {}
    actualCategoryCounts = {}
    for each category in categories
        if category = invalid or Type(category) <> "roAssociativeArray" then result.reason = "categoria_estructura_invalida" : return result
        if SafeStr(category.id).Trim() = "" or SafeStr(category.label).Trim() = "" then result.reason = "categoria_identidad_invalida" : return result
        if not PublishedCatalogInteger(category.count) or category.count <= 0 then result.reason = "categoria_conteo_invalido" : return result
        categoryId = SafeStr(category.id)
        if categoryIds.DoesExist(categoryId) then result.reason = "categoria_duplicada" : return result
        categoryIds[categoryId] = true
        expectedCategoryCounts[categoryId] = category.count
        actualCategoryCounts[categoryId] = 0
        categoryTotal = categoryTotal + category.count
    end for
    if categoryTotal <> channels.Count() then result.reason = "conteo_categorias_distinto" : return result
    for channelIndex = 0 to channels.Count() - 1
        channel = channels[channelIndex]
        if channel = invalid or Type(channel) <> "roAssociativeArray" then result.reason = "canal_estructura_invalida" : return result
        channelId = SafeStr(channel.id).Trim()
        if channelId = "" or SafeStr(channel.name).Trim() = "" then result.reason = "canal_identidad_invalida" : return result
        if SafeStr(channel.channelCode) <> "DIRECT_MULTI:" + channelId then result.reason = "channel_code_invalido" : return result
        categoryId = SafeStr(channel.categoryName)
        if not categoryIds.DoesExist(categoryId) then result.reason = "categoria_canal_desconocida" : return result
        actualCategoryCounts[categoryId] = actualCategoryCounts[categoryId] + 1
        urls = channel.candidateUrls
        sources = channel.candidateSources
        headersList = channel.candidateHeaders
        if urls = invalid or Type(urls) <> "roArray" or urls.Count() = 0 then result.reason = "alternativas_ausentes" : return result
        if sources = invalid or Type(sources) <> "roArray" or sources.Count() <> urls.Count() then result.reason = "fuentes_desalineadas" : return result
        if headersList = invalid or Type(headersList) <> "roArray" or headersList.Count() <> urls.Count() then result.reason = "cabeceras_desalineadas" : return result
        for each optionalField in ["candidateQualities", "candidateDeclaredSpanish", "candidateDeclaredDual", "candidateSourceNames", "candidateSpanish", "candidateBands", "candidateHeights", "candidateAspectRanks", "candidateElapsed"]
            if not PublishedCatalogArrayAligned(channel, optionalField, urls.Count()) then result.reason = "alternativas_desalineadas" : return result
        end for
        for optionIndex = 0 to urls.Count() - 1
            if not PublishedCatalogSafeUrl(urls[optionIndex]) then result.reason = "url_alternativa_invalida" : return result
            sourceCode = SafeStr(sources[optionIndex])
            if not PublishedCatalogSourceAllowed(sourceCode) then result.reason = "fuente_alternativa_invalida" : return result
            sourceMap = manifest.sources
            sourceEntry = sourceMap[sourceCode]
            if sourceEntry = invalid or sourceEntry.metrics = invalid or sourceEntry.metrics.available <> true then result.reason = "fuente_alternativa_no_disponible" : return result
            headerStatus = PublishedCatalogHeaderMap(headersList[optionIndex])
            if not headerStatus.ok then result.reason = headerStatus.reason : return result
            headersList[optionIndex] = headerStatus.headers
        end for
        channel._popularEditorialKey = SafeStr(channel.popularEditorialKey)
        channel._popularCatalogOrder = channel.popularCatalogOrder
        channel._popularSourceOrder = channel.popularSourceOrder
        channel._popularEntryOrder = channel.popularEntryOrder
        channel._isLocalLive = (channel.isLocalLive = true)
    end for
    for each categoryId in expectedCategoryCounts
        if actualCategoryCounts[categoryId] <> expectedCategoryCounts[categoryId] then result.reason = "conteo_categoria_distinto" : return result
    end for
    result.ok = true
    result.reason = ""
    result.channelCount = channels.Count()
    result.categoryCount = categories.Count()
    result.sourceCount = manifestStatus.sourceCount
    return result
end function

sub PublishedCatalogRunCore()
    manifestUrl = "https://raw.githubusercontent.com/luisehd/Praxi-Datos/publicados/manifiesto.json"
    catalogUrl = "https://raw.githubusercontent.com/luisehd/Praxi-Datos/publicados/catalogo.json"
    tempPath = "cachefs:/praxi_tv_published_download.tmp"
    fs = CreateObject("roFileSystem")
    if fs = invalid
        m.top.result = { ok: false, reason: "filesystem_no_disponible" }
        return
    end if
    if fs.Exists(tempPath) then fs.Delete(tempPath)
    manifestResponse = PublishedCatalogFetchText(manifestUrl)
    if not manifestResponse.ok
        m.top.result = { ok: false, reason: "manifiesto_descarga_fallida", httpCode: manifestResponse.httpCode }
        return
    end if
    manifest = ParseJson(manifestResponse.body)
    manifestResponse = invalid
    if manifest = invalid or Type(manifest) <> "roAssociativeArray"
        m.top.result = { ok: false, reason: "manifiesto_json_invalido" }
        return
    end if
    manifestCheck = PublishedCatalogValidateManifest(manifest)
    if not manifestCheck.ok
        m.top.result = { ok: false, reason: manifestCheck.reason }
        return
    end if
    transfer = CreateObject("roUrlTransfer")
    port = CreateObject("roMessagePort")
    if transfer = invalid or port = invalid
        if fs.Exists(tempPath) then fs.Delete(tempPath)
        PublishedCatalogLogDownloadFailure("catalogo", "objetos_http_no_disponibles", 0)
        m.top.result = { ok: false, reason: "objetos_http_no_disponibles", httpCode: 0 }
        return
    end if
    transfer.SetMessagePort(port)
    transfer.SetUrl(catalogUrl)
    transfer.SetCertificatesFile("common:/certs/ca-bundle.crt")
    transfer.InitClientCertificates()
    if transfer.AsyncGetToFile(tempPath) <> true
        transfer = invalid : port = invalid
        if fs.Exists(tempPath) then fs.Delete(tempPath)
        PublishedCatalogLogDownloadFailure("catalogo", "solicitud_no_iniciada", 0)
        m.top.result = { ok: false, reason: "solicitud_no_iniciada", httpCode: 0 }
        return
    end if
    event = wait(20000, port)
    if event = invalid
        transfer.AsyncCancel()
        transfer = invalid : port = invalid
        if fs.Exists(tempPath) then fs.Delete(tempPath)
        PublishedCatalogLogDownloadFailure("catalogo", "tiempo_espera_agotado_20s", 0)
        m.top.result = { ok: false, reason: "tiempo_espera_agotado_20s", httpCode: 0 }
        return
    end if
    if Type(event) <> "roUrlEvent"
        transfer.AsyncCancel()
        transfer = invalid : port = invalid : event = invalid
        if fs.Exists(tempPath) then fs.Delete(tempPath)
        PublishedCatalogLogDownloadFailure("catalogo", "evento_tipo_invalido", 0)
        m.top.result = { ok: false, reason: "evento_tipo_invalido", httpCode: 0 }
        return
    end if
    if event.GetSourceIdentity() <> transfer.GetIdentity()
        transfer.AsyncCancel()
        transfer = invalid : port = invalid : event = invalid
        if fs.Exists(tempPath) then fs.Delete(tempPath)
        PublishedCatalogLogDownloadFailure("catalogo", "evento_identidad_no_coincidente", 0)
        m.top.result = { ok: false, reason: "evento_identidad_no_coincidente", httpCode: 0 }
        return
    end if
    httpCode = event.GetResponseCode()
    transfer = invalid : port = invalid : event = invalid
    if httpCode <> 200 or fs.Exists(tempPath) <> true
        if fs.Exists(tempPath) then fs.Delete(tempPath)
        failureReason = "http_no_200"
        if httpCode = 200 then failureReason = "archivo_no_creado"
        PublishedCatalogLogDownloadFailure("catalogo", failureReason, httpCode)
        m.top.result = { ok: false, reason: failureReason, httpCode: httpCode }
        return
    end if
    bytes = CreateObject("roByteArray")
    if bytes = invalid or not bytes.ReadFile(tempPath)
        if fs.Exists(tempPath) then fs.Delete(tempPath)
        m.top.result = { ok: false, reason: "catalogo_lectura_binaria_fallida" }
        return
    end if
    actualBytes = bytes.Count()
    if actualBytes <> manifest.catalogBytes
        bytes = invalid
        if fs.Exists(tempPath) then fs.Delete(tempPath)
        m.top.result = { ok: false, reason: "catalogo_tamano_distinto", expectedBytes: manifest.catalogBytes, actualBytes: actualBytes }
        return
    end if
    digest = CreateObject("roEVPDigest")
    if digest = invalid or digest.Setup("sha256") <> 0
        bytes = invalid
        if fs.Exists(tempPath) then fs.Delete(tempPath)
        m.top.result = { ok: false, reason: "sha256_no_disponible" }
        return
    end if
    actualSha = LCase(SafeStr(digest.Process(bytes)))
    bytes = invalid
    expectedSha = LCase(SafeStr(manifest.catalogSha256))
    if actualSha <> expectedSha
        if fs.Exists(tempPath) then fs.Delete(tempPath)
        m.top.result = { ok: false, reason: "catalogo_sha256_distinto" }
        return
    end if
    catalogText = ReadAsciiFile(tempPath)
    if fs.Exists(tempPath) then fs.Delete(tempPath)
    if catalogText = ""
        m.top.result = { ok: false, reason: "catalogo_texto_vacio" }
        return
    end if
    catalog = ParseJson(catalogText)
    catalogText = invalid
    if catalog = invalid or Type(catalog) <> "roAssociativeArray"
        m.top.result = { ok: false, reason: "catalogo_json_invalido" }
        return
    end if
    catalogCheck = PublishedCatalogValidateAndNormalize(manifest, catalog)
    if not catalogCheck.ok
        catalog = invalid
        m.top.result = { ok: false, reason: catalogCheck.reason }
        return
    end if
    indexes = PublishedCatalogBuildIndexes(catalog.channels)
    m.top.result = {
        ok: true, motivo: "", reason: "", channels: catalog.channels, categories: catalog.categories,
        channelIndexes: indexes, catalog: catalog,
        generatedAtEpoch: manifest.generatedAtEpoch,
        expiresAtEpoch: manifest.generatedAtEpoch + 691200,
        lastCheckEpoch: 0,
        generatedAt: SafeStr(manifest.generatedAt),
        sha256: expectedSha, catalogSha256: expectedSha,
        bytes: actualBytes, catalogBytes: actualBytes,
        channelCount: catalogCheck.channelCount,
        categoryCount: catalogCheck.categoryCount,
        sourceCount: catalogCheck.sourceCount,
        praxiMainSha: SafeStr(manifest.praxiMainSha)
    }
end sub

sub runPublishedCatalog()
    PublishedCatalogRunCore()
    rawResult = m.top.result
    ok = (rawResult <> invalid and rawResult.ok = true)
    reason = "resultado_invalido"
    if rawResult <> invalid
        reason = SafeStr(rawResult.motivo)
        if reason = "" then reason = SafeStr(rawResult.reason)
    end if
    channels = [] : categories = [] : indexes = {}
    generated = 0 : expires = 0 : lastCheck = 0 : bytes = 0 : sha = ""
    if ok
        if rawResult.channels <> invalid then channels = rawResult.channels
        if rawResult.categories <> invalid then categories = rawResult.categories
        if rawResult.channelIndexes <> invalid then indexes = rawResult.channelIndexes
        generated = Int(rawResult.generatedAtEpoch)
        expires = Int(rawResult.expiresAtEpoch)
        lastCheck = Int(rawResult.lastCheckEpoch)
        bytes = Int(rawResult.bytes)
        sha = SafeStr(rawResult.sha256)
        reason = ""
    end if
    m.top.result = {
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
end sub
