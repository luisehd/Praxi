' Intro: reproduce una vez videos/intro.mp4 a pantalla completa, con el sonido del televisor.
' No tiene controles ni interacción: el nodo Video no recibe foco, enableUI = false y las
' teclas se ignoran.
' Mientras el video carga, un velo sólido #0D242A (mismo color del último cuadro de la intro)
' cubre el nodo Video. Al llegar al estado playing el velo se oculta de inmediato.
' Al terminar, el velo se desvanece sobre el último cuadro en 0.8 s; con el velo opaco,
' done = true y MainScene retira la intro y muestra el selector de perfiles.
' Salida: done = true al terminar (finished, stopped o error) o al pasar 20 segundos.

sub init()
    m.video = m.top.FindNode("introVideo")
    m.cover = m.top.FindNode("introCover")
    m.veilFade = m.top.FindNode("introVeilFade")
    m.guard = m.top.FindNode("introGuardTimer")
    m.fadeTimer = m.top.FindNode("introFadeTimer")
    m.revealed = false
    m.finished = false
    m.video.ObserveField("state", "OnVideoState")
    m.guard.ObserveField("fire", "OnGuardFired")
    m.fadeTimer.ObserveField("fire", "OnFadeFired")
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

' Velo de salida: el color de fondo cubre el último cuadro en 0.8 s.
sub FinishIntro()
    if m.finished then return
    m.finished = true
    m.guard.control = "stop"
    m.cover.visible = true
    m.cover.opacity = 0
    m.veilFade.control = "start"
    m.fadeTimer.control = "start"
    print "[Praxi] Intro: terminada, velo de salida"
end sub

' Con el velo opaco se avisa a MainScene para retirar la intro.
sub OnFadeFired(event as Object)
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
