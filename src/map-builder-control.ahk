; Map-builder mode and timer orchestration.

mapBuilderFunctions := Map(
    "Wild Westival", PlaceMultiEACOnCarnival,
    "Unholy Catacomb", BuildUnholyCatacomb
)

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
    SetTimer(CheckReplayButton, 25000)
    SetTimer(PressGAllDD2Windows, 5000)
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
        SetTimer(CheckReplayButton, 0)
        SetTimer(PressGAllDD2Windows, 0)
        ShowTimedTooltip(mapToBuild " OFF")
    } else {
        isActiveMapBuilder := true
        activeMapBuilderAction := mapToBuild
        ShowTimedTooltip("Building " mapToBuild)
        if (!RunMapBuilderAction(mapToBuild, skipInitialSleep)) {
            isActiveMapBuilder := false
            activeMapBuilderAction := ""
            return
        }
        SetTimer(CheckReplayButton, 25000)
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
    global mapBuilderFunctions
    if (!mapBuilderFunctions.Has(mapName)) {
        ShowTimedTooltip("Unknown map: " mapName)
        return false
    }
    mapBuilderFunction := mapBuilderFunctions[mapName]
    try {
        mapBuilderFunction.Call(skipInitialSleep)
    } catch as err {
        ShowTimedTooltip("Could not run " mapName ": " err.Message)
        return false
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
    pixels := Integer(pixels)
    referenceWidth := Integer(referenceWidth)
    if (pixels <= 0 || referenceWidth <= 0 || A_ScreenWidth <= 0)
        return 0

    return Round(pixels * A_ScreenWidth / referenceWidth)
}

; Signature: ScaleVerticalPixels(pixels, referenceHeight := 1080) -> Integer
; Scales a pixel distance from a 1080-pixel reference height to the current screen height.
ScaleVerticalPixels(pixels, referenceHeight := 1080) {
    pixels := Integer(pixels)
    referenceHeight := Integer(referenceHeight)
    if (pixels <= 0 || referenceHeight <= 0 || A_ScreenHeight <= 0)
        return 0

    return Round(pixels * A_ScreenHeight / referenceHeight)
}

; Signature: MooveCursorActiveWindow(direction, pixels, referenceWidth := 1920, referenceHeight := 1080) -> void
; Moves the cursor in one direction, scaling pixels to the current screen resolution.
MooveCursorActiveWindow(direction, pixels, referenceWidth := 1920, referenceHeight := 1080) {
    hwnd := WinExist("A")
    if (!hwnd)
        return

    direction := StrLower(Trim(direction))
    if (direction != "left" && direction != "right" && direction != "up" && direction != "down")
        return
    if (direction = "left" || direction = "right")
        pixels := ScaleHorizontalPixels(pixels, referenceWidth)
    else
        pixels := ScaleVerticalPixels(pixels, referenceHeight)
    if (pixels <= 0)
        return

    WinGetClientPos &clientX, &clientY, &clientW, &clientH, "ahk_id " hwnd
    MouseGetPos &cursorX, &cursorY
    dx := 0
    dy := 0

    if (direction = "right") {
        dx := pixels
        if (cursorX + dx > clientX + clientW - 1)
            dx := clientX + clientW - 1 - cursorX
    } else if (direction = "left") {
        dx := -pixels
        if (cursorX + dx < clientX)
            dx := clientX - cursorX
    } else if (direction = "down") {
        dy := pixels
        if (cursorY + dy > clientY + clientH - 1)
            dy := clientY + clientH - 1 - cursorY
    } else {
        dy := -pixels
        if (cursorY + dy < clientY)
            dy := clientY - cursorY
    }

    if (dx || dy)
        SendInputRelativeMouseMove(dx, dy)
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
