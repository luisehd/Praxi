sub init()
    m.top.focusable = true
    m.grid = m.top.FindNode("profileGrid")
    m.titleLabel = m.top.FindNode("title")
    PickProfileTitle()
    m.track = m.top.FindNode("profileTrack")
    m.profileSlideAnimation = m.top.FindNode("profileSlideAnimation")
    m.profileSlideInterpolator = m.top.FindNode("profileSlideInterpolator")
    m.profileSliding = false : m.profileSlideTargetOffset = 0
    m.profileSlideTargetCursor = -1 : m.profileSlideBaseOffset = 0
    m.suppressProfileSlideStop = false
    m.returnProfileCursor = 0 : m.focusTransition = false
    m.preferredProfileId = ""
    if m.profileSlideAnimation <> invalid then m.profileSlideAnimation.ObserveField("state", "OnProfileSlideState")
    m.status = m.top.FindNode("status")
    m.pinError = m.top.FindNode("pinError")
    m.hint = m.top.FindNode("hint")
    m.versionLabel = m.top.FindNode("versionLabel")
    m.avatarOverlay = m.top.FindNode("avatarOverlay")
    m.avatarPickerGrid = m.top.FindNode("avatarPickerGrid")
    m.avatarPickerTitle = m.top.FindNode("avatarPickerTitle")
    m.avatarPickerHint = m.top.FindNode("avatarPickerHint")
    m.avatarItems = [] : m.avatarSelection = 0 : m.avatarGridObserved = false
    m.avatarPurpose = "" : m.avatarType = ""
    m.profiles = [] : m.entries = [] : m.cards = []
    m.cursor = 0 : m.profileOffset = 0 : m.mode = "browse"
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
    m.profilesInitialized = false
    SetVersionLabel()
end sub



sub OnProfileVisible(event as Object)
    if event.GetData() = true
        if m.profilesInitialized <> true
            PraxiProfilesInitialize()
            m.profilesInitialized = true
        end if
        if m.avatarOverlay <> invalid then m.avatarOverlay.visible = false
        m.mode = "browse" : m.wiz = invalid
        RefreshProfiles()
        PickProfileTitle()
        m.top.SetFocus(true)
    else
        if m.dialogTimer <> invalid then m.dialogTimer.control = "stop"
        if m.profileSlideAnimation <> invalid then m.profileSlideAnimation.control = "stop"
        if m.cards <> invalid
            for each card in m.cards
                if card.focusAnimation <> invalid then card.focusAnimation.control = "stop"
            end for
        end if
        m.profileSliding = false
        m.focusTransition = false
        m.pendingDlgAction = "" : m.pendingDlgArg = ""
    end if
end sub



















' Roku no tiene contorno de texto en Label: el borde se dibuja con copias del mismo texto
' desplazadas 1 px en las ocho direcciones, colocadas detrás de la etiqueta principal.













' Los diálogos que se abren desde el cierre de otro diálogo se difieren con un Timer:
' abrirlos dentro de wasClosed hace que Roku descarte el nuevo diálogo.


' Asistente de creación: tipo → nombre → avatar → PIN (solo adulto) → guardar.
' Cancelar o Atrás en cualquier paso no guarda nada.


' Cuadrícula de avatares: 5 columnas × 2 filas visibles, desplazamiento vertical animado.
' El MarkupGrid recorta las filas fuera de su área y gestiona el foco y el desplazamiento.











' Guarda el perfil ya con avatar y, si aplica, PIN. Si el PIN no se puede guardar,
' el perfil recién creado se elimina para no dejar un perfil a medias.





function onKeyEvent(key as String, press as Boolean) as Boolean
    if not press then return false
    if m.avatarOverlay <> invalid and m.avatarOverlay.visible
        ' Izquierda, derecha, arriba y abajo los gestiona la cuadrícula; aquí solo se bloquean.
        if key = "left" or key = "right" or key = "up" or key = "down"
            return true
        else if key = "OK"
            SelectAvatarFromPicker() : return true
        else if key = "back"
            CancelAvatarPicker() : return true
        end if
        return true
    end if
    profileCount = m.profiles.Count() : total = m.entries.Count()
    if total = 0 then return true
    i = m.cursor : createIndex = profileCount
    if m.profileSliding and m.profileSlideTargetCursor >= 0 then i = m.profileSlideTargetCursor
    if key = "left"
        if i = createIndex and profileCount > 0
            MoveProfileCursor(profileCount - 1)
        else if i > 0 and i < profileCount
            MoveProfileCursor(i - 1)
        end if
        return true
    else if key = "right"
        if i < profileCount - 1
            MoveProfileCursor(i + 1)
        end if
        return true
    else if key = "up"
        if i = createIndex and profileCount > 0
            m.cursor = m.returnProfileCursor
            if m.cursor < 0 then m.cursor = 0
            if m.cursor >= profileCount then m.cursor = profileCount - 1
            UpdateProfileWindow()
            ApplyProfileFocus(m.cursor)
        else
            RefreshCards()
        end if
        return true
    else if key = "down"
        if i < profileCount and createIndex < total
            m.returnProfileCursor = i
            ApplyCreateProfileFocus()
        else
            RefreshCards()
        end if
        return true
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
