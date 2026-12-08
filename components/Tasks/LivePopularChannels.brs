' Catálogo editorial por categoría. No representa estadísticas de audiencia.
' Matching exacto tras normalizar calidad y región; una señal puede pertenecer a varias categorías.
function LivePopularCatalog() as Object
    return [
        { name: "HBO", category: "peliculas_series", sourceCategory: "cine", aliases: ["hbo latino"] }
        { name: "HBO 2", category: "peliculas_series", sourceCategory: "cine", aliases: ["hbo2"] }
        { name: "HBO Plus", category: "peliculas_series", sourceCategory: "cine", aliases: [] }
        { name: "HBO Family", category: "peliculas_series", sourceCategory: "cine", aliases: [] }
        { name: "HBO Signature", category: "peliculas_series", sourceCategory: "cine", aliases: [] }
        { name: "HBO Mundi", category: "peliculas_series", sourceCategory: "cine", aliases: [] }
        { name: "HBO Pop", category: "peliculas_series", sourceCategory: "cine", aliases: ["hbo pop latino"] }
        { name: "HBO Xtreme", category: "peliculas_series", sourceCategory: "cine", aliases: ["hbo xtreme latino"] }
        { name: "Universal Premiere", category: "peliculas_series", sourceCategory: "cine", aliases: ["universal premiere hd"] }
        { name: "Universal Cinema", category: "peliculas_series", sourceCategory: "cine", aliases: ["universal cinema hd"] }
        { name: "Universal Crime", category: "peliculas_series", sourceCategory: "cine", aliases: ["universal crime hd"] }
        { name: "Universal Comedy", category: "peliculas_series", sourceCategory: "cine", aliases: ["universal comedy hd"] }
        { name: "Universal Reality", category: "peliculas_series", sourceCategory: "cine", aliases: ["universal reality hd"] }
        { name: "Golden Premier", category: "peliculas_series", sourceCategory: "cine", aliases: [] }
        { name: "Golden", category: "peliculas_series", sourceCategory: "cine", aliases: ["golden latino"] }
        { name: "Golden Edge", category: "peliculas_series", sourceCategory: "cine", aliases: [] }
        { name: "Cinecanal", category: "peliculas_series", sourceCategory: "cine", aliases: [] }
        { name: "TNT", category: "peliculas_series", sourceCategory: "cine", aliases: ["tnt latino", "tnt latam", "tnt mexico"] }
        { name: "Space", category: "peliculas_series", sourceCategory: "cine", aliases: ["space latino", "space latam", "space mexico"] }
        { name: "FX", category: "peliculas_series", sourceCategory: "cine", aliases: ["fx latino"] }
        { name: "Star Channel", category: "peliculas_series", sourceCategory: "cine", aliases: ["fox channel", "fox channel latam"] }
        { name: "Studio Universal", category: "peliculas_series", sourceCategory: "cine", aliases: [] }
        { name: "Paramount Network", category: "peliculas_series", sourceCategory: "cine", aliases: ["paramount channel"] }
        { name: "AMC", category: "peliculas_series", sourceCategory: "cine", aliases: [] }
        { name: "Cinemax", category: "peliculas_series", sourceCategory: "cine", aliases: [] }
        { name: "De Película", category: "peliculas_series", sourceCategory: "cine", aliases: ["de pelicula"] }
        { name: "ENT Movies", category: "peliculas_series", sourceCategory: "cine", aliases: [] }
        { name: "ENT Extreme", category: "peliculas_series", sourceCategory: "cine", aliases: [] }
        { name: "ENT Classic", category: "peliculas_series", sourceCategory: "cine", aliases: [] }
        { name: "ENT Life", category: "peliculas_series", sourceCategory: "cine", aliases: [] }
        { name: "Warner Channel", category: "peliculas_series", sourceCategory: "series", aliases: ["warner"] }
        { name: "Sony Channel", category: "peliculas_series", sourceCategory: "series", aliases: ["sony"] }
        { name: "AXN", category: "peliculas_series", sourceCategory: "series", aliases: [] }
        { name: "Universal TV", category: "peliculas_series", sourceCategory: "series", aliases: ["universal channel", "universal tv latino"] }
        { name: "TNT Series", category: "peliculas_series", sourceCategory: "series", aliases: [] }
        { name: "A&E", category: "peliculas_series", sourceCategory: "series", aliases: ["a e", "ae", "a and e"] }
        { name: "USA Network", category: "peliculas_series", sourceCategory: "series", aliases: [] }
        { name: "Lifetime", category: "peliculas_series", sourceCategory: "series", aliases: [] }
        { name: "Syfy", category: "peliculas_series", sourceCategory: "series", aliases: [] }
        { name: "TNT Novelas", category: "peliculas_series", sourceCategory: "series", aliases: [] }
        { name: "Las Estrellas", category: "peliculas_series", sourceCategory: "series", aliases: [] }
        { name: "TLNovelas", category: "peliculas_series", sourceCategory: "series", aliases: ["tl novelas"] }
        { name: "Pasiones", category: "peliculas_series", sourceCategory: "series", aliases: [] }
        { name: "Kanal D Drama", category: "peliculas_series", sourceCategory: "series", aliases: [] }
        { name: "ZEE Mundo", category: "peliculas_series", sourceCategory: "series", aliases: [] }
        { name: "Telemundo", category: "peliculas_series", sourceCategory: "series", aliases: [] }
        { name: "Telemundo Internacional", category: "peliculas_series", sourceCategory: "series", aliases: ["telemundo international"] }
        { name: "Univision", category: "peliculas_series", sourceCategory: "series", aliases: [] }
        { name: "UniMás", category: "peliculas_series", sourceCategory: "series", aliases: [] }
        { name: "Galavisión", category: "peliculas_series", sourceCategory: "series", aliases: [] }
        { name: "Estrella TV", category: "peliculas_series", sourceCategory: "series", aliases: ["estrella television"] }
        { name: "BitMe", category: "peliculas_series", sourceCategory: "series", aliases: [] }
        { name: "Star TVE", category: "peliculas_series", sourceCategory: "series", aliases: [] }
        { name: "Azteca Internacional", category: "peliculas_series", sourceCategory: "series", aliases: [] }
        { name: "Caracol Internacional", category: "peliculas_series", sourceCategory: "series", aliases: [] }
        { name: "RCN Nuestra Tele", category: "peliculas_series", sourceCategory: "series", aliases: ["nuestra tele"] }
        { name: "Cine Latino", category: "peliculas_series", sourceCategory: "series", aliases: [] }
        { name: "Azteca Uno", category: "peliculas_series", sourceCategory: "series", aliases: [] }
        { name: "ENT Channel", category: "peliculas_series", sourceCategory: "series", aliases: [] }
        { name: "ENT Drama", category: "peliculas_series", sourceCategory: "series", aliases: [] }
        { name: "Fox Sports Premium", category: "deportes", aliases: [] }
        { name: "Fox Sports", category: "deportes", aliases: ["fox sports latino"] }
        { name: "Fox Sports 2", category: "deportes", aliases: ["fox sports2"] }
        { name: "Fox Sports 3", category: "deportes", aliases: ["fox sports3"] }
        { name: "ESPN", category: "deportes", aliases: ["espn latino"] }
        { name: "ESPN 2", category: "deportes", aliases: ["espn2"] }
        { name: "ESPN 3", category: "deportes", aliases: ["espn3"] }
        { name: "ESPN 4", category: "deportes", aliases: ["espn4"] }
        { name: "ESPN 5", category: "deportes", aliases: ["espn5"] }
        { name: "ESPN 6", category: "deportes", aliases: ["espn6"] }
        { name: "ESPN 7", category: "deportes", aliases: ["espn7"] }
        { name: "TUDN", category: "deportes", aliases: [] }
        { name: "ViX+ Deportes", category: "deportes", aliases: ["vix deportes", "vix plus deportes"] }
        { name: "Sky Sports LaLiga", category: "deportes", aliases: ["sky laliga"] }
        { name: "Sky Sports Bundesliga", category: "deportes", aliases: [] }
        { name: "Sky Sports Premier League", category: "deportes", aliases: ["sky sports epl"] }
        { name: "TNT Sports", category: "deportes", aliases: [] }
        { name: "Claro Sports", category: "deportes", aliases: [] }
        { name: "TyC Sports", category: "deportes", aliases: ["tyc"] }
        { name: "GolTV", category: "deportes", aliases: ["gol tv"] }
        { name: "DSports", category: "deportes", aliases: ["directv sports"] }
        { name: "DSports 2", category: "deportes", aliases: ["dsports2", "directv sports 2"] }
        { name: "DSports+", category: "deportes", aliases: ["dsports plus"] }
        { name: "Golf Channel", category: "deportes", aliases: [] }
        { name: "UFC Network", category: "deportes", aliases: [] }
        { name: "Adrenalina Sports Network", category: "deportes", aliases: ["adrenalina sports"] }
        { name: "beIN Sports Ñ", category: "deportes", aliases: ["bein sports n", "bein sports"] }
        { name: "Win Sports+", category: "deportes", aliases: ["win sports plus", "win sports"] }
        { name: "PX Sports", category: "deportes", aliases: [] }
        { name: "TV Azteca Deportes Network", category: "deportes", aliases: ["azteca deportes network", "tv azteca deportes"] }
        { name: "Disney Channel", category: "infantil", aliases: ["disney"] }
        { name: "Disney Junior", category: "infantil", aliases: [] }
        { name: "Cartoon Network", category: "infantil", aliases: ["cartoon network latino"] }
        { name: "Cartoonito", category: "infantil", aliases: [] }
        { name: "Nickelodeon", category: "infantil", aliases: ["nick"] }
        { name: "Nick Jr.", category: "infantil", aliases: ["nick jr", "nick junior"] }
        { name: "TeenNick", category: "infantil", aliases: [] }
        { name: "Discovery Kids", category: "infantil", aliases: ["discovery kids latino"] }
        { name: "BabyTV", category: "infantil", aliases: ["baby tv"] }
        { name: "BabyFirst", category: "infantil", aliases: ["baby first"] }
        { name: "DreamWorks Channel", category: "infantil", aliases: ["dreamworks"] }
        { name: "Tooncast", category: "infantil", aliases: [] }
        { name: "ZooMoo", category: "infantil", aliases: [] }
        { name: "Nat Geo Kids", category: "infantil", aliases: ["national geographic kids"] }
        { name: "Plim Plim TV", category: "infantil", aliases: ["plim plim"] }
        { name: "Lolly Kids", category: "infantil", aliases: [] }
        { name: "Once Niñas y Niños", category: "infantil", aliases: ["once ninas y ninos", "once ninos"] }
        { name: "Canal 5", category: "infantil", aliases: ["canal 5 mexico", "canal cinco"] }
        { name: "Pakapaka", category: "infantil", aliases: ["paka paka"] }
        { name: "Semillitas", category: "infantil", aliases: [] }
        { name: "Sorpresa TV", category: "infantil", aliases: [] }
        { name: "Duck TV", category: "infantil", aliases: [] }
        { name: "Kids Street", category: "infantil", aliases: [] }
        { name: "FunBox", category: "infantil", aliases: ["fun box"] }
        { name: "Mi Señal", category: "infantil", aliases: ["mi senal", "mi señal tv"] }
        { name: "Baby Shark TV", category: "infantil", aliases: ["baby shark"] }
        { name: "Nick Clásico", category: "infantil", aliases: ["nick clasico", "nickelodeon clasico"] }
        { name: "Crunchyroll Channel Español", category: "infantil", aliases: ["crunchyroll channel espanol"] }
        { name: "Anime Onegai", category: "infantil", aliases: [] }
        { name: "ENT Family", category: "infantil", aliases: [] }
        { name: "Discovery Channel", category: "documentales", aliases: [] }
        { name: "Discovery Turbo", category: "documentales", aliases: [] }
        { name: "Discovery Science", category: "documentales", aliases: [] }
        { name: "Discovery Theater", category: "documentales", aliases: ["discovery theatre"] }
        { name: "Discovery World", category: "documentales", aliases: [] }
        { name: "Discovery Home & Health", category: "documentales", aliases: ["discovery home and health", "discovery home health"] }
        { name: "Investigation Discovery", category: "documentales", aliases: ["discovery investigation", "id"] }
        { name: "Animal Planet", category: "documentales", aliases: [] }
        { name: "National Geographic", category: "documentales", aliases: ["nat geo"] }
        { name: "Nat Geo Wild", category: "documentales", aliases: ["national geographic wild"] }
        { name: "History", category: "documentales", aliases: ["history channel"] }
        { name: "History 2", category: "documentales", aliases: ["history2", "h2"] }
        { name: "Smithsonian Channel", category: "documentales", aliases: ["smithsonian"] }
        { name: "Love Nature", category: "documentales", aliases: [] }
        { name: "BBC Earth", category: "documentales", aliases: [] }
        { name: "Crime + Investigation", category: "documentales", aliases: ["crime and investigation", "crime investigation"] }
        { name: "TLC", category: "documentales", aliases: [] }
        { name: "HGTV", category: "documentales", aliases: [] }
        { name: "Food Network", category: "documentales", aliases: [] }
        { name: "El Gourmet", category: "documentales", aliases: ["gourmet"] }
        { name: "Sun Channel", category: "documentales", aliases: [] }
        { name: "Film & Arts", category: "documentales", aliases: [] }
        { name: "DW Español", category: "documentales", aliases: ["dw espanol", "dw spanish", "deutsche welle espanol"] }
        { name: "RT Documentales", category: "documentales", aliases: ["rt documentaries"] }
        { name: "Canal Once", category: "documentales", aliases: [] }
        { name: "Canal 22", category: "documentales", aliases: [] }
        { name: "TV UNAM", category: "documentales", aliases: [] }
        { name: "Encuentro", category: "documentales", aliases: [] }
        { name: "Construir TV", category: "documentales", aliases: [] }
        { name: "Curiosity Channel Español", category: "documentales", aliases: ["curiosity channel", "curiositystream"] }
        { name: "Comedy Central", category: "comedia", aliases: [] }
        { name: "Distrito Comedia", category: "comedia", aliases: [] }
        { name: "Unicable", category: "comedia", aliases: [] }
        { name: "Adult Swim", category: "comedia", aliases: [] }
        { name: "TBS", category: "comedia", aliases: [] }
        { name: "TruTV", category: "comedia", aliases: ["tru tv"] }
        { name: "E! Entertainment", category: "comedia", aliases: ["e entertainment", "e television"] }
        { name: "¡Hola! TV", category: "comedia", aliases: ["hola tv", "hola television"] }
        { name: "Mas Chic", category: "comedia", aliases: ["más chic"] }
        { name: "Multimedios", category: "comedia", aliases: [] }
        { name: "Azteca 7", category: "comedia", aliases: ["azteca siete"] }
        { name: "MTV", category: "comedia", aliases: ["mtv latino"] }
        { name: "Universal Comedy", category: "comedia", aliases: ["universal comedy hd"] }
        { name: "Warner Channel", category: "comedia", aliases: ["warner"] }
        { name: "Sony Channel", category: "comedia", aliases: ["sony"] }
        { name: "Paramount Network", category: "comedia", aliases: ["paramount channel"] }
        { name: "Star Channel", category: "comedia", aliases: ["fox channel", "fox channel latam"] }
        { name: "FX", category: "comedia", aliases: ["fx latino"] }
        { name: "BitMe", category: "comedia", aliases: [] }
        { name: "USA Network", category: "comedia", aliases: [] }
        { name: "Pluto TV Comedy", category: "comedia", aliases: [] }
        { name: "La Familia P. Luche 24/7", category: "comedia", aliases: [] }
        { name: "El Chavo 24/7", category: "comedia", aliases: [] }
        { name: "Vecinos 24/7", category: "comedia", aliases: [] }
        { name: "40 y 20 24/7", category: "comedia", aliases: [] }
        { name: "Me Caigo de Risa 24/7", category: "comedia", aliases: [] }
        { name: "Stand-Up Comedy 24/7", category: "comedia", aliases: [] }
        { name: "Televisa Regional", category: "comedia", aliases: [] }
        { name: "Mexiquense TV", category: "comedia", aliases: [] }
        { name: "ENT Comedy", category: "comedia", aliases: [] }
        { name: "CNN en Español", category: "noticias", aliases: ["cnn espanol", "cnn spanish", "cnn en espanol"] }
        { name: "Milenio Televisión", category: "noticias", aliases: ["milenio television", "milenio tv"] }
        { name: "Foro TV", category: "noticias", aliases: ["foro television"] }
        { name: "ADN 40", category: "noticias", aliases: ["adn40"] }
        { name: "Imagen Televisión", category: "noticias", aliases: [] }
        { name: "Excélsior TV", category: "noticias", aliases: [] }
        { name: "El Financiero Bloomberg", category: "noticias", aliases: [] }
        { name: "DW Español", category: "noticias", aliases: ["dw espanol", "dw spanish", "deutsche welle espanol"] }
        { name: "France 24 Español", category: "noticias", aliases: ["france 24 espanol", "france 24 spanish"] }
        { name: "RT en Español", category: "noticias", aliases: ["rt espanol", "rt spanish"] }
        { name: "CGTN Español", category: "noticias", aliases: ["cgtn espanol", "cgtn spanish"] }
        { name: "Euronews Español", category: "noticias", aliases: ["euronews espanol", "euronews"] }
        { name: "NTN24", category: "noticias", aliases: [] }
        { name: "TN", category: "noticias", aliases: ["todo noticias"] }
        { name: "C5N", category: "noticias", aliases: [] }
        { name: "A24", category: "noticias", aliases: [] }
        { name: "Crónica TV", category: "noticias", aliases: [] }
        { name: "Canal 26", category: "noticias", aliases: [] }
        { name: "Caracol Noticias", category: "noticias", aliases: [] }
        { name: "RCN Noticias", category: "noticias", aliases: [] }
        { name: "TeleSUR", category: "noticias", aliases: ["tele sur"] }
        { name: "Canal N", category: "noticias", aliases: [] }
        { name: "24 Horas", category: "noticias", aliases: ["canal 24 horas", "24 horas tve"] }
        { name: "Meganoticias", category: "noticias", aliases: [] }
        { name: "CNN Chile", category: "noticias", aliases: [] }
        { name: "Telemundo Noticias", category: "noticias", aliases: [] }
        { name: "Noticias Univision 24/7", category: "noticias", aliases: ["univision noticias 24 7", "noticias univision"] }
        { name: "Estrella News", category: "noticias", aliases: [] }
        { name: "La Octava", category: "noticias", aliases: [] }
        { name: "N+ Media", category: "noticias", aliases: ["n mas media"] }
        { name: "MTV", category: "musica", aliases: ["mtv latino"] }
        { name: "Telehit", category: "musica", aliases: [] }
        { name: "Telehit Música", category: "musica", aliases: ["telehit musica"] }
        { name: "Bandamax", category: "musica", aliases: [] }
        { name: "HTV", category: "musica", aliases: [] }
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
    regions = ["latin america", "central america", "latino", "latam", "mexico", "argentina", "colombia", "chile", "peru", "venezuela", "ecuador", "south", "north", "east", "west", "usa", "us", "mx", "ar", "co", "cl", "pe", "ve", "ec"]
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

function LivePopularBuildIndex() as Object
    index = {}
    for each entry in LivePopularCatalog()
        canonicalName = LivePopularSafeText(entry.name)
        aliases = entry.aliases
        aliases.Push(canonicalName)
        for each alias in aliases
            normalized = LivePopularNormalize(LivePopularSafeText(alias))
            if normalized <> ""
                if not index.DoesExist(normalized) then index[normalized] = []
                matches = index[normalized]
                duplicate = false
                for each existing in matches
                    if existing.name = canonicalName and existing.category = entry.category
                        duplicate = true
                        exit for
                    end if
                end for
                if not duplicate then matches.Push({ name: canonicalName, category: entry.category })
            end if
        end for
    end for
    return index
end function

function LivePopularMatches(item as Object, index as Object) as Object
    matches = []
    if item = invalid or index = invalid then return matches
    values = [LivePopularSafeText(item.tvgName), LivePopularSafeText(item.name), LivePopularSafeText(item.id)]
    for each value in values
        normalized = LivePopularNormalize(value)
        if normalized <> "" and index.DoesExist(normalized)
            for each entry in index[normalized]
                key = entry.category + "|" + LCase(entry.name)
                found = false
                for each existing in matches
                    if existing.category + "|" + LCase(existing.name) = key
                        found = true
                        exit for
                    end if
                end for
                if not found then matches.Push(entry)
            end for
            if matches.Count() > 0 then return matches
        end if
    end for
    return matches
end function

function LivePopularSortChannels(channels as Object) as Object
    ordered = []
    seenCombined = {}
    priorityEnt = ["ENT Movies", "ENT Extreme", "ENT Classic", "ENT Life", "ENT Channel", "ENT Drama"]
    for each entName in priorityEnt
        for each channel in channels
            channelName = LCase(LivePopularSafeText(channel.name))
            if channelName = LCase(entName) and LCase(LivePopularSafeText(channel.categoryName)) = "peliculas_series"
                if not seenCombined.DoesExist(channelName)
                    ordered.Push(channel)
                    seenCombined[channelName] = true
                end if
                exit for
            end if
        end for
    end for
    combinedCount = ordered.Count()
    cineEntries = []
    seriesEntries = []
    for each entry in LivePopularCatalog()
        if entry.category = "peliculas_series"
            isPriority = false
            for each entName in priorityEnt
                if LCase(LivePopularSafeText(entry.name)) = LCase(entName)
                    isPriority = true
                    exit for
                end if
            end for
            if not isPriority
                if entry.sourceCategory = "cine"
                    cineEntries.Push(entry)
                else if entry.sourceCategory = "series"
                    seriesEntries.Push(entry)
                end if
            end if
        end if
    end for
    maxEntries = cineEntries.Count()
    if seriesEntries.Count() > maxEntries then maxEntries = seriesEntries.Count()
    for i = 0 to maxEntries - 1
        if combinedCount < 30 and i < cineEntries.Count()
            entry = cineEntries[i]
            for each channel in channels
                channelName = LCase(LivePopularSafeText(channel.name))
                if channelName = LCase(entry.name) and LCase(LivePopularSafeText(channel.categoryName)) = "peliculas_series"
                    if not seenCombined.DoesExist(channelName)
                        ordered.Push(channel)
                        seenCombined[channelName] = true
                        combinedCount = combinedCount + 1
                    end if
                    exit for
                end if
            end for
        end if
        if combinedCount < 30 and i < seriesEntries.Count()
            entry = seriesEntries[i]
            for each channel in channels
                channelName = LCase(LivePopularSafeText(channel.name))
                if channelName = LCase(entry.name) and LCase(LivePopularSafeText(channel.categoryName)) = "peliculas_series"
                    if not seenCombined.DoesExist(channelName)
                        ordered.Push(channel)
                        seenCombined[channelName] = true
                        combinedCount = combinedCount + 1
                    end if
                    exit for
                end if
            end for
        end if
        if combinedCount >= 30 then exit for
    end for
    for each entry in LivePopularCatalog()
        if entry.category <> "peliculas_series"
            for each channel in channels
                if LCase(LivePopularSafeText(channel.name)) = LCase(entry.name) and LCase(LivePopularSafeText(channel.categoryName)) = LCase(entry.category)
                    ordered.Push(channel)
                    exit for
                end if
            end for
        end if
    end for
    return ordered
end function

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
            item = { name: channelName, tvgName: LiveLocalM3uAttribute(currentExtinf, "tvg-name"), id: LiveLocalM3uAttribute(currentExtinf, "tvg-id") }
            matchedEntries = LivePopularMatches(item, popularIndex)
            if matchedEntries.Count() > 0 then filtered = filtered + currentExtinf + Chr(10) + currentHeaders + line + Chr(10)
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
