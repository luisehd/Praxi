' Praxi SearchScreen - normalización, coincidencia y clasificación.
' Comparte el contexto m del componente SearchScreen.

function SearchNormalize(value as String) as String
    out = LCase(value)
    out = out.Replace("á","a").Replace("à","a").Replace("ä","a").Replace("â","a")
    out = out.Replace("é","e").Replace("è","e").Replace("ë","e").Replace("ê","e")
    out = out.Replace("í","i").Replace("ì","i").Replace("ï","i").Replace("î","i")
    out = out.Replace("ó","o").Replace("ò","o").Replace("ö","o").Replace("ô","o")
    out = out.Replace("ú","u").Replace("ù","u").Replace("ü","u").Replace("û","u")
    out = out.Replace("ñ","n")
    out = CreateObject("roRegex","[^a-z0-9 ]","").replaceAll(out," ")
    out = CreateObject("roRegex","\s+","").replaceAll(out," ").trim()
    return out
end function

function SearchCompactKey(value as String) as String
    return CreateObject("roRegex","[^a-z0-9]","").replaceAll(SearchNormalize(value),"")
end function

function SearchApproximateMatch(leftKey as String, rightKey as String) as Boolean
    if leftKey = "" or rightKey = "" then return false
    size = Len(leftKey)
    if size < 5 then return false
    limit = 1
    if size >= 9 then limit = 2
    if Abs(size - Len(rightKey)) > limit then return false
    return SearchDamerauDistance(leftKey,rightKey,limit) <= limit
end function

function SearchDamerauDistance(leftKey as String, rightKey as String, limit as Integer) as Integer
    lenLeft = Len(leftKey)
    lenRight = Len(rightKey)
    if lenLeft = 0 then return lenRight
    if lenRight = 0 then return lenLeft
    if Abs(lenLeft - lenRight) > limit then return limit + 1
    matrix = []
    firstRow = []
    for j = 0 to lenRight
        firstRow.Push(j)
    end for
    matrix.Push(firstRow)
    for i = 1 to lenLeft
        currentRow = [i]
        for j = 1 to lenRight
            cost = 0
            if Mid(leftKey,i,1) <> Mid(rightKey,j,1) then cost = 1
            deletion = matrix[i - 1][j] + 1
            insertion = currentRow[j - 1] + 1
            substitution = matrix[i - 1][j - 1] + cost
            best = deletion
            if insertion < best then best = insertion
            if substitution < best then best = substitution
            if i > 1 and j > 1
                if Mid(leftKey,i,1) = Mid(rightKey,j - 1,1) and Mid(leftKey,i - 1,1) = Mid(rightKey,j,1)
                    transposition = matrix[i - 2][j - 2] + 1
                    if transposition < best then best = transposition
                end if
            end if
            currentRow.Push(best)
        end for
        matrix.Push(currentRow)
    end for
    return matrix[lenLeft][lenRight]
end function

function SearchFuzzyWordsMatch(queryText as String, titleText as String) as Boolean
    queryWords = queryText.Split(" ")
    titleWords = titleText.Split(" ")
    queryKey = SearchCompactKey(queryText)
    if queryWords.Count() = 1
        for each word in titleWords
            if SearchApproximateMatch(queryKey,SearchCompactKey(word)) then return true
        end for
        return false
    end if
    if titleWords.Count() < queryWords.Count() then return false
    for start = 0 to titleWords.Count() - queryWords.Count()
        windowText = ""
        for offset = 0 to queryWords.Count() - 1
            if windowText <> "" then windowText += " "
            windowText += titleWords[start + offset]
        end for
        if SearchApproximateMatch(queryKey,SearchCompactKey(windowText)) then return true
    end for
    return false
end function

function SearchItemMatchRank(item as Dynamic, queryText as String) as Integer
    queryKey = SearchCompactKey(queryText)
    if queryKey = "" then return 0
    bestRank = 0
    candidates = [SearchItemTitle(item),SearchSafeText(item.originalTitle)]
    for each candidate in candidates
        candidateText = SearchNormalize(candidate)
        candidateKey = SearchCompactKey(candidateText)
        if candidateKey <> ""
            if Instr(1,candidateKey,queryKey) > 0
                if Left(candidateKey,Len(queryKey)) = queryKey then return 1
                if bestRank < 2 then bestRank = 2
            else if SearchFuzzyWordsMatch(queryText,candidateText)
                if bestRank < 3 then bestRank = 3
            end if
        end if
    end for
    return bestRank
end function

function SearchItemYear(item as Dynamic) as String
    year = SearchSafeText(item.year)
    if year = "" then year = SearchSafeText(item.releaseYear)
    return year
end function

function SearchItemTitle(item as Dynamic) as String
    if item = invalid then return "Sin título"
    value = SearchSafeText(item.cleanTitle)
    if value = "" then value = SearchSafeText(item.title)
    if value = "" then value = SearchSafeText(item.name)
    if value = "" then value = "Sin título"
    return value
end function

function SearchItemPoster(item as Dynamic) as String
    if item = invalid then return ""
    for each key in ["_searchPoster", "_historyPoster", "showIconUrl", "posterUrl", "showPosterUrl", "poster", "image", "background"]
        value = SearchSafeText(item[key])
        if Left(value, 2) = "//" then value = "https:" + value
        if Left(LCase(value), 4) = "http" or Left(value, 6) = "pkg:/"
            return value
        end if
    end for
    return ""
end function

function SearchSafeText(value as Dynamic) as String
    if value = invalid then return ""
    if GetInterface(value, "ifString") <> invalid then return value
    if GetInterface(value, "ifInt") <> invalid then return value.ToStr()
    return ""
end function

function SearchResultType(id as String) as String
    if id = "hdMovie" then return "Película"
    if id = "hdSeries" then return "Serie"
    if id = "anime" then return "Anime"
    if id = "cartoon" then return "Caricatura"
    if id = "live" then return "Canal"
    return "Contenido"
end function

function SearchCollectResults(categoryId as String) as Object
    out = []
    if categoryId = "live" and not m.searchLiveEnabled then return out
    startsWithQuery = []
    containsQuery = []
    approximateQuery = []
    seen = {}
    query = SearchNormalize(m.searchQuery)
    src = m.sources[categoryId]
    if src <> invalid and src.status = "done"
        for each item in src.items
            matchRank = SearchItemMatchRank(item,query)
            if query = "" then matchRank = 1
            if matchRank > 0
                itemType = SearchResultType(categoryId)
                item["_searchType"] = itemType
                item["_searchCategory"] = categoryId
                if categoryId = "live" then item["_isLiveHit"] = true
                title = SearchItemTitle(item)
                identity = SearchCompactKey(title)
                year = SearchItemYear(item)
                key = itemType + "|" + identity + "|" + year
                if identity <> "" and not seen.DoesExist(key)
                    seen[key] = true
                    if matchRank = 1
                        startsWithQuery.Push(item)
                    else if matchRank = 2
                        containsQuery.Push(item)
                    else
                        approximateQuery.Push(item)
                    end if
                end if
            end if
        end for
    end if
    for each item in startsWithQuery
        out.Push(item)
    end for
    for each item in containsQuery
        out.Push(item)
    end for
    for each item in approximateQuery
        out.Push(item)
    end for
    return out
end function
