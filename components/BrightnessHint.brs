sub init()
    m.hint = m.top.FindNode("hint")
    m.hintLabel = m.top.FindNode("hintLabel")
    m.bar = m.top.FindNode("bar")
    m.barFill = m.top.FindNode("barFill")
    m.hintAnimation = m.top.FindNode("hintAnimation")
    m.hintHideAnimation = m.top.FindNode("hintHideAnimation")
    m.hintHideTranslation = m.top.FindNode("hintHideTranslation")
    m.hintHideOpacity = m.top.FindNode("hintHideOpacity")
    if m.hintLabel <> invalid then m.hintLabel.font = ThemeFont(30, true)

    m.hintTimer = CreateObject("roSGNode", "Timer")
    if m.hintTimer <> invalid
        m.hintTimer.duration = 4.0
        m.hintTimer.repeat = false
        m.hintTimer.ObserveField("fire", "OnBrightnessHintTimeout")
    end if

    m.hintHideTimer = CreateObject("roSGNode", "Timer")
    if m.hintHideTimer <> invalid
        m.hintHideTimer.duration = 0.5
        m.hintHideTimer.repeat = false
        m.hintHideTimer.ObserveField("fire", "OnBrightnessHintHideComplete")
    end if

    m.controlTimer = CreateObject("roSGNode", "Timer")
    if m.controlTimer <> invalid
        m.controlTimer.duration = 5.0
        m.controlTimer.repeat = false
        m.controlTimer.ObserveField("fire", "OnBrightnessControlTimeout")
    end if

    m.top.level = 100
    m.top.isOpen = false
    if m.hint <> invalid then m.hint.visible = false
    if m.bar <> invalid then m.bar.visible = false
    UpdateBrightnessBar()
    m.top.ObserveField("command", "OnBrightnessCommand")
end sub

sub OnBrightnessCommand(event as Object)
    command = SafeBrightnessText(event.GetData())
    if command = "fullscreen"
        CloseBrightnessControl()
        ShowBrightnessHint()
    else if command = "open"
        OpenBrightnessControl()
    else if command = "left" or command = "right"
        AdjustBrightness(command)
    else if command = "close"
        CloseBrightnessControl()
    else if command = "exit"
        CloseBrightnessControl()
        HideBrightnessHint()
    end if
end sub

function SafeBrightnessText(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function

sub ShowBrightnessHint()
    if m.hint = invalid then return
    if m.hintTimer <> invalid then m.hintTimer.control = "stop"
    if m.hintHideTimer <> invalid then m.hintHideTimer.control = "stop"
    if m.hintHideAnimation <> invalid then m.hintHideAnimation.control = "stop"
    if m.hintAnimation <> invalid then m.hintAnimation.control = "stop"

    m.hint.translation = [1920, 850]
    m.hint.opacity = 0.0
    m.hint.visible = true
    if m.hintAnimation <> invalid then m.hintAnimation.control = "start"
    if m.hintTimer <> invalid
        m.hintTimer.duration = 4.0
        m.hintTimer.control = "start"
    end if
end sub

sub OnBrightnessHintTimeout(event as Object)
    HideBrightnessHint()
end sub

sub HideBrightnessHint()
    if m.hintTimer <> invalid then m.hintTimer.control = "stop"
    if m.hint = invalid or m.hint.visible <> true then return
    if m.hintAnimation <> invalid then m.hintAnimation.control = "stop"
    if m.hintHideAnimation <> invalid then m.hintHideAnimation.control = "stop"

    currentX = m.hint.translation[0]
    currentY = m.hint.translation[1]
    currentOpacity = m.hint.opacity
    if m.hintHideTranslation <> invalid
        m.hintHideTranslation.keyValue = [ [currentX, currentY], [1920, 850] ]
    end if
    if m.hintHideOpacity <> invalid
        m.hintHideOpacity.keyValue = [currentOpacity, 0.0]
    end if
    if m.hintHideAnimation <> invalid
        m.hintHideAnimation.control = "start"
    else
        m.hint.visible = false
        return
    end if
    if m.hintHideTimer <> invalid
        m.hintHideTimer.duration = 0.5
        m.hintHideTimer.control = "start"
    end if
end sub

sub OnBrightnessHintHideComplete(event as Object)
    if m.hintHideTimer <> invalid then m.hintHideTimer.control = "stop"
    if m.hintHideAnimation <> invalid then m.hintHideAnimation.control = "stop"
    if m.hint <> invalid
        m.hint.visible = false
        m.hint.translation = [1920, 850]
        m.hint.opacity = 0.0
    end if
end sub

sub OpenBrightnessControl()
    if m.bar <> invalid then m.bar.visible = true
    m.top.isOpen = true
    RestartBrightnessControlTimer()
end sub

sub AdjustBrightness(direction as String)
    if m.top.isOpen <> true then return
    level = m.top.level
    if level = invalid then level = 100
    if direction = "left"
        level = level - 10
    else
        level = level + 10
    end if
    if level < 20 then level = 20
    if level > 100 then level = 100
    m.top.level = level
    UpdateBrightnessBar()
    RestartBrightnessControlTimer()
end sub

sub UpdateBrightnessBar()
    if m.barFill = invalid then return
    level = m.top.level
    if level = invalid then level = 100
    width = Int(360 * (level / 100.0))
    if width < 0 then width = 0
    if width > 360 then width = 360
    m.barFill.width = width
end sub

sub RestartBrightnessControlTimer()
    if m.controlTimer = invalid then return
    m.controlTimer.control = "stop"
    m.controlTimer.duration = 5.0
    m.controlTimer.control = "start"
end sub

sub OnBrightnessControlTimeout(event as Object)
    CloseBrightnessControl()
end sub

sub CloseBrightnessControl()
    if m.controlTimer <> invalid then m.controlTimer.control = "stop"
    if m.bar <> invalid then m.bar.visible = false
    m.top.isOpen = false
end sub