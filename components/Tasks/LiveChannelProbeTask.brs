sub init()
    m.top.functionName = "runLiveChannelProbe"
end sub

sub runLiveChannelProbe()
    channelId = m.top.channelId
    generation = m.top.generation
    url = m.top.url
    status = "offline"
    responseCode = 0
    failureReason = ""
    eventReceived = false

    if url <> "" and (Left(LCase(url), 7) = "http://" or Left(LCase(url), 8) = "https://")
        port = CreateObject("roMessagePort")
        transfer = CreateObject("roUrlTransfer")
        transfer.SetUrl(url)
        transfer.SetMessagePort(port)
        transfer.AddHeader("User-Agent", "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36")
        transfer.AddHeader("Accept", "application/vnd.apple.mpegurl, */*")
        transfer.AddHeader("Range", "bytes=0-1023")
        transfer.SetCertificatesFile("common:/certs/ca-bundle.crt")
        transfer.InitClientCertificates()

        if transfer.AsyncGetToString()
            msg = wait(10000, port)
            if type(msg) = "roUrlEvent"
                eventReceived = true
                responseCode = msg.GetResponseCode()
                if responseCode = 200 or responseCode = 206 or responseCode = 301 or responseCode = 302
                    status = "ok"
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
        channelId: channelId,
        generation: generation,
        status: status,
        responseCode: responseCode,
        failureReason: failureReason,
        eventReceived: eventReceived,
        url: url
    }
end sub
