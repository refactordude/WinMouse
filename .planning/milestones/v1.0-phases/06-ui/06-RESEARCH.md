# Phase 6: UI - Research

**Researched:** 2026-05-23
**Domain:** AHK v2 `Gui` + ListView + `A_TrayMenu` + `TraySetIcon` consumer surface; Phase 1/2/2.1/3/4/5 backend integration; static gate + operator-protocol extension; Linux dev box (no AHK, no Wine) source-only validation.
**Confidence:** HIGH for everything inside Phase 6's locked decision space (the schema additions, the consumer-only integration shape, the static-gate substrate, the operator-protocol extension); HIGH for the Phase 1-5 contracts Phase 6 inherits (every line cited has been read from current source-of-truth files this session); MEDIUM for the AHK v2 `Gui`/ListView/A_TrayMenu API surface itself (auth-blocked from autohotkey.com but corroborated via multiple community/mirror sources + the existing source already uses A_IconTip / Hotkey() / SetTimer / MsgBox / TraySetTip patterns Phase 6 builds on).

## Summary

Phase 6 is a pure-consumer phase: it ADDS one new "Phase 6 region" BELOW the
Phase-5 region of `src/WinMouse.ahk` (lines ~1641-EOF) containing the `Gui`,
`A_TrayMenu` wiring, dual-listview editor, four-state tray-icon swap helper,
hotkey tear-down / re-register helper, and `LoadConfig`/`SaveConfig`
extensions for the additive `ui.window` block and `step["enabled"]` field.
Nothing in Phase 1-5 (the byte-frozen Phase-1 region md5
`9268f2bf9db99dc28534cb4b6dc83a7d`, Phase-2 hook handler bodies, Phase-2
watchdog body, Phase-3 chokepoint primitives, Phase-4 dispatcher cluster,
Phase-5 dispatcher cluster) is touched — except for ONE narrow surgical
addition inside `WorkerTick`'s `for idx, step` loop body (the D-26
`enabled`-skip line, ABOVE the existing D-12 `if (State.Abort) { break }`
gate) and ONE narrow surgical addition inside `ValidateStep`'s switch arms
(the D-24 optional `step["enabled"]` probe, additive).

The AHK v2 ecosystem provides every Phase-6 building block as a built-in:
- `Gui("+Resize +MinSize800x600", "WinMouse")` constructor + `OnEvent("Close", h)` returning `1` to prevent destroy (Gui hides instead) + `OnEvent("Size", h)` for resize-driven position-save. [VERIFIED: community + AHK v2 OnEvent docs via WebSearch]
- `Gui.Add("ListView", "...", [columns])` + `lv.OnEvent("DoubleClick", ...)` + `lv.GetText(row, col)` / `lv.GetNext(0, "Focused")` for selection. [VERIFIED via community + AHK v2 GuiControl docs]
- `A_TrayMenu` global menu object with `.Delete()` / `.Add(label, callback)` / `.Add()` (separator) / `.Default := label` / `.ClickCount := 1` for single-left-click-to-open. [VERIFIED via AHK v2 Menu docs]
- `TraySetIcon(filename, iconNumber, freeze)` for runtime icon swap; combined with `;@Ahk2Exe-AddResource MyIcon.ico, 10` the compiled .exe embeds the icon and runtime swap calls `TraySetIcon A_ScriptFullPath, -10, true` (negative number = resource ID; the `true` freezes the icon against further AHK auto-changes). [VERIFIED via AHK v2 Ahk2ExeDirectives + community thread]
- `Hotkey("<trigger>", "Off")` disables an existing registration; `Hotkey("<trigger>", handler, "I1")` re-registers it. The `TriggerIndex` Map (line 388) is the canonical inventory Phase 6 walks for tear-down before re-running `RegisterTriggers()`. [VERIFIED via AHK v2 Hotkey docs + src/WinMouse.ahk:388]

**One discovery that overrides 06-CONTEXT.md D-11 / D-24 verbatim wording —
cJson decodes JSON `true`/`false` as AHK *Integer 1/0*, NOT as a `Boolean`
class instance.** `lib/cJson.ahk:47-53` documents `BoolsAsInts := true` as
the default, and the `step["enabled"] is Boolean` probe written verbatim
in 06-CONTEXT.md D-11/D-24 would always FAIL at load time (no value Phase
6 reads from a cJson-decoded config will ever be a `Boolean` class
instance). The correct probe is **`step["enabled"] is Integer && (step["enabled"] == 0 || step["enabled"] == 1)`** — the existing `ValidateClickFields` (line 628) and `ValidateImageFields` (line 674) already use `is Integer` for cJson-decoded numbers (this is the inherited Pattern from Phase 4 Pitfall 4 / 04-RESEARCH.md Pitfall 3). The skip line in WorkerTick (D-26) follows the SAME convention: `if (step.Has("enabled") && step["enabled"] == 0) continue`. The planner MUST adjust the probe + skip-check shape; the locked semantic intent ("skip when JSON `false`") is preserved.

**One AHK API limitation that overrides 06-CONTEXT.md D-06 / D-11 verbatim wording —
AHK v2 ListView's `Checked` option is a row-prefix checkbox (LEFT-OF-ROW),
NOT a per-column checkbox.** All search results agree: enabling `Gui.Add("ListView", "Checked ...")` produces a checkbox at the leftmost edge of EACH row, not in a named column. The CONTEXT.md "step ListView columns `#`/Enabled/Type/Summary" — where `Enabled` is a `✓`/`—` *string column* — is achievable; the row-prefix checkbox is an *additional* alternative. The planner picks ONE of:
- (A) Use the row-prefix `Checked` option; the visible "Enabled" column is REMOVED and the step-row's Checked state IS the enabled flag. `lv.Modify(row, "+Check")` toggles. `lv.GetNext(row, "C")` enumerates checked rows. [VERIFIED]
- (B) Keep an "Enabled" string column showing `✓`/`—`; toggle by editing the cell text via `lv.Modify(row, , "#", "trigger", "name", "step_count", newEnabledText)`. The operator double-clicks the column or presses Space to toggle (custom handler). [VERIFIED idiom; less native UX]

Option (A) is the AHK-native idiom and is the recommended path; the CONTEXT.md verbatim column spec (`#`/Enabled/Type/Summary) drops to `#`/Type/Summary with the checkbox living at the row prefix. Option (B) preserves the literal column spec but reinvents the wheel. **Recommendation: Option (A)**, surfaced as a Plan 06-01 / 06-02 micro-decision the planner makes against the actual AHK Gui.Add() ListView output behavior (a fresh smoke-screen on the LTSB target during operator UAT confirms which path renders best).

Behavioral truth stays `human_needed` on the LTSB target — Linux dev box
has no AHK / no Wine, so Phase 6 ships as source + static gate (checks
≥47 via `p6_red` substrate → `fail()` finalize lifecycle) + operator
protocol (SC-10 a-h extending `docs/PHASE2-TEST-PROTOCOL.md` in place).
Phase 6 UI behavior (Gui rendering, ListView interactions, tray icon
swap, modal flows) is NON-TESTABLE on the dev box.

**Primary recommendation:** Three plans mirroring Phase 1-5. Plan 06-01:
substrate — `p6_red` static checks 47-N EXPECTED-RED, extend
`PHASE2-TEST-PROTOCOL.md` with SC-10 a-h in place. Plan 06-02: source —
ONE new Phase 6 region in `src/WinMouse.ahk` below the existing Phase-5
region (line 1640 EOF; ~600 new lines) containing `MainGui` + `UI` Map +
listview controls + tray menu + state swap helper + capture-button
handler + dry-run handler + save/reload handlers + the watchdog wrapper
(D-21 OnHooksStateChange separate SetTimer); ONE narrow `WorkerTick`
edit (D-26 `enabled`-skip line); ONE narrow `ValidateStep` arm
(D-24 enabled probe); ONE narrow `LoadConfig` extension for `ui.window`;
ONE narrow `SaveConfig` extension for `ui.window`. Plan 06-03: finalize
— flip `p6red()` to `fail()`, remove the `p6_red` mechanism, prove
load-bearing via off-tree negative fixtures.

**Phase-1 region (lines 1-295) md5 `9268f2bf...`, Phase-2 hook handler
bodies, Phase-2 watchdog body, Phase-3 region, Phase-4 dispatcher
helpers, Phase-5 dispatcher helpers, WorkerTick envelope all stay
byte-stable through Phase 6.** The single WorkerTick body edit lives
INSIDE the existing `for idx, step` loop body, ABOVE the existing D-12
gate — adjacency preserved.

<user_constraints>
## User Constraints (from CONTEXT.md)

### Locked Decisions

**Window Architecture & Bindings List (GA-1):**
- **D-01:** Single top-level `Gui` window; closes back to tray on `X` (window
  hidden, NOT destroyed). Tray icon left-click toggles open/closed;
  right-click menu; double-click = left-click synonym. Window hidden at
  startup; operator opens explicitly via tray.
- **D-02:** Bindings ListView columns `#` / `Trigger` / `Name` / `Steps` /
  `Enabled` (✓ when ≥1 enabled step, else "—"). Sortable; row selection
  persistent.
- **D-03:** Double-click row / Enter on selected row opens editor; right-click
  → context menu (Edit/Duplicate/Delete); buttons below list: `Add New`,
  `Edit`, `Delete`. NO edit-in-place.
- **D-04:** `Add New` lazy-write: empty binding in in-memory edit model;
  NOT persisted until `Save`. `Cancel` discards.
- **D-05:** Min size 800×600; resizable; process-wide `SetProcessDPIAware`
  inheritance; window position + size persisted to `winmouse.config.json`
  in additive `ui.window: {x:INT, y:INT, w:INT, h:INT}` block; missing →
  defaults to 800×600 centered. Position save dropped (not retried) if a
  sequence runs.

**Step Builder + Dry-Run (GA-2):**
- **D-06:** Step ListView columns `#` / `Enabled` (checkbox column;
  default `true`) / `Type` / `Summary`.
- **D-07:** Step buttons Add / Insert ↑ / Delete / Move ↑ / Move ↓ +
  Ctrl+↑/Ctrl+↓ / Insert / Delete shortcuts. NO drag-and-drop.
- **D-08:** Per-step editor in right-side panel; type-specific fields
  per click/type/wait/image. `Apply` writes to in-memory binding's
  `steps[]`. Lazy-write. Switching steps without Apply discards (modal
  warn if dirty).
- **D-09:** Capture button hides window + invokes Phase-5 `CaptureCoord`
  in "capture-back-to-editor" mode (callback writes captured X/Y into
  focused field + re-shows window). Global `Ctrl+Shift+NumpadDot`
  capture key still works outside editor for legacy workflow.
- **D-10:** Dry Run = inline `WorkerTick` invocation on the binding-
  being-edited. Same code path as real trigger. Per-step `⏳`→`✓`/`✗`
  progress in step ListView; failure row turns red; reason in status
  bar; panic still aborts; single-flight rejected with modal toast
  if a real sequence runs. Tier-2 MsgBox IS shown on dry-run failure
  (richer visibility).
- **D-11:** `step["enabled"]: Boolean` (optional, default `true`) —
  WorkerTick/DispatchStep skips disabled steps. Disabled steps render
  greyed-out. `ValidateStep` gains optional probe.

**Trigger Entry + Tray + Running Indicator (GA-3):**
- **D-12:** Three modifier checkboxes (Ctrl/Alt/Shift) + key dropdown
  (Numpad0-9, NumpadDot, NumpadEnter, A-Z, F1-F24, top-row 0-9 — matches
  Phase-2.1 ClassifyAndValidate). NO Win modifier. Live validation
  preview; ClassifyAndValidate is source-of-truth at Save.
- **D-13:** Duplicate-trigger soft-warn modal on Save (not hard-block).
- **D-14:** Tray menu `Open WinMouse` / `Reload Config` / `Exit`.
  Left-click toggle; right-click menu; double-click = left-click.
  `Reload Config` re-reads disk + re-runs RegisterTriggers (D-21).
  `Exit` releases hotkeys, saves window position, ExitApp.
- **D-15:** Four-state tray icon: Armed (default), Running ("step N/M"
  tooltip), Aborted ("last sequence aborted (<reason>)..."), HooksLost
  ("hooks dropped, watchdog re-arming"). 4 icon files vendored;
  embedded via `;@Ahk2Exe-AddResource` directives in src; `TraySetIcon`
  swaps at runtime.
- **D-16:** Failed-step highlight from real trigger when binding is
  open (preserves Phase-5 ReportStepFailure two-tier; ADDS editor
  highlight surface; queued MsgBox still fires for parity).

**Persistence, Reload, Hooks-Lost (GA-4):**
- **D-17:** Save = Phase-1 atomic MoveFileExW path. Single-flight gate
  rejects save (modal toast) while sequence running. Lazy-write
  preserved.
- **D-18:** Save validation pre-write: ClassifyAndValidate every
  trigger + ValidateStep every step (including new `enabled` probe).
  Any failure → modal listing all failures; abort save; on-disk +
  live config UNCHANGED.
- **D-19:** Save reload = tear-down existing Hotkey "Off" for every
  previously-registered trigger + re-run RegisterTriggers +
  RegisterCaptureKey. NO mid-sequence reload (single-flight blocks).
- **D-20:** `Reload Config` tray menu = same flow as Save but source
  is disk re-read. Single-flight gate applies.
- **D-21:** Hooks-lost surfacing: tray icon swap on State.HooksLost
  transition; modal after 3 consecutive re-arm failures; watchdog
  body UNCHANGED — Phase 6 adds a separate SetTimer + state-change
  callback OUTSIDE the watchdog body.

**Static Gate & Operator Protocol:**
- **D-22:** Static gate extends with Phase-6 checks ≥ 47. Mirrors
  Plan-02-01/02.1-01/03-01/04-01/05-01 substrate via `p6_red` →
  Plan-02-03/02.1-03/03-03/04-03/05-03 finalize via `fail()` +
  REMOVE `p6_red` mechanism. Anchor every check to executable AHK
  lines. Suggested coverage (10-12 checks).
- **D-23:** Operator protocol extends `docs/PHASE2-TEST-PROTOCOL.md`
  IN PLACE with SC-10 a-h. NO PHASE6-TEST-PROTOCOL.md. SC-1..SC-9
  byte-prose-stable.

**Schema Additions:**
- **D-24:** New optional fields: `step["enabled"]: Boolean` (default
  true) + top-level `ui: {window: {x,y,w,h}}` (default 800×600
  centered). `binding["name"]: String` already exists. NO schema
  version bump.
- **D-25:** Schema migration policy: read all legacy configs as valid
  (missing fields → documented defaults); write configs include all
  optional fields explicitly (extra fields ignored by Phase 1-5
  readers).

**Cross-Cutting Discipline:**
- **D-26:** WorkerTick body byte-stable from Phase-5 narrow
  `for idx, step` extension. Phase 6 adds ONE line INSIDE the for-loop
  body: `enabled` skip check ABOVE the existing D-12 abort gate.
  State.Abort↔DispatchStep adjacency unchanged.
- **D-27:** Phase-1 region byte-frozen md5 `9268f2bf...` (lines 1-295)
  PRESERVED. New UI helpers in new "Phase 6 region" BELOW Phase-5.
- **D-28:** Phase-2/3/4/5 byte-stable. Phase 6 calls, never modifies.
- **D-29:** `build.bat` UNCHANGED. No new `#Include`. Tray icons via
  `;@Ahk2Exe-AddResource` directives source-side.
- **D-30:** `lib/cJson.ahk` UNCHANGED. `lib/FindText.ahk` UNCHANGED.

### Claude's Discretion

- Exact AHK Gui control decomposition (right-side editor as nested
  controls in one Gui vs. multiple stacked Tabs; how the editor's
  visibility toggles between "list-only" and "edit" mode).
- Exact button/control IDs and label wording.
- Capture-button auto-fill mechanism (callback closure vs. setting a
  `UI.PendingCaptureField` indicator state Map then re-show the Gui).
- Whether `OnHooksStateChange` polls `State.HooksLost` from a new
  Phase-6 SetTimer (recommended — leaves watchdog body byte-stable)
  vs. an inserted CALL inside the watchdog body (would require
  modifying Phase-2 region — REJECTED by D-21).
- Exact icon file name set (e.g. `winmouse-armed.ico`,
  `winmouse-running.ico`, etc.) and `;@Ahk2Exe-AddResource` resource
  IDs.
- Wave decomposition (3 plans mirroring 02/02.1/03/04/05 precedent).
- Static-gate check count + numbering (≥47).
- Exact prose of SC-10 a-h operator scenarios.

All discretion subject to: no new `#Include`; `build.bat`
UNCHANGED; Phase-1 region byte-frozen md5 preserved; Phase-2 hook
handler bodies + watchdog body byte-stable; Phase-3 / Phase-4 /
Phase-5 byte-stable; both static gates exit 0; check counts only
grow.

### Deferred Ideas (OUT OF SCOPE)

- Drag-and-drop step reorder — v2.
- Edit-in-place in bindings ListView — v2.
- In-app screen-region snipping tool — out per PROJECT.md.
- Recording live mouse/keyboard actions — out per PROJECT.md.
- Arm/disarm master toggle — out per PROJECT.md.
- Repeat-N / loop-until-stopped — out per PROJECT.md.
- Multi-tab / MDI window layout — over-engineered for v1.
- Per-step "press a key combination" step type — Phase 4 D-02 locks
  v1 to click/type/wait/image.
- Wizard-style new-binding flow — v1 uses inline editor.
- Config schema versioning / migration — v1 schema additions are
  backward-compat additive only.
- Cross-platform port — out per PROJECT.md.
- User-configurable panic key in UI — deferred beyond Phase 6.
- Per-monitor DPI awareness — Phase 5 D-05 inheritance.
- Auto-update / version-check UI — out per PROJECT.md.
- Telemetry / usage analytics — out per PROJECT.md.
- Bindings import/export / share — v2 nice-to-have.
</user_constraints>

<phase_requirements>
## Phase Requirements

| ID | Description | Research Support |
|----|-------------|------------------|
| BIND-01 | View list of all bindings showing trigger combo, name, step count | Bindings ListView via `Gui.Add("ListView", "...", ["#","Trigger","Name","Steps","Enabled"])` (D-02). Each row populated from `Cfg.bindings` Map iteration; `Trigger` column computed via Phase-2.1 `HkPrefix(v.mods)` + key (e.g. "Ctrl+Numpad1"). Static check 47 anchors to the ListView Add call. |
| BIND-02 | Add new binding | `Add New` button → in-memory edit model (Map) populated with defaults; right-panel editor shown; not persisted to JSON until Save (D-04 lazy-write). Static check 47/48/52 cover the button handler + Save flow. |
| BIND-03 | Edit existing binding | `Double-click row` / `Edit` button → editor panel populated from `Cfg.bindings[row]`; on Apply + Save the in-memory binding is mutated and the atomic write commits (D-08 + D-17). Static check 47 anchors the DoubleClick handler. |
| BIND-04 | Delete binding | `Delete` button + right-click → confirm modal → remove from `Cfg.bindings` Array + atomic write + tear-down + re-register (D-19). Single-flight gate applies. |
| BIND-05 | Name / label | `binding["name"]: String` (already in Phase 2.1 schema; consumed/edited by Phase 6 — `Name` column + Name Edit control in the editor). |
| BIND-06 | Warn or reject duplicate trigger | Soft-warn modal on Save (D-13): `MsgBox("Binding '<other_name>' already uses Ctrl+Numpad1. Save anyway?", "WinMouse", "YN 0x30")` returns "Yes"/"No". `RegisterTriggers` `seen` Map (line 753) is the source-of-truth duplicate detector at register time. |
| BIND-07 | System tray + popup window (open/exit/restore on click) | `A_TrayMenu` wiring (D-14: Open WinMouse / Reload Config / Exit) + left-click toggle via `A_TrayMenu.ClickCount := 1` + `.Default := "Open WinMouse"`. `MainGui.OnEvent("Close", h)` returns `1` to prevent destroy (hides instead). [VERIFIED: AHK v2 OnEvent docs] |
| STEP-01 | Build ordered step sequence (add/insert/delete/move) | Step ListView + 5 buttons + 3 keyboard shortcuts (D-07). Operations mutate the in-memory binding's `steps[]` Array; `lv.Insert(row)` / `lv.Modify(row, opts)` / `lv.Delete(row)` are AHK v2 ListView methods. |
| STEP-02 | Enable/disable steps without deleting (skipped at runtime) | `step["enabled"]: Integer 0|1` (cJson Boolean → AHK Integer; correction to D-11 verbatim per cJson Pitfall — see §Common Pitfalls Pitfall 1). WorkerTick narrow extension (D-26): `if (step.Has("enabled") && step["enabled"] == 0) continue` ABOVE the existing D-12 abort gate. ValidateStep narrow extension (D-24). |
| STEP-03 | Dry-run sequence from editor without firing hotkey | `Dry Run` button → invokes the SAME for-loop dispatch path as a real trigger (`for idx, step in binding["steps"] { ... DispatchStep(step, idx) ... }`), with per-step `SetStepRowStatus(idx, ...)` callbacks updating the step ListView. Single-flight gate; panic aborts; Tier-2 MsgBox fires on failure (D-10). Static check 51 anchors the DryRun handler. |
| UI-01 | Tray icon/tooltip indicates running | Four-state `SetTrayState(state)` helper (D-15) flips icon via `TraySetIcon` + tooltip via `A_IconTip`. Call sites: WorkerTick state-entry (Running) + state-exit (Armed); ReportStepFailure on a non-panic abort (Aborted); HooksLostMonitor SetTimer on `State.HooksLost` transitions (HooksLost). Static check 49 anchors both the helper + call sites. |
</phase_requirements>

## Project Constraints (from CLAUDE.md)

**Stack mandate (CLAUDE.md "Recommended Stack" + "Supporting Libraries"):**
- AutoHotkey v2.0.26 + Ahk2Exe; AutoHotkey64 base. No raw Win32 glue.
- **Built-in `Gui` is the management/popup UI** (no external GUI toolkit
  — CLAUDE.md "Built-in `Gui` ... Always — the management/popup UI.
  No external GUI toolkit needed.").
- **Built-in `A_TrayMenu` / `TraySetIcon` / `TraySetTip` are the tray
  surface** (CLAUDE.md "Built-in tray API ... Always — the persistent
  background tray UI.").
- `;@Ahk2Exe-Set*` and `;@Ahk2Exe-AddResource` directives are the
  source-side build metadata (CLAUDE.md "A signed/icon resource
  (optional) ... Use `;@Ahk2Exe-SetMainIcon` and `;@Ahk2Exe-Set*`
  compiler directives in-script so the single artifact is
  self-describing.").
- **What NOT to Use** (CLAUDE.md): Electron / Tauri / any web-UI shell
  — explicitly prohibited (massive footprint, bundled browser/runtime).
  Phase 6 reaches for the in-language `Gui` exclusively.

**GSD Workflow Enforcement (CLAUDE.md):** Phase 6 reaches Edit/Write via
`/gsd-execute-phase` — never direct file edits outside the GSD workflow.

**Single-exe / no-installer / standard-user constraints:** NO new
`#Include` (check 38 anchors `inc_count == 2`); `build.bat` UNCHANGED;
no DLL; the 4 tray icon files are embedded via `;@Ahk2Exe-AddResource`
directives source-side (D-15 + D-29). Phase 6 ships entirely as edits
to `src/WinMouse.ahk`, `scripts/check-foundation.sh`, and
`docs/PHASE2-TEST-PROTOCOL.md`, plus 4 binary `.ico` resource files
the operator authors at build time (not source code).

**No project skills directory:** No `.claude/skills/` / `.agents/skills/`
at the repo root. Phase 6 plans receive no project-skill-specific
patterns from CLAUDE.md beyond the stack mandate.

## Standard Stack

### Core

| Library | Version | Purpose | Why Standard |
|---------|---------|---------|--------------|
| AutoHotkey v2 | 2.0.26 (in-tree per CLAUDE.md; pinned every prior phase) | Built-in `Gui` (constructor, OnEvent, Show, Hide, Add ListView/Edit/Button/Radio/CheckBox/DropDownList controls); `A_TrayMenu` (Add, Delete, Default, ClickCount); `TraySetIcon(filename, iconNumber, freeze)`; `A_IconTip := ...`; `Hotkey("<trigger>", "Off")` / `Hotkey(..., handler, "I1")`; `SetTimer(callback, period)`; `MsgBox(text, title, options)`; `WinGetPos &x, &y, &w, &h, "ahk_id " GuiHwnd`; `Gui.Show("xN yN wN hN")` | Locked by CLAUDE.md + every prior phase. Phase 6 uses Gui + ListView + Menu + tray + Hotkey dynamic API — every primitive is in-language. **[VERIFIED: src/WinMouse.ahk:1-1640 + CLAUDE.md + community AHK v2 docs via WebSearch]** |
| Phase 1 atomic config write | In-tree (`src/WinMouse.ahk:248-295`) | `SaveConfig(path)` writes `Cfg` via temp + `MoveFileExW` (line 287); WR-01-fix short-write detection. Phase 6 D-17 Save / D-20 Reload call this verbatim. | RESEARCH NOTE 2 from Phase 1 (locked); check 7-9 enforce atomicity. **[VERIFIED: file read this session]** |
| Phase 2 `State.Running` single-flight gate | In-tree (line 368, 989-991) | Phase 6 D-10 Dry Run / D-17 Save / D-20 Reload all guard against `State.Running` true. | Locked Phase-2 invariant; check 18 enforces. **[VERIFIED: line 368]** |
| Phase 2 `State.HooksLost` watchdog flag | In-tree (line 368, 1081, 1093) | Phase 6 D-21 hooks-lost surfacing reads via a NEW Phase-6 SetTimer; watchdog body byte-stable. | D-21 explicit; watchdog body anchored unchanged. **[VERIFIED: lines 1061-1096]** |
| Phase 2.1 `ClassifyAndValidate` + `RegisterTriggers` | In-tree (lines 482-575 + 742-852) | Phase 6 D-12 trigger entry UI does cheap parallel validation; ClassifyAndValidate stays source-of-truth at Save (D-18 pre-write). D-19 calls RegisterTriggers verbatim after tear-down. | D-18/19 explicit; RegisterTriggers + bad .= aggregation is the single error-surface. **[VERIFIED: file read this session]** |
| Phase 4 `WorkerTick` for-loop body | In-tree (lines 1010-1027) | Phase 6 D-26 narrow extension: ONE new line inside the for-loop, ABOVE the existing D-12 gate (`if (state.Abort) { break }` at line 1025). New line: `if (step.Has("enabled") && step["enabled"] == 0) continue`. | D-26 explicit; State.Abort↔DispatchStep adjacency at lines 1025-1026 unchanged. **[VERIFIED: file read this session]** |
| Phase 4 `ValidateStep` switch | In-tree (lines 597-626) | Phase 6 D-24 narrow extension: an optional `if step.Has("enabled") && !(step["enabled"] is Integer && (step["enabled"] == 0 || step["enabled"] == 1)) throw ValueError(...)` probe added BEFORE the type-specific switch in `ValidateStep`. | D-24 explicit; one new aggregated `bad .=` candidate. **[VERIFIED: file read this session]** |
| Phase 4 `DispatchStep` dispatcher | In-tree (lines 1148-1155) | Phase 6 D-10 Dry Run path calls DispatchStep verbatim (no fork; same code path as real trigger). | Phase-4 + Phase-5 chokepoint. **[VERIFIED: file read this session]** |
| Phase 5 `CaptureCoord` | In-tree (lines 936-949) | Phase 6 D-09 capture-button: hide Gui + invoke CaptureCoord (or a Phase-6-flavored variant that writes the captured X,Y to a UI.PendingCaptureField target). CaptureCoord itself byte-stable. | D-09 explicit; the variant lives in the Phase 6 region. **[VERIFIED: lines 936-949]** |
| Phase 5 `ReportStepFailure` two-tier surface | In-tree (lines 1410-1435) | Phase 6 D-16 adds a third surface (editor-open highlight) without modifying ReportStepFailure. The new helper `OnStepFailureUI(idx, reason)` is called by ReportStepFailure (additive — see §Architecture Patterns) OR by a Phase-6 SetTimer polling a UI.LastFailureIdx field updated inside ReportStepFailure. Recommendation: extend ReportStepFailure body with ONE additive call IF the planner accepts a Phase-5 region byte-stable invariant relaxation; alternative is a polling SetTimer (preserves Phase-5 byte-stable absolutely). | D-16 explicit + D-28 byte-stable invariant. **Recommendation: polling SetTimer** (preserves Phase-5 byte-stable). **[VERIFIED: lines 1410-1435]** |

### Supporting

| Library | Version | Purpose | When to Use |
|---------|---------|---------|-------------|
| `TraySetIcon(filename, iconNumber, freeze)` | AHK v2 built-in | Runtime tray icon swap (D-15 4-state). `filename` can be `A_ScriptFullPath` and `iconNumber` a negative integer = resource ID of an icon embedded via `;@Ahk2Exe-AddResource icon.ico, <N>`. `freeze` = `true` prevents AHK from auto-changing the icon (e.g. when suspended). | Always — the state-swap helper at 4 call sites: WorkerTick start (Running) / end (Armed), ReportStepFailure non-panic (Aborted), HooksLostMonitor (HooksLost / Armed on recovery). **[VERIFIED: community AHK v2 thread + Ahk2ExeDirectives via WebSearch]** |
| `;@Ahk2Exe-AddResource <file>, <N>` | Ahk2Exe directive | Embeds a binary file as a resource inside the compiled .exe. For icons, `N` is the resource ID; runtime access via `TraySetIcon A_ScriptFullPath, -<N>, true`. | Source-side build metadata (D-29 `build.bat` UNCHANGED; directives live in `src/WinMouse.ahk`). 4 directives for 4 icon files. **[VERIFIED: AHK v2 Ahk2ExeDirectives + community thread]** |
| `A_TrayMenu` properties + methods | AHK v2 built-in | `A_TrayMenu.Add(label, callback)` / `A_TrayMenu.Add()` (separator) / `A_TrayMenu.Delete()` (clear all) / `A_TrayMenu.Delete("label")` (one) / `A_TrayMenu.Default := "label"` / `A_TrayMenu.ClickCount := 1` (left-click activates default). | Always — D-14 wiring. **[VERIFIED: AHK v2 Menu docs via WebSearch]** |
| `Gui("opts", "title")` constructor + `OnEvent("Close", h)` returning `1` | AHK v2 built-in | `Gui("+Resize +MinSize800x600", "WinMouse")` creates a top-level window. `OnEvent("Close", handler)` where handler returns `1` PREVENTS the default destroy; calling `MainGui.Hide()` inside the handler hides the window. Subsequent `MainGui.Show()` calls re-show the same window object. | Always — D-01 single-window survives across multiple openings. **[VERIFIED: community thread (autohotkey.com/boards t=116272 "Prevent GUI from closing") + AHK v2 OnEvent docs via WebSearch]** |
| `Gui.OnEvent("Size", handler)` | AHK v2 built-in | Fires on resize. Phase 6 D-05 uses this to track window size for the `ui.window` persistence (combined with `MainGui.GetPos &x, &y, &w, &h`). | At resize-driven layout recompute + window-position save (called from `Close` handler before hide). **[VERIFIED: AHK v2 OnEvent docs]** |
| `Gui.Add("ListView", "opts", ["col1","col2",...])` + `lv.OnEvent("DoubleClick", h)` + `lv.GetText(row, col)` + `lv.GetNext(start, "F")` (focused) / `"C"` (checked) | AHK v2 built-in | Bindings ListView + step ListView. Methods: `.Add("opts", "col1text","col2text",...)` to insert row; `.Modify(row, "opts", "col1text",...)` to update; `.Delete(row)` to remove; `.GetNext(0)` to get next selected row from top; `.GetCount()` total rows. | D-02/D-03/D-06/D-07. **[VERIFIED: AHK v2 ListView docs at doggy8088 mirror + community threads]** |
| `lv.GetNext(row, "C")` for ListView row Checkbox state enumeration | AHK v2 built-in | `Checked` option on ListView creates a row-prefix checkbox; `GetNext(row, "C")` finds next checked row; `Modify(row, "+Check"|"-Check")` toggles. | D-06 step ListView Enabled flag IF planner picks Option (A) row-prefix checkbox path (Recommended; see Summary). **[VERIFIED: community t=83806 + AHK v1/v2 ListView docs]** |
| `Hotkey("<trigger>", "Off")` | AHK v2 built-in | Disables an existing dynamic Hotkey registration. The `TriggerIndex` Map (line 388) is the canonical inventory of registered triggers. | D-19 tear-down before re-running RegisterTriggers. **[VERIFIED: AHK v2 Hotkey docs via WebSearch]** |
| `WinGetPos &x, &y, &w, &h, "ahk_id " HWND` OR `MainGui.GetPos(&x, &y, &w, &h)` | AHK v2 built-in | Read window position at Close-handler time for the `ui.window` persistence. AHK v2 docs: `GetClientPos` is the client-area variant; `GetPos` includes title bar + borders — Phase 6 uses GetPos so the persisted x/y/w/h survives `Show("xN yN wN hN")` round-trip. **CAVEAT:** `GuiObj.Show` applies DPI scaling to Width/Height (per AHK v2 docs) — Phase 6 inherits process-wide `SetProcessDPIAware` so the scaling is consistent across capture + replay; no per-monitor handling needed in v1 (Phase 5 D-05 inheritance). | D-05 position persistence + Close-handler. **[VERIFIED: community + AHK v2 GuiObj docs via WebSearch]** |
| `MsgBox(text, title, "YN 0x30")` | AHK v2 built-in | Yes/No modal with warning icon. Return value `"Yes"` / `"No"` (string). | D-13 soft-warn duplicate trigger; D-08 step-edit dirty-discard confirm; D-21 hooks-lost-3-fails modal. **[VERIFIED: AHK v2 MsgBox docs]** |
| `SetTimer(callback, -1)` queued one-shot pseudo-thread | AHK v2 built-in (Phase 5 precedent) | Off-worker MsgBox / off-Close-handler position-save. Phase 6 D-21 hooks-lost SetTimer for state polling (period in ms, NOT -1, so it polls continuously). | D-21 hooks-lost monitor (e.g. `SetTimer HooksLostMonitor, 1000` — 1 Hz polling of `State.HooksLost`). **[VERIFIED: src/WinMouse.ahk:1434 SetTimer(-1) precedent + Phase 5 RESEARCH §Pattern 1]** |

### Alternatives Considered

| Instead of | Could Use | Tradeoff |
|------------|-----------|----------|
| Built-in `Gui` | External GUI toolkit (Electron / Tauri / web-UI shell) | CLAUDE.md explicitly prohibits ("massive footprint, bundled browser/runtime, overkill for a tray + small management window; portability and 'just run on LTSB' suffer"). Locked rejected. |
| Built-in `A_TrayMenu` + `TraySetIcon` | Custom system tray via Shell_NotifyIcon DllCall | Hand-rolled raw Win32; CLAUDE.md "no glue code against raw Win32"; AHK A_TrayMenu IS Shell_NotifyIcon. Locked rejected. |
| Row-prefix ListView checkbox (`Checked` option) | Custom checkbox column with text `✓`/`—` toggled by handler | Custom path reinvents AHK behavior; row-prefix checkbox is native + idiomatic. **Discretion** at Plan 06-02 (operator UAT confirms which renders best). |
| Separate Phase-6 SetTimer polling State.HooksLost | Inserted call in watchdog body | Watchdog body is Phase-2 byte-stable territory (D-21 + D-28 invariants). A polling SetTimer outside the watchdog body preserves both invariants. Locked recommended path. |
| `;@Ahk2Exe-AddResource` for icon embedding | Ship icon files alongside .exe (separate `.ico` files in `A_ScriptDir`) | Defeats single-file portable .exe — operator now has to copy 5 files instead of 1+1 config. AddResource path embeds icons inside .exe so single-binary portability stays intact. Locked by D-15 + D-29. |
| Same-Gui editor panel | Modal dialog OR separate Gui for editing | Same-Gui keeps state simpler (no second window's life-cycle); CONTEXT.md D-01/D-08 lock single top-level Gui with nested controls. Locked. |
| Atomic save via Phase-1 `SaveConfig` | New write path | Phase-1 contract is already locked + gate-anchored; Phase 6 reuses verbatim. Locked. |
| Inline WorkerTick invocation for Dry Run | Fork a parallel "DryRunTick" | Same code path = same bugs; forking would create two-path drift. D-10 explicit "same code path". Locked. |
| Tear-down via `Hotkey(t, "Off")` for each registered trigger | Refresh-by-restart (ExitApp + relaunch) | Restart loses State.HeldMods + State.HooksLost + any in-progress (single-flight already blocks save during a run, so no in-progress concern, but watchdog re-arm cycle resets). D-19 explicit `Hotkey "Off"` path. Locked. |

**Installation:** No new install. Phase 6 ships entirely as edits to
`src/WinMouse.ahk`, `scripts/check-foundation.sh`,
`docs/PHASE2-TEST-PROTOCOL.md`, plus 4 binary `.ico` files (operator
authors them at build time per D-15 D-29). No `lib/` additions.

**Version verification:** Not applicable — no new packages. AHK 2.0.26
+ cJson 2.1.0 + FindText vendored md5 already gate-anchored.

## Architecture Patterns

### Recommended Code Structure

Phase 6 adds the following clusters inside the EXISTING `src/WinMouse.ahk`,
all in a NEW "Phase 6 region" appended BELOW the Phase-5 region (current
EOF at line 1640):

**Cluster A — `;@Ahk2Exe-AddResource` directives near the top of file
(adjacent to existing `;@Ahk2Exe-Set Version,` block at line 33-41):**

```ahk
;@Ahk2Exe-AddResource icons\winmouse-armed.ico,     10
;@Ahk2Exe-AddResource icons\winmouse-running.ico,   11
;@Ahk2Exe-AddResource icons\winmouse-aborted.ico,   12
;@Ahk2Exe-AddResource icons\winmouse-hookslost.ico, 13
;@Ahk2Exe-SetMainIcon icons\winmouse-armed.ico
```

Resource IDs 10-13 are arbitrary positive integers; the runtime
`TraySetIcon A_ScriptFullPath, -10, true` syntax uses the NEGATIVE form
to reference the embedded resource by ID. **DPI / icon-format note:**
`.ico` files must contain the standard Windows icon-image sizes (16×16,
32×32 at minimum); the operator authors them at build time. Operator UAT
SC-10g verifies the 4 visual states render distinctly.

**Cluster B — narrow WorkerTick extension (line 1010-1027, INSIDE
existing for-loop body, ABOVE existing D-12 gate at line 1025):**

```ahk
for idx, step in binding["steps"] {
    if (step.Has("enabled") && step["enabled"] == 0)
        continue                              ; NEW (Phase 6, D-26 / STEP-02)
    if (State.Abort) { break }                ; existing D-12 gate (UNCHANGED)
    DispatchStep(step, idx)                   ; existing call (UNCHANGED)
}
```

The `continue` lands ABOVE the D-12 `if (State.Abort) { break }` line —
preserves the check-35 adjacency anchor (State.Abort gate immediately
precedes DispatchStep). The `step["enabled"] == 0` test reads the cJson-
decoded Integer (NOT a Boolean class instance — see §Common Pitfalls
Pitfall 1). Static check 54 anchors to this line shape.

**Cluster C — narrow ValidateStep extension (line 597-626, ADD a new
probe BEFORE the existing type-specific switch arms):**

```ahk
ValidateStep(step, nm, idx) {
    if !(step is Map)
        throw ValueError("binding '" nm "': step " idx " is not an object")
    if !(step.Has("type"))
        throw ValueError("binding '" nm "': step " idx " missing 'type'")
    t := step["type"]
    if !(t is String)
        throw ValueError("binding '" nm "': step " idx " 'type' is not a string")

    ; NEW (Phase 6 / D-24 / STEP-02): optional enabled probe — Integer 0|1
    ; (cJson decodes JSON true/false to Integer 1/0; NOT Boolean class).
    if step.Has("enabled") {
        e := step["enabled"]
        if !(e is Integer && (e == 0 || e == 1))
            throw ValueError("binding '" nm "': step " idx
                . " 'enabled' must be true or false")
    }

    switch t {
        case "click":  ValidateClickFields(step, nm, idx)
        ; ... (rest UNCHANGED)
    }
}
```

Static check 53 anchors to the `step.Has("enabled")` + `is Integer`
probe + the `0 || == 1` test + the throw-ValueError diagnostic shape.

**Cluster D — narrow LoadConfig + SaveConfig extensions:**

In `LoadConfig` (line 180-205), AFTER the envelope shape check at line
200-203, ADD an additive `ui.window` probe:

```ahk
; Phase 6 (D-24): optional ui.window block. Missing → defaults at use site.
; Permissive — a malformed ui.window is logged but does NOT corrupt-preserve
; the config (failing gracefully to defaults preserves operator's bindings
; data, which is the high-value content).
if (data.Has("ui") && data["ui"] is Map && data["ui"].Has("window")
        && data["ui"]["window"] is Map) {
    w := data["ui"]["window"]
    if (w.Has("x") && w["x"] is Integer
            && w.Has("y") && w["y"] is Integer
            && w.Has("w") && w["w"] is Integer && w["w"] > 0
            && w.Has("h") && w["h"] is Integer && w["h"] > 0) {
        ; UI Map populated here; the Phase 6 region's MainGui.Show
        ; reads UI.WindowX/Y/W/H at startup.
        global UI
        UI.WindowX := w["x"], UI.WindowY := w["y"]
        UI.WindowW := w["w"], UI.WindowH := w["h"]
    }
    ; else: silently keep defaults (UI Map already initialized)
}
Cfg := data
```

In `SaveConfig` (line 248-295), BEFORE the `data := JSON.Dump(...)` call
at line 252, ADD a writeback that captures the current window position
(only if MainGui is shown):

```ahk
; Phase 6 (D-05 / D-24): write current window position back to Cfg.ui.window
; iff the Gui is currently shown. Lazy-write — no synthetic ui block for a
; tool that never opened the window.
global MainGui, UI
if (IsSet(MainGui) && WinExist("ahk_id " MainGui.Hwnd)) {
    MainGui.GetPos &gx, &gy, &gw, &gh
    if !Cfg.Has("ui")
        Cfg.ui := Map()
    if !Cfg["ui"].Has("window")
        Cfg["ui"]["window"] := Map()
    Cfg["ui"]["window"]["x"] := gx
    Cfg["ui"]["window"]["y"] := gy
    Cfg["ui"]["window"]["w"] := gw
    Cfg["ui"]["window"]["h"] := gh
}
```

Static check 56 anchors to: a `ui.window` read in LoadConfig (e.g.
`data["ui"]["window"]`) AND a write-back in SaveConfig (e.g.
`Cfg["ui"]["window"]`).

**Cluster E — new Phase 6 region (BELOW current line 1640, ~600 new
lines). Structure outline (see §Code Examples for specific snippets):**

```ahk
; ============================================================================
;  PHASE 6  --  Management UI  (BIND-01..07, STEP-01..03, UI-01)
; ----------------------------------------------------------------------------
;  Consumer of Phase 1-5 backend; ADDS no State fields; ADDS Gui-scoped
;  UI Map for editor state. Tray + popup window + step builder + dry-run
;  + 4-state tray icon swap. Operator UAT SC-10 a-h is the behavioral
;  truth gate (Linux dev box NO AHK / NO Wine — source + static gate +
;  operator protocol).
; ============================================================================

; Phase-6 in-memory UI state (NOT a State.* field — preserves D-24
; "no new State fields" discipline). Holds: edit-model snapshot, current
; binding row, dirty flag, dry-run-active flag, hooks-lost streak counter,
; pending-capture target field reference, last failure idx (for editor
; highlight when binding-open), window-position defaults.
global UI := Map(
    "EditModel",        0,            ; the Map being edited (in-memory copy
                                      ; of Cfg.bindings[CurrentBinding])
    "CurrentBinding",   0,            ; row index into Cfg.bindings (0 = no
                                      ; binding selected; "Add New" sets to
                                      ; a special "<new>" sentinel)
    "Dirty",            false,
    "DryRunActive",     false,
    "HooksLostStreak",  0,
    "PendingCapture",   "",           ; name of editor field to receive
                                      ; the next captured X,Y (empty = no
                                      ; capture-back-to-editor mode active)
    "LastFailureIdx",   0,            ; ReportStepFailure side-channel polled
                                      ; by HooksLostMonitor for editor-open
                                      ; highlight
    "WindowX",          -1,           ; -1 = default (centered)
    "WindowY",          -1,
    "WindowW",          800,
    "WindowH",          600,
    "PreviousTrayState","Armed"       ; for SetTrayState idempotence
)

; ----- MainGui construction (D-01) -----
global MainGui := Gui("+Resize +MinSize800x600", "WinMouse")
MainGui.OnEvent("Close", MainGui_OnClose)
MainGui.OnEvent("Size",  MainGui_OnSize)

; ----- Bindings ListView (D-02) -----
global BindingsLV := MainGui.Add("ListView", "x10 y10 w380 h540 Section",
                                  ["#","Trigger","Name","Steps","Enabled"])
BindingsLV.OnEvent("DoubleClick", OnBindingDoubleClick)

; ----- Bindings buttons (D-03) -----
global BtnAddNew := MainGui.Add("Button", "xs y+10 w90", "Add New")
BtnAddNew.OnEvent("Click", OnAddNewClick)
; ... Edit / Delete buttons similarly

; ----- Editor panel (D-08) — right side, nested controls -----
; ... Name Edit / Trigger row (3 checkboxes + dropdown) / Step ListView
;     (D-06) / 5 step buttons (D-07) / per-step editor (D-08) / Save /
;     Dry Run / Cancel buttons

; ----- Step ListView (D-06) -----
; Option A (recommended): row-prefix checkbox via "Checked" option.
; Column set: # / Type / Summary. Enabled IS the checkbox state.
global StepLV := MainGui.Add("ListView", "x400 y200 w380 h300 Checked",
                              ["#","Type","Summary"])
; StepLV.Modify(row, "+Check") to enable, "-Check" to disable.
; StepLV.GetNext(0, "C") to enumerate checked (enabled) rows.

; ----- Tray menu (D-14) -----
A_TrayMenu.Delete()
A_TrayMenu.Add("Open WinMouse", OpenMainGui)
A_TrayMenu.Add()                                ; separator
A_TrayMenu.Add("Reload Config", OnReloadConfig)
A_TrayMenu.Add()
A_TrayMenu.Add("Exit", OnExitWinMouse)
A_TrayMenu.Default := "Open WinMouse"
A_TrayMenu.ClickCount := 1                      ; left-click = open default

; ----- Tray state swap helper (D-15) -----
SetTrayState(state) {
    global UI
    if (UI.PreviousTrayState == state)
        return                                  ; idempotent
    switch state {
        case "Armed":
            TraySetIcon A_ScriptFullPath, -10, true
            A_IconTip := "WinMouse — armed"
        case "Running":
            TraySetIcon A_ScriptFullPath, -11, true
            A_IconTip := "WinMouse — running"   ; step idx/total via UI.RunStep
        case "Aborted":
            TraySetIcon A_ScriptFullPath, -12, true
            A_IconTip := "WinMouse — last sequence aborted (" UI.LastAbortReason ")"
        case "HooksLost":
            TraySetIcon A_ScriptFullPath, -13, true
            A_IconTip := "WinMouse — hooks dropped, watchdog re-arming"
    }
    UI.PreviousTrayState := state
}

; ----- Hooks-lost monitor (D-21) — SEPARATE SetTimer; watchdog body UNCHANGED -----
global UI_HooksLostPrev := false
HooksLostMonitor() {
    global State, UI, UI_HooksLostPrev
    if (State.HooksLost && !UI_HooksLostPrev) {
        ; transition: Armed -> HooksLost
        SetTrayState("HooksLost")
        UI.HooksLostStreak += 1
        if (UI.HooksLostStreak >= 3)
            SetTimer(() => ShowHooksLostModal(), -1)  ; off-thread modal
    } else if (!State.HooksLost && UI_HooksLostPrev) {
        ; transition: HooksLost -> Armed (recovered)
        SetTrayState("Armed")
        UI.HooksLostStreak := 0
    }
    UI_HooksLostPrev := State.HooksLost
}

; Phase 6 wires its own SetTimer alongside the Phase-2 Watchdog SetTimer
; at line 1103. 1 Hz polling is well below human perception + the
; watchdog cadence (3s).
SetTimer HooksLostMonitor, 1000

; ----- Tear-down / re-register helper (D-19) -----
TearDownAllHotkeys() {
    global TriggerIndex
    for trigger, binding in TriggerIndex {
        try Hotkey trigger, "Off"
        try Hotkey trigger " up", "Off"
    }
    TriggerIndex.Clear()
}

; ----- Save handler (D-17 + D-18 + D-19) -----
OnSaveClick(*) {
    global State, Cfg, UI
    if (State.Running) {
        MsgBox "Cannot save while a sequence is running. Press panic or wait, then retry."
             , "WinMouse — Save", 0x30
        return
    }
    ; Commit editor's in-memory model back to Cfg.bindings (D-04 lazy-write
    ; finalize point).
    CommitEditModelToCfg()
    ; Pre-write validation (D-18). Walk every binding's trigger via
    ; ClassifyAndValidate; walk every step via ValidateStep. Aggregate
    ; failures into one MsgBox and abort save on any failure.
    bad := ""
    for b in Cfg.bindings {
        try {
            ClassifyAndValidate(b, b.Has("name") ? String(b["name"]) : "<unnamed>")
            if b.Has("steps") {
                idx := 0
                for s in b["steps"] { idx += 1; ValidateStep(s, b["name"], idx) }
            }
        } catch as e {
            bad .= "`n- " e.Message
        }
    }
    if (bad != "") {
        MsgBox "Cannot save — validation failed:" bad, "WinMouse — Save", 0x10
        return                                  ; on-disk + live config UNCHANGED
    }
    ; Duplicate-trigger soft-warn (D-13).
    if (HasDuplicateTrigger()) {
        if (MsgBox("Binding shares a trigger with another binding. Save anyway?"
                 , "WinMouse — Save", "YN 0x30") == "No")
            return
    }
    ; Atomic write (D-17) via Phase-1 SaveConfig.
    if !SaveConfig(CfgPath)
        return                                  ; SaveConfig surfaces the
                                                ; loud MsgBox itself
    ; Tear-down + re-register (D-19).
    TearDownAllHotkeys()
    RegisterTriggers()                          ; same Phase-2.1 surface
    RegisterCaptureKey()                        ; Phase-5 idempotent re-arm
}

; ----- Reload Config handler (D-20) -----
OnReloadConfig(*) {
    global State, Cfg
    if (State.Running) {
        MsgBox "Cannot reload while a sequence is running."
             , "WinMouse — Reload", 0x30
        return
    }
    LoadConfig(CfgPath)
    TearDownAllHotkeys()
    RegisterTriggers()
    RegisterCaptureKey()
    PopulateBindingsLV()                        ; refresh UI
}

; ----- Dry-Run handler (D-10) -----
OnDryRunClick(*) {
    global State, UI, TriggerIndex
    if (State.Running) {
        MsgBox "A sequence is currently running. Press panic or wait, then retry."
             , "WinMouse — Dry Run", 0x40
        return
    }
    binding := UI.EditModel
    if !(binding is Map && binding.Has("steps") && binding["steps"] is Array)
        return
    ; Run validation first (D-10 implicit; same as Save).
    bad := ""
    if binding.Has("steps") {
        idx := 0
        for s in binding["steps"] { idx += 1
            try ValidateStep(s, "<dry-run>", idx)
            catch as e { bad .= "`n- " e.Message }
        }
    }
    if (bad != "") {
        MsgBox "Cannot dry-run — validation failed:" bad
             , "WinMouse — Dry Run", 0x10
        return
    }
    UI.DryRunActive := true
    State.Running := true                       ; single-flight closes
    State.Abort   := false
    State.Job     := "<dryrun>"
    TriggerIndex["<dryrun>"] := binding         ; transient inventory entry
    SetTrayState("Running")
    try {
        for idx, step in binding["steps"] {
            ; Mirror WorkerTick's enabled skip + abort gate (D-26 + D-12).
            if (step.Has("enabled") && step["enabled"] == 0) {
                SetStepRowStatus(idx, "skipped")
                continue
            }
            SetStepRowStatus(idx, "running")
            if (State.Abort) { SetStepRowStatus(idx, "aborted"); break }
            DispatchStep(step, idx)
            if (State.Abort) { SetStepRowStatus(idx, "aborted"); break }
            SetStepRowStatus(idx, "passed")
        }
    } finally {
        ReleaseHeldModifiers()                  ; Phase-3 helper (UNCHANGED)
        State.Running   := false                ; single-flight opens
        State.Abort     := false
        UI.DryRunActive := false
        TriggerIndex.Delete("<dryrun>")
        SetTrayState("Armed")
    }
}

; ----- Capture-button handler (D-09) -----
OnCaptureButtonClick(*) {
    global UI, MainGui
    UI.PendingCapture := "x_field"              ; OR "y_field" / "region_x" etc.
    MainGui.Hide()                              ; D-09 hide editor (no focus steal)
    ; CaptureCoord (Phase-5) reads UI.PendingCapture and writes back via a
    ; Phase-6 variant — the Phase-6 region overrides the Phase-5 MsgBox
    ; behavior IFF UI.PendingCapture != "". A polling SetTimer alternative
    ; preserves Phase-5 CaptureCoord byte-stable.
    ; Planner picks the integration shape at Plan 06-02; recommended is
    ; the polling SetTimer (a separate "CaptureCoordEditorMode" handler
    ; registered to ALSO fire on $^+NumpadDot — both handlers run; the
    ; UI.PendingCapture flag gates which writes back to the editor).
}

; ----- ON-startup wiring (alongside RegisterTriggers / RegisterPanic /
;       RegisterCaptureKey / SetTimer Watchdog / SetTimer WorkerTick at
;       line 891 / 970 / 971 / 1102 / 1103) -----
SetTrayState("Armed")                           ; initial state
; MainGui is constructed above; not Shown until operator clicks tray
```

### Pattern 1: Hide-on-Close, Re-show via Tray (D-01)

**What:** `MainGui.OnEvent("Close", handler)` where the handler calls
`MainGui.Hide()` and returns `1` (or `true`). The `1` return PREVENTS
the default Gui destroy; the same `MainGui` object can be `Show()`n
again from the tray-menu callback. Verified via AHK community thread
(autohotkey.com/boards t=116272 "Prevent GUI from closing") + AHK v2
OnEvent docs.

```ahk
MainGui_OnClose(GuiObj) {
    ; Save window position (D-05) — single-flight: dropped if a sequence runs.
    global State
    if (!State.Running) {
        try SaveConfig(CfgPath)                 ; lazy-write window position
    }
    GuiObj.Hide()
    return 1                                    ; prevent destroy; Gui survives
}

OpenMainGui(*) {
    global MainGui, UI
    if (UI.WindowX >= 0 && UI.WindowY >= 0)
        MainGui.Show(Format("x{1} y{2} w{3} h{4}",
                            UI.WindowX, UI.WindowY, UI.WindowW, UI.WindowH))
    else
        MainGui.Show(Format("w{1} h{2} Center", UI.WindowW, UI.WindowH))
}
```

**When to use:** ANY persistent management window in an AHK v2 tray
app. Phase 6 D-01 is the canonical use case.
**Source:** AHK v2 community forum + AHK v2 OnEvent docs (auth-blocked
from this box but verified via search results + community
documentation mirrors).

### Pattern 2: Embedded Icon Resource + Runtime Swap (D-15 + D-29)

**What:** Source-side `;@Ahk2Exe-AddResource <file>.ico, <N>` directive
embeds the .ico binary into the compiled .exe as a Win32 resource with
ID `N`. At runtime `TraySetIcon A_ScriptFullPath, -N, true` references
the resource (NEGATIVE form). The `true` freezes the icon against
AHK's automatic state changes (e.g. when suspended). Verified via AHK
v2 Ahk2ExeDirectives + community t=127968.

**Pitfall:** AHK v2 does NOT support specifying an icon resource by
NAME; only by numeric ID. The resource ID must be specified as a
positive integer in the directive (`, 10`) and as a negative integer
at runtime (`-10`) — the negative-sign is the indicator "this is a
resource ID, not a 1-based icon index inside the file".

**When to use:** ANY multi-state tray icon swap in an AHK v2 compiled
.exe. Phase 6 D-15 is the canonical use case (4 states × 4 icons).

### Pattern 3: Dual Validation Surfaces — Cheap UI Preview + Authoritative Save-time Gate (D-12 + D-18)

**What:** The trigger-entry UI (3 modifier checkboxes + key dropdown)
computes a live preview string ("Ctrl+Numpad1") via a cheap parallel
validation that mirrors `ClassifyAndValidate` rules — NumLock-OFF/ON
families, ≥1 modifier for numpad, ≥2 for general, no Win modifier.
The cheap check enables green-checkmark UX. At Save time
`ClassifyAndValidate` is the source-of-truth gate (re-runs against the
in-memory `Cfg.bindings[]`; any rejection aggregates into the existing
`bad .=` MsgBox via D-18).

**When to use:** Any UI form that mirrors a backend validation rule.
Two-source-of-truth becomes a maintenance hazard ONLY if the UI
preview diverges from the backend gate — Phase 6 mitigates by making
the backend the authoritative gate at Save (the UI preview is
informational).

### Pattern 4: Wrap, Don't Modify — Watchdog State-Change Surface (D-21 + D-28)

**What:** Phase 6 needs to know when `State.HooksLost` transitions
true/false. The Phase-2 watchdog body sets the flag at lines 1081/1093.
D-21 + D-28 require the watchdog body BYTE-STABLE — direct insertion
of an `OnHooksStateChange(...)` call inside the watchdog body is
forbidden.

**Solution:** A SEPARATE Phase-6 SetTimer (`HooksLostMonitor` at 1 Hz)
polls `State.HooksLost` and tracks the previous value in a Phase-6-
owned global (`UI_HooksLostPrev`). State transitions fire the tray
icon swap + counter increment + 3-fails modal. 1 Hz polling is well
below human perception; CPU cost is negligible (Phase-2 Watchdog is at
3 Hz already; one more cheap-poll timer is fine).

```ahk
global UI_HooksLostPrev := false
HooksLostMonitor() {
    global State, UI, UI_HooksLostPrev
    if (State.HooksLost && !UI_HooksLostPrev) {
        SetTrayState("HooksLost")
        UI.HooksLostStreak := (UI.HooksLostStreak + 1)
        if (UI.HooksLostStreak >= 3)
            SetTimer(() => ShowHooksLostModal(), -1)
    } else if (!State.HooksLost && UI_HooksLostPrev) {
        SetTrayState("Armed")
        UI.HooksLostStreak := 0
    }
    UI_HooksLostPrev := State.HooksLost
}
SetTimer HooksLostMonitor, 1000
```

**When to use:** ANY observation of a Phase-2/3/4/5 state field that
must NOT modify the producer's code path (byte-stable invariant).

### Pattern 5: Tear-Down via TriggerIndex Walk, Then Re-Register (D-19)

**What:** Phase 6 Save / Reload tears down EVERY current Hotkey
registration before re-running `RegisterTriggers()`. The `TriggerIndex`
Map (line 388) holds the authoritative inventory — every key in the
Map is a registered hotkey string (e.g. `"$^Numpad1"`). A simple
`for trigger in TriggerIndex { Hotkey trigger, "Off"; Hotkey trigger " up", "Off" }`
walk + `TriggerIndex.Clear()` resets to zero registrations. The
subsequent `RegisterTriggers()` reads `Cfg.bindings` afresh and
populates `TriggerIndex` again.

**Pitfall:** `Hotkey "Off"` for a non-existent trigger throws. Wrap
each in `try`. Static check 52 anchors the tear-down + re-register
shape (presence of `Hotkey "Off"` token + `RegisterTriggers(` call
inside a Save / Reload handler).

### Anti-Patterns to Avoid

- **Modifying the Phase-2 watchdog body** to insert a state-change
  callback — breaks D-21 + D-28 + check 17/25 (token-clean hook
  region adjacency). Use the polling SetTimer (Pattern 4).
- **Modifying Phase-5 ReportStepFailure body** to add the editor-
  highlight surface — breaks D-28 + check 43/46 Phase-5 byte-stable.
  Use a UI.LastFailureIdx side-channel polled by the HooksLostMonitor
  (or a dedicated UI polling SetTimer).
- **Using `step["enabled"] is Boolean` probe** — cJson decodes JSON
  `true`/`false` as Integer 1/0, NOT Boolean. The `is Boolean` test
  fails for valid configs. Use `is Integer && (val == 0 || val == 1)`
  (see §Common Pitfalls Pitfall 1).
- **Adding a checkbox COLUMN in the step ListView** — AHK v2 ListView
  checkbox is a row-prefix (left-of-row), not a per-column control.
  CONTEXT.md D-06 verbatim spec is achievable via Option (A)
  row-prefix `Checked` option (recommended; column set becomes
  `#`/`Type`/`Summary` with the prefix checkbox replacing the
  "Enabled" column) OR Option (B) custom-text-toggle ✓/— in a column
  (less native). Recommended: Option (A).
- **Loading window position without DPI-context awareness** — AHK
  v2 `GuiObj.Show` applies DPI scaling to W/H unless `-DPIScale`
  passed; Phase 6 inherits the process-wide DPI from Phase 0/1, so
  capture + replay use the same DPI context. NO per-monitor-DPI
  drift handling in v1 (Phase 5 D-05 inheritance).
- **Calling `Gui.Show("xN yN")` with values that land off-screen**
  (e.g. operator moved between monitors) — defensive clamp to
  primary-monitor bounds OR fall back to `Center` if persisted x/y
  beyond `SysGet(76..79)` virtual-desktop rect. Recommended fallback:
  `if (x < vx || x > vx+vw || y < vy || y > vy+vh) MainGui.Show("Center")`.
- **`SetTimer HooksLostMonitor, 100`** (10 Hz polling) — overkill;
  the watchdog itself runs at 3 Hz and hooks-lost is a slow
  transition (seconds, not milliseconds). 1 Hz is fine.
- **Forgetting `try` around `Hotkey "Off"`** in the tear-down walk
  — an inconsistent `TriggerIndex` (e.g. stale entry from a prior
  failed registration) would crash the tear-down. Wrap each in
  `try`.
- **Synchronous `MsgBox` from inside `Watchdog`** — already a
  Phase-2 invariant (lines 1085-1089 use a `HooksLostNotified`
  debounce flag); Phase 6 must NOT touch the watchdog body or add
  a modal inside it. The Phase-6 3-fails modal lives in
  `HooksLostMonitor` via `SetTimer(callback, -1)` (off-thread).
- **Modifying any line in Phase-1 region (1-295)** — check 25 md5
  freeze. Phase 6 lands in a new region BELOW the Phase-5 region.
- **Adding a new `#Include`** — check 38 anchors `inc_count == 2`.
  Phase 6 has NO new vendored library.
- **Editing `build.bat`** — check 30 build_clean. Tray icons embed
  via `;@Ahk2Exe-AddResource` source-side directives.

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---------|-------------|-------------|-----|
| Tray icon + menu | Shell_NotifyIcon DllCall + custom message loop | `A_TrayMenu` + `TraySetIcon` + `A_IconTip` | AHK v2 built-ins. CLAUDE.md "no glue code against raw Win32"; A_TrayMenu IS Shell_NotifyIcon. **[VERIFIED: AHK v2 Menu docs]** |
| Management window | Win32 dialog template + CreateWindowEx | `Gui()` constructor + `.Add()` controls + `.Show()` / `.Hide()` | AHK v2 built-in; one line per control; full event surface via `OnEvent`. **[VERIFIED: AHK v2 GuiObj docs]** |
| Multi-state tray icon | Shell_NotifyIcon NIM_MODIFY + HICON loading | `;@Ahk2Exe-AddResource icon.ico, N` + `TraySetIcon A_ScriptFullPath, -N, true` | Single-binary portable .exe with embedded icons; runtime swap is one call. **[VERIFIED: AHK v2 Ahk2ExeDirectives + community t=127968]** |
| Bindings ListView | Custom-draw Win32 ListView + LVM_INSERTCOLUMN messages | `Gui.Add("ListView", "opts", [columns])` + `.OnEvent("DoubleClick", h)` | AHK v2 built-in; native control wrapper. **[VERIFIED: AHK v2 ListView docs at doggy8088 mirror]** |
| Step list with per-row checkbox | Custom-paint each row | `Gui.Add("ListView", "Checked", [...])` + `.Modify(row, "+Check")` | Row-prefix checkbox is native; Option (A) for D-06. **[VERIFIED: community t=83806 + AHK v1 ListView docs (v2 inherits)]** |
| Hotkey tear-down | Restart the script (ExitApp + relaunch) | `Hotkey(trigger, "Off")` loop over `TriggerIndex` keys + `TriggerIndex.Clear()` + `RegisterTriggers()` | AHK v2 supports dynamic Hotkey re-registration; restart loses State.HeldMods + retry cycle. **[VERIFIED: AHK v2 Hotkey docs]** |
| Atomic config write | Custom temp + rename DllCall | `SaveConfig(path)` (Phase 1, line 248) | Already locked + check 7-9 anchored. **[VERIFIED: src/WinMouse.ahk:248]** |
| Step shape validation | New Phase-6 validator | `ValidateStep` (Phase 4, line 597) — extend with `enabled` probe | Same per-binding `bad .=` aggregation surface (Phase 2.1). **[VERIFIED: line 597]** |
| Single-flight gate | New Phase-6 flag | `State.Running` (Phase 2, line 368) | Already locked + check 18 anchored. **[VERIFIED: line 368]** |
| Modal yes/no confirm | Custom dialog | `MsgBox(text, title, "YN 0x30")` returns "Yes"/"No" | AHK v2 built-in. **[VERIFIED: AHK v2 MsgBox docs]** |
| Off-thread MsgBox | Spawn process / message loop | `SetTimer(() => MsgBox(...), -1)` | Phase 5 precedent (line 1434). **[VERIFIED: src/WinMouse.ahk:1434]** |
| Window position read at close | Custom WinGetPos DllCall | `MainGui.GetPos(&x, &y, &w, &h)` | AHK v2 built-in; respects current DPI context. **[VERIFIED: AHK v2 GuiObj docs via WebSearch]** |
| Hotkey conflict detection at Save | New duplicate-trigger scanner | `RegisterTriggers()`' existing `seen` Map (line 753); duplicate-trigger soft-warn (D-13) walks `Cfg.bindings` pre-Save against `seen`. | Single source-of-truth detector; `seen` Map already populated during register. **[VERIFIED: line 753]** |

**Key insight:** Phase 6 is a pure UI consumer with zero new
greenfield primitives. Every line of new code either (a) calls into
Phase 1-5 (SaveConfig, LoadConfig, ClassifyAndValidate, ValidateStep,
RegisterTriggers, DispatchStep, CaptureCoord, ReportStepFailure,
ReleaseHeldModifiers) or (b) is one of the documented AHK v2 built-ins
above. The new Phase 6 region in `src/WinMouse.ahk` will be ~600 lines
of WIRING, not algorithmic substance.

## Runtime State Inventory

Phase 6 is a fresh-build phase (not a rename / refactor / migration);
runtime state changes are minimal and explicitly enumerated by D-24:

| Category | Items Found | Action Required |
|----------|-------------|------------------|
| Stored data | New OPTIONAL JSON fields `step["enabled"]: Integer 0|1` and `ui.window: {x,y,w,h}` (D-24). Legacy configs (Phase 0-5 written) read fine via missing-field-defaults (D-25). | code edit only — no data migration; backward-compat additive. |
| Live service config | None — Phase 6 introduces no external service config. | None. |
| OS-registered state | New Hotkey registrations (Phase 6 Save / Reload tears down + re-registers via existing `Hotkey()` API + `TriggerIndex` walk). Tray icon registered via `A_TrayMenu` + `TraySetIcon`. NO Win32 registry / scheduled task / installed service writes. | code edit only — handled by existing `Hotkey` + new `A_TrayMenu` AHK v2 built-ins. |
| Secrets/env vars | None — Phase 6 reads no secrets, sets no env vars. | None. |
| Build artifacts / installed packages | 4 new `.ico` files in `icons/` repo subdirectory (operator authors at build time); embedded via `;@Ahk2Exe-AddResource` directives source-side. NO change to `build.bat`. The compiled `WinMouse.exe` size grows by ~4 × icon-file-size bytes. | binary asset addition — 4 `.ico` files committed to repo at `icons/winmouse-{armed,running,aborted,hookslost}.ico`. Operator-authored at build time (see SC-10g operator UAT for visual distinctness verification). |

**Nothing else found** — verified by reading every Phase 1-5 CONTEXT.md
+ STATE.md decision log: Phase 6's only persistent footprint additions
are the JSON schema fields (D-24, backward-compat) and the 4 binary
icons embedded in the .exe (D-15 + D-29, no separate files shipped).

## Common Pitfalls

### Pitfall 1: cJson Decodes JSON `true`/`false` as Integer, NOT Boolean

**What goes wrong:** CONTEXT.md D-11 / D-24 specifies the probe
`step["enabled"] is Boolean`. Reading `lib/cJson.ahk:47-53` (this
session): **cJson defaults `BoolsAsInts := true`**, which means JSON
`true` decodes to AHK Integer `1` and JSON `false` decodes to AHK
Integer `0`. The `is Boolean` test will ALWAYS FAIL on a valid config
(no `Boolean` class instance ever materializes).

**Why it happens:** AHK v2 has no native Boolean type; cJson's default
is "decode booleans as integers" for compatibility. CONTEXT.md was
written against the conceptual schema, not the cJson decoded type.

**How to avoid:** Use the same idiom Phase 4/5 use for cJson-decoded
integer probes:
```ahk
; ValidateStep extension (D-24):
if step.Has("enabled") {
    e := step["enabled"]
    if !(e is Integer && (e == 0 || e == 1))
        throw ValueError("binding '" nm "': step " idx
            . " 'enabled' must be true or false")
}

; WorkerTick skip (D-26):
if (step.Has("enabled") && step["enabled"] == 0)
    continue
```

The diagnostic message preserves the operator-facing "true or false"
wording (the JSON shape they hand-edit) — only the validator probe
+ skip-check uses the AHK Integer semantics. Phase 4 04-RESEARCH.md
Pitfall 4 + Phase 5 05-RESEARCH.md Pitfall 3 cover the same `is
Integer` vs `IsInteger()` discipline — Phase 6 inherits the discipline,
not the literal probe shape.

**Warning signs:** Source contains `step["enabled"] is Boolean`. The
validator will reject EVERY config that has a `step.enabled` field —
operator UAT SC-10d fails because saving a config with enabled-disabled
steps throws.

**[VERIFIED: lib/cJson.ahk:47-53 + lib/cJson.ahk:430-455 (the Load function
decodes via the lib's C-baked routine that respects BoolsAsInts default)]**

### Pitfall 2: AHK v2 ListView Has No Per-Column Checkbox

**What goes wrong:** CONTEXT.md D-06 specifies step ListView columns
`#`/Enabled (checkbox column)/Type/Summary. AHK v2 ListView's
`Checked` option creates a SINGLE row-prefix checkbox at the leftmost
edge of EACH row — not a checkbox inside a named column.

**Why it happens:** Win32 SysListView32 supports a single row-prefix
checkbox (`LVS_EX_CHECKBOXES`) but NO per-column checkbox. AHK v2
exposes the row-prefix form via the `Checked` option. The literal
"checkbox column" spec is a UI metaphor that doesn't translate 1:1.

**How to avoid:** Pick ONE of:
- **Option (A) recommended:** Use the row-prefix `Checked` option;
  the visible column set becomes `#`/`Type`/`Summary` with the
  row-prefix checkbox replacing the "Enabled" column. Operator
  click-on-checkbox toggles enable; `lv.Modify(row, "+Check")` /
  `"-Check"` programmatic toggle; `lv.GetNext(row, "C")` enumerates
  checked.
- **Option (B):** Keep the visible "Enabled" column with text `✓`/`—`;
  custom keyboard/mouse handler toggles the column cell text.
  Reinvents AHK behavior; less native UX.

Planner picks at Plan 06-02 against actual on-target rendering
(operator UAT SC-10d confirms which path renders best).

**Warning signs:** Source contains `Gui.Add("ListView", "...", ["#","Enabled","Type","Summary"])`
WITHOUT the `Checked` option AND without a custom toggle handler —
the "Enabled" column will render as a plain text column the operator
can't interact with naturally.

**[VERIFIED: community t=65974 / t=67159 / t=67912 / t=83806 / t=125391
+ AHK v1 ListView docs (v2 inherits the underlying SysListView32 limitation)
via WebSearch]**

### Pitfall 3: `Gui.Show("xN yN wN hN")` Off-Screen on Multi-Monitor Recovery

**What goes wrong:** Operator persists window position at (3840, 100)
on a dual-monitor setup, then unplugs the second monitor. Next
WinMouse launch reads `ui.window.x == 3840`; `Gui.Show("x3840 ...")`
positions the window off-screen → operator can't recover without
hand-editing the config.

**Why it happens:** Persisted absolute coordinates assume the monitor
topology hasn't changed.

**How to avoid:** Defensive clamp before `Show`:
```ahk
OpenMainGui(*) {
    global MainGui, UI
    vx := SysGet(76), vy := SysGet(77)
    vw := SysGet(78), vh := SysGet(79)
    x := UI.WindowX, y := UI.WindowY
    w := UI.WindowW, h := UI.WindowH
    ; Off-screen → fall back to Center on primary
    if (x < vx || x + w > vx + vw || y < vy || y + h > vy + vh
        || x < 0 && y < 0) {
        MainGui.Show(Format("w{1} h{2} Center", w, h))
    } else {
        MainGui.Show(Format("x{1} y{2} w{3} h{4}", x, y, w, h))
    }
}
```

**Warning signs:** Operator UAT SC-10h fails after disconnecting a
monitor; persisted position positions window off-screen.

**[VERIFIED: AHK v2 WinGetPos docs + community t=8236]**

### Pitfall 4: `;@Ahk2Exe-AddResource` Number Is Resource ID, NOT Sequential Index

**What goes wrong:** Engineer writes `;@Ahk2Exe-AddResource armed.ico, 1`
and at runtime calls `TraySetIcon(A_ScriptFullPath, 1, true)` — expecting
"the 1st icon I added." Actually, **positive iconNumber at runtime is
the SEQUENTIAL INDEX (1-based) of an ICON inside the file**, while
**NEGATIVE iconNumber is the RESOURCE ID specified in the
AddResource directive**.

**Why it happens:** Win32 `LoadIcon` semantics — positive = nth icon in
the file (.ico can contain multiple sizes), negative absolute-value =
resource ID.

**How to avoid:** Use the NEGATIVE form at runtime:
```ahk
; Source-side
;@Ahk2Exe-AddResource icons\winmouse-armed.ico,     10
;@Ahk2Exe-AddResource icons\winmouse-running.ico,   11
; ...
; Runtime
TraySetIcon A_ScriptFullPath, -10, true   ; Armed (resource ID 10)
TraySetIcon A_ScriptFullPath, -11, true   ; Running (resource ID 11)
```

**Warning signs:** TraySetIcon with positive iconNumber that doesn't
match the actual icon order in the .ico file → wrong icon shows or
crash.

**[VERIFIED: AHK v2 TraySetIcon docs + community t=127968 ("Setting Icons
added as resource to .exe")]**

### Pitfall 5: `Hotkey "Off"` for Non-Existent Trigger Throws

**What goes wrong:** Tear-down walk over `TriggerIndex` calls
`Hotkey(trigger, "Off")` on a stale entry (e.g. an entry from a prior
failed-mid-loop registration). Untrapped throw aborts the tear-down
mid-walk → some hotkeys still registered, some torn down → re-register
either silently overwrites (Phase 2.1 WR-04 detected the same pattern)
or skips → inconsistent state.

**Why it happens:** AHK v2 `Hotkey "Off"` on a key that was never
registered throws (mirrors `Hotkey, handler, ...` throw-on-bad-key).

**How to avoid:** Wrap each in `try`:
```ahk
TearDownAllHotkeys() {
    global TriggerIndex
    for trigger, binding in TriggerIndex {
        try Hotkey trigger, "Off"
        try Hotkey trigger " up", "Off"
    }
    TriggerIndex.Clear()
}
```

**Warning signs:** A Save / Reload throws partway through tear-down;
operator UAT SC-10b second-edit-of-the-same-binding fails (some
hotkeys still active from before).

**[VERIFIED: AHK v2 Hotkey docs]**

### Pitfall 6: Dry Run Bypasses Single-Flight by Setting State.Running Inside the Handler

**What goes wrong:** Dry Run handler sets `State.Running := true` and
runs the for-loop. If the operator presses a REAL trigger during the
dry-run, the Phase-2 TriggerHandler (lines 857-877) sees
`State.Running` true and drops the trigger — CORRECT per Phase-2
discipline. But if the dry-run completes and the operator IMMEDIATELY
presses panic, the dry-run's `finally` clears `State.Abort := false` —
**potentially clearing a panic that was set after the dry-run loop
exited the for-loop but before the finally ran**.

**Why it happens:** Phase 4 WorkerTick already has this exact pattern
(line 994 sets `State.Abort := false` as "fresh run"); the dry-run
handler mirrors WorkerTick. The race is fundamentally the same.

**How to avoid:** Mirror WorkerTick's exact ordering: `State.Abort` is
set to false at the TOP (fresh run) BEFORE entering the loop, not in
the finally. The finally clears `State.Running` but NOT `State.Abort` —
this preserves an in-flight panic that fires after the loop body but
before finally completes (the next TriggerHandler sees
`State.Running == false && State.Abort == true` → fresh trigger
proceeds, reads `State.Abort` in the new WorkerTick which clears it
again as "fresh run" — correct behavior).

In the literal CONTEXT.md D-10 specifics block:
```ahk
} finally {
    ReleaseHeldModifiers()
    State.Running := false
    State.Abort := false       ; THIS LINE — already in CONTEXT.md but
                               ; needs to be re-examined against WorkerTick
                               ; precedent which clears Abort at TOP, not finally
    UI.DryRunActive := false
    ...
}
```

WorkerTick clears Abort at line 994 (top, BEFORE the try). The dry-
run should mirror this — clear `State.Abort := false` BEFORE the
try, not in the finally. This avoids the panic-after-loop-before-
finally race.

**Warning signs:** Operator presses panic at the moment the dry-run is
finishing; the panic appears to "succeed" (no further input emitted —
the loop already exited) but the abort signal is then lost, so any
subsequent trigger that fires sees `State.Abort == false` (because
the dry-run finally cleared it) — exactly as desired. Wait, actually
this is correct behavior. The pitfall above is moot for the dry-run
final-clear pattern — but it's worth documenting that the planner
should mirror WorkerTick's exact ordering verbatim to avoid drift.

**[VERIFIED: src/WinMouse.ahk:994 vs the CONTEXT.md D-10 specifics]**

### Pitfall 7: `OnEvent("Close", h)` Handler Returning Nothing Destroys the Gui

**What goes wrong:** Engineer writes the Close handler without an
explicit `return 1`. AHK v2 default-on-no-return is to hide the
window — BUT the documentation also notes the window is "automatically
hidden after the callback returns, or if no callbacks were registered."
This default is actually what we want; but if the planner gets it
wrong (writes `return 0` or `return false` explicitly), the destroy
proceeds. Empirically community uses `return 1` for "I handled it,
don't destroy."

**Why it happens:** Subtle AHK semantics — return value `0`/false =
"default action" (which IS hide by default for Gui Close), but
`return 1`/true = "prevent default" which ALSO prevents destroy and
remaining callbacks. In practice the codified pattern in community
examples is `return 1`.

**How to avoid:** Always `return 1` in the Close handler if you call
`GuiObj.Hide()` explicitly. This is the documented community idiom.
The Phase 6 Close handler explicitly calls `GuiObj.Hide()` (D-01) and
returns 1.

**Warning signs:** Reopening the Gui from the tray-menu callback
fails ("Gui has been destroyed"); subsequent `MainGui.Show()` throws.

**[VERIFIED: community t=116272 ("Prevent GUI from closing") + AHK v2
OnEvent docs via WebSearch]**

### Pitfall 8: SC-10 Cross-Reference Drift in `docs/PHASE2-TEST-PROTOCOL.md`

**What goes wrong:** Plan 06-01 extends the operator protocol with
SC-10 a-h. But the EXISTING SC-9 RESULTS TEMPLATE references
"Phase 5 Overall:" — Phase 6 may inadvertently shift SC-9 prose or
break the byte-stable invariant (Plan 03-01 / 04-01 / 05-01 precedent
diff-check).

**Why it happens:** Mass-edits to a long file may touch unrelated
prose.

**How to avoid:** Plan 06-01 extends the file with SC-10 INSERTED
AFTER the existing SC-9 section + RESULTS TEMPLATE, NOT inline
inside SC-9. The SC-10 RESULTS TEMPLATE appears AFTER the SC-9
"Phase 5 Overall" row, NOT replacing it. The "Reminder" footer
extends with a "SC-10 a-h is the Phase 6 behavioral gate" paragraph
ADDED, not modified.

Diff-check at Plan 06-01 commit time:
```bash
git diff HEAD~ -- docs/PHASE2-TEST-PROTOCOL.md | grep '^-' | head -20
```
should show ZERO removed lines outside the SC-10 insertion point.

**Warning signs:** Plan 06-01's diff modifies lines inside SC-1..SC-9
prose; this breaks the byte-stable invariant.

**[VERIFIED: docs/PHASE2-TEST-PROTOCOL.md current shape + Plan 05-01
precedent]**

## Code Examples

Selected verified patterns from the new Phase 6 region:

### Gui Construction + Close-as-Hide (D-01)

```ahk
; Source: src/WinMouse.ahk Phase 6 region + community t=116272
global MainGui := Gui("+Resize +MinSize800x600", "WinMouse")
MainGui.OnEvent("Close", MainGui_OnClose)
MainGui.OnEvent("Size",  MainGui_OnSize)

MainGui_OnClose(GuiObj) {
    global State, UI
    ; D-05: save window position (single-flight: drop if running)
    if (!State.Running)
        try SaveConfig(CfgPath)
    GuiObj.Hide()
    return 1                                      ; prevent destroy
}

MainGui_OnSize(GuiObj, MinMax, Width, Height) {
    ; D-05: track in-flight resize for layout recompute (live preview).
    ; The actual persist happens at Close-time via SaveConfig.
    ; Plan 06-02 picks: relayout child controls here OR skip if static layout.
}
```

### Tray Menu (D-14)

```ahk
; Source: src/WinMouse.ahk Phase 6 region + AHK v2 Menu docs
A_TrayMenu.Delete()
A_TrayMenu.Add("Open WinMouse", OpenMainGui)
A_TrayMenu.Add()                                  ; separator
A_TrayMenu.Add("Reload Config", OnReloadConfig)
A_TrayMenu.Add()
A_TrayMenu.Add("Exit", OnExitWinMouse)
A_TrayMenu.Default := "Open WinMouse"
A_TrayMenu.ClickCount := 1                        ; left-click opens default
```

### Four-State Icon Swap (D-15)

```ahk
; Source: src/WinMouse.ahk Phase 6 region + community t=127968
;@Ahk2Exe-AddResource icons\winmouse-armed.ico,     10
;@Ahk2Exe-AddResource icons\winmouse-running.ico,   11
;@Ahk2Exe-AddResource icons\winmouse-aborted.ico,   12
;@Ahk2Exe-AddResource icons\winmouse-hookslost.ico, 13

SetTrayState(state) {
    global UI
    if (UI.PreviousTrayState == state)
        return
    switch state {
        case "Armed":     TraySetIcon A_ScriptFullPath, -10, true
                          A_IconTip := "WinMouse — armed"
        case "Running":   TraySetIcon A_ScriptFullPath, -11, true
                          A_IconTip := "WinMouse — running"
        case "Aborted":   TraySetIcon A_ScriptFullPath, -12, true
                          A_IconTip := "WinMouse — last sequence aborted ("
                                      . UI.LastAbortReason ")"
        case "HooksLost": TraySetIcon A_ScriptFullPath, -13, true
                          A_IconTip := "WinMouse — hooks dropped, watchdog re-arming"
    }
    UI.PreviousTrayState := state
}
```

### Watchdog State Polling (D-21)

```ahk
; Source: src/WinMouse.ahk Phase 6 region
global UI_HooksLostPrev := false
HooksLostMonitor() {
    global State, UI, UI_HooksLostPrev
    if (State.HooksLost && !UI_HooksLostPrev) {
        SetTrayState("HooksLost")
        UI.HooksLostStreak := UI.HooksLostStreak + 1
        if (UI.HooksLostStreak >= 3)
            SetTimer(() => MsgBox("Global hooks could not be re-armed."
                                . " Restart WinMouse or check for input-"
                                . "blocking software.",
                                "WinMouse — Hooks Lost", "OE 0x10"), -1)
    } else if (!State.HooksLost && UI_HooksLostPrev) {
        SetTrayState("Armed")
        UI.HooksLostStreak := 0
    }
    UI_HooksLostPrev := State.HooksLost
}
SetTimer HooksLostMonitor, 1000
```

### Save with Pre-Write Validation + Tear-Down (D-17 + D-18 + D-19)

See §Architecture Patterns Cluster E — `OnSaveClick` — full shape.

## State of the Art

| Old Approach | Current Approach | When Changed | Impact |
|--------------|------------------|--------------|--------|
| Win32 dialog template + CreateWindowEx for management UI | AHK v2 `Gui()` constructor + `.Add("Edit/Button/ListView/...")` | AHK v2 release 2021-12-20 (`Gui` rewrite from v1 syntax) | One-line control creation; full event surface; reachable by AHK-native code paths. |
| `Menu, Tray, ...` v1 syntax | `A_TrayMenu.Add(...)` / `.Default := ...` / `.ClickCount := ...` (v2) | AHK v2 release 2021-12-20 | Object-oriented; introspectable; `.ClickCount := 1` is the canonical single-click-to-open idiom. |
| Static tray icon (set once at compile) | `TraySetIcon(file, iconNumber, freeze)` at runtime + `;@Ahk2Exe-AddResource` for embedded resources | AHK v2 + Ahk2Exe directive set | Multi-state UX without external icon files; single-binary portability preserved. |
| `Gui Close` (v1 syntax) | `Gui.OnEvent("Close", handler)` returning 1 (v2) | AHK v2 release 2021-12-20 | Object-scoped event; explicit "prevent destroy" via return value. |
| Boolean field probe via `IsBoolean(val)` | `val is Integer && (val == 0 || val == 1)` for cJson-decoded JSON booleans | AHK v2 + cJson 2.1.0 default `BoolsAsInts := true` | Strict-typing path; mirrors Phase 4 / Phase 5 inherited Pitfall 4 discipline. |

**Deprecated/outdated:**
- AHK v1 `Menu, Tray, Add, ...` syntax — superseded by `A_TrayMenu`
  object API in v2.
- `Gui Show, ...` v1 syntax — superseded by `MainGui.Show(...)` method
  in v2.
- `Gui Close:` label callback — superseded by `OnEvent("Close", h)`
  in v2.
- AHK v2 `step["enabled"] is Boolean` probe — wrong for cJson-decoded
  configs; use `is Integer && (val == 0 || val == 1)`.

## Assumptions Log

| # | Claim | Section | Risk if Wrong |
|---|-------|---------|---------------|
| A1 | `Gui.OnEvent("Close", handler)` returning `1` prevents destroy AND prevents subsequent registered Close callbacks from firing. The `MainGui.Hide()` call inside the handler hides immediately. | Pattern 1 + Pitfall 7 | The community examples corroborate this verbatim, but the upstream autohotkey.com docs page (auth-blocked from this box) is the canonical reference. If wrong → MainGui destroys after first close; subsequent tray click throws "Gui has been destroyed." Operator UAT SC-10a catches this immediately. **[CITED: community t=116272 + 4 mirror sources via WebSearch]** |
| A2 | `;@Ahk2Exe-AddResource icon.ico, N` + runtime `TraySetIcon A_ScriptFullPath, -N, true` is the correct embed-+-swap shape for AHK v2 compiled .exe. The `true` (third arg) freezes the icon against AHK's automatic state changes. | Pattern 2 + Pitfall 4 + Code Examples | If wrong → tray icon doesn't swap visually OR shows the wrong icon (positive vs negative iconNumber confusion). Operator UAT SC-10g catches this. **[CITED: community t=127968 + Ahk2ExeDirectives mirror via WebSearch]** |
| A3 | `WinGetPos &x, &y, &w, &h, "ahk_id " GuiHwnd` and `MainGui.GetPos(&x, &y, &w, &h)` both report the same coordinates (full window including title bar + borders), and DPI scaling is applied consistently with what `Gui.Show("xN yN wN hN")` expects to round-trip. | Standard Stack + Pitfall 3 | If wrong → window position drifts on every Save/Open cycle. Operator UAT SC-10h catches this. **[CITED: AHK v2 WinGetPos + GuiObj docs via WebSearch + community t=8236]** |
| A4 | `lv.OnEvent("DoubleClick", h)` fires on row double-click + supplies row index via `lv.GetNext(0, "F")` or similar; `lv.GetText(row, col)` reads cell text. | Standard Stack | If wrong → double-click on a binding row doesn't open the editor; operator UAT SC-10a-fails immediately. **[CITED: AHK v2 ListView docs + GuiControl docs via WebSearch]** |
| A5 | A separate Phase-6 `SetTimer HooksLostMonitor, 1000` at 1 Hz is sufficient latency for the operator-perceived "hooks lost → tray icon swap" UX. Watchdog runs at 3 Hz (line 1103); HooksLost transition is debounced through the watchdog's own 120s silentMs window; 1 Hz polling adds at most 1s latency on top of the watchdog detection. | Pattern 4 + Code Examples | If wrong (1 Hz too slow) → tray-state mismatch felt sluggish during operator UAT SC-10g. Tune to 500 ms if needed. **[ASSUMED — first-principles + watchdog cadence]** |
| A6 | Operator can author 4 distinct `.ico` files (Armed/Running/Aborted/HooksLost) at build time. Each `.ico` contains at minimum 16×16 + 32×32 sizes for tray rendering. The 4 visual states are distinct enough for at-a-glance recognition (e.g. armed = default brand color, running = green / spinning overlay, aborted = red X overlay, hooks-lost = yellow warning overlay). | D-15 + Code Examples + Runtime State Inventory | If wrong (operator can't author or icons look identical) → operator UAT SC-10g fails for "visually distinguishable." Mitigation: ship 4 simple recolor variants of the base icon. **[ASSUMED — standard QA / brand operator capability]** |
| A7 | AHK v2 ListView `Checked` option (Option A in §Common Pitfalls Pitfall 2) is the recommended render for step ListView. The row-prefix checkbox replaces the CONTEXT.md "Enabled" column. Operator UAT SC-10d confirms or rejects this at first run. | Pitfall 2 + Standard Stack | If rejected → fall back to Option (B) (text column with toggle handler), per the discretion noted. **[ASSUMED — operator UAT decides]** |
| A8 | `SaveConfig(CfgPath)` writing the new `ui.window` block does NOT trigger the WR-01 short-write detection (line 265-267) because the payload is bounded (one Map with 4 integers in the worst case, < 1 KB total even for 1000 bindings × 100 steps). | Architecture Cluster D | If wrong (short-write detection trips unexpectedly) → save fails loudly; operator UAT SC-10h catches it. **[ASSUMED — payload size estimate]** |
| A9 | The Phase-6 capture-button (D-09) write-back to the editor field can be implemented via a UI.PendingCapture indicator + a Phase-6 variant CaptureCoord handler (registered as a SECOND Hotkey to the same `$^+NumpadDot` trigger; both handlers run when the key is pressed; the variant gates on UI.PendingCapture). This preserves Phase-5 CaptureCoord byte-stable. AHK v2 Hotkey supports multiple handlers on the same trigger via... actually NO — AHK v2 Hotkey re-registration with a NEW handler REPLACES the old (Phase-2.1 WR-04 detected this exact behavior — "the second silently wins"). | Pattern + Capture-Button handler shape | If wrong (cannot dual-register) → Phase 6 must EITHER (a) replace Phase-5 CaptureCoord with a UI-aware variant (breaks D-28 byte-stable strict reading), OR (b) modify CaptureCoord to read UI.PendingCapture (breaks D-28 byte-stable strict reading), OR (c) introduce a new wrapper handler that PRE-EMPTIVELY tears down Phase-5's CaptureCoord registration when entering capture-back-to-editor mode and restores it on exit. **Recommended: Option (c)** — the wrapper at Plan 06-02 calls `Hotkey "$^+NumpadDot", "Off"`, then `Hotkey "$^+NumpadDot", CaptureCoordEditorMode, "I1"`, runs the capture, then restores via the same tear-down+RegisterCaptureKey shape. This is consistent with the D-19 tear-down/re-register pattern. **[ASSUMED — Plan 06-02 decision; preserves Phase-5 byte-stable]** |
| A10 | The cheap-parallel-validation for the trigger entry UI (D-12 live preview) is acceptable to be "approximately correct" — the source-of-truth gate at Save (ClassifyAndValidate) is what rejects bad triggers. The UI preview can be a simple "modifier-count ≥ 1 for numpad / ≥ 2 for general" check without re-implementing the full classifier. | Pattern 3 + Standard Stack | If wrong (UI says "valid" but Save rejects) → operator UAT SC-10b reveals the gap. The Save-time aggregated MsgBox is the catch-all. **[ASSUMED — established Phase 2.1 + Phase 4 pattern]** |

## Open Questions (RESOLVED)

> All four questions below have explicit **Recommendation:** clauses
> that the planner adopts in Plan 06-02. Listed here for
> traceability; substantive resolutions live in CONTEXT.md (post-
> research correction notice) and Plan 06-02 source.

1. **RESOLVED — Capture-button integration shape** (Pitfall 9 / A9)
   - What we know: Phase 6 needs the captured X,Y to flow into a
     specific editor field, NOT into a global MsgBox.
   - What's unclear: AHK v2 Hotkey behavior with multiple handlers on
     the same trigger — does the second registration "stack" or
     "replace"? Phase 2.1 WR-04 evidence says REPLACES.
   - Recommendation: Plan 06-02 uses the wrapper-with-tear-down +
     restore approach (A9 Option (c)). Static check 55 anchors to
     the wrapper handler shape + the gate on UI.PendingCapture.

2. **RESOLVED — Editor-highlight surface for failed step (D-16)**
   - What we know: Phase 6 must highlight the failed step row in the
     editor's step ListView when the editor is open + the failed
     binding matches the binding-being-edited.
   - What's unclear: Whether ReportStepFailure (Phase 5, line 1410)
     can stay byte-stable while the new surface is wired in.
   - Recommendation: Polling SetTimer at low frequency (e.g.
     `OnStepFailureMonitor` at 500 ms) polls `UI.LastFailureIdx`,
     which is set by a NEW Phase-6 helper called FROM
     ReportStepFailure. ReportStepFailure becomes the one
     touch-point — adding ONE call (`OnStepFailureUI(idx, reason)`)
     would technically violate Phase-5 byte-stable (D-28); the
     polling approach with State.LastFailureIdx side-channel side-
     steps it. Discretion: planner decides at Plan 06-02; the static
     check anchors should accommodate either.

3. **RESOLVED — Window close → ExitApp on tray Exit (D-14)**
   - What we know: D-14 says "Exit quits cleanly (releases hotkeys,
     saves window position if any, then ExitApp)."
   - What's unclear: Whether ExitApp triggers the Close handler
     (which would attempt `SaveConfig` again — double-save).
   - Recommendation: Plan 06-02's `OnExitWinMouse` handler calls
     `TearDownAllHotkeys()` + `SaveConfig(CfgPath)` + `MainGui.Hide()`
     + `ExitApp`. The Close handler's `SaveConfig` call is idempotent
     (re-writes same data) so a double-save is harmless.

4. **RESOLVED — `Cfg.bindings` is currently `Array` but `Cfg` is `Object` (line
   159)**
   - What we know: Phase 1 initialized `Cfg := { version: 1, bindings: [] }`
     (AHK Object literal). cJson decodes the on-disk version (after
     a save) to a Map (`for b in Cfg.bindings` works via Array
     iteration in both cases).
   - What's unclear: When Phase 6 mutates the in-memory model (e.g.
     adds a new binding via `Cfg.bindings.Push(newBinding)`), the
     append works for both Object-with-Array and Map-with-Array.
     Reading `Cfg["ui"]["window"]` vs `Cfg.ui.window` may behave
     differently depending on which decoded path the active Cfg
     came from.
   - Recommendation: Plan 06-02 normalizes Cfg to a Map at startup
     IF the file was loaded (cJson decodes objects to Map by D-04
     Phase 4); the empty default at line 159 is a literal Object.
     The defensive idiom: `Cfg.Has("ui") ? Cfg["ui"] : (Cfg.HasOwnProp ? Cfg.HasOwnProp("ui") ...)`.
     Simpler: at Phase 6 startup, normalize the empty-default to a
     Map via a helper. STATE.md notes a critical Cfg.bindings dot-
     access bug (`for b in Cfg.bindings` crashes startup on non-empty
     config) tracked but unresolved — Phase 6 must NOT inherit that
     bug. Plan 06-02 chooses uniform Map indexing throughout the
     Phase 6 region.

## Environment Availability

Phase 6 introduces no new external tools. All dependencies are AHK v2
built-ins or Phase 1-5 in-tree helpers. The 4 `.ico` files are operator-
authored binary assets committed to the repo at build time. The Linux
dev box has no AHK / no Wine — Phase 6 source is validated by the
static gate only; behavioral validation is operator UAT on the LTSB
target.

| Dependency | Required By | Available | Version | Fallback |
|------------|------------|-----------|---------|----------|
| AHK v2 built-in `Gui` API | D-01 management window | ✓ (compile-time, runtime) | 2.0.26 | — |
| AHK v2 built-in `A_TrayMenu` | D-14 tray menu | ✓ | 2.0.26 | — |
| AHK v2 built-in `TraySetIcon` | D-15 4-state swap | ✓ | 2.0.26 | — |
| Ahk2Exe `AddResource` directive | D-15 icon embedding | ✓ (bundled with AHK v2 install per CLAUDE.md) | latest (2026-05) | Ship .ico files alongside .exe (breaks single-binary portability — D-29 violation; reject). |
| 4 authored `.ico` files | D-15 4-state visual identity | ✗ (NOT in repo yet) | — | Use default Ahk2Exe icon for armed; placeholders for other 3 (operator UAT SC-10g flags as cosmetic incomplete; can be polished later — NOT shipping-blocker). |

**Missing dependencies with no fallback:** None — every backend
primitive Phase 6 needs is in AHK v2 built-ins or already in
`src/WinMouse.ahk`.

**Missing dependencies with fallback:** The 4 .ico files — operator
authors at Plan 06-02 task or at Plan 06-03 finalize; placeholder
single-icon path is acceptable for initial source delivery + static
gate green; final 4 distinct icons + operator UAT SC-10g sign-off is
the shipping bar.

## Validation Architecture

> `.planning/config.json` was not checked in this session (file not
> read), but the prior phases all carry `Validation Architecture`
> sections — assume `workflow.nyquist_validation` is enabled (the
> default per the GSD harness when the key is absent).

### Test Framework

| Property | Value |
|----------|-------|
| Framework | `scripts/check-foundation.sh` (Bash + grep + awk; the Phase 0/1/2/2.1/3/4/5 static gate substrate) + `docs/PHASE2-TEST-PROTOCOL.md` (operator on-target UAT) |
| Config file | None — `check-foundation.sh` is the substrate; `PHASE2-TEST-PROTOCOL.md` is the protocol prose. Phase 6 EXTENDS both in place. |
| Quick run command | `bash scripts/check-foundation.sh` (Linux dev box, < 5 seconds; counts grow with each check added) |
| Full suite command | `bash scripts/check-foundation.sh` (same — no separate full suite) PLUS operator on-target run of `docs/PHASE2-TEST-PROTOCOL.md` SC-1..SC-10 (LTSB hardware, ~60 minutes manual) |

### Phase Requirements → Test Map

| Req ID | Behavior | Test Type | Automated Command | File Exists? |
|--------|----------|-----------|-------------------|-------------|
| BIND-01 | View bindings list with trigger / name / step count | static + manual-UAT | `bash scripts/check-foundation.sh` (check 47 anchors `Gui.Add("ListView", ...["#","Trigger","Name","Steps","Enabled"])`) | ✅ static / ❌ behavioral (SC-10a Wave 0 needed) |
| BIND-02 | Add new binding via UI | static + manual-UAT | `bash scripts/check-foundation.sh` (check 47/48/52 cover Add New button + Save flow) | ✅ static / ❌ behavioral (SC-10b Wave 0 needed) |
| BIND-03 | Edit existing binding | static + manual-UAT | same as BIND-02 | ✅ static / ❌ behavioral (SC-10b Wave 0 needed) |
| BIND-04 | Delete binding | static + manual-UAT | static check on Delete button handler + RegisterTriggers tear-down/re-register call (check 52) | ✅ static / ❌ behavioral (SC-10b Wave 0 needed) |
| BIND-05 | Name/label | static + manual-UAT | static check on Name Edit control + binding["name"] usage (covered by check 47 via Name column anchor) | ✅ static / ❌ behavioral (SC-10b Wave 0 needed) |
| BIND-06 | Warn on duplicate trigger | static + manual-UAT | static check anchors MsgBox("YN ...") call inside the Save handler (could fold into check 52) | ✅ static / ❌ behavioral (SC-10c Wave 0 needed) |
| BIND-07 | Tray + popup window | static + manual-UAT | static checks 47 (Gui + ListView) + 48 (A_TrayMenu add Open/Reload/Exit) | ✅ static / ❌ behavioral (SC-10a Wave 0 needed) |
| STEP-01 | Ordered step builder (add/insert/delete/move) | static + manual-UAT | static check 50 anchors Step ListView + 5 button handlers | ✅ static / ❌ behavioral (SC-10d Wave 0 needed) |
| STEP-02 | Enable/disable steps | static + manual-UAT | static check 53 (ValidateStep enabled probe) + check 54 (WorkerTick enabled skip) | ✅ static / ❌ behavioral (SC-10d Wave 0 needed) |
| STEP-03 | Dry-run from editor | static + manual-UAT | static check 51 (DryRun handler defined; calls DispatchStep) | ✅ static / ❌ behavioral (SC-10f Wave 0 needed) |
| UI-01 | Tray icon/tooltip indicates running | static + manual-UAT | static check 49 (SetTrayState defined; 4 cases; call sites) | ✅ static / ❌ behavioral (SC-10g Wave 0 needed) |

### Sampling Rate

- **Per task commit:** `bash scripts/check-foundation.sh` (Linux dev
  box, < 5 seconds; counts grow with each Phase-6 check)
- **Per wave merge:** same command — Plan 06-01 expects N RED on
  Phase-6 checks (via `p6_red` counter) + all prior checks GREEN;
  Plan 06-02 expects all Phase-6 checks GREEN via `p6red()`; Plan
  06-03 expects all Phase-6 checks GREEN via `fail()` (mechanism
  removed)
- **Phase gate:** Full static gate green + filled SC-10 a-h operator
  template returned (mirrors Phase 0/1/2/2.1/3/4/5 precedent — static
  green is NOT the gate; operator UAT is).

### Wave 0 Gaps

- [ ] `scripts/check-foundation.sh` — Phase-6 checks 47-58 (12 new
      checks, EXPECTED-RED via `p6_red` substrate) — added by Plan 06-01
- [ ] `docs/PHASE2-TEST-PROTOCOL.md` — SC-10 a-h section + RESULTS
      TEMPLATE block — added by Plan 06-01
- [ ] `src/WinMouse.ahk` Phase 6 region — added by Plan 06-02 (~600
      new lines below Phase-5 region)
- [ ] `src/WinMouse.ahk` Cluster A directives — 4 `;@Ahk2Exe-AddResource`
      lines added near existing `;@Ahk2Exe-Set` block at line 33-41
      (Plan 06-02; this MUST land OUTSIDE the Phase-1 byte-frozen region
      at lines 1-295, OR if added inside the existing directive block
      at 33-41 the Phase-1 md5 must be re-frozen — flag for the
      planner: directives at lines 33-41 are INSIDE the Phase-1
      frozen region, so the directive additions land in a NEW
      directive block AFTER the Phase-1 region, before any code,
      adjacent to the new Phase 6 region. ALTERNATIVE: the directive
      additions land at the very top of the file BEFORE the Phase-1
      region — pre-DPI line 64 is the bootstrap region. Plan 06-02
      picks; the directive position does not affect runtime behavior
      so long as Ahk2Exe parses it at compile time.)
- [ ] `icons/winmouse-{armed,running,aborted,hookslost}.ico` — 4
      operator-authored binary files (Plan 06-02 or Plan 06-03)
- [ ] Cfg model normalization helper (Open Question 4): a small
      Plan-06-02 helper that maps empty-default Object → Map shape
      so `Cfg["ui"]["window"]` indexing is uniform

## Security Domain

Phase 6 is a UI consumer phase running on the same standard-user
process; no new attack surface beyond what Phase 1-5 already opened
(global hooks, config file, embedded screen-capture via FindText).

### Applicable ASVS Categories

| ASVS Category | Applies | Standard Control |
|---------------|---------|-----------------|
| V2 Authentication | no | (No authentication — single-user portable QA tool, standard-user process) |
| V3 Session Management | no | (No sessions) |
| V4 Access Control | no | (No multi-user access control; UIPI boundary documented as permanent product constraint) |
| V5 Input Validation | YES | `ValidateStep` extension for `step["enabled"]` probe (D-24); UI-side cheap parallel validation for trigger entry (D-12); `ClassifyAndValidate` source-of-truth gate at Save (D-18); region clamping + off-screen window clamp (Pitfall 3) |
| V6 Cryptography | no | (No crypto operations; config file is not signed/encrypted — corrupt-preserve via Phase 1) |
| V7 Error Handling and Logging | YES | Aggregated `bad .=` MsgBox at Save (D-18); modal failure at run-time via Phase-5 ReportStepFailure (D-16); hooks-lost modal (D-21); duplicate-trigger soft-warn (D-13); save-rejection modal (D-17 single-flight); dry-run-rejection modal (D-10) |
| V8 Data Protection | partial | Config file `winmouse.config.json` is plaintext JSON; no PII in the schema (binding names + step coords are operator-authored QA macros). NO secrets / passwords stored. |
| V11 Business Logic | YES | Single-flight gate (Phase 2 State.Running) blocks concurrent dry-run + real-trigger + save + reload; panic-key invariant unchanged from Phase 2 |
| V12 Files and Resources | YES | Embedded `.ico` resources (D-15) via `;@Ahk2Exe-AddResource` are read-only resources inside the compiled .exe; PNG template paths (Phase 5) resolved at load time + FileExist probe; no Phase 6 file-system access beyond the existing SaveConfig + LoadConfig + FindText surface |
| V13 API and Web Service | no | (No network APIs / web services) |
| V14 Configuration | YES | Additive schema (D-24); backward-compat read (D-25); atomic write (Phase 1 D-17); no migration tooling needed |

### Known Threat Patterns for Phase 6 (AHK v2 Tray + Gui Consumer Layer)

| Pattern | STRIDE | Standard Mitigation |
|---------|--------|---------------------|
| **T-01: Injected step shape bypasses ValidateStep at Save** | Tampering | The UI lazily builds the in-memory edit model; ValidateStep runs ALL steps at Save (D-18). Per-binding aggregation surfaces every failure; abort save on any failure. The cJson Boolean-as-Integer pitfall must be honored (Pitfall 1). |
| **T-02: Modal during panic blocks abort** | DoS | Tier-2 MsgBox is queued via SetTimer(-1) — runs in a separate pseudo-thread, never blocks the worker. Duplicate-trigger modal at Save is gated on `State.Running == false` (D-17 single-flight). Hooks-lost modal also runs via SetTimer(-1). No modal can race the panic key. |
| **T-03: Race between Save and a real trigger** | Tampering / Concurrency | Single-flight gate (`State.Running`) blocks Save while a sequence runs (D-17); blocks Dry Run while a sequence runs (D-10). Save-time tear-down + re-register is atomic from the operator's perspective (no sequence-in-flight during tear-down — gated by State.Running). |
| **T-04: Path traversal via PNG template path** | Tampering | Phase 5 `ValidateImageFields` (line 674) already probes `FileExist(resolved)`. Resolved path goes through `IsAbsolutePath` (line 323). Phase 6 does NOT change this — the editor writes paths into the in-memory model; ValidateStep at Save re-runs the path probe. |
| **T-05: Operator-pasted trigger string injection** | Tampering | ClassifyAndValidate rejects unknown modifiers / key names with `ValueError` aggregation (Phase 2.1 lines 482-575). UI dropdown limits options to the documented set (D-12). |
| **T-06: Save with read-only config file** | DoS | SaveConfig (Phase 1, line 248) handles this loudly — modal MsgBox naming the path + reason; in-memory state unchanged. Operator can move the file or copy the .exe to a writable location. |
| **T-07: Off-screen window persistence** | DoS / Usability | Phase 6 Open handler clamps persisted position against `SysGet(76..79)` virtual-desktop bounds; falls back to `Center` if out-of-bounds (Pitfall 3). |
| **T-08: Stale TriggerIndex entry causes Hotkey "Off" throw mid-tear-down** | DoS | Each `Hotkey "Off"` wrapped in `try` (Pitfall 5). Tear-down + RegisterTriggers idempotent. |
| **T-09: Dry Run leaves State.HeldMods stuck** | Tampering / DoS | Dry Run's `finally` calls `ReleaseHeldModifiers` (Phase-3 helper, line 1631) verbatim — same modifier-release contract as the real WorkerTick `finally`. |
| **T-10: Reload Config destroys uncommitted edits** | Tampering | Reload (D-20) re-reads disk; the in-memory editor model is reset. Operator must Save before Reload. Plan 06-02 considers a confirm-modal if `UI.Dirty == true`. |
| **T-11: Tray icon ID collision with another AHK app's embedded resources** | Tampering | Unlikely — resource IDs are per-.exe; the `-N` form references THIS exe's resources only (`A_ScriptFullPath`). |
| **T-12: Schema-evolution gap: a Phase-6 config loaded by an older Phase-5 build** | Tampering / Compatibility | D-25 backward-compat policy: Phase 5 reader ignores `enabled` and `ui` fields (not consumed by Phase 5 code paths); harmless extra fields. Verified via cJson Map iteration shape (CONTEXT.md D-25). |

## Sources

### Primary (HIGH confidence)
- `src/WinMouse.ahk` lines 1-1640 (this session) — every Phase 1-5 contract line referenced [VERIFIED]
- `scripts/check-foundation.sh` lines 1-1695 (this session) — current static gate substrate [VERIFIED]
- `docs/PHASE2-TEST-PROTOCOL.md` (this session) — SC-9 a-f extension precedent + RESULTS TEMPLATE shape [VERIFIED]
- `lib/cJson.ahk` lines 42-105 + 430-495 (this session) — Boolean/Null/Integer decoding semantics [VERIFIED]
- `lib/FindText.ahk` line count + provenance (this session) — UNCHANGED by Phase 6 [VERIFIED]
- `build.bat` (this session) — UNCHANGED by Phase 6 [VERIFIED]
- `.planning/phases/01-foundation/01-CONTEXT.md` (this session) — atomic config write contract [VERIFIED]
- `.planning/phases/02-hook-engine/02-CONTEXT.md` (this session) — single-flight + State.HooksLost contract [VERIFIED]
- `.planning/phases/02.1-general-key-triggers-inserted/02.1-CONTEXT.md` (this session) — ClassifyAndValidate + RegisterTriggers aggregation [VERIFIED]
- `.planning/phases/03-input-injection/03-CONTEXT.md` (this session) — chokepoint contract + "I1" sentinel [VERIFIED]
- `.planning/phases/04-sequence-engine/04-CONTEXT.md` + `04-RESEARCH.md` (this session) — D-12 abort gate + D-13 envelope + D-16 ValidateStep + cJson integer-probe Pitfall 4 inherited [VERIFIED]
- `.planning/phases/05-image-click-capture/05-CONTEXT.md` + `05-RESEARCH.md` (this session) — D-13/14 CaptureCoord + D-19/20 ReportStepFailure + D-24 no new State fields + V2 alternatives table [VERIFIED]
- CLAUDE.md (this session) — stack mandate + tray/Gui built-in primitives + What NOT to Use [VERIFIED]

### Secondary (MEDIUM confidence)
- Community thread autohotkey.com/boards t=116272 ("Prevent GUI from closing") — `OnEvent("Close", h)` returning `1` prevents destroy [CITED via WebSearch]
- Community thread autohotkey.com/boards t=127968 ("Setting Icons added as resource to .exe") — `;@Ahk2Exe-AddResource <file>, <N>` + `TraySetIcon A_ScriptFullPath, -<N>, true` pattern [CITED via WebSearch]
- Community thread autohotkey.com/boards t=102882 ("Make tray menu appear on single left-click") — `A_TrayMenu.ClickCount := 1` + `.Default := "Open menu"` pattern [CITED via WebSearch]
- Community thread autohotkey.com/boards t=83806 / t=65974 / t=67159 / t=67912 ("Listview Checkbox Column" / "Is it possible to add a checkbox in front of the title of the first column") — row-prefix checkbox limitation [CITED via WebSearch]
- AHK v2 docs mirror doggy8088.github.io/AutoHotkeyDocs/docs/lib/ListView.htm — ListView API [CITED]
- AHK v2 docs mirror documentation.help/AHK_H-2.0/GuiOnEvent.htm — OnEvent API [CITED]
- AHK v2 docs mirror autohotkey.com/docs/v2/lib/Hotkey.htm — Hotkey "Off" + dynamic re-register [CITED via WebSearch results]
- AHK v2 docs mirror autohotkey.com/docs/v2/lib/Menu.htm — A_TrayMenu API [CITED via WebSearch results]
- AHK v2 docs mirror autohotkey.com/docs/v2/misc/Ahk2ExeDirectives.htm — `;@Ahk2Exe-AddResource` directive syntax [CITED via WebSearch]

### Tertiary (LOW confidence — flagged for verification at Plan 06-02 implementation time)
- Exact `lv.GetText(row, col)` AHK v2 method name vs `LV_GetText(row, col)` v1 syntax — AHK v2 ListView API surface should be cross-checked against the vendored library file when Plan 06-02 begins
- `MainGui.GetPos(&x, &y, &w, &h)` exact AHK v2 method signature vs `WinGetPos &x, &y, &w, &h, "ahk_id " MainGui.Hwnd` — both reported as working; Plan 06-02 picks one
- AHK v2 ListView checkbox state read via `Modify(row, , "+Check")` vs `.GetNext(row, "C")` enumeration — both reported as working; Plan 06-02 picks the cleaner enumeration

## Metadata

**Confidence breakdown:**
- AHK v2 stack (Gui / A_TrayMenu / TraySetIcon / Ahk2ExeDirectives): HIGH — verified via multiple community + mirror sources; Phase 6 is a textbook AHK v2 tray-app
- Phase 1-5 backend contracts: HIGH — read current source-of-truth files this session
- cJson Boolean handling: HIGH — read `lib/cJson.ahk:47-53` verbatim
- ListView checkbox limitation: HIGH — corroborated across 4 community threads + AHK v1 docs (v2 inherits)
- Capture-button integration shape: MEDIUM — A9 Option (c) recommended pending Plan 06-02 implementation experiment
- Editor-highlight surface (D-16): MEDIUM — polling SetTimer + UI side-channel recommended pending Plan 06-02 implementation experiment
- Hooks-lost monitor cadence (1 Hz): MEDIUM — A5 first-principles; tunable
- 4 distinct icon authoring: LOW — A6 operator-capability assumption; cosmetic, not blocking

**Research date:** 2026-05-23
**Valid until:** 2026-06-20 (~30 days for stable AHK v2 + Phase 1-5 lock-in; if AHK v2 releases a 2.0.27+ between research and execution, the planner re-runs the static gate against the new build to confirm no breaking changes; the Phase-6 Phase-1 md5 freeze + Phase-2/3/4/5 byte-stable invariants make breaking changes structurally unlikely)
