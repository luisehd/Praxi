' Zoom de filas en Inicio y Biblioteca (build 547): la fila con el foco crece 35% mientras se desplaza a la posición
' de foco, arriba a la izquierda, y la fila anterior se encoge en el mismo tiempo. El RowList conserva su navegación:
' foco fijo y sin cambios de teclas. Un temporizador de 20 ms escribe rowHeights y rowItemSize en cada paso de 250 ms.
' Contenido nuevo, paginación y regreso a la pantalla aplican el tamaño final de inmediato, sin animación.

' Estado de una lista de filas: fila con el foco, zoom de cada fila y datos de la animación en curso.
function InvZoomNew(lista as Object) as Object
    return { list: lista, focused: -1, zoom: [], inicio: [], meta: [], activos: [], reloj: invalid }
end function

' Zoom de la fila con el foco: 1.35 del tamaño base de la tarjeta (560 × 470 px; imagen 560 × 315 px).
function InvZoomFactor() as Float
    return 1.35
end function

' Duración de la animación de una fila, en milisegundos.
function InvZoomMs() as Float
    return 250.0
end function

' Deja cada fila en su tamaño final sin animación: contenido nuevo, paginación o regreso a la pantalla.
sub InvZoomSync(zs as Object)
    zs.activos = []
    zs.zoom = []
    zs.inicio = []
    zs.meta = []
    lista = zs.list
    if lista = invalid
        zs.focused = -1
        return
    end if
    if lista.content = invalid
        zs.focused = -1
        return
    end if
    total = lista.content.GetChildCount()
    fe = InvZoomFocusedRow(lista, total)
    zs.focused = fe
    for i = 0 to total - 1
        meta = 1.0
        if i = fe then meta = InvZoomFactor()
        zs.zoom.Push(meta)
        zs.inicio.Push(meta)
        zs.meta.Push(meta)
        InvZoomRowItems(zs, i)
    end for
    InvZoomApply(zs)
end sub

' Cambio de foco en la lista. Si cambió la fila, la nueva crece y la anterior se encoge durante el desplazamiento.
' Moverse dentro de la misma fila no anima nada.
sub InvZoomFocusChanged(zs as Object)
    lista = zs.list
    if lista = invalid then return
    if lista.content = invalid then return
    total = lista.content.GetChildCount()
    if total = 0 then return
    if zs.zoom.Count() <> total
        InvZoomSync(zs)
        return
    end if
    fe = InvZoomFocusedRow(lista, total)
    if zs.tecla <> invalid
        PraxiLogWrite("[Praxi][YouTube][Inv] zoom: foco confirmado tras " + zs.tecla.TotalMilliseconds().ToStr() + " ms")
        zs.tecla = invalid
    end if
    if fe = zs.focused then return
    InvZoomStart(zs, fe)
end sub

' Arranca la animación hacia la fila fe: la nueva crece y la anterior se encoge durante el desplazamiento.
sub InvZoomStart(zs as Object, fe)
    total = zs.zoom.Count()
    zs.focused = fe
    zs.reloj = CreateObject("roTimespan")
    zs.inicio = []
    zs.meta = []
    zs.activos = []
    for i = 0 to total - 1
        meta = 1.0
        if i = fe then meta = InvZoomFactor()
        zs.inicio.Push(zs.zoom[i])
        zs.meta.Push(meta)
        if InvZoomDistinto(zs.zoom[i], meta) then zs.activos.Push(i)
    end for
    if zs.activos.Count() > 0 then m.zoomTimer.control = "start"
end sub

' Aviso anticipado de la tecla arriba o abajo, antes del movimiento de la lista (PraxiYouTubeRowList).
' Arranca la animación hacia la fila de destino; el foco confirmado después no la repite.
sub InvZoomPredict(zs as Object, datos as Dynamic)
    if zs = invalid then return
    if type(datos) <> "roAssociativeArray" then return
    if datos.destino = invalid then return
    lista = zs.list
    if lista = invalid then return
    if lista.content = invalid then return
    if zs.zoom.Count() <> lista.content.GetChildCount() then return
    zs.tecla = CreateObject("roTimespan")
    PraxiLogWrite("[Praxi][YouTube][Inv] zoom anticipado: fila=" + datos.actual.ToStr() + " destino=" + datos.destino.ToStr())
    InvZoomStart(zs, datos.destino)
end sub

' Un paso de la animación. El temporizador lo llama cada 20 ms mientras alguna fila cambia de tamaño.
sub OnInvZoomTick()
    for each zs in m.zoomStates
        if zs.activos.Count() > 0 then InvZoomFrame(zs)
    end for
    if m.zoomHome.activos.Count() = 0 and m.zoomLib.activos.Count() = 0 then m.zoomTimer.control = "stop"
end sub

' Avanza las filas activas según el tiempo transcurrido, con curva de salida cúbica. A los 250 ms cada fila queda
' en su tamaño final y sale de la lista de activas.
sub InvZoomFrame(zs as Object)
    lista = zs.list
    if lista = invalid
        zs.activos = []
        return
    end if
    if lista.content = invalid
        zs.activos = []
        return
    end if
    if zs.zoom.Count() <> lista.content.GetChildCount()
        InvZoomSync(zs)
        return
    end if
    t = zs.reloj.TotalMilliseconds() / InvZoomMs()
    if t > 1.0 then t = 1.0
    u = 1.0 - t
    e = 1.0 - u * u * u
    pendientes = []
    for each i in zs.activos
        z = zs.meta[i]
        if t < 1.0 then z = zs.inicio[i] + (zs.meta[i] - zs.inicio[i]) * e
        zs.zoom[i] = z
        InvZoomRowItems(zs, i)
        if t < 1.0 then pendientes.Push(i)
    end for
    zs.activos = pendientes
    InvZoomApply(zs)
end sub

' Escribe en la lista rowHeights y rowItemSize con el zoom actual de cada fila.
' Altura de fila: 470 × zoom + 70 px (540 px sin zoom). Tarjeta: 560 × zoom px de ancho y 470 × zoom px de alto.
sub InvZoomApply(zs as Object)
    total = zs.zoom.Count()
    if total = 0 then return
    alturas = []
    tamanos = []
    for i = 0 to total - 1
        z = zs.zoom[i]
        alturas.Push(470.0 * z + 70.0)
        tamanos.Push([560.0 * z, 470.0 * z])
    end for
    zs.list.rowHeights = alturas
    zs.list.rowItemSize = tamanos
end sub

' Aplica el zoom de una fila a sus tarjetas. Cada tarjeta escala su imagen, su título y su marco con ese valor.
sub InvZoomRowItems(zs as Object, fila)
    filas = zs.list.content
    if filas = invalid then return
    if fila >= filas.GetChildCount() then return
    nodo = filas.GetChild(fila)
    z = zs.zoom[fila]
    for j = 0 to nodo.GetChildCount() - 1
        nodo.GetChild(j).zoomFactor = z
    end for
end sub

' Fila con el foco de la lista. Devuelve 0 si el dato no es válido o está fuera de rango.
function InvZoomFocusedRow(lista as Object, total) as Integer
    foco = lista.rowItemFocused
    if type(foco) = "roArray"
        if foco.Count() >= 1
            fila = foco[0]
            if fila <> invalid
                if fila >= 0 and fila < total then return fila
            end if
        end if
    end if
    return 0
end function

' Dos zooms se consideran distintos si difieren más de 0.001.
function InvZoomDistinto(a, b) as Boolean
    d = a - b
    if d < 0 then d = -d
    return d > 0.001
end function

' Al salir del módulo: detiene la animación y deja las filas en su tamaño final.
sub InvZoomStop()
    m.zoomTimer.control = "stop"
    for each zs in m.zoomStates
        if zs.activos.Count() > 0 then InvZoomSync(zs)
    end for
end sub
