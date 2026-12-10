' Filtro de idioma y país para la TV en vivo (módulo independiente).
' Excluye señales en inglés, de países angloparlantes, Brasil y plataformas de video social.
' EN/ENG/INGLÉS se aceptan como códigos o nombres de idioma en metadatos; en el nombre,
' EN solo se interpreta como etiqueta cuando aparece al final para no excluir "Canal en vivo".
' Los parámetros de metadatos pueden venir vacíos.
function PraxiLiveChannelExcluded(name as String, tvgCountry as String, tvgLanguage as String) as Boolean
    if PraxiLiveHasBracketedLanguageTag(name) then return true
    if PraxiLiveNameHasWord(name, ["UNITED STATES", "US", "USA", "EE UU", "EEUU", "ESTADOS UNIDOS", "UK", "UNITED KINGDOM", "GREAT BRITAIN", "BRITISH", "ENG", "ENGLISH", "INGLES", "ESPANA", "TWITCH", "TWICH", "TTV", "YOUTUBE", "BR", "BRAZIL"]) then return true
    if PraxiLiveNameHasFinalWord(name, ["EN"]) then return true
    codes = "," + LCase(tvgCountry).Replace(" ", "").Replace(";", ",") + ","
    for each tag in ["us", "usa", "uk", "gb", "au", "nz", "ie", "br", "brazil"]
        if Instr(1, codes, "," + tag + ",") > 0 then return true
    end for
    if PraxiLiveNameHasWord(tvgLanguage, ["EN", "ENG", "ENGLISH", "INGLES"]) then return true
    return false
end function

' Etiqueta de idioma o país entre paréntesis, corchetes o «/»: «(EN)», «[EN/LAT]», «[GB]».
' No cuenta «en» dentro de una frase («Cine en Español»). Las señales con etiqueta dual
' inglés/latino se excluyen porque no hay forma fiable de garantizar la pista latina.
function PraxiLiveHasBracketedLanguageTag(name as String) as Boolean
    text = UCase(name)
    text = text.Replace("á", "A").Replace("Á", "A").Replace("é", "E").Replace("É", "E").Replace("í", "I").Replace("Í", "I").Replace("ó", "O").Replace("Ó", "O").Replace("ú", "U").Replace("Ú", "U").Replace("ü", "U").Replace("Ü", "U").Replace("ñ", "N").Replace("Ñ", "N")
    for each tag in ["EN", "ENG", "ENGLISH", "INGLES"]
        for each opener in ["(", "[", "/"]
            for each closer in [")", "]", "/"]
                if Instr(1, text, opener + tag + closer) > 0 then return true
            end for
        end for
    end for
    for each code in ["GB", "IE", "AU", "NZ", "IN"]
        if Instr(1, text, "[" + code + "]") > 0 then return true
    end for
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
    ' Unifica la É acentuada con la E para que "Inglés" y "INGLES" coincidan.
    text = text.Replace("á", "A").Replace("Á", "A").Replace("é", "E").Replace("É", "E").Replace("í", "I").Replace("Í", "I").Replace("ó", "O").Replace("Ó", "O").Replace("ú", "U").Replace("Ú", "U").Replace("ü", "U").Replace("Ü", "U").Replace("ñ", "N").Replace("Ñ", "N")
    for each sep in [".", ",", "-", "_", "(", ")", "[", "]", "|", "/", ":", ";", "+", "&", "!", "?", chr(34)]
        text = text.Replace(sep, " ")
    end for
    while Instr(1, text, "  ") > 0
        text = text.Replace("  ", " ")
    end while
    return text.Trim()
end function
