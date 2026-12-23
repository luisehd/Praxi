sub init()
    m.top.focusable = true
    m.page = "abc"
    m.text = ""
    m.maxLen = 120
    m.area = "keys"
    m.row = 0
    m.col = 0
    m.button = 0
    m.focusActive = false
    m.keyRows = []
    m.keyNodes = []
    m.buttonNodes = []
    m.fontCache = {}
    m.uiGroup = m.top.CreateChild("Group")
    m.focusTimer = CreateObject("roSGNode", "Timer")
    m.focusTimer.duration = 0.05
    m.focusTimer.repeat = true
    m.focusTimer.ObserveField("fire", "SearchKeyboardFocusTick")
    m.top.AppendChild(m.focusTimer)
    m.animGroup = invalid
    m.animStep = 0
    m.focusHalo = invalid
    m.focusFrom = [16, 23]
    m.focusTo = [16, 23]
    m.focusStep = 0
    SearchKeyboardBuild()
end sub

function SearchKeyboardFont(size as Integer, bold as Boolean) as Object
    key = size.ToStr() + "_regular"
    if bold then key = size.ToStr() + "_bold"
    cached = m.fontCache[key]
    if cached <> invalid then return cached
    f = CreateObject("roSGNode", "Font")
    f.uri = "font:SystemFontFile"
    if bold then f.uri = "font:BoldSystemFontFile"
    f.size = size
    m.fontCache[key] = f
    return f
end function

function SearchKeyboardCharRows() as Object
    return [
        ["A","B","C","D","E","F","G"],
        ["H","I","J","K","L","M","N"],
        ["Ñ","O","P","Q","R","S","T"],
        ["U","V","W","X","Y","Z","⌫"]
    ]
end function

function SearchKeyboardNumberRows() as Object
    return [
        ["1","2","3","4","5","6","7"],
        ["8","9","0",".",",","-",":"],
        ["'", chr(34), "¡","!","¿","?","&"],
        ["(",")","/","+","#","%","⌫"]
    ]
end function

sub SearchKeyboardBuild()
    m.uiGroup.RemoveChildren(m.uiGroup.GetChildren(-1, 0))
    m.keyRows = []
    m.keyNodes = []
    m.buttonNodes = []

    panel = m.uiGroup.CreateChild("Poster")
    panel.width = 744
    panel.height = 360
    panel.uri = "pkg:/images/search/keyboard_panel.png"
    panel.blendColor = "0x173F42FF"
    panel.opacity = 0.9
    panel.loadDisplayMode = "scaleToFill"

    m.focusHalo = m.uiGroup.CreateChild("Poster")
    m.focusHalo.width = 105
    m.focusHalo.height = 68
    m.focusHalo.uri = "pkg:/images/search/key_halo.png"
    m.focusHalo.blendColor = "0xA6FFF2FF"
    m.focusHalo.opacity = 1.0
    m.focusHalo.translation = [16, 23]
    m.focusHalo.visible = false

    m.keyRows = SearchKeyboardCharRows()
    if m.page = "num" then m.keyRows = SearchKeyboardNumberRows()

    keyW = 95
    keyH = 58
    gapX = 6
    gapY = 8
    startX = 21.5
    startY = 28
    for r = 0 to 3
        rowNodes = []
        for c = 0 to 6
            g = m.uiGroup.CreateChild("Group")
            g.translation = [startX + c * (keyW + gapX), startY + r * (keyH + gapY)]
            bg = g.CreateChild("Poster")
            bg.width = keyW
            bg.height = keyH
            bg.uri = "pkg:/images/search/key_bg.png"
            bg.blendColor = "0x1D4E52FF"
            bg.opacity = 0.92
            bg.loadDisplayMode = "scaleToFill"
            label = g.CreateChild("Label")
            label.width = keyW
            label.height = keyH
            label.horizAlign = "center"
            label.vertAlign = "center"
            label.font = SearchKeyboardFont(30, true)
            label.color = "0xF8F5EEFF"
            label.text = m.keyRows[r][c]
            rowNodes.Push({ group: g, bg: bg, label: label })
        end for
        m.keyNodes.Push(rowNodes)
    end for

    labels = ["123", "Espacio", "Limpiar", "Buscar"]
    widths = [84, 234, 162, 210]
    buttonImages = ["button_84.png", "button_234.png", "button_162.png", "button_210.png"]
    actions = ["mode", "space", "clear", "search"]
    x = 16
    for i = 0 to 3
        w = widths[i]
        g = m.uiGroup.CreateChild("Group")
        g.translation = [x, 296]
        bg = g.CreateChild("Poster")
        bg.width = w
        bg.height = 50
        bg.uri = "pkg:/images/search/" + buttonImages[i]
        bg.blendColor = "0x1D4E52FF"
        bg.opacity = 0.92
        bg.loadDisplayMode = "scaleToFill"
        label = g.CreateChild("Label")
        label.width = w
        label.height = 50
        label.horizAlign = "center"
        label.vertAlign = "center"
        label.font = SearchKeyboardFont(24, true)
        label.color = "0xF8F5EEFF"
        label.text = labels[i]
        m.buttonNodes.Push({ group: g, bg: bg, label: label, action: actions[i], x: x })
        x = x + w + 7
    end for
    SearchKeyboardRefresh()
end sub
sub SearchKeyboardRefresh()
    if m.focusTimer <> invalid then m.focusTimer.control = "stop"
    target = invalid
    if m.focusActive
        if m.area = "keys"
            target = [21.5 + m.col * 101 - 5, 28 + m.row * 66 - 5]
        else if m.area = "buttons"
            target = [m.buttonNodes[m.button].x - 5, 291]
        end if
    end if
    if target = invalid
        m.focusHalo.visible = false
    else
        wasVisible = m.focusHalo.visible
        m.focusHalo.visible = true
        current = m.focusHalo.translation
        m.focusFrom = current
        m.focusTo = target
        m.focusStep = 0
        if not wasVisible or (current[0] = target[0] and current[1] = target[1])
            m.focusHalo.translation = target
        else
            m.focusTimer.control = "start"
        end if
    end if
    for r = 0 to 3
        for c = 0 to 6
            cell = m.keyNodes[r][c]
            focused = (m.focusActive and m.area = "keys" and m.row = r and m.col = c)
            if focused
                cell.bg.blendColor = "0x3E9C93FF"
                cell.bg.opacity = 1.0
                cell.label.color = "0x0D242AFF"
            else
                cell.bg.blendColor = "0x1D4E52FF"
                cell.bg.opacity = 0.92
                cell.label.color = "0xF8F5EEFF"
            end if
            cell.label.text = m.keyRows[r][c]
        end for
    end for
    for i = 0 to m.buttonNodes.Count() - 1
        cell = m.buttonNodes[i]
        focused = (m.focusActive and m.area = "buttons" and m.button = i)
        if focused
            cell.bg.blendColor = "0x3E9C93FF"
            cell.bg.opacity = 1.0
            cell.label.color = "0x0D242AFF"
        else
            cell.bg.blendColor = "0x1D4E52FF"
            cell.bg.opacity = 0.92
            cell.label.color = "0xF8F5EEFF"
        end if
    end for
    if m.page = "abc"
        m.buttonNodes[0].label.text = "123"
    else
        m.buttonNodes[0].label.text = "ABC"
    end if
end sub
sub SearchKeyboardSetActive(active as Boolean)
    m.focusActive = active
    if active
        m.top.SetFocus(true)
    else
        m.top.SetFocus(false)
    end if
    SearchKeyboardRefresh()
end sub

sub SearchKeyboardSetQuery(value as String)
    m.text = value
    if Len(m.text) > m.maxLen then m.text = Left(m.text, m.maxLen)
    m.top.query = m.text
end sub

sub SearchKeyboardSetQuerySilent(value as String)
    m.text = value
    if Len(m.text) > m.maxLen then m.text = Left(m.text, m.maxLen)
end sub

sub SearchKeyboardInsert(value as String)
    if value = " " and (m.text = "" or Right(m.text, 1) = " ") then return
    if Len(m.text) >= m.maxLen then return
    SearchKeyboardSetQuery(m.text + value)
end sub

sub SearchKeyboardDeleteLast()
    if Len(m.text) > 0
        m.text = Left(m.text, Len(m.text) - 1)
        SearchKeyboardSetQuery(m.text)
    end if
end sub

sub SearchKeyboardTogglePage()
    if m.page = "abc"
        m.page = "num"
    else
        m.page = "abc"
    end if
    oldRow = m.row
    oldCol = m.col
    SearchKeyboardBuild()
    m.row = oldRow
    m.col = oldCol
    if m.col > 6 then m.col = 6
    SearchKeyboardRefresh()
end sub

sub SearchKeyboardPressButton()
    action = m.buttonNodes[m.button].action
    if action = "mode"
        SearchKeyboardTogglePage()
    else if action = "space"
        SearchKeyboardInsert(" ")
    else if action = "clear"
        SearchKeyboardSetQuery("")
        m.top.clearRequested = true
    else if action = "search"
        m.top.submitRequested = true
    end if
    SearchKeyboardRefresh()
end sub

sub SearchKeyboardMove(dir as String)
    if m.area = "buttons"
        if dir = "left"
            if m.button > 0 then m.button = m.button - 1
        else if dir = "right"
            if m.button < 3 then m.button = m.button + 1
        else if dir = "up"
            m.area = "keys"
            m.row = 3
            m.col = m.button
            if m.col > 6 then m.col = 6
        else if dir = "down"
            m.top.focusResultsRequested = true
        end if
    else
        if dir = "left"
            if m.col > 0
                m.col = m.col - 1
            else
                m.top.focusRecentRequested = true
            end if
        else if dir = "right"
            if m.col < 6
                m.col = m.col + 1
            else
                m.top.focusResultsRequested = true
            end if
        else if dir = "up"
            if m.row > 0
                m.row = m.row - 1
            end if
        else if dir = "down"
            if m.row < 3
                m.row = m.row + 1
            else
                m.area = "buttons"
                m.button = 0
            end if
        end if
    end if
    SearchKeyboardRefresh()
end sub

sub SearchKeyboardFocusA()
    if m.page <> "abc"
        m.page = "abc"
        SearchKeyboardBuild()
    end if
    m.area = "keys"
    m.row = 0
    m.col = 0
    SearchKeyboardSetActive(true)
end sub

sub SearchKeyboardFocusLast()
    SearchKeyboardSetActive(true)
end sub

sub SearchKeyboardFocus()
    SearchKeyboardSetActive(true)
end sub

function onKeyEvent(key as String, press as Boolean) as Boolean
    if not press then return false
    if key = "back" then return false
    if key = "options" or key = "Backspace"
        SearchKeyboardDeleteLast()
    else if key = "fastforward"
        m.top.focusResultsRequested = true
    else if key = "left" or key = "right" or key = "up" or key = "down"
        SearchKeyboardMove(key)
    else if key = "OK" or key = "select"
        if m.area = "buttons"
            SearchKeyboardPressButton()
        else
            value = m.keyRows[m.row][m.col]
            if value = "⌫"
                SearchKeyboardDeleteLast()
            else
                SearchKeyboardInsert(value)
            end if
        end if
    else if Left(key, 4) = "Lit_"
        value = CreateObject("roUrlTransfer").Unescape(Mid(key, 5))
        SearchKeyboardInsert(value)
    else
        return false
    end if
    return true
end function

sub SetActive(active as Boolean)
    SearchKeyboardSetActive(active)
end sub

sub FocusA()
    SearchKeyboardFocusA()
end sub

sub FocusLast()
    SearchKeyboardFocusLast()
end sub

sub Focus()
    SearchKeyboardFocus()
end sub

sub DeleteLast()
    SearchKeyboardDeleteLast()
end sub

sub SetQuery(value as String)
    SearchKeyboardSetQuery(value)
end sub

sub SetQuerySilent(value as String)
    SearchKeyboardSetQuerySilent(value)
end sub

sub SearchKeyboardFocusTick(event as Object)
    if event.GetData() <> true or not m.focusActive
        if m.focusTimer <> invalid then m.focusTimer.control = "stop"
        return
    end if
    if m.focusHalo = invalid
        if m.focusTimer <> invalid then m.focusTimer.control = "stop"
        return
    end if
    if not m.focusHalo.visible
        if m.focusTimer <> invalid then m.focusTimer.control = "stop"
        return
    end if
    m.focusStep = m.focusStep + 1
    progress = m.focusStep / 4.0
    if progress > 1.0 then progress = 1.0
    eased = 1.0 - ((1.0 - progress) * (1.0 - progress) * (1.0 - progress))
    x = m.focusFrom[0] + ((m.focusTo[0] - m.focusFrom[0]) * eased)
    y = m.focusFrom[1] + ((m.focusTo[1] - m.focusFrom[1]) * eased)
    m.focusHalo.translation = [x, y]
    if m.focusStep >= 4 and m.focusTimer <> invalid then m.focusTimer.control = "stop"
end sub

sub StopFocusAnimation()
    if m.focusTimer <> invalid then m.focusTimer.control = "stop"
    m.animGroup = invalid
    if m.focusHalo <> invalid then m.focusHalo.visible = false
end sub
