---
phase: 02-hook-engine
plan: 01
subsystem: testing
tags: [bash, grep, static-gate, operator-protocol, autohotkey, hook, validation]

# Dependency graph
requires:
  - phase: 01-foundation
    provides: "scripts/check-foundation.sh (checks 1-11), docs/PHASE1-TEST-PROTOCOL.md pattern, src/WinMouse.ahk line-162 marker"
provides:
  - "scripts/check-foundation.sh extended with Phase-2 static checks 12-20 (EXPECTED-RED via separate p2_red counter)"
  - "docs/PHASE2-TEST-PROTOCOL.md on-target operator protocol for the five Phase-2 behavioral SCs (human_needed)"
  - "the exact executable-line tokens Plan 02-02 / 02-03 must emit to turn each Phase-2 check green"
affects: [02-02 (source: State/InstallKeybdHook/RegisterTriggers/RegisterPanic), 02-03 (WorkerTick/Watchdog finalize), Phase 6 (HooksLost surfacing)]

# Tech tracking
tech-stack:
  added: []
  patterns:
    - "Wave-0 proof-substitute (Phase 0/1 model): static bash/grep gate + human_needed operator protocol stands in for an unavailable AHK linter/runtime"
    - "Separate p2_red counter so wave-deferred EXPECTED-RED does not regress the prior phase's green exit"
    - "Brace-depth awk body extraction to scope a forbidden-token scan to specific function bodies"

key-files:
  created:
    - docs/PHASE2-TEST-PROTOCOL.md
  modified:
    - scripts/check-foundation.sh

key-decisions:
  - "Phase-2 checks 12-20 counted in a NEW p2_red counter (NOT expected_red); the exit-0 gate stays the Phase-1-only condition until Plan 02-03's finalize flips p2red()->fail()"
  - "Check 17 EXTENDED to scan TriggerHandler + TriggerUpHandler + PanicHandler bodies (TriggerUpHandler is itself a hook-fired handler)"
  - "Check 20 (new, load-bearing) statically enforces the TRIG-04 Pitfall-2 up-edge guard, which a State.Running-only design would silently fail on hardware"

patterns-established:
  - "Wave-deferral discipline: new-phase checks land EXPECTED-RED, informational, anchored to executable lines, flipped to MUST-PASS by the finalize wave"
  - "Operator protocol mirrors PHASE1 section-for-section; SC-3 split into three explicitly fillable sub-results to expose the up-edge-guard-vs-single-flight distinction"

requirements-completed: [TRIG-01, TRIG-02, TRIG-03, TRIG-04, SAFE-01]

# Metrics
duration: 9min
completed: 2026-05-19
---

# Phase 2 Plan 01: Wave-0 Hook-Engine Validation Substrate Summary

**Extended `scripts/check-foundation.sh` with nine EXPECTED-RED Phase-2 static checks (12-20, separate `p2_red` counter preserving the Phase-1 green exit) and created `docs/PHASE2-TEST-PROTOCOL.md` — the `human_needed` on-target operator protocol for the five hook-engine behavioral SCs, with the load-bearing TRIG-04 Pitfall-2 up-edge guard enforced statically (check 20) and behaviorally (SC-3a/b/c).**

## Performance

- **Duration:** ~9 min
- **Started:** 2026-05-19 (Phase 02 execution)
- **Completed:** 2026-05-19
- **Tasks:** 2
- **Files modified:** 2 (1 modified, 1 created)

## Accomplishments

- `scripts/check-foundation.sh` extended with Phase-2 checks 12-20 anchored to executable AHK lines, reported EXPECTED-RED via a separate `p2_red` counter that does NOT contribute to the exit code (Phase-1 exit 0 preserved; checks 1-11 still PASS; `check-spike.sh` still exits 0).
- `docs/PHASE2-TEST-PROTOCOL.md` created, mirroring `docs/PHASE1-TEST-PROTOCOL.md` section-for-section: HARD GATE / `human_needed` banner, SC-map table, per-SC steps, Discipline, fillable RESULTS TEMPLATE, Reminder.
- The Phase-2 source contract is now pinned: every executable-line token Plan 02-02 / 02-03 must emit to turn each check green is documented below.

## Exact check 12-20 anchors added

All anchored to executable AHK lines in `src/WinMouse.ahk` (`$MAIN`), each guarded by `[ -f "$MAIN" ]` and `|| true` so `set -euo pipefail` never aborts mid-run. RED outcomes call `p2red()` (counter `p2_red`), never `fail()`/`red()`, EXCEPT check 17's "forbidden token actually found" branch which is a hard `fail()` (a real violation, not a wave deferral).

| # | Green requires (executable-line grep) | Delivering wave |
|---|---------------------------------------|-----------------|
| 12 | `^[[:space:]]*InstallKeybdHook` | 02-02 |
| 13 | a `Hotkey "$..."` registration present AND no `~` on any `Hotkey "..."` / `Hotkey("..."` | 02-02 (NOTE 1) |
| 14 | `Numpad[0-9]` (ON family) AND `Numpad(Ins\|End\|Down\|PgDn\|Left\|Clear\|Right\|Home\|Up\|PgUp\|Del)` (OFF family) | 02-02 (TRIG-03) |
| 15 | NO `Hotkey "*..."` / `Hotkey("*..."` wildcard AND a `Hotkey "$[\^!+]...` single-modifier construct present | 02-02 (NOTE 1) |
| 16 | `"$Pause"` AND `"$CtrlBreak"` AND `.Abort[[:space:]]*:=[[:space:]]*true` | 02-02 (SAFE-01, NOTE 2) |
| 17 | brace-depth-extracted bodies of `TriggerHandler`, `TriggerUpHandler`, `PanicHandler` contain NONE of `Sleep\|Send\|MsgBox\|FileRead\|FileOpen\|FileAppend\|JSON\.\|KeyWait` (≥1 handler defined) | 02-02 (Pitfall 1) |
| 18 | `SetTimer[[:space:]]+Watchdog` AND `InstallKeybdHook[[:space:]]+true[[:space:]]*,[[:space:]]*true` AND `HooksLost` AND `Heartbeat` | 02-03 (NOTE 3) |
| 19 | `Running[[:space:]]*:=[[:space:]]*true` AND `if[[:space:]]*\([^)]*Running` AND no `#MaxThreadsPerHotkey [2-9]` AND no `^[[:space:]]*#HotIf` | 02-03 (NOTE 4) |
| 20 | TRIG-04 up-edge guard (see below) | 02-02 (Pitfall 2) |

### Check 17 extended handler-name list

`for fn in TriggerHandler TriggerUpHandler PanicHandler` — the body of EACH is extracted by an `awk` brace-depth walk from the line matching `^[[:space:]]*${fn}\(` until depth returns to 0, then scanned for the forbidden-token set. `TriggerUpHandler` is included because the paired `' up'` hotkey makes it a hook-fired handler bound by the same Pitfall-1 zero-work discipline. `found_a_handler=0` ⇒ `p2red` (EXPECTED-RED); a token actually found ⇒ hard `fail()`.

### Check 20 — TRIG-04 Pitfall-2 up-edge guard assertion + final ` up`-hotkey regex

Check 20 asserts **all five** facts (a)+(b)+(c):
- (a) `^[[:space:]]*TriggerUpHandler[[:space:]]*\(` — a `TriggerUpHandler` function is defined;
- (b1) `TriggerUpHandler` appears (routing target exists);
- (b2) a `' up'` key string routes to it — **final regex (recorded for Plan 02-03 consistency):**
  ```
  Hotkey[[:space:]].*\\?"[[:space:]]+up\\?"?,[[:space:]]*TriggerUpHandler|Hotkey[[:space:]].*[[:space:]]up",[[:space:]]*TriggerUpHandler
  ```
  (grep `-qiE`, case-insensitive). The **second alternation branch** matches the interface-contract line
  `Hotkey "$" binding.mod numLockOnName " up", TriggerUpHandler` (key string ends ` up"` then `, TriggerUpHandler`). The first branch tolerates a single-token concatenated `onHk " up"` form.
  > **For Plan 02-02:** if your chosen concatenation makes this alternation miss, WIDEN the regex (do NOT weaken to a bare `TriggerUpHandler` substring — the ` up` routing AND the set/clear pair ARE the contract) and record the new regex in the 02-02 SUMMARY so 02-03's finalize stays consistent.
- (c1) `State\.Pressed\[[^]]*\][[:space:]]*:=[[:space:]]*true` — pressed-edge guard SET on key-down;
- (c2) `State\.Pressed\[[^]]*\][[:space:]]*:=[[:space:]]*false` — pressed-edge guard CLEARED on key-up.

Without (a)-(c) a held trigger fires a 2nd run on the next OS auto-repeat once the ~1 s stub completes while still held — the exact Pitfall-2 failure operator SC-3a exposes; a worker `State.Running`-only design alone CANNOT deliver this guarantee.

## The p2_red EXPECTED-RED mechanism

- Added `p2_red=0` next to `fails=0` / `expected_red=0`, plus `p2red() { printf '  RED   %s\n' "$1"; p2_red=$((p2_red + 1)); }`.
- Phase-2 block inserted AFTER check 11 and BEFORE the summary footer; checks 1-11 logic/messages and the self-banner (check 3 greps `not proof of on-target` in `$0`) are byte-unchanged.
- A `p2_red`-status echo prints before the exit gate; the exit-0 condition is **unchanged**: `[ "$fails" -eq 0 ] && [ "$expected_red" -eq 0 ]` — Phase-2 RED is informational only until Plan 02-03's finalize task flips `p2red()` → `fail()`.
- Verified: `check-foundation.sh` exit 0 with 11 PASS + 9 RED (12-20); `check-spike.sh` exit 0 (Phase 0 not regressed).

## Operator-protocol scenarios (docs/PHASE2-TEST-PROTOCOL.md)

Mirrors PHASE1 structure. Five `human_needed` SCs:
- **SC-1 focus-steal + anti-clobber:** binding fires while Notepad (a different app) is focused; combo does NOT leak into Notepad (swallowed); BARE numpad key (no modifier) passes through untouched.
- **SC-2 NumLock on/off:** same physical trigger fires with NumLock ON and again OFF.
- **SC-3 (TRIG-04, three explicit fillable sub-results):**
  - **SC-3a** hold the trigger DOWN ~5-10 s (stub ~1 s) → ran **EXACTLY ONCE**, not per-auto-repeat and not a 2nd time after the first stub finished while held;
  - **SC-3b** RELEASE then deliberately press again → a SECOND run fires (up-edge cleared the pressed guard — re-arm works);
  - **SC-3c** re-press same + different trigger WHILE running → DROPPED (worker single-flight).
- **SC-4 panic:** (a) alone-idle = swallowed no-op; (b) mid-running-stub aborts promptly; (c) mid-bounded-WAIT aborts; (d) with Ctrl HELD still aborts (`$CtrlBreak`, RESEARCH NOTE 2); (e) **Ctrl+NumLock accepted-edge RECORDED only** — spurious abort is fail-safe, KNOWN/ACCEPTED, NOT a defect.
- **SC-5 soak:** 30-min armed under load + periodic triggering → hotkeys + panic still fire; `HooksLost` never falsely set; no perceptible watchdog re-arm input hiccup (Assumption A3).
- **Diagnostic:** operator records `HKCU\Control Panel\Desktop\LowLevelHooksTimeout` via `reg query` (or "absent — OS default") — Open Question 1, completeness only.
- HARD GATE / `human_needed` banner, Discipline section, fillable RESULTS TEMPLATE (with `SC-3a`/`SC-3b`/`SC-3c` lines, Ctrl+NumLock edge line, LowLevelHooksTimeout line, OVERALL line), Reminder footer.
- `build.bat` stated UNCHANGED / single-exe invariant (Phase 2 adds no `#Include`); binding-schema example carries a `TODO — see Plan 02 SUMMARY` marker for Plan 02-02 to finalize the exact `RegisterTriggers` schema.

## Task Commits

1. **Task 1: Extend check-foundation.sh with Phase-2 checks 12-20 (EXPECTED-RED; check 17 covers TriggerUpHandler; check 20 = TRIG-04 up-edge guard)** - `e35895d` (feat)
2. **Task 2: Create docs/PHASE2-TEST-PROTOCOL.md on-target operator protocol** - `0bbd8ab` (feat)

**Plan metadata:** committed separately (docs: complete plan).

## Files Created/Modified

- `scripts/check-foundation.sh` - extended with `p2_red` counter + `p2red()` helper, Phase-2 section header, checks 12-20, and a Phase-2 status echo before the unchanged exit gate. Checks 1-11 byte-unchanged.
- `docs/PHASE2-TEST-PROTOCOL.md` - new on-target operator protocol mirroring PHASE1, covering the five Phase-2 behavioral SCs as `human_needed`.

## Decisions Made

None beyond the plan — followed plan 02-01 exactly. The plan-supplied check-20 ` up`-hotkey regex matched both its acceptance criteria and the interface-contract line shape, so no widening was needed (recorded above for Plan 02-02/02-03 consistency).

## Deviations from Plan

None - plan executed exactly as written.

## Issues Encountered

None. The environment note stated "no git repo / no worktree", but `git rev-parse --is-inside-work-tree` returned `true`; standard atomic per-task commits were made on the working tree as the sequential-execution context specified. Not a deviation — the commit protocol behaved identically.

## Known Stubs

None. This plan delivers a static gate + an operator protocol only; no application source was written (Wave-0 substrate). Phase-2 checks 12-20 are EXPECTED-RED *by design* until Plan 02-02/02-03 write `src/WinMouse.ahk` source — this is the intended wave-deferral, documented in the plan and the SUMMARY, and resolved by Plan 02-03's finalize task that flips `p2red()` → `fail()`.

## Next Phase Readiness

- Plan 02-02 can run the gate per-commit and watch checks 12-17 + 20 turn green as it emits `InstallKeybdHook`, the `$`-forced NumLock-dual-family triggers, `$Pause`+`$CtrlBreak` panic, the three token-clean handlers, and the TRIG-04 up-edge guard (paired `' up'` hotkey → `TriggerUpHandler` + `State.Pressed` set/clear).
- Plan 02-03 finalizes checks 18-19 (Watchdog/Heartbeat/Force-re-arm/HooksLost, single-flight) and MUST flip the whole 12-20 set from `p2red()` to `fail()`, mirroring the Phase-1 Plan 01-03 finalize of checks 8-9.
- Behavioral truth for all five Phase-2 SCs stays `human_needed` via `docs/PHASE2-TEST-PROTOCOL.md` (Phase 0/1 hard-gate precedent — static green is NOT the Phase-2 gate).

## Self-Check: PASSED

- FOUND: scripts/check-foundation.sh
- FOUND: docs/PHASE2-TEST-PROTOCOL.md
- FOUND: .planning/phases/02-hook-engine/02-01-SUMMARY.md
- FOUND: commit e35895d (Task 1)
- FOUND: commit 0bbd8ab (Task 2)
- check-spike.sh exit 0; check-foundation.sh exit 0 (11 PASS + 9 EXPECTED-RED)

---
*Phase: 02-hook-engine*
*Completed: 2026-05-19*
