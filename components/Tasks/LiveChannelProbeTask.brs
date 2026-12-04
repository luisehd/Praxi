sub init()
    m.top.functionName = "runLiveChannelProbe"
end sub

function SafeProbeString(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function

sub runLiveChannelProbe()
    channelId = m.top.channelId
    generation = m.top.generation
    url = m.top.url
    status = "offline"
    responseCode = 0
    failureReason = ""
    eventReceived = false
    codecsText = ""

    if url <> "" and (Left(LCase(url), 7) = "http://" or Left(LCase(url), 8) = "https://")
        port = CreateObject("roMessagePort")
        transfer = CreateObject("roUrlTransfer")
        transfer.SetUrl(url)
        transfer.SetMessagePort(port)
        transfer.AddHeader("User-Agent", "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36")
        transfer.AddHeader("Accept", "application/vnd.apple.mpegurl, */*")
        transfer.AddHeader("Range", "bytes=0-")
        transfer.SetCertificatesFile("common:/certs/ca-bundle.crt")
        transfer.InitClientCertificates()

        if transfer.AsyncGetToString()
            msg = wait(10000, port)
            if type(msg) = "roUrlEvent"
                eventReceived = true
                responseCode = msg.GetResponseCode()
                if responseCode = 200 or responseCode = 206 or responseCode = 301 or responseCode = 302
                    status = "ok"
                    body = msg.GetString()
                    if Instr(1, body, "#EXT-X-STREAM-INF") > 0
                        codecRegex = CreateObject("roRegex", "CODECS=""([^""]+)""", "i")
                        lines = body.Split(chr(10))
                        variantCount = 0
                        declaredCount = 0
                        hasAudioCodec = false
                        for each manifestLine in lines
                            lineText = manifestLine.Trim()
                            if Instr(1, lineText, "#EXT-X-STREAM-INF") = 1
                                variantCount = variantCount + 1
                                matches = codecRegex.Match(lineText)
                                if matches <> invalid and matches.Count() > 1
                                    declaredCount = declaredCount + 1
                                    codecValue = SafeProbeString(matches[1])
                                    if codecsText <> "" then codecsText = codecsText + " ; "
                                    codecsText = codecsText + codecValue
                                    lowerCodecs = LCase(codecValue)
                                    if Instr(1, lowerCodecs, "mp4a") > 0 or Instr(1, lowerCodecs, "ac-3") > 0 or Instr(1, lowerCodecs, "ec-3") > 0 or Instr(1, lowerCodecs, "ac-4") > 0 or Instr(1, lowerCodecs, "opus") > 0 or Instr(1, lowerCodecs, "flac") > 0
                                        hasAudioCodec = true
                                    end if
                                else
                                    if codecsText <> "" then codecsText = codecsText + " ; "
                                    codecsText = codecsText + "(sin CODECS)"
                                end if
                            end if
                        end for
                        if variantCount > 0 and declaredCount = variantCount and not hasAudioCodec
                            status = "noaudio"
                        end if
                    end if
                else
                    failureReason = msg.GetFailureReason()
                end if
            else
                transfer.AsyncCancel()
                failureReason = "Timeout: sin respuesta en 10 segundos"
            end if
        else
            failureReason = "AsyncGetToString no pudo iniciar"
        end if
    else
        failureReason = "URL HTTP/HTTPS no válida"
    end if

    m.top.result = {
        codecsText: codecsText,
        channelId: channelId,
        generation: generation,
        status: status,
        responseCode: responseCode,
        failureReason: failureReason,
        eventReceived: eventReceived,
        url: url
    }
end sub
