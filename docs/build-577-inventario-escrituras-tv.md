# Build 577 — cierre de auditoría de inmutabilidad

Base: `main` build 576, `b1f8dfb252a39b83fa83f0c2da78c031b8077731`.
Rama: `build-577-aplicar-snapshot`. Este documento cierra el inventario inicial; el código conserva el snapshot global como solo lectura.

## Contrato de snapshot y SHA

- `PublishPublishedCatalogSnapshot` es el único punto de publicación. Lo usan las rutas de caché leído, descarga publicada, caché vencido de emergencia y respaldo local.
- La función valida los datos y obtiene/verifica el SHA antes de asignar `channel._snapshotIndex = snapshotIndex`, por posición en `channels`, justo antes de publicar. El índice es runtime y no se persiste.
- `channelIndexes.byCategory` y `byId` apuntan a los mismos objetos canal de `channels`; no se crean objetos canal paralelos.
- Para el respaldo local, `PublishedCatalogRuntimeContentSha` limpia campos runtime, canoniza recursivamente los objetos ordenando las claves y calcula SHA-256 solo sobre `{ channels, categories }`. No incluye `generatedAtEpoch`, vencimiento, `lastCheckEpoch` ni campos runtime. El resultado es determinista por contenido. Un SHA distinto cambia la clave del overlay y lo reinicia.
- `LiveChannelStateEnsure` usa `sha|profileId`; al entrar a TV verifica la clave y reinicia el overlay si cambió el SHA o el perfil.

## Auditoría de escrituras sobre canales

| Área / función | Clasificación | Evidencia y tratamiento |
|---|---|---|
| `MainScene.brs · PublishPublishedCatalogSnapshot` | Construcción/publicación runtime | Única escritura directa sobre cada canal publicado: asigna `_snapshotIndex` tras SHA y validación. No modifica identidad ni datos de catálogo. |
| `HomeScreenLiveOverlay.brs · LiveChannelStateSet / LiveChannelRuntimeSet` | Overlay | Toda mutación de estado de canal publicado se guarda por índice; los objetos sintéticos usan `liveSyntheticState` con clave separada. |
| `HomeScreenLiveFavorites.brs · LiveFavoriteKey / LiveFavoriteSetInactive / LiveFavoritesPreparePage / LiveFavoritesFinalizePage / LiveFavoritesRebuildContent` | Overlay / arreglos propios | `favoriteKey` y `favoriteInactive` se leen/escriben en overlay. Las listas activas/inactivas y `m.items` son arreglos de trabajo; los sintéticos no se insertan en `snapshot.channels`. |
| `HomeScreenLiveProbe.brs · LiveProbeSetChannelRank / LiveProbeApplySessionCache / LiveApplyPlaybackScoreOrder / LiveProbeRestoreSourceChannelState` | Overlay | Métricas de sondeo, idioma, aspecto, fuentes, orden y código efectivo usan `LiveChannelRuntimeSet`; no se asignan al canal. |
| `HomeScreenLiveProbe.brs · LiveProbePump / LiveProbeLaunch / LiveProbeRetryPump` | Tarea aislada | Las tareas reciben URL, primitivos y arreglos copiados; las cabeceras se copian por objeto. Los registros en vuelo/cola conservan índice, identidad y generación, nunca referencias de canal. |
| `HomeScreenLiveProbe.brs · OnLiveProbeTaskResult / OnLiveProbeRetryTaskResult` | Overlay | Resuelve canal por índice e identidad, descarta generaciones antiguas y aplica únicamente métricas/deltas al overlay. La tarea devuelve datos de resultado, no el objeto canal. |
| `HomeScreenLiveProbe.brs · LivePopularApplyChannelDelta` | Overlay | Copia alternativas, cabeceras, metadatos editoriales y código efectivo al overlay del canal existente. |
| `HomeScreenLiveProbe.brs · LivePopularApplyPartialResult / LivePopularInsertCategoryChannel / LivePopularRemoveChannelFromWorkLists` | Arreglos y mapas propios | `Delete`, `Push`, asignaciones por posición y cambios de mapas se hacen en `m.allPortalLiveChannels`, `m.liveChannelsByCategory`, `m.liveChannelsById` y mapas de posiciones del consumidor. Si el canal ya existe en snapshot, su delta va al overlay; los canales nuevos provienen de objetos construidos por la tarea. |
| `HomeScreenLiveProbe.brs · LivePopularUpdateCategoryCounts` | Objeto propio de TV | Escribe `tile.channelCount` en tiles creados por `ShowLivePopularTiles` / `ShowLiveAllCategoryTiles`, no en categorías del snapshot. |
| `HomeScreenLivePlayback.brs · LiveReconnectApplyDelta / OnLiveLocalRefreshResult` | Overlay / referencia existente | La reconexión resuelve por `_snapshotIndex` y clave estable, valida generación e intención, conserva la referencia y solo aplica campos permitidos al overlay. No reemplaza `m.items[idx]` ni escribe `id`, `channelCode` original o `_snapshotIndex`. |
| `LiveSourceTask.xml / LiveLocalTask.brs` | Construcción previa a publicar / tarea aislada | La tarea de reconexión recibe `sourceKey`, identidad, índice y generaciones: ningún objeto del snapshot. `BuildLiveLocalM3uChannels` crea objetos nuevos y sus escrituras ocurren antes de publicar; el nodo de tarea se libera al completar. |
| `HomeScreenLiveEpg.brs` | Auditada: sin escrituras | La guía se conserva en `m.liveEpg`/`m.liveEpgTask`; la asociación sigue siendo por nombre. No escribe en objetos canal. No se cambió lógica EPG. |
| `IsLocked / PraxiLiveChannelExcluded / LiveNoResponse` | Lectura / registro separado | `IsLocked` lee `isLock` y `restricted`; el filtro de idioma/país es de solo lectura. `LiveNoResponse` guarda en registro separado y su clave deriva de `LiveFavoriteKey` (nombre normalizado/región o tvgId/código original), nunca código efectivo. |
| `SearchScreenSources / SearchScreenMatching` | Objetos propios de tarea/búsqueda | `_isLiveHit`, `_searchType`, `_searchPoster` y `_searchCategory` se agregan a objetos nuevos de `LiveSourceTask`. `HomeScreen.LiveSearchResolveSnapshotIndex` resuelve por identidad al índice del snapshot; `m.items` recibe la referencia del snapshot, no el objeto etiquetado. |
| `LiveCatalogBuildConsumerSnapshot` | Arreglos/mapas propios; referencias compartidas | Construye un arreglo propio de canales con referencias a los objetos del snapshot, copia superficial de metadatos de categoría, arreglos nuevos por categoría y mapas nuevos `byId`/`byCategory`. No clona canales ni modifica arreglos/mapas del snapshot. |
| `LiveCatalogApplyCachedResult / LiveGuideStoreSource` | Colecciones propias | Las listas, índices y cachés que TV modifica proceden del consumidor o de tareas que construyen DTO nuevos. |
| `LiveLocalTask.brs` | Construcción previa a publicar | Las asignaciones a `channel`/`existingChannel` en `BuildLiveLocalM3uChannels` y ordenación de alternativas afectan objetos recién creados dentro de `channels=[]`; no son referencias del snapshot. |

**Resultado del barrido:** no quedan escrituras prohibidas sobre objetos canal del snapshot. Los arreglos y mapas de índices del snapshot no se mutan; las operaciones estructurales se limitan a las copias superficiales propias del consumidor. Los tiles que reciben conteos también son propios.

## Identidad y lectores de `channelCode`

- **Identidad original:** `LiveStableId`, `LiveProbeKeyOf`, `LiveFavoriteKey` y `LivePopularDeltaKey` usan `id`/tvgId o `channelCode` original como respaldo. `LiveReconnectIdentityKey` usa nombre normalizado y región. La búsqueda compara los campos originales para resolver la identidad.
- **Código efectivo:** `LiveProbeEffectiveChannelCode` lee `effectiveChannelCode` desde overlay. `PlayLiveItem`, comparaciones de reproducción en `HomeScreenLiveChannels`, `HomeScreenNavigation`, `HomeScreen.brs` y la ruta de live hit en `HomeScreenVod` usan el helper. `m.player.channelCode` conserva el código efectivo para el reproductor.
- **Construcción:** `LiveLocalSortChannelAlternatives` puede establecer `channelCode` en objetos recién construidos por la tarea antes de publicarlos; no cambia el campo de un canal ya publicado.
- **Último canal:** `m.player.localLiveChannelKey` y `m.livePreviewChannelKey` guardan `LiveProbeKeyOf` (identidad original). `m.liveReconnectIdx` es posición de `m.items`, no código. Ninguna clave usa `effectiveChannelCode`.

## Claves de caché y puntuación

- `m.liveProbeResultCache` se indexa con `LiveProbeKeyOf(channel)`: identidad del canal, no código efectivo. `LiveProbeCacheMatches` compara alternativas URL originales.
- `m.livePlaybackScores` usa `channelKey + Chr(30) + url`; `channelKey` proviene de `LiveProbeKeyOf`. La selección de fuentes lee métricas y orden del overlay.
- `LiveNoResponseKey` deriva de `LiveFavoriteKey`, identidad estable/original; el registro no escribe en el canal.

## Serialización del caché publicado

- Único escritor de catálogo: `LiveCatalogCacheWrite` en `LiveCatalogCacheTask.brs`.
- Cada canal pasa por `LiveCatalogCacheCloneChannel` y `LiveCatalogCacheCopyWithoutRuntimeFields`, que hacen copia superficial y eliminan campos runtime antes de `FormatJson(document)`. El DTO publicado no se serializa directamente.
- Las escrituras de `priorCacheText` dentro de `LiveCatalogCacheWrite` solo restauran los bytes previos durante rollback; no serializan el snapshot.
- Al leer, `LiveCatalogCacheRead` elimina los mismos campos runtime de los objetos parseados antes de validar.
- La lista sincronizada en `PublishedCatalogIsRuntimeField`, el serializador y la limpieza de lectura incluye: `_snapshotIndex`, `_favoriteKey`, `_favoriteInactive`, `probeBand`, `probeElapsed`, `probeSpanish`, `probeHeight`, `probeQuality`, `probeAspectRank`, `candidateSourceIndexes`, `playbackSourceOrder`, `effectiveChannelCode`, `effectiveImageUrl` y `_effectiveChannel`.

## Instrumentación y retiro de clonación

- `LiveCatalogBuildConsumerSnapshot` prepara referencias; ya no llama a clonación profunda. La retirada se hizo en el commit `1d0cc2206b598a74f678760707f2dd2fcfb0ab57`.
- La aplicación registra `preparar_referencias`, `preparar_listas`, `filtrar`, `construir_nodos`, `aplicar_categorias` y `total_aplicacion`, con ms, canales y conteo de overlay. La construcción de nodos informa la categoría inicial visible (o favoritos).
- Los logs `[Cache TV] entrada` y `salida` incluyen SHA, canales y overlay; la salida compara el SHA con el de entrada.
- No se ha realizado prueba física Roku. La latencia real, SHA idéntico en dispositivo y flujos de reproducción deben comprobarse con el ZIP final.
