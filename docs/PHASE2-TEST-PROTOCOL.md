# Phase 2 (Hook Engine) + Phase 3 (Input Injection) + Phase 4 (Sequence Engine) + Phase 5 (Image-Click & Capture) — On-Target Operator Test Protocol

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
>
> **Phase 4 (Sequence Engine) addition (SC-8 a-d):** WinMouse now has a
> sequence engine wired between the Phase-2 hook and the Phase-3 injector
> (`DispatchStep` switching on `step["type"]` in {click,type,wait};
> two-call click = `InjectMouseMove` then `InjectMouseButton` per D-08;
> one-call `InjectText(step["text"])` per D-11; D-05 interruptible-wait
> `A_TickCount` deadline + 10 ms `Sleep` chunks + `State.Abort` poll for
> ACT-05; D-12 pre-step abort gate before every `DispatchStep` call;
> D-16 step-shape load-time rejection extending the Phase-2.1
> `RegisterTriggers` per-binding aggregation; D-13 WorkerTick `try/finally`
> envelope byte-preserved so the existing `ReleaseHeldModifiers_Stub` +
> `State.Running := false` contract carries forward unchanged). The
> static gate `bash scripts/check-foundation.sh` (checks 31–37) anchors the
> SOURCE shape; it cannot prove a 4-step binding actually executes the
> artefacts in order on the target, that panic during a 5 000 ms wait
> actually aborts within 50 ms, that a tight 20-click loop actually aborts
> within 25 ms between steps, or that a malformed step actually surfaces
> the aggregated MsgBox at startup. SC-8 a-d is that proof. SC-8 stays
> **`human_needed`** — an assumed/simulated/inferred pass is **REJECTED**
> (Phase 0/1/2/2.1/3 hard-gate discipline; Pitfall 5).
>
> **Phase 5 (Image-Click & Capture) addition (SC-9 a-f):** WinMouse now
> has an image-step type that locates a user-supplied PNG via FindText
> (`lib/FindText.ahk` vendored; D-01 / D-23) and clicks the matched
> region's anchor, OR aborts the sequence rather than ever clicking a
> best-guess location ("a wrong click is worse than no click" — D-02
> tight tolerance + D-03 ambiguity margin). It also adds the
> `Ctrl+Shift+NumpadDot` (+ NumLock-OFF alias `NumpadDel`) coordinate-
> capture hotkey (ACT-02). When any step fails, a two-tier failure
> surface (D-19) shows the operator which step failed and why (tray
> tooltip + queued off-worker MsgBox payload). The static gate `bash
> scripts/check-foundation.sh` (checks 38-46) anchors the SOURCE shape;
> it cannot prove an image step actually finds and clicks a target, that
> a missing template actually aborts the sequence on the target, that
> ambiguous matches actually abort, that the wait-for-appearance loop
> actually stays panic-responsive within ≤50 ms, or that the captured
> X,Y actually round-trips into a click step at the target DPI. SC-9
> a-f is that proof. SC-9 stays **`human_needed`** — an
> assumed/simulated/inferred pass is **REJECTED** (Phase 0/1/2/2.1/3/4
> hard-gate discipline; 05-RESEARCH.md Pitfall 8 — static green is
> necessary but not sufficient).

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

## SC-8 — Phase 4 (Sequence Engine) behavioral gate

> **Why this exists:** Phase 4 wires the Phase-2 hook (`State.Job`,
> `TriggerIndex`, single-flight gate) and the Phase-3 injector
> (`Inject*` chokepoints + `ReleaseHeldModifiers`) into a working
> trigger-to-completion path: an ordered list of click / type / wait
> steps runs top-to-bottom exactly once per press, panic during any wait
> or between any two steps aborts cooperatively, no modifier the injector
> pressed is left stuck, and a malformed step is REJECTED at startup
> without making the binding ever fire. The static gate `bash
> scripts/check-foundation.sh` (checks 31–37) anchors the SOURCE shape
> (D-05/08/11/12/13/16); it cannot prove the four behaviors above on the
> real LTSB target. SC-8 is that proof.
>
> SC-8 a-d is **`human_needed`** — an assumed/simulated/inferred pass is
> **REJECTED** (Phase 0/1/2/2.1/3 hard-gate discipline; 04-RESEARCH.md
> Pitfall 5 — static green is necessary but not sufficient).
>
> Latency thresholds are stated as operator-judgement targets (D-07): a
> stopwatch-grade measurement is not required; the operator reports "felt
> immediate (under ~50 ms)" / "felt sluggish (over 50 ms)" with a brief
> note describing the felt experience. If subjectively in doubt, the
> operator records the doubt; an assumed pass is rejected.

### Pre-SC-8: bindings.json fixtures

Before SC-8, place this in `winmouse.config.json` (beside `WinMouse.exe`)
and restart WinMouse so the bindings register:

- A binding **SC-8a-bind** with trigger Ctrl+Alt+A (or whatever combo your
  build can register) and a 4-step `steps[]` array exercising every
  Phase-4 step type:
  1. `{"type":"click","button":"left","count":1,"x":<editor-X>,"y":<editor-Y>}`
     where (X,Y) lands inside an open Notepad text area.
  2. `{"type":"type","text":"WinMouse Phase 4 SC-8a"}`
  3. `{"type":"wait","ms":500}`
  4. `{"type":"click","button":"left","count":2,"x":<word-X>,"y":<word-Y>}`
     where (X,Y) lands ON a typed word (so a double-click selects it).
- A binding **SC-8b-bind** with trigger Ctrl+Alt+B whose only step is
  `{"type":"wait","ms":5000}` — the long-wait fixture for panic latency.
- A binding **SC-8c-bind** with trigger Ctrl+Alt+C whose 20 steps are each
  `{"type":"click","button":"left","count":1,"x":<X_i>,"y":<Y_i>}` with
  varied non-clobbering coordinates (e.g. small horizontal sweep across
  the Notepad client area) — the tight click loop for between-steps abort
  latency.
- A binding **SC-8d-bind** with trigger Ctrl+Alt+D whose `steps[]` contains
  ONE malformed step (operator picks one — e.g.
  `{"type":"click","button":"left","count":1,"x":"100","y":200}` with `x`
  as a STRING instead of an integer; OR
  `{"type":"image","path":"foo.png"}` (unknown type — D-02 rejection); OR
  `{"type":"wait","ms":-1}` (negative — D-03 rejection)). At least one
  OTHER binding (SC-8a-bind reused) must remain valid in the SAME config
  so SC-8d can verify valid bindings still arm.

If the build does not yet expose a UI/editor (Phase 6 ships that),
hand-edit `winmouse.config.json` directly per the schema in
04-CONTEXT.md / D-01.

### SC-8a — Ordered exactly-once 4-step composite (ACT-01 + ACT-03 + ACT-05; SC-1 / SC-4)

1. Open Notepad. Click in it so it has focus. Empty the document. Note
   the editor coordinates you used in SC-8a-bind step 1 (single left
   click) and step 4 (double left click).
2. Press the SC-8a-bind trigger (Ctrl+Alt+A) ONCE.
3. **Observe** the four artefacts in order:
   - First a single left click lands at (X,Y) — Notepad's caret repositions.
   - The literal string `WinMouse Phase 4 SC-8a` appears typed.
   - A roughly 500 ms pause (perceptibly "the next thing didn't happen
     immediately").
   - A double left click at the word coordinate selects (highlights) the
     word under it.
4. Verify NO stuck modifier: immediately after the sequence, type the
   physical character `x` — confirm it arrives as plain `x`, NOT as a
   chord (no Ctrl-X cut, no Alt-X mnemonic, etc.). Record Y/N.
5. Verify single-flight clears: press the SC-8a-bind trigger AGAIN —
   confirm the same 4 artefacts repeat (exactly-once-per-press; not
   blocked by the just-finished run). Record Y/N.

**PASS** = all four artefacts arrive in order on the first trigger; no
stuck modifier observable; the second trigger fires the same sequence.
Any miss = FAIL (likely cause: step iteration order broken / wait step
swallowed / single-flight gate not reopening / modifier leaked).

### SC-8b — Panic during a long wait (ACT-05; SC-2 / SC-3 wait-abort latency ≤ 50 ms)

1. Empty Notepad and refocus it.
2. Press the SC-8b-bind trigger (Ctrl+Alt+B) — this enters the 5 000 ms
   wait step. (Nothing visible happens during the wait — that is the
   point: it is interruptible time, not a synthetic stall.)
3. **Within the first ~500 ms** of the wait (well before the natural
   5 000 ms expiry), press the global panic key (Pause / CtrlBreak).
4. Verify abort is felt as **immediate** — the operator's subjective
   measure is "the wait stopped within ~50 ms; it did not feel like it
   waited a noticeable fraction of a second after the panic press."
   Record Y/N + a free-text "felt:" note.
5. Verify NO stuck modifier and verify subsequent trigger works: press
   physical `x` — arrives as plain `x` (Y/N). Press SC-8a-bind once more
   — completes its 4 steps normally (Y/N; this re-verifies single-flight
   cleared after the abort).

**PASS** = abort felt immediate (subjective ≤ 50 ms per D-07); no stuck
modifier; next trigger fires. Any miss = FAIL (likely cause: wait
implemented as bare `Sleep <ms>` instead of D-05 chunked loop —
04-RESEARCH.md Pitfall 2).

### SC-8c — Panic during a tight click loop (ACT-01; SC-3 between-steps latency ≤ 25 ms)

1. Empty Notepad and refocus it. Note the 20 click coordinates in
   SC-8c-bind so you can recognize a partial sequence.
2. Press the SC-8c-bind trigger (Ctrl+Alt+C) — the 20-click loop begins
   firing.
3. **As soon as you observe the first 2–3 clicks** land (the cursor
   visibly hops across the click coordinates), press the global panic
   key.
4. Verify abort is felt as **immediate-between-steps** — the operator's
   subjective measure is "the cursor stopped hopping within ~25 ms of
   the panic; one or at most two more clicks landed, never the full
   remaining ~17 clicks." Record Y/N + a free-text "felt:" note +
   "clicks observed before abort: ____ / 20".
5. Verify NO stuck modifier (physical `x` is plain `x`) AND verify
   single-flight cleared (re-trigger SC-8a-bind — completes normally).
   Record Y/N for each.

**PASS** = abort felt between-steps immediate (subjective ≤ 25 ms per
D-07); the count of clicks observed before abort is small (≤ ~3); no
stuck modifier; next trigger fires. Any miss = FAIL (likely cause:
pre-step `if (State.Abort) break` gate missing in the worker — D-12 /
04-RESEARCH.md Pattern 1).

### SC-8d — Malformed step rejected at startup (D-16; V5 ASVS L1 input validation)

1. Quit WinMouse. Ensure your `winmouse.config.json` contains the
   `SC-8d-bind` with one malformed step (per Pre-SC-8 setup) AND at
   least one other valid binding (`SC-8a-bind` reused works fine).
2. Launch WinMouse.
3. **Observe** a startup MsgBox listing the rejected binding:
   - Title: "WinMouse — binding error" (existing Phase-2.1 aggregation
     surface, reused per D-16).
   - Body mentions the binding name (e.g. `SC-8d-bind`), the step index
     (e.g. `step 1` or whichever you malformed), and a reason (e.g.
     `(click) needs integer 'x'` / `unknown type 'image'` / `(wait)
     needs an integer 'ms' >= 0`). Transcribe the diagnostic line.
4. Dismiss the MsgBox.
5. Verify the malformed binding does NOT fire: press Ctrl+Alt+D
   (SC-8d-bind's trigger) — confirm NOTHING happens (no click, no
   type, no error). Record Y/N.
6. Verify the OTHER binding still fires: press SC-8a-bind's trigger —
   confirm the full 4-step composite runs (re-uses SC-8a's PASS
   criteria). Record Y/N.

**PASS** = the malformed binding is named in the startup MsgBox with the
correct step index + reason; the malformed binding does NOT fire (never
registered as a hotkey); the other valid binding DOES fire. Any miss =
FAIL (likely cause: step-shape probe missing in `RegisterTriggers` per
D-16 / 04-RESEARCH.md Pattern 3, OR ValueError not folded into the
existing `bad .=` aggregation, OR the binding was hotkey-registered
DESPITE the bad step).

---

## SC-9 — Phase 5 (Image-Click & Capture) behavioral gate

> **Why this exists:** Phase 5 plugs an `image` step type into the
> Phase-4 dispatcher (`DispatchImage` alongside the byte-stable
> `DispatchClick` / `DispatchType` / `DispatchWait` / `MouseBtnName`),
> a coordinate-capture hotkey into the Phase-2 hook layer
> (`Ctrl+Shift+NumpadDot` + NumLock-OFF alias), a two-tier failure
> surface (tray tooltip + queued off-worker MsgBox) into the worker's
> abort path, and a step-shape validator extension that folds into the
> Phase-2.1 per-binding aggregation. The static gate `bash
> scripts/check-foundation.sh` (checks 38-46) anchors the SOURCE shape
> (D-01 / D-03 / D-08 / D-12 / D-13 / D-16 / D-18 / D-19 / D-23 / D-24);
> it cannot prove the four behaviors above on the real LTSB target.
> SC-9 is that proof.
>
> SC-9 a-f is **`human_needed`** — an assumed/simulated/inferred pass is
> **REJECTED** (Phase 0/1/2/2.1/3/4 hard-gate discipline; 05-RESEARCH.md
> Pitfall 8 — static green is necessary but not sufficient).
>
> "Wrong click is worse than no click" is the highest-priority Phase-5
> invariant (CLAUDE.md Image-Matching Approach + PROJECT.md
> Reliability constraint). SC-9b (not-found) and SC-9c (ambiguity)
> directly verify this: a FAIL on either is a HARD Phase-5 failure
> that blocks shipping image-click, not a tolerance-tuning concern.
> SC-9d/e/f are reliability + responsiveness + capture round-trip
> confirmations.
>
> Latency thresholds are stated as operator-judgement targets (D-18):
> a stopwatch-grade measurement is not required; the operator reports
> "felt immediate (under ~50 ms)" / "felt sluggish (over 50 ms)" with
> a brief note describing the felt experience. If subjectively in
> doubt, the operator records the doubt; an assumed pass is rejected.

### Pre-SC-9: bindings.json fixtures + template PNG files

Before SC-9, place this in `winmouse.config.json` (beside `WinMouse.exe`)
and place the listed PNG files in the SAME directory as `WinMouse.exe`
(D-07 relative-path resolution to `A_ScriptDir`). Restart WinMouse so
the bindings register.

- A binding **SC-9a-bind** with trigger Ctrl+Alt+I (or whatever combo
  your build can register) and one step:
  `{"type":"image","path":"sc9a-target.png","anchor":"center"}`
  where `sc9a-target.png` is a small distinctive PNG capture of an
  on-screen UI element (Notepad's "File" menu word; the Windows clock
  area; a custom button). Capture this PNG on the SAME machine at the
  same DPI (D-05) — re-capturing on a different machine or DPI breaks
  the matcher.
- A binding **SC-9b-bind** with trigger Ctrl+Alt+J and one step:
  `{"type":"image","path":"sc9b-target.png"}` where `sc9b-target.png`
  is a PNG of something NOT currently on screen (e.g. a screenshot of
  a closed application's main button).
- A binding **SC-9c-bind** identical to SC-9a-bind but pointing at a
  template that appears TWICE on screen (e.g. two open Notepad windows
  with the same title bar; a button that appears in two visible
  toolbars).
- A binding **SC-9d-bind** with trigger Ctrl+Alt+K and step
  `{"type":"image","path":"sc9d-target.png","tolerance":0.01,
   "region":{"x":0,"y":0,"w":960,"h":540}}` — looser tolerance + region
  restricted to the top-left quadrant of a 1920×1080 display.
- A binding **SC-9e-bind** with trigger Ctrl+Alt+L and step
  `{"type":"image","path":"sc9e-target.png","wait_ms":5000}` — a
  5-second wait-for-appearance against a template that will appear
  mid-wait (or never, depending on the sub-test variant).
- (SC-9f is a capture-hotkey test, no binding needed.)

### SC-9a — IMG-01 happy path (image template found + clicked)

1. Open the application/window whose UI element is in `sc9a-target.png`.
   Make sure that element is fully visible on screen.
2. Press the SC-9a-bind trigger (Ctrl+Alt+I) ONCE.
3. **Observe** the cursor jump to the matched element and a left click
   fire on it (the element activates: a menu opens, a button presses,
   etc.).
4. Verify NO stuck modifier: type physical `x` — confirm it arrives as
   plain `x`. Record Y/N.
5. Verify single-flight clears: press the trigger again — the same
   match-and-click repeats. Record Y/N.

**PASS** = cursor lands on the template's anchor (center by default)
and a click fires; no stuck modifier; second trigger fires the same
sequence. Any miss = FAIL (likely cause: FindText API signature drift
— 05-RESEARCH.md Pitfall 1; DPI mismatch — D-05; wrong template
captured).

### SC-9b — IMG-02 not-found abort (no best-guess click)

1. Make sure the application/window whose UI element is in
   `sc9b-target.png` is NOT visible (close it, minimize it, or use a
   capture of a screen state that no longer exists).
2. Press the SC-9b-bind trigger (Ctrl+Alt+J) ONCE.
3. **Observe** the step FAIL:
   - Tray tooltip changes to `WinMouse — step 1 failed (not_found)` (or
     similar — `not_found` is the D-20 reason literal).
   - A modal MsgBox appears (off-worker via `SetTimer(...,-1)`) titled
     `WinMouse — Step Failed` with body containing `Step 1
     (type=image) failed.` + `Reason: not_found` + the resolved
     template path + tolerance + region + match count + wait timeout
     (per D-20 payload).
4. **Verify NO best-guess click was emitted** — the cursor stays where
   it was before the trigger (move the cursor to a known position
   BEFORE pressing the trigger; verify it has NOT moved to a different
   position after the failure). Record Y/N.
5. Dismiss the MsgBox.
6. Verify NO stuck modifier (physical `x` = `x`). Record Y/N.
7. Verify single-flight cleared: press SC-9a-bind once more — completes
   normally. Record Y/N.

**PASS** = step fails with the not_found reason; tray tooltip and
MsgBox both appear; NO click was emitted at any location; no stuck
modifier; next trigger fires. Any miss = FAIL — **the "wrong click is
worse than no click" invariant is broken** (CLAUDE.md / PROJECT.md
Reliability constraint; D-02 / D-03).

### SC-9c — IMG-03 ambiguity abort (two identical regions present)

1. Arrange two on-screen instances of the SC-9c template (e.g. open
   two Notepad windows with the same title pixel pattern; open two
   toolbars containing the same icon).
2. Press the SC-9c-bind trigger ONCE.
3. **Observe** the step FAIL with reason `ambiguous` (or similar) in
   the tray tooltip + MsgBox payload (D-20).
4. **Verify NO best-guess click was emitted** — neither instance was
   clicked (the cursor stays at its pre-trigger position).
5. Verify NO stuck modifier; verify next trigger fires (SC-9a-bind).

**PASS** = step fails with the `ambiguous` reason; NO click emitted;
no stuck modifier; next trigger fires. Any miss = FAIL — D-03
ambiguity guard broken (the 0.05 margin + runner-up proxy check).

### SC-9d — IMG-03 + IMG-04 tolerance + region restriction

1. Arrange the application/window whose UI element is in
   `sc9d-target.png` ENTIRELY within the top-left 960×540 quadrant of
   your primary display. (If your display is 1920×1080, that is the
   top-left quadrant; for other resolutions, adjust the region in
   SC-9d-bind accordingly.)
2. Press the SC-9d-bind trigger ONCE.
3. **Observe** the cursor land on the template anchor and a click fire
   — even at the looser 0.01 tolerance.
4. Move the target outside the configured region (e.g. drag the
   window to the bottom-right quadrant).
5. Press the SC-9d-bind trigger again.
6. **Observe** the step FAIL with reason `not_found` — the matcher
   does NOT find the template outside the configured region (region
   restriction enforced).
7. Verify NO best-guess click; verify next trigger (SC-9a-bind) fires.

**PASS** = inside-region match succeeds with looser tolerance;
outside-region match fails fast with `not_found`; no best-guess click;
no stuck modifier; next trigger fires. Any miss = FAIL (likely cause:
region X/Y/W/H validator wrong, OR region not passed to FindText as
x1/y1/x2/y2 correctly per D-10; OR the operator's region coordinates
don't match the target's actual position).

### SC-9e — IMG-05 wait-for-appearance + panic responsiveness (≤ 50 ms)

Run this sub-test in two variants.

**Variant A — appearance succeeds:**

1. Make sure the application/window whose UI element is in
   `sc9e-target.png` is NOT currently visible.
2. Press the SC-9e-bind trigger (Ctrl+Alt+L) — this enters the 5000 ms
   wait-for-appearance.
3. **Within the 5-second window**, bring the target on screen
   (un-minimize the window, switch to the right desktop, click the
   tab that surfaces the element).
4. **Observe** the cursor jump to the template anchor and a click
   fire (the wait detected the appearance and matched on the first
   confident hit).
5. Verify NO stuck modifier; verify next trigger fires.

**Variant B — panic during wait, ≤ 50 ms abort:**

1. Make sure the target is NOT visible AND will NOT become visible
   during the wait.
2. Press the SC-9e-bind trigger. (Nothing visible happens during the
   wait — that is the point: it is interruptible time, not a
   synthetic stall.)
3. **Within the first ~500 ms** of the wait (well before the natural
   5000 ms expiry), press the global panic key (Pause / CtrlBreak).
4. Verify abort is felt as **immediate** — the operator's subjective
   measure is "the wait stopped within ~50 ms; it did not feel like
   it waited a noticeable fraction of a second after the panic press."
   Record Y/N + a free-text "felt:" note.
5. **Verify NO MsgBox appears** for the image failure (D-19 Tier-2
   suppression when the abort was panic-driven — operator already
   intentionally disarming). The tray tooltip may still update; the
   MsgBox does not.
6. Verify NO stuck modifier; verify next trigger fires.

**PASS** = Variant A: appearance triggers a click within the wait
window. Variant B: abort felt ≤ 50 ms (D-18); no MsgBox during panic;
no stuck modifier; next trigger fires. Any miss = FAIL (likely cause:
the outer 250 ms poll cadence / inner 10 ms Sleep chunk loop wrong
— D-16 / D-18 signature; `break 2` not exiting both loops; Tier-2
MsgBox not suppressed on panic — Open Question 2 / RESEARCH §5).

### SC-9f — ACT-02 capture round-trip (cursor lands at captured X,Y)

1. Position the cursor over a deliberately-chosen on-screen point at
   a known target (e.g. a specific menu item; the center of an
   application's main button; a corner of a toolbar element).
2. Press `Ctrl+Shift+NumpadDot` (with NumLock ON) — the capture key.
3. **Observe** a modal MsgBox titled `WinMouse — Capture` with body
   `Captured: X=<int> Y=<int>` plus the copy-instructions hint. Record
   the X,Y values verbatim.
4. Dismiss the MsgBox.
5. Toggle NumLock OFF and re-test: press `Ctrl+Shift+NumpadDel` (the
   NumLock-OFF alias for NumpadDot per TRIG-03 dual-family). Verify
   the capture MsgBox appears again (this verifies the dual-family
   registration — both names fire the same handler).
6. Dismiss the MsgBox.
7. Edit `winmouse.config.json` (beside `WinMouse.exe`) to add a
   click-step binding using the captured X,Y:
   ```json
   {"name":"sc9f-test","mod":"^!","key":"F12",
    "steps":[{"type":"click","button":"left","count":1,
              "x":<captured X>,"y":<captured Y>}]}
   ```
   Restart WinMouse.
8. Position a known visible target at the captured X,Y (the same
   point you captured in step 1). Press Ctrl+Alt+F12 (or whatever
   combo you used).
9. **Verify** the cursor lands at the captured X,Y and a left click
   fires there (the captured coordinate is in the SAME virtual-desktop
   coord space as `InjectMouseMove` — D-10).
10. Verify NO MsgBox + NO capture behavior fires while the binding is
    running (D-28 — capture is no-op during single-flight). Press the
    capture key DURING the SC-9f click-step binding (if you can —
    requires a longer-running multi-step binding for the timing
    window). Record what happens.
11. Verify NO stuck modifier; verify next trigger fires.

**PASS** = capture MsgBox appears for BOTH NumpadDot AND NumpadDel
combos (dual-family); captured X,Y pasted into a click step lands the
cursor at the SAME on-screen point + a click fires; capture key is
no-op during a running sequence (D-28). Any miss = FAIL (likely cause:
CoordMode mismatch — D-14 / Phase-3 line 1055 not in effect; OR
capture writes the wrong values; OR D-28 single-flight guard missing
from CaptureCoord).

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

## SC-10 — Phase 6 (UI) behavioral gate

> **`human_needed`** until the filled SC-10 a-h RESULTS TEMPLATE block at
> the bottom of this document returns. The Phase-6 static gate
> `scripts/check-foundation.sh` (checks 47-59) is the source contract
> only; it is **not** the Phase-6 behavioral gate (mirrors Phase
> 0/1/2/2.1/3/4/5 precedent — static green is necessary but not
> sufficient). The Phase-6 invariants under scrutiny:
>
> - **BIND-01..07** (view list / add / edit / delete / name / duplicate-warn
>   / system-tray + popup window)
> - **STEP-01** (ordered step builder add/insert/delete/move)
> - **STEP-02** (enable/disable steps; disabled skipped at runtime)
> - **STEP-03** (dry-run from editor; failure step + reason shown)
> - **UI-01** (tray icon/tooltip indicates running + aborted + hooks-lost)
>
> The Phase-6 surface is a pure CONSUMER of the stable model (Phase 1),
> engine (Phase 4), and image-click (Phase 5) — no UI-thread logic leaks
> into the hook/worker contracts.

### SC-10a — BIND-07 tray + window open/close

**Setup:** Build & launch WinMouse.exe. Verify the tray icon appears
(armed state — green/default).

**Steps:**
1. **Left-click** the WinMouse tray icon. Window opens showing the
   bindings ListView (columns: # / Trigger / Name / Steps / Enabled).
2. Verify the ListView populates with the existing config bindings
   (zero bindings is also acceptable on a fresh install — Add New is
   the BIND-02 path tested in SC-10b).
3. Click the window `X` (close) button. Verify the window HIDES (not
   destroys) — the tray icon stays present.
4. Left-click the tray icon AGAIN. Verify the window re-opens cleanly
   (no "Gui has been destroyed" error — per RESEARCH Pitfall 7
   discipline).
5. Right-click the tray icon. Verify the context menu shows: Open
   WinMouse / Reload Config / Exit.
6. Click "Open WinMouse" from the right-click menu. Verify same as
   left-click (default item is Open WinMouse).

**Pass criteria:** Window opens, hides, re-opens cleanly across at
least 3 toggle cycles. Tray icon persists across window hide.

### SC-10b — BIND-01..05 CRUD

**Setup:** Window open from SC-10a.

**Steps:**
1. Click `Add New`. Verify the editor panel populates with default
   "New binding" name + no trigger + no steps. The new binding is NOT
   persisted to `winmouse.config.json` yet (lazy-write per D-04 —
   verify via `dir winmouse.config.json` shows no mtime change yet).
2. Fill the trigger (e.g. Ctrl+Numpad7) using the 3 modifier checkboxes
   + key dropdown. Verify the live preview shows "Ctrl+Numpad7" with a
   green checkmark (cheap-parallel validation per D-12).
3. Fill the name "Test Binding A".
4. Add a `click` step (Add button); fill button=left, count=1, x=400,
   y=300. Click `Apply`.
5. Click `Save`. Verify the modal dismisses; verify
   `winmouse.config.json` mtime updated (`dir winmouse.config.json`
   shows a new mtime — atomic write per D-17 + Phase-1 MoveFileExW).
6. Press Ctrl+Numpad7. Verify the cursor moves to (400, 300) and a
   left-click fires (use a test app to confirm).
7. Re-open the binding (double-click row); change the name to "Test
   Binding A renamed"; change the trigger to Ctrl+Alt+Numpad7. Save.
   Verify the old trigger (Ctrl+Numpad7) no longer fires + the new
   trigger (Ctrl+Alt+Numpad7) fires correctly.
8. Select the row in the bindings ListView; click `Delete`. Confirm
   the delete-modal. Verify the binding disappears from the ListView
   + the trigger no longer fires.

**Pass criteria:** All steps succeed; the binding is persisted /
edited / deleted as expected; the hotkey behavior matches the in-UI
state (D-19 tear-down + re-register on every Save).

### SC-10c — BIND-06 duplicate-trigger soft-warn

**Setup:** From SC-10b, ensure at least one binding (call it "BindingA")
exists with trigger Ctrl+Numpad7.

**Steps:**
1. Click `Add New`. Create "BindingB" with the SAME trigger Ctrl+Numpad7.
   Add one step (any type). Click `Save`.
2. Verify a soft-warn modal appears: "Binding shares a trigger with
   another binding. Save anyway?" with `Save Anyway` / `Cancel` buttons.
3. Click `Cancel`. Verify the save is aborted (BindingB is NOT
   persisted; BindingA remains intact + its trigger still fires).
4. Repeat steps 1-2; this time click `Save Anyway`. Verify BindingB is
   persisted. Press Ctrl+Numpad7. Verify the behavior is consistent
   with AHK Hotkey-register semantics (the second-registered handler
   silently wins per Phase-2.1 WR-04 documented behavior — operator
   notes which binding fires).

**Pass criteria:** Soft-warn modal appears on duplicate; Cancel path
leaves the first binding intact; Save Anyway path proceeds and the
AHK Hotkey behavior is consistent with the documented "second
silently wins" semantics.

### SC-10d — STEP-01 + STEP-02 step builder + enable/disable

**Setup:** Open a binding in the editor (BindingA from SC-10b).

**Steps:**
1. Click `Add` 4 times to create 4 default wait steps (ms=0 each by
   D-07).
2. Click `Insert ↑` with row 2 selected. Verify a new step is inserted
   ABOVE row 2 (row 2 shifts to row 3).
3. Select row 3; click `Move ↑`. Verify row 3 swaps with row 2.
4. Select row 5; click `Delete`. Verify row 5 is removed.
5. Toggle the row-prefix Checked checkbox on row 2 (uncheck it —
   disabled). Verify the row visually greys out (per D-11).
6. Click `Save`. Verify `winmouse.config.json` now contains
   `"enabled": false` for the disabled step (use `type
   winmouse.config.json` or open in Notepad).
7. Press the trigger. Verify the sequence runs but SKIPS the disabled
   step (use a timing-distinguishable step set — e.g. 4 wait steps of
   500/500/500/500 ms; disabling step 2 should make the sequence
   complete in ~1.5s instead of ~2s).

**Pass criteria:** All step operations succeed; disabled steps are
SKIPPED at runtime via WorkerTick `enabled == 0 continue` line (per
D-26 + RESEARCH Pitfall 1 cJson Integer-Boolean correction).

### SC-10e — Capture-button auto-fill (ACT-02 extension to in-UI)

**Setup:** Open a `click` step in the editor.

**Steps:**
1. Click `Capture` next to the X field. Verify the WinMouse window
   HIDES (not minimizes — D-09).
2. Move the cursor to a specific screen location (e.g. center of
   another application's button).
3. Press the global capture key Ctrl+Shift+NumpadDot OR click the
   editor's `Use` button (operator chooses; both paths per the
   editor-mode wrapper).
4. Verify the WinMouse window re-appears + the X and Y fields are
   populated with the captured coordinates.
5. Click `Save`. Press the binding's trigger. Verify the cursor
   lands at the captured X,Y (round-trip per ACT-02 + SC-9f).

**Pass criteria:** Capture-back-to-editor wrapper invokes Phase-5
CaptureCoord behavior + the round-trip matches the captured
coordinates (extends SC-9f to the in-UI editor case).

### SC-10f — STEP-03 dry-run pass + fail + panic [HIGH PRIORITY]

**Setup:** Open a binding in the editor.

**Steps (PASS PATH):**
1. Build a 4-step happy-path binding: wait 500 ms + type "test" + wait
   500 ms + click (200,200). Click `Dry Run`.
2. Verify the editor's step ListView updates per-step in real time:
   ⏳ Running on the current step + ✓ Pass on completed steps.
3. After the 4 steps complete, verify all 4 rows show ✓ Pass.

**Steps (FAIL PATH):**
4. Edit the binding to add a 5th step: `image` type with a path to a
   PNG that does NOT exist on disk.
5. Click `Dry Run`. Verify steps 1-4 progress ⏳→✓ as before.
6. On step 5 (the missing-PNG step), verify the row turns RED + the
   failure reason ("template not found: <path>") appears in the
   status bar below the step ListView.
7. Verify a Tier-2 MsgBox queues + appears (D-10 explicit "queued
   MsgBox IS shown on dry-run failure for richer visibility").

**Steps (PANIC PATH):**
8. Edit the binding to add a `wait` step with ms=5000 (5 seconds).
9. Click `Dry Run`. While the wait step is in progress, press the
   global panic key (Pause/Break).
10. Verify the wait step aborts within ≤ 50 ms (the dry-run loop polls
    State.Abort just like a real trigger per Phase 4 D-12 + Phase 5
    D-18). The step row turns to ⊘ (aborted) or similar.
11. Verify no modifier keys are stuck after the panic (test by pressing
    a letter in a text field — should not have Ctrl/Alt/Shift prefix).

**Pass criteria:** Dry-run happy path completes ⏳→✓ per step;
failure path turns the failed row RED + shows the reason + queues
the MsgBox; panic aborts the wait within ≤ 50 ms + no stuck
modifiers.

### SC-10g — UI-01 tray running indicator + aborted + hooks-lost

**Setup:** WinMouse running with at least one multi-step binding.

**Steps (RUNNING):**
1. Trigger a multi-step binding (e.g. 4 wait steps of 1s each).
2. Verify the tray icon SWAPS from Armed → Running on sequence
   start.
3. Verify the tooltip updates to show "WinMouse — running" or
   "running step N/M" (planner's discretion on whether N/M is
   displayed).
4. After the sequence completes, verify the tray icon swaps back
   to Armed + tooltip "WinMouse — armed".

**Steps (ABORTED):**
5. Trigger a binding that will abort (e.g. an `image` step with a
   missing PNG).
6. Verify the tray icon swaps Armed → Running → Aborted (with
   reason in tooltip).
7. Trigger any binding. Verify the tray icon auto-resets to Armed
   on the next trigger.

**Steps (HOOKS-LOST — best-effort):**
8. Simulate hooks-lost: leave WinMouse running and use a known
   method to kill the hook chain (e.g. launch another app that
   takes over WH_KEYBOARD_LL, or use the watchdog's natural
   detection path — wait for the operator-observed "hooks lost"
   transition).
9. Verify the tray icon swaps to HooksLost (warning-tinted) +
   tooltip "WinMouse — hooks dropped, watchdog re-arming".
10. Verify the watchdog re-arms (per Phase-2 invariant) + the tray
    icon swaps back to Armed.
11. If after 3 consecutive re-arm failures the modal appears,
    verify the "Global hooks could not be re-armed" modal text +
    OK / Exit buttons (per D-21).

**Pass criteria:** All 4 tray states (Armed / Running / Aborted /
HooksLost) render distinctly + auto-recover per D-15 + D-21.

### SC-10h — Window position + DPI sanity

**Setup:** WinMouse running.

**Steps:**
1. Open the WinMouse window. Move it to a non-default position (e.g.
   top-left corner of the secondary monitor if multi-monitor).
2. Resize the window (drag the bottom-right corner to a non-default
   size).
3. Close the window (hide via `X`).
4. Re-open the window via tray. Verify the position + size are
   RESTORED to where the operator left them (per D-05).
5. Edit a click step; click `Capture`; capture a coordinate at
   the target DPI. Verify the round-trip (Save + trigger) lands
   at the captured X,Y — extends SC-9f to the in-UI editor case.

**Pass criteria:** Window position + size persist across hide/show;
coordinate-capture round-trip still lands at target DPI (SC-9f
non-regression).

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

-- SC-8a: ordered exactly-once 4-step composite (ACT-01 + ACT-03 + ACT-05; SC-1 / SC-4) --
4 artefacts arrived in order (click → type → wait → double-click)?  [ ] Y [ ] N
  Artefact 1 (single click landed at editor coord):                  [ ] Y [ ] N
  Artefact 2 (string "WinMouse Phase 4 SC-8a" typed):                [ ] Y [ ] N
  Artefact 3 (≈500 ms perceptible pause before step 4):              [ ] Y [ ] N
  Artefact 4 (double-click selected the target word):                [ ] Y [ ] N
After sequence, physical `x` arrived as plain `x` (no stuck modifier)? [ ] Y [ ] N
Second trigger fired the same 4-step sequence (single-flight cleared)? [ ] Y [ ] N

-- SC-8b: panic during 5000 ms wait — abort ≤ 50 ms (ACT-05; SC-2 / SC-3) --
Abort felt immediate (subjective ≤ 50 ms per D-07)?                  [ ] Y [ ] N
  Felt note (free text):                                              ____________________
Physical `x` arrived as plain `x` after abort?                       [ ] Y [ ] N
Next trigger (SC-8a-bind) fired normally (single-flight cleared)?    [ ] Y [ ] N

-- SC-8c: panic during 20-click tight loop — abort ≤ 25 ms (ACT-01; SC-3) --
Abort felt between-steps immediate (subjective ≤ 25 ms per D-07)?    [ ] Y [ ] N
  Felt note (free text):                                              ____________________
Clicks observed before abort:                                         ______ / 20
Physical `x` arrived as plain `x` after abort?                       [ ] Y [ ] N
Next trigger (SC-8a-bind) fired normally (single-flight cleared)?    [ ] Y [ ] N

-- SC-8d: malformed step rejected at startup (D-16; V5 input validation) --
Startup MsgBox listed the malformed binding by name + step index + reason? [ ] Y [ ] N
  Transcribed diagnostic line (free text):                            ____________________
Malformed binding (Ctrl+Alt+D) did NOT fire when triggered?          [ ] Y [ ] N
Other valid binding (SC-8a-bind) still fires?                        [ ] Y [ ] N

-- OVERALL Phase 4 behavioral result (SC-8 a-d) --
SC-8a (4-step composite)        [ ] PASS [ ] FAIL
SC-8b (wait abort ≤ 50 ms)      [ ] PASS [ ] FAIL
SC-8c (click-loop abort ≤ 25 ms) [ ] PASS [ ] FAIL
SC-8d (malformed-step reject)   [ ] PASS [ ] FAIL
Phase-4 Overall:                [ ] PASS [ ] FAIL   Notes: ____________________________

-- SC-9a: IMG-01 happy path (image template found + clicked) --
Cursor jumped to template anchor and click fired?                  [ ] Y [ ] N
After sequence, physical `x` arrived as plain `x` (no stuck modifier)? [ ] Y [ ] N
Second trigger fired the same match-and-click (single-flight cleared)? [ ] Y [ ] N

-- SC-9b: IMG-02 not-found abort (no best-guess click) --
Tray tooltip changed to "step 1 failed (not_found)"?                [ ] Y [ ] N
MsgBox appeared with title "WinMouse — Step Failed" + Reason: not_found? [ ] Y [ ] N
  Transcribed MsgBox body (free text):                              ____________________
NO best-guess click was emitted (cursor stayed at pre-trigger position)? [ ] Y [ ] N
Physical `x` arrived as plain `x` after dismiss?                    [ ] Y [ ] N
Next trigger (SC-9a-bind) fired normally (single-flight cleared)?   [ ] Y [ ] N

-- SC-9c: IMG-03 ambiguity abort (two identical regions present) --
Step failed with reason "ambiguous"?                                [ ] Y [ ] N
NO click was emitted at either match location?                      [ ] Y [ ] N
Physical `x` arrived as plain `x` after dismiss?                    [ ] Y [ ] N
Next trigger (SC-9a-bind) fired normally (single-flight cleared)?   [ ] Y [ ] N

-- SC-9d: IMG-03 + IMG-04 tolerance + region restriction --
Inside-region match succeeded at looser tolerance (0.01)?           [ ] Y [ ] N
Outside-region match failed with reason "not_found"?                [ ] Y [ ] N
NO best-guess click was emitted on the outside-region case?         [ ] Y [ ] N
Physical `x` arrived as plain `x` after both runs?                  [ ] Y [ ] N
Next trigger (SC-9a-bind) fired normally?                           [ ] Y [ ] N

-- SC-9e: IMG-05 wait-for-appearance + panic responsiveness (≤ 50 ms) --
Variant A — appearance mid-wait succeeded (cursor + click landed)?  [ ] Y [ ] N
Variant B — panic during wait felt immediate (≤ 50 ms per D-18)?    [ ] Y [ ] N
  Felt note (free text):                                            ____________________
Variant B — Tier-2 MsgBox SUPPRESSED during panic (D-19 / Open Q2)? [ ] Y [ ] N
Physical `x` arrived as plain `x` after both variants?              [ ] Y [ ] N
Next trigger (SC-9a-bind) fired normally?                           [ ] Y [ ] N

-- SC-9f: ACT-02 capture round-trip --
Capture MsgBox appeared for Ctrl+Shift+NumpadDot (NumLock ON)?      [ ] Y [ ] N
  Captured X,Y values (transcribe):                                  X = ______  Y = ______
Capture MsgBox appeared for Ctrl+Shift+NumpadDel (NumLock OFF alias)? [ ] Y [ ] N
Click step using captured X,Y landed cursor at SAME on-screen point? [ ] Y [ ] N
Capture key was no-op during a running sequence (D-28 single-flight)? [ ] Y [ ] N
Physical `x` arrived as plain `x` after all runs?                   [ ] Y [ ] N
Next trigger (SC-9a-bind) fired normally?                           [ ] Y [ ] N

-- OVERALL Phase 5 behavioral result (SC-9 a-f) --
SC-9a (IMG-01 happy path)            [ ] PASS [ ] FAIL
SC-9b (IMG-02 not-found abort)       [ ] PASS [ ] FAIL
SC-9c (IMG-03 ambiguity abort)       [ ] PASS [ ] FAIL
SC-9d (IMG-03 + IMG-04 tol + region) [ ] PASS [ ] FAIL
SC-9e (IMG-05 wait + panic ≤ 50 ms)  [ ] PASS [ ] FAIL
SC-9f (ACT-02 capture round-trip)    [ ] PASS [ ] FAIL
Phase-5 Overall:                     [ ] PASS [ ] FAIL   Notes: ____________________________

-- OVERALL Phase 6 behavioral result (SC-10 a-h) --
SC-10a (BIND-07 tray + window open/close)         [ ] PASS [ ] FAIL
SC-10b (BIND-01..05 CRUD)                         [ ] PASS [ ] FAIL
SC-10c (BIND-06 duplicate-trigger soft-warn)      [ ] PASS [ ] FAIL
SC-10d (STEP-01 + STEP-02 step builder)           [ ] PASS [ ] FAIL
SC-10e (capture-button auto-fill in editor)       [ ] PASS [ ] FAIL
SC-10f (STEP-03 dry-run pass + fail + panic)      [ ] PASS [ ] FAIL
SC-10g (UI-01 tray running + aborted + hookslost) [ ] PASS [ ] FAIL
SC-10h (window position + DPI sanity)             [ ] PASS [ ] FAIL
Phase-6 Overall:                                  [ ] PASS [ ] FAIL   Notes: ____________________________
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

The SAME hard-gate discipline applies to Phase 4: returning the filled SC-8 a-d
template is what allows the Phase-4 behavioral gate to clear. Until it is
returned, Phase 4 behavioral verification stays **`human_needed`**. A green
`scripts/check-foundation.sh` (incl. the new Phase-4 checks 31-37) is the
source contract only; it is **not** the Phase-4 gate (04-RESEARCH.md
Pitfall 5).

The SAME hard-gate discipline applies to Phase 5: returning the filled
SC-9 a-f template is what allows the Phase-5 behavioral gate to clear.
Until it is returned, Phase 5 behavioral verification stays
**`human_needed`**. A green `scripts/check-foundation.sh` (incl. the
new Phase-5 checks 38-46) is the source contract only; it is **not**
the Phase-5 gate (05-RESEARCH.md Pitfall 8). The Phase-5 invariants
SC-9b (not-found abort) and SC-9c (ambiguity abort) are the
highest-priority — a FAIL on either is the "wrong click is worse than
no click" invariant breaking, which blocks shipping image-click
regardless of how SC-9a/d/e/f score (CLAUDE.md / PROJECT.md
Reliability constraint).

The SAME hard-gate discipline applies to Phase 6: returning the filled
SC-10 a-h template is what allows the Phase-6 behavioral gate to clear.
Until it is returned, Phase 6 behavioral verification stays
**`human_needed`**. A green `scripts/check-foundation.sh` (incl. the
new Phase-6 checks 47-59) is the source contract only; it is **not**
the Phase-6 gate (06-RESEARCH.md Pitfall 8). The Phase-6 UI surface is
a pure consumer of the stable model (Phase 1), engine (Phase 4), and
image-click (Phase 5); a Phase-6 regression that breaks Phase 1-5
behavior is caught by the corresponding SC-1..SC-9 sections AS WELL AS
the static gate's checks 1-46 byte-stability invariants. SC-10f
(dry-run + panic) carries the highest priority — a FAIL on the panic
sub-step (abort latency > 50 ms during a dry-run wait) is the SAFE-01
invariant breaking, which blocks shipping Phase 6 regardless of how
SC-10a-e/g/h score (PROJECT.md Safety constraint).
