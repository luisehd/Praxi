sub init()
    m.pic = m.top.FindNode("hcPic")
    m.title = m.top.FindNode("hcTitle")
end sub

sub OnCardContent()
    c = m.top.itemContent
    if c = invalid then return
    m.pic.uri = c.HDPosterUrl
    m.title.text = c.title
end sub
