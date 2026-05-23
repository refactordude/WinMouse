---
phase: 6
slug: ui
status: draft
nyquist_compliant: false
wave_0_complete: false
created: 2026-05-23
---

# Phase 6 — Validation Strategy

> Per-phase validation contract for feedback sampling during execution.

---

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | Static-gate (`scripts/check-foundation.sh`) + Operator on-target protocol (`docs/PHASE2-TEST-PROTOCOL.md` SC-10 a-h, `human_needed`). NO unit/integration framework — Linux dev box has no AHK + no Wine; Phase 6 UI is INVISIBLE on dev box, so operator UAT is the only behavioral truth gate. |
| **Config file** | `scripts/check-foundation.sh` (46 checks after Phase 5 finalize; Phase 6 adds checks 47-59 via Plan 06-01 substrate, finalized in Plan 06-03) |
| **Quick run command** | `bash scripts/check-foundation.sh` |
| **Full suite command** | `bash scripts/check-foundation.sh` + return-of-filled-results-template from operator on the LTSB target per `docs/PHASE2-TEST-PROTOCOL.md` SC-10 a-h |
| **Estimated runtime** | ~250 ms on the dev box (slightly longer than Phase 5 due to ListView/tray-icon/Gui anchor checks); operator on-target SC-10 a-h ~25-40 minutes |

---

## Sampling Rate

- **After every task commit:** Run `bash scripts/check-foundation.sh` (must exit 0)
- **After every plan wave:** Run `bash scripts/check-foundation.sh` (must exit 0 with PASS-count growing — `fails=0`, `expected_red=0` finalized after Plan 06-03)
- **Before `/gsd-verify-work`:** Static gate must be green AND operator SC-10 a-h filled results template returned (`human_needed`; static green is NOT the gate)
- **Max feedback latency:** ~250 ms (static gate); operator UAT is wall-clock async

---

## Per-Task Verification Map

| Task ID | Plan | Wave | Requirement | Threat Ref | Secure Behavior | Test Type | Automated Command | File Exists | Status |
|---------|------|------|-------------|------------|-----------------|-----------|-------------------|-------------|--------|
| 06-01-01 | 01 | 1 | BIND-01..07, STEP-01..03, UI-01 | V5 (input validation gate), V7 (error handling), V14 (configuration backward-compat) | `p6_red` substrate adds 13 checks 47-59 EXPECTED-RED (incl. check 59 for D-16/D-31 post-research lock); SC-10 a-h prose added IN PLACE to PHASE2-TEST-PROTOCOL.md; SC-1..SC-9 byte-stable diff-confirmed; 4 icon resource directives (or placeholders) added to src head | static + doc-diff | `bash scripts/check-foundation.sh` (expected_red grows by 13; fails=0) + `diff` against pre-edit SC-1..SC-9 region | ❌ W0 (Plan 06-01 creates) | ⬜ pending |
| 06-02-01 | 02 | 2 | BIND-01..07, STEP-01..03, UI-01, STEP-02 schema | V5, V7, V14 | New "Phase 6 region" below Phase-5 region: Gui defined (`MainGui := Gui(...)`) with bindings ListView (`#`/Trigger/Name/Steps/Enabled columns) + editor panel controls; tray menu wired via `A_TrayMenu.Delete/Add`; `SetTrayState(state)` helper with 4 branches; step ListView with row-prefix Checked option (column set `#`/Type/Summary per research correction); event handlers `OnBindingDoubleClick`, `OnDryRunClick`, `OnSaveClick`, `OnCaptureClick`, `MainGui_OnClose`, `OnExitWinMouse`, `ReloadConfig` | static (source-shape) | `bash scripts/check-foundation.sh` (checks 47, 48, 49, 50 PASS) | ❌ W0 | ⬜ pending |
| 06-02-02 | 02 | 2 | STEP-02, STEP-03, BIND-06, UI-01, D-16 schema + watchdog hook + failed-step editor highlight | V5, V7 | WorkerTick adds ONE `enabled` skip line at TOP of for-loop body BEFORE D-12 abort gate (`if step.Has("enabled") && step["enabled"] == 0 continue`); ValidateStep additive probe `step["enabled"] is Integer && (val == 0 || val == 1)` per research correction; `DryRun` handler invokes WorkerTick path inline; `Save` handler runs ClassifyAndValidate+ValidateStep+atomic write+tear-down/re-register; `HooksLostMonitor` SetTimer (1 Hz) polls State.HooksLost and fires `OnHooksStateChange(newState)`; `OnStepFailureMonitor` SetTimer (500 ms) polls `UI.LastFailureIdx` + `RecordStepFailure(idx, reason, bindingName)` side-channel helper writes to `UI.LastFailure*` from the dry-run failure branch (Phase-5 region byte-stable per D-31 + M12); LoadConfig/SaveConfig read/write `ui.window` block | static (source-shape) | `bash scripts/check-foundation.sh` (checks 51-59 PASS) | ❌ W0 | ⬜ pending |
| 06-03-01 | 03 | 3 | BIND-01..07, STEP-01..03, UI-01 | V5, V7, V14 | Flip every `p6red()` invocation to `fail()`; REMOVE `p6_red` counter + helper + informational PHASE 6 footer block; banner/reminder/success-echo rewritten to "MUST-PASS as of Plan 06-03"; mirrors Plan 02-03 / 02.1-03 / 03-03 / 04-03 / 05-03 finalize discipline | static | `bash scripts/check-foundation.sh` (fails=0, expected_red=0; all 58 checks MUST-PASS) | ❌ W0 (Plan 06-03 finalizes) | ⬜ pending |
| 06-03-02 | 03 | 3 | BIND-01..07, STEP-01..03, UI-01 | V5 | Off-tree negative-test fixtures (in /tmp, never committed) confirm each new Phase-6 check is load-bearing in its bad direction (≥9 fixtures F1-F8 + F13 covering checks 47-59 critical anchors); mirrors Plan 04-03 / 05-03 fixture lifecycle | static (manual + bash) | Per-fixture: introduce one mutation; verify gate FAILS in targeted direction; restore canonical | ❌ W0 (Plan 06-03 verifies) | ⬜ pending |

*Status: ⬜ pending · ✅ green · ❌ red · ⚠️ flaky*

---

## Wave 0 Requirements

- [ ] `scripts/check-foundation.sh` checks 47-59 (13 checks; Plan 06-01 substrate adds via `p6_red`, Plan 06-03 finalize flips to `fail()` + REMOVES). Each anchored to executable AHK lines or resource directives:
  - check 47: `MainGui := Gui(...)` defined; bindings ListView added with `#`/Trigger/Name/Steps/Enabled column set
  - check 48: tray menu wired — `A_TrayMenu.Delete()` + 3 `.Add` calls (`Open WinMouse`, `Reload Config`, `Exit`) + `.Default := "Open WinMouse"`
  - check 49: `SetTrayState(state)` helper defined with 4 state branches (`"Armed"`, `"Running"`, `"Aborted"`, `"HooksLost"`); call sites in WorkerTick + HooksLostMonitor
  - check 50: step ListView added with row-prefix `Checked` option + column set `#`/`Type`/`Summary` (per research correction — NOT per-column checkbox)
  - check 51: `DryRun` / `OnDryRunClick` handler defined; reachable from a button event handler
  - check 52: `Save` / `OnSaveClick` handler defined; calls `RegisterTriggers` + atomic SaveConfig path
  - check 53: `ValidateStep` has new optional probe `step["enabled"] is Integer && (step["enabled"] == 0 || step["enabled"] == 1)` — per cJson Integer-Boolean correction
  - check 54: WorkerTick body has the new `enabled` skip line `if step.Has("enabled") && step["enabled"] == 0 continue` at TOP of for-loop body, immediately BEFORE the existing D-12 `if (State.Abort) { break }` gate
  - check 55: capture-button handler `OnCaptureClick` defined; invokes Phase-5 capture path with editor-mode wrapper
  - check 56: `LoadConfig` reads `ui.window` block; `SaveConfig` writes `ui.window` block (both lookups conditional / optional)
  - check 57: `HooksLostMonitor` SetTimer at 1 Hz polls `State.HooksLost`; transitions invoke `OnHooksStateChange(newState)` UI callback
  - check 58 (defence-in-depth): WorkerTick envelope BYTE-STABLE except the single `enabled` skip line + the D-12 adjacency intact (Phase-4 D-13 + Phase-5 narrow `for idx, step` carve-out preserved); Phase-2 watchdog body byte-stable
  - check 59 (D-16 + D-31 failed-step editor highlight from REAL trigger): `OnStepFailureMonitor` function defined + `SetTimer` registration at 500 ms (`SetTimer[[:space:]]+OnStepFailureMonitor[[:space:]]*,[[:space:]]*500`) + `RecordStepFailure(idx, reason, bindingName)` helper defined + `UI.LastFailureIdx` / `UI.LastFailureReason` / `UI.LastFailureBindingName` tokens present in source. The Phase-5 `ReportStepFailure` body STAYS BYTE-STABLE per M12 (check 38-45 enforced); the Phase-6 side-channel write happens in the dry-run failure branch and via a Phase-6-level wrapper around the existing Phase-5 dispatcher cluster failure path (executor's discretion — both paths preserve Phase-5 byte-stability)
- [ ] `docs/PHASE2-TEST-PROTOCOL.md` SC-10 a-h sections + new RESULTS TEMPLATE block appended IN PLACE (Plan 05-01 / 04-01 / 03-01 extend-in-place precedent). SC-1..SC-9 prose byte-stable (diff-confirm).
- [ ] No new test files. No new framework install. Phase 6 uses the existing Bash gate + the existing operator protocol document.
- [ ] No new vendored library. No new `#Include`. Tray icons via `;@Ahk2Exe-AddResource <icon.ico>, N` directives in src head (or placeholder directives if icons not authored yet) — `build.bat` UNCHANGED.

---

## Manual-Only Verifications

| Behavior | Requirement | Why Manual | Test Instructions |
|----------|-------------|------------|-------------------|
| SC-10a — Tray icon + window open/close + bindings list (BIND-07) | BIND-07 | UI not testable on Linux dev box (no AHK/Wine) | Operator left-clicks tray icon; verifies window opens showing bindings ListView with the existing config bindings; closes via `X`; verifies window hides (not destroys) — re-opens cleanly via tray |
| SC-10b — Bindings CRUD (BIND-01..05) | BIND-01..05 | Same | Operator clicks `Add New`; fills trigger + name; adds 1 step; saves; verifies the new binding fires when its trigger is pressed. Edits the binding (rename + change trigger); saves; verifies old trigger no longer fires + new trigger fires. Deletes the binding; verifies trigger no longer fires. |
| SC-10c — Duplicate-trigger soft-warn (BIND-06) | BIND-06 | Modal UX is operator-judgement | Operator creates two bindings with the same trigger; verifies soft-warn modal on second `Save`; verifies `Save Anyway` path proceeds; `Cancel` path leaves the first binding intact. |
| SC-10d — Step builder (STEP-01, STEP-02) | STEP-01, STEP-02 | UI interaction | Operator adds steps via `Add` / `Insert ↑` / `Move ↑↓` / `Delete` buttons; toggles row-prefix Checked checkbox to disable a step; saves; triggers; verifies disabled steps are SKIPPED at runtime (per WorkerTick `enabled` line). |
| SC-10e — Capture-button auto-fill (ACT-02 extension) | BIND-02/03 (capture inside binding editor) | Coord round-trip | Operator opens a click step's editor; clicks `Capture`; window hides; operator moves cursor; presses capture key OR clicks `Use`; X/Y populates the editor fields; saves; dry-run; verifies cursor lands at captured X/Y. |
| SC-10f — Dry-run pass + fail (STEP-03) [HIGH PRIORITY — verifies STEP-04 editor highlight] | STEP-03 | Real-time UI feedback | Operator builds a 4-step happy-path binding; clicks `Dry Run`; verifies per-step `⏳→✓` progression in step ListView; binding completes. Then operator changes one step to an `image` step with a missing PNG; dry-runs again; verifies failed step row turns RED + reason shown in status bar + Tier-2 MsgBox appears. Then operator presses panic during a dry-run `wait` step; verifies abort within ≤ 50 ms + cursor/modifier clean. |
| SC-10g — Tray running indicator (UI-01) + Aborted + HooksLost states | UI-01 | Tray icon visual change | Operator triggers a multi-step binding; verifies tray switches `Armed` → `Running` → `Armed`; tooltip shows step N/M. Triggers a binding that aborts (e.g. image-not-found); verifies `Armed` → `Running` → `Aborted` → (auto) `Armed` on next trigger. Simulates hooks-lost (via a known method — e.g. kill the hook chain through another app or wait for natural drop); verifies `HooksLost` state surface + auto-recovery to `Armed`; after 3 consecutive re-arm failures, verifies hooks-lost modal appears. |
| SC-10h — Window position + DPI sanity | BIND-07 (window state persistence) | Multi-monitor / DPI behavior | Operator opens window; moves and resizes; closes; reopens; verifies position + size restored. Sanity-checks coordinate-capture round-trip still lands correctly at target DPI (SC-9f round-trip extends to in-UI capture). |

*Note: Phase 6 SCs (1-5) map to SC-10 a-h operator scenarios; the static gate's checks 47-59 are necessary-but-not-sufficient — operator return of filled SC-10 a-h results template is the phase gate per Phase 0/1/2/2.1/3/4/5 precedent.*

---

## Validation Sign-Off

- [ ] All tasks have `<automated>` verify or Wave 0 dependencies
- [ ] Sampling continuity: every commit on Phase 6 plans runs `bash scripts/check-foundation.sh`
- [ ] Wave 0 covers all MISSING references (Plan 06-01 substrate adds checks 47-59 + SC-10 a-h prose + 4 placeholder .ico files + Ahk2Exe-AddResource directives)
- [ ] No watch-mode flags
- [ ] Feedback latency < 300 ms (static gate; operator UAT is wall-clock async)
- [ ] `nyquist_compliant: true` set in frontmatter (gate-flip after Plan 06-03 finalize confirms `fails=0`, `expected_red=0`, off-tree negative fixtures each prove their check load-bearing)

**Approval:** pending
