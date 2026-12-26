' Módulo extraído de components/SettingsScreen.brs.
' Comparte el contexto SceneGraph/Task m con el coordinador.

sub ChangeProviderLogCategory(delta as Integer)
    categories = ["TV", "Peliculas", "Series"]
    idx = 0
    for i = 0 to categories.Count() - 1
        if categories[i] = m.logCategory then idx = i : exit for
    end for
    idx = (idx + delta + categories.Count()) mod categories.Count()
    m.logCategory = categories[idx]
    m.logScrollStart = 0
    m.logFollowLatest = true
    HighlightProviderLogControls()
    RefreshProviderLogs()
end sub

sub HighlightProviderLogControls()
    if m.logsTabBgs <> invalid
        selected = 0
        if m.logCategory = "Peliculas" then selected = 1
        if m.logCategory = "Series" then selected = 2
        for i = 0 to m.logsTabBgs.Count() - 1
            m.logsTabBgs[i].color = Tern(i = selected, "0x3E9C93FF", "0x173F42FF")
        end for
    end if
    if m.logsClearBg <> invalid then m.logsClearBg.color = Tern(m.logActionFocus, "0xA94F4FFF", "0x5A3434FF")
end sub

sub ScrollProviderLogs(delta as Integer)
    if m.logEntries = invalid then RefreshProviderLogs()
    count = m.logEntries.Count()
    if count <= 0 then return
    visibleCount = 14
    maxStart = count - visibleCount
    if maxStart < 0 then maxStart = 0
    if m.logFollowLatest then m.logScrollStart = maxStart
    m.logFollowLatest = false
    m.logScrollStart = m.logScrollStart + delta
    if m.logScrollStart < 0 then m.logScrollStart = 0
    if m.logScrollStart >= maxStart
        m.logScrollStart = maxStart
        m.logFollowLatest = true
    end if
    RefreshProviderLogs()
end sub

function ProviderLogCategory(entry as String, storedCategory = "" as String) as String
    if storedCategory <> "" then return storedCategory
    if InStr(1, entry, "][TV]") > 0 then return "TV"
    if InStr(1, entry, "][Peliculas]") > 0 then return "Peliculas"
    if InStr(1, entry, "][Series]") > 0 then return "Series"
    lower = LCase(entry)
    if InStr(1, lower, "tv/audio") > 0 or InStr(1, lower, "[tv]") > 0 or InStr(1, lower, "señal") > 0 or InStr(1, lower, "canal") > 0 then return "TV"
    if InStr(1, lower, "series") > 0 or InStr(1, lower, "episodio") > 0 or InStr(1, lower, "episode") > 0 then return "Series"
    return "Peliculas"
end function

sub RefreshProviderLogs()
    if m.logsContent = invalid then return
    while m.logsContent.GetChildCount() > 0
        m.logsContent.RemoveChild(m.logsContent.GetChild(0))
    end while
    m.logEntries = []
    if m.logCategory = "TV"
        m.logEntries = PraxiReadTvLogEntries()
    else
        reg = CreateObject("roRegistrySection", "PraxiLogs")
        seq = 0
        seqText = reg.Read("seq")
        if seqText <> "" then seq = Val(seqText)
        first = seq - 89
        if first < 1 then first = 1
        for n = first to seq
            slot = (n mod 90).ToStr()
            entry = reg.Read("entry90_" + slot)
            storedCategory = reg.Read("cat90_" + slot)
            if entry <> "" and ProviderLogCategory(entry, storedCategory) = m.logCategory then m.logEntries.Push(entry)
        end for
    end if
    visibleCount = 14
    count = m.logEntries.Count()
    if count = 0
        AddProviderLogRow("Todavía no hay registros de " + m.logCategory + ".", "??", 0)
        if m.logsPosition <> invalid then m.logsPosition.text = "0 / 0"
        if m.logsScrollTrack <> invalid then m.logsScrollTrack.visible = false
        if m.logsScrollThumb <> invalid then m.logsScrollThumb.visible = false
        return
    end if
    maxStart = count - visibleCount
    if maxStart < 0 then maxStart = 0
    if m.logFollowLatest then m.logScrollStart = maxStart
    if m.logScrollStart < 0 then m.logScrollStart = 0
    if m.logScrollStart > maxStart then m.logScrollStart = maxStart
    last = m.logScrollStart + visibleCount - 1
    if last >= count then last = count - 1
    row = 0
    for n = m.logScrollStart to last
        line = SanitizeProviderLog(m.logEntries[n])
        code = ProviderLogDisplayCode(line)
        AddProviderLogRow(line, code, row)
        row = row + 1
    end for
    if m.logsPosition <> invalid then m.logsPosition.text = (m.logScrollStart + 1).ToStr() + "–" + (last + 1).ToStr() + " / " + count.ToStr()
    showBar = (count > visibleCount)
    if m.logsScrollTrack <> invalid then m.logsScrollTrack.visible = showBar
    if m.logsScrollThumb <> invalid
        m.logsScrollThumb.visible = showBar
        if showBar
            trackHeight = 560
            thumbHeight = Int(trackHeight * visibleCount / count)
            if thumbHeight < 48 then thumbHeight = 48
            if thumbHeight > trackHeight then thumbHeight = trackHeight
            scrollRange = trackHeight - thumbHeight
            offset = 0
            if maxStart > 0 then offset = Int(scrollRange * m.logScrollStart / maxStart)
            m.logsScrollThumb.translation = [1740, 390 + offset]
            m.logsScrollThumb.height = thumbHeight
        end if
    end if
end sub

function PraxiReadTvLogEntries() as Object
    out = []
    reg = CreateObject("roRegistrySection", "PraxiTvLogs")
    seq = 0
    seqText = reg.Read("seq")
    if seqText <> "" then seq = Val(seqText)
    first = seq - 199
    if first < 1 then first = 1
    for n = first to seq
        entry = reg.Read("entry_" + (n mod 200).ToStr())
        if entry <> "" then out.Push(entry)
    end for
    return out
end function

sub AddProviderLogRow(line as String, code as String, row as Integer)
    label = m.logsContent.CreateChild("Label")
    label.translation = [0, row * 39]
    label.width = 1580
    label.height = 36
    label.text = line
    label.font = PraxiSettingsLogFont(18)
    label.color = PraxiColorForCode(code)
    label.vertAlign = "center"
    label.ellipsisText = "..."
end sub

function SanitizeProviderLog(line as String) as String
    clean = line
    if Left(clean, 1) = "["
        stampEnd = InStr(1, clean, "]")
        if stampEnd > 0
            stamp = Mid(clean, 2, stampEnd - 2)
            if Len(stamp) >= 19 and Mid(stamp, 5, 1) = "-"
                dayText = Mid(stamp, 9, 2)
                monthText = Mid(stamp, 6, 2)
                clockText = Mid(stamp, 12, 8)
                rest = Mid(clean, stampEnd + 1)
                if Left(rest, 1) = "["
                    areaEnd = InStr(1, rest, "]")
                    if areaEnd > 0 then rest = Mid(rest, areaEnd + 1)
                end if
                clean = dayText + "/" + monthText + " " + clockText + " " + rest.Trim()
            end if
        end if
    end if
    lower = LCase(clean)
    code = ""
    if InStr(1, lower, "lamovie") > 0 then code = "LM"
    if InStr(1, lower, "allcalidad") > 0 then code = "AC"
    if InStr(1, lower, "cinecalidad") > 0 then code = "CC"
    if InStr(1, lower, "seriesmetro") > 0 then code = "SM"
    if InStr(1, lower, "cinehax") > 0 then code = "CH"
    clean = clean.Replace("lamovie", "LM") : clean = clean.Replace("LaMovie", "LM")
    clean = clean.Replace("allcalidad", "AC") : clean = clean.Replace("Allcalidad", "AC")
    clean = clean.Replace("cinecalidad", "CC") : clean = clean.Replace("Cinecalidad", "CC")
    clean = clean.Replace("seriesmetro", "SM") : clean = clean.Replace("Seriesmetro", "SM")
    clean = clean.Replace("cinehax", "CH") : clean = clean.Replace("Cinehax", "CH")
    praxiAt = InStr(1, clean, "[Praxi]")
    if praxiAt > 0
        rest = Mid(clean, praxiAt + 7)
        if Left(rest, 1) = "["
            scopeEnd = InStr(1, rest, "]")
            if scopeEnd > 0 then rest = Mid(rest, scopeEnd + 1)
        end if
        clean = Left(clean, praxiAt - 1) + "[--] [--] " + rest.Trim()
    else
        firstBracket = InStr(1, clean, "[")
        if firstBracket > 0
            codeEnd = InStr(firstBracket, clean, "]")
            if codeEnd > firstBracket
                afterCode = Mid(clean, codeEnd + 1)
                if Left(afterCode.Trim(), 1) <> "["
                    clean = Left(clean, codeEnd) + " [--]" + afterCode
                end if
            else if code <> "" and Mid(clean, 15, 1) <> "["
                clean = Left(clean, 14) + " [" + code + "] [--] " + Mid(clean, 15)
            end if
        else if code <> ""
            clean = Left(clean, 14) + " [" + code + "] [--] " + Mid(clean, 15)
        end if
    end if
    return clean
end function

function ProviderLogDisplayCode(line as String) as String
    startAt = 1
    if Len(line) >= 15 and Mid(line, 3, 1) = "/" then startAt = 15
    codeStart = InStr(startAt, line, "[")
    if codeStart <= 0 then return "??"
    codeEnd = InStr(codeStart, line, "]")
    if codeEnd <= codeStart then return "??"
    return Mid(line, codeStart + 1, codeEnd - codeStart - 1)
end function

sub ConfirmClearProviderLogs()
    if m.logsConfirmDlg <> invalid then return
    dlg = CreateObject("roSGNode", "StandardMessageDialog")
    dlg.title = "Borrar registros"
    dlg.message = ["¿Borrar todos los logs de TV, películas y series? Esta acción no se puede deshacer."]
    dlg.buttons = ["Conservar", "Borrar logs"]
    m.logsConfirmDlg = dlg
    dlg.ObserveField("buttonSelected", "OnLogsClearChoice")
    dlg.ObserveField("wasClosed", "OnLogsClearClosed")
    m.top.GetScene().dialog = dlg
end sub

sub OnLogsClearChoice(event as Object)
    dlg = event.GetRoSGNode()
    if dlg = invalid or m.logsConfirmDlg = invalid or not dlg.isSameNode(m.logsConfirmDlg) then return
    if event.GetData() = 1 then ClearProviderLogs()
    CloseLogsClearDialog(dlg)
end sub

sub OnLogsClearClosed(event as Object)
    dlg = event.GetRoSGNode()
    if dlg = invalid or m.logsConfirmDlg = invalid or not dlg.isSameNode(m.logsConfirmDlg) then return
    CloseLogsClearDialog(dlg)
end sub

sub CloseLogsClearDialog(dlg as Object)
    dlg.UnobserveField("buttonSelected")
    dlg.UnobserveField("wasClosed")
    m.logsConfirmDlg = invalid
    m.top.SetFocus(true)
    HighlightProviderLogControls()
end sub

sub ClearProviderLogs()
    reg = CreateObject("roRegistrySection", "PraxiLogs")
    for i = 0 to 29
        key = "entry" + i.ToStr()
        if reg.Exists(key) then reg.Delete(key)
    end for
    for i = 0 to 89
        key = "entry90_" + i.ToStr()
        if reg.Exists(key) then reg.Delete(key)
        categoryKey = "cat90_" + i.ToStr()
        if reg.Exists(categoryKey) then reg.Delete(categoryKey)
    end for
    for each key in ["seq", "ring90Start"]
        if reg.Exists(key) then reg.Delete(key)
    end for
    tvReg = CreateObject("roRegistrySection", "PraxiTvLogs")
    for i = 0 to 199
        tvKey = "entry_" + i.ToStr()
        if tvReg.Exists(tvKey) then tvReg.Delete(tvKey)
    end for
    if tvReg.Exists("seq") then tvReg.Delete("seq")
    tvReg.Flush()
    if reg.Flush()
        m.logEntries = []
        m.logScrollStart = 0
        m.logFollowLatest = true
        RefreshProviderLogs()
    else
        AddProviderLogRow("No se pudieron borrar los registros.", "!!", 0)
    end if
end sub

function PraxiSettingsLogFont(size as Integer) as Object
    font = CreateObject("roSGNode", "Font")
    font.uri = "font:SystemFontFile"
    font.size = size
    return font
end function
