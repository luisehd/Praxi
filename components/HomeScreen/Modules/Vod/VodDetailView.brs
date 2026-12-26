function VodViewSafeStr(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function

' Vista autónoma del detalle VOD.
' Solo consume el snapshot público viewModel; no accede al contexto ni al estado de HomeScreen.

sub init()
    m.fontCache = {}
    m.top.ObserveField("viewModel", "OnViewModelChanged")
end sub

sub OnViewModelChanged(event as Object)
    RenderVodDetailView()
end sub

sub RenderVodDetailView()
    g = m.top
    g.RemoveChildren(g.GetChildren(-1, 0))
    vm = g.viewModel
    if vm = invalid
        g.visible = false
        return
    end if
    g.visible = true

    if vm.mode = "movie" and VodViewSafeStr(vm.backdropUri) <> ""
        backdrop = g.CreateChild("Poster")
        SetVodViewPoster(backdrop, 1920, 1080, vm.backdropUri)
        backdrop.loadDisplayMode = "scaleToZoom"
        backdrop.opacity = 0.35
        shade = g.CreateChild("Rectangle")
        shade.width = 1920 : shade.height = 1080
        shade.color = "0x0D242AE0"
    else
        bg = g.CreateChild("Rectangle")
        bg.width = 1920 : bg.height = 1080 : bg.color = "0x0D242AFF"
        card = g.CreateChild("Rectangle")
        card.translation = [64, 54] : card.width = 1792 : card.height = 972 : card.color = "0x0D242AFF"
    end if

    if vm.mode = "series"
        RenderVodViewSeries(g, vm)
    else if vm.mode <> ""
        RenderVodViewPlayable(g, vm)
    end if

    if vm.pendingOptions = true
        searchShade = g.CreateChild("Rectangle")
        searchShade.width = 1920 : searchShade.height = 1080
        searchShade.color = "0x0D242A88"
        searchPanel = g.CreateChild("Rectangle")
        searchPanel.translation = [500, 398] : searchPanel.width = 920 : searchPanel.height = 252
        searchPanel.color = "0x173F42FF"
        searchAccent = g.CreateChild("Rectangle")
        searchAccent.translation = [500, 398] : searchAccent.width = 8 : searchAccent.height = 252
        searchAccent.color = THEME_ACCENT()
        searchSpinner = g.CreateChild("BusySpinner")
        searchSpinner.translation = [918, 426]
        searchSpinner.uri = "theme:ActionHudSpinner"
        searchSpinner.spinInterval = 1.4
        searchSpinner.control = "start"
        searching = g.CreateChild("Label")
        searching.translation = [550, 548] : searching.width = 820 : searching.height = 54
        searching.text = "Estamos buscando en múltiples fuentes..."
        searching.font = ThemeFont(27, true) : searching.color = THEME_TEXT()
        searching.horizAlign = "center" : searching.vertAlign = "center"
    end if

    if vm.errorActive = true then RenderVodViewError(g, vm)
end sub

sub SetVodViewPoster(poster as Object, width as Integer, height as Integer, uri as String)
    poster.width = width
    poster.height = height
    poster.loadWidth = width
    poster.loadHeight = height
    poster.loadDisplayMode = "limitSize"
    poster.uri = uri
end sub

sub RenderVodViewTags(root as Object, tags as Object, x as Integer, y as Integer)
    if tags = invalid then return
    for each tag in tags
        bg = root.CreateChild("Rectangle")
        bg.translation = [x, y] : bg.width = tag.width : bg.height = 44
        bg.color = "0x0D242AEE"
        label = root.CreateChild("Label")
        label.translation = [x, y] : label.width = tag.width : label.height = 44
        label.text = tag.text : label.font = ThemeFont(21, true) : label.color = "0xE9E4D6FF"
        label.horizAlign = "center" : label.vertAlign = "center"
        x = x + tag.width + 12
    end for
end sub

sub RenderVodViewPlayable(g as Object, vm as Object)
    poster = g.CreateChild("Poster")
    poster.translation = [100, 112]
    SetVodViewPoster(poster, 420, 630, vm.posterUri)

    title = g.CreateChild("Label")
    title.translation = [570, 100] : title.width = 1190 : title.height = 112
    title.text = VodViewSafeStr(vm.title) : title.font = ThemeFont(60, true) : title.color = THEME_TEXT()
    title.ellipsisText = "..."

    meta = g.CreateChild("Label")
    meta.translation = [570, 220] : meta.width = 1190 : meta.height = 54
    meta.text = VodViewSafeStr(vm.metadata) : meta.font = ThemeFont(32, true) : meta.color = THEME_MUTED()

    synopsis = g.CreateChild("Label")
    synopsis.translation = [570, 296] : synopsis.width = 1190 : synopsis.height = 220
    synopsis.text = VodViewSafeStr(vm.synopsis)
    if synopsis.text = "" then synopsis.text = "Sinopsis no disponible."
    synopsis.font = ThemeFont(33, false) : synopsis.color = "0xF8F5EEFF"
    synopsis.wrap = true : synopsis.maxLines = 5
    RenderVodViewTags(g, vm.tags, 570, 540)

    if vm.mode = "movie" and vm.sources.Count() > 0
        sourceTitle = g.CreateChild("Label")
        sourceTitle.translation = [570, 610] : sourceTitle.width = 560 : sourceTitle.height = 48
        sourceTitle.text = "OPCIONES DE REPRODUCCIÓN"
        sourceTitle.font = ThemeFont(29, true) : sourceTitle.color = THEME_TEXT()
        sourceHint = g.CreateChild("Label")
        sourceHint.translation = [1160, 614] : sourceHint.width = 600 : sourceHint.height = 42
        sourceHint.text = Tern(vm.sources.Count() > 1, "↑ / ↓  ELEGIR  ·  "+vm.sources.Count().ToStr()+" OPCIONES", "1 FUENTE DISPONIBLE")
        sourceHint.font = ThemeFont(22, true) : sourceHint.color = THEME_MUTED()

        firstSource = 0
        if vm.sources.Count() > 3
            firstSource = vm.sourceIndex-1
            if firstSource < 0 then firstSource = 0
            if firstSource > vm.sources.Count()-3 then firstSource = vm.sources.Count()-3
        end if
        lastSource = firstSource+2
        if lastSource >= vm.sources.Count() then lastSource = vm.sources.Count()-1
        for sourceIndex = firstSource to lastSource
            cardX = 570+(sourceIndex-firstSource)*390
            selectedSource = (sourceIndex = vm.sourceIndex)
            sourceBg = g.CreateChild("Rectangle")
            sourceBg.translation = [cardX, 666] : sourceBg.width = 370 : sourceBg.height = 112
            sourceBg.color = vm.sources[sourceIndex].tint
            sourceAccent = g.CreateChild("Rectangle")
            sourceAccent.translation = [cardX, 666] : sourceAccent.width = 8 : sourceAccent.height = 112
            sourceAccent.color = vm.sources[sourceIndex].color
            sourceText = g.CreateChild("Label")
            sourceText.translation = [cardX+18, 672] : sourceText.width = 246 : sourceText.height = 48
            sourceText.text = "Opción "+(sourceIndex+1).ToStr()
            sourceText.font = ThemeFont(31, true) : sourceText.color = "0xFFFFFFFF"
            sourceText.vertAlign = "center"
            sourceCode = g.CreateChild("Label")
            sourceCode.translation = [cardX+270, 678] : sourceCode.width = 82 : sourceCode.height = 36
            sourceCode.text = vm.sources[sourceIndex].code
            sourceCode.font = ThemeFont(25, true) : sourceCode.color = vm.sources[sourceIndex].color
            sourceCode.horizAlign = "center" : sourceCode.vertAlign = "center"
            sourceState = g.CreateChild("Label")
            sourceState.translation = [cardX+18, 724] : sourceState.width = 334 : sourceState.height = 42
            sourceState.text = Tern(selectedSource, "SELECCIONADA", "PULSA ↑ / ↓ PARA ELEGIR")
            sourceState.font = ThemeFont(21, true) : sourceState.color = "0xF8F5EEFF"
            sourceState.vertAlign = "center"
        end for
    end if

    if vm.mode = "episode" and VodViewSafeStr(vm.episodeLine) <> ""
        info = g.CreateChild("Label")
        info.translation = [550, 650] : info.width = 1210 : info.height = 46
        info.text = vm.episodeLine : info.font = ThemeFont(27, true) : info.color = THEME_MUTED()
    end if

    playFocused = (vm.region = "play")
    playGroup = g.CreateChild("Group")
    playGroup.translation = [570, 824]
    playGroup.scaleRotateCenter = [250, 48]
    if playFocused then playGroup.scale = [1.06, 1.06]
    playBg = playGroup.CreateChild("Poster")
    playBg.width = 500 : playBg.height = 96
    playBg.loadDisplayMode = "scaleToFill"
    playBg.uri = Tern(playFocused, "pkg:/images/ui/praxi_pill_focus.png", "pkg:/images/ui/praxi_pill_idle.png")
    play = playGroup.CreateChild("Label")
    play.translation = [0, 0] : play.width = 500 : play.height = 96
    play.text = ">  REPRODUCIR" : play.font = ThemeFont(35, true) : play.color = "0xFFFFFFFF"
    play.horizAlign = "center" : play.vertAlign = "center"

    if vm.mode = "movie"
        audioHint = g.CreateChild("Label")
        audioHint.translation = [570, 782] : audioHint.width = 1190 : audioHint.height = 34
        audioHint.text = "↑ CAMBIAR AUDIO  ·  ↓ CAMBIAR SUBTÍTULOS"
        audioHint.font = ThemeFont(22, true) : audioHint.color = THEME_ACCENT()
    end if
    hint = g.CreateChild("Label")
    hint.translation = [570, 950] : hint.width = 1190 : hint.height = 42
    hint.text = Tern(vm.mode = "movie" and vm.sources.Count() > 1, "↑ / ↓  ELEGIR OPCIÓN     ·     OK  REPRODUCIR     ·     ATRÁS  VOLVER", "OK  REPRODUCIR     ·     ATRÁS  VOLVER")
    hint.font = ThemeFont(23, true) : hint.color = THEME_MUTED()
end sub

sub RenderVodViewSeries(g as Object, vm as Object)
    poster = g.CreateChild("Poster")
    poster.translation = [104, 92]
    SetVodViewPoster(poster, 300, 450, vm.posterUri)
    title = g.CreateChild("Label")
    title.translation = [440, 96] : title.width = 1310 : title.height = 78
    title.text = VodViewSafeStr(vm.title) : title.font = ThemeFont(44, true) : title.color = THEME_TEXT()
    meta = g.CreateChild("Label")
    meta.translation = [440, 176] : meta.width = 1310 : meta.height = 44
    meta.text = VodViewSafeStr(vm.metadata) : meta.font = ThemeFont(24, false) : meta.color = THEME_MUTED()
    synopsis = g.CreateChild("Label")
    synopsis.translation = [440, 228] : synopsis.width = 1310 : synopsis.height = 184
    synopsis.text = VodViewSafeStr(vm.synopsis)
    if synopsis.text = "" then synopsis.text = "Sinopsis no disponible."
    synopsis.font = ThemeFont(24, false) : synopsis.color = "0xF8F5EEFF"
    synopsis.wrap = true : synopsis.maxLines = 6
    RenderVodViewTags(g, vm.tags, 440, 420)

    if vm.sources.Count() > 1
        sourceLabel = g.CreateChild("Label")
        sourceLabel.translation = [104, 462] : sourceLabel.width = 1580 : sourceLabel.height = 30
        sourceLabel.text = "FUENTE: OPCIÓN "+(vm.sourceIndex+1).ToStr()+" DE "+vm.sources.Count().ToStr()+"  ·  ↑/↓ CAMBIAR  ·  OK CONTINUAR"
        sourceLabel.font = ThemeFont(19, true) : sourceLabel.color = Tern(vm.region = "sources", THEME_ACCENT(), THEME_MUTED())
        seriesProviderBadge = g.CreateChild("Label")
        seriesProviderBadge.translation = [1500, 462] : seriesProviderBadge.width = 150 : seriesProviderBadge.height = 30
        seriesProviderBadge.text = VodViewSafeStr(vm.seriesProviderCode)
        seriesProviderBadge.font = ThemeFont(22, true) : seriesProviderBadge.color = VodViewSafeStr(vm.seriesProviderColor)
    end if
    seasonsTitle = g.CreateChild("Label")
    seasonsTitle.translation = [104, 500] : seasonsTitle.width = 330 : seasonsTitle.height = 46
    seasonsTitle.text = "TEMPORADAS" : seasonsTitle.font = ThemeFont(24, true) : seasonsTitle.color = THEME_TEXT()
    episodesTitle = g.CreateChild("Label")
    episodesTitle.translation = [470, 500] : episodesTitle.width = 1240 : episodesTitle.height = 46
    episodesTitle.text = "EPISODIOS" : episodesTitle.font = ThemeFont(24, true) : episodesTitle.color = THEME_TEXT()

    if vm.loading = true
        loading = g.CreateChild("Label")
        loading.translation = [104, 590] : loading.width = 900 : loading.height = 48
        loading.text = "Cargando detalles…" : loading.font = ThemeFont(24, false) : loading.color = THEME_MUTED()
        return
    end if
    if vm.seasons.Count() = 0
        empty = g.CreateChild("Label")
        empty.translation = [104, 590] : empty.width = 1100 : empty.height = 48
        empty.text = "No hay episodios disponibles." : empty.font = ThemeFont(24, false) : empty.color = THEME_MUTED()
        return
    end if

    firstSeason = vm.seasonIndex - 3
    if firstSeason < 0 then firstSeason = 0
    lastSeason = firstSeason + 6
    if lastSeason >= vm.seasons.Count() then lastSeason = vm.seasons.Count() - 1
    for i = firstSeason to lastSeason
        row = g.CreateChild("Rectangle")
        row.translation = [104, 550 + (i - firstSeason) * 60] : row.width = 320 : row.height = 54
        focused = (vm.region = "seasons" and i = vm.seasonIndex)
        row.color = Tern(focused, THEME_ACCENT(), "0x3B2A27FF")
        label = g.CreateChild("Label")
        label.translation = [122, 550 + (i - firstSeason) * 60] : label.width = 282 : label.height = 54
        label.text = VodViewSafeStr(vm.seasons[i].name) : label.font = ThemeFont(23, focused) : label.color = "0xFFFFFFFF"
        label.vertAlign = "center" : label.ellipsisText = "..."
    end for

    eps = vm.seasons[vm.seasonIndex].episodes
    if eps.Count() = 0 then return
    firstEp = vm.episodeIndex - 3
    if firstEp < 0 then firstEp = 0
    lastEp = firstEp + 5
    if lastEp >= eps.Count() then lastEp = eps.Count() - 1
    for i = firstEp to lastEp
        ep = eps[i]
        y = 550 + (i - firstEp) * 76
        row = g.CreateChild("Rectangle")
        row.translation = [470, y] : row.width = 1240 : row.height = 68
        focused = (vm.region = "episodes" and i = vm.episodeIndex)
        row.color = Tern(focused, THEME_ACCENT(), "0x3B2A27FF")
        thumb = g.CreateChild("Poster")
        thumb.translation = [482, y + 8]
        SetVodViewPoster(thumb, 96, 52, ep.posterUri)
        label = g.CreateChild("Label")
        label.translation = [600, y] : label.width = 810 : label.height = 68
        label.text = VodViewSafeStr(ep.name) : label.font = ThemeFont(23, focused) : label.color = "0xFFFFFFFF"
        label.vertAlign = "center" : label.ellipsisText = "..."
        if VodViewSafeStr(ep.codec) <> ""
            tag = g.CreateChild("Label")
            tag.translation = [1430, y] : tag.width = 250 : tag.height = 62
            tag.text = ep.codec : tag.font = ThemeFont(17, true) : tag.color = "0xE9E4D6FF"
            tag.horizAlign = "right" : tag.vertAlign = "center"
        end if
    end for
end sub

sub RenderVodViewError(g as Object, vm as Object)
    bg = g.CreateChild("Rectangle")
    bg.width = 1920 : bg.height = 1080
    bg.color = "0x07111CFF"
    leftPanel = g.CreateChild("Rectangle")
    leftPanel.width = 610 : leftPanel.height = 1080
    leftPanel.color = "0x102433FF"
    topRule = g.CreateChild("Rectangle")
    topRule.translation = [700, 86] : topRule.width = 1110 : topRule.height = 3
    topRule.color = "0x36515EFF"
    brand = g.CreateChild("Label")
    brand.translation = [72, 72] : brand.width = 450 : brand.height = 48
    brand.text = "PRAXI  /  REPRODUCTOR"
    brand.font = ThemeFont(25, true) : brand.color = "0xB8D0D7FF"
    brand.vertAlign = "center"
    cloudArt = g.CreateChild("Poster")
    cloudArt.uri = "pkg:/images/ui/error_cloud.png"
    cloudArt.translation = [92, 196] : cloudArt.width = 430 : cloudArt.height = 350
    cloudArt.loadDisplayMode = "scaleToFit"
    leftEyebrow = g.CreateChild("Label")
    leftEyebrow.translation = [76, 690] : leftEyebrow.width = 470 : leftEyebrow.height = 42
    leftEyebrow.text = "ESTADO DE REPRODUCCIÓN"
    leftEyebrow.font = ThemeFont(23, true) : leftEyebrow.color = "0x9BB7C1FF"
    leftStatus = g.CreateChild("Label")
    leftStatus.translation = [72, 738] : leftStatus.width = 470 : leftStatus.height = 92
    leftStatus.text = "No disponible"
    leftStatus.font = ThemeFont(54, true) : leftStatus.color = "0xFFFFFFFF"
    leftStatus.vertAlign = "center"
    leftDivider = g.CreateChild("Rectangle")
    leftDivider.translation = [76, 874] : leftDivider.width = 450 : leftDivider.height = 2
    leftDivider.color = "0x45606CFF"
    codeLabel = g.CreateChild("Label")
    codeLabel.translation = [76, 904] : codeLabel.width = 450 : codeLabel.height = 44
    codeLabel.text = "CÓDIGO  " + VodViewSafeStr(vm.errorCode)
    codeLabel.font = ThemeFont(24, true) : codeLabel.color = "0xB8D0D7FF"
    codeLabel.vertAlign = "center"
    eyebrow = g.CreateChild("Label")
    eyebrow.translation = [700, 122] : eyebrow.width = 1100 : eyebrow.height = 42
    eyebrow.text = "NO SE PUDO COMPLETAR LA REPRODUCCIÓN"
    eyebrow.font = ThemeFont(25, true) : eyebrow.color = THEME_ACCENT()
    eyebrow.vertAlign = "center"
    title = g.CreateChild("Label")
    title.translation = [696, 192] : title.width = 1120 : title.height = 112
    title.text = "No se pudo reproducir"
    title.font = ThemeFont(68, true) : title.color = "0xFFFFFFFF"
    title.vertAlign = "center"
    message = g.CreateChild("Label")
    message.translation = [700, 326] : message.width = 1080 : message.height = 112
    message.text = VodViewSafeStr(vm.errorDescription)
    if message.text = "" then message.text = "Esta película no pudo iniciar."
    message.font = ThemeFont(36, false) : message.color = "0xD5E0E5FF"
    message.wrap = true : message.maxLines = 2
    separator = g.CreateChild("Rectangle")
    separator.translation = [700, 476] : separator.width = 1110 : separator.height = 2
    separator.color = "0x36515EFF"
    causeTitle = g.CreateChild("Label")
    causeTitle.translation = [700, 516] : causeTitle.width = 1060 : causeTitle.height = 40
    causeTitle.text = "QUÉ OCURRIÓ"
    causeTitle.font = ThemeFont(24, true) : causeTitle.color = THEME_ACCENT()
    causeTitle.vertAlign = "center"
    causeText = g.CreateChild("Label")
    causeText.translation = [700, 562] : causeText.width = 1080 : causeText.height = 84
    causeText.text = VodViewSafeStr(vm.errorCause)
    causeText.font = ThemeFont(31, false) : causeText.color = "0xF0F4F5FF"
    causeText.wrap = true : causeText.maxLines = 2
    actionTitle = g.CreateChild("Label")
    actionTitle.translation = [700, 666] : actionTitle.width = 1060 : actionTitle.height = 40
    actionTitle.text = "QUÉ PUEDES HACER"
    actionTitle.font = ThemeFont(24, true) : actionTitle.color = THEME_ACCENT()
    actionTitle.vertAlign = "center"
    actionText = g.CreateChild("Label")
    actionText.translation = [700, 712] : actionText.width = 1080 : actionText.height = 90
    actionText.text = VodViewSafeStr(vm.errorAction)
    actionText.font = ThemeFont(30, false) : actionText.color = "0xD5E0E5FF"
    actionText.wrap = true : actionText.maxLines = 2
    retryBg = g.CreateChild("Rectangle")
    retryBg.translation = [700, 858] : retryBg.width = 510 : retryBg.height = 86
    retryBg.color = Tern(vm.errorChoice = 0, THEME_ACCENT(), "0x203946FF")
    retry = g.CreateChild("Label")
    retry.translation = [700, 858] : retry.width = 510 : retry.height = 86
    retry.text = "REINTENTAR"
    retry.font = ThemeFont(30, true) : retry.color = "0xFFFFFFFF"
    retry.horizAlign = "center" : retry.vertAlign = "center"
    backBg = g.CreateChild("Rectangle")
    backBg.translation = [1230, 858] : backBg.width = 510 : backBg.height = 86
    backBg.color = Tern(vm.errorChoice = 1, THEME_ACCENT(), "0x203946FF")
    back = g.CreateChild("Label")
    back.translation = [1230, 858] : back.width = 510 : back.height = 86
    back.text = "VOLVER AL CATÁLOGO"
    back.font = ThemeFont(28, true) : back.color = "0xFFFFFFFF"
    back.horizAlign = "center" : back.vertAlign = "center"
    hint = g.CreateChild("Label")
    hint.translation = [700, 974] : hint.width = 1110 : hint.height = 42
    hint.text = "◀ / ▶ Cambiar opción     ·     OK Seleccionar     ·     Atrás Regresar"
    hint.font = ThemeFont(23, false) : hint.color = "0x9BB0B9FF"
    hint.horizAlign = "center" : hint.vertAlign = "center"
end sub
