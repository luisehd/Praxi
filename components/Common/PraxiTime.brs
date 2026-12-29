' Conversiones puras para el reloj de internet de Praxi.
' America/Mexico_City usa offset -06:00 para el periodo soportado.

function PraxiTimeDaysFromCivil(y as Integer, mo as Integer, d as Integer) as Integer
    if mo <= 2 then y = y - 1
    era = Int(y / 400)
    yoe = y - era * 400
    mp = mo + 9
    if mo > 2 then mp = mo - 3
    doy = Int((153 * mp + 2) / 5) + d - 1
    doe = yoe * 365 + Int(yoe / 4) - Int(yoe / 100) + doy
    return era * 146097 + doe - 719468
end function

function PraxiTimePad(value as Integer, width as Integer) as String
    out = value.ToStr()
    while Len(out) < width
        out = "0" + out
    end while
    return out
end function

function PraxiTimeCdmxParts(epoch as Integer) as Object
    localEpoch = epoch - 21600
    days = Int(localEpoch / 86400)
    daySeconds = localEpoch - days * 86400
    z = days + 719468
    era = Int(z / 146097)
    doe = z - era * 146097
    yoe = Int((doe - Int(doe / 1460) + Int(doe / 36524) - Int(doe / 146096)) / 365)
    year = yoe + era * 400
    doy = doe - (365 * yoe + Int(yoe / 4) - Int(yoe / 100))
    mp = Int((5 * doy + 2) / 153)
    day = doy - Int((153 * mp + 2) / 5) + 1
    month = mp + 3
    if mp >= 10 then month = mp - 9
    if month <= 2 then year = year + 1
    hour = Int(daySeconds / 3600)
    minute = Int((daySeconds mod 3600) / 60)
    second = daySeconds mod 60
    iso = PraxiTimePad(year, 4) + "-" + PraxiTimePad(month, 2) + "-" + PraxiTimePad(day, 2) + "T" + PraxiTimePad(hour, 2) + ":" + PraxiTimePad(minute, 2) + ":" + PraxiTimePad(second, 2) + "-06:00"
    return { year: year, month: month, day: day, hour: hour, minute: minute, second: second, iso: iso, offset: "-06:00" }
end function

function PraxiTimeCdmxIso(epoch as Integer) as String
    if epoch <= 0 then return ""
    return PraxiTimeCdmxParts(epoch).iso
end function
