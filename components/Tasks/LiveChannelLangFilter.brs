' Filtro de idioma y país para la TV en vivo (módulo independiente).
' Excluye canales de Estados Unidos y señales identificadas como inglés.
' EN/ENG se aceptan como códigos de idioma en metadatos; en el nombre, EN solo
' se interpreta como etiqueta cuando aparece al final para no excluir "Canal en vivo".
' Los parámetros de metadatos pueden venir vacíos.
function PraxiLiveChannelExcluded(name as String, tvgCountry as String, tvgLanguage as String) as Boolean
    if PraxiLiveNameHasWord(name, ["UNITED STATES", "US", "USA", "EE UU", "EEUU", "ESTADOS UNIDOS", "ENG", "ENGLISH"]) then return true
    if PraxiLiveNameHasFinalWord(name, ["EN"]) then return true
    codes = "," + LCase(tvgCountry).Replace(" ", "").Replace(";", ",") + ","
    if Instr(1, codes, ",us,") > 0 then return true
    if PraxiLiveNameHasWord(tvgLanguage, ["EN", "ENG", "ENGLISH"]) then return true
    return false
end function

' EN solo se acepta en el nombre como etiqueta final; no como preposición dentro del título.
function PraxiLiveNameHasFinalWord(name as String, terms as Object) as Boolean
    normalized = PraxiLiveNormalizeName(name)
    if normalized = "" then return false
    words = normalized.Split(" ")
    if words.Count() = 0 then return false
    lastWord = words[words.Count() - 1]
    for each term in terms
        if lastWord = term then return true
    end for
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
