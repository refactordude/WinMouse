---
phase: 4
slug: sequence-engine
status: draft
nyquist_compliant: false
wave_0_complete: false
created: 2026-05-21
---

# Phase 4 — Validation Strategy

> Per-phase validation contract for feedback sampling during execution.

---

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | Static-gate (`scripts/check-foundation.sh`, Bash 5+ + grep/awk/sed/md5sum) + Operator on-target protocol (`docs/PHASE2-TEST-PROTOCOL.md` SC-8 a-d, human_needed). NO unit/integration test framework — the Linux dev box has neither AHK nor Wine, so behavioral truth lives in the operator protocol per Phase 0/1/2/2.1/3 precedent. |
| **Config file** | `scripts/check-foundation.sh` (the static-gate "config" IS the script — 30 checks today, Phase 4 adds checks 31+ via Plan 04-01 substrate, finalized in Plan 04-03) |
| **Quick run command** | `bash scripts/check-foundation.sh` |
| **Full suite command** | `bash scripts/check-foundation.sh` + return-of-filled-results-template from operator on the LTSB target per `docs/PHASE2-TEST-PROTOCOL.md` |
| **Estimated runtime** | ~150 ms on the dev box; operator on-target SC-8 a-d ~10-15 minutes |

---

## Sampling Rate

- **After every task commit:** Run `bash scripts/check-foundation.sh` (must exit 0)
- **After every plan wave:** Run `bash scripts/check-foundation.sh` (must exit 0 with PASS-count growing — `fails=0`, `expected_red=0` finalized after Plan 04-03)
- **Before `/gsd-verify-work`:** Static gate must be green AND operator SC-8 a-d filled results template returned (human_needed; static green is NOT the gate)
- **Max feedback latency:** ~150 ms (static gate); operator UAT is wall-clock async per Phase 0/1/2/2.1/3 precedent

---

## Per-Task Verification Map

| Task ID | Plan | Wave | Requirement | Threat Ref | Secure Behavior | Test Type | Automated Command | File Exists | Status |
|---------|------|------|-------------|------------|-----------------|-----------|-------------------|-------------|--------|
| 04-01-01 | 01 | 1 | ACT-01, ACT-03, ACT-05 | V5 (input validation, V7 (error handling) | `p4_red` substrate adds checks 31-37 EXPECTED-RED; SC-8 a-d prose added in place | static | `bash scripts/check-foundation.sh` (expected_red grows, fails=0) | ❌ W0 (Plan 04-01 creates) | ⬜ pending |
| 04-01-02 | 01 | 1 | ACT-01, ACT-03, ACT-05 | — | SC-8 a-d operator protocol prose added to `docs/PHASE2-TEST-PROTOCOL.md` in place; SC-1..SC-7 byte-stable diff-confirmed | static + doc-diff | `bash scripts/check-foundation.sh` + `diff` against pre-edit SC-1..SC-7 region | ❌ W0 (Plan 04-01 creates) | ⬜ pending |
| 04-02-01 | 02 | 2 | ACT-01, ACT-03, ACT-05 | V5, V7 | `ValidateStep` defined; called inside `RegisterTriggers` per-binding `try` block BEFORE the first `Hotkey()` call; rejects via `throw ValueError("binding '" nm "': step " idx " " reason)` folded into existing `bad .=` aggregation | static (source-shape) | `bash scripts/check-foundation.sh` (check 36 PASS) | ❌ W0 | ⬜ pending |
| 04-02-02 | 02 | 2 | ACT-01, ACT-03, ACT-05 | V5, V7 | `DispatchStep` defined; replaces WorkerTick stub body lines 735-744; `click`→`InjectMouseMove`+`InjectMouseButton`; `type`→`InjectText`; `wait`→`A_TickCount`/`Sleep`/`State.Abort` chunked loop; pre-step `if (State.Abort) break` gate | static (source-shape) | `bash scripts/check-foundation.sh` (checks 31-35 PASS; check 37 byte-stable envelope PASS) | ❌ W0 | ⬜ pending |
| 04-03-01 | 03 | 3 | ACT-01, ACT-03, ACT-05 | V5, V7 | Flip every `p4red()` invocation to `fail()`; REMOVE `p4_red` counter + helper + informational footer block; banner/reminder/success-echo rewritten to "MUST-PASS as of Plan 04-03"; mirrors Plan-02-03 / 02.1-03 / 03-03 finalize discipline | static | `bash scripts/check-foundation.sh` (fails=0, expected_red=0) | ❌ W0 (Plan 04-03 finalizes) | ⬜ pending |
| 04-03-02 | 03 | 3 | ACT-01, ACT-03, ACT-05 | V5 | Off-tree negative-test fixtures (in /tmp, never committed) confirm each new Phase-4 check is load-bearing in its bad direction; mirrors Plan 03-03 F1-F5 fixture lifecycle | static (manual + bash) | Manual fixture per check (≥5 fixtures, one per new MUST-PASS check) → verify each FAILS the gate in its bad direction; restore canonical | ❌ W0 (Plan 04-03 verifies) | ⬜ pending |

*Status: ⬜ pending · ✅ green · ❌ red · ⚠️ flaky*

---

## Wave 0 Requirements

- [ ] `scripts/check-foundation.sh` checks 31-37 (Plan 04-01 substrate adds them as EXPECTED-RED via `p4_red`, Plan 04-03 finalize flips to `fail()` + REMOVES the `p4_red` mechanism). Each check anchored to EXECUTABLE AHK lines, never prose:
  - check 31: `DispatchStep` defined + switches on `step["type"]`
  - check 32: dispatcher contains `InjectMouseMove(` and `InjectMouseButton(` in the click branch (D-08 two-call invariant)
  - check 33: dispatcher contains `InjectText(` in the type branch
  - check 34: wait branch contains `A_TickCount`, `Sleep(`, and `if (State.Abort)` — the D-05 chunked-loop signature
  - check 35: pre-step `if (State.Abort)` immediately precedes `DispatchStep(` (D-12)
  - check 36: `ValidateStep` defined + reachable from `RegisterTriggers` before the first `Hotkey()` call (D-16)
  - check 37: WorkerTick lines 727-733 + 745-752 byte-stable (D-13 defence-in-depth)
- [ ] `docs/PHASE2-TEST-PROTOCOL.md` SC-8 a-d sections + new RESULTS TEMPLATE block appended to the END of the existing template (Plan 03-01 "extend in place" precedent). SC-1..SC-7 prose byte-stable (diff-confirm).
- [ ] No new test files. No new framework install. Phase 4 uses the existing Bash gate + the existing operator protocol document.

---

## Manual-Only Verifications

| Behavior | Requirement | Why Manual | Test Instructions |
|----------|-------------|------------|-------------------|
| SC-8a: 4-step binding (click → type → wait → click) executes once on trigger; no stuck mods; single-flight clears | ACT-01, ACT-03, ACT-05 (composite); SC-1 | No AHK + no Wine on Linux dev box; behavioral truth = operator on LTSB target | Operator builds the 4-step binding in `winmouse.config.json`; launches `WinMouse.exe`; presses the bound trigger inside Notepad; verifies click→text→pause→double-click artefact in order; verifies subsequent trigger fires (single-flight cleared) |
| SC-8b: Panic during `ms: 5000` wait aborts within ≤50 ms; cursor/modifier state clean | ACT-05; SC-2, SC-3 | Same as above; latency measurement is operator wall-clock | Operator builds a `wait: 5000` binding; triggers; presses Pause/Break panic mid-wait; verifies abort within ≤50 ms (subjective "immediate") + modifier integrity check + subsequent trigger fires |
| SC-8c: Panic during 20-click tight loop aborts within ≤25 ms; single-flight clears | ACT-01; SC-3 | Same as above | Operator builds a 20-`click` binding (each `count: 1` at varied coords); triggers; presses panic mid-loop; verifies abort within ≤25 ms + cursor/mod clean + subsequent trigger fires |
| SC-8d: Malformed step → binding REJECTED at startup with aggregated MsgBox naming binding + step index + reason; valid bindings remain armed | D-16 step-shape validation | Same as above; user-facing error MsgBox content is human-judgement | Operator places config with one malformed step (e.g. `{"type":"click","x":"100","y":200,"button":"left","count":1}` — `x` as string); launches; observes MsgBox with binding name + step index + reason; verifies valid bindings in same config still fire |

*Note: SC-1..SC-4 (4 success criteria) map to SC-8 a-d operator scenarios; the static gate's checks 31-37 are necessary-but-not-sufficient — operator return of filled results template is the phase gate per Phase 0/1/2/2.1/3 precedent.*

---

## Validation Sign-Off

- [ ] All tasks have `<automated>` verify or Wave 0 dependencies
- [ ] Sampling continuity: every commit on Phase 4 plans runs `bash scripts/check-foundation.sh` (no 3 consecutive tasks without automated verify — guaranteed by per-task commit cadence)
- [ ] Wave 0 covers all MISSING references (Plan 04-01 substrate)
- [ ] No watch-mode flags
- [ ] Feedback latency < 200 ms (static gate; operator UAT is wall-clock async)
- [ ] `nyquist_compliant: true` set in frontmatter (gate-flip after Plan 04-03 finalize confirms `fails=0`, `expected_red=0`, and 5 off-tree negative fixtures each prove their check is load-bearing)

**Approval:** pending
