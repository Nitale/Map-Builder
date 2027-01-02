#Requires AutoHotkey v2.0

; Main entry point and shared script state.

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
mapToBuild := "Wild Westival"
checkIfTownBeforeBuild := false
errorMode := "Reload"
steamInviteLink := ""
sandboxiePath := ""
steamPath := ""
directX := "DX9"
knownSandboxes := []

CoordMode "Pixel", "Screen"
CoordMode "Mouse", "Screen"

#Include src\tooltip.ahk
#Include src\settings.ahk
#Include src\dd2-windows.ahk
#Include src\mouse-control.ahk
#Include src\window-input.ahk
#Include src\window-capture.ahk
#Include Maps\wild-westival.ahk
#Include Maps\unholy-catacomb.ahk
#Include src\map-builder-control.ahk
#Include src\ui-detection.ahk
#Include src\match-create.ahk


F6::DetectUI("Replay", A_ScriptDir "\images\replay_button.png", true)
F7::DetectUI("Town", A_ScriptDir "\images\town_map.png", 0)
F8::DetectUI("To Tavern", A_ScriptDir "\images\to_tavern.png", true)
F9:: {
    global isActiveGoTavern, mainDD2Window
    if (isActiveGoTavern) {
        isActiveGoTavern := false
        SetUIDetectionTimer("To Tavern", A_ScriptDir "\images\to_tavern.png", 0)
        SetTimer(TavernInputTimer, 0)
        ShowTimedTooltip("Go Tavern OFF")
    } else {
        isActiveGoTavern := true
        ShowTimedTooltip("Go Tavern ON")
        DetectUI("To Tavern", A_ScriptDir "\images\to_tavern.png", true)
        SetUIDetectionTimer("To Tavern", A_ScriptDir "\images\to_tavern.png", 15000, true)
        ControlSend "g", , "ahk_id " mainDD2Window
        SetTimer(TavernInputTimer, 5000)
    }
}
F10::ToggleMapBuilder(true)
^F10::CreateSelectedMapLobby()
F12::Reload()
^j::AltsJoinMainAccount()
^k:: {
    InitializeDD2Windows()
    InviteAlts(altsDD2Windows)
}
Numpad1::ActivateDD2WindowByIndex(1)
Numpad2::ActivateDD2WindowByIndex(2)
Numpad3::ActivateDD2WindowByIndex(3)
Numpad4::ActivateDD2WindowByIndex(4)

LoadMapBuilderSettings()
ShowTimedTooltip("Map Builder Script Started !")
InitializeDD2Windows()
