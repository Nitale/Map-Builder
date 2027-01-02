; Mouse cursor movement and resolution scaling.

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

; Signature: MooveCursorActiveWindow(horizontalPixels, verticalPixels := 0, durationMs := 0, referenceWidth := 1920, referenceHeight := 1080, exact := false) -> void
; Moves horizontally and vertically. Positive X moves right; positive Y moves up.
; exact - true to land on the precise pixel (menus), ignoring Windows mouse acceleration and durationMs.
MooveCursorActiveWindow(horizontalPixels, verticalPixels := 0, durationMs := 0, referenceWidth := 1920, referenceHeight := 1080, exact := false) {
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

    if (exact) {
        MouseMove cursorX + movement[1], cursorY + movement[2]
        return
    }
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

; Signature: CenterCursorOnScreen() -> void
; Moves the cursor to the center of the primary screen.
CenterCursorOnScreen() {
    CoordMode "Mouse", "Screen"
    MouseMove A_ScreenWidth // 2, A_ScreenHeight // 2
}

; Signature: MoveCursorFromCenter(x, y, referenceWidth := 2560, referenceHeight := 1440) -> void
; Parameters:
;   x, y - Target screen position, measured at the reference resolution
; Globals: timeBetweenKeys, mainDD2Window
; Brings the main DD2 window to the front, centers the cursor, moves it to the target, then clicks.
; The window is activated each time: an alt that finishes loading can take the front in between.
MoveCursorFromCenter(x, y, referenceWidth := 2560, referenceHeight := 1440) {
    global timeBetweenKeys, mainDD2Window
    Sleep timeBetweenKeys*3
    ActivateWindow(mainDD2Window)
    CenterCursorOnScreen()
    Sleep timeBetweenKeys
    MooveCursorActiveWindow(x - referenceWidth // 2, referenceHeight // 2 - y, 0, referenceWidth, referenceHeight, true)
    Sleep timeBetweenKeys
    Click "Left"
}
