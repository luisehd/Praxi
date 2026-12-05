sub init()
    m.background = m.top.FindNode("cardBackground")
    m.border = m.top.FindNode("focusBorder")
    m.logo = m.top.FindNode("channelLogo")
    m.name = m.top.FindNode("channelName")
    m.playing = m.top.FindNode("playingIndicator")
    m.top.ObserveField("itemContent", "OnItemContentChanged")
    m.top.ObserveField("itemHasFocus", "OnItemFocusChanged")
end sub

sub OnItemContentChanged(event as Object)
    item = event.GetData()
    if item = invalid then return
    if m.name <> invalid
        title = SafeChannelItemString(item.title)
        if title = "" then title = SafeChannelItemString(item.name)
        m.name.text = title
    end if
    if m.logo <> invalid
        logo = SafeChannelItemString(item.hdPosterUrl)
        if logo = "" then logo = SafeChannelItemString(item.posterUrl)
        m.logo.uri = logo
    end if
    if m.playing <> invalid
        isPlaying = (SafeChannelItemString(item.shortDescriptionLine2) = "playing")
        m.playing.visible = isPlaying
        if m.border <> invalid then m.border.visible = isPlaying or (m.top.itemHasFocus = true)
    end if
end sub

sub OnItemFocusChanged(event as Object)
    focused = (event.GetData() = true)
    if m.background <> invalid
        if focused then m.background.color = "0x12365AFF" else m.background.color = "0x172438FF"
    end if
    isPlaying = false
    if m.top.itemContent <> invalid then isPlaying = (SafeChannelItemString(m.top.itemContent.shortDescriptionLine2) = "playing")
    if m.border <> invalid then m.border.visible = focused or isPlaying
end sub

function SafeChannelItemString(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function
