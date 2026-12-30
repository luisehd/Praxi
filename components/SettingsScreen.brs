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
    m.logsTabBgs = [m.top.FindNode("logsTabTvBg"), m.top.FindNode("logsTabMoviesBg"), m.top.FindNode("logsTabSeriesBg")]
    m.logsClearBg = m.top.FindNode("logsClearBg")
    m.logCategory = "TV"
    m.logEntries = []
    m.logActionFocus = false
    m.logsConfirmDlg = invalid
    m.logScrollStart = 0
    m.logFollowLatest = true
    m.showingLogs = false
    m.idx = 0
    m.confirmAction = ""
    m.pinDlg = invalid
    m.pinStage = ""
    m.firstPin = ""
    m.pinResetTimer = invalid
    m.pinResetDlg = invalid
    m.pinResetMessage = ""
    m.profilePinProfiles = [] : m.profilePinListDlg = invalid : m.profilePinListChoice = -1
    m.profilePinOptionsDlg = invalid : m.profilePinOptionsChoice = -1
    m.profilePinTargetId = "" : m.profilePinFirst = ""
    m.profilePinPendingAction = "" : m.profilePinPendingId = ""
    m.profilePinTimer = m.top.CreateChild("Timer")
    m.profilePinTimer.duration = 0.15 : m.profilePinTimer.repeat = false
    m.profilePinTimer.ObserveField("fire", "OnSettingsProfilePinTimer")
    m.top.ObserveField("visible", "OnSettingsShown")
    InitYouTubeSettingsUI()
end sub

function Shutdown() as Boolean
    if m.profilePinTimer <> invalid
        m.profilePinTimer.control = "stop"
        m.profilePinTimer.UnobserveField("fire")
    end if
    if m.pinResetTimer <> invalid
        m.pinResetTimer.control = "stop"
        m.pinResetTimer.UnobserveField("fire")
    end if
    for each dlg in [m.confirmDlg, m.pinDlg, m.profilePinListDlg, m.profilePinOptionsDlg, m.logsConfirmDlg]
        if dlg <> invalid then SettingsShutdownDialog(dlg)
    end for
    m.profilePinTimer = invalid
    m.pinResetTimer = invalid
    m.pinResetDlg = invalid
    m.confirmDlg = invalid
    m.pinDlg = invalid
    m.profilePinListDlg = invalid
    m.profilePinOptionsDlg = invalid
    m.logsConfirmDlg = invalid
    m.showingLogs = false
    m.logActionFocus = false
    m.confirmAction = ""
    m.profilePinPendingAction = ""
    m.profilePinPendingId = ""
    if m.logsOverlay <> invalid then m.logsOverlay.visible = false
    return true
end function

sub SettingsShutdownDialog(dlg as Object)
    if dlg = invalid then return
    dlg.UnobserveField("buttonSelected")
    dlg.UnobserveField("wasClosed")
    dlg.UnobserveField("text")
    scene = m.top.GetScene()
    if scene <> invalid and scene.dialog <> invalid
        if scene.dialog.isSameNode(dlg) then scene.dialog = invalid
    end if
    dlg.close = true
end sub
' Dirección IPv4 de la red activa para mostrarla en Ajustes; no se registra en logs.
function PraxiDeviceIpText() as String
    addrs = CreateObject("roDeviceInfo").GetIPAddrs()
    if addrs = invalid then return "no disponible"
    for each key in addrs
        ip = SafeStr(addrs[key]).Trim()
        if ip <> "" and ip <> "127.0.0.1" and Instr(1, ip, ":") = 0 then return ip
    end for
    return "no disponible"
end function

sub OnSettingsShown(event as Object)
    if event.GetData() <> true then return
    hw = Hardware_Detect()
    name = SafeStr(hw.modelName)
    if name = "" then name = "Roku " + SafeStr(hw.model)
    mode = SafeStr(hw.videoMode)
    if mode = "" then mode = "No determinado"
    m.info.text = "Modelo: " + name + "   ·   Resolución: " + mode + "   ·   IP: " + PraxiDeviceIpText()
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
    m.showingLogs = false
    m.logCategory = "TV"
    m.logEntries = []
    m.logActionFocus = false
    m.logScrollStart = 0
    m.logFollowLatest = true
    m.logsOverlay.visible = false
    m.categoryIndex = m.top.startCategory
    m.top.startCategory = 0
    m.focusArea = "categories"
    m.idx = 0
    m.pageStart = 0
    m.status.text = ""
    LoadYouTubeSettings()
    RenderSettingsPage()
end sub
function CodecMarkColor(value as Dynamic) as String
    if value = invalid then return "0xB9D3CEFF"
    if value = true then return "0xA3CFA6FF"
    return "0xF2A38CFF"
end function

function onKeyEvent(key as String, press as Boolean) as Boolean
    if not press then return false
    if m.showingLogs
        if key = "back"
            m.showingLogs = false
            m.logsOverlay.visible = false
            m.top.SetFocus(true)
            return true
        else if key = "up"
            ScrollProviderLogs(-10)
            return true
        else if key = "down"
            ScrollProviderLogs(10)
            return true
        else if key = "left"
            ChangeProviderLogCategory(-1)
            return true
        else if key = "right"
            ChangeProviderLogCategory(1)
            return true
        else if key = "options"
            m.logActionFocus = not m.logActionFocus
            HighlightProviderLogControls()
            return true
        else if key = "OK"
            if m.logActionFocus then ConfirmClearProviderLogs()
            return true
        end if
        return true
    end if
    return HandleYouTubeSettingsKey(key)
end function
sub ActivateSetting()
    if m.focusArea <> "settings" then return
    if m.idx < 0 or m.idx >= m.currentRows.Count() then return
    row = m.currentRows[m.idx]
    if m.categoryIndex = 5 and row.action = "introVideo"
        section = CreateObject("roRegistrySection", "PraxiDeviceSettings")
        if section <> invalid
            enabled = not PraxiIntroVideoEnabled()
            section.Write("intro_video_enabled", LCase(enabled.ToStr()))
            if section.Flush()
                m.status.color = "0xA3CFA6FF"
                m.status.text = "Video de intro " + Tern(enabled, "activado.", "desactivado.")
            else
                m.status.color = "0xF2A38CFF"
                m.status.text = "No se pudo guardar el ajuste de video de intro."
            end if
        end if
        RenderSettingsPage()
    else if m.categoryIndex = 3 or m.categoryIndex = 5
        ActivateYouTubeSetting(row)
    else if row.action = "history"
        m.confirmAction = "history"
        dlg = CreateObject("roSGNode", "StandardMessageDialog")
        dlg.title = "Borrar historial y búsquedas"
        dlg.message = ["¿Borrar el historial y las búsquedas guardadas en este Roku?"]
        dlg.buttons = ["Conservar", "Borrar historial"]
        m.confirmDlg = dlg
        dlg.ObserveField("buttonSelected", "OnConfirmChoice")
        dlg.ObserveField("wasClosed", "OnConfirmClosed")
        m.top.GetScene().dialog = dlg
    else if row.action = "profilePins"
        OpenSettingsProfilePinList()
    else if row.action = "parentalPin"
        if v4a10()
            OpenPin("current", "Cambiar PIN parental", "Escribe tu PIN actual.")
        else
            OpenPin("create1", "Crear PIN parental (+18)", "Elige un PIN de 4 dígitos.")
        end if
    else if row.action = "logs"
        m.showingLogs = true
        m.logCategory = "TV"
        m.logActionFocus = false
        m.logFollowLatest = true
        m.logScrollStart = 0
        HighlightProviderLogControls()
        RefreshProviderLogs()
        m.logsOverlay.visible = true
    end if
end sub
sub OnConfirmChoice(event as Object)
    dlg = event.GetRoSGNode()
    if dlg = invalid or m.confirmDlg = invalid or not dlg.isSameNode(m.confirmDlg) then return
    if event.GetData() = 1 then ClearLocalHistory()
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
    reg = PraxiProfileSection()
    if reg = invalid
        m.status.color = "0xF2A38CFF" : m.status.text = "No hay un perfil activo."
        return
    end if
    for each key in ["praxi.history", "searchHistory", "lastSearch", "continueWatching", "playbackPositions", "watchProgress"]
        if reg.Exists(key) then reg.Delete(key)
    end for
    if reg.Flush()
        m.status.color = "0xA3CFA6FF"
        m.status.text = "Historial y búsquedas borrados."
        m.top.action = "historyCleared"
    else
        m.status.color = "0xF2A38CFF" : m.status.text = "No se pudo borrar el historial."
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
        if Left(m.pinStage, 7) = "profile" then m.profilePinFirst = ""
        CloseSettingsPin(dlg)
        return
    end if
    pin = SafeStr(dlg.pin)
    if Len(pin) <> 4
        SettingsPinScheduleReset(dlg, "El PIN debe tener 4 dígitos.")
        return
    end if
    stage = m.pinStage
    if Left(stage, 7) = "profile"
        HandleSettingsProfilePin(dlg, stage, pin)
        return
    end if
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
    RenderSettingsPage()
end sub

sub OnSettingsPinClosed(event as Object)
    dlg = event.GetRoSGNode()
    if dlg = invalid or m.pinDlg = invalid or not dlg.isSameNode(m.pinDlg) then return
    if Left(m.pinStage, 7) = "profile" then m.profilePinFirst = ""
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
















' Fuente SceneGraph explícita para las filas dinámicas de registros.
