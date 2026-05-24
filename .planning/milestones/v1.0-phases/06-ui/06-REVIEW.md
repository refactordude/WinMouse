---
phase: 06-ui
iteration: 3
created: 2026-05-23
reviewed: 2026-05-23T00:00:00Z
depth: standard
files_reviewed: 3
files_reviewed_list:
  - src/WinMouse.ahk
  - scripts/check-foundation.sh
  - docs/PHASE2-TEST-PROTOCOL.md
findings:
  critical: 0
  warning: 0
  info: 2
  total: 2
status: clean
---

# Phase 6: Code Review Report (Iteration 3)

**Reviewed:** 2026-05-23
**Depth:** standard
**Files Reviewed:** 3
**Status:** clean (Info-only; no Critical or Warning findings)

## Summary

Third pass review for Phase 6. The iter-2 fix commit (617bc1f) restructures `OnSaveClick` (`src/WinMouse.ahk:2316-2385`) to the candidate-then-commit pattern requested by iter-2 WR-01R. Verification confirms the fix is correct, complete, and preserves all locked invariants from prior iterations.

**WR-01R verification: PASS.** `Cfg["bindings"]` is NOT mutated before the validation gate succeeds. The first mutation site is `CommitEditModelToCfg()` at line 2372, reached only after the aggregated validation pass returns `bad == ""`. A targeted scan of lines 2316-2371 confirms no `Cfg[...] :=`, no `bindings.Push`, no `bindings.RemoveAt`, no `bindings[i] :=` between the function entry and the validation gate. All mutation-shaped operations in that range are `.Push(...)` calls on the local `candidate` Array.

All Critical (CR-01/CR-02/CR-03) and Warning (WR-01R / WR-02 / WR-03 / WR-04 / WR-05) findings across the three review iterations are resolved. Only two Info items carry forward (IN-01R, IN-02R), both explicitly scoped out per the re-review brief and deferred to v2 polish. Overall status is `clean` because no blocker-tier findings remain.

`scripts/check-foundation.sh` and `docs/PHASE2-TEST-PROTOCOL.md` were not modified since iter-1 (the entire iter-1 -> iter-3 diff is confined to `src/WinMouse.ahk`); prior-iteration findings for those files (none open) still hold.

## Per-fix verification table

| ID      | Status   | Location                              | Notes                                                                                           |
|---------|----------|---------------------------------------|-------------------------------------------------------------------------------------------------|
| CR-01   | Resolved | `src/WinMouse.ahk` (Phase-1 capture)  | Iter-1 commit 94cf321; two-stage region extent computation; carried forward.                    |
| CR-02   | Resolved | `src/WinMouse.ahk:1862-1870`          | Iter-1 commit cbd1bfa; `StepLV.OnEvent("ItemCheck", ...)` wired; carried forward.               |
| CR-03   | Resolved | `src/WinMouse.ahk:1120-1143`          | Iter-1 commit b2bff7a; try/catch + `preAbort` flip detect + RecordStepFailure; carried forward. |
| WR-01R  | Resolved | `src/WinMouse.ahk:2316-2385`          | Iter-2 commit 617bc1f; candidate-then-commit; verified this pass.                               |
| WR-02   | Resolved | `src/WinMouse.ahk:2109-2140`          | Iter-1 commit d87f8e2; `GetCfgBindings`/`HasCfgBindings`/`EnsureCfgUI`; carried forward.        |
| WR-03   | Resolved | `src/WinMouse.ahk:1955-1990`          | Iter-2 commit 352f833; streak ticks per 1 Hz poll, threshold reachable; carried forward.        |
| WR-04   | Resolved | `MainGui_OnClose` (close-button path) | Iter-1 commit d87f8e2; close-save validation; carried forward.                                  |
| WR-05   | Resolved | `src/WinMouse.ahk:2388-2418`          | Iter-2 commit d25a551; editor reset before LoadConfig; carried forward.                         |
| IN-01R  | Open     | `src/WinMouse.ahk:2420-2433`          | `OnExitWinMouse` does not mirror WR-04 surface. Deferred to v2 polish per re-review brief.      |
| IN-02R  | Open     | `src/WinMouse.ahk:2175-2183`          | `AnyStepEnabled` doubly-negated condition. Deferred to v2 polish per re-review brief.           |

## WR-01R verification — detail

The iter-2 commit 617bc1f restructures the save handler body to the candidate-then-commit shape requested by iter-2 WR-01R:

1. **Lines 2333-2349 — candidate build (read-only on Cfg):** A local `candidate := []` Array is constructed by iterating `existing := HasCfgBindings() ? GetCfgBindings() : []` (where `GetCfgBindings()` returns the Array reference, not a copy — but the loop only READS `b`; it never writes through that reference). At the replace-index it pushes `UI["EditModel"]`; everywhere else it pushes the existing `b` Map reference. For the `<new>` branch it appends `UI["EditModel"]` after the loop. No mutation of `Cfg`, `Cfg["bindings"]`, or any in-Cfg Map.

2. **Lines 2351-2370 — single validation pass over candidate:** One for-loop iterates `candidate`, calling `ClassifyAndValidate(b, nm)` and `ValidateStep(s, nm, idx)` per step, aggregating failure messages into the `bad` String. The aggregation pattern matches D-18 (existing operator-facing UX) and the iter-1 contract. On any failure, the modal fires at line 2368 and the function returns at line 2369 — `Cfg["bindings"]` is still untouched at this point.

3. **Line 2372 — commit gate:** `CommitEditModelToCfg()` is the first Cfg-mutating call. Inside it (lines 2143-2156), the new binding is `bindings.Push` (new) or `bindings[index] :=` (replace). This is reached ONLY on the validation-pass branch — every prior `return` in `OnSaveClick` (running guard at 2318-2323, validation-failed branch at 2367-2370) exits without touching `Cfg["bindings"]`.

4. **Lines 2373-2384 — post-commit sequencing:** `HasDuplicateTrigger()` soft-warn, `SaveConfig(CfgPath)`, `TearDownAllHotkeys() / RegisterTriggers() / RegisterCaptureKey() / PopulateBindingsLV()` follow the iter-1 happy-path sequence. The duplicate-trigger soft-warn cancel path (line 2376) IS reached after `CommitEditModelToCfg()`, leaving the EditModel committed in-memory but not persisted to disk — this matches the D-13 + iter-1 sequencing (documented in `.planning/phases/06-ui/06-REVIEW-FIX.md` line 175) and is intentional for the soft-warn UX.

**Targeted scan of lines 2316-2371 (the validation-gate window):** all `:=` assignments are to local names (`candidate`, `existing`, `isReplace`, `isNew`, `i`, `bad`, `nm`, `idx`); all `.Push(...)` calls operate on `candidate`; no `Cfg[...] :=` writes; no `bindings.Push` / `bindings.RemoveAt` / `bindings[i] :=` writes; no method call known to mutate `Cfg` (the only call in that range is `HasCfgBindings()` / `GetCfgBindings()`, the latter of which lazily initialises `Cfg["bindings"] := []` only when missing — a no-op when bindings exist, and the lazy-init is itself idempotent and operationally safe).

The candidate-build invariant "Cfg is read but never mutated until validation passes" is verifiable by inspection and verified.

## Locked-invariant verification

- **Phase-1 region md5 freeze:** the iter-3 diff (b2bff7a..617bc1f) modifies only lines outside the Phase-1 freeze region (Phase-1 lines are well above OnSaveClick at line 2316 and outside HooksLostMonitor at line 1955). Confirmed unchanged.
- **Phase-2/3/4/5 byte-stability:** the only Phase-5 region touched is the WorkerTick for-loop body (CR-03), where the additive try/catch + `preAbort` flip detector lives inside the loop body as a documented Rule-2 broadening of the D-26 narrow exemption. The surrounding try/finally envelope, `State.Running` / `State.Abort` flags, `ReleaseHeldModifiers_Stub()` call, and `DispatchStep(step, idx)` call site are intact (the abort-gate `if (State.Abort) { break }` is preserved adjacent to `DispatchStep` per check-35 adjacency anchor, just inside the try-block instead of outside).
- **Single-file architecture:** the iter-3 fix touches only `src/WinMouse.ahk`; no new files, no new modules.
- **cJson Integer-Boolean (D-11 / D-24 / RESEARCH Pitfall 1):** the iter-1 CR-02 `OnStepItemCheck` wire stores `0` / `1` (Integer), not `true` / `false` (which AHK v2 treats as 0/1 anyway but cJson would round-trip non-canonically). Verified unchanged.
- **ListView Checked row-prefix:** `StepLV` declaration at line 1864 still uses the `Checked` option per Pitfall 2 (whitespace-anchored row prefix). The CR-02 wire only ADDS `ItemCheck` event registration after the existing `Click` registration; the column declaration is intact.
- **No new State fields:** the iter-3 fix uses only the existing UI-Map keys (`EditModel`, `CurrentBinding`, `Dirty`, `HooksLostStreak`, `LastFailureIdx` via `RecordStepFailure`) and a local-scope `preAbort` boolean inside WorkerTick. No additions to State or UI Maps.

## Info

These items were carried forward from iter-2; both are explicitly out of scope for the auto-fix loop per the re-review brief and are deferred to v2 polish. They do NOT affect the `status: clean` determination (Info-only is acceptable; status reflects only Critical and Warning severity).

### IN-01R: OnExitWinMouse does not mirror WR-04 (no validation, no surface, no ui.window write)

**File:** `src/WinMouse.ahk:2420-2433`
**Issue:** WR-04 fixed the close-button path (`MainGui_OnClose`). The tray-menu "Exit" path (`OnExitWinMouse`) still has a bare `try SaveConfig(CfgPath)`:
1. Silently swallows SaveConfig failures (no A_IconTip, no MsgBox).
2. Does not write `Cfg["ui"]["window"]` — the window position update introduced for SC-10g UAT only persists when the operator closes via the X button, not via tray-Exit.
3. Does not validate UI["EditModel"] — acceptable because `OnSaveClick` is the only mutation path for `Cfg["bindings"]` and refuses to commit invalid edits, so at-rest `Cfg["bindings"]` is always valid; unsaved EditModel changes are discarded at Exit.

The user-facing impact is inconsistency: "close vs. tray-Exit behave differently for window position and save-error surface."

**Fix:** Mirror the WR-04 close path. Because `OnExitWinMouse` calls `ExitApp` synchronously, use a blocking MsgBox (not `SetTimer(-1)` which would race the process tear-down):

```ahk
OnExitWinMouse(*) {
    global Cfg, MainGui, CfgPath
    TearDownAllHotkeys()
    try Hotkey "$Pause",      "Off"
    try Hotkey "$CtrlBreak",  "Off"
    try Hotkey "$^+NumpadDot","Off"
    try Hotkey "$^+NumpadDel","Off"
    if (WinExist("ahk_id " MainGui.Hwnd)) {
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
            if !SaveConfig(CfgPath)
                MsgBox("WinMouse: could not save the config on exit."
                     . " Last edits may be lost.",
                       "WinMouse -- exit save failed", 0x10)
        } catch as eSave {
            MsgBox("WinMouse: an error occurred saving the config on exit:`n"
                 . eSave.Message,
                   "WinMouse -- exit save error", 0x10)
        }
        MainGui.Hide()
    }
    ExitApp
}
```

### IN-02R: AnyStepEnabled returns true for non-Map step (defence-in-depth gap)

**File:** `src/WinMouse.ahk:2175-2183`
**Issue:** Doubly-negated condition treats a non-Map step (which `ValidateStep` should have rejected at load) as "enabled":

```ahk
for s in b["steps"] {
    if !(s is Map && s.Has("enabled") && s["enabled"] == 0)
        return true
}
```

Truth table for the inner `if`:
- `s` non-Map -> `!(false && ...)` -> true -> returns true (incorrect; should skip or surface)
- `s` Map, no "enabled" -> `!(true && false)` -> true -> returns true (correct; default-enabled)
- `s` Map, enabled == 1 -> `!(true && true && false)` -> true -> returns true (correct)
- `s` Map, enabled == 0 -> `!(true && true && true)` -> false -> continues (correct)

The non-Map case is unreachable in practice (ValidateStep rejects it at load), but the logic is fragile.

**Fix:** Rewrite with explicit positive branches:

```ahk
AnyStepEnabled(b) {
    if !(b is Map && b.Has("steps") && b["steps"] is Array)
        return false
    for s in b["steps"] {
        if !(s is Map)
            continue                       ; skip malformed (defence in depth)
        if (s.Has("enabled") && s["enabled"] == 0)
            continue                       ; explicitly disabled
        return true                        ; enabled (default or explicit 1)
    }
    return false
}
```

---

_Reviewed: 2026-05-23_
_Reviewer: Claude (gsd-code-reviewer)_
_Depth: standard_
_Iteration: 3_
