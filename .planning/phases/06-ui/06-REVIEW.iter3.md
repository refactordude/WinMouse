---
phase: 06-ui
iteration: 2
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
  warning: 1
  info: 2
  total: 3
status: issues_found
---

# Phase 6: Code Review Report (Iteration 2)

**Reviewed:** 2026-05-23
**Depth:** standard
**Files Reviewed:** 3
**Status:** issues_found

## Summary

Re-review of the iter-1 fixes for Phase 6. All 3 Critical and 5 Warning iter-1 findings have landed; the fixer's commits implement the intended behavior, the Phase-1 md5 freeze is intact (lines 1-295), and the CR-03 broadening of D-26 (the documented Rule-2 deviation in 06-REVIEW-FIX.md) preserves the check-35 adjacency anchor (line 1122 `if (State.Abort) { break }` immediately precedes line 1123 `DispatchStep(step, idx)`, with only blank/comment lines between).

One new Warning is surfaced: WR-01 ("validate-before-commit") only guards `UI["EditModel"]` BEFORE calling `CommitEditModelToCfg()`. The full-Cfg validation pass that runs AFTER the commit can still fail (e.g. if `LoadConfig` admitted a binding whose envelope passed but whose mod/key/steps shape did not, because `LoadConfig` only envelope-validates), in which case `Cfg["bindings"]` has been partially mutated before the rollback. This is a literal violation of the iter-1 spec text ("Cfg.bindings is NOT mutated before validation succeeds"). Triggering preconditions are narrow (corrupt-but-envelope-valid prior config), but the partial-mutation window is real and the operator-facing UX is "validation failed → save refused", while in-memory state has drifted from disk state.

Two Info-level observations: `OnExitWinMouse` does not mirror the WR-04 close-path improvements (no validation, no SaveConfig surface, no ui.window write — inconsistency with the close-button path); `AnyStepEnabled` uses a doubly-negated condition that returns true for malformed (non-Map) steps as a defence-in-depth gap.

No Critical issues. The iter-1 fixes are functionally complete; the WR-01 partial-mutation surfaces only under a corrupt-on-disk precondition and is easily closed by validating a local candidate next-state instead of validating `Cfg.bindings` after committing.

## Per-fix verification table

| Iter-1 finding | Verified? | Anchor | Notes |
|---|---|---|---|
| **CR-01** WriteCapturedCoordToEditor two-stage extent | YES | `src/WinMouse.ahk:2541-2587` | Switch on `field` tag; for `image.region.w`/`image.region.h` computes `cx - rx` / `cy - ry` from previously-captured top-left, clamped to `Max(1, ...)`. No path writes raw cursor X/Y into a W/H field. |
| **CR-02** StepLV ItemCheck → step["enabled"] | YES | `src/WinMouse.ahk:1873, 2729-2743` | `StepLV.OnEvent("ItemCheck", OnStepItemCheck)` wired. Handler validates EditModel/steps/row, writes Integer 0/1 via `(checked + 0 != 0) ? 1 : 0`, sets `UI["Dirty"] := true`. `OnStepAddClick` / `OnStepInsertClick` default new step `enabled := 1`; `PopulateStepLV` reads `enabled == 0` for no "Check" row-prefix option. |
| **CR-03** WorkerTick try/catch + Abort flip | YES | `src/WinMouse.ahk:1120-1143` | `preAbort := State.Abort` snapshot; inner `try` with `if (State.Abort) { break }` immediately above `DispatchStep(step, idx)` (check-35 adjacency preserved). `catch as e` calls `RecordStepFailure(idx, e.Message, bname)` + `State.Abort := true` + `break`. Post-call `if (!preAbort && State.Abort)` detects DispatchImage flip path and writes to the Phase-6 side-channel. Phase-5 `ReportStepFailure` body (lines 1527-1552) byte-stable per M12. |
| **WR-01** OnSaveClick validate-before-commit | PARTIAL | `src/WinMouse.ahk:2316-2386` | EditModel validated before `CommitEditModelToCfg()` — but the SECOND-pass full-Cfg validation runs AFTER the commit. See WR-01R below. |
| **WR-02** Cfg dot-access sweep | YES | `src/WinMouse.ahk:2109-2140, 2684-2718` | `GetCfgBindings` / `HasCfgBindings` / `EnsureCfgUI` helpers branch on `is Map`. `OpenMainGui` uses `data["ui"]["window"]`; `MainGui_OnClose` uses `Cfg["ui"]["window"]`. All Phase-6 region call sites use the helpers. Phase-2 line 807 `for b in Cfg.bindings` is locked Phase-2 byte-stable code — pre-existing, NOT introduced by iter-1. |
| **WR-03** HooksLostMonitor streak ticks per 1 Hz poll | YES | `src/WinMouse.ahk:1956-1996` | Streak increments on every 1 Hz tick while `State.HooksLost` is true; resets to 0 on transition back to Armed. Modal fires exactly at `streak == 3` (~3 s of unrecovered loss). Threshold now reachable. |
| **WR-04** MainGui_OnClose validate + surface | YES | `src/WinMouse.ahk:2597-2670` | If `UI["Dirty"]`: validates EditModel; on fail, surfaces A_IconTip + queued MsgBox and SKIPS save (ui.window not written either). On validation pass: writes ui.window via `EnsureCfgUI()`, calls `SaveConfig` in try/catch. SaveConfig false-return surfaces A_IconTip + queued MsgBox; uncaught exception surfaces A_IconTip + queued MsgBox with `eSave.Message`. |
| **WR-05** OnReloadConfig clears editor | YES | `src/WinMouse.ahk:2389-2419` | EditModel / CurrentBinding / SelectedStep / Dirty all reset BEFORE LoadConfig; NameEdit / ChkCtrl / ChkAlt / ChkShift / KeyDD / StepLV cleared. No stale Apply/Save can persist (OnApplyStepClick early-returns when `SelectedStep == 0`). |

## Locked-invariant verification

- **Phase-1 byte-freeze (lines 1-295, md5 9268f2bf9db99dc28534cb4b6dc83a7d):** intact (gate check 25).
- **Phase-2 hook handler bodies (TriggerHandler / TriggerUpHandler / PanicHandler) token-clean:** intact at lines 910-942, 1016-1021 (gate checks 17/25).
- **Phase-3 SendMode "Input" + per-hotkey "I1" + State.HeldMods:** intact (gate checks 26-30).
- **Phase-4 DispatchStep / DispatchClick / DispatchWait / MouseBtnName signatures byte-stable:** intact (gate check 46).
- **Phase-5 ReportStepFailure body byte-stable (M12):** intact, lines 1527-1552. CR-03's broadening wrapper lives in WorkerTick (Phase-4 region with broader D-26 narrow-exemption — flagged Rule-2 deviation in 06-REVIEW-FIX.md), NOT in ReportStepFailure.
- **CR-03 adjacency anchor (gate check 35):** preserved. The walk-back from `DispatchStep(step, idx)` at line 1123 over blanks/comments lands on `if (State.Abort) { break }` at line 1122 (contains `State.Abort`). The new `try {` opening at line 1121 sits ABOVE line 1122 and is therefore NOT between the two anchored lines.
- **No new State.\* fields (D-24):** preserved. All iter-1 additions use the existing `UI` Map (`LastFailureIdx`, `LastFailureReason`, `LastFailureBindingName`, `HooksLostStreak`, `PendingCapture`, `Dirty`, etc.).
- **cJson Integer-Boolean:** preserved. `OnStepItemCheck` coerces `checked` to Integer 0/1; `ValidateStep` enabled probe uses `is Integer && (val == 0 || val == 1)`; `PopulateStepLV` and `WorkerTick` skip-line use `enabled == 0` (Integer compare).
- **ListView row-prefix Checked discipline (RESEARCH Pitfall 2):** preserved at line 1863 (`MainGui.Add("ListView", "x400 y110 w380 h250 Checked", ["#","Type","Summary"])`).
- **Single-file architecture / two `#Include` only (cJson + FindText):** preserved (gate check 38).

## Warnings

### WR-01R: OnSaveClick commits EditModel to Cfg before second-pass validation

**File:** `src/WinMouse.ahk:2316-2386`
**Issue:** WR-01 added EditModel validation at lines 2328-2350 — correct, and the iter-1 spec line "validate the in-progress edit BEFORE committing to Cfg" is honored for the EditModel itself. However, the function then runs a SECOND validation pass over the FULL `Cfg.bindings` at lines 2353-2369 AFTER calling `CommitEditModelToCfg()` at line 2351. If any non-EditModel binding fails the second pass (precondition: a binding whose JSON envelope passed `LoadConfig` but whose internal shape was never load-validated — `LoadConfig` only checks `version == 1 && bindings is Array`), the function returns without saving — but `CommitEditModelToCfg` has already mutated `Cfg["bindings"]` (push for `<new>`, replace at index for existing).

The iter-1 spec literally states:

> Confirm Cfg.bindings is NOT mutated before validation succeeds.

This is partially violated: it is true for the EditModel's own validation, but false for the full-Cfg pass.

User-facing impact: the operator sees `"Cannot save -- validation failed"` and naturally assumes their edit was rejected, but in-memory `Cfg["bindings"]` already contains the new/replaced binding. A subsequent `MainGui_OnClose` save (WR-04 path, which only validates the EditModel — clean by now since it landed in bindings) OR a subsequent `OnExitWinMouse` (IN-01R below — no validation at all) could then persist the committed-but-not-explicitly-saved state. Worse, the operator's mental model is "save was rejected → no change" while the actual model is "save was rejected → in-memory state changed, disk state did not".

Triggering preconditions are narrow but not impossible (corrupt-but-envelope-valid prior config, hand-edited JSON between launches; CLAUDE.md identifies the config as "hand-editable, USB-carried, untrusted input" — exactly the failure surface this guard exists to close).

**Fix:** Build a candidate next-state in a LOCAL Array, validate the entire candidate, and ONLY call `CommitEditModelToCfg()` on validation pass. The current second-pass logic is duplicated work after this change — replace it with a single pre-commit pass over the candidate:

```ahk
OnSaveClick(*) {
    global State, Cfg, UI
    if (State.Running) {
        MsgBox("Cannot save while a sequence is running."
             . " Press panic or wait, then retry.",
               "WinMouse -- Save", 0x30)
        return
    }
    ; Build the candidate next-state in a LOCAL; do NOT mutate Cfg yet.
    candidate := []
    existing := GetCfgBindings()
    isReplace := (UI["CurrentBinding"] is Integer
                  && UI["CurrentBinding"] >= 1
                  && UI["CurrentBinding"] <= existing.Length)
    isNew := (UI["CurrentBinding"] == "<new>")
    for i, b in existing {
        if (isReplace && i == UI["CurrentBinding"] && UI["EditModel"] is Map)
            candidate.Push(UI["EditModel"])
        else
            candidate.Push(b)
    }
    if (isNew && UI["EditModel"] is Map)
        candidate.Push(UI["EditModel"])
    ; ONE validation pass over the candidate; aggregate bad.
    bad := ""
    for b in candidate {
        nm := (b is Map && b.Has("name")) ? String(b["name"]) : "<unnamed>"
        try {
            ClassifyAndValidate(b, nm)
            if (b is Map && b.Has("steps") && b["steps"] is Array) {
                idx := 0
                for s in b["steps"] {
                    idx += 1
                    ValidateStep(s, nm, idx)
                }
            }
        } catch as e {
            bad .= "`n- " e.Message
        }
    }
    if (bad != "") {
        MsgBox("Cannot save -- validation failed:" bad,
               "WinMouse -- Save", 0x10)
        return
    }
    ; Validation passed; commit + save.
    CommitEditModelToCfg()
    if (HasDuplicateTrigger()) {
        if (MsgBox("Binding shares a trigger with another binding."
                 . " Save anyway?", "WinMouse -- Save", "YN 0x30") = "No")
            return
    }
    if !SaveConfig(CfgPath)
        return
    TearDownAllHotkeys()
    RegisterTriggers()
    RegisterCaptureKey()
    UI["Dirty"] := false
    PopulateBindingsLV()
}
```

This collapses the two validation passes into one over the candidate, closes the partial-mutation window, and matches the iter-1 spec literally.

## Info

### IN-01R: OnExitWinMouse does not mirror WR-04 (no validation, no surface, no ui.window write)

**File:** `src/WinMouse.ahk:2422-2434`
**Issue:** WR-04 fixed the close-button path (`MainGui_OnClose` at line 2597). The tray-menu "Exit" path (`OnExitWinMouse`) still has the bare:

```ahk
if (WinExist("ahk_id " MainGui.Hwnd)) {
    try SaveConfig(CfgPath)
    MainGui.Hide()
}
ExitApp
```

This:
1. Silently swallows SaveConfig failures (no A_IconTip, no MsgBox).
2. Does not write `Cfg["ui"]["window"]` — the window position update introduced for SC-10g UAT only persists when the operator closes via the X button, not via tray-Exit.
3. Does not validate UI["EditModel"] — but since `OnSaveClick` is the only mutation path for `Cfg["bindings"]` and refuses to commit invalid edits, the at-rest `Cfg["bindings"]` is always validated state. Unsaved EditModel changes are discarded at Exit (acceptable behavior).

The user-facing impact is the inconsistency: "close vs. Exit behave differently for window position and save-error surface."

**Fix:** Mirror the WR-04 close path. Because `OnExitWinMouse` calls `ExitApp` synchronously, a `SetTimer(() => MsgBox(...), -1)` callback would race the process tear-down — use a blocking MsgBox for the error surface instead:

```ahk
OnExitWinMouse(*) {
    global Cfg, MainGui, CfgPath
    TearDownAllHotkeys()
    try Hotkey "$Pause",      "Off"
    try Hotkey "$CtrlBreak",  "Off"
    try Hotkey "$^+NumpadDot","Off"
    try Hotkey "$^+NumpadDel","Off"
    if (WinExist("ahk_id " MainGui.Hwnd)) {
        ; Mirror MainGui_OnClose: persist ui.window before save.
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
        ; Blocking MsgBox -- SetTimer(-1) would race ExitApp.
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
**Issue:** The doubly-negated condition is hard to read and treats a non-Map step (which `ValidateStep` should have rejected at load) as "enabled":

```ahk
for s in b["steps"] {
    if !(s is Map && s.Has("enabled") && s["enabled"] == 0)
        return true
}
```

Truth table for the inner `if`:
- `s` is non-Map → `!(false && ...)` → true → returns true (incorrect; should skip/treat as disabled or surface the malformed shape)
- `s` is Map, no "enabled" → `!(true && false)` → true → returns true (correct; default-enabled)
- `s` is Map, enabled == 1 → `!(true && true && false)` → true → returns true (correct)
- `s` is Map, enabled == 0 → `!(true && true && true)` → false → continues loop (correct)

The non-Map case is unreachable in practice (ValidateStep rejects it at load), but the logic is fragile and the column behavior on a stale/malformed step is wrong.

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
_Iteration: 2_
