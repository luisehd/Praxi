' Roku Plus personal library. Original adapters for public service responses.
' No account credentials, provider headers or resolved CDN links are stored here.

function orbitText(value as dynamic, limit = 2400 as integer) as string
    if GetInterface(value, "ifString") = invalid then return ""
    return left(value, limit)
end function

function orbitInteger(value as dynamic, maximum as integer, fallback = 0 as integer) as integer
    if GetInterface(value, "ifString") <> invalid
        if not CreateObject("roRegex", "^[0-9]{1,9}$", "").isMatch(value) then return fallback
        value = value.toInt()
    end if
    isNumber = GetInterface(value, "ifInt") <> invalid or GetInterface(value, "ifFloat") <> invalid or GetInterface(value, "ifDouble") <> invalid
    if not isNumber then return fallback
    if value < 0 or value > maximum then return fallback
    return int(value)
end function

function orbitImdb(value as dynamic) as string
    text = orbitText(value, 20)
    if not CreateObject("roRegex", "^tt[0-9]{5,12}$", "").isMatch(text) then return ""
    return text
end function

' Only public DNS names over HTTPS. IP literals and credentials are unnecessary
' for these catalogs and deliberately excluded, including alternate IP syntax.
function orbitHttpsUrl(value as dynamic) as string
    url = orbitText(value, 4097)
    if url = "" or len(url) > 4096 then return ""
    if not CreateObject("roRegex", "^https://[^/?#]+([/?#].*)?$", "i").isMatch(url) then return ""
    if CreateObject("roRegex", "[\x00-\x20\x7F\\|]", "").isMatch(url) then return ""
    match = CreateObject("roRegex", "^https://([^/?#]+)", "i").match(url)
    if match.count() < 2 then return ""
    authority = lcase(match[1])
    if instr(1, authority, "@") > 0 then return ""
    parts = authority.split(":")
    if parts.count() > 2 then return ""
    host = parts[0]
    if parts.count() = 2
        port = orbitInteger(parts[1], 65535)
        if port = 0 then return ""
    end if
    if not CreateObject("roRegex", "^[a-z0-9]([a-z0-9-]*[a-z0-9])?(\.[a-z0-9]([a-z0-9-]*[a-z0-9])?)*\.[a-z]{2,63}$", "").isMatch(host) then return ""
    for each ending in [".local", ".localhost", ".lan", ".internal", ".home", ".test", ".invalid"]
        if right(host, len(ending)) = ending then return ""
    end for
    if host = "localhost" then return ""
    return url
end function
