# Build 577 — inventario inicial de escrituras sobre canales

Base auditada: main / b1f8dfb252a39b83fa83f0c2da78c031b8077731 (build 576).
Alcance: rutas de TV en HomeScreen y tareas de TV. Inventario inicial para guiar la migración; se completará durante la auditoría de la rama.

## Sitios confirmados

| Clasificación | Archivo | Función / ruta | Escritura observada | Tratamiento |
|---|---|---|---|---|
| Favoritos | components/HomeScreen/Modules/LiveTv/HomeScreenLiveFavorites.brs | LiveFavoritesPreparePage (bloque de coincidencias) | channel["_favoriteKey"], channel["_favoriteInactive"] | Derivar favorito del almacén del perfil y guardar estado en estadoCanal[indice]. |
| Favoritos | components/HomeScreen/Modules/LiveTv/HomeScreenLiveProbe.brs | BuildLiveProbeCandidates | ch["_favoriteInactive"] al encontrar URL vacía | Escribir estado superpuesto, no canal. |
| Favoritos / sondeo | components/HomeScreen/Modules/LiveTv/HomeScreenLiveProbe.brs | manejador de resultado de lote (rama de error; identificar nombre exacto al migrar) | entry.channel["_favoriteInactive"] | Pasar índice + canal y escribir estado superpuesto. |
| Sondeo | components/LiveTv/Tasks/LiveProbeOrder.brs | LiveProbeOrderApply (confirmar nombre exacto durante migración) | channel.probeElapsed, probeSpanish, probeHeight, probeQuality y campos asociados | Mantener resultado de sondeo fuera del canal del snapshot; DTO de resultado indexado. |
| Metadatos editoriales / catálogo | components/LiveTv/Tasks/PublishedCatalogTask.brs | normalización de canales del catálogo (bucle de publicación) | channel._popularEditorialKey, _popularCatalogOrder, _popularSourceOrder, _popularEntryOrder, _isLocalLive | Revisar si son metadatos inmutables de construcción o estado mutable; no mutar objetos que ya pertenezcan al snapshot. |
| Delta incremental | components/HomeScreen/Modules/LiveTv/HomeScreenLiveProbe.brs | LivePopularApplyPartialResult | Sustituye/añade canales en allPortalLiveChannels y liveChannelsByCategory; clona incomingChannel solo en reemplazo | Migrar a colecciones de índices y mantener delta en modelo de vista separado; no escribir ni reordenar snapshot. |
| Reproducción / fuentes | components/HomeScreen/Modules/LiveTv/HomeScreenLivePlayback.brs | rutas de selección/reconexión y actualización de fuentes (funciones por terminar de enumerar) | Comparación/actualización de candidateUrls y selección de fuente sobre objetos de canal | Guardar fuente seleccionada y aprendizaje en estadoCanal[indice]. |
| EPG | components/HomeScreen/Modules/LiveTv/HomeScreenLiveEpg.brs | UpdateLiveTvEpgForItem y actualización de preview | La guía se guarda en m.liveEpg / m.liveEpgTask; asociación por nombre de canal | Mantener resultados EPG en estado propio por índice/canal; no alterar lógica de matching ni descarga. |
| UI | components/HomeScreen/Modules/LiveTv/HomeScreenLiveChannels.brs | construcción de tarjetas/nodos (funciones de renderizado) | Escrituras sobre nodos SceneGraph; revisar cualquier campo auxiliar escrito al canal durante migración | Nodos perezosos con valores primitivos y referencias al índice. |

## Observaciones de frontera

- components/LiveTv/Tasks/LiveLocalTask.brs construye objetos nuevos durante la descarga/normalización de fuentes; esas escrituras ocurren antes de publicar el snapshot. Deben seguir confinadas a la fase de construcción y no mutar después de publicar.
- components/HomeScreen/Modules/LiveTv/HomeScreenLiveCatalogCache.brs contiene LiveCatalogDeepCloneValue y LiveCatalogBuildConsumerSnapshot: clonan profundamente canales, categorías e índices. Es el coste principal a retirar.
- components/HomeScreen/Modules/LiveTv/HomeScreenLiveProbe.brs también tiene LivePopularDeltaCloneChannel. Se debe eliminar su necesidad al pasar a deltas/modelo de vista por índices.
- components/HomeScreen/Modules/LiveTv/HomeScreenLiveGuide.brs y HomeScreenLiveChannels.brs reasignan referencias de catálogos para fallback/caché de fuentes; revisar para distinguir snapshot publicado de datos transitorios.
- No se ha afirmado aún que el inventario sea exhaustivo. Antes del commit final se hará búsqueda global de asignaciones por alias y se documentará cada sitio restante o su exclusión justificada.

## Exclusiones expresas

No cambiar la lógica de EPG, YouTube, ni reglas de selección de fuentes. Solo mover la ubicación del estado mutable por canal.
