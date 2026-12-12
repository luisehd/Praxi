' Intro de inicio: reproduce una vez videos/intro.mp4 a pantalla completa, con el
' sonido del televisor, y avisa cuando termina. No tiene controles ni interacción:
' el nodo Video no recibe foco, enableUI = false y las teclas se ignoran.
' Al terminar, un velo del color de fondo (THEME_BG #0F2B2E) cubre el video en 0.8 s;
' después se detiene el video y se avisa con done = true.
' Salida: done = true cuando el velo cubre la pantalla. El video termina con
' finished, stopped o error, o al pasar 20 segundos.

sub init()
    m.video = m.top.FindNode("introVideo")
    m.veil = m.top.FindNode("introVeil")
    m.veilFade = m.top.FindNode("introVeilFade")
    m.guard = m.top.FindNode("introGuardTimer")
    m.fadeTimer = m.top.FindNode("introFadeTimer")
    m.finished = false
    m.video.ObserveField("state", "OnVideoState")
    m.guard.ObserveField("fire", "OnGuardFired")
    m.fadeTimer.ObserveField("fire", "OnFadeFired")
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

' Inicia el velo de salida: el video queda cubierto por el color de fondo en 0.8 s.
sub FinishIntro()
    if m.finished then return
    m.finished = true
    m.guard.control = "stop"
    m.veilFade.control = "start"
    m.fadeTimer.control = "start"
end sub

' Con el velo ya opaco se detiene el video y se avisa a MainScene.
sub OnFadeFired(event as Object)
    m.video.control = "stop"
    m.top.done = true
end sub

' Ignora todas las teclas del control remoto durante la intro.
function onKeyEvent(key as String, press as Boolean) as Boolean
    return true
end function
