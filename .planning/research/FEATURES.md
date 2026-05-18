# Feature Research

**Domain:** Portable Windows background hotkey-macro / input-automation tool for QA / software-testing
**Researched:** 2026-05-18
**Confidence:** MEDIUM-HIGH (competitor behavior verified via official docs + community forums; complexity/dependency mapping is reasoned analysis)

## Scope Guardrail

This research respects the explicit Out-of-Scope list in PROJECT.md. The following are
**confirmed v1 anti-features by project decision** and are NOT recommended for v1 even
though competitors have them: live recording, mouse move/drag/scroll steps,
repeat/loop run modes, built-in screen snipper, arm/disarm master toggle,
cross-platform, admin elevation, installer/runtime dependency. They appear in the
Anti-Features section with reinforcing rationale, not as gaps.

## Feature Landscape

### Table Stakes (Users Expect These)

Features users assume exist. Missing these = the product feels broken or untrustworthy
for QA use.

| Feature | Why Expected | Complexity | Notes |
|---------|--------------|------------|-------|
| Global background trigger (fires while another app is focused) | This is the entire point — TinyTask's lack of background operation is its #1 cited limitation; AHK's strength | HIGH | Low-level keyboard hook (WH_KEYBOARD_LL). Already in Active reqs. The hard part is this core, not the UI. |
| Binding list view (see all bindings at a glance) | Every competitor (PMC, Macro Express, FastKeys) shows a list/tree of all macros; users need to know what's bound | LOW | Simple list/grid in popup window. Show trigger combo + name + step count. |
| Add / edit / delete a binding | CRUD on bindings is non-negotiable; without delete/edit the tool is write-once and useless | LOW | Standard form UI. Depends on binding list view + config persistence. |
| Ordered step-sequence editor with row reorder | PMC's editable step list with move-up/move-down is the model users expect from visual macro tools | MEDIUM | List of step rows; add/insert/delete/move-up/move-down. Per-step type-specific fields. The ergonomic core of the app. |
| Step: mouse click (L/R/double) at captured coordinate | Core automation primitive in every tool | LOW-MEDIUM | SendInput mouse event at absolute X,Y. Pair with coordinate capture. |
| Step: type text string | Core primitive; every macro tool has "send text" | LOW | SendInput unicode. Watch fast-typing buffer/timing issues into apps under test. |
| Step: press key / key combo | Core primitive (Enter, Tab, Ctrl+S) | LOW-MEDIUM | Need a key-combo picker UI and correct down/up ordering for modifiers. |
| Step: wait / delay (ms) | Universal — PMC, Macro Express all expose configurable delays; QA sequences need settling time between actions | LOW | Integer ms field. Critical that panic key remains responsive during a wait. |
| On-screen coordinate capture hotkey | Manually typing X,Y is hostile; "point and press key to capture" is the expected affordance (PMC has position picker) | MEDIUM | Global hotkey reads cursor pos, writes into the step being edited. Show captured X,Y. Multi-monitor coords are a known footgun. |
| Image-click step (locate user PNG, click it) | The reliability differentiator for QA; SikuliX/AHK ImageSearch/AutoIt all offer it; expected for "survives layout changes" | HIGH | Template match against a screen capture. Highest-risk feature; see PITFALLS. |
| Fail-immediately on image no-match (no false click) | Project's stated hard requirement: "a wrong click is worse than no click." Differentiates from tools that click last-known position | LOW (given match exists) | Decision already made; abort sequence + surface a clear error. Pure policy on top of image-click. |
| Run sequence exactly once per press | Deterministic QA replay; debouncing repeated key-repeat events is expected behavior | MEDIUM | Must suppress auto-repeat while a key is held and ignore re-trigger while running. |
| Global panic / abort key | Universal safety expectation; AHK, FastKeys, Keyboard Maestro, SimpleKeyClicker all have an emergency stop. Runaway input on a QA box is dangerous | MEDIUM | Must interrupt mid-sequence including during waits and during SendInput. Buffered-input caveat: already-sent input can't be recalled. |
| System tray app + popup window | Background tools live in the tray; expected pattern so it stays out of the way but is reachable | LOW-MEDIUM | Tray icon, context menu (Open / Exit), restore-on-click. |
| Config persists beside .exe, reloads on startup | Portability is core value; PMC's portable mode (INI next to exe) is the proven pattern | LOW-MEDIUM | Sidecar file (JSON or INI) next to exe. Must survive copy-between-machines. Handle missing/corrupt file gracefully. |
| Single portable .exe, no admin, no install | The deployment constraint IS a feature here (locked-down LTSB). TinyTask's 36 KB portability is a selling point | HIGH | Bundled runtime. Drives tech-stack choice more than feature work. |
| Visible "trigger combination" per binding + conflict detection | Users must see what's bound and be warned before two bindings claim the same combo | LOW-MEDIUM | Validate on save: reject/warn duplicate modifier+numpad combos. Cheap, high trust value. |
| NumLock-state robust numpad triggering | Documented AHK footgun: Numpad0/NumpadIns are the same physical key; Shift temporarily disables NumLock. A trigger that only works with NumLock ON feels broken | MEDIUM | Bind on physical scancode where possible, or register both NumLock states. Project already mitigates via mandatory modifier. Must still be correct. |

### Differentiators (Competitive Advantage)

Features that set the product apart for the QA niche. Not strictly required, but high
trust/value and aligned with Core Value ("reliable ... while another app is focused").

| Feature | Value Proposition | Complexity | Notes |
|---------|-------------------|------------|-------|
| Image match-tolerance control (similarity threshold per image step) | SikuliX defaults to 0.7, recommends 0.95 for exactness; exposing a per-step threshold lets QA tune precision vs anti-aliasing/DPI drift without code | MEDIUM | One slider/number 0–1 per image step. Default ~0.8–0.9. Directly improves the headline reliability story. Strong v1 candidate. |
| Clear, specific failure reporting (which step failed and why) | "Image not found, step 4" beats silent abort. QA needs to know why a run aborted to fix the test | LOW-MEDIUM | Toast/log line on abort: step index + reason. Cheap, big differentiator for a QA tool. |
| Per-binding name / label | Raw combo lists are unreadable at scale; naming bindings ("Login flow") is a usability multiplier | LOW | One text field. Trivial, disproportionate UX gain. |
| Search-region restriction for image step (optional ROI) | SikuliX best practice: restrict region to where the match should be → faster + fewer false matches | MEDIUM-HIGH | Optional X,Y,W,H on image step. Improves reliability and speed. Could defer to v1.x if scope tight. |
| Test/dry-run a single binding from the editor | PMC supports step-by-step/selected-row playback; QA wants to verify a sequence before relying on it without alt-tabbing to fire the real hotkey | MEDIUM | "Run now" button in editor. Reuses the execution engine; mainly UX wiring. High value for building confidence. |
| Per-step enable/disable (skip without delete) | Lets testers bisect a failing sequence without destroying it | LOW | Boolean per step, skipped at execution. Cheap debugging aid. |
| Captured-coordinate live preview / re-capture | Confirm the captured point is right (show coords, optional re-capture) reduces "clicked the wrong place" frustration | LOW-MEDIUM | Display value; allow re-trigger of capture. Pairs with coordinate capture table-stake. |
| Self-contained, zero-footprint operation on locked-down LTSB | Most rivals need .NET/Python or an installer; "copy and run on a 2016 LTSB standard-user box" is a genuine market gap | HIGH | This is the moat. It is a constraint realized as a differentiator. |
| Run-in-progress visual indicator (tray icon state) | Knowing a sequence is executing prevents the user from typing into the input stream and reaches for panic confidently | LOW | Swap tray icon / tooltip while running. Low cost, real safety/clarity value. |

### Anti-Features (Commonly Requested, Often Problematic)

Features that seem good but create problems — or are explicitly out of scope per PROJECT.md.

| Feature | Why Requested | Why Problematic | Alternative |
|---------|---------------|-----------------|-------------|
| Live action recording | TinyTask/PMC headline feature; "just record me clicking" | Recordings capture timing/coordinate noise and are non-deterministic — antithetical to QA replay; large UI+capture surface. **PROJECT.md Out of Scope.** | Manual step builder (already the v1 design) — deterministic by construction |
| Mouse move / click-drag / scroll-wheel steps | Power users want full input parity | Each adds capture UI, timing semantics, and reliability edge cases; explodes v1 scope. **PROJECT.md Out of Scope (v2).** | Click + key/text steps cover the QA replay 80%; defer to v2 |
| Repeat-N / loop-until-stopped run modes | Grinding/stress use cases; common in clickers | Loops + a stop condition is a new execution-control subsystem and a runaway-input risk multiplier. **PROJECT.md Out of Scope.** | Run-once per press; user re-presses. Revisit post-validation |
| Built-in screen-region snipper for image steps | Convenience: capture target without leaving the app | Adds an overlay-capture UI and image-save pipeline; reliability of v1 depends on match engine, not capture convenience. **PROJECT.md Out of Scope.** | User supplies PNG (Snipping Tool exists on the OS already) |
| Arm/disarm master toggle | "Disable everything quickly" | A second global-state concept competes with the panic key; ambiguous state ("is it armed?") causes both missed and accidental triggers. **PROJECT.md Out of Scope.** | Panic key only in v1; mandatory modifier already reduces accidental fire |
| Conditional logic / branching / variables (AHK, PMC export) | Power-user automation | Turns a hotkey tool into a scripting environment — massive scope, testing burden, and the deterministic-replay value prop weakens | Keep linear sequences; if logic is needed, that is a different product tier |
| "Click last known location if image not found" fallback | Seems more robust ("at least it does something") | Directly violates the project's reliability mandate — a wrong click corrupts a test run. Worse than failing | Fail-immediately on no-match (already the chosen behavior) |
| Cloud sync / accounts / telemetry | Modern SaaS expectation | Network egress on a locked-down corporate box is a non-starter; privacy + IT-policy risk; contradicts portability | Sidecar config file copied with the exe |
| Scheduling / run-at-time triggers | "Automate unattended" | Different problem domain (task scheduler); unattended input automation is high-risk and out of the hotkey-driven model | Out of scope; OS Task Scheduler exists if ever needed |
| Global hotkeys with no modifier (bare numpad keys) | Fewer keys to press | Clobbers normal numpad typing; the documented Numpad/NumLock ambiguity makes bare numpad triggers fragile | Mandatory per-binding modifier (already the design decision) |

## Feature Dependencies

```
Global background trigger (WH_KEYBOARD_LL hook)
    └──requires──> NumLock-robust numpad handling
    └──enables───> Run-once-per-press (auto-repeat suppression)
    └──enables───> Global panic/abort key (same hook infra)

Binding list view
    └──requires──> Config persistence (load on startup)
    └──requires──> Add/edit/delete binding
                       └──requires──> Step-sequence editor
                                          └──requires──> Step types (click/text/key/wait/image)

Step: mouse click ──requires──> On-screen coordinate capture
                                     └──enhanced-by──> Captured-coordinate preview / re-capture

Step: image-click ──requires──> Template-match engine
                       └──requires──> Fail-immediately-on-no-match policy
                       └──enhanced-by──> Match-tolerance control
                       └──enhanced-by──> Search-region (ROI) restriction
                       └──enhanced-by──> Clear failure reporting

Execution engine (runs a sequence)
    └──required-by──> Test/dry-run from editor
    └──required-by──> Global panic/abort key
    └──interacts-with──> Step: wait (panic must remain responsive during waits)

Visible trigger combination ──requires──> Conflict detection (duplicate combo)
System tray + popup window ──hosts──> all editing UI
                            └──enhanced-by──> run-in-progress tray indicator
```

### Dependency Notes

- **Background trigger is the spine.** The keyboard hook that makes triggers work
  while other apps are focused is the same infrastructure the panic key and
  run-once debouncing depend on. Build and harden it first; everything else is UI.
- **Image-click is a sub-tree, not a leaf.** Template-match engine → fail policy →
  (tolerance, ROI, reporting). Treat the match engine as its own phase; tolerance and
  reporting are cheap add-ons once it exists, ROI is the only optional/deferrable part.
- **Coordinate capture gates the click step's usability.** The click step "works"
  without capture (type X,Y) but is hostile; ship capture together with click.
- **Execution engine is shared.** Both the real hotkey path and the editor dry-run
  call it; panic must be able to interrupt it including mid-wait. Design abort-ability
  into the engine from the start (cooperative cancellation between steps and inside waits).
- **Conflict detection is near-free but depends on the binding model existing.** Add it
  the moment two bindings can exist.

## MVP Definition

### Launch With (v1) — matches PROJECT.md Active requirements

- [ ] Global background trigger: per-binding modifier + numpad key — core value, nothing works without it
- [ ] NumLock-robust numpad handling — without it the trigger "randomly" fails; trust-breaking
- [ ] Run exactly once per press (auto-repeat suppression) — deterministic QA replay
- [ ] Global panic/abort key (interrupts mid-sequence incl. during waits) — safety, non-negotiable for input automation
- [ ] Binding list view + add/edit/delete — the tool is unusable without CRUD
- [ ] Ordered step editor with add/insert/delete/move-up/down — ergonomic core
- [ ] Step: mouse click L/R/double at captured coord — core primitive
- [ ] On-screen coordinate capture hotkey + value display — makes the click step usable
- [ ] Step: type text — core primitive
- [ ] Step: press key/combo — core primitive
- [ ] Step: wait/delay ms (panic-responsive) — sequences need settling time
- [ ] Step: image-click + fail-immediately on no-match — the QA reliability story
- [ ] Per-binding name/label — cheap, large readability win
- [ ] Conflict detection on duplicate combo — cheap trust win
- [ ] System tray + popup window — required hosting pattern
- [ ] Sidecar config persistence (load on startup, graceful on missing/corrupt) — portability core value
- [ ] Single portable no-admin .exe — the deployment constraint/differentiator

### Add After Validation (v1.x)

- [ ] Image match-tolerance control per step — trigger: users report DPI/anti-alias misses; high value, recommend pulling into v1 if engine work allows
- [ ] Clear per-step failure reporting (step index + reason) — trigger: users can't tell why a run aborted; strongly recommend in v1, it is cheap
- [ ] Test/dry-run a binding from the editor — trigger: users alt-tabbing to test; high confidence-building value
- [ ] Per-step enable/disable — trigger: users debugging failing sequences
- [ ] Run-in-progress tray indicator — trigger: users unsure if a run is active
- [ ] Captured-coordinate re-capture in place — trigger: users re-editing wrong coords

### Future Consideration (v2+) — and explicitly deferred per PROJECT.md

- [ ] Search-region (ROI) for image step — defer: optional reliability boost, adds capture UI
- [ ] Mouse move / drag / scroll steps — PROJECT.md Out of Scope (v2)
- [ ] Repeat/loop run modes — PROJECT.md Out of Scope
- [ ] Live recording — PROJECT.md Out of Scope (later version)
- [ ] Built-in snipper — PROJECT.md Out of Scope
- [ ] Arm/disarm toggle — PROJECT.md Out of Scope (panic-only in v1)

### Prioritization Note on Two Borderline Items

`Match-tolerance control` and `clear failure reporting` are categorized as
differentiators / v1.x, but both are **cheap once the image-match engine exists** and
both directly serve the project's stated hard reliability expectation. Recommendation
to downstream requirements definition: **pull both into v1** unless image-match
schedule pressure forces deferral. They are the difference between "it found the image
or it didn't, no idea why" and a tool QA actually trusts.

## Feature Prioritization Matrix

| Feature | User Value | Implementation Cost | Priority |
|---------|------------|---------------------|----------|
| Global background trigger | HIGH | HIGH | P1 |
| NumLock-robust numpad handling | HIGH | MEDIUM | P1 |
| Run-once-per-press | HIGH | MEDIUM | P1 |
| Global panic/abort | HIGH | MEDIUM | P1 |
| Binding list + CRUD | HIGH | LOW | P1 |
| Ordered step editor (reorder) | HIGH | MEDIUM | P1 |
| Step: click @ captured coord | HIGH | LOW-MEDIUM | P1 |
| Coordinate capture hotkey | HIGH | MEDIUM | P1 |
| Step: type text | HIGH | LOW | P1 |
| Step: key/combo | HIGH | LOW-MEDIUM | P1 |
| Step: wait (panic-responsive) | HIGH | LOW | P1 |
| Step: image-click | HIGH | HIGH | P1 |
| Fail-immediately on no-match | HIGH | LOW | P1 |
| Conflict detection | MEDIUM | LOW | P1 |
| Per-binding name | MEDIUM | LOW | P1 |
| System tray + popup | HIGH | LOW-MEDIUM | P1 |
| Sidecar config persistence | HIGH | LOW-MEDIUM | P1 |
| Portable no-admin .exe | HIGH | HIGH | P1 |
| Match-tolerance control | HIGH | MEDIUM | P1/P2 (recommend P1) |
| Clear failure reporting | HIGH | LOW-MEDIUM | P1/P2 (recommend P1) |
| Test/dry-run from editor | MEDIUM-HIGH | MEDIUM | P2 |
| Per-step enable/disable | MEDIUM | LOW | P2 |
| Run-in-progress indicator | MEDIUM | LOW | P2 |
| Search-region (ROI) | MEDIUM | MEDIUM-HIGH | P3 |

**Priority key:** P1 = must have for launch · P2 = should have, add when possible · P3 = future

## Competitor Feature Analysis

| Feature | AutoHotkey / AutoIt | Pulover's Macro Creator | TinyTask | SikuliX | Our Approach |
|---------|---------------------|-------------------------|----------|---------|--------------|
| Background trigger while other app focused | Yes (low-level hooks) | Yes (via AHK) | No (key limitation) | N/A (script-driven) | Yes — core requirement |
| Sequence authoring | Script (code) | Visual editable step list + record | Record only | Script | Visual manual step builder (deterministic, no record) |
| Step reorder | Code edit | Move up/down rows | No | Code edit | Move up/down rows |
| Coordinate capture | Window Spy tool | Position picker | Implicit via record | Region/pattern picker | On-screen capture hotkey |
| Image match | ImageSearch / opencv UDF | Via AHK ImageSearch | No | Core (similarity 0–1, default 0.7) | Template match, per-step tolerance, fail-on-miss |
| On no-match behavior | Configurable / error | Configurable | N/A | Returns FindFailed (configurable) | Fail-immediately, abort run (strict by design) |
| Panic / abort | DIY hotkey | Stop hotkey | Stop key | Ctrl-Alt-Shift-C abort | Dedicated global panic key, mid-wait responsive |
| NumLock handling | Manual (known footgun) | Inherits AHK | N/A | N/A | Mandatory modifier + scancode/dual-state binding |
| Loops / branching | Yes (full scripting) | Yes | No | Yes | Out of scope (linear, run-once) |
| Recording | No | Yes | Yes | No | Out of scope (deterministic builder only) |
| Portability / footprint | Compile to exe; v2 runtime | AHK-based, portable INI mode | 36 KB, fully portable | JVM + OpenCV, heavy | Single no-admin exe, sidecar config (LTSB target) |
| Config storage | .ahk script | INI next to exe (portable mode) | .rec file | Python/script | Single sidecar JSON/INI beside exe |

**Read of the field:** TinyTask wins on portability but cannot run in the background;
AHK/AutoIt win on power but require scripting and are overkill/over-scope; PMC is the
closest UX model (visual editable step list) but is record-centric and AHK-dependent;
SikuliX owns image matching but is a heavy JVM/OpenCV stack unsuitable for a
locked-down LTSB box. **The unoccupied niche: a tiny, no-install, no-admin, background
hotkey runner with deterministic manual sequences and trustworthy image-click for QA.**
That gap is precisely this project's Core Value.

## Sources

- [TinyTask alternatives & macro tool comparisons](https://thetinytask.com/tinytask-alternatives/), [AutoHotkey vs TinyTask](https://thetinytask.com/autohotkey-vs-tinytask/), [Best free automation tools 2026](https://thetinytask.com/best-free-automation-tools-windows/) — MEDIUM confidence (review site, corroborated across pages)
- [SaaSHub: AHK vs Pulover's Macro Creator](https://www.saashub.com/compare-autohotkey-vs-pulover-s-macro-creator), [PMC vs TinyTask](https://www.saashub.com/compare-pulover-s-macro-creator-vs-tinytask) — MEDIUM
- [Pulover's Macro Creator official docs — Main Window](https://www.macrocreator.com/docs/Main.html), [Settings/portable INI](https://www.macrocreator.com/docs/Settings.html), [GitHub docs](https://github.com/Pulover/PuloversMacroCreator/blob/master/Documentation/Main.md) — HIGH (official)
- [SikuliX Pattern docs (similarity 0–1, default 0.7, exact 0.99)](https://sikulix-2014.readthedocs.io/en/latest/pattern.html), [Match docs](https://sikulix-2014.readthedocs.io/en/latest/match.html) — HIGH (official)
- [SikuliX similarity best-practices Q&A (0.95 practical, <0.8 not useful)](https://answers.launchpad.net/sikuli/+question/256236) — MEDIUM (maintainer answers)
- [AutoHotkey ImageSearch docs](https://documentation.help/AutoHotKey-Functions/ImageSearch.htm), [DPI scaling v1](https://www.autohotkey.com/docs/v1/misc/DPIScaling.htm), [ImageSearch + DPI/scaling threads](https://www.autohotkey.com/boards/viewtopic.php?t=121040) — HIGH/MEDIUM
- [AHK Numpad0 vs NumpadIns / NumLock hotkey threads](https://www.autohotkey.com/boards/viewtopic.php?t=23993), [numpad keys when numlock off](https://www.autohotkey.com/boards/viewtopic.php?t=74021) — MEDIUM (community, consistent)
- [AHK panic/emergency-stop threads](https://www.autohotkey.com/board/topic/48908-how-do-i-stop-a-runaway-script-panic-button/), [Keyboard Maestro kill-switch](https://forum.keyboardmaestro.com/t/cancel-kill-all-running-macros/24930), [SimpleKeyClicker safe-mode/ESC stop](https://github.com/timoinglin/SimpleKeyClicker) — MEDIUM
- [MacroCreator portable INI mode + MacroTool JSON config patterns](https://www.macrocreator.com/docs/Settings.html), [MacroTool GitHub](https://github.com/Komisz01-Official/MacroTool) — MEDIUM

---
*Feature research for: portable Windows QA hotkey-macro / input-automation tool*
*Researched: 2026-05-18*
