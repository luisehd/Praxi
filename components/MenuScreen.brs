sub init()
    m.tiles = m.top.FindNode("tiles")
    m.profileLabel = m.top.FindNode("profileLabel")
    m.settingsButton = m.top.FindNode("settingsButton")
    m.settingsRing = m.top.FindNode("settingsRing")
    m.settingsBg = m.top.FindNode("settingsBg")
    m.settingsLabel = m.top.FindNode("settingsLabel")
    m.cols = 3
    m.cursor = 0
    m.settingsFocused = false
    m.isKidsMenu = false
    m.tileNodes = []
    m.items = []
    m.builtKey = ""
    m.top.ObserveField("items", "OnItemsSet")
    m.top.ObserveField("cursorId", "OnCursorSet")
end sub

sub OnItemsSet(event as Object)
    list = event.GetData()
    if list = invalid then list = []
    m.items = list
    m.cursor = 0
    m.settingsFocused = false
    m.isKidsMenu = PraxiIsKids()
    if m.settingsButton <> invalid then m.settingsButton.visible = not m.isKidsMenu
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

sub BuildTiles()
    m.tiles.RemoveChildren(m.tiles.GetChildren(-1, 0))
    m.tileNodes = []
    n = m.items.Count()
    m.profileLabel.text = Tern(m.isKidsMenu, "Perfil: Niño", "Perfil: Adulto")
    if n = 0
        RefreshTileFocus()
        return
    end if

    cols = m.cols
    tileW = 500
    gapX = 28
    gapY = 20
    tileH = 150

    if m.isKidsMenu
        if n < cols then cols = n
        if n <= 3 then tileH = 250
    else
        ' Cuadrícula principal 3 x 3, dimensionada para el lienzo FHD.
        cols = 3
        gapX = 34
        gapY = 24
        tileH = 170
    end if

    totalW = cols * tileW + (cols - 1) * gapX
    startX = Int((1920 - totalW) / 2)

    for i = 0 to n - 1
        it = m.items[i]
        col = i mod cols
        row = Int(i / cols)
        t = m.tiles.CreateChild("Group")
        t.translation = [startX + col * (tileW + gapX), row * (tileH + gapY)]

        ring = t.CreateChild("Rectangle")
        ring.width = tileW + 12
        ring.height = tileH + 12
        ring.translation = [-6, -6]
        ring.color = THEME_ACCENT_LT()
        ring.visible = false

        bg = t.CreateChild("Rectangle")
        bg.width = tileW
        bg.height = tileH
        bg.color = THEME_SURFACE()

        textX = 40
        iconUri = SafeText(it.icon)
        if iconUri <> ""
            icon = t.CreateChild("Poster")
            icon.width = 84
            icon.height = 84
            icon.translation = [36, Int((tileH - 84) / 2)]
            icon.loadDisplayMode = "scaleToFit"
            icon.uri = iconUri
            textX = 150
        end if

        lbl = t.CreateChild("Label")
        lbl.text = SafeText(it.label)
        lbl.font = ThemeFont(36, true)
        lbl.translation = [textX, 0]
        lbl.width = tileW - textX - 24
        lbl.height = tileH
        lbl.vertAlign = "center"
        if iconUri = "" then lbl.horizAlign = "center"
        m.tileNodes.Push({ ring: ring, bg: bg, lbl: lbl })
    end for
    RefreshTileFocus()
end sub

sub RefreshTileFocus()
    for i = 0 to m.tileNodes.Count() - 1
        tn = m.tileNodes[i]
        focused = (i = m.cursor and not m.settingsFocused)
        tn.ring.visible = focused
        tn.bg.color = Tern(focused, THEME_SURFACE2(), THEME_SURFACE())
        tn.lbl.color = Tern(focused, THEME_TEXT(), THEME_MUTED())
    end for

    if m.settingsRing <> invalid
        m.settingsRing.visible = m.settingsFocused
        m.settingsBg.color = Tern(m.settingsFocused, THEME_SURFACE2(), THEME_SURFACE())
        m.settingsLabel.color = Tern(m.settingsFocused, THEME_TEXT(), THEME_MUTED())
    end if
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
        if key = "up"
            m.settingsFocused = false
            m.cursor = n - 1
            RefreshTileFocus()
            return true
        else if key = "left"
            m.settingsFocused = false
            m.cursor = n - 2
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
    if m.isKidsMenu and n < cols then cols = n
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
