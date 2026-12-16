' Perfil local de Praxi dentro de YouTube (build 301).
' Playlet guarda favoritos, historial de búsqueda y preferencias en la sección "Playlet" sin
' distinguir perfiles. Praxi copia esos datos desde PraxiYouTube_<id> del perfil activo antes de
' crear MainScene y los guarda de nuevo al salir. Dentro de Praxi, YouTube no tiene inicio de sesión.

function PraxiYouTubeDataKeys() as Object
    return ["bookmarks", "search_history", "user_prefs"]
end function

function PraxiYouTubeLoginKeys() as Object
    return ["user_profiles", "invidious_token"]
end function

function PraxiYouTubePlayletSection() as Object
    return CreateObject("roRegistrySection", "Playlet")
end function

function PraxiYouTubeProfileSection(profileId as String) as Object
    if profileId = "" then return invalid
    return CreateObject("roRegistrySection", "PraxiYouTube_" + profileId)
end function

' Lee el perfil activo del almacenamiento, la misma fuente que usa el menú principal.
function PraxiYouTubeActiveProfileId() as String
    reg = CreateObject("roRegistrySection", "PraxiProfiles")
    if reg = invalid then return ""
    id = reg.Read("active_id")
    if id = invalid then return ""
    return id
end function

' Descarta una sola vez los datos globales de Playlet guardados antes de existir perfiles locales.
sub PraxiYouTubeDiscardLegacyData()
    praxi = CreateObject("roRegistrySection", "PraxiProfiles")
    if praxi = invalid then return
    if praxi.Read("youtube_legacy_cleanup_v1") = "1" then return
    playlet = PraxiYouTubePlayletSection()
    for each key in PraxiYouTubeDataKeys()
        if playlet.Exists(key) then playlet.Delete(key)
    end for
    for each key in PraxiYouTubeLoginKeys()
        if playlet.Exists(key) then playlet.Delete(key)
    end for
    playlet.Flush()
    praxi.Write("youtube_legacy_cleanup_v1", "1")
    praxi.Flush()
end sub

' Quita de Playlet los datos de inicio de sesión que pudieran existir.
sub PraxiYouTubeRemoveLoginData()
    playlet = PraxiYouTubePlayletSection()
    changed = false
    for each key in PraxiYouTubeLoginKeys()
        if playlet.Exists(key)
            playlet.Delete(key)
            changed = true
        end if
    end for
    if changed then playlet.Flush()
end sub

' Copia al registro de Playlet los datos del perfil activo. Si el perfil no tiene un dato, se borra
' la clave para que nunca aparezca un dato de otro perfil.
sub PraxiYouTubeLoadProfile(profileId as String)
    source = PraxiYouTubeProfileSection(profileId)
    playlet = PraxiYouTubePlayletSection()
    copiadas = 0
    limpiadas = 0
    for each key in PraxiYouTubeDataKeys()
        hasValue = false
        if source <> invalid then hasValue = source.Exists(key)
        if hasValue
            playlet.Write(key, source.Read(key))
            copiadas = copiadas + 1
        else if playlet.Exists(key)
            playlet.Delete(key)
            limpiadas = limpiadas + 1
        end if
    end for
    playlet.Flush()
    origen = "no"
    if source <> invalid then origen = "si"
    print "[Praxi][YouTube][Profile] carga perfil=" + profileId + " seccion_disponible=" + origen + " copiadas=" + StrI(copiadas) + " limpiadas=" + StrI(limpiadas)
end sub

' Guarda en el perfil los datos de Playlet de esta sesión y limpia la sección compartida.
sub PraxiYouTubeSaveProfile(profileId as String)
    if profileId = "" then
        print "[Praxi][YouTube][Profile] guardado omitido; no hay perfil activo en la sesión"
        return
    end if
    target = PraxiYouTubeProfileSection(profileId)
    playlet = PraxiYouTubePlayletSection()
    guardadas = 0
    if target <> invalid
        for each key in PraxiYouTubeDataKeys()
            if playlet.Exists(key)
                target.Write(key, playlet.Read(key))
                guardadas = guardadas + 1
            else if target.Exists(key)
                target.Delete(key)
            end if
        end for
        target.Flush()
    end if
    print "[Praxi][YouTube][Profile] guarda perfil=" + profileId + " guardadas=" + StrI(guardadas)
    for each key in PraxiYouTubeDataKeys()
        if playlet.Exists(key) then playlet.Delete(key)
    end for
    for each key in PraxiYouTubeLoginKeys()
        if playlet.Exists(key) then playlet.Delete(key)
    end for
    playlet.Flush()
end sub

' Registra solo el backend y SponsorBlock que Playlet usará en esta sesión. No imprime el resto de las preferencias.
sub PraxiYouTubeLogPlayletPrefs()
    raw = PraxiYouTubePlayletSection().Read("user_prefs")
    if raw = ""
        print "[Praxi][YouTube][Prefs] user_prefs ausente; Playlet usa valores por omisión"
        return
    end if
    prefs = ParseJson(raw)
    if prefs = invalid
        print "[Praxi][YouTube][Prefs] user_prefs no es JSON válido; longitud=" + StrI(Len(raw))
        return
    end if
    print "[Praxi][YouTube][Prefs] backend=" + FormatJson(prefs["backend.selected"]) + " sponsorblock=" + FormatJson(prefs["sponsorblock.enabled"])
end sub

' Desactiva el diagnóstico de Playlet (telemetría a Sentry y al servidor del desarrollador).
' Borrar la clave no sirve: al faltar, Playlet la trata como true por omisión, así que se fuerza false.
sub PraxiYouTubeForceDiagnosticsOff()
    section = PraxiYouTubePlayletSection()
    raw = section.Read("user_prefs")
    prefs = {}
    if raw <> ""
        parsed = ParseJson(raw)
        if parsed <> invalid then prefs = parsed
    end if
    if prefs["dev.diagnostics.enabled"] <> false
        prefs["dev.diagnostics.enabled"] = false
        section.Write("user_prefs", FormatJson(prefs))
        section.Flush()
        print "[Praxi][YouTube][Prefs] diagnóstico de Playlet forzado a false"
    end if
end sub

' Quita la tarjeta de inicio de sesión de Playlet y detiene su servidor web, DIAL y Lounge.
sub PraxiYouTubeApplyLocalOnly()
    if m.playletMainScene = invalid then return

    profilesService = m.playletMainScene.FindNode("ProfilesService")
    if profilesService <> invalid
        if profilesService.content <> invalid
            row = profilesService.content.GetChild(0)
            if row <> invalid
                for i = row.GetChildCount() - 1 to 0 step -1
                    node = row.GetChild(i)
                    if node <> invalid
                        if node.type = "login" then row.RemoveChildIndex(i)
                    end if
                end for
            end if
        end if
    end if

    ' El servidor web (8888) se mantiene activo: Playlet lo usa para los manifiestos DASH/HLS y la API local.
    for each nodeId in ["DialServer"]
        server = m.playletMainScene.FindNode(nodeId)
        if server <> invalid then server.CallFunc("StopServer", invalid)
    end for
    loungeService = m.playletMainScene.FindNode("LoungeService")
    if loungeService <> invalid then loungeService.CallFunc("StopService", invalid)
end sub

' Pestaña Perfil: muestra el perfil de Praxi activo y un botón para volver al menú de Praxi.
' Reemplaza la lista de perfiles de Playlet, que ya no tiene perfiles ni inicio de sesión.
sub PreparePraxiProfileScreen(screen as Object)
    if screen = invalid then return
    if m.praxiPerfilScreen <> invalid
        if m.praxiPerfilScreen.isSameNode(screen) then return
    end if

    rowList = screen.FindNode("ProfileRowList")
    if rowList <> invalid then rowList.visible = false

    name = ""
    g = GetGlobalAA()
    if g <> invalid
        if g.praxiProfileName <> invalid then name = g.praxiProfileName
    end if

    m.praxiPerfilLabel = screen.CreateChild("Label")
    m.praxiPerfilLabel.translation = [120, 200]
    m.praxiPerfilLabel.color = "0xF8F5EEFF"
    m.praxiPerfilLabel.font = "font:LargeBoldSystemFont"
    m.praxiPerfilLabel.text = "Perfil activo: " + name

    m.praxiPerfilButton = screen.CreateChild("Button")
    m.praxiPerfilButton.translation = [120, 280]
    m.praxiPerfilButton.minWidth = 360
    m.praxiPerfilButton.text = "Volver a Praxi"
    m.praxiPerfilButton.ObserveField("buttonSelected", "OnPraxiPerfilBackSelected")

    m.praxiPerfilScreen = screen

    if not m.playletPerfilFocusObserved
        m.playletPerfilFocusTimer = m.top.FindNode("playletPerfilFocusTimer")
        if m.playletPerfilFocusTimer <> invalid
            m.playletPerfilFocusTimer.ObserveField("fire", "OnPraxiPerfilFocusTimer")
        end if
        m.playletPerfilFocusObserved = true
    end if
    ' Playlet devuelve el foco a su lista al enfocar la pantalla; el botón lo recibe después.
    if m.playletPerfilFocusTimer <> invalid
        m.playletPerfilFocusTimer.control = "stop"
        m.playletPerfilFocusTimer.control = "start"
    end if
end sub

sub OnPraxiPerfilFocusTimer(event as Object)
    if m.praxiPerfilButton <> invalid then m.praxiPerfilButton.SetFocus(true)
end sub

sub OnPraxiPerfilBackSelected(event as Object)
    if m.scene = invalid then return
    dialog = CreateObject("roSGNode", "Dialog")
    dialog.title = "Praxi"
    dialog.message = ["¿Salir al menú principal de Praxi?"]
    dialog.buttons = ["Salir", "Cancelar"]
    dialog.ObserveField("buttonSelected", "OnPraxiBackDialogSelected")
    ' Atrás cierra el diálogo sin elegir botón: se libera la pantalla y no se sale de YouTube.
    dialog.ObserveField("wasClosed", "OnPraxiBackDialogSelected")
    m.praxiBackDialog = dialog
    m.scene.dialog = dialog
end sub

sub OnPraxiBackDialogSelected(event as Object)
    dialog = event.GetRoSGNode()
    if dialog = invalid then return
    dialog.UnobserveField("buttonSelected")
    dialog.UnobserveField("wasClosed")
    if m.scene <> invalid
        if m.scene.dialog <> invalid
            if m.scene.dialog.isSameNode(dialog) then m.scene.dialog = invalid
        end if
    end if
    m.praxiBackDialog = invalid
    if event.GetData() = 0 then BeginPlayletExit()
end sub

' Libera los observadores de Perfil y el diálogo de Praxi al cerrar YouTube.
sub PraxiPerfilRelease()
    if m.playletPerfilFocusTimer <> invalid then m.playletPerfilFocusTimer.control = "stop"
    if m.praxiPerfilButton <> invalid then m.praxiPerfilButton.UnobserveField("buttonSelected")
    if m.praxiBackDialog <> invalid
        m.praxiBackDialog.UnobserveField("buttonSelected")
        m.praxiBackDialog.UnobserveField("wasClosed")
        if m.scene <> invalid
            if m.scene.dialog <> invalid
                if m.scene.dialog.isSameNode(m.praxiBackDialog) then m.scene.dialog = invalid
            end if
        end if
    end if
    m.praxiBackDialog = invalid
    m.praxiPerfilButton = invalid
    m.praxiPerfilLabel = invalid
    m.praxiPerfilScreen = invalid
end sub

' La barra de Playlet está lista cuando tiene sus cinco pestañas en el contenido.
function PraxiNavReady(navBar as Object) as Boolean
    if navBar = invalid then return false
    if navBar.itemsList = invalid then return false
    if navBar.itemsList.content = invalid then return false
    return navBar.itemsList.content.GetChildCount() >= 5
end function

' Nombre de la pestaña de la barra que tiene el foco o la selección actual.
function PraxiNavFocusedScreen() as String
    if m.playletMainScene = invalid then return ""
    navBar = m.playletMainScene.FindNode("NavBar")
    if navBar = invalid then return ""
    if navBar.itemsList = invalid then return ""
    content = navBar.itemsList.content
    if content = invalid then return ""
    index = navBar.itemsList.itemFocused
    if index < 0 or index >= content.GetChildCount() then return ""
    item = content.GetChild(index)
    if item = invalid then return ""
    if item.screen = invalid then return ""
    return item.screen
end function
