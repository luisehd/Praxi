' Módulo extraído de components/ProfileScreen.brs.
' Comparte el contexto SceneGraph/Task m con el coordinador.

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
    profileStartX = GetProfileCardStartX(profileCount)

    ' La fila de perfiles vive en un track independiente para desplazarla sin mover el acceso Crear perfil ni las flechas.
    for i = 0 to profileCount - 1
        slot = i - m.profileOffset
        x = profileStartX + slot * 500 : y = 300
        group = m.track.CreateChild("Group")
        group.id = "profileCard" + i.ToStr()
        group.translation = [x, y] : group.scaleRotateCenter = [210, 185]

        ' Halo de foco: va detrás del avatar (se crea primero) y solo aparece con el foco.
        halo = group.CreateChild("Poster")
        halo.id = "profileHalo" + i.ToStr()
        halo.uri = "pkg:/images/profiles/focus_halo.png"
        halo.translation = [-57, -55] : halo.width = 534 : halo.height = 534
        halo.loadDisplayMode = "scaleToFit"
        halo.opacity = 0.0

        ' Segunda capa del destello para aumentar su intensidad sin modificar la imagen base.
        haloBoost = group.CreateChild("Poster")
        haloBoost.id = "profileHaloBoost" + i.ToStr()
        haloBoost.uri = "pkg:/images/profiles/focus_halo.png"
        haloBoost.translation = [-57, -55] : haloBoost.width = 534 : haloBoost.height = 534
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

function GetProfileCardStartX(profileCount as Integer) as Integer
    if profileCount >= 3 then return 250
    return 250 + ((3 - profileCount) * 250)
end function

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
    profileStartX = GetProfileCardStartX(m.profiles.Count())
    for i = 0 to m.profiles.Count() - 1
        card = m.cards[i]
        slot = i - baseOffset
        card.group.translation = [profileStartX + slot * 500, 300]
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
    profileStartX = GetProfileCardStartX(profileCount)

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
                if card.group.visible then card.group.translation = [profileStartX + slot * 500, 300]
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
    return "pkg:/images/profiles/avatares/" + item.file
end function
