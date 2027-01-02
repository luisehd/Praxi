' Filas de Inicio y Biblioteca con dos posiciones fijas (build 581).
' Arriba, la fila con el foco en tarjetas grandes; abajo, un asomo de la fila siguiente en tarjetas pequeñas.
' Las filas no se desplazan ni se animan: al subir o bajar, cada posición cambia su contenido de inmediato.
' Izquierda y derecha mueven el foco dentro de la fila visible; cada fila recuerda su última tarjeta.
' La pantalla lee rowItemFocused y rowItemSelected con índices [fila, tarjeta], como en un RowList normal.

sub init()
    m.topList = m.top.FindNode("slotTop")
    m.peekList = m.top.FindNode("slotPeek")
    m.index = 0
    m.cols = []
    m.topKey = ""
    m.top.focusTarget = m.topList
    m.topList.ObserveField("rowItemFocused", "OnSlotTopFocused")
    m.topList.ObserveField("rowItemSelected", "OnSlotTopSelected")
end sub

' Contenido nuevo: la pantalla empieza en la primera fila.
sub OnSlotsContent()
    m.index = 0
    m.cols = []
    InvSlotsRefresh()
end sub

' Redibuja las dos posiciones con el contenido actual. Se llama tras filas nuevas, paginación o regreso a la pantalla.
sub InvSlotsRefresh()
    total = InvSlotsCount()
    if total = 0
        m.topKey = ""
        m.topList.content = invalid
        m.peekList.content = invalid
        return
    end if
    if m.index >= total then m.index = total - 1
    if m.index < 0 then m.index = 0
    InvSlotsShowTop()
    InvSlotsShowPeek()
end sub

function InvSlotsCount() as Integer
    if m.top.content = invalid then return 0
    return m.top.content.GetChildCount()
end function

' Posición de arriba: se rehace solo si cambió la fila o su número de tarjetas. Restaura la tarjeta recordada.
sub InvSlotsShowTop()
    fila = m.top.content.GetChild(m.index)
    clave = m.index.ToStr() + ":" + fila.GetChildCount().ToStr()
    if clave = m.topKey then return
    m.topKey = clave
    m.topList.content = InvSlotsCopy(fila, 1.35)
    col = InvSlotsCol(m.index)
    if col < 0 or col >= fila.GetChildCount() then col = 0
    m.topList.jumpToRowItem = [0, col]
end sub

' Posición de abajo: la fila siguiente, con zoom 1.0.
sub InvSlotsShowPeek()
    if m.index + 1 >= InvSlotsCount()
        m.peekList.content = invalid
        return
    end if
    m.peekList.content = InvSlotsCopy(m.top.content.GetChild(m.index + 1), 1.0)
end sub

' Copia de una fila para mostrarla en una posición. La posición fija el zoom de sus tarjetas; el contenido original no cambia.
function InvSlotsCopy(fila as Object, zoom as Float) as Object
    copia = fila.Clone(true)
    for j = 0 to copia.GetChildCount() - 1
        copia.GetChild(j).zoomFactor = zoom
    end for
    raiz = CreateObject("roSGNode", "ContentNode")
    raiz.AppendChild(copia)
    return raiz
end function

function InvSlotsCol(fila as Integer) as Integer
    if fila < m.cols.Count() then return m.cols[fila]
    return 0
end function

sub InvSlotsSetCol(fila as Integer, col as Integer)
    while m.cols.Count() <= fila
        m.cols.Push(0)
    end while
    m.cols[fila] = col
end sub

' Arriba y abajo cambian de fila. RowList de una sola fila no consume estas teclas, así que llegan aquí.
' En los extremos devuelve false para que la pantalla use la tecla (menú de pestañas, etc.).
function onKeyEvent(key as String, press as Boolean) as Boolean
    if press <> true then return false
    if key <> "up" and key <> "down" then return false
    total = InvSlotsCount()
    destino = m.index
    if key = "down" then destino = m.index + 1
    if key = "up" then destino = m.index - 1
    if total = 0 or destino < 0 or destino >= total then return false
    foco = m.topList.rowItemFocused
    if type(foco) = "roArray" and foco.Count() >= 2 then InvSlotsSetCol(m.index, foco[1])
    m.index = destino
    InvSlotsRefresh()
    return true
end function

' Publica la fila actual y la tarjeta con el foco. Si la posición se rehace, la tarjeta es la restaurada.
sub OnSlotTopFocused()
    foco = m.topList.rowItemFocused
    if type(foco) <> "roArray" or foco.Count() < 2 then return
    m.top.rowItemFocused = [m.index, foco[1]]
end sub

sub OnSlotTopSelected()
    sel = m.topList.rowItemSelected
    if type(sel) <> "roArray" or sel.Count() < 2 then return
    m.top.rowItemSelected = [m.index, sel[1]]
end sub
