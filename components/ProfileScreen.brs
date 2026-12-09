sub init()
    m.top.focusable = true
    m.cursor = 0
    m.adultRing = m.top.FindNode("adultRing")
    m.kidsRing = m.top.FindNode("kidsRing")
    m.adultBg = m.top.FindNode("adultBg")
    m.kidsBg = m.top.FindNode("kidsBg")
    m.adultCard = m.top.FindNode("adultCard")
    m.kidsCard = m.top.FindNode("kidsCard")
    m.adultGlow = m.top.FindNode("adultGlow")
    m.kidsGlow = m.top.FindNode("kidsGlow")
    m.versionLabel = m.top.FindNode("versionLabel")
    m.adultBase = [480, 330]
    m.kidsBase = [1000, 330]
    SetVersionLabel()
    RefreshCards()
end sub

sub SetVersionLabel()
    if m.versionLabel = invalid then return
    ai = CreateObject("roAppInfo")
    m.versionLabel.text = "Versión " + ai.GetValue("major_version") + "." + ai.GetValue("minor_version") + "." + ai.GetValue("build_version")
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
    SetCardFocus(m.adultCard, m.adultGlow, m.adultBase, m.cursor = 0)
    SetCardFocus(m.kidsCard, m.kidsGlow, m.kidsBase, m.cursor = 1)
end sub

' Tarjeta enfocada: escala 1.06 centrada (se desplaza -13 px en X y -17 px en Y) y halo visible.
' Tarjeta no enfocada: escala 1, opacidad 0.6 y sin halo.
sub SetCardFocus(card as Object, glow as Object, basePos as Object, focused as Boolean)
    if card = invalid then return
    if focused
        card.translation = [basePos[0] - 13, basePos[1] - 17]
        card.scale = [1.06, 1.06]
        card.opacity = 1.0
    else
        card.translation = basePos
        card.scale = [1.0, 1.0]
        card.opacity = 0.6
    end if
    if glow <> invalid then glow.visible = focused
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
