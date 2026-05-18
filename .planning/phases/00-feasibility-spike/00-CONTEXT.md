# Phase 0: Feasibility Spike - Context

**Gathered:** 2026-05-18
**Status:** Ready for planning

<domain>
## Phase Boundary

Confirm that the chosen stack (AutoHotkey v2 compiled via Ahk2Exe, with the
pre-researched pure-Go zero-CGO path as the fallback) can launch as an unsigned
portable `.exe` and place screen coordinates correctly on the real (or
accurately cloned) locked-down Windows 10 Enterprise 2016 LTSB build-14393
target — **before any feature work begins**. This phase is a hard gate on the
entire roadmap (requirement PKG-01).

Delivers: a self-contained hello-world/coordinate spike `.exe` source + a
reproducible one-command build, an identified DPI-awareness API path for build
14393, a recorded AHK-vs-Go Go/No-Go decision with documented escape paths, and
a documented UIPI product constraint with its user-facing message.

**Environment note:** This repository is being developed on Linux with no AHK
toolchain and no Wine. The spike's build/run/AV/coordinate criteria are
inherently **human-verified on the real Windows LTSB target** — this phase
produces the source, the build script, and an operator test protocol; the
on-target run is performed by a human and fed back before the gate is cleared.

</domain>

<decisions>
## Implementation Decisions

### Spike Scope & Repo Artifacts
- The spike `.exe`, on launch, must: (a) show a MsgBox confirming it ran plus
  the detected OS build number, (b) perform a `GetCursorPos` → `SendInput`
  coordinate round-trip self-test and report PASS/FAIL with measured-vs-expected
  pixel deltas, (c) report which DPI-awareness API path was actually used.
  One run proves success criteria 1 and 2 together.
- Source committed now: `src/spike/feasibility.ahk` + `build.bat` (Ahk2Exe
  one-liner using the AutoHotkey64 base). Do **not** vendor FindText.ahk /
  cJson.ahk yet — not needed for the spike.
- `build.bat` reads the AHK install path from an environment variable with a
  documented default, pins the `AutoHotkey64.exe` base, and emits
  `WinMouse-spike.exe`.
- Because the exe cannot be built or run on the Linux dev box, the proof
  substitute committed to the repo is: the source + `build.bat` +
  `docs/PHASE0-TEST-PROTOCOL.md` (a step-by-step on-target operator checklist
  with a results template). Build/run/AV/coordinate criteria are
  human-verified. No Wine build attempt (unavailable).

### DPI-Awareness API Path (build 14393 = Win10 1607)
- The spike probes and reports availability of all three relevant APIs, and
  **proves the coordinate round-trip under `SetProcessDPIAware()`** (user32,
  guaranteed present on 1607, yields real physical pixels — best for QA
  coordinate determinism). `SetProcessDpiAwarenessContext` (1703+) is NOT on
  1607; the code must degrade gracefully:
  `SetProcessDpiAwarenessContext` → `SetProcessDpiAwareness` (shcore) →
  `SetProcessDPIAware` (user32).
- DPI mode is declared via an explicit `DllCall` at the very top of the script
  (before any GUI or coordinate call), NOT via a static Ahk2Exe manifest
  directive — so the probe-and-fallback logic can run.
- "Round-trip lands on target" is measured by: `MouseMove` to known coordinates
  (`CoordMode "Mouse","Screen"`) → `GetCursorPos` via `DllCall`, asserting ≤ 1px
  delta on each axis, repeated at the four screen corners and the center.
- The spike targets the primary monitor only, but reports the virtual-desktop
  metrics (`SM_XVIRTUALSCREEN`, `SM_YVIRTUALSCREEN`, `SM_CXVIRTUALSCREEN`,
  `SM_CYVIRTUALSCREEN`) for use by later phases.

### Go/No-Go Decision & Escape Path
- Pass bar for "Go" (stay on AHK): the exe launches as a standard user with
  Mark-of-the-Web intact AND the coordinate round-trip is ≤ 1px AND it is not
  hard-blocked by AppLocker/SmartScreen/AV (or is unblockable via a documented
  standard-user path). Any hard, unrecoverable failure triggers evaluation of
  the pre-researched Go fallback.
- Escape-path order if the portable exe is blocked: (1) right-click → Unblock /
  `Unblock-File` (standard user, no admin), (2) request an IT AppLocker
  allow-rule by path/publisher, (3) code-sign the exe, (4) switch to the
  pure-Go zero-CGO fallback.
- The decision is recorded as a dated row in the PROJECT.md Key Decisions table
  **and** in `docs/PHASE0-FINDINGS.md` with the raw on-target results.
- The on-target test is executed by a human operator following
  `docs/PHASE0-TEST-PROTOCOL.md`; results are returned via the protocol's
  results template. Phase 0 verification remains `human_needed` until those
  results are returned (assuming pass is explicitly rejected — it would violate
  the hard-gate intent).

### UIPI Constraint Documentation
- The UIPI boundary (a standard-user process cannot drive elevated/admin
  windows) is documented in PROJECT.md (Constraints / Out of Scope — extend the
  existing entries) and the user-facing message is specified in
  `docs/PHASE0-FINDINGS.md`.
- Intended user-facing message wording: *"WinMouse can't send input to this
  window because it's running as administrator. Run the target app without
  elevation, or ask IT to allow-list WinMouse."*
- Detection is documented only, not built in the spike: later phases detect an
  ineffective `SendInput` to a foreground elevated window and surface the
  message. Building detection now is out of scope and deferred.

### Claude's Discretion
- Exact AHK source structure, helper function decomposition, MsgBox formatting,
  results-template field layout, and PHASE0-TEST-PROTOCOL.md step granularity
  are at Claude's discretion within the decisions above.

</decisions>

<code_context>
## Existing Code Insights

### Reusable Assets
- None — greenfield project. No `src/`, no vendored libraries, no codebase maps.

### Established Patterns
- None yet. CLAUDE.md documents the intended stack (AutoHotkey v2 2.0.26,
  Ahk2Exe with AutoHotkey64 base, vendored single-file libs, JSON sidecar) and
  the Win32 API strategy (RegisterHotKey / WH_KEYBOARD_LL / SendInput /
  CoordMode Screen / DPI pinned) — these guide the spike.

### Integration Points
- This phase establishes the build entry point (`build.bat`) and source layout
  (`src/`) that Phase 1 (Foundation) will extend into the real portable build
  pipeline.

</code_context>

<specifics>
## Specific Ideas

- DPI API fallback chain is explicit and ordered:
  `SetProcessDpiAwarenessContext` → `SetProcessDpiAwareness` →
  `SetProcessDPIAware`; the spike proves the round-trip under
  `SetProcessDPIAware` (the path guaranteed on build 14393).
- Coordinate round-trip tolerance is ≤ 1px at 5 points (4 corners + center).
- User-facing UIPI message string is fixed (see decision above) so later phases
  reuse the exact wording.
- The deliverable is structured so a human operator can run it on the locked-down
  target and report back via a results template (PHASE0-TEST-PROTOCOL.md).

</specifics>

<deferred>
## Deferred Ideas

- Vendoring FindText.ahk / cJson.ahk — deferred to the phases that need them.
- Building runtime UIPI detection + the actual user-facing message surface —
  deferred to later phases (Phase 0 documents the constraint only).
- Multi-monitor coordinate handling beyond reporting virtual-desktop metrics —
  deferred to later coordinate/capture phases.
- Code signing tooling — only invoked if the on-target test shows the unsigned
  exe is hard-blocked (escape path 3).

</deferred>
