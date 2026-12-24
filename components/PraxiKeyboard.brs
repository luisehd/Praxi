' PraxiKeyboard.brs
' Teclado propio de Praxi (build 406): cuadrícula de 7 columnas, mayúsculas al inicio y botón Aa para minúsculas.
' Solo español: letras con ñ, dígitos y símbolos con 123/ABC. Contador de caracteres con maxLen.
' Contrato: title, text, buttons, maxLen; salidas buttonSelected y wasClosed; cierre con close = true.
' Flujo del llamador: fijar campos -> agregar el nodo al árbol -> callFunc("Open", foco_previo).
' El componente solo emite buttonSelected; el llamador decide si cierra (close = true).

sub init()
    m.closed = false
    m.text = ""
    m.upper = true
    m.page = "abc"
    m.area = "keys"
    m.row = 0
    m.col = 0
    m.btn = 0
    m.maxLen = 120
    m.prevFocus = invalid
    m.keyBgs = []
    m.keyLabels = []
    m.btnNodes = []
    m.titleLabel = m.top.FindNode("titleLabel")
    m.fieldText = m.top.FindNode("fieldText")
    m.counterLabel = m.top.FindNode("counterLabel")
    m.keysGroup = m.top.FindNode("keys")
    m.buttonsGroup = m.top.FindNode("buttonsGroup")
    m.titleLabel.font = ThemeFont(40, true)
    m.fieldText.font = ThemeFont(44, false)
    m.counterLabel.font = ThemeFont(26, false)
    m.top.ObserveField("close", "OnCloseRequested")
    BuildPage()
end sub

' Lo llama el llamador después de agregar el nodo. prev = nodo que tenía el foco.
sub Open(prev as Dynamic)
    m.closed = false
    m.prevFocus = prev
    if m.top.maxLen > 0 then m.maxLen = m.top.maxLen
    m.text = PkText(m.top.text)
    m.titleLabel.text = PkText(m.top.title)
    m.page = "abc"
    m.upper = true
    m.area = "keys"
    m.row = 0
    m.col = 0
    m.btn = 0
    BuildPage()
    BuildButtons()
    RefreshAll()
    m.top.setFocus(true)
end sub

' ---------- Utilidades ----------
' Tecla de n unidades: 150 px por unidad y 14 px de separación entre unidades.
function PkKeyW(units as Integer) as Integer
    return units * 150 + (units - 1) * 14
end function

function PkText(val as Dynamic) as String
    if val = invalid then return ""
    if GetInterface(val, "ifString") <> invalid then return val
    return ""
end function

function PkUpper(v as String) as String
    if v = "ñ" then return "Ñ"
    return UCase(v)
end function

function PkLower(v as String) as String
    if v = "Ñ" then return "ñ"
    return LCase(v)
end function

function PkCase(v as String) as String
    if m.upper = true then return PkUpper(v)
    return PkLower(v)
end function

' ---------- Páginas ----------
function PkChar(v as String) as Object
    return { label: v, value: v, action: "char", units: 1 }
end function

function PkSpecial(label as String, action as String, units as Integer) as Object
    return { label: label, value: "", action: action, units: units }
end function

function PkCharKeys(chars as Object) as Object
    out = []
    for each ch in chars
        out.Push(PkChar(ch))
    end for
    return out
end function

function PkLetterRows() as Object
    rows = []
    rows.Push(PkCharKeys(["a", "b", "c", "d", "e", "f", "g"]))
    rows.Push(PkCharKeys(["h", "i", "j", "k", "l", "m", "n"]))
    rows.Push(PkCharKeys(["ñ", "o", "p", "q", "r", "s", "t"]))
    lastRow = PkCharKeys(["u", "v", "w", "x", "y", "z"])
    lastRow.Push(PkSpecial("Borrar", "back", 1))
    rows.Push(lastRow)
    rows.Push([PkSpecial("123", "mode", 1), PkSpecial("Aa", "case", 1), PkSpecial("Espacio", "space", 3), PkSpecial("Limpiar", "clear", 2)])
    return rows
end function

function PkSymbolRows() as Object
    rows = []
    rows.Push(PkCharKeys(["1", "2", "3", "4", "5", "6", "7"]))
    rows.Push(PkCharKeys(["8", "9", "0", ".", ",", "-", "_"]))
    rows.Push(PkCharKeys(["@", "#", "&", "%", "(", ")", "?"]))
    rows.Push(PkCharKeys(["!", chr(34), "+", "*", "/", ":", "="]))
    rows.Push([PkSpecial("ABC", "mode", 1), PkSpecial("Espacio", "space", 3), PkSpecial("Borrar", "back", 1), PkSpecial("Limpiar", "clear", 2)])
    return rows
end function

sub BuildPage()
    if m.page = "sym"
        m.pageRows = PkSymbolRows()
    else
        m.pageRows = PkLetterRows()
    end if
    m.keysGroup.RemoveChildren(m.keysGroup.GetChildren(-1, 0))
    m.keyBgs = []
    m.keyLabels = []
    for r = 0 to m.pageRows.Count() - 1
        row = m.pageRows[r]
        total = 0
        for each k in row
            total = total + PkKeyW(k.units)
        end for
        total = total + (row.Count() - 1) * 14
        x = Int(360 + (1200 - total) / 2)
        y = 350 + r * 96
        bgRow = []
        lblRow = []
        for c = 0 to row.Count() - 1
            k = row[c]
            w = PkKeyW(k.units)
            g = m.keysGroup.CreateChild("Group")
            g.translation = [x, y]
            bg = g.CreateChild("Rectangle")
            bg.width = w
            bg.height = 84
            lbl = g.CreateChild("Label")
            lbl.width = w
            lbl.height = 84
            lbl.horizAlign = "center"
            lbl.vertAlign = "center"
            if k.action = "char"
                lbl.font = ThemeFont(34, true)
            else
                lbl.font = ThemeFont(24, true)
            end if
            bgRow.Push(bg)
            lblRow.Push(lbl)
            x = x + w + 14
        end for
        m.keyBgs.Push(bgRow)
        m.keyLabels.Push(lblRow)
    end for
end sub

' Visualmente: Cancelar a la izquierda y el primer botón (Guardar, Buscar...) a la derecha, con relleno.
sub BuildButtons()
    m.buttonsGroup.RemoveChildren(m.buttonsGroup.GetChildren(-1, 0))
    m.btnNodes = []
    labels = m.top.buttons
    if labels = invalid or labels.Count() = 0 then labels = ["Listo", "Cancelar"]
    n = labels.Count()
    for i = 0 to n - 1
        g = m.buttonsGroup.CreateChild("Group")
        posBtn = n - 1 - i
        g.translation = [1520 - n * 324 + posBtn * 324, 880]
        bg = g.CreateChild("Rectangle")
        bg.width = 300
        bg.height = 64
        lbl = g.CreateChild("Label")
        lbl.width = 300
        lbl.height = 64
        lbl.horizAlign = "center"
        lbl.vertAlign = "center"
        lbl.font = ThemeFont(26, true)
        lbl.text = PkText(labels[i])
        m.btnNodes.Push({ bg: bg, lbl: lbl, primary: (i = 0) })
    end for
end sub

' ---------- Dibujo ----------
sub RefreshAll()
    shown = m.text
    if Len(shown) > 40 then shown = "..." + Mid(shown, Len(shown) - 37)
    m.fieldText.text = shown + "|"
    m.counterLabel.text = Len(m.text).ToStr() + "/" + m.maxLen.ToStr()
    for r = 0 to m.pageRows.Count() - 1
        row = m.pageRows[r]
        for c = 0 to row.Count() - 1
            k = row[c]
            text = k.label
            if k.action = "char" then text = PkCase(k.value)
            m.keyLabels[r][c].text = text
            if m.area = "keys" and r = m.row and c = m.col
                m.keyBgs[r][c].color = "0x3ED6C8FF"
                m.keyLabels[r][c].color = "0x0D242AFF"
            else
                m.keyBgs[r][c].color = "0x1D4E52FF"
                m.keyLabels[r][c].color = "0xF8F5EEFF"
            end if
        end for
    end for
    for i = 0 to m.btnNodes.Count() - 1
        b = m.btnNodes[i]
        focused = (m.area = "buttons" and i = m.btn)
        if b.primary = true
            if focused
                b.bg.color = "0x8BF2E8FF"
            else
                b.bg.color = "0x3ED6C8FF"
            end if
            b.lbl.color = "0x0D242AFF"
        else
            if focused
                b.bg.color = "0x3ED6C8FF"
                b.lbl.color = "0x0D242AFF"
            else
                b.bg.color = "0x1D4E52FF"
                b.lbl.color = "0xF8F5EEFF"
            end if
        end if
    end for
end sub

' ---------- Movimiento ----------
sub ClampCol()
    last = m.pageRows[m.row].Count() - 1
    if m.col > last then m.col = last
end sub

sub MoveFocus(dir as String)
    if m.area = "buttons"
        n = m.btnNodes.Count()
        ' El índice 0 (primario) está a la derecha: «izquierda» aumenta el índice.
        if dir = "left"
            if m.btn < n - 1 then m.btn = m.btn + 1
        else if dir = "right"
            if m.btn > 0 then m.btn = m.btn - 1
        else if dir = "up"
            m.area = "keys"
            m.row = m.pageRows.Count() - 1
            ClampCol()
        end if
    else
        if dir = "left"
            if m.col > 0 then m.col = m.col - 1
        else if dir = "right"
            if m.col < m.pageRows[m.row].Count() - 1 then m.col = m.col + 1
        else if dir = "up"
            if m.row > 0
                m.row = m.row - 1
                ClampCol()
            end if
        else if dir = "down"
            if m.row < m.pageRows.Count() - 1
                m.row = m.row + 1
                ClampCol()
            else
                m.area = "buttons"
                m.btn = 0
            end if
        end if
    end if
    RefreshAll()
end sub

' ---------- Acciones ----------
sub PressKey()
    k = m.pageRows[m.row][m.col]
    if k.action = "char"
        InsertText(PkCase(k.value))
    else if k.action = "space"
        InsertText(" ")
    else if k.action = "back"
        DeleteText()
    else if k.action = "case"
        m.upper = not m.upper
        RefreshAll()
    else if k.action = "mode"
        TogglePage()
    else if k.action = "clear"
        ClearText()
    end if
end sub

sub InsertText(ch as String)
    if Len(m.text) >= m.maxLen then return
    m.text = m.text + ch
    m.top.text = m.text
    RefreshAll()
end sub

sub DeleteText()
    if Len(m.text) > 0
        m.text = Left(m.text, Len(m.text) - 1)
        m.top.text = m.text
    end if
    RefreshAll()
end sub

sub ClearText()
    m.text = ""
    m.top.text = ""
    RefreshAll()
end sub

' 123 abre símbolos; ABC vuelve a letras. El foco queda en la tecla de cambio.
sub TogglePage()
    if m.page = "abc"
        m.page = "sym"
    else
        m.page = "abc"
    end if
    BuildPage()
    m.area = "keys"
    for r = 0 to m.pageRows.Count() - 1
        row = m.pageRows[r]
        for c = 0 to row.Count() - 1
            if row[c].action = "mode"
                m.row = r
                m.col = c
            end if
        end for
    end for
    RefreshAll()
end sub

' Solo emite el botón; el llamador decide si cierra (close = true).
sub PressButton(idx as Integer)
    m.top.buttonSelected = idx
end sub

sub CloseKeyboard()
    if m.closed = true then return
    m.closed = true
    scene = m.top.GetScene()
    if scene <> invalid
        d = scene.dialog
        if d <> invalid and d.isSameNode(m.top) then scene.dialog = invalid
    end if
    m.top.wasClosed = true
    if m.prevFocus <> invalid then m.prevFocus.setFocus(true)
end sub

sub OnCloseRequested(event as Object)
    if event.GetData() = true then CloseKeyboard()
end sub

' ---------- Teclado físico ----------
' Las teclas Lit_ llegan codificadas (p. ej. Lit_%20 para espacio).
function PkLiteral(raw as String) as String
    return CreateObject("roUrlTransfer").Unescape(raw)
end function

function PkAllowed(ch as String) as Boolean
    if ch = "ñ" or ch = "Ñ" then return true
    if Len(ch) <> 1 then return false
    allowed = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789 .,/:-_?=@#&%()!'+*" + chr(34)
    return Instr(1, allowed, ch) > 0
end function

function onKeyEvent(key as String, press as Boolean) as Boolean
    if (not press) or m.closed = true then return false
    if key = "back" then
        CloseKeyboard()
    else if key = "left" then
        MoveFocus("left")
    else if key = "right" then
        MoveFocus("right")
    else if key = "up" then
        MoveFocus("up")
    else if key = "down" then
        MoveFocus("down")
    else if key = "OK" or key = "select" then
        if m.area = "buttons" then
            PressButton(m.btn)
        else
            PressKey()
        end if
    else if key = "Backspace" then
        DeleteText()
    else if key = "Enter" then
        PressButton(0)
    else if Left(key, 4) = "Lit_" then
        ch = PkLiteral(Mid(key, 5))
        if m.page = "abc" then ch = PkCase(ch)
        if PkAllowed(ch) then InsertText(ch)
    else
        return false
    end if
    return true
end function
