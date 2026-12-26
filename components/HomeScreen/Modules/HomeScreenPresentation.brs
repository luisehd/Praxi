' Praxi · HomeScreen · HomeScreenPresentation.
' Script del mismo componente SceneGraph; comparte el contexto m de HomeScreen.

sub RenderHeader()
    if m.NAV = invalid then return
    if m.navIdx < 0 then return
    if m.navIdx >= m.NAV.Count() then return
    nav = m.NAV[m.navIdx]
    if m.fxLogo <> invalid then m.fxLogo.visible = (nav.id = "framextv")
    if m.fxTitle <> invalid then m.fxTitle.visible = (nav.id = "framextv")
    m.eyebrow.font = ThemeFont(30, true)
    m.sectionTitle.font = ThemeFont(42, true)
    m.sectionSub.font = ThemeFont(25, false)
    m.hardwareLabel.visible = false
    m.content.translation = [0, 0]

    liveBackground = m.top.FindNode("liveBackground")
    if IsLiveSection(nav.id)
        if liveBackground <> invalid then liveBackground.visible = true
        m.eyebrow.font = ThemeFont(54, true)
        m.sectionSub.font = ThemeFont(30, false)
        m.sectionSub.translation = [0, 62]
        m.catRow.translation = [80, 116]
        m.gridArea.translation = [80, 220]
    else
        if liveBackground <> invalid then liveBackground.visible = false
    end if
    m.hardwareSummary.visible = IsLiveSection(nav.id)
    if IsLiveSection(nav.id)
        ' El estado del dispositivo ocupa una segunda línea para no invadir el título ni los accesos.
        m.hardwareSummary.translation = [80, 112]
    else
        m.hardwareSummary.translation = [420, 2]
    end if
    if m.fxSearchField <> invalid
        m.fxSearchField.visible = (nav.id = "framextv")
        if nav.id = "framextv"
            FxSetFieldFocus(m.region = "fxsearch")
        end if
    end if
    m.eyebrow.text = UCase(nav.label)
    m.eyebrow.color = THEME_ACCENT_LT()
    if nav.id = "framextv"
        m.eyebrow.text = "PRAXI"
    end if
    m.sectionTitle.visible = true
    m.titleAccent.visible = true
    m.sectionSub.visible = true
    m.sectionSub.translation = [0, 98]
    m.catRow.translation = [80, 188]
    m.gridArea.translation = [80, 278]
    if nav.id = "framextv"
        ' Películas: hero y filas en coordenadas absolutas; logo y título en la cabecera.
        m.gridArea.translation = [0, 0]
        m.eyebrow.visible = false
        m.sectionTitle.visible = false
        m.titleAccent.visible = false
        m.sectionSub.visible = false
        if m.fxLogo <> invalid then m.fxLogo.visible = true
        if m.fxTitle <> invalid then m.fxTitle.visible = true
    else
        m.gridArea.translation = [80, 278]
        m.eyebrow.visible = true
        if m.fxLogo <> invalid then m.fxLogo.visible = false
        if m.fxTitle <> invalid then m.fxTitle.visible = false
    end if
    if nav.id = "home"
        m.eyebrow.text = "PRAXI"
        m.sectionTitle.text = "Recomendados"
        m.sectionTitle.visible = true
        m.titleAccent.visible = true
        m.sectionSub.translation = [0, 98]
        m.gridArea.translation = [80, 196]
    else if IsLiveSection(nav.id)
        m.eyebrow.text = "PRAXI · EN VIVO"
        m.sectionTitle.visible = false
        m.titleAccent.visible = false
        m.sectionSub.translation = [0, 20]
        m.catRow.translation = [80, 116]
        m.gridArea.translation = [80, 220]
    else if nav.id = "history"
        m.sectionTitle.text = "Visto recientemente"
    else if nav.id = "settings"
        m.sectionTitle.text = "Ajustes de Praxi"
    else if nav.id = "search"
        m.sectionTitle.text = "Buscar contenido"
    else if HasCurrentCategory() and not m.seriesMode
        m.sectionTitle.text = SafeStr(m.categories[m.catIdx].name)
    else if not m.seriesMode
        m.sectionTitle.text = nav.label
    end if
    if m.liveGuideActive = true
        if m.menuHintLabel = invalid then m.menuHintLabel = m.top.FindNode("menuHintLabel")
        if m.menuHintLabel <> invalid then m.menuHintLabel.visible = false
        if m.liveGuideGenreSelected = true
            m.eyebrow.visible = true
            m.eyebrow.text = "TV EN VIVO"
            m.sectionTitle.visible = false
            m.titleAccent.visible = false
            m.sectionSub.visible = true
            m.sectionSub.translation = [0, 42]
            m.gridArea.translation = [80, 220]
            if m.liveGuideBackHint <> invalid
                m.liveGuideBackHint.text = "ATRÁS: GÉNEROS"
                m.liveGuideBackHint.visible = true
            end if
        else
            m.eyebrow.visible = false
            m.sectionTitle.visible = false
            m.titleAccent.visible = false
            m.sectionSub.visible = false
            m.gridArea.visible = false
            if m.liveGuideBackHint <> invalid then m.liveGuideBackHint.visible = false
        end if
        return
    end if
    if m.uiNotice <> ""
        m.sectionSub.color = THEME_GOLD()
        m.sectionSub.text = m.uiNotice
        return
    end if
    m.sectionSub.color = THEME_MUTED()
    count = m.items.Count()
    if m.gridState = "loading"
        m.sectionSub.text = "Cargando contenido…"
    else if m.gridState = "error"
        m.sectionSub.text = "No se pudo cargar el contenido"
    else if count = 0
        m.sectionSub.text = "No hay contenido disponible"
    else if IsLiveSection(nav.id)
        catTxt = ""
        if nav.id = "vivo" and m.catIdx >= 0 and m.catIdx < m.categories.Count()
            catTxt = SafeStr(m.categories[m.catIdx].name) + "  ·  "
        end if
        m.sectionSub.text = catTxt + count.ToStr() + Tern(count = 1, " canal", " canales")
    else
        unidad = Tern(IsVodSection(nav.id) or nav.id = "search" or nav.id = "history", " títulos", " canales")
        totalRows = Int((count - 1) / GRID_COLS()) + 1
        rowTxt = ""
        if totalRows > VisRows()
            curRow = m.rowOffset + 1
            rowTxt = "  ·  fila " + curRow.ToStr() + " de " + totalRows.ToStr()
        end if
        m.sectionSub.text = count.ToStr() + unidad + rowTxt
    end if
end sub

sub SetHardwareIndicator(prefix as String, value as Dynamic)
    isYes = (value = true)
    isNo = (value = false)
    checkShort = m.top.FindNode(prefix + "CheckShort")
    checkLong = m.top.FindNode(prefix + "CheckLong")
    checkX1 = m.top.FindNode(prefix + "X1")
    checkX2 = m.top.FindNode(prefix + "X2")
    checkUnknown = m.top.FindNode(prefix + "Unknown")
    if checkShort <> invalid then checkShort.visible = isYes
    if checkLong <> invalid then checkLong.visible = isYes
    if checkX1 <> invalid then checkX1.visible = isNo
    if checkX2 <> invalid then checkX2.visible = isNo
    if checkUnknown <> invalid then checkUnknown.visible = (value = invalid)
end sub

sub RenderHardwareSummary()
    info = m.top.hardwareInfo
    if info = invalid then return
    name = SafeStr(info.modelName)
    if name = "" then name = "Roku " + SafeStr(info.model)
    resolution = SafeStr(info.videoMode)
    if resolution = "" then resolution = "No determinado"
    m.hardwareModel.text = name
    m.hardwareResolution.text = resolution
    SetHardwareIndicator("avc", info.avc)
    SetHardwareIndicator("hevc", info.hevc)
    m.hardwareCompat2.text = ""
    if info.avc = true and info.hevc = true
        m.hardwareCompat1.color = "0xA3CFA6FF"
        m.hardwareCompat1.text = "Este Roku reproduce contenido compatible con H.264 y H.265."
        else if info.avc = true and info.hevc = false
        m.hardwareCompat1.color = "0xF2A38CFF"
        m.hardwareCompat1.text = "H.264 disponible · Modo de compatibilidad activo."
        m.hardwareCompat2.color = "0xB9D3CEFF"
        m.hardwareCompat2.text = "Praxi probará automáticamente fuentes alternativas compatibles." 
    else if info.avc = invalid or info.hevc = invalid
        m.hardwareCompat1.color = "0xB9D3CEFF"
        m.hardwareCompat1.text = "No se pudo comprobar la compatibilidad de video."
    else
        m.hardwareCompat1.color = "0xF2A38CFF"
        m.hardwareCompat1.text = "Este Roku no confirmó compatibilidad con H.264 ni H.265."
    end if
end sub

sub RenderCategories()
    if m.NAV = invalid then return
    if m.navIdx < 0 then return
    if m.navIdx >= m.NAV.Count() then return
    m.catRow.RemoveChildren(m.catRow.GetChildren(-1, 0))
    m.liveCatOverlay.RemoveChildren(m.liveCatOverlay.GetChildren(-1, 0))
    m.liveCatOverlay.visible = false
    nav = m.NAV[m.navIdx]
    m.catRow.visible = true
    if nav.id = "vivo"
        if m.liveGuideActive = true
            m.catRow.visible = false
            return
        end if
        RenderLiveCategories()
        return
    end if
    if nav.id = "home" or nav.id = "history" or nav.id = "settings" or nav.id = "search" or nav.id = "youtube" or nav.id = "framextv" or nav.id = "fxseries" or nav.id = "anime"
        m.catRow.visible = false
        return
    end if
    CHIP_H = 58 : FS = 20 : AVAIL_W = 1760
    widths = []
    for i = 0 to m.categories.Count() - 1
        widths.Push(52 + TextW(SafeStr(m.categories[i].name), FS) + 22)
    end for
    shift = 0
    if m.catIdx > 0
        endX = 0
        for i = 0 to m.catIdx
            endX = endX + widths[i] + 12
        end for
        if endX > AVAIL_W - 40 then shift = AVAIL_W - endX - 40
    end if
    x = shift
    for i = 0 to m.categories.Count() - 1
        label = SafeStr(m.categories[i].name) : w = widths[i]
        if x + w > -50 and x < AVAIL_W + 50
            chip = m.catRow.CreateChild("Group")
            chip.translation = [x, 0]
            focused = (m.region = "cats") and (i = m.catIdx)
            bg = chip.CreateChild("Poster")
            bg.width = w : bg.height = CHIP_H
            bg.loadDisplayMode = "scaleToFill"
            bg.uri = Tern(focused or i = m.catIdx, "pkg:/images/ui/praxi_pill_focus.png", "pkg:/images/ui/praxi_pill_idle.png")
            txt = chip.CreateChild("Label")
            txt.text = label : txt.font = ThemeFont(FS, true)
            txt.color = Tern(focused or i = m.catIdx, "0xFFFFFFFF", "0xE9E4D6FF")
            txt.translation = [52, 0] : txt.height = CHIP_H : txt.vertAlign = "center"
        end if
        x = x + w + 12
    end for
end sub
