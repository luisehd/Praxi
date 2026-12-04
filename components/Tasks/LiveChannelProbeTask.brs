sub init()
    m.top.functionName = "runLiveChannelProbe"
end sub

sub runLiveChannelProbe()
    channelId = m.top.channelId
    url = m.top.url
    status = "offline"

    if url <> "" and (Left(LCase(url), 7) = "http://" or Left(LCase(url), 8) = "https://")
        port = CreateObject("roMessagePort")
        transfer = CreateObject("roUrlTransfer")
        transfer.SetUrl(url)
        transfer.SetMessagePort(port)
        transfer.AddHeader("User-Agent", "Praxi/6.0")
        transfer.AddHeader("Range", "bytes=0-1023")
        transfer.SetCertificatesFile("common:/certs/ca-bundle.crt")
        transfer.InitClientCertificates()

        if transfer.AsyncGetToString()
            msg = wait(3000, port)
            if type(msg) = "roUrlEvent"
                responseCode = msg.GetResponseCode()
                if responseCode = 200 or responseCode = 206 then status = "ok"
            else
                transfer.AsyncCancel()
            end if
        end if
    end if

    m.top.result = { channelId: channelId, status: status }
end sub
