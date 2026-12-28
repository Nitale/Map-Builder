; To Tavern automation, cache, and image edge detection.

; Signature: LoadCache() -> void
; Parameters: none
; Globals: cacheFile, cachedRelX, cachedRelY, cachedWinW, cachedWinH, cacheValid
; Returns: nothing
; Loads the saved relative button position and window size; cacheValid indicates usable dimensions.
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

; Signature: SaveCache(relX, relY, winW, winH) -> void
; Parameters: relX, relY - button position relative to the window
;             winW, winH - window dimensions associated with that position
; Globals: cacheFile
; Returns: nothing
; Persists one cached button location for later window-size checks.
SaveCache(relX, relY, winW, winH) {
    global cacheFile
    IniWrite(relX, cacheFile, "Button", "RelX")
    IniWrite(relY, cacheFile, "Button", "RelY")
    IniWrite(winW, cacheFile, "Button", "WinW")
    IniWrite(winH, cacheFile, "Button", "WinH")
}

; Signature: ToggleGoTavern() -> void
; Parameters: none
; Globals: isActiveGoTavern
; Returns: nothing
; Starts/stops Tavern detection and periodic G input.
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

; Signature: PressG() -> void
; Parameters: none
; Globals: isActiveGoTavern, mainDD2Window
; Returns: nothing
; Sends G to the main DD2 window when Tavern mode is active.
PressG() {
    global isActiveGoTavern, mainDD2Window
    if (!isActiveGoTavern) {
        return
    }
    hwnd := mainDD2Window
    if (hwnd) {
        ControlSend "g", , "ahk_id " hwnd
    }
}

; Signature: ColorDist(c1, c2) -> Integer
; Parameters: c1, c2 - 0xRRGGBB-formatted color integers
; Returns: sum of absolute differences across RGB channels
ColorDist(c1, c2) {
    r1 := c1 & 0xFF, g1 := (c1 >> 8) & 0xFF, b1 := (c1 >> 16) & 0xFF
    r2 := c2 & 0xFF, g2 := (c2 >> 8) & 0xFF, b2 := (c2 >> 16) & 0xFF
    return Abs(r1 - r2) + Abs(g1 - g2) + Abs(b1 - b2)
}

; Signature: ScanEdge(startX, startY, dirX, dirY, maxDist := 400, step := 2) -> Array
; Parameters: startX/startY - scan origin; dirX/dirY - normalized scan direction;
;             maxDist - maximum scan distance; step - pixels between samples
; Returns: [x, y] of the last point before a major color transition
; Adjacent samples allow edge detection without assuming a fixed button size.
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

; Signature: FullDetect(searchX, searchY, searchWidth, searchHeight, buttonImg) -> Array|false
; Parameters: searchX/searchY - top-left of search area;
;             searchWidth/searchHeight - search area dimensions;
;             buttonImg - image file used by ImageSearch
; Returns: [centerX, centerY], or false when the image is not found
; ImageSearch provides a seed; four directional scans estimate the button bounds.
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

; Signature: CheckTavernButton() -> void
; Parameters: none
; Globals: Tavern state/cache globals and mainDD2Window
; Returns: nothing
; Uses cached coordinates if window dimensions match; otherwise reruns full detection.
CheckTavernButton() {
    global isActiveGoTavern, mainDD2Window
    global cachedRelX, cachedRelY, cachedWinW, cachedWinH, cacheValid
    if (!isActiveGoTavern) {
        return
    }

    hwnd := mainDD2Window
    if (!hwnd) {
        return
    }

    WinGetPos &winX, &winY, &winW, &winH, "ahk_id " hwnd
    resolutionChanged := (winW != cachedWinW || winH != cachedWinH)
    centerX := 0
    centerY := 0

    if (cacheValid && !resolutionChanged) {
        centerX := winX + cachedRelX
        centerY := winY + cachedRelY
    } else {
        cacheValid := false
        searchWidth := winW * 0.4
        searchHeight := winH * 0.3
        searchX := winX + winW * 0.6
        searchY := winY + winH - searchHeight
        buttonImg := A_ScriptDir "\images\to_tavern.png"
        result := FullDetect(searchX, searchY, searchWidth, searchHeight, buttonImg)

        if (result) {
            centerX := result[1]
            centerY := result[2]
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
