sub init()
    m.task = m.top.FindNode("parityTask")
    if m.task = invalid
        PraxiLogWrite("[Praxi][Parity571] No se encontró LiveLocalTask")
        m.top.exitApp = true
        return
    end if
    m.task.ObserveField("result", "OnParity571Result")
    m.task.sourceKey = "popular"
    m.task.parityTestMode = true
    m.task.parityReferenceUrl = "https://raw.githubusercontent.com/luisehd/Praxi-Datos/6e0d8448571086ee9850e7a5f2a1305184646e0d/fixtures/python-reference.json"
    m.task.control = "RUN"
end sub

function Parity571Text(value as Dynamic) as String
    if value = invalid then return ""
    if GetInterface(value, "ifString") <> invalid then return value
    if GetInterface(value, "ifInt") <> invalid then return value.ToStr()
    return ""
end function

function Parity571Number(value as Dynamic) as Integer
    if value = invalid then return 0
    return value
end function


function Parity571SerializeJson(value as Dynamic) as String
    return FormatJson(value, &h0001)
end function

function Parity571SerializerSelfTest() as Object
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
    json = Parity571SerializeJson(sample)
    if json = "" then return { ok: false, reason: "formatjson_vacio" }
    return { ok: true, reason: "formatjson_emitido", name: backslashValue, serialized: json }
end function

function Parity571Utf8Info(value as String) as Object
    bytes = CreateObject("roByteArray")
    if bytes = invalid then return { length: -1, sha256: "", base64: "" }
    bytes.FromAsciiString(value)
    digest = CreateObject("roEVPDigest")
    if digest = invalid or digest.Setup("sha256") <> 0
        return { length: bytes.Count(), sha256: "", base64: bytes.ToBase64String() }
    end if
    digestHex = digest.Process(bytes)
    hash = ""
    if digestHex <> invalid then hash = LCase(digestHex)
    if Len(hash) <> 64 then hash = ""
    return { length: bytes.Count(), sha256: LCase(hash), base64: bytes.ToBase64String() }
end function

sub Parity571LogUtf8Marker(label as String, value as String)
    info = Parity571Utf8Info(value)
    PraxiLogWriteParts(["[Praxi][Parity571][", label, "] length=", info.length, " | sha256=", info.sha256, " | base64=", info.base64])
end sub

sub Parity571LogRawJson(label as String, json as String)
    Parity571LogUtf8Marker(label, json)
    PraxiLogWrite(json)
end sub

sub OnParity571Result(event as Object)
    serializerTest = Parity571SerializerSelfTest()
    if serializerTest.ok <> true
        PraxiLogWriteParts(["[Praxi][Parity571][SERIALIZER] ", FormatJson({ ok: false, reason: Parity571Text(serializerTest.reason) })])
        PraxiLogWrite("[Praxi][Parity571][ABORT] {""reason"":""serializador_no_supero_roundtrip""}")
        m.top.exitApp = true
        return
    end if
    Parity571LogUtf8Marker("SERIALIZER_NAME", Parity571Text(serializerTest.name))
    Parity571LogRawJson("SERIALIZER_JSON", Parity571Text(serializerTest.serialized))

    result = event.GetData()
    if result = invalid or result.ok <> true
        reason = "resultado_invalido"
        if result <> invalid then reason = Parity571Text(result.message)
        PraxiLogWrite("[Praxi][Parity571][ABORT] " + reason)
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
                    sourceCodes.Push(Parity571Text(sourceCode))
                end for
            end if
            row = {
                sequence: sequence
                total: total
                id: Parity571Text(channel.id)
                name: Parity571Text(channel.name)
                categoryName: Parity571Text(channel.categoryName)
                candidateSources: sourceCodes
            }
            rows.Push(row)
        end for
    end if

    diagnostics = []
    if result.sourceDiagnostics <> invalid
        for each diagnostic in result.sourceDiagnostics
            diagnostics.Push({
                code: Parity571Text(diagnostic.code)
                downloadStatus: Parity571Text(diagnostic.downloadStatus)
                httpCode: Parity571Number(diagnostic.httpCode)
                m3uValid: diagnostic.m3uValid = true
                sha256: Parity571Text(diagnostic.sha256)
                bytes: Parity571Number(diagnostic.bytes)
                hashMatch: diagnostic.hashMatch = true
                candidates: Parity571Number(diagnostic.candidates)
                excludedPortuguese: Parity571Number(diagnostic.excludedPortuguese)
                excludedOther: Parity571Number(diagnostic.excludedOther)
                accepted: Parity571Number(diagnostic.accepted)
                newChannels: Parity571Number(diagnostic.newChannels)
                alternateUrls: Parity571Number(diagnostic.alternateUrls)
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
        identitySha256: Parity571Text(result.identitySha256)
    }
    json = FormatJson({ summary: summary, sourceDiagnostics: diagnostics, channels: rows })
    writeResult = WriteAsciiFile("tmp:/praxi-parity-reference-571.json", json)
    summary.writeBytes = writeResult
    PraxiLogWriteParts(["[Praxi][Parity571][SUMMARY] ", Parity571SerializeJson(summary)])
    for each diagnostic in diagnostics
        PraxiLogWriteParts(["[Praxi][Parity571][SOURCE] ", Parity571SerializeJson(diagnostic)])
    end for
    for each row in rows
        rowJson = Parity571SerializeJson(row)
        if row.sequence = 179
            Parity571LogUtf8Marker("CHANNEL179_NAME", Parity571Text(row.name))
            Parity571LogRawJson("CHANNEL179_JSON", rowJson)
        else
            PraxiLogWriteParts(["[Praxi][Parity571][CHANNEL] ", rowJson])
        end if
    end for
    PraxiLogWriteParts(["[Praxi][Parity571][CLOSE] ", Parity571SerializeJson({ channelCount: rows.Count(), identitySha256: Parity571Text(result.identitySha256) })])
    m.top.exitApp = true
end sub
