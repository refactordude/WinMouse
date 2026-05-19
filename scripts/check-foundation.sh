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
#  source. Checks that target src/WinMouse.ahk / the evolved build.bat are
#  EXPECTED-RED until Wave 1/2 writes them -- checks 1-3 (this plan's own
#  artifacts) MUST pass now.
# ============================================================================
set -euo pipefail

MAIN="src/WinMouse.ahk"
BUILD="build.bat"
CJSON="lib/cJson.ahk"
PROTO="docs/PHASE1-TEST-PROTOCOL.md"

fails=0
expected_red=0
pass() { printf '  PASS  %s\n' "$1"; }
fail() { printf '  FAIL  %s\n' "$1"; fails=$((fails + 1)); }
# A check that legitimately cannot pass until a later wave writes its target.
red()  { printf '  RED   %s\n' "$1"; expected_red=$((expected_red + 1)); }

echo "============================================================"
echo " WinMouse Phase 1 -- STATIC contract check (NOT on-target proof)"
echo " Substitutes for an unavailable AHK v2 linter on the Linux box."
echo " SC-1/SC-3/SC-4/SC-5 behavioral truth is operator-verified"
echo " (human_needed) -- docs/PHASE1-TEST-PROTOCOL.md."
echo " Checks 1-3 = this plan (Wave 0, MUST pass)."
echo " Checks 4-11 = src/WinMouse.ahk / evolved build.bat"
echo "             = EXPECTED RED until Wave 1/2 writes them."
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
#  Checks 4-11 target src/WinMouse.ahk / the evolved build.bat. They are
#  EXPECTED RED until Wave 1/2. Every $MAIN/$BUILD check is guarded with an
#  existence test so this script does not abort under `set -e` before the
#  source is written.
# ===========================================================================

# --- 4. MAIN exists AND #Includes the vendored lib (Wave 1) ----------------
if [ -f "$MAIN" ]; then
    if grep -qE '#Include[[:space:]].*cJson\.ahk' "$MAIN"; then
        pass "4. $MAIN #Includes lib cJson.ahk"
    else
        fail "4. $MAIN exists but does NOT #Include cJson.ahk"
    fi
else
    red "4. $MAIN absent -- #Include-cJson check EXPECTED RED until Wave 1"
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
    red "5. $MAIN absent -- DPI-first / fallback-order check EXPECTED RED until Wave 1"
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
    red "6. $MAIN absent -- A_ScriptDir config-path check EXPECTED RED until Wave 1"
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
    red "7. $MAIN absent -- corrupt-backup contract check EXPECTED RED until Wave 1"
fi

# --- 8. Atomic write helper = MoveFileExW, NOT FileMove (Wave 2) ----------
# RESEARCH NOTE 2: FileMove(...,1) is delete-then-move (non-atomic) -> fails SC-5.
if [ -f "$MAIN" ]; then
    if grep -qF 'MoveFileExW' "$MAIN" \
       && grep -qE '0x1|MOVEFILE_REPLACE_EXISTING' "$MAIN" \
       && ! grep -qF 'FileMove' "$MAIN"; then
        pass "8. atomic write: MoveFileExW + MOVEFILE_REPLACE_EXISTING(0x1), FileMove absent (NOTE 2)"
    else
        fail "8. atomic-write contract wrong (no MoveFileExW / no 0x1 / FileMove present -> SC-5 risk)"
    fi
else
    red "8. $MAIN absent -- MoveFileExW/no-FileMove check EXPECTED RED until Wave 2"
fi

# --- 9. Temp file in the exe's own dir, not %TEMP% (Wave 2) ---------------
# Cross-volume %TEMP% degrades MoveFileExW to non-atomic copy+delete.
if [ -f "$MAIN" ]; then
    if grep -qF 'A_ScriptDir' "$MAIN" \
       && ! grep -qiE 'A_Temp|%TEMP%|EnvGet\("TEMP"\)' "$MAIN"; then
        pass "9. save temp uses A_ScriptDir (same volume); no A_Temp/%TEMP% (atomic-replace safe)"
    else
        fail "9. temp not in A_ScriptDir OR uses %TEMP%/A_Temp (cross-volume -> non-atomic)"
    fi
else
    red "9. $MAIN absent -- temp-in-A_ScriptDir check EXPECTED RED until Wave 2"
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
    red "10. $MAIN absent -- no-static-dpiAware check EXPECTED RED until Wave 1/2"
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
        red "11. build.bat absent -- WinMouse.exe emit check EXPECTED RED until Wave 1/2"
    fi
fi

echo "------------------------------------------------------------"
echo "Reminder: static green != on-target proof. SC-1/SC-3/SC-4/SC-5"
echo "remain human_needed until the operator results template in"
echo "docs/PHASE1-TEST-PROTOCOL.md is returned (Phase 0 precedent;"
echo "static green is explicitly NOT the Phase-1 gate)."
if [ "$expected_red" -gt 0 ]; then
    echo "EXPECTED-RED this wave: $expected_red check(s) target src/WinMouse.ahk"
    echo "/ the evolved build.bat (Wave 1/2 writes them). Checks 1-3 (Wave 0"
    echo "artifacts: cJson vendor, operator protocol, gate banner) MUST pass."
fi
if [ "$fails" -eq 0 ]; then
    if [ "$expected_red" -gt 0 ]; then
        echo "RESULT: Wave-0 checks (1-3) PASS; $expected_red EXPECTED-RED until Wave 1/2."
        # Non-zero so a green-light is impossible until Wave 1/2 lands the source.
        exit 1
    fi
    echo "RESULT: ALL static checks PASS (Wave 1/2 source present)."
    exit 0
else
    echo "RESULT: $fails non-expected-red check(s) FAILED."
    echo "NOTE: checks 4-11 are EXPECTED RED until Wave 1/2 delivers"
    echo "src/WinMouse.ahk + the evolved build.bat. Checks 1-3 (this"
    echo "plan's Wave-0 artifacts) MUST pass."
    exit 1
fi
