---
status: clean
phase: 05
files_reviewed: 3
files_reviewed_list:
  - src/WinMouse.ahk
  - scripts/check-foundation.sh
  - docs/PHASE2-TEST-PROTOCOL.md
depth: standard
created: 2026-05-23
iteration: 2
findings:
  critical: 0
  warning: 0
  info: 0
  total: 0
---

# Phase 5: Code Review Report (Iteration 2)

**Reviewed:** 2026-05-23
**Depth:** standard
**Files Reviewed:** 3
**Status:** clean

## Summary

Iteration-2 re-review of Phase 5 (`image-click-capture`) after the two targeted
fixes from iteration 1 landed:

* **WR-01** (commit `db90acf`): re-sample `State.Abort` at the suppression-decision moment.
* **WR-02** (commit `f6fb585`): delete the unreachable `reason := "timeout"` branch.

Both fixes land **cleanly** and **without regression**. No new Critical, Warning,
or Info issues introduced. The four deferred Info items from iteration 1 (IN-01..IN-04
in `05-REVIEW.iter2.md`) were out of scope for this iteration and were not re-evaluated
per the re-review instructions; none of them evolved into Warnings as a side effect of
the fixes.

`scripts/check-foundation.sh` and `docs/PHASE2-TEST-PROTOCOL.md` were not touched by
either fix commit (last modified at `a81cdff` / `7a88458` respectively) — only
`src/WinMouse.ahk` changed in this iteration. The review therefore concentrates on
`DispatchImage` (lines 1258-1408) and `ReportStepFailure` (lines 1410-1435) in
`src/WinMouse.ahk`.

## Verification of Iteration-1 Fixes

### WR-01 — State.Abort sampling moment (FIXED, verified clean)

**Before (iteration 1):** `was_aborted := State.Abort` was sampled at `DispatchImage`
entry. A panic pressed DURING the wait loop (the dominant SC-9e Variant B case)
would flip `State.Abort` to `true` AFTER entry but BEFORE the failure-decision
point — so the suppression decision used a stale `false` and Tier-2 MsgBox fired
spuriously after the operator already disarmed.

**After (current source, `src/WinMouse.ahk:1376`):**

```ahk
; WR-01 fix: live read of State.Abort at the suppression-decision
; moment (covers SC-9e Variant B panic-during-wait). Honors D-24
; (no new State fields).
was_aborted := State.Abort
ReportStepFailure(idx, "image", reason, payload, was_aborted)
```

The entry-time assignment is **gone** (now only a documentation comment block at
lines 1260-1267). The live read sits directly above the call to
`ReportStepFailure`, INSIDE the `if (!hit)` failure-path block. This is the
intended moment: after the wait loop has fully unwound (including any
`break 2` from a panic-during-Sleep) and immediately before the suppression
decision is consumed.

**Invariant checks (all pass):**

* No new `State.AbortByPanic` field. The only mention is line 1267 inside the
  WR-01 explanatory comment ("No new State.AbortByPanic field ... no new State
  fields in v1") — D-24 preserved.
* `State.Abort` is still set to `true` at line 1382 AFTER `ReportStepFailure`
  returns, triggering worker self-abort on the next WorkerTick iteration. The
  ordering is correct: read live → report (with suppression decision) → set
  self-abort flag.
* `ReportStepFailure`'s signature (line 1410) still accepts `was_aborted := false`
  as a defaulted final parameter — no calling-convention churn elsewhere.
* No concurrent-mutation risk on the captured `was_aborted` local: hooks
  (`PanicHandler`) only set `State.Abort := true` (never `false`), so the captured
  local can only ever be a slightly-conservative `false` — never a stale `true`
  that would over-suppress.

### WR-02 — Unreachable "timeout" branch (FIXED, verified clean)

**Before (iteration 1):** A three-arm classifier with `reason := "timeout"` for
the `!hit && match_count == 1` case. By construction `match_count` is only
assigned inside `if (ok is Array && ok.Length >= 1)` (line 1326-1327), and when
`ok.Length == 1` the same block sets `hit := ok[1]` and breaks — so
`match_count == 1 && !hit` is unreachable. The dead branch added cognitive load
and risked future maintainers wiring it to a real surface, emitting a phantom
reason string at runtime.

**After (current source, `src/WinMouse.ahk:1364-1365`):**

```ahk
if (!hit) {
    reason := (match_count >= 2) ? "ambiguous" : "not_found"
```

Two-arm exhaustive classifier. The `"timeout"` literal no longer appears in any
`reason := ...` assignment (verified via grep — only surviving occurrences are
the WR-02 explanatory comments, the inner-loop `break` comment "timeout /
single-shot (D-17)", and the `FormatFailurePayload` UI label "Wait timeout:" at
line 1456 — all non-emitting documentation/labels, none mapped to the `reason`
field).

**Exhaustiveness re-verified:**

* `match_count` starts at 0 (line 1317), is reassigned only inside
  `if (ok is Array && ok.Length >= 1)` (line 1327), and that block ALWAYS breaks
  the outer loop in the same iteration (either via `if (ok.Length >= 2) break`
  or via `hit := ok[1]; break`).
* Therefore at failure-path entry (`if (!hit)`): either `match_count == 0` (loop
  exited via wait timeout, panic, or never observed any hit) OR `match_count >= 2`
  (loop exited via ambiguity break with `hit == 0`).
* `match_count == 1 && !hit` is structurally impossible — D-20 forward-compat
  reservation noted in the comments is correct.

## Critical Issues

None.

## Warnings

None.

## Info

No new Info issues introduced by the fixes. The four deferred items from
iteration 1 (IN-01..IN-04 in `05-REVIEW.iter2.md`) remain deferred and are not
re-surfaced here per the re-review instructions. None of them evolved into
Warnings as a side effect of the WR-01 / WR-02 fixes.

For traceability only (not flagged as Info per re-review scope), two
documentation comments now describe the **previous** sampling moment and could
be aligned with the new policy at a future docs-cleanup pass — both are
non-functional (they only describe behavior, not enforce it):

* `src/WinMouse.ahk:1235` — header doc block reads "suppressed when
  was_aborted=true at function entry per Open Q2"; the moment is now the
  suppression-decision point, not function entry.
* `src/WinMouse.ahk:1424` — `ReportStepFailure` body comment reads
  "panic-set State.Abort at DispatchImage entry"; same drift.

The authoritative description is now the WR-01 fix comment at lines 1260-1267
and the call-site comment at lines 1373-1376, so the stale phrasing above does
not contradict the code's actual behavior. Flagging here only for the operator
to optionally clean up in a later docs sweep — not a Warning, not in fix scope.

## Locked Invariants — Re-verified Green

* **Phase-1 region (lines 1-295)** byte-frozen md5 — not touched by either fix.
* **Phase-3 byte-stable injector region** — not touched.
* **Phase-4 byte-stable dispatcher cluster** — not touched; the only Phase-4
  change earlier this phase (the narrow `idx,` exemption) is preserved.
* **WorkerTick narrow exemption (D-24)** — preserved; no new State fields,
  no new dispatcher arguments.
* **AHK v2 `is`-operator discipline** — preserved; `IsInteger(` does not appear
  anywhere; the only `IsObject(` use is the legitimate envelope-shape probe in
  `LoadConfig` (line 200), unchanged.
* **FindText v9.1 substitution** (user-approved deviation from CLAUDE.md v9.7
  recommendation) — preserved; no fix touched the FindText include or the
  template-string assembly.
* **Single-file architecture** (no new module files) — preserved.
* **Hook-handler forbidden-token discipline** (no Sleep/Send/MsgBox/FileRead/
  FileOpen/FileAppend/JSON./KeyWait in `TriggerHandler` /
  `TriggerUpHandler` / `PanicHandler` bodies) — preserved; fixes are confined
  to off-hook code (`DispatchImage`, `ReportStepFailure`).
* **Two panic-set sites for State.Abort** (`PanicHandler` at line 967,
  `DispatchImage` self-abort at line 1382) — both intact and consistent.
* **D-19 two-tier failure surface** (Tier-1 `A_IconTip` always; Tier-2 queued
  MsgBox conditionally suppressed via `was_aborted`) — semantics now correctly
  match the doc intent post WR-01 fix.

## Recommendation

`status: clean` — Phase 5 iteration-2 review confirms both Warnings (WR-01, WR-02)
are resolved with no regression. Phase 5 is ready to proceed to whatever
operator-verification / phase-completion gate follows.

---

_Reviewed: 2026-05-23_
_Reviewer: Claude (gsd-code-reviewer)_
_Depth: standard_
_Iteration: 2_
