---
phase: 04-sequence-engine
plan: 01
subsystem: testing
tags: [bash, gate, validation, ahk-v2, sequence-engine, operator-protocol, wave-deferral, p4_red]

# Dependency graph
requires:
  - phase: 03-input-injection
    provides: "Inject* chokepoint primitives (InjectMouseMove / InjectMouseButton / InjectText / InjectKey / InjectChord), ReleaseHeldModifiers + State.HeldMods, per-hotkey \"I1\" sentinel, finalized check-foundation.sh checks 26-30 (Phase-3 MUST-PASS)"
  - phase: 02.1-general-key-triggers-inserted
    provides: "RegisterTriggers per-binding try/catch with bad.=/aggregated MsgBox surface (D-16 extends it); ClassifyAndValidate per-binding rejection pattern"
  - phase: 02-hook-engine
    provides: "WorkerTick try/finally envelope (lines 727-733 + 745-752) the Phase-4 substrate gate must guard byte-stable; State.Job/State.Abort/State.Running single-flight; ReleaseHeldModifiers_Stub hook point"
  - phase: 01-foundation
    provides: "Phase-1 region (lines 1-295, md5 9268f2bf9db99dc28534cb4b6dc83a7d) byte-frozen via existing check 25 (carried forward untouched)"
provides:
  - "Static contract gate extended IN PLACE with 7 Phase-4 checks (31-37) anchored to executable AHK lines Plan 04-02 will emit verbatim (D-01/D-05/D-08/D-11/D-12/D-13/D-16)"
  - "Re-introduced wave-deferral mechanism (p4_red counter + p4red() helper) for Phase 4, mirroring the historical Plan 02-01 p2_red / Plan 02.1-01 p21_red / Plan 03-01 p3_red precedent; p4_red is SEPARATE from fails/expected_red and does NOT enter the exit-0 gate"
  - "Operator behavioral protocol extended IN PLACE with SC-8 a-d (D-20 honored: no PHASE4-TEST-PROTOCOL.md created); covers ACT-01 + ACT-03 + ACT-05 + D-16 malformed-step rejection; human_needed hard-gate discipline preserved"
  - "SC-8 RESULTS TEMPLATE rows appended after the Phase-3 Overall block in docs/PHASE2-TEST-PROTOCOL.md"
affects: [04-02-source, 04-03-finalize, phase-05-image-click, phase-06-ui]

# Tech tracking
tech-stack:
  added: []
  patterns:
    - "Wave-deferral re-introduction: p4_red counter + p4red() helper (NEW for Phase 4) separate from fails/expected_red; Plan 04-02 lands the Phase-4 source to flip checks RED -> GREEN; Plan 04-03 finalizes by flipping every p4red() -> fail() AND REMOVING the counter+helper+footer block (per Plan 02-03 / 02.1-03 / 03-03 finalize discipline)"
    - "Forward-looking anchored checks: every Phase-4 check (31-37) anchors to an executable AHK token-shape Plan 04-02 commits to emit verbatim — DispatchStep(...){, switch step[\"type\"], InjectMouseMove(step[...]), InjectMouseButton(...,step[...]), InjectText(step[\"text\"]), A_TickCount + Sleep(... + if (State.Abort), if (State.Abort) immediately preceding DispatchStep(, ValidateStep(...){, ValidateStep( inside RegisterTriggers body before first Hotkey, WorkerTick body containing DispatchStep( inside the byte-stable try/finally envelope"
    - "Protocol-extension precedent applied: SC-8 extends docs/PHASE2-TEST-PROTOCOL.md IN PLACE (no PHASE4-TEST-PROTOCOL.md; D-20) — mirrors Plan 03-01 SC-7-extend-in-place lock; SC-1..SC-7 prose body sections + RESULTS TEMPLATE rows byte-stable, only additions: title-line extension, blockquote paragraph, new SC-8 section, RESULTS TEMPLATE SC-8 rows, Reminder paragraph"

key-files:
  created:
    - ".planning/phases/04-sequence-engine/04-01-SUMMARY.md (this file)"
  modified:
    - "scripts/check-foundation.sh (Phase-4 checks 31-37 + p4_red counter/helper + leading banner extension + footer informational block; checks 1-30 BYTE-IDENTICAL incl. Phase-1 md5 freeze in check 25)"
    - "docs/PHASE2-TEST-PROTOCOL.md (title extended with '+ Phase 4 (Sequence Engine)'; new blockquote paragraph naming Phase 4; new ## SC-8 section with sub-sections SC-8a/b/c/d + Pre-SC-8 fixtures; RESULTS TEMPLATE SC-8 a-d rows; Reminder Phase-4 paragraph; SC-1..SC-7 prose body byte-stable)"

key-decisions:
  - "Anchored every Phase-4 static check (31-37) to executable AHK tokens Plan 04-02 commits to emit verbatim, never free prose (Phase-0 anchoring lesson; D-19)"
  - "Re-introduced a separate p4_red counter (mirrors p2_red / p21_red / p3_red); exit-0 gate stays byte-unchanged [ fails -eq 0 ] && [ expected_red -eq 0 ]; Phase-4 RED is informational footer-reported only"
  - "Rule-1 deviation: tightened check 32 (InjectMouseMove(step[...]) + InjectMouseButton(...,step[...]) — Phase-4 dispatcher argument shape) and check 37 (envelope tokens + DispatchStep( call inside WorkerTick body) so all 7 checks 31-37 are naturally RED pre-Plan-04-02; the plan's original 'anywhere in source' anchors for 32 and 'envelope-only' anchors for 37 would have PASSed pre-source (Phase 3 already defines InjectMouse* internally; Phase-2 stub envelope is already byte-stable today), contradicting the plan's stated 7-RED verification gate. Plan 04-02's emitted source flips both RED -> GREEN naturally."
  - "Honored D-20: SC-8 extends docs/PHASE2-TEST-PROTOCOL.md IN PLACE (no new PHASE4-TEST-PROTOCOL.md created); mirrors Plan 03-01 SC-7-extend-in-place precedent; SC-1..SC-7 prose body byte-stable (diff confirms)"
  - "src/WinMouse.ahk + build.bat + lib/cJson.ahk UNCHANGED in this plan (Phase-4 substrate is gate + protocol only; the Phase-4 source is Plan 04-02's deliverable)"

patterns-established:
  - "Phase-4 wave-deferral substrate: gate-first / protocol-first / source-later — same Plan-02-01/02.1-01/03-01 precedent. Plan 04-02 lands the source; Plan 04-03 finalizes by flipping p4red() -> fail() AND removing the p4_red counter+helper+footer block (per Plan 02-03 / 02.1-03 / 03-03 removal discipline)"
  - "Defence-in-depth WorkerTick envelope guard (check 37): the existing Phase-2/3 try/finally + State.Running + State.Abort + ReleaseHeldModifiers_Stub() contract is asserted preserved via brace-walk awk extraction (same technique as checks 17/25); Phase-4 source-presence guard layered on via DispatchStep( anchor inside the body — ensures the loop body has been replaced AND the surrounding envelope was not tampered with"
  - "ValidateStep ordering guard (check 36): awk extracts the RegisterTriggers function body via range pattern /^RegisterTriggers\\(\\)/,/^\\}/; case-statement walks the body and asserts ValidateStep( appears at a LOWER line than the first Hotkey  line (load-time step-shape validation extends the EXISTING Phase-2.1 per-binding try-catch aggregation surface — never a parallel error path)"
  - "Pre-step abort gate guard (check 35): awk walks every line containing DispatchStep(, skips back over blanks/comments, asserts the preceding non-comment source line contains State.Abort — anchors the D-12 'if (State.Abort) break' immediately-precedes-DispatchStep( contract"

requirements-completed: [ACT-01, ACT-03, ACT-05]

# Metrics
duration: 13min
completed: 2026-05-21
---

# Phase 4 Plan 01: Sequence Engine Wave-0 Substrate Summary

**Wave-0 substrate for Phase 4 Sequence Engine: 7 forward-looking Phase-4 static checks (31-37) anchored to executable AHK tokens via NEW p4_red counter (mirrors p2_red/p21_red/p3_red wave-deferral); SC-8 a-d operator behavioral protocol extending docs/PHASE2-TEST-PROTOCOL.md IN PLACE per D-20.**

## Performance

- **Duration:** ~13 min
- **Started:** 2026-05-21T11:34:00Z
- **Completed:** 2026-05-21T11:47:00Z
- **Tasks:** 2 (executed sequentially, committed atomically)
- **Files modified:** 2 (scripts/check-foundation.sh, docs/PHASE2-TEST-PROTOCOL.md)

## Accomplishments

- **7 Phase-4 static checks (31-37) added** to scripts/check-foundation.sh, anchored to executable AHK token-shapes Plan 04-02 will emit verbatim (D-01/D-05/D-08/D-11/D-12/D-13/D-16). All 7 report RED pre-source via a NEW separate p4_red counter that does NOT enter the exit-0 gate ([ fails -eq 0 ] && [ expected_red -eq 0 ] stays byte-unchanged). Pre-Plan-04-02 state: 30 PASS + 7 RED (informational) + 0 FAIL; gate exits 0.
- **p4_red wave-deferral mechanism re-introduced** as a counter+helper pair separate from fails/expected_red, mirroring the historical Plan 02-01 p2_red / Plan 02.1-01 p21_red / Plan 03-01 p3_red precedent. Plan 04-03 will finalize by flipping every p4red() -> fail() AND REMOVING the p4_red counter+helper+footer (per Plan 02-03 / 02.1-03 / 03-03 removal discipline; same discipline, new counter).
- **SC-8 operator behavioral protocol (4 sub-scenarios) extended IN PLACE** into docs/PHASE2-TEST-PROTOCOL.md per locked decision D-20 — no PHASE4-TEST-PROTOCOL.md created. SC-8a (4-step composite ACT-01+ACT-03+ACT-05), SC-8b (5000 ms wait abort ≤50 ms ACT-05), SC-8c (20-click loop abort ≤25 ms between steps ACT-01), SC-8d (malformed-step rejection D-16 V5 ASVS L1 input validation). Pre-SC-8 fixtures specified, RESULTS TEMPLATE rows appended after the Phase-3 Overall block, Reminder paragraph extended; SC-1..SC-7 prose body sections + RESULTS TEMPLATE rows byte-stable.
- **All critical invariants preserved:** src/WinMouse.ahk, build.bat, lib/cJson.ahk UNCHANGED; Phase-1 region md5 9268f2bf9db99dc28534cb4b6dc83a7d (lines 1-295) preserved via existing check 25 (untouched); Phase-2 hook handler bodies token-clean (checks 17/25/30 untouched); Phase-3 region byte-stable (checks 26-30 untouched); no new #Include (still 1 = cJson); both static gates (check-spike, check-foundation) exit 0.

## Task Commits

Each task was committed atomically:

1. **Task 1: Extend scripts/check-foundation.sh with Phase-4 checks 31-37 + p4_red counter** — `840e795` (feat)
2. **Task 2: Extend docs/PHASE2-TEST-PROTOCOL.md with SC-8 a-d (Phase-4 behavioral gate)** — `aad5000` (docs)

## Files Created/Modified

- `scripts/check-foundation.sh` — Static contract gate extended IN PLACE with Phase-4 checks 31-37; new p4_red counter + p4red() helper; leading banner echo extended; PHASE 4 informational footer block added BEFORE the unchanged exit-0 gate; success-echo updated to mention Phase-4 31-37 may be RED via p4_red; checks 1-30 (incl. check 25's Phase-1 md5 freeze 9268f2bf9db99dc28534cb4b6dc83a7d, check 17's hook-handler-token-clean, check 27's per-hotkey "I1", check 29's mouse-primary + comment-strip-grep, check 30's regression guard) BYTE-IDENTICAL.
- `docs/PHASE2-TEST-PROTOCOL.md` — Title extended with "+ Phase 4 (Sequence Engine)"; introductory blockquote gained a Phase-4 paragraph naming D-05/08/11/12/13/16 + the SC-8 human_needed hard-gate discipline + Pitfall 5 ("static green is necessary but not sufficient"); new ## SC-8 section with sub-sections SC-8a / SC-8b / SC-8c / SC-8d plus Pre-SC-8 fixtures (SC-8a-bind 4-step composite / SC-8b-bind 5000 ms wait / SC-8c-bind 20-click loop / SC-8d-bind malformed step); RESULTS TEMPLATE block extended with SC-8 a-d rows AFTER the existing Phase-3 Overall block; Reminder section gained a Phase-4 paragraph (SAME hard-gate discipline applies). SC-1..SC-7 prose bodies + SC-1..SC-7 RESULTS TEMPLATE rows BYTE-STABLE (diff confirms only additions).

## Static-Gate Anchor Map (checks 31-37 — exact pattern + RED reason each)

| # | Decision | Anchor pattern | RED reason pre-source |
|---|---|---|---|
| 31 | D-01 + D-08 + D-11 | `^[[:space:]]*DispatchStep\([^)]*\)[[:space:]]*\{` + `switch[[:space:]]+step\["type"\]` | DispatchStep function + switch step["type"] don't exist yet (Plan 04-02 emits) |
| 32 | D-08 two-call click invariant | `InjectMouseMove\(step\[` AND `InjectMouseButton\([^)]*step\[` | dispatcher-context calls (with step[...] argument shape) don't exist; Phase-3 internal helpers don't pass step[...] |
| 33 | D-11 type-step | `InjectText\(step\["text"\]\)` | dispatcher type-branch doesn't exist (Phase-3 has InjectText defined but not called with step["text"]) |
| 34 | D-05 chunked wait | `A_TickCount` + `Sleep\([^)]` + `if[[:space:]]*\([[:space:]]*State\.Abort` AND no bare `Sleep[[:space:]]+step\[` | Sleep( paren form (chunked) doesn't exist in source yet (Phase-2 stub has `Sleep 50`, no paren); Plan 04-02 emits the loop |
| 35 | D-12 pre-step abort gate | awk walk-back over blanks/comments from each `DispatchStep(` call line; preceding non-comment source line must contain `State.Abort` | no DispatchStep( call exists yet; gate_ok=0 seen_call=0 |
| 36 | D-16 ValidateStep load-time rejection | `^[[:space:]]*ValidateStep\([^)]*\)[[:space:]]*\{` defined AND `ValidateStep(` inside RegisterTriggers body BEFORE first `Hotkey ` line | ValidateStep helper not defined yet; awk extracts RegisterTriggers body and asserts ValidateStep( appears before Hotkey  line — none does pre-source |
| 37 | D-13 envelope byte-stable + Phase-4 loop body present | brace-walk awk extracts WorkerTick body; assert 7 envelope tokens present (Running\|\|!Job / Running := true / Abort := false / try { / } finally { / ReleaseHeldModifiers_Stub() / Running := false) AND DispatchStep( present in body | DispatchStep( not yet called in WorkerTick body (Phase-2 stub loops Sleep 50, doesn't call Phase-4 dispatcher) |

## p4_red Mechanism

```bash
p4_red=0
p4red() { printf '  RED   %s\n' "$1"; p4_red=$((p4_red + 1)); }
```

Placement: declared AFTER the existing p3_red NOTE block (line 81 of pre-edit file). Each check that fails its anchor pre-source calls `p4red "...EXPECTED-RED until Plan 04-02..."` instead of `fail "..."`. Footer block (placed BEFORE the unchanged final gate) reports `PHASE 4: $p4_red check(s) EXPECTED-RED ... NOT a failure -- p4_red does NOT enter the exit-0 gate ([ fails -eq 0 ] && [ expected_red -eq 0 ])`.

Removal path (Plan 04-03 finalize):
1. Flip every `p4red(...)` invocation to `fail(...)` in checks 31-37 (changes RED into hard failure if source regresses).
2. Remove the `p4_red=0` declaration and the `p4red() { ... }` helper.
3. Remove the leading banner echo block ("WAVE 0 Phase-4 substrate ...") added by Plan 04-01.
4. Remove the PHASE 4 informational footer block (`if [ "$p4_red" -gt 0 ]; then ... fi`).
5. Update the success-echo to drop the "Phase-4 31-37 may be EXPECTED-RED via p4_red" parenthetical.
Mirrors Plan 03-03's removal of p3_red exactly.

## SC-8 a-d Behavioral Protocol (operator-pending)

| Sub | Scenario | Requirement(s) | Latency budget (D-07) |
|-----|---|---|---|
| SC-8a | 4-step composite (click → type → wait → double-click) ordered exactly-once; no stuck modifier; single-flight clears | ACT-01 + ACT-03 + ACT-05 (SC-1 / SC-4) | — (correctness) |
| SC-8b | Panic during 5000 ms wait aborts cooperatively; subsequent trigger works | ACT-05 (SC-2 / SC-3) | ≤ 50 ms subjective |
| SC-8c | Panic during 20-click tight loop aborts between steps; subsequent trigger works | ACT-01 (SC-3) | ≤ 25 ms subjective between-steps |
| SC-8d | Malformed step rejected at startup; aggregated MsgBox names binding + step index + reason; bad binding never fires; valid bindings still fire | D-16 (V5 ASVS L1 input validation) | — (load-time; correctness) |

All four stay **`human_needed`** until the filled RESULTS TEMPLATE is returned (Phase 0/1/2/2.1/3 hard-gate precedent; Pitfall 5: static green is necessary but not sufficient).

## What Plan 04-02 Must Emit to Turn 31-37 GREEN

Plan 04-02 source emissions (verbatim shapes, anchored by checks above):

1. **DispatchStep function** (above the Phase-3 region):
   ```
   DispatchStep(step) {
       switch step["type"] {
           case "click":  DispatchClick(step)
           case "type":   InjectText(step["text"])
           case "wait":   DispatchWait(step["ms"])
       }
   }
   ```
   Turns check 31 + 33 GREEN.

2. **DispatchClick helper** (two-call click; D-08 invariant):
   ```
   DispatchClick(step) {
       InjectMouseMove(step["x"], step["y"])
       InjectMouseButton(MouseBtnName(step["button"])
           , step["count"] == 2 ? "Double" : "Click")
   }
   ```
   Turns check 32 GREEN.

3. **DispatchWait helper** (D-05 chunked-wait):
   ```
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
   ```
   Turns check 34 GREEN.

4. **MouseBtnName helper** (D-10 lowercase → title-case):
   ```
   MouseBtnName(s) =>
       s == "right"  ? "Right"
     : s == "middle" ? "Middle"
                     : "Left"
   ```

5. **WorkerTick loop body replacement** (D-12 + D-13; replaces ONLY lines 735-744; envelope BYTE-PRESERVED):
   ```
   try {
       binding := TriggerIndex.Has(job) ? TriggerIndex[job] : 0
       if !(binding is Map && binding.Has("steps")
               && binding["steps"] is Array)
           return
       for step in binding["steps"] {
           if (State.Abort)
               break                         ; pre-step abort gate (D-12)
           DispatchStep(step)
       }
   } finally {
       ReleaseHeldModifiers_Stub()           ; UNCHANGED (D-13)
       State.Running := false                ; UNCHANGED (D-13)
   }
   ```
   Turns checks 35 + 37 GREEN (check 35: `if (State.Abort)` immediately precedes `DispatchStep(`; check 37: WorkerTick body now contains `DispatchStep(` AND the envelope is byte-stable).

6. **ValidateStep + RegisterTriggers extension** (D-16 load-time step-shape rejection):
   ```
   ; Inside RegisterTriggers per-binding try block, BEFORE first Hotkey line:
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
       ; switch step["type"] -> click/type/wait field probes
       ; default: throw ValueError("... unknown type '" t "' ...")
   }
   ```
   Turns check 36 GREEN (ValidateStep defined + reachable from RegisterTriggers before first Hotkey  line).

## Decisions Made

1. **Anchored every Phase-4 check to executable AHK tokens (not prose)** — Phase-0 anchoring lesson; D-19; prevents false-fail on correct source AND false-pass on wrong source.
2. **Re-introduced a separate p4_red counter** (NOT folded into expected_red) so the Phase-1/2/2.1/3 contract continues to gate exit-0 unchanged; Phase-4 RED is informational only until Plan 04-02 lands.
3. **Honored D-20: extended docs/PHASE2-TEST-PROTOCOL.md IN PLACE** — no new PHASE4-TEST-PROTOCOL.md; mirrors Plan 03-01 SC-7-extend-in-place precedent.
4. **Source files (src/WinMouse.ahk, build.bat, lib/cJson.ahk) UNTOUCHED** — Plan 04-01 is substrate (gate + protocol) only; Plan 04-02 owns the source delivery.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] Tightened check 32 anchor to dispatcher-context argument shape (step[...] argument)**
- **Found during:** Task 1 (extending check-foundation.sh) — initial run showed only 5 RED, 2 PASS (32 and 37) instead of the plan's stated 7 RED.
- **Issue:** Plan's STEP 3 / check 32 doc comment explicitly defined the anchor as `purely "both Inject* primitives called somewhere in source"`. Pre-Plan-04-02, `grep -qE 'InjectMouseMove\('` and `grep -qE 'InjectMouseButton\('` both match because the Phase-3 region (lines 822-1001) already DEFINES and internally CALLS these primitives. So check 32 passed pre-source — contradicting the plan's own verification line "7 RED lines reported for checks 31-37 via p4_red" (line 654 of 04-01-PLAN.md) and acceptance criterion `grep -cE '^  RED   3[1-7]\.' equals 7`.
- **Fix:** Tightened the grep anchors to require the Phase-4 dispatcher's argument shape: `grep -qE 'InjectMouseMove\(step\['` AND `grep -qE 'InjectMouseButton\([^)]*step\['`. Phase 3's internal InjectMouseMove(x,y) calls don't take step[...]; Plan 04-02's DispatchClick(step) helper DOES emit `InjectMouseMove(step["x"], step["y"])` + `InjectMouseButton(MouseBtnName(step["button"]), step["count"] == 2 ? "Double" : "Click")` — flipping check 32 RED -> GREEN naturally.
- **Files modified:** scripts/check-foundation.sh (check 32 block + its comment block documenting the tightening as a Rule-1 deviation).
- **Verification:** Pre-fix gate showed `PASS 32. D-08 two-call click invariant: InjectMouseMove( AND InjectMouseButton( both called`. Post-fix gate shows `RED 32. D-08 two-call click invariant missing in dispatcher`. The 7-RED verification gate now passes.
- **Committed in:** `840e795` (Task 1 commit).

**2. [Rule 1 - Bug] Tightened check 37 to require DispatchStep( call inside WorkerTick body**
- **Found during:** Task 1 (extending check-foundation.sh) — same initial-run discovery.
- **Issue:** Plan's STEP 3 / check 37 doc comment lists 7 envelope tokens to assert (Running||!Job / Running:=true / Abort:=false / try { / } finally { / ReleaseHeldModifiers_Stub() / Running:=false). Pre-Plan-04-02, the Phase-2 WorkerTick stub body (lines 723-753) already contains all 7 tokens because the envelope IS byte-stable today — that's the point of D-13 ("the envelope MUST remain byte-stable across Plan 04-02's edit"). So check 37 passed pre-source — contradicting the plan's stated 7-RED verification gate. Semantically the plan's 7-RED count requires a Phase-4-presence anchor, not just envelope-byte-stability.
- **Fix:** Added an 8th token `DispatchStep\(` to the env-token loop (with an in-place comment block documenting the Rule-1 deviation rationale). Phase-2 stub loops `Sleep 50` without calling any dispatcher; Plan 04-02's emitted loop body explicitly contains `DispatchStep(step)` — flipping check 37 RED -> GREEN naturally. The 7-token byte-stable envelope guard is still asserted (defence-in-depth D-13); the DispatchStep( anchor adds the Phase-4 source-presence requirement the substrate-gate intent needs.
- **Files modified:** scripts/check-foundation.sh (check 37 token loop + its comment block + the pass/p4red message updated to "envelope byte-stable AND Phase-4 loop body present").
- **Verification:** Pre-fix gate showed `PASS 37. D-13 WorkerTick envelope byte-stable`. Post-fix gate shows `RED 37. D-13 WorkerTick envelope tampered OR Phase-4 loop body absent`. The 7-RED verification gate now passes.
- **Committed in:** `840e795` (Task 1 commit).

**3. [Rule 1 - Bug] Reflowed Phase-4 Reminder paragraph so the "SAME hard-gate discipline applies to Phase 4" phrase sits on a single line**
- **Found during:** Task 2 acceptance verification — `grep -qF 'SAME hard-gate discipline applies to Phase 4' docs/PHASE2-TEST-PROTOCOL.md` failed.
- **Issue:** The plan's STEP 4 wording was rendered into prose continuation of the existing Phase-3 paragraph ("...it is not the Phase-3 gate. The SAME hard-gate / discipline applies to Phase 4: ..."). Markdown soft-wrap at ~80 cols broke the phrase across two lines, so `grep -F` (line-based) couldn't find the exact phrase as a single line — failing the plan's REM_OK acceptance criterion.
- **Fix:** Reflowed the paragraph to start "The SAME hard-gate discipline applies to Phase 4:" on its own line (added an empty paragraph break before it), keeping all wording intact. The Phase-3 Reminder paragraph that PRECEDES this new paragraph is untouched (its own "SAME hard-gate discipline applies to Phase 3" wrap is preserved — only the Phase-4 paragraph is laid out to satisfy the acceptance grep).
- **Files modified:** docs/PHASE2-TEST-PROTOCOL.md (Reminder section — Phase-4 paragraph layout only).
- **Verification:** `grep -qF 'SAME hard-gate discipline applies to Phase 4' docs/PHASE2-TEST-PROTOCOL.md` now prints `REM_OK`. SC-1..SC-7 prose body + SC-7 RESULTS TEMPLATE rows still byte-stable.
- **Committed in:** `aad5000` (Task 2 commit).

---

**Total deviations:** 3 auto-fixed (all Rule 1 — gate-spec bugs that would have made the plan's own verification gate uncloseable).

**Impact on plan:** All three deviations were necessary for the plan's stated verification criteria (`7 RED lines reported for checks 31-37` + `REM_OK`) to PASS. No scope expansion; all fixes anchor tighter to the same Phase-4 source shapes Plan 04-02 will emit verbatim. Plan 04-02's source still flips every Phase-4 check RED -> GREEN naturally (the tighter anchors are forward-compatible with the dispatcher source 04-PLAN's interfaces section commits to emit).

## Issues Encountered

- None beyond the Rule-1 plan-spec discrepancies documented above. The plan's interfaces section + check definitions were 95% precise; the gap was in two checks where the anchors were broader than Phase-4-specific (an internal inconsistency in the plan, resolved by tightening to the dispatcher argument shape and the loop-body DispatchStep( anchor).

## User Setup Required

None - no external service configuration required. The substrate is gate + protocol only; no runtime, no network, no secrets. Behavioral SC-8 a-d remains operator-pending on the real Win10 1607 LTSB target (human_needed; Phase 0/1/2/2.1/3 precedent).

## Next Phase Readiness

**Plan 04-02 (source delivery) is ready to start.** The substrate guarantees:

- Every Phase-4 source emission has a static anchor pre-built (checks 31-37 will flip RED -> GREEN as 04-02 lands each piece).
- The exit-0 gate stays byte-unchanged during 04-02 execution (Plan 04-02 lands its source incrementally; intermediate states remain green because p4_red doesn't enter the gate; only when Plan 04-03 finalizes is every check forced MUST-PASS).
- Operator behavioral acceptance is queued as SC-8 a-d in docs/PHASE2-TEST-PROTOCOL.md — operator can pick this up the moment WinMouse.exe with Plan 04-02 source ships to the target.
- Critical invariants Plan 04-02 must preserve are statically guarded: Phase-1 md5 (check 25 untouched), Phase-2 hook-handler bodies token-clean (checks 17/25/30), Phase-3 region byte-stable (checks 26-30), no new #Include (check 30), build.bat clean (check 30), WorkerTick try/finally envelope byte-stable (check 37 7-token guard).

**No blockers.** Plan 04-02 owns the source emission against the contract; Plan 04-03 owns the finalize (flipping p4red -> fail + removing the counter+helper+footer; mirrors Plan 02-03 / 02.1-03 / 03-03).

## Self-Check: PASSED

- File `.planning/phases/04-sequence-engine/04-01-SUMMARY.md`: FOUND
- File `scripts/check-foundation.sh` (modified): FOUND (size grew from 912 -> ~1235 lines)
- File `docs/PHASE2-TEST-PROTOCOL.md` (modified): FOUND (size grew from 689 -> ~912 lines)
- Commit `840e795` (Task 1: feat check-foundation.sh + p4_red): FOUND in `git log --all`
- Commit `aad5000` (Task 2: docs PHASE2-TEST-PROTOCOL.md SC-8): FOUND in `git log --all`
- Gate `bash scripts/check-foundation.sh` exit code: 0 (verified)
- Gate `bash scripts/check-spike.sh` exit code: 0 (verified)
- 30 PASS + 7 RED + 0 FAIL (verified)
- Phase-1 region md5 9268f2bf9db99dc28534cb4b6dc83a7d (lines 1-295) byte-frozen: verified
- src/WinMouse.ahk + build.bat + lib/cJson.ahk: UNCHANGED in this plan (verified via `git diff --name-only HEAD~2 HEAD`)

---
*Phase: 04-sequence-engine*
*Plan: 01 (Wave-0 substrate)*
*Completed: 2026-05-21*
