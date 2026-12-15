sub init()
    m.background = m.top.FindNode("cardBackground")
    m.border = m.top.FindNode("focusBorder")
    m.logo = m.top.FindNode("channelLogo")
    m.name = m.top.FindNode("channelName")
    m.playing = m.top.FindNode("playingIndicator")
    m.currentItem = invalid
    m.isLoadMore = false
    m.isPlainText = false
    m.isInactive = false
    m.isSectionHeader = false
    m.isEmptyMessage = false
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
    m.isSectionHeader = (marker = "__PRAXI_INACTIVE_HEADER__")
    m.isInactive = (marker = "__PRAXI_INACTIVE__")
    m.isEmptyMessage = (marker = "__PRAXI_EMPTY__")
    m.isPlainText = (marker = "__PRAXI_END__" or marker = "__PRAXI_LOADING__" or m.isEmptyMessage or m.isSectionHeader)
    item.ObserveField("shortDescriptionLine2", "OnPlayingStateChanged")
    if m.name <> invalid
        title = SafeChannelItemString(item.title)
        if title = "" then title = SafeChannelItemString(item.name)
        if m.isLoadMore then title = "Cargar más..."
        if m.isInactive then title = "INACTIVO · " + title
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
        m.name.wrap = m.isEmptyMessage
        if m.isEmptyMessage then m.name.maxLines = 2 else m.name.maxLines = 1
        if m.isPlainText
            m.name.translation = [0, 10]
            m.name.width = 648
            m.name.horizAlign = "center"
            m.name.color = "0xB9D3CEFF"
            if m.isSectionHeader
                m.name.translation = [20, 10]
                m.name.width = 608
                m.name.horizAlign = "left"
                m.name.color = "0xFFD58AFF"
            end if
        else
            m.name.translation = [124, 10]
            m.name.width = 500
            m.name.horizAlign = "left"
            if m.isInactive
                m.name.color = "0x8FB0ABFF"
            else
                m.name.color = "0xF8F5EEFF"
            end if
        end if
    end if
    if m.background <> invalid then m.background.visible = (not m.isPlainText)
    if m.logo <> invalid
        if m.isInactive then m.logo.blendColor = "0x8FB0ABFF" else m.logo.blendColor = "0xFFFFFFFF"
    end if
    UpdateBackground(m.top.itemHasFocus = true)
end sub

sub UpdateBackground(focused as Boolean)
    if m.background = invalid or m.isPlainText then return
    ' Colores de la paleta Praxi: foco = THEME_SURFACE2; reposo = THEME_SURFACE (alfa definido en §3).
    if m.isLoadMore
        if focused
            m.background.color = "0x1D4E52EB"
        else
            m.background.color = "0x173F42E6"
        end if
    else if m.isInactive
        if focused
            m.background.color = "0x1D4E52EB"
        else
            m.background.color = "0x173F42E6"
        end if
    else
        if focused
            m.background.color = "0x1D4E52EB"
        else
            m.background.color = "0x173F42E6"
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
