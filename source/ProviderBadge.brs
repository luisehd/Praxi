' Identidad visual interna de proveedores. El nombre real NUNCA se muestra al usuario.
' La UI usa "Opción N"; el color y el código solo identifican internamente.
function PraxiProviderBadge(providerId as String) as Object
    id = LCase(providerId.Trim())
    if id = "lamovie"     then return { code: "LM", color: "0x3B82F6FF", tint: "0x3B82F62E" }
    if id = "allcalidad"  then return { code: "AC", color: "0x22C55EFF", tint: "0x22C55E2E" }
    if id = "cinecalidad" then return { code: "CC", color: "0xF59E0BFF", tint: "0xF59E0B2E" }
    if id = "seriesmetro" then return { code: "SM", color: "0x06B6D4FF", tint: "0x06B6D42E" }
    if id = "cinehax"     then return { code: "CH", color: "0xEF4444FF", tint: "0xEF44442E" }
    return { code: "??", color: "0x64748BFF", tint: "0x64748B2E" }
end function

function PraxiProviderColor(providerId as String) as String
    return PraxiProviderBadge(providerId).color
end function

function PraxiProviderCode(providerId as String) as String
    return PraxiProviderBadge(providerId).code
end function

' Código neutro para logs VOD. Los logs nunca muestran nombres ni códigos de insignia de proveedores.
function PraxiProviderLogCode(providerId as String) as String
    id = LCase(providerId.Trim())
    if id = "cinehax" then return "V1"
    if id = "seriesmetro" then return "V2"
    if id = "cinecalidad" then return "V3"
    if id = "lamovie" then return "V4"
    if id = "allcalidad" then return "V5"
    if id = "multirepo" then return "V6"
    return "--"
end function

function PraxiProviderTag(providerId as String) as String
    return "[" + PraxiProviderCode(providerId) + "]"
end function

function PraxiColorForCode(code as String) as String
    c = UCase(code.Trim())
    if c = "LM" then return "0x3B82F6FF"
    if c = "AC" then return "0x22C55EFF"
    if c = "CC" then return "0xF59E0BFF"
    if c = "SM" then return "0x06B6D4FF"
    if c = "CH" then return "0xEF4444FF"
    return "0x64748BFF"
end function
