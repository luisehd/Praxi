sub init()
    m.task = m.top.FindNode("parityTask")
    if m.task = invalid
        PraxiLogWrite("[Praxi][Parity569] No se encontró LiveLocalTask")
        m.top.exitApp = true
        return
    end if
    m.task.ObserveField("result", "OnParity569Result")
    m.task.sourceKey = "popular"
    m.task.parityTestMode = true
    m.task.parityReferenceUrl = "https://raw.githubusercontent.com/luisehd/Praxi-Datos/6e0d8448571086ee9850e7a5f2a1305184646e0d/fixtures/python-reference.json"
    m.task.control = "RUN"
end sub

function Parity569Text(value as Dynamic) as String
    if value = invalid then return ""
    if GetInterface(value, "ifString") <> invalid then return value
    if GetInterface(value, "ifInt") <> invalid then return value.ToStr()
    return ""
end function

function Parity569Number(value as Dynamic) as Integer
    if value = invalid then return 0
    return value
end function


function Parity569SerializeJson(value as Dynamic) as String
    return FormatJson(value, &h0001)
end function

function Parity569SerializerSelfTest() as Object
    backslashValue = "ruta" + Chr(92) + "(test)"
    quotesValue = "Canal " + Chr(34) + "Especial" + Chr(34)
    accentsValue = "México, Español, pingüino, ñ"
    controlsValue = "primero" + Chr(9) + "segundo" + Chr(10) + "tercero" + Chr(13) + "fin"
    sample = {
        backslash: backslashValue
        quotes: quotesValue
        accents: accentsValue
        parentheses: "Canal (LatAm)"
        controls: controlsValue
    }
    json = Parity569SerializeJson(sample)
    parsed = ParseJson(json)
    if parsed = invalid then return { ok: false, reason: "parse_json_invalido" }
    if parsed.backslash <> backslashValue then return { ok: false, reason: "barra_invertida" }
    if parsed.quotes <> quotesValue then return { ok: false, reason: "comillas" }
    if parsed.accents <> accentsValue then return { ok: false, reason: "acentos_utf8" }
    if parsed.parentheses <> "Canal (LatAm)" then return { ok: false, reason: "parentesis" }
    if parsed.controls <> controlsValue then return { ok: false, reason: "caracteres_control" }
    if Instr(1, json, "México") = 0 then return { ok: false, reason: "utf8_no_preservado" }
    return { ok: true, reason: "roundtrip_completo", utf8: true, serialized: json }
end function

sub OnParity569Result(event as Object)
    serializerTest = Parity569SerializerSelfTest()
    if serializerTest.ok <> true
        PraxiLogWriteParts(["[Praxi][Parity569][SERIALIZER] ", FormatJson({ ok: false, reason: Parity569Text(serializerTest.reason) })])
        PraxiLogWrite("[Praxi][Parity569][ABORT] {""reason"":""serializador_no_supero_roundtrip""}")
        m.top.exitApp = true
        return
    end if
    PraxiLogWriteParts(["[Praxi][Parity569][SERIALIZER] ", Parity569Text(serializerTest.serialized)])

    result = event.GetData()
    if result = invalid or result.ok <> true
        reason = "resultado_invalido"
        if result <> invalid then reason = Parity569Text(result.message)
        PraxiLogWrite("[Praxi][Parity569][ABORT] " + reason)
        m.top.exitApp = true
        return
    end if

    rows = []
    if result.channels <> invalid
        total = result.channels.Count()
        sequence = 0
        for each channel in result.channels
            sequence = sequence + 1
            sourceCodes = []
            if channel.candidateSources <> invalid
                for each sourceCode in channel.candidateSources
                    sourceCodes.Push(Parity569Text(sourceCode))
                end for
            end if
            row = {
                sequence: sequence
                total: total
                id: Parity569Text(channel.id)
                name: Parity569Text(channel.name)
                categoryName: Parity569Text(channel.categoryName)
                candidateSources: sourceCodes
            }
            rows.Push(row)
        end for
    end if

    diagnostics = []
    if result.sourceDiagnostics <> invalid
        for each diagnostic in result.sourceDiagnostics
            diagnostics.Push({
                code: Parity569Text(diagnostic.code)
                downloadStatus: Parity569Text(diagnostic.downloadStatus)
                httpCode: Parity569Number(diagnostic.httpCode)
                m3uValid: diagnostic.m3uValid = true
                sha256: Parity569Text(diagnostic.sha256)
                bytes: Parity569Number(diagnostic.bytes)
                hashMatch: diagnostic.hashMatch = true
                candidates: Parity569Number(diagnostic.candidates)
                excludedPortuguese: Parity569Number(diagnostic.excludedPortuguese)
                excludedOther: Parity569Number(diagnostic.excludedOther)
                accepted: Parity569Number(diagnostic.accepted)
                newChannels: Parity569Number(diagnostic.newChannels)
                alternateUrls: Parity569Number(diagnostic.alternateUrls)
            })
        end for
    end if

    summary = {
        ok: true
        successfulSources: result.successfulSources
        failedSources: result.failedSources
        channelCount: rows.Count()
        summaryMetrics: result.summaryMetrics
        metricDefinitions: result.metricDefinitions
        uniqueChannelsBeforeOrdering: result.uniqueChannelsBeforeOrdering
        identitySha256: Parity569Text(result.identitySha256)
    }
    json = FormatJson({ summary: summary, sourceDiagnostics: diagnostics, channels: rows })
    writeResult = WriteAsciiFile("tmp:/praxi-parity-reference-569.json", json)
    summary.writeBytes = writeResult
    PraxiLogWriteParts(["[Praxi][Parity569][SUMMARY] ", Parity569SerializeJson(summary)])
    for each diagnostic in diagnostics
        PraxiLogWriteParts(["[Praxi][Parity569][SOURCE] ", Parity569SerializeJson(diagnostic)])
    end for
    for each row in rows
        rowJson = Parity569SerializeJson(row)
        parsedRow = ParseJson(rowJson)
        if parsedRow = invalid or Parity569Text(parsedRow.id) <> Parity569Text(row.id) or Parity569Text(parsedRow.name) <> Parity569Text(row.name)
            PraxiLogWriteParts(["[Praxi][Parity569][ABORT] ", Parity569SerializeJson({ reason: "channel_json_roundtrip_failed", sequence: row.sequence })])
            m.top.exitApp = true
            return
        end if
        PraxiLogWriteParts(["[Praxi][Parity569][CHANNEL] ", rowJson])
    end for
    PraxiLogWriteParts(["[Praxi][Parity569][CLOSE] ", Parity569SerializeJson({ channelCount: rows.Count(), identitySha256: Parity569Text(result.identitySha256) })])
    m.top.exitApp = true
end sub
