#Requires AutoHotkey v2.0

; Signature: InviteAlts(altsDD2Windows) -> void
; Parameters:
;   altsDD2Windows - Array of alt account window handles
; Globals: mainDD2Window, allDD2Windows
; Returns: nothing
; Invites every alt account from the main window. Opens the in-game menu, then accepts on every window.
InviteAlts(altsDD2Windows) {
    global mainDD2Window, allDD2Windows
    if (!altsDD2Windows.Length) {
        ShowTimedTooltip("No alt accounts to invite")
        return
    }
    if (!mainDD2Window) {
        ShowTimedTooltip("Dungeon Defenders 2 window not found")
        return
    }

    mainWindow := "ahk_id " mainDD2Window
    SetKeyDelay 50
    ControlSend "{Escape}", , mainWindow
    Sleep 500
    ; Keep the cursor off the menu so it does not change the selected entry.
    WinGetClientPos &clientX, &clientY, &clientW, , mainWindow
    MouseMove clientX + clientW // 2, clientY

    Loop altsDD2Windows.Length {
        ControlSend "{Right}", , mainWindow
        ; Move up to this alt's row: 0 times for the first, 1 for the second, etc.
        Loop A_Index - 1
            ControlSend "{Up}", , mainWindow
        ControlSend "{Enter}", , mainWindow
        Sleep 100
        ControlSend "{Left}", , mainWindow
        ControlSend "{Down}", , mainWindow
        ControlSend "{Down}", , mainWindow
        ControlSend "{Enter}", , mainWindow
        Sleep 100
        ControlSend "{Escape}", , mainWindow
    }

    ControlSend "{Escape}", , mainWindow
    Sleep 2000
    ; Accept the invites.
    for hwnd in allDD2Windows
        ControlSend "y", , "ahk_id " hwnd
}

; Signature: AltsJoinMainAccount() -> void
; Parameters: none
; Globals: altsDD2Windows, steamInviteLink, sandboxiePath
; Returns: nothing
; Opens the main account's Steam invite link in the Sandboxie box of every running alt.
AltsJoinMainAccount() {
    global altsDD2Windows, steamInviteLink, sandboxiePath
    steamProblem := GetMainSteamProblem()
    if (steamProblem != "") {
        ; The saved status can lag behind Steam, so let the user continue anyway.
        ; The box closes after 30 seconds so it cannot block an automatic lobby creation.
        answer := MsgBox(steamProblem "`n`nSet your main account to Online in Steam (Friends list).`nSend the invite link anyway?"
            , "Main account not online", "YesNo Icon! Default2 0x1000 T30")
        if (answer != "Yes")
            return
    }

    InitializeDD2Windows()
    if (!altsDD2Windows.Length) {
        ShowTimedTooltip("No alt accounts to join the main account")
        return
    }
    if (steamInviteLink = "") {
        ShowTimedTooltip("SteamInvitelink is missing in map-builder.ini")
        return
    }

    joined := 0
    for hwnd in altsDD2Windows {
        box := GetSandboxName(hwnd)
        if (box = "")
            continue
        try {
            Run '"' sandboxiePath '" /box:' box ' "' steamInviteLink '"'
            joined++
        } catch {
            ShowTimedTooltip("Could not run Sandboxie: " sandboxiePath)
            return
        }
    }
    ShowTimedTooltip(joined ? "Invite link sent to " joined " alt(s)" : "No Sandboxie alt found")
}

; Signature: GetMainSteamProblem() -> String
; Returns: why the main (non-sandboxed) Steam account is not online, or "" when no problem is found
; Reads the state Steam saves locally: signed-in user, offline mode and friends status.
GetMainSteamProblem() {
    steamKey := "HKCU\Software\Valve\Steam"
    accountId := RegRead(steamKey "\ActiveProcess", "ActiveUser", 0)
    if (!accountId || !ProcessExist(RegRead(steamKey "\ActiveProcess", "pid", 0)))
        return "Your main account is not signed in to Steam."

    steamDir := RegRead(steamKey, "SteamPath", "")
    try {
        steamId := 76561197960265728 + accountId
        logins := FileRead(steamDir "/config/loginusers.vdf", "UTF-8")
        if (RegExMatch(logins, '"' steamId '"\s*\{[^}]*"WantsOfflineMode"\s*"1"'))
            return "Steam is in offline mode."
    }
    try {
        config := FileRead(steamDir "/userdata/" accountId "/config/localconfig.vdf", "UTF-8")
        ; Steam friends status: 0 = Offline, 7 = Invisible.
        if (RegExMatch(config, '"FriendStoreLocalPrefs_' accountId '"[^\n]*?ePersonaState\\*":(\d+)', &status)) {
            if (status[1] = 0)
                return "Your main account appears Offline in Steam."
            if (status[1] = 7)
                return "Your main account is Invisible in Steam."
        }
    }
    return ""
}

; Signature: CreateSelectedMapLobby() -> Boolean
; Parameters: none
; Globals: mapBuilderFunctions, mapToBuild, mapBuilderRunning, altsDD2Windows,
;          isActiveMapBuilder, activeMapBuilderAction, loadingMapWaitTimer, allDD2Windows, timeBetweenKeys
; Returns: true when the lobby function ran; false otherwise
; Restarts DD2 on every account, runs the CreateLobby function registered for the map selected
; in mapToBuild, brings the alts in, then starts the map builder.
CreateSelectedMapLobby() {
    global mapBuilderFunctions, mapToBuild, mapBuilderRunning, altsDD2Windows
    global isActiveMapBuilder, activeMapBuilderAction, loadingMapWaitTimer, allDD2Windows, timeBetweenKeys
    if (mapBuilderRunning) {
        ShowTimedTooltip("A build is running, lobby not created")
        return false
    }
    if (!mapBuilderFunctions.Has(mapToBuild)) {
        ShowTimedTooltip("Unknown map: " mapToBuild)
        return false
    }
    if (!mapBuilderFunctions[mapToBuild].HasOwnProp("CreateLobby")) {
        ShowTimedTooltip("No lobby creation for " mapToBuild)
        return false
    }

    createLobby := mapBuilderFunctions[mapToBuild].CreateLobby
    ; Turn the map builder off so its timers send nothing, and so it is toggled on at the end.
    wasActive := isActiveMapBuilder
    if (wasActive)
        ToggleMapBuilder()
    mapBuilderRunning := true
    try {
        RestartAllDD2()
        ShowTimedTooltip("DD2 restarted, waiting for the menu")
        Sleep 5000
        for hwnd in allDD2Windows {
            try ControlSend "{Escape}", , "ahk_id " hwnd
            Sleep timeBetweenKeys*2
        }
        Sleep Round(loadingMapWaitTimer * 2 / 3)
        createLobby()
        Sleep loadingMapWaitTimer
        AltsJoinMainAccount()
        Sleep Round(loadingMapWaitTimer * 2 / 3)
        InviteAlts(altsDD2Windows)
        Sleep 2000
    } catch as err {
        mapBuilderRunning := false
        LogEvent("Lobby not created: " err.Message)
        ShowTimedTooltip("Could not create lobby for " mapToBuild ": " err.Message)
        if (wasActive) {
            ; Restore the timers so the lobby is tried again after the inactivity delay.
            isActiveMapBuilder := true
            activeMapBuilderAction := mapToBuild
            ResumeMapBuilderTimers()
            ResetReplayInactivityTimer()
        }
        return false
    }
    mapBuilderRunning := false
    ToggleMapBuilder(true)
    return true
}

; Signature: RestartAllDD2() -> void
; Globals: knownSandboxes
; Closes DD2 everywhere, then relaunches the main account followed by every known sandbox.
; Throws when DD2 cannot be closed or the main window does not come back.
RestartAllDD2() {
    global knownSandboxes
    InitializeDD2Windows() ; Records the sandboxes currently running.
    CloseAllDD2()
    Sleep 10000 ; Steam ignores a launch until it has noticed that the game stopped.

    Run GetDD2LaunchCommand()
    if (!WaitForDD2(IsMainDD2Ready))
        throw Error("main DD2 window did not open")

    for box in knownSandboxes
        Run GetDD2LaunchCommand(box)
    if (!WaitForDD2(AreAltsDD2Ready))
        LogEvent("Some alts did not restart")
}

; Signature: CloseAllDD2() -> void
; Steam has no documented command to stop one game, so the DD2 processes are closed directly.
; This covers the main account and the sandboxed ones. Throws when one is still running.
CloseAllDD2() {
    gameExe := "DunDefGame.exe"
    for hwnd in WinGetList("ahk_exe " gameExe)
        try WinClose "ahk_id " hwnd
    Loop 15 {
        if (!ProcessExist(gameExe))
            return
        Sleep 1000
    }
    ; Force the ones that did not close by themselves.
    Loop 10 {
        pid := ProcessExist(gameExe)
        if (!pid)
            return
        ProcessClose pid
        ProcessWaitClose pid, 5
    }
    if (ProcessExist(gameExe))
        throw Error("DD2 could not be closed")
}

; Signature: GetDD2LaunchCommand(box := "") -> String
; Globals: steamPath, sandboxiePath, directX
; Returns the Steam command that starts DD2, run inside a Sandboxie box when one is given.
GetDD2LaunchCommand(box := "") {
    global steamPath, sandboxiePath, directX
    command := '"' steamPath '\Steam.exe" -applaunch 236110'
    if (directX = "DX11")
        command .= ' -launchopts "-d3d11"'
    return box = "" ? command : '"' sandboxiePath '" /box:' box " " command
}

; Signature: WaitForDD2(isReady, timeoutMs := 180000) -> Boolean
; Refreshes the DD2 window list until isReady returns true or the timeout is reached.
WaitForDD2(isReady, timeoutMs := 180000) {
    startTime := A_TickCount
    while (A_TickCount - startTime < timeoutMs) {
        InitializeDD2Windows()
        if (isReady())
            return true
        Sleep 2000
    }
    return false
}

IsMainDD2Ready() {
    global mainDD2Window
    return mainDD2Window && GetSandboxName(mainDD2Window) = ""
}

AreAltsDD2Ready() {
    global altsDD2Windows, knownSandboxes
    return altsDD2Windows.Length >= knownSandboxes.Length
}
