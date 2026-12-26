' Vista autónoma del OSD compartido de reproducción.
' El coordinador entrega snapshots; este componente administra todos sus nodos internos.
sub init()
    m.osd = m.top.FindNode("osd")
    m.osdTitle = m.top.FindNode("osdTitle")
    m.osdProgram = m.top.FindNode("osdProgram")
    m.osdLogo = m.top.FindNode("osdLogo")
    m.osdCategory = m.top.FindNode("osdCategory")
    m.osdChNumber = m.top.FindNode("osdChNumber")
    m.liveBadge = m.top.FindNode("liveBadge")
    m.liveBadgeLbl = m.top.FindNode("liveBadgeLbl")
    m.directoBadge = m.top.FindNode("directoBadge")
    m.directoLbl = m.top.FindNode("directoLbl")
    m.progressFill = m.top.FindNode("progressFill")
    m.avInfo = m.top.FindNode("avInfo")
    m.vodProviderBadge = m.top.FindNode("vodProviderBadge")
    m.top.ObserveField("viewModel", "OnViewModelChanged")
    ApplyViewModel(m.top.viewModel)
end sub
sub OnViewModelChanged(event as Object)
    ApplyViewModel(event.GetData())
end sub
sub ApplyViewModel(model as Dynamic)
    if model = invalid or type(model) <> "roAssociativeArray" then return
    if model.DoesExist("osdVisible") then m.osd.visible = (model.osdVisible = true)
    if model.DoesExist("title") then m.osdTitle.text = SafeStr(model.title)
    if model.DoesExist("program") then m.osdProgram.text = SafeStr(model.program)
    if model.DoesExist("logoUri") then m.osdLogo.uri = SafeStr(model.logoUri)
    if model.DoesExist("category") then m.osdCategory.text = SafeStr(model.category)
    if model.DoesExist("channelNumber") then m.osdChNumber.text = SafeStr(model.channelNumber)
    if model.DoesExist("liveBadgeVisible")
        visibleValue = (model.liveBadgeVisible = true)
        m.liveBadge.visible = visibleValue
        m.liveBadgeLbl.visible = visibleValue
    end if
    if model.DoesExist("directoBadgeVisible")
        visibleValue = (model.directoBadgeVisible = true)
        m.directoBadge.visible = visibleValue
        m.directoLbl.visible = visibleValue
    end if
    if model.DoesExist("progressVisible") then m.progressFill.visible = (model.progressVisible = true)
    if model.DoesExist("progressWidth")
        widthValue = model.progressWidth
        if widthValue = invalid then widthValue = 10
        m.progressFill.width = widthValue
    end if
    if model.DoesExist("avInfoText") then m.avInfo.text = SafeStr(model.avInfoText)
    if model.DoesExist("avInfoVisible") then m.avInfo.visible = (model.avInfoVisible = true)
    if model.DoesExist("providerBadgeText") then m.vodProviderBadge.text = SafeStr(model.providerBadgeText)
    if model.DoesExist("providerBadgeColor") then m.vodProviderBadge.color = SafeStr(model.providerBadgeColor)
    if model.DoesExist("providerBadgeVisible") then m.vodProviderBadge.visible = (model.providerBadgeVisible = true)
end sub
