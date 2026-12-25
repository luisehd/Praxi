sub init()
    m.pic = m.top.FindNode("ilPic")
    m.mask = m.top.FindNode("ilMask")
    m.title = m.top.FindNode("ilTitle")
    m.sub = m.top.FindNode("ilSub")
    m.rowBg = m.top.FindNode("ilRowBg")
    m.focusRect = m.top.FindNode("ilFocus")
    m.thumbMode = false
    m.focused = false
end sub

' Pinta el contenido de la fila: con miniatura (400x225 y texto a la derecha) o sólo texto.
sub OnItemContent()
    c = m.top.itemContent
    if c = invalid then return
    url = ""
    if c.HDPosterUrl <> invalid then url = c.HDPosterUrl
    m.thumbMode = (url <> "")
    if m.thumbMode
        m.pic.uri = url
        m.pic.visible = true
        m.mask.visible = true
        m.title.translation = [424, 40]
        m.sub.translation = [424, 110]
        m.title.width = 1250
        m.sub.width = 1250
    else
        m.pic.visible = false
        m.mask.visible = false
        m.title.translation = [24, 18]
        m.sub.translation = [24, 64]
        m.title.width = 1600
        m.sub.width = 1600
    end if
    m.title.text = c.title
    m.sub.text = c.shortDescriptionLine1
    m.sub.visible = (c.shortDescriptionLine1 <> invalid and c.shortDescriptionLine1 <> "")
    if m.thumbMode = false and m.sub.visible = true
        m.title.translation = [24, 14]
        m.sub.translation = [24, 56]
    end if
    RefreshFocus()
end sub

sub OnItemFocus()
    m.focused = (m.top.focusPercent > 0.5)
    RefreshFocus()
end sub

' Borde cian alrededor de la miniatura enfocada; en filas de texto, fondo sutil.
sub RefreshFocus()
    m.focusRect.visible = (m.focused and m.thumbMode)
    m.rowBg.visible = (m.focused and not m.thumbMode)
end sub
