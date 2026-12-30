sub init()
    ' Praxi funciona en local: solo existe la pantalla de selección de perfil al inicio.
    m.profileScreen = m.top.FindNode("profileScreen")
    if m.profileScreen = invalid
        PraxiLogWrite("[Praxi] Falta la pantalla de selección de perfil")
        m.startupReady = false
        return
    end if

    m.startupReady = true
    m.startupStarted = false
    m.homeScreen = invalid
    m.introScreen = invalid
    m.debugScreen = invalid
    m.settingsScreen = invalid
    m.profileChosen = false
    m.profileFade = m.top.FindNode("profileFadeIn")
    m.invYouTubeScreen = m.top.FindNode("invYouTubeScreen")
    if m.invYouTubeScreen <> invalid then m.invYouTubeScreen.ObserveField("action", "OnYouTubeScreenAction")

    m.profileScreen.ObserveField("choice", "OnProfileChosen")
    m.profileScreen.ObserveField("action", "OnProfileAction")
    m.profileScreen.ObserveField("visible", "OnScreenVisibleChanged")
    m.skipScreenVeil = false
    m.top.ObserveField("showDebug", "OnShowDebug")
    m.top.ObserveField("showSettings", "OnShowSettings")
end sub

' Se invoca desde Main() después de screen.show(), cuando la escena ya está
' conectada al árbol de foco de roSGScreen.
sub StartApp()
    if m.startupReady <> true or m.startupStarted = true then return
    m.startupStarted = true
    ShowIntro()
end sub

' Intro de inicio: se muestra en cada apertura antes del selector de perfiles.
function EnsureIntroScreen() as Boolean
    if m.introScreen <> invalid then return true
    node = CreateObject("roSGNode", "IntroScreen")
    if node = invalid
        PraxiLogWrite("[Praxi] No se pudo crear IntroScreen")
        return false
    end if
    m.introScreen = node
    m.introScreen.visible = false
    m.introScreen.ObserveField("done", "OnIntroDone")
    ' Encima de todo: la intro se muestra sobre el fondo y el selector.
    m.top.AppendChild(m.introScreen)
    return true
end function

function PraxiIntroVideoEnabled() as Boolean
    section = CreateObject("roRegistrySection", "PraxiDeviceSettings")
    if section = invalid then return true
    stored = section.Read("intro_video_enabled")
    if stored = "" then return true
    return stored = "true"
end function

sub ShowIntro()
    if not PraxiIntroVideoEnabled()
        ShowHome()
        return
    end if
    if not EnsureIntroScreen()
        ShowHome()
        return
    end if
    m.introScreen.visible = true
    m.introScreen.CallFunc("StartIntro")
end sub

' Al terminar la intro, el selector de perfiles entra con un fundido de 0.8 s (opacidad 0 → 1)
' sobre el fondo sólido que dejó el velo de salida de la intro (la intro ya se retiró).
' Con perfil activo, o si falta el fundido, se muestra directamente.
sub OnIntroDone(event as Object)
    if event.GetData() <> true then return
    if m.profileChosen or m.profileScreen = invalid or m.profileFade = invalid
        DestroyIntroScreen()
        ShowHome()
        return
    end if
    DestroyIntroScreen()
    m.profileScreen.opacity = 0
    m.skipScreenVeil = true
    ShowHome()
    m.skipScreenVeil = false
    m.profileFade.control = "start"
end sub

' Transición de cambio de pantalla: la capa screenVeil (color del fondo) se desvanece de 1 a 0
' en 1.2 s con inOutQuad, la misma curva que la aparición de perfiles desde la intro.
sub OnScreenVisibleChanged(event as Object)
    if event.GetData() = true then PlayScreenVeil()
end sub

sub OnScreenFlip(event as Object)
    PlayScreenVeil()
end sub

sub PlayScreenVeil()
    if m.skipScreenVeil = true then return
    veil = m.top.FindNode("screenVeil")
    fade = m.top.FindNode("screenVeilFade")
    if veil = invalid or fade = invalid then return
    fade.control = "stop"
    veil.opacity = 1.0
    m.top.RemoveChild(veil)
    m.top.AppendChild(veil)
    fade.control = "start"
end sub

sub DestroyIntroScreen()
    if m.introScreen = invalid then return
    m.introScreen.UnobserveField("done")
    m.introScreen.CallFunc("StopIntro")
    m.top.RemoveChild(m.introScreen)
    m.introScreen = invalid
end sub

function EnsureHomeScreen() as Boolean
    if m.homeScreen <> invalid then return true
    node = CreateObject("roSGNode", "HomeScreen")
    if node = invalid
        PraxiLogWrite("[Praxi] No se pudo crear HomeScreen")
        return false
    end if
    m.homeScreen = node
    m.homeScreen.visible = false
    m.homeScreen.ObserveField("showProfile", "OnShowProfile")
    m.homeScreen.ObserveField("youtubeAction", "OnYouTubeAction")
    m.homeScreen.ObserveField("visible", "OnScreenVisibleChanged")
    m.homeScreen.ObserveField("screenFlip", "OnScreenFlip")
    m.top.AppendChild(m.homeScreen)
    return true
end function

sub OnYouTubeAction(event as Object)
    action = SafeStr(event.GetData())
    PraxiLogWrite("[Praxi][YouTube][MainScene] evento recibido action=" + action)
    if action <> "open" then return
    OpenInvYouTubeScreen()
end sub

sub StopYouTubeModule()
    if m.invYouTubeScreen = invalid then return
    if m.invYouTubeScreen.visible = true then m.invYouTubeScreen.CallFunc("Shutdown")
    m.invYouTubeScreen.visible = false
    m.invYouTubeScreen.SetFocus(false)
end sub

sub OpenInvYouTubeScreen()
    DestroySettingsScreen()
    DestroyDebugScreen()
    if m.profileScreen <> invalid then m.profileScreen.visible = false
    if m.homeScreen <> invalid
        m.homeScreen.youtubeAction = ""
        m.homeScreen.halt = true
        m.homeScreen.visible = false
    end if
    if m.invYouTubeScreen = invalid
        PraxiLogWrite("[Praxi][InvYouTube] PraxiYouTubeScreen no disponible")
        return
    end if
    m.invYouTubeScreen.CallFunc("Shutdown")
    m.invYouTubeScreen.visible = true
    m.invYouTubeScreen.CallFunc("Open")
    m.invYouTubeScreen.SetFocus(true)
end sub

' Ajustes del módulo YouTube: cierra el módulo y abre la pantalla principal de Ajustes en la categoría YouTube.
sub OpenSettingsFromYouTube()
    StopYouTubeModule()
    DestroyDebugScreen()
    if m.profileScreen <> invalid then m.profileScreen.visible = false
    if m.homeScreen <> invalid then m.homeScreen.halt = true
    if not EnsureSettingsScreen() then return
    m.settingsScreen.startCategory = 3
    m.settingsScreen.visible = true
    m.settingsScreen.SetFocus(true)
end sub

sub OnYouTubeScreenAction(event as Object)
    accion = SafeStr(event.GetData())
    if accion = "settings"
        OpenSettingsFromYouTube()
        return
    end if
    if accion <> "close" then return
    if m.invYouTubeScreen <> invalid
        m.invYouTubeScreen.visible = false
        m.invYouTubeScreen.SetFocus(false)
    end if
    if m.homeScreen <> invalid
        m.homeScreen.halt = false
        m.homeScreen.visible = true
        m.homeScreen.SetFocus(true)
        m.homeScreen.start = true
        m.homeScreen.CallFunc("RefocusMenu")
    end if
end sub

function EnsureSettingsScreen() as Boolean
    if m.settingsScreen <> invalid then return true
    node = CreateObject("roSGNode", "SettingsScreen")
    if node = invalid then return false
    m.settingsScreen = node
    m.settingsScreen.visible = false
    m.settingsScreen.ObserveField("action", "OnSettingsAction")
    m.settingsScreen.ObserveField("visible", "OnScreenVisibleChanged")
    m.top.AppendChild(m.settingsScreen)
    return true
end function

function EnsureDebugScreen() as Boolean
    if m.debugScreen <> invalid then return true
    node = CreateObject("roSGNode", "DebugScreen")
    if node = invalid then return false
    m.debugScreen = node
    m.debugScreen.visible = false
    m.debugScreen.ObserveField("visible", "OnScreenVisibleChanged")
    m.debugScreen.ObserveField("action", "OnDebugAction")
    m.top.AppendChild(m.debugScreen)
    return true
end function

sub DestroySettingsScreen()
    if m.settingsScreen = invalid then return
    m.settingsScreen.CallFunc("Shutdown")
    m.settingsScreen.visible = false
    m.settingsScreen.SetFocus(false)
    m.settingsScreen.UnobserveField("action")
    m.settingsScreen.UnobserveField("visible")
    m.top.RemoveChild(m.settingsScreen)
    m.settingsScreen = invalid
end sub

sub DestroyDebugScreen()
    if m.debugScreen = invalid then return
    m.debugScreen.visible = false
    m.debugScreen.SetFocus(false)
    m.debugScreen.UnobserveField("action")
    m.debugScreen.UnobserveField("visible")
    m.top.RemoveChild(m.debugScreen)
    m.debugScreen = invalid
end sub

sub OnShowSettings(event as Object)
    if event.GetData() <> true then return
    m.top.showSettings = false
    StopYouTubeModule()
    DestroyDebugScreen()
    if m.profileScreen <> invalid then m.profileScreen.visible = false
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
        StopYouTubeModule()
        if m.homeScreen <> invalid
            m.homeScreen.visible = true
            m.homeScreen.SetFocus(true)
            m.homeScreen.start = true
            m.homeScreen.CallFunc("RefocusMenu")
        end if
    end if
end sub

sub ShowHome()
    if not m.profileChosen
        ShowProfile()
        return
    end if
    StopYouTubeModule()
    DestroySettingsScreen()
    DestroyDebugScreen()
    if m.profileScreen <> invalid then m.profileScreen.visible = false
    if not EnsureHomeScreen() then return
    m.homeScreen.visible = true
    m.homeScreen.SetFocus(true)
    m.homeScreen.start = true
end sub

sub ShowProfile()
    if m.homeScreen <> invalid
        m.homeScreen.halt = true
        m.homeScreen.visible = false
    end if
    StopYouTubeModule()
    DestroySettingsScreen()
    DestroyDebugScreen()
    if m.profileScreen = invalid then return
    m.profileScreen.allowBack = m.profileChosen
    m.profileScreen.visible = true
    m.profileScreen.SetFocus(true)
end sub

sub OnProfileChosen(event as Object)
    profileId = SafeStr(event.GetData())
    if profileId = "" then return
    if not EnsureHomeScreen()
        if m.profileScreen <> invalid
            m.profileScreen.visible = true
            m.profileScreen.SetFocus(true)
        end if
        return
    end if
    m.homeScreen.visible = false
    m.homeScreen.halt = true
    StopYouTubeModule()
    DestroySettingsScreen()
    DestroyDebugScreen()
    m.profileChosen = true
    m.profileScreen.visible = false
    PraxiLogWrite("[Praxi][Navegación] Transición | selector=Perfil | destino=Principal")
    m.homeScreen.profile = profileId
    m.homeScreen.halt = false
    ' Hacer visible HomeScreen antes de emitir start: OnStart evalúa top.visible
    ' al sincronizar MenuScreen y, si aún es false, deja el menú oculto.
    m.homeScreen.visible = true
    PraxiLogWrite("[Praxi][Navegación] HomeScreen visible")
    m.homeScreen.SetFocus(true)
    m.homeScreen.start = true
end sub

sub OnProfileAction(event as Object)
    action = SafeStr(event.GetData())
    if action = "back" and m.profileChosen
        m.profileScreen.visible = false
        if m.homeScreen <> invalid
            m.homeScreen.halt = false
            m.homeScreen.visible = true
            m.homeScreen.SetFocus(true)
            m.homeScreen.start = true
            m.homeScreen.CallFunc("RefocusMenu")
        end if
    else if action = "profileRemoved"
        m.profileChosen = false
        if m.homeScreen <> invalid
            m.homeScreen.halt = true
            m.homeScreen.visible = false
        end if
        m.profileScreen.allowBack = false
        m.profileScreen.SetFocus(true)
    end if
end sub

sub OnShowProfile(event as Object)
    if event.GetData() <> true then return
    ShowProfile()
end sub

sub OnShowDebug(event as Object)
    if event.GetData() <> true then return
    m.top.showDebug = false
    StopYouTubeModule()
    DestroySettingsScreen()
    if m.profileScreen <> invalid then m.profileScreen.visible = false
    if m.homeScreen <> invalid then m.homeScreen.halt = true
    if not EnsureDebugScreen() then return
    m.debugScreen.visible = true
    m.debugScreen.SetFocus(true)
end sub

sub OnDebugAction(event as Object)
    action = SafeStr(event.GetData())
    if action = "close"
        CloseDebug()
        ShowHome()
    end if
end sub

sub CloseDebug()
    DestroyDebugScreen()
end sub
