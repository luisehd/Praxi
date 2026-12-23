' Servidor HTTP local (build 371) para el manifiesto DASH filtrado de Invidious.
' Escucha sólo en 127.0.0.1:8899 y responde GET /dash.mpd con el texto de m.top.manifestText.
' Corre mientras la pantalla de YouTube con Invidious está abierta; se detiene con stopRequested.

sub init()
    m.top.functionName = "runInvLocalServer"
end sub

sub runInvLocalServer()
    m.top.listening = false
    addr = CreateObject("roSocketAddress")
    addr.setHostName("127.0.0.1")
    addr.setPort(8899)
    sock = CreateObject("roStreamSocket")
    sock.setReuseAddr(true)
    if not sock.setAddress(addr)
        print "[Praxi][YouTube][Inv] servidor local: no se pudo asociar 127.0.0.1:8899."
        return
    end if
    if not sock.listen(2)
        print "[Praxi][YouTube][Inv] servidor local: no se pudo escuchar en 8899."
        return
    end if
    m.top.listening = true
    print "[Praxi][YouTube][Inv] servidor local escuchando en 127.0.0.1:8899."
    while not m.top.stopRequested
        if sock.isReadable()
            conn = sock.accept()
            if conn <> invalid then InvSrvHandle(conn)
        else
            sleep(100)
        end if
    end while
    sock.close()
    m.top.listening = false
    print "[Praxi][YouTube][Inv] servidor local detenido."
end sub

sub InvSrvHandle(conn as Object)
    text = ""
    intentos = 0
    while intentos < 50 and Instr(1, text, chr(13) + chr(10) + chr(13) + chr(10)) = 0 and Len(text) < 8192
        if conn.isReadable()
            chunk = CreateObject("roByteArray")
            chunk.SetResize(1024, true)
            n = conn.receive(chunk, 0, 1024)
            if n > 0
                text = text + Left(chunk.ToAsciiString(), n)
            else
                intentos = intentos + 1
            end if
        else
            sleep(40)
            intentos = intentos + 1
        end if
    end while
    primera = ""
    fin = Instr(1, text, chr(13) + chr(10))
    if fin > 1 then primera = Left(text, fin - 1)
    partes = primera.Split(" ")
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
    bodyArr = CreateObject("roByteArray")
    bodyArr.FromAsciiString(cuerpo)
    cab = "HTTP/1.1 " + estado + chr(13) + chr(10) + "Content-Type: " + tipo + chr(13) + chr(10) + "Content-Length: " + bodyArr.Count().ToStr() + chr(13) + chr(10) + "Connection: close" + chr(13) + chr(10) + chr(13) + chr(10)
    resp = CreateObject("roByteArray")
    resp.FromAsciiString(cab)
    resp.Append(bodyArr)
    ruta = "?"
    if partes.Count() >= 2 then ruta = partes[1]
    enviados = InvSrvSend(conn, resp)
    print "[Praxi][YouTube][Inv] servidor local: ruta=" + ruta + " respuesta=" + estado + " bytes=" + enviados.ToStr() + " de " + resp.Count().ToStr()
    conn.close()
end sub

function InvSrvSend(conn as Object, buf as Object) as Integer
    total = buf.Count()
    enviados = 0
    reintentos = 0
    while enviados < total and reintentos < 500
        n = conn.send(buf, enviados, total - enviados)
        if n > 0
            enviados = enviados + n
        else
            reintentos = reintentos + 1
            sleep(20)
        end if
    end while
    return enviados
end function
