' Vista autónoma de la presentación de TV en vivo.
' Recibe snapshots por viewModel y no conoce el estado privado del reproductor.
sub init()
    m.previewCategoryGroup = m.top.FindNode("previewCategoryGroup")
    m.previewCornerMask = m.top.FindNode("previewCornerMask")
    m.previewCategoryBg = m.top.FindNode("previewCategoryBg")
    m.previewEyebrow = m.top.FindNode("previewEyebrow")
    m.previewCategoryLabel = m.top.FindNode("previewCategoryLabel")
    m.previewInfoLabel = m.top.FindNode("previewInfoLabel")
    m.previewTimeLabel = m.top.FindNode("previewTimeLabel")
    m.previewProgressBg = m.top.FindNode("previewProgressBg")
    m.previewProgressFill = m.top.FindNode("previewProgressFill")
    m.previewSourceLabel = m.top.FindNode("previewSourceLabel")
    m.previewCountBg = m.top.FindNode("previewCountBg")
    m.previewCountLabel = m.top.FindNode("previewCountLabel")
    m.previewLiveCapsule = m.top.FindNode("previewLiveCapsule")
    m.previewLivePulse = m.top.FindNode("previewLivePulse")
    m.previewLiveHaloAnim = m.top.FindNode("previewLiveHaloAnim")
    m.liveStatus = m.top.FindNode("liveStatus")
    m.liveStatusLabel = m.top.FindNode("liveStatusLabel")
    m.aspectNotice = m.top.FindNode("aspectNotice")
    m.aspectNoticeLabel = m.top.FindNode("aspectNoticeLabel")
    m.aspectNoticeTimer = CreateObject("roSGNode", "Timer")
    if m.aspectNoticeTimer <> invalid
        m.aspectNoticeTimer.repeat = false
        m.aspectNoticeTimer.ObserveField("fire", "OnAspectNoticeTimer")
    end if
    m.lastAspectNotice = ""
    m.tvControlLegend = m.top.FindNode("tvControlLegend")
    m.tvControlLegendRow = m.top.FindNode("tvControlLegendRow")
    m.tvControlLegendEnter = m.top.FindNode("tvControlLegendEnter")
    m.tvControlLegendExit = m.top.FindNode("tvControlLegendExit")
    if m.tvControlLegendEnter <> invalid and m.tvControlLegendEnter.GetChildCount() > 0
        m.tvControlLegendEnter.GetChild(0).keyValue = [[0, 1080], [0, 942]]
    end if
    if m.tvControlLegendExit <> invalid and m.tvControlLegendExit.GetChildCount() > 0
        m.tvControlLegendExit.GetChild(0).keyValue = [[0, 942], [0, 1080]]
    end if
    actions = []
    actions = AppendProfileHint(actions, "Atrás : Salir de pantalla completa")
    actions = AppendProfileHint(actions, "↑↓ : Cambiar de canal")
    actions = AppendProfileHint(actions, "asterisco : Brillo e idioma del audio")
    RenderProfileHint(m.tvControlLegendRow, actions, 1760, 80, 48, 30)
    m.legendTimer = CreateObject("roSGNode", "Timer")
    if m.legendTimer <> invalid
        m.legendTimer.repeat = false
        m.legendTimer.ObserveField("fire", "OnLegendTimer")
    end if
    m.legendPhase = "idle"
    m.legendGeneration = -1
    m.lastDisplayMode = ""
    m.top.ObserveField("viewModel", "OnViewModelChanged")
    m.top.ObserveField("legendAllowed", "OnLegendAllowedChanged")
    m.top.ObserveField("legendRequest", "OnLegendRequestChanged")
    ApplyViewModel(m.top.viewModel)
end sub
sub OnViewModelChanged(event as Object)
    ApplyViewModel(event.GetData())
end sub
sub ApplyViewModel(model as Dynamic)
    if model = invalid or type(model) <> "roAssociativeArray" then return
    modeValue = "fullscreen"
    if model.DoesExist("displayMode") then modeValue = SafeStr(model.displayMode)
    if modeValue <> m.lastDisplayMode
        isPreview = (modeValue = "preview")
        m.previewCategoryGroup.visible = isPreview
        m.previewLiveCapsule.visible = isPreview
        if isPreview
            m.previewCornerMask.width = 966
            m.previewCategoryBg.width = 966
            m.previewEyebrow.width = 902
            m.previewCategoryLabel.width = 902
            m.previewInfoLabel.width = 902
            m.previewSourceLabel.width = 902
            m.previewCountBg.translation = [772, 24]
            m.previewCountLabel.translation = [772, 24]
            m.previewLivePulse.control = "start"
            m.previewLiveHaloAnim.control = "start"
        else
            m.previewCornerMask.width = 1015
            m.previewCategoryBg.width = 1015
            m.previewEyebrow.width = 951
            m.previewCategoryLabel.width = 951
            m.previewInfoLabel.width = 951
            m.previewSourceLabel.width = 951
            m.previewCountBg.translation = [811, 24]
            m.previewCountLabel.translation = [811, 24]
            m.previewLivePulse.control = "stop"
            m.previewLiveHaloAnim.control = "stop"
            m.previewLiveCapsule.opacity = 1.0
        end if
        if modeValue = "preview"
            m.aspectNotice.translation = [103, 40]
            m.liveStatus.translation = [0, 250]
            m.liveStatusLabel.translation = [0, 250]
        else if modeValue = "embedded"
            m.aspectNotice.translation = [580, 60]
            m.liveStatus.translation = [228, 594]
            m.liveStatusLabel.translation = [252, 594]
        else
            m.aspectNotice.translation = [580, 60]
            m.liveStatus.translation = [580, 820]
            m.liveStatusLabel.translation = [604, 820]
        end if
        m.lastDisplayMode = modeValue
    end if
    if model.DoesExist("previewCategory") then m.previewCategoryLabel.text = SafeStr(model.previewCategory)
    if model.DoesExist("previewInfo") then m.previewInfoLabel.text = SafeStr(model.previewInfo)
    if model.DoesExist("previewTime")
        m.previewTimeLabel.text = SafeStr(model.previewTime)
        hasProgram = (SafeStr(model.previewTime) <> "")
        m.previewProgressBg.visible = hasProgram
        m.previewProgressFill.visible = hasProgram
    end if
    if model.DoesExist("previewProgress")
        progressValue = model.previewProgress
        if progressValue = invalid then progressValue = 0
        if progressValue < 0 then progressValue = 0
        if progressValue > 1 then progressValue = 1
        m.previewProgressFill.width = Int(progressValue * 260)
    end if
    if model.DoesExist("previewSource") then m.previewSourceLabel.text = SafeStr(model.previewSource)
    if model.DoesExist("previewCount") then m.previewCountLabel.text = SafeStr(model.previewCount)
    statusText = ""
    if model.DoesExist("statusMessage") then statusText = SafeStr(model.statusMessage)
    m.liveStatusLabel.text = statusText
    m.liveStatus.visible = (statusText <> "")
    aspectText = ""
    if model.DoesExist("aspectNotice") then aspectText = SafeStr(model.aspectNotice)
    if aspectText = ""
        m.lastAspectNotice = ""
        HideAspectNotice()
    else if aspectText <> m.lastAspectNotice
        ShowAspectNotice(aspectText)
    end if
end sub
sub OnLegendAllowedChanged(event as Object)
    if event.GetData() <> true then CancelLegend()
end sub
sub OnLegendRequestChanged(event as Object)
    if m.top.legendAllowed = true then StartLegend()
end sub
sub StartLegend()
    if m.legendTimer = invalid or m.top.legendAllowed <> true then return
    CancelLegend()
    m.legendGeneration = m.top.legendRequest
    m.legendPhase = "delay"
    m.legendTimer.duration = 2
    m.legendTimer.repeat = false
    m.legendTimer.control = "start"
end sub
sub CancelLegend()
    if m.legendTimer <> invalid then m.legendTimer.control = "stop"
    if m.tvControlLegendEnter <> invalid then m.tvControlLegendEnter.control = "stop"
    if m.tvControlLegendExit <> invalid then m.tvControlLegendExit.control = "stop"
    if m.tvControlLegend <> invalid
        m.tvControlLegend.opacity = 0.0
        m.tvControlLegend.translation = [0, 1080]
        m.tvControlLegend.visible = false
    end if
    m.legendPhase = "idle"
    m.legendGeneration = -1
end sub
sub OnLegendTimer(event as Object)
    timerNode = event.GetRoSGNode()
    if timerNode = invalid or m.legendTimer = invalid then return
    if not timerNode.isSameNode(m.legendTimer) then return
    if m.top.legendAllowed <> true or m.legendGeneration <> m.top.legendRequest
        CancelLegend()
        return
    end if
    if m.legendPhase = "delay"
        m.tvControlLegend.visible = true
        m.tvControlLegend.opacity = 0.0
        m.tvControlLegend.translation = [0, 1080]
        m.tvControlLegendEnter.control = "start"
        m.legendPhase = "enter"
        m.legendTimer.duration = 0.5
        m.legendTimer.control = "start"
    else if m.legendPhase = "enter"
        m.tvControlLegend.opacity = 1.0
        m.tvControlLegend.translation = [0, 942]
        m.legendPhase = "hold"
        m.legendTimer.duration = 8
        m.legendTimer.control = "start"
    else if m.legendPhase = "hold"
        m.tvControlLegendExit.control = "start"
        m.legendPhase = "exit"
        m.legendTimer.duration = 0.5
        m.legendTimer.control = "start"
    else if m.legendPhase = "exit"
        CancelLegend()
    else
        CancelLegend()
    end if
end sub


sub ShowAspectNotice(message as String)
    if m.aspectNotice = invalid or m.aspectNoticeLabel = invalid or m.aspectNoticeTimer = invalid then return
    m.lastAspectNotice = message
    m.aspectNoticeLabel.text = message
    m.aspectNotice.visible = true
    m.aspectNoticeTimer.duration = 5
    m.aspectNoticeTimer.repeat = false
    m.aspectNoticeTimer.control = "start"
end sub

sub HideAspectNotice()
    if m.aspectNoticeTimer <> invalid then m.aspectNoticeTimer.control = "stop"
    if m.aspectNotice <> invalid then m.aspectNotice.visible = false
end sub

sub OnAspectNoticeTimer(event as Object)
    timerNode = event.GetRoSGNode()
    if timerNode = invalid or m.aspectNoticeTimer = invalid then return
    if not timerNode.isSameNode(m.aspectNoticeTimer) then return
    if m.aspectNotice <> invalid then m.aspectNotice.visible = false
end sub
