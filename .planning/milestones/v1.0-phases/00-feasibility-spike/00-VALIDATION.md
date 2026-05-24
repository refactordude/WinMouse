---
phase: 0
slug: feasibility-spike
status: draft
nyquist_compliant: false
wave_0_complete: false
created: 2026-05-18
---

# Phase 0 — Validation Strategy

> Per-phase validation contract for feedback sampling during execution.
> **Bimodal:** static contract checks run in-repo (Linux); behavioral criteria
> are operator-verified on the real Win10 1607 LTSB target with documented
> evidence artifacts. AHK has no applicable unit runner and the dev box has no
> AHK toolchain — static-contract + operator-evidence is the correct and only
> honest model for this phase (not a gap to paper over).

---

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | None standard for AHK; static validation = repo-structure + contract grep assertions (shell-based) |
| **Config file** | none — Wave 0 creates `scripts/check-spike.sh` |
| **Quick run command** | `bash scripts/check-spike.sh` |
| **Full suite command** | `bash scripts/check-spike.sh` + returned operator results template (manual gate) |
| **Estimated runtime** | ~2 seconds (static) |

---

## Sampling Rate

- **After every task commit:** Run `bash scripts/check-spike.sh`
- **After every plan wave:** Run `bash scripts/check-spike.sh` (full static suite)
- **Before phase gate:** Static suite green **AND** completed operator results
  template returned showing SC-1/SC-2 pass (or a recorded NO-GO that triggers
  the documented fallback). Phase verification is `human_needed` until returned.
- **Max feedback latency:** ~2 seconds (static); operator round-trip is async

---

## Per-Task Verification Map

| Criterion | Requirement | Validation type | Automated (in-repo) check | Operator-verified evidence | Status |
|-----------|-------------|-----------------|---------------------------|----------------------------|--------|
| SC-1 launch unsigned, std user, MotW intact, under AppLocker/SmartScreen/AV | PKG-01 | Static + Operator | `check-spike.sh`: `build.bat` present, env-var + `AutoHotkey64` base pinned, single-file Ahk2Exe invocation; no manifest DPI directive | launch result + gatekeeper signature + Event 8004 + AV state (test protocol) | ⬜ pending |
| SC-2 DPI API identified + round-trip ≤1px | PKG-01 | Static + Operator | `check-spike.sh`: source probes all 3 DPI APIs in fallback order, asserts ≤1px at 5 points, uses `CoordMode "Mouse","Screen"`, build via `RtlGetVersion`/registry not `A_OSVersion`-only | MsgBox screenshot + 5-point delta table from real display | ⬜ pending |
| SC-3 Go/No-Go recorded + escape path | PKG-01 | Static + Operator | `check-spike.sh`: PROJECT.md Key Decisions row placeholder present; FINDINGS skeleton has escape-path ladder | filled decision row + raw results in FINDINGS | ⬜ pending |
| SC-4 UIPI constraint documented + message | PKG-01 | Static (doc-only) | `check-spike.sh`: PROJECT.md Constraints/Out-of-Scope extended; FINDINGS contains the exact UIPI message string verbatim | none (doc-only, no runtime) | ⬜ pending |

*Status: ⬜ pending · ✅ green · ❌ red · ⚠️ flaky*

---

## Wave 0 Requirements

- [ ] `scripts/check-spike.sh` — static contract checks (no AHK runtime needed):
  - asserts `src/spike/feasibility.ahk` exists
  - asserts it references `SetProcessDpiAwarenessContext`, `SetProcessDpiAwareness`, `SetProcessDPIAware` in that fallback order
  - asserts `GetCursorPos` + `RtlGetVersion` present
  - asserts no `dpiAware` / manifest DPI compiler directive
  - asserts `build.bat` uses an env var + `AutoHotkey64` base
  - asserts `docs/PHASE0-TEST-PROTOCOL.md` and `docs/PHASE0-FINDINGS.md` exist
  - asserts FINDINGS contains the verbatim UIPI message string
- [ ] Document explicitly that an AHK v2 syntax linter is unavailable on the
  Linux box and structural grep checks substitute — so it is not mistaken for
  a skipped test.

*No conventional test-framework install applies.*

---

## Manual-Only Verifications

| Behavior | Requirement | Why Manual | Test Instructions |
|----------|-------------|------------|-------------------|
| exe launches as std user with MotW intact under AppLocker/SmartScreen/AV | PKG-01 | Requires the real locked-down Win10 1607 LTSB target; unknowable from Linux | `docs/PHASE0-TEST-PROTOCOL.md` step 1 — launch from Downloads/USB, record gatekeeper signature |
| `GetCursorPos`→`SendInput` round-trip lands ≤1px at the display's real scaling | PKG-01 | Requires the physical target display + DPI context | `docs/PHASE0-TEST-PROTOCOL.md` step 2 — run spike, record 5-point delta table + which DPI API was used |
| AHK-vs-Go Go/No-Go decision | PKG-01 | Depends on the operator launch outcome | `docs/PHASE0-TEST-PROTOCOL.md` step 3 — record decision + escape path taken |

---

## Validation Sign-Off

- [ ] All criteria have a static `check-spike.sh` assertion or a defined operator evidence artifact
- [ ] Sampling continuity: static suite runs every task commit
- [ ] Wave 0 creates `scripts/check-spike.sh` covering all static assertions
- [ ] No watch-mode flags
- [ ] Phase gate honors `human_needed` until operator results returned
- [ ] `nyquist_compliant: true` set in frontmatter (set by checker once plans satisfy the map)

**Approval:** pending
