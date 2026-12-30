' Helper único para prefijar cada registro propio de Praxi con la marca CDMX.
' El servicio PraxiTime actualiza el campo global una vez por segundo.

function PraxiLogPrefix() as String
    globalAA = GetGlobalAA()
    if globalAA <> invalid
        if globalAA.praxiLogPrefix <> invalid
            prefix = globalAA.praxiLogPrefix
            if Type(prefix) = "String" or Type(prefix) = "roString"
                if Len(prefix) = 18 then return prefix
            end if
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
