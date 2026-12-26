' Módulo HomeScreen: TV en vivo: guía, EPG, categorías y selección.
' Comparte el contexto m del componente HomeScreen; no es un componente SceneGraph autónomo.

function ResolveLiveGuideNodes() as Boolean
    if m.liveGuideRoot = invalid then m.liveGuideRoot = m.top.FindNode("liveGuideRoot")
    if m.liveEntryOverlay = invalid then m.liveEntryOverlay = m.top.FindNode("liveEntryOverlay")
    if m.liveEntrySpinner = invalid then m.liveEntrySpinner = m.top.FindNode("liveEntrySpinner")
    if m.liveEntryTitle = invalid then m.liveEntryTitle = m.top.FindNode("liveEntryTitle")
    if m.liveEntrySubtitle = invalid then m.liveEntrySubtitle = m.top.FindNode("liveEntrySubtitle")
    if m.liveGuideGrid = invalid then m.liveGuideGrid = m.top.FindNode("liveGuideGrid")
    if m.liveGuideTitle = invalid then m.liveGuideTitle = m.top.FindNode("liveGuideTitle")
    if m.liveGuideSubtitle = invalid then m.liveGuideSubtitle = m.top.FindNode("liveGuideSubtitle")
    if m.liveGuideStatus = invalid then m.liveGuideStatus = m.top.FindNode("liveGuideStatus")
    if m.liveGuideScrollIndicator = invalid then m.liveGuideScrollIndicator = m.top.FindNode("liveGuideScrollIndicator")
    if m.liveGuideBackHint = invalid then m.liveGuideBackHint = m.top.FindNode("liveGuideBackHint")
    if m.liveTuneOverlay = invalid then m.liveTuneOverlay = m.top.FindNode("liveTuneOverlay")
    if m.liveTuneSpinner = invalid then m.liveTuneSpinner = m.top.FindNode("liveTuneSpinner")
    if m.liveTuneTitle = invalid then m.liveTuneTitle = m.top.FindNode("liveTuneTitle")
    if m.liveTuneSubtitle = invalid then m.liveTuneSubtitle = m.top.FindNode("liveTuneSubtitle")
    if m.liveLoadingCard = invalid then m.liveLoadingCard = m.top.FindNode("liveLoadingCard")
    if m.liveLoadingSpinner = invalid then m.liveLoadingSpinner = m.top.FindNode("liveLoadingSpinner")
    if m.liveLoadingLabel = invalid then m.liveLoadingLabel = m.top.FindNode("liveLoadingLabel")
    if m.liveGuideRoot = invalid or m.liveEntryOverlay = invalid or m.liveEntrySpinner = invalid or m.liveEntryTitle = invalid or m.liveEntrySubtitle = invalid or m.liveGuideGrid = invalid or m.liveGuideTitle = invalid or m.liveGuideSubtitle = invalid or m.liveGuideStatus = invalid or m.liveGuideScrollIndicator = invalid or m.liveGuideBackHint = invalid or m.liveTuneOverlay = invalid or m.liveTuneSpinner = invalid or m.liveTuneTitle = invalid or m.liveTuneSubtitle = invalid or m.liveLoadingCard = invalid or m.liveLoadingSpinner = invalid or m.liveLoadingLabel = invalid
        PraxiProviderLog("TV", "GUÍA: falta un nodo declarado en HomeScreen.xml; se usa el flujo anterior")
        return false
    end if
    return true
end function

function StartLiveGuide() as Boolean
    if not ResolveLiveGuideNodes() then return false
    guideContent = CreateObject("roSGNode", "ContentNode")
    if guideContent = invalid
        PraxiProviderLog("TV", "GUÍA: no se pudo crear el ContentNode persistente; se usa el flujo anterior")
        return false
    end if
    m.liveGuideContentNode = guideContent
    m.liveGuideActive = true
    m.liveGuideLoadFailed = false
    m.liveGuideGenreSelected = false
    m.liveGuideSelectedIndex = 0
    m.liveSearchProbeMode = false
    m.lastLiveSearch = ""
    m.liveGuideCategories = []
    m.categories = []
    m.catIdx = 0
    m.liveGuideRoot.visible = true
    if m.menuHintLabel = invalid then m.menuHintLabel = m.top.FindNode("menuHintLabel")
    if m.menuHintLabel <> invalid then m.menuHintLabel.visible = false
    m.liveGuideGrid.visible = false
    m.liveGuideTitle.text = "TV en vivo"
    m.liveGuideSubtitle.text = "Elige una categoría para explorar los canales disponibles."
    m.liveGuideStatus.text = ""
    m.liveGuideStatus.visible = false
    m.liveGuideScrollIndicator.text = ""
    m.liveGuideScrollIndicator.visible = false
    m.liveGuideBackHint.text = ""
    m.liveGuideBackHint.visible = false
    m.liveTuneOverlay.visible = false
    m.liveTuneSpinner.control = "stop"
    m.liveLoadingCard.visible = false
    m.gridArea.visible = false
    m.catRow.visible = false
    m.region = "guide"
    m.pendingEnter = false
    m.menuVisible = false
    if m.menu <> invalid then m.menu.visible = false
    m.items = []
    m.gridState = "loading"
    m.liveListGroup = invalid
    m.liveLoadingTileNode = invalid
    m.content.visible = false
    RenderHeader()
    m.eyebrow.visible = false
    m.sectionTitle.visible = false
    m.sectionSub.visible = false
    ' Entrar a TV descarga las listas generales, o usa la caché vigente de 6 h, antes de mostrar el menú.
    ShowLivePopularTiles()
    LiveGuideLoadPopularCache()
    if LiveSourceCacheFresh("popular")
        HideLiveEntryOverlay("menú principal de TV")
    else
        RequestLiveSelection("popular", "popular", 0)
    end if
    return true
end function

function LiveGuideCategoryIcon(bucket as String) as String
    if bucket = "favoritos" then return "pkg:/images/ui/star_gold.png"
    if bucket = "cine" then return "pkg:/images/nav/movies.png"
    if bucket = "sports" then return "pkg:/images/nav/live.png"
    if bucket = "kids" then return "pkg:/images/nav/kids.png"
    if bucket = "doc" then return "pkg:/images/nav/history.png"
    return "pkg:/images/nav/home.png"
end function

function LiveGuideCategoryColor(bucket as String, index as Integer) as String
    if bucket = "cine" then return "0x124A55FF"
    if bucket = "sports" then return "0x17484FFF"
    if bucket = "kids" then return "0x2B5B4DFF"
    if bucket = "doc" then return "0x1B4651FF"
    if bucket = "novedades" then return "0x3A4F45FF"
    if bucket = "otros" then return "0x0F3B45FF"
    palette = ["0x0F3B45FF", "0x14505CFF", "0x1E5A5CFF", "0x2A5E55FF", "0x1A4550FF", "0x335A4AFF"]
    return palette[index mod palette.Count()]
end function

sub ShowLiveEntryOverlay()
    if m.liveEntryOverlay = invalid or m.liveEntrySpinner = invalid then return
    m.liveGuideLoadFailed = false
    m.liveGuideGrid.visible = false
    m.liveGuideStatus.visible = false
    m.liveEntryOverlay.visible = true
    m.liveEntrySpinner.control = "start"
    m.liveEntryOverlay.SetFocus(true)
    PraxiProviderLog("TV", "TV ENTER: overlay mostrado")
end sub

sub HideLiveEntryOverlay(reason as String)
    if m.liveEntrySpinner <> invalid then m.liveEntrySpinner.control = "stop"
    if m.liveEntryOverlay <> invalid and m.liveEntryOverlay.visible
        m.liveEntryOverlay.visible = false
        PraxiProviderLog("TV", "TV OVERLAY: ocultado, motivo=" + reason)
    end if
end sub

' Quita el aviso de una lista fija y vuelve a mostrar la lista que quedó debajo (solo si el aviso estaba visible).
sub HideLiveFixedNotice(reason as String)
    if m.liveEntryOverlay = invalid or m.liveEntryOverlay.visible <> true then return
    HideLiveEntryOverlay(reason)
    if m.liveTvScreen <> invalid then m.liveTvScreen.visible = true
end sub

sub RetryLiveGuideLoad()
    if m.liveGuideActive <> true or m.liveGuideLoadFailed <> true then return
    if m.liveLocalTask <> invalid then return
    m.liveGuideLoadFailed = false
    if SafeStr(m.livePendingSource) = "" then return
    LiveGuideApplyTexts()
    m.liveLocalError = ""
    if m.livePendingKind = "popular"
        m.liveEntryTitle.text = "Buscando canales populares"
        m.liveEntrySubtitle.text = "Estamos cargando el contenido, por favor espera."
    else
        m.liveEntryTitle.text = "Cargando canales..."
        m.liveEntrySubtitle.text = "Estamos cargando el contenido, por favor espera."
    end if
    ShowLiveEntryOverlay()
    StartLiveLocalTask(m.livePendingSource)
end sub


sub ApplyLiveGuideRoundedEffect(target as Object, borderWidth as Integer, borderColor as String)
    if target = invalid then return
    if m.liveGuideEffectsChecked <> true
        m.liveGuideEffectsChecked = true
        m.liveGuideEffectsSupported = false
        m.liveGuideEffects = {}
        deviceInfo = CreateObject("roDeviceInfo")
        if deviceInfo <> invalid
            versionText = SafeStr(deviceInfo.GetVersion())
            osMajor = Val(Mid(versionText, 3, 2))
            if osMajor >= 16
                probe = CreateObject("roSGNode", "Effect")
                if probe <> invalid and probe.supported = true then m.liveGuideEffectsSupported = true
            end if
        end if
    end if
    if m.liveGuideEffectsSupported <> true then return
    key = borderWidth.ToStr() + "|" + borderColor
    effect = m.liveGuideEffects[key]
    if effect = invalid
        effect = CreateObject("roSGNode", "Effect")
        if effect = invalid then return
        effect.borderRadius = [16]
        effect.borderWidth = borderWidth
        effect.borderColor = borderColor
        m.liveGuideEffects[key] = effect
    end if
    target.effect = effect
end sub

sub RenderLiveGuideCategories()
    if m.liveGuideGrid = invalid or m.liveGuideCategories = invalid then return
    m.liveGuideGrid.RemoveChildren(m.liveGuideGrid.GetChildren(-1, 0))
    categoryCount = 0
    for each entry in m.liveGuideCategories
        if entry.isPopularCategory = true then categoryCount = categoryCount + 1
    end for
    if categoryCount = 0
        ' Todos los canales, Por país y las listas de países usan la cuadrícula genérica.
        HideLiveRing()
        HideLiveGuideLegend()
        RenderLiveGuideGenericTiles()
        return
    end if
    m.liveGuideGrid.translation = [0, 0]
    if m.liveGuideScrollIndicator <> invalid then m.liveGuideScrollIndicator.visible = false
    focusedCategory = m.liveGuideLastCategoryIndex
    if focusedCategory < 0 or focusedCategory >= categoryCount then focusedCategory = 0
    inCarousel = (m.liveGuideSelectedIndex < categoryCount)
    hasButtons = (m.liveGuideCategories.Count() > categoryCount)
    ' Óvalo: cada categoría ocupa la posición (categoría - enfocada) mod N; la posición 0 es la enfocada.
    BuildLiveRing(focusedCategory, inCarousel, categoryCount)
    if hasButtons
        ' Botones en la franja superior derecha, alineados al margen de 80 px.
        for buttonIndex = 0 to 2
            tileIndex = categoryCount + buttonIndex
            if tileIndex >= m.liveGuideCategories.Count() then exit for
            RenderLiveGuideTopButton(m.liveGuideCategories[tileIndex], 1020 + buttonIndex * 280, (m.liveGuideSelectedIndex = tileIndex))
        end for
    end if
    RenderLiveGuideLegend(inCarousel, hasButtons)
end sub

' Menú de TV en vivo: composición dentro del área segura; conserva el orden editorial.
' Panel [80,216] 966x703; seis tarjetas 119x703 desde x=1066, con paso horizontal de 131 px.
function LiveRingRect(j as Integer) as Object
    if j = 0 then return [80, 216, 966, 703, 1.0]
    if j >= 1 and j <= 6 then return [1066 + (j - 1) * 131, 216, 119, 703, 1.0]
    return [-400, 216, 119, 703, 1.0]
end function

sub HideLiveRing()
    ring = m.top.FindNode("liveRing")
    if ring <> invalid then ring.visible = false
end sub

' Construye el panel y las tarjetas cuando cambia la lista o la categoría enfocada.
sub BuildLiveRing(focused as Integer, inCarousel as Boolean, slotCount as Integer)
    ring = m.top.FindNode("liveRing")
    cards = m.top.FindNode("liveRingCards")
    anim = m.top.FindNode("liveRingAnim")
    if ring = invalid or cards = invalid or anim = invalid then return
    anim.control = "stop"
    cards.RemoveChildren(cards.GetChildren(-1, 0))
    m.liveRingCards = []
    m.liveRingRects = []
    for c = 0 to slotCount - 1
        category = m.liveGuideCategories[c]
        j = (c - focused + slotCount) mod slotCount
        rect = LiveRingRect(j)
        artId = LiveRingArtId(category)
        card = cards.CreateChild("Group")
        art = card.CreateChild("Poster")
        art.loadDisplayMode = "scaleToZoom"
        if artId = ""
            art.uri = "pkg:/images/ui/placeholder_gradient.png"
        else
            if j = 0
                art.uri = "pkg:/images/cats/" + artId + "_panel.jpg"
            else
                art.uri = "pkg:/images/cats/" + artId + ".png"
            end if
        end if
        label = card.CreateChild("Label")
        label.text = SafeStr(category.name)
        label.font = ThemeFont(32, true)
        label.color = "0xF8F5EEFF"
        label.wrap = false
        label.horizAlign = "left"
        label.vertAlign = "top"
        icon = card.CreateChild("Poster")
        icon.width = 36
        icon.height = 36
        if artId <> "" then icon.uri = "pkg:/images/cats/icons/" + artId + ".png"
        m.liveRingCards.Push(card)
        m.liveRingRects.Push(rect)
        SetLiveRingCardPose(card, rect, j)
    end for
    m.liveRingFocus = focused
    RebuildLiveRingOverlay(focused, inCarousel)
    ring.visible = true
    StartLiveEpgIfNeeded()
end sub

' Identificador de la ilustración de una categoría (images/cats/<id>.png), tomado del id del catálogo.
function LiveRingArtId(category as Object) as String
    return LCase(SafeStr(category.popularCategory)).Trim()
end function

' Posiciona una tarjeta. El panel (j = 0) no muestra nombre ni icono: lo cubre el reproductor.
' Las tarjetas leen de abajo hacia arriba. El nombre empieza 74 px encima del borde inferior: 24 px de margen, icono de 36 px y 14 px de separación.
sub SetLiveRingCardPose(card as Object, rect as Object, j as Integer)
    card.translation = [rect[0], rect[1]]
    art = card.GetChild(0)
    art.width = rect[2]
    art.height = rect[3]
    label = card.GetChild(1)
    icon = card.GetChild(2)
    if j = 0
        label.visible = false
        icon.visible = false
        return
    end if
    shown = (j <= 6)
    label.visible = shown
    icon.visible = shown
    label.width = rect[3] - 48
    label.height = rect[2] - 40
    label.rotation = 1.5707963
    label.translation = [42, rect[3] - 74]
    icon.translation = [44, rect[3] - 60]
end sub

' Al girar, el menú se reconstruye en la nueva posición (sin animación de óvalo).
sub AnimateLiveRing(newFocused as Integer)
    if m.liveRingCards = invalid then return
    m.liveGuidePreviewFailedId = ""
    BuildLiveRing(newFocused, true, m.liveRingCards.Count())
end sub

' Panel con la franja de información del menú. Con la vista previa, la franja la dibuja VideoPlayer encima; aquí cubre el caso sin vista previa (aviso de falla y botón «Ver lista de canales»).
sub RebuildLiveRingOverlay(focused as Integer, inCarousel as Boolean)
    overlay = m.top.FindNode("liveRingOverlay")
    if overlay = invalid then return
    overlay.RemoveChildren(overlay.GetChildren(-1, 0))
    if not inCarousel or m.liveGuideCategories = invalid then return
    if focused < 0 or focused >= m.liveGuideCategories.Count() then return
    panel = LiveRingRect(0)
    category = m.liveGuideCategories[focused]
    failedId = SafeStr(m.liveGuidePreviewFailedId)
    failed = (failedId <> "" and LCase(SafeStr(category.popularCategory)) = failedId)
    corners = overlay.CreateChild("Poster")
    corners.uri = "pkg:/images/ui/panel_corner_mask.png"
    corners.translation = [panel[0], panel[1]]
    corners.width = panel[2]
    corners.height = panel[3]
    scrim = overlay.CreateChild("Poster")
    scrim.uri = "pkg:/images/ui/preview_category_gradient.png"
    scrim.translation = [panel[0], panel[1] + 280]
    scrim.width = panel[2]
    scrim.height = 423
    x = panel[0] + 32
    eyebrow = overlay.CreateChild("Label")
    eyebrow.text = "CATEGORÍA · TV EN VIVO"
    eyebrow.font = ThemeFont(22, true)
    eyebrow.color = "0x7FD1C7FF"
    eyebrow.translation = [x, panel[1] + 436]
    eyebrow.width = 951
    eyebrow.height = 28
    titleLbl = overlay.CreateChild("Label")
    titleLbl.text = SafeStr(category.name)
    titleLbl.font = ThemeFont(56, true)
    titleLbl.color = "0xF8F5EEFF"
    titleLbl.translation = [x, panel[1] + 462]
    titleLbl.width = 951
    titleLbl.height = 68
    if failed
        hint = overlay.CreateChild("Label")
        hint.text = "Vista previa no disponible"
        hint.font = ThemeFont(28, false)
        hint.color = "0xB9D3CEFF"
        hint.translation = [x, panel[1] + 536]
        hint.width = 951
        hint.height = 40
    end if
    btn = overlay.CreateChild("Group")
    btn.translation = [x, panel[1] + 646]
    bg = btn.CreateChild("Poster")
    bg.uri = "pkg:/images/ui/live_btn_accent.png"
    bg.width = 300
    bg.height = 48
    lbl = btn.CreateChild("Label")
    lbl.text = "OK  Ver lista de canales"
    lbl.font = ThemeFont(22, true)
    lbl.color = "0x0D242AFF"
    lbl.translation = [0, 0]
    lbl.width = 300
    lbl.height = 48
    lbl.horizAlign = "center"
    lbl.vertAlign = "center"
end sub

' Programación actual (XMLTV). Se pide una vez cada 6 horas y se guarda en memoria mientras la app esté abierta.
' Interruptor del EPG (build 339): false desactiva la descarga de la guía XMLTV. Volver a true la reactiva sin más cambios.
function LiveEpgEnabled() as Boolean
    return true
end function

sub StartLiveEpgIfNeeded()
    if LiveEpgEnabled() <> true then return
    nowSec = CreateObject("roDateTime").AsSeconds()
    if m.liveEpg <> invalid
        ttl = 7200
        if m.liveEpg.ok <> true then ttl = 300
        if nowSec - m.liveEpg.fetchedAt < ttl then return
    end if
    if m.liveEpgTask <> invalid then return
    names = []
    seen = {}
    if m.allPortalLiveChannels <> invalid
        for each ch in m.allPortalLiveChannels
            appName = SafeStr(ch.name).Trim()
            if appName <> "" and seen[appName] = invalid
                seen[appName] = true
                names.Push(appName)
            end if
        end for
    end if
    if names.Count() = 0 then return
    m.liveEpgTask = CreateObject("roSGNode", "LiveEpgTask")
    m.liveEpgTask.ObserveField("result", "OnLiveEpgResult")
    m.liveEpgTask.urls = LiveEpgUrls()
    m.liveEpgTask.channelNames = names
    m.liveEpgTask.control = "RUN"
end sub

' Detiene la descarga del EPG al salir de TV en vivo (build 340), para no retener memoria fuera de la pantalla.
sub StopLiveEpgTask()
    task = m.liveEpgTask
    m.liveEpgTask = invalid
    if task = invalid then return
    task.cancelRequested = true
    task.control = "STOP"
end sub

' Guía XMLTV en uso (build 340): epg-mx.xml, leída por fragmentos (Range) desde LiveEpgTask.
function LiveEpgUrls() as Object
    return [
        "https://iptv-epg.org/files/epg-mx.xml"
    ]
end function

sub OnLiveEpgResult()
    task = m.liveEpgTask
    m.liveEpgTask = invalid
    if task = invalid then return
    res = task.result
    if res = invalid then return
    epgOkText = "no"
    if res.ok = true then epgOkText = "sí"
    PraxiMemLog("EPG recibida · ok=" + epgOkText)
    matchedText = SafeStr(res.matched).Trim()
    guideText = SafeStr(res.guideChannels).Trim()
    fragmentsText = SafeStr(res.fragments).Trim()
    uniqueText = SafeStr(res.uniqueMatches).Trim()
    ambiguousIdsText = SafeStr(res.ambiguousGuideIds).Trim()
    ambiguousApps = 0
    if res.ambiguousChannels <> invalid then ambiguousApps = res.ambiguousChannels.Count()
    PraxiProviderLog("TV", "EPG: ok=" + epgOkText + " · fragmentos=" + fragmentsText + " · canales guía=" + guideText + " · coincidencias únicas=" + uniqueText + " · canales ambiguos=" + ambiguousApps.ToStr() + " · IDs ambiguos=" + ambiguousIdsText + " · canales con programación=" + matchedText)
    m.liveEpg = { programs: res.programs, ambiguousChannels: res.ambiguousChannels, fetchedAt: res.fetchedAt, ok: (res.ok = true) }
    UpdateLivePreviewInfo()
    if m.liveReconnectIdx >= 0 and m.liveReconnectIdx < m.items.Count()
        UpdateLiveTvEpgForItem(m.items[m.liveReconnectIdx], m.liveFullscreen, false)
    else if m.liveTvScreen <> invalid
        m.liveTvScreen.epgRows = []
    end if
end sub

' Muestra el programa actual y los siguientes de la categoría preestablecida activa.
' La tarea ya descargó la guía; cambiar de canal solo consulta la caché en memoria.
sub UpdateLiveTvEpgForItem(item as Object, fullscreen as Boolean, isPreview as Boolean)
    rows = []
    allowed = (item <> invalid and fullscreen <> true and isPreview <> true and m.liveGuideMode = "popular" and m.liveActivePopularCategory <> "" and m.liveFavoritesMode <> true and m.liveSearchProbeMode <> true and m.player <> invalid and m.player.displayMode = "embedded" and m.liveTvScreen <> invalid and m.liveTvScreen.visible = true)
    if allowed and m.liveEpg <> invalid and m.liveEpg.ok = true and m.liveEpg.programs <> invalid
        key = SafeStr(item.name).Trim()
        programmes = m.liveEpg.programs[key]
        nowSec = CreateObject("roDateTime").AsSeconds()
        if type(programmes) = "roArray"
            for each programme in programmes
                if programme <> invalid and programme.stop > nowSec and programme.start <= nowSec + 7200 and rows.Count() < 3
                    rows.Push({ time: EpgClock(programme.start) + " - " + EpgClock(programme.stop), title: SafeStr(programme.title) })
                end if
            end for
        else if type(programmes) = "roAssociativeArray"
            if programmes.stop > nowSec
                rows.Push({ time: EpgClock(programmes.start) + " - " + EpgClock(programmes.stop), title: SafeStr(programmes.title) })
            end if
        end if
    end if
    if m.liveTvScreen <> invalid then m.liveTvScreen.epgRows = rows
end sub

' Textos del panel de vista previa (build 340): solo el título del programa en curso, si la guía lo tiene para este canal.
' Sin coincidencia en la guía, el texto queda vacío. Sin hora, sin barra de progreso y sin texto de fuente.
sub UpdateLivePreviewInfo()
    if m.player = invalid then return
    item = m.livePreviewItem
    info = ""
    timeText = ""
    progress = 0.0
    sourceText = ""
    if item <> invalid
        info = SafeStr(item.name)
        if LiveEpgEnabled() = true and m.liveEpg <> invalid and m.liveEpg.programs <> invalid and m.liveEpg.ok = true
            key = SafeStr(item.name).Trim()
            programmeData = m.liveEpg.programs[key]
            prog = invalid
            if type(programmeData) = "roArray"
                nowSec = CreateObject("roDateTime").AsSeconds()
                for each candidate in programmeData
                    if candidate <> invalid and nowSec >= candidate.start and nowSec < candidate.stop
                        prog = candidate
                        exit for
                    end if
                end for
            else if type(programmeData) = "roAssociativeArray"
                prog = programmeData
            end if
            matchState = "sin coincidencia"
            if prog <> invalid
                info = SafeStr(prog.title)
                matchState = "coincidencia única"
            else if m.liveEpg.ambiguousChannels <> invalid and m.liveEpg.ambiguousChannels[key] = true
                matchState = "asociación ambigua"
            end if
            diagKey = key + "|" + matchState
            if diagKey <> m.liveEpgPreviewDiagKey
                PraxiProviderLog("TV", "EPG vista previa | canal=" + key + " | estado=" + matchState)
                m.liveEpgPreviewDiagKey = diagKey
            end if
        end if
    end if
    countText = ""
    categoryId = SafeStr(m.livePreviewCategoryId)
    if categoryId <> "" and m.liveChannelsByCategory <> invalid
        channels = m.liveChannelsByCategory[categoryId]
        if channels <> invalid then countText = channels.Count().ToStr() + " canales"
    end if
    m.player.previewInfo = info
    m.player.previewTime = timeText
    m.player.previewProgress = progress
    m.player.previewSource = sourceText
    m.player.previewCount = countText
end sub

function EpgClock(sec as Integer) as String
    dt = CreateObject("roDateTime")
    dt.FromSeconds(sec)
    dt.ToLocalTime()
    return Right("0" + dt.GetHours().ToStr(), 2) + ":" + Right("0" + dt.GetMinutes().ToStr(), 2)
end function

' Carga la caché popular antes de mostrar el menú: la vista previa lee las listas de aquí.
sub LiveGuideLoadPopularCache()
    m.liveGuidePreviewFailedId = ""
    popularCache = LiveSourceCacheGet("popular")
    if popularCache = invalid
        m.liveChannelsByCategory = {}
        return
    end if
    m.allPortalLiveChannels = popularCache.channels
    m.liveChannelsByCategory = popularCache.byCategory
    m.liveChannelsById = popularCache.byId
end sub

sub LiveRingPreviewFailed(categoryId as String)
    StopLivePreview()
    m.liveGuidePreviewFailedId = categoryId
    RebuildLiveRingOverlay(m.liveRingFocus, true)
end sub

sub RenderLiveGuideTopButton(entry as Object, x as Integer, focused as Boolean)
    if entry = invalid then return
    button = m.liveGuideGrid.CreateChild("Group")
    button.translation = [x, 94]
    bg = button.CreateChild("Rectangle")
    bg.width = 260
    bg.height = 56
    bg.color = Tern(focused, "0x1D4E52EB", "0x173F42E6")
    if focused then RenderLiveGuideFrame(button, 0, 0, 260, 56, 6)
    label = button.CreateChild("Label")
    label.text = SafeStr(entry.name)
    label.font = ThemeFont(26, true)
    label.color = "0xF8F5EEFF"
    label.translation = [12, 0]
    label.width = 236
    label.height = 56
    label.horizAlign = "center"
    label.vertAlign = "center"
end sub

' Borde de foco de 6 px con tokens de la paleta (THEME_ACCENT_LT), sin halo.
sub RenderLiveGuideFrame(parent as Object, x as Integer, y as Integer, w as Integer, h as Integer, t as Integer)
    edgeTop = parent.CreateChild("Rectangle")
    edgeTop.translation = [x, y]
    edgeTop.width = w
    edgeTop.height = t
    edgeTop.color = "0x7FD1C7FF"
    edgeBottom = parent.CreateChild("Rectangle")
    edgeBottom.translation = [x, y + h - t]
    edgeBottom.width = w
    edgeBottom.height = t
    edgeBottom.color = "0x7FD1C7FF"
    edgeLeft = parent.CreateChild("Rectangle")
    edgeLeft.translation = [x, y]
    edgeLeft.width = t
    edgeLeft.height = h
    edgeLeft.color = "0x7FD1C7FF"
    edgeRight = parent.CreateChild("Rectangle")
    edgeRight.translation = [x + w - t, y]
    edgeRight.width = t
    edgeRight.height = h
    edgeRight.color = "0x7FD1C7FF"
end sub

sub RenderLiveGuideLegend(inCarousel as Boolean, hasButtons as Boolean)
    strip = m.top.FindNode("liveGuideLegendStrip")
    row = m.top.FindNode("liveGuideLegendRow")
    if strip = invalid or row = invalid then return
    strip.visible = true
    actions = []
    if inCarousel
        actions.Push("Izquierda/Derecha : Cambiar categoría")
        actions.Push("OK : Abrir")
        if hasButtons then actions.Push("Arriba : Botones")
    else
        actions.Push("Izquierda/Derecha : Mover")
        actions.Push("OK : Abrir")
        actions.Push("Abajo : Categorías")
    end if
    RenderProfileHint(row, actions, 1760, 80, 48, 30)
end sub

sub HideLiveGuideLegend()
    strip = m.top.FindNode("liveGuideLegendStrip")
    if strip <> invalid then strip.visible = false
end sub

' Cuadrícula de 3 columnas (520x200 px) para Todos los canales y las listas de países.
sub RenderLiveGuideGenericTiles()
    n = m.liveGuideCategories.Count()
    if n = 0 then return
    cols = LiveGuideCols()
    if n < cols then cols = n
    tileW = 520
    tileH = 200
    gapX = 40
    gapY = 20
    visibleRows = 3
    scrollRows = 0
    selectedRow = Int(m.liveGuideSelectedIndex / cols)
    if selectedRow >= visibleRows then scrollRows = selectedRow - visibleRows + 1
    firstIndex = scrollRows * cols
    lastIndex = (scrollRows + visibleRows) * cols - 1
    if lastIndex >= n then lastIndex = n - 1
    m.liveGuideGrid.translation = [80, 250]
    if m.liveGuideScrollIndicator <> invalid
        indicatorText = ""
        if firstIndex > 0 then indicatorText = "↑  "
        if lastIndex < n - 1 then indicatorText = indicatorText + "↓  "
        if indicatorText <> "" then indicatorText = indicatorText + "Más opciones"
        m.liveGuideScrollIndicator.text = indicatorText
        m.liveGuideScrollIndicator.visible = (indicatorText <> "")
    end if
    totalW = cols * tileW + (cols - 1) * gapX
    startX = Int((1760 - totalW) / 2)
    for i = firstIndex to lastIndex
        category = m.liveGuideCategories[i]
        col = i mod cols
        row = Int(i / cols) - scrollRows
        focused = (i = m.liveGuideSelectedIndex)
        tile = m.liveGuideGrid.CreateChild("Group")
        tile.translation = [startX + col * (tileW + gapX), row * (tileH + gapY)]
        bg = tile.CreateChild("Rectangle")
        bg.width = tileW
        bg.height = tileH
        bg.color = Tern(focused, "0x1D4E52EB", "0x173F42E6")
        if focused then RenderLiveGuideFrame(tile, 0, 0, tileW, tileH, 6)
        title = tile.CreateChild("Label")
        title.text = SafeStr(category.name)
        title.font = ThemeFont(28, true)
        title.color = "0xF8F5EEFF"
        title.translation = [18, 8]
        title.width = tileW - 36
        title.height = tileH - 16
        title.horizAlign = "center"
        title.vertAlign = "center"
        title.wrap = true
        title.maxLines = 3
    end for
end sub

sub MoveLiveGuide(direction as String)
    if m.liveGuideCategories = invalid then return
    n = m.liveGuideCategories.Count()
    if n = 0 then return
    LiveGuideClearFailure()
    animateRing = false
    categoryCount = 0
    for each entry in m.liveGuideCategories
        if entry.isPopularCategory = true then categoryCount = categoryCount + 1
    end for
    idx = m.liveGuideSelectedIndex
    if idx < 0 or idx >= n then idx = 0
    if m.liveGuideMode = "popular"
        if idx < categoryCount
            if direction = "left"
                idx = idx - 1
                if idx < 0 then idx = categoryCount - 1
            else if direction = "right"
                idx = idx + 1
                if idx >= categoryCount then idx = 0
            else if direction = "up" and n > categoryCount
                idx = categoryCount
                StopLivePreview()
            end if
            m.liveGuideSelectedIndex = idx
            if idx < categoryCount then m.liveGuideLastCategoryIndex = idx
            if direction = "left" or direction = "right" then animateRing = true
        else
            if direction = "left"
                idx = idx - 1
                if idx < categoryCount then idx = n - 1
            else if direction = "right"
                idx = idx + 1
                if idx >= n then idx = categoryCount
            else if direction = "down"
                idx = m.liveGuideLastCategoryIndex
            end if
            m.liveGuideSelectedIndex = idx
        end if
    else
        cols = LiveGuideCols()
        if n < cols then cols = n
        if direction = "left"
            if idx mod cols > 0 then m.liveGuideSelectedIndex = idx - 1
        else if direction = "right"
            if idx mod cols < cols - 1 and idx + 1 < n then m.liveGuideSelectedIndex = idx + 1
        else if direction = "up"
            if idx - cols >= 0 then m.liveGuideSelectedIndex = idx - cols
        else if direction = "down"
            if idx + cols < n then m.liveGuideSelectedIndex = idx + cols
        end if
    end if
    ringReady = false
    if m.liveRingCards <> invalid
        if m.liveRingCards.Count() = categoryCount then ringReady = true
    end if
    if animateRing and ringReady and m.liveGuideMode = "popular" and m.liveGuideSelectedIndex < categoryCount
        StopLivePreview()
        AnimateLiveRing(m.liveGuideLastCategoryIndex)
        StartLivePreviewForFocusedCategory()
    else
        RenderLiveGuideCategories()
        if m.liveGuideMode = "popular" and m.liveGuideSelectedIndex < categoryCount
            StopLivePreview()
            StartLivePreviewForFocusedCategory()
        end if
    end if
end sub

' Elegir una tarjeta del mosaico («Por país» o una categoría) o un país de su lista.
sub SelectLiveGuideGenre(idx as Integer)
    if m.liveGuideCategories = invalid then return
    if idx < 0 or idx >= m.liveGuideCategories.Count() then return
    if m.liveGuideMode = "allCountries"
        SelectLiveAllChannelCountry(m.liveGuideCategories[idx], idx)
        return
    end if
    tile = m.liveGuideCategories[idx]
    if m.liveGuideMode = "popular" and tile.isLiveFavoritesEntry = true
        records = LiveFavoritesLoad()
        cache = LiveSourceCacheGet("all")
        if records.Count() = 0
            if cache = invalid then cache = { channels: [] }
            OpenLiveFavoritesList(idx, cache)
        else if cache <> invalid
            OpenLiveFavoritesList(idx, cache)
        else
            RequestLiveSelection("all", "favorites", idx)
        end if
        return
    end if
    if m.liveGuideMode = "popular"
        if tile.isPopularCategory = true and m.livePreviewActive = true and m.livePreviewItem <> invalid and LCase(SafeStr(tile.popularCategory)) = LCase(SafeStr(m.liveActivePopularCategory))
            m.livePreviewHandoff = true
        end if
        if tile.isLiveSearchEntry = true
            ShowLiveChannelSearchDialog()
        else if tile.isAllChannelsEntry = true
            RequestLiveSelection("all", "allChannels", idx)
        else if tile.isPopularCategory = true
            SelectLivePopularCategory(tile, idx)
        end if
        return
    end if
    if m.liveGuideMode = "allCategories" and tile.isAllCountryEntry = true
        ShowLiveAllCountryTiles(tile)
        return
    end if
    if m.liveGuideMode = "allCategories" and tile.isAllChannelCategory = true
        SelectLiveAllChannelCategory(tile, idx)
        return
    end if
end sub

sub SelectLivePopularCategory(tile as Object, idx as Integer)
    if tile = invalid then return
    categoryId = LCase(SafeStr(tile.popularCategory))
    if categoryId = "" then return
    m.livePendingPopularCategory = categoryId
    m.liveActivePopularCategory = categoryId
    m.liveSearchProbeMode = false
    RequestLiveSelection("popular", "popularCategory", idx)
end sub

function LiveGuideCols() as Integer
    return 3
end function

' Textos del menú principal y de los submenús de Todos los canales.
sub LiveGuideApplyTexts()
    m.liveGuideTitle.text = "TV en vivo"
    if m.liveGuideMode = "allCountries"
        m.liveGuideSubtitle.text = "Elige un país para ver sus canales."
    else if m.liveGuideMode = "popular"
        m.liveGuideSubtitle.text = "Elige una opción para explorar TV en vivo."
    else if m.liveGuideMode = "allCategories"
        m.liveGuideSubtitle.text = "Elige una categoría original de las listas M3U."
    else
        m.liveGuideSubtitle.text = "Menú principal de TV."
    end if
end sub

sub LiveGuideClearFailure()
    if m.liveGuideLoadFailed <> true then return
    m.liveGuideLoadFailed = false
    LiveGuideApplyTexts()
end sub

sub ShowLivePopularTiles()
    m.liveActivePopularCategory = ""
    m.liveSearchProbeMode = false
    m.liveGuideMode = "popular"
    tiles = []
    categoryCatalog = [
        { id: "peliculas", name: "Películas", iconBucket: "cine" }
        { id: "series", name: "Series", iconBucket: "cine" }
        { id: "anime_animacion", name: "Anime/Animación", iconBucket: "cine" }
        { id: "deportes", name: "Deportes", iconBucket: "sports" }
        { id: "infantil", name: "Infantil", iconBucket: "kids" }
        { id: "documentales", name: "Documentales", iconBucket: "doc" }
        { id: "comedia", name: "Comedia y variedades", iconBucket: "otros" }
        { id: "noticias", name: "Noticias", iconBucket: "novedades" }
        { id: "musica", name: "Música", iconBucket: "otros" }
    ]
    for each category in categoryCatalog
        if not PraxiIsKids() or SafeStr(category.id) = "infantil"
            index = tiles.Count()
            iconBucket = SafeStr(category.iconBucket)
            tiles.Push({
                id: -5000 - index,
                columnId: -5000 - index,
                name: SafeStr(category.name),
                isPopularCategory: true,
                popularCategory: SafeStr(category.id),
                guideColor: LiveGuideCategoryColor(iconBucket, index),
                guideIcon: LiveGuideCategoryIcon(iconBucket)
            })
        end if
    end for
    if not PraxiIsKids()
        favoritesIndex = tiles.Count()
        tiles.Push({
            id: -5300,
            columnId: -5300,
            name: "Favoritos",
            isLiveFavoritesEntry: true,
            guideColor: LiveGuideCategoryColor("favoritos", favoritesIndex),
            guideIcon: LiveGuideCategoryIcon("favoritos")
        })
        searchIndex = tiles.Count()
        tiles.Push({
            id: -5100,
            columnId: -5100,
            name: "Búsqueda",
            isLiveSearchEntry: true,
            guideColor: LiveGuideCategoryColor("popular", searchIndex),
            guideIcon: LiveGuideCategoryIcon("popular")
        })
        allIndex = tiles.Count()
        tiles.Push({
            id: -5200,
            columnId: -5200,
            name: "Todos los canales",
            isAllChannelsEntry: true,
            guideColor: LiveGuideCategoryColor("paises", allIndex),
            guideIcon: LiveGuideCategoryIcon("paises")
        })
    end if
    m.liveGuideCategories = tiles
    m.liveGuideSelectedIndex = 0
    m.liveGuideLastCategoryIndex = 0
    m.categories = []
    m.catIdx = 0
    LiveGuideApplyTexts()
    m.liveGuideStatus.visible = false
    m.liveGuideGrid.visible = true
    RenderLiveGuideCategories()
    m.liveGuideGrid.SetFocus(true)
    StartLivePreviewForFocusedCategory()
end sub

sub ShowLiveAllCategoryTiles()
    m.liveActivePopularCategory = ""
    m.liveSearchProbeMode = false
    m.liveGuideMode = "allCategories"
    tiles = []
    sourceCategories = m.liveGuideCategoryData
    if sourceCategories = invalid then sourceCategories = []
    countryGroups = {}
    countryOrder = []
    for each country in LiveCountryCatalog()
        countryOrder.Push(country.code)
    end for
    normalTiles = []
    for each category in sourceCategories
        groupKey = LCase(SafeStr(category.id).Trim())
        countryCode = LCase(SafeStr(category.countryCode).Trim())
        if groupKey <> "" and countryCode = ""
            index = normalTiles.Count()
            normalTiles.Push({
                id: -6000 - index,
                columnId: -6000 - index,
                name: SafeStr(category.label),
                isAllChannelCategory: true,
                allChannelCategoryKey: groupKey,
                guideColor: LiveGuideCategoryColor("otros", index),
                guideIcon: ""
            })
        end if
    end for
    tiles.Push({
        id: -5900,
        columnId: -5900,
        name: "Países",
        isAllCountryEntry: true,
        allCountryOrder: countryOrder,
        allCountryGroups: countryGroups,
        guideColor: LiveGuideCategoryColor("paises", 0),
        guideIcon: ""
    })
    for each normalTile in normalTiles
        tiles.Push(normalTile)
    end for
    m.liveGuideCategories = tiles
    m.liveGuideSelectedIndex = 0
    m.categories = []
    m.catIdx = 0
    LiveGuideApplyTexts()
    m.liveGuideStatus.visible = false
    m.liveGuideGrid.visible = true
    RenderLiveGuideCategories()
    m.liveGuideGrid.SetFocus(true)
end sub

sub ShowLiveAllCountryTiles(parentTile as Object)
    if parentTile = invalid then return
    m.liveActivePopularCategory = ""
    m.liveSearchProbeMode = false
    m.liveGuideMode = "allCountries"
    tiles = []
    countryOrder = parentTile.allCountryOrder
    countryGroups = parentTile.allCountryGroups
    if countryOrder <> invalid
        for each countryCode in countryOrder
            index = tiles.Count()
            countryName = LiveCountryName(SafeStr(countryCode))
            if countryName <> ""
                groupKeys = countryGroups[SafeStr(countryCode)]
                tiles.Push({
                    id: -5800 - index,
                    columnId: -5800 - index,
                    name: countryName,
                    countryCode: SafeStr(countryCode),
                    allChannelCountryGroupKeys: groupKeys,
                    isAllCountryTile: true,
                    guideColor: LiveGuideCategoryColor("paises", index),
                    guideIcon: ""
                })
            end if
        end for
    end if
    m.liveGuideCategories = tiles
    m.liveGuideSelectedIndex = 0
    LiveGuideApplyTexts()
    m.liveGuideStatus.visible = false
    m.liveGuideGrid.visible = true
    RenderLiveGuideCategories()
    m.liveGuideGrid.SetFocus(true)
end sub

sub SelectLiveAllChannelCountry(tile as Object, idx as Integer)
    if tile = invalid then return
    countryCode = LCase(SafeStr(tile.countryCode).Trim())
    if not LiveCountryIsKnown(countryCode) then return
    RequestLiveSelection(countryCode, "country", idx)
end sub

sub SelectLiveAllChannelCategory(tile as Object, idx as Integer)
    if tile = invalid then return
    groupKey = LCase(SafeStr(tile.allChannelCategoryKey).Trim())
    if groupKey = "" then return
    cache = LiveSourceCacheGet("all")
    if cache = invalid then return
    m.liveSearchProbeMode = false
    m.liveActivePopularCategory = ""
    m.allPortalLiveChannels = cache.channels
    m.liveChannelsByCategory = cache.byCategory
    m.liveChannelsById = cache.byId
    m.categories = [{
        id: groupKey,
        label: SafeStr(tile.name),
        isLocalAllChannels: true,
        groupKey: groupKey
    }]
    m.catIdx = 0
    m.liveEntryTitle.text = "Cargando canales..."
    m.liveEntrySubtitle.text = "Estamos cargando el contenido, por favor espera."
    ShowLiveEntryOverlay()
    OpenLiveChannelList(SafeStr(tile.name), idx)
end sub

' Abre una tarjeta: si su fuente ya está en memoria se abre al instante; si no, se descarga primero.
sub RequestLiveSelection(sourceKey as String, kind as String, idx as Integer)
    if sourceKey = "" then return
    m.livePendingSource = sourceKey
    m.livePendingKind = kind
    m.livePendingIdx = idx
    m.liveGuideLoadFailed = false
    if kind = "popular"
        m.liveEntryTitle.text = "Buscando canales populares"
        m.liveEntrySubtitle.text = "Estamos cargando el contenido, por favor espera."
    else if kind = "allChannels"
        m.liveEntryTitle.text = "Cargando todos los canales"
        m.liveEntrySubtitle.text = "Estamos cargando el contenido, por favor espera."
    else if kind = "favorites"
        m.liveEntryTitle.text = "Cargando Favoritos de TV"
        m.liveEntrySubtitle.text = "Estamos cargando el contenido, por favor espera."
    else if kind = "liveSearch"
        m.liveEntryTitle.text = "Preparando la búsqueda"
        m.liveEntrySubtitle.text = "Estamos cargando el contenido, por favor espera."
    else
        m.liveEntryTitle.text = "Cargando canales..."
        m.liveEntrySubtitle.text = "Estamos cargando el contenido, por favor espera."
    end if
    ' Mostrarlo en cada entrada, también cuando la fuente ya está en caché.
    ShowLiveEntryOverlay()
    if LiveSourceCacheFresh(sourceKey)
        OpenLivePendingSelection()
        return
    end if
    StartLiveLocalTask(sourceKey)
end sub

' Activa la fuente pendiente y abre su lista; cada país usa su M3U exclusiva.
sub OpenLivePendingSelection()
    ' Las listas mantienen el aviso hasta el primer lote validado; los menús lo retiran al quedar listos.
    ' Solo la búsqueda usa el modo de búsqueda; cualquier otra apertura lo desactiva.
    if m.livePendingKind <> "liveSearch" then m.liveSearchProbeMode = false
    cache = m.liveSourceCache[m.livePendingSource]
    if cache = invalid
        HideLiveEntryOverlay("fuente")
        return
    end if
    m.allPortalLiveChannels = cache.channels
    m.liveChannelsByCategory = cache.byCategory
    m.liveChannelsById = cache.byId
    m.liveLocalLoaded = true
    idx = m.livePendingIdx
    if m.livePendingKind = "popular"
        HideLiveEntryOverlay("categorias listas")
        m.categories = []
        m.catIdx = 0
        ShowLivePopularTiles()
        return
    else if m.livePendingKind = "popularCategory"
        categoryId = LCase(SafeStr(m.livePendingPopularCategory))
        channels = cache.byCategory[categoryId]
        if channels = invalid then channels = []
        m.liveSearchProbeMode = false
        m.liveActivePopularCategory = categoryId
        m.allPortalLiveChannels = channels
        m.categories = []
        m.catIdx = 0
        title = categoryId
        for each tile in m.liveGuideCategories
            if tile.isPopularCategory = true and LCase(SafeStr(tile.popularCategory)) = categoryId
                title = SafeStr(tile.name)
                exit for
            end if
        end for
        OpenLiveChannelList(title, idx)
        return
    else if m.livePendingKind = "allChannels"
        HideLiveEntryOverlay("categorias listas")
        m.liveGuideCategoryData = cache.categories
        ShowLiveAllCategoryTiles()
        return
    else if m.livePendingKind = "country"
        m.liveSearchProbeMode = false
        m.liveActivePopularCategory = ""
        m.categories = []
        m.catIdx = 0
        OpenLiveChannelList(LiveCountryName(m.livePendingSource), idx)
        return
    else if m.livePendingKind = "favorites"
        OpenLiveFavoritesList(idx, cache)
        return
    else if m.livePendingKind = "liveSearch"
        m.liveSearchProbeMode = true
        m.liveActivePopularCategory = ""
        m.categories = []
        m.catIdx = 0
        OpenLiveChannelList("Resultados: " + SafeStr(m.lastLiveSearch), idx)
        return
    else
        return
    end if
    OpenLiveChannelList(title, idx)
end sub

' Guarda los catálogos generales y conserva una caché independiente por cada país.
sub LiveGuideStoreSource(sourceKey as String, result as Object)
    if sourceKey = "" then return
    if m.liveSourceCache = invalid then m.liveSourceCache = {}
    toDelete = []
    for each key in m.liveSourceCache
        if key <> "spa" and key <> "popular" and key <> "all" and not LiveCountryIsKnown(key) and key <> sourceKey then toDelete.Push(key)
    end for
    for each key in toDelete
        m.liveSourceCache.Delete(key)
    end for
    byCategory = {}
    byId = {}
    if result.channelIndexes <> invalid
        if result.channelIndexes.byCategory <> invalid then byCategory = result.channelIndexes.byCategory
        if result.channelIndexes.byId <> invalid then byId = result.channelIndexes.byId
    end if
    channels = result.channels
    if channels = invalid then channels = []
    categories = result.categories
    if categories = invalid then categories = []
    m.liveSourceCache[sourceKey] = { channels: channels, byCategory: byCategory, byId: byId, categories: categories, fetchedAt: CreateObject("roDateTime").AsSeconds() }
    if sourceKey = "spa" or sourceKey = "all" then m.liveGuideCategoryData = categories
end sub

' Caché de fuentes en memoria: vale 6 horas mientras la app esté abierta.
function LiveSourceCacheFresh(sourceKey as String) as Boolean
    return LiveSourceCacheGet(sourceKey) <> invalid
end function

function LiveSourceCacheGet(sourceKey as String) as Object
    if m.liveSourceCache = invalid or not m.liveSourceCache.DoesExist(sourceKey) then return invalid
    entry = m.liveSourceCache[sourceKey]
    if entry = invalid or entry.fetchedAt = invalid then return invalid
    if CreateObject("roDateTime").AsSeconds() - entry.fetchedAt < 21600 then return entry
    return invalid
end function

' Fallo al cargar una tarjeta: el mosaico queda visible y OK reintenta la misma tarjeta.
sub ShowLiveSourceFailed(reason as String)
    HideLiveEntryOverlay(reason)
    m.liveGuideLoadFailed = true
    m.liveGuideStatus.visible = false
    m.liveGuideSubtitle.text = "No se pudo cargar esta sección. OK: Reintentar"
    m.liveGuideGrid.visible = true
    m.liveGuideGrid.SetFocus(true)
    PraxiProviderLog("TV", "TV FUENTE: fallo, motivo=" + reason)
end sub

' Abre la lista de canales de la tarjeta elegida (la fuente ya está cargada).
sub OpenLiveChannelList(title as String, idx as Integer)
    preservePreview = (m.livePreviewHandoff = true and m.player <> invalid and m.player.visible = true)
    m.livePreviewHandoff = false
    if preservePreview
        m.livePreviewPreserveOnProbe = true
        m.livePreviewAwaitingList = true
        m.livePreviewActive = false
        m.liveAutoplayPending = false
        m.player.displayMode = "embedded"
    end if
    m.liveGuideContentNode = CreateObject("roSGNode", "ContentNode")
    m.liveGuideLoadMoreNode = invalid
    if m.liveGuideContentNode = invalid
        m.liveGuideStatus.text = "No se pudo preparar la parrilla de canales."
        m.liveGuideStatus.visible = true
        return
    end if
    m.liveGuideChannelKeys = {}
    m.liveGuideSelectedIndex = idx
    m.liveCatCursor = idx
    m.savedLiveCatIdx = idx
    m.liveGuideGenreSelected = true
    m.region = "liveList"
    m.liveGuideRoot.visible = false
    m.gridArea.visible = false
    m.liveGuideBackHint.visible = false
    m.items = []
    m.gridIdx = 0
    m.rowOffset = 0
    m.gridState = "loading"
    m.liveListGroup = invalid
    m.liveLoadingTileNode = invalid
    m.liveGuideListFocusPending = true
    if m.liveTvScreen <> invalid
        m.liveTvScreen.content = m.liveGuideContentNode
        m.liveTvScreen.selectedIndex = 0
        if not preservePreview
            m.liveTvScreen.channelName = ""
            m.liveTvScreen.statusText = ""
            m.liveTvScreen.isFullscreen = false
        else
            m.liveTvScreen.channelName = SafeStr(m.player.channelName)
            m.liveTvScreen.playerState = SafeStr(m.player.state)
            m.liveTvScreen.statusText = ""
        end if
        m.liveTvScreen.favoritesMode = (m.liveFavoritesMode = true)
        if m.liveFavoritesEditorOverlay = invalid then m.liveFavoritesEditorOverlay = m.liveTvScreen.FindNode("favoritesEditorOverlay")
        if m.liveFavoritesEditorList = invalid then m.liveFavoritesEditorList = m.liveTvScreen.FindNode("favoritesEditorList")
        helpText = ""
        if m.liveFavoritesMode = true
            helpText = "Se muestran los canales disponibles en este momento."
        else if SafeStr(m.liveActivePopularCategory) <> ""
            helpText = "Canales populares de esta categoría. Consulta más en TV en vivo → Todos los canales."
        end if
        m.liveTvScreen.helpText = helpText
        m.liveTvScreen.visible = true
        ' Con el aviso de una lista fija visible, la lista queda oculta hasta que el aviso se quite.
        if m.liveEntryOverlay <> invalid and m.liveEntryOverlay.visible = true then m.liveTvScreen.visible = false
    end if
    m.liveTuneTitle.text = "Sintonizando " + title + "..."
    m.liveTuneSubtitle.text = "Estamos cargando el contenido, por favor espera."
    m.liveTuneOverlay.visible = false
    RenderHeader()
    StartLiveChannelProbe(false)
end sub

function TvGuideContext() as Boolean
    if m.liveGuideActive <> true then return false
    if m.liveGuideGenreSelected <> true then return false
    if m.liveTvScreen = invalid then return false
    return true
end function

sub TvFocusList()
    m.region = "liveList"
    if m.liveTvScreen = invalid then return
    m.liveTvScreen.focusTarget = "list"
    listNode = m.liveTvScreen.FindNode("channelList")
    if listNode <> invalid then listNode.SetFocus(true)
end sub

sub TvFocusVideo()
    m.region = "liveVideo"
    if m.liveTvScreen = invalid then return
    m.liveTvScreen.focusTarget = "video"
    videoContainer = m.liveTvScreen.FindNode("videoContainer")
    if videoContainer <> invalid then videoContainer.SetFocus(true)
end sub

sub TvAfterPlayerClosed()
    m.liveFullscreen = false
    m.content.visible = false

    msg = SafeStr(m.tvStatusMessage)
    m.tvStatusMessage = ""
    if m.liveTvScreen <> invalid
        ' ResetLiveTvState borra el contenido al ocultar la pantalla; se restaura la lista guardada.
        if m.liveGuideContentNode <> invalid
            m.liveTvScreen.content = m.liveGuideContentNode
            if m.gridIdx >= 0 and m.gridIdx < m.liveGuideContentNode.GetChildCount()
                selectedIndex = m.gridIdx
                if m.liveFavoritesMode = true and m.liveFavoritesHeaderIndex >= 0 and m.gridIdx >= m.liveFavoritesHeaderIndex
                    selectedIndex = m.gridIdx + 1
                end if
                m.liveTvScreen.selectedIndex = selectedIndex
            end if
        end if
        m.liveTvScreen.visible = true
        m.liveTvScreen.isFullscreen = false
        m.liveTvScreen.playerState = "stopped"
        m.liveTvScreen.statusText = msg
    end if
    TvFocusList()
end sub

sub ReturnToLiveGuide()
    if m.player.visible and not m.liveFullscreen then ClosePlayer()
    if m.liveTvScreen <> invalid then m.liveTvScreen.visible = false
    StopLivePreview()
    StopLiveChannelProbe()
    m.liveFavoritesMode = false
    if m.liveTvScreen <> invalid
        m.liveTvScreen.favoritesMode = false
        m.liveTvScreen.helpText = ""
    end if
    if m.liveGuideMode = "popular"
        cache = invalid
        cache = LiveSourceCacheGet("popular")
        if cache <> invalid
            m.allPortalLiveChannels = cache.channels
            m.liveChannelsByCategory = cache.byCategory
            m.liveChannelsById = cache.byId
        end if
        m.categories = []
        m.catIdx = 0
    end if
    m.liveSearchProbeMode = false
    m.liveGuideGenreSelected = false
    m.region = "guide"
    m.items = []
    m.gridState = "ready"
    m.gridArea.visible = false
    m.liveGuideRoot.visible = true
    m.liveGuideGrid.visible = true
    m.liveGuideBackHint.visible = false
    m.liveGuideStatus.visible = false
    RenderHeader()
    LiveGuideApplyTexts()
    RenderLiveGuideCategories()
    m.liveGuideGrid.SetFocus(true)
end sub

sub CancelLiveGuideLocalTask()
    StopLiveLocalWatchdog()
    if m.liveLocalTask <> invalid
        m.liveGuideCancelledTask = m.liveLocalTask
        m.liveLocalTask.cancelRequested = true
        m.liveLocalTask.control = "STOP"
        m.liveLocalTask = invalid
    end if
end sub

sub ExitLiveGuideToMenu()
    m.liveFavoritesMode = false
    if m.liveTvScreen <> invalid
        m.liveTvScreen.favoritesMode = false
        m.liveTvScreen.helpText = ""
    end if
    StopLivePreview()
    StopLiveChannelProbe()
    CancelLiveGuideLocalTask()
    HideLiveEntryOverlay("back")
    m.liveGuideActive = false
    m.liveGuideGenreSelected = false
    if m.liveGuideRoot <> invalid then m.liveGuideRoot.visible = false
    if m.liveTuneOverlay <> invalid then m.liveTuneOverlay.visible = false
    if m.liveLoadingCard <> invalid then m.liveLoadingCard.visible = false
    if m.liveGuideBackHint <> invalid then m.liveGuideBackHint.visible = false
    m.gridArea.visible = true
    m.catRow.visible = true
    m.items = []
    m.categories = []
    m.gridState = "empty"
    m.region = "nav"
    m.pendingEnter = false
    m.navCursor = m.navIdx
    m.menuVisible = false
    if m.menu <> invalid then m.menu.visible = false
    ResetLiveScreenForMenu()
    SyncMenuVisibility()
    if m.menuHintLabel <> invalid then m.menuHintLabel.visible = true
end sub

sub AppendLiveGuideContentNode(channel as Object)
    if m.liveGuideContentNode = invalid or channel = invalid then return
    node = CreateObject("roSGNode", "ContentNode")
    if node = invalid then return
    node.title = SafeStr(channel.name)
    node.hdPosterUrl = FirstImageUrl(channel)
    node.shortDescriptionLine1 = "EN VIVO"
    LiveGuideQueueNode(node)
end sub


function LiveChannelsForCurrentCategory() as Object
    out = []
    if m.allPortalLiveChannels = invalid then return out
    if m.liveSearchProbeMode
        q = LCase(SafeStr(m.lastLiveSearch).Trim())
        if q = "" then return out
        for each ch in m.allPortalLiveChannels
            if not IsLocked(ch) and Instr(1, LCase(SafeStr(ch.name)), q) > 0 then out.Push(ch)
        end for
        return out
    end if
    if m.categories.Count() = 0 or m.catIdx < 0 or m.catIdx >= m.categories.Count()
        return m.allPortalLiveChannels
    end if
    cat = m.categories[m.catIdx]
    if cat.isLocalAllChannels = true
        groupKey = LCase(SafeStr(cat.groupKey))
        if m.liveChannelsByCategory <> invalid
            indexedChannels = m.liveChannelsByCategory[groupKey]
            if indexedChannels <> invalid then return indexedChannels
        end if
        for each ch in m.allPortalLiveChannels
            if not IsLocked(ch) and LCase(SafeStr(ch.categoryName)) = groupKey then out.Push(ch)
        end for
        return out
    end if
    if cat.isLiveSearchCat = true
        q = LCase(SafeStr(m.lastLiveSearch).Trim())
        if q = "" then return out
        for each ch in m.allPortalLiveChannels
            if not IsLocked(ch) and Instr(1, LCase(SafeStr(ch.name)), q) > 0 then out.Push(ch)
        end for
        return out
    end if
    return m.allPortalLiveChannels
end function

sub RenderLiveCategories()
    m.catRow.visible = true
    if m.categories.Count() = 0 then return
    widths = []
    cursor = m.catIdx
    if m.region = "cats" then cursor = m.liveCatCursor
    for i = 0 to m.categories.Count() - 1
        w = TextW(SafeStr(m.categories[i].name), 32) + 56
        if w < 180 then w = 180
        if w > 460 then w = 460
        widths.Push(w)
    end for
    shift = 0
    endX = 0
    for i = 0 to cursor
        endX = endX + widths[i] + 20
    end for
    if endX > 1740 then shift = 1740 - endX
    x = shift
    for i = 0 to m.categories.Count() - 1
        w = widths[i]
        if x + w > -40 and x < 1800
            chip = m.catRow.CreateChild("Group")
            chip.translation = [x, 0]
            focused = (m.region = "cats" and i = m.liveCatCursor)
            selected = (i = m.catIdx)
            bg = chip.CreateChild("Rectangle")
            bg.width = w : bg.height = 84
            bg.color = Tern(focused, "0x173F42FF", Tern(selected, "0x0D242AFF", "0x0D242AFF"))
            edge = chip.CreateChild("Rectangle")
            edge.width = w : edge.height = 3
            edge.color = Tern(focused or selected, "0x7FD1C7FF", "0x1D4E52FF")
            label = chip.CreateChild("Label")
            label.text = SafeStr(m.categories[i].name)
            label.font = ThemeFont(32, true)
            label.color = Tern(focused or selected, "0xF8F5EEFF", "0xCFE3DFFF")
            label.translation = [18, 0]
            label.width = w - 36 : label.height = 84
            label.horizAlign = "center" : label.vertAlign = "center"
        end if
        x = x + w + 20
    end for
end sub

sub CalculateFullPanelWidth(mode as String)
    widthKey = "sections"
    if mode = "channels" and m.catIdx >= 0 and m.catIdx < m.categories.Count()
        widthKey = "channels:" + GetCatId(m.categories[m.catIdx]).ToStr()
    end if
    if widthKey = m.fullPanelWidthKey then return
    widest = 0
    if mode = "channels"
        for each entry in m.items
            w = TextW(SafeStr(entry.name), 17)
            if w > widest then widest = w
        end for
        m.fullPanelWidth = widest + 196
        if m.catIdx >= 0 and m.catIdx < m.categories.Count()
            headingWidth = TextW(UCase(SafeStr(m.categories[m.catIdx].name)), 25) + 60
            if headingWidth > m.fullPanelWidth then m.fullPanelWidth = headingWidth
        end if
        if m.fullPanelWidth < 460 then m.fullPanelWidth = 460
        if m.fullPanelWidth > 650 then m.fullPanelWidth = 650
    else
        for each entry in m.categories
            w = TextW(SafeStr(entry.name), 17)
            if w > widest then widest = w
        end for
        m.fullPanelWidth = widest + 112
        if m.fullPanelWidth < 390 then m.fullPanelWidth = 390
        if m.fullPanelWidth > 540 then m.fullPanelWidth = 540
    end if
    m.fullPanelWidthKey = widthKey
end sub

sub RenderFullLivePanel()
    if m.NAV = invalid then return
    if m.navIdx < 0 then return
    if m.navIdx >= m.NAV.Count() then return
    m.liveCatOverlay.RemoveChildren(m.liveCatOverlay.GetChildren(-1, 0))
    if m.fullPanelMode = ""
        m.liveCatOverlay.visible = false
        return
    end if
    m.liveCatOverlay.visible = true
    PANEL_X = 80
    PANEL_Y = 54
    PANEL_W = m.fullPanelWidth
    PANEL_H = 972
    ROW_X = 100
    ROW_W = PANEL_W - 40
    shade = m.liveCatOverlay.CreateChild("Rectangle")
    shade.width = 1920 : shade.height = 1080 : shade.color = "0x00000066"
    panel = m.liveCatOverlay.CreateChild("Rectangle")
    panel.translation = [PANEL_X, PANEL_Y] : panel.width = PANEL_W : panel.height = PANEL_H : panel.color = "0x3B2A27F2"
    borderTop = m.liveCatOverlay.CreateChild("Rectangle")
    borderTop.translation = [PANEL_X, PANEL_Y] : borderTop.width = PANEL_W : borderTop.height = 2 : borderTop.color = "0x3B2A27FF"
    accent = m.liveCatOverlay.CreateChild("Rectangle")
    accent.translation = [PANEL_X, PANEL_Y] : accent.width = 5 : accent.height = PANEL_H : accent.color = THEME_ACCENT()
    eyebrow = m.liveCatOverlay.CreateChild("Label")
    eyebrow.translation = [ROW_X, 98] : eyebrow.width = ROW_W : eyebrow.height = 26
    eyebrow.font = ThemeFont(16, true) : eyebrow.color = THEME_ACCENT_LT()
    eyebrow.text = "PRAXI · TV EN VIVO"
    title = m.liveCatOverlay.CreateChild("Label")
    title.translation = [ROW_X, 126] : title.width = ROW_W : title.height = 44
    title.font = ThemeFont(25, true) : title.color = THEME_TEXT()
    title.ellipsisText = "..."
    if m.fullPanelMode = "channels" and m.catIdx >= 0 and m.catIdx < m.categories.Count()
        title.text = UCase(SafeStr(m.categories[m.catIdx].name))
    else
        title.text = "CATEGORÍAS"
    end if
    if m.fullPanelMode = "loading"
        title.text = "Cargando canales…"
        return
    end if
    source = m.categories
    if m.fullPanelMode = "channels" then source = m.items
    if source.Count() = 0
        emptyMsg = m.liveCatOverlay.CreateChild("Label")
        emptyMsg.translation = [ROW_X, 230] : emptyMsg.width = ROW_W : emptyMsg.height = 100
        emptyMsg.wrap = true : emptyMsg.font = ThemeFont(20, false) : emptyMsg.color = THEME_MUTED()
        emptyMsg.text = "No hay canales disponibles en esta categoría."
        helpEmpty = m.liveCatOverlay.CreateChild("Label")
        helpEmpty.translation = [ROW_X, 956] : helpEmpty.width = ROW_W : helpEmpty.height = 26
        helpEmpty.font = ThemeFont(17, false) : helpEmpty.color = THEME_MUTED()
        helpEmpty.text = "Atrás · Cerrar"
        return
    end if
    VISIBLE = 9
    startI = m.fullPanelCursor - Int(VISIBLE / 2)
    if startI < 0 then startI = 0
    maxStart = source.Count() - VISIBLE
    if maxStart < 0 then maxStart = 0
    if startI > maxStart then startI = maxStart
    lastI = startI + VISIBLE - 1
    if lastI > source.Count() - 1 then lastI = source.Count() - 1
    if lastI < startI then return
    for i = startI to lastI
        entry = source[i]
        row = m.liveCatOverlay.CreateChild("Group")
        row.translation = [ROW_X, 194 + (i - startI) * 74]
        focusedRow = (i = m.fullPanelCursor)
        mainW = Tern(m.fullPanelMode = "channels", ROW_W - 64, ROW_W)
        bg = row.CreateChild("Rectangle")
        bg.width = mainW : bg.height = 64
        active = (m.fullPanelMode = "channels" and i = m.gridIdx)
        if focusedRow
            bg.color = THEME_ACCENT()
        else if active
            bg.color = "0x3B2A27FF"
        else
            bg.color = "0x3B2A27EB"
        end if
        marker = row.CreateChild("Rectangle")
        marker.width = 4 : marker.height = 64
        marker.color = Tern(active and not focusedRow, THEME_ACCENT_LT(), "0x00000000")
        xText = 22
        if m.fullPanelMode = "channels"
            logo = row.CreateChild("Poster")
            logo.uri = FirstImageUrl(entry) : logo.translation = [14, 9]
            logo.width = 56 : logo.height = 46 : logo.loadDisplayMode = "scaleToFit"
            xText = 82
        else
            dot = row.CreateChild("Rectangle")
            dot.translation = [18, 27] : dot.width = 8 : dot.height = 8
            dot.color = Tern(focusedRow, "0xFFFFFFFF", THEME_ACCENT())
            xText = 46
        end if
        textWidth = mainW - xText - 14
        if m.fullPanelMode = "categories" then textWidth = textWidth - 42
        needsScroll = (m.fullPanelMode = "channels" and focusedRow and TextW(SafeStr(entry.name), 17) > textWidth)
        if needsScroll
            label = row.CreateChild("ScrollingLabel")
            label.text = SafeStr(entry.name) : label.translation = [xText, 0]
            label.maxWidth = textWidth : label.height = 64 : label.vertAlign = "center"
            label.scrollSpeed = 48 : label.repeatCount = -1
            label.font = ThemeFont(20, true) : label.color = "0xFFFFFFFF"
        else
            label = row.CreateChild("Label")
            label.text = SafeStr(entry.name) : label.translation = [xText, 0]
            label.width = textWidth : label.height = 64 : label.vertAlign = "center"
            label.ellipsisText = "..." : label.font = ThemeFont(20, focusedRow)
            label.color = "0xFFFFFFFF"
        end if
        if m.fullPanelMode = "categories" and IsCatAdult(entry)
            lockBadge = row.CreateChild("Label")
            lockBadge.text = "+18" : lockBadge.translation = [ROW_W - 54, 0] : lockBadge.width = 48 : lockBadge.height = 64
            lockBadge.vertAlign = "center" : lockBadge.horizAlign = "center"
            lockBadge.font = ThemeFont(18, true) : lockBadge.color = THEME_GOLD()
        else if m.fullPanelMode = "categories"
            arrow = row.CreateChild("Label")
            arrow.text = ">" : arrow.translation = [ROW_W - 36, 0] : arrow.width = 28 : arrow.height = 64
            arrow.vertAlign = "center" : arrow.horizAlign = "center"
            arrow.font = ThemeFont(20, true) : arrow.color = Tern(focusedRow, "0xFFFFFFFF", THEME_MUTED())
        end if
    end for
    help = m.liveCatOverlay.CreateChild("Label")
    help.translation = [ROW_X, 958] : help.width = ROW_W : help.height = 26
    help.font = ThemeFont(17, false) : help.color = THEME_MUTED()
    if m.fullPanelMode = "channels"
        help.text = "OK Ver  ·  Atrás Categorías"
    else
        help.text = "OK Abrir carpeta  ·  Atrás Cerrar"
    end if
end sub

sub OpenFullLivePanel()
    RecoveryCancel()
    if m.items.Count() > 0
        m.fullPanelMode = "channels"
        CalculateFullPanelWidth("channels")
        m.fullPanelCursor = m.gridIdx
        if m.fullPanelCursor < 0 or m.fullPanelCursor >= m.items.Count() then m.fullPanelCursor = 0
    else
        m.fullPanelMode = "categories"
        CalculateFullPanelWidth("categories")
        m.fullPanelCursor = m.catIdx
    end if
    m.fullPanelWaiting = false
    RenderFullLivePanel()
    if m.fullPanelSlide <> invalid then m.fullPanelSlide.control = "start"
end sub

sub CloseFullLivePanel()
    m.fullPanelMode = ""
    m.fullPanelWaiting = false
    RenderFullLivePanel()
end sub

sub FullCategoryLoaded()
    if not m.fullPanelWaiting or not HasCurrentCategory() then return
    m.fullPanelWaiting = false
    m.fullPanelMode = "channels"
    CalculateFullPanelWidth("channels")
    m.fullPanelCursor = 0
    key = GetCatId(m.categories[m.catIdx]).ToStr()
    if m.fullPanelPositions[key] <> invalid then m.fullPanelCursor = m.fullPanelPositions[key]
    if m.fullPanelCursor < 0 or m.fullPanelCursor >= m.items.Count() then m.fullPanelCursor = 0
    RenderFullLivePanel()
end sub
