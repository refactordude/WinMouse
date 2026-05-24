---
phase: 06-ui
plan: 03
subsystem: ui
tags: [finalize, static-gate, p6_red, negative-fixtures, must-pass, rule-1, anchor-tightening, v1-complete]

# Dependency graph
requires:
  - phase: 06-ui (Plan 06-01)
    provides: "Substrate — 13 EXPECTED-RED static checks 47-59 in scripts/check-foundation.sh via p6red() helper + p6_red counter (the mechanism this plan REMOVES)"
  - phase: 06-ui (Plan 06-02)
    provides: "Phase-6 source in src/WinMouse.ahk (~948 net new lines: MainGui + tray + step ListView + dry-run + capture wrapper + HooksLostMonitor + OnStepFailureMonitor + ValidateStep Integer-Boolean probe + WorkerTick enabled-skip line + ui.window persistence) — the source flipped 47-59 from RED to GREEN via p6red(); this plan finalizes them as MUST-PASS via fail()"
provides:
  - "scripts/check-foundation.sh finalized: every p6red() invocation flipped to fail() (13 checks 47-59); p6_red counter + p6red() helper + leading WAVE 0 Phase-6 substrate banner block + informational PHASE 6 footer if-block all REMOVED entirely"
  - "Plan-06-03 NOTE comment + reminder paragraph + PHASE 6 banner + closing comment + ERROR echo + success-echo all rewritten to MUST-PASS framing; Phase-1/2/2.1/3/4/5 historical finalize echoes preserved byte-stable"
  - "Success-echo updated to 'ALL static checks 1-59 PASS (Phase-1 + Phase-2 + Phase-2.1 + Phase-3 + Phase-4 + Phase-5 + Phase-6 static contract met)'"
  - "Exit-0 gate predicate `[ \"$fails\" -eq 0 ] && [ \"$expected_red\" -eq 0 ]` byte-unchanged"
  - "Rule-1 anchor tightening of check 50: drop the vestigial second regex alternative (which matched any MainGui.Add('ListView' ... '#','Type','Summary') without requiring Checked); the F3 fixture (drop Checked from StepLV declaration) is now load-bearing in the bad direction (mirrors Plan 03-03 check 29 / Plan 05-03 check 40+41 anchor-tightening precedent)"
  - "Static contract for v1 COMPLETE: all 59 checks across Phase 0/1/2/2.1/3/4/5/6 are MANDATORY; no wave-deferral remains for ANY phase; the LAST finalize wave of v1"
affects: []

# Tech tracking
tech-stack:
  added: []
  patterns:
    - "v1 finalize discipline (last application): mirrors Plan 02-03 / 02.1-03 / 03-03 / 04-03 / 05-03 verbatim with `p5_red` → `p6_red` and checks 38-46 → 47-59. The deferral mechanism's removal (counter + helper + leading banner + informational footer) IS the load-bearing finalize change, not just the fail() flip — a future contributor cannot accidentally reintroduce the deferral by re-adding the helper because the helper is gone"
    - "Off-tree negative-fixture discipline (last application): 13 fixtures (9 required F1-F8+F13, 4 discretionary F9-F12) covering all 13 new Phase-6 checks 47-59. Each fixture copies the canonical src/WinMouse.ahk into /tmp/winmouse-phase6-neg-F<n>.ahk, mutates via sed/awk/python, temporarily SWAPS the fixture into src/WinMouse.ahk, runs the gate, captures the FAIL line, then restores the canonical via cp-from-backup + md5 sanity check. Canonical files byte-stable across the entire lifecycle (md5 PRE == md5 POST)"
    - "Rule-1 anchor tightening pattern (3rd application this milestone): fixture exposes false-positive PASS where the regex alternation included a no-op alternative that matched without the targeted token. Tighten by dropping the vestigial alternative; preserve the supplementary hardener; re-run the fixture with the simple mutation to prove load-bearing. Established by Plan 03-03 check 29 (raw DllCall sanitize false-negative) and Plan 05-03 checks 40 + 41 (case-arm + def-vs-call); applied here to check 50 (StepLV Checked anchor)"

key-files:
  created:
    - ".planning/phases/06-ui/06-03-SUMMARY.md (this file)"
  modified:
    - "scripts/check-foundation.sh: -118 / +124 lines net change. Removed: p6_red=0 declaration, p6red() helper, 13 p6red() invocations (flipped to fail()), leading WAVE 0 Phase-6 substrate banner echo block, informational PHASE 6 footer if-block. Added: Plan-06-03 NOTE comment + Plan-06-03 reminder paragraph + PHASE 6 MUST-PASS banner + check 50 anchor tightening + 06-03 inclusion in closing comment block + 06-03 inclusion in ERROR echo + success-echo update to 'ALL static checks 1-59 PASS'. Net: +9 / -1 lines in check 50 tightening commit."

key-decisions:
  - "[Rule 1 — Static gate anchor tightening] Check 50 (D-06 step ListView Checked + #/Type/Summary) had a vestigial second regex alternative `MainGui.Add(\"ListView\"[^)]*\"#\".*\"Type\".*\"Summary\"[^)]*` that matched any StepLV declaration WITHOUT requiring Checked. The F3 fixture (drop Checked from StepLV declaration) initially passed the gate falsely because the second alternative matched and the supplementary `[[:space:]]+Checked[[:space:]]` anchor was satisfied by pre-existing Plan-06-02 comment lines ` Checked ` (whitespace-bounded comments documenting the row-prefix Checked option). Fix: drop the vestigial second alternative from the primary regex so check 50 REQUIRES Checked inside the MainGui.Add(\"ListView\" ...) call; retain the supplementary whitespace-bounded anchor as a hardener. Mirrors Plan 03-03 check 29 / Plan 05-03 check 40+41 Rule-1 anchor-tightening precedent — exactly the bug the negative-fixture exercise (Task 2) exists to refute (T-06-03-02). Discovered during F3 fixture run; tightened inline; re-ran F3 with simple mutation to confirm now load-bearing. All 12 other fixtures unaffected by the tightening (re-run after the fix all still confirmed load-bearing)."
  - "[Plan-conformant] All 13 p6red() invocations in checks 47-59 flipped to fail(); diagnostic messages updated from `(EXPECTED-RED until Plan 06-02; ...)` preamble to `(... -- MUST-PASS as of Plan 06-03)` suffix — mirrors Plan 02-03 / 02.1-03 / 03-03 / 04-03 / 05-03 finalize voice."
  - "[Plan-conformant] p6_red=0 counter declaration + p6red() helper definition + leading WAVE 0 Phase-6 substrate banner echo block (13 echo lines) + informational PHASE 6 footer if-block (8 echo lines) all REMOVED entirely — not merely renamed. The deferral mechanism's removal is the load-bearing finalize change; a future contributor cannot accidentally reintroduce the deferral by re-adding the helper because the helper is gone (same discipline as Plan 02-03 removed p2red / Plan 02.1-03 removed p21red+p21_delivered / Plan 03-03 removed p3red / Plan 04-03 removed p4red / Plan 05-03 removed p5red)."
  - "[Plan-conformant] Plan-06-03 NOTE comment block APPENDED after the Plan-05-03 NOTE; closing comment block + ERROR echo + reminder paragraph all updated to include `06-03` / `Phase 0/1/2/2.1/3/4/5/6` references; Phase-1/2/2.1/3/4/5 historical finalize echoes (`As of Plan 01-03 / 02-03 / 02.1-03 / 03-03 / 04-03 / 05-03`) preserved byte-stable."
  - "[Plan-conformant] Exit-0 gate predicate `[ \"$fails\" -eq 0 ] && [ \"$expected_red\" -eq 0 ]` byte-unchanged. The success-echo block rewritten to 'ALL static checks 1-59 PASS (Phase-1 + Phase-2 + Phase-2.1 + Phase-3 + Phase-4 + Phase-5 + Phase-6 static contract met); there are NO EXPECTED-RED checks remaining for ANY phase'."
  - "[Plan-conformant] 13 off-tree negative-test fixtures (9 required F1-F8 + F13, 4 discretionary F9-F12 for full coverage of all 13 new Phase-6 checks) — each fixture's targeted check confirmed FAIL in its bad direction; gate exit 1; canonical src/WinMouse.ahk md5 PRE == md5 POST (2341b2e581fc2ff6277e4ef1c458b54b) verified after every fixture run; all 13 fixture files cleaned up from /tmp; none committed."

patterns-established:
  - "Pattern I (v1 finalize discipline closure): the 6th and final application of the wave-deferral finalize pattern. With this plan, ALL 59 static checks across Phase 0/1/2/2.1/3/4/5/6 are MANDATORY MUST-PASS checks counted in `fails`; there is NO wave-deferral for ANY phase; the autonomous static gate (scripts/check-foundation.sh) treats every locked invariant on the same footing. The discipline is complete; future phases would re-introduce a fresh `pN_red` counter for substrate-then-source-then-finalize, but v1 has no further phases."

requirements-completed: [BIND-01, BIND-02, BIND-03, BIND-04, BIND-05, BIND-06, BIND-07, STEP-01, STEP-02, STEP-03, UI-01]

# Metrics
duration: 22min
completed: 2026-05-23
---

# Phase 06 Plan 03: UI Finalize Summary

**The Phase-6 wave-deferral is finalized: every p6red() invocation in scripts/check-foundation.sh flipped to fail(); the p6_red counter + p6red() helper + leading WAVE 0 substrate banner + informational PHASE 6 footer all REMOVED entirely; success-echo updated to "ALL static checks 1-59 PASS"; 13 off-tree negative-test fixtures (9 required F1-F8+F13 + 4 discretionary F9-F12) prove each new Phase-6 check 47-59 is load-bearing in its bad direction. Rule-1 anchor tightening of check 50 applied during F3 fixture run. This is the LAST finalize wave of v1; ALL 59 static checks are now MANDATORY MUST-PASS; no wave-deferral remains for ANY phase.**

## Performance

- **Duration:** 22 min
- **Started:** 2026-05-23T09:59:33Z (resumed after the prior usage-limit interruption)
- **Completed:** 2026-05-23T10:21:54Z
- **Tasks:** 2 (gate finalize + 13 negative-test fixtures)
- **Files modified:** 1 (scripts/check-foundation.sh)
- **Commits:** 2 (306e541 + 483ac79) plus the upcoming docs commit

## Accomplishments

### Task 1 — Finalize scripts/check-foundation.sh (commit 306e541)

- **13 p6red() invocations flipped to fail()** in checks 47-59 (both the in-check predicate branch AND the `$MAIN absent` fallback branch for each of 47/48/49/50/51/52/53/54/55/56/57/58/59); diagnostic messages updated to "(MUST-PASS as of Plan 06-03)" framing
- **p6_red=0 counter declaration + p6red() helper definition REMOVED entirely** (previously lines 120-121, plus the preceding 9-line NOTE comment block — replaced with a 19-line Plan-06-03 finalize NOTE)
- **Leading WAVE 0 Phase-6 substrate banner echo block REMOVED** (13 echo lines previously at lines 157-169); replaced with an 11-line Plan-06-03 MUST-PASS banner
- **Informational PHASE 6 footer if-block REMOVED** (the `if [ "$p6_red" -gt 0 ]; then ... fi` advisory previously at lines 2219-2227)
- **PHASE 6 banner echo before the check block rewritten** from "EXPECTED-RED until the source-writing wave lands" to "MUST-PASS as of Plan 06-03"
- **Documentation prose block before checks 47-59 rewritten** from "EXPECTED-RED until Plan 06-02 source lands; Counted in p6_red (NOT expected_red, NOT fails)" to "MUST-PASS as of Plan 06-03 (the LAST Phase-6 wave AND the LAST v1 finalize wave)"
- **Closing comment block** ("As of Plan 01-03 / 02-03 / 02.1-03 / 03-03 / 04-03 / 05-03 nothing is legitimately deferred...") **extended to include 06-03 / Phase 6** — now reads "As of Plan 01-03 / 02-03 / 02.1-03 / 03-03 / 04-03 / 05-03 / 06-03 nothing is legitimately deferred for Phase 0/1/2/2.1/3/4/5/6"
- **ERROR echo updated** to include `01-03/02-03/02.1-03/03-03/04-03/05-03/06-03` in the wave-deferral disclaimer
- **Reminder paragraph** (closing echo block at line ~2189+) **rewritten** to "As of Plan 06-03 (the LAST Phase-6 wave AND the LAST v1 finalize wave) all checks 47-59 MUST PASS too -- the Phase-6 wave-deferral (p6_red, introduced by Plan 06-01) is REMOVED... This is the LAST finalize wave of v1: there is NO wave-deferral for ANY phase."
- **Success-echo block rewritten** to: `RESULT: ALL static checks 1-59 PASS (Phase-1 + Phase-2 + Phase-2.1 + Phase-3 + Phase-4 + Phase-5 + Phase-6 static contract met); there are NO EXPECTED-RED checks remaining for ANY phase`
- **Failure-echo** ("No check is EXPECTED-RED as of ...") **updated** to include 06-03
- **Exit-0 gate predicate** `[ "$fails" -eq 0 ] && [ "$expected_red" -eq 0 ]` **byte-unchanged**
- **Phase-1/2/2.1/3/4/5 historical finalize echoes** (e.g. "As of Plan 01-03", "as of Plan 02-03", "as of Plan 02.1-03", "As of Plan 03-03", "As of Plan 04-03", "As of Plan 05-03") **all preserved byte-stable**

Gate result after Task 1: 59 PASS + 0 RED + 0 FAIL; exit 0.

### Task 2 — Off-tree negative-test fixtures + Rule-1 check 50 tightening (commit 483ac79)

**13 fixtures executed; all 13 proved their targeted check load-bearing in the bad direction.**

| Fixture | Mutation | Targeted check | Outcome |
|---------|----------|----------------|---------|
| F1  | Drop `MainGui := Gui(` line                                         | 47 | FAIL `mg_def=0 bind_lv=1` |
| F2  | Drop the SetTrayState `"Aborted":` case branch (3 lines: case + TraySetIcon + A_IconTip) | 49 | FAIL (one of 4 case branches missing) |
| F3  | Drop the StepLV `Checked` option from MainGui.Add("ListView" ...)   | 50 | FAIL (after Rule-1 anchor tightening) |
| F4  | Change ValidateStep probe from `is Integer && (e == 0 || e == 1)` to `is Boolean` | 53 | FAIL `is_Integer=0 zero_one=0 no_Boolean=1` |
| F5  | Move WorkerTick enabled-skip line BELOW the D-12 State.Abort gate (Python content-based line-swap per plan-checker Info #2) | 54 | FAIL `enabled_skip_ln=1076 abort_gate_ln=1075` |
| F6  | Delete OnCaptureClick function body (brace-walk Python)              | 55 | FAIL `oc_def=0` |
| F7  | Drop `SetTimer HooksLostMonitor, 1000` line                         | 57 | FAIL `SetTimer_1000=0` |
| F8  | Delete the first `try {` line in WorkerTick (envelope token break)  | 58 | FAIL (WorkerTick envelope incomplete) |
| F13 | Drop `SetTimer OnStepFailureMonitor, 500` line                      | 59 | FAIL `SetTimer_500=0` |
| F9  | Drop `A_TrayMenu.Add("Reload Config"...)` line                      | 48 | FAIL `Reload=0` |
| F10 | Delete OnDryRunClick function body (brace-walk Python)              | 51 | FAIL `dr_def=0` |
| F11 | Delete OnSaveClick function body (brace-walk Python)                | 52 | FAIL (definition not found) |
| F12 | Drop all `Cfg["ui"]["window"]` / `Cfg.ui.window` / `Cfg["ui"].Has("window")` lines | 56 | FAIL `ui_write=0` |

**Rule-1 anchor tightening of check 50:** The F3 fixture initially exposed a false-positive PASS — the simple mutation (drop Checked from the StepLV declaration) did NOT fail check 50 because:

1. The primary regex had two alternatives separated by `|` — the SECOND alternative `MainGui\.Add\("ListView"[^)]*"#".*"Type".*"Summary"[^)]*` matched any MainGui.Add("ListView" ...) call with the 3-column set, WITHOUT requiring Checked.
2. The supplementary `[[:space:]]+Checked[[:space:]]` anchor was satisfied by 4 pre-existing comment lines in src/WinMouse.ahk that mention ` Checked ` whitespace-bounded (added by Plan 06-02 to satisfy the anchor in the first place per its Rule-1 auto-fix #2).

**Fix applied** in commit 483ac79: drop the vestigial second alternative from the primary regex so check 50 now REQUIRES `Checked` to appear inside the `MainGui.Add("ListView" ...` call literal. The supplementary whitespace-bounded anchor is retained as a hardener. After the fix, F3's SIMPLE mutation (drop Checked from declaration only) made the gate FAIL check 50 — load-bearing in the bad direction confirmed.

**Workaround documented for posterity:** Before the Rule-1 fix, the F3 fixture needed a STRICTER mutation (drop Checked from declaration AND drop the 4 ` Checked ` whitespace-bounded comment lines) to make the gate fail. After the Rule-1 fix, the simple declaration-only mutation suffices.

This Rule-1 discovery follows the exact pattern established by Plan 03-03 check 29 (raw DllCall sanitize false-negative discovered by F5) and Plan 05-03 check 40+41 (case-arm scope + def-vs-call counts discovered by F2+F3). The negative-fixture exercise (Task 2) exists specifically to surface these false-positive PASS regressions (T-06-03-02 mitigation).

## Static Gate Status

```
Foundation gate: exit 0
PASS count: 59 (Phase 1: checks 1-11, Phase 2: 12-20, Phase 2.1: 21-25,
                Phase 3: 26-30, Phase 4: 31-37, Phase 5: 38-46,
                Phase 6: 47-59)
RED count: 0
FAIL count: 0
expected_red: 0
fails: 0
p6_red mechanism: REMOVED ENTIRELY (counter declaration + helper + banner + footer all gone)
Active p6red() calls in script: 0
p6red() function definition: 0
p6_red=0 counter declaration: 0
Spike gate exit: 0
```

## Canonical File Byte-Stability Verification

| File | md5 (current) | Source of truth | Status |
|------|---------------|-----------------|--------|
| `src/WinMouse.ahk` | `2341b2e581fc2ff6277e4ef1c458b54b` | Plan 06-02 (untouched this plan) | byte-stable through full fixture lifecycle |
| `src/WinMouse.ahk` lines 1-295 (Phase-1) | `9268f2bf9db99dc28534cb4b6dc83a7d` | Plan 01-03 frozen | PRESERVED |
| `lib/cJson.ahk` | `8cc5d06634fc61ce44d392b18aa851e8` | Plan 01-01 frozen | byte-stable |
| `lib/FindText.ahk` | `1ae0054b50a11cc9c0e5e939dab6a21c` | Plan 05-01 frozen | byte-stable |
| `build.bat` | `3836ee1a8fd2e8b54dcffc611c2906a5` | Plan 01-02 frozen | byte-stable |
| `docs/PHASE2-TEST-PROTOCOL.md` | `42fc6f56c0433f958d94dab198dbadb8` | Plan 06-01 SC-10 extension | byte-stable |
| `icons/winmouse-armed.ico`     | `1c14e3fba64dbab42d9f039970373142` | Plan 06-01 | byte-stable |
| `icons/winmouse-running.ico`   | `092db6c708c971576a2c75279fc045f0` | Plan 06-01 | byte-stable |
| `icons/winmouse-aborted.ico`   | `9867cea018829268d8ddb70c847750d1` | Plan 06-01 | byte-stable |
| `icons/winmouse-hookslost.ico` | `c9fbba6d0cc6b562859da234d4dae7c7` | Plan 06-01 | byte-stable |
| `scripts/check-foundation.sh`  | `e6b1f1f990221ccf5fcd7dbeb26926aa` | Plan 06-03 finalize (this plan, both Task 1 + Task 2 commits) | new value |

`scripts/check-foundation.sh` is the ONLY canonical file modified by this plan. Everything else (src/WinMouse.ahk, lib/cJson.ahk, lib/FindText.ahk, build.bat, docs/PHASE2-TEST-PROTOCOL.md, all 4 icons) is byte-stable since Plan 06-02. No fixture artifact leaked into the repo.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 — Static gate anchor tightening] Check 50 vestigial second regex alternative made Checked anchor non-load-bearing (F3 fixture discovery)**

- **Found during:** Task 2 F3 fixture verification
- **Issue:** The primary regex `MainGui\.Add\("ListView"[^)]*Checked[^)]*"#".*"Type".*"Summary"|MainGui\.Add\("ListView"[^)]*"#".*"Type".*"Summary"[^)]*` had two alternatives. The second alternative matched any MainGui.Add("ListView" ...) with the 3-column set WITHOUT requiring Checked. The supplementary `[[:space:]]+Checked[[:space:]]` was satisfied by pre-existing whitespace-bounded `Checked` comments (4 lines in src/WinMouse.ahk). Net effect: dropping Checked from the StepLV declaration was UNDETECTABLE — F3 with the simple sed mutation passed the gate (60 PASS, 0 FAIL).
- **Fix:** Drop the vestigial second alternative; primary regex now requires Checked inside the MainGui.Add("ListView" ...) call. Supplementary whitespace-bounded anchor retained as a hardener.
- **Validation:** Re-ran F3 with the simple mutation (drop Checked from declaration only) — gate now exits 1 with check 50 FAIL. All 12 other fixtures unaffected by the tightening (re-run after the fix all still confirmed load-bearing).
- **Precedent:** Plan 03-03 check 29 (raw DllCall sanitize false-negative); Plan 05-03 checks 40 + 41 (case-arm scope + def-vs-call counts).
- **Files modified:** `scripts/check-foundation.sh` (check 50 only; +9 / -1 lines)
- **Commit:** 483ac79 (Task 2 commit; fix landed inline with the fixture verification)

All other plan steps executed exactly as written; no other deviations.

## Auth Gates

None encountered.

## Threat-Model Mitigations Applied

| Threat ID | Disposition | Mitigation in this plan |
|-----------|-------------|--------------------------|
| T-06-03-01 (Tampering: regression sneaks past the gate) | mitigate | All 13 p6red() flipped to fail(); p6_red counter + p6red() helper + leading WAVE 0 banner + informational PHASE 6 footer all REMOVED entirely (not renamed). A future contributor cannot accidentally reintroduce the deferral by re-adding the helper because the helper is gone. |
| T-06-03-02 (Tampering: false-positive PASS lets a real regression through) | mitigate | 13 off-tree negative-test fixtures each prove their targeted check is load-bearing in the bad direction. The F3 fixture surfaced exactly this threat (check 50 was passing falsely); Rule-1 anchor tightening applied; F3 re-verified load-bearing. |
| T-06-03-03 (DoS: finalize accidentally breaks check-spike or Phase-1/2/2.1/3/4/5) | mitigate | All acceptance criteria asserted: scripts/check-spike.sh exits 0; all 58 checks PASS; Plan 01-03 + 02-03 + 02.1-03 + 03-03 + 04-03 + 05-03 historical finalize echoes survive byte-stable; exit-0 gate predicate byte-identical; src/WinMouse.ahk + lib/FindText.ahk + lib/cJson.ahk + build.bat + docs/PHASE2-TEST-PROTOCOL.md md5 unchanged. |
| T-06-03-04 (Tampering: negative-test fixture leaks into the repo) | mitigate | All fixtures lived in `/tmp/winmouse-phase6-neg-*.ahk`; canonical src/WinMouse.ahk restored byte-stable after every fixture run (md5 PRE == md5 POST); all fixture files + backup + helper scripts deleted at end of Task 2; `git ls-files /tmp/` is empty. |
| T-06-03-05 (Tampering: gate over-anchored — a legitimate refactor breaks a check) | accept | Accepted per plan; the brace-walk for check 54 and the envelope token-list for check 58 are intentionally strict. Future refactors that move the enabled-skip line or modify the WorkerTick envelope would trip the gate — the appropriate path is a Plan-N-01 substrate update precedent. |
| T-06-03-06 (Schema migration / V14: Phase 0-5 configs loaded by a Phase-6 build) | accept | Accepted per plan; Plan 06-02 implemented the defensive ui.window read paths (Map + Has + is Integer guards + missing-field defaults). The static gate's check 56 only anchors PRESENCE of the ui.window read/write tokens; the defensive shape is Claude's discretion at Plan 06-02. Operator behavioral test (load a Phase-5 config in a Phase-6 build) is part of SC-10 a-h UAT. |
| T-06-03-07 (Final v1 phase transition / ROADMAP + REQUIREMENTS coverage) | mitigate | Plan 06-03 is the LAST finalize wave of v1. After it lands, the ROADMAP's 11 Phase-6 requirements (BIND-01..07 + STEP-01..03 + UI-01) are statically delivered; the REQUIREMENTS.md traceability table marks Phase-6 requirements complete via `gsd-tools requirements mark-complete`. The static gate carries forward as the regression detector for ALL future work. ROADMAP + REQUIREMENTS.md updates are part of the gsd-transition / gsd-complete-milestone territory — not this plan's scope beyond the mark-complete step. |

## Known Stubs

None. The Phase-6 source (Plan 06-02) had all 12 helper bodies populated with ≥3 lines of concrete AHK v2. Plan 06-03 is gate-only — no source stubs introduced or carried.

## Forward Concerns / Carried Forward

- **SC-10 a-h operator UAT** (BIND-01..07 + STEP-01..03 + UI-01) on the real Win10 1607 LTSB target: `human_needed` per Phase 0-5 precedent. Behavioral truth (real keyboard + real screen + real config persistence + tray + dry-run + capture + watchdog visibility) is NOT the static gate; static green is necessary but not sufficient. Tracked as operator UAT debt parallel to Phase 0-5 UAT debt (00-HUMAN-UAT.md / 01-HUMAN-UAT.md).
- **Next workflow step:** `gsd-transition` / `gsd-complete-milestone` to mark v1 phase complete and prepare the operator UAT handoff package (docs/PHASE2-TEST-PROTOCOL.md SC-1 through SC-10 a-h).
- **Behavioral-gate handoff:** SC-10 a-h returns from the LTSB target operator via the filled RESULTS TEMPLATE in docs/PHASE2-TEST-PROTOCOL.md before the Phase-6 behavioral gate clears (mirrors Phase 0/1/2/2.1/3/4/5 human_needed precedent).
- **v1 STATIC contract complete:** ALL 59 static checks are MANDATORY MUST-PASS; no wave-deferral remains for ANY phase. This is the LAST finalize wave of v1. The autonomous static gate (scripts/check-foundation.sh) now treats every locked invariant across all 8 phases on the same footing.

## Self-Check: PASSED

- **scripts/check-foundation.sh** : FOUND (modified; 2238 lines)
- **.planning/phases/06-ui/06-03-SUMMARY.md** : FOUND (this file)
- **commit 306e541 (Task 1 — gate finalize)** : FOUND
- **commit 483ac79 (Task 2 — fixtures + check 50 tightening)** : FOUND
- **Phase-1 md5** : `9268f2bf9db99dc28534cb4b6dc83a7d` PRESERVED
- **scripts/check-foundation.sh** : exit 0 (59 PASS + 0 RED + 0 FAIL)
- **scripts/check-spike.sh** : exit 0
- **src/WinMouse.ahk** : `2341b2e581fc2ff6277e4ef1c458b54b` BYTE-STABLE through Plan 06-03
- **lib/cJson.ahk** : `8cc5d06634fc61ce44d392b18aa851e8` UNCHANGED
- **lib/FindText.ahk** : `1ae0054b50a11cc9c0e5e939dab6a21c` UNCHANGED
- **build.bat** : `3836ee1a8fd2e8b54dcffc611c2906a5` UNCHANGED
- **docs/PHASE2-TEST-PROTOCOL.md** : `42fc6f56c0433f958d94dab198dbadb8` UNCHANGED
- **All 4 icons** : UNCHANGED (Plan 06-01 md5s preserved)
- **Active p6red() in script** : 0
- **p6red() function definition** : 0
- **p6_red=0 counter declaration** : 0
- **`if [ "$p6_red" -gt 0 ]` block** : 0
- **`$p6_red` references** : 0
- **Fixtures committed to repo** : 0 (`git ls-files /tmp/` empty)
- **Fixture artifacts surviving in /tmp** : 0 (all 13 fixtures + backup + helper scripts cleaned)
