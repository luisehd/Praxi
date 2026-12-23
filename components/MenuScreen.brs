sub init()
    m.tiles = m.top.FindNode("tiles")
    m.tileRows = m.top.FindNode("tileRows")
    m.spotlight = m.top.FindNode("spotlight")
    m.spotImage = m.top.FindNode("spotImage")
    m.spotGradient = m.top.FindNode("spotGradient")
    m.spotLabel = m.top.FindNode("spotLabel")
    m.spotLabelOutline = m.top.FindNode("spotLabelOutline")
    m.spotHaloOuter = m.top.FindNode("spotHaloOuter")
    m.spotHaloMiddle = m.top.FindNode("spotHaloMiddle")
    m.spotHaloInner = m.top.FindNode("spotHaloInner")
    m.spotBorder = m.top.FindNode("spotBorder")
    m.spotHaloFallback = m.top.FindNode("spotHaloFallback")
    m.spotFade = m.top.FindNode("spotFadeIn")
    m.scrollAnim = m.top.FindNode("scrollAnim")
    m.scrollInterp = m.top.FindNode("scrollInterp")
    m.profileName = m.top.FindNode("profileName")
    m.hint = m.top.FindNode("hint")
    ' Geometría (build 239): dos columnas de tarjetas 4:1; origen de la cuadrícula dentro de la ventana con margen de 6 px.
    m.cols = 2
    m.visibleRows = 3
    m.tileW = 863
    m.tileH = 216
    m.gapX = 34
    m.gapY = 24
    m.originX = 6
    m.originY = 0
    m.tileRadius = 27
    m.effectsSupported = DetectMenuEffects()
    m.spotGradientRect = invalid
    m.spotLabelOutlineLabels = []
    BuildSpotLabelOutline()
    if m.effectsSupported
        m.spotImage.shaderCompatible = true
        fxHaloOuter = m.spotlight.CreateChild("Effect")
        fxHaloOuter.borderRadius = [39]
        m.spotHaloOuter.effect = fxHaloOuter
        fxHaloMiddle = m.spotlight.CreateChild("Effect")
        fxHaloMiddle.borderRadius = [36]
        m.spotHaloMiddle.effect = fxHaloMiddle
        fxHaloInner = m.spotlight.CreateChild("Effect")
        fxHaloInner.borderRadius = [33]
        m.spotHaloInner.effect = fxHaloInner
        fxSpotBorder = m.spotlight.CreateChild("Effect")
        fxSpotBorder.borderRadius = [29]
        m.spotBorder.effect = fxSpotBorder
        m.spotHaloFallback.visible = false
    else
        m.spotHaloOuter.visible = false
        m.spotHaloMiddle.visible = false
        m.spotHaloInner.visible = false
        m.spotBorder.visible = false
        m.spotHaloFallback.visible = true
        BuildSpotHaloFallback()
    end if
    m.cursor = 0
    m.isKidsMenu = false
    m.tileNodes = []
    m.items = []
    m.builtKey = ""
    m.spotIndex = -1
    m.firstRow = 0
    BuildSpotGradient()
    m.top.ObserveField("items", "OnItemsSet")
    m.top.ObserveField("cursorId", "OnCursorSet")
    ' El menú reutiliza sus accesos entre visitas: el nombre del perfil se relee cada vez que aparece.
    m.top.ObserveField("visible", "OnMenuVisible")
end sub

sub OnMenuVisible(event as Object)
    if event.GetData() = true then UpdateProfileBlock()
end sub

sub OnItemsSet(event as Object)
    list = event.GetData()
    if list = invalid then list = []
    m.items = list
    m.cursor = 0
    m.isKidsMenu = PraxiIsKids()
    UpdateProfileBlock()
    ' Reconstruir los accesos solo cuando cambian; al volver al menú basta con restablecer el foco.
    key = ItemsKey(m.items, m.isKidsMenu)
    if key = m.builtKey
        RefreshTileFocus()
        return
    end if
    m.builtKey = key
    BuildTiles()
end sub

function ItemsKey(items as Object, kids as Boolean) as String
    key = Tern(kids, "kids|", "adult|")
    for each it in items
        key = key + SafeText(it.id) + "|"
    end for
    return key
end function

sub OnCursorSet(event as Object)
    wanted = event.GetData()
    m.cursor = 0
    for i = 0 to m.items.Count() - 1
        if m.items[i].id = wanted
            m.cursor = i
            exit for
        end if
    end for
    RefreshTileFocus()
end sub

' Perfil activo abajo a la izquierda: avatar y nombre reales; el nombre queda centrado con el avatar.
sub UpdateProfileBlock()
    if m.profileName = invalid then return
    activeId = PraxiProfileActiveId()
    profile = invalid
    if activeId <> "" then profile = PraxiProfileRead(activeId)
    name = ""
    if profile <> invalid then name = SafeText(profile.name)
    if name = ""
        g = GetGlobalAA()
        if g <> invalid then name = SafeText(g.praxiProfileName)
    end if
    m.profileName.text = name
end sub

' Posiciones dentro de la cuadrícula (el contenedor tiles se desplaza verticalmente).
function TileX(i as Integer) as Integer
    return (i mod m.cols) * (m.tileW + m.gapX)
end function

function TileY(i as Integer) as Integer
    return Int(i / m.cols) * (m.tileH + m.gapY)
end function

sub BuildTiles()
    m.tileRows.RemoveChildren(m.tileRows.GetChildren(-1, 0))
    m.tileNodes = []
    m.spotIndex = -1
    m.firstRow = 0
    m.scrollAnim.control = "stop"
    m.tiles.translation = [m.originX, m.originY]
    n = m.items.Count()
    if n = 0
        RefreshTileFocus()
        return
    end if

    for i = 0 to n - 1
        it = m.items[i]
        t = m.tileRows.CreateChild("Group")
        t.translation = [TileX(i), TileY(i)]

        bgRects = []
        fxRadius = invalid
        fxGradient = invalid
        if m.effectsSupported
            fxRadius = t.CreateChild("Effect")
            fxRadius.borderRadius = [m.tileRadius]
            fxGradient = t.CreateChild("Effect")
            ConfigureSpotGradientEffect(fxGradient)

            bg = t.CreateChild("Rectangle")
            bg.width = m.tileW
            bg.height = m.tileH
            bg.color = THEME_SURFACE()
            bg.effect = fxRadius
            bgRects.Push(bg)
        else
            bgRects = CreateRoundedFallback(t, m.tileW, m.tileH, m.tileRadius)
        end if

        lbl = t.CreateChild("Label")
        lbl.text = SafeText(it.label)
        lbl.font = ThemeFont(48, true)
        lbl.translation = [36, 0]
        lbl.width = m.tileW - 72
        lbl.height = m.tileH
        lbl.vertAlign = "center"
        m.tileNodes.Push({ bgRects: bgRects, lbl: lbl, fxRadius: fxRadius, fxGradient: fxGradient })

    end for
    RefreshTileFocus()
end sub

sub RefreshTileFocus()
    focusIndex = -1
    for i = 0 to m.tileNodes.Count() - 1
        tn = m.tileNodes[i]
        focused = (i = m.cursor)
        if focused then focusIndex = i
        ' Build 247: sin máscara de alfa; las tarjetas usan THEME_SURFACE opaco y el texto THEME_MUTED.
        ' Build 248: no seleccionadas, 25 % más oscuras (color base x 0.75); la enfocada conserva THEME_SURFACE.
        tileColor = Tern(focused, "0x173F42FF", "0x112F32FF")
        for each bgRect in tn.bgRects
            bgRect.color = tileColor
        end for
        tn.lbl.visible = not focused
        tn.lbl.color = Tern(focused, THEME_MUTED(), "0x8B9E9BFF")
    end for

    if focusIndex >= 0
        ShowSpotlight(focusIndex)
        ScrollToRow(Int(focusIndex / m.cols))
    else
        HideSpotlight()
    end if
    UpdateMenuHint()
end sub

' Desplazamiento suave con foco centrado: la fila enfocada queda en la posición central de la ventana
' siempre que existan filas a ambos lados (misma fórmula que el selector de perfiles).
sub ScrollToRow(row as Integer)
    total = Int((m.items.Count() + m.cols - 1) / m.cols)
    maxFirst = total - m.visibleRows
    if maxFirst < 0 then maxFirst = 0
    first = row - 1
    if first > maxFirst then first = maxFirst
    if first < 0 then first = 0
    if first = m.firstRow then return
    m.firstRow = first
    from = m.tiles.translation
    target = [m.originX, m.originY - first * (m.tileH + m.gapY)]
    m.scrollAnim.control = "stop"
    m.scrollInterp.keyValue = [from, target]
    m.scrollAnim.control = "start"
end sub

' Resaltado: imagen de la tarjeta enfocada con fundido de 0.5 s; se mueve con la cuadrícula.
sub ShowSpotlight(i as Integer)
    it = m.items[i]
    tn = m.tileNodes[i]
    if m.spotIndex = i
        m.spotlight.visible = true
        return
    end if

    m.spotFade.control = "stop"
    m.spotlight.opacity = 0
    m.spotlight.translation = [TileX(i), TileY(i)]
    m.spotLabel.text = SafeText(it.label)
    SetMenuTextOutline(m.spotLabelOutlineLabels, SafeText(it.label))

    if m.effectsSupported
        m.spotImage.translation = [0, 0]
        m.spotImage.width = m.tileW
        m.spotImage.height = m.tileH
        m.spotImage.effect = tn.fxRadius
        m.spotGradientRect.effect = tn.fxGradient
    else
        ' Fallback sin shader: el Poster queda 8 px dentro del contorno de tiras redondeadas.
        m.spotImage.translation = [8, 8]
        m.spotImage.width = m.tileW - 16
        m.spotImage.height = m.tileH - 16
    end if

    ' shaderCompatible y effect se asignan antes de uri para que el bitmap se decodifique para shader.
    m.spotImage.uri = MenuImageFor(SafeText(it.id))
    m.spotIndex = i
    m.spotlight.visible = true
    ' Imagen, degradado, texto, marco y halo comparten la misma opacidad animada.
    m.spotFade.control = "start"
end sub

sub HideSpotlight()
    m.spotFade.control = "stop"
    m.spotlight.visible = false
    m.spotIndex = -1
end sub

' Contorno del nombre enfocado: ocho copias a 1 px, igual que en ProfileScreen.
' Las etiquetas viven dentro de spotlight y comparten su fundido de 0.50 s.
sub BuildSpotLabelOutline()
    if m.spotLabelOutline = invalid then return
    m.spotLabelOutline.RemoveChildren(m.spotLabelOutline.GetChildren(-1, 0))
    offsets = [[-1, -1], [0, -1], [1, -1], [-1, 0], [1, 0], [-1, 1], [0, 1], [1, 1]]
    for each offset in offsets
        outlineLabel = m.spotLabelOutline.CreateChild("Label")
        outlineLabel.translation = [offset[0], offset[1]]
        outlineLabel.width = 480 : outlineLabel.height = 216
        outlineLabel.horizAlign = "left" : outlineLabel.vertAlign = "center"
        outlineLabel.color = "0x0D242AFF" : outlineLabel.font = ThemeFont(48, true)
        m.spotLabelOutlineLabels.Push(outlineLabel)
    end for
end sub

sub SetMenuTextOutline(outlineLabels as Object, labelText as String)
    for each outlineLabel in outlineLabels
        outlineLabel.text = labelText
    end for
end sub

' Imágenes entregadas por el usuario (ZIP de build 238); se usan tal cual, sin crear nuevas.
function MenuImageFor(id as String) as String
    if id = "search" then return "pkg:/images/menu/busqueda.jpg"
    if id = "framextv" then return "pkg:/images/menu/peliculas.jpg"
    if id = "fxseries" then return "pkg:/images/menu/series.jpg"
    if id = "anime" then return "pkg:/images/menu/anime.jpg"
    if id = "lacartoons" then return "pkg:/images/menu/infantil.jpg"
    if id = "vivo" then return "pkg:/images/menu/tv_en_vivo.jpg"
    if id = "youtube" then return "pkg:/images/menu/youtube.jpg"
    if id = "history" then return "pkg:/images/menu/historial.jpg"
    if id = "switch" then return "pkg:/images/menu/perfiles.jpg"
    return ""
end function

' El gradiente usa un único Rectangle con Effect cuando la GPU lo admite.
' En el fallback conserva las 96 franjas originales, dentro del margen de seguridad de 8 px.
sub BuildSpotHaloFallback()
    m.spotHaloFallback.RemoveChildren(m.spotHaloFallback.GetChildren(-1, 0))
    AddSpotHaloShape(-12, -12, m.tileW + 24, m.tileH + 24, m.tileRadius + 12, "0xA6FFF210")
    AddSpotHaloShape(-9, -9, m.tileW + 18, m.tileH + 18, m.tileRadius + 9, "0xA6FFF224")
    AddSpotHaloShape(-6, -6, m.tileW + 12, m.tileH + 12, m.tileRadius + 6, "0xA6FFF240")
    ' En fallback, la imagen se inseta 8 px y el marco queda a 2 px de su contorno.
    AddSpotHaloShape(6, 6, m.tileW - 12, m.tileH - 12, m.tileRadius - 6, "0x7FD1C7CC")
end sub

sub AddSpotHaloShape(x as Integer, y as Integer, width as Integer, height as Integer, radius as Integer, color as String)
    shape = m.spotHaloFallback.CreateChild("Group")
    shape.translation = [x, y]
    pieces = CreateRoundedFallback(shape, width, height, radius)
    for each piece in pieces
        piece.color = color
    end for
end sub

sub BuildSpotGradient()
    m.spotGradient.RemoveChildren(m.spotGradient.GetChildren(-1, 0))
    m.spotGradientRect = invalid

    if m.effectsSupported
        m.spotGradientRect = m.spotGradient.CreateChild("Rectangle")
        m.spotGradientRect.translation = [0, 0]
        m.spotGradientRect.width = m.tileW
        m.spotGradientRect.height = m.tileH
        m.spotGradientRect.color = "0x00000000"
        return
    end if

    n = 96
    stripW = 6
    for i = 0 to n - 1
        t = (i + 0.5) / n
        a = 1.0
        if t > 0.25 then a = 1.0 - ((t - 0.25) / 0.75) ^ 1.6
        r = m.spotGradient.CreateChild("Rectangle")
        r.translation = [8 + i * stripW, 8]
        r.width = stripW + 1
        r.height = m.tileH - 16
        r.color = THEME_SURFACE2()
        r.opacity = a
    end for
end sub

' Un Effect independiente conserva las esquinas redondeadas y el degradado de la capa.
sub ConfigureSpotGradientEffect(fx as Object)
    fx.borderRadius = [m.tileRadius]
    fx.gradientStyle = "linear"
    fx.gradientAngle = 90
    fx.gradientColors = ["0x1D4E52EB", "0x1D4E52EB", "0x1D4E52DE", "0x1D4E52C2", "0x1D4E529D", "0x1D4E5270", "0x1D4E523B", "0x1D4E5200"]
    fx.gradientStops = [0.0, 0.167, 0.251, 0.334, 0.418, 0.501, 0.585, 0.669]
    fx.gradientFillContent = true
    fx.gradientFillBorder = false
end sub

' Fallback geométrico: tiras horizontales de 1 px forman un rectángulo redondeado.
' Los nodos se crean una sola vez al construir cada tarjeta y solo cambia su color al mover el foco.
function CreateRoundedFallback(parent as Object, width as Integer, height as Integer, radius as Integer) as Object
    pieces = []

    center = parent.CreateChild("Rectangle")
    center.translation = [0, radius]
    center.width = width
    center.height = height - (radius * 2)
    center.color = "0x112F32FF"
    pieces.Push(center)

    for y = 0 to radius - 1
        inset = Int(radius - Sqr((radius * radius) - ((radius - y) * (radius - y))))
        if inset < 0 then inset = 0
        stripWidth = width - (inset * 2)

        top = parent.CreateChild("Rectangle")
        top.translation = [inset, y]
        top.width = stripWidth
        top.height = 1
        top.color = "0x112F32FF"
        pieces.Push(top)

        bottom = parent.CreateChild("Rectangle")
        bottom.translation = [inset, height - 1 - y]
        bottom.width = stripWidth
        bottom.height = 1
        bottom.color = "0x112F32FF"
        pieces.Push(bottom)
    end for

    return pieces
end function

' Comprueba una vez la disponibilidad real de Effect en este dispositivo.
function DetectMenuEffects() as Boolean
    fx = CreateObject("roSGNode", "Effect")
    supported = false
    if fx <> invalid
        supported = (fx.supported = true)
    end if
    print "PRAXI EFFECT supported="; supported
    return supported
end function

sub UpdateMenuHint()
    if m.hint = invalid then return
    hint = []
    hint = AppendProfileHint(hint, "OK : Abrir")
    hint = AppendProfileHint(hint, "asterisco : Ajustes")
    RenderProfileHint(m.hint, hint, 1920, 44, 48, 30)
end sub

function SafeText(v as Dynamic) as String
    if v = invalid then return ""
    return v.ToStr()
end function

function onKeyEvent(key as String, press as Boolean) as Boolean
    if not press then return false
    if key = "back"
        return true
    else if key = "options"
        m.top.pickId = "settings"
        return true
    end if

    n = m.items.Count()
    if n = 0 then return false
    cols = m.cols
    i = m.cursor

    if key = "left"
        if (i mod cols) > 0 then m.cursor = i - 1
        RefreshTileFocus()
        return true
    else if key = "right"
        if (i mod cols) < (cols - 1) and i + 1 < n then m.cursor = i + 1
        RefreshTileFocus()
        return true
    else if key = "up"
        if i - cols >= 0 then m.cursor = i - cols
        RefreshTileFocus()
        return true
    else if key = "down"
        if i + cols < n then m.cursor = i + cols
        RefreshTileFocus()
        return true
    else if key = "OK"
        m.top.pickId = SafeText(m.items[m.cursor].id)
        return true
    end if
    return false
end function
