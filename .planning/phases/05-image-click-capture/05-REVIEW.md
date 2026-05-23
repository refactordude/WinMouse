---
status: issues_found
phase: 05
files_reviewed: 3
files_reviewed_list:
  - src/WinMouse.ahk
  - scripts/check-foundation.sh
  - docs/PHASE2-TEST-PROTOCOL.md
depth: standard
created: 2026-05-23
findings:
  critical: 0
  warning: 2
  info: 4
  total: 6
---

# Phase 5: Code Review Report

**Reviewed:** 2026-05-23
**Depth:** standard
**Files Reviewed:** 3
**Status:** issues_found

## Summary

Phase 5 (Image-Click & Capture) is well-engineered. The new `DispatchImage`,
`ValidateImageFields`, `CaptureCoord`/`RegisterCaptureKey`, and
`ReportStepFailure` helpers integrate cleanly with the Phase-2/2.1 aggregation,
the Phase-3 Inject* chokepoints, and the Phase-4 dispatcher cluster. The static
gate substrate (checks 38-46) is anchored to executable AHK tokens, the
Phase-1 byte-freeze and Phase-4 dispatcher byte-stability are explicitly
enforced (check 46), and the operator protocol's SC-9 a-f section is
comprehensive and consistent with the source.

Two warnings concern the `was_aborted` Tier-2 MsgBox suppression mechanism:
under the current sampling point, the suppression cannot fire for the
operator-defined SC-9e Variant B "panic-during-wait" scenario, and a related
edge case ("timeout" reason) is unreachable. Four info items concern dead /
forward-compat artifacts and minor documentation drift.

The high-priority Phase-5 invariants ("wrong click is worse than no click",
SC-9b not-found and SC-9c ambiguity abort) are correctly implemented:
no `InjectMouse*` call is reachable in the failure path.

## Warnings

### WR-01: `was_aborted` suppression cannot fire for SC-9e Variant B (panic during wait)

**File:** `src/WinMouse.ahk:1264` (capture site), `src/WinMouse.ahk:1372` (use site)
**Issue:**
`DispatchImage` captures `was_aborted := State.Abort` at function entry
(line 1264). This value is then passed to `ReportStepFailure(..., was_aborted)`
to suppress the Tier-2 MsgBox (line 1372). However, the only opportunity
for `State.Abort` to be true at function entry is the microsecond-wide race
window between `WorkerTick`'s pre-step abort gate `if (State.Abort) { break }`
(line 1025) and the immediately-following `DispatchStep(step, idx)` call
(line 1026). In practice this is effectively never true.

The operator-facing SC-9e Variant B test
(`docs/PHASE2-TEST-PROTOCOL.md:893-917`) explicitly expects the Tier-2 MsgBox
to be SUPPRESSED when panic is pressed during the 5000 ms wait-for-appearance
loop. The current capture-at-entry sampling will miss this case: panic that
fires while DispatchImage is inside its `Sleep()` chunk sets `State.Abort`
AFTER `was_aborted` was sampled, so suppression does not trigger and the
MsgBox WILL appear — directly contradicting the SC-9e Variant B PASS
criterion ("Verify NO MsgBox appears for the image failure (D-19 Tier-2
suppression when the abort was panic-driven — operator already intentionally
disarming)").

This is the dominant scenario the suppression mechanism was designed to
handle, and the current implementation will report the Variant B suppression
row as `N` even on a code-correct build.

**Impact:** SC-9e Variant B operator test will fail the Tier-2 MsgBox
suppression check; the Phase-5 behavioral gate (`docs/PHASE2-TEST-PROTOCOL.md`
results template row 1184) will record `[ ] N`. The user gets an after-the-fact
"step failed" MsgBox seconds after they intentionally pressed panic — confusing
UX during the very disarm action it is supposed to honor.

**Fix:**
Re-read `State.Abort` at the moment of the suppression decision instead of
sampling it at entry. The simplest change keeps the function signature
stable:

```autohotkey
; Failure path — replace was_aborted with the live read.
ReportStepFailure(idx, "image", reason, payload, State.Abort)
; Worker self-abort still happens AFTER the reporting decision.
State.Abort := true
return
```

And remove the unused `was_aborted := State.Abort` at line 1264 (or repurpose
it as a debug breadcrumb — it then has no behavioral effect).

This correctly catches both the (effectively-impossible) prior-panic case
AND the SC-9e Variant B panic-during-wait case. The self-abort
`State.Abort := true` still happens AFTER reporting, so a load-time-validated
not-found / ambiguous failure (where State.Abort was false the whole time)
still produces a normal Tier-2 MsgBox.

Alternative if maintaining the existing call signature is preferred:

```autohotkey
; Either re-sample just before reporting…
was_aborted := State.Abort           ; live read (overwrites entry-time sample)
ReportStepFailure(idx, "image", reason, payload, was_aborted)
State.Abort := true
return
```

Note: this is a correctness/behavioral concern that the static gate (check
44) cannot catch — check 44 only anchors the syntactic presence of
`A_TickCount / Sleep( / if (State.Abort) / FindText(` tokens, not the
suppression decision point. The SC-9 a-f operator UAT is the only gate that
exercises this.

---

### WR-02: `reason := "timeout"` branch is unreachable

**File:** `src/WinMouse.ahk:1363-1364`
**Issue:**
The failure-path reason classifier (lines 1358-1364) has three branches:
`not_found` (match_count == 0), `ambiguous` (match_count >= 2), and a final
`else` setting `reason := "timeout"` documented as the
"match_count == 1 AND no hit" edge case. However, examining the wait loop:
when `ok.Length == 1`, the code executes `match_count := ok.Length; ...; hit
:= ok[1]; break` (lines 1324-1334). Every code path that sets `match_count` to
1 also sets `hit`. There is no execution path that exits the loop with
`!hit && match_count == 1`. The `timeout` reason therefore cannot be
produced — it is dead code.

The behavior is otherwise harmless (the failure payload would just be
mislabeled "timeout" instead of "not_found"), but the inline comment
asserting this is a real edge case is misleading for future maintainers,
and `docs/PHASE2-TEST-PROTOCOL.md` does not exercise a `timeout` reason
in SC-9.

**Impact:** Dead branch. No SC-9 row exercises it; no operator transcription
will ever record "Reason: timeout". A future maintainer adding a per-hit
score filter (the noted Pitfall 2 forward-compat path) could reasonably
assume this branch is exercised today and skip writing a test.

**Fix:** Either delete the branch and the misleading comment, or
re-derive the loop so it can produce `match_count == 1 && !hit` (e.g. by
deferring the `hit := ok[1]` assignment past the timeout deadline). The
former is the minimal change and matches the actual semantics:

```autohotkey
if (!hit) {
    reason := (match_count >= 2) ? "ambiguous" : "not_found"
    payload := Map( ... )
    ...
}
```

If the `timeout` literal is preserved for D-20 forward-compat (Plan 05-01
note), document it as a reserved-but-not-yet-emitted reason rather than as
an edge case that the current code reaches.

## Info

### IN-01: `ambiguity_margin := 0.05` is an assigned-but-unused local

**File:** `src/WinMouse.ahk:1315-1316`
**Issue:**
The `ambiguity_margin := 0.05` local is assigned but never referenced anywhere
in the function body. Per the inline comment, this is intentional — the
literal exists to anchor static-gate check 45 (which greps for the `0.05`
token inside the DispatchImage body) and as a forward-compat constant for a
future per-hit-score filter. The actual ambiguity guard is the
`ok.Length >= 2` count proxy.

**Impact:** Intentional carry-cost — flagged for review hygiene only. An
auto-fixer ("unused variable") would silently remove it and break check 45.

**Fix:** No code change. If the static-anchor purpose is worth surfacing,
add a one-line comment like `; (unused; static-gate anchor + forward-compat
per-hit-score symbol)` directly above the assignment so a future maintainer
does not "clean it up".

---

### IN-02: `txt := "##0 $ " . resolved` would mis-parse a path containing `$`

**File:** `src/WinMouse.ahk:1304`
**Issue:**
The FindText template-string assembly concatenates a literal `"##0 $ "` prefix
with the resolved path. FindText v9.1's mode-5 parser uses `$` as the
separator between the threshold/color prefix and the path; if a user-supplied
`step["path"]` (or its A_ScriptDir-prefixed resolution) contains a literal
`$`, FindText's `RegExMatch(...,"^[\s,]*([\-\d]+)[.\d]*\$\s*(.*)$")` style
split would consume up to the LAST `$`, potentially treating part of the path
as further template directives or truncating it.

Windows filenames legitimately admit `$` (e.g. NTFS short names; common
build-output folders like `C:\Users\Public$\templates`). A user-edited path
with a `$` is a realistic edge case.

**Impact:** Low — FindText would fail with a "file not loaded" error on
mis-parse, which propagates as a not_found reason through DispatchImage's
existing failure path (Tier-1 tooltip + Tier-2 MsgBox). No security impact,
no wrong-click risk (the "wrong click is worse than no click" invariant
holds). Operator-facing diagnostic would say `not_found` instead of a more
specific "template load failed", which is confusing.

**Fix:** Either reject `$` at load time in `ValidateImageFields`:

```autohotkey
if (InStr(step["path"], "$"))
    throw ValueError("binding '" nm "': step " idx
        . " (image) 'path' must not contain '$' (FindText v9.1 mode-5"
        . " separator)")
```

…or document the restriction in the operator protocol and the inline
comment near line 1304. Documentation is the cheaper fix; the load-time
rejection is the more defensive one.

---

### IN-03: Inline comment cites stale line numbers

**File:** `src/WinMouse.ahk:582-583, 1000, 1110`
**Issue:**
Several inline comments reference specific line numbers that have drifted
as Phase 5 added the FindText `#Include`, `IsAbsolutePath`, capture-handler,
DispatchImage, ReportStepFailure, and FormatFailurePayload:

- Line 582: "Called from inside the EXISTING RegisterTriggers per-binding
  try block (line ~601, AFTER ClassifyAndValidate and BEFORE the first
  Hotkey() registration)" — actual line is now ~755 (RegisterTriggers
  function header is at line 742).
- Line 583: "Throws ValueError caught by the EXISTING line-631 catch ->
  bad .= aggregation -> EXISTING line-635 MsgBox." — actual catch is at
  line 844, MsgBox at line 848.
- Line 1000: "TriggerIndex (O(1) A_ThisHotkey -> binding map populated at
  lines 615 + 629)" — actual populations are at line 828 and 842.
- Line 1110: "Sits BETWEEN the Phase-2 worker (WorkerTick at line ~723)
  and the Phase-3 injector region (line ~822 onwards…)" — WorkerTick is
  now at line 987, Phase-3 region starts at line ~1483.

**Impact:** Pure documentation drift. Future maintainers chasing the
referenced anchor will land on the wrong region of the file. Anchor-by-name
(grep / IDE jump) still works; anchor-by-line does not.

**Fix:** Either re-write to "see RegisterTriggers / TriggerIndex / WorkerTick"
(name-anchored, drift-immune) or update line numbers as part of a phase-close
sweep. Name-anchored is preferred per the static-gate "anchor to executable
lines, never prose / line numbers" lesson cited in the file's own header
(check-foundation.sh:18-20).

---

### IN-04: `Format` string `"X={1} Y={2}"` could be plain concatenation

**File:** `src/WinMouse.ahk:945-948`
**Issue:**
`CaptureCoord` uses `Format("Captured: X={1} Y={2}\n\n...", cx, cy)` to build
the MsgBox text. AHK v2's `Format` is documented for positional and named
substitution but is overkill here — there are no width / radix / precision
directives, just two integer inserts. The rest of the file uses plain
concatenation (`"step " idx " (" type_ ")"` etc.) consistently.

**Impact:** Stylistic only. `Format` is a slightly more expensive call and
introduces a different idiom from the rest of the codebase.

**Fix (optional):**

```autohotkey
MsgBox("Captured: X=" cx " Y=" cy "`n`nCopy into 'x'/'y' of a click"
     . " step or 'region.x'/'region.y' of an image step."
     , "WinMouse — Capture", "OK")
```

Not load-bearing; ignore if `Format` was a deliberate choice for
positional-argument readability.

---

_Reviewed: 2026-05-23_
_Reviewer: Claude (gsd-code-reviewer)_
_Depth: standard_
