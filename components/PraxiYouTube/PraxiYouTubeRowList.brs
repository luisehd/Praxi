' Lista de filas de Inicio y Biblioteca con aviso anticipado de la fila de destino (build 579).
' RowList consume arriba y abajo mientras puede moverse, así que la pantalla no recibe esas teclas en mitad de la lista.
' Este componente las lee antes del movimiento nativo, publica la fila de destino en predictedRow y devuelve false
' para que la lista se mueva como siempre. La pantalla arranca el zoom con ese dato.

function onKeyEvent(key as String, press as Boolean) as Boolean
    if press <> true then return false
    if key <> "up" and key <> "down" then return false
    foco = m.top.rowItemFocused
    if type(foco) <> "roArray" then return false
    if foco.Count() < 2 then return false
    total = 0
    if m.top.content <> invalid then total = m.top.content.GetChildCount()
    actual = foco[0]
    destino = actual
    if key = "down" and actual < total - 1 then destino = actual + 1
    if key = "up" and actual > 0 then destino = actual - 1
    if destino <> actual then m.top.predictedRow = { destino: destino, actual: actual, key: key }
    return false
end function
