' Aviso de carga con el logotipo de Praxi y animación de burbujas y destellos.
' Modo normal: pantalla completa (fondo ya provisto por el aviso que lo contiene).
' Modo compacto (compact = true): solo logotipo, para la tarjeta de carga de la lista.
' control = "start" inicia las animaciones; control = "stop" las detiene.

sub init()
    m.fullArt = m.top.FindNode("fullArt")
    m.logo = m.top.FindNode("markLogo")
    m.pulse = m.top.FindNode("markPulse")
    m.anims = []
    for i = 0 to 9
        m.anims.Push(m.top.FindNode("markAnim" + i.ToStr()))
    end for
    for i = 0 to 7
        m.anims.Push(m.top.FindNode("markSparkAnim" + i.ToStr()))
    end for
    m.top.ObserveField("control", "OnControlChanged")
    m.top.ObserveField("compact", "OnCompactChanged")
    ApplyLayout()
end sub

sub OnCompactChanged(event as Object)
    ApplyLayout()
end sub

sub ApplyLayout()
    isCompact = (m.top.compact = true)
    if m.fullArt <> invalid then m.fullArt.visible = not isCompact
    if m.logo = invalid then return
    if isCompact
        m.logo.translation = [0, 0]
        m.logo.width = 160
        m.logo.height = 105
    else
        m.logo.translation = [720, 150]
        m.logo.width = 480
        m.logo.height = 315
    end if
end sub

sub OnControlChanged(event as Object)
    running = (event.GetData() = "start")
    for each anim in m.anims
        if anim <> invalid
            if running
                anim.control = "start"
            else
                anim.control = "stop"
            end if
        end if
    end for
    if m.pulse <> invalid
        if running
            m.pulse.control = "start"
        else
            m.pulse.control = "stop"
        end if
    end if
end sub
