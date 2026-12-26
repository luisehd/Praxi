sub init()
    m.info    = m.top.FindNode("dbgInfo")
    m.items   = [m.top.FindNode("dbgOpt2")]
    m.bgs     = [m.top.FindNode("dbgBg2")]
    m.note    = m.top.FindNode("dbgNote")
    m.idx     = 0
    m.top.ObserveField("visible", "OnShown")
end sub
sub OnShown(event as Object)
    if event.GetData() <> true then return
    m.idx = 0
    m.note.text = ""
    Fill()
    Highlight()
end sub
sub Fill()
    ai = CreateObject("roAppInfo")
    t = ""
    t = t + "Versión de Praxi:     " + ai.GetValue("major_version") + "." + ai.GetValue("minor_version") + "." + ai.GetValue("build_version") + Chr(10)
    hw = invalid
    currentFormat = ""
    home = invalid
    sceneKids = m.top.GetScene().getChildren(-1, 0)
    for each sceneKid in sceneKids
        if sceneKid.subtype() = "HomeScreen" then home = sceneKid
    end for
    if home <> invalid
        hw = home.hardwareInfo
        homeKids = home.getChildren(-1, 0)
        for each homeKid in homeKids
            if homeKid.subtype() = "VideoPlayer" then currentFormat = SafeStr(homeKid.detectedVideoFormat)
        end for
    end if
    if hw = invalid then hw = Hardware_Detect()
    t = t + Hardware_DetailText(hw, currentFormat)
    m.info.text = t
end sub
sub Highlight()
    for i = 0 to m.items.Count() - 1
        sel = (i = m.idx)
        m.bgs[i].color = Tern(sel, THEME_ACCENT(), THEME_SURFACE2())
        m.items[i].color = Tern(sel, "0x0F2B2EFF", THEME_TEXT())
    end for
end sub
function onKeyEvent(key as String, press as Boolean) as Boolean
    if not press then return false
    if key = "back"
        m.top.action = "close"
        return true
    else if key = "OK"
        m.top.action = "close"
        return true
    end if
    return false
end function
