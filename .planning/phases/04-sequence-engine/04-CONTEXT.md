# Phase 4: Sequence Engine - Context

**Gathered:** 2026-05-21
**Status:** Ready for planning

<domain>
## Phase Boundary

Replace the Phase-2 worker stub at `src/WinMouse.ahk:723-753` with a real
step dispatcher that runs an ordered list of click / type-text / wait steps
from the triggered binding, calling Phase-3 `Inject*` chokepoints between
abort polls, honouring the Phase-2 `finally { ReleaseHeldModifiers();
State.Running := false }` contract, and exposing a wait step whose panic
responsiveness is the headline new constraint.

Covers requirements **ACT-01** (mouse click — left/right/double at a screen
coordinate), **ACT-03** (type a text string), **ACT-05** (wait/delay for a
configurable number of ms with panic responsive during the wait).
SC-1..SC-4 of the phase goal map to: ordered exactly-once run-through
(SC-1), interruptible wait (SC-2), abort-poll cadence + acceptable latency
(SC-3), no stuck modifiers + single-flight clears (SC-4 — already enforced
by the Phase-2/3 contract; Phase 4 must not break it).

In scope: the production worker body inside `WorkerTick()` (replacing the
stub loop at lines 735-744); a step-dispatch shape that consumes
`TriggerIndex[State.Job]["steps"]`; the ACT-05 interruptible-wait primitive;
load-time step-shape validation extending the Phase-2.1 `RegisterTriggers`
binding-rejection aggregation; the static gate + operator protocol
extensions (Phase-4 checks ≥31, SC-8 a-d in `docs/PHASE2-TEST-PROTOCOL.md`).

Out of this phase: the **image-click step type** (Phase 5; `step.type ==
"image"` is reserved here but not implemented — Phase 5 extends, not
redefines); the **coordinate-capture hotkey** (Phase 5, ACT-02); per-step
failure-reporting UX beyond a startup MsgBox (Phase 5 / STEP-04); the
**dry-run from the editor** (Phase 6 / STEP-03); the **step-builder UI**
and step enable/disable flag (Phase 6); the **tray "running" indicator**
(Phase 6 / UI-01); user-configurable panic key (later phase). Phase 4
defines the on-disk step schema as a v1 contract — Phase 5/6 extend it.

</domain>

<decisions>
## Implementation Decisions

### Step Schema (on-disk JSON + in-memory shape)
- **D-01: Discriminated-union per step, in `binding.steps[]`.** Each step is
  a JSON object with a `type` discriminator and type-specific fields. The
  binding schema becomes a strict superset of Phase 2.1's existing shape:
  ```json
  {
    "version": 1,
    "bindings": [
      {
        "name": "open run dialog",
        "mods": ["^"],
        "key": "Numpad1",
        "steps": [
          {"type": "click", "button": "left", "count": 1, "x": 100, "y": 200},
          {"type": "wait",  "ms": 500},
          {"type": "type",  "text": "notepad"},
          {"type": "click", "button": "left", "count": 2, "x": 400, "y": 300}
        ]
      }
    ]
  }
  ```
  Phase 5 extends this with `{"type": "image", …}`; Phase 6's step builder
  switches on `type`. Legacy bindings without a `steps` field are valid (they
  trigger but execute zero steps — surfaced as a startup warning, not a
  registration rejection).
- **D-02: Three step types in Phase 4 — `click`, `type`, `wait`.** Any other
  `type` value is reserved (Phase 5 will add `"image"`) and treated as a
  load-time rejection in Phase 4 (D-08), with the diagnostic naming the
  unknown type. This prevents silent forward-compat drift on hand edits.
- **D-03: Required fields per type (load-time validated):**
  - `click`: `button` ∈ `{"left","right","middle"}`, `count` ∈ `{1,2}`,
    `x` integer, `y` integer.
  - `type`: `text` string (empty string is valid — a no-op type step).
  - `wait`: `ms` integer ≥ 0 (0 = no-op; explicitly allowed for "just check
    abort and move on" semantics; negative is rejected).
- **D-04: cJson-native types.** cJson maps JSON objects to AHK `Map` and
  JSON arrays to AHK `Array`; numbers come through as `Integer`/`Float`.
  The worker reads steps via `step["type"]`, `step["button"]`, etc.
  (mirrors Phase 2.1's `b["mod"]`/`b["key"]` access). No mutation of the
  in-memory `Cfg` — the WR-02 corrupt-preserve stance from Phase 1/2.1
  applies to steps too.

### Interruptible Wait (ACT-05) & Abort Latency (SC-3)
- **D-05: `Sleep <total-ms>` is forbidden as the whole-duration call;
  short `Sleep` chunks inside a polling loop are the implementation.** The
  ACT-05 wait is a `loop { if (State.Abort) break; remaining := target -
  A_TickCount; if (remaining <= 0) break; Sleep(remaining < 10 ? remaining
  : 10) }` pattern. `A_TickCount` (documented monotonic ms clock) is the
  deadline reference; a final clamped `Sleep` so the wait does not
  overshoot the requested `ms` by more than the chunk size.
- **D-06: Wait chunk size = 10 ms.** Polls `State.Abort` at 100 Hz inside
  any wait, well below human perception (~100 ms just-noticeable). Matches
  the Phase-2 stub's "abort window observable to the operator" intent at
  line 743 but tightens 50 ms → 10 ms (5× faster panic response). Off-hook
  (worker is the only place `Sleep` is allowed — Phase-2 hook discipline
  unchanged).
- **D-07: Abort-latency targets — operator-protocol thresholds for SC-3:**
  - **Inside a wait step:** ≤ 50 ms from panic press to dispatch stop.
  - **Between steps (tight click loop):** ≤ 25 ms from panic press to next
    `Inject*` not firing.
  Both are operator-protocol SC-8 acceptance thresholds (human_needed on
  the LTSB target — same Phase 0/1/2/2.1/3 precedent: static green is
  NOT the phase gate). Anchored in `docs/PHASE2-TEST-PROTOCOL.md` SC-8.

### Click Step Semantics (ACT-01)
- **D-08: Click = `MouseMove` then `MouseButton` as two `Inject*` calls,
  with the abort-poll boundary between them.** The Phase-3 region comment
  at line 840 is the locked discipline: "the worker polls `State.Abort`
  BETWEEN `Inject*` calls". A click step therefore:
  1. `if (State.Abort) break` (pre-step gate, D-12)
  2. `InjectMouseMove(step["x"], step["y"])`
  3. (no extra abort poll inside this step — the move is atomic
     SendInput; a panic between move and button is allowed to leave the
     cursor positioned at the target without a click, which is harmless)
  4. `InjectMouseButton(step["button"], step["count"] == 2 ? "Double" :
     "Click")`
  Rejected alternative: a single AHK `Click x, y, button, count` batch —
  that hides the move/button split from the abort cadence and changes the
  Phase-3 chokepoint contract (every step type calls `Inject*`, not
  `Click` directly). The chokepoint is the seam Phase 5/6 mock against.
- **D-09: `count` field, values `{1, 2}` only in v1.** Triple-click and
  beyond deferred. `count == 2` → `InjectMouseButton(btn, "Double")`
  (matches `InjectMouseButton` action set, line 974). `count == 1` → 
  `InjectMouseButton(btn, "Click")`. Decoupling click-count from the type
  discriminator means Phase 6 UI renders one numeric input rather than
  three distinct step types.
- **D-10: Buttons in v1 = `left` / `right` / `middle`.** Matches the
  Phase-3 `InjectMouseButton` contract (`btn` ∈ `Left|Right|Middle`). The
  worker maps lowercase config to the title-case `Inject*` argument
  ("left" → "Left"). Other AHK button names (X1/X2) deferred — v1 scope.

### Type-Text Step (ACT-03)
- **D-11: `type` step is one `InjectText(step["text"])` call.** `InjectText`
  uses `SendText` (Phase-3 line 920) which "interprets all characters
  literally" — no chord/dead-key interpretation. The whole string is one
  atomic SendInput batch under the hood (MS Remarks: "events are not
  interspersed with other keyboard or mouse input events"). Panic
  responsiveness during a long `type` step is therefore "between steps"
  granularity (D-07 ≤ 25 ms), NOT mid-string. Operator protocol notes
  this: a 2000-char `type` step is atomic at the OS injection level.
  Mid-string abort is explicitly OUT OF SCOPE — chunking would change the
  Phase-3 chokepoint contract.

### Worker Loop & Cross-Cutting Discipline
- **D-12: Abort poll BEFORE every step, plus the existing intra-wait poll
  inside D-05.** The worker pattern (replaces lines 735-744):
  ```
  steps := binding has "steps" ? binding["steps"] : []
  for step in steps {
      if (State.Abort)
          break                           ; pre-step abort gate (SC-3)
      DispatchStep(step)                  ; one Inject* call (or wait loop)
  }
  ```
  No abort poll INSIDE a single `Inject*` call (those are intra-call
  atomic per MS SendInput Remarks). The pre-step gate is the SC-3
  guarantee at step granularity; the intra-wait poll (D-05) is the SC-2/3
  guarantee inside a wait.
- **D-13: Worker `try/finally` structure is BYTE-PRESERVED from Phase 2.**
  Lines 731-752 keep the existing `try { ... } finally { ReleaseHeldModifiers_Stub();
  State.Running := false }` skeleton. Phase 4 replaces ONLY the loop body
  inside the `try` (line 735-744). The `finally` already calls the
  Phase-3 release path and clears `State.Running` — Phase 4 must not
  break that contract. SC-4 ("no stuck modifiers; single-flight clears")
  is therefore enforced by NOT touching the `finally`.
- **D-14: No default inter-step gap (0 ms).** Steps run back-to-back. If
  a binding needs an OS-settle pause between (e.g.) a click and a type,
  the author adds an explicit `{"type":"wait","ms":N}` step.
  Determinism > convenience matches CLAUDE.md "Reliability: ... a wrong
  click is worse than no click" and STEP-04's "report which step failed"
  philosophy (Phase 5) — hidden delays would make failure-step indices
  drift unpredictably.
- **D-15: One-shot run — every triggered binding runs its `steps[]` top
  to bottom exactly once (SC-1).** No loops, no repeat-N. Repetition is
  deferred to v2 (RUN-01, PROJECT.md Out of Scope). The worker exits the
  loop when `steps[]` is exhausted, on `State.Abort`, or on a worker-time
  step-shape anomaly (D-17).

### Step-Shape Validation & Failure Handling
- **D-16: Load-time validation extends the existing Phase-2.1
  `RegisterTriggers` aggregation.** Today (line 547-639) the loop
  catches per-binding `ValueError` into `bad .= "`n- " e.Message` and
  surfaces the aggregated MsgBox at the end. Phase 4 adds step-shape
  checks BEFORE the `Hotkey()` registration line (so a binding with a
  malformed step is NOT registered as a hotkey):
  - `b.Has("steps")`: optional in v1 — a binding without `steps` is
    valid and runs zero steps (surfaced as a warning in the same
    aggregated MsgBox, NOT a rejection — backward compatible with
    Phase-2.1 bindings that only declare `mod`/`key`/`name`).
  - `b["steps"] is Array`: required if present.
  - Per step: `step is Map`, `step.Has("type")`, `step["type"]` ∈
    `{click, type, wait}`, plus type-specific field probe per D-03
    (e.g., `step["x"] is Integer`, `step["text"] is String`,
    `step["ms"] is Integer && step["ms"] >= 0`).
  - On any failure: `throw ValueError("binding '" nm "': step " idx
    " " <reason>")` — caught by the EXISTING `catch as e` at line 631.
    The binding is skipped (not Hotkey-registered), exactly like a
    Phase-2.1 zero-mod or Win-key binding is skipped today.
- **D-17: Worker-time anomaly handling.** By the time the worker runs,
  every step's shape has been load-validated. A defensive guard
  (`if !(step is Map && step.Has("type"))`) inside the worker is
  acceptable but should never fire in practice. On run-time anomaly:
  set `State.Abort := true` internally (worker-self-abort), break the
  loop, let the existing `finally` run modifier-release + single-flight
  cleanup. A run-time anomaly is NOT a silent skip-step — "a wrong
  action is worse than no action" applies (CLAUDE.md). Per-step
  failure-reporting UX (STEP-04, "which step failed and why") is
  Phase 5 — Phase 4 surfaces run-time anomalies via the existing
  startup-error MsgBox path or a non-blocking debug log; the worker
  itself never blocks on a MsgBox (off-hook though it is, a modal
  during a panic would race the abort).
- **D-18: No live config reload during a sequence.** `Cfg.bindings` is
  read once at registration; the worker uses `TriggerIndex[State.Job]`
  which points to the same Map object (by reference). A mid-sequence
  config save is out of scope (no save UI in Phase 4) and would be a
  Phase-6 concern when the editor lands. Phase 4 documents the
  invariant; doesn't enforce it.

### Static Gate & Operator Protocol Extensions (locked discipline)
- **D-19: Static gate `scripts/check-foundation.sh` extends with
  Phase-4 checks numbered ≥ 31.** Mirrors the Plan-02-01 / 02.1-01 /
  03-01 "wave-0 substrate" precedent: introduce checks as
  EXPECTED-RED via a `p4_red` counter on the substrate plan, flip to
  `fail()` and REMOVE the `p4_red` mechanism on the finalize plan
  (per Plan-02-03 / 02.1-03 / 03-03 finalize discipline). Anchor
  every check to executable AHK lines (no free-prose anchors —
  Phase-0/1/2/2.1/3 anti-pattern). Phase-1 md5
  `9268f2bf9db99dc28534cb4b6dc83a7d` (lines 1-295) and Phase-2 hook
  handler bodies (token-clean per check 17/25) BOTH stay byte-stable
  through Phase 4 — Phase 4 edits the WORKER body only (`WorkerTick`,
  line 723-753, inside the `try`), never the hook handlers.
- **D-20: Operator protocol extends `docs/PHASE2-TEST-PROTOCOL.md` IN
  PLACE with SC-8 a-d.** Mirrors Plan 03-01's "extend in place" lock
  (RESEARCH NOTE F precedent). NO `PHASE4-TEST-PROTOCOL.md` file.
  SC-8 scenarios:
  - **SC-8a:** A 4-step binding (click → type → wait → click) executes
    once on trigger, leaves no stuck modifiers, single-flight clears.
  - **SC-8b:** Panic during a long wait (`ms: 5000`) aborts within the
    D-07 ≤50 ms threshold; cursor/modifier state clean afterward.
  - **SC-8c:** Panic during a tight click loop (20 click steps,
    `count: 1` each) aborts within the D-07 ≤25 ms threshold; the
    next trigger fires (single-flight cleared).
  - **SC-8d:** A binding with a malformed step (bad type, missing
    field) is REJECTED at startup with the aggregated MsgBox naming
    the binding + step index + reason; valid bindings remain armed.
  SC-1..SC-7 stay byte-prose-stable (Plan 03-01 / 02.1-01 precedent
  diff-check).

### Claude's Discretion
- Exact AHK function decomposition (e.g. `DispatchStep` /
  `DispatchClick` / `DispatchType` / `DispatchWait` private helpers vs
  inline `switch step["type"]`); the wave decomposition for Phase 4
  plans (likely 3 plans mirroring 02/02.1/03: wave-0 substrate /
  source / finalize gate); static-gate check numbering continuing
  from 30; the exact wording of the worker-time anomaly log/MsgBox
  (D-17); the exact lowercase ↔ title-case button-name mapping
  helper (D-10); the per-step-type validator function names
  (`ValidateClickStep`, etc.). All Claude's discretion within the
  locked decisions above, subject to:
  - no new `#Include`;
  - `build.bat` untouched;
  - Phase-1 region (lines 1-295) byte-frozen md5 anchor preserved;
  - Phase-2 hook handler bodies token-clean and unchanged (check 17/25);
  - Phase-2 worker try/finally skeleton (lines 731-752) byte-stable
    except for the loop body inside the `try` (D-13);
  - Phase-3 region byte-stable (Phase 4 calls the chokepoints,
    never modifies them — RESEARCH NOTE C stable API surface);
  - both static gates exit 0; check counts only grow.

</decisions>

<canonical_refs>
## Canonical References

**Downstream agents MUST read these before planning or implementing.**

### Project-level
- `CLAUDE.md` — Stack mandate (AHK v2 native primitives; `SendInput` is
  the injection path; no raw Win32 glue; panic strategy: small SendInput
  batches + per-step abort poll). Read top-to-bottom.

### Phase 4 immediate inputs
- `.planning/ROADMAP.md` §Phase 4 — phase goal + SC-1..SC-4 exact text.
- `.planning/REQUIREMENTS.md` — ACT-01, ACT-03, ACT-05 verbatim
  (single source of requirement-ID truth for the planner's
  `requirements_addressed` field).
- `.planning/PROJECT.md` §Key Decisions — single-flight, panic-key-only
  safety, run-once per press are non-negotiable; v2 repetition (RUN-01)
  Out of Scope.

### Prior-phase contracts Phase 4 inherits (locked, do NOT re-decide)
- `.planning/phases/01-foundation/01-CONTEXT.md` — config envelope
  `{ "version": 1, "bindings": [] }`; **bindings element schema deferred
  to a later phase = THIS one**. Atomic `MoveFileExW`, lazy-write,
  corrupt-preserve all carry forward.
- `.planning/phases/02-hook-engine/02-CONTEXT.md` — hook handler
  discipline (sub-ms `Critical -1`, no Sleep/Send/IO inside),
  single-flight gate, `State.Abort` synchronous-in-hook semantics,
  worker `try/finally` contract, `ReleaseHeldModifiers_Stub` hook
  point.
- `.planning/phases/02.1-general-key-triggers-inserted/02.1-CONTEXT.md`
  — generalized binding schema, `RegisterTriggers` per-binding catch
  → `bad .=` → aggregated MsgBox rejection pattern (Phase 4 step-shape
  validation extends this — D-16).
- `.planning/phases/03-input-injection/03-CONTEXT.md` — `Inject*`
  chokepoint contract (RESEARCH NOTE C stable API surface);
  `State.HeldMods` counter map; `ReleaseHeldModifiers()` real body;
  abort-poll discipline "BETWEEN `Inject*` calls"; Phase-2 hook
  handler bodies token-clean (check 17/25); Phase-1 byte freeze
  preserved.

### Source-of-truth files (read CURRENT state, never assume)
- `src/WinMouse.ahk:723-753` — `WorkerTick()` (Phase-4 surgery target;
  byte-preserve the `try/finally` skeleton, replace ONLY lines
  735-744).
- `src/WinMouse.ahk:759-766` — `ReleaseHeldModifiers_Stub` (Phase 4
  does NOT touch — Phase 3 already filled it).
- `src/WinMouse.ahk:545-639` — `RegisterTriggers` (Phase 4 extends
  with step-shape validation INSIDE the existing per-binding `try`,
  BEFORE the `Hotkey()` lines — D-16).
- `src/WinMouse.ahk:611-629` — Hotkey() registration block (UNCHANGED
  in Phase 4; just gains a preceding step-validation pass).
- `src/WinMouse.ahk:615,629` — `TriggerIndex[onHk] := b` (worker
  reads `TriggerIndex[State.Job]["steps"]`).
- `src/WinMouse.ahk:822-1001` — Phase-3 region (`Inject*`,
  `ReleaseHeldModifiers`; Phase 4 calls but does not modify).
- `src/WinMouse.ahk:336-356` — `State` object (`Running`, `Abort`,
  `HeldMods`, `Pressed`, `Heartbeat`, `Job`) + `TriggerIndex` global.

### Build & static-gate substrate (Phase 4 extends, doesn't redesign)
- `scripts/check-foundation.sh` — extend with Phase-4 checks ≥ 31
  (EXPECTED-RED on substrate plan via `p4_red`, flip to `fail()` +
  REMOVE `p4_red` on finalize plan — D-19; mirrors Plan-03 finalize
  discipline).
- `docs/PHASE2-TEST-PROTOCOL.md` — extend in place with SC-8 a-d
  (D-20); NO new PHASE4-TEST-PROTOCOL.md.
- `build.bat` — UNCHANGED (no new `#Include`, no new vendored lib).

</canonical_refs>

<code_context>
## Existing Code Insights

### Reusable Assets
- **`TriggerIndex` global Map** (line 356, populated in
  `RegisterTriggers` lines 615 + 629) — O(1) lookup
  `State.Job (hotkey name string) → binding Map`. The worker just does
  `binding := TriggerIndex[State.Job]` to get the binding pointer; the
  step list is `binding["steps"]`. No new lookup machinery needed.
- **`WorkerTick()` body** (`src/WinMouse.ahk:723-753`) — the Phase-2
  stub's `try { loop 20 { if abort break; Sleep 50 } } finally { ... }`
  shape IS the production skeleton. Phase 4 replaces the loop body
  with the step dispatch loop (D-13).
- **Phase-3 `Inject*` chokepoint primitives** (lines 891-977) —
  `InjectKey`, `InjectChord`, `InjectText`, `InjectMouseMove`,
  `InjectMouseButton`. Phase 4 consumes them; never re-implements.
  ACT-04 (key/combo) is the Phase-3 deliverable; Phase 4 does NOT
  add a `keypress` step type in v1 (not in scope — only ACT-01/03/05).
  `ACT-04` may be wrapped as `{type:"keypress", chord, key}` in a
  later phase if a hand-edited config wants it, but is OUT of Phase 4.
- **`ReleaseHeldModifiers_Stub` / `ReleaseHeldModifiers`** (lines
  759-766 / 992-1001) — already wired into the worker `finally`. Phase
  4 inherits "no stuck modifiers on abort" for free.
- **`RegisterTriggers` per-binding rejection pattern** (lines 631-633
  + 635-638) — `catch as e { bad .= "`n- " e.Message }` aggregated
  MsgBox. Phase-4 step-shape validation reuses verbatim — D-16.
- **`State.Abort` synchronous-in-hook semantics** (lines 702-704,
  `PanicHandler`) — already correct. Phase 4 just polls it in the
  worker between steps + inside the wait loop.

### Established Patterns
- AHK v2 native primitives only; no raw Win32 glue (mouse-absolute
  raw DllCall is a documented commented fallback only in the Phase-3
  region — Phase 4 does NOT activate it).
- Off-hook worker uses `Sleep` freely (line 743 precedent); ON-hook
  handlers FORBIDDEN to `Sleep/Send/IO/MsgBox/JSON` (gate check 17/25
  enforces).
- Untrusted-input philosophy: `Cfg.bindings` (and now `binding.steps`)
  is hand-edited input; the corrupt-preserve stance applies — never
  mutate, always probe shape defensively, surface bad bindings via
  the aggregated MsgBox at startup.
- Linux dev box: NO AHK, NO Wine — source + static gate + operator
  protocol; behavioral truth `human_needed` (Phase 0/1/2/2.1/3
  precedent — static green is NOT the phase gate).

### Integration Points
- **Worker `try` body ↔ Phase-3 `Inject*`** — every step type calls
  one or two `Inject*` primitives; abort is polled BETWEEN calls.
- **`RegisterTriggers` step validation ↔ Phase-2.1 `bad .=`
  aggregation** — Phase 4 extends the existing per-binding catch
  surface; never adds a parallel error path.
- **`TriggerIndex[State.Job]` ↔ `binding["steps"]`** — the entire
  hotkey-to-steps lookup is one Map access.
- **`State.HeldMods` ↔ `ReleaseHeldModifiers()`** — Phase 3 already
  closes the loop on abort; Phase 4 inherits it.
- **Phase 5 / Phase 6 forward compatibility** — `{"type":"image"}`
  reserved (rejected in Phase 4 D-02; accepted in Phase 5);
  binding `steps[]` extensible without re-decoding (Phase 6 step
  builder reads/writes the same Map shape).

</code_context>

<specifics>
## Specific Ideas

- Worker pattern (replaces lines 735-744):
  ```
  binding := TriggerIndex.Has(job) ? TriggerIndex[job] : 0
  if !(binding && binding is Map && binding.Has("steps")
        && binding["steps"] is Array)
      return  ; nothing to do (worker-self-abort path is unreachable
              ; because load-time validated; defensive in-depth)
  for step in binding["steps"] {
      if (State.Abort)
          break
      DispatchStep(step)
  }
  ```
- `DispatchStep(step)` switches on `step["type"]`:
  - `click`: `InjectMouseMove(step["x"], step["y"])` then
    `InjectMouseButton(<title-case button>, step["count"] == 2
    ? "Double" : "Click")`.
  - `type`: `InjectText(step["text"])`.
  - `wait`: the D-05 interruptible-wait loop.
- Interruptible wait (D-05/D-06) literal shape:
  ```
  target := A_TickCount + step["ms"]
  loop {
      if (State.Abort)
          break
      remaining := target - A_TickCount
      if (remaining <= 0)
          break
      Sleep(remaining < 10 ? remaining : 10)
  }
  ```
- Load-time step validator extends the existing Phase-2.1 try-block
  in `RegisterTriggers` (line 558 onwards), BEFORE line 613
  (`Hotkey onHk, TriggerHandler, "I1"`):
  ```
  if (b.Has("steps")) {
      if !(b["steps"] is Array)
          throw ValueError("binding '" nm "': 'steps' must be a JSON array")
      idx := 0
      for s in b["steps"] {
          idx += 1
          ValidateStep(s, nm, idx)   ; throws ValueError on bad shape
      }
  }
  ```
  `ValidateStep` is a Phase-4 helper next to `ClassifyAndValidate`.
- Lowercase-to-title-case button helper:
  `MouseBtnName(s) => s == "right" ? "Right" : s == "middle" ? "Middle" : "Left"`
  (defaults to Left on unknown — but unknown rejected at load time).

</specifics>

<deferred>
## Deferred Ideas

- **Image-click step type** (`{"type":"image",...}`) — Phase 5
  (ACT-02, IMG-01..05, STEP-04). Phase 4 reserves the discriminator
  value; Phase 5 implements.
- **Per-step `enabled: bool` flag** (STEP-02) — Phase 6 step builder.
  Phase 4's schema does NOT include it in v1; Phase 6 will add it as
  an optional field with default `true` (backward compatible).
- **Per-step failure-reporting UX** (STEP-04) — Phase 5. Phase 4
  surfaces run-time anomalies via the worker-self-abort path; a
  rich "step N failed because …" report is a Phase-5 / Phase-6
  consumer concern.
- **Dry-run from the editor** (STEP-03) — Phase 6. Phase 4 has no
  editor; dry-run is "trigger the hotkey" only.
- **Tray "running" indicator** (UI-01) — Phase 6. Phase 4 has no
  tray UI.
- **Mid-string abort on a `type` step** — explicitly rejected
  (D-11). Chunking the SendText would change the Phase-3 chokepoint
  contract; the "between steps" abort granularity (≤ 25 ms,
  D-07) is acceptable per success criterion 3.
- **Triple-click / X1 / X2 buttons** — v2 scope (PROJECT.md Out of
  Scope philosophy). v1 = `{left,right,middle}` × `{1,2}`.
- **Repeat-N / loop-until-stopped** — v2 (RUN-01, PROJECT.md Out of
  Scope).
- **Live config reload during a sequence** — Phase 6 (and even
  there, not a Phase 4 concern).
- **Mid-sequence inter-step settle delay default** — explicitly
  rejected (D-14). Authors add an explicit `wait` step when they
  need one.
- **User-configurable panic key** — later phase (Phase 2 fixed
  Pause/Break; Phase 4 doesn't move it).

</deferred>

---

*Phase: 04-sequence-engine*
*Context gathered: 2026-05-21*
