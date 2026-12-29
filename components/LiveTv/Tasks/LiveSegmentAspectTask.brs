sub init()
    m.top.functionName = "LSA_Run"
end sub

sub LSA_Run()
    timer = CreateObject("roTimespan")
    timer.Mark()
    result = {
        ok: false,
        cancelled: false,
        retried: false,
        container: "desconocido",
        codec: "desconocido",
        declaredCodec: m.top.declaredCodec,
        segmentExtension: m.top.segmentExtension,
        segmentType: m.top.segmentType,
        segmentIdentity: m.top.segmentIdentity,
        signature: "--",
        spsFound: false,
        sarPresent: false,
        width: 0,
        height: 0,
        sarWidth: 1,
        sarHeight: 1,
        dar: 0.0,
        httpCode: 0,
        httpFirstCode: 0,
        httpRetryCode: 0,
        bytesRead: 0,
        reason: "sin_iniciar",
        generation: m.top.generation,
        alternativeIndex: m.top.alternativeIndex,
        attempt: m.top.attempt,
        elapsedMs: 0
    }
    url = m.top.segmentUrl
    if url = ""
        result.reason = "sin_seg_url"
        LSA_Finish(result, timer)
        return
    end if
    tmpPath = "tmp:/aspect_" + m.top.generation.ToStr() + "_" + m.top.attempt.ToStr() + ".bin"
    download = LSA_Download(url, tmpPath, timer)
    result.httpCode = download.httpCode
    result.httpFirstCode = download.firstHttpCode
    result.httpRetryCode = download.retryHttpCode
    result.retried = download.retried
    if download.cancelled
        result.cancelled = true
        result.reason = LSA_CancelReason()
        DeleteFile(tmpPath)
        LSA_Finish(result, timer)
        return
    end if
    if not download.ok
        result.reason = download.reason
        DeleteFile(tmpPath)
        LSA_Finish(result, timer)
        return
    end if
    fileSize = 0
    fs = CreateObject("roFileSystem")
    stat = fs.Stat(tmpPath)
    if stat <> invalid
        if stat.size <> invalid
            fileSize = stat.size
        end if
    end if
    limit = 524288
    if download.httpCode = 206
        limit = 262144
    end if
    readLen = fileSize
    if readLen > limit
        readLen = limit
    end if
    if readLen <= 0
        result.reason = "archivo_vacio"
        DeleteFile(tmpPath)
        LSA_Finish(result, timer)
        return
    end if
    ba = CreateObject("roByteArray")
    if not ba.ReadFile(tmpPath, 0, readLen)
        result.reason = "lectura_fallida"
        DeleteFile(tmpPath)
        LSA_Finish(result, timer)
        return
    end if
    DeleteFile(tmpPath)
    result.bytesRead = ba.Count()
    result.signature = LSA_ByteSignature(ba)
    parsed = LSA_ParseSegment(ba)
    result.ok = parsed.ok
    result.cancelled = parsed.cancelled
    result.container = parsed.container
    result.codec = parsed.codec
    result.spsFound = parsed.spsFound
    result.sarPresent = parsed.sarPresent
    result.width = parsed.width
    result.height = parsed.height
    result.sarWidth = parsed.sarWidth
    result.sarHeight = parsed.sarHeight
    result.dar = parsed.dar
    result.reason = parsed.reason
    LSA_Finish(result, timer)
end sub

function LSA_ByteSignature(ba as Object) as String
    digits = "0123456789ABCDEF"
    out = ""
    limit = ba.Count()
    if limit > 12 then limit = 12
    for i = 0 to limit - 1
        value = ba[i]
        out = out + Mid(digits, (value \ 16) + 1, 1) + Mid(digits, (value mod 16) + 1, 1)
    end for
    if out = "" then return "--"
    return out
end function

function LSA_CancelReason() as String
    reason = m.top.cancelReason
    if reason = invalid or reason = "" then reason = "solicitud_externa"
    return "cancelado_por_" + reason
end function

sub LSA_Finish(result as Object, timer as Object)
    result.elapsedMs = timer.TotalMilliseconds()
    m.top.result = result
end sub

function LSA_Download(url as String, tmpPath as String, timer as Object) as Object
    first = LSA_DownloadOnce(url, tmpPath, timer, true)
    first.firstHttpCode = first.httpCode
    first.retryHttpCode = 0
    if first.ok
        return first
    end if
    if first.cancelled
        return first
    end if
    retry = false
    if first.httpCode = 400
        retry = true
    end if
    if first.httpCode = 403
        retry = true
    end if
    if first.httpCode = 416
        retry = true
    end if
    if retry
        if timer.TotalMilliseconds() < 8000
            second = LSA_DownloadOnce(url, tmpPath, timer, false)
            second.firstHttpCode = first.httpCode
            second.retryHttpCode = second.httpCode
            second.retried = true
            return second
        end if
    end if
    return first
end function

function LSA_DownloadOnce(url as String, tmpPath as String, timer as Object, useRange as Boolean) as Object
    out = { ok: false, cancelled: false, httpCode: 0, reason: "descarga_fallida", retried: false }
    if m.top.cancelRequested
        out.cancelled = true
        out.reason = LSA_CancelReason()
        return out
    end if
    port = CreateObject("roMessagePort")
    transfer = CreateObject("roUrlTransfer")
    transfer.SetMessagePort(port)
    transfer.SetUrl(url)
    DeleteFile(tmpPath)
    if LCase(Left(url, 5)) = "https"
        transfer.SetCertificatesFile("common:/certs/ca-bundle.crt")
        transfer.InitClientCertificates()
    end if
    headers = m.top.headers
    if headers <> invalid
        for each key in headers
            value = headers[key]
            if value <> invalid
                transfer.AddHeader(key, value)
            end if
        end for
    end if
    if m.top.userAgent <> ""
        transfer.AddHeader("User-Agent", m.top.userAgent)
    end if
    if useRange
        transfer.AddHeader("Range", "bytes=0-262143")
    end if
    if not transfer.AsyncGetToFile(tmpPath)
        out.reason = "inicio_descarga_fallido"
        return out
    end if
    while true
        if m.top.cancelRequested
            transfer.AsyncCancel()
            out.cancelled = true
            out.reason = LSA_CancelReason()
            return out
        end if
        if timer.TotalMilliseconds() >= 8000
            transfer.AsyncCancel()
            out.reason = "tiempo_de_espera_agotado"
            return out
        end if
        event = wait(100, port)
        if event <> invalid
            if type(event) = "roUrlEvent"
                out.httpCode = event.GetResponseCode()
                if out.httpCode = 200
                    out.ok = true
                    out.reason = "ok"
                else if out.httpCode = 206
                    out.ok = true
                    out.reason = "ok"
                else
                    out.reason = "http_" + out.httpCode.ToStr()
                end if
                return out
            end if
        end if
    end while
    return out
end function

function LSA_ParseSegment(ba as Object) as Object
    out = {
        ok: false,
        cancelled: false,
        container: "desconocido",
        codec: "desconocido",
        spsFound: false,
        sarPresent: false,
        width: 0,
        height: 0,
        sarWidth: 1,
        sarHeight: 1,
        dar: 0.0,
        reason: "sin_parsear"
    }
    count = ba.Count()
    if count >= 8
        boxType = Chr(ba[4]) + Chr(ba[5]) + Chr(ba[6]) + Chr(ba[7])
        if boxType = "ftyp" or boxType = "styp" or boxType = "moof"
            out.container = "fmp4"
            out.reason = "contenedor_no_soportado"
            return out
        end if
    end if
    offset = -1
    if count >= 564
        for i = 0 to 187
            if ba[i] = 71
                if ba[i + 188] = 71
                    if ba[i + 376] = 71
                        offset = i
                        exit for
                    end if
                end if
            end if
        end for
    end if
    if offset < 0
        if count < 564
            out.reason = "segmento_demasiado_corto"
        else
            out.reason = "firma_no_reconocida"
        end if
        return out
    end if
    out.container = "ts"
    packetCount = (count - offset) \ 188
    pmtPid = -1
    videoPid = -1
    streamType = -1
    for p = 0 to packetCount - 1
        if p mod 256 = 0
            if m.top.cancelRequested
                out.cancelled = true
                out.reason = LSA_CancelReason()
                return out
            end if
        end if
        info = LSA_TsPayload(ba, offset + p * 188)
        if info <> invalid
            if info.pid = 0
                if info.unitStart
                    foundPmt = LSA_ParsePat(ba, info.payloadStart, info.payloadEnd)
                    if foundPmt >= 0
                        pmtPid = foundPmt
                    end if
                end if
            else if pmtPid >= 0
                if info.pid = pmtPid
                    if info.unitStart
                        pmtInfo = LSA_ParsePmt(ba, info.payloadStart, info.payloadEnd)
                        if pmtInfo.videoPid >= 0
                            if videoPid < 0
                                videoPid = pmtInfo.videoPid
                                streamType = pmtInfo.streamType
                            else if pmtInfo.streamType = 27
                                if streamType <> 27
                                    videoPid = pmtInfo.videoPid
                                    streamType = pmtInfo.streamType
                                end if
                            end if
                        end if
                    end if
                end if
            end if
        end if
    end for
    if videoPid < 0
        out.reason = "sin_pid_video"
        return out
    end if
    out.codec = LSA_CodecName(streamType)
    if streamType <> 27
        out.reason = "codec_no_soportado"
        return out
    end if
    pes = CreateObject("roByteArray")
    pesStarted = false
    sps = invalid
    for p = 0 to packetCount - 1
        if p mod 256 = 0
            if m.top.cancelRequested
                out.cancelled = true
                out.reason = LSA_CancelReason()
                return out
            end if
        end if
        info = LSA_TsPayload(ba, offset + p * 188)
        if info <> invalid
            if info.pid = videoPid
                payloadStart = info.payloadStart
                payloadEnd = info.payloadEnd
                if info.unitStart
                    if pesStarted
                        sps = LSA_FindSps(pes)
                        if sps <> invalid
                            exit for
                        end if
                    end if
                    pes = CreateObject("roByteArray")
                    pesStarted = true
                    headerOk = false
                    if payloadEnd - payloadStart >= 9
                        if ba[payloadStart] = 0
                            if ba[payloadStart + 1] = 0
                                if ba[payloadStart + 2] = 1
                                    headerOk = true
                                end if
                            end if
                        end if
                    end if
                    if headerOk
                        payloadStart = payloadStart + 9 + ba[payloadStart + 8]
                    else
                        pesStarted = false
                        payloadStart = payloadEnd
                    end if
                end if
                if pesStarted
                    if payloadStart < payloadEnd
                        for i = payloadStart to payloadEnd - 1
                            pes.Push(ba[i])
                        end for
                    end if
                    if pes.Count() > 131072
                        sps = LSA_FindSps(pes)
                        exit for
                    end if
                end if
            end if
        end if
    end for
    if sps = invalid
        if pesStarted
            sps = LSA_FindSps(pes)
        end if
    end if
    if sps = invalid
        out.reason = "sps_no_encontrado"
        return out
    end if
    parsed = LSA_ParseSps(sps)
    out.spsFound = true
    out.ok = parsed.ok
    out.sarPresent = parsed.sarPresent
    out.width = parsed.width
    out.height = parsed.height
    out.sarWidth = parsed.sarWidth
    out.sarHeight = parsed.sarHeight
    out.dar = parsed.dar
    out.reason = parsed.reason
    return out
end function

function LSA_TsPayload(ba as Object, base as Integer) as Object
    if ba[base] <> 71
        return invalid
    end if
    unitStart = ((ba[base + 1] >> 6) AND 1) = 1
    pid = ((ba[base + 1] AND 31) << 8) OR ba[base + 2]
    adaptation = (ba[base + 3] >> 4) AND 3
    if adaptation = 0 or adaptation = 2
        return invalid
    end if
    payloadStart = base + 4
    if adaptation = 3
        payloadStart = payloadStart + 1 + ba[payloadStart]
    end if
    payloadEnd = base + 188
    if payloadStart >= payloadEnd
        return invalid
    end if
    return { pid: pid, payloadStart: payloadStart, payloadEnd: payloadEnd, unitStart: unitStart }
end function

function LSA_ParsePat(ba as Object, payloadStart as Integer, payloadEnd as Integer) as Integer
    if payloadStart >= payloadEnd
        return -1
    end if
    table = payloadStart + 1 + ba[payloadStart]
    if table + 8 > payloadEnd
        return -1
    end if
    if ba[table] <> 0
        return -1
    end if
    sectionLength = ((ba[table + 1] AND 15) << 8) OR ba[table + 2]
    sectionEnd = table + 3 + sectionLength - 4
    if sectionEnd > payloadEnd
        sectionEnd = payloadEnd
    end if
    p = table + 8
    while p + 4 <= sectionEnd
        programNumber = (ba[p] << 8) OR ba[p + 1]
        pid = ((ba[p + 2] AND 31) << 8) OR ba[p + 3]
        if programNumber <> 0
            return pid
        end if
        p = p + 4
    end while
    return -1
end function

function LSA_ParsePmt(ba as Object, payloadStart as Integer, payloadEnd as Integer) as Object
    out = { videoPid: -1, streamType: -1 }
    if payloadStart >= payloadEnd
        return out
    end if
    table = payloadStart + 1 + ba[payloadStart]
    if table + 12 > payloadEnd
        return out
    end if
    if ba[table] <> 2
        return out
    end if
    sectionLength = ((ba[table + 1] AND 15) << 8) OR ba[table + 2]
    sectionEnd = table + 3 + sectionLength - 4
    if sectionEnd > payloadEnd
        sectionEnd = payloadEnd
    end if
    programInfoLength = ((ba[table + 10] AND 15) << 8) OR ba[table + 11]
    p = table + 12 + programInfoLength
    while p + 5 <= sectionEnd
        streamType = ba[p]
        pid = ((ba[p + 1] AND 31) << 8) OR ba[p + 2]
        esInfoLength = ((ba[p + 3] AND 15) << 8) OR ba[p + 4]
        if LSA_IsVideoStreamType(streamType)
            if out.videoPid < 0
                out.videoPid = pid
                out.streamType = streamType
            else if streamType = 27
                if out.streamType <> 27
                    out.videoPid = pid
                    out.streamType = streamType
                end if
            end if
        end if
        p = p + 5 + esInfoLength
    end while
    return out
end function

function LSA_IsVideoStreamType(streamType as Integer) as Boolean
    for each candidate in [2, 16, 27, 36, 66]
        if candidate = streamType
            return true
        end if
    end for
    return false
end function

function LSA_CodecName(streamType as Integer) as String
    if streamType = 27
        return "h264"
    end if
    if streamType = 36
        return "h265"
    end if
    if streamType = 16
        return "mpeg4"
    end if
    if streamType = 2
        return "mpeg2"
    end if
    if streamType = 66
        return "avs"
    end if
    return "desconocido_" + streamType.ToStr()
end function

function LSA_StartCodeLen(data as Object, i as Integer, count as Integer) as Integer
    if i + 2 >= count
        return 0
    end if
    if data[i] <> 0
        return 0
    end if
    if data[i + 1] <> 0
        return 0
    end if
    if data[i + 2] = 1
        return 3
    end if
    if i + 3 >= count
        return 0
    end if
    if data[i + 2] <> 0
        return 0
    end if
    if data[i + 3] <> 1
        return 0
    end if
    return 4
end function

function LSA_FindSps(pes as Object) as Object
    count = pes.Count()
    i = 0
    while i + 3 < count
        startLen = LSA_StartCodeLen(pes, i, count)
        if startLen > 0
            nalStart = i + startLen
            if nalStart < count
                if (pes[nalStart] AND 31) = 7
                    if (pes[nalStart] AND 128) = 0
                        nalEnd = count
                        j = nalStart + 1
                        while j + 3 < count
                            if LSA_StartCodeLen(pes, j, count) > 0
                                nalEnd = j
                                exit while
                            end if
                            j = j + 1
                        end while
                        nal = CreateObject("roByteArray")
                        for k = nalStart to nalEnd - 1
                            nal.Push(pes[k])
                        end for
                        return nal
                    end if
                end if
            end if
        end if
        i = i + 1
    end while
    return invalid
end function

function LSA_BrBit(br as Object) as Integer
    if br.bitPosition >= br.bitCount
        br.failed = true
        return 0
    end if
    byteValue = br.data[br.bitPosition \ 8]
    shift = 7 - (br.bitPosition mod 8)
    br.bitPosition = br.bitPosition + 1
    return (byteValue >> shift) AND 1
end function

function LSA_BrBits(br as Object, n as Integer) as Integer
    if n <= 0
        return 0
    end if
    value = 0
    for i = 1 to n
        value = (value << 1) OR LSA_BrBit(br)
    end for
    return value
end function

function LSA_BrUe(br as Object) as Integer
    zeros = 0
    while true
        bit = LSA_BrBit(br)
        if br.failed
            return 0
        end if
        if bit = 1
            exit while
        end if
        zeros = zeros + 1
        if zeros > 24
            br.failed = true
            return 0
        end if
    end while
    return ((1 << zeros) - 1) + LSA_BrBits(br, zeros)
end function

function LSA_BrSe(br as Object) as Integer
    codeNum = LSA_BrUe(br)
    if codeNum mod 2 = 1
        return (codeNum + 1) \ 2
    end if
    return -(codeNum \ 2)
end function

function LSA_SkipScalingList(br as Object, size as Integer) as Boolean
    lastScale = 8
    nextScale = 8
    for j = 0 to size - 1
        if nextScale <> 0
            delta = LSA_BrSe(br)
            nextScale = (lastScale + delta + 256) mod 256
        end if
        if nextScale <> 0
            lastScale = nextScale
        end if
        if br.failed
            return false
        end if
    end for
    return true
end function

function LSA_ProfileHasChroma(profile as Integer) as Boolean
    for each candidate in [100, 110, 122, 144, 244, 44, 83, 86, 118, 128, 138, 139, 134, 135]
        if candidate = profile
            return true
        end if
    end for
    return false
end function

function LSA_SarFromIdc(idc as Integer) as Object
    widths = [0, 1, 12, 10, 16, 40, 24, 20, 32, 80, 18, 15, 64, 160, 4, 3, 2]
    heights = [0, 1, 11, 11, 11, 33, 11, 11, 11, 33, 11, 11, 33, 99, 3, 2, 1]
    if idc >= 1
        if idc <= 16
            return [widths[idc], heights[idc]]
        end if
    end if
    if idc = 0 then return [1, 1]
    return [0, 0]
end function

function LSA_ParseSps(nal as Object) as Object
    out = { ok: false, width: 0, height: 0, sarWidth: 1, sarHeight: 1, sarPresent: false, dar: 0.0, reason: "sps_invalido" }
    if nal.Count() < 4
        return out
    end if
    rbsp = CreateObject("roByteArray")
    zeros = 0
    for i = 1 to nal.Count() - 1
        b = nal[i]
        skip = false
        if zeros >= 2
            if b = 3
                skip = true
            end if
        end if
        if skip
            zeros = 0
        else
            rbsp.Push(b)
            if b = 0
                zeros = zeros + 1
            else
                zeros = 0
            end if
        end if
    end for
    if rbsp.Count() < 4
        return out
    end if
    br = { data: rbsp, bitPosition: 0, bitCount: rbsp.Count() * 8, failed: false }
    profile = LSA_BrBits(br, 8)
    LSA_BrBits(br, 8)
    LSA_BrBits(br, 8)
    LSA_BrUe(br)
    chroma = 1
    separateColourPlane = 0
    if LSA_ProfileHasChroma(profile)
        chroma = LSA_BrUe(br)
        if chroma > 3
            out.reason = "sps_croma_no_soportado"
            return out
        end if
        if chroma = 3
            separateColourPlane = LSA_BrBit(br)
        end if
        LSA_BrUe(br)
        LSA_BrUe(br)
        LSA_BrBit(br)
        scalingPresent = LSA_BrBit(br)
        if scalingPresent = 1
            listCount = 8
            if chroma = 3
                listCount = 12
            end if
            for i = 0 to listCount - 1
                present = LSA_BrBit(br)
                if present = 1
                    size = 64
                    if i < 6
                        size = 16
                    end if
                    if not LSA_SkipScalingList(br, size)
                        out.reason = "sps_truncado"
                        return out
                    end if
                end if
            end for
        end if
    else if profile <> 66 and profile <> 77 and profile <> 88
        out.reason = "sps_perfil_no_soportado"
        return out
    end if
    LSA_BrUe(br)
    pocType = LSA_BrUe(br)
    if pocType = 0
        LSA_BrUe(br)
    else if pocType = 1
        LSA_BrBit(br)
        LSA_BrSe(br)
        LSA_BrSe(br)
        cycle = LSA_BrUe(br)
        if cycle > 255
            br.failed = true
        else if cycle > 0
            for i = 1 to cycle
                LSA_BrSe(br)
            end for
        end if
    else if pocType <> 2
        out.reason = "sps_poc_invalido"
        return out
    end if
    LSA_BrUe(br)
    LSA_BrBit(br)
    picWidthMbs = LSA_BrUe(br)
    picHeightMap = LSA_BrUe(br)
    frameMbsOnly = LSA_BrBit(br)
    if frameMbsOnly = 0
        LSA_BrBit(br)
    end if
    LSA_BrBit(br)
    cropLeft = 0
    cropRight = 0
    cropTop = 0
    cropBottom = 0
    if LSA_BrBit(br) = 1
        cropLeft = LSA_BrUe(br)
        cropRight = LSA_BrUe(br)
        cropTop = LSA_BrUe(br)
        cropBottom = LSA_BrUe(br)
    end if
    sarWidth = 1
    sarHeight = 1
    sarPresent = false
    if LSA_BrBit(br) = 1
        if LSA_BrBit(br) = 1
            idc = LSA_BrBits(br, 8)
            if idc = 255
                sarWidth = LSA_BrBits(br, 16)
                sarHeight = LSA_BrBits(br, 16)
                sarPresent = (sarWidth > 0 and sarHeight > 0)
            else
                sar = LSA_SarFromIdc(idc)
                sarWidth = sar[0]
                sarHeight = sar[1]
                sarPresent = (idc >= 1 and idc <= 16)
            end if
        end if
    end if
    if br.failed
        out.reason = "sps_truncado"
        return out
    end if
    if sarWidth <= 0 or sarHeight <= 0
        out.reason = "sps_sar_no_soportado"
        return out
    end if
    cropUnitX = 0
    cropUnitY = 0
    if chroma = 0
        cropUnitX = 1
        cropUnitY = 2 - frameMbsOnly
    else if separateColourPlane = 1
        cropUnitX = 1
        cropUnitY = 2 - frameMbsOnly
    else if chroma = 1
        cropUnitX = 2
        cropUnitY = 2 * (2 - frameMbsOnly)
    else if chroma = 2
        cropUnitX = 2
        cropUnitY = 2 - frameMbsOnly
    else if chroma = 3
        cropUnitX = 1
        cropUnitY = 2 - frameMbsOnly
    else
        out.reason = "sps_croma_invalido"
        return out
    end if
    width = (picWidthMbs + 1) * 16 - (cropLeft + cropRight) * cropUnitX
    height = (2 - frameMbsOnly) * (picHeightMap + 1) * 16 - (cropTop + cropBottom) * cropUnitY
    if width < 16 or width > 7680
        out.reason = "dimensiones_invalidas"
        return out
    end if
    if height < 16 or height > 4320
        out.reason = "dimensiones_invalidas"
        return out
    end if
    dar = 0.0
    if sarPresent
        dar = (width * sarWidth) / (height * sarHeight)
        if dar < 0.2 or dar > 5.0
            out.reason = "dimensiones_invalidas"
            return out
        end if
    end if
    out.ok = true
    out.width = width
    out.height = height
    out.sarWidth = sarWidth
    out.sarHeight = sarHeight
    out.sarPresent = sarPresent
    out.dar = dar
    out.reason = "ok"
    if not sarPresent then out.reason = "sps_sin_sar_explicito"
    return out
end function
