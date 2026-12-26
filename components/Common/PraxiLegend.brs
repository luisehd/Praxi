' Leyenda de controles compartida (pantalla de perfiles y menú principal).
' Mismo centrado y diseño en todas las pantallas que la usan (build 238).
function AppendProfileHint(hint as Object, action as String) as Object
    if hint = invalid then hint = []
    hint.Push(action)
    return hint
end function

' Texto que acompaña al símbolo: incluye los dos puntos (": Acción"), igual que las demás teclas.
function SymbolDescription(action as String, prefix as String, separator as Integer) as String
    return Mid(action, separator)
end function

function ProfileHintMeasuredWidth(label as Object) as Float
    if label = invalid then return 0.0
    bounds = label.BoundingRect()
    if bounds = invalid then return 0.0
    measuredWidth = bounds.width
    if measuredWidth < 0 then measuredWidth = 0.0
    return measuredWidth
end function

sub RenderProfileHint(container as Object, actions as Object, totalWidth as Integer, height as Integer, iconSize as Integer, textSize as Integer)
    if container = invalid then return
    container.RemoveChildren(container.GetChildren(-1, 0))
    if actions = invalid or actions.Count() = 0 then return

    symbolColumnW = iconSize - 18
    symbolGap = 6
    symbolLift = 3
    itemNodes = []
    itemWidths = []
    itemGaps = []
    contentWidth = 0.0
    totalGapWidth = 0.0

    ' Construye cada grupo y mide sus etiquetas con la fuente real antes de calcular el centrado.
    for each action in actions
        separator = Instr(1, action, ":")
        prefix = ""
        ' Trim: "asterisco : Ajustes" deja un espacio antes de los dos puntos; sin Trim no se reconoce el símbolo.
        if separator > 0 then prefix = Left(action, separator - 1).Trim()
        isSymbol = (prefix = "↑" or prefix = "↓" or prefix = "↑↓" or prefix = "asterisco")
        item = container.CreateChild("Group")
        itemNodes.Push(item)
        itemWidth = 0.0
        itemSymbolColumnW = symbolColumnW
        if prefix = "↑↓" then itemSymbolColumnW = iconSize + 4

        if isSymbol
            descriptionText = SymbolDescription(action, prefix, separator)

            if prefix = "asterisco"
                ' Asterisco como imagen de tres barras cruzadas en el centro exacto de su columna.
                starSize = iconSize - 20
                star = item.CreateChild("Poster")
                star.uri = "pkg:/images/profiles/legend_asterisk.png"
                star.width = starSize : star.height = starSize
                star.translation = [(symbolColumnW - starSize) / 2.0, (height - starSize) / 2.0 - symbolLift]
                star.loadDisplayMode = "scaleToFit"
                star.blendColor = "0x8FB0ABFF"
            else if prefix = "↑↓"
                ' Ambas flechas forman una sola tecla visual y comparten una única descripción.
                arrowSize = iconSize - 24
                arrowUp = item.CreateChild("Poster")
                arrowUp.uri = "pkg:/images/profiles/legend_arrow_up.png"
                arrowUp.width = arrowSize : arrowUp.height = arrowSize
                arrowUp.translation = [0, (height - arrowSize) / 2.0 - symbolLift]
                arrowUp.loadDisplayMode = "scaleToFit"
                arrowUp.blendColor = "0x8FB0ABFF"
                arrowDown = item.CreateChild("Poster")
                arrowDown.uri = "pkg:/images/profiles/legend_arrow_down.png"
                arrowDown.width = arrowSize : arrowDown.height = arrowSize
                arrowDown.translation = [arrowSize + 4, (height - arrowSize) / 2.0 - symbolLift]
                arrowDown.loadDisplayMode = "scaleToFit"
                arrowDown.blendColor = "0x8FB0ABFF"
            else
                ' Flecha como imagen centrada en su columna; no depende de la métrica de la fuente.
                arrowSize = iconSize - 16
                arrow = item.CreateChild("Poster")
                arrow.uri = Tern(prefix = "↑", "pkg:/images/profiles/legend_arrow_up.png", "pkg:/images/profiles/legend_arrow_down.png")
                arrow.width = arrowSize : arrow.height = arrowSize
                arrow.translation = [(itemSymbolColumnW - arrowSize) / 2.0, (height - arrowSize) / 2.0 - symbolLift]
                arrow.loadDisplayMode = "scaleToFit"
                arrow.blendColor = "0x8FB0ABFF"
            end if

            description = item.CreateChild("Label")
            description.translation = [itemSymbolColumnW + symbolGap, 0]
            description.width = 0 : description.height = height
            description.wrap = false
            description.horizAlign = "left" : description.vertAlign = "center"
            description.color = "0x8FB0ABFF" : description.font = ThemeFont(textSize, false)
            description.text = descriptionText
            itemWidth = itemSymbolColumnW + symbolGap + ProfileHintMeasuredWidth(description)
        else
            ' La tecla (antes de los dos puntos) va en negrita y la acción en texto regular.
            keyText = action
            restText = ""
            if separator > 0
                keyText = Left(action, separator - 1)
                restText = Mid(action, separator)
            end if

            keyLabel = item.CreateChild("Label")
            keyLabel.translation = [0, 0] : keyLabel.width = 0 : keyLabel.height = height
            keyLabel.wrap = false
            keyLabel.horizAlign = "left" : keyLabel.vertAlign = "center"
            keyLabel.color = "0x8FB0ABFF" : keyLabel.font = ThemeFont(textSize, true)
            keyLabel.text = keyText
            keyWidth = ProfileHintMeasuredWidth(keyLabel)
            itemWidth = keyWidth

            if restText <> ""
                restLabel = item.CreateChild("Label")
                restLabel.translation = [keyWidth, 0] : restLabel.width = 0 : restLabel.height = height
                restLabel.wrap = false
                restLabel.horizAlign = "left" : restLabel.vertAlign = "center"
                restLabel.color = "0x8FB0ABFF" : restLabel.font = ThemeFont(textSize, false)
                restLabel.text = restText
                itemWidth = itemWidth + ProfileHintMeasuredWidth(restLabel)
            end if
        end if

        if itemWidth < 1 then itemWidth = 1.0
        itemWidths.Push(itemWidth)
        contentWidth = contentWidth + itemWidth
    end for

    if actions.Count() > 1
        for i = 0 to actions.Count() - 2
            nextAction = actions[i + 1]
            nextSeparator = Instr(1, nextAction, ":")
            nextPrefix = ""
            if nextSeparator > 0 then nextPrefix = Left(nextAction, nextSeparator - 1).Trim()
            gap = 40
            if nextPrefix = "asterisco" then gap = 40
            itemGaps.Push(gap)
            totalGapWidth = totalGapWidth + gap
        end for
    end if

    rowWidth = contentWidth + totalGapWidth
    startX = (totalWidth - rowWidth) / 2.0
    if startX < 0 then startX = 0
    cursorX = startX
    for i = 0 to itemNodes.Count() - 1
        itemNodes[i].translation = [cursorX, 0]
        cursorX = cursorX + itemWidths[i]
        if i < itemGaps.Count() then cursorX = cursorX + itemGaps[i]
    end for
end sub
