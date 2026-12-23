' YouTube Settings: preferencias Playlet centralizadas en Ajustes de Praxi.
' Los datos se conservan en PraxiYouTube_<id> y se cargan antes de crear Playlet.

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
    m.youtubeCountries = []
    m.choiceOpen = false
    m.choiceMode = ""
    m.choiceOptions = []
    m.choiceIndex = 0
    m.choiceStart = 0
    m.choiceKey = ""
    m.choiceTitle = ""
    m.choiceSelected = {}
    m.sponsorCategory = ""
    m.homeLayout = []
    m.ytActionDlg = invalid
    m.ytAction = ""
    m.ytKeyboardDlg = invalid
    m.cacheClearTask = m.top.FindNode("youtubeCacheClearTask")
    m.cacheClearRunning = false
    if m.cacheClearTask <> invalid then m.cacheClearTask.ObserveField("result", "OnYouTubeCacheClearResult")
    countryRaw = ReadAsciiFile("pkg:/youtube-countries.json")
    if countryRaw <> invalid and countryRaw <> ""
        parsedCountries = ParseJson(countryRaw)
        if Type(parsedCountries) = "roArray" and parsedCountries.Count() = 250
            m.youtubeCountries = parsedCountries
        end if
    end if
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
    ' La telemetría de Playlet permanece desactivada por política del proyecto.
    if m.youtubePrefs["dev.diagnostics.enabled"] <> false
        m.youtubePrefs["dev.diagnostics.enabled"] = false
        SaveYouTubeSettings(false)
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
    if key = "content.region" then return "auto"
    if key = "content_feed.disable_shorts" then return false
    if key = "playback.autoplay" then return true
    if key = "playback.preferred_quality" then return "auto"
    if key = "playback.disable_auto_dubbed" then return false
    if key = "backend.selected" then return "playlet"
    if key = "invidious.proxy_videos" then return "if_needed"
    if key = "sponsorblock.enabled" then return true
    if key = "sponsorblock.show_notifications" then return true
    if key = "search_history.enabled" then return true
    if key = "misc.queue_notifications" then return true
    if key = "invidious.instance" then return ""
    if key = "sponsorblock.categories"
        return {
            sponsor: { option: "auto_skip" }
            selfpromo: { option: "manual_skip" }
            interaction: { option: "manual_skip" }
            poi_highlight: { option: "show_in_seekbar" }
            intro: { option: "manual_skip" }
            outro: { option: "manual_skip" }
            preview: { option: "manual_skip" }
            hook: { option: "manual_skip" }
            filler: { option: "manual_skip" }
            music_offtopic: { option: "manual_skip" }
        }
    end if
    if key = "dev.invidious_local_server" then return true
    if key = "misc.home_screen_layout" then return DefaultYouTubeHomeLayout()
    return invalid
end function

function DefaultYouTubeHomeLayout() as Object
    return [
        { id: "subscriptions", enabled: true }
        { id: "recommended", enabled: true }
        { id: "popular", enabled: true }
        { id: "playlists", enabled: true }
        { id: "watch_history", enabled: true }
        { id: "trending_livestreams", enabled: true }
        { id: "trending_gaming", enabled: true }
    ]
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
    m.youtubePrefs["dev.diagnostics.enabled"] = false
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

function BuildYouTubeSettingRows() as Object
    return [
        { title: "País del contenido", key: "content.region", kind: "country", section: "CONTENIDO" }
        { title: "Desactivar Shorts", key: "content_feed.disable_shorts", kind: "boolean" }
        { title: "Reproducción automática", key: "playback.autoplay", kind: "boolean", section: "REPRODUCCIÓN" }
        { title: "Calidad preferida", key: "playback.preferred_quality", kind: "quality" }
        { title: "Desactivar audio doblado automáticamente", key: "playback.disable_auto_dubbed", kind: "boolean" }
        { title: "Motor de contenido", key: "backend.selected", kind: "radio", section: "MOTOR DE CONTENIDO", options: [{ displayText: "Playlet (local)", value: "playlet" }, { displayText: "Invidious", value: "invidious" }] }
        { title: "Instancia de Invidious", key: "invidious.instance", kind: "text" }
        { title: "Proxy de videos", key: "invidious.proxy_videos", kind: "radio", options: [{ displayText: "Siempre", value: "always" }, { displayText: "Solo si es necesario", value: "if_needed" }, { displayText: "Nunca", value: "never" }] }
        { title: "Activar SponsorBlock", key: "sponsorblock.enabled", kind: "boolean", section: "SPONSORBLOCK" }
        { title: "Mostrar notificaciones", key: "sponsorblock.show_notifications", kind: "boolean" }
        { title: "Categorías de SponsorBlock", key: "sponsorblock.categories", kind: "sponsor" }
        { title: "Guardar historial de búsqueda", key: "search_history.enabled", kind: "boolean", section: "BÚSQUEDA" }
        { title: "Borrar historial de búsqueda", key: "search_history.clear_search_history", kind: "action", action: "clearSearch" }
        { title: "Organizar pantalla de inicio", key: "misc.home_screen_layout", kind: "home", section: "PANTALLA DE INICIO" }
        { title: "Notificaciones de cola", key: "misc.queue_notifications", kind: "boolean" }
        { title: "Limpiar caché de Playlet", key: "dev.clear_cache", kind: "action", action: "clearCache", section: "AVANZADO" }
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
        return [{ title: "Servidor local para Invidious", key: "dev.invidious_local_server", kind: "boolean" }]
    end if
    return []
end function

function YouTubeSettingDisplayValue(row as Object) as String
    if row.kind = "boolean"
        return Tern(YouTubePreferenceValue(row.key), "Activado", "Desactivado")
    else if row.kind = "country"
        value = YouTubePreferenceValue(row.key)
        for each option in m.youtubeCountries
            if option.value = value then return option.displayText
        end for
        return "Automático (cuenta Roku)"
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
    else if row.kind = "sponsor"
        return "Configurar categorías"
    else if row.kind = "home"
        return "Editar secciones y orden"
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
            m.pageDescription.text = "Preferencias de Playlet guardadas por separado para cada perfil de Praxi."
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

sub ActivateYouTubeSetting(row as Object)
    if not m.youtubePrefsValid
        m.status.color = "0xF2A38CFF"
        m.status.text = "No se pueden editar preferencias dañadas para evitar perder datos."
        return
    end if
    if row.kind = "boolean"
        SetYouTubePreference(row.key, not YouTubePreferenceValue(row.key))
    else if row.kind = "country"
        if m.youtubeCountries.Count() <> 250
            m.status.color = "0xF2A38CFF" : m.status.text = "No se pudo cargar el catálogo de países."
            return
        end if
        OpenYouTubeChoice("single", "País del contenido", m.youtubeCountries, row.key)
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
    else if row.kind = "sponsor"
        OpenSponsorBlockCategories()
    else if row.kind = "home"
        OpenYouTubeHomeLayout()
    else if row.action = "clearSearch"
        OpenYouTubeActionConfirm("clearSearch", "Borrar historial de búsqueda", "Se eliminarán las sugerencias guardadas en este perfil.")
    else if row.action = "clearCache"
        OpenYouTubeActionConfirm("clearCache", "Limpiar caché de Playlet", "Se limpiarán los volúmenes tmp:/ y cachefs:/, excepto los registros de cachefs:/logs.")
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
        if m.choiceMode = "homeLayout"
            label.text = Tern(option.enabled, "✓  ", "○  ") + YouTubeHomeLayoutName(option.id)
        else if m.choiceMode = "quality"
            label.text = Tern(m.choiceSelected.DoesExist(option.value), "✓  ", "○  ") + option.displayText
        else if m.choiceMode = "sponsorCategories"
            label.text = YouTubeSponsorCategoryName(option.value) + "  ·  " + YouTubeSponsorCategoryValue(option.value)
        else
            label.text = option.displayText
        end if
        rowNumber = rowNumber + 1
    end for
    hint = m.top.FindNode("choiceHint")
    if hint <> invalid
        if m.choiceMode = "homeLayout"
            hint.text = "OK Activar/desactivar  ·  ←/→ Reordenar  ·  * Guardar  ·  Atrás Cancelar"
        else if m.choiceMode = "quality"
            hint.text = "OK Activar/desactivar  ·  * Guardar  ·  Atrás Cancelar"
        else
            hint.text = "↑ / ↓ Navegar  ·  OK Seleccionar  ·  Atrás Volver"
        end if
    end if
end sub

function HandleYouTubeChoiceKey(key as String) as Boolean
    if key = "back"
        if m.choiceMode = "sponsorOption"
            m.choiceMode = "sponsorCategories"
            m.choiceTitle = "Categorías de SponsorBlock"
            RenderYouTubeChoice()
            return true
        end if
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
    if m.choiceMode = "homeLayout"
        if key = "left" and m.choiceIndex > 0
            item = m.homeLayout[m.choiceIndex]
            m.homeLayout[m.choiceIndex] = m.homeLayout[m.choiceIndex - 1]
            m.homeLayout[m.choiceIndex - 1] = item
            m.choiceIndex = m.choiceIndex - 1
            m.choiceOptions = m.homeLayout
            RenderYouTubeChoice()
            return true
        else if key = "right" and m.choiceIndex < m.homeLayout.Count() - 1
            item = m.homeLayout[m.choiceIndex]
            m.homeLayout[m.choiceIndex] = m.homeLayout[m.choiceIndex + 1]
            m.homeLayout[m.choiceIndex + 1] = item
            m.choiceIndex = m.choiceIndex + 1
            m.choiceOptions = m.homeLayout
            RenderYouTubeChoice()
            return true
        else if key = "OK"
            homeItem = m.homeLayout[m.choiceIndex]
            homeItem.enabled = not homeItem.enabled
            m.homeLayout[m.choiceIndex] = homeItem
            m.choiceOptions = m.homeLayout
            RenderYouTubeChoice()
            return true
        else if key = "options"
            SetYouTubePreference("misc.home_screen_layout", m.homeLayout)
            CloseYouTubeChoice()
            return true
        end if
        return true
    end if
    if key = "OK"
        if m.choiceMode = "single"
            selected = m.choiceOptions[m.choiceIndex]
            SetYouTubePreference(m.choiceKey, selected.value)
            CloseYouTubeChoice()
        else if m.choiceMode = "sponsorCategories"
            m.sponsorCategory = m.choiceOptions[m.choiceIndex].value
            options = [
                { displayText: "Omitir automáticamente", value: "auto_skip" }
                { displayText: "Omitir manualmente", value: "manual_skip" }
                { displayText: "Mostrar en la barra de búsqueda", value: "show_in_seekbar" }
                { displayText: "No hacer nada", value: "ignore" }
            ]
            current = YouTubePreferenceValue("sponsorblock.categories")
            category = current[m.sponsorCategory]
            m.choiceIndex = 0
            if category <> invalid
                for i = 0 to options.Count() - 1
                    if options[i].value = category.option then m.choiceIndex = i
                end for
            end if
            m.choiceOptions = options
            m.choiceMode = "sponsorOption"
            m.choiceTitle = YouTubeSponsorCategoryName(m.sponsorCategory)
            m.choiceStart = 0
            RenderYouTubeChoice()
        else if m.choiceMode = "sponsorOption"
            selected = m.choiceOptions[m.choiceIndex]
            categories = YouTubePreferenceValue("sponsorblock.categories")
            categories[m.sponsorCategory] = { option: selected.value }
            SetYouTubePreference("sponsorblock.categories", categories)
            m.choiceOptions = YouTubeSponsorCategories()
            m.choiceMode = "sponsorCategories"
            m.choiceTitle = "Categorías de SponsorBlock"
            m.choiceIndex = 0
            RenderYouTubeChoice()
        end if
        return true
    end if
    return true
end function

sub CloseYouTubeChoice()
    m.choiceOpen = false
    m.choiceMode = ""
    m.choiceOverlay.visible = false
    RenderSettingsPage()
end sub

function YouTubeSponsorCategories() as Object
    return [
        { displayText: "Patrocinios", value: "sponsor" }
        { displayText: "Autopromoción", value: "selfpromo" }
        { displayText: "Interacción", value: "interaction" }
        { displayText: "Momentos destacados", value: "poi_highlight" }
        { displayText: "Introducción", value: "intro" }
        { displayText: "Final", value: "outro" }
        { displayText: "Avances", value: "preview" }
        { displayText: "Gancho", value: "hook" }
        { displayText: "Relleno", value: "filler" }
        { displayText: "Música no relacionada", value: "music_offtopic" }
    ]
end function

function YouTubeSponsorCategoryName(key as String) as String
    for each item in YouTubeSponsorCategories()
        if item.value = key then return item.displayText
    end for
    return key
end function

function YouTubeSponsorCategoryValue(key as String) as String
    categories = YouTubePreferenceValue("sponsorblock.categories")
    if categories[key] = invalid then return "Omitir manualmente"
    option = categories[key].option
    if option = "auto_skip" then return "Omitir automáticamente"
    if option = "show_in_seekbar" then return "Mostrar en barra"
    if option = "ignore" then return "No hacer nada"
    return "Omitir manualmente"
end function

sub OpenSponsorBlockCategories()
    m.choiceMode = "sponsorCategories"
    m.choiceTitle = "Categorías de SponsorBlock"
    m.choiceOptions = YouTubeSponsorCategories()
    m.choiceIndex = 0
    m.choiceStart = 0
    m.choiceOpen = true
    m.choiceOverlay.visible = true
    RenderYouTubeChoice()
end sub

function YouTubeHomeLayoutName(id as String) as String
    names = {
        subscriptions: "Suscripciones"
        recommended: "Recomendados"
        popular: "Populares"
        playlists: "Listas de reproducción"
        watch_history: "Historial"
        trending_livestreams: "Directos en tendencia"
        trending_gaming: "Juegos en tendencia"
    }
    if names.DoesExist(id) then return names[id]
    return id
end function

sub OpenYouTubeHomeLayout()
    stored = YouTubePreferenceValue("misc.home_screen_layout")
    m.homeLayout = ParseJson(FormatJson(stored))
    if Type(m.homeLayout) <> "roArray" then m.homeLayout = DefaultYouTubeHomeLayout()
    m.choiceMode = "homeLayout"
    m.choiceTitle = "Organizar pantalla de inicio"
    m.choiceOptions = m.homeLayout
    m.choiceIndex = 0
    m.choiceStart = 0
    m.choiceOpen = true
    m.choiceOverlay.visible = true
    RenderYouTubeChoice()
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
    else if action = "clearCache"
        if m.cacheClearTask = invalid
            m.status.color = "0xF2A38CFF" : m.status.text = "No está disponible la tarea para limpiar la caché."
            return
        end if
        if m.cacheClearRunning
            m.status.color = "0xFFD58AFF" : m.status.text = "La limpieza de caché ya está en curso."
            return
        end if
        m.cacheClearRunning = true
        m.status.color = "0xB9D3CEFF" : m.status.text = "Limpiando caché de Playlet..."
        m.cacheClearTask.control = "RUN"
    end if
end sub

sub OnYouTubeCacheClearResult(event as Object)
    m.cacheClearRunning = false
    if event.GetData() = true
        m.status.color = "0xA3CFA6FF" : m.status.text = "Caché de Playlet limpiada."
    else
        m.status.color = "0xF2A38CFF" : m.status.text = "La limpieza de caché terminó con errores."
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
