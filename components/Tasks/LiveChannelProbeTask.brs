' Compara las alternativas HLS de un canal y prioriza las que responden antes.
' Los manifiestos exitosos se ordenan por latencia; las URLs no HLS y fallidas se conservan como respaldo.
sub init()
    m.top.functionName = "runLiveChannelProbe"
end sub

function SafeProbeString(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function

function LiveProbeIsHls(url as String) as Boolean
    low = LCase(url.Trim())
    q = Instr(1, low, "?")
    if q > 0 then low = Left(low, q - 1)
    return Right(low, 5) = ".m3u8"
end function

sub runLiveChannelProbe()
    urls = m.top.candidateUrls
    if urls = invalid or urls.Count() = 0
        urls = []
        if SafeProbeString(m.top.url) <> "" then urls.Push(SafeProbeString(m.top.url))
    end if
    result = { seq: SafeProbeString(m.top.seq), generation: m.top.generation, show: false, reason: "", orderedIndexes: [] }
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
    firstReason = ""
    for index = 0 to urls.Count() - 1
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
                transfer.AddHeader("User-Agent", "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36")
                transfer.AddHeader("Accept", "application/vnd.apple.mpegurl, */*")
                transfer.AddHeader("Range", "bytes=0-4095")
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
    while remaining > 0
        remainingMs = 5000 - timer.TotalMilliseconds()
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
                    verdict = LiveProbeVerdict(msg.GetString())
                    if verdict.show
                        successful.Push({ index: index, elapsed: timer.TotalMilliseconds(), quality: LiveProbeQualityRank(qualities, index) })
                    else
                        failedIndexes.Push(index)
                        if firstReason = "" then firstReason = verdict.reason
                    end if
                else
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
        failedIndexes.Push(pending[identity])
        if firstReason = "" then firstReason = "tiempo"
    end for
    for i = 0 to successful.Count() - 1
        for j = i + 1 to successful.Count() - 1
            if successful[j].quality < successful[i].quality or (successful[j].quality = successful[i].quality and successful[j].elapsed < successful[i].elapsed)
                swap = successful[i]
                successful[i] = successful[j]
                successful[j] = swap
            end if
        end for
    end for
    for each item in successful
        result.orderedIndexes.Push(item.index)
    end for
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
    m.top.result = result
end sub

function LiveProbeQualityRank(qualities as Object, index as Integer) as Integer
    if qualities = invalid or index < 0 or index >= qualities.Count() then return 2
    quality = LCase(SafeProbeString(qualities[index]))
    if quality = "preferred" then return -1
    if quality = "hd" then return 0
    if quality = "sd" then return 1
    return 2
end function

function LiveProbeVerdict(body as String) as Object
    verdict = { show: true, reason: "" }
    if Instr(1, body, "#EXT-X-STREAM-INF") = 0 then return verdict
    if LiveProbeAudioIsEnglishOnly(body)
        verdict.show = false
        verdict.reason = "audio-ingles"
        return verdict
    end if
    codecRegex = CreateObject("roRegex", "CODECS=""([^""]+)""", "i")
    variants = 0
    declared = 0
    hasVideo = false
    hasAudio = false
    resolvedVariants = 0
    squareVariants = 0
    for each rawLine in body.Split(chr(10))
        line = rawLine.Trim()
        if Instr(1, line, "#EXT-X-STREAM-INF") = 1
            variants = variants + 1
            ratio = LiveProbeResolutionRatio(line)
            if ratio > 0
                resolvedVariants = resolvedVariants + 1
                if ratio >= 0.95 and ratio <= 1.05 then squareVariants = squareVariants + 1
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
    if verdict.show and resolvedVariants > 0 and squareVariants = resolvedVariants
        verdict.show = false
        verdict.reason = "formato-cuadrado"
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

' Oculta un manifiesto maestro cuyas pistas de audio declaradas están todas en inglés.
' Si alguna pista no declara idioma o no es inglesa, el canal se conserva.
function LiveProbeAudioIsEnglishOnly(body as String) as Boolean
    audioTracks = 0
    englishTracks = 0
    for each rawLine in body.Split(chr(10))
        line = rawLine.Trim()
        if Instr(1, UCase(line), "#EXT-X-MEDIA:") = 1 and Instr(1, UCase(line), "TYPE=AUDIO") > 0
            audioTracks = audioTracks + 1
            if LiveProbeIsEnglishTag(LiveProbeMediaAttribute(line, "LANGUAGE")) then englishTracks = englishTracks + 1
        end if
    end for
    return (audioTracks > 0) and (englishTracks = audioTracks)
end function

function LiveProbeIsEnglishTag(value as String) as Boolean
    tag = LCase(value.Trim())
    if tag = "en" or tag = "eng" or tag = "english" then return true
    if Left(tag, 3) = "en-" or Left(tag, 3) = "en_" or Left(tag, 4) = "eng-" then return true
    return false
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
