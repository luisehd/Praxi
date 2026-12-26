' Módulo HomeScreen: VOD: catálogos, detalles, temporadas, episodios y reproducción.
' Comparte el contexto m del componente HomeScreen; no es un componente SceneGraph autónomo.

sub LoadVodPage(page as Integer)
    if m.NAV = invalid then return
    if m.navIdx < 0 then return
    if m.navIdx >= m.NAV.Count() then return
    nav = m.NAV[m.navIdx]
    if not HasCurrentCategory() then return
    cat = m.categories[m.catIdx]
    if cat <> invalid and cat.isLacartoons = true
        LoadLacartoonsCatalog(SafeStr(cat.lacCat), "")
        return
    end if
    if cat <> invalid and cat.isTmdbDiscover = true
        isSer = (nav.vodCol = 76178 or nav.id = "anime")
        if SafeStr(cat.forceKind) <> ""
            isSer = (SafeStr(cat.forceKind) = "series")
        end if
        gParam = SafeStr(cat.tmdbGenre)
        if isSer and SafeStr(cat.tvGenre) <> "" then gParam = SafeStr(cat.tvGenre)
        LoadTmdbDiscoverCatalog(SafeStr(cat.tmdbMode), isSer, page, gParam)
        return
    end if
    ' Esta categoría no tiene catálogo local: no hay páginas que cargar.
    m.vodLoadingMore = false
    if m.items.Count() = 0 then m.gridState = "empty" : RenderGrid()
end sub
sub MaybeLoadMoreVod()
    if m.NAV = invalid then return
    if m.navIdx < 0 then return
    if m.navIdx >= m.NAV.Count() then return
    if not IsVodSection(m.NAV[m.navIdx].id) then return
    if m.seriesMode then return   ' los episodios vienen todos de una (getItemData)
    if m.vodLoadingMore = true then return
    if m.items.Count() >= m.vodTotal then return
    if m.gridIdx >= m.items.Count() - (GRID_COLS() * 2)
        m.vodLoadingMore = true
        m.vodPage = m.vodPage + 1
        LoadVodPage(m.vodPage)
    end if
end sub

function IsSpanishAudioLabel(value as Dynamic) as Boolean
    label = LCase(SafeStr(value)).Replace("_", "-").Trim()
    if label = "es" or label = "spa" or label = "es-419" or label = "es-mx" or label = "es-es" then return true
    for each token in ["español", "espanol", "spanish", "latino", "castellano"]
        if Instr(1, label, token) > 0 then return true
    end for
    return false
end function
function PosterImageUrl(item as Dynamic, targetWidth as Integer) as String
    url = FirstImageUrl(item)
    prefix = "https://image.tmdb.org/t/p/w500/"
    if Left(url, Len(prefix)) = prefix
        if targetWidth <= 130 then return "https://image.tmdb.org/t/p/w185/" + Mid(url, Len(prefix)+1)
        if targetWidth <= 360 then return "https://image.tmdb.org/t/p/w342/" + Mid(url, Len(prefix)+1)
    end if
    return url
end function
sub SetRemotePoster(poster as Object, width as Integer, height as Integer, uri as String)
    poster.width = width
    poster.height = height
    poster.loadWidth = width
    poster.loadHeight = height
    poster.loadDisplayMode = "limitSize"
    poster.uri = uri
end sub

function FirstImageUrl(it as Object) as String
    if it = invalid then return ""
    for each field in ["showIconUrl", "posterUrl", "showPosterUrl", "poster", "image", "logo", "icon", "background"]
        u = SafeStr(it[field]).Trim()
        if Left(u, 2) = "//" then u = "https:" + u
        if u <> "" then return u
    end for
    if it.posterList <> invalid
        if it.posterList.Count() > 0
        icon = ""
        first = ""
        for each p in it.posterList
            u = SafeStr(p.fileUrl)
            if first = "" then first = u
            if p.fileType = "icon" then icon = u
        end for
        if icon <> "" then return icon
        return first
        end if
    end if
    return ""
end function
function IsLocked(it as Object) as Boolean
    if it.isLock = true then return true
    if SafeStr(it.restricted) = "1" then return true
    return false
end function
function ItemCode(it as Object) as String
    if it.channelCode <> invalid then return SafeStr(it.channelCode)
    if it.contentId <> invalid then return SafeStr(it.contentId)
    if it.id <> invalid then return SafeStr(it.id)
    return ""
end function
function VodContentVersion(it as Object) as String
    for each key in ["contentVersion", "mediaVersion", "assetVersion", "updateTime", "modifyTime", "version"]
        value = SafeStr(it[key])
        if value <> "" then return value
    end for
    return ""
end function
function VodCodecKey(it as Object) as String
    id = ItemCode(it)
    if id = "" then return ""
    return id + "|" + VodContentVersion(it)
end function
function VodCodecForItem(it as Object) as String
    fromApi = Hardware_CodecFromMetadata(it)
    if fromApi <> "" then return fromApi
    key = VodCodecKey(it)
    if key <> "" and m.vodCodecCache[key] <> invalid then return SafeStr(m.vodCodecCache[key])
    return ""
end function
sub OnDetectedVideoCodec(event as Object)
    codec = Hardware_CodecLabel(event.GetData())
    if codec = "" or m.activeVodCodecKey = "" then return
    m.vodCodecCache[m.activeVodCodecKey] = codec
end sub
sub OnDetectedAudioFormat(event as Object)
    audio = SafeStr(event.GetData())
    if audio = "" or m.activeVodCodecKey = "" then return
    m.vodAudioCache[m.activeVodCodecKey] = audio
end sub
function VodAudioForItem(it as Object, data as Dynamic) as String
    fromApi = VodTextValue(data, it, ["audioCodec", "audioFormat", "audio_codec", "soundFormat"])
    if fromApi <> "" then return fromApi
    key = VodCodecKey(it)
    if key <> "" and m.vodAudioCache[key] <> invalid then return SafeStr(m.vodAudioCache[key])
    return ""
end function
function VodRawValue(primary as Dynamic, secondary as Dynamic, keys as Object) as Dynamic
    for each source in [primary, secondary]
        if source <> invalid
            for each key in keys
                value = source[key]
                if value <> invalid
                    if GetInterface(value, "ifArray") <> invalid then return value
                    if SafeStr(value) <> "" then return value
                end if
            end for
        end if
    end for
    return invalid
end function
function VodTextValue(primary as Dynamic, secondary as Dynamic, keys as Object) as String
    value = VodRawValue(primary, secondary, keys)
    if value = invalid then return ""
    if GetInterface(value, "ifArray") <> invalid
        out = ""
        for each part in value
            text = SafeStr(part)
            if text <> ""
                if out <> "" then out = out + " · "
                out = out + text
            end if
        end for
        return out
    end if
    return SafeStr(value)
end function
function VodSynopsis(item as Object, data as Dynamic) as String
    return VodTextValue(data, item, ["synopsis", "summary", "description", "introduce", "introduction", "plot", "programDesc"])
end function
function VodSecondaryLine(item as Object, data as Dynamic) as String
    out = ""
    year = VodTextValue(data, item, ["releaseYear", "year", "premiereYear", "publishYear"])
    genre = VodTextValue(data, item, ["genres", "genre", "genreName", "categoryName"])
    duration = VodTextValue(data, item, ["duration", "timeLen", "totalTime", "playTime", "length"])
    for each value in [year, genre, duration]
        if value <> ""
            if out <> "" then out = out + "  ·  "
            out = out + value
        end if
    end for
    return out
end function
function AddVodTag(root as Object, text as String, x as Integer, y as Integer) as Integer
    if text = "" then return x
    width = TextW(text, 21) + 38
    if width < 104 then width = 104
    bg = root.CreateChild("Rectangle")
    bg.translation = [x, y] : bg.width = width : bg.height = 44 : bg.color = "0x0D242AEE"
    label = root.CreateChild("Label")
    label.translation = [x, y] : label.width = width : label.height = 44
    label.text = text : label.font = ThemeFont(21, true) : label.color = "0xE9E4D6FF"
    label.horizAlign = "center" : label.vertAlign = "center"
    return x + width + 12
end function
sub AddVodTechnicalTags(root as Object, item as Object, data as Dynamic, x as Integer, y as Integer)
    codec = Hardware_CodecFromMetadata(data)
    if codec = "" then codec = VodCodecForItem(item)
    resolution = VodTextValue(data, item, ["resolution", "videoResolution", "definition", "quality"])
    audio = VodAudioForItem(item, data)
    audioLanguage = VodTextValue(data, item, ["audioLanguage", "audioLanguages", "audio_language", "audio_languages", "dubbedLanguage", "dubbed_language"])
    duration = VodTextValue(data, item, ["duration", "timeLen", "totalTime", "playTime", "length"])
    x = AddVodTag(root, codec, x, y)
    x = AddVodTag(root, resolution, x, y)
    if audioLanguage <> "" then x = AddVodTag(root, "AUDIO: " + audioLanguage, x, y)
    x = AddVodTag(root, audio, x, y)
    x = AddVodTag(root, duration, x, y)
end sub
function EpisodeSeasonKey(ep as Object) as String
    return VodTextValue(ep, invalid, ["seasonNumber", "season", "seasonNum", "seasonNo", "seriesNo"])
end function
function EpisodeNumberText(ep as Object) as String
    return VodTextValue(ep, invalid, ["episodeNumber", "episode", "episodeNum", "episodeNo", "seriesEpisode"])
end function
sub OpenVodDetail(item as Object)
    m.vodDetailSources = []
    m.vodDetailSourceIdx = 0
    preferredProvider = SafeStr(item.provider)
    if item.sourceOptions <> invalid and item.sourceOptions.Count() > 0
        for each sourceOption in item.sourceOptions
            m.vodDetailSources.Push(ConvertHdOnlineItem(sourceOption))
            if preferredProvider <> "" and SafeStr(sourceOption.provider) = preferredProvider
                m.vodDetailSourceIdx = m.vodDetailSources.Count()-1
            end if
        end for
    end if
    ' Incluso cuando el catálogo entrega una sola fuente sin sourceOptions,
    ' conservarla para mostrar la tarjeta OPCIÓN 1 en la ficha.
    if m.vodDetailSources.Count() = 0
        if item._isHdOnline = true and item._hdRawItem <> invalid
            m.vodDetailSources.Push(ConvertHdOnlineItem(item._hdRawItem))
        else
            m.vodDetailSources.Push(item)
        end if
    end if
    SortVodDetailSources()
    if m.vodDetailSources.Count() > 0 then item = m.vodDetailSources[m.vodDetailSourceIdx]
    m.vodDetailItem = item
    m.vodDetailData = invalid
    m.vodDetailSeries = invalid
    m.vodDetailSeriesData = invalid
    m.vodDetailEpisodes = []
    m.vodDetailSeasons = []
    m.vodDetailSeasonIdx = 0
    m.vodDetailEpisodeIdx = 0
    m.vodDetailMode = Tern(IsSeries(item), "series", "movie")
    if m.vodDetailMode = "series" then m.vodDetailSeries = item
    m.vodDetailRegion = Tern(m.vodDetailMode = "series", "seasons", "play")
    if m.vodDetailMode = "series" and m.vodDetailSources.Count() > 1 then m.vodDetailRegion = "sources"
    m.vodDetailLoading = true
    m.content.visible = false

    m.vodDetailOverlay.visible = true
    RenderVodDetail()
    if m.detailTask <> invalid then m.detailTask.control = "STOP"
    m.detailTask = invalid
    if item._isLacartoons = true
        m.vodDetailData = item
        lacTask = CreateObject("roSGNode", "LacartoonsTask")
        if lacTask <> invalid
            lacTask.operation = "episodes"
            lacTask.serieId = SafeStr(item.lacSerieId)
            lacTask.tmdbId = SafeStr(item.tmdbId)
            lacTask.jkSlug = SafeStr(item.jkSlug)
            lacTask.serieTitle = SafeStr(item.cleanTitle)
            lacTask.originalTitle = SafeStr(item.originalTitle)
            m.detailTask = lacTask
            m.detailTask.ObserveField("result", "OnLacartoonsEpisodesResp")
            m.detailTask.control = "RUN"
            return
        end if
    end if
    if item._isHdStatic = true
        m.vodDetailData = item
        if m.vodDetailMode = "series" and item.seasons <> invalid
            m.vodDetailSeriesData = item
            m.vodDetailSeasons = item.seasons
        end if
        m.vodDetailLoading = false
        RenderVodDetail()
        return
    end if
    if item._isHdOnline = true and SafeStr(item.kind) = "movie" and m.vodDetailSwitching <> true
        StartHdMovieOptionSearch(item)
    end if
    if item._isHdOnline = true
        m.vodDetailData = item
        hdTask = CreateObject("roSGNode", "HdCatalogTask")
        if hdTask <> invalid
            hdTask.operation = "tmdb_meta"
            hdTask.kind = SafeStr(item.kind)
            hdTask.provider = SafeStr(item.provider)
            hdTask.item = item._hdRawItem
            m.detailTask = hdTask
            m.detailTask.ObserveField("result", "OnHdDetailResp")
            m.detailTask.control = "RUN"
            return
        end if
    end if
    ' Sin fuente local para este título: se cierra la ficha y se informa al usuario.
    m.vodDetailLoading = false
    CloseVodDetail()
    ShowUiNotice("Este título no está disponible.")
end sub
sub SelectVodDetailSource(index as Integer)
    if m.vodDetailSources = invalid or m.vodDetailSources.Count() < 2 then return
    if index < 0 then index = m.vodDetailSources.Count()-1
    if index >= m.vodDetailSources.Count() then index = 0

    ' Cambiar de proveedor no debe reconstruir la ficha ni perder las opciones.
    selected = m.vodDetailSources[index]
    m.vodDetailSourceIdx = index
    m.vodDetailItem = selected
    m.vodDetailData = invalid
    m.vodDetailLoading = true
    if m.vodDetailMode = "series"
        m.vodDetailSeries = selected
        m.vodDetailSeriesData = invalid
        m.vodDetailSeasons = []
        m.vodDetailEpisodes = []
        m.vodDetailRegion = "sources"
    end if

    if m.detailTask <> invalid then m.detailTask.control = "STOP"
    m.detailTask = invalid
    hdTask = CreateObject("roSGNode", "HdCatalogTask")
    if hdTask = invalid
        m.vodDetailLoading = false
        RenderVodDetail()
        return
    end if
    hdTask.operation = "tmdb_meta"
    hdTask.kind = SafeStr(selected.kind)
    hdTask.provider = SafeStr(selected.provider)
    hdTask.item = selected._hdRawItem
    m.detailTask = hdTask
    m.detailTask.ObserveField("result", "OnHdDetailResp")
    m.detailTask.control = "RUN"
    RenderVodDetail()
end sub

sub CloseVodDetail()
    if m.detailTask <> invalid then m.detailTask.control = "STOP"
    m.detailTask = invalid
    StopHdOptionTasks()
    m.hdOptionKey = ""
    m.vodDetailMode = ""
    m.vodDetailSources = []
    m.vodDetailSourceIdx = 0
    m.vodDetailOverlay.visible = false
    m.vodDetailOverlay.RemoveChildren(m.vodDetailOverlay.GetChildren(-1, 0))
    m.seriesMode = false
    m.seriesContentId = ""
    m.content.visible = true
    if m.searchReturnToScreen and m.searchScreen <> invalid
        m.searchReturnToScreen = false
        m.searchScreen.CallFunc("Resume")
        PraxiMemLog("Búsqueda: retorno desde detalle")
    else
        m.top.SetFocus(true)
    end if
end sub
sub RenderVodDetail()
    g = m.vodDetailOverlay
    g.RemoveChildren(g.GetChildren(-1, 0))
    if m.vodDetailMode = "" and not m.vodErrorActive then g.visible = false : return
    g.visible = true
    if m.vodDetailMode = "movie" and m.vodDetailItem <> invalid
        FxRenderMovieBackdrop(g)
    else
        bg = g.CreateChild("Rectangle")
        bg.width = 1920 : bg.height = 1080 : bg.color = "0x0D242AFF"
        card = g.CreateChild("Rectangle")
        card.translation = [64, 54] : card.width = 1792 : card.height = 972 : card.color = "0x0D242AFF"
    end if
    if m.vodDetailMode = "series"
        RenderVodSeriesDetail(g)
    else if m.vodDetailMode <> ""
        RenderVodPlayableDetail(g)
    end if
    ' Popup superpuesto: spinner animado y mensaje mientras queden proveedores pendientes.
    if m.vodDetailMode = "movie" and m.hdOptionTasks <> invalid and m.hdOptionTasks.Count() > 0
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
    if m.vodErrorActive then RenderVodErrorPanel(g)
end sub
sub RenderVodErrorPanel(g as Object)
    help = Help_Get(m.vodErrorCode)

    ' Pantalla editorial de error: composición asimétrica, sin imágenes heredadas.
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

    ' Ilustración de falta de conexión con el servidor: nube blanca con ojos en X.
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
    codeLabel.text = "CÓDIGO  " + SafeStr(help.code)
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
    message.text = SafeStr(help.description)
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
    causeText.text = SafeStr(help.cause)
    causeText.font = ThemeFont(31, false) : causeText.color = "0xF0F4F5FF"
    causeText.wrap = true : causeText.maxLines = 2

    actionTitle = g.CreateChild("Label")
    actionTitle.translation = [700, 666] : actionTitle.width = 1060 : actionTitle.height = 40
    actionTitle.text = "QUÉ PUEDES HACER"
    actionTitle.font = ThemeFont(24, true) : actionTitle.color = THEME_ACCENT()
    actionTitle.vertAlign = "center"

    actionText = g.CreateChild("Label")
    actionText.translation = [700, 712] : actionText.width = 1080 : actionText.height = 90
    actionText.text = SafeStr(help.action)
    actionText.font = ThemeFont(30, false) : actionText.color = "0xD5E0E5FF"
    actionText.wrap = true : actionText.maxLines = 2

    retryBg = g.CreateChild("Rectangle")
    retryBg.translation = [700, 858] : retryBg.width = 510 : retryBg.height = 86
    retryBg.color = Tern(m.vodErrorChoice = 0, THEME_ACCENT(), "0x203946FF")
    retry = g.CreateChild("Label")
    retry.translation = [700, 858] : retry.width = 510 : retry.height = 86
    retry.text = "REINTENTAR"
    retry.font = ThemeFont(30, true) : retry.color = "0xFFFFFFFF"
    retry.horizAlign = "center" : retry.vertAlign = "center"

    backBg = g.CreateChild("Rectangle")
    backBg.translation = [1230, 858] : backBg.width = 510 : backBg.height = 86
    backBg.color = Tern(m.vodErrorChoice = 1, THEME_ACCENT(), "0x203946FF")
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
sub RenderVodPlayableDetail(g as Object)
    item = m.vodDetailItem
    data = m.vodDetailData
    poster = g.CreateChild("Poster")
    poster.translation = [100, 112]
    SetRemotePoster(poster, 420, 630, PosterImageUrl(item, 420))
    title = g.CreateChild("Label")
    title.translation = [570, 100] : title.width = 1190 : title.height = 112
    title.text = SafeStr(item.name) : title.font = ThemeFont(60, true) : title.color = THEME_TEXT()
    title.ellipsisText = "..."
    meta = g.CreateChild("Label")
    meta.translation = [570, 220] : meta.width = 1190 : meta.height = 54
    meta.text = VodSecondaryLine(item, data) : meta.font = ThemeFont(32, true) : meta.color = THEME_MUTED()
    synopsis = g.CreateChild("Label")
    synopsis.translation = [570, 296] : synopsis.width = 1190 : synopsis.height = 220
    synopsis.text = VodSynopsis(item, data)
    if synopsis.text = "" then synopsis.text = "Sinopsis no disponible."
    synopsis.font = ThemeFont(33, false) : synopsis.color = "0xF8F5EEFF"
    synopsis.wrap = true : synopsis.maxLines = 5
    AddVodTechnicalTags(g, item, data, 570, 540)
    if m.vodDetailMode = "movie" and m.vodDetailSources.Count() > 0
        sourceTitle = g.CreateChild("Label")
        sourceTitle.translation = [570, 610] : sourceTitle.width = 560 : sourceTitle.height = 48
        sourceTitle.text = "OPCIONES DE REPRODUCCIÓN"
        sourceTitle.font = ThemeFont(29, true) : sourceTitle.color = THEME_TEXT()
        sourceHint = g.CreateChild("Label")
        sourceHint.translation = [1160, 614] : sourceHint.width = 600 : sourceHint.height = 42
        sourceHint.text = Tern(m.vodDetailSources.Count() > 1, "↑ / ↓  ELEGIR  ·  "+m.vodDetailSources.Count().ToStr()+" OPCIONES", "1 FUENTE DISPONIBLE")
        sourceHint.font = ThemeFont(22, true) : sourceHint.color = THEME_MUTED()
        firstSource = 0
        if m.vodDetailSources.Count() > 3
            firstSource = m.vodDetailSourceIdx-1
            if firstSource < 0 then firstSource = 0
            if firstSource > m.vodDetailSources.Count()-3 then firstSource = m.vodDetailSources.Count()-3
        end if
        lastSource = firstSource+2
        if lastSource >= m.vodDetailSources.Count() then lastSource = m.vodDetailSources.Count()-1
        for sourceIndex = firstSource to lastSource
            cardX = 570+(sourceIndex-firstSource)*390
            selectedSource = (sourceIndex = m.vodDetailSourceIdx)
            sourceBg = g.CreateChild("Rectangle")
            sourceBg.translation = [cardX, 666] : sourceBg.width = 370 : sourceBg.height = 112
            badge = PraxiProviderBadge(SafeStr(m.vodDetailSources[sourceIndex].provider))
            sourceBg.color = badge.tint
            sourceAccent = g.CreateChild("Rectangle")
            sourceAccent.translation = [cardX, 666] : sourceAccent.width = 8 : sourceAccent.height = 112
            sourceAccent.color = badge.color
            sourceText = g.CreateChild("Label")
            sourceText.translation = [cardX+18, 672] : sourceText.width = 246 : sourceText.height = 48
            sourceText.text = "Opción "+(sourceIndex+1).ToStr()
            sourceText.font = ThemeFont(31, true) : sourceText.color = "0xFFFFFFFF"
            sourceText.vertAlign = "center"
            sourceCode = g.CreateChild("Label")
            sourceCode.translation = [cardX+270, 678] : sourceCode.width = 82 : sourceCode.height = 36
            sourceCode.text = badge.code : sourceCode.font = ThemeFont(25, true) : sourceCode.color = badge.color
            sourceCode.horizAlign = "center" : sourceCode.vertAlign = "center"
            sourceState = g.CreateChild("Label")
            sourceState.translation = [cardX+18, 724] : sourceState.width = 334 : sourceState.height = 42
            sourceState.text = Tern(selectedSource, "SELECCIONADA", "PULSA ↑ / ↓ PARA ELEGIR")
            sourceState.font = ThemeFont(21, true) : sourceState.color = "0xF8F5EEFF"
            sourceState.vertAlign = "center"
        end for
    end if
    if m.vodDetailMode = "episode"
        ep = EpisodeNumberText(item) : season = EpisodeSeasonKey(item)
        episodeLine = ""
        if season <> "" then episodeLine = "Temporada " + season
        if ep <> ""
            if episodeLine <> "" then episodeLine = episodeLine + "  ·  "
            episodeLine = episodeLine + "Episodio " + ep
        end if
        info = g.CreateChild("Label")
        info.translation = [550, 650] : info.width = 1210 : info.height = 46
        info.text = episodeLine : info.font = ThemeFont(27, true) : info.color = THEME_MUTED()
    end if
    playFocused = (m.vodDetailRegion = "play")
    playGroup = g.CreateChild("Group")
    playGroup.translation = [570, 824]
    playGroup.scaleRotateCenter = [250, 48]
    if playFocused
        playGroup.scale = [FxFocusScale(), FxFocusScale()]
    end if
    playBg = playGroup.CreateChild("Poster")
    playBg.width = 500 : playBg.height = 96
    playBg.loadDisplayMode = "scaleToFill"
    playBg.uri = Tern(playFocused, "pkg:/images/ui/praxi_pill_focus.png", "pkg:/images/ui/praxi_pill_idle.png")
    play = playGroup.CreateChild("Label")
    play.translation = [0, 0] : play.width = 500 : play.height = 96
    play.text = ">  REPRODUCIR" : play.font = ThemeFont(35, true) : play.color = "0xFFFFFFFF"
    play.horizAlign = "center" : play.vertAlign = "center"
    if m.vodDetailMode = "movie"
        audioHint = g.CreateChild("Label")
        audioHint.translation = [570, 782] : audioHint.width = 1190 : audioHint.height = 34
        audioHint.text = "↑ CAMBIAR AUDIO  ·  ↓ CAMBIAR SUBTÍTULOS"
        audioHint.font = ThemeFont(22, true) : audioHint.color = THEME_ACCENT()
    end if
    hint = g.CreateChild("Label")
    hint.translation = [570, 950] : hint.width = 1190 : hint.height = 42
    hint.text = Tern(m.vodDetailMode = "movie" and m.vodDetailSources.Count() > 1, "↑ / ↓  ELEGIR OPCIÓN     ·     OK  REPRODUCIR     ·     ATRÁS  VOLVER", "OK  REPRODUCIR     ·     ATRÁS  VOLVER")
    hint.font = ThemeFont(23, true) : hint.color = THEME_MUTED()
end sub
sub RenderVodSeriesDetail(g as Object)
    item = m.vodDetailSeries
    data = m.vodDetailData
    poster = g.CreateChild("Poster")
    poster.translation = [104, 92]
    SetRemotePoster(poster, 300, 450, PosterImageUrl(item, 300))
    title = g.CreateChild("Label")
    title.translation = [440, 96] : title.width = 1310 : title.height = 78
    title.text = SafeStr(item.name) : title.font = ThemeFont(44, true) : title.color = THEME_TEXT()
    meta = g.CreateChild("Label")
    meta.translation = [440, 176] : meta.width = 1310 : meta.height = 44
    meta.text = VodSecondaryLine(item, data) : meta.font = ThemeFont(24, false) : meta.color = THEME_MUTED()
    synopsis = g.CreateChild("Label")
    synopsis.translation = [440, 228] : synopsis.width = 1310 : synopsis.height = 184
    synopsis.text = VodSynopsis(item, data)
    if synopsis.text = "" then synopsis.text = "Sinopsis no disponible."
    synopsis.font = ThemeFont(24, false) : synopsis.color = "0xF8F5EEFF"
    synopsis.wrap = true : synopsis.maxLines = 6
    AddVodTechnicalTags(g, item, data, 440, 420)
    if m.vodDetailSources.Count() > 1
        sourceLabel = g.CreateChild("Label")
        sourceLabel.translation = [104, 462] : sourceLabel.width = 1580 : sourceLabel.height = 30
        sourceLabel.text = "FUENTE: OPCIÓN "+(m.vodDetailSourceIdx+1).ToStr()+" DE "+m.vodDetailSources.Count().ToStr()+"  ·  ↑/↓ CAMBIAR  ·  OK CONTINUAR"
        sourceLabel.font = ThemeFont(19, true) : sourceLabel.color = Tern(m.vodDetailRegion = "sources", THEME_ACCENT(), THEME_MUTED())
        seriesProviderBadge = g.CreateChild("Label")
        seriesProviderBadge.translation = [1500, 462] : seriesProviderBadge.width = 150 : seriesProviderBadge.height = 30
        seriesProviderBadge.text = PraxiProviderCode(SafeStr(m.vodDetailSeries.provider))
        seriesProviderBadge.font = ThemeFont(22, true) : seriesProviderBadge.color = PraxiProviderColor(SafeStr(m.vodDetailSeries.provider))
    end if
    seasonsTitle = g.CreateChild("Label")
    seasonsTitle.translation = [104, 500] : seasonsTitle.width = 330 : seasonsTitle.height = 46
    seasonsTitle.text = "TEMPORADAS" : seasonsTitle.font = ThemeFont(24, true) : seasonsTitle.color = THEME_TEXT()
    episodesTitle = g.CreateChild("Label")
    episodesTitle.translation = [470, 500] : episodesTitle.width = 1240 : episodesTitle.height = 46
    episodesTitle.text = "EPISODIOS" : episodesTitle.font = ThemeFont(24, true) : episodesTitle.color = THEME_TEXT()
    if m.vodDetailLoading
        loading = g.CreateChild("Label")
        loading.translation = [104, 590] : loading.width = 900 : loading.height = 48
        loading.text = "Cargando detalles…" : loading.font = ThemeFont(24, false) : loading.color = THEME_MUTED()
        return
    end if
    if m.vodDetailSeasons.Count() = 0
        empty = g.CreateChild("Label")
        empty.translation = [104, 590] : empty.width = 1100 : empty.height = 48
        empty.text = "No hay episodios disponibles." : empty.font = ThemeFont(24, false) : empty.color = THEME_MUTED()
        return
    end if
    firstSeason = m.vodDetailSeasonIdx - 3
    if firstSeason < 0 then firstSeason = 0
    lastSeason = firstSeason + 6
    if lastSeason >= m.vodDetailSeasons.Count() then lastSeason = m.vodDetailSeasons.Count() - 1
    for i = firstSeason to lastSeason
        row = g.CreateChild("Rectangle")
        row.translation = [104, 550 + (i - firstSeason) * 60] : row.width = 320 : row.height = 54
        focused = (m.vodDetailRegion = "seasons" and i = m.vodDetailSeasonIdx)
        row.color = Tern(focused, THEME_ACCENT(), Tern(i = m.vodDetailSeasonIdx, "0x3B2A27FF", "0x3B2A27FF"))
        label = g.CreateChild("Label")
        label.translation = [122, 550 + (i - firstSeason) * 60] : label.width = 282 : label.height = 54
        label.text = SafeStr(m.vodDetailSeasons[i].name) : label.font = ThemeFont(23, focused) : label.color = "0xFFFFFFFF"
        label.vertAlign = "center" : label.ellipsisText = "..."
    end for
    eps = m.vodDetailSeasons[m.vodDetailSeasonIdx].episodes
    if m.vodDetailEpisodeIdx >= eps.Count() then m.vodDetailEpisodeIdx = 0
    firstEp = m.vodDetailEpisodeIdx - 3
    if firstEp < 0 then firstEp = 0
    lastEp = firstEp + 5
    if lastEp >= eps.Count() then lastEp = eps.Count() - 1
    for i = firstEp to lastEp
        ep = eps[i]
        y = 550 + (i - firstEp) * 76
        row = g.CreateChild("Rectangle")
        row.translation = [470, y] : row.width = 1240 : row.height = 68
        focused = (m.vodDetailRegion = "episodes" and i = m.vodDetailEpisodeIdx)
        row.color = Tern(focused, THEME_ACCENT(), "0x3B2A27FF")
        thumb = g.CreateChild("Poster")
        thumb.translation = [482, y + 8]
        SetRemotePoster(thumb, 96, 52, PosterImageUrl(ep, 96))
        epNo = EpisodeNumberText(ep)
        epName = SafeStr(ep.name)
        if epNo <> "" then epName = "E" + epNo + "  ·  " + epName
        label = g.CreateChild("Label")
        label.translation = [600, y] : label.width = 810 : label.height = 68
        label.text = epName : label.font = ThemeFont(23, focused) : label.color = "0xFFFFFFFF"
        label.vertAlign = "center" : label.ellipsisText = "..."
        codec = VodCodecForItem(ep)
        if codec <> ""
            tag = g.CreateChild("Label")
            tag.translation = [1430, y] : tag.width = 250 : tag.height = 62
            tag.text = codec : tag.font = ThemeFont(17, true) : tag.color = "0xE9E4D6FF"
            tag.horizAlign = "right" : tag.vertAlign = "center"
        end if
    end for
end sub
sub OpenVodEpisodeDetail(ep as Object)
    m.vodDetailSeriesData = m.vodDetailData
    m.vodDetailItem = ep
    m.vodDetailData = ep
    m.vodDetailMode = "episode"
    m.vodDetailRegion = "play"
    RenderVodDetail()
end sub
sub ReturnToVodSeriesDetail()
    m.vodDetailMode = "series"
    m.vodDetailItem = m.vodDetailSeries
    m.vodDetailData = m.vodDetailSeriesData
    m.vodDetailRegion = "episodes"
    RenderVodDetail()
end sub
sub StartVodDetailPlayback()
    it = m.vodDetailItem
    seriesPlayback = (m.vodDetailMode = "episode")
    seriesId = ""
    if seriesPlayback and m.vodDetailSeries <> invalid then seriesId = SafeStr(m.vodDetailSeries.contentId)
    m.vodDetailOverlay.visible = false
    StartVodPlayback(it, seriesPlayback, seriesId)
end sub
sub PlayVodDetail()
    StartVodDetailPlayback()
end sub
function HandleVodDetailKey(key as String) as Boolean
    if m.vodErrorActive then return HandleVodErrorKey(key)
    if m.vodDetailMode = "movie" or m.vodDetailMode = "episode"
        if m.vodDetailMode = "movie" and m.vodDetailSources.Count() > 1 and key = "up"
            SelectVodDetailSource(m.vodDetailSourceIdx-1)
        else if m.vodDetailMode = "movie" and m.vodDetailSources.Count() > 1 and key = "down"
            SelectVodDetailSource(m.vodDetailSourceIdx+1)
        else if key = "OK" or key = "play"
            PlayVodDetail()
        else if key = "back"
            if m.vodDetailMode = "episode" then ReturnToVodSeriesDetail() else CloseVodDetail()
        end if
        return true
    end if
    if m.vodDetailMode <> "series" then return false
    if m.vodDetailRegion = "sources"
        if key = "back"
            CloseVodDetail()
        else if key = "up"
            SelectVodDetailSource(m.vodDetailSourceIdx-1)
        else if key = "down"
            SelectVodDetailSource(m.vodDetailSourceIdx+1)
        else if key = "right" or key = "OK"
            m.vodDetailRegion = "seasons"
            RenderVodDetail()
        end if
        return true
    end if
    if key = "back"
        CloseVodDetail()
        return true
    end if
    if m.vodDetailSeasons.Count() = 0 then return true
    if key = "left"
        m.vodDetailRegion = "seasons"
    else if key = "right"
        m.vodDetailRegion = "episodes"
    else if key = "up"
        if m.vodDetailRegion = "seasons" and m.vodDetailSeasonIdx > 0
            m.vodDetailSeasonIdx = m.vodDetailSeasonIdx - 1 : m.vodDetailEpisodeIdx = 0
        else if m.vodDetailRegion = "episodes" and m.vodDetailEpisodeIdx > 0
            m.vodDetailEpisodeIdx = m.vodDetailEpisodeIdx - 1
        end if
    else if key = "down"
        if m.vodDetailRegion = "seasons" and m.vodDetailSeasonIdx < m.vodDetailSeasons.Count() - 1
            m.vodDetailSeasonIdx = m.vodDetailSeasonIdx + 1 : m.vodDetailEpisodeIdx = 0
        else if m.vodDetailRegion = "episodes"
            eps = m.vodDetailSeasons[m.vodDetailSeasonIdx].episodes
            if m.vodDetailEpisodeIdx < eps.Count() - 1 then m.vodDetailEpisodeIdx = m.vodDetailEpisodeIdx + 1
        end if
    else if key = "OK"
        if m.vodDetailRegion = "seasons"
            m.vodDetailRegion = "episodes"
            m.vodDetailEpisodeIdx = 0
        else
            eps = m.vodDetailSeasons[m.vodDetailSeasonIdx].episodes
            if m.vodDetailEpisodeIdx >= 0 and m.vodDetailEpisodeIdx < eps.Count()
                OpenVodEpisodeDetail(eps[m.vodDetailEpisodeIdx])
                return true
            end if
        end if
    end if
    RenderVodDetail()
    return true
end function
function HandleVodErrorKey(key as String) as Boolean
    if key = "left" or key = "right" or key = "up" or key = "down"
        m.vodErrorChoice = 1 - m.vodErrorChoice
        RenderVodDetail()
    else if key = "OK" or key = "play"
        if m.vodErrorChoice = 0 and m.lastVodPlaybackItem <> invalid
            m.vodErrorActive = false
            StartVodPlayback(m.lastVodPlaybackItem, m.lastVodPlaybackSeriesMode, m.lastVodPlaybackSeriesId)
        else
            m.vodErrorActive = false
            if m.vodDetailMode <> ""
                CloseVodDetail()
            else
                m.vodDetailOverlay.visible = false
                m.vodDetailOverlay.RemoveChildren(m.vodDetailOverlay.GetChildren(-1, 0))
                m.content.visible = true

                RenderGrid()
            end if
        end if
    else if key = "back"
        m.vodErrorActive = false
        if m.vodDetailMode <> ""
            RenderVodDetail()
        else
            m.vodDetailOverlay.visible = false
            m.vodDetailOverlay.RemoveChildren(m.vodDetailOverlay.GetChildren(-1, 0))
            m.content.visible = true

            RenderGrid()
        end if
        m.top.SetFocus(true)
    end if
    return true
end function
function IsSeries(it as Object) as Boolean
    return LCase(SafeStr(it.programType)) = "teleplay" or LCase(SafeStr(it.kind)) = "series" or it._isLacartoons = true
end function
sub ExitSeries()
    m.seriesMode      = false
    m.seriesContentId = ""
    if m.savedGrid <> invalid
        m.items     = m.savedGrid.items
        m.gridIdx   = m.savedGrid.gridIdx
        m.rowOffset = m.savedGrid.rowOffset
        m.sectionTitle.text = m.savedGrid.title
        m.savedGrid = invalid
    end if
    m.gridState = Tern(m.items.Count() > 0, "ready", "empty")
    RenderHeader() : RenderGrid()
end sub

sub StartVodPlayback(it as Object, seriesMode as Boolean, seriesId as String)
    wasPlayerVisible = (m.player <> invalid and m.player.visible = true)
    if m.hdResolveTask <> invalid then m.hdResolveTask.control = "STOP"
    if m.lacResolveTask <> invalid then m.lacResolveTask.control = "STOP"
    m.player.vodHandoff = true
    m.player.control = "stop"
    m.player.streamFormat = ""
    m.player.statusMessage = "Tú solo disfruta. Nosotros nos encargamos de todo."
    m.lastVodPlaybackItem = it
    m.player.vodProviderId = SafeStr(it.provider)
    m.player.vodSeriesContentId = Tern(seriesMode, seriesId, "")
    m.lastVodPlaybackSeriesMode = seriesMode
    m.lastVodPlaybackSeriesId = seriesId
    m.vodErrorActive = false
    m.seriesMode = seriesMode
    m.seriesContentId = seriesId
    m.activeVodCodecKey = VodCodecKey(it)
    m.player.displayMode = "fullscreen"
    m.liveFullscreen = false
    m.content.visible = false

    m.liveCatOverlay.visible = false
    m.vodDetailOverlay.visible = false
    if m.liveTvScreen <> invalid
        m.liveTvScreen.visible = false
        m.liveTvScreen.isFullscreen = false
    end if
    m.player.visible = true
    m.player.channelName = SafeStr(it.name)
    m.player.channelLogo = FirstImageUrl(it)
    m.player.channelCategory = m.sectionTitle.text
    m.player.channelNumber = ""
    m.vodWaterfallAttempt = 0
    if it._isLiveHit = true or Left(SafeStr(it.channelCode), 7) = "DIRECT:" or Left(SafeStr(it.channelCode), 13) = "DIRECT_MULTI:" or IsValidStr(SafeStr(it.channelCode))
        PlayLiveItem(m.gridIdx, true)
        return
    end if

    if IsValidStr(SafeStr(it.directUrl))
        m.player.vodHeaders = invalid
        m.player.vodTitle = SafeStr(it.name)
        m.player.vodUrl = SafeStr(it.directUrl)
        HistoryAdd(it, "vod")
        return
    end if
    if it._isLacartoonsEp = true
        StartLacartoonsEpPlayback(it)
        HistoryAdd(it, "vod")
        return
    end if
    if it._isHdOnline = true
        StartOnlineHdPlayback(it)
        HistoryAdd(it, "vod")
        return
    end if
    detectedCodec = VodCodecForItem(it)
    if detectedCodec = "" and m.vodDetailData <> invalid
        detectedCodec = Hardware_CodecFromMetadata(m.vodDetailData)
    end if
    tvNoHevc = (m.top.hardwareInfo <> invalid and m.top.hardwareInfo.hevc = false)
    if tvNoHevc and detectedCodec = "H.265/HEVC"
        BridgePortalItemToH264(it, seriesMode)
        HistoryAdd(it, "vod")
        return
    end if
    ' Ningún proveedor local puede reproducir este título: se informa y se vuelve a la sección.
    m.player.control = "stop"
    m.player.visible = false
    m.player.vodHandoff = false
    m.content.visible = true
    m.top.SetFocus(true)
    ShowUiNotice("Este título no está disponible.")
end sub

sub ShowCodecWarning(idx as Integer, codec as String, codecKey as String)
    dlg = CreateObject("roSGNode", "StandardMessageDialog")
    dlg.title = "Formato de video no compatible"
    dlg.message = ["Este Roku no pudo reproducir el formato " + codec + " de este título. Puedes intentar continuar de todos modos."]
    dlg.buttons = ["Probar de todos modos", "Cancelar"]
    m.codecPendingIdx = idx
    m.codecPendingKey = codecKey
    m.codecWarningDlg = dlg
    dlg.ObserveField("buttonSelected", "OnCodecWarningButton")
    dlg.ObserveField("wasClosed", "OnCodecWarningClosed")
    m.top.GetScene().dialog = dlg
end sub
sub OnCodecWarningButton(event as Object)
    dlg = event.GetRoSGNode()
    if dlg = invalid or m.codecWarningDlg = invalid then return
    if not dlg.isSameNode(m.codecWarningDlg) then return
    idx = m.codecPendingIdx
    accepted = (event.GetData() = 0)
    dlg.UnobserveField("buttonSelected")
    dlg.UnobserveField("wasClosed")
    dlg.close = true
    m.codecWarningDlg = invalid
    m.codecPendingIdx = -1
    if accepted
        m.codecWarningAcceptedKey = m.codecPendingKey
        DoOpenItem(idx)
    else
        m.top.SetFocus(true)
    end if
end sub
sub OnCodecWarningClosed(event as Object)
    dlg = event.GetRoSGNode()
    if dlg = invalid or m.codecWarningDlg = invalid then return
    if not dlg.isSameNode(m.codecWarningDlg) then return
    dlg.UnobserveField("buttonSelected")
    dlg.UnobserveField("wasClosed")
    m.codecWarningDlg = invalid
    m.codecPendingIdx = -1
    m.top.SetFocus(true)
end sub

sub ShowVodPlaybackError(formatError as Boolean)
    ' Every definitive VOD failure closes playback and cancels pending resolvers.
    m.vodErrorActive = true
    m.vodErrorFormat = formatError
    m.vodErrorCode = Tern(formatError, "VOD-005", "VOD-002")
    m.vodErrorChoice = 0
    if m.player.visible
        ClosePlayer()
    else
        RecoveryCancel()
        if m.hdResolveTask <> invalid then m.hdResolveTask.control = "STOP" : m.hdResolveTask = invalid
        if m.lacResolveTask <> invalid then m.lacResolveTask.control = "STOP" : m.lacResolveTask = invalid
        if m.liveTvScreen <> invalid
            m.liveTvScreen.visible = false
            m.liveTvScreen.isFullscreen = false
        end if
        m.player.statusMessage = ""
        m.player.control = "stop"
        m.player.visible = false
    end if
    ' Render the error overlay even when playback began outside a detail screen.
    m.vodDetailOverlay.visible = true
    m.content.visible = false

    RenderVodDetail()
    m.top.SetFocus(true)
end sub

sub ApplyVodSeekBurst(key as String)
    if key <> m.seekBurstKey
        m.seekBurstKey = key
        m.seekBurstCount = 0
    end if
    m.seekBurstCount = m.seekBurstCount + 1
    if m.seekBurstCount > 5 then m.seekBurstCount = 5
    if m.seekBurstTimer <> invalid
        m.seekBurstTimer.control = "stop"
        m.seekBurstTimer.UnobserveField("fire")
    end if
    m.seekBurstTimer = CreateObject("roSGNode", "Timer")
    if m.seekBurstTimer <> invalid
        m.seekBurstTimer.duration = 1.4
        m.seekBurstTimer.repeat = false
        m.seekBurstTimer.ObserveField("fire", "OnVodSeekBurstTimeout")
        m.seekBurstTimer.control = "start"
    end if
    steps = [120, 120, 240, 240, 480]
    seconds = steps[m.seekBurstCount - 1]
    m.player.seekBurstSeconds = seconds
    if key = "right"
        m.player.transport = "seekfwd"
    else
        m.player.transport = "seekback"
    end if
end sub
sub OnVodSeekBurstTimeout(event as Object)
    timer = event.GetRoSGNode()
    if timer <> invalid and m.seekBurstTimer <> invalid and timer.isSameNode(m.seekBurstTimer)
        timer.UnobserveField("fire")
        m.seekBurstTimer = invalid
    end if
    m.seekBurstKey = ""
    m.seekBurstCount = 0
end sub

sub StopVodSeekHold()
    if m.seekHoldTimer5 <> invalid
        m.seekHoldTimer5.control = "stop"
        m.seekHoldTimer5.UnobserveField("fire")
    end if
    if m.seekHoldTimer10 <> invalid
        m.seekHoldTimer10.control = "stop"
        m.seekHoldTimer10.UnobserveField("fire")
    end if
    m.seekHoldTimer5 = invalid
    m.seekHoldTimer10 = invalid
    m.seekHoldKey = ""
    m.seekHoldTier = 0
end sub

function TryAutoBridgeVodOnError() as Boolean
    if m.lastVodPlaybackItem <> invalid
        if m.vodWaterfallAttempt = invalid then m.vodWaterfallAttempt = 0
        if m.vodWaterfallAttempt < 2
            m.vodWaterfallAttempt = m.vodWaterfallAttempt + 1
            m.vodErrorActive = false
            m.player.statusMessage = ""
            if m.lastVodPlaybackItem._isHdOnline = true or m.lastVodPlaybackItem._isLacartoonsEp = true
                if m.lastVodPlaybackItem._isLacartoonsEp = true and m.lastVodPlaybackItem._hdRawItem = invalid
                    it = m.lastVodPlaybackItem
                    epUse = AsInt(it.episodeNumber)
                    if SafeStr(it.jkSlug) <> "" and AsInt(it.globalEpisode) > 0 then epUse = AsInt(it.globalEpisode)
                    m.lastVodPlaybackItem["_hdRawItem"] = {
                        kind: "episode",
                        provider: "multirepo",
                        tmdbId: SafeStr(it.tmdbId),
                        providerTmdbId: SafeStr(it.tmdbId),
                        jkSlug: SafeStr(it.jkSlug),
                        title: SafeStr(it.name),
                        seriesTitle: SafeStr(it.cleanTitle),
                        originalTitle: SafeStr(it.originalTitle),
                        season: AsInt(it.seasonNumber),
                        episode: epUse
                    }
                    m.lastVodPlaybackItem["kind"] = "episode"
                    m.lastVodPlaybackItem["provider"] = "multirepo"
                end if
                StartOnlineHdPlaybackWithAttempt(m.lastVodPlaybackItem, m.vodWaterfallAttempt)
                return true
            else if m.lastVodPlaybackItem._bridgedH264 <> true
                m.lastVodPlaybackItem["_bridgedH264"] = true
                BridgePortalItemToH264(m.lastVodPlaybackItem, m.lastVodPlaybackSeriesMode)
                return true
            end if
        else if m.vodWaterfallAttempt = 2
            m.vodWaterfallAttempt = 3
            m.vodErrorActive = false
        end if
    end if
    return false
end function






sub LoadLacartoonsCatalog(lacCat as String, query as String)
    if m.lacTask <> invalid then m.lacTask.control = "STOP"
    m.lacTask = CreateObject("roSGNode", "LacartoonsTask")
    if m.lacTask = invalid
        LoadStaticHdCatalog(true, query)
        return
    end if
    m.lacTask.operation = "catalog"
    m.lacTask.categoryFilter = lacCat
    m.lacTask.searchQuery = query
    m.lacTask.ObserveField("result", "OnLacartoonsCatalogResp")
    m.lacTask.control = "RUN"
end sub

sub OnLacartoonsCatalogResp(event as Object)
    res = event.GetData()
    items = []
    if res <> invalid and res.items <> invalid then items = res.items
    m.items = items
    m.vodTotal = items.Count()
    m.vodLoadingMore = false
    m.gridIdx = 0
    m.rowOffset = 0
    m.gridState = Tern(items.Count() > 0, "ready", "empty")
    RenderHeader() : RenderGrid()
    MaybeEnterPending()
end sub

sub OnLacartoonsEpisodesResp(event as Object)
    taskNode = event.GetRoSGNode()
    if taskNode = invalid or m.detailTask = invalid then return
    if not taskNode.isSameNode(m.detailTask) then return
    res = event.GetData()
    if res <> invalid
        if SafeStr(res.enrichedPoster) <> "" and m.vodDetailSeries <> invalid
            m.vodDetailSeries.posterUrl = SafeStr(res.enrichedPoster)
            m.vodDetailSeries.showPosterUrl = SafeStr(res.enrichedPoster)
        end if
        if SafeStr(res.enrichedSynopsis) <> "" and m.vodDetailData <> invalid
            m.vodDetailData.synopsis = SafeStr(res.enrichedSynopsis)
        end if
    end if
    if res <> invalid and res.ok = true and res.seasons <> invalid and res.seasons.Count() > 0
        m.vodDetailSeasons = res.seasons
        m.vodDetailLoading = false
        RenderVodDetail()
        return
    end if
    sTitle = ""
    sTmdb = ""
    sJk = ""
    sOrig = ""
    if m.vodDetailSeries <> invalid
        sTitle = SafeStr(m.vodDetailSeries.cleanTitle)
        sTmdb = SafeStr(m.vodDetailSeries.tmdbId)
        sJk = SafeStr(m.vodDetailSeries.jkSlug)
        sOrig = SafeStr(m.vodDetailSeries.originalTitle)
        if sTitle = "" then sTitle = SafeStr(m.vodDetailSeries.name)
    end if
    if sTitle <> ""
        BridgeSerieEpisodesToH264(sTitle, sOrig, sTmdb, sJk)
        return
    end if
    m.vodDetailLoading = false
    RenderVodDetail()
end sub

sub StartLacartoonsEpPlayback(it as Object)
    if m.lacResolveTask <> invalid then m.lacResolveTask.control = "STOP"
    m.lacResolveTask = CreateObject("roSGNode", "LacartoonsTask")
    m.lacResolveTask.operation = "resolve"
    m.lacResolveTask.episodeUrl = SafeStr(it.episodeUrl)
    m.lacResolveTask.tmdbId = SafeStr(it.tmdbId)
    m.lacResolveTask.jkSlug = SafeStr(it.jkSlug)
    m.lacResolveTask.seasonNumber = AsInt(it.seasonNumber)
    m.lacResolveTask.episodeNumber = AsInt(it.episodeNumber)
    m.lacResolveTask.serieTitle = SafeStr(it.cleanTitle)
    m.lacResolveTask.originalTitle = SafeStr(it.originalTitle)
    m.lacResolveTask.ObserveField("result", "OnLacartoonsResolveResp")
    m.lacResolveTask.control = "RUN"
end sub

sub OnLacartoonsResolveResp(event as Object)
    if m.vodErrorActive then return
    res = event.GetData()
    if res <> invalid and res.ok = true and SafeStr(res.url) <> ""
        refHdr = SafeStr(res.referer)
        if refHdr = "" then refHdr = "https://www.lacartoons.com/"
        m.player.vodHeaders = { Referer: refHdr, "User-Agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36" }
        m.player.vodTitle = SafeStr(m.player.channelName)
        m.player.vodUrl = SafeStr(res.url)
        return
    end if
    if m.lastVodPlaybackItem <> invalid
        it = m.lastVodPlaybackItem
        epUse = AsInt(it.episodeNumber)
        if SafeStr(it.jkSlug) <> "" and AsInt(it.globalEpisode) > 0
            epUse = AsInt(it.globalEpisode)
        end if
        wfItem = {
            kind: "episode",
            provider: Tern(SafeStr(it.jkSlug) <> "", "jkanime", "multirepo"),
            tmdbId: SafeStr(it.tmdbId),
            providerTmdbId: SafeStr(it.tmdbId),
            jkSlug: SafeStr(it.jkSlug),
            providerSlug: SafeStr(it.jkSlug),
            title: SafeStr(it.name),
            seriesTitle: SafeStr(it.cleanTitle),
            originalTitle: SafeStr(it.originalTitle),
            season: AsInt(it.seasonNumber),
            episode: epUse
        }
        StartOnlineHdPlayback({
            kind: "episode",
            provider: Tern(SafeStr(it.jkSlug) <> "", "jkanime", "multirepo"),
            _hdRawItem: wfItem
        })
    else
        ShowVodPlaybackError(false)
    end if
end sub

function CleanSearchTitleForBridge(rawTitle as String) as String
    t = rawTitle
    bracketPos = Instr(1, t, "[")
    if bracketPos > 1 then t = Left(t, bracketPos - 1)
    parenPos = Instr(1, t, "(")
    if parenPos > 1 then t = Left(t, parenPos - 1)
    return t.Trim()
end function

sub BridgePortalItemToH264(it as Object, isSeriesMode as Boolean)
    rawName = SafeStr(it.cleanTitle)
    if rawName = "" and m.vodDetailSeries <> invalid and isSeriesMode
        rawName = SafeStr(m.vodDetailSeries.name)
    end if
    if rawName = "" then rawName = SafeStr(it.name)
    q = CleanSearchTitleForBridge(rawName)
    sNum = AsInt(EpisodeSeasonKey(it))
    if sNum <= 0 then sNum = 1
    eNum = AsInt(EpisodeNumberText(it))
    if eNum <= 0 then eNum = 1

    wfRaw = {
        kind: Tern(isSeriesMode, "episode", "movie"),
        provider: "multirepo",
        tmdbId: SafeStr(it.tmdbId),
        providerTmdbId: SafeStr(it.tmdbId),
        title: q,
        seriesTitle: q,
        originalTitle: SafeStr(it.originalTitle),
        season: sNum,
        episode: eNum
    }
    StartOnlineHdPlayback({
        kind: Tern(isSeriesMode, "episode", "movie"),
        provider: "multirepo",
        _hdRawItem: wfRaw
    })
end sub

sub BridgeSerieEpisodesToH264(title as String, origTitle as String, tmdbId as String, jkSlug as String)
    q = CleanSearchTitleForBridge(title)
    if m.detailTask <> invalid then m.detailTask.control = "STOP"
    hdTask = CreateObject("roSGNode", "HdCatalogTask")
    hdTask.operation = "tmdb_meta"
    hdTask.kind = "series"
    hdTask.provider = Tern(jkSlug <> "", "jkanime", "multirepo")
    hdTask.item = {
        kind: "series",
        provider: Tern(jkSlug <> "", "jkanime", "multirepo"),
        tmdbId: tmdbId,
        providerTmdbId: tmdbId,
        jkSlug: jkSlug,
        providerSlug: jkSlug,
        title: q,
        originalTitle: origTitle
    }
    m.detailTask = hdTask
    m.detailTask.ObserveField("result", "OnHdDetailResp")
    m.detailTask.control = "RUN"
end sub


sub StopHdCatalogTask()
    if m.hdCatTask <> invalid
        m.hdCatTask.cancelRequested = true
        m.hdCatTask.UnobserveField("result")
        m.hdCatTask.control = "STOP"
    end if
    m.hdCatTask = invalid
end sub

' Caché de opciones de reproducción por título durante 10 minutos (solo búsquedas completas).
function FxOptionCacheHit(key as String)
    if m.hdOptionCache = invalid then return false
    if not m.hdOptionCache.DoesExist(key) then return false
    entry = m.hdOptionCache[key]
    if entry.done <> true then return false
    return (FxNowSeconds() - entry.at) < 600
end function

sub FxOptionCacheStart(key as String)
    if m.hdOptionCache = invalid then m.hdOptionCache = {}
    m.hdOptionCache[key] = { at: FxNowSeconds(), done: false, items: [] }
end sub

sub FxOptionCachePush(raw as Object)
    key = SafeStr(m.hdOptionKey)
    if key = "" or m.hdOptionCache = invalid then return
    if not m.hdOptionCache.DoesExist(key) then return
    m.hdOptionCache[key].items.Push(raw)
end sub

sub FxOptionCacheDone()
    key = SafeStr(m.hdOptionKey)
    if key = "" or m.hdOptionCache = invalid then return
    if m.hdOptionCache.DoesExist(key) then m.hdOptionCache[key].done = true
end sub

sub FxOptionCacheApply(key as String)
    entry = m.hdOptionCache[key]
    if m.vodDetailSources = invalid then m.vodDetailSources = []
    for each raw in entry.items
        opt = ConvertHdOnlineItem(raw)
        alreadyExists = false
        for each current in m.vodDetailSources
            if SafeStr(current.provider) = SafeStr(opt.provider) then alreadyExists = true : exit for
        end for
        if not alreadyExists then m.vodDetailSources.Push(opt)
    end for
    SortVodDetailSources()
end sub

sub LoadStaticHdCatalog(isSeriesSection as Boolean, query as String)
    raw = ReadAsciiFile("pkg:/data/hd-library.json")
    parsed = ParseJSON(raw)
    out = []
    q = LCase(query.Trim())
    if parsed <> invalid
        srcList = Tern(isSeriesSection, parsed.series, parsed.movies)
        if srcList <> invalid
            for each entry in srcList
                title = SafeStr(entry.title)
                desc = SafeStr(entry.description)
                if q = "" or Instr(1, LCase(title + " " + desc), q) > 0
                    out.Push({
                        id: SafeStr(entry.id),
                        contentId: SafeStr(entry.id),
                        name: title + " [1080p]",
                        posterUrl: SafeStr(entry.poster),
                        showPosterUrl: SafeStr(entry.poster),
                        directUrl: SafeStr(entry.directUrl),
                        synopsis: desc,
                        releaseYear: SafeStr(entry.year),
                        kind: Tern(isSeriesSection, "series", "movie"),
                        programType: Tern(isSeriesSection, "teleplay", "movie"),
                        videoCodec: "H.264/AVC",
                        resolution: "1080p FHD",
                        _isHdStatic: true
                    })
                end if
            end for
        end if
    end if
    m.items = out
    m.vodTotal = out.Count()
    m.vodLoadingMore = false
    m.gridIdx = 0
    m.rowOffset = 0
    m.gridState = Tern(out.Count() > 0, "ready", "empty")
    RenderHeader() : RenderGrid()
end sub

sub LoadTmdbDiscoverCatalog(mode as String, isSeriesSection as Boolean, page as Integer, genreId as String)
    StopHdCatalogTask()
    m.hdCatTask = CreateObject("roSGNode", "HdCatalogTask")
    if m.hdCatTask = invalid
        LoadStaticHdCatalog(isSeriesSection, "")
        return
    end if
    m.hdCatTask.operation = "tmdb_discover"
    m.hdCatTask.kind = Tern(isSeriesSection, "series", "movie")
    m.hdCatTask.provider = mode
    m.hdCatTask.providerStartIndex = 0
    if mode = "framextv_movies" then m.hdCatTask.providerStartIndex = m.framextvMovieProviderStartIndex
    m.hdCatTask.query = genreId
    m.hdCatTask.skip = (page - 1) * 20
    m.hdCatTask.ObserveField("result", "OnOnlineHdCatalogResp")
    m.hdCatTask.control = "RUN"
end sub

function ConvertHdOnlineItem(raw as Object) as Object
    knd = SafeStr(raw.kind)
    badge = "1080p"
    if SafeStr(raw.provider) = "jkanime"
        badge = "JKAnime 1080p"
    end if
    tId = SafeStr(raw.tmdbId)
    if tId = "" then tId = SafeStr(raw.providerTmdbId)
    return {
        id: SafeStr(raw.id),
        contentId: SafeStr(raw.id),
        tmdbId: tId,
        jkSlug: SafeStr(raw.jkSlug),
        name: SafeStr(raw.title),
        cleanTitle: SafeStr(raw.title),
        sourceBadge: badge,
        audioLanguage: SafeStr(raw.audioLanguage),
        originalTitle: SafeStr(raw.originalTitle),
        posterUrl: SafeStr(raw.poster),
        showPosterUrl: SafeStr(raw.poster),
        backdropUrl: SafeStr(raw.background),
        synopsis: SafeStr(raw.description),
        releaseYear: SafeStr(raw.year),
        kind: knd,
        programType: Tern(knd = "series", "teleplay", "movie"),
        provider: SafeStr(raw.provider),
        sourceOptions: raw.sourceOptions,
        videoCodec: "H.264/AVC",
        resolution: "1080p FHD",
        _isHdOnline: true,
        _hdRawItem: raw
    }
end function

sub OnOnlineHdCatalogResp(event as Object)
    taskNode = event.GetRoSGNode()
    if taskNode = invalid or m.hdCatTask = invalid then return
    if not taskNode.isSameNode(m.hdCatTask) then return
    res = event.GetData()
    m.vodLoadingMore = false
    if res = invalid or res.ok <> true or res.items = invalid or res.items.Count() = 0
        m.shuffleVodInitialPage = false
        m.items = []
        m.vodLoadingMore = false
        m.gridState = "empty"
        RenderHeader() : RenderGrid()
        MaybeEnterPending()
        return
    end if
    catalogItems = res.items
    if m.shuffleVodInitialPage = true
        catalogItems = ShuffleHdCatalogItems(res.items)
        m.shuffleVodInitialPage = false
    end if
    for each raw in catalogItems
        m.items.Push(ConvertHdOnlineItem(raw))
    end for
    if m.items.Count() = 0
        m.gridState = "empty"
        RenderHeader() : RenderGrid()
        return
    end if
    if res.hasMore = true
        m.vodTotal = m.items.Count() + 20
    else
        m.vodTotal = m.items.Count()
    end if
    m.gridState = Tern(m.items.Count() > 0, "ready", "empty")
    RenderHeader() : RenderGrid()
    MaybeEnterPending()
end sub


function ShuffleHdCatalogItems(items as Object) as Object
    shuffled = []
    for each item in items
        shuffled.Push(item)
    end for
    if shuffled.Count() > 1
        for i = shuffled.Count() - 1 to 1 step -1
            j = Rnd(i + 1) - 1
            swapItem = shuffled[i]
            shuffled[i] = shuffled[j]
            shuffled[j] = swapItem
        end for
    end if
    return shuffled
end function


' Identidad estable de una película: TMDB primero; título y año como alternativa.
function HdOnlineCatalogIdentity(it as Object) as String
    raw = it
    if it._hdRawItem <> invalid then raw = it._hdRawItem
    kind = SafeStr(raw.kind)
    tmdbId = SafeStr(raw.tmdbId)
    if tmdbId = "" then tmdbId = SafeStr(raw.providerTmdbId)
    if tmdbId <> "" then return kind+"|tmdb|"+tmdbId
    rawTitle = SafeStr(raw.title).Trim()
    year = SafeStr(raw.year)
    yearMatch = CreateObject("roRegex","\\(([0-9]{4})\\)","").Match(rawTitle)
    if year = "" and yearMatch.Count() > 1 then year = yearMatch[1]
    title = CreateObject("roRegex","\\s*[\\(\\[][^\\)\\]]*[\\)\\]]","").ReplaceAll(rawTitle,"")
    title = LCase(title.Trim())
    for each pair in [["á","a"],["é","e"],["í","i"],["ó","o"],["ú","u"],["ü","u"],["ñ","n"]]
        title = title.Replace(pair[0],pair[1])
    end for
    title = CreateObject("roRegex","[^a-z0-9]","").ReplaceAll(title,"")
    if title = "" then return ""
    return kind+"|"+title+"|"+year
end function

function HdProviderPriority(provider as String) as Integer
    p = LCase(SafeStr(provider))
    if p = "lamovie" then return 0
    if p = "allcalidad" then return 1
    if p = "cinecalidad" then return 2
    if p = "seriesmetro" then return 3
    if p = "cinehax" then return 4
    return 99
end function

' El metadato de audio del catálogo es lo único conocido al ordenar; la pista real se confirma al reproducir.
function VodSourceAudioIsForeign(item as Dynamic) as Boolean
    value = LCase(SafeStr(item.audioLanguage)).Replace("_", "-").Trim()
    if value = "" then return false
    if IsSpanishAudioLabel(value) then return false
    for each part in value.Replace("/", ",").Split(",")
        if IsSpanishAudioLabel(part.Trim()) then return false
    end for
    return true
end function

function VodSourceRank(item as Dynamic) as Integer
    rank = HdProviderPriority(SafeStr(item.provider))
    if VodSourceAudioIsForeign(item) then rank = rank + 100
    return rank
end function

sub SortVodDetailSources()
    if m.vodDetailSources = invalid or m.vodDetailSources.Count() < 2 then return
    selectedProvider = ""
    if m.vodDetailSourceIdx >= 0 and m.vodDetailSourceIdx < m.vodDetailSources.Count()
        selectedProvider = SafeStr(m.vodDetailSources[m.vodDetailSourceIdx].provider)
    end if
    for i = 0 to m.vodDetailSources.Count()-2
        for j = i+1 to m.vodDetailSources.Count()-1
            if VodSourceRank(m.vodDetailSources[j]) < VodSourceRank(m.vodDetailSources[i])
                swapItem = m.vodDetailSources[i]
                m.vodDetailSources[i] = m.vodDetailSources[j]
                m.vodDetailSources[j] = swapItem
            end if
        end for
    end for
    m.vodDetailSourceIdx = 0
    if selectedProvider <> ""
        for i = 0 to m.vodDetailSources.Count()-1
            if SafeStr(m.vodDetailSources[i].provider) = selectedProvider
                m.vodDetailSourceIdx = i
                exit for
            end if
        end for
    end if
end sub

sub StartHdMovieOptionSearch(item as Object)
    key = HdOnlineCatalogIdentity(item)
    if key = "" or item._hdRawItem = invalid then return
    if m.hdOptionKey = key and m.hdOptionTasks <> invalid and m.hdOptionTasks.Count() > 0 then return
    if FxOptionCacheHit(key)
        StopHdOptionTasks()
        FxOptionCacheApply(key)
        RenderVodDetail()
        return
    end if
    StopHdOptionTasks()
    seq = 1
    if m.hdOptionSeq <> invalid then seq = m.hdOptionSeq + 1
    m.hdOptionSeq = seq
    m.hdOptionKey = key
    FxOptionCacheStart(key)
    m.hdOptionRequestId = seq.ToStr()
    m.hdOptionTasks = []
    m.hdOptionExpectedCount = 0
    m.hdOptionRespondedCount = 0
    m.hdOptionSuccessCount = 0
    raw = item._hdRawItem

    ' Preparar todas las tareas antes de iniciarlas para que el indicador
    ' refleje el conjunto completo de proveedores pendientes.
    for each prov in ["lamovie", "allcalidad", "cinecalidad", "seriesmetro", "cinehax"]
        if prov <> SafeStr(raw.provider)
            t = CreateObject("roSGNode", "HdCatalogTask")
            if t <> invalid
                t.operation = "movie_option"
                t.kind = "movie"
                t.provider = prov
                t.item = raw
                t.requestId = m.hdOptionRequestId
                t.ObserveField("result", "OnHdOptionResp")
                m.hdOptionTasks.Push(t)
            else
                PraxiProviderLog(prov, "No se pudo crear tarea", "Peliculas")
            end if
        end if
    end for

    m.hdOptionExpectedCount = m.hdOptionTasks.Count()
    for each optionTask in m.hdOptionTasks
        PraxiProviderLog(SafeStr(optionTask.provider), "Búsqueda iniciada", "Peliculas")
    end for
    if m.hdOptionTasks.Count() > 0 then RenderVodDetail()
    for each optionTask in m.hdOptionTasks
        optionTask.control = "RUN"
    end for
end sub

sub StopHdOptionTasks()
    if m.hdOptionTasks <> invalid
        for each t in m.hdOptionTasks
            if t <> invalid then t.control = "STOP"
        end for
    end if
    m.hdOptionTasks = []
    m.hdOptionRequestId = ""
end sub

sub OnHdOptionResp(event as Object)
    taskNode = event.GetRoSGNode()
    wasActive = false
    if taskNode <> invalid and m.hdOptionTasks <> invalid
        remainingTasks = []
        for each activeTask in m.hdOptionTasks
            if activeTask <> invalid and activeTask.isSameNode(taskNode)
                wasActive = true
            else if activeTask <> invalid
                remainingTasks.Push(activeTask)
            end if
        end for
        m.hdOptionTasks = remainingTasks
    end if
    res = event.GetData()
    if not wasActive then return

    m.hdOptionRespondedCount = m.hdOptionRespondedCount + 1
    taskProvider = ""
    if taskNode <> invalid then taskProvider = SafeStr(taskNode.provider)
    responseOk = false
    if res <> invalid
        if SafeStr(res.provider) <> "" then taskProvider = SafeStr(res.provider)
        responseOk = (res.ok = true)
    end if
    if responseOk then m.hdOptionSuccessCount = m.hdOptionSuccessCount + 1
    PraxiProviderLog(taskProvider, "Respuesta ok=" + responseOk.ToStr() + " (" + m.hdOptionRespondedCount.ToStr() + "/" + m.hdOptionExpectedCount.ToStr() + ")")
    if responseOk then PraxiProviderLog(taskProvider, "Fuente disponible")

    if res = invalid or SafeStr(res.requestId) <> SafeStr(m.hdOptionRequestId)
        if m.vodDetailMode = "movie" then RenderVodDetail()
        return
    end if
    if res.ok = true and res.item <> invalid
        FxOptionCachePush(res.item)
    end if
    if res.ok = true and res.item <> invalid and m.vodDetailMode = "movie" and m.vodDetailSources <> invalid
        opt = ConvertHdOnlineItem(res.item)
        alreadyExists = false
        for each current in m.vodDetailSources
            if SafeStr(current.provider) = SafeStr(opt.provider) then alreadyExists = true : exit for
        end for
        if not alreadyExists then m.vodDetailSources.Push(opt)
        SortVodDetailSources()
    end if
    if m.hdOptionTasks.Count() = 0
        if m.hdOptionSuccessCount > 0 then FxOptionCacheDone()
        PraxiProviderLog(taskProvider, "Búsqueda finalizada; " + m.hdOptionSuccessCount.ToStr() + " fuentes disponibles de " + m.hdOptionExpectedCount.ToStr())
    end if
    if m.vodDetailMode = "movie" then RenderVodDetail()
end sub

sub OnHdDetailResp(event as Object)
    taskNode = event.GetRoSGNode()
    if taskNode = invalid or m.detailTask = invalid then return
    if not taskNode.isSameNode(m.detailTask) then return
    res = event.GetData()
    if res <> invalid and res.ok = true and res.item <> invalid
        it = res.item
        m.vodDetailData = {
            synopsis: SafeStr(it.description),
            releaseYear: SafeStr(it.year),
            videoCodec: "H.264/AVC",
            resolution: "1080p FHD · Sin Anuncios",
            audioLanguage: SafeStr(it.audioLanguage)
        }
        if m.vodDetailMode = "series" and it.seasons <> invalid
            m.vodDetailSeriesData = m.vodDetailData
            seasonsOut = []
            for each s in it.seasons
                epsOut = []
                if s.episodes <> invalid
                    for each ep in s.episodes
                        tId = SafeStr(ep.tmdbId)
                        if tId = "" then tId = SafeStr(ep.providerTmdbId)
                        epsOut.Push({
                            id: SafeStr(ep.id),
                            contentId: SafeStr(ep.id),
                            tmdbId: tId,
                            jkSlug: SafeStr(ep.jkSlug),
                            name: SafeStr(ep.title),
                            cleanTitle: SafeStr(ep.seriesTitle),
                            originalTitle: SafeStr(ep.originalTitle),
                            posterUrl: Tern(SafeStr(ep.poster) <> "", SafeStr(ep.poster), FirstImageUrl(m.vodDetailSeries)),
                            showPosterUrl: Tern(SafeStr(ep.poster) <> "", SafeStr(ep.poster), FirstImageUrl(m.vodDetailSeries)),
                            synopsis: SafeStr(ep.description),
                            releaseYear: SafeStr(ep.year),
                            seasonNumber: SafeStr(ep.season),
                            episodeNumber: SafeStr(ep.episode),
                            kind: "episode",
                            provider: SafeStr(ep.provider),
                            videoCodec: "H.264/AVC",
                            resolution: "1080p FHD",
                            _isHdOnline: true,
                            _hdRawItem: ep
                        })
                    end for
                end if
                if epsOut.Count() > 0
                    seasonsOut.Push({
                        key: SafeStr(s.number),
                        name: "Temporada " + SafeStr(s.number),
                        episodes: epsOut
                    })
                end if
            end for
            m.vodDetailSeasons = seasonsOut
        end if
    end if
    m.vodDetailLoading = false
    RenderVodDetail()
end sub

sub StartOnlineHdPlayback(it as Object)
    StartOnlineHdPlaybackWithAttempt(it, 0)
end sub

sub StartOnlineHdPlaybackWithAttempt(it as Object, attemptNum as Integer)
    if m.hdResolveTask <> invalid then m.hdResolveTask.control = "STOP"
    m.player.vodHeaders = invalid
    m.player.streamFormat = ""
    m.hdResolveTask = CreateObject("roSGNode", "HdCatalogTask")
    if m.hdResolveTask = invalid
        ShowVodPlaybackError(false)
        return
    end if
    m.hdResolveTask.operation = "waterfall_resolve"
    m.hdResolveTask.kind = Tern(SafeStr(it.kind) = "episode", "episode", "movie")
    m.hdResolveTask.provider = SafeStr(it.provider)
    m.hdResolveTask.item = it._hdRawItem
    m.hdResolveTask.attempt = attemptNum
    m.hdResolveTask.ObserveField("result", "OnHdResolveResp")
    m.hdResolveTask.control = "RUN"
end sub

sub OnHdResolveResp(event as Object)
    taskNode = event.GetRoSGNode()
    if taskNode = invalid or m.hdResolveTask = invalid then return
    if not taskNode.isSameNode(m.hdResolveTask) then return
    if m.vodErrorActive then return
    res = event.GetData()
    if res = invalid or res.ok <> true or SafeStr(res.url) = ""
        if TryAutoBridgeVodOnError() then return
        ShowVodPlaybackError(false)
        return
    end if
    m.player.statusMessage = ""
    playbackHeaders = {}
    if type(res.mediaHeaders) = "roAssociativeArray"
        for each headerName in res.mediaHeaders
            playbackHeaders[headerName] = res.mediaHeaders[headerName]
        end for
    end if
    if SafeStr(playbackHeaders["User-Agent"]) = ""
        playbackHeaders["User-Agent"] = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36"
    end if
    m.player.vodHeaders = playbackHeaders
    m.player.streamFormat = "hls"
    m.player.vodTitle = SafeStr(m.player.channelName)
    m.player.vodUrl = SafeStr(res.url)
end sub

sub InitializeHomeScreenVodState()
    m.hdOptionCache = {}
    m.seekHoldTimer5 = invalid
    m.seekHoldTimer10 = invalid
    m.seekHoldKey = ""
    m.seekHoldTier = 0
    m.seekBurstKey = ""
    m.seekBurstCount = 0
    m.seekBurstTimer = invalid
    m.VOD_GENRES = [
        { name: "Catálogo completo", tag: "" }
    ]
    m.SERIES_GENRES = [
        { name: "Catálogo completo", tag: "" }
    ]
    m.ANIME_GENRES = [
        { name: "Catálogo de JKAnime", tag: "__AN_JK__",       isTmdbDiscover: true, tmdbMode: "anime_jkanime", tmdbGenre: "", forceKind: "series" }
    ]
    m.LACARTOONS_GENRES = [
        { name: "Todas las caricaturas",   tag: "__LAC_ALL__",    isLacartoons: true, lacCat: "all" }
        { name: "Cartoon Network",              tag: "__LAC_CN__",     isLacartoons: true, lacCat: "cn" }
        { name: "Nickelodeon",                  tag: "__LAC_NICK__",   isLacartoons: true, lacCat: "nick" }
        { name: "Fox Kids y Jetix",             tag: "__LAC_FOX__",    isLacartoons: true, lacCat: "fox" }
        { name: "Hanna-Barbera",                tag: "__LAC_HB__",     isLacartoons: true, lacCat: "hb" }
        { name: "Disney Clásico",               tag: "__LAC_DISNEY__", isLacartoons: true, lacCat: "disney" }
        { name: "Warner",               tag: "__LAC_WARNER__", isLacartoons: true, lacCat: "warner" }
        { name: "Marvel y DC",                  tag: "__LAC_MARVEL__", isLacartoons: true, lacCat: "marvel" }
    ]
    m.vodCodecCache = {}
    m.vodAudioCache = {}
    m.activeVodCodecKey = ""
    m.codecWarningDlg = invalid
    m.codecPendingIdx = -1
    m.codecPendingKey = ""
    m.codecWarningAcceptedKey = ""
    m.seriesMode      = false
    m.seriesContentId = ""
    m.seriesPoster    = ""
    m.shuffleVodInitialPage = false
    m.vodDetailMode = ""
    m.vodDetailItem = invalid
    m.vodDetailData = invalid
    m.vodDetailSeries = invalid
    m.vodDetailSeriesData = invalid
    m.vodDetailEpisodes = []
    m.vodDetailSeasons = []
    m.vodDetailSeasonIdx = 0
    m.vodDetailEpisodeIdx = 0
    m.vodDetailRegion = "play"
    m.vodDetailSources = []
    m.vodDetailSourceIdx = 0
    m.vodDetailLoading = false
    m.detailTask = invalid
    m.vodErrorActive = false
    m.vodErrorFormat = false
    m.vodErrorChoice = 0
    m.vodErrorCode = "VOD-002"
    m.lastVodPlaybackItem = invalid
    m.lastVodPlaybackSeriesMode = false
    m.lastVodPlaybackSeriesId = ""
end sub
