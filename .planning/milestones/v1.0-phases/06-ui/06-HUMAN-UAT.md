---
status: partial
phase: 06-ui
source: ["06-VERIFICATION.md"]
started: 2026-05-23T00:00:00Z
updated: 2026-05-23T00:00:00Z
---

## Current Test

[awaiting human testing on Win10 1607 LTSB target]

## Tests

### 1. SC-10a — Tray icon + window open/close + bindings list (BIND-07)
expected: Left-click tray icon; window opens showing bindings ListView with existing config bindings; close via `X`; window HIDES (not destroys); re-opens cleanly via tray.
result: [pending]

### 2. SC-10b — Bindings CRUD (BIND-01..05) [HIGH PRIORITY — verifies WR-01R candidate-then-commit]
expected: Click `Add New`; fill trigger + name; add 1 step; save; verify new binding fires when trigger pressed. Edit binding (rename + change trigger); save; verify old trigger no longer fires + new trigger fires. Delete binding; verify trigger no longer fires. CRITICAL: try to save a binding with an invalid trigger; verify Cfg.bindings is NOT mutated (close window without saving and verify state intact on reopen).
result: [pending]

### 3. SC-10c — Duplicate-trigger soft-warn (BIND-06)
expected: Create two bindings with same trigger; verify soft-warn modal on second `Save`; `Save Anyway` path proceeds; `Cancel` path leaves first binding intact.
result: [pending]

### 4. SC-10d — Step builder (STEP-01, STEP-02) [HIGH PRIORITY — verifies CR-02 ItemCheck wire]
expected: Add steps via `Add` / `Insert ↑` / `Move ↑↓` / `Delete` buttons; toggle row-prefix Checked checkbox to disable a step; SAVE; CLOSE window; REOPEN; verify Checked state persisted from config. Trigger the binding; verify disabled steps are SKIPPED at runtime.
result: [pending]

### 5. SC-10e — Capture-button auto-fill (ACT-02 extension) [HIGH PRIORITY — verifies CR-01 two-stage region capture]
expected: In click step editor click `Capture`; window hides; move cursor; press capture key OR click `Use`; X/Y populates editor fields; save; dry-run; verify cursor lands at captured X/Y. ALSO: in image step editor click `Capture Region`; perform TWO-STAGE capture (top-left then bottom-right); verify `region.x/y/w/h` populated correctly (w/h are derived from the two corner coords, NOT raw cursor X/Y written into w/h fields).
result: [pending]

### 6. SC-10f — Dry-run pass + fail (STEP-03) [HIGH PRIORITY — SAFE-01 panic latency ≤ 50 ms shipping bar]
expected: Build 4-step happy-path binding; click `Dry Run`; verify per-step `⏳→✓` progression; binding completes. Change one step to `image` step with missing PNG; dry-run; verify failed step row turns RED + reason in status bar + Tier-2 MsgBox appears. Press panic during a dry-run `wait` step; verify abort within ≤ 50 ms + cursor/modifier clean.
result: [pending]

### 7. SC-10g — Tray running indicator (UI-01) + Aborted + HooksLost states [HIGH PRIORITY — verifies CR-03 real-trigger highlight + WR-03 hooks-lost modal]
expected: Trigger multi-step binding; verify tray switches `Armed` → `Running` → `Armed`; tooltip shows step N/M. Trigger aborting binding (e.g. image-not-found); verify `Armed` → `Running` → `Aborted` → (auto) `Armed`; verify failed step highlights in editor IF binding is open (CR-03 real-trigger surface). Simulate hooks-lost; verify `HooksLost` state surface + recovery; verify modal after ~3 seconds in HooksLost without recovery (WR-03 streak fix).
result: [pending]

### 8. SC-10h — Window position + DPI sanity
expected: Open window; move and resize; close; reopen; verify position + size restored from ui.window block (D-32). Sanity-check coordinate-capture round-trip still lands correctly at target DPI (SC-9f round-trip extends to in-UI capture).
result: [pending]

## Summary

total: 8
passed: 0
issues: 0
pending: 8
skipped: 0
blocked: 0

## Gaps

None at the static layer — all 19 static must-haves (M1-M19) verified; behavioral SC-1..SC-5 (mapped to SC-10 a-h) deferred to operator UAT per Phase 0/1/2/2.1/3/4/5 precedent (static green is NOT the phase gate; UAT debt is non-blocking for milestone progression).

## Notes

- **CR-01/CR-02/CR-03 fix verification:** SC-10e tests CR-01 two-stage region capture; SC-10d step 6 tests CR-02 ItemCheck-to-enabled persistence; SC-10g tests CR-03 real-trigger failed-step highlight.
- **WR-01R candidate-then-commit:** SC-10b's invalid-trigger test specifically exercises the candidate-then-commit invariant (Cfg.bindings unchanged on validation fail).
- **Rule-2 deviation accepted:** CR-03 fix broadens D-26 narrow exemption (try/catch + State.Abort flip detector around DispatchStep in WorkerTick) — preserves Phase-5 ReportStepFailure byte-stability while enabling real-trigger failure surfacing. Documented in 06-REVIEW-FIX.md and 06-VERIFICATION.md.
- **FindText v9.1 substitution (Phase 5 user-approved deviation):** still in effect; the dilation-algorithm gap is forensic-grade; operator UAT (SC-9a-f from Phase 5 + SC-10 from Phase 6) is the truth gate.
- **Two Info items deferred to v2 polish:** IN-01R (OnExitWinMouse not mirroring WR-04 fully); IN-02R (AnyStepEnabled doubly-negated condition).
