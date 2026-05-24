---
phase: 3
slug: input-injection
status: draft
nyquist_compliant: false
wave_0_complete: false
created: 2026-05-20
---

# Phase 3 — Validation Strategy

> Phase 0/1/2/2.1 model: Linux-side static gate (`scripts/check-foundation.sh`)
> substitutes for an AHK linter; operator protocol extended **in place** for
> behavioral truth (`docs/PHASE2-TEST-PROTOCOL.md` gains an SC-7 section — NO
> new protocol file). Behavioral SCs are `human_needed`; static green is NOT
> the phase gate.

---

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | `bash` static-contract gate (Phase 0/1/2/2.1 pattern); no test framework (no AHK / no Wine on this Linux dev box). |
| **Config file** | none — `scripts/check-foundation.sh` extended in place (continue numbering after check 25). |
| **Quick run command** | `bash scripts/check-foundation.sh` |
| **Full suite command** | `bash scripts/check-spike.sh && bash scripts/check-foundation.sh` (Phase 0/1/2/2.1 must NOT regress; foundation expands to 30 checks) |
| **Estimated runtime** | ~2 seconds |

---

## Sampling Rate

- **After every task commit:** `bash scripts/check-foundation.sh` (1–25 GREEN; new 26–30 EXPECTED-RED until the delivering wave — re-introduce the `p3red`→`fail` finalize discipline that the 12–20 and 21–25 sets used and removed at finalize)
- **After every plan wave:** `bash scripts/check-spike.sh && bash scripts/check-foundation.sh` (Phase 0/1/2/2.1 non-regression; checks 13/15/25 byte-identical to their delivered state; Phase-1 md5 frozen)
- **Phase gate:** static green is necessary but NOT sufficient — behavioral verification stays `human_needed` until the filled SC-7 RESULTS TEMPLATE in the extended `docs/PHASE2-TEST-PROTOCOL.md` returns. Assumed/simulated pass REJECTED (Phase 0/1/2/2.1 precedent).
- **Max feedback latency:** ~2 s

---

## Per-Task Verification Map

| Req ID | Behavior | Test Type | Automated / Operator | Static Anchor | Status |
|--------|----------|-----------|----------------------|---------------|--------|
| ACT-04 | Inject `^s`/`{Enter}`/`{Tab}`/extended key — correct character at focused Notepad | manual (no AHK on Linux) | operator SC-7a | check 26 (SendMode/scancode/extended-key API surface) | ⬜ pending |
| SC-2 | Sentinel-loop closure: inject a trigger-colliding key → Phase-2 hook does NOT re-fire | manual | operator SC-7b | check 27 (`#InputLevel`/`"I1"` at hook sites + injector SendLevel < InputLevel) | ⬜ pending |
| SC-3 | No stuck modifier on mid-chord panic | manual | operator SC-7c | check 28 (`ReleaseHeldModifiers_Stub` body replaced; `State.HeldMods` counters set/clear; stub `throw` removed) | ⬜ pending |
| SC-4 | Absolute virtual-desktop mouse hits a monitor at negative X within ≤1px | manual | operator SC-7d | check 29 (`MouseMove`/`Click`+`CoordMode Screen` primary; raw `DllCall SendInput` MOUSEINPUT permitted only in a commented fallback path) | ⬜ pending |
| no-regression | Existing SC-1..SC-6 still pass with Phase-3 active | manual | operator SC-7e | check 30 (3 hook-handler bodies still token-clean via the check-17/25 awk; Phase-1 md5 9268f2bf… unchanged; no new `#Include`; build.bat unchanged) | ⬜ pending |

*Status: ⬜ pending · ✅ green · ❌ red · ⚠️ flaky*

---

## Static Gate Extension — checks 26–30 (anchored to executable AHK lines)

| # | Assertion |
|---|-----------|
| 26 | `SendMode "Input"` configured AND a scancode/extended-key injection API surface present (e.g. `InjectKey(`/`InjectChord(`/`Send(` with named extended keys like `{Enter}`/`{Right}`/`{NumpadEnter}` — AHK emits `KEYEVENTF_EXTENDEDKEY` automatically) |
| 27 | Self-input suppression: a `"I1"` hotkey option (or `#InputLevel` directive) is present at the Phase-2 hook registration sites AND the injector explicitly sets a SendLevel < that level (default 0 works); NO raw `dwExtraInfo` DllCall introduced |
| 28 | `ReleaseHeldModifiers_Stub` body REPLACED — original `throw` removed; `State.HeldMods` (or equivalent) Map/counters defined; injector emits `{Mod up}` from a `finally`/abort path; no edit to TriggerHandler/TriggerUpHandler/PanicHandler bodies (check 17/25 stays GREEN) |
| 29 | Absolute mouse: `CoordMode "Mouse","Screen"` + AHK `MouseMove`/`Click` primary path present; any raw `DllCall("SendInput",…` MOUSEINPUT appears only on a **commented** fallback line (use the check-17/25 sanitize-then-grep pattern to distinguish active vs commented) |
| 30 | Regression: no new `#Include` in `src/WinMouse.ahk`; `build.bat` byte-unchanged from HEAD; checks 13/15/25 byte-identical; Phase-1 md5 still `9268f2bf9db99dc28534cb4b6dc83a7d` (already enforced at check 25); hook-handler bodies still token-clean (re-run check-17 awk over TriggerHandler/TriggerUpHandler/PanicHandler) |

Carry Phase 0/1/2/2.1 discipline: gate self-banner (check 3 "not proof of on-target" / `human_needed`) intact; checks 26–30 EXPECTED-RED until the delivering wave then finalize MUST-PASS (re-introduce the wave-deferral counter and remove at finalize, mirroring the 12–20 and 21–25 precedent exactly).

---

## Wave 0 Requirements

- [ ] Extend `scripts/check-foundation.sh` with checks 26–30 (continue numbering; EXPECTED-RED via re-introduced `p3red` counter) — Phase-1 md5-freeze (check 25) carries forward unchanged
- [ ] Extend `docs/PHASE2-TEST-PROTOCOL.md` with the SC-7 section + RESULTS TEMPLATE rows (a–e); update the top "SC→step" table to include SC-7 (do NOT create a new protocol file)
- [ ] No new framework, no new `#Include`, no new file (Phase 0/1/2/2.1 consistent — all Phase-3 source goes into `src/WinMouse.ahk` in place)

---

## Manual-Only Verifications (operator, real Win10 1607 LTSB build-14393 target — extends PHASE2-TEST-PROTOCOL.md SC-7)

| Behavior | Requirement | Why Manual | Test Instructions |
|----------|-------------|------------|-------------------|
| SC-7a — chord delivered (Enter/Tab/Ctrl+S + extended key) at focused Notepad | ACT-04 | Cannot execute .ahk on Linux | Focus Notepad; trigger an InjectChord step delivering `^s` then `{Enter}` then a `{NumpadEnter}`/`{Right}` extended key; confirm correct characters appear |
| SC-7b — sentinel-loop closure | SC-2 | Cross-component runtime behavior | Arm a trigger Ctrl+Alt+F; configure a step that injects Ctrl+Alt+F itself; trigger the step; confirm the Phase-2 hook does NOT re-fire (no second worker dispatch) |
| SC-7c — no stuck modifier on mid-chord panic | SC-3 | Real timing only observable live | Multi-chord step holding Ctrl across chords; press panic between chords; confirm Ctrl is released (no stuck modifier in the focused app after panic) |
| SC-7d — multi-monitor absolute mouse hits negative-X monitor | SC-4 | Hardware-dependent | On a two-monitor target where the secondary is left of primary (negative X), use `InjectMouseMove` to hit a target on the secondary monitor; cursor lands within ≤1px. If it clips/clamps, swap the documented `DllCall SendInput MOUSEINPUT` commented-fallback in and re-run |
| SC-7e — regression: SC-1..SC-6 still pass with Phase 3 active | no-regression | Cross-phase live behavior | Re-run SC-1..SC-6 with the injector module loaded; all pass; panic/30-min soak still hold |

---

## Validation Sign-Off

- [ ] Every requirement has a static gate assertion or an operator-protocol step (SC-7a..e)
- [ ] Static gate runs every commit (26–30 EXPECTED-RED until delivered, then MUST-PASS)
- [ ] Wave 0 covers gate extension (26–30 incl. md5-freeze inheritance) + operator-protocol SC-7 extension
- [ ] No watch-mode flags
- [ ] Feedback latency < 5s (static gate ~2s)
- [ ] `nyquist_compliant: true` once Wave 0 lands
- [ ] Phase 0/1/2/2.1 gates stay GREEN; checks 13/15/25 byte-identical; Phase-1 md5 frozen
- [ ] Hook handlers + WorkerTick structure + Watchdog + RegisterPanic unchanged

**Approval:** pending
