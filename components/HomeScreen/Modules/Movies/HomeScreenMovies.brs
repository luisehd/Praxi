' Módulo HomeScreen: Películas: búsqueda, filas, foco y animaciones.
' Comparte el contexto m del componente HomeScreen; no es un componente SceneGraph autónomo.

' ---------- Películas (build 302): campo de búsqueda, foco animado y caché de opciones ----------
function FxIsMovies()
    if m.NAV = invalid then return false
    if m.navIdx < 0 then return false
    if m.navIdx >= m.NAV.Count() then return false
    return (m.NAV[m.navIdx].id = "framextv")
end function

function FxFocusScale()
    return 1.06
end function

function FxFocusMs()
    return 500.0
end function

function FxNowMs()
    if m.fxClock = invalid then m.fxClock = CreateObject("roTimespan")
    return m.fxClock.TotalMilliseconds()
end function

function FxNowSeconds()
    dt = CreateObject("roDateTime")
    return dt.AsSeconds()
end function

function FxNodeScale(node as Object)
    sc = node.scale
    if sc = invalid then return 1.0
    return sc[0]
end function

' Transición de escala outCubic de 0.50 s. Siempre parte de la escala actual del nodo,
' así que una pulsación nueva redirige la transición sin saltos.
sub FxTweenTo(node as Object, target)
    if node = invalid then return
    startScale = FxNodeScale(node)
    kept = []
    for each tw in m.fxTweens
        if not tw.node.isSameNode(node) then kept.Push(tw)
    end for
    delta = startScale - target
    if delta < 0 then delta = -delta
    if delta < 0.001
        node.scale = [target, target]
        m.fxTweens = kept
        if kept.Count() = 0 and m.fxScaleTimer <> invalid then m.fxScaleTimer.control = "stop"
        return
    end if
    kept.Push({ node: node, startScale: startScale, endScale: target, t0: FxNowMs() })
    m.fxTweens = kept
    if m.fxScaleTimer <> invalid then m.fxScaleTimer.control = "start"
end sub

sub OnFxScaleTick(event as Object)
    if m.fxClock = invalid then return
    now = FxNowMs()
    kept = []
    for each tw in m.fxTweens
        p = (now - tw.t0) / FxFocusMs()
        s = tw.endScale
        if p < 1.0
            q = 1.0 - p
            s = tw.startScale + (tw.endScale - tw.startScale) * (1.0 - q * q * q)
            kept.Push(tw)
        end if
        tw.node.scale = [s, s]
    end for
    m.fxTweens = kept
    if kept.Count() = 0 and m.fxScaleTimer <> invalid then m.fxScaleTimer.control = "stop"
end sub

sub FxClearTweens()
    m.fxTweens = []
    if m.fxScaleTimer <> invalid then m.fxScaleTimer.control = "stop"
end sub

sub FxSetFieldFocus(focused as Boolean)
    if m.fxSearchField = invalid then return
    if m.fxSearchPillIdle <> invalid then m.fxSearchPillIdle.visible = (focused = false)
    if m.fxSearchPillFocus <> invalid then m.fxSearchPillFocus.visible = focused
    if m.fxSearchLabel <> invalid
        m.fxSearchLabel.color = Tern(focused, THEME_TEXT(), THEME_MUTED())
    end if
    FxTweenTo(m.fxSearchField, Tern(focused, FxFocusScale(), 1.0))
end sub

' Aplica el foco actual a las carátulas y al campo sin reconstruir la cuadrícula.
sub FxApplyFocus()
    if not FxIsMovies() then return
    FxApplyRowsFocus()
end sub

sub FxMoveFromSearchField(d as String)
    if d = "down" and m.gridState = "ready"
        m.region = "grid"
        FxApplyFocus()
        FocusContentGrid()
    else if d = "left"
        MoveBack()
    end if
end sub

sub OpenFxSearchFromMovies()
    if m.gridState = "ready" and m.items <> invalid and m.items.Count() > 0
        m.fxSnap = { items: m.items, vodTotal: m.vodTotal, vodPage: m.vodPage, gridIdx: m.gridIdx, rowOffset: m.rowOffset }
    else
        m.fxSnap = invalid
    end if
    StopHdCatalogTask()
    m.vodLoadingMore = false
    m.fxReturnToMovies = true
    OpenSearchScreen()
    if m.section <> "search"
        m.fxReturnToMovies = false
        m.fxSnap = invalid
        if m.gridState = "loading" then LoadItemsForCurrentCategory()
    end if
end sub

' Al cerrar Buscar abierto desde Películas se vuelve a la misma cuadrícula, no a la pantalla principal.
sub FxRestoreMoviesAfterSearch()
    idx = NavIndexOf("framextv")
    if idx < 0
        m.top.SetFocus(true)
        m.region = "grid"
        MoveBack()
        return
    end if
    snap = m.fxSnap
    m.fxSnap = invalid
    m.navIdx = idx
    m.navCursor = idx
    m.section = "framextv"
    m.categories = m.FRAMEXTV_MOVIES
    m.catIdx = 0
    m.seriesMode = false
    m.region = "fxsearch"
    m.top.SetFocus(true)
    SyncMenuVisibility()
    RenderHeader()
    RenderCategories()
    if snap <> invalid
        m.items = snap.items
        m.vodTotal = snap.vodTotal
        m.vodPage = snap.vodPage
        m.vodLoadingMore = false
        m.gridIdx = snap.gridIdx
        m.rowOffset = snap.rowOffset
        m.gridState = "ready"
        RenderGrid()
        FxApplyFocus()
    else
        LoadItemsForCurrentCategory()
        FxApplyFocus()
    end if
end sub

sub FxRenderMovieBackdrop(g as Object)
    backdrop = g.CreateChild("Poster")
    SetRemotePoster(backdrop, 1920, 1080, PosterImageUrl(m.vodDetailItem, 360))
    backdrop.loadDisplayMode = "scaleToZoom"
    backdrop.opacity = 0.35
    shade = g.CreateChild("Rectangle")
    shade.width = 1920 : shade.height = 1080
    shade.color = "0x0D242AE0"
end sub

sub InitializeHomeScreenMoviesState()
    m.fxTiles = {}
    m.fxTweens = []
    m.fxClock = invalid
    m.fxSnap = invalid
    m.fxReturnToMovies = false
    m.framextvMovieProviderStartIndex = 0
    m.MOVIES_GENRES = [
        { name: "Catálogo completo", tag: "" }
    ]
    m.FRAMEXTV_MOVIES = [
        { name: "Películas", tag: "__FX_MOV__", isTmdbDiscover: true, tmdbMode: "framextv_movies", tmdbGenre: "", forceKind: "movie" }
    ]
    m.FRAMEXTV_SERIES = [
        { name: "Series", tag: "__FX_SER__", isTmdbDiscover: true, tmdbMode: "framextv_series", tmdbGenre: "", forceKind: "series" }
    ]
end sub
