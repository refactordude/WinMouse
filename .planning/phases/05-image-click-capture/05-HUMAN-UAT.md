---
status: partial
phase: 05-image-click-capture
source: ["05-VERIFICATION.md"]
started: 2026-05-22T00:00:00Z
updated: 2026-05-22T00:00:00Z
---

## Current Test

[awaiting human testing on Win10 1607 LTSB target]

## Tests

### 1. SC-9a — IMG-01 happy path (image template found and clicked)
expected: Place small distinctive PNG (e.g. Notepad's "File" menu) on screen; build `image` step pointing at it; trigger; verify cursor lands on target and click fires; menu opens.
result: [pending]

### 2. SC-9b — IMG-02 not-found abort (no best-guess click) [HIGH PRIORITY]
expected: Trigger `image` step whose template is NOT on screen; verify step fails (tray tooltip + MsgBox); verify SEQUENCE aborts (no later steps run); verify NO best-guess click was emitted (cursor stays where it was).
result: [pending]

### 3. SC-9c — IMG-03 ambiguity abort (two identical regions present) [HIGH PRIORITY]
expected: Place TWO identical templates on screen (e.g. two open Notepads); trigger; verify step fails with `ambiguous` reason; sequence aborts.
result: [pending]

### 4. SC-9d — IMG-03 + IMG-04 tolerance + region restriction
expected: Build `image` step with `tolerance: 0.01` + `region: {x:0,y:0,w:960,h:540}`; verify step succeeds at looser tolerance when exact match would fail; verify it does NOT match templates outside the region.
result: [pending]

### 5. SC-9e — IMG-05 wait-for-appearance + panic responsiveness [HIGH PRIORITY — verifies WR-01 fix]
expected: Build `image` step with `wait_ms: 5000`; trigger when target is NOT on screen; bring target on screen mid-wait → verify success + click. Then re-run and press panic mid-wait → verify abort within ≤ 50 ms; verify NO MsgBox appears (WR-01 live-read suppression should fire); cursor/modifier clean; next trigger fires.
result: [pending]

### 6. SC-9f — ACT-02 capture round-trip
expected: Press `Ctrl+Shift+NumpadDot` over a target; copy X,Y from MsgBox into `click` step; trigger; verify cursor lands at captured X,Y on same display at target DPI (proves capture and injection share same virtual-desktop coord space).
result: [pending]

## Summary

total: 6
passed: 0
issues: 0
pending: 6
skipped: 0
blocked: 0

## Gaps

None at the static layer — all 17 static must-haves (M1-M17) verified; behavioral SC-1..SC-6 (mapped to SC-9 a-f) deferred to operator UAT per Phase 0/1/2/2.1/3/4 precedent (static green is NOT the phase gate; UAT debt is non-blocking for autonomous progression).

## Notes

- **FindText v9.1 vendoring substitution** (user-approved deviation): the mandated v9.7+ public mirrors were unreachable from the dev box; Descolada v9.1 was vendored instead. Behavioral validity of match reliability (especially dilation algorithm behavior in SC-9d looser-tolerance scenario) is the truth gate. If SC-9d fails with v9.1, a v9.7+ fork swap is the planned recovery path (forward-compat call shape preserved per D-04 / RESEARCH §1).
- **WR-01 fix verification:** SC-9e Variant B (panic during wait) explicitly tests the MsgBox-suppression-on-live-State.Abort behavior. Operator should confirm NO MsgBox appears when panic is pressed mid-wait.
