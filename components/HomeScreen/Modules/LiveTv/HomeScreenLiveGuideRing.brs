' Carrusel circular de categorías de TV en vivo.
' Geometría, tarjetas, overlay y estado de vista previa no disponible.
' Comparte el contexto m de HomeScreen.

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

sub LiveRingPreviewFailed(categoryId as String)
    StopLivePreview()
    HideLiveEntryOverlay("vista previa no disponible")
    m.liveGuidePreviewFailedId = categoryId
    RebuildLiveRingOverlay(m.liveRingFocus, true)
end sub
