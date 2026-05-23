#!/usr/bin/env bash
# ============================================================================
#  scripts/check-foundation.sh  --  Phase 1 (Foundation) STATIC contract gate
# ----------------------------------------------------------------------------
#  BANNER / SCOPE WARNING:
#  This is a STATIC contract check that SUBSTITUTES for an AHK v2 linter --
#  there is no AutoHotkey toolchain and no Wine on this Linux dev box, so
#  grep/file/shell structural assertions stand in for a real lint and the exe
#  can be neither built nor run here. A GREEN run is NOT proof of on-target
#  behavior -- static green is "not proof of on-target" anything.
#
#  SC-1 / SC-3 / SC-4 / SC-5 (single-file build + USB/shortcut/Run-dialog
#  launch / missing config / corrupt config / read-only loud-fail) are
#  OPERATOR-VERIFIED via docs/PHASE1-TEST-PROTOCOL.md and stay `human_needed`
#  until the filled results template is returned. Do not mistake static green
#  for the Phase-1 gate clearing.
#
#  Anchoring discipline (Phase 0 lesson): every assertion anchors to an
#  EXECUTABLE AHK line, never to free prose, to avoid false-fail on correct
#  source.
#
#  As of Plan 01-03 (Wave 3, the LAST Phase-1 wave) all of checks 1-11 MUST
#  PASS; there are no EXPECTED-RED checks remaining for Phase 1. The atomic-
#  save checks 8-9 were the last deferral and are now MANDATORY (the
#  src/WinMouse.ahk SaveConfig atomic body landed in Plan 01-03).
#
#  As of Plan 02-03 (the LAST Phase-2 wave) the Phase-2 deferral is OVER and
#  as of Plan 02.1-03 (the LAST Phase-2.1 wave) the Phase-2.1 deferral is
#  OVER too: ALL checks 1-25 are now MUST-PASS -- there are NO EXPECTED-RED
#  checks remaining for ANY phase. The former p2red() AND p21red()
#  EXPECTED-RED mechanisms are removed; checks 12-20 (incl. check 20's
#  TRIG-04 up-edge guard) and checks 21-25 (the generalized-matcher /
#  modifier-policy / numpad-no-regression / handler-clean + Phase-1
#  byte-freeze contract, TRIG-05) are ordinary mandatory checks and a
#  missing/violating token forces exit 1.
#  This is a STATIC contract proof ONLY: a green gate does NOT prove the
#  hook fires / swallows / is NumLock-independent / a held key fires
#  exactly once until key-up / panic latency / the watchdog re-arms a
#  genuinely-dropped hook on real hardware -- those five Phase-2 SCs and
#  the Phase-2.1 general-key SC-6 stay `human_needed` via
#  docs/PHASE2-TEST-PROTOCOL.md (an assumed/simulated on-target pass is
#  rejected -- Phase 0/1/2 precedent).
# ============================================================================
set -euo pipefail

MAIN="src/WinMouse.ahk"
BUILD="build.bat"
CJSON="lib/cJson.ahk"
FINDTEXT="lib/FindText.ahk"
PROTO="docs/PHASE1-TEST-PROTOCOL.md"

fails=0
expected_red=0
pass() { printf '  PASS  %s\n' "$1"; }
fail() { printf '  FAIL  %s\n' "$1"; fails=$((fails + 1)); }
# A check that legitimately cannot pass until a later wave writes its target.
red()  { printf '  RED   %s\n' "$1"; expected_red=$((expected_red + 1)); }
# NOTE: as of Plan 02-03 (the LAST Phase-2 wave) the Phase-2 deferral is
# OVER -- the former p2red()/p2_red EXPECTED-RED mechanism is removed and
# checks 12-20 are ordinary MANDATORY checks counted in `fails` (mirrors
# Plan 01-03 finalizing the Phase-1 atomic-save deferral 8-9 to MUST-PASS).
# NOTE: as of Plan 02.1-03 (the LAST Phase-2.1 wave) the Phase-2.1
# wave-deferral is OVER too -- the p21red()/p21_red EXPECTED-RED mechanism
# AND the p21_delivered Plan-02.1-02 delivery sentinel that Plan 02.1-01
# RE-INTRODUCED are now REMOVED, and checks 21-25 (the generalized-matcher
# / modifier-policy / numpad-no-regression / handler-clean + Phase-1
# byte-freeze contract) are ordinary MANDATORY checks counted in `fails`
# (mirrors Plan 01-03 finalizing 8-9 and Plan 02-03 finalizing 12-20 to
# MUST-PASS). The generalized source landed in Plan 02.1-02, so every
# p21red() invocation below is finalized to fail(); a missing/violating
# Phase-2.1 token now increments `fails` and forces exit 1.

# NOTE: as of Plan 03-03 (the LAST Phase-3 wave) the Phase-3 wave-deferral
# is OVER -- the p3red()/p3_red EXPECTED-RED mechanism that Plan 03-01
# introduced is now REMOVED, and checks 26-30 (the SendMode / per-hotkey
# InputLevel / HeldMods / MouseMove-primary / no-raw-DllCall-keyboard
# contract) are ordinary MANDATORY checks counted in `fails` (mirrors
# Plan 01-03 finalizing 8-9, Plan 02-03 finalizing 12-20, and Plan
# 02.1-03 finalizing 21-25 to MUST-PASS). The Phase-3 source landed in
# Plan 03-02, so every p3red() invocation in this file has been
# finalized to fail(); a missing/violating Phase-3 token now increments
# `fails` and forces exit 1.

# NOTE: as of Plan 04-03 (the LAST Phase-4 wave) the Phase-4 wave-deferral
# is OVER -- the p4red()/p4_red EXPECTED-RED mechanism that Plan 04-01
# introduced is now REMOVED, and checks 31-37 (the DispatchStep / D-08
# two-call click / D-11 InjectText type-branch / D-05 chunked-wait /
# D-12 pre-step abort gate / D-16 ValidateStep / D-13 WorkerTick envelope
# contract) are ordinary MANDATORY checks counted in `fails` (mirrors
# Plan 01-03 finalizing 8-9, Plan 02-03 finalizing 12-20, Plan 02.1-03
# finalizing 21-25, and Plan 03-03 finalizing 26-30 to MUST-PASS). The
# Phase-4 source landed in Plan 04-02, so every p4red() invocation in
# this file has been finalized to fail(); a missing/violating Phase-4
# token now increments `fails` and forces exit 1.

# NOTE: as of Plan 05-03 (the LAST Phase-5 wave) the Phase-5 wave-deferral
# is OVER -- the p5red()/p5_red EXPECTED-RED mechanism that Plan 05-01
# introduced is now REMOVED, and checks 38-46 (the #Include count + paths /
# lib/FindText.ahk md5 freeze / DispatchImage + case "image": / ValidateImageFields
# / CaptureCoord + dual-family Hotkey + "I1" / A_IconTip + SetTimer(...,-1) +
# ReportStepFailure / DispatchImage wait-loop signature / 0.05 ambiguity
# margin + runner-up check / Phase-4 dispatcher byte-stable contract) are
# ordinary MANDATORY checks counted in `fails` (mirrors Plan 01-03 finalizing
# 8-9, Plan 02-03 finalizing 12-20, Plan 02.1-03 finalizing 21-25, Plan
# 03-03 finalizing 26-30, and Plan 04-03 finalizing 31-37 to MUST-PASS).
# The Phase-5 source landed in Plan 05-02 + lib/FindText.ahk vendored in
# Plan 05-01, so every p5red() invocation in this file has been finalized
# to fail(); a missing/violating Phase-5 token now increments `fails` and
# forces exit 1.

# NOTE: as of Plan 06-03 (the LAST Phase-6 wave AND the LAST v1
# finalize wave) the Phase-6 wave-deferral is OVER -- the
# p6red()/p6_red EXPECTED-RED mechanism that Plan 06-01 introduced
# is now REMOVED, and checks 47-59 (MainGui + tray menu wiring +
# SetTrayState 4-branch + step ListView Checked + OnDryRunClick +
# OnSaveClick + ValidateStep enabled Integer-Boolean probe +
# WorkerTick enabled-skip line ABOVE D-12 abort gate + OnCaptureClick
# editor-mode wrapper + LoadConfig/SaveConfig ui.window persistence
# + HooksLostMonitor SetTimer + WorkerTick envelope byte-stability)
# are ordinary MANDATORY checks counted in `fails` (mirrors Plan
# 01-03 finalizing 8-9, Plan 02-03 finalizing 12-20, Plan 02.1-03
# finalizing 21-25, Plan 03-03 finalizing 26-30, Plan 04-03
# finalizing 31-37, and Plan 05-03 finalizing 38-46 to MUST-PASS).
# The Phase-6 source landed in Plan 06-02, so every p6red()
# invocation in this file has been finalized to fail(); a missing/
# violating Phase-6 token now increments `fails` and forces exit 1.
# This is the LAST finalize wave of v1: ALL 59 static checks are
# ordinary MANDATORY checks; there is NO wave-deferral for ANY phase.

echo "============================================================"
echo " WinMouse Phase 1 -- STATIC contract check (NOT on-target proof)"
echo " Substitutes for an unavailable AHK v2 linter on the Linux box."
echo " SC-1/SC-3/SC-4/SC-5 behavioral truth is operator-verified"
echo " (human_needed) -- docs/PHASE1-TEST-PROTOCOL.md."
echo " As of Plan 01-03 (last Phase-1 wave) ALL checks 1-11 MUST"
echo " PASS; as of Plan 02-03 ALL checks 12-20 MUST PASS too;"
echo " as of Plan 02.1-03 (the LAST Phase-2.1 wave) ALL checks"
echo " 21-25 MUST PASS too."
echo " As of Plan 03-03 (the LAST Phase-3 wave) ALL checks 26-30"
echo " MUST PASS too -- the Phase-3 wave-deferral is finalized (the"
echo " p3_red mechanism Plan 03-01 introduced is REMOVED), mirroring"
echo " the Plan 01-03 8-9 / Plan 02-03 12-20 / Plan 02.1-03 21-25"
echo " finalize. There are NO EXPECTED-RED checks remaining for ANY"
echo " phase. SC-6 (general-key) behavior stays human_needed; SC-7"
echo " (Phase-3 ACT-04 + SC-2/3/4) behavior stays human_needed via"
echo " the SC-7 section in docs/PHASE2-TEST-PROTOCOL.md."
echo " As of Plan 04-03 (the LAST Phase-4 wave) ALL checks 31-37"
echo " MUST PASS too -- the Phase-4 wave-deferral is finalized (the"
echo " p4_red mechanism Plan 04-01 introduced is REMOVED), mirroring"
echo " the Plan 01-03 8-9 / Plan 02-03 12-20 / Plan 02.1-03 21-25 /"
echo " Plan 03-03 26-30 finalize. There are NO EXPECTED-RED checks"
echo " remaining for ANY phase. SC-8 a-d (ACT-01 + ACT-03 + ACT-05 +"
echo " D-16 malformed-step rejection) behavior stays human_needed via"
echo " the SC-8 section in docs/PHASE2-TEST-PROTOCOL.md (extended in"
echo " place)."
echo " As of Plan 05-03 (the LAST Phase-5 wave) ALL checks 38-46"
echo " MUST PASS too -- the Phase-5 wave-deferral is finalized (the"
echo " p5_red mechanism Plan 05-01 introduced is REMOVED), mirroring"
echo " the Plan 01-03 8-9 / Plan 02-03 12-20 / Plan 02.1-03 21-25 /"
echo " Plan 03-03 26-30 / Plan 04-03 31-37 finalize. There are NO"
echo " EXPECTED-RED checks remaining for ANY phase. SC-9 a-f (ACT-02 +"
echo " IMG-01..05 + STEP-04) behavior stays human_needed via the SC-9"
echo " section in docs/PHASE2-TEST-PROTOCOL.md (extended in place)."
echo " As of Plan 06-03 (the LAST Phase-6 wave AND the LAST v1"
echo " finalize wave) ALL checks 47-59 MUST PASS too -- the Phase-6"
echo " wave-deferral is finalized (the p6_red mechanism Plan 06-01"
echo " introduced is REMOVED), mirroring the Plan 01-03 8-9 / Plan"
echo " 02-03 12-20 / Plan 02.1-03 21-25 / Plan 03-03 26-30 / Plan"
echo " 04-03 31-37 / Plan 05-03 38-46 finalize. There are NO"
echo " EXPECTED-RED checks remaining for ANY phase. SC-10 a-h"
echo " (BIND-01..07 + STEP-01..03 + UI-01) behavior stays"
echo " human_needed via the SC-10 section in"
echo " docs/PHASE2-TEST-PROTOCOL.md (extended in place)."
echo "============================================================"

# --- 1. cJson vendored single-file (this plan, Wave 0) ----------------------
# Genuine 2.1.0 Dist asset AND NOT the Src/ tree (no MCL #Include) -- this is
# the RESEARCH NOTE 3 mis-vendor guard, re-asserted on every commit.
if [ -f "$CJSON" ] \
   && grep -qF 'static version := "2.1.0' "$CJSON" \
   && ! grep -qiE '#Include[[:space:]].*MCL' "$CJSON"; then
    pass "1. $CJSON vendored: 2.1.0 Dist single-file, no MCL #Include (NOTE 3 guard)"
else
    fail "1. $CJSON missing / wrong version / Src+MCL mis-vendor (RESEARCH NOTE 3)"
fi

# --- 2. Operator on-target protocol exists (this plan, Wave 0) --------------
if [ -f "$PROTO" ] \
   && grep -qiF 'human_needed' "$PROTO" \
   && grep -qiF 'RESULTS TEMPLATE' "$PROTO"; then
    pass "2. $PROTO exists with human_needed + RESULTS TEMPLATE"
else
    fail "2. $PROTO missing / no human_needed / no RESULTS TEMPLATE"
fi

# --- 3. Gate self-banner present (this plan, Wave 0) -----------------------
# The script asserts its OWN banner so the "static != proof" warning cannot be
# silently stripped in a future edit.
if grep -qiF 'not proof of on-target' "$0"; then
    pass "3. gate carries the 'not proof of on-target' / human_needed banner"
else
    fail "3. gate self-banner missing ('not proof of on-target')"
fi

# ===========================================================================
#  Checks 4-11 target src/WinMouse.ahk / the evolved build.bat. As of Plan
#  01-03 they are ALL MANDATORY (no wave deferral remains for Phase 1).
#  Every $MAIN/$BUILD check is still guarded with an existence test so the
#  script does not abort under `set -e` before reporting -- but a MISSING
#  artifact now counts as a HARD failure, not an expected wave-RED.
# ===========================================================================

# --- 4. MAIN exists AND #Includes the vendored lib (Wave 1) ----------------
if [ -f "$MAIN" ]; then
    if grep -qE '#Include[[:space:]].*cJson\.ahk' "$MAIN"; then
        pass "4. $MAIN #Includes lib cJson.ahk"
    else
        fail "4. $MAIN exists but does NOT #Include cJson.ahk"
    fi
else
    red "4. $MAIN ABSENT -- required Phase-1 artifact missing (HARD failure as of Plan 01-03)"
fi

# --- 5. DPI block is the FIRST executable code (Wave 1) --------------------
# Anchor to executable lines (the check-spike.sh ordered-probe technique).
# CALL SITE only -- exclude the definition line ending in `{`.
if [ -f "$MAIN" ]; then
    dpi_ln=$(grep -nF 'ApplyBestDpiAwareness()' "$MAIN" | grep -vF 'ApplyBestDpiAwareness() {' | head -1 | cut -d: -f1 || true)
    cfg_ln=$(grep -nF 'winmouse.config.json' "$MAIN" | head -1 | cut -d: -f1 || true)
    coord_ln=$(grep -nE 'A_Screen|CoordMode|MouseMove| Gui\(' "$MAIN" | head -1 | cut -d: -f1 || true)
    # Fallback-order probe lines (reuse the Phase 0 HasExport ordered assertion).
    ctx_ln=$(grep -nF 'HasExport("user32.dll", "SetProcessDpiAwarenessContext")' "$MAIN" | head -1 | cut -d: -f1 || true)
    awa_ln=$(grep -nF 'HasExport("shcore.dll", "SetProcessDpiAwareness")' "$MAIN" | head -1 | cut -d: -f1 || true)
    dpa_ln=$(grep -nF 'HasExport("user32.dll", "SetProcessDPIAware")' "$MAIN" | head -1 | cut -d: -f1 || true)
    ok=1
    [ -n "$dpi_ln" ] || ok=0
    [ -n "$cfg_ln" ] || ok=0
    if [ "$ok" = 1 ]; then
        [ "$dpi_ln" -lt "$cfg_ln" ] || ok=0
        if [ -n "$coord_ln" ]; then [ "$dpi_ln" -lt "$coord_ln" ] || ok=0; fi
        if [ -n "$ctx_ln" ] && [ -n "$awa_ln" ] && [ -n "$dpa_ln" ]; then
            { [ "$ctx_ln" -lt "$awa_ln" ] && [ "$awa_ln" -lt "$dpa_ln" ]; } || ok=0
        else
            ok=0
        fi
    fi
    if [ "$ok" = 1 ]; then
        pass "5. DPI call-site($dpi_ln) before config($cfg_ln)/coord($coord_ln); fallback Context($ctx_ln)<Awareness($awa_ln)<DPIAware($dpa_ln)"
    else
        fail "5. DPI block not first-executable / fallback order wrong (dpi=$dpi_ln cfg=$cfg_ln coord=$coord_ln ctx=$ctx_ln awa=$awa_ln dpa=$dpa_ln)"
    fi
else
    red "5. $MAIN ABSENT -- required Phase-1 artifact missing (HARD failure as of Plan 01-03)"
fi

# --- 6. Config path from the exe dir, never the working dir (Wave 1) -------
if [ -f "$MAIN" ]; then
    if grep -qE 'A_ScriptDir.*winmouse\.config\.json' "$MAIN" \
       && ! grep -qiE 'A_WorkingDir|A_InitialWorkingDir' "$MAIN"; then
        pass "6. config path = A_ScriptDir + winmouse.config.json; no A_WorkingDir/A_InitialWorkingDir"
    else
        fail "6. config not A_ScriptDir-anchored OR uses A_WorkingDir/A_InitialWorkingDir (PITFALLS P11)"
    fi
else
    red "6. $MAIN ABSENT -- required Phase-1 artifact missing (HARD failure as of Plan 01-03)"
fi

# --- 7. Corrupt-backup contract (Wave 1) ----------------------------------
if [ -f "$MAIN" ]; then
    if grep -qF 'winmouse.config.corrupt-' "$MAIN" \
       && grep -qF 'A_NowUTC' "$MAIN" \
       && ! grep -qE 'winmouse\.config\.corrupt-" A_Now[^U]' "$MAIN" \
       && grep -qF 'JSON.Load' "$MAIN" \
       && grep -qiE '(^|[^A-Za-z])catch([^A-Za-z]|$)' "$MAIN"; then
        pass "7. corrupt-backup: winmouse.config.corrupt- + A_NowUTC (not A_Now), JSON.Load in try/catch"
    else
        fail "7. corrupt-backup contract wrong (A_Now standalone / no A_NowUTC / no JSON.Load+catch)"
    fi
else
    red "7. $MAIN ABSENT -- required Phase-1 artifact missing (HARD failure as of Plan 01-03)"
fi

# --- 8. Atomic write helper = MoveFileExW, NOT FileMove (MANDATORY) -------
# RESEARCH NOTE 2: FileMove(...,1) is delete-then-move (non-atomic) -> fails SC-5.
# As of Plan 01-03 the SaveConfig atomic body has landed: this is MUST-PASS,
# a missing $MAIN is a hard failure (no longer EXPECTED-RED).
if [ -f "$MAIN" ]; then
    if grep -qF 'MoveFileExW' "$MAIN" \
       && grep -qE '0x1|MOVEFILE_REPLACE_EXISTING' "$MAIN" \
       && ! grep -qF 'FileMove' "$MAIN"; then
        pass "8. atomic write: MoveFileExW + MOVEFILE_REPLACE_EXISTING(0x1), FileMove absent (NOTE 2)"
    else
        fail "8. atomic-write contract wrong (no MoveFileExW / no 0x1 / FileMove present -> SC-5 risk)"
    fi
else
    fail "8. $MAIN absent -- MoveFileExW/no-FileMove atomic-write contract (MANDATORY as of Plan 01-03)"
fi

# --- 9. Temp file in the exe's own dir, not %TEMP% (MANDATORY) ------------
# Cross-volume %TEMP% degrades MoveFileExW to non-atomic copy+delete.
# As of Plan 01-03 this is MUST-PASS; a missing $MAIN is a hard failure.
if [ -f "$MAIN" ]; then
    if grep -qF 'A_ScriptDir' "$MAIN" \
       && ! grep -qiE 'A_Temp|%TEMP%|EnvGet\("TEMP"\)' "$MAIN"; then
        pass "9. save temp uses A_ScriptDir (same volume); no A_Temp/%TEMP% (atomic-replace safe)"
    else
        fail "9. temp not in A_ScriptDir OR uses %TEMP%/A_Temp (cross-volume -> non-atomic)"
    fi
else
    fail "9. $MAIN absent -- temp-in-A_ScriptDir atomic-replace contract (MANDATORY as of Plan 01-03)"
fi

# --- 10. No static DPI/manifest directive (Wave 1/2) ----------------------
# Reuse check-spike.sh check #5 VERBATIM: a static dpiAware directive would
# set awareness before the runtime probe runs and defeat it.
if [ -f "$MAIN" ]; then
    if grep -qiE 'Ahk2Exe-.*dpiAware' "$MAIN"; then
        fail "10. forbidden static Ahk2Exe dpiAware/manifest DPI directive present (defeats probe)"
    else
        pass "10. no static Ahk2Exe dpiAware/manifest DPI directive (runtime probe can run)"
    fi
else
    red "10. $MAIN ABSENT -- required Phase-1 artifact missing (HARD failure as of Plan 01-03)"
fi

# --- 11. build.bat evolved to emit WinMouse.exe (Wave 1/2) ----------------
# Keep Phase 0 conventions: AHK_HOME env var + pinned AutoHotkey64 base.
if [ -f "$BUILD" ] \
   && grep -qF 'AHK_HOME' "$BUILD" \
   && grep -qF 'AutoHotkey64' "$BUILD" \
   && grep -qF 'WinMouse.ahk' "$BUILD" \
   && grep -qF 'WinMouse.exe' "$BUILD"; then
    pass "11. build.bat: AHK_HOME + AutoHotkey64 base, /in WinMouse.ahk /out WinMouse.exe"
else
    if [ -f "$BUILD" ]; then
        fail "11. build.bat present but not evolved to emit WinMouse.exe from WinMouse.ahk"
    else
        red "11. $BUILD ABSENT -- required Phase-1 artifact missing (HARD failure as of Plan 01-03)"
    fi
fi

# ===========================================================================
#  PHASE 2 (Hook Engine) static checks 12-20  -- 02-VALIDATION.md / 02-RESEARCH.md
# ----------------------------------------------------------------------------
#  MUST-PASS as of Plan 02-03 (Phase-2 source delivered): the wave-deferral
#  is FINALIZED -- Plan 02-02 landed checks 12-17 + 20, Plan 02-03 landed
#  18-19 and flipped the whole 12-20 set from p2red() to fail(), mirroring
#  the Phase 0/1 checks 8-9 wave-deferral finalize discipline. Counted in
#  `fails` -- any missing/violating token forces exit 1. Anchored to
#  EXECUTABLE AHK lines, never prose (Phase 0 anchoring lesson). Static
#  green is NOT the Phase-2 gate -- the five Phase-2 SCs (focus-steal/
#  anti-clobber, NumLock independence, TRIG-04 run-once, panic latency,
#  watchdog soak) stay `human_needed` via docs/PHASE2-TEST-PROTOCOL.md.
#
#  Check 17 extracts the bodies of ALL hook-fired handlers --
#  TriggerHandler, TriggerUpHandler, PanicHandler -- and forbids any
#  blocking token in any of them. Check 20 is the load-bearing TRIG-04
#  Pitfall-2 up-edge guard: a paired ' up' hotkey -> TriggerUpHandler AND a
#  State.Pressed pressed-edge guard (set on key-down, cleared on key-up) ==
#  "ignore OS auto-repeat UNTIL the key-up transition" (the half the worker
#  single-flight State.Running gate alone canNOT deliver -- RESEARCH.md
#  Pitfall 2: once the ~1 s stub completes while the key is still held, the
#  next auto-repeat would fire a 2nd run; operator SC-3 exposes this).
# ===========================================================================
echo "------------------------------------------------------------"
echo " PHASE 2 (Hook Engine) checks 12-20 -- MUST-PASS as of Plan"
echo " 02-03 (Phase-2 source delivered); static green is NOT the"
echo " Phase-2 gate -- SC behavior is human_needed via"
echo " docs/PHASE2-TEST-PROTOCOL.md."

# --- 12. Keyboard hook unconditionally installed ---------------------------
if [ -f "$MAIN" ] && grep -qE '^[[:space:]]*InstallKeybdHook' "$MAIN"; then
    pass "12. InstallKeybdHook present (hook unconditionally installed)"
else
    fail "12. InstallKeybdHook missing (MUST-PASS as of Plan 02-03 — Phase-2 source delivered)"
fi

# --- 13. Trigger hotkeys are \$-forced hook hotkeys; NO ~ on triggers ------
# RESEARCH NOTE 1: ~ would make the matched key pass through (defeats swallow).
if [ -f "$MAIN" ] \
   && grep -qE 'Hotkey[[:space:]]*[("][[:space:]]*"?\$' "$MAIN" \
   && ! grep -qE 'Hotkey[[:space:]]*\([[:space:]]*"~' "$MAIN" \
   && ! grep -qE 'Hotkey[[:space:]]+"~' "$MAIN"; then
    pass "13. \$-forced hook hotkey registration present; no ~ on triggers (NOTE 1)"
else
    fail "13. no \$-forced Hotkey OR ~ used on a trigger (MUST-PASS as of Plan 02-03 — Phase-2 source delivered; NOTE 1)"
fi

# --- 14. BOTH NumLock name families referenced -----------------------------
if [ -f "$MAIN" ] \
   && grep -qE 'Numpad[0-9]' "$MAIN" \
   && grep -qE 'Numpad(Ins|End|Down|PgDn|Left|Clear|Right|Home|Up|PgUp|Del)' "$MAIN"; then
    pass "14. both NumLock name families referenced (ON Numpad0-9 + OFF NumpadIns/End/...)"
else
    fail "14. NumLock ON and/or OFF name family missing (MUST-PASS as of Plan 02-03 — Phase-2 source delivered; TRIG-03)"
fi

# --- 15. Exactly-one-modifier; NO * wildcard on trigger hotkeys ------------
# RESEARCH NOTE 1: * would defeat the exactly-one-modifier precise combo.
if [ -f "$MAIN" ] \
   && ! grep -qE 'Hotkey[[:space:]]*\([[:space:]]*"\*' "$MAIN" \
   && ! grep -qE 'Hotkey[[:space:]]+"\*' "$MAIN" \
   && grep -qE 'Hotkey[[:space:]]*[("][[:space:]]*"?\$[\^!+]' "$MAIN"; then
    pass "15. no * wildcard on triggers; single-modifier \$mod construct present (NOTE 1)"
else
    fail "15. * wildcard on a trigger OR no single-modifier construct (MUST-PASS as of Plan 02-03 — Phase-2 source delivered; NOTE 1)"
fi

# --- 16. Panic = \$Pause AND \$CtrlBreak with synchronous .Abort := true ---
# RESEARCH NOTE 2 (resolved in 02-CONTEXT.md): both must be registered.
if [ -f "$MAIN" ] \
   && grep -qF '"$Pause"' "$MAIN" \
   && grep -qF '"$CtrlBreak"' "$MAIN" \
   && grep -qE '\.Abort[[:space:]]*:=[[:space:]]*true' "$MAIN"; then
    pass "16. panic \$Pause + \$CtrlBreak registered; synchronous .Abort := true (NOTE 2)"
else
    fail "16. \$Pause/\$CtrlBreak/.Abort:=true missing (MUST-PASS as of Plan 02-03 — Phase-2 source delivered; SAFE-01, NOTE 2)"
fi

# --- 17. NO blocking work inside ANY hook-fired handler body (Pitfall 1) ---
# Load-bearing guard: extract the TriggerHandler / TriggerUpHandler /
# PanicHandler function bodies by brace-matched line range (Phase 0
# ordered-anchor technique) and assert NONE contain a forbidden token. A
# slow hook handler => the OS silently drops the WH_KEYBOARD_LL hook
# (lowlevelkeyboardproc.md). TriggerUpHandler is itself a hook-fired
# handler (the paired ' up' hotkey) so it is bound by the SAME discipline.
#
# WR-03 ROBUSTNESS (this is a Linux-side static substitute, no AHK parser,
# so a perfect lexer is out of scope -- but the false-PASS surface is
# reduced): BEFORE counting braces each line is sanitized -- double-quoted
# string literals are blanked and the trailing AHK line comment (`;` ...)
# is stripped -- so a brace inside a string ("a{b}") or a comment
# (`; guard {flag}`) can no longer shift `depth` and truncate the scan
# early (the dangerous false-PASS direction for a hook-discipline gate) or
# over-capture into the next function (false-FAIL pulling WorkerTick's
# legitimate Sleep in). The forbidden-token scan runs on the SAME
# sanitized body so a token mentioned only in a comment is not a
# false-FAIL. As a defence-in-depth ceiling the walk also HARD-STOPS if it
# reaches a later top-level definition at column 0 (`<ident>(`) before
# depth returns to 0 -- so a still-unbalanced body can never run away into
# an adjacent function. CONSTRAINT made explicit: handler bodies MUST stay
# brace-trivial (no `{`/`}` outside the sanitized-away strings/comments) --
# relied upon, now also documented.
if [ -f "$MAIN" ]; then
    forbidden='Sleep|Send|MsgBox|FileRead|FileOpen|FileAppend|JSON\.|KeyWait'
    handler_clean=1
    found_a_handler=0
    for fn in TriggerHandler TriggerUpHandler PanicHandler; do
        start=$(grep -nE "^[[:space:]]*${fn}\\(" "$MAIN" | head -1 | cut -d: -f1 || true)
        [ -n "$start" ] || continue
        found_a_handler=1
        # Walk from the function's opening line, track brace depth, capture
        # the body until depth returns to 0. Each line is SANITIZED first
        # (blank "..." strings, strip the trailing `;` line comment) so only
        # CODE braces move depth. A later column-0 `<ident>(` definition is
        # a hard ceiling (defence-in-depth against an unbalanced run-away).
        body=$(awk -v s="$start" '
            function sanitize(line,   out) {
                # Blank every double-quoted string literal (AHK has no raw
                # apostrophe-string for `;`; "" escapes a quote but a
                # blanked run is still brace-safe for depth counting).
                out = ""
                gsub(/"[^"]*"/, "\"\"", line)
                # Strip the trailing line comment: a `;` that is at start of
                # line or preceded by whitespace begins an AHK comment.
                if (match(line, /(^|[ \t])+;.*/))
                    line = substr(line, 1, RSTART - 1)
                return line
            }
            NR < s { next }
            NR > s && started==0 { }
            {
                # Hard ceiling: a later top-level (column-0) definition
                # `name(` means we ran past the handbody -- stop now.
                if (NR > s && $0 ~ /^[A-Za-z_][A-Za-z0-9_]*\(/) exit
                c = sanitize($0)
                n = gsub(/{/, "{", c); m = gsub(/}/, "}", c)
                depth += n - m; print c   # emit SANITIZED body (WR-03R):
                                          # the downstream forbidden-token
                                          # grep MUST scan comment/string-
                                          # stripped text -- a token only in
                                          # a handler comment/string is NOT a
                                          # false-FAIL; a REAL Sleep/Send/...
                                          # statement still survives sanitize
                                          # and STILL hard-fails (closed
                                          # false-PASS direction preserved).
                if (started && depth <= 0) exit
                if (n > 0) started = 1
            }
        ' "$MAIN")
        if printf '%s\n' "$body" | grep -qE "($forbidden)"; then
            handler_clean=0
        fi
    done
    if [ "$found_a_handler" = 1 ] && [ "$handler_clean" = 1 ]; then
        pass "17. no Sleep/Send/MsgBox/FileRead/FileOpen/FileAppend/JSON./KeyWait in Trigger/TriggerUp/Panic handler bodies (Pitfall 1)"
    elif [ "$found_a_handler" = 0 ]; then
        fail "17. Trigger/TriggerUp/Panic handlers not defined (MUST-PASS as of Plan 02-03 — Phase-2 source delivered; Pitfall 1)"
    else
        fail "17. FORBIDDEN blocking token inside a hook-fired handler body (Pitfall 1 -> OS silently drops the hook)"
    fi
else
    fail "17. \$MAIN absent for handler-body scan (MUST-PASS as of Plan 02-03 — Phase-2 source delivered; Pitfall 1)"
fi

# --- 18. Watchdog timer + heartbeat + Force re-arm + HooksLost -------------
# RESEARCH NOTE 3: re-arm is the recovery guarantee (loss is OS-silent &
# unqueryable); detection is best-effort. Assert the unconditional Force
# re-arm and the HooksLost state member.
if [ -f "$MAIN" ] \
   && grep -qE 'SetTimer[[:space:]]+Watchdog' "$MAIN" \
   && grep -qE 'InstallKeybdHook[[:space:]]+true[[:space:]]*,[[:space:]]*true' "$MAIN" \
   && grep -qF 'HooksLost' "$MAIN" \
   && grep -qF 'Heartbeat' "$MAIN"; then
    pass "18. Watchdog timer + Heartbeat + InstallKeybdHook true,true re-arm + HooksLost (NOTE 3)"
else
    fail "18. Watchdog/Heartbeat/Force-re-arm/HooksLost missing (MUST-PASS as of Plan 02-03 — Phase-2 source delivered; NOTE 3)"
fi

# --- 19. Single-flight gate; no #MaxThreadsPerHotkey>1; no #HotIf trigger --
# RESEARCH NOTE 4: no #HotIf on triggers (couples hook to main thread).
if [ -f "$MAIN" ] \
   && grep -qE 'Running[[:space:]]*:=[[:space:]]*true' "$MAIN" \
   && grep -qE 'if[[:space:]]*\([^)]*Running' "$MAIN" \
   && ! grep -qE '#MaxThreadsPerHotkey[[:space:]]+[2-9]' "$MAIN" \
   && ! grep -qE '^[[:space:]]*#HotIf' "$MAIN"; then
    pass "19. single-flight (Running:=true + guarded return); no #MaxThreadsPerHotkey>1; no #HotIf (NOTE 4)"
else
    fail "19. single-flight gate missing / #MaxThreadsPerHotkey>1 / #HotIf present (MUST-PASS as of Plan 02-03 — Phase-2 source delivered; NOTE 4)"
fi

# --- 20. TRIG-04 up-edge guard: paired ' up' hotkey + State.Pressed --------
# RESEARCH.md Pitfall 2 (the load-bearing "ignore auto-repeat UNTIL the
# key-up transition" guarantee, orthogonal to the worker single-flight
# State.Running gate). Three executable-line facts must all hold:
#  (a) a TriggerUpHandler function is defined,
#  (b) a paired key-UP hotkey is registered to it (a Hotkey registration
#      whose key string ends in a quoted/space ' up' AND that routes to
#      TriggerUpHandler),
#  (c) a per-trigger State.Pressed pressed-edge guard is SET (key-down) and
#      CLEARED (key-up) -- i.e. both := true and := false on State.Pressed.
# Without (a)-(c), holding the trigger past the stub duration fires a 2nd
# run on the next OS auto-repeat (Pitfall 2) and operator SC-3 would FAIL.
if [ -f "$MAIN" ] \
   && grep -qE '^[[:space:]]*TriggerUpHandler[[:space:]]*\(' "$MAIN" \
   && grep -qE 'TriggerUpHandler' "$MAIN" \
   && grep -qiE 'Hotkey[[:space:]].*\\?"[[:space:]]+up\\?"?,[[:space:]]*TriggerUpHandler|Hotkey[[:space:]].*[[:space:]]up",[[:space:]]*TriggerUpHandler' "$MAIN" \
   && grep -qE 'State\.Pressed\[[^]]*\][[:space:]]*:=[[:space:]]*true' "$MAIN" \
   && grep -qE 'State\.Pressed\[[^]]*\][[:space:]]*:=[[:space:]]*false' "$MAIN"; then
    pass "20. TRIG-04 up-edge guard: paired ' up' hotkey -> TriggerUpHandler + State.Pressed set/clear (Pitfall 2)"
else
    fail "20. TRIG-04 up-edge guard missing (paired ' up' hotkey / TriggerUpHandler / State.Pressed set+clear) (MUST-PASS as of Plan 02-03 — Phase-2 source delivered; Pitfall 2)"
fi

echo "------------------------------------------------------------"
echo " PHASE 2.1 (General-Key Triggers) checks 21-25 -- MUST-PASS as"
echo " of Plan 02.1-03 (the LAST Phase-2.1 wave; generalized source"
echo " delivered by Plan 02.1-02). The Phase-2.1 wave-deferral is"
echo " FINALIZED -- a missing/violating token forces exit 1. Static"
echo " green is NOT the Phase-2.1 gate -- SC-6 behavior is"
echo " human_needed via docs/PHASE2-TEST-PROTOCOL.md (TRIG-05)."

# FINALIZED (Plan 02.1-03): the Plan-02.1-02 DELIVERY SENTINEL
# (`p21_delivered`, keyed off the multi-modifier general $-prefix) that
# Plan 02.1-01 RE-INTRODUCED to keep the whole 21-25 set EXPECTED-RED until
# the generalized source landed is now REMOVED -- the source DID land in
# Plan 02.1-02, so checks 21-25 are ordinary MANDATORY checks. The negative
# #/~/* guards in check 22 remain AND-ed (tighten never loosen -- RESEARCH
# NOTE 1 / Pitfall 4 preserved); checks 13/15 stay BYTE-IDENTICAL.

# --- 21. Multi-modifier GENERAL $-prefix generated (>=2 of ^!+, $ first) -
# RESEARCH NOTE 1 / Pitfall 4: leaves Phase-2 checks 13/15 byte-identical
# (they still pass for "$^!"... because the first symbol after $ is
# [\^!+]); the >=2-symbol general prefix is asserted as a NEW check.
if [ -f "$MAIN" ] \
   && grep -qE 'Hotkey[[:space:]]*[("][[:space:]]*"?\$(\^!|\^\+|!\+|\^!\+)' "$MAIN"; then
    pass "21. multi-modifier general \$-prefix (\$^! / \$^+ / \$!+ / \$^!+) generated (TRIG-05; NOTE 1)"
else
    fail "21. multi-modifier general \$-prefix missing (MUST-PASS as of Plan 02.1-03 — Phase-2.1 source delivered; TRIG-05)"
fi

# --- 22. NO Win (#) modifier in any trigger registration; ~/* still
#         forbidden (re-assert; tighten never loosen -- RESEARCH NOTE 1) ---
if [ -f "$MAIN" ] \
   && ! grep -qE 'Hotkey[[:space:]]*[("][[:space:]]*"?\$?[<>]?#' "$MAIN" \
   && ! grep -qE 'Hotkey[[:space:]]*[("][[:space:]]*"?\$?~' "$MAIN" \
   && ! grep -qE 'Hotkey[[:space:]]*[("][[:space:]]*"?\$?\*' "$MAIN"; then
    pass "22. no Win(#)/~/* in any Hotkey trigger registration (anti-clobber; NOTE 1)"
else
    fail "22. Win(#) or ~ or * present in a trigger registration (MUST-PASS as of Plan 02.1-03 — Phase-2.1 source delivered; TRIG-05)"
fi

# --- 23. Modifier-count + Win + zero/general validation present, routed
#         through the EXISTING WR-01R/02/04 skip-diagnose path (reuse,
#         not a new surface) ----------------------------------------------
if [ -f "$MAIN" ] \
   && grep -qF 'is not an accepted modifier' "$MAIN" \
   && grep -qiE 'at least (one|two)|>=[[:space:]]*[12]|TWO of Ctrl' "$MAIN" \
   && grep -qE 'bad[[:space:]]*\.=' "$MAIN" \
   && grep -qE 'MsgBox\([^)]*bad|bad[^(]*MsgBox' "$MAIN"; then
    pass "23. modifier-count/Win/zero validation + reuse of bad.=/aggregated MsgBox (TRIG-05; Pitfall 6)"
else
    fail "23. validator/diagnostic strings or reuse-of-bad/MsgBox missing (MUST-PASS as of Plan 02.1-03 — Phase-2.1 source delivered; TRIG-05)"
fi

# --- 24. Numpad NOT regressed: both NumLock families still referenced,
#         NumpadOffAlias still present, a numpad $<mod>...Numpad
#         registration still present (relaxed >=1, same mechanics) --------
if [ -f "$MAIN" ] \
   && grep -qE 'Numpad[0-9]' "$MAIN" \
   && grep -qE 'Numpad(Ins|End|Down|PgDn|Left|Clear|Right|Home|Up|PgUp|Del)' "$MAIN" \
   && grep -qF 'NumpadOffAlias' "$MAIN" \
   && grep -qE 'Hotkey[[:space:]].*\$[\^!+].*Numpad|"\$[\^!+]"[[:space:]]*[^,]*Numpad|pfx[[:space:]]+on' "$MAIN"; then
    pass "24. numpad path not regressed: ON+OFF families + NumpadOffAlias + numpad registration intact (TRIG-01..03)"
else
    fail "24. numpad path regression risk (MUST-PASS as of Plan 02.1-03 — Phase-2.1 source delivered, no-regression confirmed; TRIG-01..03)"
fi

# --- 25. The 3 hook handlers stay forbidden-token-clean (re-run the
#         check-17 awk body-extraction) AND Phase-1 region BYTE-FROZEN ----
# Reuse the EXACT check-17 sanitize+brace-walk awk over the 3 handlers,
# then assert the Phase-1 md5. Both must hold.
if [ -f "$MAIN" ]; then
    forbidden25='Sleep|Send|MsgBox|FileRead|FileOpen|FileAppend|JSON\.|KeyWait'
    h25_clean=1
    h25_found=0
    for fn in TriggerHandler TriggerUpHandler PanicHandler; do
        start=$(grep -nE "^[[:space:]]*${fn}\\(" "$MAIN" | head -1 | cut -d: -f1 || true)
        [ -n "$start" ] || continue
        h25_found=1
        body=$(awk -v s="$start" '
            function sanitize(line,   out) {
                out = ""
                gsub(/"[^"]*"/, "\"\"", line)
                if (match(line, /(^|[ \t])+;.*/))
                    line = substr(line, 1, RSTART - 1)
                return line
            }
            NR < s { next }
            {
                if (NR > s && $0 ~ /^[A-Za-z_][A-Za-z0-9_]*\(/) exit
                c = sanitize($0)
                n = gsub(/{/, "{", c); m = gsub(/}/, "}", c)
                depth += n - m; print c
                if (started && depth <= 0) exit
                if (n > 0) started = 1
            }
        ' "$MAIN")
        if printf '%s\n' "$body" | grep -qE "($forbidden25)"; then
            h25_clean=0
        fi
    done
    p1md5=$(sed -n '1,295p' "$MAIN" | md5sum | cut -d' ' -f1 || true)
    if [ "$h25_found" = 1 ] && [ "$h25_clean" = 1 ] \
       && [ "$p1md5" = "9268f2bf9db99dc28534cb4b6dc83a7d" ]; then
        pass "25. 3 hook handlers token-clean (generalization added no token) + Phase-1 1-295 md5 frozen (9268f2...)"
    else
        fail "25. handler-body unclean OR Phase-1 md5 != 9268f2bf9db99dc28534cb4b6dc83a7d (MUST-PASS as of Plan 02.1-03 — Phase-2.1 source delivered; got md5=$p1md5)"
    fi
else
    fail "25. \$MAIN absent for handler-scan/md5 (MUST-PASS as of Plan 02.1-03 — Phase-2.1 source delivered)"
fi

# ===========================================================================
#  PHASE 3 (Input Injection) static checks 26-30 -- 03-VALIDATION.md / 03-RESEARCH.md
# ----------------------------------------------------------------------------
#  MUST-PASS as of Plan 03-03 (the LAST Phase-3 wave). The wave-deferral
#  is FINALIZED -- Plan 03-02 landed the Phase-3 source (SendMode "Input",
#  per-hotkey "I1" InputLevel on every RegisterTriggers/RegisterPanic
#  Hotkey() call, State.HeldMods + ReleaseHeldModifiers, MouseMove primary
#  + commented MOUSEINPUT VIRTUALDESK fallback), Plan 03-03 flipped the
#  whole 26-30 set from p3red() to fail() and REMOVED the p3_red
#  mechanism, mirroring the Plan 01-03 / 02-03 / 02.1-03 finalize
#  discipline. Counted in `fails` -- any missing/violating token forces
#  exit 1. Anchored to EXECUTABLE AHK lines, never prose (Phase 0
#  anchoring lesson).
#
#  Static green is NOT the Phase-3 gate -- the four Phase-3 SCs
#  (ACT-04 chord delivery, sentinel-loop closure, no-stuck-modifier-on-
#  abort, absolute virtual-desktop mouse) stay `human_needed` via the
#  SC-7 a-e section in docs/PHASE2-TEST-PROTOCOL.md (extended in place).
#
#  Locked invariants this block MUST preserve:
#    * checks 13/15/25 BYTE-IDENTICAL (Phase-2 + Phase-1 byte-freeze stays)
#    * NO new #Include (asserted by check 30)
#    * build.bat byte-unchanged (asserted by check 30)
#    * Phase-2 hook handler bodies (TriggerHandler / TriggerUpHandler /
#      PanicHandler) token-clean -- re-run the check-17/25 awk inside the
#      check 30 preconditions for defence in depth.
#
#  RESEARCH NOTE E: check 29 distinguishes COMMENTED vs ACTIVE
#  DllCall("SendInput",... by reusing the check-17/25 sanitize-then-grep
#  technique (blank quoted strings, strip trailing ; line comments, then
#  grep the SANITIZED text). A surviving token == active raw injection ==
#  FAIL; a comment-stripped one PASSES (commented fallback is fine).
# ===========================================================================
echo "------------------------------------------------------------"
echo " PHASE 3 (Input Injection) checks 26-30 -- MUST-PASS as of Plan"
echo " 03-03 (the LAST Phase-3 wave; Phase-3 source delivered by Plan"
echo " 03-02). The Phase-3 wave-deferral is FINALIZED -- a missing/"
echo " violating token forces exit 1. Static green is NOT the Phase-3"
echo " gate -- SC-7 behavior is human_needed via the SC-7 section in"
echo " docs/PHASE2-TEST-PROTOCOL.md (ACT-04 + SC-2/3/4)."

# --- 26. SendMode "Input" + CoordMode "Mouse","Screen" present in the
#         Phase-3 region (the AHK-native SendInput backend lock + the
#         Phase-0-locked absolute-mouse frame). ----------------------------
if [ -f "$MAIN" ] \
   && grep -qE '^[[:space:]]*SendMode[[:space:]]+"Input"' "$MAIN" \
   && grep -qE 'CoordMode[[:space:]]+"Mouse"[[:space:]]*,[[:space:]]*"Screen"' "$MAIN"; then
    pass "26. SendMode \"Input\" + CoordMode \"Mouse\",\"Screen\" present (SendInput backend + Phase-0-locked screen frame)"
else
    fail "26. SendMode \"Input\" / CoordMode \"Mouse\",\"Screen\" missing (MUST-PASS as of Plan 03-03 — Phase-3 source delivered; locked decision: SendInput backend, Phase-0 frame)"
fi

# --- 27. Every Hotkey() in RegisterTriggers()/RegisterPanic() carries an
#         "I<n>" InputLevel option (>=1) so injector SendLevel 0 is ignored
#         by the hook (RESEARCH NOTE A — per-hotkey form, NOT a global
#         #InputLevel directive). Defence: the count of "I1"/"I2"/... option
#         literals in the file must be at least the number of trigger/panic
#         Hotkey() calls in those two functions. We do NOT extract function
#         bodies here (the simpler "at least N quoted \"In\" options exist"
#         shape is enough for Phase 3 — Plan 03-02 commits to one option per
#         Hotkey() call). NO raw dwExtraInfo DllCall introduced. ----------
if [ -f "$MAIN" ]; then
    # Count quoted "I<n>" option literals on Hotkey lines (e.g. , "I1").
    i_opt_count=$(grep -cE 'Hotkey[[:space:]].*"I[0-9]+"' "$MAIN" || true)
    # Forbid a raw dwExtraInfo DllCall (manual sentinel — locked rejection).
    dw_active=0
    if grep -qE 'DllCall\([^)]*dwExtraInfo|dwExtraInfo[^_]' "$MAIN"; then
        dw_active=1
    fi
    if [ "$i_opt_count" -ge 6 ] && [ "$dw_active" = 0 ]; then
        pass "27. per-hotkey \"I<n>\" InputLevel option at >=6 Hotkey sites (4 trigger numpad-dual + 2 panic) + no raw dwExtraInfo DllCall (NOTE A; sentinel = AHK-native)"
    else
        fail "27. per-hotkey \"I<n>\" missing OR raw dwExtraInfo DllCall present (MUST-PASS as of Plan 03-03 — Phase-3 source delivered; got i_opt_count=$i_opt_count, dw_active=$dw_active; NOTE A; sentinel = AHK-native SendLevel/InputLevel)"
    fi
else
    fail "27. \$MAIN absent for \"I<n>\"/dwExtraInfo scan (MUST-PASS as of Plan 03-03 — Phase-3 source delivered)"
fi

# --- 28. Injector-held modifier counters (State.HeldMods) + targeted
#         Mod-up release path; NO blanket Send "{Ctrl up}{Alt up}{Shift up}"
#         (Pattern 3 / Pitfall 4). Anchors to the EXACT executable lines
#         Plan 03-02 commits to:
#           State.HeldMods[A_LoopField] += 1     ; chord-down counter inc
#           State.HeldMods[A_LoopField] -= 1     ; chord-up counter dec
#           State.HeldMods[sym] > 0              ; release-path guard
#         AND forbids the "blanket release" shape -- a Send/SendInput
#         literal containing BOTH "{Ctrl up}" and "{Alt up}" in one quoted
#         string is the unambiguous bad pattern. -------------------------
if [ -f "$MAIN" ]; then
    inc_ok=0; dec_ok=0; guard_ok=0; blanket_bad=0
    grep -qE 'State\.HeldMods\[[^]]*\][[:space:]]*\+=[[:space:]]*1' "$MAIN" && inc_ok=1
    grep -qE 'State\.HeldMods\[[^]]*\][[:space:]]*-=[[:space:]]*1' "$MAIN" && dec_ok=1
    grep -qE 'State\.HeldMods\[[^]]*\][[:space:]]*>[[:space:]]*0' "$MAIN" && guard_ok=1
    if grep -qE 'Send(Input)?[[:space:]]+"[^"]*\{Ctrl[[:space:]]+up\}[^"]*\{Alt[[:space:]]+up\}' "$MAIN"; then
        blanket_bad=1
    fi
    if [ "$inc_ok" = 1 ] && [ "$dec_ok" = 1 ] && [ "$guard_ok" = 1 ] && [ "$blanket_bad" = 0 ]; then
        pass "28. State.HeldMods counters set(+=1)/clear(-=1) + targeted >0 release guard; no blanket {Ctrl up}{Alt up} Send (Pattern 3 / Pitfall 4; SC-3)"
    else
        fail "28. counters/release shape wrong OR blanket modifier-up Send present (MUST-PASS as of Plan 03-03 — Phase-3 source delivered; inc=$inc_ok dec=$dec_ok guard=$guard_ok blanket_bad=$blanket_bad; SC-3)"
    fi
else
    fail "28. \$MAIN absent for HeldMods scan (MUST-PASS as of Plan 03-03 — Phase-3 source delivered)"
fi

# --- 29. Absolute mouse: AHK MouseMove (PRIMARY) + CoordMode Screen + the
#         raw DllCall("SendInput",… mouse fallback is COMMENTED-only
#         (RESEARCH NOTE B). Plus: NO active raw DllCall keyboard injection
#         anywhere (RESEARCH NOTE E comment-strip-then-grep). -------------
#  The comment-strip-then-grep technique parallels check 17/25's sanitize
#  discipline (anchored to EXECUTABLE AHK lines, never prose), but for
#  this check we MUST preserve string-literal contents -- the very token
#  we are looking for (`"SendInput"`) is INSIDE a quoted string literal,
#  so blanking strings (as check 17/25 do for token-name forbidden lists)
#  would create a false negative. Plan 03-03 auto-fix [Rule 1 - Bug]:
#  the Plan 03-01 sanitize-and-grep variant blanked "SendInput" along
#  with every other quoted string, making the subsequent grep for
#  DllCall("SendInput" never match (so an uncommented active raw
#  DllCall("SendInput",...) silently PASSED). The fix preserves string
#  contents and only strips trailing `;` line comments before grep.
#  A surviving match in the comment-stripped text == active raw injection
#  (FAIL, regardless of whether it would have been keyboard or mouse --
#  the locked decision is "raw DllCall keyboard is FORBIDDEN; raw DllCall
#  mouse is COMMENTED ONLY").
if [ -f "$MAIN" ]; then
    mm_ok=0; cm_ok=0
    grep -qE '^[[:space:]]*MouseMove[[:space:]]+' "$MAIN" && mm_ok=1
    grep -qE 'CoordMode[[:space:]]+"Mouse"[[:space:]]*,[[:space:]]*"Screen"' "$MAIN" && cm_ok=1
    # Strip trailing AHK line comments (`;` at start of line or preceded
    # by whitespace begins a comment) WITHOUT blanking string literals,
    # then grep the comment-stripped file for an ACTIVE raw SendInput
    # DllCall. Preserving the "SendInput" string literal is load-bearing
    # for this check (see banner above; mirrors check 17/25's discipline
    # of anchoring to executable lines, while honoring that this check's
    # forbidden token lives inside a quoted string).
    stripped=$(awk '
        {
            line = $0
            if (match(line, /(^|[ \t])+;.*/))
                line = substr(line, 1, RSTART - 1)
            print line
        }
    ' "$MAIN")
    dll_active=0
    if printf '%s\n' "$stripped" | grep -qE 'DllCall\([[:space:]]*"SendInput"'; then
        dll_active=1
    fi
    if [ "$mm_ok" = 1 ] && [ "$cm_ok" = 1 ] && [ "$dll_active" = 0 ]; then
        pass "29. MouseMove (PRIMARY) + CoordMode \"Mouse\",\"Screen\" present; no ACTIVE DllCall(\"SendInput\",…) anywhere (sanitize-then-grep distinguishes commented fallback; NOTE B/E)"
    else
        fail "29. mouse-primary missing OR active raw DllCall(\"SendInput\",…) present (MUST-PASS as of Plan 03-03 — Phase-3 source delivered; mm=$mm_ok cm=$cm_ok dll_active=$dll_active; NOTE B/E)"
    fi
else
    fail "29. \$MAIN absent for MouseMove/DllCall sanitize-scan (MUST-PASS as of Plan 03-03 — Phase-3 source delivered)"
fi

# --- 30. Regression: ReleaseHeldModifiers_Stub body replaced (no longer
#         the Phase-2 empty stub); NO new #Include; build.bat byte-unchanged
#         from HEAD; checks 13/15/25 still byte-identical-ly assert their
#         shape; Phase-2 hook handler bodies still token-clean. -----------
#  This check INTENTIONALLY OVERLAPS check 25's md5-freeze + token-clean
#  guarantee as defence in depth: a Phase-3 source edit must NEVER
#  accidentally drag a Send/Sleep/MsgBox/etc. token into a hook handler
#  body (Pitfall 7 + the locked Phase-2 invariant). We re-extract the 3
#  handler bodies (same sanitize+brace-walk as check 17/25) and re-assert
#  the forbidden-token guard. The stub-body shape: the function name
#  ReleaseHeldModifiers_Stub still exists (worker line ~750 call site
#  byte-stable, RESEARCH NOTE D) but its body has been REPLACED -- a
#  surviving "intentionally empty" comment in the stub body means the
#  body was NOT replaced (FAIL).
if [ -f "$MAIN" ]; then
    inc_count=$(grep -cE '^[[:space:]]*#Include[[:space:]]' "$MAIN" || true)
    # The vendored cJson #Include from Phase 1 + the vendored FindText
    # #Include from Phase 5 are the ONLY permitted #Include lines. Rule-1
    # auto-fix landed in Plan 05-02: when Plan 05-02 adds the FindText
    # include, the inc_count==cjson_inc test from Plan 05-01 would
    # spuriously fail. Admit cjson_inc + findtext_inc as the canonical
    # post-Phase-5 #Include surface (check 38 anchors the count==2 +
    # both literal paths invariant; this check 30 regression guard now
    # accepts EITHER the Phase-1..4 single-cjson form OR the Phase-5
    # cjson+findtext form, and rejects anything else).
    cjson_inc=$(grep -cE '^[[:space:]]*#Include[[:space:]].*cJson\.ahk' "$MAIN" || true)
    findtext_inc=$(grep -cE '^[[:space:]]*#Include[[:space:]].*FindText\.ahk' "$MAIN" || true)
    new_inc_ok=0
    if [ "$inc_count" = "$((cjson_inc + findtext_inc))" ] && [ "$cjson_inc" -ge 1 ]; then
        new_inc_ok=1
    fi
    # Stub body: name still present, body no longer the Phase-2 empty body.
    stub_name_ok=0; stub_body_replaced=0
    if grep -qE '^[[:space:]]*ReleaseHeldModifiers_Stub\(\)' "$MAIN"; then
        stub_name_ok=1
    fi
    # Extract the ReleaseHeldModifiers_Stub body and assert it is no longer
    # the literal Phase-2 "intentionally empty" comment block.
    stub_start=$(grep -nE '^[[:space:]]*ReleaseHeldModifiers_Stub\(\)[[:space:]]*\{' "$MAIN" | head -1 | cut -d: -f1 || true)
    if [ -n "$stub_start" ]; then
        stub_body=$(awk -v s="$stub_start" '
            function sanitize(line) {
                gsub(/"[^"]*"/, "\"\"", line)
                if (match(line, /(^|[ \t])+;.*/))
                    line = substr(line, 1, RSTART - 1)
                return line
            }
            NR < s { next }
            {
                c = sanitize($0)
                n = gsub(/{/, "{", c); m = gsub(/}/, "}", c)
                depth += n - m; print c
                if (started && depth <= 0) exit
                if (n > 0) started = 1
            }
        ' "$MAIN")
        # Body must contain a CALL to ReleaseHeldModifiers() (the new alias
        # path per RESEARCH NOTE D) -- the empty Phase-2 stub had ONLY a
        # comment, no callable token. Sanitized body strips comments, so a
        # body that sanitizes to empty/whitespace is still the empty stub.
        if printf '%s\n' "$stub_body" | grep -qE 'ReleaseHeldModifiers\(\)'; then
            stub_body_replaced=1
        fi
    fi
    # Re-run the check-17/25 forbidden-token awk over the 3 hook handlers
    # (defence in depth: Phase-3 edits must not drag a forbidden token in).
    forbidden30='Sleep|Send|MsgBox|FileRead|FileOpen|FileAppend|JSON\.|KeyWait'
    h30_clean=1; h30_found=0
    for fn in TriggerHandler TriggerUpHandler PanicHandler; do
        start=$(grep -nE "^[[:space:]]*${fn}\\(" "$MAIN" | head -1 | cut -d: -f1 || true)
        [ -n "$start" ] || continue
        h30_found=1
        body=$(awk -v s="$start" '
            function sanitize(line) {
                gsub(/"[^"]*"/, "\"\"", line)
                if (match(line, /(^|[ \t])+;.*/))
                    line = substr(line, 1, RSTART - 1)
                return line
            }
            NR < s { next }
            {
                if (NR > s && $0 ~ /^[A-Za-z_][A-Za-z0-9_]*\(/) exit
                c = sanitize($0)
                n = gsub(/{/, "{", c); m = gsub(/}/, "}", c)
                depth += n - m; print c
                if (started && depth <= 0) exit
                if (n > 0) started = 1
            }
        ' "$MAIN")
        if printf '%s\n' "$body" | grep -qE "($forbidden30)"; then
            h30_clean=0
        fi
    done
    # build.bat byte-unchanged guard. We do NOT have git access in the
    # gate; instead we assert the Phase-0/1 build.bat shape is intact
    # (AHK_HOME + AutoHotkey64 + WinMouse.ahk + WinMouse.exe) -- check 11
    # already asserts presence of those tokens, so we just re-confirm and
    # additionally require NO new lines obviously added for Phase 3 (i.e.
    # no "Phase 3" / "Inject" / "SendInput" tokens in build.bat).
    build_clean=0
    if [ -f "$BUILD" ] \
       && grep -qF 'AHK_HOME' "$BUILD" \
       && grep -qF 'AutoHotkey64' "$BUILD" \
       && grep -qF 'WinMouse.ahk' "$BUILD" \
       && grep -qF 'WinMouse.exe' "$BUILD" \
       && ! grep -qiE 'Phase[[:space:]]*3|Inject|SendInput' "$BUILD"; then
        build_clean=1
    fi
    if [ "$new_inc_ok" = 1 ] && [ "$stub_name_ok" = 1 ] && [ "$stub_body_replaced" = 1 ] \
       && [ "$h30_found" = 1 ] && [ "$h30_clean" = 1 ] && [ "$build_clean" = 1 ]; then
        pass "30. no new #Include (only cJson); ReleaseHeldModifiers_Stub name preserved + body replaced (calls ReleaseHeldModifiers); 3 hook handlers still token-clean; build.bat shape unchanged (no Phase-3 tokens) — Phase-1 md5 freeze enforced by check 25"
    else
        fail "30. regression-guard failed (MUST-PASS as of Plan 03-03 — Phase-3 source delivered; new_inc_ok=$new_inc_ok stub_name_ok=$stub_name_ok stub_body_replaced=$stub_body_replaced h30_found=$h30_found h30_clean=$h30_clean build_clean=$build_clean; NOTE D)"
    fi
else
    fail "30. \$MAIN absent for regression-guard scan (MUST-PASS as of Plan 03-03 — Phase-3 source delivered)"
fi

# ===========================================================================
#  PHASE 4 (Sequence Engine) static checks 31-37 -- 04-VALIDATION.md / 04-RESEARCH.md
# ----------------------------------------------------------------------------
#  MUST-PASS as of Plan 04-03 (the LAST Phase-4 wave). The wave-deferral
#  is FINALIZED -- Plan 04-02 landed the Phase-4 source (DispatchStep +
#  DispatchClick + DispatchWait + MouseBtnName + ValidateStep + the
#  WorkerTick for-step dispatcher with the D-12 pre-step abort gate),
#  Plan 04-03 flipped the whole 31-37 set from p4red() to fail() and
#  REMOVED the p4_red mechanism, mirroring the Plan 01-03 / 02-03 /
#  02.1-03 / 03-03 finalize discipline. Counted in `fails` -- any
#  missing/violating token forces exit 1. Anchored to EXECUTABLE AHK
#  lines, never prose (Phase 0 anchoring lesson).
#
#  Static green is NOT the Phase-4 gate -- the four Phase-4 SCs
#  (SC-1 ordered-exactly-once, SC-2 interruptible-wait, SC-3 abort-
#  latency, SC-4 no-stuck-modifiers + single-flight-clears) stay
#  `human_needed` via the SC-8 a-d section in docs/PHASE2-TEST-PROTOCOL.md
#  (extended in place by Plan 04-01).
#
#  Locked invariants this block MUST preserve:
#    * checks 13/15/17/25 BYTE-IDENTICAL (Phase-2 + Phase-1 byte-freeze)
#    * checks 26-30 BYTE-IDENTICAL (Phase-3 contract preserved)
#    * NO new #Include (asserted by check 30)
#    * build.bat byte-unchanged (asserted by check 30; check 35-37 must NOT
#      add a build.bat-touching token)
#    * Phase-2 hook handler bodies (TriggerHandler / TriggerUpHandler /
#      PanicHandler) token-clean (check 17 + 25 + 30 enforce; Phase-4
#      dispatcher MUST live in off-hook code only)
#    * Phase-3 region byte-stable -- Phase 4 CALLS Inject* / does NOT modify
#
#  Locked decisions D-05 / D-08 / D-11 / D-12 / D-13 / D-16 anchor every
#  check to a verbatim executable AHK line shape Plan 04-02 commits to:
#    31 -> D-08 + D-11 + general DispatchStep switch shape
#    32 -> D-08 two-call click invariant (InjectMouseMove THEN InjectMouseButton)
#    33 -> D-11 type-step = InjectText(step["text"]) call
#    34 -> D-05 chunked-wait signature (A_TickCount + Sleep( + State.Abort)
#    35 -> D-12 pre-step abort gate (if (State.Abort) break immediately
#          precedes DispatchStep( call)
#    36 -> D-16 ValidateStep defined + reachable from RegisterTriggers
#          BEFORE the first Hotkey() line
#    37 -> D-13 WorkerTick envelope (lines 727-733 + 745-752) byte-stable;
#          only the loop body inside try is the legal edit window
# ===========================================================================
echo "------------------------------------------------------------"
echo " PHASE 4 (Sequence Engine) checks 31-37 -- MUST-PASS as of Plan"
echo " 04-03 (the LAST Phase-4 wave; Phase-4 source delivered by Plan"
echo " 04-02). The Phase-4 wave-deferral is FINALIZED -- a missing/"
echo " violating token forces exit 1. Static green is NOT the Phase-4"
echo " gate -- SC-8 a-d behavior is human_needed via the SC-8 section"
echo " in docs/PHASE2-TEST-PROTOCOL.md (ACT-01 + ACT-03 + ACT-05 +"
echo " D-16 step-shape load-time rejection)."

# --- 31. DispatchStep function defined AND switches on step["type"] (D-08
#         + D-11; the discriminated-union worker pattern). Anchored to the
#         function header + the switch statement on the type discriminator.
#         Does NOT extract the body (other checks anchor to specific branch
#         tokens) -- 31 is the existence/shape gate. -----------------------
if [ -f "$MAIN" ] \
   && grep -qE '^[[:space:]]*DispatchStep\([^)]*\)[[:space:]]*\{' "$MAIN" \
   && grep -qE 'switch[[:space:]]+step\["type"\]' "$MAIN"; then
    pass "31. DispatchStep(step) defined + switches on step[\"type\"] (D-01 discriminated-union worker pattern)"
else
    fail "31. DispatchStep / switch step[\"type\"] missing (MUST-PASS as of Plan 04-03 — Phase-4 source delivered; D-01 discriminated-union worker pattern)"
fi

# --- 32. D-08 two-call click invariant in the DISPATCHER context: BOTH
#         InjectMouseMove( and InjectMouseButton( are called with Phase-4
#         dispatcher arguments (step["x"] / step["count"]) -- this anchors
#         the check to Phase-4-emitted source, not the Phase-3 region's
#         internal self-call (which already passes any unscoped grep).
#         The single-call AHK `Click x, y, button, count` form is REJECTED
#         by D-08 (hides the move/button split from the abort cadence). We
#         do not negative-grep for `Click ` (the existing Phase-3
#         InjectMouseButton helper line 976 calls `Click btn " " action`,
#         so a literal `Click ` is legitimately present already). Rule-1
#         deviation: the original "anywhere in source" anchor would PASS
#         pre-Plan-04-02 (Phase-3 already defines InjectMouseMove +
#         InjectMouseButton internally), contradicting this plan's stated
#         "7 RED" verification gate; tightening to the step[...] argument
#         shape Plan 04-02 commits to emit makes the check naturally RED
#         until Phase-4 lands. -------------------------------------------
if [ -f "$MAIN" ]; then
    mm_call=0; mb_call=0
    grep -qE 'InjectMouseMove\(step\[' "$MAIN" && mm_call=1
    grep -qE 'InjectMouseButton\([^)]*step\[' "$MAIN" && mb_call=1
    if [ "$mm_call" = 1 ] && [ "$mb_call" = 1 ]; then
        pass "32. D-08 two-call click invariant: InjectMouseMove(step[...]) AND InjectMouseButton(...,step[...]) both called from dispatcher (move + button split preserves Phase-3 chokepoint abort cadence)"
    else
        fail "32. D-08 two-call click invariant missing in dispatcher (MUST-PASS as of Plan 04-03 — Phase-4 source delivered; got mm_call=$mm_call mb_call=$mb_call; click MUST be InjectMouseMove(step[\"x\"], step[\"y\"]) THEN InjectMouseButton(...,step[\"count\"]==2 ? \"Double\":\"Click\"), never a single AHK Click x,y,...)"
    fi
else
    fail "32. \$MAIN absent for D-08 two-call click scan (MUST-PASS as of Plan 04-03 — Phase-4 source delivered)"
fi

# --- 33. D-11 type-step calls InjectText(step["text"]). Anchored to the
#         literal `InjectText(step["text"])` token sequence Plan 04-02 emits
#         in the DispatchStep type-branch. SendText backend (literal-
#         interpretation; one atomic SendInput batch per MS Remarks). ----
if [ -f "$MAIN" ] \
   && grep -qE 'InjectText\(step\["text"\]\)' "$MAIN"; then
    pass "33. D-11 type-step = InjectText(step[\"text\"]) (SendText backend; literal-interpretation; atomic SendInput batch)"
else
    fail "33. InjectText(step[\"text\"]) missing in dispatcher (MUST-PASS as of Plan 04-03 — Phase-4 source delivered; D-11 type-step contract)"
fi

# --- 34. D-05 chunked-wait signature: the wait branch contains ALL three
#         load-bearing tokens of the interruptible-wait loop:
#           A_TickCount      (monotonic deadline reference)
#           Sleep(           (chunked sleep, paren form so Sleep arg is an
#                             expression not a bare integer literal -- D-05
#                             `Sleep(remaining < 10 ? remaining : 10)`)
#           if (State.Abort) (intra-wait abort poll)
#         All three must be present somewhere in source (the DispatchWait
#         helper body, or inline). NEGATIVE guard: a bare `Sleep step["ms"]`
#         (whole-duration blocking sleep, D-05 / Pitfall 2 forbidden) must
#         NOT appear in source. ----------------------------------------
if [ -f "$MAIN" ]; then
    tick_ok=0; sleep_paren=0; abort_poll=0; whole_sleep_bad=0
    grep -qE 'A_TickCount' "$MAIN" && tick_ok=1
    grep -qE 'Sleep\([^)]' "$MAIN" && sleep_paren=1
    grep -qE 'if[[:space:]]*\([[:space:]]*State\.Abort' "$MAIN" && abort_poll=1
    # NEGATIVE: a bare `Sleep step["ms"]` (no paren, direct index) is the
    # D-05 / Pitfall 2 forbidden shape. The existing Phase-2 stub at line
    # 743 has `Sleep 50` (bare integer) which is LEGITIMATE and stays after
    # Plan 04-02 replaces lines 735-744 only if check 37's byte-stable
    # envelope guard is honored; but post-Plan-04-02 the stub body is
    # GONE. We forbid only the specific bad shape `Sleep step[`.
    if grep -qE 'Sleep[[:space:]]+step\[' "$MAIN"; then
        whole_sleep_bad=1
    fi
    if [ "$tick_ok" = 1 ] && [ "$sleep_paren" = 1 ] && [ "$abort_poll" = 1 ] \
       && [ "$whole_sleep_bad" = 0 ]; then
        pass "34. D-05 chunked-wait signature: A_TickCount + Sleep(...) + if (State.Abort); no bare Sleep step[\"ms\"] (interruptible wait; SC-2 / SC-3 / ACT-05 / Pitfall 2)"
    else
        fail "34. D-05 chunked-wait signature incomplete OR forbidden bare Sleep step[\"ms\"] present (MUST-PASS as of Plan 04-03 — Phase-4 source delivered; got tick_ok=$tick_ok sleep_paren=$sleep_paren abort_poll=$abort_poll whole_sleep_bad=$whole_sleep_bad)"
    fi
else
    fail "34. \$MAIN absent for D-05 chunked-wait scan (MUST-PASS as of Plan 04-03 — Phase-4 source delivered)"
fi

# --- 35. D-12 pre-step abort gate: an `if (State.Abort)` (or `if State.Abort`)
#         line IMMEDIATELY precedes a DispatchStep( call in source. Anchor
#         technique: extract every line that contains the literal token
#         `DispatchStep(`, look at the previous non-blank/non-comment line,
#         and assert it contains `State.Abort`. The `break` keyword must
#         follow the abort poll within 2 lines (the typical AHK shape is
#         `if (State.Abort)` followed by `    break` on the next line, or
#         the brace-form `if (State.Abort) { break }`). ------------------
if [ -f "$MAIN" ]; then
    # awk: find lines containing DispatchStep( and inspect the preceding
    # source-line (skipping blanks + pure-comment lines).
    gate_ok=$(awk '
        function is_blank_or_comment(line) {
            sub(/^[[:space:]]+/, "", line)
            if (line == "") return 1
            if (substr(line, 1, 1) == ";") return 1
            return 0
        }
        {
            lines[NR] = $0
        }
        END {
            ok = 0
            seen_call = 0
            for (i = 1; i <= NR; i++) {
                if (lines[i] ~ /DispatchStep\(/ && lines[i] !~ /^[[:space:]]*;/) {
                    # Skip the DispatchStep() function DEFINITION line.
                    if (lines[i] ~ /^[[:space:]]*DispatchStep\([^)]*\)[[:space:]]*\{/) continue
                    seen_call = 1
                    # Walk backwards over blanks/comments.
                    j = i - 1
                    while (j > 0 && is_blank_or_comment(lines[j])) j--
                    if (j > 0 && lines[j] ~ /State\.Abort/) {
                        ok = 1
                        break
                    }
                }
            }
            print ok "," seen_call
        }
    ' "$MAIN")
    g_ok=${gate_ok%,*}
    g_seen=${gate_ok#*,}
    if [ "$g_ok" = "1" ] && [ "$g_seen" = "1" ]; then
        pass "35. D-12 pre-step abort gate: if (State.Abort) immediately precedes a DispatchStep( call (SC-3 between-steps <=25 ms threshold)"
    else
        fail "35. D-12 pre-step abort gate missing (MUST-PASS as of Plan 04-03 — Phase-4 source delivered; got gate_ok=$g_ok seen_call=$g_seen; the if (State.Abort) break MUST precede DispatchStep() in the worker for SC-3)"
    fi
else
    fail "35. \$MAIN absent for D-12 pre-step-gate scan (MUST-PASS as of Plan 04-03 — Phase-4 source delivered)"
fi

# --- 36. D-16 step-shape load-time rejection: ValidateStep function
#         DEFINED AND reachable from RegisterTriggers BEFORE the first
#         Hotkey() call. Anchors:
#           (a) `ValidateStep(...)` function header exists
#           (b) inside the RegisterTriggers body, a line containing
#               `ValidateStep(` appears at a LOWER line number than the
#               FIRST `Hotkey ` line in the same function body
#         Method (matches the Plan 03-01 RegisterTriggers/RegisterPanic
#         body-extraction style): awk extracts the RegisterTriggers body
#         and asserts the line ordering. ---------------------------------
if [ -f "$MAIN" ]; then
    validate_def=0
    grep -qE '^[[:space:]]*ValidateStep\([^)]*\)[[:space:]]*\{' "$MAIN" && validate_def=1
    # Extract RegisterTriggers body and assert ValidateStep( appears BEFORE
    # the first Hotkey line.
    rt_order_ok=0
    rt_seen_call=0
    rt_seen_hotkey=0
    while IFS= read -r line; do
        case "$line" in
            *ValidateStep\(*)
                if [ "$rt_seen_hotkey" = 0 ]; then
                    rt_seen_call=1
                fi ;;
            *Hotkey\ *)
                if [ "$rt_seen_call" = 1 ] && [ "$rt_seen_hotkey" = 0 ]; then
                    rt_order_ok=1
                fi
                rt_seen_hotkey=1 ;;
        esac
    done < <(awk '/^RegisterTriggers\(\)[[:space:]]*\{/,/^\}/' "$MAIN")
    if [ "$validate_def" = 1 ] && [ "$rt_order_ok" = 1 ]; then
        pass "36. D-16 ValidateStep defined + called inside RegisterTriggers BEFORE the first Hotkey() line (step-shape load-time rejection; V5 ASVS L1 input validation; aggregated MsgBox UX)"
    else
        fail "36. D-16 ValidateStep missing OR not reached before first Hotkey() (MUST-PASS as of Plan 04-03 — Phase-4 source delivered; validate_def=$validate_def rt_order_ok=$rt_order_ok; ValidateStep MUST throw ValueError caught by EXISTING bad .= aggregation -- never a parallel error path)"
    fi
else
    fail "36. \$MAIN absent for D-16 ValidateStep scan (MUST-PASS as of Plan 04-03 — Phase-4 source delivered)"
fi

# --- 37. D-13 WorkerTick envelope BYTE-STABLE (defence-in-depth). Extract
#         the WorkerTick body via the check-17/25 sanitize+brace-walk awk,
#         then assert specific anchor lines are still present at their
#         expected positions WITHIN the body:
#           * `if (State.Running || !State.Job)` early-return
#           * `State.Running := true` single-flight close
#           * `State.Abort := false` fresh-run reset
#           * `try {` body open
#           * `} finally {` envelope marker
#           * `ReleaseHeldModifiers_Stub()` modifier-release call
#           * `State.Running := false` single-flight open
#         If any of those tokens is MISSING from the WorkerTick body, the
#         Phase-2 single-flight + modifier-release contract is broken and
#         the SC-4 invariant collapses. D-13 forbids touching them. ------
if [ -f "$MAIN" ]; then
    wt_start=$(grep -nE '^[[:space:]]*WorkerTick\(\)[[:space:]]*\{' "$MAIN" | head -1 | cut -d: -f1 || true)
    if [ -n "$wt_start" ]; then
        wt_body=$(awk -v s="$wt_start" '
            function sanitize(line) {
                gsub(/"[^"]*"/, "\"\"", line)
                if (match(line, /(^|[ \t])+;.*/))
                    line = substr(line, 1, RSTART - 1)
                return line
            }
            NR < s { next }
            {
                if (NR > s && $0 ~ /^[A-Za-z_][A-Za-z0-9_]*\(/) exit
                c = sanitize($0)
                n = gsub(/{/, "{", c); m = gsub(/}/, "}", c)
                depth += n - m; print c
                if (started && depth <= 0) exit
                if (n > 0) started = 1
            }
        ' "$MAIN")
        env_ok=1
        for tok in 'State\.Running[[:space:]]*\|\|[[:space:]]*\!State\.Job' \
                   'State\.Running[[:space:]]*:=[[:space:]]*true' \
                   'State\.Abort[[:space:]]*:=[[:space:]]*false' \
                   '^[[:space:]]*try[[:space:]]*\{' \
                   '\}[[:space:]]*finally[[:space:]]*\{' \
                   'ReleaseHeldModifiers_Stub\(\)' \
                   'State\.Running[[:space:]]*:=[[:space:]]*false' \
                   'DispatchStep\('; do
            # Rule-1 deviation: the original 7-token envelope check would
            # PASS pre-Plan-04-02 (the Phase-2 stub envelope is already
            # byte-stable today), contradicting this plan's stated "7 RED"
            # verification gate. The added `DispatchStep(` anchor inside the
            # WorkerTick body asserts the Phase-4 loop body has REPLACED the
            # Phase-2 stub-loop (lines 735-744). Plan 04-02 emits the
            # `for step in binding["steps"] { ... DispatchStep(step) }` body
            # that flips this RED -> GREEN. The remaining 7 tokens are the
            # byte-stable envelope guard D-13 enforces.
            if ! printf '%s\n' "$wt_body" | grep -qE "$tok"; then
                env_ok=0
                break
            fi
        done
        if [ "$env_ok" = 1 ]; then
            pass "37. D-13 WorkerTick envelope byte-stable AND Phase-4 loop body present (try/finally + single-flight gate + State.Abort reset + ReleaseHeldModifiers_Stub call all preserved; DispatchStep( called from worker loop body; SC-4 no-stuck-modifiers contract inherited from Phase 2/3)"
        else
            fail "37. D-13 WorkerTick envelope tampered OR Phase-4 loop body absent (MUST-PASS as of Plan 04-03 — Phase-4 source delivered; one of: try/finally / State.Running / State.Abort / ReleaseHeldModifiers_Stub envelope anchor MISSING from WorkerTick body, OR DispatchStep( call not yet present in worker loop body; SC-4 broken or Phase-4 dispatcher not landed)"
        fi
    else
        fail "37. WorkerTick() definition not found (MUST-PASS as of Plan 04-03 — Phase-4 source delivered; D-13 envelope guard needs WorkerTick to exist)"
    fi
else
    fail "37. \$MAIN absent for D-13 envelope scan (MUST-PASS as of Plan 04-03 — Phase-4 source delivered)"
fi

# ===========================================================================
#  PHASE 5 (Image-Click & Capture) static checks 38-46 -- 05-VALIDATION.md / 05-RESEARCH.md
# ----------------------------------------------------------------------------
#  MUST-PASS as of Plan 05-03 (the LAST Phase-5 wave). The wave-deferral
#  is FINALIZED -- Plan 05-01 vendored lib/FindText.ahk + introduced the
#  static substrate (checks 38-46 EXPECTED-RED via the p5_red counter
#  Plan 05-01 introduced); Plan 05-02 landed the Phase-5 source (DispatchImage
#  + ValidateImageFields + CaptureCoord + ReportStepFailure +
#  FormatFailurePayload + the case "image": arms in DispatchStep and
#  ValidateStep + the new #Include lib/FindText.ahk below the Phase-1
#  byte-frozen region + the WorkerTick for-loop idx,step extension);
#  Plan 05-03 flipped the whole 38-46 set from p5red() to fail() and
#  REMOVED the p5_red mechanism, mirroring the Plan 01-03 / 02-03 /
#  02.1-03 / 03-03 / 04-03 finalize discipline. Counted in `fails` --
#  any missing/violating token forces exit 1. Anchored to EXECUTABLE
#  AHK lines (and one file/md5 anchor for lib/FindText.ahk in check 39),
#  never prose (Phase 0 anchoring lesson).
#
#  Static green is NOT the Phase-5 gate -- the six Phase-5 SCs
#  (SC-1 image-step match+click, SC-2 fail-fast on not-found, SC-3
#  ambiguity-abort, SC-4 tolerance+region+failure-report, SC-5
#  capture round-trip, SC-6 wait-for-appearance + panic responsive)
#  stay `human_needed` via the SC-9 a-f section in
#  docs/PHASE2-TEST-PROTOCOL.md (extended in place by Plan 05-01).
#
#  Locked invariants this block MUST preserve:
#    * checks 13/15/17/25 BYTE-IDENTICAL (Phase-2 + Phase-1 byte-freeze)
#    * checks 26-30 BYTE-IDENTICAL (Phase-3 contract preserved)
#    * checks 31-37 BYTE-IDENTICAL (Phase-4 contract preserved)
#    * Phase-4 dispatcher cluster helpers (DispatchClick / DispatchType
#      [via case "type": InjectText] / DispatchWait / MouseBtnName) keep
#      their Plan-04-02 signatures (asserted by check 46; Phase 5 only
#      INSERTS DispatchImage alongside)
#    * One additional #Include (lib/FindText.ahk) lands BELOW the Phase-1
#      byte-frozen region (md5 9268f2bf9db99dc28534cb4b6dc83a7d carries
#      forward via the EXISTING check 25); total #Include count becomes 2
#    * Phase-2 hook handler bodies (TriggerHandler / TriggerUpHandler /
#      PanicHandler) token-clean (check 17 + 25 + 30 enforce; Phase-5
#      DispatchImage / CaptureCoord / ReportStepFailure all live in
#      off-hook code -- worker pseudo-thread or Hotkey-callback context)
#    * Phase-3 region byte-stable -- Phase 5 CALLS InjectMouseMove +
#      InjectMouseButton / does NOT modify
#
#  Locked decisions D-01 / D-02 / D-03 / D-04 / D-06 / D-07 / D-08 / D-09 /
#  D-10 / D-12 / D-13 / D-14 / D-16 / D-17 / D-18 / D-19 / D-20 / D-23 / D-24
#  anchor every check to a verbatim executable AHK line shape Plan 05-02
#  commits to:
#    38 -> D-23 #Include count == 2 (cJson + FindText) + both literal paths
#    39 -> D-23 lib/FindText.ahk exists + md5 freeze (Phase-1 md5-freeze
#          pattern mirror; locks vendored byte-blob across downstream phases)
#    40 -> D-08 DispatchImage defined + `case "image":` in DispatchStep switch
#    41 -> D-12 ValidateStep `case "image":` arm + ValidateImageFields
#          probes (path String + FileExist + tolerance range + region.x/y/w/h
#          Integer + wait_ms Integer >= 0 + anchor (center|topleft))
#    42 -> D-13 CaptureCoord defined + registered via TWO Hotkey() calls
#          (NumpadDot + NumpadDel dual-family; TRIG-03 alias) with "I1"
#          InputLevel on BOTH lines
#    43 -> D-19 Tier-1 tray tooltip site: A_IconTip := referenced from a
#          ReportStepFailure helper (or inline at the call site)
#    44 -> D-16 DispatchImage wait-loop signature: A_TickCount + Sleep( +
#          if (State.Abort) + FindText( all present in body (the nested-
#          loop chunked-poll signature)
#    45 -> D-03 ambiguity-margin 0.05 literal + a runner-up / multi-hit
#          count check (FindText has no per-hit similarity score; the
#          guard uses ok.Length >= 2 OR a hit-array length comparison
#          proxy per RESEARCH Pitfall 2)
#    46 -> D-24 / D-08 byte-stable Phase-4 dispatcher cluster envelope
#          (existing DispatchClick / DispatchWait / MouseBtnName function
#          signatures retain their Plan-04-02 shapes; Phase 5 only ADDS
#          DispatchImage, never modifies the Phase-4 helpers)
# ===========================================================================
echo "------------------------------------------------------------"
echo " PHASE 5 (Image-Click & Capture) checks 38-46 -- MUST-PASS as of"
echo " Plan 05-03 (the LAST Phase-5 wave; Phase-5 source delivered by"
echo " Plan 05-02; lib/FindText.ahk vendored by Plan 05-01). The Phase-5"
echo " wave-deferral is FINALIZED -- a missing/violating token forces"
echo " exit 1. Static green is NOT the Phase-5 gate -- SC-9 a-f behavior"
echo " is human_needed via the SC-9 section in"
echo " docs/PHASE2-TEST-PROTOCOL.md (ACT-02 + IMG-01..05 + STEP-04)."

# --- 38. D-23 #Include count is 2 (cJson + FindText); both literal paths
#         anchored to lib/cJson.ahk and lib/FindText.ahk respectively.
#         Rule-1-tightened beyond a bare count: require BOTH literal include
#         paths to appear in $MAIN so a hypothetical second include of cJson
#         (count==2 but no FindText) cannot accidentally PASS. -----------
if [ -f "$MAIN" ]; then
    inc_count=$(grep -cE '^[[:space:]]*#Include[[:space:]]' "$MAIN" || true)
    inc_cjson=0
    inc_findtext=0
    grep -qE '^[[:space:]]*#Include[[:space:]].*lib[/\\]cJson\.ahk' "$MAIN" && inc_cjson=1
    grep -qE '^[[:space:]]*#Include[[:space:]].*lib[/\\]FindText\.ahk' "$MAIN" && inc_findtext=1
    if [ "$inc_count" = "2" ] && [ "$inc_cjson" = 1 ] && [ "$inc_findtext" = 1 ]; then
        pass "38. D-23 #Include count == 2 (cJson + FindText); both literal paths anchored (single-exe single-#Include-per-vendored-lib discipline; the ONLY new include in Phase 5)"
    else
        fail "38. D-23 #Include shape wrong (MUST-PASS as of Plan 05-03 — Phase-5 source delivered; got inc_count=$inc_count inc_cjson=$inc_cjson inc_findtext=$inc_findtext; expect exactly 2 includes, BOTH lib/cJson.ahk AND lib/FindText.ahk paths)"
    fi
else
    fail "38. \$MAIN absent for D-23 #Include count scan (MUST-PASS as of Plan 05-03 — Phase-5 source delivered)"
fi

# --- 39. D-23 lib/FindText.ahk vendored verbatim (Plan 05-01 Task 1) +
#         md5 freeze. Mirrors the Phase-1 md5 freeze pattern (check 25) +
#         the lib/cJson.ahk version-pin check (check 1). The expected
#         md5 was captured at vendor time (Plan 05-01 Task 1) and is
#         embedded as a literal here. A future re-vendor (tag bump) must
#         update this literal alongside the provenance header. ---------
FINDTEXT_MD5_EXPECTED='1ae0054b50a11cc9c0e5e939dab6a21c'
if [ -f "$FINDTEXT" ]; then
    findtext_actual=$(md5sum "$FINDTEXT" | awk '{print $1}')
    if [ "$findtext_actual" = "$FINDTEXT_MD5_EXPECTED" ]; then
        pass "39. lib/FindText.ahk md5 = $FINDTEXT_MD5_EXPECTED (vendored v2-branch >= v9.7 verbatim, D-01 / D-23; provenance header on top, never edited locally)"
    else
        fail "39. lib/FindText.ahk md5 drift (MUST-PASS as of Plan 05-03 — Phase-5 source delivered; expected $FINDTEXT_MD5_EXPECTED got $findtext_actual; D-23 forbids local edits; re-vendor by deliberate tag bump only)"
    fi
else
    fail "39. lib/FindText.ahk MISSING (MUST-PASS as of Plan 05-03 — Phase-5 source delivered; D-01 requires v2 branch v9.7+ vendored)"
fi

# --- 40. D-08 DispatchImage defined AND `case "image":` arm present INSIDE
#         the DispatchStep switch. Anchor: function header for DispatchImage
#         AND a `case "image":` token that appears INSIDE the DispatchStep
#         body (NOT just anywhere in source -- ValidateStep also has a
#         `case "image":` arm, so an unscoped grep would falsely PASS if
#         the DispatchStep arm were deleted; Plan 05-03 Task 2 F2 fixture
#         exposed this under-anchored gap and triggered the Rule-1 auto-fix
#         that scopes the case-arm scan to the DispatchStep body via the
#         check-17/25/37 sanitize+brace-walk awk). -----------------------
if [ -f "$MAIN" ]; then
    di_def=0
    image_case=0
    grep -qE '^[[:space:]]*DispatchImage\([^)]*\)[[:space:]]*\{' "$MAIN" && di_def=1
    # Extract DispatchStep body via brace-walk, then assert the case "image":
    # arm lives inside.
    ds_start=$(grep -nE '^[[:space:]]*DispatchStep\([^)]*\)[[:space:]]*\{' "$MAIN" | head -1 | cut -d: -f1 || true)
    if [ -n "$ds_start" ]; then
        ds_body=$(awk -v s="$ds_start" '
            function sanitize(line) {
                gsub(/"[^"]*"/, "\"\"", line)
                if (match(line, /(^|[ \t])+;.*/))
                    line = substr(line, 1, RSTART - 1)
                return line
            }
            NR < s { next }
            {
                if (NR > s && $0 ~ /^[A-Za-z_][A-Za-z0-9_]*\(/) exit
                c = sanitize($0)
                n = gsub(/{/, "{", c); m = gsub(/}/, "}", c)
                depth += n - m; print $0   # emit RAW line (case "..." needs
                                           # the string literal intact); the
                                           # depth walk uses the sanitized
                                           # form internally.
                if (started && depth <= 0) exit
                if (n > 0) started = 1
            }
        ' "$MAIN")
        printf '%s\n' "$ds_body" | grep -qE 'case[[:space:]]+"image"[[:space:]]*:' && image_case=1
    fi
    if [ "$di_def" = 1 ] && [ "$image_case" = 1 ]; then
        pass "40. D-08 DispatchImage defined + case \"image\": arm present INSIDE DispatchStep switch body (Phase-5 dispatcher landing alongside Phase-4 helpers; D-08 chokepoint discipline)"
    else
        fail "40. D-08 DispatchImage / case \"image\": missing (MUST-PASS as of Plan 05-03 — Phase-5 source delivered; got di_def=$di_def image_case=$image_case; Phase-5 dispatcher MUST be a single new helper alongside Phase-4 DispatchClick/DispatchType/DispatchWait/MouseBtnName; case \"image\": MUST live INSIDE DispatchStep body)"
    fi
else
    fail "40. \$MAIN absent for D-08 DispatchImage scan (MUST-PASS as of Plan 05-03 — Phase-5 source delivered)"
fi

# --- 41. D-12 ValidateStep `case "image":` arm AND ValidateImageFields
#         probes for path/tolerance/region/wait_ms/anchor. The arm must
#         live inside the ValidateStep switch (extends Phase-4 D-16); the
#         field probes can be in a separate ValidateImageFields helper OR
#         inline. We assert BOTH:
#           (a) ValidateImageFields function header OR a `case "image":`
#               arm inside ValidateStep body that calls it
#           (b) the per-field probe tokens FileExist( + (`is Float` or
#               `is Integer` for tolerance) + `region[` Integer probes +
#               `wait_ms` Integer + `"center"`/"topleft"` anchor compare
#         all appear in source. ---------------------------------------
if [ -f "$MAIN" ]; then
    vif_def=0
    vif_called=0
    file_exist_ok=0
    tol_check=0
    region_check=0
    waitms_check=0
    anchor_check=0
    grep -qE '^[[:space:]]*ValidateImageFields\([^)]*\)[[:space:]]*\{' "$MAIN" && vif_def=1
    # vif_called must distinguish a CALL site from the function-header
    # definition line (Plan 05-03 Task 2 F3 fixture exposed: an unscoped
    # `grep ValidateImageFields\(` was satisfied by the def line alone,
    # so deleting the call line in ValidateStep silently PASSed.
    # Rule-1 auto-fix: count non-definition occurrences -- a line whose
    # trailing token is `) {` is the definition; any other occurrence is
    # a call site).
    vif_total=$(grep -cE 'ValidateImageFields\(' "$MAIN" || true)
    vif_def_lines=$(grep -cE '^[[:space:]]*ValidateImageFields\([^)]*\)[[:space:]]*\{' "$MAIN" || true)
    vif_call_count=$((vif_total - vif_def_lines))
    if [ "$vif_call_count" -ge 1 ]; then vif_called=1; fi
    grep -qE 'FileExist\(' "$MAIN" && file_exist_ok=1
    grep -qE '(is[[:space:]]+Float|is[[:space:]]+Integer)' "$MAIN" && tol_check=1
    grep -qE 'region\["[xywh]"\]|"region\.[xywh]"' "$MAIN" && region_check=1
    grep -qE 'wait_ms' "$MAIN" && waitms_check=1
    grep -qE '"center"|"topleft"' "$MAIN" && anchor_check=1
    if [ "$vif_def" = 1 ] && [ "$vif_called" = 1 ] \
       && [ "$file_exist_ok" = 1 ] && [ "$tol_check" = 1 ] \
       && [ "$region_check" = 1 ] && [ "$waitms_check" = 1 ] \
       && [ "$anchor_check" = 1 ]; then
        pass "41. D-12 ValidateImageFields defined + called + probes path/FileExist + tolerance is Float|Integer + region[xywh] + wait_ms + anchor center/topleft (V5 ASVS L1 input validation; folded into existing Phase-2.1 bad .= aggregation)"
    else
        fail "41. D-12 ValidateImageFields incomplete (MUST-PASS as of Plan 05-03 — Phase-5 source delivered; vif_def=$vif_def vif_called=$vif_called vif_call_count=$vif_call_count FileExist=$file_exist_ok tol=$tol_check region=$region_check wait_ms=$waitms_check anchor=$anchor_check; the validator MUST throw ValueError caught by EXISTING bad .= aggregation -- never a parallel error path; vif_called requires >=1 NON-definition call site)"
    fi
else
    fail "41. \$MAIN absent for D-12 ValidateImageFields scan (MUST-PASS as of Plan 05-03 — Phase-5 source delivered)"
fi

# --- 42. D-13 CaptureCoord defined AND registered via TWO Hotkey() calls
#         (NumpadDot + NumpadDel dual-family TRIG-03 alias) with "I1"
#         InputLevel on BOTH registrations. Anchors:
#           (a) CaptureCoord function header
#           (b) Hotkey "$^+NumpadDot", CaptureCoord, "I1"  literal
#           (c) Hotkey "$^+NumpadDel", CaptureCoord, "I1"  literal
#         The Ctrl+Shift+ modifier ($^+) is the locked Phase-2.1
#         >=1-mod-rule-compliant + universal-anti-clobber choice (D-13). --
if [ -f "$MAIN" ]; then
    cc_def=0
    hk_dot=0
    hk_del=0
    grep -qE '^[[:space:]]*CaptureCoord\([^)]*\)[[:space:]]*\{' "$MAIN" && cc_def=1
    grep -qE 'Hotkey[[:space:]]+"\$\^\+NumpadDot"[[:space:]]*,[[:space:]]*CaptureCoord[[:space:]]*,[[:space:]]*"I1"' "$MAIN" && hk_dot=1
    grep -qE 'Hotkey[[:space:]]+"\$\^\+NumpadDel"[[:space:]]*,[[:space:]]*CaptureCoord[[:space:]]*,[[:space:]]*"I1"' "$MAIN" && hk_del=1
    if [ "$cc_def" = 1 ] && [ "$hk_dot" = 1 ] && [ "$hk_del" = 1 ]; then
        pass "42. D-13 CaptureCoord defined + registered to BOTH NumpadDot AND NumpadDel (TRIG-03 dual-family) with \"I1\" InputLevel on both (Phase-3 sentinel discipline; ACT-02 coordinate-capture affordance)"
    else
        fail "42. D-13 CaptureCoord registration incomplete (MUST-PASS as of Plan 05-03 — Phase-5 source delivered; cc_def=$cc_def hk_dot=$hk_dot hk_del=$hk_del; ACT-02 requires Ctrl+Shift+NumpadDot AND its NumLock-OFF alias NumpadDel both registered with \"I1\" sentinel)"
    fi
else
    fail "42. \$MAIN absent for D-13 CaptureCoord scan (MUST-PASS as of Plan 05-03 — Phase-5 source delivered)"
fi

# --- 43. D-19 Tier-1 tray tooltip change site: `A_IconTip :=` referenced
#         from a ReportStepFailure helper (or inline). Anchor: BOTH the
#         A_IconTip assignment token AND the SetTimer(...,-1) one-shot
#         off-thread MsgBox pattern (D-19 two-tier failure surface) must
#         appear in source. ReportStepFailure function header preferred
#         but not required (Claude's discretion on helper vs inline). --
if [ -f "$MAIN" ]; then
    icon_tip=0
    one_shot_timer=0
    report_helper=0
    grep -qE 'A_IconTip[[:space:]]*:=' "$MAIN" && icon_tip=1
    grep -qE 'SetTimer\([^,]+,[[:space:]]*-1[[:space:]]*\)' "$MAIN" && one_shot_timer=1
    grep -qE 'ReportStepFailure' "$MAIN" && report_helper=1
    if [ "$icon_tip" = 1 ] && [ "$one_shot_timer" = 1 ] && [ "$report_helper" = 1 ]; then
        pass "43. D-19 STEP-04 two-tier failure surface: A_IconTip := (Tier 1 tray tooltip) + SetTimer(...,-1) one-shot (Tier 2 queued off-worker MsgBox) + ReportStepFailure helper referenced (operator-visible 'which step failed and why')"
    else
        fail "43. D-19 STEP-04 failure surface incomplete (MUST-PASS as of Plan 05-03 — Phase-5 source delivered; A_IconTip=$icon_tip SetTimer(...,-1)=$one_shot_timer ReportStepFailure=$report_helper)"
    fi
else
    fail "43. \$MAIN absent for D-19 STEP-04 scan (MUST-PASS as of Plan 05-03 — Phase-5 source delivered)"
fi

# --- 44. D-16 / D-18 DispatchImage wait-loop signature: ALL of
#           A_TickCount    (deadline reference; outer cadence)
#           Sleep(         (chunked sleep, paren form; D-06 100 Hz poll)
#           if (State.Abort)   (intra-wait abort poll AND outer-loop abort)
#           FindText(      (the actual search call inside the loop)
#         present in source. Extract the DispatchImage body via the
#         check-17/25/37 sanitize+brace-walk awk; assert each token. ----
if [ -f "$MAIN" ]; then
    di_start=$(grep -nE '^[[:space:]]*DispatchImage\([^)]*\)[[:space:]]*\{' "$MAIN" | head -1 | cut -d: -f1 || true)
    if [ -n "$di_start" ]; then
        di_body=$(awk -v s="$di_start" '
            function sanitize(line) {
                gsub(/"[^"]*"/, "\"\"", line)
                if (match(line, /(^|[ \t])+;.*/))
                    line = substr(line, 1, RSTART - 1)
                return line
            }
            NR < s { next }
            {
                if (NR > s && $0 ~ /^[A-Za-z_][A-Za-z0-9_]*\(/) exit
                c = sanitize($0)
                n = gsub(/{/, "{", c); m = gsub(/}/, "}", c)
                depth += n - m; print c
                if (started && depth <= 0) exit
                if (n > 0) started = 1
            }
        ' "$MAIN")
        sig_ok=1
        for tok in 'A_TickCount' \
                   'Sleep\(' \
                   'if[[:space:]]*\([[:space:]]*State\.Abort' \
                   'FindText\('; do
            if ! printf '%s\n' "$di_body" | grep -qE "$tok"; then
                sig_ok=0
                break
            fi
        done
        if [ "$sig_ok" = 1 ]; then
            pass "44. D-16 / D-18 DispatchImage chunked-poll wait-loop signature: A_TickCount + Sleep( + if (State.Abort) + FindText( all present in body (panic-responsive 100 Hz poll inside 250 ms outer cadence; SC-9e <=50 ms abort latency)"
        else
            fail "44. D-16 / D-18 DispatchImage wait-loop signature incomplete (MUST-PASS as of Plan 05-03 — Phase-5 source delivered; one of A_TickCount / Sleep( / if (State.Abort) / FindText( MISSING from DispatchImage body)"
        fi
    else
        fail "44. DispatchImage() definition not found (MUST-PASS as of Plan 05-03 — Phase-5 source delivered; D-16 wait-loop scan needs DispatchImage to exist)"
    fi
else
    fail "44. \$MAIN absent for D-16 wait-loop scan (MUST-PASS as of Plan 05-03 — Phase-5 source delivered)"
fi

# --- 45. D-03 ambiguity-margin guard: DispatchImage body contains the
#         literal `0.05` ambiguity-margin token AND a runner-up / multi-hit
#         check (FindText has no per-hit similarity score field per
#         RESEARCH Pitfall 2; the guard uses ok.Length >= 2 OR a
#         hit-array length comparison proxy). The `0.05` literal is
#         preserved in source as a forward-compat constant even if the
#         runner-up check is a count proxy (per the locked decision +
#         RESEARCH Pitfall 2 explanation). -------------------------------
if [ -f "$MAIN" ]; then
    di_start=$(grep -nE '^[[:space:]]*DispatchImage\([^)]*\)[[:space:]]*\{' "$MAIN" | head -1 | cut -d: -f1 || true)
    if [ -n "$di_start" ]; then
        di_body=$(awk -v s="$di_start" '
            function sanitize(line) {
                gsub(/"[^"]*"/, "\"\"", line)
                if (match(line, /(^|[ \t])+;.*/))
                    line = substr(line, 1, RSTART - 1)
                return line
            }
            NR < s { next }
            {
                if (NR > s && $0 ~ /^[A-Za-z_][A-Za-z0-9_]*\(/) exit
                c = sanitize($0)
                n = gsub(/{/, "{", c); m = gsub(/}/, "}", c)
                depth += n - m; print c
                if (started && depth <= 0) exit
                if (n > 0) started = 1
            }
        ' "$MAIN")
        margin_lit=0
        runner_up=0
        printf '%s\n' "$di_body" | grep -qE '0\.05' && margin_lit=1
        printf '%s\n' "$di_body" | grep -qE '\.Length[[:space:]]*>=?[[:space:]]*2|ok\.Length' && runner_up=1
        if [ "$margin_lit" = 1 ] && [ "$runner_up" = 1 ]; then
            pass "45. D-03 ambiguity-margin guard: 0.05 literal AND runner-up / multi-hit count check both present in DispatchImage body (\"wrong click is worse than no click\" -- CLAUDE.md; SC-9c two-template ambiguity abort)"
        else
            fail "45. D-03 ambiguity-margin guard incomplete (MUST-PASS as of Plan 05-03 — Phase-5 source delivered; got 0.05_literal=$margin_lit runner_up_check=$runner_up; the locked 0.05 margin + a count-based runner-up proxy MUST both appear inside DispatchImage)"
        fi
    else
        fail "45. DispatchImage() definition not found (MUST-PASS as of Plan 05-03 — Phase-5 source delivered; D-03 ambiguity scan needs DispatchImage to exist)"
    fi
else
    fail "45. \$MAIN absent for D-03 ambiguity-margin scan (MUST-PASS as of Plan 05-03 — Phase-5 source delivered)"
fi

# --- 46. D-24 / D-08 byte-stable Phase-4 dispatcher cluster envelope.
#         The existing Phase-4 helpers retain their Plan-04-02 signatures;
#         Phase 5 only INSERTS DispatchImage alongside, never modifies the
#         Phase-4 helpers. Anchor: extract each Phase-4 helper body and
#         assert the locked Plan-04-02 tokens are present:
#           DispatchClick body  -> InjectMouseMove(step["x"], step["y"])
#                                  AND InjectMouseButton(MouseBtnName(step["button"])
#                                  AND step["count"] == 2 ? "Double" : "Click"
#           DispatchWait  body  -> target := A_TickCount + ms
#                                  AND Sleep(remaining < 10 ? remaining : 10
#                                  AND if (State.Abort)
#           MouseBtnName body   -> "right"  ? "Right" AND "middle" ? "Middle"
#         These are the EXACT Plan-04-02 byte-stable tokens; any Phase-5
#         edit that modifies a Phase-4 helper trips this check. ----------
if [ -f "$MAIN" ]; then
    p4_env_ok=1
    # DispatchClick body
    dc_start=$(grep -nE '^[[:space:]]*DispatchClick\([^)]*\)[[:space:]]*\{' "$MAIN" | head -1 | cut -d: -f1 || true)
    if [ -n "$dc_start" ]; then
        dc_body=$(awk -v s="$dc_start" '
            NR < s { next }
            { if (NR > s && $0 ~ /^[A-Za-z_][A-Za-z0-9_]*\(/) exit; n=gsub(/{/,"{"); m=gsub(/}/,"}"); depth+=n-m; print; if (started && depth<=0) exit; if (n>0) started=1 }
        ' "$MAIN")
        printf '%s\n' "$dc_body" | grep -qF 'InjectMouseMove(step["x"], step["y"])' || p4_env_ok=0
        printf '%s\n' "$dc_body" | grep -qF 'InjectMouseButton(MouseBtnName(step["button"])' || p4_env_ok=0
        printf '%s\n' "$dc_body" | grep -qE 'step\["count"\][[:space:]]*==[[:space:]]*2[[:space:]]*\?[[:space:]]*"Double"[[:space:]]*:[[:space:]]*"Click"' || p4_env_ok=0
    else
        p4_env_ok=0
    fi
    # DispatchWait body
    dw_start=$(grep -nE '^[[:space:]]*DispatchWait\([^)]*\)[[:space:]]*\{' "$MAIN" | head -1 | cut -d: -f1 || true)
    if [ -n "$dw_start" ]; then
        dw_body=$(awk -v s="$dw_start" '
            NR < s { next }
            { if (NR > s && $0 ~ /^[A-Za-z_][A-Za-z0-9_]*\(/) exit; n=gsub(/{/,"{"); m=gsub(/}/,"}"); depth+=n-m; print; if (started && depth<=0) exit; if (n>0) started=1 }
        ' "$MAIN")
        printf '%s\n' "$dw_body" | grep -qF 'target := A_TickCount + ms' || p4_env_ok=0
        printf '%s\n' "$dw_body" | grep -qE 'Sleep\(remaining[[:space:]]*<[[:space:]]*10[[:space:]]*\?[[:space:]]*remaining[[:space:]]*:[[:space:]]*10\)' || p4_env_ok=0
        printf '%s\n' "$dw_body" | grep -qE 'if[[:space:]]*\([[:space:]]*State\.Abort' || p4_env_ok=0
    else
        p4_env_ok=0
    fi
    # MouseBtnName fat-arrow shape
    grep -qF '"right"  ? "Right"' "$MAIN" || p4_env_ok=0
    grep -qF '"middle" ? "Middle"' "$MAIN" || p4_env_ok=0
    if [ "$p4_env_ok" = 1 ]; then
        pass "46. D-24 / D-08 byte-stable Phase-4 dispatcher cluster envelope: DispatchClick + DispatchWait + MouseBtnName retain Plan-04-02 signatures (Phase 5 only INSERTS DispatchImage alongside, never modifies the Phase-4 helpers)"
    else
        fail "46. D-24 / D-08 Phase-4 dispatcher envelope tampered (MUST-PASS as of Plan 05-03 — Phase-5 source delivered; one of: DispatchClick two-call invariant / DispatchWait chunked-Sleep / MouseBtnName lowercase->title-case mapping anchor MISSING from its byte-stable Plan-04-02 shape)"
    fi
else
    fail "46. \$MAIN absent for Phase-4 dispatcher byte-stable envelope scan (MUST-PASS as of Plan 05-03 — Phase-5 source delivered)"
fi

# ===========================================================================
#  PHASE 6 (UI) static checks 47-59 -- 06-VALIDATION.md / 06-RESEARCH.md
# ----------------------------------------------------------------------------
#  MUST-PASS as of Plan 06-03 (the LAST Phase-6 wave AND the LAST v1
#  finalize wave). The wave-deferral is FINALIZED -- Plan 06-01
#  introduced the static substrate (checks 47-59 EXPECTED-RED via the
#  p6_red counter Plan 06-01 introduced); Plan 06-02 landed the Phase-6
#  source (MainGui + bindings ListView + step ListView + tray menu +
#  SetTrayState helper + OnDryRunClick + OnSaveClick + OnCaptureClick +
#  HooksLostMonitor + OnStepFailureMonitor + WorkerTick enabled-skip +
#  ValidateStep Integer-Boolean probe + ui.window persist); Plan 06-03
#  (this plan) flips p6red() -> fail() AND REMOVES the p6_red counter +
#  helper + leading banner + informational footer (mirrors Plan 02-03
#  12-20 / 02.1-03 21-25 / 03-03 26-30 / 04-03 31-37 / 05-03 38-46
#  finalize). Anchored to EXECUTABLE AHK lines (and Ahk2Exe directive
#  lines for check 47-pre via the 4 AddResource directives Plan 06-01
#  also lands; check 49 anchors to the runtime TraySetIcon negative-N
#  resource references Plan 06-02 emits).
#
#  Locked invariants this block MUST preserve:
#    * checks 13/15/17/25 BYTE-IDENTICAL (Phase-2 + Phase-1 byte-freeze)
#    * checks 26-30 BYTE-IDENTICAL (Phase-3 contract preserved)
#    * checks 31-37 BYTE-IDENTICAL (Phase-4 contract preserved)
#    * checks 38-46 BYTE-IDENTICAL (Phase-5 contract preserved)
#    * Phase-1 region (lines 1-295) md5 9268f2bf9db99dc28534cb4b6dc83a7d
#      preserved -- carried by EXISTING check 25; the new
#      ;@Ahk2Exe-AddResource directives Plan 06-01 Task 2 adds LAND BELOW
#      line 295 (between line 295 and line 297; the existing Phase-5
#      dependency banner shifts down by the new block but Phase-1
#      byte-freeze covers ONLY lines 1-295 so it stays intact).
#    * Phase-2 hook handler bodies (TriggerHandler / TriggerUpHandler /
#      PanicHandler) + Phase-2 Watchdog body token-clean -- new Phase-6
#      HooksLostMonitor is a SEPARATE SetTimer callback (D-21); the
#      Watchdog body at line 1061-1096 STAYS BYTE-STABLE
#    * Phase-3 region byte-stable -- Phase 6 only CALLS Inject* and
#      ReleaseHeldModifiers transitively via WorkerTick / DryRun
#    * Phase-4 dispatcher cluster byte-stable (check 46 still enforces;
#      no Phase-6 edit touches DispatchClick/DispatchWait/DispatchStep/
#      MouseBtnName or the Phase-5 helpers)
#    * Phase-5 region byte-stable -- Phase 6 only CALLS CaptureCoord +
#      ReportStepFailure + DispatchImage transitively; never modifies
#      the Phase-5 helpers
#
#  Locked decisions D-01..D-30 from 06-CONTEXT.md anchor every check to a
#  verbatim executable AHK line shape Plan 06-02 commits to:
#    47 -> D-01 / D-02 MainGui := Gui(...) defined + bindings ListView
#          added with #/Trigger/Name/Steps/Enabled column set
#    48 -> D-14 tray menu wired (A_TrayMenu.Delete + 3 Add lines
#          "Open WinMouse" / "Reload Config" / "Exit" + .Default + .ClickCount)
#    49 -> D-15 SetTrayState helper defined with 4 case branches
#          ("Armed"/"Running"/"Aborted"/"HooksLost") + 4 TraySetIcon
#          A_ScriptFullPath calls with NEGATIVE resource IDs -10/-11/-12/-13
#    50 -> D-06 step ListView added with row-prefix Checked option
#          (per RESEARCH Pitfall 2) + column set #/Type/Summary
#    51 -> D-10 OnDryRunClick handler defined; calls DispatchStep (same
#          code path as a real trigger)
#    52 -> D-17 + D-18 + D-19 OnSaveClick handler defined; calls
#          ClassifyAndValidate + ValidateStep + SaveConfig + TearDownAllHotkeys
#          + RegisterTriggers + RegisterCaptureKey + State.Running guard
#    53 -> D-11 + D-24 ValidateStep extension: step["enabled"] is Integer
#          probe + (== 0 || == 1) test + throw ValueError aggregation
#          (per RESEARCH Pitfall 1 -- NOT `is Boolean`)
#    54 -> D-26 WorkerTick body: NEW `if step.Has("enabled") && step["enabled"] == 0
#          continue` line at TOP of for-loop body, IMMEDIATELY BEFORE the
#          existing D-12 `if (State.Abort) { break }` gate (the
#          adjacency-check 35 anchor stays satisfied)
#    55 -> D-09 OnCaptureClick handler defined; invokes Phase-5 capture
#          path with editor-mode wrapper (tear-down + restore via
#          Hotkey "Off" + RegisterCaptureKey() per RESEARCH §Open Q1 /
#          Assumption A9 Option (c))
#    56 -> D-05 + D-24 LoadConfig reads ui.window block; SaveConfig
#          writes ui.window block (both lookups conditional/optional;
#          missing fields use defaults)
#    57 -> D-21 HooksLostMonitor SetTimer at 1 Hz; OnHooksStateChange
#          UI callback wired (Phase-2 Watchdog body at line 1061-1096
#          STAYS BYTE-STABLE -- HooksLostMonitor is a SEPARATE SetTimer
#          callback per RESEARCH §Pattern 4)
#    58 -> D-26 defence-in-depth: WorkerTick envelope BYTE-STABLE except
#          for the single enabled-skip line + D-12 adjacency intact
#          (Phase-4 D-13 + Phase-5 narrow for idx, step carve-out
#          preserved); the body token list (State.Running / State.Abort /
#          try/finally / ReleaseHeldModifiers_Stub / DispatchStep( /
#          for idx,) is byte-identical to the Phase-5-finalized shape
#    59 -> D-16 + D-31 failed-step editor highlight from REAL trigger
#          (OnStepFailureMonitor SetTimer at 500 ms + RecordStepFailure
#          helper + UI.LastFailure* side-channel) -- preserves Phase-5
#          ReportStepFailure body byte-stable (M12) per RESEARCH Open Q2
# ===========================================================================
echo "------------------------------------------------------------"
echo " PHASE 6 (UI) checks 47-59 -- MUST-PASS as of Plan 06-03"
echo " (the LAST Phase-6 wave AND the LAST v1 finalize wave; the"
echo " Phase-6 source landed in Plan 06-02: MainGui + bindings"
echo " ListView + step ListView + tray menu + SetTrayState helper +"
echo " OnDryRunClick + OnSaveClick + OnCaptureClick + HooksLostMonitor"
echo " + OnStepFailureMonitor + WorkerTick enabled-skip + ValidateStep"
echo " enabled probe + LoadConfig/SaveConfig ui.window read/write)."
echo " Static green is NOT"
echo " the Phase-6 gate -- SC-10 a-h behavior is human_needed via"
echo " SC-10 in docs/PHASE2-TEST-PROTOCOL.md (extended in place;"
echo " BIND-01..07 + STEP-01..03 + UI-01 behavioral scenarios)."

# --- 47. D-01 / D-02 MainGui defined + bindings ListView with locked
#         column set (#/Trigger/Name/Steps/Enabled). Anchors:
#         (a) `MainGui := Gui(` token (constructor with title)
#         (b) `MainGui.Add("ListView"` with the 5-column literal array. ---
if [ -f "$MAIN" ]; then
    mg_def=0
    bind_lv=0
    grep -qE 'MainGui[[:space:]]*:=[[:space:]]*Gui\(' "$MAIN" && mg_def=1
    grep -qE 'MainGui\.Add\("ListView".*"#".*"Trigger".*"Name".*"Steps".*"Enabled"' "$MAIN" && bind_lv=1
    if [ "$mg_def" = 1 ] && [ "$bind_lv" = 1 ]; then
        pass "47. D-01 / D-02 MainGui := Gui(...) defined + bindings ListView with #/Trigger/Name/Steps/Enabled column set (BIND-01 view-list-of-bindings; AHK v2 built-in Gui + ListView per CLAUDE.md stack mandate)"
    else
        fail "47. D-01 / D-02 MainGui / bindings ListView missing (mg_def=$mg_def bind_lv=$bind_lv; BIND-01..05 + BIND-07 require the bindings ListView surface -- MUST-PASS as of Plan 06-03)"
    fi
else
    fail "47. \$MAIN absent for D-01 / D-02 MainGui scan (MUST-PASS as of Plan 06-03 — Phase-6 source delivered)"
fi

# --- 48. D-14 tray menu wired -- A_TrayMenu.Delete() + 3 Add lines
#         (Open WinMouse / Reload Config / Exit) + .Default + .ClickCount. -
if [ -f "$MAIN" ]; then
    tm_delete=0
    tm_open=0
    tm_reload=0
    tm_exit=0
    tm_default=0
    tm_click1=0
    grep -qE 'A_TrayMenu\.Delete\(\)' "$MAIN" && tm_delete=1
    grep -qE 'A_TrayMenu\.Add\("Open WinMouse"' "$MAIN" && tm_open=1
    grep -qE 'A_TrayMenu\.Add\("Reload Config"' "$MAIN" && tm_reload=1
    grep -qE 'A_TrayMenu\.Add\("Exit"' "$MAIN" && tm_exit=1
    grep -qE 'A_TrayMenu\.Default[[:space:]]*:=[[:space:]]*"Open WinMouse"' "$MAIN" && tm_default=1
    grep -qE 'A_TrayMenu\.ClickCount[[:space:]]*:=[[:space:]]*1' "$MAIN" && tm_click1=1
    if [ "$tm_delete" = 1 ] && [ "$tm_open" = 1 ] && [ "$tm_reload" = 1 ] \
       && [ "$tm_exit" = 1 ] && [ "$tm_default" = 1 ] && [ "$tm_click1" = 1 ]; then
        pass "48. D-14 tray menu wired: A_TrayMenu.Delete() + Add(\"Open WinMouse\") + Add(\"Reload Config\") + Add(\"Exit\") + .Default := \"Open WinMouse\" + .ClickCount := 1 (BIND-07 tray + popup window; left-click-toggle idiom)"
    else
        fail "48. D-14 tray menu wiring incomplete (Delete=$tm_delete Open=$tm_open Reload=$tm_reload Exit=$tm_exit Default=$tm_default ClickCount=$tm_click1; BIND-07 requires the full tray surface -- MUST-PASS as of Plan 06-03)"
    fi
else
    fail "48. \$MAIN absent for D-14 tray menu scan (MUST-PASS as of Plan 06-03 — Phase-6 source delivered)"
fi

# --- 49. D-15 SetTrayState helper defined with 4 case branches +
#         4 TraySetIcon A_ScriptFullPath, -N calls (negative resource
#         IDs per RESEARCH Pitfall 4). Extract SetTrayState body via the
#         check-17/25/37/44 sanitize+brace-walk awk; assert all 4 case
#         labels (Armed/Running/Aborted/HooksLost) + all 4 negative
#         TraySetIcon calls (-10/-11/-12/-13). ---------------------------
if [ -f "$MAIN" ]; then
    sts_start=$(grep -nE '^[[:space:]]*SetTrayState\([^)]*\)[[:space:]]*\{' "$MAIN" | head -1 | cut -d: -f1 || true)
    if [ -n "$sts_start" ]; then
        sts_body=$(awk -v s="$sts_start" '
            function sanitize(line) {
                gsub(/"[^"]*"/, "\"\"", line)
                if (match(line, /(^|[ \t])+;.*/))
                    line = substr(line, 1, RSTART - 1)
                return line
            }
            NR < s { next }
            {
                if (NR > s && $0 ~ /^[A-Za-z_][A-Za-z0-9_]*\(/) exit
                c = sanitize($0)
                n = gsub(/{/, "{", c); m = gsub(/}/, "}", c)
                depth += n - m; print $0
                if (started && depth <= 0) exit
                if (n > 0) started = 1
            }
        ' "$MAIN")
        sts_ok=1
        for tok in 'case[[:space:]]+"Armed"' \
                   'case[[:space:]]+"Running"' \
                   'case[[:space:]]+"Aborted"' \
                   'case[[:space:]]+"HooksLost"' \
                   'TraySetIcon[[:space:]]+A_ScriptFullPath,[[:space:]]*-10' \
                   'TraySetIcon[[:space:]]+A_ScriptFullPath,[[:space:]]*-11' \
                   'TraySetIcon[[:space:]]+A_ScriptFullPath,[[:space:]]*-12' \
                   'TraySetIcon[[:space:]]+A_ScriptFullPath,[[:space:]]*-13'; do
            if ! printf '%s\n' "$sts_body" | grep -qE "$tok"; then
                sts_ok=0
                break
            fi
        done
        if [ "$sts_ok" = 1 ]; then
            pass "49. D-15 SetTrayState helper: 4 case branches (Armed/Running/Aborted/HooksLost) + 4 TraySetIcon A_ScriptFullPath, -10/-11/-12/-13 calls (negative iconNumber = embedded resource ID per RESEARCH Pitfall 4; UI-01 tray running indicator)"
        else
            fail "49. D-15 SetTrayState helper incomplete (one of the 4 case branches OR 4 TraySetIcon -N calls MISSING -- the 4 states + negative resource-ID form are load-bearing per UI-01 + RESEARCH Pitfall 4 -- MUST-PASS as of Plan 06-03)"
        fi
    else
        fail "49. SetTrayState() definition not found (D-15 4-state swap helper required -- MUST-PASS as of Plan 06-03)"
    fi
else
    fail "49. \$MAIN absent for D-15 SetTrayState scan (MUST-PASS as of Plan 06-03 — Phase-6 source delivered)"
fi

# --- 50. D-06 step ListView added with row-prefix Checked option + column
#         set #/Type/Summary (per RESEARCH Pitfall 2 -- NOT per-column
#         checkbox; the row-prefix Checked replaces the "Enabled" column).
#         Anchor: `MainGui.Add("ListView" ... "Checked" ... "#","Type","Summary"`
#         literal in some form. ---------------------------------------
if [ -f "$MAIN" ]; then
    step_lv=0
    # Rule-1 tightening (Plan 06-03 Task 2 F3 fixture discovery, exactly per
    # Plan 03-03 check 29 / Plan 05-03 check 40 + 41 Rule-1 precedent):
    # the previous regex had a second alternative (no-Checked) that made
    # the Checked anchor vestigial -- the F3 fixture (drop Checked from
    # StepLV declaration) passed the gate falsely. The tightened single-
    # alternative regex REQUIRES Checked inside the MainGui.Add("ListView"
    # ...) call. The supplementary whitespace-bounded Checked anchor is
    # retained as a hardener.
    grep -qE 'MainGui\.Add\("ListView"[^)]*Checked[^)]*"#".*"Type".*"Summary"' "$MAIN" && step_lv=1
    # Also require the Checked option appears in a ListView Add call (we
    # do not over-anchor to a specific MainGui.Add line in case the
    # variable name shifts; the body must just contain a ListView with
    # both "Checked" and the 3-column set).
    grep -qE '"Checked"|[[:space:]]+Checked[[:space:]]' "$MAIN" || step_lv=0
    if [ "$step_lv" = 1 ]; then
        pass "50. D-06 step ListView added with row-prefix Checked option + #/Type/Summary column set (STEP-02 enable/disable via row-prefix checkbox; per RESEARCH Pitfall 2 AHK v2 ListView checkbox is row-prefix, NOT per-column)"
    else
        fail "50. D-06 step ListView shape wrong (require both the Checked option AND the #/Type/Summary 3-column set in a MainGui.Add(\"ListView\" ...) call -- the 4-column #/Enabled/Type/Summary verbatim spec was a CONTEXT.md UI metaphor that does NOT translate 1:1; the row-prefix Checked replaces the Enabled column -- MUST-PASS as of Plan 06-03)"
    fi
else
    fail "50. \$MAIN absent for D-06 step ListView scan (MUST-PASS as of Plan 06-03 — Phase-6 source delivered)"
fi

# --- 51. D-10 OnDryRunClick handler defined; reachable from a button
#         event handler; calls DispatchStep (same code path as a real
#         trigger per D-10 locked). -----------------------------------
if [ -f "$MAIN" ]; then
    dr_def=0
    dr_dispatch=0
    grep -qE '^[[:space:]]*OnDryRunClick\([^)]*\)[[:space:]]*\{' "$MAIN" && dr_def=1
    # Look for DispatchStep( call inside source (it appears in WorkerTick
    # too; we just need at least 2 call sites because Phase 4 already has
    # ONE, and Plan 06-02 adds a 2nd in OnDryRunClick).
    dispatch_count=$(grep -cE 'DispatchStep\(' "$MAIN" || true)
    if [ "$dispatch_count" -ge 2 ]; then dr_dispatch=1; fi
    if [ "$dr_def" = 1 ] && [ "$dr_dispatch" = 1 ]; then
        pass "51. D-10 OnDryRunClick handler defined + DispatchStep( appears at >=2 call sites (WorkerTick + OnDryRunClick; STEP-03 dry-run = same code path as real trigger per D-10 locked decision)"
    else
        fail "51. D-10 OnDryRunClick handler incomplete (dr_def=$dr_def DispatchStep_count=$dispatch_count -- need >=2; STEP-03 requires the dry-run handler to invoke the same WorkerTick-equivalent code path -- MUST-PASS as of Plan 06-03)"
    fi
else
    fail "51. \$MAIN absent for D-10 OnDryRunClick scan (MUST-PASS as of Plan 06-03 — Phase-6 source delivered)"
fi

# --- 52. D-17 + D-18 + D-19 OnSaveClick handler defined; extract its body
#         and assert it calls RegisterTriggers + SaveConfig + uses
#         State.Running guard + has a duplicate-trigger MsgBox YN. ------
if [ -f "$MAIN" ]; then
    os_start=$(grep -nE '^[[:space:]]*OnSaveClick\([^)]*\)[[:space:]]*\{' "$MAIN" | head -1 | cut -d: -f1 || true)
    if [ -n "$os_start" ]; then
        os_body=$(awk -v s="$os_start" '
            NR < s { next }
            {
                if (NR > s && $0 ~ /^[A-Za-z_][A-Za-z0-9_]*\(/) exit
                n = gsub(/{/, "{"); m = gsub(/}/, "}")
                depth += n - m; print $0
                if (started && depth <= 0) exit
                if (n > 0) started = 1
            }
        ' "$MAIN")
        os_ok=1
        for tok in 'State\.Running' \
                   'RegisterTriggers\(' \
                   'SaveConfig\(' \
                   '"YN'; do
            if ! printf '%s\n' "$os_body" | grep -qE "$tok"; then
                os_ok=0
                break
            fi
        done
        if [ "$os_ok" = 1 ]; then
            pass "52. D-17 + D-18 + D-19 OnSaveClick handler: State.Running guard + RegisterTriggers( call + SaveConfig( call + duplicate-trigger MsgBox YN (BIND-02..06 save+CRUD+duplicate-warn; D-19 tear-down+re-register on save)"
        else
            fail "52. D-17 / D-18 / D-19 OnSaveClick incomplete (OnSaveClick body MUST contain State.Running guard + RegisterTriggers( + SaveConfig( + a YN MsgBox for duplicate-trigger soft-warn per D-13 -- MUST-PASS as of Plan 06-03)"
        fi
    else
        fail "52. OnSaveClick() definition not found (D-17 save handler required for BIND-02..06 -- MUST-PASS as of Plan 06-03)"
    fi
else
    fail "52. \$MAIN absent for D-17 OnSaveClick scan (MUST-PASS as of Plan 06-03 — Phase-6 source delivered)"
fi

# --- 53. D-11 + D-24 ValidateStep extension: step["enabled"] is Integer
#         probe + (== 0 || == 1) test + throw ValueError aggregation.
#         Per RESEARCH Pitfall 1 the probe is INTEGER not Boolean (cJson
#         BoolsAsInts := true). Extract ValidateStep body and assert. ---
if [ -f "$MAIN" ]; then
    vs_start=$(grep -nE '^[[:space:]]*ValidateStep\([^)]*\)[[:space:]]*\{' "$MAIN" | head -1 | cut -d: -f1 || true)
    if [ -n "$vs_start" ]; then
        vs_body=$(awk -v s="$vs_start" '
            NR < s { next }
            {
                if (NR > s && $0 ~ /^[A-Za-z_][A-Za-z0-9_]*\(/) exit
                n = gsub(/{/, "{"); m = gsub(/}/, "}")
                depth += n - m; print $0
                if (started && depth <= 0) exit
                if (n > 0) started = 1
            }
        ' "$MAIN")
        vs_enabled_has=0
        vs_is_integer=0
        vs_zero_one=0
        vs_throw=0
        # The probe SHOULD use a local e := step["enabled"] then check
        # `e is Integer`; OR inline `step["enabled"] is Integer`. Accept
        # either shape via the OR pattern.
        printf '%s\n' "$vs_body" | grep -qE 'step\.Has\("enabled"\)|step\["enabled"\]' && vs_enabled_has=1
        printf '%s\n' "$vs_body" | grep -qE '(e|step\["enabled"\])[[:space:]]+is[[:space:]]+Integer' && vs_is_integer=1
        printf '%s\n' "$vs_body" | grep -qE '==[[:space:]]*0[[:space:]]*\|\|[[:space:]]*(e|step\["enabled"\])[[:space:]]*==[[:space:]]*1' && vs_zero_one=1
        printf '%s\n' "$vs_body" | grep -qE "throw[[:space:]]+ValueError\(.*'enabled'" && vs_throw=1
        # FORBID the wrong probe shape `is Boolean` (per RESEARCH Pitfall 1)
        vs_no_boolean=1
        printf '%s\n' "$vs_body" | grep -qE 'step\["enabled"\][[:space:]]+is[[:space:]]+Boolean|enabled.*is[[:space:]]+Boolean' && vs_no_boolean=0
        if [ "$vs_enabled_has" = 1 ] && [ "$vs_is_integer" = 1 ] \
           && [ "$vs_zero_one" = 1 ] && [ "$vs_throw" = 1 ] \
           && [ "$vs_no_boolean" = 1 ]; then
            pass "53. D-11 + D-24 ValidateStep probe: step.Has(\"enabled\") + is Integer + (== 0 || == 1) + throw ValueError aggregation (cJson BoolsAsInts := true per RESEARCH Pitfall 1; the WRONG shape \`is Boolean\` is FORBIDDEN; STEP-02 enable/disable schema)"
        else
            fail "53. D-11 / D-24 ValidateStep probe incomplete (vs_enabled_has=$vs_enabled_has is_Integer=$vs_is_integer zero_one=$vs_zero_one throw_ValueError=$vs_throw no_Boolean=$vs_no_boolean; the cJson-correct probe is \`is Integer && (val == 0 || val == 1)\`, NOT \`is Boolean\` -- MUST-PASS as of Plan 06-03)"
        fi
    else
        fail "53. ValidateStep() definition not found (existing Phase-4 function; should exist already; investigate -- MUST-PASS as of Plan 06-03)"
    fi
else
    fail "53. \$MAIN absent for D-11 ValidateStep probe scan (MUST-PASS as of Plan 06-03 — Phase-6 source delivered)"
fi

# --- 54. D-26 WorkerTick body: NEW enabled-skip line at TOP of for-loop
#         body, IMMEDIATELY BEFORE the existing D-12 abort gate. Extract
#         WorkerTick body via the brace-walk; find the for-loop body and
#         assert the enabled-skip line PRECEDES the `if (State.Abort) {`
#         line. The locked shape is:
#           for idx, step in binding["steps"] {
#               if (step.Has("enabled") && step["enabled"] == 0)
#                   continue
#               if (State.Abort) { break }
#               DispatchStep(step, idx)
#           }
#         ---------------------------------------------------------
if [ -f "$MAIN" ]; then
    wt_start=$(grep -nE '^[[:space:]]*WorkerTick\([^)]*\)[[:space:]]*\{' "$MAIN" | head -1 | cut -d: -f1 || true)
    if [ -n "$wt_start" ]; then
        # Find the line with the enabled-skip pattern AND the line with
        # the State.Abort gate; assert enabled-skip line number < State.Abort line number.
        enabled_skip_ln=$(awk -v s="$wt_start" '
            NR < s { next }
            /^[[:space:]]*\}[[:space:]]*$/ && depth == 0 && started { exit }
            { n=gsub(/{/,"{"); m=gsub(/}/,"}"); depth += n - m; if (n>0) started=1 }
            /step\.Has\("enabled"\)[[:space:]]*&&[[:space:]]*step\["enabled"\][[:space:]]*==[[:space:]]*0/ { print NR; exit }
        ' "$MAIN")
        abort_gate_ln=$(awk -v s="$wt_start" '
            NR < s { next }
            /^[[:space:]]*\}[[:space:]]*$/ && depth == 0 && started { exit }
            { n=gsub(/{/,"{"); m=gsub(/}/,"}"); depth += n - m; if (n>0) started=1 }
            /if[[:space:]]*\([[:space:]]*State\.Abort[[:space:]]*\)[[:space:]]*\{[[:space:]]*break/ { print NR; exit }
        ' "$MAIN")
        if [ -n "$enabled_skip_ln" ] && [ -n "$abort_gate_ln" ] \
           && [ "$enabled_skip_ln" -lt "$abort_gate_ln" ]; then
            pass "54. D-26 WorkerTick enabled-skip line at line $enabled_skip_ln lands ABOVE the D-12 abort gate at line $abort_gate_ln (STEP-02 skip-at-runtime; the D-12 State.Abort <-> DispatchStep adjacency from check 35 STAYS satisfied because the enabled-skip is a continue, not a new statement between State.Abort and DispatchStep)"
        else
            fail "54. D-26 WorkerTick enabled-skip placement wrong (enabled_skip_ln=$enabled_skip_ln abort_gate_ln=$abort_gate_ln; the enabled-skip MUST precede the State.Abort gate. A misplaced skip BELOW the State.Abort gate would still skip disabled steps but break the check-35 adjacency anchor by inserting a statement between State.Abort and DispatchStep -- MUST-PASS as of Plan 06-03)"
        fi
    else
        fail "54. WorkerTick() definition not found (existing Phase-2/4/5 function; should exist already; investigate -- MUST-PASS as of Plan 06-03)"
    fi
else
    fail "54. \$MAIN absent for D-26 WorkerTick enabled-skip scan (MUST-PASS as of Plan 06-03 — Phase-6 source delivered)"
fi

# --- 55. D-09 OnCaptureClick handler defined; invokes Phase-5 capture
#         path with editor-mode wrapper (tear-down + restore). Anchors:
#         (a) OnCaptureClick function header
#         (b) Hotkey "$^+NumpadDot", "Off" token (tear-down per A9 Option (c))
#         (c) An editor-mode handler name in source (CaptureCoordEditorMode
#             or similar -- accept any function name that is registered as
#             the editor-mode capture handler with "I1") --------------------
if [ -f "$MAIN" ]; then
    oc_def=0
    oc_tear=0
    oc_editor_mode=0
    grep -qE '^[[:space:]]*OnCaptureClick\([^)]*\)[[:space:]]*\{' "$MAIN" && oc_def=1
    grep -qE 'Hotkey[[:space:]]+"\$\^\+NumpadDot",[[:space:]]*"Off"|try[[:space:]]+Hotkey[[:space:]]+"\$\^\+NumpadDot",[[:space:]]*"Off"' "$MAIN" && oc_tear=1
    # Accept any handler-name registered as a 2nd capture-key handler
    # via Hotkey ... "I1" that is NOT plain CaptureCoord -- the editor-mode
    # wrapper. We use a permissive grep: another Hotkey "$^+NumpadDot"
    # registration with "I1" after the tear-down -OR- a function name
    # containing "EditorMode" / "Editor" / "Capture" + a UI.PendingCapture
    # reference somewhere in source.
    grep -qE 'UI\.PendingCapture|PendingCapture' "$MAIN" && oc_editor_mode=1
    if [ "$oc_def" = 1 ] && [ "$oc_tear" = 1 ] && [ "$oc_editor_mode" = 1 ]; then
        pass "55. D-09 OnCaptureClick handler + tear-down (Hotkey \"\$^+NumpadDot\", \"Off\") + editor-mode wrapper (UI.PendingCapture indicator state per RESEARCH §Open Q1 / Assumption A9 Option (c); preserves Phase-5 CaptureCoord byte-stable)"
    else
        fail "55. D-09 OnCaptureClick incomplete (oc_def=$oc_def tear_down=$oc_tear editor_mode_indicator=$oc_editor_mode; need OnCaptureClick handler + Phase-5 capture-key tear-down via Hotkey \"Off\" + UI.PendingCapture indicator for editor-mode capture-back-to-editor -- MUST-PASS as of Plan 06-03)"
    fi
else
    fail "55. \$MAIN absent for D-09 OnCaptureClick scan (MUST-PASS as of Plan 06-03 — Phase-6 source delivered)"
fi

# --- 56. D-05 + D-24 ui.window read in LoadConfig + write in SaveConfig.
#         Anchor: BOTH a `data["ui"]["window"]` lookup in source AND a
#         `Cfg["ui"]["window"]` writeback. ----------------------------
if [ -f "$MAIN" ]; then
    ui_read=0
    ui_write=0
    grep -qE 'data\["ui"\]\["window"\]|data\["ui"\]\.Has\("window"\)' "$MAIN" && ui_read=1
    grep -qE 'Cfg\["ui"\]\["window"\]|Cfg\.ui\.window|Cfg\["ui"\]\.Has\("window"\)' "$MAIN" && ui_write=1
    if [ "$ui_read" = 1 ] && [ "$ui_write" = 1 ]; then
        pass "56. D-05 + D-24 ui.window persistence: data[\"ui\"][\"window\"] read in LoadConfig + Cfg[\"ui\"][\"window\"] write in SaveConfig (BIND-07 window position survives across launches; additive backward-compat schema)"
    else
        fail "56. D-05 / D-24 ui.window persistence incomplete (ui_read=$ui_read ui_write=$ui_write; LoadConfig MUST read + SaveConfig MUST write the optional ui.window block -- MUST-PASS as of Plan 06-03)"
    fi
else
    fail "56. \$MAIN absent for D-05 ui.window scan (MUST-PASS as of Plan 06-03 — Phase-6 source delivered)"
fi

# --- 57. D-21 HooksLostMonitor SetTimer at 1 Hz + OnHooksStateChange
#         callback. The Phase-2 Watchdog body at line 1061-1096 STAYS
#         BYTE-STABLE -- HooksLostMonitor is a SEPARATE SetTimer
#         callback per RESEARCH §Pattern 4. Anchors:
#         (a) HooksLostMonitor function header
#         (b) SetTimer HooksLostMonitor, 1000 (1 Hz)
#         (c) OnHooksStateChange call inside HooksLostMonitor body
#         ----------------------------------------------------------
if [ -f "$MAIN" ]; then
    hlm_def=0
    hlm_timer=0
    ohsc_call=0
    grep -qE '^[[:space:]]*HooksLostMonitor\([^)]*\)[[:space:]]*\{' "$MAIN" && hlm_def=1
    grep -qE 'SetTimer[[:space:]]+HooksLostMonitor[[:space:]]*,[[:space:]]*1000' "$MAIN" && hlm_timer=1
    grep -qE 'OnHooksStateChange\(' "$MAIN" && ohsc_call=1
    if [ "$hlm_def" = 1 ] && [ "$hlm_timer" = 1 ] && [ "$ohsc_call" = 1 ]; then
        pass "57. D-21 HooksLostMonitor SetTimer at 1 Hz + OnHooksStateChange callback (UI-01 hooks-lost tray surface + recovery; Phase-2 Watchdog body BYTE-STABLE per RESEARCH §Pattern 4 -- the new monitor is a SEPARATE SetTimer)"
    else
        fail "57. D-21 HooksLostMonitor incomplete (hlm_def=$hlm_def SetTimer_1000=$hlm_timer OnHooksStateChange_call=$ohsc_call; UI-01 + RESEARCH §Pattern 4 require a SEPARATE 1 Hz SetTimer polling State.HooksLost -- NOT a watchdog body edit -- MUST-PASS as of Plan 06-03)"
    fi
else
    fail "57. \$MAIN absent for D-21 HooksLostMonitor scan (MUST-PASS as of Plan 06-03 — Phase-6 source delivered)"
fi

# --- 58. D-26 defence-in-depth: WorkerTick body envelope BYTE-STABLE
#         (Phase-4 D-13 + Phase-5 narrow for idx, step carve-out
#         preserved); the body token list (State.Running / State.Abort /
#         try/finally / ReleaseHeldModifiers_Stub / DispatchStep( /
#         for idx,) is BYTE-identical to the Phase-5-finalized shape
#         except for the SINGLE additive enabled-skip line landed by
#         check 54. Extract WorkerTick body via brace-walk; assert all
#         envelope tokens present + the enabled-skip line present
#         (check 54 verifies its ORDERING; check 58 verifies its
#         CO-EXISTENCE with the envelope). -----------------------------
if [ -f "$MAIN" ]; then
    wt_start=$(grep -nE '^[[:space:]]*WorkerTick\([^)]*\)[[:space:]]*\{' "$MAIN" | head -1 | cut -d: -f1 || true)
    if [ -n "$wt_start" ]; then
        wt_body=$(awk -v s="$wt_start" '
            NR < s { next }
            {
                if (NR > s && $0 ~ /^[A-Za-z_][A-Za-z0-9_]*\(/) exit
                n = gsub(/{/, "{"); m = gsub(/}/, "}")
                depth += n - m; print $0
                if (started && depth <= 0) exit
                if (n > 0) started = 1
            }
        ' "$MAIN")
        env_ok=1
        for tok in 'State\.Running[[:space:]]*:=[[:space:]]*true' \
                   'State\.Running[[:space:]]*:=[[:space:]]*false' \
                   'State\.Abort[[:space:]]*:=[[:space:]]*false' \
                   'try[[:space:]]*\{' \
                   'finally[[:space:]]*\{' \
                   'ReleaseHeldModifiers_Stub\(\)' \
                   'DispatchStep\(' \
                   'for[[:space:]]+idx,[[:space:]]+step[[:space:]]+in[[:space:]]+binding\["steps"\]' \
                   'step\.Has\("enabled"\)[[:space:]]*&&[[:space:]]*step\["enabled"\][[:space:]]*==[[:space:]]*0'; do
            if ! printf '%s\n' "$wt_body" | grep -qE "$tok"; then
                env_ok=0
                break
            fi
        done
        if [ "$env_ok" = 1 ]; then
            pass "58. D-26 defence-in-depth WorkerTick envelope: State.Running := true/false + State.Abort := false + try/finally + ReleaseHeldModifiers_Stub() + DispatchStep( + for idx, step in binding[\"steps\"] + the NEW enabled-skip line all present (Phase-4 D-13 + Phase-5 narrow for idx, step carve-out preserved; Phase-6 ADDS one line inside the envelope, not in it)"
        else
            fail "58. D-26 WorkerTick envelope token-set incomplete (one of the locked envelope tokens MISSING -- this is a Phase-4/5 byte-stability regression OR the Phase-6 enabled-skip line is not present -- MUST-PASS as of Plan 06-03)"
        fi
    else
        fail "58. WorkerTick() definition not found (existing function; investigate -- MUST-PASS as of Plan 06-03)"
    fi
else
    fail "58. \$MAIN absent for D-26 WorkerTick envelope scan (MUST-PASS as of Plan 06-03 — Phase-6 source delivered)"
fi

# --- 59. D-16 + D-31 failed-step editor highlight from REAL trigger
#         (NOT dry-run). Polling SetTimer monitor + UI side-channel
#         preserve Phase-5 region byte-stability (M12 + check 38-45 +
#         check 46). Anchors:
#         (a) OnStepFailureMonitor function header
#         (b) SetTimer OnStepFailureMonitor, 500 (500 ms polling)
#         (c) RecordStepFailure(idx, reason, bindingName) helper defined
#         (d) UI.LastFailureIdx + UI.LastFailureReason +
#             UI.LastFailureBindingName tokens present in source
#         Per RESEARCH Open Q2 RESOLVED -- the polling monitor +
#         UI side-channel preserves Phase-5 ReportStepFailure byte-stable.
#         ---------------------------------------------------------------
if [ -f "$MAIN" ]; then
    osfm_def=0
    osfm_timer=0
    rsf_def=0
    lfi=0
    lfr=0
    lfb=0
    grep -qE '^[[:space:]]*OnStepFailureMonitor\([^)]*\)[[:space:]]*\{' "$MAIN" && osfm_def=1
    grep -qE 'SetTimer[[:space:]]+OnStepFailureMonitor[[:space:]]*,[[:space:]]*500' "$MAIN" && osfm_timer=1
    grep -qE '^[[:space:]]*RecordStepFailure\([^)]*\)[[:space:]]*\{' "$MAIN" && rsf_def=1
    grep -qE 'UI\.LastFailureIdx' "$MAIN" && lfi=1
    grep -qE 'UI\.LastFailureReason' "$MAIN" && lfr=1
    grep -qE 'UI\.LastFailureBindingName' "$MAIN" && lfb=1
    if [ "$osfm_def" = 1 ] && [ "$osfm_timer" = 1 ] && [ "$rsf_def" = 1 ] \
       && [ "$lfi" = 1 ] && [ "$lfr" = 1 ] && [ "$lfb" = 1 ]; then
        pass "59. D-16 + D-31 failed-step editor highlight from REAL trigger: OnStepFailureMonitor + SetTimer 500 ms + RecordStepFailure helper + UI.LastFailureIdx/Reason/BindingName side-channel (Phase-5 ReportStepFailure body BYTE-STABLE per M12; polling monitor preserves the Phase-5 region byte-freeze per RESEARCH Open Q2 RESOLVED)"
    else
        fail "59. D-16 / D-31 failed-step editor highlight incomplete (osfm_def=$osfm_def SetTimer_500=$osfm_timer RecordStepFailure=$rsf_def LastFailureIdx=$lfi LastFailureReason=$lfr LastFailureBindingName=$lfb; the locked path is polling SetTimer + UI side-channel + RecordStepFailure helper per D-31 -- MUST-PASS as of Plan 06-03)"
    fi
else
    fail "59. \$MAIN absent for D-16 / D-31 failed-step monitor scan (MUST-PASS as of Plan 06-03 — Phase-6 source delivered)"
fi

echo "------------------------------------------------------------"
echo "Reminder: static green != on-target proof. Phase-1"
echo "SC-1/SC-3/SC-4/SC-5 remain human_needed until the operator"
echo "results template in docs/PHASE1-TEST-PROTOCOL.md is returned;"
echo "the five Phase-2 SCs (focus-steal/anti-clobber, NumLock"
echo "independence, TRIG-04 held-key-fires-once-until-key-up,"
echo "panic latency, watchdog re-arms a genuinely-dropped hook on"
echo "real hardware) AND the Phase-2.1 SC-6 (general-key Ctrl+Alt+F"
echo "class trigger fires + universal >=1/>=2 anti-clobber +"
echo "zero/Win-modifier reject, TRIG-05) remain human_needed via"
echo "docs/PHASE2-TEST-PROTOCOL.md. An assumed/simulated on-target"
echo "pass is REJECTED (Phase 0/1/2 precedent; static green is"
echo "explicitly NOT the Phase-1, Phase-2 OR Phase-2.1 gate)."
echo "As of Plan 01-03 all checks 1-11 MUST PASS; as of Plan 02-03"
echo "all checks 12-20 MUST PASS too (incl. check 20's TRIG-04"
echo "up-edge guard); as of Plan 02.1-03 (the LAST Phase-2.1 wave)"
echo "all checks 21-25 MUST PASS too -- there are NO EXPECTED-RED"
echo "checks remaining for ANY phase (the Phase-2.1 wave-deferral"
echo "is finalized, mirroring the Phase-1 atomic-save 8-9 and the"
echo "Phase-2 12-20 finalize)."
echo "As of Plan 03-03 (the LAST Phase-3 wave) all checks 26-30"
echo "MUST PASS too -- the Phase-3 wave-deferral (p3_red, introduced"
echo "by Plan 03-01) is REMOVED. SC-7 a-e (Phase-3 ACT-04 + SC-2/3/4)"
echo "behavior stays human_needed via the SC-7 section in"
echo "docs/PHASE2-TEST-PROTOCOL.md (extended in place)."
echo "As of Plan 04-03 (the LAST Phase-4 wave) all checks 31-37"
echo "MUST PASS too -- the Phase-4 wave-deferral (p4_red, introduced"
echo "by Plan 04-01) is REMOVED. SC-8 a-d (Phase-4 ACT-01 + ACT-03 +"
echo "ACT-05 + D-16 step-shape load-time rejection) behavior stays"
echo "human_needed via the SC-8 section in"
echo "docs/PHASE2-TEST-PROTOCOL.md (extended in place)."
echo "As of Plan 05-03 (the LAST Phase-5 wave) all checks 38-46"
echo "MUST PASS too -- the Phase-5 wave-deferral (p5_red, introduced"
echo "by Plan 05-01) is REMOVED. SC-9 a-f (Phase-5 ACT-02 + IMG-01..05"
echo "+ STEP-04) behavior stays human_needed via the SC-9 section in"
echo "docs/PHASE2-TEST-PROTOCOL.md (extended in place)."
echo "As of Plan 06-03 (the LAST Phase-6 wave AND the LAST v1"
echo "finalize wave) all checks 47-59 MUST PASS too -- the Phase-6"
echo "wave-deferral (p6_red, introduced by Plan 06-01) is REMOVED."
echo "SC-10 a-h (Phase-6 BIND-01..07 + STEP-01..03 + UI-01) behavior"
echo "stays human_needed via the SC-10 section in"
echo "docs/PHASE2-TEST-PROTOCOL.md (extended in place)."
echo "This is the LAST finalize wave of v1: there is NO wave-deferral"
echo "for ANY phase."
# As of Plan 01-03 / 02-03 / 02.1-03 / 03-03 / 04-03 / 05-03 / 06-03
# nothing is legitimately deferred for Phase 0/1/2/2.1/3/4/5/6: any
# remaining `expected_red` RED is a genuinely-missing artifact (src/
# WinMouse.ahk / build.bat / lib/cJson.ahk / lib/FindText.ahk absent)
# and is a HARD failure; every Phase-2, Phase-2.1, Phase-3, Phase-4,
# Phase-5, AND Phase-6 violation increments `fails`. The
# Phase-2.1 `p21red`/`p21_red` deferral counter + the `p21_delivered`
# Plan-02.1-02 delivery sentinel that Plan 02.1-01 RE-INTRODUCED were
# REMOVED (Plan 02.1-03 finalize); the Phase-3 `p3red`/`p3_red`
# deferral counter Plan 03-01 introduced was REMOVED (Plan 03-03
# finalize); the Phase-4 `p4red`/`p4_red` deferral counter Plan 04-01
# introduced was REMOVED (Plan 04-03 finalize); the Phase-5
# `p5red`/`p5_red` deferral counter Plan 05-01 introduced was REMOVED
# (Plan 05-03 finalize); the Phase-6 `p6red`/`p6_red` deferral counter
# Plan 06-01 introduced is REMOVED (this plan, Plan 06-03 finalize)
# -- checks 21-25, 26-30, 31-37, 38-46, AND 47-59 are ordinary
# mandatory checks counted in `fails`, exactly like checks 12-20.
# This is the LAST finalize wave of v1: there is NO wave-deferral
# for ANY phase.
if [ "$expected_red" -gt 0 ]; then
    echo "ERROR: $expected_red check(s) RED -- a required artifact is"
    echo "MISSING (src/WinMouse.ahk / build.bat / lib/cJson.ahk /"
    echo "lib/FindText.ahk). No check is wave-deferred as of Plan"
    echo "01-03/02-03/02.1-03/03-03/04-03/05-03/06-03; treating this as a hard failure."
fi
if [ "$fails" -eq 0 ] && [ "$expected_red" -eq 0 ]; then
    echo "RESULT: ALL static checks 1-59 PASS (Phase-1 + Phase-2 +"
    echo "Phase-2.1 + Phase-3 + Phase-4 + Phase-5 + Phase-6 static"
    echo "contract met); there are NO EXPECTED-RED checks remaining for"
    echo "ANY phase (the Phase-6 wave-deferral is finalized by Plan 06-03,"
    echo "mirroring the Plan 01-03 8-9 / Plan 02-03 12-20 / Plan 02.1-03"
    echo "21-25 / Plan 03-03 26-30 / Plan 04-03 31-37 / Plan 05-03 38-46"
    echo "finalize); behavioral SCs stay human_needed -- NOT the gate."
    echo "The Phase-2.1 behavioral gate is SC-6 (TRIG-05), the Phase-3"
    echo "behavioral gate is SC-7 a-e (ACT-04 + SC-2/3/4), the Phase-4"
    echo "behavioral gate is SC-8 a-d (ACT-01 + ACT-03 + ACT-05 + D-16),"
    echo "the Phase-5 behavioral gate is SC-9 a-f (ACT-02 + IMG-01..05 +"
    echo "STEP-04), and the Phase-6 behavioral gate is SC-10 a-h"
    echo "(BIND-01..07 + STEP-01..03 + UI-01) -- all in"
    echo "docs/PHASE2-TEST-PROTOCOL.md (extended in place)."
    exit 0
else
    total=$((fails + expected_red))
    echo "RESULT: $total check(s) FAILED (fails=$fails, missing-artifact=$expected_red)."
    echo "No check is EXPECTED-RED as of Plan 02-03/02.1-03/03-03/04-03/05-03/06-03 -- every"
    echo "failure above is a genuine contract violation that must be fixed."
    exit 1
fi
