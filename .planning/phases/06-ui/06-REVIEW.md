---
phase: 06-ui
reviewed: 2026-05-23T00:00:00Z
depth: standard
files_reviewed: 3
files_reviewed_list:
  - src/WinMouse.ahk
  - scripts/check-foundation.sh
  - docs/PHASE2-TEST-PROTOCOL.md
findings:
  critical: 3
  warning: 5
  info: 2
  total: 10
status: issues_found
---

# Phase 06: Code Review Report

**Reviewed:** 2026-05-23
**Depth:** standard
**Files Reviewed:** 3 (src/WinMouse.ahk, scripts/check-foundation.sh, docs/PHASE2-TEST-PROTOCOL.md)
**Status:** issues_found

## Summary

Phase 6 (UI) adds the MainGui surface, step builder, dry-run engine, tray
state machine, hooks-lost surface, capture-button editor-mode wrapper, and
ui.window persistence on top of the byte-frozen Phase 1–5 backend. The
static gate (checks 47–59) is well-anchored and the source structurally
satisfies every locked decision (D-01..D-31). The Phase-1..5 byte-stable
invariants are visibly preserved (Phase 1 md5 freeze, hook-handler token
discipline, Phase-4 dispatcher cluster signatures, Phase-5
ReportStepFailure body, WorkerTick envelope + Phase-6 enabled-skip line
adjacency to the D-12 abort gate).

However, several functional defects in the Phase-6-NEW code will defeat
the SC-10 a–h operator UAT and produce wrong-data outcomes the project
explicitly forbids ("a wrong click is worse than no click"). The most
serious are: (1) the capture button writes cursor coordinates into
region-WIDTH/HEIGHT fields, (2) the step-row Checked checkbox is never
wired back to `step["enabled"]`, and (3) the real-trigger failure
side-channel is half-implemented — `RecordStepFailure` is never called
from the worker path, only from the dry-run path, so the documented
SC-10g real-trigger row-highlight cannot occur. A separate cluster of
warnings concerns `Cfg` dot-access patterns that work on the initial
Object literal but break once cJson loads a real config (Cfg becomes a
Map).

`scripts/check-foundation.sh` and `docs/PHASE2-TEST-PROTOCOL.md` look
correct for their stated purpose (no defects flagged below).

## Critical Issues

### CR-01: Capture-button populates region W/H with cursor coordinates

**File:** `src/WinMouse.ahk:2382-2389`

**Issue:** In `WriteCapturedCoordToEditor`, the `"image.region.w"` arm
writes the captured cursor X (`cx`) into `EditRegionW`, and
`"image.region.h"` writes cursor Y (`cy`) into `EditRegionH`:

```ahk
case "image.region.w":
    try MainGui["EditRegionW"].Value := cx
case "image.region.h":
    try MainGui["EditRegionH"].Value := cy
```

`cx`/`cy` are absolute screen coordinates from `MouseGetPos`, NOT
dimensions. The operator's intent when focusing the W or H field and
pressing Capture is to capture an extent (e.g. the bottom-right corner
relative to the already-captured top-left, giving a width and height).
Writing the absolute cursor X into the W field produces a 4-digit
"width" like 1280 when the operator expected something like 200, and
the resulting region misses the template area entirely or covers the
wrong rectangle.

**Impact:** Image-step regions captured via the UI will be wrong on
nearly every authoring attempt; DispatchImage will fail at runtime
("not_found") or — worse — match in an unintended area. This directly
violates the project's "wrong click is worse than no click" invariant
(CLAUDE.md, 05-RESEARCH discipline). SC-10e and the SC-10h DPI
round-trip protocol step both assume a sensible W/H capture path.

**Fix:** Either reject region.w / region.h fields from the
capture-button (the most defensible v1 behavior — they are extents,
not screen coordinates), or capture relative-to-the-existing top-left.
Minimal fix that keeps the field reachable:

```ahk
case "image.region.w", "image.region.h":
    ; Region width/height are extents, not screen coordinates.
    ; Capture two corners: compute w/h from the cursor delta to
    ; the already-populated region.x/region.y.
    try {
        rx := Integer(MainGui["EditRegionX"].Value)
        ry := Integer(MainGui["EditRegionY"].Value)
        MainGui["EditRegionW"].Value := Max(1, cx - rx)
        MainGui["EditRegionH"].Value := Max(1, cy - ry)
    }
```

Or, simpler, refuse to capture into W/H entirely and surface a small
status-bar hint ("capture writes X/Y only; type W/H by hand"). Either
way, do NOT silently write absolute coordinates into a dimension field.

---

### CR-02: Step-row Checked checkbox is not wired to `step["enabled"]`

**File:** `src/WinMouse.ahk:1811-1812, 2466-2494, 2561-2595`

**Issue:** The step ListView is created with the row-prefix `Checked`
option and `StepLV.OnEvent("Click", OnStepLVClick)`, but `OnStepLVClick`
only populates editor controls based on the clicked row's `type` — it
never reads the row's checkbox state and writes it back to
`step["enabled"]`. `OnApplyStepClick` (the per-step "Apply" button)
similarly handles button/count/x/y/text/ms/path/etc. but does NOT
write `step["enabled"]` from any UI source. There is no
`OnEvent("ItemCheck", ...)` registration anywhere in the file.

**Impact:** STEP-02 enable/disable is the load-bearing v1 feature for
SC-10d. The visual checkbox toggles but the underlying model
(`UI["EditModel"]["steps"][n]["enabled"]`) never changes; Save writes
the original state to disk; `WorkerTick` and `OnDryRunClick` see the
unchanged value and never skip. SC-10d step 6 "Verify
`winmouse.config.json` now contains `"enabled": false` for the
disabled step" will FAIL.

The static gate (check 53) only verifies the `ValidateStep` Integer
probe SHAPE is present — it does not verify any UI write path exists,
so this defect passes the gate.

**Fix:** Wire `ItemCheck` on the step ListView and update the model:

```ahk
StepLV.OnEvent("ItemCheck", OnStepItemCheck)

OnStepItemCheck(LV, row, checked) {
    global UI
    if !(UI["EditModel"] is Map && UI["EditModel"].Has("steps")
         && UI["EditModel"]["steps"] is Array)
        return
    if (row < 1 || row > UI["EditModel"]["steps"].Length)
        return
    step := UI["EditModel"]["steps"][row]
    if !(step is Map)
        return
    step["enabled"] := checked ? 1 : 0     ; cJson BoolsAsInts := true
    UI["Dirty"] := true
}
```

Also confirm AHK v2 ListView fires `ItemCheck(LV, Row, Checked)` for
row-prefix checkbox toggles (per AHK v2 docs on ListView events);
adjust the parameter shape if the actual signature differs.

---

### CR-03: `RecordStepFailure` is never called from the real-trigger path

**File:** `src/WinMouse.ahk:1922-1963, 2313`

**Issue:** The Phase-6 comments (lines 1922-1936, 1953-1957) explicitly
document that `RecordStepFailure` must be invoked "from the Phase-6
dry-run failure branch AND from a Phase-6-level real-trigger wrapper",
and that the `OnStepFailureMonitor` SetTimer at 500 ms exists to
surface failures from REAL triggers (NOT dry-run). In practice
`RecordStepFailure` is called from exactly one place — the dry-run
catch arm at line 2313. The Phase-5 `ReportStepFailure` body
(line 1475) is byte-stable per the Phase-5 lock; it sets `A_IconTip`
and queues a `SetTimer(..., -1)` MsgBox but does NOT populate
`UI["LastFailure*"]`. No wrapper, hook, or post-DispatchImage call
site updates `UI["LastFailureIdx"]` from the WorkerTick path.

**Impact:** Real-trigger image-step failures will NOT highlight the
failed row in the editor — SC-10g's "Aborted" tray state still works
(set by `SetTrayState`), but the per-step row "X" glyph in the
editor only appears for dry-run failures. The protocol's expectation
that the editor surface "real failures" is silently broken. The
500 ms polling timer runs forever finding `UI["LastFailureIdx"] < 1`
and returning — wasted but harmless work.

**Fix:** Either (a) extend `ReportStepFailure` to call
`RecordStepFailure` (this would touch the byte-stable Phase-5
region — check 46 will refuse), or (b) introduce a Phase-6-level
wrapper around the worker dispatch path. Option (b) is what the
Phase-6 plan documents. Suggested location: inside `WorkerTick`'s
existing for-loop body, wrap `DispatchStep(step, idx)` in a try and
on catch / on State.Abort post-DispatchStep, call
`RecordStepFailure` with the current binding's name:

```ahk
; Inside WorkerTick for-loop, after DispatchStep returns OR throws:
try {
    DispatchStep(step, idx)
} catch as e {
    bname := (binding.Has("name")) ? String(binding["name"])
                                   : "<unnamed>"
    RecordStepFailure(idx, e.Message, bname)
    throw                       ; preserve existing failure flow
}
```

Note: this is a real edit to WorkerTick, but check 58's envelope
token list does NOT enumerate the loop body line-by-line — only
top-level envelope tokens — so the addition is gate-compatible.
Alternatively, add a parallel Phase-6 helper invoked from
DispatchImage's failure branch (touches Phase-5 region — gated; do
not pursue).

## Warnings

### WR-01: `OnSaveClick` commits in-memory BEFORE validation; failed validation leaves invalid binding in Cfg

**File:** `src/WinMouse.ahk:2191-2232, 2025-2039`

**Issue:** `OnSaveClick` calls `CommitEditModelToCfg()` at line 2199
BEFORE running `ClassifyAndValidate` + `ValidateStep` aggregation
(lines 2200-2215). `CommitEditModelToCfg` for a `"<new>"` binding
unconditionally appends `UI["EditModel"]` onto `Cfg.bindings` and
mutates `UI["CurrentBinding"]` to the new index. If the subsequent
validation finds errors and the function returns at line 2218, the
invalid binding is now part of `Cfg.bindings` permanently (in memory)
— no rollback.

**Impact:** A subsequent `MainGui_OnClose` auto-save (WR-04) would
silently persist the bad binding to disk. A next `OnSaveClick`
attempt re-runs validation across ALL bindings including the dud,
which may show the diagnostic again but only AFTER appending the
edit ANOTHER time (the binding now lives at two indices because
`"<new>"` was rewritten to an Integer by the first call — actually
the second commit goes to the integer index, overwriting itself, so
the duplicate-add is bounded to one occurrence). Either way, the
operator's invariant "validation failed -> nothing changed" is
violated.

**Fix:** Validate FIRST against a temp model, commit only on success:

```ahk
OnSaveClick(*) {
    global State, Cfg, UI
    if (State.Running) { ...existing modal... return }
    ; Validate the edit-in-progress IN ISOLATION, without committing.
    if (UI["EditModel"] is Map) {
        nm := (UI["EditModel"].Has("name"))
              ? String(UI["EditModel"]["name"]) : "<unnamed>"
        try {
            ClassifyAndValidate(UI["EditModel"], nm)
            if (UI["EditModel"].Has("steps")
                && UI["EditModel"]["steps"] is Array) {
                idx := 0
                for s in UI["EditModel"]["steps"] {
                    idx += 1
                    ValidateStep(s, nm, idx)
                }
            }
        } catch as e {
            MsgBox("Cannot save -- validation failed:`n- " e.Message,
                   "WinMouse -- Save", 0x10)
            return
        }
    }
    CommitEditModelToCfg()      ; only now mutate Cfg.bindings
    ; ...existing aggregation (now redundant for the edit, but still
    ; catches drift in the rest of Cfg.bindings from a hand-edited
    ; corrupt-preserve fallback)...
}
```

---

### WR-02: Phase-6-added `Cfg.bindings` / `Cfg.HasOwnProp` dot-access fails once cJson loads a real config

**File:** `src/WinMouse.ahk:2029-2036, 2046-2048, 2129, 2132, 2175, 2201, 2405-2415`

**Issue:** Phase 1 initializes `Cfg` as an Object literal
(line 159: `global Cfg := { version: 1, bindings: [] }`), which supports
`Cfg.bindings` dot access and `Cfg.HasOwnProp(...)`. However,
`lib/cJson.ahk` decodes JSON objects to AHK **Map** instances
(`fnGetMap := ObjPtr(Map)` at line 103 of cJson.ahk). After
`LoadConfig` succeeds (line 204: `Cfg := data`), `Cfg` becomes a Map.
Map does NOT have `HasOwnProp` and does NOT expose arbitrary keys as
properties — `Cfg.bindings` on a Map throws PropertyError, and
`Cfg.HasOwnProp("ui")` throws MethodError.

The Phase-6 new code uses these dot patterns extensively:
- Line 2029: `if !Cfg.HasOwnProp("bindings")`
- Line 2030: `Cfg.bindings := []`
- Line 2032: `Cfg.bindings.Push(UI["EditModel"])`
- Line 2046: `if !(Cfg.HasOwnProp("bindings") && Cfg.bindings is Array)`
- Lines 2129, 2132, 2175, 2201: `Cfg.bindings.Length` / `Cfg.bindings[row]` / `Cfg.bindings.RemoveAt(row)` / `for b in Cfg.bindings`
- Line 2405-2410: `if !Cfg.HasOwnProp("ui") / Cfg.ui := Map() / if !(Cfg.ui is Map)`

NOTE: pre-existing Phase 2/2.1 code (line 807 `for b in Cfg.bindings`)
has the same pattern, so this is partly an inherited issue. But Phase
6 adds many new dot-access call sites in code paths that ONLY exercise
under an UI-active scenario (which the operator UAT will exercise).

**Impact:** On a target with a populated `winmouse.config.json`, the
first call to `OpenMainGui` or `OnSaveClick` will throw at the first
`Cfg.HasOwnProp` / `Cfg.bindings` dot access — AHK v2 may surface this
as a modal error and the operation aborts. SC-10b "double-click a row
to edit" and SC-10a populate-ListView will both fail.

**Fix:** Use Map-style bracket access throughout the Phase-6 region
(and ideally everywhere — though the Phase-2 region is byte-locked).
Map-safe shape:

```ahk
if !(Cfg is Map && Cfg.Has("bindings"))
    Cfg["bindings"] := []         ; works whether Cfg is Map or Object;
                                  ; AHK Map's [] syntax is the safe form
; then `Cfg["bindings"].Push(...)`, `Cfg["bindings"].Length`, etc.
```

Verify on a real Windows build target before declaring Phase 6 done —
this defect is exactly the kind of "static-gate-green / runtime-broken"
problem 06-RESEARCH calls out for AHK v2 Map vs Object semantics
(Pitfall 1 — the `is Integer` / `is Boolean` cousin).

---

### WR-03: `OnHooksStateChange` modal-after-3-failures threshold is logically unreachable

**File:** `src/WinMouse.ahk:1904-1919`

**Issue:** `OnHooksStateChange` increments `UI["HooksLostStreak"]` only
in the `"HooksLost"` branch and resets it to 0 in the `"Armed"`
branch. The branch is selected by `HooksLostMonitor` based on
transitions of `State.HooksLost` (Phase-2 boolean). Any return to
Armed (i.e. any time `State.HooksLost` flips false) resets the streak
to 0. The threshold `if (UI["HooksLostStreak"] >= 3)` therefore only
fires if three consecutive HooksLost transitions happen without any
intervening Armed transition — but every HooksLost→Armed transition
in this design IS an Armed transition that resets the counter. The
modal (`ShowHooksLostModal`) is effectively dead code.

**Impact:** SC-10g step 11 ("If after 3 consecutive re-arm failures the
modal appears, verify the 'Global hooks could not be re-armed' modal
text + OK / Exit buttons (per D-21)") cannot be triggered through
normal operation.

**Fix:** Either (a) increment the streak inside `HooksLostMonitor`
each TICK while `State.HooksLost` remains true (so 3 consecutive 1 Hz
polls = 3 seconds of unrecovered loss), or (b) introduce a separate
"failed-rearm" counter in `Watchdog` that increments when the
defensive `InstallKeybdHook true, true` returns without changing the
HooksLost status. Option (a) is the smaller surgical change:

```ahk
HooksLostMonitor() {
    global State, UI, UI_HooksLostPrev
    if (State.HooksLost) {
        if !UI_HooksLostPrev
            OnHooksStateChange("HooksLost")  ; first transition
        UI["HooksLostStreak"] := UI["HooksLostStreak"] + 1
        if (UI["HooksLostStreak"] == 3)
            SetTimer(() => ShowHooksLostModal(), -1)
    } else if (UI_HooksLostPrev) {
        OnHooksStateChange("Armed")
        UI["HooksLostStreak"] := 0
    }
    UI_HooksLostPrev := State.HooksLost
}
```

Move the streak-increment OUT of `OnHooksStateChange` and remove the
`if (UI["HooksLostStreak"] >= 3)` arm there.

---

### WR-04: `MainGui_OnClose` auto-saves with no validation, persists invalid in-memory state

**File:** `src/WinMouse.ahk:2400-2420`

**Issue:** On every window close (X button, Alt+F4, etc.),
`MainGui_OnClose` unconditionally calls `try SaveConfig(CfgPath)` (line
2415) — bypassing `ClassifyAndValidate`, `ValidateStep`, the
duplicate-trigger soft-warn, and `TearDownAllHotkeys` +
`RegisterTriggers` re-arm. The save is wrapped in `try` so failures
are silent. If a prior `OnSaveClick` left invalid bindings in
`Cfg.bindings` (see WR-01), this close-save commits them to disk.

**Impact:** Two operator-visible surprises: (1) closing the window
unexpectedly modifies the config file's mtime; (2) malformed bindings
the operator thought were rejected by Save get persisted. On next
launch, `LoadConfig` calls `BackupCorrupt` only on parse failures —
the malformed-but-parseable bindings get loaded into memory, and at
`RegisterTriggers` time the aggregated MsgBox surfaces them again
("binding X already validated as bad on prior close"). The operator
has no clear path to a clean state without hand-editing JSON.

**Fix:** Save ONLY the `ui.window` block on close (not the whole
config), or skip the save entirely if `UI["Dirty"]` is false, or run
the same validation that `OnSaveClick` runs and abandon the
ui.window write if validation fails:

```ahk
MainGui_OnClose(GuiObj) {
    global State, Cfg, MainGui, CfgPath, UI
    if (!State.Running && WinExist("ahk_id " MainGui.Hwnd)) {
        ; Persist window geometry only if the user has NOT made
        ; uncommitted binding edits. UI.Dirty is set by every step/
        ; trigger mutation and cleared on a successful OnSaveClick.
        if (!UI["Dirty"]) {
            MainGui.GetPos &gx, &gy, &gw, &gh
            ; ... existing Cfg["ui"]["window"] write ...
            try SaveConfig(CfgPath)
        }
        ; if dirty, drop the ui.window update silently (or surface a
        ; "Discard changes?" YN modal -- operator's call).
    }
    GuiObj.Hide()
    return 1
}
```

---

### WR-05: `OnReloadConfig` does not reset the editor; stale `UI["EditModel"]` survives

**File:** `src/WinMouse.ahk:2235-2247`

**Issue:** `OnReloadConfig` calls `LoadConfig(CfgPath)` (which replaces
`Cfg` with a fresh Map from disk), tears down hotkeys, re-registers,
and repopulates the bindings ListView — but does NOT clear or refresh
`UI["EditModel"]`, `UI["CurrentBinding"]`, `UI["SelectedStep"]`, the
editor's NameEdit/ChkCtrl/ChkAlt/ChkShift/KeyDD controls, or the step
ListView. The editor continues to show fields from the
previously-edited binding, which now no longer exists in the reloaded
`Cfg.bindings` array (or exists at a different index).

**Impact:** If the operator clicks `Apply` or `Save` after a reload
while the stale editor state is visible, `CommitEditModelToCfg` would
either (a) push the stale binding as a NEW entry (`"<new>"` semantics)
duplicating what's on disk, or (b) overwrite an unrelated binding at
the stale `UI["CurrentBinding"]` integer index. Either is unexpected
data corruption.

**Fix:** Reset the edit state at the top of `OnReloadConfig`, mirroring
`OnCancelClick`:

```ahk
OnReloadConfig(*) {
    global State, UI, NameEdit, ChkCtrl, ChkAlt, ChkShift, KeyDD, StepLV
    if (State.Running) { ...existing modal... return }
    UI["EditModel"] := 0
    UI["CurrentBinding"] := 0
    UI["SelectedStep"] := 0
    UI["Dirty"] := false
    try NameEdit.Value := ""
    ChkCtrl.Value := 0
    ChkAlt.Value := 0
    ChkShift.Value := 0
    try KeyDD.Text := ""
    StepLV.Delete()
    LoadConfig(CfgPath)
    TearDownAllHotkeys()
    RegisterTriggers()
    RegisterCaptureKey()
    PopulateBindingsLV()
}
```

## Info

### IN-01: `OnDryRunClick` leaves `State.Job := "<dryrun>"` set; next WorkerTick spuriously cycles

**File:** `src/WinMouse.ahk:2293, 2327-2333`

**Issue:** Line 2293 sets `State.Job := "<dryrun>"` for the duration of
the dry-run. The `finally` block at lines 2327-2333 clears
`State.Running`, `UI["DryRunActive"]`, and `TriggerIndex["<dryrun>"]`,
but does NOT clear `State.Job`. The 25 ms `WorkerTick` SetTimer then
fires once with `State.Running == false && State.Job == "<dryrun>"`,
enters the worker body, finds `TriggerIndex.Has("<dryrun>")` is now
false (the finally deleted it), returns 0 from the lookup, hits the
defensive `if !(binding is Map ...)` early-return, and exits — but
not before flipping `State.Running := true`, draining `State.Job := 0`,
and running the finally (`ReleaseHeldModifiers_Stub` + `State.Running
:= false`). Harmless but a wasted cycle and a brief inversion of
`State.Running` ~25 ms after every dry-run.

**Fix:** Add `State.Job := 0` inside the `finally` block:

```ahk
} finally {
    ReleaseHeldModifiers()
    State.Running := false
    State.Job := 0                   ; clear the dry-run marker
    UI["DryRunActive"] := false
    try TriggerIndex.Delete("<dryrun>")
    SetTrayState("Armed")
}
```

---

### IN-02: `SetTrayState` switch has no default arm; unknown state silently desyncs icon and tooltip

**File:** `src/WinMouse.ahk:1872-1891`

**Issue:** The switch over `state` at lines 1876-1889 handles the 4
documented states (Armed/Running/Aborted/HooksLost). An unexpected
value — typo, future state name, or an in-development bug — falls
through with no icon update and no tooltip change, BUT line 1890 still
records `UI["PreviousTrayState"] := state`. On the next call with the
correct state, the `if (UI["PreviousTrayState"] == state) return`
short-circuit at line 1874 fires falsely if the typo happens to match
the next intended call, leaving the tray icon stuck on a stale image.

**Fix:** Either reject unknown states with no-op (do not update
`PreviousTrayState`), or default to "Armed":

```ahk
SetTrayState(state) {
    global UI
    if (UI["PreviousTrayState"] == state)
        return
    switch state {
        case "Armed":     ...
        case "Running":   ...
        case "Aborted":   ...
        case "HooksLost": ...
        default:
            ; Unknown state -- do NOT advance PreviousTrayState so a
            ; subsequent correct call still fires the icon swap.
            return
    }
    UI["PreviousTrayState"] := state    ; only on a recognized state
}
```

---

_Reviewed: 2026-05-23_
_Reviewer: Claude (gsd-code-reviewer)_
_Depth: standard_
