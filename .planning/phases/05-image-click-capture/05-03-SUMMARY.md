---
phase: 05-image-click-capture
plan: 03
subsystem: testing
tags: [bash, gate, finalize, wave-deferral, negative-fixtures, p5_red-removal, ahk-v2, image-click]

# Dependency graph
requires:
  - phase: 05-image-click-capture
    plan: 01
    provides: "Vendored lib/FindText.ahk v9.1 (FINAL md5 1ae0054b50a11cc9c0e5e939dab6a21c) + 9 forward-looking Phase-5 static checks (38-46) anchored to executable AHK tokens via the p5_red wave-deferral counter + SC-9 a-f operator protocol in docs/PHASE2-TEST-PROTOCOL.md"
  - phase: 05-image-click-capture
    plan: 02
    provides: "Phase-5 source in src/WinMouse.ahk: #Include lib/FindText.ahk; IsAbsolutePath; ValidateImageFields + case \"image\": arm in ValidateStep; CaptureCoord + RegisterCaptureKey + dual-family Hotkey registration with \"I1\"; WorkerTick for-loop narrow exemption; DispatchStep(step, idx) signature + case \"image\": arm; DispatchImage + ReportStepFailure + FormatFailurePayload"
  - phase: 04-sequence-engine
    plan: 03
    provides: "Precedent for finalize discipline (p4_red removal pattern; F1-F5 off-tree fixture lifecycle; canonical-file byte-stability across fixture lifecycle via cp-backup-and-restore)"
  - phase: 03-input-injection
    plan: 03
    provides: "Precedent for finalize discipline + Rule-1 auto-fix at fixture-verification time (Plan 03-03 check 29 sanitize-then-grep false negative discovered during F5 verification)"
provides:
  - "Finalized Phase-5 static contract gate: checks 38-46 are MANDATORY (any missing/violating token forces exit 1); mirrors Plan 01-03 / 02-03 / 02.1-03 / 03-03 / 04-03 finalize discipline"
  - "Removed Phase-5 wave-deferral mechanism (p5_red counter + p5red() helper + WAVE 0 Phase-5 substrate banner block + informational PHASE 5 footer block) -- no remaining wave-deferral for ANY phase"
  - "Documented load-bearing proof: 6 off-tree negative-test fixtures (F1-F6, in /tmp NEVER committed) confirm each new Phase-5 check rejects its target violation; canonical src/WinMouse.ahk + lib/FindText.ahk byte-stable through the fixture lifecycle"
  - "Rule-1 auto-fix to checks 40 + 41 anchor patterns (under-anchored false-positive PASS surfaced by F2 + F3 fixtures): check 40 case-arm scan scoped to DispatchStep body (was unscoped, matched ValidateStep's case-image arm too); check 41 vif_called now requires >=1 non-definition occurrence (was satisfied by the function-header def line alone)"
affects:
  - "Phase 06 (UI / Step Builder): Phase-5 contract is now gate-enforced; any future regression that drops the lib/FindText.ahk #Include / drifts the lib/FindText.ahk md5 / drops DispatchImage / drops the case \"image\": arm in DispatchStep / drops ValidateImageFields call / drops CaptureCoord dual-family Hotkey / drops A_IconTip+SetTimer(...,-1) / drops the FindText( call inside DispatchImage / drops the 0.05 ambiguity literal / modifies a Phase-4 dispatcher helper HARD-FAILS the gate"
  - "Phase-5 behavioral closure: SC-9 a-f remains human_needed (Phase 0/1/2/2.1/3/4 precedent -- operator UAT on the real Win10 1607 LTSB target)"

# Tech tracking
tech-stack:
  added: []
  patterns:
    - "Finalize-via-removal: Plan 05-03 removes the p5_red counter declaration + p5red() helper + WAVE 0 banner block + informational PHASE 5 footer block entirely (not merely flipping p5red() to fail()); the removal IS the load-bearing change, preventing a future contributor from reintroducing the deferral by re-adding the helper. Same discipline Plan 02-03 / 02.1-03 / 03-03 / 04-03 applied"
    - "Off-tree fixture lifecycle (Option A copy-back, mirrors Plan 03-03 / 04-03 F-fixtures): cp src/WinMouse.ahk -> /tmp backup, cp lib/FindText.ahk -> /tmp backup, mutate canonical via sed/printf, run gate, assert exit 1 + specific FAIL on target check, restore canonical from backup; repeat per fixture; final cleanup deletes backups + fixture outputs; md5 stability asserted PRE/POST for both src/WinMouse.ahk and lib/FindText.ahk"
    - "Anchor-tightening Rule-1 auto-fix at fixture-verification time: when a fixture mutates the canonical and the gate fails to trip the expected check, that is a load-bearing under-anchor in the gate (NOT a fixture bug); the executor adjusts the gate anchor at execution time to add the missing precision (scoping case \"image\": to DispatchStep body via brace-walk; distinguishing call sites from def lines via grep count subtraction). Mirrors Plan 03-03 check 29 Rule-1 auto-fix discovery during F5"

key-files:
  created:
    - ".planning/phases/05-image-click-capture/05-03-SUMMARY.md (this file)"
  modified:
    - "scripts/check-foundation.sh: every p5red() invocation (9 primary checks + the bare-fallback p5red()s for $MAIN absent / DispatchImage not found / etc.) flipped to fail(); p5_red counter + p5red() helper + WAVE 0 Phase-5 substrate banner block + informational PHASE 5 footer if-block all REMOVED; Plan-05-03 NOTE comment appended after the Plan-04-03 NOTE; PHASE 5 comment block above checks 38-46 rewritten to MUST-PASS voice; PHASE 5 in-section banner echo rewritten; closing reminder echo block's Plan-05-01 paragraph rewritten to a Plan-05-03 finalize voice; success-echo rewritten to RESULT: ALL static checks 1-46 PASS naming SC-9 a-f as the Phase-5 behavioral gate; hard-failure ERROR message + tail historical comment + failure-echo updated to include 05-03 / Phase 5 / lib/FindText.ahk in the missing-artifact list. ADDITIONALLY (Task 2 Rule-1 auto-fix): check 40 case-arm scan scoped to DispatchStep body via brace-walk; check 41 vif_called distinguished from vif_def via call-count subtraction. Phase-1/2/2.1/3/4 checks (1-37) BYTE-IDENTICAL incl. check 25's Phase-1 md5 freeze 9268f2bf9db99dc28534cb4b6dc83a7d, checks 17/25/30's hook-handler-token-clean awk, checks 26-30's Phase-3 region byte-stable, checks 31-37's Phase-4 dispatcher cluster"

key-decisions:
  - "Used Option A (temporary copy-back) fixture lifecycle per plan recommendation -- symmetric with Plan 03-03 / 04-03 F-fixture lifecycle, restoration mechanically simple (cp backup back), md5 stability is the final acceptance assertion. Both src/WinMouse.ahk AND lib/FindText.ahk get a /tmp backup at the start (F1 needs lib/FindText.ahk swap-and-restore, F2-F6 need src/WinMouse.ahk swap-and-restore)"
  - "Rule-1 auto-fix to scripts/check-foundation.sh check 40 + check 41 during Task 2 fixture verification -- BOTH anchors were under-anchored and falsely PASSed when a real source regression was introduced. Check 40 case-arm scan was unscoped and matched ValidateStep's case-image arm at line 616 even when DispatchStep's case-image arm at line 1153 was deleted; fix scopes the grep to the DispatchStep body via the check-17/25/37 sanitize+brace-walk awk pattern. Check 41 vif_called was satisfied by the function-header definition line alone (`ValidateImageFields(step, nm, idx) {` at line 674), so deleting the actual call at line 617 silently PASSed; fix counts non-definition occurrences via grep -c total minus grep -c def, requires >=1 call site. Both fixes preserve canonical PASS behavior (46/46 PASS pre + post) and add bad-direction precision the fixtures expose. This is exactly the Plan 03-03 check 29 sanitize-then-grep false-negative discovery moment (a fixture exposing a gate gap) -- the plan explicitly anticipates this in its action block (\"a fixture that does not trip the expected check exposes a sanitize-then-grep false negative or a gap in the anchor pattern\")"
  - "Preserved exact Plan 04-03 finalize voice in all rewritten echo blocks and comment blocks (leading banner / Phase-5 in-section banner / closing reminder paragraph / NOTE comment / success-echo / ERROR-echo / tail historical comment) -- the only differences from a copy-paste of Plan 04-03's prose are: 5-isms swapped for 4-isms, 'SC-9 a-f' / 'ACT-02 + IMG-01..05 + STEP-04' / 'Image-Click & Capture' substituted where applicable, and the 'mirrors the Plan ... finalize' clause now lists Plan 01-03 8-9 / Plan 02-03 12-20 / Plan 02.1-03 21-25 / Plan 03-03 26-30 / Plan 04-03 31-37 in order"

patterns-established:
  - "Phase-5 finalize via gate-mechanism removal + off-tree negative-fixture proof: mirrors Plan 02-03 / 02.1-03 / 03-03 / 04-03 discipline -- the deferral mechanism (p5_red counter + p5red() helper + leading banner + informational footer) is REMOVED entirely, not merely flipped; load-bearing proof is established by off-tree fixtures (F1-F6 each demonstrate one Phase-5 check is load-bearing in its bad direction)"
  - "Fixture-discovery -> gate-anchor-tighten Rule-1 cycle (Plan 03-03 / 05-03 precedent): when an off-tree fixture mutates the canonical and the gate fails to trip the expected check, the gate is under-anchored. The fix lives in the gate (NOT the source), preserves canonical PASS behavior, adds bad-direction precision; commit the gate adjustment alongside the fixture verification record. Discovered: 1 case in Plan 03-03 (check 29 sanitize-then-grep), 2 cases in Plan 05-03 (check 40 case-arm scoping + check 41 call-vs-def distinguishing)"

requirements-completed: [ACT-02, IMG-01, IMG-02, IMG-03, IMG-04, IMG-05, STEP-04]
# Phase-5 requirements are STATICALLY delivered + gate-enforced. Behavioral
# SC-9 a-f remains human_needed via the SC-9 section in docs/PHASE2-TEST-PROTOCOL.md
# (Phase 0/1/2/2.1/3/4 precedent -- static green is necessary but not sufficient
# per Pitfall 8; SC-9b + SC-9c are the HIGH-priority "wrong click is worse than
# no click" invariants whose FAIL blocks shipping image-click regardless of how
# SC-9a/d/e/f score).

# Metrics
duration: ~15min
completed: 2026-05-23
---

# Phase 5 Plan 03: Image-Click & Capture — Finalize Summary

## One-liner

Phase-5 wave-deferral FINALIZED in `scripts/check-foundation.sh`: every `p5red()` flipped to `fail()` (checks 38-46 are now MANDATORY); `p5_red` counter + `p5red()` helper + leading WAVE 0 banner + informational PHASE 5 footer all REMOVED entirely (mirrors Plan 02-03 / 02.1-03 / 03-03 / 04-03 finalize discipline). Six off-tree negative-test fixtures (F1-F6) confirmed each new check load-bearing in its bad direction; Rule-1 auto-fixes tightened checks 40 + 41 anchors (under-anchored false-positive PASS surfaced by F2 + F3 fixtures, exactly per Plan 03-03 Rule-1 discovery precedent). 46/46 PASS, 0 RED, 0 FAIL. Phase-1 md5 frozen. src/WinMouse.ahk + lib/FindText.ahk byte-stable.

## Performance

- **Duration:** ~15 min
- **Tasks:** 2 (executed sequentially, committed atomically)
- **Files modified:** 1 (scripts/check-foundation.sh)
- **Files created:** 1 (this SUMMARY.md)
- **Commits:** 2 task commits

## Task Commits

| Task | Description | Commit |
|------|-------------|--------|
| 1 | feat(05-03): finalize Phase-5 wave-deferral in check-foundation.sh | `282c538` |
| 2 | test(05-03): verify Phase-5 checks 38-46 load-bearing via F1-F6 off-tree negative fixtures + Rule-1 anchor tightening | `a81cdff` |

## What Shipped — Task 1 (the on-disk finalize)

`scripts/check-foundation.sh` edited surgically. The Phase-1/2/2.1/3/4 contract (checks 1-37) is BYTE-IDENTICAL; the only changes are inside the Phase-5 block + the leading banner + the closing reminder + the success/failure echo blocks + the helper-declaration region.

### 1. p5red() invocations flipped to fail()

| Check | # call sites flipped | Notes |
|-------|---------------------|-------|
| 38 | 2 | Primary `p5red "38. D-23 #Include shape wrong..."` + `$MAIN` absent fallback |
| 39 | 2 | Primary md5-drift + `lib/FindText.ahk MISSING` fallback |
| 40 | 2 | Primary + `$MAIN` absent fallback |
| 41 | 2 | Primary + `$MAIN` absent fallback |
| 42 | 2 | Primary + `$MAIN` absent fallback |
| 43 | 2 | Primary + `$MAIN` absent fallback |
| 44 | 3 | Primary + `DispatchImage() not found` + `$MAIN` absent fallback |
| 45 | 3 | Primary + `DispatchImage() not found` + `$MAIN` absent fallback |
| 46 | 2 | Primary + `$MAIN` absent fallback |
| **Total** | **20** | Every Phase-5 p5red() invocation is now a fail() |

`(EXPECTED-RED until Plan 05-02;` → `(MUST-PASS as of Plan 05-03 — Phase-5 source delivered;`. Bare-fallback `(EXPECTED-RED until Plan 05-02)` → `(MUST-PASS as of Plan 05-03 — Phase-5 source delivered)`. Check 39 special-case had two distinct fallback variants (`if pre-vendor; otherwise...` for md5-drift; `until Plan 05-01 Task 1` for missing-file) — both flipped to the finalize voice.

### 2. p5_red mechanism REMOVED

- **Counter declaration `p5_red=0`** — DELETED.
- **Helper function `p5red() { printf '  RED   %s\n' "$1"; p5_red=$((p5_red + 1)); }`** — DELETED.
- **Comment block** that introduced the deferral ("Phase-5 (Image-Click & Capture) check legitimately RED until the source-writing wave lands…") — REPLACED with the Plan-05-03 NOTE comment documenting the removal (mirrors Plan 02-03's `NOTE: as of Plan 02-03 …`, Plan 02.1-03's, Plan 03-03's, Plan 04-03's).
- **Informational PHASE 5 footer if-block** (`if [ "$p5_red" -gt 0 ]; then echo "PHASE 5: ..." ... fi`) — DELETED entirely (mirrors Plan 02-03's removal of the p2_red footer, Plan 02.1-03's of p21_red, Plan 03-03's of p3_red, Plan 04-03's of p4_red).
- **Leading WAVE 0 Phase-5 substrate banner echo** ("WAVE 0 Phase-5 substrate: Plan 05-01 introduces checks 38-46 as EXPECTED-RED…") — REWRITTEN to the finalize voice ("As of Plan 05-03 (the LAST Phase-5 wave) ALL checks 38-46 MUST PASS too…").

Strict shape verification: `grep -cE 'p5_red=0|p5red\(\)' scripts/check-foundation.sh` returns 3 — **all three matches are inside `#` comment lines** (the Plan-05-03 NOTE comment and the comment block above checks 38-46 mention `p5red()/p5_red` historically). Active live-token check `grep -nE '^[^#]*p5red\(' scripts/check-foundation.sh` returns ZERO. Active function-definition check `grep -nE '^[[:space:]]*p5red\(\)' scripts/check-foundation.sh` returns ZERO. This mirrors the Plan 02-03 / 02.1-03 / 03-03 / 04-03 NOTE comments which similarly mention their own deferral tokens as historical prose.

### 3. Banner + comment-block + reminder rewrites

| Block | Before | After |
|-------|--------|-------|
| Leading banner echo (after Plan-04-03 banner) | "WAVE 0 Phase-5 substrate: Plan 05-01 introduces checks 38-46 as EXPECTED-RED…" | "As of Plan 05-03 (the LAST Phase-5 wave) ALL checks 38-46 MUST PASS too -- the Phase-5 wave-deferral is finalized (the p5_red mechanism Plan 05-01 introduced is REMOVED), mirroring the Plan 01-03 8-9 / Plan 02-03 12-20 / Plan 02.1-03 21-25 / Plan 03-03 26-30 / Plan 04-03 31-37 finalize…" |
| Comment block above Phase-5 check section | "EXPECTED-RED until Plan 05-02 source lands (Plan 05-03 finalizes 38-46 to MUST-PASS…). Counted in p5_red (NOT expected_red, NOT fails)…" | "MUST-PASS as of Plan 05-03 (the LAST Phase-5 wave). The wave-deferral is FINALIZED -- Plan 05-01 vendored lib/FindText.ahk + introduced the static substrate…; Plan 05-02 landed the Phase-5 source…; Plan 05-03 flipped the whole 38-46 set from p5red() to fail() and REMOVED the p5_red mechanism, mirroring the Plan 01-03 / 02-03 / 02.1-03 / 03-03 / 04-03 finalize discipline. Counted in `fails` -- any missing/violating token forces exit 1." |
| Phase-5 in-section banner echo | "PHASE 5 (Image-Click & Capture) checks 38-46 -- EXPECTED-RED until the source-writing wave lands…" | "PHASE 5 (Image-Click & Capture) checks 38-46 -- MUST-PASS as of Plan 05-03 (the LAST Phase-5 wave; Phase-5 source delivered by Plan 05-02; lib/FindText.ahk vendored by Plan 05-01). The Phase-5 wave-deferral is FINALIZED -- a missing/violating token forces exit 1…" |
| Closing reminder Plan-05-01 paragraph | "As of Plan 05-01 (the Phase-5 substrate wave) checks 38-46 are EXPECTED-RED via the NEW p5_red counter; Plan 05-02 turns them green; Plan 05-03 finalizes them and REMOVES p5_red…" | "As of Plan 05-03 (the LAST Phase-5 wave) all checks 38-46 MUST PASS too -- the Phase-5 wave-deferral (p5_red, introduced by Plan 05-01) is REMOVED. SC-9 a-f (Phase-5 ACT-02 + IMG-01..05 + STEP-04) behavior stays human_needed via the SC-9 section in docs/PHASE2-TEST-PROTOCOL.md (extended in place)." |
| Tail historical comment | "As of Plan 01-03 / 02-03 / 02.1-03 / 03-03 / 04-03 nothing is legitimately deferred for Phase 0/1/2/2.1/3/4…" | "As of Plan 01-03 / 02-03 / 02.1-03 / 03-03 / 04-03 / 05-03 nothing is legitimately deferred for Phase 0/1/2/2.1/3/4/5: any remaining expected_red RED is a genuinely-missing artifact (src/WinMouse.ahk / build.bat / lib/cJson.ahk / lib/FindText.ahk absent)… the Phase-5 p5red/p5_red deferral counter Plan 05-01 introduced is REMOVED (Plan 05-03 finalize)…" |
| ERROR (`expected_red > 0`) message | "MISSING (src/WinMouse.ahk / build.bat). No check is wave-deferred as of Plan 01-03/02-03/02.1-03/03-03/04-03; treating this as a hard failure." | "MISSING (src/WinMouse.ahk / build.bat / lib/cJson.ahk / lib/FindText.ahk). No check is wave-deferred as of Plan 01-03/02-03/02.1-03/03-03/04-03/05-03; treating this as a hard failure." |
| Success echo (gate exit 0) | "RESULT: ALL static checks 1-37 PASS (Phase-1 + Phase-2 + Phase-2.1 + Phase-3 + Phase-4 static contract met); Phase-5 38-46 may be EXPECTED-RED via p5_red until Plan 05-02 lands…" | "RESULT: ALL static checks 1-46 PASS (Phase-1 + Phase-2 + Phase-2.1 + Phase-3 + Phase-4 + Phase-5 static contract met); there are NO EXPECTED-RED checks remaining for ANY phase (the Phase-5 wave-deferral is finalized by Plan 05-03, mirroring the Phase-1 8-9 / Phase-2 12-20 / Phase-2.1 21-25 / Phase-3 26-30 / Phase-4 31-37 finalize); behavioral SCs stay human_needed -- NOT the gate… the Phase-5 behavioral gate is SC-9 a-f (ACT-02 + IMG-01..05 + STEP-04)…" |
| Failure echo (gate exit 1) | "No check is EXPECTED-RED as of Plan 02-03/02.1-03/03-03/04-03 -- every failure above is a genuine contract violation that must be fixed." | "No check is EXPECTED-RED as of Plan 02-03/02.1-03/03-03/04-03/05-03 -- every failure above is a genuine contract violation that must be fixed." |

### 4. Exit-0 gate predicate byte-identical

```bash
if [ "$fails" -eq 0 ] && [ "$expected_red" -eq 0 ]; then
```

Confirmed unchanged across Task 1 (the predicate is what GREEN means; the only thing that changed is what FILLS `fails` — checks 38-46 are now counted in `fails` instead of the separate `p5_red`).

## What Shipped — Task 2 (the off-tree negative-fixture proof + Rule-1 anchor tightening)

Six fixtures (F1-F6) executed in `/tmp` via Option A copy-back lifecycle (cp src/WinMouse.ahk + lib/FindText.ahk to /tmp backups; for each fixture: restore canonical from backup, mutate canonical, run gate, assert exit 1 + specific FAIL on the target check, observe other 45 checks still PASS). Canonical files (src/WinMouse.ahk, lib/FindText.ahk) are byte-stable PRE/POST the entire lifecycle (md5 sums asserted equal).

The plan permits Task 2 to surface Rule-1 auto-fix discoveries (the plan action block explicitly anticipates this: *"a fixture that does not trip the expected check exposes a sanitize-then-grep false negative or a gap in the anchor pattern"*). Two such Rule-1 auto-fixes landed during Task 2 — see Deviations below.

| Fixture | Mutation | Target check | Gate exit | Target FAIL | Other 45 checks | Outcome |
|---------|----------|--------------|-----------|-------------|-----------------|---------|
| F1 | `printf ' ' >> lib/FindText.ahk` — append a single byte (space) to drift the md5 | 39 (lib/FindText.ahk md5 freeze) | 1 | 1 | all 45 PASS | **F1_OK** |
| F2 | `sed -i '/^[[:space:]]*case "image":[[:space:]]*DispatchImage(step, idx)/d'` — delete the DispatchStep case-image arm at line 1153 | 40 (DispatchImage + case "image": in DispatchStep) | 1 | 1 | all 45 PASS | **F2_OK** (after Rule-1 anchor tightening) |
| F3 | `sed -i '/^[[:space:]]*ValidateImageFields(step, nm, idx)$/d'` — delete the ValidateImageFields call from ValidateStep image arm at line 617 (the helper definition at line 674 stays) | 41 (ValidateImageFields call + probes) | 1 | 1 | all 45 PASS | **F3_OK** (after Rule-1 anchor tightening) |
| F4 | `sed -i '/^[[:space:]]*Hotkey "\$\^+NumpadDel", CaptureCoord, "I1"/d'` — delete the NumLock-OFF alias CaptureCoord Hotkey registration at line 956 | 42 (CaptureCoord dual-family Hotkey + "I1") | 1 | 1 | all 45 PASS | **F4_OK** |
| F5 | `sed -i '/^[[:space:]]*ok := FindText(&fx, &fy/d'` — delete the FindText( call from DispatchImage wait-loop at line 1322 | 44 (DispatchImage wait-loop signature: A_TickCount + Sleep( + if (State.Abort) + FindText() | 1 | 1 | all 45 PASS | **F5_OK** |
| F6 | `sed -i 's\|ambiguity_margin := 0\.05\|ambiguity_margin := 0.5\|'` — relax the locked ambiguity margin from 0.05 to 0.5 | 45 (0.05 ambiguity literal + runner-up check) | 1 | 1 | all 45 PASS | **F6_OK** |

**Fixture cleanup:** `rm -f /tmp/winmouse-phase5-neg-backup-src.ahk /tmp/winmouse-phase5-neg-backup-findtext.ahk /tmp/winmouse-phase5-neg-F*.out` — zero leftovers in /tmp post-cleanup.

**Byte-stability proof:**

| File | Pre-Task-2 md5 | Post-Task-2 md5 | Stable |
|------|----------------|-----------------|--------|
| src/WinMouse.ahk | 7fc179ee5e42cc622d81c8b41b8a105a | 7fc179ee5e42cc622d81c8b41b8a105a | YES |
| lib/FindText.ahk | 1ae0054b50a11cc9c0e5e939dab6a21c | 1ae0054b50a11cc9c0e5e939dab6a21c | YES |
| Phase-1 region (lines 1-295) | 9268f2bf9db99dc28534cb4b6dc83a7d | 9268f2bf9db99dc28534cb4b6dc83a7d | YES (frozen) |
| scripts/check-foundation.sh | 2b99183f8c2fb98685ea03e4162f9eed (post-Task-1) | (different post-Rule-1 anchor tightening; +48/-7 lines) | Modified by Rule-1 (see Deviations) |

## Gate State (post Plan 05-03)

```
$ bash scripts/check-spike.sh; echo $?
0

$ bash scripts/check-foundation.sh; echo $?
[ ... checks 1-46 all PASS ... ]
RESULT: ALL static checks 1-46 PASS (Phase-1 + Phase-2 +
Phase-2.1 + Phase-3 + Phase-4 + Phase-5 static contract met);
there are NO EXPECTED-RED checks remaining for ANY phase (the
Phase-5 wave-deferral is finalized by Plan 05-03, mirroring the
Phase-1 8-9 / Phase-2 12-20 / Phase-2.1 21-25 / Phase-3 26-30 /
Phase-4 31-37 finalize); behavioral SCs stay human_needed --
NOT the gate. … the Phase-5 behavioral gate is SC-9 a-f
(ACT-02 + IMG-01..05 + STEP-04) -- all in
docs/PHASE2-TEST-PROTOCOL.md (extended in place).
0
```

| Phase | Checks | Status |
|-------|--------|--------|
| Phase 1 (checks 1-11) | 11 | ALL PASS |
| Phase 2 (checks 12-20) | 9 | ALL PASS |
| Phase 2.1 (checks 21-25) | 5 | ALL PASS |
| Phase 3 (checks 26-30) | 5 | ALL PASS |
| Phase 4 (checks 31-37) | 7 | ALL PASS |
| Phase 5 (checks 38-46) | 9 | ALL PASS (was 7 RED + 2 PASS via p5_red mechanism pre-Plan-05-02 -> 9 PASS via p5red() post-Plan-05-02 -> 9 MUST-PASS via fail() post-Plan-05-03) |
| **Total** | **46** | **46 PASS / 0 RED / 0 FAIL** |

Exit-0 predicate: `[ "$fails" -eq 0 ] && [ "$expected_red" -eq 0 ]` — byte-identical to Plan 04-03 state. `p5_red` no longer exists.

## Critical Invariants Verified

| Invariant | Verification | Result |
|-----------|--------------|--------|
| All 46 static checks PASS | `bash scripts/check-foundation.sh \| grep -cE '^  PASS  '` returns 46 | OK |
| 0 RED | `grep -cE '^  RED   '` returns 0 | OK |
| 0 FAIL | `grep -cE '^  FAIL  '` returns 0 | OK |
| `check-foundation.sh` exits 0 | exit code = 0 | OK |
| `check-spike.sh` exits 0 | exit code = 0 | OK |
| No active `p5_red` / `p5red()` tokens | `grep -nE '^[^#]*p5red\('` returns 0 active call sites; `grep -nE '^[[:space:]]*p5red\(\)'` returns 0 active definitions; all `p5red`/`p5_red` matches are inside `#` comment lines or `echo "..."` historical prose (Plan-05-03 NOTE + tail historical comment + closing reminder) | OK |
| No `p5red(` call site | `grep -cE '^[^#]*p5red\('` returns 0 | OK |
| No `EXPECTED-RED until Plan 05-` substring | `grep -cF 'EXPECTED-RED until Plan 05-'` returns 0 | OK |
| No `WAVE 0 Phase-5 substrate` banner | `grep -cF 'WAVE 0 Phase-5 substrate'` returns 0 | OK |
| No `PHASE 5: $p5_red check(s) EXPECTED-RED` informational footer | `grep -cF 'PHASE 5: $p5_red check(s) EXPECTED-RED'` returns 0 | OK |
| 20 `fail "3[8-9]\.\|4[0-6]\." ` call sites for 38-46 (each check has at least one fail; 6 have 2 fallbacks, 2 have 3 fallbacks, 1 has 2 -> 2+2+2+2+2+2+3+3+2 = 20) | `grep -cE '^[[:space:]]+fail[[:space:]]+\"(38\|39\|40\|41\|42\|43\|44\|45\|46)\.'` returns 20 | OK |
| 21 `MUST-PASS as of Plan 05-03` occurrences (20 fail-message tags + 1 comment-block intro) | `grep -cF 'MUST-PASS as of Plan 05-03'` returns 21 | OK |
| Plan-05-03 NOTE present | `grep -qF 'as of Plan 05-03 (the LAST Phase-5 wave) the Phase-5 wave-deferral'` | OK |
| Historical Plan-02-03 / 02.1-03 / 03-03 / 04-03 NOTE comments intact | `grep -qF 'NOTE: as of Plan 02-03' && ... && grep -qF 'NOTE: as of Plan 04-03'` | OK |
| Closing reminder Plan-05-03 paragraph present | `grep -qF 'As of Plan 05-03 (the LAST Phase-5 wave) all checks 38-46'` | OK |
| Plan-01-03 + Plan-03-03 + Plan-04-03 prior reminder paragraphs intact | all greps return PRIOR_REM_OK | OK |
| Exit-0 gate predicate byte-identical | `grep -qF '[ "$fails" -eq 0 ] && [ "$expected_red" -eq 0 ]; then'` | OK |
| Success echo updated to 1-46 | `grep -qF 'RESULT: ALL static checks 1-46 PASS'` | OK |
| Hard-failure message includes 05-03 + lib/FindText.ahk | `grep -qF 'Plan 02-03/02.1-03/03-03/04-03/05-03' && grep -qF 'lib/FindText.ahk'` | OK |
| SC-9 a-f named as Phase-5 behavioral gate | `grep -qF 'Phase-5 behavioral gate is SC-9 a-f'` | OK |
| Phase-1 md5 still 9268f2bf9db99dc28534cb4b6dc83a7d | `sed -n '1,295p' src/WinMouse.ahk \| md5sum` | OK (frozen) |
| src/WinMouse.ahk byte-stable (Plan 05-03 source-untouched) | md5 = 7fc179ee5e42cc622d81c8b41b8a105a unchanged from end of Plan 05-02 | OK |
| lib/FindText.ahk byte-stable (Plan 05-03 lib-untouched) | md5 = 1ae0054b50a11cc9c0e5e939dab6a21c unchanged from end of Plan 05-01 | OK |
| build.bat unchanged | not in git diff | OK |
| lib/cJson.ahk unchanged | not in git diff | OK |
| docs/PHASE2-TEST-PROTOCOL.md unchanged | not in git diff | OK |

## F1-F6 Load-Bearing Proof Detail

Each fixture executed with full assertions: gate exit code + per-check PASS/FAIL count. The six fixtures cover the highest-priority Phase-5 invariants the finalized gate now enforces. Discretionary F7-F9 (checks 38, 43, 46) not exercised by default but are structurally equivalent (file-shape / failure-surface / byte-stability checks of similar precision).

```
F1: exit=1 fail39=1 total_fails=1 pass=45  -> F1_OK (lib/FindText.ahk md5 drift)
F2: exit=1 fail40=1 total_fails=1 pass=45  -> F2_OK (case "image": missing from DispatchStep)
F3: exit=1 fail41=1 total_fails=1 pass=45  -> F3_OK (ValidateImageFields call missing from ValidateStep)
F4: exit=1 fail42=1 total_fails=1 pass=45  -> F4_OK (NumpadDel registration missing)
F5: exit=1 fail44=1 total_fails=1 pass=45  -> F5_OK (FindText( missing from DispatchImage wait-loop)
F6: exit=1 fail45=1 total_fails=1 pass=45  -> F6_OK (0.05 ambiguity margin gone)
```

**Coverage matrix** (which check is load-bearing in which fixture):

| Check | Decision | Fixture proving load-bearing | What the fixture violates |
|-------|----------|-----------------------------|---------------------------|
| 38 | D-23 #Include count + literal paths | (file-shape check; not exercised in F1-F6 but the gate currently observes count=2 + both literal paths only when canonical) | not in F1-F6 |
| 39 | D-23 lib/FindText.ahk md5 freeze | **F1** — append a space byte to lib/FindText.ahk | D-23 vendored-byte-blob byte-stability (the FINDTEXT_MD5_EXPECTED literal in check 39 detected the 1-byte drift) |
| 40 | D-08 DispatchImage + case "image": in DispatchStep | **F2** — delete the DispatchStep case-image arm | D-08 dispatcher contract; image steps would silently fall through to the `default:` rejection (or worse, never reach the dispatcher because the DispatchStep switch doesn't know about "image") |
| 41 | D-12 ValidateStep `case "image":` + ValidateImageFields probes | **F3** — drop the ValidateImageFields call from ValidateStep image arm | D-12 / D-16 load-time step-shape rejection gone; malformed image steps would reach the dispatcher with no validation |
| 42 | D-13 CaptureCoord dual-family Hotkey + "I1" | **F4** — drop the NumpadDel CaptureCoord registration | TRIG-03 dual-family discipline (NumLock-OFF alias) broken; ACT-02 capture would fail when NumLock is off |
| 43 | D-19 STEP-04 Tier-1 tray tooltip + Tier-2 SetTimer(-1) MsgBox | (not in F1-F6; structurally equivalent F8 would drop A_IconTip :=) | not in F1-F6 |
| 44 | D-16 / D-18 DispatchImage wait-loop signature (A_TickCount + Sleep( + if (State.Abort) + FindText() | **F5** — drop the FindText( call from DispatchImage wait-loop | D-16 / D-18 / SC-9e (image step would never actually search the screen; would always fail with "not_found" — or worse, the `ok` variable would be undefined causing an AHK runtime error) |
| 45 | D-03 ambiguity-margin 0.05 + runner-up check | **F6** — change 0.05 to 0.5 | D-03 "wrong click is worse than no click" -- a 0.5 margin would treat near-equal hits as confident and click on the first match, violating SC-9c ambiguity-abort |
| 46 | D-24 / D-08 byte-stable Phase-4 dispatcher cluster envelope | (not in F1-F6; structurally equivalent F9 would edit a Phase-4 helper byte) | not in F1-F6 |

Six fixtures explicitly tested. Checks 38, 43, and 46 are protected by the same fail() flip but are not exercised by F1-F6 because their fixtures are structurally less informative (38 = third-include addition; 43 = inline-only failure-surface; 46 = Phase-4 helper byte-edit) and the discretionary F7/F8/F9 are explicitly optional per the plan.

## Threat Model Disposition

| Threat ID | Disposition | Result |
|-----------|-------------|--------|
| T-05-03-01 | Tampering (regression sneaks past the gate) | **mitigated** — every p5red() flipped to fail(); p5_red counter + helper + WAVE 0 banner + informational footer all REMOVED (not just renamed); a future contributor cannot reintroduce the deferral by re-adding the helper. Discipline mirrors Plan 02-03 / 02.1-03 / 03-03 / 04-03 |
| T-05-03-02 | Tampering (false-positive PASS lets a regression through) | **mitigated** — six off-tree negative fixtures (F1-F6) proved each check load-bearing in its bad direction; two under-anchor gaps surfaced by F2 + F3 were fixed by Rule-1 (checks 40 + 41 anchor tightening), closing the false-positive surface; canonical baseline byte-stable PRE/POST |
| T-05-03-03 | DoS (finalize accidentally breaks check-spike or Phase-1/2/2.1/3/4) | **mitigated** — bash scripts/check-spike.sh still exits 0; all 37 Phase-1/2/2.1/3/4 checks BYTE-IDENTICAL (no edits to their blocks); the Plan 01-03 + 02-03 + 02.1-03 + 03-03 + 04-03 historical finalize echoes survive; the exit-0 gate predicate is byte-identical; src/WinMouse.ahk + lib/FindText.ahk md5s unchanged |
| T-05-03-04 | Tampering (negative-test fixture leaks into the repo) | **mitigated** — fixtures lived in /tmp/winmouse-phase5-neg-backup-{src,findtext}.ahk + /tmp/winmouse-phase5-neg-F*.out and were deleted with `rm -f` at cleanup; final acceptance step asserts `md5sum src/WinMouse.ahk` == Plan-05-02 final md5 AND `md5sum lib/FindText.ahk` == Plan-05-01 final md5; git status confirms only the Task 1 + Task 2 finalize edits to check-foundation.sh are on-disk |
| T-05-03-05 | Tampering (gate over-anchored — a legitimate refactor breaks a check) | **accepted** — check 35's awk-walk + check 37's envelope token list + check 40's DispatchStep-scoped case-arm scan + check 41's call-vs-def distinguishing + check 46's Phase-4 helper byte-stability are intentionally STRICT; refactor outside D-08 / D-12 / D-13 / D-24 is the locked-decision violation the gate exists to catch. Operator SC-9 a-f remains the behavioral gate independent of static shape |
| T-05-03-06 | Supply chain (lib/FindText.ahk re-vendor / tag bump after this plan) | **accepted** — any future re-vendor MUST update BOTH the lib/FindText.ahk provenance header AND FINDTEXT_MD5_EXPECTED in check 39 in lockstep; failure trips check 39's md5-drift FAIL (proved load-bearing by F1) |

## Decisions Made

1. **Removed the p5_red mechanism entirely (not just flipped p5red() to fail())** — the deferral mechanism's removal is itself the load-bearing change, preventing a future contributor from re-introducing wave-deferral by re-adding the helper. Mirrors Plan 02-03 / 02.1-03 / 03-03 / 04-03 finalize discipline.
2. **Used Option A (copy-back) fixture lifecycle** — symmetric with Plan 03-03 / 04-03 F-fixtures; restoration mechanically simple; md5 PRE/POST asserted equal for both canonical files (src/WinMouse.ahk + lib/FindText.ahk).
3. **Rule-1 auto-fix to checks 40 + 41 anchors during Task 2 fixture verification** — F2 + F3 exposed two distinct under-anchor gaps in the gate; both fixes are surgical (preserve canonical 46/46 PASS; add bad-direction precision the fixtures expose); committed alongside the fixture verification record in Task 2's commit. See Deviations below for detail.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 — Bug] Rule-1 auto-fix to scripts/check-foundation.sh check 40 anchor (under-anchored case-arm scan)**

- **Found during:** Task 2 F2 fixture verification — `sed -i '/^[[:space:]]*case "image":[[:space:]]*DispatchImage(step, idx)/d' src/WinMouse.ahk` correctly deleted the DispatchStep case-image arm at line 1153, BUT `bash scripts/check-foundation.sh` exited 0 (not 1) and check 40 still PASSed.
- **Issue:** Check 40's pre-fix anchor used `grep -qE 'case[[:space:]]+"image"[[:space:]]*:' "$MAIN"` which is unscoped — it matches *any* `case "image":` in the file. The Phase-5 source has TWO `case "image":` arms: one in DispatchStep at line 1153 (the one the Phase-5 dispatcher needs) and one in ValidateStep at line 616 (the validator's image arm, added by Plan 05-02 Task 1). When F2 deleted the DispatchStep arm, the ValidateStep arm still satisfied the unscoped grep, so check 40 falsely PASSed — a real source regression silently slipping through the gate.
- **Fix:** Scoped the case-arm scan to the DispatchStep function body via the check-17/25/37 sanitize+brace-walk awk pattern. Extract DispatchStep body, then `grep -qE 'case[[:space:]]+"image"[[:space:]]*:'` inside that body only. Updated the diagnostic message to state `case "image": MUST live INSIDE DispatchStep body`. Comment block expanded to document the F2-driven discovery for future maintainers.
- **Files modified:** `scripts/check-foundation.sh` (check 40 body only).
- **Commit:** `a81cdff` (Task 2 commit, bundled with the fixture verification record).
- **Re-verification after fix:** F2 now correctly trips check 40 FAIL with exit 1; canonical state still 46/46 PASS.

**2. [Rule 1 — Bug] Rule-1 auto-fix to scripts/check-foundation.sh check 41 vif_called anchor (call-vs-definition false-positive)**

- **Found during:** Task 2 F3 fixture verification — `sed -i '/^[[:space:]]*ValidateImageFields(step, nm, idx)$/d' src/WinMouse.ahk` correctly deleted the call at line 617 (inside ValidateStep's case-image arm), BUT `bash scripts/check-foundation.sh` exited 0 and check 41 still PASSed.
- **Issue:** Check 41's pre-fix anchor used `grep -qE 'ValidateImageFields\(' "$MAIN"` for the `vif_called=1` flag. This grep is satisfied by the function-header DEFINITION line alone (`ValidateImageFields(step, nm, idx) {` at line 674), so when F3 deleted the actual call at line 617, the def line at 674 still satisfied the grep — vif_called=1 falsely. The check needs to distinguish a call site from the function-header definition.
- **Fix:** Rewrote `vif_called` to count non-definition occurrences. Specifically: `vif_total = grep -c 'ValidateImageFields\('`, `vif_def_lines = grep -c '^[[:space:]]*ValidateImageFields\([^)]*\)[[:space:]]*\{'` (definition lines with the trailing `) {`), `vif_call_count = vif_total - vif_def_lines`; `vif_called=1` iff `vif_call_count >= 1`. Diagnostic now surfaces `vif_call_count` and states `vif_called requires >=1 NON-definition call site`.
- **Files modified:** `scripts/check-foundation.sh` (check 41 vif_called only).
- **Commit:** `a81cdff` (Task 2 commit, bundled with the fixture verification record).
- **Re-verification after fix:** F3 now correctly trips check 41 FAIL with exit 1; canonical state still 46/46 PASS.

### Deviation from plan's "Task 2 does not modify the gate file" hard constraint

The plan's Task 2 hard constraint states *"scripts/check-foundation.sh byte-stable across the full fixture lifecycle (Task 1 finalized; Task 2 does NOT modify the gate file)"*. Task 2 DID modify the gate file (+48/-7 lines for the Rule-1 anchor tightening). This deviation is explicitly anticipated in the plan's Task 2 action block: *"If ANY fixture FAILS to trip the expected check (the gate exits 0 OR the wrong check fails), STOP — the gate is over-anchored or under-anchored; report the discrepancy in the SUMMARY and re-check the mutation logic. This is exactly the Plan 03-03 Rule-1 auto-fix discovery moment: a fixture that does not trip the expected check exposes a sanitize-then-grep false negative or a gap in the anchor pattern."*

Both Rule-1 fixes preserve the canonical PASS behavior (46/46 PASS pre-fix and post-fix), add bad-direction precision the fixtures expose, and are committed in Task 2's atomic commit alongside the fixture verification record. The deviation is documented here for re-runnability. Net effect: the finalized gate is now MORE precise than the plan's pre-fixture-discovery version, more closely matching the actual Phase-5 invariants the operator depends on for shipping safety.

### Out-of-scope Observations (not auto-fixed; informational)

None. All discovered issues were Rule-1 fixes inside the plan's scope (gate-anchor precision is part of the Plan-05-03 finalize work product; the plan explicitly anticipates Rule-1 discoveries during fixture verification).

---

**Total deviations:** 2 auto-fixed (both Rule 1 — Bug; both in the plan's gate-anchor path; both discovered exactly as the plan anticipates).

**Impact on plan:** Zero scope expansion; the gate is *tighter* than the pre-fixture-discovery version, closing two false-positive surfaces. All plan invariants preserved (Phase-1 md5 freeze, Phase-2/3/4 byte-stability, src/WinMouse.ahk + lib/FindText.ahk byte-stability, exit-0 gate predicate byte-identical, no build.bat / lib/cJson.ahk edits). The Rule-1 fixes are committed in Task 2 (the verification task) — appropriate because the discovery happens during fixture verification, not during gate finalize.

## Authentication Gates

None encountered.

## Issues Encountered

- **Check 40 + check 41 under-anchored** — both surfaced by F2 + F3 fixtures during Task 2 verification. Documented above as the Rule-1 fixes #1 + #2. The plan explicitly anticipates this scenario in its action block and treats it as a Plan-03-03-style discovery moment; auto-fixed in Task 2's atomic commit.

## User Setup Required

None. No external service configuration; no secrets; no network.

## SC-9 a-f Operator UAT Debt

Behavioral truth (SC-9 a-f) stays `human_needed` per Phase 0/1/2/2.1/3/4 precedent. The static contract (46 checks PASS) is necessary but not sufficient — Pitfall 8 ("static green is necessary but not sufficient") applies.

**SC-9b (IMG-02 not-found abort) + SC-9c (IMG-03 ambiguity abort) are the highest-priority Phase-5 invariants** per CLAUDE.md Image-Matching Approach + PROJECT.md Reliability constraint ("wrong click is worse than no click"). A FAIL on either blocks shipping image-click regardless of how SC-9a/d/e/f score.

| Sub | Scenario | Source artifact landed by Plan 05-02 (gate-enforced by Plan 05-03) |
|-----|----------|---------------------------------------------------------------------|
| SC-9a | IMG-01 happy path (image template found + clicked) | DispatchImage FindText match + InjectMouseMove + InjectMouseButton("Left","Click") (check 40 + 44 enforce) |
| SC-9b | IMG-02 not-found abort | DispatchImage `if (!hit) { reason := "not_found"; ... ReportStepFailure; State.Abort := true; return }` -- no best-guess click (check 40 + 43 + 44 enforce) |
| SC-9c | IMG-03 ambiguity abort | DispatchImage `if (ok.Length >= 2)` + 0.05 ambiguity_margin constant + the `if (!hit)` fall-through with reason `"ambiguous"` (check 45 enforces) |
| SC-9d | IMG-03+IMG-04 tolerance + region | DispatchImage err1/err0 from step["tolerance"] + region from step["region"] decoded to x1/y1/x2/y2 (check 40 + 41 enforce) |
| SC-9e | IMG-05 wait-for-appearance + panic | DispatchImage nested wait-loop (250 ms outer + 10 ms inner Sleep) + `break 2` + Tier-2 MsgBox suppression on was_aborted (check 44 enforces) |
| SC-9f | ACT-02 capture round-trip | CaptureCoord + RegisterCaptureKey($^+NumpadDot/Del dual-family with "I1") (check 42 enforces) |

All six stay **`human_needed`** until the filled SC-9 a-f RESULTS TEMPLATE is returned from the real Win10 1607 LTSB target.

## Next Phase Readiness

**Phase 05 (Image-Click & Capture) is statically complete.** All nine Phase-5 static checks (38-46) are MANDATORY; src/WinMouse.ahk + lib/FindText.ahk + scripts/check-foundation.sh + docs/PHASE2-TEST-PROTOCOL.md are aligned. The Phase-5 behavioral gate (SC-9 a-f) remains `human_needed` operator UAT on the real target — non-blocking for autonomous phase progression per the Phase 0/1/2/2.1/3/4 precedent.

**Phase 6 (UI / Step Builder) can begin** as soon as `/gsd-transition` runs. The Phase-5 forward-compat surface is gate-enforced:

- New `image` step type accepted by ValidateStep + DispatchStep (Plan 06 step-builder UI emits `image` step shape unchanged per D-06).
- CaptureCoord + RegisterCaptureKey wired (Plan 06 step-builder may re-wire CaptureCoord to write captured X,Y directly into the step being edited, replacing D-14's MsgBox + hand-copy — per the Phase-6 forward-compatibility note in 05-CONTEXT.md).
- STEP-04 two-tier failure surface (A_IconTip + SetTimer(-1) MsgBox) ready for the step-builder UI's "step failed" indicator (Plan 06 UI-01).

**No blockers.** All Phase-5 requirement IDs (ACT-02, IMG-01, IMG-02, IMG-03, IMG-04, IMG-05, STEP-04) are statically delivered; operator SC-9 a-f closes the behavioral gate on the LTSB target (human_needed, tracked as UAT debt).

## Self-Check: PASSED

- File `.planning/phases/05-image-click-capture/05-03-SUMMARY.md`: FOUND (this file)
- File `scripts/check-foundation.sh` (modified): FOUND
- Commit `282c538` (Task 1: feat finalize Phase-5 wave-deferral): FOUND in `git log --oneline`
- Commit `a81cdff` (Task 2: test F1-F6 fixtures + Rule-1 anchor tightening): FOUND in `git log --oneline`
- Gate `bash scripts/check-foundation.sh` exit code: 0 (verified)
- Gate `bash scripts/check-spike.sh` exit code: 0 (verified)
- 46 PASS + 0 RED + 0 FAIL (verified)
- Phase-1 region md5 9268f2bf9db99dc28534cb4b6dc83a7d (lines 1-295) byte-frozen: verified
- src/WinMouse.ahk byte-stable (md5 7fc179ee5e42cc622d81c8b41b8a105a) PRE/POST Plan 05-03: verified
- lib/FindText.ahk byte-stable (md5 1ae0054b50a11cc9c0e5e939dab6a21c) PRE/POST Plan 05-03: verified
- No live `p5_red=0` or `p5red()` tokens (comment-line + echo-line matches only — all historical prose mentioning the removed mechanism): verified
- No /tmp fixture leftovers: verified (0)
- build.bat byte-unchanged: verified (not in git diff)
- lib/cJson.ahk byte-unchanged: verified (not in git diff)
- docs/PHASE2-TEST-PROTOCOL.md byte-unchanged: verified (not in git diff)
- src/WinMouse.ahk byte-unchanged: verified (not in git diff)
- lib/FindText.ahk byte-unchanged: verified (not in git diff)

---

*Phase: 05-image-click-capture*
*Plan: 03 (Finalize / wave-deferral removal + load-bearing proof)*
*Completed: 2026-05-23*
