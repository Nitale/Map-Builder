; Shared UI helpers.

; Signature: ShowTimedTooltip(text) -> void
; Parameters:
;   text - Text to display in a three-second tooltip
; Returns: nothing
; Cancels a prior hide timer, then schedules this tooltip to be cleared.
ShowTimedTooltip(text) {
    ToolTip(text)
    SetTimer(HideTimedTooltip, 0)
    SetTimer(HideTimedTooltip, -3000)
}

; Signature: HideTimedTooltip(*) -> void
; Parameters:
;   * - Timer callback arguments supplied by AutoHotkey
; Returns: nothing
; Timer callback that clears the current tooltip.
HideTimedTooltip(*) {
    ToolTip("")
}
