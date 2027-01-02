#Requires AutoHotkey v2.0

#Include ..\src\mouse-control.ahk

; Signature: PlaceMultiEACOnCarnival(skipInitialSleep := false) -> void
; Parameters:
;   skipInitialSleep - true to skip the post-load wait (used for immediate replay retries)
; Globals: mapBuilderRunning, isActiveMapBuilder, mainDD2Window, altsDD2Windows,
;          timeBetweenKeys, upgradeKey, giveManaKey, respawnKey,
;          lavamancersOnAlts, loadingMapWaitTimer
; Returns: nothing
; Builds the configured Carnival defense layout on the main window, in the background, and optional alt lavamancers mooving next to towers.
; The sequence includes map loading, account setup, tower placement/upgrades
PlaceMultiEACOnCarnival(skipInitialSleep := false) {
    global mapBuilderRunning, isActiveMapBuilder, mainDD2Window, altsDD2Windows
    global timeBetweenKeys, upgradeKey, giveManaKey, respawnKey, lavamancersOnAlts, loadingMapWaitTimer

    mapBuilderRunning := true
    if (isActiveMapBuilder) {
        SetUIDetectionTimer("Replay", A_ScriptDir "\images\replay_button.png", 0)
        SetTimer(PressGAllDD2Windows, 0)
    }

    hwnd := mainDD2Window
    if (!hwnd || !WinExist("ahk_id " hwnd)) {
        mapBuilderRunning := false
        ResumeMapBuilderTimers()
        ShowTimedTooltip("Dungeon Defenders 2 window not found")
        return
    }

    if (!skipInitialSleep) {
        Sleep loadingMapWaitTimer
    }

    if (checkIfTownBeforeBuild
        && DetectUI("Town", A_ScriptDir "\images\town_map.png", 0)) {
        StopWithReason("Town detected")
        return false
    }

    PressGAllDD2Windows(true)
    Sleep timeBetweenKeys

    ; Makes alts give mana to main account
    ControlSend "{F4}", , "ahk_id " mainDD2Window
    if (altsDD2Windows.Length) {
        for hwnd in altsDD2Windows {
            ControlSend giveManaKey, , "ahk_id " hwnd
            ControlSend respawnKey, , "ahk_id " hwnd
        }
    }

    Sleep timeBetweenKeys*3
    ; Move main account merc to build towers
    HoldKey(mainDD2Window, "s", 500)

    Sleep timeBetweenKeys
    HoldKey(mainDD2Window, "d", 1200)

    Sleep timeBetweenKeys
    HoldKey(mainDD2Window, "z", 2700)

    Sleep timeBetweenKeys
    HoldKey(mainDD2Window, "q", 1250)

    ; Place 1 nether anti roller and 4 EACS in a row
    Sleep timeBetweenKeys
    ControlSend "{7}", , "ahk_id " mainDD2Window
    Sleep timeBetweenKeys
    ; Aiming and rotating need the real mouse, so DD2 takes the focus here only (about 5 seconds).
    ; The window in use stays displayed on top.
    previousFocus := TakeFocus(mainDD2Window, true)
    if (!previousFocus) {
        mapBuilderRunning := false
        ResumeMapBuilderTimers()
        ShowTimedTooltip("Could not activate Dungeon Defenders 2")
        return
    }
    Sleep 200
    MooveCursorActiveWindow(-30, 0)
    Sleep timeBetweenKeys
    ClickWindow(mainDD2Window)
    Sleep timeBetweenKeys
    MooveCursorActiveWindow(60, 45, timeBetweenKeys)
    Sleep timeBetweenKeys
    ClickWindow(mainDD2Window)
    Sleep timeBetweenKeys
    MooveCursorActiveWindow(-60, -45)
    Sleep 100
    GiveFocusBack(previousFocus)
    Loop 4 {
        Sleep timeBetweenKeys
        ControlSend "{8}", , "ahk_id " mainDD2Window
        Sleep timeBetweenKeys
        HoldKey(mainDD2Window, "d", 200)

        Sleep timeBetweenKeys
        ClickWindow(mainDD2Window)
        Sleep timeBetweenKeys
        ControlSend "{" upgradeKey "}", , "ahk_id " mainDD2Window
        loop 2 {
            Sleep 400
            ClickWindow(mainDD2Window)
        }
    }

    ; Hunter Wolf Pylon
    Sleep timeBetweenKeys
    HoldKey(mainDD2Window, "s", 350)

    Sleep timeBetweenKeys
    HoldKey(mainDD2Window, "d", 125)

    Sleep timeBetweenKeys
    HoldKey(mainDD2Window, "q", 325)

    Sleep timeBetweenKeys
    ControlSend "{F3}", , "ahk_id " mainDD2Window

    HoldKey(mainDD2Window, "q", 300)

    Sleep timeBetweenKeys
    ControlSend "{8}", , "ahk_id " mainDD2Window

    Sleep timeBetweenKeys
    ClickWindow(mainDD2Window)
    Sleep 500
    ClickWindow(mainDD2Window)

    ; Monk Boost Aura
    Sleep timeBetweenKeys
    ControlSend "{F2}", , "ahk_id " mainDD2Window

    HoldKey(mainDD2Window, "s", 200)

    Sleep timeBetweenKeys
    ControlSend "{6}", , "ahk_id " mainDD2Window
    Sleep timeBetweenKeys
    ClickWindow(mainDD2Window)

    ; Move main account lavamancer near to towers and use 4 to be safe and apply buff shards to towers
    Sleep timeBetweenKeys
    ControlSend "{F1}", , "ahk_id " mainDD2Window

    Sleep timeBetweenKeys
    HoldKey(mainDD2Window, "z", 300)

    Sleep 300
    ControlSend "{4}", , "ahk_id " mainDD2Window

    Sleep timeBetweenKeys*2
    HoldKey(mainDD2Window, "q", 100)

    ; Move alt account lavamancers near to towers and use 4 to be safe and apply buff shards to towers
    if (lavamancersOnAlts && altsDD2Windows.Length) {
        MoveAltLavamancers()
    }

    mapBuilderRunning := false
    ResumeMapBuilderTimers()
}

; Signature: MoveAltLavamancers() -> void
; Globals: altsDD2Windows, timeBetweenKeys
; Moves the alts one after the other. Sandboxie alts ignore held keys in the background, so each one
; takes the focus while it moves. The window in use stays displayed on top.
MoveAltLavamancers() {
    global altsDD2Windows, timeBetweenKeys
    for hwnd in altsDD2Windows {
        previousFocus := TakeFocus(hwnd, true)
        if (!previousFocus)
            continue
        Sleep 200
        HoldKey(hwnd, "s", 500)
        Sleep 150
        HoldKey(hwnd, "d", 1300)
        Sleep 150
        HoldKey(hwnd, "z", 2700)

        Sleep timeBetweenKeys
        ControlSend "{4}", , "ahk_id " hwnd
        Sleep timeBetweenKeys
        HoldKey(hwnd, "z", 200)
        GiveFocusBack(previousFocus)
    }
}

CreateMapWildWestival() {
    global mainDD2Window, mapBuilderRunning, timeBetweenKeys, loadingMapWaitTimer

    hwnd := mainDD2Window
    if (!hwnd) {
        mapBuilderRunning := false
        ResumeMapBuilderTimers()
        ShowTimedTooltip("Dungeon Defenders 2 window not found")
        return
    }

    ActivateWindow(hwnd)

    Sleep timeBetweenKeys*4
    MoveCursorFromCenter(381, 1065)
    Sleep loadingMapWaitTimer

    ; Move hero to war table and activate it
    HoldKey(mainDD2Window, "z", 2500)

    Sleep timeBetweenKeys
    ControlSend "{e}", , "ahk_id " mainDD2Window


    ; Select region Wild West
    MoveCursorFromCenter(1690, 1040)

    ; Select Map Wild Westival
    MoveCursorFromCenter(630, 952)

    ; Select C9
    MoveCursorFromCenter(2010, 726)

    Sleep timeBetweenKeys
    Loop 3 {
        Sleep timeBetweenKeys
        Click "Left"
    }

    ; Private lobby and validate
    MoveCursorFromCenter(2025, 780)

    MoveCursorFromCenter(270, 1282)

    MoveCursorFromCenter(1100, 1020)
}
