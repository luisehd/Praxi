' Filas de Inicio y Biblioteca (build 581): dos posiciones fijas, sin animación de zoom ni temporizador.
' La fila con el foco ocupa la posición de arriba en tarjetas grandes; la siguiente asoma abajo.
' La lógica de las posiciones está en PraxiYouTubeRowList.brs. Estas funciones solo conservan la llamada de la pantalla.

' Estado de una lista de filas: el componente de filas.
function InvZoomNew(lista as Object) as Object
    return { list: lista }
end function

' Vuelve a dibujar las posiciones con el contenido actual (contenido nuevo, paginación, regreso a la pantalla).
sub InvZoomSync(zs as Object)
    if zs = invalid then return
    if zs.list = invalid then return
    zs.list.CallFunc("InvSlotsRefresh")
end sub
