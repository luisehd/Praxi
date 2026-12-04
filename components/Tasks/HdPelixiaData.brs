function rpHdPelixiaUserAgent() as string
    return "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36"
end function


' Pelixia DooPlay adapter. Parse bounded HTML and JSON; never execute remote JavaScript.
function rpHdPelixiaSlug(value as dynamic) as string
    path = orbitText(value,500).trim()
    prefix = "https://pelixia.com/"
    if left(path,len(prefix)) = prefix then path = mid(path,len(prefix)+1)
    path = CreateObject("roRegex","^/?(pelicula|serie|episodios)/","i").replace(path,"")
    path = CreateObject("roRegex","/$","").replace(path,"")
    if not CreateObject("roRegex","^[a-zA-Z0-9][a-zA-Z0-9-]{0,180}$","").isMatch(path) then return ""
    return path
end function

function rpHdPelixiaCatalogRequest(request as object, fetcher as dynamic) as object
    answer = {ok:false,cancelled:false,message:"No se pudo consultar Pelixia.",items:[],hasMore:false,nextSkip:0,total:0,totalKnown:false}
    route = "pelicula/"
    if request.kind = "series" then route = "serie/"
    if request.kind <> "movie" and request.kind <> "series" then return answer
    page = orbitInteger(request.page,10000,1)
    if page < 1 then page = 1
    query = orbitText(request.query,120).trim()
    if query <> ""
        searchUrl = "https://pelixia.com/?s=" + query.replace(" ", "+")
        if page > 1 then searchUrl = searchUrl + "&paged=" + page.toStr()
        response = fetcher(searchUrl,"html","https://pelixia.com/")
    else
        if page > 1 then route += "page/"+page.toStr()+"/"
        response = fetcher("https://pelixia.com/"+route,"html","https://pelixia.com/")
    end if
    if not response.ok then return rpHdTaskFailure(answer,response)
    catalog = rpHdPelixiaCatalog(response.body,request.kind,page,request.query)
    if not catalog.valid
        answer.message = "Pelixia devolvió un catálogo que no se pudo interpretar."
        return answer
    end if
    answer.ok = true
    answer.message = ""
    answer.items = catalog.items
    answer.hasMore = catalog.hasMore
    answer.nextSkip = (catalog.nextPage-1)*20
    return answer
end function

function rpHdPelixiaCatalog(html as dynamic, kind as string, page as integer, query as string) as object
    answer = {valid:false,items:[],hasMore:false,nextPage:page+1,total:0}
    text = orbitText(html,2097153)
    if len(text) > 2097152 or instr(1,lcase(text),"px-card") = 0 then return answer
    if kind <> "movie" and kind <> "series" then return answer
    answer.valid = true
    seen = {}
    blocks = CreateObject("roRegex","<article\\b","i").split(text)
    count = blocks.count()
    if count > 401 then count = 401
    expected = "/pelicula/"
    if kind = "series" then expected = "/serie/"
    quote = chr(34)+"'"
    q = lcase(orbitText(query,120).trim())
    for i = 1 to count-1
        block = blocks[i]
        link = rpHdSeriesmetroMatch(block,"<a\\b[^>]*href\\s*=\\s*["+quote+"]([^"+quote+"]+)["+quote+"][^>]*class\\s*=\\s*["+quote+"][^"+quote+"]*px-card-link")
        slug = rpHdPelixiaSlug(link)
        path = link
        prefix = "https://pelixia.com"
        if left(path,len(prefix)) = prefix then path = mid(path,len(prefix)+1)
        if left(path,1) <> "/" then path = "/"+path
        title = rpHdSeriesmetroText(rpHdSeriesmetroMatch(block,"<h3\\b[^>]*>(.*?)</h3>"),200)
        img = rpHdSeriesmetroMatch(block,"<img\\b([^>]+)>")
        poster = orbitHttpsUrl(rpHdSeriesmetroAttr(img,"src"))
        year = rpHdSeriesmetroMatch(block,"<span[^>]*>((?:19|20)[0-9]{2})</span>")
        if slug <> "" and left(path,len(expected)) = expected and title <> "" and not seen.doesExist(slug)
            if q = "" or instr(1,lcase(title),q) > 0
                id = "hdo-pelixia-"+slug
                answer.items.push({id:id,imdbId:"",kind:kind,library:"hd-online",provider:"pelixia",providerId:slug,providerSlug:slug,title:title,description:"",poster:poster,background:poster,year:year,runtime:0,language:"",seasons:[]})
                seen[slug] = true
            end if
        end if
        if answer.items.count() >= 20 then exit for
    end for
    answer.hasMore = instr(1,text,"/page/"+(page+1).toStr()+"/") > 0
    return answer
end function

function rpHdPelixiaInputItem(value as dynamic) as dynamic
    if type(value) <> "roAssociativeArray" or value.provider <> "pelixia" then return invalid
    slug = rpHdPelixiaSlug(value.providerSlug)
    kind = orbitText(value.kind,10)
    if slug = "" or (kind <> "movie" and kind <> "series" and kind <> "episode") then return invalid
    expected = "hdo-pelixia-"+slug
    if kind = "episode" then expected = "hdo-pelixia-ep-"+slug
    if value.id <> expected then return invalid
    return {id:expected,imdbId:"",kind:kind,library:"hd-online",provider:"pelixia",providerId:slug,providerSlug:slug,title:orbitText(value.title,200),poster:orbitHttpsUrl(value.poster),background:orbitHttpsUrl(value.background),description:orbitText(value.description),year:orbitText(value.year,4),runtime:0,language:"",seasons:[],season:orbitInteger(value.season,999),episode:orbitInteger(value.episode,9999),seriesTitle:orbitText(value.seriesTitle,200)}
end function

function rpHdPelixiaMetadata(html as dynamic, item as object) as dynamic
    text = orbitText(html,2097153)
    if len(text) > 2097152 then return invalid
    quote = chr(34)+"'"
    heading = rpHdSeriesmetroText(rpHdSeriesmetroMatch(text,"<h1\\b[^>]*>(.*?)</h1>"),200)
    if heading = "" then return invalid
    item.title = heading
    description = rpHdSeriesmetroMatch(text,"<meta\\b[^>]*name\\s*=\\s*["+quote+"]description["+quote+"][^>]*content\\s*=\\s*["+quote+"]([^"+quote+"]+)")
    if description <> "" then item.description = rpHdSeriesmetroText(description,1800)
    poster = rpHdSeriesmetroMatch(text,"<meta\\b[^>]*property\\s*=\\s*["+quote+"]og:image["+quote+"][^>]*content\\s*=\\s*["+quote+"]([^"+quote+"]+)")
    poster = orbitHttpsUrl(poster)
    if poster <> "" then item.poster = poster : item.background = poster
    year = rpHdSeriesmetroMatch(text,"(?:19|20)[0-9]{2}")
    if year <> "" then item.year = year
    if item.kind = "series" then item.seasons = rpHdPelixiaSeasons(text,item)
    return item
end function

function rpHdPelixiaSeasons(html as string, parent as object) as object
    result = []
    blocks = CreateObject("roRegex","<section\\b[^>]*class\\s*=\\s*["+chr(34)+"'][^"+chr(34)+"']*px-season-block[^"+chr(34)+"']*["+chr(34)+"'][^>]*>","i").split(html)
    seen = {}
    for i = 1 to blocks.count()-1
        block = blocks[i]
        number = orbitInteger(rpHdSeriesmetroMatch(block,"Temporada\\s*([0-9]{1,3})"),999,-1)
        if number >= 0 and not seen.doesExist(number.toStr())
            eps = rpHdPelixiaEpisodes(block,parent,number)
            result.push({number:number,name:"Temporada "+number.toStr(),episodes:eps,loaded:true})
            seen[number.toStr()] = true
        end if
    end for
    return result
end function

function rpHdPelixiaEpisodes(html as string, parent as object, season as integer) as object
    result = []
    quote = chr(34)+"'"
    blocks = CreateObject("roRegex","<article\\b[^>]*class\\s*=\\s*["+quote+"][^"+quote+"]*px-episode-item","i").split(html)
    seen = {}
    for i = 1 to blocks.count()-1
        block = blocks[i]
        href = rpHdSeriesmetroMatch(block,"<a\\b[^>]*href\\s*=\\s*["+quote+"]([^"+quote+"]*/episodios/[^"+quote+"]+)["+quote+"]")
        slug = rpHdPelixiaSlug(href)
        numbers = CreateObject("roRegex","T([0-9]{1,3})\\s*[·xX]\\s*E([0-9]{1,4})","i").match(block)
        epSeason = season
        epNumber = 0
        if numbers.count() >= 3
            epSeason = orbitInteger(numbers[1],999,season)
            epNumber = orbitInteger(numbers[2],9999)
        end if
        if slug <> "" and epNumber > 0 and epSeason = season and not seen.doesExist(slug)
            title = rpHdSeriesmetroText(rpHdSeriesmetroMatch(block,"<h3\\b[^>]*>\\s*<a[^>]*>(.*?)</a>\\s*</h3>"),200)
            if title = "" then title = "Episodio "+epNumber.toStr()
            posterTag = rpHdSeriesmetroMatch(block,"<img\\b([^>]+)>")
            poster = orbitHttpsUrl(rpHdSeriesmetroAttr(posterTag,"src"))
            if poster = "" then poster = parent.poster
            result.push({id:"hdo-pelixia-ep-"+slug,imdbId:"",kind:"episode",library:"hd-online",provider:"pelixia",providerId:slug,providerSlug:slug,title:title,seriesTitle:parent.title,season:season,episode:epNumber,poster:poster,background:poster,description:"",year:parent.year,runtime:0,language:"",seasons:[]})
            seen[slug] = true
        end if
        if result.count() >= 500 then exit for
    end for
    result.sortBy("episode")
    return result
end function

function rpHdPelixiaPlayerOptions(html as string) as object
    result = []
    blocks = CreateObject("roRegex","<li\\b","i").split(html)
    for i = 1 to blocks.count()-1
        block = blocks[i]
        if instr(1,block,"dooplay_player_option") > 0
            post = orbitInteger(rpHdSeriesmetroAttr(block,"data-post"),999999999)
            itemType = rpHdSeriesmetroAttr(block,"data-type")
            nume = orbitInteger(rpHdSeriesmetroAttr(block,"data-nume"),99)
            if post > 0 and (itemType = "movie" or itemType = "tv") and nume > 0
                result.push({post:post,itemType:itemType,nume:nume})
            end if
        end if
        if result.count() >= 8 then exit for
    end for
    return result
end function

function rpHdPelixiaPlayerPost(endpoint as string) as dynamic
    parts = CreateObject("roRegex","^https://pelixia\\.com/wp-admin/admin-ajax\\.php[?]post=([0-9]{1,9})&type=(movie|tv)&nume=([0-9]{1,2})$","").match(endpoint)
    if parts.count() < 4 then return invalid
    post = orbitInteger(parts[1],999999999)
    nume = orbitInteger(parts[3],99)
    if post < 1 or nume < 1 then return invalid
    return {url:"https://pelixia.com/wp-admin/admin-ajax.php",body:"action=doo_player_ajax&post="+post.toStr()+"&type="+parts[2]+"&nume="+nume.toStr()}
end function

function rpHdPelixiaTask(request as object, answer as object, fetcher as dynamic, decoderAccept as dynamic) as object
    operation = orbitText(request.operation,30)
    if operation = "catalog" then return rpHdPelixiaCatalogRequest(request,fetcher)
    item = rpHdPelixiaInputItem(request.item)
    if item = invalid
        answer.message = "El título de Pelixia no tiene una dirección válida."
        return answer
    end if
    if operation = "meta" or operation = "episodes"
        if item.kind <> "movie" and item.kind <> "series" then return answer
        route = "pelicula/"
        if item.kind = "series" then route = "serie/"
        response = fetcher("https://pelixia.com/"+route+item.providerSlug+"/","html","https://pelixia.com/")
        if not response.ok then return rpHdTaskFailure(answer,response)
        normalized = rpHdPelixiaMetadata(response.body,item)
        if normalized = invalid
            answer.message = "No se pudieron leer los detalles de Pelixia."
            return answer
        end if
        answer.item = normalized
        answer.seasons = normalized.seasons
        answer.ok = true
        answer.message = ""
        return answer
    else if operation = "resolve"
        if item.kind <> "movie" and item.kind <> "episode" then return answer
        return rpHdPelixiaResolve(item,answer,fetcher,decoderAccept,orbitInteger(request.attempt,99))
    end if
    return answer
end function

function rpHdPelixiaResolve(item as object, answer as object, fetcher as dynamic, decoderAccept as dynamic, retry as integer) as object
    route = "pelicula/"
    if item.kind = "episode" then route = "episodios/"
    pageUrl = "https://pelixia.com/"+route+item.providerSlug+"/"
    response = fetcher(pageUrl,"html","https://pelixia.com/")
    if not response.ok then return rpHdTaskFailure(answer,response)
    options = rpHdPelixiaPlayerOptions(response.body)
    if options.count() = 0
        answer.message = "Pelixia no publicó opciones de reproducción para este título."
        return answer
    end if
    offset = retry mod options.count()
    for attempt = 0 to options.count()-1
        option = options[(attempt+offset) mod options.count()]
        ajax = "https://pelixia.com/wp-admin/admin-ajax.php?post="+option.post.toStr()+"&type="+option.itemType+"&nume="+option.nume.toStr()
        playerResponse = fetcher(ajax,"pelixia-player",pageUrl)
        if playerResponse.ok
            playerData = ParseJson(playerResponse.body)
            if type(playerData) = "roAssociativeArray"
                embed = orbitText(playerData.embed_url,1000)
                if CreateObject("roRegex","^https://paulinito\\.com/player/[a-zA-Z0-9_-]+/$","").isMatch(embed)
                    embedPage = fetcher(embed,"embed","https://pelixia.com/")
                    if embedPage.ok
                        masterUrl = rpHdOnlineMediaUrl(embedPage.body)
                        if masterUrl <> ""
                            masterResponse = fetcher(masterUrl,"media","https://paulinito.com/")
                            if masterResponse.ok
                                master = rpHdOnlineMaster(masterResponse.body,masterUrl)
                                selected = rpHdOnlineSelectVariant(master,decoderAccept)
                                if selected <> invalid
                                    child = fetcher(selected.url,"media","https://paulinito.com/")
                                    if child.ok and (rpHdTaskMediaManifest(child.body,selected.url) or instr(1,child.body,"#EXTM3U") > 0)
                                        answer.ok = true
                                        answer.url = selected.url
                                        answer.streamFormat = "hls"
                                        answer.mediaHeaders = {Referer:"https://paulinito.com/","User-Agent":rpHdPelixiaUserAgent()}
                                        answer.provider = "pelixia"
                                        answer.description = "H.264 · "+selected.height.toStr()+"p"
                                        answer.width = selected.width
                                        answer.height = selected.height
                                        answer.codecs = selected.codecs
                                        answer.message = ""
                                        return answer
                                    end if
                                else if rpHdTaskMediaManifest(masterResponse.body,masterUrl)
                                    answer.ok = true
                                    answer.url = masterUrl
                                    answer.streamFormat = "hls"
                                    answer.mediaHeaders = {Referer:"https://paulinito.com/","User-Agent":rpHdPelixiaUserAgent()}
                                    answer.provider = "pelixia"
                                    answer.message = ""
                                    return answer
                                end if
                            end if
                        end if
                    end if
                end if
            end if
        else if playerResponse.cancelled
            return rpHdTaskFailure(answer,playerResponse)
        end if
    end for
    answer.message = "No se encontró una fuente HLS compatible en Pelixia."
    return answer
end function
