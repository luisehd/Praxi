sub init()
    m.background = m.top.FindNode("cardBackground")
    m.border = m.top.FindNode("focusBorder")
    m.logo = m.top.FindNode("channelLogo")
    m.name = m.top.FindNode("channelName")
    m.playing = m.top.FindNode("playingIndicator")
    m.currentItem = invalid
    m.top.ObserveField("itemContent", "OnItemContentChanged")
    m.top.ObserveField("itemHasFocus", "OnItemFocusChanged")
end sub

sub OnItemContentChanged(event as Object)
    item = event.GetData()
    if m.currentItem <> invalid then m.currentItem.UnobserveField("shortDescriptionLine2")
    m.currentItem = item
    if item = invalid then return
    item.ObserveField("shortDescriptionLine2", "OnPlayingStateChanged")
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
    UpdatePlayingIndicator(item.shortDescriptionLine2)
end sub

sub OnPlayingStateChanged(event as Object)
    source = event.GetRoSGNode()
    if source = invalid or m.currentItem = invalid then return
    if not source.IsSameNode(m.currentItem) then return
    UpdatePlayingIndicator(event.GetData())
end sub

sub UpdatePlayingIndicator(value as Dynamic)
    isPlaying = (SafeChannelItemString(value) = "playing")
    if m.playing <> invalid then m.playing.visible = isPlaying
    if m.border <> invalid then m.border.visible = isPlaying or (m.top.itemHasFocus = true)
end sub

sub OnItemFocusChanged(event as Object)
    focused = (event.GetData() = true)
    if m.background <> invalid
        if focused then m.background.color = "0x12365AFF" else m.background.color = "0x172438FF"
    end if
    playing = ""
    if m.currentItem <> invalid then playing = SafeChannelItemString(m.currentItem.shortDescriptionLine2)
    UpdatePlayingIndicator(playing)
end sub

function SafeChannelItemString(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function
