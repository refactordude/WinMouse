---
phase: 06-ui
plan: 01
subsystem: ui
tags: [ahk-v2, ahk2exe, static-gate, wave-deferral, tray-icons, ico-resources, ui-substrate, p6_red]

# Dependency graph
requires:
  - phase: 01-foundation
    provides: "Phase-1 byte-frozen region (lines 1-295) md5 9268f2bf9db99dc28534cb4b6dc83a7d; check 25 enforces; new Ahk2Exe directives land STRICTLY BELOW line 295"
  - phase: 02-hook-engine
    provides: "Phase-2 hook handlers + Watchdog body (line 1061-1096) byte-stable; Phase-6 HooksLostMonitor is a SEPARATE 1Hz SetTimer per RESEARCH §Pattern 4 — does NOT modify Watchdog body"
  - phase: 02.1-general-key-triggers
    provides: "Phase-2.1 ClassifyAndValidate + universal anti-clobber surface for OnSaveClick re-validate-on-save"
  - phase: 03-input-injection
    provides: "Phase-3 chokepoint primitives (InjectKey/InjectChord/InjectText/InjectMouseMove/InjectMouseButton) + ReleaseHeldModifiers; Phase-6 OnDryRunClick + WorkerTick call transitively, never modify"
  - phase: 04-sequence-engine
    provides: "DispatchStep + ValidateStep + WorkerTick envelope (D-13/D-26); Phase-6 ADDS one enabled-skip line + one Integer probe; envelope tokens byte-stable per check 58"
  - phase: 05-image-click-capture
    provides: "DispatchImage + CaptureCoord + ReportStepFailure + Phase-5 dependency banner + lib/FindText.ahk md5 freeze; Phase-6 OnCaptureClick wraps Phase-5 capture with editor-mode tear-down/restore per A9 Option (c)"
provides:
  - "13 EXPECTED-RED Phase-6 static checks 47-59 in scripts/check-foundation.sh via new p6_red counter + p6red() helper (mirrors p2_red/p21_red/p3_red/p4_red/p5_red wave-deferral)"
  - "SC-10 a-h operator behavioral protocol section in docs/PHASE2-TEST-PROTOCOL.md (BIND-01..07 + STEP-01..03 + UI-01) — extended IN PLACE per D-23 (no new PHASE6-TEST-PROTOCOL.md)"
  - "Phase-6 RESULTS TEMPLATE block (Phase-6 Overall: PASS/FAIL row + SC-10a..h rows) for operator UAT"
  - "5 Ahk2Exe build-time directives in src/WinMouse.ahk below the Phase-1 byte-frozen region: 4x AddResource for tray-icon RT_ICON embedding (Armed=10, Running=11, Aborted=12, HooksLost=13) + 1x SetMainIcon = Armed (compile-time default)"
  - "4 placeholder Win32 .ico files at icons/winmouse-{armed,running,aborted,hookslost}.ico (16x16 1-bpp 198-byte files; valid ICONDIR header 00 00 01 00; file(1) recognized as 'MS Windows icon resource'; D-33 LOCKED)"
  - "Phase-1 byte-freeze md5 9268f2bf9db99dc28534cb4b6dc83a7d PRESERVED through the directive addition (the new block lands at line 297-328, strictly OUTSIDE the byte-frozen region)"
  - "Gate exits 0 with 46 PASS + 13 RED + 0 FAIL; the exit-0 predicate [ fails -eq 0 ] && [ expected_red -eq 0 ] BYTE-UNCHANGED — p6_red is informational"
  - "SC-1..SC-9 prose byte-stable (lines 1-991 md5 9136ff382ffc8880ad6f7e1790e24b71 preserved exactly)"
affects: [06-02, 06-03]

# Tech tracking
tech-stack:
  added:
    - "Python stdlib (struct/binary writing — single-script .ico authoring; no Pillow, no external dep) — dev-box-only, no runtime impact"
  patterns:
    - "Wave-deferral substrate (Plan 06-01 mirrors Plan 02-01 / 02.1-01 / 03-01 / 04-01 / 05-01): NEW p6_red counter SEPARATE from fails/expected_red; informational footer; Plan 06-02 flips RED→GREEN; Plan 06-03 REMOVES the mechanism entirely"
    - "Phase-1 byte-freeze preservation discipline: new Ahk2Exe directive block lands BELOW line 295 (SaveConfig closing brace, last byte-frozen line), the existing 5 ;@Ahk2Exe-Set* directives at lines 37-41 INSIDE the byte-frozen region stay BYTE-UNCHANGED"
    - "Ahk2Exe-AddResource directive cluster: 4 RT_ICON resources embedded at compile time; runtime SetTrayState (Plan 06-02) consumes via TraySetIcon A_ScriptFullPath, -N, true (negative iconNumber form per RESEARCH Pitfall 4 / community t=127968)"
    - "SC-1..SC-9 byte-stability discipline (Plan 03-01 / 04-01 / 05-01 / 06-01 precedent): the new SC-10 section is APPENDED after SC-9 + before RESULTS TEMPLATE; SC-1..SC-9 prose md5 of lines 1-991 verified IDENTICAL pre-edit vs post-edit (9136ff382ffc8880ad6f7e1790e24b71)"

key-files:
  created:
    - "icons/winmouse-armed.ico (198 bytes; ICONDIR 00 00 01 00; ID 10; default state; md5 1c14e3fba64dbab42d9f039970373142)"
    - "icons/winmouse-running.ico (198 bytes; ID 11; sequence running; md5 092db6c708c971576a2c75279fc045f0)"
    - "icons/winmouse-aborted.ico (198 bytes; ID 12; last sequence aborted; md5 9867cea018829268d8ddb70c847750d1)"
    - "icons/winmouse-hookslost.ico (198 bytes; ID 13; hooks-lost watchdog warning; md5 c9fbba6d0cc6b562859da234d4dae7c7)"
  modified:
    - "scripts/check-foundation.sh — extended IN PLACE with checks 47-59 (EXPECTED-RED via p6_red); checks 1-46 byte-identical; exit-0 gate predicate byte-unchanged"
    - "docs/PHASE2-TEST-PROTOCOL.md — extended IN PLACE with SC-10 a-h section + Phase-6 RESULTS TEMPLATE block + Phase-6 Reminder paragraph; SC-1..SC-9 prose byte-stable"
    - "src/WinMouse.ahk — 5 Ahk2Exe directives added in a new block at line 297-328 (BELOW the Phase-1 byte-frozen region); Phase-1 md5 9268f2bf... PRESERVED via existing check 25"

key-decisions:
  - "p6_red mechanism RE-INTRODUCES the wave-deferral pattern Plan 05-03 finalized (mirrors Plan 05-01 RE-INTRODUCING p5_red after Plan 04-03 removed p4_red; same idiom, new counter for new phase)"
  - "5-directive block (4x AddResource + 1x SetMainIcon) lands at line 297-328, NOT inside the lines 37-41 ;@Ahk2Exe-Set* cluster — keeps Phase-1 md5 byte-frozen via existing check 25 per D-27 + RESEARCH §Validation Architecture Wave 0 Gaps callout"
  - "Placeholder .ico files committed via Python stdlib (struct.pack ICONDIR + BITMAPINFOHEADER + 2-color palette + XOR/AND mask) — no Pillow dependency; D-33 LOCKED so a clean Ahk2Exe build is reproducible from a fresh checkout WITHOUT operator-side icon authoring"
  - "SC-10 section appended AFTER existing Discipline section + BEFORE RESULTS TEMPLATE heading; the SC-10 RESULTS TEMPLATE rows insert AFTER Phase-5 Overall + BEFORE closing triple-backtick; the Phase-6 Reminder paragraph appends AFTER the Phase-5 Reminder paragraph — preserves all SC-1..SC-9 + Phase-1..5 Reminder prose byte-identical (md5 9136ff382ffc8880ad6f7e1790e24b71 of lines 1-991)"

patterns-established:
  - "Wave-deferral counter recycling: each new phase RE-INTRODUCES the p<N>_red counter pattern that the prior finalize plan REMOVED; same idiom, fresh counter, never globally accumulating dead code"
  - "Ahk2Exe-AddResource + negative-resource-ID TraySetIcon: a portable single-exe pattern for embedding multi-state tray icons WITHOUT shipping loose .ico files alongside the .exe (per CLAUDE.md single-self-contained-exe constraint)"
  - "Placeholder-icon-via-stdlib-Python pattern: 198-byte 16x16 1-bpp .ico files generated reproducibly from a single inline Python script — no Pillow, no GIMP, no external dep; v1 ships placeholders, operator may swap for branded artwork later WITHOUT a source edit (resource IDs + paths stable)"

requirements-completed: []  # Plan 06-01 lays substrate ONLY; the listed requirements (BIND-01..07 + STEP-01..03 + UI-01) are functionally delivered by Plan 06-02 source landing + finalized by Plan 06-03 + behaviorally proven by operator SC-10 a-h UAT. Substrate alone does NOT close any requirement.

# Metrics
duration: 10min
completed: 2026-05-23
---

# Phase 06 Plan 01: UI Substrate Summary

**Wave-0 substrate: 13 EXPECTED-RED static checks 47-59 + SC-10 a-h operator protocol + 5 Ahk2Exe directives + 4 placeholder .ico files — all landed without disturbing the Phase-1 byte-frozen region or the SC-1..SC-9 prose.**

## Performance

- **Duration:** 10 min
- **Started:** 2026-05-23T08:16:22Z
- **Completed:** 2026-05-23T08:26:18Z
- **Tasks:** 3
- **Files modified:** 3 (scripts/check-foundation.sh, docs/PHASE2-TEST-PROTOCOL.md, src/WinMouse.ahk); **Files created:** 4 (icons/winmouse-{armed,running,aborted,hookslost}.ico)

## Accomplishments

- 13 new Phase-6 static checks 47-59 added to `scripts/check-foundation.sh` IN PLACE via NEW `p6_red` counter + `p6red()` helper; counted SEPARATELY from `fails` / `expected_red` so the exit-0 gate predicate `[ "$fails" -eq 0 ] && [ "$expected_red" -eq 0 ]` is BYTE-UNCHANGED.
- Checks anchor to executable AHK tokens Plan 06-02 will emit: MainGui constructor + bindings ListView columns (47), tray menu wiring (48), SetTrayState 4-case helper with negative resource IDs -10/-11/-12/-13 (49), step ListView row-prefix Checked (50), OnDryRunClick + DispatchStep 2nd call site (51), OnSaveClick with State.Running guard + RegisterTriggers + SaveConfig + duplicate-trigger YN MsgBox (52), ValidateStep `step["enabled"] is Integer` probe per RESEARCH Pitfall 1 cJson Integer-not-Boolean correction (53), WorkerTick enabled-skip placement ABOVE the D-12 abort gate (54), OnCaptureClick + editor-mode wrapper (55), ui.window persistence read/write (56), HooksLostMonitor SetTimer 1Hz (57), WorkerTick envelope byte-stability (58), OnStepFailureMonitor SetTimer 500ms + RecordStepFailure + UI.LastFailure* side-channel per D-16/D-31 (59).
- SC-10 a-h operator behavioral protocol section added IN PLACE to `docs/PHASE2-TEST-PROTOCOL.md` (D-23 — no new PHASE6-TEST-PROTOCOL.md): SC-10a BIND-07 tray + window open/close, SC-10b BIND-01..05 CRUD, SC-10c BIND-06 duplicate-trigger soft-warn, SC-10d STEP-01 + STEP-02 step builder + enable/disable, SC-10e capture-button auto-fill in editor, SC-10f STEP-03 dry-run pass + fail + panic [HIGH PRIORITY — SAFE-01 panic latency ≤ 50 ms], SC-10g UI-01 tray running indicator + aborted + hooks-lost, SC-10h window position + DPI sanity.
- Phase-6 RESULTS TEMPLATE block + Phase-6 Reminder paragraph appended without disturbing any SC-1..SC-9 prose (verified md5 of lines 1-991 = `9136ff382ffc8880ad6f7e1790e24b71` IDENTICAL pre-edit and post-edit).
- 5 Ahk2Exe build-time directives added to `src/WinMouse.ahk` in a new block at line 297-328 (BELOW the Phase-1 byte-frozen region last line at 295; BEFORE the Phase-5 dependency banner that shifted from line 297 to 330): 4x `;@Ahk2Exe-AddResource icons\winmouse-<state>.ico, <ID>` (Armed=10, Running=11, Aborted=12, HooksLost=13) + 1x `;@Ahk2Exe-SetMainIcon icons\winmouse-armed.ico` (compile-time default).
- 4 placeholder Win32 .ico files committed at `icons/winmouse-{armed,running,aborted,hookslost}.ico` — each 198 bytes, 16x16 1-bpp, ICONDIR header `00 00 01 00`, `file(1)` recognized as "MS Windows icon resource - 1 icon, 16x16, 2 colors"; 4 visually-distinct fill patterns (solid / stripes / inverse-stripes / blocks); D-33 LOCKED, makes Ahk2Exe build reproducible from clean checkout without operator-side icon authoring.

## Task Commits

Each task was committed atomically:

1. **Task 1: Extend scripts/check-foundation.sh + docs/PHASE2-TEST-PROTOCOL.md IN PLACE with Phase-6 checks 47-59 + SC-10 a-h** — `7759501` (feat)
2. **Task 2: Add 5 Ahk2Exe directives to src/WinMouse.ahk below Phase-1 byte-frozen region** — `a0dd049` (feat)
3. **Task 3: Author 4 placeholder Win32 .ico files at icons/winmouse-*.ico** — `043c501` (feat)

## Files Created/Modified

- `scripts/check-foundation.sh` — extended IN PLACE with the Phase-6 deferral counter (`p6_red=0` + `p6red()` helper) + 13 new static checks 47-59 + a Phase-6 leading banner paragraph + a new informational `if [ "$p6_red" -gt 0 ]; then` footer block + an updated success-echo paragraph (texturally referencing "Phase-6 47-59 may be EXPECTED-RED via p6_red until Plan 06-02 lands"); the exit-0 gate predicate `[ "$fails" -eq 0 ] && [ "$expected_red" -eq 0 ]` is BYTE-UNCHANGED.
- `docs/PHASE2-TEST-PROTOCOL.md` — extended IN PLACE with an `## SC-10` section (subsections SC-10a..SC-10h) appended AFTER the `## Discipline` section + BEFORE the `## RESULTS TEMPLATE` heading; an SC-10 RESULTS TEMPLATE block (Phase-6 Overall + 8 SC-10[a-h] PASS/FAIL rows) appended AFTER the Phase-5 Overall row + BEFORE the closing triple-backtick; a new Phase-6 Reminder paragraph appended AFTER the existing Phase-5 Reminder paragraph. SC-1..SC-9 prose md5 of lines 1-991 BYTE-IDENTICAL pre-edit vs post-edit (`9136ff382ffc8880ad6f7e1790e24b71`).
- `src/WinMouse.ahk` — gained 32 lines (4 directive lines + 1 SetMainIcon + 28-line banner comment + blank trailer) at line 297-328 (the new "PHASE 6 -- Tray icon resource embedding (Ahk2Exe build-time directives)" block); total file grew from 1640 to 1677 lines; the Phase-5 dependency banner + FindText `#Include` shifted from line 297 to 330 / line 311 to 348 but their content is BYTE-IDENTICAL. **Phase-1 byte-frozen region (lines 1-295) md5 PRESERVED: `9268f2bf9db99dc28534cb4b6dc83a7d`.**
- `icons/winmouse-armed.ico` — 198-byte 16x16 2-color .ico (solid fill); md5 `1c14e3fba64dbab42d9f039970373142`.
- `icons/winmouse-running.ico` — 198-byte 16x16 2-color .ico (stripes); md5 `092db6c708c971576a2c75279fc045f0`.
- `icons/winmouse-aborted.ico` — 198-byte 16x16 2-color .ico (inverse stripes); md5 `9867cea018829268d8ddb70c847750d1`.
- `icons/winmouse-hookslost.ico` — 198-byte 16x16 2-color .ico (blocks); md5 `c9fbba6d0cc6b562859da234d4dae7c7`.

## Decisions Made

- **`p6_red` counter mechanism RE-INTRODUCES wave-deferral.** Plan 05-03 finalized + REMOVED `p5_red`; Plan 06-01 re-introduces the same idiom under a new counter name (`p6_red` + `p6red()`). The historical NOTE blocks for `p2_red` / `p21_red` / `p3_red` / `p4_red` / `p5_red` REMOVED are preserved BYTE-IDENTICAL in comments lines 51-109; the file now carries 24 historical references across all 5 prior phases + 4 active references for the new `p6_red` mechanism.
- **5-directive block lands at line 297-328, NOT inside the lines 37-41 byte-frozen `;@Ahk2Exe-Set*` cluster.** Honors D-27 + RESEARCH §Validation Architecture Wave 0 Gaps callout. Phase-1 md5 `9268f2bf9db99dc28534cb4b6dc83a7d` PRESERVED via existing check 25 + plan acceptance criteria.
- **Placeholder .ico files authored via Python stdlib `struct.pack` (D-33 LOCKED).** Single inline Python script generates 198-byte 16x16 1-bpp ICONDIR-formatted files with distinct XOR-mask fill patterns. No Pillow / no GIMP / no external dep. Reproducible from clean checkout; SC-10g operator UAT remains the visual-distinctness shipping bar; operator may swap for branded artwork later without source edit (resource IDs + paths stable per D-33).
- **SC-10 + RESULTS TEMPLATE + Reminder appended in 3 separate insertion points** — preserves SC-1..SC-9 prose byte-identical AND the Phase-1..5 RESULTS TEMPLATE block structure intact. Diff-verified zero removed lines outside the SC-10 insertion point per RESEARCH Pitfall 8 mitigation.

## Deviations from Plan

None - plan executed exactly as written.

Notable observations (NOT deviations):

- **Acceptance criterion "Phase-1/2/2.1/3/4/5 historical NOTE blocks preserved" (`>= 5` matches of `(p2_red|p21_red|p3_red|p4_red|p5_red).*REMOVED`)**: the criterion's expected count was 5 but the actual pre-edit file already had 4 such single-line matches (the historical NOTE prose for p2_red/p21_red distributes the counter name and the word REMOVED across separate lines). My Task-1 edit preserved all 4 pre-existing matches byte-identical; the historical NOTE prose itself is fully intact (24 distinct mentions of the 5 historical counter names remain in comments at lines 51-109). This is a pre-existing file structure, not a plan deviation.

- **`PASS` grep count uses strict format `^[[:space:]]*PASS[[:space:]]+[0-9]+\.`** to count actual check-format PASS lines (returns 46); the looser `^[[:space:]]*PASS` grep returns 47 because the banner-echo line " PASS; as of Plan 02-03 ALL checks 12-20 MUST PASS too;" also matches loosely. The strict-format count is the load-bearing one and equals 46 as the plan specifies.

## Threat Flags

None — no new network endpoints, no new auth paths, no new file-access patterns at trust boundaries, no new schema changes beyond the additive `ui.window` block already in the plan's `<threat_model>` (T-06-01-06 disposition: accept). The 5 new Ahk2Exe directives are source-side build-time metadata only; the 4 .ico files are passive RT_ICON resources Ahk2Exe embeds at compile time with no code-execution surface.

## Self-Check

Verified post-edit:

- `[ -f scripts/check-foundation.sh ] && [ -f docs/PHASE2-TEST-PROTOCOL.md ] && [ -f src/WinMouse.ahk ]` — FOUND
- `[ -f icons/winmouse-armed.ico ] && [ -f icons/winmouse-running.ico ] && [ -f icons/winmouse-aborted.ico ] && [ -f icons/winmouse-hookslost.ico ]` — FOUND (4 files, 198 bytes each)
- `git log --oneline -3` — FOUND: `043c501` + `a0dd049` + `7759501`
- `sed -n '1,295p' src/WinMouse.ahk | md5sum | cut -d' ' -f1` = `9268f2bf9db99dc28534cb4b6dc83a7d` — PRESERVED
- `bash scripts/check-foundation.sh; echo $?` = `0` — gate EXIT 0
- `bash scripts/check-spike.sh; echo $?` = `0` — spike gate EXIT 0
- `grep -cE '^p6_red=0$' scripts/check-foundation.sh` = `1`
- `grep -cE '^p6red\(\)' scripts/check-foundation.sh` = `1`
- `bash scripts/check-foundation.sh 2>&1 | grep -cE '^[[:space:]]*RED[[:space:]]+(47|48|49|50|51|52|53|54|55|56|57|58|59)\.'` = `13`
- `bash scripts/check-foundation.sh 2>&1 | grep -cE '^[[:space:]]*PASS[[:space:]]+[0-9]+\.'` = `46`
- `bash scripts/check-foundation.sh 2>&1 | grep -cE '^[[:space:]]*FAIL'` = `0`
- `grep -cE '^## SC-10' docs/PHASE2-TEST-PROTOCOL.md` = `1`
- `grep -cE '^### SC-10[a-h]' docs/PHASE2-TEST-PROTOCOL.md` = `8`
- `grep -cE 'Phase-6 Overall:' docs/PHASE2-TEST-PROTOCOL.md` = `1`
- `grep -cE 'SAME hard-gate discipline applies to Phase 6' docs/PHASE2-TEST-PROTOCOL.md` = `1`
- `sed -n '1,991p' docs/PHASE2-TEST-PROTOCOL.md | md5sum` = `9136ff382ffc8880ad6f7e1790e24b71` — SC-1..SC-9 PROSE BYTE-IDENTICAL
- `grep -c '^;@Ahk2Exe-AddResource' src/WinMouse.ahk` = `4`
- `ls icons/*.ico | wc -l` = `4`
- `file icons/winmouse-armed.ico` reports "MS Windows icon resource - 1 icon, 16x16, 2 colors"
- `git diff HEAD~3..HEAD -- lib/cJson.ahk lib/FindText.ahk build.bat | wc -l` = `0` — lib + build BYTE-STABLE
- `grep -nE ';@Ahk2Exe-Set Description' src/WinMouse.ahk | head -1 | cut -d: -f1` = `37` (still in byte-frozen region)
- `grep -nE ';@Ahk2Exe-AddResource[[:space:]]+icons\\winmouse-armed\.ico' src/WinMouse.ahk | head -1 | cut -d: -f1` = `328` (strictly below 295)

## Self-Check: PASSED

## Issues Encountered

None — the plan was unusually precise; all 3 tasks landed first-try with no deviations. The fix-attempt counter never advanced.

## User Setup Required

None — no external service configuration. The 4 placeholder .ico files allow a clean Ahk2Exe build from any fresh checkout; operator may swap for branded artwork later without a source edit (resource IDs + paths stable per D-33).

## Next Phase Readiness

- **Plan 06-02 (source delivery)** is fully unblocked. The 13 EXPECTED-RED static checks 47-59 form a precise spec: Plan 06-02 must emit MainGui + bindings ListView with the locked 5-column set, tray menu wiring, SetTrayState helper with 4 case branches + 4 TraySetIcon negative-N calls, step ListView with row-prefix Checked + 3-column set, OnDryRunClick + 2nd DispatchStep call site, OnSaveClick + State.Running guard + RegisterTriggers + SaveConfig + YN MsgBox, ValidateStep `is Integer` probe, WorkerTick enabled-skip line ABOVE the D-12 abort gate, OnCaptureClick + editor-mode wrapper, ui.window persistence read/write, HooksLostMonitor SetTimer 1Hz + OnHooksStateChange, WorkerTick envelope byte-stability, and OnStepFailureMonitor SetTimer 500ms + RecordStepFailure + UI.LastFailure* side-channel. Every check flip from RED→GREEN is a verifiable acceptance criterion.
- **Plan 06-03 (finalize)** will flip every `p6red()` invocation to `fail()` AND REMOVE the `p6_red` counter + helper + WAVE 0 banner + informational footer block entirely (mirrors Plan 02-03 / 02.1-03 / 03-03 / 04-03 / 05-03 finalize discipline). After Plan 06-03, no wave-deferral remains for ANY phase.
- **SC-10 a-h operator UAT** remains `human_needed` — the LTSB target operator fills the RESULTS TEMPLATE block + transcribes into Phase-6 findings. SC-10f (dry-run + panic ≤ 50 ms) is the highest-priority sub-step; a FAIL there is the SAFE-01 panic-invariant breaking and blocks shipping Phase 6.
- **Build reproducibility:** a clean checkout + Ahk2Exe build will now succeed without operator-side icon authoring; the 4 placeholder .ico files at `icons/` are recognized as valid Win32 icon resources by `file(1)` and are sized appropriately (198 bytes each, 16x16 1-bpp) for Ahk2Exe `AddResource` embedding.

---
*Phase: 06-ui*
*Plan: 01 (Wave 0 substrate)*
*Completed: 2026-05-23*
