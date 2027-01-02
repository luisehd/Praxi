' Estado mutable de TV separado del snapshot publicado e inmutable.
' Las claves de canal son índices runtime asignados por MainScene; los sintéticos
' usan un espacio de claves independiente.

sub LiveChannelStateEnsure(snapshotSha as String, profileId as String)
    key = LCase(SafeStr(snapshotSha).Trim()) + "|" + SafeStr(profileId).Trim()
    if SafeStr(m.liveChannelStateKey) = key and m.liveChannelState <> invalid then return
    previousKey = SafeStr(m.liveChannelStateKey)
    m.liveChannelStateKey = key
    m.liveChannelState = {}
    m.liveSyntheticState = {}
    m.liveChannelStateCreatedCount = 0
    m.liveEffectiveChannelCache = {}
    PraxiProviderLog("TV", "[Cache TV] overlay reiniciado | motivo=" + Tern(previousKey = "", "primera_entrada", "sha_o_perfil_cambio") + " | sha=" + Left(SafeStr(snapshotSha), 12))
end sub

function LiveChannelStateGet(snapshotIndex as Integer, fieldName as String, defaultValue = invalid as Dynamic) as Dynamic
    if snapshotIndex < 0 or fieldName = "" or m.liveChannelState = invalid then return defaultValue
    key = snapshotIndex.ToStr()
    if not m.liveChannelState.DoesExist(key) then return defaultValue
    state = m.liveChannelState[key]
    if state = invalid or not state.DoesExist(fieldName) then return defaultValue
    return state[fieldName]
end function

function LiveChannelStateHas(snapshotIndex as Integer, fieldName as String) as Boolean
    if snapshotIndex < 0 or fieldName = "" or m.liveChannelState = invalid then return false
    key = snapshotIndex.ToStr()
    if not m.liveChannelState.DoesExist(key) then return false
    state = m.liveChannelState[key]
    return state <> invalid and state.DoesExist(fieldName)
end function

sub LiveChannelStateSet(snapshotIndex as Integer, fieldName as String, value as Dynamic)
    if snapshotIndex < 0 or fieldName = "" then return
    if m.liveChannelState = invalid then m.liveChannelState = {}
    key = snapshotIndex.ToStr()
    if not m.liveChannelState.DoesExist(key)
        m.liveChannelState[key] = {}
        m.liveChannelStateCreatedCount = Int(m.liveChannelStateCreatedCount) + 1
    end if
    m.liveChannelState[key][fieldName] = value
    if m.liveEffectiveChannelCache <> invalid then m.liveEffectiveChannelCache.Delete(key)
end sub

sub LiveChannelStateClear()
    m.liveChannelState = {}
    m.liveSyntheticState = {}
    m.liveChannelStateCreatedCount = 0
    m.liveEffectiveChannelCache = {}
end sub

function LiveChannelRuntimeKey(channel as Object) as String
    if channel = invalid then return ""
    key = LiveProbeKeyOf(channel)
    if key = "" then key = LiveFavoriteKey(channel)
    if key = "" then return ""
    return "probe|" + key
end function

function LiveChannelRuntimeGet(channel as Object, fieldName as String, defaultValue = invalid as Dynamic) as Dynamic
    if channel = invalid or fieldName = "" then return defaultValue
    if channel._snapshotIndex <> invalid
        return LiveChannelStateGet(Int(channel._snapshotIndex), fieldName, defaultValue)
    end if
    syntheticKey = LiveChannelRuntimeKey(channel)
    if syntheticKey = "" then return defaultValue
    return LiveSyntheticStateGet(syntheticKey, fieldName, defaultValue)
end function

sub LiveChannelRuntimeSet(channel as Object, fieldName as String, value as Dynamic)
    if channel = invalid or fieldName = "" then return
    if channel._snapshotIndex <> invalid
        LiveChannelStateSet(Int(channel._snapshotIndex), fieldName, value)
    else
        syntheticKey = LiveChannelRuntimeKey(channel)
        if syntheticKey <> "" then LiveSyntheticStateSet(syntheticKey, fieldName, value)
    end if
end sub

function LiveChannelStateCount() as Integer
    if m.liveChannelState = invalid then return 0
    return m.liveChannelStateCreatedCount
end function

function LiveSyntheticStateGet(syntheticKey as String, fieldName as String, defaultValue = invalid as Dynamic) as Dynamic
    if syntheticKey = "" or fieldName = "" or m.liveSyntheticState = invalid then return defaultValue
    if not m.liveSyntheticState.DoesExist(syntheticKey) then return defaultValue
    state = m.liveSyntheticState[syntheticKey]
    if state = invalid or not state.DoesExist(fieldName) then return defaultValue
    return state[fieldName]
end function

sub LiveSyntheticStateSet(syntheticKey as String, fieldName as String, value as Dynamic)
    if syntheticKey = "" or fieldName = "" then return
    if m.liveSyntheticState = invalid then m.liveSyntheticState = {}
    if not m.liveSyntheticState.DoesExist(syntheticKey) then m.liveSyntheticState[syntheticKey] = {}
    m.liveSyntheticState[syntheticKey][fieldName] = value
end sub
