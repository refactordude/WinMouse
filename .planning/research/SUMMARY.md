# Project Research Summary

**Project:** WinMouse
**Domain:** Portable Windows background hotkey-macro / input-automation tool for QA (locked-down Win10 Enterprise 2016 LTSB, standard user, single self-contained `.exe`)
**Researched:** 2026-05-18
**Confidence:** HIGH (stack, Win32 APIs, pitfall mechanics); MEDIUM (image-matching reliability tuning — inherently empirical)

---

## Executive Summary

WinMouse is a QA hotkey-macro runner that occupies an unoccupied niche: tiny, no-install, no-admin, always-in-background, with deterministic manual step sequences and trustworthy image-based clicking on a locked-down corporate Windows 10 LTSB image. The tool class is well-understood — AutoHotkey, AutoIt, and Pulover's Macro Creator all follow the same recognizable shape: a thin low-level hook thread that identifies keystrokes and hands off immediately, a serialized single worker thread that executes sequences, and an isolated UI that consumes a shared config model. The non-negotiable structural constraint driving everything is the low-level hook timeout: a callback that does real work is silently dropped by Windows, killing hotkeys and the panic key with no notification. Every architecture and implementation decision descends from this single fact.

The recommended stack is **AutoHotkey v2 (v2.0.26), compiled to a single self-contained `.exe` via Ahk2Exe (AutoHotkey64 base), with a JSON sidecar config.** AHK is purpose-built for this domain: global hotkeys, `SendInput`, `ImageSearch`, tray, and GUI are all first-class language features, the compiled output is a dependency-free Win32 PE with no pre-installed runtime, and it runs on Windows 7+ (well inside Win10 1607 range). The realistic runner-up is pure-Go (zero-CGO) calling Win32 via `golang.org/x/sys/windows`, which also produces a single dependency-free `.exe` but requires writing all hook, tray, GUI, and template-matching plumbing by hand. `.NET` (in all packaging modes) is explicitly not recommended: PITFALLS research documents exactly why self-extracting single-file builds create AppLocker DLL-rule risks on locked-down LTSB images, and Native AOT still requires hand-written Win32 interop with the build complexity of Visual Studio 2022 plus Desktop C++ workload. These .NET pitfalls reinforce the AHK recommendation — they are constraints that rule out .NET, not a competing recommendation.

The dominant risks are environmental, not algorithmic. Three of the four critical-path threats are invisible until the tool runs on the actual locked-down LTSB target: (1) the unsigned portable `.exe` may never launch due to AppLocker, SmartScreen, or AV quarantine; (2) the exact DPI-awareness API path available on build 14393 (1607 predates Per-Monitor-V2 which arrived in 1703) must be confirmed; and (3) runtime and packaging behavior must be validated on a clean, unpatched 1607 image. These together mandate a **Phase 0 feasibility spike on the real target image before any feature work begins** — it is a roadmap gate, not a nice-to-have. The two other critical-path technical risks — the fast-hook threading contract and image-click false-positive prevention — each warrant their own dedicated phase with explicit acceptance criteria that go beyond "it clicked something."

---

## Key Findings

### Recommended Stack

AutoHotkey v2 (v2.0.26) compiled with Ahk2Exe (AutoHotkey64 base) is the single best fit for every hard constraint simultaneously. The compiled `.exe` embeds the AHK interpreter as an RCDATA resource — zero pre-installed runtime, no installer, runs as a standard user on Windows 7+. Image matching uses **FindText.ahk (v2, >=v9.7)** rather than built-in `ImageSearch`: FindText's separate background/text fault tolerances and dilation algorithm handle anti-aliasing and slight deformation far better, and it can be tuned to near-exact (`err0`/`err1` ~= 0.00001) to satisfy the "abort rather than click wrong" requirement. Config is a JSON sidecar parsed by `cJson.ahk` — both libraries are vendored as single `.ahk` files compiled into the output exe, so there is nothing to ship, resolve, or break offline.

If AHK is rejected (corporate AV or policy blocklists AHK executables — a real-world failure mode to check in Phase 0), the fallback is **Go 1.26, `CGO_ENABLED=0`**, using `golang.org/x/sys/windows` for all Win32 surfaces: `SetWindowsHookExW`, `SendInput`, `Shell_NotifyIcon`, GDI `BitBlt` screen capture, and pure-Go template matching. Build target: `go build -ldflags "-H=windowsgui -s -w"` produces a single static `.exe`, no runtime, runs on Win10 1607 (Go's stated minimum). Avoid the CGO tray libraries (`getlantern/systray`, `fyne.io/systray`, `energye/systray`) — all require `CGO_ENABLED=1`.

**Critical stack constraint reconciliation:** PITFALLS.md analyzes `.NET 8 single-file` extensively. That analysis is a warning, not a recommendation. The documented failure modes — AppLocker DLL-rule risks from `%TEMP%\.net` self-extraction, extraction latency on first run, old-CRT issues on unpatched LTSB images — reinforce exactly why AHK (no extraction at all) or pure-Go (static compilation) are the correct choices. .NET is not a competing option; its pitfalls are constraints that rule it out.

**Core technologies:**
- **AutoHotkey v2.0.26 + Ahk2Exe**: Language, runtime, compiler — produces zero-dependency Win32 PE; every required domain primitive (hotkeys, SendInput, ImageSearch, tray, Gui) is a built-in
- **FindText.ahk (v2, >=v9.7)**: On-screen image template matching — fault-tolerant, dilation-aware, tunable to near-exact; vendored single `.ahk` file, no DLL
- **cJson.ahk (v2 branch)**: JSON parse/serialize for sidecar config — no DLL, degrades to pure AHK, vendored single `.ahk` file
- **Go 1.26 pure-Go, CGO_ENABLED=0 (fallback only)**: Dependency-free static `.exe` if AHK is AV/policy-blocked; requires writing all Win32 plumbing manually

### Expected Features

The background trigger (global `WH_KEYBOARD_LL` hook while other apps are focused) is the spine of the product. Without it nothing else matters, and it is the hardest technical primitive. Everything else is UI, config management, or step-type implementations that depend on it. Image-click is a sub-tree — template engine, fail policy, tolerance control, failure reporting — and must be treated as its own deliverable because its failure modes (false-positive clicks) are the most dangerous outcome for QA use.

**Must have (table stakes):**
- Global background trigger: per-binding modifier + numpad key — fires while any other app is focused
- NumLock-robust numpad handling — trigger fires in both NumLock states; bare numpad typing passes through untouched
- Run exactly once per press (auto-repeat suppression + single-flight gate)
- Global panic / abort key — must preempt mid-sequence including during waits and image search
- Binding list + add / edit / delete (CRUD)
- Ordered step editor with row reorder (add, insert, delete, move up/down)
- Step: mouse click (L/R/double) at captured coordinate
- On-screen coordinate capture hotkey + captured-value display
- Step: type text string
- Step: press key / key combo
- Step: wait / delay ms — panic-responsive (condvar-woken, never a blocking sleep)
- Step: image-click — locate user-supplied PNG, click it; abort immediately on no-match or close runner-up
- Per-binding name / label
- Duplicate combo conflict detection on save
- System tray icon + popup bindings-management window
- Sidecar JSON config persistence beside the `.exe`, reloaded on startup (graceful on missing/corrupt)
- Single portable no-admin `.exe` — the deployment constraint is itself the product's differentiator

**Should have (recommend pulling into v1 — cheap once the engine exists):**
- Image match-tolerance control per step (strict threshold, per-step tunable) — directly addresses the reliability story; cheap once the match engine exists
- Clear per-step failure reporting (step index + reason on abort, match score + runner-up logged) — "image not found, step 4" vs silent abort; cheap, high QA trust value
- Run-in-progress tray indicator — tray state change while a sequence is active; prevents user from typing into the injection stream
- Test / dry-run a single binding from the editor ("Run now" button — reuses the execution engine)
- Per-step enable / disable toggle — lets testers bisect a failing sequence without destroying it

**Defer (v2+) — explicit PROJECT.md boundaries:**
- Search-region (ROI) restriction per image step
- Mouse move / drag / scroll steps
- Repeat-N / loop-until-stopped run modes
- Live action recording
- Built-in screen snipper for image steps
- Arm / disarm master toggle

### Architecture Approach

WinMouse is a single-process, multi-threaded native Win32 app built around four separated layers: a fast hook thread (constant-time callback only), a single worker thread (serialized sequence execution), a UI thread (tray + bindings window), and a Config Store (canonical binding model, atomic save-on-edit). The dominant architectural invariant is the **fast-hook contract**: the `WH_KEYBOARD_LL` callback must do nothing but look up the key, decide pass/swallow, and signal the worker — no I/O, no allocation, no sequence execution, no direct `SendInput`. Exceeding the system hook timeout (<=1000 ms on Win10 1709+) causes the hook to be silently removed with no notification, killing both hotkeys and the panic key. For a tool left armed all day this is the top-severity invisible failure mode.

**Major components:**
1. **Hook / Trigger Detector** (dedicated thread + message loop) — installs `WH_KEYBOARD_LL`, drops `LLKHF_INJECTED` events (re-entrancy guard), normalizes numpad by scancode + extended-key flag (NumLock-independent), matches modifier+numpad against binding table and the panic key, swallows matched keys, signals the worker; never blocks
2. **Dispatcher + Sequence Engine** (single worker thread) — single-flight gate (`is_running` atomic, depth-1, drop-if-busy); interprets the ordered step list; checks the abort `AtomicBool` before every step and inside every interruptible wait; step types: click, type, key, delay (condvar-woken), image-click (one capture, one match, fail-fast on miss or close runner-up)
3. **Input Injector** (leaf, called only from the worker) — the only component that calls `SendInput`; uses `KEYEVENTF_SCANCODE` for keyboard (including `0xE0` extended-key prefix); uses `MOUSEEVENTF_ABSOLUTE | MOUSEEVENTF_VIRTUALDESK` with 0-65535 virtual-desktop normalization for mouse; centralizes all scancode / multi-monitor correctness; tags every `SendInput` event with a `dwExtraInfo` sentinel so the hook can ignore self-injected input
4. **Image Matcher** — single-shot screen capture (GDI `BitBlt`, safe floor for LTSB 1607) → FindText template match → score vs strict threshold + runner-up ambiguity check → found (click anchor) or not-found (abort); no retry loop in v1
5. **Config Store** — canonical in-memory bindings model; atomic write (temp file + rename); resolves path from `GetModuleFileName` directory (never CWD); publishes immutable lookup-table snapshot to the hook thread after every edit; graceful on missing/corrupt sidecar
6. **UI / Tray** (UI thread, `Shell_NotifyIcon` + modeless window) — binding CRUD, step builder, coordinate-capture affordance, tray state indicator (armed / running / hooks-lost / aborted); never touches `SendInput` or the hook callback directly

**Critical boundary rules (enforce in code review):**
- `SendInput` called **only** from the Input Injector
- Hook callback **never** blocks, never allocates heavily, never calls `SendInput`
- UI thread **never** runs sequence steps
- Worker thread **never** touches UI controls (post messages only)
- Panic `AtomicBool` is the **only** state shared directly between hook thread and worker thread

### Critical Pitfalls

1. **Unsigned portable `.exe` never launches on the target (AppLocker / SmartScreen / AV)** — Treat this as a Phase 0 gate before any feature work. Get the actual locked-down 1607 image, copy a hello-world build the same way a tester would (USB, MotW-tagged, from Downloads/USB path), and verify it launches. AHK compiled exes avoid the `.NET %TEMP%\.net` self-extraction AppLocker DLL-rule risk entirely, but AHK itself may be blocklisted by AV or group policy — verify both on the target. Document a documented escape path (MotW unblock, IT allow-rule, or signing cert) before committing to the build format.

2. **Hook silently dropped because callback is too slow** — The hook callback must return in well under 1000 ms. Enforce the fast-hook contract: callback does table lookup + signal only, never sequence execution, never file I/O, never image matching. Run the sequence on the worker thread. Add a watchdog that detects a dropped hook handle and auto-re-arms, surfacing "hooks lost" visibly in the tray. Pre-warm the hook path at startup. The panic key dying mid-session because the hook was silently removed is the highest-severity safety failure for a tool left armed all day.

3. **False-positive image click — clicks wrong place instead of aborting** — `matchTemplate`-style matching always returns a best location; without a strict score threshold it will click the closest-but-wrong region when the target is absent. Acceptance criteria (non-negotiable): (a) strict threshold — below threshold = abort, never click; (b) runner-up ambiguity rejection — if second-best score is within a defined margin of best, treat as not-confidently-found and abort; (c) log match score and runner-up score for calibration. A wrong click is worse than no click; these are correctness requirements, not enhancements.

4. **Re-entrancy / feedback loop — hook reacts to the tool's own `SendInput`** — All `SendInput` events carry `LLKHF_INJECTED` in the hook's view; the hook must early-return on injected events before any binding lookup. Additionally, set a sentinel in `dwExtraInfo` on every `SendInput` call (the sentinel is the reliable discriminator since other tools also set `LLKHF_INJECTED`). Gate the trigger detector while a sequence is executing (single-flight already handles this at the dispatcher level).

5. **NumLock state silently changes numpad behavior or clobbers normal numpad typing** — Never match bindings on `vkCode` alone. Match on **scancode + extended-key flag** in the hook, which is NumLock-independent. Inject keyboard events with `KEYEVENTF_SCANCODE`. Swallow the key **only** on a full modifier+numpad combo match — pass bare numpad keys through untouched. The mandatory per-binding modifier (Ctrl/Alt/Shift) is the primary coexistence guard; scancode matching is what makes the trigger reliable across NumLock states.

---

## Implications for Roadmap

Based on combined research, seven phases are suggested. The ordering is dependency-driven: Phase 0 gates the entire roadmap on environmental facts that cannot be assumed; the fast-hook threading contract must be proven before UI hardens around it; image-click is isolated as its own high-risk phase behind a stable engine; the UI is built last as a pure consumer of the stable model and engine.

### Phase 0: Feasibility Spike — Target Environment Validation

**Rationale:** This phase gates the entire roadmap. Three critical environmental risks (unsigned exe launch viability, DPI API surface on LTSB 1607, runtime/packaging behavior) are invisible until tested on the actual locked-down 1607 image. Beginning feature work without this spike means tech stack and API decisions may need to be rebuilt mid-project.

**Delivers:** Confirmed answers, on the real (or accurately cloned) locked-down Win10 1607 LTSB image, to:
1. Does an unsigned portable AHK compiled `.exe` (or Go fallback) launch when copied with Mark-of-the-Web from a USB / Downloads folder, under AppLocker, SmartScreen, and the target AV?
2. Which DPI-awareness API is available on the exact 1607 build — `SetProcessDpiAwarenessContext` (Per-Monitor-V2, requires 1703+) or the 1607-available fallback (`SetProcessDpiAwareness` / manifest)? Does a `GetCursorPos` + `SendInput` round-trip land correctly at the target display scaling?
3. Does AHK compiled exe pass AV heuristics on this image? If blocked, does the pure-Go fallback launch instead?

**Avoids:** P1 (unsigned exe blocked by AppLocker/AV), P10 (1607 runtime/API incompatibility), the DPI-awareness API surface question that feeds P6 (DPI/multimon mismatch). Documents UIPI (P2, elevated-window boundary) as a permanent product constraint with a clear user-facing message — no code can bypass this within the project constraints.

**Acceptance criteria:** A hello-world AHK compiled `.exe` (or confirmed Go fallback) launches from the correct path on the actual target environment with MotW intact, as a standard user with no admin. DPI API path documented. Go/No-Go for AHK vs Go recorded as a project key decision before Phase 1 begins.

**Research flag:** Exploratory spike — outcomes must be recorded in PROJECT.md key decisions; no research sprint needed, but real-target testing is the deliverable.

---

### Phase 1: Foundation — Portable Build, DPI Bootstrap, Config Store

**Rationale:** Every later phase depends on: (a) a verified portable build pipeline; (b) DPI awareness declared at process startup before any window or coordinate API call; and (c) config-path-beside-exe resolution that works from USB/shortcut/Run-dialog launch. These are not features — they are the substrate everything else sits on.

**Delivers:**
- Buildable, runnable AHK compiled `.exe` from a one-command `build.bat` with the correct base file and no external dependencies
- DPI awareness set at process startup using the API path confirmed in Phase 0 (before any window or coordinate call)
- Config Store: load/save JSON sidecar resolved from `GetModuleFileName` directory (never `CurrentDirectory`); atomic write (temp + rename); graceful on missing/corrupt; write-permission check with clear failure message
- Minimal system tray icon with Exit

**Avoids:** P10 (API path pinned), P11 (config path correct from USB/shortcut), P6 (DPI awareness as foundation)

**Research flag:** Standard patterns — skip research sprint.

---

### Phase 2: Hook Engine — Trigger Detection, Panic Key, Fast-Hook Threading Contract

**Rationale:** The background trigger is the spine of the product, and the threading contract (fast hook + worker thread + panic flag) is the dominant architectural risk. Building and hardening this in isolation, before any UI hardens around it, means failures here do not entangle other work. The `LLKHF_INJECTED` re-entrancy guard must be designed here so it can be verified end-to-end with the Input Injector in Phase 3.

**Delivers:**
- `WH_KEYBOARD_LL` hook on a dedicated thread with its own message loop
- NumLock-safe trigger matching: scancode + extended-key flag, not vkCode alone
- `LLKHF_INJECTED` early-return (re-entrancy guard, before any binding lookup)
- Per-binding modifier + numpad binding table lookup; key swallow vs pass-through
- Panic key: sets abort `AtomicBool` synchronously in the hook callback, signals the worker, swallows the key — independent of the worker's state
- Dedicated worker thread with single-flight dispatcher (`is_running` atomic, depth-1, drop-if-busy)
- Hook watchdog: detect dropped hook handle, auto-re-arm, surface "hooks lost" tray state
- Verified: hotkeys and panic key still fire after sustained load and during a long running sequence

**Addresses:** Global background trigger, NumLock-robust numpad handling, run-once-per-press, global panic/abort key
**Avoids:** P3 (hook silently dropped), P8 (panic doesn't preempt), P9 (NumLock clobber)

**Acceptance criteria (non-negotiable):**
- Hotkeys and panic key fire after 30 minutes of sustained triggering and during a long running sequence
- Dropped hook is auto-detected and re-armed with visible tray notification
- Bare numpad key presses (no modifier) pass through to the app under test untouched
- Trigger fires correctly with NumLock both on and off

**Research flag:** Needs phase-level research on hook watchdog implementation patterns (auto-re-arm detection; how AHK abstracts `SetWindowsHookEx` vs manual Win32 in the Go fallback path).

---

### Phase 3: Input Injection — SendInput, Scancode Keyboard, Virtual-Desktop Mouse

**Rationale:** Every step type (click, type, key, delay, image-click) depends on the Input Injector. Building it as a leaf component — before any step-type implementation — localizes all scancode / NumLock / multi-monitor correctness in one unit-testable place. The `dwExtraInfo` sentinel contract also lives here and must be verified end-to-end with the hook from Phase 2 to prove the feedback loop is closed.

**Delivers:**
- Input Injector: `SendInput` wrapper with `KEYEVENTF_SCANCODE` for keyboard (including `0xE0` extended-key prefix for extended keys), `MOUSEEVENTF_ABSOLUTE | MOUSEEVENTF_VIRTUALDESK` with virtual-desktop 0-65535 normalization for mouse
- `dwExtraInfo` sentinel on every `SendInput` call; hook ignores sentinel-tagged events (in addition to the `LLKHF_INJECTED` check)
- Guaranteed modifier release on any abort path (no stuck Ctrl/Alt/Shift)
- Verified end-to-end: typing text via SendInput does not re-trigger the hook (feedback loop closed)

**Avoids:** P4 (re-entrancy / feedback loop), P6 (coordinate mismatch from wrong absolute mode), P9 (scancode correctness)

**Research flag:** Standard Win32 patterns — skip research sprint. Verify `dwExtraInfo` sentinel behavior against KBDLLHOOKSTRUCT documentation.

---

### Phase 4: Sequence Engine — Step Execution, Cooperative Abort

**Rationale:** With the hook (Phase 2) and injector (Phase 3) stable, the sequence engine wires them together into a working trigger-to-completion path. The cooperative abort design — abort flag checked before every step and inside every interruptible wait — must be proven before the execution path is locked in; retrofitting interruptibility afterward is expensive and risky.

**Delivers:**
- Sequence interpreter loop over an ordered typed step list
- Abort `AtomicBool` checked before every step
- Click, type, key steps delegating to Input Injector
- Delay step: condvar/event wait with abort-wake (poll every ~10-20 ms); never a blocking sleep
- End-to-end trigger-to-sequence-to-abort flow working (hard-coded bindings acceptable at this stage)
- Panic preempts the worst-case sequence (tight click loop, long delay) within acceptable latency; no stuck modifiers on abort

**Avoids:** P8 (panic doesn't preempt; the delay step as blocking sleep is the common failure mode)

**Research flag:** Standard threading patterns — skip research sprint.

---

### Phase 5: Image-Click — Template Matching, Strict Threshold, Abort-on-Miss

**Rationale:** Image-click is the highest-risk feature and the product's headline QA reliability differentiator. Isolating it behind a stable hook+injector+engine means its failure modes do not entangle the core trigger flow. Threshold and ambiguity-rejection acceptance criteria are non-negotiable — they must be characterized on the actual target environment (real ClearType, display calibration, scaling), not just the dev machine. This phase is inherently empirical.

**Delivers:**
- Screen capture: GDI `BitBlt` over the virtual desktop (safe floor for LTSB 1607)
- FindText template match (AHK) or equivalent pure-Go normalized template match — single-shot per step, no retry loop
- Strict match threshold: below threshold = abort sequence, never click
- Runner-up ambiguity rejection: if second-best score is within a defined margin of the best, treat as not-confidently-found and abort
- Click the matched region's anchor (center of match bounding box), not a stored absolute coordinate
- Match score + runner-up score reported in the abort message for calibration
- On-screen coordinate capture hotkey: records virtual-desktop X,Y (same coord space as injection) into the step being edited

**Addresses:** Image-click step, fail-immediately on no-match, coordinate capture hotkey, match-tolerance control (per-step threshold, recommend including in v1), clear failure reporting
**Avoids:** P5 (false-positive click), P6 (DPI/virtual-desktop capture space), P7 (absolute-coord drift — image-click is the robust alternative)

**Acceptance criteria (non-negotiable):**
- Does NOT click when the target image is absent from the screen
- Does NOT click when two regions match similarly (runner-up within ambiguity margin)
- Abort message reports match score and runner-up score
- Capture-to-inject round-trip verified at the target display scaling (using the DPI API path from Phase 0)

**Research flag:** Needs phase-level research. FindText `err0`/`err1` threshold tuning, GDI vs DXGI capture on LTSB 1607 (DXGI Desktop Duplication availability on build 14393 is unconfirmed — GDI is the safe floor), multi-monitor virtual-desktop capture correctness. This phase is inherently empirical and must be calibrated on the real target environment. Confidence: MEDIUM.

---

### Phase 6: UI — Tray, Bindings Window, Step Builder

**Rationale:** The UI is built last because it is purely a consumer of the stable model (Phase 1), engine (Phase 4), and image-click (Phase 5). Building it earlier invites UI thread logic to leak into hook/worker contracts. With everything beneath it stable, this work is well-contained.

**Delivers:**
- System tray with context menu (Open, Exit) and state-change icon/tooltip (armed / running / hooks-lost / aborted)
- Modeless bindings management window: binding list with per-binding name + trigger combo + step count
- Add / edit / delete binding (CRUD)
- Ordered step builder with typed step rows: add, insert, delete, move up, move down; per-step type-specific fields
- Duplicate combo conflict detection on save
- Coordinate-capture affordance: "Capture" button per click step, fires capture hotkey, writes X,Y into step field
- Test / dry-run a binding from the editor ("Run now" button reusing the execution engine)
- Per-step enable / disable toggle
- Run-in-progress tray indicator (icon/tooltip swap while a sequence is active)
- Visible "ABORTED" feedback (with reason) when panic fires

**Addresses:** All UI table stakes and all v1 "should have" differentiators from FEATURES.md
**Avoids:** UX pitfalls — panic must visibly confirm abort with reason; tray must show hooks-lost state; abort must report which step failed and why

**Research flag:** AHK `Gui` patterns for a modeless step-builder with row reorder may benefit from a focused community-pattern lookup, but this is lower risk than hook/image phases. Mark as optional.

---

### Phase Ordering Rationale

- **Phase 0 before everything**: environmental unknowns that potentially invalidate the entire tech stack must be resolved before any code is written; this is a roadmap gate
- **Hook before UI**: the threading contract constrains every downstream decision; discovering it needs rework after the UI has hardened around it is the expensive failure mode
- **Injector before engine**: every step type depends on the injector; building it as a leaf ensures multi-monitor / scancode correctness is proven in isolation before the engine depends on it
- **Image-click isolated as its own phase**: its failure modes (false-positive click, DPI mismatch) are the highest-severity QA correctness failures; treating it as a distinct phase with explicit acceptance criteria prevents them from silently corrupting the core trigger flow
- **UI last**: purely consumes the stable model and engine; building it earlier creates surface area for UI threads to leak into hook/worker contracts

---

### Research Flags

Phases needing deeper research during planning:
- **Phase 0**: Exploratory spike — no research sprint, but real-target testing is the deliverable; outcomes recorded as key decisions gate Phase 1
- **Phase 2**: Hook watchdog implementation patterns — how to detect a silently dropped `WH_KEYBOARD_LL` handle and auto-re-arm it; dedicated-thread message-loop setup in AHK vs Go
- **Phase 5**: Image-matching reliability is empirical — FindText `err0`/`err1` threshold tuning on real target ClearType/scaling; GDI vs DXGI capture availability on LTSB 1607 build 14393; multi-monitor virtual-desktop capture correctness

Phases with standard patterns (skip research sprint):
- **Phase 1**: Portable build pipeline and atomic file write are well-documented; DPI API choice resolved in Phase 0
- **Phase 3**: `SendInput` with `KEYEVENTF_SCANCODE` and `MOUSEEVENTF_VIRTUALDESK` fully documented in Microsoft Learn
- **Phase 4**: Cooperative abort with condvar-woken delays is a standard threading pattern
- **Phase 6**: AHK `Gui` is well-documented; row-reorder step builder may benefit from optional community-pattern lookup

---

## Confidence Assessment

| Area | Confidence | Notes |
|------|------------|-------|
| Stack | HIGH | AHK v2.0.26 latest release verified; Ahk2Exe output mechanism documented; Go min-target and CGO requirements verified from official sources; .NET pitfalls verified from dotnet/core release notes and Microsoft Learn |
| Features | MEDIUM-HIGH | Competitor behavior verified via official docs (PMC, SikuliX); community consensus on AHK/NumLock footguns corroborated across multiple independent threads; complexity/dependency mapping is reasoned analysis |
| Architecture | HIGH | All four critical claims (hook timeout, LLKHF_INJECTED, MOUSEINPUT virtual-desktop, KEYBDINPUT scancode) verified against Microsoft Learn; component decomposition is conventional for this tool class |
| Pitfalls | HIGH (OS/API); MEDIUM-HIGH (image-match) | Hook timeout, UIPI, AppLocker behavior, DPI APIs verified via Microsoft Learn; image-match false-positive behavior corroborated via OpenCV docs and AutoHotkey community post-mortems |

**Overall confidence:** HIGH for everything except image-matching reliability, which is MEDIUM and inherently empirical — it must be characterized against the real target environment in Phase 5.

### Gaps to Address

- **DPI API path on exact LTSB 1607 build (14393)**: `SetProcessDpiAwarenessContext` (Per-Monitor-V2) requires 1703+; 1607 needs a fallback (`SetProcessDpiAwareness` / manifest). Phase 0 must confirm the exact available API on the target image and document it as a key decision. Architecture is designed with this fallback in mind; the specific call must be confirmed before Phase 1 completes.

- **AHK exe AV/AppLocker acceptability on the specific corporate image**: AHK executables are sometimes AV-blocklisted in corporate environments — a real-world failure mode documented in STACK.md. Phase 0 must test this. If AHK is blocked, the Go fallback is the pre-researched alternative; the switch is pre-planned, not a surprise.

- **FindText threshold tuning on the real target**: The specific `err0`/`err1` values that produce the right precision/recall tradeoff on the actual target (ClearType settings, display calibration, scaling factor) cannot be determined until Phase 5 tests on the real environment. Default recommendation is very strict (near `0.00001`) to err toward abort over wrong-click; calibration data from the real target should inform the shipped default.

- **DXGI Desktop Duplication availability on LTSB 1607**: ARCHITECTURE.md flags this as unconfirmed for build 14393. GDI `BitBlt` is the documented safe floor and the primary implementation target. DXGI is optional upside if Phase 5 confirms availability.

- **Hook watchdog re-arm mechanism in AHK**: AHK abstracts `SetWindowsHookEx`; re-detecting a silently dropped hook and re-installing it may require monitoring the AHK hook handle directly or using a synthetic heartbeat. This needs a focused implementation investigation in Phase 2.

---

## Sources

### Primary (HIGH confidence)

- Microsoft Learn — LowLevelKeyboardProc: hook timeout (<=1000 ms Win10 1709+), silent removal on Win7+, dedicated-thread guidance
- Microsoft Learn — KBDLLHOOKSTRUCT: `LLKHF_INJECTED` flag on all synthesized input; re-entrancy guard basis
- Microsoft Learn — MOUSEINPUT: `MOUSEEVENTF_ABSOLUTE` maps to primary monitor only; `MOUSEEVENTF_VIRTUALDESK` for full virtual desktop; 0-65535 normalization
- Microsoft Learn — KEYBDINPUT: `KEYEVENTF_SCANCODE` semantics; SendInput cannot reach elevated apps without uiAccess
- Microsoft Learn — DPI_AWARENESS_CONTEXT: Per-Monitor-V2 context and version availability (1703+)
- Microsoft Learn — High-DPI desktop development: coordinate virtualization under wrong awareness; virtual desktop metrics; 1703 DPI improvements
- Microsoft Learn — AppLocker rules: apply to all PE files; no publisher rule for unsigned; standard-user write access constraints
- Microsoft Learn — Single-file deployment: `AppContext.BaseDirectory`; native self-extract to `%TEMP%\.net` and associated AppLocker risk
- Microsoft Learn — UIPI: `SendInput` returns success without delivering input to higher-integrity targets; UIAccess signing/location requirements
- dotnet/core release notes 8.0 — supported-os.md: Windows 10 1607 (E) listed as supported .NET 8 OS (behavioral parity not guaranteed)
- AutoHotkey GitHub Releases — v2.0.26 latest (2026-05-04)
- AutoHotkey v2 docs — Ahk2Exe, Script Compiler Directives, RCDATA single-file mechanism
- AutoHotkey v2 docs — ImageSearch: size/shade tolerance, anti-alias limits
- go.dev — Go 1.26.0 release (2026-02-10); minimum target Windows 10 / Server 2016 (confirmed)
- Microsoft Learn — Hooks Overview: hook thread/message-loop model
- Microsoft Learn — Global hooks getting lost / unhooked after repeated timeouts (sysadmins.lv MSFT retired blog)

### Secondary (MEDIUM-HIGH confidence)

- AutoHotkey Community + the-Automator — FindText library v2: `err0`/`err1` fault tolerance, v9.7 dilation algorithm, near-exact setting (corroborated across multiple independent threads)
- michaelwda.com — Extended scancodes in SendInput: numpad VK/NumLock fix-up, 0xE0 prefix (corroborated by Microsoft KEYBDINPUT)
- PyImageSearch / OpenCV Q&A — matchTemplate always returns a best location; needs explicit threshold; false positives from similar regions / no rotation-scale invariance
- AutoHotkey community — stuck modifiers after Send/abort; dedicated panic/release hotkey; hook interruption (post-mortems cross-referenced with Win32 hook docs)
- pkg.go.dev / GitHub — Go tray library CGO requirements: `getlantern/systray`, `fyne.io/systray`, `energye/systray` all require CGO (stated in each library's own docs)

### Secondary (MEDIUM confidence)

- Pulover's Macro Creator official docs — Main Window, Settings/portable INI mode (competitor UX reference)
- SikuliX Pattern docs — similarity 0-1, default 0.7, exact 0.99; SikuliX Match docs (competitor image-match reference)
- TinyTask / macro tool comparisons — competitor landscape (review site, corroborated across multiple pages)
- AHK Numpad0/NumpadIns/NumLock community threads (consistent across multiple independent threads)
- Win32 API guidance (RegisterHotKey vs WH_KEYBOARD_LL, SendInput, numpad/NumLock name families) — corroborated via Microsoft Learn + AHK docs/community

---

*Research completed: 2026-05-18*
*Ready for roadmap: yes*
