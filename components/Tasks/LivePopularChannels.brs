' Catálogo editorial de canales populares. No representa estadísticas de audiencia.
' Las coincidencias son deliberadamente exactas tras normalizar calidad y región,
' para evitar falsos positivos como TNT Sports o ESPN 2 dentro de ESPN.

function LivePopularCatalog() as Object
    return [
        { name: "TNT", aliases: ["tnt", "tnt latino", "tnt latam", "tnt mexico"] }
        { name: "Space", aliases: ["space", "space latino", "space latam", "space mexico"] }
        { name: "Universal TV", aliases: ["universal tv", "universal channel", "universal tv latino"] }
        { name: "Star Channel", aliases: ["star channel", "fox channel", "fox channel latam"] }
        { name: "Warner Channel", aliases: ["warner channel", "warner"] }
        { name: "Distrito Comedia", aliases: ["distrito comedia"] }
        { name: "Discovery Kids", aliases: ["discovery kids", "discovery kids latino"] }
        { name: "Cartoon Network", aliases: ["cartoon network", "cartoon network latino"] }
        { name: "ESPN", aliases: ["espn", "espn latino"] }
        { name: "Cinecanal", aliases: ["cinecanal"] }
        { name: "Sony Channel", aliases: ["sony channel", "sony"] }
        { name: "AXN", aliases: ["axn"] }
        { name: "History", aliases: ["history", "history channel"] }
        { name: "Discovery Channel", aliases: ["discovery channel"] }
        { name: "Fox Sports", aliases: ["fox sports", "fox sports latino"] }
        { name: "Nickelodeon", aliases: ["nickelodeon", "nick"] }
        { name: "Disney Channel", aliases: ["disney channel", "disney"] }
        { name: "HBO", aliases: ["hbo", "hbo latino"] }
        { name: "Cinemax", aliases: ["cinemax"] }
        { name: "FX", aliases: ["fx", "fx latino"] }
        { name: "TLNovelas", aliases: ["tlnovelas", "tl novelas"] }
        { name: "A&E", aliases: ["a e", "ae", "a and e"] }
        { name: "Comedy Central", aliases: ["comedy central"] }
        { name: "MTV", aliases: ["mtv", "mtv latino"] }
        { name: "Studio Universal", aliases: ["studio universal"] }
        { name: "ESPN 2", aliases: ["espn 2", "espn2"] }
        { name: "TUDN", aliases: ["tudn"] }
        { name: "Golden", aliases: ["golden", "golden latino"] }
        { name: "Investigation Discovery", aliases: ["investigation discovery", "discovery investigation", "id"] }
        { name: "CNN en Español", aliases: ["cnn en espanol", "cnn espanol", "cnn spanish"] }
    ]
end function

function LivePopularNormalize(value as String) as String
    low = LCase(value.Trim())
    low = low.Replace("á", "a")
    low = low.Replace("é", "e")
    low = low.Replace("í", "i")
    low = low.Replace("ó", "o")
    low = low.Replace("ú", "u")
    low = low.Replace("ü", "u")
    low = low.Replace("ñ", "n")
    separators = ["-", "_", ".", "(", ")", "[", "]", ":", "/", "|", ",", "&"]
    for each separator in separators
        low = low.Replace(separator, " ")
    end for
    low = " " + low + " "
    quality = [" hd ", " fhd ", " uhd ", " sd ", " 4k ", " 1080p ", " 720p ", " hevc ", " h265 "]
    for each suffix in quality
        low = low.Replace(suffix, " ")
    end for
    low = low.Trim()
    regions = ["latin america", "central america", "latino", "latam", "mexico", "argentina", "colombia", "chile", "peru", "venezuela", "ecuador", "south", "north", "east", "west", "international", "usa", "us", "mx", "ar", "co", "cl", "pe", "ve", "ec"]
    for pass = 0 to 2
        for each region in regions
            suffix = " " + region
            if Right(low, Len(suffix)) = suffix
                low = Left(low, Len(low) - Len(suffix)).Trim()
            end if
        end for
    end for
    return low
end function

' Construye una tabla de consulta directa; los alias se normalizan una sola vez.
function LivePopularBuildIndex() as Object
    index = {}
    for each entry in LivePopularCatalog()
        canonicalName = LivePopularSafeText(entry.name)
        aliases = entry.aliases
        for each alias in aliases
            normalized = LivePopularNormalize(LivePopularSafeText(alias))
            if normalized <> "" and not index.DoesExist(normalized)
                index[normalized] = canonicalName
            end if
        end for
        normalizedCanonical = LivePopularNormalize(canonicalName)
        if normalizedCanonical <> "" and not index.DoesExist(normalizedCanonical)
            index[normalizedCanonical] = canonicalName
        end if
    end for
    return index
end function

' Consulta directa por cada nombre/alias, sin recorrer el catálogo por canal.
function LivePopularChannelName(item as Object, index as Object) as String
    if item = invalid or index = invalid then return ""
    values = [
        LivePopularSafeText(item.tvgName),
        LivePopularSafeText(item.name),
        LivePopularSafeText(item.id)
    ]
    for each value in values
        normalized = LivePopularNormalize(value)
        if normalized <> "" and index.DoesExist(normalized) then return index[normalized]
    end for
    return ""
end function

' Ordena según la lista del usuario, independientemente del orden de las fuentes M3U.
function LivePopularSortChannels(channels as Object) as Object
    ordered = []
    for each entry in LivePopularCatalog()
        for each channel in channels
            if LCase(LivePopularSafeText(channel.name)) = LCase(entry.name)
                ordered.Push(channel)
                exit for
            end if
        end for
    end for
    return ordered
end function


' Reduce cada M3U a las entradas que coinciden exactamente con el catálogo editorial.
' Solo conserva los metadatos y encabezados de los canales seleccionados.
function LivePopularFilterM3uContent(content as String, popularIndex as Object) as String
    filtered = ""
    lines = content.Replace(Chr(13), "").Split(Chr(10))
    currentExtinf = ""
    currentHeaders = ""
    for each rawLine in lines
        line = rawLine.Trim()
        if Left(line, 8) = "#EXTINF:"
            currentExtinf = line
            currentHeaders = ""
        else if currentExtinf <> "" and Left(UCase(line), 11) = "#EXTVLCOPT:"
            currentHeaders = currentHeaders + line + Chr(10)
        else if currentExtinf <> "" and Left(UCase(line), 9) = "#EXTHTTP:"
            currentHeaders = currentHeaders + line + Chr(10)
        else if currentExtinf <> "" and line <> "" and Left(line, 1) <> "#"
            commaPos = LiveLocalExtinfCommaPos(currentExtinf)
            if commaPos = 0 then commaPos = Instr(1, currentExtinf, ",")
            channelName = ""
            if commaPos > 0 then channelName = Mid(currentExtinf, commaPos + 1).Trim()
            item = { name: channelName, tvgName: "", id: "" }
            matchedName = LivePopularChannelName(item, popularIndex)
            if matchedName = ""
                item.tvgName = LiveLocalM3uAttribute(currentExtinf, "tvg-name")
                item.id = LiveLocalM3uAttribute(currentExtinf, "tvg-id")
                matchedName = LivePopularChannelName(item, popularIndex)
            end if
            if matchedName <> ""
                filtered = filtered + currentExtinf + Chr(10) + currentHeaders + line + Chr(10)
            end if
            currentExtinf = ""
            currentHeaders = ""
        end if
    end for
    return filtered
end function

function LivePopularSafeText(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr().Trim()
end function
