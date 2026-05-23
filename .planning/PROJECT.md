# WinMouse

## What This Is

WinMouse is a portable Windows background utility for QA / software-testing automation.
It lets a tester bind ordered sequences of mouse clicks, keystrokes, typed text,
image-based clicks, and timed delays to numpad-based hotkey combinations, then fire
them with one keypress while working inside any other application. It targets a
locked-down Windows 10 Enterprise 2016 LTSB machine and ships as a single
self-contained `.exe` with a config file beside it — no installer, no admin.

## Core Value

Trigger a reliable, pre-built input sequence with a single numpad hotkey while
another application is focused — with nothing to install and no admin rights.

## Requirements

### Validated

<!-- Shipped and confirmed valuable. -->

(None yet — ship to validate)

### Active

<!-- Current scope. Building toward these. All are hypotheses until shipped. -->

- [ ] User can bind a sequence to a per-binding modifier (Ctrl/Alt/Shift) + numpad-key combination
- [ ] User can bind a sequence to a per-binding modifier + regular-key combination (e.g. Ctrl+Alt+F): A–Z / F1–F24 / top-row 0–9 with ≥2 of Ctrl/Alt/Shift; numpad keys need ≥1 modifier; every trigger requires ≥1 modifier (no bare-key triggers); no Windows-key modifier
- [ ] Triggers fire while other applications are focused (global background operation)
- [ ] User can build/edit an ordered step sequence in a step-builder UI
- [ ] Step type: mouse click (left / right / double) at a captured screen coordinate
- [ ] User can capture a click position via on-screen hotkey (point at target, press capture key → records X,Y)
- [ ] Step type: type a text string
- [ ] Step type: press a key or key combo (e.g. Enter, Tab, Ctrl+S)
- [ ] Step type: wait / delay for a configurable number of milliseconds
- [ ] Step type: image-click — locate a user-supplied PNG on screen and click it
- [ ] Image-click fails the sequence immediately if the target image is not on screen (no false clicks)
- [ ] An image-click step can optionally wait (poll up to a configured timeout) for its target image to appear, then click; if it never appears it still fails immediately (no false click), and the panic key stays responsive during the wait
- [ ] A triggered binding runs its sequence exactly once per press
- [ ] A global panic key instantly aborts any running sequence
- [ ] System-tray app with a popup window to view, add, edit, and delete bindings
- [ ] Bindings persist to a config file stored beside the `.exe` and reload on startup
- [ ] Delivered as a single self-contained `.exe` (runtime bundled) + sidecar config file, no installer, runs as standard user

### Out of Scope

<!-- Explicit boundaries. Includes reasoning to prevent re-adding. -->

- Recording live mouse/keyboard actions — v1 builds steps manually for determinism; recording deferred to a later version
- Mouse move / click-and-drag / scroll-wheel steps — deferred to v2 to keep v1 focused
- Repeat-N-times / loop-until-stopped run modes — v1 runs once per press; repetition deferred
- Built-in screen-region snipping tool — v1 uses user-supplied PNG files; in-app capture deferred
- Arm/disarm master toggle — v1 relies on the panic key only
- Cross-platform (macOS / Linux) — target is Windows 10 Enterprise 2016 LTSB only
- Requiring admin / UAC elevation — must run as a standard user on a locked-down machine
- Installer or pre-installed framework dependency (.NET / Python) — must be portable, runtime bundled in the `.exe`
- Driving elevated / administrator windows — blocked by Windows UIPI for a standard-user (medium-integrity) process; the intended user-facing message is fixed verbatim in docs/PHASE0-FINDINGS.md; runtime detection + surfacing is deferred to a later phase (Phase 0 documents the constraint only)

## Context

- **Target OS:** Windows 10 Enterprise 2016 LTSB — an older long-term servicing branch
  (≈Windows 10 1607-era APIs); no guarantee of a modern .NET/Python runtime being present.
- **Use case:** QA / software testing — replaying deterministic interaction sequences
  against applications under test.
- **Locked-down corporate environment:** standard-user only, no software installs allowed;
  the whole tool must be copyable between machines and just run.
- **"Reliable" is a hard expectation for image-click:** a wrong click is worse than no
  click, so a missing target aborts the sequence rather than clicking somewhere else.
- **Numpad coexistence:** numpad triggers must not clobber normal numpad typing — the
  per-binding modifier requirement addresses this; NumLock-state handling is a known
  implementation concern for downstream phases.
- **Phase 0 status (2026-05-18):** Feasibility Spike automated/static work complete —
  spike AHK source, reproducible `build.bat`, static contract gate (10/10), operator
  test protocol, findings/Go-No-Go skeleton, and UIPI constraint all committed. The
  hard-gate proof (SC-1 unsigned-exe launch + SC-2 coordinate round-trip) is **pending
  an on-target run on the real Win10 1607 LTSB target** — tracked in
  `.planning/phases/00-feasibility-spike/00-HUMAN-UAT.md`. PKG-01 is NOT yet validated;
  the Go/No-Go decision stays "Pending" until the operator returns results.
- **Phase 1 status (2026-05-19):** Foundation delivered — `src/WinMouse.ahk`
  (verbatim Phase 0 DPI block first, `A_ScriptDir` config path, lazy load,
  corrupt-preserve), atomic `MoveFileExW` save with read-only loud-fail,
  evolved one-command `build.bat`, vendored cJson 2.1.0 Dist, static gate
  `scripts/check-foundation.sh` (11/11) + operator protocol. Code review clean
  (3 warnings fixed). Behavioral SC-1/SC-3/SC-4/SC-5 are **operator-pending** on
  the real Win10 1607 LTSB target — tracked in
  `.planning/phases/01-foundation/01-HUMAN-UAT.md`. PKG-02 and PKG-03 are NOT
  yet validated (static evidence complete; behavioral confirmation human_needed,
  same model as Phase 0).
- **Phase 3 status (2026-05-21):** Input Injection delivered — `src/WinMouse.ahk`
  Phase-3 region (5 `Inject*` primitives: `InjectKey`, `InjectChord`, `InjectText`,
  `InjectMouseMove`, `InjectMouseButton`); `SendMode "Input"` global + per-hotkey
  `"I1"` SendLevel/InputLevel on all 6 hook `Hotkey()` sites (sentinel-loop
  closure via AHK-native InputLevel rather than raw `dwExtraInfo` — locked
  decision); `State.HeldMods` + `ReleaseHeldModifiers()` for stuck-modifier
  safety on panic; `MouseMove` primary mouse path with commented
  `MOUSEEVENTF_VIRTUALDESK` `DllCall("SendInput",…)` fallback (operator-
  activatable if SC-7d fails on negative-X secondary monitor). Phase-1 byte
  freeze md5 `9268f2bf…` preserved; static gate finalized to 30 PASS, 0 RED,
  0 FAIL (Plan 03-03 flipped the wave-deferral mechanism and proved each check
  load-bearing via 5 off-tree negative fixtures; check 29 sanitize-then-grep
  bug found and repaired during fixture verification). Code review: 1 Critical
  pre-existing (`Cfg.bindings` dot-access on cJson Map — `for b in Cfg.bindings`
  crashes startup on non-empty config; recommended fix via /gsd-code-review-fix
  before SC-7a behavioral UAT), 6 Warnings, 5 Info. Behavioral SC-7 a-e is
  **operator-pending** on the real target — tracked in
  `.planning/phases/03-input-injection/03-HUMAN-UAT.md`. ACT-04 is NOT yet
  behaviorally validated (static evidence complete; same human_needed model as
  Phase 0/1/2/2.1).

## Constraints

- **Compatibility**: Runs on Windows 10 Enterprise 2016 LTSB as a standard user — no admin, no installer, no pre-installed runtime — because the deployment target is a locked-down corporate machine.
- **Tech stack**: Single portable `.exe` with the runtime bundled, plus one sidecar config file — because the whole tool is copied between machines and "just run."
- **Behavior**: Global low-level keyboard/mouse hooks so triggers and the panic key work while any other app is focused — because it must operate in the background during testing.
- **Reliability**: Image-template matching must be robust enough for QA use, and abort (not mis-click) when the target is absent — because false input corrupts test runs.
- **Performance**: Light enough background footprint to stay running continuously — because testers leave it armed all day.
- **UIPI / integrity boundary**: WinMouse runs as a standard user (medium integrity) and therefore cannot send synthetic input to elevated / administrator (high-integrity) windows — Windows silently drops the input (the call returns success but has no effect); the only bypass is signed UIAccess, which is unavailable to an unsigned standard-user portable exe, and elevation is excluded by the no-admin constraint. This is a permanent architectural product boundary, not a bug.

## Key Decisions

<!-- Decisions that constrain future work. Add throughout project lifecycle. -->

| Decision | Rationale | Outcome |
|----------|-----------|---------|
| Trigger = per-binding modifier (Ctrl/Alt/Shift) + numpad key | Maximum combination freedom; avoids clobbering normal numpad typing | — Pending |
| Triggers may also be modifier + regular key (e.g. Ctrl+Alt+F), not only numpad — TRIG-05, added 2026-05-19 (user scope decision during /gsd-autonomous; inserted Phase 2.1) | Numpad-only was too restrictive for QA workflows; user wants normal combos. Universal anti-clobber preserved: every trigger needs ≥1 modifier (numpad ≥1, general ≥2 of Ctrl/Alt/Shift), no Win key, matched combos swallowed. Trade-off accepted: general combos like Ctrl+Alt+F are swallowed globally so the app under test won't receive them while armed | — Pending (Phase 2.1) |
| Manual step builder; no live recording in v1 | Simpler and deterministic for QA; recording deferred | — Pending |
| Image-click uses user-supplied PNG; fail immediately on no-match | Reliability over convenience; no built-in snipper in v1 | — Pending |
| Single self-contained `.exe` + sidecar config, runtime bundled, no admin | Locked-down LTSB portability requirement | — Pending |
| Run once per trigger press; safety via global panic key only | Keeps v1 scope tight while staying safe | — Pending |
| Image-click supports an optional bounded wait-for-appearance (poll up to a per-step timeout, then click on first confident match, else fail-fast) | Common QA need (target renders after a variable delay); a bounded poll on the existing FindText search — NOT general conditional/branching logic; preserves the no-false-click reliability rule; zero/unset = current single-shot behavior | — Pending (added 2026-05-19, IMG-05, Phase 5; user scope decision during /gsd-autonomous) |
| Stack Go/No-Go (AHK v2 vs pure-Go fallback) | Phase 0 hard gate — prove an unsigned portable exe launches as a standard user AND coordinates round-trip ≤1px on the real Win10 1607 LTSB build-14393 target before any feature work | — Pending Phase 0 on-target operator test (records GO/NO-GO + escape path taken, dated, in docs/PHASE0-FINDINGS.md) |

## Evolution

This document evolves at phase transitions and milestone boundaries.

**After each phase transition** (via `/gsd-transition`):
1. Requirements invalidated? → Move to Out of Scope with reason
2. Requirements validated? → Move to Validated with phase reference
3. New requirements emerged? → Add to Active
4. Decisions to log? → Add to Key Decisions
5. "What This Is" still accurate? → Update if drifted

**After each milestone** (via `/gsd-complete-milestone`):
1. Full review of all sections
2. Core Value check — still the right priority?
3. Audit Out of Scope — reasons still valid?
4. Update Context with current state

---
*Last updated: 2026-05-23 — Phase 6 (UI) delivered — FINAL PHASE OF v1: MainGui (AHK v2 Gui) with bindings ListView (#/Trigger/Name/Steps/Enabled) + step ListView (row-prefix Checked + #/Type/Summary per RESEARCH ListView correction) + right-side editor panel; tray menu via A_TrayMenu (Open/Reload/Exit + left-click toggle); 4-state tray icon swap (Armed/Running/Aborted/HooksLost) via TraySetIcon A_ScriptFullPath, -N, true with 5 Ahk2Exe-AddResource directives + 4 placeholder .ico files; 26 Phase-6 helpers including 12 fully-implemented bodies (DeterminePendingCaptureField, WriteCapturedCoordToEditor with two-stage region capture, OnStepLVClick/Insert/Delete/MoveUp/MoveDn/Apply, CommitEditModelToCfg, FormatStepSummary, SetStepRowStatus, ComputeTriggerString); OnDryRunClick (single-flight + WorkerTick-inline + SetStepRowStatus per-step feedback + panic-abort); OnSaveClick (candidate-then-commit validation per WR-01R fix + atomic SaveConfig + tear-down/re-register hotkeys); OnCaptureClick (tear-down + restore wrapper preserving Phase-5 CaptureCoord byte-stable); HooksLostMonitor SetTimer (1 Hz polling State.HooksLost + 3-second-streak modal per WR-03 fix); OnStepFailureMonitor SetTimer (500 ms polling UI.LastFailureIdx) + RecordStepFailure side-channel called from real-trigger WorkerTick try/catch (CR-03 fix; Rule-2 broadening of D-26 documented; preserves Phase-5 ReportStepFailure body byte-stable per M12); ItemCheck event wired to step["enabled"] (CR-02 fix; cJson Integer-Boolean per RESEARCH); ValidateStep additive `step["enabled"] is Integer && (val == 0 || val == 1)` probe + WorkerTick `enabled` skip line at line 1074 ABOVE the D-12 State.Abort gate at line 1078; ui.window persistence in OpenMainGui + MainGui_OnClose (D-32 — NOT inside Phase-1 byte-frozen LoadConfig/SaveConfig); backward-compat additive schema (step.enabled + ui.window). Static gate finalized to 59/59 PASS across all 8 phases (0/1/2/2.1/3/4/5/6) — `p6_red` mechanism fully removed; F1-F8 + F13 + F9-F12 (13 total) off-tree fixtures load-bearing-proved; Rule-1 check 50 anchor tightening applied. Phase-1 md5 `9268f2bf...` frozen; Phase-2/3/4/5 byte-stable; build.bat/lib/cJson.ahk/lib/FindText.ahk/icons/ all untouched in Phase 6. Code review: 3-iteration --auto loop closed clean (3 Critical + 5 Warning iter-1 fixed + 1 Warning iter-2 fixed; 2 Info iter-1 + 2 Info iter-2 deferred to v2 polish). +948 net lines (1677→2625 in src/WinMouse.ahk). SC-10 a-h operator UAT pending (tracked, non-blocking). **v1 MILESTONE STATIC CONTRACT COMPLETE** — all 11 phase requirements satisfied; behavioral SC-1..SC-10 across all phases ready for end-to-end operator UAT on Win10 LTSB target. Prior: Phase 5 (Image-Click & Capture) delivered: `lib/FindText.ahk` vendored (Descolada FindTextDpi v9.1; user-approved substitution for v9.7+ unreachable mirrors; md5 `1ae0054b...` frozen via check 39); `ValidateImageFields` + `IsAbsolutePath` + image arm in ValidateStep/DispatchStep; `DispatchImage` with FindText call (`err1 := tol; err0 := -tol` dilation forward-compat); ambiguity guard via count-and-spatial-distance proxy with literal `0.05` margin (FindText v9.1 has no per-hit score field per RESEARCH Pitfall 2); nested wait-loop (outer 250 ms FindText poll + inner 10 ms Sleep chunks + `break 2`) honors SAFE-01 ≤50 ms abort latency; `CaptureCoord` + `RegisterCaptureKey` dual-family `$^+NumpadDot`/`NumpadDel` with `"I1"` sentinel + D-28 single-flight no-op; `ReportStepFailure` two-tier (A_IconTip Tier-1 always + `SetTimer(...,-1)` Tier-2 MsgBox suppressed via live `State.Abort` re-read at suppression-decision moment, per WR-01 fix). Static gate finalized to 46/46 PASS (checks 38-46 MUST-PASS; `p5_red` mechanism fully removed; F1-F6 off-tree fixtures load-bearing-proved). Phase-1 md5 `9268f2bf...` frozen; Phase-3 region byte-stable; Phase-4 dispatcher cluster byte-stable (check 46); WorkerTick narrow `for idx, step` exemption per D-24 carve-out. Code review: 0 Critical, 2 Warning auto-fixed (WR-01 was_aborted re-sample at decision point; WR-02 unreachable timeout branch removed); 4 Info deferred. SC-9 a-f operator UAT pending (tracked, non-blocking). Prior: Phase 4 (Sequence Engine) delivered: `ValidateStep` + `ValidateClickFields` load-time validators (D-16 step-shape rejection folded into Phase-2.1 `bad .=` aggregation), `DispatchStep`/`DispatchClick`/`DispatchWait`/`MouseBtnName` dispatcher cluster (D-08 two-call click, D-11 single InjectText, D-05/D-06 chunked-Sleep interruptible wait at 10 ms cadence), and `WorkerTick` body replaced with for-step loop (D-12 pre-step abort gate). Static gate finalized to 37/37 PASS (checks 31-37 MUST-PASS, `p4_red` mechanism fully removed per Plan 02-03 / 02.1-03 / 03-03 precedent, F1-F5 off-tree fixtures proved each load-bearing). Phase-1 md5 `9268f2bf...` frozen; Phase-3 region byte-stable; `build.bat`/`lib/cJson.ahk`/`#Include` count untouched. Code review: 0 Critical, 0 Warning, 4 Info (doc polish, deferred). SC-8 a-d operator UAT pending (tracked, non-blocking). Prior: Phase 3 (Input Injection) delivered: 5 `Inject*` primitives in `src/WinMouse.ahk`, per-hotkey `"I1"` sentinel loop closure, `State.HeldMods` + `ReleaseHeldModifiers`, `MouseMove` primary with commented `VIRTUALDESK` fallback; static gate finalized to 30/30 PASS; SC-7 a-e operator UAT pending. Prior: 2026-05-19 — Phase 1 + Phase 2 delivered (both human_needed operator-UAT tracked); added TRIG-05 (general-key triggers, inserted Phase 2.1) and earlier IMG-05 (Phase 5). Prior: 2026-05-18 after Phase 0 execution (PKG-01 SC-1/SC-2 pending operator verification)*
