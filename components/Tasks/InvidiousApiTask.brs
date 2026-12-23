' Consultas públicas a la instancia de Invidious para el canal fijado (build 353).
' Solo lectura, sin sesión ni credenciales. Devuelve sólo la primera página de cada consulta.

sub init()
    m.top.functionName = "runInvApi"
end sub

function InvApiBase() as String
    return "https://yt.chocolatemoo53.com"
end function

function InvApiUa() as String
    return "PraxiRoku/1.0 (app de Roku; github.com/luisehd/Praxi)"
end function

function InvApiText(val as Dynamic) as String
    if val = invalid then return ""
    if GetInterface(val, "ifString") <> invalid then return val
    return ""
end function

function InvApiStr(val as Dynamic) as String
    if val = invalid then return ""
    if GetInterface(val, "ifString") <> invalid then return val
    if GetInterface(val, "ifInt") <> invalid then return val.ToStr()
    return ""
end function

function InvApiGet(url as String) as Object
    transfer = CreateObject("roUrlTransfer")
    port = CreateObject("roMessagePort")
    transfer.setMessagePort(port)
    transfer.setCertificatesFile("common:/certs/ca-bundle.crt")
    transfer.initClientCertificates()
    transfer.addHeader("User-Agent", InvApiUa())
    transfer.SetUrl(url)
    transfer.AsyncGetToString()
    msg = wait(20000, port)
    if type(msg) = "roUrlEvent"
        return { code: msg.GetResponseCode(), text: InvApiText(msg.GetString()) }
    end if
    transfer.AsyncCancel()
    return { code: -1, text: "" }
end function

function InvApiErrText(code as Integer) as String
    if code = -1 then return "No hubo respuesta de la instancia."
    return "La instancia respondió HTTP " + code.ToStr() + "."
end function

function InvApiFail(action as String, code as Integer, message as String) as Object
    return { action: action, ok: false, items: [], url: "", channelId: "", error: message, code: code }
end function

function InvApiVideoItems(list as Dynamic) as Object
    items = []
    if type(list) <> "roArray" then return items
    for each v in list
        if type(v) = "roAssociativeArray" and v.videoId <> invalid
            items.Push({ kind: "video", id: InvApiStr(v.videoId), title: InvApiStr(v.title), sub: InvApiStr(v.author) })
        end if
    end for
    return items
end function

function InvApiList(action as String, url as String) as Object
    res = InvApiGet(url)
    if res.code <> 200 then return InvApiFail(action, res.code, InvApiErrText(res.code))
    parsed = ParseJson(res.text)
    if type(parsed) <> "roAssociativeArray" then return InvApiFail(action, res.code, "La respuesta de la instancia no es válida.")
    items = []
    if action = "playlists"
        list = parsed.playlists
        if type(list) = "roArray"
            for each p in list
                if type(p) = "roAssociativeArray" and p.playlistId <> invalid
                    items.Push({ kind: "playlist", id: InvApiStr(p.playlistId), title: InvApiStr(p.title), sub: InvApiStr(p.videoCount) + " videos" })
                end if
            end for
        end if
    else
        items = InvApiVideoItems(parsed.videos)
    end if
    return { action: action, ok: true, items: items, url: "", channelId: "", error: "", code: 200 }
end function

function InvApiResolve(inst as String, input as String) as Object
    text = input.Trim()
    chPos = Instr(1, text, "/channel/")
    if chPos > 0
        id = Mid(text, chPos + 9, 24)
        if Len(id) = 24 and Left(id, 2) = "UC"
            return { action: "resolve", ok: true, items: [], url: "", channelId: id, error: "", code: 200 }
        end if
    end if
    if Len(text) = 24 and Left(text, 2) = "UC"
        return { action: "resolve", ok: true, items: [], url: "", channelId: text, error: "", code: 200 }
    end if
    yt = text
    if Instr(1, text, "youtube.com") = 0
        handle = text
        if Left(handle, 1) <> "@" then handle = "@" + handle
        yt = "https://www.youtube.com/" + handle
    end if
    res = InvApiGet(inst + "/api/v1/resolveurl?url=" + yt.EncodeUriComponent())
    if res.code <> 200 then return InvApiFail("resolve", res.code, InvApiErrText(res.code))
    parsed = ParseJson(res.text)
    if type(parsed) <> "roAssociativeArray" or parsed.ucid = invalid
        return InvApiFail("resolve", res.code, "No se encontró el canal. Revisa el handle o el ID.")
    end if
    return { action: "resolve", ok: true, items: [], url: "", channelId: InvApiStr(parsed.ucid), error: "", code: 200 }
end function

function InvApiDash(inst as String, vid as String) as Object
    res = InvApiGet(inst + "/api/v1/videos/" + vid)
    if res.code <> 200 then return InvApiFail("dash", res.code, InvApiErrText(res.code))
    parsed = ParseJson(res.text)
    if type(parsed) <> "roAssociativeArray" then return InvApiFail("dash", res.code, "La respuesta de la instancia no es válida.")
    dash = InvApiStr(parsed.dashUrl)
    if dash = "" then return InvApiFail("dash", res.code, "Este video no tiene DASH disponible.")
    if Left(dash, 1) = "/" then dash = inst + dash
    return { action: "dash", ok: true, items: [], url: dash, channelId: "", error: "", code: 200 }
end function

sub runInvApi()
    req = m.top.request
    if type(req) <> "roAssociativeArray" then return
    action = InvApiStr(req.action)
    inst = InvApiBase()
    if action = "resolve"
        m.top.result = InvApiResolve(inst, InvApiStr(req.input))
        return
    end if
    if action = "dash"
        m.top.result = InvApiDash(inst, InvApiStr(req.id))
        return
    end if
    ch = InvApiStr(req.channelId)
    if action = "videos"
        m.top.result = InvApiList(action, inst + "/api/v1/channels/" + ch + "/videos")
        return
    end if
    if action = "playlists"
        m.top.result = InvApiList(action, inst + "/api/v1/channels/" + ch + "/playlists")
        return
    end if
    if action = "playlist"
        m.top.result = InvApiList(action, inst + "/api/v1/playlists/" + InvApiStr(req.id))
        return
    end if
    m.top.result = InvApiFail(action, -2, "Acción no válida.")
end sub
