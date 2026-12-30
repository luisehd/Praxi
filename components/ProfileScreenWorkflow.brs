' Módulo extraído de components/ProfileScreen.brs.
' Comparte el contexto SceneGraph/Task m con el coordinador.

sub BeginCreate()
    if PraxiProfileList().Count() >= 6 then SetProfileStatus("Ya existen seis perfiles.") : return
    dlg = CreateObject("roSGNode", "StandardMessageDialog")
    if dlg = invalid then return
    dlg.title = "Crear perfil" : dlg.message = ["Selecciona el tipo de perfil. No se podrá cambiar después."]
    dlg.buttons = ["Adulto", "Infantil", "Cancelar"]
    m.typeDlg = dlg : m.typeChoice = -1
    dlg.ObserveField("buttonSelected", "OnProfileTypeButton")
    dlg.ObserveField("wasClosed", "OnProfileTypeClosed")
    scene = m.top.GetScene()
    if scene <> invalid then scene.dialog = dlg
end sub

sub OnProfileTypeButton(event as Object)
    dlg = event.GetRoSGNode()
    if dlg = invalid or m.typeDlg = invalid then return
    if not dlg.isSameNode(m.typeDlg) then return
    if m.typeChoice <> -1 then return

    choice = event.GetData()
    if choice < 0 or choice > 2 then return
    m.typeChoice = choice
    PraxiLogWrite("[ProfileScreen] buttonSelected=" + choice.ToStr())
    dlg.close = true
end sub

sub OnProfileTypeClosed(event as Object)
    dlg = event.GetRoSGNode()
    if dlg = invalid or m.typeDlg = invalid then return
    if not dlg.isSameNode(m.typeDlg) then return

    choice = m.typeChoice
    dlg.UnobserveField("buttonSelected")
    dlg.UnobserveField("wasClosed")
    m.typeDlg = invalid
    m.typeChoice = -1

    scene = m.top.GetScene()
    if scene <> invalid then scene.dialog = invalid
    PraxiLogWrite("[ProfileScreen] wasClosed; buttonSelected=" + choice.ToStr())

    if choice = 0
        m.pendingType = "adult"
        ScheduleProfileDialog("nameCreate", "")
    else if choice = 1
        m.pendingType = "kids"
        ScheduleProfileDialog("nameCreate", "")
    else
        SetProfileStatus("Creación de perfil cancelada.")
    end if
end sub

sub OpenProfileNameDialog(purpose as String, profileId as String)
    if m.nameDlg <> invalid then return
    dlg = CreateObject("roSGNode", "PraxiKeyboard")
    if dlg = invalid
        SetProfileStatus("No se pudo crear el teclado del perfil.")
        PraxiLogWrite("[ProfileScreen] ERROR: CreateObject PraxiKeyboard devolvió invalid.")
        return
    end if

    m.namePurpose = purpose : m.pendingName = profileId : m.nameText = "" : m.nameSubmitted = false
    m.nameDialogClosed = false : m.nameButtonChoice = -1
    dlg.title = Tern(purpose = "create", "Nombre del perfil", "Cambiar nombre del perfil")
    dlg.text = ""
    if purpose = "edit"
        profile = PraxiProfileRead(profileId)
        if profile <> invalid then dlg.text = profile.name : m.nameText = profile.name
    end if
    dlg.buttons = ["Guardar", "Cancelar"] : m.nameDlg = dlg
    dlg.maxLen = 12
    dlg.ObserveField("text", "OnProfileNameText")
    dlg.ObserveField("buttonSelected", "OnProfileNameButton")
    dlg.ObserveField("wasClosed", "OnProfileNameClosed")
    ' Build 404: el teclado se agrega como hijo de esta pantalla. Como scene.dialog no lo dibujaba, no aparecía.
    scene = m.top.GetScene()
    prevFocus = invalid
    if scene <> invalid then prevFocus = scene.focusedChild
    m.top.AppendChild(dlg)
    dlg.callFunc("Open", prevFocus)
    PraxiLogWrite("[ProfileScreen] PraxiKeyboard en pantalla; propósito=" + purpose + "; enfocado=" + dlg.isInFocusChain().ToStr() + "; visible=" + dlg.visible.ToStr() + "; texto inicial=" + dlg.text)
end sub

sub OnProfileNameText(event as Object)
    dlg = event.GetRoSGNode()
    if dlg = invalid or m.nameDlg = invalid then return
    if not dlg.isSameNode(m.nameDlg) then return
    m.nameText = SafeProfileText(event.GetData())
    PraxiLogWrite("[ProfileScreen] PraxiKeyboard text actualizado; longitud=" + m.nameText.Len().ToStr())
end sub

sub OnProfileNameButton(event as Object)
    dlg = event.GetRoSGNode()
    if dlg = invalid or m.nameDlg = invalid then return
    if not dlg.isSameNode(m.nameDlg) then return
    if m.nameButtonChoice <> -1 then return
    m.nameButtonChoice = event.GetData()
    m.nameSubmitted = (m.nameButtonChoice = 0)
    PraxiLogWrite("[ProfileScreen] PraxiKeyboard buttonSelected=" + m.nameButtonChoice.ToStr())
    dlg.close = true
end sub

sub OnProfileNameClosed(event as Object)
    dlg = event.GetRoSGNode()
    if dlg = invalid or m.nameDlg = invalid then return
    if not dlg.isSameNode(m.nameDlg) then return
    if m.nameDialogClosed then return
    m.nameDialogClosed = true
    dlg.UnobserveField("text") : dlg.UnobserveField("buttonSelected") : dlg.UnobserveField("wasClosed")
    PraxiLogWrite("[ProfileScreen] PraxiKeyboard wasClosed; enviado=" + m.nameSubmitted.ToStr() + "; longitud=" + m.nameText.Len().ToStr())
    parent = dlg.getParent()
    if parent <> invalid then parent.removeChild(dlg)
    m.nameDlg = invalid
    m.nameDialogClosed = false
    m.nameButtonChoice = -1
    name = PraxiProfileNormalizeName(m.nameText.Trim())
    if m.nameSubmitted and name <> ""
        if m.namePurpose = "create"
            StartCreateWizard(m.pendingType, name)
        else if m.namePurpose = "edit"
            profile = PraxiProfileRead(m.pendingName)
            if profile <> invalid and PraxiProfileUpdate(profile.id, name, profile.avatar)
                RefreshProfiles() : SetProfileStatus("Nombre actualizado.")
            else
                SetProfileStatus("No se pudo actualizar el nombre.")
            end if
        end if
    else if m.nameSubmitted
        SetProfileStatus("Escribe un nombre para continuar.")
    else if m.namePurpose = "create"
        SetProfileStatus("Creación de perfil cancelada.")
    end if
    m.namePurpose = "" : m.pendingName = "" : m.pendingType = ""
end sub

sub OpenManageDialog()
    if m.cursor < 0 or m.cursor >= m.entries.Count() then return
    entry = m.entries[m.cursor]
    if entry.isCreate = true then BeginCreate() : return
    m.manageProfileId = entry.id
    buttons = ["Cambiar nombre", "Cambiar avatar", "Eliminar", "Cancelar"]
    dlg = CreateObject("roSGNode", "StandardMessageDialog")
    if dlg = invalid then return
    profile = PraxiProfileRead(entry.id)
    if profile = invalid then return
    m.manageProfileId = profile.id
    dlg.title = "Administrar perfil"
    messageLines = [profile.name + " · " + Tern(profile.type = "kids", "Infantil", "Adulto")]
    if profile.hasPin then
        messageLines.Push("Para cambiar el PIN, entra al perfil y abre Ajustes en la pantalla principal.")
    end if
    dlg.message = messageLines
    dlg.buttons = buttons : m.manageDlg = dlg : m.manageChoice = -1
    dlg.ObserveField("buttonSelected", "OnProfileManageButton")
    dlg.ObserveField("wasClosed", "OnProfileManageClosed")
    scene = m.top.GetScene()
    if scene <> invalid then scene.dialog = dlg
end sub

sub OnProfileManageButton(event as Object)
    m.manageChoice = event.GetData()
    if m.manageDlg <> invalid then m.manageDlg.close = true
end sub

sub OnProfileManageClosed(event as Object)
    if m.manageDlg <> invalid
        m.manageDlg.UnobserveField("buttonSelected") : m.manageDlg.UnobserveField("wasClosed")
    end if
    m.manageDlg = invalid
    choice = m.manageChoice : m.manageChoice = -1
    profile = PraxiProfileRead(m.manageProfileId)
    if profile = invalid then return
    if choice = 0
        ScheduleProfileDialog("nameEdit", profile.id)
    else if choice = 1
        BeginAvatarChange(profile)
    else if choice = 2
        ScheduleProfileDialog("delete", profile.id)
    end if
end sub

sub BeginAvatarChange(profile as Object)
    m.mode = "avatar" : m.avatarProfileId = profile.id
    m.avatarOriginal = profile.avatar
    BeginAvatarPicker("edit", profile.type, profile.id, profile.avatar)
end sub

sub OpenDeleteConfirm(profile as Object)
    dlg = CreateObject("roSGNode", "StandardMessageDialog")
    if dlg = invalid then return
    dlg.title = "Eliminar perfil"
    dlg.message = ["¿Eliminar " + profile.name + " y sus favoritos e historial? Esta acción no se puede deshacer."]
    dlg.buttons = ["Eliminar", "Cancelar"]
    m.deleteProfileId = profile.id : m.deleteConfirmed = false : m.deleteDlg = dlg
    dlg.ObserveField("buttonSelected", "OnProfileDeleteButton")
    dlg.ObserveField("wasClosed", "OnProfileDeleteClosed")
    scene = m.top.GetScene()
    if scene <> invalid then scene.dialog = dlg
end sub

sub OnProfileDeleteButton(event as Object)
    m.deleteConfirmed = (event.GetData() = 0)
    if m.deleteDlg <> invalid then m.deleteDlg.close = true
end sub

sub OnProfileDeleteClosed(event as Object)
    if m.deleteDlg <> invalid
        m.deleteDlg.UnobserveField("buttonSelected") : m.deleteDlg.UnobserveField("wasClosed")
    end if
    m.deleteDlg = invalid
    if m.deleteConfirmed
        activeId = PraxiProfileActiveId()
        if PraxiProfileDelete(m.deleteProfileId)
            RefreshProfiles() : SetProfileStatus("Perfil eliminado.")
            if activeId = m.deleteProfileId then m.top.action = "profileRemoved"
        else
            SetProfileStatus("No se pudo eliminar el perfil.")
        end if
    end if
    m.deleteProfileId = "" : m.deleteConfirmed = false
end sub

sub OpenProfilePin(stage as String, title as String, message as String)
    dlg = CreateObject("roSGNode", "PinDialog")
    if dlg = invalid
        WizardDialogFailed()
        return
    end if
    dlg.title = title : dlg.message = message : dlg.buttons = ["Aceptar", "Cancelar"]
    if stage = "entry" then SetProfilePinError("")
    m.pinStage = stage : m.pinInput = "" : m.pinAccepted = false : m.pinRetry = false : m.pinDlg = dlg
    dlg.ObserveField("buttonSelected", "OnProfilePinButton")
    dlg.ObserveField("wasClosed", "OnProfilePinClosed")
    scene = m.top.GetScene()
    if scene = invalid
        WizardDialogFailed()
        return
    end if
    scene.dialog = dlg
end sub

sub OnProfilePinButton(event as Object)
    m.pinAccepted = (event.GetData() = 0)
    m.pinRetry = false
    if m.pinAccepted and m.pinDlg <> invalid
        m.pinInput = SafeProfileText(m.pinDlg.pin)
        if not PraxiProfileDigits(m.pinInput)
            m.pinAccepted = false : m.pinRetry = true
            SetProfileStatus("El PIN debe tener cuatro dígitos.")
        end if
    end if
    if m.pinDlg <> invalid then m.pinDlg.close = true
end sub

sub OnProfilePinClosed(event as Object)
    if m.pinDlg <> invalid
        m.pinDlg.UnobserveField("buttonSelected") : m.pinDlg.UnobserveField("wasClosed")
    end if
    m.pinDlg = invalid
    stage = m.pinStage : pin = m.pinInput : accepted = m.pinAccepted
    canRetry = m.pinRetry : m.pinRetry = false
    m.pinStage = "" : m.pinInput = "" : m.pinAccepted = false
    if Left(stage, 6) = "create"
        OnCreatePinStageClosed(stage, pin, accepted, canRetry)
        return
    end if
    if not accepted then m.pinFirst = "" : return
    if stage = "entry"
        if PraxiProfileVerifyPin(m.manageProfileId, pin)
            CompleteProfileEntry(m.manageProfileId)
        else
            SetProfilePinError("PIN incorrecto.")
        end if
    else if stage = "verifyChange"
        if PraxiProfileVerifyPin(m.manageProfileId, pin)
            ScheduleProfileDialog("pinChangeNew", "")
        else
            SetProfileStatus("PIN incorrecto.")
        end if
    else if stage = "set1"
        m.pinFirst = pin
        ScheduleProfileDialog("pinConfirm", "")
    else if stage = "set2"
        if pin = m.pinFirst and PraxiProfileSetPin(m.manageProfileId, pin)
            m.pinFirst = "" : RefreshProfiles() : SetProfileStatus("PIN del perfil configurado.")
        else
            m.pinFirst = "" : SetProfileStatus("Los PIN no coinciden o no se pudo guardar.")
        end if
    else if stage = "remove"
        if PraxiProfileVerifyPin(m.manageProfileId, pin) and PraxiProfileClearPin(m.manageProfileId)
            RefreshProfiles() : SetProfileStatus("PIN del perfil eliminado.")
        else
            SetProfileStatus("PIN incorrecto.")
        end if
    end if
end sub

sub EnterProfile(id as String)
    profile = PraxiProfileRead(id)
    if profile = invalid then return
    m.manageProfileId = id
    if profile.type = "adult" and profile.hasPin
        OpenProfilePin("entry", "Perfil protegido", "Introduce el PIN de cuatro dígitos.")
        return
    end if
    CompleteProfileEntry(id)
end sub

sub CompleteProfileEntry(id as String)
    profile = PraxiProfileRead(id)
    if profile = invalid then return
    if not PraxiProfileSetActive(id)
        SetProfileStatus("No se pudo activar el perfil.")
        return
    end if
    profileType = Tern(profile.type = "kids", "Infantil", "Adulto")
    pinStatus = Tern(profile.hasPin = true, "Sí", "No")
    PraxiLogWrite("[Praxi][Perfil] Seleccionado | nombre=" + SafeProfileText(profile.name) + " | tipo=" + profileType + " | pin=" + pinStatus)
    m.top.choice = id
end sub

sub ScheduleProfileDialog(dlgAction as String, dlgArg as String)
    m.pendingDlgAction = dlgAction : m.pendingDlgArg = dlgArg
    m.dialogTimer.control = "stop"
    m.dialogTimer.control = "start"
end sub

sub OnProfileDialogTimer(event as Object)
    dlgAction = m.pendingDlgAction : dlgArg = m.pendingDlgArg
    m.pendingDlgAction = "" : m.pendingDlgArg = ""
    if dlgAction = "" then return
    PraxiLogWrite("[ProfileScreen] diálogo diferido; acción=" + dlgAction)
    if dlgAction = "nameCreate"
        OpenProfileNameDialog("create", "")
    else if dlgAction = "nameEdit"
        OpenProfileNameDialog("edit", dlgArg)
    else if dlgAction = "enter"
        EnterProfile(dlgArg)
    else if dlgAction = "pinChangeVerify"
        OpenProfilePin("verifyChange", "Cambiar PIN del perfil", "Introduce el PIN actual.")
    else if dlgAction = "pinConfig"
        OpenProfilePin("set1", "Configurar PIN del perfil", "Elige un PIN de cuatro dígitos.")
    else if dlgAction = "pinChangeNew"
        OpenProfilePin("set1", "Nuevo PIN del perfil", "Elige un PIN nuevo de cuatro dígitos.")
    else if dlgAction = "pinConfirm"
        OpenProfilePin("set2", "Confirmar PIN del perfil", "Escribe el mismo PIN otra vez.")
    else if dlgAction = "pinRemove"
        OpenProfilePin("remove", "Quitar PIN del perfil", "Introduce el PIN actual de este perfil.")
    else if dlgAction = "createPinChoice"
        OpenCreatePinChoice()
    else if dlgAction = "createPinSet1"
        OpenProfilePin("createSet1", "Crear PIN del perfil", "Elige un PIN de cuatro dígitos.")
    else if dlgAction = "createPinConfirm"
        OpenProfilePin("createSet2", "Confirmar PIN del perfil", "Escribe el mismo PIN otra vez.")
    else if dlgAction = "delete"
        profile = PraxiProfileRead(dlgArg)
        if profile <> invalid then OpenDeleteConfirm(profile)
    end if
end sub

sub StartCreateWizard(profileType as String, name as String)
    if profileType <> "adult" and profileType <> "kids"
        CancelCreate("No se pudo crear el perfil.")
        return
    end if
    m.wiz = { type: profileType, name: PraxiProfileNormalizeName(name), avatar: 0, pinFirst: "" }
    m.mode = "create"
    m.avatarMin = PraxiAvatarFirst(profileType) : m.avatarMax = PraxiAvatarLast(profileType)
    m.avatarCursor = NextProfileAvatar(profileType)
    for i = 0 to m.entries.Count() - 1
        if m.entries[i].isCreate = true then m.cursor = i : exit for
    end for
    BeginAvatarPicker("create", profileType, "", m.avatarCursor)
end sub

sub ContinueCreateAfterAvatar()
    if m.wiz = invalid then return
    m.wiz.avatar = m.avatarCursor
    if m.wiz.type = "adult"
        ScheduleProfileDialog("createPinChoice", "")
    else
        FinishCreate("")
    end if
end sub

sub OpenCreatePinChoice()
    if m.mode <> "create" or m.wiz = invalid then return
    dlg = CreateObject("roSGNode", "StandardMessageDialog")
    if dlg = invalid
        WizardDialogFailed()
        return
    end if
    dlg.title = "PIN del perfil"
    dlg.message = ["Un PIN evita que se entre a este perfil por error. Se pedirá cada vez que entres."]
    dlg.buttons = ["Sin PIN", "Crear PIN", "Cancelar"]
    m.wizDlg = dlg : m.wizChoice = -1
    dlg.ObserveField("buttonSelected", "OnCreatePinButton")
    dlg.ObserveField("wasClosed", "OnCreatePinClosed")
    scene = m.top.GetScene()
    if scene = invalid
        WizardDialogFailed()
        return
    end if
    scene.dialog = dlg
end sub

sub OnCreatePinButton(event as Object)
    m.wizChoice = event.GetData()
    if m.wizDlg <> invalid then m.wizDlg.close = true
end sub

sub OnCreatePinClosed(event as Object)
    if m.wizDlg <> invalid
        m.wizDlg.UnobserveField("buttonSelected") : m.wizDlg.UnobserveField("wasClosed")
    end if
    m.wizDlg = invalid
    choice = m.wizChoice : m.wizChoice = -1
    scene = m.top.GetScene()
    if scene <> invalid then scene.dialog = invalid
    if m.mode <> "create" or m.wiz = invalid then return
    if choice = 0
        FinishCreate("")
    else if choice = 1
        ScheduleProfileDialog("createPinSet1", "")
    else
        CancelCreate("Creación de perfil cancelada.")
    end if
end sub

sub OnCreatePinStageClosed(stage as String, pin as String, accepted as Boolean, canRetry as Boolean)
    if m.mode <> "create" or m.wiz = invalid then return
    if not accepted
        if not canRetry
            CancelCreate("Creación de perfil cancelada.")
        else if stage = "createSet1"
            ScheduleProfileDialog("createPinSet1", "")
        else
            ScheduleProfileDialog("createPinConfirm", "")
        end if
        return
    end if
    if stage = "createSet1"
        m.wiz.pinFirst = pin
        ScheduleProfileDialog("createPinConfirm", "")
    else if stage = "createSet2"
        if pin = m.wiz.pinFirst
            FinishCreate(pin)
        else
            m.wiz.pinFirst = ""
            SetProfileStatus("Los PIN no coinciden. Elige el PIN otra vez.")
            ScheduleProfileDialog("createPinSet1", "")
        end if
    end if
end sub

sub FinishCreate(pin as String)
    if m.wiz = invalid then return
    if m.avatarOverlay <> invalid then m.avatarOverlay.visible = false
    id = PraxiProfileCreate(m.wiz.name, m.wiz.type, m.wiz.avatar)
    if id = ""
        CancelCreate("No se pudo crear el perfil.")
        return
    end if
    if pin <> ""
        if not PraxiProfileSetPin(id, pin)
            PraxiProfileDelete(id)
            CancelCreate("No se pudo guardar el PIN. El perfil no se creó.")
            return
        end if
    end if
    m.wiz = invalid : m.mode = "browse" : m.avatarProfileId = ""
    m.preferredProfileId = id
    RefreshProfiles()
    CompleteProfileEntry(id)
end sub

sub CancelCreate(message as String)
    m.wiz = invalid : m.mode = "browse" : m.avatarProfileId = "" : m.avatarPurpose = ""
    if m.avatarOverlay <> invalid then m.avatarOverlay.visible = false
    RefreshProfiles()
    SetProfileStatus(message)
end sub

sub WizardDialogFailed()
    if m.mode = "create" then CancelCreate("No se pudo mostrar el diálogo del perfil.")
end sub

sub SetProfileStatus(message as String)
    if m.status <> invalid then m.status.text = message
end sub

sub SetProfilePinError(message as String)
    if m.pinError = invalid then return
    m.pinError.text = message
    m.pinError.visible = (message <> "")
end sub

function SafeProfileText(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function
