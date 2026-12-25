sub init()
    m.headerTitle = m.top.FindNode("headerTitle")
    m.top.observeField("title", "OnPraxiHeaderTitle")
    OnPraxiHeaderTitle()
end sub

sub OnPraxiHeaderTitle()
    if m.headerTitle <> invalid then m.headerTitle.text = m.top.title
end sub
