' PraxiYouTubeNavigation — responsabilidad modular de PraxiYouTubeScreen; comparte el contexto m.

function InvScrMenuKeys() as Object
    return ["search", "home", "library", "shorts", "music", "movies", "news", "gaming", "subscriptions", "account", "settings"]
end function

function InvScrTabIndex(name as String) as Integer
    keys = InvScrMenuKeys()
    for i = 0 to keys.Count() - 1
        if keys[i] = name then return i
    end for
    for i = 0 to keys.Count() - 1
        if keys[i] = "home" then return i
    end for
    return 0
end function

sub InvScrSetTabHighlight()
    m.menuIndex = InvScrTabIndex(m.tabActual)
    InvScrApplyMenuWidth()
    InvScrMenuRefresh()
    InvScrMenuFocusRows()
end sub

sub InvScrMenuRefresh()
    if m.menuCatalog = invalid or m.menuRows = invalid then return
    keys = InvScrMenuKeys()
    m.menuVisibleKeys = keys
    selectedKey = m.tabActual
    found = false
    for each key in keys
        if key = selectedKey then found = true
    end for
    if not found then selectedKey = "home"
    for i = 0 to m.menuRows.Count() - 1
        row = m.menuRows[i]
        if i < keys.Count()
            key = keys[i]
            item = m.menuCatalog[key]
            item.expanded = (m.tabFocus = true)
            item.selected = (key = selectedKey)
            row.itemContent = item
            row.translation = [0, i * 72]
            row.visible = true
        else
            row.visible = false
        end if
    end for
end sub

sub InvScrAnimateMenu(target as Float)
    from = m.menuBg.width
    if from <> target
        m.menuAnim.control = "stop"
        m.menuInterp.keyValue = [from, target]
        m.menuAnim.control = "start"
    end if
end sub

sub InvScrAnimateContent(target as Object)
    from = m.content.translation
    if from[0] = target[0] and from[1] = target[1] then return
    m.contentAnim.control = "stop"
    m.contentInterp.keyValue = [from, target]
    m.contentAnim.control = "start"
end sub

sub InvScrApplyMenuWidth()
    expanded = (m.tabFocus = true)
    if expanded
        InvScrAnimateMenu(360)
        InvScrAnimateContent([384, 60])
        ' Recorta el viewport; no cambia tamaños, itemSize, contenido ni URL de las tarjetas.
        m.content.clippingRect = [0, -60, 1496, 1080]
    else
        InvScrAnimateMenu(96)
        InvScrAnimateContent([120, 60])
        m.content.clippingRect = [0, -60, 1760, 1080]
    end if
    m.menuLogo.visible = expanded
    m.menuTitle.visible = expanded
end sub

sub InvScrFocusTabs()
    InvScrFocusMenu()
end sub

sub InvScrFocusMenu()
    m.tabFocus = true
    m.searchKb.CallFunc("SetActive", false)
    m.menuIndex = InvScrTabIndex(m.tabActual)
    InvScrSetTabHighlight()
    InvScrMenuFocusRows()
    m.focusSink.SetFocus(true)
end sub

sub InvScrMenuFocusRows()
    if m.menuRows = invalid then return
    for i = 0 to m.menuRows.Count() - 1
        if m.menuRows[i].visible = true and i = m.menuIndex and m.tabFocus = true
            m.menuRows[i].focusPercent = 1.0
        else
            m.menuRows[i].focusPercent = 0.0
        end if
    end for
end sub

sub InvScrMenuSelect(idx as Integer)
    names = InvScrMenuKeys()
    if idx < 0 or idx >= names.Count() then return
    ' Ajustes no es una pestaña del módulo: cierra YouTube y abre Ajustes principal en la categoría YouTube.
    if names[idx] = "settings"
        m.top.action = "settings"
        return
    end if
    InvScrSwitchTab(names[idx])
    m.tabFocus = false
    InvScrSetTabHighlight()
    InvScrMenuFocusRows()
    InvScrFocusContent()
end sub

sub InvScrFocusContent()
    if m.maintenanceGroup.visible = true
        m.maintenanceGroup.SetFocus(true)
    else if m.tabActual = "search"
        InvScrFocusKeyboard()
    else if m.grid.visible = true
        m.grid.SetFocus(true)
    else if m.libRows.visible = true
        m.libRows.focusTarget.SetFocus(true)
    else if m.homeRows.visible = true
        m.homeRows.focusTarget.SetFocus(true)
    else
        m.list.SetFocus(true)
    end if
end sub

sub InvScrFocusKeyboard()
    m.searchKb.CallFunc("SetActive", true)
end sub

sub InvScrRestoreFocus()
    if m.tabFocus = true
        m.focusSink.SetFocus(true)
    else
        InvScrFocusContent()
    end if
end sub

function InvScrKeyTabs(key as String) as Boolean
    if key = "back"
        Close()
        return true
    end if
    if key = "right"
        m.tabFocus = false
        InvScrSetTabHighlight()
        InvScrFocusContent()
        return true
    end if
    if key = "up"
        if m.menuIndex > 0 then m.menuIndex = m.menuIndex - 1
        InvScrMenuFocusRows()
        return true
    end if
    if key = "down"
        if m.menuIndex < m.menuVisibleKeys.Count() - 1 then m.menuIndex = m.menuIndex + 1
        InvScrMenuFocusRows()
        return true
    end if
    if key = "OK"
        InvScrMenuSelect(m.menuIndex)
        return true
    end if
    if key = "left" then return true
    return false
end function

function OnKeyEvent(key as String, press as Boolean) as Boolean
    if press <> true then return false
    if m.player.visible = true
        if key = "back"
            InvScrStopPlayer()
            return true
        end if
        return false
    end if
    if m.tabFocus = true then return InvScrKeyTabs(key)
    ' Cuadrícula de una lista: atrás vuelve a Biblioteca; retroceso y avance rápido saltan 50 videos.
    if m.grid.visible = true
        if key = "back"
            InvScrGridBack()
            return true
        end if
        if key = "rewind"
            InvScrGridJump(-50)
            return true
        end if
        if key = "fastforward"
            InvScrGridJump(50)
            return true
        end if
    end if
    if key = "back"
        if m.keyboard.visible = true then return false
        if m.stack.Count() > 0
            InvScrPop()
            return true
        end if
        Close()
        return true
    end if
    if key = "up"
        if m.tabActual = "search" and m.list.hasFocus() and m.list.itemFocused <= 0
            InvScrFocusKeyboard()
            return true
        end if
        if m.tabActual = "search" and m.recentList.hasFocus()
            InvScrFocusKeyboard()
            return true
        end if
        if m.tabActual = "search" and m.homeRows.focusTarget.hasFocus()
            InvScrFocusKeyboard()
            return true
        end if
    end if
    if key = "left" and m.tabActual = "search" and m.recentList.hasFocus()
        InvScrFocusKeyboard()
        return true
    end if
    if key = "left" and (m.list.hasFocus() or m.recentList.hasFocus() or m.homeRows.focusTarget.hasFocus() or m.libRows.focusTarget.hasFocus() or m.grid.hasFocus() or m.maintenanceGroup.hasFocus())
        InvScrFocusMenu()
        return true
    end if
    return false
end function
