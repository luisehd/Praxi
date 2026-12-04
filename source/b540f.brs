function PraxiIsKids() as Boolean
    g = GetGlobalAA()
    return g.praxiProfile = "kids"
end function

function THEME_BG() as String
    if PraxiIsKids() then return "0x14393CFF"
    return "0x0F2B2EFF"
end function

function THEME_SURFACE() as String
    if PraxiIsKids() then return "0x1F5256E6"
    return "0x173F42E6"
end function

function THEME_SURFACE2() as String
    if PraxiIsKids() then return "0x2A6A6EEB"
    return "0x1D4E52EB"
end function

function THEME_LINE() as String
    if PraxiIsKids() then return "0xFFD58A99"
    return "0x7FD1C799"
end function

function THEME_RAIL() as String
    if PraxiIsKids() then return "0x14393CF0"
    return "0x12363AF0"
end function

function THEME_TEXT() as String
    if PraxiIsKids() then return "0xFFFCF2FF"
    return "0xF8F5EEFF"
end function

function THEME_MUTED() as String
    if PraxiIsKids() then return "0xCDE7E2FF"
    return "0xB9D3CEFF"
end function

function THEME_MUTED2() as String
    if PraxiIsKids() then return "0x9CC4BEFF"
    return "0x8FB0ABFF"
end function

function THEME_ACCENT() as String
    if PraxiIsKids() then return "0xFFB84DFF"
    return "0x3E9C93FF"
end function

function THEME_ACCENT_LT() as String
    if PraxiIsKids() then return "0xFFD58AFF"
    return "0x7FD1C7FF"
end function

function THEME_ACCENT2() as String
    if PraxiIsKids() then return "0xF6A6C1FF"
    return "0xC7B8EAFF"
end function

function THEME_LIVE() as String
    if PraxiIsKids() then return "0xF2A38CFF"
    return "0xF2A38CFF"
end function

function THEME_GREEN() as String
    if PraxiIsKids() then return "0x9BE3B0FF"
    return "0xA3CFA6FF"
end function

function THEME_GOLD() as String
    if PraxiIsKids() then return "0xFFE08AFF"
    return "0xFFD58AFF"
end function

function THEME_ERR_BG() as String
    if PraxiIsKids() then return "0x3B2A27F0"
    return "0x3B2A27F0"
end function

function THEME_ERR_LINE() as String
    if PraxiIsKids() then return "0xF2A38C66"
    return "0xF2A38C66"
end function

function THEME_ERR_ICON() as String
    if PraxiIsKids() then return "0xF2A38CFF"
    return "0xF2A38CFF"
end function

function ThemeFont(size as Integer, bold as Boolean) as Object
    if m.fontCache = invalid then m.fontCache = {}
    key = size.ToStr() + Tern(bold, "b", "r")
    if m.fontCache[key] <> invalid then return m.fontCache[key]
    f = CreateObject("roSGNode", "Font")
    if bold
        f.uri = "font:BoldSystemFontFile"
    else
        f.uri = "font:SystemFontFile"
    end if
    f.size = size
    m.fontCache[key] = f
    return f
end function
function TextW(s as String, size as Integer) as Integer
    return Int(Len(s) * size * 0.56)
end function
function RAIL_W_COLLAPSED() as Integer : return 360 : end function
function RAIL_W_EXPANDED()  as Integer : return 360 : end function
function Tern(cond as Boolean, a as Dynamic, b as Dynamic) as Dynamic
    if cond then return a
    return b
end function
function PROXY_PORT() as Integer : return 8888 : end function
function GRID_COLS()     as Integer : return 6   : end function
function GRID_GAP()      as Integer : return 22  : end function
function TILE_W()        as Integer : return 282 : end function
function CH_TILE_H()     as Integer : return 158 : end function
function POSTER_TILE_H() as Integer : return 350 : end function
function TILE_LABEL_H()  as Integer : return 54  : end function
function VISIBLE_ROWS()  as Integer : return 2   : end function
