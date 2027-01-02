' Consultas públicas a la instancia de Invidious para el canal fijado (build 353).
' Solo lectura, sin sesión ni credenciales. Devuelve la primera página de cada consulta; las filas de búsqueda de Inicio piden además la segunda (build 509).

sub init()
    m.top.functionName = "runInvApi"
end sub

function InvApiBase() as String
    return "https://yt.chocolatemoo53.com"
end function

' Instancias de respaldo (build 565), en orden de prueba: solo instancias públicas de la lista oficial, distintas de la principal.
' La instancia de respaldo anterior devolvía 401 en las pruebas y se retiró de la lista.
function InvApiRespaldos() as Object
    return ["https://invidious.tiekoetter.com"]
end function

' ¿La instancia pertenece a la lista de respaldo? Compara la URL completa.
function InvApiEsRespaldo(inst as String) as Boolean
    lista = InvApiRespaldos()
    for each alt in lista
        if inst = alt then return true
    end for
    return false
end function

' Instancia guardada en Ajustes: solo http(s) sin espacios, sin barra final, y distinta de la principal y de los respaldos. Vacía si no es válida.
function InvApiPersonalizada(raw as String) as String
    u = raw.Trim()
    while Right(u, 1) = "/"
        u = Left(u, Len(u) - 1)
    end while
    if u = "" then return ""
    if not (Left(LCase(u), 8) = "https://" or Left(LCase(u), 7) = "http://") then return ""
    if Instr(1, u, " ") > 0 then return ""
    if u = InvApiBase() or InvApiEsRespaldo(u) then return ""
    return u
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
    return InvApiGetWait(url, 20000)
end function

' Petición GET con tiempo límite en milisegundos (consultas cortas de directos y respaldo).
function InvApiGetWait(url as String, ms as Integer) as Object
    transfer = CreateObject("roUrlTransfer")
    port = CreateObject("roMessagePort")
    transfer.setMessagePort(port)
    transfer.setCertificatesFile("common:/certs/ca-bundle.crt")
    transfer.initClientCertificates()
    transfer.addHeader("User-Agent", InvApiUa())
    transfer.SetUrl(url)
    transfer.AsyncGetToString()
    msg = wait(ms, port)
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

' Acepta únicamente URLs HTTP(S) absolutas o rutas de la instancia; descarta esquemas y hosts inválidos.
function InvApiStreamUrl(inst as String, value as String) as String
    u = value.Trim()
    if u = "" then return ""
    if Instr(1, u, " ") > 0 or Instr(1, u, Chr(9)) > 0 or Instr(1, u, Chr(10)) > 0 or Instr(1, u, Chr(13)) > 0 then return ""
    lower = LCase(u)
    if Left(lower, 7) = "http://"
        host = Mid(u, 8)
        if host = "" or Left(host, 1) = "/" or Left(host, 1) = "?" then return ""
        return u
    end if
    if Left(lower, 8) = "https://"
        host = Mid(u, 9)
        if host = "" or Left(host, 1) = "/" or Left(host, 1) = "?" then return ""
        return u
    end if
    if Instr(1, u, ":") > 0 or Left(u, 2) = "//" then return ""
    if Left(u, 1) <> "/" then u = "/" + u
    return inst + u
end function

' Separador de miles para el número de vistas (1234567 -> 1,234,567).
function InvApiThousands(n as Integer) as String
    s = n.ToStr()
    out = ""
    cnt = 0
    for i = Len(s) to 1 step -1
        out = Mid(s, i, 1) + out
        cnt = cnt + 1
        if cnt mod 3 = 0 and i > 1 then out = "," + out
    end for
    return out
end function

' Línea de vistas y fecha de publicación del video. Campos de Invidious: viewCount y publishedText.
function InvApiMeta(v as Object) as String
    views = ""
    n = Int(Val(InvApiStr(v.viewCount)))
    if n > 0 then views = InvApiThousands(n) + " vistas"
    pub = InvApiStr(v.publishedText)
    if views <> "" and pub <> "" then return views + "  ·  " + pub
    return views + pub
end function

' Videos populares de la instancia (sin cuenta), para la pestaña Inicio. La respuesta es un arreglo JSON.
' Fila de Principal: videos más vistos del último mes para una categoría.
' trend: "default", "gaming" o "livestreams" usa /api/v1/trending; vacío usa búsqueda por vistas.
' La región y el idioma (hl) llegan del dispositivo Roku: región = GetUserCountryCode(), idioma = GetCurrentLocale().
function InvApiRegionCode(region as String) as String
    code = UCase(region.Trim())
    if Len(code) <> 2 then return ""
    return code
end function

function InvApiRegionParam(region as String) as String
    code = InvApiRegionCode(region)
    if code = "" then return ""
    return "&region=" + code
end function

' Idioma de la interfaz del Roku (ISO 639-1, en minúsculas), p. ej. "es" para "es_MX".
function InvApiLangCode(lang as String) as String
    code = LCase(lang.Trim())
    if Len(code) < 2 then return ""
    code = Left(code, 2)
    if not (code >= "a" and code <= "z") then return ""
    return code
end function

function InvApiLangParam(lang as String) as String
    code = InvApiLangCode(lang)
    if code = "" then return ""
    return "&hl=" + code
end function

' Página 1 o 2 de una fila de búsqueda. Las tendencias no tienen paginación: en ese caso la página se ignora.
function InvApiHomeRow(inst as String, q as String, label as String, trend as String, region as String, lang as String, pagina as Integer) as Object
    cronometro = CreateObject("roTimespan")
    cronometro.Mark()
    reg = InvApiRegionCode(region)
    regParam = InvApiRegionParam(reg) + InvApiLangParam(lang)
    etiqueta = "inicio fila=" + label
    if pagina > 1 then etiqueta = etiqueta + " pagina=" + pagina.ToStr()
    if trend <> ""
        url = inst + "/api/v1/trending?type=" + trend + regParam
    else
        url = inst + "/api/v1/search?q=" + CreateObject("roUrlTransfer").Escape(q) + "&type=video&sort=views&date=month" + regParam
        if pagina > 1 then url = url + "&page=" + pagina.ToStr()
    end if
    res = InvApiGet(url)
    if res.code <> 200
        InvApiLogList(etiqueta, false, res.code, 0, 0, InvApiMotivo(res.code), cronometro)
        return InvApiFail("homerow", res.code, InvApiErrText(res.code))
    end if
    parsed = ParseJson(res.text)
    if type(parsed) <> "roArray"
        InvApiLogList(etiqueta, false, res.code, 0, 0, "respuesta no válida", cronometro)
        return InvApiFail("homerow", res.code, "La respuesta de la instancia no es válida.")
    end if
    items = []
    omitidos = 0
    ' Las tendencias no tienen paginación y admiten hasta 40 videos; cada página de búsqueda aporta hasta 20.
    limite = 20
    if trend <> "" then limite = 40
    for each v in parsed
        if type(v) = "roAssociativeArray" and v.videoId <> invalid
            ' Los Shorts no se muestran en las filas de Inicio; tienen su propia pestaña.
            if InvApiIsShort(v)
                omitidos = omitidos + 1
            else
                items.Push({ kind: "video", id: InvApiStr(v.videoId), title: InvApiStr(v.title), "sub": InvApiStr(v.author), thumb: InvApiThumb(inst, v), meta: InvApiMeta(v), duration: InvApiDurationText(v.lengthSeconds) })
            end if
        end if
        if items.Count() >= limite then exit for
    end for
    motivo = ""
    if items.Count() = 0 then motivo = "sin videos"
    InvApiLogList(etiqueta, true, res.code, items.Count(), omitidos, motivo, cronometro)
    return { action: "homerow", ok: true, items: items, label: label, url: "", channelId: "", error: "", code: 200 }
end function

' Motivo breve de una consulta fallida: tiempo agotado o código HTTP.
function InvApiMotivo(code as Integer) as String
    if code = -1 then return "tiempo agotado"
    return "HTTP " + code.ToStr()
end function

' Short: tipo "shortVideo" de la API o duración de 1 a 60 segundos. Sin duración conocida no se trata como Short.
function InvApiIsShort(v as Object) as Boolean
    if InvApiStr(v["type"]) = "shortVideo" then return true
    secs = InvApiSecs(v["lengthSeconds"])
    return secs > 0 and secs <= 60
end function

' Línea de diagnóstico de una consulta de listas: códigos, cantidades y motivo; nunca URLs ni nombres de instancia.
sub InvApiLogList(etiqueta as String, ok as Boolean, code as Integer, cantidad as Integer, omitidos as Integer, motivo as String, cronometro as Object)
    PraxiLogWrite("[Praxi][YouTube][Inv] " + etiqueta + " ok=" + InvApiSiNo(ok) + " codigo=" + code.ToStr() + " items=" + cantidad.ToStr() + " shorts=" + omitidos.ToStr() + " ms=" + cronometro.TotalMilliseconds().ToStr() + " motivo=" + motivo)
end sub

' Añade a items los Shorts de una lista de la API, sin repetir id; devuelve cuántos añadió.
function InvApiAddShorts(list as Object, inst as String, items as Object, vistos as Object) as Integer
    agregados = 0
    for each v in list
        if type(v) = "roAssociativeArray" and v.videoId <> invalid
            vid = InvApiStr(v.videoId)
            if vid <> "" and InvApiIsShort(v)
                if not vistos.DoesExist(vid)
                    vistos[vid] = true
                    items.Push({ kind: "video", id: vid, title: InvApiStr(v.title), "sub": InvApiStr(v.author), thumb: InvApiThumb(inst, v), meta: InvApiMeta(v), duration: InvApiDurationText(v.lengthSeconds) })
                    agregados = agregados + 1
                end if
            end if
        end if
    end for
    return agregados
end function

' Pestaña Shorts: tendencias generales y búsqueda "shorts" del último mes; solo videos de 60 s o menos, sin repetidos.
function InvApiShorts(inst as String, region as String, lang as String) as Object
    cronometro = CreateObject("roTimespan")
    cronometro.Mark()
    regParam = InvApiRegionParam(region) + InvApiLangParam(lang)
    fuentes = [
        { nombre: "tendencias", url: inst + "/api/v1/trending?type=default" + regParam },
        { nombre: "busqueda", url: inst + "/api/v1/search?q=shorts&type=video&sort=views&date=month" + regParam }
    ]
    items = []
    vistos = {}
    correctas = 0
    codigoFallo = 0
    textoFallo = ""
    for each fuente in fuentes
        fuenteTiempo = CreateObject("roTimespan")
        fuenteTiempo.Mark()
        res = InvApiGet(fuente.url)
        parsed = invalid
        if res.code = 200 then parsed = ParseJson(res.text)
        codigoFallo = res.code
        if type(parsed) = "roArray"
            correctas = correctas + 1
            agregados = InvApiAddShorts(parsed, inst, items, vistos)
            InvApiLogList("shorts fuente=" + fuente.nombre, true, res.code, agregados, 0, "", fuenteTiempo)
        else
            motivo = "respuesta no válida"
            textoFallo = "La respuesta de la instancia no es válida."
            if res.code <> 200
                motivo = InvApiMotivo(res.code)
                textoFallo = InvApiErrText(res.code)
            end if
            InvApiLogList("shorts fuente=" + fuente.nombre, false, res.code, 0, 0, motivo, fuenteTiempo)
        end if
    end for
    if correctas = 0
        InvApiLogList("shorts resumen", false, codigoFallo, 0, 0, "sin respuesta válida", cronometro)
        return InvApiFail("shorts", codigoFallo, textoFallo)
    end if
    InvApiLogList("shorts resumen", true, 200, items.Count(), 0, "", cronometro)
    return { action: "shorts", ok: true, items: items, url: "", channelId: "", error: "", code: 200 }
end function

function InvApiPopular(inst as String) as Object
    url = inst + "/api/v1/popular"
    res = InvApiGet(url)
    if res.code <> 200 then return InvApiFail("popular", res.code, InvApiErrText(res.code))
    parsed = ParseJson(res.text)
    if type(parsed) <> "roArray" then return InvApiFail("popular", res.code, "La respuesta de la instancia no es válida.")
    return { action: "popular", ok: true, items: InvApiVideoItems(parsed, InvApiOrigin(url)), url: "", channelId: "", error: "", code: 200 }
end function

function InvApiVideoItems(list as Dynamic, inst as String) as Object
    items = []
    if type(list) <> "roArray" then return items
    for each v in list
        if type(v) = "roAssociativeArray" and v.videoId <> invalid
            ' Las listas de canal no muestran Shorts; tienen su propia pestaña.
            if not InvApiIsShort(v)
                items.Push({ kind: "video", id: InvApiStr(v.videoId), title: InvApiStr(v.title), "sub": InvApiStr(v.author), thumb: InvApiThumb(inst, v), meta: InvApiMeta(v), duration: InvApiDurationText(v.lengthSeconds) })
            end if
        end if
    end for
    return items
end function

' Origen (esquema y host) de una URL de la instancia, para completar rutas relativas de miniaturas.
function InvApiOrigin(url as String) as String
    p = Instr(9, url, "/")
    if p > 0 then return Left(url, p - 1)
    return url
end function

function InvApiList(action as String, url as String) as Object
    cronometro = CreateObject("roTimespan")
    cronometro.Mark()
    res = InvApiGet(url)
    if res.code <> 200
        InvApiLogList(action + " lista", false, res.code, 0, 0, InvApiMotivo(res.code), cronometro)
        return InvApiFail(action, res.code, InvApiErrText(res.code))
    end if
    parsed = ParseJson(res.text)
    if type(parsed) <> "roAssociativeArray"
        InvApiLogList(action + " lista", false, res.code, 0, 0, "respuesta no válida", cronometro)
        return InvApiFail(action, res.code, "La respuesta de la instancia no es válida.")
    end if
    items = []
    if action = "playlists"
        list = parsed.playlists
        if type(list) = "roArray"
            for each p in list
                if type(p) = "roAssociativeArray" and p.playlistId <> invalid
                    items.Push({ kind: "playlist", id: InvApiStr(p.playlistId), title: InvApiStr(p.title), "sub": InvApiStr(p.videoCount) + " videos" })
                end if
            end for
        end if
    else
        items = InvApiVideoItems(parsed.videos, InvApiOrigin(url))
    end if
    InvApiLogList(action + " lista", true, res.code, items.Count(), 0, "", cronometro)
    return { action: action, ok: true, items: items, url: "", channelId: "", error: "", code: 200 }
end function

' Búsqueda pública: primera página de videos y, después, de canales. Sin sesión.
function InvApiSearch(inst as String, input as String, region as String, lang as String) as Object
    q = input.Trim()
    if q = "" then return InvApiFail("search", -3, "Escribe algo para buscar.")
    cronometro = CreateObject("roTimespan")
    cronometro.Mark()
    enc = CreateObject("roUrlTransfer").Escape(q)
    ' Región e idioma del dispositivo Roku; la región queda vacía cuando el Roku no devuelve un país válido.
    reg = InvApiRegionCode(region)
    regParam = InvApiRegionParam(reg) + InvApiLangParam(lang)
    items = []
    vres = InvApiGet(inst + "/api/v1/search?q=" + enc + "&type=video" + regParam)
    if vres.code <> 200
        InvApiLogList("busqueda videos", false, vres.code, 0, 0, InvApiMotivo(vres.code), cronometro)
        return InvApiFail("search", vres.code, InvApiErrText(vres.code))
    end if
    vparsed = ParseJson(vres.text)
    if type(vparsed) <> "roArray"
        InvApiLogList("busqueda videos", false, vres.code, 0, 0, "respuesta no válida", cronometro)
        return InvApiFail("search", vres.code, "La respuesta de la instancia no es válida.")
    end if
    omitidos = 0
    for each v in vparsed
        if type(v) = "roAssociativeArray" and v.videoId <> invalid
            ' Los resultados de búsqueda no muestran Shorts; tienen su propia pestaña.
            if InvApiIsShort(v)
                omitidos = omitidos + 1
            else
                items.Push({ kind: "video", id: InvApiStr(v.videoId), title: InvApiStr(v.title), "sub": InvApiStr(v.author), thumb: InvApiThumb(inst, v), meta: InvApiMeta(v), duration: InvApiDurationText(v.lengthSeconds) })
            end if
        end if
    end for
    motivoVideos = ""
    if items.Count() = 0 then motivoVideos = "sin videos"
    InvApiLogList("busqueda videos", true, vres.code, items.Count(), omitidos, motivoVideos, cronometro)
    cres = InvApiGet(inst + "/api/v1/search?q=" + enc + "&type=channel" + regParam)
    if cres.code = 200
        cparsed = ParseJson(cres.text)
        if type(cparsed) = "roArray"
            for each c in cparsed
                if type(c) = "roAssociativeArray" and c.authorId <> invalid
                    items.Push({ kind: "channel", id: InvApiStr(c.authorId), title: InvApiStr(c.author), "sub": "Canal", thumb: "", meta: "" })
                end if
            end for
        end if
    end if
    return { action: "search", ok: true, items: items, url: "", channelId: "", error: "", code: 200 }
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
    return InvApiDashWait(inst, vid, 20000)
end function

function InvApiDashWait(inst as String, vid as String, ms as Integer) as Object
    res = InvApiGetWait(inst + "/api/v1/videos/" + vid, ms)
    if res.code <> 200 then return InvApiFail("dash", res.code, InvApiErrText(res.code))
    parsed = ParseJson(res.text)
    if type(parsed) <> "roAssociativeArray" then return InvApiFail("dash", res.code, "La respuesta de la instancia no es válida.")
    dash = InvApiStreamUrl(inst, InvApiStr(parsed.dashUrl))
    hls = InvApiStreamUrl(inst, InvApiStr(parsed.hlsUrl))
    if dash = "" and hls = "" then return InvApiFail("dash", res.code, "Este video no tiene un flujo HLS o DASH válido disponible.")
    info = InvApiInfo(inst, parsed)
    return { action: "dash", ok: true, items: [], url: dash, hlsUrl: hls, channelId: "", error: "", code: 200, title: info.title, description: info.description, related: info.related, length: info.length, isLive: (parsed.liveNow = true) }
end function

' Miniatura del video sugerido: primera URL disponible; las rutas relativas se completan con la instancia.
function InvApiThumb(inst as String, v as Object) as String
    thumbs = v.videoThumbnails
    if type(thumbs) <> "roArray" then return ""
    ' Solo maxres, maxresdefault y medium son variantes 16:9 aceptadas, de mayor a menor calidad. No usar sddefault/high ni otras calidades 4:3.
    for each pref in ["maxres", "maxresdefault", "medium"]
        for each t in thumbs
            if type(t) = "roAssociativeArray" and InvApiStr(t.quality) = pref and InvApiStr(t.url) <> ""
                u = InvApiStr(t.url)
                if Left(u, 1) = "/" then u = inst + u
                return u
            end if
        end for
    end for
    ' No usar una calidad arbitraria: puede ser 4:3. Si no existe variante 16:9, se muestra el espacio de miniatura vacío.
    return ""
end function

' Descripción (recortada) y hasta seis videos sugeridos de la respuesta de /api/v1/videos/:id.
function InvApiInfo(inst as String, parsed as Object) as Object
    desc = InvApiStr(parsed.description)
    if Len(desc) > 900 then desc = Left(desc, 900) + "..."
    related = []
    list = parsed.recommendedVideos
    if type(list) = "roArray"
        for each v in list
            if related.Count() >= 10 then exit for
            if type(v) = "roAssociativeArray" and InvApiStr(v.videoId) <> ""
                related.Push({ id: InvApiStr(v.videoId), title: InvApiStr(v.title), thumb: InvApiThumb(inst, v), author: InvApiStr(v.author), meta: InvApiMeta(v) })
            end if
        end for
    end if
    return { title: InvApiStr(parsed.title), description: desc, related: related, length: InvApiSecs(parsed.lengthSeconds) }
end function

' Duración del video en segundos (lengthSeconds de la API); 0 si no viene.
function InvApiSecs(val as Dynamic) as Integer
    s = InvApiStr(val)
    if s = "" and GetInterface(val, "ifInt") <> invalid then s = val.ToStr()
    if s = "" then return 0
    return Int(Val(s))
end function

' Duración en mm:ss o h:mm:ss; omite valores ausentes o no válidos.
function InvApiDurationText(val as Dynamic) as String
    secs = InvApiSecs(val)
    if secs <= 0 then return ""
    hours = Int(secs / 3600)
    mins = Int((secs mod 3600) / 60)
    seconds = secs mod 60
    secText = seconds.ToStr()
    if seconds < 10 then secText = "0" + secText
    if hours > 0
        minText = mins.ToStr()
        if mins < 10 then minText = "0" + minText
        return hours.ToStr() + ":" + minText + ":" + secText
    end if
    return mins.ToStr() + ":" + secText
end function

' Si el MPD no declara la duración, se añade mediaPresentationDuration para que el Roku tenga línea de tiempo.
function InvApiSetDuration(xml as String, secs as Dynamic) as String
    n = InvApiSecs(secs)
    if n <= 0 then return xml
    if Instr(1, xml, "mediaPresentationDuration") > 0 then return xml
    p = Instr(1, xml, "<MPD")
    if p = 0 then return xml
    e = Instr(p, xml, ">")
    if e = 0 then return xml
    return Left(xml, e - 1) + " mediaPresentationDuration=" + Chr(34) + "PT" + n.ToStr() + "S" + Chr(34) + Mid(xml, e)
end function

function InvApiStripWebm(xml as String) as Object
    out = ""
    rest = xml
    removed = 0
    while true
        s = Instr(1, rest, "<AdaptationSet")
        if s = 0 then exit while
        e = Instr(s, rest, "</AdaptationSet>")
        if e = 0 then exit while
        e = e + 15
        block = Mid(rest, s, e - s + 1)
        tagEnd = Instr(1, block, ">")
        tag = Left(block, tagEnd)
        out = out + Left(rest, s - 1)
        if Instr(1, tag, "video/webm") > 0
            removed = removed + 1
        else
            out = out + block
        end if
        rest = Mid(rest, e + 1)
    end while
    out = out + rest
    return { xml: out, removed: removed }
end function

' Build 542: tope de calidad. Quita las representaciones de video con altura mayor que maxH.
' Si ninguna cabe en el tope, conserva la de menor altura para que el manifiesto siga teniendo video.
' Las representaciones sin atributo height (audio) no se tocan. maxH 0 o menor desactiva el tope.
function InvApiCapVideoHeight(xml as String, maxH as Integer) as Object
    if maxH <= 0 then return { xml: xml, removed: 0 }
    reps = InvApiRepRanges(xml)
    if reps.Count() = 0 then return { xml: xml, removed: 0 }
    minH = 0
    hayBajas = false
    for each r in reps
        if r.h > 0
            if minH = 0 or r.h < minH then minH = r.h
            if r.h <= maxH then hayBajas = true
        end if
    end for
    if minH = 0 then return { xml: xml, removed: 0 }
    out = ""
    cursor = 1
    removed = 0
    for each r in reps
        if r.h > maxH and (hayBajas or r.h > minH)
            out = out + Mid(xml, cursor, r.s - cursor)
            cursor = r.e + 1
            removed = removed + 1
        end if
    end for
    out = out + Mid(xml, cursor)
    return { xml: out, removed: removed }
end function

' Posiciones de cada elemento <Representation> (inicio, fin y altura). Soporta forma abreviada y con cierre.
function InvApiRepRanges(xml as String) as Object
    lista = []
    buscar = 1
    while true
        s = Instr(buscar, xml, "<Representation")
        if s = 0 then exit while
        sig = Mid(xml, s + 15, 1)
        if sig <> " " and sig <> ">" and sig <> "/" and sig <> Chr(10) and sig <> Chr(13) and sig <> Chr(9)
            buscar = s + 15
        else
            tagEnd = Instr(s, xml, ">")
            if tagEnd = 0 then exit while
            tag = Mid(xml, s, tagEnd - s + 1)
            fin = tagEnd
            if Mid(xml, tagEnd - 1, 1) <> "/"
                cierre = Instr(tagEnd, xml, "</Representation>")
                if cierre = 0 then exit while
                fin = cierre + 16
            end if
            lista.Push({ s: s, e: fin, h: InvApiRepHeight(tag) })
            buscar = fin + 1
        end if
    end while
    return lista
end function

' Altura de una representación según su atributo height; sin atributo devuelve 0.
function InvApiRepHeight(tag as String) as Integer
    k = Instr(1, tag, " height=" + Chr(34))
    if k = 0 then return 0
    ini = k + 9
    fin = Instr(ini, tag, Chr(34))
    if fin = 0 then return 0
    return Mid(tag, ini, fin - ini).ToInt()
end function

function InvApiLocalUrl(u as String) as String
    if Instr(1, u, "local=") > 0 then return u
    if Instr(1, u, "?") > 0 then return u + "&local=true"
    return u + "?local=true"
end function

' Diagnóstico seguro del manifiesto: registra metadatos DASH, nunca URLs ni datos de origen.
function InvApiMpdOpenTag(xml as String, tagName as String) as String
    tagStart = Instr(1, xml, "<" + tagName)
    if tagStart = 0 then return ""
    tagEnd = Instr(tagStart, xml, ">")
    if tagEnd = 0 then return ""
    return Mid(xml, tagStart, tagEnd - tagStart + 1)
end function

function InvApiMpdAttr(tag as String, attrName as String) as String
    needle = LCase(attrName) + "=" + Chr(34)
    attrStart = Instr(1, LCase(tag), needle)
    if attrStart = 0 then return ""
    valueStart = attrStart + Len(needle)
    valueEnd = Instr(valueStart, tag, Chr(34))
    if valueEnd = 0 then return ""
    return Mid(tag, valueStart, valueEnd - valueStart)
end function

function InvApiMpdCount(xml as String, needle as String) as Integer
    sourceText = LCase(xml)
    targetText = LCase(needle)
    if targetText = "" then return 0
    total = 0
    scanFrom = 1
    while true
        foundAt = Instr(scanFrom, sourceText, targetText)
        if foundAt = 0 then exit while
        total = total + 1
        scanFrom = foundAt + Len(targetText)
    end while
    return total
end function

sub InvApiLogMpd(stage as String, xml as String, apiSecs as Integer)
    if xml = "" then
        PraxiLogWrite("[Praxi][YouTube][Inv][MPD] fase=" + stage + " manifiesto=vacío api=" + apiSecs.ToStr())
        return
    end if
    mpdTag = InvApiMpdOpenTag(xml, "MPD")
    periodTag = InvApiMpdOpenTag(xml, "Period")
    adaptationTag = InvApiMpdOpenTag(xml, "AdaptationSet")
    representationTag = InvApiMpdOpenTag(xml, "Representation")
    PraxiLogWrite("[Praxi][YouTube][Inv][MPD] fase=" + stage + " bytes=" + Len(xml).ToStr() + " api=" + apiSecs.ToStr() + " mpdDuration=" + InvApiMpdAttr(mpdTag, "mediaPresentationDuration") + " mpdType=" + InvApiMpdAttr(mpdTag, "type") + " profiles=" + InvApiMpdAttr(mpdTag, "profiles") + " minBuffer=" + InvApiMpdAttr(mpdTag, "minBufferTime") + " periodDuration=" + InvApiMpdAttr(periodTag, "duration"))
    PraxiLogWrite("[Praxi][YouTube][Inv][MPD] fase=" + stage + " adaptationMime=" + InvApiMpdAttr(adaptationTag, "mimeType") + " adaptationCodecs=" + InvApiMpdAttr(adaptationTag, "codecs") + " representationMime=" + InvApiMpdAttr(representationTag, "mimeType") + " representationCodecs=" + InvApiMpdAttr(representationTag, "codecs") + " representationSize=" + InvApiMpdAttr(representationTag, "width") + "x" + InvApiMpdAttr(representationTag, "height") + " bandwidth=" + InvApiMpdAttr(representationTag, "bandwidth") + " videoMp4=" + InvApiMpdCount(xml, "mimeType=" + Chr(34) + "video/mp4").ToStr() + " audioMp4=" + InvApiMpdCount(xml, "mimeType=" + Chr(34) + "audio/mp4").ToStr() + " av01=" + InvApiMpdCount(xml, "av01").ToStr() + " avc1=" + InvApiMpdCount(xml, "avc1").ToStr() + " vp09=" + InvApiMpdCount(xml, "vp09").ToStr() + " mp4a=" + InvApiMpdCount(xml, "mp4a").ToStr() + " SegmentBase=" + InvApiMpdCount(xml, "<SegmentBase").ToStr() + " SegmentTemplate=" + InvApiMpdCount(xml, "<SegmentTemplate").ToStr() + " SegmentList=" + InvApiMpdCount(xml, "<SegmentList").ToStr() + " BaseURL=" + InvApiMpdCount(xml, "<BaseURL").ToStr() + " Initialization=" + InvApiMpdCount(xml, "<Initialization").ToStr() + " SegmentURL=" + InvApiMpdCount(xml, "<SegmentURL").ToStr())
end sub

' Texto de diagnóstico para una condición (sin URLs ni nombres de instancia).
function InvApiSiNo(condicion as Boolean) as String
    if condicion then return "si"
    return "no"
end function

' Directo sin HLS en la instancia principal: se piden HLS a las instancias de respaldo en orden, con tiempo límite corto por instancia.
function InvApiLiveHlsBackup(vid as String) as String
    PraxiLogWrite("[Praxi][YouTube][Inv] directo sin HLS en la principal; se consulta HLS en el respaldo.")
    lista = InvApiRespaldos()
    n = 0
    for each alt in lista
        n = n + 1
        info = InvApiDashWait(alt, vid, 8000)
        hls = InvApiStr(info.hlsUrl)
        if info.ok = true and hls <> "" then return hls
        PraxiLogWrite("[Praxi][YouTube][Inv] HLS respaldo" + n.ToStr() + ": sin flujo HLS válido codigo=" + info.code.ToStr())
    end for
    PraxiLogWrite("[Praxi][YouTube][Inv] HLS de respaldo: no disponible.")
    return ""
end function

' Manifiesto DASH de directo: descarta las representaciones WebM como en VOD. ok=false si no hay cambios aplicables.
function InvApiLiveManifest(u as String, logs as Boolean) as Object
    man = InvApiGetWait(u, 8000)
    if man.code <> 200 or man.text = "" or Instr(1, man.text, "<MPD") = 0
        if logs = true then PraxiLogWrite("[Praxi][YouTube][Inv] directo: MPD no descargado codigo=" + man.code.ToStr() + " mpd=" + InvApiSiNo(Instr(1, man.text, "<MPD") > 0))
        return { ok: false, xml: "", removed: 0, code: man.code }
    end if
    if logs = true then InvApiLogMpd("directo-recibido", man.text, 0)
    if InvApiMpdCount(man.text, "<Representation") = 0
        if logs = true then PraxiLogWrite("[Praxi][YouTube][Inv] directo: el manifiesto no contiene representaciones; no se usa DASH.")
        return { ok: false, xml: "", removed: 0, code: man.code, sinRepresentaciones: true }
    end if
    filtered = InvApiStripWebm(man.text)
    if logs = true then InvApiLogMpd("directo-post-filtro", filtered.xml, 0)
    if filtered.removed = 0 or Instr(1, filtered.xml, "video/mp4") = 0 or Instr(1, filtered.xml, "<BaseURL>http") = 0
        if logs = true
            if filtered.removed = 0
                PraxiLogWrite("[Praxi][YouTube][Inv] directo: sin representaciones WebM que descartar; se conserva el flujo anterior.")
            else if Instr(1, filtered.xml, "video/mp4") = 0
                PraxiLogWrite("[Praxi][YouTube][Inv] directo: sin video mp4 tras descartar WebM; se conserva el flujo anterior.")
            else
                PraxiLogWrite("[Praxi][YouTube][Inv] directo: sin BaseURL absoluta tras filtrar; se conserva el flujo anterior.")
            end if
        end if
        return { ok: false, xml: "", removed: filtered.removed, code: man.code }
    end if
    if logs = true then PraxiLogWrite("[Praxi][YouTube][Inv] directo: manifiesto DASH filtrado; representaciones WebM descartadas=" + filtered.removed.ToStr())
    return { ok: true, xml: filtered.xml, removed: filtered.removed, code: man.code }
end function

' Actualiza el manifiesto filtrado de un directo: usa la URL conocida y, si no sirve, la pide de nuevo a la instancia que dio el directo.
function InvApiLiveRefresh(vid as String, u as String, inst as String) as Object
    base = inst
    if base = "" then base = InvApiBase()
    if u <> ""
        known = InvApiLiveManifest(u, false)
        if known.ok = true
            return { ok: true, xml: known.xml, localUrl: u, code: known.code, error: "" }
        end if
    end if
    info = InvApiDashWait(base, vid, 8000)
    if info.ok <> true or InvApiStr(info.url) = ""
        return { ok: false, xml: "", localUrl: "", code: info.code, error: "Sin manifiesto DASH para el directo." }
    end if
    fresh = InvApiLocalUrl(InvApiStr(info.url))
    again = InvApiLiveManifest(fresh, false)
    if again.ok = true
        return { ok: true, xml: again.xml, localUrl: fresh, code: again.code, error: "" }
    end if
    return { ok: false, xml: "", localUrl: fresh, code: again.code, error: "Manifiesto de directo no válido." }
end function

' Directo con manifiesto DASH sin representaciones: no hay DASH reproducible. Si existe HLS se conserva; si no, falla para pasar a la instancia de respaldo.
function InvApiLiveSinDash(res as Object) as Object
    PraxiLogWrite("[Praxi][YouTube][Inv] directo: sin manifiesto DASH reproducible; se descarta DASH.")
    res.directUrl = ""
    res.localUrl = ""
    res.url = ""
    if InvApiStr(res.hlsUrl) = ""
        res.ok = false
        res.error = "El directo no tiene un flujo reproducible en este momento."
    end if
    return res
end function

' Papel de la instancia que dio el resultado, para el log: principal, respaldo o personalizada (guardada en Ajustes).
function InvApiPapel(inst as String) as String
    if InvApiEsRespaldo(inst) then return "respaldo"
    if inst = InvApiBase() then return "principal"
    return "personalizada"
end function

function InvApiDashFiltered(inst as String, vid as String, wantXml as Boolean, maxH as Integer) as Object
    res = InvApiDash(inst, vid)
    res.instanceRole = InvApiPapel(inst)
    if res.ok <> true
        res.action = "dashfiltered"
        return res
    end if
    res.action = "dashfiltered"
    res.xml = ""
    res.directUrl = InvApiStr(res.url)
    res.localUrl = ""
    
    if res.directUrl = "" and InvApiStr(res.hlsUrl) = "" then
        res.ok = false
        res.error = "Sin flujos HLS o DASH disponibles."
        return res
    end if
    
    res.hlsRole = res.instanceRole
    if res.isLive = true and InvApiStr(res.hlsUrl) = "" and inst = InvApiBase()
        res.hlsUrl = InvApiLiveHlsBackup(vid)
        if InvApiStr(res.hlsUrl) <> "" then res.hlsRole = "respaldo"
    end if
    ' Build 564: en directos con HLS, la misma playlist con local=true es la primera alternativa tras el HLS directo.
    res.hlsLocalUrl = ""
    if res.isLive = true and InvApiStr(res.hlsUrl) <> "" then res.hlsLocalUrl = InvApiLocalUrl(InvApiStr(res.hlsUrl))
    PraxiLogWrite("[Praxi][YouTube][Inv] flujos: hls=" + InvApiSiNo(InvApiStr(res.hlsUrl) <> "") + " dash=" + InvApiSiNo(res.directUrl <> "") + " directo=" + InvApiSiNo(res.isLive = true) + " respaldo=" + InvApiSiNo(InvApiEsRespaldo(inst)))
    if res.directUrl <> ""
        res.localUrl = InvApiLocalUrl(res.directUrl)
        if res.isLive = true
            ' Directo: el manifiesto filtrado solo se usa con el servidor local activo. Sin representaciones, DASH se descarta.
            if wantXml = true
                live = InvApiLiveManifest(res.localUrl, true)
                if live.ok = true then res.xml = live.xml
                if live.sinRepresentaciones = true then return InvApiLiveSinDash(res)
            end if
            return res
        end if
        res.url = res.localUrl
        man = InvApiGet(InvApiStr(res.localUrl))
        if man.code <> 200 or man.text = "" or Instr(1, man.text, "<MPD") = 0 or InvApiMpdCount(man.text, "<Representation") = 0
            if InvApiStr(res.hlsUrl) <> ""
                PraxiLogWrite("[Praxi][YouTube][Inv] manifiesto DASH no válido; se conserva HLS y se omiten alternativas DASH. codigo=" + man.code.ToStr() + " mpd=" + InvApiSiNo(Instr(1, man.text, "<MPD") > 0))
                res.directUrl = ""
                res.localUrl = ""
                res.url = ""
                return res
            end if
            PraxiLogWrite("[Praxi][YouTube][Inv] manifiesto DASH: no válido o bloqueado y no hay HLS. Activando respaldo. codigo=" + man.code.ToStr() + " mpd=" + InvApiSiNo(Instr(1, man.text, "<MPD") > 0))
            res.ok = false
            res.error = "Manifiesto no válido y sin flujo HLS en instancia principal."
            return res
        end if
        InvApiLogMpd("recibido", man.text, res.length)
        filtered = InvApiStripWebm(man.text)
        tope = InvApiCapVideoHeight(filtered.xml, maxH)
        InvApiLogMpd("post-filtro", tope.xml, res.length)
        if filtered.removed + tope.removed = 0 or Instr(1, tope.xml, "video/mp4") = 0 or Instr(1, tope.xml, "<BaseURL>http") = 0
            PraxiLogWrite("[Praxi][YouTube][Inv] manifiesto DASH: sin cambios aplicables; se conserva el original.")
            return res
        end if
        if filtered.removed > 0 then PraxiLogWrite("[Praxi][YouTube][Inv] manifiesto DASH: representaciones WebM descartadas; se prepara la alternativa local.")
        if tope.removed > 0 then PraxiLogWrite("[Praxi][YouTube][Inv] tope de calidad " + maxH.ToStr() + "p: representaciones de video descartadas=" + tope.removed.ToStr())
        res.xml = InvApiSetDuration(tope.xml, res.length)
        InvApiLogMpd("entregado-local", res.xml, res.length)
    end if
    return res
end function

' Reproducción: consulta principal y, si la API no entrega flujos, prueba la instancia alternativa.
' La pantalla puede solicitar después un segundo intento explícito si los flujos válidos no reproducen.
function InvApiDashWithBackup(vid as String, wantXml as Boolean, maxH as Integer, guardada as String) as Object
    personal = InvApiPersonalizada(guardada)
    if personal <> ""
        res = InvApiDashFiltered(personal, vid, wantXml, maxH)
        res.instance = personal
        res.backupAttempted = false
        PraxiLogWrite("[Praxi][YouTube][Inv] personalizada: ok=" + InvApiSiNo(res.ok = true) + " codigo=" + res.code.ToStr() + " motivo=" + InvApiStr(res.error))
        if res.ok = true then return res
    end if
    principal = InvApiDashFiltered(InvApiBase(), vid, wantXml, maxH)
    principal.instance = InvApiBase()
    principal.backupAttempted = false
    if principal.ok = true then return principal
    PraxiLogWrite("[Praxi][YouTube][Inv] API principal sin flujos; se consulta la instancia de respaldo.")
    respaldo = InvApiDashRespaldos(vid, wantXml, maxH)
    if respaldo.ok = true then return respaldo
    principal.backupAttempted = true
    return principal
end function

' Prueba las instancias de respaldo en orden y devuelve la primera con flujos válidos. Si ninguna sirve, devuelve la última consultada con backupAttempted=true.
' Los logs usan el número de respaldo, nunca la URL.
function InvApiDashRespaldos(vid as String, wantXml as Boolean, maxH as Integer) as Object
    ultimo = { ok: false, code: 0, error: "No hay instancias de respaldo configuradas.", instance: "", backupAttempted: true }
    lista = InvApiRespaldos()
    n = 0
    for each alt in lista
        n = n + 1
        res = InvApiDashFiltered(alt, vid, wantXml, maxH)
        res.instance = alt
        res.backupAttempted = true
        PraxiLogWrite("[Praxi][YouTube][Inv] respaldo" + n.ToStr() + ": ok=" + InvApiSiNo(res.ok = true) + " codigo=" + res.code.ToStr() + " motivo=" + InvApiStr(res.error))
        if res.ok = true then return res
        ultimo = res
    end for
    return ultimo
end function

' Consulta directamente la instancia alternativa cuando los flujos de la principal no pudieron reproducirse.
function InvApiDashBackup(vid as String, wantXml as Boolean, maxH as Integer) as Object
    return InvApiDashRespaldos(vid, wantXml, maxH)
end function

' Entero de un valor de la API o de la petición; ausente o no numérico da 0.
function InvApiIntOf(val as Dynamic) as Integer
    return Int(Val(InvApiStr(val)))
end function

' Miniatura de una lista: la primera miniatura 16:9 de su primer video. No se usa playlistThumbnail (4:3 con bandas).
function InvApiPlaylistThumb(inst as String, p as Object) as String
    videos = p.videos
    if type(videos) <> "roArray" then return ""
    if videos.Count() = 0 then return ""
    primero = videos[0]
    if type(primero) <> "roAssociativeArray" then return ""
    return InvApiThumb(inst, primero)
end function

' Listas públicas de un canal fijado (primera página de la lista del canal). Si solo hay handle, primero se resuelve el ID.
function InvApiLibraryRow(inst as String, channelId as String, input as String) as Object
    cronometro = CreateObject("roTimespan")
    cronometro.Mark()
    cid = channelId
    if cid = ""
        rres = InvApiResolve(inst, input)
        if rres.ok <> true then return InvApiFail("libraryrow", rres.code, InvApiStr(rres.error))
        cid = InvApiStr(rres.channelId)
    end if
    if cid = "" then return InvApiFail("libraryrow", -4, "No se encontró el canal.")
    res = InvApiGet(inst + "/api/v1/channels/" + cid + "/playlists")
    if res.code <> 200
        InvApiLogList("biblioteca listas", false, res.code, 0, 0, InvApiMotivo(res.code), cronometro)
        fallo = InvApiFail("libraryrow", res.code, InvApiErrText(res.code))
        fallo.channelId = cid
        return fallo
    end if
    parsed = ParseJson(res.text)
    if type(parsed) <> "roAssociativeArray"
        InvApiLogList("biblioteca listas", false, res.code, 0, 0, "respuesta no válida", cronometro)
        fallo = InvApiFail("libraryrow", res.code, "La respuesta de la instancia no es válida.")
        fallo.channelId = cid
        return fallo
    end if
    items = []
    nombre = ""
    list = parsed.playlists
    if type(list) = "roArray"
        for each p in list
            if type(p) = "roAssociativeArray" and p.playlistId <> invalid
                if nombre = "" then nombre = InvApiStr(p.author)
                cuenta = InvApiIntOf(p.videoCount)
                subtitulo = ""
                if cuenta > 0 then subtitulo = cuenta.ToStr() + " videos"
                items.Push({ kind: "playlist", id: InvApiStr(p.playlistId), title: InvApiStr(p.title), "sub": subtitulo, thumb: InvApiPlaylistThumb(inst, p), meta: "", duration: "", count: cuenta })
            end if
        end for
    end if
    InvApiLogList("biblioteca listas", true, res.code, items.Count(), 0, "", cronometro)
    return { action: "libraryrow", ok: true, items: items, url: "", channelId: cid, channelName: nombre, error: "", code: 200 }
end function

' Una página de videos de una lista pública. Los Shorts se omiten; "posicion" conserva el número original en la lista.
function InvApiPlaylistPage(inst as String, listId as String, pagina as Integer) as Object
    cronometro = CreateObject("roTimespan")
    cronometro.Mark()
    res = InvApiGet(inst + "/api/v1/playlists/" + listId + "?page=" + pagina.ToStr())
    if res.code <> 200
        InvApiLogList("lista pagina", false, res.code, 0, 0, InvApiMotivo(res.code), cronometro)
        fallo = InvApiFail("playlistpage", res.code, InvApiErrText(res.code))
        fallo.page = pagina
        return fallo
    end if
    parsed = ParseJson(res.text)
    if type(parsed) <> "roAssociativeArray"
        InvApiLogList("lista pagina", false, res.code, 0, 0, "respuesta no válida", cronometro)
        fallo = InvApiFail("playlistpage", res.code, "La respuesta de la instancia no es válida.")
        fallo.page = pagina
        return fallo
    end if
    items = []
    crudos = 0
    omitidos = 0
    lista = parsed.videos
    if type(lista) = "roArray"
        crudos = lista.Count()
        for each v in lista
            if type(v) = "roAssociativeArray" and v.videoId <> invalid
                if InvApiIsShort(v)
                    omitidos = omitidos + 1
                else
                    items.Push({ kind: "video", id: InvApiStr(v.videoId), title: InvApiStr(v.title), "sub": InvApiStr(v.author), thumb: InvApiThumb(inst, v), meta: InvApiMeta(v), duration: InvApiDurationText(v.lengthSeconds), posicion: InvApiIntOf(v.index) })
                end if
            end if
        end for
    end if
    InvApiLogList("lista pagina", true, res.code, items.Count(), omitidos, "", cronometro)
    return { action: "playlistpage", ok: true, items: items, url: "", channelId: "", error: "", code: 200, page: pagina, crudos: crudos, total: InvApiIntOf(parsed.videoCount) }
end function

' Diagnóstico de directos (build 562): solo escribe en el log; no cambia la reproducción ni devuelve resultados.
' Sondea el HLS de la instancia principal, el mismo HLS con local=true y el manifiesto DASH directo, con el User-Agent del reproductor.
sub InvApiDiagLive(hls as String, direct as String, ua as String)
    if hls <> ""
        InvApiHlsDiag(hls, "directo", ua)
        InvApiHlsDiag(InvApiLocalUrl(hls), "local=true", ua)
    end if
    if direct = "" then return
    man = InvApiHlsGet(direct, 8000, ua)
    PraxiLogWrite("[Praxi][YouTube][Inv] DASH directo diag: manifiesto HTTP=" + man.code.ToStr() + " bytes=" + Len(man.text).ToStr() + " representaciones=" + InvApiMpdCount(man.text, "<Representation").ToStr() + " destino=" + InvApiDestino(direct))
end sub

' Diagnóstico de video grabado (build 564): solo escribe en el log; no cambia la reproducción ni devuelve resultados.
' Sondea el HLS directo y con local=true (si existe) y los manifiestos DASH directo y con local=true.
sub InvApiDiagVod(hls as String, direct as String, localUrl as String, ua as String)
    if hls <> ""
        InvApiHlsDiag(hls, "VOD directo", ua)
        InvApiHlsDiag(InvApiLocalUrl(hls), "VOD local=true", ua)
    end if
    InvApiDiagDash(direct, "VOD DASH directo", ua)
    InvApiDiagDash(localUrl, "VOD DASH local=true", ua)
end sub

' Manifiesto DASH de diagnóstico: código HTTP, tamaño, si es MPD y representaciones. Nunca registra la URL.
sub InvApiDiagDash(url as String, etiqueta as String, ua as String)
    if url = "" then return
    man = InvApiHlsGet(url, 8000, ua)
    PraxiLogWrite("[Praxi][YouTube][Inv] " + etiqueta + " diag: manifiesto HTTP=" + man.code.ToStr() + " bytes=" + Len(man.text).ToStr() + " mpd=" + InvApiSiNo(Instr(1, man.text, "<MPD") > 0) + " representaciones=" + InvApiMpdCount(man.text, "<Representation").ToStr() + " destino=" + InvApiDestino(url))
end sub

' Diagnóstico de un HLS de directo: playlist maestra, primera variante y cabecera del primer segmento (rango de 1 KB).
sub InvApiHlsDiag(master as String, etiqueta as String, ua as String)
    if master = "" then return
    r = InvApiHlsGet(master, 8000, ua)
    lineas = InvApiHlsLines(r.text)
    variantes = 0
    for i = 0 to lineas.Count() - 1
        if Instr(1, lineas[i], "#EXT-X-STREAM-INF") = 1 then variantes = variantes + 1
    end for
    PraxiLogWrite("[Praxi][YouTube][Inv] HLS " + etiqueta + " diag: maestra HTTP=" + r.code.ToStr() + " bytes=" + Len(r.text).ToStr() + " variantes=" + variantes.ToStr() + " destino=" + InvApiDestino(master))
    if r.code <> 200 or variantes = 0
        PraxiLogWrite("[Praxi][YouTube][Inv] HLS " + etiqueta + " diag: sin variantes utilizables; no se piden más partes.")
        return
    end if
    n = 0
    primera = ""
    for i = 0 to lineas.Count() - 1
        if Instr(1, lineas[i], "#EXT-X-STREAM-INF") = 1
            n = n + 1
            if n <= 8 then PraxiLogWrite("[Praxi][YouTube][Inv] HLS " + etiqueta + " diag: variante " + n.ToStr() + " codecs=" + InvApiHlsAttr(lineas[i], "CODECS") + " resolucion=" + InvApiHlsAttr(lineas[i], "RESOLUTION"))
            if primera = ""
                j = i + 1
                while j < lineas.Count()
                    if Left(lineas[j], 1) <> "#" then exit while
                    j = j + 1
                end while
                if j < lineas.Count() then primera = lineas[j]
            end if
        end if
    end for
    if primera = ""
        PraxiLogWrite("[Praxi][YouTube][Inv] HLS " + etiqueta + " diag: no se encontró URI de la primera variante; no se pide.")
        return
    end if
    urlVar = InvApiHlsResolve(master, primera)
    if urlVar = ""
        PraxiLogWrite("[Praxi][YouTube][Inv] HLS " + etiqueta + " diag: URI de la primera variante no válida; no se pide.")
        return
    end if
    v = InvApiHlsGet(urlVar, 8000, ua)
    vl = InvApiHlsLines(v.text)
    segmentos = 0
    primerSeg = ""
    mapa = "no"
    for i = 0 to vl.Count() - 1
        if Instr(1, vl[i], "#EXT-X-MAP") = 1 then mapa = "si"
        if Left(vl[i], 1) <> "#"
            segmentos = segmentos + 1
            if primerSeg = "" then primerSeg = vl[i]
        end if
    end for
    PraxiLogWrite("[Praxi][YouTube][Inv] HLS " + etiqueta + " diag: primera variante HTTP=" + v.code.ToStr() + " bytes=" + Len(v.text).ToStr() + " segmentos=" + segmentos.ToStr() + " mapa=" + mapa + " destino=" + InvApiDestino(urlVar))
    if v.code <> 200 or primerSeg = ""
        PraxiLogWrite("[Praxi][YouTube][Inv] HLS " + etiqueta + " diag: la primera variante no lista segmentos utilizables; no se pide el segmento.")
        return
    end if
    urlSeg = InvApiHlsResolve(urlVar, primerSeg)
    if urlSeg = ""
        PraxiLogWrite("[Praxi][YouTube][Inv] HLS " + etiqueta + " diag: URI del primer segmento no válida; no se pide.")
        return
    end if
    s = InvApiHlsRange(urlSeg, 8000, ua)
    PraxiLogWrite("[Praxi][YouTube][Inv] HLS " + etiqueta + " diag: primer segmento HTTP=" + s.code.ToStr() + " destino=" + InvApiDestino(urlSeg))
end sub

' Líneas no vacías de una playlist HLS, sin retorno de carro.
function InvApiHlsLines(texto as String) as Object
    lineas = []
    for each parte in texto.Tokenize(Chr(10))
        limpia = parte.Trim()
        if limpia <> "" then lineas.Push(limpia)
    end for
    return lineas
end function

' Valor de un atributo HLS (CODECS, RESOLUTION): entre comillas o hasta la siguiente coma. "-" si no existe.
function InvApiHlsAttr(linea as String, nombre as String) as String
    p = Instr(1, linea, nombre + "=")
    if p = 0 then return "-"
    resto = Mid(linea, p + Len(nombre) + 1)
    if Left(resto, 1) = Chr(34)
        resto = Mid(resto, 2)
        q = Instr(1, resto, Chr(34))
        if q = 0 then return resto
        return Left(resto, q - 1)
    end if
    q = Instr(1, resto, ",")
    if q = 0 then return resto
    return Left(resto, q - 1)
end function

' URL absoluta de una URI de playlist: absoluta, de ruta (/...) o relativa a la playlist base, sin query.
function InvApiHlsResolve(base as String, uri as String) as String
    if LCase(Left(uri, 4)) = "http" then return uri
    b = base
    qp = Instr(1, b, "?")
    if qp > 0 then b = Left(b, qp - 1)
    if Left(uri, 1) = "/"
        p = Instr(9, b, "/")
        if p = 0 then return ""
        return Left(b, p - 1) + uri
    end if
    p = 0
    q = Instr(1, b, "/")
    while q > 0
        p = q
        q = Instr(p + 1, b, "/")
    end while
    if p = 0 then return ""
    return Left(b, p) + uri
end function

' Petición GET de diagnóstico con el User-Agent indicado y tiempo límite en milisegundos. Devuelve código y texto.
function InvApiHlsGet(url as String, ms as Integer, ua as String) as Object
    if ua = "" then ua = InvApiUa()
    transfer = CreateObject("roUrlTransfer")
    port = CreateObject("roMessagePort")
    transfer.setMessagePort(port)
    transfer.setCertificatesFile("common:/certs/ca-bundle.crt")
    transfer.initClientCertificates()
    transfer.addHeader("User-Agent", ua)
    transfer.SetUrl(url)
    transfer.AsyncGetToString()
    msg = wait(ms, port)
    if type(msg) = "roUrlEvent"
        return { code: msg.GetResponseCode(), text: InvApiText(msg.GetString()) }
    end if
    transfer.AsyncCancel()
    return { code: -1, text: "" }
end function

' Pide solo el inicio de un recurso (cabecera Range) para comprobar el acceso sin bajar el segmento completo.
function InvApiHlsRange(url as String, ms as Integer, ua as String) as Object
    if ua = "" then ua = InvApiUa()
    transfer = CreateObject("roUrlTransfer")
    port = CreateObject("roMessagePort")
    transfer.setMessagePort(port)
    transfer.setCertificatesFile("common:/certs/ca-bundle.crt")
    transfer.initClientCertificates()
    transfer.addHeader("User-Agent", ua)
    transfer.addHeader("Range", "bytes=0-1023")
    transfer.SetUrl(url)
    transfer.AsyncGetToString()
    msg = wait(ms, port)
    if type(msg) = "roUrlEvent"
        return { code: msg.GetResponseCode() }
    end if
    transfer.AsyncCancel()
    return { code: -1 }
end function

' Host de una URL en minúsculas, sin esquema, ruta ni consulta. Solo sirve para comparar; nunca se registra.
function InvApiHostOf(u as String) as String
    resto = u
    p = Instr(1, resto, "://")
    if p > 0 then resto = Mid(resto, p + 3)
    q = Instr(1, resto, "/")
    if q > 0 then resto = Left(resto, q - 1)
    q = Instr(1, resto, "?")
    if q > 0 then resto = Left(resto, q - 1)
    return LCase(resto)
end function

' Destino de una URL para el log: "googlevideo", "instancia" (principal o respaldo) u "otro". Nunca registra la URL.
function InvApiDestino(u as String) as String
    if u = "" then return "n/d"
    if Instr(1, LCase(u), "googlevideo.com") > 0 then return "googlevideo"
    host = InvApiHostOf(u)
    if host = InvApiHostOf(InvApiBase()) then return "instancia"
    lista = InvApiRespaldos()
    for each alt in lista
        if host = InvApiHostOf(alt) then return "instancia"
    end for
    return "otro"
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
    if action = "search"
        m.top.result = InvApiSearch(inst, InvApiStr(req.input), InvApiStr(req.region), InvApiStr(req.lang))
        return
    end if
    if action = "popular"
        m.top.result = InvApiPopular(inst)
        return
    end if
    ' Filas de Inicio: van por invHomeTask; "gen" descarta respuestas de una sesión anterior y "slot" ubica la fila.
    if action = "homerow"
        pagina = 1
        if req.page <> invalid then pagina = req.page
        result = InvApiHomeRow(inst, InvApiStr(req.input), InvApiStr(req.id), InvApiStr(req.channelId), InvApiStr(req.region), InvApiStr(req.lang), pagina)
        result.gen = req.gen
        result.slot = req.slot
        result.page = pagina
        m.top.result = result
        return
    end if
    ' Biblioteca: listas de un canal fijado; "gen" descarta respuestas de una sesión anterior y "slot" ubica la fila.
    if action = "libraryrow"
        result = InvApiLibraryRow(inst, InvApiStr(req.channelId), InvApiStr(req.input))
        result.gen = req.gen
        result.slot = req.slot
        m.top.result = result
        return
    end if
    ' Cuadrícula de una lista: "token" (en input) identifica la apertura; las páginas de otra apertura se descartan.
    if action = "playlistpage"
        pagina = InvApiIntOf(req.page)
        if pagina < 1 then pagina = 1
        result = InvApiPlaylistPage(inst, InvApiStr(req.id), pagina)
        result.gen = req.gen
        result.id = InvApiStr(req.id)
        result.token = InvApiStr(req.input)
        m.top.result = result
        return
    end if
    ' Listas de Shorts: van por invHomeTask; "gen" permite descartar respuestas de una sesión anterior.
    if action = "shorts"
        result = InvApiShorts(inst, InvApiStr(req.region), InvApiStr(req.lang))
        result.gen = req.gen
        m.top.result = result
        return
    end if
    if action = "dash"
        m.top.result = InvApiDash(inst, InvApiStr(req.id))
        return
    end if
    if action = "dashfiltered"
        videoId = InvApiStr(req.id)
        result = InvApiDashWithBackup(videoId, req.wantXml = true, InvApiIntOf(req.maxHeight), InvApiStr(req.customInstance))
        result.videoId = videoId
        m.top.result = result
        return
    end if
    if action = "dashlive"
        videoId = InvApiStr(req.id)
        result = InvApiLiveRefresh(videoId, InvApiStr(req.url), InvApiStr(req.inst))
        result.action = "dashlive"
        result.videoId = videoId
        m.top.result = result
        return
    end if
    if action = "dashbackup"
        videoId = InvApiStr(req.id)
        result = InvApiDashBackup(videoId, req.wantXml = true, InvApiIntOf(req.maxHeight))
        result.action = "dashbackup"
        result.videoId = videoId
        m.top.result = result
        return
    end if
    ' Diagnóstico de directos: solo escribe en el log; no devuelve resultado a la reproducción.
    if action = "livediag"
        InvApiDiagLive(InvApiStr(req.url), InvApiStr(req.directUrl), InvApiStr(req.ua))
        return
    end if
    ' Diagnóstico de video grabado (build 564): solo escribe en el log; no devuelve resultado a la reproducción.
    if action = "voddiag"
        InvApiDiagVod(InvApiStr(req.url), InvApiStr(req.directUrl), InvApiStr(req.localUrl), InvApiStr(req.ua))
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
