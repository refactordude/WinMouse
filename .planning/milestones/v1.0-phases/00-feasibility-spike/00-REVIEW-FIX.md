---
phase: 00-feasibility-spike
fixed_at: 2026-05-18T00:00:00Z
review_path: .planning/phases/00-feasibility-spike/00-REVIEW.md
iteration: 1
findings_in_scope: 2
fixed: 2
skipped: 0
status: all_fixed
---

# Phase 0: Code Review Fix Report

**Fixed at:** 2026-05-18
**Source review:** .planning/phases/00-feasibility-spike/00-REVIEW.md
**Iteration:** 1

**Summary:**
- Findings in scope: 2 (Critical + Warning; 0 Critical, 2 Warning)
- Fixed: 2
- Skipped: 0

Scope was `critical_warning`: WR-01 and WR-02 only. The 5 Info findings
(IN-01..IN-05) were intentionally out of scope for this pass and were not
touched.

Environment note: this Linux box has no AutoHotkey toolchain and no Wine, so
`feasibility.ahk` / `build.bat` cannot be compiled or run here. Per the
documented Phase-0 model, the in-repo lint substitute is the static contract
gate `scripts/check-spike.sh`. It was run for real after each fix and exited
0 with all 10 checks PASS. No build/run output was fabricated.

## Fixed Issues

### WR-01: `SetProcessDPIAware` BOOL return consumed inside an `&&` with no else-branch

**Files modified:** `src/spike/feasibility.ahk`
**Commit:** bc16cc4
**Applied fix:** Split the single `if (user32Avail && DllCall(...))` into a
nested `if (user32Avail) { if (DllCall("SetProcessDPIAware", "Int")) ... }`
structure so the two failure modes are now distinct, named strings:
"export ABSENT (unexpected on Vista+)" vs "present but call returned 0
(awareness already set before script? GetLastError=<n>)". The `DllCall`
return type was made explicit (`"Int"`) to match the `RtlGetVersion` call
style, per the reviewer's guidance and the RESEARCH.md contract ("Report the
active DPI path so a virtualized run is visible").

**Intelligent adaptation:** The reviewer's snippet read the error via a
second `DllCall("GetLastError", "UInt")`. This was adapted to the built-in
`A_LastError` variable (captured immediately after the failed `DllCall`
returns). In AutoHotkey v2, issuing another `DllCall` to read GetLastError
observes a thread error state already perturbed by the AHK runtime's own
post-call handling and would misreport the cause; `A_LastError` is the
correct, documented idiom and preserves the reviewer's intent (surface the
distinguishing OS error code to the operator). The reviewer snippet also had
a missing string-concatenation `.` before the trailing `")"` (an AHK v2
syntax error); the applied code uses correct `.` concatenation.

The `user32` map value is now `1` on the "present but returned 0" path
(rather than the old conflated `user32Avail`), so the result MsgBox
correctly shows the export as AVAILABLE while the path string explains the
runtime failure — exactly the operator-actionable distinction the finding
asked for.

### WR-02: `build.bat` only inspects `ERRORLEVEL`, does not verify the output file was produced

**Files modified:** `build.bat`
**Commit:** ab5061a
**Applied fix:** Added `if exist "WinMouse-spike.exe" del /q
"WinMouse-spike.exe"` before the `Ahk2Exe` invocation so a stale binary from
a prior run can never be misreported as a fresh "BUILD OK". After the build,
added an explicit `if not exist "WinMouse-spike.exe"` guard that fails with a
clear message ("Ahk2Exe returned 0 but WinMouse-spike.exe was not produced",
including a hint that a v1 install has a different base/compiler layout).
Restructured the error handling to a shared `:failed` label via
`if errorlevel 1 goto :failed`, with the label placed after `exit /b 0` so it
is unreachable on the success path. `%%AHK_HOME%%` is `%`-escaped for literal
output in the `echo`, and parentheses inside `echo` lines are `^`-escaped.
All four tokens the static gate's Check 7 greps for (`AHK_HOME`,
`AutoHotkey64`, `feasibility.ahk`, `WinMouse-spike.exe`) remain present, so
the contract gate still passes.

## Verification

3-tier verification was applied per fix:

- **Tier 1 (always):** Re-read each modified region after editing; confirmed
  fix text present and surrounding code intact (balanced braces / valid AHK
  v2 concatenation for WR-01; correct batch label/escaping structure for
  WR-02).
- **Tier 2 (syntax check):** Not available — no AHK or batch syntax checker
  exists on this Linux box (this is the documented premise of the Phase-0
  spike). Fell back to Tier 3.
- **Tier 3 (fallback / project lint substitute):** Ran the project's
  designated static contract gate `bash scripts/check-spike.sh` after each
  fix. Both runs exited 0 with all 10 checks PASS (Check 2 DPI fallback-order
  anchors and Check 7 build.bat tokens both still satisfied). Baseline before
  any edit was also all-PASS / exit 0.

Note on logic-bug limitation: WR-01 changes a control-flow branch in code
that cannot be executed on this box (no AHK runtime). The change is
structurally and idiomatically correct against the documented AHK v2 / Win32
contract in 00-RESEARCH.md, but the runtime behavior of the new failure-mode
branch is necessarily operator-verified on the real Win10 1607 LTSB target
(consistent with the entire Phase-0 model — SC-1/SC-2 remain `human_needed`
until the operator results template is returned). The fix does not alter the
proven success path (round-trip under `SetProcessDPIAware`), only the
diagnostic detail emitted when that path is unavailable or denied.

---

_Fixed: 2026-05-18_
_Fixer: Claude (gsd-code-fixer)_
_Iteration: 1_
