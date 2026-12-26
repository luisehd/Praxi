' Praxi SearchScreen - persistencia de preferencias e historial.
' Comparte el contexto m del componente SearchScreen.

function SearchLoadLivePreference() as Boolean
    reg = PraxiProfileSection()
    if reg = invalid then return false
    return LCase(reg.Read("search_live_enabled")) = "true"
end function

sub SearchSaveLivePreference()
    reg = PraxiProfileSection()
    if reg = invalid
        SearchLog("No se guardó la preferencia de canales: no hay un perfil activo.")
        return
    end if
    value = "false"
    if m.searchLiveEnabled then value = "true"
    reg.Write("search_live_enabled", value)
    if not reg.Flush() then SearchLog("ERROR: no se pudo guardar la preferencia de canales del perfil.")
end sub

sub SearchLoadRecents()
    m.recentSearches = []
    m.recentStart = 0
    reg = PraxiProfileSection()
    if reg = invalid then return
    count = Val(reg.Read("search_recent_count"))
    if count < 0 then count = 0
    if count > 8 then count = 8
    for i = 0 to count - 1
        term = reg.Read("search_recent_" + i.ToStr()).Trim()
        if term <> ""
            duplicate = false
            for each old in m.recentSearches
                if SearchNormalize(old) = SearchNormalize(term)
                    duplicate = true
                    exit for
                end if
            end for
            if not duplicate and m.recentSearches.Count() < 8 then m.recentSearches.Push(term)
        end if
    end for
    SearchLog("Búsquedas recientes cargadas del perfil activo: " + m.recentSearches.Count().ToStr())
end sub

sub SearchSaveRecents()
    reg = PraxiProfileSection()
    if reg = invalid
        SearchLog("No se guardaron búsquedas: no hay un perfil activo.")
        return
    end if
    oldCount = Val(reg.Read("search_recent_count"))
    if oldCount < 0 then oldCount = 0
    if oldCount > 8 then oldCount = 8
    count = m.recentSearches.Count()
    if count > 8 then count = 8
    for i = 0 to 7
        key = "search_recent_" + i.ToStr()
        if i < count
            reg.Write(key, m.recentSearches[i])
        else if i < oldCount
            reg.Delete(key)
        end if
    end for
    reg.Write("search_recent_count", count.ToStr())
    if not reg.Flush() then SearchLog("ERROR: no se pudieron guardar las búsquedas recientes del perfil.")
end sub

sub SearchAddRecent(term as String)
    clean = term.Trim()
    if clean = "" then return
    normalized = SearchNormalize(clean)
    if normalized = "" or normalized = m.lastSavedSearchNormalized then return
    m.lastSavedSearchNormalized = normalized
    updated = [clean]
    for each old in m.recentSearches
        if SearchNormalize(old) <> SearchNormalize(clean) and updated.Count() < 8 then updated.Push(old)
    end for
    m.recentSearches = updated
    m.recentIndex = 0
    m.recentStart = 0
    SearchSaveRecents()
    SearchRenderRecentPanel()
end sub

sub SearchClearRecents()
    m.recentSearches = []
    m.lastSavedSearchNormalized = ""
    m.recentIndex = 0
    m.recentStart = 0
    SearchSaveRecents()
    m.recentFocused = false
    SearchRenderRecentPanel()
    if m.keyboard <> invalid then m.keyboard.CallFunc("FocusA")
    SearchLog("Búsquedas recientes eliminadas del perfil activo")
end sub
