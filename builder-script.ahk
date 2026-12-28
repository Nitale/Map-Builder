#Requires AutoHotkey v2.0

; Go Tavern - To Tavern button auto-clicker + G loop (standalone)
; F8 toggles:
;   - Every 15s: check for To Tavern button image, click if found
;   - Every 5s:  press G on the main DD2 window
; F12: reload script

isActiveGoTavern := false
isActiveMapBuilder := false
replayActionRunning := false
mapBuilderRunning := false
activeMapBuilderAction := ""
allDD2Windows := []
mainDD2Window := 0
altsDD2Windows := []

mapBuilderSettingsFile := A_ScriptDir "\map-builder.ini"
timeBetweenKeys := 1000
upgradeKey := "t"
giveManaKey := "m"
respawnKey := "l"
lavamancersOnAlts := false
loadingMapWaitTimer := 45000

LoadMapBuilderSettings() {
    global mapBuilderSettingsFile, timeBetweenKeys, upgradeKey, giveManaKey, respawnKey, lavamancersOnAlts, loadingMapWaitTimer

    if (!FileExist(mapBuilderSettingsFile)) {
        IniWrite("1000", mapBuilderSettingsFile, "MapBuilder", "TimeBetweenKeys")
        IniWrite("t", mapBuilderSettingsFile, "MapBuilder", "UpgradeKey")
        IniWrite("m", mapBuilderSettingsFile, "MapBuilder", "GiveManaKey")
        IniWrite("l", mapBuilderSettingsFile, "MapBuilder", "RespawnKey")
        IniWrite("false", mapBuilderSettingsFile, "MapBuilder", "LavamancersOnAlts")
        IniWrite("45000", mapBuilderSettingsFile, "MapBuilder", "LoadingMapWaitTimer")
    }

    timeBetweenKeys := Integer(IniRead(mapBuilderSettingsFile, "MapBuilder", "TimeBetweenKeys", "1000"))
    upgradeKey := IniRead(mapBuilderSettingsFile, "MapBuilder", "UpgradeKey", "t")
    giveManaKey := IniRead(mapBuilderSettingsFile, "MapBuilder", "GiveManaKey", "m")
    respawnKey := IniRead(mapBuilderSettingsFile, "MapBuilder", "RespawnKey", "l")
    loadingMapWaitTimer := Integer(IniRead(mapBuilderSettingsFile, "MapBuilder", "LoadingMapWaitTimer", "45000"))
    lavamancersOnAltsValue := StrLower(IniRead(mapBuilderSettingsFile, "MapBuilder", "LavamancersOnAlts", "false"))
    lavamancersOnAlts := (lavamancersOnAltsValue = "true" || lavamancersOnAltsValue = "1")
}

LoadMapBuilderSettings()

#Include map-builder.ahk

; Cache file for persistent button position (survives script restarts)
cacheFile := A_ScriptDir "\go_tavern_cache.ini"

; Cached button position (relative to window top-left corner)
cachedRelX := 0
cachedRelY := 0
cachedWinW := 0
cachedWinH := 0
cacheValid := false

replayDiscoveryFile := A_ScriptDir "\replay_discoveries.ini"

; Use screen coordinates (default, but explicit for clarity)
CoordMode "Pixel", "Screen"
CoordMode "Mouse", "Screen"

ShowTimedTooltip(text) {
    ToolTip(text)
    SetTimer(HideTimedTooltip, 0)
    SetTimer(HideTimedTooltip, -3000)
}

HideTimedTooltip(*) {
    ToolTip("")
}

F8::ToggleGoTavern()
F10::ToggleMapBuilder("PlaceMultiEACOnCarnival", true)
F12::Reload()
Numpad1::ActivateDD2WindowByIndex(1)
Numpad2::ActivateDD2WindowByIndex(2)
Numpad3::ActivateDD2WindowByIndex(3)
Numpad4::ActivateDD2WindowByIndex(4)

ShowTimedTooltip("Go Tavern script started")
InitializeDD2Windows()

InitializeDD2Windows() {
    global allDD2Windows, mainDD2Window, altsDD2Windows
    allDD2Windows := []
    mainDD2Window := 0
    altsDD2Windows := []
    windowsByPid := []
    baseTitle := "Dungeon Defenders 2"

    try {
        windows := WinGetList("ahk_exe DunDefGame.exe")
        if (!windows.Length) {
            windows := WinGetList("Dungeon Defenders 2")
        }

        for hwnd in windows {
            try {
                title := WinGetTitle("ahk_id " hwnd)
                if (!InStr(title, "Dungeon Defenders 2")) {
                    continue
                }
                windowsByPid.Push({
                    Hwnd: hwnd,
                    Pid: WinGetPID("ahk_id " hwnd),
                    Title: title,
                    SteamNumber: 0
                })
            }
            catch {
                continue
            }
        }
    } catch {
        allDD2Windows := []
    }

    n := windowsByPid.Length
    if (n > 1) {
        Loop n - 1 {
            i := A_Index
            Loop n - i {
                j := A_Index
                if (windowsByPid[j].Pid > windowsByPid[j + 1].Pid) {
                    temp := windowsByPid[j]
                    windowsByPid[j] := windowsByPid[j + 1]
                    windowsByPid[j + 1] := temp
                }
            }
        }
    }

    for window in windowsByPid {
        if (RegExMatch(window.Title, "i)Steam_(\d+)", &steamMatch)) {
            window.SteamNumber := Integer(steamMatch[1])
        }

        trimmedTitle := Trim(window.Title)
        if (!InStr(trimmedTitle, "Steam_", false) && SubStr(trimmedTitle, 1, StrLen(baseTitle)) = baseTitle) {
            suffix := Trim(SubStr(trimmedTitle, StrLen(baseTitle) + 1))
            if (suffix = "" || RegExMatch(suffix, "i)^\[DX.*\]$")) {
                if (!mainDD2Window) {
                    mainDD2Window := window.Hwnd
                }
            }
        }
    }

    if (!mainDD2Window && windowsByPid.Length) {
        mainDD2Window := windowsByPid[1].Hwnd
    }

    hasSteamNumbers := false
    for window in windowsByPid {
        if (window.Hwnd = mainDD2Window) {
            continue
        }
        if (window.SteamNumber > 0) {
            hasSteamNumbers := true
            break
        }
    }

    for window in windowsByPid {
        if (window.Hwnd != mainDD2Window) {
            altsDD2Windows.Push(window.Hwnd)
        }
    }

    if (hasSteamNumbers) {
        n := altsDD2Windows.Length
        if (n > 1) {
            Loop n - 1 {
                i := A_Index
                Loop n - i {
                    j := A_Index
                    leftWindow := 0
                    rightWindow := 0
                    for window in windowsByPid {
                        if (window.Hwnd = altsDD2Windows[j]) {
                            leftWindow := window
                        }
                        if (window.Hwnd = altsDD2Windows[j + 1]) {
                            rightWindow := window
                        }
                    }
                    leftKey := leftWindow.SteamNumber > 0 ? leftWindow.SteamNumber : 2147483647
                    rightKey := rightWindow.SteamNumber > 0 ? rightWindow.SteamNumber : 2147483647
                    if (leftKey > rightKey || (leftKey = rightKey && leftWindow.Pid > rightWindow.Pid)) {
                        temp := altsDD2Windows[j]
                        altsDD2Windows[j] := altsDD2Windows[j + 1]
                        altsDD2Windows[j + 1] := temp
                    }
                }
            }
        }
    }

    if (mainDD2Window) {
        allDD2Windows.Push(mainDD2Window)
    }
    for hwnd in altsDD2Windows {
        if (hwnd != mainDD2Window) {
            allDD2Windows.Push(hwnd)
        }
    }
}

ActivateDD2WindowByIndex(index) {
    global allDD2Windows
    InitializeDD2Windows()
    if (!allDD2Windows.Length || index > allDD2Windows.Length) {
        ShowTimedTooltip("DD2 window " index " not found (" allDD2Windows.Length " found)")
        return
    }

    try {
        WinActivate "ahk_id " allDD2Windows[index]
    } catch {
        ShowTimedTooltip("DD2 window " index " no longer exists")
    }
}

ResumeMapBuilderTimers() {
    global isActiveMapBuilder
    if (!isActiveMapBuilder) {
        return
    }
    SetTimer(CheckReplayButton, 25000)
    SetTimer(PressGAllDD2Windows, 5000)
}

ToggleMapBuilder(actionName, skipInitialSleep := false) {
    global isActiveMapBuilder, activeMapBuilderAction
    
    if (isActiveMapBuilder) {
        isActiveMapBuilder := false
        activeMapBuilderAction := ""
        SetTimer(CheckReplayButton, 0)
        SetTimer(PressGAllDD2Windows, 0)
        ShowTimedTooltip(actionName " OFF")
    } else {
        isActiveMapBuilder := true
        activeMapBuilderAction := actionName
        RunMapBuilderAction(actionName, skipInitialSleep)
        ShowTimedTooltip(actionName " ON")
        SetTimer(CheckReplayButton, 25000)
        SetTimer(PressGAllDD2Windows, 5000)
    }
}

RunMapBuilderAction(actionName, skipInitialSleep) {
    if (actionName = "PlaceMultiEACOnCarnival") {
        PlaceMultiEACOnCarnival(skipInitialSleep)
    } else {
        throw Error("Unknown MapBuilder action: " actionName)
    }
}

PressGAllDD2Windows(allowDuringMapBuilder := false) {
    global mapBuilderRunning, allDD2Windows, mainDD2Window, altsDD2Windows
    if (mapBuilderRunning && !allowDuringMapBuilder) {
        return
    }

    InitializeDD2Windows()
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

CheckReplayButton() {
    global isActiveMapBuilder, replayActionRunning, mapBuilderRunning, activeMapBuilderAction, replayDiscoveryFile, mainDD2Window
    if (!isActiveMapBuilder || replayActionRunning || mapBuilderRunning) {
        return
    }

    InitializeDD2Windows()
    replayImg := A_ScriptDir "\images\replay_button.png"
    foundReplay := false
    replayWidth := 205
    replayHeight := 37

    if (!mainDD2Window) {
        return
    }

    hwnd := mainDD2Window
    WinGetPos &winX, &winY, &winW, &winH, "ahk_id " hwnd
    WinGetClientPos &clientX, &clientY, &clientW, &clientH, "ahk_id " hwnd

    discoverySection := "ClientWidth_" clientW
    cachedClientWidth := IniRead(replayDiscoveryFile, discoverySection, "ClientWidth", "")
    cachedReplayLeft := IniRead(replayDiscoveryFile, discoverySection, "ReplayLeft", "")
    cachedReplayTop := IniRead(replayDiscoveryFile, discoverySection, "ReplayTop", "")
    cachedReplayWidth := IniRead(replayDiscoveryFile, discoverySection, "ReplayWidth", "")
    cachedReplayHeight := IniRead(replayDiscoveryFile, discoverySection, "ReplayHeight", "")
    hasReplayDiscovery := cachedClientWidth != "" && cachedClientWidth = clientW
        && cachedReplayLeft != "" && cachedReplayTop != "" && cachedReplayWidth != ""
        && cachedReplayHeight != ""

    if (hasReplayDiscovery) {
        replayWidth := Integer(cachedReplayWidth)
        replayHeight := Integer(cachedReplayHeight)
        marginX := Max(12, replayWidth * 0.20)
        marginY := Max(8, replayHeight * 0.30)
        searchX := Round(clientX + Integer(cachedReplayLeft) - marginX)
        searchY := Round(clientY + Integer(cachedReplayTop) - marginY)
        searchRight := Round(clientX + Integer(cachedReplayLeft) + replayWidth + marginX)
        searchBottom := Round(clientY + Integer(cachedReplayTop) + replayHeight + marginY)

        for scaleFactor in [0.85, 1, 1.15] {
            replayWidth := Round(Integer(cachedReplayWidth) * scaleFactor)
            replayHeight := Round(Integer(cachedReplayHeight) * scaleFactor)
            searchOptions := "*90 *w" replayWidth " *h" replayHeight " " replayImg
            if (ImageSearch(&foundX, &foundY, searchX, searchY, searchRight, searchBottom, searchOptions)) {
                foundReplay := true
                break
            }
        }
    }

    if (!foundReplay) {
        replayWidth := 205
        replayHeight := 37
        try {
            replayImage := ComObject("WIA.ImageFile")
            replayImage.LoadFile(replayImg)
            replayWidth := replayImage.Width
            replayHeight := replayImage.Height
        } catch {
            ; Native ImageSearch does not require these dimensions. Keep dimensions
            ; for caching and the replay center calculation if WIA is unavailable.
        }

        ; The replay button is guaranteed to be in the lower half of the
        ; DD2 client area. Search this large native-resolution area first.
        ; The replacement image should be a screenshot from the same resolution
        ; and UI scale, so do not resize it using 1920p assumptions.
        searchAreas := [
            [Round(clientX), Round(clientY + clientH * 0.50), Round(clientX + clientW), Round(clientY + clientH)],
            [Round(clientX), Round(clientY), Round(clientX + clientW), Round(clientY + clientH)]
        ]

        for area in searchAreas {
            for variation in [30, 60, 90] {
                searchOptions := "*" variation " " replayImg
                if (ImageSearch(&foundX, &foundY, area[1], area[2], area[3], area[4], searchOptions)) {
                    foundReplay := true
                    break
                }
            }
            if (foundReplay) {
                break
            }
        }
    }

    if (!foundReplay) {
        return
    }

    replayLeft := foundX - clientX
    replayTop := foundY - clientY

    try {
        IniWrite(clientW, replayDiscoveryFile, discoverySection, "ClientWidth")
        IniWrite(replayLeft, replayDiscoveryFile, discoverySection, "ReplayLeft")
        IniWrite(replayTop, replayDiscoveryFile, discoverySection, "ReplayTop")
        IniWrite(replayWidth, replayDiscoveryFile, discoverySection, "ReplayWidth")
        IniWrite(replayHeight, replayDiscoveryFile, discoverySection, "ReplayHeight")
    } catch as err {
        ShowTimedTooltip("Replay discovery write failed: " err.Message)
    }

    centerX := Round(foundX + replayWidth / 2)
    centerY := Round(foundY + replayHeight / 2)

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

; Load cache from file on script start
LoadCache() {
    global cacheFile, cachedRelX, cachedRelY, cachedWinW, cachedWinH, cacheValid
    if !FileExist(cacheFile) {
        return
    }
    try {
        cachedRelX := IniRead(cacheFile, "Button", "RelX", 0)
        cachedRelY := IniRead(cacheFile, "Button", "RelY", 0)
        cachedWinW := IniRead(cacheFile, "Button", "WinW", 0)
        cachedWinH := IniRead(cacheFile, "Button", "WinH", 0)
        cacheValid := (cachedWinW > 0 && cachedWinH > 0)
    }
}

; Save cache to file
SaveCache(relX, relY, winW, winH) {
    global cacheFile
    IniWrite(relX, cacheFile, "Button", "RelX")
    IniWrite(relY, cacheFile, "Button", "RelY")
    IniWrite(winW, cacheFile, "Button", "WinW")
    IniWrite(winH, cacheFile, "Button", "WinH")
}

LoadCache()

ToggleGoTavern() {
    global isActiveGoTavern
    if (isActiveGoTavern) {
        isActiveGoTavern := false
        SetTimer(CheckTavernButton, 0)
        SetTimer(PressG, 0)
        ShowTimedTooltip("Go Tavern OFF")
    } else {
        isActiveGoTavern := true
        ShowTimedTooltip("Go Tavern ON")
        CheckTavernButton()
        SetTimer(CheckTavernButton, 15000)
        PressG()
        SetTimer(PressG, 5000)
    }
}

PressG() {
    global isActiveGoTavern, mainDD2Window
    if (!isActiveGoTavern) {
        return
    }
    InitializeDD2Windows()
    hwnd := mainDD2Window
    if (hwnd) {
        ControlSend "g", , "ahk_id " hwnd
    }
}

; Color distance (sum of RGB channel differences)
ColorDist(c1, c2) {
    r1 := c1 & 0xFF, g1 := (c1 >> 8) & 0xFF, b1 := (c1 >> 16) & 0xFF
    r2 := c2 & 0xFF, g2 := (c2 >> 8) & 0xFF, b2 := (c2 >> 16) & 0xFF
    return Abs(r1 - r2) + Abs(g1 - g2) + Abs(b1 - b2)
}

; Scan in a direction, finding the outer edge of the button.
; Compares adjacent pixels, stops at major color transition (button edge).
ScanEdge(startX, startY, dirX, dirY, maxDist := 400, step := 2) {
    prevColor := PixelGetColor(startX, startY)
    lastGoodX := startX
    lastGoodY := startY
    
    Loop maxDist / step {
        checkX := startX + dirX * A_Index * step
        checkY := startY + dirY * A_Index * step
        if (checkX < 0 || checkY < 0) {
            break
        }
        
        currColor := PixelGetColor(checkX, checkY)
        dist := ColorDist(currColor, prevColor)
        
        if (dist > 120) {
            break
        }
        
        lastGoodX := checkX
        lastGoodY := checkY
        prevColor := currColor
    }
    return [lastGoodX, lastGoodY]
}

; Full detection: ImageSearch + edge scanning to measure button bounds
; Returns [centerX, centerY] or false
FullDetect(searchX, searchY, searchWidth, searchHeight, buttonImg) {
    if !ImageSearch(&foundX, &foundY, searchX, searchY, searchX + searchWidth, searchY + searchHeight, "*90 " buttonImg) {
        return false
    }
    
    rightResult := ScanEdge(foundX, foundY, 1, 0)
    rightEdge := rightResult[1]
    downResult := ScanEdge(foundX, foundY, 0, 1)
    bottomEdge := downResult[2]
    leftResult := ScanEdge(foundX, foundY, -1, 0)
    leftEdge := leftResult[1]
    upResult := ScanEdge(foundX, foundY, 0, -1)
    topEdge := upResult[2]
    
    centerX := (leftEdge + rightEdge) // 2
    centerY := (topEdge + bottomEdge) // 2
    
    return [centerX, centerY]
}

CheckTavernButton() {
    global isActiveGoTavern, mainDD2Window
    global cachedRelX, cachedRelY, cachedWinW, cachedWinH, cacheValid
    if (!isActiveGoTavern) {
        return
    }
    
    ; Find the main DD2 window
    InitializeDD2Windows()
    hwnd := mainDD2Window
    if (!hwnd) {
        return
    }
    
    ; Get current window geometry
    WinGetPos &winX, &winY, &winW, &winH, "ahk_id " hwnd
    
    ; Check if resolution changed since cache was saved
    resolutionChanged := (winW != cachedWinW || winH != cachedWinH)
    
    centerX := 0
    centerY := 0
    
    if (cacheValid && !resolutionChanged) {
        ; Use cached position directly - resolution unchanged
        centerX := winX + cachedRelX
        centerY := winY + cachedRelY
    } else {
        ; Full detection needed (no cache or resolution changed)
        cacheValid := false
        
        ; Calculate search area relative to window size
        searchWidth := winW * 0.4
        searchHeight := winH * 0.3
        searchX := winX + winW * 0.6
        searchY := winY + winH - searchHeight
        
        buttonImg := A_ScriptDir "\images\to_tavern.png"
        
        result := FullDetect(searchX, searchY, searchWidth, searchHeight, buttonImg)
        
        if (result) {
            centerX := result[1]
            centerY := result[2]
            
            ; Cache relative position + resolution
            cachedRelX := centerX - winX
            cachedRelY := centerY - winY
            cachedWinW := winW
            cachedWinH := winH
            cacheValid := true
            SaveCache(cachedRelX, cachedRelY, cachedWinW, cachedWinH)
        } else {
            return
        }
    }
    
    MouseMove centerX, centerY
    Sleep 50
    Click "Left"
    ShowTimedTooltip("To Tavern clicked!")
}
