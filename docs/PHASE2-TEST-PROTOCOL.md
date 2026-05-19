# Phase 2 (Hook Engine) — On-Target Operator Test Protocol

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

-- OVERALL Phase 2 behavioral result --
SC-1 [ ] PASS [ ] FAIL   SC-2 [ ] PASS [ ] FAIL   SC-3 [ ] PASS [ ] FAIL
SC-4 [ ] PASS [ ] FAIL   SC-5 [ ] PASS [ ] FAIL   SC-6 [ ] PASS [ ] FAIL
Overall: [ ] PASS  [ ] FAIL   Notes: ______________________________________
```

---

## Reminder

Returning this filled template (and transcribing it into the Phase 2
findings) is what allows the Phase 2 behavioral gate to clear. Until it is
returned, Phase 2 behavioral verification stays **`human_needed`** — an
assumed, simulated, or fabricated pass is explicitly **rejected** and would
violate the hard-gate intent of this phase. A green
`scripts/check-foundation.sh` is the source contract only; it is **not** the
behavioral gate.
