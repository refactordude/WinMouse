---
phase: 03-input-injection
plan: 01
subsystem: validation-substrate
tags: [static-gate, operator-protocol, phase-3, wave-0, p3-red, sc-7, expected-red]
requirements: [ACT-04]
dependency_graph:
  requires:
    - scripts/check-foundation.sh (Phase-1/2/2.1 contract; 25 checks; Phase-1 md5 freeze 9268f2bf...)
    - docs/PHASE2-TEST-PROTOCOL.md (Phase-2+2.1 operator protocol with SC-1..SC-6)
    - .planning/phases/03-input-injection/03-CONTEXT.md (locked decisions)
    - .planning/phases/03-input-injection/03-RESEARCH.md (Patterns 1-4, RESEARCH NOTES A-E)
    - .planning/phases/03-input-injection/03-VALIDATION.md (Static Gate Extension table)
  provides:
    - "scripts/check-foundation.sh: 5 new EXPECTED-RED Phase-3 checks (26-30) via separate p3_red counter; exit-0 gate byte-unchanged"
    - "docs/PHASE2-TEST-PROTOCOL.md: SC-7 a-e operator scenarios + SC-7 RESULTS TEMPLATE + OVERALL Phase-3 block"
  affects:
    - "Plan 03-02 (Phase-3 source-writing wave): now has a per-commit static contract to anchor against (checks 26-30); each commit can run bash scripts/check-foundation.sh and see Phase-3 RED legitimately deferred"
    - "Plan 03-03 (Phase-3 finalize wave): clean target — flip p3red() to fail() and remove the informational Phase-3 footer block (mirrors Plan 02-03 12-20 and 02.1-03 21-25 finalize exactly)"
tech_stack:
  added: []
  patterns:
    - "Wave-deferral counter pattern (p3_red), separate from fails/expected_red, NOT in exit gate"
    - "Sanitize-then-grep technique (re-use of check 17/25 awk) to distinguish commented vs ACTIVE DllCall(\"SendInput\",...)"
    - "Defence-in-depth re-run of forbidden-token awk over hook handler bodies inside check 30 preconditions"
    - "In-place protocol extension (SC-7 added to PHASE2-TEST-PROTOCOL.md; no new docs/PHASE3-TEST-PROTOCOL.md created, per locked decision)"
key_files:
  created:
    - .planning/phases/03-input-injection/03-01-SUMMARY.md
  modified:
    - scripts/check-foundation.sh  (615 → 882 lines; +267/-7; Phase-1/2/2.1 byte-stable, Phase-3 block + footer additive)
    - docs/PHASE2-TEST-PROTOCOL.md (403 → 689 lines; +289/-3; SC-1..SC-6 byte-stable, title/intro/mapping/SC-7/template/reminder additive)
decisions:
  - "Counter naming: p3_red (NOT phase3_red, NOT phase_3_red) — matches the historical p2_red / p21_red pattern exactly"
  - "Phase-3 RED is INFORMATIONAL only (footer echo PHASE 3: ...); exit-0 gate stays [ fails -eq 0 ] && [ expected_red -eq 0 ] byte-unchanged"
  - "Check 27 InputLevel test counts \"I<n>\" option literals on Hotkey lines ≥6 (4 numpad-dual + 2 panic) — simpler than function-body extraction and adequate because Plan 03-02 commits to one option per Hotkey() call"
  - "Check 28 blanket-up forbidden regex anchored to Send(Input)? \"...{Ctrl up}...{Alt up}...\" in ONE quoted string (the unambiguous bad shape); per-line {Ctrl up} on its own quoted line is fine if guarded by State.HeldMods[sym] > 0"
  - "Check 29 sanitize-then-grep mirrors check 17/25 exactly (blank \"...\" strings, strip trailing ; comments, then grep sanitized text for DllCall(\"SendInput\") — a token surviving sanitize == active raw injection (FAIL); a comment-stripped match == COMMENTED fallback (PASS)"
  - "Check 30 stub-replaced detection: a sanitized stub body containing the call token ReleaseHeldModifiers() proves the body was REPLACED (the Phase-2 empty stub only had a comment, sanitizes to whitespace)"
metrics:
  duration_min: 7
  completed_date: 2026-05-21
---

# Phase 03 Plan 01: Validation Substrate Summary

Lay the Wave-0 validation substrate for Phase 3 (Input Injection): extend `scripts/check-foundation.sh` IN PLACE with 5 new Phase-3 static checks (26-30) reported EXPECTED-RED via a new `p3_red` counter (informational, not in exit gate); extend `docs/PHASE2-TEST-PROTOCOL.md` IN PLACE with SC-7 a-e covering ACT-04 chord delivery, sentinel-loop closure, no-stuck-modifier-on-mid-chord-panic, multi-monitor absolute mouse, and SC-1..SC-6 non-regression. No new files, no new `#Include`, no `build.bat` edit, no source touch — Plan 03-02 source can now anchor against the gate, Plan 03-03 finalize has a clean flip target.

## What Was Done

### Task 1: `scripts/check-foundation.sh` extended in place (commit `332055d`)

Added IN PLACE (Phase-1/2/2.1 byte-stable):

1. **p3_red counter + helper** at lines 72-79 (right after the historical `p2_red`/`p21_red` removal NOTE comments):
   ```bash
   p3_red=0
   p3red() { printf '  RED   %s\n' "$1"; p3_red=$((p3_red + 1)); }
   ```

2. **Phase-3 check block** at lines 583-821 (between check 25's `fi` and the existing `Reminder` footer echo):
   - Block banner (lines 583-610): explanatory header echoing the Phase-3 EXPECTED-RED rationale.
   - **Check 26** (lines 612-621): SendMode `"Input"` + `CoordMode "Mouse","Screen"` present.
   - **Check 27** (lines 623-647): per-hotkey `"I<n>"` option count ≥6; forbids raw `dwExtraInfo` `DllCall`.
   - **Check 28** (lines 649-674): `State.HeldMods[...] += 1` / `-= 1` / `> 0` guard present; forbids blanket `Send "...{Ctrl up}...{Alt up}..."`.
   - **Check 29** (lines 676-712): `MouseMove` PRIMARY + `CoordMode Mouse,Screen` + sanitize-then-grep distinguishes commented vs ACTIVE `DllCall("SendInput",...)`.
   - **Check 30** (lines 714-821): regression-guard — `#Include` count matches the lone `cJson.ahk`; `ReleaseHeldModifiers_Stub()` name preserved AND body replaced (sanitized body must contain a `ReleaseHeldModifiers()` call token); the 3 hook handlers (`TriggerHandler`/`TriggerUpHandler`/`PanicHandler`) re-pass the check-17/25 forbidden-token awk; `build.bat` shape unchanged (no `Phase 3`/`Inject`/`SendInput` tokens).

3. **Footer informational echo** at lines 856-863 (between the existing `expected_red` block and the exit-0 gate):
   ```bash
   if [ "$p3_red" -gt 0 ]; then
       echo "PHASE 3: $p3_red check(s) EXPECTED-RED (...)"
       echo "(...) p3_red does NOT enter the exit-0 gate (the gate stays"
       echo "[ fails -eq 0 ] && [ expected_red -eq 0 ])."
   fi
   ```

4. **Success-echo accuracy update** at lines 865-874 — the `RESULT: ALL static checks 1-25 PASS` block now notes "Phase-3 26-30 may be EXPECTED-RED via p3_red until Plan 03-02 lands" and mentions the Phase-3 behavioral gate (SC-7 a-e) in the same protocol. Exit-0 gate logic at line 864 is **byte-unchanged**: `[ "$fails" -eq 0 ] && [ "$expected_red" -eq 0 ]`.

**Hard-constraint invariants verified by `git diff HEAD~1`:**
- Checks 1-25 are byte-identical (zero touched lines in the 1-572 range).
- Phase-1 md5 `9268f2bf9db99dc28534cb4b6dc83a7d` still appears in check 25 (the existing freeze is untouched).
- Self-banner `not proof of on-target` (check 3 anchor) still present.
- Historical `Plan 02-03` and `Plan 02.1-03` finalize echo lines all untouched.

### Task 2: `docs/PHASE2-TEST-PROTOCOL.md` extended in place (commit `6b7936c`)

Added IN PLACE (SC-1..SC-6 prose byte-stable; `diff` of the SC-1..SC-6 region against `HEAD~2` returns empty):

1. **Title** (line 1) renamed: `# Phase 2 (Hook Engine) + Phase 3 (Input Injection) — On-Target Operator Test Protocol`.

2. **Intro Phase-3 paragraph** (lines 36-55) appended to the introductory blockquote after the HARD GATE banner — names Phase 3 SC-1/SC-2/SC-3/SC-4 in plain English and reaffirms the HARD GATE applies.

3. **SC mapping table** (lines 58-77) gains 5 SC-7 rows under a `_Phase 3 (Input Injection) — SC-7 a-e_` grouping divider row.

4. **SC-7 section** (lines 303-517) inserted between SC-6 (ends line 301) and the existing Diagnostic section (now at 519). Contents:
   - Why-this-exists blockquote (Phase-3 chokepoint + `human_needed` discipline).
   - Pre-SC-7 bindings.json fixture (4 bindings: chord, extended-key, multi-chord, mouse).
   - **SC-7a** (chord delivery, ACT-04): 4 sub-cases — Ctrl+S → Save As, NumpadEnter+Right→Right→X column-2, `{Enter}`, `{Tab}`.
   - **SC-7b** (sentinel-loop closure): inject Ctrl+Alt+F from a Ctrl+Alt+F binding; only RUN_1; differential reverse-check that without `"I1"` the hook DOES re-fire.
   - **SC-7c** (no stuck modifier on mid-chord panic): both halves — (a) injector-pressed Ctrl is released (`a` arrives plain), (b) user-physically-held Ctrl is NOT spuriously released.
   - **SC-7d** (absolute virtual-desktop mouse on negative-X secondary monitor): primary path test + commented MOUSEINPUT VIRTUALDESK fallback activation procedure if primary FAILs.
   - **SC-7e** (SC-1..SC-6 non-regression with Phase 3 active): re-run each prior SC with the injector loaded; load-bearing is SC-4 (panic still fires — physical events bypass InputLevel, Pitfall 7).

5. **SC-7 RESULTS TEMPLATE block** inserted inside the existing fenced `text` code block (lines ~620-650), immediately before the OVERALL block.

6. **OVERALL block** (lines 652-666) split into "Phase-2 Overall" + new "OVERALL Phase 3 behavioral result (SC-7 a-e)" with per-sub-step PASS/FAIL boxes and a Phase-3 Overall row (SC-7d has a `[ ] N/A (single monitor)` checkbox honoring the hardware-deferred case).

7. **Reminder** (lines 676-689) extended with a sentence applying the same hard-gate discipline to Phase 3 (returning the filled SC-7 a-e template is what allows the Phase-3 behavioral gate to clear; static green `check-foundation.sh` incl. checks 26-30 is the source contract only, not the Phase-3 gate).

## Verification

`bash scripts/check-spike.sh` exits 0 (Phase 0 gate not regressed).
`bash scripts/check-foundation.sh` exits 0:
- 25 PASS lines (checks 1-25 — Phase-1/2/2.1 contract intact).
- 5 RED lines (checks 26-30 — Phase-3 EXPECTED-RED via `p3_red`).
- Footer prints `PHASE 3: 5 check(s) EXPECTED-RED (...)` AND `p3_red does NOT enter the exit-0 gate`.
- `RESULT: ALL static checks 1-25 PASS (Phase-3 26-30 may be EXPECTED-RED ...)` success-echo prints; exit code = 0.

## Deviations from Plan

None — plan executed exactly as written.

Two acceptance-criteria grep lines in the plan markdown contained Markdown-escaped backslashes (`\\$`, `\\*`) that wouldn't match the literal `\$` / `*` in the file when run verbatim from the markdown. These were noise in the acceptance criteria themselves, not contract violations — verified via `git diff` that checks 13/15/25 are byte-identical (zero touched lines), satisfying the underlying intent (Phase-1/2/2.1 byte-stability) exactly. The "As of Plan 02.1-03" acceptance line uses uppercase `A` while the file (pre-existing, unchanged) uses lowercase `a` — likewise a wording-precision noise in the criterion, the historical echoes are byte-intact.

## Authentication Gates

None — this plan is purely Linux-side file edits.

## Decisions Made

| Decision | Rationale | Outcome |
|----------|-----------|---------|
| `p3_red` counter SEPARATE from `fails` and `expected_red` | A Phase-3 RED must NEVER silently downgrade a Phase-1/2/2.1 FAIL; mirrors the Plan 02-01 `p2_red` / Plan 02.1-01 `p21_red` precedent exactly | Implemented; `P3_NOT_LEAKED` acceptance criterion confirms `p3_red` is absent from the exit gate |
| Check 27 anchors to `"I<n>"` literal count ≥6 on Hotkey lines (not function-body extraction) | Plan 03-02 commits to one `"I1"` option per Hotkey() call (Phase-2 had 4 numpad-dual trigger registrations + 2 panic = 6 minimum); simpler grep is adequate | Implemented |
| Check 29 sanitize+grep technique re-uses check 17/25's awk verbatim | Single proven sanitizer pattern reduces maintenance burden and false-positive surface; RESEARCH NOTE E | Implemented |
| Check 30 stub-replaced detection via sanitized-body containing `ReleaseHeldModifiers()` call token | The Phase-2 empty stub had ONLY a comment, sanitizes to whitespace; a body containing a real call token cannot be the empty stub | Implemented |
| Phase-3 RED is INFORMATIONAL only; exit-0 gate is byte-unchanged | Pre-source `bash scripts/check-foundation.sh` runs (during Plan 03-02 work) MUST exit 0 so per-commit gating is not noised | Implemented; `GATE_OK` + `FND_OK` acceptance criteria confirm |
| SC-7 extends `PHASE2-TEST-PROTOCOL.md` in place; no `PHASE3-TEST-PROTOCOL.md` | Locked decision in 03-CONTEXT.md — one document, one operator workflow; Phase 0/1/2/2.1 precedent of single-protocol-per-domain | Implemented; `NO_NEW_FILE` acceptance criterion confirms |

## Plan-03-02 / Plan-03-03 Roadmap Pointers

Plan 03-02 (source-writing wave) needs to emit the EXACT tokens the gate anchors to:
- **Check 26 anchors:** `SendMode "Input"` at column-0/indent and `CoordMode "Mouse", "Screen"` anywhere.
- **Check 27 anchors:** at least 6 `Hotkey ..., "I1"` (or higher `"I<n>"`) registrations across `RegisterTriggers()` and `RegisterPanic()`; NO `DllCall(..., dwExtraInfo, ...)`.
- **Check 28 anchors:** `State.HeldMods[A_LoopField] += 1`, `State.HeldMods[A_LoopField] -= 1`, `State.HeldMods[sym] > 0`; NO single quoted string containing both `{Ctrl up}` and `{Alt up}` after a `Send`/`SendInput`.
- **Check 29 anchors:** `MouseMove x, y, 0` at column-0/indent + `CoordMode "Mouse", "Screen"`; any `DllCall("SendInput", ...)` MUST be on a comment line (sanitized away) — commented mouse fallback OK, active raw keyboard injection FORBIDDEN.
- **Check 30 anchors:** `ReleaseHeldModifiers_Stub() { ReleaseHeldModifiers() }` (or any body containing the call token); the existing single `#Include` for `cJson.ahk` is the only `#Include`; `build.bat` is byte-unchanged (no `Phase 3`/`Inject`/`SendInput` tokens added).

**Phase-1 byte freeze** at `src/WinMouse.ahk` lines 1-295 (md5 `9268f2bf9db99dc28534cb4b6dc83a7d`) is enforced by the existing check 25 — Plan 03-02 MUST NOT touch lines 1-295 (the DPI block + config-path setup).

Plan 03-03 (finalize wave) MUST:
1. Flip every `p3red()` invocation in checks 26-30 to `fail()`.
2. Remove the `p3_red=0` and `p3red()` declarations.
3. Remove the `if [ "$p3_red" -gt 0 ]; then ...` footer informational block (lines ~856-863).
4. Update the success-echo at line ~865 to read "ALL static checks 1-30 PASS" (and remove the "Phase-3 26-30 may be EXPECTED-RED" clause).
5. Mirror Plan 02-03 and 02.1-03 finalize structure exactly — add an "As of Plan 03-03 the LAST Phase-3 wave..." comment block.

## Self-Check: PASSED

**Files created (verified present):**
- `.planning/phases/03-input-injection/03-01-SUMMARY.md` — FOUND

**Files modified (verified per-line content):**
- `scripts/check-foundation.sh` — 882 lines; `p3_red=0` at L78; `p3red()` at L79; check 26 banner at L612; check 30 at L714; footer echo at L857. FOUND.
- `docs/PHASE2-TEST-PROTOCOL.md` — 689 lines; title with `+ Phase 3 (Input Injection)` at L1; SC-7 heading at L303; SC-7 RESULTS TEMPLATE block before OVERALL; Phase-3 Overall block present; Reminder updated. FOUND.

**Commits exist (verified via `git log`):**
- `332055d` — `chore(03-01): extend check-foundation.sh with Phase-3 checks 26-30 (EXPECTED-RED via p3_red)` — FOUND
- `6b7936c` — `docs(03-01): extend PHASE2-TEST-PROTOCOL.md in place with SC-7 a-e (Phase 3 behavioral gate)` — FOUND

**Gate runs (verified):**
- `bash scripts/check-spike.sh` → exit 0 — PASS
- `bash scripts/check-foundation.sh` → exit 0, 25 PASS, 5 RED (26-30 via `p3_red`) — PASS

## Known Stubs

None — this plan adds NO source code; it adds static-contract checks (EXPECTED-RED until Plan 03-02 source writes the matching shape) and an operator-protocol section (human_needed by design). The 5 EXPECTED-RED checks are NOT stubs — they are wave-deferral signals that mirror the Plan 02-01 `p2_red` / Plan 02.1-01 `p21_red` precedent exactly and will be turned PASS by Plan 03-02 source then finalized to MUST-PASS by Plan 03-03.

## Blanket-Up Forbidden Regex (carried forward for Plan 03-02 chord-emission syntax compatibility)

Final regex used in check 28 to forbid the blanket modifier-release Send shape:

```regex
Send(Input)?[[:space:]]+"[^"]*\{Ctrl[[:space:]]+up\}[^"]*\{Alt[[:space:]]+up\}
```

Verified against a hand-constructed bad fixture:
```bash
printf 'Send "{Ctrl up}{Alt up}{Shift up}"\n' \
  | grep -qE 'Send(Input)?[[:space:]]+"[^"]*\{Ctrl[[:space:]]+up\}[^"]*\{Alt[[:space:]]+up\}' \
  && echo BLANKET_REGEX_OK   # → prints BLANKET_REGEX_OK
```

If Plan 03-02 finds a legitimate need to emit `{Ctrl up}` and `{Alt up}` in a SINGLE `Send` call for a non-blanket reason (currently no such case is anticipated — the locked Pattern 3 is per-modifier `SendInput "{" name " up}"` inside the `for sym, name in ModNames` loop, so each up-event is in its OWN `SendInput` call), the regex will need widening (e.g. require BOTH up-tokens to be in the same quoted literal AND NOT inside a `for` loop body — a sanitize-and-context check). Logged here as a Plan-03-02 watch-item.
