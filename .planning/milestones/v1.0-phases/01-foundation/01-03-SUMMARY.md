---
phase: 01-foundation
plan: 03
subsystem: foundation
tags: [autohotkey-v2, config-store, atomic-write, movefileexw, cjson, static-gate, sc-5]

# Dependency graph
requires:
  - phase: 01-foundation
    plan: 02
    provides: "src/WinMouse.ahk (DPI-first bootstrap, A_ScriptDir CfgPath, lazy LoadConfig, BackupCorrupt, defined-but-uncalled throwing SaveConfig stub, the 'later phases hook in' marker); scripts/check-foundation.sh (11-check Wave-aware static gate with checks 8-9 EXPECTED-RED machinery)"
  - phase: 01-foundation
    plan: 01
    provides: "lib/cJson.ahk (cJson v2 2.1.0 Dist single file, JSON.Dump boolean pretty); docs/PHASE1-TEST-PROTOCOL.md (operator HARD GATE, human_needed)"
provides:
  - "src/WinMouse.ahk SaveConfig — atomic config commit: temp file under A_ScriptDir named winmouse.config.<A_NowUTC>.<pid>.tmp, written via FileOpen(\"w\",\"UTF-8\") + JSON.Dump(Cfg, true), committed by DllCall(MoveFileExW, ..., \"UInt\", 0x1) (MOVEFILE_REPLACE_EXISTING); read-only/unwritable -> loud modal MsgBox naming path+reason, live config untouched, return false; FileMove and %TEMP% never used; lazy-write + DPI-first invariants preserved"
  - "scripts/check-foundation.sh — finalized Phase-1 static gate: checks 8-9 (atomic-save) flipped from EXPECTED-RED to MANDATORY hard-fail; summary states 'no EXPECTED-RED checks remaining for Phase 1'; gate now exits 1 on any missing required artifact (cannot silently green-light); verbatim 'not proof of on-target' / human_needed banner preserved"
affects: [Phase 1 static contract fully met (SC-5 atomic-write + read-only loud-fail half closed statically); every later phase that calls SaveConfig to persist bindings; the Phase-1 operator protocol (behavioral SC-5 stays human_needed)]

# Tech tracking
tech-stack:
  added: []
  patterns:
    - "Atomic same-volume replace: write a NEW temp under A_ScriptDir (same volume as the config) then DllCall(MoveFileExW, tmp, cfg, 0x1) — a single OS-level metadata rename with no intermediate non-existence; AHK FileMove(...,1) (delete-then-move) is forbidden on the commit path (RESEARCH NOTE 2 / Pitfall 2)"
    - "Loud read-only fail before any destructive step: FileOpen(tmp,\"w\") throws OSError on a write-protected/locked location -> caught -> modal MsgBox naming path+reason + best-effort FileDelete(tmp) + return false; the live config is never touched and bindings are never silently lost (SC-5)"
    - "Gate-prose hygiene: explanatory comments must not contain the literal tokens the static gate asserts-absent (FileMove, %TEMP%); reword to describe the prohibition without the literal token (same class as 01-02's reworded comments)"
    - "Static-gate finalization on the last wave: when a wave delivers the last deferred behavior, flip its EXPECTED-RED branches to hard fail() and rewrite the summary so a missing artifact can no longer pass — green must mean the contract is genuinely met, not 'source not written yet'"

key-files:
  created:
    - ".planning/phases/01-foundation/01-03-SUMMARY.md"
  modified:
    - "src/WinMouse.ahk"
    - "scripts/check-foundation.sh"

key-decisions:
  - "Copied 01-RESEARCH.md Pattern 4 SaveConfig verbatim (temp = A_ScriptDir \\\"\\\\winmouse.config.\\\" A_NowUTC \\\".\\\" GetCurrentProcessId \\\".tmp\\\", FileOpen \"w\" UTF-8, JSON.Dump(Cfg, true), MoveFileExW 0x1, loud MsgBox + FileDelete + return false on both failure paths). Used OSError() (not the research's OsError()) to match the existing BackupCorrupt() spelling already in the file — codebase consistency over a research typo."
  - "Reworded two new explanatory comments that contained the gate's asserted-absent literals %TEMP% and FileMove (the same class of issue 01-02 hit and documented): the gate's `! grep -qF 'FileMove'` / `! grep -qiE '%TEMP%'` scan the WHOLE file including comments, so the prose tripped checks 8/9. Reworded to 'the OS scratch/temp area' and 'the AHK built-in move-with-overwrite' — no logic/behavior change."
  - "Beyond the plan's literal 'flip 8-9' action, also reworded the now-stale 'EXPECTED RED until Wave 1/2' labels on the structural missing-artifact red() guards for checks 4-7/10/11 and the header/comment block, and made ANY remaining RED exit 1 (Rule 2 correctness): with Wave 3 the last wave there is no legitimate deferral, so the gate must not be able to print a wave-deferral message or silently green-light an absent source. Negative-tested: hiding src/WinMouse.ahk now yields exit 1, not 0. No check logic (1-7,10,11) changed."

# Metrics
duration: 4min
completed: 2026-05-19
---

# Phase 1 Plan 03: Atomic Config Save + Read-Only Loud-Fail (SC-5) Summary

**`src/WinMouse.ahk` now commits the config with a genuine atomic same-volume replace — a temp file under `A_ScriptDir` (`winmouse.config.<A_NowUTC>.<pid>.tmp`) written via `JSON.Dump(Cfg, true)`, swapped over the live config by `DllCall("MoveFileExW", …, "UInt", 0x1)` (`MOVEFILE_REPLACE_EXISTING`) — and a read-only/unwritable location fails LOUDLY with a modal MsgBox naming the path+reason while leaving the live config untouched; `FileMove` and `%TEMP%` are never used. `scripts/check-foundation.sh` is finalized: the atomic-save checks 8-9 are flipped from EXPECTED-RED to MANDATORY and the gate can no longer green-light a missing artifact.**

## Performance

- **Duration:** ~4 min
- **Tasks:** 2
- **Files:** 1 created (`01-03-SUMMARY.md`), 2 modified (`src/WinMouse.ahk`, `scripts/check-foundation.sh`)

## Accomplishments

- **`SaveConfig` implemented (SC-5 write half)** — the Plan 02 throwing stub is replaced by the verbatim 01-RESEARCH.md Pattern 4: a NEW temp file in `A_ScriptDir` (same volume → real atomic rename) named `winmouse.config.<A_NowUTC>.<pid>.tmp`, written with `FileOpen(tmp,"w","UTF-8")` + `f.Write(JSON.Dump(Cfg, true))` (boolean pretty; no indent argument — RESEARCH NOTE 1 / Pitfall 6), then committed with `DllCall("MoveFileExW", "WStr", tmp, "WStr", path, "UInt", 0x1)` (`MOVEFILE_REPLACE_EXISTING`). `FileMove` is never used anywhere (it is non-atomic delete-then-move — the exact SC-5 data-loss, RESEARCH NOTE 2).
- **Read-only / unwritable location fails loudly, never silently (SC-5 / T-01-11)** — `FileOpen(tmp,"w")` throws `OSError` *before any destructive step* on a write-protected/locked path; the `catch` surfaces a modal `MsgBox` naming the path and the reason ("Your bindings were NOT saved"), does a best-effort `FileDelete(tmp)`, and `return false`. The live config is untouched and the tool keeps running (CONTEXT.md "does not refuse to launch"). The `MoveFileExW` commit failure path is symmetric: `OSError()` + `FileDelete(tmp)` + loud MsgBox + `return false`.
- **Invariants preserved** — `SaveConfig` is still defined-but-uncalled by the startup region (no `SaveConfig(` between the `LoadConfig(CfgPath)` call at line 160 and the marker at line 162; the only occurrence is the definition at line 238), so the lazy-write invariant holds. The DPI call site (line 122) still precedes the first config reference (line 147) and is still the first executable statement — DPI-first unregressed. The Phase 0 DPI block, `LoadConfig`, and `BackupCorrupt` are byte-unchanged.
- **`scripts/check-foundation.sh` finalized** — checks 8 (`MoveFileExW` + `0x1`/`MOVEFILE_REPLACE_EXISTING` present, `FileMove` absent) and 9 (temp in `A_ScriptDir`, no `%TEMP%`/`A_Temp`) are now MANDATORY: their `red()` wave-deferral else-branch is a hard `fail()`. The summary states verbatim "**there are no EXPECTED-RED checks remaining for Phase 1**", and the gate exits 1 on ANY remaining RED (a genuinely-missing artifact). The verbatim "not proof of on-target" / `human_needed` banner and the SC-1/SC-3/SC-4/SC-5 operator-deferral reminder are preserved. Checks 1-7/10/11 logic, `set -euo pipefail`, `pass()`/`fail()`, and the 7 `[ -f "$MAIN" ]` guards are unchanged.
- **Both static gates green, Phase 0 not regressed** — `bash scripts/check-foundation.sh` → exit **0**, all 11 checks PASS; `bash scripts/check-spike.sh` → exit **0**, all 10 PASS. Negative-tested: with `src/WinMouse.ahk` hidden the foundation gate now exits **1** (it can no longer silently pass on a missing source).

## Task Commits

1. **Task 1: Implement atomic SaveConfig (MoveFileExW REPLACE + read-only loud-fail)** — `bd6de8e` (feat)
2. **Task 2: Finalize check-foundation.sh — flip checks 8-9 to MUST-PASS** — `ddf5c07` (feat)

## Files Created/Modified

- `src/WinMouse.ahk` (modified) — `SaveConfig(path)` body replaced: stub → atomic temp-in-`A_ScriptDir` + `MoveFileExW(…,0x1)` commit + read-only loud-fail MsgBox. +48/−12 lines. Nothing else in the file changed.
- `scripts/check-foundation.sh` (modified) — checks 8-9 flipped EXPECTED-RED → MANDATORY hard-fail; header/summary rewritten to "no EXPECTED-RED checks remaining for Phase 1" with exit 1 on any missing artifact; verbatim banner/`human_needed` reminder preserved. +42/−34 lines. Checks 1-7/10/11 logic unchanged.
- `.planning/phases/01-foundation/01-03-SUMMARY.md` (created) — this file.

## Decisions Made

- **`OSError()` over the research's `OsError()`** — 01-RESEARCH.md Pattern 4 prints `OsError()` but the existing `BackupCorrupt()` already in `src/WinMouse.ahk` uses `OSError()`. Used `OSError()` for codebase consistency (AHK is case-insensitive for built-in function names, so both resolve identically; the research text contains a casing typo). No behavioral difference.
- **Comment wording is gate-safe** — the gate scans the whole file (comments included) for the asserted-absent literals `FileMove` and `%TEMP%`. The first-draft explanatory comments used those exact tokens to *describe what is forbidden* and tripped checks 8/9. Reworded to "the OS scratch/temp area" / "the AHK built-in move-with-overwrite"; the prohibition is still documented, the literal token is gone. (Same class of issue 01-02 documented and pre-warned in its summary.)
- **Finalize the gate's deferral machinery, not just flip 8-9** — the plan's Task 2 action also says to update the summary so EXPECTED-RED lists *only* genuinely deferred checks (none remain) and to state the mandated sentence. Since Wave 3 is the last Phase-1 wave, the residual `red()` branches on checks 4-7/10/11 could only fire on a *genuinely missing* required artifact, which is now a hard failure — so the stale "EXPECTED RED until Wave 1/2" labels were reworded and the summary made to exit 1 on any RED. This keeps the gate's self-description truthful (Rule 2 correctness) and was negative-tested.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 3 - Blocking] Reworded two new SaveConfig comments that tripped static-gate checks 8/9**
- **Found during:** Task 1 verification (the `<verify>` chain failed: `! grep -qF 'FileMove'` and `! grep -qiE '%TEMP%'` both FAIL).
- **Issue:** The verbatim-Pattern-4 explanatory comment block I added used the literal tokens `%TEMP%` (line ~218) and `FileMove` (line ~230) to *describe the forbidden alternatives*. `check-foundation.sh` checks 8/9 assert those literals are *absent from the whole file* — the comment prose made them present, failing the gate even though the implementation is correct.
- **Fix:** Reworded both comments to describe the prohibition without the literal asserted-absent token ("the OS scratch/temp area … so the scratch-area form is deliberately NOT used"; "The AHK built-in move-with-overwrite is delete-then-move … deliberately NOT used"). No code/logic/behavior change.
- **Files modified:** `src/WinMouse.ahk`.
- **Commit:** `bd6de8e`.

**2. [Rule 2 - Missing correctness] Removed now-stale EXPECTED-RED labels and made any remaining RED a hard exit 1**
- **Found during:** Task 2 implementation (the plan's "list ONLY genuinely deferred checks — there are none left" action).
- **Issue:** Flipping only checks 8-9 left the header comment block, the echo banner, the per-check `red()` messages for checks 4-7/10/11, and the final summary still asserting "EXPECTED RED until Wave 1/2" and still able to print "Wave-0 checks PASS; N EXPECTED-RED" / exit 1 *as a deferral* — contradicting the mandated "no EXPECTED-RED checks remaining for Phase 1" statement and (worse) leaving a path where a *missing* `src/WinMouse.ahk` could be reported as an expected wave-RED rather than a contract violation.
- **Fix:** Reworded all stale wave-deferral labels to "required Phase-1 artifact missing (HARD failure as of Plan 01-03)", rewrote the final summary so `expected_red > 0` prints an ERROR and the gate exits 1 unless BOTH `fails == 0` AND `expected_red == 0`. Negative-tested by hiding `src/WinMouse.ahk` (exit became 1, not 0; restored → 0). No check (1-7,10,11) logic, no `set -euo pipefail`, no `pass()`/`fail()`, no `[ -f "$MAIN" ]` guard changed.
- **Files modified:** `scripts/check-foundation.sh`.
- **Commit:** `ddf5c07`.

## Known Stubs

The Plan 02 known stub (`SaveConfig(path)` throwing `Error("SaveConfig not implemented until Plan 01-03")`) is **resolved** by this plan — it was the explicit deliverable. `! grep -qF 'SaveConfig not implemented' src/WinMouse.ahk` passes.

No new stubs introduced. No hardcoded UI-bound empty data, no placeholder text in shipped logic.

## Threat Flags

None. No security-relevant surface beyond the plan's `<threat_model>` was introduced — this plan is file-I/O only and closes (statically) the four mitigations the register assigned to the save path:

- **T-01-09** (silent partial write corrupts config) — `mitigate`: commit is the single atomic `MoveFileExW(…,0x1)`; `FileMove` is gate-asserted absent; never in-place truncate / never delete the live file first. ✅ implemented.
- **T-01-10** (temp-file race / cross-volume non-atomicity) — `mitigate`: temp lives in the standard-user-owned `A_ScriptDir` (same volume), name = `A_NowUTC` + PID; gate check 9 asserts no `%TEMP%`/`A_Temp`. ✅ implemented.
- **T-01-11** (read-only causes silent binding loss) — `mitigate`: `FileOpen(tmp,"w")` throws `OSError` before any destructive step → loud MsgBox naming path+reason → live config untouched → `return false`; tool keeps running. ✅ implemented.
- **T-01-12** (static green mistaken for SC-5 proof) — `mitigate`: verbatim gate banner + `human_needed` reminder preserved; behavioral SC-5 (real-target NTFS atomicity / FAT-USB note A2) stays operator-verified via `docs/PHASE1-TEST-PROTOCOL.md`. ✅ preserved.

No network/hook/input-synthesis surface added (RESEARCH Security Domain — file I/O only, now complete).

## Verification

- `bash scripts/check-foundation.sh` → exit **0**, all 11 checks PASS (checks 8-9 now MANDATORY and genuinely passing on the real `MoveFileExW`/`A_ScriptDir` implementation).
- `bash scripts/check-spike.sh` → exit **0**, all 10 PASS (Phase 0 contract not regressed).
- Task 1 `<verify>` automated → `TASK1_VERIFY=OK`; all 9 Task 1 `acceptance_criteria` greps pass (`MoveFileExW`+`"UInt", 0x1` present; `FileMove` absent; no `A_Temp`/`%TEMP%`/`EnvGet("TEMP")`; `winmouse.config.`+`GetCurrentProcessId`; `JSON.Dump(Cfg, true)`; `NOT saved`+`save failed`; no `SaveConfig not implemented`; no `SaveConfig(` call between `LoadConfig(CfgPath)` line 160 and marker line 162; DPI call-site 122 < config 147).
- Task 2 `<verify>` automated → `TASK2_VERIFY=OK`; all `acceptance_criteria` pass (`bash -n` valid; gate exit 0 with all 11 PASS; `no EXPECTED-RED checks remaining` present; `EXPECTED RED until Wave 2` label absent; verbatim `not proof of on-target` + `human_needed` preserved; `check-spike.sh` exit 0).
- Negative test: hiding `src/WinMouse.ahk` → `check-foundation.sh` exit **1** (the gate can no longer silently pass on a missing required artifact); restored → exit 0.
- **STATIC GREEN IS NOT THE PHASE GATE (Phase 0 precedent, carried verbatim):** SC-5 behavioral truth — atomic same-volume replace on real-target NTFS (Assumption A2; FAT-USB degrades to copy+delete but the loud-fail path still prevents silent loss) and the read-only loud-fail modal on the real Win10 1607 LTSB target — remains **operator-verified `human_needed`** via `docs/PHASE1-TEST-PROTOCOL.md`. The exe cannot be built or run on this Linux box (no AHK, no Wine) by design.

## Next Phase Readiness

- The Phase-1 config store is **complete statically**: bootstrap + DPI-first (01-02) + lazy load / corrupt-preserve (01-02) + atomic save / read-only loud-fail (this plan). Every later phase that persists bindings calls the now-real `SaveConfig(CfgPath)` — no caller change was needed (the Plan 02 signature was preserved).
- Both static gates remain green and continue to gate every later commit. Behavioral SC-1/SC-3/SC-4/SC-5 stay `human_needed` until the operator returns the filled Phase-1 RESULTS TEMPLATE in `docs/PHASE1-TEST-PROTOCOL.md` (including the Assumption A1 cJson native-indent confirmation and the Assumption A2 NTFS-atomicity / FAT-USB note).
- The `; ─── later phases hook in below this line ───` marker in `src/WinMouse.ahk` is the extension point for Phase 2+ (hook/trigger, injector, sequence, image-click, tray/UI).

## Self-Check: PASSED

- Files: `src/WinMouse.ahk` (FOUND, modified), `scripts/check-foundation.sh` (FOUND, modified), `.planning/phases/01-foundation/01-03-SUMMARY.md` (FOUND) — all present.
- Commits: `bd6de8e` (FOUND in git log), `ddf5c07` (FOUND in git log) — both present.
- `bash scripts/check-foundation.sh` exit 0 (11/11 PASS); `bash scripts/check-spike.sh` exit 0 (10/10 PASS — no Phase 0 regression); negative test exit 1 when source absent.

---
*Phase: 01-foundation*
*Completed: 2026-05-19*
