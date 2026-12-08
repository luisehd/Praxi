' Catálogo de países de habla hispana para la TV en vivo (módulo independiente).
' Cada lista sale de iptv-org: https://iptv-org.github.io/iptv/countries/<codigo>.m3u
' El orden de la lista es el orden en que se muestran las tarjetas de países.

function LiveCountryCatalog() as Object
    return [
        { code: "ar", name: "Argentina" },
        { code: "bo", name: "Bolivia" },
        { code: "cl", name: "Chile" },
        { code: "co", name: "Colombia" },
        { code: "cr", name: "Costa Rica" },
        { code: "cu", name: "Cuba" },
        { code: "ec", name: "Ecuador" },
        { code: "sv", name: "El Salvador" },
        { code: "es", name: "España" },
        { code: "gt", name: "Guatemala" },
        { code: "gq", name: "Guinea Ecuatorial" },
        { code: "hn", name: "Honduras" },
        { code: "mx", name: "México" },
        { code: "ni", name: "Nicaragua" },
        { code: "pa", name: "Panamá" },
        { code: "py", name: "Paraguay" },
        { code: "pe", name: "Perú" },
        { code: "pr", name: "Puerto Rico" },
        { code: "do", name: "República Dominicana" },
        { code: "uy", name: "Uruguay" },
        { code: "ve", name: "Venezuela" }
    ]
end function

function LiveCountryIsKnown(code as String) as Boolean
    for each country in LiveCountryCatalog()
        if country.code = code then return true
    end for
    return false
end function

function LiveCountryName(code as String) as String
    for each country in LiveCountryCatalog()
        if country.code = code then return country.name
    end for
    return ""
end function

' Devuelve la URL de la lista de una fuente: "spa" (idioma español) o el código de un país.
' Devuelve "" si la fuente no existe; así una petición inventada no llega a la red.
function LiveSourceUrl(sourceKey as String) as String
    if sourceKey = "spa" then return "https://iptv-org.github.io/iptv/languages/spa.m3u"
    if LiveCountryIsKnown(sourceKey) then return "https://iptv-org.github.io/iptv/countries/" + sourceKey + ".m3u"
    return ""
end function
