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
    if transfer = invalid or port = invalid then return { ok: false, code: -2, body: "" }
    transfer.SetUrl(url)
    transfer.SetMessagePort(port)
    transfer.SetCertificatesFile("common:/certs/ca-bundle.crt")
    transfer.InitClientCertificates()
    transfer.EnableEncodings(true)
    if not transfer.AsyncGetToString() then return { ok: false, code: -2, body: "" }
    msg = wait(timeoutMs, port)
    if type(msg) <> "roUrlEvent"
        transfer.AsyncCancel()
        return { ok: false, code: -1, body: "" }
    end if
    code = msg.GetResponseCode()
    if code <> 200 then return { ok: false, code: code, body: "" }
    return { ok: true, code: code, body: msg.GetString() }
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
    first = PraxiTimeHttpGet("https://www.cloudflare.com/cdn-cgi/trace", 3500)
    epoch = 0
    source = ""
    if first.ok = true then epoch = PraxiTimeCloudflareEpoch(first.body)
    if epoch > 0 then source = "cloudflare_trace"
    first.body = invalid
    if epoch = 0
        second = PraxiTimeHttpGet("https://timeapi.io/api/time/current/zone?timeZone=America%2FMexico_City", 3500)
        if second.ok = true then epoch = PraxiTimeApiEpoch(second.body)
        if epoch > 0 then source = "timeapi_io"
        second.body = invalid
    end if
    if epoch = 0
        third = PraxiTimeHttpGet("https://worldtimeapi.org/api/timezone/America/Mexico_City", 3500)
        if third.ok = true then epoch = PraxiTimeWorldTimeEpoch(third.body)
        if epoch > 0 then source = "worldtimeapi"
        third.body = invalid
    end if
    if epoch > 0
        m.top.result = { ok: true, epoch: epoch, source: source, cdmx: PraxiTimeCdmxIso(epoch), offset: "-06:00", elapsedMs: started.TotalMilliseconds() }
    else
        m.top.result = { ok: false, reason: "sin_fuente_de_hora_valida", elapsedMs: started.TotalMilliseconds() }
    end if
end sub
