' El hilo principal no comparte los scripts XML de SceneGraph.
' Este emisor consulta la misma marca publicada por PraxiTime en GetGlobalAA().

function PraxiLogPrefix() as String
    globalAA = GetGlobalAA()
    if globalAA <> invalid
        prefix = globalAA.praxiLogPrefix
        if prefix <> invalid
            if Type(prefix) = "String" or Type(prefix) = "roString"
                if Len(prefix) = 15 then return prefix
            end if
        end if
    end if
    return "[---- --:--:--]"
end function

function PraxiLogValue(value as Dynamic) as String
    if value = invalid then return ""
    valueType = Type(value)
    if valueType = "String" or valueType = "roString" then return value
    if valueType = "Boolean" or valueType = "roBoolean"
        if value then return "true"
        return "false"
    end if
    return value.ToStr()
end function

sub PraxiLogWrite(message as Dynamic)
    print PraxiLogPrefix() + " " + PraxiLogValue(message)
end sub

sub Main(args as Dynamic)
    ' Registrar la versión instalada antes de inicializar la pantalla o cualquier módulo.
    appInfo = CreateObject("roAppInfo")
    if appInfo <> invalid
        majorVersion = appInfo.GetValue("major_version")
        minorVersion = appInfo.GetValue("minor_version")
        buildVersion = appInfo.GetValue("build_version")
        PraxiLogWrite("[Praxi][Inicio] Iniciando Praxi " + majorVersion + "." + minorVersion + " build " + buildVersion)
    else
        PraxiLogWrite("[Praxi][Inicio] Iniciando Praxi (versión no disponible)")
    end if
    screen = CreateObject("roSGScreen")
    if screen = invalid
        PraxiLogWrite("[Praxi] No se pudo crear roSGScreen")
        return
    end if

    ' Build 571: referencia de prueba para diagnostico UTF-8 y emision JSON.
    parityPort = CreateObject("roMessagePort")
    screen.setMessagePort(parityPort)
    parityScene = screen.CreateScene("LiveParityReferenceScene")
    if parityScene = invalid
        PraxiLogWrite("[Praxi][Parity570] No se pudo crear LiveParityReferenceScene")
        return
    end if
    screen.show()
    while true
        parityMsg = wait(250, parityPort)
        if type(parityMsg) = "roSGScreenEvent" and parityMsg.isScreenClosed() then exit while
        if parityScene.exitApp = true then exit while
    end while
    return

    ' Build 350: prueba de fase 0 de Invidious, solo con contentId = "invtest".
    ' Las funciones de components/ no son visibles desde source/, por eso la comprobación va aquí.
    if type(args) = "roAssociativeArray" and args.contentId = "invtest"
        testPort = CreateObject("roMessagePort")
        screen.setMessagePort(testPort)
        testScene = screen.CreateScene("PraxiYouTubeTestScene")
        if testScene = invalid
            PraxiLogWrite("[Praxi][InvTest] No se pudo crear PraxiYouTubeTestScene")
            return
        end if
        screen.show()
        while true
            testMsg = wait(250, testPort)
            if type(testMsg) = "roSGScreenEvent" and testMsg.isScreenClosed() then exit while
            if testScene.exitApp = true then exit while
        end while
        return
    end if

    m.port = CreateObject("roMessagePort")
    if m.port = invalid
        PraxiLogWrite("[Praxi] No se pudo crear MessagePort")
        return
    end if
    screen.setMessagePort(m.port)

    scene = screen.CreateScene("MainScene")
    if scene = invalid
        PraxiLogWrite("[Praxi] No se pudo crear MainScene")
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

    while true
        msg = wait(250, m.port)
        if type(msg) = "roSGScreenEvent" and msg.isScreenClosed()
            exit while
        end if
        if type(msg) = "roSGNodeEvent"
            field = msg.getField()
            data = msg.getData()
            if field = "exitApp" and data = true
                PraxiLogWrite("[Praxi][Salir] exitApp recibido por evento: cerrando app")
                exit while
            end if
        end if
        if type(msg) = "roInputEvent"
            info = msg.GetInfo()
            if info.type = "transport"
                status = "unhandled"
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
            PraxiLogWrite("[Praxi][Salir] exitApp leído del campo: cerrando app")
            exit while
        end if
    end while
end sub
