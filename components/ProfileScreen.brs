sub init()
    m.top.focusable = true
    m.grid = m.top.FindNode("profileGrid")
    m.status = m.top.FindNode("status")
    m.hint = m.top.FindNode("hint")
    m.versionLabel = m.top.FindNode("versionLabel")
    m.profiles = [] : m.entries = [] : m.cards = []
    m.cursor = 0 : m.mode = "browse"
    m.pendingType = "" : m.pendingName = "" : m.namePurpose = "" : m.nameText = "" : m.nameSubmitted = false
    m.typeDlg = invalid : m.nameDlg = invalid : m.nameDialogClosed = false : m.nameButtonChoice = -1
    m.manageProfileId = "" : m.manageChoice = -1
    m.deleteProfileId = "" : m.deleteConfirmed = false
    m.avatarProfileId = "" : m.avatarOriginal = 1 : m.avatarCursor = 1
    m.pinDlg = invalid : m.pinStage = "" : m.pinInput = "" : m.pinAccepted = false : m.pinFirst = ""
    m.pinRetry = false
    m.wiz = invalid : m.wizDlg = invalid : m.wizChoice = -1
    m.avatarMin = 1 : m.avatarMax = 15
    m.top.ObserveField("visible", "OnProfileVisible")
    m.dialogTimer = m.top.CreateChild("Timer")
    m.dialogTimer.duration = 0.15
    m.dialogTimer.repeat = false
    m.dialogTimer.ObserveField("fire", "OnProfileDialogTimer")
    m.pendingDlgAction = "" : m.pendingDlgArg = ""
    PraxiProfilesInitialize()
    SetVersionLabel()
    RefreshProfiles()
end sub

sub SetVersionLabel()
    if m.versionLabel = invalid then return
    ai = CreateObject("roAppInfo")
    m.versionLabel.text = "Versión " + ai.GetValue("major_version") + "." + ai.GetValue("minor_version") + "." + ai.GetValue("build_version")
end sub

sub OnProfileVisible(event as Object)
    if event.GetData() = true
        m.mode = "browse" : m.wiz = invalid
        RefreshProfiles()
        m.top.SetFocus(true)
    end if
end sub

sub RefreshProfiles()
    if m.grid = invalid then return
    m.profiles = PraxiProfileList()
    m.entries = []
    for each profile in m.profiles
        m.entries.Push(profile)
    end for
    if m.profiles.Count() < 6
        m.entries.Push({ id: "", name: "Crear perfil", type: "", avatar: 0, hasPin: false, isCreate: true })
    end if
    if m.cursor >= m.entries.Count() then m.cursor = m.entries.Count() - 1
    if m.cursor < 0 then m.cursor = 0
    BuildProfileCards()
    RefreshCards()
    if m.hint <> invalid
        m.hint.text = Tern(m.top.allowBack, "OK: entrar o crear   ·   *: administrar   ·   Atrás: volver", "OK: entrar o crear   ·   *: administrar")
    end if
end sub

sub BuildProfileCards()
    m.grid.RemoveChildren(m.grid.GetChildren(-1, 0))
    m.cards = []
    total = m.entries.Count()
    for i = 0 to total - 1
        row = Int(i / 3)
        firstInRow = row * 3
        rowCount = total - firstInRow
        if rowCount > 3 then rowCount = 3
        startX = Int((1920 - (rowCount * 500 + (rowCount - 1) * 30)) / 2)
        x = startX + (i mod 3) * 530
        y = 300 + row * 286
        entry = m.entries[i]
        group = m.grid.CreateChild("Group")
        group.translation = [x, y]
        ring = group.CreateChild("Rectangle")
        ring.translation = [-6, -6] : ring.width = 512 : ring.height = 262
        ring.color = "0x7FD1C7FF" : ring.visible = false
        bg = group.CreateChild("Rectangle")
        bg.width = 500 : bg.height = 250 : bg.color = "0x173F42E6"
        poster = group.CreateChild("Poster")
        poster.width = 148 : poster.height = 148 : poster.translation = [28, 50]
        poster.loadDisplayMode = "scaleToFit"
        plus = invalid
        if entry.isCreate = true
            plus = group.CreateChild("Label")
            plus.text = "+" : plus.translation = [28, 38] : plus.width = 148 : plus.height = 160
            plus.horizAlign = "center" : plus.vertAlign = "center" : plus.color = "0x7FD1C7FF"
            plus.font = ThemeFont(96, false)
        end if
        title = group.CreateChild("Label")
        title.translation = [200, 52] : title.width = 278 : title.height = 60
        title.color = "0xF8F5EEFF" : title.font = ThemeFont(34, true)
        subtitle = group.CreateChild("Label")
        subtitle.translation = [200, 116] : subtitle.width = 278 : subtitle.height = 48
        subtitle.color = "0xB9D3CEFF" : subtitle.font = ThemeFont(25, false)
        pin = group.CreateChild("Label")
        pin.translation = [200, 174] : pin.width = 278 : pin.height = 36
        pin.color = "0xFFD58AFF" : pin.font = ThemeFont(22, true)
        m.cards.Push({ group: group, ring: ring, bg: bg, poster: poster, plus: plus, title: title, subtitle: subtitle, pin: pin })
    end for
end sub

sub RefreshCards()
    creating = (m.mode = "create" and m.wiz <> invalid)
    for i = 0 to m.cards.Count() - 1
        card = m.cards[i] : entry = m.entries[i]
        focused = (i = m.cursor)
        card.ring.visible = focused
        card.bg.color = Tern(focused, "0x1D4E52EB", "0x173F42E6")
        card.group.scale = Tern(focused, [1.025, 1.025], [1.0, 1.0])
        card.group.opacity = Tern(focused, 1.0, 0.82)
        if entry.isCreate = true and creating
            card.poster.visible = true
            card.poster.uri = ProfileAvatarUri(m.avatarCursor)
            card.title.text = m.wiz.name
            card.subtitle.text = Tern(m.wiz.type = "kids", "Niño", "Adulto")
            card.pin.text = "Nuevo perfil"
            if card.plus <> invalid then card.plus.visible = false
        else if entry.isCreate = true
            card.poster.visible = false
            card.title.text = "Crear perfil" : card.subtitle.text = "Adulto o niño" : card.pin.text = "Hasta 6 perfiles"
            if card.plus <> invalid
                card.plus.visible = true
                card.plus.color = Tern(focused, "0x7FD1C7FF", "0x8FB0ABFF")
            end if
        else
            card.poster.visible = true
            avatar = entry.avatar
            if m.mode = "avatar" and entry.id = m.avatarProfileId then avatar = m.avatarCursor
            card.poster.uri = ProfileAvatarUri(avatar)
            card.title.text = entry.name
            card.subtitle.text = Tern(entry.type = "kids", "Niño", "Adulto")
            card.pin.text = Tern(entry.hasPin, "Protegido con PIN", "")
        end if
        card.title.color = Tern(focused, "0xF8F5EEFF", "0xB9D3CEFF")
    end for
end sub

function ProfileAvatarUri(index as Integer) as String
    if index < 1 or index > 30 then index = 1
    return "pkg:/images/profiles/avatar_" + Right("0" + index.ToStr(), 2) + ".png"
end function

function NextProfileAvatar(profileType as String) as Integer
    used = {}
    for each profile in PraxiProfileList()
        used[profile.avatar.ToStr()] = true
    end for
    first = PraxiAvatarFirst(profileType)
    for i = first to PraxiAvatarLast(profileType)
        if used[i.ToStr()] <> true then return i
    end for
    return first
end function

sub BeginCreate()
    if PraxiProfileList().Count() >= 6 then SetProfileStatus("Ya existen seis perfiles.") : return
    dlg = CreateObject("roSGNode", "StandardMessageDialog")
    if dlg = invalid then return
    dlg.title = "Crear perfil" : dlg.message = ["Selecciona el tipo de perfil. No se podrá cambiar después."]
    dlg.buttons = ["Adulto", "Niño", "Cancelar"]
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
    print "[ProfileScreen] buttonSelected=" + choice.ToStr()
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
    print "[ProfileScreen] wasClosed; buttonSelected=" + choice.ToStr()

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
    dlg = CreateObject("roSGNode", "KeyboardDialog")
    if dlg = invalid
        SetProfileStatus("No se pudo crear el teclado del perfil.")
        print "[ProfileScreen] ERROR: CreateObject KeyboardDialog devolvió invalid."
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
    dlg.ObserveField("text", "OnProfileNameText")
    dlg.ObserveField("buttonSelected", "OnProfileNameButton")
    dlg.ObserveField("wasClosed", "OnProfileNameClosed")
    scene = m.top.GetScene()
    if scene = invalid
        dlg.UnobserveField("text")
        dlg.UnobserveField("buttonSelected")
        dlg.UnobserveField("wasClosed")
        m.nameDlg = invalid
        m.namePurpose = "" : m.pendingName = ""
        SetProfileStatus("No se pudo abrir el teclado del perfil.")
        print "[ProfileScreen] ERROR: GetScene devolvió invalid al abrir KeyboardDialog."
        return
    end if
    scene.dialog = dlg
    print "[ProfileScreen] KeyboardDialog mostrado; propósito=" + purpose + "; texto inicial=" + dlg.text
end sub
sub OnProfileNameText(event as Object)
    dlg = event.GetRoSGNode()
    if dlg = invalid or m.nameDlg = invalid then return
    if not dlg.isSameNode(m.nameDlg) then return
    m.nameText = SafeProfileText(event.GetData())
    print "[ProfileScreen] KeyboardDialog text actualizado; longitud=" + m.nameText.Len().ToStr()
end sub
sub OnProfileNameButton(event as Object)
    dlg = event.GetRoSGNode()
    if dlg = invalid or m.nameDlg = invalid then return
    if not dlg.isSameNode(m.nameDlg) then return
    if m.nameButtonChoice <> -1 then return
    m.nameButtonChoice = event.GetData()
    m.nameSubmitted = (m.nameButtonChoice = 0)
    print "[ProfileScreen] KeyboardDialog buttonSelected=" + m.nameButtonChoice.ToStr()
    dlg.close = true
end sub
sub OnProfileNameClosed(event as Object)
    dlg = event.GetRoSGNode()
    if dlg = invalid or m.nameDlg = invalid then return
    if not dlg.isSameNode(m.nameDlg) then return
    if m.nameDialogClosed then return
    m.nameDialogClosed = true
    dlg.UnobserveField("text") : dlg.UnobserveField("buttonSelected") : dlg.UnobserveField("wasClosed")
    print "[ProfileScreen] KeyboardDialog wasClosed; enviado=" + m.nameSubmitted.ToStr() + "; longitud=" + m.nameText.Len().ToStr()
    m.nameDlg = invalid
    m.nameDialogClosed = false
    m.nameButtonChoice = -1
    name = m.nameText.Trim()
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
    buttons = ["Cambiar nombre", "Cambiar avatar"]
    if entry.type = "adult"
        buttons.Push(Tern(entry.hasPin, "Cambiar PIN", "Configurar PIN"))
        if entry.hasPin then buttons.Push("Quitar PIN")
    end if
    buttons.Push("Eliminar") : buttons.Push("Cancelar")
    dlg = CreateObject("roSGNode", "StandardMessageDialog")
    if dlg = invalid then return
    dlg.title = "Administrar perfil" : dlg.message = [entry.name + " · " + Tern(entry.type = "kids", "Niño", "Adulto")]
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
    else if profile.type = "adult" and choice = 2
        if profile.hasPin
            ScheduleProfileDialog("pinChangeVerify", profile.id)
        else
            ScheduleProfileDialog("pinConfig", profile.id)
        end if
    else if profile.type = "adult" and profile.hasPin and choice = 3
        ScheduleProfileDialog("pinRemove", profile.id)
    else if choice = Tern(profile.type = "adult", Tern(profile.hasPin, 4, 3), 2)
        ScheduleProfileDialog("delete", profile.id)
    end if
end sub

sub BeginAvatarChange(profile as Object)
    m.mode = "avatar" : m.avatarProfileId = profile.id
    m.avatarOriginal = profile.avatar : m.avatarCursor = profile.avatar
    m.avatarMin = PraxiAvatarFirst(profile.type) : m.avatarMax = PraxiAvatarLast(profile.type)
    SetProfileStatus("← / → cambiar avatar   ·   OK guardar   ·   Atrás cancelar")
    RefreshCards()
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
            SetProfileStatus("PIN incorrecto.")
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
    if not PraxiProfileSetActive(id)
        SetProfileStatus("No se pudo activar el perfil.")
        return
    end if
    m.top.choice = id
end sub

' Los diálogos que se abren desde el cierre de otro diálogo se difieren con un Timer:
' abrirlos dentro de wasClosed hace que Roku descarte el nuevo diálogo.
sub ScheduleProfileDialog(dlgAction as String, dlgArg as String)
    m.pendingDlgAction = dlgAction : m.pendingDlgArg = dlgArg
    m.dialogTimer.control = "stop"
    m.dialogTimer.control = "start"
end sub

sub OnProfileDialogTimer(event as Object)
    dlgAction = m.pendingDlgAction : dlgArg = m.pendingDlgArg
    m.pendingDlgAction = "" : m.pendingDlgArg = ""
    if dlgAction = "" then return
    print "[ProfileScreen] diálogo diferido; acción=" + dlgAction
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

' Asistente de creación: tipo → nombre → avatar → PIN (solo adulto) → guardar.
' Cancelar o Atrás en cualquier paso no guarda nada.
sub StartCreateWizard(profileType as String, name as String)
    if profileType <> "adult" and profileType <> "kids"
        CancelCreate("No se pudo crear el perfil.")
        return
    end if
    m.wiz = { type: profileType, name: name, avatar: 0, pinFirst: "" }
    m.mode = "create"
    m.avatarMin = PraxiAvatarFirst(profileType) : m.avatarMax = PraxiAvatarLast(profileType)
    m.avatarCursor = NextProfileAvatar(profileType)
    for i = 0 to m.entries.Count() - 1
        if m.entries[i].isCreate = true then m.cursor = i : exit for
    end for
    SetProfileStatus("← / → elegir avatar   ·   OK continuar   ·   Atrás cancelar")
    RefreshCards()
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

' Guarda el perfil ya con avatar y, si aplica, PIN. Si el PIN no se puede guardar,
' el perfil recién creado se elimina para no dejar un perfil a medias.
sub FinishCreate(pin as String)
    if m.wiz = invalid then return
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
    RefreshProfiles()
    CompleteProfileEntry(id)
end sub

sub CancelCreate(message as String)
    m.wiz = invalid : m.mode = "browse" : m.avatarProfileId = ""
    RefreshProfiles()
    SetProfileStatus(message)
end sub

sub WizardDialogFailed()
    if m.mode = "create" then CancelCreate("No se pudo mostrar el diálogo del perfil.")
end sub

sub SetProfileStatus(message as String)
    if m.status <> invalid then m.status.text = message
end sub
function SafeProfileText(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function

function onKeyEvent(key as String, press as Boolean) as Boolean
    if not press then return false
    if m.mode = "avatar" or m.mode = "create"
        if key = "left" or key = "right"
            m.avatarCursor = m.avatarCursor + Tern(key = "right", 1, -1)
            if m.avatarCursor > m.avatarMax then m.avatarCursor = m.avatarMin
            if m.avatarCursor < m.avatarMin then m.avatarCursor = m.avatarMax
            RefreshCards() : return true
        else if key = "OK"
            if m.mode = "create"
                ContinueCreateAfterAvatar()
            else
                profile = PraxiProfileRead(m.avatarProfileId)
                if profile <> invalid and PraxiProfileUpdate(profile.id, profile.name, m.avatarCursor)
                    SetProfileStatus("Avatar actualizado.")
                else
                    SetProfileStatus("No se pudo actualizar el avatar.")
                end if
                m.mode = "browse" : m.avatarProfileId = "" : RefreshProfiles()
            end if
            return true
        else if key = "back"
            if m.mode = "create"
                CancelCreate("Creación de perfil cancelada.")
            else
                m.mode = "browse" : m.avatarProfileId = "" : RefreshProfiles()
                SetProfileStatus("Cambio de avatar cancelado.")
            end if
            return true
        end if
        return true
    end if
    n = m.entries.Count()
    if n = 0 then return true
    i = m.cursor
    if key = "left"
        if (i mod 3) > 0 then m.cursor = i - 1
        RefreshCards() : return true
    else if key = "right"
        if (i mod 3) < 2 and i + 1 < n then m.cursor = i + 1
        RefreshCards() : return true
    else if key = "up"
        if i - 3 >= 0 then m.cursor = i - 3
        RefreshCards() : return true
    else if key = "down"
        if i + 3 < n then m.cursor = i + 3
        RefreshCards() : return true
    else if key = "options"
        OpenManageDialog() : return true
    else if key = "OK"
        if m.entries[i].isCreate = true then BeginCreate() else EnterProfile(m.entries[i].id)
        return true
    else if key = "back"
        if m.top.allowBack then m.top.action = "back" else SetProfileStatus("Selecciona o crea un perfil para continuar.")
        return true
    end if
    return false
end function
