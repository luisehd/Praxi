sub init()
    m.body = m.top.FindNode("hcBody")
    m.frame = m.top.FindNode("hcFrame")
    m.frameTop = m.top.FindNode("hcFrameTop")
    m.frameBottom = m.top.FindNode("hcFrameBottom")
    m.frameLeft = m.top.FindNode("hcFrameLeft")
    m.frameRight = m.top.FindNode("hcFrameRight")
    m.pic = m.top.FindNode("hcPic")
    m.placeholder = m.top.FindNode("hcPlaceholder")
    m.title = m.top.FindNode("hcTitle")
    m.channel = m.top.FindNode("hcChannel")
    m.meta = m.top.FindNode("hcMeta")
    m.durationBg = m.top.FindNode("hcDurationBg")
    m.duration = m.top.FindNode("hcDuration")
    m.richTitle = m.top.FindNode("hcRich")
    ApplyCardScale(1.0)
end sub

' Tarjeta de video: miniatura con esquinas redondeadas; título, canal y fecha/vistas debajo.
sub OnCardContent()
    c = m.top.itemContent
    if c = invalid then return
    url = ""
    if c.HDPosterUrl <> invalid then url = c.HDPosterUrl
    m.pic.uri = url
    m.pic.visible = (url <> "")
    m.placeholder.visible = (url = "")
    EmojiTitleShow(m.title, m.richTitle, c.title, 32, 560, 2)
    m.channel.text = ""
    if c.shortDescriptionLine1 <> invalid then m.channel.text = c.shortDescriptionLine1
    m.meta.text = ""
    if c.shortDescriptionLine2 <> invalid then m.meta.text = c.shortDescriptionLine2
    m.duration.text = ""
    if c.durationText <> invalid then m.duration.text = c.durationText
    m.durationBg.visible = (m.duration.text <> "")
    m.duration.visible = (m.duration.text <> "")
end sub

' Tamaño: ZoomRowList anima la altura de la tarjeta durante el movimiento de la fila. 470 px es la tarjeta sin zoom.
sub OnCardSize()
    s = 1.0
    h = m.top.height
    if h <> invalid and h > 0 then s = h / 470.0
    ApplyCardScale(s)
end sub

sub ApplyCardScale(s as Float)
    if m.body = invalid then return
    m.body.scale = [s, s]
    w = 560.0 * s
    hh = 315.0 * s
    m.frameTop.width = w
    m.frameBottom.width = w
    m.frameBottom.translation = [0, hh - 6]
    m.frameLeft.height = hh
    m.frameRight.height = hh
    m.frameRight.translation = [w - 6, 0]
end sub

' Foco: solo la imagen muestra el marco de 6 px. El foco no cambia el tamaño; lo decide la fila.
sub OnCardFocus()
    if m.frame = invalid then return
    m.frame.visible = (m.top.focusPercent >= 0.5)
end sub
