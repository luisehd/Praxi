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

' Fuentes combinadas en las seis categorías y en cada selección de país.
function LiveSourceList(sourceKey as String) as Object
    sources = []
    sources.Push({
        name: "IPTV-SV",
        url: "https://raw.githubusercontent.com/JMigue85/IPTV-SV/refs/heads/main/IPTVSV.m3u",
        filterCountry: (sourceKey <> "spa" and sourceKey <> "all")
    })
    if sourceKey = "spa" or sourceKey = "all"
        sources.Push({
            name: "Alplox",
            url: "https://raw.githubusercontent.com/Alplox/json-teles/refs/heads/main/channels.m3u",
            filterCountry: false
        })
        sources.Push({
            name: "iptv-org LATAM",
            url: "https://iptv-org.github.io/iptv/regions/latam.m3u",
            filterCountry: false
        })
        sources.Push({
            name: "iptv-org Español",
            url: "https://iptv-org.github.io/iptv/languages/spa.m3u",
            filterCountry: false
        })
    else if LiveCountryIsKnown(sourceKey)
        if LiveAlploxHasCountryPlaylist(sourceKey)
            sources.Push({
                name: "Alplox",
                url: "https://raw.githubusercontent.com/Alplox/json-teles/refs/heads/main/m3u-playlists/" + sourceKey + ".m3u",
                filterCountry: false
            })
        else
            sources.Push({
                name: "Alplox",
                url: "https://raw.githubusercontent.com/Alplox/json-teles/refs/heads/main/channels.m3u",
                filterCountry: true
            })
        end if
        sources.Push({
            name: "iptv-org País",
            url: "https://iptv-org.github.io/iptv/countries/" + sourceKey + ".m3u",
            filterCountry: false
        })
        sources.Push({
            name: "iptv-org LATAM",
            url: "https://iptv-org.github.io/iptv/regions/latam.m3u",
            filterCountry: true
        })
        sources.Push({
            name: "iptv-org Español",
            url: "https://iptv-org.github.io/iptv/languages/spa.m3u",
            filterCountry: true
        })
    end if
    return sources
end function

function LiveAlploxHasCountryPlaylist(code as String) as Boolean
    supported = ["ar", "cl", "co", "ec", "es", "hn", "mx", "pe", "ve"]
    for each item in supported
        if item = code then return true
    end for
    return false
end function

function LiveSourceUrl(sourceKey as String) as String
    if sourceKey = "spa" then return "https://iptv-org.github.io/iptv/languages/spa.m3u"
    if LiveCountryIsKnown(sourceKey) then return "https://iptv-org.github.io/iptv/countries/" + sourceKey + ".m3u"
    return ""
end function
