' Orden de alternativas de TV: diez niveles explícitos, disponibilidad y desempates.
' Lo usan 17c82.brs para la caché de sesión y las alternativas de reproducción.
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

' Tiempo exacto medido del sondeo; -1 si la alternativa no respondió o no se midió.
function LiveElapsedOfIndex(cache as Object, index as Integer) as Float
    key = index.ToStr()
    if cache.elapsedByIndex = invalid or not cache.elapsedByIndex.DoesExist(key) then return -1.0
    return cache.elapsedByIndex[key]
end function

' Altura declarada de una alternativa de la caché; 0 si no la declara.
function LiveHeightOfIndex(cache as Object, index as Integer) as Integer
    key = index.ToStr()
    if cache.heightByIndex = invalid or not cache.heightByIndex.DoesExist(key) then return 0
    return cache.heightByIndex[key]
end function

' Prioriza una alternativa con alguna variante no cuadrada; 1 significa aspecto no declarado.
function LiveAspectRankOfIndex(cache as Object, index as Integer) as Integer
    key = index.ToStr()
    if cache.aspectRankByIndex = invalid or not cache.aspectRankByIndex.DoesExist(key) then return 1
    rank = cache.aspectRankByIndex[key]
    if rank = invalid then return 1
    return rank
end function

' Campos de orden de una alternativa de la caché de sondeo.
function LiveProbeItemFromCache(cache as Object, index as Integer) as Object
    spanish = false
    if cache.originalSpanish <> invalid and index >= 0 and index < cache.originalSpanish.Count() then spanish = (cache.originalSpanish[index] = true)
    quality = 2
    if cache.originalQualities <> invalid and index >= 0 and index < cache.originalQualities.Count() then quality = LiveQualityRankOf(SafeStr(cache.originalQualities[index]))
    bestElapsed = -1.0
    bestHeight = 0
    if cache.successfulIndexes <> invalid
        for each candidateIndex in cache.successfulIndexes
            candidateElapsed = LiveElapsedOfIndex(cache, candidateIndex)
            if candidateElapsed >= 0 and (bestElapsed < 0 or candidateElapsed < bestElapsed) then bestElapsed = candidateElapsed
            candidateHeight = LiveHeightOfIndex(cache, candidateIndex)
            if candidateHeight > bestHeight then bestHeight = candidateHeight
        end for
    end if
    source = "--"
    if cache.originalSources <> invalid and index >= 0 and index < cache.originalSources.Count() then source = SafeStr(cache.originalSources[index])
    elapsed = LiveElapsedOfIndex(cache, index)
    height = LiveHeightOfIndex(cache, index)
    aspectRank = LiveAspectRankOfIndex(cache, index)
    priority = LiveAlternativePriorityTier(spanish, source, elapsed, height, bestElapsed, bestHeight)
    return { index: index, seq: index, band: LiveBandOfIndex(cache, index), elapsed: elapsed, spanish: spanish, height: height, aspectRank: aspectRank, quality: quality, priority: priority }
end function

' Fija banda, español, altura y calidad de un canal según su mejor alternativa válida.
sub LiveProbeSetChannelRank(channel as Object, cache as Object)
    LiveChannelRuntimeSet(channel, "probeBand", 3)
    LiveChannelRuntimeSet(channel, "probeElapsed", -1.0)
    LiveChannelRuntimeSet(channel, "probeSpanish", false)
    LiveChannelRuntimeSet(channel, "probeHeight", 0)
    LiveChannelRuntimeSet(channel, "probeQuality", 2)
    LiveChannelRuntimeSet(channel, "probeAspectRank", 1)
    if cache = invalid or cache.show <> true then return
    if cache.orderedIndexes = invalid or cache.orderedIndexes.Count() = 0 then return
    best = LiveProbeItemFromCache(cache, cache.orderedIndexes[0])
    LiveChannelRuntimeSet(channel, "probeBand", best.band)
    LiveChannelRuntimeSet(channel, "probeElapsed", best.elapsed)
    LiveChannelRuntimeSet(channel, "probeSpanish", best.spanish)
    LiveChannelRuntimeSet(channel, "probeHeight", best.height)
    LiveChannelRuntimeSet(channel, "probeQuality", best.quality)
    LiveChannelRuntimeSet(channel, "probeAspectRank", best.aspectRank)
end sub

' Elemento de lote: métricas por overlay y defaults equivalentes a campo ausente.
function LiveBatchItem(channel as Object, seq as Integer) as Object
    band = LiveChannelRuntimeGet(channel, "probeBand", 3)
    height = LiveChannelRuntimeGet(channel, "probeHeight", 0)
    quality = LiveChannelRuntimeGet(channel, "probeQuality", 2)
    elapsed = LiveChannelRuntimeGet(channel, "probeElapsed", -1.0)
    spanish = (LiveChannelRuntimeGet(channel, "probeSpanish", false) = true)
    return { channel: channel, seq: seq, band: band, elapsed: elapsed, spanish: spanish, height: height, quality: quality }
end function

function LiveBatchBetter(a as Object, b as Object) as Boolean
    if a.band <> b.band then return a.band < b.band
    if a.spanish <> b.spanish then return a.spanish = true
    if a.elapsed >= 0 and b.elapsed < 0 then return true
    if a.elapsed < 0 and b.elapsed >= 0 then return false
    if a.elapsed >= 0 and b.elapsed >= 0 and a.elapsed <> b.elapsed then return a.elapsed < b.elapsed
    if a.height <> b.height then return a.height > b.height
    if a.quality <> b.quality then return a.quality < b.quality
    return a.seq < b.seq
end function

function LiveBatchSort(items as Object) as Object
    if items = invalid then return []
    for i = 0 to items.Count() - 2
        for j = i + 1 to items.Count() - 1
            if LiveBatchBetter(items[j], items[i])
                swap = items[i]
                items[i] = items[j]
                items[j] = swap
            end if
        end for
    end for
    return items
end function

' Orden tras reintento: jerarquía explícita, métricas exactas, calidad y orden de cola.
function LiveAlternativePriorityTier(spanish as Boolean, source as String, elapsed as Float, height as Integer, bestElapsed as Float, bestHeight as Integer) as Integer
    bestLatency = (bestElapsed >= 0 and elapsed >= 0 and elapsed = bestElapsed)
    bestResolution = (bestHeight > 0 and height > 0 and height = bestHeight)
    if spanish and bestLatency and bestResolution then return 1
    if spanish and bestLatency then return 2
    if spanish and bestResolution then return 3
    if spanish then return 4
    if source = "S2" then return 5
    if source = "S4" then return 6
    if bestLatency and bestResolution then return 7
    if bestLatency then return 8
    if bestResolution then return 9
    return 10
end function

function LiveRankBetter(a as Object, b as Object) as Boolean
    if a.priority <> b.priority then return a.priority < b.priority
    if a.aspectRank <> b.aspectRank then return a.aspectRank < b.aspectRank
    if a.elapsed >= 0 and b.elapsed < 0 then return true
    if a.elapsed < 0 and b.elapsed >= 0 then return false
    if a.elapsed >= 0 and b.elapsed >= 0 and a.elapsed <> b.elapsed then return a.elapsed < b.elapsed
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

' Reproducción: prioridad explícita, métricas exactas y calidad; el aprendizaje solo desempata al final.
function LiveAltBetter(a as Object, b as Object) as Boolean
    if a.available <> b.available then return a.available = true
    if a.priority <> b.priority then return a.priority < b.priority
    if a.aspectRank <> b.aspectRank then return a.aspectRank < b.aspectRank
    if a.elapsed >= 0 and b.elapsed < 0 then return true
    if a.elapsed < 0 and b.elapsed >= 0 then return false
    if a.elapsed >= 0 and b.elapsed >= 0 and a.elapsed <> b.elapsed then return a.elapsed < b.elapsed
    if a.height <> b.height then return a.height > b.height
    if a.quality <> b.quality then return a.quality < b.quality
    if a.learned >= 0 and b.learned >= 0 and a.learned <> b.learned then return a.learned > b.learned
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
