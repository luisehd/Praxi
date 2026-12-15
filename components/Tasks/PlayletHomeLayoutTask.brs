' Lee y analiza la configuración de secciones de Inicio fuera del hilo de interfaz.
sub init()
    m.top.functionName = "LoadPlayletHomeLayout"
end sub

sub LoadPlayletHomeLayout()
    additionalFeeds = []
    layoutText = ReadAsciiFile("pkg:/playlet-home-layout.json5")
    if layoutText <> invalid and layoutText <> ""
        parsedFeeds = ParseJson(layoutText)
        if Type(parsedFeeds) = "roArray"
            additionalFeeds = parsedFeeds
        end if
    end if
    m.top.result = additionalFeeds
end sub
