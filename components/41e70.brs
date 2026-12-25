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
    m.categoryIndex = 0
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
sub OpenSettingsProfilePinList()
    m.profilePinProfiles = []
    for each profile in PraxiProfileList()
        if profile.type = "adult" then m.profilePinProfiles.Push(profile)
    end for
    if m.profilePinProfiles.Count() = 0
        m.status.color = "0xFFD58AFF" : m.status.text = "No hay perfiles adultos para administrar."
        return
    end if
    buttons = []
    for each profile in m.profilePinProfiles
        buttons.Push(profile.name)
    end for
    buttons.Push("Cancelar")
    dlg = CreateObject("roSGNode", "StandardMessageDialog")
    if dlg = invalid then return
    dlg.title = "Administrar PIN de perfiles adultos"
    dlg.message = ["Selecciona el perfil que deseas administrar."]
    dlg.buttons = buttons
    m.profilePinListDlg = dlg : m.profilePinListChoice = -1
    dlg.ObserveField("buttonSelected", "OnSettingsProfilePinListButton")
    dlg.ObserveField("wasClosed", "OnSettingsProfilePinListClosed")
    scene = m.top.GetScene()
    if scene <> invalid then scene.dialog = dlg
end sub

sub OnSettingsProfilePinListButton(event as Object)
    dlg = event.GetRoSGNode()
    if dlg = invalid or m.profilePinListDlg = invalid or not dlg.isSameNode(m.profilePinListDlg) then return
    if m.profilePinListChoice <> -1 then return
    m.profilePinListChoice = event.GetData()
    dlg.close = true
end sub

sub OnSettingsProfilePinListClosed(event as Object)
    dlg = event.GetRoSGNode()
    if dlg = invalid or m.profilePinListDlg = invalid or not dlg.isSameNode(m.profilePinListDlg) then return
    dlg.UnobserveField("buttonSelected") : dlg.UnobserveField("wasClosed")
    m.profilePinListDlg = invalid
    choice = m.profilePinListChoice : m.profilePinListChoice = -1
    if choice >= 0 and choice < m.profilePinProfiles.Count()
        m.profilePinTargetId = m.profilePinProfiles[choice].id
        ScheduleSettingsProfilePinAction("options", m.profilePinTargetId)
    end if
    m.top.SetFocus(true)
end sub

sub OpenSettingsProfilePinOptions(profileId as String)
    profile = PraxiProfileRead(profileId)
    if profile = invalid or profile.type <> "adult"
        m.status.color = "0xF2A38CFF" : m.status.text = "El perfil adulto ya no está disponible."
        return
    end if
    buttons = [Tern(profile.hasPin, "Cambiar PIN", "Configurar PIN")]
    if profile.hasPin then buttons.Push("Quitar PIN")
    buttons.Push("Cancelar")
    dlg = CreateObject("roSGNode", "StandardMessageDialog")
    if dlg = invalid then return
    dlg.title = "PIN de " + profile.name
    dlg.message = [Tern(profile.hasPin, "Este perfil está protegido con PIN.", "Este perfil no tiene PIN configurado.")]
    dlg.buttons = buttons
    m.profilePinOptionsDlg = dlg : m.profilePinOptionsChoice = -1
    dlg.ObserveField("buttonSelected", "OnSettingsProfilePinOptionsButton")
    dlg.ObserveField("wasClosed", "OnSettingsProfilePinOptionsClosed")
    scene = m.top.GetScene()
    if scene <> invalid then scene.dialog = dlg
end sub

sub OnSettingsProfilePinOptionsButton(event as Object)
    dlg = event.GetRoSGNode()
    if dlg = invalid or m.profilePinOptionsDlg = invalid or not dlg.isSameNode(m.profilePinOptionsDlg) then return
    if m.profilePinOptionsChoice <> -1 then return
    m.profilePinOptionsChoice = event.GetData()
    dlg.close = true
end sub

sub OnSettingsProfilePinOptionsClosed(event as Object)
    dlg = event.GetRoSGNode()
    if dlg = invalid or m.profilePinOptionsDlg = invalid or not dlg.isSameNode(m.profilePinOptionsDlg) then return
    dlg.UnobserveField("buttonSelected") : dlg.UnobserveField("wasClosed")
    m.profilePinOptionsDlg = invalid
    choice = m.profilePinOptionsChoice : m.profilePinOptionsChoice = -1
    profile = PraxiProfileRead(m.profilePinTargetId)
    if profile = invalid then return
    if choice = 0
        ScheduleSettingsProfilePinAction(Tern(profile.hasPin, "profileVerify", "profileSet1"), profile.id)
    else if profile.hasPin and choice = 1
        ScheduleSettingsProfilePinAction("profileRemove", profile.id)
    end if
    m.top.SetFocus(true)
end sub

sub ScheduleSettingsProfilePinAction(action as String, profileId as String)
    m.profilePinPendingAction = action : m.profilePinPendingId = profileId
    if m.profilePinTimer <> invalid
        m.profilePinTimer.control = "stop"
        m.profilePinTimer.control = "start"
    end if
end sub

sub OnSettingsProfilePinTimer(event as Object)
    action = m.profilePinPendingAction : profileId = m.profilePinPendingId
    m.profilePinPendingAction = "" : m.profilePinPendingId = ""
    if action = "" then return
    if action = "options"
        OpenSettingsProfilePinOptions(profileId)
    else if action = "profileVerify"
        OpenPin("profileVerify", "Cambiar PIN del perfil", "Introduce el PIN actual.")
    else if action = "profileSet1"
        OpenPin("profileSet1", "Configurar PIN del perfil", "Elige un PIN de cuatro dígitos.")
    else if action = "profileRemove"
        OpenPin("profileRemove", "Quitar PIN del perfil", "Introduce el PIN actual de este perfil.")
    end if
end sub

sub HandleSettingsProfilePin(dlg as Object, stage as String, pin as String)
    if not PraxiProfileDigits(pin)
        SettingsPinScheduleReset(dlg, "El PIN debe tener cuatro dígitos.")
        return
    end if
    profile = PraxiProfileRead(m.profilePinTargetId)
    if profile = invalid or profile.type <> "adult"
        CloseSettingsPin(dlg)
        m.status.color = "0xF2A38CFF" : m.status.text = "El perfil adulto ya no está disponible."
        return
    end if
    if stage = "profileVerify"
        if PraxiProfileVerifyPin(profile.id, pin)
            CloseSettingsPin(dlg)
            OpenPin("profileSet1", "Nuevo PIN del perfil", "Elige un PIN nuevo de cuatro dígitos.")
        else
            SettingsPinScheduleReset(dlg, "PIN incorrecto. Inténtalo de nuevo.")
        end if
    else if stage = "profileSet1"
        m.profilePinFirst = pin
        CloseSettingsPin(dlg)
        OpenPin("profileSet2", "Confirmar PIN del perfil", "Escribe el mismo PIN otra vez.")
    else if stage = "profileSet2"
        if pin = m.profilePinFirst and PraxiProfileSetPin(profile.id, pin)
            m.profilePinFirst = ""
            CloseSettingsPin(dlg)
            m.status.color = "0xA3CFA6FF" : m.status.text = "PIN del perfil guardado."
        else
            m.profilePinFirst = ""
            CloseSettingsPin(dlg)
            m.status.color = "0xF2A38CFF" : m.status.text = "Los PIN no coinciden o no se pudo guardar."
            OpenPin("profileSet1", "Configurar PIN del perfil", "Elige un PIN de cuatro dígitos.")
        end if
    else if stage = "profileRemove"
        if PraxiProfileVerifyPin(profile.id, pin) and PraxiProfileClearPin(profile.id)
            CloseSettingsPin(dlg)
            m.status.color = "0xA3CFA6FF" : m.status.text = "PIN del perfil eliminado."
        else
            SettingsPinScheduleReset(dlg, "PIN incorrecto. Inténtalo de nuevo.")
        end if
    end if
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


' Fuente SceneGraph explícita para las filas dinámicas de registros.
function PraxiSettingsLogFont(size as Integer) as Object
    font = CreateObject("roSGNode", "Font")
    font.uri = "font:SystemFontFile"
    font.size = size
    return font
end function
