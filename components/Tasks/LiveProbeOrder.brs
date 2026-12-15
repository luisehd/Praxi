' Orden de las listas fijas de TV en vivo: banda de latencia, español declarado, altura declarada y orden de cola.
' Lo usan 17c82.brs para ordenar cada lote, la caché de sesión y las alternativas de reproducción.
' Las bandas de latencia usan los mismos umbrales que LiveChannelProbeTask.brs: 800 y 2000 ms.

function LiveBandFromMs(elapsedMs as Float) as Integer
    if elapsedMs < 800 then return 0
    if elapsedMs < 2000 then return 1
    return 2
end function

function LiveQualityRankOf(quality as String) as Integer
    q = LCase(quality)
    if q = "hd" then return 0
    if q = "sd" then return 1
    return 2
end function

' Banda de latencia de una alternativa de la caché; 3 si no se midió.
function LiveBandOfIndex(cache as Object, index as Integer) as Integer
    key = index.ToStr()
    if cache.elapsedByIndex = invalid or not cache.elapsedByIndex.DoesExist(key) then return 3
    return LiveBandFromMs(cache.elapsedByIndex[key])
end function

' Altura declarada de una alternativa de la caché; 0 si no la declara.
function LiveHeightOfIndex(cache as Object, index as Integer) as Integer
    key = index.ToStr()
    if cache.heightByIndex = invalid or not cache.heightByIndex.DoesExist(key) then return 0
    return cache.heightByIndex[key]
end function

' Campos de orden de una alternativa de la caché de sondeo.
function LiveProbeItemFromCache(cache as Object, index as Integer) as Object
    spanish = false
    if cache.originalSpanish <> invalid and index >= 0 and index < cache.originalSpanish.Count() then spanish = (cache.originalSpanish[index] = true)
    quality = 2
    if cache.originalQualities <> invalid and index >= 0 and index < cache.originalQualities.Count() then quality = LiveQualityRankOf(SafeStr(cache.originalQualities[index]))
    return { index: index, seq: index, band: LiveBandOfIndex(cache, index), spanish: spanish, height: LiveHeightOfIndex(cache, index), quality: quality }
end function

' Fija banda, español, altura y calidad de un canal según su mejor alternativa válida.
sub LiveProbeSetChannelRank(channel as Object, cache as Object)
    channel.probeBand = 3
    channel.probeSpanish = false
    channel.probeHeight = 0
    channel.probeQuality = 2
    if cache = invalid or cache.show <> true then return
    if cache.orderedIndexes = invalid or cache.orderedIndexes.Count() = 0 then return
    best = LiveProbeItemFromCache(cache, cache.orderedIndexes[0])
    channel.probeBand = best.band
    channel.probeSpanish = best.spanish
    channel.probeHeight = best.height
    channel.probeQuality = best.quality
end sub

' Elemento de lote para ordenar. Los canales sin medición quedan al final, en orden de cola.
function LiveBatchItem(channel as Object, seq as Integer) as Object
    band = 3
    if channel.probeBand <> invalid then band = channel.probeBand
    height = 0
    if channel.probeHeight <> invalid then height = channel.probeHeight
    quality = 2
    if channel.probeQuality <> invalid then quality = channel.probeQuality
    return { channel: channel, seq: seq, band: band, spanish: (channel.probeSpanish = true), height: height, quality: quality }
end function

' Orden de un lote: banda de latencia, español declarado, altura, calidad y orden de cola.
function LiveRankBetter(a as Object, b as Object) as Boolean
    if a.band <> b.band then return a.band < b.band
    if a.spanish <> b.spanish then return a.spanish = true
    if a.height <> b.height then return a.height > b.height
    if a.quality <> b.quality then return a.quality < b.quality
    return a.seq < b.seq
end function

function LiveRankSort(items as Object) as Object
    for i = 0 to items.Count() - 2
        for j = i + 1 to items.Count() - 1
            if LiveRankBetter(items[j], items[i])
                swap = items[i]
                items[i] = items[j]
                items[j] = swap
            end if
        end for
    end for
    return items
end function

' Términos de país y de nombre que marcan español probable (prefiltro sin red). Solo palabras completas.
' Se excluyen abreviaturas que son palabras comunes: PAR, PAN, DOM, CHI, DO y NI. «Latino» solo cuenta junto a MX.
function LiveSpanishNameTerms() as Object
    return ["MEXICO", "MEX", "MX", "ESP", "ES", "ARGENTINA", "ARG", "AR", "BOLIVIA", "BOL", "BO", "CHILE", "CL", "COLOMBIA", "COL", "CO", "COSTA RICA", "CRC", "CR", "CUBA", "CUB", "CU", "REPUBLICA DOMINICANA", "ECUADOR", "ECU", "EC", "EL SALVADOR", "SLV", "SV", "ESPANA", "GUATEMALA", "GUA", "GT", "GUINEA ECUATORIAL", "GQ", "HONDURAS", "HON", "HN", "NICARAGUA", "PANAMA", "PARAGUAY", "PY", "PERU", "PER", "PE", "PUERTO RICO", "PRI", "PR", "URUGUAY", "URU", "UY", "VENEZUELA", "VEN", "VE"]
end function

' Español probable de un canal: idioma declarado (spanishTag) o marca de país en el nombre.
function LiveSpanishFirst(channel as Object) as Boolean
    if channel.spanishTag = true then return true
    return PraxiLiveNameHasWord(SafeStr(channel.name), LiveSpanishNameTerms())
end function

' Cola de comprobación de listas fijas: primero el español probable y después el resto. Cada grupo conserva su orden.
function LiveSpanishFirstQueue(queue as Object) as Object
    first = []
    rest = []
    for each ch in queue
        if LiveSpanishFirst(ch) then first.Push(ch) else rest.Push(ch)
    end for
    for each ch in rest
        first.Push(ch)
    end for
    return first
end function

' Alternativas de un canal al reproducir: banda, español, rendimiento aprendido de la sesión, altura, calidad y orden de cola.
' El rendimiento aprendido solo cuenta si ambas alternativas lo tienen (learned >= 0).
function LiveAltBetter(a as Object, b as Object) as Boolean
    if a.band <> b.band then return a.band < b.band
    if a.spanish <> b.spanish then return a.spanish = true
    if a.learned >= 0 and b.learned >= 0 and a.learned <> b.learned then return a.learned > b.learned
    if a.height <> b.height then return a.height > b.height
    if a.quality <> b.quality then return a.quality < b.quality
    return a.seq < b.seq
end function

function LiveAltSort(items as Object) as Object
    for i = 0 to items.Count() - 2
        for j = i + 1 to items.Count() - 1
            if LiveAltBetter(items[j], items[i])
                swap = items[i]
                items[i] = items[j]
                items[j] = swap
            end if
        end for
    end for
    return items
end function
