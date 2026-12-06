' Comprobación de un manifiesto HLS antes de mostrar un canal.
' Solo se ejecuta cuando el usuario pide un lote (al entrar a una categoría o con «Cargar más...»).
' Oculta el canal si la petición falla o supera 5 s, o si los CODECS declarados no incluyen video y audio.
' Si el manifiesto no declara CODECS, el canal se muestra.
sub init()
    m.top.functionName = "runLiveChannelProbe"
end sub

function SafeProbeString(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function

sub runLiveChannelProbe()
    url = SafeProbeString(m.top.url)
    result = { seq: SafeProbeString(m.top.seq), generation: m.top.generation, show: false, reason: "" }
    if Left(LCase(url), 7) <> "http://" and Left(LCase(url), 8) <> "https://"
        result.reason = "url"
        m.top.result = result
        return
    end if
    port = CreateObject("roMessagePort")
    transfer = CreateObject("roUrlTransfer")
    transfer.SetUrl(url)
    transfer.SetMessagePort(port)
    transfer.AddHeader("User-Agent", "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36")
    transfer.AddHeader("Accept", "application/vnd.apple.mpegurl, */*")
    transfer.AddHeader("Range", "bytes=0-")
    transfer.SetCertificatesFile("common:/certs/ca-bundle.crt")
    transfer.InitClientCertificates()
    if not transfer.AsyncGetToString()
        result.reason = "red"
        m.top.result = result
        return
    end if
    msg = wait(5000, port)
    if type(msg) <> "roUrlEvent"
        transfer.AsyncCancel()
        result.reason = "tiempo"
        m.top.result = result
        return
    end if
    code = msg.GetResponseCode()
    if code <> 200 and code <> 206 and code <> 301 and code <> 302
        result.reason = "red"
        m.top.result = result
        return
    end if
    verdict = LiveProbeVerdict(msg.GetString())
    result.show = verdict.show
    result.reason = verdict.reason
    m.top.result = result
end sub

function LiveProbeVerdict(body as String) as Object
    verdict = { show: true, reason: "" }
    if Instr(1, body, "#EXT-X-STREAM-INF") = 0 then return verdict
    codecRegex = CreateObject("roRegex", "CODECS=""([^""]+)""", "i")
    variants = 0
    declared = 0
    hasVideo = false
    hasAudio = false
    for each rawLine in body.Split(chr(10))
        line = rawLine.Trim()
        if Instr(1, line, "#EXT-X-STREAM-INF") = 1
            variants = variants + 1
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
    return verdict
end function

function LiveProbeHasAny(text as String, codes as Object) as Boolean
    for each code in codes
        if Instr(1, text, code) > 0 then return true
    end for
    return false
end function
