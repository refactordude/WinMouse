# Requirements: WinMouse

**Defined:** 2026-05-18
**Core Value:** Trigger a reliable, pre-built input sequence with a single numpad hotkey while another application is focused — with nothing to install and no admin rights.

## v1 Requirements

Requirements for initial release. Each maps to roadmap phases.

### Platform & Packaging

- [x] **PKG-01**: Tool runs as a single portable `.exe` on Windows 10 Enterprise 2016 LTSB as a standard user, with no installer and no pre-installed runtime
- [ ] **PKG-02**: Tool stores bindings in a sidecar config file beside the `.exe` and reloads them on startup
- [ ] **PKG-03**: Tool handles a missing or corrupt config file gracefully (starts cleanly instead of crashing)

### Trigger Engine

- [ ] **TRIG-01**: User can assign a per-binding modifier (Ctrl/Alt/Shift) + numpad-key combination as a binding's trigger
- [ ] **TRIG-02**: A binding's trigger fires while another application is focused (global background operation)
- [ ] **TRIG-03**: Triggers work correctly regardless of NumLock state
- [ ] **TRIG-04**: A triggered binding runs its sequence exactly once per press (key auto-repeat suppressed; re-trigger ignored while a sequence is running)
- [ ] **TRIG-05**: User can assign a per-binding trigger that is a regular keyboard key (A–Z, F1–F24, top-row 0–9) plus modifiers, in addition to numpad keys. Universal anti-clobber rule: every trigger requires at least one modifier — numpad keys need ≥1 of Ctrl/Alt/Shift (relaxes TRIG-01's exactly-one to ≥1), general keys need ≥2 of Ctrl/Alt/Shift (e.g. Ctrl+Alt+F). The Windows key is not an accepted modifier; a zero-modifier binding is rejected at registration. Matched general-key combos are swallowed (not leaked to the focused app), exactly like numpad triggers

### Safety

- [ ] **SAFE-01**: User can press a global panic key that immediately aborts any running sequence, including during a wait/delay step

### Bindings Management

- [x] **BIND-01**: User can view a list of all bindings showing trigger combo, name, and step count
- [x] **BIND-02**: User can add a new binding
- [x] **BIND-03**: User can edit an existing binding
- [x] **BIND-04**: User can delete a binding
- [x] **BIND-05**: User can give each binding a name/label
- [x] **BIND-06**: Tool warns or rejects a new binding whose trigger duplicates an existing binding's trigger
- [x] **BIND-07**: Tool runs in the system tray with a popup window to manage bindings (open/exit, restore on click)

### Step Builder

- [x] **STEP-01**: User can build an ordered step sequence for a binding (add, insert, delete, move up, move down)
- [x] **STEP-02**: User can enable/disable individual steps without deleting them (disabled steps are skipped at run time)
- [x] **STEP-03**: User can dry-run a binding's sequence from the editor without firing its hotkey
- [x] **STEP-04**: When a step fails, the tool reports which step failed and why

### Action Steps

- [x] **ACT-01**: Step type — mouse click (left / right / double) at a specified screen coordinate
- [x] **ACT-02**: User can capture a click coordinate via an on-screen hotkey (point at target, press capture key → records X,Y), see the captured value, and re-capture it in place
- [x] **ACT-03**: Step type — type a text string
- [x] **ACT-04**: Step type — press a key or key combination (e.g. Enter, Tab, Ctrl+S)
- [x] **ACT-05**: Step type — wait/delay for a configurable number of milliseconds, with the panic key remaining responsive during the wait

### Image Click

- [x] **IMG-01**: Step type — locate a user-supplied PNG template on screen and click it
- [x] **IMG-02**: If the target image is not found, the step fails immediately and aborts the sequence (never clicks a best-guess location)
- [x] **IMG-03**: User can set a per-step image match tolerance / similarity threshold
- [x] **IMG-04**: User can optionally restrict an image-click step's search to a region (X, Y, W, H)
- [x] **IMG-05**: An image-click step supports an optional per-step "wait for appearance" timeout — it polls for the target template up to a user-configured maximum duration, clicking on the first confident match; if the timeout elapses without a confident match it fails the step immediately and aborts the sequence (never clicks a best-guess location). A zero/unset timeout preserves the single-shot fail-fast behavior (backward compatible), and the global panic key remains responsive during the wait (SAFE-01)

### Feedback

- [x] **UI-01**: The tray icon/tooltip indicates when a sequence is actively running

## v2 Requirements

Deferred to a future release. Tracked but not in the current roadmap.

### Deferred Capabilities

- **REC-01**: Record live mouse/keyboard actions into a sequence
- **MOV-01**: Mouse move, click-and-drag, and scroll-wheel step types
- **RUN-01**: Repeat-N-times and loop-until-stopped run modes
- **SNIP-01**: Built-in screen-region snipping tool to capture target PNGs in-app
- **ARM-01**: Arm/disarm master toggle (in addition to the panic key)

## Out of Scope

Explicitly excluded. Documented to prevent scope creep.

| Feature | Reason |
|---------|--------|
| "Click last known location" fallback on image no-match | Violates the hard reliability rule — a wrong click corrupts a test run; fail-immediately is mandatory |
| Bare numpad triggers (no modifier) | Clobbers normal numpad typing; NumLock ambiguity makes them fragile |
| Conditional logic / branching / variables | Turns a hotkey tool into a scripting environment — massive scope and testing burden |
| Cloud sync / accounts / telemetry | Network egress on a locked-down corporate box is a non-starter; contradicts portability |
| Scheduling / run-at-time triggers | Different problem domain; unattended input automation is high-risk |
| Cross-platform (macOS / Linux) | Target is Windows 10 Enterprise 2016 LTSB only |
| Admin/elevation to drive elevated apps | Must run as a standard user; UIPI blocks input to higher-integrity windows without signed UIAccess |

## Traceability

Which phases cover which requirements. **Populated during roadmap creation.**

| Requirement | Phase | Status |
|-------------|-------|--------|
| PKG-01 | Phase 0 | Complete |
| PKG-02 | Phase 1 | Pending |
| PKG-03 | Phase 1 | Pending |
| TRIG-01 | Phase 2 | Pending |
| TRIG-02 | Phase 2 | Pending |
| TRIG-03 | Phase 2 | Pending |
| TRIG-04 | Phase 2 | Pending |
| TRIG-05 | Phase 2.1 | Pending |
| SAFE-01 | Phase 2 | Pending |
| BIND-01 | Phase 6 | Complete |
| BIND-02 | Phase 6 | Complete |
| BIND-03 | Phase 6 | Complete |
| BIND-04 | Phase 6 | Complete |
| BIND-05 | Phase 6 | Complete |
| BIND-06 | Phase 6 | Complete |
| BIND-07 | Phase 6 | Complete |
| STEP-01 | Phase 6 | Complete |
| STEP-02 | Phase 6 | Complete |
| STEP-03 | Phase 6 | Complete |
| STEP-04 | Phase 5 | Complete |
| ACT-01 | Phase 4 | Complete |
| ACT-02 | Phase 5 | Complete |
| ACT-03 | Phase 4 | Complete |
| ACT-04 | Phase 3 | Complete |
| ACT-05 | Phase 4 | Complete |
| IMG-01 | Phase 5 | Complete |
| IMG-02 | Phase 5 | Complete |
| IMG-03 | Phase 5 | Complete |
| IMG-04 | Phase 5 | Complete |
| IMG-05 | Phase 5 | Complete |
| UI-01 | Phase 6 | Complete |

**Coverage:**
- v1 requirements: 31 total
- Mapped to phases: 31 ✓
- Unmapped: 0

**Per-phase distribution:**
- Phase 0 (Feasibility Spike): PKG-01 — 1
- Phase 1 (Foundation): PKG-02, PKG-03 — 2
- Phase 2 (Hook Engine): TRIG-01, TRIG-02, TRIG-03, TRIG-04, SAFE-01 — 5
- Phase 2.1 (General-Key Triggers, INSERTED): TRIG-05 — 1
- Phase 3 (Input Injection): ACT-04 — 1
- Phase 4 (Sequence Engine): ACT-01, ACT-03, ACT-05 — 3
- Phase 5 (Image-Click & Capture): ACT-02, IMG-01, IMG-02, IMG-03, IMG-04, IMG-05, STEP-04 — 7
- Phase 6 (UI): BIND-01..07, STEP-01, STEP-02, STEP-03, UI-01 — 11

---
*Requirements defined: 2026-05-18*
*Last updated: 2026-05-19 — added TRIG-05 (general-key triggers, e.g. Ctrl+Alt+F; unified ≥1-modifier anti-clobber rule, numpad ≥1 / general ≥2 modifiers, no Win key) per user scope decision during /gsd-autonomous; mapped to inserted Phase 2.1 (31/31 covered). Prior: IMG-05 → Phase 5.*
