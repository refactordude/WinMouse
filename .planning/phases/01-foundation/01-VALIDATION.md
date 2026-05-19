---
phase: 1
slug: foundation
status: draft
nyquist_compliant: false
wave_0_complete: false
created: 2026-05-19
---

# Phase 1 — Validation Strategy

> Per-phase validation contract for feedback sampling during execution.
> **Environment reality:** no AHK runtime and no Wine on the Linux dev box —
> nothing can execute `.ahk` here. Validation = a fast **static contract gate**
> (every commit) + **operator on-target verification** (the behavioral truth,
> `human_needed`). This is the Phase 0 model; a unit-test framework would be
> theater and is explicitly NOT added.

---

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | Shell static-contract gate (`bash`), substituting for an unavailable AHK linter/runtime — Phase 0 `check-spike.sh` pattern |
| **Config file** | none — `scripts/check-foundation.sh` (new, Wave 0) |
| **Quick run command** | `bash scripts/check-foundation.sh` |
| **Full suite command** | `bash scripts/check-spike.sh && bash scripts/check-foundation.sh` (Phase 0 gate must stay green too) |
| **Estimated runtime** | ~2 seconds |

---

## Sampling Rate

- **After every task commit:** Run `bash scripts/check-foundation.sh`
- **After every plan wave:** Run `bash scripts/check-spike.sh && bash scripts/check-foundation.sh`
- **Before `/gsd-verify-work`:** Both static gates green
- **Phase gate:** both static gates green **AND** the Foundation operator
  protocol results template returned — behavioral SC-1/SC-3/SC-4/SC-5 stay
  `human_needed` until then (Phase 0 precedent; static green is NOT the gate)
- **Max feedback latency:** ~2 seconds (static gate)

---

## Per-Task Verification Map

| Req ID | Behavior | Test Type | Automated Command | File Exists | Status |
|--------|----------|-----------|-------------------|-------------|--------|
| PKG-02 | Config path derived from exe dir (`A_ScriptDir`, not working dir) | static (source anchor) | `bash scripts/check-foundation.sh` (asserts `A_ScriptDir`+`winmouse.config.json`; asserts NO cwd/relative for config) | ❌ W0 | ⬜ pending |
| PKG-02 | cJson vendored as single-file release (not `Src/`+MCL) and `#Include`d | static | `bash scripts/check-foundation.sh` (lib/cJson.ahk has `2.1.0`, no MCL `#Include`; main `#Include`s it) | ❌ W0 | ⬜ pending |
| PKG-02 | Reads config on startup; round-trips the envelope | manual/operator | Phase 0-style operator protocol (save → relaunch from USB/shortcut → bindings persist) | ❌ W0 | ⬜ pending |
| PKG-03 | Missing config → clean empty start, no file created (lazy) | static + operator | gate: no save/`FileOpen "w"` reachable at startup; operator: launch with no config from read-only media | ❌ W0 | ⬜ pending |
| PKG-03 | Corrupt config → preserved `…corrupt-<A_NowUTC>.json` + MsgBox + empty start | static + operator | gate: `winmouse.config.corrupt-`+`A_NowUTC` present, `A_Now` absent for backup; operator: feed bad file | ❌ W0 | ⬜ pending |
| PKG-03 / SC-5 | Atomic write (`MoveFileExW` REPLACE), read-only → loud MsgBox not silent loss | static + operator | gate: `MoveFileExW`+`0x1` present, `FileMove` absent on commit path; operator: save to write-protected folder | ❌ W0 | ⬜ pending |
| invariant | DPI block is first executable code; no static DPI directive | static | `bash scripts/check-foundation.sh` (DPI call-site line < first window/coord/config line) | ❌ W0 | ⬜ pending |

*Status: ⬜ pending · ✅ green · ❌ red · ⚠️ flaky*

---

## Wave 0 Requirements

- [ ] `scripts/check-foundation.sh` — covers PKG-02, PKG-03, SC-5, DPI-first invariant (new; Phase 0 `check-spike.sh` pattern + banner)
- [ ] `lib/cJson.ahk` — vendored cJson **2.1.0 release/Dist** single file (RESEARCH NOTE 3 — exact asset, no MCL `#Include`)
- [ ] Foundation operator protocol + results template (`docs/PHASE1-TEST-PROTOCOL.md`) for the on-target behavioral criteria (USB/shortcut/Run-dialog launch, read-only folder, corrupt file, missing file) — same substitute model as Phase 0
- [ ] No AHK test framework to install — none can run `.ahk` on this box; adding one would be validation theater

---

## Manual-Only Verifications

| Behavior | Requirement | Why Manual | Test Instructions |
|----------|-------------|------------|-------------------|
| Single-command `build.bat` produces a self-contained `WinMouse.exe` that launches as a standard user, no installer/runtime | PKG-02 / SC-1 | Cannot build or run an AHK exe on Linux (no AHK, no Wine) | Operator builds on a Windows box, runs the exe on the Win10 1607 LTSB target, records in the Phase 1 results template |
| Config persists across launch from USB / shortcut / Run dialog | PKG-02 / SC-3 | Working-dir vs exe-dir behavior only observable at runtime | Operator: save bindings, relaunch each of the 3 ways, confirm reload |
| Missing config → clean empty start | PKG-03 / SC-4 | Runtime startup behavior | Operator: launch with no config file present (incl. from read-only media) |
| Corrupt config → preserved + surfaced error + clean start | PKG-03 / SC-4 | Runtime parse-failure path | Operator: place a malformed `winmouse.config.json`, launch, confirm timestamped backup + MsgBox + empty start |
| Read-only location → save fails loudly, no silent data loss | SC-5 | Runtime ACL behavior | Operator: save into a write-protected folder, confirm explicit MsgBox and that the live config is intact |

---

## Validation Sign-Off

- [ ] All requirements have a static gate assertion or an operator-protocol step
- [ ] Sampling continuity: static gate runs every commit (no 3 consecutive commits without it)
- [ ] Wave 0 covers all MISSING references (`check-foundation.sh`, `lib/cJson.ahk`, operator protocol doc)
- [ ] No watch-mode flags
- [ ] Feedback latency < 5s (static gate ~2s)
- [ ] `nyquist_compliant: true` set in frontmatter once Wave 0 lands

**Approval:** pending
