' Celda de la cuadrícula del selector de avatares (MarkupGrid).
' Muestra el PNG del avatar, anillo de foco y un ligero aumento de escala según focusPercent.
sub init()
    m.ring = m.top.FindNode("ring")
    m.bg = m.top.FindNode("bg")
    m.poster = m.top.FindNode("poster")
    m.poster.scaleRotateCenter = [150, 150]
    m.top.ObserveField("itemContent", "OnItemContentChanged")
    m.top.ObserveField("itemHasFocus", "OnItemFocusChanged")
    m.top.ObserveField("focusPercent", "OnFocusPercentChanged")
end sub

sub OnItemContentChanged()
    content = m.top.itemContent
    if content = invalid then return
    m.poster.uri = content.HDPosterUrl
end sub

sub OnItemFocusChanged()
    focused = (m.top.itemHasFocus = true)
    m.ring.visible = focused
    m.bg.color = Tern(focused, "0x1D4E52FF", "0x12363AFF")
end sub

sub OnFocusPercentChanged()
    fp = m.top.focusPercent
    if fp = invalid then fp = 0
    scale = 1.0 + 0.06 * fp
    m.poster.scale = [scale, scale]
end sub
