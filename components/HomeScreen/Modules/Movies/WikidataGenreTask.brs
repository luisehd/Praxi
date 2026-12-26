' WikidataGenreTask.brs
' Consulta Wikidata (SPARQL, sin clave) las películas de un género y devuelve claves "titulo_normalizado|año".
' Si la consulta falla o no responde, devuelve ok = false; la interfaz lo muestra como estado.

sub init()
    m.top.functionName = "runWikidataGenre"
end sub

' Las tareas no cargan source/, así que SafeStr no está disponible aquí.
function WdText(val as Dynamic) as String
    if val = invalid then return ""
    if GetInterface(val, "ifString") <> invalid then return val
    return ""
end function

function WdNormTitle(s as String) as String
    t = LCase(s)
    t = CreateObject("roRegex", "\([^)]*\)|\[[^\]]*\]", "").ReplaceAll(t, "")
    t = CreateObject("roRegex", "[áàâä]", "").ReplaceAll(t, "a")
    t = CreateObject("roRegex", "[éèêë]", "").ReplaceAll(t, "e")
    t = CreateObject("roRegex", "[íìîï]", "").ReplaceAll(t, "i")
    t = CreateObject("roRegex", "[óòôö]", "").ReplaceAll(t, "o")
    t = CreateObject("roRegex", "[úùûü]", "").ReplaceAll(t, "u")
    t = CreateObject("roRegex", "ñ", "").ReplaceAll(t, "n")
    t = CreateObject("roRegex", "ç", "").ReplaceAll(t, "c")
    t = CreateObject("roRegex", "[^a-z0-9]", "").ReplaceAll(t, "")
    return t
end function

sub runWikidataGenre()
    qid = WdText(m.top.qid)
    ok = false
    keys = []
    if CreateObject("roRegex", "^Q[0-9]+$", "").IsMatch(qid) = false
        m.top.result = { qid: qid, ok: false, keys: keys }
        return
    end if
    query = "SELECT ?label ?year WHERE { ?film wdt:P31 wd:Q11424 ; wdt:P136 wd:" + qid + " ; rdfs:label ?label . FILTER(LANG(?label) = ""es"") OPTIONAL { ?film wdt:P577 ?date . } BIND(YEAR(?date) AS ?year) } LIMIT 4000"
    transfer = CreateObject("roUrlTransfer")
    port = CreateObject("roMessagePort")
    transfer.setMessagePort(port)
    transfer.setCertificatesFile("common:/certs/ca-bundle.crt")
    transfer.initClientCertificates()
    transfer.addHeader("User-Agent", "PraxiRoku/1.0 (app de Roku; github.com/luisehd/Praxi)")
    transfer.addHeader("Accept", "application/sparql-results+json")
    transfer.SetUrl("https://query.wikidata.org/sparql?format=json&query=" + transfer.Escape(query))
    transfer.AsyncGetToString()
    msg = wait(15000, port)
    if type(msg) = "roUrlEvent" and msg.GetResponseCode() = 200
        data = ParseJson(msg.GetString())
        if data <> invalid and data.results <> invalid and data.results.bindings <> invalid
            seen = {}
            for each b in data.results.bindings
                label = ""
                if b.label <> invalid then label = WdText(b.label.value)
                norm = WdNormTitle(label)
                yr = ""
                if b.year <> invalid then yr = WdText(b.year.value)
                k = norm + "|" + yr
                if norm <> "" and seen[k] = invalid
                    seen[k] = true
                    keys.Push(k)
                end if
            end for
            ok = true
        end if
    else
        transfer.AsyncCancel()
    end if
    m.top.result = { qid: qid, ok: ok, keys: keys }
end sub
