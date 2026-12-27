' Catálogo fijo de países de TV en vivo y fuentes M3U autorizadas para Praxi.
' Las listas generales se combinan entre sí; cuatro países suman su lista Cat a iptv-org.

function LiveCountryCatalog() as Object
    return [
        { code: "mx", name: "México" },
        { code: "ar", name: "Argentina" },
        { code: "co", name: "Colombia" },
        { code: "cl", name: "Chile" },
        { code: "pe", name: "Perú" },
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

' Fuentes generales únicas para categorías editoriales, Búsqueda, Favoritos y Todos los canales.
' Las selecciones de país consultan únicamente la lista nacional correspondiente.
function LiveSourceList(sourceKey as String) as Object
    sources = []
    if sourceKey = "spa" or sourceKey = "all"
        sources.Push({
            code: "S1",
            name: "IPTV-SV",
            url: "https://raw.githubusercontent.com/JMigue85/IPTV-SV/refs/heads/main/IPTVSV.m3u",
            filterCountry: false
        })
        sources.Push({
            code: "S2",
            name: "iptv-org Hispanoamérica",
            url: "https://iptv-org.github.io/iptv/regions/hispam.m3u",
            filterCountry: false
        })
        sources.Push({
            code: "S3",
            name: "Nexonic Español",
            url: "https://nexonic-technologies.github.io/nexonic-iptv/playlists/languages/es.m3u",
            filterCountry: false
        })
        sources.Push({
            code: "S4",
            name: "TecnoTV Master",
            url: "https://tecnotv.club/489m/listamaster.m3u",
            filterCountry: false
        })
        sources.Push({
            code: "S5",
            name: "Cat Latinoamérica",
            url: "https://raw.githubusercontent.com/luisehd/Praxi/main/Cat/all_latin_america.m3u8",
            filterCountry: false
        })
    else if LiveCountryIsKnown(sourceKey)
        sources.Push({
            code: "C-" + UCase(sourceKey),
            name: "iptv-org " + LiveCountryName(sourceKey),
            url: LiveSourceUrl(sourceKey),
            filterCountry: false
        })
        countryCatUrl = LiveCountryCatUrl(sourceKey)
        if countryCatUrl <> ""
            sources.Push({
                code: "C-" + UCase(sourceKey) + "-CAT",
                name: "Cat " + LiveCountryName(sourceKey),
                url: countryCatUrl,
                filterCountry: false
            })
        end if
    end if
    return sources
end function

function LiveCountryCatUrl(sourceKey as String) as String
    if sourceKey = "mx"
        return "https://raw.githubusercontent.com/luisehd/Praxi/main/Cat/mexico.m3u8"
    end if
    if sourceKey = "ar"
        return "https://raw.githubusercontent.com/luisehd/Praxi/main/Cat/argentina.m3u8"
    end if
    if sourceKey = "cl"
        return "https://raw.githubusercontent.com/luisehd/Praxi/main/Cat/chile.m3u8"
    end if
    if sourceKey = "co"
        return "https://raw.githubusercontent.com/luisehd/Praxi/main/Cat/colombia.m3u8"
    end if
    return ""
end function

function LiveSourceUrl(sourceKey as String) as String
    if sourceKey = "spa"
        return "https://nexonic-technologies.github.io/nexonic-iptv/playlists/languages/es.m3u"
    end if
    if LiveCountryIsKnown(sourceKey)
        return "https://iptv-org.github.io/iptv/countries/" + sourceKey + ".m3u"
    end if
    return ""
end function
