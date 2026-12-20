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
    m.praxiNavRefreshTimer = m.top.FindNode("playletNavRefreshTimer")
    if m.praxiNavRefreshTimer <> invalid
        m.praxiNavRefreshTimer.ObserveField("fire", "OnPlayletNavRefreshTimer")
    end if
    m.praxiNavIndex = 0
    m.praxiLastConfiguredNavIndex = -1
    m.praxiRowDiagCount = 3
    m.praxiRowDiagLabel = ""
    m.praxiRowDiagTimer = m.top.FindNode("praxiRowDiagTimer")
    if m.praxiRowDiagTimer <> invalid
        m.praxiRowDiagTimer.ObserveField("fire", "OnPraxiRowDiagTimer")
    end if
    m.praxiPrincipalBaseFeeds = invalid
    m.praxiPrincipalFeeds = invalid
    m.praxiPrincipalFeedsReady = false
    m.praxiBookmarksService = invalid
    m.praxiVideoQueue = invalid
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

        ' No retirar ComponentLibrary mientras exista MainScene: los servicios de Playlet leen archivos
        ' mediante libpkg. Se retira al salir del módulo (ReleasePlayletLibrary).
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
    m.praxiBookmarksService = m.playletMainScene.FindNode("BookmarksService")
    if m.praxiBookmarksService <> invalid
        m.praxiBookmarksService.ObserveField("contentChange", "OnPraxiBookmarksContentChanged")
    else
        print "[Praxi][YouTube][Nav] BookmarksService no disponible"
    end if
    m.praxiVideoQueue = m.playletMainScene.FindNode("VideoQueue")
    if m.praxiVideoQueue <> invalid
        m.praxiVideoQueue.ObserveField("nowPlaying", "OnPraxiNowPlayingChanged")
    else
        print "[Praxi][YouTube][History] VideoQueue no disponible"
    end if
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

    ' La navegación lateral de YouTube se configura con las pestañas de Praxi.
    ConfigurePraxiNavItems(navBar)
end function

function ConfigurePraxiNavItems(navBar as Object) as Void
    if navBar = invalid then return

    navBar.initialFocus = 0
    content = navBar.content
    if content = invalid then return

    itemsByScreen = {}
    for index = 0 to content.GetChildCount() - 1
        item = content.GetChild(index)
        if item <> invalid
            screenName = item.screen
            if screenName = "HomeScreen" or screenName = "BookmarksScreen"
                itemsByScreen[screenName] = item
            end if
        end if
    end for
    if not itemsByScreen.DoesExist("HomeScreen") or not itemsByScreen.DoesExist("BookmarksScreen") then return

    navItems = [
        { text: "Principal", screen: "HomeScreen", template: "HomeScreen" }
        { text: "Buscar", screen: "SearchScreen", template: "BookmarksScreen" }
        { text: "Favoritos", screen: "BookmarksScreen", template: "BookmarksScreen" }
        { text: "Historial", screen: "BookmarksScreen", template: "BookmarksScreen" }
        { text: "Playlist", screen: "BookmarksScreen", template: "BookmarksScreen" }
        { text: "Shorts", screen: "HomeScreen", template: "HomeScreen" }
        { text: "Subscripciones", screen: "BookmarksScreen", template: "BookmarksScreen" }
        { text: "Música", screen: "HomeScreen", template: "HomeScreen" }
        { text: "Películas y TV", screen: "HomeScreen", template: "HomeScreen" }
        { text: "En vivo", screen: "HomeScreen", template: "HomeScreen" }
        { text: "Videojuegos", screen: "HomeScreen", template: "HomeScreen" }
        { text: "Podcast", screen: "HomeScreen", template: "HomeScreen" }
    ]

    newItems = []
    for index = 0 to navItems.Count() - 1
        spec = navItems[index]
        item = itemsByScreen[spec.template].Clone(false)
        if item = invalid then return
        item.id = ""
        item.screen = spec.screen
        item.text = spec.text
        item.icon = ""
        item.isProfile = false
        newItems.Push(item)
    end for

    for index = content.GetChildCount() - 1 to 0 step -1
        content.RemoveChild(content.GetChild(index))
    end for
    for each item in newItems
        content.AppendChild(item)
    end for

    if navBar.itemsList <> invalid
        minWidth = 190
        measureComponent = CreateObject("roSGNode", "PlayletLib:NavBarComponent")
        if measureComponent <> invalid
            for each item in newItems
                measureComponent.itemContent = item
                itemBounds = measureComponent.BoundingRect()
                itemWidth = itemBounds.width + 35
                if itemWidth > minWidth then minWidth = itemWidth
            end for
        else
            minWidth = 220
        end if
        navBar.itemsList.itemSize = [minWidth, 34]
        navBar.itemsList.itemSpacing = [0, 12]
        navBar.itemsList.numRows = navItems.Count()
        offset = minWidth - 62 + 30
        navBar.screenOffset = offset
        sideBar = navBar.FindNode("SideBar")
        if sideBar <> invalid then sideBar.width = offset
    end if

    sideBar = navBar.FindNode("SideBar")
    if sideBar <> invalid and sideBar.FindNode("PraxiExploreHeading") = invalid
        heading = sideBar.CreateChild("Label")
        heading.id = "PraxiExploreHeading"
        heading.translation = [6, 462]
        heading.width = 140
        heading.height = 20
        heading.text = "Explorar"
        heading.color = "0xB9D3CEFF"
        heading.vertAlign = "center"
        heading.focusable = false
        headingFont = CreateObject("roSGNode", "Font")
        headingFont.uri = "font:BoldSystemFontFile"
        headingFont.size = 14
        heading.font = headingFont
    end if
end function

function OnPlayletAppScreenFocused(event as Object) as Void
    screen = event.GetData()
    if screen = invalid then return

    navIndex = PraxiNavCurrentIndex()
    print "[Praxi][YouTube][Home] AppScreens.focusedChild=" + screen.id + " navIndex=" + navIndex.ToStr()
    if screen.id = "HomeScreen"
        if navIndex = 0
            ApplyPraxiHomeSections(screen)
        else
            ApplyPraxiExploreFeed(screen, navIndex)
        end if
        m.praxiLastConfiguredNavIndex = navIndex
        return
    end if

    if screen.id = "BookmarksScreen"
        ApplyPraxiBookmarksForNav(screen, navIndex)
        m.praxiLastConfiguredNavIndex = navIndex
        return
    end if

    if screen.id = "SearchScreen"
        PreparePraxiSearchKeyboard(screen)
    end if
end function

function PraxiNavCurrentIndex() as Integer
    if m.playletMainScene = invalid then return 0
    navBar = m.playletMainScene.FindNode("NavBar")
    if navBar = invalid or navBar.itemsList = invalid then return 0
    index = navBar.itemsList.itemFocused
    if index < 0 then return 0
    return index
end function

function OnPlayletNavRefreshTimer(event as Object) as Void
    if m.playletMainScene = invalid or m.appScreens = invalid then return
    index = PraxiNavCurrentIndex()
    m.praxiNavIndex = index
    if index = m.praxiLastConfiguredNavIndex then return

    if index = 0
        screen = m.appScreens.FindNode("HomeScreen")
        if screen <> invalid then ApplyPraxiHomeSections(screen)
        m.praxiLastConfiguredNavIndex = index
        return
    end if

    if index = 2 or index = 3 or index = 4 or index = 6
        screen = m.appScreens.FindNode("BookmarksScreen")
        if screen <> invalid then ApplyPraxiBookmarksForNav(screen, index)
        m.praxiLastConfiguredNavIndex = index
        return
    end if

    screen = m.appScreens.FindNode("HomeScreen")
    if screen <> invalid then ApplyPraxiExploreFeed(screen, index)
    m.praxiLastConfiguredNavIndex = index
end function

function PraxiCopyFeedArray(source as Dynamic) as Object
    copied = []
    if Type(source) <> "roArray" then return copied
    for each item in source
        copied.Push(item)
    end for
    return copied
end function

function PraxiCreateSearchFeed(feedId as String, title as String, query as String, dateFilter as String, searchType = "video" as String) as Object
    return {
        id: feedId
        title: title
        feedSources: [
            {
                id: feedId + "_source"
                title: title
                apiType: "Invidious"
                endpoint: "search"
                queryParams: {
                    q: query
                    type: searchType
                    sort: "views"
                    date: dateFilter
                }
            }
        ]
    }
end function

function ApplyPraxiExploreFeed(screen as Object, navIndex as Integer) as Void
    if screen = invalid then return
    rowList = screen.FindNode("rowList")
    if rowList = invalid then return

    feed = invalid
    ' Shorts se busca sin filtro de tipo: con type=video la búsqueda no devuelve Shorts.
    if navIndex = 5
        feed = PraxiCreateSearchFeed("praxi_shorts", "Shorts", "shorts", "month", "")
    else if navIndex = 7
        feed = PraxiCreateSearchFeed("praxi_music", "Música", "musica conciertos", "month")
    else if navIndex = 8
        feed = PraxiCreateSearchFeed("praxi_movies_tv", "Películas y TV", "peliculas series", "month")
    else if navIndex = 9
        feed = PraxiCreateSearchFeed("praxi_live", "En vivo", "en vivo", "week")
    else if navIndex = 10
        feed = PraxiCreateSearchFeed("praxi_gaming", "Videojuegos", "videojuegos", "month")
    else if navIndex = 11
        feed = PraxiCreateSearchFeed("praxi_podcast", "Podcast", "podcast", "month")
    end if

    if feed = invalid then return
    ' Las categorías muestran el título de cada fila (Principal los oculta).
    rowList.showRowLabel = [true]
    ' Al enfocar una categoría no se reconstruyen las filas si la sección ya está cargada.
    if PraxiSameFeedIds(rowList.feeds, [feed])
        print "[Praxi][YouTube][Diag] categoria navIndex=" + navIndex.ToStr() + " · sin cambios; feed=" + feed.id
        return
    end if
    print "[Praxi][YouTube][Diag] categoria navIndex=" + navIndex.ToStr() + " · antes=" + PraxiFeedsStateText(rowList.feeds) + " · listaConFoco=" + PraxiFocusText(rowList) + " · asigna=" + feed.id
    rowList.feeds = [feed]
    PraxiStartRowDiag("categoria navIndex=" + navIndex.ToStr())
end function

' Diagnóstico (solo registros): estado de las filas 1, 2 y 3 segundos después de asignar Principal o una categoría.
function OnPraxiRowDiagTimer(event as Object) as Void
    m.praxiRowDiagCount = m.praxiRowDiagCount + 1
    if m.homeRowList <> invalid
        PraxiDumpRowState(m.homeRowList, m.praxiRowDiagLabel + " · t=" + m.praxiRowDiagCount.ToStr() + "s")
        if m.praxiRowDiagCount = 1 and m.praxiRowDiagLabel = "Principal"
            PraxiRefreshPrincipalIfStale(m.homeRowList)
        end if
    end if
    if m.praxiRowDiagCount >= 3 and m.praxiRowDiagTimer <> invalid
        m.praxiRowDiagTimer.control = "stop"
    end if
end function

' Build 336: si Principal ya tiene sus búsquedas de Praxi pero la lista muestra filas de Playlet (distinto de «Tendencias»), reinicia el contenido con Refresh de Playlet. Solo se llama en el primer segundo.
sub PraxiRefreshPrincipalIfStale(rowList as Object)
    if not PraxiSameFeedIds(rowList.feeds, PraxiPrincipalFeeds()) then return
    firstTitle = ""
    content = rowList.content
    if content <> invalid
        if content.getChildCount() > 0
            firstRow = content.getChild(0)
            if firstRow <> invalid then firstTitle = firstRow.title
        end if
    end if
    if firstTitle = "" or firstTitle = "Tendencias" then return
    print "[Praxi][YouTube][Diag] Principal · primera fila=" + firstTitle + " · reinicia contenido (Refresh)"
    rowList.callFunc("Refresh", invalid)
end sub

' Diagnóstico (solo registros): inicia la lectura de filas con una etiqueta de origen.
sub PraxiStartRowDiag(label as String)
    m.praxiRowDiagLabel = label
    m.praxiRowDiagCount = 0
    if m.praxiRowDiagTimer <> invalid
        m.praxiRowDiagTimer.control = "stop"
        m.praxiRowDiagTimer.control = "start"
    end if
end sub

function PraxiFocusText(node as Object) as String
    if node.hasFocus() then return "sí"
    return "no"
end function

function PraxiFeedsStateText(feeds as Dynamic) as String
    if feeds = invalid then return "invalid"
    if Type(feeds) <> "roArray" then return "tipo=" + Type(feeds)
    if feeds.Count() = 0 then return "vacío"
    return PraxiFeedIdsText(feeds) + " (" + feeds.Count().ToStr() + ")"
end function

sub PraxiDumpRowState(rowList as Object, label as String)
    content = rowList.content
    if content = invalid
        print "[Praxi][YouTube][Diag] " + label + " · content=invalid"
        return
    end if
    total = content.getChildCount()
    focusText = "no"
    if rowList.hasFocus() then focusText = "sí"
    print "[Praxi][YouTube][Diag] " + label + " · filas=" + total.ToStr() + " itemFocused=" + rowList.itemFocused.ToStr() + " listaConFoco=" + focusText
    for i = 0 to total - 1
        row = content.getChild(i)
        if row <> invalid
            rowTitle = row.title
            if rowTitle = invalid then rowTitle = ""
            rowState = row.loadState
            if rowState = invalid then rowState = "sin estado"
            print "[Praxi][YouTube][Diag]   fila " + i.ToStr() + " · titulo=" + rowTitle + " · loadState=" + rowState + " · videos=" + row.getChildCount().ToStr()
        end if
    end for
end sub

function PraxiFeedIdsText(feeds as Dynamic) as String
    if Type(feeds) <> "roArray" then return "ninguno"
    text = ""
    for each feed in feeds
        if text <> "" then text = text + ","
        text = text + PraxiFeedIdOf(feed)
    end for
    if text = "" then return "ninguno"
    return text
end function

function ApplyPraxiBookmarksForNav(screen as Object, navIndex as Integer) as Void
    if screen = invalid then return
    mode = ""
    if navIndex = 2 then mode = "favorites"
    if navIndex = 3 then mode = "history"
    if navIndex = 4 then mode = "playlist"
    if navIndex = 6 then mode = "subscriptions"
    if mode = "" then return
    ApplyPraxiBookmarksFilter(screen, mode)
end function

function ApplyPraxiBookmarksFilter(screen as Object, mode as String) as Void
    if screen = invalid then return
    service = screen.bookmarksService
    if service = invalid then service = m.praxiBookmarksService
    if service = invalid or service.content = invalid then return

    feeds = []
    subscriptionSources = []
    groups = service.content.GetChildren(-1, 0)
    for each group in groups
        groupSources = []
        bookmarks = group.GetChildren(-1, 0)
        for each bookmark in bookmarks
            source = bookmark.feedSource
            if source <> invalid
                endpoint = ""
                if source.DoesExist("endpoint") then endpoint = source.endpoint
                include = false

                if mode = "favorites"
                    include = endpoint <> "playlist_info" and endpoint <> "playlist" and endpoint <> "channel_info" and endpoint <> "channel_videos" and group.title <> "Historial"
                else if mode = "history"
                    include = group.title = "Historial" and endpoint = "video_info"
                else if mode = "playlist"
                    include = endpoint = "playlist_info"
                else if mode = "subscriptions"
                    include = endpoint = "channel_info"
                end if

                if include
                    if mode = "subscriptions"
                        subscriptionSources.Push(source)
                    else
                        groupSources.Push(source)
                    end if
                end if
            end if
        end for

        if groupSources.Count() > 0
            groupTitle = group.title
            if mode = "history" then groupTitle = "Historial"
            feeds.Push({
                title: groupTitle
                feedSources: groupSources
            })
        end if
    end for
    if subscriptionSources.Count() > 0
        feeds.Push({
            title: "Subscripciones"
            feedSources: subscriptionSources
        })
    end if

    rowList = screen.FindNode("rowList")
    if rowList = invalid then return
    hasItems = feeds.Count() > 0
    noBookmarks = screen.FindNode("noBookmarks")
    yesBookmarks = screen.FindNode("yesBookmarks")
    if noBookmarks <> invalid then noBookmarks.visible = not hasItems
    if yesBookmarks <> invalid then yesBookmarks.visible = hasItems
    screen.focusable = hasItems

    if hasItems
        rowList.feeds = feeds
    else
        layout = invalid
        if noBookmarks <> invalid and noBookmarks.GetChildCount() > 0 then layout = noBookmarks.GetChild(0)
        if layout <> invalid
            if layout.GetChildCount() > 0 then layout.GetChild(0).text = "Todavía no hay contenido en esta sección."
            if layout.GetChildCount() > 1 then layout.GetChild(1).text = "Mantén pulsado OK sobre un video, lista o canal para guardarlo."
            if layout.GetChildCount() > 2 then layout.GetChild(2).text = "El contenido se guarda en el perfil local de Praxi."
        end if
        navBar = m.playletMainScene.FindNode("NavBar")
        if navBar <> invalid then navBar.SetFocus(true)
    end if
end function

function OnPraxiBookmarksContentChanged(event as Object) as Void
    index = PraxiNavCurrentIndex()
    if index = 2 or index = 3 or index = 4 or index = 6
        m.praxiLastConfiguredNavIndex = -1
        if m.praxiNavRefreshTimer <> invalid
            m.praxiNavRefreshTimer.control = "stop"
            m.praxiNavRefreshTimer.control = "start"
        end if
    end if
end function

function OnPraxiNowPlayingChanged(event as Object) as Void
    videoNode = event.GetData()
    if videoNode = invalid then return
    AddPraxiHistoryEntry(videoNode)
end function

function PraxiFindBookmarkGroup(groupTitle as String) as Dynamic
    service = m.praxiBookmarksService
    if service = invalid or service.content = invalid then return invalid
    for each group in service.content.GetChildren(-1, 0)
        if group.title = groupTitle then return group
    end for
    return invalid
end function

function AddPraxiHistoryEntry(videoNode as Object) as Void
    if videoNode = invalid or m.praxiBookmarksService = invalid then return
    videoId = videoNode.videoId
    if videoId = invalid or videoId = "" then return

    historyGroup = PraxiFindBookmarkGroup("Historial")
    existingHistoryId = ""
    if historyGroup <> invalid
        for each bookmark in historyGroup.GetChildren(-1, 0)
            source = bookmark.feedSource
            if source <> invalid and source.DoesExist("pathParams")
                params = source.pathParams
                if params <> invalid and params.DoesExist("id")
                    if params.id = videoId
                        existingHistoryId = bookmark.id
                        exit for
                    end if
                end if
            end if
        end for
    end if
    if existingHistoryId <> ""
        m.praxiBookmarksService.CallFunc("RemoveBookmark", existingHistoryId)
    end if

    historyId = "praxi_history_" + videoId
    videoTitle = videoNode.title
    if videoTitle = invalid or videoTitle = "" then videoTitle = videoId
    feedSource = {
        id: historyId
        title: videoTitle
        apiType: "Invidious"
        endpoint: "video_info"
        pathParams: {
            id: videoId
        }
    }
    m.praxiBookmarksService.CallFunc("AddFeedSourceBookmark", feedSource, historyId, "Historial")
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
    m.praxiNavIndex = PraxiNavCurrentIndex()
    timer = m.playletSearchKeyboardTimer
    if timer <> invalid and PraxiNavFocusedScreen() = "SearchScreen" then timer.control = "start"
    if m.praxiNavRefreshTimer <> invalid
        m.praxiNavRefreshTimer.control = "stop"
        m.praxiNavRefreshTimer.control = "start"
    end if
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
        ConfigurePraxiNavItems(navBar)
    end if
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
    if m.praxiNavIndex = 0
        feeds = rowList.feeds
        if Type(feeds) = "roArray" and feeds.Count() > 0
            if m.praxiPrincipalBaseFeeds = invalid
                m.praxiPrincipalBaseFeeds = PraxiCopyFeedArray(feeds)
            else if m.praxiPrincipalBaseFeeds.Count() = 0
                m.praxiPrincipalBaseFeeds = PraxiCopyFeedArray(feeds)
            end if
        end if
    end if
end sub

sub OnPlayletHomeFeedsChanged(event as Object)
    if m.homeRowList <> invalid
        navIdx = PraxiNavCurrentIndex()
        print "[Praxi][YouTube][Diag] observador feeds · " + PraxiFeedsStateText(m.homeRowList.feeds) + " · navIndex=" + navIdx.ToStr()
        RemovePlayletDefaultFeeds(m.homeRowList)
    end if
    ' Playlet puede reemplazar los feeds de HomeScreen con su configuración por defecto.
    ' Se vuelve a aplicar el contenido de la pestaña activa (sin reasignar si ya coincide).
    if m.appScreens = invalid then return
    screen = m.appScreens.FindNode("HomeScreen")
    if screen = invalid then return
    navIndex = PraxiNavCurrentIndex()
    if navIndex = 0
        ApplyPraxiHomeSections(screen)
    else
        ApplyPraxiExploreFeed(screen, navIndex)
    end if
end sub

' Principal muestra videos generales con cuatro búsquedas (sin título de fila).
' Populares no funciona sin sesión en el backend integrado, y tendencias solo admite default y gaming.
function PraxiPrincipalFeeds() as Object
    return [
        PraxiCreateSearchFeed("praxi_home_tendencias", "Tendencias", "tendencias", "week"),
        PraxiCreateSearchFeed("praxi_home_noticias", "Noticias", "noticias", "week"),
        PraxiCreateSearchFeed("praxi_home_documentales", "Documentales", "documentales", "month"),
        PraxiCreateSearchFeed("praxi_home_humor", "Humor", "humor", "month")
    ]
end function

function ApplyPraxiHomeSections(screen as Object) as Void
    if screen = invalid then return
    RegisterPlayletHomeRowList(screen)
    rowList = screen.FindNode("rowList")
    if rowList = invalid then return
    print "[Praxi][YouTube][Diag] ApplyPraxiHomeSections · entrada feeds=" + PraxiFeedsStateText(rowList.feeds) + " · listaConFoco=" + PraxiFocusText(rowList)
    if m.praxiRowDiagCount >= 3 then PraxiStartRowDiag("Principal")

    ' Principal solo muestra los videos, sin títulos de fila.
    rowList.showRowLabel = [false]
    feeds = PraxiPrincipalFeeds()
    ' Asignar feeds reconstruye las filas (InitContent); solo se hace si la lista cambió.
    if PraxiSameFeedIds(rowList.feeds, feeds)
        print "[Praxi][YouTube][Home] ApplyPraxiHomeSections · sin cambios; no se reasigna"
    else
        print "[Praxi][YouTube][Home] ApplyPraxiHomeSections · asigna feeds de Principal (búsquedas generales)"
        rowList.feeds = feeds
    end if
    m.praxiPrincipalFeeds = PraxiCopyFeedArray(feeds)
    m.praxiPrincipalFeedsReady = true
end function

function OnPlayletHomeLayoutLoaded(event as Object) as Void
    additionalFeeds = event.GetData()
    if Type(additionalFeeds) <> "roArray" then additionalFeeds = []

    m.homeLayoutFeeds = additionalFeeds
    m.homeLayoutLoaded = true
    m.homeLayoutLoading = false

    screen = m.pendingHomeScreen
    m.pendingHomeScreen = invalid
    if screen <> invalid and PraxiNavCurrentIndex() = 0
        AppendPraxiHomeSections(screen, additionalFeeds)
    end if
end function

function AppendPraxiHomeSections(screen as Object, additionalFeeds as Object) as Void
    if screen = invalid then return
    if Type(additionalFeeds) <> "roArray" or additionalFeeds.Count() = 0 then return

    rowList = screen.FindNode("rowList")
    if rowList = invalid then return

    if m.praxiPrincipalBaseFeeds = invalid
        m.praxiPrincipalBaseFeeds = PraxiCopyFeedArray(rowList.feeds)
    else if m.praxiPrincipalBaseFeeds.Count() = 0
        m.praxiPrincipalBaseFeeds = PraxiCopyFeedArray(rowList.feeds)
    end if
    feeds = PraxiCopyFeedArray(m.praxiPrincipalBaseFeeds)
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
    ' las filas ya cargadas. Se compara contra los IDs actuales de rowList (no contra la base,
    ' que nunca incluye las secciones del layout) y solo se reasigna si la lista cambió.
    needsAssign = not PraxiSameFeedIds(rowList.feeds, feeds)
    assignText = "no"
    if needsAssign then assignText = "sí"
    print "[Praxi][YouTube][Home] AppendPraxiHomeSections · feedsFinales=" + feeds.Count().ToStr() + " adicionales=" + additionalFeeds.Count().ToStr() + " reasignar=" + assignText
    if needsAssign
        print "[Praxi][YouTube][Home] rowList.feeds reasignado (InitContent)"
        rowList.feeds = feeds
    else
        print "[Praxi][YouTube][Home] rowList.feeds sin cambios; no se reasigna"
    end if
    m.praxiPrincipalFeeds = PraxiCopyFeedArray(feeds)
    m.praxiPrincipalFeedsReady = true
end function

' Compara los IDs de dos listas de secciones en el mismo orden.
function PraxiSameFeedIds(current as Dynamic, expected as Object) as Boolean
    if Type(current) <> "roArray" or Type(expected) <> "roArray" then return false
    if current.Count() <> expected.Count() then return false
    for i = 0 to expected.Count() - 1
        if PraxiFeedIdOf(current[i]) <> PraxiFeedIdOf(expected[i]) then return false
    end for
    return true
end function

function PraxiFeedIdOf(feed as Dynamic) as String
    if Type(feed) <> "roAssociativeArray" then return ""
    if not feed.DoesExist("id") then return ""
    feedId = feed.id
    if Type(feedId) <> "String" and Type(feedId) <> "roString" then return ""
    return feedId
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
    PraxiYouTubeMemLog("salida · inicio")
    m.youtubeActive = false
    ' Build 337: los temporizadores del módulo se detienen al salir y no disparan después de cerrar.
    if m.praxiRowDiagTimer <> invalid
        m.praxiRowDiagTimer.control = "stop"
        m.praxiRowDiagCount = 3
    end if
    homeFocusTimer = m.top.FindNode("playletHomeFocusTimer")
    if homeFocusTimer <> invalid then homeFocusTimer.control = "stop"
    searchKeyboardTimer = m.top.FindNode("playletSearchKeyboardTimer")
    if searchKeyboardTimer <> invalid then searchKeyboardTimer.control = "stop"
    if m.playletExitTimer <> invalid then m.playletExitTimer.control = "stop"
    m.exitPending = false
    if m.praxiNavItemsList <> invalid
        m.praxiNavItemsList.UnobserveField("itemFocused")
        m.praxiNavItemsList = invalid
    end if
    if m.praxiNavRefreshTimer <> invalid then m.praxiNavRefreshTimer.control = "stop"
    if m.praxiBookmarksService <> invalid
        m.praxiBookmarksService.UnobserveField("contentChange")
        m.praxiBookmarksService = invalid
    end if
    if m.praxiVideoQueue <> invalid
        m.praxiVideoQueue.UnobserveField("nowPlaying")
        m.praxiVideoQueue = invalid
    end if
    m.praxiPrincipalBaseFeeds = invalid
    m.praxiPrincipalFeeds = invalid
    m.praxiPrincipalFeedsReady = false
    m.praxiNavIndex = 0
    m.praxiLastConfiguredNavIndex = -1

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

    ' ComponentLibrary se retira en ReleasePlayletLibrary al salir del módulo.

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
        if m.homeRowList <> invalid then m.homeRowList.UnobserveField("feeds")
        m.homeRowList = invalid
        m.homeFocusAttempts = 0
        m.searchKeyboardAttempts = 0
        if m.container <> invalid then m.container.RemoveChild(m.playletMainScene)
        m.playletMainScene = invalid
    end if

    if m.scene <> invalid
        m.scene.libSceneCreated = false
        ' playletLibLoadedUrl se asigna de nuevo en cada apertura, antes de crear MainScene.
        m.scene.exitChannel = false
        m.scene.palette = m.originalPalette
    end if
    ReleasePlayletLibrary()
    if m.loadingSpinner <> invalid then m.loadingSpinner.control = "stop"
    if m.loadingGroup <> invalid then m.loadingGroup.visible = false
    UnregisterPlayletLoadingIndicator()
    m.sessionTimer = invalid
    m.sessionDataFirstLogged = false
    PraxiYouTubeMemLog("salida · fin")
end function

' Build 337: registro de memoria del módulo YouTube (solo registros, prefijo [MEM]).
sub PraxiYouTubeMemLog(stage as String)
    level = "desconocido"
    info = CreateObject("roDeviceInfo")
    if info <> invalid
        memLevel = info.GetGeneralMemoryLevel()
        if Type(memLevel) = "String" or Type(memLevel) = "roString" then level = memLevel
    end if
    print "[MEM] YouTube · " + stage + " · nivel=" + level
end sub

' Build 337: al salir se retira el ComponentLibrary de Playlet. Open() lo crea de nuevo al reabrir y espera su estado ready.
sub ReleasePlayletLibrary()
    if m.library = invalid then return
    m.library.UnobserveField("loadStatus")
    if m.scene <> invalid then m.scene.RemoveChild(m.library)
    m.library = invalid
end sub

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
