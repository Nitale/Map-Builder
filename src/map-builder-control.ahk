; Map-builder mode and timer orchestration.

; Build: places the defenses. CreateLobby (optional): creates the map lobby.
mapBuilderFunctions := Map(
    "Wild Westival", {Build: PlaceMultiEACOnCarnival, CreateLobby: CreateMapWildWestival},
    "Unholy Catacomb", {Build: BuildUnholyCatacomb}
)

replayInactivityTimeoutMs := 15 * 60 * 1000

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
; Appends the timestamp and reason to Cache/event.log, then follows the ErrorMode setting:
; "Shutdown" turns off the PC, "Recreate" restarts DD2 and recreates the map lobby,
; "Reload" reloads the script.
StopWithReason(reason) {
    global errorMode, mapBuilderRunning
    LogEvent(reason)
    switch errorMode, false {
        case "Shutdown":
            Shutdown 13
        case "Recreate":
            ; The build is over. Run in a new thread, once the calling build has returned.
            mapBuilderRunning := false
            SetTimer(CreateSelectedMapLobby, -100)
        default:
            Reload
    }
}

; Signature: LogEvent(message) -> void
; Appends the timestamp and message to Cache/event.log.
LogEvent(message) {
    cacheDir := A_ScriptDir "\Cache"
    if (!DirExist(cacheDir))
        DirCreate(cacheDir)
    timestamp := FormatTime(A_Now, "yyyy/MM/dd HH:mm")
    FileAppend(timestamp " | " message Chr(10), cacheDir "\event.log")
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
    mapBuilderFunction := mapBuilderFunctions[mapName].Build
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
