sub Main()
    screen = CreateObject("roSGScreen")
    if screen = invalid
        print "[Praxi] No se pudo crear roSGScreen"
        return
    end if

    m.port = CreateObject("roMessagePort")
    if m.port = invalid
        print "[Praxi] No se pudo crear MessagePort"
        return
    end if
    screen.setMessagePort(m.port)

    scene = screen.CreateScene("MainScene")
    if scene = invalid
        print "[Praxi] No se pudo crear MainScene"
        return
    end if

    scene.observeField("exitApp", m.port)
    screen.show()

    ' La escena ya está asociada a roSGScreen. Iniciar aquí evita pedir foco
    ' a una pantalla hija durante la construcción del árbol SceneGraph.
    scene.CallFunc("StartApp")

    while true
        msg = wait(250, m.port)
        if type(msg) = "roSGScreenEvent" and msg.isScreenClosed()
            exit while
        end if
        if type(msg) = "roSGNodeEvent" and msg.getField() = "exitApp" and msg.getData() = true
            print "[Praxi][Salir] exitApp recibido por evento: cerrando app"
            exit while
        end if
        ' Build 247: el evento no llegaba al puerto; se consulta también el campo en cada vuelta.
        if scene.exitApp = true
            print "[Praxi][Salir] exitApp leído del campo: cerrando app"
            exit while
        end if
    end while
end sub
