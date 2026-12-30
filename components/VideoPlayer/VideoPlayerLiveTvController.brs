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
    m.absoluteDeadlineTimer = CreateObject("roSGNode", "Timer")
    m.absoluteDeadlineActive = false
    m.absoluteDeadlinePaused = false
    m.absoluteDeadlineGeneration = -1
    m.absoluteDeadlineSequence = 0
    m.absoluteDeadlineBlockedAttempt = -1
    m.absoluteDeadlineContext = invalid
    m.absoluteDeadlineClock = invalid
    m.absoluteDeadlineElapsedMs = 0
    if m.absoluteDeadlineTimer <> invalid
        m.absoluteDeadlineTimer.duration = 15.0
        m.absoluteDeadlineTimer.repeat = false
        m.absoluteDeadlineTimer.ObserveField("fire", "OnAbsoluteDeadlineTimer")
        m.top.absoluteDeadlineReady = true
    else
        m.top.absoluteDeadlineReady = false
        PraxiLogWrite("[Praxi][TV Local] ERROR: no se pudo crear Timer absoluto de inicio")
    end if
    m.top.ObserveField("lifecycleRequest", "OnLifecycleRequest")
    m.top.ObserveField("watchdogCommand", "OnWatchdogCommand")
    m.top.ObserveField("absoluteDeadlineCommand", "OnAbsoluteDeadlineCommand")
end sub

sub uninit()
    StopWatchdog("prebuffer")
    StopWatchdog("stall")
    StopAbsoluteDeadline()
end sub

sub OnLifecycleRequest(event as Object)
    request = event.GetData()
    if request = invalid then return
    action = SafeControllerString(request.action)
    if action <> "begin" and action <> "cancel" then return
    StopWatchdog("prebuffer")
    StopWatchdog("stall")
    StopAbsoluteDeadline()
    m.absoluteDeadlineBlockedAttempt = -1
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

sub OnAbsoluteDeadlineCommand(event as Object)
    command = event.GetData()
    if command = invalid then return
    action = SafeControllerString(command.action)
    if action = "stop"
        if m.absoluteDeadlineActive = true
            if command.context = invalid then return
            if not SameAbsoluteDeadlineContext(command.context, m.absoluteDeadlineContext) then return
        else
            if command.generation <> m.top.generation then return
        end if
        if command.context <> invalid then m.absoluteDeadlineBlockedAttempt = command.context.attempt
        StopAbsoluteDeadline()
        return
    end if
    if action = "start"
        if m.top.sessionState <> "ACTIVE"
            PraxiLogWrite("[Praxi][TV Local] VIGILANCIA SIN PLAYING INICIO RECHAZADA | motivo=sesion_no_activa")
            return
        end if
        if command.context = invalid or command.generation = invalid
            PraxiLogWrite("[Praxi][TV Local] VIGILANCIA SIN PLAYING INICIO RECHAZADA | motivo=contexto_o_generacion_invalidos")
            return
        end if
        if command.generation <> m.top.generation
            PraxiLogWrite("[Praxi][TV Local] VIGILANCIA SIN PLAYING INICIO RECHAZADA | motivo=generacion_no_vigente")
            return
        end if
        if command.context.attempt <= m.absoluteDeadlineBlockedAttempt
            PraxiLogWrite("[Praxi][TV Local] VIGILANCIA SIN PLAYING INICIO RECHAZADA | motivo=intento_bloqueado")
            return
        end if
        if m.absoluteDeadlineActive = true and m.absoluteDeadlineGeneration = command.generation
            if command.context.attempt <= m.absoluteDeadlineContext.attempt
                PraxiLogWrite("[Praxi][TV Local] VIGILANCIA SIN PLAYING INICIO RECHAZADA | motivo=intento_duplicado_o_antiguo")
                return
            end if
        end if
        if m.absoluteDeadlineTimer = invalid
            PraxiLogWrite("[Praxi][TV Local] VIGILANCIA SIN PLAYING INICIO RECHAZADA | motivo=timer_no_disponible")
            return
        end if
        StopAbsoluteDeadline()
        m.absoluteDeadlineActive = true
        m.absoluteDeadlinePaused = false
        m.absoluteDeadlineGeneration = command.generation
        m.absoluteDeadlineContext = command.context
        m.absoluteDeadlineElapsedMs = 0
        m.absoluteDeadlineClock = CreateObject("roTimespan")
        m.absoluteDeadlineClock.Mark()
        m.absoluteDeadlineTimer.duration = 15.0
        m.absoluteDeadlineTimer.repeat = false
        m.absoluteDeadlineTimer.control = "stop"
        m.absoluteDeadlineTimer.control = "start"
        ctx = command.context
        armedLine = "VIGILANCIA SIN PLAYING INICIO | canal=" + SafeControllerString(ctx.channelName) + " | fuente=" + SafeControllerString(ctx.sourceCode) + " | opción=" + ctx.optionNumber.ToStr() + "/" + ctx.optionCount.ToStr() + " | generación=" + command.generation.ToStr() + " | intento=" + ctx.attempt.ToStr() + " | tipo=" + SafeControllerString(ctx.selectionType) + " | motivo_capturado=" + SafeControllerString(ctx.reason) + " | modo=" + SafeControllerString(ctx.displayMode) + " | plazo=15000ms"
        PraxiLogWrite("[Praxi][TV Local] " + armedLine)
        return
    end if
    if action = "pause"
        if m.absoluteDeadlineActive <> true or m.absoluteDeadlinePaused = true then return
        if command.generation <> m.absoluteDeadlineGeneration then return
        if not SameAbsoluteDeadlineContext(command.context, m.absoluteDeadlineContext) then return
        if m.absoluteDeadlineClock <> invalid
            m.absoluteDeadlineElapsedMs = m.absoluteDeadlineElapsedMs + m.absoluteDeadlineClock.TotalMilliseconds()
        end if
        m.absoluteDeadlineClock = invalid
        m.absoluteDeadlinePaused = true
        m.absoluteDeadlineTimer.control = "stop"
        return
    end if
    if action = "resume"
        if m.absoluteDeadlineActive <> true or m.absoluteDeadlinePaused <> true then return
        if command.generation <> m.absoluteDeadlineGeneration then return
        if not SameAbsoluteDeadlineContext(command.context, m.absoluteDeadlineContext) then return
        if m.absoluteDeadlineGeneration <> m.top.generation or m.top.sessionState <> "ACTIVE"
            StopAbsoluteDeadline()
            return
        end if
        remainingMs = 15000 - m.absoluteDeadlineElapsedMs
        if remainingMs < 1 then remainingMs = 1
        m.absoluteDeadlinePaused = false
        m.absoluteDeadlineClock = CreateObject("roTimespan")
        m.absoluteDeadlineClock.Mark()
        m.absoluteDeadlineTimer.control = "stop"
        m.absoluteDeadlineTimer.duration = remainingMs / 1000.0
        m.absoluteDeadlineTimer.control = "start"
    end if
end sub

function SameAbsoluteDeadlineContext(a as Dynamic, b as Dynamic) as Boolean
    if a = invalid or b = invalid then return false
    if a.generation <> b.generation or a.attempt <> b.attempt or a.optionIndex <> b.optionIndex then return false
    if SafeControllerString(a.channelCode) <> SafeControllerString(b.channelCode) then return false
    if SafeControllerString(a.sourceCode) <> SafeControllerString(b.sourceCode) then return false
    return true
end function

sub StopAbsoluteDeadline()
    if m.absoluteDeadlineTimer <> invalid then m.absoluteDeadlineTimer.control = "stop"
    m.absoluteDeadlineActive = false
    m.absoluteDeadlinePaused = false
    m.absoluteDeadlineGeneration = -1
    m.absoluteDeadlineContext = invalid
    m.absoluteDeadlineClock = invalid
    m.absoluteDeadlineElapsedMs = 0
    m.absoluteDeadlineSequence = m.absoluteDeadlineSequence + 1
    m.top.absoluteDeadlineSequence = m.absoluteDeadlineSequence
end sub

sub OnAbsoluteDeadlineTimer(event as Object)
    timer = event.GetRoSGNode()
    if timer = invalid then return
    if m.absoluteDeadlineTimer = invalid then return
    if not timer.isSameNode(m.absoluteDeadlineTimer) then return
    if m.absoluteDeadlineActive <> true or m.absoluteDeadlinePaused = true then return
    elapsedMs = m.absoluteDeadlineElapsedMs
    if m.absoluteDeadlineClock <> invalid
        elapsedMs = elapsedMs + m.absoluteDeadlineClock.TotalMilliseconds()
    end if
    if elapsedMs < 15000
        remainingMs = 15000 - elapsedMs
        if remainingMs < 1 then remainingMs = 1
        m.absoluteDeadlineTimer.duration = remainingMs / 1000.0
        m.absoluteDeadlineTimer.control = "start"
        return
    end if
    generation = m.absoluteDeadlineGeneration
    sequence = m.absoluteDeadlineSequence
    context = m.absoluteDeadlineContext
    m.absoluteDeadlineTimer.control = "stop"
    m.top.absoluteDeadlineTimeout = {
        generation: generation,
        sequence: sequence,
        context: context,
        elapsedMs: elapsedMs
    }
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
