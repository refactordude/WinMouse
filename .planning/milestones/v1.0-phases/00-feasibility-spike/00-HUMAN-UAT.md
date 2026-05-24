---
status: partial
phase: 00-feasibility-spike
source: [00-VERIFICATION.md]
started: 2026-05-18T00:00:00Z
updated: 2026-05-18T00:00:00Z
---

## Current Test

[awaiting human testing on the real Win10 Enterprise 2016 LTSB build-14393 target]

## Tests

### 1. SC-1 — Unsigned exe launches as a standard user under corporate policy
expected: The exe launches (the PASS/FAIL MsgBox appears) as a standard user with Mark-of-the-Web intact OR after a standard-user Unblock step. No hard AppLocker/SmartScreen/AV block that cannot be resolved via the documented escape-path ladder.
instructions: Build `WinMouse-spike.exe` via `build.bat` on a Windows dev box, then follow `docs/PHASE0-TEST-PROTOCOL.md` steps Pre, Build, SC-1a, SC-1b, SC-1c in order. Transfer the exe via browser download or USB (so Zone.Identifier MotW is present), double-click as the standard user on the locked-down target. Record launch outcome, dialog text + screenshot, AppLocker Event ID 8004 presence, and AV quarantine state.
result: [pending]

### 2. SC-2 — DPI path identification + coordinate round-trip on the real display
expected: DPI path used = SetProcessDPIAware (user32); SetProcessDpiAwarenessContext absent (expected on build 14393); all 5 round-trip points PASS (dx<=1 AND dy<=1); overall PASS; RtlGetVersion = 10.0.14393.
instructions: After a successful SC-1 launch, follow `docs/PHASE0-TEST-PROTOCOL.md` step SC-2. Transcribe the spike's result MsgBox verbatim into the RESULTS TEMPLATE — DPI path used, which of the 3 DPI APIs were available, the 5-point round-trip table (tx, ty, ax, ay, dx, dy, PASS/FAIL for 4 corners + center), max dx/dy, overall PASS/FAIL, OS build (all three sources), virtual-desktop metrics. Paste the filled template into `docs/PHASE0-FINDINGS.md` §4 and record the Go/No-Go decision in §1–§3 and the PROJECT.md Key Decisions row.

result: [pending]

## Summary

total: 2
passed: 0
issues: 0
pending: 2
skipped: 0
blocked: 0

## Gaps
