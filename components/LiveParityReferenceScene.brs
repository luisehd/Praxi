sub init()
    m.task = m.top.FindNode("parityTask")
    if m.task = invalid
        PraxiLogWrite("[Praxi][Parity570] No se encontró LiveLocalTask")
        m.top.exitApp = true
        return
    end if
    m.task.ObserveField("result", "OnParity570Result")
    m.task.sourceKey = "popular"
    m.task.parityTestMode = true
    m.task.parityReferenceUrl = "https://raw.githubusercontent.com/luisehd/Praxi-Datos/6e0d8448571086ee9850e7a5f2a1305184646e0d/fixtures/python-reference.json"
    m.task.control = "RUN"
end sub

function Parity570Text(value as Dynamic) as String
    if value = invalid then return ""
    if GetInterface(value, "ifString") <> invalid then return value
    if GetInterface(value, "ifInt") <> invalid then return value.ToStr()
    return ""
end function

function Parity570Number(value as Dynamic) as Integer
    if value = invalid then return 0
    return value
end function


function Parity570SerializeJson(value as Dynamic) as String
    return FormatJson(value, &h0001)
end function

function Parity570SerializerSelfTest() as Object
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
    json = Parity570SerializeJson(sample)
    if json = "" then return { ok: false, reason: "formatjson_vacio" }
    return { ok: true, reason: "formatjson_emitido", name: backslashValue, serialized: json }
end function

function Parity570Utf8Info(value as String) as Object
    bytes = CreateObject("roByteArray")
    if bytes = invalid then return { length: -1, sha256: "", base64: "" }
    bytes.FromAsciiString(value)
    digest = CreateObject("roEVPDigest")
    if digest = invalid or digest.Setup("sha256") <> 0
        return { length: bytes.Count(), sha256: "", base64: bytes.ToBase64String() }
    end if
    digestBytes = digest.Process(bytes)
    hash = ""
    if digestBytes <> invalid
        for byteIndex = 0 to digestBytes.Count() - 1
            hash = hash + Right("0" + StrI(digestBytes[byteIndex], 16), 2)
        end for
    end if
    if Len(hash) <> 64 then hash = ""
    return { length: bytes.Count(), sha256: LCase(hash), base64: bytes.ToBase64String() }
end function

sub Parity570LogUtf8Marker(label as String, value as String)
    info = Parity570Utf8Info(value)
    PraxiLogWriteParts(["[Praxi][Parity570][", label, "] length=", info.length, " | sha256=", info.sha256, " | base64=", info.base64])
end sub

sub Parity570LogRawJson(label as String, json as String)
    Parity570LogUtf8Marker(label, json)
    PraxiLogWrite(json)
end sub

sub OnParity570Result(event as Object)
    serializerTest = Parity570SerializerSelfTest()
    if serializerTest.ok <> true
        PraxiLogWriteParts(["[Praxi][Parity570][SERIALIZER] ", FormatJson({ ok: false, reason: Parity570Text(serializerTest.reason) })])
        PraxiLogWrite("[Praxi][Parity570][ABORT] {""reason"":""serializador_no_supero_roundtrip""}")
        m.top.exitApp = true
        return
    end if
    Parity570LogUtf8Marker("SERIALIZER_NAME", Parity570Text(serializerTest.name))
    Parity570LogRawJson("SERIALIZER_JSON", Parity570Text(serializerTest.serialized))

    result = event.GetData()
    if result = invalid or result.ok <> true
        reason = "resultado_invalido"
        if result <> invalid then reason = Parity570Text(result.message)
        PraxiLogWrite("[Praxi][Parity570][ABORT] " + reason)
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
                    sourceCodes.Push(Parity570Text(sourceCode))
                end for
            end if
            row = {
                sequence: sequence
                total: total
                id: Parity570Text(channel.id)
                name: Parity570Text(channel.name)
                categoryName: Parity570Text(channel.categoryName)
                candidateSources: sourceCodes
            }
            rows.Push(row)
        end for
    end if

    diagnostics = []
    if result.sourceDiagnostics <> invalid
        for each diagnostic in result.sourceDiagnostics
            diagnostics.Push({
                code: Parity570Text(diagnostic.code)
                downloadStatus: Parity570Text(diagnostic.downloadStatus)
                httpCode: Parity570Number(diagnostic.httpCode)
                m3uValid: diagnostic.m3uValid = true
                sha256: Parity570Text(diagnostic.sha256)
                bytes: Parity570Number(diagnostic.bytes)
                hashMatch: diagnostic.hashMatch = true
                candidates: Parity570Number(diagnostic.candidates)
                excludedPortuguese: Parity570Number(diagnostic.excludedPortuguese)
                excludedOther: Parity570Number(diagnostic.excludedOther)
                accepted: Parity570Number(diagnostic.accepted)
                newChannels: Parity570Number(diagnostic.newChannels)
                alternateUrls: Parity570Number(diagnostic.alternateUrls)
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
        identitySha256: Parity570Text(result.identitySha256)
    }
    json = FormatJson({ summary: summary, sourceDiagnostics: diagnostics, channels: rows })
    writeResult = WriteAsciiFile("tmp:/praxi-parity-reference-569.json", json)
    summary.writeBytes = writeResult
    PraxiLogWriteParts(["[Praxi][Parity570][SUMMARY] ", Parity570SerializeJson(summary)])
    for each diagnostic in diagnostics
        PraxiLogWriteParts(["[Praxi][Parity570][SOURCE] ", Parity570SerializeJson(diagnostic)])
    end for
    for each row in rows
        rowJson = Parity570SerializeJson(row)
        if row.sequence = 179
            Parity570LogUtf8Marker("CHANNEL179_NAME", Parity570Text(row.name))
            Parity570LogRawJson("CHANNEL179_JSON", rowJson)
        else
            PraxiLogWriteParts(["[Praxi][Parity570][CHANNEL] ", rowJson])
        end if
    end for
    PraxiLogWriteParts(["[Praxi][Parity570][CLOSE] ", Parity570SerializeJson({ channelCount: rows.Count(), identitySha256: Parity570Text(result.identitySha256) })])
    m.top.exitApp = true
end sub
