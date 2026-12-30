' Intro: reproduce una vez videos/intro.mp4 a pantalla completa, con el sonido del televisor.
' No tiene controles ni interacción: el nodo Video no recibe foco, enableUI = false y las
' teclas se ignoran.
' Al iniciar, un velo sólido #0D242A (mismo color del último cuadro) cubre el nodo Video.
' Al llegar al estado playing, el velo se desvanece en 0.5 s y deja ver el video
' (transición de fondo sólido a intro). Un temporizador de respaldo de 0.5 s lo oculta
' por completo aunque la animación no corra.
' Al terminar, el velo se desvanece sobre el último cuadro en 0.8 s; con el velo opaco,
' done = true y MainScene retira la intro y muestra el selector de perfiles.
' Salida: done = true al terminar (finished, stopped o error) o al pasar 20 segundos.

sub init()
    m.video = m.top.FindNode("introVideo")
    m.cover = m.top.FindNode("introCover")
    m.revealFade = m.top.FindNode("introRevealFade")
    m.revealTimer = m.top.FindNode("introRevealTimer")
    m.veilFade = m.top.FindNode("introVeilFade")
    m.guard = m.top.FindNode("introGuardTimer")
    m.fadeTimer = m.top.FindNode("introFadeTimer")
    m.revealed = false
    m.finished = false
    m.video.ObserveField("state", "OnVideoState")
    m.revealTimer.ObserveField("fire", "OnRevealFired")
    m.guard.ObserveField("fire", "OnGuardFired")
    m.fadeTimer.ObserveField("fire", "OnFadeFired")
end sub

sub StartIntro()
    PraxiLogWrite("[Praxi] Intro: iniciando video")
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
    PraxiLogWrite("[Praxi] Intro: estado del video = " + state)
    if state = "playing"
        RevealVideo()
    else if state = "finished" or state = "stopped" or state = "error"
        FinishIntro()
    end if
end sub

' Transición de fondo sólido a intro: el velo se desvanece y se oculta al final.
sub RevealVideo()
    if m.revealed or m.finished then return
    m.revealed = true
    m.revealFade.control = "start"
    m.revealTimer.control = "start"
    PraxiLogWrite("[Praxi] Intro: transición de fondo sólido a video")
end sub

sub OnRevealFired(event as Object)
    if m.finished then return
    m.cover.visible = false
    PraxiLogWrite("[Praxi] Intro: velo retirado")
end sub

sub OnGuardFired(event as Object)
    PraxiLogWrite("[Praxi] Intro: tiempo máximo de 20 s alcanzado")
    FinishIntro()
end sub

' Velo de salida: el color de fondo cubre el último cuadro en 0.8 s.
sub FinishIntro()
    if m.finished then return
    m.finished = true
    m.guard.control = "stop"
    m.revealTimer.control = "stop"
    m.revealFade.control = "stop"
    m.cover.visible = true
    m.cover.opacity = 0
    m.veilFade.control = "start"
    m.fadeTimer.control = "start"
    PraxiLogWrite("[Praxi] Intro: terminada, velo de salida")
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
