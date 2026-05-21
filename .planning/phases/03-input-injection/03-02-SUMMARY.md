---
phase: 03-input-injection
plan: 02
subsystem: input-injection-core
tags: [phase-3, wave-2, source-write, inject-chokepoint, sc-7, ach-04]
requirements: [ACT-04]
dependency_graph:
  requires:
    - "src/WinMouse.ahk Phase-2 region (RegisterTriggers/RegisterPanic Hotkey() calls; ReleaseHeldModifiers_Stub at line 759; WorkerTick finally at line 750; Watchdog wiring at line 820)"
    - "scripts/check-foundation.sh checks 26-30 (Plan 03-01; EXPECTED-RED via p3_red)"
    - "docs/PHASE2-TEST-PROTOCOL.md SC-7 a-e (Plan 03-01; behavioural gate)"
    - ".planning/phases/03-input-injection/03-CONTEXT.md (locked decisions: SendMode \"Input\" + AHK-native \"I1\" sentinel + counter-based ReleaseHeldModifiers + AHK MouseMove primary + commented MOUSEINPUT fallback + Inject* chokepoint API)"
    - ".planning/phases/03-input-injection/03-RESEARCH.md (Pattern 1/2/3/4; RESEARCH NOTES A/B/C/D/E)"
  provides:
    - "src/WinMouse.ahk Phase-3 region (lines 822-1001) — SendMode/CoordMode + State.HeldMods + ModNames + 5 Inject* chokepoint primitives + ReleaseHeldModifiers"
    - "ReleaseHeldModifiers_Stub() body — replaced in place; delegates to ReleaseHeldModifiers() (worker `finally` call site at line 750 byte-stable per RESEARCH NOTE D)"
    - "AHK-native sentinel — \"I1\" InputLevel option on all 6 Hotkey() sites (4 in RegisterTriggers numpad-dual + 2 in RegisterPanic)"
    - "Stable Inject* API surface (RESEARCH NOTE C) ready for Phase-4 step dispatcher + Phase-5 image-click consumption: InjectKey/InjectChord/InjectText/InjectMouseMove/InjectMouseButton"
    - "Commented MOUSEINPUT VIRTUALDESK|ABSOLUTE|MOVE fallback (every line `;` prefixed) ready for SC-7d activation if multi-monitor negative-X drift surfaces (RESEARCH NOTE B)"
  affects:
    - "Plan 03-03 (Phase-3 finalize wave): clean target — flip every p3red() to fail(), remove p3_red counter+helper+footer, update success-echo to 'ALL static checks 1-30 PASS'; mirrors Plan 02-03 12-20 and Plan 02.1-03 21-25 finalize exactly. NO further src/WinMouse.ahk edits in Plan 03-03."
    - "Phase 4 (sequence-engine, ACT-01/03/05): consumes Inject* chokepoint primitives directly; worker poll-State.Abort-between-Inject* discipline is now the inter-call abort window mechanism."
    - "Phase 5 (image-click, IMG-01..05): consumes InjectMouseMove + InjectMouseButton + the absolute screen frame established by CoordMode \"Mouse\", \"Screen\"."
tech_stack:
  added: []
  patterns:
    - "AHK-native sentinel via per-hotkey \"I1\" + injector default SendLevel 0 — closes the Phase-2 hook feedback loop without raw dwExtraInfo DllCall (Pattern 2 / RESEARCH NOTE A)"
    - "Counter inc-BEFORE-Send / dec-IN-finally per InjectChord — Pattern 3 / Pitfall 3 inter-call abort window protection (intra-call atomicity from SendInput MS Remarks)"
    - "Per-symbol counter-gated release loop in ReleaseHeldModifiers — never blanket multi-up Send (SC-3 / Pitfall 4)"
    - "Stub-name-preserved / body-replaced (RESEARCH NOTE D) — worker `finally` call site at line 750 byte-stable; stub delegates to real implementation"
    - "AHK MouseMove PRIMARY + fully-written commented MOUSEINPUT VIRTUALDESK|ABSOLUTE|MOVE fallback (Pattern 4 / RESEARCH NOTE B) — operator-swappable via mechanical comment/uncomment if SC-7d reports primary path lands wrong on negative-X secondary monitor"
    - "Banner-comment forbidden-token avoidance (auto-fix) — the Phase-3 banner originally read 'NO raw dwExtraInfo DllCall'; check 27's prohibition-detector regex matched the banner's own prohibition documentation. Reworded to 'NO raw manual-sentinel DllCall' (semantically identical, gate clean)."
key_files:
  created: []
  modified:
    - "src/WinMouse.ahk (820 → 1001 lines; +183 / -10; Phase-1 region 1-295 byte-frozen md5 9268f2bf9db99dc28534cb4b6dc83a7d preserved; Phase-2 region edits surgical — 6 Hotkey() calls gained \"I1\" + ReleaseHeldModifiers_Stub body replaced in place; Phase-3 region appended below SetTimer Watchdog, 3000 at line 820)"
decisions:
  - "AHK-native sentinel via per-hotkey \"I1\" (NOT global #InputLevel directive) — locked Pattern 2; avoids touching Phase-1 byte freeze (#InputLevel above line 295 would change the md5)"
  - "ReleaseHeldModifiers_Stub() NAME preserved (RESEARCH NOTE D) — worker finally call site at line 750 stays byte-stable; stub now delegates to the real ReleaseHeldModifiers() in the Phase-3 region"
  - "InjectChord uses `loop parse mods` over the canonical symbol string + State.HeldMods[A_LoopField] += 1 / -= 1 — Pattern 3 counter discipline; counter > 0 gate enforces SC-3"
  - "AHK MouseMove PRIMARY + commented MOUSEINPUT fallback fully written inside the InjectMouseMove function body — every fallback line starts with `;` so check 29 sanitize-then-grep PASSES (RESEARCH NOTE B / NOTE E)"
  - "ModNames[\"#\"] := \"LWin\" — the canonical left-Windows release target consistent with AHK's \"#\" modifier-symbol semantics in Send (RWin has its own scancode; injector only uses canonical \"^!+#\" so LWin is the single canonical release)"
  - "Banner reworded ('dwExtraInfo' → 'manual-sentinel') — auto-fix [Rule 1 - Bug]: check 27's prohibition regex `dwExtraInfo[^_]` matched the banner's own documentation of the prohibition. Reworded to semantically identical phrasing. Plan 03-03 may apply sanitize-then-grep to check 27 for consistency with check 29."
metrics:
  duration_min: 15
  completed_date: 2026-05-21
---

# Phase 03 Plan 02: Input-Injection Core Summary

Land the Phase-3 source IN PLACE in `src/WinMouse.ahk`: surgical Phase-2 edits
(`"I1"` InputLevel option on every Hotkey() call in RegisterTriggers +
RegisterPanic; ReleaseHeldModifiers_Stub body replaced in place — name preserved
per RESEARCH NOTE D for worker `finally` byte-stability) + appended Phase-3
region below Watchdog (SendMode + CoordMode + State.HeldMods + ModNames + five
Inject* chokepoint primitives + ReleaseHeldModifiers with the per-symbol
counter-gated release loop + fully-written commented MOUSEINPUT VIRTUALDESK
fallback inside InjectMouseMove for SC-7d activation if needed). Zero edits
above the Phase-1 line-295 byte-freeze boundary. No new `#Include`. No
`build.bat` change. All five Phase-3 static checks 26-30 now PASS; the p3_red
counter reports 0; check-foundation.sh exits 0 with 30/30 PASS.

## What Was Done

### Task 1: Surgical Phase-2 edits (commit `e742717`)

1. **RegisterTriggers() — `"I1"` added to all 4 Hotkey() calls** (lines
   613-614, 627-628):
   - `Hotkey onHk, TriggerHandler, "I1"` (numpad on-name + general)
   - `Hotkey onHk " up", TriggerUpHandler, "I1"`
   - `Hotkey offHk, TriggerHandler, "I1"` (numpad NumLock-OFF alias)
   - `Hotkey offHk " up", TriggerUpHandler, "I1"`

2. **RegisterPanic() — `"I1"` added to both Hotkey() calls** (lines 692-693):
   - `Hotkey "$Pause", PanicHandler, "I1"`
   - `Hotkey "$CtrlBreak", PanicHandler, "I1"`

3. **ReleaseHeldModifiers_Stub() body replaced in place** (lines 759-766;
   function NAME preserved per RESEARCH NOTE D, worker `finally` call site at
   line 750 byte-stable):
   ```ahk
   ReleaseHeldModifiers_Stub() {
       ; Phase 3 (RESEARCH NOTE D): NAME preserved so the worker `finally`
       ; call site (line ~750) stays byte-stable; BODY now delegates to
       ; the real ReleaseHeldModifiers() defined in the Phase-3 region
       ; below. The Phase-2 worker's single-flight + try/finally + abort-
       ; poll structure is UNCHANGED.
       ReleaseHeldModifiers()
   }
   ```

**Invariants verified post-Task-1:**
- Phase-1 md5 still `9268f2bf9db99dc28534cb4b6dc83a7d` (lines 1-295 untouched).
- 6 `"I1"` literals present on Hotkey lines (check 27 anchor: i_opt_count ≥ 6).
- No bare Hotkey() inside RegisterTriggers or RegisterPanic.
- Worker `finally` call site `ReleaseHeldModifiers_Stub()` at line 750 byte-stable.
- Checks 27 + 30 turned PASS; 26/28/29 stayed RED awaiting Task 2.

### Task 2: Phase-3 region appended below Watchdog (commit `0fa9e96`)

Appended 181 lines to `src/WinMouse.ahk` immediately after the existing
`SetTimer Watchdog, 3000` at line 820. The new region spans lines 822-1001 (the
file's new EOF):

1. **Phase-3 banner block** (lines 822-848): 27-line region header documenting
   the chokepoint discipline + invariants (Phase-1 md5 + Phase-2 handler
   byte-stability + research-note pointers).
2. **`SendMode "Input"`** at line 855 (column 0) — switches AHK
   Send/SendInput/Click/MouseMove to the SendInput backend (check 26 anchor).
3. **`CoordMode "Mouse", "Screen"`** at line 859 (column 0) — locks the
   absolute-mouse coordinate frame to screen pixels (check 26 + check 29
   anchor).
4. **`State.HeldMods := Map("^", 0, "!", 0, "+", 0, "#", 0)`** at line 864 —
   canonical-symbol counter Map (check 28 anchor).
5. **`global ModNames := Map("^", "Ctrl", "!", "Alt", "+", "Shift", "#", "LWin")`**
   at line 871 — symbol-to-name lookup for release-path Send `"{Name up}"`.
6. **InjectKey(key)** at line 891 — brace-wraps the AHK key name so a literal
   `a` and a named key `Enter` both work uniformly (Pitfall 6).
7. **InjectChord(mods, key)** at line 902 — counter inc-BEFORE-Send +
   dec-IN-finally (Pattern 3 / Pitfall 3); SendInput intra-chord atomicity (MS
   Remarks) makes a single call abort-safe.
8. **InjectText(text)** at line 918 — SendText literal-string typing.
9. **InjectMouseMove(x, y)** at line 933 — `MouseMove x, y, 0` PRIMARY + fully
   written commented MOUSEINPUT VIRTUALDESK|ABSOLUTE|MOVE fallback (lines
   946-973, every line `;` prefixed for check 29 sanitize compatibility).
10. **InjectMouseButton(btn, action)** at line 974 — `Click btn " " action`
    chokepoint.
11. **ReleaseHeldModifiers()** at line 992 — per-symbol counter-gated release
    loop:
    ```ahk
    ReleaseHeldModifiers() {
        global State, ModNames
        SendLevel 0
        for sym, name in ModNames {
            if (State.HeldMods.Has(sym) && State.HeldMods[sym] > 0) {
                SendInput "{" name " up}"
                State.HeldMods[sym] := 0
            }
        }
    }
    ```

**Append-point line number** (for Plan-03-03 reviewer diff pinpointing):
`SetTimer Watchdog, 3000` at line 820 — the Phase-3 region begins at line 822
(one blank line + the banner block).

**Final line count of `src/WinMouse.ahk`:** 1001 lines (was 820; +181).

**Worker `finally` call site:** line 750 — `ReleaseHeldModifiers_Stub()` —
byte-stable from Phase 2/2.1 (verified by `grep -nE '^[[:space:]]*ReleaseHeldModifiers_Stub\(\)[[:space:]]*$'` returning a single hit at L750).

**`build.bat` md5:** `3836ee1a8fd2e8b54dcffc611c2906a5` — byte-unchanged from
the pre-Phase-3 baseline (compare against Plan 02.1-03 SUMMARY).

**`ModNames["#"]` mapping chosen:** `"LWin"` (per the verbatim template; the
left-Windows key is the single canonical release target for the `#` modifier
symbol — consistent with AHK Send semantics). SC-7c/e wording lines up against
LWin.

**Commented MOUSEINPUT fallback `;`-prefix discipline:** REVIEWED line-by-line.
Every fallback line (vx/vy/vw/vh SysGet declarations, clamp `if` statements,
0-65535 normalization `nx`/`ny`, the `inp := Buffer(40, 0)` declaration, all 8
`NumPut(...)` calls, and the closing `DllCall("SendInput", ...)`) starts with
`    ; ` (4-space indent + semicolon + space). Check 29's sanitize-then-grep
strips them; no ACTIVE `DllCall("SendInput", ...)` survives sanitize anywhere
in the file (verified — check 29 PASSES).

## Verification

**Final gate state:**

- `bash scripts/check-spike.sh` → exit 0 (Phase-0 gate green; SPIKE_OK).
- `bash scripts/check-foundation.sh` → exit 0; **30 PASS, 0 RED, 0 FAIL**.
- The informational PHASE 3 footer is silent (p3_red == 0 so the `if [ "$p3_red" -gt 0 ]; then ...` block does not print).
- `sed -n '1,295p' src/WinMouse.ahk | md5sum | cut -d' ' -f1` →
  `9268f2bf9db99dc28534cb4b6dc83a7d` (Phase-1 byte freeze preserved).
- `grep -cE 'Hotkey[[:space:]].*"I1"' src/WinMouse.ahk` → `6` (4 trigger
  numpad-dual + 2 panic).
- `awk '/^RegisterTriggers\(\)[[:space:]]*\{/,/^}/' src/WinMouse.ahk | grep -E '^[[:space:]]*Hotkey[[:space:]]' | grep -vc '"I[0-9]\+"'` → `0` (no bare Hotkey()).
- `awk '/^RegisterPanic\(\)[[:space:]]*\{/,/^}/' src/WinMouse.ahk | grep -E '^[[:space:]]*Hotkey[[:space:]]' | grep -vc '"I[0-9]\+"'` → `0` (no bare Hotkey()).
- `grep -cE '^[[:space:]]*#Include[[:space:]]' src/WinMouse.ahk` → `1` (only
  cJson).
- `grep -qiE 'Phase[[:space:]]*3|Inject|SendInput' build.bat` → no match
  (BUILD_CLEAN).

**Inject* primitives present** (all 5):
`InjectKey` @ L891, `InjectChord` @ L902, `InjectText` @ L918, `InjectMouseMove`
@ L933, `InjectMouseButton` @ L974.

**ReleaseHeldModifiers** @ L992 — counter-guarded targeted release.

**No blanket modifier-up Send** anywhere in the file:
`grep -qE 'Send(Input)?[[:space:]]+"[^"]*\{Ctrl[[:space:]]+up\}[^"]*\{Alt[[:space:]]+up\}' src/WinMouse.ahk` → no match (NO_BLANKET).

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] Banner-comment forbidden-token false-positive in check 27**
- **Found during:** Task 2 (final verification — Phase-3 region appended;
  checks 26/28/29/30 PASS but check 27 STAYED RED with `dw_active=1`).
- **Issue:** Check 27's prohibition-detector regex
  `'DllCall\([^)]*dwExtraInfo|dwExtraInfo[^_]'` matched the Phase-3 banner
  comment's own documentation of the prohibition (`; NO raw dwExtraInfo
  DllCall`). The regex's second alternative `dwExtraInfo[^_]` is too loose —
  it matches the bare token in ANY context (even a comment that documents
  the prohibition). Unlike check 29 (which uses sanitize-then-grep to strip
  comment lines before matching DllCall("SendInput", …)), check 27 does NOT
  sanitize, so a comment line containing the forbidden token survives.
- **Fix:** Reworded the banner comment from `NO raw dwExtraInfo DllCall` to
  `NO raw manual-sentinel DllCall` — semantically identical (both describe
  the same locked decision: no raw DllCall-based sentinel), gate clean. The
  underlying source-code prohibition (no ACTIVE `DllCall(...dwExtraInfo...)`
  call in the file) is unaffected — there was NEVER any such call; only a
  comment that documented its prohibition.
- **Files modified:** src/WinMouse.ahk (banner comment line, inside the
  Phase-3 region — no change outside the Phase-3 region; Phase-1 md5
  preserved).
- **Commit:** `0fa9e96` (folded into the Task-2 commit since the discovery
  surfaced during Task 2's verification step and the fix is a one-line edit
  to the same just-added banner block).
- **Plan 03-03 watch-item:** Plan 03-03 may optionally upgrade check 27's
  `dw_active=` detection to the sanitize-then-grep technique check 29 uses
  (the awk that blanks `"..."` strings and strips trailing `; comments`),
  for consistency with the rest of the gate. This is not load-bearing for
  Plan 03-03's finalize (the gate is already green), but it would let
  future Phase-3-banner-style comments mention the bare token freely.

### Hook reminder noise

The runtime fired a `READ-BEFORE-EDIT REMINDER` system reminder before every
`Edit` call to `src/WinMouse.ahk` (six edits — three Hotkey() lines + the stub
body + the append + the banner reword). Each edit nonetheless landed
successfully (file state confirmed via `Read` after every edit + `grep`
spot-checks). The reminders are advisory and were re-Read in compliance.

## Authentication Gates

None — this plan is purely Linux-side file edits + `bash` gate runs. No
external authentication, no cloud services, no API keys involved. Phase-3 is
on-Linux source emission; the Windows-side behavioural gate (SC-7 a-e) is the
operator's responsibility per `docs/PHASE2-TEST-PROTOCOL.md` and is
human_needed by design (Phase 0/1/2/2.1 precedent — static green is NOT the
Phase-3 gate).

## Decisions Made

| Decision | Rationale | Outcome |
|----------|-----------|---------|
| `"I1"` per-hotkey option on all 6 Hotkey() sites (NOT a global `#InputLevel 1` directive) | A global directive above line 295 would change the Phase-1 md5 (forbidden); below line 295 it would affect every Hotkey() — including any future Phase 4+ Hotkey() registrations that might want a different InputLevel. Per-hotkey form is the locked Pattern 2 / RESEARCH NOTE A and is more surgical. | Implemented; check 27 confirms i_opt_count=6 |
| `ReleaseHeldModifiers_Stub()` NAME preserved; BODY replaced in place | Worker `finally` call site at line 750 stays byte-stable per RESEARCH NOTE D — the contract surface from Phase 2 is honored without touching WorkerTick. The stub now delegates to `ReleaseHeldModifiers()` in the Phase-3 region. | Implemented; worker call site confirmed at line 750 (`grep -cE '^[[:space:]]*ReleaseHeldModifiers_Stub\(\)[[:space:]]*$'` returns 1) |
| Inject* primitives are write-only chokepoints (no Phase-4 step types here) | CONTEXT.md scope lock: Phase 3 = injector, Phase 4 = step dispatcher. The injector exposes a stable API surface (RESEARCH NOTE C) for Phase 4 + Phase 5 to call into. | Implemented; 5 primitives with the locked signatures |
| AHK MouseMove PRIMARY + fully-written commented MOUSEINPUT VIRTUALDESK fallback | RESEARCH NOTE B + Phase-0 SetCursorPos-fallback precedent. The fallback being PRE-WRITTEN means SC-7d activation is a mechanical comment/uncomment, not a code-writing exercise during operator UAT. | Implemented; every fallback line `;` prefixed for check 29 sanitize compatibility |
| `ModNames["#"] := "LWin"` (NOT RWin) | The canonical left-Windows release target consistent with AHK Send's "#" symbol semantics; SC-7c/e wording aligns to LWin | Implemented |
| Banner reworded to avoid bare `dwExtraInfo` token | Check 27's prohibition regex `dwExtraInfo[^_]` matched the banner's own prohibition documentation (false positive). Reworded to `manual-sentinel` — semantically identical, gate clean. | Implemented; check 27 PASSES |

## Plan-03-03 Roadmap Pointers

Plan 03-03 (Phase-3 finalize wave) is now a clean target — Plan 03-02 has
produced source that turns all five Phase-3 static checks 26-30 GREEN. Plan
03-03 mirrors Plan 02-03 12-20 and Plan 02.1-03 21-25 finalize exactly:

1. Flip every `p3red()` invocation in checks 26-30 to `fail()`.
2. Remove the `p3_red=0` and `p3red()` declarations (around lines 78-79 of
   `scripts/check-foundation.sh`).
3. Remove the `if [ "$p3_red" -gt 0 ]; then ...` informational footer block
   (around lines 856-863).
4. Update the success-echo at line ~865 to read `ALL static checks 1-30 PASS`
   (and remove the "Phase-3 26-30 may be EXPECTED-RED" clause).
5. Mirror Plan 02-03 / Plan 02.1-03 finalize structure exactly — add an
   "As of Plan 03-03 the LAST Phase-3 wave..." comment block.
6. **OPTIONAL (auto-fix Rule 2 in Plan 03-03):** Upgrade check 27's
   `dw_active=` detection to the sanitize-then-grep technique check 29 uses
   (so future banner comments can mention the bare token freely). Not load-
   bearing — the gate is green either way.

**NO source edits to `src/WinMouse.ahk` in Plan 03-03.** Plan 03-02 ships the
source; Plan 03-03 finalizes the gate only.

## Self-Check: PASSED

**Files modified (verified per-line content):**
- `src/WinMouse.ahk` — 1001 lines (was 820); Phase-1 md5
  `9268f2bf9db99dc28534cb4b6dc83a7d` preserved; 6 `"I1"` literals on Hotkey
  lines; ReleaseHeldModifiers_Stub body delegates to ReleaseHeldModifiers();
  Phase-3 region SendMode @ L855, CoordMode @ L859, State.HeldMods @ L864,
  ModNames @ L871; InjectKey/InjectChord/InjectText/InjectMouseMove/
  InjectMouseButton @ L891/L902/L918/L933/L974; ReleaseHeldModifiers @ L992.
  FOUND.

**Commits exist (verified via `git log --oneline -5`):**
- `e742717` — `feat(03-02): apply surgical Phase-2 edits for AHK-native sentinel + stub-body delegation` — FOUND
- `0fa9e96` — `feat(03-02): append Phase-3 region (Inject* chokepoint + ReleaseHeldModifiers + commented MOUSEINPUT fallback)` — FOUND

**Gate runs (verified):**
- `bash scripts/check-spike.sh` → exit 0 — PASS
- `bash scripts/check-foundation.sh` → exit 0; 30 PASS, 0 RED, 0 FAIL —
  PASS

## Known Stubs

None — this plan replaces the Phase-2 `ReleaseHeldModifiers_Stub` body with
real logic (delegation to `ReleaseHeldModifiers()` which iterates ModNames and
emits per-symbol Mod-up Send). The Inject* primitives are fully implemented
chokepoints — they have no "TODO" or "placeholder" markers. The commented
MOUSEINPUT fallback in `InjectMouseMove` is a documented operator-activatable
fallback (RESEARCH NOTE B / Pitfall 4 escape path), NOT a stub: every line is
fully-written + `;` prefixed and only swaps in if operator SC-7d reports the
primary MouseMove lands on the wrong monitor. The Phase-4-deferred concerns
(real step types: ACT-01 mouse-click step, ACT-03 typed-text step, ACT-05
delay-step) are explicitly Phase-4 scope; the Phase-3 chokepoint exposes the
API surface they will consume but does NOT implement the step types themselves.

## Threat Flags

None — the Phase-3 region adds WRITE-only injection primitives + a counter
Map + a release function. No new network endpoint, no new file-system access
(the only file I/O remains the existing Phase-1 corrupt-backup + atomic
SaveConfig), no new authentication path, no new schema. The hook reads
hotkey events only (carried-from-Phase-2 invariant; check 17/25/30 enforce
no forbidden-token in hook handler bodies). UIPI is a documented project-
level constraint (accepted disposition T-03-02-07), not a new threat surface.
