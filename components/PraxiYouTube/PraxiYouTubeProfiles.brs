' Perfil local de Praxi dentro del módulo de YouTube.
' Todos los datos del módulo (búsquedas recientes, canal fijado, posiciones de reproducción y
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

' Canal fijado por perfil (build 353). Sin sesión: sólo id y handle públicos del canal.
function PraxiInvChannelRead(profileId as String) as Object
    section = PraxiYouTubeProfileSection(profileId)
    if section = invalid then return invalid
    raw = section.Read("inv_channel")
    if raw = invalid or raw = "" then return invalid
    parsed = ParseJson(raw)
    if type(parsed) <> "roAssociativeArray" then return invalid
    return parsed
end function

function PraxiInvChannelWrite(profileId as String, channel as Object) as Boolean
    section = PraxiYouTubeProfileSection(profileId)
    if section = invalid then return false
    section.Write("inv_channel", FormatJson(channel))
    section.Flush()
    return true
end function

function PraxiInvChannelClear(profileId as String) as Boolean
    section = PraxiYouTubeProfileSection(profileId)
    if section = invalid then return false
    section.Delete("inv_channel")
    section.Flush()
    return true
end function
