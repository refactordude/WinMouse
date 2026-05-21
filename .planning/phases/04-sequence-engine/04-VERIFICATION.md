---
status: human_needed
phase: 04
score: 14/14
created: 2026-05-21
verifier: gsd-verifier
re_verification:
  is_re_verification: false
human_verification:
  - test: "SC-8a — Ordered exactly-once 4-step composite (ACT-01 + ACT-03 + ACT-05; SC-1 / SC-4)"
    expected: "Triggering SC-8a-bind once executes click → type → wait → double-click in order exactly once; literal string `WinMouse Phase 4 SC-8a` appears typed; double-click registers on target; no modifier key left stuck (typed `x` arrives as plain `x`, not Ctrl+X); re-triggering SC-8a-bind cleanly completes again (single-flight gate cleared)."
    why_human: "Requires running WinMouse.exe on Win10 1607 LTSB target with real keyboard + screen — Linux dev box has no AHK toolchain, no Wine, no on-target focused-app to receive synthetic input. Static gate cannot observe ordering, on-screen click landing, typed text reception, or modifier-key-stuck-ness."
    protocol_ref: "docs/PHASE2-TEST-PROTOCOL.md SC-8a (line 597)"
  - test: "SC-8b — Panic during a long wait (ACT-05; SC-2 / SC-3 wait-abort latency ≤ 50 ms)"
    expected: "Triggering SC-8b-bind (single step: wait 5000 ms) and pressing panic mid-wait aborts within ≤ 50 ms subjective latency (no 5-second hang); subsequent trigger of SC-8a-bind works (single-flight cleared); no stuck modifier."
    why_human: "Latency budget is a subjective real-time measurement against the panic key on the locked-down LTSB hardware. Static grep can confirm A_TickCount + chunked Sleep + State.Abort poll shape but cannot measure abort latency or panic-key responsiveness during a wait."
    protocol_ref: "docs/PHASE2-TEST-PROTOCOL.md SC-8b (line 622)"
  - test: "SC-8c — Panic during a tight click loop (ACT-01; SC-3 between-steps latency ≤ 25 ms)"
    expected: "Triggering SC-8c-bind (20 sequential single-clicks at distinct coordinates) and pressing panic mid-loop stops the sequence between steps within ≤ 25 ms subjective latency; partial click trail visible on screen but loop did not run to completion; subsequent trigger works (single-flight cleared); no stuck modifier."
    why_human: "Between-steps abort latency on injected mouse clicks must be observed against the panic key on the LTSB target. Static gate confirms D-12 pre-step `if (State.Abort) { break }` adjacency to `DispatchStep(` but cannot measure inter-step latency or observe the partial click trail."
    protocol_ref: "docs/PHASE2-TEST-PROTOCOL.md SC-8c (line 644)"
  - test: "SC-8d — Malformed step rejected at startup (D-16; V5 ASVS L1 input validation)"
    expected: "Starting WinMouse.exe with a config containing SC-8d-bind whose `steps[]` has malformed entries (e.g. `count: 3`, `button: \"x1\"`, `ms: -1`, missing `type`, etc.) surfaces the existing Phase-2.1 aggregated MsgBox naming binding + step index + reason; SC-8d-bind is NOT armed (pressing its trigger does nothing); valid SC-8a-bind in the SAME config IS armed and fires normally."
    expected_2: "Behavioral confirmation that ValidateStep load-time rejection flows into the existing line-631 catch → bad .= → aggregated MsgBox surface (no new error surface)."
    why_human: "MsgBox content, modal behavior, and selective binding non-arm vs valid-binding-arm must be observed at WinMouse.exe startup on the LTSB target with a hand-edited config. Static gate confirms ValidateStep is defined + called inside RegisterTriggers BEFORE first Hotkey() but cannot observe the resulting UX."
    protocol_ref: "docs/PHASE2-TEST-PROTOCOL.md SC-8d (line 668)"
---

# Phase 4: Sequence Engine — Verification Report

**Phase Goal:** Wire the hook (Phase 2) and injector (Phase 3) into a working trigger-to-completion path that runs an ordered typed step list and can be preempted by the panic key mid-sequence — proving the cooperative-abort design before the execution path is locked in.

**Verified:** 2026-05-21
**Status:** `human_needed`
**Re-verification:** No — initial verification.

---

## Conclusion (TL;DR)

All 14 static must-haves (M1-M14) VERIFIED against the actual codebase. All four ROADMAP Success Criteria (SC-1..SC-4) require operator UAT on the locked-down Win10 1607 LTSB target — they cannot be verified programmatically on the Linux dev box because there is no AHK toolchain, no Wine, no focused-app, and no panic-key latency observability available here. This precisely matches the established Phase 0/1/2/2.1/3 precedent: **static green is necessary but not sufficient**; behavioral truth stays `human_needed` until the operator returns the filled SC-8 a-d results template in `docs/PHASE2-TEST-PROTOCOL.md`.

Static contract: **37/37 PASS, 0 RED, 0 FAIL** (both `check-foundation.sh` and `check-spike.sh` exit 0).

---

## Automated Verification (Linux dev box)

| Gate | Command | Exit | Result |
|------|---------|------|--------|
| Static contract gate | `bash scripts/check-foundation.sh` | 0 | 37 PASS / 0 RED / 0 FAIL |
| Spike contract gate | `bash scripts/check-spike.sh` | 0 | 10 PASS / 0 RED / 0 FAIL |
| Phase-1 region byte-freeze | `sed -n '1,295p' src/WinMouse.ahk \| md5sum` | n/a | `9268f2bf9db99dc28534cb4b6dc83a7d` (frozen) |
| #Include count | `grep -cE '^[[:space:]]*#Include[[:space:]]' src/WinMouse.ahk` | n/a | 1 (cJson only; no new include) |
| Forbidden bare-Sleep | `grep -nE "Sleep[[:space:]]+step\[" src/WinMouse.ahk` | n/a | 0 matches (Pitfall 2 absent) |

Static-gate Phase-4 line items (checks 31-37):

```
PASS 31. DispatchStep(step) defined + switches on step["type"] (D-01)
PASS 32. D-08 two-call click invariant: InjectMouseMove(step[...]) AND InjectMouseButton(...,step[...])
PASS 33. D-11 type-step = InjectText(step["text"])
PASS 34. D-05 chunked-wait signature: A_TickCount + Sleep(...) + if (State.Abort); no bare Sleep step["ms"]
PASS 35. D-12 pre-step abort gate: if (State.Abort) immediately precedes DispatchStep(
PASS 36. D-16 ValidateStep defined + called inside RegisterTriggers BEFORE the first Hotkey()
PASS 37. D-13 WorkerTick envelope byte-stable AND Phase-4 loop body present
```

`p4_red` mechanism removed (Plan 04-03 finalize); `grep -cE 'p4red[[:space:]]*"' scripts/check-foundation.sh` returns 0 live-token call sites.

---

## Must-Have Coverage (M1-M14)

Plan 04-01 + 04-02 + 04-03 frontmatter aggregate 14 distinct must-have truths spanning gate substrate, source delivery, and finalize. Each is anchored to executable source or gate state:

| # | Must-Have (D-ref) | Source Anchor | Status |
|---|-------------------|---------------|--------|
| M1 | DispatchStep(step) defined + switch step["type"] (D-01 / D-02) | src/WinMouse.ahk line 965-971 — `DispatchStep(step) { switch step["type"] { case "click": DispatchClick(step) case "type": InjectText(step["text"]) case "wait": DispatchWait(step["ms"]) } }` | VERIFIED |
| M2 | D-08 two-call click invariant (InjectMouseMove + InjectMouseButton) | src/WinMouse.ahk line 981-983 — DispatchClick body emits both calls in order; abort poll lives between steps, not inside | VERIFIED |
| M3 | D-11 type-step = InjectText(step["text"]) (single atomic SendInput batch) | src/WinMouse.ahk line 968 — `case "type": InjectText(step["text"])` invokes Phase-3 chokepoint | VERIFIED |
| M4 | D-05 chunked interruptible wait (A_TickCount + Sleep( + State.Abort poll) | src/WinMouse.ahk line 986-1005 — DispatchWait loop with `target := A_TickCount + ms` / `if (State.Abort) break` / `Sleep(remaining < 10 ? remaining : 10)`; bare `Sleep step[` ABSENT | VERIFIED |
| M5 | D-12 pre-step abort gate immediately precedes DispatchStep( | src/WinMouse.ahk line 842-843 — `if (State.Abort) { break }` on line immediately preceding `DispatchStep(step)`; check 35 awk-walk confirms adjacency | VERIFIED |
| M6 | D-13 WorkerTick try/finally envelope byte-stable | src/WinMouse.ahk WorkerTick body (lines 810-853) — `try {` + `} finally {` + `State.Running := true/false` + `State.Abort := false` + `ReleaseHeldModifiers_Stub()` all present; check 37 PASS | VERIFIED |
| M7 | D-16 ValidateStep defined + called inside RegisterTriggers BEFORE first Hotkey() | src/WinMouse.ahk line 565 (`ValidateStep(step, nm, idx) {`) + line 686 (call inside RegisterTriggers per-binding try) + line 700 (first Hotkey() — call precedes registration by 14 lines); ValueError flows into existing line-631 catch | VERIFIED |
| M8 | ValidateClickFields uses `is Integer` operator (Pitfall 4) for x/y/count | src/WinMouse.ahk line 604-613 — `step["count"] is Integer` + `step["x"] is Integer` + `step["y"] is Integer`; D-09 strict count ∈ {1,2}; D-10 button ∈ {left,right,middle} | VERIFIED |
| M9 | Phase-1 byte-freeze md5 9268f2bf9db99dc28534cb4b6dc83a7d preserved | `sed -n '1,295p' src/WinMouse.ahk \| md5sum` → `9268f2bf9db99dc28534cb4b6dc83a7d` exactly | VERIFIED |
| M10 | Phase-3 region byte-stable (Inject* primitives unchanged) | InjectMouseMove (line 1129), InjectMouseButton (line 1170), InjectText (line 1114), InjectKey (1087), InjectChord (1098), ReleaseHeldModifiers (1188) all present with original signatures; Phase 4 CALLS these but does NOT modify them | VERIFIED |
| M11 | No new #Include; build.bat untouched; lib/cJson.ahk untouched | `grep -cE '^[[:space:]]*#Include[[:space:]]'` returns 1; `git log` confirms build.bat + lib/cJson.ahk absent from Phase-4 commit diffs | VERIFIED |
| M12 | Static gate finalized: p4_red mechanism removed (Plan 04-03 discipline mirrors 02-03/02.1-03/03-03) | `grep -cE 'p4red[[:space:]]*"' scripts/check-foundation.sh` returns 0; counter declaration + helper + footer block + leading banner all REPLACED with finalize-voice text | VERIFIED |
| M13 | Exit-0 gate predicate byte-identical `[ fails -eq 0 ] && [ expected_red -eq 0 ]` | Grep confirms predicate unchanged across Plan 04-01/02/03 lifecycle | VERIFIED |
| M14 | SC-8 a-d operator protocol extended IN PLACE in docs/PHASE2-TEST-PROTOCOL.md (D-20; no new protocol file) | docs/PHASE2-TEST-PROTOCOL.md line 539 (`## SC-8`), 597 (SC-8a), 622 (SC-8b), 644 (SC-8c), 668 (SC-8d); SC-1..SC-7 prose byte-stable; RESULTS TEMPLATE rows appended after Phase-3 Overall block | VERIFIED |

**Score: 14/14 VERIFIED.** No static must-have FAILED. No anti-patterns detected (no `Sleep step[`, no naked `Send` in type-branch, no new include, no Phase-1/Phase-3 region edit, no MsgBox/FileIO inside hook-handler bodies).

---

## Requirement Traceability (ACT-01, ACT-03, ACT-05)

All three requirement IDs declared in PLAN frontmatter map to REQUIREMENTS.md and have static source coverage. Behavioral satisfaction requires operator UAT (see Human Verification).

| Req | REQUIREMENTS.md | Phase Map | Static Coverage | Behavioral Coverage |
|-----|-----------------|-----------|-----------------|---------------------|
| ACT-01 | Line 47: "Step type — mouse click (left / right / double) at a specified screen coordinate" | Line 117: Phase 4, Complete | DispatchClick (src/WinMouse.ahk:973-984) emits the D-08 two-call invariant `InjectMouseMove(step["x"], step["y"])` + `InjectMouseButton(MouseBtnName(step["button"]), step["count"] == 2 ? "Double" : "Click")`; ValidateClickFields enforces button ∈ {left,right,middle} + count ∈ {1,2} + integer x/y | SC-8a (single click) + SC-8c (tight click loop with abort) — operator UAT |
| ACT-03 | Line 49: "Step type — type a text string" | Line 119: Phase 4, Complete | DispatchStep case "type" calls `InjectText(step["text"])` (src/WinMouse.ahk:968); ValidateStep enforces step["text"] is String | SC-8a (typed literal `WinMouse Phase 4 SC-8a`) — operator UAT |
| ACT-05 | Line 51: "Step type — wait/delay for a configurable number of milliseconds, with the panic key remaining responsive during the wait" | Line 121: Phase 4, Complete | DispatchWait (src/WinMouse.ahk:986-1005) emits the D-05 A_TickCount deadline + 10 ms chunked Sleep loop + 100 Hz State.Abort poll (D-06); bare `Sleep step[ms]` whole-duration form (Pitfall 2) statically forbidden by check 34 negative anchor | SC-8b (5000 ms wait + panic mid-wait, ≤ 50 ms abort latency) — operator UAT |

No ORPHANED requirement IDs. REQUIREMENTS.md does not map any additional Phase-4 IDs not declared in plan frontmatter.

---

## Locked Invariants

| Invariant | Status | Evidence |
|-----------|--------|----------|
| Phase-1 region (lines 1-295) byte-frozen | Frozen | md5sum `9268f2bf9db99dc28534cb4b6dc83a7d` (check 25 enforces, untouched) |
| Phase-3 region byte-stable (Inject* API surface) | Stable | All 6 Inject*/ReleaseHeldModifiers definitions present with original signatures; checks 26-30 PASS |
| WorkerTick try/finally envelope (D-13) | Byte-stable | check 37 7-anchor token list + DispatchStep( inside body PASS; only the loop body was replaced (lines 833-844), envelope (try, finally, State.Running, State.Abort, ReleaseHeldModifiers_Stub) preserved |
| Hook handler bodies (TriggerHandler / TriggerUpHandler / PanicHandler) token-clean | Clean | check 17 + 25 + 30 PASS; dispatcher lives OFF-HOOK (Sleep + JSON tokens legitimate only in worker/dispatcher) |
| No new #Include | Holds | 1 include only (cJson); D-20 lock honored |
| build.bat byte-unchanged | Holds | not in Phase-4 commit diffs |
| lib/cJson.ahk byte-unchanged | Holds | not in Phase-4 commit diffs |
| SC-1..SC-7 prose in PHASE2-TEST-PROTOCOL.md byte-stable | Holds | D-20 honored; only additions: title-line extension, SC-8 section, RESULTS TEMPLATE SC-8 rows, Reminder paragraph |
| p4_red wave-deferral mechanism removed | Removed | No live `p4red(` call sites; counter + helper + footer block + leading banner replaced with finalize-voice (mirrors Plan 02-03 / 02.1-03 / 03-03 precedent) |
| Off-tree negative fixtures proved checks 31-37 load-bearing | Proven | F1-F5 transcripts in 04-03-SUMMARY.md: each fixture mutates one Phase-4 invariant, gate hard-FAILs the SPECIFIC target check, other 36 checks PASS; canonical src md5 byte-stable PRE/POST |

---

## Anti-Pattern Scan (Phase-4 source surface)

| Pattern | Result | Notes |
|---------|--------|-------|
| Bare `Sleep step[` (Pitfall 2 whole-duration block) | 0 matches | DispatchWait uses chunked-Sleep loop instead |
| Naked `Send` in dispatcher type branch (D-11 contract violation) | 0 matches | Only `InjectText(step["text"])` |
| Direct `Click x, y` in dispatcher (D-08 two-call bypass) | 0 matches | DispatchClick uses two-call Inject* |
| TODO / FIXME / HACK / placeholder strings in Phase-4 region | 0 matches | Source comments are decision-ref-style (D-01..D-17), not stub markers |
| `console.log` / debug print scaffolding | 0 matches | n/a (AHK does not have console.log; no MsgBox in dispatcher) |
| Stubbed `return null` / `return {}` in dispatcher | 0 matches | DispatchStep / DispatchClick / DispatchWait / ValidateStep all have substantive bodies |
| MsgBox / FileRead / FileOpen / KeyWait inside hook handler bodies | 0 matches | check 17 + 25 + 30 enforce; dispatcher lives OFF-HOOK |
| Forward-compat drift: unknown step type accepted | Rejected | ValidateStep default-case throws ValueError naming unknown type (D-02; Phase 5 `image` is currently rejected by design, will be added by Plan 05) |

No blockers, warnings, or notable info-level findings.

---

## Behavioral Spot-Checks (Step 7b)

**SKIPPED — no runnable entry points available on the Linux dev box.** The project's `src/WinMouse.ahk` is a Windows-only AutoHotkey v2 script; the dev box has no AHK toolchain and no Wine. The only programmatically runnable surfaces (the two static `check-*.sh` gates) are already covered under Automated Verification above. All behavioral truth (sequence ordering, panic latency, typed-text reception, MsgBox UX) requires WinMouse.exe running on the locked-down Win10 1607 LTSB target and is routed to the Human Verification section.

---

## Human Verification Required (ROADMAP SC-1..SC-4 → SC-8 a-d)

Behavioral truth for Phase 4 is the operator UAT protocol in `docs/PHASE2-TEST-PROTOCOL.md` (SC-8 a-d). Static green is NOT the phase gate (Phase 0/1/2/2.1/3 precedent; Pitfall 5: static green is necessary but not sufficient).

### 1. SC-8a — Ordered exactly-once 4-step composite (ACT-01 + ACT-03 + ACT-05; ROADMAP SC-1 + SC-4)

**Test:** Pre-fixture: create SC-8a-bind (trigger Ctrl+Alt+A) with steps = [click@coord (single left), type "WinMouse Phase 4 SC-8a", wait 200 ms, click@coord (double left)] in `winmouse.config.json`. Open a focused text editor. Press Ctrl+Alt+A ONCE.

**Expected:**
- Single left click lands on the captured editor coordinate.
- Literal string `WinMouse Phase 4 SC-8a` appears typed at the caret (no missing chars, no extra Ctrl/Alt artifacts).
- 200 ms wait elapses.
- Double-click registers on the second captured coordinate.
- No modifier key left stuck (subsequent typing of physical `x` arrives as plain `x`, not Ctrl+X / Alt+X).
- Re-triggering SC-8a-bind cleanly completes the full sequence again (single-flight gate cleared).

**Why human:** Static gate cannot observe ordering, on-screen click coordinates landing on the right target, typed-text reception in a focused app, or modifier-stuck-ness — these require a Windows GUI session running WinMouse.exe.

**Protocol reference:** `docs/PHASE2-TEST-PROTOCOL.md` SC-8a (line 597).

---

### 2. SC-8b — Panic during a long wait (ACT-05; ROADMAP SC-2 + SC-3)

**Test:** Pre-fixture: create SC-8b-bind (trigger Ctrl+Alt+B) with steps = [wait 5000 ms]. Press Ctrl+Alt+B; while the 5-second wait is in progress, press the panic key.

**Expected:**
- Sequence aborts within ≤ 50 ms subjective latency from panic press (no 5-second hang).
- Subsequent trigger of SC-8a-bind works (proves single-flight gate cleared).
- No stuck modifier.

**Why human:** Latency budget is a subjective real-time measurement against panic-key responsiveness on the LTSB hardware. Static grep confirms `A_TickCount` + chunked `Sleep(` + `State.Abort` poll shape but cannot measure abort latency or panic-key responsiveness while the wait is in flight.

**Protocol reference:** `docs/PHASE2-TEST-PROTOCOL.md` SC-8b (line 622).

---

### 3. SC-8c — Panic during a tight click loop (ACT-01; ROADMAP SC-3 + SC-4)

**Test:** Pre-fixture: create SC-8c-bind (trigger Ctrl+Alt+C) with steps = 20 sequential single-clicks at 20 distinct, distinguishable on-screen coordinates. Press Ctrl+Alt+C; while clicks are landing, press the panic key.

**Expected:**
- Loop stops between steps within ≤ 25 ms subjective latency.
- Partial click trail visible on screen (e.g. 5-10 clicks landed, remainder did not).
- Subsequent trigger works (single-flight cleared).
- No stuck modifier.

**Why human:** Between-steps abort latency on injected mouse clicks must be observed against the panic key on the LTSB target. Static gate confirms the D-12 pre-step `if (State.Abort) { break }` adjacency to `DispatchStep(` (check 35 awk-walk) but cannot measure inter-step latency or count partial clicks on screen.

**Protocol reference:** `docs/PHASE2-TEST-PROTOCOL.md` SC-8c (line 644).

---

### 4. SC-8d — Malformed step rejected at startup (D-16; V5 ASVS L1 input validation)

**Test:** Pre-fixture: create a config with SC-8d-bind containing malformed step(s) (e.g. `"count": 3`, `"button": "x1"`, `"ms": -1`, missing `"type"` key, etc.) and SC-8a-bind alongside it as a valid binding. Launch WinMouse.exe.

**Expected:**
- The existing Phase-2.1 aggregated MsgBox appears at startup, naming the SC-8d binding + step index + reason (e.g. `binding 'SC-8d-bind': step 2 (click) count must be 1 or 2`).
- After dismissing the MsgBox: pressing SC-8d-bind's trigger does NOTHING (not armed).
- Pressing SC-8a-bind's trigger fires normally (valid bindings still arm in the same config).

**Why human:** MsgBox text content, modal behavior, and selective binding non-arm vs valid-binding-arm must be observed at WinMouse.exe startup on the LTSB target with a hand-edited config. Static gate confirms `ValidateStep(` is defined + called inside `RegisterTriggers` BEFORE the first `Hotkey ` line (check 36) but cannot observe the resulting startup UX.

**Protocol reference:** `docs/PHASE2-TEST-PROTOCOL.md` SC-8d (line 668).

---

## Mapping: ROADMAP SC-1..SC-4 → SC-8 a-d Operator UAT

| ROADMAP SC | Demand | Operator Test | Status |
|------------|--------|---------------|--------|
| SC-1 (ordered exactly-once) | Triggered binding runs ordered step list top-to-bottom exactly once, executing click + type + wait | SC-8a | Static: VERIFIED (DispatchStep + for-loop + single-flight gate); Behavioral: human_needed |
| SC-2 (interruptible wait, panic responsive) | Wait step is interruptible, never a blocking sleep | SC-8b | Static: VERIFIED (D-05 chunked-Sleep loop with 100 Hz State.Abort poll); Behavioral: human_needed |
| SC-3 (abort latency, between steps + inside waits) | Abort checked before every step and inside every wait; panic stops worst case within acceptable latency | SC-8b + SC-8c | Static: VERIFIED (D-12 pre-step gate + D-05 wait poll); Behavioral: human_needed |
| SC-4 (no stuck modifiers, single-flight clears) | After aborted sequence: no stuck modifiers, single-flight gate clears, next trigger works | SC-8a + SC-8b + SC-8c (each re-verifies "next trigger works") | Static: VERIFIED (D-13 envelope byte-stable; finally runs ReleaseHeldModifiers_Stub + State.Running := false); Behavioral: human_needed |

---

## Conclusion

**Static contract: COMPLETE.** All 14 must-haves VERIFIED. All three requirement IDs (ACT-01, ACT-03, ACT-05) statically covered by DispatchClick / InjectText / DispatchWait. All locked invariants (Phase-1 md5 freeze, Phase-3 byte-stability, WorkerTick envelope, no-new-include, build.bat / cJson untouched, no new protocol file) preserved. Off-tree negative fixtures (F1-F5) proved the static gate is load-bearing in the failure direction.

**Behavioral contract: PENDING.** ROADMAP SC-1..SC-4 require the operator-administered SC-8 a-d UAT protocol on the locked-down Win10 1607 LTSB target. This is the established Phase 0/1/2/2.1/3 precedent — static green is necessary but not sufficient.

**Status: `human_needed`.** No gaps blocking phase progression to Plan-05 development from a static-contract perspective; the autonomous workflow can proceed to plan Phase 5 (Image Click) while SC-8 a-d remains queued for operator UAT (non-blocking per Phase 0/1/2/2.1/3 precedent).

---

*Verified: 2026-05-21*
*Verifier: Claude (gsd-verifier)*
