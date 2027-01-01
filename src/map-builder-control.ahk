; Map-builder mode and timer orchestration.

mapBuilderFunctions := Map(
    "Wild Westival", PlaceMultiEACOnCarnival,
    "Unholy Catacomb", BuildUnholyCatacomb
)

replayInactivityTimeoutMs := 30 * 60 * 1000

; Signature: ResumeMapBuilderTimers() -> void
; Parameters: none
; Globals: isActiveMapBuilder
; Returns: nothing
; Restarts replay polling and periodic window input when map-builder mode is active.
ResumeMapBuilderTimers() {
    global isActiveMapBuilder
    if (!isActiveMapBuilder) {
        return
    }
    SetUIDetectionTimer("Replay", A_ScriptDir "\images\replay_button.png", 25000, true, ReplayDetected)
    SetTimer(PressGAllDD2Windows, 5000)
}

; Signature: ResetReplayInactivityTimer() -> void
; Restarts the replay inactivity timer while map builder is active.
ResetReplayInactivityTimer() {
    global isActiveMapBuilder, replayInactivityTimeoutMs, mapBuilderRunning
    if (!isActiveMapBuilder || mapBuilderRunning)
        return
    SetTimer(StopIfReplayInactive, 0)
    SetTimer(StopIfReplayInactive, replayInactivityTimeoutMs)
}

; Signature: StopWithReason(reason) -> void
; Appends the timestamp and reason to Cache/event.log, then shuts down the PC if the
; Shutdown setting is true, otherwise reloads the script.
StopWithReason(reason) {
    global shutdownEnabled
    cacheDir := A_ScriptDir "\Cache"
    if (!DirExist(cacheDir))
        DirCreate(cacheDir)
    timestamp := FormatTime(A_Now, "yyyy/MM/dd HH")
    FileAppend(timestamp " | " reason Chr(10), cacheDir "\event.log")
    if (shutdownEnabled)
        Shutdown 13
    else
        Reload
}

; Signature: StopIfReplayInactive(*) -> void
; Stops the session if no build ran for 30 minutes while map builder is active.
StopIfReplayInactive(*) {
    global isActiveMapBuilder, mapBuilderRunning
    if (isActiveMapBuilder && !mapBuilderRunning)
        StopWithReason("No build for 30 mins")
}

; Signature: ToggleMapBuilder(skipInitialSleep := false) -> void
; Parameters:
;   skipInitialSleep - true to bypass the action's loading wait
; Globals: isActiveMapBuilder, activeMapBuilderAction
; Returns: nothing
; Enables or disables the map selected in mapToBuild.
ToggleMapBuilder(skipInitialSleep := false) {
    global isActiveMapBuilder, activeMapBuilderAction, mapToBuild

    if (isActiveMapBuilder) {
        isActiveMapBuilder := false
        activeMapBuilderAction := ""
        SetUIDetectionTimer("Replay", A_ScriptDir "\images\replay_button.png", 0)
        SetTimer(PressGAllDD2Windows, 0)
        SetTimer(StopIfReplayInactive, 0)
        ShowTimedTooltip(mapToBuild " OFF")
    } else {
        isActiveMapBuilder := true
        activeMapBuilderAction := mapToBuild
        ResetReplayInactivityTimer()
        ShowTimedTooltip("Building " mapToBuild)
        if (!RunMapBuilderAction(mapToBuild, skipInitialSleep)) {
            isActiveMapBuilder := false
            activeMapBuilderAction := ""
            SetTimer(StopIfReplayInactive, 0)
            return
        }
        SetUIDetectionTimer("Replay", A_ScriptDir "\images\replay_button.png", 25000, true, ReplayDetected)
        SetTimer(PressGAllDD2Windows, 5000)
    }
}

; Signature: RunMapBuilderAction(mapName, skipInitialSleep) -> Boolean
; Parameters:
;   mapName          - Map name registered in mapBuilderFunctions
;   skipInitialSleep - Passed to the action implementation
; Returns: true when the map function ran; false when the map name is unknown
; Dispatches a map name to its function.
RunMapBuilderAction(mapName, skipInitialSleep) {
    global mapBuilderFunctions, checkIfTownBeforeBuild, isActiveMapBuilder, mapBuilderRunning
    if (mapBuilderRunning)
        return false
    if (!mapBuilderFunctions.Has(mapName)) {
        ShowTimedTooltip("Unknown map: " mapName)
        return false
    }
    mapBuilderFunction := mapBuilderFunctions[mapName]
    SetTimer(StopIfReplayInactive, 0)
    try {
        mapBuilderFunction.Call(skipInitialSleep)
    } catch as err {
        ShowTimedTooltip("Could not run " mapName ": " err.Message)
        return false
    } finally {
        if (isActiveMapBuilder)
            ResetReplayInactivityTimer()
    }
    return true
}

; Signature: PressGAllDD2Windows(allowDuringMapBuilder := false) -> void
; Parameters:
;   allowDuringMapBuilder - true to send input while a build sequence is running
; Globals: mapBuilderRunning, allDD2Windows, mainDD2Window, altsDD2Windows
; Returns: nothing
; Sends periodic input to main and alt windows unless suppressed by an active build.
; Refreshing discovery here keeps input aligned with newly opened or closed accounts.
PressGAllDD2Windows(allowDuringMapBuilder := false) {
    global mapBuilderRunning, allDD2Windows, mainDD2Window, altsDD2Windows
    if (mapBuilderRunning && !allowDuringMapBuilder) {
        return
    }

    if (mainDD2Window) {
        ControlSend "g", , "ahk_id " mainDD2Window
        ControlSend "n", , "ahk_id " mainDD2Window
    }
    if (altsDD2Windows.Length) {
        for hwnd in altsDD2Windows {
            ControlSend "g", , "ahk_id " hwnd
        }
    }
}

; Signature: ScaleHorizontalPixels(pixels, referenceWidth := 1920) -> Integer
; Scales a pixel distance from a 1920-pixel reference width to the current screen width.
ScaleHorizontalPixels(pixels, referenceWidth := 1920) {
    return ScalePixels(pixels, referenceWidth, A_ScreenWidth)
}

; Signature: ScaleVerticalPixels(pixels, referenceHeight := 1080) -> Integer
; Scales a pixel distance from a 1080-pixel reference height to the current screen height.
ScaleVerticalPixels(pixels, referenceHeight := 1080) {
    return ScalePixels(pixels, referenceHeight, A_ScreenHeight)
}

ScalePixels(pixels, referenceSize, currentSize) {
    pixels := Integer(pixels)
    referenceSize := Integer(referenceSize)
    if (pixels <= 0 || referenceSize <= 0 || currentSize <= 0)
        return 0

    return Round(pixels * currentSize / referenceSize)
}

ScaleSignedPixels(pixels, scaleFunction, referenceSize) {
    if (!pixels)
        return 0

    scaledPixels := (scaleFunction = "horizontal")
        ? ScaleHorizontalPixels(Abs(pixels), referenceSize)
        : ScaleVerticalPixels(Abs(pixels), referenceSize)
    return pixels > 0 ? scaledPixels : -scaledPixels
}

GetCursorMovement(dxPixels, dyPixels, cursorX, cursorY, clientX, clientY, clientW, clientH) {
    dx := dxPixels
    dy := -dyPixels

    if (cursorX + dx < clientX)
        dx := clientX - cursorX
    if (cursorX + dx > clientX + clientW - 1)
        dx := clientX + clientW - 1 - cursorX
    if (cursorY + dy < clientY)
        dy := clientY - cursorY
    if (cursorY + dy > clientY + clientH - 1)
        dy := clientY + clientH - 1 - cursorY

    return [dx, dy]
}

; Signature: MooveCursorActiveWindow(horizontalPixels, verticalPixels, referenceWidth := 1920, referenceHeight := 1080, durationMs := 0) -> void
; Moves horizontally and vertically. Positive X moves right; positive Y moves up.
MooveCursorActiveWindow(horizontalPixels, verticalPixels := 0, referenceWidth := 1920, referenceHeight := 1080, durationMs := 0) {
    hwnd := WinExist("A")
    if (!hwnd)
        return

    horizontalPixels := Integer(horizontalPixels)
    verticalPixels := Integer(verticalPixels)
    if (!horizontalPixels && !verticalPixels)
        return

    dxPixels := ScaleSignedPixels(horizontalPixels, "horizontal", referenceWidth)
    dyPixels := ScaleSignedPixels(verticalPixels, "vertical", referenceHeight)
    durationMs := Integer(durationMs)
    if (durationMs < 0)
        return

    WinGetClientPos &clientX, &clientY, &clientW, &clientH, "ahk_id " hwnd
    MouseGetPos &cursorX, &cursorY
    movement := GetCursorMovement(dxPixels, dyPixels, cursorX, cursorY, clientX, clientY, clientW, clientH)

    MoveCursorRelative(movement[1], movement[2], durationMs)
}

MoveCursorRelative(dx, dy, durationMs := 0) {
    if (!dx && !dy)
        return

    durationMs := Integer(durationMs)
    if (durationMs <= 0) {
        SendInputRelativeMouseMove(dx, dy)
        return
    }

    absDx := Abs(dx)
    absDy := Abs(dy)
    steps := absDx > absDy ? absDx : absDy
    previousX := 0
    previousY := 0
    elapsedMs := 0

    Loop steps {
        progress := A_Index / steps
        stepX := Round(dx * progress) - previousX
        stepY := Round(dy * progress) - previousY
        previousX += stepX
        previousY += stepY

        if (stepX || stepY)
            SendInputRelativeMouseMove(stepX, stepY)
        if (A_Index < steps) {
            targetElapsedMs := Round(durationMs * A_Index / steps)
            stepDelay := targetElapsedMs - elapsedMs
            if (stepDelay > 0)
                Sleep stepDelay
            elapsedMs := targetElapsedMs
        }
    }
}

; Signature: SendInputRelativeMouseMove(dx, dy) -> void
; Sends one low-level relative mouse movement through SendInput.
SendInputRelativeMouseMove(dx, dy) {
    inputSize := A_PtrSize = 8 ? 40 : 28
    unionOffset := A_PtrSize
    input := Buffer(inputSize, 0)

    NumPut("UInt", 0, input, 0)
    NumPut("Int", dx, input, unionOffset)
    NumPut("Int", dy, input, unionOffset + 4)
    NumPut("UInt", 0, input, unionOffset + 8)
    NumPut("UInt", 0x0001, input, unionOffset + 12)
    NumPut("UInt", 0, input, unionOffset + 16)
    NumPut("UPtr", 0, input, unionOffset + (A_PtrSize = 8 ? 24 : 20))

    DllCall("user32\SendInput", "UInt", 1, "Ptr", input, "Int", inputSize)
}
