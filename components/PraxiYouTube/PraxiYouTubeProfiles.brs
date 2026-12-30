' Perfil local de Praxi dentro del módulo de YouTube.
' Todos los datos del módulo (búsquedas recientes, canales de Biblioteca, posiciones de reproducción y
' preferencias) se guardan en la sección PraxiYouTube_<id> del perfil activo de Praxi.
' El módulo no tiene inicio de sesión ni usa registros de otros reproductores.

function PraxiYouTubeProfileSection(profileId as String) as Object
    if profileId = "" then return invalid
    return CreateObject("roRegistrySection", "PraxiYouTube_" + profileId)
end function

' Lee el perfil activo del almacenamiento, la misma fuente que usa el menú principal.
function PraxiYouTubeActiveProfileId() as String
    reg = CreateObject("roRegistrySection", "PraxiProfiles")
    if reg = invalid then return ""
    id = reg.Read("active_id")
    if id = invalid then return ""
    return id
end function

' Canales de Biblioteca por perfil: lista ordenada de { handle, id, name }, máximo diez.
' Clave inv_channels. La clave inv_channel (un solo canal, build 353) se lee como respaldo y no se borra.
function PraxiInvChannelMax() as Integer
    return 10
end function

' Texto que escribe el usuario (handle, @handle, URL o ID UC...) → handle o id. No consulta la red.
function PraxiInvChannelParse(texto as String) as Object
    t = texto.Trim()
    if t = "" then return { handle: "", id: "" }
    inicio = Instr(1, t, "/channel/")
    if inicio > 0
        cand = Mid(t, inicio + 9, 24)
        if Len(cand) = 24 and Left(cand, 2) = "UC" then return { handle: "", id: cand }
    end if
    if Len(t) = 24 and Left(t, 2) = "UC" then return { handle: "", id: t }
    if Instr(1, LCase(t), "youtube.com/") > 0
        seg = ""
        for each parte in t.Split("/")
            if parte <> "" then seg = parte
        end for
        q = Instr(1, seg, "?")
        if q > 0 then seg = Left(seg, q - 1)
        t = seg
    end if
    if Left(t, 1) = "@" then t = Mid(t, 2)
    if t = "" or Instr(1, t, " ") > 0 then return { handle: "", id: "" }
    return { handle: t, id: "" }
end function

' Mensaje para la persona según el resultado de PraxiInvChannelAdd.
function PraxiInvChannelMessage(res as String) as String
    if res = "ok" then return "Canal agregado a Biblioteca."
    if res = "duplicado" then return "Ese canal ya está en Biblioteca."
    if res = "limite" then return "Biblioteca admite hasta 10 canales. Quita uno para agregar otro."
    if res = "vacio" then return "Escribe un handle (@canal), una URL o un ID de canal (UC...)."
    return "No se pudo guardar el canal."
end function

' Lista de canales del perfil. Si todavía no existe la clave nueva, usa el canal único anterior.
function PraxiInvChannelsRead(profileId as String) as Object
    lista = []
    section = PraxiYouTubeProfileSection(profileId)
    if section = invalid then return lista
    raw = section.Read("inv_channels")
    if raw <> invalid and raw <> ""
        parsed = ParseJson(raw)
        if type(parsed) = "roArray"
            for each rec in parsed
                normal = PraxiInvChannelNormal(rec)
                if normal <> invalid then lista.Push(normal)
            end for
        end if
        return lista
    end if
    legado = section.Read("inv_channel")
    if legado <> invalid and legado <> ""
        normal = PraxiInvChannelNormal(ParseJson(legado))
        if normal <> invalid then lista.Push(normal)
    end if
    return lista
end function

function PraxiInvChannelNormal(rec as Dynamic) as Dynamic
    if type(rec) <> "roAssociativeArray" then return invalid
    handle = PraxiInvText(rec.handle)
    id = PraxiInvText(rec.id)
    if handle = "" and id = "" then return invalid
    nombre = PraxiInvText(rec.name)
    if nombre = "" then nombre = handle
    if nombre = "" then nombre = id
    return { handle: handle, id: id, name: nombre }
end function

function PraxiInvText(val as Dynamic) as String
    if val = invalid then return ""
    if GetInterface(val, "ifString") <> invalid then return val
    return ""
end function

function PraxiInvChannelsWrite(profileId as String, lista as Object) as Boolean
    section = PraxiYouTubeProfileSection(profileId)
    if section = invalid then return false
    section.Write("inv_channels", FormatJson(lista))
    return section.Flush()
end function

' Canal que usa el módulo sin Biblioteca (el primero de la lista), o invalid si no hay canales.
function PraxiInvChannelRead(profileId as String) as Object
    lista = PraxiInvChannelsRead(profileId)
    if lista.Count() = 0 then return invalid
    return lista[0]
end function

' Agrega un canal. Devuelve "ok", "duplicado", "limite", "vacio" o "error".
function PraxiInvChannelAdd(profileId as String, handle as String, id as String) as String
    if handle = "" and id = "" then return "vacio"
    lista = PraxiInvChannelsRead(profileId)
    if lista.Count() >= PraxiInvChannelMax() then return "limite"
    for each rec in lista
        if id <> "" and rec.id = id then return "duplicado"
        if handle <> "" and LCase(rec.handle) = LCase(handle) then return "duplicado"
    end for
    nombre = handle
    if nombre = "" then nombre = id
    lista.Push({ handle: handle, id: id, name: nombre })
    if PraxiInvChannelsWrite(profileId, lista) then return "ok"
    return "error"
end function

' Quita el canal de la posición indicada.
function PraxiInvChannelRemove(profileId as String, indice as Integer) as Boolean
    lista = PraxiInvChannelsRead(profileId)
    if indice < 0 or indice >= lista.Count() then return false
    lista.Delete(indice)
    return PraxiInvChannelsWrite(profileId, lista)
end function

' Completa el ID o el nombre visible de un canal guardado (lo busca por handle o por id). Solo escribe si cambia.
function PraxiInvChannelUpdate(profileId as String, handle as String, id as String, nombre as String) as Boolean
    lista = PraxiInvChannelsRead(profileId)
    cambio = false
    for each rec in lista
        coincide = false
        if handle <> "" and LCase(rec.handle) = LCase(handle) then coincide = true
        if id <> "" and rec.id = id then coincide = true
        if coincide
            if id <> "" and rec.id <> id
                rec.id = id
                cambio = true
            end if
            automatico = (rec.name = rec.handle or rec.name = rec.id or rec.name = "")
            if nombre <> "" and automatico and rec.name <> nombre
                rec.name = nombre
                cambio = true
            end if
            exit for
        end if
    end for
    if cambio <> true then return true
    return PraxiInvChannelsWrite(profileId, lista)
end function
