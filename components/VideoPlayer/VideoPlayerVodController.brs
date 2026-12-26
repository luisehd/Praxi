sub init()
    m.top.generation = 0
    m.top.playbackState = "PLAYBACK_CANCELLED"
    m.top.startupStage = ""
    m.watchdogGeneration = -1
    m.timeoutSequence = 0
    m.watchdogTimer = CreateObject("roSGNode", "Timer")
    if m.watchdogTimer <> invalid
        m.watchdogTimer.duration = 30
        m.watchdogTimer.repeat = false
        m.watchdogTimer.ObserveField("fire", "OnWatchdogTimeout")
    end if
    m.top.ObserveField("lifecycleRequest", "OnLifecycleRequest")
    m.top.ObserveField("playbackUpdate", "OnPlaybackUpdate")
    m.top.ObserveField("watchdogCommand", "OnWatchdogCommand")
end sub

sub StopWatchdog()
    if m.watchdogTimer <> invalid then m.watchdogTimer.control = "stop"
    m.top.startupStage = ""
    m.watchdogGeneration = -1
end sub

sub StartWatchdog(seconds as Integer, stage as String)
    if m.watchdogTimer = invalid then return
    StopWatchdog()
    if seconds < 1 then seconds = 30
    m.watchdogTimer.duration = seconds
    m.watchdogTimer.repeat = false
    m.watchdogGeneration = m.top.generation
    m.top.startupStage = stage
    m.watchdogTimer.control = "start"
end sub

sub OnLifecycleRequest(event as Object)
    request = event.GetData()
    if request = invalid then return
    action = request.action
    if action = "begin"
        StopWatchdog()
        m.top.generation = m.top.generation + 1
        m.top.playbackState = "PLAYBACK_LOADING"
        seconds = request.watchdogSeconds
        if seconds <> invalid and seconds > 0 then StartWatchdog(seconds, request.watchdogStage)
    else if action = "cancel"
        StopWatchdog()
        m.top.generation = m.top.generation + 1
        if m.top.playbackState <> "PLAYBACK_FAILED" then m.top.playbackState = "PLAYBACK_CANCELLED"
    else if action = "fail"
        StopWatchdog()
        m.top.generation = m.top.generation + 1
        m.top.playbackState = "PLAYBACK_FAILED"
    end if
end sub

sub OnPlaybackUpdate(event as Object)
    update = event.GetData()
    if update = invalid then return
    if update.generation <> m.top.generation then return
    state = update.state
    if state = invalid then return
    m.top.playbackState = state
    if state = "PLAYBACK_PLAYING" or state = "PLAYBACK_FAILED" or state = "PLAYBACK_FINISHED" or state = "PLAYBACK_CANCELLED"
        StopWatchdog()
    end if
end sub

sub OnWatchdogCommand(event as Object)
    request = event.GetData()
    if request = invalid or m.watchdogTimer = invalid then return
    if request.generation <> m.top.generation then return
    if request.action = "stop" then StopWatchdog()
end sub

sub OnWatchdogTimeout(event as Object)
    timer = event.GetRoSGNode()
    if timer = invalid or m.watchdogTimer = invalid then return
    if not timer.isSameNode(m.watchdogTimer) then return
    if m.watchdogGeneration <> m.top.generation then return
    if m.top.playbackState <> "PLAYBACK_LOADING" then return
    stage = m.top.startupStage
    generation = m.watchdogGeneration
    StopWatchdog()
    m.timeoutSequence = m.timeoutSequence + 1
    m.top.timeout = { generation: generation, stage: stage, sequence: m.timeoutSequence }
end sub
