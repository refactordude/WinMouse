---
status: partial
phase: 02-hook-engine
source: [02-VERIFICATION.md]
started: 2026-05-19T08:00:00Z
updated: 2026-05-19T08:00:00Z
---

## Current Test

[awaiting human testing on the real Windows 10 Enterprise 2016 LTSB build-14393 target — see docs/PHASE2-TEST-PROTOCOL.md]

## Tests

### 1. SC-1 — global focus-steal trigger + anti-clobber pass-through
expected: modifier+numpad binding fires while Notepad is focused (global WH_KEYBOARD_LL hook); the combo is swallowed (not leaked into Notepad); a bare numpad key passes through untouched.
result: [pending]

### 2. SC-2 — NumLock independence
expected: the same physical trigger fires identically with NumLock ON and OFF (both name families bound).
result: [pending]

### 3. SC-3 — TRIG-04 exactly-once (a/b/c)
expected: (a) held key for several seconds → stub ran EXACTLY ONCE; (b) release then press again → second run fires; (c) re-press while running → dropped (single-flight).
result: [pending]

### 4. SC-4 — panic (a–e)
expected: (a) Pause while idle → swallowed no-op; (b) panic during stub → prompt abort; (c) panic during a bounded wait → aborts; (d) Ctrl+Pause (→CtrlBreak) → fires; (e) Ctrl+NumLock interaction recorded as accepted fail-safe edge (not a defect).
result: [pending]

### 5. SC-5 — 30-minute soak + auto re-arm
expected: hotkeys + panic still fire after 30 min; HooksLost never falsely set; no input hiccup from the watchdog re-arm; LowLevelHooksTimeout registry value recorded.
result: [pending]

## Summary

total: 5
passed: 0
issues: 0
pending: 5
skipped: 0
blocked: 0

## Gaps
