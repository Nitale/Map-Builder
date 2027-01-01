; Map-builder settings and INI persistence.

; Signature: LoadMapBuilderSettings() -> void
; Parameters: none
; Globals: mapBuilderSettingsFile; timeBetweenKeys, upgradeKey, giveManaKey,
;          respawnKey, lavamancersOnAlts, loadingMapWaitTimer
; Returns: nothing
; Load the INI settings if they exist, otherwise create defaults and convert values
; writes the remaining values into script globals used by map-builder.ahk.
LoadMapBuilderSettings() {
    global mapBuilderSettingsFile, timeBetweenKeys, upgradeKey, giveManaKey, respawnKey, lavamancersOnAlts, loadingMapWaitTimer, mapToBuild, checkIfTownBeforeBuild, shutdownEnabled, steamInviteLink, sandboxiePath

    if (!FileExist(mapBuilderSettingsFile)) {
        IniWrite("1000", mapBuilderSettingsFile, "MapBuilder", "TimeBetweenKeys")
        IniWrite("t", mapBuilderSettingsFile, "MapBuilder", "UpgradeKey")
        IniWrite("m", mapBuilderSettingsFile, "MapBuilder", "GiveManaKey")
        IniWrite("l", mapBuilderSettingsFile, "MapBuilder", "RespawnKey")
        IniWrite("false", mapBuilderSettingsFile, "MapBuilder", "LavamancersOnAlts")
        IniWrite("45000", mapBuilderSettingsFile, "MapBuilder", "LoadingMapWaitTimer")
        IniWrite("Wild Westival", mapBuilderSettingsFile, "MapBuilder", "MapToBuild")
        IniWrite("false", mapBuilderSettingsFile, "MapBuilder", "CheckIfTownBeforeBuild")
        IniWrite("false", mapBuilderSettingsFile, "MapBuilder", "Shutdown")
        IniWrite("", mapBuilderSettingsFile, "MatchManagement", "SteamInvitelink")
        IniWrite("", mapBuilderSettingsFile, "MatchManagement", "SandboxiePath")
    }

    timeBetweenKeys := Integer(IniRead(mapBuilderSettingsFile, "MapBuilder", "TimeBetweenKeys", "1000"))
    upgradeKey := IniRead(mapBuilderSettingsFile, "MapBuilder", "UpgradeKey", "t")
    giveManaKey := IniRead(mapBuilderSettingsFile, "MapBuilder", "GiveManaKey", "m")
    respawnKey := IniRead(mapBuilderSettingsFile, "MapBuilder", "RespawnKey", "l")
    loadingMapWaitTimer := Integer(IniRead(mapBuilderSettingsFile, "MapBuilder", "LoadingMapWaitTimer", "45000"))
    lavamancersOnAltsValue := StrLower(IniRead(mapBuilderSettingsFile, "MapBuilder", "LavamancersOnAlts", "false"))
    lavamancersOnAlts := (lavamancersOnAltsValue = "true" || lavamancersOnAltsValue = "1")
    mapToBuild := Trim(IniRead(mapBuilderSettingsFile, "MapBuilder", "MapToBuild", "Wild Westival"))
    if (mapToBuild = "")
        mapToBuild := "Wild Westival"
    IniWrite(mapToBuild, mapBuilderSettingsFile, "MapBuilder", "MapToBuild")
    checkIfTownBeforeBuildValue := StrLower(IniRead(mapBuilderSettingsFile, "MapBuilder", "CheckIfTownBeforeBuild", "false"))
    checkIfTownBeforeBuild := (checkIfTownBeforeBuildValue = "true" || checkIfTownBeforeBuildValue = "1")
    shutdownValue := StrLower(IniRead(mapBuilderSettingsFile, "MapBuilder", "Shutdown", "false"))
    shutdownEnabled := (shutdownValue = "true" || shutdownValue = "1")
    steamInviteLink := Trim(IniRead(mapBuilderSettingsFile, "MatchManagement", "SteamInvitelink", ""))
    sandboxiePath := Trim(IniRead(mapBuilderSettingsFile, "MatchManagement", "SandboxiePath", ""))
    if (sandboxiePath = "")
        sandboxiePath := A_ProgramFiles "\Sandboxie-Plus\Start.exe"
}
