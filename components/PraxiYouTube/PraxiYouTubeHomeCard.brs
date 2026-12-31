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
    m.boundContent = invalid
    OnCardZoom()
end sub

' Tarjeta de video: miniatura con esquinas redondeadas; título, canal y fecha/vistas debajo.
sub OnCardContent()
    if m.boundContent <> invalid then m.boundContent.UnobserveField("zoomFactor")
    m.boundContent = invalid
    c = m.top.itemContent
    if c = invalid
        OnCardZoom()
        return
    end if
    m.boundContent = c
    c.ObserveField("zoomFactor", "OnCardZoom")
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
    OnCardZoom()
end sub

' Tamaño de la tarjeta: la fila enfocada fija zoomFactor en 1.35 y el resto en 1.0. PraxiYouTubeRowZoom.brs anima ese valor.
' El marco se dibuja con medidas de pantalla (6 px) sobre la imagen escalada, para que no se engrose.
sub OnCardZoom()
    if m.body = invalid then return
    z = 1.0
    if m.boundContent <> invalid and m.boundContent.zoomFactor <> invalid then z = m.boundContent.zoomFactor
    m.body.scale = [z, z]
    w = 560.0 * z
    h = 315.0 * z
    m.frameTop.width = w
    m.frameBottom.width = w
    m.frameBottom.translation = [0, h - 6]
    m.frameLeft.height = h
    m.frameRight.height = h
    m.frameRight.translation = [w - 6, 0]
end sub

' Foco: solo la imagen muestra el marco de 6 px. El foco no cambia el tamaño; lo decide la fila.
sub OnCardFocus()
    if m.frame = invalid then return
    m.frame.visible = (m.top.focusPercent >= 0.5)
end sub
