' Praxi · HomeScreen · HomeScreenParental.
' Script del mismo componente SceneGraph; comparte el contexto m de HomeScreen.

function PinLoad() as String
    if v4a10() then return "configured"
    return ""
end function

sub PinShowCreate()
    dlg = CreateObject("roSGNode", "PinDialog")
    dlg.title     = "Crear PIN para contenido +18"
    dlg.message   = "Elige un PIN de 4 dígitos para proteger esta sección."
    dlg.buttons   = ["Aceptar", "Cancelar"]
    m.pinDlg      = dlg
    if m.pinMode <> "create_confirm" then m.pinMode = "create"
    dlg.ObserveField("buttonSelected", "OnPinCreateButton")
    dlg.ObserveField("wasClosed", "OnPinCreateClosed")
    m.top.GetScene().dialog = dlg
end sub

sub OnPinCreateButton(event as Object)
    dlg = event.GetRoSGNode()
    if dlg = invalid then return
    if m.pinDlg = invalid then return
    if not dlg.isSameNode(m.pinDlg) then return
    btn = event.GetData()
    if btn = 0 ' Aceptar
        pin = SafeStr(dlg.pin)
        if Len(pin) = 4
            if m.pinMode = "create"
                dlg.UnobserveField("buttonSelected")
                dlg.UnobserveField("wasClosed")
                dlg.close = true
                m.pinDlg = invalid
                m.pinEntry1 = pin
                m.pinMode = "create_confirm"
                PinShowCreate()
                if m.pinDlg <> invalid
                    m.pinDlg.title = "Confirmar PIN parental"
                    m.pinDlg.message = "Escribe el PIN otra vez."
                end if
            else if pin = m.pinEntry1 and v4a11(pin)
                dlg.UnobserveField("buttonSelected")
                dlg.UnobserveField("wasClosed")
                dlg.close = true
                m.pinDlg = invalid
                m.adultPin = "configured"
                m.pinEntry1 = ""
                v4a15()
                UnlockAndOpenPending()
            else
                PinScheduleReset(dlg, "Los PIN no coinciden. Inténtalo de nuevo.")
            end if
        else
            PinScheduleReset(dlg, "El PIN debe tener 4 dígitos.")
        end if
    else ' Cancelar
        dlg.UnobserveField("pin")
        dlg.UnobserveField("buttonSelected")
        dlg.UnobserveField("wasClosed")
        dlg.close = true
        m.pinDlg = invalid
        PinCancel()
    end if
end sub

sub OnPinCreateClosed(event as Object)
    dlg = event.GetRoSGNode()
    if dlg <> invalid
        if m.pinDlg <> invalid
            if dlg.isSameNode(m.pinDlg)
        dlg.UnobserveField("pin")
        dlg.UnobserveField("buttonSelected")
        dlg.UnobserveField("wasClosed")
            else
                return
            end if
        else
            return
        end if
    else
        return
    end if
    m.pinDlg = invalid
    PinCancel()
end sub

sub PinShowVerify()
    remain = v4a13()
    if remain > 0
        PinShowError("Demasiados intentos. Espera " + remain.ToStr() + " segundos.")
        return
    end if
    dlg = CreateObject("roSGNode", "PinDialog")
    dlg.title     = "Introduce tu PIN parental"
    dlg.message   = "Escribe tu PIN de 4 dígitos para continuar."
    dlg.buttons   = ["Aceptar", "Cancelar"]
    m.pinDlg      = dlg
    m.pinMode     = "verify"
    dlg.ObserveField("buttonSelected", "OnPinVerifyButton")
    dlg.ObserveField("wasClosed", "OnPinVerifyClosed")
    m.top.GetScene().dialog = dlg
end sub

sub OnPinVerifyButton(event as Object)
    dlg = event.GetRoSGNode()
    if dlg = invalid then return
    if m.pinDlg = invalid then return
    if not dlg.isSameNode(m.pinDlg) then return
    btn = event.GetData()
    if btn = 0 ' Aceptar
        pin = SafeStr(dlg.pin)
        if Len(pin) = 4
            remain = v4a13()
            if remain > 0
                PinScheduleReset(dlg, "Demasiados intentos. Espera " + remain.ToStr() + " segundos.")
            else if v4a12(pin)
                dlg.UnobserveField("buttonSelected")
                dlg.UnobserveField("wasClosed")
                dlg.close = true
                m.pinDlg = invalid
                v4a15()
                UnlockAndOpenPending()
            else
                remain = v4a14()
                if remain > 0
                    PinScheduleReset(dlg, "Demasiados intentos. Espera " + remain.ToStr() + " segundos.")
                else
                    PinScheduleReset(dlg, "PIN incorrecto. Inténtalo nuevamente.")
                end if
            end if
        else
            PinScheduleReset(dlg, "El PIN debe tener 4 dígitos.")
        end if
    else ' Cancelar
        dlg.UnobserveField("pin")
        dlg.UnobserveField("buttonSelected")
        dlg.UnobserveField("wasClosed")
        dlg.close = true
        m.pinDlg = invalid
        PinCancel()
    end if
end sub

sub OnPinVerifyClosed(event as Object)
    dlg = event.GetRoSGNode()
    if dlg = invalid then return
    if m.pinDlg = invalid then return
    if dlg.isSameNode(m.pinDlg)
        dlg.UnobserveField("pin")
        dlg.UnobserveField("buttonSelected")
        dlg.UnobserveField("wasClosed")
    else
        return
    end if
    m.pinDlg = invalid
    PinCancel()
end sub

sub PinScheduleReset(dlg as Object, message as String)
    if dlg = invalid then return
    if m.pinDlg = invalid then return
    if not dlg.isSameNode(m.pinDlg) then return
    if m.pinResetTimer <> invalid then m.pinResetTimer.control = "stop"
    m.pinResetDlg = dlg
    m.pinResetMessage = message
    timer = CreateObject("roSGNode", "Timer")
    timer.duration = 0.05
    timer.repeat = false
    timer.ObserveField("fire", "OnPinResetFire")
    m.pinResetTimer = timer
    timer.control = "start"
end sub

sub OnPinResetFire(event as Object)
    timer = event.GetRoSGNode()
    if timer <> invalid then timer.UnobserveField("fire")
    m.pinResetTimer = invalid
    dlg = m.pinResetDlg
    m.pinResetDlg = invalid
    if dlg = invalid then return
    if m.pinDlg = invalid then return
    if not dlg.isSameNode(m.pinDlg) then return
    dlg.message = m.pinResetMessage
    dlg.messageColor = "0xF2A38CFF"
    dlg.pin = ""
    dlg.pinPadFocused = true
    if dlg.pinPad <> invalid then dlg.pinPad.SetFocus(true)
end sub

sub UnlockAndOpenPending()
    m.adultUnlocked = true
    idx = m.adultPendingIdx
    cat = m.adultPendingCat
    context = m.pinContext
    m.pinContext = ""
    m.adultPendingIdx = -1
    m.adultPendingCat = -1
    m.pinMode = ""
    m.top.SetFocus(true)
    if context = "fullchannel"
        PlayLiveItem(idx, true)
        return
    else if context = "fullcategory"
        if cat >= 0 and cat < m.categories.Count()
            m.catIdx = cat
            m.savedLiveCatIdx = cat
            m.fullPanelMode = "loading"
            m.fullPanelWaiting = true
            RenderFullLivePanel()
            LoadItemsForCurrentCategory()
        end if
        return
    end if
    if idx >= 0
        DoOpenItem(idx)
    else
        targetCat = cat
        if targetCat < 0 then targetCat = m.catIdx
        if targetCat >= 0 and targetCat < m.categories.Count()
            m.catIdx = targetCat
            m.savedLiveCatIdx = targetCat
        end if
        m.gridState = "loading"
        m.region    = "grid"
        m.gridIdx   = 0
        m.rowOffset = 0
        SyncMenuVisibility()
        RenderCategories()
        RenderGrid()
        LoadItemsForCurrentCategory()
    end if
end sub

sub PinCancel()
    if m.NAV = invalid then return
    if m.navIdx < 0 then return
    if m.navIdx >= m.NAV.Count() then return
    if m.pinResetTimer <> invalid then m.pinResetTimer.control = "stop"
    m.pinResetTimer = invalid
    m.pinResetDlg = invalid
    m.adultPendingIdx = -1
    m.adultPendingCat = -1
    m.pinMode         = ""
    pinWasFullscreen = (m.pinContext = "fullchannel" or m.pinContext = "fullcategory")
    m.pinContext = ""
    if IsLiveSection(m.NAV[m.navIdx].id) and m.gridState = "locked"
        m.catIdx = m.savedLiveCatIdx
        m.liveCatCursor = m.catIdx
        m.gridState = Tern(m.items.Count() > 0, "ready", "empty")
    end if
    m.top.SetFocus(true)
    if pinWasFullscreen
        RenderFullLivePanel()
    else
        RenderCategories() : RenderGrid()
    end if
end sub

sub PinShowError(msg as String)
    dlg = CreateObject("roSGNode", "StandardMessageDialog")
    dlg.title   = "No se pudo validar el PIN"
    dlg.message = [msg]
    dlg.buttons = ["Aceptar"]
    dlg.ObserveField("wasClosed", "OnErrorDlgClosed")
    dlg.ObserveField("buttonSelected", "OnErrorDlgClosed")
    m.top.GetScene().dialog = dlg
end sub

sub OnErrorDlgClosed(event as Object)
    dlg = event.GetRoSGNode()
    if dlg <> invalid
        dlg.UnobserveField("wasClosed")
        dlg.UnobserveField("buttonSelected")
        dlg.close = true
    end if
    PinCancel()
end sub

function IsCatAdult(cat as Object) as Boolean
    name = LCase(SafeStr(cat.name))
    if InStr(name, "18") > 0 then return true
    if InStr(name, "adult") > 0 then return true
    if InStr(name, "xxx") > 0 then return true
    return false
end function

sub PinDispatch()
    if m.adultPendingCat < 0
        m.adultPendingCat = m.catIdx
    end if
    if not v4a10()
        PinShowCreate()
    else
        PinShowVerify()
    end if
end sub

sub KidsFilterGrid()
    if m.items = invalid then return
    keep = []
    for each it in m.items
        if not IsLocked(it) then keep.Push(it)
    end for
    if keep.Count() = m.items.Count() then return
    m.items = keep
    if m.gridIdx >= keep.Count() then m.gridIdx = Max(0, keep.Count() - 1)
    m.rowOffset = 0
    if keep.Count() = 0 and m.gridState = "ready" then m.gridState = "empty"
end sub
