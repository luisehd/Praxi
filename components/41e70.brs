sub init()
    m.info = m.top.FindNode("deviceInfo")
    m.codec = m.top.FindNode("codecStatus")
    m.codec2 = m.top.FindNode("codecStatus2")
    m.avcMark = m.top.FindNode("avcMark")
    m.hevcMark = m.top.FindNode("hevcMark")
    m.status = m.top.FindNode("status")
    m.logsOverlay = m.top.FindNode("logsOverlay")
    m.logsContent = m.top.FindNode("logsContent")
    m.logsScrollTrack = m.top.FindNode("logsScrollTrack")
    m.logsScrollThumb = m.top.FindNode("logsScrollThumb")
    m.logsPosition = m.top.FindNode("logsPosition")
    m.logScrollStart = 0
    m.logFollowLatest = true
    m.showingLogs = false
    m.labels = [m.top.FindNode("opt0"), m.top.FindNode("opt1"), m.top.FindNode("opt2"), m.top.FindNode("opt3"), m.top.FindNode("opt4")]
    m.bgs = [m.top.FindNode("optBg0"), m.top.FindNode("optBg1"), m.top.FindNode("optBg2"), m.top.FindNode("optBg3"), m.top.FindNode("optBg4")]
    m.idx = 0
    m.confirmAction = ""
    m.pinDlg = invalid
    m.pinStage = ""
    m.firstPin = ""
    m.pinResetTimer = invalid
    m.pinResetDlg = invalid
    m.pinResetMessage = ""
    m.top.ObserveField("visible", "OnSettingsShown")
end sub
sub OnSettingsShown(event as Object)
    if event.GetData() <> true then return
    hw = Hardware_Detect()
    name = SafeStr(hw.modelName)
    if name = "" then name = "Roku " + SafeStr(hw.model)
    mode = SafeStr(hw.videoMode)
    if mode = "" then mode = "No determinado"
    m.info.text = "Modelo: " + name + "   ·   Resolución: " + mode
    m.avcMark.text = "H.264 " + Hardware_Mark(hw.avc)
    m.hevcMark.text = "H.265 (HEVC) " + Hardware_Mark(hw.hevc)
    m.avcMark.color = CodecMarkColor(hw.avc)
    m.hevcMark.color = CodecMarkColor(hw.hevc)
    m.codec2.text = ""
    if hw.avc = true and hw.hevc = true
        m.codec.color = "0xA3CFA6FF"
        m.codec.text = "Tu Roku es compatible con H.264 y H.265."
    else if hw.avc = true and hw.hevc = false
        m.codec.color = "0xA3CFA6FF"
        m.codec.text = "Tu Roku es compatible con H.264."
        m.codec2.color = "0xF2A38CFF"
        m.codec2.text = "Compatibilidad H.264 activa. Praxi probará otras fuentes automáticamente."
    else if hw.avc = invalid or hw.hevc = invalid
        m.codec.color = "0xB9D3CEFF"
        m.codec.text = "No se pudo verificar la compatibilidad de video."
    else
        m.codec.color = "0xF2A38CFF"
        m.codec.text = "No se detectó compatibilidad con H.264 ni H.265. Algunos formatos aún podrían funcionar."
    end if
    previewReg = CreateObject("roRegistrySection", "PraxiLive")
    m.previewEnabled = (previewReg.Read("previewEnabled") <> "0")
    m.labels[2].text = "Vistas previas de canales: " + Tern(m.previewEnabled, "Activadas", "Desactivadas")
    m.labels[3].text = Tern(v4a10(), "Cambiar PIN parental", "Crear PIN parental (+18)")
    m.labels[4].text = "Ver Logs de proveedores"
    for i = 0 to 4
        m.labels[i].visible = true
        m.bgs[i].visible = true
    end for
    m.showingLogs = false
    m.logScrollStart = 0
    m.logFollowLatest = true
    m.logsOverlay.visible = false
    if m.idx = 4 then m.idx = 3
    m.status.text = ""
    HighlightSettings()
end sub
function CodecMarkColor(value as Dynamic) as String
    if value = invalid then return "0xB9D3CEFF"
    if value = true then return "0xA3CFA6FF"
    return "0xF2A38CFF"
end function
sub HighlightSettings()
    for i = 0 to 4
        active = (i = m.idx and m.labels[i].visible)
        m.bgs[i].color = Tern(active, "0x3E9C93FF", THEME_SURFACE())
        m.labels[i].color = Tern(active, "0xFFFFFFFF", "0xF8F5EEFF")
    end for
end sub
function onKeyEvent(key as String, press as Boolean) as Boolean
    if not press then return false
    if m.showingLogs
        if key = "back"
            m.showingLogs = false
            m.logsOverlay.visible = false
            m.top.SetFocus(true)
            return true
        else if key = "up"
            ScrollProviderLogs(-1)
            return true
        else if key = "down"
            ScrollProviderLogs(1)
            return true
        else if key = "left"
            ScrollProviderLogs(-13)
            return true
        else if key = "right"
            ScrollProviderLogs(13)
            return true
        end if
        return true
    end if
    if key = "back" then m.top.action = "close" : return true
    if key = "up" and m.idx > 0 then m.idx = m.idx - 1 : HighlightSettings() : return true
    if key = "down"
        maxIdx = Tern(m.labels[4].visible, 4, 3)
        if m.idx < maxIdx then m.idx = m.idx + 1
        HighlightSettings() : return true
    end if
    if key = "OK" then ActivateSetting() : return true
    return false
end function
sub ActivateSetting()
    if m.idx = 0
        m.confirmAction = "history"
        dlg = CreateObject("roSGNode", "StandardMessageDialog")
        dlg.title = "Borrar historial y búsquedas"
        dlg.message = "¿Borrar el historial y las búsquedas guardadas en este Roku? Tus favoritos se conservarán."
        dlg.buttons = ["Conservar", "Borrar historial"]
        m.confirmDlg = dlg
        dlg.ObserveField("buttonSelected", "OnConfirmChoice")
        dlg.ObserveField("wasClosed", "OnConfirmClosed")
        m.top.GetScene().dialog = dlg
    else if m.idx = 1
        m.confirmAction = "favorites"
        dlg = CreateObject("roSGNode", "StandardMessageDialog")
        dlg.title = "Eliminar favoritos"
        dlg.message = "¿Eliminar todos los canales de tu lista de Favoritos?"
        dlg.buttons = ["Cancelar", "Eliminar favoritos"]
        m.confirmDlg = dlg
        dlg.ObserveField("buttonSelected", "OnConfirmChoice")
        dlg.ObserveField("wasClosed", "OnConfirmClosed")
        m.top.GetScene().dialog = dlg
    else if m.idx = 2
        previewReg = CreateObject("roRegistrySection", "PraxiLive")
        nextEnabled = not m.previewEnabled
        previewReg.Write("previewEnabled", Tern(nextEnabled, "1", "0"))
        if previewReg.Flush()
            m.previewEnabled = nextEnabled
            m.labels[2].text = "Vistas previas de canales: " + Tern(m.previewEnabled, "Activadas", "Desactivadas")
            m.status.color = "0xA3CFA6FF"
            m.status.text = Tern(m.previewEnabled, "Las vistas previas se activaron.", "Las vistas previas se desactivaron.")
            m.top.action = Tern(m.previewEnabled, "livePreviewEnabled", "livePreviewDisabled")
        else
            m.status.color = "0xF2A38CFF"
            m.status.text = "No se pudo guardar la preferencia de vistas previas."
        end if
        HighlightSettings()
    else if m.idx = 3 and not v4a10()
        OpenPin("create1", "Crear PIN parental (+18)", "Elige un PIN de 4 dígitos.")
    else if m.idx = 4
        m.showingLogs = true
        m.logFollowLatest = true
        m.logScrollStart = 0
        RefreshProviderLogs()
        m.logsOverlay.visible = true
    else
        OpenPin("current", "Cambiar PIN parental", "Escribe tu PIN actual.")
    end if
end sub
sub OnConfirmChoice(event as Object)
    dlg = event.GetRoSGNode()
    if dlg = invalid or m.confirmDlg = invalid or not dlg.isSameNode(m.confirmDlg) then return
    if event.GetData() = 1
        if m.confirmAction = "favorites"
            ClearLocalFavorites()
        else
            ClearLocalHistory()
        end if
    end if
    CloseConfirm(dlg)
end sub
sub OnConfirmClosed(event as Object)
    dlg = event.GetRoSGNode()
    if dlg = invalid or m.confirmDlg = invalid or not dlg.isSameNode(m.confirmDlg) then return
    CloseConfirm(dlg)
end sub
sub CloseConfirm(dlg as Object)
    dlg.UnobserveField("buttonSelected") : dlg.UnobserveField("wasClosed")
    m.confirmDlg = invalid
    m.confirmAction = ""
    m.top.SetFocus(true)
end sub
sub ClearLocalHistory()
    reg = CreateObject("roRegistrySection", "jglcustoms")
    for each key in ["history", "searchHistory", "lastSearch", "continueWatching", "playbackPositions", "watchProgress"]
        if reg.Exists(key) then reg.Delete(key)
    end for
    if reg.Flush()
        m.status.color = "0xA3CFA6FF"
        m.status.text = "Historial y búsquedas borrados. Tus favoritos siguen intactos."
        m.top.action = "historyCleared"
    else
        m.status.color = "0xF2A38CFF" : m.status.text = "No se pudo borrar el historial."
    end if
end sub
sub ClearLocalFavorites()
    reg = CreateObject("roRegistrySection", "jglcustoms")
    if reg.Exists("favorites") then reg.Delete("favorites")
    if reg.Flush()
        m.status.color = "0xA3CFA6FF"
        m.status.text = "Se eliminaron todos los favoritos."
        m.top.action = "favoritesCleared"
    else
        m.status.color = "0xF2A38CFF" : m.status.text = "No se pudieron eliminar los favoritos."
    end if
end sub
sub OpenPin(stage as String, title as String, message as String)
    wait = v4a13()
    if wait > 0
        m.status.color = "0xF2A38CFF" : m.status.text = "Demasiados intentos. Espera " + wait.ToStr() + " s."
        return
    end if
    dlg = CreateObject("roSGNode", "PinDialog")
    dlg.title = title : dlg.message = message : dlg.buttons = ["Aceptar", "Cancelar"]
    m.pinStage = stage : m.pinDlg = dlg
    dlg.ObserveField("buttonSelected", "OnSettingsPinButton")
    dlg.ObserveField("wasClosed", "OnSettingsPinClosed")
    m.top.GetScene().dialog = dlg
end sub
sub OnSettingsPinButton(event as Object)
    dlg = event.GetRoSGNode()
    if dlg = invalid or m.pinDlg = invalid or not dlg.isSameNode(m.pinDlg) then return
    if event.GetData() <> 0
        CloseSettingsPin(dlg)
        return
    end if
    pin = SafeStr(dlg.pin)
    if Len(pin) <> 4
        SettingsPinScheduleReset(dlg, "El PIN debe tener 4 dígitos.")
        return
    end if
    stage = m.pinStage
    if stage = "current"
        if v4a12(pin)
            v4a15()
            CloseSettingsPin(dlg)
            OpenPin("new1", "Nuevo PIN parental", "Elige un PIN nuevo de 4 dígitos.")
        else
            wait = v4a14()
            m.status.color = "0xF2A38CFF"
            if wait > 0
                msg = "Demasiados intentos. Espera " + wait.ToStr() + " s."
                m.status.text = msg
            else
                msg = "PIN incorrecto. Inténtalo de nuevo."
                m.status.text = msg
            end if
            SettingsPinScheduleReset(dlg, msg)
        end if
        return
    end if
    CloseSettingsPin(dlg)
    if stage = "create1" or stage = "new1"
        m.firstPin = pin
        OpenPin(Tern(stage = "create1", "create2", "new2"), "Confirmar PIN", "Escribe el PIN otra vez.")
    else if stage = "create2" or stage = "new2"
        if pin <> m.firstPin
            m.firstPin = "" : m.status.color = "0xF2A38CFF" : m.status.text = "Los PIN no coinciden. Inténtalo de nuevo."
            OpenPin(Tern(stage = "create2", "create1", "new1"), "Nuevo PIN parental", "Elige un PIN nuevo de 4 dígitos.")
        else if v4a11(pin)
            m.firstPin = "" : v4a15()
            m.status.color = "0xA3CFA6FF" : m.status.text = "PIN parental guardado."
            RefreshParentalOptions()
        else
            m.status.color = "0xF2A38CFF" : m.status.text = "No se pudo guardar el PIN."
        end if
    end if
end sub
sub RefreshParentalOptions()
    configured = v4a10()
    m.labels[3].text = Tern(configured, "Cambiar PIN parental", "Crear PIN parental (+18)")
    m.labels[4].text = "Ver Logs de proveedores"
    m.labels[4].visible = true
    m.bgs[4].visible = true
    HighlightSettings()
end sub
sub OnSettingsPinClosed(event as Object)
    dlg = event.GetRoSGNode()
    if dlg = invalid or m.pinDlg = invalid or not dlg.isSameNode(m.pinDlg) then return
    CloseSettingsPin(dlg)
end sub
sub CloseSettingsPin(dlg as Object)
    if m.pinResetTimer <> invalid then m.pinResetTimer.control = "stop"
    m.pinResetTimer = invalid : m.pinResetDlg = invalid
    dlg.UnobserveField("buttonSelected") : dlg.UnobserveField("wasClosed")
    dlg.close = true : m.pinDlg = invalid : m.top.SetFocus(true)
end sub
sub SettingsPinScheduleReset(dlg as Object, message as String)
    if dlg = invalid or m.pinDlg = invalid or not dlg.isSameNode(m.pinDlg) then return
    if m.pinResetTimer <> invalid then m.pinResetTimer.control = "stop"
    m.pinResetDlg = dlg : m.pinResetMessage = message
    timer = CreateObject("roSGNode", "Timer")
    timer.duration = 0.05 : timer.repeat = false
    timer.ObserveField("fire", "OnSettingsPinResetFire")
    m.pinResetTimer = timer
    timer.control = "start"
end sub
sub OnSettingsPinResetFire(event as Object)
    timer = event.GetRoSGNode()
    if timer <> invalid then timer.UnobserveField("fire")
    m.pinResetTimer = invalid
    dlg = m.pinResetDlg : m.pinResetDlg = invalid
    if dlg = invalid or m.pinDlg = invalid or not dlg.isSameNode(m.pinDlg) then return
    dlg.message = m.pinResetMessage
    dlg.messageColor = "0xF2A38CFF"
    dlg.pin = ""
    dlg.pinPadFocused = true
    if dlg.pinPad <> invalid then dlg.pinPad.SetFocus(true)
end sub

sub ScrollProviderLogs(delta as Integer)
    reg = CreateObject("roRegistrySection", "PraxiLogs")
    seqText = reg.Read("seq")
    seq = 0
    if seqText <> "" then seq = Val(seqText)
    if seq <= 0
        RefreshProviderLogs()
        return
    end if
    ringStartText = reg.Read("ring90Start")
    first = seq - 89
    if ringStartText <> ""
        migratedFirst = Val(ringStartText) - 30
        if migratedFirst > first then first = migratedFirst
    else if seq > 30
        first = seq - 29
    end if
    if first < 1 then first = 1
    maxStart = seq - 13
    if maxStart < first then maxStart = first
    if m.logFollowLatest then m.logScrollStart = maxStart
    m.logFollowLatest = false
    m.logScrollStart = m.logScrollStart + delta
    if m.logScrollStart < first then m.logScrollStart = first
    if m.logScrollStart >= maxStart
        m.logScrollStart = maxStart
        m.logFollowLatest = true
    end if
    RefreshProviderLogs()
end sub

sub RefreshProviderLogs()
    if m.logsContent = invalid then return
    while m.logsContent.GetChildCount() > 0
        m.logsContent.RemoveChild(m.logsContent.GetChild(0))
    end while
    reg = CreateObject("roRegistrySection", "PraxiLogs")
    seqText = reg.Read("seq")
    seq = 0
    if seqText <> "" then seq = Val(seqText)
    visibleCount = 14
    if seq <= 0
        AddProviderLogRow("Todavía no hay registros de proveedores. Abre una película para iniciar una búsqueda.", "??", 0)
        if m.logsPosition <> invalid then m.logsPosition.text = "0 / 0"
        if m.logsScrollTrack <> invalid then m.logsScrollTrack.visible = false
        if m.logsScrollThumb <> invalid then m.logsScrollThumb.visible = false
        return
    end if

    ringStartText = reg.Read("ring90Start")
    first = seq - 89
    if ringStartText <> ""
        migratedFirst = Val(ringStartText) - 30
        if migratedFirst > first then first = migratedFirst
    else if seq > 30
        first = seq - 29
    end if
    if first < 1 then first = 1
    maxStart = seq - visibleCount + 1
    if maxStart < first then maxStart = first
    if m.logFollowLatest then m.logScrollStart = maxStart
    if m.logScrollStart < first then m.logScrollStart = first
    if m.logScrollStart > maxStart then m.logScrollStart = maxStart

    last = m.logScrollStart + visibleCount - 1
    if last > seq then last = seq
    row = 0
    for n = m.logScrollStart to last
        entry = ""
        if ringStartText <> ""
            entry = reg.Read("entry90_" + (n mod 90).ToStr())
        else
            entry = reg.Read("entry" + (n mod 30).ToStr())
        end if
        if entry <> ""
            line = SanitizeProviderLog(entry)
            code = "??"
            if Left(line, 1) = "[" and Len(line) >= 4 then code = Mid(line, 2, 2)
            AddProviderLogRow(line, code, row)
            row = row + 1
        end if
    end for
    if row = 0 then AddProviderLogRow("No hay registros disponibles.", "??", 0)

    if m.logsPosition <> invalid then m.logsPosition.text = m.logScrollStart.ToStr() + "–" + last.ToStr() + " / " + seq.ToStr()
    totalCount = seq - first + 1
    showBar = (totalCount > visibleCount)
    if m.logsScrollTrack <> invalid then m.logsScrollTrack.visible = showBar
    if m.logsScrollThumb <> invalid
        m.logsScrollThumb.visible = showBar
        if showBar
            trackHeight = 590
            thumbHeight = Int(trackHeight * visibleCount / totalCount)
            if thumbHeight < 48 then thumbHeight = 48
            if thumbHeight > trackHeight then thumbHeight = trackHeight
            scrollRange = trackHeight - thumbHeight
            startRange = maxStart - first
            offset = 0
            if startRange > 0 then offset = Int(scrollRange * (m.logScrollStart - first) / startRange)
            m.logsScrollThumb.translation = [1670, 250 + offset]
            m.logsScrollThumb.height = thumbHeight
        end if
    end if
end sub

sub AddProviderLogRow(line as String, code as String, row as Integer)
    label = m.logsContent.CreateChild("Label")
    label.translation = [0, row * 39]
    label.width = 1400
    label.height = 36
    label.text = line
    label.font = "font:MediumSystemFont"
    label.color = PraxiColorForCode(code)
    label.vertAlign = "center"
    label.ellipsisText = "..."
end sub

function SanitizeProviderLog(line as String) as String
    clean = line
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
    if Left(clean, 7) = "[Praxi]"
        rest = Mid(clean, 8)
        if code = "" then code = "??"
        clean = "[" + code + "]" + rest
    else if code <> "" and Left(clean, 1) <> "["
        clean = "[" + code + "] " + clean
    end if
    return clean
end function
