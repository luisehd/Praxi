' Helper único para prefijar cada registro propio de Praxi con la marca CDMX.
' El servicio PraxiTime actualiza el campo global una vez por segundo.

function PraxiLogPrefix() as String
    prefix = invalid
    if m <> invalid
        if m.global <> invalid then prefix = m.global.praxiLogPrefix
    end if
    if prefix = invalid or prefix = ""
        globalAA = GetGlobalAA()
        if globalAA <> invalid then prefix = globalAA.praxiLogPrefix
    end if
    if prefix <> invalid
        if Type(prefix) = "String" or Type(prefix) = "roString"
            if Len(prefix) = 15 then return prefix
        end if
    end if
    return "[---- --:--:--]"
end function

function PraxiLogValue(value as Dynamic) as String
    if value = invalid then return ""
    valueType = Type(value)
    if valueType = "String" or valueType = "roString" then return value
    if valueType = "Boolean" or valueType = "roBoolean"
        if value then return "true"
        return "false"
    end if
    return value.ToStr()
end function

function PraxiLogCacheBoundary(character as String) as Boolean
    return Instr(1, "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_", character) = 0
end function

function PraxiLogColorCacheWord(message as String) as String
    output = ""
    cursor = 1
    while cursor <= Len(message)
        remaining = Mid(message, cursor)
        cachePos = Instr(1, remaining, "Cache")
        upperPos = Instr(1, remaining, "CACHE")
        if cachePos = 0 or (upperPos > 0 and upperPos < cachePos) then cachePos = upperPos
        if cachePos = 0
            output = output + remaining
            exit while
        end if
        absolutePos = cursor + cachePos - 1
        beforeOk = (absolutePos = 1)
        afterOk = (absolutePos + 5 > Len(message))
        if not beforeOk then beforeOk = PraxiLogCacheBoundary(Mid(message, absolutePos - 1, 1))
        if not afterOk then afterOk = PraxiLogCacheBoundary(Mid(message, absolutePos + 5, 1))
        if beforeOk and afterOk
            token = Mid(message, absolutePos, 5)
            output = output + Mid(message, cursor, absolutePos - cursor) + Chr(27) + "[33m" + token + Chr(27) + "[0m"
            cursor = absolutePos + 5
        else
            output = output + Mid(message, cursor, absolutePos - cursor + 1)
            cursor = absolutePos + 1
        end if
    end while
    return output
end function

sub PraxiLogWrite(message as Dynamic)
    line = PraxiLogValue(message)
    if Left(line, 17) = "[Praxi][Cache TV]" then line = PraxiLogColorCacheWord(line)
    print PraxiLogPrefix() + " " + line
end sub

sub PraxiCacheTvLog(message as Dynamic)
    PraxiLogWrite("[Praxi][Cache TV] " + PraxiLogValue(message))
end sub

sub PraxiLogWriteParts(parts as Object)
    line = ""
    if parts <> invalid
        for each part in parts
            line = line + PraxiLogValue(part)
        end for
    end if
    PraxiLogWrite(line)
end sub
