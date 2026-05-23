# Roadmap: WinMouse

## Overview

WinMouse goes from "can an unsigned portable `.exe` even launch on the locked-down Win10 Enterprise 2016 LTSB target" to "a tester binds modifier+numpad hotkeys to deterministic input sequences — including reliable image-clicks — that fire while any other app is focused, with one panic key and nothing to install." The journey is dependency-driven, not feature-driven: a Phase 0 environmental spike gates the entire roadmap; the fast-hook threading spine is proven in isolation before anything hardens around it; the input injector is built as a leaf before the steps that depend on it; image-click is quarantined as its own high-risk phase behind a stable engine; and the UI comes last as a pure consumer of a stable model and engine.

## Phases

**Phase Numbering:**
- Integer phases (0, 1, 2, 3): Planned milestone work
- Decimal phases (2.1, 2.2): Urgent insertions (marked with INSERTED)

Decimal phases appear between their surrounding integers in numeric order.

- [ ] **Phase 0: Feasibility Spike** - Prove an unsigned portable `.exe` launches and coordinates round-trip on the real locked-down Win10 1607 LTSB target
- [ ] **Phase 1: Foundation** - Portable build pipeline, DPI bootstrap, atomic config store beside the `.exe`
- [ ] **Phase 2: Hook Engine** - Fast-hook trigger detection, NumLock-safe matching, run-once, global panic key
- [x] **Phase 2.1: General-Key Triggers** - INSERTED — extend the hook engine to also bind modifier+regular-key combos (Ctrl+Alt+F class); unify the ≥1-modifier anti-clobber rule (completed 2026-05-19)
- [ ] **Phase 3: Input Injection** - SendInput scancode keyboard / virtual-desktop mouse, feedback-loop guard proven
- [ ] **Phase 4: Sequence Engine** - Step execution (click/type/delay) with cooperative mid-sequence abort
- [ ] **Phase 5: Image-Click & Capture** - Template matching with strict threshold, abort-on-miss, optional bounded wait-for-appearance, coordinate capture, failure reporting
- [ ] **Phase 6: UI** - Tray, bindings CRUD window, step builder, dry-run, running indicator

## Phase Details

### Phase 0: Feasibility Spike
**Goal**: Confirm, on the real (or accurately cloned) locked-down Win10 Enterprise 2016 LTSB build-14393 image, that the chosen stack can launch and place coordinates correctly — before any feature work begins. This phase gates the entire roadmap.
**Depends on**: Nothing (first phase)
**Requirements**: PKG-01
**Success Criteria** (what must be TRUE):
  1. A hello-world AHK-compiled `.exe` (or the confirmed Go fallback) launches from a USB / Downloads path with Mark-of-the-Web intact, as a standard user with no admin, under the target's AppLocker / SmartScreen / AV
  2. The DPI-awareness API actually available on build 14393 is identified, and a `GetCursorPos` → `SendInput` round-trip lands on target at the display's real scaling using that API path
  3. The AHK-vs-Go Go/No-Go decision is recorded as a PROJECT.md key decision, with a documented escape path (MotW unblock, IT allow-rule, or signing) if the portable exe is blocked
  4. The UIPI boundary (cannot drive elevated/admin windows as a standard user) is documented as a permanent product constraint with the intended user-facing message
**Plans**: 2 plans

Plans:
- [x] 00-01-PLAN.md — Spike AHK source + reproducible build.bat + Wave-0 static contract-check script
- [x] 00-02-PLAN.md — On-target operator test protocol + findings/Go-No-Go skeleton + PROJECT.md UIPI/decision record

### Phase 1: Foundation
**Goal**: Establish the substrate every later phase sits on — a reproducible single-command portable build, DPI awareness declared at process startup before any coordinate/window call, and a config store that resolves beside the `.exe` and survives crashes and bad files.
**Depends on**: Phase 0
**Requirements**: PKG-02, PKG-03
**Success Criteria** (what must be TRUE):
  1. A one-command `build.bat` produces a single self-contained `.exe` (correct v2 base, no external dependency) that runs on the target with no installer and no preinstalled runtime
  2. DPI awareness is set at process startup (using the API path confirmed in Phase 0) before any window or coordinate API is called
  3. The tool reads and writes its config file resolved from the executable's own directory (never the working directory), so bindings persist when launched from USB, a shortcut, or the Run dialog
  4. A missing config file starts the tool cleanly with empty defaults; a corrupt config file is preserved (not overwritten) and the tool starts cleanly with a surfaced error instead of crashing
  5. Config writes are atomic (temp file + rename) and a read-only config location fails with a clear message rather than silently losing bindings
**Plans**: 3 plans

Plans:
- [x] 01-01-PLAN.md — Wave 0 substrate: vendor cJson.ahk 2.1.0 Dist + static gate + operator protocol
- [x] 01-02-PLAN.md — src/WinMouse.ahk DPI-first bootstrap + lazy LoadConfig/corrupt-preserve + evolved build.bat
- [x] 01-03-PLAN.md — atomic SaveConfig (MoveFileExW REPLACE) + read-only loud-fail + finalize gate

### Phase 2: Hook Engine
**Goal**: Build and harden the product's spine in isolation — an AHK-native global keyboard hook (which IS `WH_KEYBOARD_LL`) that detects exactly-one-modifier+numpad triggers and the Pause/Break panic key fast enough never to be silently dropped, fires while any other app is focused, behaves correctly regardless of NumLock state, runs once per press, single-flights one sequence at a time, dispatches to an off-hook worker stub, and self-heals (defensive periodic re-arm + machine-observable `HooksLost`) if Windows silently drops the hook.
**Depends on**: Phase 1
**Requirements**: TRIG-01, TRIG-02, TRIG-03, TRIG-04, SAFE-01
**Success Criteria** (what must be TRUE):
  1. A modifier (Ctrl/Alt/Shift) + numpad-key combo fires its binding while a different application is focused; bare numpad keys (no modifier) pass through to the focused app untouched
  2. A trigger fires correctly with NumLock both on and off (matching is by scancode + extended-key flag, never vkCode alone)
  3. A held trigger key fires its binding exactly once (auto-repeat suppressed); a re-press while a sequence is already running is ignored (single-flight gate)
  4. Pressing the global panic key sets the abort signal synchronously inside the hook callback — independent of whatever the worker is doing — and swallows the key
  5. Hotkeys and the panic key still fire after 30 minutes of sustained triggering and during a long running sequence; a silently dropped hook is auto-re-armed and surfaced as a machine-observable "hooks lost" state
**Plans**: 3 plans

Plans:
- [x] 02-01-PLAN.md — Wave-0 substrate: extend check-foundation.sh with Phase-2 checks 12-19 (EXPECTED-RED) + new docs/PHASE2-TEST-PROTOCOL.md operator protocol
- [x] 02-02-PLAN.md — State object + InstallKeybdHook + RegisterTriggers (Pattern 1, NumLock-safe $-forced triggers) + RegisterPanic/PanicHandler (Pattern 2, $Pause+$CtrlBreak); checks 12-17 green
- [x] 02-03-PLAN.md — WorkerTick stub (Pattern 3 single-flight + ReleaseHeldModifiers_Stub contract) + Watchdog/heartbeat re-arm (Pattern 4); finalize gate 12-19 MUST-PASS

### Phase 2.1: General-Key Triggers (INSERTED)
**Goal**: Extend the completed Phase 2 hook engine so a binding's trigger can also be a modifier + regular keyboard key (e.g. Ctrl+Alt+F), not only modifier+numpad — while preserving every Phase 2 invariant (sub-ms `$`-forced hook handlers, swallow-matched/pass-unmatched, run-once up-edge guard, single-flight, panic, watchdog re-arm, the static gate, the byte-frozen Phase-1 region). Inserted 2026-05-19 per user scope decision; the autonomous run executes it before Phase 3.
**Depends on**: Phase 2
**Requirements**: TRIG-05 (also re-affirms TRIG-01..04 hold for the generalized matcher)
**Success Criteria** (what must be TRUE):
  1. A binding whose trigger is a regular key (A–Z, F1–F24, top-row 0–9) plus **two or more** of Ctrl/Alt/Shift (e.g. Ctrl+Alt+F) fires while another application is focused and the combo is swallowed (not leaked to the focused app)
  2. The universal anti-clobber rule holds for ALL triggers: at least one modifier is required (numpad keys: ≥1 modifier — relaxed from Phase 2's exactly-one; general keys: ≥2 of Ctrl/Alt/Shift); a zero-modifier binding is rejected at registration with a clear diagnostic and never registered as a hotkey; the Windows key is not an accepted modifier
  3. Existing modifier+numpad triggers (incl. NumLock-both-families, exactly-once up-edge guard, single-flight, `$Pause`/`$CtrlBreak` panic) continue to work unchanged — no Phase 2 regression (both static gates stay green; the byte-frozen Phase-1 region and additive discipline are preserved)
  4. The static contract gate is extended (anchored to executable AHK lines) to assert the generalized matcher + the ≥1/≥2 modifier policy + zero-modifier rejection, and the operator protocol gains a general-key (Ctrl+Alt+F class) behavioral scenario; behavioral truth remains `human_needed` (Phase 0/1/2 precedent — static green is NOT the phase gate)
**Plans**: 3 plans

Plans:
- [x] 02.1-01-PLAN.md — Wave-0 substrate: extend check-foundation.sh with checks 21-25 (EXPECTED-RED, p21red deferral) + Phase-1 md5-freeze anchor + extend PHASE2-TEST-PROTOCOL.md with SC-6 general-key scenario
- [x] 02.1-02-PLAN.md — Source generalization: combination-aware HkPrefix + ClassifyAndValidate + numpad/general two-arm registration in RegisterTriggers (Phase-2 region only, additive)
- [x] 02.1-03-PLAN.md — Finalize gate: flip checks 21-25 to MUST-PASS + negative tests (Phase-2.1 hard-fail + Phase-2 regression guards still hold)

### Phase 3: Input Injection
**Goal**: Build the single input-synthesis chokepoint as a leaf component before any step type depends on it — `SendInput` with scancode keyboard (including the `0xE0` extended-key prefix) and absolute virtual-desktop mouse, with the self-injection sentinel that closes the hook feedback loop verified end-to-end against Phase 2.
**Depends on**: Phase 2
**Requirements**: ACT-04
**Success Criteria** (what must be TRUE):
  1. A "press a key or key combination" step (e.g. Enter, Tab, Ctrl+S) is delivered correctly to the focused application via scancode `SendInput`, including extended keys
  2. Every injected event carries a `dwExtraInfo` sentinel and the Phase 2 hook ignores sentinel-tagged events — verified end-to-end: injecting a key that collides with a trigger does not re-trigger the hook (feedback loop closed)
  3. Any abort path guarantees every modifier the injector pressed is released (no stuck Ctrl/Alt/Shift afterward)
  4. Absolute mouse positioning uses `MOUSEEVENTF_ABSOLUTE | MOUSEEVENTF_VIRTUALDESK` with 0–65535 virtual-desktop normalization so it is correct across multiple monitors
**Plans**: 3 plans

Plans:
- [x] 03-01-PLAN.md — Wave-0 substrate: extend check-foundation.sh with Phase-3 checks 26-30 (EXPECTED-RED via new p3_red counter) + extend docs/PHASE2-TEST-PROTOCOL.md in place with SC-7 a-e (ACT-04 chord delivery + sentinel-loop closure + no-stuck-modifier + multi-monitor absolute mouse + SC-1..SC-6 non-regression)
- [x] 03-02-PLAN.md — Source: surgical Phase-2 edits (per-hotkey "I1" InputLevel option on every RegisterTriggers/RegisterPanic Hotkey + ReleaseHeldModifiers_Stub body replaced in place per RESEARCH NOTE D) + new Phase-3 region below Watchdog (SendMode "Input", CoordMode, State.HeldMods/ModNames, Inject* chokepoint primitives, ReleaseHeldModifiers, commented MOUSEINPUT VIRTUALDESK fallback per RESEARCH NOTE B)
- [x] 03-03-PLAN.md — Finalize gate: flip p3red() to fail() + remove p3_red mechanism + 5 off-tree negative-test fixtures (each proves one check is load-bearing); mirrors Plan 02-03 / 02.1-03 finalize discipline

### Phase 4: Sequence Engine
**Goal**: Wire the hook (Phase 2) and injector (Phase 3) into a working trigger-to-completion path that runs an ordered typed step list and can be preempted by the panic key mid-sequence — proving the cooperative-abort design before the execution path is locked in.
**Depends on**: Phase 3
**Requirements**: ACT-01, ACT-03, ACT-05
**Success Criteria** (what must be TRUE):
  1. A triggered binding runs its ordered step list top to bottom exactly once, executing mouse-click (left/right/double at a screen coordinate), type-text, and wait/delay steps
  2. The wait/delay step waits a configurable number of milliseconds via an interruptible wait (never a blocking sleep), and the panic key remains responsive during the wait
  3. The abort signal is checked before every step and inside every wait; pressing panic during the worst-case sequence (tight click loop or long delay) stops it within acceptable latency
  4. After an aborted sequence no modifier keys are left stuck, and the single-flight gate clears so the next trigger works
**Plans**: 3 plans

Plans:
- [x] 04-01-PLAN.md — Wave-0 substrate: extend check-foundation.sh with Phase-4 checks 31-37 (EXPECTED-RED via new p4_red counter) + extend docs/PHASE2-TEST-PROTOCOL.md in place with SC-8 a-d (ACT-01+ACT-03+ACT-05 4-step composite + wait abort ≤50 ms + tight-click-loop abort ≤25 ms + D-16 malformed-step rejection)
- [x] 04-02-PLAN.md — Source: ValidateStep + ValidateClickFields helpers adjacent to ClassifyAndValidate + per-binding step-shape validation in RegisterTriggers (D-16) + DispatchStep / DispatchClick / DispatchWait / MouseBtnName dispatcher cluster (D-08 two-call click + D-11 InjectText + D-05 chunked-Sleep wait) + replace WorkerTick lines 735-744 with for-step dispatcher + D-12 pre-step abort gate (envelope D-13 byte-stable)
- [x] 04-03-PLAN.md — Finalize gate: flip p4red() to fail() + remove p4_red mechanism + 5 off-tree negative-test fixtures (each proves one Phase-4 check is load-bearing in its bad direction); mirrors Plan 02-03 / 02.1-03 / 03-03 finalize discipline

### Phase 5: Image-Click & Capture
**Goal**: Deliver the product's headline QA-reliability differentiator as an isolated high-risk phase behind the stable engine — locate a user-supplied PNG and click it, or abort the sequence rather than ever click the wrong place — plus the on-screen coordinate-capture affordance that shares the same coordinate space.
**Depends on**: Phase 4
**Requirements**: ACT-02, IMG-01, IMG-02, IMG-03, IMG-04, IMG-05, STEP-04
**Success Criteria** (what must be TRUE):
  1. An image-click step template-matches a user-supplied PNG and clicks the matched region's anchor. By default (no wait-for-appearance timeout set) it captures and searches exactly once — no implicit retry. If a per-step wait-for-appearance timeout is configured, it polls at a fixed interval and clicks on the first confident match
  2. When the target image is absent — or never reaches a confident match before a configured wait-for-appearance timeout elapses — the step fails immediately and aborts the sequence; it never clicks a best-guess location
  3. When two regions match similarly (runner-up score within the ambiguity margin), the step treats it as not-confidently-found and aborts rather than clicking
  4. The per-step match tolerance / similarity threshold is user-settable, an image-click step's search can optionally be restricted to an X,Y,W,H region, and on any step failure the tool reports which step failed and why (including match score + runner-up score for image steps)
  5. The on-screen coordinate-capture hotkey records the virtual-desktop X,Y (same coordinate space as injection, verified by capture→inject round-trip at the target display scaling) into the step being edited
  6. A per-step wait-for-appearance timeout is user-settable; a zero/unset value preserves the single-shot fail-fast behavior (backward compatible), and while waiting the global panic key remains responsive and aborts the wait promptly (consistent with the delay step / SAFE-01)
**Plans**: 3 plans

Plans:
- [x] 05-01-PLAN.md — Wave-0 substrate: vendor lib/FindText.ahk (v2 >= v9.7) with WinMouse provenance header + extend check-foundation.sh with Phase-5 checks 38-46 (EXPECTED-RED via new p5_red counter) + extend docs/PHASE2-TEST-PROTOCOL.md in place with SC-9 a-f (IMG-01..05 + ACT-02 + STEP-04 behavioral scenarios)
- [x] 05-02-PLAN.md — Source: ONE new #Include lib/FindText.ahk below Phase-1 byte-frozen region + ValidateImageFields adjacent to ValidateClickFields + case "image": arm in ValidateStep + DispatchImage + ReportStepFailure + FormatFailurePayload in Phase-4 dispatcher cluster + case "image": arm in DispatchStep + DispatchStep(step, idx) signature + WorkerTick for idx,step extension + CaptureCoord + RegisterCaptureKey + RegisterCaptureKey() call site (D-08 / D-09 / D-12 / D-13 / D-16 / D-19 / D-20 / D-24 / D-28)
- [x] 05-03-PLAN.md — Finalize gate: flip p5red() to fail() + remove p5_red mechanism + WAVE 0 banner + PHASE 5 footer + 6 off-tree negative-test fixtures (F1 lib/FindText.ahk md5 drift -> check 39; F2 case "image" missing -> check 40; F3 ValidateImageFields call missing -> check 41; F4 NumpadDel registration missing -> check 42; F5 FindText( missing from wait-loop -> check 44; F6 0.05 ambiguity literal changed -> check 45); mirrors Plan 02-03 / 02.1-03 / 03-03 / 04-03 finalize discipline

### Phase 6: UI
**Goal**: Build the tray and bindings-management UI last, as a pure consumer of the stable model (Phase 1), engine (Phase 4), and image-click (Phase 5) — so UI-thread logic can never leak into the hook/worker contracts.
**Depends on**: Phase 5
**Requirements**: BIND-01, BIND-02, BIND-03, BIND-04, BIND-05, BIND-06, BIND-07, STEP-01, STEP-02, STEP-03, UI-01
**Success Criteria** (what must be TRUE):
  1. The tool runs in the system tray with a popup window; the user can view a list of all bindings showing trigger combo, name, and step count, and can add, edit, delete, and name/label bindings (CRUD), with changes persisted via the config store
  2. The user can build an ordered step sequence for a binding (add, insert, delete, move up, move down) and enable/disable individual steps without deleting them (disabled steps are skipped at run time)
  3. Saving a new binding whose trigger duplicates an existing binding's trigger is warned about or rejected
  4. The user can dry-run a binding's sequence from the editor without firing its hotkey, and a failed step's index + reason is shown
  5. The tray icon/tooltip visibly changes while a sequence is actively running (and shows aborted/hooks-lost states)
**Plans**: 3 plans
**UI hint**: yes

Plans:
- [x] 06-01-PLAN.md — Wave-0 substrate: extend check-foundation.sh with Phase-6 checks 47-58 (EXPECTED-RED via new p6_red counter) + extend docs/PHASE2-TEST-PROTOCOL.md in place with SC-10 a-h (BIND-01..07 + STEP-01..03 + UI-01 behavioral scenarios) + add 5 Ahk2Exe directives (4 AddResource + 1 SetMainIcon) BELOW Phase-1 byte-frozen region
- [x] 06-02-PLAN.md — Source: NEW Phase-6 region below Phase-5 region (MainGui + tray + step ListView Checked + editor panel + 5 step buttons + Save/Dry-Run/Capture + SetTrayState 4-branch + HooksLostMonitor SetTimer + capture-button editor-mode wrapper + UI Map) + ValidateStep additive Integer-Boolean enabled probe (per RESEARCH Pitfall 1) + WorkerTick enabled-skip line ABOVE D-12 abort gate (D-26) + LoadConfig/SaveConfig ui.window persistence via OpenMainGui + MainGui_OnClose
- [ ] 06-03-PLAN.md — Finalize gate: flip p6red() to fail() + remove p6_red mechanism + 8+ off-tree negative-test fixtures (F1-F8 covering checks 47/49/50/53/54/55/57/58; +4 discretion F9-F12 for full 12-check coverage); mirrors Plan 02-03 / 02.1-03 / 03-03 / 04-03 / 05-03 finalize discipline. THIS IS THE LAST FINALIZE WAVE OF v1.

## Progress

**Execution Order:**
Phases execute in numeric order: 0 → 1 → 2 → 3 → 4 → 5 → 6

| Phase | Plans Complete | Status | Completed |
|-------|----------------|--------|-----------|
| 0. Feasibility Spike | 2/2 | Plans done — gate human_needed (operator test) | - |
| 1. Foundation | 3/3 | Plans done — gate human_needed (operator UAT) | - |
| 2. Hook Engine | 0/3 | Planned — 3 plans, 3 waves | - |
| 3. Input Injection | 0/3 | Planned — 3 plans, 3 waves | - |
| 4. Sequence Engine | 0/3 | Planned — 3 plans, 3 waves | - |
| 5. Image-Click & Capture | 0/TBD | Not started | - |
| 6. UI | 0/3 | Planned — 3 plans, 3 waves | - |
