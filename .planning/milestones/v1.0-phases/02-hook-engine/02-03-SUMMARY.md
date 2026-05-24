---
phase: 02-hook-engine
plan: 03
subsystem: api
tags: [autohotkey, ahk-v2, off-hook-worker, single-flight, watchdog, hook-rearm, abort, static-gate-finalize, trig-04, safe-01]

# Dependency graph
requires:
  - phase: 01-foundation
    provides: "src/WinMouse.ahk Phase-1 region (lines 1-295, byte-frozen), scripts/check-foundation.sh checks 1-11"
  - phase: 02-hook-engine
    provides: "02-01: check-foundation.sh checks 12-20 (p2_red EXPECTED-RED) + docs/PHASE2-TEST-PROTOCOL.md; 02-02: global State (Running/Abort/HooksLost/Heartbeat/Job/Pressed), InstallKeybdHook, RegisterTriggers + TriggerHandler/TriggerUpHandler up-edge guard, RegisterPanic + PanicHandler"
provides:
  - "src/WinMouse.ahk Phase-2 worker region: WorkerTick (off-hook SetTimer single-flight stub), ReleaseHeldModifiers_Stub (Phase-3 modifier-release contract hook point), Watchdog (unconditional Force re-arm + best-effort debounced HooksLost), global HooksLostNotified, two SetTimer wirings"
  - "scripts/check-foundation.sh finalized: Phase-2 checks 12-20 MUST-PASS (p2red()->fail()); p2_red counter/helper/footer-block removed; banner+footer updated; the Phase-2 deferral is over (no EXPECTED-RED remains for ANY phase)"
affects: [Phase 3 (injector — implements the ReleaseHeldModifiers_Stub body, the modifier-release-on-abort contract), Phase 4 (sequence engine — replaces the WorkerTick stub loop with real step dispatch), Phase 6 (tray — consumes State.HooksLost set by Watchdog)]

# Tech tracking
tech-stack:
  added: []
  patterns:
    - "Off-hook SetTimer pseudo-thread for ALL sequence-body work: the hook NEVER runs a sequence (only fills State.Job); Sleep/MsgBox are permitted in WorkerTick/Watchdog because they are NOT hook handlers (gate check 17 only scans the three hook handlers)"
    - "Single-flight via a finally-guaranteed gate: State.Running closes on drain, ALWAYS reopens in a finally (cannot wedge closed on abort/normal-end/exception — T-02-08)"
    - "Unconditional periodic defensive InstallKeybdHook(true,true) re-arm as the FIRST Watchdog statement — recovery is NEVER gated on the unqueryable hook-loss detection (RESEARCH NOTE 3); HooksLost is a best-effort debounced SIGNAL only"
    - "Contract hook point (ReleaseHeldModifiers_Stub) statically present from Phase 2 so the abort/cleanup contract is stable; Phase 3 fills the body — a CONTRACT stub, not a placeholder"
    - "Last-wave finalize discipline: the deferral wave's p2red()/p2_red EXPECTED-RED mechanism is fully removed in the finalizing wave; deferred checks become ordinary mandatory checks (mirrors Phase-1 Plan 01-03 finalizing 8-9)"

key-files:
  created: []
  modified:
    - "src/WinMouse.ahk (additive Phase-2 worker region appended after RegisterPanic(); lines 1-295 byte-frozen; 506 -> 609 lines)"
    - "scripts/check-foundation.sh (Phase-2 checks 12-20 flipped p2red()->fail(); p2_red counter/helper/footer-block removed; banner/header/footer updated to MUST-PASS; checks 1-11 logic untouched)"

key-decisions:
  - "WorkerTick / ReleaseHeldModifiers_Stub / Watchdog appended VERBATIM from 02-RESEARCH.md Patterns 3 & 4 (as the plan supplied), immediately after the Plan 02-02 RegisterPanic() call line — no architectural change, the off-hook worker is the CONTEXT.md-locked Phase-2 STUB boundary (proves dispatch + single-flight + abort + the modifier-release contract; real step execution is Phase 4, real modifier release is Phase 3)"
  - "Watchdog's FIRST executable statement is the UNCONDITIONAL `InstallKeybdHook true, true` — re-arm is the recovery guarantee and is NEVER gated on the HooksLost heuristic (RESEARCH NOTE 3 / Pitfall 4; UNCOND_OK acceptance asserts the re-arm precedes any `if (`)"
  - "Plan 02-02's TriggerHandler/TriggerUpHandler/PressKey/State.Pressed and the paired ' up' hotkey registrations were NOT touched — the TRIG-04 up-edge guard (check 20) stays GREEN; this plan adds only the orthogonal worker single-flight half"
  - "#Include acceptance grep: carried forward the Wave-2 (02-02-SUMMARY deviation #2) Rule-3 refinement — the literal `grep -c '#Include' == 1` is unsatisfiable under the byte-freeze (the frozen Phase-1 region already has 4 comment mentions + 1 real directive = 5, identical to HEAD). Verified the INTENT instead: `grep -cE '^[[:space:]]*#Include' == 1` (one real directive) and `sed -n '296,$p' | grep -c '#Include' == 0` (zero added by the Phase-2 region). Same minimal refinement, no architecture change."

patterns-established:
  - "global HooksLostNotified debounce flag (set with the MsgBox, cleared on heartbeat recovery) so the hook-loss MsgBox fires at most once per loss episode"
  - "Finalize-wave footer: a single combined static-vs-behavioral caveat covering BOTH phases' human_needed SCs; the 'not proof of on-target' self-banner string preserved (check 3 self-greps $0 for it)"

requirements-completed: [TRIG-04, SAFE-01]

# Metrics
duration: 8min
completed: 2026-05-19
---

# Phase 2 Plan 03: Off-Hook Worker + Watchdog Finalize Summary

**Appended the off-hook `WorkerTick` single-flight STUB (closes `State.Running`, drains the one-slot `State.Job`, polls `State.Abort` between every stub step, ALWAYS clears the gate + calls `ReleaseHeldModifiers_Stub()` in a `finally`), the `ReleaseHeldModifiers_Stub` Phase-3 modifier-release contract hook point, the `Watchdog` (UNCONDITIONAL `InstallKeybdHook true,true` Force re-arm as its first statement + best-effort debounced `HooksLost`), and the two `SetTimer` wirings — then finalized `scripts/check-foundation.sh`: Phase-2 checks 12-20 flipped from `p2red()` EXPECTED-RED to `fail()` MUST-PASS, the `p2_red` mechanism removed, banner/footer rewritten. The full gate is now ALL-20-PASS exit 0 and proven to hard-fail exit 1 on a missing Phase-2 token or a missing `TriggerUpHandler`. Phase-1 region byte-frozen.**

## Performance

- **Duration:** ~8 min
- **Started:** 2026-05-19 (Phase 02 Wave 3 — final wave)
- **Completed:** 2026-05-19
- **Tasks:** 2 (both `type=auto`, autonomous, no checkpoints)
- **Files modified:** 2 (`src/WinMouse.ahk` additive; `scripts/check-foundation.sh` in-place finalize)

## Accomplishments

- **Task 1** appended after the Plan 02-02 `RegisterPanic()` call line (file grew 506 -> 609 lines, all additive Phase-2 worker region):
  - `WorkerTick()` — off-hook `SetTimer` single-flight worker STUB: `if (State.Running || !State.Job) return`; closes `State.Running := true`; drains `job := State.Job` / `State.Job := 0`; resets `State.Abort := false`; STUB `loop 20` polling `State.Abort` between every step (`break` on abort) with a bounded off-hook `Sleep 50`; a `finally` that ALWAYS calls `ReleaseHeldModifiers_Stub()` then `State.Running := false` (gate cannot wedge — T-02-08).
  - `ReleaseHeldModifiers_Stub()` — the modifier-release-on-abort CONTRACT hook point, intentionally empty in Phase 2 (Phase 3 injector implements the body).
  - `global HooksLostNotified := false` + `Watchdog()` — FIRST statement is the UNCONDITIONAL `InstallKeybdHook true, true` defensive Force re-arm (RESEARCH NOTE 3); then a best-effort `silentMs`/`A_TimeIdle` heuristic that debounce-sets `State.HooksLost` + a one-shot MsgBox, and clears both on heartbeat recovery.
  - `SetTimer WorkerTick, 25` and `SetTimer Watchdog, 3000` bare statements.
  - → checks 18 + 19 turned GREEN; checks 12-17 + 20 stayed GREEN (not regressed).
- **Task 2** finalized `scripts/check-foundation.sh` (in place, scoped to that file only):
  - Removed `p2_red=0` and the `p2red()` helper; checks 12-20 every `p2red "..."` invocation flipped to `fail "..."` with the message updated to `(MUST-PASS as of Plan 02-03 — Phase-2 source delivered)`. Check 17's existing hard `fail` for an actually-found forbidden token stays as-is; its two `p2red` branches (handlers-undefined, `$MAIN`-absent) flipped to `fail`. Check 20's `p2red` branch flipped to `fail` (the TRIG-04 up-edge guard is now mandatory).
  - Removed the footer `if [ "$p2_red" -gt 0 ]` informational block; extended the reminder with the Phase-2 static-vs-behavioral caveat (the five Phase-2 SCs stay `human_needed` via `docs/PHASE2-TEST-PROTOCOL.md`; a simulated on-target pass is rejected — Phase 0/1 precedent).
  - Top banner + Phase-2 section header echo + footer rewritten to the MUST-PASS reality (ALL checks 1-20 MUST PASS; no EXPECTED-RED remains for any phase). The `not proof of on-target` self-banner string PRESERVED (check 3 greps `$0` for it). Checks 1-11 logic byte-unchanged; `set -euo pipefail` + all `|| true` guards intact; the exit gate `[ "$fails" -eq 0 ] && [ "$expected_red" -eq 0 ]` unchanged (Phase-2 violations now increment `fails`).
  - → full gate ALL-20-PASS exit 0 with the delivered source; proven exit 1 on a missing Phase-2 token AND on a missing `TriggerUpHandler`; `check-spike.sh` still exit 0.

## Phase-1 region byte-freeze (pre/post md5 of lines 1-295)

```
Pre-edit  (02-02-SUMMARY anchor): 9268f2bf9db99dc28534cb4b6dc83a7d
Post Task 1 (src/WinMouse.ahk):   9268f2bf9db99dc28534cb4b6dc83a7d   ✓ UNCHANGED
Post Task 2 (no src change):      9268f2bf9db99dc28534cb4b6dc83a7d   ✓ UNCHANGED
```

`sed -n '1,295p' src/WinMouse.ahk | md5sum` is byte-for-byte identical to the value recorded in `02-02-SUMMARY.md` before and after both tasks. The line-162 marker text and the entire Plan 02-02 Phase-2 trigger/panic/up-edge code are untouched; all Phase-2 worker source is additive at EOF (file 506 -> 609 lines). `build.bat` unchanged; 1 real `#Include` directive, 0 added by the Phase-2 region (single-exe invariant holds). Full-file md5 after the plan: `0dd3a8de4a04e2f274238dcc8edd2313` (609 lines).

## Static gate finalized — checks 12-20 MUST-PASS + BOTH negative tests

| Check | Status (final) | Delivered / finalized by |
|-------|----------------|--------------------------|
| 12 InstallKeybdHook | PASS (now MUST-PASS) | 02-02 source / 02-03 finalize |
| 13 $-forced hotkey, no ~ | PASS (now MUST-PASS) | 02-02 / 02-03 finalize |
| 14 both NumLock families | PASS (now MUST-PASS) | 02-02 / 02-03 finalize |
| 15 no * wildcard; single-modifier | PASS (now MUST-PASS) | 02-02 / 02-03 finalize |
| 16 $Pause + $CtrlBreak + .Abort:=true | PASS (now MUST-PASS) | 02-02 / 02-03 finalize |
| 17 no blocking token in 3 hook handlers | PASS (now MUST-PASS) | 02-02 / 02-03 finalize — NOT regressed (off-hook Sleep is in WorkerTick) |
| 18 Watchdog + Heartbeat + Force re-arm + HooksLost | PASS (now MUST-PASS) | **02-03 Task 1** |
| 19 single-flight + no #MaxThreadsPerHotkey>1 + no #HotIf | PASS (now MUST-PASS) | **02-03 Task 1** |
| 20 TRIG-04 up-edge guard (paired ' up' -> TriggerUpHandler + State.Pressed set/clear) | PASS (now MUST-PASS) | 02-02 / 02-03 finalize — NOT regressed (Plan 02-02 code untouched) |

- **Final run:** `bash scripts/check-foundation.sh` → ALL 20 checks PASS, 0 RED lines, exit 0. `bash scripts/check-spike.sh` → exit 0 (Phase 0 not regressed).
- **Negative test 1 (generic Phase-2 token):** removing `InstallKeybdHook true, true` from `src/WinMouse.ahk` → gate exits 1 (`HARD_FAIL_OK`); file restored and re-verified (`RESTORED`). Proves the Phase-2 deferral is genuinely finalized, not cosmetic.
- **Negative test 2 (check-20 TRIG-04 up-edge guard):** removing `TriggerUpHandler` → gate exits 1 (`C20_HARD_FAIL_OK`); file restored and re-verified (`RESTORED2`). Proves check 20 is now mandatory — the T-02-12 regression (a later wave silently dropping the Plan 02-02 up-edge guard) cannot pass.

## ReleaseHeldModifiers_Stub contract for Phase 3

`ReleaseHeldModifiers_Stub()` is defined and statically present from Phase 2 onward, with an intentionally empty body. The CONTRACT (DEFINED here, IMPLEMENTED by Phase 3): `WorkerTick()`'s `finally` block ALWAYS calls `ReleaseHeldModifiers_Stub()` exactly once per run — on abort, normal end, or exception — BEFORE `State.Running := false`. Phase 3 (the injector that presses modifiers) replaces the body with the real "release every modifier the injector pressed" implementation. The exact name `ReleaseHeldModifiers_Stub` is a must_have key_link Phase 3 depends on; the `finally`-call ordering (release THEN gate-open) is the stable abort/cleanup contract. Acceptance `CONTRACT_OK` asserted both the `^ReleaseHeldModifiers_Stub()` definition and its call from inside `finally {`.

## Behavioral verification remains `human_needed`

Per the Phase 0/1 hard-gate precedent (static green is explicitly NOT the phase gate), all five Phase-2 behavioral SCs stay `human_needed` pending the filled `docs/PHASE2-TEST-PROTOCOL.md` RESULTS TEMPLATE:
- **SC-1** focus-steal + anti-clobber (binding fires while another app is focused; bare numpad passes through),
- **SC-2** NumLock on/off independence,
- **SC-3** TRIG-04 run-once (SC-3a hold past stub = exactly once; SC-3b release+re-press = 2nd run; SC-3c re-press while running = dropped — the up-edge guard half + the worker single-flight half together),
- **SC-4** panic latency (idle no-op / mid-stub / mid-wait / Ctrl-held / Ctrl+NumLock accepted edge),
- **SC-5** 30-min soak (hooks+panic still fire; HooksLost never falsely set; no perceptible watchdog re-arm hiccup — Assumption A3).

A green static gate proves only the SOURCE CONTRACT (the off-hook worker single-flight + abort-poll + finally-cleanup shape, the unconditional Force re-arm token, the HooksLost machine-observable member, the up-edge guard). It does NOT prove the hook actually fires/swallows, is NumLock-independent, that a held key fires exactly once until key-up on real hardware, panic latency, or that the watchdog re-arms a genuinely-dropped hook. An assumed/simulated on-target pass is rejected.

## Task Commits

1. **Task 1: Append WorkerTick stub + Watchdog/heartbeat re-arm + ReleaseHeldModifiers_Stub contract point** — `e2d904d` (feat)
2. **Task 2: Finalize check-foundation.sh — flip Phase-2 checks 12-20 EXPECTED-RED -> MUST-PASS** — `793ea31` (feat)

Plan metadata committed separately (`docs(02-03): complete ...`).

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 3 - Documentation] `#Include`-count acceptance grep unsatisfiable under the byte-freeze (carried forward from Wave-2)**

- **Found during:** Task 1 acceptance verification (the literal `grep -c '#Include' src/WinMouse.ahk` equals 1 criterion).
- **Issue:** Identical to 02-02-SUMMARY deviation #2. The BYTE-FROZEN Phase-1 region (lines 1-295) already contains 4 comment-only mentions of `#Include` plus the 1 real directive (`grep -c '#Include'` = 5, byte-identical to `HEAD`). This plan forbids modifying lines 1-295, so the literal grep == 1 is unsatisfiable BY DESIGN — it conflicts with the plan's own byte-freeze constraint.
- **Fix:** No code change (a code change would violate the byte-freeze). Applied the SAME minimal Rule-3 refinement Wave-2 documented (no architecture change): verified the criterion's INTENT — "no NEW #Include / single-exe invariant" — via `grep -cE '^[[:space:]]*#Include' == 1` (exactly one real directive) and `sed -n '296,$p' src/WinMouse.ahk | grep -c '#Include' == 0` (zero `#Include` added by the Phase-2 region). `build.bat` unchanged. The single-exe invariant fully holds; only the over-literal acceptance grep is refined, kept consistent with the Wave-2 precedent.
- **Files modified:** none.
- **Commit:** n/a (documentation refinement).

No other deviations — Patterns 3 & 4 were appended verbatim as the plan supplied; the check-foundation.sh finalize followed the plan's four-point edit list exactly. The `p2red`/`p2_red` strings remaining in the script are only descriptive COMMENTS documenting that the mechanism was removed (lines 29/53/237) — the acceptance criterion targets a `p2red "..."` *invocation*, which is fully gone (`P2RED_GONE`).

## Authentication Gates

None — static-gate / grep verification only; no AHK runtime, no Wine on the Linux dev box; no auth-gated tooling involved.

## Known Stubs

`WorkerTick()`'s `loop 20 { ... Sleep 50 }` body and the empty `ReleaseHeldModifiers_Stub()` are INTENTIONAL, CONTEXT.md-locked Phase-2 boundaries — NOT simplifications and NOT plan-goal-blocking:
- The worker STUB proves the dispatch + single-flight + abort + modifier-release CONTROL CONTRACT only; real step execution is **Phase 4** (replaces the loop body with real `SendInput` step dispatch). This is the locked Phase-2 deliverable per 02-CONTEXT.md, the plan objective, and the must_haves — documented as the intended cross-phase handoff.
- `ReleaseHeldModifiers_Stub()` is an intentionally empty CONTRACT hook point; **Phase 3** (injector) implements the real modifier release. There is nothing to release in Phase 2 (no injector exists yet). The CONTRACT (always called once per run from `finally`) is the deliverable and is statically verified.

Neither stub prevents the plan's goal (closing the TRIG-04 worker single-flight half + SAFE-01) — the single-flight gate, abort poll, finally cleanup, unconditional re-arm, and HooksLost signal are all real and statically enforced. The cross-phase resolution is explicitly stated in the plan and 02-CONTEXT.md.

## Threat Flags

None. All Phase-2 surface added by this plan is within the plan's `<threat_model>`:
- T-02-07 (OS-silent hook drop) — mitigated: Watchdog's unconditional `InstallKeybdHook true,true` first statement (check 18 GREEN, `UNCOND_OK`).
- T-02-08 (single-flight gate wedges closed) — mitigated: `State.Running := false` in `finally` (check 19 GREEN, `SF_OK`).
- T-02-09 (abort ignored mid-sequence) — mitigated: `WorkerTick` polls `State.Abort` between every stub step (`break` on abort).
- T-02-10 (worker/watchdog logging keystrokes) — mitigated: only `State.*` flags + `A_TickCount`/`A_TimeIdle` read; the HooksLost MsgBox is a fixed string; check 17 still GREEN (no persistence in the 3 hook handlers).
- T-02-11 (over-frequent re-arm input hiccup) — accepted: 3000 ms conservative tunable, surfaced to the operator soak (SC-5), not a code defect.
- T-02-12 (a later wave regressing the Plan 02-02 up-edge guard) — mitigated: check 20 is now MUST-PASS; Task 1 acceptance asserted check 20 stays GREEN + State.Pressed set/clear + TriggerUpHandler untouched; the Task-2 negative test 2 deletes `TriggerUpHandler` and proves the full gate hard-fails exit 1 (`C20_HARD_FAIL_OK`).

## Self-Check: PASSED

- FOUND: src/WinMouse.ahk (609 lines; Phase-2 worker region appended after RegisterPanic())
- FOUND: scripts/check-foundation.sh (Phase-2 12-20 finalized to fail()/MUST-PASS)
- FOUND: .planning/phases/02-hook-engine/02-03-SUMMARY.md
- FOUND: commit e2d904d (Task 1)
- FOUND: commit 793ea31 (Task 2)
- Phase-1 md5 lines 1-295 == 9268f2bf9db99dc28534cb4b6dc83a7d (byte-unchanged vs 02-02-SUMMARY, pre+post both tasks)
- check-spike.sh exit 0; check-foundation.sh exit 0 with ALL 20 checks PASS, 0 RED lines
- Negative tests: missing `InstallKeybdHook true, true` -> exit 1 (restored); missing `TriggerUpHandler` -> exit 1 (restored)
- 1 real #Include directive; 0 added by the Phase-2 region; build.bat unchanged

---
*Phase: 02-hook-engine*
*Completed: 2026-05-19*
