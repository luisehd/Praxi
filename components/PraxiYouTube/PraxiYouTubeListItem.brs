sub init()
    m.pic = m.top.FindNode("ilPic")
    m.placeholder = m.top.FindNode("ilPlaceholder")
    m.mask = m.top.FindNode("ilMask")
    m.title = m.top.FindNode("ilTitle")
    m.richTitle = m.top.FindNode("ilRich")
    m.subLinea = m.top.FindNode("ilSub")
    m.meta = m.top.FindNode("ilMeta")
    m.durationBg = m.top.FindNode("ilDurationBg")
    m.duration = m.top.FindNode("ilDuration")
    m.rowBg = m.top.FindNode("ilRowBg")
    m.focusRect = m.top.FindNode("ilFocus")
    m.thumbMode = false
    m.focused = false
end sub

' Con miniatura: imagen con esquinas redondeadas y título, canal y fecha debajo. Sin miniatura: fila de texto.
sub OnItemContent()
    c = m.top.itemContent
    if c = invalid then return
    url = ""
    if c.HDPosterUrl <> invalid then url = c.HDPosterUrl
    itemKind = ""
    if c.itemKind <> invalid then itemKind = c.itemKind
    m.thumbMode = (url <> "" or itemKind = "video")
    if m.thumbMode
        m.pic.uri = url
        m.pic.visible = (url <> "")
        m.placeholder.visible = (url = "")
        m.mask.visible = true
        m.title.translation = [0, 330]
        m.title.width = 560
        m.title.wrap = true
        m.title.maxLines = 2
        m.title.ellipsisText = "..."
        m.subLinea.translation = [0, 406]
        m.subLinea.width = 560
        m.meta.translation = [0, 440]
    else
        m.pic.visible = false
        m.placeholder.visible = false
        m.mask.visible = false
        m.title.translation = [24, 18]
        m.title.width = 1600
        m.title.wrap = false
        m.title.maxLines = 0
        m.subLinea.translation = [24, 64]
        m.subLinea.width = 1600
    end if
    m.subLinea.text = ""
    if c.shortDescriptionLine1 <> invalid then m.subLinea.text = c.shortDescriptionLine1
    m.subLinea.visible = (m.subLinea.text <> "")
    m.meta.text = ""
    if c.shortDescriptionLine2 <> invalid then m.meta.text = c.shortDescriptionLine2
    m.meta.visible = (m.thumbMode and m.meta.text <> "")
    m.duration.text = ""
    if c.durationText <> invalid then m.duration.text = c.durationText
    m.durationBg.visible = (m.thumbMode and m.duration.text <> "")
    m.duration.visible = (m.thumbMode and m.duration.text <> "")
    if m.thumbMode = false and m.subLinea.visible = true
        m.title.translation = [24, 14]
        m.subLinea.translation = [24, 56]
    end if
    if m.thumbMode
        EmojiTitleShow(m.title, m.richTitle, c.title, 30, 560, 2)
    else
        EmojiTitleShow(m.title, m.richTitle, c.title, 30, 1600, 1)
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
