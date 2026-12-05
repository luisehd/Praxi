sub Main()
    info = CreateObject("roAppInfo")
    screen = CreateObject("roSGScreen")
    m.port = CreateObject("roMessagePort")
    screen.setMessagePort(m.port)
    scene = screen.CreateScene("MainScene")
    scene.observeField("exitApp", m.port)
    screen.show()
    while true
        msg = wait(0, m.port)
        if type(msg) = "roSGScreenEvent" and msg.isScreenClosed()
            exit while
        end if
        if type(msg) = "roSGNodeEvent" and msg.getField() = "exitApp" and msg.getData() = true
            exit while
        end if
    end while
end sub
