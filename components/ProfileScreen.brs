sub init()
    m.top.focusable = true
    m.cursor = 0
    m.adultRing = m.top.FindNode("adultRing")
    m.kidsRing = m.top.FindNode("kidsRing")
    m.adultBg = m.top.FindNode("adultBg")
    m.kidsBg = m.top.FindNode("kidsBg")
    RefreshCards()
end sub

sub RefreshCards()
    if m.adultRing = invalid or m.kidsRing = invalid or m.adultBg = invalid or m.kidsBg = invalid
        print "[Praxi] ProfileScreen: faltan nodos de tarjetas"
        return
    end if
    m.adultRing.visible = (m.cursor = 0)
    m.kidsRing.visible = (m.cursor = 1)
    m.adultBg.color = Tern(m.cursor = 0, "0x1D4E52FF", "0x173F42FF")
    m.kidsBg.color = Tern(m.cursor = 1, "0x2A6A6EFF", "0x1F5256FF")
end sub

function onKeyEvent(key as String, press as Boolean) as Boolean
    if not press then return false
    if key = "left"
        m.cursor = 0
        RefreshCards()
        return true
    else if key = "right"
        m.cursor = 1
        RefreshCards()
        return true
    else if key = "OK"
        selectedProfile = Tern(m.cursor = 1, "kids", "adult")
        ' Punto único de persistencia: antes de notificar y navegar a HomeScreen.
        GetGlobalAA().praxiProfile = selectedProfile
        m.top.choice = selectedProfile
        return true
    end if
    return false
end function
