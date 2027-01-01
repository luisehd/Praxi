sub init()
    m.task = m.top.FindNode("parityTask")
    if m.task = invalid
        PraxiLogWrite("[Praxi][Parity568] No se encontró LiveLocalTask")
        m.top.exitApp = true
        return
    end if
    m.task.ObserveField("result", "OnParity568Result")
    m.task.sourceKey = "popular"
    m.task.parityTestMode = true
    m.task.parityReferenceUrl = "https://raw.githubusercontent.com/luisehd/Praxi-Datos/6e0d8448571086ee9850e7a5f2a1305184646e0d/fixtures/python-reference.json"
    m.task.control = "RUN"
end sub

function Parity568Text(value as Dynamic) as String
    if value = invalid then return ""
    if GetInterface(value, "ifString") <> invalid then return value
    if GetInterface(value, "ifInt") <> invalid then return value.ToStr()
    return ""
end function

function Parity568Number(value as Dynamic) as Integer
    if value = invalid then return 0
    return value
end function

sub OnParity568Result(event as Object)
    result = event.GetData()
    if result = invalid or result.ok <> true
        reason = "resultado_invalido"
        if result <> invalid then reason = Parity568Text(result.message)
        PraxiLogWrite("[Praxi][Parity568][ABORT] " + reason)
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
                    sourceCodes.Push(Parity568Text(sourceCode))
                end for
            end if
            row = {
                sequence: sequence
                total: total
                id: Parity568Text(channel.id)
                name: Parity568Text(channel.name)
                categoryName: Parity568Text(channel.categoryName)
                candidateSources: sourceCodes
            }
            rows.Push(row)
        end for
    end if

    diagnostics = []
    if result.sourceDiagnostics <> invalid
        for each diagnostic in result.sourceDiagnostics
            diagnostics.Push({
                code: Parity568Text(diagnostic.code)
                downloadStatus: Parity568Text(diagnostic.downloadStatus)
                httpCode: Parity568Number(diagnostic.httpCode)
                m3uValid: diagnostic.m3uValid = true
                sha256: Parity568Text(diagnostic.sha256)
                bytes: Parity568Number(diagnostic.bytes)
                hashMatch: diagnostic.hashMatch = true
                candidates: Parity568Number(diagnostic.candidates)
                excludedPortuguese: Parity568Number(diagnostic.excludedPortuguese)
                excludedOther: Parity568Number(diagnostic.excludedOther)
                accepted: Parity568Number(diagnostic.accepted)
                newChannels: Parity568Number(diagnostic.newChannels)
                alternateUrls: Parity568Number(diagnostic.alternateUrls)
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
        identitySha256: Parity568Text(result.identitySha256)
    }
    json = FormatJson({ summary: summary, sourceDiagnostics: diagnostics, channels: rows })
    writeResult = WriteAsciiFile("tmp:/praxi-parity-reference-568.json", json)
    summary.writeBytes = writeResult
    PraxiLogWriteParts(["[Praxi][Parity568][SUMMARY] ", FormatJson(summary)])
    for each diagnostic in diagnostics
        PraxiLogWriteParts(["[Praxi][Parity568][SOURCE] ", FormatJson(diagnostic)])
    end for
    for each row in rows
        PraxiLogWriteParts(["[Praxi][Parity568][CHANNEL] ", FormatJson(row)])
    end for
    PraxiLogWriteParts(["[Praxi][Parity568][CLOSE] ", FormatJson({ channelCount: rows.Count(), identitySha256: Parity568Text(result.identitySha256) })])
    m.top.exitApp = true
end sub
