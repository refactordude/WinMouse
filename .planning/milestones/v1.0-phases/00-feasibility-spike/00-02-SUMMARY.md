---
phase: 00-feasibility-spike
plan: 02
subsystem: docs
tags: [operator-protocol, go-no-go, uipi, applocker, smartscreen, motw, phase0-hard-gate, human-needed]

# Dependency graph
requires:
  - "00-01 — src/spike/feasibility.ahk, build.bat, scripts/check-spike.sh (checks 8/9/10 intentionally RED until this plan)"
provides:
  - "docs/PHASE0-TEST-PROTOCOL.md — step-by-step on-target operator checklist (Pre→SC-4) + copy-paste RESULTS TEMPLATE; 3-gatekeeper discrimination mapped 1:1 to the 4-step escape-path ladder"
  - "docs/PHASE0-FINDINGS.md — Go/No-Go decision skeleton: human_needed status banner, verbatim Go bar, 4-step escape ladder, empty Raw Results block, verbatim fixed UIPI user-facing message, deferred-detection note"
  - ".planning/PROJECT.md — Key Decisions Stack Go/No-Go placeholder row + Constraints UIPI/integrity bullet + Out-of-Scope UIPI/elevated-windows entry"
affects: [00-feasibility-spike (Phase 0 gate now: static green; behavioral SC-1/SC-2 stay human_needed until operator results returned), later-phases (consume the verbatim UIPI message string + the permanent UIPI constraint)]

# Tech tracking
tech-stack:
  added: []
  patterns:
    - "Operator-evidence protocol with a copy-paste results template that round-trips into a findings skeleton then into PROJECT.md"
    - "3-gatekeeper signature discrimination (AppLocker Event 8004 / SmartScreen Run-anyway / AV quarantine) mapped 1:1 to a 4-rung escape-path ladder"
    - "Verbatim fixed user-facing string pinned by a literal grep -F contract assertion for cross-phase reuse"
    - "human_needed hard-gate banner in BOTH the protocol and the findings skeleton; assumed/fabricated pass explicitly rejected"

key-files:
  created:
    - docs/PHASE0-TEST-PROTOCOL.md
    - docs/PHASE0-FINDINGS.md
  modified:
    - .planning/PROJECT.md

key-decisions:
  - "Phase 0 verification stays human_needed until the filled operator results template is returned and transcribed into FINDINGS — an assumed/fabricated on-target pass is explicitly rejected (would defeat the hard gate)"
  - "PROJECT.md Go/No-Go row left as a '— Pending Phase 0 on-target operator test' placeholder (dated GO/NO-GO written back only when operator results return)"
  - "UIPI documented as a permanent product constraint (Constraints + Out of Scope) with the verbatim fixed user-facing message in FINDINGS; runtime detection explicitly deferred to a later phase"
  - "Verbatim UIPI string written character-for-character identical to CONTEXT.md and the check-spike.sh UIPI_MSG literal — asserted by grep -F"

patterns-established:
  - "Pattern: on-target operator protocol → copy-paste results template → findings skeleton Raw Results block → PROJECT.md dated decision row"
  - "Pattern: gatekeeper signatures table mapped 1:1 to the escape-path ladder so the recorded decision is evidence-driven, not guessed"
  - "Pattern: skeleton fill-in placeholders (____, EMPTY-awaiting) are the intended deliverable, not stubs — the plan's goal is a recordable home, not a filled result"

requirements-completed: []

# Metrics
duration: 3min
completed: 2026-05-18
---

# Phase 0 Plan 02: On-Target Operator Test Protocol & Go/No-Go Findings Summary

**The operator-facing + decision-recording half of the Phase-0 hard gate: a step-by-step on-target test protocol with a copy-paste results template, a Go/No-Go findings skeleton carrying the verbatim fixed UIPI message, and the PROJECT.md edits that give the Go/No-Go decision and the UIPI permanent constraint a documented home — turning the last 3 RED static checks green while keeping SC-1/SC-2 honestly `human_needed`.**

## Performance

- **Duration:** 3 min
- **Started:** 2026-05-18T11:06:29Z
- **Completed:** 2026-05-18T11:09:51Z
- **Tasks:** 3
- **Files modified:** 3 (2 created, 1 modified)

## Accomplishments

- `docs/PHASE0-TEST-PROTOCOL.md` (274 lines): a human-runnable on-target checklist for the real Win10 1607 LTSB build-14393 target — Pre (machine identity, RtlGetVersion authoritative), Build (Windows build box + AHK_HOME portable override + realistic MotW transfer), SC-1a (launch with MotW intact + gatekeeper signals), SC-1b (standard-user Unblock / `Unblock-File` retry), SC-1c (3-gatekeeper signature table mapped 1:1 to the 4-rung escape-path ladder), SC-2 (DPI path + 3-way OS-build + 5-point ≤1px round-trip table + virtual-desktop metrics), SC-3 (fill the template), SC-4 (doc check). Ends with a fenced copy-paste RESULTS TEMPLATE (every field, blank) and a `human_needed` hard-gate reminder.
- `docs/PHASE0-FINDINGS.md` (128 lines): the permanent decision home — `🟧 PENDING OPERATOR RESULTS` status banner, Go/No-Go decision placeholder with the verbatim CONTEXT.md Go bar + date/operator fill-ins, the 4-step escape-path ladder in CONTEXT.md order each with an outcome fill-in, an empty Raw Results block for the verbatim template paste, the UIPI permanent-constraint section with the verbatim fixed user-facing message + deferred-detection note, and a PROJECT.md cross-reference.
- `.planning/PROJECT.md`: appended one Key Decisions row (`Stack Go/No-Go (AHK v2 vs pure-Go fallback)` → `— Pending Phase 0 on-target operator test`), one Constraints bullet (UIPI / integrity boundary as a permanent product boundary), one Out-of-Scope entry (driving elevated/admin windows blocked by UIPI; detection deferred), and bumped the `*Last updated:*` line. No existing rows/bullets/entries removed.
- `bash scripts/check-spike.sh` now reports **all 10 checks PASS, exit 0** — checks 8 (docs exist), 9 (verbatim UIPI literal match), 10 (PROJECT.md Go/No-Go + UIPI), previously the designed Wave1→Wave2 RED, are now green.

## Task Commits

Each task was committed atomically (normal commits, hooks on):

1. **Task 1: On-target operator test protocol + results template** — `ab8f6db` (feat)
2. **Task 2: Phase-0 findings & Go/No-Go decision skeleton** — `15622c4` (feat)
3. **Task 3: Go/No-Go decision row + UIPI constraint in PROJECT.md** — `9cf61cc` (feat)

**Plan metadata:** see final `docs(00-02)` commit.

## Files Created/Modified

- `docs/PHASE0-TEST-PROTOCOL.md` - operator checklist Pre→SC-4 + copy-paste RESULTS TEMPLATE + human_needed banner
- `docs/PHASE0-FINDINGS.md` - Go/No-Go skeleton + verbatim Go bar + escape ladder + empty Raw Results + verbatim UIPI message + deferred note
- `.planning/PROJECT.md` - Go/No-Go Key Decisions placeholder row + UIPI Constraints bullet + UIPI Out-of-Scope entry + last-updated bump

## Decisions Made

- Phase 0 verification stays `human_needed` until the filled operator results template returns and is transcribed into FINDINGS; an assumed/fabricated on-target pass is explicitly rejected (it would defeat the hard gate). [CONTEXT.md-locked]
- PROJECT.md Go/No-Go row is a `— Pending Phase 0 on-target operator test` placeholder; the dated GO/NO-GO + escape path is written back only when the operator returns results. [CONTEXT.md-locked]
- UIPI documented as a permanent product constraint (Constraints + Out of Scope) with the verbatim fixed user-facing message captured in FINDINGS; runtime detection explicitly deferred to a later phase. [CONTEXT.md-locked]
- Verbatim UIPI string written character-for-character identical to CONTEXT.md and the `check-spike.sh` `UIPI_MSG` literal so the `grep -F` contract assertion (check 9) passes and later phases reuse the exact wording.

## Deviations from Plan

None - plan executed exactly as written. (`docs/` directory did not exist and was created implicitly by the Write tool when creating the first protocol file — anticipated, not a deviation; no Rule 1-4 triggered. The pre-existing unrelated working-tree modification to `.planning/config.json` was left untouched per the scope boundary — it is not a Plan 02 file.)

## Authentication Gates

None - no auth, no external service, no network. Docs + planning-file edits only.

## Issues Encountered

None. The spike `.exe` cannot be built or run on the Linux dev box (no AHK, no Wine) — by design this plan produces only the operator protocol + findings skeleton + PROJECT.md edits. No build/run was attempted and no on-target results were fabricated; SC-1 (launch) and SC-2 (coordinate round-trip) remain modeled as operator-verified / `human_needed`.

## Known Stubs

The fill-in placeholders in both docs (`____` fields, the `(EMPTY — awaiting the operator-filled results template ...)` Raw Results block, and the `— Pending Phase 0 on-target operator test` PROJECT.md Outcome) are **intentional and plan-mandated**, not stubs. Plan 02's explicit deliverable is a *skeleton an operator fills later* and a *placeholder decision row*; the hard-gate intent (T-00-05) requires that no on-target result be pre-filled, simulated, or assumed. They are resolved when the human operator runs `docs/PHASE0-TEST-PROTOCOL.md` on the real target and returns the filled RESULTS TEMPLATE — at which point FINDINGS §4/§2 and the PROJECT.md row are filled with the dated GO/NO-GO. This is the designed `human_needed` boundary, documented in CONTEXT.md, RESEARCH.md, and 00-VALIDATION.md.

## Next Phase Readiness

- Plan 02 artifacts complete and committed; `scripts/check-spike.sh` is now fully green (all 10 PASS) — every static contract for Phase 0 (Plan 01 source/build + Plan 02 docs/PROJECT.md) is satisfied.
- **Phase 0 gate remains `human_needed`:** SC-1 (unsigned exe launches as standard user on build 14393 under AppLocker/SmartScreen/AV) and SC-2 (DPI path + ≤1px round-trip on the real display) are operator-verified via `docs/PHASE0-TEST-PROTOCOL.md`; SC-3 (decision home) and SC-4 (UIPI constraint documentation) are satisfied in-repo by this plan.
- The Phase 0 hard gate clears only when the operator returns the filled results template; until then no Phase 1 feature work should begin (roadmap-level hard gate).
- Blockers carried (not resolvable from Linux, resolved by the returned operator template): DPI-API path on exact build 14393; AHK-exe AV/AppLocker acceptability on the specific corporate image. UIPI blocker is now *documented* (no longer open as an action — it is an accepted permanent constraint).

## Self-Check: PASSED

- Files verified present: docs/PHASE0-TEST-PROTOCOL.md, docs/PHASE0-FINDINGS.md, .planning/PROJECT.md (modified), .planning/phases/00-feasibility-spike/00-02-SUMMARY.md
- Commits verified present: ab8f6db (Task 1), 15622c4 (Task 2), 9cf61cc (Task 3)
- `bash scripts/check-spike.sh` re-run: all 10 checks PASS, exit 0
- Verbatim UIPI literal `grep -F` match in docs/PHASE0-FINDINGS.md: confirmed

---
*Phase: 00-feasibility-spike*
*Completed: 2026-05-18*
