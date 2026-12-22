' Teclado propio en español para el canal de YouTube (build 353).
' Letras A-Z con Ñ, dígitos y símbolos @ _ - . Sin acentos. No modifica el teclado de búsqueda de Playlet.

sub init()
    m.text = ""
    m.index = 0
    m.cells = []
    m.keys = InvKbKeys()
    m.textLabel = m.top.FindNode("kbText")
    m.hint = m.top.FindNode("kbHint")
    m.grid = m.top.FindNode("kbGrid")
    m.hint.text = "Flechas para moverte, OK para elegir, Atrás para cancelar."
    BuildInvKbGrid()
    m.top.visible = false
end sub

function InvKbKeys() as Object
    keys = []
    for each c in ["A", "B", "C", "D", "E", "F", "G", "H", "I", "J", "K", "L", "M", "N", "Ñ", "O", "P", "Q", "R", "S", "T", "U", "V", "W", "X", "Y", "Z"]
        keys.Push(c)
    end for
    for each d in ["0", "1", "2", "3", "4", "5", "6", "7", "8", "9"]
        keys.Push(d)
    end for
    for each s in ["@", "_", "-", "."]
        keys.Push(s)
    end for
    keys.Push("ESPACIO")
    keys.Push("BORRAR")
    keys.Push("ACEPTAR")
    keys.Push("CANCELAR")
    return keys
end function

sub BuildInvKbGrid()
    cellW = 200
    cellH = 88
    for i = 0 to m.keys.Count() - 1
        row = Int(i / 8)
        col = i - row * 8
        cell = CreateObject("roSGNode", "Group")
        cell.translation = [col * cellW, row * cellH]
        bg = CreateObject("roSGNode", "Rectangle")
        bg.width = 190
        bg.height = 78
        bg.color = "0x1E3A42FF"
        cell.appendChild(bg)
        lbl = CreateObject("roSGNode", "Label")
        lbl.width = 190
        lbl.height = 78
        lbl.horizAlign = "center"
        lbl.vertAlign = "center"
        lbl.color = "0xF8F5EEFF"
        lbl.text = m.keys[i]
        cell.appendChild(lbl)
        m.grid.appendChild(cell)
        m.cells.Push({ bg: bg })
    end for
    UpdateInvKbFocus()
end sub

sub UpdateInvKbFocus()
    for i = 0 to m.cells.Count() - 1
        if i = m.index
            m.cells[i].bg.color = "0xF2B94BFF"
        else
            m.cells[i].bg.color = "0x1E3A42FF"
        end if
    end for
end sub

function Open(initial as String) as Boolean
    m.text = initial
    m.index = 0
    m.textLabel.text = m.text
    m.top.visible = true
    UpdateInvKbFocus()
    m.top.SetFocus(true)
    return true
end function

sub MoveInvKb(dx as Integer, dy as Integer)
    n = m.keys.Count()
    row = Int(m.index / 8)
    col = m.index - row * 8
    col = col + dx
    row = row + dy
    if col < 0 or col > 7 or row < 0 then return
    newIndex = row * 8 + col
    if newIndex >= n then return
    m.index = newIndex
    UpdateInvKbFocus()
end sub

sub CloseInvKb(accepted as Boolean)
    m.top.visible = false
    m.top.result = { accepted: accepted, text: m.text }
end sub

sub PressInvKbKey()
    k = m.keys[m.index]
    if k = "ACEPTAR"
        CloseInvKb(true)
        return
    end if
    if k = "CANCELAR"
        CloseInvKb(false)
        return
    end if
    if k = "BORRAR"
        if Len(m.text) > 0 then m.text = Left(m.text, Len(m.text) - 1)
    else if k = "ESPACIO"
        m.text = m.text + " "
    else
        m.text = m.text + k
    end if
    m.textLabel.text = m.text
end sub

function OnKeyEvent(key as String, press as Boolean) as Boolean
    if press <> true then return false
    if key = "back"
        CloseInvKb(false)
        return true
    end if
    if key = "left"
        MoveInvKb(-1, 0)
        return true
    end if
    if key = "right"
        MoveInvKb(1, 0)
        return true
    end if
    if key = "up"
        MoveInvKb(0, -1)
        return true
    end if
    if key = "down"
        MoveInvKb(0, 1)
        return true
    end if
    if key = "OK"
        PressInvKbKey()
        return true
    end if
    return false
end function
