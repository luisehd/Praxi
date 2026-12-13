sub init()
    m.top.focusable = true
    m.grid = m.top.FindNode("profileGrid")
    m.titleLabel = m.top.FindNode("title")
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
    m.avatarItems = [] : m.avatarSelection = 0 : m.avatarOffsetRow = 0 : m.avatarTiles = invalid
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
    PraxiProfilesInitialize()
    SetVersionLabel()
    RefreshProfiles()
end sub

sub PickProfileTitle()
    frases = [
        "¿Quién se apunta a ver algo?",
        "¿Quién anda de ánimo para una peli?",
        "¿Quién anda con ganas de maratonear?",
        "¿Quién trae ganas de peli?",
        "¿Quién se pone cómodo hoy?",
        "¿Quién se queda a ver algo?",
        "¿Quién tiene la pantalla libre?",
        "¿Quién se apunta al maratón?",
        "¿Quién se acomoda en el sillón?",
        "¿Quién va a elegir la peli?",
        "¿Quién propone la de hoy?",
        "¿Quién se avienta una peli?",
        "¿Quién quiere pasar un buen rato?",
        "¿Quién se apunta a una de acción?",
        "¿Quién se apunta al cine en casa?"
    ]
    Rnd(0)
    idx = Rnd(frases.Count()) - 1
    if m.titleLabel <> invalid then m.titleLabel.text = frases[idx]
end sub

sub SetVersionLabel()
    if m.versionLabel = invalid then return
    ai = CreateObject("roAppInfo")
    m.versionLabel.text = "Versión " + ai.GetValue("major_version") + "." + ai.GetValue("minor_version") + "." + ai.GetValue("build_version")
end sub

sub OnProfileVisible(event as Object)
    if event.GetData() = true
        if m.avatarOverlay <> invalid then m.avatarOverlay.visible = false
        m.mode = "browse" : m.wiz = invalid
        RefreshProfiles()
        PickProfileTitle()
        m.top.SetFocus(true)
    end if
end sub

sub RefreshProfiles()
    if m.grid = invalid or m.track = invalid then return
    m.profileSliding = false : m.profileSlideTargetCursor = -1
    m.profileSlideBaseOffset = m.profileOffset : m.suppressProfileSlideStop = false
    if m.profileSlideAnimation <> invalid then m.profileSlideAnimation.control = "stop"
    m.track.translation = [0, 0]
    selectedProfileId = m.preferredProfileId
    if selectedProfileId = "" and m.cursor >= 0 and m.cursor < m.profiles.Count()
        selectedProfileId = m.profiles[m.cursor].id
    end if
    m.preferredProfileId = ""
    m.profiles = OrderProfilesForDisplay(PraxiProfileList())
    m.entries = []
    for each profile in m.profiles
        m.entries.Push(profile)
    end for
    if selectedProfileId <> ""
        for i = 0 to m.profiles.Count() - 1
            if m.profiles[i].id = selectedProfileId
                m.cursor = i
                exit for
            end if
        end for
    end if
    if m.profiles.Count() < 6
        m.entries.Push({ id: "", name: "Crear perfil", type: "", avatar: 0, hasPin: false, isCreate: true })
    end if
    if m.cursor >= m.entries.Count() then m.cursor = m.entries.Count() - 1
    if m.cursor < 0 then m.cursor = 0
    UpdateProfileWindow()
    BuildProfileCards()
    RefreshCards()
    UpdateProfileHint()
end sub

sub UpdateProfileHint()
    if m.hint = invalid then return
    profileCount = m.profiles.Count()
    i = m.cursor
    if m.profileSliding and m.profileSlideTargetCursor >= 0 then i = m.profileSlideTargetCursor
    hint = []
    if profileCount = 0 or i >= profileCount
        hint = AppendProfileHint(hint, "OK : Crear")
        if profileCount > 0
            hint = AppendProfileHint(hint, "↑: Volver al perfil")
        end if
    else
        hint = AppendProfileHint(hint, "OK : Entrar")
        if m.entries.Count() > profileCount then hint = AppendProfileHint(hint, "↓: Crear perfil")
        if m.top.allowBack then hint = AppendProfileHint(hint, "Atrás : Volver")
        hint = AppendProfileHint(hint, "asterisco: Administrar")
    end if
    if (profileCount = 0 or i >= profileCount) and m.top.allowBack then
        hint = AppendProfileHint(hint, "Atrás : Volver")
    end if
    RenderProfileHint(m.hint, hint, 1920, 44, 48, 30)
end sub

function AppendProfileHint(hint as Object, action as String) as Object
    if hint = invalid then hint = []
    hint.Push(action)
    return hint
end function

' Texto que acompaña al símbolo: incluye los dos puntos (": Acción"), igual que las demás teclas.
function SymbolDescription(action as String, prefix as String, separator as Integer) as String
    return Mid(action, separator)
end function

function ProfileHintMeasuredWidth(label as Object) as Float
    if label = invalid then return 0.0
    bounds = label.BoundingRect()
    if bounds = invalid then return 0.0
    measuredWidth = bounds.width
    if measuredWidth < 0 then measuredWidth = 0.0
    return measuredWidth
end function

sub RenderProfileHint(container as Object, actions as Object, totalWidth as Integer, height as Integer, iconSize as Integer, textSize as Integer)
    if container = invalid then return
    container.RemoveChildren(container.GetChildren(-1, 0))
    if actions = invalid or actions.Count() = 0 then return

    symbolColumnW = iconSize - 18
    symbolGap = 6
    symbolLift = 3
    itemNodes = []
    itemWidths = []
    itemGaps = []
    contentWidth = 0.0
    totalGapWidth = 0.0

    ' Construye cada grupo y mide sus etiquetas con la fuente real antes de calcular el centrado.
    for each action in actions
        separator = Instr(1, action, ":")
        prefix = ""
        if separator > 0 then prefix = Left(action, separator - 1)
        isSymbol = (prefix = "↑" or prefix = "↓" or prefix = "asterisco")
        item = container.CreateChild("Group")
        itemNodes.Push(item)
        itemWidth = 0.0

        if isSymbol
            descriptionText = SymbolDescription(action, prefix, separator)

            if prefix = "asterisco"
                ' Asterisco como imagen de tres barras cruzadas en el centro exacto de su columna.
                starSize = iconSize - 20
                star = item.CreateChild("Poster")
                star.uri = "pkg:/images/profiles/legend_asterisk.png"
                star.width = starSize : star.height = starSize
                star.translation = [(symbolColumnW - starSize) / 2.0, (height - starSize) / 2.0 - symbolLift]
                star.loadDisplayMode = "scaleToFit"
                star.blendColor = "0x8FB0ABFF"
            else
                ' Flecha como imagen centrada en su columna; no depende de la métrica de la fuente.
                arrowSize = iconSize - 16
                arrow = item.CreateChild("Poster")
                arrow.uri = Tern(prefix = "↑", "pkg:/images/profiles/legend_arrow_up.png", "pkg:/images/profiles/legend_arrow_down.png")
                arrow.width = arrowSize : arrow.height = arrowSize
                arrow.translation = [(symbolColumnW - arrowSize) / 2.0, (height - arrowSize) / 2.0 - symbolLift]
                arrow.loadDisplayMode = "scaleToFit"
                arrow.blendColor = "0x8FB0ABFF"
            end if

            description = item.CreateChild("Label")
            description.translation = [symbolColumnW + symbolGap, 0]
            description.width = 0 : description.height = height
            description.wrap = false
            description.horizAlign = "left" : description.vertAlign = "center"
            description.color = "0x8FB0ABFF" : description.font = ThemeFont(textSize, false)
            description.text = descriptionText
            itemWidth = symbolColumnW + symbolGap + ProfileHintMeasuredWidth(description)
        else
            ' La tecla (antes de los dos puntos) va en negrita y la acción en texto regular.
            keyText = action
            restText = ""
            if separator > 0
                keyText = Left(action, separator - 1)
                restText = Mid(action, separator)
            end if

            keyLabel = item.CreateChild("Label")
            keyLabel.translation = [0, 0] : keyLabel.width = 0 : keyLabel.height = height
            keyLabel.wrap = false
            keyLabel.horizAlign = "left" : keyLabel.vertAlign = "center"
            keyLabel.color = "0x8FB0ABFF" : keyLabel.font = ThemeFont(textSize, true)
            keyLabel.text = keyText
            keyWidth = ProfileHintMeasuredWidth(keyLabel)
            itemWidth = keyWidth

            if restText <> ""
                restLabel = item.CreateChild("Label")
                restLabel.translation = [keyWidth, 0] : restLabel.width = 0 : restLabel.height = height
                restLabel.wrap = false
                restLabel.horizAlign = "left" : restLabel.vertAlign = "center"
                restLabel.color = "0x8FB0ABFF" : restLabel.font = ThemeFont(textSize, false)
                restLabel.text = restText
                itemWidth = itemWidth + ProfileHintMeasuredWidth(restLabel)
            end if
        end if

        if itemWidth < 1 then itemWidth = 1.0
        itemWidths.Push(itemWidth)
        contentWidth = contentWidth + itemWidth
    end for

    if actions.Count() > 1
        for i = 0 to actions.Count() - 2
            nextAction = actions[i + 1]
            nextSeparator = Instr(1, nextAction, ":")
            nextPrefix = ""
            if nextSeparator > 0 then nextPrefix = Left(nextAction, nextSeparator - 1)
            gap = 40
            if nextPrefix = "asterisco" then gap = 40
            itemGaps.Push(gap)
            totalGapWidth = totalGapWidth + gap
        end for
    end if

    rowWidth = contentWidth + totalGapWidth
    startX = (totalWidth - rowWidth) / 2.0
    if startX < 0 then startX = 0
    cursorX = startX
    for i = 0 to itemNodes.Count() - 1
        itemNodes[i].translation = [cursorX, 0]
        cursorX = cursorX + itemWidths[i]
        if i < itemGaps.Count() then cursorX = cursorX + itemGaps[i]
    end for
end sub

function OrderProfilesForDisplay(sourceProfiles as Object) as Object
    ordered = []
    if sourceProfiles = invalid then return ordered
    for each profile in sourceProfiles
        if profile.type = "kids" then ordered.Push(profile)
    end for
    for each profile in sourceProfiles
        if profile.type <> "kids" then ordered.Push(profile)
    end for
    return ordered
end function

sub BuildProfileCards()
    for each child in m.grid.GetChildren(-1, 0)
        if child.id <> "profileTrack" then m.grid.RemoveChild(child)
    end for
    m.track.RemoveChildren(m.track.GetChildren(-1, 0))
    m.track.translation = [0, 0]
    m.cards = []
    m.leftArrow = invalid : m.rightArrow = invalid
    profileCount = m.profiles.Count()

    ' La fila de perfiles vive en un track independiente para desplazarla sin mover el acceso Crear perfil ni las flechas.
    for i = 0 to profileCount - 1
        slot = i - m.profileOffset
        x = 250 + slot * 500 : y = 300
        group = m.track.CreateChild("Group")
        group.id = "profileCard" + i.ToStr()
        group.translation = [x, y] : group.scaleRotateCenter = [210, 185]

        ' Halo de foco: va detrás del avatar (se crea primero) y solo aparece con el foco.
        halo = group.CreateChild("Poster")
        halo.id = "profileHalo" + i.ToStr()
        halo.uri = "pkg:/images/profiles/focus_halo.png"
        halo.translation = [-149, -147] : halo.width = 718 : halo.height = 718
        halo.loadDisplayMode = "scaleToFit"
        halo.opacity = 0.0

        ' Segunda capa del destello para aumentar su intensidad sin modificar la imagen base.
        haloBoost = group.CreateChild("Poster")
        haloBoost.id = "profileHaloBoost" + i.ToStr()
        haloBoost.uri = "pkg:/images/profiles/focus_halo.png"
        haloBoost.translation = [-149, -147] : haloBoost.width = 718 : haloBoost.height = 718
        haloBoost.loadDisplayMode = "scaleToFit"
        haloBoost.opacity = 0.0

        ' Borde ligero del nombre: las copias quedan detrás de la etiqueta principal.
        titleBorders = CreateProfileTextOutline(group, [0, 440], 420, 60, "center", "center", ThemeFont(46, true))

        title = group.CreateChild("Label")
        title.id = "profileCardTitle" + i.ToStr()
        title.translation = [0, 440] : title.width = 420 : title.height = 60
        title.horizAlign = "center" : title.vertAlign = "center"
        title.color = "0xF8F5EEFF" : title.font = ThemeFont(46, true)

        focusAnimation = m.grid.CreateChild("Animation")
        focusAnimation.duration = 0.50 : focusAnimation.repeat = false : focusAnimation.easeFunction = "outCubic"
        focusAnimation.ObserveField("state", "OnProfileFocusAnimationState")
        focusScaleInterpolator = focusAnimation.CreateChild("Vector2DFieldInterpolator")
        focusScaleInterpolator.key = [0.0, 1.0]
        focusScaleInterpolator.fieldToInterp = group.id + ".scale"
        focusOpacityInterpolator = focusAnimation.CreateChild("FloatFieldInterpolator")
        focusOpacityInterpolator.key = [0.0, 1.0]
        focusOpacityInterpolator.fieldToInterp = group.id + ".opacity"
        focusColorInterpolator = focusAnimation.CreateChild("ColorFieldInterpolator")
        focusColorInterpolator.key = [0.0, 1.0]
        focusColorInterpolator.fieldToInterp = title.id + ".color"
        focusHaloInterpolator = focusAnimation.CreateChild("FloatFieldInterpolator")
        focusHaloInterpolator.key = [0.0, 1.0]
        focusHaloInterpolator.fieldToInterp = halo.id + ".opacity"
        focusHaloBoostInterpolator = focusAnimation.CreateChild("FloatFieldInterpolator")
        focusHaloBoostInterpolator.key = [0.0, 1.0]
        focusHaloBoostInterpolator.fieldToInterp = haloBoost.id + ".opacity"

        poster = group.CreateChild("Poster")
        poster.translation = [-70, 0] : poster.width = 560 : poster.height = 424
        poster.loadDisplayMode = "scaleToFit"
        poster.loadWidth = 560 : poster.loadHeight = 424

        ' Borde ligero del tipo y PIN: mismo criterio que el nombre.
        infoBorders = CreateProfileTextOutline(group, [0, 502], 420, 40, "center", "center", ThemeFont(26, false))

        info = group.CreateChild("Label")
        info.translation = [0, 502] : info.width = 420 : info.height = 40
        info.horizAlign = "center" : info.vertAlign = "center"
        info.color = "0xB9D3CEFF" : info.font = ThemeFont(26, false)

        m.cards.Push({ group: group, poster: poster, title: title, info: info, titleBorders: titleBorders, infoBorders: infoBorders, halo: halo, haloBoost: haloBoost, focusHaloInterpolator: focusHaloInterpolator, focusHaloBoostInterpolator: focusHaloBoostInterpolator, focusAnimation: focusAnimation, focusScaleInterpolator: focusScaleInterpolator, focusOpacityInterpolator: focusOpacityInterpolator, focusColorInterpolator: focusColorInterpolator, focusAnimating: false, isCreate: false, layout: "profile" })
    end for

    if profileCount < 6
        group = m.grid.CreateChild("Group")
        plus = invalid : title = invalid : circle = invalid
        if profileCount = 0
            group.translation = [760, 345] : group.scaleRotateCenter = [200, 150]
            circle = group.CreateChild("Rectangle")
            circle.translation = [100, 0] : circle.width = 200 : circle.height = 200
            circle.color = "0x1D4E52FF"
            circleEffect = group.CreateChild("Effect")
            if circleEffect <> invalid then circleEffect.borderRadius = [100, 100, 100, 100] : circle.effect = circleEffect
            plusH = group.CreateChild("Rectangle")
            plusH.translation = [168, 97] : plusH.width = 64 : plusH.height = 6
            plusH.color = "0x7FD1C7FF"
            plusV = group.CreateChild("Rectangle")
            plusV.translation = [197, 68] : plusV.width = 6 : plusV.height = 64
            plusV.color = "0x7FD1C7FF"
            title = group.CreateChild("Label")
            title.text = "Crear perfil" : title.translation = [0, 220] : title.width = 400 : title.height = 58
            title.horizAlign = "center" : title.vertAlign = "center"
            title.color = "0xF8F5EEFF" : title.font = ThemeFont(42, true)
            layout = "empty"
        else
            group.translation = [80, 900] : group.scaleRotateCenter = [190, 39]
            circle = group.CreateChild("Rectangle")
            circle.translation = [0, 0] : circle.width = 78 : circle.height = 78
            circle.color = "0x1D4E52FF"
            circleEffect = group.CreateChild("Effect")
            if circleEffect <> invalid then circleEffect.borderRadius = [39, 39, 39, 39] : circle.effect = circleEffect
            plusH = group.CreateChild("Rectangle")
            plusH.translation = [24, 36] : plusH.width = 30 : plusH.height = 6
            plusH.color = "0x7FD1C7FF"
            plusV = group.CreateChild("Rectangle")
            plusV.translation = [36, 24] : plusV.width = 6 : plusV.height = 30
            plusV.color = "0x7FD1C7FF"
            title = group.CreateChild("Label")
            title.text = "Crear perfil" : title.translation = [100, 4] : title.width = 300 : title.height = 78
            title.vertAlign = "center"
            title.color = "0xF8F5EEFF" : title.font = ThemeFont(32, true)
            layout = "compact"
        end if
        group.id = "createProfileCard"
        group.opacity = 0.60
        plusH.id = "createProfilePlusH"
        plusV.id = "createProfilePlusV"
        title.id = "createProfileTitle"

        focusAnimation = m.grid.CreateChild("Animation")
        focusAnimation.duration = 0.50 : focusAnimation.repeat = false : focusAnimation.easeFunction = "outCubic"
        focusAnimation.ObserveField("state", "OnProfileFocusAnimationState")
        focusScaleInterpolator = focusAnimation.CreateChild("Vector2DFieldInterpolator")
        focusScaleInterpolator.key = [0.0, 1.0]
        focusScaleInterpolator.fieldToInterp = group.id + ".scale"
        focusOpacityInterpolator = focusAnimation.CreateChild("FloatFieldInterpolator")
        focusOpacityInterpolator.key = [0.0, 1.0]
        focusOpacityInterpolator.fieldToInterp = group.id + ".opacity"
        focusPlusHColorInterpolator = focusAnimation.CreateChild("ColorFieldInterpolator")
        focusPlusHColorInterpolator.key = [0.0, 1.0]
        focusPlusHColorInterpolator.fieldToInterp = plusH.id + ".color"
        focusPlusVColorInterpolator = focusAnimation.CreateChild("ColorFieldInterpolator")
        focusPlusVColorInterpolator.key = [0.0, 1.0]
        focusPlusVColorInterpolator.fieldToInterp = plusV.id + ".color"
        focusTitleColorInterpolator = focusAnimation.CreateChild("ColorFieldInterpolator")
        focusTitleColorInterpolator.key = [0.0, 1.0]
        focusTitleColorInterpolator.fieldToInterp = title.id + ".color"

        m.cards.Push({ group: group, circle: circle, plusH: plusH, plusV: plusV, title: title, focusAnimation: focusAnimation, focusScaleInterpolator: focusScaleInterpolator, focusOpacityInterpolator: focusOpacityInterpolator, focusPlusHColorInterpolator: focusPlusHColorInterpolator, focusPlusVColorInterpolator: focusPlusVColorInterpolator, focusTitleColorInterpolator: focusTitleColorInterpolator, focusAnimating: false, isCreate: true, layout: layout })
    end if

    if profileCount > 3
        m.leftArrow = m.grid.CreateChild("Label")
        m.leftArrow.translation = [95, 467] : m.leftArrow.width = 75 : m.leftArrow.height = 90
        m.leftArrow.text = "‹" : m.leftArrow.horizAlign = "center" : m.leftArrow.vertAlign = "center"
        m.leftArrow.color = "0x7FD1C7FF" : m.leftArrow.font = ThemeFont(76, true)
        m.rightArrow = m.grid.CreateChild("Label")
        m.rightArrow.translation = [1750, 467] : m.rightArrow.width = 75 : m.rightArrow.height = 90
        m.rightArrow.text = "›" : m.rightArrow.horizAlign = "center" : m.rightArrow.vertAlign = "center"
        m.rightArrow.color = "0x7FD1C7FF" : m.rightArrow.font = ThemeFont(76, true)
    end if
end sub

function GetProfileWindowOffsetForCursor(cursor as Integer) as Integer
    profileCount = m.profiles.Count()
    maxOffset = profileCount - 3
    if maxOffset < 0 then maxOffset = 0
    nextOffset = cursor - 1
    if nextOffset < 0 then nextOffset = 0
    if nextOffset > maxOffset then nextOffset = maxOffset
    return nextOffset
end function

function GetProfileWindowOffset() as Integer
    return GetProfileWindowOffsetForCursor(m.cursor)
end function

sub UpdateProfileWindow()
    m.profileOffset = GetProfileWindowOffset()
end sub

sub MoveProfileCursor(nextCursor as Integer)
    if nextCursor < 0 or nextCursor >= m.profiles.Count() then return
    if nextCursor = m.cursor and not m.profileSliding then return
    targetOffset = GetProfileWindowOffsetForCursor(nextCursor)
    if m.profileSliding or targetOffset <> m.profileOffset
        StartProfileSlide(nextCursor, targetOffset)
    else
        ApplyProfileFocus(nextCursor)
    end if
end sub

sub StartProfileSlide(nextCursor as Integer, targetOffset as Integer)
    if m.track = invalid or m.profileSlideAnimation = invalid or m.profileSlideInterpolator = invalid
        m.profileOffset = targetOffset
        m.profileSliding = false
        ApplyProfileFocus(nextCursor)
        return
    end if
    if not m.profileSliding
        m.profileSlideBaseOffset = m.profileOffset
    else
        m.suppressProfileSlideStop = true
        m.profileSlideAnimation.control = "stop"
    end if
    currentX = m.track.translation[0]
    baseOffset = m.profileSlideBaseOffset
    firstVisible = baseOffset
    lastVisible = baseOffset + 2
    if targetOffset < firstVisible then firstVisible = targetOffset
    if targetOffset + 2 > lastVisible then lastVisible = targetOffset + 2
    for i = 0 to m.profiles.Count() - 1
        card = m.cards[i]
        slot = i - baseOffset
        card.group.translation = [250 + slot * 500, 300]
        card.group.visible = (i >= firstVisible and i <= lastVisible)
    end for
    targetX = (baseOffset - targetOffset) * 500.0
    m.profileSlideTargetOffset = targetOffset
    m.profileSlideTargetCursor = nextCursor
    m.profileSliding = true
    RefreshCards()
    m.profileSlideInterpolator.keyValue = [[currentX, 0.0], [targetX, 0.0]]
    m.profileSlideAnimation.control = "start"
    ' El foco comienza en el mismo cuadro que el desplazamiento del track.
    ApplyProfileFocus(nextCursor)
end sub

sub ApplyProfileFocus(nextCursor as Integer)
    if nextCursor < 0 or nextCursor >= m.profiles.Count() then return
    if nextCursor <> m.cursor then SetProfilePinError("")
    m.cursor = nextCursor
    m.focusTransition = true
    RefreshCards()
    m.focusTransition = false
    for i = 0 to m.profiles.Count() - 1
        AnimateProfileCardFocus(m.cards[i], i = m.cursor)
    end for
    RefreshCreateCardFocus()
    UpdateProfileHint()
end sub

sub AnimateProfileCardFocus(card as Object, focused as Boolean)
    if card = invalid or card.group = invalid then return
    targetScale = Tern(focused, [1.06, 1.06], [0.9, 0.9])
    targetOpacity = Tern(focused, 1.0, 0.60)
    targetHalo = Tern(focused, 1.0, 0.0)
    targetColor = Tern(focused, &hF8F5EEFF, &hB9D3CEFF)
    if card.focusAnimation = invalid or card.focusScaleInterpolator = invalid or card.focusOpacityInterpolator = invalid or card.focusColorInterpolator = invalid or card.focusHaloInterpolator = invalid
        card.group.scale = targetScale
        card.group.opacity = targetOpacity
        card.title.color = Tern(focused, "0xF8F5EEFF", "0xB9D3CEFF")
        if card.halo <> invalid then card.halo.opacity = targetHalo
        if card.haloBoost <> invalid then card.haloBoost.opacity = targetHalo
        return
    end if
    startScale = card.group.scale
    startOpacity = card.group.opacity
    startColor = card.title.color
    startHalo = card.halo.opacity
    startHaloBoost = card.haloBoost.opacity
    card.focusAnimation.control = "stop"
    card.focusScaleInterpolator.keyValue = [startScale, targetScale]
    card.focusOpacityInterpolator.keyValue = [startOpacity, targetOpacity]
    card.focusColorInterpolator.keyValue = [startColor, targetColor]
    card.focusHaloInterpolator.keyValue = [startHalo, targetHalo]
    card.focusHaloBoostInterpolator.keyValue = [startHaloBoost, targetHalo]
    card.focusAnimating = true
    card.focusAnimation.control = "start"
end sub

sub OnProfileFocusAnimationState(event as Object)
    animationNode = event.GetRoSGNode()
    if animationNode = invalid then return
    for each card in m.cards
        if card.focusAnimation <> invalid and card.focusAnimation.isSameNode(animationNode)
            card.focusAnimating = (animationNode.state = "running")
            return
        end if
    end for
end sub

sub ApplyCreateProfileFocus()
    SetProfilePinError("")
    m.cursor = m.profiles.Count()
    m.focusTransition = true
    RefreshCards()
    m.focusTransition = false
    for i = 0 to m.profiles.Count() - 1
        AnimateProfileCardFocus(m.cards[i], false)
    end for
    RefreshCreateCardFocus()
    UpdateProfileHint()
end sub

sub RefreshCreateCardFocus()
    for each card in m.cards
        if card.isCreate
            focused = (m.cursor = m.profiles.Count())
            AnimateCreateProfileCardFocus(card, focused)
        end if
    end for
end sub

sub AnimateCreateProfileCardFocus(card as Object, focused as Boolean)
    if card = invalid or card.group = invalid then return
    targetScale = Tern(focused, [1.06, 1.06], [1.0, 1.0])
    targetOpacity = Tern(focused, 1.0, 0.60)
    targetPlusColor = Tern(focused, &h7FD1C7FF, &h8FB0ABFF)
    targetTitleColor = Tern(focused, &hF8F5EEFF, &hB9D3CEFF)

    if card.focusAnimation = invalid or card.focusScaleInterpolator = invalid or card.focusOpacityInterpolator = invalid or card.focusPlusHColorInterpolator = invalid or card.focusPlusVColorInterpolator = invalid or card.focusTitleColorInterpolator = invalid
        card.group.scale = targetScale
        card.group.opacity = targetOpacity
        if card.plusH <> invalid then card.plusH.color = targetPlusColor
        if card.plusV <> invalid then card.plusV.color = targetPlusColor
        if card.title <> invalid then card.title.color = targetTitleColor
        return
    end if

    startScale = card.group.scale
    startOpacity = card.group.opacity
    startPlusHColor = card.plusH.color
    startPlusVColor = card.plusV.color
    startTitleColor = card.title.color
    card.focusAnimation.control = "stop"
    card.focusScaleInterpolator.keyValue = [startScale, targetScale]
    card.focusOpacityInterpolator.keyValue = [startOpacity, targetOpacity]
    card.focusPlusHColorInterpolator.keyValue = [startPlusHColor, targetPlusColor]
    card.focusPlusVColorInterpolator.keyValue = [startPlusVColor, targetPlusColor]
    card.focusTitleColorInterpolator.keyValue = [startTitleColor, targetTitleColor]
    card.focusAnimating = true
    card.focusAnimation.control = "start"
end sub

sub OnProfileSlideState(event as Object)
    state = event.GetData()
    if m.suppressProfileSlideStop
        if state = "running" then m.suppressProfileSlideStop = false
        return
    end if
    if state = "stopped" and m.profileSliding
        m.track.translation = [0, 0]
        m.profileOffset = m.profileSlideTargetOffset
        nextCursor = m.profileSlideTargetCursor
        m.profileSliding = false
        m.profileSlideTargetCursor = -1
        m.profileSlideBaseOffset = m.profileOffset
        ' La selección ya se animó junto con el track; aquí solo se asienta la ventana.
        RefreshCards()
    end if
end sub

sub RefreshCards()
    profileCount = m.profiles.Count()
    maxOffset = profileCount - 3
    if maxOffset < 0 then maxOffset = 0
    if m.profileOffset > maxOffset then m.profileOffset = maxOffset
    if m.profileOffset < 0 then m.profileOffset = 0

    for i = 0 to m.cards.Count() - 1
        card = m.cards[i] : focused = (i = m.cursor)
        if card.isCreate
            card.group.visible = true
            if not m.focusTransition and not card.focusAnimating
                card.group.scale = Tern(focused, [1.06, 1.06], [1.0, 1.0])
                card.group.opacity = Tern(focused, 1.0, 0.60)
                plusColor = Tern(focused, "0x7FD1C7FF", "0x8FB0ABFF")
                if card.plusH <> invalid then card.plusH.color = plusColor
                if card.plusV <> invalid then card.plusV.color = plusColor
                if card.title <> invalid then card.title.color = Tern(focused, "0xF8F5EEFF", "0xB9D3CEFF")
            end if
        else
            if not m.profileSliding
                slot = i - m.profileOffset
                card.group.visible = (slot >= 0 and slot < 3)
                if card.group.visible then card.group.translation = [250 + slot * 500, 300]
            end if
            if card.group.visible then card.group.scaleRotateCenter = [210, 185]
            if not m.focusTransition and not card.focusAnimating
                card.group.scale = Tern(focused, [1.06, 1.06], [0.9, 0.9])
                card.group.opacity = Tern(focused, 1.0, 0.60)
                if card.halo <> invalid then card.halo.opacity = Tern(focused, 1.0, 0.0)
                if card.haloBoost <> invalid then card.haloBoost.opacity = Tern(focused, 1.0, 0.0)
                card.title.color = Tern(focused, "0xF8F5EEFF", "0xB9D3CEFF")
            end if
            entry = m.entries[i]
            if card.halo <> invalid then card.halo.blendColor = Tern(entry.type = "kids", "0xFFD58AFF", "0x7FD1C7FF")
            if card.haloBoost <> invalid then card.haloBoost.blendColor = Tern(entry.type = "kids", "0xFFD58AFF", "0xA6FFF2FF")
            avatar = entry.avatar
            if m.mode = "avatar" and entry.id = m.avatarProfileId then avatar = m.avatarCursor
            card.poster.uri = ProfileAvatarUri(avatar)
            card.title.text = entry.name
            SetProfileOutlineText(card.titleBorders, entry.name)
            infoText = Tern(entry.type = "kids", "Infantil", "Adulto") + Tern(entry.hasPin, " · PIN", "")
            card.info.text = infoText
            SetProfileOutlineText(card.infoBorders, infoText)
            card.info.color = "0xB9D3CEFF"
        end if
    end for
    if m.leftArrow <> invalid then m.leftArrow.visible = (m.profileOffset > 0)
    if m.rightArrow <> invalid then m.rightArrow.visible = (m.profileOffset + 3 < profileCount)
end sub

' Roku no tiene contorno de texto en Label: el borde se dibuja con copias del mismo texto
' desplazadas 1 px en las ocho direcciones, colocadas detrás de la etiqueta principal.
function CreateProfileTextOutline(container as Object, origin as Object, boxWidth as Integer, boxHeight as Integer, horizAlign as String, vertAlign as String, labelFont as Object) as Object
    outlineColor = "0x0D242AFF"
    offsets = [[-1, -1], [0, -1], [1, -1], [-1, 0], [1, 0], [-1, 1], [0, 1], [1, 1]]
    outlineLabels = []
    for each offset in offsets
        outlineLabel = container.CreateChild("Label")
        outlineLabel.translation = [origin[0] + offset[0], origin[1] + offset[1]]
        outlineLabel.width = boxWidth : outlineLabel.height = boxHeight
        outlineLabel.horizAlign = horizAlign : outlineLabel.vertAlign = vertAlign
        outlineLabel.color = outlineColor : outlineLabel.font = labelFont
        outlineLabels.Push(outlineLabel)
    end for
    return outlineLabels
end function

sub SetProfileOutlineText(outlineLabels as Object, labelText as Dynamic)
    for each outlineLabel in outlineLabels
        outlineLabel.text = labelText
    end for
end sub

function ProfileAvatarUri(index as Integer) as String
    item = PraxiAvatarByIndex(index)
    if item = invalid then item = PraxiAvatarByIndex(PraxiAvatarFirst("adult"))
    if item = invalid then return ""
    return "pkg:/images/profiles/" + item.file
end function

function NextProfileAvatar(profileType as String) as Integer
    used = {}
    for each profile in PraxiProfileList()
        used[profile.avatar.ToStr()] = true
    end for
    items = PraxiAvatarList(profileType)
    for each item in items
        if used[item.index.ToStr()] <> true then return item.index
    end for
    if items.Count() > 0 then return items[0].index
    return PraxiAvatarFirst(profileType)
end function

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
    m.wiz = { type: profileType, name: PraxiProfileNormalizeName(name), avatar: 0, pinFirst: "" }
    m.mode = "create"
    m.avatarMin = PraxiAvatarFirst(profileType) : m.avatarMax = PraxiAvatarLast(profileType)
    m.avatarCursor = NextProfileAvatar(profileType)
    for i = 0 to m.entries.Count() - 1
        if m.entries[i].isCreate = true then m.cursor = i : exit for
    end for
    BeginAvatarPicker("create", profileType, "", m.avatarCursor)
end sub

sub BeginAvatarPicker(purpose as String, profileType as String, profileId as String, currentAvatar as Integer)
    if m.avatarOverlay = invalid or m.avatarPickerGrid = invalid
        SetProfileStatus("No se pudo abrir el selector de avatares.")
        if purpose = "create" then CancelCreate("No se pudo abrir el selector de avatares.")
        return
    end if
    m.avatarPurpose = purpose : m.avatarType = profileType : m.avatarProfileId = profileId
    m.avatarItems = PraxiAvatarList(profileType)
    if m.avatarItems.Count() = 0
        if purpose = "create" then CancelCreate("No hay avatares disponibles para este perfil.")
        SetProfileStatus("No hay avatares disponibles para este perfil.")
        return
    end if
    m.avatarSelection = 0
    for i = 0 to m.avatarItems.Count() - 1
        if m.avatarItems[i].index = currentAvatar then m.avatarSelection = i : exit for
    end for
    m.avatarCursor = m.avatarItems[m.avatarSelection].index
    m.avatarOffsetRow = 0
    m.avatarPickerTitle.text = "Selecciona un avatar · " + Tern(profileType = "kids", "Infantil", "Adulto")
    m.avatarOverlay.visible = true
    RefreshAvatarPicker()
    RefreshCards()
end sub

sub EnsureAvatarTiles()
    if m.avatarPickerGrid = invalid then return
    if m.avatarTiles <> invalid then return
    m.avatarTiles = []
    for k = 0 to 2
        tile = m.avatarPickerGrid.CreateChild("Group")
        tile.translation = [k * 400, 0]
        ring = tile.CreateChild("Rectangle")
        ring.translation = [-6, -6] : ring.width = 372 : ring.height = 372
        bg = tile.CreateChild("Rectangle")
        bg.width = 360 : bg.height = 360
        poster = tile.CreateChild("Poster")
        poster.width = 360 : poster.height = 360
        poster.loadWidth = 360 : poster.loadHeight = 360
        poster.loadDisplayMode = "scaleToFit"
        label = tile.CreateChild("Label")
        label.translation = [0, 370] : label.width = 360 : label.height = 30
        label.horizAlign = "center" : label.vertAlign = "center"
        label.font = ThemeFont(21, true)
        m.avatarTiles.Push({ group: tile, ring: ring, bg: bg, poster: poster, label: label })
    end for
end sub

sub RefreshAvatarPicker()
    if m.avatarPickerGrid = invalid then return
    EnsureAvatarTiles()
    count = m.avatarItems.Count()
    if count = 0 then return
    ' Ventana de tres avatares visibles: m.avatarOffsetRow es el primer índice visible.
    if m.avatarSelection < m.avatarOffsetRow then m.avatarOffsetRow = m.avatarSelection
    if m.avatarSelection >= m.avatarOffsetRow + 3 then m.avatarOffsetRow = m.avatarSelection - 2
    maxOffset = count - 3
    if maxOffset < 0 then maxOffset = 0
    if m.avatarOffsetRow > maxOffset then m.avatarOffsetRow = maxOffset
    if m.avatarOffsetRow < 0 then m.avatarOffsetRow = 0
    for k = 0 to 2
        t = m.avatarTiles[k]
        itemIndex = m.avatarOffsetRow + k
        if itemIndex < count
            item = m.avatarItems[itemIndex]
            selected = (itemIndex = m.avatarSelection)
            t.group.visible = true
            t.ring.color = "0x7FD1C7FF" : t.ring.visible = selected
            t.bg.color = Tern(selected, "0x1D4E52FF", "0x12363AFF")
            t.poster.uri = "pkg:/images/profiles/" + item.file
            t.label.text = "Avatar " + Right("0" + item.index.ToStr(), 2)
            t.label.color = Tern(selected, "0xF8F5EEFF", "0xB9D3CEFF")
        else
            t.group.visible = false
        end if
    end for
    UpdateAvatarPickerHint()
end sub

sub UpdateAvatarPickerHint()
    if m.avatarPickerHint = invalid then return
    hint = []
    hint = AppendProfileHint(hint, "OK : Seleccionar")
    hint = AppendProfileHint(hint, "Atrás : Cancelar")
    RenderProfileHint(m.avatarPickerHint, hint, 1380, 42, 38, 23)
end sub

sub MoveAvatarSelection(delta as Integer)
    nextIndex = m.avatarSelection + delta
    if nextIndex < 0 or nextIndex >= m.avatarItems.Count() then return
    m.avatarSelection = nextIndex
    m.avatarCursor = m.avatarItems[nextIndex].index
    RefreshAvatarPicker()
end sub

sub SelectAvatarFromPicker()
    if m.avatarItems.Count() = 0 then return
    m.avatarCursor = m.avatarItems[m.avatarSelection].index
    if m.avatarOverlay <> invalid then m.avatarOverlay.visible = false
    if m.avatarPurpose = "create"
        if m.wiz = invalid then return
        m.wiz.avatar = m.avatarCursor
        ContinueCreateAfterAvatar()
    else
        profile = PraxiProfileRead(m.avatarProfileId)
        if profile <> invalid and PraxiProfileUpdateAvatar(profile.id, m.avatarCursor)
            SetProfileStatus("Avatar actualizado.")
        else
            SetProfileStatus("No se pudo actualizar el avatar.")
        end if
        m.mode = "browse" : m.avatarProfileId = "" : m.avatarPurpose = ""
        RefreshProfiles()
    end if
end sub

sub CancelAvatarPicker()
    if m.avatarOverlay <> invalid then m.avatarOverlay.visible = false
    purpose = m.avatarPurpose
    m.avatarPurpose = "" : m.avatarItems = []
    if purpose = "create"
        CancelCreate("Creación de perfil cancelada.")
    else
        m.mode = "browse" : m.avatarProfileId = ""
        RefreshProfiles()
        SetProfileStatus("Cambio de avatar cancelado.")
    end if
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

function onKeyEvent(key as String, press as Boolean) as Boolean
    if not press then return false
    if m.avatarOverlay <> invalid and m.avatarOverlay.visible
        if key = "left"
            if m.avatarSelection > 0 then MoveAvatarSelection(-1)
            return true
        else if key = "right"
            if m.avatarSelection + 1 < m.avatarItems.Count() then MoveAvatarSelection(1)
            return true
        else if key = "up" or key = "down"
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
