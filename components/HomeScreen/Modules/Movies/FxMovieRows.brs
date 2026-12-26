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
    rows.Push({ title: "Géneros", items: FxGenreTiles() })
    if SafeStr(m.fxGenreQid) <> ""
        rows.Push(FxGenreRow())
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
        if it.isGenre = true or it.isStatus = true
            lbl = tile.CreateChild("Label")
            lbl.translation = [20, 20]
            lbl.width = w - 40
            lbl.height = h - 40
            lbl.font = ThemeFont(40, true)
            lbl.color = THEME_TEXT()
            lbl.wrap = true
            lbl.horizAlign = "center"
            lbl.vertAlign = "center"
            lbl.text = SafeStr(it.name)
        else
            img = tile.CreateChild("Poster")
            posterUri = SafeStr(it._historyPoster)
            if posterUri = "" then posterUri = PosterImageUrl(it, w)
            SetRemotePoster(img, w, h, posterUri)
        end if
        m.fxTiles[rowIdx.ToStr() + "_" + c.ToStr()] = { group: tile, ring: ring }
    end for
end sub

' Dibuja hero y filas desde la fila enfocada hacia abajo (máximo dos filas en pantalla).
sub FxRenderRows()
    if m.fxSwapping = true then return
    if m.gridArea = invalid then return
    FxRowsEnsure()
    rows = m.fxRows
    m.gridArea.RemoveChildren(m.gridArea.GetChildren(-1, 0))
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
    if it.isGenre = true
        FxToggleGenre(SafeStr(it.qid), SafeStr(it.name))
        return
    end if
    if it.isStatus = true then return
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

' Géneros de Wikidata (P136). IDs no verificados desde este entorno: si alguno no existe, su fila muestra «Sin coincidencias».
function FxGenreOptions() as Object
    return [
        { name: "Acción", qid: "Q188473" },
        { name: "Aventura", qid: "Q319221" },
        { name: "Comedia", qid: "Q48758" },
        { name: "Drama", qid: "Q130232" },
        { name: "Terror", qid: "Q200092" },
        { name: "Suspenso", qid: "Q1140752" },
        { name: "Animación", qid: "Q202866" },
        { name: "Ciencia ficción", qid: "Q24925" }
    ]
end function

' Elemento sin póster para las filas de género y estados. Tiene los mismos campos que un título para hero y foco.
function FxSpecialTile(label as String, kind as String, qid as String, synopsis as String) as Object
    return {
        name: label,
        cleanTitle: label,
        id: kind + "_" + qid,
        releaseYear: "",
        synopsis: synopsis,
        posterUrl: "",
        showPosterUrl: "",
        backdropUrl: "",
        qid: qid,
        isGenre: (kind = "genre"),
        isStatus: (kind = "status")
    }
end function

function FxGenreTiles() as Object
    out = []
    for each g in FxGenreOptions()
        out.Push(FxSpecialTile(g.name, "genre", g.qid, "Toca OK para filtrar por este género"))
    end for
    return out
end function

' Normaliza un título para comparar con Wikidata: minúsculas, sin acentos ni signos.
function FxRowsNorm(s as String) as String
    t = LCase(s)
    t = CreateObject("roRegex", "\([^)]*\)|\[[^\]]*\]", "").ReplaceAll(t, "")
    t = CreateObject("roRegex", "[áàâä]", "").ReplaceAll(t, "a")
    t = CreateObject("roRegex", "[éèêë]", "").ReplaceAll(t, "e")
    t = CreateObject("roRegex", "[íìîï]", "").ReplaceAll(t, "i")
    t = CreateObject("roRegex", "[óòôö]", "").ReplaceAll(t, "o")
    t = CreateObject("roRegex", "[úùûü]", "").ReplaceAll(t, "u")
    t = CreateObject("roRegex", "ñ", "").ReplaceAll(t, "n")
    t = CreateObject("roRegex", "ç", "").ReplaceAll(t, "c")
    return CreateObject("roRegex", "[^a-z0-9]", "").ReplaceAll(t, "")
end function

' Títulos del catálogo que coinciden con las claves de Wikidata. Los que no coinciden se ocultan en la fila de género.
function FxGenreMatches(keys as Object) as Object
    exact = {}
    byTitle = {}
    for each k in keys
        exact[k] = true
        parts = k.Split("|")
        if parts.Count() > 0 then byTitle[parts[0]] = true
    end for
    out = []
    items = m.items
    if items = invalid then items = []
    for each it in items
        if FxRowsAllowed(it)
            t = FxRowsNorm(SafeStr(it.cleanTitle))
            if t = "" then t = FxRowsNorm(SafeStr(it.name))
            y = FxRowsYear(it)
            ys = ""
            if y > 0 then ys = y.ToStr()
            hit = false
            if ys <> ""
                hit = (exact[t + "|" + ys] = true) or (exact[t + "|"] = true)
            else
                hit = (byTitle[t] = true)
            end if
            if hit then out.Push(it)
        end if
    end for
    return FxRowsSortByYear(out)
end function

' Fila de género activa: títulos coincidentes, o un estado mientras carga o si no hay datos.
function FxGenreRow() as Object
    qid = SafeStr(m.fxGenreQid)
    title = "Género: " + SafeStr(m.fxGenreName)
    if m.fxGenreCache = invalid then m.fxGenreCache = {}
    entry = m.fxGenreCache[qid]
    if entry = invalid
        return { title: title, items: [FxSpecialTile("Cargando género…", "status", "", "")] }
    end if
    if entry.ok <> true
        return { title: title, items: [FxSpecialTile("Sin datos de género disponibles", "status", "", "")] }
    end if
    matches = FxGenreMatches(entry.keys)
    if matches.Count() = 0
        return { title: title, items: [FxSpecialTile("Sin coincidencias en el catálogo", "status", "", "")] }
    end if
    return { title: title, items: FxRowsHead(matches, 30) }
end function

sub FxToggleGenre(qid as String, name as String)
    if SafeStr(m.fxGenreQid) = qid
        m.fxGenreQid = ""
        m.fxGenreName = ""
    else
        m.fxGenreQid = qid
        m.fxGenreName = name
        if m.fxGenreCache = invalid then m.fxGenreCache = {}
        if m.fxGenreCache[qid] = invalid then FxStartGenreTask(qid)
    end if
    m.fxRowsKey = ""
    FxRenderRows()
end sub

sub FxStartGenreTask(qid as String)
    if m.fxGenreTask <> invalid
        m.fxGenreTask.unobserveField("result")
        m.fxGenreTask.control = "stop"
    end if
    m.fxGenreTask = CreateObject("roSGNode", "WikidataGenreTask")
    m.fxGenreTask.ObserveField("result", "FxOnGenreResult")
    m.fxGenreTask.qid = qid
    m.fxGenreTask.control = "RUN"
end sub

sub FxOnGenreResult()
    if m.fxGenreTask = invalid then return
    res = m.fxGenreTask.result
    if res = invalid then return
    if m.fxGenreCache = invalid then m.fxGenreCache = {}
    m.fxGenreCache[SafeStr(res.qid)] = { ok: res.ok, keys: res.keys }
    if SafeStr(m.fxGenreQid) = SafeStr(res.qid) and FxIsMovies()
        m.fxRowsKey = ""
        FxRenderRows()
    end if
end sub
