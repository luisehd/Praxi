sub init()
    ' Praxi funciona en local: solo existe la pantalla de selección de perfil al inicio.
    m.profileScreen = m.top.FindNode("profileScreen")
    if m.profileScreen = invalid
        print "[Praxi] Falta la pantalla de selección de perfil"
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
    m.profileFadeTimer = m.top.FindNode("profileFadeTimer")
    m.profileFadeTimer.ObserveField("fire", "OnProfileFadeDone")

    m.profileScreen.ObserveField("choice", "OnProfileChosen")
    m.profileScreen.ObserveField("action", "OnProfileAction")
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
        print "[Praxi] No se pudo crear IntroScreen"
        return false
    end if
    m.introScreen = node
    m.introScreen.visible = false
    m.introScreen.ObserveField("done", "OnIntroDone")
    ' Índice 1: encima del fondo y debajo del selector, que se funde sobre la intro.
    m.top.InsertChild(m.introScreen, 1)
    return true
end function

sub ShowIntro()
    if not EnsureIntroScreen()
        ShowHome()
        return
    end if
    m.introScreen.visible = true
    m.introScreen.CallFunc("StartIntro")
end sub

' Al terminar la intro, el selector de perfiles entra con un fundido de 0.8 s (opacidad 0 → 1)
' encima del último cuadro. Al terminar el fundido, OnProfileFadeDone retira la intro.
' Con perfil activo, o si falta el fundido, se muestra directamente.
sub OnIntroDone(event as Object)
    if event.GetData() <> true then return
    if m.profileChosen or m.profileScreen = invalid or m.profileFade = invalid or m.profileFadeTimer = invalid
        DestroyIntroScreen()
        ShowHome()
        return
    end if
    m.profileScreen.opacity = 0
    ShowHome()
    m.profileFade.control = "start"
    m.profileFadeTimer.control = "start"
end sub

sub OnProfileFadeDone(event as Object)
    DestroyIntroScreen()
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

sub ShowHome()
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
    if m.homeScreen <> invalid
        m.homeScreen.halt = true
        m.homeScreen.visible = false
    end if
    if m.profileScreen = invalid then return
    m.profileScreen.allowBack = m.profileChosen
    m.profileScreen.visible = true
    m.profileScreen.CallFunc("RefreshProfiles")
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
    m.profileChosen = true
    m.profileScreen.visible = false
    m.homeScreen.halt = false
    m.homeScreen.profile = profileId
    m.homeScreen.visible = true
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
        m.profileScreen.CallFunc("RefreshProfiles")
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
