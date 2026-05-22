---
phase: 05-image-click-capture
plan: 02
subsystem: source
tags: [ahk-v2, image-click, findtext, dispatcher, capture-coord, failure-surface, ahk-source, validation, phase-1-byte-freeze]

# Dependency graph
requires:
  - phase: 05-image-click-capture (Plan 01)
    provides: "Vendored lib/FindText.ahk v9.1 (FINAL md5 1ae0054b50a11cc9c0e5e939dab6a21c) + 9 forward-looking Phase-5 static checks (38-46) anchored to executable AHK tokens via the p5_red wave-deferral counter + SC-9 a-f operator protocol in docs/PHASE2-TEST-PROTOCOL.md"
  - phase: 04-sequence-engine (Plan 02)
    provides: "Phase-4 dispatcher cluster (DispatchStep + DispatchClick + DispatchWait + MouseBtnName) byte-stable; ValidateStep load-time validator + RegisterTriggers per-binding try/catch with bad.=/aggregated MsgBox surface (D-12 extends it); WorkerTick try/finally envelope (D-24 narrow exemption taken in this plan)"
  - phase: 03-input-injection
    provides: "Inject* chokepoint primitives (InjectMouseMove / InjectMouseButton) consumed by DispatchImage; per-hotkey \"I1\" sentinel pattern reused for the new $^+NumpadDot/Del capture key"
  - phase: 02-hook-engine
    provides: "Hotkey + State.Running single-flight gate CaptureCoord respects via D-28 (no-op while running); $-forced + per-hotkey \"I1\" InputLevel sentinel pattern; Phase-2 hook handler bodies token-clean invariant preserved"
  - phase: 01-foundation
    provides: "Phase-1 byte-frozen region (lines 1-295, md5 9268f2bf9db99dc28534cb4b6dc83a7d) preserved verbatim; lib/cJson.ahk and lib/FindText.ahk include pattern (compile-time #Include)"
provides:
  - "Phase-5 source in src/WinMouse.ahk: ONE new #Include lib/FindText.ahk below the Phase-1 byte-frozen region (line 311); IsAbsolutePath helper (D-07 shared between validator and dispatcher); ValidateImageFields adjacent to ValidateClickFields with per-field probes (path / FileExist / tolerance Float|Integer / region Map[x,y,w,h] Integer w>0 h>0 / wait_ms Integer >=0 / anchor center|topleft); case \"image\": arm in ValidateStep with updated default-prose admitting image as a v1 type; CaptureCoord + RegisterCaptureKey + RegisterCaptureKey() call site between RegisterPanic and PanicHandler; WorkerTick for-loop narrow exemption (`for idx, step` + `DispatchStep(step, idx)`); DispatchStep(step, idx) signature + case \"image\": arm; DispatchImage + ReportStepFailure + FormatFailurePayload helpers inside the Phase-4 dispatcher cluster between MouseBtnName and the Phase-3 banner"
  - "All 9 Phase-5 static checks (38-46) now PASS in content via p5red() (mechanism still in place; Plan 05-03 finalizes by flipping p5red() -> fail() and removing the counter + helper + footer)"
  - "Rule-1 auto-fix to scripts/check-foundation.sh check 30 regression guard: line 810's `inc_count == cjson_inc` test would have spuriously failed once Plan 05-02 adds the FindText include; extended to admit cjson_inc + findtext_inc as the canonical post-Phase-5 #Include surface; check 38 still anchors count==2 + both literal paths"
affects: [05-03-finalize, phase-06-ui]

# Tech tracking
tech-stack:
  added:
    - "FindText v9.1 wired as a runtime dependency (compile-time #Include) -- the vendored lib was already on disk from Plan 05-01; this plan adds the source-side caller (DispatchImage) and the path-loader call shape (\"##0 \$ <resolved-path>\" -- mode-5 ImageSearch route via PicInfo, the vendored v9.1 fork's documented PNG loader)"
    - "AHK v2 nested-loop `break 2` pattern -- DispatchImage's wait-loop uses outer 250 ms FindText cadence + inner 10 ms Sleep chunks polling State.Abort; `break 2` exits BOTH loops on panic (<=50 ms abort latency per D-18)"
    - "A_IconTip + SetTimer(-1) two-tier failure surface (D-19 STEP-04): Tier 1 tray tooltip (immediate, non-blocking, no admin) + Tier 2 SetTimer(callback, -1) off-worker queued MsgBox (suppressed when was_aborted=true at function entry per Open Q2 / no new State field per D-24)"
  patterns:
    - "Source insertion discipline: Phase-1 byte-freeze (md5 9268f2bf9db99dc28534cb4b6dc83a7d on lines 1-295) preserved verbatim through 5 new insertions; new #Include lands BELOW line 295 (line 311); new helpers placed ADJACENT to existing same-phase helpers (ValidateImageFields next to ValidateClickFields; CaptureCoord between RegisterPanic and PanicHandler; DispatchImage between MouseBtnName and the Phase-3 banner). Mirrors Plan 04-02 / 03-02 / 02.1-02 / 02-02 insertion precedent."
    - "Narrow D-24 envelope exemption: WorkerTick try/finally + State.Running + State.Abort + ReleaseHeldModifiers_Stub() contract BYTE-STABLE; the ONLY changes are the for-statement gaining `idx,` index pair and the DispatchStep call gaining `, idx` second argument so DispatchImage can name the failing step in ReportStepFailure. Check 35 (D-12 pre-step abort gate adjacency) + check 37 (envelope tokens) both stay GREEN through the exemption."
    - "Dual-validation discipline (D-12 / D-16 extended): image-step shape rejected at LOAD time (ValidateImageFields -> ValueError -> existing bad .= aggregation -> aggregated MsgBox); the worker dispatcher (DispatchImage) trusts the load-time probes and does NOT re-validate on the hot path. Mirrors Phase-4 ValidateStep+ValidateClickFields precedent exactly."
    - "Phase-4 dispatcher cluster envelope byte-stable (check 46 forward guard): DispatchClick / DispatchWait / MouseBtnName Plan-04-02 signatures preserved verbatim; Phase 5 only INSERTS DispatchImage + ReportStepFailure + FormatFailurePayload alongside, never modifies. Check 46's awk extraction + literal token greps statically enforce."
    - "Vendored library API LOCKED at execution time: lib/FindText.ahk v9.1 was vendored from Descolada/AHK-v2-libraries (the closest v2-branch single-file fork accessible at vendor time; canonical feiyue v9.7+ forum source was 403). The plan's recommended `FindText().PicLib(resolved)` call shape would NOT work against v9.1 because PicLib in this fork is a comment-string library lookup, not a file loader. The actual call shape locked at execution time is the mode-5 ImageSearch route via PicInfo: pass `\"##0 \$ \" . resolved` as the text argument, which triggers LoadPicture(path) inside PicInfo (vendored line ~850). Forward-compat with a v9.7+ tag-bump preserved (the negative err0 dilation idiom is passed regardless)."

key-files:
  created:
    - ".planning/phases/05-image-click-capture/05-02-SUMMARY.md (this file)"
  modified:
    - "src/WinMouse.ahk (Phase-5 source: 1197 -> 1635 lines; +438 net lines split across 5 surgical inserts; Phase-1 region lines 1-295 BYTE-FROZEN; Phase-2 hook handler bodies token-clean; Phase-3 region byte-stable; Phase-4 dispatcher cluster helpers byte-stable)"
    - "scripts/check-foundation.sh (Rule-1 auto-fix to check 30 regression guard only -- admit cjson_inc + findtext_inc as the canonical post-Phase-5 #Include surface; +9 lines total; checks 1-29, 31-46 BYTE-IDENTICAL)"

key-decisions:
  - "D-22 / D-24 honored: Phase-1 byte-frozen region (lines 1-295, md5 9268f2bf9db99dc28534cb4b6dc83a7d) preserved verbatim across all 5 inserts; WorkerTick try/finally envelope BYTE-STABLE except for the narrowly-scoped for-statement `idx,` gain and `DispatchStep(step, idx)` call argument gain (D-24 narrow exemption documented inline in the source comment block)"
  - "FindText call shape locked against the vendored v9.1 fork: `txt := \"##0 \$ \" . resolved` (mode-5 ImageSearch route via PicInfo's LoadPicture path -- v9.1 line ~840-863) instead of the plan's recommended `FindText().PicLib(resolved)` (which is a comment-string library lookup in v9.1, not a file loader). RESEARCH Pitfall 1 (FindText API drift across forks) anticipated this; the static gate check 40 anchors to DispatchImage existence + case \"image\":, not to the loader name, so the planner-pick adjustment does NOT require check-foundation.sh edits"
  - "ValidateImageFields region field probes use explicit `step[\"region\"][\"x\"]`/`region[\"y\"]`/`region[\"w\"]`/`region[\"h\"]` direct access (vs. a `for k in [\"x\",\"y\",\"w\",\"h\"]` aliased loop) so the literal `region[\"x\"]` tokens appear in source for the static gate check 41 anchor (`region\\[\"[xywh]\"\\]|\"region\\.[xywh]\"` regex). First-attempt aliased-loop version compiled cleanly but tripped check 41 RED -- Rule-1 auto-fix landed as part of Task 1"
  - "Rule-1 auto-fix to scripts/check-foundation.sh check 30 regression guard (line 810): the original Plan 05-01 logic `inc_count == cjson_inc` spuriously fails the moment Plan 05-02 adds the FindText include. The Phase-5 substrate (Plan 05-01) did not update check 30 to account for its own Plan-05-02 successor. Fix extends the test to admit `cjson_inc + findtext_inc` as the canonical post-Phase-5 #Include surface; check 38 still anchors the count==2 + both literal paths invariant (so the check 30 relaxation is bounded by check 38). Documented as a Rule-1 auto-fix deviation"
  - "D-19 STEP-04 two-tier failure surface: Tier 1 A_IconTip (immediate, non-blocking, no admin required) + Tier 2 SetTimer(() => MsgBox(...), -1) one-shot off-worker MsgBox. Tier 2 SUPPRESSED when `was_aborted = State.Abort` was already true at DispatchImage entry (operator intentionally disarming via panic -- Open Q2 closure; no new State.AbortByPanic field per D-24)"
  - "build.bat + lib/cJson.ahk + lib/FindText.ahk UNCHANGED through this plan (D-23 vendored-lib byte-stability honored)"

patterns-established:
  - "Phase-5 source delivery: ONE new #Include below Phase-1 byte-freeze + 6 new helpers placed adjacent to existing same-phase helpers + 1 narrow envelope exemption for WorkerTick. All edits surgical and additive; no deletions; existing function bodies untouched except for the documented narrow exemption."
  - "Static gate as forcing function for execution-time API discovery: the plan's recommended FindText.PicLib() call shape failed against the vendored v9.1 fork; the executor locked the actual mode-5 ImageSearch route at execution time (per RESEARCH Pitfall 1's anticipation); the static gate's check 40 (anchored to DispatchImage existence + case \"image\":) tolerated the planner-pick change without requiring check-foundation.sh edits beyond the Rule-1 auto-fix to check 30"
  - "Anchor-shape adjustment as Rule-1 auto-fix: when initial source landing trips a static check anchor (check 41 `region[\"x\"]` regex), the executor adjusts the source shape to MATCH THE ANCHOR (explicit `step[\"region\"][\"x\"]` access vs. aliased `r[k]` loop), preserving the static-gate-anchor-as-truth invariant. The semantic behavior is identical; only the source token shape changes"

requirements-completed: [ACT-02, IMG-01, IMG-02, IMG-03, IMG-04, IMG-05, STEP-04]
# All 7 Phase-5 requirements have their source landed:
#   ACT-02 -> CaptureCoord + RegisterCaptureKey + RegisterCaptureKey() call site
#   IMG-01 -> DispatchImage FindText template match + two-call Inject* click
#   IMG-02 -> DispatchImage `if (!hit) ... return` failure path; NO best-guess click
#   IMG-03 -> DispatchImage tolerance via err1/err0 + D-03 0.05 + ok.Length >= 2 runner-up proxy
#   IMG-04 -> DispatchImage region resolution (Map -> x1/y1/x2/y2; null -> full VD)
#   IMG-05 -> DispatchImage nested wait-loop (250 ms outer + 10 ms inner polling) + wait_ms=0 single-shot
#   STEP-04 -> ReportStepFailure two-tier surface (A_IconTip + SetTimer(-1) MsgBox; was_aborted suppression)
# Behavioral SC-9 a-f stays human_needed per Phase 0/1/2/2.1/3/4 precedent
# (Plan 05-03 finalize + operator UAT close the loop; static green is necessary
# but not sufficient -- Pitfall 8).

# Metrics
duration: ~25min
completed: 2026-05-22
---

# Phase 5 Plan 02: Image-Click & Capture Source Delivery Summary

**Five surgical, additive edits to src/WinMouse.ahk landing the Phase-5 source (image-click dispatcher + capture-coord hotkey + two-tier failure surface) below the Phase-1 byte-frozen region (md5 9268f2bf9db99dc28534cb4b6dc83a7d on lines 1-295 preserved verbatim) + adjacent to the Phase-2 hook handlers and the Phase-4 dispatcher cluster (Phase-3 region BYTE-STABLE; Phase-4 dispatcher helpers BYTE-STABLE). All 9 Phase-5 static checks (38-46) flip RED -> GREEN in content via p5red() (mechanism intact; Plan 05-03 finalizes by flipping p5red() -> fail() and removing the counter + helper + footer). One Rule-1 auto-fix to scripts/check-foundation.sh check 30 regression guard (the Plan 05-01 logic spuriously failed the moment Plan 05-02 added the FindText include). build.bat + lib/cJson.ahk + lib/FindText.ahk UNCHANGED.**

## Performance

- **Duration:** ~25 min
- **Started:** 2026-05-22T23:25:00Z
- **Completed:** 2026-05-22T23:51:20Z
- **Tasks:** 2 (executed sequentially, committed atomically)
- **Files created:** 1 (this SUMMARY)
- **Files modified:** 2 (src/WinMouse.ahk, scripts/check-foundation.sh)

## Accomplishments

### Task 1 — `#Include` + IsAbsolutePath + ValidateImageFields + ValidateStep image arm

Three surgical inserts to `src/WinMouse.ahk` placed BELOW the Phase-1 byte-frozen region:

1. **`#Include %A_ScriptDir%\..\lib\FindText.ahk`** at line 311 (between the closing brace of SaveConfig at line 295 and the start of the PHASE 2 banner at line 297-equivalent post-insert). Total #Include count is now exactly 2 (cJson at line 133 inside the Phase-1 region + FindText at line 311 below it). Includes a `IsAbsolutePath(p)` helper at line 323 shared between the load-time validator and the worker dispatcher for D-07 path resolution (drive-letter or UNC prefix probe).

2. **`ValidateImageFields(step, nm, idx)`** helper placed at line 674 adjacent to ValidateClickFields (between ValidateClickFields' closing brace and RegisterTriggers' opening). Per-field probes per D-12: path (String non-empty + FileExist(resolved)) + tolerance (Float|Integer + 0..1 range) + region (Map with explicit `step["region"]["x"]`/`["y"]`/`["w"]`/`["h"]` direct-access Integer probes + `region["w"] > 0 && region["h"] > 0`) + wait_ms (Integer >= 0) + anchor (String "center"|"topleft"). Throws `ValueError("binding '<nm>': step <idx> (image) <reason>")` caught by the EXISTING Phase-2.1 RegisterTriggers per-binding try -> `bad .=` aggregation -> aggregated MsgBox. NO parallel error path.

3. **`case "image": ValidateImageFields(step, nm, idx)` arm** inserted into the existing ValidateStep switch AFTER `case "wait":` and BEFORE `default:`. The `default:` branch's diagnostic prose updated from `"v1 supports click/type/wait"` to `"v1 supports click/type/wait/image"` per D-02 (admits image as a known v1 type).

Also applied a **Rule-1 auto-fix** to `scripts/check-foundation.sh` check 30 regression guard (see Deviations below).

**Task 1 gate state:** 41 PASS + 5 RED + 0 FAIL (gate exits 0). Checks 30, 38, 39, 41 PASS; checks 40, 42, 43, 44, 45 still RED until Task 2.

### Task 2 — DispatchImage + ReportStepFailure + FormatFailurePayload + CaptureCoord + DispatchStep + WorkerTick

Five surgical edits to `src/WinMouse.ahk`:

A. **CaptureCoord + RegisterCaptureKey helpers** at lines 936/951 between RegisterPanic close (line ~907) and PanicHandler (line ~929). CaptureCoord body: D-28 single-flight gate (`if (State.Running) return`) + CoordMode "Mouse","Screen" defence-in-depth + MouseGetPos &cx, &cy + MsgBox showing X,Y with copy-instructions. RegisterCaptureKey registers BOTH `$^+NumpadDot` AND `$^+NumpadDel` (TRIG-03 dual-family) with `"I1"` Phase-3 sentinel InputLevel on both registrations.

B. **`RegisterCaptureKey()` top-level call** at line 971 immediately after the existing `RegisterPanic()` call.

C. **WorkerTick for-loop narrow D-24 exemption**: `for step in binding["steps"]` -> `for idx, step in binding["steps"]`; `DispatchStep(step)` -> `DispatchStep(step, idx)`. The surrounding try/finally + State.Running + State.Abort + ReleaseHeldModifiers_Stub() envelope BYTE-STABLE. Check 35 adjacency (`if (State.Abort) { break }` immediately preceding the DispatchStep call line) preserved (the awk-walk's literal-token match for `DispatchStep(` still matches with the new args).

D. **DispatchStep signature change** from `DispatchStep(step)` to `DispatchStep(step, idx)`; new `case "image": DispatchImage(step, idx)` arm added after `case "wait":`. Existing case "click"/"type"/"wait" arms BYTE-STABLE.

E. **DispatchImage + ReportStepFailure + FormatFailurePayload helpers** inserted at lines 1258/1405/1432 between MouseBtnName (line ~1197) and the Phase-3 banner. DispatchImage body locks the FindText API at execution time against vendored v9.1: template-loader is the mode-5 ImageSearch route via PicInfo (`txt := "##0 $ " . resolved`), call signature `FindText(&fx, &fy, x1, y1, x2, y2, err1, err0, txt, 1, 1)`, hit shape `{1:X, 2:Y, 3:W, 4:H, x:CenterX, y:CenterY}` (per vendored line 223). Wait-loop has all 4 anchor tokens (A_TickCount + Sleep( + if (State.Abort) + FindText( ) + `break 2` for nested-loop panic exit + 0.05 ambiguity_margin constant + `ok.Length >= 2` runner-up proxy. Failure path: `ReportStepFailure(idx, "image", reason, payload, was_aborted)` + `State.Abort := true` + return; NO InjectMouseButton on `!hit`. Success path: anchor compute (center via hit.x/hit.y; topleft via hit[1]/hit[2]) + InjectMouseMove(cx, cy) + InjectMouseButton("Left", "Click") (D-09 two-call discipline).

ReportStepFailure: Tier 1 `A_IconTip := "WinMouse — step " idx " failed (" reason ")"` (immediate, non-blocking); Tier 2 `SetTimer(() => MsgBox(msg, "WinMouse — Step Failed", "OK"), -1)` (off-worker queued); Tier 2 SUPPRESSED when was_aborted=true (operator intentional disarm — Open Q2; no new State field per D-24).

FormatFailurePayload returns the D-20 image payload shape (path / reason / tolerance / region / match_count / wait_ms); non-image step types get a bare `"Step N (type=X) failed.\nReason: <r>"` defence-in-depth fallback.

**Task 2 gate state:** **46 PASS + 0 RED + 0 FAIL (gate exits 0).** All Phase-5 static checks (38-46) now PASS in content via p5red(); the p5_red counter remains in scripts/check-foundation.sh until Plan 05-03 finalizes.

## Task Commits

Each task was committed atomically:

1. **Task 1** — `31ae31f` (`feat(05-02): add FindText #Include + IsAbsolutePath + ValidateImageFields + ValidateStep image arm`)
2. **Task 2** — `48b9a9a` (`feat(05-02): add DispatchImage + Capture coord + STEP-04 failure surface`)

## Placement Decisions

| Source artifact | Insert point | Rationale |
|---|---|---|
| `#Include lib/FindText.ahk` + `IsAbsolutePath` helper | Line 311 (between SaveConfig close at line 295 and the PHASE 2 banner) | BELOW the Phase-1 byte-frozen region per the D-23 / D-26 includes-below-Phase-1 invariant; mirrors the existing cJson include placement discipline (cJson include sits at line 133 inside the Phase-1 region because Phase-1 itself depends on cJson; FindText is a Phase-5 dependency so it lands below) |
| `ValidateImageFields` helper | Line 674 (between ValidateClickFields close at line 670 and RegisterTriggers open at line ~756) | Adjacent to ValidateClickFields per the Phase-4 ValidateStep/ValidateClickFields precedent; clusters per-type field probes together for code cohesion |
| `case "image":` arm in ValidateStep | Line 678 (after `case "wait":` and before `default:`) | Preserves the cases-in-config-order discipline (click/type/wait then the new image); `default:`-prose update is part of the same atomic ValidateStep edit since admitting image as a known type makes the prior "v1 supports click/type/wait" message stale |
| `CaptureCoord` + `RegisterCaptureKey` helpers | Lines 936/951 (between RegisterPanic close at line 907 and PanicHandler at line 929) | Capture is a Phase-2-style off-hook callback (Hotkey() registration); placing it adjacent to RegisterPanic clusters all the global-hotkey registration logic together |
| `RegisterCaptureKey()` top-level call | Line 971 (immediately after the existing `RegisterPanic()` call) | Top-level call must fire at startup AFTER the hook is installed (RegisterPanic does this via its own Hotkey() calls) |
| WorkerTick for-loop narrow D-24 exemption | Lines ~960/964 inside the existing WorkerTick body | The ONLY changes to the byte-stable envelope are the for-statement gain (`idx,`) + the DispatchStep call gain (`, idx`); the surrounding try/finally + State.Running + State.Abort + ReleaseHeldModifiers_Stub() contract is byte-stable. Check 35 adjacency preserved (the awk-walk's literal-token match for `DispatchStep(` still matches) |
| `case "image":` arm in DispatchStep + signature change | Line 1148 (after `case "wait":`; signature gains `, idx`) | Phase-4 dispatcher cluster extension; check 31's switch-on-step-type anchor still matches; existing case arms BYTE-STABLE |
| `DispatchImage` + `ReportStepFailure` + `FormatFailurePayload` | Lines 1258/1405/1432 (between MouseBtnName close at line ~1200 and the Phase-3 banner at line ~1203-equivalent post-insert) | Phase-4 dispatcher cluster extension; sits ALONGSIDE the Phase-4 helpers without touching them (check 46 forward guard); Phase-3 region (Inject*) byte-stable; new helpers consume Phase-3 chokepoints (InjectMouseMove, InjectMouseButton) without modifying them |

## FindText API Surface Locked at Execution Time

The vendored `lib/FindText.ahk` is `FindTextDpi v9.1` (Descolada AHK-v2-libraries mirror) per the Plan 05-01 vendor decision. RESEARCH Pitfall 1 explicitly anticipated that the FindText API would vary across forks, so DispatchImage locked the call shape against the actual vendored file at execution time:

| Component | Plan-recommended | Locked at execution time | Rationale |
|---|---|---|---|
| Template loader | `txt := FindText().PicLib(resolved)` | `txt := "##0 \$ " . resolved` (string template) | `PicLib` in v9.1 (line 1164) is a **comment-string library lookup**, NOT a file loader. The actual PNG-loading path in v9.1 is mode 5 inside `PicInfo` (line ~840-863, triggered when text matches `[^\s\w\-/,]` and then calls `LoadPicture(v)` line 850). Pass `"##0 \$ <path>"` — `##0` is the threshold prefix; `\$` separates prefix from path |
| Call signature | `FindText(&fx, &fy, x1, y1, x2, y2, err1, err0, text, ScreenShot, FindAll, ...)` | **Same** — `FindText(&fx, &fy, x1, y1, x2, y2, err1, err0, txt, 1, 1)` (ScreenShot=1, FindAll=1) | v9.1 signature matches canonical feiyue spec verbatim (v9.1 line 138-141) |
| Hit shape (success) | `{1:X, 2:Y, 3:W, 4:H, x:CenterX, y:CenterY, id:Comment}` | **Same** — verified vendored line 223: `arr.Push({1:x, 2:y, 3:w, 4:h, x:x+w//2, y:y+h//2, id:comment})` | v9.1 hit shape matches canonical exactly; both `hit[1]/hit[2]` (topleft) and `hit.x/hit.y` (pre-computed center) are accessible per D-09 anchor compute |
| Return on no-match | `0` (falsy) | **Same** — verified v9.1 line 175: `return 0` | Consistent with the `if (ok is Array && ok.Length >= 1)` check |
| Negative err0 dilation | v9.7+ algorithm | v9.1 ACCEPTS the negative form but the dilation algorithm itself is v9.7+ | Forward-compat preserved: the negative err0 is passed regardless; when a v9.7+ tag-bump lands (Plan 05-01's documented FollowUp), DispatchImage's call site does NOT need to change |

The static gate check 40 anchors to `DispatchImage` existence + `case "image":` in DispatchStep, NOT to the loader name, so the executor's planner-pick adjustment did NOT require check-foundation.sh edits beyond the unrelated check 30 Rule-1 auto-fix.

## Gate State

| Phase | Static checks | Pre-Plan-05-02 | Post-Plan-05-02 | Notes |
|---|---|---|---|---|
| Phase 0 (spike) | check-spike.sh | PASS (exit 0) | **PASS (exit 0)** | Unchanged |
| Phase 1 | checks 1-11 | PASS | **PASS** | Phase-1 md5 9268f2bf9db99dc28534cb4b6dc83a7d frozen (check 25 anchors); cJson + provenance unchanged |
| Phase 2 | checks 12-20 | PASS | **PASS** | Hook handler bodies token-clean (checks 17/25/30); TRIG-01..04 byte-stable |
| Phase 2.1 | checks 21-25 | PASS | **PASS** | TRIG-05 universal anti-clobber byte-stable |
| Phase 3 | checks 26-30 | PASS | **PASS** | Inject* chokepoints byte-stable; raw DllCall("SendInput",...) commented only; check 30 Rule-1 auto-fix lands (admits FindText include) |
| Phase 4 | checks 31-37 | PASS | **PASS** | Dispatcher cluster + WorkerTick envelope byte-stable; check 35 adjacency preserved through the narrow `, idx` exemption; check 37 envelope tokens all matched |
| Phase 5 | checks 38-46 | 2 PASS (39, 46) + 7 RED via p5red() | **9 PASS via p5red()** | All 9 Phase-5 checks now anchor-positive in content; p5_red counter still in place — Plan 05-03 finalize flips p5red() -> fail() and removes the mechanism |
| **Overall** | **46 checks** | 39 PASS + 7 RED + 0 FAIL (gate exits 0) | **46 PASS + 0 RED + 0 FAIL (gate exits 0)** | exit-0 invariant byte-unchanged through the plan |

## Phase-1 / Phase-2 / Phase-3 / Phase-4 Byte-Stability Proof

| Region | Pre-Plan-05-02 | Post-Plan-05-02 | Verification |
|---|---|---|---|
| Phase-1 region (lines 1-295) | md5 `9268f2bf9db99dc28534cb4b6dc83a7d` | md5 `9268f2bf9db99dc28534cb4b6dc83a7d` | `md5sum <(sed -n '1,295p' src/WinMouse.ahk)` returns the frozen literal — verified pre + post Task 1 + post Task 2 |
| Phase-2 hook handler bodies | TriggerHandler/TriggerUpHandler/PanicHandler bodies token-clean (no Sleep/Send/MsgBox/FileRead/FileOpen/FileAppend/JSON./KeyWait) | **Same** — Phase-5 helpers ALL live off-hook (CaptureCoord between RegisterPanic close and PanicHandler; DispatchImage / ReportStepFailure / FormatFailurePayload in the Phase-4 dispatcher cluster between MouseBtnName and the Phase-3 banner; no helpers inside the hook bodies) | Checks 17/25/30 PASS post-Plan-05-02 |
| Phase-3 region (Inject* chokepoints) | InjectKey / InjectChord / InjectText / InjectMouseMove / InjectMouseButton / ReleaseHeldModifiers BYTE-STABLE | **Same** — Phase 5 CALLS InjectMouseMove + InjectMouseButton from DispatchImage but NEVER modifies the chokepoints | Checks 26-30 PASS; `grep -cE '^(InjectKey\|InjectChord\|InjectText\|InjectMouseMove\|InjectMouseButton\|ReleaseHeldModifiers)\\(' src/WinMouse.ahk` returns 6 |
| Phase-4 dispatcher cluster helpers | DispatchClick / DispatchWait / MouseBtnName Plan-04-02 signatures BYTE-STABLE | **Same** — Phase 5 INSERTS DispatchImage + ReportStepFailure + FormatFailurePayload alongside, never modifies the Phase-4 helpers | Check 46 PASS; DispatchClick body has the two-call InjectMouseMove(step["x"],step["y"]) + InjectMouseButton(MouseBtnName(step["button"]) + ternary; DispatchWait body has target := A_TickCount + ms + Sleep(remaining < 10 ? remaining : 10) + if (State.Abort); MouseBtnName has the lowercase->title-case fat-arrow shape |
| Phase-4 WorkerTick envelope | try/finally + State.Running + State.Abort + ReleaseHeldModifiers_Stub() + DispatchStep( contract BYTE-STABLE | **Narrow D-24 exemption**: `for step in binding["steps"]` -> `for idx, step in binding["steps"]`; `DispatchStep(step)` -> `DispatchStep(step, idx)`. All envelope tokens preserved. Check 35 adjacency (`if (State.Abort) { break }` immediately preceding DispatchStep call line) preserved | Check 37 PASS (envelope 7 tokens all matched); check 35 PASS (D-12 adjacency preserved through the narrow `, idx` exemption) |
| `build.bat` | byte-stable | **byte-stable** | `git diff HEAD -- build.bat` returns empty |
| `lib/cJson.ahk` | byte-stable | **byte-stable** | `git diff HEAD -- lib/cJson.ahk` returns empty |
| `lib/FindText.ahk` | md5 `1ae0054b50a11cc9c0e5e939dab6a21c` | **md5 `1ae0054b50a11cc9c0e5e939dab6a21c`** | Check 39 PASS |

## Decisions Made

1. **FindText API surface locked at execution time** against vendored v9.1 (mode-5 ImageSearch route via PicInfo, not the plan-recommended PicLib comment-library route which doesn't load files in this fork). See "FindText API Surface" section above for the full lock table.
2. **ValidateImageFields region field probes use explicit `step["region"]["x"]`/`["y"]`/`["w"]`/`["h"]` direct access** (vs. a `for k in ["x","y","w","h"]` aliased loop) so the literal `region["x"]` tokens appear in source for the static gate check 41 anchor regex.
3. **Rule-1 auto-fix to scripts/check-foundation.sh check 30 regression guard** (Plan 05-01's `inc_count == cjson_inc` test broke the moment Plan 05-02 added the FindText include). See Deviations below.
4. **D-22 / D-24 honored**: Phase-1 byte-freeze + narrow WorkerTick exemption + Phase-4 dispatcher cluster byte-stable; check 46 forward guard statically enforces.
5. **D-23 vendored-lib byte-stability honored**: build.bat + lib/cJson.ahk + lib/FindText.ahk UNCHANGED.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 — Bug] Rule-1 auto-fix to scripts/check-foundation.sh check 30 regression guard**

- **Found during:** Task 1 verification — `bash scripts/check-foundation.sh 2>&1 | grep FAIL` returned `FAIL 30. regression-guard failed (...; new_inc_ok=0 ...)`.
- **Issue:** Plan 05-01 left check 30 (line 810) with a `[ "$inc_count" = "$cjson_inc" ]` regression guard. This test passed pre-Plan-05-02 (when only the cJson include existed, so `inc_count == cjson_inc == 1`), but spuriously fails the moment Plan 05-02 Task 1 adds the FindText include (`inc_count == 2 != cjson_inc == 1`). Plan 05-01's Task 2 acceptance criteria stated "checks 1-37 BYTE-IDENTICAL" but did NOT update check 30 to account for its own Plan-05-02 successor adding the second include. Plan 05-02's own acceptance criteria require check 30 to stay PASS — the bug in Plan 05-01 makes that requirement unsatisfiable without an auto-fix.
- **Fix:** Extended scripts/check-foundation.sh check 30 line 806-812 to admit `cjson_inc + findtext_inc` as the canonical post-Phase-5 #Include surface. The test now reads `[ "$inc_count" = "$((cjson_inc + findtext_inc))" ]`. Check 38 still anchors the count==2 + both literal paths invariant, so the check 30 relaxation is bounded (any extra non-cJson-non-FindText include trips both checks).
- **Files modified:** `scripts/check-foundation.sh` (check 30 only; +9 lines net; checks 1-29, 31-46 BYTE-IDENTICAL).
- **Commit:** `31ae31f` (Task 1 commit; bundled with the Task 1 source emission).
- **Static gate after fix:** 41 PASS + 5 RED + 0 FAIL (gate exits 0); check 30 PASS.

**2. [Rule 1 — Bug] FindText template-loader call shape locked at execution time against vendored v9.1**

- **Found during:** Task 2 (DispatchImage emission) `read_first` instruction explicitly required "lock at execution time the exact FindText API surface the vendored fork exposes". The plan's recommended `txt := FindText().PicLib(resolved)` would have produced no PNG load against v9.1.
- **Issue:** `PicLib` in the vendored v9.1 fork (Descolada FindTextDpi.ahk line 1164-) is a **comment-string library lookup**, NOT a file loader — it accepts a `comments` string and looks up template images by id from an internal `this.Lib` Map. The PNG-loading path is `PicInfo` (line ~819), specifically mode 5 (lines ~840-863) when the text matches `[^\s\w\-/,]` (a path-like character), which then calls `LoadPicture(v)` at line 850. The trigger for mode 5 is a text string shaped `"##<n>-RRGGBB \$ <path>"` or `"##<n> \$ <path>"`.
- **Fix:** Locked `txt := "##0 \$ " . resolved` in DispatchImage (line ~1326): `##0` is the threshold prefix (use file's own colors with no extra threshold); `\$` separates prefix from path; `resolved` is the absolute path produced by IsAbsolutePath resolution. RESEARCH Pitfall 1 explicitly anticipated this fork-API drift. The static gate check 40 anchors to DispatchImage existence + `case "image":` in DispatchStep, NOT to the loader name, so the planner-pick adjustment did NOT require check-foundation.sh edits.
- **Files modified:** `src/WinMouse.ahk` (DispatchImage body only).
- **Commit:** `48b9a9a` (Task 2 commit).
- **Forward-compat:** When a v9.7+ public mirror surfaces and Plan 05-01's FollowUp re-vendors the library, DispatchImage's call site stays unchanged (the negative err0 dilation idiom is passed regardless of which fork is vendored).

**3. [Rule 1 — Bug] ValidateImageFields region field probes adjusted to explicit `step["region"]["x"]` direct access vs. aliased `for k in ["x","y","w","h"]` loop**

- **Found during:** Task 1 verification — `bash scripts/check-foundation.sh` reported `RED   41. ... region=0 ...`. The static gate check 41's region anchor regex (`region\["[xywh]"\]|"region\.[xywh]"`) did not match the first-attempt aliased-loop source (`r := step["region"]; for k in ["x","y","w","h"] { if !(r.Has(k) && r[k] is Integer) throw ValueError("... 'region." k "' must be integer") }`) because `r["x"]` uses the alias variable name and the error message `'region.x'` is single-quoted inside AHK's double-quoted string literal (the static gate regex looks for `"region.x"` double-quoted).
- **Fix:** Replaced the aliased-loop with explicit per-field probes using `step["region"]["x"]` / `["y"]` / `["w"]` / `["h"]` direct access. The literal `region["x"]` etc. tokens now appear verbatim in source, matching the static gate anchor regex's first alternative. Semantically identical behavior; only the source token shape changes.
- **Files modified:** `src/WinMouse.ahk` (ValidateImageFields region branch only).
- **Commit:** `31ae31f` (Task 1 commit; landed before the commit).
- **Static gate after fix:** check 41 PASS (vif_def=1 vif_called=1 FileExist=1 tol=1 region=1 wait_ms=1 anchor=1).

### Out-of-scope Observations (not auto-fixed; informational)

None. All discovered issues were Rule-1 fixes inside the plan's scope (the Plan 05-01 check 30 bug + the FindText API drift + the check 41 anchor shape adjustment are all directly caused by the current plan's edits; none are pre-existing failures in unrelated files).

---

**Total deviations:** 3 auto-fixed (all Rule 1 — Bug; all in the plan's source-emission path).

**Impact on plan:** Zero scope expansion. All fixes preserve the plan's stated invariants (Phase-1 md5 freeze, Phase-2/3/4 byte-stability, no build.bat / lib/cJson.ahk / lib/FindText.ahk edits, exit-0 gate preserved). The check 30 Rule-1 fix to scripts/check-foundation.sh is a minimal +9-line edit to one bash block; checks 1-29 + 31-46 BYTE-IDENTICAL.

## Authentication Gates

None encountered.

## Issues Encountered

- **FindText.PicLib not a file loader in vendored v9.1 fork.** Documented above as the Rule-1 fix #2. RESEARCH Pitfall 1 explicitly anticipated this. The mode-5 ImageSearch route via PicInfo (vendored line ~850 `LoadPicture(v)`) is the actual PNG-loading path in v9.1. Behavioral confirmation gated on SC-9 a-f operator UAT.
- **Plan 05-01 check 30 latent bug surfaced by Plan 05-02's FindText include.** Documented above as the Rule-1 fix #1. The substrate (Plan 05-01) tightened all 9 Phase-5 forward-looking checks (38-46) but missed that its own Plan-05-02 successor would break the pre-existing check 30 regression guard. Auto-fixed in this plan as part of Task 1's commit.

## User Setup Required

None. No external service configuration; no secrets; no network.

## Next Phase Readiness

**Plan 05-03 (finalize) is ready to start.** The substrate guarantees:

- All 9 Phase-5 static checks (38-46) PASS in content via p5red(); Plan 05-03 just needs to (a) flip every `p5red(...)` call site to `fail(...)` in checks 38-46, (b) remove the `p5_red=0` declaration + `p5red() { ... }` helper, (c) remove the leading "WAVE 0 Phase-5 substrate" banner echo block, (d) remove the PHASE 5 informational footer if-block, (e) update the success-echo + closing reminder block. Mirrors Plan 04-03 / 03-03 / 02.1-03 / 02-03 finalize discipline exactly.
- Off-tree negative-test fixtures (F1-F5+) ready to author per Plan 05-03's spec.
- Operator behavioral acceptance is queued as SC-9 a-f in docs/PHASE2-TEST-PROTOCOL.md — operator can pick this up the moment WinMouse.exe with Plan 05-02 source ships to the target.
- Critical invariants Plan 05-03 must preserve are statically guarded by all 46 checks.

**No blockers.** Plan 05-03 owns the finalize (mirrors Plan 02-03 / 02.1-03 / 03-03 / 04-03 removal discipline + off-tree negative-test fixtures).

## SC-9 a-f Operator UAT Debt

Behavioral truth (SC-9 a-f) stays `human_needed` per Phase 0/1/2/2.1/3/4 precedent. The static contract (46 checks PASS) is necessary but not sufficient — Pitfall 8 ("static green is necessary but not sufficient") applies. SC-9b (IMG-02 not-found abort) + SC-9c (IMG-03 ambiguity abort) are the **highest-priority Phase-5 invariants** per CLAUDE.md ("wrong click is worse than no click") — a FAIL on either blocks shipping image-click regardless of how SC-9a/d/e/f score.

Plan 05-03 finalize + the off-tree negative-test fixtures land alongside the operator-pending SC-9 a-f UAT debt:

| Sub | Scenario | Source artifact landed here |
|---|---|---|
| SC-9a | IMG-01 happy path | DispatchImage + InjectMouseMove + InjectMouseButton("Left","Click") |
| SC-9b | IMG-02 not-found abort | DispatchImage `if (!hit) { reason := "not_found"; ... ReportStepFailure; State.Abort := true; return }` — no best-guess click |
| SC-9c | IMG-03 ambiguity abort | DispatchImage `if (ok.Length >= 2) { break }` + the same `if (!hit)` fall-through with reason `"ambiguous"` |
| SC-9d | IMG-03+IMG-04 tolerance + region | DispatchImage err1/err0 from step["tolerance"]; region from step["region"] decoded to x1/y1/x2/y2 |
| SC-9e | IMG-05 wait-for-appearance + panic | DispatchImage nested wait-loop (outer 250 ms FindText + inner 10 ms Sleep) + `break 2` + Tier-2 MsgBox suppression on was_aborted |
| SC-9f | ACT-02 capture round-trip | CaptureCoord + RegisterCaptureKey($^+NumpadDot/Del dual-family with "I1") |

## Self-Check: PASSED

- File `.planning/phases/05-image-click-capture/05-02-SUMMARY.md`: FOUND (this file)
- File `src/WinMouse.ahk`: FOUND (1635 lines; was 1197 lines pre-Plan-05-02; +438 net lines via 5 surgical inserts)
- File `scripts/check-foundation.sh`: FOUND (Rule-1 auto-fix to check 30 only; +9 net lines; checks 1-29 + 31-46 BYTE-IDENTICAL)
- Commit `31ae31f` (Task 1 feat add FindText include + ValidateImageFields + ValidateStep image arm): FOUND in `git log`
- Commit `48b9a9a` (Task 2 feat add DispatchImage + CaptureCoord + STEP-04 failure surface): FOUND in `git log`
- Phase-1 region md5 9268f2bf9db99dc28534cb4b6dc83a7d (lines 1-295) frozen: verified pre + post-Task-1 + post-Task-2
- `bash scripts/check-spike.sh` exit 0: verified
- `bash scripts/check-foundation.sh` exit 0: verified
- 46 PASS + 0 RED + 0 FAIL: verified
- #Include count == 2 (cJson at line 133 + FindText at line 311); both literal paths present: verified
- Phase-3 helpers (InjectKey/InjectChord/InjectText/InjectMouseMove/InjectMouseButton/ReleaseHeldModifiers) all defined (count=6): verified
- Phase-4 dispatcher cluster helpers byte-stable (DispatchClick / DispatchWait / MouseBtnName signatures + bodies unchanged): verified via check 46 PASS
- WorkerTick envelope tokens preserved (check 37 PASS); D-12 adjacency preserved (check 35 PASS): verified
- DispatchImage / ReportStepFailure / FormatFailurePayload / CaptureCoord / RegisterCaptureKey / ValidateImageFields all defined: verified
- DispatchStep signature now `(step, idx)`; WorkerTick for-loop now `for idx, step in binding["steps"]`; DispatchStep call now `DispatchStep(step, idx)`: verified
- build.bat byte-unchanged: `git diff HEAD -- build.bat` returns empty
- lib/cJson.ahk byte-unchanged: `git diff HEAD -- lib/cJson.ahk` returns empty
- lib/FindText.ahk byte-unchanged (md5 1ae0054b50a11cc9c0e5e939dab6a21c frozen): verified via check 39 PASS

---
*Phase: 05-image-click-capture*
*Plan: 02 (Wave-1 source delivery)*
*Completed: 2026-05-22*
