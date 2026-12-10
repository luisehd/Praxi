' Almacenamiento local de perfiles Praxi.
function PraxiProfilesInitialize() as Boolean
    reg = CreateObject("roRegistrySection", "PraxiProfiles")
    if reg = invalid then return false
    if reg.Read("legacy_cleanup_v1") <> "1"
        oldHistory = CreateObject("roRegistrySection", "jglcustoms")
        if oldHistory <> invalid
            for each key in ["history", "searchHistory", "lastSearch", "continueWatching", "playbackPositions", "watchProgress"]
                if oldHistory.Exists(key) then oldHistory.Delete(key)
            end for
            oldHistory.Flush()
        end if
        oldFavorites = CreateObject("roRegistrySection", "PraxiTvFavorites")
        if oldFavorites <> invalid
            oldKeys = oldFavorites.GetKeyList()
            if oldKeys <> invalid
                for each oldKey in oldKeys
                    oldFavorites.Delete(oldKey)
                end for
            end if
            oldFavorites.Flush()
        end if
        reg.Write("legacy_cleanup_v1", "1")
        if not reg.Flush() then return false
    end if
    ids = PraxiProfilesReadIds()
    validIds = []
    for each id in ids
        if PraxiProfileRead(id) <> invalid then validIds.Push(id)
    end for
    if validIds.Count() <> ids.Count()
        if not PraxiProfilesWriteIds(validIds) then return false
    end if
    activeId = reg.Read("active_id")
    if activeId <> "" and PraxiProfileRead(activeId) <> invalid
        PraxiProfileSetActive(activeId)
    else if activeId <> ""
        reg.Delete("active_id") : reg.Flush()
        g = GetGlobalAA()
        if g <> invalid then g.praxiProfile = "" : g.praxiProfileName = "" : g.praxiProfileId = ""
    end if
    return true
end function

function PraxiProfilesReadIds() as Object
    out = []
    reg = CreateObject("roRegistrySection", "PraxiProfiles")
    if reg = invalid then return out
    count = Val(reg.Read("count"))
    if count < 0 then count = 0
    if count > 6 then count = 6
    for i = 0 to count - 1
        id = reg.Read("id_" + i.ToStr())
        if id <> "" then out.Push(id)
    end for
    return out
end function

function PraxiProfilesWriteIds(ids as Object) as Boolean
    if ids = invalid or ids.Count() > 6 then return false
    reg = CreateObject("roRegistrySection", "PraxiProfiles")
    if reg = invalid then return false
    oldCount = Val(reg.Read("count"))
    if oldCount < 0 then oldCount = 0
    for i = 0 to ids.Count() - 1
        reg.Write("id_" + i.ToStr(), ids[i])
    end for
    if oldCount > ids.Count()
        for i = ids.Count() to oldCount - 1
            reg.Delete("id_" + i.ToStr())
        end for
    end if
    reg.Write("count", ids.Count().ToStr())
    return reg.Flush()
end function

function PraxiProfileSectionFor(id as String) as Object
    if id = "" then return invalid
    return CreateObject("roRegistrySection", "PraxiProfile_" + id)
end function
function PraxiProfileSection() as Object
    return PraxiProfileSectionFor(PraxiProfileActiveId())
end function

function PraxiProfileRead(id as String) as Object
    reg = PraxiProfileSectionFor(id)
    if reg = invalid then return invalid
    name = reg.Read("name")
    profileType = reg.Read("type")
    if name = "" or (profileType <> "adult" and profileType <> "kids") then return invalid
    avatar = Val(reg.Read("avatar"))
    if not PraxiAvatarValid(profileType, avatar) then avatar = PraxiAvatarFirst(profileType)
    return { id: id, name: name, type: profileType, avatar: avatar, hasPin: (reg.Read("pin_hash") <> "" and reg.Read("pin_salt") <> ""), isCreate: false }
end function

function PraxiProfileList() as Object
    out = []
    for each id in PraxiProfilesReadIds()
        profile = PraxiProfileRead(id)
        if profile <> invalid then out.Push(profile)
    end for
    return out
end function
function PraxiProfileExists(id as String) as Boolean
    return PraxiProfileRead(id) <> invalid
end function
function PraxiProfileActiveId() as String
    reg = CreateObject("roRegistrySection", "PraxiProfiles")
    if reg = invalid then return ""
    id = reg.Read("active_id")
    if id = "" or not PraxiProfileExists(id) then return ""
    return id
end function

function PraxiProfileSetActive(id as String) as Boolean
    profile = PraxiProfileRead(id)
    if profile = invalid then return false
    reg = CreateObject("roRegistrySection", "PraxiProfiles")
    if reg = invalid then return false
    reg.Write("active_id", id)
    if not reg.Flush() then return false
    g = GetGlobalAA()
    if g <> invalid
        g.praxiProfile = profile.type
        g.praxiProfileName = profile.name
        g.praxiProfileId = id
    end if
    return true
end function

function PraxiProfileCreate(name as String, profileType as String, avatar as Integer) as String
    cleanName = name.Trim()
    if cleanName = "" or (profileType <> "adult" and profileType <> "kids") then return ""
    ids = PraxiProfilesReadIds()
    if ids.Count() >= 6 then return ""
    if not PraxiAvatarValid(profileType, avatar) then avatar = PraxiAvatarFirst(profileType)
    di = CreateObject("roDeviceInfo")
    uuid = ""
    if di <> invalid then uuid = LCase(di.GetRandomUUID().Replace("-", ""))
    if uuid = "" then return ""
    id = Left(uuid, 24)
    section = PraxiProfileSectionFor(id)
    if section = invalid then return ""
    section.Write("name", cleanName) : section.Write("type", profileType) : section.Write("avatar", avatar.ToStr())
    if not section.Flush() then return ""
    ids.Push(id)
    if not PraxiProfilesWriteIds(ids)
        keys = section.GetKeyList()
        if keys <> invalid
            for each key in keys
                section.Delete(key)
            end for
            section.Flush()
        end if
        return ""
    end if
    return id
end function

function PraxiProfileUpdate(id as String, name as String, avatar as Integer) as Boolean
    profile = PraxiProfileRead(id)
    cleanName = name.Trim()
    if profile = invalid or cleanName = "" then return false
    if not PraxiAvatarValid(profile.type, avatar) then return false
    reg = PraxiProfileSectionFor(id)
    reg.Write("name", cleanName) : reg.Write("avatar", avatar.ToStr())
    if not reg.Flush() then return false
    if PraxiProfileActiveId() = id
        g = GetGlobalAA()
        if g <> invalid then g.praxiProfileName = cleanName
    end if
    return true
end function

function PraxiProfileDelete(id as String) as Boolean
    ids = PraxiProfilesReadIds()
    found = -1
    for i = 0 to ids.Count() - 1
        if ids[i] = id then found = i : exit for
    end for
    if found < 0 then return false
    wasActive = (PraxiProfileActiveId() = id)
    section = PraxiProfileSectionFor(id)
    if section <> invalid
        keys = section.GetKeyList()
        if keys <> invalid
            for each key in keys
                section.Delete(key)
            end for
        end if
        section.Flush()
    end if
    ids.Delete(found)
    if not PraxiProfilesWriteIds(ids) then return false
    if wasActive
        reg = CreateObject("roRegistrySection", "PraxiProfiles")
        reg.Delete("active_id")
        if not reg.Flush() then return false
        g = GetGlobalAA()
        if g <> invalid then g.praxiProfile = "" : g.praxiProfileName = "" : g.praxiProfileId = ""
    end if
    return true
end function

function PraxiProfileSetPin(id as String, pin as String) as Boolean
    if not PraxiProfileExists(id) or not PraxiProfileDigits(pin) then return false
    di = CreateObject("roDeviceInfo")
    salt = ""
    if di <> invalid then salt = LCase(di.GetRandomUUID().Replace("-", ""))
    if salt = "" then return false
    hash = v4a08("praxi|profile-pin|v1|" + id + "|" + salt + "|" + pin)
    if Len(hash) <> 64 then return false
    reg = PraxiProfileSectionFor(id)
    reg.Write("pin_salt", salt) : reg.Write("pin_hash", hash) : reg.Write("pin_version", "1")
    return reg.Flush()
end function

function PraxiProfileVerifyPin(id as String, pin as String) as Boolean
    if not PraxiProfileDigits(pin) then return false
    reg = PraxiProfileSectionFor(id)
    if reg = invalid then return false
    salt = reg.Read("pin_salt") : expected = reg.Read("pin_hash")
    if salt = "" or expected = "" then return false
    actual = v4a08("praxi|profile-pin|v1|" + id + "|" + salt + "|" + pin)
    return actual <> "" and actual = expected
end function

function PraxiProfileClearPin(id as String) as Boolean
    if not PraxiProfileExists(id) then return false
    reg = PraxiProfileSectionFor(id)
    reg.Delete("pin_salt") : reg.Delete("pin_hash") : reg.Delete("pin_version")
    return reg.Flush()
end function

function PraxiAvatarFirst(profileType as String) as Integer
    if profileType = "kids" then return 16
    return 1
end function

function PraxiAvatarLast(profileType as String) as Integer
    if profileType = "kids" then return 30
    return 15
end function

function PraxiAvatarValid(profileType as String, avatar as Integer) as Boolean
    return avatar >= PraxiAvatarFirst(profileType) and avatar <= PraxiAvatarLast(profileType)
end function

function PraxiProfileDigits(pin as String) as Boolean
    if Len(pin) <> 4 then return false
    for i = 1 to 4
        digit = Mid(pin, i, 1)
        if digit < "0" or digit > "9" then return false
    end for
    return true
end function
