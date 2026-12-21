' Consulta la instancia de prueba (build 350). Solo lectura; no guarda datos ni credenciales.

sub init()
    m.top.functionName = "runInvidiousTest"
end sub

function InvTestGet(url as String, ua as String) as Object
    transfer = CreateObject("roUrlTransfer")
    port = CreateObject("roMessagePort")
    transfer.setMessagePort(port)
    transfer.setCertificatesFile("common:/certs/ca-bundle.crt")
    transfer.initClientCertificates()
    transfer.addHeader("User-Agent", ua)
    transfer.SetUrl(url)
    transfer.AsyncGetToString()
    msg = wait(20000, port)
    if type(msg) = "roUrlEvent"
        return { code: msg.GetResponseCode(), text: SafeTextValue(msg.GetString()) }
    end if
    transfer.AsyncCancel()
    return { code: -1, text: "" }
end function

function SafeTextValue(val as Dynamic) as String
    if val = invalid then return ""
    if GetInterface(val, "ifString") <> invalid then return val
    return ""
end function

sub runInvidiousTest()
    inst = "https://yt.chocolatemoo53.com"
    ua = "PraxiRoku/1.0 (app de Roku; github.com/luisehd/Praxi)"
    report = ""

    video = InvTestGet(inst + "/api/v1/videos/dQw4w9WgXcQ", ua)
    report = report + "videos: HTTP " + video.code.ToStr()
    if video.code <> 200
        m.top.result = { ok: false, url: "", report: report }
        return
    end if

    parsed = ParseJson(video.text)
    if parsed = invalid
        report = report + chr(10) + "videos: la respuesta no es JSON"
        m.top.result = { ok: false, url: "", report: report }
        return
    end if

    hls = ""
    if parsed.hlsUrl <> invalid then hls = SafeTextValue(parsed.hlsUrl)
    if hls <> ""
        if Left(hls, 1) = "/" then hls = inst + hls
        manifest = InvTestGet(hls, ua)
        report = report + chr(10) + "manifiesto HLS (diagnostico): HTTP " + manifest.code.ToStr()
    end if

    dash = ""
    if parsed.dashUrl <> invalid then dash = SafeTextValue(parsed.dashUrl)
    if dash = ""
        report = report + chr(10) + "videos: dashUrl ausente"
        m.top.result = { ok: false, url: "", report: report }
        return
    end if
    if Left(dash, 1) = "/" then dash = inst + dash
    report = report + chr(10) + "dashUrl recibida; se reproduce con streamFormat dash"
    m.top.result = { ok: true, url: dash, report: report }
end sub
