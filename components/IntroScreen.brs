' Intro de inicio: reproduce una vez videos/intro.mp4 a pantalla completa, con el
' sonido del televisor, y avisa cuando termina. No tiene controles ni interacción:
' el nodo Video no recibe foco, enableUI = false y las teclas se ignoran.
' Salida: done = true cuando termina, se detiene con error o pasan 20 segundos.

sub init()
    m.video = m.top.FindNode("introVideo")
    m.guard = m.top.FindNode("introGuardTimer")
    m.finished = false
    m.video.ObserveField("state", "OnVideoState")
    m.guard.ObserveField("fire", "OnGuardFired")
end sub

sub StartIntro()
    content = CreateObject("roSGNode", "ContentNode")
    content.url = "pkg:/videos/intro.mp4"
    content.streamFormat = "mp4"
    content.title = "Intro Praxi"
    m.video.content = content
    m.top.SetFocus(true)
    m.guard.control = "start"
    m.video.control = "play"
end sub

sub OnVideoState(event as Object)
    state = event.GetData()
    if state = "finished" or state = "stopped" or state = "error"
        FinishIntro()
    end if
end sub

sub OnGuardFired(event as Object)
    FinishIntro()
end sub

sub FinishIntro()
    if m.finished then return
    m.finished = true
    m.guard.control = "stop"
    m.video.control = "stop"
    m.top.done = true
end sub

' Ignora todas las teclas del control remoto durante la intro.
function onKeyEvent(key as String, press as Boolean) as Boolean
    return true
end function
