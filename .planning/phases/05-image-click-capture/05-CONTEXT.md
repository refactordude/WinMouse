# Phase 5: Image-Click & Capture - Context

**Gathered:** 2026-05-21
**Status:** Ready for planning

<domain>
## Phase Boundary

Deliver the product's headline QA-reliability differentiator: an `image` step type
that locates a user-supplied PNG template on screen and clicks its anchor, or
aborts the running sequence rather than ever clicking a best-guess location.
Plus the on-screen coordinate-capture affordance (ACT-02) that shares the same
virtual-desktop coordinate space as `InjectMouseMove` (Phase 3) and the
click step (Phase 4).

Covers requirements: **ACT-02** (capture coord via on-screen hotkey),
**IMG-01** (PNG template-match-and-click step type), **IMG-02** (abort on
not-found, no best-guess click), **IMG-03** (per-step match tolerance / threshold),
**IMG-04** (optional X/Y/W/H search-region restriction), **IMG-05** (optional
`wait_ms` poll-for-appearance + panic-responsive during wait + zero-or-unset
preserves single-shot fail-fast), **STEP-04** (per-step failure reporting:
which step + why + scores).

SC-1..SC-6 of the phase goal map to:
- SC-1 (template-match-and-click; default single-shot, optional polling) →
  `DispatchImage` adds `case "image"` to Phase-4 `DispatchStep`; `wait_ms`
  field controls single-shot vs poll behavior.
- SC-2 (fail immediately on not-found / wait-timeout, never best-guess click) →
  FindText returns 0 hits → `State.Abort := true` + worker-self-abort; same
  failure path as Phase 4 D-17.
- SC-3 (ambiguity → abort, never best-guess) → FindText returns ≥2 hits
  with runner-up score within fixed `0.05` margin → treated as
  not-confidently-found, same abort path.
- SC-4 (user-settable tolerance + optional X/Y/W/H region + per-step
  failure report with scores) → `tolerance` / `region` step fields;
  STEP-04 failure report includes best/runner-up scores for image steps.
- SC-5 (capture hotkey records virtual-desktop X,Y; verified via
  capture→inject round-trip) → `Ctrl+Shift+NumpadDot` capture key shows
  X,Y in MsgBox; operator pastes into config; round-trip is the SC-9
  operator gate.
- SC-6 (wait_ms timeout; panic-responsive during wait; zero/unset preserves
  single-shot) → chunked `Sleep(10 ms)` loop polls `State.Abort` at 100 Hz
  inside a 250 ms poll-cadence outer search loop; SAFE-01 inherited from
  Phase 4 D-05/D-06.

In scope: vendoring `lib/FindText.ahk` (v2 branch, v9.7+); one new
`#Include` in `src/WinMouse.ahk` (the ONLY new include in Phase 5);
`DispatchImage` helper alongside the Phase-4 dispatcher cluster; `case "image":`
in `DispatchStep`; `ValidateStep` extension for `image`-type field-shape
checks (file existence, tolerance range, region shape, wait_ms ≥ 0, anchor
∈ {center, topleft}); coordinate-capture hotkey (`Ctrl+Shift+NumpadDot`)
registered via the same Phase-2 `Hotkey()` discipline; STEP-04 failure
report surface (tray-tooltip change + MsgBox with scores); static gate
checks ≥ 38 (`p5_red` substrate → `fail()` finalize); SC-9 a-f extensions
to `docs/PHASE2-TEST-PROTOCOL.md` (extend in place).

Out of this phase: the **step builder UI** (Phase 6); the **dry-run UI**
(Phase 6 / STEP-03); the **tray running indicator** beyond the failure-state
tooltip change (Phase 6 / UI-01); **recording live actions** (out of scope
per PROJECT.md); **arming/disarming master toggle** (out of scope per
PROJECT.md); **per-monitor DPI awareness** (process-wide DPI is set at
Phase-0/1 startup; per-monitor is out of v1 scope); **auto-scaling the
template by detected DPI factor** (template captured + searched under same
DPI context is the documented constraint).

</domain>

<decisions>
## Implementation Decisions

### Template Matching Configuration (GA-1)
- **D-01: Library — `FindText.ahk` v2 branch, ≥ v9.7, vendored as single file
  at `lib/FindText.ahk`.** CLAUDE.md mandate. OpenCV / opencv-ahk / GoCV /
  EmguCV explicitly prohibited (breaks single-exe / no-preinstalled-runtime
  constraints). Pure-AHK template matching is the only path satisfying
  PROJECT.md "portable .exe" + "no installer" + "no admin".
- **D-02: Default tolerance — `err0 = 0.00001` (background), `err1 = 0.00001`
  (text).** Near-exact match honoring CLAUDE.md "a wrong click is worse
  than no click". User-overridable per step via the `tolerance` field
  (float 0.0..1.0; applies to BOTH `err0` and `err1` symmetrically in
  v1 — per-direction `err0`/`err1` exposure deferred to v2).
- **D-03: Ambiguity margin — FIXED `0.05`.** If FindText returns ≥2
  candidate regions whose runner-up score is within `0.05` of the best,
  the step is treated as `not-confidently-found` and aborts (never
  best-guess clicks). Margin is NOT user-tunable in v1 (locked guard for
  the "wrong click" failure mode); per-step margin override deferred to
  v2 alongside per-direction tolerance.
- **D-04: Dilation algorithm — ENABLED** (`FindText.dilateAlgo := 1`,
  v9.7+). Improves matching on anti-aliased / sub-pixel UI without
  loosening tolerances. Not user-tunable per step in v1.
- **D-05: DPI / scaling — process-wide `SetProcessDPIAware` set at
  startup (inherited from Phase 0 / Phase 1 D-decisions, lines 1-295
  Phase-1 region byte-frozen); template captured + searched under the
  SAME DPI context. Per-monitor DPI awareness OUT of v1 scope; documented
  in SC-9 operator protocol as a constraint, not a code path.

### Image-Click Step Schema & Worker Integration (GA-2)
- **D-06: Step JSON shape (extends Phase 4 D-01 discriminated union with
  `"image"`).** Required + optional fields:
  ```json
  {
    "type": "image",
    "path": "<rel-or-abs-PNG-path>",      // required
    "tolerance": 0.00001,                  // optional, default 0.00001
    "region": null,                        // optional, default null (full virtual desktop)
    "wait_ms": 0,                          // optional, default 0 (single-shot)
    "anchor": "center"                     // optional, default "center"
  }
  ```
  `region` when set: `{"x":INT,"y":INT,"w":INT,"h":INT}` in
  virtual-desktop coordinates (D-10). `wait_ms` ≥ 0; `anchor` ∈
  `{"center","topleft"}` (D-09). All other shapes rejected at load time
  via D-12 (extends Phase 4 D-16).
- **D-07: PNG path resolution — relative paths resolve to `A_ScriptDir`
  (where `WinMouse.exe` lives); absolute paths used as-is.** Missing
  template file → load-time step-shape rejection at registration
  (extends Phase 4 D-16 `ValidateStep` aggregation); the binding is
  skipped, not registered as a Hotkey, exactly like a Phase-2.1
  zero-mod binding. Atomic file-existence probe via `FileExist(path)`
  at load time. NO runtime file probe (kept off the worker hot path).
- **D-08: Worker integration — `case "image":` added to `DispatchStep`
  switch in `src/WinMouse.ahk` Phase-4 dispatcher region.** New
  `DispatchImage(step)` helper alongside `DispatchClick`/`DispatchType`/
  `DispatchWait`/`MouseBtnName`. Phase-4 dispatcher cluster (between
  SetTimer Watchdog and Phase-3 banner per Plan 04-02) is the locked
  extension point — Phase 5 INSERTS a new helper into that cluster
  in the same idiomatic style; does NOT modify the existing
  `DispatchClick`/`DispatchType`/`DispatchWait` helpers.
- **D-09: Click anchor — `anchor` field ∈ `{"center","topleft"}`,
  default `"center"`.** `center` matches FindText match-rect center
  (intuitive for QA-pointed targets); `topleft` matches FindText
  native return (pixel-precise overlays). After computing anchor X,Y
  in virtual-desktop coords, `DispatchImage` calls
  `InjectMouseMove(x,y)` then `InjectMouseButton("Left","Click")` —
  the Phase-3 chokepoint contract is honored verbatim (D-08 Phase-4
  two-call discipline extended to image clicks). No new mouse
  primitive.
- **D-10: Search region coord space — virtual-desktop X/Y/W/H** (same
  coord space as `InjectMouseMove` per Phase 3 RESEARCH NOTE B + SC-7d).
  Captured by ACT-02 capture hotkey in the same space (D-13). When
  `region == null`, search the full virtual desktop. Multi-monitor
  cases require operator UAT (SC-9e behavioral gate).
- **D-11: `DispatchImage` performance budget — < 300 ms per step
  on the LTSB target** for a 100×100-px template against a
  1920×1080 full-virtual-desktop search (corroborated by CLAUDE.md
  "per-trigger image-click that takes 100-300 ms is perfectly
  acceptable for QA macro use; correctness matters, latency does
  not"). Regions of interest (D-10) shrink the search area when
  needed. NO precompiled FindText cache in v1 (deferred — the
  FindText pre-process step is fast enough at v1 template sizes).

### Step-Shape Validator Extension (GA-2 cont.)
- **D-12: `ValidateStep` extension** (extends Phase 4 D-16):
  - `image` discriminator added to the per-type field probe table:
    - `path` ∈ String, non-empty; `FileExist(resolved_path)` truthy
      (where `resolved_path = A_ScriptDir "\" path` for relative,
      `path` for absolute). Missing file → reject with diagnostic
      including the absolute resolved path so the operator can
      see where WinMouse looked.
    - `tolerance` ∈ Float OR Integer, optional; if present must be
      `≥ 0.0` and `≤ 1.0`. Default `0.00001` applied at dispatch
      time, not load time (lazy default).
    - `region` ∈ Map OR `""` (treated as absent) OR Phase-4 JSON-null
      decoded as cJson's null sentinel (test via cJson conventions
      verified by Phase 4 D-04); if present must have integer keys
      `x`/`y`/`w`/`h` with `w > 0` and `h > 0`.
    - `wait_ms` ∈ Integer, optional, default `0`; must be `≥ 0`
      (negative rejected; symmetric with Phase 4 D-03 `wait` step).
    - `anchor` ∈ String, optional, default `"center"`; must be
      `"center"` or `"topleft"`.
  - All checks throw `ValueError("binding '" nm "': step " idx " " reason)`
    folded into existing Phase-2.1 `bad .=` aggregation — same surface,
    same MsgBox, never a parallel error path.

### Coordinate Capture (ACT-02) — GA-3
- **D-13: Capture-key default binding — `Ctrl+Shift+NumpadDot`.**
  Modifier-protected per the universal Phase-2.1 ≥1-mod rule
  (numpad family + ≥2 modifiers exceeds the ≥1-modifier minimum);
  numpad-space binding keeps it in the "background-utility" key
  pool, won't collide with general-key triggers (Phase 2.1) or
  Pause/Break panic (Phase 2). Registered via the SAME Phase-2
  `Hotkey()` discipline (`$`-forced + InputLevel "I1" per Phase-3
  D-3 sentinel) at startup; co-existent with binding-trigger
  Hotkey registrations.
- **D-14: Capture interaction model — MsgBox shows captured
  virtual-desktop X,Y; operator hand-copies the values into
  `winmouse.config.json`** (no step-builder UI in v1 — that's
  Phase 6 / STEP-01). MsgBox content: `"Captured: X=<int> Y=<int>\n\nCopy into 'x'/'y' fields of your click or 'region.x'/'region.y' of your image step."`.
  Capture handler:
  1. `MouseGetPos &x, &y` with `CoordMode "Mouse", "Screen"` (same
     CoordMode discipline as Phase 3 / SC-7d).
  2. MsgBox the values.
  3. NO write to config (no editor in v1; lazy-write discipline
     from Phase 1 preserved — capture does not touch the config file).
- **D-15: SC-5 round-trip gate — operator captures X,Y; pastes into
  a `click` step; triggers the binding; verifies the cursor lands at
  the captured X,Y on the same display at the target DPI.** Round-trip
  proves the capture→inject coord space match. This is the SC-9f
  operator UAT scenario (`human_needed` on LTSB target).

### Wait-for-Appearance Polling (IMG-05) — GA-3 cont.
- **D-16: Outer poll cadence — `250 ms` per FindText search; inner
  abort-poll uses the Phase-4 D-05/D-06 chunked `Sleep(10 ms)`
  loop.** `DispatchImage` wait-loop shape:
  ```
  target := A_TickCount + step["wait_ms"]
  loop {
      if (State.Abort)
          break
      result := FindText(...)             ; one search
      if (result has a single confident hit)
          { found := result; break }      ; click happens after loop
      remaining := target - A_TickCount
      if (remaining <= 0)
          break                            ; timeout — fail-fast
      ; sleep up to 250 ms in 10 ms chunks (panic-poll at 100 Hz)
      poll_target := A_TickCount + Min(250, remaining)
      loop {
          if (State.Abort)
              break 2                      ; break out of BOTH loops
          chunk_remaining := poll_target - A_TickCount
          if (chunk_remaining <= 0)
              break
          Sleep(chunk_remaining < 10 ? chunk_remaining : 10)
      }
  }
  ```
- **D-17: `wait_ms = 0` (or unset/missing) — single-shot search
  semantics.** `target = A_TickCount + 0`; outer loop runs at most
  once because `remaining <= 0` after the first FindText returns;
  preserves IMG-05's "zero/unset preserves single-shot fail-fast
  behavior (backward compatible)". Validation: `wait_ms` is optional
  (D-12); when absent, treat as `0`.
- **D-18: Panic responsiveness during wait — guaranteed ≤ 50 ms
  (SAFE-01 + Phase 4 D-07 SC-3 inheritance).** The inner
  `Sleep(10 ms)`-chunk loop polls `State.Abort` at 100 Hz; on a
  panic-press the loop breaks out of both the inner and outer
  `loop` constructs via `break 2`. Cursor + modifier state stays
  clean (D-13 Phase-4 envelope byte-stable; `ReleaseHeldModifiers`
  in `finally` unchanged).

### Failure Reporting (STEP-04) — GA-4
- **D-19: Failure surface — two-tier.**
  - **Tier 1 (tray tooltip change, immediate, non-blocking):** On
    step failure, set the tray tooltip to
    `"WinMouse — step <N> failed (<reason>)"` (e.g.
    `"WinMouse — step 3 failed (image not found)"`). Tooltip
    persists until the next trigger fires (which resets it to the
    armed state).
  - **Tier 2 (MsgBox, off-hook, optional dismiss):** A
    `SetTimer(..., -1)` queued MsgBox shows the full failure
    report — listed below in D-20 — off the hook and off the
    worker fast path. The MsgBox is informational; closing it
    re-arms the tray.
  Tier 2 is DEFERRED if `State.Abort` was set by panic (operator
  is already disarming intentionally — a popup would race the
  panic intent). On panic the tray tooltip-tier still fires
  ("step N aborted by panic") but no MsgBox.
- **D-20: Failure report payload — image step.**
  ```
  Step <N> (type=image) failed.
  Path:           <resolved absolute path>
  Reason:         not_found | ambiguous | timeout | not_a_valid_image
  Tolerance:      <float>
  Region:         <full-desktop | {x,y,w,h}>
  Best score:     <float, 0.0..1.0 — only when ≥1 hit>
  Runner-up:      <float, 0.0..1.0 — only when ≥2 hits>
  Match count:    <int>
  Wait timeout:   <wait_ms or "single-shot">
  ```
  For non-image step failures (Phase 4 step types — e.g. a `click`
  step with a malformed `x` slipping past the validator — should
  be impossible per D-12; defence-in-depth only) the payload is
  simpler: `Step <N> (type=<t>) failed. Reason: <reason>`.

### Static Gate & Operator Protocol (GA-4 cont.)
- **D-21: Static gate `scripts/check-foundation.sh` extends with
  Phase-5 checks numbered ≥ 38.** Mirrors Plan-02-01 / 02.1-01 /
  03-01 / 04-01 "wave-0 substrate" precedent: introduce checks
  as EXPECTED-RED via a `p5_red` counter on the substrate plan,
  flip to `fail()` and REMOVE the `p5_red` mechanism on the
  finalize plan (per Plan-02-03 / 02.1-03 / 03-03 / 04-03
  finalize discipline). Anchor every check to executable AHK
  lines (or `lib/FindText.ahk` presence — never free prose).
  Phase-1 md5 `9268f2bf9db99dc28534cb4b6dc83a7d` (lines 1-295)
  + Phase-2 hook handler bodies token-clean (check 17/25) +
  Phase-3 region byte-stable + Phase-4 WorkerTick envelope
  byte-stable + Phase-4 dispatcher cluster byte-stable
  through Phase 5 — Phase 5 only INSERTS `DispatchImage` into
  the cluster, adds `case "image":` to `DispatchStep`, adds
  the capture-key hotkey + handler, and extends `ValidateStep`
  with image-type checks. Suggested coverage:
  - check 38: `#Include` count is 2 (cJson + FindText); both
    paths anchored to `lib/cJson.ahk` and `lib/FindText.ahk`
    respectively.
  - check 39: `lib/FindText.ahk` exists; first-line signature
    matches the v9.7+ banner; md5 of file is captured and
    recorded in a comment block so future drift surfaces
    (mirror Phase-1 md5 freeze pattern).
  - check 40: `DispatchImage` defined; `case "image":` in
    `DispatchStep` switch.
  - check 41: `ValidateStep` has the `image`-type field probes
    (path String + FileExist + tolerance range + region shape +
    wait_ms ≥ 0 + anchor ∈ {center,topleft}).
  - check 42: capture-key handler `CaptureCoord` defined;
    registered via a `Hotkey()` call with `"I1"` InputLevel
    (same Phase-3 sentinel discipline) at the same scope as
    binding-trigger registrations.
  - check 43: tray tooltip change site exists (e.g. an
    A_TrayTip / TraySetTip call referenced from a `ReportStepFailure`
    helper).
  - check 44: `DispatchImage` wait-loop has `A_TickCount`,
    `Sleep(`, `if (State.Abort)`, AND a FindText call — the
    D-16 chunked-poll signature.
  - check 45: `DispatchImage` references the `0.05` ambiguity
    margin literal AND a runner-up check (anchors D-03
    not-confidently-found guard).
  - check 46: byte-stable Phase-4 dispatcher cluster envelope
    (the Phase-4 helpers `DispatchClick`/`DispatchType`/
    `DispatchWait`/`MouseBtnName` retain their Plan-04-02
    signatures; Phase 5 only ADDS, never modifies).
  - Discretion on exact check numbers + the existential / md5 /
    token-shape pattern per check, mirroring prior phases.
- **D-22: Operator protocol extends `docs/PHASE2-TEST-PROTOCOL.md`
  IN PLACE with SC-9 a-f.** Mirrors Plan 03-01 / 04-01 "extend
  in place" lock. NO `PHASE5-TEST-PROTOCOL.md` file. SC-9
  scenarios:
  - **SC-9a (IMG-01 happy path):** Place a small distinctive PNG
    template (e.g. Notepad's "File" menu) on screen; build an
    `image` step pointing at it; trigger; verify cursor lands on
    the menu and click fires; menu opens.
  - **SC-9b (IMG-02 not-found):** Trigger an `image` step whose
    template is NOT on screen; verify the step fails (tray
    tooltip + MsgBox); verify the SEQUENCE aborts (no later
    steps run); verify no best-guess click was emitted (the
    cursor stays where it was).
  - **SC-9c (IMG-03 ambiguity):** Place TWO identical templates
    on screen (e.g. two open Notepad windows with the same
    title-bar pixel); trigger; verify step fails with
    `ambiguous` reason; sequence aborts.
  - **SC-9d (IMG-03 + IMG-04 tolerance + region):** Build an
    `image` step with `tolerance: 0.01` (looser) and
    `region: {x:0, y:0, w:960, h:540}` (top-left quadrant);
    verify the step succeeds at the looser tolerance when the
    exact match would fail; verify it does NOT match templates
    outside the region.
  - **SC-9e (IMG-05 wait-for-appearance + panic):** Build an
    `image` step with `wait_ms: 5000`; trigger when the target
    is NOT on screen; within the 5 s window bring the target on
    screen — verify the step succeeds + clicks. Then re-run
    and press panic mid-wait; verify abort within ≤ 50 ms
    (matches Phase 4 D-07).
  - **SC-9f (ACT-02 capture round-trip):** Press
    `Ctrl+Shift+NumpadDot` over a target; copy X,Y from the
    MsgBox into a `click` step; trigger; verify the cursor
    lands at the captured X,Y on the same display at the
    target DPI (this is the SC-5 round-trip gate).
  SC-1..SC-8 stay byte-prose-stable (Plan 04-01 / 03-01 /
  02.1-01 precedent diff-check).

### FindText Vendoring (GA-4 cont.)
- **D-23: `lib/FindText.ahk` is the v2-branch single file, vendored
  verbatim. Source URL recorded in a `# Vendored from: <url>
  (v9.7+, MD5: <hash>)` header comment.** The file is NEVER
  edited locally (zero forks). `build.bat` UNCHANGED — Ahk2Exe
  bundles whatever `#Include` resolves at compile time. One new
  `#Include lib/FindText.ahk` in `src/WinMouse.ahk` (the ONLY
  new include in Phase 5). Static check 38 enforces
  `#Include count == 2` (cJson + FindText). Phase-1 region
  (lines 1-295) byte-frozen by md5 includes the existing
  cJson include line at line N; Phase 5's new include must
  NOT touch lines 1-295 — it lands BELOW that range.

### Worker Loop & Cross-Cutting Discipline (additive only)
- **D-24: WorkerTick body stays byte-stable from Plan 04-02.** The
  for-step loop + D-12 pre-step abort gate + D-17 defensive guard
  + D-13 try/finally envelope are NOT touched in Phase 5. Phase 5
  ONLY adds a `case "image":` branch INSIDE `DispatchStep` (one
  case-statement insertion) — the for-loop and switch dispatcher
  scaffold stay byte-stable.
- **D-25: `ReleaseHeldModifiers` call site at the END of the
  WorkerTick `finally` remains the abort-cleanup path** for
  image-step failures too (state same as click/type/wait failure).
  No new state introduced. `State.HeldMods` already covers
  modifier release; image steps don't change it.
- **D-26: No live config reload during a sequence** (Phase 4 D-18
  invariant preserved). Image step `path` is resolved at load
  time (D-07); changing the on-disk PNG mid-sequence has
  undefined behavior — the operator-protocol convention is
  "don't modify config or template PNGs while bindings are
  armed; restart WinMouse.exe to pick up edits".

### Capture-Key Conflict Avoidance
- **D-27: Capture-key (D-13) and panic-key (`Pause`/`CtrlBreak`)
  are DIFFERENT keys** — no risk of swallowing each other.
  Capture-key ALSO swallows the underlying key from focus
  (per Phase-2 swallow-matched discipline) so the focused app
  never sees the capture-key combo.
- **D-28: Capture-key disabled while a sequence is running**
  (single-flight gate, Phase 2). Pressing capture mid-sequence
  is a no-op; operator must wait for the sequence to finish
  (or panic-abort it) before capturing.

</decisions>

<canonical_refs>
## Canonical References

**Downstream agents MUST read these before planning or implementing.**

### Project-level
- `CLAUDE.md` — Stack mandate. **Phase 5 reads the
  "Image-Matching Approach" section verbatim** (FindText
  mandate, OpenCV prohibition, tight tolerance rationale,
  ambiguity guard). Read top-to-bottom.
- `.planning/PROJECT.md` — "Reliable is a hard expectation for
  image-click" + "wrong click is worse than no click" lock D-02
  near-exact tolerance + D-03 ambiguity-abort path.
- `.planning/REQUIREMENTS.md` — ACT-02, IMG-01..05, STEP-04 verbatim
  (single source of requirement-ID truth for the planner's
  `requirements_addressed` field).

### Phase 5 immediate inputs
- `.planning/ROADMAP.md` §Phase 5 — phase goal + SC-1..SC-6 exact text.
- `.planning/REQUIREMENTS.md` — IMG-05 in particular (wait_ms timeout +
  zero/unset preserves single-shot + panic stays responsive).

### Prior-phase contracts Phase 5 inherits (locked, do NOT re-decide)
- `.planning/phases/01-foundation/01-CONTEXT.md` — `A_ScriptDir`-anchored
  config + lazy-write + corrupt-preserve. Phase 5 inherits: `path`
  resolution (D-07) anchors to `A_ScriptDir`; capture does not write
  the config (D-14 lazy-write preservation).
- `.planning/phases/02-hook-engine/02-CONTEXT.md` — hook handler
  discipline (sub-ms `Critical -1`, no Sleep/Send/IO inside),
  single-flight gate (D-28 inheritance), `State.Abort`
  synchronous-in-hook semantics, worker `try/finally` contract.
- `.planning/phases/02.1-general-key-triggers-inserted/02.1-CONTEXT.md`
  — `RegisterTriggers` per-binding catch → `bad .=` → aggregated
  MsgBox rejection pattern (Phase 5 D-12 ValidateStep extension
  extends this).
- `.planning/phases/03-input-injection/03-CONTEXT.md` — `Inject*`
  chokepoint contract (RESEARCH NOTE C stable API surface);
  CoordMode "Mouse", "Screen" discipline (D-14 MouseGetPos
  inherits same CoordMode); `"I1"` InputLevel sentinel
  (D-13 capture-key registration); virtual-desktop coord
  space for `InjectMouseMove` (D-10 search region + D-09
  click anchor inherits).
- `.planning/phases/04-sequence-engine/04-CONTEXT.md` — D-01
  discriminated-union step schema (D-06 image step extends);
  D-12 pre-step abort gate (Phase 5's `case "image":` inherits
  unchanged); D-13 WorkerTick envelope byte-stable (D-24
  preservation); D-16 ValidateStep aggregation (D-12 extends);
  D-17 worker self-abort path (Phase 5 image-step failure
  reuses); D-19 static gate `p5_red` precedent; D-20
  PHASE2-TEST-PROTOCOL.md extend-in-place precedent.

### Source-of-truth files (read CURRENT state, never assume)
- `src/WinMouse.ahk:1-295` — Phase-1 byte-frozen region.
  Phase 5 MUST NOT touch this range. New `#Include` (D-23)
  lands BELOW line 295.
- `src/WinMouse.ahk:336-356` — `State` object + `TriggerIndex`.
  Phase 5 does NOT add new State fields in v1 (no global
  image cache); reads existing State.Abort / State.Running /
  State.Job / State.HeldMods only.
- `src/WinMouse.ahk:545-640` — `RegisterTriggers` per-binding
  `try`/`catch`/`bad .=` aggregation. Phase 5 D-12 extends
  the per-step probes inside the existing `try` block.
- `src/WinMouse.ahk` Phase-4 dispatcher cluster (between
  SetTimer Watchdog and Phase-3 banner per Plan 04-02; verify
  current line range) — Phase 5 INSERTS `DispatchImage`
  alongside `DispatchClick`/`DispatchType`/`DispatchWait`/
  `MouseBtnName`. Phase-4 helpers byte-stable through Phase 5.
- `src/WinMouse.ahk` `DispatchStep` (Phase-4) — Phase 5 adds
  `case "image":` to the existing switch; does NOT modify
  the existing `click`/`type`/`wait` cases.
- `src/WinMouse.ahk` `WorkerTick` body (Phase-4 Plan 04-02
  for-loop with D-12 abort gate) — Phase 5 DOES NOT TOUCH;
  D-24 invariant.
- `src/WinMouse.ahk` Phase-3 region (Inject* chokepoints) —
  BYTE-STABLE; Phase 5 calls `InjectMouseMove` +
  `InjectMouseButton` from `DispatchImage`, never modifies.
- `lib/cJson.ahk` — UNCHANGED. Phase 5 adds a SECOND vendored
  library `lib/FindText.ahk` alongside.
- `lib/FindText.ahk` — NEW in Phase 5 (vendored, NEVER edited
  locally). v9.7+ v2 branch.
- `build.bat` — UNCHANGED. Ahk2Exe bundles new `#Include`
  automatically.

### Build & static-gate substrate (Phase 5 extends, doesn't redesign)
- `scripts/check-foundation.sh` — extend with Phase-5 checks
  ≥ 38 (D-21). Substrate plan adds via `p5_red`; finalize
  plan flips to `fail()` + REMOVES `p5_red` mechanism.
- `docs/PHASE2-TEST-PROTOCOL.md` — extend in place with SC-9 a-f
  (D-22); NO new `PHASE5-TEST-PROTOCOL.md`.
- `scripts/check-spike.sh` — UNCHANGED (Phase 0 contract;
  Phase 5 doesn't touch the Phase 0 spike layer).

</canonical_refs>

<code_context>
## Existing Code Insights

### Reusable Assets
- **Phase-4 `DispatchStep` switch + dispatcher cluster** (Phase 4
  Plan 04-02; verify exact lines from current src/WinMouse.ahk).
  Phase 5 inserts ONE new helper (`DispatchImage`) and ONE new
  case-statement entry — minimum-additive extension.
- **Phase-4 `ValidateStep` + `ValidateClickFields`** — Phase 5
  adds a parallel `ValidateImageFields` helper (or inline checks
  in `ValidateStep` per Claude's discretion; both honor the
  same `throw ValueError("binding '" nm "': step " idx " " reason)`
  surface).
- **Phase-3 `InjectMouseMove` + `InjectMouseButton`** — `DispatchImage`
  calls these verbatim. No new injection primitive needed.
- **Phase-1 `A_ScriptDir`-anchored config path discipline** —
  Phase 5 reuses for PNG `path` resolution (D-07).
- **Phase-3 "I1" InputLevel sentinel + CoordMode "Mouse","Screen"** —
  Phase 5 reuses for `Ctrl+Shift+NumpadDot` capture-key (D-13)
  + `MouseGetPos` (D-14).
- **Phase-2 single-flight gate (`State.Running`)** — Phase 5
  inherits for capture-key (D-28: capture is no-op while a
  sequence is running).
- **Phase-2 `RegisterTriggers` per-binding `bad .=` aggregation** —
  Phase 5 D-12 image-shape probes fold into the same surface.
- **Phase-2 hook handler discipline** — Phase 5 does NOT add new
  hook handlers; the capture-key handler runs OFF-hook via the
  AHK `Hotkey()` callback mechanism (same as binding triggers).

### Established Patterns
- AHK v2 native primitives + the two vendored libs (cJson +
  FindText post-Phase-5); no raw Win32 glue beyond what
  Phase 3 already commented as fallbacks.
- Off-hook worker uses `Sleep` freely; ON-hook handlers
  FORBIDDEN to `Sleep/Send/IO/MsgBox/JSON` (gate check 17/25
  enforces). Phase-5 `DispatchImage` runs in the worker, so
  it can call FindText (which is IO-heavy via screen capture)
  freely.
- "Wrong click is worse than no click" — tight tolerances +
  ambiguity-abort + load-time file-existence + load-time
  field-shape rejection.
- Single-file `src/WinMouse.ahk` (Ahk2Exe bundles to a single
  .exe) — DO NOT split into modules; the Phase-5 dispatcher
  helper lands INSIDE the existing dispatcher cluster region.
- Linux dev box: NO AHK, NO Wine — source + static gate +
  operator protocol; behavioral SC-9 a-f truth is
  `human_needed` (Phase 0/1/2/2.1/3/4 precedent — static green
  is NOT the phase gate).
- Untrusted-input philosophy: `binding.steps[]` AND PNG file
  paths AND PNG file CONTENTS are operator-authored;
  `ValidateStep` rejects malformed shapes at load time;
  FindText parsing failure on a bad PNG also surfaces via
  the same failure-report path (D-19/D-20 reason:
  `not_a_valid_image`).

### Integration Points
- **`DispatchStep` switch ↔ `DispatchImage`** — one new case;
  call signature matches existing helpers (`DispatchClick(step)`).
- **`ValidateStep` ↔ `ValidateImageFields`** — extends per-type
  probe table; failure folds into existing `bad .=` aggregation.
- **`Ctrl+Shift+NumpadDot` ↔ `CaptureCoord` handler** — new
  Hotkey() registration at the same scope as binding triggers
  (called from inside / alongside `RegisterTriggers`).
- **`ReportStepFailure` helper ↔ tray tooltip + queued MsgBox** —
  new helper invoked from `DispatchImage` on failure; uses
  AHK `TraySetTip` (or equivalent) + `SetTimer(..., -1)` MsgBox.
- **`FindText` library ↔ `DispatchImage`** — one new `#Include
  lib/FindText.ahk`; `DispatchImage` calls `FindText(...)` with
  the per-step `tolerance` + `region` configuration.
- **Phase 6 forward compatibility** — Phase 6 step builder UI
  reads/writes the `image` step shape (D-06) unchanged;
  capture-key (D-13) will be re-wired in Phase 6 to write
  captured X,Y directly into the step being edited (replacing
  D-14's MsgBox + hand-copy).

</code_context>

<specifics>
## Specific Ideas

- `DispatchImage(step)` shape (lands in Phase-4 dispatcher region):
  ```
  DispatchImage(step) {
      global State
      path := step.Has("path") ? step["path"] : ""
      resolved := SubStr(path, 2, 1) == ":" || SubStr(path, 1, 2) == "\\"
                ? path
                : A_ScriptDir "\" path
      tol := step.Has("tolerance") ? step["tolerance"] : 0.00001
      region := step.Has("region") && step["region"] is Map
              ? step["region"]
              : ""
      wait_ms := step.Has("wait_ms") ? step["wait_ms"] : 0
      anchor := step.Has("anchor") ? step["anchor"] : "center"

      ; Region setup
      if (region is Map) {
          rx := region["x"], ry := region["y"]
          rw := region["w"], rh := region["h"]
          x1 := rx, y1 := ry, x2 := rx + rw, y2 := ry + rh
      } else {
          x1 := -A_ScreenWidth, y1 := -A_ScreenHeight
          x2 := 2 * A_ScreenWidth, y2 := 2 * A_ScreenHeight
      }

      ; Wait-for-appearance loop (D-16)
      target := A_TickCount + wait_ms
      hit := 0
      loop {
          if (State.Abort)
              break
          ; FindText call with tol on both err0 and err1
          if (ok := FindText(&fx, &fy, x1, y1, x2, y2, tol, tol, MakeText(resolved))) {
              ; Check ambiguity (D-03)
              ; (FindText.ok semantics — refer to v9.7+ docs;
              ; if multiple hits with scores within 0.05, treat as ambiguous)
              if (IsAmbiguous(ok))
                  break  ; falls through to failure path below
              hit := ok
              break
          }
          remaining := target - A_TickCount
          if (remaining <= 0)
              break
          ; chunked panic-poll inside the 250 ms poll-cadence
          poll_target := A_TickCount + Min(250, remaining)
          loop {
              if (State.Abort)
                  break 2
              chunk := poll_target - A_TickCount
              if (chunk <= 0)
                  break
              Sleep(chunk < 10 ? chunk : 10)
          }
      }

      if (!hit) {
          ReportStepFailure(...)
          State.Abort := true   ; worker self-abort (D-19 + Phase 4 D-17)
          return
      }

      ; Compute anchor click coord
      if (anchor == "center")
          { cx := hit.x + hit.w // 2, cy := hit.y + hit.h // 2 }
      else  ; "topleft"
          { cx := hit.x, cy := hit.y }

      InjectMouseMove(cx, cy)
      InjectMouseButton("Left", "Click")
  }
  ```
  (Pseudo-code; the planner / executor will lock the exact FindText
  v9.7 API surface — ambiguity check shape may differ.)

- `ValidateImageFields(step, bindingName, idx)` shape:
  ```
  ValidateImageFields(step, bindingName, idx) {
      if !step.Has("path") || !(step["path"] is String) || step["path"] == ""
          throw ValueError("binding '" bindingName "': step " idx ": image step missing 'path'")
      resolved := ResolveTemplatePath(step["path"])
      if !FileExist(resolved)
          throw ValueError("binding '" bindingName "': step " idx ": template not found: " resolved)
      if step.Has("tolerance") {
          t := step["tolerance"]
          if !(t is Float || t is Integer) || t < 0 || t > 1
              throw ValueError("binding '" bindingName "': step " idx ": 'tolerance' must be 0.0..1.0")
      }
      if step.Has("region") && step["region"] is Map {
          r := step["region"]
          for k in ["x","y","w","h"]
              if !r.Has(k) || !(r[k] is Integer)
                  throw ValueError("binding '" bindingName "': step " idx ": 'region." k "' must be integer")
          if r["w"] <= 0 || r["h"] <= 0
              throw ValueError("binding '" bindingName "': step " idx ": 'region.w' and 'region.h' must be > 0")
      }
      if step.Has("wait_ms") {
          w := step["wait_ms"]
          if !(w is Integer) || w < 0
              throw ValueError("binding '" bindingName "': step " idx ": 'wait_ms' must be Integer ≥ 0")
      }
      if step.Has("anchor") {
          a := step["anchor"]
          if !(a == "center" || a == "topleft")
              throw ValueError("binding '" bindingName "': step " idx ": 'anchor' must be 'center' or 'topleft'")
      }
  }
  ```

- `CaptureCoord()` handler (D-13/D-14):
  ```
  CaptureCoord(*) {
      global State
      if (State.Running)
          return   ; D-28: no-op while sequence is running
      CoordMode "Mouse", "Screen"
      MouseGetPos &x, &y
      MsgBox Format("Captured: X={1} Y={2}`n`nCopy into 'x'/'y' fields of your click step or 'region.x'/'region.y' of your image step.", x, y), "WinMouse — Capture", "OK"
  }
  ```
  Registered at the bottom of `RegisterTriggers` (or in a new
  `RegisterCaptureKey` helper called from main startup):
  ```
  Hotkey "$^+NumpadDot", CaptureCoord, "I1"
  Hotkey "$^+NumpadDel",  CaptureCoord, "I1"  ; NumLock-off alias (Phase 2 dual-family)
  ```

- `ReportStepFailure(stepIndex, stepType, reason, payload)` shape:
  ```
  ReportStepFailure(stepIndex, stepType, reason, payload := "") {
      ; Tier 1 (tray tooltip, always)
      TraySetTip "WinMouse — step " stepIndex " failed (" reason ")"
      ; Tier 2 (queued MsgBox; suppressed if State.Abort was panic-set)
      if (State.AbortByPanic)   ; new State.AbortByPanic discriminator?
                                ; OR: check elapsed since panic press
          return
      SetTimer () => MsgBox(FormatPayload(stepIndex, stepType, reason, payload), "WinMouse — Step Failed", "OK"), -1
  }
  ```
  (Discretion: whether `State.AbortByPanic` is a new field or
  the panic handler is queried differently; the goal is "no
  MsgBox during operator-intentional panic disarm".)

- Static check 39 md5 capture (D-21 / D-23):
  ```
  FINDTEXT_MD5_EXPECTED='<computed-once-at-vendor>'
  if [ "$(md5sum lib/FindText.ahk | awk '{print $1}')" != "$FINDTEXT_MD5_EXPECTED" ]; then
      fail "lib/FindText.ahk md5 drift — expected $FINDTEXT_MD5_EXPECTED"
  else
      pass "lib/FindText.ahk md5 = $FINDTEXT_MD5_EXPECTED (vendored v9.7+)"
  fi
  ```
  (Mirrors Phase-1 md5 freeze pattern; locks the vendored file
  byte-stable through downstream phases.)

</specifics>

<deferred>
## Deferred Ideas

- **Per-direction `err0` / `err1` exposure per step** — v2; the v1
  `tolerance` field applies symmetrically to both directions.
- **Per-step ambiguity margin override** — v2; v1 locks margin at
  `0.05` for the "wrong click" failure-mode guard.
- **Precompiled FindText template cache** — v2 perf; v1 trusts
  the per-trigger 100-300 ms FindText preprocess (CLAUDE.md
  "latency does not matter" — correctness matters).
- **Triple-click / right-click / middle-click image-step variants** —
  v2; v1 always emits left-click at the anchor (the prevailing
  QA macro pattern). v2 may extend with a `button` field on
  `image` steps.
- **Image-search step type that ONLY locates and stores X,Y
  (no click)** — v2; v1 always clicks on success. Searches are
  intent-coupled to clicks in the v1 model.
- **In-app screen-region snipping tool** (capture template by
  drawing a rectangle on screen) — explicitly out of scope per
  PROJECT.md "v1 uses user-supplied PNG files; in-app capture
  deferred".
- **Per-monitor DPI awareness** — out of v1 scope (D-05);
  process-wide `SetProcessDPIAware` is the documented constraint.
- **Auto-rescale template by detected DPI factor** — out of v1
  scope; D-05 documents the same-DPI-context constraint.
- **Recording live mouse/keyboard actions** — out of scope per
  PROJECT.md.
- **Arm/disarm master toggle** — out of scope per PROJECT.md;
  v1 relies on the panic key only.
- **Tray-icon shape/color change on running/aborted state**
  beyond the tooltip text — Phase 6 (UI-01).
- **Step-builder UI (visual editor for image step configuration)** —
  Phase 6 (STEP-01).
- **Auto-write captured X,Y into the step being edited** —
  Phase 6 (replaces D-14's MsgBox + hand-copy with the editor
  workflow).
- **Image-step retry-count semantics beyond `wait_ms`** —
  out of v1 scope; the single `wait_ms` poll-until-appears
  is the only retry model.

</deferred>

---

*Phase: 05-image-click-capture*
*Context gathered: 2026-05-21 via smart discuss*
