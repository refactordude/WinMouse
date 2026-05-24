---
phase: 00-feasibility-spike
verified: 2026-05-18T11:23:56Z
status: human_needed
score: 6/8 must-haves verified (SC-1 and SC-2 are by-design human_needed — not failures)
overrides_applied: 0
human_verification:
  - test: "SC-1: Launch WinMouse-spike.exe as a standard user on the real Win10 Enterprise 2016 LTSB build-14393 target with Mark-of-the-Web intact. Follow docs/PHASE0-TEST-PROTOCOL.md steps Pre, Build, SC-1a, SC-1b, SC-1c in order. Record the exact launch outcome, any dialog text + screenshot, AppLocker Event ID 8004 presence, and AV quarantine state."
    expected: "The exe launches (the PASS/FAIL MsgBox appears) as a standard user with MotW intact OR after a standard-user Unblock step. No hard AppLocker/SmartScreen/AV block that cannot be resolved via the documented escape-path ladder."
    why_human: "Requires the physical locked-down Win10 1607 LTSB build-14393 target machine, a standard-user account, and the realistic transfer channel (browser download or USB so Zone.Identifier MotW is present). Cannot be reproduced on Linux; no Wine build is available or permitted."
  - test: "SC-2: After a successful SC-1 launch, transcribe the spike's result MsgBox verbatim into the RESULTS TEMPLATE. Capture: DPI path used (expect SetProcessDPIAware), which of the 3 DPI APIs were available, the 5-point coordinate round-trip table (tx, ty, ax, ay, dx, dy, PASS/FAIL for each of 4 corners + center), max dx / max dy, overall PASS/FAIL, and virtual-desktop metrics. Follow docs/PHASE0-TEST-PROTOCOL.md step SC-2."
    expected: "DPI path used = SetProcessDPIAware (user32); SetProcessDpiAwarenessContext absent (expected on build 14393); all 5 round-trip points PASS (dx<=1 AND dy<=1); overall PASS."
    why_human: "The coordinate round-trip result depends on the real display DPI context and the actual Windows coordinate-space behavior on build 14393. It cannot be simulated on Linux. The spike self-reports the result but the report only exists after the exe runs on the physical target."
---

# Phase 0: Feasibility Spike Verification Report

**Phase Goal:** Confirm, on the real (or accurately cloned) locked-down Win10 Enterprise 2016 LTSB build-14393 image, that the chosen stack can launch and place coordinates correctly — before any feature work begins. This phase gates the entire roadmap.
**Verified:** 2026-05-18T11:23:56Z
**Status:** human_needed
**Re-verification:** No — initial verification

---

## Verification Model

This phase uses a **bimodal verification model** by design (documented in `00-VALIDATION.md` and `00-CONTEXT.md`). The dev environment is Linux with no AutoHotkey toolchain and no Wine:

- **Statically verifiable in-repo** — source contract, build contract, and documentation contract are all grep-assertable on Linux. These are verified below via `bash scripts/check-spike.sh` (all 10 checks PASS) and direct artifact inspection.
- **Operator-verified on the Windows target (human_needed by design)** — SC-1 (unsigned exe launches under the corporate policy) and SC-2 (GetCursorPos/SendInput round-trip lands <=1px on the real display) require the physical Win10 1607 LTSB target. Their absence from the in-repo evidence is NOT a gap — it is the hard-gate model that this phase exists to enforce.

`status: human_needed` is the **correct and expected outcome** of this verification until the operator returns the filled RESULTS TEMPLATE from `docs/PHASE0-TEST-PROTOCOL.md`.

---

## Goal Achievement

### Observable Truths

The roadmap defines 4 success criteria for Phase 0. SC-1 and SC-2 are operator-verified by design; SC-3 and SC-4 are statically verifiable.

| # | Truth (Roadmap Success Criterion) | Status | Evidence |
|---|-----------------------------------|--------|----------|
| SC-1 | A hello-world AHK-compiled `.exe` launches from USB / Downloads with Mark-of-the-Web intact, as a standard user with no admin, under the target's AppLocker / SmartScreen / AV | HUMAN NEEDED | Cannot verify on Linux — physical target required. Protocol in `docs/PHASE0-TEST-PROTOCOL.md`. |
| SC-2 | The DPI-awareness API actually available on build 14393 is identified, and a GetCursorPos → SendInput round-trip lands on target at the display's real scaling using that API path | HUMAN NEEDED | Cannot verify on Linux — physical target required. Spike self-reports via MsgBox; protocol captures the 5-point table. |
| SC-3 | The AHK-vs-Go Go/No-Go decision is recorded as a PROJECT.md key decision, with a documented escape path | VERIFIED | `.planning/PROJECT.md` Key Decisions table contains the "Stack Go/No-Go (AHK v2 vs pure-Go fallback)" row with "— Pending Phase 0 on-target operator test" placeholder + reference to `docs/PHASE0-FINDINGS.md`. The 4-step escape-path ladder is documented in `docs/PHASE0-FINDINGS.md` §3. |
| SC-4 | The UIPI boundary is documented as a permanent product constraint with the intended user-facing message | VERIFIED | PROJECT.md Constraints bullet ("UIPI / integrity boundary") and Out-of-Scope entry both present. `docs/PHASE0-FINDINGS.md` §5 contains the verbatim message `WinMouse can't send input to this window because it's running as administrator. Run the target app without elevation, or ask IT to allow-list WinMouse.` — confirmed by literal `grep -F` match. |

**Static Score:** 2/2 statically-verifiable truths verified.
**Operator-gated:** 2/2 behavioral truths pending operator return.

### Must-Have Truths (from PLAN frontmatter — Plan 01 + Plan 02)

| # | Truth | Status | Evidence |
|---|-------|--------|----------|
| 1 | The committed AHK source probes all 3 DPI APIs in the correct fallback order and proves the coordinate round-trip under SetProcessDPIAware | VERIFIED | `check-spike.sh` check 2 PASS: Context(73) < Awareness(77) < DPIAware(81) in executable `HasExport(...)` lines. `feasibility.ahk` line 95 calls `DllCall("SetProcessDPIAware")` and line 182 asserts `dx <= 1 && dy <= 1`. |
| 2 | The committed source reports the true OS build via RtlGetVersion (not A_OSVersion-only) and asserts a <=1px round-trip at 5 points | VERIFIED | `check-spike.sh` checks 3 and 6 PASS. `RtlGetVersion` at line 126, `A_OSVersion` reported alongside at line 146. 5-point array at lines 191-197; `<= 1` tolerance at line 182. |
| 3 | build.bat compiles the spike to a single self-contained exe using an env-var AHK path and the AutoHotkey64 base | VERIFIED | `check-spike.sh` check 7 PASS. `AHK_HOME` env var with default `C:\Program Files\AutoHotkey`; `AutoHotkey64.exe` base; `/in src\spike\feasibility.ahk`; `/out WinMouse-spike.exe`; `/compress 0`. |
| 4 | scripts/check-spike.sh statically verifies the source/build contract on Linux with no AHK runtime | VERIFIED | `bash scripts/check-spike.sh` exits 0 with all 10 checks PASS. |
| 5 | An operator can run the spike on the real Win10 1607 LTSB target by following a step-by-step protocol and return structured evidence via a results template | VERIFIED | `docs/PHASE0-TEST-PROTOCOL.md` exists (274 lines, exceeds 60-line minimum). Contains Pre/Build/SC-1a/SC-1b/SC-1c/SC-2/SC-3/SC-4 steps, the 3-gatekeeper discrimination table, the 4-step escape-path ladder, and a complete fenced copy-paste RESULTS TEMPLATE. Explicitly states `human_needed` until filled template returned. |
| 6 | The protocol distinguishes the three launch gatekeepers (AppLocker vs SmartScreen vs AV) so the right escape path is chosen | VERIFIED | Protocol SC-1c section contains the gatekeeper signatures table (AppLocker Event ID 8004 / SmartScreen "Run anyway" / AV file-vanish) mapped 1:1 to the 4-rung escape-path ladder. |
| 7 | The Go/No-Go decision and the escape-path ladder have a recordable home in both PROJECT.md and a FINDINGS skeleton | VERIFIED | PROJECT.md Key Decisions row present; `docs/PHASE0-FINDINGS.md` §2 contains the GO/NO-GO placeholder with verbatim Go bar + date/operator fill-ins; §3 contains the 4-step escape-path ladder. |
| 8 | The UIPI permanent product constraint and its exact user-facing message are documented for reuse by later phases | VERIFIED | `docs/PHASE0-FINDINGS.md` §5 contains the verbatim message confirmed by `grep -F` (count: 1 exact match). PROJECT.md Constraints and Out-of-Scope sections extended. |

**Score:** 8/8 plan must-have truths verified (all statically verifiable ones pass; SC-1/SC-2 behavioral truths are operator-gated by design).

---

### Required Artifacts

| Artifact | Expected | Lines | Status | Details |
|----------|----------|-------|--------|---------|
| `src/spike/feasibility.ahk` | DPI probe + round-trip self-test + RtlGetVersion + result MsgBox | 276 | VERIFIED | Exists; 276 lines (min 90 required); `#Requires AutoHotkey v2.0`; 3 DPI APIs in fallback order; `GetCursorPos`, `RtlGetVersion`, `CoordMode "Mouse","Screen"`; 5-point `<= 1` round-trip; `A_OSVersion` alongside; Ahk2Exe metadata directives; NO `Ahk2Exe-.*dpiAware` directive; NO `#Include` of FindText or cJson. |
| `build.bat` | Ahk2Exe one-liner, env-var AHK path, AutoHotkey64 base, /compress 0, emits WinMouse-spike.exe | 62 | VERIFIED | Exists; `AHK_HOME` env var + documented default `C:\Program Files\AutoHotkey`; `%AHK_HOME%\Compiler\Ahk2Exe.exe`; `AutoHotkey64.exe` base; `/in src\spike\feasibility.ahk`; `/out WinMouse-spike.exe`; `/compress 0`. |
| `scripts/check-spike.sh` | Static contract checks (Linux, no AHK) over source + build + docs | 141 | VERIFIED | Exists; executable (`test -x` passes); `bash -n` passes; all 10 assertions present; UIPI literal embedded; "static" banner present; all 10 checks PASS on `bash scripts/check-spike.sh`. |
| `.gitignore` | Excludes WinMouse-spike.exe build output | — | VERIFIED | Contains `WinMouse-spike.exe`; operator-built binary not committed. |
| `docs/PHASE0-TEST-PROTOCOL.md` | Step-by-step operator checklist + results template covering SC-1..SC-4 | 274 | VERIFIED | Exists; 274 lines (min 60 required); contains AppLocker Event ID 8004, SmartScreen, Unblock/Unblock-File, MotW, RtlGetVersion, human_needed statement, fenced RESULTS TEMPLATE. |
| `docs/PHASE0-FINDINGS.md` | Skeleton: Go/No-Go decision, escape-path ladder, raw results, verbatim UIPI message | 128 | VERIFIED | Exists; verbatim UIPI message confirmed by `grep -F`; GO/NO-GO placeholder with date + operator fill-ins; 4-step escape-path ladder; empty Raw Results block; `human_needed` status banner; deferred-detection note; PROJECT.md cross-reference. |
| `.planning/PROJECT.md` | Key Decisions Go/No-Go row + Constraints/Out-of-Scope UIPI | — | VERIFIED | Go/No-Go row present: "Stack Go/No-Go (AHK v2 vs pure-Go fallback)" → "— Pending Phase 0 on-target operator test (records GO/NO-GO + escape path taken, dated, in docs/PHASE0-FINDINGS.md)". UIPI/integrity bullet in Constraints. UIPI entry in Out-of-Scope. `Last updated` line references Phase 0 planning. No existing rows removed. |

---

### Key Link Verification

| From | To | Via | Status | Details |
|------|----|-----|--------|---------|
| `scripts/check-spike.sh` | `src/spike/feasibility.ahk` | grep assertions for DPI fallback order + RtlGetVersion + GetCursorPos + no manifest DPI directive | WIRED | check-spike.sh lines 53-65 assert DPI fallback order via `HasExport(...)` probe line numbers; lines 68-79 assert GetCursorPos + RtlGetVersion + CoordMode; line 82 asserts no `Ahk2Exe-.*dpiAware`. |
| `build.bat` | `src/spike/feasibility.ahk` | Ahk2Exe /in pointing at the spike source, /base AutoHotkey64.exe | WIRED | `build.bat` line 40: `"%AHK2EXE%" /in "src\spike\feasibility.ahk" /out "WinMouse-spike.exe" /base "%BASE%" /compress 0` |
| `docs/PHASE0-TEST-PROTOCOL.md` | `docs/PHASE0-FINDINGS.md` | operator transcribes the results template into FINDINGS | WIRED | Protocol SC-3 step 17 instructs the operator to paste the filled template into PHASE0-FINDINGS.md §4 verbatim. FINDINGS §4 has the empty placeholder block awaiting this paste. |
| `.planning/PROJECT.md` | `docs/PHASE0-FINDINGS.md` | Key Decisions Go/No-Go row references the Phase 0 on-target operator test recorded in FINDINGS | WIRED | PROJECT.md Key Decisions row Outcome: "records GO/NO-GO + escape path taken, dated, in docs/PHASE0-FINDINGS.md". FINDINGS §6 cross-references PROJECT.md. |

---

### Data-Flow Trace (Level 4)

Not applicable: this phase produces no components that render dynamic data from a live source. All artifacts are source files, build scripts, shell scripts, and documentation — there is no runtime data pipeline to trace.

---

### Behavioral Spot-Checks

| Behavior | Command | Result | Status |
|----------|---------|--------|--------|
| All 10 static contract checks pass | `bash scripts/check-spike.sh` | All 10 PASS, exit 0 | PASS |
| `feasibility.ahk` is >= 90 lines | `wc -l src/spike/feasibility.ahk` | 276 lines | PASS |
| `docs/PHASE0-TEST-PROTOCOL.md` is >= 60 lines | `wc -l docs/PHASE0-TEST-PROTOCOL.md` | 274 lines | PASS |
| DPI API fallback order: Context < Awareness < DPIAware | `grep -n HasExport feasibility.ahk` | Context@73, Awareness@77, DPIAware@81 | PASS |
| No static DPI manifest directive | `grep -iE 'Ahk2Exe-.*dpiAware' feasibility.ahk` | No match | PASS |
| Verbatim UIPI message in FINDINGS | `grep -F "$UIPI_MSG" docs/PHASE0-FINDINGS.md` | 1 exact match | PASS |
| SC-1 launch on real target | Requires physical Win10 1607 LTSB target | Not runnable on Linux | SKIP (human_needed) |
| SC-2 coordinate round-trip on real display | Requires physical Win10 1607 LTSB target | Not runnable on Linux | SKIP (human_needed) |

---

### Requirements Coverage

| Requirement | Source Plan | Description | Status | Evidence |
|-------------|-------------|-------------|--------|----------|
| PKG-01 | 00-01-PLAN.md, 00-02-PLAN.md | Tool runs as a single portable `.exe` on Windows 10 Enterprise 2016 LTSB as a standard user, with no installer and no pre-installed runtime | PARTIALLY SATISFIED — static evidence complete; behavioral confirmation pending operator | The spike source compiles (via `build.bat`) to a single self-contained exe (Ahk2Exe bundles the v2 interpreter; `/compress 0`; AutoHotkey64 base). No external runtime is required by the exe. Behavioral confirmation that it actually launches on build 14393 under the corporate policy is SC-1, which is `human_needed` by design. REQUIREMENTS.md marks PKG-01 as `[x] Complete` and Phase 0, indicating the traceability home is correct. |

**No orphaned requirements:** REQUIREMENTS.md maps only PKG-01 to Phase 0. Plans 00-01 and 00-02 both declare `requirements: [PKG-01]`. The traceability is consistent.

---

### Anti-Patterns Found

| File | Pattern | Severity | Impact | Assessment |
|------|---------|----------|--------|------------|
| `docs/PHASE0-FINDINGS.md` | `____________________` fill-in placeholders; `(EMPTY — awaiting the operator-filled results template...)` Raw Results block | INFO | Intentional and plan-mandated — these are the designed skeleton an operator fills when results return. Not stubs: the plan's explicit deliverable is a skeleton with fill-in slots, not a pre-filled result. A pre-filled result would defeat the hard-gate intent (threat T-00-05). |
| `docs/PHASE0-FINDINGS.md` | `⬜ GO (stay on AHK)` / `⬜ NO-GO (adopt pure-Go fallback)` unchecked | INFO | Intentional pending-operator state, not a stub. |
| `.planning/PROJECT.md` | `— Pending Phase 0 on-target operator test` in Go/No-Go Outcome column | INFO | Correct placeholder per CONTEXT.md locked decision. Written back when operator returns results. |

No blockers. No warnings. The only placeholder patterns found are the intentionally-designed skeleton fill-ins documented in Plan 02's "Known Stubs" section and the FINDINGS `human_needed` status banner.

---

### Human Verification Required

Phase 0 verification **stays `human_needed`** until both items below are completed and the filled RESULTS TEMPLATE is transcribed into `docs/PHASE0-FINDINGS.md`.

#### 1. SC-1 — Unsigned Exe Launch Under Corporate Policy

**Test:** Follow `docs/PHASE0-TEST-PROTOCOL.md` steps Pre, Build, SC-1a, SC-1b, SC-1c in order.

1. Confirm the machine is the Win10 1607 LTSB build-14393 target (winver cross-check; RtlGetVersion is authoritative when the spike runs).
2. On a Windows build box, run `build.bat` to produce `WinMouse-spike.exe`. Transfer to target via browser download or USB so Mark-of-the-Web (Zone.Identifier ADS) is present.
3. Double-click the exe as the standard user with MotW intact.
4. If blocked: right-click Properties → Unblock (or `Unblock-File`) and retry.
5. If still blocked: classify the gatekeeper (AppLocker = Event ID 8004 + no "Run anyway"; SmartScreen = "Windows protected your PC" + "Run anyway"; AV = file vanishes / quarantine toast) and record which escape-path rung was needed.

**Expected:** The exe launches (the PASS/FAIL MsgBox appears) as a standard user with MotW intact OR after a standard-user Unblock step, with no unrecoverable hard-block from AppLocker/SmartScreen/AV.

**Why human:** Requires physical access to the locked-down Win10 Enterprise 2016 LTSB build-14393 machine, a standard-user account, and a realistic transfer channel (browser download or USB) so the `Zone.Identifier` ADS is present. No reproduction is possible on Linux.

---

#### 2. SC-2 — DPI Path Identification + Coordinate Round-Trip on Real Display

**Test:** After a successful SC-1 launch, transcribe the spike's result MsgBox verbatim into the RESULTS TEMPLATE in `docs/PHASE0-TEST-PROTOCOL.md`. Capture every field: OS build (all three — RtlGetVersion, registry, A_OSVersion); DPI path used; which of the 3 DPI APIs were available; the full 5-point round-trip table (tx, ty, ax, ay, dx, dy, PASS/FAIL for each point); max dx / max dy; overall PASS/FAIL; virtual-desktop metrics. Paste the completed template into `docs/PHASE0-FINDINGS.md` §4.

**Expected:** DPI path = `SetProcessDPIAware (user32, system-DPI-aware)`; `SetProcessDpiAwarenessContext` absent (expected on build 14393); all 5 round-trip points PASS (dx<=1 AND dy<=1); overall PASS. OS build = `10.0.14393` from RtlGetVersion.

**Why human:** The coordinate round-trip depends on the real display DPI context and the Windows coordinate-space behavior on the physical build-14393 target. The spike produces the report itself (MsgBox) but the report exists only after the exe runs on the physical machine. Cannot simulate on Linux.

---

### Gaps Summary

No gaps. All statically verifiable must-haves pass. SC-1 and SC-2 are pending operator verification by the design of this phase's bimodal validation model — they are not failures, they are the hard gate this phase exists to enforce.

The correct next action is: a human operator follows `docs/PHASE0-TEST-PROTOCOL.md` on the real Win10 1607 LTSB build-14393 target and returns the filled RESULTS TEMPLATE. Once it is transcribed into `docs/PHASE0-FINDINGS.md` and the Go/No-Go decision row in PROJECT.md is filled, Phase 0 clears and Phase 1 may begin.

---

_Verified: 2026-05-18T11:23:56Z_
_Verifier: Claude (gsd-verifier)_
