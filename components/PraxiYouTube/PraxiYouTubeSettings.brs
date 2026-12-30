' Ajustes del módulo PraxiYouTube.
' Las preferencias se guardan por perfil de Praxi en la sección PraxiYouTube_<id>.
' Build 514: idioma y ubicación del contenido. Automático (por defecto) usa el idioma y la región del dispositivo Roku.

sub InitYouTubeSettingsUI()
    m.categoryRows = m.top.FindNode("categoryRows")
    m.settingsRows = m.top.FindNode("settingsRows")
    m.choiceOverlay = m.top.FindNode("choiceOverlay")
    m.choiceRows = m.top.FindNode("choiceRows")
    m.pageTitle = m.top.FindNode("pageTitle")
    m.pageDescription = m.top.FindNode("pageDescription")
    m.categoryNames = ["General", "Perfiles", "Control parental", "YouTube", "Diagnóstico", "Desarrollador"]
    m.categoryIndex = 0
    m.focusArea = "categories"
    m.pageStart = 0
    m.currentRows = []
    m.youtubePrefs = {}
    m.youtubePrefsValid = true
    m.youtubeProfileId = ""
    m.choiceOpen = false
    m.choiceMode = ""
    m.choiceOptions = []
    m.choiceIndex = 0
    m.choiceStart = 0
    m.choiceKey = ""
    m.choiceTitle = ""
    m.choiceSelected = {}
    m.ytActionDlg = invalid
    m.ytAction = ""
    m.ytKeyboardDlg = invalid
    m.ytChannelKeyboardDlg = invalid
    RenderSettingsPage()
end sub

function PraxiSettingsYouTubeSection() as Object
    if m.youtubeProfileId = "" then return invalid
    return CreateObject("roRegistrySection", "PraxiYouTube_" + m.youtubeProfileId)
end function

sub LoadYouTubeSettings()
    m.youtubeProfileId = PraxiYouTubeSettingsActiveProfileId()
    m.youtubePrefs = {}
    m.youtubePrefsValid = true
    if m.youtubeProfileId = ""
        m.youtubePrefsValid = false
        m.status.color = "0xF2A38CFF"
        m.status.text = "YouTube requiere un perfil Praxi activo."
        return
    end if
    section = PraxiSettingsYouTubeSection()
    if section = invalid
        m.youtubePrefsValid = false
        m.status.color = "0xF2A38CFF"
        m.status.text = "No se pudo abrir el almacenamiento de YouTube."
        return
    end if
    raw = section.Read("user_prefs")
    if raw <> ""
        parsed = ParseJson(raw)
        if parsed = invalid or Type(parsed) <> "roAssociativeArray"
            m.youtubePrefsValid = false
            m.status.color = "0xF2A38CFF"
            m.status.text = "Las preferencias de YouTube no son JSON válido; no se sobrescribirán."
            return
        end if
        m.youtubePrefs = parsed
    end if
end sub

function PraxiYouTubeSettingsActiveProfileId() as String
    reg = CreateObject("roRegistrySection", "PraxiProfiles")
    if reg = invalid then return ""
    id = reg.Read("active_id")
    if id = invalid then return ""
    return id
end function

function YouTubeDefaultValue(key as String) as Dynamic
    if key = "playback.autoplay" then return true
    if key = "invidious.proxy_videos" then return "if_needed"
    if key = "invidious.instance" then return ""
    if key = "dev.invidious_local_server" then return true
    if key = "content.language" or key = "content.location" then return "auto"
    if key = "playback.quality" then return "auto"
    if key = "playback.tv_max" then return "1080"
    return invalid
end function

function YouTubePreferenceValue(key as String) as Dynamic
    if m.youtubePrefs <> invalid and m.youtubePrefs.DoesExist(key)
        value = m.youtubePrefs[key]
        if value <> invalid then return value
    end if
    return YouTubeDefaultValue(key)
end function

sub SaveYouTubeSettings(showStatus as Boolean)
    if not m.youtubePrefsValid
        if showStatus
            m.status.color = "0xF2A38CFF"
            m.status.text = "No se guardaron cambios para proteger las preferencias existentes."
        end if
        return
    end if
    section = PraxiSettingsYouTubeSection()
    if section = invalid then return
    section.Write("user_prefs", FormatJson(m.youtubePrefs))
    if section.Flush()
        if showStatus
            m.status.color = "0xA3CFA6FF"
            m.status.text = "Preferencias de YouTube guardadas en el perfil activo."
        end if
    else
        m.status.color = "0xF2A38CFF"
        m.status.text = "No se pudieron guardar las preferencias de YouTube."
    end if
end sub

sub SetYouTubePreference(key as String, value as Dynamic)
    if not m.youtubePrefsValid then return
    m.youtubePrefs[key] = value
    SaveYouTubeSettings(true)
    RenderSettingsPage()
end sub

' Build 514: idioma y ubicación del contenido. Automático (por defecto) usa el idioma y la región del dispositivo Roku.
function BuildYouTubeSettingRows() as Object
    idiomas = YouTubeLanguageOptions()
    ubicaciones = YouTubeLocationOptions()
    return [
        { title: "Reproducción automática", key: "playback.autoplay", kind: "boolean", section: "REPRODUCCIÓN" }
        { title: "Calidad de video", key: "playback.quality", kind: "radio", section: "REPRODUCCIÓN", options: YouTubeQualityOptions() }
        { title: "Resolución máxima de mi TV", key: "playback.tv_max", kind: "radio", section: "REPRODUCCIÓN", options: YouTubeTvMaxOptions() }
        { title: "Idioma", key: "content.language", kind: "radio", section: "CONTENIDO", options: idiomas }
        { title: "Ubicación", key: "content.location", kind: "radio", section: "CONTENIDO", options: ubicaciones }
        { title: "Servidor local para Invidious", key: "dev.invidious_local_server", kind: "boolean", section: "DEPURACIÓN" }
        { title: "Agregar canal a Biblioteca", kind: "action", action: "channelAdd", section: "BIBLIOTECA" }
        { title: "Quitar canal de Biblioteca", kind: "action", action: "channelRemove", section: "BIBLIOTECA" }
    ]
end function

' Build 542: calidad de video. "Automática" llega hasta la resolución de la TV; una opción manual fija el tope.
' Una opción por encima de la TV se muestra con aviso, pero se puede elegir.
function YouTubeQualityOptions() as Object
    tv = YouTubeTvMaxHeight()
    texto = tv.ToStr() + "p"
    opciones = [{ displayText: "Automática · hasta " + texto, value: "auto" }]
    for each q in [2160, 1440, 1080, 720, 480, 360]
        etiqueta = q.ToStr() + "p"
        if q = 2160 then etiqueta = "2160p (4K)"
        if q = 1080 then etiqueta = "1080p (Full HD)"
        if q > tv then etiqueta = etiqueta + " · tu TV: " + texto + "; se recomienda " + texto + " o menos"
        opciones.Push({ displayText: etiqueta, value: q.ToStr() })
    end for
    return opciones
end function

' Build 542: resolución máxima de la TV. El Roku no informa el máximo del panel: por defecto 1080p.
function YouTubeTvMaxOptions() as Object
    return [
        { displayText: "1080p (Full HD), predeterminada", value: "1080" }
        { displayText: "2160p (4K)", value: "2160" }
    ]
end function

function YouTubeTvMaxHeight() as Integer
    if YouTubePreferenceValue("playback.tv_max") = "2160" then return 2160
    return 1080
end function

' Build 514: idiomas del contenido (parámetro hl del API).
function YouTubeLanguageOptions() as Object
    return [
        { displayText: "Automático", value: "auto" }
        { displayText: "Español", value: "es" }
        { displayText: "Portugués", value: "pt" }
        { displayText: "Inglés", value: "en" }
    ]
end function

' Build 514: regiones del contenido (parámetro region del API): América Latina, España y Estados Unidos.
function YouTubeLocationOptions() as Object
    return [
        { displayText: "Automático", value: "auto" }
        { displayText: "México", value: "MX" }
        { displayText: "Argentina", value: "AR" }
        { displayText: "Bolivia", value: "BO" }
        { displayText: "Brasil", value: "BR" }
        { displayText: "Chile", value: "CL" }
        { displayText: "Colombia", value: "CO" }
        { displayText: "Costa Rica", value: "CR" }
        { displayText: "Cuba", value: "CU" }
        { displayText: "Ecuador", value: "EC" }
        { displayText: "El Salvador", value: "SV" }
        { displayText: "Guatemala", value: "GT" }
        { displayText: "Haití", value: "HT" }
        { displayText: "Honduras", value: "HN" }
        { displayText: "Nicaragua", value: "NI" }
        { displayText: "Panamá", value: "PA" }
        { displayText: "Paraguay", value: "PY" }
        { displayText: "Perú", value: "PE" }
        { displayText: "República Dominicana", value: "DO" }
        { displayText: "Uruguay", value: "UY" }
        { displayText: "Venezuela", value: "VE" }
        { displayText: "España", value: "ES" }
        { displayText: "Estados Unidos", value: "US" }
    ]
end function

function BuildCurrentSettingsRows() as Object
    if m.categoryIndex = 0
        return [{ title: "Borrar historial y búsquedas de Praxi", kind: "action", action: "history" }]
    else if m.categoryIndex = 1
        return [{ title: "Administrar PIN de perfiles adultos", kind: "action", action: "profilePins" }]
    else if m.categoryIndex = 2
        return [{ title: Tern(v4a10(), "Cambiar PIN parental (+18)", "Crear PIN parental (+18)"), kind: "action", action: "parentalPin" }]
    else if m.categoryIndex = 3
        return BuildYouTubeSettingRows()
    else if m.categoryIndex = 4
        return [{ title: "Ver logs de proveedores", kind: "action", action: "logs" }]
    else if m.categoryIndex = 5
        return [{ title: "Video de intro", kind: "boolean", action: "introVideo", key: "intro_video_enabled" }]
    end if
    return []
end function

function YouTubeSettingDisplayValue(row as Object) as String
    if row.action = "introVideo"
        return Tern(PraxiIntroVideoEnabled(), "Activado", "Desactivado")
    else if row.kind = "boolean"
        return Tern(YouTubePreferenceValue(row.key), "Activado", "Desactivado")
    else if row.kind = "radio"
        value = YouTubePreferenceValue(row.key)
        for each option in row.options
            if option.value = value then return option.displayText
        end for
        return SafeStr(value)
    else if row.kind = "quality"
        value = YouTubePreferenceValue(row.key)
        if value = invalid or value = "" or value = "auto" then return "Automática"
        return SafeStr(value)
    else if row.kind = "text"
        value = YouTubePreferenceValue(row.key)
        if value = invalid or value = "" then return "Predeterminada"
        return SafeStr(value)
    end if
    return "Abrir"
end function

sub RenderSettingsPage()
    RenderSettingsCategories()
    if m.settingsRows = invalid then return
    for i = m.settingsRows.GetChildCount() - 1 to 0 step -1
        m.settingsRows.RemoveChildIndex(i)
    end for
    m.currentRows = BuildCurrentSettingsRows()
    if m.idx < 0 then m.idx = 0
    if m.idx >= m.currentRows.Count() then m.idx = m.currentRows.Count() - 1
    if m.idx < 0 then m.idx = 0
    visibleCount = 7
    if m.idx < m.pageStart then m.pageStart = m.idx
    if m.idx >= m.pageStart + visibleCount then m.pageStart = m.idx - visibleCount + 1
    if m.pageStart < 0 then m.pageStart = 0
    last = m.pageStart + visibleCount - 1
    if last >= m.currentRows.Count() then last = m.currentRows.Count() - 1
    rowNumber = 0
    for i = m.pageStart to last
        row = m.currentRows[i]
        y = rowNumber * 66
        bg = m.settingsRows.CreateChild("Rectangle")
        bg.translation = [0, y]
        bg.width = 1228
        bg.height = 60
        selected = (m.focusArea = "settings" and i = m.idx)
        bg.color = Tern(selected, "0x3E9C93FF", "0x173F42E6")
        label = m.settingsRows.CreateChild("Label")
        label.translation = [22, y]
        label.width = 810
        label.height = 60
        label.vertAlign = "center"
        label.text = row.title
        label.color = "0xF8F5EEFF"
        label.font = YouTubeSettingsFont(24, true)
        valueLabel = m.settingsRows.CreateChild("Label")
        valueLabel.translation = [850, y]
        valueLabel.width = 350
        valueLabel.height = 60
        valueLabel.vertAlign = "center"
        valueLabel.horizAlign = "right"
        valueLabel.text = Tern(m.categoryIndex = 3 or m.categoryIndex = 5, YouTubeSettingDisplayValue(row), "Seleccionar")
        valueLabel.color = Tern(selected, "0xFFFFFFFF", "0x7FD1C7FF")
        valueLabel.font = YouTubeSettingsFont(22, false)
        rowNumber = rowNumber + 1
    end for
    if m.pageTitle <> invalid then m.pageTitle.text = m.categoryNames[m.categoryIndex]
    if m.pageDescription <> invalid
        if m.categoryIndex = 3
            m.pageDescription.text = "Preferencias de YouTube guardadas por separado para cada perfil de Praxi."
        else if m.categoryIndex = 0
            m.pageDescription.text = "Información del dispositivo y administración del historial local."
        else if m.categoryIndex = 1
            m.pageDescription.text = "Protege y administra los perfiles adultos."
        else if m.categoryIndex = 2
            m.pageDescription.text = "Configura la protección de contenido para adultos."
        else if m.categoryIndex = 5
            m.pageDescription.text = "Opciones para depurar la reproducción de YouTube. Úsalas sólo para diagnóstico."
        else
            m.pageDescription.text = "Registros de actividad y diagnóstico de los proveedores."
        end if
    end if
    generalVisible = (m.categoryIndex = 0)
    m.settingsRows.translation = [580, Tern(generalVisible, 490, 300)]
    for each id in ["deviceInfo", "avcMark", "hevcMark", "codecStatus", "codecStatus2"]
        node = m.top.FindNode(id)
        if node <> invalid then node.visible = generalVisible
    end for
    if m.top.FindNode("deviceInfo") <> invalid then m.top.FindNode("deviceInfo").width = 1160
    if m.top.FindNode("deviceInfo") <> invalid then m.top.FindNode("deviceInfo").height = 56
end sub

sub RenderSettingsCategories()
    if m.categoryRows = invalid then return
    for i = m.categoryRows.GetChildCount() - 1 to 0 step -1
        m.categoryRows.RemoveChildIndex(i)
    end for
    for i = 0 to m.categoryNames.Count() - 1
        y = i * 92
        selected = (i = m.categoryIndex)
        bg = m.categoryRows.CreateChild("Rectangle")
        bg.translation = [0, y]
        bg.width = 420
        bg.height = 76
        if selected
            bg.color = Tern(m.focusArea = "categories", "0x3E9C93FF", "0x245C5AFF")
        else
            bg.color = "0x173F42E6"
        end if
        label = m.categoryRows.CreateChild("Label")
        label.translation = [22, y]
        label.width = 380
        label.height = 76
        label.vertAlign = "center"
        label.text = m.categoryNames[i]
        label.color = "0xF8F5EEFF"
        label.font = YouTubeSettingsFont(24, true)
    end for
end sub

function HandleYouTubeSettingsKey(key as String) as Boolean
    if m.choiceOpen then return HandleYouTubeChoiceKey(key)
    if key = "back"
        if m.focusArea = "settings"
            m.focusArea = "categories"
            RenderSettingsPage()
        else
            m.top.action = "close"
        end if
        return true
    end if
    if m.focusArea = "categories"
        if key = "up" and m.categoryIndex > 0
            m.categoryIndex = m.categoryIndex - 1
            RenderSettingsPage()
            return true
        else if key = "down" and m.categoryIndex < m.categoryNames.Count() - 1
            m.categoryIndex = m.categoryIndex + 1
            RenderSettingsPage()
            return true
        else if key = "right" or key = "OK"
            m.focusArea = "settings"
            m.idx = 0 : m.pageStart = 0
            RenderSettingsPage()
            return true
        end if
        return true
    end if
    if key = "left"
        m.focusArea = "categories"
        RenderSettingsPage()
        return true
    else if key = "up"
        if m.idx > 0 then m.idx = m.idx - 1
        RenderSettingsPage()
        return true
    else if key = "down"
        if m.idx < m.currentRows.Count() - 1 then m.idx = m.idx + 1
        RenderSettingsPage()
        return true
    else if key = "OK"
        ActivateSetting()
        return true
    end if
    return true
end function

function PraxiIntroVideoEnabled() as Boolean
    section = CreateObject("roRegistrySection", "PraxiDeviceSettings")
    if section = invalid then return true
    stored = section.Read("intro_video_enabled")
    if stored = "" then return true
    return stored = "true"
end function

sub ActivateYouTubeSetting(row as Object)
    if row.action = "introVideo" then return
    if row.kind = "action" and (row.action = "channelAdd" or row.action = "channelRemove")
        ActivateYouTubeChannelAction(row.action)
        return
    end if
    if not m.youtubePrefsValid
        m.status.color = "0xF2A38CFF"
        m.status.text = "No se pueden editar preferencias dañadas para evitar perder datos."
        return
    end if
    if row.kind = "boolean"
        SetYouTubePreference(row.key, not YouTubePreferenceValue(row.key))
    else if row.kind = "radio"
        OpenYouTubeChoice("single", row.title, row.options, row.key)
    else if row.kind = "quality"
        options = [
            { displayText: "Automática", value: "auto" }
            { displayText: "1080p", value: "1080p" }
            { displayText: "720p", value: "720p" }
            { displayText: "480p", value: "480p" }
            { displayText: "360p", value: "360p" }
            { displayText: "240p", value: "240p" }
            { displayText: "144p", value: "144p" }
        ]
        OpenYouTubeChoice("quality", "Calidad preferida", options, row.key)
    else if row.kind = "text"
        OpenYouTubeInstanceKeyboard()
    else if row.action = "clearSearch"
        OpenYouTubeActionConfirm("clearSearch", "Borrar historial de búsqueda", "Se eliminarán las sugerencias guardadas en este perfil.")
    end if
end sub

sub OpenYouTubeChoice(mode as String, title as String, options as Object, key as String)
    m.choiceMode = mode
    m.choiceTitle = title
    m.choiceOptions = options
    m.choiceKey = key
    m.choiceIndex = 0
    m.choiceStart = 0
    current = YouTubePreferenceValue(key)
    if current = invalid then current = ""
    m.choiceSelected = {}
    if mode = "quality"
        if current = invalid or current = "" or current = "auto"
            m.choiceSelected["auto"] = true
        else
            for each quality in SafeStr(current).Split(",")
                m.choiceSelected[quality] = true
            end for
        end if
    end if
    for i = 0 to options.Count() - 1
        if options[i].value = current then m.choiceIndex = i
    end for
    m.choiceOpen = true
    m.choiceOverlay.visible = true
    RenderYouTubeChoice()
end sub

sub RenderYouTubeChoice()
    if m.choiceRows = invalid then return
    for i = m.choiceRows.GetChildCount() - 1 to 0 step -1
        m.choiceRows.RemoveChildIndex(i)
    end for
    if m.choiceTitle <> "" then m.top.FindNode("choiceTitle").text = m.choiceTitle
    visibleCount = 8
    if m.choiceIndex < m.choiceStart then m.choiceStart = m.choiceIndex
    if m.choiceIndex >= m.choiceStart + visibleCount then m.choiceStart = m.choiceIndex - visibleCount + 1
    last = m.choiceStart + visibleCount - 1
    if last >= m.choiceOptions.Count() then last = m.choiceOptions.Count() - 1
    rowNumber = 0
    for i = m.choiceStart to last
        option = m.choiceOptions[i]
        y = rowNumber * 72
        bg = m.choiceRows.CreateChild("Rectangle")
        bg.translation = [0, y]
        bg.width = 1040
        bg.height = 64
        bg.color = Tern(i = m.choiceIndex, "0x3E9C93FF", "0x173F42E6")
        label = m.choiceRows.CreateChild("Label")
        label.translation = [22, y]
        label.width = 990
        label.height = 64
        label.vertAlign = "center"
        label.color = "0xFFFFFFFF"
        label.font = YouTubeSettingsFont(22, true)
        if m.choiceMode = "quality"
            label.text = Tern(m.choiceSelected.DoesExist(option.value), "✓  ", "○  ") + option.displayText
        else
            label.text = option.displayText
        end if
        rowNumber = rowNumber + 1
    end for
    hint = m.top.FindNode("choiceHint")
    if hint <> invalid
        if m.choiceMode = "quality"
            hint.text = "OK Activar/desactivar  ·  * Guardar  ·  Atrás Cancelar"
        else
            hint.text = "↑ / ↓ Navegar  ·  OK Seleccionar  ·  Atrás Volver"
        end if
    end if
end sub

function HandleYouTubeChoiceKey(key as String) as Boolean
    if key = "back"
        CloseYouTubeChoice()
        return true
    end if
    if key = "up" and m.choiceIndex > 0
        m.choiceIndex = m.choiceIndex - 1 : RenderYouTubeChoice() : return true
    else if key = "down" and m.choiceIndex < m.choiceOptions.Count() - 1
        m.choiceIndex = m.choiceIndex + 1 : RenderYouTubeChoice() : return true
    end if
    if m.choiceMode = "quality"
        if key = "OK"
            selectedValue = m.choiceOptions[m.choiceIndex].value
            if selectedValue = "auto"
                m.choiceSelected = { auto: true }
            else
                if m.choiceSelected.DoesExist("auto") then m.choiceSelected.Delete("auto")
                if m.choiceSelected.DoesExist(selectedValue)
                    m.choiceSelected.Delete(selectedValue)
                else
                    m.choiceSelected[selectedValue] = true
                end if
                if m.choiceSelected.Count() = 0 then m.choiceSelected["auto"] = true
            end if
            RenderYouTubeChoice()
            return true
        else if key = "options"
            values = []
            if m.choiceSelected.DoesExist("auto")
                values.Push("auto")
            else
                for each option in m.choiceOptions
                    if option.value <> "auto" and m.choiceSelected.DoesExist(option.value)
                        values.Push(option.value)
                    end if
                end for
            end if
            SetYouTubePreference(m.choiceKey, values.Join(","))
            CloseYouTubeChoice()
            return true
        end if
        return true
    end if
    if key = "OK" and m.choiceMode = "channelRemove"
        RemoveYouTubeChannelAt(m.choiceIndex)
        CloseYouTubeChoice()
        return true
    end if
    if key = "OK" and m.choiceMode = "single"
        selected = m.choiceOptions[m.choiceIndex]
        SetYouTubePreference(m.choiceKey, selected.value)
        CloseYouTubeChoice()
    end if
    return true
end function

sub CloseYouTubeChoice()
    m.choiceOpen = false
    m.choiceMode = ""
    m.choiceOverlay.visible = false
    RenderSettingsPage()
end sub

sub OpenYouTubeInstanceKeyboard()
    dlg = CreateObject("roSGNode", "PraxiKeyboard")
    if dlg = invalid then return
    dlg.title = "Instancia de Invidious"
    current = YouTubePreferenceValue("invidious.instance")
    if current = invalid then current = ""
    dlg.text = current
    dlg.buttons = ["Guardar", "Cancelar"]
    m.ytKeyboardDlg = dlg
    dlg.ObserveField("buttonSelected", "OnYouTubeInstanceKeyboardButton")
    dlg.ObserveField("wasClosed", "OnYouTubeInstanceKeyboardClosed")
    dlg.callFunc("Open", m.top.GetScene().focusedChild)
    m.top.GetScene().dialog = dlg
end sub

sub OnYouTubeInstanceKeyboardButton(event as Object)
    dlg = event.GetRoSGNode()
    if dlg = invalid or m.ytKeyboardDlg = invalid or not dlg.isSameNode(m.ytKeyboardDlg) then return
    if event.GetData() = 0
        value = SafeStr(dlg.text).Trim()
        if value <> "" and not value.StartsWith("http://") and not value.StartsWith("https://")
            m.status.color = "0xF2A38CFF"
            m.status.text = "La instancia debe comenzar con http:// o https://."
        else
            SetYouTubePreference("invidious.instance", value)
        end if
    end if
    dlg.close = true
end sub

sub OnYouTubeInstanceKeyboardClosed(event as Object)
    dlg = event.GetRoSGNode()
    if dlg = invalid or m.ytKeyboardDlg = invalid or not dlg.isSameNode(m.ytKeyboardDlg) then return
    dlg.UnobserveField("buttonSelected") : dlg.UnobserveField("wasClosed")
    m.ytKeyboardDlg = invalid
    RenderSettingsPage()
end sub

sub OpenYouTubeActionConfirm(action as String, title as String, message as String)
    dlg = CreateObject("roSGNode", "StandardMessageDialog")
    if dlg = invalid then return
    dlg.title = title
    dlg.message = [message]
    dlg.buttons = ["Cancelar", "Confirmar"]
    m.ytAction = action
    m.ytActionDlg = dlg
    dlg.ObserveField("buttonSelected", "OnYouTubeActionConfirmButton")
    dlg.ObserveField("wasClosed", "OnYouTubeActionConfirmClosed")
    m.top.GetScene().dialog = dlg
end sub

sub OnYouTubeActionConfirmButton(event as Object)
    dlg = event.GetRoSGNode()
    if dlg = invalid or m.ytActionDlg = invalid or not dlg.isSameNode(m.ytActionDlg) then return
    if event.GetData() = 1 then ExecuteYouTubeSettingsAction(m.ytAction)
    dlg.close = true
end sub

sub OnYouTubeActionConfirmClosed(event as Object)
    dlg = event.GetRoSGNode()
    if dlg = invalid or m.ytActionDlg = invalid or not dlg.isSameNode(m.ytActionDlg) then return
    dlg.UnobserveField("buttonSelected") : dlg.UnobserveField("wasClosed")
    m.ytActionDlg = invalid
    m.ytAction = ""
    m.top.SetFocus(true)
    RenderSettingsPage()
end sub

sub ExecuteYouTubeSettingsAction(action as String)
    section = PraxiSettingsYouTubeSection()
    if section = invalid then return
    if action = "clearSearch"
        if section.Exists("search_history") then section.Delete("search_history")
        if section.Flush()
            m.status.color = "0xA3CFA6FF" : m.status.text = "Historial de búsqueda eliminado de este perfil."
        else
            m.status.color = "0xF2A38CFF" : m.status.text = "No se pudo borrar el historial de búsqueda."
        end if
    end if
end sub

' Biblioteca: canales fijados por perfil (máximo 10). El ID del canal se resuelve al abrir Biblioteca, no aquí.
sub ActivateYouTubeChannelAction(accion as String)
    if m.youtubeProfileId = ""
        m.status.color = "0xF2A38CFF"
        m.status.text = "Biblioteca requiere un perfil Praxi activo."
        return
    end if
    if accion = "channelAdd"
        OpenYouTubeChannelKeyboard()
    else
        OpenYouTubeChannelRemoveChoice()
    end if
end sub

sub OpenYouTubeChannelKeyboard()
    dlg = CreateObject("roSGNode", "PraxiKeyboard")
    if dlg = invalid then return
    dlg.title = "Canal de YouTube para Biblioteca"
    dlg.text = ""
    dlg.buttons = ["Agregar", "Cancelar"]
    m.ytChannelKeyboardDlg = dlg
    dlg.ObserveField("buttonSelected", "OnYouTubeChannelKeyboardButton")
    dlg.ObserveField("wasClosed", "OnYouTubeChannelKeyboardClosed")
    dlg.callFunc("Open", m.top.GetScene().focusedChild)
    m.top.GetScene().dialog = dlg
end sub

sub OnYouTubeChannelKeyboardButton(event as Object)
    dlg = event.GetRoSGNode()
    if dlg = invalid or m.ytChannelKeyboardDlg = invalid or not dlg.isSameNode(m.ytChannelKeyboardDlg) then return
    if event.GetData() = 0 then AddYouTubeChannel(SafeStr(dlg.text))
    dlg.close = true
end sub

sub OnYouTubeChannelKeyboardClosed(event as Object)
    dlg = event.GetRoSGNode()
    if dlg = invalid or m.ytChannelKeyboardDlg = invalid or not dlg.isSameNode(m.ytChannelKeyboardDlg) then return
    dlg.UnobserveField("buttonSelected") : dlg.UnobserveField("wasClosed")
    m.ytChannelKeyboardDlg = invalid
    RenderSettingsPage()
end sub

sub AddYouTubeChannel(texto as String)
    datos = PraxiInvChannelParse(texto)
    res = "vacio"
    if datos.handle <> "" or datos.id <> "" then res = PraxiInvChannelAdd(m.youtubeProfileId, datos.handle, datos.id)
    m.status.color = Tern(res = "ok", "0xA3CFA6FF", "0xF2A38CFF")
    m.status.text = PraxiInvChannelMessage(res)
    RenderSettingsPage()
end sub

sub OpenYouTubeChannelRemoveChoice()
    lista = PraxiInvChannelsRead(m.youtubeProfileId)
    if lista.Count() = 0
        m.status.color = "0xF2A38CFF"
        m.status.text = "No hay canales en Biblioteca."
        return
    end if
    opciones = []
    for i = 0 to lista.Count() - 1
        opciones.Push({ displayText: lista[i].name, value: i.ToStr() })
    end for
    OpenYouTubeChoice("channelRemove", "Quitar canal de Biblioteca", opciones, "")
end sub

sub RemoveYouTubeChannelAt(indice as Integer)
    m.status.color = "0xA3CFA6FF"
    m.status.text = "Canal quitado de Biblioteca."
    if PraxiInvChannelRemove(m.youtubeProfileId, indice) <> true
        m.status.color = "0xF2A38CFF"
        m.status.text = "No se pudo quitar el canal."
    end if
end sub

' Crea una fuente SceneGraph real para las etiquetas dinámicas de Ajustes.
function YouTubeSettingsFont(size as Integer, bold as Boolean) as Object
    font = CreateObject("roSGNode", "Font")
    font.uri = "font:SystemFontFile"
    if bold then font.uri = "font:BoldSystemFontFile"
    font.size = size
    return font
end function
