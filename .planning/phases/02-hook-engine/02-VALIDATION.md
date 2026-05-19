---
phase: 2
slug: hook-engine
status: draft
nyquist_compliant: false
wave_0_complete: false
created: 2026-05-19
---

# Phase 2 — Validation Strategy

> Per-phase validation contract. **No AHK toolchain / no Wine on this Linux dev
> box** — the `.ahk` cannot be compiled or run here. Validation model is
> identical to Phase 0/1: a static contract gate (`scripts/check-foundation.sh`
> extended) substitutes for a linter; behavioral truth is `human_needed` via a
> new operator protocol. **Static green is explicitly NOT the phase gate.**

---

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | None conventional. Static structural gate = `bash` + `grep` line-anchoring (the established `scripts/check-foundation.sh` / Phase 0 `check-spike.sh` pattern). Behavioral = human operator protocol. |
| **Config file** | `scripts/check-foundation.sh` (extend in place — add checks 12–19) |
| **Quick run command** | `bash scripts/check-foundation.sh` |
| **Full suite command** | `bash scripts/check-spike.sh && bash scripts/check-foundation.sh` (Phase 0 + 1 must not regress) |
| **Estimated runtime** | ~2 seconds |

---

## Sampling Rate

- **After every task commit:** `bash scripts/check-foundation.sh` (new Phase-2 checks EXPECTED-RED until the wave that delivers their target lands — Phase 0/1 wave-deferral discipline)
- **After every plan wave:** `bash scripts/check-spike.sh && bash scripts/check-foundation.sh` (Phase 0 + Phase 1 gates must NOT regress; Phase 2 source is additive below the line-162 marker)
- **Phase gate:** static green is necessary but NOT sufficient — behavioral verification stays `human_needed` until the filled `docs/PHASE2-TEST-PROTOCOL.md` RESULTS TEMPLATE returns. Assumed/simulated pass rejected (Phase 0/1 hard-gate precedent).
- **Max feedback latency:** ~2 s (static gate)

---

## Per-Task Verification Map

| Req ID | Behavior | Test Type | Automated Command | Static Anchor | Status |
|--------|----------|-----------|-------------------|---------------|--------|
| TRIG-01 | modifier+numpad trigger registered as `$` hook hotkey from Cfg | static + human | `bash scripts/check-foundation.sh` (checks 12,13,15) | ❌ W0 | ⬜ pending |
| TRIG-02 | fires while another app focused | **human only** (operator protocol — focus-stealing app) | — | n/a behavioral | ⬜ pending |
| TRIG-03 | both NumLock name families bound to one handler | static + human (NumLock on/off) | `bash scripts/check-foundation.sh` (check 14) | ❌ W0 | ⬜ pending |
| TRIG-04 | exactly-once / auto-repeat suppressed / re-trigger dropped | static + human (hold key, rapid re-press) | `bash scripts/check-foundation.sh` (checks 17,19) | ❌ W0 | ⬜ pending |
| SAFE-01 | panic aborts running sequence incl. during a wait | static + human (panic timing/soak) | `bash scripts/check-foundation.sh` (checks 16,17,19) | ❌ W0 | ⬜ pending |

*Status: ⬜ pending · ✅ green · ❌ red · ⚠️ flaky*

---

## Static Gate Extension — checks 12–19 (anchored to executable AHK lines, not prose)

| # | Assertion |
|---|-----------|
| 12 | Keyboard hook unconditionally installed (`InstallKeybdHook`) |
| 13 | Trigger hotkeys are `$`-forced hook hotkeys AND no `~` on trigger registrations (RESEARCH NOTE 1) |
| 14 | BOTH NumLock name families referenced (Numpad0-9 ON-family AND NumpadIns/End/Home/Del/Clear/arrows/PgUp/PgDn OFF-family) |
| 15 | Exactly-one-modifier construct; no `*` wildcard on trigger hotkeys (RESEARCH NOTE 1) |
| 16 | Panic = `$Pause` AND `$CtrlBreak` (RESEARCH NOTE 2 resolved) with synchronous `.Abort := true` |
| 17 | NO blocking work (`Sleep\|Send\|MsgBox\|FileRead\|FileOpen\|FileAppend\|JSON.\|KeyWait`) inside hook/panic handler bodies — load-bearing Pitfall-1 guard (function-body line-range extraction) |
| 18 | Watchdog timer + heartbeat present; unconditional periodic re-arm `InstallKeybdHook(true, true)` (RESEARCH NOTE 3 — re-arm is the guarantee, detection is best-effort); `HooksLost` state referenced |
| 19 | Single-flight gate present (Running flag + guarded early return in trigger handler); no `#MaxThreadsPerHotkey` > 1; no `#HotIf` on triggers (RESEARCH NOTE 4) |

Plus carry the Phase 0/1 self-banner ("not proof of on-target" / `human_needed`) and the EXPECTED-RED wave-deferral comments until the delivering wave lands.

---

## Wave 0 Requirements

- [ ] Extend `scripts/check-foundation.sh` with Phase-2 checks 12–19 (Phase 0/1 anchoring discipline; EXPECTED-RED until delivered)
- [ ] New `docs/PHASE2-TEST-PROTOCOL.md` mirroring `docs/PHASE1-TEST-PROTOCOL.md` (HARD GATE banner, `human_needed`, RESULTS TEMPLATE)
- [ ] No framework install (none exists / none needed — bash gate only, Phase 0/1 consistent)

---

## Manual-Only Verifications (operator, real Win10 1607 LTSB build-14393 target)

| Behavior | Requirement | Why Manual | Test Instructions |
|----------|-------------|------------|-------------------|
| Modifier+numpad trigger fires while a different app is focused | TRIG-01/02 | Focus-stealing + global hook only observable at runtime | Arm, focus another app, press the combo, confirm it fires & the combo did not leak into the app |
| NumLock on AND off both fire the trigger | TRIG-03 | OS scancode/name-family behavior | Toggle NumLock both ways, press trigger each time |
| Held trigger fires exactly once; rapid re-press dropped while running | TRIG-04 | Auto-repeat + single-flight only observable live | Hold the trigger key; re-press during a running stub sequence |
| Panic aborts mid-sequence incl. during a wait; works with Ctrl held; Ctrl+NumLock edge recorded | SAFE-01 | Real timing/scancode behavior | Panic (a) alone, (b) during a running stub, (c) with Ctrl held; (d) record Ctrl+NumLock interaction as accepted edge (RESEARCH NOTE 2) |
| 30-min armed soak: hook not silently dropped / auto re-arm observed; no input hiccup from watchdog | SAFE-01/TRIG-02 | Silent hook removal is OS-level, time-dependent | Leave armed 30 min under load; trigger periodically; confirm still fires; observe HooksLost never falsely set |

---

## Validation Sign-Off

- [ ] Every requirement has a static gate assertion or an operator-protocol step
- [ ] Static gate runs every commit (Phase-2 checks EXPECTED-RED until delivered)
- [ ] Wave 0 covers gate extension + operator protocol
- [ ] No watch-mode flags
- [ ] Feedback latency < 5s (static gate ~2s)
- [ ] `nyquist_compliant: true` set once Wave 0 lands

**Approval:** pending
