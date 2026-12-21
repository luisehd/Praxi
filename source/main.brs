sub Main(args as Dynamic)
    screen = CreateObject("roSGScreen")
    if screen = invalid
        print "[Praxi] No se pudo crear roSGScreen"
        return
    end if

    ' Build 350: prueba de fase 0 de Invidious, solo con contentId = "invtest" (ver source/invtest.brs).
    if InvTestIsLaunch(args)
        InvTestRun(screen)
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
    scene.observeField("libSceneCreated", m.port)
    scene.launchArgs = {}
    screen.show()

    ' La escena ya está asociada a roSGScreen. Iniciar aquí evita pedir foco
    ' a una pantalla hija durante la construcción del árbol SceneGraph.
    scene.CallFunc("StartApp")

    input = CreateObject("roInput")
    if input <> invalid
        input.SetMessagePort(m.port)
        input.EnableTransportEvents()
    end if
    transportEventsHandler = invalid

    while true
        msg = wait(250, m.port)
        if type(msg) = "roSGScreenEvent" and msg.isScreenClosed()
            exit while
        end if
        if type(msg) = "roSGNodeEvent"
            field = msg.getField()
            data = msg.getData()
            if field = "exitApp" and data = true
                print "[Praxi][Salir] exitApp recibido por evento: cerrando app"
                exit while
            else if field = "libSceneCreated"
                if data = true
                    if transportEventsHandler = invalid
                        transportEventsHandler = CreateObject("roSGNode", "PlayletLib:InputTransportEventsHandler")
                        if transportEventsHandler <> invalid then scene.AppendChild(transportEventsHandler)
                    end if
                else if transportEventsHandler <> invalid
                    scene.RemoveChild(transportEventsHandler)
                    transportEventsHandler = invalid
                end if
            end if
        end if
        if type(msg) = "roInputEvent"
            info = msg.GetInfo()
            if info.type = "transport"
                status = "unhandled"
                if transportEventsHandler <> invalid
                    status = transportEventsHandler.CallFunc("HandleTransportEvent", info)
                end if
                if input <> invalid
                    input.EventResponse({
                        id: info.id
                        status: status
                    })
                end if
            else
                scene.inputArgs = info
            end if
        end if
        ' Build 247: el evento no llegaba al puerto; se consulta también el campo en cada vuelta.
        if scene.exitApp = true
            print "[Praxi][Salir] exitApp leído del campo: cerrando app"
            exit while
        end if
    end while
end sub
