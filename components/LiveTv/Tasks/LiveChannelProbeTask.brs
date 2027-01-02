' Compara alternativas por idioma propio, prioridad de fuente, latencia exacta, resolución y calidad.
' Tras el primer veredicto válido espera 1 s por las demás alternativas; sin válidas, el límite es 5 s.
' Las URLs no HLS y fallidas se conservan como respaldo.
sub init()
    m.top.functionName = "runLiveChannelProbe"
end sub

function LiveProbeSafeCandidateHeaders(sourceHeaders as Dynamic) as Object
    result = {}
    if sourceHeaders = invalid or Type(sourceHeaders) <> "roAssociativeArray" then return result
    for each rawName in sourceHeaders
        key = LCase(SafeProbeString(rawName).Trim())
        rawValue = sourceHeaders[rawName]
        if Type(rawValue) <> "String" and Type(rawValue) <> "roString" then continue for
        value = rawValue
        if value.Trim() = "" or Len(value) > 2048 then continue for
        if Instr(1, value, Chr(10)) > 0 or Instr(1, value, Chr(13)) > 0 then continue for
        if key = "user-agent" or key = "http-user-agent"
            result["User-Agent"] = value
        else if key = "referer" or key = "referrer" or key = "http-referrer" or key = "http-referer"
            result["Referer"] = value
        end if
    end for
    return result
end function

function SafeProbeString(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function

sub runLiveChannelProbe()
    urls = m.top.candidateUrls
    if urls = invalid or urls.Count() = 0
        urls = []
        if SafeProbeString(m.top.url) <> "" then urls.Push(SafeProbeString(m.top.url))
    end if
    result = { seq: SafeProbeString(m.top.seq), generation: m.top.generation, show: false, reason: "", orderedIndexes: [], successfulIndexes: [], spanishIndexes: [], timedOutIndexes: [], cancelledIndexes: [], elapsedByIndex: {}, heightByIndex: {}, aspectRankByIndex: {}, aspectStateByIndex: {}, aspectWidthByIndex: {}, aspectHeightByIndex: {}, aspectRatioByIndex: {}, aspectVariantCountByIndex: {}, aspectResolutionsByIndex: {}, aspectHttpByIndex: {}, aspectTruncatedByIndex: {}, aspectCodecByIndex: {}, aspectReasonByIndex: {}, bestBand: 3, bestSpanish: false, bestHeight: 0, diag: [] }
    if urls.Count() = 0
        result.reason = "url"
        m.top.result = result
        return
    end if
    port = CreateObject("roMessagePort")
    if port = invalid
        result.reason = "red"
        m.top.result = result
        return
    end if
    transfers = []
    pending = {}
    successful = []
    failedIndexes = []
    qualities = m.top.candidateQualities
    if qualities = invalid then qualities = []
    candidateHeaders = m.top.candidateHeaders
    firstReason = ""
    sources = m.top.candidateSources
    if sources = invalid then sources = []
    declaredSpanish = m.top.candidateDeclaredSpanish
    declaredDual = m.top.candidateDeclaredDual
    aspectPolicy = (m.top.aspectPolicy = true)
    diagItems = []
    for diagIndex = 0 to urls.Count() - 1
        diagItems.Push("")
        diagKey = diagIndex.ToStr()
        result.aspectStateByIndex[diagKey] = "unknown"
        result.aspectWidthByIndex[diagKey] = 0
        result.aspectHeightByIndex[diagKey] = 0
        result.aspectRatioByIndex[diagKey] = 0.0
        result.aspectVariantCountByIndex[diagKey] = 0
        result.aspectResolutionsByIndex[diagKey] = "--"
        result.aspectHttpByIndex[diagKey] = "sin_respuesta"
        result.aspectTruncatedByIndex[diagKey] = false
        result.aspectReasonByIndex[diagKey] = "sin_resolucion"
    end for
    retryIndexes = m.top.candidateRetryIndexes
    retryOnly = false
    if retryIndexes <> invalid then retryOnly = retryIndexes.Count() > 0
    probeIndexes = []
    if retryOnly
        for each retryIndex in retryIndexes
            if retryIndex >= 0 and retryIndex < urls.Count() then probeIndexes.Push(retryIndex)
        end for
    else
        for probeIndex = 0 to urls.Count() - 1
            probeIndexes.Push(probeIndex)
        end for
    end if
    for each index in probeIndexes
        url = SafeProbeString(urls[index]).Trim()
        if Left(LCase(url), 7) <> "http://" and Left(LCase(url), 8) <> "https://"
            failedIndexes.Push(index)
            if firstReason = "" then firstReason = "url"
        else
            transfer = CreateObject("roUrlTransfer")
            if transfer = invalid
                failedIndexes.Push(index)
                if firstReason = "" then firstReason = "red"
            else
                transfer.SetUrl(url)
                transfer.SetMessagePort(port)
                requestHeaders = {}
                if candidateHeaders <> invalid and index < candidateHeaders.Count()
                    if type(candidateHeaders[index]) = "roAssociativeArray" then requestHeaders = candidateHeaders[index]
                end if
                requestHeaders = LiveProbeSafeCandidateHeaders(requestHeaders)
                if not LiveProbeHasHeader(requestHeaders, "User-Agent")
                    transfer.AddHeader("User-Agent", "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36")
                end if
                if not LiveProbeHasHeader(requestHeaders, "Accept")
                    transfer.AddHeader("Accept", "application/vnd.apple.mpegurl, */*")
                end if
                if not LiveProbeHasHeader(requestHeaders, "Range")
                    transfer.AddHeader("Range", "bytes=0-4095")
                end if
                for each headerName in requestHeaders
                    headerValue = SafeProbeString(requestHeaders[headerName])
                    if SafeProbeString(headerName).Trim() <> "" and headerValue <> ""
                        transfer.AddHeader(SafeProbeString(headerName).Trim(), headerValue)
                    end if
                end for
                transfer.SetCertificatesFile("common:/certs/ca-bundle.crt")
                transfer.InitClientCertificates()
                transfers.Push(transfer)
                if transfer.AsyncGetToString()
                    pending[transfer.GetIdentity().ToStr()] = index
                else
                    failedIndexes.Push(index)
                    if firstReason = "" then firstReason = "red"
                end if
            end if
        end if
    end for
    timer = CreateObject("roTimespan")
    timer.Mark()
    remaining = pending.Count()
    firstValidAt = -1
    while remaining > 0
        ' Tras el primer veredicto válido se esperan 1 s más por las demás alternativas; sin válidas, el límite es 5 s.
        limitMs = 5000
        if SafeProbeString(m.top.seq) = "ASPECT_PREFLIGHT" then limitMs = 1800
        if firstValidAt >= 0 and firstValidAt + 1000 < limitMs then limitMs = firstValidAt + 1000
        remainingMs = limitMs - timer.TotalMilliseconds()
        if remainingMs <= 0 then exit while
        msg = wait(remainingMs, port)
        if type(msg) = "roUrlEvent"
            identity = msg.GetSourceIdentity().ToStr()
            if pending.DoesExist(identity)
                index = pending[identity]
                pending.Delete(identity)
                remaining = remaining - 1
                code = msg.GetResponseCode()
                if code = 200 or code = 206 or code = 301 or code = 302
                    body = msg.GetString()
                    sourceSpanish = (m.top.spanishTag = true)
                    if declaredSpanish <> invalid and index < declaredSpanish.Count() then sourceSpanish = (declaredSpanish[index] = true)
                    sourceDual = false
                    if declaredDual <> invalid and index < declaredDual.Count() then sourceDual = (declaredDual[index] = true)
                    verdict = LiveProbeVerdict(body, sourceSpanish, sourceDual, aspectPolicy)
                    outcome = "ok"
                    if not verdict.show then outcome = verdict.reason
                    readCut = LiveProbeReadWasTruncated(msg, body)
                    aspectInfo = LiveProbeAspectManifest(body, readCut, aspectPolicy)
                    aspectKey = index.ToStr()
                    result.aspectStateByIndex[aspectKey] = aspectInfo.state
                    result.aspectWidthByIndex[aspectKey] = aspectInfo.width
                    result.aspectHeightByIndex[aspectKey] = aspectInfo.height
                    result.aspectRatioByIndex[aspectKey] = aspectInfo.ratio
                    result.aspectVariantCountByIndex[aspectKey] = aspectInfo.variants
                    result.aspectResolutionsByIndex[aspectKey] = aspectInfo.resolutions
                    result.aspectHttpByIndex[aspectKey] = code.ToStr()
                    result.aspectTruncatedByIndex[aspectKey] = readCut
                    result.aspectCodecByIndex[aspectKey] = aspectInfo.codecs
                    result.aspectReasonByIndex[aspectKey] = aspectInfo.reason
                    diagItems[index] = LiveProbeDiagText(index, sources, LiveProbeAudioLangSummary(body), outcome, readCut)
                    if verdict.show
                        elapsedMs = timer.TotalMilliseconds()
                        if firstValidAt < 0 then firstValidAt = elapsedMs
                        successful.Push({ index: index, elapsed: elapsedMs, band: LiveProbeLatencyBand(elapsedMs), quality: LiveProbeQualityRank(qualities, index), spanish: (verdict.spanishConfirmed = true), height: LiveProbeMaxHeight(body), aspectRank: verdict.aspectRank })
                    else
                        failedIndexes.Push(index)
                        if firstReason = "" then firstReason = verdict.reason
                    end if
                else
                    result.aspectHttpByIndex[index.ToStr()] = code.ToStr()
                    diagItems[index] = LiveProbeDiagText(index, sources, "--", "http" + code.ToStr())
                    failedIndexes.Push(index)
                    if firstReason = "" then firstReason = "red"
                end if
            end if
        end if
    end while
    for each transfer in transfers
        identity = transfer.GetIdentity().ToStr()
        if pending.DoesExist(identity) then transfer.AsyncCancel()
    end for
    for each identity in pending
        pendingIndex = pending[identity]
        result.aspectHttpByIndex[pendingIndex.ToStr()] = "tiempo"
        failedIndexes.Push(pendingIndex)
        if successful.Count() > 0
            ' Cierre temprano: la alternativa no se verificó, pero el canal ya tiene una válida; no cuenta como sin respuesta.
            diagItems[pendingIndex] = LiveProbeDiagText(pendingIndex, sources, "--", "cancelada")
            result.cancelledIndexes.Push(pendingIndex)
        else
            diagItems[pendingIndex] = LiveProbeDiagText(pendingIndex, sources, "--", "tiempo")
            result.timedOutIndexes.Push(pendingIndex)
            if firstReason = "" then firstReason = "tiempo"
        end if
    end for
    bestElapsed = -1.0
    bestHeight = 0
    for each measured in successful
        if measured.elapsed >= 0 and (bestElapsed < 0 or measured.elapsed < bestElapsed) then bestElapsed = measured.elapsed
        if measured.height > bestHeight then bestHeight = measured.height
    end for
    for each measured in successful
        sourceCode = "--"
        if measured.index >= 0 and measured.index < sources.Count() then sourceCode = SafeProbeString(sources[measured.index])
        measured.priority = LiveProbePriorityTier(measured.spanish, sourceCode, measured.elapsed, measured.height, bestElapsed, bestHeight)
    end for
    for i = 0 to successful.Count() - 1
        for j = i + 1 to successful.Count() - 1
            if LiveProbeRankBetter(successful[j], successful[i])
                swap = successful[i]
                successful[i] = successful[j]
                successful[j] = swap
            end if
        end for
    end for
    for each item in successful
        result.orderedIndexes.Push(item.index)
        result.successfulIndexes.Push(item.index)
        if item.spanish then result.spanishIndexes.Push(item.index)
        result.elapsedByIndex[item.index.ToStr()] = item.elapsed
        result.heightByIndex[item.index.ToStr()] = item.height
        result.aspectRankByIndex[item.index.ToStr()] = item.aspectRank
    end for
    if successful.Count() > 0
        result.bestBand = successful[0].band
        result.bestSpanish = successful[0].spanish
        result.bestHeight = successful[0].height
    end if
    for i = 0 to failedIndexes.Count() - 1
        for j = i + 1 to failedIndexes.Count() - 1
            if LiveProbeQualityRank(qualities, failedIndexes[j]) < LiveProbeQualityRank(qualities, failedIndexes[i])
                swapIndex = failedIndexes[i]
                failedIndexes[i] = failedIndexes[j]
                failedIndexes[j] = swapIndex
            end if
        end for
    end for
    for each index in failedIndexes
        result.orderedIndexes.Push(index)
    end for
    result.show = (successful.Count() > 0)
    if not result.show
        result.reason = firstReason
        if result.reason = "" then result.reason = "red"
    end if
    for diagPos = 0 to diagItems.Count() - 1
        if diagItems[diagPos] = "" and not retryOnly then diagItems[diagPos] = LiveProbeDiagText(diagPos, sources, "--", "sin-sondeo")
        if diagItems[diagPos] <> "" then result.diag.Push(diagItems[diagPos])
    end for
    m.top.result = result
end sub

function LiveProbeHasHeader(headers as Object, target as String) as Boolean
    if type(headers) <> "roAssociativeArray" then return false
    targetName = LCase(target.Trim())
    for each headerName in headers
        if LCase(SafeProbeString(headerName).Trim()) = targetName then return true
    end for
    return false
end function

function LiveProbeQualityRank(qualities as Object, index as Integer) as Integer
    if qualities = invalid or index < 0 or index >= qualities.Count() then return 2
    quality = LCase(SafeProbeString(qualities[index]))
    if quality = "hd" then return 0
    if quality = "sd" then return 1
    return 2
end function

' Prioridad lexicográfica de las diez reglas de alternativas.
function LiveProbePriorityTier(spanish as Boolean, source as String, elapsed as Float, height as Integer, bestElapsed as Float, bestHeight as Integer) as Integer
    bestLatency = (bestElapsed >= 0 and elapsed >= 0 and elapsed = bestElapsed)
    bestResolution = (bestHeight > 0 and height > 0 and height = bestHeight)
    if spanish and bestLatency and bestResolution then return 1
    if spanish and bestLatency then return 2
    if spanish and bestResolution then return 3
    if spanish then return 4
    if source = "S2" then return 5
    if source = "S4" then return 6
    if bestLatency and bestResolution then return 7
    if bestLatency then return 8
    if bestResolution then return 9
    return 10
end function

function LiveProbeRankBetter(a as Object, b as Object) as Boolean
    if a.priority <> b.priority then return a.priority < b.priority
    if a.aspectRank <> b.aspectRank then return a.aspectRank < b.aspectRank
    if a.elapsed >= 0 and b.elapsed < 0 then return true
    if a.elapsed < 0 and b.elapsed >= 0 then return false
    if a.elapsed >= 0 and b.elapsed >= 0 and a.elapsed <> b.elapsed then return a.elapsed < b.elapsed
    if a.height <> b.height then return a.height > b.height
    if a.quality <> b.quality then return a.quality < b.quality
    return a.index < b.index
end function

' Bandas de latencia del sondeo: rápida menos de 800 ms, media menos de 2000 ms, lenta el resto.
function LiveProbeLatencyBand(elapsedMs as Float) as Integer
    if elapsedMs < 800 then return 0
    if elapsedMs < 2000 then return 1
    return 2
end function

' Altura máxima declarada en RESOLUTION dentro de los bytes leídos; 0 si no declara.
function LiveProbeMaxHeight(body as String) as Integer
    resRegex = CreateObject("roRegex", "RESOLUTION=\d+x(\d+)", "i")
    maxHeight = 0
    for each rawLine in body.Split(chr(10))
        matches = resRegex.Match(rawLine)
        if matches <> invalid and matches.Count() > 1
            height = matches[1].ToInt()
            if height > maxHeight then maxHeight = height
        end if
    end for
    return maxHeight
end function

function LiveProbeVerdict(body as String, sourceSpanish = false as Boolean, sourceDual = false as Boolean, aspectPolicy = false as Boolean) as Object
    verdict = { show: true, reason: "", spanishConfirmed: sourceSpanish, aspectRank: 1 }
    if Instr(1, body, "#EXT-X-STREAM-INF") = 0 then return verdict
    audioTrackCount = LiveProbeAudioTrackCount(body)
    audioHasSpanish = LiveProbeAudioHasSpanish(body)
    effectiveSourceSpanish = sourceSpanish
    if sourceDual and audioTrackCount > 0 and not audioHasSpanish then effectiveSourceSpanish = false
    if LiveProbeAudioIsEnglishOnly(body) and not effectiveSourceSpanish and not sourceDual
        verdict.show = false
        verdict.reason = "audio-ingles"
        return verdict
    end if
    verdict.spanishConfirmed = (effectiveSourceSpanish or audioHasSpanish)
    codecRegex = CreateObject("roRegex", "CODECS=""([^""]+)""", "i")
    variants = 0
    declared = 0
    hasVideo = false
    hasAudio = false
    resolvedVariants = 0
    validAspectVariants = 0
    for each rawLine in body.Split(chr(10))
        line = rawLine.Trim()
        if Instr(1, line, "#EXT-X-STREAM-INF") = 1
            variants = variants + 1
            if not aspectPolicy
                ratio = LiveProbeResolutionRatio(line)
                if ratio > 0
                    resolvedVariants = resolvedVariants + 1
                    if ratio >= 1.7777 and ratio <= 2.40
                        validAspectVariants = validAspectVariants + 1
                    end if
                end if
            end if
            matches = codecRegex.Match(line)
            if matches <> invalid and matches.Count() > 1
                declared = declared + 1
                codecs = LCase(matches[1])
                if LiveProbeHasAny(codecs, ["avc1", "avc3", "hvc1", "hev1", "vp09", "av01", "mp4v"]) then hasVideo = true
                if LiveProbeHasAny(codecs, ["mp4a", "ac-3", "ec-3", "ac-4", "opus", "flac"]) then hasAudio = true
            end if
        end if
    end for
    if variants > 0 and declared = variants
        if not hasVideo
            verdict.show = false
            verdict.reason = "sin-video"
        else if not hasAudio
            verdict.show = false
            verdict.reason = "sin-audio"
        end if
    end if
    if not aspectPolicy
        if verdict.show and resolvedVariants > 0 and validAspectVariants = 0
            verdict.show = false
            verdict.reason = "formato-no-valido"
        else if verdict.show and validAspectVariants > 0
            verdict.aspectRank = 0
        end if
    end if
    return verdict
end function

function LiveProbeHasAny(text as String, codes as Object) as Boolean
    for each code in codes
        if Instr(1, text, code) > 0 then return true
    end for
    return false
end function

' Relación ancho/alto de la RESOLUTION declarada en una variante; 0 si no la declara.
function LiveProbeResolutionRatio(line as String) as Float
    resRegex = CreateObject("roRegex", "RESOLUTION=(\d+)x(\d+)", "i")
    matches = resRegex.Match(line)
    if matches = invalid or matches.Count() < 3 then return 0.0
    resWidth = matches[1].ToInt()
    resHeight = matches[2].ToInt()
    if resWidth <= 0 or resHeight <= 0 then return 0.0
    return (resWidth * 1.0) / resHeight
end function


' Clasifica todas las variantes HLS declaradas y conserva el diagnóstico incluso si la lectura fue truncada.
' Una alternativa solo es narrow cuando la respuesta está completa y todas las variantes son inequívocamente estrechas.
function LiveProbeAspectManifest(body as String, readCut as Boolean, aspectPolicy = false as Boolean) as Object
    info = { state: "unknown", width: 0, height: 0, ratio: 0.0, variants: 0, resolutions: "--", codecs: "no_declarado", reason: "sin_resolucion" }
    if Instr(1, body, "#EXT-X-STREAM-INF") = 0 then return info
    resolutionRegex = CreateObject("roRegex", "RESOLUTION=(\d+)x(\d+)", "i")
    codecRegex = invalid
    if aspectPolicy then codecRegex = CreateObject("roRegex", "CODECS=""([^""]+)""", "i")
    missing = 0
    ambiguous = 0
    narrow = 0
    valid = 0
    wide = 0
    representativeSet = false
    for each rawLine in body.Split(chr(10))
        line = rawLine.Trim()
        if Instr(1, line, "#EXT-X-STREAM-INF") = 1
            info.variants = info.variants + 1
            if aspectPolicy
                codecMatches = codecRegex.Match(line)
                if codecMatches <> invalid and codecMatches.Count() > 1
                    if info.codecs = "no_declarado" then info.codecs = codecMatches[1] else info.codecs = info.codecs + ";" + codecMatches[1]
                end if
            end if
            matches = resolutionRegex.Match(line)
            if matches = invalid or matches.Count() < 3
                missing = missing + 1
                if info.resolutions = "--"
                    info.resolutions = "sin_RESOLUTION"
                else
                    info.resolutions = info.resolutions + ",sin_RESOLUTION"
                end if
            else
                width = matches[1].ToInt()
                height = matches[2].ToInt()
                resolutionText = width.ToStr() + "x" + height.ToStr()
                if info.resolutions = "--"
                    info.resolutions = resolutionText
                else
                    info.resolutions = info.resolutions + "," + resolutionText
                end if
                if width <= 0 or height <= 0
                    missing = missing + 1
                else if LiveProbeIsAmbiguousSd(width, height)
                    ambiguous = ambiguous + 1
                    if not representativeSet
                        info.width = width
                        info.height = height
                    end if
                else
                    ratio = (width * 1.0) / height
                    if not representativeSet
                        info.width = width
                        info.height = height
                        info.ratio = ratio
                        representativeSet = true
                    end if
                    if ratio < 1.7777
                        narrow = narrow + 1
                    else if ratio <= 2.40
                        valid = valid + 1
                    else
                        wide = wide + 1
                    end if
                end if
            end if
        end if
    end for
    if info.variants = 0 then return info
    if aspectPolicy
        ' RESOLUTION solo aporta dimensiones codificadas; sin SAR no constituye un DAR confiable.
        info.state = "unknown"
        info.reason = "dar_no_confiable_sin_sar"
        return info
    end if
    if readCut
        if narrow + valid + wide + ambiguous + missing > 0 then info.state = "mixed"
        return info
    end if
    if missing > 0 or ambiguous > 0
        if narrow + valid + wide > 0 then info.state = "mixed"
        return info
    end if
    if narrow = info.variants
        info.state = "narrow"
    else if valid = info.variants
        info.state = "valid"
    else if wide = info.variants
        info.state = "wide"
    else
        info.state = "mixed"
    end if
    return info
end function

function LiveProbeIsAmbiguousSd(width as Integer, height as Integer) as Boolean
    if width = 720 and height = 480 then return true
    if width = 704 and height = 480 then return true
    if width = 720 and height = 576 then return true
    if width = 704 and height = 576 then return true
    return false
end function

function LiveProbeAudioTrackCount(body as String) as Integer
    count = 0
    for each rawLine in body.Split(chr(10))
        line = rawLine.Trim()
        if Instr(1, UCase(line), "#EXT-X-MEDIA:") = 1 and Instr(1, UCase(line), "TYPE=AUDIO") > 0 then count = count + 1
    end for
    return count
end function

' Oculta un manifiesto maestro cuyas pistas declaradas son todas inglesas.
' Una etiqueta dual ambigua no se considera una pista española.
function LiveProbeAudioIsEnglishOnly(body as String) as Boolean
    audioTracks = 0
    englishTracks = 0
    for each rawLine in body.Split(chr(10))
        line = rawLine.Trim()
        if Instr(1, UCase(line), "#EXT-X-MEDIA:") = 1 and Instr(1, UCase(line), "TYPE=AUDIO") > 0
            audioTracks = audioTracks + 1
            effective = LiveProbeAudioEffectiveLang(LiveProbeMediaAttribute(line, "LANGUAGE"), LiveProbeMediaAttribute(line, "NAME"))
            slash = Instr(1, effective, "/")
            if slash > 0 then effective = Left(effective, slash - 1)
            if LiveProbeLanguageFamily(effective) = "en" then englishTracks = englishTracks + 1
        end if
    end for
    return audioTracks > 0 and englishTracks = audioTracks
end function

' Diagnóstico: código primario de idioma de cada pista de audio declarada (sin nombres ni URLs).
' Una lista de medios sin manifiesto maestro no declara idioma de audio.
function LiveProbeAudioLangSummary(body as String) as String
    if Instr(1, body, "#EXT-X-STREAM-INF") = 0 then return "lista-medios"
    langs = ""
    count = 0
    for each rawLine in body.Split(chr(10))
        line = rawLine.Trim()
        if Instr(1, UCase(line), "#EXT-X-MEDIA:") = 1 and Instr(1, UCase(line), "TYPE=AUDIO") > 0
            code = LiveProbeAudioEffectiveLang(LiveProbeMediaAttribute(line, "LANGUAGE"), LiveProbeMediaAttribute(line, "NAME"))
            if langs <> "" then langs = langs + "+"
            langs = langs + code
            count = count + 1
        end if
    end for
    if count = 0 then return "sin-audio-declarado"
    return langs
end function

' Código primario de idioma (es, en, pt…); "sin-idioma" si la pista no lo declara.
function LiveProbeAudioHasSpanish(body as String) as Boolean
    for each rawLine in body.Split(chr(10))
        line = rawLine.Trim()
        if Instr(1, UCase(line), "#EXT-X-MEDIA:") = 1 and Instr(1, UCase(line), "TYPE=AUDIO") > 0
            lang = LiveProbeAudioEffectiveLang(LiveProbeMediaAttribute(line, "LANGUAGE"), LiveProbeMediaAttribute(line, "NAME"))
            slash = Instr(1, lang, "/")
            if slash > 0 then lang = Left(lang, slash - 1)
            if LiveProbeLanguageFamily(lang) = "es" then return true
        end if
    end for
    return false
end function
function LiveProbeSpanishEnglishComposite(value as String) as Boolean
    normalized = LCase(value).Replace(" ", "").Replace("_", "/").Replace("-", "/")
    return Instr(1, normalized, "esp/ingles") > 0 or Instr(1, normalized, "esp/eng") > 0 or Instr(1, normalized, "es/ingles") > 0 or Instr(1, normalized, "es/eng") > 0 or Instr(1, normalized, "spanish/english") > 0 or Instr(1, normalized, "espanol/ingles") > 0 or Instr(1, normalized, "español/ingles") > 0 or Instr(1, normalized, "spa/eng") > 0
end function

function LiveProbeNamePrimaryLang(name as String) as String
    value = LCase(name)
    if LiveProbeSpanishEnglishComposite(value) then return "dual"
    if Instr(1,value,"latino")>0 or Instr(1,value,"latam")>0 or Instr(1,value,"español")>0 or Instr(1,value,"espanol")>0 or Instr(1,value,"castellano")>0 or Instr(1,value,"spanish")>0 then return "es"
    if Instr(1,value,"english")>0 or Instr(1,value,"inglés")>0 or Instr(1,value,"ingles")>0 then return "en"
    return ""
end function
function LiveProbeLanguageFamily(code as String) as String
    value=LCase(code)
    if value="es" or value="spa" or value="esp" then return "es"
    if value="en" or value="eng" then return "en"
    return value
end function
function LiveProbeAudioEffectiveLang(language as String, name as String) as String
    if LiveProbeSpanishEnglishComposite(language) then return "dual"
    code=LiveProbePrimaryLang(language)
    nameCode=LiveProbeNamePrimaryLang(name)
    family=LiveProbeLanguageFamily(code)
    if code<>"sin-idioma"
        if nameCode<>"" and nameCode<>family and nameCode<>"dual" then return family+"/name-"+nameCode
        return code
    end if
    if nameCode<>"" then return nameCode
    return "sin-idioma"
end function
function LiveProbeReadWasTruncated(msg as Object, body as String) as Boolean
    responseCode = msg.GetResponseCode()
    headers = msg.GetResponseHeaders()
    contentLengthKnown = false
    if headers <> invalid
        for each headerName in headers
            headerKey = LCase(SafeProbeString(headerName))
            value = SafeProbeString(headers[headerName]).Trim()
            if headerKey = "content-range"
                slash = Instr(1, value, "/")
                if slash > 0
                    total = Mid(value, slash + 1).Trim()
                    if total = "*" then return true
                    if Val(total) > Len(body) then return true
                    return false
                end if
            else if headerKey = "content-length"
                contentLengthKnown = true
                if Val(value) > Len(body) then return true
            end if
        end for
    end if
    if responseCode = 206 then return true
    if responseCode = 200 and Len(body) >= 4096 and not contentLengthKnown then return true
    return false
end function
function LiveProbePrimaryLang(tag as String) as String
    value=LCase(tag.Trim())
    if LiveProbeSpanishEnglishComposite(value) or value="esp" then return "es"
    if value="" or value="und" or value="unknown" then return "sin-idioma"
    if value="spanish" or value="español" or value="espanol" or value="castellano" or value="latino" then return "es"
    if value="english" or value="inglés" or value="ingles" then return "en"
    for i=1 to Len(value)
        ch=Mid(value,i,1)
        if ch="-" or ch="_"
            value=Left(value,i-1)
            exit for
        end if
    end for
    return Left(value,8)
end function

' Línea de diagnóstico por opción: número en orden previo al sondeo, fuente interna, idiomas y resultado.
function LiveProbeDiagText(index as Integer, sources as Object, langs as String, outcome as String, readCut = false as Boolean) as String
    source="--"
    if index>=0 and index<sources.Count() then source=SafeProbeString(sources[index])
    if source="" or Len(source)>4 then source="--"
    line="c"+(index+1).ToStr()+":"+source+":"+langs+":"+outcome
    if readCut then line=line+":corte4096"
    return line
end function

' Lee un atributo de una línea #EXT-X-MEDIA, con valor entre comillas o sin ellas.
' No coincide con sufijos como ASSOC-LANGUAGE: el nombre debe empezar la línea o seguir a "," o ":".
function LiveProbeMediaAttribute(line as String, attribute as String) as String
    token = LCase(attribute) + "="
    lowerLine = LCase(line)
    startPos = 0
    searchFrom = 1
    while startPos = 0
        foundAt = Instr(searchFrom, lowerLine, token)
        if foundAt = 0 then return ""
        if foundAt = 1
            startPos = foundAt
        else if Mid(lowerLine, foundAt - 1, 1) = "," or Mid(lowerLine, foundAt - 1, 1) = ":"
            startPos = foundAt
        else
            searchFrom = foundAt + 1
        end if
    end while
    valueStart = startPos + Len(token)
    if Mid(line, valueStart, 1) = Chr(34)
        valueStart = valueStart + 1
        valueEnd = Instr(valueStart, line, Chr(34))
        if valueEnd = 0 then return ""
    else
        valueEnd = Instr(valueStart, line, ",")
        if valueEnd = 0 then valueEnd = Len(line) + 1
    end if
    if valueEnd <= valueStart then return ""
    return Mid(line, valueStart, valueEnd - valueStart).Trim()
end function
