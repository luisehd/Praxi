' Vista autónoma de subtítulos del reproductor.
' Solo recibe texto y visibilidad mediante su interfaz pública.

sub init()
    m.subtitleContent = m.top.FindNode("subtitleContent")
    m.subtitleShadow = m.top.FindNode("subtitleShadow")
    m.subtitleLabel = m.top.FindNode("subtitleLabel")

    m.top.ObserveField("subtitleText", "OnSubtitleTextChanged")
    m.top.ObserveField("subtitleVisible", "OnSubtitleVisibleChanged")

    m.subtitleLabel.text = m.top.subtitleText
    m.subtitleShadow.text = m.top.subtitleText
    m.subtitleContent.visible = m.top.subtitleVisible
end sub

sub OnSubtitleTextChanged(event as Object)
    textValue = event.GetData()
    if textValue = invalid then textValue = ""
    m.subtitleLabel.text = textValue
    m.subtitleShadow.text = textValue
end sub

sub OnSubtitleVisibleChanged(event as Object)
    visibleValue = event.GetData()
    if visibleValue = invalid then visibleValue = false
    m.subtitleContent.visible = visibleValue
end sub
