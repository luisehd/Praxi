' FxMovieRows.brs
' Vista de filas de Películas (diseño tipo streaming): hero superior y filas horizontales.
' Medidas según reglas §6 y §23: carátula 330 x 495 px, cinco por página, separación 22 px.
' Coordenadas absolutas dentro de gridArea (translation [0,0] en esta sección).
' Las filas referencian títulos de m.items; «Continuar viendo» usa el historial del perfil.

function FxRowsTileW() as Integer
    return 330
end function

function FxRowsTileH() as Integer
    return 495
end function

function FxRowsGap() as Integer
    return 22
end function

function FxRowsPerPage() as Integer
    return 5
end function

function FxRowsX0() as Integer
    return 80
end function

function FxRowsHeroY() as Integer
    return 216
end function

function FxRowsHeroH() as Integer
    return 214
end function

function FxRowsTopY() as Integer
    return 466
end function

function FxRowsPitch() as Integer
    return 571
end function

' Un título no es accesible para perfiles sin desbloquear; la regla de adultos se mantiene.
function FxRowsAllowed(it as Object) as Boolean
    if it = invalid then return false
    if m.adultUnlocked = true then return true
    return not IsLocked(it)
end function

function FxRowsYear(it as Object) as Integer
    return Int(Val(SafeStr(it.releaseYear)))
end function

function FxRowsHead(list as Object, n as Integer) as Object
    out = []
    for i = 0 to n - 1
        if i > list.Count() - 1 then exit for
        out.Push(list[i])
    end for
    return out
end function

' Orden descendente por año de estreno. Selección simple: la lista es corta y se calcula una vez por cambio de catálogo.
function FxRowsSortByYear(list as Object) as Object
    out = []
    for each it in list
        out.Push(it)
    end for
    n = out.Count()
    for i = 0 to n - 2
        best = i
        for j = i + 1 to n - 1
            if FxRowsYear(out[j]) > FxRowsYear(out[best]) then best = j
        end for
        if best <> i
            tmp = out[i]
            out[i] = out[best]
            out[best] = tmp
        end if
    end for
    return out
end function

function FxRowsHistoryMovies() as Object
    cont = []
    for each h in HistoryItems()
        if SafeStr(h._historyKind) = "vod" and SafeStr(h.kind) <> "series" and FxRowsAllowed(h)
            cont.Push(h)
        end if
    end for
    return cont
end function

' Reconstruye las filas solo cuando cambia el catálogo o el historial.
sub FxRowsEnsure()
    items = m.items
    if items = invalid then items = []
    cont = FxRowsHistoryMovies()
    firstId = ""
    if items.Count() > 0 then firstId = SafeStr(items[0].id)
    key = items.Count().ToStr() + "|" + cont.Count().ToStr() + "|" + firstId
    if m.fxRows <> invalid and m.fxRowsKey = key then return
    allowed = []
    for each it in items
        if FxRowsAllowed(it) then allowed.Push(it)
    end for
    recent = FxRowsSortByYear(allowed)
    rows = []
    if cont.Count() > 0
        rows.Push({ title: "Continuar viendo", items: FxRowsHead(cont, 20) })
    end if
    if recent.Count() > 0
        rows.Push({ title: "Nuevos lanzamientos", items: FxRowsHead(recent, 30) })
    end if
    if allowed.Count() > 0
        rows.Push({ title: "Destacados", items: FxRowsHead(allowed, 30) })
    end if
    m.fxRows = rows
    m.fxRowsKey = key
end sub

function FxRowFocusedItem() as Dynamic
    if m.fxRows = invalid or m.fxRowFocus = invalid then return invalid
    if m.fxRowFocus.r < 0 or m.fxRowFocus.r >= m.fxRows.Count() then return invalid
    items = m.fxRows[m.fxRowFocus.r].items
    if m.fxRowFocus.c < 0 or m.fxRowFocus.c >= items.Count() then return invalid
    return items[m.fxRowFocus.c]
end function

function FxRowsBackdropUrl(it as Object) as String
    u = SafeStr(it.backdropUrl)
    if u = "" then u = FirstImageUrl(it)
    return u
end function

sub FxRenderHero(it as Object)
    x = FxRowsX0()
    y = FxRowsHeroY()
    w = 1760
    h = FxRowsHeroH()
    art = m.gridArea.CreateChild("Poster")
    art.translation = [x, y]
    art.width = w
    art.height = h
    art.loadWidth = w
    art.loadHeight = h
    art.loadDisplayMode = "scaleToZoom"
    art.uri = FxRowsBackdropUrl(it)
    art.opacity = 0.6
    shade = m.gridArea.CreateChild("Rectangle")
    shade.translation = [x, y]
    shade.width = w
    shade.height = h
    shade.color = "0x0D242AB8"
    title = m.gridArea.CreateChild("Label")
    title.translation = [x + 28, y + 24]
    title.width = 1200
    title.height = 56
    title.font = ThemeFont(44, true)
    title.color = THEME_TEXT()
    title.text = SafeStr(it.name)
    title.ellipsisText = "..."
    synopsis = m.gridArea.CreateChild("Label")
    synopsis.translation = [x + 28, y + 96]
    synopsis.width = 1100
    synopsis.height = 96
    synopsis.font = ThemeFont(22, false)
    synopsis.color = THEME_MUTED()
    synopsis.wrap = true
    synopsis.maxLines = 3
    synopsis.text = SafeStr(it.synopsis)
    m.fxHeroArt = art
    m.fxHeroTitle = title
    m.fxHeroSynopsis = synopsis
end sub

sub FxRenderRowTiles(rowIdx as Integer, page as Integer, y as Integer)
    items = m.fxRows[rowIdx].items
    startIdx = page * FxRowsPerPage()
    lastIdx = startIdx + FxRowsPerPage() - 1
    if lastIdx > items.Count() - 1 then lastIdx = items.Count() - 1
    w = FxRowsTileW()
    h = FxRowsTileH()
    stepX = w + FxRowsGap()
    for c = startIdx to lastIdx
        it = items[c]
        k = c - startIdx
        tile = m.gridArea.CreateChild("Group")
        tile.translation = [FxRowsX0() + k * stepX, y]
        tile.scaleRotateCenter = [w / 2.0, h / 2.0]
        ring = tile.CreateChild("Rectangle")
        ring.width = w + 12
        ring.height = h + 12
        ring.translation = [-6, -6]
        ring.color = THEME_ACCENT()
        ring.visible = false
        base = tile.CreateChild("Rectangle")
        base.width = w
        base.height = h
        base.color = THEME_SURFACE()
        img = tile.CreateChild("Poster")
        posterUri = SafeStr(it._historyPoster)
        if posterUri = "" then posterUri = PosterImageUrl(it, w)
        SetRemotePoster(img, w, h, posterUri)
        m.fxTiles[rowIdx.ToStr() + "_" + c.ToStr()] = { group: tile, ring: ring }
    end for
end sub

' Dibuja hero y filas desde la fila enfocada hacia abajo (máximo dos filas en pantalla).
sub FxRenderRows()
    if m.fxSwapping = true then return
    if m.gridArea = invalid then return
    FxRowsEnsure()
    rows = m.fxRows
    m.fxTiles = {}
    FxClearTweens()
    if m.fxRowFocus = invalid then m.fxRowFocus = { r: 0, c: 0 }
    if rows.Count() = 0
        m.fxHeroTitle = invalid
        return
    end if
    if m.fxRowFocus.r < 0 or m.fxRowFocus.r >= rows.Count()
        m.fxRowFocus = { r: 0, c: 0 }
    end if
    r = m.fxRowFocus.r
    if m.fxRowFocus.c < 0 or m.fxRowFocus.c >= rows[r].items.Count() then m.fxRowFocus.c = 0
    FxRenderHero(rows[r].items[m.fxRowFocus.c])
    y = FxRowsTopY()
    last = r + 1
    if last > rows.Count() - 1 then last = rows.Count() - 1
    for i = r to last
        ttl = m.gridArea.CreateChild("Label")
        ttl.translation = [FxRowsX0(), y]
        ttl.width = 1000
        ttl.height = 40
        ttl.font = ThemeFont(26, true)
        ttl.color = THEME_TEXT()
        ttl.text = SafeStr(rows[i].title)
        page = 0
        if i = r then page = Int(m.fxRowFocus.c / FxRowsPerPage())
        FxRenderRowTiles(i, page, y + 46)
        y = y + FxRowsPitch()
    end for
    FxApplyRowsFocus()
end sub

' Aplica foco, escala 1.06 (0.50 s, outCubic) y actualiza el hero con el título enfocado.
sub FxApplyRowsFocus()
    if not FxIsMovies() then return
    if m.fxTiles <> invalid
        fk = ""
        if m.region = "grid" and m.fxRowFocus <> invalid
            fk = m.fxRowFocus.r.ToStr() + "_" + m.fxRowFocus.c.ToStr()
        end if
        for each key in m.fxTiles
            tile = m.fxTiles[key]
            focused = (key = fk)
            tile.ring.visible = focused
            FxTweenTo(tile.group, Tern(focused, FxFocusScale(), 1.0))
        end for
    end if
    FxSetFieldFocus(m.region = "fxsearch")
    it = FxRowFocusedItem()
    if it <> invalid and m.fxHeroTitle <> invalid
        m.fxHeroTitle.text = SafeStr(it.name)
        m.fxHeroSynopsis.text = SafeStr(it.synopsis)
        m.fxHeroArt.uri = FxRowsBackdropUrl(it)
    end if
end sub

sub FxMoveRows(d as String)
    FxRowsEnsure()
    rows = m.fxRows
    if m.fxRowFocus = invalid then m.fxRowFocus = { r: 0, c: 0 }
    if rows.Count() = 0
        if d = "left" then MoveBack()
        if d = "up"
            m.region = "fxsearch"
            m.top.SetFocus(true)
            FxApplyFocus()
        end if
        return
    end if
    r = m.fxRowFocus.r
    c = m.fxRowFocus.c
    prevR = r
    prevPage = Int(c / FxRowsPerPage())
    if d = "left"
        if c > 0
            c = c - 1
        else
            MoveBack()
            return
        end if
    else if d = "right"
        if c < rows[r].items.Count() - 1 then c = c + 1
    else if d = "up"
        if r > 0
            r = r - 1
            if c > rows[r].items.Count() - 1 then c = rows[r].items.Count() - 1
        else
            m.region = "fxsearch"
            m.top.SetFocus(true)
            FxApplyFocus()
            return
        end if
    else if d = "down"
        if r < rows.Count() - 1
            r = r + 1
            if c > rows[r].items.Count() - 1 then c = rows[r].items.Count() - 1
        end if
    end if
    if r = prevR and c = m.fxRowFocus.c then return
    m.fxRowFocus = { r: r, c: c }
    if r <> prevR or Int(c / FxRowsPerPage()) <> prevPage
        FxRenderRows()
    else
        FxApplyRowsFocus()
    end if
end sub

' OK abre el título enfocado con el mismo flujo de OpenItem, usando una lista temporal de un elemento.
sub FxOpenRowItem()
    it = FxRowFocusedItem()
    if it = invalid then return
    savedItems = m.items
    savedIdx = m.gridIdx
    m.fxSwapping = true
    m.items = [it]
    m.gridIdx = 0
    OpenItem(0)
    m.items = savedItems
    m.gridIdx = savedIdx
    m.fxSwapping = false
end sub
