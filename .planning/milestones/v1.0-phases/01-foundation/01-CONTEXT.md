# Phase 1: Foundation - Context

**Gathered:** 2026-05-18
**Status:** Ready for planning

<domain>
## Phase Boundary

Establish the substrate every later phase sits on, with no feature behavior:

1. A reproducible **single-command portable build** that compiles the AHK v2
   source into one self-contained `WinMouse.exe` (correct v2 base, no external
   dependency, no installer, no preinstalled runtime).
2. **DPI awareness declared at process startup** — before any window or
   coordinate API is called — using the API path proven in Phase 0.
3. A **config store** that resolves beside the `.exe` (never the working
   directory), starts cleanly on a missing config, preserves a corrupt config
   instead of overwriting it, writes atomically, and fails loudly on a
   read-only location rather than silently losing bindings.

Covers requirements **PKG-02** (sidecar config beside the exe, reloaded on
startup) and **PKG-03** (graceful missing/corrupt config handling).

Out of this phase: any hook, trigger, input synthesis, image matching, tray,
or management UI (later phases). No binding *content* schema beyond the
top-level envelope needed to prove persistence round-trips.

</domain>

<decisions>
## Implementation Decisions

### Config Store Schema & Persistence
- Top-level config is a **versioned envelope**: `{ "version": 1, "bindings": [] }`
  so later schema changes are non-breaking (a future loader can migrate on
  `version`). The `bindings` array is empty/opaque in this phase — its element
  schema is defined by later phases.
- JSON parser: vendor **`cJson.ahk`** (G33kDude) as a single `#Include`d file —
  CLAUDE.md primary "Always" choice. **Vendor the release/Dist single-file
  asset `2.1.0/JSON.ahk`** (MCode pre-baked as base64, no DLL, no C compiler,
  Ahk2Exe-safe), **NOT** the `Src/` tree (the `v2` branch `Src/JSON.ahk`
  `#Include`s `MCL.ahk` and runtime-compiles C — that breaks the single-exe
  constraint). Pin release tag `2.1.0` in a vendoring comment. (RESEARCH NOTE 3.)
- On-disk format is **pretty-printed via cJson's native indent** —
  `JSON.Dump(cfg, true)`. cJson v2's `pretty` is a **boolean, not an
  indent-width**; configurable indent is unimplemented upstream. The earlier
  "2-space" specific is **relaxed** to "cJson native indent" (RESEARCH NOTE 1,
  user-decided 2026-05-19: accept native pretty — no parser swap, no
  hand-rolled formatter). The config stays human-editable regardless of the
  exact whitespace char; the operator confirms the actual indent once by
  inspecting a real round-trip file (Assumption A1). Do **not** pass any
  numeric/string indent argument to `JSON.Dump`.
- **Lazy write:** the tool starts with in-memory empty defaults and does **not**
  create the config file just by launching. The file is written only on the
  first save. This keeps launch safe on read-only / USB media and satisfies
  "a missing config starts the tool cleanly with empty defaults" (SC-4).
- Config path resolves from the **executable's own directory**, never the
  current working directory, so bindings persist when launched from USB, a
  shortcut, or the Run dialog (SC-3). Filename: `winmouse.config.json`.
- Writes are **atomic**: write to a temp file in the same directory, then
  rename over the target (SC-5).

### Failure Handling & Error Surfacing (pre-UI)
- There is no tray/UI until Phase 6, so a startup error is surfaced via a
  **modal `MsgBox` at startup** (AHK built-in, guaranteed visible to the
  tester, no UI framework needed). A tray balloon is explicitly deferred to
  Phase 6.
- **Corrupt config preservation:** on a parse/read failure, rename the bad file
  to `winmouse.config.corrupt-<UTC-timestamp>.json` beside it, surface the
  error via the startup MsgBox, then start with empty in-memory defaults. The
  original user data is never destroyed or overwritten (SC-4).
- After a corrupt-rename + empty start, the **next save is allowed** to write a
  fresh good config atomically (the tool stays usable; the timestamped backup
  preserves the old data for manual recovery).
- **Read-only / unwritable config location:** the tool still launches and runs
  (read-only operation). Any *save* attempt fails **loudly** with a clear
  `MsgBox` naming the path and the reason — bindings are never silently lost
  (SC-5). The tool does not refuse to launch.

### Portable Build Pipeline & Layout
- **Evolve the existing single `build.bat`** (established in Phase 0) to emit
  the real `WinMouse.exe` — one reproducible command per CLAUDE.md. Do not
  introduce a separate release script. It keeps the Phase 0 conventions:
  AHK install path from an env var with a documented default, pinned
  `AutoHotkey64.exe` base, version metadata directives.
- Vendored single-file libraries live in **`lib/`** at the repo root,
  `#Include`d from the main script — matches the CLAUDE.md install steps
  (`./lib/cJson.ahk`). `FindText.ahk` is *not* vendored yet (deferred to
  Phase 5 which needs it).
- Main source file: **`src/WinMouse.ahk`** — parallels the existing
  `src/spike/feasibility.ahk`; `build.bat` compiles it to `WinMouse.exe`.
- **DPI awareness:** lift the proven Phase 0 `ApplyBestDpiAwareness()`
  probe-and-fallback (fallback order
  `SetProcessDpiAwarenessContext` → `SetProcessDpiAwareness` →
  `SetProcessDPIAware`) into the Foundation startup as the **first executable
  lines**, before any window/coordinate API. Phase 0 validated exactly this
  path; reuse it rather than a bare `SetProcessDPIAware()` call. Declared via
  runtime `DllCall`, never a static Ahk2Exe manifest directive (Phase 0
  decision — a static manifest would defeat the probe).

### Claude's Discretion
- Internal module/function decomposition, the exact atomic-write helper, temp
  filename scheme, MsgBox wording/formatting, config-path resolution helper
  (`A_ScriptDir` vs `GetModuleFileName`-based — pick the one correct for a
  compiled Ahk2Exe binary), and how the empty in-memory model is represented
  are at Claude's discretion within the decisions above.

</decisions>

<code_context>
## Existing Code Insights

### Reusable Assets
- `src/spike/feasibility.ahk` (Phase 0) — contains a proven, documented
  `HasExport()` + `ApplyBestDpiAwareness()` probe-and-fallback and the
  `GetTrueBuild()` / `GetCursor()` helpers. The DPI block is the canonical
  startup DPI path to lift into `src/WinMouse.ahk`.
- `build.bat` (Phase 0) — reproducible Ahk2Exe one-liner using the
  AutoHotkey64 base, env-var AHK path with a documented default. Extend this,
  do not replace it.
- `scripts/check-spike.sh` — static contract gate pattern (anchors assertions
  to executable lines, not prose); a similar static gate can validate the
  Foundation source on the Linux dev box where the exe cannot be built/run.

### Established Patterns
- AHK v2 (`#Requires AutoHotkey v2.0`, `#SingleInstance Force`), Ahk2Exe
  version metadata via `;@Ahk2Exe-Set` directives, **no** static DPI/manifest
  directive (runtime probe instead).
- This repo is developed on Linux with **no AHK toolchain and no Wine** — the
  exe cannot be built or run here. Phase 0's pattern was: commit source +
  `build.bat` + a static contract gate, with build/run criteria
  human-verified on the real Win10 1607 LTSB target via an operator protocol.
  Foundation should follow the same proof-substitute pattern for any
  on-target success criteria.

### Integration Points
- `build.bat` is the build entry point; `src/WinMouse.ahk` is the new main
  module that later phases (hook, injector, sequence, image-click, UI) extend.
- The config store API defined here is the persistence contract every later
  phase that reads/writes bindings depends on.

</code_context>

<specifics>
## Specific Ideas

- Config filename: `winmouse.config.json`; corrupt backup pattern:
  `winmouse.config.corrupt-<UTC-timestamp>.json`.
- Versioned config envelope `{ "version": 1, "bindings": [] }`.
- Atomic write = temp file in the same directory + atomic same-volume replace
  via `MoveFileExW(..., MOVEFILE_REPLACE_EXISTING=0x1)` — **not** AHK
  `FileMove` (FileMove deletes-then-moves: a crash mid-replace destroys the
  config, the exact SC-5 failure). (RESEARCH NOTE 2.)
- cJson serialize call is `JSON.Dump(cfg, true)` (boolean pretty). No indent
  argument. Vendored from cJson release `2.1.0/JSON.ahk` (Dist single file).
- DPI fallback order is fixed and already proven:
  `SetProcessDpiAwarenessContext` → `SetProcessDpiAwareness` →
  `SetProcessDPIAware` (the proven path on build 14393).
- Static-gate the Foundation source on Linux (Phase 0 `check-spike.sh`
  pattern) since the exe cannot be built/run on the dev box.

</specifics>

<deferred>
## Deferred Ideas

- Binding/step element schema inside `bindings[]` — defined by later phases
  (hook/trigger, step builder).
- Tray balloon / non-modal error surfacing — Phase 6 (UI), once a tray exists.
- Vendoring `FindText.ahk` — Phase 5 (Image-Click), which needs it.
- Config schema migration logic for `version > 1` — only when a v2 schema
  actually exists.
- On-target verification of the portable build (exe launches, config round-trips
  from USB on the real LTSB target) inherits the Phase 0 dependency: the
  DPI-path / AV-acceptability concerns in STATE.md are resolved by the Phase 0
  operator run, not by this phase.

</deferred>
