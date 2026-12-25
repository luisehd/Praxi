' Fila del menú lateral de YouTube. Lee del nodo de contenido: title, menuIcon, expanded y selected.
' Contraído: icono centrado (96 px). Expandido: icono y texto (280 px). Seleccionado: barra de acento.
' Con el foco de la lista, la fila se resalta.

sub init()
    m.bg = m.top.FindNode("miBg")
    m.active = m.top.FindNode("miActive")
    m.icon = m.top.FindNode("miIcon")
    m.text = m.top.FindNode("miText")
    m.focused = false
end sub

sub OnMenuItemContent()
    c = m.top.itemContent
    if c = invalid then return
    if c.menuIcon <> invalid then m.icon.uri = c.menuIcon
    if c.title <> invalid then m.text.text = c.title
    c.ObserveField("expanded", "OnMenuItemState")
    c.ObserveField("selected", "OnMenuItemState")
    OnMenuItemState()
end sub

sub OnMenuItemFocus()
    m.focused = (m.top.focusPercent > 0.5)
    ' Con el foco, el texto del menú crece.
    if m.focused
        m.text.font.size = 34
    else
        m.text.font.size = 26
    end if
    OnMenuItemState()
end sub

sub OnMenuItemState()
    c = m.top.itemContent
    if c = invalid then return
    expanded = (c.expanded = true)
    selected = (c.selected = true)
    w = 96
    if expanded then w = 280
    m.bg.width = w
    m.bg.visible = m.focused
    m.active.visible = selected
    m.text.visible = expanded
    m.text.width = w - 100
end sub
