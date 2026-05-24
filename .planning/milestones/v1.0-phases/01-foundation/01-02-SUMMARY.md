---
phase: 01-foundation
plan: 02
subsystem: foundation
tags: [autohotkey-v2, dpi-awareness, config-store, cjson, ahk2exe, portable-build, static-gate]

# Dependency graph
requires:
  - phase: 01-foundation
    plan: 01
    provides: "lib/cJson.ahk (cJson v2 2.1.0 Dist single file, JSON.Load/JSON.Dump), scripts/check-foundation.sh (Wave-aware static gate, checks 4-11 EXPECTED-RED until source lands), docs/PHASE1-TEST-PROTOCOL.md (operator HARD GATE protocol)"
  - phase: 00-feasibility-spike
    plan: 01
    provides: "src/spike/feasibility.ahk ApplyBestDpiAwareness()/HasExport() proven DPI probe-and-fallback block (lines 53-111, lifted verbatim); build.bat AHK_HOME+AutoHotkey64 conventions"
provides:
  - "src/WinMouse.ahk — Foundation bootstrap: verbatim Phase 0 DPI-first block as the first executable code, A_ScriptDir-anchored CfgPath, in-memory { version:1, bindings:[] } envelope, lazy LoadConfig, corrupt/unreadable-preserve BackupCorrupt (A_NowUTC backup + modal MsgBox), defined-but-uncalled throwing SaveConfig stub, and the 'later phases hook in' marker"
  - "build.bat — single reproducible command emitting one self-contained WinMouse.exe from src/WinMouse.ahk on the pinned AutoHotkey64 v2 base, all Phase 0 guards/conventions kept"
  - "scripts/check-spike.sh check #7 retargeted to the durable Phase 0 contract (spike source intact + build.bat toolchain conventions) so the single-build evolution does not regress the Phase 0 gate"
affects: [foundation Wave 3 (01-03 fills the SaveConfig atomic-write/read-only-loud-fail body against this defined surface), every later phase that #Includes cJson / reads-writes the sidecar config / extends below the marker]

# Tech tracking
tech-stack:
  added: []
  patterns:
    - "DPI-first bootstrap: the verbatim Phase 0 ApplyBestDpiAwareness() call site is the first runtime statement; #Include + Ahk2Exe directives (non-executable) sit above it without violating the invariant"
    - "Exe-dir config anchoring: CfgPath := A_ScriptDir \"\\winmouse.config.json\" (compiled-mode A_ScriptDir = the exe's own dir, never the launcher cwd) — closes the working-dir hijack and satisfies portable launch"
    - "Lazy load + corrupt-preserve: FileExist gate -> try{FileRead+JSON.Load}catch -> BackupCorrupt (MoveFileExW move, flags 0 = no REPLACE) + modal MsgBox + empty defaults; no write merely by launching"
    - "Interface-first stub: SaveConfig defined as a throwing stub so the contract surface exists and the startup region demonstrably never calls save (lazy-write invariant), filled by the next wave with no caller change"
    - "Static gate retarget on plan-mandated evolution: when a CONTEXT.md-locked single-artifact evolution removes a substring an older gate anchored to, retarget the gate to the still-true durable contract rather than fork the artifact"

key-files:
  created:
    - "src/WinMouse.ahk"
  modified:
    - "build.bat"
    - "scripts/check-spike.sh"

key-decisions:
  - "Lifted the Phase 0 DPI block (feasibility.ahk lines 53-111) byte-for-byte: global DpiPathUsed, HasExport(), ApplyBestDpiAwareness(), and the call site — call site is the first executable statement, precedes #Include/CfgPath/any coordinate API (gate check #5)"
  - "Comment wording is gate-safe: explanatory comments must not contain the literal tokens the static gate asserts-absent (A_WorkingDir/A_InitialWorkingDir) or first-matches on (A_Screen/CoordMode/MouseMove/Gui) above the DPI call site — two comments were reworded after they tripped checks #5/#6"
  - "check-spike.sh #7 retargeted (Rule 3): CONTEXT.md/01-RESEARCH.md Open Question #2 mandate evolving the SINGLE build.bat to WinMouse.exe, which necessarily drops the Phase 0 in/out substrings #7 asserted; per 01-RESEARCH.md the spike gate is independent of build.bat's shape, so #7 now anchors to the durable Phase 0 truth (spike SOURCE intact + AHK_HOME/AutoHotkey64 conventions). check-spike.sh stays exit 0 (10/10); Phase 0 source/protocol/findings untouched"
  - "Gate checks 8-9 (MoveFileExW/no-FileMove, temp-in-A_ScriptDir) are structurally PASS already because BackupCorrupt + the SaveConfig stub doc reference MoveFileExW/A_ScriptDir and the file contains no FileMove/%TEMP%; the gate asserts a structural contract, not that save is implemented — SaveConfig still correctly throws and is uncalled (lazy-write intact). The atomic-write BEHAVIOR is Plan 01-03 + operator-verified"

# Metrics
duration: 5min
completed: 2026-05-19
---

# Phase 1 Plan 02: Foundation Bootstrap + Portable Build Summary

**`src/WinMouse.ahk` stands up the proven-pattern substrate every later phase extends — the verbatim Phase 0 DPI probe-and-fallback as the first executable code, an `A_ScriptDir`-anchored config path, and a lazy `LoadConfig` that preserves (never overwrites) a corrupt/unreadable config via an `A_NowUTC`-named backup + modal MsgBox — and `build.bat` now emits one self-contained `WinMouse.exe` from it on the pinned AutoHotkey64 v2 base.**

## Performance

- **Duration:** ~5 min
- **Tasks:** 2
- **Files:** 1 created (`src/WinMouse.ahk`, 227 lines), 2 modified (`build.bat`, `scripts/check-spike.sh`)

## Accomplishments

- **`src/WinMouse.ahk` (227 lines)** built in the load-bearing startup order: `#Requires`/`#SingleInstance` → Ahk2Exe version-metadata directives (no DPI/manifest directive) → the **verbatim Phase 0 DPI block** (`global DpiPathUsed`, `HasExport()`, `ApplyBestDpiAwareness()`, and the `DpiApis := ApplyBestDpiAwareness()` call site) as the **first executable code** → `#Include %A_ScriptDir%\..\lib\cJson.ahk` → `CfgPath := A_ScriptDir "\winmouse.config.json"` → `global Cfg := { version: 1, bindings: [] }` + `LoadConfig(CfgPath)` → the `; ─── later phases hook in below this line ───` marker → `LoadConfig`/`BackupCorrupt`/`SaveConfig`-stub definitions.
- **Lazy, crash-safe load path:** `LoadConfig` returns on empty in-memory defaults with **no write** when the file is absent; routes a parse failure *or* an unreadable `FileRead` OSError through the **same** `try/catch` to `BackupCorrupt`, which **moves** (not copy+delete, not overwrite) the bad file to `winmouse.config.corrupt-<A_NowUTC>.json` via `MoveFileExW` flags `0` (no REPLACE — a pre-existing backup is never clobbered), surfaces a modal `MsgBox`, then runs on empty defaults. A parseable file missing the `{version, bindings}` envelope is also preserved (no migration logic this phase).
- **`SaveConfig` is a defined-but-uncalled throwing stub** — the contract surface exists for Plan 01-03 to fill the atomic write + read-only loud-fail body with zero caller change; the gate's structural lazy-write check confirms no `SaveConfig(`/`FileOpen(…"w"` between the `LoadConfig(CfgPath)` call and the marker.
- **`build.bat` evolved** to the single reproducible Foundation build: `/in "src\WinMouse.ahk" /out "WinMouse.exe" /base "%BASE%" /compress 0`, every Phase 0 convention kept (AHK_HOME env + documented default, pinned AutoHotkey64 v2 base, delete-prior-artifact guard, `if errorlevel 1`, `if not exist "WinMouse.exe"` v1-layout guard, `:failed`), header/echo reworded to WinMouse Foundation / PKG-02 / PKG-03 and pointed at `docs\PHASE1-TEST-PROTOCOL.md`.
- **Both static gates green:** `bash scripts/check-foundation.sh` → exit **0** (all 11 PASS); `bash scripts/check-spike.sh` → exit **0** (all 10 PASS, Phase 0 contract not regressed). Plan `<verify>` automated commands and every `acceptance_criteria` grep pass for both tasks.

## Task Commits

1. **Task 1: src/WinMouse.ahk — DPI-first bootstrap + lazy LoadConfig + corrupt-preserve** — `f52a5c4` (feat)
2. **Task 2: Evolve build.bat to emit WinMouse.exe (+ Rule 3 check-spike.sh #7 retarget)** — `0c6e719` (feat)

## Files Created/Modified

- `src/WinMouse.ahk` (created, 227 lines) — Foundation main module: verbatim Phase 0 DPI-first block, `A_ScriptDir`-anchored `CfgPath`, in-memory envelope, lazy `LoadConfig`, `BackupCorrupt` (A_NowUTC + MoveFileExW move + MsgBox), throwing `SaveConfig` stub, marker.
- `build.bat` (modified) — single reproducible build retargeted to emit `WinMouse.exe` from `src\WinMouse.ahk`; all Phase 0 guards/conventions retained.
- `scripts/check-spike.sh` (modified) — check #7 retargeted off the now-evolved `build.bat` to the durable Phase 0 contract; Phase 0 gate stays exit 0 (see Deviations).

## Decisions Made

- **Verbatim DPI lift, no re-derivation:** lines 53-111 of `feasibility.ahk` copied byte-for-byte; the static gate anchors the fallback order (`Context < Awareness < DPIAware`) and the call-site-before-config invariant to these executable lines.
- **Gate-safe comment wording:** the static gate first-matches on `A_Screen|CoordMode|MouseMove| Gui\(` and asserts-absent `A_WorkingDir|A_InitialWorkingDir`. Two explanatory comments originally contained those literal tokens and tripped checks #5/#6; reworded to describe the rules without the literal tokens (auto-fixed; documented as deviations).
- **Checks 8-9 structurally green now:** `BackupCorrupt` and the `SaveConfig` stub's documentation already reference `MoveFileExW`/`0x1`/`A_ScriptDir`, and the file contains no `FileMove`/`%TEMP%`, so the gate's *structural* atomic-write contract passes this wave even though the atomic-write *behavior* is Plan 01-03. The stub still correctly throws and is never called — the lazy-write invariant holds. This is consistent with the gate asserting a structural contract, not implementation; behavioral SC-5 remains operator-verified.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 3 - Blocking] Reworded two `src/WinMouse.ahk` comments that tripped static gate checks #5/#6**
- **Found during:** Task 1 verification.
- **Issue:** An explanatory comment contained the literal tokens `A_Screen*/CoordMode/MouseMove/Gui` (line ~61) and another contained `A_WorkingDir`/`A_InitialWorkingDir` (lines ~142-143). `check-foundation.sh` check #5 first-matches the coord-token regex over the whole file (the comment matched *before* the DPI call site → false `coord_ln < dpi_ln`), and check #6 asserts `A_WorkingDir|A_InitialWorkingDir` is *absent* (the comment made it present). Both are gate failures caused purely by comment prose, not logic.
- **Fix:** Reworded both comments to describe the prohibitions ("screen/coordinate/window call"; "the working-dir / initial-working-dir / relative-path forms are NOT used here") without the literal asserted tokens. No code/behavior change.
- **Files modified:** `src/WinMouse.ahk`.
- **Commit:** `f52a5c4`.

**2. [Rule 3 - Blocking] Retargeted `scripts/check-spike.sh` check #7 after the plan-mandated single-`build.bat` evolution**
- **Found during:** Task 2 verification (`check-spike.sh` exit 1).
- **Issue:** CONTEXT.md and 01-RESEARCH.md (and this plan) mandate evolving the **single** `build.bat` to emit `WinMouse.exe` (one reproducible command, no separate release script). That necessarily removes the Phase 0 substrings `feasibility.ahk` / `WinMouse-spike.exe` that `check-spike.sh` #7 hard-asserted, regressing the Phase 0 gate (exit 1) — but the success criteria require `check-spike.sh` to stay exit 0. These two locked constraints conflict on the *same file*.
- **Fix:** 01-RESEARCH.md Open Question #2 pre-authorizes the resolution: the spike's behavioral truth is its **source + operator protocol** (gated by checks 1-6, 8-10), and "the spike's gate is independent of build.bat's shape." Check #7 was retargeted to assert the durable, still-true Phase 0 contract — the spike **source** is intact AND `build.bat` keeps the Phase 0 toolchain conventions (`AHK_HOME` env + pinned `AutoHotkey64` v2 base) so the spike stays rebuildable from git history — instead of the evolved-away in/out substrings. Not architectural (no new structure; restoring an existing gate's correctness after a pre-authorized, CONTEXT.md-locked evolution).
- **Impact:** `check-spike.sh` restored to exit 0 (10/10); Phase 0 spike source, operator protocol, and findings are byte-unchanged; Phase 0 behavioral verification remains `human_needed` exactly as before.
- **Files modified:** `scripts/check-spike.sh`.
- **Commit:** `0c6e719`.

## Known Stubs

| Stub | File | Location | Reason / Resolving Plan |
|------|------|----------|--------------------------|
| `SaveConfig(path)` throws `Error("SaveConfig not implemented until Plan 01-03")` | `src/WinMouse.ahk` | `SaveConfig` function (below the marker) | **Intentional, plan-mandated interface-first stub.** This plan delivers only the bootstrap + *load* half of the config store; the atomic write (temp-in-same-dir + `MoveFileExW` `MOVEFILE_REPLACE_EXISTING`) and read-only loud-fail MsgBox are **Plan 01-03** (same file, next wave). The stub is *defined-but-uncalled* by design so the contract surface exists and the startup region demonstrably never calls save (the lazy-write invariant the static gate enforces). It does NOT block this plan's goal (SC-1/SC-2/SC-3 + the load side of SC-4). Resolved by: **01-03-PLAN.md**. |

No unintended stubs. No hardcoded UI-bound empty data, no placeholder text in shipped logic.

## Verification

- `bash scripts/check-foundation.sh` → exit **0**, all 11 checks PASS (checks 4-7,10 = Task 1; check 11 = Task 2; checks 8-9 structurally PASS via BackupCorrupt/stub doc — behavioral atomic-write is Plan 01-03 + operator-verified).
- `bash scripts/check-spike.sh` → exit **0**, all 10 checks PASS (Phase 0 contract not regressed after #7 retarget).
- Plan Task 1 `<verify>` automated → `OK`; all Task 1 `acceptance_criteria` greps pass (first line `#Requires AutoHotkey v2.0`; DPI call-site line 122 < config 147 and no coord token; fallback order Context 84 < Awareness 88 < DPIAware 92; `#Include … cJson.ahk`; `A_ScriptDir … winmouse.config.json`; no `A_WorkingDir`/`A_InitialWorkingDir`; `winmouse.config.corrupt-` + `A_NowUTC`, no standalone `A_Now`; `JSON.Load` + `catch`; no `Ahk2Exe-…dpiAware`; marker present; no save/write in the startup region).
- Plan Task 2 `<verify>` automated → `OK`; all Task 2 `acceptance_criteria` greps pass (`AHK_HOME`, `AutoHotkey64`, `src\WinMouse.ahk`, `/out "WinMouse.exe"`, `/compress 0`, `if errorlevel 1`, `if not exist "WinMouse.exe"`, `PHASE1-TEST-PROTOCOL.md`, no `feasibility.ahk`).
- **STATIC GREEN IS NOT THE PHASE GATE (Phase 0 precedent carried verbatim):** SC-1 (single-exe build), SC-3 (exe-dir config path on USB/shortcut/Run-dialog), SC-4 (missing → clean empty start / corrupt → preserve+MsgBox), and A1 (cJson native indent) remain **operator-verified `human_needed`** via `docs/PHASE1-TEST-PROTOCOL.md`. The exe cannot be built or run on this Linux box (no AHK, no Wine) by design.

## Next Phase Readiness

- Plan **01-03** (Wave 3, same file) is unblocked: it fills the defined-but-uncalled `SaveConfig` stub with the atomic write (temp-in-`A_ScriptDir` + `MoveFileExW(…, 0x1)` `MOVEFILE_REPLACE_EXISTING`) and the read-only loud-fail `MsgBox`, against the contract this plan established — no caller change required. The `; ─── later phases hook in below this line ───` marker is the extension point for all later phases (hook/trigger, injector, sequence, image-click, tray/UI).
- Both static gates are green and will continue to gate every later commit; behavioral SC-1/SC-3/SC-4/SC-5 stay `human_needed` until the operator returns the Phase 1 RESULTS TEMPLATE.

## Self-Check: PASSED

- Files: `src/WinMouse.ahk` (FOUND), `build.bat` (FOUND, modified), `scripts/check-spike.sh` (FOUND, modified), `.planning/phases/01-foundation/01-02-SUMMARY.md` (FOUND) — all present.
- Commits: `f52a5c4` (FOUND), `0c6e719` (FOUND) — both in `git log`.
- `bash scripts/check-foundation.sh` exit 0 (11/11 PASS); `bash scripts/check-spike.sh` exit 0 (10/10 PASS — no Phase 0 regression).

---
*Phase: 01-foundation*
*Completed: 2026-05-19*
