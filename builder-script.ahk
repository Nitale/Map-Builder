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

cacheFile := A_ScriptDir "\go_tavern_cache.ini"
cachedRelX := 0
cachedRelY := 0
cachedWinW := 0
cachedWinH := 0
cacheValid := false

replayDiscoveryFile := A_ScriptDir "\replay_discoveries.ini"

CoordMode "Pixel", "Screen"
CoordMode "Mouse", "Screen"

#Include src\tooltip.ahk
#Include src\settings.ahk
#Include src\dd2-windows.ahk
#Include Maps\wild-westival.ahk
#Include Maps\unholy-catacomb.ahk
#Include src\map-builder-control.ahk
#Include src\replay-detection.ahk
#Include src\go-tavern.ahk

F8::ToggleGoTavern()
F10::ToggleMapBuilder(true)
F12::Reload()
Numpad1::ActivateDD2WindowByIndex(1)
Numpad2::ActivateDD2WindowByIndex(2)
Numpad3::ActivateDD2WindowByIndex(3)
Numpad4::ActivateDD2WindowByIndex(4)

LoadMapBuilderSettings()
LoadCache()
ShowTimedTooltip("Map Builder Script Started !")
InitializeDD2Windows()