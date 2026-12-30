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

sub PraxiLogWrite(message as Dynamic)
    print PraxiLogPrefix() + " " + PraxiLogValue(message)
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
