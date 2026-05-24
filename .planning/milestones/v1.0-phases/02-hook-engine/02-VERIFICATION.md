---
phase: 02-hook-engine
verified: 2026-05-19T00:00:00Z
status: human_needed
score: 20/20 static gate checks PASS; 5/5 roadmap success criteria statically contracted; all behavioral SCs operator-gated by design
overrides_applied: 0
human_verification:
  - test: "SC-1 (global focus-steal + anti-clobber): On the real Win10 Enterprise 2016 LTSB build-14393 target as a standard user, build WinMouse.exe via build.bat (unchanged from Phase 1), hand-write a winmouse.config.json with at least one modifier+numpad binding (e.g. { 'version':1, 'bindings':[{'name':'P2-OP','mod':'^','key':'Numpad1','steps':[]}] }), launch WinMouse.exe, focus Notepad, press the modifier+numpad combo. Confirm: (a) binding fired while Notepad was focused; (b) combo was swallowed (not leaked into Notepad). Then press the bare numpad key alone and confirm it types/passes through untouched. Follow docs/PHASE2-TEST-PROTOCOL.md steps 8-11."
    expected: "Binding fires while Notepad is focused (global WH_KEYBOARD_LL hook). Combo does NOT appear in Notepad (swallowed, no ~). Bare numpad key types normally (no modifier match, passes through). SC-1 PASS."
    why_human: "Global hook behavior and swallow/pass-through semantics require a running WH_KEYBOARD_LL hook on the real Win10 1607 LTSB target. Cannot be verified by static grep. AHK exe cannot be built or run on Linux (no toolchain, no Wine)."
  - test: "SC-2 (NumLock independence): With NumLock ON press the armed trigger and confirm it fires. Toggle NumLock OFF and press the same physical trigger again. Confirm it fires identically. Follow docs/PHASE2-TEST-PROTOCOL.md steps 12-13."
    expected: "Trigger fires with NumLock ON and again with NumLock OFF. Both the NumLock-ON (e.g. Numpad1) and NumLock-OFF (e.g. NumpadEnd) name families are bound to TriggerHandler via NumpadOffAlias. SC-2 PASS."
    why_human: "OS-level NumLock scancode/extended-key behavior requires the physical target. The static gate verifies both name families are present in source (check 14 PASS) but cannot prove they match on real hardware under both NumLock states."
  - test: "SC-3 (TRIG-04 exactly-once: three sub-results): (SC-3a) Press and HOLD the trigger key continuously for ~5-10 seconds while the stub takes ~1 s. Confirm the stub ran EXACTLY ONCE — not per-auto-repeat and not a second time after the stub completed while the key was still held. (SC-3b) Release the key, then deliberately press again — confirm a SECOND run fires. (SC-3c) While a stub sequence is running, rapidly re-press the same and a different trigger — confirm the re-presses are dropped. Follow docs/PHASE2-TEST-PROTOCOL.md steps 14-16."
    expected: "SC-3a: exactly one run (State.Pressed up-edge guard prevents OS auto-repeat from firing a 2nd run — Pitfall 2 prevented). SC-3b: second run fires after release (State.Pressed cleared by TriggerUpHandler — re-arm works). SC-3c: re-presses dropped (State.Running single-flight gate). All three sub-results PASS."
    why_human: "OS auto-repeat behavior, exact timing of stub completion vs key hold, and single-flight gate behavior are only observable on the running exe. Static gate check 20 verifies the up-edge guard is present but cannot prove it fires correctly on hardware."
  - test: "SC-4 (panic — five sub-observations): (SC-4a) Press Pause/Break while idle — confirm swallowed no-op. (SC-4b) Press panic during a running stub — confirm prompt abort. (SC-4c) Press panic during a bounded WAIT in the stub — confirm it still aborts. (SC-4d) Hold Ctrl, press panic — confirm panic still fires ($CtrlBreak registered). (SC-4e) Record Ctrl+NumLock interaction: with Ctrl held, toggle NumLock and note whether a spurious abort occurs — this is a KNOWN/ACCEPTED documented fail-safe edge, NOT a defect. Follow docs/PHASE2-TEST-PROTOCOL.md steps 17-21."
    expected: "SC-4a: Pause swallowed, no effect. SC-4b: stub aborts promptly. SC-4c: wait aborts promptly. SC-4d: Ctrl+Pause fires as CtrlBreak, abort confirmed. SC-4e: Ctrl+NumLock spurious-abort interaction recorded (accepted fail-safe — not a defect). SC-4 PASS."
    why_human: "Panic timing, synchronous abort signal delivery through the hook callback, mid-wait abort, and Ctrl+CtrlBreak keycode behavior require the running exe on the physical target."
  - test: "SC-5 (30-minute soak + auto re-arm): Leave WinMouse armed and trigger it periodically for 30 minutes under normal load. Confirm: (a) hotkeys AND panic still fire at the end (hook not silently dropped, or auto-re-armed transparently); (b) HooksLost was NEVER falsely set during normal operation; (c) no perceptible input hiccup attributable to the periodic Watchdog InstallKeybdHook(true,true) re-arm. Also record the HKCU\\Control Panel\\Desktop\\LowLevelHooksTimeout registry value (or 'absent — OS default'). Follow docs/PHASE2-TEST-PROTOCOL.md steps 22-25 and the Diagnostic step."
    expected: "Hotkeys and panic still fire after 30 min. HooksLost never falsely set in normal operation. No perceptible input hiccup from the watchdog. LowLevelHooksTimeout value recorded. SC-5 PASS."
    why_human: "Silent hook removal is an OS-level, time-dependent behavior that can only be observed on the real target under sustained load. HooksLost inference semantics require on-target observation. Static gate check 18 verifies the source contract for unconditional Force re-arm (PASS) but cannot prove a genuinely dropped hook is re-armed on real hardware."
---

# Phase 2: Hook Engine Verification Report

**Phase Goal:** Build and harden the product's spine in isolation — an AHK-native global keyboard hook (which IS WH_KEYBOARD_LL) that detects modifier+numpad triggers and the panic key fast enough never to be silently dropped, fires while any other app is focused, behaves correctly regardless of NumLock state, runs once per press, single-flights, and self-heals if Windows silently drops the hook.
**Verified:** 2026-05-19T00:00:00Z
**Status:** human_needed
**Re-verification:** No — initial verification

---

## Verification Model

Phase 2 follows the same bimodal proof-substitute model established in Phases 0 and 1, explicitly designed into this phase per 02-VALIDATION.md. The dev environment is Linux with no AutoHotkey toolchain and no Wine:

- **Statically verifiable in-repo** — the source contract (hook install, handler discipline, trigger patterns, panic, single-flight, watchdog), static gate, and operator protocol are all grep-assertable on Linux. The automated truth is `bash scripts/check-foundation.sh` (ALL 20 checks PASS, exit 0) and `bash scripts/check-spike.sh` (all 10 PASS, exit 0 — Phase 0 regression guard).
- **Operator-verified on the Windows target (human_needed by design)** — SC-1 (global focus-steal), SC-2 (NumLock independence), SC-3 (TRIG-04 exactly-once with held-key up-edge guard), SC-4 (panic timing and Ctrl+CtrlBreak edge), and SC-5 (30-min soak + watchdog re-arm) require the physical Win10 1607 LTSB target. Their absence from in-repo evidence is NOT a gap — it is the hard-gate model documented in `docs/PHASE2-TEST-PROTOCOL.md`.

`status: human_needed` is the correct and expected outcome until the operator returns the filled RESULTS TEMPLATE from `docs/PHASE2-TEST-PROTOCOL.md`.

---

## Goal Achievement

### Observable Truths (Roadmap Success Criteria)

| # | Truth (Roadmap Success Criterion) | Status | Evidence |
|---|-----------------------------------|--------|----------|
| SC-1 | modifier+numpad fires while another app is focused; bare numpad passes through | HUMAN NEEDED | Static: `$`-forced Hotkey registrations (no `~`) proven by check 13 PASS. `InstallKeybdHook` present (check 12 PASS). `TriggerHandler` dispatches without blocking (check 17 PASS). Behavioral proof requires target. |
| SC-2 | trigger fires with NumLock both ON and OFF | HUMAN NEEDED | Static: `NumpadOffAlias` maps all 11 digit/dot keys; both name families present in source (check 14 PASS). `RegisterTriggers` registers both families per binding. Behavioral proof requires target. |
| SC-3 | held trigger fires EXACTLY ONCE (up-edge guard); re-press after release fires again; re-press while running dropped (single-flight) | HUMAN NEEDED | Static: `State.Pressed` up-edge guard (check 20 PASS): `State.Pressed[k] := true` on down, `State.Pressed[PressKey(ThisHotkey)] := false` on up via paired `" up"` -> `TriggerUpHandler`. Worker single-flight gate (check 19 PASS): `State.Running := true` closes gate, `finally` opens it. Behavioral proof (held-key > stub duration) requires target. |
| SC-4 | panic sets abort synchronously inside the hook callback and swallows the key | HUMAN NEEDED | Static: `"$Pause"` + `"$CtrlBreak"` both registered to `PanicHandler` (check 16 PASS). `PanicHandler`: `Critical -1` + `State.Heartbeat` bump + `State.Abort := true` only — no blocking token (check 17 PASS, no `~` = swallowed). Behavioral latency/timing requires target. |
| SC-5 | hotkeys + panic still fire after 30 min; silently dropped hook auto-re-armed and surfaced as HooksLost | HUMAN NEEDED | Static: `SetTimer Watchdog, 3000` + `InstallKeybdHook true, true` as first Watchdog statement (UNCONDITIONAL, before any `if`) + `HooksLost` member + `Heartbeat` (check 18 PASS). `HooksLost` debounced with `HooksLostNotified`. CR-01: heartbeat bumped on EVERY hook invocation before any early return (verified: line 513 before line 516 early-return). Behavioral soak requires target. |

**Static Score:** 0/5 roadmap SCs are purely statically verifiable (all 5 have behavioral components requiring the target).
**Operator-gated:** 5/5 behavioral SCs pending operator return.
**Static contract:** 20/20 gate checks PASS — the source contract for ALL behavioral SCs is fully met.

---

### Must-Have Truths (from PLAN frontmatter — all 3 plans)

#### Plan 02-01 Must-Haves

| # | Truth | Status | Evidence |
|---|-------|--------|----------|
| 1 | scripts/check-foundation.sh contains Phase-2 checks 12-20 anchored to executable AHK lines | VERIFIED | `bash scripts/check-foundation.sh` reports checks 12-20 PASS, exit 0. All 9 check labels present. Anchored to executable AHK lines (grep tokens: `InstallKeybdHook`, `Hotkey "$...`, `Numpad[0-9]`, etc.). |
| 2 | Check 17 extracts AND scans TriggerHandler, TriggerUpHandler AND PanicHandler bodies | VERIFIED | `for fn in TriggerHandler TriggerUpHandler PanicHandler` present in check-17 awk block. WR-03R: awk now emits sanitized body (`print c`, not `print $0`) so comment/string tokens do not false-fail. Verified by REVIEW.md iteration-3 injection tests (5 cases). |
| 3 | Check 20 asserts the TRIG-04 Pitfall-2 up-edge guard: paired ' up' hotkey -> TriggerUpHandler AND State.Pressed set/clear | VERIFIED | Check 20 PASS. Asserts: (a) `^TriggerUpHandler\(` defined, (b) `Hotkey.* up",[[:space:]]*TriggerUpHandler` routing, (c) `State.Pressed[...] := true` AND `:= false`. All five conditions confirmed in source. |
| 4 | Phase-2 checks are EXPECTED-RED until their delivering wave (p2_red mechanism, not hard-failing) | VERIFIED (historical) | Plan 02-01 SUMMARY confirms: p2_red counter + p2red() helper added; Phase-2 RED was informational only, exit 0 preserved. This mechanism was correctly removed by Plan 02-03 (P2RED_GONE confirmed). |
| 5 | Phase 1 checks 1-11 still PASS and Phase 0 check-spike.sh still exits 0 | VERIFIED | `bash scripts/check-foundation.sh`: checks 1-11 all PASS. `bash scripts/check-spike.sh`: all 10 PASS, exit 0. No regression. |
| 6 | docs/PHASE2-TEST-PROTOCOL.md exists with HARD GATE banner, human_needed, RESULTS TEMPLATE, and all behavioral scenarios; SC-3 explicitly verifies held-beyond-stub-duration + re-press-after-release | VERIFIED | File exists (676-line protocol). HARD GATE banner present. `human_needed` present. `RESULTS TEMPLATE` present. All 5 scenario keywords confirmed (focus, NumLock, exactly, panic, soak). SC-3a/b/c fillable sub-result lines confirmed. Ctrl+NumLock and LowLevelHooksTimeout present. |

#### Plan 02-02 Must-Haves

| # | Truth | Status | Evidence |
|---|-------|--------|----------|
| 1 | Keyboard hook unconditionally installed at startup (InstallKeybdHook) | VERIFIED | Line 342: bare `InstallKeybdHook` at column 0. Check 12 PASS. |
| 2 | Each Cfg.bindings entry registers $-forced exactly-one-modifier + numpad hook hotkey for BOTH NumLock name families AND a paired ' up' hotkey to TriggerUpHandler | VERIFIED | `HkPrefix(mod)` emits literal `$^`/`$!`/`$+`. `NumpadOffAlias` maps all 11 digit/dot keys. `Hotkey onHk " up", TriggerUpHandler` (line 474) and `Hotkey offHk " up", TriggerUpHandler` (line 485) confirmed. Check 14 PASS. Check 20 PASS. |
| 3 | TRIG-04 up-edge guard: held trigger fires EXACTLY ONCE on initial key-down edge; OS auto-repeat suppressed by State.Pressed until genuine key-up clears it | VERIFIED (static) | `State.Pressed[k] := true` (line 518) on initial down; `if (State.Pressed.Has(k) && State.Pressed[k]) return` (line 515) on auto-repeat; `State.Pressed[PressKey(ThisHotkey)] := false` (line 533) in TriggerUpHandler. Check 20 PASS. Behavioral proof of held-key-fires-once requires operator. |
| 4 | Matched triggers swallowed (no ~); bare/extra-modifier numpad passes through; no * wildcard; no #HotIf | VERIFIED | No `~` on any Hotkey (NO_TILDE confirmed). No `*` wildcard (check 15 PASS). No `#HotIf` (NO_HOTIF confirmed). Check 13/15 PASS. |
| 5 | TriggerHandler: Critical -1 + pressed-edge guard + single-flight check + one-slot Job handoff ONLY; TriggerUpHandler: Critical -1 + State.Pressed clear ONLY; PanicHandler: Critical -1 + State.Abort:=true ONLY; none contains blocking token | VERIFIED | Check 17 PASS (awk body extraction + sanitized forbidden-token scan). CR-01: `State.Heartbeat := A_TickCount` present in all three handlers BEFORE any early return (lines 513/532/561). Handler bodies: TriggerHandler (lines 502-522), TriggerUpHandler (lines 529-534), PanicHandler (lines 558-563) — all token-clean. |
| 6 | Panic registered as BOTH $Pause AND $CtrlBreak | VERIFIED | Lines 550-551: `Hotkey "$Pause", PanicHandler` and `Hotkey "$CtrlBreak", PanicHandler`. Check 16 PASS. No NumLock disambiguation guard (NO_GUARD confirmed — accepted fail-safe edge per 02-CONTEXT.md). |
| 7 | Phase-1 region (lines 1-295) byte-for-byte unchanged | VERIFIED | `sed -n '1,295p' src/WinMouse.ahk | md5sum` = `9268f2bf9db99dc28534cb4b6dc83a7d` — matches the pre-edit anchor recorded in 02-02-SUMMARY.md and confirmed in 02-03-SUMMARY.md. |

#### Plan 02-03 Must-Haves

| # | Truth | Status | Evidence |
|---|-------|--------|----------|
| 1 | Off-hook SetTimer WorkerTick drains State.Job, closes single-flight gate, polls State.Abort, always clears State.Running + calls ReleaseHeldModifiers_Stub() in finally | VERIFIED | `WorkerTick` (lines 581-611): `if (State.Running || !State.Job) return`; `State.Running := true`; `loop 20 { if (State.Abort) break; Sleep 50 }`; `finally { ReleaseHeldModifiers_Stub(); State.Running := false }`. Check 19 PASS. CONTRACT_OK confirmed. |
| 2 | Watchdog unconditionally calls InstallKeybdHook(true, true) (defensive Force re-arm) and best-effort-infers HooksLost from heartbeat staleness | VERIFIED | `Watchdog()` (lines 634-669): FIRST statement is `InstallKeybdHook true, true` (line 636, before any `if`). `silentMs > 120000` heuristic + `A_TimeIdle` + `HooksLostNotified` debounce. UNCOND_OK confirmed (re-arm precedes first `if`). Check 18 PASS. |
| 3 | ReleaseHeldModifiers_Stub() exists as the modifier-release-on-abort CONTRACT hook point | VERIFIED | Lines 617-622: `ReleaseHeldModifiers_Stub()` defined with intentionally empty body + explanatory comment. Called from `WorkerTick`'s `finally` block (line 608). CONTRACT_OK confirmed. |
| 4 | Static gate checks 12-20 flipped from EXPECTED-RED (p2red) to MUST-PASS (fail) | VERIFIED | All 9 checks 12-20 now use `fail()` (verified for each n in 12..20). `p2red` invocations gone (P2RED_GONE). `p2_red=0` counter removed. `MUST-PASS` wording present. Self-banner preserved. Exit gate unchanged (`[ "$fails" -eq 0 ] && [ "$expected_red" -eq 0 ]`). |
| 5 | TRIG-04 up-edge guard (Plan 02-02: paired ' up' hotkey + State.Pressed set/clear) and check 20 remain GREEN — not regressed by Plan 02-03 | VERIFIED | Check 20 PASS confirmed after Plan 02-03 source added. Plan 02-02 trigger/up-handler code (lines 499-534) not touched by Plan 02-03. UPGUARD_OK confirmed. Negative test 2 in 02-03-SUMMARY proves exit 1 when TriggerUpHandler removed. |
| 6 | Phase-1 region (lines 1-295) byte-for-byte unchanged; all Phase-2 source additive at EOF | VERIFIED | md5 = `9268f2bf9db99dc28534cb4b6dc83a7d` (unchanged). File grew 295 → 506 (Plan 02-02) → 609 (Plan 02-03) → 677 lines (review fixes). All Phase-2 source is additive at EOF. No new `#Include` (0 in Phase-2 region). `build.bat` unchanged. |

---

### Required Artifacts

| Artifact | Expected | Lines | Status | Details |
|----------|----------|-------|--------|---------|
| `src/WinMouse.ahk` | Foundation (Phase 1, lines 1-295, byte-frozen) + Phase-2 hook engine (lines 296+): State, InstallKeybdHook, NumpadOffAlias, TriggerIndex, PressKey, HkPrefix, RegisterTriggers, TriggerHandler, TriggerUpHandler, RegisterPanic, PanicHandler, WorkerTick, ReleaseHeldModifiers_Stub, Watchdog, SetTimer wirings | 677 | VERIFIED | Exists. Phase-1 md5 `9268f2bf9db99dc28534cb4b6dc83a7d` (byte-frozen). Phase-2 region additive at EOF. All required symbols present and substantive. |
| `scripts/check-foundation.sh` | Finalized Phase-1+2 static gate: 20 checks ALL MUST-PASS; p2red mechanism removed; MUST-PASS wording; self-banner preserved | 479 | VERIFIED | Exists. `bash scripts/check-foundation.sh` exits 0 with 20/20 PASS. p2red gone. Checks 12-20 use `fail()`. MUST-PASS wording present. Self-banner intact. |
| `docs/PHASE2-TEST-PROTOCOL.md` | On-target operator protocol: HARD GATE + human_needed banner; all 5 SC scenarios; SC-3 three fillable sub-results; Ctrl+NumLock accepted edge; LowLevelHooksTimeout diagnostic; fillable RESULTS TEMPLATE | >200 | VERIFIED | Exists. All required elements confirmed: HARD GATE, human_needed, RESULTS TEMPLATE, SC-3a/b/c, Ctrl+NumLock, LowLevelHooksTimeout, 30-min soak, HooksLost, build.bat reference. |

---

### Key Link Verification

| From | To | Via | Status | Details |
|------|----|-----|--------|---------|
| `RegisterTriggers()` | `Cfg.bindings` | `for b in Cfg.bindings` → `b["mod"]`/`b["key"]` Map-style access | WIRED | Lines 413+: iterates `Cfg.bindings`; accesses `b["mod"]`/`b["key"]`/`b["name"]`; WR-02 shape guard before indexing; per-binding try/catch (Pitfall 6). |
| `TriggerHandler` / `TriggerUpHandler` / `PanicHandler` | `global State` | `Critical -1` + atomic flag/one-slot/pressed-edge write only | WIRED | All three handlers: `global State` declaration + `Critical -1` as first statement. No blocking work. Check 17 PASS. |
| `TriggerHandler` (down) + `TriggerUpHandler` (up) | `State.Pressed[<combo>]` | `PressKey()` normalization: strip `$` prefix + `/i up$` suffix so down/up edges map to same slot | WIRED | `PressKey(hk)` lines 363-369. Down: line 515 guard + 518 set. Up: line 533 clear. Check 20 PASS. |
| `RegisterPanic()` | `PanicHandler` | `Hotkey "$Pause", PanicHandler` + `Hotkey "$CtrlBreak", PanicHandler` | WIRED | Lines 550-551. Both literal strings present. Check 16 PASS. |
| `WorkerTick()` | `State.Job / State.Running / State.Abort` | single-flight drain + abort poll + finally cleanup | WIRED | Lines 581-611: reads `State.Job`/`State.Running`; sets `State.Running := true`; polls `State.Abort`; `finally { ReleaseHeldModifiers_Stub(); State.Running := false }`. Check 19 PASS. |
| `Watchdog()` | `InstallKeybdHook true, true` | unconditional periodic defensive Force re-arm as FIRST Watchdog statement | WIRED | Line 636: `InstallKeybdHook true, true` is the first executable statement in `Watchdog()`, before any `if`. UNCOND_OK confirmed. Check 18 PASS. |
| `WorkerTick() finally` | `ReleaseHeldModifiers_Stub()` | modifier-release-on-abort contract hook point (Phase 3 implements) | WIRED | Line 608: `ReleaseHeldModifiers_Stub()` called inside `finally {`. CONTRACT_OK confirmed. |
| `scripts/check-foundation.sh` checks 12-20 | `src/WinMouse.ahk` Phase-2 region | grep anchored to executable AHK lines | WIRED | Full gate exits 0 with 20/20 PASS. Proven to exit 1 on missing `InstallKeybdHook true, true` (negative test 1) and on missing `TriggerUpHandler` (negative test 2), per 02-03-SUMMARY. |
| `docs/PHASE2-TEST-PROTOCOL.md` | Phase 2 success criteria SC-1..SC-5 | behavioral scenario → SC mapping table + fillable RESULTS TEMPLATE | WIRED | All 5 SCs have explicit operator steps. SC-3 has three named sub-results. Ctrl+NumLock accepted edge documented. LowLevelHooksTimeout diagnostic present. |

---

### Data-Flow Trace (Level 4)

Not applicable for Phase 2 in the conventional sense. Phase 2 delivers a hook engine and a worker stub — there is no GUI, no rendering surface, and no user-visible data pipeline yet (those land in Phase 6). The data flow is: OS keyboard events → hook-fired handlers (atomic flag writes) → SetTimer worker (drains State.Job) → stub loop (no real steps yet). The stub loop is an explicitly locked CONTEXT.md-bounded stub (Phase 4 replaces it with real step dispatch). The control flow is verified structurally above (Levels 1-3). The one "output" observable at Phase 2 is the `HooksLost` / `State.Abort` / `State.Running` state transitions — verified structurally as part of the key-link verification.

---

### Behavioral Spot-Checks

| Behavior | Command | Result | Status |
|----------|---------|--------|--------|
| check-spike.sh exits 0 (Phase 0 regression guard) | `bash scripts/check-spike.sh` | 10/10 PASS, exit 0 | PASS |
| check-foundation.sh exits 0 with ALL 20 checks PASS | `bash scripts/check-foundation.sh` | 20/20 PASS, exit 0, 0 RED lines | PASS |
| Phase-1 region md5 unchanged | `sed -n '1,295p' src/WinMouse.ahk \| md5sum` | `9268f2bf9db99dc28534cb4b6dc83a7d` | PASS |
| No new #Include in Phase-2 region | `sed -n '296,$p' src/WinMouse.ahk \| grep -c '^#Include'` | 0 | PASS |
| p2red invocations removed (finalized) | `! grep -qE '\bp2red[[:space:]]+"' scripts/check-foundation.sh` | P2RED_GONE | PASS |
| Checks 12-20 all use fail() | for n in 12..20: `grep -qE "fail \"$n\\. "` | all 9 FAIL patterns present | PASS |
| MUST-PASS wording + self-banner | grep-qiF MUST-PASS + 'not proof of on-target' | both present | PASS |
| CR-01: heartbeat before early returns in all three hook handlers | Heartbeat at lines 513/532/561; returns at 516/520 (after 513) | Heartbeat precedes all early-return paths | PASS |
| Watchdog: unconditional re-arm is first statement (before any if) | line 636 `InstallKeybdHook true, true` precedes line 652 `if (State.Heartbeat...` | UNCOND_OK | PASS |
| WR-01R: rawNm/nm/modDisp safe coercions | lines 435-437 (name) + 455-456 (mod) | type-guarded with `(invalid name type)` / `(invalid mod type)` fallbacks | PASS |
| WR-02: element shape validation before indexing | lines 438-442: `b is Map` + `b.Has("mod") && b.Has("key")` | PASS |
| WR-03R: check-17 awk emits sanitized body (print c, not print $0) | line 368 `print c` in awk block | sanitized body emitted — comment/string tokens do not false-fail | PASS |
| WR-04: duplicate trigger detection | `seen` Map (lines 412, 469-472, 480-483) | dup triggers detected and reported, not silently overwritten | PASS |
| SC-1 focus-steal + anti-clobber | Requires running exe on Win10 1607 LTSB | Not runnable on Linux | SKIP (human_needed) |
| SC-2 NumLock on/off independence | Requires running exe on Win10 1607 LTSB | Not runnable on Linux | SKIP (human_needed) |
| SC-3 TRIG-04 exactly-once (held key / re-press / single-flight) | Requires running exe on Win10 1607 LTSB | Not runnable on Linux | SKIP (human_needed) |
| SC-4 panic latency (alone / mid-stub / mid-wait / Ctrl-held) | Requires running exe on Win10 1607 LTSB | Not runnable on Linux | SKIP (human_needed) |
| SC-5 30-min soak + watchdog re-arm on real hardware | Requires running exe on Win10 1607 LTSB | Not runnable on Linux | SKIP (human_needed) |

---

### Requirements Coverage

| Requirement | Source Plans | Description | Status | Evidence |
|-------------|-------------|-------------|--------|---------|
| TRIG-01 | 02-01, 02-02, 02-03 | User can assign a per-binding modifier (Ctrl/Alt/Shift) + numpad-key combination as a binding's trigger | PARTIALLY SATISFIED — static evidence complete; behavioral confirmation pending operator | `RegisterTriggers()` consumes `b["mod"]` (^/!/+) + `b["key"]` (NumLock-ON numpad name) from `Cfg.bindings`. `HkPrefix(mod)` emits `$^`/`$!`/`$+`. Checks 13/15 PASS. Per-binding try/catch (Pitfall 6). Behavioral firing on target is SC-1, operator-gated. |
| TRIG-02 | 02-01, 02-02, 02-03 | A binding's trigger fires while another application is focused (global background operation) | PARTIALLY SATISFIED — static evidence complete; behavioral confirmation pending operator | `InstallKeybdHook` + `$`-forced hook hotkeys ensure the hook fires globally regardless of focus (check 12/13 PASS). Behavioral proof requires focus-steal test on target (SC-1). |
| TRIG-03 | 02-01, 02-02, 02-03 | Triggers work correctly regardless of NumLock state | PARTIALLY SATISFIED — static evidence complete; behavioral confirmation pending operator | `NumpadOffAlias` maps Numpad0-9 + NumpadDot to OFF-family names. Both families registered per binding. Check 14 PASS. Behavioral NumLock toggle requires target (SC-2). |
| TRIG-04 | 02-01, 02-02, 02-03 | A triggered binding runs its sequence exactly once per press (key auto-repeat suppressed; re-trigger ignored while running) | PARTIALLY SATISFIED — static evidence complete; behavioral confirmation pending operator | TWO orthogonal guards: (1) up-edge guard: `State.Pressed` set on down / cleared by `TriggerUpHandler` on up (check 20 PASS); (2) worker single-flight gate: `State.Running` (check 19 PASS). Behavioral held-key + re-press tests require target (SC-3a/b/c). |
| SAFE-01 | 02-01, 02-02, 02-03 | User can press a global panic key that immediately aborts any running sequence, including during a wait/delay step | PARTIALLY SATISFIED — static evidence complete; behavioral confirmation pending operator | `$Pause` + `$CtrlBreak` → `PanicHandler` sets `State.Abort := true` synchronously under `Critical -1` (check 16 PASS). Worker polls `State.Abort` between every step (WorkerTick loop). Force re-arm via Watchdog (check 18 PASS). Behavioral abort timing / mid-wait abort requires target (SC-4). |

No orphaned requirements: REQUIREMENTS.md maps TRIG-01, TRIG-02, TRIG-03, TRIG-04, SAFE-01 to Phase 2 (and only Phase 2). All three plans declare `requirements: [TRIG-01, TRIG-02, TRIG-03, TRIG-04, SAFE-01]`. Traceability is consistent.

---

### Anti-Patterns Found

| File | Line | Pattern | Severity | Assessment |
|------|------|---------|----------|------------|
| `src/WinMouse.ahk` | 593-601 | `loop 20 { ... Sleep 50 }` stub body in `WorkerTick` | INFO | Intentional and CONTEXT.md-locked Phase-2 stub. Phase 4 replaces this body with real step dispatch. The stub proves the dispatch + single-flight + abort CONTROL CONTRACT. Explicitly documented in source comment and 02-03-SUMMARY Known Stubs section. Not a gap. |
| `src/WinMouse.ahk` | 617-622 | `ReleaseHeldModifiers_Stub()` — intentionally empty body | INFO | Intentional and CONTEXT.md-locked Phase-2 contract hook point. Phase 3 implements the body. There is nothing to release in Phase 2 (no injector exists yet). The CONTRACT (always called from `finally`) is the deliverable. Explicitly documented. Not a gap. |
| `docs/PHASE2-TEST-PROTOCOL.md` | ~99-104 | TODO note about binding schema still referencing "see Plan 02 SUMMARY" | INFO | Code-review IN-01 (carried from iteration 1/2/3). The example JSON at line 96 already matches the finalized schema; only the surrounding TODO prose is stale. Documentation only — no impact on correctness, the static gate, or any success criterion. Not a blocker. |
| `docs/PHASE2-TEST-PROTOCOL.md` | Fill-in `[ ]` checkboxes; blank result fields | INFO | Intentional — these are the designed operator-fill-in slots for the RESULTS TEMPLATE. A pre-filled result would defeat the hard-gate intent. Not stubs. |

No blocker anti-patterns. No forbidden tokens in any hook handler body (check 17 PASS with bidirectional negative tests confirmed by REVIEW-FIX.md). No `~`/`*`/`#HotIf`/`#MaxThreadsPerHotkey>1`. No TODO/FIXME in source (only in an operator-protocol comment/TODO note which is documentation, not executable code).

---

### Human Verification Required

Phase 2 behavioral verification stays `human_needed` until all 5 items below are completed and the filled RESULTS TEMPLATE is transcribed into the Phase 2 findings. The protocol is `docs/PHASE2-TEST-PROTOCOL.md`.

#### 1. SC-1 — Fires While Another App Is Focused; Bare Numpad Passes Through

**Test:** On the real Win10 Enterprise 2016 LTSB build-14393 target (standard user, no admin), build `WinMouse.exe` via `build.bat` (unchanged from Phase 1 — Phase 2 adds no `#Include`). Place a `winmouse.config.json` with at least one binding beside the exe (e.g. `{"version":1,"bindings":[{"name":"P2-OP","mod":"^","key":"Numpad1","steps":[]}]}`). Launch `WinMouse.exe`. Focus Notepad. Press the modifier+numpad combo (e.g. Ctrl+Numpad1). Then press the bare numpad key alone. Follow `docs/PHASE2-TEST-PROTOCOL.md` steps 8-11.

**Expected:** Binding fires while Notepad is focused. The combo does NOT appear in Notepad (swallowed). Bare numpad key (no modifier) types normally in Notepad (passes through — anti-clobber). SC-1 PASS.

**Why human:** WH_KEYBOARD_LL hook behavior and swallow/pass-through semantics require a running AHK process on the physical target. The exe cannot be built or run on Linux.

---

#### 2. SC-2 — Trigger Fires With NumLock Both ON and OFF

**Test:** With NumLock ON, press the armed trigger. Confirm it fires. Toggle NumLock OFF. Press the same physical trigger keys. Confirm it fires identically. Follow `docs/PHASE2-TEST-PROTOCOL.md` steps 12-13.

**Expected:** Both NumLock states fire the trigger (both the Numpad1/NumpadEnd name families are registered to `TriggerHandler` via `NumpadOffAlias`). SC-2 PASS.

**Why human:** OS-level NumLock scancode/extended-key routing requires physical target observation. Static check 14 proves both name families are in source but cannot prove they match OS behavior under both states.

---

#### 3. SC-3 — TRIG-04: Three Sub-Results (held-key + re-press + single-flight)

**Test:** (SC-3a) Press and HOLD the trigger continuously for ~5-10 s while the stub takes ~1 s. Confirm the stub ran EXACTLY ONCE — not per auto-repeat and not a second time after the first stub finished while the key was still held. (SC-3b) Release, then deliberately press again — confirm a second run fires. (SC-3c) While a stub sequence is running, rapidly re-press the same and a different trigger — confirm the re-presses are dropped. Follow `docs/PHASE2-TEST-PROTOCOL.md` steps 14-16.

**Expected:** SC-3a: exactly one run (up-edge guard prevents Pitfall-2 auto-repeat second run). SC-3b: second run fires (TriggerUpHandler cleared State.Pressed — re-arm works). SC-3c: re-presses dropped (State.Running single-flight gate). All three PASS.

**Why human:** OS auto-repeat timing relative to stub duration is only observable on the running exe. This is precisely the RESEARCH.md Pitfall-2 failure mode that a State.Running-only design would silently permit; the static gate proves the up-edge guard is present (check 20 PASS) but cannot prove it fires correctly on hardware.

---

#### 4. SC-4 — Panic Synchronous Abort (Five Sub-Observations)

**Test:** (a) Press Pause/Break alone while idle — confirm swallowed no-op. (b) Press panic during a running stub — confirm prompt abort. (c) Press panic during a bounded WAIT — confirm abort. (d) Hold Ctrl, press panic — confirm panic fires ($CtrlBreak). (e) With Ctrl held, toggle NumLock — record whether a spurious abort occurs (KNOWN/ACCEPTED fail-safe edge per RESEARCH NOTE 2 / 02-CONTEXT.md — do NOT treat as a defect). Follow `docs/PHASE2-TEST-PROTOCOL.md` steps 17-21.

**Expected:** (a) Swallowed no-op. (b) Abort within a stub step boundary. (c) Abort during wait. (d) Abort with Ctrl held (CtrlBreak fires). (e) Ctrl+NumLock interaction recorded (accepted edge). SC-4 PASS.

**Why human:** Synchronous abort delivery timing, mid-wait abort responsiveness, and the Ctrl+CtrlBreak keycode mapping require the running exe. The static gate proves `$Pause` + `$CtrlBreak` + `State.Abort := true` are present (check 16 PASS) but cannot measure abort latency or timing.

---

#### 5. SC-5 — 30-Minute Soak + Auto Re-Arm + No Watchdog Hiccup

**Test:** Leave WinMouse armed and trigger it periodically for 30 minutes under normal load. At the end: confirm hotkeys AND panic still fire. Confirm `HooksLost` was NEVER falsely set during normal operation. Confirm no perceptible input hiccup attributable to the periodic Watchdog `InstallKeybdHook(true,true)` re-arm. Also record `HKCU\Control Panel\Desktop\LowLevelHooksTimeout` via `reg query` (or "absent — OS default"). Follow `docs/PHASE2-TEST-PROTOCOL.md` steps 22-25 and the Diagnostic step.

**Expected:** Hotkeys and panic still fire after 30 min. HooksLost never falsely set (CR-01 heartbeat bump on every hook invocation ensures liveness signal is valid). No perceptible input hiccup (watchdog 3000 ms period is conservative). LowLevelHooksTimeout value recorded. SC-5 PASS.

**Why human:** OS-level silent hook removal is time-dependent and only observable on real hardware. The static gate proves the unconditional Force re-arm is present (check 18 PASS, `InstallKeybdHook true, true` as first Watchdog statement) but cannot prove a genuinely dropped hook is re-armed on real hardware under 30-minute sustained load.

---

### Gaps Summary

No gaps. All statically verifiable must-haves pass (20/20 gate checks, all PLAN artifact greps, all key-link checks, all code-review warning fixes verified in source). The phase's static contract is fully and correctly met.

The 5 human-verification items (SC-1 through SC-5) are pending operator verification by the design of this phase's bimodal validation model — they are not failures; they are the hard gate this phase exists to enforce. The `docs/PHASE2-TEST-PROTOCOL.md` protocol with its fillable RESULTS TEMPLATE is the mechanism for collecting and returning those results.

The one informational item from the code review (IN-01: stale TODO note in PHASE2-TEST-PROTOCOL.md lines 99-104 about the binding schema) is documentation-only and non-blocking. The example JSON already matches the finalized schema; only the surrounding TODO prose is stale.

The correct next action is: a human operator follows `docs/PHASE2-TEST-PROTOCOL.md` on the real Win10 Enterprise 2016 LTSB build-14393 target and returns the filled RESULTS TEMPLATE. Once all five SC rows show PASS, Phase 2 behavioral verification clears and Phase 3 (Input Injection) may begin.

---

_Verified: 2026-05-19T00:00:00Z_
_Verifier: Claude (gsd-verifier)_
