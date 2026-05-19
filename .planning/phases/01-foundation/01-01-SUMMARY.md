---
phase: 01-foundation
plan: 01
subsystem: infra
tags: [autohotkey-v2, cjson, json, bash-static-gate, operator-protocol, vendoring, ahk2exe]

# Dependency graph
requires:
  - phase: 00-feasibility-spike
    provides: "check-spike.sh static-gate pattern (banner + executable-line anchoring + EXPECTED-RED), PHASE0-TEST-PROTOCOL.md operator-protocol pattern (HARD GATE banner + RESULTS TEMPLATE), build.bat conventions (AHK_HOME env + pinned AutoHotkey64 base)"
provides:
  - "lib/cJson.ahk — genuine cJson v2 2.1.0 Dist single-file JSON parser/serializer (MCode pre-baked base64; NO MCL #Include) with pinned-tag vendoring-provenance comment"
  - "scripts/check-foundation.sh — Phase 1 static contract gate (Phase 0 pattern + banner); checks 1-3 PASS at Wave 0, checks 4-11 EXPECTED-RED until Wave 1/2 writes src/WinMouse.ahk + evolves build.bat"
  - "docs/PHASE1-TEST-PROTOCOL.md — operator on-target protocol + fillable RESULTS TEMPLATE for SC-1/SC-3a-c/SC-4a/SC-4b/SC-5 + A1 cJson-indent confirm"
affects: [foundation Wave 1 (src/WinMouse.ahk), foundation Wave 2 (atomic save + build.bat evolution), all later phases that #Include cJson / read-write the sidecar config]

# Tech tracking
tech-stack:
  added: ["cJson.ahk 2.1.0 (G33kDude) — release/Dist single-file build, vendored to lib/cJson.ahk"]
  patterns:
    - "Vendored single-file lib with pinned-tag do-not-edit provenance header (original asset bytes preserved verbatim; sha256 of the trailing original region unchanged)"
    - "Phase static gate = Phase 0 check-spike.sh model: verbatim 'not proof of on-target / human_needed' banner, executable-line anchoring, [ -f ] guards so set -e cannot abort, EXPECTED-RED wave labelling, non-zero exit until source lands"
    - "On-target behavioral truth is operator-verified via a HARD GATE protocol doc + fillable RESULTS TEMPLATE (static green is explicitly NOT the phase gate)"

key-files:
  created:
    - "lib/cJson.ahk"
    - "scripts/check-foundation.sh"
    - "docs/PHASE1-TEST-PROTOCOL.md"
  modified: []

key-decisions:
  - "Network egress works on this dev box — Task 1's automatic curl of the cJson 2.1.0 release asset succeeded; the human-action fallback was NOT needed (no checkpoint raised)"
  - "Original cJson asset bytes preserved verbatim: provenance comment prepended only; trailing 29,633 bytes hash-identical to the upstream release asset (sha256 7ffb80…c2b95)"
  - "check-foundation.sh check 11 (build.bat evolved to emit WinMouse.exe) is within the plan's EXPECTED-RED 4-11 band — reported as a not-yet-met contract that Wave 1/2 resolves, not a Wave-0 defect"
  - "Gate exits non-zero whenever any EXPECTED-RED check is outstanding, so a static green-light is structurally impossible until Wave 1/2 lands the source (prevents mistaking static green for the phase gate)"

patterns-established:
  - "Pattern 1: Pinned-tag vendoring provenance — comment block names the release tag, source URL, the Dist-vs-Src/MCL RESEARCH-NOTE-3 warning, and a deliberate-bump-only policy; asset bytes never edited"
  - "Pattern 2: Wave-aware static gate — checks for this plan's own artifacts MUST pass now; checks for not-yet-written source are RED with explicit wave labels and never abort the script"
  - "Pattern 3: Operator HARD GATE protocol mirrors Phase 0 — who/why header, verbatim do-not-skip banner, SC->step map, fillable copy-paste RESULTS TEMPLATE; assumed/simulated pass explicitly rejected"

requirements-completed: [PKG-02, PKG-03]

# Metrics
duration: 5min
completed: 2026-05-19
---

# Phase 1 Plan 01: Foundation Wave-0 Substrate Summary

**Vendored the genuine cJson v2 2.1.0 Dist single-file JSON parser, a wave-aware bash static-contract gate (Phase 0 pattern), and a HARD-GATE operator on-target test protocol — the substrate every Wave 1/2 Foundation plan #Includes and is gated by.**

## Performance

- **Duration:** ~5 min
- **Started:** 2026-05-19T01:43:23Z
- **Completed:** 2026-05-19T01:48:12Z
- **Tasks:** 3
- **Files modified:** 3 (all created)

## Accomplishments
- `lib/cJson.ahk` vendored as the genuine cJson v2 **2.1.0 Dist** single file (29,633 upstream bytes preserved byte-for-byte; sha256 `7ffb80…c2b95` of the trailing region unchanged), with a pinned-tag provenance header carrying the RESEARCH NOTE 3 Dist-vs-Src/MCL mis-vendor guard. NO MCL `#Include` — the single-exe constraint holds.
- `scripts/check-foundation.sh` created (executable, valid bash, 234 lines) mirroring `check-spike.sh`: verbatim "not proof of on-target / human_needed" banner, executable-line anchoring, `[ -f ]` guards, 11 numbered checks. At Wave 0 checks **1-3 PASS**, checks **4-11 EXPECTED-RED** with explicit wave labels; exits non-zero so static green cannot be mistaken for the phase gate.
- `docs/PHASE1-TEST-PROTOCOL.md` created (333 lines) mirroring `PHASE0-TEST-PROTOCOL.md`: HARD GATE banner, SC→step map, Build section, SC-1 launch, SC-3a/b/c portability, SC-4a missing+lazy-write, SC-4b corrupt-rename, SC-5 read-only loud-fail, A1 cJson-indent confirm, and a fillable copy-paste RESULTS TEMPLATE.
- Phase 0 contract did not regress: `bash scripts/check-spike.sh` still exits 0 (10/10).

## Task Commits

Each task was committed atomically:

1. **Task 1: Vendor cJson.ahk 2.1.0 release/Dist single file** - `c761780` (chore)
2. **Task 2: Create scripts/check-foundation.sh static contract gate** - `70212bd` (feat)
3. **Task 3: Create docs/PHASE1-TEST-PROTOCOL.md operator protocol** - `6832c51` (docs)

**Plan metadata:** (final docs commit below)

## Files Created/Modified
- `lib/cJson.ahk` - Vendored cJson v2 2.1.0 Dist single-file JSON parser/serializer (MCode base64, no DLL, no MCL) + pinned-tag provenance header. 30,978 bytes (1,345-byte provenance header + 29,633 unmodified upstream bytes).
- `scripts/check-foundation.sh` - Phase 1 static contract gate; Wave-0 checks 1-3 PASS, checks 4-11 EXPECTED-RED against not-yet-written `src/WinMouse.ahk` / evolved `build.bat`.
- `docs/PHASE1-TEST-PROTOCOL.md` - Operator on-target test protocol + fillable RESULTS TEMPLATE; behavioral SC-1/SC-3/SC-4/SC-5 stay `human_needed` until returned.

## Decisions Made
- **Automatic fetch succeeded — no human-action checkpoint:** Task 1 is typed `checkpoint:human-action` *only as a fallback* for locked-down egress. Per the environment notes (verified network egress) the automatic `curl` of `https://github.com/G33kDude/cJson.ahk/releases/download/2.1.0/JSON.ahk` succeeded (exactly 29,633 bytes, all 3 integrity greps pass), so the plan's fallback path was not entered and no checkpoint was raised — exactly the documented expectation.
- **Byte-integrity over reformatting:** the provenance comment was prepended only; the original asset is an exact, hash-verified tail of the new file (`tail -c 29633 | sha256sum` == upstream `7ffb80…c2b95`). No upstream byte was altered.
- **Check 11 classification:** `build.bat` evolution to emit `WinMouse.exe` is part of the plan's stated EXPECTED-RED 4-11 band (Wave 1/2 source contract); reported as a not-yet-met contract, not a Wave-0 failure.

## Deviations from Plan

None - plan executed exactly as written.

The plan's Task 1 fallback (human-action checkpoint on curl/integrity failure) was correctly NOT triggered because the automatic fetch and all integrity greps succeeded, as the environment notes anticipated. This is the documented happy path, not a deviation.

## Issues Encountered
None. A diagnostic compound `&&`/`||` line in early verification produced a misleading "AC4 FAIL" line for the no-MCL check; re-running the exact plan grep (`! grep -qiE '#Include[[:space:]].*MCL'`) and the plan's own `<verify>` automated command both confirmed AC4 actually PASSES — it was a shell-precedence artifact in the diagnostic only, never a content problem (the file has zero `#Include` directives).

## User Setup Required
None - the one-time network fetch (cJson 2.1.0 release asset) was completed automatically by the executor on this dev box (verified egress). No external service configuration is required by anyone going forward; re-vendoring is a deliberate tag-bump only.

## Next Phase Readiness
- Wave 0 substrate complete: `lib/cJson.ahk`, `scripts/check-foundation.sh`, `docs/PHASE1-TEST-PROTOCOL.md` all exist and satisfy every acceptance grep.
- Wave 1 is unblocked: it writes `src/WinMouse.ahk` (DPI block first-executable; `#Include ..\lib\cJson.ahk`; `A_ScriptDir`-anchored config; corrupt-backup `A_NowUTC`; `try`/`catch` on `JSON.Load`) — gate checks 4-7,10 turn PASS as it lands.
- Wave 2 evolves `build.bat` to emit `WinMouse.exe` and adds the atomic `MoveFileExW`(0x1) save path — gate checks 8,9,11 turn PASS as it lands.
- Behavioral SC-1/SC-3/SC-4/SC-5 remain `human_needed` (operator returns the Phase 1 RESULTS TEMPLATE); static green is explicitly NOT the phase gate (Phase 0 precedent carried verbatim).

## Self-Check: PASSED

- Files: lib/cJson.ahk, scripts/check-foundation.sh, docs/PHASE1-TEST-PROTOCOL.md, .planning/phases/01-foundation/01-01-SUMMARY.md — all FOUND
- Commits: c761780, 70212bd, 6832c51 — all FOUND
- Phase 0 gate (check-spike.sh) exit 0 — no regression
- Foundation gate (check-foundation.sh) exit 1: checks 1-3 PASS, checks 4-11 EXPECTED-RED (Wave 0, by design)

---
*Phase: 01-foundation*
*Completed: 2026-05-19*
