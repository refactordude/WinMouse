# Architecture Research

**Domain:** Portable Windows background hotkey-macro / input-automation tool (QA testing) — single self-contained `.exe` + sidecar config, standard user, Win10 LTSB 2016 (~1607-era APIs)
**Researched:** 2026-05-18
**Confidence:** HIGH (all four critical-risk claims verified against Microsoft Learn; component decomposition is conventional for this tool class — MEDIUM-HIGH)

---

## Standard Architecture

This tool class (AutoHotkey, AutoIt, PuloversMacroCreator, custom QA harnesses) converges on a recognizable shape: a **single-process, multi-threaded native app** with a fast input-capture front end, a serialized execution back end, and an isolated UI. The non-negotiable structural fact that drives everything: **a low-level Windows hook callback runs on the thread that installed it and must return in well under the system timeout (max 1000 ms on Win10 1709+; on Win7+ a hook that times out is silently removed with no notification)** ([Microsoft Learn — LowLevelKeyboardProc](https://learn.microsoft.com/en-us/windows/win32/winmsg/lowlevelkeyboardproc)). For a tool "left armed all day," a silently dead hook is a catastrophic, invisible failure mode. Therefore the hook thread must do *almost nothing* and hand work off.

### System Overview

```
┌──────────────────────────────────────────────────────────────────────┐
│                          UI LAYER (UI thread)                         │
├──────────────────────────────────────────────────────────────────────┤
│  ┌──────────────┐  ┌──────────────────┐  ┌────────────────────────┐   │
│  │ Tray Icon /  │  │  Bindings Window │  │  Coordinate-Capture    │   │
│  │ Context Menu │  │  (CRUD + step    │  │  Mode (point + hotkey  │   │
│  │              │  │   builder)       │  │   → record X,Y)        │   │
│  └──────┬───────┘  └────────┬─────────┘  └───────────┬────────────┘   │
│         │                   │ in-memory model         │               │
├─────────┼───────────────────┼─────────────────────────┼───────────────┤
│         ▼                   ▼                          ▼               │
│  ┌────────────────────────────────────────────────────────────────┐   │
│  │              CONFIG STORE  (load on start / save on edit)        │   │
│  │              bindings model  ←  serialize  →  sidecar file       │   │
│  └────────────────────────────────────────────────────────────────┘   │
├──────────────────────────────────────────────────────────────────────┤
│                       INPUT LAYER (hook thread)                       │
│  ┌────────────────────────────────────────────────────────────────┐   │
│  │  WH_KEYBOARD_LL + WH_MOUSE_LL  →  Hook Callback                  │   │
│  │  • drop injected events (LLKHF_INJECTED)  ← re-entrancy guard    │   │
│  │  • PANIC match → set abort flag, signal, eat key  (synchronous)  │   │
│  │  • binding match → enqueue trigger, eat key, return immediately  │   │
│  └───────────────────────────┬────────────────────────────────────┘   │
├──────────────────────────────┼───────────────────────────────────────┤
│                  EXECUTION LAYER (single worker thread)                │
│  ┌───────────────────────────▼────────────────────────────────────┐   │
│  │  Dispatcher (serialized queue, depth-1, ignore-if-busy)          │   │
│  │      ↓                                                           │   │
│  │  Sequence Engine  — iterate steps, check abort between each      │   │
│  │      ├─ Click step      → Input Injector (SendInput)             │   │
│  │      ├─ Type / Key step → Input Injector (SendInput scancode)    │   │
│  │      ├─ Delay step      → interruptible wait (abort-aware)       │   │
│  │      └─ Image-click step→ Image Matcher → Input Injector         │   │
│  └──────────────────────────────────────────────────────────────────┘ │
└──────────────────────────────────────────────────────────────────────┘

         PANIC FLAG  ── written by hook thread, read by worker between
                        every step and inside every wait ───────────────►
```

### Component Responsibilities

| Component | Responsibility | Typical Implementation |
|-----------|----------------|------------------------|
| **Hook / Trigger Detector** | Install `WH_KEYBOARD_LL` (+ `WH_MOUSE_LL` only if mouse-button triggers are ever added; not required for v1). Inspect every keystroke, drop injected ones, match modifier+numpad against binding table and the panic key. Decide swallow vs pass-through. **Must return fast.** | `SetWindowsHookEx` on a dedicated thread with its own `GetMessage` loop. Callback does table lookup only — no I/O, no allocation-heavy work. |
| **Dispatcher** | Receive a trigger from the hook thread, enforce "exactly once per press" and "ignore new trigger while a sequence is running" (depth-1, no queueing of overlapping runs in v1). Own the worker thread lifecycle. | Lock-free flag / single-slot mailbox + condition variable, or a 1-capacity channel. `is_running` atomic gates re-entry. |
| **Sequence Engine** | Execute the ordered step list for one binding, top to bottom, exactly once. Check the abort flag *before each step and inside every wait*. Stop the whole sequence on first failure (image not found) or abort. | Simple interpreter loop over a `Vec<Step>` enum. No threads spawned per step. |
| **Input Injector** | Synthesize keyboard/mouse input. The *only* component that calls `SendInput`. Centralizes scancode/NumLock and absolute-coordinate normalization. | `SendInput` with `KEYEVENTF_SCANCODE`; mouse with `MOUSEEVENTF_ABSOLUTE \| MOUSEEVENTF_VIRTUALDESK` over normalized virtual-desktop coords. |
| **Image Matcher** | Single-shot: capture the screen (or virtual desktop), template-match the user PNG once, return best match + score or "not found." No retry loop in v1. | GDI/`BitBlt` (or DXGI Desktop Duplication if available on LTSB 1607 — verify; GDI is the safe floor) → in-memory bitmap → normalized cross-correlation / template match. |
| **Config Store** | Load bindings on startup; serialize on every edit (save-on-edit). Own the canonical in-memory bindings model the UI and hook table derive from. Atomic write (temp + rename) so a crash never truncates config. | Single file beside the `.exe` (resolve path from the module path, **not** CWD). Human-readable text format. |
| **UI / Tray** | System-tray icon + menu (Open, Exit). Modeless bindings window: list, add/edit/delete bindings; step builder; "capture coordinate" affordance. Pushes model changes to Config Store and rebuilds the hook's binding table. | Win32 `Shell_NotifyIcon` + a dialog/window on the UI thread with its own message pump. Never touches `SendInput` or the hook callback directly. |
| **Coordinate Capture** | A transient mode: user points at a target, presses the capture hotkey, tool records the *virtual-desktop* cursor position to feed into a Click step. | Reuses the hook (a reserved capture hotkey) → `GetCursorPos` → write into the step being edited. Must use the same DPI/coordinate space as injection. |

**Boundary rules (enforce these in code review):**
- `SendInput` is called **only** from the Input Injector. Nothing else synthesizes input.
- The hook callback **never** calls `SendInput`, never blocks, never does file I/O, never allocates heavily.
- The UI thread **never** runs sequence steps and **never** owns the hook.
- The worker thread **never** touches UI controls (post messages to the UI thread instead).
- The panic abort flag is the only piece of state the hook thread and worker thread both touch directly (atomic).

---

## Recommended Project Structure

Stack-agnostic (native Win32; portable single-exe constraint rules out a runtime-dependent stack — see STACK.md). Folder names illustrative:

```
src/
├── main              # entry point, DPI awareness call, thread bootstrap, lifecycle
├── input/
│   ├── hook          # SetWindowsHookEx install/teardown, dedicated thread + msg loop
│   ├── matcher       # modifier+scancode → binding lookup, panic match, injected filter
│   └── injector      # SendInput wrapper: scancode keys, absolute virtual-desktop mouse
├── engine/
│   ├── dispatcher    # trigger intake, single-flight gate, worker lifecycle
│   ├── sequence      # step interpreter loop, abort checks
│   └── steps         # Step enum + per-step execution (click/type/key/delay/image)
├── image/
│   ├── capture       # screen / virtual-desktop grab
│   └── template      # single-shot match, score threshold, fail-fast
├── config/
│   ├── model         # Binding / Step in-memory types (the canonical model)
│   └── store         # load/parse, atomic save, path-beside-exe resolution
├── ui/
│   ├── tray          # Shell_NotifyIcon, context menu
│   ├── window        # bindings list + step builder (modeless)
│   └── capture_mode  # coordinate-capture interaction
└── platform          # Win32 FFI bindings, error mapping, DPI helpers
```

### Structure Rationale

- **`input/` isolated from `engine/`:** the hook has hard real-time-ish constraints; keeping it physically separate prevents accidentally adding slow work to the callback path.
- **`injector` is a single chokepoint:** all scancode/NumLock/multi-monitor correctness lives in one file — the hardest correctness bugs are localized and unit-testable.
- **`config/model` separate from `config/store`:** the model is shared by UI, dispatcher table, and capture; serialization format can change without touching consumers.
- **`engine/steps` as an enum + dispatch:** adding step types later (v2 drag/scroll) is a closed extension point, not a cross-cutting change.

---

## Architectural Patterns

### Pattern 1: Fast-Hook + Hand-Off (the central pattern)

**What:** The hook callback does only constant-time work — filter injected events, look up the key in the binding/panic table — then either swallows the key and signals the worker, or calls `CallNextHookEx` and returns. All real work happens on the worker thread.
**When to use:** Mandatory for any low-level Windows hook in a long-lived process.
**Trade-offs:** Adds a thread boundary and a queue; in exchange the hook can never time out and get silently removed. Non-negotiable here.

```
LowLevelKeyboardProc(code, wParam, lParam):
    if code == HC_ACTION:
        ev = *(KBDLLHOOKSTRUCT*)lParam
        if ev.flags & LLKHF_INJECTED:          # our own SendInput → ignore
            return CallNextHookEx(...)
        vk = normalize_numpad(ev.vkCode, ev.scanCode, ev.flags)  # NumLock-safe
        if matches_panic(vk, modifier_state):
            panic.store(true); signal_worker(); return 1   # eat, preempt now
        if id := matches_binding(vk, modifier_state):
            post_trigger(id);                   return 1   # eat, run async
    return CallNextHookEx(...)                              # pass through
```

### Pattern 2: Single-Flight Dispatcher (depth-1, ignore-if-busy)

**What:** One worker thread, one in-flight sequence. A trigger arriving while a sequence runs is dropped (v1 has no queue/loop modes — see PROJECT.md Out of Scope). Enforced by an atomic `is_running`.
**When to use:** When overlapping macro runs would be unsafe/ambiguous (true for deterministic QA replay).
**Trade-offs:** Loses rapid re-trigger; gains predictability and prevents two sequences fighting over the cursor.

### Pattern 3: Cooperative Abort via Shared Flag

**What:** A single `AtomicBool` (`panic`) written by the hook thread, polled by the worker **before every step and inside every interruptible wait**. Delays are implemented as a wait on an event/condvar with timeout (or short slices polling the flag) — never a plain uninterruptible sleep.
**When to use:** Whenever a long operation must be preemptible by a global key.
**Trade-offs:** Abort latency = longest uninterruptible operation. Keep each operation short; slice long delays. The panic key wins because the hook sets the flag *synchronously inside the callback* before the worker can advance — the hook does not depend on the worker being responsive.

```
for step in sequence.steps:
    if panic.load(): break              # abort point #1: between steps
    match step:
        Delay(ms)        => wait_interruptible(ms, &panic)   # abort-aware
        Click{x,y,btn}   => injector.click(x, y, btn)
        Type(text)       => injector.type_text(text)
        Key(combo)       => injector.key_combo(combo)
        Image{png,btn}   => match img once:
                              found  => injector.click(hit.x, hit.y, btn)
                              missing=> break                # fail-fast, no click
```

### Pattern 4: Injected-Event Re-Entrancy Guard

**What:** Every event our Input Injector produces via `SendInput` carries `LLKHF_INJECTED` in the `flags` field, and the hook *also* sees those events. The hook must early-return on `LLKHF_INJECTED` so a synthesized keystroke (e.g. typing a numpad digit) can't re-match a binding and recurse.
**When to use:** Always, when the same process both hooks and injects input.
**Trade-offs:** Side effect — the tool also ignores input injected by *other* automation tools. Acceptable for this domain. Verified: all `SendInput`/`keybd_event` output is flagged `LLKHF_INJECTED` ([Microsoft Learn — KBDLLHOOKSTRUCT](https://learn.microsoft.com/en-us/windows/win32/api/winuser/ns-winuser-kbdllhookstruct)).

### Pattern 5: Single-Owner Mutable Model + Atomic Persistence

**What:** Config Store owns the canonical bindings model. UI mutates via the store, which (a) updates the in-memory model, (b) atomically rewrites the sidecar file (write temp → fsync → rename), and (c) hands the hook thread a fresh immutable snapshot of the binding lookup table.
**When to use:** Save-on-edit persistence where a crash mid-write must not corrupt config.
**Trade-offs:** Slightly more code than in-place write; eliminates the truncated-config failure mode for an all-day tool.

---

## Data Flow

### Trigger Flow (keypress → completion / abort)

```
Physical keypress (modifier held + numpad key)
   ↓ OS input queue
WH_KEYBOARD_LL callback  [hook thread]
   ├─ LLKHF_INJECTED? ── yes ─→ CallNextHookEx, return            (ignore own input)
   ├─ NumLock-normalize vkCode from scanCode + flags
   ├─ panic match? ── yes ─→ panic=true; signal; return 1         (preempt, eat key)
   └─ binding match? ── yes ─→ enqueue(binding_id); return 1      (eat key, async)
                          no ─→ CallNextHookEx, return            (pass through)
   ↓ (single-slot handoff)
Dispatcher  [worker thread]
   ├─ is_running? ── yes ─→ drop trigger                          (single-flight)
   └─ no ─→ is_running=true; load binding's step list
   ↓
Sequence Engine  [worker thread]   — loop steps, check `panic` before each:
   Click  → Input Injector → SendInput(MOUSEEVENTF_ABSOLUTE|VIRTUALDESK)
   Type   → Input Injector → SendInput(KEYEVENTF_SCANCODE per char)
   Key    → Input Injector → SendInput(scancode down/up, 0xE0 for extended)
   Delay  → interruptible wait (wakes on panic)
   Image  → Image Matcher (1 capture, 1 match) → found: click / missing: abort
   ↓
Completion: is_running=false   |   Abort (panic): stop now, is_running=false, clear panic
```

### Configuration Flow (load / save lifecycle)

```
Startup:
  resolve path = dir_of(GetModuleFileName) + "/winmouse.<ext>"   (NOT CWD)
  file exists? ── no ─→ in-memory model = empty defaults
                  yes ─→ parse → model ; parse error ─→ keep file, start empty,
                                                         surface error in UI
  build hook binding-lookup table from model

Edit (add / edit / delete binding, in UI):
  UI mutates model via Config Store
   → Config Store: write temp file → flush → atomic rename over sidecar
   → Config Store: publish new immutable lookup table to hook thread
  (no restart required; changes are live)

Shutdown:
  no save needed (saved on every edit); uninstall hooks; remove tray icon
```

### Coordinate / DPI Flow (capture must match injection)

```
Process start: SetProcessDpiAwarenessContext(PER_MONITOR_AWARE_V2)   (do this FIRST,
              before any window/coordinate API — defines the coord space app-wide)

Capture:  user presses capture hotkey → GetCursorPos() → (vx, vy) in
          virtual-desktop pixels → store in Click step

Inject:   normalize (vx, vy) to 0..65535 over the VIRTUAL desktop:
          nx = round((vx - SM_XVIRTUALSCREEN) * 65535 / (SM_CXVIRTUALSCREEN - 1))
          ny = round((vy - SM_YVIRTUALSCREEN) * 65535 / (SM_CYVIRTUALSCREEN - 1))
          SendInput(MOUSE, MOUSEEVENTF_ABSOLUTE | MOUSEEVENTF_VIRTUALDESK, nx, ny)
```
Capture and injection **must** use the same DPI awareness and the same (virtual-desktop) coordinate basis, or clicks land off-target on multi-monitor / scaled setups ([Microsoft Learn — MOUSEINPUT](https://learn.microsoft.com/en-us/windows/win32/api/winuser/ns-winuser-mouseinput)).

---

## Scaling Considerations

This is a single-user desktop tool, not a service — "scale" = robustness over an all-day session and growth of the binding set, not concurrent users.

| Scale | Architecture Adjustments |
|-------|--------------------------|
| 1–20 bindings, hours of uptime | Linear scan of binding table in hook is fine (sub-microsecond). No changes. |
| 50–200 bindings | Pre-index bindings by (modifier-mask, scancode) into a hash map so the hook stays O(1). Still single worker. |
| Long sequences / many image steps | Image match is the cost center (full-screen capture + correlation, tens–hundreds of ms). Keep single-shot per step (already required). If perf matters later, allow an optional search-region per image step (v2). |

### Scaling Priorities

1. **First bottleneck: hook callback latency.** Anything slow added to the callback → silent hook removal → tool appears dead. Mitigation: keep the fast-hook contract; never grow the callback. This is the #1 architectural invariant.
2. **Second bottleneck: image-match time inside a sequence.** A multi-monitor full grab + template match can dominate sequence runtime and widen abort latency. Mitigation: single-shot (already mandated), capture once, and ensure the abort check sits *before* the match so panic still preempts a pending image step.

---

## Anti-Patterns

### Anti-Pattern 1: Doing work in the hook callback

**What people do:** Run the sequence, do file I/O, log, or call `SendInput` directly inside `LowLevelKeyboardProc`.
**Why it's wrong:** The callback blocks the system input pipeline; exceeding the timeout (≤1000 ms, Win10 1709+) gets the hook **silently removed on Win7+ with no error** — the tool dies invisibly mid-session ([Microsoft Learn — LowLevelKeyboardProc](https://learn.microsoft.com/en-us/windows/win32/winmsg/lowlevelkeyboardproc)). Calling `SendInput` from the hook also invites re-entrancy.
**Do this instead:** Hook does table lookup + flag/signal only; worker thread does everything else (Pattern 1).

### Anti-Pattern 2: No injected-event filter (feedback loop)

**What people do:** Hook processes every event, including ones the tool itself injects.
**Why it's wrong:** A sequence that types a numpad digit re-enters the hook, can re-match a binding, and recurses or double-fires.
**Do this instead:** Early-return on `LLKHF_INJECTED` (Pattern 4).

### Anti-Pattern 3: Numpad VK without NumLock/scancode handling

**What people do:** Match bindings on `vkCode` directly and inject with virtual keys.
**Why it's wrong:** Numpad VK depends on NumLock state — the same numpad scancode maps to `VK_NUMPAD0` or `VK_INSERT` depending on NumLock, and standard scancode→VK tables resolve numpad keys to the *non-NumLock* VK, forcing a fix-up ([michaelwda.com — extended scancodes](https://www.michaelwda.com/post/scancodes)). Triggers then misfire or fail depending on the tester's NumLock state, and injected numpad keys land wrong.
**Do this instead:** Match on **scancode + extended-key flag** (NumLock-independent) in the hook; inject with `KEYEVENTF_SCANCODE` (prefix `0xE0` for extended keys). Centralize this in the Input Injector / matcher.

### Anti-Pattern 4: Primary-monitor / non-DPI-aware coordinates

**What people do:** Capture with `GetCursorPos`, inject with `MOUSEEVENTF_ABSOLUTE` only (no `VIRTUALDESK`), and never set DPI awareness.
**Why it's wrong:** `MOUSEEVENTF_ABSOLUTE` alone maps to the **primary** monitor; without `MOUSEEVENTF_VIRTUALDESK` clicks on secondary monitors land wrong, and a non-DPI-aware process gets OS-virtualized coordinates that don't match what it captured ([Microsoft Learn — MOUSEINPUT](https://learn.microsoft.com/en-us/windows/win32/api/winuser/ns-winuser-mouseinput)).
**Do this instead:** `SetProcessDpiAwarenessContext(PER_MONITOR_AWARE_V2)` at startup before any UI/coordinate call; capture and inject in the same virtual-desktop space; use `MOUSEEVENTF_ABSOLUTE | MOUSEEVENTF_VIRTUALDESK` with virtual-desktop normalization.

### Anti-Pattern 5: Uninterruptible delays

**What people do:** Implement the Delay step as a plain blocking sleep.
**Why it's wrong:** Panic can't preempt during the sleep — a long delay makes the abort key feel broken (a hard requirement violation).
**Do this instead:** Wait on an event/condvar with timeout that the panic signal wakes, or poll the panic flag in short slices (Pattern 3).

### Anti-Pattern 6: Config path from current working directory

**What people do:** Open `winmouse.cfg` relative to CWD.
**Why it's wrong:** A portable tool launched from a shortcut, another folder, or autostart has an unpredictable CWD → config silently not found, bindings "lost."
**Do this instead:** Resolve config path from `GetModuleFileName` directory (beside the `.exe`). Write atomically (temp + rename).

---

## Integration Points

### External Services

None. Fully offline, single-process, no network, no IPC. (A deliberate strength for a locked-down LTSB target.)

### OS Integration Surfaces (the real "external" risk)

| Surface | Integration Pattern | Notes / Gotchas |
|---------|---------------------|-----------------|
| Low-level keyboard hook | `SetWindowsHookEx(WH_KEYBOARD_LL)` on dedicated thread w/ msg loop | Hook proc must beat the timeout; silently removed on Win7+ if slow. No re-install notification — consider a watchdog that re-installs if the hook handle is lost. |
| Input injection | `SendInput` (keyboard scancode; mouse absolute+virtualdesk) | Cannot drive elevated/UAC windows or session-0 dialogs from a standard-user process — acceptable: QA targets here are standard-user apps. Confirm targets aren't elevated. |
| Screen capture | GDI `BitBlt` over virtual desktop (safe floor for LTSB 1607) | DXGI Desktop Duplication may exist on 1607 but is fragile across RDP/secure desktop; GDI is the reliable baseline. Capture cannot see the secure desktop (UAC) — by design. |
| Tray + window | `Shell_NotifyIcon` + standard window/dialog on UI thread | Keep UI message pump independent of the hook thread's pump. |
| DPI / multi-monitor | `SetProcessDpiAwarenessContext(PER_MONITOR_AWARE_V2)` at startup | Available on Win10 1607+? PER_MONITOR_AWARE_V2 is 1703+. On 1607 LTSB fall back to `SetProcessDpiAwareness(PROCESS_PER_MONITOR_DPI_AWARE)` (1.x, Win8.1+) or a manifest. **VERIFY available API on the exact LTSB build during Phase that touches coordinates.** |

### Internal Boundaries

| Boundary | Communication | Notes |
|----------|---------------|-------|
| Hook thread → Dispatcher | Single-slot async post + condvar/event signal | One-way. Hook never waits on the worker. |
| Hook thread ↔ Worker | Shared `AtomicBool panic` (+ wake event) | Only shared mutable state across these two threads. |
| UI thread → Config Store | Direct call (same or via post) | UI never calls SendInput / never owns hook. |
| Config Store → Hook thread | Publish immutable lookup-table snapshot | Rebuild on every edit; hook reads latest snapshot lock-free (atomic pointer / RCU-style swap). |
| Worker → UI | Post message to UI thread | Worker never touches HWND/controls directly. |

---

## Build Order (Dependency-Ordered) — for Roadmap Phase Sequencing

Ordered so each stage produces something testable and de-risks the hardest integration as early as possible. Hardest, highest-architectural-leverage work (hook + injector + panic) comes **before** the UI, because the threading contract constrains everything else.

1. **Project skeleton + portable build + DPI awareness bootstrap.**
   Single self-contained `.exe`, no runtime dependency; set DPI awareness at startup; config-path-beside-exe resolution. *Proves the deployment constraint and the coordinate-space foundation. Depends on: nothing.*

2. **Input Injector (SendInput wrapper).**
   Mouse absolute click over virtual desktop; keyboard via scancode incl. extended (`0xE0`) and text typing. *Built first because every later step type depends on it and it owns the multi-monitor/scancode correctness. Depends on: 1. Testable standalone (script-drive it).*

3. **Hook + Trigger Detector + fast-hook contract + injected-event filter.**
   `WH_KEYBOARD_LL` on a dedicated thread; NumLock-safe scancode matching; `LLKHF_INJECTED` early-return; swallow vs pass-through. *The central architectural risk; validate the fast-hook + no-feedback-loop invariants in isolation. Depends on: 1 (and 2 to test the feedback-loop guard).*

4. **Dispatcher + Sequence Engine + Panic abort, with click/type/key/delay steps.**
   Single-flight gate, step interpreter, interruptible delays, panic flag preempts mid-sequence. Wire hook → dispatcher → engine → injector end to end (hard-coded bindings ok). *First fully working trigger→sequence→abort path. Depends on: 2, 3.*

5. **Config Store (model + atomic load/save) and hook-table rebuild.**
   Replace hard-coded bindings with persisted ones; atomic write; live table refresh. *Depends on: 4 (needs the model the engine consumes).*

6. **Image-click step (capture + single-shot match + fail-fast) + Coordinate-capture mode.**
   Screen/virtual-desktop capture, one match, abort-on-miss; capture hotkey records virtual-desktop X,Y into a step. *Heaviest subsystem, isolated as its own step type behind the stable engine. Depends on: 2, 4 (and the same coord space from 1).*

7. **UI: tray + bindings window + step builder.**
   CRUD over bindings, drive Config Store, wire coordinate-capture affordance. *Last: it consumes the stable model and engine; building it earlier would invite UI threads to leak into the hook/worker contracts. Depends on: 5, 6.*

**Ordering rationale:** (a) the fast-hook/no-feedback-loop/panic-wins threading contract is the dominant architectural risk and must be proven before UI work hardens around it; (b) the Input Injector is a leaf dependency for every step type and must exist first; (c) image-click is the heaviest, riskiest subsystem and is deliberately deferred behind a stable engine so its failure modes don't entangle core trigger flow; (d) Config Store sits between engine and UI so the UI is built against a persisted model, not a moving target. **Flag for deeper phase-level research:** stages 3, 6, and the DPI API availability in 1 (exact LTSB 1607 build API surface for `SetProcessDpiAwarenessContext`/Per-Monitor-V2, and DXGI-vs-GDI capture on that build).

---

## Sources

- [Microsoft Learn — LowLevelKeyboardProc callback](https://learn.microsoft.com/en-us/windows/win32/winmsg/lowlevelkeyboardproc) — hook timeout (≤1000 ms Win10 1709+), silent removal on Win7+, "use a dedicated thread / prefer raw input" guidance — **HIGH**
- [Microsoft Learn — KBDLLHOOKSTRUCT](https://learn.microsoft.com/en-us/windows/win32/api/winuser/ns-winuser-kbdllhookstruct) — `LLKHF_INJECTED` set on all synthesized input; re-entrancy guard basis — **HIGH**
- [Microsoft Learn — MOUSEINPUT](https://learn.microsoft.com/en-us/windows/win32/api/winuser/ns-winuser-mouseinput) — `MOUSEEVENTF_ABSOLUTE` maps to primary monitor; `MOUSEEVENTF_VIRTUALDESK` for full virtual desktop; 0–65535 normalization — **HIGH**
- [Microsoft Learn — KEYBDINPUT](https://learn.microsoft.com/en-us/windows/win32/api/winuser/ns-winuser-keybdinput) — `KEYEVENTF_SCANCODE` semantics; SendInput cannot reach elevated apps without uiAccess — **HIGH**
- [Microsoft Learn — DPI_AWARENESS_CONTEXT](https://learn.microsoft.com/en-us/windows/win32/hidpi/dpi-awareness-context) — Per-Monitor-V2 context and version availability — **HIGH** (version floor on exact LTSB build to verify in-phase — MEDIUM)
- [michaelwda.com — Extended scancodes in SendInput](https://www.michaelwda.com/post/scancodes) — numpad VK / NumLock fix-up, extended-key `0xE0` prefix — **MEDIUM** (corroborated by Microsoft KEYBDINPUT)
- [Microsoft Learn — Hooks Overview](https://learn.microsoft.com/en-us/windows/win32/winmsg/about-hooks) — hook thread/message-loop model — **HIGH**

---
*Architecture research for: portable Windows background hotkey-macro / input-automation tool (QA)*
*Researched: 2026-05-18*
