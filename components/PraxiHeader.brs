sub init()
    m.headerTitle = m.top.FindNode("headerTitle")
    m.headerSeparator = m.top.FindNode("headerSeparator")
    m.top.observeField("title", "OnPraxiHeaderTitle")
    m.top.observeField("showSeparator", "OnPraxiHeaderSeparator")
    OnPraxiHeaderTitle()
    OnPraxiHeaderSeparator()
end sub

' Sin separador, el título ocupa el lugar del separador (x 329).
sub OnPraxiHeaderSeparator()
    if m.headerSeparator <> invalid then m.headerSeparator.visible = m.top.showSeparator
    if m.headerTitle <> invalid
        if m.top.showSeparator
            m.headerTitle.translation = [373, 54]
            m.headerTitle.width = 1467
        else
            m.headerTitle.translation = [329, 54]
            m.headerTitle.width = 1511
        end if
    end if
end sub

sub OnPraxiHeaderTitle()
    if m.headerTitle <> invalid then m.headerTitle.text = m.top.title
end sub
