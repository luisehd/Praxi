' Filtro de idioma y país para la TV en vivo (módulo independiente).
' Excluye un canal si su nombre contiene "United States" o "English",
' si su metadato tvg-country indica US, o si tvg-language indica English.
' Los parámetros de metadatos pueden venir vacíos.
function PraxiLiveChannelExcluded(name as String, tvgCountry as String, tvgLanguage as String) as Boolean
    low = LCase(name)
    if Instr(1, low, "united states") > 0 then return true
    if Instr(1, low, "english") > 0 then return true
    codes = "," + LCase(tvgCountry).Replace(" ", "").Replace(";", ",") + ","
    if Instr(1, codes, ",us,") > 0 then return true
    if Instr(1, LCase(tvgLanguage), "english") > 0 then return true
    return false
end function
