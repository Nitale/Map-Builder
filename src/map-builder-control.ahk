; Map-builder mode and timer orchestration.

mapBuilderFunctions := Map(
    "Wild Westival", PlaceMultiEACOnCarnival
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
