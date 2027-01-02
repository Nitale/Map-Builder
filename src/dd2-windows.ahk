; Dungeon Defenders 2 window discovery and activation.

; Signature: InitializeDD2Windows() -> void
; Discovers DD2 windows and rebuilds mainDD2Window, altsDD2Windows, and allDD2Windows.
InitializeDD2Windows() {
    global allDD2Windows, mainDD2Window, altsDD2Windows
    allDD2Windows := [], mainDD2Window := 0, altsDD2Windows := []
    windows := [], baseTitle := "Dungeon Defenders 2"

    try {
        hwnds := WinGetList("ahk_exe DunDefGame.exe")
        if (!hwnds.Length)
            hwnds := WinGetList("Dungeon Defenders 2")

        for hwnd in hwnds {
            try {
                title := WinGetTitle("ahk_id " hwnd)
                if (InStr(title, baseTitle)) {
                    steamNumber := 0
                    if (RegExMatch(title, "i)Steam_(\d+)", &m))
                        steamNumber := Integer(m[1])
                    windows.Push({Hwnd: hwnd, Pid: WinGetPID("ahk_id " hwnd), Title: title, SteamNumber: steamNumber})
                }
            } catch {
            }
        }
    } catch {
        return
    }

    SortWindowRecords(windows)

    ; A plain or DX main title identifies the main account; Steam titles are alts.
    for window in windows {
        trimmedTitle := Trim(window.Title)
        suffix := Trim(SubStr(trimmedTitle, StrLen(baseTitle) + 1))
        if (!window.SteamNumber && SubStr(trimmedTitle, 1, StrLen(baseTitle)) = baseTitle
            && (suffix = "" || RegExMatch(suffix, "i)^\[DX.*\]$"))) {
            if (!mainDD2Window)
                mainDD2Window := window.Hwnd
        }
    }
    if (!mainDD2Window && windows.Length)
        mainDD2Window := windows[1].Hwnd

    for window in windows
        if (window.Hwnd != mainDD2Window)
            altsDD2Windows.Push(window.Hwnd)

    if (HasSteamWindow(windows, mainDD2Window))
        SortAltWindows(windows, altsDD2Windows)

    for window in windows
        RememberSandbox(GetSandboxName(window.Hwnd))

    if (mainDD2Window)
        allDD2Windows.Push(mainDD2Window)
    for hwnd in altsDD2Windows
        if (hwnd != mainDD2Window)
            allDD2Windows.Push(hwnd)
}

; Signature: GetSandboxName(hwnd) -> String
; Returns the Sandboxie box of a window, or "" when it is not sandboxed.
; Sandboxed windows have a class such as Sandbox:Steam_1:LaunchUnrealUWindowsClient.
GetSandboxName(hwnd) {
    try
        if (RegExMatch(WinGetClass("ahk_id " hwnd), "^Sandbox:([^:]+):", &box))
            return box[1]
    return ""
}

; Signature: RememberSandbox(box) -> void
; Keeps the boxes from the AltSandboxes setting and every box seen since startup, so an alt
; can be launched even when it is closed or has crashed.
RememberSandbox(box) {
    global knownSandboxes
    if (box = "")
        return
    for knownBox in knownSandboxes
        if (knownBox = box)
            return
    knownSandboxes.Push(box)
}

; Signature: SortWindowRecords(windows) -> void
; Sorts window records in ascending PID order in place.
SortWindowRecords(windows) {
    Loop windows.Length - 1 {
        swapped := false
        Loop windows.Length - A_Index {
            j := A_Index
            if (windows[j].Pid > windows[j + 1].Pid) {
                temp := windows[j], windows[j] := windows[j + 1], windows[j + 1] := temp
                swapped := true
            }
        }
        if (!swapped)
            break
    }
}

; Signature: HasSteamWindow(windows, mainHwnd) -> Boolean
; Returns true when at least one non-main window has a Steam_<number> title.
HasSteamWindow(windows, mainHwnd) {
    for window in windows
        if (window.Hwnd != mainHwnd && window.SteamNumber)
            return true
    return false
}

; Signature: SortAltWindows(windows, hwndList) -> void
; Orders Steam alts by number, using PID for ties; unnumbered windows sort last.
SortAltWindows(windows, hwndList) {
    lookup := Map()
    for window in windows
        lookup[window.Hwnd] := window

    Loop hwndList.Length - 1 {
        swapped := false
        Loop hwndList.Length - A_Index {
            j := A_Index
            left := lookup[hwndList[j]], right := lookup[hwndList[j + 1]]
            leftKey := left.SteamNumber || 2147483647
            rightKey := right.SteamNumber || 2147483647
            if (leftKey > rightKey || (leftKey = rightKey && left.Pid > right.Pid)) {
                temp := hwndList[j], hwndList[j] := hwndList[j + 1], hwndList[j + 1] := temp
                swapped := true
            }
        }
        if (!swapped)
            break
    }
}

; Signature: ActivateDD2WindowByIndex(index) -> void
; Activates the 1-based ordered window discovered at script startup.
ActivateDD2WindowByIndex(index) {
    global allDD2Windows
    if (!allDD2Windows.Length || index > allDD2Windows.Length) {
        ShowTimedTooltip("DD2 window " index " not found (" allDD2Windows.Length " found)")
        return
    }
    try
        WinActivate "ahk_id " allDD2Windows[index]
    catch
        ShowTimedTooltip("DD2 window " index " no longer exists")
}
