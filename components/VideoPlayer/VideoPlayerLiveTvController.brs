sub init()
    m.top.generation = 0
    m.top.sessionState = "IDLE"
    m.top.prebufferSequence = 0
    m.top.stallSequence = 0
    m.top.timeout = invalid
    m.prebufferTimer = invalid
    m.prebufferGeneration = -1
    m.prebufferSequence = 0
    m.prebufferStage = ""
    m.stallTimer = invalid
    m.stallGeneration = -1
    m.stallSequence = 0
    m.stallStage = ""
    m.top.ObserveField("lifecycleRequest", "OnLifecycleRequest")
    m.top.ObserveField("watchdogCommand", "OnWatchdogCommand")
end sub

sub uninit()
    StopWatchdog("prebuffer")
    StopWatchdog("stall")
end sub

sub OnLifecycleRequest(event as Object)
    request = event.GetData()
    if request = invalid then return
    action = SafeControllerString(request.action)
    if action <> "begin" and action <> "cancel" then return
    StopWatchdog("prebuffer")
    StopWatchdog("stall")
    if request.generation <> invalid
        m.top.generation = request.generation
    else
        m.top.generation = m.top.generation + 1
    end if
    if action = "begin"
        m.top.sessionState = "ACTIVE"
    else
        m.top.sessionState = "IDLE"
    end if
    m.top.timeout = invalid
end sub

sub OnWatchdogCommand(event as Object)
    command = event.GetData()
    if command = invalid then return
    action = SafeControllerString(command.action)
    kind = SafeControllerString(command.kind)
    if kind <> "prebuffer" and kind <> "stall" then return
    if action = "stop"
        StopWatchdog(kind)
        return
    end if
    if action <> "start" or m.top.sessionState <> "ACTIVE" then return
    if command.generation = invalid or command.generation <> m.top.generation then return
    duration = command.duration
    if duration = invalid or duration <= 0 then return
    StartWatchdog(kind, duration, command.generation, SafeControllerString(command.stage))
end sub

sub StartWatchdog(kind as String, duration as Dynamic, generation as Integer, stage as String)
    StopWatchdog(kind)
    timer = CreateObject("roSGNode", "Timer")
    if timer = invalid then return
    m.top.timeout = invalid
    timer.duration = duration
    timer.repeat = false
    if kind = "prebuffer"
        m.prebufferTimer = timer
        m.prebufferGeneration = generation
        m.prebufferStage = stage
        m.top.prebufferSequence = m.prebufferSequence
        timer.ObserveField("fire", "OnPrebufferTimer")
    else
        m.stallTimer = timer
        m.stallGeneration = generation
        m.stallStage = stage
        m.top.stallSequence = m.stallSequence
        timer.ObserveField("fire", "OnStallTimer")
    end if
    timer.control = "start"
end sub

sub StopWatchdog(kind as String)
    if kind = "prebuffer"
        if m.prebufferTimer <> invalid then m.prebufferTimer.control = "stop"
        m.prebufferTimer = invalid
        m.prebufferGeneration = -1
        m.prebufferSequence = m.prebufferSequence + 1
        m.prebufferStage = ""
        m.top.prebufferSequence = m.prebufferSequence
    else if kind = "stall"
        if m.stallTimer <> invalid then m.stallTimer.control = "stop"
        m.stallTimer = invalid
        m.stallGeneration = -1
        m.stallSequence = m.stallSequence + 1
        m.stallStage = ""
        m.top.stallSequence = m.stallSequence
    end if
end sub

sub OnPrebufferTimer(event as Object)
    timer = event.GetRoSGNode()
    if timer = invalid or m.prebufferTimer = invalid then return
    if not timer.isSameNode(m.prebufferTimer) then return
    if m.prebufferGeneration <> m.top.generation or m.top.sessionState <> "ACTIVE" then return
    generation = m.prebufferGeneration
    sequence = m.prebufferSequence
    stage = m.prebufferStage
    m.prebufferTimer = invalid
    m.prebufferGeneration = -1
    m.top.timeout = { kind: "prebuffer", generation: generation, sequence: sequence, stage: stage }
end sub

sub OnStallTimer(event as Object)
    timer = event.GetRoSGNode()
    if timer = invalid or m.stallTimer = invalid then return
    if not timer.isSameNode(m.stallTimer) then return
    if m.stallGeneration <> m.top.generation or m.top.sessionState <> "ACTIVE" then return
    generation = m.stallGeneration
    sequence = m.stallSequence
    stage = m.stallStage
    m.stallTimer = invalid
    m.stallGeneration = -1
    m.top.timeout = { kind: "stall", generation: generation, sequence: sequence, stage: stage }
end sub

function SafeControllerString(value as Dynamic) as String
    if value = invalid then return ""
    return value.ToStr()
end function
