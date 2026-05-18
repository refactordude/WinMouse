# Phase 0 — On-Target Operator Test Protocol

> **Who runs this:** A human operator with physical access to the real (or an
> accurately cloned) **Windows 10 Enterprise 2016 LTSB, build 14393** target,
> logged in as a **standard user (no admin)**.
>
> **Why this exists:** The WinMouse feasibility spike `.exe` cannot be built or
> run on the Linux dev box (no AutoHotkey toolchain, no Wine). The behavioral
> truth of **SC-1** (the unsigned portable exe launches under the corporate
> AppLocker / SmartScreen / AV policy) and **SC-2** (the DPI path + ≤1px
> coordinate round-trip on the real display) can only be established on the
> physical target. This protocol makes that verification executable by a human
> and its outcome recordable.
>
> **HARD GATE — DO NOT SKIP:** Phase 0 verification stays **`human_needed`**
> until the filled RESULTS TEMPLATE at the bottom of this document is returned
> and transcribed into `docs/PHASE0-FINDINGS.md`. An *assumed* pass is
> **rejected** — assuming a pass would defeat the entire purpose of this hard
> gate (Phase 0 gates the whole roadmap). No on-target result may be inferred,
> simulated, or filled in by anyone who did not physically run the steps below.

---

## How the success criteria map to these steps

| Step group | Proves | Evidence captured |
|------------|--------|-------------------|
| **Pre** | machine identity | OS build string (expect 14393) |
| **Build** | a single-file exe is produced | build success + transfer channel |
| **SC-1a** | launches as std user, MotW intact | launch Y/N, dialog, gatekeeper signals |
| **SC-1b** | unblock path works (if needed) | launch Y/N after Unblock |
| **SC-1c** | which gatekeeper blocked (if any) | AppLocker vs SmartScreen vs AV → escape path |
| **SC-2** | DPI path + ≤1px round-trip | DPI API used, 5-point delta table, build |
| **SC-3** | decision is recordable | filled RESULTS TEMPLATE → FINDINGS |
| **SC-4** | UIPI constraint documented | doc presence check |

---

## Pre — Confirm this is the target machine

1. Press **Win+R**, type `winver`, press Enter. **Record** the line
   "Version … (OS Build **NNNNN**)". You expect build **14393**.
2. Cross-check via **Settings → System → About** ("OS build").
3. **NOTE:** `winver` / Settings are *not trusted alone* — a compatibility
   shim can lie about the version. The spike's own `RtlGetVersion` readout
   (captured in SC-2) is the **authoritative** build evidence; the spike also
   prints `A_OSVersion` beside it so any shim discrepancy is itself visible.
   Record the `winver` string here for cross-reference only.

---

## Build — On a Windows BUILD BOX (NOT the locked-down target)

> The locked-down target needs **none** of the toolchain — it only ever
> receives the finished `.exe`.

4. On a separate Windows machine where you *can* install software, install
   **AutoHotkey v2.0.26** from autohotkey.com (standard installer **or** the
   portable zip — both work).
5. Open a Command Prompt in the repo root and run `build.bat`.
   - Default `AHK_HOME` is `C:\Program Files\AutoHotkey` (standard install).
   - **Portable-zip layout override** — set the env var first, e.g.:

     ```bat
     set "AHK_HOME=D:\portable\AutoHotkey_2.0.26" && build.bat
     ```

     (The portable zip keeps the same relative layout: `AutoHotkey64.exe` in
     the root, `Ahk2Exe.exe` under `Compiler\`.)
   - Confirm the script prints **`BUILD OK -- emitted WinMouse-spike.exe`** and
     that `WinMouse-spike.exe` now exists. If it fails, the script tells you
     which path (`Ahk2Exe.exe` / `AutoHotkey64.exe`) to fix in `AHK_HOME`.
6. **Transfer `WinMouse-spike.exe` to the target via a REALISTIC channel** so
   Mark-of-the-Web (MotW) is realistic — i.e. **browser download** (e.g.
   upload to corporate file share / OneDrive then download on the target) **or
   a USB drive**. Do **not** transfer via a path that strips the
   `Zone.Identifier` ADS unless that is genuinely how the tool will be
   delivered. **Record the exact transfer channel used.**

---

## SC-1a — Launch the exe WITH Mark-of-the-Web intact (standard user)

7. Logged in as the **standard user** (no admin / no "Run as administrator"),
   **double-click** `WinMouse-spike.exe` exactly as a tester would.
8. Capture, regardless of outcome:
   - **Did it launch?** (Did the spike's PASS/FAIL MsgBox appear?) Y / N.
   - If it did **not** launch: the **exact dialog text** + a **screenshot**.
   - Is a **"Run anyway"** or **"More info"** control present in that dialog?
     (This single fact discriminates SmartScreen from AppLocker — see SC-1c.)
   - **Event Viewer** check: open Event Viewer → *Applications and Services
     Logs → Microsoft → Windows → AppLocker → EXE and DLL*. Is there an
     **Event ID 8004** (execution blocked) for `WinMouse-spike.exe`? Y / N.
   - **Does the file still exist** at its location after the attempt? (If it
     silently vanished, that is an **antivirus quarantine**, not a policy
     dialog — check the AV product's quarantine/log and record the threat
     name + AV product.)

---

## SC-1b — If blocked: remove MotW (standard-user path) and retry

> Only the **standard-user, no-admin** unblock paths — escape-path step (1).

9. Right-click `WinMouse-spike.exe` → **Properties** → on the **General** tab,
   if an **"Unblock"** checkbox is shown, tick it → **Apply** → **OK**.
   *(The checkbox only appears if a `Zone.Identifier` MotW ADS is present.)*
   Equivalent PowerShell (no admin needed):

   ```powershell
   Unblock-File -Path .\WinMouse-spike.exe
   ```

10. Double-click the exe again. **Record the launch result AFTER Unblock**
    (Y / N). If it now launches, MotW/SmartScreen was the gate and it is
    **unblockable via a documented standard-user path** — note that explicitly
    (this is part of the Go bar).

---

## SC-1c — If STILL blocked: classify the gatekeeper → escape path

Use these three signatures (they map **1:1** to the escape-path ladder):

| Gatekeeper | Signature | User-dismissible? | Escape path |
|------------|-----------|-------------------|-------------|
| **AppLocker / WDAC** | Message names the **administrator / group policy** ("blocked by your system administrator" / "blocked by group policy"); **NO "Run anyway"**; **Event ID 8004** present in the AppLocker EXE-and-DLL log | **No** — policy hard-block | **(2)** request an IT AppLocker **allow-rule** by path/publisher; if refused → **(3)** code-sign; if still blocked → **(4)** Go fallback |
| **SmartScreen** | **"Windows protected your PC"** dialog; **"More info → Run anyway"** present; standard user **can** proceed; only fires on internet-MotW files; **separate** from AppLocker | **Yes** (Run anyway), or suppress by **Unblock** (SC-1b) | **(1)** Unblock / `Unblock-File` (already attempted in SC-1b) |
| **Antivirus** | File **vanishes** / quarantine **toast** / **threat name** in the AV log; **not** a "Run anyway" dialog | No (it's removed) | **(2)** request an IT **AV exclusion**; if refused → **(4)** Go fallback |

11. **Record which gatekeeper** matched (cite the specific signal: dialog
    wording, presence/absence of "Run anyway", Event 8004 Y/N, file-vanished
    Y/N + AV product/threat name) and **which escape-path rung** that maps to.

**Escape-path ladder, in order (record the outcome of each rung attempted):**

1. right-click → **Unblock** / `Unblock-File` (standard user, no admin) ← SC-1b
2. request an **IT AppLocker allow-rule** by path or publisher
3. **code-sign** the exe
4. switch to the **pure-Go zero-CGO fallback** (pre-researched in CLAUDE.md)

---

## SC-2 — On a successful launch: transcribe the spike's self-test

When the exe launches it shows a single PASS/FAIL MsgBox. **Transcribe it
verbatim** into the RESULTS TEMPLATE. It reports:

12. **OS build, three ways, side by side** — `RtlGetVersion` (authoritative),
    registry `CurrentBuild`, and `A_OSVersion` (shim cross-check). A mismatch
    between them **is itself a finding** — record all three even if equal.
13. **DPI path used** + **which of the 3 DPI APIs were available**
    (`SetProcessDpiAwarenessContext` — expected ABSENT on 14393;
    `SetProcessDpiAwareness` (shcore) — expected present; `SetProcessDPIAware`
    (user32) — the proven path, expected present and used).
14. **5-point coordinate round-trip table** — for each of the 4 work-area
    corners + the center: target `(tx,ty)`, actual `(ax,ay)`, deltas
    `(dx,dy)`, and **PASS/FAIL** (PASS = `dx≤1 && dy≤1`). Record **all 5 rows**
    plus the **max dx / max dy** and the **overall PASS/FAIL**.
15. **Virtual-desktop metrics** — `SM_XVIRTUALSCREEN`, `SM_YVIRTUALSCREEN`,
    `SM_CXVIRTUALSCREEN`, `SM_CYVIRTUALSCREEN`, and monitor count.
16. **NOTE for the operator:** if the round-trip shows drift (deltas off by a
    scale ratio, or the cursor visibly lands elsewhere), the spike has a
    documented in-script `SetCursorPos` fallback the next build can switch to —
    record the drift verbatim so that decision can be made; do **not** "round"
    a failing delta to a pass.

---

## SC-3 — Transcribe everything into the RESULTS TEMPLATE

17. Fill **every field** of the copy-paste RESULTS TEMPLATE below. This filled
    block is then pasted **verbatim** into the *Raw Results* section of
    `docs/PHASE0-FINDINGS.md`, where it feeds the **Go/No-Go decision** that is
    also recorded as a dated row in the `.planning/PROJECT.md` Key Decisions
    table. **Blank fields are not acceptable** — write `N/A` with a reason if a
    field genuinely does not apply.

**The Go bar (verbatim — used to fill the final decision line):**
GO (stay on AHK) **iff** the exe launches as a standard user **with MotW
intact OR unblockable via a no-admin path**, **AND** the round-trip is **≤1px
at all 5 points**, **AND** it is **not hard-blocked** by AppLocker / SmartScreen
/ AV. Otherwise **NO-GO** → adopt the pure-Go zero-CGO fallback (record which
escape-path rungs were exhausted).

---

## SC-4 — Documentation check (no runtime; confirm in-repo)

18. Confirm the **UIPI permanent product constraint** and its **verbatim
    user-facing message** are recorded in **both**:
    - `.planning/PROJECT.md` (Constraints + Out of Scope), and
    - `docs/PHASE0-FINDINGS.md`.
    The exact message string is:
    `WinMouse can't send input to this window because it's running as administrator. Run the target app without elevation, or ask IT to allow-list WinMouse.`
    (This is document-only this phase — runtime detection is deferred.)

---

## RESULTS TEMPLATE  (copy-paste, fill EVERY field, paste into PHASE0-FINDINGS.md)

```text
=== WinMouse Phase 0 — On-Target Operator Results ===

Operator name:                  ____________________
Date (YYYY-MM-DD):              ____________________
Target machine identity:        ____________________ (asset tag / hostname)

-- Build / transfer --
Built on (build-box OS):        ____________________
AHK version used to build:      2.0.26 (confirm: ______)
build.bat result:               [ ] BUILD OK   [ ] FAILED (reason: ________)
Transfer channel to target:     ____________________ (browser DL / USB / share)

-- Target OS build (authoritative = RtlGetVersion) --
winver / Settings build:        ____________________ (cross-ref only)
RtlGetVersion build:            ____________________ (AUTHORITATIVE)
Registry CurrentBuild:          ____________________
A_OSVersion:                    ____________________ (shim cross-check)
Build values all agree?         [ ] yes   [ ] no (explain: ____________)

-- SC-1: launch as standard user --
Launch WITH MotW intact:        [ ] launched   [ ] blocked
  If blocked, exact dialog:     ____________________________________
  "Run anyway"/"More info"?     [ ] yes   [ ] no
  AppLocker Event ID 8004?      [ ] yes   [ ] no
  File still exists after?      [ ] yes   [ ] no (vanished = AV)
Launch AFTER Unblock:           [ ] launched   [ ] blocked   [ ] N/A (launched w/ MotW)
Gatekeeper (if blocked):        [ ] AppLocker  [ ] SmartScreen  [ ] AV  [ ] none
AV product on target:           ____________________
AV quarantine / threat name:    ____________________ (or "none")

-- SC-2: DPI + coordinate round-trip --
DPI path actually used:         ____________________
APIs available: SetProcessDpiAwarenessContext [ ]  SetProcessDpiAwareness [ ]  SetProcessDPIAware [ ]

5-point round-trip (PASS = dx<=1 AND dy<=1):
  Point        tx     ty     ax     ay     dx   dy   PASS/FAIL
  Corner TL    ____   ____   ____   ____   __   __   ________
  Corner TR    ____   ____   ____   ____   __   __   ________
  Corner BL    ____   ____   ____   ____   __   __   ________
  Corner BR    ____   ____   ____   ____   __   __   ________
  Center       ____   ____   ____   ____   __   __   ________
  max dx = ____   max dy = ____      Overall round-trip: [ ] PASS  [ ] FAIL
  MouseMove drift observed / SetCursorPos fallback needed? ______________

-- Virtual-desktop metrics --
SM_XVIRTUALSCREEN: ____  SM_YVIRTUALSCREEN: ____
SM_CXVIRTUALSCREEN: ____ SM_CYVIRTUALSCREEN: ____  Monitor count: ____

-- Escape-path ladder (outcome of each rung attempted) --
(1) Unblock / Unblock-File:          ____________________ (or "not needed")
(2) IT AppLocker allow-rule request: ____________________ (or "not needed")
(3) Code-sign the exe:               ____________________ (or "not needed")
(4) Switch to pure-Go fallback:      ____________________ (or "not needed")

-- Free-text anomalies / observations --
____________________________________________________________________
____________________________________________________________________

-- RECOMMENDED DECISION --
Recommended decision:  [ ] GO (stay on AHK)   [ ] NO-GO (adopt pure-Go fallback)
Escape path taken (if any):  ____________________
Rationale (tie to the Go bar): ______________________________________
```

---

## Reminder

Returning this filled template is what allows the Phase 0 gate to clear.
Until it is returned and transcribed into `docs/PHASE0-FINDINGS.md`, Phase 0
verification stays **`human_needed`** — an assumed or fabricated pass is
explicitly rejected and would violate the hard-gate intent of this phase.
