# Phase 3: Input Injection - Context

**Gathered:** 2026-05-20
**Status:** Ready for planning

<domain>
## Phase Boundary

Build the **single input-synthesis chokepoint** as a leaf component, before any
step type depends on it: `SendInput`-based scancode keyboard injection (incl.
the `0xE0` extended-key prefix) and absolute virtual-desktop mouse positioning,
the **self-injection sentinel** that closes the Phase-2 hook feedback loop, and
the real **modifier-release-on-abort** implementation that fills the Phase-2
`ReleaseHeldModifiers_Stub()` contract.

Covers requirement **ACT-04** (press a key or key combination). SC-2 (sentinel
closes the loop), SC-3 (no stuck modifiers on abort), and SC-4 (absolute
virtual-desktop mouse) are infrastructure for later phases that consume the
injector.

In scope: the injection API primitives (key/combo, text, absolute mouse-move +
button down/up) as the chokepoint every step type calls; SendLevel/InputLevel
configuration so injected events do not re-trigger the Phase-2 hook; an
injector-held modifier-tracking set + the real `ReleaseHeldModifiers()` body
(replacing the Phase-2 stub); absolute mouse normalization (0–65535 virtual
desktop) reusing the Phase-0-reported metrics; the static gate + operator
protocol extensions.

Out of this phase: **step types** — mouse click, type-text, delay (Phase 4
consumes the injector primitives); image-click (Phase 5); tray/UI (Phase 6).
Phase 3 builds the chokepoint, not the steps that call it.

</domain>

<decisions>
## Implementation Decisions

### Injection API & Keyboard Encoding
- **Injection mechanism:** AHK `SendInput` (`SendMode "Input"`) as the only
  injection path — CLAUDE.md mandate ("`Send`/`SendInput`/`Click` default to
  this"; "modern, fastest, most reliable; injects an atomic batch the target
  app can't interleave"). NO raw `DllCall("SendInput")` keyboard path
  ("No glue code against raw Win32"); raw `DllCall SendInput MOUSEINPUT`
  remains an explicitly *documented fallback* for mouse only if AHK
  `MouseMove`/`Click` proves insufficient for virtual-desktop normalization
  (see Absolute Mouse Positioning).
- **Keyboard encoding:** scancode-based, including the `0xE0` extended-key
  prefix for extended keys (arrows, Ins/Del/Home/End/PgUp/PgDn, RCtrl, RAlt,
  NumpadDiv, NumpadEnter, etc.) so a "press Enter / Tab / Ctrl+S" step is
  delivered correctly regardless of the target's keyboard-layout interpretation
  (SC-1).
- **Key-combo step semantics:** a "press a key or key combination" step is
  delivered as one **atomic SendInput chord** (e.g. `^s` ⇒ Ctrl down + S + Ctrl
  up in one batch). Batches kept small so the panic-abort flag check between
  steps stays low-latency (CLAUDE.md panic strategy).
- **Target-rejection fallback:** SendInput is the primary path. `SendEvent` (or
  `SendPlay`) is a **manually documented** fallback only — never an automatic
  retry on failure — used only if a specific target is confirmed to reject
  SendInput (CLAUDE.md).

### Self-Injection Sentinel (close the Phase-2 hook feedback loop)
- **Sentinel mechanism:** AHK-native **`SendLevel` / `#InputLevel`** — the
  injector sets a `SendLevel` lower than the Phase-2 keyboard hook's
  `#InputLevel` so the hook automatically ignores script-generated input.
  The `dwExtraInfo` sentinel is the conceptual contract; the implementation
  uses AHK's built-in self-input suppression (no raw `DllCall SendInput` and
  no manual `dwExtraInfo` magic value — CLAUDE.md: no raw Win32 glue).
- **Enforcement location:** rely on AHK's built-in keyboard-hook self-input
  suppression. The Phase-2 hook handler bodies (`TriggerHandler`,
  `TriggerUpHandler`, `PanicHandler`) stay **byte-clean / token-clean** — no
  sentinel-check code added to them (check-17 / check-25 stay GREEN; Phase-2
  region structure preserved; the Phase-2 stub-contract surface is what
  changes, not the hook bodies). Configure `#InputLevel` for the hook
  (registration-site only) so the injector's SendLevel is strictly less.
- **End-to-end verification (Linux):** the static gate asserts the
  SendLevel/InputLevel construct is present (Phase 0/1/2 anchor-to-executable-
  lines discipline). The operator protocol adds the **end-to-end scenario**:
  arm a trigger, inject a key that collides with that trigger, confirm the
  Phase-2 hook does **not** re-fire — this is the SC-2 truth and is
  `human_needed` (Phase 0/1/2/2.1 precedent).
- **Panic vs injected input:** the panic key is **physical-only** — injected
  input must never trigger panic and must never mask the hook's panic
  detection. This invariant is preserved by SendLevel suppression (injected
  events skip the hook entirely) plus the unchanged `$Pause`/`$CtrlBreak`
  panic registration.

### Modifier-Release-on-Abort (real implementation of the Phase-2 contract)
- **Release scope:** on any abort (panic) or natural end-of-sequence, the
  injector sends key-up for **only the modifiers it itself pressed and is
  still logically holding** — never touches a modifier the injector did not
  press. This protects the user's real physically-held keys from being
  spuriously released (SC-3 — no stuck Ctrl/Alt/Shift, and no false-release
  either).
- **Tracking granularity:** the injector maintains an explicit
  **"injector-held" set** (per-modifier reference counters keyed by
  Ctrl/Alt/Shift/Win as applicable): a chord's down increments, its up
  decrements; on abort the `finally` path sends `{Mod up}` for every modifier
  with a positive count and resets the counts to zero. Counters (not booleans)
  handle nested chords cleanly.
- **Wiring to the Phase-2 worker:** Phase 3 **replaces only the body of the
  existing `ReleaseHeldModifiers_Stub()` function** (Phase-2 hook point,
  currently at ~line 759 in `src/WinMouse.ahk`); rename to
  `ReleaseHeldModifiers()` if appropriate, or keep the stub name and fill its
  body — the Phase-2 worker's `finally` call site stays unchanged. The
  worker's single-flight + abort-poll structure and the Phase-2 hook handlers
  are **not modified** (additive — body-only replacement of one defined
  function).
- **Order on abort:** on a panic/abort signal: (1) stop dispatching further
  SendInput immediately, (2) release injector-held modifiers (even mid-chord
  — never leave a stuck Ctrl/Alt/Shift just because the abort fired between
  the down and the matching up), (3) run the Phase-2 worker `finally`
  cleanup. Small SendInput batches (Area 1, Q3) keep step (1) latency low.

### Absolute Mouse Positioning
- **Coordinate model:** absolute, `MOUSEEVENTF_ABSOLUTE | MOUSEEVENTF_VIRTUALDESK`,
  X/Y **normalized to 0–65535 over the virtual desktop** using the Phase-0-
  reported metrics (`SM_XVIRTUALSCREEN`, `SM_YVIRTUALSCREEN`,
  `SM_CXVIRTUALSCREEN`, `SM_CYVIRTUALSCREEN`). Correct across multiple
  monitors (SC-4, CLAUDE.md). Coordinates are captured/replayed under the
  same `CoordMode "Mouse","Screen"` Phase 0 verified.
- **AHK API:** primary path is AHK `MouseMove`/`Click` with
  `CoordMode "Mouse","Screen"` (CLAUDE.md). A **documented fallback** is a raw
  `DllCall("SendInput", ...)` `MOUSEINPUT` with the
  ABSOLUTE|VIRTUALDESK flags + 0–65535 normalization, used only if AHK's
  MouseMove proves insufficient for virtual-desktop normalization on the
  target (mirrors Phase 0's `SetCursorPos` documented-but-not-active note).
  Phase 3 may include the fallback as commented code so a later swap is
  trivial.
- **Click types covered now:** Phase 3 delivers the **injector chokepoint
  primitives** — `Inject*` functions for key/combo (ACT-04), text, absolute
  mouse-move, and button down/up. The actual click / type-text / delay
  **step types** (ACT-01/ACT-03/ACT-05) are Phase 4 (consumers) and the
  image-click step is Phase 5 — they call into this phase's primitives.
- **DPI interaction:** rely on the **process-wide DPI awareness already set
  first at startup** (the verbatim Phase-0 `ApplyBestDpiAwareness()` block,
  proven `SetProcessDPIAware` on build 14393); the injector assumes physical
  pixels and does no per-call DPI handling.

### Claude's Discretion
- Exact AHK module/function decomposition for the injector (`InjectKey`,
  `InjectChord`, `InjectText`, `InjectMouseMove`, `InjectMouseButton`,
  `ReleaseHeldModifiers`); the exact modifier-tracking shape (per-modifier
  counters in a Map vs four globals); the exact SendLevel/InputLevel numbers
  (so long as injector level < hook level); the 0–65535 normalization helper;
  wave decomposition; static-gate check numbers continuing after 25; the
  operator-protocol SC-7 scenario wording — all Claude's discretion within
  the locked decisions above, subject to: no new `#Include`; `build.bat`
  untouched; the Phase-1 region (lines 1–295) byte-frozen (md5
  `9268f2bf9db99dc28534cb4b6dc83a7d`, gate-anchored); the Phase-2 hook
  handlers token-clean and unchanged; the Phase-2 worker structure preserved;
  both static gates exit 0 and 13/15 byte-identical.

</decisions>

<code_context>
## Existing Code Insights

### Reusable Assets
- `src/WinMouse.ahk` Phase-2 region (~line 296 → EOF) — `State`,
  `InstallKeybdHook`, `RegisterTriggers`/`HkPrefix`/`ClassifyAndValidate`
  (Phase 2.1), `TriggerHandler`/`TriggerUpHandler`/`PanicHandler`,
  `WorkerTick` stub, `Watchdog`, `RegisterPanic`. The Phase-2 worker `finally`
  already calls `ReleaseHeldModifiers_Stub()` (line ~750) — Phase 3 fills the
  stub body (~line 759).
- `scripts/check-foundation.sh` 25 checks — extend with Phase-3 checks (≥26),
  anchor-to-executable-lines, `p2red`→finalize discipline; Phase-1 md5 anchor
  (check 25) carries forward unchanged.
- `docs/PHASE2-TEST-PROTOCOL.md` operator-protocol pattern (HARD GATE banner,
  RESULTS TEMPLATE, SC sections) — **extend in place** with SC-7 (Phase-3
  scenarios: chord delivery incl. extended keys, sentinel-loop closure, no
  stuck modifier on panic mid-chord, virtual-desktop multi-monitor mouse).
- Phase-0-reported virtual-desktop metrics (`SM_X/YVIRTUALSCREEN`,
  `SM_CX/CYVIRTUALSCREEN`) in `src/spike/feasibility.ahk` — the same metrics
  the injector normalizes against.

### Established Patterns
- AHK v2 native primitives only; no raw Win32 glue for hooks/keyboard
  (mouse-absolute raw DllCall is a documented fallback only). Sub-ms hook
  handlers (forbidden-token-clean) preserved. Static gate + operator protocol
  (Linux: no AHK, no Wine) — behavioral truth `human_needed` (Phase 0/1/2/2.1
  precedent — static green is NOT the phase gate).

### Integration Points
- Hook ↔ injector via SendLevel/InputLevel (AHK-native self-input
  suppression). Worker `finally` ↔ injector via the filled
  `ReleaseHeldModifiers()` function. Phase 4 (sequence engine) and Phase 5
  (image-click) consume the injector primitives.

</code_context>

<specifics>
## Specific Ideas
- `SendInput` via AHK `Send`/`SendInput` with `SendMode "Input"`; scancode incl. `0xE0` extended-key prefix; atomic small-batch chord; `SendEvent` is manual-only documented fallback.
- AHK-native `SendLevel`/`#InputLevel` for self-injection suppression — no raw `dwExtraInfo` DllCall; no change to Phase-2 hook handler bodies.
- Injector-held modifier counters; on panic: stop SendInput, release injector-held mods (even mid-chord), then worker finally; `ReleaseHeldModifiers_Stub()` body replaced in place.
- Absolute mouse via `MOUSEEVENTF_ABSOLUTE | MOUSEEVENTF_VIRTUALDESK` with 0–65535 normalization over the Phase-0 virtual-desktop metrics; `MouseMove`/`Click` + `CoordMode "Mouse","Screen"` primary; raw `DllCall SendInput MOUSEINPUT` fallback documented only.
- Phase 3 delivers injector primitives (key/combo/text/mouse-move/button), NOT step types (those are Phase 4/5 consumers).

</specifics>

<deferred>
## Deferred Ideas
- Step types — mouse click (ACT-01), type-text (ACT-03), wait/delay (ACT-05) — Phase 4 consumers.
- Image-click step (IMG-01..IMG-05, incl. wait-for-appearance) — Phase 5.
- User-configurable panic key — later phase.
- Tray / binding-management UI — Phase 6.
- SendEvent/SendPlay as an automatic fallback (rejected — manual documented only).
- Per-call DPI handling — rejected (rely on process-wide DPI set at Phase 0/1 startup).
</deferred>
