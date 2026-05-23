---
gsd_state_version: 1.0
milestone: v9.7
milestone_name: milestone
status: verifying
stopped_at: Completed 06-03-PLAN.md — v1 static contract DELIVERED
last_updated: "2026-05-23T12:34:17.471Z"
last_activity: 2026-05-23
progress:
  total_phases: 8
  completed_phases: 8
  total_plans: 23
  completed_plans: 23
  percent: 100
---

# Project State

## Project Reference

See: .planning/PROJECT.md (updated 2026-05-18)

**Core value:** Trigger a reliable, pre-built input sequence with a single numpad hotkey while another application is focused — with nothing to install and no admin rights.
**Current focus:** Phase 06 — ui

## Current Position

Phase: 06
Plan: Not started
Status: Phase complete — ready for verification
Last activity: 2026-05-23

Progress: [█████░░░░░] 50% (4 of 8 phases delivered: 00, 01, 02, 02.1 — all with operator UAT pending)

## Performance Metrics

**Velocity:**

- Total plans completed: 23
- Average duration: — min
- Total execution time: 0 hours

**By Phase:**

| Phase | Plans | Total | Avg/Plan |
|-------|-------|-------|----------|
| 00 | 2 | - | - |
| 01 | 3 | - | - |
| 02 | 3 | - | - |
| 2.1 | 3 | - | - |
| 03 | 3 | - | - |
| 04 | 3 | - | - |
| 05 | 3 | - | - |
| 06 | 3 | - | - |

**Recent Trend:**

- Last 5 plans: —
- Trend: —

*Updated after each plan completion*
| Phase 00-feasibility-spike P01 | 4 | 3 tasks | 4 files |
| Phase 00-feasibility-spike P02 | 3 | 3 tasks | 3 files |
| Phase 01-foundation P01 | — | 3 tasks | 3 files (lib/cJson.ahk, check-foundation.sh, PHASE1-TEST-PROTOCOL.md) |
| Phase 01-foundation P02 | — | 2 tasks | 2 files (src/WinMouse.ahk, build.bat) |
| Phase 01-foundation P03 | — | 2 tasks | 2 files (src/WinMouse.ahk, check-foundation.sh) |
| Phase 02-hook-engine P01 | — | 2 tasks | 2 files (check-foundation.sh ch12-20, PHASE2-TEST-PROTOCOL.md) |
| Phase 02-hook-engine P02 | — | 2 tasks | 1 file (src/WinMouse.ahk: hook+triggers+panic) |
| Phase 02-hook-engine P03 | — | 2 tasks | 2 files (src/WinMouse.ahk: worker+watchdog, check-foundation.sh finalize) |
| Phase 02.1-general-key-triggers P01 | — | 2 tasks | 2 files (check-foundation.sh ch21-25, PHASE2-TEST-PROTOCOL.md SC-6) |
| Phase 02.1-general-key-triggers P02 | — | 2 tasks | 1 file (src/WinMouse.ahk: HkPrefix+ClassifyAndValidate) |
| Phase 02.1-general-key-triggers P03 | — | 2 tasks | 1 file (check-foundation.sh finalize 21-25) |
| Phase 03 P01 | 7 | 2 tasks | 2 files |
| Phase 03-input-injection P02 | 15 | 2 tasks | 1 files |
| Phase 03-input-injection P03 | 25 | 2 tasks | 1 files |
| Phase 04-sequence-engine P04-01 | 13min | 2 tasks | 2 files |
| Phase 04 P02 | 5 | 2 tasks | 1 files |
| Phase 04 P03 | 8min | 2 tasks | 1 files |
| Phase 05-image-click-capture P05-01 | 10min | 2 tasks | 3 files |
| Phase 05-image-click-capture P05-02 | 25min | 2 tasks tasks | 2 files files |
| Phase 05-image-click-capture P05-03 | 15 | 2 tasks | 1 files |
| Phase 06 P01 | 10min | 3 tasks | 7 files |
| Phase 06-ui P06-02 | 14min | 2 tasks | 1 files |
| Phase 06 P03 | 22min | 2 tasks tasks | 1 file files |

## Accumulated Context

### Decisions

Decisions are logged in PROJECT.md Key Decisions table.
Recent decisions affecting current work:

- [Roadmap]: Stack is AutoHotkey v2 (2.0.26) compiled via Ahk2Exe; pure-Go zero-CGO is the pre-planned fallback if AHK is AV/policy-blocked — Go/No-Go decided in Phase 0
- [Roadmap]: Phase 0 is a hard gate — no feature work until the unsigned portable exe is proven to launch on the real locked-down Win10 1607 LTSB target
- [Roadmap]: Build order is dependency-driven (hook before UI, injector before steps, image-click isolated, UI last) per ARCHITECTURE.md
- [Phase 00-feasibility-spike]: Spike DPI awareness set by runtime DllCall at top of script, never a static Ahk2Exe manifest directive (a manifest would defeat the runtime probe-and-fallback)
- [Phase 00-feasibility-spike]: Coordinate round-trip proven only under SetProcessDPIAware (guaranteed on build 14393); the 1703-only and shcore DPI APIs are probe-only and reported
- [Phase 00-feasibility-spike]: check-spike.sh anchors the DPI fallback-order assertion to executable HasExport() probe lines, not free prose, to avoid false-fail on correct source
- [Phase 00-feasibility-spike]: Phase 0 verification stays human_needed until the filled operator results template returns; an assumed/fabricated on-target pass is explicitly rejected
- [Phase 00-feasibility-spike]: UIPI documented as a permanent product constraint (PROJECT.md Constraints + Out of Scope) with the verbatim fixed user-facing message in docs/PHASE0-FINDINGS.md; runtime detection deferred to a later phase
- [Phase 01-foundation]: cJson vendored as the 2.1.0 release/Dist single file (MCode pre-baked; NOT the Src/+MCL tree); RESEARCH NOTE 1 resolved — `JSON.Dump(cfg, true)` boolean pretty, "2-space" relaxed to cJson native indent (operator confirms exact whitespace via A1)
- [Phase 01-foundation]: Atomic config write = temp-in-A_ScriptDir + `MoveFileExW(...,0x1)` (MOVEFILE_REPLACE_EXISTING); AHK `FileMove` banned on the save path (RESEARCH NOTE 2). Config path is A_ScriptDir-anchored (never cwd). Lazy-write: no file created merely by launching
- [Phase 01-foundation]: Phase 0 DPI probe-and-fallback block lifted verbatim as the first executable code of src/WinMouse.ahk; corrupt config preserved as winmouse.config.corrupt-<A_NowUTC>.json + modal MsgBox + empty-defaults start
- [Roadmap]: IMG-05 added 2026-05-19 (user scope decision) — image-click gains an optional bounded wait-for-appearance (poll up to N ms, click on first confident match, else fail-fast); mapped to Phase 5
- [Phase 02-hook-engine]: AHK-native keyboard hook ($-forced Hotkey + InstallKeybdHook); sub-ms hook/up/panic handlers (Critical -1 + atomic flag only); both NumLock name families; State.Pressed up-edge guard for run-once; single-flight gate; $Pause+$CtrlBreak synchronous abort (Ctrl+NumLock edge accepted); unconditional periodic InstallKeybdHook(true,true) watchdog re-arm; WorkerTick is a Phase-2 stub (real steps Phase 4, modifier-release Phase 3)
- [Roadmap]: TRIG-05 added 2026-05-19 (user scope decision) — triggers may also be modifier+regular-key (Ctrl+Alt+F class), not only numpad. Universal anti-clobber: every trigger needs ≥1 modifier (numpad ≥1, general ≥2 of Ctrl/Alt/Shift), no Win key, matched swallowed. Delivered by INSERTED Phase 2.1 (General-Key Triggers), executed before Phase 3
- [Phase 02.1-general-key-triggers]: Registration-time-only generalization of Phase 2 — combination-aware HkPrefix + ClassifyAndValidate (de-duplicated modifier count; classifier anchored A–Z/F1–F24/top-row 0–9 case-insensitive Fn, no NumpadN collision); zero-mod/Win/single-mod-general rejected via the existing per-binding catch→bad.=→aggregated MsgBox, never Hotkey()-registered; numpad arm keeps NumpadOffAlias dual-family + relaxed ≥1; forward-compatible config superset (legacy {mod,key} numpad bindings still valid); hook handlers/WorkerTick/Watchdog untouched; static gate now 25 checks; Phase-1 md5 9268f2bf... gate-anchored
- [Phase 03]: Phase-3 RED is INFORMATIONAL via separate p3_red counter; exit-0 gate ([ fails -eq 0 ] && [ expected_red -eq 0 ]) is byte-unchanged. Mirrors Plan 02-01 p2_red / Plan 02.1-01 p21_red precedent.
- [Phase 03]: SC-7 a-e extends docs/PHASE2-TEST-PROTOCOL.md IN PLACE; no PHASE3-TEST-PROTOCOL.md created (locked decision). SC-1..SC-6 prose byte-stable (diff confirms).
- [Phase 03]: Check 29 reuses check 17/25 sanitize+grep awk verbatim to distinguish commented vs ACTIVE DllCall("SendInput",...); commented mouse fallback OK, active raw keyboard injection FORBIDDEN (RESEARCH NOTE E).
- [Phase 03-input-injection]: AHK-native sentinel via per-hotkey "I1" InputLevel option on all 6 Hotkey() sites (4 trigger numpad-dual + 2 panic) + injector default SendLevel 0; NO raw DllCall-based manual sentinel. Locked Pattern 2 / RESEARCH NOTE A.
- [Phase 03-input-injection]: ReleaseHeldModifiers_Stub() NAME preserved (RESEARCH NOTE D); body replaced in place to delegate to ReleaseHeldModifiers() in the Phase-3 region. Worker finally call site at line 750 byte-stable.
- [Phase 03-input-injection]: Inject* chokepoint primitives (RESEARCH NOTE C stable API surface): InjectKey/InjectChord/InjectText/InjectMouseMove/InjectMouseButton. InjectChord uses counter inc-BEFORE-Send + dec-IN-finally (Pattern 3 / Pitfall 3); InjectMouseMove uses AHK MouseMove PRIMARY + fully-written commented MOUSEINPUT VIRTUALDESK|ABSOLUTE|MOVE fallback ready for SC-7d activation (RESEARCH NOTE B).
- [Phase 03-input-injection]: ReleaseHeldModifiers uses per-symbol counter-gated SendInput "{Name up}" loop (SC-3 / Pitfall 4); never blanket multi-up Send. ModNames["#"] = "LWin" (canonical left-Windows release target consistent with AHK Send semantics).
- [Phase 03-input-injection]: Phase-3 banner reworded from 'NO raw dwExtraInfo DllCall' to 'NO raw manual-sentinel DllCall' (auto-fix Rule 1): check 27's prohibition regex matched the banner's own prohibition documentation. Plan 03-03 may optionally upgrade check 27 to sanitize-then-grep for consistency with check 29.
- [Phase 03-input-injection]: Phase-3 wave-deferral FINALIZED in scripts/check-foundation.sh: every p3red() invocation flipped to fail(); p3_red counter + helper + informational PHASE 3 footer block REMOVED (not just deactivated); banner/reminder/success-echo rewritten to 'MUST-PASS as of Plan 03-03 — Phase-3 source delivered'; mirrors Plan 02-03 / 02.1-03 finalize discipline. All 30 static checks PASS; no EXPECTED-RED remaining for ANY phase.
- [Phase 03-input-injection]: Rule-1 auto-fix to check 29 (sanitize-then-grep false negative): the Plan 03-01 sanitize blanked the 'SendInput' token before grep, so an active raw DllCall('SendInput',...) silently PASSED. Fix replaces dual sanitize with comment-strip-only (preserve string contents, strip only ; line comments) so the grep can actually match. Discovered during F5 negative-fixture verification — exactly the bug the negative-fixture exercise (Task 2) exists to refute (T-03-03-02).
- [Phase 03-input-injection]: Five off-tree negative-test fixtures (in /tmp, never committed) confirmed each Phase-3 check load-bearing in its bad direction: F1 (drop SendMode) -> check 26 FAIL; F2 (drop one I1 on line 627) -> check 27 FAIL; F3 (revert empty stub body) -> check 30 FAIL; F4 (blanket modifier-up Send) -> check 28 FAIL; F5 (uncomment raw DllCall) -> check 29 FAIL (post Rule-1 fix). Canonical src/WinMouse.ahk and scripts/check-foundation.sh byte-stable through the entire fixture lifecycle.
- [Phase 04-sequence-engine]: Phase-4 wave-0 substrate: 7 forward-looking static checks 31-37 anchored to executable AHK tokens (D-01/05/08/11/12/13/16); NEW p4_red counter separate from fails/expected_red (does NOT enter exit-0 gate); SC-8 a-d extends docs/PHASE2-TEST-PROTOCOL.md IN PLACE per D-20 (no PHASE4-TEST-PROTOCOL.md created); checks 32 + 37 Rule-1-tightened to require Phase-4 dispatcher argument shape (step[...]) and DispatchStep( call inside WorkerTick body so all 7 are naturally RED pre-Plan-04-02 — preserves the plan's stated 7-RED verification gate
- [Phase 04]: [Phase 04-sequence-engine]: Plan 04-02 lands Phase-4 source in src/WinMouse.ahk -- DispatchStep + DispatchClick + DispatchWait + MouseBtnName cluster between SetTimer Watchdog and Phase-3 banner; ValidateStep + ValidateClickFields adjacent to ClassifyAndValidate; step-shape validation loop inside RegisterTriggers per-binding try (D-16, ValueError folds into existing aggregated MsgBox); WorkerTick stub body replaced with for-step dispatcher (TriggerIndex lookup + D-17 defensive guard + D-12 pre-step abort gate + DispatchStep call). 37/37 PASS; Phase-1 md5 + Phase-3 region byte-stable.
- [Phase 04]: [Phase 04-sequence-engine]: Rule-1 deviation -- brace single-line 'if (State.Abort) { break }' form used for the D-12 pre-step abort gate; the plan template's multi-line shape would fail check 35's awk anchor (walks back ONE non-blank-non-comment line from DispatchStep() requiring State.Abort match). Plan 04-02 explicitly lists the brace form as acceptable; semantically identical, AHK v2 idiomatic.
- [Phase 04-sequence-engine]: Plan 04-03 finalize: every p4red() in scripts/check-foundation.sh flipped to fail(); p4_red counter + p4red() helper + WAVE 0 Phase-4 substrate banner + informational PHASE 4 footer if-block all REMOVED entirely (not just renamed); mirrors Plan 02-03 / 02.1-03 / 03-03 finalize discipline; checks 31-37 are now ordinary MANDATORY checks counted in fails -- any missing/violating token forces exit 1. No remaining wave-deferral for ANY phase.
- [Phase 04-sequence-engine]: Plan 04-03 Task 2: 5 off-tree negative-test fixtures (F1-F5, in /tmp NEVER committed) proved each new Phase-4 MUST-PASS check is load-bearing in its bad direction (F1 drop ValidateStep call -> check 36 FAIL; F2 swap InjectText for Send -> check 33 FAIL; F3 remove pre-step abort gate -> check 35 FAIL; F4 replace DispatchWait body with bare Sleep step[ms] -> check 34 FAIL; F5 remove State.Running:=false from WorkerTick finally -> check 37 FAIL). Canonical src/WinMouse.ahk + scripts/check-foundation.sh byte-stable across the full lifecycle (md5 PRE = md5 POST for both); Phase-1 md5 9268f2bf... frozen.
- [Phase 05-image-click-capture]: Vendored FindTextDpi v9.1 (Descolada AHK-v2-libraries mirror) instead of canonical feiyue v9.7+: forum t=116471 was 403 from Linux dev box; alexmk92 mirror is v8.9 too old; Ixiko mirror 404. v9.1 meets functional spec (binarization + err0/err1 + single .ahk + Ahk2Exe-safe). FINAL md5 1ae0054b50a11cc9c0e5e939dab6a21c frozen via check 39. Residual: v9.7+ dilation algorithm not explicit; SC-9 a-f UAT confirms reliability; future tag-bump can replace once v9.7+ public mirror surfaces.
- [Phase 05-image-click-capture]: Phase-5 wave-deferral substrate (Plan 05-01): 9 forward-looking static checks 38-46 anchored to executable AHK tokens via NEW p5_red counter (mirrors p2_red / p21_red / p3_red / p4_red); p5_red SEPARATE from fails/expected_red — exit-0 gate byte-unchanged. Pre-Plan-05-02 state: 39 PASS + 7 RED + 0 FAIL. Checks 39 (md5 freeze) + 46 (Phase-4 envelope byte-stable) PASS immediately by design — both are byte-stability guards, not source-presence guards.
- [Phase 05-image-click-capture]: Honored D-22: SC-9 a-f extends docs/PHASE2-TEST-PROTOCOL.md IN PLACE (no PHASE5-TEST-PROTOCOL.md created); SC-9b (not-found abort) + SC-9c (ambiguity abort) HIGH-priority 'wrong click is worse than no click' invariants — FAIL on either blocks shipping image-click. SC-1..SC-8 prose 543 lines byte-stable (diff confirms). Mirrors Plan 02.1-01 / 03-01 / 04-01 extend-in-place precedent.
- [Phase 05-image-click-capture]: Plan 05-02 source delivery: 5 surgical inserts to src/WinMouse.ahk (one new #Include lib/FindText.ahk below Phase-1 byte-freeze, IsAbsolutePath helper, ValidateImageFields adjacent to ValidateClickFields + case 'image' arm in ValidateStep, CaptureCoord + RegisterCaptureKey + top-level call, narrow WorkerTick for-loop idx exemption + DispatchStep(step, idx) signature + case 'image' arm, DispatchImage + ReportStepFailure + FormatFailurePayload in Phase-4 dispatcher cluster). All 9 Phase-5 static checks 38-46 now PASS via p5red() (mechanism intact for Plan 05-03 finalize); Phase-1 md5 9268f2bf... frozen; Phase-2/3/4 byte freezes honored; 46 PASS + 0 RED + 0 FAIL; gate exits 0.
- [Phase 05-image-click-capture]: Rule-1 auto-fix to scripts/check-foundation.sh check 30 regression guard: Plan 05-01 line 810's inc_count==cjson_inc test spuriously failed once Plan 05-02 added the FindText include. Plan 05-01 substrate did NOT update check 30 to account for its own successor. Extended check 30 to admit cjson_inc + findtext_inc as the canonical post-Phase-5 #Include surface; check 38 still anchors count==2 + both literal paths invariant (relaxation bounded). Minimal +9-line edit; checks 1-29 + 31-46 BYTE-IDENTICAL.
- [Phase 05-image-click-capture]: FindText API surface LOCKED at execution time against vendored v9.1: plan-recommended FindText().PicLib(resolved) does NOT load PNG files in v9.1 (PicLib is a comment-string library lookup in this fork). The actual PNG-loading path is mode-5 ImageSearch route via PicInfo (vendored line ~850 LoadPicture(v)); locked txt := '##0 $ ' . resolved in DispatchImage. RESEARCH Pitfall 1 anticipated this; static gate check 40 anchors to DispatchImage existence + case image arm, NOT to loader name. Forward-compat with v9.7+ tag-bump preserved (negative err0 dilation idiom passed regardless).
- [Phase 05-image-click-capture]: Plan 05-03 finalize: every p5red() in scripts/check-foundation.sh flipped to fail(); p5_red counter + p5red() helper + WAVE 0 Phase-5 substrate banner + informational PHASE 5 footer if-block all REMOVED entirely (not just renamed); mirrors Plan 02-03 / 02.1-03 / 03-03 / 04-03 finalize discipline; checks 38-46 are now ordinary MANDATORY checks counted in fails -- any missing/violating token forces exit 1. No remaining wave-deferral for ANY phase.
- [Phase 05-image-click-capture]: Plan 05-03 Task 2: 6 off-tree negative-test fixtures (F1-F6, in /tmp NEVER committed) proved each new Phase-5 MUST-PASS check is load-bearing in its bad direction (F1 lib/FindText.ahk md5 drift -> check 39 FAIL; F2 drop DispatchStep case-image arm -> check 40 FAIL; F3 drop ValidateImageFields call -> check 41 FAIL; F4 drop NumpadDel registration -> check 42 FAIL; F5 drop FindText( from wait-loop -> check 44 FAIL; F6 change 0.05 ambiguity margin to 0.5 -> check 45 FAIL). Canonical src/WinMouse.ahk + lib/FindText.ahk byte-stable across full lifecycle.
- [Phase 05-image-click-capture]: Plan 05-03 Rule-1 auto-fix to scripts/check-foundation.sh checks 40 + 41 anchors (F2 + F3 fixture-driven discovery, exactly per Plan 03-03 check 29 Rule-1 precedent): check 40 case-arm scan scoped to DispatchStep body via brace-walk (was unscoped, falsely PASSed because ValidateStep also has a case "image": arm); check 41 vif_called distinguished from vif_def via call-count subtraction (was satisfied by the function-header def line alone, falsely PASSed when the actual call was deleted). Both fixes preserve canonical 46/46 PASS and add bad-direction precision the fixtures expose.
- [Phase 06]: [Phase 06-ui]: Plan 06-01 substrate — 13 EXPECTED-RED static checks 47-59 via NEW p6_red counter (mirrors p2_red/p21_red/p3_red/p4_red/p5_red wave-deferral idiom); SC-10 a-h operator protocol extended IN PLACE per D-23 (no PHASE6-TEST-PROTOCOL.md); 5 Ahk2Exe directives (4x AddResource + 1x SetMainIcon) land at line 297-328 BELOW the Phase-1 byte-frozen region (md5 9268f2bf... PRESERVED via existing check 25); 4 placeholder .ico files committed via Python stdlib (D-33 LOCKED — clean-checkout Ahk2Exe build reproducible without operator-side icon authoring). Gate: 46 PASS + 13 RED + 0 FAIL; exit-0 gate predicate byte-unchanged. SC-1..SC-9 prose md5 of lines 1-991 (9136ff382ffc8880ad6f7e1790e24b71) byte-identical pre/post-edit.
- [Phase 06-ui]: [Phase 06-ui]: Plan 06-02 Phase-6 source delivery — ~948 net new lines in src/WinMouse.ahk: Phase-6 region (~920 lines) appended BELOW Phase-5 ReleaseHeldModifiers EOF + 28-line surgical edits to ValidateStep (Integer-Boolean probe BEFORE existing switch t {) + WorkerTick (enabled-skip line at TOP of for-loop body BEFORE D-12 abort gate). All 13 Phase-6 checks 47-59 now PASS via p6red() (mechanism still routes; Plan 06-03 finalize); 59 PASS + 0 RED + 0 FAIL. Phase-1 md5 9268f2bf... PRESERVED; Phase-2 hook handlers + Watchdog body + Phase-3 chokepoints + Phase-4 dispatcher + Phase-5 region byte-stable. ui.window persistence in Phase-6 helpers per D-32 (OpenMainGui data := Cfg alias READ; MainGui_OnClose Cfg[ui][window] WRITE) NOT inside byte-frozen LoadConfig/SaveConfig. RESEARCH Pitfall 1 cJson Integer-Boolean correction applied: probe uses is Integer && (val == 0 || val == 1), NOT is Boolean. RESEARCH Pitfall 2 ListView row-prefix Checked discipline applied: StepLV has Checked option + 3-col #/Type/Summary, NOT a 4-col with per-cell Enabled. 4 Rule-1 auto-fixes for static-gate anchor alignment (multi-line ListView declaration -> single-line; UI.LastFailureReason dot-form documentation token; throw ValueError line continuation -> single-line; Checked whitespace token); all preserve semantics. SC-10 a-h operator UAT pending tracked.
- [Phase 06-ui]: Plan 06-03 finalize: every p6red() in scripts/check-foundation.sh flipped to fail(); p6_red counter + p6red() helper + leading WAVE 0 Phase-6 substrate banner + informational PHASE 6 footer if-block all REMOVED entirely (not just renamed); mirrors Plan 02-03 / 02.1-03 / 03-03 / 04-03 / 05-03 finalize discipline; checks 47-59 are now ordinary MANDATORY checks counted in fails — any missing/violating token forces exit 1. v1 STATIC contract COMPLETE: ALL 59 static checks across Phase 0/1/2/2.1/3/4/5/6 are MUST-PASS; no wave-deferral remains for ANY phase.
- [Phase 06-ui]: Plan 06-03 Task 2: 13 off-tree negative-test fixtures (9 required F1-F8+F13 + 4 discretionary F9-F12 for full coverage of all 13 new Phase-6 checks 47-59) proved each check load-bearing in its bad direction. Rule-1 anchor tightening of check 50: dropped vestigial second regex alternative that made the Checked anchor non-load-bearing (F3 fixture discovery, mirrors Plan 03-03 check 29 / Plan 05-03 check 40+41 anchor-tightening precedent). Canonical src/WinMouse.ahk + lib/* + build.bat + docs/PHASE2-TEST-PROTOCOL.md + 4 icons byte-stable across the full fixture lifecycle. All fixture artifacts cleaned from /tmp; none committed.

### Pending Todos

[From .planning/todos/pending/ — ideas captured during sessions]

None yet.

### Blockers/Concerns

[Issues that affect future work — none are autonomous-blocking; all are tracked operator UAT or known forward concerns]

- Operator on-target UAT pending for Phase 0 (00-HUMAN-UAT.md) and Phase 1 (01-HUMAN-UAT.md): unsigned-exe launch + coordinate round-trip (P0), and build/launch + USB/shortcut/Run-dialog portability + missing/corrupt config + read-only loud-fail (P1). Static contracts are fully met (check-spike.sh + check-foundation.sh green); behavioral truth is `human_needed` by design (Phase 0 precedent — static green is NOT the phase gate). Tracked as UAT debt, surfaces in /gsd-progress and /gsd-audit-uat. NOT a blocker for autonomous phase progression.
- AHK-compiled exe AV/AppLocker acceptability on the specific corporate image — folds into the Phase 0/1 operator UAT above; Go zero-CGO fallback pre-researched if hard-blocked.
- FindText `err0`/`err1` threshold tuning is empirical — can only be calibrated on the real target in Phase 5 (Image-Click). Forward concern, addressed when Phase 5 runs.
- UIPI: cannot drive elevated/admin windows as a standard user — permanent product boundary, already documented (PROJECT.md Constraints/Out of Scope + docs/PHASE0-FINDINGS.md). Closed; no open action.

## Session Continuity

Last session: 2026-05-23T10:24:59.916Z
Stopped at: Completed 06-03-PLAN.md — v1 static contract DELIVERED
Resume file: None
