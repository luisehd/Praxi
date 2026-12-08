sub init()
    ' Solo existen al inicio las pantallas necesarias para el registro y la selección de perfil.
    m.setupScreen = m.top.FindNode("setupScreen")
    m.profileScreen = m.top.FindNode("profileScreen")
    if m.setupScreen = invalid or m.profileScreen = invalid
        print "[Praxi] Faltan las pantallas imprescindibles de arranque"
        m.startupReady = false
        return
    end if

    m.startupReady = true
    m.startupStarted = false
    m.homeScreen = invalid
    m.debugScreen = invalid
    m.settingsScreen = invalid
    m.profileChosen = false

    m.profileScreen.ObserveField("choice", "OnProfileChosen")
    m.top.ObserveField("showDebug", "OnShowDebug")
    m.top.ObserveField("showSettings", "OnShowSettings")
    m.top.ObserveField("sessionStale", "OnSessionStale")
end sub

' Se invoca desde Main() después de screen.show(), cuando la escena ya está
' conectada al árbol de foco de roSGScreen.
sub StartApp()
    if m.startupReady <> true or m.startupStarted = true then return
    m.startupStarted = true

    if PraxiDemoMode() or v4a26()
        ShowHome()
    else
        ShowSetup()
    end if
end sub

function EnsureHomeScreen() as Boolean
    if m.homeScreen <> invalid then return true
    node = CreateObject("roSGNode", "HomeScreen")
    if node = invalid
        print "[Praxi] No se pudo crear HomeScreen"
        return false
    end if
    m.homeScreen = node
    m.homeScreen.visible = false
    m.homeScreen.ObserveField("showProfile", "OnShowProfile")
    m.top.AppendChild(m.homeScreen)
    return true
end function

function EnsureSettingsScreen() as Boolean
    if m.settingsScreen <> invalid then return true
    node = CreateObject("roSGNode", "SettingsScreen")
    if node = invalid then return false
    m.settingsScreen = node
    m.settingsScreen.visible = false
    m.settingsScreen.ObserveField("action", "OnSettingsAction")
    m.top.AppendChild(m.settingsScreen)
    return true
end function

function EnsureDebugScreen() as Boolean
    if m.debugScreen <> invalid then return true
    node = CreateObject("roSGNode", "DebugScreen")
    if node = invalid then return false
    m.debugScreen = node
    m.debugScreen.visible = false
    m.debugScreen.ObserveField("action", "OnDebugAction")
    m.top.AppendChild(m.debugScreen)
    return true
end function

sub DestroySettingsScreen()
    if m.settingsScreen = invalid then return
    m.settingsScreen.UnobserveField("action")
    m.top.RemoveChild(m.settingsScreen)
    m.settingsScreen = invalid
end sub

sub DestroyDebugScreen()
    if m.debugScreen = invalid then return
    m.debugScreen.UnobserveField("action")
    m.top.RemoveChild(m.debugScreen)
    m.debugScreen = invalid
end sub

sub OnShowSettings(event as Object)
    if event.GetData() <> true then return
    m.top.showSettings = false
    if not EnsureSettingsScreen() then return
    if m.homeScreen <> invalid then m.homeScreen.halt = true
    m.settingsScreen.visible = true
    m.settingsScreen.SetFocus(true)
end sub

sub OnSettingsAction(event as Object)
    action = SafeStr(event.GetData())
    if action = "historyCleared"
        if m.homeScreen <> invalid then m.homeScreen.CallFunc("ClearHistoryMemory")
    else if action = "close"
        DestroySettingsScreen()
        if m.homeScreen <> invalid
            m.homeScreen.visible = true
            m.homeScreen.SetFocus(true)
            m.homeScreen.start = true
            m.homeScreen.CallFunc("RefocusMenu")
        end if
    end if
end sub

sub ShowSetup()
    if PraxiDemoMode()
        ShowHome()
        return
    end if
    if m.setupScreen = invalid then return
    if m.homeScreen <> invalid
        m.homeScreen.halt = true
        m.homeScreen.visible = false
    end if
    m.setupScreen.visible = true
    m.setupScreen.status = "Conectando con Praxi · Preparando tu entretenimiento..."
    m.renewing = false
    m.retryDelay = 0
    RegisterAccount()
end sub

sub ShowHome()
    if m.setupScreen <> invalid then m.setupScreen.visible = false
    if not m.profileChosen
        ShowProfile()
        return
    end if
    if not EnsureHomeScreen() then return
    m.homeScreen.visible = true
    m.homeScreen.SetFocus(true)
    m.homeScreen.start = true
end sub

sub ShowProfile()
    if m.setupScreen <> invalid then m.setupScreen.visible = false
    if m.homeScreen <> invalid
        m.homeScreen.halt = true
        m.homeScreen.visible = false
    end if
    if m.profileScreen = invalid then return
    m.profileScreen.visible = true
    m.profileScreen.SetFocus(true)
end sub

sub OnProfileChosen(event as Object)
    profile = SafeStr(event.GetData())
    if profile <> "kids" and profile <> "adult" then return
    if not EnsureHomeScreen()
        if m.profileScreen <> invalid
            m.profileScreen.visible = true
            m.profileScreen.SetFocus(true)
        end if
        return
    end if
    m.profileChosen = true
    m.profileScreen.visible = false
    m.homeScreen.profile = profile
    m.homeScreen.visible = true
    m.homeScreen.SetFocus(true)
    m.homeScreen.start = true
end sub

sub OnShowProfile(event as Object)
    if event.GetData() <> true then return
    ShowProfile()
end sub

sub OnShowDebug(event as Object)
    if event.GetData() <> true then return
    m.top.showDebug = false
    if m.homeScreen <> invalid then m.homeScreen.halt = true
    if not EnsureDebugScreen() then return
    m.debugScreen.visible = true
    m.debugScreen.SetFocus(true)
end sub

sub OnDebugAction(event as Object)
    action = SafeStr(event.GetData())
    if action = "renew"
        CloseDebug()
        m.top.sessionStale = true
    else if action = "wipe"
        v4a24()
        CloseDebug()
        ShowSetup()
    else if action = "close"
        CloseDebug()
        ShowHome()
    end if
end sub

sub CloseDebug()
    DestroyDebugScreen()
end sub

sub OnSessionStale(event as Object)
    if event.GetData() <> true then return
    m.top.sessionStale = false
    if PraxiDemoMode() then return
    if m.renewing = true then return
    if not v4a26() then return
    RegisterAccount()
end sub

sub RegisterAccount()
    ' Modo demo permanente: omite el alta y toda validación de cuenta.
    ' No genera, guarda ni simula credenciales o tokens.
    if PraxiDemoMode()
        m.renewing = false
        if m.retryTimer <> invalid then m.retryTimer.control = "stop"
        ShowHome()
        return
    end if

    m.renewing = true
    v4a27()
    m.fp = v4a34()
    t = Api_OpTask("snToken", m.fp)
    if t = invalid
        RenewFailed("sin plantilla de alta")
        return
    end if
    if m.regTask <> invalid then m.regTask.control = "STOP"
    m.regTask = t
    m.regTask.ObserveField("rawResp", "OnRenewSnToken")
    m.regTask.ObserveField("error",   "OnRenewError")
    m.regTask.control = "RUN"
end sub

sub OnRenewSnToken(event as Object)
    data = Api_ParseOp(event.GetData())
    if data = invalid or not IsValidStr(data.snToken)
        RenewFailed("snToken sin token")
        return
    end if
    if IsValidStr(data.sn)
        m.newSn = data.sn
    else
        k = v4a21()
        m.newSn = v4a16(data.snToken + SafeStr(k.snSecret))
    end if
    m.newSnToken = data.snToken
    t = Api_OpTask("active", { snToken: m.newSnToken, sn: m.newSn })
    if t = invalid
        RenewFailed("sin plantilla de activacion")
        return
    end if
    if m.actTask <> invalid then m.actTask.control = "STOP"
    m.actTask = t
    m.actTask.ObserveField("rawResp", "OnRenewActive")
    m.actTask.ObserveField("error",   "OnRenewError")
    m.actTask.control = "RUN"
end sub

sub OnRenewActive(event as Object)
    data = Api_ParseOp(event.GetData())
    if data = invalid or not IsValidStr(data.userId)
        RenewFailed("active sin userId")
        return
    end if
    portalCode = "masnew"
    if data.portalCodeList <> invalid and data.portalCodeList.Count() > 0
        portalCode = data.portalCodeList[0].portalCode
    else if IsValidStr(data.portalCode)
        portalCode = data.portalCode
    end if
    id = v4a27()
    v4a23({
        sn:         m.newSn,
        snToken:    m.newSnToken,
        drmId:      id.drmId,
        reserve1:   id.reserve1,
        userId:     data.userId,
        userToken:  SafeStr(data.userToken),
        portalCode: portalCode
    })
    m.renewing = false
    if m.retryTimer <> invalid then m.retryTimer.control = "stop"
    ShowHome()
end sub

sub OnRenewError(event as Object)
    RenewFailed(SafeStr(event.GetData()))
end sub

sub RenewFailed(why as String)
    m.renewing = false
    if v4a26() then return
    if m.retryDelay = invalid or m.retryDelay < 5
        m.retryDelay = 5
    else
        m.retryDelay = m.retryDelay * 2
        if m.retryDelay > 60 then m.retryDelay = 60
    end if
    m.setupScreen.status = "Sin conexion. Reintentando en " + m.retryDelay.ToStr() + " s..."
    if m.retryTimer = invalid
        m.retryTimer = CreateObject("roSGNode", "Timer")
        m.retryTimer.repeat = false
        m.retryTimer.ObserveField("fire", "OnRetryTick")
    end if
    m.retryTimer.control = "stop"
    m.retryTimer.duration = m.retryDelay
    m.retryTimer.control = "start"
end sub

sub OnRetryTick(event as Object)
    if v4a26() then return
    m.setupScreen.status = "Conectando con Praxi · Preparando tu entretenimiento..."
    RegisterAccount()
end sub
