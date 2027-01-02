' PraxiYouTubeLibrary — responsabilidad modular de PraxiYouTubeScreen: Biblioteca (una fila por canal fijado,
' con sus listas públicas) y cuadrícula de los videos de una lista. Comparte el contexto m.
' Las consultas van por la cola de listas (invHomeTask); sus resultados se descartan si la sesión o la cuadrícula cambió.

sub InvScrStartLibrary()
    m.mode = "library"
    m.stack = []
    m.title.visible = true
    m.title.text = "Biblioteca"
    m.list.visible = false
    m.homeRows.visible = false
    m.status.text = ""
    if m.channels.Count() = 0
        m.libRows.visible = false
        ' Sin canales se usa el mensaje de Mantenimiento: así el foco queda en un nodo visible.
        m.maintenance.text = "Agrega canales en Ajustes de YouTube para verlos aquí."
        m.maintenanceGroup.visible = true
        return
    end if
    m.maintenanceGroup.visible = false
    m.libRows.visible = true
    if m.libData = invalid
        InvScrLibBuild()
        InvScrLibRequestAll()
    else
        InvScrLibRender()
        if m.libPending > 0 then m.status.text = "Cargando listas de tus canales..."
    end if
end sub

' Una fila por canal guardado, en el orden de Ajustes. Las listas llegan después, por la cola.
sub InvScrLibBuild()
    m.libData = []
    for each rec in m.channels
        m.libData.Push({ name: rec.name, handle: rec.handle, id: rec.id, items: [], error: "" })
    end for
    m.libShown = []
    m.libPending = 0
end sub

sub InvScrLibRequestAll()
    m.libPending = m.libData.Count()
    PraxiLogWrite("[Praxi][YouTube][Inv] biblioteca canales=" + m.libData.Count().ToStr())
    for i = 0 to m.libData.Count() - 1
        row = m.libData[i]
        InvScrListAdd("libraryrow", { channelId: row.id, input: row.handle, slot: i, id: "", page: 1 })
    end for
    InvScrListPump()
end sub

' Pinta todas las filas que ya tienen listas. Solo muestra filas con contenido.
sub InvScrLibRender()
    contenido = CreateObject("roSGNode", "ContentNode")
    m.libShown = []
    for i = 0 to m.libData.Count() - 1
        row = m.libData[i]
        if row.items.Count() = 0 then continue for
        m.libShown.Push(i)
        fila = contenido.CreateChild("ContentNode")
        fila.title = row.name
        for each it in row.items
            InvScrHomeCardFill(fila.CreateChild("ContentNode"), it)
        end for
    end for
    m.libRows.content = contenido
    InvZoomSync(m.zoomLib)
end sub

' Añade al final una fila que llegó después. Las filas llegan en orden, así que no se reconstruye la lista.
sub InvScrLibAppend(slot as Integer)
    row = m.libData[slot]
    if row.items.Count() = 0 then return
    m.libShown.Push(slot)
    if m.tabActual <> "library" then return
    if m.libRows.content = invalid then m.libRows.content = CreateObject("roSGNode", "ContentNode")
    fila = m.libRows.content.CreateChild("ContentNode")
    fila.title = row.name
    for each it in row.items
        InvScrHomeCardFill(fila.CreateChild("ContentNode"), it)
    end for
    InvZoomSync(m.zoomLib)
end sub

sub InvScrHandleLibraryRow(res as Object)
    if m.libData = invalid then return
    slot = res.slot
    if slot < 0 or slot >= m.libData.Count() then return
    row = m.libData[slot]
    if m.libPending > 0 then m.libPending = m.libPending - 1
    cid = InvScrStr(res.channelId)
    if res.ok = true
        nombre = InvScrStr(res.channelName)
        if cid <> "" or nombre <> ""
            PraxiInvChannelUpdate(m.profileId, row.handle, cid, nombre)
            m.channels = PraxiInvChannelsRead(m.profileId)
            m.channel = PraxiInvChannelRead(m.profileId)
        end if
        if cid <> "" then row.id = cid
        if nombre <> "" and (row.name = row.handle or row.name = row.id or row.name = "") then row.name = nombre
        row.items = res.items
        row.error = ""
        PraxiLogWrite("[Praxi][YouTube][Inv] biblioteca fila listas=" + res.items.Count().ToStr())
        InvScrLibAppend(slot)
        if m.tabActual = "library" and m.libPending <= 0
            if m.libShown.Count() = 0
                m.status.text = "Ninguno de tus canales tiene listas públicas."
            else if m.status.text = "Cargando listas de tus canales..."
                m.status.text = ""
            end if
        end if
    else
        row.error = InvScrStr(res.error)
        PraxiLogWrite("[Praxi][YouTube][Inv] biblioteca fila sin listas codigo=" + InvScrNumText(res.code))
        if m.tabActual = "library" then m.status.text = "No se cargaron las listas de " + row.name + ": " + row.error
    end if
end sub

sub OnInvLibSelected(event as Object)
    celda = event.GetData()
    if celda = invalid or celda.Count() < 2 then return
    if celda[0] < 0 or celda[0] >= m.libShown.Count() then return
    row = m.libData[m.libShown[celda[0]]]
    if celda[1] < 0 or celda[1] >= row.items.Count() then return
    InvScrGridOpen(row.items[celda[1]])
end sub

' Abre la cuadrícula de una lista. La cola de autoplay usa m.menuItems, que comparte el arreglo de la cuadrícula.
sub InvScrGridOpen(lista as Object)
    InvScrGridHide()
    m.gridId = InvScrStr(lista.id)
    if m.gridId = "" then return
    m.gridTitle = InvScrStr(lista.title)
    m.gridItems = []
    m.menuItems = m.gridItems
    m.mode = "playlist"
    m.gridSeen = {}
    m.gridPage = 0
    m.gridRaw = 0
    m.gridTotal = 0
    m.gridMore = true
    m.gridLoading = false
    m.gridPendingJump = -1
    m.libRows.visible = false
    m.title.visible = true
    m.title.text = "Cargando videos..."
    m.status.text = m.gridTitle
    m.grid.content = CreateObject("roSGNode", "ContentNode")
    m.grid.visible = true
    m.grid.SetFocus(true)
    InvScrGridRequest(1)
end sub

sub InvScrGridRequest(pagina as Integer)
    if m.gridLoading = true or m.gridId = "" then return
    m.gridLoading = true
    InvScrListAdd("playlistpage", { id: m.gridId, input: m.gridGen.ToStr(), page: pagina, slot: -1 })
    InvScrListPump()
    InvScrGridStatus()
end sub

' Respuesta de una página: solo se acepta si pertenece a la cuadrícula abierta (token de apertura).
sub InvScrHandleGridPage(res as Object)
    if InvScrStr(res.token) <> m.gridGen.ToStr() then return
    m.gridLoading = false
    if res.ok <> true
        m.gridMore = false
        m.gridPendingJump = -1
        m.status.text = m.gridTitle + "  ·  " + InvScrStr(res.error)
        InvScrGridStatus()
        return
    end if
    m.gridPage = res.page
    m.gridRaw = m.gridRaw + res.crudos
    if res.total > 0 then m.gridTotal = res.total
    contenido = m.grid.content
    if contenido = invalid
        contenido = CreateObject("roSGNode", "ContentNode")
        m.grid.content = contenido
    end if
    nuevos = 0
    for each it in res.items
        clave = InvScrStr(it.id)
        if m.gridSeen.DoesExist(clave) then continue for
        m.gridSeen[clave] = true
        m.gridItems.Push(it)
        InvScrGridFill(contenido.CreateChild("ContentNode"), it)
        nuevos = nuevos + 1
    end for
    ' Hay más páginas mientras la última trajo videos nuevos, no se llegó al total declarado y no hay tope de 60 páginas.
    m.gridMore = (res.crudos > 0 and m.gridPage < 60)
    if res.items.Count() > 0 and nuevos = 0 then m.gridMore = false
    if m.gridTotal > 0 and m.gridRaw >= m.gridTotal then m.gridMore = false
    PraxiLogWrite("[Praxi][YouTube][Inv] lista pagina=" + res.page.ToStr() + " nuevos=" + nuevos.ToStr() + " total=" + m.gridTotal.ToStr())
    if m.gridItems.Count() = 0 and m.gridMore <> true then m.status.text = m.gridTitle + "  ·  Esta lista no tiene videos públicos."
    if m.gridPendingJump >= 0
        objetivo = m.gridPendingJump
        if objetivo < m.gridItems.Count()
            m.gridPendingJump = -1
            m.grid.jumpToItem = objetivo
        else if m.gridMore
            InvScrGridRequest(m.gridPage + 1)
        else
            m.gridPendingJump = -1
            if m.gridItems.Count() > 0 then m.grid.jumpToItem = m.gridItems.Count() - 1
        end if
    else
        InvScrGridMaybeMore()
    end if
    InvScrGridStatus()
end sub

sub InvScrGridFill(cn as Object, it as Object)
    cn.HDPosterUrl = InvScrStr(it.thumb)
    cn.title = InvScrStr(it.title)
    cn.shortDescriptionLine1 = InvScrStr(it["sub"])
    cn.shortDescriptionLine2 = InvScrStr(it.meta)
    cn.AddFields({ durationText: InvScrStr(it.duration), itemKind: "video" })
end sub

' Título de la cuadrícula: «Video N de M». M se omite si la API no lo entrega.
sub InvScrGridStatus()
    if m.grid.visible <> true then return
    total = m.gridItems.Count()
    if total = 0
        if m.gridLoading = true
            m.title.text = "Cargando videos..."
        else
            m.title.text = "Sin videos públicos"
        end if
        return
    end if
    idx = m.grid.itemFocused
    if idx < 0 or idx >= total then idx = 0
    numero = m.gridItems[idx].posicion
    if numero <= 0 then numero = idx + 1
    texto = "Video " + numero.ToStr()
    if m.gridTotal > 0 then texto = texto + " de " + m.gridTotal.ToStr()
    if m.gridLoading = true then texto = texto + "  ·  cargando más..."
    m.title.text = texto
end sub

' Pide la página siguiente cuando el foco está a 12 videos del final de lo cargado.
sub InvScrGridMaybeMore()
    if m.gridMore <> true or m.gridLoading = true then return
    if m.grid.visible <> true then return
    if m.grid.itemFocused >= m.gridItems.Count() - 12 then InvScrGridRequest(m.gridPage + 1)
end sub

sub OnInvGridFocus(event as Object)
    InvScrGridStatus()
    InvScrGridMaybeMore()
end sub

sub OnInvGridSelected(event as Object)
    idx = event.GetData()
    if idx = invalid or idx < 0 or idx >= m.gridItems.Count() then return
    it = m.gridItems[idx]
    m.menuItems = m.gridItems
    m.currentIndex = idx
    m.currentVideoId = InvScrStr(it.id)
    m.nowTitle = InvScrStr(it.title)
    InvScrRun("dashfiltered", { id: it.id })
end sub

' Retroceso y avance rápido: saltan 50 videos. Si el destino aún no está cargado, pide las páginas necesarias.
sub InvScrGridJump(delta as Integer)
    if m.grid.visible <> true then return
    total = m.gridItems.Count()
    if total = 0 then return
    destino = m.grid.itemFocused + delta
    if destino < 0 then destino = 0
    if destino < total
        m.gridPendingJump = -1
        m.grid.jumpToItem = destino
        return
    end if
    if m.gridMore
        m.gridPendingJump = destino
        if m.gridLoading <> true then InvScrGridRequest(m.gridPage + 1)
        InvScrGridStatus()
    else
        m.grid.jumpToItem = total - 1
    end if
end sub

' Cierra la cuadrícula y descarta sus respuestas pendientes. No cambia la pestaña.
sub InvScrGridHide()
    m.gridGen = m.gridGen + 1
    m.gridId = ""
    m.gridItems = []
    m.gridSeen = {}
    m.gridPage = 0
    m.gridRaw = 0
    m.gridTotal = 0
    m.gridMore = false
    m.gridLoading = false
    m.gridPendingJump = -1
    if m.mode = "playlist"
        m.mode = "library"
        m.menuItems = []
    end if
    if m.grid <> invalid
        m.grid.visible = false
        m.grid.content = invalid
    end if
end sub

' Atrás dentro de la cuadrícula: vuelve a las filas de Biblioteca.
sub InvScrGridBack()
    InvScrGridHide()
    m.mode = "library"
    m.title.text = "Biblioteca"
    m.status.text = ""
    m.libRows.visible = true
    m.libRows.SetFocus(true)
end sub

' Oculta Biblioteca y su cuadrícula al cambiar de pestaña. Los datos cargados se conservan hasta salir del módulo.
sub InvScrLibHide()
    InvScrGridHide()
    if m.libRows <> invalid then m.libRows.visible = false
end sub

' Foco de Biblioteca: la fila enfocada crece igual que en Inicio, animada durante el desplazamiento.
sub OnInvLibFocus()
    InvZoomFocusChanged(m.zoomLib)
end sub

' Tecla arriba o abajo en Biblioteca, antes del movimiento de la lista: el zoom arranca con ella.
sub OnInvLibPredict()
    InvZoomPredict(m.zoomLib, m.libRows.predictedRow)
end sub

