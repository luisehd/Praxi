' PraxiYouTubeRecents — responsabilidad modular de PraxiYouTubeScreen; comparte el contexto m.

function InvScrRecentsLoad() as Object
    terms = []
    section = PraxiYouTubeProfileSection(m.profileId)
    if section = invalid then return terms
    count = Val(section.Read("inv_search_count"))
    if count < 0 then count = 0
    if count > 8 then count = 8
    for i = 0 to count - 1
        t = InvScrStr(section.Read("inv_search_" + i.ToStr())).Trim()
        if t <> "" then terms.Push(t)
    end for
    return terms
end function

sub InvScrRecentsSave(terms as Object)
    section = PraxiYouTubeProfileSection(m.profileId)
    if section = invalid then return
    oldCount = Val(section.Read("inv_search_count"))
    if oldCount < 0 then oldCount = 0
    if oldCount > 8 then oldCount = 8
    count = terms.Count()
    for i = 0 to 7
        key = "inv_search_" + i.ToStr()
        if i < count
            section.Write(key, terms[i])
        else if i < oldCount
            section.Delete(key)
        end if
    end for
    section.Write("inv_search_count", count.ToStr())
    section.Flush()
end sub

sub InvScrRecentAdd(term as String)
    updated = [term]
    for each old in m.recents
        if LCase(old) <> LCase(term) and updated.Count() < 8 then updated.Push(old)
    end for
    m.recents = updated
    InvScrRecentsSave(updated)
    InvScrRenderRecents()
end sub

sub InvScrRenderRecents()
    content = CreateObject("roSGNode", "ContentNode")
    for each t in m.recents
        row = content.CreateChild("ContentNode")
        row.title = t
    end for
    m.recentList.content = content
    if m.recents.Count() = 0
        m.recentTitle.text = "Sin búsquedas recientes"
    else
        m.recentTitle.text = "Búsquedas recientes"
    end if
end sub
