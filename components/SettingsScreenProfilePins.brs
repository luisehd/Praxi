' Módulo extraído de components/SettingsScreen.brs.
' Comparte el contexto SceneGraph/Task m con el coordinador.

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
