---
phase: 04
plan: 02
subsystem: sequence-engine
tags: [source, dispatcher, validation, worker-tick, ahk-v2, surgical-edits]
requirements: [ACT-01, ACT-03, ACT-05]
dependency_graph:
  requires:
    - "04-01: Phase-4 wave-0 substrate (7 forward-looking static checks 31-37 + p4_red counter + SC-8 a-d operator protocol)"
    - "03-02: Phase-3 Inject* primitives (InjectMouseMove, InjectMouseButton, InjectText, ReleaseHeldModifiers) — RESEARCH NOTE C stable API surface"
    - "03-03: Phase-3 finalize (Phase-3 region byte-stability + 30/30 PASS gate baseline)"
    - "02.1-02: HkPrefix + ClassifyAndValidate + TriggerIndex (consumed unchanged by Task 1 step-shape extension)"
    - "02-02 + 02-03: WorkerTick try/finally envelope (lines 727-733 + 745-752 BYTE-STABLE per D-13)"
  provides:
    - "DispatchStep(step) dispatcher in src/WinMouse.ahk (D-01/D-02 discriminated-union worker)"
    - "DispatchClick(step) — D-08 two-call invariant (InjectMouseMove + InjectMouseButton)"
    - "DispatchWait(ms) — D-05 chunked Sleep loop with 100 Hz State.Abort poll (D-06)"
    - "MouseBtnName(s) — D-10/Pitfall 6 lowercase-on-disk → title-case-for-API mapping"
    - "ValidateStep(step, nm, idx) + ValidateClickFields(step, nm, idx) — D-16 step-shape load-time rejection"
    - "WorkerTick for-step dispatcher loop body (D-12 pre-step abort gate + DispatchStep call)"
  affects:
    - "Phase-5 (image-click): adds 'image' step type; ValidateStep default-case already rejects 'image' until then (D-02 forward-compat)"
    - "Plan 04-03: finalizes the p4_red mechanism (flip p4red() → fail(); remove counter/footer/helper) and runs off-tree negative-test fixtures"
tech_stack:
  added: []
  patterns:
    - "Discriminated-union dispatch (D-01): switch step['type'] with one case per step kind"
    - "Two-call mouse click (D-08): InjectMouseMove THEN InjectMouseButton; abort-poll BETWEEN steps, never INSIDE a step (Pitfall 1)"
    - "Chunked interruptible Sleep (D-05): A_TickCount deadline + Sleep(remaining < 10 ? remaining : 10) loop with State.Abort poll at 100 Hz (D-06)"
    - "Brace single-line `if (State.Abort) { break }` form: keeps the State.Abort anchor on the source line IMMEDIATELY preceding DispatchStep( per check 35's awk walk-back (one non-blank-non-comment line)"
    - "Load-time step-shape validation (D-16): ValueError folded into the EXISTING Phase-2.1 per-binding catch → bad .= → existing aggregated MsgBox (no new error surface)"
    - "Defensive worker-time guard (D-17): missing-binding/non-Map/non-Array steps no-op through the try/finally; load-validation makes a real bad-shape step structurally impossible (defence in depth)"
key_files:
  created: []
  modified:
    - "src/WinMouse.ahk: ValidateStep + ValidateClickFields helpers (adjacent to ClassifyAndValidate); step-shape validation loop inside RegisterTriggers per-binding try; Phase-4 dispatcher cluster (DispatchStep + DispatchClick + DispatchWait + MouseBtnName) between SetTimer Watchdog and Phase-3 banner; WorkerTick stub body (loop 20 + Sleep 50) replaced with for-step dispatcher (TriggerIndex lookup + defensive guard + D-12 pre-step abort gate + DispatchStep call)"
decisions:
  - "Rule-1 deviation: the plan template's multi-line `if (State.Abort)` / `break` shape would fail check 35 — the awk walks back ONE non-blank-non-comment line from DispatchStep() and matches State.Abort; with multi-line the immediately-preceding line is `break` (no match). Fixed to brace single-line `if (State.Abort) { break }` — semantically identical, AHK v2 idiomatic, keeps the State.Abort anchor immediately adjacent to DispatchStep("
  - "Dispatcher cluster placed BETWEEN SetTimer Watchdog (line 820 pre-edit) and the Phase-3 banner (line 822 pre-edit) per plan recommendation — 'consumer above the leaf chokepoint' ordering. Phase-3 region byte content unchanged; only its starting line number shifted by the cluster size"
  - "ValidateStep + ValidateClickFields placed IMMEDIATELY AFTER ClassifyAndValidate (after the closing brace of line 543) and BEFORE the RegisterTriggers function header — adjacent-helper style precedent from Phase 2.1"
  - "Pitfall 4 honored throughout: `is Integer` operator class check (NOT IsInteger function) — `step['x'] is Integer` is true only when on-disk JSON is a true number, never a hand-edited '100' string"
metrics:
  duration_minutes: 5
  tasks_completed: 2
  files_modified: 1
  completed_date: "2026-05-21"
---

# Phase 04 Plan 02: Sequence Engine — Source Delivery Summary

## One-liner

Phase-4 dispatcher cluster (DispatchStep / DispatchClick / DispatchWait / MouseBtnName) + ValidateStep load-time validator + WorkerTick for-step dispatcher loop land in `src/WinMouse.ahk` — all 7 Phase-4 static checks 31-37 flip RED → GREEN; 37/37 PASS; Phase-1 md5 byte-frozen; Phase-3 region byte-stable.

## What Shipped

### Task 1 — D-16 step-shape load-time validator (commit `8bea08a`)

Two new functions placed adjacent to ClassifyAndValidate (between line 543's closing brace and the RegisterTriggers function header):

- **`ValidateStep(step, nm, idx)`** — D-16 step-shape rejection. Probes:
  - `step is Map` (rejects bare strings / numbers)
  - `step.Has("type")` (rejects steps missing the type key)
  - `step["type"] is String` (rejects non-string types)
  - `switch t` with cases for `click` / `type` / `wait` and a `default` that rejects unknown types with a diagnostic naming the unknown type (D-02 forward-compat; Phase-5's `image` will land here)
- **`ValidateClickFields(step, nm, idx)`** — D-08 + D-09 + D-10 click-step field probes:
  - `button` ∈ {left, right, middle} (D-10 lowercase on disk)
  - `count` ∈ {1, 2} (D-09 strict; no implicit default)
  - `x` / `y` must be `is Integer` (Pitfall 4 — the `is` operator catches what `IsInteger()` function would miss on a hand-edited `"100"` string)

The step-shape validation loop is inserted INSIDE the EXISTING RegisterTriggers per-binding try block, AFTER `v := ClassifyAndValidate(b, nm)` and BEFORE `pfx := HkPrefix(v.mods)`:

```ahk
if (b.Has("steps")) {
    if !(b["steps"] is Array)
        throw ValueError("binding '" nm "': 'steps' must be a JSON array")
    idx := 0
    for s in b["steps"] {
        idx += 1
        ValidateStep(s, nm, idx)
    }
}
```

ValueError folds into the EXISTING line-631 catch → `bad .=` aggregation → EXISTING line-635 aggregated MsgBox — no new error surface. Zero-step bindings remain valid (legacy Phase-2.1 backward compatibility — they trigger but execute zero steps). Malformed bindings are NEVER `Hotkey()`-registered (Phase-2.1 universal anti-clobber invariant).

### Task 2 — Phase-4 dispatcher cluster + WorkerTick body replacement (commit `ffcf804`)

**CHANGE A — Dispatcher cluster** inserted between `SetTimer Watchdog, 3000` (was line 820) and the Phase-3 banner (was line 822):

- **`DispatchStep(step)`** — D-01 discriminated-union worker:
  ```ahk
  DispatchStep(step) {
      switch step["type"] {
          case "click":  DispatchClick(step)
          case "type":   InjectText(step["text"])      ; D-11 one-call
          case "wait":   DispatchWait(step["ms"])
      }
  }
  ```
- **`DispatchClick(step)`** — D-08 two-call invariant:
  ```ahk
  InjectMouseMove(step["x"], step["y"])
  InjectMouseButton(MouseBtnName(step["button"])
      , step["count"] == 2 ? "Double" : "Click")
  ```
  Abort-poll boundary lives BETWEEN steps in WorkerTick (D-12), NEVER inside the click (Pitfall 1 — a panic between InjectMouseMove and InjectMouseButton leaves the cursor at the target without a click, harmless).
- **`DispatchWait(ms)`** — D-05 interruptible wait, chunked Sleep loop with 100 Hz State.Abort poll (D-06):
  ```ahk
  target := A_TickCount + ms
  loop {
      if (State.Abort)
          break
      remaining := target - A_TickCount
      if (remaining <= 0)
          break
      Sleep(remaining < 10 ? remaining : 10)
  }
  ```
  The bare `Sleep step["ms"]` form (Pitfall 2 whole-duration block) is FORBIDDEN — verified absent.
- **`MouseBtnName(s)`** — D-10 / Pitfall 6 fat-arrow lowercase-on-disk → title-case-for-API mapping (`right` → `Right`, `middle` → `Middle`, else `Left`).

**CHANGE B — WorkerTick body replacement**. The Phase-2 stub body (`loop 20 { if (State.Abort) break; Sleep 50 }`) inside the `try` block was replaced with the for-step dispatcher:

```ahk
try {
    binding := TriggerIndex.Has(job) ? TriggerIndex[job] : 0
    if !(binding is Map && binding.Has("steps")
            && binding["steps"] is Array)
        return                              ; D-17 defensive guard
    for step in binding["steps"] {
        if (State.Abort) { break }          ; D-12 pre-step abort gate
        DispatchStep(step)                  ; Phase-4 dispatcher
    }
} finally {
    ; UNCHANGED -- D-13 envelope byte-stable
    ReleaseHeldModifiers_Stub()
    State.Running := false
}
```

The surrounding try/finally envelope (lines 727-733 + 745-752 pre-edit) is BYTE-STABLE per D-13 — `ReleaseHeldModifiers_Stub()` + `State.Running := false` in finally are UNTOUCHED (SC-4 no-stuck-modifiers inherited from Phase 3).

## Gate State

```
$ bash scripts/check-spike.sh; echo $?
0

$ bash scripts/check-foundation.sh; echo $?
[...]
RESULT: ALL static checks 1-30 PASS (Phase-4 31-37 may be EXPECTED-RED via p4_red until Plan 04-02 lands);
[exit] 0
```

| Phase | Checks | Status |
|-------|--------|--------|
| Phase 1 + 2 + 2.1 + 3 (checks 1-30) | 30 | ALL PASS (byte-identical) |
| Phase 4 (checks 31-37) | 7 | ALL PASS (was 7 RED pre-Plan-04-02) |
| **Total** | **37** | **37 PASS / 0 RED / 0 FAIL** |

- `p4_red = 0` (Plan 04-03 removes the counter mechanism + p4red() helper + informational footer as part of the finalize)
- `expected_red = 0`, `fails = 0`, exit-0 gate green

## Byte-Stability Proof

| Invariant | Verification | Result |
|-----------|--------------|--------|
| Phase-1 region (lines 1-295) frozen | `sed -n '1,295p' src/WinMouse.ahk \| md5sum` | `9268f2bf9db99dc28534cb4b6dc83a7d` ✓ |
| Phase-2 hook handler bodies token-clean | check 17 + 25 PASS | ✓ |
| Phase-3 region byte-stable (Inject* surface) | 6 `Inject*`/`ReleaseHeldModifiers` function definitions | ✓ |
| WorkerTick try/finally envelope tokens preserved | check 37 PASS (7 anchor tokens present + DispatchStep( inside body) | ✓ |
| `ReleaseHeldModifiers_Stub()` call site preserved in finally | exactly 1 occurrence in WorkerTick body | ✓ |
| No new `#Include` | `grep -cE '^[[:space:]]*#Include[[:space:]]'` returns 1 | ✓ |
| No active `DllCall("SendInput",...)` | Only 2 commented occurrences (Phase-3 documented mouse fallback) | ✓ |
| `build.bat` unchanged | not in git diff | ✓ |
| `lib/cJson.ahk` unchanged | not in git diff | ✓ |

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] Pre-step abort gate adjacency for check 35**

- **Found during:** Task 2 verification (check 35 RED after the multi-line form landed)
- **Issue:** The plan template at lines 801-805 has the gate as multi-line:
  ```ahk
  if (State.Abort)                    ; D-12 pre-step abort gate
      break                           ; SC-3 ≤25 ms between steps
  DispatchStep(step)                  ; Phase-4 dispatcher
  ```
  Check 35's awk walks backward from the `DispatchStep(` line skipping only blanks/comments and requires the immediately-preceding non-blank-non-comment line to contain `State.Abort`. With the multi-line form, that preceding line is `break` (no `State.Abort` token) — the gate registers as RED even though the semantics are correct.
- **Fix:** Brace single-line form `if (State.Abort) { break }` keeps `State.Abort` on the line immediately preceding `DispatchStep(step)` — semantically identical, AHK v2 idiomatic, satisfies check 35's anchor invariant.
- **Files modified:** `src/WinMouse.ahk` (WorkerTick try body)
- **Commit:** `ffcf804`
- **Plan template impact:** None — Plan 04-02 explicitly lists the brace-form `if (State.Abort) { break }` as an acceptable shape under its own check-35 awk-walk description (lines 1011-1014 of 04-02-PLAN.md acknowledge: *"the brace-form `if (State.Abort) { break }`"* is supported). The chosen shape is fully within the plan's contract.

No other deviations. Both tasks executed exactly as specified.

## What Plan 04-03 Closes

- Flip every `p4red()` invocation in `scripts/check-foundation.sh` to `fail()` (mirrors Plan 02-03 / 02.1-03 / 03-03 finalize discipline).
- Remove the `p4_red` counter, the `p4red()` helper, and the informational PHASE 4 footer block from `check-foundation.sh`.
- Rewrite the gate banner + success-echo to *"MUST-PASS as of Plan 04-03 — Phase-4 source delivered"* (mirrors Plan 03-03's finalize wording).
- Run 5+ off-tree negative-test fixtures (in `/tmp`, never committed) confirming each Phase-4 check is load-bearing in its bad direction:
  - F1: drop the `switch step["type"]` → check 31 FAIL
  - F2: replace the two-call click with a single `Click x, y` → check 32 FAIL
  - F3: drop `InjectText(step["text"])` → check 33 FAIL
  - F4: introduce a bare `Sleep step["ms"]` (Pitfall 2) → check 34 FAIL
  - F5: remove the pre-step abort gate → check 35 FAIL
  - F6: remove `ValidateStep(` from RegisterTriggers OR move it AFTER the first Hotkey() → check 36 FAIL
  - F7: tamper with the WorkerTick try/finally envelope OR remove `DispatchStep(` from the worker body → check 37 FAIL

## SC-8 a-d Operator UAT (Behavioral Truth)

`docs/PHASE2-TEST-PROTOCOL.md` already carries SC-8 a-d (added by Plan 04-01). Static green is NOT the phase gate (Phase 0/1/2/2.1/3 precedent — behavioral truth stays `human_needed` until the operator returns the filled SC-8 a-d results on the real Win10 1607 LTSB target):

- **SC-8a (ACT-01 click):** captured-coordinate click sequence lands on the on-screen target with the documented button/count
- **SC-8b (ACT-05 wait):** wait step blocks for ~`ms` while panic remains responsive (≤50 ms intra-wait abort latency per D-06)
- **SC-8c (ACT-03 type):** typed text sequence appears verbatim in the focused app; panic between steps cleanly stops the sequence (≤25 ms between-steps latency per D-07)
- **SC-8d (D-16 step-shape rejection):** a hand-edited config with a bad step (e.g. `"count": 3`, `"button": "x1"`, `"ms": -1`) surfaces in the EXISTING aggregated MsgBox at startup; the binding is NOT armed; the panic key + valid bindings remain armed

## Self-Check: PASSED

Verification:
- `git log --oneline | grep -q 8bea08a` → FOUND (Task 1 commit)
- `git log --oneline | grep -q ffcf804` → FOUND (Task 2 commit)
- `[ -f src/WinMouse.ahk ]` → FOUND
- `bash scripts/check-spike.sh` → exit 0
- `bash scripts/check-foundation.sh` → exit 0; 37 PASS / 0 RED / 0 FAIL
- `sed -n '1,295p' src/WinMouse.ahk | md5sum` → `9268f2bf9db99dc28534cb4b6dc83a7d` (Phase-1 frozen)
- `grep -cE '^[[:space:]]*#Include[[:space:]]' src/WinMouse.ahk` → 1 (no new #Include)
- `git status build.bat lib/cJson.ahk scripts/check-foundation.sh docs/PHASE2-TEST-PROTOCOL.md` → no changes (Plan 04-02 scope: src/WinMouse.ahk only)
