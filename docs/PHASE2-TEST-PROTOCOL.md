# Phase 2 (Hook Engine) + Phase 3 (Input Injection) — On-Target Operator Test Protocol

> **Who runs this:** A human operator with physical access to the real (or an
> accurately cloned) **Windows 10 Enterprise 2016 LTSB, build 14393** target,
> logged in as a **standard user (no admin)**. The exe is produced on a
> separate Windows **build box** (the locked-down target never needs the
> toolchain — it only ever receives the finished `WinMouse.exe`).
>
> **Why this exists:** `WinMouse.exe` cannot be built or run on the Linux dev
> box (no AutoHotkey toolchain, no Wine). The behavioral truth of the Phase 2
> success criteria — **SC-1** (a modifier+numpad combo fires its binding while
> a *different* application is focused; bare numpad keys pass through
> untouched), **SC-2** (a trigger fires with NumLock both ON and OFF —
> scancode/extended-key matching, never vkCode alone), **SC-3** (a held
> trigger fires its binding **exactly once**, OS auto-repeat suppressed by the
> up-edge guard; a re-press *after release* fires again; a re-press *while a
> sequence is running* is dropped — single-flight), **SC-4** (the global panic
> key sets the abort signal synchronously inside the hook callback,
> independent of the worker, and swallows the key), and **SC-5** (hotkeys and
> panic still fire after 30 minutes of sustained triggering and during a long
> running sequence; a silently dropped hook is auto-re-armed and surfaced as a
> machine-observable "hooks lost" state) — can only be established on the
> physical target. This protocol makes that verification executable by a human
> and its outcome recordable.
>
> **HARD GATE — DO NOT SKIP:** Phase 2 behavioral verification stays
> **`human_needed`** until the filled RESULTS TEMPLATE at the bottom of this
> document is returned and transcribed into the Phase 2 findings. A static
> green run of `scripts/check-foundation.sh` is **NOT proof of on-target
> behavior** and is explicitly **not** the Phase-2 gate. An *assumed*,
> *simulated*, or *inferred* pass is **REJECTED** — assuming a pass would
> defeat the entire purpose of this hard gate. No on-target result may be
> inferred, simulated, or filled in by anyone who did not physically run the
> steps below.
>
> **Phase 3 (Input Injection) addition (SC-7 a-e):** WinMouse now has an
> input-synthesis chokepoint (`SendInput` scancode keyboard + absolute
> virtual-desktop mouse + the AHK-native SendLevel/InputLevel self-injection
> sentinel that closes the Phase-2 hook feedback loop + the real
> modifier-release-on-abort body filling the Phase-2
> `ReleaseHeldModifiers_Stub()` contract). The behavioral truth of the four
> Phase-3 success criteria — **SC-1** (a "press a key or key combination"
> step including extended keys like NumpadEnter/arrows is delivered correctly
> to the focused app via scancode SendInput), **SC-2** (the sentinel closes
> the loop: injecting a key that collides with a registered trigger does NOT
> re-fire the Phase-2 hook), **SC-3** (any abort path releases every modifier
> the injector pressed; no stuck Ctrl/Alt/Shift afterwards), and **SC-4**
> (absolute mouse uses `MOUSEEVENTF_ABSOLUTE | MOUSEEVENTF_VIRTUALDESK` with
> 0–65535 normalization and is correct across multi-monitor including
> monitors at negative X) — is only establishable on the physical target.
> SC-7 a-e below is the manual gate for those four SCs plus a SC-1..SC-6
> non-regression re-run. The HARD GATE applies to SC-7 with the same
> discipline: **`human_needed`** until SC-7's filled RESULTS TEMPLATE is
> returned; an assumed/simulated pass is **REJECTED**.

---

## How the success criteria map to these steps

| Step group | Success criterion | What it proves | Evidence captured |
|------------|-------------------|----------------|-------------------|
| **Pre** | machine identity | this is the real 14393 target | OS build string (expect 14393) |
| **Build** | single-exe invariant | `build.bat` UNCHANGED still emits one self-contained `WinMouse.exe` (Phase 2 adds no `#Include`) | build success + transfer channel |
| **SC-1** | **SC-1** | a modifier+numpad combo fires while a *different* app is focused (global background) AND the combo does NOT leak into the focused app (swallowed); a *bare* numpad key still types/passes through untouched (anti-clobber) | fires-while-other-app-focused Y/N + leak Y/N + bare-numpad pass-through Y/N |
| **SC-2** | **SC-2** | the *same physical* trigger fires with NumLock ON and again with NumLock OFF (scancode/extended-key matching, both name families bound) | NumLock-ON fires Y/N + NumLock-OFF fires Y/N |
| **SC-3a/b/c** | **SC-3** | held-beyond-stub-duration ran EXACTLY ONCE (up-edge guard, not once-per-auto-repeat, not a 2nd run after the first stub finished while still held); re-press AFTER release fires again; re-press WHILE running is dropped (single-flight) | three explicit Y/N sub-results |
| **SC-4** | **SC-4** | panic alone is a swallowed no-op; panic aborts a running stub; panic aborts during a bounded WAIT; panic works with Ctrl held (`$CtrlBreak`); the Ctrl+NumLock interaction recorded as a known/accepted edge | five sub-observations + Ctrl+NumLock edge record |
| **SC-5** | **SC-5** | after 30 min armed + periodic triggering, hotkeys AND panic still fire (hook not silently dropped / auto-re-armed); `HooksLost` never falsely set in normal operation; no perceptible input hiccup from the watchdog re-arm | end-of-soak fires Y/N + HooksLost-false-set Y/N + hiccup Y/N |
| **SC-6a/b/c/d/e/f** | **TRIG-05** | a modifier+general-key (Ctrl+Alt+F class) combo fires while another app focused AND is swallowed; single-modifier-general / zero-modifier / Win-modifier bindings are rejected at startup with a diagnostic and never registered; existing numpad triggers (incl. the relaxed ≥1 multi-modifier) still fire; panic/soak unaffected | six explicit Y/N sub-results + startup-diagnostic text |
| _Phase 3 (Input Injection) — SC-7 a-e_ | | | |
| **SC-7a** | **Phase-3 SC-1** (ACT-04) | a chord step delivers Enter, Tab, Ctrl+S and a representative extended key (NumpadEnter and an arrow) correctly into the focused app via scancode SendInput | per-key Y/N + observed text |
| **SC-7b** | **Phase-3 SC-2** | the SendLevel<InputLevel sentinel closes the Phase-2 hook loop: an injected key that collides with a registered trigger does NOT cause the trigger to re-fire | re-fire Y/N + second-dispatch Y/N |
| **SC-7c** | **Phase-3 SC-3** | panic mid-multi-chord releases every modifier the injector pressed; the user's PHYSICALLY-held modifiers are not spuriously released | injector-Ctrl released Y/N + user-held Ctrl unaffected Y/N |
| **SC-7d** | **Phase-3 SC-4** | absolute virtual-desktop mouse hits a target on a SECONDARY monitor at NEGATIVE X within ≤1px (Pitfall 5 / RESEARCH NOTE B — if FAIL, activate the documented commented MOUSEINPUT VIRTUALDESK fallback and re-run) | hit Y/N + monitor layout sketch + dx/dy |
| **SC-7e** | **Phase-3 no-regression** | SC-1..SC-6 still pass with the Phase-3 injector loaded (the sentinel does NOT mask panic — physical events bypass InputLevel; Open Question 1) | SC-1..SC-6 re-run all Y/N |
| **Diag** | Open Question 1 | the on-target `LowLevelHooksTimeout` registry value (completeness only — immaterial to the sub-ms-handler design) | recorded value or "absent — OS default" |

> **No DPI / coordinate hardware re-test here.** Phase 2 is the hook engine
> only (trigger detection, panic, single-flight, watchdog). Coordinate /
> DPI behavior was validated by the **Phase 0** operator run and inherited
> by Phase 1 — see `docs/PHASE0-TEST-PROTOCOL.md` (SC-2). Do **not** re-run
> DPI / coordinate hardware tests in this protocol.

---

## Pre — Confirm this is the target machine

1. Press **Win+R**, type `winver`, press Enter. **Record** the line
   "Version … (OS Build **NNNNN**)". You expect build **14393**.
2. Cross-check via **Settings → System → About** ("OS build").
3. **NOTE:** `winver` / Settings are *not trusted alone* — a compatibility
   shim can lie about the version. Use the Phase 0 spike's `RtlGetVersion`
   readout as the authoritative build evidence; record the `winver` string
   here for cross-reference only.

---

## Build — On a Windows BUILD BOX (NOT the locked-down target)

> The locked-down target needs **none** of the toolchain — it only ever
> receives the finished `WinMouse.exe`.

4. On a separate Windows machine where you *can* install software, install
   **AutoHotkey v2.0.26** from autohotkey.com (standard installer **or** the
   portable zip — both work).
5. Open a Command Prompt in the repo root and run **`build.bat`**. **Phase 2
   adds no new `#Include`** — `build.bat` is **UNCHANGED** from Phase 1 and
   must still emit exactly **one self-contained `WinMouse.exe`** (single file,
   no installer, no sidecar runtime, no extra DLL). If the single-exe
   invariant ever broke, that is a Phase-2 regression — record it.
   - Default `AHK_HOME` is the standard install location; portable-zip layout
     override: `set "AHK_HOME=D:\portable\AutoHotkey_2.0.26" && build.bat`.
   - **Record:** `build.bat` result, the exact AHK version used, and that the
     output is a single `WinMouse.exe` with no accompanying runtime files.
6. **Transfer `WinMouse.exe` to the target via a REALISTIC channel**
   (browser download from a corporate share / OneDrive, **or** a USB drive)
   so Mark-of-the-Web is realistic. **Record the exact transfer channel.**
7. **Hand-write a `winmouse.config.json` beside the exe** containing at least
   **ONE** valid binding with **exactly one modifier + a numpad key** so a
   trigger is armed and observable. Example shape:

   ```json
   { "version": 1, "bindings": [ { "name": "P2-OP", "mod": "^", "key": "Numpad1", "steps": [] } ] }
   ```

   > **TODO — binding schema: see Plan 02 SUMMARY.** The exact binding field
   > names/shape are finalized by Plan 02's `RegisterTriggers` (Claude's
   > discretion). Whoever executes Plan 02 MUST update this example to the
   > actual schema `RegisterTriggers` consumes. The operator only needs **one
   > armed `modifier`+`numpad` binding** with an empty (or trivial stub) step
   > list — the Phase-2 worker is a stub; real steps land in Phase 4.

---

## SC-1 — Fires while a DIFFERENT app is focused; bare numpad passes through

8. Launch `WinMouse.exe` on the target (standard user, no admin). There is no
   tray/UI yet (Phase 6) — a successful launch is the process running with no
   startup error dialog (Task Manager shows it).
9. Open **Notepad** (or any ordinary editor) and **click into it so Notepad
   has focus** (WinMouse is NOT focused).
10. Press the armed **modifier+numpad** combo (e.g. **Ctrl+Numpad1**).
    Confirm and record:
    - The binding **fired while Notepad was focused** (global background
      operation — TRIG-02). Y / N. *(In Phase 2 the worker is a stub; observe
      the stub's evidence as documented in the Plan 02/03 SUMMARY — e.g. a
      one-shot stub signal. Record HOW you observed the fire.)*
    - The combo **did NOT leak into Notepad** — i.e. no stray character /
      modifier artifact appeared in the Notepad text (the matched trigger was
      **swallowed**). Y / N.
11. **Anti-clobber check:** with Notepad still focused, press the **BARE
    numpad key** (the same numpad key, **no modifier**). Confirm it
    **types/passes through untouched** into Notepad (e.g. `Numpad1` with
    NumLock ON types `1`) and did **not** fire the binding. Record Y / N.

---

## SC-2 — Trigger fires with NumLock ON and OFF

12. With **NumLock ON**, press the armed trigger. Confirm it **fires**.
    Record Y / N.
13. Toggle **NumLock OFF**. Press the **same physical** trigger keys again.
    Confirm it **fires identically** (the OFF-family numpad name is bound to
    the same handler — scancode/extended-key matching, never vkCode alone).
    Record Y / N. **Both must fire** for SC-2 to pass.

---

## SC-3 — Exactly-once when held + single-flight (TRIG-04, explicit Pitfall-2)

> This is the load-bearing TRIG-04 test. The static gate's check 20 asserts
> the source carries the up-edge guard (paired ` up` hotkey →
> `TriggerUpHandler` + `State.Pressed` set on key-down / cleared on key-up);
> this step is the **behavioral** proof. A `State.Running`-only design (no
> up-edge guard) would PASS the static idea of single-flight but **FAIL
> SC-3a** — once the ~1 s stub completes while the key is still physically
> held, the next OS auto-repeat fires a **second** run. That is exactly the
> RESEARCH.md Pitfall-2 failure this sub-step exposes.

14. **SC-3a — held well beyond the stub duration:** press and **HOLD the
    trigger key DOWN continuously** for **well beyond the stub-sequence
    duration** (e.g. hold for **~5–10 seconds** while the stub takes ~1 s).
    Do NOT release early. Confirm the stub sequence ran **EXACTLY ONCE** —
    **NOT** once per OS auto-repeat, and **NOT** a second time after the
    first stub finished while the key was still held. Record Y / N
    (`SC-3a held-beyond-stub-duration ran exactly ONCE`).
15. **SC-3b — re-press after release fires again:** **RELEASE** the trigger
    key, then **deliberately press it again**. Confirm a **SECOND** run
    fires (the key-up cleared the per-trigger `State.Pressed` guard — re-arm
    works). Record Y / N (`SC-3b re-press after release fired again`).
16. **SC-3c — re-press while running is dropped (single-flight):** while a
    stub sequence **is running**, rapidly **re-press the same trigger AND a
    different trigger**. Confirm the re-presses are **DROPPED** — not queued,
    not run; only one global sequence runs at a time and only panic is
    honored mid-sequence. Record Y / N
    (`SC-3c re-press while running was dropped`).

    > Record **all three** SC-3 sub-results explicitly — SC-3a and SC-3b
    > together prove the up-edge guard; SC-3c proves the worker single-flight.

---

## SC-4 — Panic aborts synchronously and is swallowed

17. **SC-4a — panic alone while idle:** with no sequence running, press the
    panic key (**Pause/Break**) alone. Confirm it is **swallowed** (does NOT
    leak to the focused app — e.g. nothing appears in Notepad) and is a
    **no-op** (nothing runs). Record Y / N.
18. **SC-4b — panic during a running stub:** start a running stub sequence,
    then press panic. Confirm the sequence **aborts promptly**. Record Y / N
    and the approximate abort latency.
19. **SC-4c — panic during a bounded WAIT:** trigger a stub that enters a
    bounded WAIT (per the Plan 02/03 stub design) and press panic **while it
    is in the wait**. Confirm it still **aborts the wait promptly** (the
    abort flag is checked inside/around waits). Record Y / N.
20. **SC-4d — panic with Ctrl HELD:** **hold Ctrl down**, then press panic.
    Confirm panic **still aborts** (with Ctrl held, Pause emits the
    *CtrlBreak* keycode — `$CtrlBreak` is registered for exactly this;
    RESEARCH NOTE 2). Record Y / N.
21. **SC-4e — RECORD the Ctrl+NumLock accepted edge:** with **Ctrl held**,
    **toggle NumLock**, and **note whether a spurious abort occurs** (with
    Ctrl down, NumLock emits the Pause keycode). This is a **KNOWN /
    ACCEPTED documented edge** (RESEARCH NOTE 2 / 02-CONTEXT.md): it is
    **fail-safe** — it only stops input, never mis-clicks; a disambiguation
    guard would risk suppressing a *real* panic. **Do NOT treat a spurious
    abort here as a defect** — just **record the observed interaction**
    (spurious abort: Y / N + free-text).

---

## SC-5 — 30-minute armed soak + auto re-arm + no watchdog hiccup

22. Leave `WinMouse.exe` **armed for 30 minutes** under normal machine load
    (use the machine normally — other apps, typing, focus changes), and
    **trigger the binding periodically** throughout (e.g. every few minutes).
    At the end of the 30 minutes confirm and record:
    - The **hotkeys still fire** (the hook was not silently dropped, or was
      auto-re-armed transparently). Y / N.
    - The **panic key still fires** at end-of-soak (press it / abort a stub).
      Y / N.
    - The machine-observable **`HooksLost`** state was **NEVER falsely set**
      during normal operation (no false "hooks lost" MsgBox/log when the hook
      was actually fine). Y / N.
    - **No perceptible input hiccup / blip** attributable to the periodic
      watchdog `InstallKeybdHook(true,true)` re-arm (Assumption A3 — the
      operator actively watches for a momentary keyboard stall on the
      re-arm interval). Y / N (expect **no** hiccup).

---

## SC-6 — General-key (Ctrl+Alt+F class) triggers + universal anti-clobber (TRIG-05)

> This is the Phase-2.1 behavioral proof. The static gate's checks 21-25
> assert the source carries the generalized multi-modifier matcher, the
> ≥1/≥2 modifier policy, the zero/Win rejection routed through the existing
> aggregated diagnostic, an unregressed numpad path, and clean hook-handler
> bodies + a byte-frozen Phase-1 region — these steps are the BEHAVIORAL
> proof. Static green is explicitly NOT the Phase-2.1 gate.

23. **SC-6 config setup (build box):** beside the exe, place a
    `winmouse.config.json` containing, in ONE bindings array: (i) a valid
    general binding `Ctrl+Alt+F` (≥2 modifiers), (ii) a single-modifier
    general binding `Ctrl+F` (must be rejected), (iii) a zero-modifier
    binding (bare key, must be rejected), (iv) a Win-modifier binding (must
    be rejected), (v) the existing valid `Ctrl+Numpad1` binding, and (vi) a
    new `Ctrl+Alt+Numpad1` binding (numpad ≥1 relaxation — must be valid).
    Use the EXACT general-key schema documented in the Plan 02.1-02 SUMMARY
    (forward-compatible superset of the Phase-2 `{name,mod,key,steps}`
    shape). **TODO — general-key schema: see Plan 02.1-02 SUMMARY.**
    Whoever executes Plan 02.1-02 MUST replace this TODO with the actual
    config example their `ClassifyAndValidate` consumes.
24. **SC-6a — general combo fires while another app focused + swallowed:**
    launch the exe, focus Notepad, press **Ctrl+Alt+F**. Confirm it fired
    (stub evidence as in SC-1) AND `Ctrl+Alt+F` did NOT leak into Notepad
    (swallowed). Record Y/N + how observed.
25. **SC-6b — single-modifier general combo rejected at startup:** confirm
    the startup diagnostic `MsgBox` lists the `Ctrl+F` binding as skipped
    with a "needs at least TWO of Ctrl/Alt/Shift"-class message; then with
    Notepad focused press **Ctrl+F** and confirm it does NOT fire and IS
    passed through to Notepad (never registered/swallowed). Record Y/N +
    transcribe the diagnostic line.
26. **SC-6c — zero-modifier binding rejected at startup:** confirm the
    startup diagnostic lists the bare-key binding as skipped with an "every
    trigger needs at least one modifier"-class message; press the bare key
    with Notepad focused and confirm it passes through untouched (never
    swallowed). Record Y/N + transcribe the diagnostic line.
27. **SC-6d — Win-modifier binding rejected at startup:** confirm the
    startup diagnostic lists the Win-modifier binding with a "Windows key
    is not an accepted modifier"-class message and it is never registered.
    Record Y/N + transcribe the diagnostic line.
28. **SC-6e — numpad NOT regressed (incl. relaxed ≥1):** confirm the
    existing `Ctrl+Numpad1` binding still fires (NumLock ON and OFF —
    re-confirm SC-2 holds) AND the new `Ctrl+Alt+Numpad1` binding (≥1
    relaxation, two modifiers + numpad) also fires. Record Y/N for each.
29. **SC-6f — panic/soak unaffected with a general binding armed:**
    re-confirm SC-4 (panic alone / mid-stub / mid-wait / Ctrl-held /
    Ctrl+NumLock accepted edge) and SC-5 (30-min soak) still hold with the
    `Ctrl+Alt+F` general binding armed. Record Y/N (may reuse the SC-4/SC-5
    runs with the general binding present).

---

## SC-7 — Phase 3 (Input Injection) behavioral gate

> **Why this exists:** Phase 3 adds the input-synthesis chokepoint
> (`SendInput` scancode keyboard + absolute virtual-desktop mouse + the
> AHK-native SendLevel/InputLevel self-injection sentinel + the real
> modifier-release-on-abort body). The static gate `bash
> scripts/check-foundation.sh` (checks 26–30) anchors the SOURCE shape; it
> cannot prove the chord actually appears in the target app, that the
> sentinel ordering actually closes the hook loop, that panic mid-chord
> actually releases the injector's modifier, or that the absolute-mouse
> mapping actually lands on a multi-monitor target. SC-7 is that proof.
>
> SC-7 a-e is **`human_needed`** — an assumed/simulated/inferred pass is
> **REJECTED** (Phase 0/1/2/2.1 hard-gate discipline).

### Pre-SC-7: bindings.json fixture

Before SC-7, place this in `winmouse.config.json` (beside `WinMouse.exe`)
and restart WinMouse so the bindings register:

- A binding with trigger Ctrl+Alt+F (or Ctrl+Alt+Numpad1 — anything you can
  bind in your build) whose first step is a single InjectChord(`^s`).
  Operator will manually call into the injector via the dry-run / trigger
  path appropriate to this build (or use the same one-liner test harness
  used for SC-1 stub firing — the exact harness shape is build-dependent;
  see SC-1 setup).
- A second binding (or second step) that injects `{NumpadEnter}` and then
  an arrow key `{Right}` — the extended-key path (KEYEVENTF_EXTENDEDKEY).
- A third "multi-chord step" binding whose ordered steps are: InjectChord
  `^a` (Ctrl+A — Select All), InjectChord `^c` (Ctrl+C — Copy), then a
  bounded delay or no-op (this is where the operator presses panic).
- A fourth binding (or a separate operator-driven action) that calls
  InjectMouseMove to a coordinate on the SECONDARY monitor at NEGATIVE X
  (see SC-7d for the coordinate selection).

If this build does not yet expose a binding-side InjectChord step (Phase 4
ships those), call the injector functions directly via the AHK debug
harness used for SC-1: the SC is on the injector primitives' END-TO-END
effect, not the Phase-4 step dispatcher. The operator selects whichever
mechanism delivers an `InjectChord("^", "s")` / `InjectKey("{NumpadEnter}")`
/ `InjectMouseMove(x, y)` call to the injector built in Plan 03-02.

### SC-7a — Chord delivery (ACT-04 / Phase-3 SC-1)

1. Open Notepad. Click in it so it has focus. Empty the document (Ctrl+A,
   Delete) — the operator uses the keyboard for this setup so the test
   keystrokes that follow can be cleanly attributed to the injector.
2. Trigger the Ctrl+Alt+F binding (or whatever binding wraps a
   `InjectChord("^", "s")` step in this build). Confirm Notepad's "Save As"
   dialog opens — this is the unambiguous evidence Ctrl+S reached Notepad as
   one atomic chord.
3. Dismiss the dialog (Esc). Trigger the binding that injects
   `{NumpadEnter}` then `{Right}` then `{Right}` then types the literal
   character `X`. Confirm Notepad now contains a single newline followed by
   two right-arrow-equivalent cursor movements ending in `X` at column 2 of
   the second line (i.e. the extended-key NumpadEnter was delivered as
   Enter, and the extended-key Right arrow moved the cursor). **Record
   per-key Y/N.**
4. Trigger an `{Enter}` step (main-keyboard Enter, NOT NumpadEnter) and a
   `{Tab}` step. Confirm both arrive (newline + tab). Record Y/N.

**PASS** = all four chord types (Ctrl+S, NumpadEnter+Right, Enter, Tab)
land correctly. Any miss = FAIL (likely cause: the named extended key did
not get the KEYEVENTF_EXTENDEDKEY / `0xE0` prefix; flag the named-key
mapping as suspect — Assumption A1).

### SC-7b — Sentinel-loop closure (Phase-3 SC-2)

1. With the bindings still loaded, configure (or arm via the harness) a
   binding whose trigger is **Ctrl+Alt+F** and whose first step injects
   **the same chord Ctrl+Alt+F** via InjectChord. (Pick whatever combo your
   build can both register as a trigger AND inject — Ctrl+Alt+F is the
   default; if the build prefers Ctrl+Alt+Numpad1 use that, but be
   consistent.) The hypothesis under test: if the SendLevel<InputLevel
   sentinel works, injecting the colliding chord must NOT re-fire the hook.
2. Open the AHK / WinMouse log / debug ListView (or simply pre-stage Notepad
   to detect a second worker dispatch via an observable side-effect — e.g.
   the binding's last step types the literal text `RUN_<n>` where <n>
   increments). Reset the counter to 0.
3. Press **Ctrl+Alt+F** once on the physical keyboard. The hook fires, the
   worker runs the binding, the binding's first step injects Ctrl+Alt+F
   into the foreground.
4. Observe: **only ONE** dispatch fires (the operator sees `RUN_1` in
   Notepad, never `RUN_2`). The injected Ctrl+Alt+F must NOT re-trigger
   the hook. **Record Y/N: did the hook re-fire on the injected event?**
   (Expected: NO — the sentinel closes the loop.)
5. As a sanity reverse-check: **Differential** — temporarily comment out the
   `"I1"` option on the test binding's Hotkey registration (or use a
   separate build), restart WinMouse, repeat step 3. Confirm WITHOUT the
   `"I1"` the hook DOES re-fire (you see `RUN_2`, possibly cascading until
   a single-flight terminates it). Restore `"I1"`. This is the differential
   proof that the option, not coincidence, is what closes the loop.
   **Record Y/N.**

**PASS** = step 4 = NO re-fire AND step 5 differential confirms the option
is the cause. FAIL = re-fire happened with `"I1"` set (SendLevel ordering
broken — Plan 03-03 must investigate; likely cause: a Hotkey() call missed
the `"I1"` option, or the injector accidentally elevated its SendLevel).

### SC-7c — No stuck modifier on mid-chord panic (Phase-3 SC-3)

1. Open Notepad and click in it. Empty it.
2. Trigger the multi-chord binding (steps: InjectChord `^a`, InjectChord
   `^c`, bounded delay, ...). The bounded delay between chord 2 and a
   chord 3 (or a chord 3 + chord 4) is where the operator will press
   panic.
3. As soon as the worker enters the bounded delay (observable: Ctrl+A has
   selected all, Ctrl+C has copied — but no further injected typing has
   happened yet) press **Pause** (or Ctrl+Break) — the panic key.
4. Observe: the sequence stops. Now press a regular character key on the
   physical keyboard, e.g. `a`. **Record: did `a` arrive in Notepad as a
   plain letter, or did it arrive as Ctrl+A (i.e. select-all fired again)?**
   If Ctrl was left STUCK by the injector across the panic, pressing `a`
   physically would behave as Ctrl+A — that is the failure mode SC-3 is
   designed to catch.
   - PASS = `a` arrives as plain `a` (Ctrl was released by
     ReleaseHeldModifiers).
   - FAIL = `a` triggers Ctrl+A (Ctrl was stuck — Pattern 3 / Pitfall 3 is
     broken; likely cause: the counter increment was AFTER SendInput
     instead of BEFORE, OR the release path was not called from the
     worker `finally`).
5. **Differential reverse-check (user-held modifier untouched, SC-3
   negative half — Pitfall 4):** physically hold Ctrl down on the keyboard.
   While holding Ctrl, trigger the multi-chord binding. Press panic
   mid-chord. KEEP holding Ctrl. Now release Ctrl and immediately type `a`.
   **Record:** did `a` arrive as plain `a` (PASS — injector did not
   spuriously released the user's Ctrl) or did Ctrl behave as released
   before the user actually let go (FAIL — blanket release path is
   wrongly touching the user's physical modifier)?

**PASS** = steps 4 = clean release of injector-pressed Ctrl AND step 5 =
no spurious release of user-held Ctrl. Either FAIL = a Pattern 3
regression.

### SC-7d — Absolute virtual-desktop mouse on a multi-monitor negative-X target (Phase-3 SC-4)

> **Hardware prerequisite:** this scenario requires a SECONDARY monitor
> physically positioned to the LEFT of the primary monitor (so the
> secondary monitor's X coordinates are NEGATIVE in the virtual-desktop
> frame). If the test target only has one monitor, **record "N/A — single
> monitor, deferred"** and skip; flag in the SUMMARY so the Phase-3 gate
> records the deferral honestly.

1. With a two-monitor layout (secondary at negative X), open Notepad on
   the SECONDARY monitor and position its window so you have a clear
   visual target (e.g. the Notepad title bar).
2. Record the virtual-desktop metrics displayed by the Phase-0 spike
   (re-run `feasibility_phase0.exe` if needed — `vx`/`vy`/`vw`/`vh` from
   the spike's STEP-4 MsgBox table). Pick a target coordinate on the
   secondary monitor — for example, the centre of Notepad's title bar
   (observed (x,y) value).
3. Trigger the binding (or call the harness) that runs
   `InjectMouseMove(x, y)`. **Observe** where the cursor lands. Measure
   the delta from the intended target.
   - PASS = cursor lands within ≤1px of the target on the SECONDARY
     monitor.
   - FAIL = cursor lands on the primary monitor / at the primary's left
     edge / clamps to (0, …). This is the multi-monitor negative-X drift
     described in 03-RESEARCH.md Pitfall 5 / RESEARCH NOTE B / Assumption
     A3.
4. **If FAIL:** activate the documented commented MOUSEINPUT VIRTUALDESK
   fallback (Plan 03-02 ships it commented in `InjectMouseMove`). Comment
   out the active `MouseMove x, y, 0` line; uncomment the
   `vx := SysGet(76)…` + `DllCall("SendInput", …)` block. Rebuild
   WinMouse. Re-run step 3. **Record:** did the fallback land within
   ≤1px? If YES, the fallback is the on-target path; record this in the
   SUMMARY so a Phase-4 follow-up plan can promote it from commented to
   active.

**Record:** primary path PASS/FAIL/N-A + fallback PASS/FAIL/n-a + dx/dy
observed + monitor layout sketch.

### SC-7e — Phase-2 / Phase-2.1 non-regression with Phase 3 active (Phase-3 no-regression)

> **Why this exists:** Phase 3 adds the per-hotkey `"I1"` option to the
> Phase-2 trigger and panic Hotkey() registrations and replaces the
> `ReleaseHeldModifiers_Stub()` body. The risk is that the SendLevel/
> InputLevel sentinel accidentally suppresses the panic key (a Pitfall-7
> regression: panic must remain physical-only and must NOT be masked by
> the InputLevel filter) or that the replaced stub body somehow
> destabilises the worker's `finally` cleanup. Re-run SC-1..SC-6 with the
> Phase-3 injector loaded.

1. **SC-1 re-run with Phase 3 active:** trigger the modifier+numpad
   binding from outside Notepad; confirm the hook fires while another app
   is focused; confirm the bare numpad pass-through still works.
   **Record:** SC-1 Y/N.
2. **SC-2 re-run:** NumLock-ON fires + NumLock-OFF fires. **Record:**
   SC-2 Y/N.
3. **SC-3 re-run:** held trigger fires exactly once; re-press while
   running dropped; re-press after release fires again. **Record:**
   SC-3a/b/c Y/N each.
4. **SC-4 re-run (the load-bearing panic check):** press Pause alone
   (idle no-op + swallowed). Trigger a long step then press Pause —
   confirm the worker aborts (this is the physical-events-bypass-
   InputLevel proof: panic still fires even though the hook now has
   InputLevel 1). Press panic during a bounded delay step. Press Ctrl
   then Pause (`$CtrlBreak`) — confirm panic still fires. **Record:**
   SC-4 sub-Y/N.
5. **SC-5 re-run:** 30-minute armed soak with periodic triggering;
   hotkeys + panic still fire at the end of the soak; `HooksLost` never
   falsely set. **Record:** SC-5 Y/N.
6. **SC-6 re-run (TRIG-05 general-key + universal anti-clobber):** the
   six SC-6 sub-scenarios (a Ctrl+Alt+F fires + swallowed, single-mod
   general rejected, zero-mod rejected, Win rejected, Ctrl+Numpad1 still
   fires, Ctrl+Alt+Numpad1 fires, panic + soak unaffected). **Record:**
   SC-6a..f Y/N each.

**PASS** = SC-1..SC-6 all PASS with Phase 3 active. Any FAIL = the
Phase-3 edits regressed a Phase-2/2.1 invariant; the most likely cause is
a missed `"I1"` option (check 27 would have caught a missing one — but
SC-4/SC-7e is the runtime confirmation that ALL Hotkey() registrations,
not just the ones the static check counted, carry the option).

---

## Diagnostic — LowLevelHooksTimeout (completeness only)

30. **Optional / completeness:** on the target, open a Command Prompt and run

    ```bat
    reg query "HKCU\Control Panel\Desktop" /v LowLevelHooksTimeout
    ```

    **Record** the value (in ms) **or** "absent — OS default" if the value
    is not present (Open Question 1). This is **immaterial to the design** —
    the hook handler is sub-millisecond regardless (flag-set + one-slot
    handoff under `Critical -1`), so the precise default does not change any
    line of code. It is recorded for the Phase-2 findings for completeness
    only — do NOT bake any number into code or treat it as a gate.

---

## Discipline (carried verbatim-style from Phase 0/1)

No on-target result may be **inferred, simulated, or filled in by anyone who
did not physically run the steps**. A static-gate green is not a substitute
for any row below. Returning this filled template (transcribed into the
Phase 2 findings) is what allows the Phase 2 behavioral gate to clear; until
then Phase 2 behavioral verification stays **`human_needed`**.

---

## RESULTS TEMPLATE  (copy-paste, fill EVERY field, transcribe into Phase 2 findings)

```text
=== WinMouse Phase 2 (Hook Engine) — On-Target Operator Results ===
(+ Phase 2.1 General-Key Triggers SC-6 — TRIG-05)

Operator name:                  ____________________
Date (YYYY-MM-DD):              ____________________
Target machine identity:        ____________________ (asset tag / hostname)
Target OS build (winver):       ____________________ (expect 14393, cross-ref)

-- Build / transfer (single-exe invariant) --
Built on (build-box OS):        ____________________
AHK version used to build:      2.0.26 (confirm: ______)
build.bat UNCHANGED, single self-contained WinMouse.exe (no new #Include /
  no installer / no runtime / no extra DLL)?
                                [ ] yes   [ ] no (explain: ____________)
Transfer channel to target:     ____________________ (browser DL / USB / share)
Armed config placed beside exe (one modifier+numpad binding)? [ ] yes  [ ] no
  Binding used (mod + numpad key): ____________________

-- SC-1: fires while a DIFFERENT app focused; bare numpad passes through --
Binding fired while Notepad (other app) focused?  [ ] yes   [ ] no
  How the stub fire was observed:                 ____________________
Combo did NOT leak into the focused app (swallowed)? [ ] yes [ ] no
Bare numpad key (no modifier) passed through untouched? [ ] yes [ ] no

-- SC-2: NumLock ON and OFF both fire --
NumLock ON  — trigger fired?                       [ ] yes   [ ] no
NumLock OFF — same physical trigger fired?         [ ] yes   [ ] no

-- SC-3: exactly-once when held + single-flight (TRIG-04) --
SC-3a held-beyond-stub-duration ran exactly ONCE   [ ] Y [ ] N
  (held ~____ s; stub ~____ s; runs observed: ____)
SC-3b re-press after release fired again           [ ] Y [ ] N
SC-3c re-press while running was dropped            [ ] Y [ ] N
  (re-pressed same + different trigger; extra runs: ____)

-- SC-4: panic aborts synchronously and is swallowed --
SC-4a panic alone while idle: swallowed no-op?      [ ] yes   [ ] no
SC-4b panic during running stub: aborted promptly?  [ ] yes   [ ] no
  Approx abort latency:                             ____________________
SC-4c panic during a bounded WAIT: aborted wait?    [ ] yes   [ ] no
SC-4d panic with Ctrl HELD: still aborted ($CtrlBreak)? [ ] yes [ ] no
SC-4e Ctrl+NumLock ACCEPTED EDGE (record only, NOT a defect):
  Spurious abort observed when Ctrl held + NumLock toggled? [ ] Y [ ] N
  Observed interaction (free text):                 ____________________
  (fail-safe / known+accepted per RESEARCH NOTE 2 — only stops input)

-- SC-5: 30-minute armed soak + auto re-arm + no hiccup --
Soak duration actually run:                         ______ minutes
Hotkeys still fire at end of soak?                  [ ] yes   [ ] no
Panic still fires at end of soak?                   [ ] yes   [ ] no
HooksLost NEVER falsely set during normal operation? [ ] yes  [ ] no (FAIL)
  (If HooksLost set: was the hook actually lost? __________________)
No perceptible input hiccup from watchdog re-arm?   [ ] yes (none) [ ] NO (felt a stall)

-- SC-6: general-key triggers + universal anti-clobber (TRIG-05) --
SC-6 config placed (Ctrl+Alt+F, Ctrl+F, bare-key, Win+key, Ctrl+Numpad1,
  Ctrl+Alt+Numpad1 in one bindings array)?     [ ] yes   [ ] no
SC-6a Ctrl+Alt+F fired while Notepad focused?   [ ] Y [ ] N
  How the stub fire was observed:               ____________________
SC-6a Ctrl+Alt+F did NOT leak into Notepad (swallowed)? [ ] Y [ ] N
SC-6b Ctrl+F listed skipped at startup ("needs >=2 of Ctrl/Alt/Shift")? [ ] Y [ ] N
  Diagnostic line transcribed:                  ____________________
SC-6b Ctrl+F passed through to Notepad, never fired/swallowed? [ ] Y [ ] N
SC-6c zero-modifier binding listed skipped ("needs >=1 modifier")? [ ] Y [ ] N
  Diagnostic line transcribed:                  ____________________
SC-6c bare key passed through untouched (never swallowed)? [ ] Y [ ] N
SC-6d Win-modifier binding listed skipped ("Windows key is not an
  accepted modifier"), never registered?        [ ] Y [ ] N
  Diagnostic line transcribed:                  ____________________
SC-6e Ctrl+Numpad1 still fires (NumLock ON and OFF)? [ ] Y [ ] N
SC-6e Ctrl+Alt+Numpad1 (>=1 relaxation) also fires? [ ] Y [ ] N
SC-6f panic + 30-min soak unaffected with general binding armed? [ ] Y [ ] N

-- Diagnostic: LowLevelHooksTimeout (completeness only) --
reg query value:                [ ] ______ ms   [ ] absent — OS default

-- Free-text anomalies / observations --
____________________________________________________________________
____________________________________________________________________

-- SC-7a: chord delivery (ACT-04 / Phase-3 SC-1) --
Ctrl+S opens Save As in Notepad?                    [ ] Y [ ] N
NumpadEnter + Right + Right + X produced "newline + cursor-right x2 + X"?  [ ] Y [ ] N
{Enter} typed a newline?                            [ ] Y [ ] N
{Tab} typed a tab?                                  [ ] Y [ ] N

-- SC-7b: sentinel-loop closure (Phase-3 SC-2) --
Injected Ctrl+Alt+F re-fired the hook?              [ ] YES (FAIL) [ ] NO (PASS)
RUN_1 observed only, never RUN_2?                   [ ] Y [ ] N
Differential (without "I1") confirms hook re-fires? [ ] Y [ ] N

-- SC-7c: no stuck modifier on mid-chord panic (Phase-3 SC-3) --
After panic mid-chord, physical `a` arrives as plain `a` (not Ctrl+A)? [ ] Y [ ] N
Reverse: user-held Ctrl is NOT spuriously released? [ ] Y [ ] N

-- SC-7d: absolute virtual-desktop mouse, secondary monitor at negative X (Phase-3 SC-4) --
Layout sketch (e.g. [SEC -1920..0][PRI 0..1920]):   ____________________
Target coords (x, y) on secondary:                   (______, ______)
Primary path: cursor landed within <=1px?            [ ] Y [ ] N [ ] N/A (single monitor)
  Observed dx, dy:                                   ( _____ , _____ )
If primary FAIL: fallback DllCall activated + re-run? [ ] Y [ ] N [ ] n/a
  Fallback path landed within <=1px?                 [ ] Y [ ] N [ ] n/a

-- SC-7e: SC-1..SC-6 non-regression with Phase 3 active --
SC-1 still PASS?                                    [ ] Y [ ] N
SC-2 still PASS?                                    [ ] Y [ ] N
SC-3 still PASS (all three sub-results)?            [ ] Y [ ] N
SC-4 still PASS (panic still fires with Phase 3)?   [ ] Y [ ] N
SC-5 still PASS (30-min soak)?                      [ ] Y [ ] N
SC-6 still PASS (all six sub-results)?              [ ] Y [ ] N

-- OVERALL Phase 2 behavioral result --
SC-1 [ ] PASS [ ] FAIL   SC-2 [ ] PASS [ ] FAIL   SC-3 [ ] PASS [ ] FAIL
SC-4 [ ] PASS [ ] FAIL   SC-5 [ ] PASS [ ] FAIL   SC-6 [ ] PASS [ ] FAIL
Phase-2 Overall: [ ] PASS  [ ] FAIL

-- OVERALL Phase 3 behavioral result (SC-7 a-e) --
SC-7a (chord)      [ ] PASS [ ] FAIL
SC-7b (sentinel)   [ ] PASS [ ] FAIL
SC-7c (no-stuck)   [ ] PASS [ ] FAIL
SC-7d (abs mouse)  [ ] PASS [ ] FAIL [ ] N/A (single monitor)
SC-7e (no-regress) [ ] PASS [ ] FAIL
Phase-3 Overall:   [ ] PASS  [ ] FAIL   Notes: ____________________________
```

---

## Reminder

Returning this filled template (and transcribing it into the Phase 2
findings) is what allows the Phase 2 behavioral gate to clear. Until it is
returned, Phase 2 behavioral verification stays **`human_needed`** — an
assumed, simulated, or fabricated pass is explicitly **rejected** and would
violate the hard-gate intent of this phase. A green
`scripts/check-foundation.sh` is the source contract only; it is **not** the
behavioral gate. The SAME hard-gate discipline applies to Phase 3:
returning the filled SC-7 a-e template is what allows the Phase-3
behavioral gate to clear. Until it is returned, Phase 3 behavioral
verification stays **`human_needed`**. A green
`scripts/check-foundation.sh` (incl. the new Phase-3 checks 26-30) is the
source contract only; it is **not** the Phase-3 gate.
