' Filtro de idioma y país para la TV en vivo (módulo independiente).
' Excluye señales en inglés, portugués, de países angloparlantes, Brasil y plataformas sociales.
' Los metadatos tvg-language aceptan códigos ISO habituales y nombres de idioma.
' Las etiquetas de idioma en nombres se comparan por palabra completa para evitar falsos positivos.
' Los parámetros de metadatos pueden venir vacíos.
function PraxiLiveChannelExcluded(name as String, tvgCountry as String, tvgLanguage as String) as Boolean
    return PraxiLiveChannelExclusionReason(name, tvgCountry, tvgLanguage) <> ""
end function

' Devuelve "portuguese", "other" o "" para registrar el motivo del filtro por fuente.
function PraxiLiveChannelExclusionReason(name as String, tvgCountry as String, tvgLanguage as String) as String
    if PraxiLiveHasBracketedLanguageTag(name)
        if PraxiLiveHasBracketedPortugueseTag(name) then return "portuguese"
        return "other"
    end if
    if PraxiLiveNameHasWord(name, ["PORTUGUESE", "PORTUGUES", "PORTUGUESA", "BRAZILIAN", "BRAZIL", "BRASIL", "BR"]) then return "portuguese"
    if PraxiLiveNameHasFinalWord(name, ["PT", "POR"]) then return "portuguese"
    if PraxiLiveNameHasWord(tvgCountry, ["BR", "BRA", "BRAZIL", "BRASIL"]) then return "portuguese"
    if PraxiLiveNameHasWord(tvgLanguage, ["PT", "POR", "PORTUGUESE", "PORTUGUES", "PORTUGUESA", "BRAZILIAN"]) then return "portuguese"

    if PraxiLiveNameHasWord(name, ["UNITED STATES", "US", "USA", "EE UU", "EEUU", "ESTADOS UNIDOS", "UK", "UNITED KINGDOM", "GREAT BRITAIN", "BRITISH", "ATLANTIC", "ENG", "ENGLISH", "INGLES", "ESPANA", "TWITCH", "TWICH", "TTV", "YOUTUBE"]) then return "other"
    if PraxiLiveNameHasFinalWord(name, ["EN"]) then return "other"
    if PraxiLiveNameHasWord(tvgCountry, ["US", "USA", "UK", "GB", "AU", "NZ", "IE", "IN"]) then return "other"
    if not PraxiLiveHasSpanishEnglishTag(tvgLanguage) and PraxiLiveNameHasWord(tvgLanguage, ["EN", "ENG", "ENGLISH", "INGLES"]) then return "other"
    return ""
end function

function PraxiLiveHasSpanishEnglishTag(tvgLanguage as String) as Boolean
    normalized = PraxiLiveNormalizeName(tvgLanguage)
    hasSpanish = PraxiLiveNameHasWord(normalized, ["ESP", "SPA", "ES", "ESPANOL", "SPANISH", "LATINO"])
    hasEnglish = PraxiLiveNameHasWord(normalized, ["INGLES", "ENGLISH", "ENG"])
    return hasSpanish and hasEnglish
end function

function PraxiLiveHasBracketedPortugueseTag(name as String) as Boolean
    text = UCase(name)
    text = text.Replace("á", "A").Replace("Á", "A").Replace("é", "E").Replace("É", "E").Replace("í", "I").Replace("Í", "I").Replace("ó", "O").Replace("Ó", "O").Replace("ú", "U").Replace("Ú", "U").Replace("ü", "U").Replace("Ü", "U").Replace("ñ", "N").Replace("Ñ", "N")
    for each tag in ["PT", "POR", "PORTUGUESE", "PORTUGUES", "PORTUGUESA", "PT-BR", "PT_BR"]
        for each opener in ["(", "[", "/"]
            for each closer in [")", "]", "/"]
                if Instr(1, text, opener + tag + closer) > 0 then return true
            end for
        end for
    end for
    return false
end function

' Reconoce etiquetas de idioma entre paréntesis, corchetes o barras; no la preposición «en».
function PraxiLiveHasBracketedLanguageTag(name as String) as Boolean
    text = UCase(name)
    text = text.Replace("á", "A").Replace("Á", "A").Replace("é", "E").Replace("É", "E").Replace("í", "I").Replace("Í", "I").Replace("ó", "O").Replace("Ó", "O").Replace("ú", "U").Replace("Ú", "U").Replace("ü", "U").Replace("Ü", "U").Replace("ñ", "N").Replace("Ñ", "N")
    for each tag in ["EN", "ENG", "ENGLISH", "INGLES", "PT", "POR", "PORTUGUESE", "PORTUGUES", "PORTUGUESA", "PT-BR", "PT_BR"]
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

' Compara por palabras completas: «EE. UU.» queda como «EE UU» y «USA2» no coincide con «USA».
function PraxiLiveNameHasWord(name as String, terms as Object) as Boolean
    padded = " " + PraxiLiveNormalizeName(name) + " "
    for each term in terms
        if Instr(1, padded, " " + term + " ") > 0 then return true
    end for
    return false
end function

function PraxiLiveNormalizeName(name as String) as String
    text = UCase(name)
    text = text.Replace("á", "A").Replace("Á", "A").Replace("é", "E").Replace("É", "E").Replace("í", "I").Replace("Í", "I").Replace("ó", "O").Replace("Ó", "O").Replace("ú", "U").Replace("Ú", "U").Replace("ü", "U").Replace("Ü", "U").Replace("ñ", "N").Replace("Ñ", "N")
    for each sep in [".", ",", "-", "_", "(", ")", "[", "]", "|", "/", ":", ";", "+", "&", "!", "?", chr(34)]
        text = text.Replace(sep, " ")
    end for
    while Instr(1, text, "  ") > 0
        text = text.Replace("  ", " ")
    end while
    return text.Trim()
end function
