#Requires AutoHotkey v2.0
#SingleInstance Force

; ============================================================================
;  WinMouse Feasibility Spike  (Phase 0 -- hard gate, requirement PKG-01)
; ----------------------------------------------------------------------------
;  One run on the real locked-down Windows 10 Enterprise 2016 LTSB
;  (build 14393 / Win10 1607) target proves Success Criteria 1 AND 2 together:
;    SC-1  The unsigned portable exe LAUNCHED as a standard user.
;    SC-2  The chosen DPI-awareness path is identified AND a GetCursorPos /
;          MouseMove coordinate round-trip lands within <= 1px at 5 points.
;
;  This script is BUILT on a Windows build box (build.bat) and RUN on the
;  target by a human operator following docs/PHASE0-TEST-PROTOCOL.md. It
;  cannot be compiled or run on the Linux dev box (no AHK, no Wine) -- the
;  in-repo proof substitute is this source + build.bat + the operator
;  protocol, statically gated by scripts/check-spike.sh.
;
;  DPI awareness is declared by RUNTIME DllCall at the very top (before any
;  GUI/coordinate call), NOT by a static Ahk2Exe manifest directive, so the
;  probe-and-fallback below can actually execute. (CONTEXT.md decision; a
;  static manifest would set awareness before the script runs and defeat
;  the probe -- see Anti-Patterns in 00-RESEARCH.md.)
; ============================================================================

; --- Ahk2Exe version metadata (reduces "unknown publisher" anonymity that
;     worsens SmartScreen reputation -- does NOT substitute for code signing).
;     NOTE: deliberately NO dpiAware / manifest DPI directive here. --
;@Ahk2Exe-Set Description, WinMouse Feasibility Spike
;@Ahk2Exe-Set ProductName, WinMouse
;@Ahk2Exe-Set CompanyName, WinMouse
;@Ahk2Exe-Set Version, 0.0.1

; ============================================================================
;  STEP 1  --  DPI-awareness probe-and-fallback   (FIRST EXECUTABLE LINES)
; ----------------------------------------------------------------------------
;  Probe ALL THREE relevant DPI APIs by export presence, in the documented
;  fallback order, then PROVE the round-trip under SetProcessDPIAware (the
;  path guaranteed present on build 14393 -- yields real physical pixels,
;  best for QA coordinate determinism). Never call a DPI setter without
;  probing its export first: calling the 1703-only API blind on 14393 throws
;  "the specified function could not be found inside the DLL".
;
;  Fallback order (CONTEXT.md decision, RESEARCH.md HIGH-confidence):
;    1. SetProcessDpiAwarenessContext  user32.dll  Win10 1703+  PROBE ONLY
;       (expected ABSENT on build 14393 -- probe anyway and report it)
;    2. SetProcessDpiAwareness         shcore.dll  Win8.1+      PROBE ONLY
;       (present on 14393 -- report availability)
;    3. SetProcessDPIAware             user32.dll  Vista+       PROVEN PATH
;       (call this; prove the round-trip under it)
; ============================================================================

global DpiPathUsed := "none"

; Does a named export exist in a (possibly not-yet-loaded) module?
; Preferred over a blind DllCall + try/catch (no thread-abort risk).
HasExport(dll, func) {
    hMod := DllCall("GetModuleHandle", "Str", dll, "Ptr")
    if !hMod
        hMod := DllCall("LoadLibrary", "Str", dll, "Ptr")
    if !hMod
        return 0
    return DllCall("GetProcAddress", "Ptr", hMod, "AStr", func, "Ptr") ? 1 : 0
}

; Probe the 3 APIs in fallback order, apply the proven path, report all 3.
; Returns a Map of which APIs were available (for the result MsgBox).
ApplyBestDpiAwareness() {
    global DpiPathUsed

    ; 1) SetProcessDpiAwarenessContext -- user32, Win10 1703+.
    ;    Expected ABSENT on build 14393; probe anyway so the report shows it.
    ctxAvail := HasExport("user32.dll", "SetProcessDpiAwarenessContext")

    ; 2) SetProcessDpiAwareness -- shcore, Win8.1+.
    ;    Present on 14393; recorded for the FINDINGS doc (not the proven path).
    shcoreAvail := HasExport("shcore.dll", "SetProcessDpiAwareness")

    ; 3) SetProcessDPIAware -- user32, Vista+.
    ;    Guaranteed on 14393. THE PROVEN PATH per CONTEXT.md.
    user32Avail := HasExport("user32.dll", "SetProcessDPIAware")

    ; CONTEXT.md decision: prove the round-trip under SetProcessDPIAware.
    ; SetProcessDPIAware returns BOOL nonzero on success; call EXACTLY ONCE
    ; (repeat calls fail with ERROR_ACCESS_DENIED once awareness is set).
    ; Distinguish the two failure modes so the operator can act on WHY it
    ; failed (RESEARCH.md: "Report the active DPI path so a virtualized run
    ; is visible"). "Int" return type is explicit to match RtlGetVersion's
    ; style and remove BOOL ambiguity for a future maintainer.
    ; NOTE: A_LastError (the AHK v2 built-in, populated immediately after the
    ; DllCall returns) is the correct way to read the OS error here -- a
    ; second DllCall("GetLastError") would itself reset/observe a stale
    ; thread error and misreport the cause.
    if (user32Avail) {
        if (DllCall("SetProcessDPIAware", "Int")) {
            DpiPathUsed := "SetProcessDPIAware (user32, system-DPI-aware)"
            return Map("ctx", ctxAvail, "shcore", shcoreAvail, "user32", 1)
        }
        lastErr := A_LastError
        DpiPathUsed := "FAILED -- SetProcessDPIAware present but call returned 0 "
                     . "(awareness already set before script? GetLastError="
                     . lastErr . ")"
        return Map("ctx", ctxAvail, "shcore", shcoreAvail, "user32", 1)
    }

    DpiPathUsed := "FAILED -- SetProcessDPIAware export ABSENT (unexpected on Vista+)"
    return Map("ctx", ctxAvail, "shcore", shcoreAvail, "user32", 0)
}

; Run the DPI probe-and-fallback NOW, before any GUI/coordinate call.
DpiApis := ApplyBestDpiAwareness()

; ============================================================================
;  STEP 2  --  True (shim-resistant) OS build number
; ----------------------------------------------------------------------------
;  A_OSVersion is affected by compatibility shims and can report a lied
;  version. Use RtlGetVersion (kernel, shim-resistant) as primary, registry
;  CurrentBuild as a no-admin fallback, and report A_OSVersion ALONGSIDE both
;  so any compat-shim discrepancy is itself a visible, recorded finding.
;  RTL_OSVERSIONINFOW = 284 bytes: size@0 major@4 minor@8 build@12.
; ============================================================================

GetTrueBuild() {
    osvi := Buffer(284, 0)
    NumPut("UInt", osvi.Size, osvi, 0)
    if (DllCall("ntdll\RtlGetVersion", "Ptr", osvi) = 0) {   ; STATUS_SUCCESS=0
        maj := NumGet(osvi, 4,  "UInt")
        min := NumGet(osvi, 8,  "UInt")
        bld := NumGet(osvi, 12, "UInt")
        return maj "." min "." bld                            ; expect 10.0.14393
    }
    ; Registry fallback (HKLM CurrentVersion is user-readable, no admin).
    try
        return "10.0." RegRead("HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion", "CurrentBuild")
    return A_OSVersion " (UNVERIFIED -- RtlGetVersion + registry both failed)"
}

GetRegBuild() {
    try
        return RegRead("HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion", "CurrentBuild")
    return "(registry read failed)"
}

BuildRtl := GetTrueBuild()
BuildReg := GetRegBuild()
BuildAhk := A_OSVersion          ; reported ALONGSIDE -- shim-affected cross-check

; ============================================================================
;  STEP 3  --  Coordinate round-trip self-test
; ----------------------------------------------------------------------------
;  CoordMode "Mouse","Screen" -> absolute screen coords (CLAUDE.md
;  requirement). MouseMove to a known point, settle, GetCursorPos back via a
;  POINT Buffer (POINT { LONG x; LONG y } = 8 bytes), assert |delta| <= 1px
;  on BOTH axes. Run at exactly 5 points: 4 corners + center, each placed
;  2px INSIDE the primary work-area edges (exact-corner pixels can be claimed
;  by the cursor-trap / DPI rounding and skew the read -- Anti-Patterns).
;
;  Documented in-script fallback (NOT active): if MouseMove drifts on a
;  multi-monitor target, the AHK docs note
;      DllCall("SetCursorPos", "int", X, "int", Y)
;  "may work better in certain multi-monitor configurations" -- switch the
;  move call below to that if the operator reports drift.
; ============================================================================

CoordMode "Mouse", "Screen"

GetCursor() {
    pt := Buffer(8, 0)                          ; sizeof(POINT) = 8
    DllCall("GetCursorPos", "Ptr", pt)          ; Buffer auto-passes its .Ptr
    return { x: NumGet(pt, 0, "Int"), y: NumGet(pt, 4, "Int") }
}

RoundTripPoint(tx, ty) {
    MouseMove tx, ty, 0                          ; Speed 0 = instant move
    ; --- Multi-monitor drift fallback (documented, not active):
    ; DllCall("SetCursorPos", "int", tx, "int", ty)
    Sleep 15                                     ; let the move settle
    c := GetCursor()
    dx := Abs(c.x - tx)
    dy := Abs(c.y - ty)
    return { tx: tx, ty: ty, ax: c.x, ay: c.y,
             dx: dx, dy: dy, pass: (dx <= 1 && dy <= 1) }
}

; Primary monitor only this phase (virtual-desktop metrics reported below).
sw := A_ScreenWidth
sh := A_ScreenHeight
m  := 2                                          ; 2px inside the edges

; 5 test points: top-left, top-right, bottom-left, bottom-right, center.
points := [
    [m,        m],                               ; top-left  (inside)
    [sw - 1 - m, m],                             ; top-right (inside)
    [m,        sh - 1 - m],                      ; bottom-left (inside)
    [sw - 1 - m, sh - 1 - m],                    ; bottom-right (inside)
    [(sw // 2), (sh // 2)]                        ; center
]

origin   := GetCursor()                          ; remember where the cursor was
results  := []
maxDx    := 0
maxDy    := 0
allPass  := true
for pt in points {
    r := RoundTripPoint(pt[1], pt[2])
    results.Push(r)
    if (r.dx > maxDx)
        maxDx := r.dx
    if (r.dy > maxDy)
        maxDy := r.dy
    if (!r.pass)
        allPass := false
}
MouseMove origin.x, origin.y, 0                  ; restore the cursor

; ============================================================================
;  STEP 4  --  Virtual-desktop + primary metrics (reported for later phases)
; ----------------------------------------------------------------------------
;  SysGet indices verified against the AHK v2 SysGet doc table.
; ============================================================================

priW := SysGet(0)    ; SM_CXSCREEN        primary width   (== A_ScreenWidth)
priH := SysGet(1)    ; SM_CYSCREEN        primary height  (== A_ScreenHeight)
vx   := SysGet(76)   ; SM_XVIRTUALSCREEN
vy   := SysGet(77)   ; SM_YVIRTUALSCREEN
vw   := SysGet(78)   ; SM_CXVIRTUALSCREEN
vh   := SysGet(79)   ; SM_CYVIRTUALSCREEN
mons := SysGet(80)   ; SM_CMONITORS       (informational)

; ============================================================================
;  STEP 5  --  Result MsgBox  (proves SC-1 + SC-2 together for the operator)
; ============================================================================

tbl := ""
for i, r in results {
    tbl .= Format("  P{1}: target=({2},{3}) actual=({4},{5}) dx={6} dy={7} -> {8}`n",
        i, r.tx, r.ty, r.ax, r.ay, r.dx, r.dy, (r.pass ? "PASS" : "FAIL"))
}

verdict := allPass ? "OVERALL: PASS (all 5 points <= 1px)"
                   : "OVERALL: FAIL (one or more points > 1px)"

msg := ""
msg .= "WinMouse Feasibility Spike -- the exe RAN (SC-1 satisfied).`n"
msg .= "============================================================`n`n"

msg .= "OS BUILD (report all three; a discrepancy is itself a finding):`n"
msg .= "  RtlGetVersion (shim-resistant, primary): " BuildRtl "`n"
msg .= "  Registry CurrentBuild (no-admin fallback): " BuildReg "`n"
msg .= "  A_OSVersion (shim-affected cross-check):   " BuildAhk "`n"
msg .= "  (Expected on target: 10.0.14393)`n`n"

msg .= "DPI-AWARENESS PROBE:`n"
msg .= "  Path actually used: " DpiPathUsed "`n"
msg .= "  SetProcessDpiAwarenessContext (user32, 1703+): "
       . (DpiApis["ctx"]    ? "AVAILABLE" : "absent (expected on 14393)") "`n"
msg .= "  SetProcessDpiAwareness (shcore, 8.1+):         "
       . (DpiApis["shcore"] ? "AVAILABLE" : "absent") "`n"
msg .= "  SetProcessDPIAware (user32, Vista+):           "
       . (DpiApis["user32"] ? "AVAILABLE" : "absent") "`n`n"

msg .= "COORDINATE ROUND-TRIP (CoordMode Mouse,Screen; 5 points, <=1px):`n"
msg .= tbl
msg .= Format("  max dx = {1}   max dy = {2}`n", maxDx, maxDy)
msg .= "  " verdict "`n`n"

msg .= "VIRTUAL-DESKTOP METRICS (for later phases):`n"
msg .= Format("  Primary: {1} x {2}`n", priW, priH)
msg .= Format("  Virtual origin: ({1},{2})  size: {3} x {4}`n", vx, vy, vw, vh)
msg .= Format("  Monitors: {1}`n`n", mons)

msg .= "SC-1 = this dialog appeared (the unsigned portable exe launched).`n"
msg .= "SC-2 = DPI path identified above AND " verdict "."

MsgBox msg, "WinMouse Feasibility Spike -- Phase 0 Result", 0
ExitApp
