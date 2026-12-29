sub init()
    m.top.functionName = "runLiveCatalogCache"
end sub

function LiveCatalogCacheInt(value as Dynamic) as Integer
    if value = invalid then return 0
    return Int(Val(SafeStr(value)))
end function

function LiveCatalogCachePath() as String
    return "cachefs:/praxi_tv_catalog_cache.json"
end function

function LiveCatalogCacheCloneChannel(channel as Object) as Object
    if channel = invalid then return invalid
    copied = {}
    fields = [
        "id", "name", "tvgId", "tvgName", "tvgCountry", "tvgLanguage", "logo", "groupTitle", "categoryName", "group", "category",
        "candidateUrls", "candidateHeaders", "candidateQualities", "candidateSources",
        "candidateDeclaredSpanish", "candidateDeclaredDual", "candidateSourceNames", "restricted",
        "channelCode", "countryCode", "sourceName", "sourceNames", "spanishTag", "isPopularFill",
        "_isLocalLive", "_popularCatalogOrder", "_popularSourceOrder", "_popularEntryOrder",
        "_popularEditorialKey", "showIconUrl", "posterUrl"
    ]
    for each fieldName in fields
        if channel[fieldName] <> invalid then copied[fieldName] = channel[fieldName]
    end for
    return copied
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

sub LiveCatalogCacheRead()
    path = LiveCatalogCachePath()
    fs = CreateObject("roFileSystem")
    if fs = invalid
        m.top.result = { ok: false, exists: false, reason: "filesystem_no_disponible" }
        return
    end if
    if fs.Exists(path) <> true
        backupPath = "cachefs:/praxi_tv_catalog_cache.bak"
        if fs.Exists(backupPath) = true
            path = backupPath
        else
            m.top.result = { ok: false, exists: false, reason: "ausente" }
            return
        end if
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
    raw = invalid
    if type(parsed) <> "roAssociativeArray"
        m.top.result = { ok: false, exists: true, reason: "json_corrupto", bytes: bytes, readMs: readMs, parseMs: parseMs }
        return
    end if
    if LiveCatalogCacheInt(parsed.schemaVersion) <> m.top.schemaVersion
        m.top.result = { ok: false, exists: true, reason: "schema_incompatible", bytes: bytes, readMs: readMs, parseMs: parseMs }
        return
    end if
    if SafeStr(parsed.sourcesFingerprint) <> SafeStr(m.top.sourcesFingerprint)
        m.top.result = { ok: false, exists: true, reason: "huella_fuentes_distinta", bytes: bytes, readMs: readMs, parseMs: parseMs }
        return
    end if
    parsedGenerated = LiveCatalogCacheInt(parsed.generatedAtEpoch)
    parsedExpires = LiveCatalogCacheInt(parsed.expiresAtEpoch)
    if parsedGenerated <= 0 or parsedExpires <> parsedGenerated + 43200
        m.top.result = { ok: false, exists: true, reason: "sellado_temporal_invalido", bytes: bytes, readMs: readMs, parseMs: parseMs }
        return
    end if
    channels = parsed.channels
    categories = parsed.categories
    if type(channels) <> "roArray" or type(categories) <> "roArray" or channels.Count() = 0 or categories.Count() = 0
        m.top.result = { ok: false, exists: true, reason: "estructura_catalogo_invalida", bytes: bytes, readMs: readMs, parseMs: parseMs }
        return
    end if
    indexes = LiveCatalogCacheBuildIndexes(channels)
    generatedAt = Int(parsed.generatedAtEpoch)
    generatedCdmx = SafeStr(parsed.generatedAtCdmx)
    parsed = invalid
    m.top.result = {
        ok: true, exists: true, reason: "",
        schemaVersion: m.top.schemaVersion,
        sourcesFingerprint: m.top.sourcesFingerprint,
        generatedAtEpoch: generatedAt,
        generatedAtCdmx: generatedCdmx,
        channels: channels, categories: categories, channelIndexes: indexes,
        bytes: bytes, readMs: readMs, parseMs: parseMs,
        channelCount: channels.Count(), categoryCount: categories.Count()
    }
end sub

sub LiveCatalogCacheWrite()
    catalog = m.top.catalog
    if catalog = invalid or type(catalog.channels) <> "roArray" or type(catalog.categories) <> "roArray" or catalog.channels.Count() = 0 or catalog.categories.Count() = 0
        m.top.result = { ok: false, reason: "catalogo_vacio_o_invalido" }
        return
    end if
    epoch = Int(m.top.generatedAtEpoch)
    if epoch <= 0 or SafeStr(m.top.generatedAtCdmx) = ""
        m.top.result = { ok: false, reason: "sin_hora_internet" }
        return
    end if
    safeChannels = []
    for each channel in catalog.channels
        safe = LiveCatalogCacheCloneChannel(channel)
        if safe <> invalid then safeChannels.Push(safe)
    end for
    document = {
        schemaVersion: m.top.schemaVersion,
        generatedAtEpoch: epoch,
        expiresAtEpoch: epoch + 43200,
        generatedAtCdmx: SafeStr(m.top.generatedAtCdmx),
        sourcesFingerprint: SafeStr(m.top.sourcesFingerprint),
        categories: catalog.categories,
        channels: safeChannels
    }
    json = FormatJson(document)
    document = invalid
    if json = invalid or json = ""
        m.top.result = { ok: false, reason: "serializacion_fallida" }
        return
    end if
    path = LiveCatalogCachePath()
    tempPath = "cachefs:/praxi_tv_catalog_cache.tmp"
    backupPath = "cachefs:/praxi_tv_catalog_cache.bak"
    fs = CreateObject("roFileSystem")
    if fs = invalid
        m.top.result = { ok: false, reason: "filesystem_no_disponible" }
        return
    end if
    if fs.Exists(tempPath) then fs.Delete(tempPath)
    wrote = WriteAsciiFile(tempPath, json)
    if not wrote
        m.top.result = { ok: false, reason: "escritura_temporal_fallida", bytes: Len(json) }
        json = invalid
        return
    end if
    verifyText = ReadAsciiFile(tempPath)
    verify = ParseJson(verifyText)
    validTemp = (verify <> invalid and type(verify) = "roAssociativeArray" and LiveCatalogCacheInt(verify.schemaVersion) = m.top.schemaVersion and LiveCatalogCacheInt(verify.generatedAtEpoch) = epoch and LiveCatalogCacheInt(verify.expiresAtEpoch) = epoch + 43200 and SafeStr(verify.sourcesFingerprint) = SafeStr(m.top.sourcesFingerprint) and SafeStr(verify.generatedAtCdmx) = SafeStr(m.top.generatedAtCdmx) and type(verify.channels) = "roArray" and verify.channels.Count() = safeChannels.Count() and type(verify.categories) = "roArray" and verify.categories.Count() = catalog.categories.Count())
    verifyText = invalid
    verify = invalid
    if not validTemp
        fs.Delete(tempPath)
        m.top.result = { ok: false, reason: "verificacion_temporal_fallida", bytes: Len(json) }
        json = invalid
        return
    end if
    hadOld = (fs.Exists(path) = true)
    hadBackup = (fs.Exists(backupPath) = true)
    if hadOld
        if hadBackup then fs.Delete(backupPath)
        if not MoveFile(path, backupPath)
            fs.Delete(tempPath)
            m.top.result = { ok: false, reason: "respaldo_anterior_fallido", bytes: Len(json) }
            json = invalid
            return
        end if
    end if
    moved = MoveFile(tempPath, path)
    if not moved
        restored = false
        if hadOld then restored = MoveFile(backupPath, path)
        if not restored and hadOld then restored = CopyFile(backupPath, path)
        if fs.Exists(tempPath) then fs.Delete(tempPath)
        m.top.result = { ok: false, reason: "sustitucion_fallida", bytes: Len(json), respaldoConservado: (fs.Exists(backupPath) = true) }
        json = invalid
        return
    end if
    if (hadOld or hadBackup) and fs.Exists(backupPath) then fs.Delete(backupPath)
    m.top.result = { ok: true, bytes: Len(json), channels: safeChannels.Count(), categories: catalog.categories.Count(), generatedAtEpoch: epoch }
    json = invalid
    safeChannels = invalid
    catalog = invalid
end sub

sub runLiveCatalogCache()
    action = LCase(SafeStr(m.top.action))
    if action = "write"
        LiveCatalogCacheWrite()
    else
        LiveCatalogCacheRead()
    end if
end sub
