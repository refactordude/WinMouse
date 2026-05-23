# Phase 6: UI - Context

**Gathered:** 2026-05-23
**Status:** Ready for planning

<domain>
## Phase Boundary

Build the tray + popup management window + step-builder UI as a PURE
CONSUMER of the stable model (Phase 1 config store), engine (Phase 4
WorkerTick + DispatchStep), and image-click (Phase 5 DispatchImage) —
so UI-thread logic NEVER leaks into the hook/worker contracts.
Phase 6 is the closing phase of v1; ships the tester-facing surface
that the rest of the project exists to enable.

Covers requirements: **BIND-01** (view list), **BIND-02** (add),
**BIND-03** (edit), **BIND-04** (delete), **BIND-05** (name/label),
**BIND-06** (duplicate-trigger warn or reject), **BIND-07** (system
tray + popup window), **STEP-01** (ordered step builder: add/insert/
delete/move), **STEP-02** (enable/disable steps without deleting),
**STEP-03** (dry-run from editor), **UI-01** (tray icon/tooltip
indicates running state).

SC-1..SC-5 of the phase goal map to:
- SC-1 (tray + popup + bindings CRUD + persist) → tray menu via
  AHK `A_TrayMenu` + `Gui` window + `RegisterTriggers` re-run on
  `Save` + atomic `MoveFileExW` config write (Phase 1 inheritance).
- SC-2 (step builder + enable/disable + skip-at-runtime) → step
  ListView in editor panel + `step["enabled"]: bool` optional field
  (additive schema) + WorkerTick/DispatchStep skips disabled steps.
- SC-3 (duplicate-trigger warn/reject) → soft-warn modal on `Save`
  (BIND-06 takes "warn OR reject"; soft-warn is the elected route).
- SC-4 (dry-run from editor + failure step+reason) → `Dry Run` button
  invokes WorkerTick inline (same code path as a real trigger); real-
  time per-step status in step ListView; failed step row highlighted
  red + reason in status bar.
- SC-5 (tray icon/tooltip indicates running + aborted + hooks-lost)
  → 4-state tray icon swap (Armed / Running / Aborted / Hooks Lost)
  with matching tooltip text.

In scope: single top-level `Gui` window with bindings ListView +
right-side editor panel (step list + step editor + trigger entry
+ Save/Dry-Run/Capture buttons); tray menu (Open/Reload/Exit) with
left-click toggle, right-click menu, double-click = left-click;
4-state tray icon swap; capture-button integration with Phase-5
CaptureCoord; `step["enabled"]: bool` schema extension (Phase-4
ValidateStep gains optional Boolean probe); `ui.window` top-level
schema extension (window position persistence); Phase-5
ReportStepFailure highlights the failed step in the editor when
the failed binding is open; "hooks lost" tray-icon swap + modal
after 3 consecutive watchdog re-arm failures; static gate checks
≥47 via `p6_red` substrate → `fail()` finalize; SC-10 a-h extension
to `docs/PHASE2-TEST-PROTOCOL.md` IN PLACE.

Out of this phase: recording live mouse/keyboard actions (PROJECT.md
Out of Scope); arm/disarm master toggle (PROJECT.md Out of Scope);
in-app screen-region snipping tool to capture templates by drawing
a rectangle (PROJECT.md Out of Scope; user-supplied PNG only in v1);
repeat-N / loop-until-stopped run modes (PROJECT.md Out of Scope);
per-monitor DPI awareness (Phase 5 D-05 inheritance — process-wide
SetProcessDPIAware only); a "press a key or key combination" step
type in Phase 6 (Phase 4 D-02 locks v1 to click/type/wait/image —
no `keypress` step added by the UI either); cross-platform port;
config schema migration tooling (Phase 6 schema additions are
backward-compatible additive only).

</domain>

<decisions>
## Implementation Decisions

> **NOTE (post-research correction, 2026-05-23):** Three decisions
> below carry AHK/cJson API corrections from `06-RESEARCH.md` that
> the planner MUST honor (these are AHK API constraints, NOT
> preferences). D-16 was additionally REVISED post-research to lock
> the failed-step editor-highlight implementation path (polling
> SetTimer + UI side-channel preserving Phase-5 byte-stability per
> M12); D-31 captures that lock formally. D-32 locks the ui.window
> persistence location (Phase-6 region, NOT inside the Phase-1
> byte-frozen LoadConfig/SaveConfig). D-33 locks the placeholder
> .ico files committed alongside the source for build reproducibility:
>
> 1. **D-11 / D-24 `step["enabled"]` Boolean probe:** cJson defaults
>    to `BoolsAsInts := true` (lib/cJson.ahk:47-53), so JSON `true`/
>    `false` decode to AHK `Integer 1`/`0`. The validator probe is
>    `step["enabled"] is Integer && (val == 0 || val == 1)`, NOT
>    `is Boolean`. Worker skip condition is `step["enabled"] == 0`
>    (or `!step["enabled"]`).
>
> 2. **D-06 step ListView checkbox column:** AHK v2 ListView
>    inherits SysListView32 and supports CHECKBOXES ONLY as a
>    row-prefix (left of the row), not as a per-column control. The
>    actual column set is therefore `#` / `Type` / `Summary` with
>    `Checked` listed as a row-prefix option on the ListView. The
>    Enabled status visualizes as a checked row prefix + the
>    greyed-out row styling for disabled rows.
>
> Both corrections are picked up by Plan 06-02 verbatim; check 53
> + check 54 anchors (D-22) reflect the corrected probe shape.

### Window Architecture & Bindings List (GA-1)
- **D-01: Single top-level `Gui` window + tray icon click to open.**
  AHK v2 `Gui` window; closes back to tray on `X` (window not
  destroyed — survives across multiple openings). Tray icon
  left-click toggles open/closed; right-click shows context menu;
  double-click = left-click. Window is hidden at startup (operator
  opens explicitly via tray).
- **D-02: Bindings ListView columns — `#` (1-based) / `Trigger`
  (computed e.g. "Ctrl+Numpad1") / `Name` (BIND-05) / `Steps`
  (count) / `Enabled` (✓ when binding has ≥1 enabled step, else
  shown as "—").** AHK v2 ListView control; sortable by column
  click; row selection persistent across operations.
- **D-03: List interactions — `Double-click row` opens the
  binding in the editor panel; `Enter` on selected row = same;
  right-click row → context menu (`Edit`/`Duplicate`/`Delete`);
  buttons below list: `Add New`, `Edit`, `Delete`.** No edit-in-
  place in the ListView (AHK v2 ListView limitation; complex).
- **D-04: `Add New` flow — lazy-write.** Clicking `Add New`
  creates an empty binding in the in-memory edit model with
  focus in the editor panel (default name "New binding", no
  trigger set, no steps). Binding is NOT persisted to
  `winmouse.config.json` until the operator clicks `Save`
  (which also re-runs `RegisterTriggers` per D-21). `Cancel`
  discards the new binding cleanly.
- **D-05: Window dimensions / DPI / position persistence —
  fixed minimum size 800×600; resizable; honors process-wide
  `SetProcessDPIAware` from Phase 0/1 (no per-monitor DPI);
  window position + size persisted to `winmouse.config.json`
  in a `ui.window: {x:INT, y:INT, w:INT, h:INT}` block
  (additive backward-compatible schema; missing = use
  800×600 centered).** On window-close, save the position
  via the Phase-1 atomic write (single-flight: position-save
  is dropped, not retried, if a sequence is running).

### Step Builder + Dry-Run (GA-2)
- **D-06: Step list layout — vertical ListView in editor
  right-side panel.** Columns: `#` (1-based, in-binding order)
  / `Enabled` (checkbox column; default `true`) / `Type`
  (click / type / wait / image) / `Summary` (human-readable
  one-line — e.g. `Left click at (100,200)`, `Type 'hello'`,
  `Wait 500ms`, `Image: notepad-file.png`).
- **D-07: Step add/insert/delete/move buttons (STEP-01).**
  Below the step ListView:
  - `Add` — append a new step (default type `wait` with `ms:0`;
    operator changes type via the right-panel editor).
  - `Insert ↑` — insert a new step ABOVE the selected row.
  - `Delete` — remove the selected step.
  - `Move ↑` — swap with previous step.
  - `Move ↓` — swap with next step.
  Keyboard shortcuts: `Ctrl+↑`/`Ctrl+↓` = `Move ↑/↓`;
  `Insert` key = `Insert ↑`; `Delete` key = `Delete`.
  No drag-and-drop reorder in v1 (AHK v2 ListView reorder
  via drag is fragile).
- **D-08: Per-step editor — same window, right-side panel.**
  Selecting a step in the step ListView populates the right
  panel with type-specific fields:
  - `click`: `button` (radio: left/right/middle), `count`
    (radio: 1/2), `x` + `y` (Edit controls) + a `Capture`
    button (D-09).
  - `type`: `text` (multi-line Edit; UTF-8).
  - `wait`: `ms` (Edit; numeric).
  - `image`: `path` (Edit + `Browse` button), `tolerance`
    (Edit; default 0.00001), `region` (toggle: full-desktop
    vs `{x,y,w,h}` Edit fields + `Capture Region` button),
    `wait_ms` (Edit; default 0), `anchor` (radio: center /
    topleft).
  An `Apply` button writes the per-step changes back into the
  in-memory binding's `steps` array. Lazy-write: not persisted
  to disk until `Save`. Switching to a different step without
  `Apply` discards the unsaved per-step changes (with a
  modal warn if dirty).
- **D-09: Capture integration — `Capture` button next to
  coordinate fields.** Clicking it (a) saves the current
  editor state to the in-memory model, (b) hides the editor
  window (NOT minimizes — `Gui.Hide` so the operator sees
  the underlying target without WinMouse capturing focus),
  (c) fires the Phase-5 `CaptureCoord` MouseGetPos+MsgBox
  flow but in a "capture-back-to-editor" mode: after the
  operator dismisses the X/Y MsgBox (or clicks a `Use`
  button), the captured X/Y is written into the focused
  field of the editor and the editor window is re-shown.
  - For `image` step `region`: two-stage capture (first
    `x,y`, then `w,h` from a second coord) OR a future
    rubber-band region tool (deferred to v2 — operator
    captures two coords manually in v1).
  - The global `Ctrl+Shift+NumpadDot` capture-key (Phase-5
    D-13) still works outside the editor for hand-copy
    workflow (legacy users).
- **D-10: Dry-run (STEP-03) — `Dry Run` button invokes
  `WorkerTick` inline on the binding-being-edited.** Same
  code path as a real trigger (off-hook, via the same
  `for idx, step in binding["steps"]` loop). Differences:
  - The trigger source is the editor button, not a hotkey
    swallow.
  - Real-time UI feedback: each step's `#` row in the step
    ListView is updated as the worker reaches it
    (`⏳` Running → `✓` Pass / `✗` Fail).
  - On failure, the failed step row turns red, the failure
    reason appears in a status bar below the step list
    (mirrors Phase-5 ReportStepFailure payload — same
    Tier-1 information without the tray-tooltip change for
    dry-run; the queued MsgBox IS shown on dry-run
    failure for richer visibility).
  - Panic key still aborts (worker uses the same
    `State.Abort` flag; the dry-run loop polls it just
    like a real trigger).
  - Single-flight gate still applies — `Dry Run` is
    rejected (modal toast) if a real sequence is currently
    running.
- **D-11: Step enable/disable (STEP-02) — `Enabled`
  checkbox column in step ListView (per-step).** Stored
  as `step["enabled"]: Boolean` in JSON (optional;
  default `true` — backward-compatible with Phase-4
  schema). WorkerTick (or DispatchStep) skips a step
  where `step.Has("enabled") && step["enabled"] == false`.
  Disabled steps render greyed-out in the step ListView
  (visible, but not run). Phase-4 `ValidateStep` gains
  one optional probe: `step["enabled"] is Boolean` (per
  D-23 schema extension).

### Trigger Entry + Tray + Running Indicator (GA-3)
- **D-12: Trigger entry UI — three modifier checkboxes
  (`Ctrl` / `Alt` / `Shift`) + key dropdown.** Key
  dropdown includes Numpad0-9, NumpadDot, NumpadEnter,
  A-Z, F1-F24, top-row 0-9 (matches Phase 2.1
  ClassifyAndValidate accepted set). NO Windows-key
  modifier in v1. Live validation:
  - Computes the trigger string preview live (e.g.
    "Ctrl+Numpad1" or "Ctrl+Alt+F").
  - Shows green checkmark + computed string when valid
    per Phase-2.1 rules: numpad key needs ≥1 modifier
    (relaxed from Phase 2 exactly-one); general key
    needs ≥2 of Ctrl/Alt/Shift; zero modifiers rejected.
  - Shows red ✗ + diagnostic otherwise.
  Server-side `ClassifyAndValidate` (Phase 2.1) stays
  the gate at `Save` time — the UI does a parallel
  cheap check for fast feedback; ClassifyAndValidate is
  the source of truth.
- **D-13: Duplicate-trigger handling (BIND-06) — soft-warn
  modal on `Save`.** "Binding '<other_name>' already uses
  Ctrl+Numpad1. Save anyway?" with `Save Anyway` /
  `Cancel` buttons. NOT a hard block — operator may
  genuinely want to test conflict behavior. The Phase-2
  Hotkey-register call (in `RegisterTriggers`) will
  surface its own diagnostic if AHK rejects the duplicate
  registration; soft-warn at `Save` gives early heads-up.
- **D-14: Tray menu items — `Open WinMouse` (default;
  also fires on left-click), `Reload Config`, `Exit`.**
  - Left-click toggles open/closed.
  - Right-click shows context menu.
  - Double-click = left-click (synonym).
  - `Reload Config` is a manual re-read of
    `winmouse.config.json` from disk + re-run
    `RegisterTriggers` (covers the "operator hand-
    edited config while WinMouse was running" case;
    same code path as Save's tear-down/re-register
    per D-21).
  - `Exit` quits WinMouse cleanly (releases hotkeys,
    saves window position if any, then `ExitApp`).
- **D-15: Tray icon — FOUR states + matching tooltip text
  (UI-01).**
  - `Armed` (default): default icon, tooltip "WinMouse
    — armed".
  - `Running`: visually distinct icon (recoloured or
    badge added), tooltip "WinMouse — running step
    N/M" where N/M = current step index / total in
    the active binding.
  - `Aborted`: error-tinted icon, tooltip "WinMouse —
    last sequence aborted (<reason>) — press hotkey to
    re-arm" (auto-resets to `Armed` on next trigger).
  - `Hooks Lost`: warning-tinted icon, tooltip
    "WinMouse — hooks dropped, watchdog re-arming"
    (auto-resets to `Armed` on successful re-arm).
  Three icon files vendored alongside the .exe: the
  Armed/Running/Aborted/HooksLost icons are derived
  from a single base PNG with overlays (operator-
  authored at build time; build.bat embeds via
  Ahk2Exe). NOT changed in source — the state-swap
  helper calls `TraySetIcon` with the icon-file path.
- **D-16: Failed-step highlight from a real trigger (not
  dry-run) (RESOLVED post-research, 2026-05-23).** The
  Phase-5 `ReportStepFailure` two-tier surface (A_IconTip
  + queued MsgBox) is PRESERVED. Phase 6 ADDS: IF the
  editor window is OPEN AND the failed binding is the one
  being edited, ALSO highlight the failed step row in the
  editor's step ListView (red row + reason in status bar
  — same shape as the dry-run failure UX, but the queued
  MsgBox still fires for parity with non-editor cases).
  The highlight persists until the operator opens a
  different binding or closes the editor.
  
  **Implementation path (RESEARCH §Open Q2 RESOLVED):**
  - A polling-based `OnStepFailureMonitor()` registered
    as a `SetTimer(..., 500)` 500 ms callback (started at
    MainGui creation, alongside `HooksLostMonitor`).
  - The monitor reads `UI.LastFailureIdx` (-1 = no recent
    failure; ≥1 = step index that failed), `UI.LastFailureReason`,
    and `UI.LastFailureBindingName`.
  - When `UI.LastFailureIdx >= 1` AND MainGui is visible
    AND the editor is showing the binding named
    `UI.LastFailureBindingName`: set the failed step row's
    text color to red via `SetStepRowStatus(idx, "failed")`
    (extends the existing dry-run failure helper); set a
    status bar text to "Step <idx> failed: <reason>";
    reset `UI.LastFailureIdx := -1` so the highlight fires
    once per failure.
  - **Side-channel write path (Phase-5 byte-stable):** the
    Phase-6 region adds a small helper
    `RecordStepFailure(idx, reason, bindingName)` that
    writes to `UI.LastFailure*`. It is invoked from the
    Phase-6 dry-run handler's failure branch directly (the
    Phase-5 region stays byte-stable; the existing Phase-5
    `ReportStepFailure` body is NOT modified). For real
    (non-dry-run) triggers, the side-channel write is
    invoked from a Phase-6-level helper that wraps the
    existing Phase-5 dispatcher cluster failure path via
    a SetTimer poll on `State.Abort` / the worker's last
    failure-payload exposure. Whichever path keeps the
    Phase-5 region byte-stable (check 38-45 + check 46 +
    new check 58) is the executor's choice; the polling
    monitor + UI side-channel preserves M12 (Phase-5
    byte-stability) by construction.
  - Static gate check 59 (NEW, Plan 06-01 substrate;
    finalized Plan 06-03) anchors to: `OnStepFailureMonitor`
    function defined + `SetTimer(OnStepFailureMonitor` /
    `SetTimer OnStepFailureMonitor` 500 ms registration +
    `UI.LastFailureIdx` + `UI.LastFailureReason` +
    `UI.LastFailureBindingName` + `RecordStepFailure`
    helper defined.

### Persistence, Reload, Hooks-Lost (GA-4)
- **D-17: Save semantics — `Save` writes via Phase-1
  atomic `MoveFileExW` path.** From the binding-editor:
  `Save` commits the binding-being-edited to the
  in-memory `Cfg`, then atomically rewrites the entire
  `winmouse.config.json`. From the list view: `Save All`
  (button in list view) commits all in-memory edits.
  Single-flight gate: save is REJECTED (modal toast
  "Cannot save while a sequence is running. Press panic
  or wait, then retry.") while `State.Running` is true.
  Lazy-write is preserved (no auto-save on every
  keystroke — Phase 1 stance).
- **D-18: Save validation gate — pre-write.** Before the
  atomic write, the new config is validated:
  - Re-run `ClassifyAndValidate` on every binding's
    trigger (Phase 2.1 — produces aggregated `bad .=`
    string if any binding is invalid).
  - Re-run `ValidateStep` on every step including the
    new optional `enabled` Boolean probe (Phase 4 /
    Phase 5).
  - If ANY validation fails: SHOW a modal listing every
    failure (binding name + step index + reason); abort
    the save — the on-disk config + the live armed
    config are both UNCHANGED.
- **D-19: Reload semantics on Save (tear-down + re-
  register).** After the atomic write succeeds, Phase 6
  tears down the existing hotkey registrations via
  `Hotkey "<trigger>", "Off"` (or `HotkeyOff` per AHK
  v2 idiom) for every previously-registered trigger,
  then re-runs `RegisterTriggers` (which re-registers
  every binding's trigger per Phase 2.1 logic) and
  `RegisterCaptureKey` (Phase 5 capture-key re-
  register). NO mid-sequence reload (Phase 4 D-18 /
  Phase 5 D-26 invariant preserved — single-flight
  gate blocks save during a run).
- **D-20: `Reload Config` tray menu item — manual
  re-read.** Triggers the same tear-down + re-register
  flow as `Save`, but the source is `winmouse.config.
  json` re-read from disk (not the editor's in-memory
  model). Use case: operator hand-edited the JSON
  outside WinMouse and wants to pick up changes
  without restarting. Single-flight gate applies.
- **D-21: Hooks-lost surfacing.** Phase-2 `State.
  HooksLost` watchdog already re-arms hooks defensively.
  Phase 6 ADDS:
  - Watchdog state change Armed → HooksLost: tray
    icon switches to `Hooks Lost` state (D-15) + tooltip
    updated.
  - Successful re-arm: tray switches back to `Armed`.
  - If watchdog detects 3 CONSECUTIVE re-arm failures
    (configurable threshold; default 3): show a modal
    "Global hooks could not be re-armed. Restart
    WinMouse or check for input-blocking software."
    with `OK` / `Exit` buttons. The watchdog stops
    retrying after this modal (operator decides);
    modal dismiss returns to `Hooks Lost` tray state.
  - Phase-2 watchdog body is BYTE-STABLE — Phase 6
    adds a callback hook from the watchdog into a
    `OnHooksStateChange(newState)` UI helper, not a
    modification of the watchdog itself.

### Static Gate & Operator Protocol
- **D-22: Static gate `scripts/check-foundation.sh`
  extends with Phase-6 checks numbered ≥ 47.** Mirrors
  Plan-02-01 / 02.1-01 / 03-01 / 04-01 / 05-01 "wave-0
  substrate" precedent: introduce checks as
  EXPECTED-RED via a `p6_red` counter on the substrate
  plan, flip to `fail()` and REMOVE the `p6_red`
  mechanism on the finalize plan (per Plan-02-03 /
  02.1-03 / 03-03 / 04-03 / 05-03 finalize discipline).
  Anchor every check to executable AHK lines (Gui
  defined, ListView columns set, tray menu callbacks
  wired, capture-button handler defined, dry-run
  handler defined, state-icon swap calls present,
  save handler calls RegisterTriggers, step["enabled"]
  probe in ValidateStep, ui.window read/write paths).
  Suggested coverage (10-12 checks, planner refines):
  - check 47: `MainGui` (or whatever the Gui object is
    named) defined; `Gui.Add("ListView", ...)` called
    with the D-02 columns
  - check 48: tray menu wired — `A_TrayMenu` add
    `Open WinMouse` / `Reload Config` / `Exit`
  - check 49: tray icon state-swap helper defined
    (`SetTrayState("Armed"|"Running"|"Aborted"|"HooksLost")`
    or equivalent); call sites in WorkerTick + watchdog
  - check 50: step ListView columns `#`/`Enabled`/`Type`/
    `Summary` (D-06)
  - check 51: `DryRun` handler defined; calls
    `WorkerTick`-equivalent path
  - check 52: `Save` handler defined; calls
    `RegisterTriggers` + atomic write
  - check 53: `ValidateStep` accepts new optional
    `step["enabled"] is Boolean` probe
  - check 54: `WorkerTick`/`DispatchStep` skips
    `step["enabled"] == false`
  - check 55: capture-button handler defined; invokes
    Phase-5 `CaptureCoord` path
  - check 56: `ui.window` read/write paths in
    `LoadConfig`/`SaveConfig`
  - check 57: `OnHooksStateChange` UI callback wired
    into watchdog
  - check 58 (defence-in-depth): WorkerTick envelope
    BYTE-STABLE (Phase-4 D-13 + Phase-5 narrow
    `for idx, step` extension preserved; the only
    addition in Phase 6 is the `enabled` skip
    condition INSIDE the for-loop, not in the
    envelope).
  Discretion on exact check count + the existential /
  md5 / token-shape pattern per check.
- **D-23: Operator protocol extends `docs/PHASE2-TEST-
  PROTOCOL.md` IN PLACE with SC-10 a-h.** Mirrors Plan
  03-01 / 04-01 / 05-01 "extend in place" lock. NO
  `PHASE6-TEST-PROTOCOL.md` file. SC-10 scenarios:
  - **SC-10a** (BIND-07 tray + window open): left-click
    tray; window opens; shows bindings list; close →
    minimizes to tray.
  - **SC-10b** (BIND-01..05 CRUD): add binding via UI
    + save + verify it fires (trigger the new hotkey);
    edit binding (rename + change trigger) + save +
    verify; delete binding + verify hotkey no longer
    fires.
  - **SC-10c** (BIND-06 duplicate warn): create two
    bindings with the same trigger; verify soft-warn
    modal on second save; save-anyway path works;
    cancel path leaves first binding intact.
  - **SC-10d** (STEP-01/02 step builder): add steps
    via Add/Insert/Move buttons; toggle Enabled
    checkbox; save; verify run-time behavior (disabled
    steps skipped).
  - **SC-10e** (capture-button auto-fill): in click
    step editor click `Capture`; move cursor; press
    capture key OR click `Use`; X/Y populated in
    editor fields; save + dry-run + verify cursor
    lands at captured X/Y.
  - **SC-10f** (STEP-03 dry-run): dry-run a happy-path
    binding; observe per-step ⏳→✓ progress; dry-run a
    failing binding (e.g. image step with missing
    PNG); verify failed step highlights red + reason
    in status bar; panic during a dry-run wait;
    verify abort within ≤50 ms.
  - **SC-10g** (UI-01 tray states): trigger a multi-
    step binding; verify tray switches Armed →
    Running → Armed; trigger an aborting binding;
    verify Armed → Running → Aborted → (auto)
    Armed on next trigger; simulate hooks-lost
    (kill hooks via a known method or use the
    watchdog's test hook if present); verify
    HooksLost state + recovery.
  - **SC-10h** (window position + DPI sanity): open
    window; move and resize; close; reopen;
    verify position + size restored; sanity-check
    coordinate-capture round-trip still lands
    correctly at target DPI (SC-9f round-trip
    extends to the in-UI capture).
  SC-1..SC-9 stay byte-prose-stable (Plan 04-01 /
  03-01 / 05-01 precedent diff-check).

### Schema Additions (backward-compatible additive only)
- **D-24: New optional fields in `winmouse.config.json`:**
  - `step["enabled"]: Boolean` (optional, default
    `true`) — STEP-02. Validated in Phase-4 ValidateStep
    (additive probe).
  - Top-level `ui: {window: {x:INT, y:INT, w:INT, h:INT}}`
    (optional) — window position/size persistence.
    Validated minimally (`x`/`y` ∈ Integer, `w`/`h`
    Integer > 0) at load time; missing `ui` block uses
    defaults (800×600 centered on primary monitor).
  - `binding["name"]: String` already exists from
    Phase 2.1 — Phase 6 only consumes/edits it.
  - NO schema version bump; cJson decoded Boolean
    type behavior verified in Phase 4 D-04 / RESEARCH.
- **D-25: Schema migration policy.** Phase 6 reads
  every legacy config (Phase 0 through Phase 5) as
  valid — missing fields use the documented defaults.
  Phase 6 WRITES configs include all optional fields
  set explicitly (so future tooling can introspect
  them); reading a Phase-6-written config from a
  Phase-5 build still works (extra fields are
  ignored by Phase-5 logic, which doesn't read
  `enabled` or `ui` — verified via the cJson Map
  iteration shape).

### Cross-Cutting Discipline (additive only)
- **D-26: WorkerTick body stays byte-stable** from the
  Phase-5 narrow `for idx, step` extension (per Phase-4
  D-13 + Phase-5 D-24 carve-out). Phase 6 adds ONE
  line inside the for-loop: an `enabled` skip check
  before the existing pre-step abort gate
  (`if (step.Has("enabled") && step["enabled"] ==
  false) continue`). Check 58 + check 35 (D-12
  pre-step abort gate adjacency from Phase 4)
  both stay satisfied — the `continue` line lands
  ABOVE the existing `if (State.Abort) { break }`
  line, leaving the State.Abort↔DispatchStep
  adjacency unchanged.
- **D-27: Phase-1 region byte-frozen md5
  `9268f2bf9db99dc28534cb4b6dc83a7d` (lines 1-295)
  PRESERVED.** New UI helpers + Gui definitions land
  in a new "Phase 6 region" BELOW the Phase-5 region.
- **D-28: Phase-2 hook handlers + Phase-3 chokepoints
  + Phase-4 dispatcher cluster + Phase-5 helpers all
  BYTE-STABLE.** Phase 6 is a pure consumer of these
  layers — calls them, never modifies them. Check 17/25/
  30/46 (token-clean + envelope) all continue to pass.
- **D-29: `build.bat` UNCHANGED.** No new `#Include`
  is required — AHK v2 `Gui` + tray + `A_TrayMenu`
  are language built-ins. The 4 tray icon files are
  resource includes via `;@Ahk2Exe-AddResource`
  directives in `src/WinMouse.ahk` (or alongside);
  not a separate `#Include`. Check 38 (#Include count
  == 2) preserved.
- **D-30: `lib/cJson.ahk` UNCHANGED. `lib/FindText.ahk`
  UNCHANGED.** Both libraries are vendored verbatim
  (Phase 1 / Phase 5); Phase 6 calls into them, never
  edits them.

### Post-Research Locks (added 2026-05-23 from plan-checker)

- **D-31: Failed-step editor highlight implementation
  path locked (RESOLVED post-research; pairs with D-16).**
  See D-16 for the full implementation contract. The
  locked path is: polling `OnStepFailureMonitor()`
  SetTimer at 500 ms + Phase-6-scope `UI.LastFailureIdx`
  / `UI.LastFailureReason` / `UI.LastFailureBindingName`
  side-channel + Phase-6 `RecordStepFailure(idx, reason,
  bindingName)` helper. The Phase-5 `ReportStepFailure`
  function body STAYS BYTE-STABLE (Phase-5 region M12 +
  check 38-45 + check 46 preserved). New static gate
  check 59 anchors the implementation per the D-16
  acceptance criteria.

- **D-32: `ui.window` persistence location LOCKED
  (RESOLVED post-research; pairs with D-05 + D-24).**
  The `ui.window` read AND write both land in the new
  Phase-6 region (Plan 06-02 source), NOT inside the
  Phase-1 byte-frozen LoadConfig (line 180-205) or
  SaveConfig (line 248-295) bodies. The read happens in
  `OpenMainGui()` (reads `Cfg["ui"]["window"]` with
  defensive guards before `MainGui.Show`); the write
  happens in `MainGui_OnClose()` (writes `Cfg["ui"]["window"]`
  via `MainGui.GetPos` then calls `SaveConfig(CfgPath)`
  transitively). This preserves the Phase-1 byte-frozen
  region md5 9268f2bf9db99dc28534cb4b6dc83a7d (lines
  1-295) WITHOUT requiring a re-freeze. Static gate
  check 56 is location-agnostic — it matches
  `Cfg["ui"]["window"]` tokens anywhere in source.

- **D-33: Placeholder `.ico` files committed to the repo
  at `icons/winmouse-{armed,running,aborted,hookslost}.ico`
  (LOCKED post-research; pairs with D-15 + D-29).** A new
  Task 3 in Plan 06-01 generates 4 placeholder .ico files
  (single-color or public-domain) so the Ahk2Exe build
  is reproducible from a clean checkout AND so SC-10g
  visual-state verification has a baseline. Operator may
  replace them with branded icons at any time without a
  source edit (the resource IDs 10/11/12/13 + the
  `;@Ahk2Exe-AddResource` directive paths are stable).
  The placeholders are byte-stable artifacts committed
  alongside the source; their md5s are documented in the
  Plan 06-01 SUMMARY for downstream md5-freeze enforcement
  (operator's discretion — not a static gate check in v1).

</decisions>

<canonical_refs>
## Canonical References

**Downstream agents MUST read these before planning or implementing.**

### Project-level
- `CLAUDE.md` — Stack mandate. **Phase 6 reads the
  "Supporting Libraries" + "Tech Stack" sections** for
  built-in `Gui` + `A_TrayMenu` + `TraySetIcon`/`TraySetTip`
  guidance (no external GUI toolkit; AHK v2 native).
- `.planning/PROJECT.md` — "Tray app + popup window to
  manage bindings" Active Requirements item is what
  Phase 6 delivers; "recording live actions" + "arm/
  disarm toggle" + "in-app snipping tool" Out of Scope
  items are FORBIDDEN.
- `.planning/REQUIREMENTS.md` — BIND-01..07 + STEP-01..03
  + UI-01 verbatim (single source of requirement-ID
  truth for the planner's `requirements_addressed` field).

### Phase 6 immediate inputs
- `.planning/ROADMAP.md` §Phase 6 — phase goal + SC-1..SC-5
  exact text. **UI hint: yes** (the only roadmap entry so
  flagged).
- `.planning/REQUIREMENTS.md` STEP-02 (`enabled` flag) +
  STEP-03 (`dry-run`) + UI-01 (`tray running indicator`)
  in particular.

### Prior-phase contracts Phase 6 inherits (locked, do NOT re-decide)
- `.planning/phases/01-foundation/01-CONTEXT.md` — atomic
  config write via `MoveFileExW` (D-17 save inherits);
  `A_ScriptDir`-anchored config path; corrupt-preserve;
  lazy-write (D-04 + D-17 inherit).
- `.planning/phases/02-hook-engine/02-CONTEXT.md` —
  `State.Running` single-flight gate (D-10 dry-run +
  D-17 save inherit); `State.HooksLost` watchdog
  (D-21 hooks-lost surface adds UI callback only);
  panic-key handling (D-10 dry-run respects panic).
- `.planning/phases/02.1-general-key-triggers-inserted/02.1-CONTEXT.md`
  — `RegisterTriggers` per-binding catch → `bad .=`
  aggregation pattern (D-18 save validation inherits);
  `ClassifyAndValidate` trigger validation (D-12 UI
  trigger-entry parallels this; ClassifyAndValidate
  stays the gate at Save).
- `.planning/phases/03-input-injection/03-CONTEXT.md` —
  `Inject*` chokepoint contract; CoordMode "Mouse",
  "Screen" (D-09 capture-button inherits the Phase-5
  CaptureCoord coord space); "I1" InputLevel sentinel.
- `.planning/phases/04-sequence-engine/04-CONTEXT.md` —
  D-01 discriminated-union step schema (Phase 6 ADDS
  optional `enabled`); D-12 pre-step abort gate
  (Phase 6 ADDS pre-gate `enabled` skip line); D-13
  WorkerTick envelope byte-stable (D-26 narrow
  extension); D-16 ValidateStep aggregation (D-24
  optional `enabled` Boolean probe extends);
  Phase-4 dispatcher cluster (D-28 byte-stable).
- `.planning/phases/05-image-click-capture/05-CONTEXT.md`
  — D-13/D-14 `CaptureCoord` MouseGetPos+MsgBox flow
  (D-09 capture-button extends to capture-back-to-
  editor mode); D-19/D-20 ReportStepFailure two-tier
  (D-16 failed-step editor highlight extends — same
  payload, additional surface); `image` step shape
  (Phase 6 editor renders type-specific fields per
  D-08).

### Source-of-truth files (read CURRENT state, never assume)
- `src/WinMouse.ahk:1-295` — Phase-1 byte-frozen region.
  Phase 6 MUST NOT touch this range. New Gui + helpers
  land in a new "Phase 6 region" BELOW the Phase-5
  region.
- `src/WinMouse.ahk:336-356` — `State` object + `TriggerIndex`.
  Phase 6 does NOT add new State fields in v1 (mirrors
  Phase 5 D-24 "no new State fields"). UI state lives
  in Gui-scoped variables, not the global `State` Map.
- `src/WinMouse.ahk` Phase-2 hook handlers — token-clean
  bodies (check 17/25/30 enforce). Phase 6 calls
  `RegisterTriggers` (and a new tear-down helper, e.g.
  `UnregisterTriggers()` or inline) but does NOT touch
  hook handler bodies.
- `src/WinMouse.ahk` Phase-4 dispatcher cluster — byte-
  stable signatures (check 46 enforces). Phase 6 calls
  `DispatchStep` from the dry-run path (transitively
  through the existing WorkerTick or via a thin
  `DryRunTick` wrapper); does NOT modify dispatcher
  helpers.
- `src/WinMouse.ahk` Phase-4 WorkerTick — for-loop with
  D-12 pre-step abort gate + D-13 try/finally envelope
  + Phase-5 narrow `for idx, step` extension. Phase 6
  adds ONE line INSIDE the for-loop body (the `enabled`
  skip check per D-26). The envelope + abort gate stay
  byte-stable.
- `src/WinMouse.ahk` Phase-5 region — `DispatchImage` +
  `ValidateImageFields` + `CaptureCoord` + `RegisterCaptureKey`
  + `ReportStepFailure`. Phase 6 calls into all five
  (no modification): `CaptureCoord` is invoked by the
  capture-button handler; `ReportStepFailure` is the
  source for both tray + editor highlight; the
  watchdog-state-change UI callback hooks into the
  Phase-2 watchdog body without modifying it.
- `lib/cJson.ahk` — UNCHANGED. Phase 6 reads/writes the
  same `Cfg` Map shape Phase 1-5 use; just adds the
  optional `enabled` + `ui.window` fields.
- `lib/FindText.ahk` — UNCHANGED. Phase 6 doesn't call
  FindText directly (only via `DispatchImage`).
- `build.bat` — UNCHANGED (no new #Include; tray icons
  via `;@Ahk2Exe-AddResource` directives are source-
  side, not build-script changes).
- `scripts/check-foundation.sh` — extend with Phase-6
  checks ≥ 47 via `p6_red` substrate → `fail()` finalize
  (D-22).
- `docs/PHASE2-TEST-PROTOCOL.md` — extend in place with
  SC-10 a-h (D-23); NO new PHASE6-TEST-PROTOCOL.md.

</canonical_refs>

<code_context>
## Existing Code Insights

### Reusable Assets
- **Phase-2 `State.Running` single-flight gate** — Phase 6
  inherits for `Dry Run` rejection (D-10) and `Save`
  rejection (D-17) while a sequence runs.
- **Phase-2.1 `ClassifyAndValidate`** — Phase 6 calls
  pre-save to validate triggers (D-12 UI parallel
  validation is cheap-and-fast; ClassifyAndValidate
  stays the source-of-truth gate at Save time).
- **Phase-2.1 `RegisterTriggers` per-binding catch →
  `bad .=` aggregation** — Phase 6 calls into the
  same surface for save-time validation (D-18).
- **Phase-4 `ValidateStep` aggregation** — Phase 6 ADDS
  ONE optional probe (`step["enabled"] is Boolean`)
  per D-24; the surface is unchanged.
- **Phase-4 `WorkerTick`** — Phase 6 dry-run invokes
  the SAME code path (modulo the dry-run flag for
  UI feedback). One ADDED line for `enabled` skip
  per D-26.
- **Phase-4 dispatcher cluster** — called transitively
  by WorkerTick; Phase 6 doesn't touch.
- **Phase-5 `CaptureCoord`** — Phase 6 capture-button
  reuses; only adds an optional "capture-back-to-editor"
  callback wiring (D-09).
- **Phase-5 `ReportStepFailure`** — Phase 6 hooks into
  the failure surface for the editor-highlight
  extension (D-16); ReportStepFailure itself unchanged.
- **Phase-2 `State.HooksLost` watchdog** — Phase 6
  hooks into via an added `OnHooksStateChange(newState)`
  callback (D-21); watchdog body unchanged.

### Established Patterns
- AHK v2 native primitives only; no raw Win32 glue
  beyond the commented Phase-3 fallback. AHK v2 `Gui`
  + `A_TrayMenu` + `TraySetIcon`/`TraySetTip` are the
  Phase-6 UI building blocks.
- Single-file `src/WinMouse.ahk` (Ahk2Exe bundles to
  a single .exe) — Phase 6 UI helpers land in a new
  "Phase 6 region" inside the SAME file. DO NOT split
  into modules.
- Off-hook Sleep is allowed in the worker (Phase 4);
  Gui event callbacks run off-hook too. Hook handlers
  remain `Critical -1` + no Sleep/Send/IO (check 17/25
  enforce).
- Lazy-write config persistence (Phase 1); user-driven
  `Save` only (D-04 / D-17). Atomic MoveFileExW path.
- Backward-compatible additive schema — Phase 6 reads
  legacy configs without migration; new fields are
  optional with documented defaults.
- Linux dev box has NO AHK + NO Wine — behavioral
  testing is operator on-target only. Static gate +
  source review + SC-10 a-h operator protocol.

### Integration Points
- **Gui `MainGui` → bindings ListView ↔ in-memory
  `Cfg` Map** — `Save` writes Cfg back to disk;
  `Reload Config` reads disk back into Cfg.
- **`Add New`/`Edit`/`Delete` ListView buttons ↔ editor
  panel** — selection changes drive the right-side
  panel's content.
- **Capture button ↔ Phase-5 `CaptureCoord`** — D-09
  capture-back-to-editor mode reuses MouseGetPos +
  MsgBox flow; UI passes a callback to dispatch
  the captured X/Y back to the editor's focused
  field.
- **`Dry Run` button ↔ Phase-4 `WorkerTick`** — same
  off-hook for-loop path; UI subscribes to per-step
  progress via a per-step callback (added line in
  WorkerTick to fire the callback if a Gui is
  registered).
- **`Save` button ↔ Phase-2.1 `RegisterTriggers` +
  Phase-1 atomic write** — tear-down existing hotkey
  registrations + re-run RegisterTriggers + atomic
  MoveFileExW.
- **`Reload Config` tray menu ↔ same flow as Save** —
  source is disk re-read, target is in-memory Cfg
  refresh + re-register.
- **`State.HooksLost` watchdog ↔ tray-icon swap +
  hooks-lost modal** — D-21 UI callback wired into
  the existing watchdog body without modifying it.
- **`ReportStepFailure` ↔ tray + editor-highlight**
  — same Tier-1 (A_IconTip) + Tier-2 (MsgBox);
  Phase 6 adds a third surface (editor highlight)
  for the open-editor case (D-16).

</code_context>

<specifics>
## Specific Ideas

- Main Gui creation shape (lands in new "Phase 6 region"):
  ```
  global MainGui := Gui("+Resize +MinSize800x600", "WinMouse")
  MainGui.OnEvent("Close", MainGui_OnClose)
  MainGui.OnEvent("Size", MainGui_OnSize)
  ; Left side: bindings ListView
  bindingsLV := MainGui.Add("ListView", "x10 y10 w380 h540 Section",
                             ["#", "Trigger", "Name", "Steps", "Enabled"])
  bindingsLV.OnEvent("DoubleClick", OnBindingDoubleClick)
  ; Right side: editor panel (composed of nested controls;
  ; visibility toggles between "list-only" and "edit" modes)
  ; ...
  ```
- Tray menu shape:
  ```
  A_TrayMenu.Delete()    ; clear default menu
  A_TrayMenu.Add("Open WinMouse", OpenMainGui)
  A_TrayMenu.Add()       ; separator
  A_TrayMenu.Add("Reload Config", ReloadConfig)
  A_TrayMenu.Add()
  A_TrayMenu.Add("Exit", ExitWinMouse)
  A_TrayMenu.Default := "Open WinMouse"
  A_TrayMenu.ClickCount := 1   ; left-click = open default
  ```
- Tray state swap helper:
  ```
  SetTrayState(state) {
      switch state {
      case "Armed":
          TraySetIcon A_ScriptDir "\icons\armed.ico"
          A_IconTip := "WinMouse — armed"
      case "Running":
          ; receive step index/total via global Phase-6 UI state
          TraySetIcon A_ScriptDir "\icons\running.ico"
          A_IconTip := "WinMouse — running step " UI.RunStep "/" UI.RunTotal
      case "Aborted":
          TraySetIcon A_ScriptDir "\icons\aborted.ico"
          A_IconTip := "WinMouse — last sequence aborted (" UI.LastAbortReason ")"
      case "HooksLost":
          TraySetIcon A_ScriptDir "\icons\hooks-lost.ico"
          A_IconTip := "WinMouse — hooks dropped, watchdog re-arming"
      }
  }
  ```
  (`UI` is a Gui-scoped Map, not a new `State` field — preserves
  Phase 5 D-24 "no new State fields" discipline.)
- WorkerTick `enabled` skip — single added line inside the
  for-loop (D-26), AT THE TOP of the loop body, BEFORE the
  D-12 pre-step abort gate:
  ```
  for idx, step in binding["steps"] {
      if (step.Has("enabled") && step["enabled"] == false)
          continue                     ; NEW: STEP-02 skip
      if (State.Abort)                 ; existing D-12 gate
          break
      DispatchStep(step, idx)          ; existing call
  }
  ```
- `ValidateStep` additive probe (D-24):
  ```
  if step.Has("enabled") && !(step["enabled"] is Integer)
      ; cJson decodes JSON booleans to AHK Integer 0/1 — verify in research
      throw ValueError("binding '" nm "': step " idx ": 'enabled' must be true or false")
  ```
- Dry-Run handler (off-hook; same code path as a real trigger):
  ```
  OnDryRunClick(*) {
      global State, UI
      if (State.Running) {
          MsgBox "A sequence is currently running. Press panic or wait, then retry.", "Dry Run", "Iconi"
          return
      }
      binding := UI.EditModel    ; the binding being edited (in-memory)
      ; validate first
      bad := ""
      try ValidateBinding(binding)  ; reuses Phase 2.1 + Phase 4/5 probes
      catch as e
          bad .= "`n- " e.Message
      if (bad != "") {
          MsgBox "Cannot dry-run — validation failed:`n" bad, "Dry Run", "IconX"
          return
      }
      UI.DryRunActive := true
      State.Running := true
      State.Job := "<dryrun>"
      TriggerIndex["<dryrun>"] := binding
      try {
          for idx, step in binding["steps"] {
              if (step.Has("enabled") && step["enabled"] == false) {
                  SetStepRowStatus(idx, "skipped")
                  continue
              }
              SetStepRowStatus(idx, "running")
              if (State.Abort) {
                  SetStepRowStatus(idx, "aborted")
                  break
              }
              DispatchStep(step, idx)
              if (State.Abort) {
                  SetStepRowStatus(idx, "aborted")
                  break
              }
              SetStepRowStatus(idx, "passed")
          }
      } finally {
          ReleaseHeldModifiers()
          State.Running := false
          State.Abort := false
          UI.DryRunActive := false
          TriggerIndex.Delete("<dryrun>")
      }
  }
  ```
  (Discretion: the dry-run loop can also delegate to WorkerTick if
  WorkerTick is refactored to accept an optional progress callback;
  the literal above is the explicit shape — planner picks.)
- Hooks-lost callback wiring (D-21):
  ```
  ; Phase 2 watchdog body (UNCHANGED) calls
  ; OnHooksStateChange(newState) where newState ∈
  ; {Armed, HooksLost}.
  OnHooksStateChange(newState) {
      global UI
      SetTrayState(newState)
      if (newState == "HooksLost") {
          UI.HooksLostStreak := (UI.HasOwnProp("HooksLostStreak") ? UI.HooksLostStreak : 0) + 1
          if (UI.HooksLostStreak >= 3)
              ShowHooksLostModal()
      } else if (newState == "Armed") {
          UI.HooksLostStreak := 0
      }
  }
  ```

</specifics>

<deferred>
## Deferred Ideas

- **Drag-and-drop step reorder** — v2; AHK ListView reorder
  via drag is fragile in v2; Move ↑/↓ buttons + Ctrl+Arrow
  shortcuts cover the use case for v1.
- **Edit-in-place in bindings ListView** — v2; AHK v2
  ListView in-place editing has known limitations;
  open-in-editor flow covers v1.
- **In-app screen-region snipping tool** — explicitly out
  of scope per PROJECT.md; user-supplied PNG only in v1.
- **Recording live mouse/keyboard actions** — out of scope
  per PROJECT.md; v1 builds steps manually.
- **Arm/disarm master toggle** — out of scope per
  PROJECT.md; v1 relies on panic key only.
- **Repeat-N / loop-until-stopped** — out of scope per
  PROJECT.md (RUN-01); v1 runs once per press.
- **Multi-tab or MDI window layout** — over-engineered for
  v1; single Gui with side panel is sufficient.
- **Per-step "press a key combination" step type** —
  Phase 4 D-02 locks v1 step types to click/type/wait/
  image; Phase 6 does NOT add a keypress step (Phase 3
  ACT-04 keypress chord injection is exposed only as a
  modifier+key TRIGGER in v1).
- **Wizard-style new-binding flow** — clunky for power
  users; v1 uses inline editor.
- **Config schema versioning / migration tooling** — v2;
  v1 schema additions (D-24) are backward-compatible
  additive only.
- **Cross-platform port (macOS, Linux UI)** — out of scope
  per PROJECT.md; Windows-only target.
- **User-configurable panic key in the UI** — deferred
  beyond Phase 6; the global Pause/Break panic key from
  Phase 2 stays fixed in v1.
- **Per-monitor DPI awareness** — Phase 5 D-05 inheritance;
  process-wide SetProcessDPIAware only in v1.
- **Auto-update / version-check UI** — out of scope;
  WinMouse is a portable .exe + sidecar config, no
  network features.
- **Telemetry / usage analytics** — out of scope;
  privacy-by-default.
- **Bindings import/export / share** — v2 nice-to-have;
  v1 operator hand-copies winmouse.config.json files
  between machines (the file IS the export format).

</deferred>

---

*Phase: 06-ui*
*Context gathered: 2026-05-23 via smart discuss*
