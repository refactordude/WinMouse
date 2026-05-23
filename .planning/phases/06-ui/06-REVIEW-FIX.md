---
phase: 06-ui
fixed_at: 2026-05-23T14:00:00Z
review_path: .planning/phases/06-ui/06-REVIEW.md
iteration: 2
findings_in_scope: 1
fixed: 1
skipped: 0
status: all_fixed
iteration_history:
  - iteration: 1
    findings_in_scope: 8
    fixed: 8
    skipped: 0
    fixed_at: 2026-05-23T12:00:00Z
  - iteration: 2
    findings_in_scope: 1
    fixed: 1
    skipped: 0
    fixed_at: 2026-05-23T14:00:00Z
---

# Phase 06: Code Review Fix Report

**Fixed at:** 2026-05-23
**Source review:** `.planning/phases/06-ui/06-REVIEW.md`
**Iteration:** 1

**Summary:**
- Findings in scope: 8 (CR-01..03, WR-01..05; IN-01/02 excluded per scope = critical_warning)
- Fixed: 8
- Skipped: 0

**Static gates after every fix:** `scripts/check-foundation.sh` exit 0 (all 59 checks PASS), `scripts/check-spike.sh` exit 0, Phase-1 region md5 `9268f2bf9db99dc28534cb4b6dc83a7d` preserved on every commit.

**Files modified:** `src/WinMouse.ahk` ONLY. `lib/cJson.ahk`, `lib/FindText.ahk`, `build.bat`, `icons/*.ico`, `scripts/check-foundation.sh`, `docs/PHASE2-TEST-PROTOCOL.md` UNCHANGED.

## Fixed Issues

### CR-01: Capture-button populates region W/H with cursor coordinates

**Files modified:** `src/WinMouse.ahk`
**Commit:** `94cf321`
**Applied fix:** Rewrote `WriteCapturedCoordToEditor` so the `image.region.w` / `image.region.h` arms compute extents (`Max(1, cx - rx)`, `Max(1, cy - ry)`) from the cursor delta to the previously-captured `region.x` / `region.y` top-left, instead of writing absolute screen coords into W/H. Both `region.x` and `region.y` arms now write the cursor X+Y together (stage 1 of a two-stage corner-capture protocol). The W/H arm updates BOTH W and H from a single second-corner capture, so the operator focuses one of them and the helper fills both extents. Status: **fixed: requires human verification** (the two-stage capture protocol needs SC-10e operator confirmation on real Windows hardware — the math is correct but the UX flow is new).

### CR-02: Step-row Checked checkbox not wired to step["enabled"]

**Files modified:** `src/WinMouse.ahk`
**Commit:** `cbd1bfa`
**Applied fix:** Added `StepLV.OnEvent("ItemCheck", OnStepItemCheck)` immediately after the existing `StepLV.OnEvent("Click", OnStepLVClick)`. Defined `OnStepItemCheck(LV, row, checked)` with the AHK v2 ListView ItemCheck signature; defensive Map / Array / range guards; writes `step["enabled"] := (checked + 0 != 0) ? 1 : 0` to keep the cJson Integer-Boolean discipline (RESEARCH Pitfall 1 / D-11 / D-24); sets `UI["Dirty"] := true`. The existing `PopulateStepLV` already maps `enabled == 0` to no row-prefix check (default 1 renders Checked), so the round-trip is preserved.

### CR-03: RecordStepFailure never called from the real-trigger path

**Files modified:** `src/WinMouse.ahk`
**Commit:** `b2bff7a`
**Applied fix:** Wrapped `DispatchStep(step, idx)` in a `try { ... } catch as e { ... }` inside WorkerTick's for-loop body. The `if (State.Abort) { break }` line stays IMMEDIATELY before `DispatchStep(step, idx)` (inside the try block) so check 35's adjacency anchor remains satisfied. Two failure modes are intercepted:
1. **Throwing dispatchers** (Phase-4 click/wait/type ValueError, runtime errors) — the catch arm calls `RecordStepFailure(idx, e.Message, bname)`, sets `State.Abort := true`, and breaks the loop.
2. **Phase-5 DispatchImage failures** (FindText not-found/ambiguous) — DispatchImage does NOT throw; it calls Phase-5 ReportStepFailure directly and sets `State.Abort := true`. Detected by capturing `preAbort := State.Abort` before the call and comparing after: if `!preAbort && State.Abort` then DispatchImage just flipped the flag, and we mirror to the Phase-6 side-channel with `RecordStepFailure(idx, "see tray tooltip / queued MsgBox for detailed reason", bname)`.

Status: **fixed: requires human verification** — this is a Rule-2 deviation from D-26's "ONE skip line" narrow exemption (now: ONE skip line + a try/catch + a State.Abort flip detector). It is the only path that preserves Phase-5 M12 byte-stability while intercepting real-trigger failures. The Phase-5 region IS still byte-stable (no edits below line 1726). Static gate (checks 35, 54, 58, 59) all still PASS. Phase-1 md5 `9268f2bf9db99dc28534cb4b6dc83a7d` preserved. **Operator UAT (SC-10g)** is the only way to confirm the failed-row highlight actually fires on a real-trigger image-step failure.

### WR-01: OnSaveClick commits to Cfg.bindings BEFORE validation

**Files modified:** `src/WinMouse.ahk`
**Commit:** `d87f8e2` (combined with WR-02 + WR-04)
**Applied fix:** At the top of `OnSaveClick`, validate `UI["EditModel"]` IN ISOLATION (ClassifyAndValidate + per-step ValidateStep) BEFORE calling `CommitEditModelToCfg`. On validation failure, surface modal and `return` — `Cfg.bindings` is NEVER mutated for the failing edit. The original post-commit aggregation pass (now Map-safe via `HasCfgBindings` + `GetCfgBindings`) is preserved as a defence-in-depth check for the rest of the config (hand-edited corrupt-preserve fallback may have planted other bad bindings).

### WR-02: Phase-6-added Cfg dot-access fails on cJson Map

**Files modified:** `src/WinMouse.ahk`
**Commit:** `d87f8e2` (combined with WR-01 + WR-04)
**Applied fix:** Added three Map-vs-Object polymorphic helpers (`GetCfgBindings`, `HasCfgBindings`, `EnsureCfgUI`) that branch on `Cfg is Map` because Cfg starts life as the Phase-1 byte-frozen Object literal at line 159 and BECOMES a Map after LoadConfig (cJson decodes to Map per `lib/cJson.ahk` `fnGetMap := ObjPtr(Map)`). All Phase-6 dot-access call sites flagged in REVIEW.md were rewritten to go through the helpers:
- `CommitEditModelToCfg` (lines 2029-2036) — via `GetCfgBindings()`
- `PopulateBindingsLV` (lines 2046-2048) — via `HasCfgBindings()` + `GetCfgBindings()`
- `HasDuplicateTrigger` (line 1979) — via `HasCfgBindings()` + `GetCfgBindings()`
- `OnBindingDoubleClick` (lines 2129, 2132) — via helpers
- `OnDeleteClick` (line 2175) — via helpers
- `OnSaveClick` aggregation (line 2201) — via helpers
- `MainGui_OnClose` (lines 2405-2415) — via `EnsureCfgUI()`
- `OpenMainGui` (line 2438) — defensive `(data is Map) ? data.Has("ui") : data.HasOwnProp("ui")` + `ui_val` local for the inner access

The pre-existing Phase-2.1 `for b in Cfg.bindings` at line 807 was NOT touched (byte-stable region — STATE.md flags the same pattern for a separate `/gsd-code-review-fix` pass on Phase 2/2.1; out of scope for Phase-6 fix). Check 56 (ui.window persistence tokens) still PASSES — the `data["ui"]["window"]` and `Cfg["ui"]["window"]` anchor tokens remain present in source via the existing Phase-6 region comments at lines 1747-1748, 2472, 2475, 2563.

### WR-03: HooksLost 3-failure modal threshold unreachable

**Files modified:** `src/WinMouse.ahk`
**Commit:** `352f833`
**Applied fix:** Moved `UI["HooksLostStreak"]` increment OUT of `OnHooksStateChange` (where it could only ever count Armed -> HooksLost transitions) INTO `HooksLostMonitor` (where it ticks UP on every 1 Hz poll while `State.HooksLost` remains true). The threshold `== 3` now fires at ~3 seconds of unrecovered loss — the operator-visible "watchdog cannot recover hooks" signal D-21 + SC-10g step 11 intends. Streak resets to 0 on the HooksLost -> Armed transition. `OnHooksStateChange` is now solely the tray-icon state swap callback. Status: **fixed: requires human verification** — the new semantic ("3 seconds of unrecovered loss" not "3 transitions") differs from the original CONTEXT.md D-21 wording ("3 CONSECUTIVE re-arm failures"); the threshold IS now reachable, but the operator should confirm via SC-10g step 11 that the modal fires correctly.

### WR-04: MainGui_OnClose auto-saves without validation

**Files modified:** `src/WinMouse.ahk`
**Commit:** `d87f8e2` (combined with WR-01 + WR-02)
**Applied fix:** At the top of `MainGui_OnClose`, if `UI["EditModel"]` is a Map AND `UI["Dirty"]` is true, run ClassifyAndValidate + per-step ValidateStep on the pending edit model. On validation failure, set `canSave := false` + capture reason; on the save branch, set `A_IconTip` to a failure summary and queue an off-thread MsgBox (`SetTimer(..., -1)` — Phase-5 ReportStepFailure pattern). The save is also wrapped in a real try/catch so OSError on save surfaces (no longer silent). The window position write to `Cfg["ui"]["window"]` (now via `EnsureCfgUI()`) happens ONLY in the `canSave` branch — a dirty + invalid editor leaves ui.window unchanged on disk and surfaces a non-modal MsgBox telling the operator their edits are still in memory.

### WR-05: OnReloadConfig does not reset the editor; stale UI.EditModel survives

**Files modified:** `src/WinMouse.ahk`
**Commit:** `d25a551`
**Applied fix:** Added a clean-slate reset at the top of `OnReloadConfig` (mirroring `OnCancelClick`): clears `UI["EditModel"]`, `UI["CurrentBinding"]`, `UI["SelectedStep"]`, `UI["Dirty"]`; resets NameEdit / ChkCtrl / ChkAlt / ChkShift / KeyDD controls; `StepLV.Delete()` wipes the step list view (wrapped in `try` since StepLV might not be visible). Subsequent Apply/Save calls after a reload cannot corrupt the fresh Cfg by acting on stale binding references.

## Out-of-Scope / Deferred

- **IN-01** (State.Job dryrun residue) and **IN-02** (SetTrayState default arm) — Info findings, excluded per `fix_scope: critical_warning`. Both are low-severity quality-of-life issues (one wasted WorkerTick cycle after a dry-run; a "future state name" edge case in SetTrayState). Documented in REVIEW.md; can be addressed in a separate `fix_scope: all` pass if desired.

## Notable Rule Deviations

- **CR-03 broadens D-26 "narrow exemption":** Phase-6 CONTEXT.md D-26 locks the WorkerTick for-loop body addition to "ONE line (the `enabled` skip)". The CR-03 fix adds a try/catch around `DispatchStep(step, idx)` and a `preAbort`/post-call State.Abort flip detector. This is the minimal viable path to invoke RecordStepFailure from real triggers WITHOUT touching the Phase-5 byte-stable `ReportStepFailure` body (M12 lock). The static gate (checks 35, 54, 58) still passes because the `if (State.Abort) { break }` line was kept INSIDE the try block immediately before `DispatchStep(step, idx)`, preserving check 35's adjacency anchor, and the envelope token set (check 58) is unchanged.

- **`scripts/check-foundation.sh` UNCHANGED.** No anchor tightening was required for any of these fixes. All 59 checks PASS after every commit.

## Verification Trail

| Commit  | Finding(s)            | foundation gate | spike gate | Phase-1 md5 |
|---------|-----------------------|-----------------|------------|-------------|
| `d87f8e2` | WR-01 + WR-02 + WR-04 | exit 0 (59 PASS) | exit 0     | preserved   |
| `94cf321` | CR-01                 | exit 0 (59 PASS) | exit 0     | preserved   |
| `cbd1bfa` | CR-02                 | exit 0 (59 PASS) | exit 0     | preserved   |
| `b2bff7a` | CR-03                 | exit 0 (59 PASS) | exit 0     | preserved   |
| `352f833` | WR-03                 | exit 0 (59 PASS) | exit 0     | preserved   |
| `d25a551` | WR-05                 | exit 0 (59 PASS) | exit 0     | preserved   |

Phase-1 region md5 invariant `9268f2bf9db99dc28534cb4b6dc83a7d` (lines 1-295) preserved on every commit. No edits to lib/, build.bat, icons/, scripts/, or docs/.

## Open Items for SC-10 Operator UAT

The following Phase-6 behaviors require operator verification on real Windows hardware (per SC-10 a-h in `docs/PHASE2-TEST-PROTOCOL.md`):

1. **SC-10d step 6** (CR-02): toggling the Checked row-prefix in the step ListView, saving, and verifying `winmouse.config.json` contains `"enabled": false` for the disabled step.
2. **SC-10e** (CR-01): two-stage region capture — focus EditRegionX, Capture top-left; focus EditRegionW (or H), Capture bottom-right; verify W/H are correct extent values, not absolute screen coords.
3. **SC-10g step 11** (WR-03): observing the "Global hooks could not be re-armed" modal after ~3 seconds of unrecovered HooksLost (now reachable via 1 Hz tick increment).
4. **SC-10g** (CR-03): triggering an image-step failure via a real hotkey (not dry-run) with the editor open on the failing binding, and verifying the failed step row turns red + status bar shows a failure message.

---

_Fixed: 2026-05-23_
_Fixer: Claude (gsd-code-fixer)_
_Iteration: 1_

---

# Phase 06: Code Review Fix Report (Iteration 2)

**Fixed at:** 2026-05-23
**Source review:** `.planning/phases/06-ui/06-REVIEW.md` (iteration 2)
**Iteration:** 2

**Summary:**
- Findings in scope: 1 (WR-01R; IN-01R / IN-02R excluded per scope = critical_warning)
- Fixed: 1
- Skipped: 0

**Static gates after every fix:** `scripts/check-foundation.sh` exit 0 (all 59 checks PASS), `scripts/check-spike.sh` exit 0, Phase-1 region md5 `9268f2bf9db99dc28534cb4b6dc83a7d` (lines 1-295) preserved on every commit.

**Files modified:** `src/WinMouse.ahk` ONLY. `lib/cJson.ahk`, `lib/FindText.ahk`, `build.bat`, `icons/*.ico`, `scripts/check-foundation.sh`, `docs/PHASE2-TEST-PROTOCOL.md` UNCHANGED.

## Fixed Issues

### WR-01R: OnSaveClick commits EditModel to Cfg before second-pass validation

**Files modified:** `src/WinMouse.ahk`
**Commit:** `617bc1f`
**Applied fix:** Refactored `OnSaveClick` to the candidate-then-commit pattern. The iter-1 WR-01 fix added EditModel-only validation BEFORE `CommitEditModelToCfg()`, but then ran a SECOND full-Cfg validation pass AFTER commit — if any other binding in `Cfg["bindings"]` failed the second pass (precondition: `LoadConfig` only envelope-validates; a hand-edited corrupt-but-envelope-valid binding could slip through), the function returned without saving but `Cfg["bindings"]` had already been mutated. The iter-2 review flagged this as a literal violation of the iter-1 spec line "Cfg.bindings is NOT mutated before validation succeeds."

The new shape:
1. Build a `candidate` Array LOCALLY: copy every existing binding from `GetCfgBindings()`, splice in `UI["EditModel"]` at the right index (`isReplace`) or append (`isNew`) — Cfg is NOT touched.
2. Run ONE validation pass over `candidate`: `ClassifyAndValidate` + per-step `ValidateStep`, aggregating failures into `bad .= "\`n- " e.Message`.
3. On any failure → modal listing every failure + `return` (no Cfg mutation; on-disk + in-memory state both unchanged).
4. On full pass → `CommitEditModelToCfg()` (now the sole mutation point) → duplicate-trigger soft-warn → atomic `SaveConfig` → tear-down/re-register hotkeys.

The pre-existing duplicate-trigger soft-warn (D-13) and atomic save (D-17) sequencing are preserved. `CommitEditModelToCfg` itself is unchanged (the candidate-build logic mirrors its Push/index-write shape but operates on a local Array, not Cfg). The duplicate-trigger check still runs AFTER commit because it inspects the live `Cfg["bindings"]` to surface overlap with the just-committed binding — this is correct behavior and matches the iter-1 sequencing for the happy path.

Static gates post-fix: `scripts/check-foundation.sh` exit 0 (59/59 PASS); `scripts/check-spike.sh` exit 0; Phase-1 md5 invariant preserved.

Status: **fixed** — the change is a logic-level refactor that collapses two validation passes into one over a local candidate. The candidate-build invariant ("Cfg is read but never mutated until validation passes") is verifiable by inspection (no `Cfg[...] :=` / `bindings.Push` / `bindings.RemoveAt` / `bindings[i] :=` calls appear between line 2316 and line 2371 where the validation gate ends; `CommitEditModelToCfg()` is the first mutation site, called at line 2372 ONLY on the validation-pass branch). The duplicate-trigger soft-warn `return` at line 2376 IS reached AFTER `CommitEditModelToCfg()` — if the operator cancels the soft-warn, the EditModel HAS been committed in-memory but NOT persisted to disk. This matches iter-1 sequencing and the D-13 soft-warn semantic ("save anyway" gate AFTER the commit decision, BEFORE the disk write). Operator UAT (SC-10c) is the canonical confirmation that the soft-warn cancel path leaves the on-disk config unchanged.

## Out-of-Scope / Deferred

- **IN-01R** (OnExitWinMouse does not mirror WR-04 close-path improvements) and **IN-02R** (AnyStepEnabled doubly-negated condition) — Info findings, excluded per `fix_scope: critical_warning`. Both are documented in 06-REVIEW.md iter-2 and can be addressed in a separate `fix_scope: all` pass.

## Verification Trail (Iteration 2)

| Commit  | Finding | foundation gate | spike gate | Phase-1 md5 |
|---------|---------|-----------------|------------|-------------|
| `617bc1f` | WR-01R | exit 0 (59 PASS) | exit 0     | preserved   |

Phase-1 region md5 invariant `9268f2bf9db99dc28534cb4b6dc83a7d` (lines 1-295) preserved on the iter-2 commit. No edits to `lib/`, `build.bat`, `icons/`, `scripts/`, or `docs/`.

---

_Fixed: 2026-05-23_
_Fixer: Claude (gsd-code-fixer)_
_Iteration: 2_
