sub init()
    m.top.functionName = "ClearYouTubeCache"
end sub

sub ClearYouTubeCache()
    fs = CreateObject("roFileSystem")
    if fs = invalid
        m.top.result = false
        return
    end if
    ok = true
    for each volume in ["tmp:/", "cachefs:/"]
        items = fs.GetDirectoryListing(volume)
        if Type(items) <> "roArray"
            ok = false
        else
            for each item in items
                fullpath = volume + item
                if fullpath = "cachefs:/logs" then continue for
                if not fs.Delete(fullpath) then ok = false
            end for
        end if
    end for
    m.top.result = ok
end sub
