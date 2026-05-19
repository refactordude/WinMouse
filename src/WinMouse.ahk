#Requires AutoHotkey v2.0
#SingleInstance Force

; ============================================================================
;  WinMouse  --  Foundation main module  (Phase 1, requirements PKG-02/PKG-03)
; ----------------------------------------------------------------------------
;  This is the substrate every later phase (hook, trigger, injector, sequence,
;  image-click, tray/UI) extends. It establishes, in this exact order:
;
;    1. DPI awareness declared by RUNTIME DllCall as the FIRST executable
;       code -- the proven Phase 0 probe-and-fallback, lifted VERBATIM from
;       src/spike/feasibility.ahk (lines 53-111). It MUST precede any window /
;       coordinate / config API so the probe can actually run (CONTEXT.md;
;       a static Ahk2Exe manifest DPI directive would set awareness before
;       the script runs and defeat the probe -- forbidden, gate check #10).
;    2. The vendored single-file cJson v2 parser (#Include, compile-time).
;    3. The exe-dir-anchored config path (A_ScriptDir, never the working
;       directory -- so bindings persist from USB / a shortcut / the Run
;       dialog; PITFALLS.md P11 / gate check #6).
;    4. A LAZY LoadConfig: a missing config -> clean empty in-memory start,
;       NO file written merely by launching; a corrupt/unreadable config ->
;       preserved (renamed to winmouse.config.corrupt-<A_NowUTC>.json),
;       surfaced via a modal MsgBox, then empty defaults -- never crashes,
;       never overwrites the user's data (SC-4 / PKG-03).
;
;  This cannot be built or run on the Linux dev box (no AHK, no Wine). The
;  in-repo proof substitute is this source + build.bat + scripts/
;  check-foundation.sh; SC-1/SC-3/SC-4/SC-5 behavior is operator-verified on
;  the real Win10 1607 LTSB target via docs/PHASE1-TEST-PROTOCOL.md and stays
;  `human_needed` until the filled results template returns (Phase 0 pattern).
; ============================================================================

; --- Ahk2Exe version metadata (reduces "unknown publisher" anonymity that
;     worsens SmartScreen/AV reputation -- does NOT substitute for signing).
;     NOTE: deliberately NO dpiAware / manifest DPI directive here -- the
;     runtime probe below is the only DPI path (Phase 0 decision). --
;@Ahk2Exe-Set Description, WinMouse — QA hotkey input automation
;@Ahk2Exe-Set ProductName, WinMouse
;@Ahk2Exe-Set CompanyName, WinMouse
;@Ahk2Exe-Set Version, 0.1.0
;@Ahk2Exe-SetCopyright (c) 2026

; ============================================================================
;  STEP 1  --  DPI-awareness probe-and-fallback   (FIRST EXECUTABLE LINES)
; ----------------------------------------------------------------------------
;  Lifted VERBATIM from src/spike/feasibility.ahk lines 53-111 (Phase 0 --
;  already HIGH-confidence-verified and operator-proven there; do NOT
;  re-derive it). Probe ALL THREE relevant DPI APIs by export presence in the
;  documented fallback order, then apply SetProcessDPIAware (the path
;  guaranteed present on build 14393 -- yields real physical pixels, best for
;  QA coordinate determinism). Never call a DPI setter without probing its
;  export first: calling the 1703-only API blind on 14393 throws "the
;  specified function could not be found inside the DLL".
;
;  Fallback order (CONTEXT.md decision, RESEARCH.md HIGH-confidence):
;    1. SetProcessDpiAwarenessContext  user32.dll  Win10 1703+  PROBE ONLY
;    2. SetProcessDpiAwareness         shcore.dll  Win8.1+      PROBE ONLY
;    3. SetProcessDPIAware             user32.dll  Vista+       PROVEN PATH
;
;  This call site MUST be the first runtime statement -- before #Include'd
;  code runs, before CfgPath, before any screen/coordinate/window call.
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
;  STEP 2  --  Vendored JSON parser  (compile-time #Include, NOT executable)
; ----------------------------------------------------------------------------
;  cJson v2 2.1.0 Dist single file (MCode pre-baked base64, no DLL, no C
;  compiler -- Ahk2Exe-safe; RESEARCH NOTE 3). #Include is a BUILD-time
;  directive resolved relative to THIS source file, so it sits below the DPI
;  block without violating the "DPI is the first executable line" rule.
; ============================================================================

#Include %A_ScriptDir%\..\lib\cJson.ahk

; ============================================================================
;  STEP 3  --  Config path: the EXE's own directory, never the working dir
; ----------------------------------------------------------------------------
;  In an Ahk2Exe-compiled v2 binary A_ScriptDir references the .exe file and
;  is derived from the module path -- independent of the launcher-controlled
;  working directory. This is the correct, documented expression for a
;  portable tool launched from USB / a shortcut with a different "Start in" /
;  the Run dialog (PITFALLS.md P11; gate check #6 asserts the working-dir /
;  initial-working-dir / relative-path forms are NOT used here). No
;  GetModuleFileNameW DllCall is needed -- only a redundant fallback (CONTEXT.md).
; ============================================================================

CfgPath := A_ScriptDir "\winmouse.config.json"

; ============================================================================
;  STEP 4  --  In-memory model + LAZY load
; ----------------------------------------------------------------------------
;  Start with the empty versioned envelope in memory. LoadConfig only READS;
;  an absent file leaves the in-memory defaults untouched and writes NOTHING
;  (lazy-write -- launch stays safe on read-only / USB media; SC-4). The
;  config file is created only by the first explicit SaveConfig (a later-
;  phase user action) -- never merely by launching.
; ============================================================================

global Cfg := { version: 1, bindings: [] }
LoadConfig(CfgPath)

; ─── later phases hook in below this line ───

; ============================================================================
;  Config store -- load / corrupt-preserve / save
; ============================================================================

; --- LoadConfig: distinguish ABSENT (clean empty start) from CORRUPT --------
;  ABSENT          -> return on empty in-memory defaults, NO write (lazy).
;  PARSE/READ FAIL -> BackupCorrupt (preserve + MsgBox), then empty defaults.
;                     An unreadable file (FileRead OSError -- locked/denied)
;                     is caught by the SAME try/catch and treated identically:
;                     the on-disk user data is intact and must be PRESERVED,
;                     never destroyed (Pattern 2 / Pitfall 4 / T-01-04).
;  cJson's JSON.Load THROWS Error("Failed to parse JSON ...") on malformed
;  input -- the try/catch is the corrupt-detector (no separate validation).
;  A parseable file missing the {version, bindings} envelope is also routed
;  to BackupCorrupt (envelope validated before use -- T-01-08; no migration
;  logic this phase -- CONTEXT.md defers version>1 handling).
LoadConfig(path) {
    global Cfg
    if !FileExist(path)
        return                          ; ABSENT -> clean empty start (lazy: NO write)
    local raw, data
    try {
        raw  := FileRead(path, "UTF-8")
        data := JSON.Load(raw)           ; THROWS on malformed input
    } catch as e {
        BackupCorrupt(path, e)           ; unreadable/parse-fail -> preserve+warn+empty
        return
    }
    ; Envelope must match the documented contract EXACTLY (T-01-08): the
    ; config is untrusted, hand-editable, USB-carried input. A parseable
    ; JSON file with the wrong SHAPE -- a non-array `bindings`, or a
    ; `version` other than 1 (no migration logic exists this phase;
    ; CONTEXT.md defers version>1 to a future schema) -- is just as
    ; corrupt as malformed JSON for our purposes and MUST take the same
    ; preserve-the-file path rather than propagate a half-valid model into
    ; the global Cfg that every later phase iterates.
    if !(IsObject(data) && data.Has("version") && data.Has("bindings")
         && data["version"] == 1 && data["bindings"] is Array)
        return BackupCorrupt(path, Error("Config envelope invalid"
            . " (need version==1 and a 'bindings' array)"))
    Cfg := data
}

; --- BackupCorrupt: preserve the bad file, surface, then empty-start --------
;  MOVE (not copy+delete, not overwrite) the bad file to a UTC-timestamped
;  backup beside it so the user's data is ALWAYS recoverable (T-01-06).
;  A_NowUTC (NOT A_Now) -> unambiguous across machines/timezones/DST.
;  MoveFileExW flags 0 (NO MOVEFILE_REPLACE_EXISTING) -> a pre-existing
;  backup is NOT clobbered (an unexpected collision fails the move rather
;  than destroying an earlier preserved copy). The error is surfaced via a
;  modal MsgBox -- the only error surface until the Phase 6 tray exists.
BackupCorrupt(path, err) {
    bak := A_ScriptDir "\winmouse.config.corrupt-" A_NowUTC ".json"
    if !DllCall("MoveFileExW", "WStr", path, "WStr", bak, "UInt", 0)
        bak := "(could not move corrupt file: " OSError().Message ")"
    MsgBox("WinMouse: the config file could not be read and was preserved as:`n"
         . bak "`n`nReason: " err.Message "`n`nStarting with empty settings.",
           "WinMouse — config error", 0x10)
}

; --- SaveConfig: atomic temp+MoveFileExW replace + read-only loud-fail ------
;  The genuine atomic same-volume replace (RESEARCH NOTE 2 / Pitfall 2):
;    1. Write a NEW temp file in the SAME directory as the config
;       (A_ScriptDir -- same volume, so the rename is a true atomic
;       metadata swap; a temp in the OS scratch/temp area could sit on a
;       different volume -> MoveFileExW silently degrades to non-atomic
;       copy+delete, so the scratch-area form is deliberately NOT used).
;       The temp name uses A_NowUTC + the PID so concurrent/leftover temps
;       never collide and an orphan is obviously a stray temp.
;    2. FileOpen(tmp,"w") throws OSError BEFORE any destructive step on a
;       read-only / write-protected / locked location -> caught -> a LOUD
;       modal MsgBox naming the path + the reason; the live config is
;       UNTOUCHED; return false. Bindings are NEVER silently lost (SC-5);
;       the tool keeps running (CONTEXT.md: "does not refuse to launch").
;    3. Commit with DllCall("MoveFileExW", ..., "UInt", 0x1)
;       (MOVEFILE_REPLACE_EXISTING) -- a single OS-level atomic rename that
;       replaces the live config with no intermediate non-existence.
;       The AHK built-in move-with-overwrite is delete-then-move (non-
;       atomic; a crash mid-replace destroys the config -- the exact SC-5
;       data-loss) and is deliberately NOT used on the commit path.
;  Serialize with JSON.Dump(Cfg, true) -- `true` is the BOOLEAN pretty flag;
;  cJson v2 has NO indent-width argument (RESEARCH NOTE 1 / Pitfall 6).
;  Still defined-but-uncalled by the startup region (lazy-write invariant);
;  the first disk write is the first explicit later-phase save action.
SaveConfig(path) {
    global Cfg
    dir := A_ScriptDir
    tmp := dir "\winmouse.config." A_NowUTC "." DllCall("GetCurrentProcessId","UInt") ".tmp"
    data := JSON.Dump(Cfg, true)                  ; pretty := true (BOOLEAN; no indent arg)
    try {
        f := FileOpen(tmp, "w", "UTF-8")          ; OSError here = read-only/denied
        written := f.Write(data)                  ; with "UTF-8" this returns the CHAR count
        f.Close()
        ; A disk-full / quota / write-protected-USB stall can make File.Write
        ; write FEWER chars WITHOUT throwing -- f.Close() then succeeds and the
        ; atomic MoveFileExW below would replace a known-good config with a
        ; SILENTLY TRUNCATED / invalid-JSON file. That is the exact SC-5 /
        ; "a wrong click is worse than no click" failure this phase exists to
        ; prevent. Compare the written char count to the serialized payload
        ; length and FAIL LOUDLY (same MsgBox + temp cleanup + return false via
        ; the catch) before any rename -- never commit a short write.
        if (written != StrLen(data))
            throw OSError("short write: " written "/" StrLen(data)
                . " chars (disk full / quota / write-protected media?)")
    } catch as e {
        ; If FileOpen succeeded but f.Write/StrLen-check threw, control jumps
        ; here WITHOUT f.Close() -- the OS handle on `tmp` is still open. On
        ; Windows a FileDelete of an OPEN file is not guaranteed to take
        ; effect, leaving a stray winmouse.config.<utc>.<pid>.tmp beside the
        ; exe (clutters the portable folder; the test protocol explicitly
        ; tells the operator to check for stray temps). Release the handle
        ; FIRST. `f` may be unset if FileOpen itself threw -> IsSet guard;
        ; the live config is never at risk (atomicity preserved).
        if (IsSet(f))
            try f.Close()
        MsgBox("WinMouse: could not save settings.`n`nLocation:`n" path
             . "`n`nReason: " e.Message
             . "`n`nThe folder may be read-only (USB write-protect / locked path)."
             . " Your bindings were NOT saved.",
               "WinMouse — save failed", 0x10)
        try FileDelete(tmp)                        ; best-effort temp cleanup
        return false
    }
    if !DllCall("MoveFileExW", "WStr", tmp, "WStr", path, "UInt", 0x1) {  ; REPLACE_EXISTING
        err := OSError()
        try FileDelete(tmp)
        MsgBox("WinMouse: could not finalize the settings file (atomic replace failed).`n`n"
             . path "`n`nReason: " err.Message, "WinMouse — save failed", 0x10)
        return false
    }
    return true
}
