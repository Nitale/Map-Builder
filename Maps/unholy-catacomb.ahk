#Requires AutoHotkey v2.0

#Requires AutoHotkey v2.0

; Signature: BuildUnholyCatacomb(skipInitialSleep := false) -> void
; Parameters:
;   skipInitialSleep - true to skip the post-load wait (used for immediate replay retries)
; Globals: mapBuilderRunning, isActiveMapBuilder, mainDD2Window, altsDD2Windows,
;          timeBetweenKeys, upgradeKey, giveManaKey, respawnKey,
;          lavamancersOnAlts, loadingMapWaitTimer
; Returns: nothing
; Builds the configured Carnival defense layout on the active main window and optional alt lavamancers mooving next to towers.
; The sequence includes map loading, account setup, tower placement/upgrades
BuildUnholyCatacomb(skipInitialSleep := false) {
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

    ; TODO: Implement the tower placement and upgrade sequence for Unholy Catacomb here.

    ; Move alt account lavamancers near to towers and use 4 to be safe and apply buff shards to towers
    ; if (lavamancersOnAlts && altsDD2Windows.Length) {
    ;     for hwnd in altsDD2Windows {
    ;         Sleep timeBetweenKeys
    ;         HoldKey(hwnd, "s", 800)

    ;         Sleep timeBetweenKeys
    ;         HoldKey(hwnd, "d", 1500)

    ;         Sleep timeBetweenKeys
    ;         HoldKey(hwnd, "z", 3000)

    ;         Sleep timeBetweenKeys*2
    ;         ControlSend "{4}", , "ahk_id " hwnd

    ;         Sleep timeBetweenKeys
    ;         HoldKey(hwnd, "z", 200)
    ;     }
    ; }

    mapBuilderRunning := false
    ResumeMapBuilderTimers()
}
