; Image search inside a window's own picture, so it works while another window covers it.
; The window must not be minimized.

; Signature: SearchWindowImage(hwnd, imagePath, area, marginX, marginY, variation := 90) -> Array|false
; Parameters:
;   area             - {Left, Top, Width, Height} expected position, relative to the client area
;   marginX, marginY - how far around that position to search
;   variation        - allowed difference per color channel (0-255), as in ImageSearch
; Returns: [left, top] relative to the client area, or false when the image is not there.
SearchWindowImage(hwnd, imagePath, area, marginX, marginY, variation := 90) {
    WinGetClientPos , , &clientW, &clientH, "ahk_id " hwnd
    left := Max(0, area.Left - Integer(marginX)), top := Max(0, area.Top - Integer(marginY))
    right := Min(clientW, area.Left + area.Width + Integer(marginX))
    bottom := Min(clientH, area.Top + area.Height + Integer(marginY))
    regionW := right - left, regionH := bottom - top
    if (regionW < area.Width || regionH < area.Height)
        return false

    image := LoadImagePixels(imagePath, area.Width, area.Height)
    region := image ? CaptureWindowPixels(hwnd, clientW, clientH, left, top, regionW, regionH) : false
    if (!region)
        return false

    ; The button is nearly always exactly where it was last time.
    offsetX := area.Left - left, offsetY := area.Top - top
    if (offsetX >= 0 && offsetY >= 0 && offsetX + area.Width <= regionW && offsetY + area.Height <= regionH
        && PixelsMatch(region, regionW, offsetX, offsetY, image, area.Width, area.Height, variation))
        return [area.Left, area.Top]

    Loop regionH - area.Height + 1 {
        offsetY := A_Index - 1
        Loop regionW - area.Width + 1
            if (PixelsMatch(region, regionW, A_Index - 1, offsetY, image, area.Width, area.Height, variation))
                return [left + A_Index - 1, top + offsetY]
    }
    return false
}

; Signature: PixelsMatch(region, regionW, offsetX, offsetY, image, imageW, imageH, variation) -> Boolean
; Compares a few spread-out pixels first to reject wrong positions quickly, then every pixel.
PixelsMatch(region, regionW, offsetX, offsetY, image, imageW, imageH, variation) {
    for step in [7, 1] {
        y := 0
        while (y < imageH) {
            imageRow := y * imageW * 4
            regionRow := ((y + offsetY) * regionW + offsetX) * 4
            x := 0
            while (x < imageW) {
                a := NumGet(image, imageRow + x * 4, "UInt"), b := NumGet(region, regionRow + x * 4, "UInt")
                if (Abs((a & 0xFF) - (b & 0xFF)) > variation
                    || Abs((a >> 8 & 0xFF) - (b >> 8 & 0xFF)) > variation
                    || Abs((a >> 16 & 0xFF) - (b >> 16 & 0xFF)) > variation)
                    return false
                x += step
            }
            y += step
        }
    }
    return true
}

; Signature: CaptureWindowPixels(hwnd, clientW, clientH, left, top, width, height) -> Buffer|false
; Returns one area of the window's client picture as 32-bit pixels, top row first.
CaptureWindowPixels(hwnd, clientW, clientH, left, top, width, height) {
    if (WinGetMinMax("ahk_id " hwnd) = -1)
        return false

    hdc := DllCall("CreateCompatibleDC", "Ptr", 0, "Ptr")
    header := BitmapHeader(clientW, clientH)
    bitmap := DllCall("CreateDIBSection", "Ptr", hdc, "Ptr", header, "UInt", 0, "Ptr*", &bits := 0, "Ptr", 0, "UInt", 0, "Ptr")
    if (!bitmap) {
        DllCall("DeleteDC", "Ptr", hdc)
        return false
    }
    previous := DllCall("SelectObject", "Ptr", hdc, "Ptr", bitmap, "Ptr")
    ; 3 = PW_CLIENTONLY | PW_RENDERFULLCONTENT, the second is needed for DirectX windows.
    pixels := false
    if (DllCall("PrintWindow", "Ptr", hwnd, "Ptr", hdc, "UInt", 3)) {
        DllCall("GdiFlush")
        pixels := Buffer(width * height * 4)
        Loop height
            DllCall("RtlMoveMemory", "Ptr", pixels.Ptr + (A_Index - 1) * width * 4
                , "Ptr", bits + ((top + A_Index - 1) * clientW + left) * 4, "UPtr", width * 4)
    }
    DllCall("SelectObject", "Ptr", hdc, "Ptr", previous)
    DllCall("DeleteObject", "Ptr", bitmap)
    DllCall("DeleteDC", "Ptr", hdc)
    return pixels
}

; Signature: LoadImagePixels(imagePath, width, height) -> Buffer|false
; Loads an image file at the given size as 32-bit pixels, top row first. Kept in memory until reload.
LoadImagePixels(imagePath, width, height) {
    static cache := Map()
    key := imagePath "|" width "|" height
    if (cache.Has(key))
        return cache[key]

    bitmap := LoadPicture(imagePath, "GDI+ w" width " h" height)
    if (!bitmap)
        return false
    pixels := Buffer(width * height * 4, 0)
    hdc := DllCall("CreateCompatibleDC", "Ptr", 0, "Ptr")
    rows := DllCall("GetDIBits", "Ptr", hdc, "Ptr", bitmap, "UInt", 0, "UInt", height
        , "Ptr", pixels, "Ptr", BitmapHeader(width, height), "UInt", 0)
    DllCall("DeleteDC", "Ptr", hdc)
    DllCall("DeleteObject", "Ptr", bitmap)
    if (rows != height)
        return false
    return cache[key] := pixels
}

; Signature: BitmapHeader(width, height) -> Buffer
; Describes a 32-bit bitmap whose first row is the top one.
BitmapHeader(width, height) {
    header := Buffer(40, 0)
    NumPut("UInt", 40, "Int", width, "Int", -height, "UShort", 1, "UShort", 32, header)
    return header
}
