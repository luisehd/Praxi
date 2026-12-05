sub init()
    m.channelList = m.top.FindNode("channelList")
    m.videoContainer = m.top.FindNode("videoContainer")
    m.noSignalPoster = m.top.FindNode("noSignalPoster")
    m.noSignalLabel = m.top.FindNode("noSignalLabel")
    m.channelNameLabel = m.top.FindNode("channelNameLabel")
    m.player = m.top.FindNode("player")
    m.top.ObserveField("content", "OnContentChanged")
    m.top.ObserveField("selectedIndex", "OnSelectedIndexChanged")
    m.top.ObserveField("channelName", "OnChannelNameChanged")
    m.top.ObserveField("isFullscreen", "OnFullscreenChanged")
    if m.channelList <> invalid
        m.channelList.ObserveField("itemFocused", "OnItemFocused")
        m.channelList.ObserveField("itemSelected", "OnItemSelected")
    end if
    if m.player <> invalid
        m.player.ObserveField("state", "OnPlayerStateChanged")
        m.player.ObserveField("displayMode", "OnPlayerDisplayModeChanged")
    end if
end sub

sub OnContentChanged(event as Object)
    if m.channelList = invalid then return
    m.channelList.content = event.GetData()
    if m.top.selectedIndex < 0 then m.top.selectedIndex = 0
    m.channelList.jumpToItem = m.top.selectedIndex
end sub

sub OnSelectedIndexChanged(event as Object)
    if m.channelList = invalid then return
    idx = event.GetData()
    if idx < 0 then idx = 0
    m.channelList.jumpToItem = idx
end sub

sub OnChannelNameChanged(event as Object)
    if m.channelNameLabel <> invalid
        name = SafeLiveTvString(event.GetData())
        if name = "" then name = "TV EN VIVO"
        m.channelNameLabel.text = name
    end if
end sub

sub OnFullscreenChanged(event as Object)
    fullscreen = (event.GetData() = true)
    panel = m.top.FindNode("channelPanel")
    if panel <> invalid then panel.visible = not fullscreen
    if m.videoContainer <> invalid then m.videoContainer.visible = not fullscreen
end sub

sub OnItemFocused(event as Object)
    idx = event.GetData()
    if idx <> invalid and idx >= 0 then m.top.selectedIndex = idx
end sub

sub OnItemSelected(event as Object)
    idx = event.GetData()
    if idx <> invalid and idx >= 0 then m.top.activateIndex = idx
end sub

sub OnPlayerDisplayModeChanged(event as Object)
    if SafeLiveTvString(event.GetData()) <> "embedded" then return
    video = m.player.FindNode("video")
    bg = m.player.FindNode("playerBg")
    if video <> invalid
        video.translation = [0, 216]
        video.width = 1152
        video.height = 648
    end if
    if bg <> invalid
        bg.translation = [0, 216]
        bg.width = 1152
        bg.height = 648
    end if
end sub

sub OnPlayerStateChanged(event as Object)
    state = SafeLiveTvString(event.GetData())
    m.top.playerState = state
    active = (state = "playing" or state = "buffering")
    if m.noSignalPoster <> invalid then m.noSignalPoster.visible = not active
    if m.noSignalLabel <> invalid then m.noSignalLabel.visible = not active
end sub

function SafeLiveTvString(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function
