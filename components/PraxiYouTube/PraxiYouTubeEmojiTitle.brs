' Títulos de YouTube con emojis (build 523).
' Sin emojis ni caracteres ocultos, el título usa su etiqueta de siempre. Con ellos, cada palabra es un Label y
' cada emoji con imagen (images/emoji, Noto Emoji 72 px; sin atribución en pantalla) es un Poster, todo dentro de
' un grupo. Las banderas (pares de indicadores regionales y banderas de subdivisión) y los emojis sin imagen se
' ocultan. El emoji mide lo mismo que el tamaño de la letra de la línea que lo contiene.
' Uso: EmojiTitleShow(etiqueta, grupo, valor, tamano, ancho, lineas). Las medidas y las fuentes se guardan en m.

' Muestra el título: la etiqueta de siempre si no hay emojis ni caracteres ocultos; si los hay, dibuja el grupo.
sub EmojiTitleShow(etiqueta as Object, grupo as Object, valor as Dynamic, tamano as Integer, ancho as Integer, lineas as Integer)
    if etiqueta = invalid then return
    texto = EmojiTitleStr(valor)
    datos = { emoji: false, oculto: false, piezas: [] }
    if EmojiTitleConUnicode(texto)
        datos = EmojiTitlePiezas(texto)
    end if
    if datos.emoji = false and datos.oculto = false
        EmojiTitleLimpia(grupo)
        if grupo <> invalid then grupo.visible = false
        etiqueta.text = texto
        etiqueta.visible = true
        return
    end if
    etiqueta.text = ""
    etiqueta.visible = false
    if grupo = invalid then return
    medida = EmojiTitleMedida(tamano)
    alto = EmojiTitleAlto(tamano, medida)
    lado = EmojiTitleLado(tamano)
    if lado > alto
        lado = alto
    end if
    espacio = EmojiTitleAncho(" ", tamano, medida)
    filas = EmojiTitleColoca(datos.piezas, ancho, lineas, tamano, medida, lado, espacio)
    EmojiTitleLimpia(grupo)
    grupo.translation = etiqueta.translation
    colorTexto = etiqueta.color
    for li = 0 to filas.Count() - 1
        y = li * alto
        for each it in filas[li]
            if it.p.t = "w"
                palabra = grupo.CreateChild("Label")
                palabra.translation = [it.x, y]
                palabra.font = EmojiTitleFuenteNodo(tamano)
                palabra.color = colorTexto
                palabra.text = it.p.s
            else
                imagen = grupo.CreateChild("Poster")
                imagen.translation = [it.x, y + ((alto - lado) \ 2)]
                imagen.width = lado
                imagen.height = lado
                imagen.loadDisplayMode = "scaleToFit"
                imagen.uri = "pkg:/components/PraxiYouTube/images/emoji/emoji_" + it.p.k + ".png"
            end if
        end for
    end for
    grupo.visible = true
end sub

' Quita los hijos del grupo antes de volver a dibujarlo o al pasar a texto simple.
sub EmojiTitleLimpia(grupo as Object)
    if grupo = invalid then return
    hijos = grupo.GetChildren(-1, 0)
    if hijos = invalid then return
    if hijos.Count() > 0 then grupo.RemoveChildren(hijos)
end sub

' Valor de texto seguro: cadena vacía si el valor no es una cadena.
function EmojiTitleStr(val as Dynamic) as String
    if val = invalid then return ""
    if GetInterface(val, "ifString") <> invalid then return val
    return ""
end function

' ¿Hay caracteres por encima de U+1FFF? Sin ellos no puede haber emojis ni caracteres ocultos.
function EmojiTitleConUnicode(texto as String) as Boolean
    for i = 1 to Len(texto)
        if Asc(Mid(texto, i, 1)) >= 8192 then return true
    end for
    return false
end function

' Separa el texto en palabras, emojis y caracteres ocultos. Trabaja con puntos de código Unicode.
function EmojiTitlePiezas(texto as String) as Object
    cps = []
    chs = []
    for i = 1 to Len(texto)
        ch = Mid(texto, i, 1)
        cps.Push(Asc(ch))
        chs.Push(ch)
    end for
    st = { piezas: [], palabra: "", palabraSp: false, espacio: false, emoji: false, oculto: false }
    n = cps.Count()
    j = 0
    while j < n
        c = cps[j]
        if c = 32
            EmojiTitleCierra(st)
            st.espacio = true
            j = j + 1
        else if EmojiTitleInvisible(c) or (c >= 127462 and c <= 127487)
            st.oculto = true
            j = j + 1
        else
            cl = EmojiTitleCluster(cps, j)
            if cl.ok = true
                clave = EmojiTitleClave(cl.codigos)
                if EmojiTitleBandera(cl.codigos) = false and EmojiIndexHas(clave)
                    EmojiTitleEmoji(st, clave)
                    j = cl.fin
                else if c >= 126976
                    st.oculto = true
                    j = cl.fin
                else
                    EmojiTitleAgrega(st, chs[j])
                    j = j + 1
                end if
            else
                EmojiTitleAgrega(st, chs[j])
                j = j + 1
            end if
        end if
    end while
    EmojiTitleCierra(st)
    return { piezas: st.piezas, emoji: st.emoji, oculto: st.oculto }
end function

' Cierra la palabra en curso y la añade como pieza.
sub EmojiTitleCierra(st as Object)
    if st.palabra <> ""
        st.piezas.Push({ t: "w", s: st.palabra, sp: st.palabraSp })
        st.palabra = ""
    end if
end sub

' Añade un carácter de texto a la palabra en curso; si la palabra empieza aquí, toma el espacio previo.
sub EmojiTitleAgrega(st as Object, ch as String)
    if st.palabra = ""
        st.palabraSp = st.espacio
        st.espacio = false
    end if
    st.palabra = st.palabra + ch
end sub

' Añade un emoji con imagen como pieza, después de cerrar la palabra en curso.
sub EmojiTitleEmoji(st as Object, clave as String)
    EmojiTitleCierra(st)
    st.piezas.Push({ t: "e", k: clave, sp: st.espacio })
    st.espacio = false
    st.emoji = true
end sub

' Grupo de código que empieza en j. ok = false cuando el carácter no puede ser emoji: los dígitos, # y * solo lo son
' con keycap (20E3); © ® y ™ solo con el selector FE0F; por debajo de U+2000 nunca lo son.
function EmojiTitleCluster(cps as Object, j as Integer) as Object
    n = cps.Count()
    c = cps[j]
    k = j + 1
    if c = 35 or c = 42 or (c >= 48 and c <= 57)
        if EmojiTitleEn(cps, k, 65039)
            k = k + 1
        end if
        if EmojiTitleEn(cps, k, 8419)
            return { ok: true, codigos: [c, 8419], fin: k + 1 }
        end if
        return { ok: false, codigos: [], fin: j + 1 }
    end if
    if c = 169 or c = 174 or c = 8482
        if EmojiTitleEn(cps, k, 65039)
            return { ok: true, codigos: [c, 65039], fin: k + 1 }
        end if
        return { ok: false, codigos: [], fin: j + 1 }
    end if
    if c < 8192
        return { ok: false, codigos: [], fin: j + 1 }
    end if
    codigos = [c]
    while k < n
        d = cps[k]
        if d = 65039 or d = 8419 or (d >= 127995 and d <= 127999) or (d >= 917504 and d <= 917631)
            codigos.Push(d)
            k = k + 1
        else if d = 8205 and EmojiTitleSinAscii(cps, k + 1)
            codigos.Push(d)
            codigos.Push(cps[k + 1])
            k = k + 2
        else
            exit while
        end if
    end while
    return { ok: true, codigos: codigos, fin: k }
end function

' ¿El punto de código de la posición p es el valor indicado?
function EmojiTitleEn(cps as Object, p as Integer, valor as Integer) as Boolean
    if p >= cps.Count() then return false
    return cps[p] = valor
end function

' ¿Hay un punto de código no ASCII en la posición p? (unión con ZWJ)
function EmojiTitleSinAscii(cps as Object, p as Integer) as Boolean
    if p >= cps.Count() then return false
    return cps[p] >= 128
end function

' Bandera de subdivisión: secuencia con etiquetas de subdivisión (U+E0020 a U+E007F).
function EmojiTitleBandera(codigos as Object) as Boolean
    for each d in codigos
        if d >= 917504 and d <= 917631 then return true
    end for
    return false
end function

' Clave de imagen igual que en el nombre del archivo: «u» más el hexadecimal de cada punto de código, unidos con «_».
' El selector de variación FE0F no forma parte de la clave.
function EmojiTitleClave(codigos as Object) as String
    clave = ""
    for each d in codigos
        if d <> 65039
            if clave = ""
                clave = "u"
            else
                clave = clave + "_"
            end if
            clave = clave + EmojiTitleHex(d)
        end if
    end for
    return clave
end function

' Hexadecimal en minúsculas, con al menos cuatro dígitos.
function EmojiTitleHex(valor as Integer) as String
    digitos = "0123456789abcdef"
    texto = ""
    resto = valor
    while resto > 0 or Len(texto) < 4
        r = resto MOD 16
        texto = Mid(digitos, r + 1, 1) + texto
        resto = resto \ 16
    end while
    return texto
end function

' Caracteres sin forma propia: marcas de unión y dirección, selectores de variación, etiquetas de subdivisión, BOM.
function EmojiTitleInvisible(c as Integer) as Boolean
    if c >= 8203 and c <= 8207 then return true
    if c >= 8288 and c <= 8292 then return true
    if c >= 65024 and c <= 65039 then return true
    if c = 65279 or c = 8419 then return true
    if c >= 917504 and c <= 917631 then return true
    return false
end function

' Medida del sistema (roFont) para el tamaño dado; si no hay, devuelve invalid y las medidas se estiman.
function EmojiTitleMedida(tamano as Integer) as Dynamic
    if m.emojiMedidas = invalid
        m.emojiMedidas = {}
    end if
    clave = tamano.ToStr()
    if m.emojiMedidas.DoesExist(clave) then return m.emojiMedidas[clave]
    medida = invalid
    registro = CreateObject("roFontRegistry")
    if registro <> invalid then medida = registro.GetDefaultFont(tamano, true, false)
    m.emojiMedidas[clave] = medida
    return medida
end function

' Ancho del texto en píxeles con la medida del sistema; sin medida, estimación por caracteres.
function EmojiTitleAncho(texto as String, tamano as Integer, medida as Dynamic) as Integer
    if medida <> invalid then return Int(medida.GetOneLineWidth(texto, 4000))
    return (Len(texto) * tamano * 6) \ 10
end function

' Altura de línea: paso vertical entre filas de un título.
function EmojiTitleAlto(tamano as Integer, medida as Dynamic) as Integer
    if medida <> invalid
        alto = Int(medida.GetOneLineHeight())
        if alto > 0 then return alto
    end if
    return (tamano * 12) \ 10
end function

' Lado del emoji: el tamaño de la fuente en píxeles, es decir, lo que mide la letra de su línea.
function EmojiTitleLado(tamano as Integer) as Integer
    return tamano
end function

' Fuente de las palabras: un nodo Font por tamaño, en negrita del sistema (font:BoldSystemFontFile).
function EmojiTitleFuenteNodo(tamano as Integer) as Object
    if m.emojiNodos = invalid
        m.emojiNodos = {}
    end if
    clave = tamano.ToStr()
    if m.emojiNodos.DoesExist(clave) then return m.emojiNodos[clave]
    fuente = CreateObject("roSGNode", "Font")
    fuente.uri = "font:BoldSystemFontFile"
    fuente.size = tamano
    m.emojiNodos[clave] = fuente
    return fuente
end function

' Reparte las piezas en filas por ancho, cortando en los espacios. Si no caben en «lineas» filas, la última termina en «...».
function EmojiTitleColoca(piezas as Object, ancho as Integer, lineas as Integer, tamano as Integer, medida as Dynamic, lado as Integer, espacio as Integer) as Object
    filas = []
    actual = []
    actualAncho = 0
    cortado = false
    for each p in piezas
        pw = lado
        if p.t = "w"
            pw = EmojiTitleAncho(p.s, tamano, medida)
        end if
        hueco = 0
        if actual.Count() > 0 and p.sp = true
            hueco = espacio
        end if
        if actual.Count() > 0 and actualAncho + hueco + pw > ancho
            if filas.Count() + 1 >= lineas
                cortado = true
                exit for
            end if
            filas.Push(actual)
            actual = []
            actualAncho = 0
            hueco = 0
        end if
        actual.Push({ p: p, x: actualAncho + hueco, w: pw })
        actualAncho = actualAncho + hueco + pw
    end for
    if actual.Count() > 0 then filas.Push(actual)
    if cortado then EmojiTitleElipsis(filas[filas.Count() - 1], ancho, tamano, medida)
    return filas
end function

' Termina la última fila con «...»: recorta la última palabra o quita piezas hasta que quepa.
sub EmojiTitleElipsis(linea as Object, ancho as Integer, tamano as Integer, medida as Dynamic)
    anchoPuntos = EmojiTitleAncho("...", tamano, medida)
    while linea.Count() > 0
        ultima = linea[linea.Count() - 1]
        if ultima.x + ultima.w + anchoPuntos <= ancho
            exit while
        end if
        if ultima.p.t = "w"
            if Len(ultima.p.s) > 1
                ultima.p.s = Left(ultima.p.s, Len(ultima.p.s) - 1)
                ultima.w = EmojiTitleAncho(ultima.p.s, tamano, medida)
            else
                linea.Pop()
            end if
        else
            linea.Pop()
        end if
    end while
    x = 0
    if linea.Count() > 0
        ultima = linea[linea.Count() - 1]
        x = ultima.x + ultima.w
    end if
    linea.Push({ p: { t: "w", s: "...", sp: false }, x: x, w: anchoPuntos })
end sub
