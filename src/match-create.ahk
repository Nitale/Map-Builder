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
        answer := MsgBox(steamProblem "`n`nSet your main account to Online in Steam (Friends list).`nSend the invite link anyway?"
            , "Main account not online", "YesNo Icon! Default2 0x1000")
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
        ; Sandboxed windows have a class such as Sandbox:Steam_1:LaunchUnrealUWindowsClient.
        if (!RegExMatch(WinGetClass("ahk_id " hwnd), "^Sandbox:([^:]+):", &box))
            continue
        try {
            Run '"' sandboxiePath '" /box:' box[1] ' "' steamInviteLink '"'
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
