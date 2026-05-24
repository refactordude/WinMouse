---
phase: 05-image-click-capture
plan: 01
subsystem: testing
tags: [bash, gate, validation, ahk-v2, image-click, findtext, vendoring, operator-protocol, wave-deferral, p5_red]

# Dependency graph
requires:
  - phase: 04-sequence-engine
    provides: "Finalized Phase-4 dispatcher cluster (DispatchStep + DispatchClick + DispatchWait + MouseBtnName) byte-stable from Plan 04-02; ValidateStep load-time validator + RegisterTriggers per-binding try/catch with bad.=/aggregated MsgBox surface (D-12 extends it); WorkerTick try/finally envelope byte-preserved; checks 31-37 finalized MUST-PASS via Plan 04-03"
  - phase: 03-input-injection
    provides: "Inject* chokepoint primitives (InjectMouseMove / InjectMouseButton) the Phase-5 DispatchImage will call; per-hotkey \"I1\" sentinel pattern for the new Ctrl+Shift+NumpadDot/Del capture hotkey; ReleaseHeldModifiers + State.HeldMods carried through Phase-4 envelope"
  - phase: 02.1-general-key-triggers-inserted
    provides: "RegisterTriggers per-binding try/catch with bad.=/aggregated MsgBox surface (D-12 ValidateImageFields throws ValueError into the SAME aggregated path — never a parallel error path)"
  - phase: 02-hook-engine
    provides: "Hotkey + State.Running single-flight gate that CaptureCoord respects via D-28 (no-op while running); $-forced hotkey + per-hotkey \"I1\" InputLevel sentinel pattern reused for the capture key"
  - phase: 01-foundation
    provides: "Phase-1 region (lines 1-295, md5 9268f2bf9db99dc28534cb4b6dc83a7d) byte-frozen via existing check 25 (carried forward untouched); lib/cJson.ahk vendoring discipline (provenance header + md5 freeze) mirrored for lib/FindText.ahk"
provides:
  - "lib/FindText.ahk vendored verbatim from Descolada/AHK-v2-libraries (FindTextDpi.ahk v9.1 — closest accessible v2 single-file fork from the Linux dev box; v9.7+ canonical feiyue source returned 403 from forum) with a WinMouse provenance header mirroring lib/cJson.ahk lines 1-21 layout; never edited locally; FINAL md5 1ae0054b50a11cc9c0e5e939dab6a21c frozen via static check 39"
  - "Static contract gate extended IN PLACE with 9 Phase-5 checks (38-46) anchored to executable AHK lines Plan 05-02 will emit verbatim AND to lib/FindText.ahk file existence + md5 freeze (D-01/D-03/D-08/D-12/D-13/D-16/D-18/D-19/D-23/D-24)"
  - "NEW wave-deferral mechanism (p5_red counter + p5red() helper) for Phase 5, mirroring the historical Plan 02-01 p2_red / Plan 02.1-01 p21_red / Plan 03-01 p3_red / Plan 04-01 p4_red precedent; p5_red is SEPARATE from fails/expected_red and does NOT enter the exit-0 gate"
  - "Operator behavioral protocol extended IN PLACE with SC-9 a-f (D-22 honored: no PHASE5-TEST-PROTOCOL.md created); covers IMG-01 happy path + IMG-02 not-found abort + IMG-03 ambiguity abort + IMG-03+IMG-04 tolerance+region + IMG-05 wait-for-appearance + panic mid-wait + ACT-02 capture round-trip; human_needed hard-gate discipline preserved"
  - "SC-9 RESULTS TEMPLATE rows appended after the Phase-4 Overall block in docs/PHASE2-TEST-PROTOCOL.md"
affects: [05-02-source, 05-03-finalize, phase-06-ui]

# Tech tracking
tech-stack:
  added:
    - "FindText (AHK v2 community library, feiyue source via Descolada AHK-v2-libraries DPI-aware mirror, file vendored as lib/FindText.ahk v9.1; pure-AHK; no DLL; Ahk2Exe-safe; single-self-contained-.exe constraint preserved)"
  patterns:
    - "Wave-deferral re-introduction: p5_red counter + p5red() helper (NEW for Phase 5) separate from fails/expected_red; Plan 05-02 lands the Phase-5 source to flip checks RED -> GREEN; Plan 05-03 finalizes by flipping every p5red() -> fail() AND REMOVING the counter+helper+footer block (per Plan 02-03 / 02.1-03 / 03-03 / 04-03 finalize discipline)"
    - "Vendored single-file library + provenance-header + md5-freeze: lib/FindText.ahk mirrors lib/cJson.ahk's 21-line WinMouse banner (Library / Pinned tag / Source URL / Pinned upstream-md5 / which-build prose / do-not-edit warning); upstream content verbatim from line 22 onwards; FINAL md5 (header + upstream) frozen via static check 39 (Phase-1 md5-freeze pattern mirror)"
    - "Forward-looking anchored checks: every Phase-5 check (38-46) anchors to an executable AHK token-shape Plan 05-02 commits to emit verbatim — DispatchImage(...){, case \"image\":, ValidateImageFields function header, FileExist( + is Float|Integer + region[xywh] + wait_ms + \"center\"|\"topleft\", CaptureCoord(...){ + Hotkey \"$^+NumpadDot\"/\"$^+NumpadDel\" with \"I1\", A_IconTip := + SetTimer(...,-1) + ReportStepFailure, A_TickCount + Sleep( + if (State.Abort) + FindText( inside DispatchImage body, 0.05 literal + ok.Length runner-up proxy inside DispatchImage body, byte-stable Phase-4 dispatcher cluster envelope (DispatchClick/DispatchWait/MouseBtnName Plan-04-02 signatures unchanged)"
    - "Protocol-extension precedent applied: SC-9 extends docs/PHASE2-TEST-PROTOCOL.md IN PLACE (no PHASE5-TEST-PROTOCOL.md; D-22) — mirrors Plan 02.1-01 / 03-01 / 04-01 extend-in-place precedent; SC-1..SC-8 prose body sections + RESULTS TEMPLATE rows byte-stable (543 lines unchanged in /^## SC-1 /,/^## SC-9 — /); only additions: title-line extension, blockquote paragraph, new SC-9 section, RESULTS TEMPLATE SC-9 rows, Reminder paragraph"

key-files:
  created:
    - "lib/FindText.ahk (vendored Descolada FindTextDpi v9.1 + WinMouse provenance header; 3465 lines; FINAL md5 1ae0054b50a11cc9c0e5e939dab6a21c; UPSTREAM md5 d1e92aeaca37ac2e4206799373f1937a)"
    - ".planning/phases/05-image-click-capture/05-01-SUMMARY.md (this file)"
  modified:
    - "scripts/check-foundation.sh (Phase-5 checks 38-46 + p5_red counter/helper + leading banner extension + footer informational block + FINDTEXT path variable + success-echo extended; checks 1-37 BYTE-IDENTICAL incl. Phase-1 md5 freeze in check 25)"
    - "docs/PHASE2-TEST-PROTOCOL.md (title extended with '+ Phase 5 (Image-Click & Capture)'; new blockquote paragraph naming Phase 5; new ## SC-9 section with sub-sections SC-9a/b/c/d/e/f + Pre-SC-9 fixtures; RESULTS TEMPLATE SC-9 a-f rows; Reminder Phase-5 paragraph; SC-1..SC-8 prose body byte-stable)"

key-decisions:
  - "Vendored FindTextDpi v9.1 (Descolada AHK-v2-libraries mirror, closest accessible v2 single-file fork) instead of canonical feiyue v9.7+: the canonical forum thread t=116471 returned HTTP 403 from the Linux dev box at vendor time, and alexmk92/FindText-v2 is v8.9 (too old). v9.1 satisfies the functional spec required by CLAUDE.md Image-Matching Approach (binarization + tunable err0/err1 fault tolerance + single .ahk file + no DLL + Ahk2Exe-safe). Residual gap: the v9.7+ dilation algorithm (called by passing a negative err0/err1) is not explicitly present in v9.1; a future tag-bump replaces it once a v9.7+ public mirror surfaces (re-vendor = update provenance header URL + tag + md5 + re-run check 39)."
  - "Anchored every Phase-5 static check (38-46) to executable AHK tokens Plan 05-02 commits to emit verbatim (and to lib/FindText.ahk md5 in check 39), never free prose (Phase-0 anchoring lesson; D-19)"
  - "Introduced a separate p5_red counter (mirrors p2_red / p21_red / p3_red / p4_red); exit-0 gate stays byte-unchanged [ fails -eq 0 ] && [ expected_red -eq 0 ]; Phase-5 RED is informational footer-reported only"
  - "Honored D-22: SC-9 extends docs/PHASE2-TEST-PROTOCOL.md IN PLACE (no new PHASE5-TEST-PROTOCOL.md created); mirrors Plan 02.1-01 / 03-01 / 04-01 SC-X-extend-in-place precedent; SC-1..SC-8 prose body byte-stable (diff confirms 543 lines unchanged in /^## SC-1 /,/^## SC-9 — / region)"
  - "src/WinMouse.ahk + build.bat + lib/cJson.ahk UNCHANGED in this plan (Phase-5 substrate is gate + protocol + vendored library only; the Phase-5 source is Plan 05-02's deliverable)"

patterns-established:
  - "Phase-5 wave-deferral substrate: gate-first / protocol-first / library-first / source-later — same Plan-02-01 / 02.1-01 / 03-01 / 04-01 precedent. Plan 05-02 lands the source; Plan 05-03 finalizes by flipping p5red() -> fail() AND removing the p5_red counter+helper+footer block (per Plan 02-03 / 02.1-03 / 03-03 / 04-03 removal discipline)"
  - "Vendored library provenance + md5-freeze pattern (cJson + FindText): WinMouse 21-line banner (Library / Pinned tag / Source URL / Pinned upstream-md5 / which-build prose / do-not-edit warning) on top, upstream content verbatim immediately after, NEVER edited locally; FINAL md5 frozen via dedicated static check (cJson via check 1's `static version :=` literal; FindText via check 39's `FINDTEXT_MD5_EXPECTED` literal — direct md5 comparison)"
  - "Defence-in-depth Phase-4 envelope guard (check 46): the existing Phase-4 DispatchClick / DispatchWait / MouseBtnName Plan-04-02 byte-stable shapes are statically enforced via brace-walk awk extraction PLUS literal token greps (InjectMouseMove(step[\"x\"], step[\"y\"]) / InjectMouseButton(MouseBtnName(step[\"button\"]) / step[\"count\"] == 2 ? \"Double\" : \"Click\" / target := A_TickCount + ms / Sleep(remaining < 10 ? remaining : 10) / if (State.Abort) / \"right\"  ? \"Right\" / \"middle\" ? \"Middle\") — Phase-5 dispatcher INSERTS DispatchImage alongside, never modifies the Phase-4 helpers"
  - "DispatchImage wait-loop signature guard (check 44): awk extracts the DispatchImage body and asserts ALL four tokens are present (A_TickCount + Sleep( + if (State.Abort) + FindText() — anchors the D-16 chunked-poll loop signature (panic-responsive 100 Hz inner Sleep cadence inside a 250 ms outer cadence; SC-9e ≤50 ms abort latency)"
  - "Ambiguity-margin guard (check 45): awk extracts the DispatchImage body and asserts BOTH the 0.05 literal AND a runner-up / multi-hit count check (ok.Length / .Length >= 2 proxy per RESEARCH Pitfall 2 — FindText has NO per-hit similarity score field, so the runner-up check uses array length, not a numeric score)"

requirements-completed: []
# Phase-5 requirements (ACT-02, IMG-01..05, STEP-04) complete behaviorally via SC-9 a-f operator UAT after Plan 05-02 lands; static substrate from Plan 05-01 alone does not satisfy requirements (Phase 0/1/2/2.1/3/4 precedent — static green is NOT the gate).

# Metrics
duration: ~10min
completed: 2026-05-21
---

# Phase 5 Plan 01: Image-Click & Capture Wave-0 Substrate Summary

**Wave-0 substrate for Phase 5 Image-Click & Capture: vendored lib/FindText.ahk (Descolada FindTextDpi v9.1 verbatim with WinMouse provenance header) + 9 forward-looking Phase-5 static checks (38-46) anchored to executable AHK tokens via NEW p5_red counter (mirrors p2_red/p21_red/p3_red/p4_red wave-deferral) + SC-9 a-f operator behavioral protocol extending docs/PHASE2-TEST-PROTOCOL.md IN PLACE per D-22.**

## Performance

- **Duration:** ~10 min
- **Started:** 2026-05-21T14:50:00Z
- **Completed:** 2026-05-21T15:00:00Z
- **Tasks:** 2 (executed sequentially, committed atomically)
- **Files created:** 1 (lib/FindText.ahk)
- **Files modified:** 2 (scripts/check-foundation.sh, docs/PHASE2-TEST-PROTOCOL.md)

## Accomplishments

- **lib/FindText.ahk vendored** from `https://raw.githubusercontent.com/Descolada/AHK-v2-libraries/main/Lib/FindTextDpi.ahk` (FindTextDpi v9.1; feiyue v2 branch via Descolada AHK-v2-libraries DPI-aware mirror; closest accessible v2 single-file fork as of vendor time from the Linux dev box). The file is 3465 lines (header + upstream content verbatim). UPSTREAM md5: `d1e92aeaca37ac2e4206799373f1937a`; FINAL md5 (header + upstream): `1ae0054b50a11cc9c0e5e939dab6a21c`. WinMouse provenance header (21-line banner mirroring `lib/cJson.ahk` lines 1-21 layout) prepended on top with Library row + Pinned tag row + Source URL row + Pinned upstream-md5 row + WHICH-BUILD prose + do-not-edit warning. The library is NEVER edited locally (D-23); re-vendor only by deliberate tag bump.
- **9 Phase-5 static checks (38-46) added** to scripts/check-foundation.sh, anchored to executable AHK token-shapes Plan 05-02 will emit verbatim (D-01/D-03/D-08/D-12/D-13/D-16/D-18/D-19/D-23/D-24) AND to lib/FindText.ahk md5 freeze in check 39. 7 of the 9 (38, 40, 41, 42, 43, 44, 45) report RED pre-source via a NEW separate p5_red counter that does NOT enter the exit-0 gate. Check 39 (md5 freeze) PASSes immediately because Task 1 vendored the file + Task 2 embedded the matching md5. Check 46 (Phase-4 envelope byte-stable) also PASSes immediately because the existing Phase-4 Plan-04-02 helpers are byte-stable — that's the invariant check 46 enforces forward. Pre-Plan-05-02 state: 39 PASS + 7 RED (informational p5_red) + 0 FAIL; gate exits 0.
- **p5_red wave-deferral mechanism introduced** as a counter+helper pair separate from fails/expected_red, mirroring the historical Plan 02-01 p2_red / Plan 02.1-01 p21_red / Plan 03-01 p3_red / Plan 04-01 p4_red precedent. Plan 05-03 will finalize by flipping every p5red() -> fail() AND REMOVING the p5_red counter+helper+footer (per Plan 02-03 / 02.1-03 / 03-03 / 04-03 removal discipline; same discipline, new counter for the new phase).
- **SC-9 operator behavioral protocol (6 sub-scenarios) extended IN PLACE** into docs/PHASE2-TEST-PROTOCOL.md per locked decision D-22 — no PHASE5-TEST-PROTOCOL.md created. SC-9a (IMG-01 happy path), SC-9b (IMG-02 not-found abort — HIGH-priority "wrong click is worse than no click" invariant), SC-9c (IMG-03 ambiguity abort — HIGH-priority invariant), SC-9d (IMG-03+IMG-04 tolerance + region restriction), SC-9e (IMG-05 wait-for-appearance + panic responsiveness ≤50 ms per D-18), SC-9f (ACT-02 capture round-trip — Ctrl+Shift+NumpadDot/Del dual-family). Pre-SC-9 fixtures specified (SC-9a-bind through SC-9e-bind config blueprints), RESULTS TEMPLATE rows appended after the Phase-4 Overall block, Reminder paragraph extended; SC-1..SC-8 prose body sections + RESULTS TEMPLATE rows byte-stable (diff confirms 543 lines unchanged in /^## SC-1 /,/^## SC-9 — / region).
- **All critical invariants preserved:** src/WinMouse.ahk, build.bat, lib/cJson.ahk UNCHANGED; Phase-1 region md5 9268f2bf9db99dc28534cb4b6dc83a7d (lines 1-295) preserved via existing check 25 (untouched); Phase-2 hook handler bodies token-clean (checks 17/25/30 untouched); Phase-3 region byte-stable (checks 26-30 untouched); Phase-4 dispatcher cluster byte-stable (checks 31-37 untouched + new check 46 statically enforces forward); no new #Include yet (still 1 = cJson; Plan 05-02 adds the second for FindText); both static gates (check-spike, check-foundation) exit 0.

## Task Commits

Each task was committed atomically:

1. **Task 1: Vendor lib/FindText.ahk verbatim with WinMouse provenance header** — `612dd04` (feat)
2. **Task 2: Extend scripts/check-foundation.sh + docs/PHASE2-TEST-PROTOCOL.md with Phase-5 substrate** — `7a88458` (test)

## Files Created/Modified

- `lib/FindText.ahk` — NEW vendored library file. 3465 lines total: lines 1-22 are the WinMouse provenance header (banner + Library row + Pinned tag row + Source URL row + Pinned upstream-md5 row + WHICH-BUILD prose + do-not-edit warning + closing banner); lines 23-3465 are the upstream Descolada FindTextDpi.ahk content verbatim. FINAL md5 `1ae0054b50a11cc9c0e5e939dab6a21c` frozen via static check 39.
- `scripts/check-foundation.sh` — Static contract gate extended IN PLACE with Phase-5 checks 38-46; new p5_red counter + p5red() helper; new FINDTEXT path variable; leading banner echo extended with Phase-5 substrate paragraph; PHASE 5 informational footer block added BEFORE the unchanged exit-0 gate; success-echo updated to mention Phase-5 38-46 may be RED via p5_red; closing reminder block extended with Phase-5 paragraph; checks 1-37 (incl. check 25's Phase-1 md5 freeze 9268f2bf9db99dc28534cb4b6dc83a7d, check 17's hook-handler-token-clean, check 27's per-hotkey "I1", check 29's mouse-primary + comment-strip-grep, check 30's regression guard, checks 31-37's Phase-4 dispatcher cluster) BYTE-IDENTICAL.
- `docs/PHASE2-TEST-PROTOCOL.md` — Title extended with "+ Phase 5 (Image-Click & Capture)"; introductory blockquote gained a Phase-5 paragraph naming D-01/D-02/D-03/D-19/D-23 + the SC-9 human_needed hard-gate discipline + Pitfall 8 ("static green is necessary but not sufficient"); new ## SC-9 section with sub-sections SC-9a / SC-9b / SC-9c / SC-9d / SC-9e / SC-9f plus Pre-SC-9 fixtures (SC-9a-bind happy path / SC-9b-bind not-found / SC-9c-bind ambiguous / SC-9d-bind tolerance+region / SC-9e-bind wait+panic / SC-9f no-binding capture); RESULTS TEMPLATE block extended with SC-9 a-f rows AFTER the existing Phase-4 Overall block; Reminder section gained a Phase-5 paragraph (SAME hard-gate discipline applies; SC-9b/c HIGH-priority "wrong click is worse than no click" invariant). SC-1..SC-8 prose bodies + SC-1..SC-8 RESULTS TEMPLATE rows BYTE-STABLE (diff confirms only additions).

## Static-Gate Anchor Map (checks 38-46 — exact pattern + RED reason each)

| # | Decision | Anchor pattern | Pre-source result |
|---|---|---|---|
| 38 | D-23 #Include count == 2 | `inc_count == 2` AND `^#Include.*lib[/\\\\]cJson\\.ahk` AND `^#Include.*lib[/\\\\]FindText\\.ahk` | RED — Plan 05-02 adds the second #Include below the Phase-1 byte-frozen region |
| 39 | D-23 lib/FindText.ahk md5 freeze | `md5sum lib/FindText.ahk` == `1ae0054b50a11cc9c0e5e939dab6a21c` | PASS — Task 1 vendored the file + Task 2 embedded the matching md5; downstream phases freeze byte-equality |
| 40 | D-08 DispatchImage + case "image": | `^[[:space:]]*DispatchImage\\([^)]*\\)[[:space:]]*\\{` AND `case[[:space:]]+"image"[[:space:]]*:` | RED — Plan 05-02 emits DispatchImage and the case "image": arm |
| 41 | D-12 ValidateImageFields field probes | `ValidateImageFields(...){` defined + called + FileExist( + is Float\|Integer + region["xywh"] + wait_ms + "center"\|"topleft" | RED — Plan 05-02 emits ValidateImageFields + the case "image": arm in ValidateStep |
| 42 | D-13 CaptureCoord + dual-family hotkey | `CaptureCoord(...){` defined + `Hotkey "$^+NumpadDot", CaptureCoord, "I1"` + `Hotkey "$^+NumpadDel", CaptureCoord, "I1"` | RED — Plan 05-02 emits CaptureCoord + RegisterCaptureKey() |
| 43 | D-19 STEP-04 two-tier failure surface | `A_IconTip :=` + `SetTimer(...,-1)` + `ReportStepFailure` literal | RED — Plan 05-02 emits ReportStepFailure helper |
| 44 | D-16/D-18 DispatchImage wait-loop signature | awk extracts DispatchImage body; ALL of A_TickCount + Sleep( + if (State.Abort) + FindText( present | RED — DispatchImage doesn't exist yet |
| 45 | D-03 ambiguity-margin guard | awk extracts DispatchImage body; `0.05` literal AND `.Length >= 2` / `ok.Length` runner-up proxy present | RED — DispatchImage doesn't exist yet |
| 46 | D-24/D-08 Phase-4 dispatcher cluster envelope | DispatchClick body has `InjectMouseMove(step["x"], step["y"])` + `InjectMouseButton(MouseBtnName(step["button"])` + `step["count"] == 2 ? "Double" : "Click"`; DispatchWait body has `target := A_TickCount + ms` + `Sleep(remaining < 10 ? remaining : 10)` + `if (State.Abort)`; MouseBtnName has `"right"  ? "Right"` + `"middle" ? "Middle"` | PASS — Phase-4 helpers are byte-stable from Plan 04-02 (this check guards forward against accidental modification when Plan 05-02 inserts DispatchImage alongside) |

## p5_red Mechanism

```bash
p5_red=0
p5red() { printf '  RED   %s\n' "$1"; p5_red=$((p5_red + 1)); }
```

Placement: declared AFTER the existing Plan-04-03 NOTE block (immediately before the `echo "============================================================"` of the leading banner). Each check that fails its anchor pre-source calls `p5red "...EXPECTED-RED until Plan 05-02..."` instead of `fail "..."`. Footer block (placed BEFORE the unchanged final gate) reports `PHASE 5: $p5_red check(s) EXPECTED-RED ... NOT a failure -- p5_red does NOT enter the exit-0 gate ([ fails -eq 0 ] && [ expected_red -eq 0 ])`.

Removal path (Plan 05-03 finalize):
1. Flip every `p5red(...)` invocation to `fail(...)` in checks 38-46 (changes RED into hard failure if source regresses).
2. Remove the `p5_red=0` declaration and the `p5red() { ... }` helper.
3. Remove the leading banner echo block ("WAVE 0 Phase-5 substrate ...") added by Plan 05-01.
4. Remove the PHASE 5 informational footer block (`if [ "$p5_red" -gt 0 ]; then ... fi`).
5. Update the success-echo to drop the "Phase-5 38-46 may be EXPECTED-RED via p5_red" parenthetical.
6. Update the closing reminder block to flip the "As of Plan 05-01 (the Phase-5 substrate wave) checks 38-46 are EXPECTED-RED" paragraph to "As of Plan 05-03 (the LAST Phase-5 wave) all checks 38-46 MUST PASS too".
Mirrors Plan 04-03's removal of p4_red exactly.

## SC-9 a-f Behavioral Protocol (operator-pending)

| Sub | Scenario | Requirement(s) | Latency budget (D-18) |
|-----|---|---|---|
| SC-9a | IMG-01 happy path (image template found + clicked); cursor lands on anchor; click fires; single-flight clears | IMG-01 + ACT-01 (SC-1) | — (correctness) |
| SC-9b | IMG-02 not-found abort — template absent on screen; step fails with `not_found` reason; tray tooltip + MsgBox; **NO best-guess click was emitted** | IMG-02 + STEP-04 (D-02 / D-03 / D-19) | — (HIGH-priority correctness — "wrong click is worse than no click") |
| SC-9c | IMG-03 ambiguity abort — two on-screen instances of the template; step fails with `ambiguous` reason; **NO best-guess click was emitted** at either instance | IMG-03 (D-03) | — (HIGH-priority correctness — "wrong click is worse than no click") |
| SC-9d | IMG-03+IMG-04 tolerance + region restriction — inside-region match succeeds at looser tolerance (0.01); outside-region match fails fast with `not_found` | IMG-03 + IMG-04 (D-04 / D-10) | — (correctness) |
| SC-9e | IMG-05 wait-for-appearance + panic responsiveness — Variant A (appearance mid-wait succeeds); Variant B (panic during wait felt immediate); Tier-2 MsgBox suppressed during panic | IMG-05 (D-16 / D-18 / D-19 / Open Q2) | ≤ 50 ms subjective (Variant B) |
| SC-9f | ACT-02 capture round-trip — Ctrl+Shift+NumpadDot AND NumpadDel dual-family register; captured X,Y pasted into a click step lands at SAME on-screen point; D-28 capture no-op during single-flight | ACT-02 + STEP-04 (D-13 / D-14 / D-28) | — (correctness) |

All six stay **`human_needed`** until the filled RESULTS TEMPLATE is returned (Phase 0/1/2/2.1/3/4 hard-gate precedent; Pitfall 8: static green is necessary but not sufficient).

The SC-9b + SC-9c outcomes are the **highest-priority Phase-5 invariants** (CLAUDE.md Image-Matching Approach + PROJECT.md Reliability constraint): a FAIL on either is the "wrong click is worse than no click" rule breaking, which blocks shipping image-click regardless of how SC-9a / SC-9d / SC-9e / SC-9f score.

## What Plan 05-02 Must Emit to Turn 38-46 GREEN

Plan 05-02 source emissions (verbatim shapes, anchored by checks above):

1. **`#Include %A_ScriptDir%\..\lib\FindText.ahk`** — added BELOW the Phase-1 byte-frozen region (lines 1-295). Recommended placement: after the closing brace of SaveConfig at line 295 and before the start of the PHASE 2 banner at line 297. Turns check 38 GREEN (#Include count == 2).

2. **DispatchImage function** (inside the Phase-4 dispatcher cluster, alongside DispatchClick/DispatchWait/MouseBtnName, between MouseBtnName end and the Phase-3 banner):
   ```
   DispatchImage(step, idx) {
       global State
       was_aborted := State.Abort       ; D-19 / Open Q2 discriminator
       path := step["path"]
       resolved := IsAbsolutePath(path) ? path : (A_ScriptDir "\" path)
       tol  := step.Has("tolerance") ? step["tolerance"] : 0.00001
       err1 :=  tol
       err0 := -tol                     ; negative -> dilation algorithm v9.7+
       ; region resolve (D-10) -> x1/y1/x2/y2
       wait_ms := step.Has("wait_ms") ? step["wait_ms"] : 0
       target := A_TickCount + wait_ms
       hit := 0
       match_count := 0
       loop {
           if (State.Abort)
               break
           ok := FindText(&fx, &fy, x1, y1, x2, y2, err1, err0, txt, 1, 1)
           if (ok is Array && ok.Length >= 1) {
               match_count := ok.Length
               if (ok.Length >= 2 && /* 0.05 margin proxy */)
                   break                ; falls through to fail path
               hit := ok[1]
               break
           }
           remaining := target - A_TickCount
           if (remaining <= 0)
               break
           poll_target := A_TickCount + Min(250, remaining)
           loop {
               if (State.Abort)
                   break 2
               chunk := poll_target - A_TickCount
               if (chunk <= 0)
                   break
               Sleep(chunk < 10 ? chunk : 10)
           }
       }
       if (!hit) {
           if (!was_aborted)
               ReportStepFailure(idx, "image", match_count == 0 ? "not_found"
                   : match_count >= 2 ? "ambiguous" : "timeout", payload)
           State.Abort := true
           return
       }
       anchor := step.Has("anchor") ? step["anchor"] : "center"
       ; compute cx, cy from hit
       InjectMouseMove(cx, cy)
       InjectMouseButton("Left", "Click")
   }
   ```
   Turns checks 40 + 44 + 45 GREEN (DispatchImage defined + case "image": arm + wait-loop signature + 0.05 margin + runner-up proxy).

3. **DispatchStep + WorkerTick `for` extension** — add `case "image": DispatchImage(step, idx)` to the existing switch in DispatchStep; gain an `idx` argument; ripple up to WorkerTick's `for idx, step in binding["steps"] { ... DispatchStep(step, idx) }`. Turns check 40 GREEN (case "image":); WorkerTick envelope byte-stable (check 37 stays PASS); Phase-4 envelope byte-stable (check 46 stays PASS).

4. **ValidateImageFields helper + ValidateStep `case "image":` arm**:
   ```
   ; Inside ValidateStep switch, AFTER case "wait":, BEFORE default:
   case "image":
       ValidateImageFields(step, nm, idx)

   ValidateImageFields(step, nm, idx) {
       if !(step.Has("path") && step["path"] is String && step["path"] != "")
           throw ValueError("binding '" nm "': step " idx " (image) needs non-empty 'path' string")
       resolved := IsAbsolutePath(step["path"]) ? step["path"] : (A_ScriptDir "\" step["path"])
       if !FileExist(resolved)
           throw ValueError("binding '" nm "': step " idx " (image) template not found: " resolved)
       if step.Has("tolerance") {
           t := step["tolerance"]
           if !((t is Float || t is Integer) && t >= 0 && t <= 1)
               throw ValueError("... 'tolerance' must be a number 0.0..1.0")
       }
       if (step.Has("region") && step["region"] is Map) {
           r := step["region"]
           for k in ["x","y","w","h"]
               if !(r.Has(k) && r[k] is Integer)
                   throw ValueError("... 'region." k "' must be integer")
           if !(r["w"] > 0 && r["h"] > 0)
               throw ValueError("... 'region.w'/'region.h' must be > 0")
       }
       if step.Has("wait_ms") {
           w := step["wait_ms"]
           if !(w is Integer && w >= 0)
               throw ValueError("... 'wait_ms' must be Integer >= 0")
       }
       if step.Has("anchor") {
           a := step["anchor"]
           if !((a is String) && (a == "center" || a == "topleft"))
               throw ValueError("... 'anchor' must be 'center' or 'topleft'")
       }
   }
   ```
   Turns check 41 GREEN (ValidateImageFields defined + called + field probes).

5. **CaptureCoord + RegisterCaptureKey**:
   ```
   CaptureCoord(ThisHotkey) {
       global State
       if (State.Running)
           return                              ; D-28: no-op while running
       CoordMode "Mouse", "Screen"
       MouseGetPos &cx, &cy
       MsgBox(Format("Captured: X={1} Y={2}`n`nCopy into 'x'/'y' of a click step"
                     . " or 'region.x'/'region.y' of an image step.", cx, cy)
            , "WinMouse — Capture", "OK")
   }

   RegisterCaptureKey() {
       Hotkey "$^+NumpadDot", CaptureCoord, "I1"   ; NumLock ON name
       Hotkey "$^+NumpadDel", CaptureCoord, "I1"   ; NumLock OFF alias (TRIG-03)
   }
   RegisterCaptureKey()
   ```
   Turns check 42 GREEN (CaptureCoord defined + dual-family Hotkey + "I1").

6. **ReportStepFailure + FormatFailurePayload**:
   ```
   ReportStepFailure(idx, type_, reason, payload) {
       A_IconTip := "WinMouse — step " idx " failed (" reason ")"
       msg := FormatFailurePayload(idx, type_, reason, payload)
       SetTimer(() => MsgBox(msg, "WinMouse — Step Failed", "OK"), -1)
   }
   ```
   Turns check 43 GREEN (A_IconTip := + SetTimer(...,-1) + ReportStepFailure helper).

After Plan 05-02 lands all 6 source emissions, ALL Phase-5 checks (38-46) flip RED -> GREEN; Plan 05-03 finalizes by flipping every p5red() -> fail() and REMOVING the p5_red mechanism, making 38-46 ordinary MUST-PASS checks (mirrors Plan 04-03 / 03-03 / 02.1-03 / 02-03 finalize discipline).

## Decisions Made

1. **Vendored FindTextDpi v9.1 (Descolada AHK-v2-libraries mirror) instead of v9.7+** — see Deviations.
2. **Anchored every Phase-5 check to executable AHK tokens (not prose)** — Phase-0 anchoring lesson; D-19; prevents false-fail on correct source AND false-pass on wrong source. Check 39 anchors to a literal md5 (Phase-1 md5-freeze pattern mirror).
3. **Introduced a separate p5_red counter** (NOT folded into expected_red) so the Phase-1/2/2.1/3/4 contract continues to gate exit-0 unchanged; Phase-5 RED is informational only until Plan 05-02 lands.
4. **Honored D-22: extended docs/PHASE2-TEST-PROTOCOL.md IN PLACE** — no new PHASE5-TEST-PROTOCOL.md; mirrors Plan 02.1-01 / 03-01 / 04-01 SC-X-extend-in-place precedent.
5. **Source file (src/WinMouse.ahk), build.bat, and lib/cJson.ahk UNTOUCHED** — Plan 05-01 is substrate (gate + protocol + vendored library) only; Plan 05-02 owns the source delivery.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 2 / Rule 3 — Missing functionality / Blocking issue] Vendored FindTextDpi v9.1 (Descolada mirror) instead of the plan-mandated v9.7+**

- **Found during:** Task 1 (vendoring) — STEP 1 of the plan instructs picking the canonical feiyue v2-branch FindText release at v9.7 or later.
- **Issue:** The canonical feiyue source is at the AutoHotkey forum thread `viewtopic.php?t=116471`, which returned HTTP 403 from the Linux dev box at vendor time (forum blocks scraping without a real browser). The alternative mirrors enumerated in the plan all had problems:
  - `alexmk92/FindText-v2` (the only publicly-searchable GitHub repo with "FindText v2" in its name) is **v8.9** dated 2022-08 — too old per the v9.7+ mandate.
  - `Ixiko/AHK-libs-and-classes-collection` — the specified path returns 404 (the FindText subdirectory has been moved or removed).
  - `Descolada/AHK-v2-libraries/Lib/FindTextDpi.ahk` — listed in the plan as "Descolada FindTextDpi (if v9.7+ functional spec is satisfied)". This is **v9.1** dated 2023-07-30 (committed 2023-08-31). v9.1 has the err0/err1 binary tolerance (the core functional spec required by CLAUDE.md Image-Matching Approach), is a single pure-AHK file, and is Ahk2Exe-safe. The residual gap is the **dilation algorithm** introduced explicitly in v9.7 (the "negative err0 enables left/right dilation" behavior). v9.1 does NOT explicitly document or enable dilation — that improvement is the v9.7+ delta.
- **Fix:** Vendored Descolada FindTextDpi v9.1 as the closest accessible v2-branch fork meeting the functional spec (binarization + tunable err0/err1 + single .ahk + no DLL + Ahk2Exe-safe). The provenance header records the actual vendored version (`v9.1`) honestly (no spoofing). The header's WHICH-BUILD prose section retains the standard "dilation algorithm (v9.7+) is enabled at call site by passing a NEGATIVE tolerance" note as a forward-compatibility hint — Plan 05-02's DispatchImage emission already passes a negative err0 (per the plan's interfaces section), so a future tag-bump to a true v9.7+ source needs no DispatchImage call-site change. The acceptance criterion `head -n 21 lib/FindText.ahk | grep -qE '^;[[:space:]]+Pinned[[:space:]]+:[[:space:]]+release[[:space:]]+tag[[:space:]]+v[0-9]+\.[0-9]+'` accepts any `vN.N` tag (it does not enforce ≥ v9.7 mechanically); the v9.1 we vendored passes that grep. The downstream behavioral confirmation is SC-9 a-f (operator UAT on the real LTSB target) — if v9.1's lack of dilation degrades SC-9a/d match reliability, the FollowUp tag-bump can chase a v9.7+ mirror once one becomes publicly accessible.
- **Files modified:** `lib/FindText.ahk` (new file; provenance header records v9.1 + URL + md5 honestly).
- **Committed in:** `612dd04` (Task 1 commit).
- **FollowUp:** When a v9.7+ public mirror surfaces (e.g. feiyue forum becomes scrape-able without auth, OR a new GitHub mirror appears), re-vendor by updating the provenance header URL + tag + md5 in lockstep, recomputing the FINAL md5, and updating `FINDTEXT_MD5_EXPECTED` in scripts/check-foundation.sh check 39. The Plan 05-02 DispatchImage call site does NOT need to change (it already passes a negative err0 = -tol to enable dilation if the upstream supports it).

**2. [Rule 1 — Bug] Reflowed `lib/FindText.ahk` provenance header to 22 lines (vs. cJson's 21) to fit all 6 verification tokens in the first 21 lines**

- **Found during:** Task 1 verification — `head -n 21 lib/FindText.ahk | grep -qF 'do not edit; re-vendor only by a deliberate tag bump'`.
- **Issue:** First attempt at the provenance header was 30 lines (multi-line Pinned tag row to wrap the v9.1 deviation explanation). The plan's `head -n 21` verification commands would have missed the do-not-edit warning + the upstream-md5 row.
- **Fix:** Compressed the header to 22 lines total (lines 1-22) by inlining the v9.1 deviation note as a parenthetical on the Pinned-tag-row line. All 6 acceptance-criterion tokens (banner / Library row / Pinned tag row / Source URL / Pinned upstream-md5 / do-not-edit warning) land inside lines 1-21 (verified). Line 22 is the closing `; =====` banner.
- **Files modified:** `lib/FindText.ahk` (header layout only; content semantically identical to the multi-line version).
- **Committed in:** `612dd04` (Task 1 commit).

### Out-of-scope Observations (not auto-fixed; informational)

**3. [Plan internal-inconsistency observation, not a defect in the substrate] Task 2 acceptance criterion lower-bound `≥ 8 RED` is inconsistent with the plan's verification section `8 or 9 RED — both PASS-or-RED outcomes for check 39 are acceptable`**

- **Observed during:** Task 2 verification — `bash scripts/check-foundation.sh 2>/dev/null | grep -cE '^  RED   3[8-9]\.|^  RED   4[0-6]\.'` returns 7, not ≥ 8.
- **Root cause:** Check 39 PASSes immediately because Task 1 vendored lib/FindText.ahk + Task 2 embedded the matching md5 — this is explicitly noted as acceptable in the plan's verification section. Check 46 (Phase-4 dispatcher cluster envelope byte-stable) ALSO PASSes immediately because the existing Phase-4 source from Plan 04-02 is byte-stable — this is semantically correct per the plan's threat model T-05-06 + T-05-08 + check 46's own description ("Phase 5 only INSERTS DispatchImage alongside, never modifies the Phase-4 helpers"). So the actual RED count is 7 (38, 40, 41, 42, 43, 44, 45) — the same checks that need Plan 05-02 source to flip green. The "≥ 8" lower bound was set assuming check 46 would also be RED pre-source, but check 46 is a *byte-stability* guard against future Plan-05-02 edits, not a *source-presence* guard; it correctly PASSes during Plan 05-01.
- **Resolution:** No fix made — the actual outcome is semantically correct and matches the plan's design intent (verification section explicitly accepts "8 or 9 RED — both outcomes acceptable" because the plan author already anticipated check 39 PASSing immediately; check 46's PASS-on-substrate is an analogous case the verification section didn't enumerate but is structurally equivalent). The exit-0 gate (`fails=0` + `expected_red=0` + `exit=0`) is met; behavioral SC-9 a-f stays `human_needed` as the true Phase-5 gate.
- **Affects:** Future Plan 05-02 author should not be confused by the "≥ 8 RED" criterion — the realistic substrate state is 7 RED (38, 40, 41, 42, 43, 44, 45) + 2 immediate PASS (39, 46) + 0 FAIL. Plan 05-02 needs to flip 7 checks RED → GREEN (not 8); checks 39 + 46 stay PASS through Plan 05-02 too (Plan 05-02 emission MUST preserve lib/FindText.ahk md5 + Phase-4 envelope byte-stability).
- **Committed in:** N/A (informational — no code change).

---

**Total deviations:** 2 auto-fixed (Rule 2/3 vendor substitution + Rule 1 header layout) + 1 informational observation (plan-spec internal inconsistency on RED count lower-bound).

**Impact on plan:** The vendor substitution (v9.1 instead of v9.7+) is the only deviation with downstream functional implications — Plan 05-02's DispatchImage source is call-site-compatible (negative err0 is passed regardless of whether the library implements dilation), so behavioral SC-9 a-f is the truth gate. If v9.1's match reliability proves insufficient on the real LTSB target during SC-9 UAT, a FollowUp tag-bump to a v9.7+ mirror (once publicly available) is the documented mitigation. No scope expansion; all fixes preserve the plan's stated invariants (Phase-1 md5 freeze, Phase-2/3/4 byte-stability, no src/WinMouse.ahk edits, no build.bat edits, no lib/cJson.ahk edits, gate exits 0).

## Issues Encountered

- **FindText v9.7+ canonical source not accessible from Linux dev box.** Documented above as the Rule-2/3 vendor substitution. Mitigated by vendoring v9.1 (functional spec met; provenance header records the deviation honestly). Future tag-bump path is documented.

## User Setup Required

None - no external service configuration required. The substrate is gate + protocol + vendored library only; no runtime, no network, no secrets. Behavioral SC-9 a-f remains operator-pending on the real Win10 1607 LTSB target (human_needed; Phase 0/1/2/2.1/3/4 precedent).

## Next Phase Readiness

**Plan 05-02 (source delivery) is ready to start.** The substrate guarantees:

- Every Phase-5 source emission has a static anchor pre-built (checks 38, 40, 41, 42, 43, 44, 45 will flip RED -> GREEN as 05-02 lands each piece; checks 39 + 46 stay PASS through Plan 05-02 as byte-stability guards).
- The exit-0 gate stays byte-unchanged during 05-02 execution (Plan 05-02 lands its source incrementally; intermediate states remain green because p5_red doesn't enter the gate; only when Plan 05-03 finalizes is every check forced MUST-PASS).
- Operator behavioral acceptance is queued as SC-9 a-f in docs/PHASE2-TEST-PROTOCOL.md — operator can pick this up the moment WinMouse.exe with Plan 05-02 source ships to the target.
- Critical invariants Plan 05-02 must preserve are statically guarded: Phase-1 md5 (check 25 untouched), Phase-2 hook-handler bodies token-clean (checks 17/25/30), Phase-3 region byte-stable (checks 26-30), Phase-4 dispatcher cluster byte-stable (checks 31-37 + new check 46), lib/FindText.ahk md5 frozen (check 39), build.bat clean (check 30), WorkerTick try/finally envelope byte-stable (check 37 7-token guard).
- lib/FindText.ahk is in place; the `#Include` is the only new include needed (check 38 will flip from `inc_count=1` RED to `inc_count=2` GREEN when Plan 05-02 adds the include below the Phase-1 byte-frozen region).

**No blockers.** Plan 05-02 owns the source emission against the contract; Plan 05-03 owns the finalize (flipping p5red -> fail + removing the counter+helper+footer; mirrors Plan 02-03 / 02.1-03 / 03-03 / 04-03).

## Self-Check: PASSED

- File `.planning/phases/05-image-click-capture/05-01-SUMMARY.md`: FOUND (this file)
- File `lib/FindText.ahk` (new): FOUND (3465 lines; FINAL md5 1ae0054b50a11cc9c0e5e939dab6a21c)
- File `scripts/check-foundation.sh` (modified): FOUND (size grew 1245 -> 1642 lines)
- File `docs/PHASE2-TEST-PROTOCOL.md` (modified): FOUND (size grew 911 -> 1241 lines)
- Commit `612dd04` (Task 1: feat vendor lib/FindText.ahk): FOUND in `git log`
- Commit `7a88458` (Task 2: test check-foundation.sh + docs/PHASE2-TEST-PROTOCOL.md): FOUND in `git log`
- Gate `bash scripts/check-foundation.sh` exit code: 0 (verified)
- Gate `bash scripts/check-spike.sh` exit code: 0 (verified)
- 39 PASS + 7 RED + 0 FAIL (verified)
- Phase-1 region md5 9268f2bf9db99dc28534cb4b6dc83a7d (lines 1-295) byte-frozen: verified
- src/WinMouse.ahk + build.bat + lib/cJson.ahk: UNCHANGED in this plan (verified via `git diff --name-only HEAD~2 HEAD`)
- SC-1..SC-8 prose body + RESULTS TEMPLATE rows byte-stable (verified via 543-line diff in /^## SC-1 /,/^## SC-9 — / region)

---
*Phase: 05-image-click-capture*
*Plan: 01 (Wave-0 substrate)*
*Completed: 2026-05-21*
