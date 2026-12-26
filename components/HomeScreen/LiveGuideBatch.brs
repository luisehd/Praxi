' Lotes de canales para la lista de TV en vivo (módulo independiente).
' Los canales validados se agregan en un solo bloque al terminar cada lote.
' La última fila de la lista es «Cargando canales...», «Cargar más...» o «Fin de la lista».
sub LiveGuideQueueNode(node as Object)
    if node = invalid or m.liveGuideContentNode = invalid then return
    if m.liveGuidePendingOwner <> invalid
        if not m.liveGuidePendingOwner.isSameNode(m.liveGuideContentNode) then m.liveGuidePending = []
    end if
    m.liveGuidePendingOwner = m.liveGuideContentNode
    if m.liveGuidePending = invalid then m.liveGuidePending = []
    m.liveGuidePending.Push(node)
end sub

sub LiveGuideFlush()
    if m.liveGuidePending = invalid then return
    if m.liveGuidePending.Count() = 0 then return
    owner = m.liveGuidePendingOwner
    pending = m.liveGuidePending
    m.liveGuidePending = []
    if owner = invalid or m.liveGuideContentNode = invalid then return
    if not owner.isSameNode(m.liveGuideContentNode) then return
    if m.liveTvScreen <> invalid then m.liveTvScreen.contentRevision = -1
    insertIndex = -1
    tailNode = m.liveGuideLoadMoreNode
    if tailNode <> invalid
        for i = 0 to owner.GetChildCount() - 1
            child = owner.GetChild(i)
            if child <> invalid and child.isSameNode(tailNode)
                insertIndex = i
                exit for
            end if
        end for
    end if
    if insertIndex >= 0
        owner.InsertChildren(pending, insertIndex)
    else
        owner.AppendChildren(pending)
    end if
    if m.liveTvScreen <> invalid then m.liveTvScreen.contentRevision = 1
end sub

' Fila final: kind «more» (Cargar más...), «end» (Fin de la lista); cualquier otro valor muestra Cargando canales...
sub LiveGuideSetTail(kind as String)
    LiveGuideFlush()
    LiveGuideRemoveLoadMoreNode()
    if m.liveGuideContentNode = invalid then return
    node = CreateObject("roSGNode", "ContentNode")
    if node = invalid then return
    if kind = "more"
        node.title = "Cargar más..."
        node.shortDescriptionLine1 = "__PRAXI_LOAD_MORE__"
    else if kind = "popularMore"
        ' Listas fijas: texto informativo al final mientras cargan los lotes siguientes; no tiene acción.
        node.title = "Cargando más canales…"
        node.shortDescriptionLine1 = "__PRAXI_LOADING__"
    else if kind = "end"
        node.title = "Fin de la lista"
        node.shortDescriptionLine1 = "__PRAXI_END__"
    else
        node.title = "Cargando canales..."
        node.shortDescriptionLine1 = "__PRAXI_LOADING__"
    end if
    if m.liveTvScreen <> invalid then m.liveTvScreen.contentRevision = -1
    m.liveGuideContentNode.AppendChild(node)
    m.liveGuideLoadMoreNode = node
    if m.liveTvScreen <> invalid then m.liveTvScreen.contentRevision = 1
end sub

sub LiveGuideRemoveLoadMoreNode()
    if m.liveGuideLoadMoreNode = invalid then return
    if m.liveGuideContentNode <> invalid
        for i = 0 to m.liveGuideContentNode.GetChildCount() - 1
            child = m.liveGuideContentNode.GetChild(i)
            if child <> invalid and child.isSameNode(m.liveGuideLoadMoreNode)
                if m.liveTvScreen <> invalid then m.liveTvScreen.contentRevision = -1
                m.liveGuideContentNode.RemoveChildIndex(i)
                if m.liveTvScreen <> invalid then m.liveTvScreen.contentRevision = 1
                exit for
            end if
        end for
    end if
    m.liveGuideLoadMoreNode = invalid
end sub
