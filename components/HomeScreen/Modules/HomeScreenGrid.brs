' Praxi · HomeScreen · HomeScreenGrid.
' Script del mismo componente SceneGraph; comparte el contexto m de HomeScreen.

sub SetGridError(context as String, detail as Dynamic)
    m.errorDetail = context + ": " + SafeStr(detail)
    if m.errorDetail = context + ": " then m.errorDetail = context + ": error desconocido"
    m.gridState = "error"
    RenderGrid()
end sub

function PraxiSafeTileWidth() as Integer
    return 275
end function

function VisRows() as Integer
    if m.NAV = invalid then return 0
    if m.navIdx < 0 then return 0
    if m.navIdx >= m.NAV.Count() then return 0
    id = m.NAV[m.navIdx].id
    if IsVodSection(id) or id = "search" or id = "history" then return 1
    return VISIBLE_ROWS()
end function

sub EnsureRowVisible()
    row = Int(m.gridIdx / GRID_COLS())
    if row < m.rowOffset
        m.rowOffset = row
    else if row > m.rowOffset + VisRows() - 1
        m.rowOffset = row - VisRows() + 1
    end if
    MaybeLoadMoreVod()   ' paginación infinita del catálogo VOD
end sub

sub MakeStatusLabel(msg as String)
    if m.NAV = invalid then return
    if m.navIdx < 0 then return
    if m.navIdx >= m.NAV.Count() then return
    id = m.NAV[m.navIdx].id
    tileH = Tern(IsVodSection(id) or id = "search" or id = "history", POSTER_TILE_H(), CH_TILE_H())
    stepX = PraxiSafeTileWidth() + 19.6
    startX = 86
    stepY = tileH + TILE_LABEL_H() + GRID_GAP()
    for row = 0 to VisRows() - 1
        for col = 0 to GRID_COLS() - 1
            sk = m.gridArea.CreateChild("Poster")
            sk.width  = PraxiSafeTileWidth()
            sk.height = tileH + TILE_LABEL_H()
            sk.translation = [startX + col * stepX, row * stepY]
            sk.loadDisplayMode = "scaleToFill"
            sk.uri = Tern(IsVodSection(id) or id = "search", "pkg:/images/ui/glass_tile_poster.png", "pkg:/images/ui/glass_tile_land.png")
            sk.opacity = 0.65
        end for
    end for
    lbl = m.gridArea.CreateChild("Label")
    lbl.text = msg
    lbl.font = ThemeFont(24, true)
    lbl.color = THEME_MUTED()
    lbl.translation = [0, 640]
    lbl.width = 1682
    lbl.horizAlign = "center"
end sub

sub MakeLockedState()
    g = m.gridArea.CreateChild("Group")
    g.translation = [0, 130]
    lockBg = g.CreateChild("Rectangle")
    lockBg.width  = 104
    lockBg.height = 104
    lockBg.translation = [789, 0]
    lockBg.color = "0x3B2A27FF"
    lockPic = g.CreateChild("Poster")
    lockPic.uri = "pkg:/images/ui/lock.png"
    lockPic.width = 58
    lockPic.height = 58
    lockPic.translation = [812, 23]
    lockPic.loadDisplayMode = "scaleToFit"
    title = g.CreateChild("Label")
    title.text = "Contenido para mayores de 18"
    title.font = ThemeFont(32, true)
    title.color = THEME_TEXT()
    title.translation = [0, 128]
    title.width = 1682
    title.horizAlign = "center"
    sub1 = g.CreateChild("Label")
    sub1.text = "Esta sección está protegida por el control parental."
    sub1.font = ThemeFont(20, false)
    sub1.color = THEME_MUTED()
    sub1.translation = [341, 178]
    sub1.width = 1000
    sub1.horizAlign = "center"
    sub1.wrap = true
    sub2 = g.CreateChild("Label")
    sub2.text = "Pulsa OK e introduce tu PIN para continuar."
    sub2.font = ThemeFont(21, false)
    sub2.color = THEME_MUTED()
    sub2.translation = [341, 214]
    sub2.width = 1000
    sub2.horizAlign = "center"
    sub2.wrap = true
    btn = g.CreateChild("Rectangle")
    btn.width  = 310
    btn.height = 58
    btn.translation = [686, 276]
    btn.color = THEME_ACCENT()
    btnLbl = g.CreateChild("Label")
    btnLbl.text = "Desbloquear · OK"
    btnLbl.font = ThemeFont(21, true)
    btnLbl.color = "0xFFFFFFFF"
    btnLbl.translation = [686, 276]
    btnLbl.width  = 310
    btnLbl.height = 58
    btnLbl.horizAlign = "center"
    btnLbl.vertAlign  = "center"
end sub

sub MakeNoHevcState()
    g = m.gridArea.CreateChild("Group")
    g.translation = [0, 150]
    title = g.CreateChild("Label")
    title.text = "Este Roku no puede reproducir este formato"
    title.font = ThemeFont(30, true)
    title.color = THEME_TEXT()
    title.translation = [0, 110]
    title.width = 1682
    title.horizAlign = "center"
    sub_ = g.CreateChild("Label")
    sub_.text = "No se pudo reproducir este título. Otros títulos pueden usar formatos compatibles."
    sub_.font = ThemeFont(23, false)
    sub_.color = THEME_MUTED()
    sub_.translation = [431, 158]
    sub_.width = 820
    sub_.horizAlign = "center"
    sub_.wrap = true
end sub

sub MakeErrorState()
    if m.NAV = invalid then return
    if m.navIdx < 0 then return
    if m.navIdx >= m.NAV.Count() then return
    g = m.gridArea.CreateChild("Group")
    g.translation = [0, 150]
    badge = g.CreateChild("Rectangle")
    badge.width = 84
    badge.height = 84
    badge.translation = [799, 0]
    badge.color = THEME_ERR_BG()
    icon = g.CreateChild("Label")
    icon.text = "!"
    icon.font = ThemeFont(46, true)
    icon.color = THEME_ERR_ICON()
    icon.translation = [799, 0]
    icon.width = 84
    icon.height = 84
    icon.horizAlign = "center"
    icon.vertAlign  = "center"
    title = g.CreateChild("Label")
    nav = m.NAV[m.navIdx]
    title.text = Tern(IsLiveSection(nav.id), "No se pudo cargar esta sección", "No se pudo cargar el contenido")
    title.font = ThemeFont(30, true)
    title.color = THEME_TEXT()
    title.translation = [0, 110]
    title.width = 1682
    title.horizAlign = "center"
    sub_ = g.CreateChild("Label")
    sub_.text = "Revisa tu conexión o inténtalo de nuevo. Aquí tienes el detalle del error."
    sub_.font = ThemeFont(23, false)
    sub_.color = THEME_MUTED()
    sub_.translation = [431, 158]
    sub_.width = 820
    sub_.horizAlign = "center"
    sub_.wrap = true
    detailBg = g.CreateChild("Rectangle")
    detailBg.width = 1000
    detailBg.height = 96
    detailBg.translation = [341, 210]
    detailBg.color = "0x3B2A27FF"
    detail = g.CreateChild("Label")
    detail.text = m.errorDetail
    detail.font = ThemeFont(19, false)
    detail.color = "0xF2A38CFF"
    detail.translation = [365, 224]
    detail.width = 952
    detail.height = 70
    detail.wrap = true
    detail.maxLines = 3
    btn = g.CreateChild("Rectangle")
    btn.width = 240
    btn.height = 54
    btn.translation = [721, 334]
    btn.color = THEME_ACCENT()
    btnLbl = g.CreateChild("Label")
    btnLbl.text = "Reintentar · OK"
    btnLbl.font = ThemeFont(20, true)
    btnLbl.color = "0xFFFFFFFF"
    btnLbl.translation = [721, 334]
    btnLbl.width = 240
    btnLbl.height = 54
    btnLbl.horizAlign = "center"
    btnLbl.vertAlign  = "center"
end sub

sub MakeMaintenanceState()
    lbl = m.gridArea.CreateChild("Label")
    lbl.translation = [0, 380]
    lbl.width = 1700
    lbl.text = "Mantenimiento"
    lbl.font = ThemeFont(40, true)
    lbl.color = THEME_TEXT()
    lbl.horizAlign = "center"
end sub

sub MakeEmptyState()
    if m.NAV = invalid then return
    if m.navIdx < 0 then return
    if m.navIdx >= m.NAV.Count() then return
    nav = m.NAV[m.navIdx]
    g = m.gridArea.CreateChild("Group")
    g.translation = [0, 170]
    badge = g.CreateChild("Rectangle")
    badge.width = 92
    badge.height = 92
    badge.translation = [795, 0]
    badge.color = THEME_SURFACE()
    icon = g.CreateChild("Label")
    icon.text = "—"
    icon.font = ThemeFont(38, true)
    icon.color = THEME_ACCENT_LT()
    icon.translation = [795, 0]
    icon.width = 92
    icon.height = 92
    icon.horizAlign = "center"
    icon.vertAlign  = "center"
    title = g.CreateChild("Label")
    title.font = ThemeFont(30, true)
    title.color = THEME_TEXT()
    title.translation = [0, 116]
    title.width = 1682
    title.horizAlign = "center"
    if nav.id = "vivo" and HasCurrentCategory()
        title.text = Tern(nav.id = "history", "Aún no has visto contenido", "Todavía no hay contenido")
    else
        title.text = Tern(nav.id = "history", "Aún no has visto contenido", "Todavía no hay contenido")
    end if
    sub_ = g.CreateChild("Label")
    sub_.font = ThemeFont(23, false)
    sub_.color = THEME_MUTED()
    sub_.translation = [381, 166]
    sub_.width = 920
    sub_.horizAlign = "center"
    sub_.wrap = true
    sub_.text = Tern(nav.id = "history", "Aquí aparecerá lo que reproduzcas para que puedas retomarlo.", "Prueba con otra categoría.")
end sub

sub MakeTileGrid(isPoster as Boolean)
    if m.NAV = invalid then return
    if m.navIdx < 0 then return
    if m.navIdx >= m.NAV.Count() then return
    tileH   = Tern(isPoster, POSTER_TILE_H(), CH_TILE_H())
    labelH  = TILE_LABEL_H()
    stepX   = PraxiSafeTileWidth() + 19.6
    startX = 86
    stepY   = tileH + labelH + GRID_GAP()
    cols    = GRID_COLS()
    isMovies = FxIsMovies()
    firstIdx = m.rowOffset * cols
    lastIdx  = firstIdx + (VisRows() * cols) - 1
    if lastIdx > m.items.Count() - 1 then lastIdx = m.items.Count() - 1
    for i = firstIdx to lastIdx
        it = m.items[i]
        col = i mod cols
        row = Int(i / cols) - m.rowOffset
        focused = (m.region = "grid") and (i = m.gridIdx)
        tile = m.gridArea.CreateChild("Group")
        tile.translation = [startX + col * stepX, row * stepY]
        tile.scaleRotateCenter = [PraxiSafeTileWidth() / 2.0, (tileH + labelH) / 2.0]
        if isMovies and focused
            tile.scale = [FxFocusScale(), FxFocusScale()]
        end if
        if focused or isMovies
            ring = tile.CreateChild("Rectangle")
            ring.width  = PraxiSafeTileWidth() + 12
            ring.height = tileH + labelH + 12
            ring.translation = [-6, -6]
            ring.color = THEME_ACCENT()
            ring.visible = focused
            if isMovies
                m.fxTiles[i.ToStr()] = { group: tile, ring: ring }
            end if
        end if
        wrap = tile.CreateChild("Poster")
        wrap.width = PraxiSafeTileWidth()
        wrap.height = tileH + labelH
        wrap.loadDisplayMode = "scaleToFill"
        wrap.uri = Tern(isPoster, "pkg:/images/ui/glass_tile_poster.png", "pkg:/images/ui/glass_tile_land.png")
        posterUri = SafeStr(it._historyPoster)
        if posterUri = "" then posterUri = PosterImageUrl(it, PraxiSafeTileWidth())
        if m.NAV[m.navIdx].id = "history"
            titleCard = tile.CreateChild("Rectangle")
            titleCard.width = PraxiSafeTileWidth()
            titleCard.height = tileH
            titleCard.color = "0x173F42FF"
            titleLbl = tile.CreateChild("Label")
            titleLbl.translation = [12, 12]
            titleLbl.width = PraxiSafeTileWidth() - 24
            titleLbl.height = tileH - 24
            titleLbl.wrap = true
            titleLbl.maxLines = 4
            titleLbl.horizAlign = "center"
            titleLbl.vertAlign = "center"
            titleLbl.font = ThemeFont(22, true)
            titleLbl.color = THEME_TEXT()
            titleLbl.text = SafeStr(it.name)
        end if
        img = tile.CreateChild("Poster")
        SetRemotePoster(img, PraxiSafeTileWidth(), tileH, posterUri)
        if isPoster and SafeStr(it.audioLanguage) <> ""
            audioBg = tile.CreateChild("Rectangle")
            audioBg.width = 122 : audioBg.height = 30 : audioBg.translation = [8, 8]
            audioBg.color = "0x0D242AEE"
            audioLbl = tile.CreateChild("Label")
            audioLbl.text = "AUDIO ESPAÑOL"
            audioLbl.font = ThemeFont(14, true) : audioLbl.color = "0xF8F5EEFF"
            audioLbl.translation = [8, 8] : audioLbl.width = 122 : audioLbl.height = 30
            audioLbl.horizAlign = "center" : audioLbl.vertAlign = "center"
        end if
        if isPoster
            codecText = VodCodecForItem(it)
            if codecText <> ""
                codecBg = tile.CreateChild("Rectangle")
                codecBg.width = 120
                codecBg.height = 30
                codecBg.translation = [PraxiSafeTileWidth() - 128, 8]
                codecBg.color = "0x3B2A27E8"
                codecLbl = tile.CreateChild("Label")
                codecLbl.text = codecText.Replace("H.264/", "").Replace("H.265/", "")
                codecLbl.font = ThemeFont(15, true)
                codecLbl.color = "0xE9E4D6FF"
                codecLbl.translation = [PraxiSafeTileWidth() - 128, 8]
                codecLbl.width = 120
                codecLbl.height = 30
                codecLbl.horizAlign = "center"
                codecLbl.vertAlign = "center"
            end if
        end if
        if not isPoster
            liveBg = tile.CreateChild("Rectangle")
            liveBg.width = 68
            liveBg.height = 22
            liveBg.translation = [8, 6]
            liveBg.color = THEME_LIVE()
            liveLbl = tile.CreateChild("Label")
            liveLbl.text = "EN VIVO"
            liveLbl.font = ThemeFont(13, true)
            liveLbl.color = "0xFFFFFFFF"
            liveLbl.translation = [8, 6]
            liveLbl.width = 68
            liveLbl.height = 22
            liveLbl.horizAlign = "center"
            liveLbl.vertAlign  = "center"
            if IsLocked(it)
                lockBg = tile.CreateChild("Rectangle")
                lockBg.width = 34
                lockBg.height = 22
                lockBg.translation = [PraxiSafeTileWidth() - 42, 6]
                lockBg.color = "0x3B2A27CC"
                lockLbl = tile.CreateChild("Label")
                lockLbl.text = "+18"
                lockLbl.font = ThemeFont(13, true)
                lockLbl.color = THEME_GOLD()
                lockLbl.translation = [PraxiSafeTileWidth() - 42, 6]
                lockLbl.width = 34
                lockLbl.height = 22
                lockLbl.horizAlign = "center"
                lockLbl.vertAlign  = "center"
            end if
        end if
        name = tile.CreateChild("Label")
        name.text = SafeStr(it.name)
        name.font = ThemeFont(26, true)
        name.color = THEME_TEXT()
        name.translation = [11, tileH]
        name.width  = PraxiSafeTileWidth() - 22
        name.height = labelH
        name.vertAlign = "center"
        name.ellipsisText = "..."
    end for
end sub
