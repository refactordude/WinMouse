---
status: partial
phase: 01-foundation
source: [01-VERIFICATION.md]
started: 2026-05-19T04:10:00Z
updated: 2026-05-19T04:10:00Z
---

## Current Test

[awaiting human testing on the real Windows 10 Enterprise 2016 LTSB build-14393 target — see docs/PHASE1-TEST-PROTOCOL.md]

## Tests

### 1. SC-1 — build + launch (portable, no installer/runtime)
expected: WinMouse.exe (built from build.bat on a Windows box) launches as a standard user on the Win10 1607 LTSB target with no installer and no preinstalled runtime; MotW intact or resolved via standard-user Unblock; no unrecoverable AppLocker/SmartScreen/AV block; no startup error.
result: [pending]

### 2. SC-3 — portable launch from USB / shortcut (differing "Start in") / Run dialog
expected: The same sentinel-bearing winmouse.config.json beside the exe is read in all three launch channels — config resolves from the exe's own directory regardless of the launcher-controlled working directory.
result: [pending]

### 3. SC-4a — missing config, lazy-write
expected: With no winmouse.config.json beside the exe (including from read-only / USB media), the tool starts cleanly with empty defaults AND no winmouse.config.json is created merely by launching.
result: [pending]

### 4. SC-4b — corrupt config preserved + surfaced + clean start
expected: A malformed winmouse.config.json triggers a modal MsgBox, is renamed to winmouse.config.corrupt-<UTC timestamp>.json (original bytes preserved, not overwritten), and the tool starts cleanly on empty defaults without crashing.
result: [pending]

### 5. SC-5 — read-only location: loud-fail save, no silent loss (run once a save trigger exists in Phase 6)
expected: With exe + config in a write-protected folder, a save attempt fails with an explicit MsgBox naming the path + reason; the live config is intact; the tool keeps running (does not refuse to launch / crash). Static gate already proves MoveFileExW/0x1 present and FileMove absent — this confirms runtime behavior.
result: [pending]

### 6. A1 — cJson native pretty indent (resolve RESEARCH NOTE 1 open whitespace)
expected: Once a real round-trip winmouse.config.json exists on target, the operator opens it and records the actual indentation cJson emits (tab vs N spaces). Informational — confirms Assumption A1; not pass/fail-blocking.
result: [pending]

## Summary

total: 6
passed: 0
issues: 0
pending: 6
skipped: 0
blocked: 0

## Gaps
