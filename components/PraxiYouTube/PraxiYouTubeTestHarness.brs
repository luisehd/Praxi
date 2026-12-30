' Prueba de fase 0 de Invidious (build 350).
' Solo se ejecuta si la app se lanza con contentId = "invtest". En cualquier otro lanzamiento,
' Main() no llama a estas funciones y el flujo normal no cambia.

function InvTestIsLaunch(args as Dynamic) as Boolean
    if type(args) <> "roAssociativeArray" then return false
    return args.contentId = "invtest"
end function

sub InvTestRun(screen as Object)
    port = CreateObject("roMessagePort")
    screen.setMessagePort(port)
    scene = screen.CreateScene("PraxiYouTubeTestScene")
    if scene = invalid
        PraxiLogWrite("[Praxi][InvTest] No se pudo crear PraxiYouTubeTestScene")
        return
    end if
    screen.show()
    while true
        msg = wait(250, port)
        if type(msg) = "roSGScreenEvent" and msg.isScreenClosed() then exit while
        if scene.exitApp = true then exit while
    end while
end sub
