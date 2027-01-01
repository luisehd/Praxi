sub init()
    m.top.functionName = "runPraxiTimeSync"
end sub

function PraxiTimeParseIntegerText(value as String) as Integer
    textValue = value.Trim()
    if textValue = "" then return 0
    parsed = 0
    for digitIndex = 1 to Len(textValue)
        digitText = Mid(textValue, digitIndex, 1)
        digitValue = Instr(1, "0123456789", digitText) - 1
        if digitValue < 0 then return 0
        parsed = parsed * 10 + digitValue
    end for
    return parsed
end function

function PraxiTimeInt(value as Dynamic) as Integer
    if value = invalid then return 0
    valueType = Type(value)
    if valueType = "Integer" or valueType = "roInteger" or valueType = "roInt" then return Int(value)
    if valueType = "LongInteger" or valueType = "roLongInteger" then return Int(value)
    if valueType = "String" or valueType = "roString" then return PraxiTimeParseIntegerText(value)
    return 0
end function

function PraxiTimeEpochReasonable(epoch as Integer) as Boolean
    return epoch >= 1577836800 and epoch <= 2051222400
end function

function PraxiTimeHttpGet(url as String, timeoutMs as Integer) as Object
    transfer = CreateObject("roUrlTransfer")
    port = CreateObject("roMessagePort")
    if transfer = invalid or port = invalid then return { ok: false, code: -2, body: "", headers: invalid, reason: "objetos_http_no_disponibles" }
    transfer.SetUrl(url)
    transfer.SetMessagePort(port)
    transfer.SetCertificatesFile("common:/certs/ca-bundle.crt")
    transfer.InitClientCertificates()
    transfer.EnableEncodings(true)
    if not transfer.AsyncGetToString() then return { ok: false, code: -2, body: "", headers: invalid, reason: "solicitud_no_iniciada" }
    msg = wait(timeoutMs, port)
    if type(msg) <> "roUrlEvent"
        transfer.AsyncCancel()
        return { ok: false, code: -1, body: "", headers: invalid, reason: "tiempo_espera_agotado" }
    end if
    code = msg.GetResponseCode()
    if code < 200 or code >= 300
        return { ok: false, code: code, body: "", headers: invalid, reason: "http_no_2xx" }
    end if
    headers = msg.GetResponseHeaders()
    return { ok: true, code: code, body: msg.GetString(), headers: headers, reason: "" }
end function

function PraxiTimeParseSmallNumber(valueText as String) as Integer
    textValue = valueText.Trim()
    if textValue = "" then return -1
    parsed = 0
    for digitIndex = 1 to Len(textValue)
        digitValue = Instr(1, "0123456789", Mid(textValue, digitIndex, 1)) - 1
        if digitValue < 0 then return -1
        parsed = parsed * 10 + digitValue
    end for
    return parsed
end function

function PraxiTimeMonthNumber(monthText as String) as Integer
    monthName = LCase(monthText)
    months = ["jan", "feb", "mar", "apr", "may", "jun", "jul", "aug", "sep", "oct", "nov", "dec"]
    for monthIndex = 0 to 11
        if monthName = months[monthIndex] then return monthIndex + 1
    end for
    return 0
end function

function PraxiTimeHttpDateEpoch(dateText as String) as Integer
    value = dateText.Trim()
    if Len(value) <> 29 then return 0
    if Mid(value, 4, 2) <> ", " or Right(value, 4) <> " GMT" then return 0
    day = PraxiTimeParseSmallNumber(Mid(value, 6, 2))
    month = PraxiTimeMonthNumber(Mid(value, 9, 3))
    year = PraxiTimeParseSmallNumber(Mid(value, 13, 4))
    hour = PraxiTimeParseSmallNumber(Mid(value, 18, 2))
    minute = PraxiTimeParseSmallNumber(Mid(value, 21, 2))
    second = PraxiTimeParseSmallNumber(Mid(value, 24, 2))
    if year < 2020 or month < 1 or month > 12 or day < 1 or hour < 0 or hour > 23 or minute < 0 or minute > 59 or second < 0 or second > 60 then return 0
    monthDays = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]
    leapYear = (year MOD 4 = 0 and year MOD 100 <> 0) or year MOD 400 = 0
    if leapYear then monthDays[1] = 29
    if day > monthDays[month - 1] then return 0
    epoch = PraxiTimeDaysFromCivil(year, month, day) * 86400 + hour * 3600 + minute * 60 + second
    if PraxiTimeEpochReasonable(epoch) then return epoch
    return 0
end function

function PraxiTimeGoogleDateEpoch(headers as Dynamic) as Integer
    if headers = invalid or type(headers) <> "roAssociativeArray" then return 0
    for each headerName in headers
        if LCase(headerName) = "date"
            return PraxiTimeHttpDateEpoch(headers[headerName])
        end if
    end for
    return 0
end function

function PraxiTimeCloudflareEpoch(body as String) as Integer
    for each rawLine in body.Replace(Chr(13), "").Split(Chr(10))
        line = rawLine.Trim()
        if Left(line, 3) = "ts="
            timestampText = Mid(line, 4).Trim()
            secondsText = timestampText
            fractionPosition = Instr(1, timestampText, ".")
            if fractionPosition > 0
                secondsText = Left(timestampText, fractionPosition - 1)
                fractionText = Mid(timestampText, fractionPosition + 1)
                if fractionText = "" then return 0
                for fractionIndex = 1 to Len(fractionText)
                    if Instr(1, "0123456789", Mid(fractionText, fractionIndex, 1)) = 0 then return 0
                end for
            end if
            epoch = PraxiTimeParseIntegerText(secondsText)
            if PraxiTimeEpochReasonable(epoch) then return epoch
        end if
    end for
    return 0
end function

function PraxiTimeApiEpoch(body as String) as Integer
    data = ParseJson(body)
    if type(data) <> "roAssociativeArray" then return 0
    year = PraxiTimeInt(data.year)
    month = PraxiTimeInt(data.month)
    day = PraxiTimeInt(data.day)
    hour = PraxiTimeInt(data.hour)
    minute = PraxiTimeInt(data.minute)
    second = PraxiTimeInt(data.seconds)
    if year < 2020 or month < 1 or month > 12 or day < 1 or day > 31 or hour < 0 or hour > 23 or minute < 0 or minute > 59 or second < 0 or second > 60 then return 0
    epoch = PraxiTimeDaysFromCivil(year, month, day) * 86400 + hour * 3600 + minute * 60 + second + 21600
    if PraxiTimeEpochReasonable(epoch) then return epoch
    return 0
end function

function PraxiTimeWorldTimeEpoch(body as String) as Integer
    data = ParseJson(body)
    if type(data) <> "roAssociativeArray" then return 0
    epoch = PraxiTimeInt(data.unixtime)
    if PraxiTimeEpochReasonable(epoch) then return epoch
    return 0
end function

sub runPraxiTimeSync()
    started = CreateObject("roTimespan")
    started.Mark()
    primary = PraxiTimeHttpGet("https://www.cloudflare.com/cdn-cgi/trace", 3000)
    epoch = 0
    source = ""
    primaryReason = "solicitud_fallida"
    if primary.ok = true
        epoch = PraxiTimeCloudflareEpoch(primary.body)
        if epoch > 0
            source = "cloudflare_trace"
            primaryReason = "sincronizada"
        else
            primaryReason = "datos_invalidos_o_epoch_no_plausible"
        end if
    else
        primaryReason = primary.reason
        if primaryReason = "" then primaryReason = "http_" + primary.code.ToStr()
    end if
    primary.body = invalid
    fallbackReason = "no_requerido"
    fallbackStatus = "no_intentado"
    if epoch = 0
        fallbackReason = primaryReason
        PraxiLogWrite("[Praxi][Hora] respaldo iniciado | fuente=google_generate_204 | motivo=" + fallbackReason)
        secondary = PraxiTimeHttpGet("https://www.google.com/generate_204", 2500)
        if secondary.ok = true
            epoch = PraxiTimeGoogleDateEpoch(secondary.headers)
            if epoch > 0
                source = "google_date_gmt"
                fallbackStatus = "sincronizada"
            else
                fallbackStatus = "fallida"
                fallbackReason = "encabezado_date_ausente_o_invalido"
            end if
        else
            fallbackStatus = "fallida"
            fallbackReason = secondary.reason
            if fallbackReason = "" then fallbackReason = "http_" + secondary.code.ToStr()
        end if
        secondary.body = invalid
        secondary.headers = invalid
    end if
    if epoch > 0
        m.top.result = { ok: true, epochText: epoch.ToStr(), source: source, offset: "-06:00", elapsedMs: started.TotalMilliseconds(), primaryStatus: primaryReason, fallbackStatus: fallbackStatus, fallbackReason: fallbackReason }
    else
        m.top.result = { ok: false, reason: "sin_fuente_de_hora_valida", elapsedMs: started.TotalMilliseconds(), primaryStatus: primaryReason, fallbackStatus: fallbackStatus, fallbackReason: fallbackReason }
    end if
end sub
