' Intro: reproduce una vez videos/intro.mp4 a pantalla completa, con el sonido del televisor.
' No tiene controles ni interacción: el nodo Video no recibe foco, enableUI = false y las
' teclas se ignoran.
' Mientras el video carga, un velo sólido #0D242A (mismo color del último cuadro de la intro)
' cubre el nodo Video. Al llegar al estado playing el velo se oculta de inmediato (visible = false).
' Salida: done = true al terminar el video (finished, stopped o error) o al pasar 20 segundos.
' MainScene muestra el selector de perfiles encima de la intro con un fundido y después
' llama a StopIntro, que detiene el video.

sub init()
    m.video = m.top.FindNode("introVideo")
    m.cover = m.top.FindNode("introCover")
    m.guard = m.top.FindNode("introGuardTimer")
    m.revealed = false
    m.finished = false
    m.video.ObserveField("state", "OnVideoState")
    m.guard.ObserveField("fire", "OnGuardFired")
end sub

sub StartIntro()
    print "[Praxi] Intro: iniciando video"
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
    print "[Praxi] Intro: estado del video = " + state
    if state = "playing"
        RevealVideo()
    else if state = "finished" or state = "stopped" or state = "error"
        FinishIntro()
    end if
end sub

' Oculta el velo cuando el video ya está reproduciendo.
sub RevealVideo()
    if m.revealed then return
    m.revealed = true
    m.cover.visible = false
    print "[Praxi] Intro: velo retirado"
end sub

sub OnGuardFired(event as Object)
    print "[Praxi] Intro: tiempo máximo de 20 s alcanzado"
    FinishIntro()
end sub

sub FinishIntro()
    if m.finished then return
    m.finished = true
    m.guard.control = "stop"
    print "[Praxi] Intro: terminada"
    m.top.done = true
end sub

' Llamada desde MainScene cuando el selector ya cubre la intro: detiene el video.
sub StopIntro()
    m.guard.control = "stop"
    m.video.control = "stop"
end sub

' Ignora todas las teclas del control remoto durante la intro.
function onKeyEvent(key as String, press as Boolean) as Boolean
    return true
end function
