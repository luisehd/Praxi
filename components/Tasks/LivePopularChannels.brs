' Catálogo editorial por categoría. No representa estadísticas de audiencia.
' Matching exacto tras normalizar calidad y región; cada señal tiene una categoría primaria.
function LivePopularCategoryCatalog() as Object
    return [
        { id: "cine", name: "Cine y series", iconBucket: "cine" }
        { id: "deportes", name: "Deportes", iconBucket: "sports" }
        { id: "infantil", name: "Infantil y juvenil", iconBucket: "kids" }
        { id: "documentales", name: "Documentales", iconBucket: "doc" }
        { id: "noticias", name: "Noticias", iconBucket: "novedades" }
        { id: "musica", name: "Música", iconBucket: "otros" }
        { id: "entretenimiento", name: "Entretenimiento y estilo de vida", iconBucket: "otros" }
    ]
end function

function LivePopularCatalog() as Object
    return [
        { name: "HBO", category: "cine", aliases: ["hbo", "hbo latino"] }
        { name: "HBO 2", category: "cine", aliases: ["hbo 2", "hbo2"] }
        { name: "HBO Plus", category: "cine", aliases: ["hbo plus"] }
        { name: "HBO Family", category: "cine", aliases: ["hbo family"] }
        { name: "HBO Signature", category: "cine", aliases: ["hbo signature"] }
        { name: "HBO Mundi", category: "cine", aliases: ["hbo mundi"] }
        { name: "HBO Xtreme", category: "cine", aliases: ["hbo xtreme"] }
        { name: "Cinemax", category: "cine", aliases: ["cinemax"] }
        { name: "TNT", category: "cine", aliases: ["tnt", "tnt latino", "tnt latam", "tnt mexico"] }
        { name: "Space", category: "cine", aliases: ["space", "space latino", "space latam", "space mexico"] }
        { name: "Warner Channel", category: "cine", aliases: ["warner channel", "warner"] }
        { name: "Universal TV", category: "cine", aliases: ["universal tv", "universal channel", "universal tv latino"] }
        { name: "Studio Universal", category: "cine", aliases: ["studio universal"] }
        { name: "Universal Cinema", category: "cine", aliases: ["universal cinema"] }
        { name: "Universal Premiere", category: "cine", aliases: ["universal premiere"] }
        { name: "Star Channel", category: "cine", aliases: ["star channel", "fox channel", "fox channel latam"] }
        { name: "FX", category: "cine", aliases: ["fx", "fx latino"] }
        { name: "Cinecanal", category: "cine", aliases: ["cinecanal"] }
        { name: "Golden", category: "cine", aliases: ["golden", "golden latino"] }
        { name: "Golden Edge", category: "cine", aliases: ["golden edge"] }
        { name: "De Película", category: "cine", aliases: ["de pelicula", "de pelicula latino"] }
        { name: "AMC", category: "cine", aliases: ["amc"] }
        { name: "Sony Channel", category: "cine", aliases: ["sony channel", "sony"] }
        { name: "AXN", category: "cine", aliases: ["axn"] }
        { name: "A&E", category: "cine", aliases: ["a e", "ae", "a and e"] }
        { name: "Europa Europa", category: "cine", aliases: ["europa europa"] }
        { name: "Paramount Network", category: "cine", aliases: ["paramount network", "paramount channel"] }
        { name: "TLNovelas", category: "cine", aliases: ["tlnovelas", "tl novelas"] }
        { name: "Pasiones", category: "cine", aliases: ["pasiones"] }
        { name: "TCM", category: "cine", aliases: ["tcm", "turner classic movies"] }
        { name: "ESPN", category: "deportes", aliases: ["espn", "espn latino"] }
        { name: "ESPN 2", category: "deportes", aliases: ["espn 2", "espn2"] }
        { name: "ESPN 3", category: "deportes", aliases: ["espn 3", "espn3"] }
        { name: "ESPN 4", category: "deportes", aliases: ["espn 4", "espn4"] }
        { name: "ESPN Premium", category: "deportes", aliases: ["espn premium"] }
        { name: "Fox Sports", category: "deportes", aliases: ["fox sports", "fox sports latino"] }
        { name: "Fox Sports 2", category: "deportes", aliases: ["fox sports 2", "fox sports2"] }
        { name: "Fox Sports 3", category: "deportes", aliases: ["fox sports 3", "fox sports3"] }
        { name: "TUDN", category: "deportes", aliases: ["tudn"] }
        { name: "Claro Sports", category: "deportes", aliases: ["claro sports"] }
        { name: "DSports", category: "deportes", aliases: ["dsports", "directv sports"] }
        { name: "DSports 2", category: "deportes", aliases: ["dsports 2", "dsports2", "directv sports 2"] }
        { name: "DSports+", category: "deportes", aliases: ["dsports plus", "dsports+"] }
        { name: "TyC Sports", category: "deportes", aliases: ["tyc sports", "tyc"] }
        { name: "Win Sports", category: "deportes", aliases: ["win sports"] }
        { name: "Gol Perú", category: "deportes", aliases: ["gol peru"] }
        { name: "GolTV", category: "deportes", aliases: ["goltv", "gol tv"] }
        { name: "beIN Sports", category: "deportes", aliases: ["bein sports", "bein"] }
        { name: "beIN Sports Xtra", category: "deportes", aliases: ["bein sports xtra", "bein xtra"] }
        { name: "NBA TV", category: "deportes", aliases: ["nba tv"] }
        { name: "NFL Network", category: "deportes", aliases: ["nfl network"] }
        { name: "MLB Network", category: "deportes", aliases: ["mlb network"] }
        { name: "NHL Network", category: "deportes", aliases: ["nhl network"] }
        { name: "Tennis Channel", category: "deportes", aliases: ["tennis channel"] }
        { name: "Golf Channel", category: "deportes", aliases: ["golf channel"] }
        { name: "Eurosport 1", category: "deportes", aliases: ["eurosport 1", "eurosport"] }
        { name: "Eurosport 2", category: "deportes", aliases: ["eurosport 2"] }
        { name: "UFC Fight Pass", category: "deportes", aliases: ["ufc fight pass"] }
        { name: "WWE Network", category: "deportes", aliases: ["wwe network"] }
        { name: "Fight Network", category: "deportes", aliases: ["fight network"] }
        { name: "Disney Channel", category: "infantil", aliases: ["disney channel", "disney"] }
        { name: "Disney Junior", category: "infantil", aliases: ["disney junior"] }
        { name: "Nickelodeon", category: "infantil", aliases: ["nickelodeon", "nick"] }
        { name: "Nick Jr.", category: "infantil", aliases: ["nick jr", "nick junior"] }
        { name: "Nicktoons", category: "infantil", aliases: ["nicktoons"] }
        { name: "Cartoon Network", category: "infantil", aliases: ["cartoon network", "cartoon network latino"] }
        { name: "Cartoonito", category: "infantil", aliases: ["cartoonito"] }
        { name: "Discovery Kids", category: "infantil", aliases: ["discovery kids", "discovery kids latino"] }
        { name: "BabyTV", category: "infantil", aliases: ["babytv", "baby tv"] }
        { name: "CBeebies", category: "infantil", aliases: ["cbeebies"] }
        { name: "Tooncast", category: "infantil", aliases: ["tooncast"] }
        { name: "DreamWorks Channel", category: "infantil", aliases: ["dreamworks channel", "dreamworks"] }
        { name: "Disney XD", category: "infantil", aliases: ["disney xd"] }
        { name: "Boomerang", category: "infantil", aliases: ["boomerang"] }
        { name: "Nick Music", category: "infantil", aliases: ["nick music"] }
        { name: "Baby First", category: "infantil", aliases: ["baby first", "babyfirst"] }
        { name: "ZooMoo", category: "infantil", aliases: ["zoomoo"] }
        { name: "Nat Geo Kids", category: "infantil", aliases: ["nat geo kids", "national geographic kids"] }
        { name: "Cartoon Network HD", category: "infantil", aliases: ["cartoon network hd"] }
        { name: "Nickelodeon HD", category: "infantil", aliases: ["nickelodeon hd"] }
        { name: "Discovery Channel", category: "documentales", aliases: ["discovery channel"] }
        { name: "Discovery Science", category: "documentales", aliases: ["discovery science"] }
        { name: "Discovery Civilization", category: "documentales", aliases: ["discovery civilization", "discovery civ"] }
        { name: "Discovery Turbo", category: "documentales", aliases: ["discovery turbo"] }
        { name: "Discovery Theater", category: "documentales", aliases: ["discovery theater", "discovery theatre"] }
        { name: "History", category: "documentales", aliases: ["history", "history channel"] }
        { name: "History 2", category: "documentales", aliases: ["history 2", "history2", "h2"] }
        { name: "National Geographic", category: "documentales", aliases: ["national geographic", "nat geo"] }
        { name: "Nat Geo Wild", category: "documentales", aliases: ["nat geo wild", "national geographic wild"] }
        { name: "Animal Planet", category: "documentales", aliases: ["animal planet"] }
        { name: "Investigation Discovery", category: "documentales", aliases: ["investigation discovery", "discovery investigation", "id"] }
        { name: "Travel Channel", category: "documentales", aliases: ["travel channel"] }
        { name: "Smithsonian Channel", category: "documentales", aliases: ["smithsonian channel", "smithsonian"] }
        { name: "Love Nature", category: "documentales", aliases: ["love nature"] }
        { name: "BBC Earth", category: "documentales", aliases: ["bbc earth"] }
        { name: "Outdoor Channel", category: "documentales", aliases: ["outdoor channel"] }
        { name: "Discovery World", category: "documentales", aliases: ["discovery world"] }
        { name: "Nat Geo Mundo", category: "documentales", aliases: ["nat geo mundo", "national geographic mundo"] }
        { name: "Animal Planet HD", category: "documentales", aliases: ["animal planet hd"] }
        { name: "History HD", category: "documentales", aliases: ["history hd"] }
        { name: "CNN en Español", category: "noticias", aliases: ["cnn en espanol", "cnn espanol", "cnn spanish"] }
        { name: "CNN International", category: "noticias", aliases: ["cnn international"] }
        { name: "BBC News", category: "noticias", aliases: ["bbc news"] }
        { name: "DW Español", category: "noticias", aliases: ["dw espanol", "dw spanish", "deutsche welle espanol"] }
        { name: "France 24 Español", category: "noticias", aliases: ["france 24 espanol", "france 24 spanish"] }
        { name: "Euronews", category: "noticias", aliases: ["euronews"] }
        { name: "Bloomberg Television", category: "noticias", aliases: ["bloomberg television", "bloomberg tv"] }
        { name: "CNBC", category: "noticias", aliases: ["cnbc"] }
        { name: "Fox News", category: "noticias", aliases: ["fox news"] }
        { name: "NTN24", category: "noticias", aliases: ["ntn24"] }
        { name: "Telesur", category: "noticias", aliases: ["telesur", "tele sur"] }
        { name: "Canal 24 Horas", category: "noticias", aliases: ["canal 24 horas", "24 horas tve"] }
        { name: "Milenio Televisión", category: "noticias", aliases: ["milenio television", "milenio tv"] }
        { name: "Foro TV", category: "noticias", aliases: ["foro tv", "foro television"] }
        { name: "ADN 40", category: "noticias", aliases: ["adn 40", "adn40"] }
        { name: "Meganoticias", category: "noticias", aliases: ["meganoticias"] }
        { name: "TVE Internacional", category: "noticias", aliases: ["tve internacional", "tve"] }
        { name: "Al Jazeera English", category: "noticias", aliases: ["al jazeera english", "aljazeera english"] }
        { name: "MTV", category: "musica", aliases: ["mtv", "mtv latino"] }
        { name: "MTV 00s", category: "musica", aliases: ["mtv 00s", "mtv 0s"] }
        { name: "MTV Live", category: "musica", aliases: ["mtv live"] }
        { name: "MTV Hits", category: "musica", aliases: ["mtv hits"] }
        { name: "Telehit", category: "musica", aliases: ["telehit"] }
        { name: "Telehit Música", category: "musica", aliases: ["telehit musica"] }
        { name: "Bandamax", category: "musica", aliases: ["bandamax"] }
        { name: "HTV", category: "musica", aliases: ["htv"] }
        { name: "Stingray Music", category: "musica", aliases: ["stingray music"] }
        { name: "Stingray iConcerts", category: "musica", aliases: ["stingray iconcerts", "iconcerts"] }
        { name: "Mezzo", category: "musica", aliases: ["mezzo"] }
        { name: "Qello Concerts", category: "musica", aliases: ["qello concerts", "qello"] }
        { name: "Trace Urban", category: "musica", aliases: ["trace urban"] }
        { name: "Trace Latina", category: "musica", aliases: ["trace latina"] }
        { name: "CMT", category: "musica", aliases: ["cmt"] }
        { name: "E!", category: "entretenimiento", aliases: ["e", "e entertainment", "e television"] }
        { name: "Comedy Central", category: "entretenimiento", aliases: ["comedy central"] }
        { name: "Universal Reality", category: "entretenimiento", aliases: ["universal reality"] }
        { name: "TLC", category: "entretenimiento", aliases: ["tlc"] }
        { name: "Lifetime", category: "entretenimiento", aliases: ["lifetime"] }
        { name: "El Gourmet", category: "entretenimiento", aliases: ["el gourmet", "gourmet"] }
        { name: "Food Network", category: "entretenimiento", aliases: ["food network"] }
        { name: "HGTV", category: "entretenimiento", aliases: ["hgtv"] }
        { name: "Fashion TV", category: "entretenimiento", aliases: ["fashion tv", "ftv"] }
        { name: "Glitz", category: "entretenimiento", aliases: ["glitz"] }
        { name: "Más Chic", category: "entretenimiento", aliases: ["mas chic"] }
        { name: "Discovery Home & Health", category: "entretenimiento", aliases: ["discovery home and health", "discovery home health"] }
        { name: "TruTV", category: "entretenimiento", aliases: ["trutv", "tru tv"] }
        { name: "Lifetime Movies", category: "entretenimiento", aliases: ["lifetime movies"] }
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

function LivePopularBuildIndex() as Object
    index = {}
    for each entry in LivePopularCatalog()
        canonicalName = LivePopularSafeText(entry.name)
        for each alias in entry.aliases
            normalized = LivePopularNormalize(LivePopularSafeText(alias))
            if normalized <> "" and not index.DoesExist(normalized) then index[normalized] = canonicalName
        end for
        normalizedCanonical = LivePopularNormalize(canonicalName)
        if normalizedCanonical <> "" and not index.DoesExist(normalizedCanonical) then index[normalizedCanonical] = canonicalName
    end for
    return index
end function

function LivePopularChannelName(item as Object, index as Object) as String
    if item = invalid or index = invalid then return ""
    values = [LivePopularSafeText(item.tvgName), LivePopularSafeText(item.name), LivePopularSafeText(item.id)]
    for each value in values
        normalized = LivePopularNormalize(value)
        if normalized <> "" and index.DoesExist(normalized) then return index[normalized]
    end for
    return ""
end function

function LivePopularCategoryForName(canonicalName as String) as String
    for each entry in LivePopularCatalog()
        if LCase(LivePopularSafeText(entry.name)) = LCase(canonicalName.Trim()) then return LivePopularSafeText(entry.category)
    end for
    return ""
end function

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
            if matchedName <> "" then filtered = filtered + currentExtinf + Chr(10) + currentHeaders + line + Chr(10)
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
