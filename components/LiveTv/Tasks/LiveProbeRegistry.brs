' Registro local de canales sin respuesta en las listas fijas de TV en vivo (sección PraxiTvSondeo).
' Guarda solo la clave del canal (nombre normalizado y región), los fallos por carga y la fecha de registro.
' No guarda URLs ni datos de rendimiento.
' Un canal se registra al fallar en dos cargas distintas; el registro caduca a las 6 horas y conserva como máximo 200 entradas.

function LiveNoResponseSection() as Object
    return CreateObject("roRegistrySection", "PraxiTvSondeo")
end function

function LiveNoResponseTtlSeconds() as Integer
    return 21600
end function

function LiveNoResponseMaxEntries() as Integer
    return 200
end function

function LiveNoResponseKey(channel as Object) as String
    key = LiveFavoriteKey(channel)
    if key = "" then return ""
    return Left(key, 120)
end function

' Valor guardado: "fallos|cargaDelPrimerFallo|fechaDeRegistro". La fecha es 0 mientras el canal no esté registrado.
function LiveNoResponseParse(value as String) as Object
    parts = value.Split("|")
    if parts.Count() < 3 then return { count: 0, load: "", registeredAt: 0 }
    return { count: Val(parts[0]), load: parts[1], registeredAt: Val(parts[2]) }
end function

function LiveNoResponseNowText() as String
    return PraxiTimeNowEpoch().ToStr()
end function

' True si el canal está registrado y no ha caducado. Una entrada caducada se elimina.
function LiveNoResponseIsRegistered(channel as Object) as Boolean
    key = LiveNoResponseKey(channel)
    if key = "" then return false
    reg = LiveNoResponseSection()
    if reg = invalid or not reg.Exists(key) then return false
    entry = LiveNoResponseParse(reg.Read(key))
    if entry.registeredAt <= 0 then return false
    now = Val(LiveNoResponseNowText())
    if now <= 0 then return true
    if now - entry.registeredAt < LiveNoResponseTtlSeconds() then return true
    reg.Delete(key)
    reg.Flush()
    return false
end function

' Un fallo cuenta una vez por carga. El fallo en una carga distinta a la del primero registra el canal.
sub LiveNoResponseStrike(channel as Object, loadTag as String)
    key = LiveNoResponseKey(channel)
    if key = "" or loadTag = "" then return
    reg = LiveNoResponseSection()
    entry = { count: 0, load: "", registeredAt: 0 }
    if reg.Exists(key) then entry = LiveNoResponseParse(reg.Read(key))
    if entry.registeredAt > 0 then return
    if entry.count >= 1 and entry.load = loadTag then return
    if entry.count >= 1
        reg.Write(key, "2|" + loadTag + "|" + LiveNoResponseNowText())
    else
        reg.Write(key, "1|" + loadTag + "|0")
    end if
    m.liveNoResponseDirty = true
    LiveNoResponsePrune()
end sub

' Un canal que vuelve a responder sale del registro.
sub LiveNoResponseClear(channel as Object)
    key = LiveNoResponseKey(channel)
    if key = "" then return
    reg = LiveNoResponseSection()
    if reg.Exists(key)
        reg.Delete(key)
        m.liveNoResponseDirty = true
    end if
end sub

' Escribe en el registro solo si hubo cambios desde la última escritura (una vez por lote).
sub LiveNoResponseFlush()
    if m.liveNoResponseDirty <> true then return
    m.liveNoResponseDirty = false
    reg = LiveNoResponseSection()
    if reg <> invalid then reg.Flush()
end sub

' Con más de 200 entradas se eliminan primero las de un solo fallo y luego las registradas más antiguas.
sub LiveNoResponsePrune()
    reg = LiveNoResponseSection()
    if reg = invalid then return
    keys = reg.GetKeyList()
    extra = keys.Count() - LiveNoResponseMaxEntries()
    if extra <= 0 then return
    ranked = []
    for each key in keys
        entry = LiveNoResponseParse(reg.Read(key))
        ranked.Push({ key: key, at: entry.registeredAt })
    end for
    for i = 0 to ranked.Count() - 2
        for j = i + 1 to ranked.Count() - 1
            if ranked[j].at < ranked[i].at
                swap = ranked[i]
                ranked[i] = ranked[j]
                ranked[j] = swap
            end if
        end for
    end for
    for i = 0 to extra - 1
        reg.Delete(ranked[i].key)
    end for
    m.liveNoResponseDirty = true
end sub
