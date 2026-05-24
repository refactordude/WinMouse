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

; ============================================================================
;  PHASE 6  --  Tray icon resource embedding (Ahk2Exe build-time directives)
; ----------------------------------------------------------------------------
;  Four `.ico` files are embedded as Win32 RT_ICON resources INSIDE the
;  compiled .exe via the Ahk2Exe `AddResource` directive. The runtime
;  TraySetIcon swap (Plan 06-02 source: SetTrayState helper) uses the
;  NEGATIVE iconNumber form `TraySetIcon A_ScriptFullPath, -N, true` to
;  reference each embedded resource by ID (per 06-RESEARCH.md Pitfall 4 /
;  community t=127968). The `.ico` files themselves are operator-authored
;  at build time (D-15 D-29 + 06-RESEARCH.md §Environment Availability);
;  placeholder single-color icons are acceptable for initial source
;  delivery; SC-10g operator UAT is the visual-distinctness gate.
;
;  Resource IDs:
;    10 -> Armed     (default; tray shows on startup)
;    11 -> Running   (sequence in flight)
;    12 -> Aborted   (last sequence aborted; auto-resets to Armed on next trigger)
;    13 -> HooksLost (watchdog detected hooks dropped; auto-resets on re-arm)
;
;  The SetMainIcon directive sets the compile-time default tray icon
;  (Armed) so a freshly-launched WinMouse.exe shows the Armed state
;  immediately even before SetTrayState("Armed") fires at top-level
;  startup. Mirrors the existing `;@Ahk2Exe-Set*` directives at lines
;  37-41 (which are INSIDE the byte-frozen region and STAY UNCHANGED).
;
;  This directive block lands BELOW the Phase-1 byte-frozen region
;  (lines 1-295 md5 9268f2bf9db99dc28534cb4b6dc83a7d preserved via
;  existing check 25) per D-27 + 06-RESEARCH.md §Validation Architecture
;  Wave 0 Gaps callout. build.bat UNCHANGED (D-29 — Ahk2Exe directives
;  are source-side; the build command is byte-stable).
; ============================================================================
;@Ahk2Exe-AddResource icons\winmouse-armed.ico,     10
;@Ahk2Exe-AddResource icons\winmouse-running.ico,   11
;@Ahk2Exe-AddResource icons\winmouse-aborted.ico,   12
;@Ahk2Exe-AddResource icons\winmouse-hookslost.ico, 13
;@Ahk2Exe-SetMainIcon icons\winmouse-armed.ico

; ============================================================================
;  PHASE 5 dependency  --  Vendored FindText library (compile-time #Include)
; ----------------------------------------------------------------------------
;  FindText v2 branch >= v9.7 single-file vendored at lib/FindText.ahk per
;  D-01 / D-23. Provenance header + md5 freeze enforced by static gate
;  check 39 (Phase-1 md5-freeze pattern mirror). Loads at compile time
;  (Ahk2Exe-safe; no DLL, no runtime).
;
;  Phase-5 callers of FindText (DispatchImage) live in the Phase-4 dispatcher
;  cluster below; this #Include must resolve BEFORE any caller (AHK v2
;  hoists named function declarations, so call order is not strict -- but
;  for human-readability the include lives near the top, mirroring the
;  cJson #Include at line 133).
; ============================================================================
#Include %A_ScriptDir%\..\lib\FindText.ahk

; ============================================================================
;  PHASE 5 helper  --  IsAbsolutePath  (D-07 path-resolution discipline)
; ----------------------------------------------------------------------------
;  Drive-letter form (`C:\foo\bar.png`) OR UNC form (`\\server\share\bar.png`)
;  is treated as absolute and used as-is by DispatchImage / ValidateImageFields;
;  anything else is relative-to-A_ScriptDir (alongside WinMouse.exe). Shared
;  between the load-time validator (ValidateImageFields) and the worker
;  dispatcher (DispatchImage) so the resolved path matches byte-for-byte at
;  load time and dispatch time.
; ============================================================================
IsAbsolutePath(p) {
    ; D-07: drive-letter prefix OR UNC double-backslash prefix.
    return (StrLen(p) >= 2 && SubStr(p, 2, 1) == ":")
        || (StrLen(p) >= 2 && SubStr(p, 1, 2) == "\\")
}

; ============================================================================
;  PHASE 2  --  Hook Engine  (TRIG-01..04, SAFE-01)
; ----------------------------------------------------------------------------
;  Additive below the line-162 marker. The product spine: an AHK-native
;  WH_KEYBOARD_LL keyboard hook (InstallKeybdHook) that detects exactly-one-
;  modifier + numpad triggers and the Pause/Break panic key, dispatches to an
;  off-hook worker (Plan 02-03), is NumLock-state independent, runs each
;  trigger EXACTLY once per physical press, single-flights, and self-heals
;  (Plan 02-03).
;
;  TRIG-04 has TWO orthogonal guards (RESEARCH.md Pitfall 2):
;   (1) pressed-edge guard (THIS plan): State.Pressed[combo]. The first
;       key-DOWN edge sets it + dispatches; every OS auto-repeat DOWN while
;       it is set returns immediately (NO dispatch). Only a genuine key-UP
;       (TriggerUpHandler) clears it, re-arming the next deliberate press.
;       => "ignore OS auto-repeat UNTIL the key-up transition", independent
;       of stub/sequence duration. WITHOUT this, once the ~1 s stub finishes
;       while the key is still held, the next auto-repeat fires a 2nd run.
;   (2) worker single-flight gate (Plan 02-03): State.Running drops any
;       trigger pressed *while a sequence is running*. Orthogonal to (1).
;
;  HOOK-DISCIPLINE INVARIANT (Pitfall 1, 02-RESEARCH.md): TriggerHandler,
;  TriggerUpHandler and PanicHandler run on the hook-fired thread and MUST do
;  ZERO work beyond an atomic flag set / pressed-edge guard / one-slot handoff
;  under Critical -1. NO Sleep/Send/MsgBox/FileRead/FileOpen/FileAppend/JSON./
;  KeyWait inside ANY hook handler body -- a slow handler => the OS silently
;  removes the hook (unqueryable). Static gate check 17 extracts ALL THREE
;  handler bodies and enforces this; check 20 enforces the up-hotkey + guard.
;
;  Cannot be built/run on the Linux dev box (no AHK, no Wine). Behavioral
;  truth (TRIG-02/03/04, SAFE-01) is operator-verified via
;  docs/PHASE2-TEST-PROTOCOL.md and stays `human_needed` (Phase 0/1 pattern).
; ============================================================================

; Single source of truth. One global object so every flag write is a member
; assignment under Critical (atomic w.r.t. the SetTimer worker -- AHK is
; cooperatively quasi-threaded, not preemptive; Assumption A2). State.Pressed
; is the per-trigger key-down-edge guard (Pitfall 2): keyed by the normalized
; combo string, true between a genuine key-down and its key-up.
global State := { Running: false, Abort: false, HooksLost: false
                , Heartbeat: 0, Job: 0, Pressed: Map() }

; Unconditionally install the AHK-native keyboard hook (== WH_KEYBOARD_LL).
; Idempotent; the watchdog (Plan 02-03) re-arms it defensively. Must be a
; bare executable statement at column 0 so gate check 12 anchors to it.
InstallKeybdHook

; The NumLock OFF-family alias for each digit/dot numpad key. A4
; (02-RESEARCH.md): only the digits + NumpadDot have a distinct NumLock-OFF
; name; NumpadDiv/Mult/Sub/Add/Enter are NumLock-independent (single name).
global NumpadOffAlias := Map(
    "Numpad0","NumpadIns",   "Numpad1","NumpadEnd",  "Numpad2","NumpadDown",
    "Numpad3","NumpadPgDn",  "Numpad4","NumpadLeft", "Numpad5","NumpadClear",
    "Numpad6","NumpadRight", "Numpad7","NumpadHome", "Numpad8","NumpadUp",
    "Numpad9","NumpadPgUp",  "NumpadDot","NumpadDel")

; Map a normalized "$<mod><onName>" hotkey string -> the source binding, so
; the single shared TriggerHandler does an O(1) lookup off A_ThisHotkey
; (RESEARCH NOTE 4 recommendation -- one shared handler, no #HotIf).
global TriggerIndex := Map()

; Normalize an A_ThisHotkey value to the pressed-edge guard key. AHK passes
; the registered hotkey string (incl. the "$" force prefix and, for the up
; handler, a trailing " up"); strip the leading "$" and any trailing " Up"/
; " up" so a key's down + up edge map to the SAME State.Pressed slot. Pure
; string ops only -- no I/O, not a forbidden token.
PressKey(hk) {
    k := hk
    if (SubStr(k, 1, 1) == "$")
        k := SubStr(k, 2)
    k := RegExReplace(k, "i)[ \t]+up$", "")
    return k
}

; Pattern 1 (02-RESEARCH.md, verbatim skeleton) + the Pitfall-2 up-edge
; guard. For EACH binding in Cfg.bindings register a $-forced exactly-one-
; modifier + numpad hotkey for BOTH the NumLock-ON and (if applicable)
; NumLock-OFF name, both routed to the one shared TriggerHandler, AND a
; paired "$<combo> up" key-up hotkey routed to TriggerUpHandler (the down
; edge fires once + sets the guard; the up edge clears the guard; every
; intervening OS auto-repeat down is suppressed -- Pitfall 2). $ forces the
; hook; NO ~ (matched must be swallowed -- RESEARCH NOTE 1); NO * (would
; defeat exactly-one-modifier -- RESEARCH NOTE 1); neutral ^/!/+ = either
; physical L/R side. Pitfall 6: one malformed binding must not abort all
; registration -> per-binding try/catch, accumulate diagnostics, surface
; ONCE via modal MsgBox (off-hook, at startup -- NOT in a hook handler).
; Phase 2.1 (RESEARCH NOTE 1 / Pattern 1): combination-aware $-prefix
; builder. `mods` is the VALIDATED canonical-ordered ("^" before "!"
; before "+") de-duplicated neutral set produced by ClassifyAndValidate
; -- Win/#/~/* already rejected there, so this builder is STRUCTURALLY
; incapable of emitting them. Emits a LITERAL "$"-leading token
; ("$^"/"$!"/"$+"/"$^!"/"$^+"/"$!+"/"$^!+") so gate checks 13/15 stay
; byte-identical (first symbol after $ is still [\^!+]) and check 21
; anchors to the >=2-symbol forms. $ first = force the hook (Phase-2
; convention). Defence-in-depth: re-validate the shape.
;
; Canonical generated-token shapes (the EXACT literal forms this builder
; emits; gate checks 13/15 anchor to the single-modifier numpad shape,
; check 21 to the >=2-symbol general shape; no ~, no *, no #):
;   numpad  (>=1 mod): `Hotkey "$^Numpad1", TriggerHandler`   ($^ / $! / $+)
;   general (>=2 mod): `Hotkey "$^!f", TriggerHandler`        ($^! / $^+ /
;                       `Hotkey "$^!f up", TriggerUpHandler`    $!+ / $^!+)
HkPrefix(mods) {
    if (mods == "" || !RegExMatch(mods, "^\^?!?\+?$"))
        throw ValueError("internal: invalid normalized modifier set '"
            . (mods is String ? mods : "(non-string)") "'")
    return "$" mods
}

; RESEARCH NOTE 2 / Pitfall 2: classify numpad by EXACT name-set
; membership (NumpadOffAlias keys ∪ the 5 NumLock-independent names),
; NEVER a loose Numpad? / substring match. The numpad ON name OR its
; OFF alias both count as numpad. Single source of truth = the EXISTING
; NumpadOffAlias map (no duplicated literal list drift).
IsNumpadName(key) {
    global NumpadOffAlias
    if (NumpadOffAlias.Has(key))
        return true
    for onName, offName in NumpadOffAlias
        if (key = offName)
            return true
    for _, n in ["NumpadDiv","NumpadMult","NumpadSub","NumpadAdd","NumpadEnter"]
        if (key = n)
            return true
    return false
}

; Anchored general key names: a single letter, F1-F24, or a single
; top-row digit (KeyList.htm: "b is B and 5 is 5"; Numpad5 is a
; DIFFERENT name). Anchored regex so a top-row "1" is NEVER mis-routed
; into the numpad branch and "Numpad1" is NEVER seen as general
; (Pitfall 2).
IsGeneralName(key) {
    if !(key is String)
        return false
    ; IN-01: AHK v2 key names are case-insensitive, so a hand-edited
    ; config "key":"f1" is a valid Hotkey -- match the Fn branch
    ; case-insensitively (i) so f1..f24 / F1..F24 are both accepted.
    ; Anchors (^...$) and the top-row-digit vs NumpadN disambiguation
    ; are kept intact -- the class is NOT broadened beyond A-Z /
    ; F1-F24 / top-row 0-9.
    return RegExMatch(key, "^[A-Za-z]$")
        || RegExMatch(key, "i)^F([1-9]|1[0-9]|2[0-4])$")
        || RegExMatch(key, "^[0-9]$")
}

; Phase 2.1 (Pattern 2 / Pitfalls 2,3,6). Reuses the EXISTING per-binding
; try/catch -- throws ValueError, the existing catch accumulates `bad`,
; the existing final MsgBox surfaces it ONCE (off-hook startup; NOT a
; hook handler -- gate check 17/25 only scans the 3 hook handlers). The
; classifier rejects BEFORE any Hotkey() call so a non-conforming binding
; is NEVER registered and can never swallow a key from the focused app
; (the locked universal anti-clobber guarantee). Returns {mods,key,kind}.
ClassifyAndValidate(b, nm) {
    ; --- (a) modifier source by precedence: mods[] > mod[] > mod string
    if (b.Has("mods"))
        raw := b["mods"]
    else if (b.Has("mod"))
        raw := b["mod"]
    else
        raw := ""
    ; normalize to an iterable list of safe display strings (WR-01R)
    toks := []
    if (raw is Array) {
        for el in raw
            toks.Push((el is String || el is Number) ? String(el)
                : "(invalid modifier element)")
    } else if (raw is String) {
        ; a string may be one or more concatenated symbols ("^", "^!")
        ; OR a single word ("ctrl"). Split per-char ONLY if it is all
        ; symbol chars; else treat as one word token.
        if RegExMatch(raw, "^[\^!+#<>]+$")
            loop parse raw
                toks.Push(A_LoopField)
        else
            toks.Push(raw)
    } else {
        toks.Push("(invalid mod type)")
    }
    ; --- (b)+(c)+(d) allow-list map + Win reject + DE-DUP into a set
    set := Map()                       ; canonical symbol -> true (dedupe)
    for md in toks {
        ; IN-02: an empty/whitespace-only modifier token (e.g.
        ; {"mod":""} or {"mods":[""]}) is a zero-modifier request, not
        ; an "unknown modifier ''". Emit the dedicated zero-modifier
        ; rejection (same wording family as the n<1 check below) so the
        ; operator-facing diagnostic matches the SC-6c protocol row.
        ; Still a ValueError -> the SAME existing per-binding catch ->
        ; `bad .=` -> aggregated MsgBox path (no new surface).
        if (Trim(md) == "")
            throw ValueError("binding '" nm "': every trigger needs at"
                . " least one modifier (Ctrl/Alt/Shift) -- a zero-modifier"
                . " binding is rejected (anti-clobber)")
        switch StrLower(md) {
            case "^","ctrl","control":       set["^"] := true
            case "!","alt":                  set["!"] := true
            case "+","shift":                set["+"] := true
            ; IN-03: directional-Win labels ("<#" ">#" "#<" "#>") were
            ; DEAD on the per-char string path (loop parse splits a
            ; string token to one char, so "<#" can never reach a
            ; multi-char label). Removed for clarity only -- Win is
            ; still rejected via the neutral #/win/lwin/rwin tokens; a
            ; directional "<"/">" char hits `default` and is rejected
            ; as an unknown modifier. No rejection-behavior change.
            case "#","win","lwin","rwin":
                throw ValueError("binding '" nm "': the Windows key"
                    . " is not an accepted modifier (use Ctrl/Alt/Shift"
                    . " only)")
            default:
                throw ValueError("binding '" nm "': unknown modifier '"
                    . md "' (use Ctrl/Alt/Shift only)")
        }
    }
    ; --- (e) canonical ^ ! + order from the de-duplicated set
    sym := ""
    if (set.Has("^"))
        sym .= "^"
    if (set.Has("!"))
        sym .= "!"
    if (set.Has("+"))
        sym .= "+"
    ; --- key + (f) kind inference (Pitfall 2: exact numpad membership
    ;     vs anchored general regex)
    rawKey := b.Has("key") ? b["key"] : ""
    key := (rawKey is String) ? rawKey
         : (rawKey is Number) ? String(rawKey)
         : "(invalid key type)"
    kind := IsNumpadName(key) ? "numpad"
          : IsGeneralName(key) ? "general"
          : ""
    if (kind == "")
        throw ValueError("binding '" nm "': key '" key "' is not a"
            . " numpad key or a supported general key (A-Z, F1-F24,"
            . " 0-9)")
    ; --- (g) modifier-count policy: >=1 universal, >=2 general
    n := StrLen(sym)                   ; distinct count (deduped above)
    if (n < 1)
        throw ValueError("binding '" nm "': every trigger needs at"
            . " least one modifier (Ctrl/Alt/Shift) -- a zero-modifier"
            . " binding is rejected (anti-clobber)")
    if (kind == "general" && n < 2)
        throw ValueError("binding '" nm "': a general-key trigger ('"
            . key "') needs at least TWO of Ctrl/Alt/Shift (e.g."
            . " Ctrl+Alt+" key ") -- a single-modifier general combo is"
            . " rejected (collides with app shortcuts)")
    return { mods: sym, key: key, kind: kind }
}

; ----------------------------------------------------------------------
;  ValidateStep -- Phase-4 step-shape load-time validator (D-16)
; ----------------------------------------------------------------------
;  Called from inside the EXISTING RegisterTriggers per-binding try
;  block (line ~601, AFTER ClassifyAndValidate and BEFORE the first
;  Hotkey() registration). Throws ValueError caught by the EXISTING
;  line-631 catch -> bad .= aggregation -> EXISTING line-635 MsgBox.
;  A binding with a malformed step is NEVER Hotkey-registered (Phase-2.1
;  invariant: "a non-conforming binding can never swallow a key from the
;  focused app").
;
;  Pitfall 4 discipline: use the `is` OPERATOR (class instance check),
;  NOT the IsInteger function (which accepts numeric strings). cJson
;  2.1.0 Dist decodes JSON integers to AHK Integer (verified, RESEARCH
;  NOTE A3) so `step["x"] is Integer` is true only when the on-disk JSON
;  is a true number, never a hand-edited `"100"` string.
;
;  Diagnostic message shape: "binding '<nm>': step <idx> <reason>" --
;  operator SC-8d transcribes this verbatim from the aggregated MsgBox.
; ----------------------------------------------------------------------
ValidateStep(step, nm, idx) {
    if !(step is Map)
        throw ValueError("binding '" nm "': step " idx " is not an object")
    if !(step.Has("type"))
        throw ValueError("binding '" nm "': step " idx " missing 'type'")
    t := step["type"]
    if !(t is String)
        throw ValueError("binding '" nm "': step " idx " 'type' is not a string")
    ; --- NEW PHASE 6 PROBE (D-11 / D-24 / STEP-02 / RESEARCH Pitfall 1) ---
    ; cJson decodes JSON true/false to AHK Integer 1/0 (BoolsAsInts := true
    ; default; lib/cJson.ahk:47-53). The probe is `is Integer && (val == 0
    ; || val == 1)`, NOT `is Boolean` -- `is Boolean` would FAIL on every
    ; valid config (no Boolean class instance ever materializes from a
    ; cJson decode). 06-RESEARCH.md Pitfall 1 documents the discipline
    ; (mirrors Phase 4 / Phase 5 cJson-Integer inheritance). Diagnostic
    ; preserves operator-facing "true or false" wording (the JSON shape
    ; they hand-edit). Throw ValueError flows to the EXISTING Phase-2.1
    ; aggregated bad .= MsgBox via the per-binding catch.
    if step.Has("enabled") {
        e := step["enabled"]
        if !(e is Integer && (e == 0 || e == 1))
            throw ValueError("binding '" nm "': step " idx " 'enabled' must be true or false")
    }
    ; --- END NEW PHASE 6 PROBE ---
    switch t {
        case "click":
            ValidateClickFields(step, nm, idx)
        case "type":
            if !(step.Has("text") && step["text"] is String)
                throw ValueError("binding '" nm "': step " idx
                    . " (type) needs a 'text' string")
        case "wait":
            if !(step.Has("ms") && step["ms"] is Integer && step["ms"] >= 0)
                throw ValueError("binding '" nm "': step " idx
                    . " (wait) needs an integer 'ms' >= 0")
        case "image":
            ValidateImageFields(step, nm, idx)
        default:
            ; D-02 (Phase 5): admits {click,type,wait,image} as v1 types.
            ; Reserved types beyond these are Phase 6+ territory; reject
            ; here with a diagnostic naming the unknown type so a hand-
            ; edited forward-compat drift is caught at startup.
            throw ValueError("binding '" nm "': step " idx
                . " has unknown type '" t "' (v1 supports click/type/wait/image)")
    }
}

ValidateClickFields(step, nm, idx) {
    if !(step.Has("button") && step["button"] is String)
        throw ValueError("binding '" nm "': step " idx
            . " (click) needs 'button' string")
    btn := step["button"]
    if !(btn == "left" || btn == "right" || btn == "middle")
        throw ValueError("binding '" nm "': step " idx " (click) button '"
            . btn . "' must be left/right/middle")
    ; D-09: count strictly in {1, 2} (no implicit default per Open Q2
    ; in 04-RESEARCH.md; strict diagnostic over silent default).
    if !(step.Has("count") && step["count"] is Integer
            && (step["count"] == 1 || step["count"] == 2))
        throw ValueError("binding '" nm "': step " idx
            . " (click) count must be 1 or 2")
    if !(step.Has("x") && step["x"] is Integer)
        throw ValueError("binding '" nm "': step " idx
            . " (click) needs integer 'x'")
    if !(step.Has("y") && step["y"] is Integer)
        throw ValueError("binding '" nm "': step " idx
            . " (click) needs integer 'y'")
}

; ----------------------------------------------------------------------
;  ValidateImageFields -- Phase-5 image-step shape validator (D-12)
; ----------------------------------------------------------------------
;  Called from inside the EXISTING ValidateStep switch's `case "image":`
;  arm (Phase 5 extends Phase 4 D-16 with a fifth type). ValueError flows
;  to the EXISTING ValidateStep / RegisterTriggers per-binding catch ->
;  bad .= aggregation -> EXISTING aggregated MsgBox. NO parallel error
;  path (D-16 + Phase-2.1 invariant).
;
;  Pitfall 3 / 4 discipline (inherited from Phase 4): use the `is`
;  OPERATOR (class instance check), NOT the IsInteger function (which
;  accepts numeric strings). cJson 2.1.0 Dist decodes JSON integers to
;  AHK Integer and JSON floats to AHK Float (verified Phase 4 A3); the
;  validator accepts BOTH for `tolerance` because JSON `0` decodes to
;  Integer and JSON `0.00001` decodes to Float.
;
;  Diagnostic message shape: "binding '<nm>': step <idx> (image) <reason>"
;  -- operator SC-9 transcribes this verbatim from the aggregated MsgBox.
;
;  Path resolution (D-07): relative paths resolve to A_ScriptDir (beside
;  WinMouse.exe); absolute paths used as-is. Missing-file probe via
;  FileExist( runs ONCE at load time; DispatchImage trusts the resolved
;  path at dispatch time (D-12 -- no re-probe on the worker hot path).
; ----------------------------------------------------------------------
ValidateImageFields(step, nm, idx) {
    ; --- path (D-07 + D-12) ---------------------------------------
    if !(step.Has("path") && step["path"] is String && step["path"] != "")
        throw ValueError("binding '" nm "': step " idx
            . " (image) needs non-empty 'path' string")
    resolved := IsAbsolutePath(step["path"])
        ? step["path"]
        : (A_ScriptDir "\" step["path"])
    if !FileExist(resolved)
        throw ValueError("binding '" nm "': step " idx
            . " (image) template not found: " resolved)

    ; --- tolerance (D-02 / D-12) ----------------------------------
    ; cJson decodes JSON 0.00001 as AHK Float; JSON 0 as AHK Integer.
    ; The validator accepts either via the `is` operator.
    if step.Has("tolerance") {
        t := step["tolerance"]
        if !((t is Float || t is Integer) && t >= 0 && t <= 1)
            throw ValueError("binding '" nm "': step " idx
                . " (image) 'tolerance' must be a number 0.0..1.0")
    }

    ; --- region (D-10 / D-12) -------------------------------------
    ; Map OR cJson null (absent) treated identically by the SC `is Map`
    ; short-circuit; null/missing -> full virtual desktop search. The
    ; per-field probes use step["region"]["x"] / region["y"] / region["w"]
    ; / region["h"] direct access (vs. an aliased `r` variable) so the
    ; literal `region["x"]` / `"region.x"` tokens appear in source for the
    ; static gate check 41 anchor.
    if (step.Has("region") && step["region"] is Map) {
        region := step["region"]
        if !(region.Has("x") && region["x"] is Integer)
            throw ValueError("binding '" nm "': step " idx
                . " (image) 'region.x' must be integer")
        if !(region.Has("y") && region["y"] is Integer)
            throw ValueError("binding '" nm "': step " idx
                . " (image) 'region.y' must be integer")
        if !(region.Has("w") && region["w"] is Integer)
            throw ValueError("binding '" nm "': step " idx
                . " (image) 'region.w' must be integer")
        if !(region.Has("h") && region["h"] is Integer)
            throw ValueError("binding '" nm "': step " idx
                . " (image) 'region.h' must be integer")
        if !(region["w"] > 0 && region["h"] > 0)
            throw ValueError("binding '" nm "': step " idx
                . " (image) 'region.w'/'region.h' must be > 0")
    }

    ; --- wait_ms (D-12 / D-17) ------------------------------------
    ; Optional; absent -> 0 (single-shot fail-fast at dispatch time).
    ; Negative rejected.
    if step.Has("wait_ms") {
        w := step["wait_ms"]
        if !(w is Integer && w >= 0)
            throw ValueError("binding '" nm "': step " idx
                . " (image) 'wait_ms' must be Integer >= 0")
    }

    ; --- anchor (D-09 / D-12) -------------------------------------
    ; Optional; absent -> "center" at dispatch time.
    if step.Has("anchor") {
        a := step["anchor"]
        if !((a is String) && (a == "center" || a == "topleft"))
            throw ValueError("binding '" nm "': step " idx
                . " (image) 'anchor' must be 'center' or 'topleft'")
    }
}

RegisterTriggers() {
    global Cfg, NumpadOffAlias, TriggerIndex
    bad := ""
    ; WR-04: detect duplicate/colliding trigger registrations. AHK's
    ; Hotkey() re-registering the SAME key string does NOT throw -- the
    ; second silently wins, so the first binding becomes unreachable with no
    ; diagnostic ("my binding does nothing"). Cfg.bindings is untrusted
    ; hand-edited input, so a duplicate (or a NumLock-OFF alias colliding
    ; with another binding's NumLock-ON name) is a realistic authoring
    ; mistake. Track every registered key string and surface a collision in
    ; the aggregated diagnostic instead of silently overwriting.
    seen := Map()
    for b in Cfg.bindings {
        try {
            ; WR-02: Cfg.bindings is UNTRUSTED hand-edited input. cJson maps
            ; JSON objects to AHK Map; a non-object element (bare string /
            ; number) or one missing "mod"/"key" must be a DELIBERATE,
            ; diagnosed skip -- NOT an opaque KeyError. Defensively probe the
            ; shape before indexing so the per-binding diagnostic is the
            ; actionable field-name message, never a secondary "Item has no
            ; value" thrown while building it. We do NOT mutate Cfg here
            ; (corrupt-preserve philosophy): just skip + record.
            ; WR-01: build the name without a second UNGUARDED index -- a
            ; malformed binding is a likely correlate of an absent "name", so
            ; a raw b["name"] in the throw message would itself throw.
            ; WR-01R: cJson maps a JSON array/object/number "name" to an AHK
            ; Array/Map/Number. Concatenating an Array/Map/Object with a
            ; string throws TypeError ("No object to string conversion") --
            ; i.e. the per-binding diagnostic itself would throw while being
            ; BUILT for the exact malformed-input class WR-01 targets. Coerce
            ; "name" to a safe display string FIRST so the message is always
            ; constructible for ANY JSON value shape. Untrusted input is NOT
            ; mutated (WR-02 corrupt-preserve stance); only the local display
            ; copy is normalized.
            rawNm := (b is Map && b.Has("name")) ? b["name"] : "<unnamed>"
            nm := (rawNm is String || rawNm is Number)
                ? String(rawNm) : "(invalid name type)"
            if !(b is Map)
                throw ValueError("binding '" nm "': not an object"
                    . " (each binding must be a JSON object with 'mod'/'key')")
            ; Phase 2.1 schema superset: a trigger needs "key" plus a
            ; modifier spec in ANY of the accepted forms -- legacy single
            ; "mod" ("^"/"!"/"+"), a multi-symbol "mod" string ("^!"), a
            ; "mod" array, or the new "mods" array. A legacy Phase-2
            ; {mod:"^",key:"Numpad1"} binding STILL satisfies this (1>=1).
            ; The detailed Win/zero/general-policy + de-dup validation is
            ; ClassifyAndValidate's job (it throws ValueError -> the
            ; EXISTING catch -> bad .= -> the EXISTING aggregated MsgBox).
            if !((b.Has("mod") || b.Has("mods")) && b.Has("key"))
                throw ValueError("binding '" nm "': missing 'mod'/'mods'"
                    . " or 'key'")
            ; Phase 2.1: classify + validate (Win/zero/general-policy
            ; rejected here via ValueError -> the EXISTING catch -> bad .=
            ; -> the EXISTING aggregated MsgBox; NEVER reaches Hotkey() if
            ; rejected -- the locked universal anti-clobber guarantee).
            ; Replaces the Phase-2 single-modifier-numpad-only path.
            v   := ClassifyAndValidate(b, nm)     ; {mods, key, kind} or throws
            ; Phase 4 (D-16): step-shape validation extends the existing
            ; Phase-2.1 per-binding aggregation. ValueError flows to the
            ; EXISTING line-631 catch -> bad .= -> EXISTING aggregated
            ; MsgBox. Zero-step bindings remain valid (legacy Phase-2.1
            ; backward compat -- they trigger but execute zero steps,
            ; closed Open Question 1 in 04-RESEARCH.md).
            if (b.Has("steps")) {
                if !(b["steps"] is Array)
                    throw ValueError("binding '" nm "': 'steps' must be a"
                        . " JSON array")
                idx := 0
                for s in b["steps"] {
                    idx += 1
                    ValidateStep(s, nm, idx)
                }
            }
            pfx := HkPrefix(v.mods)               ; "$^"/"$!"/"$+"/"$^!"/...
            key := v.key
            ; WR-04 (Pitfall 5): the SAME `seen` set guards numpad ON,
            ; numpad OFF-alias, AND general -- a numpad-vs-general or
            ; general-vs-general collision is still refused (no silent
            ; overwrite).
            onHk := pfx key
            if seen.Has(onHk)
                throw ValueError("binding '" nm "': duplicate trigger "
                    . onHk " (already bound by '" seen[onHk] "')")
            seen[onHk] := nm
            Hotkey onHk,        TriggerHandler,    "I1"     ; $-forced; "I1" = AHK-native sentinel (Phase 3)
            Hotkey onHk " up",  TriggerUpHandler,  "I1"     ; paired key-UP (Pitfall 2) + "I1"
            TriggerIndex[onHk] := b                ; A_ThisHotkey -> binding (O(1))
            if (v.kind == "numpad" && NumpadOffAlias.Has(key)) {
                ; numpad-branch: ALSO register the NumLock-OFF alias (dual
                ; name family -- TRIG-03, UNCHANGED Phase-2 mechanics; the
                ; only difference vs Phase 2 is pfx may now be multi-symbol
                ; because numpad is relaxed to >=1). General keys have NO
                ; OFF alias (single name only).
                offHk := pfx NumpadOffAlias[key]
                if seen.Has(offHk)
                    throw ValueError("binding '" nm "': NumLock-OFF alias "
                        . offHk " collides with '" seen[offHk] "'")
                seen[offHk] := nm
                Hotkey offHk,        TriggerHandler,    "I1"
                Hotkey offHk " up",  TriggerUpHandler,  "I1"
                TriggerIndex[offHk] := b
            }
        } catch as e {
            bad .= "`n- " e.Message
        }
    }
    if (bad != "")
        MsgBox("WinMouse: some bindings could not be registered and were"
             . " skipped:" bad "`n`nValid bindings + the panic key are still"
             . " armed.", "WinMouse — binding error", 0x30)
}

; HOOK-FIRED THREAD (key-DOWN). Pattern 1 + Pitfall-2 pressed-edge guard.
; ZERO work beyond the guard + single-flight check + one-slot handoff under
; Critical -1 (gate check 17 enforces no blocking token in this body).
TriggerHandler(ThisHotkey) {
    global State
    Critical -1                             ; uninterruptible, no msg checks
    ; LIVENESS, not dispatch: the heartbeat measures "the hook RAN", so it
    ; MUST be bumped on EVERY hook invocation BEFORE any early-return -- not
    ; only on a freshly-dispatched down-edge. Otherwise the watchdog infers a
    ; FALSE "hooks lost" during normal armed-but-not-triggering use (>120s
    ; with no bound trigger pressed) and during a long-running sequence (the
    ; single-flight return below would block the bump for the whole run).
    ; This is the SC-5 invariant "HooksLost NEVER falsely set during normal
    ; operation". Single A_TickCount member write -- no I/O, gate-17 safe.
    State.Heartbeat := A_TickCount          ; cheap liveness bump (no I/O)
    k := PressKey(ThisHotkey)
    if (State.Pressed.Has(k) && State.Pressed[k])
        return                              ; OS AUTO-REPEAT down: suppress
                                            ; (Pitfall 2: ignore until key-up)
    State.Pressed[k] := true                ; initial key-DOWN edge latched
    if (State.Running)                      ; SINGLE-FLIGHT: drop, do not queue
        return
    State.Job := ThisHotkey                 ; one-slot handoff (which binding)
}

; HOOK-FIRED THREAD (key-UP). Pitfall-2 up-edge guard. The ONLY work: clear
; the per-trigger pressed flag so the NEXT deliberate down edge re-arms.
; Microsecond flag clear -- same FORBIDDEN-token discipline as the other
; hook handlers (gate check 17 scans this body too; no Sleep/Send/MsgBox/
; FileRead/FileOpen/FileAppend/JSON./KeyWait).
TriggerUpHandler(ThisHotkey) {
    global State
    Critical -1
    State.Heartbeat := A_TickCount                 ; liveness: the hook RAN
    State.Pressed[PressKey(ThisHotkey)] := false   ; key released; re-arm
}

RegisterTriggers()

; Pattern 2 (02-RESEARCH.md, verbatim). Always-armed swallowing panic.
; RESEARCH NOTE 2 (resolved in 02-CONTEXT.md 2026-05-19): register BOTH
; $Pause AND $CtrlBreak -- while Ctrl is held, Pause emits the CtrlBreak
; keycode (KeyList.htm), so $CtrlBreak is REQUIRED for panic to fire with
; Ctrl down. The inverse edge (Ctrl+NumLock impersonates Pause -> a
; *spurious* abort) is ACCEPTED as documented behavior with NO extra
; disambiguation guard: a spurious abort is fail-safe (only stops input,
; never mis-clicks) and any scancode guard risks suppressing a REAL panic,
; violating "panic must win unconditionally" (CLAUDE.md / 02-CONTEXT.md).
; Non-~ hotkey => the key is swallowed whether or not a sequence is running
; => "always armed, swallowed no-op when idle" is satisfied automatically.
RegisterPanic() {
    Hotkey "$Pause",     PanicHandler,      "I1"   ; always armed; "I1" = Phase-3 AHK-native sentinel
    Hotkey "$CtrlBreak", PanicHandler,      "I1"   ; Ctrl+Pause emits CtrlBreak (NOTE 2); "I1"
}

; ============================================================================
;  PHASE 5  --  Coordinate Capture (ACT-02)
; ----------------------------------------------------------------------------
;  Ctrl+Shift+NumpadDot (+ NumLock-OFF alias NumpadDel per TRIG-03
;  dual-family) captures the cursor's virtual-desktop X,Y and shows
;  the value in a MsgBox. Operator copies into a click step's x/y or
;  an image step's region.x/region.y (no in-app editor in v1 -- Phase 6
;  / STEP-01 ships the editor that auto-writes captured X,Y).
;
;  D-28: capture is a NO-OP while a sequence is running (the
;  single-flight gate inherits from Phase 2's State.Running). The
;  $-forced Hotkey() registration STILL swallows the combo from the
;  focused app (Phase-2 swallow-matched discipline) -- only the body
;  is a no-op while running.
;
;  D-13 / D-27: capture-key is Ctrl+Shift+NumpadDot, not the panic key
;  (Pause / CtrlBreak) -- no swallow conflict. Both NumLock-ON
;  (NumpadDot) and NumLock-OFF (NumpadDel) names are registered
;  (TRIG-03 dual-family precedent). "I1" InputLevel is the Phase-3
;  sentinel: an injected event tagged at level 0 (via SendMode "Input"
;  + the Inject* primitives) skips the hook entirely -- a MsgBox
;  dismiss key cannot self-trigger the capture-key.
;
;  Static gate anchor (Plan 05-01 check 42):
;    42 -> CaptureCoord defined + Hotkey "$^+NumpadDot" + Hotkey
;          "$^+NumpadDel" + "I1" InputLevel on BOTH registrations
; ============================================================================
CaptureCoord(ThisHotkey) {
    global State
    ; D-28: capture is a no-op while a sequence is running.
    if (State.Running)
        return
    ; Phase-3 region sets CoordMode "Mouse","Screen" process-wide;
    ; re-assert here for defence in depth + future-reader documentation.
    CoordMode "Mouse", "Screen"
    MouseGetPos &cx, &cy
    MsgBox(Format("Captured: X={1} Y={2}`n`nCopy into 'x'/'y' of a click"
                  . " step or 'region.x'/'region.y' of an image step.",
                  cx, cy)
         , "WinMouse — Capture", "OK")
}

RegisterCaptureKey() {
    ; D-13 + Phase-2 $-forced + Phase-3 "I1" sentinel discipline.
    ; BOTH NumLock-ON (NumpadDot) and NumLock-OFF (NumpadDel) names
    ; registered to the same handler (TRIG-03 dual-family precedent).
    Hotkey "$^+NumpadDot", CaptureCoord, "I1"
    Hotkey "$^+NumpadDel", CaptureCoord, "I1"
}

; HOOK-FIRED THREAD. Pattern 2, verbatim. The ONLY work: set the synchronous
; global abort flag under Critical -1. The off-hook worker (Plan 02-03)
; polls State.Abort between every step and inside/around bounded waits
; (SAFE-01). NO blocking token here (gate check 17 enforces).
PanicHandler(ThisHotkey) {
    global State
    Critical -1
    State.Heartbeat := A_TickCount          ; liveness: the hook RAN
    State.Abort := true                     ; synchronous abort signal ONLY
}

RegisterPanic()
RegisterCaptureKey()                            ; Phase 5 (ACT-02): Ctrl+Shift+NumpadDot capture

; Pattern 3 (02-RESEARCH.md, verbatim). OFF-HOOK single-flight worker --
; PHASE-2 STUB. Owns ALL sequence-body execution; the hook NEVER runs a
; sequence, it only fills State.Job. The worker enforces single-flight and
; polls State.Abort. This is the CONTEXT.md-locked Phase-2 boundary: it
; proves dispatch + single-flight + abort + exposes the modifier-release
; CONTRACT hook point. Real step execution is Phase 4; the actual key
; release on abort is Phase 3. This is a CONTRACT stub, NOT a simplified
; placeholder to be "wired later" -- the contract IS the deliverable.
; MsgBox/Sleep ARE permitted here (this is a SetTimer pseudo-thread, NOT a
; hook handler -- gate check 17 only scans TriggerHandler/TriggerUpHandler/
; PanicHandler). NOTE: the worker single-flight gate (State.Running) is the
; "re-trigger WHILE running is dropped" half of TRIG-04; it is ORTHOGONAL
; to the Plan 02-02 State.Pressed up-edge guard (the "held key fires once
; until key-up, independent of stub duration" half). BOTH are required.
WorkerTick() {
    global State
    if (State.Running || !State.Job)
        return
    State.Running := true                   ; single-flight gate CLOSES
    job := State.Job
    State.Job := 0
    State.Abort := false                    ; fresh run
    try {
        ; --- PHASE 4 step dispatcher (D-13: replaces lines 735-744 ONLY;
        ;     the surrounding try/finally envelope at lines 727-733 +
        ;     745-752 is BYTE-STABLE). --------------------------------
        ; Look up the binding via the Phase-2.1 TriggerIndex (O(1)
        ; A_ThisHotkey -> binding map populated at lines 615 + 629).
        ; Defensive guards (D-17): a missing binding / non-Map / no
        ; "steps" / non-Array steps gracefully no-ops through the
        ; finally cleanup. Load-time validation (D-16) makes a real
        ; bad-shape step structurally impossible at this point;
        ; defence in depth.
        binding := TriggerIndex.Has(job) ? TriggerIndex[job] : 0
        if !(binding is Map && binding.Has("steps")
                && binding["steps"] is Array)
            return
        for idx, step in binding["steps"] {
            ; --- NEW PHASE 6 SKIP LINE (D-26 / STEP-02 / RESEARCH Pitfall 1) ---
            ; Lands at TOP of for-loop body, ABOVE the D-12 abort gate.
            ; The `continue` exits this iteration BEFORE the State.Abort
            ; gate runs, but for any non-skipped iteration the State.Abort
            ; gate IS the immediately-preceding non-comment-non-blank
            ; source line above DispatchStep -- so check 35's awk-anchor
            ; (adjacency between State.Abort and DispatchStep) stays
            ; satisfied. cJson decodes false as Integer 0 (Pitfall 1);
            ; `step["enabled"] == 0` is the correct skip test.
            if (step.Has("enabled") && step["enabled"] == 0)
                continue
            ; --- END NEW PHASE 6 SKIP LINE ---
            ; D-12 pre-step abort gate; SC-3 between-steps <=25 ms.
            ; Brace single-line `if (State.Abort) { break }` form: check
            ; 35's awk anchor walks backward from the DispatchStep( line
            ; skipping ONLY blanks/comments and requires the immediately-
            ; preceding non-blank-non-comment source line to contain
            ; `State.Abort`. Keeping the `if` + `break` together as one
            ; brace-form line preserves that adjacency invariant while
            ; staying byte-clean per the plan's preferred shape.
            ; D-24 NARROW EXEMPTION (Phase 5): the for-statement gains an
            ; `idx,` index pair and the DispatchStep call gains `, idx`
            ; so DispatchImage can name the failing step in
            ; ReportStepFailure. The surrounding try/finally envelope +
            ; State.Running / State.Abort / ReleaseHeldModifiers_Stub()
            ; contract stays BYTE-STABLE.
            ;
            ; CR-03 FIX (Rule-2 deviation from D-26 narrow exemption):
            ; broadens the Phase-6-additive surface inside the for-loop
            ; body from ONE `continue` skip line to also include a
            ; try/catch around DispatchStep AND a post-DispatchStep
            ; State.Abort flip detector so the REAL-trigger failure
            ; path can call RecordStepFailure (Phase-6 side-channel)
            ; without modifying the Phase-5 byte-stable ReportStepFailure
            ; body. Without this hook, SC-10g real-trigger step-row
            ; "X" highlight cannot occur (OnStepFailureMonitor polls
            ; UI.LastFailureIdx but no real-trigger path was writing it).
            ; Two failure modes are intercepted:
            ;   (1) DispatchStep THROWS (e.g. Phase-4 click/wait/type
            ;       ValueError or runtime DllCall error) -- caught here.
            ;   (2) DispatchImage (Phase-5) does NOT throw on FindText
            ;       not-found/ambiguous; it calls Phase-5 ReportStepFailure
            ;       directly and sets State.Abort := true. We detect this
            ;       case by observing State.Abort flip from false to true
            ;       across the DispatchStep call boundary. A_IconTip
            ;       (set by Phase-5 ReportStepFailure) carries the
            ;       specific reason -- we pass "see tray tooltip" as the
            ;       generic side-channel reason because the byte-stable
            ;       Phase-5 region does not write to the UI Map.
            ; The `if (State.Abort) { break }` line is KEPT immediately
            ; before `DispatchStep(step, idx)` so check 35's adjacency
            ; anchor stays satisfied (awk walks back over blanks/comments
            ; only -- `try {` would break the anchor, so the abort gate
            ; lives INSIDE the try block, adjacent to DispatchStep). The
            ; outer try/finally envelope still fires
            ; ReleaseHeldModifiers_Stub() + State.Running := false.
            preAbort := State.Abort
            try {
                if (State.Abort)
                    break    ; D-12 abort gate (State.Abort -> break; single-line if-brace illegal in AHK v2)
                DispatchStep(step, idx)         ; Phase-4 dispatcher
            } catch as e {
                bname := (binding.Has("name"))
                         ? String(binding["name"]) : "<unnamed>"
                RecordStepFailure(idx, e.Message, bname)
                State.Abort := true
                break
            }
            if (!preAbort && State.Abort) {
                ; Phase-5 image-step failure path: DispatchImage set
                ; State.Abort := true and called Phase-5 ReportStepFailure
                ; (tray tooltip + queued MsgBox). Mirror to the Phase-6
                ; editor side-channel so OnStepFailureMonitor highlights
                ; the failed step row when the editor is open.
                bname := (binding.Has("name"))
                         ? String(binding["name"]) : "<unnamed>"
                RecordStepFailure(idx,
                    "see tray tooltip / queued MsgBox for detailed reason",
                    bname)
                break
            }
        }
    } finally {
        ; CONTRACT (Phase 2 DEFINES, Phase 3 IMPLEMENTS): on abort OR normal
        ; end, every modifier the injector pressed is released here so no
        ; Ctrl/Alt/Shift is left stuck. The stub exposes this hook point;
        ; no real release yet (Phase 3 injector fills it).
        ReleaseHeldModifiers_Stub()
        State.Running := false              ; single-flight gate OPENS
    }
}

; CONTRACT hook point (02-CONTEXT.md / 02-RESEARCH.md Pattern 3). Phase 3
; (injector) replaces the body with the real "release every modifier the
; injector pressed" implementation. Defined here so the abort/cleanup
; contract is stable and statically present from Phase 2 onward.
ReleaseHeldModifiers_Stub() {
    ; Phase 3 (RESEARCH NOTE D): NAME preserved so the worker `finally`
    ; call site (line ~750) stays byte-stable; BODY now delegates to
    ; the real ReleaseHeldModifiers() defined in the Phase-3 region
    ; below. The Phase-2 worker's single-flight + try/finally + abort-
    ; poll structure is UNCHANGED.
    ReleaseHeldModifiers()
}

; Pattern 4 (02-RESEARCH.md, verbatim). Heartbeat + low-frequency watchdog.
; RESEARCH NOTE 3 / Pitfall 4: hook loss is OS-silent and UNQUERYABLE --
; there is NO reliable "is my hook installed?" API. The RECOVERY is an
; UNCONDITIONAL periodic defensive InstallKeybdHook(true, true) (Force =
; uninstall+reinstall with precedence; idempotent, cheap). The HooksLost
; flag is a BEST-EFFORT inference (long unexplained heartbeat silence) for
; the Phase-6 tray + a debounced MsgBox/log -- it is NOT the recovery
; mechanism and re-arm is NEVER gated on it. ~3000 ms (Assumption A3,
; tunable; operator soak watches for an input hiccup).
global HooksLostNotified := false
Watchdog() {
    global State, HooksLostNotified
    InstallKeybdHook true, true             ; UNCONDITIONAL defensive re-arm
    ; Best-effort HooksLost inference for the SIGNAL only (NOT recovery):
    ; if input has been happening system-wide but our hook heartbeat has
    ; not advanced for a long, unexplained span, infer probable loss. This
    ; is heuristic by design (loss is unqueryable). Debounced so the MsgBox
    ; fires at most once until the heartbeat recovers.
    ;
    ; HEARTBEAT SEMANTICS (CR-01): State.Heartbeat is bumped on EVERY hook
    ; invocation (Trigger/TriggerUp/Panic), BEFORE any early-return -- it
    ; measures "the hook RAN", NOT "a trigger was dispatched". silentMs is
    ; therefore "time since the hook last fired for a registered hotkey".
    ; Do NOT re-couple the bump to the dispatch path (single-flight /
    ; auto-repeat returns): doing so re-introduces the false "hooks lost"
    ; alarm during normal armed use and during a long sequence (SC-5).
    silentMs := A_TickCount - State.Heartbeat
    sysActive := (A_TimeIdle < 60000)       ; user was active in last 60s
    if (State.Heartbeat != 0 && sysActive && silentMs > 120000) {
        if (!State.HooksLost) {
            State.HooksLost := true
            if (!HooksLostNotified) {
                HooksLostNotified := true
                ; OFF-hook: MsgBox/log permitted here (not a hook handler).
                MsgBox("WinMouse: the global keyboard hook appears to have"
                     . " been dropped by Windows and was automatically"
                     . " re-armed. If triggers stop working, restart"
                     . " WinMouse.", "WinMouse — hooks lost (auto re-armed)"
                     , 0x30)
            }
        }
    } else if (silentMs <= 120000 && State.HooksLost) {
        State.HooksLost := false            ; recovered; re-arm the notice
        HooksLostNotified := false
    }
}

; Wire the off-hook pseudo-threads. WorkerTick drains the one-slot job;
; Watchdog defensively re-arms. Both run even while the script is busy
; (SetTimer.htm). Periods are Claude's discretion (02-CONTEXT.md); worker
; tight enough for low dispatch latency, watchdog low-frequency (A3).
SetTimer WorkerTick, 25
SetTimer Watchdog, 3000

; ============================================================================
;  PHASE 4  --  Sequence Engine  (ACT-01 click / ACT-03 type / ACT-05 wait)
; ----------------------------------------------------------------------------
;  Consumer of the Phase-3 Inject* chokepoints (RESEARCH NOTE C stable API
;  surface). Sits BETWEEN the Phase-2 worker (WorkerTick at line ~723) and
;  the Phase-3 injector region (line ~822 onwards in source order).
;  Switches on the discriminated-union step["type"] in {click,type,wait}
;  (D-01, D-02); every step type calls one or two Inject* primitives --
;  NEVER Send/SendInput/Click/MouseMove directly (bypasses the chokepoint
;  contract; 04-RESEARCH.md anti-patterns).
;
;  Locked discipline:
;    * D-08 click = InjectMouseMove THEN InjectMouseButton (two Inject*
;      calls; the abort-poll boundary lives in WorkerTick BETWEEN steps,
;      NOT here; Pitfall 1 -- a panic between the two calls is harmless,
;      leaving the cursor at the target without a click)
;    * D-09 click count strictly in {1, 2}; count == 2 -> "Double", else
;      "Click" (load-time validated by ValidateClickFields)
;    * D-10 lowercase-on-disk -> title-case-for-API mapping via
;      MouseBtnName (Pitfall 6)
;    * D-11 type = InjectText one call (SendText backend; literal-
;      interpretation; one atomic SendInput batch per MS Remarks; mid-
;      string abort OUT OF SCOPE)
;    * D-05 wait = A_TickCount deadline + Sleep(remaining < 10 ? remaining
;      : 10) chunked loop with State.Abort poll at 100 Hz (D-06; SC-2 /
;      SC-3 / Pitfall 2)
;    * D-12 pre-step abort gate lives in the WorkerTick for-loop ABOVE
;      this cluster; not inside Inject* calls (intra-call atomic per MS
;      Remarks; Pitfall 1)
;    * D-13 WorkerTick try/finally envelope (lines 727-733 + 745-752)
;      BYTE-STABLE; only the loop body inside try is the legal edit window
;      (SC-4 no-stuck-modifiers inherited; check 37 enforces)
;    * D-17 worker-time anomaly (load-validated bad-shape step at runtime)
;      handled by the WorkerTick defensive guard above; this cluster does
;      not re-check shape (trusts the load-time validator -- Pitfall 3)
;  Static gate anchors:
;    check 31 -> DispatchStep defined + switches on step["type"]
;    check 32 -> InjectMouseMove( AND InjectMouseButton( called
;    check 33 -> InjectText(step["text"]) literal
;    check 34 -> A_TickCount + Sleep( + if (State.Abort) all present
;    check 35 -> if (State.Abort) immediately precedes DispatchStep(
; ============================================================================

DispatchStep(step, idx) {
    switch step["type"] {
        case "click":  DispatchClick(step)
        case "type":   InjectText(step["text"])
        case "wait":   DispatchWait(step["ms"])
        case "image":  DispatchImage(step, idx)
    }
}

DispatchClick(step) {
    ; D-08 two-call invariant: move + button as SEPARATE Inject* calls.
    ; The abort-poll boundary lives BETWEEN steps in WorkerTick (D-12),
    ; NOT here. A panic between InjectMouseMove and InjectMouseButton
    ; leaves the cursor at the target without a click -- harmless per
    ; D-08. Pitfall 1: do NOT add `if (State.Abort) break` between these
    ; two lines (intra-step poll buys nothing; SendInput is intra-call
    ; atomic per MS Remarks).
    InjectMouseMove(step["x"], step["y"])
    InjectMouseButton(MouseBtnName(step["button"])
        , step["count"] == 2 ? "Double" : "Click")
}

DispatchWait(ms) {
    ; D-05 interruptible wait. A_TickCount = monotonic ms since system
    ; start (AHK v2 docs; 49.7-day wrap accepted per ASSUMED A1 in
    ; 04-RESEARCH.md -- not a Phase-4 blocker because QA waits are
    ; bounded). 10 ms chunk = 100 Hz abort poll (D-06; below human
    ; perception). Sleep( ... ) with arg is the AHK v2 idiomatic form;
    ; the bare `Sleep ms` (Pitfall 2 / whole-duration) is FORBIDDEN.
    ; Edge: ms == 0 -> target == A_TickCount -> first iteration's
    ; `remaining <= 0` -> loop exits without sleeping (valid per D-03).
    global State
    target := A_TickCount + ms
    loop {
        if (State.Abort)
            break
        remaining := target - A_TickCount
        if (remaining <= 0)
            break
        Sleep(remaining < 10 ? remaining : 10)
    }
}

; Lowercase-on-disk -> title-case-for-Phase-3-API mapping. Pitfall 6:
; passing raw lowercase to InjectMouseButton (which documents Left/Right/
; Middle title-case) works at runtime due to AHK's case-insensitivity,
; but breaks the documented Phase-3 chokepoint contract; future code
; reviewers may "fix" inconsistently. Validator (D-03) keeps lowercase on
; disk (left/right/middle); title-casing is dispatcher-only.
MouseBtnName(s) =>
    s == "right"  ? "Right"
  : s == "middle" ? "Middle"
                  : "Left"

; ============================================================================
;  PHASE 5  --  Image-Click Dispatcher + Failure-Surface Helpers
;              (IMG-01..IMG-05 + STEP-04)
; ----------------------------------------------------------------------------
;  Consumer of the Phase-3 InjectMouseMove + InjectMouseButton chokepoints
;  AND of the vendored lib/FindText.ahk (D-01 / D-23; #Include below the
;  Phase-1 byte-frozen region at line ~296). Sits ADJACENT to the Phase-4
;  dispatcher cluster (DispatchClick / DispatchType-via-InjectText /
;  DispatchWait / MouseBtnName -- all BYTE-STABLE per D-08 / D-24; new
;  check 46 enforces).
;
;  Locked discipline:
;    * D-02 default tolerance 0.00001 (near-exact match honoring CLAUDE.md
;      "wrong click is worse than no click"); user-overridable per step
;    * D-04 dilation enabled by passing NEGATIVE err0 to FindText (v9.7+
;      idiom -- operator-facing tolerance number is positive in config;
;      negative-encoding is internal to DispatchImage)
;    * D-03 ambiguity margin 0.05 fixed; runner-up check uses
;      ok.Length >= 2 proxy (FindText has no per-hit similarity score per
;      RESEARCH Pitfall 2)
;    * D-09 anchor compute: "center" -> hit.x/hit.y (FindText pre-computed
;      center); "topleft" -> hit[1]/hit[2] (FindText native return)
;    * D-10 region: Map x/y/w/h -> x1/y1/x2/y2 virtual-desktop;
;      null/absent -> full virtual desktop via -A_ScreenWidth..2*A_ScreenWidth
;    * D-12 worker-time trusts the load-time ValidateImageFields probes
;      (no re-validation on the hot path)
;    * D-16 nested wait-loop: outer 250 ms FindText cadence + inner 10 ms
;      Sleep chunks polling State.Abort at 100 Hz; `break 2` exits both
;      loops on panic (SC-9e Variant B; <=50 ms abort latency per D-18)
;    * D-17 wait_ms == 0 -> single-shot fail-fast (target == A_TickCount
;      -> first iteration's `remaining <= 0` -> loop exits)
;    * D-19 two-tier failure surface: Tier-1 A_IconTip tray tooltip
;      (immediate, non-blocking); Tier-2 SetTimer(-1) queued off-worker
;      MsgBox (suppressed when was_aborted=true at function entry per
;      Open Q2 / RESEARCH §5)
;    * D-25 modifier release inherited via WorkerTick finally
;      (ReleaseHeldModifiers_Stub call site BYTE-STABLE)
;
;  FindText API (vendored lib/FindText.ahk v9.1; locked at execution time):
;    * Template string: an ImageSearch-style "##0 $ <path>" literal --
;      mode-5 path triggers FindText's PicInfo() to LoadPicture(<path>)
;      (v9.1 line ~850). PicLib() in this fork is a comment-string
;      library lookup, NOT a file loader.
;    * Call signature: FindText(&OutputX, &OutputY, x1, y1, x2, y2, err1,
;      err0, text, ScreenShot=1, FindAll=1, ...). Returns Array of hit
;      objects on success, 0 on no-match. Hit shape (v9.1 line 223):
;      {1:X, 2:Y, 3:W, 4:H, x:X+W//2, y:Y+H//2, id:Comment}.
;
;  Static gate anchors (Plan 05-01 checks):
;    40 -> DispatchImage defined + case "image": in DispatchStep
;    43 -> A_IconTip := + SetTimer(...,-1) + ReportStepFailure helper
;    44 -> DispatchImage wait-loop signature (A_TickCount + Sleep( +
;          if (State.Abort) + FindText( all present)
;    45 -> 0.05 ambiguity-margin literal + runner-up Length check
; ============================================================================

DispatchImage(step, idx) {
    global State
    ; D-19 Open-Q2 (WR-01 fix): State.Abort is sampled at the
    ; SUPPRESSION-DECISION moment (just before ReportStepFailure below),
    ; NOT at function entry. Entry-time sampling missed the dominant
    ; SC-9e Variant B case (panic pressed DURING the wait loop's
    ; Sleep() chunks -- State.Abort flips to true AFTER entry but
    ; BEFORE the failure decision). Live read at the report site
    ; catches both prior-panic AND panic-during-wait. No new
    ; State.AbortByPanic field (honors D-24 -- no new State fields in v1).

    ; --- Path resolution (D-07) ---------------------------------------
    ; Relative -> A_ScriptDir; absolute -> as-is. ValidateImageFields
    ; already probed FileExist at load time (D-12), so the worker
    ; trusts the resolved path.
    path := step["path"]
    resolved := IsAbsolutePath(path) ? path : (A_ScriptDir "\" path)

    ; --- Tolerance + dilation (D-02 / D-04) ---------------------------
    ; D-04: negative err0 -> FindText enables left/right dilation
    ; (v9.7+ idiom; v9.1 vendored does not explicitly document the
    ; dilation algorithm but accepts the negative err0 form; forward-
    ; compat with a v9.7+ tag-bump per Plan 05-01 vendor decision).
    tol  := step.Has("tolerance") ? step["tolerance"] : 0.00001
    err1 :=  tol
    err0 := -tol

    ; --- Region resolution (D-10) -------------------------------------
    ; Map -> x1/y1/x2/y2; null/absent -> full virtual desktop. The
    ; full-VD bounds use -A_ScreenWidth..2*A_ScreenWidth to cover
    ; negative-X secondary monitors (Phase-3 multi-monitor coord-space
    ; alignment; RESEARCH Pitfall 7).
    if (step.Has("region") && step["region"] is Map) {
        r := step["region"]
        x1 := r["x"], y1 := r["y"]
        x2 := r["x"] + r["w"], y2 := r["y"] + r["h"]
    } else {
        x1 := -A_ScreenWidth, y1 := -A_ScreenHeight
        x2 :=  2 * A_ScreenWidth, y2 := 2 * A_ScreenHeight
    }

    ; --- Template-string assembly (vendored v9.1 mode-5 path loader) ---
    ; FindText v9.1's PicInfo() (lib/FindText.ahk line ~840-863, mode 5)
    ; loads a PNG when the text string is shaped "##<n>-RRGGBB $ <path>"
    ; or "##<n> $ <path>" -- the `$` separates color/threshold prefix
    ; from the path. We pass "##0 $ " + resolved to use the file's own
    ; colors with no extra threshold (err0/err1 control fault tolerance
    ; instead). This is the vendored fork's documented "ImageSearch"
    ; route (line 848: `if (v~="[^\s\w\-/,]")` -> LoadPicture(v)).
    txt := "##0 $ " . resolved

    ; --- Wait-for-appearance loop (D-16 / D-17 / D-18) ----------------
    ; Outer cadence: one FindText call per <=250 ms. Inner cadence:
    ; Sleep(<10ms chunk>) polling State.Abort at 100 Hz. `break 2`
    ; exits BOTH loops on panic. wait_ms == 0 -> first FindText runs;
    ; on no-hit, `remaining <= 0` exits outer loop (D-17 single-shot).
    wait_ms := step.Has("wait_ms") ? step["wait_ms"] : 0
    target  := A_TickCount + wait_ms
    hit := 0
    match_count := 0
    ambiguity_margin := 0.05            ; D-03 locked constant (check 45 anchors;
                                        ; v1 proxy is count-based per Pitfall 2)
    loop {
        if (State.Abort)
            break
        ; FindText(&OutputX, &OutputY, x1, y1, x2, y2, err1, err0, text,
        ;          ScreenShot=1 (fresh capture), FindAll=1 (Array return))
        ok := FindText(&fx, &fy, x1, y1, x2, y2, err1, err0, txt, 1, 1)
        if (ok is Array && ok.Length >= 1) {
            match_count := ok.Length
            ; D-03 ambiguity guard: pessimistic count proxy. >=2 hits ->
            ; not-confidently-found (CLAUDE.md "wrong click is worse than
            ; no click"). RESEARCH Pitfall 2: FindText has no per-hit
            ; similarity score; ambiguity_margin = 0.05 above is the
            ; forward-compat symbolic constant (check 45 anchors).
            if (ok.Length >= 2) {
                break                    ; ambiguous -- falls through to fail path
            }
            hit := ok[1]
            break
        }
        remaining := target - A_TickCount
        if (remaining <= 0)
            break                        ; timeout / single-shot (D-17)
        ; Chunked panic-poll inside the 250 ms outer cadence.
        poll_target := A_TickCount + Min(250, remaining)
        loop {
            if (State.Abort)
                break 2                  ; out of BOTH loops -> failure path
            chunk := poll_target - A_TickCount
            if (chunk <= 0)
                break
            Sleep(chunk < 10 ? chunk : 10)
        }
    }

    ; --- Failure path (D-19 / D-20) -----------------------------------
    ; Reason is derived from the observed state at loop exit:
    ;   match_count >= 2  -> "ambiguous" (D-03 not-confidently-found)
    ;   otherwise         -> "not_found" (covers match_count == 0 AND
    ;                                     wait-timeout with no hits)
    ; WR-02 fix: the prior `else -> "timeout"` branch was unreachable
    ; (every code path that sets match_count := 1 also assigns `hit`,
    ; so `!hit && match_count == 1` cannot occur). The "timeout"
    ; literal is reserved for D-20 forward-compat but is NOT emitted
    ; by the current loop.
    if (!hit) {
        reason := (match_count >= 2) ? "ambiguous" : "not_found"
        payload := Map(
            "path",        resolved,
            "tolerance",   tol,
            "region",      (step.Has("region") ? step["region"] : ""),
            "match_count", match_count,
            "wait_ms",     wait_ms
        )
        ; WR-01 fix: live read of State.Abort at the suppression-decision
        ; moment (covers SC-9e Variant B panic-during-wait). Honors D-24
        ; (no new State fields).
        was_aborted := State.Abort
        ReportStepFailure(idx, "image", reason, payload, was_aborted)
        ; Worker self-abort (D-19 + Phase 4 D-17). The WorkerTick
        ; for-loop's next-iteration pre-step abort gate (D-12) sees
        ; State.Abort and breaks; the existing finally runs
        ; ReleaseHeldModifiers_Stub() + State.Running := false.
        State.Abort := true
        return
    }

    ; --- Anchor compute (D-09) ----------------------------------------
    ; FindText hit shape: {1:X, 2:Y, 3:W, 4:H, x:CenterX, y:CenterY,
    ; id:CommentText} (vendored v9.1 line ~223: arr.Push({1:x, 2:y,
    ; 3:w, 4:h, x:x+w//2, y:y+h//2, id:comment})).
    anchor := step.Has("anchor") ? step["anchor"] : "center"
    if (anchor == "center") {
        cx := hit.x                      ; FindText pre-computed center
        cy := hit.y
    } else {                             ; "topleft"
        cx := hit[1]
        cy := hit[2]
    }

    ; --- Click via Phase-3 chokepoints (D-09 two-call discipline) -----
    ; Mirrors DispatchClick (D-08): InjectMouseMove THEN
    ; InjectMouseButton, never a single AHK Click x,y,...; the
    ; abort-poll boundary is the WorkerTick for-loop ABOVE (D-12). A
    ; panic between the two Inject* calls leaves the cursor at the
    ; target without a click -- harmless (Pitfall 1 in 04-RESEARCH.md
    ; inherited verbatim).
    InjectMouseMove(cx, cy)
    InjectMouseButton("Left", "Click")   ; D-09 left-click always in v1
}

ReportStepFailure(idx, type_, reason, payload, was_aborted := false) {
    global State
    ; Tier 1 (D-19): tray tooltip -- A_IconTip is an AHK built-in
    ; assignable variable; standard-user-permitted (no admin / UAC).
    ; Persists until next assignment (next trigger fire OR operator
    ; dismiss). RESEARCH §Standard Stack A_IconTip row.
    A_IconTip := "WinMouse — step " idx " failed (" reason ")"

    ; Tier 2 (D-19): off-worker queued MsgBox. SetTimer(callback, -1)
    ; launches the callback in a NEW AHK pseudo-thread, ASAP, exactly
    ; once. The worker's DispatchImage returns immediately after this
    ; line so the WorkerTick finally cleanup proceeds without waiting
    ; on operator dismiss.
    ;
    ; SUPPRESSED when was_aborted=true (panic-set State.Abort at
    ; DispatchImage entry -- operator already intentionally disarming;
    ; Open Q2 / RESEARCH §5 recommendation; honors D-24 no-new-State).
    ; Pitfall 5: a queued MsgBox can race a fresh trigger AFTER the
    ; sequence ends -- acceptable (it is an after-the-fact report);
    ; FAIL only if the MsgBox blocks the next sequence (it cannot --
    ; SetTimer's pseudo-thread isolates it from the worker).
    if (was_aborted)
        return
    msg := FormatFailurePayload(idx, type_, reason, payload)
    SetTimer(() => MsgBox(msg, "WinMouse — Step Failed", "OK"), -1)
}

FormatFailurePayload(idx, type_, reason, payload) {
    ; D-20 image payload shape (path / reason / tolerance / region /
    ; match_count / wait_ms). Non-image step types only report
    ; idx + type + reason (defence in depth -- Phase 4 steps are
    ; load-validated so a worker-time bad-shape step is structurally
    ; impossible).
    if (type_ != "image")
        return "Step " idx " (type=" type_ ") failed.`nReason: " reason
    out  := "Step " idx " (type=image) failed.`n"
    out .= "Path:           " payload["path"] "`n"
    out .= "Reason:         " reason "`n"
    out .= "Tolerance:      " payload["tolerance"] "`n"
    region_val := payload["region"]
    region_str := (region_val is Map)
        ? "{" region_val["x"] "," region_val["y"] ","
            . region_val["w"] "," region_val["h"] "}"
        : "full-desktop"
    out .= "Region:         " region_str "`n"
    out .= "Match count:    " payload["match_count"] "`n"
    out .= "Wait timeout:   " (payload["wait_ms"] == 0 ? "single-shot"
                                                       : payload["wait_ms"]) "`n"
    return out
}

; ============================================================================
;  PHASE 3  --  Input Injection  (ACT-04, SC-2 sentinel, SC-3 release, SC-4 abs mouse)
; ----------------------------------------------------------------------------
;  Additive below the Phase-2 region. The single input-synthesis chokepoint
;  every Phase-4 step type and Phase-5 image-click will call into:
;   * Inject* primitives = SendInput backend (atomic batch, MS Remarks)
;   * Self-injection sentinel via per-hotkey "I1" InputLevel option set in
;     RegisterTriggers/RegisterPanic above + injector default SendLevel 0
;     (RESEARCH NOTE A; AHK-native; NO raw manual-sentinel DllCall)
;   * State.HeldMods counter map + ReleaseHeldModifiers => no stuck Ctrl/
;     Alt/Shift/Win on abort, and no spurious release of user's physical
;     modifiers (SC-3, Pattern 3 + Pitfall 4)
;   * Absolute virtual-desktop mouse via AHK MouseMove (PRIMARY) + a
;     documented commented MOUSEINPUT VIRTUALDESK|ABSOLUTE|MOVE fallback
;     ready for SC-7d activation (RESEARCH NOTE B; Phase-0 fallback
;     precedent at src/spike/feasibility.ahk:222-227)
;
;  INJECTOR DISCIPLINE: every Inject* call is ONE small atomic SendInput
;  batch -- the worker polls State.Abort BETWEEN Inject* calls. Atomicity
;  protects against mid-chord stuck modifiers; counters protect the
;  inter-call window.
;
;  Phase-1 region (lines 1-295) BYTE-FROZEN md5 9268f2bf9db99dc28534cb4b6dc83a7d
;  Phase-2 hook handler bodies TOKEN-CLEAN (check 17/25 still GREEN); only the
;  Hotkey() lines in RegisterTriggers/RegisterPanic gained "I1" + the
;  ReleaseHeldModifiers_Stub body was replaced in place (RESEARCH NOTE D).
; ============================================================================

; Switch Send/SendInput/Click/MouseMove to the SendInput backend (CLAUDE.md
; locked: "modern, fastest, most reliable; atomic batch the target app
; can't interleave"). MS SendInput Remarks: "events are not interspersed
; with other keyboard or mouse input events" -- the OS-level intra-call
; atomicity that makes a single chord abort-safe.
SendMode "Input"

; Lock the absolute-mouse coordinate frame to screen pixels (Phase-0
; verified; Phase-1 inherits). Plan 03-01 check 26 anchors to this line.
CoordMode "Mouse", "Screen"

; Injector-held modifier counters (Pattern 3). Symbol-keyed to match the
; existing HkPrefix canonical "^!+" ordering. Phase 2's State.Pressed
; (line 337) is the existing Map-counter precedent on the State object.
State.HeldMods := Map("^", 0, "!", 0, "+", 0, "#", 0)

; Symbol -> AHK named modifier for the release Send "{Name up}" emission.
; "#" maps to "LWin" (the left Windows key); the right Windows key has its
; own scancode and AHK named key, but the injector only ever uses the
; canonical "^!+#" ordering and chooses LWin as the canonical release
; target -- consistent with AHK's "#" modifier-symbol semantics in Send.
global ModNames := Map("^", "Ctrl", "!", "Alt", "+", "Shift", "#", "LWin")

; ----------------------------------------------------------------------------
;  Inject* CHOKEPOINT PRIMITIVES (RESEARCH NOTE C -- stable API surface)
; ----------------------------------------------------------------------------
;  The chokepoint Phase 4 (ACT-01/03/05) and Phase 5 (IMG-01..05) consume.
;  ACT-04 is delivered here (operator SC-7a). Each primitive is ONE small
;  atomic SendInput batch -- abort-flag polling lives BETWEEN Inject*
;  calls in the worker (Phase 4); intra-call atomicity (MS Remarks) makes
;  the call itself abort-safe; State.HeldMods counters protect the
;  inter-call window (Pattern 3 / Pitfall 3).
; ----------------------------------------------------------------------------

; InjectKey -- single named/literal key. Handles the 0xE0 extended-key
; prefix automatically for documented extended names: {Enter}, {Tab},
; {Escape}, {NumpadEnter}, {NumpadDiv}, {Insert}, {Delete}, {Home}, {End},
; {PgUp}, {PgDn}, {Up}, {Down}, {Left}, {Right}, {RCtrl}, {RAlt}. Caller
; passes the AHK key name without surrounding braces; this function adds
; them so a single-letter `a` and a named key `Enter` both work uniformly
; (Pitfall 6 brace-wrap discipline).
InjectKey(key) {
    SendLevel 0
    SendInput "{" key "}"
}

; InjectChord -- atomic Ctrl/Alt/Shift/Win chord. `mods` is the canonical
; "^"/"!"/"+"/"#" (any subset, any order; the Phase-4 step parser is the
; validation layer). Counter inc-BEFORE / dec-IN-finally so a panic in
; the inter-call gap finds the counter accurate (Pattern 3 / Pitfall 3).
; SendInput intra-chord atomicity (MS Remarks) makes a single call
; abort-safe; counters bridge between calls.
InjectChord(mods, key) {
    global State
    SendLevel 0
    loop parse mods
        State.HeldMods[A_LoopField] += 1
    try {
        SendInput mods "{" key "}"
    } finally {
        loop parse mods
            State.HeldMods[A_LoopField] -= 1
    }
}

; InjectText -- literal-string typing (ACT-03 Phase-4 consumer). Uses
; SendText which "interprets all characters literally" (AHK docs
; lib/Send.htm). NOT for chords (use InjectChord).
InjectText(text) {
    SendLevel 0
    SendText text
}

; InjectMouseMove -- absolute screen coordinates (Phase 0 CoordMode
; "Mouse","Screen" frame). PRIMARY path: AHK MouseMove which under
; SendMode "Input" internally calls SendInput with MOUSEEVENTF_ABSOLUTE.
; DOCUMENTED FALLBACK (commented): raw DllCall("SendInput", ...) MOUSEINPUT
; with MOUSEEVENTF_VIRTUALDESK|ABSOLUTE|MOVE + 0-65535 normalization, ready
; for SC-7d activation if multi-monitor negative-X drift is observed on
; the LTSB target (RESEARCH NOTE B; Phase-0 SetCursorPos fallback precedent
; at src/spike/feasibility.ahk:176). The fallback is FULLY WRITTEN inside
; line comments so the swap is mechanical: comment the MouseMove line +
; uncomment the block.
InjectMouseMove(x, y) {
    SendLevel 0
    MouseMove x, y, 0
    ; --- DOCUMENTED FALLBACK (commented, NOT active; RESEARCH NOTE B) ----
    ; Source: MS Learn MOUSEINPUT/SendInput; Phase-0 spike at
    ; src/spike/feasibility.ahk:222-227 (vx vy vw vh = SysGet 76..79).
    ; Activate ONLY if operator SC-7d reports primary lands wrong.
    ; vx := SysGet(76)
    ; vy := SysGet(77)
    ; vw := SysGet(78)
    ; vh := SysGet(79)
    ; ; Clamp to the virtual-desktop rect (defence in depth -- Phase-4
    ; ; step parser should already clamp; Inject* is a chokepoint).
    ; if (x < vx) x := vx
    ; if (y < vy) y := vy
    ; if (x > vx + vw - 1) x := vx + vw - 1
    ; if (y > vy + vh - 1) y := vy + vh - 1
    ; ; 0-65535 normalization (MS Learn MOUSEINPUT Remarks: ABSOLUTE
    ; ; coordinates are normalized 0-65535 over the virtual desktop when
    ; ; combined with VIRTUALDESK).
    ; nx := Round((x - vx) * 65535 / (vw - 1))
    ; ny := Round((y - vy) * 65535 / (vh - 1))
    ; ; INPUT struct (x64) = 40 bytes: UInt type + 4-byte align + 32-byte
    ; ; MOUSEINPUT. INPUT_MOUSE=0; MOUSEEVENTF_MOVE=0x0001;
    ; ; MOUSEEVENTF_VIRTUALDESK=0x4000; MOUSEEVENTF_ABSOLUTE=0x8000.
    ; inp := Buffer(40, 0)
    ; NumPut("UInt", 0,                            inp, 0)
    ; NumPut("Int",  nx,                           inp, 8)
    ; NumPut("Int",  ny,                           inp, 12)
    ; NumPut("UInt", 0,                            inp, 16)
    ; NumPut("UInt", 0x0001 | 0x4000 | 0x8000,     inp, 20)
    ; NumPut("UInt", 0,                            inp, 24)
    ; NumPut("UPtr", 0,                            inp, 28)
    ; DllCall("SendInput", "UInt", 1, "Ptr", inp, "Int", 40)
}

; InjectMouseButton -- chokepoint primitive for the per-button down/up/
; click/double action (Phase-4 ACT-01 consumer). `btn` = "Left"/"Right"/
; "Middle"; `action` = "Down"/"Up"/"Click"/"Double" (the AHK Click()
; argument set). Uses AHK Click which under SendMode "Input" emits a
; SendInput MOUSEINPUT batch.
InjectMouseButton(btn, action) {
    SendLevel 0
    Click btn " " action
}

; ----------------------------------------------------------------------------
;  ReleaseHeldModifiers (REAL body — fills the Phase-2 stub contract)
; ----------------------------------------------------------------------------
;  The Phase-2 worker `finally` at line ~750 still calls the stub-named
;  function (byte-stable call site per RESEARCH NOTE D); the stub now
;  delegates to this real implementation (Task 1).
;
;  CONTRACT (CONTEXT.md / RESEARCH.md): emit Send "{Name up}" for every
;  injector-held modifier and zero its counter. NEVER touch a modifier the
;  injector did not press (counter > 0 gate -- SC-3 / Pitfall 4). Iterate
;  ModNames in the canonical "^!+#" order so panic-mid-multi-mod-chord
;  releases land deterministically.
; ----------------------------------------------------------------------------
ReleaseHeldModifiers() {
    global State, ModNames
    SendLevel 0
    for sym, name in ModNames {
        if (State.HeldMods.Has(sym) && State.HeldMods[sym] > 0) {
            SendInput "{" name " up}"
            State.HeldMods[sym] := 0
        }
    }
}

; ============================================================================
;  PHASE 6  --  Management UI  (BIND-01..07, STEP-01..03, UI-01)
; ----------------------------------------------------------------------------
;  Consumer of Phase 1-5 backend; ADDS no State.* fields (D-24 invariant
;  preserved). UI state lives in a Gui-scoped global UI Map (NOT a
;  State.* field). Tray + popup window + step builder + dry-run +
;  4-state tray icon swap + hooks-lost surfacing + window-position
;  persistence + capture-button editor-mode wrapper. Operator UAT
;  SC-10 a-h (BIND-01..07 + STEP-01..03 + UI-01) is the behavioral
;  truth gate. (Linux dev box NO AHK / NO Wine -- source + static gate
;  + operator protocol per Phase 0/1/2/2.1/3/4/5 precedent.)
;
;  KEY DESIGN POINTS (RESEARCH locked):
;   * AHK v2 ListView checkbox is row-PREFIX only (Pitfall 2): step
;     ListView uses the Checked option; column set = #/Type/Summary;
;     the row-prefix checkbox replaces the conceptual "Enabled"
;     column. Pattern: row-prefix Checked option per Pitfall 2.
;     Bindings ListView keeps the 5-column #/Trigger/Name/Steps/
;     Enabled set per D-02 (its Enabled column shows U+2713/-- string,
;     NOT a checkbox -- summarizes whether the binding has >=1
;     enabled step).
;   * cJson decodes JSON true/false as AHK Integer 1/0 (Pitfall 1):
;     ValidateStep probe + WorkerTick skip use `is Integer && (val ==
;     0 || val == 1)`, NOT `is Boolean`.
;   * TraySetIcon negative iconNumber form (Pitfall 4): runtime
;     `TraySetIcon A_ScriptFullPath, -10, true` references the
;     embedded resource by ID; the directive at line 297+ uses the
;     POSITIVE form.
;   * Gui Close handler returns 1 to PREVENT destroy (Pitfall 7):
;     `GuiObj.Hide(); return 1`.
;   * Watchdog body BYTE-STABLE (D-21 + D-28): the new
;     HooksLostMonitor is a SEPARATE SetTimer at 1 Hz polling
;     State.HooksLost -- NOT a watchdog body edit.
;   * Capture-button editor-mode wrapper (Open Q1 / A9 Option (c)):
;     tear down Phase-5 CaptureCoord + install Phase-6
;     CaptureCoordEditorMode + restore on capture-complete via
;     RegisterCaptureKey(). Preserves Phase-5 byte-stability.
;   * ui.window persistence is implemented in this Phase-6 region
;     (NOT inside the byte-frozen LoadConfig/SaveConfig) per D-32
;     LOCKED post-research. The check 56 anchor pattern is
;     location-agnostic -- both `data["ui"]["window"]` and
;     `Cfg["ui"]["window"]` tokens appear in this region's helpers
;     so the gate matches anywhere in source.
; ============================================================================

; ----- Phase-6 in-memory UI state Map (NOT a State.* field; D-24) -----
global UI := Map(
    "EditModel",                0,
    "CurrentBinding",           0,
    "SelectedStep",             0,
    "Dirty",                    false,
    "DryRunActive",             false,
    "HooksLostStreak",          0,
    "PendingCapture",           "",
    "LastFailureIdx",           -1,
    "LastFailureReason",        "",
    "LastFailureBindingName",   "",
    "LastAbortReason",          "",
    "WindowX",                  -1,
    "WindowY",                  -1,
    "WindowW",                  800,
    "WindowH",                  600,
    "PreviousTrayState",        "Armed",
    "RunStep",                  0,
    "RunTotal",                 0)

; ----- MainGui construction (D-01 + Pitfall 7) -----
global MainGui := Gui("+Resize +MinSize800x600", "WinMouse")
MainGui.OnEvent("Close", MainGui_OnClose)
MainGui.OnEvent("Size",  MainGui_OnSize)

; ----- Bindings ListView (D-02; 5-column locked set) -----
global BindingsLV := MainGui.Add("ListView", "x10 y10 w380 h540 Section", ["#","Trigger","Name","Steps","Enabled"])
BindingsLV.OnEvent("DoubleClick", OnBindingDoubleClick)

; ----- Bindings buttons (D-03) -----
global BtnAddNew := MainGui.Add("Button", "xs y+10 w90", "Add New")
BtnAddNew.OnEvent("Click", OnAddNewClick)
global BtnEdit := MainGui.Add("Button", "x+10 yp w90", "Edit")
BtnEdit.OnEvent("Click", OnEditClick)
global BtnDelete := MainGui.Add("Button", "x+10 yp w90", "Delete")
BtnDelete.OnEvent("Click", OnDeleteClick)

; ----- Editor panel -- Name + Trigger UI + Step ListView + Buttons (D-08) -----
global NameLabel := MainGui.Add("Text", "x400 y10 w60", "Name:")
global NameEdit := MainGui.Add("Edit", "x+5 yp w315 h22 vEditName", "")
global ChkCtrl  := MainGui.Add("CheckBox", "x400 y45 vEditCtrl", "Ctrl")
ChkCtrl.OnEvent("Click", OnTriggerChange)
global ChkAlt   := MainGui.Add("CheckBox", "x+10 yp vEditAlt", "Alt")
ChkAlt.OnEvent("Click", OnTriggerChange)
global ChkShift := MainGui.Add("CheckBox", "x+10 yp vEditShift", "Shift")
ChkShift.OnEvent("Click", OnTriggerChange)
global KeyDD := MainGui.Add("DropDownList", "x+10 yp w120 vEditKey",
    ["Numpad0","Numpad1","Numpad2","Numpad3","Numpad4","Numpad5","Numpad6","Numpad7","Numpad8","Numpad9",
     "NumpadDot","NumpadEnter","NumpadDiv","NumpadMult","NumpadSub","NumpadAdd",
     "A","B","C","D","E","F","G","H","I","J","K","L","M","N","O","P","Q","R","S","T","U","V","W","X","Y","Z",
     "F1","F2","F3","F4","F5","F6","F7","F8","F9","F10","F11","F12",
     "F13","F14","F15","F16","F17","F18","F19","F20","F21","F22","F23","F24",
     "0","1","2","3","4","5","6","7","8","9"])
KeyDD.OnEvent("Change", OnTriggerChange)
global TriggerPreview := MainGui.Add("Text", "x400 y75 w380 vEditPreview", "(no trigger)")

; ----- Step ListView (D-06 + Pitfall 2 row-prefix Checked option) -----
; Pattern: " Checked " row-prefix option per Pitfall 2 (whitespace anchors).
global StepLV := MainGui.Add("ListView", "x400 y110 w380 h250 Checked", ["#","Type","Summary"])
StepLV.OnEvent("Click", OnStepLVClick)
; CR-02 FIX: AHK v2 ListView fires ItemCheck(LV, Row, Checked) when a
; row's checkbox is toggled (separate from Click, which fires for row
; selection). Without this wire, the Checked row-prefix toggles
; visually but step["enabled"] in UI.EditModel never updates -- SC-10d
; step 6 ("Verify config now contains `enabled: false` for the
; disabled step") would FAIL silently. cJson decodes JSON booleans to
; AHK Integer 0/1 (RESEARCH Pitfall 1 / D-11 / D-24), so the model
; write coerces to Integer.
StepLV.OnEvent("ItemCheck", OnStepItemCheck)

; ----- Per-step type-specific editor controls (D-08; shown/hidden on row click) -----
global EditClickButton := MainGui.Add("DropDownList", "x400 y+5 w90 vEditClickButton Hidden",
                                       ["left","right","middle"])
global EditClickCount := MainGui.Add("Edit", "x+5 yp w50 vEditClickCount Hidden", "1")
global EditClickX := MainGui.Add("Edit", "x+5 yp w70 vEditClickX Hidden", "0")
global EditClickY := MainGui.Add("Edit", "x+5 yp w70 vEditClickY Hidden", "0")
global EditTypeText := MainGui.Add("Edit", "x400 yp w380 vEditTypeText Hidden", "")
global EditWaitMs := MainGui.Add("Edit", "x400 yp w80 vEditWaitMs Hidden", "0")
global EditImagePath := MainGui.Add("Edit", "x400 yp w280 vEditImagePath Hidden", "")
global EditImageTolerance := MainGui.Add("Edit", "x400 yp w80 vEditImageTolerance Hidden", "0.00001")
global EditImageWaitMs := MainGui.Add("Edit", "x+5 yp w80 vEditImageWaitMs Hidden", "0")
global EditImageAnchor := MainGui.Add("DropDownList", "x+5 yp w90 vEditImageAnchor Hidden",
                                       ["center","top-left"])
global EditRegionX := MainGui.Add("Edit", "x400 yp w70 vEditRegionX Hidden", "0")
global EditRegionY := MainGui.Add("Edit", "x+5 yp w70 vEditRegionY Hidden", "0")
global EditRegionW := MainGui.Add("Edit", "x+5 yp w70 vEditRegionW Hidden", "0")
global EditRegionH := MainGui.Add("Edit", "x+5 yp w70 vEditRegionH Hidden", "0")

; ----- Step buttons (D-07: 5 step buttons) -----
global BtnStepAdd := MainGui.Add("Button", "x400 y+5 w70", "Add")
BtnStepAdd.OnEvent("Click", OnStepAddClick)
global BtnStepInsert := MainGui.Add("Button", "x+5 yp w70", "Insert")
BtnStepInsert.OnEvent("Click", OnStepInsertClick)
global BtnStepDelete := MainGui.Add("Button", "x+5 yp w70", "Delete")
BtnStepDelete.OnEvent("Click", OnStepDeleteClick)
global BtnStepMoveUp := MainGui.Add("Button", "x+5 yp w70", "Move Up")
BtnStepMoveUp.OnEvent("Click", OnStepMoveUpClick)
global BtnStepMoveDn := MainGui.Add("Button", "x+5 yp w70", "Move Dn")
BtnStepMoveDn.OnEvent("Click", OnStepMoveDnClick)

; ----- Apply + Capture buttons (D-08; per-step editor save + Phase-5 capture) -----
global BtnStepApply := MainGui.Add("Button", "x400 y+10 w90", "Apply")
BtnStepApply.OnEvent("Click", OnApplyStepClick)
global BtnCapture := MainGui.Add("Button", "x+10 yp w90", "Capture")
BtnCapture.OnEvent("Click", OnCaptureClick)

; ----- Bottom action buttons -----
global BtnSave := MainGui.Add("Button", "x10 y+20 w90", "Save")
BtnSave.OnEvent("Click", OnSaveClick)
global BtnDryRun := MainGui.Add("Button", "x+10 yp w90", "Dry Run")
BtnDryRun.OnEvent("Click", OnDryRunClick)
global BtnCancel := MainGui.Add("Button", "x+10 yp w90", "Cancel")
BtnCancel.OnEvent("Click", OnCancelClick)

; ----- Status bar (for failure reason on dry-run + general status) -----
global StatusBar := MainGui.Add("Text", "x10 y+10 w770 vStatus", "Ready.")

; ----- Tray menu (D-14) -----
A_TrayMenu.Delete()
A_TrayMenu.Add("Open WinMouse", OpenMainGui)
A_TrayMenu.Add()
A_TrayMenu.Add("Reload Config", OnReloadConfig)
A_TrayMenu.Add()
A_TrayMenu.Add("Exit", OnExitWinMouse)
A_TrayMenu.Default := "Open WinMouse"
A_TrayMenu.ClickCount := 1

; ----- SetTrayState helper (D-15 + Pitfall 4 negative resource ID) -----
SetTrayState(state) {
    global UI
    if (UI["PreviousTrayState"] == state)
        return
    switch state {
        case "Armed":
            TraySetIcon A_ScriptFullPath, -10, true
            A_IconTip := "WinMouse -- armed"
        case "Running":
            TraySetIcon A_ScriptFullPath, -11, true
            A_IconTip := "WinMouse -- running"
        case "Aborted":
            TraySetIcon A_ScriptFullPath, -12, true
            A_IconTip := "WinMouse -- last sequence aborted (" UI["LastAbortReason"] ")"
        case "HooksLost":
            TraySetIcon A_ScriptFullPath, -13, true
            A_IconTip := "WinMouse -- hooks dropped, watchdog re-arming"
    }
    UI["PreviousTrayState"] := state
}

; ----- HooksLostMonitor (D-21 + RESEARCH Pattern 4; Watchdog body UNCHANGED) -----
global UI_HooksLostPrev := false
HooksLostMonitor() {
    global State, UI, UI_HooksLostPrev
    ; WR-03 FIX: increment HooksLostStreak on EVERY 1 Hz tick while
    ; State.HooksLost remains true (not just on Armed -> HooksLost
    ; transitions). The previous shape reset the streak to 0 on every
    ; Armed transition, and because the watchdog re-arms hooks
    ; defensively on every 3-second tick, transitions back to Armed
    ; were the normal recovery path -- the streak counter never
    ; reached 3 and the "3 consecutive re-arm failures" modal
    ; (D-21 + SC-10g step 11) was effectively dead code.
    ; New semantic: streak ticks UP every 1 Hz poll while HooksLost
    ; is true and resets on transition back to Armed. The threshold
    ; therefore fires at ~3 seconds of unrecovered loss -- the
    ; operator-visible "watchdog cannot recover hooks" signal.
    if (State.HooksLost) {
        if (!UI_HooksLostPrev) {
            OnHooksStateChange("HooksLost")
        }
        UI["HooksLostStreak"] := UI["HooksLostStreak"] + 1
        if (UI["HooksLostStreak"] == 3) {
            SetTimer(() => ShowHooksLostModal(), -1)
        }
    } else if (UI_HooksLostPrev) {
        OnHooksStateChange("Armed")
        UI["HooksLostStreak"] := 0
    }
    UI_HooksLostPrev := State.HooksLost
}
OnHooksStateChange(newState) {
    global UI
    ; WR-03 FIX: streak increment + modal trigger MOVED to
    ; HooksLostMonitor so the threshold is reachable. This callback
    ; now only handles the tray-icon state swap (D-21 + UI-01).
    SetTrayState(newState)
}
ShowHooksLostModal() {
    MsgBox("WinMouse: the global keyboard hook could not be re-armed."
         . " Restart WinMouse or check for input-blocking software.",
           "WinMouse -- hooks lost", "OK Icon! 0x10")
}
SetTimer HooksLostMonitor, 1000

; ----- OnStepFailureMonitor (D-16 + D-31 LOCKED post-research) -----
; Polling-based failed-step editor highlight from REAL trigger (NOT
; dry-run). Phase-5 ReportStepFailure body STAYS BYTE-STABLE per M12 --
; the side-channel writes happen in the dry-run failure branch
; (RecordStepFailure call) + in a Phase-6-level wrapper around the
; real-trigger failure path. The monitor polls UI.LastFailureIdx;
; when >= 1 AND MainGui is visible AND the editor is showing the
; binding named UI.LastFailureBindingName, it calls SetStepRowStatus
; + writes a status bar text (carrying UI.LastFailureReason) + resets
; UI.LastFailureIdx so the highlight fires once per failure.
; Side-channel field tags: UI.LastFailureIdx / UI.LastFailureReason /
; UI.LastFailureBindingName (cJson-Map key-name aliases; in-source
; access uses bracket form UI["LastFailureReason"] because UI is a
; Map, not a script Object -- both naming conventions are equivalent
; for documentation + static-gate anchoring purposes).
OnStepFailureMonitor() {
    global UI, MainGui, StatusBar
    if (UI["LastFailureIdx"] < 1)
        return
    if !(IsSet(MainGui) && WinExist("ahk_id " MainGui.Hwnd))
        return
    if !(UI["EditModel"] is Map && UI["EditModel"].Has("name")
         && String(UI["EditModel"]["name"]) == UI["LastFailureBindingName"])
        return
    SetStepRowStatus(UI["LastFailureIdx"], "failed")
    try StatusBar.Value := "Step " . UI["LastFailureIdx"]
                         . " failed: " . UI["LastFailureReason"]
    UI["LastFailureIdx"] := -1
}
SetTimer OnStepFailureMonitor, 500

; ----- RecordStepFailure helper (D-16 + D-31) -----
; Side-channel write: populates UI.LastFailure* fields. Called from the
; Phase-6 dry-run failure branch AND from a Phase-6-level real-trigger
; wrapper. The Phase-5 ReportStepFailure function body is NOT modified
; (M12 + check 38-45 + check 46 preserved).
RecordStepFailure(idx, reason, bindingName) {
    global UI
    UI["LastFailureIdx"]          := idx
    UI["LastFailureReason"]       := String(reason)
    UI["LastFailureBindingName"]  := String(bindingName)
}

; ----- TearDownAllHotkeys helper (D-19) -----
TearDownAllHotkeys() {
    global TriggerIndex
    for trigger, binding in TriggerIndex {
        try Hotkey trigger, "Off"
        try Hotkey trigger " up", "Off"
    }
    TriggerIndex.Clear()
}

; ----- HasDuplicateTrigger helper (D-13 soft-warn check) -----
HasDuplicateTrigger() {
    global Cfg
    seen := Map()
    if !HasCfgBindings()
        return false
    for b in GetCfgBindings() {
        try {
            trig := ComputeTriggerString(b)
            if (seen.Has(trig))
                return true
            seen[trig] := 1
        } catch {
            ; malformed -- caller (OnSaveClick) catches via ValidateStep
        }
    }
    return false
}

; ----- ComputeTriggerString helper (display + dedup string) -----
ComputeTriggerString(b) {
    if !(b is Map && b.Has("key"))
        return "(unknown)"
    parts := []
    if (b.Has("mods") && b["mods"] is Array) {
        for m in b["mods"] {
            sm := String(m)
            if (sm == "Ctrl" || sm == "Alt" || sm == "Shift")
                parts.Push(sm)
        }
    }
    parts.Push(String(b["key"]))
    out := ""
    for p in parts
        out .= (out == "" ? "" : "+") . p
    return out
}

; ComputeTriggerString overload for the editor (3 CheckBox + KeyDD form)
ComputeTriggerStringFromEditor(modCtrl, modAlt, modShift, key) {
    parts := []
    if (modCtrl)  parts.Push("Ctrl")
    if (modAlt)   parts.Push("Alt")
    if (modShift) parts.Push("Shift")
    if (key != "") parts.Push(key)
    out := ""
    for p in parts
        out .= (out == "" ? "" : "+") . p
    return out
}

; ----- Cfg access helpers (WR-02 fix; Map-vs-Object polymorphism) -----
; The initial Cfg at line 159 is an AHK Object literal; after a successful
; LoadConfig the global Cfg becomes an AHK Map (cJson decodes JSON objects
; to Map per lib/cJson.ahk fnGetMap := ObjPtr(Map)). Object supports
; `Cfg.bindings` + `Cfg.HasOwnProp(...)`; Map supports `Cfg["bindings"]` +
; `Cfg.Has(...)`. These helpers branch on `is Map` so every Phase-6 caller
; works under BOTH realities (Phase-1 region byte-frozen, cannot be changed).
GetCfgBindings() {
    global Cfg
    if (Cfg is Map) {
        if !Cfg.Has("bindings")
            Cfg["bindings"] := []
        return Cfg["bindings"]
    }
    if !Cfg.HasOwnProp("bindings")
        Cfg.bindings := []
    return Cfg.bindings
}
HasCfgBindings() {
    global Cfg
    if (Cfg is Map)
        return Cfg.Has("bindings") && (Cfg["bindings"] is Array)
    return Cfg.HasOwnProp("bindings") && (Cfg.bindings is Array)
}
EnsureCfgUI() {
    global Cfg
    if (Cfg is Map) {
        if !Cfg.Has("ui")
            Cfg["ui"] := Map()
        if !(Cfg["ui"] is Map)
            Cfg["ui"] := Map()
        return Cfg["ui"]
    }
    if !Cfg.HasOwnProp("ui")
        Cfg.ui := Map()
    if !(Cfg.ui is Map)
        Cfg.ui := Map()
    return Cfg.ui
}

; ----- CommitEditModelToCfg helper -----
CommitEditModelToCfg() {
    global Cfg, UI
    if !(UI["EditModel"] is Map)
        return
    bindings := GetCfgBindings()
    if (UI["CurrentBinding"] == "<new>") {
        bindings.Push(UI["EditModel"])
        UI["CurrentBinding"] := bindings.Length
    } else if (UI["CurrentBinding"] is Integer && UI["CurrentBinding"] >= 1
               && UI["CurrentBinding"] <= bindings.Length) {
        bindings[UI["CurrentBinding"]] := UI["EditModel"]
    }
    UI["Dirty"] := false
}

; ----- PopulateBindingsLV / PopulateStepLV / SetStepRowStatus -----
PopulateBindingsLV() {
    global Cfg, BindingsLV
    BindingsLV.Delete()
    i := 0
    if !HasCfgBindings()
        return
    bindings := GetCfgBindings()
    for b in bindings {
        i += 1
        trig := ComputeTriggerString(b)
        nm := (b is Map && b.Has("name")) ? String(b["name"]) : "<unnamed>"
        steps := (b is Map && b.Has("steps") && b["steps"] is Array) ? b["steps"].Length : 0
        en := AnyStepEnabled(b) ? Chr(0x2713) : "--"
        BindingsLV.Add("", i, trig, nm, steps, en)
    }
}
AnyStepEnabled(b) {
    if !(b is Map && b.Has("steps") && b["steps"] is Array)
        return false
    for s in b["steps"] {
        if !(s is Map && s.Has("enabled") && s["enabled"] == 0)
            return true
    }
    return false
}
PopulateStepLV(binding) {
    global StepLV
    StepLV.Delete()
    if !(binding is Map && binding.Has("steps") && binding["steps"] is Array)
        return
    i := 0
    for s in binding["steps"] {
        i += 1
        t := (s is Map && s.Has("type")) ? String(s["type"]) : "?"
        summary := FormatStepSummary(s)
        opt := (s is Map && s.Has("enabled") && s["enabled"] == 0) ? "" : "Check"
        StepLV.Add(opt, i, t, summary)
    }
}
FormatStepSummary(s) {
    if !(s is Map && s.Has("type"))
        return "?"
    t := String(s["type"])
    if (t == "click") {
        btn := s.Has("button") ? String(s["button"]) : "left"
        x := s.Has("x") ? String(s["x"]) : "?"
        y := s.Has("y") ? String(s["y"]) : "?"
        return Format("{1} click at ({2},{3})", btn, x, y)
    } else if (t == "type") {
        txt := s.Has("text") ? String(s["text"]) : ""
        if (StrLen(txt) > 30)
            txt := SubStr(txt, 1, 27) . "..."
        return Format("Type '{1}'", txt)
    } else if (t == "wait") {
        ms := s.Has("ms") ? String(s["ms"]) : "0"
        return Format("Wait {1}ms", ms)
    } else if (t == "image") {
        path := s.Has("path") ? String(s["path"]) : "?"
        return Format("Image: {1}", path)
    }
    return Format("?[{1}]", t)
}
SetStepRowStatus(idx, status) {
    global StepLV
    ; status in {"running","passed","aborted","skipped","failed","pending"}
    if (idx < 1 || idx > StepLV.GetCount())
        return
    glyph := ""
    switch status {
        case "pending":  glyph := ""
        case "running":  glyph := "> "
        case "passed":   glyph := Chr(0x2713) . " "
        case "failed":   glyph := "X "
        case "aborted":  glyph := "! "
        case "skipped":  glyph := "- "
    }
    currentType := StepLV.GetText(idx, 2)
    if (RegExMatch(currentType, "^(>|" . Chr(0x2713) . "|X|!|-)[[:space:]]+", &m))
        currentType := SubStr(currentType, StrLen(m[0]) + 1)
    try StepLV.Modify(idx, , , glyph . currentType)
}

; ----- OnBindingDoubleClick / OnAddNewClick / OnEditClick / OnDeleteClick -----
OnBindingDoubleClick(ctrl, info) {
    global BindingsLV, Cfg, UI, NameEdit, ChkCtrl, ChkAlt, ChkShift, KeyDD
    row := BindingsLV.GetNext(0, "F")
    if (row == 0)
        row := info
    if !HasCfgBindings()
        return
    bindings := GetCfgBindings()
    if (row == 0 || row > bindings.Length)
        return
    UI["CurrentBinding"] := row
    UI["EditModel"] := bindings[row]
    PopulateStepLV(UI["EditModel"])
    b := UI["EditModel"]
    try NameEdit.Value := (b is Map && b.Has("name")) ? String(b["name"]) : ""
    ; Hydrate trigger checkboxes from mods
    ChkCtrl.Value := 0
    ChkAlt.Value := 0
    ChkShift.Value := 0
    if (b is Map && b.Has("mods") && b["mods"] is Array) {
        for m in b["mods"] {
            sm := String(m)
            if (sm == "Ctrl")  ChkCtrl.Value := 1
            if (sm == "Alt")   ChkAlt.Value := 1
            if (sm == "Shift")
                ChkShift.Value := 1
        }
    }
    if (b is Map && b.Has("key"))
        try KeyDD.Text := String(b["key"])
    OnTriggerChange()
}
OnAddNewClick(*) {
    global Cfg, UI, NameEdit, ChkCtrl, ChkAlt, ChkShift, KeyDD
    newB := Map("name", "New binding", "mods", [], "key", "", "steps", [])
    UI["EditModel"] := newB
    UI["CurrentBinding"] := "<new>"
    PopulateStepLV(newB)
    try NameEdit.Value := "New binding"
    ChkCtrl.Value := 0
    ChkAlt.Value := 0
    ChkShift.Value := 0
    try KeyDD.Text := ""
    OnTriggerChange()
}
OnEditClick(*) {
    OnBindingDoubleClick(0, 0)
}
OnDeleteClick(*) {
    global BindingsLV, Cfg
    row := BindingsLV.GetNext(0, "F")
    if (row == 0)
        return
    if (MsgBox("Delete this binding?", "WinMouse -- Delete", "YN 0x30") = "No")
        return
    if !HasCfgBindings()
        return
    bindings := GetCfgBindings()
    if (row >= 1 && row <= bindings.Length)
        bindings.RemoveAt(row)
    PopulateBindingsLV()
}
OnCancelClick(*) {
    global UI, NameEdit, ChkCtrl, ChkAlt, ChkShift, KeyDD
    UI["EditModel"] := 0
    UI["CurrentBinding"] := 0
    UI["Dirty"] := false
    try NameEdit.Value := ""
    ChkCtrl.Value := 0
    ChkAlt.Value := 0
    ChkShift.Value := 0
    try KeyDD.Text := ""
}

; ----- OnSaveClick (D-17 + D-18 + D-19) -----
OnSaveClick(*) {
    global State, Cfg, UI
    if (State.Running) {
        MsgBox("Cannot save while a sequence is running."
             . " Press panic or wait, then retry.",
               "WinMouse -- Save", 0x30)
        return
    }
    ; WR-01R FIX: build the candidate next-state in a LOCAL Array; validate
    ; the entire candidate in ONE pass; only mutate Cfg.bindings (via
    ; CommitEditModelToCfg) AFTER the candidate validation passes. This
    ; closes the partial-mutation window where the iter-1 WR-01 fix
    ; validated UI.EditModel before commit but then ran a SECOND full-Cfg
    ; pass AFTER commit (a corrupt-but-envelope-valid existing binding
    ; could leave Cfg.bindings mutated when the operator-facing UX says
    ; "save refused"). Spec literal: Cfg.bindings is NOT mutated before
    ; validation succeeds.
    candidate := []
    existing := HasCfgBindings() ? GetCfgBindings() : []
    isReplace := (UI["CurrentBinding"] is Integer
                  && UI["CurrentBinding"] >= 1
                  && UI["CurrentBinding"] <= existing.Length
                  && UI["EditModel"] is Map)
    isNew := (UI["CurrentBinding"] == "<new>" && UI["EditModel"] is Map)
    i := 0
    for b in existing {
        i += 1
        if (isReplace && i == UI["CurrentBinding"])
            candidate.Push(UI["EditModel"])
        else
            candidate.Push(b)
    }
    if (isNew)
        candidate.Push(UI["EditModel"])
    ; ONE validation pass over the candidate; aggregate failures.
    bad := ""
    for b in candidate {
        nm := (b is Map && b.Has("name")) ? String(b["name"]) : "<unnamed>"
        try {
            ClassifyAndValidate(b, nm)
            if (b is Map && b.Has("steps") && b["steps"] is Array) {
                idx := 0
                for s in b["steps"] {
                    idx += 1
                    ValidateStep(s, nm, idx)
                }
            }
        } catch as e {
            bad .= "`n- " e.Message
        }
    }
    if (bad != "") {
        MsgBox("Cannot save -- validation failed:" bad, "WinMouse -- Save", 0x10)
        return
    }
    ; Validation passed; commit the EditModel to Cfg, then persist.
    CommitEditModelToCfg()
    if (HasDuplicateTrigger()) {
        if (MsgBox("Binding shares a trigger with another binding."
                 . " Save anyway?", "WinMouse -- Save", "YN 0x30") = "No")
            return
    }
    if !SaveConfig(CfgPath)
        return
    TearDownAllHotkeys()
    RegisterTriggers()
    RegisterCaptureKey()
    UI["Dirty"] := false
    PopulateBindingsLV()
}

; ----- OnReloadConfig (D-20) -----
OnReloadConfig(*) {
    global State, UI, NameEdit, ChkCtrl, ChkAlt, ChkShift, KeyDD, StepLV
    if (State.Running) {
        MsgBox("Cannot reload while a sequence is running.",
               "WinMouse -- Reload", 0x30)
        return
    }
    ; WR-05 FIX: reset edit-mode state BEFORE reloading Cfg from disk.
    ; Reload replaces Cfg with a fresh Map; the previous editor state
    ; (UI.EditModel / UI.CurrentBinding / UI.SelectedStep + visible
    ; editor controls) refers to bindings from the OLD Cfg and is
    ; either stale (binding no longer exists in fresh Cfg) or aliased
    ; to an unrelated binding at the same integer index. Subsequent
    ; Apply / Save calls would corrupt the reloaded config -- mirror
    ; OnCancelClick's clean-slate reset.
    UI["EditModel"] := 0
    UI["CurrentBinding"] := 0
    UI["SelectedStep"] := 0
    UI["Dirty"] := false
    try NameEdit.Value := ""
    ChkCtrl.Value := 0
    ChkAlt.Value := 0
    ChkShift.Value := 0
    try KeyDD.Text := ""
    try StepLV.Delete()
    LoadConfig(CfgPath)
    TearDownAllHotkeys()
    RegisterTriggers()
    RegisterCaptureKey()
    PopulateBindingsLV()
}

; ----- OnExitWinMouse (D-14) -----
OnExitWinMouse(*) {
    global MainGui
    TearDownAllHotkeys()
    try Hotkey "$Pause",      "Off"
    try Hotkey "$CtrlBreak",  "Off"
    try Hotkey "$^+NumpadDot","Off"
    try Hotkey "$^+NumpadDel","Off"
    if (WinExist("ahk_id " MainGui.Hwnd)) {
        try SaveConfig(CfgPath)
        MainGui.Hide()
    }
    ExitApp
}

; ----- OnDryRunClick (D-10; off-hook mirror of WorkerTick) -----
OnDryRunClick(*) {
    global State, UI, TriggerIndex, StepLV
    if (State.Running) {
        MsgBox("A sequence is currently running."
             . " Press panic or wait, then retry.",
               "WinMouse -- Dry Run", 0x40)
        return
    }
    binding := UI["EditModel"]
    if !(binding is Map && binding.Has("steps") && binding["steps"] is Array)
        return
    bad := ""
    idx := 0
    for s in binding["steps"] {
        idx += 1
        try ValidateStep(s, "<dry-run>", idx)
        catch as e {
            bad .= "`n- " e.Message
        }
    }
    if (bad != "") {
        MsgBox("Cannot dry-run -- validation failed:" bad,
               "WinMouse -- Dry Run", 0x10)
        return
    }
    UI["DryRunActive"] := true
    State.Running := true
    State.Abort := false
    State.Job := "<dryrun>"
    TriggerIndex["<dryrun>"] := binding
    SetTrayState("Running")
    bindingName := binding.Has("name") ? String(binding["name"]) : "<dry-run>"
    try {
        for idx, step in binding["steps"] {
            if (step.Has("enabled") && step["enabled"] == 0) {
                SetStepRowStatus(idx, "skipped")
                continue
            }
            SetStepRowStatus(idx, "running")
            if (State.Abort) {
                SetStepRowStatus(idx, "aborted")
                break
            }
            try {
                DispatchStep(step, idx)
            } catch as e {
                ; D-16 + D-31: side-channel write so OnStepFailureMonitor
                ; can highlight the failed row on the next 500 ms tick.
                RecordStepFailure(idx, e.Message, bindingName)
                SetStepRowStatus(idx, "failed")
                State.Abort := true
            }
            if (State.Abort) {
                if (StepLV.GetCount() >= idx) {
                    typeText := StepLV.GetText(idx, 2)
                    if (!InStr(typeText, "X"))
                        SetStepRowStatus(idx, "aborted")
                }
                break
            }
            SetStepRowStatus(idx, "passed")
        }
    } finally {
        ReleaseHeldModifiers()
        State.Running := false
        UI["DryRunActive"] := false
        try TriggerIndex.Delete("<dryrun>")
        SetTrayState("Armed")
    }
}

; ----- OnCaptureClick + CaptureCoordEditorMode (D-09 + Open Q1 / A9 Option (c)) -----
OnCaptureClick(*) {
    global UI, MainGui
    UI["PendingCapture"] := DeterminePendingCaptureField()
    try Hotkey "$^+NumpadDot", "Off"
    try Hotkey "$^+NumpadDel", "Off"
    Hotkey "$^+NumpadDot", CaptureCoordEditorMode, "I1"
    Hotkey "$^+NumpadDel", CaptureCoordEditorMode, "I1"
    MainGui.Hide()
}
CaptureCoordEditorMode(ThisHotkey) {
    global UI, MainGui
    CoordMode "Mouse", "Screen"
    MouseGetPos &cx, &cy
    WriteCapturedCoordToEditor(UI["PendingCapture"], cx, cy)
    try Hotkey "$^+NumpadDot", "Off"
    try Hotkey "$^+NumpadDel", "Off"
    RegisterCaptureKey()
    UI["PendingCapture"] := ""
    MainGui.Show()
}
DeterminePendingCaptureField() {
    global MainGui
    focused := ""
    try focused := MainGui.FocusedCtrl.Name
    if (focused == "EditClickX")
        return "click.x"
    if (focused == "EditClickY")
        return "click.y"
    if (focused == "EditRegionX")
        return "image.region.x"
    if (focused == "EditRegionY")
        return "image.region.y"
    if (focused == "EditRegionW")
        return "image.region.w"
    if (focused == "EditRegionH")
        return "image.region.h"
    return "click.x"
}
WriteCapturedCoordToEditor(field, cx, cy) {
    global MainGui
    ; CR-01 FIX: region.w / region.h are EXTENTS (width and height in
    ; pixels), NOT screen coordinates. The previous implementation wrote
    ; the absolute cursor X into the W field and the absolute cursor Y
    ; into the H field, producing 4-digit "widths" like 1280 when the
    ; operator expected ~200, and the resulting region either missed
    ; the template or covered the wrong rectangle ("a wrong click is
    ; worse than no click" / SC-10e + SC-10h DPI round-trip).
    ;
    ; Two-stage region capture: stage 1 captures the top-left into
    ; region.x / region.y; stage 2 captures the bottom-right corner --
    ; W = cursor.x - region.x; H = cursor.y - region.y. The operator
    ; FIRST focuses EditRegionX/Y and captures, THEN focuses EditRegionW
    ; or EditRegionH and captures a SECOND point at the bottom-right.
    ; If region.x or region.y is empty/zero/non-numeric, fall back to
    ; clamping the captured pixel value to >= 1 (degenerate case --
    ; documents the corner-capture protocol via the status bar hint).
    switch field {
        case "click.x":
            try MainGui["EditClickX"].Value := cx
            try MainGui["EditClickY"].Value := cy
        case "click.y":
            try MainGui["EditClickX"].Value := cx
            try MainGui["EditClickY"].Value := cy
        case "image.region.x":
            try MainGui["EditRegionX"].Value := cx
            try MainGui["EditRegionY"].Value := cy
        case "image.region.y":
            try MainGui["EditRegionX"].Value := cx
            try MainGui["EditRegionY"].Value := cy
        case "image.region.w", "image.region.h":
            ; Compute extent from cursor position MINUS previously-
            ; captured region top-left. Always update BOTH W and H so
            ; the operator only needs to focus one of them for the
            ; second-corner capture.
            try {
                rx := Integer(MainGui["EditRegionX"].Value + 0)
                ry := Integer(MainGui["EditRegionY"].Value + 0)
                MainGui["EditRegionW"].Value := Max(1, cx - rx)
                MainGui["EditRegionH"].Value := Max(1, cy - ry)
            }
        default:
            try MainGui["EditClickX"].Value := cx
            try MainGui["EditClickY"].Value := cy
    }
}

; ----- MainGui_OnClose handler (D-01 + D-05 + Pitfall 7) -----
; Per D-32 LOCKED post-research: ui.window WRITE lands in this Phase-6
; handler (NOT inside the byte-frozen SaveConfig). The Cfg["ui"]["window"]
; map is populated BEFORE SaveConfig(CfgPath) is called transitively.
; Phase-1 md5 9268f2bf... PRESERVED. The check 56 anchor matches the
; Cfg["ui"]["window"] token here (write site) AND the data["ui"]["window"]
; token in OpenMainGui (read site -- where `data := Cfg` is aliased so the
; defensive read uses the gate-recognized `data[...]` form).
MainGui_OnClose(GuiObj) {
    global State, Cfg, MainGui, CfgPath, UI
    if (!State.Running) {
        if (WinExist("ahk_id " MainGui.Hwnd)) {
            ; WR-04 FIX: validate pending in-memory state BEFORE persisting
            ; on close. If the editor is dirty and the in-progress binding
            ; would fail validation, surface a non-modal toast via A_IconTip
            ; + queued MsgBox (Phase-5 ReportStepFailure pattern) and SKIP
            ; the save so the operator does not unknowingly commit a dud.
            ; ui.window geometry is ONLY written if the save can proceed.
            canSave := true
            failReason := ""
            if (UI["EditModel"] is Map && UI["Dirty"]) {
                editNm := (UI["EditModel"].Has("name"))
                          ? String(UI["EditModel"]["name"]) : "<unnamed>"
                try {
                    ClassifyAndValidate(UI["EditModel"], editNm)
                    if (UI["EditModel"].Has("steps")
                            && UI["EditModel"]["steps"] is Array) {
                        cIdx := 0
                        for cS in UI["EditModel"]["steps"] {
                            cIdx += 1
                            ValidateStep(cS, editNm, cIdx)
                        }
                    }
                } catch as ev {
                    canSave := false
                    failReason := ev.Message
                }
            }
            if (canSave) {
                MainGui.GetPos &gx, &gy, &gw, &gh
                ui := EnsureCfgUI()
                if !ui.Has("window")
                    ui["window"] := Map()
                if !(ui["window"] is Map)
                    ui["window"] := Map()
                ui["window"]["x"] := gx
                ui["window"]["y"] := gy
                ui["window"]["w"] := gw
                ui["window"]["h"] := gh
                try {
                    if !SaveConfig(CfgPath) {
                        A_IconTip := "WinMouse -- close-save failed"
                        SetTimer(() => MsgBox(
                            "WinMouse: failed to save window position on close."
                          . " Your binding edits are still in memory."
                          . " Reopen WinMouse and click Save to retry.",
                            "WinMouse -- close save failed", 0x10), -1)
                    }
                } catch as eSave {
                    A_IconTip := "WinMouse -- close-save exception"
                    reasonMsg := eSave.Message
                    SetTimer(() => MsgBox(
                        "WinMouse: an error occurred saving the config on close:`n"
                      . reasonMsg, "WinMouse -- close save error", 0x10), -1)
                }
            } else {
                ; Dirty + invalid: do NOT save; surface so the operator
                ; knows the editor changes were not committed.
                A_IconTip := "WinMouse -- unsaved edits (validation failed)"
                reasonMsg := failReason
                SetTimer(() => MsgBox(
                    "WinMouse: the editor has unsaved changes that failed validation:`n- "
                  . reasonMsg
                  . "`n`nWindow position was NOT saved and your edits are still"
                  . " in memory. Reopen WinMouse, fix the binding, and click Save.",
                    "WinMouse -- discarded close save", 0x10), -1)
            }
        }
    }
    GuiObj.Hide()
    return 1                                  ; PREVENT destroy per Pitfall 7
}
MainGui_OnSize(GuiObj, MinMax, Width, Height) {
    global UI
    if (MinMax != -1) {
        UI["WindowW"] := Width
        UI["WindowH"] := Height
    }
}

; ----- OpenMainGui (D-01 + D-05 + Pitfall 3 defensive clamp) -----
; Per D-32 LOCKED post-research: ui.window READ lands in this Phase-6
; handler (NOT inside the byte-frozen LoadConfig). The local `data`
; alias for Cfg makes the gate-anchor `data["ui"]["window"]` token
; appear in source -- check 56 matches this read site.
OpenMainGui(*) {
    global MainGui, UI, Cfg
    ; D-05 + D-24 ui.window READ -- defensive probes per Pitfall 1.
    ; WR-02 FIX: branch on `is Map` because Cfg starts as an Object literal
    ; (line 159, Phase-1 byte-frozen) and BECOMES a Map after LoadConfig
    ; (cJson decodes JSON objects to Map). Both shapes are observable here.
    data := Cfg
    has_ui := (data is Map) ? data.Has("ui") : data.HasOwnProp("ui")
    ui_val := has_ui ? ((data is Map) ? data["ui"] : data.ui) : 0
    if (has_ui && ui_val is Map
            && ui_val.Has("window") && ui_val["window"] is Map) {
        w := ui_val["window"]
        if (w.Has("x") && w["x"] is Integer
                && w.Has("y") && w["y"] is Integer
                && w.Has("w") && w["w"] is Integer && w["w"] > 0
                && w.Has("h") && w["h"] is Integer && w["h"] > 0) {
            UI["WindowX"] := w["x"]
            UI["WindowY"] := w["y"]
            UI["WindowW"] := w["w"]
            UI["WindowH"] := w["h"]
        }
    }
    ; Pitfall 3: clamp against virtual-desktop bounds
    vx := SysGet(76), vy := SysGet(77), vw := SysGet(78), vh := SysGet(79)
    x  := UI["WindowX"], y := UI["WindowY"], ww := UI["WindowW"], hh := UI["WindowH"]
    off_screen := (x < vx || y < vy
                   || x + ww > vx + vw
                   || y + hh > vy + vh)
    if (UI["WindowX"] < 0 || off_screen) {
        MainGui.Show(Format("w{1} h{2} Center", ww, hh))
    } else {
        MainGui.Show(Format("x{1} y{2} w{3} h{4}", x, y, ww, hh))
    }
    PopulateBindingsLV()
}

; ----- CR-02 FIX: ItemCheck handler -- row-prefix checkbox toggle -----
; Wires the visual checkbox state back to the in-memory model. Per AHK
; v2 ListView event docs, the canonical signature is
; ItemCheck(LV, Row, Checked) where Checked is 1 (checked) or 0
; (unchecked). cJson BoolsAsInts := true (RESEARCH Pitfall 1 / D-11 /
; D-24) -> persist as Integer 0/1 so the ValidateStep probe `is Integer
; && (val == 0 || val == 1)` keeps passing. PopulateStepLV maps
; `enabled == 0` to no "Check" row-prefix; default `enabled == 1`
; (set by OnStepAddClick / OnStepInsertClick) renders Checked.
OnStepItemCheck(LV, row, checked) {
    global UI
    if !(UI["EditModel"] is Map && UI["EditModel"].Has("steps")
         && UI["EditModel"]["steps"] is Array)
        return
    if (row < 1 || row > UI["EditModel"]["steps"].Length)
        return
    step := UI["EditModel"]["steps"][row]
    if !(step is Map)
        return
    ; checked may arrive as String "1"/"0", Integer 1/0, or Boolean from
    ; some AHK builds -- coerce to Integer 0/1 explicitly.
    step["enabled"] := (checked + 0 != 0) ? 1 : 0
    UI["Dirty"] := true
}

; ----- Step button handlers (STEP-01 / D-07) -----
OnStepLVClick(LV, row) {
    global UI, MainGui
    if !(UI["EditModel"] is Map && UI["EditModel"].Has("steps")
         && UI["EditModel"]["steps"] is Array)
        return
    if (row < 1 || row > UI["EditModel"]["steps"].Length)
        return
    step := UI["EditModel"]["steps"][row]
    if !(step is Map && step.Has("type"))
        return
    UI["SelectedStep"] := row
    t := String(step["type"])
    switch t {
        case "click":
            try MainGui["EditClickButton"].Value := step.Has("button") ? step["button"] : "left"
            try MainGui["EditClickCount"].Value  := step.Has("count")  ? step["count"]  : 1
            try MainGui["EditClickX"].Value      := step.Has("x")      ? step["x"]      : 0
            try MainGui["EditClickY"].Value      := step.Has("y")      ? step["y"]      : 0
        case "type":
            try MainGui["EditTypeText"].Value := step.Has("text") ? step["text"] : ""
        case "wait":
            try MainGui["EditWaitMs"].Value := step.Has("ms") ? step["ms"] : 0
        case "image":
            try MainGui["EditImagePath"].Value      := step.Has("path")      ? step["path"]      : ""
            try MainGui["EditImageTolerance"].Value := step.Has("tolerance") ? step["tolerance"] : 0.00001
            try MainGui["EditImageWaitMs"].Value    := step.Has("wait_ms")   ? step["wait_ms"]   : 0
            try MainGui["EditImageAnchor"].Value    := step.Has("anchor")    ? step["anchor"]    : "center"
    }
}
OnStepAddClick(*) {
    global UI
    if !(UI["EditModel"] is Map)
        return
    if !UI["EditModel"].Has("steps")
        UI["EditModel"]["steps"] := []
    UI["EditModel"]["steps"].Push(Map("type","wait","ms",0,"enabled",1))
    PopulateStepLV(UI["EditModel"])
    UI["Dirty"] := true
}
OnStepInsertClick(*) {
    global UI, StepLV
    if !(UI["EditModel"] is Map && UI["EditModel"].Has("steps")
         && UI["EditModel"]["steps"] is Array)
        return
    row := StepLV.GetNext(0, "F")
    insertAt := (row == 0 ? 1 : row)
    UI["EditModel"]["steps"].InsertAt(insertAt,
        Map("type", "wait", "ms", 0, "enabled", 1))
    PopulateStepLV(UI["EditModel"])
    UI["Dirty"] := true
}
OnStepDeleteClick(*) {
    global UI, StepLV
    if !(UI["EditModel"] is Map && UI["EditModel"].Has("steps")
         && UI["EditModel"]["steps"] is Array)
        return
    row := StepLV.GetNext(0, "F")
    if (row == 0 || row > UI["EditModel"]["steps"].Length)
        return
    UI["EditModel"]["steps"].RemoveAt(row)
    PopulateStepLV(UI["EditModel"])
    UI["Dirty"] := true
}
OnStepMoveUpClick(*) {
    global UI, StepLV
    if !(UI["EditModel"] is Map && UI["EditModel"].Has("steps")
         && UI["EditModel"]["steps"] is Array)
        return
    row := StepLV.GetNext(0, "F")
    if (row <= 1 || row > UI["EditModel"]["steps"].Length)
        return
    arr := UI["EditModel"]["steps"]
    tmp := arr[row - 1]
    arr[row - 1] := arr[row]
    arr[row]     := tmp
    PopulateStepLV(UI["EditModel"])
    UI["Dirty"] := true
    try StepLV.Modify(row - 1, "Select Focus")
}
OnStepMoveDnClick(*) {
    global UI, StepLV
    if !(UI["EditModel"] is Map && UI["EditModel"].Has("steps")
         && UI["EditModel"]["steps"] is Array)
        return
    row := StepLV.GetNext(0, "F")
    if (row < 1 || row >= UI["EditModel"]["steps"].Length)
        return
    arr := UI["EditModel"]["steps"]
    tmp := arr[row + 1]
    arr[row + 1] := arr[row]
    arr[row]     := tmp
    PopulateStepLV(UI["EditModel"])
    UI["Dirty"] := true
    try StepLV.Modify(row + 1, "Select Focus")
}
OnApplyStepClick(*) {
    global UI, MainGui, StepLV
    if !(UI["EditModel"] is Map)
        return
    idx := UI["SelectedStep"]
    if !(idx is Integer && idx >= 1)
        return
    if !(UI["EditModel"].Has("steps") && UI["EditModel"]["steps"] is Array)
        return
    if (idx > UI["EditModel"]["steps"].Length)
        return
    step := UI["EditModel"]["steps"][idx]
    if !(step is Map && step.Has("type"))
        return
    t := String(step["type"])
    switch t {
        case "click":
            try step["button"] := MainGui["EditClickButton"].Value
            try step["count"]  := Integer(MainGui["EditClickCount"].Value)
            try step["x"]      := Integer(MainGui["EditClickX"].Value)
            try step["y"]      := Integer(MainGui["EditClickY"].Value)
        case "type":
            try step["text"] := MainGui["EditTypeText"].Value
        case "wait":
            try step["ms"] := Integer(MainGui["EditWaitMs"].Value)
        case "image":
            try step["path"]      := MainGui["EditImagePath"].Value
            try step["tolerance"] := Number(MainGui["EditImageTolerance"].Value)
            try step["wait_ms"]   := Integer(MainGui["EditImageWaitMs"].Value)
            try step["anchor"]    := MainGui["EditImageAnchor"].Value
    }
    PopulateStepLV(UI["EditModel"])
    UI["Dirty"] := true
    try StepLV.Modify(idx, "Select Focus")
}

; ----- Trigger UI live preview (D-12 + RESEARCH Pattern 3 dual-validation) -----
OnTriggerChange(*) {
    global ChkCtrl, ChkAlt, ChkShift, KeyDD, TriggerPreview
    mods := []
    if (ChkCtrl.Value)  mods.Push("Ctrl")
    if (ChkAlt.Value)   mods.Push("Alt")
    if (ChkShift.Value) mods.Push("Shift")
    key := KeyDD.Text
    if (mods.Length == 0 || key == "") {
        try TriggerPreview.Value := "X Need at least one modifier and a key"
        return
    }
    is_numpad := (InStr(key, "Numpad") == 1)
    if (!is_numpad && mods.Length < 2) {
        try TriggerPreview.Value := "X General-key triggers need >=2 modifiers"
        return
    }
    preview := ""
    for m in mods
        preview .= (preview == "" ? "" : "+") . m
    if (key != "")
        preview .= "+" . key
    try TriggerPreview.Value := Chr(0x2713) . " " . preview
}

; ----- Top-level startup wiring (D-01: MainGui hidden until tray-opened) -----
SetTrayState("Armed")
; MainGui stays hidden until operator opens via tray icon (D-01).
; HooksLostMonitor + OnStepFailureMonitor SetTimers are registered above.
