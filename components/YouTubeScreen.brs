' Integración de Playlet como módulo interno de Praxi.
' La biblioteca se carga bajo demanda; no se inicia una segunda aplicación.

function Init()
    m.scene = m.top.GetScene()
    m.top.focusable = true
    m.originalPalette = m.scene.palette
    m.container = m.top.FindNode("MainSceneContainer")
    m.loadingGroup = m.top.FindNode("loadingGroup")
    m.loadingSpinner = m.top.FindNode("loadingSpinner")
    m.loadingLabel = m.top.FindNode("loadingLabel")
    m.playletLoadingIndicator = m.top.FindNode("playletLoadingIndicator")
    m.loadingIndicatorRegistered = false
    m.hadPreviousLoadingIndicator = false
    m.previousLoadingIndicator = invalid
    m.library = invalid
    m.playletMainScene = invalid
    if m.scene <> invalid
        m.scene.ObserveField("exitChannel", "OnPlayletExit")
    end if
end function

function Open() as Boolean
    if m.scene = invalid or m.container = invalid
        ShowLoadError()
        return false
    end if
    if m.playletMainScene <> invalid or m.library <> invalid
        return true
    end if

    m.scene.launchArgs = {}
    m.scene.inputArgs = invalid
    m.scene.exitChannel = false
    m.loadingLabel.text = "Conectando con YouTube..."
    m.loadingGroup.visible = true
    m.loadingSpinner.control = "start"

    m.library = m.scene.CreateChild("ComponentLibrary")
    if m.library = invalid
        ShowLoadError()
        return false
    end if
    m.library.ObserveField("loadStatus", "OnLibraryLoadStatusChanged")
    m.library.uri = "https://github.com/iBicha/playlet/releases/download/v0.48.11/playlet-lib.zip"
    return true
end function

function OnLibraryLoadStatusChanged(event as Object) as Void
    if m.library = invalid then return
    status = m.library.loadStatus
    if status = "ready"
        m.library.UnobserveField("loadStatus")
        m.scene.RemoveChild(m.library)
        m.library = invalid

        ' PlayletLib espera que el host registre el indicador global antes de
        ' crear MainScene: su primer cambio de contenedor lo oculta.
        if not RegisterPlayletLoadingIndicator()
            ShowLoadError()
            return
        end if

        m.playletMainScene = CreateObject("roSGNode", "PlayletLib:MainScene")
        if m.playletMainScene = invalid
            UnregisterPlayletLoadingIndicator()
            ShowLoadError()
            return
        end if
        m.container.AppendChild(m.playletMainScene)
        m.scene.playletLibLoadedUrl = {
            type: "github-zip"
            link: "https://github.com/iBicha/playlet/releases/download/v0.48.11/playlet-lib.zip"
        }
        m.scene.libSceneCreated = true
        SetPlayletLogLevel()
        m.loadingSpinner.control = "stop"
        m.loadingGroup.visible = false
        return
    end if

    if status = "failed"
        m.library.UnobserveField("loadStatus")
        m.scene.RemoveChild(m.library)
        m.library = invalid
        ShowLoadError()
    end if
end function

function SetPlayletLogLevel() as Void
    if m.global <> invalid and m.global.HasField("logger")
        logger = m.global.GetField("logger")
        if logger <> invalid then logger.logLevel = -1
    end if
end function

function RegisterPlayletLoadingIndicator() as Boolean
    if m.loadingIndicatorRegistered then return true
    if m.global = invalid or m.playletLoadingIndicator = invalid then return false

    m.hadPreviousLoadingIndicator = m.global.HasField("loadingIndicator")
    if m.hadPreviousLoadingIndicator
        m.previousLoadingIndicator = m.global.GetField("loadingIndicator")
        m.global.SetField("loadingIndicator", m.playletLoadingIndicator)
    else
        m.global.AddFields({
            loadingIndicator: m.playletLoadingIndicator
        })
    end if

    m.playletLoadingIndicator.visible = false
    m.playletLoadingIndicator.message = ""
    m.loadingIndicatorRegistered = true
    return true
end function

function UnregisterPlayletLoadingIndicator() as Void
    if not m.loadingIndicatorRegistered then return

    if m.global <> invalid
        if m.hadPreviousLoadingIndicator
            m.global.SetField("loadingIndicator", m.previousLoadingIndicator)
        else if m.global.HasField("loadingIndicator")
            m.global.RemoveField("loadingIndicator")
        end if
    end if

    m.loadingIndicatorRegistered = false
    m.hadPreviousLoadingIndicator = false
    m.previousLoadingIndicator = invalid
end function

function ShowLoadError() as Void
    m.loadingSpinner.control = "stop"
    m.loadingGroup.visible = true
    m.loadingLabel.text = "No se pudo cargar YouTube. Pulsa OK para reintentar o Atrás para volver."
end function

function Close() as Boolean
    ClosePlaylet()
    m.top.action = "close"
    return true
end function

function ClosePlaylet() as Void
    if m.library <> invalid
        m.library.UnobserveField("loadStatus")
        m.scene.RemoveChild(m.library)
        m.library = invalid
    end if

    if m.playletMainScene <> invalid
        videoQueue = m.playletMainScene.FindNode("VideoQueue")
        if videoQueue <> invalid
            videoQueue.closePlayer = true
            videoQueue.clearQueue = true
        end if
        webServer = m.playletMainScene.FindNode("WebServer")
        if webServer <> invalid then webServer.CallFunc("StopServer", invalid)
        dialServer = m.playletMainScene.FindNode("DialServer")
        if dialServer <> invalid then dialServer.CallFunc("StopServer", invalid)
        loungeService = m.playletMainScene.FindNode("LoungeService")
        if loungeService <> invalid then loungeService.CallFunc("StopService", invalid)
        if m.container <> invalid then m.container.RemoveChild(m.playletMainScene)
        m.playletMainScene = invalid
    end if

    if m.scene <> invalid
        m.scene.libSceneCreated = false
        m.scene.playletLibLoadedUrl = invalid
        m.scene.exitChannel = false
        m.scene.palette = m.originalPalette
    end if
    if m.loadingSpinner <> invalid then m.loadingSpinner.control = "stop"
    if m.loadingGroup <> invalid then m.loadingGroup.visible = false
    UnregisterPlayletLoadingIndicator()
end function

function OnPlayletExit(event as Object) as Void
    if event.GetData() <> true then return
    m.scene.exitChannel = false
    ClosePlaylet()
    m.top.action = "close"
end function

function OnKeyEvent(key as String, press as Boolean) as Boolean
    if not press then return false
    if key = "back"
        if m.playletMainScene <> invalid
            return false
        end if
        Close()
        return true
    end if
    if key = "OK" and m.library = invalid and m.playletMainScene = invalid
        Open()
        return true
    end if
    if m.library <> invalid
        return true
    end if
    return false
end function
