---
phase: 5
slug: image-click-capture
status: draft
nyquist_compliant: false
wave_0_complete: false
created: 2026-05-21
---

# Phase 5 — Validation Strategy

> Per-phase validation contract for feedback sampling during execution.

---

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | Static-gate (`scripts/check-foundation.sh`, Bash 5+ + grep/awk/sed/md5sum) + Operator on-target protocol (`docs/PHASE2-TEST-PROTOCOL.md` SC-9 a-f, human_needed). NO unit/integration test framework — the Linux dev box has neither AHK nor Wine, so behavioral truth lives in the operator protocol per Phase 0/1/2/2.1/3/4 precedent. |
| **Config file** | `scripts/check-foundation.sh` (the static-gate "config" IS the script — 37 checks today after Phase 4 finalize; Phase 5 adds checks 38-46 via Plan 05-01 substrate, finalized in Plan 05-03) |
| **Quick run command** | `bash scripts/check-foundation.sh` |
| **Full suite command** | `bash scripts/check-foundation.sh` + return-of-filled-results-template from operator on the LTSB target per `docs/PHASE2-TEST-PROTOCOL.md` SC-9 a-f |
| **Estimated runtime** | ~200 ms on the dev box (slightly longer than Phase 4 due to lib/FindText.ahk md5 check); operator on-target SC-9 a-f ~15-25 minutes |

---

## Sampling Rate

- **After every task commit:** Run `bash scripts/check-foundation.sh` (must exit 0)
- **After every plan wave:** Run `bash scripts/check-foundation.sh` (must exit 0 with PASS-count growing — `fails=0`, `expected_red=0` finalized after Plan 05-03)
- **Before `/gsd-verify-work`:** Static gate must be green AND operator SC-9 a-f filled results template returned (human_needed; static green is NOT the gate)
- **Max feedback latency:** ~200 ms (static gate); operator UAT is wall-clock async per Phase 0/1/2/2.1/3/4 precedent

---

## Per-Task Verification Map

| Task ID | Plan | Wave | Requirement | Threat Ref | Secure Behavior | Test Type | Automated Command | File Exists | Status |
|---------|------|------|-------------|------------|-----------------|-----------|-------------------|-------------|--------|
| 05-01-01 | 01 | 1 | ACT-02, IMG-01..05, STEP-04 | V14 (configuration / vendored lib integrity) | Vendor `lib/FindText.ahk` v2 ≥ v9.7 verbatim; md5 captured in check 39 freeze comment; `lib/cJson.ahk` UNCHANGED | static + md5 | `bash scripts/check-foundation.sh` (check 38 # of includes; check 39 FindText file + md5 freeze) | ❌ W0 (Plan 05-01 creates) | ⬜ pending |
| 05-01-02 | 01 | 1 | ACT-02, IMG-01..05, STEP-04 | V5 (input validation), V7 (error handling) | `p5_red` substrate adds checks 38-46 EXPECTED-RED; SC-9 a-f prose added in place to PHASE2-TEST-PROTOCOL.md; SC-1..SC-8 byte-stable diff-confirmed | static + doc-diff | `bash scripts/check-foundation.sh` (expected_red grows; fails=0) + `diff` against pre-edit SC-1..SC-8 region | ❌ W0 (Plan 05-01 creates) | ⬜ pending |
| 05-02-01 | 02 | 2 | IMG-01, IMG-02, IMG-03, IMG-04, IMG-05 | V5, V7 | `DispatchImage` defined; `case "image":` added to `DispatchStep`; wait-loop with `A_TickCount` + `Sleep(<10ms chunk)` + `if (State.Abort) break 2` + `FindText(` matches D-16; ambiguity check uses `0.05` literal + runner-up proxy per RESEARCH Pitfall 2 | static (source-shape) | `bash scripts/check-foundation.sh` (checks 40, 44, 45 PASS) | ❌ W0 | ⬜ pending |
| 05-02-02 | 02 | 2 | ACT-02, IMG-01..05, STEP-04 | V5, V7 | `ValidateImageFields` defined and folded into Phase-2.1 `bad .=` aggregation surface (D-12 / Phase 4 D-16); `CaptureCoord` defined and registered to both `$^+NumpadDot` and `$^+NumpadDel` with `"I1"` InputLevel; `ReportStepFailure` invoked from `DispatchImage` setting `A_IconTip` + `SetTimer(..., -1)` MsgBox | static (source-shape) | `bash scripts/check-foundation.sh` (checks 41, 42, 43 PASS) | ❌ W0 | ⬜ pending |
| 05-03-01 | 03 | 3 | ACT-02, IMG-01..05, STEP-04 | V5, V7, V14 | Flip every `p5red()` invocation to `fail()`; REMOVE `p5_red` counter + helper + informational PHASE 5 footer block; banner/reminder/success-echo rewritten to "MUST-PASS as of Plan 05-03"; mirrors Plan 02-03 / 02.1-03 / 03-03 / 04-03 finalize discipline | static | `bash scripts/check-foundation.sh` (fails=0, expected_red=0; all 46 checks MUST-PASS) | ❌ W0 (Plan 05-03 finalizes) | ⬜ pending |
| 05-03-02 | 03 | 3 | ACT-02, IMG-01..05, STEP-04 | V5 | Off-tree negative-test fixtures (in /tmp, never committed) confirm each new Phase-5 check is load-bearing in its bad direction; mirrors Plan 03-03 / 04-03 fixture lifecycle | static (manual + bash) | Per-fixture: introduce one mutation that violates one check; verify gate FAILS in the targeted direction; restore canonical (md5 freeze re-verifies) | ❌ W0 (Plan 05-03 verifies) | ⬜ pending |

*Status: ⬜ pending · ✅ green · ❌ red · ⚠️ flaky*

---

## Wave 0 Requirements

- [ ] `lib/FindText.ahk` vendored verbatim (v2 branch ≥ v9.7; ONE file, no extras; `lib/cJson.ahk` UNCHANGED). Md5 captured at vendor time, recorded in check 39 freeze comment.
- [ ] `scripts/check-foundation.sh` checks 38-46 (Plan 05-01 substrate adds them as EXPECTED-RED via `p5_red`, Plan 05-03 finalize flips to `fail()` + REMOVES the `p5_red` mechanism). Each anchored to executable AHK lines or library file presence — never prose:
  - check 38: `#Include` count is 2 (`lib/cJson.ahk` + `lib/FindText.ahk`)
  - check 39: `lib/FindText.ahk` exists; first-line signature; md5 freeze (Phase-1 md5 pattern mirror)
  - check 40: `DispatchImage` defined + `case "image":` in `DispatchStep` switch
  - check 41: `ValidateStep`/`ValidateImageFields` has image-type field probes (path/FileExist + tolerance range + region.x/y/w/h Integer + wait_ms Integer ≥ 0 + anchor ∈ {center,topleft})
  - check 42: `CaptureCoord` defined; registered via two `Hotkey()` calls (NumpadDot + NumpadDel families) with `"I1"` InputLevel
  - check 43: `ReportStepFailure` defined; `A_IconTip` set + `SetTimer(..., -1)` invocation site
  - check 44: `DispatchImage` wait-loop signature: `A_TickCount` + `Sleep(` + `if (State.Abort)` + `FindText(` all present in body
  - check 45: ambiguity-margin `0.05` literal + runner-up / multi-hit check pattern (D-03 not-confidently-found guard, via FindAll+Length proxy per RESEARCH Pitfall 2)
  - check 46: byte-stable Phase-4 dispatcher cluster envelope (existing `DispatchClick`/`DispatchType`/`DispatchWait`/`MouseBtnName` signatures preserved; Phase 5 only INSERTS `DispatchImage`)
- [ ] `docs/PHASE2-TEST-PROTOCOL.md` SC-9 a-f sections + RESULTS TEMPLATE block appended IN PLACE (Plan 04-01 + 03-01 extend-in-place precedent). SC-1..SC-8 prose byte-stable (diff-confirm).
- [ ] No new test files. No new framework install. Phase 5 uses the existing Bash gate + the existing operator protocol document. Sole new artifact is `lib/FindText.ahk` vendored.

---

## Manual-Only Verifications

| Behavior | Requirement | Why Manual | Test Instructions |
|----------|-------------|------------|-------------------|
| SC-9a — IMG-01 happy path (image template found and clicked) | IMG-01 | No AHK + no Wine on Linux dev box; needs operator on LTSB target with a known target template | Operator places small distinctive PNG (e.g. Notepad "File" menu) on screen; builds an `image` step in config pointing at it; launches WinMouse.exe; triggers; verifies cursor lands on the target and click fires; verifies menu opens |
| SC-9b — IMG-02 not-found abort (no best-guess click) | IMG-02 | Same as above; behavioral failure pathway | Operator triggers an `image` step whose template is NOT on screen; verifies step fails (tray tooltip + queued MsgBox); verifies SEQUENCE aborts (no later steps run); verifies NO best-guess click was emitted |
| SC-9c — IMG-03 ambiguity abort (two identical regions present) | IMG-03 | Same; ambiguity guard | Operator places TWO identical templates on screen (two open Notepads); triggers; verifies step fails with `ambiguous` reason; sequence aborts |
| SC-9d — IMG-03 + IMG-04 tolerance + region restriction | IMG-03, IMG-04 | Behavioral tolerance + region | Operator builds `image` step with `tolerance: 0.01` + `region: {x:0,y:0,w:960,h:540}`; verifies looser-tolerance success when exact match would fail; verifies it does NOT match templates outside the region |
| SC-9e — IMG-05 wait-for-appearance + panic responsiveness | IMG-05, SAFE-01 | Wall-clock latency observation | Operator builds `image` step with `wait_ms: 5000`; triggers when target is NOT on screen; brings target on screen mid-wait; verifies success + click. Then re-runs and presses panic mid-wait; verifies abort within ≤ 50 ms; modifier/cursor clean; next trigger fires |
| SC-9f — ACT-02 capture round-trip | ACT-02 | Cross-coordinate-space verification | Operator presses `Ctrl+Shift+NumpadDot` over a target; copies X,Y from the MsgBox into a `click` step; triggers; verifies cursor lands at captured X,Y on the same display at the target DPI (proves capture and injection share the same virtual-desktop coord space) |

*Note: Phase 5 SCs (1-6) map directly to SC-9 a-f operator scenarios; the static gate's checks 38-46 are necessary-but-not-sufficient — operator return of filled SC-9 a-f results template is the phase gate per Phase 0/1/2/2.1/3/4 precedent.*

---

## Validation Sign-Off

- [ ] All tasks have `<automated>` verify or Wave 0 dependencies
- [ ] Sampling continuity: every commit on Phase 5 plans runs `bash scripts/check-foundation.sh` (no 3 consecutive tasks without automated verify — guaranteed by per-task commit cadence)
- [ ] Wave 0 covers all MISSING references (Plan 05-01 substrate vendors FindText + adds checks 38-46)
- [ ] No watch-mode flags
- [ ] Feedback latency < 300 ms (static gate; operator UAT is wall-clock async)
- [ ] `nyquist_compliant: true` set in frontmatter (gate-flip after Plan 05-03 finalize confirms `fails=0`, `expected_red=0`, and the off-tree negative fixtures each prove their check is load-bearing)

**Approval:** pending
