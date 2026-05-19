# Phase 2: Hook Engine - Context

**Gathered:** 2026-05-19
**Status:** Ready for planning

<domain>
## Phase Boundary

Build and harden the product's spine **in isolation**: the global keyboard
hook that detects modifier+numpad triggers and the panic key, dispatches a
sequence to an off-hook worker, enforces run-once / single-flight, fires while
any other application is focused, and behaves correctly regardless of NumLock
state — fast enough that the hook is never silently dropped, with auto re-arm
if it is.

Covers requirements **TRIG-01** (per-binding modifier+numpad trigger),
**TRIG-02** (fires while another app is focused / global background),
**TRIG-03** (NumLock-state independent), **TRIG-04** (run-once per press,
auto-repeat suppressed, single-flight), **SAFE-01** (global panic key aborts a
running sequence).

In scope: hook install/lifecycle + watchdog, trigger matching, panic/abort
signalling contract, the off-hook worker dispatch + single-flight gate, and a
machine-observable "hooks lost" state.

Out of this phase: the actual input synthesis / step execution (Phase 3
injector + Phase 4 sequence engine — this phase dispatches to a worker stub
and defines the abort/modifier-release *contract* only), image-click (Phase 5),
the tray UI and a user-facing "hooks lost" indicator (Phase 6 — Phase 2
exposes the state programmatically + a MsgBox/log signal), and binding
*editing* (Phase 6). Trigger config is read from the Phase 1 `Cfg` model;
authoring it is later.

</domain>

<decisions>
## Implementation Decisions

### Hook Architecture & Threading Model
- Hook mechanism: **AHK-native keyboard hook** (`Hotkey()` / `#HotIf` +
  `InstallKeybdHook`, hook hotkeys via the `$` prefix). AHK's keyboard hook
  *is* a `WH_KEYBOARD_LL` hook — CLAUDE.md mandates AHK built-in primitives
  ("no glue code against raw Win32"). Do **not** hand-roll
  `SetWindowsHookEx(WH_KEYBOARD_LL)` via DllCall and do not spawn a separate
  hook process.
- "Never silently dropped" is met by **discipline, not a separate OS thread**:
  hook/hotkey handlers do *zero* meaningful work — they only set an atomic
  state flag and (for a trigger) hand a one-slot job to the worker, returning
  to the OS in microseconds so the low-level hook callback never approaches
  `LowLevelHooksTimeout`. No file I/O, no `Sleep`, no `Send`, no JSON, no
  `MsgBox` inside a hook handler.
- Sequence execution runs **off-hook**: a single worker pseudo-thread
  (SetTimer/`Critical`-managed) drains the one-slot job. The hook only flips
  run/abort flags; the worker is the only place a sequence body executes.
  (Phase 2 ships a worker *stub* that proves dispatch + single-flight + abort;
  real step execution is Phase 4.)
- Hook-loss detection & re-arm: a **low-frequency watchdog timer** plus a
  heartbeat the hook updates; if the hook is found uninstalled/stale, auto
  re-install it and set a machine-observable **`HooksLost` state flag** and
  emit a MsgBox/log signal. The user-facing tray "hooks lost" indicator is
  Phase 6 (consumes this flag); Phase 2 owns the detection + state + re-arm.

### Trigger Matching (NumLock-safe, modifier+numpad)
- Match by **scancode + extended-key flag**, never `vkCode` alone (SC-2,
  CLAUDE.md). Bind **both** numpad name families to the same handler — the
  NumLock-ON names (`Numpad0..Numpad9`, `NumpadDot`, `NumpadEnter`, …) **and**
  the NumLock-OFF names (`NumpadIns`, `NumpadEnd`, `NumpadHome`, `NumpadDel`,
  `NumpadClear`, arrows, `NumpadPgUp/PgDn`, …) — so triggers fire regardless of
  NumLock state (TRIG-03).
- Every binding **requires exactly one** modifier (Ctrl **or** Alt **or**
  Shift) plus a numpad key. Bare numpad keys (no modifier) **always pass
  through untouched** to the focused app — this is the anti-clobber rule
  (SC-1, PROJECT.md key decision; modifier-less bindings are Out of Scope).
- Bindable numpad keys = the **full discrete numpad cluster**: Numpad0–9,
  NumpadDot, NumpadDiv, NumpadMult, NumpadSub, NumpadAdd, NumpadEnter.
- Modifier semantics: left/right are the **same logical modifier**
  (`Ctrl == LCtrl|RCtrl`, etc.). **Exactly one** modifier must be down — a
  precise combo: extra modifiers held alongside ⇒ **no match** (the keys then
  follow normal pass-through rules).

### Panic Key & Abort Semantics
- Panic key default: **Pause/Break**, registered as a hook hotkey (`$`
  semantics) so the app under test can never swallow it and it fires even
  during a running send. The key is fixed for Phase 2; making it
  user-configurable is deferred (later phase).
- **Pause/Break scancode-quirk handling (RESEARCH NOTE 2, user-decided
  2026-05-19):** register **BOTH `$Pause` AND `$CtrlBreak`** to the panic
  handler — while Ctrl is held, Pause emits the CtrlBreak keycode, so
  `$CtrlBreak` is required for panic to fire with Ctrl down (KeyList.htm
  quirk). The inverse edge (Ctrl+NumLock impersonates Pause and could
  *spuriously* abort) is **accepted as documented behavior — no extra
  disambiguation guard**: it requires a contrived Ctrl+NumLock action, a
  spurious abort is fail-safe (it only stops input, never mis-clicks), and any
  scancode disambiguation risks suppressing a *real* panic, which violates
  "panic must win unconditionally" (CLAUDE.md). The operator protocol must
  test panic (a) alone, (b) during a running sequence, (c) with Ctrl held,
  and (d) record the Ctrl+NumLock interaction as a known/accepted edge.
- Abort propagation: the panic handler sets a **global atomic abort flag
  synchronously inside the hook callback** and **swallows the key** (SC-4).
  The worker checks the abort flag **between every step and inside/around
  waits**; per-`SendInput` batches are kept small so abort latency stays low
  (CLAUDE.md panic strategy).
- Effect on in-flight input: abort stops dispatching further steps
  immediately. Phase 2 **defines the contract** that any modifier keys the
  injector pressed must be released on abort (no stuck Ctrl/Alt/Shift); the
  actual key-release implementation lands in Phase 3 (injector). The worker
  stub honors the abort flag and exposes the release hook point.
- Panic when idle: **always armed**. When no sequence is running it is a
  swallowed no-op (never falls through to the focused app) — predictable and
  unconditional (CLAUDE.md: "the panic key must win unconditionally").

### Run-Once / Single-Flight & Re-trigger Policy
- Auto-repeat suppression: a held trigger fires **exactly once** — act only on
  the initial key-**down edge**; ignore OS auto-repeat until the key-up
  transition (TRIG-04).
- Re-trigger while a sequence runs: **single-flight gate** — any trigger
  pressed while a sequence is running is **ignored (dropped, not queued)**.
- Concurrency: **one global sequence at a time** — while one runs, *all*
  triggers (same or different binding) are ignored; only the panic key is
  honored.
- Matched trigger is **swallowed** (consumed — never leaks the combo into the
  app under test). Unmatched keys (including bare numpad and non-trigger
  combos) **pass through untouched**.

### Claude's Discretion
- Internal module/function decomposition, the exact atomic-flag mechanism
  (e.g. a `global` + `Critical`), watchdog interval and heartbeat staleness
  threshold, the worker-stub shape, how trigger definitions are indexed from
  the `Cfg` model for O(1) hook-time lookup, exact log/MsgBox wording for
  `HooksLost`, and the dynamic `Hotkey()` registration strategy (per-binding
  vs a single dispatch hotkey) are at Claude's discretion within the decisions
  above — provided no non-trivial work ever runs inside a hook callback.

</decisions>

<code_context>
## Existing Code Insights

### Reusable Assets
- `src/WinMouse.ahk` (Phase 1, 295 lines) — the single main module. Linear
  bootstrap: verbatim DPI block first, `#Include ..\lib\cJson.ahk`,
  `CfgPath := A_ScriptDir "\winmouse.config.json"`,
  `global Cfg := { version: 1, bindings: [] }`, `LoadConfig(CfgPath)` at
  startup, then a marker. The hook engine attaches to this same module and
  reads triggers from the in-memory `Cfg.bindings` model.
- `LoadConfig`/`BackupCorrupt`/`SaveConfig` (Phase 1) — config contract; the
  hook engine consumes `Cfg` but does not change persistence.
- `scripts/check-foundation.sh` (Phase 1) — static-gate pattern to extend with
  hook-engine source assertions (no AHK runtime on this Linux box; same
  proof-substitute model). `scripts/check-spike.sh` must stay green.
- `docs/PHASE1-TEST-PROTOCOL.md` — operator-protocol pattern to mirror for the
  on-target hook behavioral criteria (focus-stealing, NumLock, panic timing,
  30-min soak — all `human_needed`).

### Established Patterns
- AHK v2, `#Requires AutoHotkey v2.0`, `#SingleInstance Force`, runtime DPI
  probe first, no static Ahk2Exe directives. Linux dev box: NO AHK, NO Wine —
  source + static gate + operator protocol; behavioral truth is `human_needed`
  (Phase 0/1 precedent — static green is NOT the phase gate).
- Map/object models (`Cfg := { version, bindings }`), `try/catch as e`,
  modal `MsgBox` for surfaced errors (no tray/UI until Phase 6).

### Integration Points
- Reads triggers from the Phase 1 `Cfg.bindings` model.
- Defines the **worker dispatch + abort/modifier-release contract** that
  Phase 3 (injector) and Phase 4 (sequence engine) implement against.
- Exposes the `HooksLost` state that Phase 6 (tray UI) will surface.
- Extends `build.bat` only if new `#Include`s are added (single-exe must hold).

</code_context>

<specifics>
## Specific Ideas

- Hook handlers are sub-millisecond: flag-set + one-slot dispatch only; never
  Sleep/Send/IO/MsgBox/JSON inside a hook callback.
- Both numpad NumLock name families bound to one handler (NumLock-independent).
- Exactly-one-modifier precise combo; bare numpad always passes through.
- Panic = Pause/Break, `$` hook hotkey, synchronous abort-flag set + swallow,
  always armed (no-op-but-swallowed when idle).
- Single-flight: one global sequence; re-triggers dropped (not queued); only
  panic honored mid-sequence.
- Watchdog + heartbeat → auto re-arm + `HooksLost` state flag (+ MsgBox/log).
- Worker is a Phase-2 stub proving dispatch/single-flight/abort; real steps =
  Phase 4. Modifier-release-on-abort is a contract here, implemented Phase 3.

</specifics>

<deferred>
## Deferred Ideas
- Actual input synthesis / step execution (Phase 3 injector, Phase 4 engine).
- User-configurable panic key (later phase — Phase 2 fixes it to Pause/Break).
- Tray "hooks lost" visual indicator and running indicator (Phase 6 — consumes
  the Phase 2 `HooksLost` state).
- Binding/trigger authoring & editing UI (Phase 6).
- Image-click and the IMG-05 bounded wait-for-appearance (Phase 5).
- Multi-sequence concurrency / queueing (explicitly rejected — single-flight).
</deferred>
