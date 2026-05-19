# Phase 1 (Foundation) — On-Target Operator Test Protocol

> **Who runs this:** A human operator with physical access to the real (or an
> accurately cloned) **Windows 10 Enterprise 2016 LTSB, build 14393** target,
> logged in as a **standard user (no admin)**. The exe is produced on a
> separate Windows **build box** (the locked-down target never needs the
> toolchain — it only ever receives the finished `WinMouse.exe`).
>
> **Why this exists:** `WinMouse.exe` cannot be built or run on the Linux dev
> box (no AutoHotkey toolchain, no Wine). The behavioral truth of the Phase 1
> success criteria — **SC-1** (a single-command `build.bat` produces a
> self-contained exe that launches as a standard user, no installer/runtime),
> **SC-3** (config persists across launch from USB / a shortcut with a
> different "Start in" / the Run dialog — i.e. the config resolves from the
> exe's own directory, never the working directory), **SC-4** (a missing
> config starts cleanly with empty defaults; a corrupt config is preserved,
> surfaced, and replaced by an empty in-memory start), and **SC-5** (writes
> are atomic and a read-only location fails loudly, never silently losing
> bindings) — can only be established on the physical target. This protocol
> makes that verification executable by a human and its outcome recordable.
>
> **HARD GATE — DO NOT SKIP:** Phase 1 behavioral verification stays
> **`human_needed`** until the filled RESULTS TEMPLATE at the bottom of this
> document is returned and transcribed into the Phase 1 findings. A static
> green run of `scripts/check-foundation.sh` is **NOT proof of on-target
> behavior** and is explicitly **not** the Phase-1 gate. An *assumed*,
> *simulated*, or *inferred* pass is **REJECTED** — assuming a pass would
> defeat the entire purpose of this hard gate. No on-target result may be
> inferred, simulated, or filled in by anyone who did not physically run the
> steps below.

---

## How the success criteria map to these steps

| Step group | Success criterion | What it proves | Evidence captured |
|------------|-------------------|----------------|-------------------|
| **Pre** | machine identity | this is the real 14393 target | OS build string (expect 14393) |
| **Build** | **SC-1** (build half) | single-command `build.bat` emits one self-contained `WinMouse.exe` | build success + transfer channel |
| **SC-1 launch** | **SC-1** (launch half) | the exe launches as a standard user, no installer/runtime, MotW intact | launch Y/N + AppLocker/SmartScreen/AV signal |
| **SC-3a/b/c** | **SC-3** | config resolves from the exe dir for USB / shortcut-with-different-"Start in" / Run-dialog launch (never the working dir) | reload Y/N for each of the 3 launch channels |
| **SC-4a** | **SC-4** (missing) | a missing config → clean empty start AND no file created by launching (lazy-write) | start Y/N + file-created Y/N |
| **SC-4b** | **SC-4** (corrupt) | a corrupt config → modal MsgBox + rename to `winmouse.config.corrupt-<UTC>.json` (original preserved) + clean empty start | MsgBox Y/N + backup filename + clean-start Y/N |
| **SC-5** | **SC-5** | a save into a read-only location fails loudly (MsgBox names path+reason); the live config is never silently lost; the atomic `MoveFileExW` path is what makes the replace safe | save-attempt result + live-config-intact Y/N |
| **A1** | RESEARCH NOTE 1 / Assumption A1 | the actual on-disk indent cJson emits (tab vs N spaces) on real bytes | recorded indent character |

> **SC-2 (DPI on-target) is NOT re-tested here.** The DPI awareness path
> (`SetProcessDpiAwarenessContext` → `SetProcessDpiAwareness` →
> `SetProcessDPIAware`) and the ≤1px coordinate round-trip were validated by
> the **Phase 0** operator run; Foundation lifts that exact proven block
> verbatim. DPI-on-hardware verification **inherits** the Phase 0 operator
> result — see `docs/PHASE0-TEST-PROTOCOL.md` (SC-2). Do **not** re-run DPI /
> coordinate hardware tests in this protocol.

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
5. Open a Command Prompt in the repo root and run **`build.bat`** (the single
   reproducible build command — there is no separate release script).
   - Default `AHK_HOME` is the standard install location.
   - **Portable-zip layout override** — set the env var first, e.g.:

     ```bat
     set "AHK_HOME=D:\portable\AutoHotkey_2.0.26" && build.bat
     ```

   - Confirm the script reports a successful build and that exactly **one
     `WinMouse.exe`** is emitted (single self-contained file — no installer,
     no sidecar runtime, no extra DLL). If it fails, the script tells you
     which path (`Ahk2Exe.exe` / `AutoHotkey64.exe`) to fix in `AHK_HOME`.
     **Record:** `build.bat` result, the exact AHK version used, and that the
     output is a single `WinMouse.exe` with no accompanying runtime files.
6. **Transfer `WinMouse.exe` to the target via a REALISTIC channel** so
   Mark-of-the-Web (MotW) is realistic — i.e. **browser download** (upload to
   a corporate share / OneDrive then download on the target) **or a USB
   drive**. Do **not** use a path that strips the `Zone.Identifier` ADS unless
   that is genuinely how the tool will be delivered. **Record the exact
   transfer channel used.**

---

## SC-1 — Launch the exe as a standard user (Mark-of-the-Web intact)

7. Logged in as the **standard user** (no admin / no "Run as administrator"),
   **double-click** `WinMouse.exe` exactly as a tester would. There is no
   tray/UI yet (deferred to Phase 6) — a successful launch is the process
   running without an error dialog (Task Manager shows it; or it exits
   cleanly with no startup error MsgBox if there is nothing to surface).
8. Capture, regardless of outcome:
   - **Did it launch?** (Process running / no startup error.) Y / N.
   - If it did **not** launch: the **exact dialog text** + a **screenshot**.
   - Is a **"Run anyway"** / **"More info"** control present? (Discriminates
     SmartScreen from AppLocker.)
   - **Event Viewer** → *Applications and Services Logs → Microsoft → Windows
     → AppLocker → EXE and DLL*: any **Event ID 8004** (execution blocked) for
     `WinMouse.exe`? Y / N.
   - **Does the file still exist** after the attempt? (If it silently
     vanished, that is an **antivirus quarantine** — record the AV product +
     threat name.)
   - Confirm **no installer ran and no runtime had to be pre-installed** — the
     single exe ran on its own (the core portability promise).

---

## SC-3 — Config resolves from the exe dir (portable launch), 3 sub-steps

> First create a *valid* config so a successful reload is observable.
> The operator **hand-writes** `winmouse.config.json` **beside the exe**
> with this exact content (a versioned envelope plus one obvious sentinel
> key so a reload is visibly observable):
>
> ```json
> { "version": 1, "bindings": [], "operatorSentinel": "PHASE1-SC3-SENTINEL" }
> ```
>
> (The `bindings` array is intentionally empty/opaque this phase; the
> `operatorSentinel` key is the human-visible proof that *this* file — the
> one beside the exe — is the one being read.)

9. **SC-3a — USB launch:** put `WinMouse.exe` **and** the hand-written
   `winmouse.config.json` together on a **USB drive**. Launch the exe from the
   USB drive. Confirm the tool reads **that** config (the sentinel-bearing one
   beside the exe). Record reload Y/N.
10. **SC-3b — Shortcut whose "Start in" differs from the exe folder:** create
    a Windows **shortcut** to `WinMouse.exe`, then edit the shortcut →
    Properties → set **"Start in"** to a *different* folder (e.g.
    `C:\Windows`) that does **not** contain a config. Launch via the
    shortcut. Confirm the tool **still** reads the config beside the exe (NOT
    the "Start in" / working directory — which has none). Record reload Y/N.
11. **SC-3c — Run dialog:** press **Win+R**, type the full path to
    `WinMouse.exe`, press Enter (this gives the process a working directory of
    `C:\Windows\System32`, not the exe folder). Confirm the tool **still**
    reads the config beside the exe. Record reload Y/N.

    > PASS for SC-3 = the *same* sentinel-bearing config is read in all three
    > launch channels. A FAIL here (config "resets" / not found when launched a
    > different way) is the exact working-directory portability bug this
    > criterion exists to catch.

---

## SC-4a — Missing config → clean empty start, NO file created (lazy-write)

12. With **NO** `winmouse.config.json` beside the exe (test this **including
    from read-only / USB media** so a write-on-launch attempt would be
    visible/fail), launch `WinMouse.exe`. Confirm:
    - The tool **starts cleanly** with empty in-memory defaults (no crash, no
      startup error dialog). Record Y/N.
    - **No `winmouse.config.json` was created merely by launching** — check
      the exe folder after launch: the file must still be absent (lazy-write:
      the file is written only on the first explicit save, which lands in a
      later phase). Record file-created Y/N (expect **N**).
    - On read-only / USB media specifically, the launch must still succeed
      (the tool does **not** refuse to launch on a read-only location).

---

## SC-4b — Corrupt config → preserved + surfaced + clean empty start

13. Place a **deliberately malformed** `winmouse.config.json` beside the exe
    (e.g. truncated JSON such as `{ "version": 1, "bindings": [` with the rest
    cut off). Note its original content first so you can confirm it was
    preserved, not overwritten.
14. Launch `WinMouse.exe`. Confirm **all three**:
    - (i) A **modal `MsgBox`** appears surfacing the read/parse error
      (there is no tray/UI yet — MsgBox is the only error surface this
      phase). Record the dialog text.
    - (ii) The bad file was **RENAMED** (moved, not copied-then-deleted, not
      overwritten) to `winmouse.config.corrupt-<UTC timestamp>.json` **beside
      the exe**. Confirm the timestamped backup exists, its contents are the
      *original malformed bytes* (data preserved for manual recovery), and the
      timestamp is UTC. Record the exact backup filename.
    - (iii) After dismissing the MsgBox the tool **starts cleanly on empty
      in-memory defaults** (does not crash; the original data was never
      destroyed or overwritten). Record clean-start Y/N.

---

## SC-5 — Read-only location → save fails loudly, no silent data loss

> **Scope note for Phase 1:** a *save-triggering* UI does not exist until
> Phase 6, so a live end-to-end save cannot be exercised by a tester in
> Phase 1. This step is documented here as a **save-path operator check to
> run once a save trigger exists** (Phase 6), AND records now that the
> **static gate already proves the atomic `MoveFileExW` / loud-fail path is
> present in source** (`scripts/check-foundation.sh` check 8: `MoveFileExW` +
> `MOVEFILE_REPLACE_EXISTING 0x1` present, `FileMove` absent; check 9: temp in
> the exe's own dir, never `%TEMP%`). Static presence is **not** the SC-5
> behavioral proof — the operator run below is.

15. Place `WinMouse.exe` + a valid `winmouse.config.json` in a
    **write-protected folder** (set the folder read-only, or use
    write-protected USB media). Trigger a save (once a save trigger exists in
    Phase 6). Confirm:
    - The save attempt **fails with an explicit modal `MsgBox`** that **names
      the path and the reason** (e.g. read-only / access denied). Record the
      dialog text.
    - The **live `winmouse.config.json` is intact** afterwards (its content
      unchanged — bindings are **never silently lost**; the failure is loud,
      not silent). Record live-config-intact Y/N.
    - The tool **keeps running** (it does not refuse to launch / does not
      crash on a read-only config location — read-only operation is allowed).
      Record Y/N.

---

## A1 — Confirm the cJson on-disk indentation (RESEARCH NOTE 1 / Assumption A1)

16. cJson v2's `pretty` is a boolean (no indent-width parameter); the exact
    whitespace it emits (a tab vs N spaces) is undocumented and could only be
    determined from real bytes. **Once a real round-trip config file exists on
    target** (i.e. after a genuine save in Phase 6, or by inspecting any
    `WinMouse.exe`-written config), the operator **opens it in a hex/plain
    editor and RECORDS the actual indentation character** the serializer
    emitted (tab, or N spaces — state which and how many). This resolves
    RESEARCH NOTE 1's open whitespace question on real bytes and is recorded
    in the Phase 1 findings (the config stays human-editable regardless of the
    exact whitespace, since JSON is whitespace-insensitive on read).

---

## Discipline (carried verbatim-style from Phase 0)

No on-target result may be **inferred, simulated, or filled in by anyone who
did not physically run the steps**. A static-gate green is not a substitute
for any row below. Returning this filled template (transcribed into the
Phase 1 findings) is what allows the Phase 1 behavioral gate to clear; until
then Phase 1 behavioral verification stays **`human_needed`**.

---

## RESULTS TEMPLATE  (copy-paste, fill EVERY field, transcribe into Phase 1 findings)

```text
=== WinMouse Phase 1 (Foundation) — On-Target Operator Results ===

Operator name:                  ____________________
Date (YYYY-MM-DD):              ____________________
Target machine identity:        ____________________ (asset tag / hostname)
Target OS build (winver):       ____________________ (expect 14393, cross-ref)

-- Build / transfer (SC-1 build half) --
Built on (build-box OS):        ____________________
AHK version used to build:      2.0.26 (confirm: ______)
build.bat result:               [ ] BUILD OK   [ ] FAILED (reason: ________)
Single self-contained WinMouse.exe (no installer / no runtime / no extra DLL)?
                                [ ] yes   [ ] no (explain: ____________)
Transfer channel to target:     ____________________ (browser DL / USB / share)

-- SC-1: launch as standard user --
Launched as standard user?      [ ] launched   [ ] blocked
  If blocked, exact dialog:     ____________________________________
  "Run anyway"/"More info"?     [ ] yes   [ ] no
  AppLocker Event ID 8004?      [ ] yes   [ ] no
  File still exists after?      [ ] yes   [ ] no (vanished = AV)
  Gatekeeper (if blocked):      [ ] AppLocker [ ] SmartScreen [ ] AV [ ] none
  AV product / threat name:     ____________________ (or "none")
No installer ran / no runtime needed?  [ ] confirmed   [ ] NO (explain: ____)

-- SC-3: config resolves from exe dir (portable launch) --
Sentinel config placed beside exe?            [ ] yes
SC-3a USB launch — sentinel config read?      [ ] yes   [ ] no
SC-3b Shortcut, "Start in" = ____________ (different folder)
       sentinel config read?                  [ ] yes   [ ] no
SC-3c Run dialog launch — sentinel config read?[ ] yes  [ ] no
Same config read in ALL THREE channels?       [ ] yes   [ ] no (which failed: ____)

-- SC-4a: missing config → clean empty start (lazy-write) --
Started cleanly with empty defaults?          [ ] yes   [ ] no
winmouse.config.json created just by launching?[ ] no (expected) [ ] YES (FAIL)
Launched OK from read-only / USB media?        [ ] yes   [ ] no

-- SC-4b: corrupt config → preserved + surfaced + clean start --
Malformed config placed (note its bytes):     ____________________
Modal MsgBox surfaced the error?              [ ] yes   [ ] no
  MsgBox text:                                ____________________________
Bad file RENAMED to backup beside exe?        [ ] yes   [ ] no
  Exact backup filename:                      winmouse.config.corrupt-________.json
  Backup timestamp is UTC?                    [ ] yes   [ ] no
  Backup contents == original malformed bytes?[ ] yes   [ ] no (FAIL — data lost)
Tool then started cleanly on empty defaults?  [ ] yes   [ ] no

-- SC-5: read-only location → loud save failure (run once save trigger exists) --
Static gate proves MoveFileExW/loud-fail in source? [ ] yes (check-foundation.sh 8/9)
Save attempt failed with explicit MsgBox naming path+reason? [ ] yes [ ] no [ ] N/A (no save trigger yet — Phase 6)
  MsgBox text:                                ____________________________
Live winmouse.config.json intact after?       [ ] yes   [ ] no (FAIL — silent loss)
Tool kept running (did not refuse / crash)?   [ ] yes   [ ] no

-- A1: cJson on-disk indentation (RESEARCH NOTE 1) --
Real round-trip config inspected?             [ ] yes   [ ] not yet (no save trigger — Phase 6)
Actual indent emitted by cJson:               [ ] tab   [ ] ____ spaces   [ ] other: ______

-- Free-text anomalies / observations --
____________________________________________________________________
____________________________________________________________________

-- OVERALL Phase 1 behavioral result --
SC-1 [ ] PASS [ ] FAIL   SC-3 [ ] PASS [ ] FAIL   SC-4 [ ] PASS [ ] FAIL
SC-5 [ ] PASS [ ] FAIL [ ] DEFERRED-to-Phase-6   A1 [ ] RECORDED [ ] DEFERRED
Overall: [ ] PASS  [ ] FAIL   Notes: ______________________________________
```

---

## Reminder

Returning this filled template (and transcribing it into the Phase 1
findings) is what allows the Phase 1 behavioral gate to clear. Until it is
returned, Phase 1 behavioral verification stays **`human_needed`** — an
assumed, simulated, or fabricated pass is explicitly **rejected** and would
violate the hard-gate intent of this phase. A green
`scripts/check-foundation.sh` is the source contract only; it is **not** the
behavioral gate.
