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
    m.youtubeActive = false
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
    m.searchKeyboardTimerObserved = false
    m.searchKeyboardAttempts = 0
    m.homeRowList = invalid
    m.homeFocusAttempts = 0
    m.praxiYouTubeProfileId = ""
    m.praxiNavItemsList = invalid
    m.praxiPerfilScreen = invalid
    m.praxiPerfilLabel = invalid
    m.praxiPerfilButton = invalid
    m.praxiBackDialog = invalid
    m.playletPerfilFocusTimer = invalid
    m.playletPerfilFocusObserved = false
    if m.scene <> invalid
        m.scene.ObserveField("exitChannel", "OnPlayletExit")
    end if
end function

function Open() as Boolean
    print "[Praxi][YouTube][Open] YouTubeScreen.Open iniciado"
    if m.scene = invalid or m.container = invalid
        print "[Praxi][YouTube][Open] error: scene o contenedor no disponible"
        ShowLoadError()
        return false
    end if
    if m.playletMainScene <> invalid
        print "[Praxi][YouTube][Open] MainScene ya existe"
        return true
    end if

    m.youtubeActive = true
    ' Si la biblioteca ya está cargada, conserva su sistema libpkg: y crea
    ' una nueva instancia de MainScene sin descargar ni registrar otra vez.
    if m.library <> invalid
        libraryStatus = m.library.loadStatus
        print "[Praxi][YouTube][Library] reutilizando biblioteca; estado=" + libraryStatus
        if libraryStatus = "ready"
            return CreatePlayletMainScene()
        end if
        m.loadingLabel.text = "Conectando con YouTube..."
        m.loadingGroup.visible = true
        m.loadingSpinner.control = "start"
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
    if m.playletExitTimer <> invalid then m.playletExitTimer.control = "stop"
    m.loadingLabel.text = "Conectando con YouTube..."
    m.loadingGroup.visible = true
    m.loadingSpinner.control = "start"

    print "[Praxi][YouTube][Library] creando ComponentLibrary"
    m.library = m.scene.CreateChild("ComponentLibrary")
    if m.library = invalid
        print "[Praxi][YouTube][Library] error: no se pudo crear ComponentLibrary"
        ShowLoadError()
        return false
    end if
    m.library.ObserveField("loadStatus", "OnLibraryLoadStatusChanged")
    ' La biblioteca Playlet 0.48.11 viene dentro del paquete (libs/); no se descarga.
    m.library.uri = "pkg:/libs/playlet-lib.zip"
    print "[Praxi][YouTube][Library] nodo creado; biblioteca local configurada; esperando loadStatus"
    return true
end function

function OnLibraryLoadStatusChanged(event as Object) as Void
    if m.library = invalid
        print "[Praxi][YouTube][Library] cambio de estado ignorado; nodo no disponible"
        return
    end if
    status = m.library.loadStatus
    print "[Praxi][YouTube][Library] loadStatus=" + status
    if status = "ready"
        m.library.UnobserveField("loadStatus")

        ' No retirar ComponentLibrary: los servicios de Playlet leen archivos
        ' mediante libpkg: durante toda la vida de MainScene y sus reaperturas.
        if m.youtubeActive
            print "[Praxi][YouTube][Library] lista; iniciando creación de MainScene"
            CreatePlayletMainScene()
        else
            print "[Praxi][YouTube][Library] lista, pero YouTube ya no está activo"
        end if
        return
    end if

    if status = "failed"
        print "[Praxi][YouTube][Library] descarga/carga fallida"
        m.library.UnobserveField("loadStatus")
        m.scene.RemoveChild(m.library)
        m.library = invalid
        ShowLoadError()
    end if
end function

function CreatePlayletMainScene() as Boolean
    print "[Praxi][YouTube][MainScene] creación solicitada"
    if not m.youtubeActive
        print "[Praxi][YouTube][MainScene] creación cancelada; módulo inactivo"
        return false
    end if
    if m.library = invalid
        print "[Praxi][YouTube][MainScene] creación cancelada; biblioteca no disponible"
        return false
    end if
    if m.library.loadStatus <> "ready"
        print "[Praxi][YouTube][MainScene] creación cancelada; biblioteca aún no está lista"
        return false
    end if
    if m.playletMainScene <> invalid
        print "[Praxi][YouTube][MainScene] instancia ya creada"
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
    if m.playletExitTimer <> invalid then m.playletExitTimer.control = "stop"
    m.loadingLabel.text = "Conectando con YouTube..."
    m.loadingGroup.visible = true
    m.loadingSpinner.control = "start"

    ' PlayletLib espera que el host registre el indicador global antes de
    ' crear MainScene: su primer cambio de contenedor lo oculta.
    if not RegisterPlayletLoadingIndicator()
        print "[Praxi][YouTube][MainScene] error: no se pudo registrar loadingIndicator"
        ShowLoadError()
        return false
    end if

    ' Sin perfil activo no hay datos de YouTube que cargar.
    profileId = PraxiYouTubeActiveProfileId()
    if profileId = ""
        print "[Praxi][YouTube][MainScene] error: no hay perfil local activo"
        UnregisterPlayletLoadingIndicator()
        ShowLoadError()
        return false
    end if
    print "[Praxi][YouTube][MainScene] perfil local activo disponible"
    ' Los favoritos, el historial y las preferencias son del perfil activo: se cargan antes de crear Playlet.
    PraxiYouTubeDiscardLegacyData()
    PraxiYouTubeRemoveLoginData()
    PraxiYouTubeLoadProfile(profileId)
    PraxiYouTubeForceDiagnosticsOff()
    m.homeFocusAttempts = 0

    ' Playlet lee playletLibLoadedUrl durante Init/MainSceneContainerChanged.
    m.scene.playletLibLoadedUrl = {
        type: "local"
        link: "pkg:/libs/playlet-lib.zip"
    }
    print "[Praxi][YouTube][MainScene] creando nodo PlayletLib:MainScene"
    m.playletMainScene = CreateObject("roSGNode", "PlayletLib:MainScene")
    if m.playletMainScene = invalid
        print "[Praxi][YouTube][MainScene] error: CreateObject devolvió invalid"
        UnregisterPlayletLoadingIndicator()
        ShowLoadError()
        return false
    end if
    print "[Praxi][YouTube][MainScene] nodo creado correctamente"
    m.praxiYouTubeProfileId = profileId
    PraxiYouTubeLogPlayletPrefs()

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
    print "[Praxi][YouTube][MainScene] agregado a MainSceneContainer"
    m.scene.libSceneCreated = true
    ' Tras montar Playlet, Inicio recibe el foco en la barra lateral (ver FocusPraxiHomeTab).
    homeFocusTimer = m.top.FindNode("playletHomeFocusTimer")
    if homeFocusTimer <> invalid
        if m.homeFocusObserved <> true
            homeFocusTimer.ObserveField("fire", "OnPlayletHomeFocusTimer")
            m.homeFocusObserved = true
        end if
        homeFocusTimer.control = "stop"
        homeFocusTimer.control = "start"
    end if
    SetPlayletLogLevel()
    m.loadingSpinner.control = "stop"
    m.loadingGroup.visible = false
    return true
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

    ' Al cambiar de pestaña en la barra, Buscar se muestra sin recibir el foco. El KDF de Praxi
    ' se prepara entonces, no solo al enfocar la pantalla (ver OnPlayletSearchKeyboardTimer).
    ' Los temporizadores son del módulo y se observan una sola vez; la barra de Playlet cambia en cada apertura.
    m.playletSearchKeyboardTimer = m.top.FindNode("playletSearchKeyboardTimer")
    if m.playletSearchKeyboardTimer <> invalid
        if not m.searchKeyboardTimerObserved
            m.playletSearchKeyboardTimer.ObserveField("fire", "OnPlayletSearchKeyboardTimer")
            m.searchKeyboardTimerObserved = true
        end if
    end if
    if navBar.itemsList <> invalid
        m.praxiNavItemsList = navBar.itemsList
        m.praxiNavItemsList.ObserveField("itemFocused", "OnPlayletNavItemFocused")
    end if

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

    ' La navegación usa solo las cinco pestañas acordadas y abre Inicio al entrar.
    ConfigurePraxiNavItems(navBar)
end function

function ConfigurePraxiNavItems(navBar as Object) as Void
    if navBar = invalid then return

    ' NavBar aplica initialFocus cuando su lista recibe foco por primera vez.
    navBar.initialFocus = 0
    content = navBar.content
    if content = invalid then return

    ' Reutiliza los nodos originales para conservar iconos y comportamiento.
    itemsByScreen = {}
    for index = 0 to content.GetChildCount() - 1
        item = content.GetChild(index)
        if item <> invalid
            screenName = item.screen
            if screenName = "HomeScreen" or screenName = "BookmarksScreen" or screenName = "SearchScreen" or screenName = "ProfileScreen" or screenName = "SettingsScreen"
                itemsByScreen[screenName] = item
            end if
        end if
    end for

    screenOrder = ["HomeScreen", "BookmarksScreen", "SearchScreen", "ProfileScreen", "SettingsScreen"]
    labels = ["Inicio", "Favoritos", "Buscar", "Perfil", "Ajustes"]

    ' No reconstruir parcialmente la barra si una versión futura cambia sus nodos.
    for index = 0 to screenOrder.Count() - 1
        if not itemsByScreen.DoesExist(screenOrder[index]) then return
    end for

    ' Se conservan las cinco instancias existentes y se descartan Remote e Info.
    for index = content.GetChildCount() - 1 to 0 step -1
        content.RemoveChild(content.GetChild(index))
    end for

    for index = 0 to screenOrder.Count() - 1
        item = itemsByScreen[screenOrder[index]]
        item.text = labels[index]
        content.AppendChild(item)
    end for
end function

function OnPlayletAppScreenFocused(event as Object) as Void
    screen = event.GetData()
    if screen = invalid then return

    if screen.id = "HomeScreen"
        ApplyPraxiHomeSections(screen)
        return
    end if

    if screen.id = "ProfileScreen"
        PreparePraxiProfileScreen(screen)
        return
    end if

    if screen.id <> "SearchScreen" then return
    PreparePraxiSearchKeyboard(screen)
end function

function PreparePraxiSearchKeyboard(screen as Object) as Void
    if screen = invalid or m.searchKeyGrid <> invalid then return

    keyboard = screen.FindNode("keyboard")
    if keyboard = invalid then return
    m.searchKeyGrid = keyboard.keyGrid
    if m.searchKeyGrid = invalid then return

    m.searchKeyGrid.ObserveField("keyDefinitionUri", "OnPlayletSearchKeyboardLayoutChanged")
    m.searchKeyboardObserverRegistered = true
    ApplyPraxiSearchKeyboardLayout()
end function

function OnPlayletNavItemFocused(event as Object) as Void
    m.searchKeyboardAttempts = 0
    timer = m.playletSearchKeyboardTimer
    if timer <> invalid then timer.control = "start"
end function

function OnPlayletSearchKeyboardTimer(event as Object) as Void
    if m.appScreens = invalid or m.searchKeyGrid <> invalid then return

    found = false
    for i = 0 to m.appScreens.getChildCount() - 1
        child = m.appScreens.getChild(i)
        if child <> invalid and child.id = "SearchScreen"
            found = true
            PreparePraxiSearchKeyboard(child)
        end if
    end for

    ' Si Buscar todavía no está montada, se reintenta un número limitado de veces.
    if not found and m.searchKeyboardAttempts < 10 and PraxiNavFocusedScreen() = "SearchScreen"
        m.searchKeyboardAttempts = m.searchKeyboardAttempts + 1
        m.playletSearchKeyboardTimer.control = "stop"
        m.playletSearchKeyboardTimer.control = "start"
    end if
end function

' Inicio se muestra al entrar y su pestaña queda enfocada en la barra lateral desplegada.
' El temporizador de CreatePlayletMainScene deja que Playlet termine de montar la barra antes de enfocarla.
sub OnPlayletHomeFocusTimer(event as Object)
    FocusPraxiHomeTab()
end sub

sub FocusPraxiHomeTab()
    if m.playletMainScene = invalid or m.appScreens = invalid then return
    navBar = m.playletMainScene.FindNode("NavBar")
    appController = m.playletMainScene.FindNode("AppController")
    ' Sin inicio de sesión y con el servidor web detenido, también en cada reintento.
    PraxiYouTubeApplyLocalOnly()
    if navBar = invalid or appController = invalid then return
    ' Playlet monta la barra de forma asíncrona: se reintenta un número limitado de veces en vez de esperar un tiempo fijo.
    if not PraxiNavReady(navBar)
        if m.homeFocusAttempts < 15
            m.homeFocusAttempts = m.homeFocusAttempts + 1
            homeFocusTimer = m.top.FindNode("playletHomeFocusTimer")
            if homeFocusTimer <> invalid
                homeFocusTimer.control = "stop"
                homeFocusTimer.control = "start"
            end if
        end if
        return
    end if
    ' La primera pantalla que se muestra recibe el foco; por eso el foco vuelve a la barra después.
    appController.CallFunc("ShowRootScreen", "HomeScreen")
    homeScreen = m.appScreens.FindNode("HomeScreen")
    if homeScreen <> invalid then ApplyPraxiHomeSections(homeScreen)
    if navBar.itemsList <> invalid then navBar.itemsList.SetFocus(true)
    ' Playlet muestra la barra solo cuando cambia la cadena de foco; aquí se fija el estado desplegado de entrada.
    sideBar = navBar.FindNode("SideBar")
    if sideBar <> invalid then sideBar.visible = true
    if navBar.screensContainer <> invalid then navBar.screensContainer.animateToPosition = navBar.screenOffset
    expandedLogo = navBar.FindNode("Logo")
    if expandedLogo <> invalid then expandedLogo.opacity = 1.0
    compactLogo = navBar.FindNode("LogoFav")
    if compactLogo <> invalid then compactLogo.opacity = 0.0
end sub

' Quita de Inicio las secciones de Playlet que no cargan nada en Praxi: Suscripciones y Recommended.
sub RemovePlayletDefaultFeeds(rowList as Object)
    feeds = rowList.feeds
    if Type(feeds) <> "roArray" then return
    kept = []
    removed = false
    for each feed in feeds
        isDefault = false
        if Type(feed) = "roAssociativeArray" and feed.DoesExist("id")
            if feed.id = "subscriptions" or feed.id = "recommended" then isDefault = true
        end if
        if isDefault
            removed = true
        else
            kept.Push(feed)
        end if
    end for
    if removed then rowList.feeds = kept
end sub

' Registra la lista de Inicio para quitar las secciones por defecto cada vez que Playlet la reemplace.
sub RegisterPlayletHomeRowList(screen as Object)
    rowList = screen.FindNode("rowList")
    if rowList = invalid then return
    ' Solo se observa una vez por cada lista de Inicio; cada foco no añade otro observador.
    isNewList = true
    if m.homeRowList <> invalid
        if m.homeRowList.isSameNode(rowList) then isNewList = false
    end if
    if isNewList
        m.homeRowList = rowList
        rowList.ObserveField("feeds", "OnPlayletHomeFeedsChanged")
    end if
    RemovePlayletDefaultFeeds(rowList)
end sub

sub OnPlayletHomeFeedsChanged(event as Object)
    if m.homeRowList <> invalid then RemovePlayletDefaultFeeds(m.homeRowList)
end sub

function ApplyPraxiHomeSections(screen as Object) as Void
    if screen = invalid then return
    RegisterPlayletHomeRowList(screen)

    ' La instancia activa puede cambiar mientras la Task termina. Conservamos
    ' siempre la última HomeScreen que recibió foco.
    if m.homeLayoutLoaded
        AppendPraxiHomeSections(screen, m.homeLayoutFeeds)
        return
    end if

    m.pendingHomeScreen = screen
    if m.homeLayoutLoading or m.homeLayoutTask = invalid then return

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
    if screen = invalid then return
    if Type(additionalFeeds) <> "roArray" or additionalFeeds.Count() = 0 then return

    rowList = screen.FindNode("rowList")
    if rowList = invalid then return

    feeds = rowList.feeds
    if Type(feeds) <> "roArray" then feeds = []

    ' Playlet puede reconstruir feeds al regresar desde otra pantalla o crear
    ' otra HomeScreen. Se deduplican por ID contra el estado actual de rowList,
    ' no mediante una bandera global del módulo.
    existingFeedIds = {}
    for each feed in feeds
        if Type(feed) = "roAssociativeArray"
            if feed.DoesExist("id")
                feedId = feed.id
                if feedId <> invalid and feedId <> ""
                    existingFeedIds[feedId] = true
                end if
            end if
        end if
    end for

    added = false
    for each feed in additionalFeeds
        if Type(feed) = "roAssociativeArray"
            feedId = invalid
            if feed.DoesExist("id") then feedId = feed.id
            if feedId = invalid or feedId = "" or not existingFeedIds.DoesExist(feedId)
                feeds.Push(feed)
                added = true
                if feedId <> invalid and feedId <> ""
                    existingFeedIds[feedId] = true
                end if
            end if
        end if
    end for

    ' Asignar feeds reconstruye el contenido de VideoRowList (InitContent) y descarta
    ' las filas ya cargadas. Solo se reasigna cuando se agregó alguna sección nueva.
    if added
        rowList.feeds = feeds
    end if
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
    ' Praxi usa copias en JSON estricto (.json), según el formato documentado por Roku.
    if Right(layoutFile, 6) = ".json5"
        layoutFile = Left(layoutFile, Len(layoutFile) - 1)
    end if
    m.searchKeyGrid.keyDefinitionUri = "pkg:/playlet-search-kb-layout/" + layoutFile
end function

function OnPlayletDialogChanged(event as Object) as Void
    dialog = event.GetData()
    if dialog = invalid
        if m.exitDialog <> invalid
            m.exitDialog.UnobserveField("buttonSelected")
            m.exitDialog = invalid
        end if
        return
    end if

    ' Diálogos de error de Playlet (por ejemplo, fallo al reproducir) llegan por aquí.
    print "[Praxi][YouTube][Dialog] mostrado; titulo=" + FormatJson(dialog.title) + " mensaje=" + FormatJson(dialog.message)

    if m.exitDialog <> invalid
        if not m.exitDialog.isSameNode(dialog)
            m.exitDialog.UnobserveField("buttonSelected")
            m.exitDialog = invalid
        end if
    end if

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

    if m.exitDialog = invalid
        m.exitDialog = dialog
        ' Se conserva el observador nativo de Playlet y se añade un respaldo
        ' directo para que «Salir» no dependa exclusivamente de exitChannel.
        dialog.ObserveField("buttonSelected", "OnPraxiExitDialogSelected")
    end if
end function

function OnPraxiExitDialogSelected(event as Object) as Void
    if event.GetData() <> 0 then return

    dialog = event.GetRoSGNode()
    if dialog = invalid or m.exitDialog = invalid then return
    if not dialog.isSameNode(m.exitDialog) then return

    BeginPlayletExit()
end function

function BeginPlayletExit() as Void
    if m.exitConfirmed or m.exitPending then return

    m.exitPending = true
    if m.playletExitTimer <> invalid
        m.playletExitTimer.control = "start"
    else
        OnPlayletExitTimer(invalid)
    end if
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
    libraryStatus = "missing"
    if m.library <> invalid then libraryStatus = m.library.loadStatus
    mainSceneStatus = "not-created"
    if m.playletMainScene <> invalid then mainSceneStatus = "created"
    activeStatus = "false"
    if m.youtubeActive then activeStatus = "true"
    print "[Praxi][YouTube][Error] libraryStatus=" + libraryStatus + " mainScene=" + mainSceneStatus + " active=" + activeStatus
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
    m.youtubeActive = false
    if m.playletExitTimer <> invalid then m.playletExitTimer.control = "stop"
    m.exitPending = false
    PraxiPerfilRelease()
    if m.praxiNavItemsList <> invalid
        m.praxiNavItemsList.UnobserveField("itemFocused")
        m.praxiNavItemsList = invalid
    end if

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

    exitDialog = m.exitDialog
    m.exitDialog = invalid
    if exitDialog <> invalid
        exitDialog.UnobserveField("buttonSelected")
    end if
    if m.scene <> invalid and exitDialog <> invalid and m.scene.dialog = exitDialog
        m.scene.dialog = invalid
    end if
    if m.dialogObserverRegistered and m.scene <> invalid
        m.scene.UnobserveField("dialog")
        m.dialogObserverRegistered = false
    end if

    ' ComponentLibrary permanece montado para mantener disponible libpkg:
    ' al regresar a YouTube. Se libera automáticamente al destruir YouTubeScreen.

    print "[Praxi][YouTube][Exit] salida; perfil=" + FormatJson(m.praxiYouTubeProfileId) + " playletActivo=" + FormatJson(m.playletMainScene <> invalid)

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
        if webServer <> invalid
            webServer.CallFunc("StopServer", invalid)
            print "[Praxi][YouTube][Exit] WebServer: solicitud de detención enviada"
        else
            print "[Praxi][YouTube][Exit] WebServer: nodo no encontrado"
        end if
        dialServer = m.playletMainScene.FindNode("DialServer")
        if dialServer <> invalid
            dialServer.CallFunc("StopServer", invalid)
            print "[Praxi][YouTube][Exit] DialServer: solicitud de detención enviada"
        else
            print "[Praxi][YouTube][Exit] DialServer: nodo no encontrado"
        end if
        loungeService = m.playletMainScene.FindNode("LoungeService")
        if loungeService <> invalid
            loungeService.CallFunc("StopService", invalid)
            print "[Praxi][YouTube][Exit] LoungeService: solicitud de detención enviada"
        else
            print "[Praxi][YouTube][Exit] LoungeService: nodo no encontrado"
        end if
        ' Antes de desmontar, los datos de esta sesión pasan a su perfil y la sección compartida queda vacía.
        PraxiYouTubeSaveProfile(m.praxiYouTubeProfileId)
        m.praxiYouTubeProfileId = ""
        m.homeRowList = invalid
        m.homeFocusAttempts = 0
        m.searchKeyboardAttempts = 0
        if m.container <> invalid then m.container.RemoveChild(m.playletMainScene)
        m.playletMainScene = invalid
    end if

    if m.scene <> invalid
        m.scene.libSceneCreated = false
        ' playletLibLoadedUrl permanece mientras ComponentLibrary siga activa.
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

    ' Ruta nativa de Playlet; BeginPlayletExit evita duplicar el Timer si
    ' también se recibió buttonSelected del diálogo de Praxi.
    BeginPlayletExit()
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
