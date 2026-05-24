---
phase: 00-feasibility-spike
reviewed: 2026-05-18T00:00:00Z
depth: standard
files_reviewed: 6
files_reviewed_list:
  - src/spike/feasibility.ahk
  - build.bat
  - scripts/check-spike.sh
  - docs/PHASE0-TEST-PROTOCOL.md
  - docs/PHASE0-FINDINGS.md
  - .gitignore
findings:
  critical: 0
  warning: 2
  info: 5
  total: 7
status: issues_found
---

# Phase 0: Code Review Report

**Reviewed:** 2026-05-18
**Depth:** standard
**Files Reviewed:** 6
**Status:** issues_found

## Summary

Reviewed the Phase 0 feasibility spike: the AutoHotkey v2 source (`src/spike/feasibility.ahk`), the Windows build batch (`build.bat`), the bash static contract gate (`scripts/check-spike.sh`), the two operator docs, and `.gitignore`. These were reviewed for correctness against the documented Win32 API contract (`00-RESEARCH.md`, `00-CONTEXT.md`), internal consistency, and robustness — the `.exe` is intentionally operator-verified on the real Win10 1607 LTSB target and is correctly excluded from in-repo build/run, per the documented model.

Overall the artifacts are high quality and internally consistent. The DPI fallback-probe chain, the `RTL_OSVERSIONINFOW` struct layout, the `POINT` buffer round-trip, the `SysGet` indices, and the `CoordMode` usage all match the cited Microsoft / AHK v2 documentation. The bash gate was tested against `set -euo pipefail` edge cases (empty `grep` capture, false `grep -q` branches, the `fails` counter arithmetic, and the empty-`ctx_ln` integer-comparison guard) and is robust — no false-abort or silent-skip behavior. The verbatim UIPI message is byte-identical across `check-spike.sh`, `PHASE0-TEST-PROTOCOL.md`, and `PHASE0-FINDINGS.md`.

No critical or security issues. Two warnings concern correctness gaps that could let a behaviorally-wrong spike pass the static gate, and a real-world robustness edge in `build.bat`. The remaining items are minor consistency/maintainability notes.

## Warnings

### WR-01: `SetProcessDPIAware` BOOL return is consumed inside an `&&` with no else-branch — a failed call silently records "FAILED" even when the export is present

**File:** `src/spike/feasibility.ahk:86-92`
**Issue:** The proven-path logic is:

```ahk
if (user32Avail && DllCall("SetProcessDPIAware")) {
    DpiPathUsed := "SetProcessDPIAware (user32, system-DPI-aware)"
    return Map("ctx", ctxAvail, "shcore", shcoreAvail, "user32", 1)
}
DpiPathUsed := "FAILED -- no DPI awareness applied"
return Map("ctx", ctxAvail, "shcore", shcoreAvail, "user32", user32Avail)
```

This is logically correct, but the failure path collapses two distinct conditions into one indistinguishable "FAILED" string:
1. `SetProcessDPIAware` export absent (`user32Avail == 0`) — should be impossible on Vista+, a genuine red flag.
2. `SetProcessDPIAware` present but the `DllCall` returned 0 (e.g. awareness already set by a shim/manifest before the script ran, yielding `ERROR_ACCESS_DENIED`).

For a hard-gate feasibility spike whose entire purpose is to *identify which DPI path works*, "FAILED" without the distinguishing reason weakens the operator evidence. The contract (`00-RESEARCH.md`, "Report the active DPI path… so a virtualized run is visible") expects the operator to be able to act on *why* it failed. Additionally, `DllCall("SetProcessDPIAware")` here omits an explicit return type; AHK v2 defaults the `DllCall` return to `Int`, which is correct for a `BOOL`, but being explicit (`"Int"`) matches the `RtlGetVersion` call's style and removes any ambiguity for a future maintainer.

**Fix:** Distinguish the two failure modes and make the return type explicit:

```ahk
if (user32Avail) {
    if (DllCall("SetProcessDPIAware", "Int")) {
        DpiPathUsed := "SetProcessDPIAware (user32, system-DPI-aware)"
        return Map("ctx", ctxAvail, "shcore", shcoreAvail, "user32", 1)
    }
    DpiPathUsed := "FAILED -- SetProcessDPIAware present but call returned 0 "
                 . "(awareness already set before script? GetLastError="
                 . DllCall("GetLastError", "UInt") ")"
    return Map("ctx", ctxAvail, "shcore", shcoreAvail, "user32", 1)
}
DpiPathUsed := "FAILED -- SetProcessDPIAware export ABSENT (unexpected on Vista+)"
return Map("ctx", ctxAvail, "shcore", shcoreAvail, "user32", 0)
```

### WR-02: `build.bat` only inspects `ERRORLEVEL` and does not verify the output file was actually produced; a stale `WinMouse-spike.exe` can be misreported as a fresh "BUILD OK"

**File:** `build.bat:33-46`
**Issue:** Success is decided solely by `if errorlevel 1`. If a previous run produced `WinMouse-spike.exe` and a later `Ahk2Exe` invocation exits 0 without regenerating it (or `Ahk2Exe` writes to a different path because of an unexpected base layout), the script prints `BUILD OK -- emitted WinMouse-spike.exe` while the on-disk exe is stale. For a Phase-0 hard gate where the operator then transfers and runs that exact file, a stale binary silently invalidates the on-target evidence. There is also no guard that `%AHK2EXE%` / `%BASE%` exist before invoking — the failure message references them, but the script could also fail with a less obvious "command not found" if `AHK_HOME` points at a v1 install (different layout). The exe-existence check is the cheap, high-value guard.

**Fix:** Delete any prior artifact before building and assert it exists afterward:

```bat
if exist "WinMouse-spike.exe" del /q "WinMouse-spike.exe"

"%AHK2EXE%" /in "src\spike\feasibility.ahk" /out "WinMouse-spike.exe" /base "%BASE%" /compress 0

if errorlevel 1 goto :failed
if not exist "WinMouse-spike.exe" (
    echo.
    echo BUILD FAILED. Ahk2Exe returned 0 but WinMouse-spike.exe was not produced.
    exit /b 1
)
echo.
echo BUILD OK -- emitted WinMouse-spike.exe
...
exit /b 0

:failed
echo.
echo BUILD FAILED. Check that AHK_HOME points at an AutoHotkey v2 install
echo ^(expected: "%AHK2EXE%" and "%BASE%"^).
exit /b 1
```

## Info

### IN-01: `check-spike.sh` Check 6 anchors the 5-point assertion to a comment phrase, not to executable structure — a behavioral regression in the point set would not be caught

**File:** `scripts/check-spike.sh:88-94`
**Issue:** Check 6 passes if `dx <= 1 && dy <= 1` appears AND a prose phrase like `5[ -]point` / `4 corners + center` appears. Check 2 was deliberately and correctly anchored to the executable `HasExport(...)` probe lines rather than prose (good — the comment in `check-spike.sh:48-52` explains exactly why). Check 6 does not get the same rigor: the `points := [ ... ]` array could be edited down to 3 points, or the `for pt in points` loop could be altered, and the gate would still pass as long as the comment block still says "5 test points: … + center" and the `dx <= 1 && dy <= 1` literal survives. This is a known static-gate false-negative class, consistent with the file's own stated philosophy. Low impact because the operator's 5-row results table is the real proof, but the gate is weaker than it presents.

**Fix:** Add a structural anchor that counts the literal point entries, e.g. assert the `points := [` array contains at least 5 `[... , ...]` rows, or grep for the five comment tags (`top-left`, `top-right`, `bottom-left`, `bottom-right`, `center`) that label the array entries — anchored to the array region, mirroring the Check-2 rationale.

### IN-02: `check-spike.sh` Check 4 regex requires `CoordMode "Mouse","Screen"` on a single line; a valid AHK v2 expression-syntax variant would false-FAIL

**File:** `scripts/check-spike.sh:75`
**Issue:** `grep -qE 'CoordMode[[:space:]]+"Mouse"[[:space:]]*,[[:space:]]*"Screen"'` matches the current source (`CoordMode "Mouse", "Screen"` at `feasibility.ahk:150`) but is brittle: AHK v2 also accepts the function-call form `CoordMode("Mouse", "Screen")` and line continuations. A future refactor to the equally-correct call syntax would flip this check to FAIL despite identical behavior, blocking the gate on a non-defect. Not a current bug — the source matches — but a maintenance trap.

**Fix:** Loosen to tolerate the optional `(` and quoting variants, e.g. `grep -qE 'CoordMode\(?[[:space:]]*"Mouse"[[:space:]]*,[[:space:]]*"Screen"'`.

### IN-03: Cursor is not restored if any `RoundTripPoint` throws; minor, given the spike exits immediately after

**File:** `src/spike/feasibility.ahk:184-199`
**Issue:** `origin` is captured at line 184 and the cursor is restored at line 199 (`MouseMove origin.x, origin.y, 0`). If a `MouseMove`/`GetCursorPos` in the loop throws (it shouldn't under normal conditions, but a hostile/odd target could), the restore is skipped and the operator's cursor is left at a screen edge. Impact is cosmetic — the script `ExitApp`s right after the MsgBox and this is a one-shot spike, not a long-running tool — but a `try/finally` would make the self-test tidy and is the pattern the real tool will need.

**Fix:** Wrap the loop in `try { ... } finally { MouseMove origin.x, origin.y, 0 }` so the cursor is always returned regardless of a mid-loop fault.

### IN-04: `GetTrueBuild()` returns a 3-part `maj.min.bld` string while `GetRegBuild()` returns a bare build number — the MsgBox labels disambiguate, but the asymmetry is a readability trap

**File:** `src/spike/feasibility.ahk:108-131`
**Issue:** `GetTrueBuild()` returns `"10.0.14393"` (major.minor.build) whereas `GetRegBuild()` returns just `"14393"` (registry `CurrentBuild` is the bare build). The MsgBox (lines 233-235) labels each line so the operator is not misled, and the protocol's results template (`PHASE0-TEST-PROTOCOL.md:215-219`) captures them as separate fields, so this is not a functional defect. However, the differing formats invite a future maintainer to "normalize" them incorrectly, or an operator to record `10.0.14393` where `14393` is expected. A one-line comment noting the intentional format difference would prevent that.

**Fix:** Add a comment at `GetRegBuild()` clarifying it intentionally returns the bare `CurrentBuild` (no `10.0.` prefix) to mirror what `winver`/Settings show, complementing `GetTrueBuild()`'s normalized triplet.

### IN-05: `.gitignore` has a redundant explicit `WinMouse-spike.exe` entry already covered by `*.exe`

**File:** `.gitignore:4-5`
**Issue:** Line 4 (`WinMouse-spike.exe`) is fully subsumed by line 5 (`*.exe`). Harmless and arguably intentional as self-documentation (the comment above explains the artifact model), so this is purely informational, not a defect.

**Fix:** Optional — keep as documented intent, or drop line 4 and rely on `*.exe` plus the existing comment. No action required for correctness.

---

_Reviewed: 2026-05-18_
_Reviewer: Claude (gsd-code-reviewer)_
_Depth: standard_
