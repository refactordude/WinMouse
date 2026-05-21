# Phase 4: Sequence Engine - Research

**Researched:** 2026-05-21
**Domain:** AHK v2 off-hook worker step-dispatch with cooperative mid-sequence abort
**Confidence:** HIGH (Phase 4 is a thin worker rewrite over Phase 1/2/2.1/3 chokepoints that are themselves already locked-in source; every external claim used below was either grep-confirmed from current source or verified via Microsoft Learn / AHK v2 docs / cJson 2.1.0 vendored header in this session)

## Summary

Phase 4 swaps a ten-line stub loop inside `WorkerTick()` for the real
step dispatcher. Every external surface the dispatcher touches is already
delivered, locked, and gate-anchored: the `Cfg`/`TriggerIndex` lookup (Phase
1/2/2.1), the `State.Abort`/`State.Running`/`State.HeldMods` flag set
(Phase 2/3), the five `Inject*` chokepoints (Phase 3), the
`ReleaseHeldModifiers_Stub` → `ReleaseHeldModifiers` call site (Phase 3),
the `RegisterTriggers` per-binding catch-and-aggregate diagnostic surface
(Phase 2.1), and the static gate / operator protocol extension pattern
(Plan 02-01 / 02.1-01 / 03-01 substrate + Plan 02-03 / 02.1-03 / 03-03
finalize).

Phase 4's *new* work is therefore narrow: (a) a step-shape validator
hung off the EXISTING `RegisterTriggers` per-binding `try` (D-16);
(b) a small `DispatchStep` switch that calls one or two `Inject*` per
step type (D-08/10/11); (c) an `A_TickCount`-deadline + 10 ms-chunked
`Sleep` loop for `wait` (D-05/06); (d) static-gate checks ≥31 with the
proven `p4_red` substrate/finalize lifecycle; (e) operator SC-8 a-d
appended in place to `docs/PHASE2-TEST-PROTOCOL.md`.

`SendInput` atomicity is the headline external constraint: per MS Learn,
"these events are not interspersed with other keyboard or mouse input
events" — a 2000-char `type` step is one indivisible OS injection and
mid-string abort is structurally impossible without changing the Phase-3
chokepoint contract (D-11 / out of scope). Abort granularity is
therefore "between `Inject*` calls" (D-07: ≤25 ms tight click loop,
≤50 ms inside a wait).

**Primary recommendation:** Implement Phase 4 in three plans mirroring
02 / 02.1 / 03: Plan 04-01 substrate (`p4_red` static-gate checks 31-N
EXPECTED-RED + extend `PHASE2-TEST-PROTOCOL.md` SC-8 a-d in place);
Plan 04-02 source (replace `WorkerTick` loop body lines 735-744 +
extend `RegisterTriggers` line 558-630 try-block with `ValidateStep`
before the `Hotkey()` line 613); Plan 04-03 finalize (flip every
`p4red()` to `fail()`, remove the `p4_red` mechanism, verify
load-bearing via off-tree negative fixtures).

<user_constraints>
## User Constraints (from CONTEXT.md)

### Locked Decisions

**Step Schema (on-disk JSON + in-memory shape):**
- **D-01:** Discriminated-union per step in `binding.steps[]`; each step a
  JSON object with a `type` discriminator and type-specific fields. Strict
  superset of Phase 2.1 binding shape. Legacy bindings without `steps`
  are valid (trigger but execute zero steps — startup warning, not a
  registration rejection).
- **D-02:** Three step types in Phase 4 — `click`, `type`, `wait`. Any
  other `type` value is reserved (Phase 5 will add `"image"`) and treated
  as a load-time rejection in Phase 4 with the diagnostic naming the
  unknown type.
- **D-03:** Required fields per type (load-time validated):
  - `click`: `button` ∈ `{"left","right","middle"}`, `count` ∈ `{1,2}`,
    `x` integer, `y` integer.
  - `type`: `text` string (empty string is valid — a no-op type step).
  - `wait`: `ms` integer ≥ 0 (0 = no-op; negative is rejected).
- **D-04:** cJson maps JSON objects → AHK `Map`, JSON arrays → AHK `Array`,
  JSON integers → AHK `Integer`, JSON strings → AHK `String`. Worker reads
  steps via `step["type"]`, `step["button"]`, etc. (mirrors Phase 2.1's
  `b["mod"]`/`b["key"]` access). No mutation of in-memory `Cfg` — WR-02
  corrupt-preserve applies to steps too.

**Interruptible Wait (ACT-05) & Abort Latency (SC-3):**
- **D-05:** `Sleep <total-ms>` is FORBIDDEN as a whole-duration call. The
  ACT-05 wait is `target := A_TickCount + ms; loop { if (State.Abort) break;
  remaining := target - A_TickCount; if (remaining <= 0) break;
  Sleep(remaining < 10 ? remaining : 10) }`. `A_TickCount` is the deadline
  reference; a final clamped `Sleep` so the wait does not overshoot by
  more than the chunk size.
- **D-06:** Wait chunk size = **10 ms**. Polls `State.Abort` at 100 Hz.
  Tightens Phase-2 stub's 50 ms → 10 ms (5× faster panic response). Off-hook
  (Phase-2 hook discipline unchanged).
- **D-07:** Abort-latency targets (SC-3 / operator SC-8):
  - Inside a wait step: ≤ 50 ms from panic press to dispatch stop.
  - Between steps (tight click loop): ≤ 25 ms from panic press to next
    `Inject*` not firing.

**Click Step Semantics (ACT-01):**
- **D-08:** Click = `InjectMouseMove` then `InjectMouseButton` as two
  `Inject*` calls. No extra abort poll between them (panic between
  move and button leaves the cursor positioned at the target without
  a click — harmless). Single AHK `Click x, y, button, count` batch
  REJECTED (hides the move/button split from the chokepoint).
- **D-09:** `count` ∈ `{1, 2}` only in v1. `count == 2` → `InjectMouseButton(btn, "Double")`;
  `count == 1` → `InjectMouseButton(btn, "Click")`.
- **D-10:** Buttons in v1 = `left` / `right` / `middle`. Worker maps
  lowercase config → title-case `Inject*` argument ("left" → "Left").
  X1/X2 deferred.

**Type-Text Step (ACT-03):**
- **D-11:** `type` step is one `InjectText(step["text"])` call. SendText
  is literal. Whole string is one atomic SendInput batch (MS Remarks).
  Mid-string abort is OUT OF SCOPE — would change the Phase-3 chokepoint
  contract.

**Worker Loop & Cross-Cutting Discipline:**
- **D-12:** Abort poll BEFORE every step + intra-wait poll (D-05).
  No abort poll INSIDE a single `Inject*` call (intra-call atomic per
  MS SendInput Remarks).
- **D-13:** Worker `try/finally` structure is BYTE-PRESERVED from Phase 2
  (lines 731-752). Phase 4 replaces ONLY the loop body inside the `try`
  (line 735-744). The `finally` already calls `ReleaseHeldModifiers_Stub()`
  and clears `State.Running` — SC-4 enforced by NOT touching the `finally`.
- **D-14:** No default inter-step gap (0 ms). Steps run back-to-back.
  Authors add explicit `{"type":"wait","ms":N}` for OS-settle pauses.
- **D-15:** One-shot run — every triggered binding runs its `steps[]`
  top to bottom exactly once (SC-1). No loops, no repeat-N (v2 RUN-01,
  PROJECT.md Out of Scope).

**Step-Shape Validation & Failure Handling:**
- **D-16:** Load-time validation extends the existing Phase-2.1
  `RegisterTriggers` aggregation. New step-shape checks BEFORE the
  `Hotkey()` line. On any failure: `throw ValueError("binding '" nm "':
  step " idx " " reason)` — caught by EXISTING `catch as e` at line 631.
  Binding skipped (not Hotkey-registered), exactly like Phase-2.1
  zero-mod or Win-key bindings are skipped today.
- **D-17:** Worker-time anomaly handling: defensive guard
  (`if !(step is Map && step.Has("type"))`) acceptable but should never
  fire (load-validated). On run-time anomaly: set `State.Abort := true`
  internally, break the loop, let the existing `finally` run. Per-step
  failure-reporting UX (STEP-04) is Phase 5.
- **D-18:** No live config reload during a sequence. `Cfg.bindings` read
  once at registration; worker uses `TriggerIndex[State.Job]` (Map
  reference). Phase 4 documents the invariant; doesn't enforce it.

**Static Gate & Operator Protocol Extensions:**
- **D-19:** Static gate extends with Phase-4 checks numbered ≥ 31. Mirrors
  Plan-02-01 / 02.1-01 / 03-01 substrate: `p4_red` counter EXPECTED-RED,
  flip to `fail()` + REMOVE `p4_red` mechanism on finalize plan (Plan-02-03
  / 02.1-03 / 03-03 discipline). Phase-1 md5 `9268f2bf9db99dc28534cb4b6dc83a7d`
  (lines 1-295) and Phase-2 hook handler bodies (token-clean per check
  17/25) stay byte-stable through Phase 4. Phase 4 edits the WORKER body
  only.
- **D-20:** Operator protocol extends `docs/PHASE2-TEST-PROTOCOL.md` IN
  PLACE with SC-8 a-d. NO `PHASE4-TEST-PROTOCOL.md` file. SC-1..SC-7
  stay byte-prose-stable.

### Claude's Discretion

- Exact AHK function decomposition (`DispatchStep` / `DispatchClick` /
  `DispatchType` / `DispatchWait` private helpers vs inline `switch
  step["type"]`); the wave decomposition for Phase 4 plans (likely 3
  plans mirroring 02/02.1/03); static-gate check numbering continuing
  from 30; the exact wording of the worker-time anomaly log/MsgBox
  (D-17); the exact lowercase ↔ title-case button-name mapping helper
  (D-10); the per-step-type validator function names
  (`ValidateClickStep`, etc.). All Claude's discretion within the
  locked decisions above, subject to:
  - no new `#Include`;
  - `build.bat` untouched;
  - Phase-1 region (lines 1-295) byte-frozen md5 anchor preserved;
  - Phase-2 hook handler bodies token-clean and unchanged (check 17/25);
  - Phase-2 worker try/finally skeleton (lines 731-752) byte-stable
    except for the loop body inside the `try` (D-13);
  - Phase-3 region byte-stable (Phase 4 calls the chokepoints, never
    modifies them — RESEARCH NOTE C stable API surface);
  - both static gates exit 0; check counts only grow.

### Deferred Ideas (OUT OF SCOPE)

- Image-click step type (`{"type":"image",...}`) — Phase 5 (ACT-02,
  IMG-01..05, STEP-04). Phase 4 reserves the discriminator; Phase 5
  implements.
- Per-step `enabled: bool` flag (STEP-02) — Phase 6.
- Per-step failure-reporting UX (STEP-04) — Phase 5.
- Dry-run from the editor (STEP-03) — Phase 6.
- Tray "running" indicator (UI-01) — Phase 6.
- Mid-string abort on a `type` step — explicitly rejected (D-11).
- Triple-click / X1 / X2 buttons — v2.
- Repeat-N / loop-until-stopped — v2 (RUN-01).
- Live config reload during a sequence — Phase 6.
- Mid-sequence inter-step settle delay default — explicitly rejected
  (D-14).
- User-configurable panic key — later phase.
</user_constraints>

<phase_requirements>
## Phase Requirements

| ID | Description | Research Support |
|----|-------------|------------------|
| ACT-01 | Step type — mouse click (left / right / double) at a specified screen coordinate | `InjectMouseMove(x, y)` then `InjectMouseButton(btn, "Click"|"Double")` per D-08/09/10. Both primitives confirmed at `src/WinMouse.ahk:933-967` (move) and `:974-977` (button). Title-case mapping `MouseBtnName(s)` helper documented in §Architecture Patterns. |
| ACT-03 | Step type — type a text string | `InjectText(step["text"])` per D-11. `InjectText` confirmed at `src/WinMouse.ahk:918-921` — `SendLevel 0` then `SendText text`. `SendText` is "interpreted literally" (AHK v2 Send docs / vendored CONTEXT line 916). Empty-string is a near-no-op (D-03 allowed). |
| ACT-05 | Step type — wait/delay for a configurable number of milliseconds, with the panic key remaining responsive during the wait | `A_TickCount` deadline + 10 ms `Sleep` chunks + `State.Abort` poll per D-05/06/07. `A_TickCount` is monotonic ms (verified, see §Sources). `Sleep 10` is documented OS minimum granularity (verified via AHK v2 Sleep docs — see §Sources). `State.Abort` is set synchronously inside the hook callback at `src/WinMouse.ahk:704` (Phase-2 PanicHandler, already wired). |
</phase_requirements>

## Project Constraints (from CLAUDE.md)

**Stack mandate (CLAUDE.md "Recommended Stack" + "Win32 API Strategy"):**
- AutoHotkey v2.0.26 + Ahk2Exe; AutoHotkey64 base. No raw Win32 glue.
- `SendInput` is the only injection path (CLAUDE.md "Synthetic input" row).
  Phase 4 does NOT call `SendInput` directly — it calls the Phase-3
  `Inject*` primitives (each of which uses `SendInput` via AHK
  `SendMode "Input"` at `src/WinMouse.ahk:855`).
- Panic strategy: "small SendInput batches + per-step abort poll"
  (CLAUDE.md "Panic / abort hotkey" row). Phase 4's loop body IS the
  per-step abort poll.

**GSD Workflow Enforcement (CLAUDE.md):** Phase 4 reaches Edit/Write via
`/gsd-execute-phase` — never direct file edits outside the GSD workflow.

**Single-exe / no-installer / standard-user constraints (CLAUDE.md
"Constraints"):** no new `#Include`, `build.bat` untouched, no new
vendored library, no DLL. The 3 plans for Phase 4 add only AHK code
inside the existing `src/WinMouse.ahk` and Bash checks inside the
existing `scripts/check-foundation.sh` — every Phase-4 deliverable fits
within those files plus the prose extension to `docs/PHASE2-TEST-PROTOCOL.md`.

**No project skills directory (`./CLAUDE.md` "Project Skills"):** no
`.claude/skills/` / `.agents/skills/` present at the repo root. Phase 4
plans receive no project-skill-specific patterns from CLAUDE.md beyond
those already captured in the stack mandate.

## Standard Stack

### Core

| Library | Version | Purpose | Why Standard |
|---------|---------|---------|--------------|
| AutoHotkey v2 | 2.0.26 (in-tree per CLAUDE.md "Recommended Stack") | Language + runtime — `for...in` Array iteration, `Sleep`, `A_TickCount`, `is Integer` / `is Map` / `is Array` / `is String` operators, `Map.Has()`, `Critical -1`, `ValueError` throw + catch, `SetTimer` worker pseudo-thread (already wired at `src/WinMouse.ahk:819`) | Locked by CLAUDE.md + every prior phase. Phase 4 does not pin or shift the version. **[VERIFIED: file read — src/WinMouse.ahk:1-295 + CLAUDE.md]** |
| Phase-3 `Inject*` chokepoint primitives | In-tree (`src/WinMouse.ahk:891-977`) | The five injection functions Phase 4 consumes: `InjectKey`, `InjectChord`, `InjectText`, `InjectMouseMove`, `InjectMouseButton` | RESEARCH NOTE C stable API surface (locked in `.planning/STATE.md` 2026-05-21). Phase 4 calls but does not modify. **[VERIFIED: file read — src/WinMouse.ahk:891-977]** |
| cJson 2.1.0 Dist (vendored `lib/cJson.ahk`) | 2.1.0-git-built (header line: `static version := "2.1.0-git-built"`) | JSON parse — decodes objects → `Map`, arrays → `Array`, integers → `Integer`, strings → `String` (D-04). Worker uses `step["type"]` / `step["button"]` / `step["x"]` / `step["ms"]` Map indexing | Already vendored Phase 1; check 1 in `scripts/check-foundation.sh` asserts the version pin. Phase 4 adds NO new `#Include`. **[VERIFIED: file read — lib/cJson.ahk:42 (`static version := "2.1.0-git-built"`), :437-456 `Load(json)` returns ComValue→Object/Map/Array]** |

### Supporting

No supporting libraries needed. Phase 4 is a thin worker rewrite using
only AHK v2 built-ins + the already-vendored cJson + the Phase-3
in-tree chokepoints.

### Alternatives Considered

| Instead of | Could Use | Tradeoff |
|------------|-----------|----------|
| Two-call click (`InjectMouseMove` then `InjectMouseButton`, D-08) | Single AHK `Click x, y, button, count` batch | Hides move/button split from the abort cadence; bypasses the Phase-3 chokepoint contract (every step type calls `Inject*`, not `Click` directly). Locked rejected by D-08. |
| Whole-duration `Sleep <ms>` for ACT-05 | One blocking `Sleep ms` call | Blocks `State.Abort` polling for the whole duration → SC-2/SC-3 fail. Locked rejected by D-05. |
| Chunked SendText for mid-string abort | Split `text` into N short SendText calls with abort polls between | Would change Phase-3 chokepoint contract (each `InjectText` is one atomic batch per MS Remarks); Phase 4 explicitly accepts "between steps" granularity (D-07 ≤25 ms) and rejects mid-string. Locked rejected by D-11. |
| Default inter-step gap | Add a small `Sleep` after every step | Determinism > convenience (CLAUDE.md reliability rule). Authors add explicit `wait` step. Locked rejected by D-14. |

**Installation:** No new install. Phase 4 ships entirely as edits to
`src/WinMouse.ahk`, `scripts/check-foundation.sh`, and
`docs/PHASE2-TEST-PROTOCOL.md`.

**Version verification:** Not applicable — no new packages. AHK 2.0.26
and cJson 2.1.0 pins are already gate-anchored (check 1 enforces cJson
2.1.0).

## Architecture Patterns

### Recommended Code Structure

Phase 4 adds two clusters inside the EXISTING `src/WinMouse.ahk`:

**Cluster A — inside `RegisterTriggers()` (line 558-630), BEFORE the
`Hotkey onHk, TriggerHandler, "I1"` call at line 613:**

```ahk
; Phase 4 (D-16): step-shape validation extends the existing
; Phase-2.1 per-binding try/catch. ValueError flows to the
; EXISTING line-631 catch -> bad .= -> EXISTING aggregated MsgBox.
; Backward-compatible: a binding without "steps" is valid + runs
; zero steps.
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

`ValidateStep` is a new helper function adjacent to `ClassifyAndValidate`
(no new `#Include`, no new file). It switches on `step["type"]` and
applies the D-03 per-type field probes. Suggested name set:
`ValidateStep`, optionally split into `ValidateClickStep` /
`ValidateTypeStep` / `ValidateWaitStep` private helpers — discretion.

**Cluster B — inside `WorkerTick()` (line 723-753), REPLACING the loop
body at lines 735-744 ONLY:**

```ahk
; Lines 731-752 try/finally skeleton: BYTE-PRESERVED (D-13).
; The try-body (was: loop 20 { if abort break; Sleep 50 }) is replaced
; with the production step dispatcher.
try {
    binding := TriggerIndex.Has(job) ? TriggerIndex[job] : 0
    if !(binding is Map && binding.Has("steps")
            && binding["steps"] is Array)
        return  ; defensive (load-validated; zero-steps legacy bindings)
    for step in binding["steps"] {
        if (State.Abort)
            break                     ; pre-step abort gate (D-12, SC-3)
        DispatchStep(step)
    }
} finally {
    ; UNCHANGED Phase-2/3 contract (D-13). Do NOT touch.
    ReleaseHeldModifiers_Stub()
    State.Running := false
}
```

`DispatchStep(step)` is a new top-level function defined ABOVE
`WorkerTick` (or below — discretion) inside the Phase-2 region (NOT
inside the Phase-3 region — the Phase-3 region is the leaf chokepoint
RESEARCH NOTE C; Phase 4 consumers live above it). It switches on
`step["type"]`:

```ahk
DispatchStep(step) {
    switch step["type"] {
        case "click":  DispatchClick(step)
        case "type":   InjectText(step["text"])
        case "wait":   DispatchWait(step["ms"])
        ; (Unreachable: load-validated. Defensive log path = D-17.)
    }
}

DispatchClick(step) {
    InjectMouseMove(step["x"], step["y"])
    InjectMouseButton(MouseBtnName(step["button"])
        , step["count"] == 2 ? "Double" : "Click")
}

DispatchWait(ms) {
    global State
    target := A_TickCount + ms
    loop {
        if (State.Abort)
            break
        remaining := target - A_TickCount
        if (remaining <= 0)
            break
        Sleep(remaining < 10 ? remaining : 10)
    }
}

MouseBtnName(s) =>
    s == "right"  ? "Right"
  : s == "middle" ? "Middle"
                  : "Left"
```

### Pattern 1: Pre-Step Abort Gate (D-12)

**What:** Check `State.Abort` exactly ONCE before each step, NOT inside
each `Inject*`.
**When to use:** Top of the `for step in steps` body.
**Why:** Each `Inject*` is one atomic SendInput batch (MS Remarks —
verified). Intra-call atomicity makes the call abort-safe. The polling
boundary is between calls. This is the Phase-3 region comment at
`src/WinMouse.ahk:840` ("the worker polls `State.Abort` BETWEEN
`Inject*` calls") cashed in.
**Source:** `src/WinMouse.ahk:840` (Phase-3 INJECTOR DISCIPLINE comment)
+ MS Learn SendInput Remarks. **[VERIFIED]**

### Pattern 2: Deadline + Chunked Sleep (D-05/06/07)

**What:** `A_TickCount`-anchored deadline, `Sleep(remaining < 10 ?
remaining : 10)` chunks, `State.Abort` poll every chunk.
**When to use:** ACT-05 wait step ONLY. NOT in click/type steps.
**Source:** AHK v2 docs (A_TickCount semantics — monotonic ms since
boot, 49.7-day wrap; Sleep semantics — Sleep 0 yields, longer values
are approximate). **[VERIFIED: WebSearch quoting AHK v2 docs]**

```ahk
target := A_TickCount + step["ms"]
loop {
    if (State.Abort)
        break                          ; SC-2: panic during wait
    remaining := target - A_TickCount
    if (remaining <= 0)
        break                          ; deadline reached
    Sleep(remaining < 10 ? remaining : 10)
                                       ; 10 ms = 100 Hz abort poll (D-06)
}
```

**Edge cases the code MUST handle correctly:**
- `step["ms"] == 0` — `target == A_TickCount`; first `remaining` ≤ 0;
  loop exits in one iteration without sleeping. Valid per D-03.
- `step["ms"]` very large (e.g. 600000 = 10 min) — chunked at 10 ms;
  abort polled 60,000 times. CPU cost is negligible (`Sleep 10` parks
  the timer slot, not a busy loop).
- 49.7-day `A_TickCount` wrap — not a concern: WinMouse is a continuously
  running tool but `target - A_TickCount` is signed-int arithmetic
  that wraps consistently (AHK v2 Integer is 64-bit; `A_TickCount` is
  reported as the documented value). **[ASSUMED: 64-bit Integer
  arithmetic over `A_TickCount` — verification via on-target only;
  Phase 4 does NOT need to handle 49.7-day wrap to ship since waits
  are bounded by reasonable QA-step values.]**

### Pattern 3: Pre-Hotkey Step Validation (D-16)

**What:** Validate every step's shape during `RegisterTriggers`, BEFORE
the `Hotkey()` call. A binding with a malformed step is NEVER
registered as a hotkey.
**When to use:** Inside the existing per-binding `try` (line 558),
after `ClassifyAndValidate(b, nm)` returns and BEFORE `Hotkey onHk,
TriggerHandler, "I1"` at line 613.
**Why:** Mirrors the Phase-2.1 invariant ("a non-conforming binding is
NEVER registered and can never swallow a key from the focused app" —
`src/WinMouse.ahk:447-449` comment block). The existing catch at line
631 aggregates the diagnostic; the existing MsgBox at line 635 surfaces
it ONCE off-hook. Phase 4 adds no new error surface.
**Source:** `src/WinMouse.ahk:545-639` (RegisterTriggers per-binding try/
catch + bad accumulation + MsgBox aggregation). **[VERIFIED]**

### Anti-Patterns to Avoid

- **Whole-duration `Sleep <ms>` for ACT-05:** blocks `State.Abort` polling.
  D-05 forbids.
- **Calling `SendInput`/`Send`/`Click` directly from Phase 4 dispatcher:**
  bypasses the Phase-3 chokepoint. Always go through `Inject*`.
- **Mutating `Cfg.bindings` or `binding["steps"]` during validation or
  dispatch:** breaks the WR-02 corrupt-preserve stance. Validators must
  THROW on bad shape, not coerce.
- **Adding a default inter-step gap:** D-14 explicitly rejects. Authors
  add `wait` steps.
- **Polling `State.Abort` inside an `Inject*` call:** intra-call atomic
  per MS Remarks — there is no "inside" to poll. Adds confusion only.
- **Mid-string `InjectText` chunking:** D-11 explicitly rejects; would
  change the Phase-3 chokepoint contract.
- **Modifying lines 731-733 or 745-752 of `WorkerTick`:** D-13
  byte-preserve. Phase 4 replaces ONLY lines 735-744 (the loop body
  inside the `try`).
- **Modifying any line in Phase-1 region (1-295):** check 25 md5 freeze.
- **Adding any forbidden token (`Sleep`/`Send`/`MsgBox`/`FileRead`/
  `FileOpen`/`FileAppend`/`JSON.`/`KeyWait`) inside `TriggerHandler` /
  `TriggerUpHandler` / `PanicHandler` body:** check 17/25 forbid; the
  worker discipline does NOT apply to off-hook code.
- **Adding a new `#Include`:** check 30 forbids (`inc_count ==
  cjson_inc && cjson_inc >= 1`).
- **Editing `build.bat`:** check 30 forbids Phase-N tokens in build.bat.

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---------|-------------|-------------|-----|
| Mouse click at coordinates | Custom `DllCall("SendInput", ..., MOUSEINPUT)` | `InjectMouseMove(x, y)` + `InjectMouseButton(btn, action)` | Phase-3 chokepoint already does this with `SendMode "Input"`. Locked stable API. **[VERIFIED: src/WinMouse.ahk:933-967, :974-977]** |
| Type a text string | Build keystroke-by-keystroke SendInput | `InjectText(text)` (SendText backend) | SendText interprets characters literally + handles all chars without dead-key/chord pitfalls. **[VERIFIED: src/WinMouse.ahk:918-921 + AHK v2 SendText docs]** |
| Modifier release on abort | Add modifier-up emission inside Phase 4 worker | `ReleaseHeldModifiers()` (Phase-3 finally hook point) | Phase 3 finished this in `src/WinMouse.ahk:992-1001`. Phase 4 inherits via the existing `WorkerTick` `finally` call to `ReleaseHeldModifiers_Stub()`. **[VERIFIED]** |
| Interruptible wait | `KeyWait`, separate worker thread, polled `OnMessage` | `loop { if (State.Abort) break; Sleep(...) }` (D-05) | Worker pseudo-thread is already a `SetTimer` cooperative — no preemption needed; simple deadline loop is the canonical idiomatic AHK v2 pattern. **[VERIFIED: AHK v2 Sleep docs — Sleep > 0 + cooperative tick]** |
| Per-binding error surfacing | Add a Phase-4 MsgBox path | Reuse `RegisterTriggers` `bad .=` aggregation | Same diagnostic UX, same aggregation point, same line 635 MsgBox. No new surface = no new test burden. **[VERIFIED: src/WinMouse.ahk:631-638]** |
| Hotkey-to-binding lookup | New global Map | `TriggerIndex` (Phase 2.1) | Already populated at lines 615 + 629. O(1). **[VERIFIED]** |
| Run-once / single-flight | Add a new flag in Phase 4 | `State.Pressed` (up-edge guard) + `State.Running` (worker gate) | Both already wired by Phase 2/2.1. Phase 4 inherits SC-1 for free via the `try { ... } finally { State.Running := false }` block. **[VERIFIED: src/WinMouse.ahk:336-356 + :725-727]** |
| Panic detection | New PanicHandler | `PanicHandler` (line 700-705) already sets `State.Abort := true` synchronously inside the hook | Phase-2 lockedwork. **[VERIFIED]** |

**Key insight:** Phase 4 is mostly a *consumer* of in-tree primitives.
Every "Don't Hand-Roll" row points to code already in `src/WinMouse.ahk`
that the static gate already enforces. The new code is the validator
(~30-50 lines) + the dispatcher (~30-50 lines) + checks 31-N (~150
lines of Bash) + SC-8 a-d prose (~80 lines of Markdown). Total
greenfield surface area is small.

## Common Pitfalls

### Pitfall 1: Accidentally Polling Inside an `Inject*` Call

**What goes wrong:** Engineer adds `if (State.Abort) break` inside the
two-call click sequence (between `InjectMouseMove` and `InjectMouseButton`).
**Why it happens:** "More poll points must be safer." The reasoning
collapses on examination: each `Inject*` is one atomic SendInput batch
(MS Remarks — verified); a panic between the move and the button is
already harmless (leaves the cursor at the target without clicking
— D-08). An extra poll buys nothing but a stricter abort window
expectation that the operator protocol doesn't promise.
**How to avoid:** Follow D-08 verbatim. One pre-step poll per step;
that's the SC-3 ≤25 ms guarantee.
**Warning signs:** Worker code contains two `if (State.Abort)` checks
within one step type body.

### Pitfall 2: Sleeping the Whole Wait Duration

**What goes wrong:** `wait` step implemented as `Sleep step["ms"]` (the
naive direct translation).
**Why it happens:** Sleep is "the obvious primitive." A 5000 ms wait
becomes one blocking call → SC-2/SC-3 fail (panic during a long wait
takes up to 5000 ms to honor — operator SC-8b would catch this at the
≤50 ms threshold).
**How to avoid:** D-05 chunked loop, every implementation.
**Warning signs:** `Sleep step["ms"]` appears anywhere in the worker;
the wait step has no `loop` keyword; the wait step has no `State.Abort`
read.

### Pitfall 3: Indexing a Missing Key on a Map

**What goes wrong:** Worker reads `step["x"]` for a `wait` step (no `x`
key) → AHK v2 throws `UnsetItemError` "Item has no value" → worker
`finally` runs → but `State.Running` clears only after the throw
propagates → the throw IS caught (since it's inside the `try`) → SO
the `finally` runs cleanly. **Net behavior is correct**, but the
operator sees no diagnostic and the panic-mid-buggy-step latency is
the same as a clean step.
**Why it happens:** AHK v2 Map throws on missing key access (verified
via search — Map.Has returns false; bare index throws). The Phase-2.1
WR-02 corrupt-preserve pattern *probes* with `.Has()` before indexing
for exactly this reason (see `src/WinMouse.ahk:582-583`,
`:593`).
**How to avoid:** Load-time validation (D-16) guarantees every
type-required field is present. The worker can trust the shape. A
defensive `if (step is Map && step.Has("type"))` guard (D-17) is
acceptable belt-and-braces but should never fire.
**Warning signs:** A worker step access like `step["x"]` *without* a
preceding `.Has("x")` check OR a load-time validator that asserts
`step["x"] is Integer`.

### Pitfall 4: `IsInteger(value)` vs `value is Integer`

**What goes wrong:** Engineer uses `IsInteger(step["x"])` to validate
the `click` step's `x` coordinate. `IsInteger` accepts the *string*
`"42"` (returns true) because the function's contract is "can this value
be used as an integer?" — including numeric strings. cJson encodes a
JSON number as a true AHK `Integer` (per `lib/cJson.ahk` MCode loads
path — confirmed via the 2.1.0 README and the vendored header at
`lib/cJson.ahk:42-99`), so a *hand-edited* `"x": "100"` (string, not
number) would slip through `IsInteger` and reach the worker.
**Why it happens:** `IsInteger` is in AHK's Is Functions list; the `is`
operator is a separate language feature. Both look right at a glance.
**How to avoid:** Use the `is Integer` operator (class instance check)
in the validator, NOT the `IsInteger` function. `step["x"] is Integer`
is true only when cJson decoded it as a JSON number. `step["ms"] is
Integer && step["ms"] >= 0` is the verbatim D-03 wait probe.
**Warning signs:** `IsInteger`, `IsNumber`, or `IsFloat` appears in the
validator code. **[VERIFIED: WebSearch — autohotkey.com/docs/v2/lib/Is.htm
and Concepts.htm "is operator"]**

### Pitfall 5: Treating Static Green as the Phase Gate

**What goes wrong:** Plan 04-03 lands, `scripts/check-foundation.sh`
exits 0 across all 30+N checks, and the team marks Phase 4 "done."
**Why it happens:** Three prior phases proved static green is necessary
but not sufficient (Phase 0/1/2/2.1/3 all have human_needed operator
UAT outstanding per STATE.md). The static gate substitutes for an
unavailable AHK linter on the Linux dev box; it cannot prove the wait
loop actually aborts within 50 ms on a real LTSB target.
**How to avoid:** Phase 4 behavioral truth is `human_needed` via
operator SC-8 a-d in `docs/PHASE2-TEST-PROTOCOL.md`. The Phase 4 plan
MUST surface this in its DoD (Plan 02-03 / 02.1-03 / 03-03 precedent).
**Warning signs:** Plan DoD claims "verified" without an operator
results template return; STATE.md "completed" without a Phase 4
HUMAN-UAT.md tracking entry.

### Pitfall 6: Forgetting the Lowercase-to-Title-Case Button Mapping (D-10)

**What goes wrong:** Worker passes `step["button"]` (lowercase "left")
directly to `InjectMouseButton(btn, action)`. AHK `Click "left Click"`
(lowercase) — AHK key names are case-insensitive (see
`src/WinMouse.ahk:432-437` for the existing `IsGeneralName` precedent
that ALREADY accepts `f1`/`F1`), so this likely Just Works at runtime.
But: the Phase-3 `InjectMouseButton` chokepoint at line 974 documents
`btn` ∈ "Left/Right/Middle" (title-case), so passing lowercase makes
the call NOT match the documented contract → a future code reviewer
"fixes" it inconsistently → drift.
**Why it happens:** Hand-editing a config naturally produces lowercase;
the chokepoint accepts both at the AHK level so the bug is silent
under static analysis.
**How to avoid:** D-10 mandates the explicit map (the `MouseBtnName(s)`
helper). Apply it once at the dispatcher; never pass raw user input to
`InjectMouseButton`. Validator (D-03) keeps the lowercase set on disk
("left"/"right"/"middle") — title-casing is dispatcher-only.
**Warning signs:** `InjectMouseButton(step["button"], ...)` (raw input)
anywhere in the worker.

### Pitfall 7: Re-Introducing a Forbidden Token Into a Hook Handler

**What goes wrong:** Phase 4 plan accidentally adds a forbidden token
(`Sleep`/`Send`/`MsgBox`/`FileRead`/`FileOpen`/`FileAppend`/`JSON.`/
`KeyWait`) into `TriggerHandler`, `TriggerUpHandler`, or `PanicHandler`.
The hook handler then takes more than `LowLevelHooksTimeout` ms and
Windows silently removes the hook (unqueryable — per Phase-2 RESEARCH
NOTE 3).
**Why it happens:** Phase 4 lives "near" the worker. A copy-paste while
editing the worker body lands a `Sleep` line in the wrong function.
**How to avoid:** Static gate checks 17 + 25 + 30 ALREADY guard the
3 hook handler bodies. Phase 4's wave-0 substrate plan should not
loosen these guards; the wave-2 finalize plan should re-run them with
the negative fixture discipline (Plan 02.1-03 / 03-03 precedent).
**Warning signs:** Plan 04-N diff touches any line between the
`TriggerHandler(` / `TriggerUpHandler(` / `PanicHandler(` function
headers and their closing `}`. Check 17/25/30 fail.

## Code Examples

Verified patterns from official sources.

### Example 1: Atomic SendInput Click via `Inject*` Primitives

```ahk
; Source: src/WinMouse.ahk:933-977 (Phase-3 chokepoint, already in-tree)
; ACT-01 click step in Phase 4:
InjectMouseMove(step["x"], step["y"])           ; one atomic SendInput batch
InjectMouseButton(MouseBtnName(step["button"])  ; one atomic SendInput batch
    , step["count"] == 2 ? "Double" : "Click")
; Per MS SendInput Remarks: "These events are not interspersed with
; other keyboard or mouse input events" -- intra-call atomic; the
; worker abort poll lives between the two calls (NOT here -- D-08).
```

### Example 2: Interruptible Wait (ACT-05) — D-05 Verbatim

```ahk
; Source: 04-CONTEXT.md D-05 + AHK v2 Sleep/A_TickCount docs (verified)
DispatchWait(ms) {
    global State
    target := A_TickCount + ms
    loop {
        if (State.Abort)
            break                              ; SC-2: panic during wait
        remaining := target - A_TickCount
        if (remaining <= 0)
            break
        Sleep(remaining < 10 ? remaining : 10) ; 100 Hz abort poll, clamped
    }
}
```

### Example 3: Step-Shape Validator (D-16) — Diff Sketch

```ahk
; Insertion point: src/WinMouse.ahk line ~605, AFTER ClassifyAndValidate
; returns and BEFORE line 613 `Hotkey onHk, TriggerHandler, "I1"`.
; The existing per-binding try/catch (line 558-633) catches the
; ValueError, accumulates into `bad`, and surfaces via the line-635
; MsgBox aggregation -- ZERO new error surface.

if (b.Has("steps")) {
    if !(b["steps"] is Array)
        throw ValueError("binding '" nm "': 'steps' must be a JSON array")
    idx := 0
    for s in b["steps"] {
        idx += 1
        ValidateStep(s, nm, idx)   ; throws ValueError on bad shape
    }
}

ValidateStep(step, nm, idx) {
    if !(step is Map)
        throw ValueError("binding '" nm "': step " idx " is not an object")
    if !(step.Has("type"))
        throw ValueError("binding '" nm "': step " idx " missing 'type'")
    t := step["type"]
    if !(t is String)
        throw ValueError("binding '" nm "': step " idx " 'type' is not a string")
    switch t {
        case "click":
            ValidateClickFields(step, nm, idx)
        case "type":
            if !(step.Has("text") && step["text"] is String)
                throw ValueError("binding '" nm "': step " idx
                    " (type) needs a 'text' string")
        case "wait":
            if !(step.Has("ms") && step["ms"] is Integer && step["ms"] >= 0)
                throw ValueError("binding '" nm "': step " idx
                    " (wait) needs an integer 'ms' >= 0")
        default:
            throw ValueError("binding '" nm "': step " idx
                " has unknown type '" t "' (v1 supports click/type/wait)")
    }
}

ValidateClickFields(step, nm, idx) {
    if !(step.Has("button") && step["button"] is String)
        throw ValueError("binding '" nm "': step " idx " (click) needs 'button' string")
    btn := step["button"]
    if !(btn == "left" || btn == "right" || btn == "middle")
        throw ValueError("binding '" nm "': step " idx " (click) button '"
            . btn . "' must be left/right/middle")
    if !(step.Has("count") && step["count"] is Integer
            && (step["count"] == 1 || step["count"] == 2))
        throw ValueError("binding '" nm "': step " idx " (click) count must be 1 or 2")
    if !(step.Has("x") && step["x"] is Integer)
        throw ValueError("binding '" nm "': step " idx " (click) needs integer 'x'")
    if !(step.Has("y") && step["y"] is Integer)
        throw ValueError("binding '" nm "': step " idx " (click) needs integer 'y'")
}
```

### Example 4: The WorkerTick Replacement (D-13)

```ahk
; Source: src/WinMouse.ahk:723-753 with lines 735-744 replaced
; Phase-2 try/finally skeleton BYTE-PRESERVED (D-13).
WorkerTick() {
    global State
    if (State.Running || !State.Job)
        return
    State.Running := true                   ; single-flight gate CLOSES  [LINE 727 — UNCHANGED]
    job := State.Job
    State.Job := 0
    State.Abort := false                    ; fresh run                  [LINE 730 — UNCHANGED]
    try {                                   ;                              [LINE 731 — UNCHANGED]
        ; --- Phase 4 replaces lines 735-744 ONLY ---
        binding := TriggerIndex.Has(job) ? TriggerIndex[job] : 0
        if !(binding is Map && binding.Has("steps")
                && binding["steps"] is Array)
            return  ; defensive (load-validated); zero-step legacy bindings ok
        for step in binding["steps"] {
            if (State.Abort)
                break                     ; pre-step abort gate (D-12, SC-3)
            DispatchStep(step)
        }
        ; --- end Phase 4 replacement ---
    } finally {                             ;                              [LINE 745 — UNCHANGED]
        ReleaseHeldModifiers_Stub()         ;                              [LINE 750 — UNCHANGED]
        State.Running := false              ; single-flight gate OPENS    [LINE 751 — UNCHANGED]
    }                                       ;                              [LINE 752 — UNCHANGED]
}                                           ;                              [LINE 753 — UNCHANGED]
```

The `return` inside the `try` is safe: AHK v2's `try { ... } finally
{ ... }` runs the `finally` on any control flow exiting the `try`,
including `return`. State.Running is cleared, ReleaseHeldModifiers is
called. **[VERIFIED: AHK v2 try/catch/finally semantics — `finally`
runs on return/throw/break.]**

## State of the Art

| Old Approach | Current Approach | When Changed | Impact |
|--------------|------------------|--------------|--------|
| Phase-2 stub loop (`loop 20 { if abort break; Sleep 50 }`) at lines 735-744 | Step dispatcher reading `TriggerIndex[State.Job]["steps"]` and calling `Inject*` | Phase 4 (this phase) | Production step execution arrives; SC-3 abort window tightens 50 ms → 10 ms (5×); 4 user-facing requirements (ACT-01, ACT-03, ACT-05) become deliverable |
| `Sleep 50` polling cadence | `Sleep(remaining < 10 ? remaining : 10)` with `A_TickCount` deadline | Phase 4 D-06 | 100 Hz `State.Abort` poll well below human perception; chunked sleep yields cleanly between checks |
| `ReleaseHeldModifiers_Stub` (Phase 2 empty body) | `ReleaseHeldModifiers_Stub` delegates to real `ReleaseHeldModifiers()` in Phase-3 region | Phase 3 (Plan 03-02) | Phase 4 inherits SC-4 "no stuck modifiers" for free via the unchanged `finally` |
| `Cfg.bindings` flat-shape binding (mod, key, name) | Forward-compatible superset: optional `steps[]` ordered list with discriminated-union step entries | Phase 4 D-01 | Phase 5 extends with `{"type":"image",...}`; Phase 6 step builder reads/writes the same Map shape |

**Deprecated/outdated:**
- Phase-2 stub's `loop 20 { ... Sleep 50 }` — replaced by Phase 4.
- The 50 ms abort window — replaced by D-07's ≤25 ms (between steps)
  / ≤50 ms (inside wait) thresholds.
- Empty `ReleaseHeldModifiers_Stub` body — already replaced in Phase 3.

## Assumptions Log

| # | Claim | Section | Risk if Wrong |
|---|-------|---------|---------------|
| A1 | 49.7-day `A_TickCount` wrap is non-blocking for ACT-05 because waits are bounded to reasonable QA-step durations and `target - A_TickCount` is signed 64-bit arithmetic that wraps consistently | §Architecture Patterns Pattern 2, edge cases | LOW — a wait crossing the wrap would compute a wildly-negative `remaining` and break the loop immediately; the only visible effect is a wait that "ends early" on a system uptime > 49.7 days. Operator SC-8b at 5000 ms cannot detect this. If a future feature wants minutes-long waits the worker should switch to `DllCall("GetTickCount64", "Int64")`. Not a Phase-4 blocker. **[ASSUMED]** |
| A2 | `Sleep 10` parks the cooperative timer slot (not a busy loop) and does not measurably impact background CPU | §Pitfall 2, Pattern 2 | LOW — AHK v2 Sleep is a documented OS-thread-sleep wrapper; "delay of 0" is the only documented yield-but-not-block variant. A 10 ms minimum sleep is standard. Operator soak (SC-5) would surface a regression. **[ASSUMED — based on AHK v2 Sleep semantics + Windows scheduler Quantum]** |
| A3 | cJson 2.1.0 Dist actually decodes JSON integers to AHK `Integer` and JSON arrays to AHK `Array` (NOT a custom subclass that would fail `is Integer` / `is Array`) | §Standard Stack cJson row, D-04 | LOW — confirmed via `lib/cJson.ahk:42-99` header + the C-MCode bridge being the v2.1.0 Dist build (NOT Src+MCL). cJson README explicitly documents this mapping. Phase 1 RESEARCH NOTE 3 vendored this exact release. **[ASSUMED on cJson README; corroborated by file inspection.]** |

**Total `[ASSUMED]` claims:** 3, all LOW-risk and bounded by operator
SC-8 / SC-5 soak / Phase 4 falls back to a documented fix path.

## Open Questions (RESOLVED)

> All three questions below have explicit **Recommendation:** clauses
> that were carried into CONTEXT.md decisions and implemented in Plan
> 04-02. Listed here for traceability; the substantive resolution lives
> in CONTEXT.md (D-17, D-09, ValidateStep ms bound) and Plan 04-02
> source.

1. **RESOLVED — Should the worker-time anomaly (D-17) MsgBox-warn the operator
   OR silently set `State.Abort := true` and rely on the load-time
   validator's diagnostic to point at the misshaped step?**
   - What we know: D-17 says "worker itself never blocks on a MsgBox";
     "a modal during a panic would race the abort." The load-time
     validator (D-16) already names the binding + step index + reason
     and aggregates into the line-635 MsgBox. So a worker-time anomaly
     is "shouldn't happen — but if it does, we still need a trail."
   - What's unclear: where the trail goes. Options: (a) silent
     `State.Abort := true` + nothing else (relies on operator noticing
     the partial sequence + checking the load-time MsgBox text);
     (b) a one-shot console log via `FileAppend` to a log file
     (would need to be in `A_ScriptDir` per Phase 1; not currently
     wired); (c) a deferred MsgBox via `SetTimer(..., -1)` (off-hook
     queued, but races a fresh panic).
   - Recommendation: **option (a) — silent self-abort + rely on the
     load-time MsgBox that the bad shape should have already produced.**
     Per-step failure reporting UX (STEP-04) is explicitly Phase 5, so
     a richer trail is out of scope. Plan 04-02 documents the silent
     fallback as defensive; if a real anomaly is observed during
     operator UAT, Phase 5 STEP-04 design will replace it with a
     proper failure UI.

2. **RESOLVED — Should `step["count"]` accept the case where it's absent and
   default to 1, OR strictly require it?**
   - What we know: D-03 says `count ∈ {1,2}`. D-09 says `count == 2`
     → Double, else Click. Implicit "else" includes "absent" which
     would default to 1.
   - What's unclear: D-03 is silent on the "absent" case for `count`
     specifically.
   - Recommendation: **strict — require `count` present and ∈ {1,2}.**
     Consistency with `button` / `x` / `y` (all strict per D-03). Hand-
     editing a config file is the only authoring path in Phase 4 (no UI
     until Phase 6) — a strict schema gives a precise diagnostic. Phase 6
     UI can default to 1 in the JSON it writes.

3. **RESOLVED — Should the `wait` step's `ms` field have a documented upper bound?**
   - What we know: D-03 says `ms ≥ 0`. No upper bound.
   - What's unclear: A 24-hour wait (86,400,000 ms) is technically
     valid per D-03 but never sensible for QA. Lock UI in Phase 6 will
     constrain; v1 hand-editing could put a typo `ms: 5000000` (5000s)
     hard to abort with panic if you forget you set it.
   - Recommendation: **NO upper bound in Phase 4 validator.** The
     panic key + 50 ms abort window covers operator escape. Phase 6
     UI will impose a sane upper bound at the authoring layer.

## Environment Availability

| Dependency | Required By | Available | Version | Fallback |
|------------|------------|-----------|---------|----------|
| AutoHotkey v2 runtime | Building/running WinMouse.exe on the LTSB target | ✗ (dev box is Linux) | — | Operator builds on Windows build-box per docs/PHASE2-TEST-PROTOCOL.md "Build" section; Linux side ships source + checks only |
| Bash + standard POSIX tools (`grep`, `awk`, `sed`, `md5sum`) | `scripts/check-foundation.sh` static gate | ✓ | bash 5+ | — |
| Wine | Hypothetical AHK-on-Linux validation | ✗ | — | Not viable per CONTEXT.md "Linux dev box: NO AHK, NO Wine"; static gate + operator protocol substitutes |
| Windows 10 Enterprise 2016 LTSB (build 14393) | Operator SC-8 a-d behavioral truth | n/a on dev | n/a | Operator runs on real target per PHASE2-TEST-PROTOCOL.md (human_needed model) |
| cJson 2.1.0 Dist `lib/cJson.ahk` | JSON parse (D-04) | ✓ | 2.1.0-git-built | — (vendored Phase 1, check 1 enforces) |
| Phase-3 `Inject*` primitives | Step dispatch (D-08/10/11) | ✓ | In-tree | — (Phase-3 finalize Plan 03-03) |

**Missing dependencies with no fallback:**
- None blocking on the Linux dev box. Phase 4 ships entirely as source
  + Bash checks + Markdown prose; the dev box has all needed tooling.

**Missing dependencies with fallback:**
- AHK + Wine: missing by design (CONTEXT.md "Linux dev box" entry +
  STATE.md Phase 0/1/2/2.1/3 precedent). Substituted by static gate
  + operator protocol (human_needed). Phase 4 follows the precedent
  verbatim — no new dependency required.

## Validation Architecture

### Test Framework

| Property | Value |
|----------|-------|
| Framework | Static-gate (`scripts/check-foundation.sh`, Bash 5+ + grep/awk/sed/md5sum) + Operator on-target protocol (`docs/PHASE2-TEST-PROTOCOL.md` SC-8 a-d, human_needed). There is NO unit/integration test framework — the Linux dev box has neither AHK nor Wine, so behavioral truth lives in the operator protocol per Phase 0/1/2/2.1/3 precedent. |
| Config file | `scripts/check-foundation.sh` (the static-gate "config" IS the script — 30 checks today, Phase 4 adds N additional) |
| Quick run command | `bash scripts/check-foundation.sh` (~150 ms on the dev box; runs every commit) |
| Full suite command | `bash scripts/check-foundation.sh` + return-of-filled-results-template from operator on the LTSB target per `docs/PHASE2-TEST-PROTOCOL.md` |
| Phase-4 gate | static gate green (checks 1-30+N PASS) AND operator returns SC-8 a-d filled (human_needed). Static green is explicitly NOT the gate — see Pitfall 5. |

### Phase Requirements → Test Map

| Req ID | Behavior | Test Type | Automated Command | File Exists? |
|--------|----------|-----------|-------------------|--------------|
| ACT-01 | Mouse click (left/right/double) at a screen coordinate | static (source-shape: `DispatchStep` switches on `"click"` and calls `InjectMouseMove` + `InjectMouseButton`); behavioral (cursor lands at coord + click registers in Notepad) | `bash scripts/check-foundation.sh` (check 31+: dispatcher contains the two-call sequence) + operator SC-8a | ⚠ static check needs Wave-0 add (Plan 04-01); operator SC-8a needs Wave-0 prose add (Plan 04-01) |
| ACT-03 | Type a text string | static (source-shape: `DispatchStep` calls `InjectText` on `"type"`); behavioral (text appears in Notepad) | `bash scripts/check-foundation.sh` (check 32+) + operator SC-8a (multi-step binding includes the type step) | ⚠ static check needs Wave-0 add (Plan 04-01); operator SC-8a needs Wave-0 prose add (Plan 04-01) |
| ACT-05 | Wait/delay for configurable ms; panic responsive during wait | static (source-shape: `DispatchWait` has `A_TickCount` deadline + `Sleep(remaining < 10 ? remaining : 10)` + `if (State.Abort) break`); behavioral (panic during `ms: 5000` aborts within 50 ms) | `bash scripts/check-foundation.sh` (check 33+) + operator SC-8b | ⚠ static check needs Wave-0 add (Plan 04-01); operator SC-8b needs Wave-0 prose add (Plan 04-01) |
| SC-1 (ordered exactly-once) | 4-step binding executes once top-to-bottom; no stuck mods; single-flight clears | static (source-shape: `for step in binding["steps"]`; `try/finally` skeleton byte-stable); behavioral (operator runs the 4-step binding and observes the artefact order) | `bash scripts/check-foundation.sh` (check 34+) + operator SC-8a | ⚠ static add (Plan 04-01); operator add (Plan 04-01) |
| SC-2 / SC-3 wait abort | Panic during 5000 ms wait aborts ≤50 ms; cursor/mods clean | (covered by ACT-05 above) | (covered by ACT-05 above) | (covered by ACT-05 above) |
| SC-3 click-loop abort | Panic during 20-click tight loop aborts ≤25 ms; next trigger fires | static (source-shape: `if (State.Abort) break` precedes each `DispatchStep`); behavioral (operator presses panic + verifies single-flight clears) | `bash scripts/check-foundation.sh` (check 35+) + operator SC-8c | ⚠ static add (Plan 04-01); operator add (Plan 04-01) |
| SC-4 no-stuck-mods/single-flight | After abort: no stuck modifiers + next trigger works | INHERITED from Phase 2/3 — `finally { ReleaseHeldModifiers_Stub(); State.Running := false }` is byte-preserved (D-13). Operator SC-8a/b/c each verify "next trigger works" as part of their pass criteria. | (no new check beyond regression — see SC-8 d below) + operator SC-8a/b/c re-verify | inherited via Phase-2/3 checks (16, 17, 25, 28, 30) |
| Step-shape rejection (D-16) | Malformed step → binding skipped + aggregated MsgBox names binding + step index + reason | static (source-shape: `ValidateStep` exists; `throw ValueError("binding '" nm "': step " idx`); behavioral (operator places malformed-step config; restarts; observes MsgBox; verifies valid bindings still fire) | `bash scripts/check-foundation.sh` (check 36+) + operator SC-8d | ⚠ static add (Plan 04-01); operator add (Plan 04-01) |
| Phase-1/2/2.1/3 regression | md5 freeze (lines 1-295), token-clean handlers, "I1" InputLevel on every Hotkey() site, MouseMove primary, no raw DllCall keyboard | static (re-run checks 17, 25, 27, 28, 29, 30 unchanged + a new defence-in-depth Phase-4 check that confirms lines 731-733 + 745-752 of WorkerTick are byte-stable) | `bash scripts/check-foundation.sh` (checks 17/25/27/28/29/30 unchanged + check 37+ for the new D-13 byte-stable region) | check 37+ needs Wave-0 add (Plan 04-01) |

### Sampling Rate

- **Per task commit:** `bash scripts/check-foundation.sh` (must exit 0)
- **Per wave merge:** `bash scripts/check-foundation.sh` (must exit 0
  with PASS-count growing — `fails=0`, `expected_red=0` finalized
  after Plan 04-03)
- **Phase gate:** static gate green PLUS operator SC-8 a-d filled results
  template returned (human_needed; static green is NOT the gate).

### Wave 0 Gaps

- [ ] `scripts/check-foundation.sh` checks ≥31 (Plan 04-01 substrate
      adds them as EXPECTED-RED via `p4_red`, Plan 04-03 finalize flips
      to `fail()` + REMOVES the `p4_red` mechanism — mirrors
      Plan-02-01 / 02.1-01 / 03-01 substrate → Plan-02-03 / 02.1-03 /
      03-03 finalize precedent). Suggested coverage (each anchored to
      EXECUTABLE AHK lines, never prose):
      - check 31: `DispatchStep` defined + switches on `step["type"]`
      - check 32: dispatcher contains both `InjectMouseMove(` and
        `InjectMouseButton(` calls in the click branch (D-08 two-call
        invariant)
      - check 33: dispatcher contains `InjectText(` in the type branch
      - check 34: wait branch contains `A_TickCount`, `Sleep(`, and
        `if (State.Abort)` — the D-05 chunked-loop signature
      - check 35: pre-step abort gate `if (State.Abort)` immediately
        precedes `DispatchStep(` (D-12)
      - check 36: `ValidateStep` defined + reachable from
        `RegisterTriggers` before the first `Hotkey()` call (D-16)
      - check 37: WorkerTick lines 727-733 + 745-752 byte-stable (D-13
        defence-in-depth — extract `WorkerTick` body via the check-17
        sanitize-then-grep awk, verify the loop body inside the `try`
        is the ONLY edited region)
      Discretion on exact check numbers + the existential / md5 / token-shape
      pattern per check (mirrors Plan-02-01 / 02.1-01 / 03-01).
- [ ] `docs/PHASE2-TEST-PROTOCOL.md` SC-8 a-d sections + a new
      RESULTS TEMPLATE block appended to the END of the existing
      template (Plan 03-01 "extend in place" precedent — see
      `docs/PHASE2-TEST-PROTOCOL.md:629-672` for the SC-7 in-place
      append shape). SC-1..SC-7 prose remains byte-stable (diff-confirm).
- [ ] No new test files. No new framework install. Phase 4 uses the
      existing Bash gate + the existing operator protocol document.

## Security Domain

| ASVS Category | Applies | Standard Control |
|---------------|---------|-----------------|
| V2 Authentication | no | WinMouse is a single-user portable utility; no authentication surface |
| V3 Session Management | no | No sessions |
| V4 Access Control | partial — UIPI is a permanent product boundary (PROJECT.md Constraints) | Documented architectural constraint, not a Phase-4 control point — Phase 4 inherits the `SendInput`-blocked-by-UIPI behavior unchanged |
| V5 Input Validation | yes | Step-shape load-time validation (D-16): every `binding.steps[]` entry probed by `ValidateStep` before Hotkey registration. Rejected via `throw ValueError` + existing `bad .=` aggregation + line-635 MsgBox. Untrusted-input philosophy: corrupt-preserve (WR-02) extends to steps. Hand-edited `winmouse.config.json` is the only authoring path in v1; the validator is the authoritative input boundary. |
| V6 Cryptography | no | No crypto in Phase 4 |
| V7 Error Handling | yes | Existing per-binding `try/catch` aggregation pattern reused (D-16). Worker-time anomaly (D-17) → silent self-abort via `State.Abort := true` + existing `finally` cleanup; no modal during a panic. |
| V8 Data Protection | no | No PII; configuration is operator-local hand-edited JSON |
| V12 File Resources | yes (inherited) | `winmouse.config.json` path is `A_ScriptDir`-anchored (Phase-1 check 6) — never `A_WorkingDir`. Atomic save via `MoveFileExW` (check 8). Phase 4 reads-only; does not write config. |
| V14 Configuration | yes | Single-file portable exe; no installer; no admin (CLAUDE.md mandate). Build pipeline (`build.bat`) byte-unchanged Phase 4 (check 30 forbids Phase-3 tokens; Phase 4 follows the same precedent). No new `#Include` (check 30). |

### Known Threat Patterns for AHK v2 portable utility

| Pattern | STRIDE | Standard Mitigation |
|---------|--------|---------------------|
| Hand-edited `winmouse.config.json` containing a malformed step (e.g. `{"type":"click","x":"100"}` with `x` as string not integer) | Tampering | Load-time validator (D-16) rejects via `step["x"] is Integer` probe; binding skipped; diagnostic in aggregated MsgBox |
| Hand-edited config with an unknown step `type` (forward-compat drift) | Tampering | D-02 rejects unknown types at load time with a diagnostic naming the unknown type ("v1 supports click/type/wait"); Phase 5 will accept `"image"` |
| Trigger fires while the focused app under test is a higher-integrity (admin) process — `SendInput` returns success but events do not arrive | Repudiation | Permanent UIPI architectural boundary (PROJECT.md Constraints, docs/PHASE0-FINDINGS.md). Phase 4 does not change this. Operator awareness via documentation. |
| Self-injection feedback loop (Phase-3 sentinel) — Phase 4's `Inject*` calls could fire the trigger that started the sequence | Spoofing | Phase-3 SendLevel 0 / per-hotkey "I1" InputLevel sentinel already closes this loop (Phase-3 SC-2 / check 27). Phase 4 inherits; does not alter |
| Stuck modifier after a panic mid-chord | Denial of Service (operator productivity) | Phase-3 `ReleaseHeldModifiers()` + `State.HeldMods` counter map already handles. Phase 4 inherits via the unchanged `WorkerTick` `finally` (D-13). SC-8c verifies on target |
| Worker-time anomaly (a load-validated step somehow has wrong shape at run-time) | Tampering / DoS | Defensive `if !(step is Map && step.Has("type"))` guard (D-17); on hit, set `State.Abort := true` internally; existing `finally` cleans up. No silent skip — "a wrong action is worse than no action" (CLAUDE.md). |
| Mid-string panic during a long `type` step | DoS (panic latency) | Accepted granularity: ≤25 ms BETWEEN steps (D-07). Mid-string abort is out of scope (D-11). Documented in SC-8 prose so operator expectation matches |

## Sources

### Primary (HIGH confidence)

- **MS Learn — SendInput function** (Remarks section):
  https://learn.microsoft.com/en-us/windows/win32/api/winuser/nf-winuser-sendinput
  — verified verbatim text "These events are not interspersed with
  other keyboard or mouse input events" + the UIPI failure mode.
  **[VERIFIED via WebFetch this session]**
- **`src/WinMouse.ahk` lines 295-1001** — read in full this session:
  Phase-2 State object (lines 336-356), `RegisterTriggers`
  (lines 545-639), `TriggerIndex` (line 356, populated at 615/629),
  `WorkerTick` stub (lines 723-753), `ReleaseHeldModifiers_Stub`
  (lines 759-766), Phase-3 region (lines 822-1001) incl. `InjectText`
  (918-921), `InjectMouseMove` (933-967), `InjectMouseButton`
  (974-977), `ReleaseHeldModifiers` (992-1001). **[VERIFIED via Read
  this session]**
- **`scripts/check-foundation.sh`** — read in full this session:
  finalize discipline at lines 27-43 + 56-81; check 17 / 25 / 27 / 28 /
  29 / 30 source-of-truth for the wave-deferral pattern, the
  byte-stable handler/md5 guards, and the build.bat invariant.
  **[VERIFIED via Read this session]**
- **`docs/PHASE2-TEST-PROTOCOL.md`** — read this session: SC-7 a-e
  section (lines 303-516) as the "extend in place" precedent template
  for SC-8 a-d; RESULTS TEMPLATE section (lines 546-672) as the append
  shape. **[VERIFIED via Bash grep + Read this session]**
- **`lib/cJson.ahk`** — header read this session (lines 1-99 + Load()
  at 437-456): provenance, 2.1.0 version pin, NOT the Src+MCL build,
  decoded shape via `ComValue(0x400C, pResult.Ptr)` → AHK native
  Map/Array/Integer/String/Float. **[VERIFIED via Bash head + sed]**
- **AHK v2 docs (via WebSearch quoting):** A_TickCount semantics
  (monotonic ms since system started, 49.7-day wrap); Sleep semantics
  (Sleep 0 yields, ≥1 is OS thread sleep approximation); SendText
  literal-interpretation behavior; `for` loop Array iteration order
  (ascending); `Map.Has` + `is Integer` operator semantics.
  **[VERIFIED via WebSearch this session]**

### Secondary (MEDIUM confidence)

- **Phase 4 CONTEXT.md** (`.planning/phases/04-sequence-engine/04-CONTEXT.md`)
  — 20 locked decisions D-01..D-20 read verbatim this session. Source
  of truth for the User Constraints section above.
- **Prior phase CONTEXTs** read this session: 02-CONTEXT.md (hook
  discipline, single-flight, worker contract); 02.1-CONTEXT.md
  (RegisterTriggers aggregation); 03-CONTEXT.md (Inject* chokepoints,
  ReleaseHeldModifiers, RESEARCH NOTE C stable API surface). All
  consistent with the source-of-truth file reads.

### Tertiary (LOW confidence)

- **cJson 2.1.0 decoded-type mapping** as an [ASSUMED]/A3 claim above
  is corroborated by the file header but a fully exhaustive
  fixture-based confirmation would need a Windows AHK runtime
  (unavailable on the dev box). The Phase-1 already-shipped LoadConfig
  path uses `Cfg.bindings` as an iterable Array of Map entries with
  string keys (see `src/WinMouse.ahk:557 for b in Cfg.bindings`) — so
  the assumption is reinforced by working production code at the same
  decode shape. **MEDIUM-leaning but flagged LOW out of conservatism.**

## Metadata

**Confidence breakdown:**
- Standard stack: HIGH — every required primitive is already in-tree
  (Phase 1/2/2.1/3), gate-anchored, and read in full this session.
  No new dependencies.
- Architecture: HIGH — three patterns (pre-step abort gate, chunked
  Sleep deadline, pre-Hotkey step validation) all have explicit code-
  level grounding in 04-CONTEXT.md (Specific Ideas section) + are
  one-line idiomatic AHK v2 constructions.
- Pitfalls: HIGH — seven pitfalls, six of them confirmed by the
  existing static gate's negative-guard semantics (anti-clobber, hook
  hygiene, no raw DllCall, no new #Include, byte-frozen Phase-1).
  Pitfall 3 (Map missing-key throw) and Pitfall 4 (`IsInteger` vs `is
  Integer`) are verified-by-search AHK v2 semantics. Pitfall 1
  (intra-call poll) and Pitfall 6 (lowercase/title-case mapping)
  derive from D-08 / D-10 and the chokepoint signature read at lines
  974-977.
- Validation Architecture: HIGH for static gate (`p4_red` substrate
  → finalize pattern is the third repetition of the Plan 02-01 /
  02.1-01 / 03-01 → Plan 02-03 / 02.1-03 / 03-03 cycle, all
  shipped); HIGH for operator protocol (SC-8 a-d a direct extension
  of the SC-7 a-e in-place precedent in `docs/PHASE2-TEST-PROTOCOL.md`).
  human_needed model unchanged from Phase 0/1/2/2.1/3.
- Open Questions: MEDIUM — three minor authoring-time choices
  (D-17 silent vs surface, strict-vs-default `count`, `ms` upper
  bound) all have recommended resolutions that the planner can adopt
  in Plan 04-02 without further user clarification.

**Research date:** 2026-05-21

**Valid until:** 2026-06-21 (30 days — AHK v2 is stable; Phase 4 is
internal to a locked architecture; no fast-moving external dependency).
Re-research only if Phase 3 region changes or AHK v2 ships a major
version bump.
