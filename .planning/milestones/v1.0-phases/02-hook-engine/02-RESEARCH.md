# Phase 2: Hook Engine - Research

**Researched:** 2026-05-19
**Domain:** AutoHotkey v2 global keyboard hook, hotkey hook semantics, NumLock-safe numpad matching, non-blocking hook discipline, hook-loss watchdog, panic/abort signalling
**Confidence:** HIGH (every load-bearing claim is from the official AutoHotkey v2 docs GitHub source repo + Microsoft Win32 docs; the few empirical/behavioral items are flagged LOW and routed to the operator protocol)

## Summary

Phase 2 builds the product spine: a global AHK-native keyboard hook that detects exactly-one-modifier + numpad triggers and a Pause/Break panic key, fires while any other app is focused, is NumLock-state-independent, runs each trigger exactly once per physical press, single-flights one sequence at a time, and self-heals if Windows silently drops the hook. All seven concrete HOW questions resolve cleanly against the official v2 docs. The locked CONTEXT.md decisions are sound and implementable as written, with **four RESEARCH NOTES** the planner/user must see before planning (none require overriding a locked decision; they refine the *how*).

The single most important external fact: **on Windows 7+ (so on the 1607 LTSB target), if a low-level keyboard hook callback exceeds `LowLevelHooksTimeout` the OS silently removes the hook and "there is no way for the application to know whether the hook is removed"** [CITED: MicrosoftDocs/win32 lowlevelkeyboardproc.md]. This is the entire reason for the "zero work in the hook handler" discipline and the watchdog — and it also constrains *how* the watchdog can detect loss (you cannot ask "is my hook still installed?"; you must infer it).

**Primary recommendation:** Use static double-colon `$`-prefixed hook hotkeys generated/registered from `Cfg.bindings`, with **both NumLock name families bound to one shared handler per binding**, the handler doing only an atomic-flag set + one-slot job handoff under `Critical -1`, an off-hook `SetTimer` worker draining the single slot, a low-frequency heartbeat-vs-watchdog comparison that triggers `InstallKeybdHook(true, true)` (Force re-arm) on staleness, and `$Pause` as the always-armed panic hotkey writing a global abort flag synchronously. Behavioral truth stays `human_needed` (Phase 0/1 precedent — no AHK toolchain on the Linux box).

<user_constraints>
## User Constraints (from 02-CONTEXT.md)

### Locked Decisions

**Hook Architecture & Threading Model**
- Hook mechanism: **AHK-native keyboard hook** (`Hotkey()` / `#HotIf` + `InstallKeybdHook`, hook hotkeys via the `$` prefix). AHK's keyboard hook *is* a `WH_KEYBOARD_LL` hook. Do **not** hand-roll `SetWindowsHookEx(WH_KEYBOARD_LL)` via DllCall and do not spawn a separate hook process.
- "Never silently dropped" is met by **discipline, not a separate OS thread**: hook/hotkey handlers do *zero* meaningful work — they only set an atomic state flag and (for a trigger) hand a one-slot job to the worker, returning to the OS in microseconds. No file I/O, no `Sleep`, no `Send`, no JSON, no `MsgBox` inside a hook handler.
- Sequence execution runs **off-hook**: a single worker pseudo-thread (SetTimer/`Critical`-managed) drains the one-slot job. The hook only flips run/abort flags. Phase 2 ships a worker *stub* (proves dispatch + single-flight + abort; real step execution is Phase 4).
- Hook-loss detection & re-arm: a **low-frequency watchdog timer** plus a heartbeat the hook updates; if the hook is found uninstalled/stale, auto re-install it and set a machine-observable **`HooksLost` state flag** and emit a MsgBox/log signal. Tray indicator is Phase 6.

**Trigger Matching (NumLock-safe, modifier+numpad)**
- Match by **scancode + extended-key flag**, never `vkCode` alone. Bind **both** numpad name families to the same handler — NumLock-ON names (`Numpad0..Numpad9`, `NumpadDot`, `NumpadEnter`, …) **and** NumLock-OFF names (`NumpadIns`, `NumpadEnd`, `NumpadHome`, `NumpadDel`, `NumpadClear`, arrows, `NumpadPgUp/PgDn`, …) so triggers fire regardless of NumLock (TRIG-03).
- Every binding **requires exactly one** modifier (Ctrl **or** Alt **or** Shift) plus a numpad key. Bare numpad keys (no modifier) **always pass through untouched** (anti-clobber, SC-1).
- Bindable numpad keys = full discrete numpad cluster: Numpad0–9, NumpadDot, NumpadDiv, NumpadMult, NumpadSub, NumpadAdd, NumpadEnter.
- Modifier semantics: left/right are the **same logical modifier** (`Ctrl == LCtrl|RCtrl`, etc.). **Exactly one** modifier must be down — extra modifiers held alongside ⇒ **no match** (keys then follow normal pass-through).

**Panic Key & Abort Semantics**
- Panic key default: **Pause/Break**, registered as a hook hotkey (`$`) so the app under test can never swallow it; fires even during a running send. Fixed for Phase 2 (user-configurable deferred).
- Abort propagation: panic handler sets a **global atomic abort flag synchronously inside the hook callback** and **swallows the key** (SC-4). Worker checks the abort flag **between every step and inside/around waits**; per-`SendInput` batches kept small.
- Effect on in-flight input: abort stops dispatching further steps immediately. Phase 2 **defines the contract** that modifier keys the injector pressed must be released on abort (no stuck Ctrl/Alt/Shift); actual key-release lands Phase 3. Worker stub honors the abort flag and exposes the release hook point.
- Panic when idle: **always armed**. When no sequence runs it is a swallowed no-op (never falls through to the focused app).

**Run-Once / Single-Flight & Re-trigger Policy**
- Auto-repeat suppression: a held trigger fires **exactly once** — act only on the initial key-**down edge**; ignore OS auto-repeat until the key-up transition (TRIG-04).
- Re-trigger while a sequence runs: **single-flight gate** — any trigger pressed while running is **ignored (dropped, not queued)**.
- Concurrency: **one global sequence at a time** — while one runs, *all* triggers ignored; only panic honored.
- Matched trigger is **swallowed**. Unmatched keys (bare numpad, non-trigger combos) **pass through untouched**.

### Claude's Discretion
- Internal module/function decomposition, the exact atomic-flag mechanism (e.g. a `global` + `Critical`), watchdog interval and heartbeat staleness threshold, the worker-stub shape, how trigger definitions are indexed from the `Cfg` model for O(1) hook-time lookup, exact log/MsgBox wording for `HooksLost`, and the dynamic `Hotkey()` registration strategy (per-binding vs a single dispatch hotkey) — provided **no non-trivial work ever runs inside a hook callback**.

### Deferred Ideas (OUT OF SCOPE)
- Actual input synthesis / step execution (Phase 3 injector, Phase 4 engine).
- User-configurable panic key (later phase — Phase 2 fixes it to Pause/Break).
- Tray "hooks lost" visual indicator and running indicator (Phase 6 — consumes the Phase 2 `HooksLost` state).
- Binding/trigger authoring & editing UI (Phase 6).
- Image-click and the IMG-05 bounded wait-for-appearance (Phase 5).
- Multi-sequence concurrency / queueing (explicitly rejected — single-flight).
</user_constraints>

<phase_requirements>
## Phase Requirements

| ID | Description | Research Support |
|----|-------------|------------------|
| TRIG-01 | Per-binding modifier (Ctrl/Alt/Shift) + numpad-key combination as trigger | Q1: AHK modifier symbols `^ ! +`, left/right neutralization via `<^>^` duplicate hotkeys or `*`-free precise combos; Q2: numpad key names. A single shared named-function handler registered per binding via `Hotkey()` from `Cfg.bindings`. |
| TRIG-02 | Trigger fires while another app is focused (global background) | Q1/Q4: `$`/`#UseHook` forces the WH_KEYBOARD_LL keyboard hook (a global low-level hook), which fires regardless of focus; `RegisterHotkey` would also be global but the design requires hook semantics for swallow+panic. |
| TRIG-03 | Triggers work regardless of NumLock state | Q2: KeyList documents the dual name families (`Numpad1`/`NumpadEnd`, …); binding **both** names to one handler is the documented idiomatic NumLock-independent construct. |
| TRIG-04 | Runs exactly once per press (auto-repeat suppressed; re-trigger ignored while running) | Q3: `#MaxThreadsPerHotkey 1` (default) ignores re-presses while the handler thread runs; a pressed-edge guard set + single-flight `Running` flag enforce one-shot + drop-on-busy WITHOUT `KeyWait` inside the hook. |
| SAFE-01 | Global panic key immediately aborts a running sequence, incl. during a wait/delay | Q6: `$Pause` is a hookable always-armed hotkey; handler writes a `global Abort` flag synchronously; off-hook worker polls it between steps and inside bounded waits. |
</phase_requirements>

## Standard Stack

This phase adds **no new libraries** — it is pure AutoHotkey v2 language/runtime primitives layered onto the existing `src/WinMouse.ahk`. CLAUDE.md mandates AHK built-ins ("no glue code against raw Win32"); CONTEXT.md forbids hand-rolled `SetWindowsHookEx`.

### Core
| Primitive | Source | Purpose | Why Standard |
|-----------|--------|---------|--------------|
| `Hotkey()` function | AHK v2 built-in | Register trigger + panic hotkeys dynamically from `Cfg.bindings` | Docs: "best to use this function to create only those hotkeys whose key names are not known until after the script has started running. One such case is when a script's hotkeys for various actions are configurable via an INI file." [CITED: lib/Hotkey.htm] — exactly WinMouse's case (config-driven bindings). |
| `$` prefix / `#UseHook` / `InstallKeybdHook` | AHK v2 built-in | Force the WH_KEYBOARD_LL keyboard hook (not `RegisterHotkey`) so the hotkey can swallow the combo and the panic key cannot be eaten by the focused app | `$` "forces the keyboard hook to be used to implement this hotkey … equivalent to having specified #UseHook" [CITED: Hotkeys.htm]. AHK's keyboard hook IS `WH_KEYBOARD_LL` (InstallKeybdHook.htm). |
| `Critical` (`Critical -1`) | AHK v2 built-in | Make the hook-fired handler thread uninterruptible while it sets the flag + hands off the job (atomicity of the flag write) | "prevents the current thread from being interrupted by other threads"; `Critical -1` "turns on Critical but disables message checks" [CITED: lib/Critical.htm]. |
| `SetTimer` | AHK v2 built-in | The off-hook worker pseudo-thread (drains the one-slot job) AND the low-frequency watchdog | "Timers … run at the specified frequency even when the script is … busy with another task." [CITED: lib/SetTimer.htm] |
| `#MaxThreadsPerHotkey 1` (default) | AHK v2 directive | Auto-repeat / double-press suppression at the hotkey level | "if a hotkey has a max of 1 and it is pressed again while its subroutine is already running, the press will be ignored. This is helpful to prevent accidental double-presses." [CITED: lib/_MaxThreadsPerHotkey.htm] |
| `InstallKeybdHook(true, true)` | AHK v2 built-in | The re-arm action (Force=true uninstall+reinstall) | "If the system has stopped calling the hook due to an unresponsive program, reinstalling the hook might get it working again." [CITED: lib/InstallKeybdHook.htm] |

### Supporting
| Primitive | Source | Purpose | When to Use |
|-----------|--------|---------|-------------|
| `GetKeySC()` / `GetKeyVK()` | AHK v2 built-in | Resolve a key name to scancode/vk for diagnostics or scancode-anchored config indexing | If indexing `Cfg.bindings` by scancode for O(1) lookup; not strictly required if matching is delegated to AHK's own hotkey-variant resolution. |
| `A_PriorKey`, `A_ThisHotkey`, `A_TimeSincePriorHotkey` | AHK v2 built-in | Heartbeat / diagnostics / double-press distinction | Watchdog + logging. NOTE: `A_PriorKey` requires the keyboard hook installed AND key history enabled [CITED: Variables.htm]. |
| `A_TimeIdlePhysical` / `A_TimeIdleKeyboard` | AHK v2 built-in | Secondary liveness signal | Use with caution — see RESEARCH NOTE 3 (falls back to `A_TimeIdle` when the hook is NOT installed, so it cannot by itself prove the hook is alive). |

### Alternatives Considered
| Instead of | Could Use | Tradeoff |
|------------|-----------|----------|
| `$`-prefixed hook hotkeys | `RegisterHotkey` (default, no `$`) | RegisterHotkey hotkeys are also global, but the OS-arbitrated path cannot reliably *swallow*+*pass-through* selectively the way the design needs, and is more easily out-arbitrated. CONTEXT.md locks the hook path. Not an option. |
| Static double-colon hotkeys generated at startup | Dynamic `Hotkey()` calls | Docs: double-colon "performs better … enabled as a batch when the script starts" but only works for compile-time-known keys; WinMouse's triggers come from `Cfg` at runtime ⇒ `Hotkey()` is the documented correct tool. (Discretion item — see RESEARCH NOTE 4 for a hybrid.) |
| Hand-rolled `SetWindowsHookEx(WH_KEYBOARD_LL)` | — | CLAUDE.md "no glue code against raw Win32"; CONTEXT.md explicitly forbids. Not an option. |

**Installation:** None. No new `#Include`. `build.bat` is unchanged (CONTEXT.md: extend only if new `#Include`s are added — there are none).

**Version verification:** AutoHotkey v2 = **2.0.26**, released **2026-05-04** [VERIFIED: github.com/AutoHotkey/AutoHotkey/releases/tag/v2.0.26 — confirmed current as of 2026-05-19]. Matches CLAUDE.md's pinned version. All cited docs are from the `v2` branch of `github.com/AutoHotkey/AutoHotkeyDocs` (the canonical v2.0 documentation source).

## Architecture Patterns

### Recommended Module Layout (within the single `src/WinMouse.ahk`)

CONTEXT.md: the hook engine attaches to the *same* single module, below the Phase-1 marker line `; ─── later phases hook in below this line ───` (src/WinMouse.ahk:162). Decomposition is Claude's discretion; a clean shape:

```
src/WinMouse.ahk
  [Phase 1 region: DPI / #Include cJson / CfgPath / Cfg / LoadConfig ...]
  ; ─── later phases hook in below this line ───   (line 162, existing)

  ; --- Phase 2: Hook Engine ---
  global State := { Running:false, Abort:false, HooksLost:false,
                    Heartbeat:0, Job:0 }      ; single source of truth
  InstallKeybdHook                            ; unconditionally install the hook
  RegisterTriggers()                          ; reads Cfg.bindings -> Hotkey() calls
  RegisterPanic()                             ; $Pause -> PanicHandler
  SetTimer(WorkerTick, <worker period>)       ; off-hook drain loop
  SetTimer(Watchdog, <low-freq period>)       ; hook-loss detection

  RegisterTriggers()        ; for each binding: bind BOTH numpad name families
  TriggerHandler(ThisHotkey); HOOK THREAD - flag+one-slot handoff ONLY
  PanicHandler(ThisHotkey)  ; HOOK THREAD - State.Abort:=true ONLY (swallow)
  WorkerTick()              ; OFF-HOOK - drains State.Job, single-flight gate
  Watchdog()                ; OFF-HOOK - heartbeat staleness -> re-arm + HooksLost
```

### Pattern 1: Force-hook, swallowing, NumLock-independent trigger hotkey

**What:** A `$`-prefixed, exactly-one-modifier + numpad hotkey that consumes (swallows) the matched combo, registered for BOTH the NumLock-ON and NumLock-OFF name of the same physical key, both routed to one named handler.

**When to use:** Every binding in `Cfg.bindings`.

**Why each piece (all [CITED: Hotkeys.htm] / [CITED: KeyList.htm]):**
- A modified keyboard hotkey **swallows (blocks) the key by default** — only the `~` prefix would let it pass through ("its key's native function will not be blocked"). The design wants matched = swallowed, so **do NOT use `~`** on trigger hotkeys.
- The `$` prefix forces the keyboard hook. It "has no effect for hotkeys which already require the keyboard hook" — harmless to include for explicitness; equivalent to `#UseHook`.
- Numpad keys are NumLock-state-dependent at the OS level. KeyList: *"the following keys separated by a slash are identified differently depending on whether NumLock is ON or OFF."* The documented idiomatic NumLock-independent construct is **stacking both names on one handler**: KeyList Hotkeys.htm explicitly shows `NumpadEnd::` / `Numpad1::` stacked → *"This hotkey is launched regardless of whether NumLock is on."*
- **Exactly-one-modifier precise combo:** a plain `^Numpad1` (no `*`) fires only for Ctrl — *not* Ctrl+Alt+Numpad1 (Hotkeys.htm: *"`^1::` would be activated only by Ctrl + 1 and not Ctrl + Alt + 1"*). So a non-wildcard modified hotkey already enforces "extra modifiers ⇒ no match." Do **NOT** use the `*` wildcard on triggers — it would defeat the exactly-one-modifier rule.
- **Left/right = same logical modifier:** the neutral `^` / `!` / `+` symbols are triggered by either physical side (KeyList: Control/Alt/Shift "Corresponds to the `^`/`!`/`+` hotkey prefix"; left/right specific are `<^ >^` etc.). So `^Numpad1` already means "either Ctrl". No extra work needed for the L/R-equivalence requirement — neutral modifier symbol = exactly that.

**Example (illustrative — generated by `RegisterTriggers()` from `Cfg.bindings`):**
```ahk
; Source: AutoHotkey v2 docs Hotkeys.htm (modifier symbols, $ prefix,
;         stacked NumLock name families) + lib/Hotkey.htm (dynamic Hotkey()).
; binding.mod is one of "^" / "!" / "+"  (neutral => either L/R side)
; numLockOnName  e.g. "Numpad1" ; numLockOffName e.g. "NumpadEnd"
Hotkey "$" binding.mod numLockOnName,  TriggerHandler   ; NumLock ON name
Hotkey "$" binding.mod numLockOffName, TriggerHandler   ; NumLock OFF name
; NumpadDiv/Mult/Sub/Add/Enter & NumpadDot have no separate OFF name except
; NumpadDot/NumpadDel -> register the single applicable name(s) only.

TriggerHandler(ThisHotkey) {        ; <-- runs on the HOOK-fired thread
    global State
    Critical -1                     ; uninterruptible, no message checks
    if (State.Running)              ; SINGLE-FLIGHT: drop, do not queue
        return
    State.Job := ThisHotkey         ; one-slot handoff (which binding)
    ; NOTHING else: no Send/Sleep/IO/MsgBox/JSON. Return in microseconds.
}
```

> Modifier-symbol → numpad-name combos must be validated as legal AHK hotkey strings at registration; wrap each `Hotkey()` in `try/catch` (lib/Hotkey.htm throws `ValueError "Invalid key name."` for bad combos) so one malformed binding cannot abort startup.

### Pattern 2: Always-armed swallowing panic hotkey with synchronous abort

**What:** `$Pause` registered unconditionally; handler sets `State.Abort := true` synchronously and the hotkey swallows the key (no `~`), so it never falls through even when idle.

**Why (all [CITED]):**
- `$Pause` is a valid hotkey. Pause uses the keyboard hook (`$`). A non-`~` hotkey swallows the key → "always armed, swallowed no-op when idle" is satisfied automatically (a registered hotkey with no native pass-through consumes the key whether or not a sequence is running).
- A plain global variable write inside the handler is the synchronous abort flag. AHK is cooperatively quasi-multithreaded; a hook handler thread runs to completion atomically with respect to the worker for a single statement, and `Critical` removes interruption risk for the (tiny) handler body. The worker (a separate `SetTimer` pseudo-thread) reads the flag between steps.

```ahk
; Source: AutoHotkey v2 docs Hotkeys.htm ($, swallow-by-default) +
;         KeyList.htm (Pause key + Ctrl/NumLock quirk, see Pitfall 3).
RegisterPanic() {
    Hotkey "$Pause", PanicHandler         ; always armed
    Hotkey "$CtrlBreak", PanicHandler     ; SEE RESEARCH NOTE 2 (Ctrl+Pause)
}
PanicHandler(ThisHotkey) {                ; <-- HOOK-fired thread
    global State
    Critical -1
    State.Abort := true                   ; synchronous abort signal ONLY
}
```

### Pattern 3: Off-hook single-flight worker (Phase-2 STUB)

**What:** A `SetTimer` function that owns ALL sequence-body execution. The hook never executes a sequence; it only fills `State.Job`. The worker enforces single-flight and polls `State.Abort`.

```ahk
; Source: AutoHotkey v2 docs lib/SetTimer.htm (async timer thread),
;         lib/Critical.htm. PHASE-2 STUB: proves dispatch + single-flight
;         + abort + the modifier-release CONTRACT hook point. Real step
;         execution = Phase 4; actual key release on abort = Phase 3.
WorkerTick() {
    global State
    if (State.Running || !State.Job)
        return
    State.Running := true                 ; single-flight gate CLOSES
    job := State.Job, State.Job := 0
    State.Abort := false                  ; fresh run
    try {
        ; --- STUB sequence loop: Phase 4 replaces this body ---
        loop <stub step count> {
            if (State.Abort)              ; checked BETWEEN every step
                break
            ; Phase 4: dispatch real step here (small SendInput batch).
            ; bounded wait must ALSO poll State.Abort (SAFE-01 / ACT-05).
        }
    } finally {
        ; CONTRACT (Phase 2 defines, Phase 3 implements): on abort or
        ; normal end, any modifiers the injector pressed are released
        ; here. Stub exposes this hook point; no real release yet.
        ReleaseHeldModifiers_Stub()
        State.Running := false            ; single-flight gate OPENS
    }
}
```

### Pattern 4: Heartbeat + low-frequency watchdog → re-arm

**What:** The hook path bumps `State.Heartbeat` on activity (and a separate cheap "alive" probe); a low-frequency `SetTimer` infers staleness and, if suspected lost, calls `InstallKeybdHook(true, true)` and sets `State.HooksLost`.

**Why this is *inference*, not a query (RESEARCH NOTE 3):** Microsoft: *"There is no way for the application to know whether the hook is removed"* [CITED: MicrosoftDocs/win32 lowlevelkeyboardproc.md]. AHK exposes no "is my keyboard hook installed" boolean. `A_TimeIdleKeyboard`/`A_TimeIdlePhysical` *"is equivalent to A_TimeIdle"* when the hook is NOT installed [CITED: Variables.htm] — so they cannot prove hook liveness either. The watchdog therefore must use a **defensive re-arm**: periodically (low frequency, e.g. every few seconds) call `InstallKeybdHook(true, true)` to *force* reinstall regardless, OR detect a long unexplained silence and re-arm. Re-arm itself is cheap and idempotent; `Force=true` "uninstalled and reinstalled … giving it precedence over any hooks previously installed" [CITED: lib/InstallKeybdHook.htm].

```ahk
; Source: lib/InstallKeybdHook.htm (Force re-arm), lib/SetTimer.htm,
;         Variables.htm (A_TimeIdleKeyboard caveat). Recommended:
;         watchdog period ~3000 ms; periodic unconditional Force re-arm
;         is the only reliable recovery (loss is OS-silent & unqueryable).
Watchdog() {
    global State
    InstallKeybdHook true, true           ; idempotent defensive re-arm
    ; Optional staleness inference for the HooksLost SIGNAL (not recovery):
    ; if a long span had input system-wide but our heartbeat did not move,
    ; set State.HooksLost, log, and MsgBox ONCE (debounced). Phase 6 tray
    ; consumes State.HooksLost.
}
```

### Anti-Patterns to Avoid
- **`~` on trigger or panic hotkeys** — `~` makes the key pass through to the focused app, defeating "matched trigger is swallowed" and "panic always swallowed." Confirmed: `~` "key's native function will not be blocked" [CITED: Hotkeys.htm].
- **`*` wildcard on trigger hotkeys** — defeats exactly-one-modifier (`*^Numpad1` would fire with Ctrl+Alt+Numpad1). [CITED: Hotkeys.htm]
- **`KeyWait` / `Sleep` / `Send` / `MsgBox` / `FileRead` / `JSON.*` inside `TriggerHandler` / `PanicHandler`** — any of these can stall the hook-fired thread past `LowLevelHooksTimeout` ⇒ OS silently drops the hook [CITED: lowlevelkeyboardproc.md]. The CONTEXT.md "zero work in hook" rule is exactly this defense. Auto-repeat suppression must be done by `#MaxThreadsPerHotkey 1` + a pressed-edge guard, **NOT** by `KeyWait` in the handler (reconciled in Q3 below).
- **Heavy `#HotIf` expressions** — `#HotIf` is evaluated by the main thread when the key is pressed and *"Keyboard or mouse input is typically buffered (delayed) until expression evaluation completes or times out"* [CITED: lib/_HotIf.htm]. Keep any `#HotIf`/`HotIf` predicate trivial (a bare flag check), or avoid context-sensitivity entirely for triggers — see RESEARCH NOTE 4.
- **A second `GetLastError` DllCall after a Win32 call** — Phase 1 already established `A_LastError` is the correct read; same discipline applies if any DllCall is used in the watchdog.

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---------|-------------|-------------|-----|
| Global low-level keyboard hook | `DllCall("SetWindowsHookEx", WH_KEYBOARD_LL,...)` + a callback | `InstallKeybdHook` + `$`/`#UseHook` hotkeys | CLAUDE.md forbids raw-Win32 glue; AHK's hook IS WH_KEYBOARD_LL and handles message-pump, thread, re-entrancy, and the hotkey-variant dispatch for you [CITED: InstallKeybdHook.htm]. |
| NumLock-state numpad disambiguation | Reading `GetKeyState("NumLock","T")` and branching | Bind BOTH documented name families to one handler | The slash-pair names ARE the OS-level disambiguation; AHK already maps them. Reimplementing via NumLock toggle state is racy (Shift-with-NumLock-off quirk, KeyList). |
| Auto-repeat / double-press suppression | A manual timestamp debounce in the handler | `#MaxThreadsPerHotkey 1` (default) + a pressed-key guard set keyed off down/up | Documented purpose: "helpful to prevent accidental double-presses" [CITED: _MaxThreadsPerHotkey.htm]. Hand-rolled debounce risks doing work in the hook thread. |
| Off-hook background execution | A manual message loop / `DllCall` thread | `SetTimer` pseudo-thread | "Timers run asynchronously … even when the script is … busy" [CITED: SetTimer.htm]; the AHK-idiomatic off-hook worker. |
| Hook re-arm | Tear down + recreate every hotkey | `InstallKeybdHook(true, true)` | Single documented call that force-reinstalls with precedence [CITED: InstallKeybdHook.htm]. |
| Atomicity of the abort/job flag | A mutex / lock library | `Critical` (`Critical -1`) + AHK's cooperative scheduling | A single global write under `Critical` is atomic w.r.t. other quasi-threads; AHK is not preemptively multithreaded [CITED: Critical.htm + Threads model]. |

**Key insight:** This entire phase is *exactly* what AHK was built for (CLAUDE.md: "global hotkeys, the panic key, synthetic input … are first-class, built-in language features"). Every "don't hand-roll" item has a one-call or one-directive AHK built-in. The engineering risk is **discipline** (keeping the hook handler trivial) and **inference** (hook-loss is OS-silent), not missing primitives.

## Common Pitfalls

### Pitfall 1: Slow hook handler ⇒ OS silently drops the hook (the core risk)
**What goes wrong:** Any non-trivial work in `TriggerHandler`/`PanicHandler` (Send, Sleep, MsgBox, FileRead, JSON, even a slow `#HotIf`) makes the WH_KEYBOARD_LL callback exceed `LowLevelHooksTimeout`. On Windows 7+ (so 1607 LTSB) *"the hook is silently removed without being called"* and *"there is no way for the application to know whether the hook is removed."* [CITED: MicrosoftDocs/win32 lowlevelkeyboardproc.md]
**Why it happens:** Devs treat the hotkey handler like a normal function. Page-faulting AHK back into RAM while a hook is installed can alone exceed the timeout (community-corroborated).
**How to avoid:** Handler does ONLY: `Critical -1`, single-flight check, one-slot `State.Job` write (trigger) or `State.Abort := true` (panic). Everything else off-hook in the worker. Static gate must assert no `Sleep|Send|MsgBox|FileRead|FileOpen|JSON\.` token appears inside the handler function bodies (see Static Gate Extension).
**Warning signs:** Hotkeys "randomly stop working until restart"; recovered by Suspend/un-Suspend or reload.
**Timeout numbers:** Registry `HKEY_CURRENT_USER\Control Panel\Desktop\LowLevelHooksTimeout` (ms). Max allowed on Win10 1709+ is 1000 ms; system defaults to 1000 ms if set higher [CITED: lowlevelkeyboardproc.md]. **The widely-cited 300 ms default could NOT be verified from the official Microsoft page in this session** — the official doc states the *max* (1000 ms on 1709+) but not the *default* numerically. Treat the exact default as `[ASSUMED ~300 ms]`; the design must keep the handler sub-millisecond regardless, so the precise default does not change the implementation — but do not assert "300 ms" as fact in plan text (see Assumptions Log A1).

### Pitfall 2: Auto-repeat fires the trigger many times (TRIG-04 violation)
**What goes wrong:** Holding the trigger combo, the OS auto-repeats key-down; without suppression the sequence dispatches repeatedly.
**Why it happens:** A hotkey by default fires on every key-down including auto-repeat.
**How to avoid (reconciles the Q3 tension):** Two layered, NON-blocking guards — (1) `#MaxThreadsPerHotkey 1` (default) means while the handler thread is "running" further presses are *ignored* [CITED: _MaxThreadsPerHotkey.htm]; but the handler returns in microseconds so this alone is insufficient against fast auto-repeat. (2) The real one-shot guarantee is the **single-flight `State.Running` flag**: the first down-edge fills `State.Job`; the worker sets `State.Running := true`; every subsequent auto-repeat down (and any other trigger) is dropped by the `if (State.Running) return` in `TriggerHandler`. Re-arming for the *next* press happens when the worker clears `State.Running` at sequence end. A held key that produced exactly one run cannot produce a second until the sequence ends AND the key is physically released and pressed again — enforced by a per-key "pressed" guard updated on a paired key-up hotkey (`$<mod><numpad> up`) which is also a microsecond flag clear. **Crucially: no `KeyWait`/`Sleep` in the hook thread** — the down/up edge guard replaces `KeyWait`'s "wait for release" with an event-driven flag, satisfying both TRIG-04 and the non-blocking rule.
**Warning signs:** One physical press runs the stub sequence 2+ times.

### Pitfall 3: The Pause/Break key's scancode quirk (panic reliability, SAFE-01)
**What goes wrong:** `$Pause` may not fire if the user holds Ctrl, and Ctrl+NumLock impersonates Pause.
**Why it happens (verbatim KeyList.htm):** *"Pause — Pause or Ctrl + NumLock. While Ctrl is held down, Pause produces the key code of CtrlBreak and NumLock produces Pause, so use ^CtrlBreak in hotkeys instead of ^Pause."* And *"NumLock — While Ctrl is held down, NumLock produces the key code of Pause, so use ^Pause in hotkeys instead of ^NumLock."* So a bare `$Pause` hotkey will NOT catch Ctrl+Pause (that emits CtrlBreak), and Ctrl+NumLock would *spuriously* satisfy a bare `Pause`.
**How to avoid:** Register BOTH `$Pause` AND `$CtrlBreak` to `PanicHandler` so the panic key works whether or not Ctrl is held (RESEARCH NOTE 2). Document for the operator protocol: test panic (a) alone, (b) while a sequence is running, (c) with Ctrl held, (d) confirm Ctrl+NumLock does NOT spuriously abort (it emits the Pause keycode — a known interaction; whether to also guard against it is a user decision flagged in RESEARCH NOTE 2).
**Warning signs:** Panic "doesn't work when I was holding Ctrl"; sequence aborts when user toggles NumLock with Ctrl down.

### Pitfall 4: Hook-loss is unqueryable — a naive "is hook installed?" check is impossible
**What goes wrong:** Designing the watchdog around a (non-existent) "hook installed?" API.
**Why it happens:** Intuition says "detect then re-arm." But MS guarantees no detectability, and AHK exposes no such boolean; `A_TimeIdleKeyboard` silently degrades to `A_TimeIdle` with no hook [CITED: Variables.htm].
**How to avoid:** Make the watchdog a **periodic unconditional defensive `InstallKeybdHook(true,true)`** (idempotent, cheap) rather than conditional on a detection that cannot exist. The `HooksLost` *signal* (for the Phase-6 tray + MsgBox/log) is best-effort inference (long unexplained heartbeat silence), explicitly NOT the recovery mechanism. Reconcile in RESEARCH NOTE 3.
**Warning signs:** Watchdog "never detects loss" because the detection premise was invalid.

### Pitfall 5: `#HotIf` predicate stalls the hook (focus-context lag)
**What goes wrong:** Using `#HotIf`/`HotIf` with anything but a trivial predicate buffers/delays *all* keyboard input until the predicate (run on the main thread) returns.
**Why it happens (verbatim _HotIf.htm):** *"Expression evaluation can only be performed by the script's main thread … If the script is busy or unresponsive … expression evaluation is delayed and may time out … the system may stop notifying the script of keyboard or mouse input."*
**How to avoid:** Triggers should be **context-insensitive global hotkeys** (no `#HotIf`) — WinMouse triggers fire regardless of focused app (TRIG-02) so context-sensitivity is not needed at all. If single-flight must be expressed via `HotIf`, the predicate must be a single bare boolean read (still risks main-thread coupling — prefer the in-handler `if (State.Running) return` instead). See RESEARCH NOTE 4.

### Pitfall 6: One malformed binding aborts startup
**What goes wrong:** A bad `mod`+numpad combo in `Cfg.bindings` makes `Hotkey()` throw `ValueError "Invalid key name."` [CITED: lib/Hotkey.htm], aborting registration of *all* later bindings.
**How to avoid:** Wrap each per-binding `Hotkey()` pair in `try/catch as e`; on failure, skip that binding, accumulate a diagnostic, surface via a single modal `MsgBox` (Phase-1 established error surface; no tray until Phase 6). The hook engine still arms all valid bindings + panic.

## Code Examples

All verified against the official v2 docs source repo (`github.com/AutoHotkey/AutoHotkeyDocs` `v2` branch).

### Stacked NumLock-independent hotkey (the canonical TRIG-03 construct)
```ahk
; Source: AutoHotkey v2 Hotkeys.htm — "Hotkey Tips and Remarks":
;   NumpadEnd::
;   Numpad1::
;   { MsgBox "This hotkey is launched regardless of whether NumLock is on." }
; WinMouse generates the modified, $-forced, named-function equivalent
; dynamically from Cfg.bindings (key names not known until runtime):
Hotkey "$^Numpad1",  TriggerHandler   ; NumLock ON  + Ctrl
Hotkey "$^NumpadEnd", TriggerHandler  ; NumLock OFF + Ctrl  (same handler)
```

### Exactly-one-modifier semantics (no wildcard) — verified
```ahk
; Source: Hotkeys.htm — "^1:: would be activated only by Ctrl + 1 and
; not Ctrl + Alt + 1". So a NON-wildcard modified hotkey already means
; 'exactly this modifier'. Neutral ^ = either LCtrl or RCtrl (KeyList.htm
; "Control ... Corresponds to the ^ hotkey prefix").
Hotkey "$!Numpad5", TriggerHandler    ; fires for Alt+Numpad5 ONLY
                                      ; NOT Ctrl+Alt+Numpad5 (extra mod => no match)
```

### Non-blocking handler under Critical (the discipline)
```ahk
; Source: lib/Critical.htm (Critical -1 = uninterruptible, no msg checks),
; Hotkeys.htm (handler param is the hotkey name).
TriggerHandler(ThisHotkey) {
    global State
    Critical -1
    if (State.Running)
        return                         ; single-flight: DROP (not queue)
    State.Job := ThisHotkey            ; one-slot handoff; nothing else
}
```

### Always-armed panic incl. the Ctrl+Pause quirk
```ahk
; Source: KeyList.htm Pause/CtrlBreak/NumLock interaction quotes.
Hotkey "$Pause",     PanicHandler
Hotkey "$CtrlBreak", PanicHandler      ; catches Ctrl+Pause (emits CtrlBreak)
PanicHandler(ThisHotkey) {
    global State
    Critical -1
    State.Abort := true                ; synchronous; worker polls this
}
```

### Defensive watchdog re-arm (loss is unqueryable)
```ahk
; Source: lib/InstallKeybdHook.htm (Force reinstall), lib/SetTimer.htm.
SetTimer Watchdog, 3000                 ; recommended ~3 s, low frequency
Watchdog() {
    global State
    InstallKeybdHook true, true         ; idempotent defensive re-arm
    ; best-effort HooksLost inference + debounced MsgBox/log here
}
```

## State of the Art

| Old Approach | Current Approach | When Changed | Impact |
|--------------|------------------|--------------|--------|
| AHK v1 `#IfWinActive` / legacy hotkey labels | v2 `#HotIf` + named-function hotkeys + `Hotkey()` object callbacks | AHK v2.0 GA | CLAUDE.md mandates v2; all patterns here are v2 (callbacks take `ThisHotkey` param, `Hotkey()` takes a function object). |
| Win7-era "hook just passes to next hook on timeout" | Win7+ "**hook is silently removed**" on timeout | Windows 7 | The non-blocking discipline is mandatory, not optional; silent removal + no detectability is the defining constraint of this phase. [CITED: lowlevelkeyboardproc.md] |
| `LowLevelHooksTimeout` unbounded | Capped at 1000 ms on Win10 1709+ | Win10 1709 | 1607 LTSB is *pre*-1709, so the 1709 cap does NOT apply on the target — the effective timeout is whatever the registry value is (default unverified, treat handler budget as sub-ms regardless). |

**Deprecated/outdated:**
- AHK v1 syntax (legacy labels, `Gosub`, command syntax) — project is v2-only (CLAUDE.md / Phase 0/1 precedent).
- Any "query whether my hook is installed" design — never existed at the OS level (MS: not detectable).

## Assumptions Log

| # | Claim | Section | Risk if Wrong |
|---|-------|---------|---------------|
| A1 | The `LowLevelHooksTimeout` *default* is ≈300 ms (commonly cited; the official MS page states the 1709+ *max* of 1000 ms but not the numeric default) | Pitfall 1 / State of the Art | LOW — design keeps the handler sub-millisecond regardless; the exact default does not change any plan task. Do not assert "300 ms" as fact in plan/code text; say "sub-millisecond budget, well under any timeout." |
| A2 | A single global-variable write inside a hook-fired AHK handler under `Critical -1` is atomic with respect to the `SetTimer` worker (AHK cooperative quasi-threading, not preemptive) | Pattern 2/3 | LOW — consistent with Critical.htm + AHK threading model; if subtly wrong the worst case is a dropped/duplicated trigger, caught by the operator soak test. Flag for the operator panic-timing protocol. |
| A3 | Periodic unconditional `InstallKeybdHook(true,true)` every ~3 s has negligible footprint and no user-visible input hiccup on 1607 LTSB | Pattern 4 | MEDIUM — re-install briefly tears down/re-adds the hook; on a slow locked-down box a too-frequent period could itself cause a perceptible blip. Watchdog interval is Claude's discretion; the operator soak test must watch for input hiccups. Recommend starting at 3000 ms, tunable. |
| A4 | `NumpadDot`/`NumpadDel` is the only non-digit numpad key with a NumLock-OFF alias; NumpadDiv/Mult/Sub/Add/Enter are NumLock-independent (single name) | Pattern 1 / Q2 | LOW — directly from KeyList.htm table; stated explicitly. Registration code must special-case which keys get one vs two names. |

**Note:** A1 is the only externally-uncertain item and it does not affect any task — the entire design philosophy is "sub-millisecond handler, far below any conceivable timeout," so the precise default is immaterial to the plan. A2/A3 are flagged into the operator protocol (soak + panic-timing), consistent with Phase 0/1's "behavioral truth is human_needed" precedent.

## Open Questions (RESOLVED)

> All three resolved before/at planning — none gate Phase 2. Dispositions recorded inline so the planner/checker can confirm closure.

1. **Exact `LowLevelHooksTimeout` default on Windows 10 1607 LTSB**
   - What we know: max is 1000 ms on 1709+; 1607 is pre-1709 so uncapped-by-that-rule; the registry key/path is confirmed.
   - What's unclear: the numeric *default* when the value is absent (commonly cited as ~300 ms; not on the official MS page checked).
   - **RESOLVED: immaterial — the hook handler is sub-millisecond regardless (flag-set + one-slot handoff under `Critical -1`), so the precise default does not change any task or any line of code. Do NOT bake a number into code/plan prose. The operator OPTIONALLY records the `HKCU\Control Panel\Desktop\LowLevelHooksTimeout` registry value in the Phase-2 findings (one diagnostic line in docs/PHASE2-TEST-PROTOCOL.md) for completeness only.**
   - Recommendation: Irrelevant to the design (sub-ms handler). Do NOT bake a number into code/plan prose. Optionally have the operator read `HKCU\Control Panel\Desktop\LowLevelHooksTimeout` on the target and record it in the Phase-2 findings (one extra protocol line — see Validation/Operator section).

2. **Ctrl+NumLock spurious-panic guard (RESEARCH NOTE 2 detail)**
   - What we know: with Ctrl held, NumLock emits the Pause keycode → could spuriously trigger a bare `Pause` panic.
   - What's unclear: whether the user wants WinMouse to actively *suppress* this interaction or accept it as a documented quirk (Pause panic key is fixed for Phase 2; user-configurable deferred).
   - **RESOLVED: user-decided 2026-05-19 (locked in 02-CONTEXT.md "Panic Key & Abort Semantics") — register `$Pause` + `$CtrlBreak` so panic fires with Ctrl held, and ACCEPT the Ctrl+NumLock→Pause edge as documented fail-safe behavior with NO extra disambiguation guard (a spurious abort only stops input, never mis-clicks; a guard would risk suppressing a REAL panic, violating "panic must win unconditionally"). The operator protocol SC-4(e) records the Ctrl+NumLock interaction as a known/accepted edge.**
   - Recommendation: Surface as RESEARCH NOTE 2 for the planner/user. Default stance: register `$Pause` + `$CtrlBreak` (so Ctrl+Pause works); document the Ctrl+NumLock→Pause interaction as a known quirk in the operator protocol; do NOT add extra suppression logic in Phase 2 unless the user asks (would add hook-time complexity for an edge case).

3. **Per-binding vs single-dispatch hotkey registration (RESEARCH NOTE 4 detail)**
   - What we know: both are valid; `Hotkey()` is the right tool for config-driven keys; double-colon is faster but compile-time only.
   - What's unclear: whether the planner prefers one shared `TriggerHandler` for all bindings (handler reads `ThisHotkey`, indexes `Cfg` for O(1) lookup) vs distinct closures per binding.
   - **RESOLVED: Claude's discretion (explicitly delegated by 02-CONTEXT.md "Claude's Discretion") — one shared `TriggerHandler` + an O(1) `TriggerIndex` map from the normalized `$<mod><name>` hotkey string → the source binding, built once at registration. Keeps the hook path constant-time and trivial; chosen and embedded in Plan 02-02.**
   - Recommendation: One shared `TriggerHandler` + an O(1) index from normalized hotkey-string → binding built once at registration (Claude's discretion per CONTEXT.md). Keeps the hook path constant-time and trivial.

## Validation Architecture

> nyquist_validation is `true` in .planning/config.json. **Critical constraint:** there is NO AutoHotkey toolchain and NO Wine on this Linux dev box (STATE.md, Phase 0/1 precedent). The `.ahk` cannot be compiled or run here. The validation model is therefore identical to Phase 0/1: **a static contract gate (`scripts/check-foundation.sh` extended) substitutes for a linter; behavioral truth is `human_needed` via an extended/new operator protocol. Static green is explicitly NOT the phase gate.**

### Test Framework
| Property | Value |
|----------|-------|
| Framework | None conventional. Static structural gate = `bash` + `grep`/line-anchoring (the established `scripts/check-foundation.sh` pattern, itself the Phase 0 `check-spike.sh` pattern). Behavioral = human operator protocol. |
| Config file | `scripts/check-foundation.sh` (extend in place — CONTEXT.md "static-gate pattern to extend") |
| Quick run command | `bash scripts/check-foundation.sh` (and `bash scripts/check-spike.sh` must stay green) |
| Full suite command | `bash scripts/check-spike.sh && bash scripts/check-foundation.sh` |

### Phase Requirements → Test Map
| Req ID | Behavior | Test Type | Automated Command | Static Anchor Exists? |
|--------|----------|-----------|-------------------|----------------------|
| TRIG-01 | modifier+numpad trigger registered as `$` hook hotkey from Cfg | static (source assertion) + human (fires on real key) | `bash scripts/check-foundation.sh` | ❌ Wave 0 — add checks |
| TRIG-02 | fires while another app focused | **human only** (operator protocol — focus-stealing app) | — | n/a (behavioral) |
| TRIG-03 | both NumLock name families bound to one handler | static (both name sets present) + human (NumLock on/off) | `bash scripts/check-foundation.sh` | ❌ Wave 0 |
| TRIG-04 | exactly-once / auto-repeat suppressed / re-trigger dropped | static (`#MaxThreadsPerHotkey 1` + single-flight gate present, no `KeyWait`/`Sleep` in handler) + human (hold key, rapid re-press) | `bash scripts/check-foundation.sh` | ❌ Wave 0 |
| SAFE-01 | panic aborts running sequence incl. during wait | static (`$Pause`+`$CtrlBreak`, synchronous `Abort:=true`, no work in panic handler, worker polls Abort) + human (panic timing/soak) | `bash scripts/check-foundation.sh` | ❌ Wave 0 |

### Sampling Rate
- **Per task commit:** `bash scripts/check-foundation.sh` (must stay green; new Phase-2 checks added incrementally with EXPECTED-RED until the wave that delivers them, mirroring Phase 0/1).
- **Per wave merge:** `bash scripts/check-spike.sh && bash scripts/check-foundation.sh` (Phase 0 + Phase 1 gates must NOT regress; Phase 2 source is additive below the line 162 marker).
- **Phase gate:** Static green is necessary but NOT sufficient. Behavioral verification stays `human_needed` until the filled Phase-2 operator results template is returned (Phase 0/1 hard-gate precedent — an assumed/simulated pass is rejected).

### Wave 0 Gaps
- [ ] Extend `scripts/check-foundation.sh` with Phase-2 static checks (anchored to executable AHK lines, Phase 0/1 anchoring discipline) — see Static Gate Extension below for the exact assertions.
- [ ] New operator protocol `docs/PHASE2-TEST-PROTOCOL.md` mirroring `docs/PHASE1-TEST-PROTOCOL.md` (human_needed banner, RESULTS TEMPLATE, hard-gate language). Behavioral criteria: focus-steal trigger, NumLock on/off both fire, exactly-once on hold, re-trigger dropped while running, panic aborts mid-run incl. during a wait, panic with Ctrl held, 30-min armed soak (hook not dropped / auto re-arm observed), no input hiccup from the watchdog.
- [ ] No framework install (none exists / none needed — bash gate only, consistent with Phase 0/1).

### Static Gate Extension — concrete grep-anchorable assertions (Q7)

Mirror `scripts/check-foundation.sh` structure (`pass`/`fail`/`red`, existence-guarded, anchored to executable lines not prose). Each new check (numbering continues after the existing 1–11; suggested 12–19):

| # | Assertion | Anchor (grep, executable line — NOT comments) |
|---|-----------|----------------------------------------------|
| 12 | Keyboard hook unconditionally installed | `grep -qE '^[[:space:]]*InstallKeybdHook' "$MAIN"` |
| 13 | Trigger hotkeys are `$`-forced hook hotkeys | `grep -qE 'Hotkey[[:space:]]*[("][[:space:]]*"?\$' "$MAIN"` (a `Hotkey "$..."` registration present) AND no `~` on trigger registrations: `! grep -qE 'Hotkey[[:space:]]*\([[:space:]]*"~' "$MAIN"` |
| 14 | BOTH NumLock name families referenced | ON-family: `grep -qE 'Numpad[0-9]' "$MAIN"` AND OFF-family: `grep -qE 'Numpad(Ins|End|Down|PgDn|Left|Clear|Right|Home|Up|PgUp|Del)' "$MAIN"` (both must be present) |
| 15 | Exactly-one-modifier construct, no wildcard on triggers | trigger registration lines contain a single modifier symbol AND `! grep -qE 'Hotkey[[:space:]]*\([[:space:]]*"\*' "$MAIN"` (no `*` wildcard hotkey) |
| 16 | Panic = `$Pause` (and `$CtrlBreak`) with synchronous abort | `grep -qF '"$Pause"' "$MAIN"` AND `grep -qF '"$CtrlBreak"' "$MAIN"` AND the panic handler body sets the abort flag synchronously: `grep -qE '\.Abort[[:space:]]*:=[[:space:]]*true' "$MAIN"` |
| 17 | NO blocking work inside hook handler bodies | Extract the `TriggerHandler`/`PanicHandler` function bodies and assert none contain `Sleep|Send|MsgBox|FileRead|FileOpen|FileAppend|JSON\.|KeyWait` (line-range extraction between the function `{` and matching `}`, Phase-0 ordered-anchor technique). This is the load-bearing Pitfall-1 guard. |
| 18 | Watchdog timer + heartbeat present | `grep -qE 'SetTimer[[:space:]]+Watchdog' "$MAIN"` AND `grep -qF 'InstallKeybdHook' "$MAIN"` re-arm with Force (`grep -qE 'InstallKeybdHook[[:space:]]+true[[:space:]]*,[[:space:]]*true'`) AND a `HooksLost` state member referenced |
| 19 | Single-flight gate present | `grep -qE 'Running[[:space:]]*:=[[:space:]]*true' "$MAIN"` AND a guarded early `return` keyed on the running flag in the trigger handler (`grep -qE 'if[[:space:]]*\([^)]*Running' "$MAIN"`) AND `#MaxThreadsPerHotkey` is 1 / default (assert no `#MaxThreadsPerHotkey` with value >1: `! grep -qE '#MaxThreadsPerHotkey[[:space:]]+[2-9]'`) |

Plus carry the Phase 0/1 discipline: the gate self-banner ("not proof of on-target" / `human_needed`) must remain (existing check 3 pattern), and the Phase-2 checks are EXPECTED-RED until the wave that writes their target lands (mirror the wave-deferral comments in `check-foundation.sh` checks 8–9 history).

> **Static-vs-behavioral caveat (verbatim discipline from Phase 0/1):** a green gate proves the *source contract* (constructs present, no forbidden tokens in hook bodies) — it does NOT prove the hook fires, swallows correctly, is NumLock-independent on real hardware, that panic latency is acceptable, or that the watchdog re-arms a genuinely-dropped hook. Those are `human_needed` and gated by the Phase-2 operator protocol. An assumed/simulated on-target pass is explicitly rejected (Phase 0/1 hard-gate precedent, STATE.md).

## Environment Availability

| Dependency | Required By | Available (Linux dev box) | Version | Fallback |
|------------|------------|---------------------------|---------|----------|
| AutoHotkey v2 / Ahk2Exe | building/running `WinMouse.exe` | ✗ (no AHK toolchain, no Wine — STATE.md) | — | Static gate + operator protocol on the real Win10 1607 build box/target (established Phase 0/1 proof-substitute) |
| `bash` + `grep` | static contract gate | ✓ | system | — |
| Windows 10 Enterprise 2016 LTSB (build 14393) target + standard user | all behavioral criteria (TRIG-02/03/04, SAFE-01) | ✗ (not the dev box) | — | Operator on-target protocol (human_needed); inherits Phase 0/1 operator-UAT debt model |

**Missing dependencies with no fallback:** None that block *planning* or *source authoring*. Behavioral verification is `human_needed` by design (not a blocker for autonomous phase progression — STATE.md precedent: static contracts met + operator UAT tracked as debt).

**Missing dependencies with fallback:** AHK toolchain → static gate + operator protocol (the entire Phase 0/1 model, reused).

## RESEARCH NOTES (planner/user — surfaced, NOT silently overridden)

> Per the additional-context instruction: flag any place a locked CONTEXT.md decision meets an AHK reliability pitfall. **None of these require overriding a locked decision** — they refine the *how* and one needs a user micro-decision.

**RESEARCH NOTE 1 — "swallow matched / pass-through unmatched" is clean with `$`, NOT with `~`.**
The CONTEXT.md decision "matched trigger swallowed, unmatched passes through" maps *perfectly* to a plain `$`-prefixed modified hotkey: a registered `$^Numpad1` swallows Ctrl+Numpad1 and, because `^Numpad1` is a precise (non-wildcard) combo, *every other* key/combo (bare Numpad1, Ctrl+Alt+Numpad1, plain numpad typing) is simply not a registered hotkey and passes through natively. **The `~` prefix must NOT be used** (it would make the matched key also pass through, the opposite of the requirement). No conflict — but the planner must ensure the gate forbids `~` on triggers (static check 13) and forbids `*` (check 15), or the swallow/exactly-one-modifier contract silently breaks. Confidence HIGH.

**RESEARCH NOTE 2 — Pause panic key has a documented Ctrl/NumLock scancode quirk; needs a user micro-decision.**
KeyList.htm (verbatim): with Ctrl held, **Pause emits the CtrlBreak keycode** and **NumLock emits the Pause keycode**. Consequence: (a) a bare `$Pause` panic will NOT fire if the user is holding Ctrl when they hit Pause → **register `$CtrlBreak` to the same handler** (recommended, no downside, keeps panic reliable — this is a HOW refinement within the locked "panic = Pause/Break, `$` hook hotkey" decision). (b) Ctrl+NumLock *spuriously* produces the Pause keycode → could trigger panic when the user only meant to toggle NumLock with Ctrl down. **User decision needed:** accept (a)+(b) as documented quirks and only add `$CtrlBreak` (recommended — minimal, no hook-time cost), OR additionally add active suppression of the Ctrl+NumLock→Pause path (extra hook-time logic for a rare edge; not recommended for Phase 2; user-configurable panic key is already deferred). The planner should pose this as a single yes/no to the user or default to "recommended" and note it. Confidence HIGH (quote is verbatim official doc).

**RESEARCH NOTE 3 — Hook-loss is OS-silent and unqueryable; the "detect then re-arm" framing in CONTEXT.md must be implemented as "periodically re-arm; signal best-effort."**
CONTEXT.md says "if the hook is found uninstalled/stale, auto re-install." Microsoft guarantees there is **no way to know** the hook was removed; AHK exposes no hook-installed boolean; `A_TimeIdleKeyboard` degrades silently with no hook. Therefore the *recovery* must be an **unconditional periodic defensive `InstallKeybdHook(true,true)`** (idempotent, cheap), and the **`HooksLost` state flag is a best-effort inference** (long unexplained heartbeat/input silence), surfaced via MsgBox/log for the Phase-6 tray. This does not contradict CONTEXT.md (it still auto-re-installs and still exposes `HooksLost`); it clarifies that "detection" is heuristic, not authoritative — the *re-arm*, not the detection, is what guarantees recovery. The planner must not write a task that gates re-arm on a (non-existent) reliable detection. Confidence HIGH (Microsoft + AHK docs explicit).

**RESEARCH NOTE 4 — Prefer context-insensitive (no `#HotIf`) trigger hotkeys; `#HotIf` couples the hook to the main thread.**
`#HotIf`/`HotIf` predicates are evaluated by the **main thread on key-press, buffering keyboard input until they return or time out** [CITED: _HotIf.htm]. WinMouse triggers fire regardless of focused app (TRIG-02), so context-sensitivity is *not needed*. Recommendation: register triggers WITHOUT `#HotIf`; express single-flight and run-once via the in-handler `if (State.Running) return` flag check (a microsecond read on the hook-fired thread) NOT a `HotIf` predicate. This keeps the hook path free of main-thread coupling. Not a conflict with any locked decision (registration strategy is explicitly Claude's discretion) — surfaced so the planner does not reach for `#HotIf` to express single-flight. Confidence HIGH.

## Sources

### Primary (HIGH confidence) — official AutoHotkey v2 docs source repo (`github.com/AutoHotkey/AutoHotkeyDocs`, `v2` branch) + Microsoft Win32 docs
- `docs/Hotkeys.htm` — `$`/`~`/`*`/`<`/`>` modifier semantics, swallow-by-default, `#HotIf`, custom combinations, stacked NumLock name families ("launched regardless of whether NumLock is on"), exactly-one-modifier (`^1` not Ctrl+Alt+1), keyboard-hook forcing rules.
- `docs/KeyList.htm` — full numpad dual name-family table (Numpad0/NumpadIns … NumpadDot/NumpadDel), NumpadDiv/Mult/Sub/Add/Enter single names, **verbatim Pause/CtrlBreak/NumLock-with-Ctrl scancode quirk**, `SCnnn`/`VKnn`/`vkXXscYYY` syntax + the "VK hotkeys forced to hook fire for only one of the pair" limitation.
- `docs/lib/Hotkey.htm` — dynamic `Hotkey()` (config-driven keys use case), `$` add-to-existing, `ValueError "Invalid key name."`, variant/HotIf rules.
- `docs/lib/_UseHook.htm`, `docs/lib/InstallKeybdHook.htm` — `#UseHook`/`$` force the hook; `InstallKeybdHook(Install,Force)` semantics incl. Force=true reinstall-with-precedence and the unresponsive-program recovery note.
- `docs/lib/Critical.htm` — `Critical`, `Critical -1` (uninterruptible, no message checks), `A_IsCritical`.
- `docs/lib/SetTimer.htm` — async timer pseudo-thread (runs even when busy), precision/reliability caveats.
- `docs/lib/_MaxThreadsPerHotkey.htm` — default 1 ignores re-press while running (double-press suppression).
- `docs/lib/KeyWait.htm` — KeyWait semantics + the modifier/prefix fire-on-release caveat (why KeyWait is the *wrong* tool inside the hook handler).
- `docs/lib/_HotIf.htm` — `#HotIf` evaluated by main thread, input buffered/timed-out if busy.
- `docs/lib/GetKeySC.htm`, `docs/Variables.htm` — `GetKeySC`/`GetKeyVK`; `A_TimeIdleKeyboard`/`A_TimeIdlePhysical` degrade to `A_TimeIdle` with no hook; `A_PriorKey` needs hook+key-history.
- MicrosoftDocs/win32 `desktop-src/winmsg/lowlevelkeyboardproc.md` — `LowLevelHooksTimeout` registry key/path, 1000 ms max on Win10 1709+, **"on Windows 7 and later, the hook is silently removed without being called"**, **"There is no way for the application to know whether the hook is removed."**
- `github.com/AutoHotkey/AutoHotkey/releases/tag/v2.0.26` — current version 2.0.26 (2026-05-04), matches CLAUDE.md pin.

### Secondary (MEDIUM confidence) — community-corroborated, consistent with primary
- AutoHotkey Community threads on keyboard-hook loss (page-fault-into-RAM exceeding timeout; recovery via Suspend/un-Suspend or `InstallKeybdHook` Force; raising process priority as mitigation) — corroborate Pitfall 1/4, not the basis for any contract.

### Tertiary (LOW confidence) — flagged, not asserted as fact
- The widely-repeated "`LowLevelHooksTimeout` default ≈ 300 ms" — could NOT be confirmed on the official Microsoft page (states max, not default). Logged as Assumption A1; immaterial to the design (sub-ms handler regardless).

## Metadata

**Confidence breakdown:**
- AHK hook/hotkey semantics ($/~/*/#HotIf, swallow, force-hook, dynamic Hotkey()): **HIGH** — verbatim from the official v2 docs source repo.
- NumLock dual-name families + Pause/Ctrl/NumLock quirk: **HIGH** — verbatim KeyList.htm.
- Non-blocking discipline + silent hook removal + unqueryable loss: **HIGH** — verbatim Microsoft Win32 doc; this is the phase's defining constraint.
- Watchdog design (defensive periodic re-arm): **HIGH** that detection is impossible/recovery is re-arm; **MEDIUM** on the recommended interval (3 s — tunable, flagged A3 for operator soak).
- Auto-repeat/single-flight reconciliation (no KeyWait in hook): **HIGH** — `#MaxThreadsPerHotkey` + flag-guard pattern is documented; the event-driven up-edge guard is the idiomatic non-blocking substitute for KeyWait.
- Static gate extension assertions: **HIGH** — directly mirrors the proven Phase 0/1 `check-foundation.sh` anchoring pattern.

**Research date:** 2026-05-19
**Valid until:** ~2026-12-19 (AHK v2.0.x is stable/mature; the Win32 hook timeout behavior is OS-level and unchanging; numpad/hotkey semantics are long-stable. Re-verify only if AHK ships a v2.1 with changed hook semantics or the target OS changes.)
