' Módulo extraído de components/ProfileScreen.brs.
' Comparte el contexto SceneGraph/Task m con el coordinador.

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
    m.avatarPickerTitle.text = "Selecciona un avatar"
    m.avatarOverlay.visible = true
    RefreshAvatarPicker()
    if m.avatarPickerGrid <> invalid then m.avatarPickerGrid.SetFocus(true)
    RefreshCards()
end sub

sub EnsureAvatarGrid()
    if m.avatarPickerGrid = invalid or m.avatarGridObserved = true then return
    m.avatarPickerGrid.ObserveField("itemFocused", "OnAvatarGridFocus")
    m.avatarGridObserved = true
end sub

sub OnAvatarGridFocus(event as Object)
    index = event.GetData()
    if m.avatarItems = invalid or index = invalid then return
    if index < 0 or index >= m.avatarItems.Count() then return
    m.avatarSelection = index
    m.avatarCursor = m.avatarItems[index].index
end sub

sub RefreshAvatarPicker()
    if m.avatarPickerGrid = invalid or m.avatarItems = invalid then return
    if m.avatarItems.Count() = 0 then return
    EnsureAvatarGrid()
    content = CreateObject("roSGNode", "ContentNode")
    for each item in m.avatarItems
        child = content.CreateChild("ContentNode")
        child.title = item.id
        child.HDPosterUrl = "pkg:/images/profiles/avatares/" + item.file
    end for
    m.avatarPickerGrid.content = content
    m.avatarPickerGrid.jumpToItem = m.avatarSelection
    UpdateAvatarPickerHint()
end sub

sub UpdateAvatarPickerHint()
    if m.avatarPickerHint = invalid then return
    hint = []
    hint = AppendProfileHint(hint, "↑: Fila anterior")
    hint = AppendProfileHint(hint, "↓: Fila siguiente")
    hint = AppendProfileHint(hint, "OK : Seleccionar")
    hint = AppendProfileHint(hint, "Atrás : Cancelar")
    RenderProfileHint(m.avatarPickerHint, hint, 1660, 42, 38, 23)
end sub

sub SelectAvatarFromPicker()
    if m.avatarItems.Count() = 0 then return
    m.avatarCursor = m.avatarItems[m.avatarSelection].index
    if m.avatarOverlay <> invalid then m.avatarOverlay.visible = false
    m.top.SetFocus(true)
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
    m.top.SetFocus(true)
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
