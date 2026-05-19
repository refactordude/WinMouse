#!/usr/bin/env bash
# ============================================================================
#  scripts/check-spike.sh  --  Phase 0 Wave-0 STATIC contract gate
# ----------------------------------------------------------------------------
#  BANNER / SCOPE WARNING:
#  This is a STATIC contract check that SUBSTITUTES for an AHK v2 syntax
#  linter -- no AutoHotkey toolchain (and no Wine) exists on this Linux dev
#  box, so grep/file/shell structural assertions stand in for a real lint.
#  A GREEN run here is NOT proof of on-target behavior. The behavioral truth
#  -- SC-1 (the unsigned exe launches as a standard user) and SC-2 (the DPI
#  path + <=1px coordinate round-trip on the real display) -- is
#  OPERATOR-VERIFIED via docs/PHASE0-TEST-PROTOCOL.md and stays `human_needed`
#  until the filled results template is returned. Do not mistake static green
#  for the Phase-0 gate clearing.
# ============================================================================
set -euo pipefail

SPIKE="src/spike/feasibility.ahk"
BUILD="build.bat"
PROTO="docs/PHASE0-TEST-PROTOCOL.md"
FIND="docs/PHASE0-FINDINGS.md"
PROJ=".planning/PROJECT.md"

# Exact verbatim UIPI user-facing message (CONTEXT.md-fixed wording).
UIPI_MSG="WinMouse can't send input to this window because it's running as administrator. Run the target app without elevation, or ask IT to allow-list WinMouse."

fails=0
pass() { printf '  PASS  %s\n' "$1"; }
fail() { printf '  FAIL  %s\n' "$1"; fails=$((fails + 1)); }

echo "============================================================"
echo " WinMouse Phase 0 -- STATIC contract check (NOT on-target proof)"
echo " Substitutes for an unavailable AHK v2 linter on the Linux box."
echo " SC-1/SC-2 behavioral truth is operator-verified (human_needed)."
echo "============================================================"

# --- 1. spike source exists -------------------------------------------------
if [ -f "$SPIKE" ]; then
    pass "1. $SPIKE exists"
else
    fail "1. $SPIKE missing"
    echo "FATAL: cannot continue source assertions without $SPIKE"
    echo "RESULT: $fails check(s) failed"
    exit 1
fi

# --- 2. 3 DPI APIs present AND in fallback order ----------------------------
# Anchor ordering to the EXECUTABLE export-probe calls (the load-bearing
# contract), not free prose in comment blocks -- a comment can legitimately
# mention SetProcessDPIAware before the numbered list mentions the 1703 API,
# which would falsely flip a textual first-match ordering. The HasExport(...)
# probe lines are the real fallback sequence.
ctx_ln=$(grep -nF 'HasExport("user32.dll", "SetProcessDpiAwarenessContext")' "$SPIKE" | head -1 | cut -d: -f1 || true)
awa_ln=$(grep -nF 'HasExport("shcore.dll", "SetProcessDpiAwareness")' "$SPIKE" | head -1 | cut -d: -f1 || true)
dpa_ln=$(grep -nF 'HasExport("user32.dll", "SetProcessDPIAware")' "$SPIKE" | head -1 | cut -d: -f1 || true)
# All three named APIs must also appear at least once anywhere in the source.
if grep -qF 'SetProcessDpiAwarenessContext' "$SPIKE" \
   && grep -qF 'SetProcessDpiAwareness' "$SPIKE" \
   && grep -qF 'SetProcessDPIAware' "$SPIKE" \
   && [ -n "$ctx_ln" ] && [ -n "$awa_ln" ] && [ -n "$dpa_ln" ] \
   && [ "$ctx_ln" -lt "$awa_ln" ] && [ "$awa_ln" -lt "$dpa_ln" ]; then
    pass "2. DPI probe fallback order Context($ctx_ln) < Awareness($awa_ln) < DPIAware($dpa_ln)"
else
    fail "2. DPI probe fallback order wrong/missing (ctx=$ctx_ln awa=$awa_ln dpa=$dpa_ln)"
fi

# --- 3. GetCursorPos + RtlGetVersion ----------------------------------------
if grep -qF 'GetCursorPos' "$SPIKE" && grep -qF 'RtlGetVersion' "$SPIKE"; then
    pass "3. GetCursorPos + RtlGetVersion present"
else
    fail "3. GetCursorPos and/or RtlGetVersion missing"
fi

# --- 4. CoordMode with "Mouse" and "Screen" ---------------------------------
if grep -qE 'CoordMode[[:space:]]+"Mouse"[[:space:]]*,[[:space:]]*"Screen"' "$SPIKE"; then
    pass '4. CoordMode "Mouse","Screen" present'
else
    fail '4. CoordMode "Mouse","Screen" missing'
fi

# --- 5. NO static dpiAware / manifest DPI directive -------------------------
if grep -qiE 'Ahk2Exe-.*dpiAware' "$SPIKE"; then
    fail "5. forbidden static Ahk2Exe dpiAware/manifest DPI directive present"
else
    pass "5. no static Ahk2Exe dpiAware/manifest DPI directive (probe can run)"
fi

# --- 6. 5-point round-trip with <=1px tolerance assertion -------------------
if grep -qF 'dx <= 1 && dy <= 1' "$SPIKE" \
   && grep -qiE '5[ -]point|4 corners \+ (the )?center|4 corners and (the )?center' "$SPIKE"; then
    pass "6. 5-point round-trip with <=1px tolerance assertion present"
else
    fail "6. 5-point/<=1px round-trip assertion not found"
fi

# --- 7. Phase 0 build toolchain conventions preserved ----------------------
# build.bat is, per CONTEXT.md/01-RESEARCH.md Open Question #2, the SINGLE
# reproducible build that Phase 1 EVOLVES to emit the Foundation WinMouse.exe
# (one command, no separate release script). The Phase 0 in/out substrings
# (feasibility.ahk / WinMouse-spike.exe) are intentionally evolved away there.
# Phase 0's behavioral truth is the spike SOURCE + the operator protocol
# (gated by checks 1-6, 8-10) -- NOT the build-script's in/out target, which
# 01-RESEARCH.md states is independent of build.bat's shape. So check #7
# anchors to what is still durable and true: the Phase 0 spike source is
# intact AND build.bat keeps the Phase 0 toolchain conventions (AHK_HOME env
# var + pinned AutoHotkey64 v2 base) so the spike remains rebuildable from
# git history if the operator re-needs it.
if [ -f "$SPIKE" ] \
   && [ -f "$BUILD" ] \
   && grep -qF 'AHK_HOME' "$BUILD" \
   && grep -qF 'AutoHotkey64' "$BUILD"; then
    pass "7. Phase 0 spike source intact; build.bat keeps AHK_HOME + AutoHotkey64 v2 base conventions (single build evolved to WinMouse.exe per CONTEXT.md)"
else
    fail "7. spike source missing OR build.bat dropped AHK_HOME / AutoHotkey64 base conventions"
fi

# --- 8. Plan-02 docs exist (intentionally RED until Plan 02 runs) ----------
if [ -f "$PROTO" ] && [ -f "$FIND" ]; then
    pass "8. $PROTO + $FIND exist"
else
    fail "8. $PROTO and/or $FIND missing (EXPECTED RED until Plan 02 -- Wave 2)"
fi

# --- 9. FINDINGS contains the verbatim UIPI message ------------------------
if [ -f "$FIND" ] && grep -qF "$UIPI_MSG" "$FIND"; then
    pass "9. $FIND contains the verbatim UIPI message string"
else
    fail "9. verbatim UIPI message string not found in $FIND (EXPECTED RED until Plan 02)"
fi

# --- 10. PROJECT.md Go/No-Go row + UIPI constraint reference ---------------
if [ -f "$PROJ" ] && grep -qi 'Go/No-Go' "$PROJ" && grep -qi 'UIPI' "$PROJ"; then
    pass "10. PROJECT.md has a Go/No-Go decision row + UIPI constraint reference"
else
    fail "10. PROJECT.md missing Go/No-Go row and/or UIPI reference (EXPECTED RED until Plan 02)"
fi

echo "------------------------------------------------------------"
if [ "$fails" -eq 0 ]; then
    echo "RESULT: ALL static checks PASS."
    echo "Reminder: static green != on-target proof. SC-1/SC-2 remain"
    echo "human_needed until the operator results template is returned."
    exit 0
else
    echo "RESULT: $fails check(s) FAILED."
    echo "NOTE: checks 8/9/10 are EXPECTED to fail until Plan 02 (Wave 2)"
    echo "delivers the docs/ files + PROJECT.md edits. Checks 1-7 (Plan 01"
    echo "source/build contract) MUST pass."
    exit 1
fi
