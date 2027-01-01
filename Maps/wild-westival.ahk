#Requires AutoHotkey v2.0

#Include ..\src\mouse-control.ahk

; Signature: PlaceMultiEACOnCarnival(skipInitialSleep := false) -> void
; Parameters:
;   skipInitialSleep - true to skip the post-load wait (used for immediate replay retries)
; Globals: mapBuilderRunning, isActiveMapBuilder, mainDD2Window, altsDD2Windows,
;          timeBetweenKeys, upgradeKey, giveManaKey, respawnKey,
;          lavamancersOnAlts, loadingMapWaitTimer
; Returns: nothing
; Builds the configured Carnival defense layout on the active main window and optional alt lavamancers mooving next to towers.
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
    if (!hwnd) {
        mapBuilderRunning := false
        ResumeMapBuilderTimers()
        ShowTimedTooltip("Dungeon Defenders 2 window not found")
        return
    }

    WinActivate "ahk_id " hwnd
    if (!WinWaitActive("ahk_id " hwnd, , 2)) {
        mapBuilderRunning := false
        ResumeMapBuilderTimers()
        ShowTimedTooltip("Could not activate Dungeon Defenders 2")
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

    WinActivate "ahk_id " mainDD2Window
    Sleep timeBetweenKeys*3
    ; Move main account merc to build towers
    Send "{s down}"
    Sleep 800
    Send "{s up}"

    Sleep timeBetweenKeys
    Send "{d down}"
    Sleep 1500
    Send "{d up}"

    Sleep timeBetweenKeys
    Send "{z down}"
    Sleep 3000
    Send "{z up}"

    Sleep timeBetweenKeys
    Send "{q down}"
    Sleep 1250
    Send "{q up}"

    ; Place 1 nether anti roller and 4 EACS in a row
    Sleep timeBetweenKeys
    ControlSend "{7}", , "ahk_id " mainDD2Window
    Sleep timeBetweenKeys
    MooveCursorActiveWindow(-30, 0)
    Sleep timeBetweenKeys
    Click "Left"
    Sleep timeBetweenKeys
    MooveCursorActiveWindow(60, 45, 2000)
    Sleep timeBetweenKeys
    Click "Left"
    Sleep timeBetweenKeys
    MooveCursorActiveWindow(-60, -45)
    Loop 4 {
        Sleep timeBetweenKeys
        ControlSend "{8}", , "ahk_id " mainDD2Window
        Sleep timeBetweenKeys
        Send "{d down}"
        Sleep 200
        Send "{d up}"

        Sleep timeBetweenKeys
        Click "Left"
        Sleep timeBetweenKeys
        ControlSend "{" upgradeKey "}", , "ahk_id " mainDD2Window
        loop 2 {
            Sleep 400
            Click "Left"
        }
    }

    ; Hunter Wolf Pylon
    Sleep timeBetweenKeys
    Send "{s down}"
    Sleep 350
    Send "{s up}"

    Sleep timeBetweenKeys
    Send "{d down}"
    Sleep 125
    Send "{d up}"

    Sleep timeBetweenKeys
    Send "{q down}"
    Sleep 325
    Send "{q up}"

    Sleep timeBetweenKeys
    ControlSend "{F3}", , "ahk_id " mainDD2Window

    Send "{q down}"
    Sleep 300
    Send "{q up}"

    Sleep timeBetweenKeys
    ControlSend "{8}", , "ahk_id " mainDD2Window

    Sleep timeBetweenKeys
    Click "Left"
    Sleep 500
    Click "Left"

    ; Monk Boost Aura
    Sleep timeBetweenKeys
    ControlSend "{F2}", , "ahk_id " mainDD2Window

    Send "{s down}"
    Sleep 200
    Send "{s up}"

    Sleep timeBetweenKeys
    ControlSend "{6}", , "ahk_id " mainDD2Window
    Sleep timeBetweenKeys
    Click "Left"

    ; Move main account lavamancer near to towers and use 4 to be safe and apply buff shards to towers
    Sleep timeBetweenKeys
    ControlSend "{F1}", , "ahk_id " mainDD2Window

    Sleep timeBetweenKeys
    Send "{z down}"
    Sleep 300
    Send "{z up}"

    Sleep 300
    ControlSend "{4}", , "ahk_id " mainDD2Window

    Sleep timeBetweenKeys*2
    Send "{q down}"
    Sleep 100
    Send "{q up}"

    ; Move alt account lavamancers near to towers and use 4 to be safe and apply buff shards to towers
    if (lavamancersOnAlts && altsDD2Windows.Length) {
        for hwnd in altsDD2Windows {
            WinActivate "ahk_id " hwnd
            Sleep timeBetweenKeys
            Send "{s down}"
            Sleep 800
            Send "{s up}"

            Sleep timeBetweenKeys
            Send "{d down}"
            Sleep 1500
            Send "{d up}"

            Sleep timeBetweenKeys
            Send "{z down}"
            Sleep 3000
            Send "{z up}"

            Sleep timeBetweenKeys*2
            ControlSend "{4}", , "ahk_id " hwnd

            Sleep timeBetweenKeys
            Send "{z down}"
            Sleep 200
            Send "{z up}"
        }
    }
    
    Sleep timeBetweenKeys
    WinActivate "ahk_id " mainDD2Window

    mapBuilderRunning := false
    ResumeMapBuilderTimers()
}

CreateMapWildWestival() {
    hwnd := mainDD2Window
    if (!hwnd) {
        mapBuilderRunning := false
        ResumeMapBuilderTimers()
        ShowTimedTooltip("Dungeon Defenders 2 window not found")
        return
    }

    WinActivate "ahk_id " hwnd
    
    Sleep loadingMapWaitTimer
    MoveCursorFromCenter(381, 1065)
    Sleep loadingMapWaitTimer

    ; Move hero to war table and activate it
    Send "{z down}"
    Sleep 2500
    Send "{z up}"

    Sleep timeBetweenKeys
    ControlSend "{e}", , "ahk_id " mainDD2Window

    MoveCursorFromCenter(1690, 1040)

    MoveCursorFromCenter(630, 952)

    MoveCursorFromCenter(2010, 726)

    Sleep timeBetweenKeys
    Loop 3 {
        Sleep timeBetweenKeys
        Click "Left"
    }

    MoveCursorFromCenter(2025, 780)

    MoveCursorFromCenter(270, 1282)

    MoveCursorFromCenter(1100, 1020)

    Sleep loadingMapWaitTimer
}
