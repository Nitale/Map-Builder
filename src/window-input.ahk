; Keyboard and mouse input sent to a DD2 window without activating it.

; Signature: HoldKey(hwnd, key, durationMs) -> void
; Holds a key in a window, even in the background. Used to move the heroes.
; DD2 ignores a held key unless Windows also reports it as down, which ControlSend does not do.
; So this joins the window's keyboard state and keeps the key marked as down.
; This does not move the heroes of Sandboxie alts: call TakeFocus first for those.
HoldKey(hwnd, key, durationMs) {
    if (WinActive("ahk_id " hwnd)) {
        Send "{" key " down}"
        Sleep durationMs
        Send "{" key " up}"
        return
    }

    vk := GetKeyVK(key), scanCode := GetKeySC(key)
    target := "ahk_id " hwnd
    scriptThread := DllCall("GetCurrentThreadId", "UInt")
    windowThread := DllCall("GetWindowThreadProcessId", "Ptr", hwnd, "Ptr", 0, "UInt")
    if (!DllCall("AttachThreadInput", "UInt", scriptThread, "UInt", windowThread, "Int", true))
        throw Error("Could not send keys to the DD2 window")

    try {
        endTime := A_TickCount + durationMs
        SetKeyState(vk, true)
        PostMessage 0x0100, vk, 1 | (scanCode << 16), , target ; WM_KEYDOWN
        while (A_TickCount < endTime) {
            Sleep Min(20, Max(1, endTime - A_TickCount))
            SetKeyState(vk, true)
        }
    } finally {
        SetKeyState(vk, false)
        try PostMessage 0x0101, vk, 1 | (scanCode << 16) | 0xC0000000, , target ; WM_KEYUP
        DllCall("AttachThreadInput", "UInt", scriptThread, "UInt", windowThread, "Int", false)
    }
}

; Signature: SetKeyState(vk, isDown) -> void
; Marks a key as down or up in the keyboard state shared with the attached window.
SetKeyState(vk, isDown) {
    keys := Buffer(256, 0)
    DllCall("GetKeyboardState", "Ptr", keys)
    NumPut("UChar", isDown ? 0x80 : 0, keys, vk)
    DllCall("SetKeyboardState", "Ptr", keys)
}

; Signature: ClickWindow(hwnd, x := 0, y := 0) -> void
; Left-clicks in a window without moving the real cursor. x and y are relative to its client area.
; NA is required: without it, the click brings DD2 to the front.
ClickWindow(hwnd, x := 0, y := 0) {
    if (x || y)
        PostMessage 0x0200, 0, (y << 16) | (x & 0xFFFF), , "ahk_id " hwnd ; WM_MOUSEMOVE
    ControlClick "x" x " y" y, "ahk_id " hwnd, , "Left", 1, "Pos NA"
}

; Signature: ActivateWindow(hwnd, attempts := 5) -> void
; Brings a window to the front and checks that it worked, because Windows can refuse or another
; window can take the focus back. Throws when it still is not in front after every attempt.
ActivateWindow(hwnd, attempts := 5) {
    Loop attempts {
        WinActivate "ahk_id " hwnd
        if (WinWaitActive("ahk_id " hwnd, , 1))
            return
    }
    throw Error("could not bring the DD2 window to the front")
}

; Signature: TakeFocus(hwnd, keepPreviousOnTop := false) -> Object|false
; Parameters:
;   keepPreviousOnTop - true to keep displaying the window in use above the activated one
; Activates a window for the actions that need the real mouse. Aiming and rotating a tower do:
; DD2 ignores mouse movement while it is in the background.
; Returns what GiveFocusBack needs, or false when the window could not be activated.
TakeFocus(hwnd, keepPreviousOnTop := false) {
    CoordMode "Mouse", "Screen"
    MouseGetPos &cursorX, &cursorY
    previous := {Hwnd: WinExist("A"), Target: hwnd, X: cursorX, Y: cursorY, MadeOnTop: false}
    if (keepPreviousOnTop && previous.Hwnd && previous.Hwnd != hwnd) {
        ; 0x8 = WS_EX_TOPMOST. Fails on windows run as administrator: they just go behind.
        try {
            if (!(WinGetExStyle("ahk_id " previous.Hwnd) & 0x8)) {
                WinSetAlwaysOnTop true, "ahk_id " previous.Hwnd
                previous.MadeOnTop := true
            }
        }
    }

    ; The cursor may be on another screen: start from the center of the target window.
    if (previous.Hwnd != hwnd) {
        WinGetClientPos &clientX, &clientY, &clientW, &clientH, "ahk_id " hwnd
        DllCall("SetCursorPos", "Int", clientX + clientW // 2, "Int", clientY + clientH // 2)
    }
    WinActivate "ahk_id " hwnd
    if (WinWaitActive("ahk_id " hwnd, , 2))
        return previous
    GiveFocusBack(previous)
    return false
}

; Signature: GiveFocusBack(previous) -> void
; Returns to the window and cursor position in use before TakeFocus.
GiveFocusBack(previous) {
    if (!previous.Hwnd || previous.Hwnd = previous.Target || !WinExist("ahk_id " previous.Hwnd))
        return
    WinActivate "ahk_id " previous.Hwnd
    if (WinWaitActive("ahk_id " previous.Hwnd, , 1))
        MouseMove previous.X, previous.Y
    if (previous.MadeOnTop)
        try WinSetAlwaysOnTop false, "ahk_id " previous.Hwnd
}
