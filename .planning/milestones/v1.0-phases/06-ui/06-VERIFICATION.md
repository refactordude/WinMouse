---
status: human_needed
phase: 06
score: 19/19
created: 2026-05-23
verifier: Claude (gsd-verifier)
re_verification:
  previous_status: none
  previous_score: n/a
  gaps_closed: []
  gaps_remaining: []
  regressions: []
human_verification:
  - test: "SC-10a — BIND-07 tray + window open/close"
    expected: "WinMouse.exe shows tray icon; left-click opens window with 5-column bindings ListView (#/Trigger/Name/Steps/Enabled); X hides (not destroys) the window; left-click re-opens cleanly across ≥3 toggle cycles; right-click shows Open WinMouse / Reload Config / Exit menu; tray icon persists across window hide"
    why_human: "Requires running compiled .exe on Win10 1607 LTSB; visual confirmation of tray icon + popup window behavior; Pitfall 7 hide-not-destroy semantics must be visually validated"
  - test: "SC-10b — BIND-01..05 CRUD"
    expected: "Add New populates default editor; trigger combo (3 modifier checkboxes + key dropdown) renders correctly; Name field accepts input; click step accepts x/y/button/count fields; Save persists to winmouse.config.json atomically; ListView refreshes; Edit / Delete operate on the selected row; lazy-write semantic (mtime only changes after Save)"
    why_human: "Requires real keyboard input, real file mtime observation, real ListView selection — visual/interactive flow"
  - test: "SC-10c — BIND-06 duplicate-trigger soft-warn"
    expected: "Creating a second binding with the same trigger (e.g. Ctrl+Numpad7) as existing BindingA triggers a YN MsgBox warn modal; cancelling leaves the on-disk config unchanged (in-memory EditModel is committed per WR-01R candidate-then-commit + iter-2 D-13 sequencing); accepting saves both bindings (newer wins precedence per D-13)"
    why_human: "Requires verifying MsgBox renders correctly + observing on-disk config state across cancel vs. save decisions"
  - test: "SC-10d — STEP-01 + STEP-02 step builder + enable/disable"
    expected: "Add / Insert / Delete / Move-up / Move-down step buttons reorder StepLV rows correctly; row-prefix Checked checkbox toggles step[\"enabled\"] between 1 and 0 (CR-02 ItemCheck wire); saving + reopening preserves the disabled state; runtime trigger of the binding skips disabled steps without firing them; SC-10d step 6 specifically requires verifying winmouse.config.json contains `\"enabled\": false` (cJson serialization of Integer 0) for the disabled step"
    why_human: "Requires real numpad trigger + real injected click observable in target application + JSON inspection on disk"
  - test: "SC-10e — Capture-button auto-fill (two-stage region capture per CR-01 fix)"
    expected: "With a click step focused, pressing Capture + Ctrl+Shift+NumpadDot fills X/Y from cursor position into the focused field. For an image step's region.w / region.h: focus region.x first + Capture top-left corner; then focus region.w (or h) + Capture bottom-right corner; W/H now hold extents (max(1, cx-rx), max(1, cy-ry)) NOT absolute screen coords. The Phase-5 capture key (Ctrl+Shift+NumpadDot) is restored on capture-complete so the global capture-to-clipboard hotkey still works after editor capture completes"
    why_human: "New two-stage capture UX flow introduced by CR-01 fix needs real mouse + screen confirmation; capture-key swap race only observable on running .exe"
  - test: "SC-10f — STEP-03 dry-run + panic [HIGH PRIORITY — SAFE-01 panic latency ≤50 ms]"
    expected: "Dry-run button executes the binding's step sequence from the editor (NOT via hotkey); per-step UI feedback via SetStepRowStatus (running / aborted / skipped indicators); failed step row shows reason; panic key (Pause OR Ctrl+Break) aborts mid-sequence with worker-side cleanup (ReleaseHeldModifiers); abort latency ≤50 ms (SAFE-01 panic invariant). A FAIL here BLOCKS shipping Phase 6"
    why_human: "Real-time abort latency cannot be measured statically; requires panic key + real keyboard + worker observation under load"
  - test: "SC-10g — UI-01 tray running indicator + aborted + hooks-lost (incl. CR-03 real-trigger step-row X highlight + WR-03 3s hooks-lost modal)"
    expected: "Tray icon visibly changes between Armed (default) ↔ Running (during sequence) ↔ Aborted (after panic or step failure) ↔ HooksLost (after ~3s of unrecovered hook re-arm failure, per WR-03 1Hz tick increment). With editor open on a binding that has an image step pointing to a missing image, triggering it via real hotkey (NOT dry-run) highlights the failed step row red + writes status bar 'Step N failed: <reason>' (CR-03 real-trigger path). After 3 seconds of HooksLost, a modal 'Global hooks could not be re-armed' fires (WR-03 streak threshold reachable)"
    why_human: "Visual icon distinctness, modal timing, real-trigger failure path all require running .exe on real hardware"
  - test: "SC-10h — Window position + DPI sanity"
    expected: "Resize + move the window; close; relaunch — window restores to last position+size (ui.window persistence via MainGui_OnClose write + OpenMainGui read). Multi-monitor / off-screen restore falls back to Center via SysGet(76..79) virtual-desktop clamp (Pitfall 3). DPI scaling: window renders cleanly on a non-100% DPI display (target LTSB image is typically 100% but operator should confirm); pixel coordinates captured + replayed under same DPI context"
    why_human: "ui.window persistence across launches requires file-system + window manager + DPI environment; only observable on running .exe + reboot/reopen cycle"
overrides: []
---

# Phase 6: Tray + Bindings-Management UI Verification Report

**Phase Goal:** Build the tray and bindings-management UI last, as a pure consumer of the stable model (Phase 1), engine (Phase 4), and image-click (Phase 5) — so UI-thread logic can never leak into the hook/worker contracts.

**Verified:** 2026-05-23
**Status:** human_needed
**Re-verification:** No — initial verification

---

## Automated Verification

| Check | Command | Result | Status |
|-------|---------|--------|--------|
| Foundation gate | `bash scripts/check-foundation.sh; echo $?` | exit 0; 59 PASS, 0 RED, 0 FAIL | ✓ PASS |
| Spike gate | `bash scripts/check-spike.sh; echo $?` | exit 0 | ✓ PASS |
| Phase-1 byte freeze | `sed -n '1,295p' src/WinMouse.ahk \| md5sum` | `9268f2bf9db99dc28534cb4b6dc83a7d` (matches) | ✓ PRESERVED |
| Phase-6 static checks 47-59 | `grep -cE '^[[:space:]]*PASS[[:space:]]+(4[7-9]\|5[0-9])\.' /tmp/gate-foundation.out` | 13 | ✓ ALL PASS |
| `lib/cJson.ahk` md5 | `md5sum lib/cJson.ahk` | `8cc5d06634fc61ce44d392b18aa851e8` | ✓ FROZEN (Plan 01-01) |
| `lib/FindText.ahk` md5 | `md5sum lib/FindText.ahk` | `1ae0054b50a11cc9c0e5e939dab6a21c` | ✓ FROZEN (Plan 05-01) |
| `build.bat` md5 | `md5sum build.bat` | `3836ee1a8fd2e8b54dcffc611c2906a5` | ✓ FROZEN (Plan 01-02) |
| `#Include` count | `grep -cE '^#Include' src/WinMouse.ahk` | 2 (cJson + FindText) | ✓ FROZEN (D-29/D-30) |
| Active `p6red()` calls | `grep -cE '^p6red\(\)' scripts/check-foundation.sh` | 0 | ✓ REMOVED (Plan 06-03) |
| `p6_red=0` declaration | `grep -cE '^p6_red=0' scripts/check-foundation.sh` | 0 | ✓ REMOVED (Plan 06-03) |
| All 4 .ico files valid | `file icons/*.ico` | 4× "MS Windows icon resource - 1 icon, 16x16, 2 colors" | ✓ VALID Win32 |
| SC-10 subsections | `grep -cE '^### SC-10[a-h]' docs/PHASE2-TEST-PROTOCOL.md` | 8 (a-h) | ✓ PRESENT |
| Phase-6 RESULTS TEMPLATE | `grep -cE 'Phase-6 Overall:' docs/PHASE2-TEST-PROTOCOL.md` | 1 | ✓ PRESENT |

All 59 static checks across Phase 0/1/2/2.1/3/4/5/6 are MANDATORY MUST-PASS — no wave-deferral remains for any phase. This is the LAST finalize wave of v1.

---

## Must-Have Coverage (M1-M19)

Phase 6 spans three plans (06-01 substrate + 06-02 source + 06-03 finalize). The 19 must-haves consolidated from PLAN frontmatter cover the gate substrate, the AHK source surface, and the finalize closure.

| #   | Must-Have | Status | Evidence |
|-----|-----------|--------|----------|
| M1  | scripts/check-foundation.sh extended IN PLACE with 13 Phase-6 checks 47-59 (substrate via p6_red EXPECTED-RED counter, then flipped to MUST-PASS at finalize) | ✓ VERIFIED | 59 PASS / 0 RED / 0 FAIL; checks 47-59 all show literal PASS in gate output; p6_red counter + p6red() helper REMOVED (Plan 06-03 finalize) |
| M2  | Phase-1 byte-freeze md5 `9268f2bf9db99dc28534cb4b6dc83a7d` preserved; Phase-2/2.1/3/4/5 checks 12-46 BYTE-IDENTICAL and still PASS; check-spike.sh exits 0 | ✓ VERIFIED | md5 of `src/WinMouse.ahk` lines 1-295 matches; checks 12-46 all PASS; spike gate exits 0 |
| M3  | docs/PHASE2-TEST-PROTOCOL.md extended IN PLACE with SC-10 section (sub-sections a-h) + SC-10 RESULTS TEMPLATE block; SC-1..SC-9 byte-stable | ✓ VERIFIED | 8 SC-10[a-h] subsection headings present; 8 RESULTS TEMPLATE rows at lines 1449-1456; SC-1..SC-9 byte-stable per Plan 06-01 SUMMARY md5 `9136ff382ffc8880ad6f7e1790e24b71` |
| M4  | src/WinMouse.ahk gains 4× `;@Ahk2Exe-AddResource` + 1× `;@Ahk2Exe-SetMainIcon` directives BELOW Phase-1 byte-frozen region | ✓ VERIFIED | Lines 328-332 of src/WinMouse.ahk; all 5 directives present BELOW byte-frozen region (line 295) |
| M5  | build.bat + lib/cJson.ahk + lib/FindText.ahk UNCHANGED | ✓ VERIFIED | All 3 md5s match Plan 01-01/01-02/05-01 frozen values |
| M6  | Phase-2 hook handlers (TriggerHandler/TriggerUpHandler/PanicHandler) + Watchdog body BYTE-STABLE; Phase-3 chokepoint primitives BYTE-STABLE; Phase-4 dispatcher cluster BYTE-STABLE; Phase-5 region BYTE-STABLE | ✓ VERIFIED | check 17/25/30 (Phase-2), 26-30 (Phase-3), 46 (Phase-4), 38-45 (Phase-5) all PASS; Phase-5 D-28 byte-stability honored |
| M7  | 4× placeholder Win32 .ico files at icons/winmouse-{armed,running,aborted,hookslost}.ico (valid 16x16 1-bpp; ICONDIR header 00 00 01 00) | ✓ VERIFIED | All 4 files 198 bytes; `file(1)` reports "MS Windows icon resource - 1 icon, 16x16, 2 colors"; md5s match Plan 06-01 SUMMARY |
| M8  | src/WinMouse.ahk gains Phase-6 region: MainGui + bindings ListView + editor + step ListView (Checked row-prefix) + tray menu + SetTrayState helper (4 branches) + event handlers + helpers + HooksLostMonitor + OnStepFailureMonitor + global UI Map | ✓ VERIFIED | `MainGui := Gui(` at line 1826; `BindingsLV` 5-col at 1831; `StepLV Checked` 3-col at 1863; tray menu Add×3 + Default + ClickCount at 1923-1930; `SetTrayState()` with 4 case branches at 1933-1948; `HooksLostMonitor()` + `SetTimer ... 1000` at 1956+1996; `OnStepFailureMonitor()` + `SetTimer ... 500` at 2013+2027; `RecordStepFailure` at 2034; global UI Map referenced throughout |
| M9  | ValidateStep gains additive Integer-Boolean probe: `step.Has("enabled")` + `is Integer && (e == 0 \|\| e == 1)` + `throw ValueError(...'enabled'...)` BEFORE existing `switch t {` | ✓ VERIFIED | Lines 652-656 of src/WinMouse.ahk; probe lands at line 652, `switch t {` at line 658; uses `is Integer` (NOT `is Boolean`) per RESEARCH Pitfall 1 |
| M10 | WorkerTick gains additive enabled-skip line: `if (step.Has("enabled") && step["enabled"] == 0) continue` at TOP of for-loop body, ABOVE D-12 abort gate | ✓ VERIFIED | Line 1073 of src/WinMouse.ahk; lands ABOVE the D-12 `if (State.Abort) { break }` at line 1122 (inside try block, see Rule-2 deviation below); check 54 line ordering PASS |
| M11 | ui.window READ lands in Phase-6 region OpenMainGui handler (NOT inside byte-frozen LoadConfig body) | ✓ VERIFIED | `data["ui"]["window"]` read with defensive Map + Has + is Integer guards in OpenMainGui (Phase-6 region); LoadConfig body in lines 1-295 byte-frozen region UNTOUCHED |
| M12 | ui.window WRITE lands in Phase-6 region MainGui_OnClose handler (NOT inside byte-frozen SaveConfig body); `MainGui.GetPos &gx, &gy, &gw, &gh` writes into `Cfg["ui"]["window"]` then calls SaveConfig transitively | ✓ VERIFIED | `MainGui_OnClose` registered at line 1827; `EnsureCfgUI()` helper at 2126; write site at lines 2590-2628 in close handler; SaveConfig body in byte-frozen region UNTOUCHED |
| M13 | NO new `State.*` field (D-24 invariant) — UI state lives in a Gui-scoped global UI Map | ✓ VERIFIED | Plan 06-02 SUMMARY confirms "State global : 1 line, content unchanged"; iter-3 REVIEW confirms "No new State fields" |
| M14 | NO new `#Include` (count stays 2: cJson + FindText) | ✓ VERIFIED | `grep -cE '^#Include'` returns 2; lines 133 + 348 |
| M15 | OnStepFailureMonitor (500 ms SetTimer) + RecordStepFailure helper + UI.LastFailure* side-channel (Idx/Reason/BindingName) per D-16 + D-31 | ✓ VERIFIED | `OnStepFailureMonitor()` at 2013; `SetTimer OnStepFailureMonitor, 500` at 2027; `RecordStepFailure(idx, reason, bindingName)` at 2034; UI.LastFailureIdx/Reason/BindingName dot-form documented + bracket-form accessed via UI Map |
| M16 | HooksLostMonitor 1 Hz SetTimer + OnHooksStateChange + ShowHooksLostModal (SEPARATE from Phase-2 Watchdog body) | ✓ VERIFIED | `HooksLostMonitor()` at 1956; `SetTimer HooksLostMonitor, 1000` at 1996; `OnHooksStateChange` callback fires SetTrayState; Phase-2 Watchdog body BYTE-STABLE per check 30 PASS |
| M17 | OnCaptureClick + CaptureCoordEditorMode wrapper (D-09 + Open Q1 / A9 Option (c)): tear down Phase-5 capture-key + install editor-mode wrapper with "I1" sentinel + UI.PendingCapture + restore via RegisterCaptureKey() | ✓ VERIFIED | `OnCaptureClick` at 2508; `Hotkey "$^+NumpadDot", CaptureCoordEditorMode, "I1"` at 2513; `Hotkey "$^+NumpadDel", CaptureCoordEditorMode, "I1"` at 2514; `CaptureCoordEditorMode` at 2517; `RegisterCaptureKey()` restore at 2524; UI["PendingCapture"] state machine at 2510+2525 |
| M18 | All 13 Phase-6 static checks 47-59 PASS as MANDATORY (not EXPECTED-RED) — p6_red mechanism + helper + banner + footer REMOVED entirely at Plan 06-03 finalize | ✓ VERIFIED | Foundation gate exit 0 with 59/59 PASS; `grep -cE '^p6red\(\)' scripts/check-foundation.sh` = 0; `grep -cE '^p6_red=0' scripts/check-foundation.sh` = 0; only historical comment references remain |
| M19 | Off-tree negative-test fixtures (F1-F8 + F13 required, F9-F12 discretionary) prove each Phase-6 check load-bearing in bad direction; canonical src/WinMouse.ahk byte-stable across fixture lifecycle; check 50 anchor tightening applied (Rule 1) | ✓ VERIFIED | Per Plan 06-03 SUMMARY: 13 fixtures executed; F3 surfaced false-positive PASS in check 50 → Rule-1 anchor tightening applied (drop vestigial 2nd regex alternative); all 13 fixtures confirmed load-bearing post-fix; all fixtures cleaned from /tmp; canonical src/WinMouse.ahk byte-stable through full lifecycle |

**Score: 19/19 must-haves VERIFIED**

---

## Requirement Traceability (BIND-01..07 + STEP-01..03 + UI-01)

| Requirement | Source Plan | Description | Status (static) | Status (behavioral) | Evidence |
|-------------|-------------|-------------|----------------|---------------------|----------|
| BIND-01 | 06-02 / 06-03 | View list of bindings (trigger combo, name, step count) | ✓ SATISFIED | ? NEEDS HUMAN (SC-10a) | BindingsLV 5-col `#/Trigger/Name/Steps/Enabled` at line 1831 (check 47 PASS); PopulateBindingsLV at 2159 |
| BIND-02 | 06-02 / 06-03 | Add a new binding | ✓ SATISFIED | ? NEEDS HUMAN (SC-10b) | OnAddNewClick at 2273; CommitEditModelToCfg at 2143; OnSaveClick candidate-then-commit at 2316 |
| BIND-03 | 06-02 / 06-03 | Edit an existing binding | ✓ SATISFIED | ? NEEDS HUMAN (SC-10b) | OnEditClick at 2286; OnBindingDoubleClick at 2241; CommitEditModelToCfg index-replace |
| BIND-04 | 06-02 / 06-03 | Delete a binding | ✓ SATISFIED | ? NEEDS HUMAN (SC-10b) | OnDeleteClick at 2289; uses GetCfgBindings/HasCfgBindings polymorphic helpers |
| BIND-05 | 06-02 / 06-03 | Give each binding a name/label | ✓ SATISFIED | ? NEEDS HUMAN (SC-10b) | NameEdit control + EditModel["name"] persistence; CommitEditModelToCfg |
| BIND-06 | 06-02 / 06-03 | Warn/reject duplicate-trigger binding | ✓ SATISFIED | ? NEEDS HUMAN (SC-10c) | HasDuplicateTrigger at 2052; OnSaveClick soft-warn YN MsgBox at 2373-2376 (D-13) |
| BIND-07 | 06-02 / 06-03 | Tray + popup window | ✓ SATISFIED | ? NEEDS HUMAN (SC-10a) | MainGui constructor at 1826; OpenMainGui; A_TrayMenu wiring at 1923-1930; MainGui_OnClose hide-not-destroy (Pitfall 7) |
| STEP-01 | 06-02 / 06-03 | Step builder (add/insert/delete/move-up/move-down) | ✓ SATISFIED | ? NEEDS HUMAN (SC-10d) | 5 step buttons + handlers OnStepInsertClick/OnStepDeleteClick/OnStepMoveUpClick/OnStepMoveDnClick/OnApplyStepClick at 2784-2840; StepLV row manipulation |
| STEP-02 | 06-02 / 06-03 | Enable/disable individual steps (disabled skipped at runtime) | ✓ SATISFIED | ? NEEDS HUMAN (SC-10d) | StepLV row-prefix Checked option at 1863 (check 50 PASS); ItemCheck handler (CR-02 fix) at 1873 + OnStepItemCheck at 2728-2740; ValidateStep Integer-Boolean probe at 652-656 (check 53 PASS); WorkerTick enabled-skip line at 1073-1074 (check 54 PASS); OnDryRunClick enabled-skip at 2470 |
| STEP-03 | 06-02 / 06-03 | Dry-run from editor without firing hotkey | ✓ SATISFIED | ? NEEDS HUMAN (SC-10f — HIGH PRIORITY) | OnDryRunClick at 2436; mirrors WorkerTick envelope; per-step UI feedback via SetStepRowStatus; State.Running closure; RecordStepFailure on exception; ReleaseHeldModifiers in finally; panic respected via State.Abort poll |
| UI-01 | 06-02 / 06-03 | Tray icon/tooltip indicates running sequence | ✓ SATISFIED | ? NEEDS HUMAN (SC-10g) | SetTrayState helper at 1933-1948 with 4 case branches (Armed/Running/Aborted/HooksLost) + 4 TraySetIcon negative-N calls (-10/-11/-12/-13) referencing embedded Ahk2Exe resources; A_IconTip updates; CR-03 real-trigger failure path wraps DispatchStep with try/catch + State.Abort flip detector |

**11 requirements statically satisfied; behavioral validation (SC-10 a-h) required for shipping bar.**

REQUIREMENTS.md traceability table already marks all 11 as `Complete` (per `gsd-tools requirements mark-complete` from Plan 06-03 transition).

---

## Locked Invariants Preserved

| Invariant | Verification | Status |
|-----------|--------------|--------|
| Phase-1 region (lines 1-295) md5 `9268f2bf9db99dc28534cb4b6dc83a7d` | `sed -n '1,295p' src/WinMouse.ahk \| md5sum` | ✓ PRESERVED |
| Phase-1 byte-frozen LoadConfig + SaveConfig bodies | ui.window persistence implemented in Phase-6 helpers per D-32 LOCKED (OpenMainGui read + MainGui_OnClose write) — NOT inside the byte-frozen bodies | ✓ HONORED |
| Phase-2 hook handler bodies + Watchdog body | check 17 + 25 + 30 PASS; HooksLostMonitor is a SEPARATE 1 Hz SetTimer (D-21 + RESEARCH §Pattern 4) — Watchdog body BYTE-STABLE | ✓ PRESERVED |
| Phase-2.1 ClassifyAndValidate + universal anti-clobber surface | check 21-25 PASS; OnSaveClick invokes ClassifyAndValidate over candidate Array (WR-01R fix) | ✓ PRESERVED |
| Phase-3 chokepoint primitives (Inject*) + ReleaseHeldModifiers | checks 26-30 PASS; Phase 6 calls but never modifies; ReleaseHeldModifiers_Stub() called in OnDryRunClick finally + WorkerTick finally | ✓ PRESERVED |
| Phase-4 dispatcher cluster (DispatchStep/DispatchClick/DispatchWait/MouseBtnName) | check 46 PASS; check 35 State.Abort↔DispatchStep adjacency preserved via CR-03 try-block-internal abort gate | ✓ PRESERVED |
| Phase-5 region (DispatchImage/ValidateImageFields/CaptureCoord/RegisterCaptureKey/ReportStepFailure/FormatFailurePayload) | checks 38-45 PASS; M12 Phase-5 ReportStepFailure body BYTE-STABLE; OnCaptureClick wraps via tear-down + restore (D-09 + A9 Option (c)) | ✓ PRESERVED |
| `lib/cJson.ahk` md5 `8cc5d06634fc61ce44d392b18aa851e8` | md5sum match | ✓ FROZEN |
| `lib/FindText.ahk` md5 `1ae0054b50a11cc9c0e5e939dab6a21c` | md5sum match (Plan 05-01 frozen at FindText v9.1) | ✓ FROZEN |
| `build.bat` md5 `3836ee1a8fd2e8b54dcffc611c2906a5` | md5sum match | ✓ FROZEN |
| `#Include` count = 2 (cJson + FindText) | `grep -cE '^#Include'` returns 2 | ✓ FROZEN (D-29/D-30) |
| NO new `State.*` field (D-24) | iter-3 REVIEW confirms; UI Map is the Gui-scoped state container | ✓ HONORED |
| Single-flight gate (State.Running) | OnSaveClick + OnReloadConfig + OnDryRunClick all guard on `if (State.Running)` at function entry | ✓ HONORED |
| WorkerTick envelope byte-stability (check 58) | try/finally + State.Running + State.Abort + ReleaseHeldModifiers_Stub + DispatchStep + for-loop idx, step all present and intact | ✓ HONORED (Rule-2 broadening documented below) |

---

## Code Review Resolution (3 iterations; status: clean)

Per `.planning/phases/06-ui/06-REVIEW.md` (iter-3):

| ID      | Severity | Status   | Resolution |
|---------|----------|----------|------------|
| CR-01 | Critical | Resolved | Two-stage region capture (focus region.x/y + Capture top-left; then focus region.w/h + Capture bottom-right; W/H = max(1, cx-rx), max(1, cy-ry) extents). Iter-1 commit `94cf321` |
| CR-02 | Critical | Resolved | StepLV.OnEvent("ItemCheck", OnStepItemCheck) wiring; OnStepItemCheck writes `step["enabled"] := (checked + 0 != 0) ? 1 : 0` (cJson Integer-Boolean). Iter-1 commit `cbd1bfa` |
| CR-03 | Critical | Resolved | try/catch around DispatchStep + preAbort State.Abort flip detector in WorkerTick; calls RecordStepFailure from real-trigger path. Iter-1 commit `b2bff7a`. **Rule-2 deviation** — see below |
| WR-01R | Warning | Resolved | OnSaveClick refactored to candidate-then-commit (build local candidate Array, validate, then commit via CommitEditModelToCfg). Iter-2 commit `617bc1f`. iter-3 verified Cfg NOT mutated before validation gate |
| WR-02 | Warning | Resolved | GetCfgBindings/HasCfgBindings/EnsureCfgUI Map-vs-Object polymorphic helpers; Cfg dot-access removed throughout Phase-6 region. Iter-1 commit `d87f8e2` |
| WR-03 | Warning | Resolved | UI.HooksLostStreak increment moved into HooksLostMonitor (1 Hz tick) so the 3-failure modal threshold is reachable. Iter-2 commit `352f833` |
| WR-04 | Warning | Resolved | MainGui_OnClose validates UI.EditModel BEFORE auto-save; surfaces save errors via A_IconTip + off-thread MsgBox. Iter-1 commit `d87f8e2` |
| WR-05 | Warning | Resolved | OnReloadConfig clean-slate reset of UI.EditModel/CurrentBinding/SelectedStep/Dirty + StepLV.Delete. Iter-2 commit `d25a551` |
| IN-01R | Info | Deferred (v2 polish) | OnExitWinMouse does not mirror WR-04 close-path improvements (no validation, no ui.window write); explicitly out of scope per re-review brief |
| IN-02R | Info | Deferred (v2 polish) | AnyStepEnabled doubly-negated condition; non-Map case unreachable in practice (ValidateStep rejects at load); explicitly out of scope per re-review brief |

**Status: clean** (0 Critical, 0 Warning open; 2 Info deferred to v2 polish).

All 8 fixes verified post-commit: foundation gate exit 0 (59 PASS), spike gate exit 0, Phase-1 md5 preserved on every commit (d87f8e2, 94cf321, cbd1bfa, b2bff7a, 352f833, d25a551, 617bc1f).

---

## Rule-2 Deviations from Locked Decisions

### CR-03 broadens D-26 narrow exemption

**Decision broadened:** D-26 (Phase 6 CONTEXT.md) originally locks the WorkerTick for-loop body addition to "ONE line (the `enabled` skip)".

**Broadening applied:** The CR-03 fix adds a try/catch around `DispatchStep(step, idx)` AND a `preAbort` / post-call State.Abort flip detector to invoke `RecordStepFailure` from real triggers (image-step failures via Phase-5 DispatchImage do NOT throw; they call ReportStepFailure + set State.Abort directly — the flip detector is the only way to surface to the editor side-channel WITHOUT modifying the Phase-5 byte-stable `ReportStepFailure` body, which is M12-locked).

**Why acceptable:**
- Phase-5 region BYTE-STABLE (no edits below line 1726; checks 38-45 PASS)
- check 35 State.Abort↔DispatchStep adjacency PRESERVED because `if (State.Abort) { break }` lives INSIDE the try block immediately before `DispatchStep(step, idx)` (lines 1122-1123); awk-anchor walks back over blanks/comments only and lands on the `if (State.Abort)` line
- check 58 WorkerTick envelope token set UNCHANGED (try/finally + State.Running + State.Abort + ReleaseHeldModifiers_Stub + DispatchStep + for idx, step all present)
- Documented in REVIEW-FIX.md "Notable Rule Deviations" section + extensively commented in src/WinMouse.ahk:1091-1119

**Operator UAT to confirm:** SC-10g (real-trigger image-step failure with editor open + failed step row red + status bar message).

### Phase-5 FindText library version (carried forward from Phase 5)

Per Phase 5 SUMMARYs, lib/FindText.ahk was frozen at v9.1 (not v9.7 as the original CLAUDE.md guidance recommended). This is a Phase-5 Rule-2 deviation carried forward; Phase 6 does NOT modify FindText.ahk (md5 `1ae0054b50a11cc9c0e5e939dab6a21c` preserved). No Phase-6 surface depends on v9.7-specific features.

---

## Data-Flow Trace (Level 4)

| Artifact | Data Variable | Source | Produces Real Data | Status |
|----------|---------------|--------|--------------------|--------|
| BindingsLV (5-col ListView) | `Cfg["bindings"]` | LoadConfig (Phase-1) + CommitEditModelToCfg (Phase-6) | Yes — populated via PopulateBindingsLV(); reads GetCfgBindings(); ComputeTriggerString per row | ✓ FLOWING |
| StepLV (3-col Checked ListView) | `UI["EditModel"]["steps"]` | Edit handlers (OnBindingDoubleClick / OnAddNewClick / OnEditClick); CommitEditModelToCfg flushes to Cfg on Save | Yes — populated via PopulateStepLV(); FormatStepSummary per row; row-prefix Checked state from step["enabled"] | ✓ FLOWING |
| Tray icon | TraySetIcon negative resource IDs (-10/-11/-12/-13) | Ahk2Exe-AddResource directives (compile-time embedding); SetTrayState helper consumes via A_ScriptFullPath, -N, true | Yes — 4 .ico files exist as valid Win32 resources; SetTrayState 4 case branches; runtime depends on Ahk2Exe build with .ico files present | ⚠️ FLOWING-ON-BUILD (requires Ahk2Exe compile to embed; placeholder .ico files generated per D-33 LOCKED — confirmed on operator UAT SC-10g) |
| Failed step row highlight | `UI["LastFailureIdx"]` / `UI["LastFailureReason"]` / `UI["LastFailureBindingName"]` | RecordStepFailure (called from OnDryRunClick try/catch + WorkerTick CR-03 wrapper) | Yes — OnStepFailureMonitor polls every 500 ms; clears LastFailureIdx after handling (fires once per failure) | ✓ FLOWING |
| HooksLost tray surface | `State.HooksLost` (Phase-2 Watchdog writes) | HooksLostMonitor 1 Hz polls State; OnHooksStateChange swaps SetTrayState; WR-03 streak increment on every tick | Yes — Watchdog body BYTE-STABLE writes; HooksLostMonitor reads; 3s threshold reachable per WR-03 fix | ✓ FLOWING |
| ui.window position persistence | `Cfg["ui"]["window"]` (x/y/w/h) | MainGui_OnClose writes; OpenMainGui reads | Yes — Phase-6 helpers EnsureCfgUI() at write; defensive Map+Has+is Integer guards at read; SaveConfig persists to disk | ✓ FLOWING |

All dynamic-data artifacts have a real data source flowing through wiring; no HOLLOW or DISCONNECTED artifacts.

---

## Behavioral Spot-Checks

The project produces an AHK v2 source that compiles via `Ahk2Exe` on Windows; no runnable entry points exist on the Linux dev box (the verifier environment).

**Step 7b: SKIPPED (no runnable entry points on dev box; behavioral validation requires Win10 LTSB target operator)**

Static spot-checks that DO work on Linux:

| Behavior | Command | Result | Status |
|----------|---------|--------|--------|
| Foundation static gate exits 0 | `bash scripts/check-foundation.sh; echo $?` | 0 | ✓ PASS |
| Spike gate exits 0 | `bash scripts/check-spike.sh; echo $?` | 0 | ✓ PASS |
| All 4 .ico files are valid Win32 icons | `file icons/*.ico` | 4× "MS Windows icon resource" | ✓ PASS |
| Phase-1 md5 preserved | `sed -n '1,295p' src/WinMouse.ahk \| md5sum` | `9268f2bf9db99dc28534cb4b6dc83a7d` | ✓ PASS |

---

## Anti-Patterns Found

| File | Line | Pattern | Severity | Impact |
|------|------|---------|----------|--------|
| src/WinMouse.ahk:2179 | doubly-negated `if !(s is Map && s.Has("enabled") && s["enabled"] == 0) return true` | ℹ️ Info (IN-02R) | None | Non-Map case unreachable in practice (ValidateStep rejects at load); explicitly deferred to v2 polish per re-review brief |
| src/WinMouse.ahk:2421-2433 | OnExitWinMouse bare `try SaveConfig(CfgPath)` swallows errors; no ui.window write | ℹ️ Info (IN-01R) | Low | Inconsistency between close-button (validates + writes ui.window) and tray-Exit (does neither); deferred to v2 polish per re-review brief |

No blocker-tier anti-patterns. All 12 helper bodies have ≥3 lines of concrete AHK v2 (Plan 06-02 SUMMARY "Known Stubs: None").

---

## Human Verification Required

Per project precedent (Phase 0-5 all closed with `human_needed` for SC-X operator UAT on the Win10 1607 LTSB target), Phase 6 cannot statically prove visual/real-time/external-service behavior. The eight SC-10 operator UAT items are listed in the frontmatter `human_verification` block and detailed below:

### 1. SC-10a — BIND-07 tray + window open/close

**Test:** Build WinMouse.exe; verify tray icon appears (Armed); left-click toggles window; X hides not destroys; ≥3 toggle cycles; right-click shows Open WinMouse / Reload Config / Exit
**Expected:** Window 5-col bindings ListView opens cleanly; tray persists across hide
**Why human:** Visual confirmation of tray + Pitfall 7 hide-not-destroy

### 2. SC-10b — BIND-01..05 CRUD

**Test:** Add New → fill trigger + name + click step → Save → verify ListView refresh + winmouse.config.json mtime change; Edit existing; Delete; lazy-write timing
**Expected:** CRUD flow + atomic file save
**Why human:** Real-time UI interaction + file mtime observation

### 3. SC-10c — BIND-06 duplicate-trigger soft-warn

**Test:** Create second binding with same trigger as existing; verify YN MsgBox; cancel leaves on-disk config unchanged
**Expected:** Soft-warn modal renders correctly
**Why human:** MsgBox rendering + on-disk state observation

### 4. SC-10d — STEP-01 + STEP-02 step builder + enable/disable

**Test:** Add/insert/delete/move steps; toggle Checked row-prefix; Save + reopen; verify winmouse.config.json contains `"enabled": false` for disabled step; runtime trigger skips disabled step
**Expected:** All 5 step buttons work; checkbox round-trips via cJson Integer-Boolean; runtime skip works
**Why human:** Real numpad trigger + real injected click + JSON inspection

### 5. SC-10e — Capture-button two-stage region capture (CR-01 fix)

**Test:** Click step capture (single-stage X/Y); image step region capture (two-stage: focus region.x + capture top-left; focus region.w + capture bottom-right); verify W/H are EXTENTS not absolute coords; Phase-5 global capture-key restored
**Expected:** New two-stage UX flow per CR-01 fix
**Why human:** New UX needs real mouse + screen + capture-key swap-race confirmation

### 6. SC-10f — STEP-03 dry-run + panic [HIGH PRIORITY — SAFE-01 ≤50 ms]

**Test:** Dry-run binding from editor (not via hotkey); panic mid-sequence; verify abort latency ≤50 ms + worker cleanup + ReleaseHeldModifiers
**Expected:** Dry-run executes same code path as real trigger (D-10); panic respected
**Why human:** Real-time abort latency unmeasurable statically. FAIL HERE BLOCKS SHIPPING

### 7. SC-10g — UI-01 tray running + aborted + hooks-lost (incl. CR-03 + WR-03 fixes)

**Test:** Trigger running binding; observe tray icon transitions Armed → Running → Aborted/HooksLost. Verify failed step row red highlight on real-trigger image-step failure with editor open (CR-03 path). Verify 3s hooks-lost modal fires (WR-03 streak threshold)
**Expected:** Tray icon visibly changes per state; CR-03 real-trigger highlight works; WR-03 modal reachable
**Why human:** Visual icon distinctness + modal timing + real-trigger failure path

### 8. SC-10h — Window position + DPI sanity

**Test:** Move/resize window; close; relaunch; verify position restored. Multi-monitor / off-screen restore falls back to Center per Pitfall 3. DPI: confirm on target LTSB image (typically 100%)
**Expected:** ui.window persistence works; out-of-bounds clamp; DPI-pinned coords
**Why human:** File-system + window manager + DPI environment cycle

---

## Deviations from Plan

Per Plan 06-01 SUMMARY: "None - plan executed exactly as written."
Per Plan 06-02 SUMMARY: 4 Rule-1 static-gate alignment auto-fixes (BindingsLV/StepLV single-line declarations + `Checked` whitespace anchor + UI.LastFailureReason dot-form comment + ValidateStep ValueError single-line) — all preserve semantics; only whitespace changed.
Per Plan 06-03 SUMMARY: 1 Rule-1 anchor tightening of check 50 (drop vestigial 2nd regex alternative discovered by F3 fixture).
Per REVIEW-FIX (iter-1 + iter-2): 8 critical/warning fixes applied (CR-01..03 + WR-01..05) + 1 iter-2 refactor (WR-01R candidate-then-commit). 1 Rule-2 deviation (CR-03 broadens D-26).

All deviations explicitly documented in their SUMMARYs / REVIEW-FIX.md. No undocumented drift.

---

## Conclusion

**Phase 6 static contract: COMPLETE.**
- 59/59 static checks PASS (foundation + spike gates both exit 0)
- 19/19 must-haves VERIFIED
- 11/11 requirements (BIND-01..07 + STEP-01..03 + UI-01) statically satisfied
- All locked invariants (Phase-1 md5; Phase-2/2.1/3/4/5 byte-stability; lib + build freezes; D-24 no-new-State; D-29/D-30 #Include count) PRESERVED
- 8/8 critical+warning code-review findings RESOLVED (iter-3 status: clean; 2 Info deferred to v2 polish)
- 1 Rule-2 deviation (CR-03 broadens D-26 narrow exemption) DOCUMENTED and justifies preserving Phase-5 byte-stability while enabling real-trigger failure surfacing

**Behavioral contract: PENDING operator UAT.**
- 8 SC-10 a-h items require Win10 1607 LTSB target operator (mirrors Phase 0-5 `human_needed` precedent)
- SC-10f (panic latency ≤50 ms per SAFE-01) is the HIGH-PRIORITY behavioral gate — FAIL HERE BLOCKS SHIPPING
- SC-10g (UI-01 tray + CR-03 real-trigger step highlight + WR-03 hooks-lost modal) and SC-10d (STEP-02 enable/disable runtime skip) are the next-priority items

**Status: human_needed** — automated checks all GREEN; awaiting operator behavioral validation.

### v1 Milestone Status

After Phase 6 closes behaviorally, the v1 milestone (8 phases across Phase 0/1/2/2.1/3/4/5/6) reaches feature-complete:
- All 11 Phase-6 requirements statically delivered (REQUIREMENTS.md marks them Complete)
- All v1 requirements across Phase 0-6 covered by ROADMAP.md success criteria
- The autonomous static gate (`scripts/check-foundation.sh`) carries 59 MANDATORY checks across all 8 phases — no wave-deferral remains for ANY phase
- This is the LAST finalize wave of v1 (per Plan 06-03 + Plan 02-03 / 02.1-03 / 03-03 / 04-03 / 05-03 precedent)
- Behavioral SC-1..SC-10 (a-h) UAT on Win10 1607 LTSB target is the shipping bar; SC-10f and SC-10g are the highest-priority remaining items

---

_Verified: 2026-05-23_
_Verifier: Claude (gsd-verifier)_
