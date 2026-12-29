sub init()
    m.pic = m.top.FindNode("hcPic")
    m.placeholder = m.top.FindNode("hcPlaceholder")
    m.mask = m.top.FindNode("hcMask")
    m.title = m.top.FindNode("hcTitle")
    m.channel = m.top.FindNode("hcChannel")
    m.meta = m.top.FindNode("hcMeta")
    m.durationBg = m.top.FindNode("hcDurationBg")
    m.duration = m.top.FindNode("hcDuration")
    m.richTitle = m.top.FindNode("hcRich")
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
