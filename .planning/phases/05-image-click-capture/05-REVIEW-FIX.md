---
phase: 05
fixed_at: 2026-05-23T03:00:07Z
review_path: .planning/phases/05-image-click-capture/05-REVIEW.md
iteration: 1
findings_in_scope: 2
fixed: 2
skipped: 0
status: all_fixed
---

# Phase 5: Code Review Fix Report

**Fixed at:** 2026-05-23T03:00:07Z
**Source review:** `.planning/phases/05-image-click-capture/05-REVIEW.md`
**Iteration:** 1

**Summary:**
- Findings in scope: 2 (WR-01, WR-02; fix_scope = `critical_warning`)
- Fixed: 2
- Skipped: 0
- Out-of-scope (deferred): 4 Info findings (IN-01..IN-04) — see "Info Findings (Out of Scope)" below.

**Static gate status after both fixes:**
- `bash scripts/check-foundation.sh` -> 46/46 PASS, exit 0
- `bash scripts/check-spike.sh` -> 10/10 PASS, exit 0
- All Phase-1/2/2.1/3/4/5 byte-stability invariants preserved (checks 17/25/30/37/46 still green).

## Fixed Issues

### WR-01: `was_aborted` suppression cannot fire for SC-9e Variant B (panic during wait)

**Files modified:** `src/WinMouse.ahk`
**Commit:** `db90acf`
**Status:** fixed: requires human verification (SC-9e Variant B operator test gates final correctness)

**Applied fix:**
Replaced entry-time sampling of `State.Abort` with a live read at the
suppression-decision moment. Specifically:

1. Removed the `was_aborted := State.Abort` assignment at the top of
   `DispatchImage` (former line 1264) and the comment block claiming the
   entry-time sample was correct.
2. Inserted a live `was_aborted := State.Abort` read immediately before
   the `ReportStepFailure(idx, "image", reason, payload, was_aborted)`
   call in the failure path (now around line 1376-1379).
3. The worker self-abort `State.Abort := true` still happens AFTER the
   reporting decision, so a load-time-validated not-found / ambiguous
   failure (where `State.Abort` was false the whole time) still produces
   a normal Tier-2 MsgBox. Tier-1 (`A_IconTip`) fires unconditionally
   inside `ReportStepFailure` (line 1411) regardless of `was_aborted` —
   D-19 two-tier surface preserved.

**Invariants honored:**
- D-24: no new `State` field introduced (no `State.AbortByPanic`).
- D-19: Tier-1 fires always; Tier-2 suppression triggers when the
  failure decision sees a panic-set `State.Abort`.
- `ReportStepFailure(idx, type_, reason, payload, was_aborted := false)`
  function signature unchanged.

**Logic-bug flag:** This is a semantic correctness fix; only the SC-9e
Variant B operator UAT (`docs/PHASE2-TEST-PROTOCOL.md:893-917`) can
prove the new sampling point catches panic-during-wait. Static gate
checks 44/45 do NOT anchor on `was_aborted` / sampling location, so a
green static gate does not confirm the behavioral fix. Operator must
re-run SC-9e Variant B and verify NO MsgBox appears when panic is
pressed during the 5000 ms wait-for-appearance loop.

---

### WR-02: `reason := "timeout"` branch is unreachable

**Files modified:** `src/WinMouse.ahk`
**Commit:** `f6fb585`
**Status:** fixed

**Applied fix:**
Per reviewer's recommended minimal change (delete the dead branch
rather than re-derive the loop):

1. Collapsed the three-way `if/else if/else` reason classifier into a
   single ternary: `reason := (match_count >= 2) ? "ambiguous" : "not_found"`.
2. Deleted the misleading inline comment claiming `match_count == 1 AND
   no hit -> "timeout"` was a real edge case. Replaced with an accurate
   two-arm description plus a `WR-02 fix:` annotation explaining that
   every code path setting `match_count := 1` also assigns `hit`, so the
   former third branch was structurally unreachable.
3. Noted in the comment that the `"timeout"` literal remains reserved
   for D-20 forward-compat but is NOT emitted by the current loop —
   future maintainers won't assume it is exercised.

**Behavioral impact:** None. The deleted branch could not be reached,
so no SC-9 row was exercising it. The "ambiguous" / "not_found"
mapping is unchanged.

**Static gate impact:** None. Checks 44 (wait-loop signature) and 45
(0.05 + `ok.Length >= 2` ambiguity proxy) re-validated green; they do
not anchor on the reason classifier shape.

## Skipped Issues

None.

## Info Findings (Out of Scope)

`fix_scope = critical_warning` excludes IN-* findings. The following
Info-level items from `05-REVIEW.md` are NOT addressed by this fix pass
and remain open for a future hygiene sweep or phase-close cleanup:

- **IN-01:** `ambiguity_margin := 0.05` is an intentionally-unused
  local (anchors static-gate check 45). Reviewer's suggested fix is a
  one-line comment annotation; no code change recommended. No action.
- **IN-02:** `txt := "##0 $ " . resolved` would mis-parse a path
  containing `$`. Low-impact (FindText load failure surfaces as
  `not_found`; no wrong-click risk). Reviewer suggests either a
  `ValidateImageFields` rejection or documentation. No action.
- **IN-03:** Inline comments at lines 582-583, 1000, 1110 cite stale
  line numbers (drift from Phase 5 additions). Documentation-only
  drift. No action.
- **IN-04:** `CaptureCoord` uses `Format("X={1} Y={2}", ...)` where
  plain concatenation would match the rest of the codebase. Stylistic
  only. No action.

These should be picked up by a future `/gsd-code-review-fix` invocation
with `fix_scope=all`, or by a phase-close documentation sweep.

---

_Fixed: 2026-05-23T03:00:07Z_
_Fixer: Claude (gsd-code-fixer)_
_Iteration: 1_
