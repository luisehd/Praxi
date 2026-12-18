function IsValidStr(s as Dynamic) as Boolean
    if s = invalid then return false
    t = Type(s)
    return (t = "String" or t = "roString") and s <> ""
end function
function SafeStr(val as Dynamic) as String
    if val = invalid then return ""
    t = Type(val)
    if t = "String" or t = "roString" then return val
    if GetInterface(val, "ifToStr") <> invalid then return val.ToStr()
    return ""
end function
function CanPlayVod() as Boolean
    m.hevcOk = true
    return true
end function
