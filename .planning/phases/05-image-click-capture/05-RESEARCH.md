# Phase 5: Image-Click & Capture - Research

**Researched:** 2026-05-21
**Domain:** AHK v2 FindText-based template matching, coordinate capture, two-tier failure surfacing, off-hook worker integration
**Confidence:** HIGH for everything that lives inside the locked phase boundary (the schema, the worker-loop shape, the failure surface, the static-gate substrate); MEDIUM for the FindText v9.7+ API surface itself (community library, signature varies across forks — verified against multiple repository sources, lockable at vendor time); HIGH for every Phase 1/2/2.1/3/4 contract this phase inherits (every line cited has been read from the current source-of-truth files this session).

## Summary

Phase 5 plugs **two** new helpers into the **Phase-4 dispatcher cluster** (which itself
sits between the Phase-2 `WorkerTick` envelope and the Phase-3 `Inject*` chokepoints —
already byte-stable and gate-anchored): a `DispatchImage(step)` that calls FindText
inside an `A_TickCount`-deadline + chunked `Sleep` polling loop and falls through to
`InjectMouseMove` + `InjectMouseButton`, and a `case "image":` arm on the existing
`DispatchStep` switch. Three further surfaces extend in place: `ValidateStep` gains a
`case "image":` per-field probe set folded into the Phase-2.1 `bad .=` aggregation; a
new `CaptureCoord` handler is registered at startup with the same `"I1"` InputLevel
discipline as the binding triggers; a two-tier failure surface (`A_IconTip := ...`
tooltip + `SetTimer(..., -1)` queued MsgBox) is invoked from `DispatchImage` and
optionally from `WorkerTick`'s defensive `D-17` branch.

The library decision is **locked**: vendor `lib/FindText.ahk` (v2 branch, latest
release ≥ v9.7) verbatim alongside the existing `lib/cJson.ahk` — mirroring the
Phase-1 cJson vendoring discipline (provenance header, md5 freeze, never edited
locally). One new `#Include` brings the include count to 2; `build.bat` is
unchanged. FindText's public `FindText(&OutputX, &OutputY, x1, y1, x2, y2, err1,
err0, text, ScreenShot, FindAll, JoinText, ...)` returns either `0` (no match), a
single hit object, or an Array of hit objects with shape
`{1:X, 2:Y, 3:W, 4:H, x:CenterX, y:CenterY, id:CommentText}`; **no per-hit score
field exists in the library** — so the D-03 ambiguity-margin guard is implemented
as a **runner-up-distance check on the match `id` / count**, NOT a score
comparison, with the planner-locked semantics described in §Architecture
Patterns.

Behavioral truth stays `human_needed` on the LTSB target — the Linux dev box has
no AHK and no Wine, so Phase 5 ships as source + static-gate substrate +
operator protocol (SC-9 a-f extending `docs/PHASE2-TEST-PROTOCOL.md` in place).
Static checks 38–46 follow the locked Plan-02-01/02.1-01/03-01/04-01 wave-0
substrate → Plan-02-03/02.1-03/03-03/04-03 finalize lifecycle (`p5_red`
counter, anchor every assertion to executable AHK lines, never prose).

**Primary recommendation:** Three plans mirroring Phase 4. Plan 05-01: substrate
— `p5_red` static checks 38–46 EXPECTED-RED, vendor `lib/FindText.ahk` with a
provenance header + md5 freeze, extend `PHASE2-TEST-PROTOCOL.md` with SC-9 a-f
in place. Plan 05-02: source — add `#Include` for FindText below the Phase-1
byte-frozen region; insert `DispatchImage` + `ReportStepFailure` + `CaptureCoord`
into the Phase-4 dispatcher cluster and the Phase-2 startup; extend
`ValidateStep` with the `case "image":` arm; register the capture hotkey via the
same `"I1"` discipline. Plan 05-03: finalize — flip `p5red()` → `fail()`, remove
the `p5_red` mechanism, prove load-bearing via 5 off-tree negative fixtures.
**Phase-1 region (lines 1–295) md5 `9268f2bf...`, Phase-2 hook handler bodies,
Phase-3 region, Phase-4 dispatcher helpers `DispatchClick`/`DispatchType`/
`DispatchWait`/`MouseBtnName`, and the `WorkerTick` envelope all stay
byte-stable through Phase 5.**

<user_constraints>
## User Constraints (from CONTEXT.md)

### Locked Decisions

**Template Matching Configuration (GA-1):**
- **D-01:** Library — `FindText.ahk` v2 branch, ≥ v9.7, vendored as single
  file at `lib/FindText.ahk`. CLAUDE.md mandate. OpenCV / opencv-ahk / GoCV /
  EmguCV explicitly prohibited (breaks single-exe / no-preinstalled-runtime
  constraints). Pure-AHK template matching is the only path satisfying
  PROJECT.md "portable .exe" + "no installer" + "no admin".
- **D-02:** Default tolerance — `err0 = 0.00001` (background), `err1 = 0.00001`
  (text). Near-exact match honoring CLAUDE.md "a wrong click is worse than no
  click". User-overridable per step via the `tolerance` field (float 0.0..1.0;
  applies to BOTH `err0` and `err1` symmetrically in v1 — per-direction
  exposure deferred to v2).
- **D-03:** Ambiguity margin — FIXED `0.05`. If FindText returns ≥2 candidate
  regions whose runner-up score is within `0.05` of the best, the step is
  treated as `not-confidently-found` and aborts (never best-guess clicks).
  Margin is NOT user-tunable in v1; per-step override deferred to v2 alongside
  per-direction tolerance.
- **D-04:** Dilation algorithm — ENABLED. Per FindText v9.7+: enabled by
  passing a negative tolerance value to `err0` or `err1` (see §Architecture
  Patterns for the call shape Phase 5 commits to). Improves matching on
  anti-aliased / sub-pixel UI without loosening tolerances. Not user-tunable
  per step in v1.
- **D-05:** DPI / scaling — process-wide `SetProcessDPIAware` set at startup
  (inherited from Phase 0 / Phase 1 — lines 1-295 Phase-1 region byte-frozen);
  template captured + searched under the SAME DPI context. Per-monitor DPI
  awareness OUT of v1 scope; documented in SC-9 operator protocol as a
  constraint, not a code path.

**Image-Click Step Schema & Worker Integration (GA-2):**
- **D-06:** Step JSON shape (extends Phase 4 D-01 discriminated union with
  `"image"`): `{"type":"image","path":"<rel-or-abs-PNG-path>","tolerance":0.00001,
  "region":null,"wait_ms":0,"anchor":"center"}`. `region` when set:
  `{"x":INT,"y":INT,"w":INT,"h":INT}` in virtual-desktop coordinates (D-10).
  `wait_ms` ≥ 0; `anchor` ∈ `{"center","topleft"}` (D-09). All other shapes
  rejected at load time via D-12 (extends Phase 4 D-16).
- **D-07:** PNG path resolution — relative paths resolve to `A_ScriptDir`
  (where `WinMouse.exe` lives); absolute paths used as-is. Missing template
  file → load-time step-shape rejection at registration (extends Phase 4 D-16
  `ValidateStep` aggregation). Atomic file-existence probe via `FileExist(path)`
  at load time. NO runtime file probe (kept off the worker hot path).
- **D-08:** Worker integration — `case "image":` added to `DispatchStep`
  switch. New `DispatchImage(step)` helper alongside `DispatchClick` /
  `DispatchType` / `DispatchWait` / `MouseBtnName`. Phase-4 dispatcher cluster
  is the locked extension point — Phase 5 INSERTS into that cluster in the
  same idiomatic style; does NOT modify the existing helpers.
- **D-09:** Click anchor — `anchor` field ∈ `{"center","topleft"}`, default
  `"center"`. After computing anchor X,Y in virtual-desktop coords,
  `DispatchImage` calls `InjectMouseMove(x,y)` then `InjectMouseButton("Left","Click")` —
  the Phase-3 chokepoint contract is honored verbatim (D-08 Phase-4 two-call
  discipline extended to image clicks).
- **D-10:** Search region coord space — virtual-desktop X/Y/W/H (same coord
  space as `InjectMouseMove`). Captured by ACT-02 capture hotkey in the same
  space (D-13). When `region == null`, search the full virtual desktop.
- **D-11:** `DispatchImage` performance budget — < 300 ms per step on the
  LTSB target. NO precompiled FindText cache in v1.
- **D-12:** `ValidateStep` extension — `image` discriminator added to the
  per-type field probe table:
  - `path` ∈ String non-empty, `FileExist(resolved_path)` truthy.
  - `tolerance` ∈ Float OR Integer, optional; ≥ 0.0 and ≤ 1.0.
  - `region` ∈ Map OR `""` (absent) OR null sentinel; if Map, integer keys
    `x`/`y`/`w`/`h` with `w > 0` and `h > 0`.
  - `wait_ms` ∈ Integer ≥ 0.
  - `anchor` ∈ String ∈ {"center","topleft"}.
  All checks throw `ValueError("binding '" nm "': step " idx " " reason)`
  folded into Phase-2.1 `bad .=` aggregation — same surface, never parallel.

**Coordinate Capture (ACT-02) — GA-3:**
- **D-13:** Capture-key default binding — `Ctrl+Shift+NumpadDot`. Registered
  via the SAME Phase-2 `Hotkey()` discipline (`$`-forced + InputLevel `"I1"`
  per Phase-3 sentinel) at startup; co-existent with binding-trigger
  registrations.
- **D-14:** Capture interaction model — MsgBox shows captured virtual-desktop
  X,Y; operator hand-copies values into `winmouse.config.json` (no step-builder
  UI in v1 — Phase 6 / STEP-01). Capture handler: `CoordMode "Mouse","Screen"`
  → `MouseGetPos &x, &y` → MsgBox. NO write to config (lazy-write discipline
  from Phase 1 preserved).
- **D-15:** SC-5 round-trip gate — operator captures X,Y; pastes into a
  `click` step; triggers the binding; verifies the cursor lands at the
  captured X,Y on the same display at the target DPI. SC-9f operator UAT
  scenario (`human_needed`).

**Wait-for-Appearance Polling (IMG-05) — GA-3 cont.:**
- **D-16:** Outer poll cadence — 250 ms per FindText search; inner abort-poll
  uses the Phase-4 D-05/D-06 chunked `Sleep(10 ms)` loop. (See §Architecture
  Patterns for the exact nested-loop shape with `break 2`.)
- **D-17:** `wait_ms = 0` (or unset/missing) — single-shot search semantics.
  `target = A_TickCount + 0`; outer loop runs at most once; preserves IMG-05
  backward compatibility.
- **D-18:** Panic responsiveness during wait — guaranteed ≤ 50 ms (SAFE-01 +
  Phase 4 D-07 SC-3 inheritance). Inner `Sleep(10 ms)` chunk polls
  `State.Abort` at 100 Hz; on panic, breaks out of BOTH loops via `break 2`.

**Failure Reporting (STEP-04) — GA-4:**
- **D-19:** Two-tier failure surface — Tier 1 (tray tooltip, immediate,
  non-blocking) sets `A_IconTip := "WinMouse — step <N> failed (<reason>)"`.
  Tier 2 (MsgBox, off-hook, optional dismiss) via `SetTimer(..., -1)` shows
  the full payload off the worker fast path. Tier 2 is DEFERRED if
  `State.Abort` was set by panic.
- **D-20:** Failure payload includes path, reason, tolerance, region, best
  score (only when ≥1 hit), runner-up (only when ≥2 hits), match count,
  wait_ms. (Score field shape pending FindText API §Code Examples — v9.7+
  does NOT expose a numeric score on hits; payload reports the FindText-
  reported X/Y/W/H + the runner-up distance proxy instead.)

**Static Gate & Operator Protocol — GA-4 cont.:**
- **D-21:** Static gate extends with Phase-5 checks numbered ≥ 38. `p5_red`
  substrate → finalize lifecycle. Phase-1 md5 / Phase-2 handler bodies /
  Phase-3 region / Phase-4 dispatcher cluster envelope all byte-stable.
  Suggested coverage: checks 38 (`#Include` count = 2 + paths), 39
  (`lib/FindText.ahk` exists + md5 freeze), 40 (`DispatchImage` + `case
  "image":`), 41 (`ValidateStep` image-type probes), 42 (capture-key handler
  + `Hotkey()` + `"I1"`), 43 (tray tooltip change site), 44 (`DispatchImage`
  chunked-poll signature), 45 (ambiguity margin `0.05` + runner-up check),
  46 (byte-stable Phase-4 dispatcher cluster envelope).
- **D-22:** Operator protocol extends `docs/PHASE2-TEST-PROTOCOL.md` IN PLACE
  with SC-9 a-f. NO `PHASE5-TEST-PROTOCOL.md` file. SC-1..SC-8 stay
  byte-prose-stable.

**FindText Vendoring (GA-4 cont.):**
- **D-23:** `lib/FindText.ahk` vendored verbatim from v2 branch single file.
  Provenance header `# Vendored from: <url> (v9.7+, MD5: <hash>)` (mirror
  Phase-1 cJson vendoring header). NEVER edited locally. `build.bat`
  UNCHANGED. One new `#Include` (the ONLY new include in Phase 5; lands
  BELOW line 295 to preserve the Phase-1 md5 freeze).

**Worker Loop & Cross-Cutting Discipline:**
- **D-24:** WorkerTick body byte-stable from Plan 04-02. Phase 5 ONLY adds
  a `case "image":` branch INSIDE `DispatchStep`; the for-loop and switch
  scaffold stay byte-stable.
- **D-25:** `ReleaseHeldModifiers` call site at the END of the WorkerTick
  `finally` remains the abort-cleanup path for image-step failures too. No
  new State fields. `State.HeldMods` already covers modifier release.
- **D-26:** No live config reload during a sequence (Phase 4 D-18 invariant
  preserved).

**Capture-Key Conflict Avoidance:**
- **D-27:** Capture-key (`Ctrl+Shift+NumpadDot`) and panic-key (Pause /
  CtrlBreak) are different keys; no swallow conflict. Capture-key also
  swallows the underlying combo from focus per Phase-2 discipline.
- **D-28:** Capture-key disabled while a sequence is running (single-flight
  gate, Phase 2). Pressing capture mid-sequence is a no-op.

### Claude's Discretion

- Exact source layout of `DispatchImage` (single helper vs. split helpers for
  region setup / FindText invocation / ambiguity check / anchor compute);
  the exact name of the failure-report helper (`ReportStepFailure` /
  `ReportImageFailure`); whether to introduce a `State.AbortByPanic`
  discriminator field or query the panic key differently (per Specifics §);
  whether to split `ValidateImageFields` into its own helper or inline the
  arm into `ValidateStep`; exact wording of the capture-key MsgBox; exact
  wording of the tray tooltip + queued MsgBox; whether the `CaptureCoord`
  registration lives inside `RegisterTriggers` or in a new
  `RegisterCaptureKey()` helper called from main startup; the wave
  decomposition for Phase 5 plans (3 plans mirroring 02/02.1/03/04 is the
  precedent); static-gate check numbering continuing from 37; the exact
  prose of SC-9 a-f operator scenarios. All Claude's discretion within the
  locked decisions above, subject to:
  - one new `#Include` (FindText), no others;
  - `build.bat` UNCHANGED;
  - Phase-1 region (lines 1–295) byte-frozen md5 anchor preserved;
  - Phase-2 hook handler bodies token-clean and unchanged (check 17/25);
  - Phase-3 region byte-stable (Inject* primitives + `ReleaseHeldModifiers`);
  - Phase-4 dispatcher cluster helpers (`DispatchClick` / `DispatchType` /
    `DispatchWait` / `MouseBtnName`) byte-stable — only ADD `DispatchImage`
    alongside;
  - Phase-4 `WorkerTick` for-loop + try/finally envelope byte-stable —
    only add `case "image":` inside the existing `DispatchStep` switch;
  - both static gates exit 0; check counts only grow.

### Deferred Ideas (OUT OF SCOPE)

- Per-direction `err0` / `err1` exposure per step — v2.
- Per-step ambiguity margin override — v2.
- Precompiled FindText template cache — v2 perf.
- Triple-click / right-click / middle-click image-step variants — v2.
- Image-search step type that ONLY locates and stores X,Y (no click) — v2.
- In-app screen-region snipping tool — explicitly out of scope per PROJECT.md.
- Per-monitor DPI awareness — out of v1 scope.
- Auto-rescale template by detected DPI factor — out of v1 scope.
- Recording live mouse/keyboard actions — out of scope per PROJECT.md.
- Arm/disarm master toggle — out of scope per PROJECT.md.
- Tray-icon shape/color change on running/aborted state beyond the tooltip — Phase 6 (UI-01).
- Step-builder UI (visual editor for image step configuration) — Phase 6 (STEP-01).
- Auto-write captured X,Y into the step being edited — Phase 6 (replaces D-14 MsgBox + hand-copy).
- Image-step retry-count semantics beyond `wait_ms` — out of v1 scope.
</user_constraints>

<phase_requirements>
## Phase Requirements

| ID | Description | Research Support |
|----|-------------|------------------|
| ACT-02 | User can capture a click coordinate via on-screen hotkey (point at target, press capture key → records X,Y), see the captured value, and re-capture it in place | `CaptureCoord` handler registered via `Hotkey "$^+NumpadDot", CaptureCoord, "I1"` (+ `$^+NumpadDel` NumLock-off alias). Uses `MouseGetPos &x, &y` under existing Phase-3 `CoordMode "Mouse","Screen"` (line 1055 of `src/WinMouse.ahk`). MsgBox surfaces X,Y; operator pastes into config. `State.Running` gate makes capture a no-op while a sequence is running (D-28). |
| IMG-01 | Step type — locate a user-supplied PNG template on screen and click it | `DispatchImage` inside Phase-4 dispatcher cluster. Locates via FindText then `InjectMouseMove(x,y)` + `InjectMouseButton("Left","Click")` (Phase-3 chokepoint contract). Anchor field defaults to "center". |
| IMG-02 | If the target image is not found, the step fails immediately and aborts the sequence (never clicks a best-guess location) | FindText returns 0 hits → `ReportStepFailure(...)` (tooltip + queued MsgBox) → `State.Abort := true` → worker self-abort path (Phase 4 D-17 precedent); existing `finally` runs `ReleaseHeldModifiers` + clears `State.Running`. |
| IMG-03 | User can set a per-step image match tolerance / similarity threshold | `step["tolerance"]` field (Float OR Integer 0.0..1.0). Validator: `is Float \|\| is Integer` (D-12 / Pitfall: see §Common Pitfalls); applied symmetrically to err0/err1. Ambiguity (≥2 hits, runner-up distance < 0.05) treated as `not-confidently-found` and aborts. |
| IMG-04 | User can optionally restrict an image-click step's search to a region (X,Y,W,H) | `step["region"]` field (Map of Integers x/y/w/h in virtual-desktop coords). Validator probes each integer + w/h > 0. `null` (cJson decoded sentinel) or empty string treated as "full virtual desktop"; full-VD computed via `-A_ScreenWidth`/`-A_ScreenHeight` to `2*A_ScreenWidth`/`2*A_ScreenHeight` extents (D-10 + Specifics §). |
| IMG-05 | Optional per-step "wait for appearance" timeout; zero/unset preserves single-shot fail-fast; panic remains responsive during the wait | `A_TickCount + wait_ms` deadline. Nested loop: outer 250 ms FindText cadence; inner 10 ms `Sleep` chunks polling `State.Abort` at 100 Hz; on panic, `break 2` exits both loops (verified AHK v2 syntax — see §Sources). `wait_ms == 0` → first FindText call sets `remaining <= 0` → loop exits in one iteration (single-shot fail-fast preserved). |
| STEP-04 | When a step fails, the tool reports which step failed and why | Two-tier surface (D-19): Tier 1 `A_IconTip := ...` tray tooltip; Tier 2 `SetTimer(() => MsgBox(...), -1)` queued off-hook MsgBox with full payload (D-20). Worker fast-path returns immediately after setting `State.Abort := true`; `finally` cleans up. Tier 2 suppressed when `State.Abort` was set by panic (avoid racing operator-intentional disarm). |
</phase_requirements>

## Project Constraints (from CLAUDE.md)

**Stack mandate (CLAUDE.md "Recommended Stack" + "Image-Matching Approach"):**
- AutoHotkey v2.0.26 + Ahk2Exe; AutoHotkey64 base. No raw Win32 glue.
- **FindText.ahk v2 branch ≥ v9.7 is the mandated image-match library.**
  CLAUDE.md "Why NOT OpenCV / GoCV / opencv-ahk" rationale verbatim: shipping
  `opencv_world*.dll` (tens of MB) + VC++ runtime breaks single-self-contained-exe
  and no-preinstalled-runtime constraints; the perf gain (~30 ms vs ~300 ms) is
  irrelevant when correctness matters.
- **Tight tolerances + ambiguity-abort honor "wrong click is worse than no click."**
  CLAUDE.md: "set FindText tolerances *tight* (e.g. `err0`/`err1` very small, near
  `0.00001`) so it behaves close to exact-match and **returns not-found rather
  than a loose false positive**, then abort the sequence immediately on
  not-found." Phase 5 D-02/D-03 implement this verbatim.
- **DPI / anti-aliasing tolerance:** mitigated by pinning DPI awareness (Phase
  0/1 `SetProcessDPIAware`) and capturing templates on the target resolution;
  FindText's tolerance/dilation absorbs residual anti-aliasing.
- **`SendInput`** is the only injection path; Phase 5 calls Phase-3
  `InjectMouseMove` + `InjectMouseButton` for the click — never `SendInput`,
  `Send`, `Click`, or `MouseMove` directly.

**GSD Workflow Enforcement (CLAUDE.md):** Phase 5 reaches Edit/Write via
`/gsd-execute-phase` — never direct file edits outside the GSD workflow.

**Single-exe / no-installer / standard-user constraints:** ONE new `#Include`
(FindText) — check 38 enforces `inc_count == 2`. `build.bat` UNCHANGED. No DLL.
The 3 plans for Phase 5 add only AHK code inside the existing
`src/WinMouse.ahk` (one new `#Include` line below the Phase-1 region; the new
`DispatchImage` / `CaptureCoord` / `ReportStepFailure` helpers; the
`ValidateStep` image arm; the `case "image":` switch arm), Bash checks inside
`scripts/check-foundation.sh`, prose in `docs/PHASE2-TEST-PROTOCOL.md`, and
the one new vendored file `lib/FindText.ahk`.

**No project skills directory (`./CLAUDE.md` "Project Skills"):** no
`.claude/skills/` / `.agents/skills/` at the repo root. Phase 5 plans
receive no project-skill-specific patterns from CLAUDE.md beyond the
stack mandate.

## Standard Stack

### Core

| Library | Version | Purpose | Why Standard |
|---------|---------|---------|--------------|
| AutoHotkey v2 | 2.0.26 (in-tree per CLAUDE.md) | Language + runtime — `A_TickCount`, `Sleep`, `is Map` / `is Array` / `is Float` / `is Integer`, `Map.Has()`, `Critical -1`, `ValueError` throw + catch, `SetTimer` worker pseudo-thread, `A_IconTip`, `MouseGetPos`, `break N`, `Hotkey()` with `"I1"` InputLevel option | Locked by CLAUDE.md + every prior phase. Phase 5 adds nothing here. **[VERIFIED: src/WinMouse.ahk:1-1197 + CLAUDE.md]** |
| FindText.ahk | v2 branch latest ≥ v9.7 (community library, feiyue / forks) | Pure-AHK template matching with binarization + left/right dilation algorithm; tunable text/background fault tolerance | CLAUDE.md mandate. Pure-AHK, no native deps. Single `#Include`d file. v9.7+ adds the dilation algorithm (improves slightly-deformed / anti-aliased match success). v2 branch (NOT v1) required for AHK v2 compatibility. **[CITED: CLAUDE.md; community discussion at autohotkey.com/boards/viewtopic.php?t=116471 — v9.7 release 2024-06-18; v10.2 latest 2026-02-22 also acceptable per D-01 "≥ v9.7"]** |
| cJson 2.1.0 Dist (vendored `lib/cJson.ahk`) | 2.1.0-git-built | JSON parse — decodes objects → `Map`, arrays → `Array`, integers → `Integer`, floats → `Float`, strings → `String`. Worker uses `step["path"]` / `step["region"]["x"]` / `step["tolerance"]` Map indexing | Already vendored Phase 1; check 1 enforces 2.1.0 version pin. Phase 5 adds NO new functionality to cJson. **[VERIFIED: lib/cJson.ahk:42 + check-foundation.sh check 1]** |
| Phase-3 `Inject*` chokepoint primitives | In-tree (`src/WinMouse.ahk:1051-1197`) | `InjectMouseMove` (line 1129), `InjectMouseButton` (line 1170) — the two Phase-3 primitives `DispatchImage` calls for the click anchor | RESEARCH NOTE C stable API surface (Phase 3 STATE.md decision). Phase 5 calls but does not modify. **[VERIFIED: file read this session]** |
| Phase-4 dispatcher cluster | In-tree (`src/WinMouse.ahk:965-1016`) | `DispatchStep` (line 965), `DispatchClick` (line 973), `DispatchWait` (line 986), `MouseBtnName` (line 1013). Phase 5 inserts `DispatchImage` INTO this cluster, adds `case "image":` to `DispatchStep`. The existing helpers stay byte-stable | Phase-4 D-08 locked discipline. **[VERIFIED: file read this session]** |
| Phase-2.1 `RegisterTriggers` aggregation | In-tree (`src/WinMouse.ahk:616-726`) | Per-binding `try / catch / bad .=` pattern (line 718-720). Phase 5's `ValidateImageFields` throws `ValueError` into this existing surface — no new error path | Phase-2.1 D-16 locked discipline; Phase-4 already extended via `ValidateStep` (line 565). **[VERIFIED: file read this session]** |

### Supporting

| Library | Version | Purpose | When to Use |
|---------|---------|---------|-------------|
| `A_IconTip` (AHK built-in variable) | v2 built-in | Tray tooltip text — assign a string to change. Standard-user-permitted (no admin, no UAC). | Tier 1 of D-19 failure surface. Single string assignment from `ReportStepFailure`. **[CITED: autohotkey.com docs — A_IconTip is a built-in variable; A_IconTip := "..." is the documented setter]** |
| `SetTimer(callback, -1)` (AHK built-in) | v2 built-in | "Run once, after a minimal delay, off-thread." Negative period → one-shot; AHK launches the callback in a separate pseudo-thread, the calling thread does NOT block. | Tier 2 of D-19: defer the MsgBox so the worker's `DispatchImage` returns immediately after setting `State.Abort := true`. The MsgBox blocks ONLY the timer's pseudo-thread, not the worker. **[CITED: autohotkey.com/docs/v2/lib/SetTimer.htm — negative period runs once and deletes the timer]** |
| `MouseGetPos &x, &y` (AHK built-in) | v2 built-in | Read current cursor position under the active `CoordMode "Mouse"` frame. | Capture handler (D-14). Phase 3 already sets `CoordMode "Mouse","Screen"` globally at line 1055 — the capture handler inherits the screen frame without re-asserting it. (Defence-in-depth: a local `CoordMode "Mouse","Screen"` at the top of the handler is harmless and documents intent.) **[VERIFIED: src/WinMouse.ahk:1055 + AHK v2 MouseGetPos docs]** |

### Alternatives Considered

| Instead of | Could Use | Tradeoff |
|------------|-----------|----------|
| FindText.ahk v9.7+ | Built-in `ImageSearch` | Fragile against anti-aliasing / sub-pixel rendering / DPI scaling — fails the "robust enough for QA use" constraint (CLAUDE.md / PROJECT.md). Locked rejected by D-01. Documented as fallback path only. |
| FindText.ahk v9.7+ | OpenCV (opencv-ahk / GoCV / EmguCV) | Tens-of-MB native DLL(s) + VC++ redist — breaks single-exe + no-runtime constraint. Perf benefit irrelevant for per-trigger QA macros. Locked rejected by CLAUDE.md "What NOT to Use" + D-01. |
| Two-tier failure surface (D-19) | Single modal MsgBox blocking the worker | Blocking the worker leaves `State.Running` true longer, delaying next trigger; MsgBox during a panic disarm races operator intent. Locked rejected by D-19. |
| `A_IconTip := ...` (tray tooltip) | New tray icon / system notification | Tray icon redesign is Phase 6 (UI-01). `A_IconTip` is one assignment, no UI framework. Locked by D-19. |
| `SetTimer(..., -1)` queued MsgBox | Direct `MsgBox` call from `DispatchImage` | Direct MsgBox blocks the worker pseudo-thread for the full dismiss duration — operator who panics during the dismiss has a stuck `State.Running`. `SetTimer -1` defers off-worker. Locked by D-19. |
| Per-step `score` field in MsgBox payload | Omit score field | FindText v9.7+ does NOT expose a numeric similarity score per hit (verified via §Sources). Payload (D-20) reports the match count + the runner-up distance proxy instead of a literal score. Documented as a Phase-5 known-limitation; if future FindText fork exposes a score, the payload extends backward-compat. |
| Vendoring FindText.ahk | Vendor a FindText fork (e.g. Descolada/FindTextDpi) | The CLAUDE.md mandate is "v2 branch ≥ v9.7" — any fork meeting v9.7 functional spec (binarization + dilation + tolerance) is acceptable, but the canonical feiyue v2 branch is the named source. Plan 05-01 fixes the URL + md5 at vendoring time. |
| `CoordMode "Mouse","Screen"` re-asserted in `CaptureCoord` | Trust the Phase-3 process-wide setting at line 1055 | Phase-3 `CoordMode "Mouse","Screen"` (line 1055) is process-wide AHK v2 setting; defense-in-depth re-assertion in `CaptureCoord` is harmless and aids future-reader clarity. Discretionary; the Specifics in 05-CONTEXT.md does the re-assertion. |

**Installation:** Vendor `lib/FindText.ahk` once (Plan 05-01 Task 1). No
package manager; AHK ecosystem distributes via single-file `.ahk` libraries.
Source URL fixed at vendor time per D-23 provenance header.

**Version verification (Plan 05-01 Task 1):** Before committing the vendored
file, fetch the canonical v2 branch single-file FindText.ahk + compute md5:
```bash
# At vendor time only; pin the version in the file's provenance header.
curl -fsSLO <release_url_TBD_at_vendor_time>
md5sum FindText.ahk    # capture the digest; embed in check 39
```
Training data versions may be months stale — vendor against the current
GitHub release at Plan 05-01 execution time. **[ASSUMED: A1 — exact URL of
the canonical v2 branch single-file release fixed at vendor time; multiple
forks exist and the plan author picks per CLAUDE.md "≥ v9.7" criterion.]**

## Architecture Patterns

### Recommended Code Structure

Phase 5 adds **two clusters** inside the EXISTING `src/WinMouse.ahk` plus
**one** new vendored library file:

**Cluster A — inside `ValidateStep()` (existing, line 565-592), AFTER the
`case "wait":` arm and BEFORE `default:`:**

```ahk
case "image":
    ValidateImageFields(step, nm, idx)
```

Where `ValidateImageFields` is a new helper adjacent to `ValidateClickFields`
(at line 594). The helper applies the D-12 per-field probes and throws
`ValueError` into the existing `bad .=` aggregation. NO parallel error path.

**Cluster B — inside the Phase-4 dispatcher cluster (line 922-1016), AFTER
`MouseBtnName` (line 1013) and BEFORE the Phase-3 banner (line 1018-1044):**

```ahk
DispatchImage(step) {
    global State

    ; --- Resolve PNG path (D-07). Absolute path (drive letter or UNC) kept
    ;     as-is; relative path joined to A_ScriptDir. The existing load-time
    ;     ValidateImageFields probed FileExist on this same resolved value,
    ;     so the worker can trust the path. -----------------------------
    path := step["path"]
    resolved := IsAbsolutePath(path) ? path : (A_ScriptDir "\" path)

    ; --- Tolerance default + dilation enable (D-02 / D-04). FindText v9.7+
    ;     enables left/right dilation when at least one of err0/err1 is
    ;     negative; we pass `-tol` to err0 (background) so the matcher uses
    ;     dilation while keeping the operator-facing tolerance number
    ;     positive in config (negative-tolerance encoding is an internal
    ;     idiom, NOT exposed to the operator). -----------------------------
    tol  := step.Has("tolerance") ? step["tolerance"] : 0.00001
    err1 :=  tol
    err0 := -tol                                 ; negative => enable dilation

    ; --- Region resolution (D-10). Map => x1/y1/x2/y2; null/absent => full
    ;     virtual desktop (extended bounds so FindText covers a multi-mon
    ;     virtual-desktop coordinate space). -----------------------------
    if (step.Has("region") && step["region"] is Map) {
        r := step["region"]
        x1 := r["x"], y1 := r["y"]
        x2 := r["x"] + r["w"], y2 := r["y"] + r["h"]
    } else {
        x1 := -A_ScreenWidth, y1 := -A_ScreenHeight
        x2 :=  2 * A_ScreenWidth, y2 := 2 * A_ScreenHeight
    }

    ; --- Load the template (FindText helpers; resolved is a PNG path that
    ;     FindText v9.7+ accepts via its file-loading helper). For Phase 5
    ;     the exact loader name is locked at Plan 05-02 against the
    ;     vendored library file (some forks expose PicLib(); others
    ;     LoadPic(); planner reads the vendored file to choose). ----------
    txt := FindText().PicLib(resolved)           ; planner-confirms exact API
                                                 ; against vendored file

    ; --- Wait-for-appearance loop (D-16). Outer cadence ≤ 250 ms per FindText
    ;     call; inner Sleep chunks at 10 ms polling State.Abort at 100 Hz
    ;     (≤50 ms panic latency per D-18). wait_ms == 0 → single-shot
    ;     (D-17). ------------------------------------------------------
    wait_ms := step.Has("wait_ms") ? step["wait_ms"] : 0
    target := A_TickCount + wait_ms
    hit := 0
    runner_up := 0
    match_count := 0
    loop {
        if (State.Abort)
            break
        ok := FindText(&fx, &fy, x1, y1, x2, y2, err1, err0, txt
                       , 1                       ; ScreenShot = 1 (capture new)
                       , 1)                      ; FindAll = 1 (return Array)
        if (ok is Array && ok.Length >= 1) {
            match_count := ok.Length
            ; D-03 ambiguity guard: if >=2 hits and runner-up distance is
            ; within 0.05 (Euclidean px distance / region diagonal, OR a
            ; proxy: count of confident hits > 1), treat as ambiguous.
            ; FindText does NOT expose per-hit similarity scores so the
            ; check is a count-and-spatial-distance proxy, NOT a numeric
            ; score comparison. Planner picks the exact proxy at Plan
            ; 05-02 against the vendored library's actual return shape.
            if (ok.Length >= 2 && IsAmbiguous(ok)) {
                break                            ; falls through to fail path
            }
            hit := ok[1]
            break
        }
        remaining := target - A_TickCount
        if (remaining <= 0)
            break                                ; timeout / single-shot
        ; Chunked panic-poll inside the 250 ms outer cadence.
        poll_target := A_TickCount + Min(250, remaining)
        loop {
            if (State.Abort)
                break 2                          ; break out of BOTH loops
            chunk := poll_target - A_TickCount
            if (chunk <= 0)
                break
            Sleep(chunk < 10 ? chunk : 10)
        }
    }

    ; --- Failure path: not-found / ambiguous / timeout / panic (D-19/20).
    ;     Panic-set Abort is handled by skipping Tier 2 (operator already
    ;     disarming). Worker self-abort path (Phase 4 D-17 precedent). -----
    if (!hit) {
        if (!State.Abort) {
            ; not a panic — surface the failure
            ReportStepFailure(state_step_index_TBD, "image",
                              match_count == 0 ? "not_found"
                              : match_count >= 2 ? "ambiguous"
                              : "timeout",
                              Map("path", resolved, "tolerance", tol,
                                  "region", (step.Has("region") ? step["region"] : ""),
                                  "match_count", match_count,
                                  "wait_ms", wait_ms))
        }
        State.Abort := true                      ; worker self-abort
        return
    }

    ; --- Anchor compute (D-09). FindText hit shape: {1:X, 2:Y, 3:W, 4:H,
    ;     x:CenterX, y:CenterY, id:CommentText} (verified v9.7+). -------
    anchor := step.Has("anchor") ? step["anchor"] : "center"
    if (anchor == "center") {
        cx := hit.x                              ; FindText already centers
        cy := hit.y
    } else {                                     ; "topleft"
        cx := hit[1]
        cy := hit[2]
    }

    ; --- Click via Phase-3 chokepoints (D-09 two-call discipline). -------
    InjectMouseMove(cx, cy)
    InjectMouseButton("Left", "Click")
}
```

Notes the planner needs to lock at Plan 05-02:
- `IsAmbiguous(ok)` — exact criterion: "runner-up within 0.05" interpreted as
  "≥2 confident hits AND best-hit-bounding-box does not overlap runner-up by
  > 95% of its area" OR a simpler "≥2 hits returned" pessimistic guard.
  Phase 5's "wrong click is worse than no click" priority argues for the
  simpler `ok.Length >= 2` guard with the `0.05` literal preserved in
  source as a forward-compat constant (check 45 anchors to it).
- `IsAbsolutePath(path)` — `SubStr(path,2,1) == ":" || SubStr(path,1,2) == "\\"`
  (drive-letter form `C:\...` or UNC form `\\server\share`).
- `state_step_index_TBD` — the `for` loop in `WorkerTick` already tracks
  step index via the loop variable; either add a local `idx := 0; idx += 1`
  inside the for-loop (no `State` change) or pass `A_Index` through
  `DispatchStep` → `DispatchImage`. Planner picks at 05-02.
- `FindText().PicLib(resolved)` — exact loader name to be confirmed against
  the vendored file; some forks use `PicLib`, others `LoadPic`. Plan 05-02
  reads `lib/FindText.ahk` and locks the literal call.

**Cluster C — `ValidateImageFields` helper, adjacent to `ValidateClickFields`
(line 594-614), placed AFTER the existing `ValidateClickFields` body:**

```ahk
ValidateImageFields(step, nm, idx) {
    ; --- path (D-12) ------------------------------------------------
    if !(step.Has("path") && step["path"] is String && step["path"] != "")
        throw ValueError("binding '" nm "': step " idx
            . " (image) needs non-empty 'path' string")
    resolved := IsAbsolutePath(step["path"])
        ? step["path"]
        : (A_ScriptDir "\" step["path"])
    if !FileExist(resolved)
        throw ValueError("binding '" nm "': step " idx
            . " (image) template not found: " resolved)

    ; --- tolerance (D-12). cJson decodes JSON `0.00001` as AHK Float;
    ;     JSON `0` as AHK Integer. The validator accepts either. ----
    if step.Has("tolerance") {
        t := step["tolerance"]
        if !((t is Float || t is Integer) && t >= 0 && t <= 1)
            throw ValueError("binding '" nm "': step " idx
                . " (image) 'tolerance' must be a number 0.0..1.0")
    }

    ; --- region (D-12). Map OR cJson null (absent treated identically). ----
    if (step.Has("region") && step["region"] is Map) {
        r := step["region"]
        for k in ["x","y","w","h"] {
            if !(r.Has(k) && r[k] is Integer)
                throw ValueError("binding '" nm "': step " idx
                    . " (image) 'region." k "' must be integer")
        }
        if !(r["w"] > 0 && r["h"] > 0)
            throw ValueError("binding '" nm "': step " idx
                . " (image) 'region.w' and 'region.h' must be > 0")
    }

    ; --- wait_ms (D-12). Integer >= 0 (negative rejected). ------------
    if step.Has("wait_ms") {
        w := step["wait_ms"]
        if !(w is Integer && w >= 0)
            throw ValueError("binding '" nm "': step " idx
                . " (image) 'wait_ms' must be Integer >= 0")
    }

    ; --- anchor (D-12). String in {"center","topleft"}. ---------------
    if step.Has("anchor") {
        a := step["anchor"]
        if !((a is String) && (a == "center" || a == "topleft"))
            throw ValueError("binding '" nm "': step " idx
                . " (image) 'anchor' must be 'center' or 'topleft'")
    }
}
```

**Cluster D — `CaptureCoord` handler + registration, adjacent to
`RegisterPanic` (line 778-781):**

```ahk
CaptureCoord(ThisHotkey) {
    global State
    ; D-28: single-flight gate — capture is a no-op while a sequence runs.
    if (State.Running)
        return
    ; Phase-3 already set CoordMode "Mouse","Screen" globally at line 1055;
    ; re-assert here for documentation + defence-in-depth.
    CoordMode "Mouse", "Screen"
    MouseGetPos &cx, &cy
    MsgBox(Format("Captured: X={1} Y={2}`n`nCopy into 'x'/'y' of a click step"
                  . " or 'region.x'/'region.y' of an image step.", cx, cy)
         , "WinMouse — Capture", "OK")
}

RegisterCaptureKey() {
    ; D-13: $-forced (force the hook so the focused app cannot swallow it) +
    ; "I1" InputLevel sentinel (Phase-3 RESEARCH NOTE A — AHK-native; the
    ; injector's SendLevel 0 ensures injected events skip the hook). Both
    ; the NumLock-ON (NumpadDot) AND NumLock-OFF (NumpadDel) name families
    ; are registered to the same handler — same dual-family discipline
    ; RegisterTriggers uses for numpad triggers (line 703-716), TRIG-03.
    Hotkey "$^+NumpadDot", CaptureCoord, "I1"
    Hotkey "$^+NumpadDel", CaptureCoord, "I1"
}

RegisterCaptureKey()
```

The helper is called once at startup, alongside `RegisterTriggers()` (line
765) and `RegisterPanic()` (line 794) — the cleanest placement is
immediately after `RegisterPanic()` and before the worker SetTimer wiring
(line 919-920). Planner picks exact line at Plan 05-02.

**Cluster E — `ReportStepFailure` helper (new, top-level), adjacent to
`MouseBtnName` (line 1013):**

```ahk
ReportStepFailure(idx, type_, reason, payload) {
    global State
    ; Tier 1: tray tooltip (D-19) — immediate, non-blocking. A_IconTip is
    ; a standard-user AHK built-in (no admin / UAC). Persists until the
    ; next assignment (next trigger fire or operator dismiss).
    A_IconTip := "WinMouse — step " idx " failed (" reason ")"

    ; Tier 2: queued off-hook MsgBox (D-19/20). SetTimer(-1) launches the
    ; callback in a separate AHK pseudo-thread; the worker's DispatchImage
    ; returns immediately (caller responsibility) so the finally cleanup
    ; runs without waiting on operator dismiss. Suppressed when the panic
    ; key set State.Abort — operator already intentionally disarming.
    ; (The check is "State.Abort already true BEFORE we set it for the
    ;  image failure"; the planner picks the discriminator at Plan 05-02
    ;  — a transient State.AbortByPanic flag, OR a State.AbortReason
    ;  enum, OR an inferred "if State.Abort was true at function entry".)
    if (State.HasOwnProp("AbortByPanic") && State.AbortByPanic)
        return

    msg := FormatFailurePayload(idx, type_, reason, payload)
    SetTimer(() => MsgBox(msg, "WinMouse — Step Failed", "OK"), -1)
}

FormatFailurePayload(idx, type_, reason, payload) {
    ; D-20 image payload shape. For non-image step types (defence in depth
    ; — load-validated already), only idx + type + reason are populated.
    if (type_ != "image")
        return "Step " idx " (type=" type_ ") failed.`nReason: " reason
    out  := "Step " idx " (type=image) failed.`n"
    out .= "Path:           " payload["path"] "`n"
    out .= "Reason:         " reason "`n"
    out .= "Tolerance:      " payload["tolerance"] "`n"
    region_str := (payload["region"] is Map)
        ? "{" payload["region"]["x"] "," payload["region"]["y"] ","
        . payload["region"]["w"] "," payload["region"]["h"] "}"
        : "full-desktop"
    out .= "Region:         " region_str "`n"
    out .= "Match count:    " payload["match_count"] "`n"
    out .= "Wait timeout:   " (payload["wait_ms"] == 0 ? "single-shot"
                                                       : payload["wait_ms"]) "`n"
    return out
}
```

### Pattern 1: One-shot Off-Worker MsgBox (D-19 Tier 2)

**What:** `SetTimer(() => MsgBox(msg, title, opts), -1)` — `-1` triggers the
callback "once, ASAP, in a new pseudo-thread." The calling worker thread
does NOT wait on the MsgBox dismiss.
**When to use:** Any worker-side notification that requires operator
acknowledgement but must NOT block the worker `finally`. Phase 5's image
failure surface (Tier 2). Future Phase 6 may extend this pattern.
**Source:** AHK v2 SetTimer docs — "If the Period parameter is less than 0,
the timer will run only once" + "Timers run asynchronously, meaning that they
will run at the specified frequency (interval) even when the script is waiting
for a window" — corroborated via multiple community threads. **[VERIFIED via
WebSearch this session]**
**Pitfall (see §Common Pitfalls Pitfall 5):** A MsgBox in a separate
pseudo-thread is interruptible by other timers + hotkeys but blocks ITS OWN
thread; if the operator panics during the dismiss, the next trigger fires
cleanly because the worker `State.Running` already cleared via the worker's
`finally`.

### Pattern 2: Nested Loop + `break N` for Two-Level Cadence (D-16/18)

**What:** Outer loop runs FindText at a 250 ms cadence; inner loop sleeps in
10 ms chunks polling `State.Abort` at 100 Hz. On panic, `break 2` exits BOTH
loops in one statement.
**When to use:** ANY two-level polling structure where the inner level wants
to abort the outer level too. Phase 5 wait-for-appearance (D-16).
**Source:** AHK v2 Break docs — `Break N` exits N levels of enclosing loops;
v2 also accepts `break <label>` as a synonym. Both forms documented at
autohotkey.com/docs/v2/lib/Break.htm. The numeric form (`break 2`) is the
locked Phase 5 form per the D-16 specifics shape. **[VERIFIED: WebSearch
quoting v2 docs page]**

**Edge cases the code MUST handle correctly:**
- `wait_ms == 0` — `target == A_TickCount`; first FindText runs; on
  not-found, `remaining = target - A_TickCount <= 0` → outer `break`
  (single-shot fail-fast, D-17). Inner loop never entered.
- `A_TickCount` 49.7-day wrap — same caveat as Phase 4 (Assumption A1 in
  04-RESEARCH.md). Phase 5 inherits: bounded QA waits + signed-int
  arithmetic over `target - A_TickCount` wraps consistently. Not a
  Phase-5 blocker.
- Panic mid-FindText — FindText is a single function call; intra-call
  preemption is not possible in AHK v2's cooperative model. The earliest
  abort point is the `if (State.Abort)` at the top of the next outer
  iteration OR the inner sleep loop. FindText itself takes 100-300 ms on
  the LTSB target per D-11, so worst-case latency is FindText duration +
  10 ms (one inner-chunk poll). On a typical 100-200 ms FindText call the
  ≤50 ms D-18 budget is comfortable; on a pathological 1 s+ FindText
  (massive screen + tiny template), D-18 may be violated by the FindText
  duration itself. **[ASSUMED: A2 — FindText 100-300 ms per call is
  achievable for QA template sizes on LTSB Pentium-class baseline; see
  Assumptions Log.]**

### Pattern 3: Dual-Family Hotkey Registration (D-13)

**What:** Register BOTH the NumLock-ON name (`NumpadDot`) and the NumLock-OFF
name (`NumpadDel`) to the same handler — Phase-2 dual-family discipline (line
703-716 in `RegisterTriggers`).
**When to use:** Any numpad hotkey that must fire regardless of NumLock state.
Phase 5 capture-key (`Ctrl+Shift+NumpadDot` / `Ctrl+Shift+NumpadDel`).
**Source:** Phase 2 RESEARCH NOTE / RESEARCH (corroborated in current source
`src/WinMouse.ahk:347-351 NumpadOffAlias` map + line 703-716 registration).
**[VERIFIED: src/WinMouse.ahk:347-351, 703-716 this session]**

### Pattern 4: Worker-Self-Abort with `State.Abort := true` (D-19 / Phase 4 D-17)

**What:** On a worker-side run-time failure, set `State.Abort := true`
INTERNALLY (no hook fire involved). The worker's existing
`for step in binding["steps"]` loop hits the next iteration's
`if (State.Abort) { break }` gate and exits the loop; the existing
`finally` runs `ReleaseHeldModifiers_Stub()` (which delegates to
`ReleaseHeldModifiers` in the Phase-3 region) and clears
`State.Running := false`. Single-flight clears for the next trigger.
**When to use:** Image-step failure, run-time anomaly (D-17), any future
worker-side abort that needs the SAME cleanup as a panic-driven abort.
**Source:** Phase 4 D-17 + `src/WinMouse.ahk:818-852` (`WorkerTick` try/
finally envelope). **[VERIFIED]**

### Pattern 5: Vendored Single-File Library with Provenance + md5 Freeze (D-23)

**What:** Vendor a community AHK library as a single `.ahk` file with a
provenance header naming source URL + version tag + md5; freeze md5 in the
static gate; never edit locally; re-vendor only by a deliberate tag bump.
**When to use:** Any third-party AHK library Phase 5+ depends on. cJson
(Phase 1) is the precedent.
**Source:** `lib/cJson.ahk:1-21` provenance header. **[VERIFIED]**

```ahk
; =============================================================================
;  WinMouse — VENDORED DEPENDENCY (provenance / do-not-edit)
; -----------------------------------------------------------------------------
;  Library : FindText.ahk (feiyue / community v2 branch) — pure-AHK template
;            matching
;  Pinned  : release tag v9.7+ (exact version + URL fixed at vendor time)
;  Source  : https://<URL fixed at Plan 05-01 Task 1>
;
;  WHICH BUILD THIS IS — READ BEFORE TOUCHING:
;  This is the v2 BRANCH single-file release of FindText (pure AHK, no DLL,
;  no C compiler — fully Ahk2Exe-safe). The dilation algorithm (v9.7+) is
;  enabled at call site by passing a NEGATIVE tolerance to err0 (or err1);
;  do not modify the library to change this default.
;
;  do not edit; re-vendor only by a deliberate tag bump (change the pinned tag
;  above, re-download the matching release asset, re-run
;  scripts/check-foundation.sh check 39).
; =============================================================================
```

### Anti-Patterns to Avoid

- **`SendInput`/`Send`/`Click`/`MouseMove` directly from Phase 5:** bypasses
  Phase-3 chokepoint. Always go through `InjectMouseMove` + `InjectMouseButton`.
- **`MsgBox` directly from `DispatchImage`:** blocks the worker; `State.Running`
  stays true longer; panic during dismiss races operator intent. Use the
  `SetTimer(..., -1)` queued form (Pattern 1).
- **Editing `lib/FindText.ahk` locally:** breaks the md5 freeze (check 39);
  re-vendor by URL+tag bump only.
- **Modifying any line in Phase-1 region (1-295):** check 25 md5 freeze.
  Phase 5's new `#Include` lands BELOW line 295.
- **Modifying the Phase-4 dispatcher helpers (`DispatchClick`/`DispatchType`/
  `DispatchWait`/`MouseBtnName`):** D-08 byte-stable invariant. Phase 5
  ADDS `DispatchImage` alongside; never edits the existing helpers.
- **Modifying the Phase-4 `WorkerTick` envelope (try / for-loop / finally):**
  D-24 byte-stable. Phase 5 ONLY adds `case "image":` inside the existing
  `DispatchStep` switch.
- **Adding a forbidden token inside `TriggerHandler`/`TriggerUpHandler`/
  `PanicHandler`:** hook handlers stay token-clean (check 17/25 + 30 enforce).
  `CaptureCoord` is NOT a hook handler — it's an off-hook Hotkey callback
  (same scope as `WorkerTick`), so `MsgBox` IS permitted there.
- **Using `IsInteger(value)` / `IsFloat(value)` / `IsNumber(value)` instead
  of the `is` operator:** the function form accepts numeric strings (e.g.
  `IsInteger("42") == true`) which violates the strict-typing intent.
  Validator uses `is Integer` / `is Float` (Pitfall 4 in 04-RESEARCH.md
  inherited verbatim).
- **Running FindText inside the wait-loop's INNER sleep chunks:** the FindText
  call IS the outer-cadence work; the inner loop is the panic-poll cadence
  only. Moving FindText into the inner loop would make the outer cadence
  meaningless and burn CPU. Pattern 2 explicitly forbids.
- **Storing the loaded FindText template object on `State`:** D-24 forbids
  new State fields in v1. The template is reloaded per `DispatchImage` call
  (D-11 budget accepts the cost). Caching is v2 (deferred per 05-CONTEXT.md).

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---------|-------------|-------------|-----|
| Template-match a PNG on screen | OpenCV bridge, custom NCC over GDI BitBlt, OCR fallback | `FindText().FindText(...)` (vendored v9.7+) | CLAUDE.md mandates pure-AHK template match for the no-DLL / no-runtime constraint. **[CITED: CLAUDE.md Image-Matching Approach]** |
| Mouse click at coordinates | Custom `DllCall("SendInput", ..., MOUSEINPUT)` | `InjectMouseMove(x,y)` + `InjectMouseButton("Left","Click")` | Phase-3 chokepoint already does this; locked stable API. **[VERIFIED: src/WinMouse.ahk:1129-1173]** |
| Modifier release on abort | Add modifier-up emission inside `DispatchImage` | `ReleaseHeldModifiers()` (Phase-3 finally hook point) | Phase 3 already wired via Phase-2 `WorkerTick` `finally`. Image-step failure reuses verbatim — D-25 explicit. **[VERIFIED]** |
| Interruptible wait inside outer-cadence loop | New worker thread, `KeyWait`, `OnMessage` | `loop { ... Sleep(remaining < 10 ? remaining : 10) ... }` chunked-Sleep (D-05/06 inherited) | Same cooperative-pseudo-thread pattern Phase 4's `DispatchWait` uses (line 996-1004). **[VERIFIED]** |
| Per-binding error surfacing | Add a Phase-5 MsgBox path for image validation | Reuse `RegisterTriggers` `bad .=` aggregation (line 718-720) | Same diagnostic UX, same line-723 MsgBox. No new surface. **[VERIFIED: src/WinMouse.ahk:718-725]** |
| Tray tooltip change | New tray icon framework | `A_IconTip := "..."` (one line) | AHK built-in variable. **[CITED: AHK v2 docs A_IconTip]** |
| Non-blocking failure MsgBox | Spawn a process, custom message-loop | `SetTimer(callback, -1)` | Documented v2 idiom; runs once in a new pseudo-thread. **[CITED: AHK v2 SetTimer.htm]** |
| Coordinate capture | Custom raw mouse-hook + GetCursorPos DllCall | `MouseGetPos &x, &y` under existing CoordMode | AHK built-in; one line; CoordMode already set process-wide by Phase 3. **[VERIFIED: src/WinMouse.ahk:1055]** |
| Hotkey-to-binding lookup | New global Map | `TriggerIndex` (Phase 2.1) | Already populated. Phase 5 reuses for `case "image":` step via the existing worker pattern. **[VERIFIED]** |
| Run-once / single-flight | Add a new flag in Phase 5 | `State.Pressed` + `State.Running` (Phase 2/2.1) | Both already wired. Phase 5 inherits SC-1 for free via the unchanged `WorkerTick` envelope. **[VERIFIED]** |
| Panic detection during wait-for-appearance | New PanicHandler hook | `PanicHandler` (line 787-792) + `State.Abort` poll in inner sleep loop | Phase-2 locked work. **[VERIFIED]** |
| Numpad-NumLock-state independence on capture key | Branch on NumLock | Dual-family `Hotkey()` registration (Phase-2 precedent at line 703-716) | Same idiom; one extra `Hotkey()` line. **[VERIFIED]** |

**Key insight:** Phase 5 is a *consumer* of in-tree primitives + one vendored
library. Every "Don't Hand-Roll" row points to either code already in
`src/WinMouse.ahk` (and gate-anchored) or an AHK v2 built-in. The new
greenfield surface is roughly: `DispatchImage` (~80 lines) + `ValidateImageFields`
(~40 lines) + `ReportStepFailure` + `FormatFailurePayload` (~30 lines) +
`CaptureCoord` + `RegisterCaptureKey` (~15 lines) + `case "image":` in
`DispatchStep` + `case "image":` in `ValidateStep` (~4 lines) + the static
gate checks 38-46 (~250 lines of Bash) + the SC-9 a-f prose (~120 lines of
Markdown) + the vendored `lib/FindText.ahk` (single file). Total new AHK
surface ≈ 170 lines; total Phase-5 deliverable surface fits inside the
existing files plus one new vendored library.

## Common Pitfalls

### Pitfall 1: FindText API Drift Between Forks

**What goes wrong:** The Phase 5 planner reads CLAUDE.md / 05-CONTEXT.md
specifying "FindText v2 branch ≥ v9.7" and assumes a fixed function
signature. Different community forks (Ixiko, alexmk92, vadash, Descolada
FindTextDpi) expose variations: 7-arg vs 9-arg vs 13-arg `FindText(...)`;
class method vs static function; PicLib vs LoadPic helper name; `FindAll`
default 0 vs 1.
**Why it happens:** FindText is a community library with no canonical
release URL in CLAUDE.md / 05-CONTEXT.md; the planner has to pick.
**How to avoid:**
1. Plan 05-01 Task 1 fixes the source URL + version tag + md5 BEFORE writing
   any AHK code. Vendoring is the contract surface.
2. Plan 05-02 Task 1 reads the vendored `lib/FindText.ahk` and ANCHORS the
   exact function signature + helper names + return-shape used by
   `DispatchImage` against the actual vendored source. The §Architecture
   Patterns shapes use feiyue v9.7 canonical names as the reference; the
   planner adjusts at 05-02 if the chosen fork differs.
3. Static check 40 anchors to `DispatchImage` + `case "image":` shape; it
   does NOT anchor to a specific FindText argument shape because that's a
   library-internal detail. Behavioral truth on the LTSB target is
   operator SC-9a-d (human_needed).
**Warning signs:** AHK runtime error on first DispatchImage call ("undefined
function `FindText`" or "PicLib not a property of FindText class").
Operator SC-9a fails at the first image step.

### Pitfall 2: FindText Has No Per-Hit Similarity Score Field

**What goes wrong:** The D-20 failure payload promises a "Best score" and
"Runner-up" field, but FindText v9.7+ does NOT expose a numeric similarity
score per hit. Hits are `{1:X,2:Y,3:W,4:H,x:CenterX,y:CenterY,id:CommentText}`
with NO `score` field.
**Why it happens:** OpenCV-style normalized cross-correlation produces a 0-1
similarity score per hit; FindText's binarization-then-error-tolerance model
treats matches as boolean (pass/fail under the err0/err1 thresholds) — there
IS no per-hit score to report.
**How to avoid:** The D-03 "ambiguity margin within 0.05" guard is implemented
as a count-and-spatial-distance proxy, NOT a numeric score comparison. The
simplest pessimistic proxy: `if (ok.Length >= 2 && spatial_overlap(ok[1],
ok[2]) < 0.95) -> ambiguous`. The `0.05` literal IS preserved in source (check
45 anchors to it) for forward-compat with a future fork that exposes scores.
The D-20 payload omits the "Best score" / "Runner-up" rows on v9.7+ (or
reports `"Best score: N/A (FindText v9.7+ no score field)"`) and includes
the match count + region. Planner picks the exact wording at Plan 05-02.
**Warning signs:** Source contains `hit.score` or `hit["score"]` — won't
compile against vendored FindText. Operator SC-9c (two-template ambiguity)
fails because the runner-up check never fires.

### Pitfall 3: `IsInteger(value)` vs `value is Integer` (inherited from Phase 4)

**What goes wrong:** Engineer uses `IsInteger(step["region"]["x"])` to
validate. `IsInteger` accepts the string `"100"` (because the function asks
"can this be used as an integer?"), so a hand-edited `"x": "100"` slips
through.
**Why it happens:** `IsInteger` is in AHK's Is Functions list; the `is`
operator is a separate language feature.
**How to avoid:** Use the `is` OPERATOR (class instance check), NOT the
`IsInteger` function. `step["region"]["x"] is Integer` is true only when
cJson decoded it as a JSON number. Same applies to `wait_ms`, `region.w`,
`region.h`. For `tolerance`, the validator accepts both:
`step["tolerance"] is Float || step["tolerance"] is Integer` (because
JSON `0.00001` decodes to Float, `0` decodes to Integer).
**Warning signs:** `IsInteger`, `IsNumber`, or `IsFloat` appears in
`ValidateImageFields`. **[VERIFIED: 04-RESEARCH.md Pitfall 4 inherited;
same AHK v2 Is.htm semantics]**

### Pitfall 4: Capture Key Fires While Sequence Running (Race Condition)

**What goes wrong:** Operator presses `Ctrl+Shift+NumpadDot` mid-sequence;
without the D-28 guard, `CaptureCoord` runs in a separate AHK pseudo-thread
and the MsgBox dialog appears DURING the running sequence — confuses
operator, may capture the cursor location AFTER an `InjectMouseMove` has
displaced it, and (worse) the MsgBox dismiss preempts the worker.
**Why it happens:** AHK Hotkey callbacks are off-thread by default. The
single-flight gate (`State.Running`) is the existing guard from Phase 2 for
binding triggers; the capture key needs the SAME guard.
**How to avoid:** `CaptureCoord` checks `if (State.Running) return` at the
top (Specifics shape in 05-CONTEXT.md). The capture-key registration's `$`
prefix STILL swallows the key from the focused app (D-27 invariant
preserved) — only the body of the handler is a no-op while running.
**Warning signs:** SC-9f operator UAT shows the MsgBox appearing mid-
sequence (PASS criterion: capture pressed during a 5 s wait is silently
ignored; the running sequence completes normally; pressing capture AFTER
the sequence ends produces the MsgBox).

### Pitfall 5: Queued MsgBox Races a Fresh Panic Press

**What goes wrong:** `DispatchImage` fails (image not found); `ReportStepFailure`
queues the Tier-2 MsgBox via `SetTimer(..., -1)`; the worker's `finally`
runs and clears `State.Running`. Meanwhile the operator, who was watching
the sequence, sees the tray tooltip change AND immediately presses panic
(habit) — but there's nothing to abort. Then the queued MsgBox fires.
Operator dismisses. Meanwhile a NEW trigger has fired and a NEW
`DispatchImage` is running.
**Why it happens:** The MsgBox is in a separate AHK pseudo-thread, but it
blocks ONLY that thread; the worker can fire a fresh sequence while the
MsgBox is up.
**How to avoid:** Two layers — (1) D-19 explicit: "Tier 2 is DEFERRED if
`State.Abort` was set by panic"; (2) the worker's `if (State.Abort) break`
gate guarantees the failed step IS the last step that runs. The new
sequence (post-MsgBox) starts cleanly because `State.Running` cleared via
the worker's `finally`. Net behavior: MsgBox is informational, never a
correctness-critical UI.
**Warning signs:** Operator reports MsgBox appearing AFTER the next
sequence has already started — this is acceptable (it's an after-the-fact
report); FAIL only if the MsgBox blocks the next sequence or appears
DURING a panic disarm.

### Pitfall 6: Vendoring an Edited / Forked / Modified FindText

**What goes wrong:** Plan 05-01 vendors a FindText fork with a small local
edit ("fix the dilation flag name"). The vendored file passes check 39 (md5
captured locally). Later, a re-vendor (tag bump) imports the upstream
verbatim — surprise behavior changes because the local fix wasn't upstream.
**Why it happens:** D-23 says "NEVER edited locally" but the discipline only
holds if the planner respects it.
**How to avoid:**
1. The provenance header (Pattern 5) names a URL + tag — the gate's md5
   check 39 is the byte-equality enforcer.
2. If a v9.7+ fork has a BUG that blocks Phase 5, the resolution is "pick a
   different fork" (re-vendor), NOT "patch the file locally." 05-CONTEXT.md
   D-23 is explicit.
3. Plan 05-02 / 05-03 never touches `lib/FindText.ahk` in any task.
**Warning signs:** Diff of `lib/FindText.ahk` between commits shows
non-vendoring-comment changes; check 39 md5 drift without a Plan 05-01
re-vendor.

### Pitfall 7: Multiple-Monitor Search Region in Virtual-Desktop Coords

**What goes wrong:** A multi-monitor setup with the secondary monitor at
negative X (e.g. secondary at `-1920..0`, primary at `0..1920`); operator
captures X,Y on the secondary via SC-9f (gets `(-200, 500)`); pastes into a
`region.x` field; FindText doesn't find the template even though it's
visible. Root cause: FindText's `x1/y1/x2/y2` rectangle uses screen
coordinates that AHK's `MouseGetPos` under `CoordMode "Mouse","Screen"`
reports — virtual-desktop is the AHK-native screen frame; FindText accepts
that frame natively. The actual failure is usually a different cause: the
template was captured at a different DPI scaling, OR `region.w` was sized
for the primary monitor.
**Why it happens:** Operator unfamiliar with multi-monitor virtual-desktop
coords. CLAUDE.md and 05-CONTEXT.md D-10 both anchor the search frame to
virtual-desktop; the operator-protocol SC-9 prose must restate this.
**How to avoid:** SC-9d operator protocol explicitly states region is
virtual-desktop X/Y; SC-9e tests an absolute capture-then-region round-trip
on the secondary monitor as a sanity check. NO code change in Phase 5 —
this is an operator-facing documentation pitfall.
**Warning signs:** SC-9d FAIL with "template visible but FindText reports
not_found" + "region.x is positive but template is on secondary monitor at
negative X."

### Pitfall 8: Treating Static Green as the Phase Gate (inherited)

**What goes wrong:** Plan 05-03 lands, `scripts/check-foundation.sh` exits
0 across all 37+9 checks, team marks Phase 5 "done." Five prior phases
proved static green is necessary but not sufficient.
**How to avoid:** Phase 5 behavioral truth is `human_needed` via operator
SC-9 a-f. Plan 05-03 DoD MUST surface this (Plan 02-03 / 02.1-03 / 03-03 /
04-03 precedent).
**Warning signs:** Plan DoD claims "verified" without an operator results
template return; STATE.md "completed" without a Phase 5 HUMAN-UAT.md
tracking entry.

## Code Examples

Verified patterns from official sources + the locked phase specifics.

### Example 1: FindText Call With Dilation + Default Tolerance

```ahk
; Source: feiyue FindText v9.7+ canonical signature
;   (verified via community boards + multiple fork sources — see §Sources;
;    exact arg shape locked at Plan 05-02 against the vendored file).
; D-02 default tolerance 0.00001, D-04 dilation via negative err0.
err1 :=  0.00001                           ; text fault tolerance (positive)
err0 := -0.00001                           ; background — NEGATIVE enables dilation
ok := FindText(&fx, &fy
              , x1, y1, x2, y2             ; search region (virtual-desktop)
              , err1, err0
              , txt                         ; encoded template (from PicLib)
              , 1                           ; ScreenShot = 1 (capture new)
              , 1)                          ; FindAll = 1 (return Array of hits)
; ok is 0 on no-match, or an Array of {1:X,2:Y,3:W,4:H,x:CenterX,y:CenterY,id:""}
```

### Example 2: Outer-250 ms / Inner-10 ms Nested Loop with `break 2`

```ahk
; Source: 05-CONTEXT.md D-16 + AHK v2 Break docs.
; break 2 exits BOTH the inner and the outer loop in one statement.
target := A_TickCount + wait_ms
loop {
    if (State.Abort)
        break
    ok := FindText(&fx, &fy, x1, y1, x2, y2, err1, err0, txt, 1, 1)
    if (ok is Array && ok.Length >= 1) {
        ; ... hit handling ...
        break
    }
    remaining := target - A_TickCount
    if (remaining <= 0)
        break                              ; timeout / single-shot
    poll_target := A_TickCount + Min(250, remaining)
    loop {
        if (State.Abort)
            break 2                        ; out of BOTH loops -> failure path
        chunk := poll_target - A_TickCount
        if (chunk <= 0)
            break
        Sleep(chunk < 10 ? chunk : 10)     ; 100 Hz abort poll
    }
}
```

### Example 3: Tray Tooltip Change (Tier 1) + Queued MsgBox (Tier 2)

```ahk
; Source: AHK v2 A_IconTip built-in variable; AHK v2 SetTimer.htm negative period.
; Tier 1: immediate, non-blocking, standard-user-permitted (no admin / UAC).
A_IconTip := "WinMouse — step 3 failed (image not found)"

; Tier 2: queued off-worker MsgBox. SetTimer(callback, -1) runs the callback
; in a NEW AHK pseudo-thread, ASAP, exactly once. The worker (which called
; ReportStepFailure) returns immediately after this line — finally cleanup
; runs without waiting for MsgBox dismiss.
SetTimer(() => MsgBox("Step 3 (type=image) failed.`nReason: not_found`n..."
                     , "WinMouse — Step Failed", "OK"), -1)
```

### Example 4: Capture-Key Handler (D-13/14/28)

```ahk
; Source: 05-CONTEXT.md D-13/14/28 Specifics + Phase-2 Hotkey() discipline
; (src/WinMouse.ahk:700, 779) verbatim shape.
CaptureCoord(ThisHotkey) {
    global State
    if (State.Running)
        return                             ; D-28: no-op while sequence running
    CoordMode "Mouse", "Screen"            ; defence-in-depth (line 1055 set it process-wide)
    MouseGetPos &cx, &cy
    MsgBox(Format("Captured: X={1} Y={2}`n`nCopy into 'x'/'y' of a click step"
                  . " or 'region.x'/'region.y' of an image step.", cx, cy)
         , "WinMouse — Capture", "OK")
}

RegisterCaptureKey() {
    Hotkey "$^+NumpadDot", CaptureCoord, "I1"    ; NumLock ON name
    Hotkey "$^+NumpadDel", CaptureCoord, "I1"    ; NumLock OFF alias (TRIG-03)
}
RegisterCaptureKey()
```

### Example 5: ValidateImageFields Diff Sketch (D-12)

```ahk
; Insertion point: src/WinMouse.ahk inside ValidateStep (line 565-592), AFTER
; case "wait": and BEFORE default:. The new arm calls ValidateImageFields
; which throws ValueError caught by the EXISTING RegisterTriggers line-718
; catch -> bad .= -> EXISTING aggregated MsgBox at line 723.

; --- in ValidateStep switch t { ... } ---
case "image":
    ValidateImageFields(step, nm, idx)

; --- new top-level helper adjacent to ValidateClickFields (line 594-614) ---
ValidateImageFields(step, nm, idx) {
    ; D-12 field-by-field probes — Pitfall 3 discipline: use `is` operator,
    ; not Is* functions. cJson 2.1.0 Dist decodes JSON integers to AHK
    ; Integer and JSON floats to AHK Float (verified via Phase 4 A3).
    if !(step.Has("path") && step["path"] is String && step["path"] != "")
        throw ValueError("binding '" nm "': step " idx
            . " (image) needs non-empty 'path' string")
    resolved := IsAbsolutePath(step["path"])
        ? step["path"]
        : (A_ScriptDir "\" step["path"])
    if !FileExist(resolved)
        throw ValueError("binding '" nm "': step " idx
            . " (image) template not found: " resolved)
    if step.Has("tolerance") {
        t := step["tolerance"]
        if !((t is Float || t is Integer) && t >= 0 && t <= 1)
            throw ValueError("binding '" nm "': step " idx
                . " (image) 'tolerance' must be a number 0.0..1.0")
    }
    if (step.Has("region") && step["region"] is Map) {
        r := step["region"]
        for k in ["x","y","w","h"]
            if !(r.Has(k) && r[k] is Integer)
                throw ValueError("binding '" nm "': step " idx
                    . " (image) 'region." k "' must be integer")
        if !(r["w"] > 0 && r["h"] > 0)
            throw ValueError("binding '" nm "': step " idx
                . " (image) 'region.w'/'region.h' must be > 0")
    }
    if step.Has("wait_ms") {
        w := step["wait_ms"]
        if !(w is Integer && w >= 0)
            throw ValueError("binding '" nm "': step " idx
                . " (image) 'wait_ms' must be Integer >= 0")
    }
    if step.Has("anchor") {
        a := step["anchor"]
        if !((a is String) && (a == "center" || a == "topleft"))
            throw ValueError("binding '" nm "': step " idx
                . " (image) 'anchor' must be 'center' or 'topleft'")
    }
}
```

### Example 6: Static Check 39 md5 Freeze Sketch (D-21/23)

```bash
# Source: scripts/check-foundation.sh check 1 (cJson 2.1.0 freeze) precedent.
# Mirror that shape verbatim for FindText.
FINDTEXT_MD5_EXPECTED='<computed-at-vendor-time-Plan-05-01-Task-1>'
if [ -f "lib/FindText.ahk" ]; then
    actual=$(md5sum lib/FindText.ahk | awk '{print $1}')
    if [ "$actual" = "$FINDTEXT_MD5_EXPECTED" ]; then
        pass "39. lib/FindText.ahk md5 = $FINDTEXT_MD5_EXPECTED (vendored v9.7+ verbatim, D-23)"
    else
        fail "39. lib/FindText.ahk md5 drift -- expected $FINDTEXT_MD5_EXPECTED got $actual (D-23 forbids local edits)"
    fi
else
    fail "39. lib/FindText.ahk MISSING (D-01 requires v2 branch v9.7+ vendored)"
fi
```

## State of the Art

| Old Approach | Current Approach | When Changed | Impact |
|--------------|------------------|--------------|--------|
| Phase-4 dispatcher cluster covers click/type/wait only | Cluster adds `DispatchImage` for image step; `case "image":` added to `DispatchStep`'s switch | Phase 5 (this phase) | IMG-01..05 deliverable; "wrong click is worse than no click" invariant landed |
| Single-tier failure (worker silent-self-abort, Phase 4 D-17) | Two-tier failure: tray tooltip + queued MsgBox (D-19) | Phase 5 STEP-04 | Operator finally sees "which step failed and why"; no UI framework needed |
| No coordinate-capture affordance | `Ctrl+Shift+NumpadDot` capture hotkey + MsgBox surface (ACT-02) | Phase 5 GA-3 | Operator can pin click coords without owning a separate UI tool |
| 1 vendored library (`lib/cJson.ahk`) | 2 vendored libraries (cJson + FindText) | Phase 5 D-23 | Single-exe constraint preserved; check 38 enforces |
| FindText absent | FindText.ahk v9.7+ vendored verbatim with md5 freeze | Phase 5 D-23 + Plan 05-01 | Pure-AHK image matching; no DLL; Ahk2Exe-safe |

**Deprecated/outdated:**
- The "no failure UI beyond startup MsgBox" Phase-4 D-17 stance — Phase 5
  STEP-04 supersedes for image-step failures specifically; other step types
  (click/type/wait) retain Phase-4 D-17 silent-self-abort because their
  failure modes are structurally rare (load-validated).
- The Phase-4 "static-green-as-gate" temptation — Phase 5 inherits the
  human_needed model verbatim (operator SC-9 a-f IS the phase gate).

## Assumptions Log

| # | Claim | Section | Risk if Wrong |
|---|-------|---------|---------------|
| A1 | The exact canonical-v2-branch FindText.ahk single-file URL + version tag are picked at Plan 05-01 Task 1 vendoring time | §Standard Stack FindText row, D-01 / D-23 | LOW — the canonical feiyue v2 branch is community-stable; multiple acceptable forks (Ixiko mirror, alexmk92 v2, Descolada FindTextDpi if v9.7+ functional spec met). Plan 05-01 fixes the choice; check 39 md5 freezes it. Re-vendor risk is bounded to a re-run of Plan 05-01. **[ASSUMED]** |
| A2 | FindText v9.7+ completes a 100×100-px template search against a 1920×1080 region in 100-300 ms on a Pentium-class LTSB CPU baseline | §Architecture Patterns Pattern 2 edge cases; D-11 budget | MEDIUM — CLAUDE.md "per-trigger image-click that takes 100-300 ms is perfectly acceptable for QA macro use" is the source; FindText community discussion corroborates the ~300 ms upper bound for typical QA-template sizes. A pathological 1+ s FindText call (huge screen, tiny low-contrast template) would violate D-18 ≤50 ms panic latency by FindText's own duration — operator-protocol SC-9e is the regression detector. If observed, mitigation is a smaller region (D-10) or a smaller template. **[ASSUMED]** |
| A3 | FindText v9.7+ DOES NOT expose a numeric per-hit similarity score, so the D-20 payload's "Best score" / "Runner-up" fields are not literally populated (replaced with match count + spatial-distance proxy) | §Common Pitfalls Pitfall 2; D-20 | MEDIUM — verified via community discussion + multiple fork source-code peeks (§Sources). If a chosen fork DOES expose a score, the payload extends backward-compat. The D-03 ambiguity guard already uses count-and-distance, not a numeric score, so this is a payload-text concern only. **[ASSUMED, but corroborated by multiple sources]** |
| A4 | cJson 2.1.0 Dist decodes JSON null as a sentinel that compares as NOT-a-Map and NOT-a-String (e.g. an `Object` reference). The validator `step["region"] is Map` short-circuits cleanly; the worker treats absent / empty / null identically (full virtual desktop) | §Code Examples Example 5 region branch; D-12 | LOW — Phase 4 A3 already corroborated cJson type-mapping. JSON null in cJson is documented in the library README; the validator's defensive `is Map` check is correct regardless of the exact null-sentinel shape. **[ASSUMED]** |
| A5 | AHK v2 `A_IconTip := "..."` change is standard-user-permitted on a locked-down Win10 1607 LTSB target with no admin / no UAC | §Standard Stack A_IconTip row, D-19 Tier 1 | LOW — AHK tray-icon ownership is in-process; no OS permissions are required to change a process's own tray-icon tooltip. CLAUDE.md "Recommended Stack" rows for tray API all assume standard-user. Operator SC-9b/c/e directly verifies the tooltip change on the LTSB target. **[ASSUMED]** |
| A6 | `Ctrl+Shift+NumpadDot` does NOT collide with any LTSB-default global hotkey (Windows + corporate IT image) | §Decisions D-13 / §Pitfalls (implicit) | LOW — numpad cluster + Ctrl+Shift modifiers is the established "background-utility key pool" (Phase 2 numpad triggers + Phase 2.1 general triggers occupy modifier+key combos; capture-key combo is selected to avoid both). If a corporate IT image binds Ctrl+Shift+NumpadDot for something, SC-9f catches it — operator picks a different capture-key (Claude's discretion at Phase 6 step-builder UI).  **[ASSUMED]** |
| A7 | The Phase-4 `WorkerTick` for-loop tracks step index implicitly (via for-step iteration); Phase 5 either adds a local `idx` counter inside the for-loop body OR passes `A_Index` through `DispatchStep` to `DispatchImage` for the failure payload | §Architecture Patterns Cluster B note on `state_step_index_TBD` | LOW — purely a planner-pick at Plan 05-02; both options preserve D-24 envelope byte-stability (the change is INSIDE the loop body, not the try/finally envelope). **[ASSUMED]** |

**Total `[ASSUMED]` claims:** 7. A1/A4/A5/A6/A7 are LOW-risk and bounded by
operator SC-9 a-f. A2/A3 are MEDIUM but have fallback paths documented
(smaller region / different fork). All are surfaced for the planner +
discuss-phase to confirm before Plan 05-02 locks anything.

## Open Questions (RESOLVED with Recommendation)

1. **Should the FindText template loader be `PicLib(path)` or `LoadPic(path)`
   or a different name in the chosen v2 fork?**
   - What we know: feiyue canonical v9.7 release exposes `PicLib(...)` as a
     static method on the FindText class — but multiple forks differ.
   - What's unclear: the exact vendored choice not made yet (Plan 05-01 Task 1).
   - **Recommendation:** Plan 05-01 reads the candidate v2 fork's source,
     identifies the public template-loading entry point, and Plan 05-02
     anchors `DispatchImage` to that exact name. Static check 40 anchors to
     `DispatchImage` + `case "image":` — NOT to the FindText loader name —
     so a planner-pick change does NOT require check-foundation.sh edits.

2. **Should `State.AbortByPanic` be a NEW boolean field on `State`, OR is
   "infer panic from `State.Abort` already-true at function entry"
   sufficient?**
   - What we know: D-19 explicit: "Tier 2 is DEFERRED if `State.Abort` was
     set by panic." D-24 forbids new State fields in v1.
   - What's unclear: how to discriminate worker-self-abort (image failure)
     from panic-driven abort if no new State field is allowed.
   - **Recommendation:** Discriminate at function-entry. `DispatchImage`
     reads `was_aborted := State.Abort` at the top; on failure, calls
     `ReportStepFailure(..., was_aborted)`; the helper skips Tier 2 if
     `was_aborted` is true (panic already set it). This honors D-24 (no new
     State fields) and D-19 (suppress MsgBox during panic). Planner locks
     at Plan 05-02.

3. **Should the failure payload's `region` field show the operator-supplied
   shape or the resolved-to-numeric `x1/y1/x2/y2` shape FindText was called
   with?**
   - What we know: D-20 says "Region: <full-desktop | {x,y,w,h}>".
   - What's unclear: operator-supplied `{x,y,w,h}` vs FindText-call
     `{x1,y1,x2,y2}` (the former is the authoring shape; the latter is the
     "what was actually searched" shape).
   - **Recommendation:** Operator-supplied shape `{x,y,w,h}` — closer to
     what the operator typed; debuggable by eye against the config file.
     The `full-desktop` literal reports the absent / null case.

4. **Should the capture handler MsgBox have an OK button, or auto-dismiss
   after N ms?**
   - What we know: D-14 says "Operator hand-copies into config."
   - What's unclear: auto-dismiss adds complexity; OK is simplest.
   - **Recommendation:** Plain OK button (modal). Operator dismisses
     manually; auto-dismiss complicates a Phase-6 step-builder upgrade
     that will eventually replace the MsgBox with a write-to-config flow.

## Environment Availability

| Dependency | Required By | Available | Version | Fallback |
|------------|------------|-----------|---------|----------|
| AutoHotkey v2 runtime | Building/running WinMouse.exe on LTSB target | ✗ (dev box is Linux) | — | Operator builds on Windows build-box per `docs/PHASE2-TEST-PROTOCOL.md` Build section; Linux side ships source + checks only |
| Bash + standard POSIX tools (`grep`, `awk`, `sed`, `md5sum`, `curl`) | `scripts/check-foundation.sh` static gate + Plan 05-01 vendoring | ✓ | bash 5+ | — |
| Wine | Hypothetical AHK-on-Linux validation | ✗ | — | Not viable per "Linux dev box: NO AHK, NO Wine"; static gate + operator protocol substitutes |
| Windows 10 Enterprise 2016 LTSB (build 14393) | Operator SC-9 a-f behavioral truth | n/a on dev | n/a | Operator runs on real target per PHASE2-TEST-PROTOCOL.md (human_needed model) |
| cJson 2.1.0 Dist `lib/cJson.ahk` | JSON parse (D-12 field types) | ✓ | 2.1.0-git-built | — (vendored Phase 1, check 1 enforces) |
| **FindText.ahk v2 branch ≥ v9.7** | Image template matching (D-01/02/04) | ✗ (not yet vendored; Phase 5 Plan 05-01 vendors it) | TBD at vendor time | NONE — D-01 is a CLAUDE.md mandate; OpenCV alternatives are explicitly rejected. Missing-vendoring is a HARD blocker; Plan 05-01 MUST land before Plan 05-02. |
| Phase-3 `Inject*` primitives | Image-click anchor injection (D-09) | ✓ | In-tree | — (Phase-3 finalize Plan 03-03) |
| Phase-4 dispatcher cluster | Insertion point for `DispatchImage` (D-08) | ✓ | In-tree | — (Phase-4 finalize Plan 04-03) |
| Phase-4 `ValidateStep` switch | Insertion point for `case "image":` (D-12) | ✓ | In-tree | — (Phase-4 finalize Plan 04-03) |

**Missing dependencies with no fallback:**
- FindText.ahk — blocks ALL of Phase 5 source work. Resolved by Plan 05-01
  Task 1 (vendor + provenance header + md5 capture).

**Missing dependencies with fallback:**
- AHK + Wine: missing by design (Linux dev box). Substituted by static
  gate + operator protocol (human_needed). Phase 5 follows the precedent
  verbatim — no new dependency required.

## Validation Architecture

### Test Framework

| Property | Value |
|----------|-------|
| Framework | Static-gate (`scripts/check-foundation.sh`, Bash 5+ + grep/awk/sed/md5sum) + Operator on-target protocol (`docs/PHASE2-TEST-PROTOCOL.md` SC-9 a-f, `human_needed`). There is NO unit/integration test framework — Linux dev box has neither AHK nor Wine, so behavioral truth lives in the operator protocol per Phase 0/1/2/2.1/3/4 precedent. |
| Config file | `scripts/check-foundation.sh` (the static-gate "config" IS the script — 37 checks today, Phase 5 adds 9: checks 38–46) |
| Quick run command | `bash scripts/check-foundation.sh` (~150 ms on the dev box; runs every commit) |
| Full suite command | `bash scripts/check-foundation.sh` + return-of-filled-results-template from operator on the LTSB target per `docs/PHASE2-TEST-PROTOCOL.md` (SC-9 a-f appended) |
| Phase-5 gate | static gate green (checks 1-37+9 PASS) AND operator returns SC-9 a-f filled (human_needed). Static green is explicitly NOT the gate — see Pitfall 8. |

### Phase Requirements → Test Map

| Req ID | Behavior | Test Type | Automated Command | File Exists? |
|--------|----------|-----------|-------------------|--------------|
| ACT-02 | Capture coordinate via on-screen hotkey | static (source-shape: `CaptureCoord` defined + `Hotkey "$^+NumpadDot"` + `MouseGetPos`); behavioral (operator captures + verifies X,Y MsgBox + round-trip via click step) | `bash scripts/check-foundation.sh` (check 42) + operator SC-9f | ⚠ static check needs Wave-0 add (Plan 05-01); operator SC-9f needs Wave-0 prose add (Plan 05-01) |
| IMG-01 | Image step locates PNG + clicks anchor | static (source-shape: `DispatchImage` defined + `case "image":` in `DispatchStep` + `FindText(` call + `InjectMouseMove` + `InjectMouseButton` in `DispatchImage` body); behavioral (operator places template, triggers, observes cursor lands + click) | `bash scripts/check-foundation.sh` (checks 40 + 44) + operator SC-9a | ⚠ static add (Plan 05-01); operator add (Plan 05-01) |
| IMG-02 | Not-found → fail + abort, never best-guess click | static (source-shape: failure path sets `State.Abort := true` + does NOT call `InjectMouseButton` when `!hit`); behavioral (operator triggers with template absent; verifies no click; verifies sequence aborts; verifies failure surface) | `bash scripts/check-foundation.sh` (check 40 sub-check on failure path) + operator SC-9b | ⚠ static add (Plan 05-01); operator add (Plan 05-01) |
| IMG-03 | Per-step tolerance + ambiguity-abort | static (source-shape: `step["tolerance"]` read + passed to FindText; `0.05` literal + runner-up check); behavioral (operator places two identical templates; verifies ambiguous-abort) | `bash scripts/check-foundation.sh` (check 45) + operator SC-9c + SC-9d | ⚠ static add (Plan 05-01); operator add (Plan 05-01) |
| IMG-04 | Optional region restriction | static (source-shape: `step["region"]` Map → x1/y1/x2/y2; validator probes integers + w>0/h>0); behavioral (operator places templates inside + outside region; verifies only in-region matches) | `bash scripts/check-foundation.sh` (check 41 region-field probe) + operator SC-9d | ⚠ static add (Plan 05-01); operator add (Plan 05-01) |
| IMG-05 | wait_ms timeout + panic-responsive + zero/unset = single-shot | static (source-shape: D-16 nested-loop signature with `A_TickCount` + `Sleep(` + `State.Abort` + `break 2`); behavioral (operator triggers with target appearing mid-wait → success; with target absent + panic mid-wait → ≤50 ms abort) | `bash scripts/check-foundation.sh` (check 44) + operator SC-9e | ⚠ static add (Plan 05-01); operator add (Plan 05-01) |
| STEP-04 | Per-step failure surface (tray tooltip + queued MsgBox) | static (source-shape: `A_IconTip :=` + `SetTimer(...,-1)` referenced from a `ReportStepFailure` helper); behavioral (operator triggers a failing image step; observes tray tooltip change + MsgBox with payload) | `bash scripts/check-foundation.sh` (check 43) + operator SC-9b/c (cross-cut: failure surface is asserted IN every failure scenario) | ⚠ static add (Plan 05-01); operator add (Plan 05-01) |
| SC-1 (template-match-and-click; single-shot vs poll) | Covered by IMG-01 + IMG-05 above | (covered above) | (covered above) | (covered above) |
| SC-2 (fail-fast on not-found / timeout) | Covered by IMG-02 + IMG-05 above | (covered above) | (covered above) | (covered above) |
| SC-3 (ambiguity-abort) | Covered by IMG-03 above | (covered above) | (covered above) | (covered above) |
| SC-4 (tolerance + region + per-step failure report) | Covered by IMG-03 + IMG-04 + STEP-04 above | (covered above) | (covered above) | (covered above) |
| SC-5 (capture→inject round-trip on same display at target DPI) | Covered by ACT-02 above | (covered above) | (covered above) | (covered above) |
| SC-6 (wait_ms timeout + zero/unset preserves single-shot + panic responsive) | Covered by IMG-05 above | (covered above) | (covered above) | (covered above) |
| Phase 1/2/2.1/3/4 regression | md5 freeze (1-295), token-clean handlers, "I1" InputLevel, Phase-3 region byte-stable, Phase-4 dispatcher cluster byte-stable | static (re-run checks 17, 25, 27, 28, 29, 30, 31, 32, 33, 34, 35, 36, 37 unchanged + a new Phase-5 byte-stability check that asserts Phase-4 dispatcher helpers `DispatchClick`/`DispatchType`/`DispatchWait`/`MouseBtnName` retain their Plan-04-02 signatures) | `bash scripts/check-foundation.sh` (checks 17/25/27/28/29/30/31-37 unchanged + new check 46 for the Phase-4 dispatcher byte-stable envelope) | check 46 needs Wave-0 add (Plan 05-01) |

### Sampling Rate

- **Per task commit:** `bash scripts/check-foundation.sh` (must exit 0;
  Plan 05-01 substrate accepts checks 38-46 as `p5_red` until Plan 05-02
  lands; Plan 05-03 finalizes 38-46 to MUST-PASS)
- **Per wave merge:** `bash scripts/check-foundation.sh` (must exit 0 with
  PASS-count growing — `fails=0`, `expected_red=0` finalized after Plan
  05-03)
- **Phase gate:** static gate green PLUS operator SC-9 a-f filled results
  template returned (human_needed; static green is NOT the gate).

### Wave 0 Gaps

- [ ] `scripts/check-foundation.sh` checks 38-46 (Plan 05-01 substrate adds
      them as EXPECTED-RED via `p5_red`, Plan 05-03 finalize flips to
      `fail()` + REMOVES the `p5_red` mechanism — mirrors Plan-02-01 /
      02.1-01 / 03-01 / 04-01 substrate → Plan-02-03 / 02.1-03 / 03-03 /
      04-03 finalize precedent). Suggested coverage (each anchored to
      EXECUTABLE AHK lines, never prose) — see D-21 verbatim:
      - check 38: `#Include` count is 2 (cJson + FindText); both paths
        anchored to `lib/cJson.ahk` and `lib/FindText.ahk` respectively.
        Pattern: grep `^#Include` count == 2 + grep each path literal.
        Precedent: existing check 30 inc_count assertion.
      - check 39: `lib/FindText.ahk` exists + md5 freeze. Pattern: file
        existence test + md5sum compare. Precedent: existing check 1
        cJson 2.1.0 version freeze + check 25 Phase-1 md5 freeze.
      - check 40: `DispatchImage` defined + `case "image":` in
        `DispatchStep`. Pattern: grep `^DispatchImage(` AND awk-extract
        DispatchStep body, assert `case "image":` arm present.
        Precedent: check 31 `DispatchStep( switches on step["type"]`.
      - check 41: `ValidateStep` has the `image`-type field probes.
        Pattern: awk-extract `ValidateStep` body, assert `case "image":`
        arm present + `ValidateImageFields(` call (or inline probes for
        `path`/`tolerance`/`region`/`wait_ms`/`anchor`). Precedent:
        check 36 `ValidateStep` defined + reachable from RegisterTriggers.
      - check 42: capture-key handler `CaptureCoord` defined +
        registered via `Hotkey()` with `"I1"`. Pattern: grep
        `^CaptureCoord(` AND grep `Hotkey "\$\^\+NumpadDot"` AND
        `Hotkey "\$\^\+NumpadDel"` (dual-family) AND `"I1"` on both
        lines. Precedent: check 27 per-hotkey "I1" InputLevel +
        Phase-2 dual-family registration shape.
      - check 43: tray tooltip change site exists. Pattern: grep
        `A_IconTip :=` AND grep `^ReportStepFailure(` (or inline).
        Precedent: shape-existence check pattern (analogous to check 4
        cJson #Include shape).
      - check 44: `DispatchImage` wait-loop has `A_TickCount`, `Sleep(`,
        `if (State.Abort)`, `break 2`, AND a `FindText(` call —
        the D-16 chunked-poll signature. Pattern: awk-extract
        `DispatchImage` body, assert all 5 tokens present. Precedent:
        check 34 D-05 chunked-wait signature (4 tokens) extended with
        `break 2` for the nested-loop case.
      - check 45: `DispatchImage` body contains the `0.05` ambiguity
        margin literal AND a runner-up check structure (e.g.
        `ok.Length >= 2` OR a hit-array length comparison). Pattern:
        grep within awk-extracted DispatchImage body. Precedent:
        check 32 D-08 two-call literal-token anchor.
      - check 46: byte-stable Phase-4 dispatcher cluster envelope.
        Pattern: assert `DispatchClick`/`DispatchWait`/`MouseBtnName`
        function bodies retain their Plan-04-02 signatures (sanitize-
        and-grep their bodies for the locked tokens from Plan 04-02 —
        `InjectMouseMove(step["x"]...)` for DispatchClick, `A_TickCount`
        + `Sleep(remaining` for DispatchWait, the ternary shape for
        `MouseBtnName`). Precedent: check 37 WorkerTick envelope
        byte-stable token enumeration.
      Discretion on exact check numbers + the existential / md5 /
      token-shape pattern per check (mirrors Plan-02-01 / 02.1-01 /
      03-01 / 04-01).
- [ ] `docs/PHASE2-TEST-PROTOCOL.md` SC-9 a-f sections + an additional
      RESULTS TEMPLATE block appended to the END of the existing
      template (Plan 03-01 / 04-01 "extend in place" precedent — see
      `docs/PHASE2-TEST-PROTOCOL.md:539-696` for the SC-8 in-place
      append shape used by Phase 4, and lines 853-887 for the SC-8 a-d
      RESULTS TEMPLATE block). SC-1..SC-8 prose remains byte-stable
      (diff-confirm). SC-9 scenarios verbatim from D-22:
      - SC-9a (IMG-01 happy path)
      - SC-9b (IMG-02 not-found + tooltip + MsgBox + sequence aborts +
        no best-guess click)
      - SC-9c (IMG-03 ambiguity → abort)
      - SC-9d (IMG-03 + IMG-04 tolerance + region)
      - SC-9e (IMG-05 wait-for-appearance + panic mid-wait, ≤50 ms)
      - SC-9f (ACT-02 capture round-trip)
- [ ] `lib/FindText.ahk` vendored (Plan 05-01 Task 1) — single file,
      provenance header (Pattern 5), md5 captured for check 39.
- [ ] No new test files. No new framework install. Phase 5 uses the
      existing Bash gate + the existing operator protocol document.

## Security Domain

| ASVS Category | Applies | Standard Control |
|---------------|---------|-----------------|
| V2 Authentication | no | WinMouse is a single-user portable utility; no authentication surface |
| V3 Session Management | no | No sessions |
| V4 Access Control | partial — UIPI is a permanent product boundary (PROJECT.md Constraints) | Documented architectural constraint, not a Phase-5 control point — image-click cannot drive elevated/admin windows as a standard user. SC-9 operator protocol notes this (operator instructed not to test against an admin-elevated app under test). |
| V5 Input Validation | yes | Step-shape load-time validation extends Phase-4 D-16 (`ValidateStep` + new `ValidateImageFields`): every `image`-type step entry probed by D-12 field rules before Hotkey registration. Rejected via `throw ValueError` + existing `bad .=` aggregation + line-723 MsgBox. Untrusted-input philosophy: corrupt-preserve (WR-02) extends to image-step fields. **`path` field IS untrusted — operator-authored. `FileExist(resolved_path)` at load time is the existence probe; FindText itself parses the PNG at dispatch time (if the PNG is malformed, FindText surfaces an error which becomes `reason: not_a_valid_image` in the failure payload).** |
| V6 Cryptography | no | No crypto in Phase 5 |
| V7 Error Handling | yes | Two-tier failure surface (D-19): tray tooltip (immediate, non-blocking) + queued MsgBox (off-hook). Worker-self-abort path via `State.Abort := true` reuses Phase 4 D-17 pattern; the existing `finally` runs cleanup. Tier 2 MsgBox suppressed when `State.Abort` was set by panic — operator-intentional disarm wins. |
| V8 Data Protection | no | No PII; configuration is operator-local hand-edited JSON. Template PNG files are operator-supplied screen captures — same trust class as the config. |
| V12 File Resources | yes | `winmouse.config.json` AND template PNG paths are `A_ScriptDir`-anchored when relative (D-07); absolute paths used as-is. **`FileExist(resolved_path)` is the only file-system probe Phase 5 introduces**; the resolved path is included verbatim in the failure-rejection diagnostic so operator can see where WinMouse looked. NO traversal sanitization beyond what AHK `FileExist` does natively — the operator who hand-edited the config has full file-system reach as the running standard user. (Same trust model as the corresponding Phase-1 `winmouse.config.json` path resolution: WR-02 corrupt-preserve.) |
| V14 Configuration | yes | Single-file portable exe; no installer; no admin (CLAUDE.md mandate). Build pipeline (`build.bat`) byte-unchanged Phase 5 (check 38 forbids new build.bat tokens implicitly; the existing check 30 forbids Phase-3 tokens, Phase 5 inherits the same discipline). ONE new `#Include` (FindText), no others (check 38). |

### Known Threat Patterns for AHK v2 image-click utility

| Pattern | STRIDE | Standard Mitigation |
|---------|--------|---------------------|
| Hand-edited `winmouse.config.json` containing a malformed image step (e.g. `{"type":"image","path":"foo.png","tolerance":"high"}` with `tolerance` as string not number) | Tampering | Load-time validator (D-12) rejects via `step["tolerance"] is Float \|\| step["tolerance"] is Integer` probe; binding skipped; diagnostic in aggregated MsgBox |
| Hand-edited config with a path-traversal `"path": "..\\..\\..\\Windows\\System32\\evil.png"` | Tampering / Information Disclosure | No traversal sanitization — the operator already has full file-system reach as the running standard user (V12 trust class). `FileExist(resolved)` either succeeds (file exists; FindText loads it) or fails (rejected at load time with the resolved path in the diagnostic so operator sees what they wrote). Phase 5 does NOT introduce a new file-system attack surface beyond what hand-editing the config already gives. |
| Hand-edited config with a non-existent template path | Tampering (silent failure) | D-07 + D-12: `FileExist(resolved)` at load time → rejected at registration → diagnostic in aggregated MsgBox naming the resolved absolute path. Binding never registers as a hotkey. |
| Hand-edited config with a malformed PNG file (FindText parser failure) | Tampering | FindText runtime parse failure surfaces via the same D-19/20 failure-report path with `reason: not_a_valid_image`. Sequence aborts (no best-guess click). |
| Trigger fires while the focused app under test is a higher-integrity (admin) process — `InjectMouseButton` returns success but click does not arrive | Repudiation | Permanent UIPI architectural boundary (PROJECT.md Constraints, docs/PHASE0-FINDINGS.md). Phase 5 inherits unchanged. Operator awareness via documentation. |
| Self-injection feedback loop on capture key — capture's MsgBox dismiss key fires another trigger | Spoofing | Phase-3 per-hotkey `"I1"` InputLevel sentinel inherited verbatim on the capture-key registration (D-13). MsgBox dismiss is keyboard input but injected events skip the hook entirely. |
| Stuck modifier after a panic mid-`DispatchImage` (e.g. between `InjectMouseMove` and `InjectMouseButton`) | Denial of Service (operator productivity) | Phase-3 `ReleaseHeldModifiers()` + `State.HeldMods` counter map already handle. Phase 5 inherits via the unchanged `WorkerTick` `finally` (D-24 + D-25). Image-click is one `InjectMouseMove` + one `InjectMouseButton` — neither is a chord so `State.HeldMods` is unmodified by image dispatch; a panic mid-image cleanly returns. |
| Ambiguity (two visually-identical templates on screen) → wrong-click | Tampering | D-03 ambiguity-margin guard: ≥2 hits + runner-up within 0.05 → treated as `not-confidently-found` → fail-abort path. Operator SC-9c verifies on target. |
| Capture-key MsgBox blocking the worker mid-sequence (race) | Denial of Service / Confusion | D-28: capture is a no-op while `State.Running` is true. Pitfall 4 documents. |
| Queued failure MsgBox racing a fresh panic press | Confusion / DoS | D-19 Tier 2 suppression on panic-set `State.Abort` (Open Question 2 recommendation). Pitfall 5 documents. |

## Sources

### Primary (HIGH confidence)

- **`src/WinMouse.ahk` lines 1-1197** — read in full this session: Phase-1
  region (1-295, byte-frozen md5 `9268f2bf...`), Phase-2 `State`/
  `RegisterTriggers`/`TriggerHandler`/`PanicHandler`/`WorkerTick`/`Watchdog`
  (lines 336-920), Phase-4 dispatcher cluster (lines 922-1016) incl.
  `DispatchStep` (965), `DispatchClick` (973), `DispatchWait` (986),
  `MouseBtnName` (1013), Phase-4 `ValidateStep`/`ValidateClickFields` (565-614),
  Phase-3 region (lines 1018-1197) incl. `InjectMouseMove` (1129),
  `InjectMouseButton` (1170), `ReleaseHeldModifiers` (1188). The single
  source of truth for Phase 5's insertion points. **[VERIFIED via Read this
  session]**
- **`scripts/check-foundation.sh`** — read this session: finalize discipline
  at lines 27-43 + 56-93 (Phase 1/2/2.1/3/4 wave-deferral all finalized);
  check 17 + 25 + 27 + 28 + 29 + 30 + 31-37 source-of-truth for the
  wave-deferral pattern, byte-stable handler / md5 / dispatcher cluster
  guards. The check 39 md5 freeze pattern (D-21/23) mirrors check 1 cJson
  version pin (lines 123-132). **[VERIFIED via Read this session]**
- **`docs/PHASE2-TEST-PROTOCOL.md`** — read this session: SC-7 a-e section
  (lines 323-516) + SC-8 a-d section (lines 539-696) as the "extend in
  place" precedent template for SC-9 a-f; RESULTS TEMPLATE section
  (lines 726-887) as the append shape for the SC-9 a-f results
  block. **[VERIFIED via Read this session]**
- **`lib/cJson.ahk`** — header read this session (lines 1-60):
  provenance header pattern that `lib/FindText.ahk` mirrors verbatim
  (Pattern 5). 2.1.0 version pin, NOT the Src+MCL build, single-file
  Ahk2Exe-safe vendoring. **[VERIFIED via Read this session]**
- **`.planning/phases/04-sequence-engine/04-RESEARCH.md`** —
  precedent shape for the RESEARCH.md structure (User Constraints,
  Phase Requirements, Validation Architecture, Security Domain
  sections). Pitfalls 1, 3, 4 inherited verbatim. **[VERIFIED via
  Read this session]**
- **`CLAUDE.md`** — read top-to-bottom this session: Image-Matching
  Approach section verbatim (FindText mandate, OpenCV prohibition,
  tight tolerance rationale, ambiguity guard); Recommended Stack
  table (FindText.ahk row + supporting tools); What NOT to Use
  table (OpenCV bundled DLL prohibition); Win32 API Strategy table
  (DPI awareness pinning). **[VERIFIED]**
- **`.planning/phases/05-image-click-capture/05-CONTEXT.md`** — 28
  locked decisions D-01..D-28 read verbatim this session. Source of
  truth for the User Constraints section above. **[VERIFIED]**

### Secondary (MEDIUM confidence)

- **Phase 1 / 2 / 2.1 / 3 / 4 CONTEXTs** read this session:
  01-CONTEXT.md (config envelope + A_ScriptDir + lazy write +
  corrupt-preserve), 02-CONTEXT.md (hook discipline, single-flight,
  worker contract, dual-family numpad registration), 02.1-CONTEXT.md
  (`RegisterTriggers` per-binding aggregation, additive discipline),
  03-CONTEXT.md (Inject* chokepoints + `"I1"` sentinel + CoordMode
  "Mouse","Screen"), 04-CONTEXT.md (dispatcher cluster + ValidateStep
  + WorkerTick envelope). All consistent with the source-of-truth file
  reads.
- **AHK v2 docs (via WebSearch quoting):** `A_IconTip` built-in
  variable assignment (standard user); `SetTimer(callback, -1)`
  one-shot off-thread idiom; `break N` numeric label for nested-loop
  exit (https://www.autohotkey.com/docs/v2/lib/Break.htm); `MouseGetPos`
  semantics under `CoordMode "Mouse"`; AHK v2 `is` operator vs Is*
  functions (Pitfall 3 inherited verbatim). **[VERIFIED via WebSearch
  this session]**
- **MS Learn — SendInput function** (Remarks): cited in Phase 4
  RESEARCH; image-click inherits the intra-call atomicity guarantee
  for `InjectMouseMove` + `InjectMouseButton`. **[VERIFIED via
  04-RESEARCH.md citation]**

### Tertiary (LOW confidence — verified at vendor time)

- **FindText v9.7 API surface** — community library, signature
  varies across forks. Canonical feiyue v2 branch ≥ v9.7 selected at
  Plan 05-01 Task 1 vendoring time. Public signature per the canonical
  release: `FindText(&OutputX, &OutputY, x1, y1, x2, y2, err1, err0,
  text, ScreenShot, FindAll, JoinText, offsetX, offsetY, dir, zoomW,
  zoomH)`; returns `0` (no match) / single match object (`FindAll=0`)
  / Array of match objects (`FindAll=1`). Each match: `{1:X, 2:Y,
  3:W, 4:H, x:CenterX, y:CenterY, id:CommentText}`. NO per-hit
  similarity score field. Dilation algorithm enabled by passing a
  negative tolerance to err0 (or err1). **Confidence MEDIUM-leaning
  but flagged LOW out of conservatism — Plan 05-02 confirms exact
  signature against the vendored file. Sources: autohotkey.com
  community thread t=116471 (feiyue v2 thread; v9.7 release 2024-06-18);
  multiple fork repositories (Ixiko mirror, alexmk92 v2, vadash usage,
  Descolada FindTextDpi); release notes mention v10.2 latest as of
  2026-02-22. CLAUDE.md "≥ v9.7" criterion is met by any of these.**
  - autohotkey.com/boards/viewtopic.php?t=116471 (v2 FindText thread)
  - github.com/Ixiko/AHK-libs-and-classes-collection (Ixiko mirror)
  - github.com/alexmk92/FindText-v2 (alpha v2 fork, MIT)
  - autohotkey.com/boards/viewtopic.php?t=17834 (long-running canonical
    v1+v2 discussion thread)
  - autohotkey.com/boards/viewtopic.php?t=102806 (tutorial)
  - autohotkey.com/boards/viewtopic.php?t=132004 ("Was FindText written for AHK v2?")
  - autohotkey.com/boards/viewtopic.php?t=127117 ("FindText Matches Variable")

## Metadata

**Confidence breakdown:**
- Standard stack: HIGH — every required AHK v2 built-in
  (`A_IconTip`, `SetTimer(-1)`, `MouseGetPos`, `Hotkey()` with `"I1"`,
  `break 2`, `is Float || is Integer`) is verified against current
  AHK v2 docs + corroborated by existing source patterns in
  `src/WinMouse.ahk`. MEDIUM on the FindText library specifically
  (community library, signature varies across forks; locked at
  Plan 05-01 Task 1 vendoring time + check 39 md5 freeze).
- Architecture: HIGH — five patterns (one-shot SetTimer MsgBox,
  nested-loop `break 2`, dual-family Hotkey, worker-self-abort,
  vendored single-file library) all have explicit code-level
  grounding either in current source (Patterns 3/4/5) or in AHK v2
  docs (Patterns 1/2). The `DispatchImage` insertion shape is laid
  out verbatim in 05-CONTEXT.md Specifics.
- Pitfalls: HIGH for the 6 pitfalls inherited from prior phases
  (IsInteger-vs-is, byte-stable envelopes, hook handler hygiene,
  static-green-as-gate); MEDIUM for the 2 Phase-5-specific pitfalls
  (FindText API drift, no-score-field-on-hits) which depend on the
  vendored-fork choice — Plan 05-02 confirms.
- Validation Architecture: HIGH for static gate (`p5_red` substrate
  → finalize is the FIFTH repetition of the Plan 02-01 / 02.1-01 /
  03-01 / 04-01 → Plan 02-03 / 02.1-03 / 03-03 / 04-03 cycle, all
  shipped); HIGH for operator protocol (SC-9 a-f is a direct
  extension of the SC-7 a-e + SC-8 a-d in-place precedent in
  `docs/PHASE2-TEST-PROTOCOL.md`). human_needed model unchanged
  from Phase 0/1/2/2.1/3/4.
- Open Questions: MEDIUM — four planner-decision-level choices
  (FindText loader name, AbortByPanic discriminator, region payload
  shape, capture MsgBox dismiss) all have recommended resolutions
  the planner can adopt in Plan 05-02 without further user
  clarification. Plan 05-02 reads the vendored `lib/FindText.ahk`
  source to confirm the loader-name question.

**Research date:** 2026-05-21

**Valid until:** 2026-06-21 (30 days — AHK v2 + cJson are stable;
Phase 5 internal to a locked architecture; FindText v9.7+ has been
stable since 2024-06-18). Re-research only if FindText ships a major
breaking change (the v9 → v10 transition was non-breaking per
community discussion) or if a chosen fork is deprecated.
