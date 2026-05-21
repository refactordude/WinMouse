---
status: issues_found
phase: 04
files_reviewed: 3
files_reviewed_list:
  - src/WinMouse.ahk
  - scripts/check-foundation.sh
  - docs/PHASE2-TEST-PROTOCOL.md
depth: standard
created: 2026-05-21
findings:
  critical: 0
  warning: 0
  info: 4
  total: 4
---

# Phase 04: Code Review Report

**Reviewed:** 2026-05-21
**Depth:** standard
**Files Reviewed:** 3
**Status:** issues_found (4 Info — no Critical, no Warning)

## Summary

Phase 4 (Sequence Engine) delivers a clean, defensible wiring layer between
the Phase-2 hook and the Phase-3 injector. The reviewer specifically
verified the Phase-4-scoped concerns enumerated in the phase context:

1. **Step-shape validator (ValidateStep / ValidateClickFields, lines 565-614)**
   correctly rejects every malformed shape from D-03 — `type` ∈ {click,type,wait},
   click requires `button` ∈ {left,right,middle} + `count` ∈ {1,2} + integer
   `x`/`y`, type requires string `text`, wait requires `ms is Integer && ms >= 0`.
   All rejections throw `ValueError` which is folded into the existing
   Phase-2.1 `bad .=` aggregation at line 719 — never a parallel error path.
2. **Dispatcher (DispatchStep, lines 965-971; DispatchClick, lines 973-984;
   DispatchWait, lines 986-1005)** — `switch step["type"]` correctly routes;
   click branch issues two separate calls (`InjectMouseMove` then
   `InjectMouseButton`) per D-08; type branch is the single `InjectText`
   call per D-11; wait branch uses the `A_TickCount` deadline + 10 ms
   chunked `Sleep()` + `State.Abort` poll per D-05.
3. **WorkerTick body replacement (lines 810-853)** — D-12 pre-step abort
   gate `if (State.Abort) { break }` immediately precedes every
   `DispatchStep(` call. `for step in binding["steps"]` iterates the Array
   top-to-bottom exactly once. D-17 defensive guard probes `binding is Map`
   and `binding["steps"] is Array` before iteration. The try/finally
   envelope is byte-stable (asserted by check 37).
4. **Phase-3 chokepoint reuse** — the dispatcher calls `Inject*` primitives
   only; no direct `Send`/`SendInput`/`Click`/`MouseMove` or raw `DllCall`.
   The commented MOUSEINPUT fallback inside `InjectMouseMove` is properly
   line-commented and does not become active.
5. **Static gate anchoring (checks 31-37)** — all seven new checks anchor
   to executable AHK tokens (function headers, `switch step["type"]`,
   `InjectMouseMove(step[…])`, `InjectText(step["text"])`, `A_TickCount`,
   `Sleep(`, `if (State.Abort)`, etc.) — none of them anchor to free
   prose, matching the Phase-0 anchoring lesson. The check-35 awk walks
   backward from each `DispatchStep(` call line, correctly skipping
   blank/comment lines, and finds the preceding `State.Abort` token.
6. **Operator protocol SC-8 a-d (PHASE2-TEST-PROTOCOL.md, lines 539-695)**
   — scenarios are clear, actionable, and the diagnostic example strings
   (`(click) needs integer 'x'`, `unknown type 'image'`, `(wait) needs an
   integer 'ms' >= 0`) match the source ValueError message format.

The four Info findings below are minor: a `switch` case-sensitivity
inconsistency, a redundant `global State` opportunity, a subjective
clarity nit on a comment, and a small protocol-vs-source wording delta.
None of them gate the phase; the source contract is met.

## Info

### IN-01: switch statement is case-insensitive but string equality is case-sensitive — inconsistent strictness

**File:** `src/WinMouse.ahk:573-591` (ValidateStep), `src/WinMouse.ahk:599`
(ValidateClickFields button check), `src/WinMouse.ahk:966-970` (DispatchStep)

**Issue:** AHK v2 `switch` defaults to case-INSENSITIVE comparison
(`CaseSense:=false`), while `==` is case-SENSITIVE for strings. The
validator uses both styles inconsistently:

- `switch t { case "click": ... }` at line 573 (and `switch step["type"]`
  at line 966) — case-INSENSITIVE: a JSON `"type":"Click"` would be
  accepted by the validator and dispatched correctly.
- `if !(btn == "left" || btn == "right" || btn == "middle")` at line
  599 — case-SENSITIVE: a JSON `"button":"Left"` would be REJECTED with
  the diagnostic.

This means hand-edited `"type":"Click"` is silently accepted but
hand-edited `"button":"Left"` is rejected — a surprising authoring
experience that contradicts the phase comment on line 1011 documenting
"Validator (D-03) keeps lowercase on disk".

**Impact:** Low — both `switch t` and the dispatcher's `switch
step["type"]` are case-insensitive in the same way, so behavior is
consistent end-to-end. The risk is that a future maintainer assumes the
validator enforces strict lowercase (per the dispatcher comment) and
hand-edits a `"type":"Click"` config expecting it to be rejected,
finding instead it silently dispatches. The asymmetry with the strict
`button == "left"` check makes the policy unclear.

**Fix:** Pick ONE policy and apply it consistently:

Option A — strict lowercase-on-disk (matches MouseBtnName comment):
```autohotkey
ValidateStep(step, nm, idx) {
    ...
    t := step["type"]
    if !(t is String)
        throw ValueError(...)
    ; Strict: case-sensitive string equality (mirrors button == "left").
    if !(t == "click" || t == "type" || t == "wait")
        throw ValueError("binding '" nm "': step " idx
            . " has unknown type '" t "' (v1 supports click/type/wait,"
            . " lowercase only)")
    switch t {
        case "click":  ValidateClickFields(step, nm, idx)
        ...
    }
}
```

Option B — relax `button` to match `type`'s tolerance:
```autohotkey
btn := StrLower(step["button"])
if !(btn == "left" || btn == "right" || btn == "middle")
    throw ValueError(...)
```

Option A is more defensible (strict input is harder to typo into
silent acceptance). Either way, document the chosen policy in the
ValidateStep block comment so the dispatcher comment on line 1011
matches the validator behavior.

---

### IN-02: DispatchClick / DispatchStep do not declare `global State` despite indirect dependency

**File:** `src/WinMouse.ahk:965-984`

**Issue:** `DispatchStep` and `DispatchClick` don't declare `global
State`. They don't directly reference `State`, so AHK v2's local-by-
default scoping is correct here — but `DispatchWait` (line 995)
correctly declares `global State` because it polls `State.Abort`. The
intra-step abort gate is documented (D-12) as living in `WorkerTick`,
not in `DispatchStep` itself (Pitfall 1 from 04-RESEARCH.md). So this
is intentional, but a reader scanning the dispatcher cluster might
wonder why one of three sibling functions declares `global State` and
the others don't.

**Impact:** Very low — purely a readability concern. The code is correct.

**Fix:** Add a one-line comment at the top of `DispatchStep` and
`DispatchClick` explicitly noting that `State` is intentionally NOT
touched here (the abort poll is in WorkerTick, intra-step would buy
nothing per D-08/Pitfall 1):

```autohotkey
DispatchStep(step) {
    ; D-12 intentional: NO State.Abort poll here -- the abort gate
    ; lives in the WorkerTick for-loop BEFORE this call (Pitfall 1).
    switch step["type"] {
        ...
    }
}
```

---

### IN-03: Comment on line 850 references "stub" but the body has been replaced

**File:** `src/WinMouse.ahk:846-852`

**Issue:** The `finally` block comment at lines 846-849 still describes
the Phase-2 stub behavior:

```
; CONTRACT (Phase 2 DEFINES, Phase 3 IMPLEMENTS): on abort OR normal
; end, every modifier the injector pressed is released here so no
; Ctrl/Alt/Shift is left stuck. The stub exposes this hook point;
; no real release yet (Phase 3 injector fills it).
```

By Phase 4 review time, Phase 3 HAS filled it (per RESEARCH NOTE D:
the call site `ReleaseHeldModifiers_Stub()` byte-stable, body
delegates to real `ReleaseHeldModifiers()` at line 1188). The line
"no real release yet" is stale — there IS a real release now via the
`_Stub()` -> `ReleaseHeldModifiers()` delegation.

**Impact:** Very low — the call site is correct (line 850); only the
explanatory comment is out of date. A maintainer reading just the
comment might think modifier release is still TODO.

**Fix:** Update the comment to reflect post-Phase-3 reality:

```
; CONTRACT (Phase 2 DEFINES, Phase 3 IMPLEMENTS, Phase 4 INHERITS):
; on abort OR normal end, every modifier the injector pressed is
; released here so no Ctrl/Alt/Shift is left stuck. The _Stub name is
; byte-stable per RESEARCH NOTE D; the body delegates to the real
; ReleaseHeldModifiers() at line ~1188.
```

This is a documentation-only change; the call site stays byte-stable.

---

### IN-04: SC-8d protocol example wording mismatch with source diagnostic ("unknown type 'image'")

**File:** `docs/PHASE2-TEST-PROTOCOL.md:679-680`, cross-ref
`src/WinMouse.ahk:589-590`

**Issue:** The SC-8d operator protocol example on PHASE2-TEST-PROTOCOL.md
line 679-680 says:

> a reason (e.g. `(click) needs integer 'x'` / `unknown type 'image'` /
> `(wait) needs an integer 'ms' >= 0`)

But the actual source diagnostic at line 589-590 emits:

```
"binding '" nm "': step " idx . " has unknown type '" t "' (v1 supports click/type/wait)"
```

So the operator transcribes `has unknown type 'image' (v1 supports
click/type/wait)`, not the protocol's example `unknown type 'image'`.
The protocol example is shorter than the actual text.

**Impact:** Very low — the operator's SC-8d transcription field is a
free-text record so any close match suffices, and "unknown type" is
the substring the operator will recognize. But a strict reviewer might
flag the operator's transcription as failing to exactly match the
protocol example, when in fact the protocol example is wrong.

**Fix:** Either tighten the protocol example to quote the actual
source text, or loosen the example with `e.g.` framing already present
(the `e.g.` is there, but the strings differ in non-trivial ways):

```markdown
   a reason (e.g. `(click) needs integer 'x'` / `has unknown type
   'image' (v1 supports click/type/wait)` / `(wait) needs an integer
   'ms' >= 0`)
```

This makes the transcribed diagnostic line a verbatim source match
for SC-8d's evidence field.

---

_Reviewed: 2026-05-21_
_Reviewer: Claude (gsd-code-reviewer)_
_Depth: standard_
