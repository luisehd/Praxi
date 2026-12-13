sub init()
    m.tiles = m.top.FindNode("tiles")
    m.tileRows = m.top.FindNode("tileRows")
    m.spotlight = m.top.FindNode("spotlight")
    m.spotImage = m.top.FindNode("spotImage")
    m.spotGradient = m.top.FindNode("spotGradient")
    m.spotLabel = m.top.FindNode("spotLabel")
    m.spotFade = m.top.FindNode("spotFadeIn")
    m.scrollAnim = m.top.FindNode("scrollAnim")
    m.scrollInterp = m.top.FindNode("scrollInterp")
    m.profileAvatar = m.top.FindNode("profileAvatar")
    m.profileName = m.top.FindNode("profileName")
    m.settingsButton = m.top.FindNode("settingsButton")
    m.settingsRing = m.top.FindNode("settingsRing")
    m.settingsBg = m.top.FindNode("settingsBg")
    m.settingsLabel = m.top.FindNode("settingsLabel")
    m.hint = m.top.FindNode("hint")
    ' Geometría (build 239): dos columnas de tarjetas 4:1; origen de la cuadrícula dentro de la ventana con margen de 6 px.
    m.cols = 2
    m.visibleRows = 2
    m.tileW = 863
    m.tileH = 216
    m.gapX = 34
    m.gapY = 24
    m.originX = 6
    m.originY = 6
    m.cursor = 0
    m.settingsFocused = false
    m.isKidsMenu = false
    m.tileNodes = []
    m.items = []
    m.builtKey = ""
    m.spotIndex = -1
    m.firstRow = 0
    BuildSpotGradient()
    m.top.ObserveField("items", "OnItemsSet")
    m.top.ObserveField("cursorId", "OnCursorSet")
    ' El menú reutiliza sus accesos entre visitas: el nombre del perfil se relee cada vez que aparece.
    m.top.ObserveField("visible", "OnMenuVisible")
end sub

sub OnMenuVisible(event as Object)
    if event.GetData() = true then UpdateProfileBlock()
end sub

sub OnItemsSet(event as Object)
    list = event.GetData()
    if list = invalid then list = []
    m.items = list
    m.cursor = 0
    m.settingsFocused = false
    m.isKidsMenu = PraxiIsKids()
    if m.settingsButton <> invalid then m.settingsButton.visible = not m.isKidsMenu
    UpdateProfileBlock()
    ' Reconstruir los accesos solo cuando cambian; al volver al menú basta con restablecer el foco.
    key = ItemsKey(m.items, m.isKidsMenu)
    if key = m.builtKey
        RefreshTileFocus()
        return
    end if
    m.builtKey = key
    BuildTiles()
end sub

function ItemsKey(items as Object, kids as Boolean) as String
    key = Tern(kids, "kids|", "adult|")
    for each it in items
        key = key + SafeText(it.id) + "|"
    end for
    return key
end function

sub OnCursorSet(event as Object)
    wanted = event.GetData()
    m.settingsFocused = (wanted = "settings" and not m.isKidsMenu)
    if m.settingsFocused
        m.cursor = m.items.Count() - 1
    else
        m.cursor = 0
        for i = 0 to m.items.Count() - 1
            if m.items[i].id = wanted
                m.cursor = i
                exit for
            end if
        end for
    end if
    RefreshTileFocus()
end sub

' Perfil activo abajo a la izquierda: avatar y nombre reales; el nombre queda centrado con el avatar.
sub UpdateProfileBlock()
    if m.profileName = invalid then return
    g = GetGlobalAA()
    profileId = ""
    if g <> invalid then profileId = SafeText(g.praxiProfileId)
    p = invalid
    if profileId <> "" then p = PraxiProfileRead(profileId)
    name = ""
    avatarIndex = 1
    if p <> invalid
        name = SafeText(p.name)
        avatarIndex = p.avatar
    end if
    if name = "" and g <> invalid then name = SafeText(g.praxiProfileName)
    if name = "" then name = Tern(m.isKidsMenu, "Infantil", "Adulto")
    m.profileName.text = name
    item = PraxiAvatarByIndex(avatarIndex)
    if item = invalid then item = PraxiAvatarByIndex(1)
    if item <> invalid then m.profileAvatar.uri = "pkg:/images/profiles/avatares/" + item.file
end sub

' Posiciones dentro de la cuadrícula (el contenedor tiles se desplaza verticalmente).
function TileX(i as Integer) as Integer
    return (i mod m.cols) * (m.tileW + m.gapX)
end function

function TileY(i as Integer) as Integer
    return Int(i / m.cols) * (m.tileH + m.gapY)
end function

sub BuildTiles()
    m.tileRows.RemoveChildren(m.tileRows.GetChildren(-1, 0))
    m.tileNodes = []
    m.spotIndex = -1
    m.firstRow = 0
    m.scrollAnim.control = "stop"
    m.tiles.translation = [m.originX, m.originY]
    n = m.items.Count()
    if n = 0
        RefreshTileFocus()
        return
    end if

    for i = 0 to n - 1
        it = m.items[i]
        t = m.tileRows.CreateChild("Group")
        t.translation = [TileX(i), TileY(i)]

        ring = t.CreateChild("Rectangle")
        ring.width = m.tileW + 12
        ring.height = m.tileH + 12
        ring.translation = [-6, -6]
        ring.color = THEME_ACCENT_LT()
        ring.visible = false

        bg = t.CreateChild("Rectangle")
        bg.width = m.tileW
        bg.height = m.tileH
        bg.color = THEME_SURFACE()

        lbl = t.CreateChild("Label")
        lbl.text = SafeText(it.label)
        lbl.font = ThemeFont(44, true)
        lbl.translation = [36, 0]
        lbl.width = m.tileW - 72
        lbl.height = m.tileH
        lbl.vertAlign = "center"
        m.tileNodes.Push({ ring: ring, bg: bg, lbl: lbl })
    end for
    RefreshTileFocus()
end sub

sub RefreshTileFocus()
    focusIndex = -1
    for i = 0 to m.tileNodes.Count() - 1
        tn = m.tileNodes[i]
        focused = (i = m.cursor and not m.settingsFocused)
        if focused then focusIndex = i
        tn.ring.visible = focused
        tn.bg.color = Tern(focused, THEME_SURFACE2(), THEME_SURFACE())
        ' La tarjeta enfocada la muestra el resaltado (imagen y nombre), así que su nombre propio se oculta.
        tn.lbl.visible = not focused
        tn.lbl.color = THEME_MUTED()
    end for

    if focusIndex >= 0
        ShowSpotlight(focusIndex)
        ScrollToRow(Int(focusIndex / m.cols))
    else
        HideSpotlight()
    end if

    if m.settingsRing <> invalid
        m.settingsRing.visible = m.settingsFocused
        m.settingsBg.color = Tern(m.settingsFocused, THEME_SURFACE2(), THEME_SURFACE())
        m.settingsLabel.color = Tern(m.settingsFocused, THEME_TEXT(), THEME_MUTED())
    end if
    UpdateMenuHint()
end sub

' Desplazamiento suave: la fila enfocada siempre queda entera dentro de la ventana.
sub ScrollToRow(row as Integer)
    total = Int((m.items.Count() + m.cols - 1) / m.cols)
    first = m.firstRow
    if row < first then first = row
    if row > first + m.visibleRows - 1 then first = row - m.visibleRows + 1
    maxFirst = total - m.visibleRows
    if maxFirst < 0 then maxFirst = 0
    if first > maxFirst then first = maxFirst
    if first < 0 then first = 0
    if first = m.firstRow then return
    m.firstRow = first
    from = m.tiles.translation
    target = [m.originX, m.originY - first * (m.tileH + m.gapY)]
    m.scrollAnim.control = "stop"
    m.scrollInterp.keyValue = [from, target]
    m.scrollAnim.control = "start"
end sub

' Resaltado: imagen de la tarjeta enfocada con fundido de 0.5 s; se mueve con la cuadrícula.
sub ShowSpotlight(i as Integer)
    it = m.items[i]
    m.spotlight.translation = [TileX(i), TileY(i)]
    m.spotLabel.text = SafeText(it.label)
    m.spotlight.visible = true
    if m.spotIndex = i then return
    m.spotIndex = i
    m.spotFade.control = "stop"
    m.spotImage.opacity = 0
    m.spotImage.uri = MenuImageFor(SafeText(it.id))
    m.spotFade.control = "start"
end sub

sub HideSpotlight()
    m.spotlight.visible = false
    m.spotIndex = -1
end sub

' Imágenes entregadas por el usuario (ZIP de build 238); se usan tal cual, sin crear nuevas.
function MenuImageFor(id as String) as String
    if id = "search" then return "pkg:/images/menu/busqueda.jpg"
    if id = "framextv" then return "pkg:/images/menu/peliculas.jpg"
    if id = "fxseries" then return "pkg:/images/menu/series.jpg"
    if id = "anime" then return "pkg:/images/menu/anime.jpg"
    if id = "lacartoons" then return "pkg:/images/menu/infantil.jpg"
    if id = "vivo" then return "pkg:/images/menu/tv_en_vivo.jpg"
    if id = "youtube" then return "pkg:/images/menu/youtube.jpg"
    if id = "history" then return "pkg:/images/menu/historial.jpg"
    if id = "switch" then return "pkg:/images/menu/perfiles.jpg"
    return ""
end function

' Degradado izquierdo dibujado con código: 24 franjas del color de foco con opacidad decreciente (552 px).
sub BuildSpotGradient()
    n = 24
    stripW = 23
    for i = 0 to n - 1
        t = (i + 0.5) / n
        a = 1.0
        if t > 0.25 then a = 1.0 - ((t - 0.25) / 0.75) ^ 1.6
        r = m.spotGradient.CreateChild("Rectangle")
        r.translation = [i * stripW, 0]
        r.width = stripW
        r.height = m.tileH
        r.color = THEME_SURFACE2()
        r.opacity = a
    end for
end sub

sub UpdateMenuHint()
    if m.hint = invalid then return
    hint = []
    hint = AppendProfileHint(hint, Tern(m.settingsFocused, "OK : Ajustes", "OK : Abrir"))
    if m.settingsFocused
        hint = AppendProfileHint(hint, "↑: Volver al menú")
    else if not m.isKidsMenu and m.items.Count() > 0 and m.cursor = m.items.Count() - 1
        hint = AppendProfileHint(hint, "↓: Ajustes")
    end if
    hint = AppendProfileHint(hint, "Atrás : Salir de Praxi")
    RenderProfileHint(m.hint, hint, 1920, 44, 48, 30)
end sub

function SafeText(v as Dynamic) as String
    if v = invalid then return ""
    return v.ToStr()
end function

function onKeyEvent(key as String, press as Boolean) as Boolean
    if not press then return false
    if key = "back"
        m.top.backPressed = true
        return true
    end if

    n = m.items.Count()
    if n = 0 then return false

    if m.settingsFocused
        if key = "up" or key = "left"
            m.settingsFocused = false
            m.cursor = n - 1
            RefreshTileFocus()
            return true
        else if key = "OK"
            m.top.pickId = "settings"
            return true
        else if key = "right" or key = "down"
            return true
        end if
        return false
    end if

    cols = m.cols
    i = m.cursor

    if key = "left"
        if (i mod cols) > 0 then m.cursor = i - 1
        RefreshTileFocus()
        return true
    else if key = "right"
        if (i mod cols) < (cols - 1) and i + 1 < n then m.cursor = i + 1
        RefreshTileFocus()
        return true
    else if key = "up"
        if i - cols >= 0 then m.cursor = i - cols
        RefreshTileFocus()
        return true
    else if key = "down"
        if i + cols < n
            m.cursor = i + cols
        else if not m.isKidsMenu and i = n - 1
            m.settingsFocused = true
        end if
        RefreshTileFocus()
        return true
    else if key = "OK"
        m.top.pickId = SafeText(m.items[m.cursor].id)
        return true
    end if
    return false
end function
