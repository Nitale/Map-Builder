; Generic UI image detection, caching, verification, and clicking.

uiDetectionTimers := Map()

; Signature: SetUIDetectionTimer(name, imagePath, interval, shouldClick := false, detectedCallback := false) -> void
; Registers or stops one bound timer for the generic UI detection wrapper.
SetUIDetectionTimer(name, imagePath, interval, shouldClick := false, detectedCallback := false) {
    global uiDetectionTimers
    if (uiDetectionTimers.Has(name))
        SetTimer(uiDetectionTimers[name], 0)
    if (interval = 0)
        return

    callback := UIDetectionTimer.Bind(name, imagePath, shouldClick, detectedCallback)
    uiDetectionTimers[name] := callback
    SetTimer(callback, interval)
}

; Signature: UIDetectionTimer(name, imagePath, shouldClick, detectedCallback, *) -> void
; Generic timer wrapper shared by every UI element.
UIDetectionTimer(name, imagePath, shouldClick, detectedCallback, *) {
    if (!DetectUI(name, imagePath, shouldClick))
        return
    if (detectedCallback != false)
        detectedCallback.Call()
}

; Signature: DetectUI(name, imagePath, shouldClick := false) -> Boolean
; Detects one UI element, using a per-element cache after first discovery.
DetectUI(name, imagePath, shouldClick := false) {
    global mainDD2Window
    if (!mainDD2Window)
        return false

    if (!FileExist(imagePath))
        return false

    WinGetClientPos &clientX, &clientY, &clientW, &clientH, "ahk_id " mainDD2Window
    section := "ClientWidth_" clientW
    cacheFile := GetUICacheFile(name)
    cached := ReadUICache(cacheFile, section, clientW)
    found := false

    if (cached) {
        replayWidth := cached.Width, replayHeight := cached.Height
        firstResult := SearchUIAtCache(clientX, clientY, imagePath, cached)
        if (firstResult) {
            found := true
            foundX := firstResult[1], foundY := firstResult[2]

            secondResult := SearchUIAtCache(clientX, clientY, imagePath, cached)
            if (secondResult && UIPositionsMatch(foundX, foundY, secondResult[1], secondResult[2])) {
                foundX := secondResult[1], foundY := secondResult[2]
                if (name = "Replay")
                    ShowTimedTooltip("First detection attempt")
                else
                    ShowTimedTooltip(name ": First detection attempt")
            } else {
                thirdResult := SearchUIAtCache(clientX, clientY, imagePath, cached)
                if (thirdResult) {
                    foundX := thirdResult[1], foundY := thirdResult[2]
                    if (name = "Replay")
                        ShowTimedTooltip("Not detected at first attempt")
                    else
                        ShowTimedTooltip(name ": Not detected at first attempt")
                    replayLeft := foundX - clientX, replayTop := foundY - clientY
                    WriteUICache(cacheFile, section, clientW, replayLeft, replayTop, replayWidth, replayHeight, name)
                } else {
                    found := false
                }
            }
        }
    } else {
        replayWidth := 205, replayHeight := 37
        try {
            image := ComObject("WIA.ImageFile"), image.LoadFile(imagePath)
            replayWidth := image.Width, replayHeight := image.Height
        } catch {
        }

        ; First discovery: one full-screen client search, with no half-screen shortcut.
        for variation in [30, 60, 90]
            if (ImageSearch(&foundX, &foundY
                , clientX, clientY, clientX + clientW, clientY + clientH
                , "*" variation " " imagePath)) {
                found := true
                break
            }
    }

    if (!found) {
        ShowTimedTooltip(name " not found")
        return false
    }

    replayLeft := foundX - clientX, replayTop := foundY - clientY
    if (!cached)
        WriteUICache(cacheFile, section, clientW, replayLeft, replayTop, replayWidth, replayHeight, name)
    centerX := Round(foundX + replayWidth / 2), centerY := Round(foundY + replayHeight / 2)

    if (!cached)
        ShowTimedTooltip(name " detected at " foundX "," foundY "and registered")

    if (shouldClick) {
        ClickWindow(mainDD2Window, centerX - clientX, centerY - clientY)
        Sleep 1500
        clickedElement := {Left: foundX - clientX, Top: foundY - clientY, Width: replayWidth, Height: replayHeight}
        if (!SearchUIAtCache(clientX, clientY, imagePath, clickedElement)) {
            ShowTimedTooltip(name " clicked in background!")
            return true
        }
        ; Still displayed: the background click was ignored, so use the real mouse.
        previousFocus := TakeFocus(mainDD2Window)
        if (!previousFocus) {
            ShowTimedTooltip("Could not activate Dungeon Defenders 2")
            return false
        }
        MouseMove centerX, centerY
        Sleep 50
        Click "Left"
        Sleep 100
        GiveFocusBack(previousFocus)
        ShowTimedTooltip(name " clicked with the real mouse!")
    }
    return true
}

ReplayDetected(*) {
    global isActiveMapBuilder, replayActionRunning, mapBuilderRunning
    global activeMapBuilderAction
    if (!isActiveMapBuilder || replayActionRunning || mapBuilderRunning)
        return

    ResetReplayInactivityTimer()
    replayActionRunning := true
    ShowTimedTooltip("Running " activeMapBuilderAction)
    RunMapBuilderAction(activeMapBuilderAction, false)
    replayActionRunning := false
}

TavernInputTimer(*) {
    global isActiveGoTavern, mainDD2Window
    if (isActiveGoTavern && mainDD2Window)
        ControlSend "g", , "ahk_id " mainDD2Window
}

; Signature: SearchUIAtCache(clientX, clientY, imagePath, cached) -> Array|false
; Looks in the DD2 window itself, so another window may cover it, then on the screen.
SearchUIAtCache(clientX, clientY, imagePath, cached) {
    global mainDD2Window
    replayWidth := cached.Width, replayHeight := cached.Height
    marginX := Max(12, replayWidth * 0.20), marginY := Max(8, replayHeight * 0.30)
    found := SearchWindowImage(mainDD2Window, imagePath, cached, marginX, marginY)
    if (found)
        return [clientX + found[1], clientY + found[2]]
    if (ImageSearch(&foundX, &foundY
        , clientX + cached.Left - marginX, clientY + cached.Top - marginY
        , clientX + cached.Left + cached.Width + marginX
        , clientY + cached.Top + cached.Height + marginY
        , "*90 *w" replayWidth " *h" replayHeight " " imagePath))
        return [foundX, foundY]
    return false
}

; Signature: UIPositionsMatch(firstX, firstY, secondX, secondY) -> Boolean
UIPositionsMatch(firstX, firstY, secondX, secondY) {
    return Abs(firstX - secondX) <= 3 && Abs(firstY - secondY) <= 3
}

; Signature: GetUICacheFile(name) -> String
GetUICacheFile(name) {
    safeName := RegExReplace(name, "[^a-zA-Z0-9_-]", "_")
    safeName := Trim(safeName)
    if (safeName = "")
        safeName := "UI"
    cacheDir := A_ScriptDir "\Cache"
    DirCreate(cacheDir)
    return cacheDir "\" safeName ".ini"
}

; Signature: ReadUICache(file, section, clientWidth) -> Object|false
ReadUICache(file, section, clientWidth) {
    left := IniRead(file, section, "Left", "")
    top := IniRead(file, section, "Top", "")
    width := IniRead(file, section, "Width", "")
    height := IniRead(file, section, "Height", "")
    if (IniRead(file, section, "ClientWidth", "") != clientWidth
        || left = "" || top = "" || width = "" || height = "")
        return false
    return {Left: Integer(left), Top: Integer(top), Width: Integer(width), Height: Integer(height)}
}

; Signature: WriteUICache(file, section, clientWidth, left, top, width, height, name) -> void
WriteUICache(file, section, clientWidth, left, top, width, height, name) {
    try {
        IniWrite(clientWidth, file, section, "ClientWidth")
        IniWrite(left, file, section, "Left")
        IniWrite(top, file, section, "Top")
        IniWrite(width, file, section, "Width")
        IniWrite(height, file, section, "Height")
    } catch as err {
        ShowTimedTooltip(name " cache write failed: " err.Message)
    }
}
