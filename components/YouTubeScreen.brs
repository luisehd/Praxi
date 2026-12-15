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
    m.innertubeNode = invalid
    m.sessionTimer = invalid
    m.sessionDataFirstLogged = false
    m.dialogObserverRegistered = false
    m.exitDialog = invalid
    m.exitConfirmed = false
    m.exitPending = false
    m.playletExitTimer = m.top.FindNode("playletExitTimer")
    if m.playletExitTimer <> invalid
        m.playletExitTimer.ObserveField("fire", "OnPlayletExitTimer")
    end if
    m.homeSectionsApplied = false
    m.homeLayoutTask = m.top.FindNode("playletHomeLayoutTask")
    m.homeLayoutFeeds = invalid
    m.homeLayoutLoaded = false
    m.homeLayoutLoading = false
    m.pendingHomeScreen = invalid
    if m.homeLayoutTask <> invalid
        m.homeLayoutTask.ObserveField("result", "OnPlayletHomeLayoutLoaded")
    end if
    m.appScreens = invalid
    m.appScreensObserverRegistered = false
    m.searchKeyGrid = invalid
    m.searchKeyboardObserverRegistered = false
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
    m.sessionTimer = CreateObject("roTimespan")
    if m.sessionTimer <> invalid then m.sessionTimer.Mark()
    m.sessionDataFirstLogged = false
    m.exitDialog = invalid
    m.exitConfirmed = false
    m.exitPending = false
    m.homeSectionsApplied = false
    if m.playletExitTimer <> invalid then m.playletExitTimer.control = "stop"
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

        ' Playlet lee playletLibLoadedUrl durante Init/MainSceneContainerChanged.
        ' El BootstrapScene original asigna este contexto antes de crear MainScene.
        m.scene.playletLibLoadedUrl = {
            type: "github-zip"
            link: "https://github.com/iBicha/playlet/releases/download/v0.48.11/playlet-lib.zip"
        }
        m.playletMainScene = CreateObject("roSGNode", "PlayletLib:MainScene")
        if m.playletMainScene = invalid
            m.scene.playletLibLoadedUrl = invalid
            UnregisterPlayletLoadingIndicator()
            ShowLoadError()
            return
        end if

        ' Playlet 0.48.11 está diseñado para HD (1280 × 720), mientras que
        ' Praxi usa FHD (1920 × 1080). Escalar desde el origen evita márgenes.
        m.playletMainScene.scaleRotateCenter = [0, 0]
        m.playletMainScene.scale = [1.5, 1.5]
        m.playletMainScene.translation = [0, 0]

        m.innertubeNode = m.playletMainScene.FindNode("Innertube")
        if m.innertubeNode <> invalid
            m.innertubeNode.ObserveField("sessionData", "OnPlayletSessionDataChanged")
        else
            print "[Praxi][YouTube][Session] Innertube node unavailable"
        end if

        ApplyPraxiBranding()
        m.scene.ObserveField("dialog", "OnPlayletDialogChanged")
        m.dialogObserverRegistered = true
        m.container.AppendChild(m.playletMainScene)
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

function ApplyPraxiBranding() as Void
    if m.playletMainScene = invalid then return

    ' Observa la pantalla enfocada para adaptar el KDF de búsqueda al host FHD.
    m.appScreens = m.playletMainScene.FindNode("AppScreens")
    if m.appScreens <> invalid
        m.appScreens.ObserveField("focusedChild", "OnPlayletAppScreenFocused")
        m.appScreensObserverRegistered = true
    end if

    navBar = m.playletMainScene.FindNode("NavBar")
    if navBar = invalid then return

    ' Sustituye las dos variantes del logotipo de Playlet por la marca local de Praxi.
    compactLogo = navBar.FindNode("LogoFav")
    if compactLogo <> invalid
        compactLogo.uri = "pkg:/images/praxi_logo.png"
        compactLogo.loadDisplayMode = "scaleToFit"
    end if

    expandedLogo = navBar.FindNode("Logo")
    if expandedLogo <> invalid
        expandedLogo.uri = "pkg:/images/praxi_logo.png"
        expandedLogo.loadDisplayMode = "scaleToFit"
        expandedLogo.width = 64
        expandedLogo.height = 42
        brandName = invalid
        if expandedLogo.GetChildCount() > 0 then brandName = expandedLogo.GetChild(0)
        if brandName <> invalid then brandName.text = "Praxi"
    end if

    ' Elimina las entradas de navegación; no se ocultan ni se dejan seleccionables.
    RemovePlayletNavItems(navBar)
end function

function RemovePlayletNavItems(navBar as Object) as Void
    content = navBar.content
    if content = invalid then return

    for index = content.GetChildCount() - 1 to 0 step -1
        item = content.GetChild(index)
        if item <> invalid
            screenName = item.screen
            if screenName = "RemoteScreen" or screenName = "AppInfoScreen"
                content.RemoveChild(item)
            end if
        end if
    end for
end function

function OnPlayletAppScreenFocused(event as Object) as Void
    screen = event.GetData()
    if screen = invalid then return

    if screen.id = "HomeScreen"
        ApplyPraxiHomeSections(screen)
        return
    end if

    if screen.id <> "SearchScreen" or m.searchKeyGrid <> invalid then return

    keyboard = screen.FindNode("keyboard")
    if keyboard = invalid then return
    m.searchKeyGrid = keyboard.keyGrid
    if m.searchKeyGrid = invalid then return

    m.searchKeyGrid.ObserveField("keyDefinitionUri", "OnPlayletSearchKeyboardLayoutChanged")
    m.searchKeyboardObserverRegistered = true
    ApplyPraxiSearchKeyboardLayout()
end function

function ApplyPraxiHomeSections(screen as Object) as Void
    if m.homeSectionsApplied or screen = invalid then return

    if m.homeLayoutLoaded
        AppendPraxiHomeSections(screen, m.homeLayoutFeeds)
        return
    end if

    if m.homeLayoutLoading or m.homeLayoutTask = invalid then return

    m.pendingHomeScreen = screen
    m.homeLayoutLoading = true
    m.homeLayoutTask.control = "RUN"
end function

function OnPlayletHomeLayoutLoaded(event as Object) as Void
    additionalFeeds = event.GetData()
    if Type(additionalFeeds) <> "roArray" then additionalFeeds = []

    m.homeLayoutFeeds = additionalFeeds
    m.homeLayoutLoaded = true
    m.homeLayoutLoading = false

    screen = m.pendingHomeScreen
    m.pendingHomeScreen = invalid
    if screen <> invalid
        AppendPraxiHomeSections(screen, additionalFeeds)
    end if
end function

function AppendPraxiHomeSections(screen as Object, additionalFeeds as Object) as Void
    if m.homeSectionsApplied or screen = invalid then return
    if Type(additionalFeeds) <> "roArray" or additionalFeeds.Count() = 0 then return

    rowList = screen.FindNode("rowList")
    if rowList = invalid then return

    feeds = rowList.feeds
    if Type(feeds) <> "roArray" then feeds = []

    for each feed in additionalFeeds
        feeds.Push(feed)
    end for

    rowList.feeds = feeds
    m.homeSectionsApplied = true
end function

function OnPlayletSearchKeyboardLayoutChanged(event as Object) as Void
    ApplyPraxiSearchKeyboardLayout()
end function

function ApplyPraxiSearchKeyboardLayout() as Void
    if m.searchKeyGrid = invalid then return

    layoutUri = m.searchKeyGrid.keyDefinitionUri
    if layoutUri = invalid then return

    libraryPrefix = "libpkg:/config/search-kb-layout/"
    prefixPosition = Instr(1, layoutUri, libraryPrefix)
    if prefixPosition = 0 then return

    layoutFile = Mid(layoutUri, prefixPosition + Len(libraryPrefix))
    m.searchKeyGrid.keyDefinitionUri = "pkg:/playlet-search-kb-layout/" + layoutFile
end function

function OnPlayletDialogChanged(event as Object) as Void
    dialog = event.GetData()
    if dialog = invalid then return

    messageText = ""
    message = dialog.message
    if Type(message) = "roArray"
        for each line in message
            if Type(line) = "String" or Type(line) = "roString"
                messageText = messageText + " " + line
            end if
        end for
    else if Type(message) = "String" or Type(message) = "roString"
        messageText = message
    end if

    normalizedMessage = LCase(messageText)
    if Instr(1, normalizedMessage, "playlet") = 0 then return
    if Instr(1, normalizedMessage, "salir") = 0 and Instr(1, normalizedMessage, "exit") = 0 then return

    ' Solo se reemplaza el diálogo específico de salida de Playlet.
    dialog.title = "Praxi"
    dialog.message = ["¿Salir al menú principal de Praxi?"]
    dialog.buttons = ["Salir", "Cancelar"]
    m.exitDialog = dialog
    ' Playlet conserva su manejador buttonSelected y cierra el diálogo normalmente.
    ' La salida se procesa después mediante exitChannel y un temporizador diferido.
end function

function OnPlayletSessionDataChanged(event as Object) as Void
    data = event.GetData()
    visitorDataPresent = false
    poTokenPresent = false

    if data <> invalid
        visitorData = data.visitorData
        poToken = data.livingRoomPoTokenId
        visitorDataPresent = visitorData <> invalid and visitorData <> ""
        poTokenPresent = poToken <> invalid and poToken <> ""
    end if

    stage = "refresh"
    if not m.sessionDataFirstLogged
        stage = "first"
        m.sessionDataFirstLogged = true
    end if

    elapsedMs = -1
    if m.sessionTimer <> invalid then elapsedMs = m.sessionTimer.TotalMilliseconds()

    visitorStatus = "missing"
    if visitorDataPresent then visitorStatus = "present"
    poTokenStatus = "missing"
    if poTokenPresent then poTokenStatus = "present"

    ' Nunca registrar valores de sesión, credenciales ni URLs de solicitudes.
    print "[Praxi][YouTube][Session] stage=" + stage + " elapsedMs=" + StrI(elapsedMs) + " visitorData=" + visitorStatus + " livingRoomPoTokenId=" + poTokenStatus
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
    if m.playletExitTimer <> invalid then m.playletExitTimer.control = "stop"
    m.exitPending = false

    if m.searchKeyboardObserverRegistered and m.searchKeyGrid <> invalid
        m.searchKeyGrid.UnobserveField("keyDefinitionUri")
    end if
    m.searchKeyboardObserverRegistered = false
    m.searchKeyGrid = invalid

    if m.appScreensObserverRegistered and m.appScreens <> invalid
        m.appScreens.UnobserveField("focusedChild")
    end if
    m.appScreensObserverRegistered = false
    m.appScreens = invalid

    if m.scene <> invalid and m.exitDialog <> invalid and m.scene.dialog = m.exitDialog
        m.scene.dialog = invalid
    end if
    m.exitDialog = invalid
    if m.dialogObserverRegistered and m.scene <> invalid
        m.scene.UnobserveField("dialog")
        m.dialogObserverRegistered = false
    end if

    if m.library <> invalid
        m.library.UnobserveField("loadStatus")
        m.scene.RemoveChild(m.library)
        m.library = invalid
    end if

    if m.playletMainScene <> invalid
        if m.innertubeNode <> invalid
            m.innertubeNode.UnobserveField("sessionData")
            m.innertubeNode = invalid
        end if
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
    m.sessionTimer = invalid
    m.sessionDataFirstLogged = false
end function

function OnPlayletExit(event as Object) as Void
    if event.GetData() <> true then return
    if m.scene <> invalid then m.scene.exitChannel = false
    if m.exitConfirmed or m.exitPending then return

    ' Playlet dispara exitChannel al seleccionar Salir y también al cerrar
    ' el diálogo. Esperamos a que termine la animación antes de desmontar su árbol.
    m.exitPending = true
    if m.playletExitTimer <> invalid
        m.playletExitTimer.control = "start"
    else
        OnPlayletExitTimer(invalid)
    end if
end function

function OnPlayletExitTimer(event as Dynamic) as Void
    if not m.exitPending or m.exitConfirmed then return

    if m.scene <> invalid and m.scene.dialog <> invalid
        if m.playletExitTimer <> invalid then m.playletExitTimer.control = "start"
        return
    end if

    m.exitPending = false
    m.exitConfirmed = true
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
