---
phase: 03-input-injection
verified: 2026-05-21T00:00:00Z
status: human_needed
score: 4/5 must-haves verified (static); SC-4 partial + behavioral SCs human_needed by design
human_verification:
  - test: "SC-7a — Chord delivery (ACT-04)"
    expected: "Ctrl+S delivers Save-As; {Enter}, {Tab}, {NumpadEnter}, {Right} all arrive correctly via scancode SendInput in the focused app"
    why_human: "Linux dev box has no AHK toolchain or Wine; behavioral correctness of SendInput cannot be verified statically"
  - test: "SC-7b — Sentinel-loop closure (Phase-3 SC-2 / ROADMAP SC-2)"
    expected: "Injecting a key that collides with a registered trigger does NOT re-trigger the Phase-2 hook; second dispatch absent"
    why_human: "End-to-end hook + injector loop closure requires running WinMouse.exe on the real Win10 1607 LTSB target"
  - test: "SC-7c — No stuck modifier on mid-chord panic (Phase-3 SC-3)"
    expected: "Panic mid-chord: injector-pressed Ctrl is released (plain 'a' arrives), user physically-held Ctrl is NOT spuriously released"
    why_human: "Modifier-release behavior under live panic requires on-target execution"
  - test: "SC-7d — Absolute virtual-desktop mouse on multi-monitor negative-X target (Phase-3 SC-4)"
    expected: "MouseMove hits within ≤1px on a secondary monitor at negative X. ROADMAP SC-4 requires MOUSEEVENTF_ABSOLUTE|MOUSEEVENTF_VIRTUALDESK; the PRIMARY path (AHK MouseMove) uses MOUSEEVENTF_ABSOLUTE WITHOUT MOUSEEVENTF_VIRTUALDESK. If SC-7d fails, the commented MOUSEINPUT VIRTUALDESK fallback must be activated"
    why_human: "Multi-monitor coordinate correctness requires the real hardware layout; the VIRTUALDESK gap is only provable on-target"
  - test: "SC-7e — SC-1..SC-6 non-regression with Phase 3 active"
    expected: "All prior SCs still pass with the Phase-3 injector loaded; sentinel does NOT mask panic (physical events bypass InputLevel)"
    why_human: "Requires running full test suite on real target"
  - test: "CR-01 behavioral impact — Cfg.bindings property access on Map crashes with non-empty config"
    expected: "RegisterTriggers() should iterate bindings without crash. Currently `for b in Cfg.bindings` (line 557) throws PropertyError after LoadConfig replaces Cfg with a Map (cJson returns Map for JSON objects). With EMPTY config this does not trigger. Operator must confirm: (1) startup with one-binding config does NOT crash, OR (2) confirm CR-01 is pre-existing (Phase-2 precedent) and Phase-3 did not introduce/worsen it"
    why_human: "Bug is in Phase-1/2 code (line 557 is RegisterTriggers, line 159 Cfg init); the crash path is triggered by LoadConfig on any non-empty config — requires live execution to observe"
---

# Phase 3: Input Injection — Verification Report

**Phase Goal:** Build the single input-synthesis chokepoint as a leaf component before any step type depends on it — SendInput with scancode keyboard (including the 0xE0 extended-key prefix) and absolute virtual-desktop mouse, with the self-injection sentinel that closes the hook feedback loop verified end-to-end against Phase 2.

**Verified:** 2026-05-21T00:00:00Z
**Status:** human_needed
**Re-verification:** No — initial verification

## Goal Achievement

### Observable Truths

| # | Truth | Status | Evidence |
|---|-------|--------|----------|
| 1 | ROADMAP SC-1: A "press a key or key combination" step is delivered correctly via scancode SendInput, including extended keys | ? HUMAN_NEEDED | InjectKey/InjectChord fully implemented at lines 891-913; SendMode "Input" at L855; AHK handles 0xE0 extended-key prefix automatically for named keys like {Enter}/{Right}/{NumpadEnter}. Behavioral proof requires on-target execution (SC-7a) |
| 2 | ROADMAP SC-2: Every injected event carries a dwExtraInfo sentinel and the Phase 2 hook ignores sentinel-tagged events — feedback loop closed | ? HUMAN_NEEDED | Implementation uses AHK-native SendLevel/InputLevel rather than raw dwExtraInfo (locked CONTEXT.md decision). Per-hotkey "I1" option on all 6 Hotkey() sites confirmed (grep count = 6). All Inject* primitives explicitly call SendLevel 0. Static contract enforced by checks 27+28. Behavioral loop-closure proof requires on-target execution (SC-7b). NOTE: ROADMAP uses "dwExtraInfo sentinel" as conceptual description; CONTEXT.md explicitly substitutes AHK-native mechanism — this is a documented implementation decision, not a scope deviation |
| 3 | ROADMAP SC-3: Any abort path guarantees every modifier the injector pressed is released (no stuck Ctrl/Alt/Shift) | ? HUMAN_NEEDED | ReleaseHeldModifiers_Stub() body replaced — delegates to ReleaseHeldModifiers() (line 765); ReleaseHeldModifiers() at L992 iterates State.HeldMods with counter > 0 guard; InjectChord uses inc/dec pattern around SendInput. Static contract enforced by checks 28+30. Behavioral proof requires on-target execution (SC-7c). WR-01 warning: counter inc-BEFORE-try means inter-loop gap is latently risky but empirically zero in current AHK cooperative scheduling |
| 4 | ROADMAP SC-4: Absolute mouse positioning uses MOUSEEVENTF_ABSOLUTE + MOUSEEVENTF_VIRTUALDESK with 0-65535 normalization | PARTIAL | PRIMARY path: AHK MouseMove at L935 — uses MOUSEEVENTF_ABSOLUTE (via SendMode "Input") but NOT MOUSEEVENTF_VIRTUALDESK. ROADMAP SC-4 literally requires VIRTUALDESK. The VIRTUALDESK path exists as a fully-written commented fallback (lines 941-966, every line ";"-prefixed) ready for mechanical activation. This is a DOCUMENTED DEVIATION from the literal ROADMAP SC-4 wording: primary path satisfies single-monitor absolute positioning; VIRTUALDESK multi-monitor correction is operator-activatable if SC-7d reports failure. Behavioral correctness on negative-X secondary monitor requires on-target execution (SC-7d) |
| 5 | Static gate: all 30 checks PASS, 0 RED, 0 FAIL; p3_red mechanism removed; gate exits 0 | ✓ VERIFIED | `bash scripts/check-foundation.sh` exits 0; PASS count = 30; RED count = 0; FAIL count = 0. `bash scripts/check-spike.sh` exits 0. All confirmed by direct execution |
| 6 | Phase-1 byte freeze preserved: sed -n '1,295p' src/WinMouse.ahk md5 = 9268f2bf9db99dc28534cb4b6dc83a7d | ✓ VERIFIED | Confirmed: `sed -n '1,295p' src/WinMouse.ahk \| md5sum` = 9268f2bf9db99dc28534cb4b6dc83a7d |
| 7 | src/WinMouse.ahk byte-stable since Plan 03-02 | ✓ VERIFIED | md5sum = 3006c89ff03d3f36e4ab938a296b77e8 — matches Plan 03-02 SUMMARY recorded value exactly |
| 8 | scripts/check-foundation.sh Phase-3 finalized: p3_red executable mechanism REMOVED, all checks 26-30 MUST-PASS, exit gate predicate byte-identical | ✓ VERIFIED | No executable `p3_red=` or `p3red() {` declarations. All 6 occurrences of p3_red/p3red() in file are documentary comments only. MUST-PASS as of Plan 03-03 appears 10 times (≥5 required). EXPECTED-RED until Plan 03-0 count = 0. Gate predicate `[ "$fails" -eq 0 ] && [ "$expected_red" -eq 0 ]` byte-identical. Historical finalize echoes Plan 01-03/02-03/02.1-03 all present. "ALL static checks 1-30 PASS" success echo present. "01-03/02-03/02.1-03/03-03" error echo present |
| 9 | Five Phase-3 Inject* primitives fully implemented | ✓ VERIFIED | InjectKey (L891), InjectChord (L902), InjectText (L918), InjectMouseMove (L933), InjectMouseButton (L974) — all fully implemented, no stubs, no TODOs |
| 10 | Operator test protocol extended with SC-7 a-e | ✓ VERIFIED | docs/PHASE2-TEST-PROTOCOL.md = 689 lines; SC-7 section at L303; SC-7a-e sub-sections, RESULTS TEMPLATE, and OVERALL Phase-3 block all confirmed present |

**Score:** 5/5 static/structural must-haves verified; SC-1..SC-4 behavioral truths human_needed by project design; SC-4 primary path deviates from literal ROADMAP wording (VIRTUALDESK) but has operator-activatable fallback

### Required Artifacts

| Artifact | Expected | Status | Details |
|----------|----------|--------|---------|
| `src/WinMouse.ahk` | Phase-3 region with 5 Inject* primitives + ReleaseHeldModifiers + State.HeldMods + ModNames | ✓ VERIFIED | 1001 lines; Phase-3 region L822-L1001; all 5 primitives present and fully implemented |
| `src/WinMouse.ahk` | Per-hotkey "I1" InputLevel on all 6 Hotkey() sites | ✓ VERIFIED | grep count = 6; 4 in RegisterTriggers (numpad-dual pairs) + 2 in RegisterPanic |
| `src/WinMouse.ahk` | ReleaseHeldModifiers_Stub() body replaced, delegates to ReleaseHeldModifiers() | ✓ VERIFIED | Stub body at L759-L766: delegates to `ReleaseHeldModifiers()` at L992 |
| `src/WinMouse.ahk` | SendMode "Input" + CoordMode "Mouse","Screen" | ✓ VERIFIED | SendMode at L855; CoordMode at L859 |
| `src/WinMouse.ahk` | State.HeldMods Map + ModNames Map | ✓ VERIFIED | State.HeldMods at L864; ModNames at L871 |
| `src/WinMouse.ahk` | No active DllCall("SendInput",...) — fallback commented only | ✓ VERIFIED | No active DllCall on any non-comment line; L966 is comment-only; check 29 confirmed PASS |
| `scripts/check-foundation.sh` | Phase-3 wave-deferral finalized: checks 26-30 MUST-PASS, p3_red removed | ✓ VERIFIED | 912 lines; md5 = 8bebb8592e22b59eeb7f1055e1b5bfd5; all acceptance criteria confirmed |
| `docs/PHASE2-TEST-PROTOCOL.md` | SC-7 a-e section + RESULTS TEMPLATE | ✓ VERIFIED | 689 lines; SC-7 section at L303; all 5 sub-scenarios and template present |

### Key Link Verification

| From | To | Via | Status | Details |
|------|----|-----|--------|---------|
| Worker `finally` (L750) | ReleaseHeldModifiers() (L992) | ReleaseHeldModifiers_Stub() delegation | ✓ WIRED | Stub NAME preserved at L759; BODY delegates to real implementation at L992 |
| RegisterTriggers Hotkey() (4 calls) | InputLevel "I1" option | "I1" option literal | ✓ WIRED | All 4 RegisterTriggers Hotkey calls carry "I1" (confirmed 6 total including 2 in RegisterPanic) |
| RegisterPanic Hotkey() (2 calls) | InputLevel "I1" option | "I1" option literal | ✓ WIRED | Both $Pause and $CtrlBreak registrations carry "I1" |
| Inject* primitives | SendInput backend | SendMode "Input" + SendLevel 0 | ✓ WIRED | SendMode "Input" at L855; every Inject* function calls SendLevel 0 explicitly |
| InjectChord() | State.HeldMods counter | inc before SendInput, dec in finally | ✓ WIRED | Loop parse mods increments at L906; finally loop decrements at L911 |
| check-foundation.sh checks 26-30 | src/WinMouse.ahk Phase-3 tokens | anchored grep (fail() path) | ✓ WIRED | All 5 checks PASS; flip to fail() confirmed; p3_red mechanism removed |

### Data-Flow Trace (Level 4)

Not applicable for this phase. Phase 3 delivers injection primitives (write-only chokepoints), a static gate script, and an operator protocol document — none of these render dynamic data from a database or API. The Phase-3 region is pure AHK function definitions and configuration directives; there is no component that fetches and displays data.

### Behavioral Spot-Checks

Step 7b: SKIPPED — This is an AHK source file on a Linux dev box without AHK toolchain or Wine. The behavioral SCs (SC-7 a-e) require on-target execution on Windows 10 1607 LTSB. This is the established project pattern (Phase 0/1/2/2.1 precedent: static green is NOT the phase gate).

### Requirements Coverage

| Requirement | Source Plan | Description | Status | Evidence |
|-------------|------------|-------------|--------|----------|
| ACT-04 | 03-01-PLAN.md, 03-02-PLAN.md, 03-03-PLAN.md | Step type — press a key or key combination (e.g. Enter, Tab, Ctrl+S) | STATIC SATISFIED / BEHAVIORAL HUMAN_NEEDED | InjectKey + InjectChord chokepoints fully implemented; SendMode "Input" confirmed; behavioral delivery SC-7a human_needed |

### Anti-Patterns Found

| File | Line | Pattern | Severity | Impact |
|------|------|---------|----------|--------|
| `src/WinMouse.ahk` | 557 | `for b in Cfg.bindings` — dot-access on a Map (cJson returns Map for JSON objects); throws PropertyError after LoadConfig on non-empty config (CR-01) | BLOCKER (pre-existing) | Startup crash when any saved binding exists. NOTE: this bug is pre-existing from Phase 1/2 (Cfg initialized as Object at L159, LoadConfig replaces with Map at L204, RegisterTriggers uses dot-access at L557). Phase-3 did not introduce this bug; Phase-3 plans and REVIEW document it. Behavioral impact is real but the Phase-3 operator UAT protocol (SC-7a) requires a 4-binding config — the crash WOULD be hit in UAT |
| `src/WinMouse.ahk` | 902-913 | `InjectChord`: counter inc-BEFORE-try — inter-loop gap between inc loop and try block is latent risk (WR-01) | Warning | In current AHK v2 cooperative scheduling the gap is empirically zero; becomes exploitable if code is added between loop and try or if an exception occurs during mods "{" key "}" string construction |
| `src/WinMouse.ahk` | 902-913 | `InjectChord`: no mods validation — non-^!+# character throws Map KeyError mid-loop, leaving asymmetric counter state (WR-02) | Warning | Defense-in-depth gap; Phase-4 step parser is the intended validation layer; a parser bug could leave stuck phantom counters |
| `src/WinMouse.ahk` | 891-894 | `InjectKey`: no brace-strip — double-braces if caller passes "{Enter}" (WR-03) | Warning | Phase-4 step parser is the caller; passing already-braced key names would break |
| `src/WinMouse.ahk` | 68-75 | `HasExport`: LoadLibrary ref-count leak when DLL not already loaded (WR-04) | Warning | In practice user32.dll/shcore.dll are always loaded on Win10; non-exploitable in production deployment |

### Human Verification Required

The following require on-target execution on Windows 10 1607 LTSB using the operator test protocol in `docs/PHASE2-TEST-PROTOCOL.md` SC-7 section:

#### 1. SC-7a — Chord delivery (ACT-04 / Phase-3 SC-1)

**Test:** Using the pre-SC-7 bindings.json fixture in the test protocol, trigger each chord binding from a Notepad window and observe delivered characters
**Expected:** Ctrl+S → Save-As dialog; {Enter} → newline; {Tab} → tab character; {NumpadEnter} → newline; {Right} → cursor right. All must deliver the correct characters via scancode SendInput
**Why human:** AHK SendInput behavior requires on-target execution; no AHK toolchain on this Linux dev box

#### 2. SC-7b — Sentinel-loop closure (Phase-3 SC-2)

**Test:** Arm a trigger binding. From that binding, inject a key that collides with the trigger hotkey. Observe whether the Phase-2 hook re-fires (second dispatch)
**Expected:** Hook does NOT re-fire; per-hotkey "I1" InputLevel + injector SendLevel 0 suppresses self-injection
**Why human:** End-to-end hook + injector loop closure requires live execution; the SendLevel/InputLevel interaction is not testable statically

#### 3. SC-7c — No stuck modifier on mid-chord panic (Phase-3 SC-3)

**Test:** Start a multi-modifier chord, press the panic key mid-injection. Type a plain character. Then type while physically holding Ctrl
**Expected:** (a) After panic: injected Ctrl is released — plain 'a' arrives without Ctrl. (b) User's physically-held Ctrl is NOT spuriously released by ReleaseHeldModifiers
**Why human:** Modifier-release behavior under live panic requires on-target execution; ReleaseHeldModifiers counter > 0 guard protects user-held keys — requires empirical confirmation

#### 4. SC-7d — Absolute virtual-desktop mouse on negative-X secondary monitor (Phase-3 SC-4)

**Test:** On a dual-monitor layout with secondary at negative X, trigger a mouse-move binding targeting a coordinate on the secondary monitor. Verify pointer lands within ≤1px of target
**Expected:** AHK MouseMove primary path lands correctly. If it fails (lands wrong due to missing MOUSEEVENTF_VIRTUALDESK), activate the commented MOUSEINPUT VIRTUALDESK fallback in InjectMouseMove (lines 941-966) by mechanical comment/uncomment and re-test
**Why human:** Multi-monitor coordinate behavior depends on display driver, DPI, and AHK internals that vary by hardware; ROADMAP SC-4 literally requires VIRTUALDESK flag — primary path lacks it. If single-monitor: mark N/A
**IMPORTANT:** The ROADMAP SC-4 wording ("MOUSEEVENTF_ABSOLUTE | MOUSEEVENTF_VIRTUALDESK with 0–65535 normalization") does NOT match the primary path. Primary path uses MOUSEEVENTF_ABSOLUTE without VIRTUALDESK. The VIRTUALDESK path is fully written but commented. SC-7d is the empirical gate for whether this deviation matters on the target hardware.

#### 5. SC-7e — SC-1..SC-6 non-regression with Phase 3 active

**Test:** Re-run each prior SC (SC-1 through SC-6) with the Phase-3 injector loaded. Particular attention to SC-4 (panic still fires — physical events bypass InputLevel)
**Expected:** All prior SCs still pass; sentinel does NOT mask the physical panic key
**Why human:** Requires full test suite execution on real target

#### 6. CR-01 — Cfg.bindings crash with non-empty config

**Test:** Start WinMouse.exe with a non-empty winmouse.config.json (1+ bindings). Observe whether startup crashes at RegisterTriggers
**Expected:** If CR-01 is unfixed: PropertyError thrown on `for b in Cfg.bindings` (line 557) when Cfg is a Map after LoadConfig. Tool would crash at startup for any user with saved bindings
**Why human:** Pre-existing bug (Phase 1/2 code path); Phase-3 UAT protocol requires a 4-binding fixture which would exercise this crash path. The REVIEW documents the fix (use `Cfg["bindings"]` and initialize `Cfg := Map(...)`). This should be fixed before UAT is run; verify it does not crash

### Gaps Summary

No static code gaps prevent the phase goal from being achieved structurally. All Inject* primitives are fully implemented, the static gate is finalized at 30/30 PASS with 0 RED/FAIL, and the operator test protocol is in place.

**CR-01 (pre-existing bug):** The `Cfg.bindings` dot-access crash (line 557) is a pre-existing bug from Phase 1/2 that was not introduced by Phase 3. It is documented in the REVIEW. However, Phase-3 UAT requires a non-empty config (SC-7a bindings fixture), so it WILL be encountered during behavioral verification. The recommended fix (`Cfg["bindings"]` + Map initialization) should be applied before or alongside behavioral UAT. This is flagged as a blocker for behavioral testing but not a static blocker for Phase-3 goal achievement (the injection primitives themselves are sound).

**SC-4 primary path gap:** The ROADMAP SC-4 wording literally requires `MOUSEEVENTF_ABSOLUTE | MOUSEEVENTF_VIRTUALDESK`. The current primary path (AHK MouseMove) only uses `MOUSEEVENTF_ABSOLUTE`. The `VIRTUALDESK` path is fully written and commented, ready for mechanical activation. Whether this matters depends on the target's monitor layout (SC-7d). The deviation is documented and accepted by the locked CONTEXT.md decisions.

**All behavioral SCs human_needed by design** — this is the established project pattern (Phase 0/1/2/2.1 precedent). Static green is the source-shape contract; operator UAT on the real Win10 1607 LTSB target is the behavioral gate.

---

_Verified: 2026-05-21T00:00:00Z_
_Verifier: Claude (gsd-verifier)_
