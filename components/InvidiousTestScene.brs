sub init()
    m.statusLabel = m.top.FindNode("statusLabel")
    m.video = m.top.FindNode("testVideo")
    m.report = "Prueba Invidious (fase 0)"
    m.statusLabel.text = m.report
    m.video.ObserveField("state", "OnInvTestVideoState")
    m.task = CreateObject("roSGNode", "InvidiousTestTask")
    m.task.ObserveField("result", "OnInvTestResult")
    m.top.setFocus(true)
    AddInvTestLine("Consultando la instancia...")
    m.task.control = "RUN"
end sub

sub AddInvTestLine(text as String)
    m.report = m.report + chr(10) + text
    m.statusLabel.text = m.report
end sub

sub OnInvTestResult()
    res = m.task.result
    if res = invalid then return
    if res.report <> invalid then AddInvTestLine(res.report)
    if res.ok <> true then return
    content = CreateObject("roSGNode", "ContentNode")
    content.url = res.url
    content.streamFormat = "hls"
    content.title = "Prueba Invidious"
    m.video.content = content
    m.video.visible = true
    m.video.control = "play"
    AddInvTestLine("Reproduciendo el manifiesto...")
end sub

sub OnInvTestVideoState()
    state = m.video.state
    if state = "error"
        AddInvTestLine("reproductor: error " + m.video.errorCode.ToStr() + " " + m.video.errorMsg)
    else
        AddInvTestLine("reproductor: " + state)
    end if
end sub

function OnKeyEvent(key as String, press as Boolean) as Boolean
    if press and key = "back"
        m.video.control = "stop"
        m.top.exitApp = true
        return true
    end if
    return false
end function
