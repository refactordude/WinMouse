---
phase: 00-feasibility-spike
plan: 01
subsystem: infra
tags: [autohotkey-v2, ahk2exe, win32-dpi, dpi-awareness, getcursorpos, rtlgetversion, static-contract-check, packaging]

# Dependency graph
requires: []
provides:
  - "src/spike/feasibility.ahk — AHK v2 spike: 3-API DPI probe-and-fallback proven under SetProcessDPIAware, RtlGetVersion shim-resistant build detection, 5-point <=1px coordinate round-trip self-test, virtual-desktop metrics, PASS/FAIL MsgBox"
  - "build.bat — reproducible one-command Ahk2Exe build (env-var AHK_HOME, AutoHotkey64 v2 base, /compress 0, emits WinMouse-spike.exe)"
  - ".gitignore — keeps the operator-built binary out of the repo"
  - "scripts/check-spike.sh — executable Linux Wave-0 static contract gate (no AHK runtime) with not-on-target-proof banner"
affects: [00-02 (Plan 02 supplies docs/PHASE0-TEST-PROTOCOL.md + docs/PHASE0-FINDINGS.md + PROJECT.md Go/No-Go + UIPI edits that turn check-spike.sh fully green), 01-foundation (extends src/ + build.bat into the real portable build pipeline)]

# Tech tracking
tech-stack:
  added: [AutoHotkey v2.0 (target-side, build only), Ahk2Exe AutoHotkey64 base, bash static-contract checker]
  patterns:
    - "Runtime DPI declaration via DllCall at top of script (NOT static Ahk2Exe manifest) so probe-and-fallback can execute"
    - "Export-presence probe (GetModuleHandle/LoadLibrary/GetProcAddress) instead of blind DllCall + try/catch"
    - "Shim-resistant OS build via RtlGetVersion primary + registry fallback + A_OSVersion cross-check"
    - "Bimodal validation: static contract grep on Linux + operator-verified behavioral truth (human_needed)"
    - "Single env-var (AHK_HOME) parameterized Ahk2Exe build, no packer (/compress 0)"

key-files:
  created:
    - src/spike/feasibility.ahk
    - build.bat
    - .gitignore
    - scripts/check-spike.sh
  modified: []

key-decisions:
  - "DPI awareness set by runtime DllCall (top of script), never by a static Ahk2Exe manifest directive — a manifest would set awareness before the script runs and defeat the runtime probe"
  - "Round-trip proven under SetProcessDPIAware (user32, guaranteed on build 14393); the 1703-only and shcore APIs are probe-only and reported for the FINDINGS doc"
  - "check-spike.sh anchors the DPI fallback-order assertion to the executable HasExport() probe lines, not free prose, so a comment can mention an API out of order without false-failing the contract"

patterns-established:
  - "Pattern: runtime DPI probe-and-fallback ordered Context->Awareness->DPIAware, prove under the guaranteed path"
  - "Pattern: 5 test points = 4 corners + center, each 2px inside the work area, <=1px tolerance on both axes"
  - "Pattern: static-contract checker carries an explicit banner that green != on-target proof (anti-false-confidence)"
  - "Pattern: Wave1->Wave2 ordering — checks 8/9/10 intentionally RED until Plan 02 delivers docs/PROJECT.md edits"

requirements-completed: [PKG-01]

# Metrics
duration: 4min
completed: 2026-05-18
---

# Phase 0 Plan 01: Feasibility Spike Source & Static Gate Summary

**AutoHotkey v2 spike (3-API DPI probe proven under SetProcessDPIAware + RtlGetVersion build detection + 5-point <=1px round-trip + PASS/FAIL MsgBox), a reproducible env-var Ahk2Exe build script, and an executable Linux static-contract gate — the in-repo proof substitute for the unbuildable, operator-verified exe.**

## Performance

- **Duration:** 4 min
- **Started:** 2026-05-18T10:59:24Z
- **Completed:** 2026-05-18T11:03:26Z
- **Tasks:** 3
- **Files modified:** 4 (all created)

## Accomplishments
- `src/spike/feasibility.ahk` (261 lines): probes all 3 DPI APIs in fallback order via `GetProcAddress`, proves the coordinate round-trip under `SetProcessDPIAware`, reports OS build via shim-resistant `RtlGetVersion` (+ registry + `A_OSVersion` cross-check), runs a 5-point (4 corners + center, 2px inset) `<=1px` `GetCursorPos`/`MouseMove` round-trip, reports virtual-desktop metrics, and shows a single PASS/FAIL MsgBox proving SC-1 + SC-2 together. No static DPI manifest directive; no FindText/cJson include.
- `build.bat`: single-command, env-var-parameterized (`AHK_HOME`, documented default + portable-zip override) Ahk2Exe invocation pinning the **AutoHotkey64 v2** base, `/compress 0`, emits `WinMouse-spike.exe`.
- `.gitignore`: `WinMouse-spike.exe` + `*.exe` + `*.bin` so the operator-built binary is never committed.
- `scripts/check-spike.sh`: executable 10-assertion Wave-0 static gate with an explicit "static green != on-target proof" banner. Plan-01 source/build checks 1–7 PASS; Plan-02 doc/PROJECT.md checks 8–10 are intentionally RED until Plan 02 (the designed Wave1→Wave2 ordering).

## Task Commits

Each task was committed atomically (normal commits, hooks on):

1. **Task 1: Write the feasibility spike AHK v2 source** - `a53618b` (feat)
2. **Task 2: Write the reproducible one-command build script** - `f8bae3d` (feat)
3. **Task 3: Write the Wave-0 static contract-check script** - `2323a12` (feat, includes Rule 1 auto-fix)

**Plan metadata:** see final `docs(00-01)` commit.

## Files Created/Modified
- `src/spike/feasibility.ahk` - DPI probe-and-fallback + GetCursorPos round-trip self-test + RtlGetVersion build report + result MsgBox
- `build.bat` - Ahk2Exe one-liner, env-var AHK path, AutoHotkey64 base, /compress 0, emits WinMouse-spike.exe
- `.gitignore` - excludes the operator-built binary (`WinMouse-spike.exe`, `*.exe`, `*.bin`)
- `scripts/check-spike.sh` - Linux static contract gate over source + build + (future) docs/PROJECT.md

## Decisions Made
- DPI awareness declared by runtime `DllCall` at the top of the script, never by a static Ahk2Exe manifest directive (a manifest would defeat the probe-and-fallback). [CONTEXT.md-locked]
- Round-trip proven under `SetProcessDPIAware` only; the 1703-only `SetProcessDpiAwarenessContext` and shcore `SetProcessDpiAwareness` are probe-only and reported. [CONTEXT.md-locked]
- `check-spike.sh` anchors the DPI fallback-order assertion to the executable `HasExport(...)` probe lines (the load-bearing contract) rather than free prose, so a comment legitimately mentioning `SetProcessDPIAware` before the numbered list cannot false-fail check 2.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] DPI fallback-order check false-FAILED on correct source**
- **Found during:** Task 3 (Write the Wave-0 static contract-check script)
- **Issue:** The first draft of check 2 used `grep -F` first-textual-match anywhere in the file. The spike source's comment block (line 38) mentions `SetProcessDPIAware` in prose *before* the numbered fallback list mentions `SetProcessDpiAwarenessContext` (line 45), so the textual first-match ordering flipped and the check FAILED against fully correct source.
- **Fix:** Re-anchored check 2 to the executable `HasExport("...dll", "API")` probe lines (the real, load-bearing fallback sequence — Context line 73 < Awareness line 77 < DPIAware line 81), while still asserting all three API names appear at least once in the source. Matches the plan's `key_links` intent (grep assertions for the DPI fallback order) and the acceptance wording ("first match of each" in the executable sense).
- **Files modified:** scripts/check-spike.sh
- **Verification:** `bash scripts/check-spike.sh` now reports check 2 PASS ("Context(73) < Awareness(77) < DPIAware(81)"); checks 1–7 all PASS; checks 8–10 remain intentionally RED (Plan-02 docs/PROJECT.md not yet delivered — designed Wave1→Wave2 ordering).
- **Committed in:** `2323a12` (Task 3 commit)

---

**Total deviations:** 1 auto-fixed (1 bug)
**Impact on plan:** The fix corrects a checker defect internal to Task 3's own deliverable; it makes the static gate correctly green-light valid Plan-01 source instead of false-failing it. No scope creep, no change to the spike source or build contract.

## Issues Encountered
None beyond the auto-fixed checker defect above. The spike `.exe` cannot be built or run on the Linux dev box (no AHK, no Wine) — this is the intended honest model: deliverables are committable source + scripts only; build and on-target launch/coordinate verification are operator tasks (Plan 02 protocol). No fabricated build/run output was produced.

## User Setup Required
None - no external service configuration. The exe build (Windows build box) and the on-target run (locked-down Win10 1607 LTSB) are operator tasks delivered/driven by Plan 02's protocol.

## Next Phase Readiness
- Plan 01 artifacts complete and committed; `scripts/check-spike.sh` greens every Plan-01 source/build contract.
- **Plan 02 (Wave 2) is what flips checks 8/9/10 green:** it must create `docs/PHASE0-TEST-PROTOCOL.md` and `docs/PHASE0-FINDINGS.md` (with the verbatim UIPI message string) and extend `.planning/PROJECT.md` with a Go/No-Go Key Decisions row + UIPI Constraints/Out-of-Scope reference.
- **Phase 0 gate remains `human_needed`:** SC-1 (unsigned exe launches as standard user on build 14393 under AppLocker/SmartScreen/AV) and SC-2 (DPI path + <=1px round-trip on the real display) are operator-verified via Plan 02's protocol and are explicitly NOT claimed verified here.
- Blocker still open (carried, not resolved this plan): DPI-API path and AHK-exe AV/AppLocker acceptability on the exact corporate image are confirmed only by the returned operator results template.

## Self-Check: PASSED

- Files verified present: src/spike/feasibility.ahk, build.bat, .gitignore, scripts/check-spike.sh, .planning/phases/00-feasibility-spike/00-01-SUMMARY.md
- Commits verified present: a53618b (Task 1), f8bae3d (Task 2), 2323a12 (Task 3)

---
*Phase: 00-feasibility-spike*
*Completed: 2026-05-18*
