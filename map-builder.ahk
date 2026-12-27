#Requires AutoHotkey v2.0

PlaceMultiEACOnCarnival(skipInitialSleep := false) {
    global mapBuilderRunning, isActiveMapBuilder, mainDD2Window, altsDD2Windows
    global timeBetweenKeys, upgradeKey, giveManaKey, respawnKey, lavamancersOnAlts, loadingMapWaitTimer
    InitializeDD2Windows()
    mapBuilderRunning := true
    if (isActiveMapBuilder) {
        SetTimer(CheckReplayButton, 0)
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
    Sleep timeBetweenKeys
    ; Move main account merc to build towers
    Send "{s down}"
    Sleep 2000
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
    Sleep 1200
    Send "{q up}"

    ; Place 1 nether anti roller and 4 EACS in a row
    Sleep timeBetweenKeys
    ControlSend "{7}", , "ahk_id " mainDD2Window
    Sleep timeBetweenKeys
    Click "Left"
    Loop 5 {
        Sleep timeBetweenKeys
        Click "Left"
        Sleep timeBetweenKeys
        ControlSend "{" upgradeKey "}", , "ahk_id " mainDD2Window
        loop 2 {
            Sleep 400
            Click "Left"
        }
        Sleep timeBetweenKeys
        ControlSend "{8}", , "ahk_id " mainDD2Window
        Sleep timeBetweenKeys
        Send "{d down}"
        Sleep 200
        Send "{d up}"
    }

    ; Hunter Wolf Pylon
    Sleep timeBetweenKeys
    Send "{s down}"
    Sleep 325
    Send "{s up}"

    Sleep timeBetweenKeys
    Send "{q down}"
    Sleep 450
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
    Sleep 150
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

    Sleep timeBetweenKeys
    Send "{q down}"
    Sleep 300
    Send "{q up}"

    ; Move alt account lavamancers near to towers and use 4 to be safe and apply buff shards to towers
    if (lavamancersOnAlts && altsDD2Windows.Length) {
        for hwnd in altsDD2Windows {
            WinActivate "ahk_id " hwnd
            Sleep timeBetweenKeys
            Send "{s down}"
            Sleep 2000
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
            ControlSend "{4}", , "ahk_id " hwnd
        }
    }
    
    Sleep timeBetweenKeys
    WinActivate "ahk_id " mainDD2Window

    mapBuilderRunning := false
    ResumeMapBuilderTimers()
}
