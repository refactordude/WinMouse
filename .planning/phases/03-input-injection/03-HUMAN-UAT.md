---
status: partial
phase: 03-input-injection
source: [03-VERIFICATION.md]
started: 2026-05-21T00:00:00Z
updated: 2026-05-21T00:00:00Z
---

## Current Test

[awaiting human testing — operator runs on real Win10 1607 LTSB target]

## Tests

### 1. SC-7a — Chord delivery (ACT-04)
expected: Ctrl+S delivers Save-As; {Enter}, {Tab}, {NumpadEnter}, {Right} all arrive correctly via scancode SendInput in the focused app
result: [pending]
why_human: Linux dev box has no AHK toolchain or Wine; behavioral correctness of SendInput cannot be verified statically
protocol: docs/PHASE2-TEST-PROTOCOL.md SC-7a

### 2. SC-7b — Sentinel-loop closure (Phase-3 SC-2 / ROADMAP SC-2)
expected: Injecting a key that collides with a registered trigger does NOT re-trigger the Phase-2 hook; second dispatch absent
result: [pending]
why_human: End-to-end hook + injector loop closure requires running WinMouse.exe on the real Win10 1607 LTSB target
protocol: docs/PHASE2-TEST-PROTOCOL.md SC-7b

### 3. SC-7c — No stuck modifier on mid-chord panic (Phase-3 SC-3)
expected: Panic mid-chord — injector-pressed Ctrl is released (plain 'a' arrives), user physically-held Ctrl is NOT spuriously released
result: [pending]
why_human: Modifier-release behavior under live panic requires on-target execution
protocol: docs/PHASE2-TEST-PROTOCOL.md SC-7c

### 4. SC-7d — Absolute virtual-desktop mouse on multi-monitor negative-X target (Phase-3 SC-4)
expected: MouseMove hits within ≤1px on a secondary monitor at negative X. ROADMAP SC-4 requires MOUSEEVENTF_ABSOLUTE|MOUSEEVENTF_VIRTUALDESK; the PRIMARY path (AHK MouseMove) uses MOUSEEVENTF_ABSOLUTE WITHOUT MOUSEEVENTF_VIRTUALDESK. If SC-7d fails, the commented MOUSEINPUT VIRTUALDESK fallback (src/WinMouse.ahk L941-L966) must be activated.
result: [pending]
why_human: Multi-monitor coordinate correctness requires the real hardware layout; the VIRTUALDESK gap is only provable on-target
protocol: docs/PHASE2-TEST-PROTOCOL.md SC-7d

### 5. SC-7e — SC-1..SC-6 non-regression with Phase 3 active
expected: All prior SCs still pass with the Phase-3 injector loaded; sentinel does NOT mask panic (physical events bypass InputLevel)
result: [pending]
why_human: Requires running full test suite on real target
protocol: docs/PHASE2-TEST-PROTOCOL.md SC-7e

### 6. CR-01 behavioral impact — Cfg.bindings property access on Map crashes with non-empty config
expected: RegisterTriggers() should iterate bindings without crash. Currently `for b in Cfg.bindings` (src/WinMouse.ahk:557) throws PropertyError after LoadConfig replaces Cfg with a Map (cJson returns Map for JSON objects). With EMPTY config this does not trigger. Operator must confirm either (1) startup with one-binding config does NOT crash, OR (2) confirm CR-01 is pre-existing (Phase-2 precedent) and Phase-3 did not introduce or worsen it. Strongly recommend `/gsd-code-review-fix 3` before behavioral UAT — the SC-7a protocol uses a 4-binding fixture that would trigger this crash.
result: [pending]
why_human: Bug is in Phase-1/2 code (line 557 is RegisterTriggers, line 159 Cfg init); the crash path is triggered by LoadConfig on any non-empty config — requires live execution to observe
protocol: docs/PHASE2-TEST-PROTOCOL.md SC-7a fixture, plus the existing 01-HUMAN-UAT.md / 02-HUMAN-UAT.md startup tests retroactively cover this

## Summary

total: 6
passed: 0
issues: 0
pending: 6
skipped: 0
blocked: 0

## Gaps
