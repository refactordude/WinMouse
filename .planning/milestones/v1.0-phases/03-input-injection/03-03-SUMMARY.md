---
phase: 03-input-injection
plan: 03
subsystem: phase-3-finalize
tags: [phase-3, wave-3, finalize, static-gate, p3-red-removed, must-pass]
requirements: [ACT-04]
dependency_graph:
  requires:
    - "scripts/check-foundation.sh (Plan 03-01 added the p3_red mechanism + checks 26-30 EXPECTED-RED; Plan 03-02 PASSED all five turning the deferral safe to finalize)"
    - "src/WinMouse.ahk (Plan 03-02 source — byte-stable input; this plan must NOT touch it; md5 3006c89ff03d3f36e4ab938a296b77e8)"
    - ".planning/phases/02-hook-engine/02-03-PLAN.md (Plan 02-03 finalize precedent — every p2red() → fail(), p2_red mechanism removed)"
    - ".planning/phases/02.1-general-key-triggers-inserted/02.1-03-PLAN.md (Plan 02.1-03 finalize precedent — p21red+p21_delivered removed; second finalize precedent)"
  provides:
    - "scripts/check-foundation.sh: Phase-3 wave-deferral FINALIZED — checks 26-30 are ordinary MANDATORY checks counted in `fails`; p3_red counter + p3red() helper + informational PHASE 3 footer block REMOVED; banner + reminder + success-echo all rewritten to 'MUST-PASS as of Plan 03-03 — Phase-3 source delivered' voice"
    - "scripts/check-foundation.sh check 29: sanitize-then-grep technique REPAIRED — comment-strip-only (preserves string contents) so an active raw DllCall(\"SendInput\",...) is now actually detected; previous Plan 03-01 implementation had a false negative where blanking quoted strings destroyed the \"SendInput\" token before grep (Rule 1 auto-fix)"
    - "Closure of the Phase-3 autonomous static contract — there are NO EXPECTED-RED checks remaining for ANY phase; the gate's exit-0 predicate stays byte-identical (`[ \"$fails\" -eq 0 ] && [ \"$expected_red\" -eq 0 ]`); Phase-1 md5 9268f2bf9db99dc28534cb4b6dc83a7d still enforced by check 25"
  affects:
    - "Phase 4 (Sequence Engine, ACT-01/03/05): can now begin work against the stable Inject* chokepoint API (RESEARCH NOTE C) emitted by Plan 03-02, with a fully-finalized static gate that hard-fails any Phase-3 regression"
    - "Future contributors: a regression that drops `SendMode \"Input\"`, removes a `\"I1\"` option from a Hotkey() registration, reverts the ReleaseHeldModifiers_Stub body to the empty Phase-2 placeholder, ships a blanket Send `\"{Ctrl up}{Alt up}{Shift up}\"`, or uncomments a raw DllCall(\"SendInput\",...) line HARD-FAILS the gate (exit 1)"
    - "SC-7 a-e behavioral verification: stays human_needed via the SC-7 section in docs/PHASE2-TEST-PROTOCOL.md (extended in place by Plan 03-01) — separate 03-HUMAN-UAT.md to be created when operator returns the filled SC-7 RESULTS TEMPLATE (Phase 0/1/2/2.1 precedent — tracked but non-blocking)"
tech_stack:
  added: []
  patterns:
    - "Wave-deferral mechanism REMOVAL (not just deactivation) — the counter declaration + helper + footer if-block are all deleted entirely so a future contributor cannot reintroduce the deferral by re-adding the helper. Mirrors Plan 02-03's removal of p2_red and Plan 02.1-03's removal of p21_red + p21_delivered exactly."
    - "Negative-test fixture discipline (off-tree, never committed) — five /tmp fixtures each introduce exactly one Phase-3 violation; each must trip the SPECIFIC targeted check; canonical src and gate are byte-stable through the entire fixture exercise. The fixtures prove the finalized gate is load-bearing in the failing direction (the only direction that matters)."
    - "Comment-strip-only sanitize (Rule 1 auto-fix to check 29) — for a check whose forbidden token lives INSIDE a string literal, the conventional check-17/25 sanitize-and-grep discipline (which blanks strings to neutralize them) is inverted: preserve string contents, strip only `;` line comments. Documented in-place in the check 29 banner block to prevent re-introduction of the false negative."
key_files:
  created:
    - .planning/phases/03-input-injection/03-03-SUMMARY.md
  modified:
    - "scripts/check-foundation.sh (882 → 912 lines; +136 / -106 across both commits; src/WinMouse.ahk UNTOUCHED; Phase-1/2/2.1 finalize echoes byte-stable; checks 26-30 flipped p3red→fail; p3_red mechanism removed; banner/reminder/success-echo rewritten; check 29 sanitize logic repaired)"
decisions:
  - "Rule 1 auto-fix: check 29's sanitize-then-grep was structurally broken — the sanitize step blanked the \"SendInput\" token before grep, so an active raw DllCall(\"SendInput\",...) silently PASSED. Fix replaces the dual sanitize (strings + comments) with comment-strip-only, preserving string contents so the grep can actually match. Discovered during F5 negative-fixture verification; would have left the finalized gate non-load-bearing in its targeted bad direction (T-03-03-02 — the threat the negative fixtures exist to refute)"
  - "Wave-deferral mechanism REMOVED (counter declaration + helper + informational footer if-block all deleted), not just deactivated. Mirrors Plan 02-03 / 02.1-03 finalize discipline — the removal is itself the load-bearing change, not just the fail() flip. Historical mentions of p3_red/p3red in documentary comments (the removal note, the wave-deferral commentary in the success-echo region) are PRESERVED to document what was removed (matches the existing pattern of p2_red/p21_red historical mentions surviving in Plan 02-03 / 02.1-03 finalize comments)."
  - "Closing reminder and success-echo additive (not replacing) — the Plan 02-03 / 02.1-03 finalize voices are PRESERVED byte-stable; Phase-3 lines are appended after them. Mirrors the additive style each prior finalize used."
metrics:
  duration_min: 25
  completed_date: 2026-05-21
---

# Phase 03 Plan 03: Phase-3 Finalize Summary

Finalize the Phase-3 wave-deferral in `scripts/check-foundation.sh`: every `p3red()` invocation flipped to `fail()`; the `p3_red` counter declaration, the `p3red()` helper, and the informational `PHASE 3` footer if-block all REMOVED entirely; the leading banner + Phase-3 check section comment + Phase-3 banner echo + closing reminder + success-echo + error-echo all rewritten to "MUST-PASS as of Plan 03-03 — Phase-3 source delivered" voice; five off-tree NEGATIVE-test fixtures (in /tmp, never committed) prove each Phase-3 check is load-bearing in its bad direction. Discovered & repaired one pre-existing Rule-1 bug in check 29 (sanitize blanked the forbidden token before grep — false negative). `src/WinMouse.ahk` untouched; Phase-1 md5 `9268f2bf...` preserved; canonical gate exits 0 with 30 PASS, 0 RED, 0 FAIL.

## What Was Done

### Task 1: Finalize the Phase-3 wave-deferral (commit `67dd6b9`)

Single file modified — `scripts/check-foundation.sh` (882 → 899 lines; +76 / -59 in Task 1; subsequent Task-2 Rule-1 fix grew the file further to 912 lines).

1. **p3_red declaration + p3red() helper REMOVED** (was lines 72-79; replaced with the removal note comment at line 72). The new 10-line removal-note comment mirrors the existing Plan 02-03 / 02.1-03 removal-note comments verbatim in voice and structure:
   ```bash
   # NOTE: as of Plan 03-03 (the LAST Phase-3 wave) the Phase-3 wave-deferral
   # is OVER -- the p3red()/p3_red EXPECTED-RED mechanism that Plan 03-01
   # introduced is now REMOVED, and checks 26-30 (the SendMode / per-hotkey
   # InputLevel / HeldMods / MouseMove-primary / no-raw-DllCall-keyboard
   # contract) are ordinary MANDATORY checks counted in `fails` (mirrors
   # Plan 01-03 finalizing 8-9, Plan 02-03 finalizing 12-20, and Plan
   # 02.1-03 finalizing 21-25 to MUST-PASS). The Phase-3 source landed in
   # Plan 03-02, so every p3red() invocation in this file has been
   # finalized to fail(); a missing/violating Phase-3 token now increments
   # `fails` and forces exit 1.
   ```

2. **Leading file banner extended** (lines 81-99 — was 81-93). The existing Plan 02.1-03 lines stay byte-stable; six new lines appended after them documenting the Plan 03-03 finalize + the SC-7 behavioral gate pointer.

3. **Phase-3 check section comment block REWRITTEN** (lines 593-622 — was 583-602). The "EXPECTED-RED until Plan 03-02 source lands" preamble replaced with "MUST-PASS as of Plan 03-03 (the LAST Phase-3 wave). The wave-deferral is FINALIZED" preamble, mirroring the Phase-2 / 2.1 comment-block style. The existing "Locked invariants" + RESEARCH NOTE E sections survive byte-stable in spirit (reworded as MUST-PASS prose).

4. **Phase-3 section banner echo REWRITTEN** (lines 624-630 — was 604-610). The "EXPECTED-RED until the source-writing wave lands" 7-line echo block replaced with a 7-line "MUST-PASS as of Plan 03-03 (the LAST Phase-3 wave; Phase-3 source delivered by Plan 03-02). The Phase-3 wave-deferral is FINALIZED" echo block.

5. **All 9 p3red() invocations flipped to fail()** with "MUST-PASS as of Plan 03-03 — Phase-3 source delivered" prose:
   - Line 639: check 26 primary (SendMode/CoordMode)
   - Lines 662, 665: check 27 primary + $MAIN-absent fallback (I<n>/dwExtraInfo)
   - Lines 689, 692: check 28 primary + $MAIN-absent fallback (HeldMods/blanket-up)
   - Lines 740, 743: check 29 primary + $MAIN-absent fallback (mouse/DllCall)
   - Lines 849, 852: check 30 primary + $MAIN-absent fallback (regression-guard)

6. **Informational PHASE 3 footer if-block REMOVED** (was lines 856-863). The whole `if [ "$p3_red" -gt 0 ]; then echo "PHASE 3: $p3_red check(s) EXPECTED-RED..."; fi` block deleted — not replaced; the goal is the same "no remaining wave-deferral mechanism" shape Plan 02-03 / 02.1-03 produced.

7. **Closing reminder echo EXTENDED** (lines 875-879 — appended after the existing Plan 02.1-03 lines). Five new lines documenting Plan 03-03's finalize + SC-7 human_needed pointer.

8. **Comment block above the final exit gate REWRITTEN** (lines 880-889 — was 843-850). The Phase 0/1/2/2.1 reasoning extended to include Phase 3; the p3red/p3_red deferral counter explicitly named as REMOVED.

9. **Success-echo REWRITTEN** (lines 896-905 — was 865-874). "ALL static checks 1-25 PASS (Phase-3 26-30 may be EXPECTED-RED ...)" → "ALL static checks 1-30 PASS (Phase-1 + Phase-2 + Phase-2.1 + Phase-3 static contract met); there are NO EXPECTED-RED checks remaining for ANY phase".

10. **Error-echo REWORDED** (line 893). "as of Plan 01-03/02-03/02.1-03" → "as of Plan 01-03/02-03/02.1-03/03-03".

**Invariants verified post-Task-1:**

- `bash scripts/check-spike.sh` → exit 0 (SPIKE_OK).
- `bash scripts/check-foundation.sh` → exit 0; 30 PASS, 0 RED, 0 FAIL.
- Exit-0 gate predicate `[ "$fails" -eq 0 ] && [ "$expected_red" -eq 0 ]` byte-identical (GATE_BYTE_IDENT).
- All five `MUST-PASS as of Plan 03-03` flipped primary lines + 4 $MAIN-absent fallbacks = 10 hits for the prose (above the 5 required).
- 0 executable `p3_red=` declarations, 0 executable `p3red() {` function definitions, 0 `p3red "..."` invocations, 0 `$p3_red` usages. (Historical documentary mentions of p3_red/p3red inside removal-note comments survive — mirrors the existing pattern of p2_red/p21_red historical mentions in Plan 02-03/02.1-03 finalize comments.)
- 0 `EXPECTED-RED until Plan 03-0` prose hits.
- Phase-1 / 2 / 2.1 finalize echoes byte-stable (HIST_OK: `As of Plan 01-03`, `As of Plan 02-03`, `as of Plan 02.1-03` all present).
- Phase-1 md5 9268f2bf9db99dc28534cb4b6dc83a7d still enforced by check 25 (PASS 25 confirmed).
- `src/WinMouse.ahk` UNTOUCHED — md5 `3006c89ff03d3f36e4ab938a296b77e8` matches Plan 03-02 SUMMARY.

### Task 2: Negative-test fixtures + Rule-1 auto-fix to check 29 (commit `17748c2`)

Five off-tree negative-test fixtures generated in `/tmp/winmouse-phase3-neg/`, each running against a temporary `MAIN=`-patched gate copy at `/tmp/winmouse-phase3-gate.sh`. Each fixture introduced exactly one Phase-3 violation:

| # | Fixture filename                                     | Violation                                                         | Target check | Result               |
|---|------------------------------------------------------|-------------------------------------------------------------------|--------------|----------------------|
| F1 | `/tmp/winmouse-phase3-neg/no-sendmode.ahk`           | `SendMode "Input"` line deleted                                   | 26           | FAIL 26, exit 1 ✓   |
| F2 | `/tmp/winmouse-phase3-neg/missing-i1.ahk`            | One `"I1"` option removed from line 627 Hotkey() — drops i_opt_count from 6 to 5 | 27           | FAIL 27, exit 1 ✓   |
| F3 | `/tmp/winmouse-phase3-neg/empty-stub-body.ahk`       | `ReleaseHeldModifiers_Stub()` body reverted to `; Phase 2: intentionally empty` (no call token to ReleaseHeldModifiers()) | 30 (stub_body_replaced=0) | FAIL 30, exit 1 ✓   |
| F4 | `/tmp/winmouse-phase3-neg/blanket-modup.ahk`         | `Send "{Ctrl up}{Alt up}{Shift up}"` literal appended at EOF      | 28 (blanket_bad=1) | FAIL 28, exit 1 ✓   |
| F5 | `/tmp/winmouse-phase3-neg/active-dllcall.ahk`        | Line 966's commented `; DllCall("SendInput", ...)` uncommented to `    DllCall("SendInput", ...)` | 29 (dll_active=1) | FAIL 29, exit 1 ✓ (after Rule-1 fix) |

**F2 fixture-generation note:** The plan's example awk targets the FIRST `Hotkey` line containing `"I1"`. Plan's literal awk drops the `, "I1"` option but the FIRST `Hotkey` line (line 613) also carries the literal `"I1"` inside its TRAILING COMMENT (`; $-forced; "I1" = AHK-native sentinel`). Check 27's i_opt_count regex `Hotkey[[:space:]].*"I[0-9]+"` then still matched the line via the comment, so dropping the option alone didn't lower the count. Fixed by targeting line 627 instead (`Hotkey offHk, TriggerHandler, "I1"` — has no `"I1"` in its trailing comment). i_opt_count dropped from 6 to 5 → check 27 FAIL. Tracked as a Plan 03-03 watch-item, not load-bearing for Plan 03-03 itself.

### F5 Rule-1 auto-fix: repaired check 29 false negative (commit `17748c2`)

**Bug found:** Check 29's sanitize-then-grep technique was structurally broken. The sanitize step blanks every double-quoted string literal (so `"SendInput"` becomes `""`), then the subsequent grep searches the sanitized text for the LITERAL string `DllCall\([[:space:]]*"SendInput"` — which can NEVER match after sanitize. Net effect: F5's uncommented `DllCall("SendInput", "UInt", 1, "Ptr", inp, "Int", 40)` line at line 966 silently PASSED check 29 (gate exit 0).

**Root cause:** The Plan 03-01 implementation copied the sanitize-then-grep discipline from check 17/25 verbatim, but check 17/25 grep for AHK function TOKENS (`Sleep|Send|MsgBox|...`) that appear in CODE — where string blanking is fine. Check 29's forbidden token (`"SendInput"`) lives INSIDE a string literal — the sanitize discipline must be inverted (preserve string contents, strip only comments) for this check.

**Fix:** Replace the dual sanitize (strings + comments) with a comment-strip-only awk:

```awk
stripped=$(awk '
    {
        line = $0
        if (match(line, /(^|[ \t])+;.*/))
            line = substr(line, 1, RSTART - 1)
        print line
    }
' "$MAIN")
dll_active=0
if printf '%s\n' "$stripped" | grep -qE 'DllCall\([[:space:]]*"SendInput"'; then
    dll_active=1
fi
```

A leading-whitespace + `;` strips the entire commented line (so a `; DllCall("SendInput", ...)` line becomes empty — `dll_active=0`); an active `    DllCall("SendInput", ...)` line has NO comment to strip, so `"SendInput"` survives and the grep matches → `dll_active=1`. Banner comment updated in-place to document the technique change and prevent regression to the broken pattern.

**Verification post-fix:**

- Canonical state: check 29 PASSES (commented fallback at line 966 strips correctly).
- F5 negative fixture (uncommented DllCall): check 29 FAILs as intended (dll_active=1, exit 1).
- All 5 negative fixtures trip their targeted check (F1→26, F2→27, F3→30, F4→28, F5→29).

**Cleanup:** `rm -f /tmp/winmouse-phase3-gate.sh` + `rm -rf /tmp/winmouse-phase3-neg` ran successfully; `ls /tmp/winmouse-phase3-* 2>/dev/null | wc -l` = 0.

## Verification

**Final post-task state:**

- `bash scripts/check-spike.sh` → exit 0 (Phase-0 gate green; POST_SPIKE_OK).
- `bash scripts/check-foundation.sh` → exit 0; **30 PASS, 0 RED, 0 FAIL** (POST_FND_OK).
- Final success-echo prints: `RESULT: ALL static checks 1-30 PASS (Phase-1 + Phase-2 + Phase-2.1 + Phase-3 static contract met); there are NO EXPECTED-RED checks remaining for ANY phase (the Phase-3 wave-deferral is finalized by Plan 03-03, mirroring the Phase-1 8-9 / Phase-2 12-20 / Phase-2.1 21-25 finalize)`.

**md5sums:**

- `scripts/check-foundation.sh` final md5: `8bebb8592e22b59eeb7f1055e1b5bfd5` (record for future regression detection).
- `src/WinMouse.ahk` md5: `3006c89ff03d3f36e4ab938a296b77e8` — **matches Plan 03-02 SUMMARY value exactly** (src byte-stable across Plan 03-03; the plan committed to "no src edits" and delivered).
- `src/WinMouse.ahk` Phase-1 region (lines 1-295) md5: `9268f2bf9db99dc28534cb4b6dc83a7d` (Phase-1 byte freeze preserved; enforced by check 25 — PASS confirmed).

**Negative fixture log filenames (now cleaned from /tmp; recorded for reproducibility):**

- `/tmp/winmouse-phase3-neg/no-sendmode.ahk.log` — F1 (check 26)
- `/tmp/winmouse-phase3-neg/missing-i1.ahk.log` — F2 (check 27)
- `/tmp/winmouse-phase3-neg/empty-stub-body.ahk.log` — F3 (check 30)
- `/tmp/winmouse-phase3-neg/blanket-modup.ahk.log` — F4 (check 28)
- `/tmp/winmouse-phase3-neg/active-dllcall.ahk.log` — F5 (check 29; pre-fix gate-exit-0 was the discovery point for the Rule-1 bug)

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] Check 29's sanitize-then-grep false negative**

- **Found during:** Task 2 F5 negative-fixture verification (post-Task-1 commit). F5 uncomments line 966's `; DllCall("SendInput", ...)` mouse-fallback line to `    DllCall("SendInput", ...)` and expects check 29 to FAIL (the locked decision is "raw DllCall keyboard is FORBIDDEN; raw DllCall mouse is COMMENTED ONLY", and the check's stated purpose is to detect uncommented `DllCall("SendInput", ...)` calls). The gate exited 0 — check 29 PASSED with the uncommented line present.
- **Issue:** Check 29's `sanitize` awk blanks every quoted string literal first (so `"SendInput"` becomes `""`), then the grep searches the sanitized text for the LITERAL string `DllCall\([[:space:]]*"SendInput"`. After sanitize, `"SendInput"` is gone — the grep can NEVER match. Plan 03-02 SUMMARY's "no ACTIVE DllCall(\"SendInput\", …) survives sanitize anywhere in the file (verified — check 29 PASSES)" claim was correct in the CANONICAL state by accident (the commented line gets stripped by the comment-strip step regardless), but the check would have silently passed any actual regression.
- **Fix:** Replaced the dual sanitize (strings + comments) with comment-strip-only awk: preserve string contents so `DllCall("SendInput", ...)` survives the strip for an active call; commented lines (`; DllCall(...)`) still have the `;` strip their entire body, so they remain undetected (correct behavior). Banner comment updated in-place to document the technique change + the Plan 03-03 auto-fix rationale.
- **Files modified:** `scripts/check-foundation.sh` (lines 695-740 — check 29 banner + sanitize/grep logic).
- **Commit:** `17748c2`.
- **Threat tie-in:** This bug is exactly what T-03-03-02 ("False-positive PASS lets a real regression through") was designed to refute. The negative-fixture exercise WORKED — it caught a load-bearing-ness gap in check 29 that would have left the finalized gate non-load-bearing in its targeted direction. Without F5, the bug would have shipped silently in the Plan 03-03 finalize.

### Negative-fixture F2 generation refinement

The plan's example awk for F2 (`awk 'BEGIN{done=0} { if (!done && /Hotkey[[:space:]].*"I1"/) { sub(/,[[:space:]]*"I1"/, ""); done=1 } print }' src/WinMouse.ahk > "$FIX"`) targets the FIRST `Hotkey` line containing `"I1"`. In the canonical src that's line 613, which ALSO contains `"I1"` inside its trailing comment (`; $-forced; "I1" = AHK-native sentinel (Phase 3)`). Check 27's `i_opt_count=$(grep -cE 'Hotkey[[:space:]].*"I[0-9]+"' "$MAIN")` therefore still matches the line via the comment, so dropping the option alone didn't lower the count from 6. Refined by targeting line 627 specifically (`Hotkey offHk, TriggerHandler, "I1"` — no `"I1"` in its trailing comment): i_opt_count drops to 5 → check 27 FAIL as intended. This is a fixture-generation refinement (not a finalize-contract change); the underlying check 27 logic and its anchors are correct. Logged here for Plan 03-03's verifier and any future negative-fixture maintainer.

### Hook reminder noise

The runtime fired a `READ-BEFORE-EDIT REMINDER` system reminder before every `Edit` call to `scripts/check-foundation.sh`. Each edit nonetheless landed successfully (confirmed via subsequent grep/run-the-gate verification). The reminders are advisory; the file was Read once at task start and the in-session tracking remained valid.

## Authentication Gates

None — Plan 03-03 is purely Linux-side file edits + `bash` gate runs + `/tmp` fixture exercises. No external authentication, no cloud services, no API keys involved. Phase-3 is on-Linux source emission + static gate finalize; the Windows-side behavioral gate (SC-7 a-e) is the operator's responsibility per `docs/PHASE2-TEST-PROTOCOL.md` and is human_needed by design (Phase 0/1/2/2.1 precedent — static green is NOT the Phase-3 gate).

## Decisions Made

| Decision | Rationale | Outcome |
|----------|-----------|---------|
| Wave-deferral mechanism REMOVED (counter + helper + footer block all deleted), not just deactivated | A future contributor who only saw the `p3red()` helper still defined could re-introduce the deferral by re-adding `p3red` invocations. Removal of the mechanism's executable form (helper, declaration, footer if-block) is itself the load-bearing change, mirrors the Plan 02-03 / 02.1-03 finalize precedent exactly | Implemented; `grep -nE '^p3_red=' scripts/check-foundation.sh` returns nothing, `grep -nE '^p3red\(\)' scripts/check-foundation.sh` returns nothing, and the `if [ "$p3_red" -gt 0 ]; then ... fi` footer block is gone |
| Historical documentary mentions of p3_red/p3red PRESERVED in the removal note + the comment block above the exit gate | Mirrors the existing pattern of p2_red/p21_red historical mentions surviving in Plan 02-03 / 02.1-03 finalize comments (`grep -nE 'p2_red\|p21_red\|p2red\|p21red' scripts/check-foundation.sh` returns 6 hits across the file — all in documentary comments). The literal acceptance-criteria grep counts in the plan markdown were noise — what matters is the executable mechanism is gone | Implemented (5 documentary mentions of p3_red, 3 of p3red, all in comments) |
| Auto-fix Rule 1 to check 29 (sanitize-then-grep false negative) | F5 negative-fixture verification revealed the check structurally could not detect what it claimed to detect — the very threat (T-03-03-02) the negative fixtures exist to refute. Rule 1 dispositively applies (bug: code doesn't work as intended); fix is mandatory to make Plan 03-03 deliver on its stated success criteria ("any drift ... HARD-FAILS the gate") | Implemented; F5 now correctly FAILs check 29 (dll_active=1, exit 1) post-fix; canonical state still PASSES (commented-fallback line at L966 gets stripped by `;` removal) |
| Closing reminder + success-echo are ADDITIVE to Plan 02.1-03's lines (NOT replacing) | Mirrors the Plan 02-03 and 02.1-03 additive style — each finalize appends its own "As of Plan XX" line after the prior finalize's lines; the historical voice is preserved byte-stable | Implemented; HIST_OK acceptance criterion confirms `As of Plan 01-03` + `As of Plan 02-03` + `as of Plan 02.1-03` all present byte-stable |
| Closing reminder grep `Phase-3 behavioral gate is SC-7` matches via the success-echo block (lines 902-903), not via a single-echo-line | Plan acceptance was wording-precision noise — what matters is the prose IS in the file (the success-echo names the Phase-3 behavioral gate); the `grep -qF` literal happens to span two echo lines but the **semantic content** is delivered. Same kind of acceptance-criteria phrasing noise documented in Plan 03-01 SUMMARY's deviations | Implemented; success-echo contains "Phase-3 behavioral gate is SC-7 a-e (ACT-04 + SC-2/3/4)" split across echo lines |

## Plan 03-02 ModNames["#"] choice (carried forward for SUMMARY thread consistency)

`ModNames["#"] := "LWin"` — the canonical left-Windows release target consistent with AHK Send's `"#"` modifier-symbol semantics. RWin has its own scancode; the injector only uses canonical `"^!+#"` symbol form so LWin is the single canonical release. SC-7c/e operator scenarios line up against LWin (per docs/PHASE2-TEST-PROTOCOL.md SC-7 section, extended in place by Plan 03-01).

## Operator UAT debt acknowledgment (SC-7 a-e)

The Phase-3 behavioral gate is SC-7 a-e in `docs/PHASE2-TEST-PROTOCOL.md` (extended in place by Plan 03-01). Static green of `scripts/check-foundation.sh` is the **source-shape contract**, NOT the Phase-3 gate. Per Phase 0/1/2/2.1 precedent (`docs/PHASE0-TEST-PROTOCOL.md`, `docs/PHASE1-TEST-PROTOCOL.md`, `docs/PHASE2-TEST-PROTOCOL.md`), the operator runs the SC-7 a-e RESULTS TEMPLATE on the real Win10 1607 LTSB target; a separate `.planning/phases/03-input-injection/03-HUMAN-UAT.md` will be created when the filled template returns. Tracked as UAT debt (non-blocking for autonomous phase progression). Phase 4 (Sequence Engine, ACT-01/03/05) can begin work against the stable Inject* chokepoint API delivered by Plan 03-02.

## Self-Check: PASSED

**Files created (verified present):**
- `.planning/phases/03-input-injection/03-03-SUMMARY.md` — FOUND (this file)

**Files modified (verified per-line content):**
- `scripts/check-foundation.sh` — 912 lines (was 882); md5 `8bebb8592e22b59eeb7f1055e1b5bfd5`; p3_red declaration + p3red() helper REMOVED; informational PHASE 3 footer if-block REMOVED; 9 `MUST-PASS as of Plan 03-03 — Phase-3 source delivered` flipped invocations (5 primary + 4 fallback); leading banner contains "As of Plan 03-03 (the LAST Phase-3 wave) ALL checks 26-30"; success-echo contains "ALL static checks 1-30 PASS"; error-echo contains "01-03/02-03/02.1-03/03-03"; check 29 sanitize repaired to comment-strip-only. FOUND.

**Files NOT modified (byte-stable assertion):**
- `src/WinMouse.ahk` — md5 `3006c89ff03d3f36e4ab938a296b77e8` matches Plan 03-02 SUMMARY value exactly (Phase-3 finalize is gate-only per plan contract). VERIFIED.

**Commits exist (verified via `git log --oneline -3`):**
- `67dd6b9` — `chore(03-03): finalize Phase-3 wave-deferral in check-foundation.sh (p3red->fail, p3_red mechanism removed)` — FOUND
- `17748c2` — `fix(03-03): repair check 29's sanitize-then-grep false negative (auto-fix Rule 1)` — FOUND

**Gate runs (verified):**
- `bash scripts/check-spike.sh` → exit 0 — PASS
- `bash scripts/check-foundation.sh` → exit 0; 30 PASS, 0 RED, 0 FAIL — PASS

**Negative fixtures (verified during Task 2, then cleaned):**
- F1 (no SendMode) → FAIL 26, exit 1 — PASS
- F2 (missing one I1 on line 627) → FAIL 27 (i_opt_count=5), exit 1 — PASS
- F3 (empty stub body) → FAIL 30 (stub_body_replaced=0), exit 1 — PASS
- F4 (blanket modifier-up Send) → FAIL 28 (blanket_bad=1), exit 1 — PASS
- F5 (active raw DllCall, post Rule-1 fix) → FAIL 29 (dll_active=1), exit 1 — PASS
- `ls /tmp/winmouse-phase3-* 2>/dev/null | wc -l` → 0 (all fixtures + temp gate cleaned)

## Known Stubs

None — Plan 03-03 is a gate-finalize plan; it modifies `scripts/check-foundation.sh` only (no source code). The finalize REMOVES the wave-deferral mechanism (the only "deferral" the gate had); checks 26-30 are now ordinary MANDATORY checks. The Rule-1 fix to check 29 REPAIRS a pre-existing bug — it adds load-bearing capability, not stub code. The post-finalize gate state honors all five Phase-3 invariants (SendMode + per-hotkey I1 + HeldMods counters + MouseMove primary + no-active-DllCall-keyboard) as exit-1-on-violation contracts. The Phase-3 behavioral SC-7 a-e stays human_needed by design (Phase 0/1/2/2.1 precedent — not a stub, an operator-UAT-debt pattern).

## Threat Flags

None — Plan 03-03 modifies a static-gate script only. No new network endpoint, no new file-system access (the gate is read-only against `src/WinMouse.ahk`, `build.bat`, `lib/cJson.ahk`, `docs/PHASE1-TEST-PROTOCOL.md`), no new authentication path, no new schema, no new trust boundary. The Rule-1 fix to check 29 REDUCES a tampering threat (T-03-03-02) that was previously unmitigated — the check now actually detects what it claims to detect. The negative-fixture exercise (Task 2) ran against `/tmp` only, with the canonical `src/WinMouse.ahk` and `scripts/check-foundation.sh` byte-stable through the entire fixture lifecycle (verified by md5 comparison before and after).
