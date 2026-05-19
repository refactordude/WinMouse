---
phase: 02-hook-engine
plan: 02
subsystem: api
tags: [autohotkey, ahk-v2, keyboard-hook, hotkey, numpad, panic-key, trig-04, hook-discipline]

# Dependency graph
requires:
  - phase: 01-foundation
    provides: "src/WinMouse.ahk Phase-1 region (global Cfg envelope, LoadConfig, line-162 marker), scripts/check-foundation.sh"
  - phase: 02-hook-engine
    provides: "02-01: check-foundation.sh checks 12-20 (EXPECTED-RED p2_red) + the pinned check-20 ' up'-hotkey regex + docs/PHASE2-TEST-PROTOCOL.md"
provides:
  - "src/WinMouse.ahk Phase-2 region: global State (incl. State.Pressed Map), bare InstallKeybdHook, NumpadOffAlias, TriggerIndex, PressKey normalizer, HkPrefix"
  - "RegisterTriggers() — Pattern 1 + Pitfall-2 up-edge guard: per-binding try/catch, both NumLock name families, $-forced literal $^/$!/$+ + dynamic key name, paired ' up' -> TriggerUpHandler"
  - "TriggerHandler (Critical -1 + State.Pressed edge guard + single-flight check + one-slot State.Job handoff), TriggerUpHandler (Critical -1 + State.Pressed clear)"
  - "RegisterPanic() + PanicHandler — Pattern 2: $Pause AND $CtrlBreak, synchronous State.Abort:=true under Critical -1, always-armed/swallowed"
  - "the exact per-binding Cfg.bindings field schema RegisterTriggers consumes (documented below)"
affects: [02-03 (WorkerTick/Watchdog finalize — consumes State.Job/State.Running/State.Abort/State.Heartbeat/State.HooksLost; flips checks 12-20 p2red->fail), Phase 3 (injector — modifier-release-on-abort contract), Phase 4 (sequence engine — replaces worker stub body), Phase 6 (tray — consumes State.HooksLost)]

# Tech tracking
tech-stack:
  added: []
  patterns:
    - "AHK-native keyboard hook only: InstallKeybdHook + $-prefixed dynamic Hotkey() from Cfg.bindings (NO SetWindowsHookEx DllCall, NO separate hook process — CLAUDE.md built-in-primitives mandate)"
    - "Hook-discipline invariant: every hook-fired handler (TriggerHandler/TriggerUpHandler/PanicHandler) does ONLY Critical -1 + atomic flag/pressed-edge/one-slot write — zero blocking tokens (Pitfall 1)"
    - "TRIG-04 two-orthogonal-guards: (1) State.Pressed per-trigger key-down-edge guard set on down / cleared by a paired ' up' event-driven hotkey (THIS plan); (2) worker State.Running single-flight (Plan 02-03)"
    - "Validated-modifier switch emits literal $^/$!/$+ prefix while keeping the numpad key NAME dynamic from Cfg.bindings (canonical Pattern 1 token shape; gate-anchorable)"

key-files:
  created: []
  modified:
    - "src/WinMouse.ahk (additive Phase-2 region appended at EOF; lines 1-295 byte-frozen)"

key-decisions:
  - "Per-binding Cfg.bindings schema RegisterTriggers consumes: { \"name\": <string>, \"mod\": \"^\"|\"!\"|\"+\", \"key\": <NumLock-ON numpad name e.g. \"Numpad1\">, \"steps\": [...] }. mod = AHK neutral modifier symbol (^=Ctrl either side, !=Alt, +=Shift); key = NumLock-ON name, OFF-family alias derived in code via NumpadOffAlias. b[\"mod\"]/b[\"key\"]/b[\"name\"] Map-style access (matches Phase-1 envelope check style). steps[] is opaque to Phase 2 (consumed by Plan 02-03 worker / Phase 4)."
  - "Rule 3 deviation: the plan's verbatim skeleton built `onHk := \"$\" mod on; Hotkey onHk` (variable prefix). Gate checks 13/15 (authored Wave-1, 02-01) grep for a LITERAL `Hotkey \"$...` / `Hotkey \"$[\\^!+]...` token; a variable prefix does not satisfy them. Resolved by a `switch mod` (mod already validated to ^/!/+) emitting literal \"$^\"/\"$!\"/\"$+\" prefixes — semantically identical to `\"$\" mod`, keeps the key name dynamic, matches RESEARCH.md Pattern 1's illustrative `Hotkey \"$^Numpad1\", TriggerHandler`."
  - "#Include acceptance grep refined: plan said `grep -c '#Include' == 1`, but the byte-frozen Phase-1 region already contains 4 comment mentions of #Include + 1 real directive (count 5, identical to HEAD). Single-exe invariant verified via `grep -cE '^[[:space:]]*#Include' == 1` and `sed -n '296,$p' | grep -c '#Include' == 0` (zero added by Phase-2)."

patterns-established:
  - "HkPrefix(mod) helper: maps a validated neutral modifier to its literal $-forced prefix; throws ValueError on anything else (defence-in-depth, also caught by RegisterTriggers per-binding try/catch — Pitfall 6)"
  - "PressKey(hk): pure-string normalizer (strip leading $, strip trailing /i ' up') so a key's down + up edge map to the SAME State.Pressed slot — no I/O, not a forbidden token"

requirements-completed: [TRIG-01, TRIG-02, TRIG-03, TRIG-04, SAFE-01]

# Metrics
duration: 11min
completed: 2026-05-19
---

# Phase 2 Plan 02: Hook Engine Trigger + Panic Source Summary

**Appended the product spine to `src/WinMouse.ahk`: a `$`-forced AHK-native keyboard-hook trigger/panic engine driven by `Cfg.bindings` — both NumLock name families per binding, the load-bearing TRIG-04 Pitfall-2 `State.Pressed` up-edge guard via a paired `' up'` hotkey, and a dual `$Pause`/`$CtrlBreak` synchronous-abort panic — all hook handlers token-clean under `Critical -1`; checks 12-17 + 20 turned GREEN, Phase-1 region byte-frozen.**

## Performance

- **Duration:** ~11 min
- **Started:** 2026-05-19 (Phase 02 Wave 2)
- **Completed:** 2026-05-19
- **Tasks:** 2 (both `type=auto`, autonomous, no checkpoints)
- **Files modified:** 1 (`src/WinMouse.ahk`, additive only)

## Accomplishments

- **Task 1** appended below the Phase-1 region (at EOF, line 296+): `global State` (incl. `State.Pressed := Map()`), bare `InstallKeybdHook` at column 0, `NumpadOffAlias` (A4: digits + `NumpadDot` only — `NumpadDiv/Mult/Sub/Add/Enter` are NumLock-independent so single-name), `TriggerIndex`, `PressKey()` normalizer, `HkPrefix()`, `RegisterTriggers()`, `TriggerHandler`, `TriggerUpHandler`, and the `RegisterTriggers()` call. → checks 12,13,14,15,17,20 GREEN.
- **Task 2** appended `RegisterPanic()` (`$Pause` + `$CtrlBreak` → `PanicHandler`), `PanicHandler` (`Critical -1` + `State.Abort := true`), and the `RegisterPanic()` call, immediately after the `RegisterTriggers()` call. → check 16 GREEN; check 17 stays GREEN with all three handler bodies scanned.
- **Phase-1 region byte-frozen:** lines 1-295 md5 unchanged across both tasks. The line-162 marker text intact; all Phase-2 source additive at EOF. `build.bat` untouched; no new `#Include` (single-exe invariant holds).
- **Gate state after plan:** `check-spike.sh` exit 0; `check-foundation.sh` exit 0 with 18 PASS (1-17, 20) + 2 EXPECTED-RED (18-19, delivered by Plan 02-03).

## Per-binding Cfg.bindings field schema (consumed by RegisterTriggers — authoritative)

```
{
  "name": <string>,                 ; human label; used only in error diagnostics
  "mod":  "^" | "!" | "+",          ; AHK NEUTRAL modifier symbol:
                                    ;   ^ = Ctrl (LCtrl OR RCtrl)
                                    ;   ! = Alt  (LAlt  OR RAlt)
                                    ;   + = Shift (LShift OR RShift)
  "key":  <NumLock-ON numpad name>, ; e.g. "Numpad1".."Numpad9","Numpad0",
                                    ;   "NumpadDot","NumpadDiv","NumpadMult",
                                    ;   "NumpadSub","NumpadAdd","NumpadEnter"
  "steps": [ ... ]                  ; OPAQUE to Phase 2 — consumed by the
                                    ;   Plan 02-03 worker stub / Phase 4 engine
}
```

- Access form is Map-style (`b["mod"]`, `b["key"]`, `b["name"]`) — matches the Phase-1 envelope-check style (`data["bindings"]`). cJson `JSON.Load` yields Map-backed objects.
- The NumLock-OFF alias is **derived in code**, never authored: `NumpadOffAlias` maps `Numpad0→NumpadIns, Numpad1→NumpadEnd, Numpad2→NumpadDown, Numpad3→NumpadPgDn, Numpad4→NumpadLeft, Numpad5→NumpadClear, Numpad6→NumpadRight, Numpad7→NumpadHome, Numpad8→NumpadUp, Numpad9→NumpadPgUp, NumpadDot→NumpadDel`. Keys absent from this map (`NumpadDiv/Mult/Sub/Add/Enter`) are NumLock-independent and register a single name only (A4 / RESEARCH.md).
- Invalid `mod` (not exactly `^`/`!`/`+`) → that single binding is skipped via per-binding `try/catch`, accumulated, surfaced ONCE via an off-hook startup `MsgBox` (Pitfall 6). Valid bindings + the panic key still arm.
- **For Plan 02-01's protocol example and Plan 02-03:** this is the finalized schema referenced by the `TODO — see Plan 02 SUMMARY` marker in `docs/PHASE2-TEST-PROTOCOL.md`.

## Pre-edit md5 of lines 1-295 (Phase-1 byte-freeze anchor)

```
9268f2bf9db99dc28534cb4b6dc83a7d   (sed -n '1,295p' src/WinMouse.ahk | md5sum)
```

Verified UNCHANGED after Task 1 and after Task 2. File grew 295 → 506 lines (all additive Phase-2 region).

## Exact `' up'`-hotkey registration line shape + State.Pressed/PressKey normalization

The paired key-UP hotkey is registered with this literal shape (six occurrences — three modifier branches × {ON name, OFF alias}):

```ahk
Hotkey "$^" on " up",                 TriggerUpHandler   ; ^ NumLock-ON
Hotkey "$^" NumpadOffAlias[on] " up", TriggerUpHandler   ; ^ NumLock-OFF
Hotkey "$!" on " up",                 TriggerUpHandler   ; ! NumLock-ON
Hotkey "$!" NumpadOffAlias[on] " up", TriggerUpHandler   ; ! NumLock-OFF
Hotkey "$+" on " up",                 TriggerUpHandler   ; + NumLock-ON
Hotkey "$+" NumpadOffAlias[on] " up", TriggerUpHandler   ; + NumLock-OFF
```

- **check-20 (b2) regex (pinned by 02-01-SUMMARY):**
  `Hotkey[[:space:]].*\\?"[[:space:]]+up\\?"?,[[:space:]]*TriggerUpHandler|Hotkey[[:space:]].*[[:space:]]up",[[:space:]]*TriggerUpHandler`
  — the **second alternation branch** matches our line shape (`Hotkey ` … ` up",` `TriggerUpHandler`). **No regex widening was required** — the 02-01 pinned regex matches as-is; Plan 02-03's finalize keeps this exact regex.
- **State.Pressed / PressKey normalization:** `PressKey(hk)` strips a leading `"$"` and a case-insensitive trailing `[ \t]+up$`, so a key's down hotkey (`$^Numpad1`) and its up hotkey (`$^Numpad1 up`) normalize to the SAME slot key (`^Numpad1`). `TriggerHandler` reads `State.Pressed[k]` and, on the initial down edge, sets `State.Pressed[k] := true` (auto-repeat down then returns immediately); `TriggerUpHandler` clears `State.Pressed[PressKey(ThisHotkey)] := false` on the genuine key-up — re-arming the next deliberate press. This is the "ignore OS auto-repeat UNTIL the key-up transition" guarantee, orthogonal to the Plan 02-03 worker `State.Running` single-flight gate.

## Gate checks turned GREEN (this plan)

| Check | Status | Delivered by |
|-------|--------|--------------|
| 12 InstallKeybdHook present | GREEN | Task 1 |
| 13 $-forced hook hotkey; no ~ on triggers (NOTE 1) | GREEN | Task 1 |
| 14 both NumLock name families (TRIG-03) | GREEN | Task 1 |
| 15 no * wildcard; single-modifier $mod construct (NOTE 1) | GREEN | Task 1 |
| 16 $Pause + $CtrlBreak + synchronous .Abort := true (SAFE-01, NOTE 2) | GREEN | Task 2 |
| 17 no blocking token in Trigger/TriggerUp/Panic handler bodies (Pitfall 1) | GREEN | Task 1 (Trigger/TriggerUp) + Task 2 (Panic) |
| 20 TRIG-04 up-edge guard: paired ' up' -> TriggerUpHandler + State.Pressed set/clear (Pitfall 2) | GREEN | Task 1 |

- **Checks 18-19 remain EXPECTED-RED** (counted in the `p2_red` counter — not a failure; `check-foundation.sh` still exits 0). Delivered by **Plan 02-03**: check 18 = `SetTimer Watchdog` + `InstallKeybdHook true,true` re-arm + `HooksLost` + `Heartbeat`; check 19 = worker `Running := true` + `if (...Running)` single-flight gate. Plan 02-03's finalize task also flips the whole 12-20 set from `p2red()` to `fail()` (mirrors Phase-1 Plan 01-03's checks 8-9 finalize).
- Checks 1-11 (Phase-1) byte-unchanged and still PASS; `check-spike.sh` (Phase 0) still exit 0.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 3 - Blocking issue] Verbatim skeleton's variable hotkey prefix did not satisfy the plan's own mandatory gate checks 13/15**

- **Found during:** Task 1 (first `check-foundation.sh` run after appending the verbatim skeleton)
- **Issue:** The plan's verbatim Pattern-1 skeleton built `onHk := "$" mod on` then `Hotkey onHk, TriggerHandler`. Gate check 13 greps `Hotkey[[:space:]]*[("][[:space:]]*"?\$` (a literal `Hotkey "$…`) and check 15 greps `Hotkey[[:space:]]*[("][[:space:]]*"?\$[\^!+]` (a literal modifier symbol immediately after `$`). A variable prefix emits no such literal token, so checks 13 and 15 stayed RED — but the plan's Task-1 `acceptance_criteria` and `<interfaces>` block explicitly REQUIRE `Check 13 GREEN` and `Check 15 GREEN` (the Wave-1 02-01 gate contract pinned `Hotkey "$..."` / `Hotkey "$[\^!+]...`). The verbatim code could not satisfy the plan's own acceptance gate.
- **Fix:** Added an `HkPrefix(mod)` helper and a `switch mod` in `RegisterTriggers()` (mod is already validated to exactly `^`/`!`/`+` by the existing guard) that registers with a LITERAL `"$^"` / `"$!"` / `"$+"` prefix while keeping the numpad key NAME dynamic from `Cfg.bindings`. Semantically identical to `"$" mod on`; matches RESEARCH.md Pattern 1's illustrative `Hotkey "$^Numpad1", TriggerHandler` and the canonical token shape. No `~`, no `*`, neutral modifier, both numpad families, paired `' up'` all preserved.
- **Files modified:** `src/WinMouse.ahk` (Task 1 region only; Phase-1 region untouched — md5 unchanged)
- **Commit:** `c1b1f7b`

**2. [Rule 3 - Documentation] `#Include`-count acceptance grep conflicts with the byte-freeze constraint**

- **Found during:** Task 1 acceptance verification
- **Issue:** Acceptance criterion `grep -c '#Include' src/WinMouse.ahk` equals 1 fails because the BYTE-FROZEN Phase-1 region already contains 4 comment-only mentions of `#Include` plus the 1 real directive (count = 5, identical to `HEAD`). The same plan forbids modifying lines 1-295, so the literal grep is unsatisfiable by design.
- **Fix:** No code change (would violate the byte-freeze). The criterion's INTENT — "no NEW #Include / single-exe invariant" — is verified instead via `grep -cE '^[[:space:]]*#Include' == 1` (one real directive) and `sed -n '296,$p' | grep -c '#Include' == 0` (zero added by the Phase-2 region). `build.bat` unchanged. Invariant fully holds; only the over-literal acceptance grep is refined (recorded here for Plan 02-03 consistency).
- **Files modified:** none
- **Commit:** n/a (documentation refinement)

## Authentication Gates

None — no auth-gated tooling involved (static-gate / grep verification only; no AHK runtime on the Linux dev box).

## Known Stubs

None introduced by this plan. The worker single-flight gate (`State.Running` open/close) and the watchdog (`State.Heartbeat`/`HooksLost`/Force-re-arm) are intentionally NOT in this plan — they are Plan 02-03's scope (checks 18-19 EXPECTED-RED by design, the documented wave-deferral). `State.Job`/`State.Running`/`State.Heartbeat`/`State.HooksLost` members are defined here so Plan 02-03 wires the off-hook worker against a stable contract; this is the intended cross-plan handoff, not a stub.

## Threat Flags

None. All Phase-2 surface is within the plan's `<threat_model>`: the keyboard hook (T-02-01/02 — handlers token-clean under Critical -1, check 17 GREEN), $Pause/$CtrlBreak panic (T-02-03 — $-forced, non-~, checks 13/16 GREEN), per-binding try/catch (T-02-04 GREEN), no ~ on triggers (T-02-06 GREEN), State.Pressed up-edge guard (T-02-07 — check 20 GREEN). T-02-05 (Ctrl+NumLock spurious-Pause) is the explicitly user-accepted fail-safe edge — no code mitigation by locked decision (no GetKeyState("NumLock") guard added; acceptance `NO_GUARD` confirmed).

## Self-Check: PASSED

- FOUND: src/WinMouse.ahk (506 lines; Phase-2 region appended at EOF)
- FOUND: .planning/phases/02-hook-engine/02-02-SUMMARY.md
- FOUND: commit c1b1f7b (Task 1)
- FOUND: commit 4bbb7d6 (Task 2)
- Phase-1 md5 lines 1-295 == 9268f2bf9db99dc28534cb4b6dc83a7d (unchanged)
- check-spike.sh exit 0; check-foundation.sh exit 0 (18 PASS incl. 12-17+20; 18-19 EXPECTED-RED)
- 1 real #Include directive; 0 added by Phase-2; build.bat unchanged

---
*Phase: 02-hook-engine*
*Completed: 2026-05-19*
