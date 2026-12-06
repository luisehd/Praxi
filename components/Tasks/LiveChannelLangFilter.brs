' Filtro de idioma y país para la TV en vivo (módulo independiente).
' Excluye un canal si su nombre contiene como palabra completa United States, US, USA,
' EE. UU., EEUU, Estados Unidos o English; si tvg-country indica US; o si tvg-language indica English.
' Los parámetros de metadatos pueden venir vacíos.
function PraxiLiveChannelExcluded(name as String, tvgCountry as String, tvgLanguage as String) as Boolean
    if PraxiLiveNameHasWord(name, ["UNITED STATES", "US", "USA", "EE UU", "EEUU", "ESTADOS UNIDOS", "ENGLISH"]) then return true
    codes = "," + LCase(tvgCountry).Replace(" ", "").Replace(";", ",") + ","
    if Instr(1, codes, ",us,") > 0 then return true
    if Instr(1, LCase(tvgLanguage), "english") > 0 then return true
    return false
end function

' Compara por palabras completas: "EE. UU." queda como "EE UU" y "USA2" no coincide con "USA".
function PraxiLiveNameHasWord(name as String, terms as Object) as Boolean
    padded = " " + PraxiLiveNormalizeName(name) + " "
    for each term in terms
        if Instr(1, padded, " " + term + " ") > 0 then return true
    end for
    return false
end function

function PraxiLiveNormalizeName(name as String) as String
    text = UCase(name)
    for each sep in [".", ",", "-", "_", "(", ")", "[", "]", "|", "/", ":", ";", "+", "&", "!", "?", chr(34)]
        text = text.Replace(sep, " ")
    end for
    while Instr(1, text, "  ") > 0
        text = text.Replace("  ", " ")
    end while
    return text.Trim()
end function
