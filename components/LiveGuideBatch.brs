' Lotes de canales para la lista de TV en vivo (módulo independiente).
' Los canales validados se agregan a la lista en grupos cada 1,2 s, en lugar de
' uno por uno, para que la lista no se redibuje con cada canal nuevo.
sub LiveGuideQueueNode(node as Object)
    if node = invalid or m.liveGuideContentNode = invalid then return
    if m.liveGuidePendingOwner <> invalid
        if not m.liveGuidePendingOwner.isSameNode(m.liveGuideContentNode) then m.liveGuidePending = []
    end if
    m.liveGuidePendingOwner = m.liveGuideContentNode
    if m.liveGuidePending = invalid then m.liveGuidePending = []
    m.liveGuidePending.Push(node)
    if m.liveProbeInsertPaused = true then return
    if m.liveGuideContentNode.GetChildCount() = 0
        LiveGuideFlush()
        return
    end if
    if m.liveGuideFlushScheduled = true then return
    m.liveGuideFlushScheduled = true
    t = CreateObject("roSGNode", "Timer")
    if t = invalid
        m.liveGuideFlushScheduled = false
        LiveGuideFlush()
        return
    end if
    t.duration = 1.2
    t.repeat = false
    t.ObserveField("fire", "OnLiveGuideFlushTimer")
    m.liveGuideFlushTimer = t
    t.control = "start"
end sub

sub LiveGuideCancelFlushTimer()
    if m.liveGuideFlushTimer <> invalid
        m.liveGuideFlushTimer.control = "stop"
        m.liveGuideFlushTimer = invalid
    end if
    m.liveGuideFlushScheduled = false
end sub

sub OnLiveGuideFlushTimer(event as Object)
    timer = event.GetRoSGNode()
    if timer = invalid or m.liveGuideFlushTimer = invalid then return
    if not timer.isSameNode(m.liveGuideFlushTimer) then return
    m.liveGuideFlushTimer = invalid
    m.liveGuideFlushScheduled = false
    LiveGuideFlush()
end sub

sub LiveGuideFlush()
    if m.liveProbeInsertPaused = true then return
    LiveGuideCancelFlushTimer()
    if m.liveGuidePending = invalid then return
    if m.liveGuidePending.Count() = 0 then return
    owner = m.liveGuidePendingOwner
    pending = m.liveGuidePending
    m.liveGuidePending = []
    if owner = invalid or m.liveGuideContentNode = invalid then return
    if not owner.isSameNode(m.liveGuideContentNode) then return
    if m.liveTvScreen <> invalid then m.liveTvScreen.contentRevision = -1
    insertIndex = -1
    loadMoreNode = m.liveGuideLoadMoreNode
    if loadMoreNode <> invalid
        for i = 0 to owner.GetChildCount() - 1
            child = owner.GetChild(i)
            if child <> invalid and child.isSameNode(loadMoreNode)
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


' Elemento especial al final de la guía; no forma parte del arreglo de canales.
sub LiveGuideAddLoadMoreNode()
    if m.liveGuideContentNode = invalid then return
    if m.liveGuideLoadMoreNode <> invalid then return
    LiveGuideFlush()
    node = CreateObject("roSGNode", "ContentNode")
    if node = invalid then return
    node.title = "Cargar más..."
    node.shortDescriptionLine1 = "__PRAXI_LOAD_MORE__"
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
