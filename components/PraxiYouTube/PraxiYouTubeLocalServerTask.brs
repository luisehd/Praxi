' Servidor HTTP local (build 396) para el manifiesto DASH filtrado de Invidious.
' Escucha sólo en 127.0.0.1:8899 y responde GET /dash.mpd con el texto de m.top.manifestText.
' No bloqueante: un roMessagePort atiende el socket de escucha y cada
' conexión (lectura y escritura por eventos). No hay sleep ni esperas dentro de la Task.
' Cada conexión tiene un tiempo límite de 8 s. Corre mientras la pantalla de YouTube con Invidious
' está abierta; se detiene con stopRequested.

sub init()
    m.top.functionName = "runInvLocalServer"
end sub

sub runInvLocalServer()
    m.top.listening = false
    port = CreateObject("roMessagePort")
    addr = CreateObject("roSocketAddress")
    addr.setHostName("127.0.0.1")
    addr.setPort(8899)
    sock = CreateObject("roStreamSocket")
    sock.setReuseAddr(true)
    if not sock.setAddress(addr)
        PraxiLogWrite("[Praxi][YouTube][Inv] servidor local: no se pudo asociar 127.0.0.1:8899.")
        return
    end if
    if not sock.listen(4)
        PraxiLogWrite("[Praxi][YouTube][Inv] servidor local: no se pudo escuchar en 8899.")
        return
    end if
    sock.setMessagePort(port)
    sock.notifyReadable(true)
    sockId = sock.getID()
    conexiones = {}
    m.top.listening = true
    PraxiLogWrite("[Praxi][YouTube][Inv] servidor local escuchando en 127.0.0.1:8899.")
    while not m.top.stopRequested
        msg = port.waitMessage(250)
        if type(msg) = "roSocketEvent"
            idEvento = msg.getSocketID()
            if idEvento = sockId
                InvSrvAccept(sock, port, conexiones)
            else
                clave = idEvento.ToStr()
                if conexiones.DoesExist(clave) then InvSrvEvent(conexiones, clave)
            end if
        end if
        InvSrvExpira(conexiones)
    end while
    for each clave in conexiones.Keys()
        InvSrvCierra(conexiones, clave)
    end for
    sock.close()
    m.top.listening = false
    PraxiLogWrite("[Praxi][YouTube][Inv] servidor local detenido.")
end sub

sub InvSrvAccept(sock as Object, port as Object, conexiones as Object)
    c = sock.accept()
    if c = invalid then return
    c.setMessagePort(port)
    c.notifyReadable(true)
    clave = c.getID().ToStr()
    conexiones[clave] = { socket: c, texto: "", buffer: invalid, indice: 0, inicio: CreateObject("roDateTime").AsSeconds(), estado: "leer", salida: invalid, enviados: 0 }
    PraxiLogWrite("[Praxi][YouTube][Inv] servidor local: conexion aceptada id=" + clave)
end sub

' Evento de una conexión: en "leer" recibe la petición; en "escribir" envía la respuesta por partes.
sub InvSrvEvent(conexiones as Object, clave as String)
    conn = conexiones[clave]
    if conn.estado = "leer"
        ' Se lee sólo lo que el socket tiene disponible (GetCountRcvBuf); pedir más devuelve -1.
        ' Buffer que crece por índice y Receive(buffer, indice, longitud).
        disponibles = conn.socket.GetCountRcvBuf()
        if disponibles <= 0 then return
        longitud = disponibles
        if longitud > 65536 then longitud = 65536
        if conn.buffer = invalid
            conn.buffer = CreateObject("roByteArray")
            conn.indice = 0
        end if
        tamano = conn.indice + longitud
        if conn.buffer.Count() < tamano then conn.buffer[tamano - 1] = 0
        n = conn.socket.Receive(conn.buffer, conn.indice, longitud)
        PraxiLogWrite("[Praxi][YouTube][Inv] servidor local: lectura id=" + clave + " disponibles=" + disponibles.ToStr() + " bytes=" + n.ToStr() + " estado=" + conn.socket.status().ToStr() + " eOK=" + conn.socket.eOK().ToStr())
        if n <= 0 then return
        conn.indice = conn.indice + n
        conn.texto = conn.buffer.ToAsciiString()
        conn.texto = Left(conn.texto, conn.indice)
        if Instr(1, conn.texto, chr(13) + chr(10) + chr(13) + chr(10)) > 0
            InvSrvPrepara(conexiones, clave)
        else if Len(conn.texto) > 8192
            InvSrvCierra(conexiones, clave)
        end if
    else if conn.estado = "escribir"
        falta = conn.salida.Count() - conn.enviados
        n = conn.socket.send(conn.salida, conn.enviados, falta)
        if n < 0
            PraxiLogWrite("[Praxi][YouTube][Inv] servidor local: envio fallido id=" + clave + " estado=" + conn.socket.status().ToStr())
            InvSrvCierra(conexiones, clave)
            return
        end if
        conn.enviados = conn.enviados + n
        if conn.enviados >= conn.salida.Count()
            PraxiLogWrite("[Praxi][YouTube][Inv] servidor local: respuesta completa bytes=" + conn.enviados.ToStr())
            InvSrvCierra(conexiones, clave)
        end if
    end if
end sub

' Arma la respuesta de la petición recibida y pasa la conexión a escritura.
sub InvSrvPrepara(conexiones as Object, clave as String)
    conn = conexiones[clave]
    primera = ""
    fin = Instr(1, conn.texto, chr(13) + chr(10))
    if fin > 1 then primera = Left(conn.texto, fin - 1)
    partes = primera.Split(" ")
    ruta = "?"
    if partes.Count() >= 2 then ruta = partes[1]
    PraxiLogWrite("[Praxi][YouTube][Inv] servidor local: peticion recibida ruta=" + ruta)
    manifiesto = m.top.manifestText
    if manifiesto = invalid then manifiesto = ""
    if partes.Count() >= 2 and partes[0] = "GET" and partes[1] = "/dash.mpd" and manifiesto <> ""
        cuerpo = manifiesto
        estado = "200 OK"
        tipo = "application/dash+xml"
    else
        cuerpo = "No encontrado"
        estado = "404 Not Found"
        tipo = "text/plain"
    end if
    cuerpoArr = CreateObject("roByteArray")
    cuerpoArr.FromAsciiString(cuerpo)
    cab = "HTTP/1.1 " + estado + chr(13) + chr(10) + "Content-Type: " + tipo + chr(13) + chr(10) + "Content-Length: " + cuerpoArr.Count().ToStr() + chr(13) + chr(10) + "Connection: close" + chr(13) + chr(10) + chr(13) + chr(10)
    salida = CreateObject("roByteArray")
    salida.FromAsciiString(cab)
    salida.Append(cuerpoArr)
    conn.salida = salida
    conn.enviados = 0
    conn.estado = "escribir"
    conn.socket.notifyReadable(false)
    conn.socket.notifyWritable(true)
    PraxiLogWrite("[Praxi][YouTube][Inv] servidor local: respuesta=" + estado + " total=" + salida.Count().ToStr())
end sub

' Cierra conexiones que no terminan en 8 s (evita que se acumulen).
sub InvSrvExpira(conexiones as Object)
    if conexiones.Count() = 0 then return
    ahora = CreateObject("roDateTime").AsSeconds()
    for each clave in conexiones.Keys()
        if ahora - conexiones[clave].inicio > 8
            PraxiLogWrite("[Praxi][YouTube][Inv] servidor local: tiempo agotado id=" + clave)
            InvSrvCierra(conexiones, clave)
        end if
    end for
end sub

sub InvSrvCierra(conexiones as Object, clave as String)
    if conexiones.DoesExist(clave) <> true then return
    conn = conexiones[clave]
    conn.socket.close()
    conexiones.Delete(clave)
    PraxiLogWrite("[Praxi][YouTube][Inv] servidor local: conexion cerrada id=" + clave)
end sub
