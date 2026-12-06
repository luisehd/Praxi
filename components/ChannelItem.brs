sub init()
    m.background = m.top.FindNode("cardBackground")
    m.border = m.top.FindNode("focusBorder")
    m.logo = m.top.FindNode("channelLogo")
    m.name = m.top.FindNode("channelName")
    m.playing = m.top.FindNode("playingIndicator")
    m.currentItem = invalid
    m.isLoadMore = false
    m.isPlainText = false
    m.top.ObserveField("itemContent", "OnItemContentChanged")
    m.top.ObserveField("itemHasFocus", "OnItemFocusChanged")
end sub

' Filas de la lista: canal, «Cargar más...» (botón) o texto simple («Cargando canales...», «Fin de la lista»).
sub OnItemContentChanged(event as Object)
    item = event.GetData()
    if m.currentItem <> invalid then m.currentItem.UnobserveField("shortDescriptionLine2")
    m.currentItem = item
    if item = invalid then return
    marker = SafeChannelItemString(item.shortDescriptionLine1)
    m.isLoadMore = (marker = "__PRAXI_LOAD_MORE__")
    m.isPlainText = (marker = "__PRAXI_END__" or marker = "__PRAXI_LOADING__")
    item.ObserveField("shortDescriptionLine2", "OnPlayingStateChanged")
    if m.name <> invalid
        title = SafeChannelItemString(item.title)
        if title = "" then title = SafeChannelItemString(item.name)
        if m.isLoadMore then title = "Cargar más..."
        m.name.text = title
    end if
    ApplyRowStyle()
    if m.logo <> invalid
        logo = SafeChannelItemString(item.hdPosterUrl)
        if logo = "" then logo = SafeChannelItemString(item.posterUrl)
        m.logo.uri = logo
        m.logo.visible = (not m.isLoadMore and not m.isPlainText)
    end if
    if m.playing <> invalid then m.playing.visible = false
    UpdatePlayingIndicator(item.shortDescriptionLine2)
end sub

sub ApplyRowStyle()
    if m.name <> invalid
        if m.isPlainText
            m.name.translation = [0, 10]
            m.name.width = 720
            m.name.horizAlign = "center"
            m.name.color = "0x9DB7A2FF"
        else
            m.name.translation = [124, 10]
            m.name.width = 560
            m.name.horizAlign = "left"
            m.name.color = "0xF4F1E8FF"
        end if
    end if
    if m.background <> invalid then m.background.visible = (not m.isPlainText)
    UpdateBackground(m.top.itemHasFocus = true)
end sub

sub UpdateBackground(focused as Boolean)
    if m.background = invalid or m.isPlainText then return
    if m.isLoadMore
        if focused
            m.background.color = "0x1D5563FF"
        else
            m.background.color = "0x123D47FF"
        end if
    else
        if focused
            m.background.color = "0x1D5563FF"
        else
            m.background.color = "0x0F3B45FF"
        end if
    end if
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
    if m.border <> invalid then m.border.visible = (m.top.itemHasFocus = true and not m.isPlainText)
end sub

sub OnItemFocusChanged(event as Object)
    focused = (event.GetData() = true)
    UpdateBackground(focused)
    playing = ""
    if m.currentItem <> invalid then playing = SafeChannelItemString(m.currentItem.shortDescriptionLine2)
    UpdatePlayingIndicator(playing)
end sub

function SafeChannelItemString(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function
