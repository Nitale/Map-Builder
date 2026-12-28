; Replay-button detection and replay action handling.

; Signature: CheckReplayButton() -> void
; Finds/clicks replay and reruns the active map-builder action.
CheckReplayButton() {
    global isActiveMapBuilder, replayActionRunning, mapBuilderRunning
    global activeMapBuilderAction, replayDiscoveryFile, mainDD2Window
    if (!isActiveMapBuilder || replayActionRunning || mapBuilderRunning)
        return

    if (!mainDD2Window)
        return

    replayImg := A_ScriptDir "\images\replay_button.png"
    WinGetClientPos &clientX, &clientY, &clientW, &clientH, "ahk_id " mainDD2Window
    section := "ClientWidth_" clientW
    cached := ReadReplayCache(replayDiscoveryFile, section, clientW)
    found := false

    ; Cache hit: one narrow, fixed-size search. This is the 99% fast path.
    if (cached) {
        replayWidth := cached.Width, replayHeight := cached.Height
        marginX := Max(12, replayWidth * 0.20), marginY := Max(8, replayHeight * 0.30)
        if (ImageSearch(&foundX, &foundY
            , clientX + cached.Left - marginX, clientY + cached.Top - marginY
            , clientX + cached.Left + cached.Width + marginX
            , clientY + cached.Top + cached.Height + marginY
            , "*90 *w" replayWidth " *h" replayHeight " " replayImg))
            found := true
    } else {
        ; No cache for this width: keep the original comprehensive first-discovery search.
        replayWidth := 205, replayHeight := 37
        try {
            image := ComObject("WIA.ImageFile"), image.LoadFile(replayImg)
            replayWidth := image.Width, replayHeight := image.Height
        } catch {
        }
        areas := [
            [clientX, clientY + clientH * 0.50, clientX + clientW, clientY + clientH],
            [clientX, clientY, clientX + clientW, clientY + clientH]]
        for area in areas
            for variation in [30, 60, 90]
                if (ImageSearch(&foundX, &foundY, area[1], area[2], area[3], area[4], "*" variation " " replayImg)) {
                    found := true
                    break 2
                }
    }
    if (!found)
        return

    replayLeft := foundX - clientX, replayTop := foundY - clientY
    if (!cached)
        WriteReplayCache(replayDiscoveryFile, section, clientW, replayLeft, replayTop, replayWidth, replayHeight)
    centerX := Round(foundX + replayWidth / 2), centerY := Round(foundY + replayHeight / 2)

    ShowTimedTooltip("Replay detected at " foundX "," foundY)
    replayActionRunning := true
    MouseMove centerX, centerY
    Sleep 50
    Click "Left"
    ShowTimedTooltip("Replay clicked!")
    ShowTimedTooltip("Running " activeMapBuilderAction)
    RunMapBuilderAction(activeMapBuilderAction, false)
    replayActionRunning := false
}

; Signature: ReadReplayCache(file, section, clientWidth) -> Object|false
; Reads and validates replay discovery values for the current client width.
ReadReplayCache(file, section, clientWidth) {
    left := IniRead(file, section, "ReplayLeft", "")
    top := IniRead(file, section, "ReplayTop", "")
    width := IniRead(file, section, "ReplayWidth", "")
    height := IniRead(file, section, "ReplayHeight", "")
    if (IniRead(file, section, "ClientWidth", "") != clientWidth
        || left = "" || top = "" || width = "" || height = "")
        return false
    return {Left: Integer(left), Top: Integer(top), Width: Integer(width), Height: Integer(height)}
}

; Signature: WriteReplayCache(file, section, clientWidth, left, top, width, height) -> void
; Persists replay discovery values; reports INI write failures through the UI.
WriteReplayCache(file, section, clientWidth, left, top, width, height) {
    try {
        IniWrite(clientWidth, file, section, "ClientWidth")
        IniWrite(left, file, section, "ReplayLeft")
        IniWrite(top, file, section, "ReplayTop")
        IniWrite(width, file, section, "ReplayWidth")
        IniWrite(height, file, section, "ReplayHeight")
    } catch as err {
        ShowTimedTooltip("Replay discovery write failed: " err.Message)
    }
}
