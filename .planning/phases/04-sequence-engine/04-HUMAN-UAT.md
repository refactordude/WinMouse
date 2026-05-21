---
status: partial
phase: 04-sequence-engine
source: ["04-VERIFICATION.md"]
started: 2026-05-21T19:30:00Z
updated: 2026-05-21T19:30:00Z
---

## Current Test

[awaiting human testing on Win10 1607 LTSB target]

## Tests

### 1. SC-8a — Ordered exactly-once 4-step composite (ROADMAP SC-1 + SC-4)
expected: A 4-step binding (click → type → wait → click) executes once on trigger inside Notepad; cursor lands at coordinates; text appears; double-click registers; no modifiers stuck; subsequent trigger fires (single-flight cleared).
result: [pending]

### 2. SC-8b — Panic during 5000 ms wait, ≤50 ms abort latency (ROADMAP SC-2 + SC-3)
expected: Build a `wait: 5000` step binding; trigger; press Pause/Break panic mid-wait; sequence aborts subjectively immediate (≤50 ms wall-clock); cursor/modifier state clean; subsequent trigger fires.
result: [pending]

### 3. SC-8c — Panic during 20-click tight loop, ≤25 ms abort latency (ROADMAP SC-3 + SC-4)
expected: Build a 20-click binding (each `count: 1` at varied screen coords); trigger; press panic mid-loop; abort within ≤25 ms (between-steps granularity); cursor/modifier clean; subsequent trigger fires.
result: [pending]

### 4. SC-8d — Malformed step rejected at startup (D-16 / V5 ASVS L1)
expected: Place hand-edited config with one malformed step (e.g. `{"type":"click","x":"100","y":200,"button":"left","count":1}` — `x` as string); launch WinMouse.exe; observe MsgBox listing binding name + step index + reason; verify other (valid) bindings in the same config still fire when triggered.
result: [pending]

## Summary

total: 4
passed: 0
issues: 0
pending: 4
skipped: 0
blocked: 0

## Gaps

None — all 14 static must-haves (M1-M14) verified; behavioral SC-1..SC-4 deferred to operator UAT per Phase 0/1/2/2.1/3 precedent (static green is NOT the phase gate; UAT debt is non-blocking for autonomous progression).
