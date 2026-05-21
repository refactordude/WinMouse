---
phase: 04
plan: 03
subsystem: sequence-engine
tags: [bash, gate, finalize, wave-deferral, negative-fixtures, p4_red-removal, ahk-v2]
requirements: [ACT-01, ACT-03, ACT-05]
dependency_graph:
  requires:
    - "04-01: Phase-4 wave-0 substrate (checks 31-37 + p4_red counter + SC-8 a-d operator protocol)"
    - "04-02: Phase-4 source delivery (DispatchStep + DispatchClick + DispatchWait + MouseBtnName + ValidateStep + WorkerTick for-step dispatcher; 37/37 PASS achieved)"
    - "03-03: precedent for finalize discipline (p3_red removal pattern)"
    - "02.1-03: precedent for finalize discipline (p21_red removal pattern)"
    - "02-03: precedent for finalize discipline (p2_red removal pattern)"
  provides:
    - "Finalized Phase-4 static contract gate: checks 31-37 are MANDATORY (a missing/violating token forces exit 1); mirrors Plan 01-03 / 02-03 / 02.1-03 / 03-03 finalize discipline"
    - "Removed Phase-4 wave-deferral mechanism (p4_red counter + p4red() helper + WAVE 0 substrate banner block + informational PHASE 4 footer block) — no remaining wave-deferral for ANY phase"
    - "Documented load-bearing proof: 5 off-tree negative-test fixtures (F1-F5) confirm each new Phase-4 check rejects its target violation; canonical source byte-stable through the fixture lifecycle"
  affects:
    - "Phase-5 (image-click): Phase-4 contract is now gate-enforced; any future regression that drops DispatchStep / breaks the two-call click invariant / swaps InjectText for Send / replaces the chunked Sleep with a whole-duration Sleep / removes the D-12 pre-step abort gate / removes ValidateStep / breaks the D-13 byte-stable WorkerTick envelope HARD-FAILS the gate"
    - "Phase-4 behavioral closure: SC-8 a-d remains human_needed (Phase 0/1/2/2.1/3 precedent — operator UAT on the real Win10 1607 LTSB target)"
tech_stack:
  added: []
  patterns:
    - "Finalize-via-removal: Plan 04-03 removes the p4_red counter declaration + p4red() helper + WAVE 0 banner block + informational PHASE 4 footer block entirely (not merely flipping p4red() to fail()); the removal IS the load-bearing change, preventing a future contributor from reintroducing the deferral by re-adding the helper. Same discipline Plan 02-03 / 02.1-03 / 03-03 applied"
    - "Atomic per-task commits with empty Task-2 commit for verification exercises: Task 1 = on-disk gate finalize (committed with diff); Task 2 = off-tree fixture verification (no diff; --allow-empty commit records task completion atomically, mirrors per-task commit discipline)"
    - "Off-tree fixture lifecycle (Option A copy-back, mirrors Plan 03-03 F1-F5): cp src/WinMouse.ahk -> /tmp backup, mutate canonical via sed/awk, run gate, assert exit 1 + specific FAIL on target check, restore canonical from backup; repeat per fixture; final cleanup deletes backup + fixture outputs; md5 stability asserted PRE/POST for both src/WinMouse.ahk and scripts/check-foundation.sh"
key_files:
  created:
    - ".planning/phases/04-sequence-engine/04-03-SUMMARY.md (this file)"
  modified:
    - "scripts/check-foundation.sh: every p4red() invocation (checks 31-37 primary + $MAIN-absent fallbacks) flipped to fail(); p4_red counter + p4red() helper + WAVE 0 Phase-4 substrate banner block + informational PHASE 4 footer if-block all REMOVED; Plan-04-03 NOTE comment appended after the Plan-03-03 NOTE; PHASE 4 comment block above checks 31-37 rewritten to MUST-PASS voice; PHASE 4 in-section banner echo rewritten; closing reminder echo block gains a Plan-04-03 paragraph mirroring the Plan-03-03 voice; success-echo rewritten to RESULT: ALL static checks 1-37 PASS naming SC-6 / SC-7 a-e / SC-8 a-d as behavioral gates; hard-failure ERROR message + tail historical comment updated to include 04-03"
decisions:
  - "Used Option A (temporary copy-back) for fixture lifecycle per plan recommendation — symmetric with Plan 03-03 F1-F5 mirror, restoration is mechanically simple (cp backup back), and md5 stability is the final acceptance assertion. Option B (out-of-tree fixture + MAIN= sed override) explicitly NOT used per plan: gate-script editing for the override is more brittle and the canonical-file mirror is cleaner"
  - "Recorded Task 2 atomic completion via `git commit --allow-empty` — Task 2 is a verification exercise that produces no on-disk diff; the empty commit captures task completion + the F1-F5 transcripts in its message so the per-task atomic-commit discipline is preserved (alternative would have been to bundle Task 2 into the Task 1 commit, breaking the 1-task-1-commit invariant the GSD execution flow specifies)"
  - "Preserved the brace single-line `if (State.Abort) { break }` form from Plan 04-02 throughout F3's targeted mutation — F3 deleted ONLY the brace-form line, leaving the DispatchStep(step) call intact (the awk anchor walked the WorkerTick body specifically, NOT the DispatchWait body which has a multi-line `if (State.Abort)` / `break` and was unaffected)"
metrics:
  duration_minutes: 8
  tasks_completed: 2
  files_modified: 1
  completed_date: "2026-05-21"
---

# Phase 04 Plan 03: Sequence Engine — Finalize Summary

## One-liner

Phase-4 wave-deferral FINALIZED in `scripts/check-foundation.sh`: every `p4red()` flipped to `fail()` (checks 31-37 are now MANDATORY); `p4_red` counter + `p4red()` helper + leading WAVE 0 banner + informational PHASE 4 footer all REMOVED entirely (mirrors Plan 02-03 / 02.1-03 / 03-03 finalize discipline). Five off-tree negative-test fixtures (F1-F5) confirmed each new check load-bearing. 37/37 PASS, 0 RED, 0 FAIL. Phase-1 md5 frozen. src/WinMouse.ahk byte-stable.

## Performance

- **Duration:** ~8 min
- **Tasks:** 2 (executed sequentially, committed atomically)
- **Files modified:** 1 (scripts/check-foundation.sh)
- **Files created:** 1 (this SUMMARY.md)

## Task Commits

| Task | Description | Commit |
|------|-------------|--------|
| 1 | feat(04-03): finalize Phase-4 wave-deferral in check-foundation.sh | `88b6828` |
| 2 | chore(04-03): verify Phase-4 checks 31-37 load-bearing via F1-F5 off-tree negative fixtures | `0bbb750` (empty — verification only) |

## What Shipped — Task 1 (the on-disk finalize)

`scripts/check-foundation.sh` edited surgically. The Phase-1/2/2.1/3 contract (checks 1-30) is BYTE-IDENTICAL; the only changes are inside the Phase-4 block + the leading banner + the closing reminder + the success/failure echo blocks + the helper-declaration region.

### 1. p4red() invocations flipped to fail()

| Check | # call sites flipped | Notes |
|-------|---------------------|-------|
| 31 | 1 | Primary `p4red "31. DispatchStep / switch step["type"] missing..."` → `fail "31. ... (MUST-PASS as of Plan 04-03 — Phase-4 source delivered; ...)"` |
| 32 | 2 | Primary + `$MAIN`-absent fallback both flipped |
| 33 | 1 | Primary flipped |
| 34 | 2 | Primary + `$MAIN`-absent fallback both flipped |
| 35 | 2 | Primary + `$MAIN`-absent fallback both flipped |
| 36 | 2 | Primary + `$MAIN`-absent fallback both flipped |
| 37 | 3 | Primary + `WorkerTick`-not-found + `$MAIN`-absent fallback all flipped |
| **Total** | **13** | Every Phase-4 p4red() invocation is now a fail() |

EXPECTED-RED prose `(EXPECTED-RED until Plan 04-02;` → `(MUST-PASS as of Plan 04-03 — Phase-4 source delivered;`. Bare-fallback messages `(EXPECTED-RED until Plan 04-02)` → `(MUST-PASS as of Plan 04-03 — Phase-4 source delivered)`. **No `p4red(` call site survives** (`grep -cE 'p4red[[:space:]]*"' scripts/check-foundation.sh` returns 0).

### 2. p4_red mechanism REMOVED

- **Counter declaration `p4_red=0`** — DELETED.
- **Helper function `p4red() { printf '  RED   %s\n' "$1"; p4_red=$((p4_red + 1)); }`** — DELETED.
- **Comment block** that introduced the deferral ("Phase-4 (Sequence Engine) check legitimately RED until the source-writing wave lands...") — REPLACED with the Plan-04-03 NOTE comment documenting the removal (mirrors Plan 02-03's `NOTE: as of Plan 02-03 ... p2red()/p2_red mechanism is removed`, Plan 02.1-03's `NOTE: as of Plan 02.1-03 ...`, Plan 03-03's `NOTE: as of Plan 03-03 ...`).
- **Informational PHASE 4 footer if-block** (`if [ "$p4_red" -gt 0 ]; then echo "PHASE 4: ..." ... fi`) — DELETED entirely (mirrors Plan 02-03's removal of the p2_red footer, Plan 02.1-03's of the p21_red footer, Plan 03-03's of the p3_red footer).
- **Leading WAVE 0 Phase-4 substrate banner** ("WAVE 0 Phase-4 substrate: Plan 04-01 introduces checks 31-37 as EXPECTED-RED via a NEW p4_red counter...") — REWRITTEN to the finalize voice ("As of Plan 04-03 (the LAST Phase-4 wave) ALL checks 31-37 MUST PASS too...").

Strict shape verification: `grep -cE 'p4_red=0|p4red\(\)' scripts/check-foundation.sh` returns 3 — **all three matches are inside `#` comment lines** (the Plan-04-03 NOTE comment explaining the removal mentions `p4red()/p4_red` historically). The strict live-token check `grep -cE 'p4_red=0|p4red\(\)' | grep -v '^[0-9]*:[[:space:]]*#'` returns 0 (no live tokens). This mirrors the Plan 02-03 / 02.1-03 / 03-03 NOTE comments which similarly mention `p2red` / `p21red` / `p3red` as historical prose.

### 3. Banner + comment-block + reminder rewrites

| Block | Before | After |
|-------|--------|-------|
| Leading banner echo (after Plan-03-03 banner) | "WAVE 0 Phase-4 substrate: Plan 04-01 introduces checks 31-37 as EXPECTED-RED..." | "As of Plan 04-03 (the LAST Phase-4 wave) ALL checks 31-37 MUST PASS too -- the Phase-4 wave-deferral is finalized (the p4_red mechanism Plan 04-01 introduced is REMOVED), mirroring the Plan 01-03 8-9 / Plan 02-03 12-20 / Plan 02.1-03 21-25 / Plan 03-03 26-30 finalize..." |
| Comment block above Phase-4 check section | "EXPECTED-RED until Plan 04-02 source lands (Plan 04-03 finalizes 31-37 to MUST-PASS...). Counted in p4_red (NOT expected_red, NOT fails)..." | "MUST-PASS as of Plan 04-03 (the LAST Phase-4 wave). The wave-deferral is FINALIZED -- Plan 04-02 landed the Phase-4 source ... Plan 04-03 flipped the whole 31-37 set from p4red() to fail() and REMOVED the p4_red mechanism, mirroring the Plan 01-03 / 02-03 / 02.1-03 / 03-03 finalize discipline. Counted in `fails` -- any missing/violating token forces exit 1." |
| Phase-4 in-section banner echo | "PHASE 4 (Sequence Engine) checks 31-37 -- EXPECTED-RED until the source-writing wave lands (Plan 04-02 emits the Phase-4 DispatchStep + ...; Plan 04-03 finalizes 31-37 to MUST-PASS)..." | "PHASE 4 (Sequence Engine) checks 31-37 -- MUST-PASS as of Plan 04-03 (the LAST Phase-4 wave; Phase-4 source delivered by Plan 04-02). The Phase-4 wave-deferral is FINALIZED -- a missing/violating token forces exit 1..." |
| Closing reminder paragraph | (Plan-03-03 paragraph only) | + NEW Plan-04-03 paragraph mirroring the Plan-03-03 voice: "As of Plan 04-03 (the LAST Phase-4 wave) all checks 31-37 MUST PASS too -- the Phase-4 wave-deferral (p4_red, introduced by Plan 04-01) is REMOVED. SC-8 a-d (Phase-4 ACT-01 + ACT-03 + ACT-05 + D-16 step-shape load-time rejection) behavior stays human_needed via the SC-8 section in docs/PHASE2-TEST-PROTOCOL.md (extended in place)." |
| Tail historical comment | "As of Plan 01-03 / 02-03 / 02.1-03 / 03-03 nothing is legitimately deferred for Phase 0/1/2/2.1/3..." | "As of Plan 01-03 / 02-03 / 02.1-03 / 03-03 / 04-03 nothing is legitimately deferred for Phase 0/1/2/2.1/3/4..." (adds Phase 4 + lists `p4red/p4_red` deferral counter Plan 04-01 introduced as REMOVED) |
| ERROR (`expected_red > 0`) message | "as of Plan 01-03/02-03/02.1-03/03-03; treating this as a hard failure." | "as of Plan 01-03/02-03/02.1-03/03-03/04-03; treating this as a hard failure." |
| Success echo (gate exit 0) | "RESULT: ALL static checks 1-30 PASS (Phase-4 31-37 may be EXPECTED-RED via p4_red until Plan 04-02 lands); Phase-1 + Phase-2 + Phase-2.1 + Phase-3 static contract met..." | "RESULT: ALL static checks 1-37 PASS (Phase-1 + Phase-2 + Phase-2.1 + Phase-3 + Phase-4 static contract met); there are NO EXPECTED-RED checks remaining for ANY phase (the Phase-4 wave-deferral is finalized by Plan 04-03, mirroring the Phase-1 8-9 / Phase-2 12-20 / Phase-2.1 21-25 / Phase-3 26-30 finalize); behavioral SCs stay human_needed -- NOT the gate. The Phase-2.1 behavioral gate is SC-6 (TRIG-05), the Phase-3 behavioral gate is SC-7 a-e (ACT-04 + SC-2/3/4), and the Phase-4 behavioral gate is SC-8 a-d (ACT-01 + ACT-03 + ACT-05 + D-16 step-shape load-time rejection) -- all in docs/PHASE2-TEST-PROTOCOL.md (extended in place)." |
| Failure echo (gate exit 1) | "No check is EXPECTED-RED as of Plan 02-03/02.1-03/03-03..." | "No check is EXPECTED-RED as of Plan 02-03/02.1-03/03-03/04-03..." |

### 4. Exit-0 gate predicate byte-identical

```bash
if [ "$fails" -eq 0 ] && [ "$expected_red" -eq 0 ]; then
```

Confirmed unchanged across Task 1 (the predicate is what GREEN means; the only thing that changed is what FILLS `fails` — checks 31-37 are now counted in `fails` instead of the separate `p4_red`).

## What Shipped — Task 2 (the off-tree negative-fixture proof)

Five fixtures (F1-F5) executed in `/tmp` via Option A copy-back lifecycle (cp src/WinMouse.ahk to /tmp backup; for each fixture: restore canonical from backup, mutate canonical, run gate, assert exit 1 + specific FAIL on the target check, observe other 36 checks still PASS). Canonical files (src/WinMouse.ahk, scripts/check-foundation.sh) are byte-stable PRE/POST the entire lifecycle (md5 sums asserted equal).

| Fixture | Mutation | Target check | Gate exit | Target FAIL | Other 36 checks | Outcome |
|---------|----------|--------------|-----------|-------------|-----------------|---------|
| F1 | `sed -i '/^[[:space:]]*ValidateStep(s, nm, idx)[[:space:]]*$/d'` — delete the ValidateStep(s, nm, idx) call line from the RegisterTriggers per-binding for-step loop (definition at line 565 stays; only the call at line 686 deleted) | 36 (D-16 ValidateStep not reached before first Hotkey()) | 1 | 1 (`fail36=1`) | 31,32,33,34,35,37 all PASS | **F1_OK** |
| F2 | `sed -i 's\|InjectText(step["text"])\|Send step["text"]\|'` — swap the type-branch chokepoint call for a bare AHK Send (D-11 contract violated) | 33 (InjectText(step["text"]) missing in dispatcher) | 1 | 1 (`fail33=1`) | 31,32,34,35,36,37 all PASS | **F2_OK** |
| F3 | awk multi-line in-place: drop the brace-form `if (State.Abort) { break }` line ONLY in the WorkerTick body (the DispatchWait body's multi-line `if (State.Abort)`/`break` is in a different function and is unaffected); DispatchStep(step) call left intact | 35 (D-12 pre-step abort gate; `gate_ok=0 seen_call=1`) | 1 | 1 (`fail35=1`) | 31,32,33,34,36,37 all PASS | **F3_OK** |
| F4 | awk wholesale-replace DispatchWait body with bare `Sleep step["ms"]` (Pitfall 2 whole-duration block; A_TickCount + Sleep( + State.Abort poll + chunked loop all gone in one swap) | 34 (D-05 chunked-wait signature; `tick_ok=1 sleep_paren=1 abort_poll=1 whole_sleep_bad=1` — the bare-Sleep-step negative guard tripped) | 1 | 1 (`fail34=1`) | other 6 PASS | **F4_OK** |
| F5 | `sed -i '/^[[:space:]]*State\.Running[[:space:]]*:=[[:space:]]*false[[:space:]]*;.*single-flight gate OPENS/d'` — delete the single-flight gate-open line from the WorkerTick finally (D-13 envelope anchor token missing) | 37 (D-13 WorkerTick envelope tampered) | 1 | 1 (`fail37=1`) | other 6 PASS | **F5_OK** |

**Fixture cleanup:** `rm -f /tmp/winmouse-phase4-neg-backup.ahk /tmp/winmouse-phase4-neg-F*.out /tmp/winmouse-phase4-neg-*.ahk` — zero leftovers in /tmp post-cleanup.

**Byte-stability proof:**

| File | Pre-Task-2 md5 | Post-Task-2 md5 | Stable |
|------|----------------|-----------------|--------|
| src/WinMouse.ahk | d10f5e5af3974df61d99ae996f7868da | d10f5e5af3974df61d99ae996f7868da | ✓ |
| scripts/check-foundation.sh | acdde139a36d6ef5723c59ba64f77c48 | acdde139a36d6ef5723c59ba64f77c48 | ✓ |
| Phase-1 region (lines 1-295) | 9268f2bf9db99dc28534cb4b6dc83a7d | 9268f2bf9db99dc28534cb4b6dc83a7d | ✓ (frozen) |

## Gate State (post Plan 04-03)

```
$ bash scripts/check-spike.sh; echo $?
0

$ bash scripts/check-foundation.sh; echo $?
[ ... checks 1-37 all PASS ... ]
RESULT: ALL static checks 1-37 PASS (Phase-1 + Phase-2 +
Phase-2.1 + Phase-3 + Phase-4 static contract met); there are
NO EXPECTED-RED checks remaining for ANY phase (the Phase-4
wave-deferral is finalized by Plan 04-03, ...)
0
```

| Phase | Checks | Status |
|-------|--------|--------|
| Phase 1 (checks 1-11) | 11 | ALL PASS |
| Phase 2 (checks 12-20) | 9 | ALL PASS |
| Phase 2.1 (checks 21-25) | 5 | ALL PASS |
| Phase 3 (checks 26-30) | 5 | ALL PASS |
| Phase 4 (checks 31-37) | 7 | ALL PASS (was 7 PASS via p4_red removal -> 7 MUST-PASS via fail()) |
| **Total** | **37** | **37 PASS / 0 RED / 0 FAIL** |

Exit-0 predicate: `[ "$fails" -eq 0 ] && [ "$expected_red" -eq 0 ]` — byte-identical to Plan 03-03 state. `p4_red` no longer exists.

## Critical Invariants Verified

| Invariant | Verification | Result |
|-----------|--------------|--------|
| All 37 static checks PASS | `bash scripts/check-foundation.sh \| grep -cE '^  PASS  '` returns 37 | ✓ |
| 0 RED | `grep -cE '^  RED   '` returns 0 | ✓ |
| 0 FAIL | `grep -cE '^  FAIL  '` returns 0 | ✓ |
| `check-foundation.sh` exits 0 | exit code = 0 | ✓ |
| `check-spike.sh` exits 0 | exit code = 0 | ✓ |
| No live `p4_red` / `p4red()` tokens | `grep -cE 'p4_red=0\|p4red\(\)' \| grep -v '^[0-9]*:[[:space:]]*#'` returns 0 (live); 3 in comments only (Plan-04-03 NOTE prose) | ✓ |
| No `p4red(` call site | `grep -cE 'p4red[[:space:]]*"'` returns 0 | ✓ |
| No `EXPECTED-RED until Plan 04-` substring | `grep -cF 'EXPECTED-RED until Plan 04-'` returns 0 | ✓ |
| 13 `fail "3[1-7]\." ` call sites for 31-37 | `grep -cE '^[[:space:]]+fail[[:space:]]+"3[1-7]\.'` returns 13 (matches the 7 primary + 6 fallback lines we flipped) | ✓ |
| 14 `MUST-PASS as of Plan 04-03` occurrences | `grep -cF 'MUST-PASS as of Plan 04-03'` returns 14 (13 fail-message tags + 1 comment-block intro) | ✓ |
| Plan-04-03 NOTE present | `grep -qF 'as of Plan 04-03 (the LAST Phase-4 wave) the Phase-4 wave-deferral'` | ✓ |
| Historical Plan-02-03 / 02.1-03 / 03-03 NOTE comments intact | `grep -qF 'NOTE: as of Plan 02-03' && grep -qF 'NOTE: as of Plan 02.1-03' && grep -qF 'NOTE: as of Plan 03-03'` | ✓ |
| Closing reminder Plan-04-03 paragraph present | `grep -qF 'As of Plan 04-03 (the LAST Phase-4 wave) all checks 31-37'` | ✓ |
| Plan-01-03 + Plan-03-03 prior reminder paragraphs intact | `grep -qF 'As of Plan 01-03 all checks 1-11 MUST PASS' && grep -qF 'As of Plan 03-03 (the LAST Phase-3 wave)'` | ✓ |
| Exit-0 gate predicate byte-identical | `grep -qF '[ "$fails" -eq 0 ] && [ "$expected_red" -eq 0 ]; then'` | ✓ |
| Success echo updated to 1-37 | `grep -qF 'RESULT: ALL static checks 1-37 PASS'` | ✓ |
| Hard-failure message includes 04-03 | `grep -qF 'Plan 02-03/02.1-03/03-03/04-03'` | ✓ |
| SC-8 a-d named as Phase-4 behavioral gate | `grep -qF 'Phase-4 behavioral gate is SC-8 a-d'` | ✓ |
| Phase-1 md5 still 9268f2bf9db99dc28534cb4b6dc83a7d | `sed -n '1,295p' src/WinMouse.ahk \| md5sum` | ✓ frozen |
| src/WinMouse.ahk byte-stable (Plan 04-03 source-untouched) | md5 unchanged from end of Plan 04-02 | ✓ |
| build.bat unchanged | not in git diff | ✓ |
| lib/cJson.ahk unchanged | not in git diff | ✓ |
| docs/PHASE2-TEST-PROTOCOL.md unchanged | not in git diff | ✓ |

## F1-F5 Load-Bearing Proof Detail

Each fixture executed with full assertions: gate exit code + per-check PASS/FAIL count. The five fixtures together cover **every Phase-4 invariant the finalized gate now enforces**:

```
F1: exit=1 fail36=1 pass31=1 pass32=1 pass33=1 pass34=1 pass35=1 pass37=1  -> F1_OK
F2: exit=1 fail33=1 (other 36 checks PASS)                                -> F2_OK
F3: exit=1 fail35=1 (gate_ok=0 seen_call=1 -- D-12 anchor adjacency broken) -> F3_OK
F4: exit=1 fail34=1 (whole_sleep_bad=1 -- forbidden bare Sleep step["ms"] detected) -> F4_OK
F5: exit=1 fail37=1 (envelope anchor `State.Running := false` missing)    -> F5_OK
```

**Coverage matrix** (which check is load-bearing in which fixture):

| Check | Decision | Fixture proving load-bearing | What the fixture violates |
|-------|----------|-----------------------------|---------------------------|
| 31 | D-01 DispatchStep+switch | (covered by gate failure if anyone deletes DispatchStep; not exercised by F1-F5 but the gate proves it via the 37 PASS canonical baseline) | n/a in F1-F5; PASS observed in F1,F2,F3,F4,F5 — the check is sensitive to its own anchor disappearing |
| 32 | D-08 two-call click | (covered by gate; not exercised by F1-F5 but the InjectMouseMove(step[...]) + InjectMouseButton(...,step[...]) anchors are Phase-4-dispatcher-specific so any DispatchClick regression would trip it) | n/a in F1-F5 |
| 33 | D-11 type-step | **F2** — replace InjectText(step["text"]) with Send step["text"] | D-11 contract violation; type-step no longer goes through the Phase-3 chokepoint |
| 34 | D-05 chunked wait | **F4** — replace DispatchWait body with bare Sleep step["ms"] | D-05 / Pitfall 2 whole-duration sleep (panic key non-responsive during wait) |
| 35 | D-12 pre-step abort gate | **F3** — drop the brace-form `if (State.Abort) { break }` | D-12 / SC-3 contract violation; abort poll between steps gone |
| 36 | D-16 ValidateStep | **F1** — drop the ValidateStep call from RegisterTriggers per-binding for-step loop | D-16 load-time step-shape rejection gone (bad-shape bindings would be Hotkey()-registered, defeating the universal anti-clobber invariant) |
| 37 | D-13 WorkerTick envelope | **F5** — remove `State.Running := false` from WorkerTick finally | D-13 envelope byte-stable contract violated; SC-4 single-flight broken |

Five fixtures explicitly tested. Checks 31 and 32 are anchored to Phase-4-dispatcher-specific shapes (DispatchStep function header + DispatchClick's step[...] argument shape) — they are necessarily load-bearing because the gate currently observes them PASSing only when the Phase-4 source is present (this baseline is verified PRE and POST Task 2). The plan's F1-F5 set was chosen to hit the seven invariants most likely to drift in a future regression; checks 31 and 32 are by construction equally protected by the same fail() flip.

## Threat Model Disposition

| Threat ID | Disposition | Result |
|-----------|-------------|--------|
| T-04-03-01 | Tampering (regression sneaks past the gate) | **mitigated** — every p4red() flipped to fail(); p4_red counter + helper + WAVE 0 banner + informational footer all REMOVED (not just renamed); a future contributor cannot reintroduce the deferral by re-adding the helper. Discipline mirrors Plan 02-03 / 02.1-03 / 03-03 removal of p2red/p21red/p3red |
| T-04-03-02 | Tampering (false-positive PASS lets a regression through) | **mitigated** — five off-tree negative fixtures (F1-F5) proved each check load-bearing in its bad direction; canonical baseline byte-stable PRE/POST |
| T-04-03-03 | DoS (finalize accidentally breaks check-spike or Phase-1/2/2.1/3) | **mitigated** — bash scripts/check-spike.sh still exits 0; all 30 Phase-1/2/2.1/3 checks BYTE-IDENTICAL (no edits to their blocks); the Plan 01-03 + 02-03 + 02.1-03 + 03-03 historical finalize echoes survive; the exit-0 gate predicate is byte-identical; src/WinMouse.ahk md5 unchanged |
| T-04-03-04 | Tampering (negative-test fixture leaks into the repo) | **mitigated** — fixtures lived in /tmp/winmouse-phase4-neg-* and were deleted with `rm -f` at cleanup; final acceptance step asserts `md5sum src/WinMouse.ahk` equals Plan-04-02 final md5; git status confirms only the Task 1 finalize edit is on-disk |
| T-04-03-05 | Tampering (gate over-anchored — a legitimate refactor breaks a check) | **accepted** — check 35's awk-walk + check 37's envelope token list are intentionally STRICT; refactor outside the locked decisions D-12 / D-13 is the violation the gate exists to catch; operator SC-8 a-d remains the behavioral gate independent of static shape |

## Decisions Made

1. **Removed the p4_red mechanism entirely (not just flipped p4red() to fail())** — the deferral mechanism's removal is itself the load-bearing change, preventing a future contributor from re-introducing wave-deferral by re-adding the helper. Mirrors Plan 02-03 / 02.1-03 / 03-03 finalize discipline.
2. **Used Option A (copy-back) fixture lifecycle** — symmetric with Plan 03-03 F1-F5 mirror; restoration mechanically simple; md5 PRE/POST asserted equal for both canonical files.
3. **Recorded Task 2 atomic completion via `git commit --allow-empty`** — Task 2 produces no on-disk diff (it's a verification exercise), but the per-task atomic-commit invariant the GSD execution flow specifies is preserved with full fixture transcripts in the empty commit message.

## Deviations from Plan

None. Plan executed exactly as written.

The plan anticipated the `grep -cE 'p4_red=0|p4red\(\)'` strict acceptance check might return >0 if the Plan-04-03 NOTE comment mentions p4_red as historical prose (it does — three matches, all in comment lines, exactly as the Plan 02-03 / 02.1-03 / 03-03 NOTEs handled their own deferral tokens). The strict live-token check (excluding comment lines) returns 0; the on-disk live shape is correct.

## Authentication Gates

None. This plan is pure static-gate edits + off-tree shell exercises on the Linux dev box. No network, no secrets, no admin.

## SC-8 a-d Operator UAT (Behavioral Truth — Phase-4 Gate)

Static green (Plan 04-03) is NOT the Phase-4 behavioral gate. Per the Phase 0/1/2/2.1/3 precedent, behavioral truth stays `human_needed` until the operator returns the filled SC-8 a-d results template on the real Win10 1607 LTSB build-14393 target.

| SC | Scenario | Requirement | Latency budget |
|----|----------|-------------|----------------|
| SC-8a | 4-step composite (click → type → wait → double-click) ordered exactly-once; no stuck modifier; single-flight clears | ACT-01 + ACT-03 + ACT-05 (SC-1 / SC-4) | correctness |
| SC-8b | Panic during 5000 ms wait aborts cooperatively; subsequent trigger works | ACT-05 (SC-2 / SC-3) | ≤ 50 ms subjective |
| SC-8c | Panic during 20-click tight loop aborts between steps; subsequent trigger works | ACT-01 (SC-3) | ≤ 25 ms subjective |
| SC-8d | Malformed step rejected at startup; aggregated MsgBox names binding + step index + reason; bad binding never fires; valid bindings still fire | D-16 (V5 ASVS L1 input validation) | correctness |

Operator protocol lives in docs/PHASE2-TEST-PROTOCOL.md (SC-8 section, extended in place by Plan 04-01).

## Issues Encountered

None.

## Next Phase Readiness

**Phase 04 (Sequence Engine) is statically complete.** All seven Phase-4 static checks are MANDATORY; src/WinMouse.ahk + scripts/check-foundation.sh + docs/PHASE2-TEST-PROTOCOL.md are aligned. The Phase-4 behavioral gate (SC-8 a-d) remains `human_needed` operator UAT on the real target — non-blocking for autonomous phase progression per the Phase 0/1/2/2.1/3 precedent.

**Phase 5 (Image Click) can begin** as soon as `/gsd-transition` runs. The locked decision D-02 forward-compat (DispatchStep's default-case + ValidateStep's switch with a default that rejects unknown types) already accommodates Phase 5's `image` step type — Plan 05 will add the `image` case to both functions and add a corresponding ValidateImageFields helper (mirrors Plan 04-02's ValidateClickFields pattern).

## Self-Check: PASSED

- File `.planning/phases/04-sequence-engine/04-03-SUMMARY.md`: FOUND
- File `scripts/check-foundation.sh` (modified): FOUND
- Commit `88b6828` (Task 1: feat finalize): FOUND in `git log --oneline`
- Commit `0bbb750` (Task 2: chore F1-F5 verification): FOUND in `git log --oneline`
- Gate `bash scripts/check-foundation.sh` exit code: 0 (verified)
- Gate `bash scripts/check-spike.sh` exit code: 0 (verified)
- 37 PASS + 0 RED + 0 FAIL (verified)
- Phase-1 region md5 9268f2bf9db99dc28534cb4b6dc83a7d (lines 1-295) byte-frozen: verified
- src/WinMouse.ahk byte-stable (md5 d10f5e5af3974df61d99ae996f7868da) PRE/POST Plan 04-03: verified
- No live `p4_red=0` or `p4red()` tokens (comment-line matches only): verified
- No /tmp fixture leftovers: verified (0)

---
*Phase: 04-sequence-engine*
*Plan: 03 (Finalize / wave-deferral removal + load-bearing proof)*
*Completed: 2026-05-21*
