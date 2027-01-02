' Presentación de categorías y panel expandido de TV en vivo.
' Fila de categorías y panel de categorías/canales, sin cambiar navegación ni contratos.
' Comparte el contexto m de HomeScreen.


sub RenderLiveCategories()
    m.catRow.visible = true
    if m.categories.Count() = 0 then return
    widths = []
    cursor = m.catIdx
    if m.region = "cats" then cursor = m.liveCatCursor
    for i = 0 to m.categories.Count() - 1
        w = TextW(SafeStr(m.categories[i].name), 32) + 56
        if w < 180 then w = 180
        if w > 460 then w = 460
        widths.Push(w)
    end for
    shift = 0
    endX = 0
    for i = 0 to cursor
        endX = endX + widths[i] + 20
    end for
    if endX > 1740 then shift = 1740 - endX
    x = shift
    for i = 0 to m.categories.Count() - 1
        w = widths[i]
        if x + w > -40 and x < 1800
            chip = m.catRow.CreateChild("Group")
            chip.translation = [x, 0]
            focused = (m.region = "cats" and i = m.liveCatCursor)
            selected = (i = m.catIdx)
            bg = chip.CreateChild("Rectangle")
            bg.width = w : bg.height = 84
            bg.color = Tern(focused, "0x173F42FF", Tern(selected, "0x0D242AFF", "0x0D242AFF"))
            edge = chip.CreateChild("Rectangle")
            edge.width = w : edge.height = 3
            edge.color = Tern(focused or selected, "0x7FD1C7FF", "0x1D4E52FF")
            label = chip.CreateChild("Label")
            label.text = SafeStr(m.categories[i].name)
            label.font = ThemeFont(32, true)
            label.color = Tern(focused or selected, "0xF8F5EEFF", "0xCFE3DFFF")
            label.translation = [18, 0]
            label.width = w - 36 : label.height = 84
            label.horizAlign = "center" : label.vertAlign = "center"
        end if
        x = x + w + 20
    end for
end sub

sub CalculateFullPanelWidth(mode as String)
    widthKey = "sections"
    if mode = "channels" and m.catIdx >= 0 and m.catIdx < m.categories.Count()
        widthKey = "channels:" + GetCatId(m.categories[m.catIdx]).ToStr()
    end if
    if widthKey = m.fullPanelWidthKey then return
    widest = 0
    if mode = "channels"
        for each entry in m.items
            w = TextW(SafeStr(entry.name), 17)
            if w > widest then widest = w
        end for
        m.fullPanelWidth = widest + 196
        if m.catIdx >= 0 and m.catIdx < m.categories.Count()
            headingWidth = TextW(UCase(SafeStr(m.categories[m.catIdx].name)), 25) + 60
            if headingWidth > m.fullPanelWidth then m.fullPanelWidth = headingWidth
        end if
        if m.fullPanelWidth < 460 then m.fullPanelWidth = 460
        if m.fullPanelWidth > 650 then m.fullPanelWidth = 650
    else
        for each entry in m.categories
            w = TextW(SafeStr(entry.name), 17)
            if w > widest then widest = w
        end for
        m.fullPanelWidth = widest + 112
        if m.fullPanelWidth < 390 then m.fullPanelWidth = 390
        if m.fullPanelWidth > 540 then m.fullPanelWidth = 540
    end if
    m.fullPanelWidthKey = widthKey
end sub

sub RenderFullLivePanel()
    if m.NAV = invalid then return
    if m.navIdx < 0 then return
    if m.navIdx >= m.NAV.Count() then return
    m.liveCatOverlay.RemoveChildren(m.liveCatOverlay.GetChildren(-1, 0))
    if m.fullPanelMode = ""
        m.liveCatOverlay.visible = false
        return
    end if
    m.liveCatOverlay.visible = true
    PANEL_X = 80
    PANEL_Y = 54
    PANEL_W = m.fullPanelWidth
    PANEL_H = 972
    ROW_X = 100
    ROW_W = PANEL_W - 40
    shade = m.liveCatOverlay.CreateChild("Rectangle")
    shade.width = 1920 : shade.height = 1080 : shade.color = "0x00000066"
    panel = m.liveCatOverlay.CreateChild("Rectangle")
    panel.translation = [PANEL_X, PANEL_Y] : panel.width = PANEL_W : panel.height = PANEL_H : panel.color = "0x3B2A27F2"
    borderTop = m.liveCatOverlay.CreateChild("Rectangle")
    borderTop.translation = [PANEL_X, PANEL_Y] : borderTop.width = PANEL_W : borderTop.height = 2 : borderTop.color = "0x3B2A27FF"
    accent = m.liveCatOverlay.CreateChild("Rectangle")
    accent.translation = [PANEL_X, PANEL_Y] : accent.width = 5 : accent.height = PANEL_H : accent.color = THEME_ACCENT()
    eyebrow = m.liveCatOverlay.CreateChild("Label")
    eyebrow.translation = [ROW_X, 98] : eyebrow.width = ROW_W : eyebrow.height = 26
    eyebrow.font = ThemeFont(16, true) : eyebrow.color = THEME_ACCENT_LT()
    eyebrow.text = "PRAXI · TV EN VIVO"
    title = m.liveCatOverlay.CreateChild("Label")
    title.translation = [ROW_X, 126] : title.width = ROW_W : title.height = 44
    title.font = ThemeFont(25, true) : title.color = THEME_TEXT()
    title.ellipsisText = "..."
    if m.fullPanelMode = "channels" and m.catIdx >= 0 and m.catIdx < m.categories.Count()
        title.text = UCase(SafeStr(m.categories[m.catIdx].name))
    else
        title.text = "CATEGORÍAS"
    end if
    if m.fullPanelMode = "loading"
        title.text = "Cargando canales…"
        return
    end if
    source = m.categories
    if m.fullPanelMode = "channels" then source = m.items
    if source.Count() = 0
        emptyMsg = m.liveCatOverlay.CreateChild("Label")
        emptyMsg.translation = [ROW_X, 230] : emptyMsg.width = ROW_W : emptyMsg.height = 100
        emptyMsg.wrap = true : emptyMsg.font = ThemeFont(20, false) : emptyMsg.color = THEME_MUTED()
        emptyMsg.text = "No hay canales disponibles en esta categoría."
        helpEmpty = m.liveCatOverlay.CreateChild("Label")
        helpEmpty.translation = [ROW_X, 956] : helpEmpty.width = ROW_W : helpEmpty.height = 26
        helpEmpty.font = ThemeFont(17, false) : helpEmpty.color = THEME_MUTED()
        helpEmpty.text = "Atrás · Cerrar"
        return
    end if
    VISIBLE = 9
    startI = m.fullPanelCursor - Int(VISIBLE / 2)
    if startI < 0 then startI = 0
    maxStart = source.Count() - VISIBLE
    if maxStart < 0 then maxStart = 0
    if startI > maxStart then startI = maxStart
    lastI = startI + VISIBLE - 1
    if lastI > source.Count() - 1 then lastI = source.Count() - 1
    if lastI < startI then return
    for i = startI to lastI
        entry = source[i]
        row = m.liveCatOverlay.CreateChild("Group")
        row.translation = [ROW_X, 194 + (i - startI) * 74]
        focusedRow = (i = m.fullPanelCursor)
        mainW = Tern(m.fullPanelMode = "channels", ROW_W - 64, ROW_W)
        bg = row.CreateChild("Rectangle")
        bg.width = mainW : bg.height = 64
        active = (m.fullPanelMode = "channels" and i = m.gridIdx)
        if focusedRow
            bg.color = THEME_ACCENT()
        else if active
            bg.color = "0x3B2A27FF"
        else
            bg.color = "0x3B2A27EB"
        end if
        marker = row.CreateChild("Rectangle")
        marker.width = 4 : marker.height = 64
        marker.color = Tern(active and not focusedRow, THEME_ACCENT_LT(), "0x00000000")
        xText = 22
        if m.fullPanelMode = "channels"
            logo = row.CreateChild("Poster")
            logo.uri = LiveChannelEffectiveImageUrl(entry) : logo.translation = [14, 9]
            logo.width = 56 : logo.height = 46 : logo.loadDisplayMode = "scaleToFit"
            xText = 82
        else
            dot = row.CreateChild("Rectangle")
            dot.translation = [18, 27] : dot.width = 8 : dot.height = 8
            dot.color = Tern(focusedRow, "0xFFFFFFFF", THEME_ACCENT())
            xText = 46
        end if
        textWidth = mainW - xText - 14
        if m.fullPanelMode = "categories" then textWidth = textWidth - 42
        needsScroll = (m.fullPanelMode = "channels" and focusedRow and TextW(SafeStr(entry.name), 17) > textWidth)
        if needsScroll
            label = row.CreateChild("ScrollingLabel")
            label.text = SafeStr(entry.name) : label.translation = [xText, 0]
            label.maxWidth = textWidth : label.height = 64 : label.vertAlign = "center"
            label.scrollSpeed = 48 : label.repeatCount = -1
            label.font = ThemeFont(20, true) : label.color = "0xFFFFFFFF"
        else
            label = row.CreateChild("Label")
            label.text = SafeStr(entry.name) : label.translation = [xText, 0]
            label.width = textWidth : label.height = 64 : label.vertAlign = "center"
            label.ellipsisText = "..." : label.font = ThemeFont(20, focusedRow)
            label.color = "0xFFFFFFFF"
        end if
        if m.fullPanelMode = "categories" and IsCatAdult(entry)
            lockBadge = row.CreateChild("Label")
            lockBadge.text = "+18" : lockBadge.translation = [ROW_W - 54, 0] : lockBadge.width = 48 : lockBadge.height = 64
            lockBadge.vertAlign = "center" : lockBadge.horizAlign = "center"
            lockBadge.font = ThemeFont(18, true) : lockBadge.color = THEME_GOLD()
        else if m.fullPanelMode = "categories"
            arrow = row.CreateChild("Label")
            arrow.text = ">" : arrow.translation = [ROW_W - 36, 0] : arrow.width = 28 : arrow.height = 64
            arrow.vertAlign = "center" : arrow.horizAlign = "center"
            arrow.font = ThemeFont(20, true) : arrow.color = Tern(focusedRow, "0xFFFFFFFF", THEME_MUTED())
        end if
    end for
    help = m.liveCatOverlay.CreateChild("Label")
    help.translation = [ROW_X, 958] : help.width = ROW_W : help.height = 26
    help.font = ThemeFont(17, false) : help.color = THEME_MUTED()
    if m.fullPanelMode = "channels"
        help.text = "OK Ver  ·  Atrás Categorías"
    else
        help.text = "OK Abrir carpeta  ·  Atrás Cerrar"
    end if
end sub

sub OpenFullLivePanel()
    RecoveryCancel()
    if m.items.Count() > 0
        m.fullPanelMode = "channels"
        CalculateFullPanelWidth("channels")
        m.fullPanelCursor = m.gridIdx
        if m.fullPanelCursor < 0 or m.fullPanelCursor >= m.items.Count() then m.fullPanelCursor = 0
    else
        m.fullPanelMode = "categories"
        CalculateFullPanelWidth("categories")
        m.fullPanelCursor = m.catIdx
    end if
    m.fullPanelWaiting = false
    RenderFullLivePanel()
    if m.fullPanelSlide <> invalid then m.fullPanelSlide.control = "start"
end sub

sub CloseFullLivePanel()
    m.fullPanelMode = ""
    m.fullPanelWaiting = false
    RenderFullLivePanel()
end sub

sub FullCategoryLoaded()
    if not m.fullPanelWaiting or not HasCurrentCategory() then return
    m.fullPanelWaiting = false
    m.fullPanelMode = "channels"
    CalculateFullPanelWidth("channels")
    m.fullPanelCursor = 0
    key = GetCatId(m.categories[m.catIdx]).ToStr()
    if m.fullPanelPositions[key] <> invalid then m.fullPanelCursor = m.fullPanelPositions[key]
    if m.fullPanelCursor < 0 or m.fullPanelCursor >= m.items.Count() then m.fullPanelCursor = 0
    RenderFullLivePanel()
end sub
