# Phase 0: Feasibility Spike - Research

**Researched:** 2026-05-18
**Domain:** AutoHotkey v2 Win32 DPI/coordinate APIs · Ahk2Exe single-file compile · locked-down Win10 1607 LTSB (build 14393) launch policy (MotW / AppLocker / SmartScreen / AV) · UIPI integrity boundary
**Confidence:** HIGH (Win32 + AHK API facts are doc-verified; on-target policy behavior is correctly scoped as operator-verified, not guessed)

## Summary

The locked CONTEXT.md decisions are technically sound and all confirmed against primary sources. The DPI fallback chain `SetProcessDpiAwarenessContext → SetProcessDpiAwareness → SetProcessDPIAware` is exactly correct for build 14393: `SetProcessDpiAwarenessContext` is **Windows 10 1703+ and absent on 14393** `[CITED: learn.microsoft.com SetProcessDpiAwarenessContext]`; `SetProcessDpiAwareness` is Windows 8.1+ in `Shcore.dll` `[CITED: learn.microsoft.com SetProcessDpiAwareness]`; `SetProcessDPIAware` is Vista+ in `User32.dll` and is the guaranteed-present path on 14393 `[CITED: learn.microsoft.com SetProcessDPIAware]`. The spike must declare DPI awareness by **runtime `DllCall` at the top of the script** (before any GUI/coordinate work) so the probe-and-fallback can execute — a static Ahk2Exe manifest directive would defeat the probe and is correctly rejected in CONTEXT.md.

All the AHK v2 mechanics needed (DllCall with Buffer for the POINT struct, GetProcAddress export probing, MouseMove under CoordMode, SysGet for virtual-desktop metrics, OS build detection) are first-class language features verified against the official v2 docs. AutoHotkey v2.0.26 is the current release (published 2026-05-04) `[VERIFIED: GitHub releases API]`, matching CLAUDE.md. Ahk2Exe's single-file mechanism (RCDATA `>AUTOHOTKEY SCRIPT<` resource embedded into a `.bin`-based PE) is documented to produce a fully standalone exe requiring nothing pre-installed `[CITED: autohotkey.com/docs/v2 Scripts]` — this satisfies PKG-01's "no pre-installed runtime."

The two genuinely unknowable-from-here items are correctly framed as **operator-verified on the physical target**: (a) whether the corporate AppLocker/SmartScreen/AV policy hard-blocks the unsigned portable exe (AppLocker default rules do **not** grant standard users execution from Downloads/USB, so a strict corporate policy is a real risk — this is exactly why Phase 0 is a hard gate), and (b) the literal sub-pixel coordinate round-trip on the target display. The UIPI boundary is a fixed Windows architectural fact (medium-IL → high-IL synthetic input fails silently) and is documented, not built, this phase.

**Primary recommendation:** Deliver `src/spike/feasibility.ahk` + `build.bat` + `docs/PHASE0-TEST-PROTOCOL.md` + `docs/PHASE0-FINDINGS.md` (skeleton). The AHK source probes all three DPI APIs via `GetProcAddress`, applies the best available, proves the round-trip under `SetProcessDPIAware`, prints OS build via the registry/`RtlGetVersion` (NOT the shim-affected `A_OSVersion`), and self-reports PASS/FAIL. Static checks (lint/structure) run in CI; build + launch + AV + coordinate criteria are operator-verified and fed back via the protocol's results template before the gate clears.

<user_constraints>
## User Constraints (from CONTEXT.md)

### Locked Decisions

**Spike Scope & Repo Artifacts**
- The spike `.exe`, on launch, must: (a) show a MsgBox confirming it ran plus the detected OS build number, (b) perform a `GetCursorPos` → `SendInput` coordinate round-trip self-test and report PASS/FAIL with measured-vs-expected pixel deltas, (c) report which DPI-awareness API path was actually used. One run proves success criteria 1 and 2 together.
- Source committed now: `src/spike/feasibility.ahk` + `build.bat` (Ahk2Exe one-liner using the AutoHotkey64 base). Do **not** vendor FindText.ahk / cJson.ahk yet — not needed for the spike.
- `build.bat` reads the AHK install path from an environment variable with a documented default, pins the `AutoHotkey64.exe` base, and emits `WinMouse-spike.exe`.
- Because the exe cannot be built or run on the Linux dev box, the proof substitute committed to the repo is: the source + `build.bat` + `docs/PHASE0-TEST-PROTOCOL.md` (a step-by-step on-target operator checklist with a results template). Build/run/AV/coordinate criteria are human-verified. No Wine build attempt (unavailable).

**DPI-Awareness API Path (build 14393 = Win10 1607)**
- The spike probes and reports availability of all three relevant APIs, and **proves the coordinate round-trip under `SetProcessDPIAware()`** (user32, guaranteed present on 1607, yields real physical pixels — best for QA coordinate determinism). `SetProcessDpiAwarenessContext` (1703+) is NOT on 1607; the code must degrade gracefully: `SetProcessDpiAwarenessContext` → `SetProcessDpiAwareness` (shcore) → `SetProcessDPIAware` (user32).
- DPI mode is declared via an explicit `DllCall` at the very top of the script (before any GUI or coordinate call), NOT via a static Ahk2Exe manifest directive — so the probe-and-fallback logic can run.
- "Round-trip lands on target" is measured by: `MouseMove` to known coordinates (`CoordMode "Mouse","Screen"`) → `GetCursorPos` via `DllCall`, asserting ≤ 1px delta on each axis, repeated at the four screen corners and the center.
- The spike targets the primary monitor only, but reports the virtual-desktop metrics (`SM_XVIRTUALSCREEN`, `SM_YVIRTUALSCREEN`, `SM_CXVIRTUALSCREEN`, `SM_CYVIRTUALSCREEN`) for use by later phases.

**Go/No-Go Decision & Escape Path**
- Pass bar for "Go" (stay on AHK): the exe launches as a standard user with Mark-of-the-Web intact AND the coordinate round-trip is ≤ 1px AND it is not hard-blocked by AppLocker/SmartScreen/AV (or is unblockable via a documented standard-user path). Any hard, unrecoverable failure triggers evaluation of the pre-researched Go fallback.
- Escape-path order if the portable exe is blocked: (1) right-click → Unblock / `Unblock-File` (standard user, no admin), (2) request an IT AppLocker allow-rule by path/publisher, (3) code-sign the exe, (4) switch to the pure-Go zero-CGO fallback.
- The decision is recorded as a dated row in the PROJECT.md Key Decisions table **and** in `docs/PHASE0-FINDINGS.md` with the raw on-target results.
- The on-target test is executed by a human operator following `docs/PHASE0-TEST-PROTOCOL.md`; results are returned via the protocol's results template. Phase 0 verification remains `human_needed` until those results are returned (assuming pass is explicitly rejected — it would violate the hard-gate intent).

**UIPI Constraint Documentation**
- The UIPI boundary (a standard-user process cannot drive elevated/admin windows) is documented in PROJECT.md (Constraints / Out of Scope — extend the existing entries) and the user-facing message is specified in `docs/PHASE0-FINDINGS.md`.
- Intended user-facing message wording: *"WinMouse can't send input to this window because it's running as administrator. Run the target app without elevation, or ask IT to allow-list WinMouse."*
- Detection is documented only, not built in the spike: later phases detect an ineffective `SendInput` to a foreground elevated window and surface the message. Building detection now is out of scope and deferred.

### Claude's Discretion
- Exact AHK source structure, helper function decomposition, MsgBox formatting, results-template field layout, and PHASE0-TEST-PROTOCOL.md step granularity are at Claude's discretion within the decisions above.

### Deferred Ideas (OUT OF SCOPE)
- Vendoring FindText.ahk / cJson.ahk — deferred to the phases that need them.
- Building runtime UIPI detection + the actual user-facing message surface — deferred to later phases (Phase 0 documents the constraint only).
- Multi-monitor coordinate handling beyond reporting virtual-desktop metrics — deferred to later coordinate/capture phases.
- Code signing tooling — only invoked if the on-target test shows the unsigned exe is hard-blocked (escape path 3).
</user_constraints>

<phase_requirements>
## Phase Requirements

| ID | Description | Research Support |
|----|-------------|------------------|
| PKG-01 | Tool runs as a single portable `.exe` on Windows 10 Enterprise 2016 LTSB as a standard user, with no installer and no pre-installed runtime | Ahk2Exe RCDATA single-file mechanism produces a standalone PE with the interpreter embedded — "AutoHotkey.exe is not required" `[CITED: autohotkey.com/docs/v2 Scripts]`. The unverifiable parts (does the corporate AppLocker/SmartScreen/AV policy actually permit the unsigned standard-user launch from Downloads/USB) are exactly what the on-target operator protocol proves; AppLocker default rules do NOT permit standard-user execution outside Program Files/Windows, making this a real gate, not a formality `[CITED: learn.microsoft.com AppLocker default rules]`. |
</phase_requirements>

## Standard Stack

### Core

| Library / Tool | Version | Purpose | Why Standard |
|----------------|---------|---------|--------------|
| AutoHotkey v2 | **2.0.26** (latest; published 2026-05-04) `[VERIFIED: github.com/AutoHotkey/AutoHotkey releases/latest]` | Language + interpreter for the spike script | Per CLAUDE.md locked stack. All needed primitives (DllCall, Buffer, MouseMove, SysGet, MsgBox, RegRead) are built-in. |
| Ahk2Exe | Bundled with AutoHotkey v2 install (`Compiler\` dir) | Compile `feasibility.ahk` → `WinMouse-spike.exe` | Official compiler; embeds the `.bin` interpreter + script as RCDATA into one PE `[CITED: autohotkey.com/docs/v2 Scripts]`. |
| `AutoHotkey64.exe` base | From the v2.0.26 install / portable zip | 64-bit `.bin`/`.exe` base file for Ahk2Exe `/base` | CLAUDE.md: modern LTSB images are x64. Base major version MUST match the v2 script `[CITED: autohotkey.com/docs/v2 Scripts — /base param]`. |

No third-party AHK libraries this phase (FindText.ahk / cJson.ahk explicitly deferred in CONTEXT.md).

### Win32 APIs Used (all callable from AHK v2 `DllCall`)

| API | DLL | Min OS | Role in spike | Confidence |
|-----|-----|--------|---------------|------------|
| `SetProcessDpiAwarenessContext` | User32.dll | **Win10 1703** (absent on 14393) | Probed first; expected to be missing on target → fall through | HIGH `[CITED: learn.microsoft.com/.../nf-winuser-setprocessdpiawarenesscontext]` |
| `SetProcessDpiAwareness` | **Shcore.dll** | Win 8.1 | Probed second; present on 14393 but spike proves round-trip under the user32 path | HIGH `[CITED: learn.microsoft.com/.../nf-shellscalingapi-setprocessdpiawareness]` |
| `SetProcessDPIAware` | User32.dll | Vista | **The proven path** — guaranteed on 14393, sets system-DPI-aware (no system bitmap scaling → real pixels) | HIGH `[CITED: learn.microsoft.com/.../nf-winuser-setprocessdpiaware]` |
| `GetProcAddress` / `GetModuleHandle` / `LoadLibrary` | Kernel32.dll | All | Runtime export presence probe (preferred over try/catch) | HIGH `[CITED: autohotkey.com/docs/v2 DllCall]` |
| `GetCursorPos` | User32.dll | All | Read cursor back into a POINT Buffer for the round-trip assertion | HIGH `[CITED: AHK v2 DllCall/Buffer docs]` |
| `RtlGetVersion` | Ntdll.dll | All | Shim-resistant true OS build number for the MsgBox | HIGH `[CITED: learn.microsoft.com RtlGetVersion]` |

**Installation (dev/build machine only — target needs none of this):**
```bash
# On the Windows build machine only:
# Install AutoHotkey v2.0.26 from autohotkey.com (standard install OR portable zip).
# This provides: AutoHotkey64.exe, Compiler\Ahk2Exe.exe, and the .bin base files.
# The Linux dev box CANNOT build or run this — it only commits source + scripts + protocol.
```

**Version verification performed this session:**
`https://api.github.com/repos/AutoHotkey/AutoHotkey/releases/latest` → `tag_name v2.0.26`, published `2026-05-04T02:09:38Z` `[VERIFIED: GitHub releases API, 2026-05-18]`. Matches CLAUDE.md exactly.

### Alternatives Considered

| Instead of | Could Use | Tradeoff |
|------------|-----------|----------|
| AutoHotkey v2 | Pure-Go zero-CGO (CLAUDE.md fallback) | Only invoked if the on-target test shows AHK exe is hard-blocked AND escape paths 1–3 fail. Pre-researched in CLAUDE.md; not implemented this phase. |
| Runtime `DllCall` DPI declaration | Static Ahk2Exe manifest `<dpiAware>` directive | Rejected in CONTEXT.md and correct: a static manifest sets awareness before the script runs, so the probe-and-fallback logic could never execute. Microsoft *recommends* the manifest for normal apps, but the spike's explicit purpose is to probe at runtime, so the API call is the right choice here `[CITED: learn.microsoft.com — manifest is recommended but API call is supported]`. |
| `A_OSVersion` for build number | Registry `CurrentBuild` / `RtlGetVersion` | `A_OSVersion` is affected by application-compatibility shims and reports a *lied* version when a compat shim is active `[CITED: autohotkey.com/docs/v2 Variables — "Applying compatibility settings ... causes the OS to report a different version number"]`. Use `RtlGetVersion` (kernel, shim-resistant) and/or read `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\CurrentBuild`. |

## Architecture Patterns

### Recommended Repo Structure (this phase only)
```
src/
└── spike/
    └── feasibility.ahk     # the spike: DPI probe + coord round-trip + report
build.bat                   # Ahk2Exe one-liner, env-var AHK path + AutoHotkey64 base
docs/
├── PHASE0-TEST-PROTOCOL.md # operator checklist + results template
└── PHASE0-FINDINGS.md      # skeleton: Go/No-Go decision + UIPI message + raw results
```
This establishes the `src/` + `build.bat` entry point Phase 1 extends.

### Pattern 1: Runtime DPI-awareness probe-and-fallback (top of script)

**What:** Before *any* GUI or coordinate call, probe each export with `GetProcAddress`; call the best available; record which one succeeded.
**When to use:** First executable lines of `feasibility.ahk`.

```autohotkey
; Source pattern derived from AHK v2 DllCall docs (GetProcAddress example)
; + Microsoft DPI API min-version facts.
DpiPathUsed := "none"

; Helper: does an export exist in a (loaded) module?
HasExport(dll, func) {
    hMod := DllCall("GetModuleHandle", "Str", dll, "Ptr")
    if !hMod
        hMod := DllCall("LoadLibrary", "Str", dll, "Ptr")
    if !hMod
        return 0
    return DllCall("GetProcAddress", "Ptr", hMod, "AStr", func, "Ptr") ? 1 : 0
}

ApplyBestDpiAwareness() {
    global DpiPathUsed
    ; 1703+ only — expected ABSENT on build 14393, probe anyway and report.
    ctxAvail := HasExport("user32.dll", "SetProcessDpiAwarenessContext")
    ; Win8.1+ — present on 14393 (Shcore.dll).
    shcoreAvail := HasExport("shcore.dll", "SetProcessDpiAwareness")
    ; Vista+ — guaranteed on 14393 (User32.dll). The PROVEN path per CONTEXT.md.
    user32Avail := HasExport("user32.dll", "SetProcessDPIAware")

    ; CONTEXT.md decision: PROVE the round-trip under SetProcessDPIAware (user32).
    ; Still report ctxAvail / shcoreAvail for the FINDINGS doc.
    if (user32Avail && DllCall("SetProcessDPIAware")) {
        DpiPathUsed := "SetProcessDPIAware (user32, system-DPI-aware)"
        return Map("ctx", ctxAvail, "shcore", shcoreAvail, "user32", 1)
    }
    DpiPathUsed := "FAILED — no DPI awareness applied"
    return Map("ctx", ctxAvail, "shcore", shcoreAvail, "user32", user32Avail)
}
```
Note: `SetProcessDPIAware` returns BOOL nonzero on success `[CITED: learn.microsoft.com SetProcessDPIAware]`. Once awareness is set, repeat calls fail (ERROR_ACCESS_DENIED) — call exactly once `[CITED: learn.microsoft.com SetProcessDpiAwareness remarks]`.

### Pattern 2: GetCursorPos round-trip with a POINT Buffer

**What:** Move to a known screen coord, read it back, assert |delta| ≤ 1px on both axes, at 5 points (4 corners + center).

```autohotkey
; POINT { LONG x; LONG y } — two 32-bit ints, 8 bytes total.
; Buffer + NumGet per AHK v2 docs.
CoordMode "Mouse", "Screen"     ; absolute screen coords (CLAUDE.md requirement)

GetCursor() {
    pt := Buffer(8, 0)                       ; sizeof(POINT) = 8
    DllCall("GetCursorPos", "Ptr", pt)       ; Buffer auto-passes its .Ptr
    return { x: NumGet(pt, 0, "Int"), y: NumGet(pt, 4, "Int") }
}

RoundTripPoint(tx, ty) {
    MouseMove tx, ty, 0                       ; Speed 0 = instant; SendInput-mode = instantaneous
    Sleep 15                                  ; allow the move to settle before reading back
    c := GetCursor()
    return { tx:tx, ty:ty, ax:c.x, ay:c.y, dx:Abs(c.x - tx), dy:Abs(c.y - ty),
             pass:(Abs(c.x - tx) <= 1 && Abs(c.y - ty) <= 1) }
}
```
- `MouseMove X, Y, Speed` — coords relative to active window unless CoordMode changed it; Speed 0 = instant; under SendInput/SendPlay mode the move is instantaneous regardless of Speed `[CITED: autohotkey.com/docs/v2 MouseMove]`.
- The MouseMove doc explicitly notes `DllCall("SetCursorPos","int",X,"int",Y)` "may work better in certain multi-monitor configurations" — keep as a documented in-script fallback if MouseMove shows drift on the target `[CITED: autohotkey.com/docs/v2 MouseMove]`.
- Choose the 5 test points just *inside* the work area (e.g. `+2 / -2` px from edges) — exact-corner pixels can be claimed by the cursor-trap/edge and skew the read.

### Pattern 3: Virtual-desktop + primary metrics via SysGet

```autohotkey
; SysGet(Property) returns the system metric. Indices verified against AHK v2 SysGet docs.
priW  := SysGet(0)   ; SM_CXSCREEN  (primary width)  == A_ScreenWidth
priH  := SysGet(1)   ; SM_CYSCREEN  (primary height) == A_ScreenHeight
vx    := SysGet(76)  ; SM_XVIRTUALSCREEN
vy    := SysGet(77)  ; SM_YVIRTUALSCREEN
vw    := SysGet(78)  ; SM_CXVIRTUALSCREEN
vh    := SysGet(79)  ; SM_CYVIRTUALSCREEN
mons  := SysGet(80)  ; SM_CMONITORS (informational)
```
All indices `[CITED: autohotkey.com/docs/v2 SysGet]` (table explicitly lists 0,1 ↔ SM_CXSCREEN/SM_CYSCREEN, 76,77 ↔ SM_XVIRTUALSCREEN/SM_YVIRTUALSCREEN, 78,79 ↔ SM_CXVIRTUALSCREEN/SM_CYVIRTUALSCREEN, 80 ↔ SM_CMONITORS).

### Pattern 4: Shim-resistant OS build number

```autohotkey
; A_OSVersion is affected by compat shims — do NOT rely on it for the gate evidence.
; Primary: RtlGetVersion (kernel, ignores manifest/shim version lies).
GetTrueBuild() {
    ; RTL_OSVERSIONINFOW: DWORD dwOSVersionInfoSize; dwMajor; dwMinor; dwBuildNumber; dwPlatformId; WCHAR szCSDVersion[128]
    osvi := Buffer(284, 0)
    NumPut("UInt", osvi.Size, osvi, 0)
    if (DllCall("ntdll\RtlGetVersion", "Ptr", osvi) = 0) {   ; STATUS_SUCCESS = 0
        maj := NumGet(osvi, 4,  "UInt")
        min := NumGet(osvi, 8,  "UInt")
        bld := NumGet(osvi, 12, "UInt")
        return maj "." min "." bld          ; expect "10.0.14393" on target
    }
    ; Fallback: registry (user-readable, no admin).
    try return "10.0." RegRead("HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion", "CurrentBuild")
    return A_OSVersion " (UNVERIFIED — RtlGetVersion+registry both failed)"
}
```
- `RtlGetVersion` is the kernel equivalent of `GetVersionEx` and is *not* subject to the compatibility-shim version lie that affects `GetVersionEx`/`A_OSVersion` `[CITED: learn.microsoft.com RtlGetVersion; learn.microsoft.com GetVersionEx — "If compatibility mode is in effect, GetVersionEx reports the OS as it identifies itself"]`.
- Report all three for the FINDINGS doc: `RtlGetVersion` result, registry `CurrentBuild`, and `A_OSVersion` (so a shim discrepancy is *visible*, which is itself a finding).

### Anti-Patterns to Avoid
- **Static `;@Ahk2Exe-...dpiAware` / manifest DPI directive:** kills the runtime probe. CONTEXT.md forbids it; correct.
- **Trusting `A_OSVersion` as the build evidence:** shim-affected; could print `10.0.14393` while the real build differs, or vice-versa. Use `RtlGetVersion`.
- **Asserting the round-trip at exact screen corners (0,0 / W-1,H-1):** edge cursor-traps and DPI virtualization rounding can produce a spurious >1px delta. Test 2px inside.
- **Calling a DPI setter without first probing the export:** on 14393 `SetProcessDpiAwarenessContext` does not exist; calling it blind throws `Error: The specified function could not be found inside the DLL` `[CITED: autohotkey.com/docs/v2 DllCall — error list]`. Probe with `GetProcAddress` first (catchable, no thread abort).
- **Building UIPI detection now:** explicitly deferred. Phase 0 documents the constraint + message string only.
- **A Wine build attempt on the Linux box:** Wine is unavailable and CONTEXT.md forbids it. The repo deliverable is source + build script + operator protocol.

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---------|-------------|-------------|-----|
| Reading the cursor position | Manual hook / polling loop | `DllCall("GetCursorPos", "Ptr", buf)` + `NumGet` | One Win32 call; the POINT struct is 8 bytes; AHK Buffer handles memory safety `[CITED: AHK v2 Buffer/NumGet]`. |
| Detecting if a DPI API exists | try/catch around a blind `DllCall` | `GetProcAddress` on `GetModuleHandle`/`LoadLibrary` | Doc-recommended pattern; no thread-abort risk; cleaner than catching the "function not found" Error `[CITED: autohotkey.com/docs/v2 DllCall — GetProcAddress example]`. |
| True OS build number | Parsing `ver` output / `A_OSVersion` | `RtlGetVersion` (+ registry fallback) | Shim-resistant; `A_OSVersion`/`GetVersionEx` lie under compat shims `[CITED: learn.microsoft.com; AHK v2 Variables]`. |
| System/virtual screen metrics | Enumerate monitors by hand | `SysGet(0/1/76..80)` | Built-in; exact indices documented `[CITED: AHK v2 SysGet]`. |
| Single-file packaging | Custom self-extractor | Ahk2Exe `/base AutoHotkey64.exe` | RCDATA `>AUTOHOTKEY SCRIPT<` mechanism yields a true standalone PE, nothing pre-installed `[CITED: autohotkey.com/docs/v2 Scripts]`. |
| Exe version metadata (AV/SmartScreen friction) | Post-build resource editor | `;@Ahk2Exe-Set*` directives in-script | First-class compiler directives; self-describing single artifact `[CITED: autohotkey.com/docs/v2 Ahk2ExeDirectives]`. |

**Key insight:** Every spike primitive is a one-liner Win32/AHK built-in. The *engineering risk* in Phase 0 is not the code — it is whether the corporate launch policy permits the unsigned standard-user exe. That risk is unknowable from Linux and is correctly pushed to the operator protocol.

## Ahk2Exe Single-File Compile (verified)

**CLI form** `[CITED: autohotkey.com/docs/v2 Scripts — Running the Compiler]`:
```
Ahk2Exe.exe /in <script.ahk> /out <out.exe> /base <path\AutoHotkey64.exe> [/icon ic.ico] [/compress 0]
```
- `/in` mandatory; `/out` defaults to script basename + `.exe`; `/base` must be a `.bin` or `.exe` whose **major version equals the script's** (v2 base for a v2 script) `[CITED: Scripts — /base param]`.
- `/compress 0` recommended for the spike (no MPRESS/UPX dependency, and packers raise AV heuristics — keep the spike binary plain to isolate policy failures).
- Base-file location in a v2 install: the **`Compiler\`** subfolder of the AutoHotkey install dir holds `Ahk2Exe.exe`; `AutoHotkey64.exe` is in the install root. In the portable zip the layout is the same relative structure. `build.bat` should resolve both from one env var (e.g. `%AHK_HOME%`).

**Single-file mechanism (PKG-01 evidence):** Ahk2Exe embeds a Win32 RCDATA resource named **`>AUTOHOTKEY SCRIPT<`** into a `.bin` base; the compiled exe "becomes a standalone executable; that is, AutoHotkey.exe is not required... contains: the AutoHotkey interpreter, the script, any files it includes" `[CITED: autohotkey.com/docs/v2 Scripts]`. This is the documentary basis for "no pre-installed runtime."

**Friction-reducing directives** (place as `;@Ahk2Exe-...` comments in `feasibility.ahk`) `[CITED: autohotkey.com/docs/v2 Ahk2ExeDirectives]`:
- `;@Ahk2Exe-SetMainIcon <ico>` — embed an icon (optional; default AHK icon otherwise).
- `;@Ahk2Exe-Set Description, WinMouse Feasibility Spike` — also sets the Task-Manager process name on Win8+.
- `;@Ahk2Exe-Set ProductName, WinMouse` / `;@Ahk2Exe-Set CompanyName, ...` / `;@Ahk2Exe-Set Version, 0.0.1` — populate version-info (reduces "unknown publisher" anonymity that worsens SmartScreen reputation; does NOT substitute for a code-signing certificate). Valid property names verified: `CompanyName, Copyright, Description, FileVersion, InternalName, Language, LegalTrademarks, Name, OrigFilename, ProductName, ProductVersion, Version`.

**build.bat shape (Claude's discretion on exact text):**
```bat
@echo off
REM AHK_HOME = AutoHotkey v2 install dir. Default = standard install path.
if "%AHK_HOME%"=="" set "AHK_HOME=C:\Program Files\AutoHotkey"
set "AHK2EXE=%AHK_HOME%\Compiler\Ahk2Exe.exe"
set "BASE=%AHK_HOME%\AutoHotkey64.exe"
"%AHK2EXE%" /in "src\spike\feasibility.ahk" /out "WinMouse-spike.exe" /base "%BASE%" /compress 0
```

## Common Pitfalls

### Pitfall 1: DPI virtualization silently rewrites the round-trip coordinates
**What goes wrong:** If the spike runs *DPI-unaware* on a display scaled >100%, `GetCursorPos`/`MouseMove` operate in a virtualized 96-DPI coordinate space — the round-trip may pass internally but the cursor physically lands somewhere else, OR cross-process queries return scaled values.
**Why it happens:** A DPI-unaware process is auto-scaled by the system; a system-DPI-aware (`SetProcessDPIAware`) process gets real physical pixels on the primary monitor `[CITED: learn.microsoft.com PROCESS_DPI_AWARENESS — virtualization table]`.
**How to avoid:** Apply `SetProcessDPIAware` *first* (CONTEXT.md decision), and have the operator verify on a target with a non-100% scale if any exists. Report the active DPI path in the MsgBox so a virtualized run is visible.
**Warning signs:** Round-trip deltas of exactly the scale ratio (e.g. 1.5×/2× off), or pass-internally-but-cursor-visibly-elsewhere.

### Pitfall 2: AppLocker default rules do not permit standard-user execution from Downloads/USB
**What goes wrong:** The unsigned spike exe launched from `Downloads\` or a USB drive is hard-blocked before it runs a single line.
**Why it happens:** AppLocker's built-in default executable rules allow (a) Everyone → `%ProgramFiles%`, (b) Everyone → `%WinDir%`, (c) BUILTIN\Administrators → all. **There is no default rule permitting a standard user to run from a user-writable path** like Downloads or a removable drive `[CITED: learn.microsoft.com Understanding AppLocker default rules]`. A corporate "deny by default + only signed publishers" policy makes an unsigned portable exe non-runnable as a standard user.
**How to avoid:** This is precisely why Phase 0 is a hard gate. The operator protocol must distinguish AppLocker block from SmartScreen/AV (see Pitfall 4) and trigger the escape-path ladder.
**Warning signs:** "This app has been blocked by your system administrator" / "This program is blocked by group policy"; Event Viewer → `Applications and Services Logs → Microsoft → Windows → AppLocker → EXE and DLL`, **Event ID 8004** (block) `[CITED: learn.microsoft.com Using Event Viewer with AppLocker]`.

### Pitfall 3: `A_OSVersion` reports a shimmed build, falsifying the gate evidence
**What goes wrong:** The MsgBox prints a build that isn't the machine's real build (a compat shim, or AHK's own manifest, lies).
**Why it happens:** `A_OSVersion` reflects compatibility settings `[CITED: AHK v2 Variables]`; `GetVersionEx` behaves likewise under compat mode `[CITED: learn.microsoft.com GetVersionEx]`.
**How to avoid:** Use `RtlGetVersion` as primary, registry `CurrentBuild` as fallback, and print `A_OSVersion` *alongside* them so any discrepancy is itself recorded as a finding.

### Pitfall 4: Operator cannot tell *why* the exe didn't run (AppLocker vs SmartScreen vs AV)
**What goes wrong:** "It didn't work" feedback that doesn't tell us which escape path to take.
**Why it happens:** Three independent gatekeepers with different UX:
- **AppLocker / WDAC (policy hard-block):** message names the administrator/group policy; **no "Run anyway"**; Event ID 8004. Escape: IT allow-rule (path/publisher) or sign — *not* user-dismissible. `[CITED: learn.microsoft.com AppLocker event viewer / default rules]`
- **SmartScreen (MotW + low reputation):** "Windows protected your PC" dialog; an unsigned/unknown-reputation exe triggers it; a **standard user CAN proceed via "More info → Run anyway"**; removing MotW (Unblock) suppresses it and needs no admin. SmartScreen is *separate* from AppLocker and only acts on internet-MotW files `[CITED: learn.microsoft.com SmartScreen overview — reputation-based, no-reputation = warning; separate from internal/share files]`.
- **Antivirus (Defender/3rd-party):** file vanishes/quarantine toast/threat-name in AV log; not a dialog you "Run anyway." Escape: AV exclusion via IT, or switch stack.
**How to avoid:** Operator protocol must capture: exact dialog wording + screenshot, presence/absence of a "Run anyway"/"More info", Event Viewer AppLocker 8004 presence, and whether the file still exists after the attempt. These three signatures map 1:1 to the escape-path ladder.

### Pitfall 5: Mark-of-the-Web present → unblock path differs by transport
**What goes wrong:** Operator removes MotW one way; the corporate policy still blocks (because the block was AppLocker, not MotW).
**Why it happens:** MotW is the `Zone.Identifier` NTFS alternate data stream added by browsers/email when a file comes from the internet `[CITED: learn.microsoft.com — MS-FSCC Zone.Identifier; SmartScreen overview]`. It drives SmartScreen, *not* AppLocker. Standard-user MotW removal (all no-admin): right-click → Properties → **Unblock** checkbox (only shown if the `Zone.Identifier` ADS exists), `Unblock-File` in PowerShell, or copying via a path that doesn't propagate ADS. A USB-copied file may carry MotW too (depends on source).
**How to avoid:** Protocol tests **both** "MotW intact (as downloaded)" and "after Unblock" so the FINDINGS doc records the real launch behavior in each state — the Go bar in CONTEXT.md is explicitly "MotW intact OR unblockable via a documented standard-user path."

## UIPI Boundary (document-only this phase)

**Fact:** User Interface Privilege Isolation prevents a lower-integrity process (a standard user runs at **medium IL**) from sending synthetic input or window messages to a higher-integrity window (an elevated/admin app runs at **high IL**). A non-UIAccess medium-IL process calling `SendInput` against an elevated foreground window: **the call returns success but the input has no effect — it is silently dropped; neither the return value nor GetLastError indicates UIPI as the cause** `[CITED: learn.microsoft.com — Power Automate UIPI: "Your application can only send commands to applications of the same or lower elevation"; archived MSDN forum "SendInput fail because UIPI"]`.

**The only bypass** is running with **UIAccess** integrity, which Windows gates behind a mandatory PKI signature check (a properly signed executable installed in a secure location) — i.e. not available to an unsigned standard-user portable exe `[CITED: learn.microsoft.com — UAC only-elevate-UIAccess; SmartScreen/UIAccess signature requirement]`. Running elevated would also bypass UIPI but violates the project's hard "standard user, no admin" constraint.

**Implication for WinMouse (permanent product boundary):** WinMouse cannot drive elevated/admin windows. This is architectural, not a bug. CONTEXT.md fixes the user-facing message verbatim: *"WinMouse can't send input to this window because it's running as administrator. Run the target app without elevation, or ask IT to allow-list WinMouse."* Detection (an ineffective SendInput to a foreground elevated window) is **deferred to a later phase** — Phase 0 only records the constraint in PROJECT.md (extend Constraints/Out-of-Scope; REQUIREMENTS.md already lists "Admin/elevation to drive elevated apps" as out of scope) and the message string in `docs/PHASE0-FINDINGS.md`.

## Operator Test Protocol Shape

`docs/PHASE0-TEST-PROTOCOL.md` (granularity = Claude's discretion) must walk the operator through, and capture evidence for, each success criterion:

| Step | Operator action | Evidence captured |
|------|-----------------|-------------------|
| Pre | Confirm machine is the target: `winver` / Settings → About; record build | OS build string (expect 14393) |
| Build | On a Windows build box (NOT the locked target), run `build.bat`; transfer `WinMouse-spike.exe` to the target via the **realistic** channel (download/USB so MotW is realistic) | build success, transfer method |
| SC-1a | Double-click the exe **with MotW intact**, as the standard user | Did it launch? If not: exact dialog text + screenshot; "Run anyway"/"More info" present? ; Event Viewer AppLocker 8004 present? ; file still exists? |
| SC-1b | If blocked: right-click → Properties → Unblock (or `Unblock-File`), retry | launch result after unblock |
| SC-1c | If still blocked: record which gatekeeper (AppLocker/SmartScreen/AV per Pitfall 4 signatures) | escape-path determination |
| SC-2 | On successful launch, read the MsgBox | OS build (RtlGetVersion / registry / A_OSVersion), DPI path used, per-point round-trip table (tx,ty,ax,ay,dx,dy,PASS/FAIL ×5), virtual-desktop metrics, overall PASS/FAIL |
| SC-3 | Operator transcribes results into the results template | feeds Go/No-Go |
| SC-4 | (Doc check) Confirm UIPI constraint + message recorded in PROJECT.md / FINDINGS | doc presence |

**Results template fields** (in the protocol, copy-paste block): target build; transfer channel; launch-with-MotW (Y/N + gatekeeper); launch-after-unblock (Y/N); DPI path used + which of the 3 APIs were available; 5-point round-trip table; max dx/dy; virtual-desktop metrics; AV product + any quarantine; AppLocker 8004 (Y/N); operator name + date; free-text anomalies.

**Go/No-Go recording mechanics:**
- PROJECT.md Key Decisions table — append a dated row, format consistent with existing rows, e.g.:
  `| 2026-MM-DD | Stack Go/No-Go | GO — AHK v2 portable exe launches as standard user on build 14393, round-trip ≤1px, not hard-blocked (MotW unblockable) | Phase 0 on-target operator test |`
  (or `NO-GO — <gatekeeper> hard-block, escape paths 1–3 exhausted → adopt pure-Go fallback`).
- `docs/PHASE0-FINDINGS.md` — full raw results table, the chosen DPI path, the UIPI message string, and the escape-path outcome.
- Phase 0 verification stays `human_needed` until the filled results template is returned (an assumed pass is explicitly rejected — it would violate the hard-gate intent).

## Validation Architecture

`nyquist_validation: true` in config → section included. The Linux-build / Windows-verify split means validation is **bimodal**: static checks run in-repo/CI; behavioral criteria are operator-verified on the target with documented evidence artifacts.

### "Test Framework"
| Property | Value |
|----------|-------|
| Framework | None standard for AHK; static validation = AHK v2 syntax check + repo structure assertions + protocol-completeness checks (shell/grep-based) |
| Config file | none — see Wave 0 |
| Quick run command | `bash scripts/check-spike.sh` (lint/structure — see Wave 0) |
| Full suite command | static suite + the returned operator results template (manual gate) |

AHK has no unit-test runner appropriate here and the dev box has no AHK toolchain — so "automated tests" for this phase are **static structural/contract checks**, and the behavioral truth is the operator evidence. This is honest and correct, not a gap to paper over.

### Phase Requirements → Validation Map
| Criterion | Behavior | Validation type | Automated (in-repo) check | Operator-verified evidence |
|-----------|----------|-----------------|---------------------------|----------------------------|
| SC-1 (PKG-01) launch as std user, MotW intact, under AppLocker/SmartScreen/AV | exe runs unsigned, no admin | **Static**: source compiles to single-file via Ahk2Exe (mechanism doc-confirmed); `build.bat` present, env-var + AutoHotkey64 base pinned; no manifest DPI directive present | **Operator**: launch result + gatekeeper signature + Event 8004 + AV state (test protocol) |
| SC-2 DPI API identified + round-trip ≤1px | probe 3 APIs, prove under SetProcessDPIAware, ≤1px ×5 | **Static**: source contains GetProcAddress probe for all 3 APIs in the correct fallback order; round-trip asserts ≤1px at 5 points; uses CoordMode Mouse,Screen; build number via RtlGetVersion/registry not A_OSVersion-only | **Operator**: MsgBox screenshot + 5-point delta table from the real display |
| SC-3 Go/No-Go recorded with escape path | decision persisted | **Static**: PROJECT.md has a Key Decisions row placeholder + FINDINGS skeleton with escape-path ladder | **Operator**: filled decision row + raw results in FINDINGS |
| SC-4 UIPI constraint documented + message | permanent constraint + fixed string | **Static**: PROJECT.md Constraints/Out-of-Scope extended; FINDINGS contains the exact CONTEXT.md message string verbatim | (doc-only; no runtime) |

### Sampling Rate
- **Per task commit:** `bash scripts/check-spike.sh` (AHK v2 syntax-style lint where feasible + structural assertions: files exist, fallback order present, message string verbatim, no static DPI directive).
- **Per wave merge:** full static suite.
- **Phase gate:** static suite green **AND** completed operator results template returned showing SC-1/SC-2 pass (or a recorded NO-GO that triggers the fallback path). `human_needed` until returned.

### Wave 0 Gaps
- [ ] `scripts/check-spike.sh` — static contract checks (no AHK runtime needed): assert `src/spike/feasibility.ahk` exists; assert it references `SetProcessDpiAwarenessContext`, `SetProcessDpiAwareness`, `SetProcessDPIAware` in that fallback order; assert `GetCursorPos` + `RtlGetVersion` present; assert no `dpiAware`/manifest DPI compiler directive; assert `build.bat` uses an env var + `AutoHotkey64` base; assert `docs/PHASE0-TEST-PROTOCOL.md` and `docs/PHASE0-FINDINGS.md` exist and FINDINGS contains the verbatim UIPI message string.
- [ ] (Optional, nice-to-have) An AHK v2 syntax linter is not available on the Linux box; structural grep checks substitute. Document this substitution explicitly so it isn't mistaken for a skipped test.

*No conventional test framework install applies — AHK + locked Windows target + Linux dev box make static-contract + operator-evidence the correct (and only honest) validation model.*

## State of the Art

| Old Approach | Current Approach | When Changed | Impact |
|--------------|------------------|--------------|--------|
| `<dpiAware>` manifest only | `DPI_AWARENESS_CONTEXT` / `SetProcessDpiAwarenessContext` is the modern recommendation | Win10 1703 | Irrelevant on 14393 (1703-only API absent) — confirms the spike must fall back to `SetProcessDpiAwareness`/`SetProcessDPIAware`. |
| `GetVersionEx` for OS version | `RtlGetVersion` / version helper APIs (GetVersionEx shimmed since Win8.1) | Win8.1+ | Spike must use `RtlGetVersion` for trustworthy build evidence. |
| AHK v1 | AHK v2.0.x (2.0.26 current) | ongoing | CLAUDE.md mandates v2; confirmed current. |

**Deprecated/outdated for this phase:**
- Static manifest DPI declaration — *correct for production apps* but wrong for this probe-spike (CONTEXT.md).
- `A_OSVersion` as authoritative build — shim-affected; relegated to a cross-check, not the evidence.

## Assumptions Log

| # | Claim | Section | Risk if Wrong |
|---|-------|---------|---------------|
| A1 | The target's AppLocker/SmartScreen/AV policy specifics are unknown from here; the unsigned exe *may* be hard-blocked | Pitfalls 2/4, Validation | This is the central Phase-0 unknown — correctly resolved by the operator protocol, not by research. Low risk because it is explicitly gated, not assumed. |
| A2 | `AutoHotkey64.exe` and `Ahk2Exe.exe` live in the install root and `Compiler\` subfolder respectively for v2.0.26 | Ahk2Exe section | Low — `build.bat` resolves via one env var; operator can correct the path. Verify on the build machine during execution. |
| A3 | `RtlGetVersion` returns STATUS_SUCCESS (0) and the 284-byte RTL_OSVERSIONINFOW layout (size@0, major@4, minor@8, build@12) is correct | Pattern 4 | Low — well-established struct; registry `CurrentBuild` fallback covers any failure; all three values printed so discrepancies are visible. |
| A4 | A USB-transferred copy may or may not carry MotW depending on source; protocol tests both MotW-intact and unblocked | Pitfall 5 | Low — protocol explicitly tests both states, so the real behavior is recorded regardless. |

## Open Questions

1. **Does the specific corporate AppLocker/WDAC policy permit an unsigned standard-user exe from Downloads/USB?**
   - What we know: AppLocker *default* rules do not; corporate policies vary; SmartScreen is dismissible by a standard user but AppLocker/WDAC is not.
   - What's unclear: the actual deployed policy on the physical target.
   - Recommendation: **On-target verification item.** The operator protocol's gatekeeper-signature steps resolve it; result drives the escape-path ladder. Do not guess.

2. **Exact sub-pixel round-trip behavior on the target display (scaling factor, multi-monitor edge cases).**
   - What we know: under `SetProcessDPIAware` on a single primary monitor, real physical pixels are expected; `MouseMove`+`GetCursorPos` should round-trip ≤1px.
   - What's unclear: the target's actual scale setting and whether `MouseMove` vs `SetCursorPos` matters there.
   - Recommendation: **On-target verification item.** Spike reports the 5-point delta table; `SetCursorPos` fallback is in-script-documented if MouseMove drifts.

## Environment Availability

| Dependency | Required By | Available (Linux dev box) | Version | Fallback |
|------------|-------------|---------------------------|---------|----------|
| AutoHotkey v2 / Ahk2Exe | Building the spike exe | ✗ (no AHK, no Wine) | — | Build performed on the Windows build machine by operator; repo ships source + `build.bat` |
| Windows 10 1607 LTSB build-14393 target | Launch/AV/coordinate verification | ✗ | — | Human operator runs on the physical target per protocol |
| `bash` / `grep` (static checks) | Wave 0 contract checks | ✓ | system | — |
| git | Committing artifacts | ✓ | system | — |

**Missing dependencies with no fallback:** none that block *this phase's deliverables* — the deliverables are source + scripts + protocol, all producible on Linux. The exe build and on-target run are by-design operator tasks (not dev-box blockers).
**Missing with fallback:** AHK toolchain (→ operator builds on Windows); the target machine (→ operator runs the protocol and returns the results template).

## Security Domain

`security_enforcement` not set false in config → section included. This phase writes no auth/session/crypto code; it is a launch/coordinate spike. Relevant security-adjacent facts already covered above:

| ASVS Category | Applies | Standard Control / Note |
|---------------|---------|--------------------------|
| V1 Architecture | yes | UIPI integrity boundary documented as a permanent product constraint (medium-IL → high-IL input is blocked by design). |
| V5 Input Validation | n/a | No external input parsed (no config file this phase — deferred to Phase 1). |
| V6 Cryptography | n/a (this phase) | Code signing only enters as escape-path #3 if the unsigned exe is hard-blocked — not implemented now. |
| V10 Malicious Code | yes (operational) | Plain (`/compress 0`) unsigned binary; operator must distinguish AV quarantine from policy block (Pitfall 4) so an AV false-positive isn't misread as an AHK-stack failure. |

| Threat pattern | STRIDE | Standard mitigation / handling |
|----------------|--------|--------------------------------|
| Unsigned exe blocked by AppLocker/WDAC | (Operational, not an attack) | Escape-path ladder: Unblock → IT allow-rule → code-sign → Go fallback. |
| Synthetic input to elevated window (privilege boundary) | Elevation of Privilege (Windows *prevents* it) | Accept the UIPI boundary as a permanent constraint; do not attempt UIAccess/elevation (violates standard-user constraint). |
| MotW / SmartScreen reputation friction | (Operational) | Document standard-user unblock paths; populate version metadata via Ahk2Exe directives to reduce anonymity. |

## Sources

### Primary (HIGH confidence)
- learn.microsoft.com `/windows/win32/api/winuser/nf-winuser-setprocessdpiaware` — Vista+, User32.dll, `BOOL SetProcessDPIAware()`, == SYSTEM_AWARE context.
- learn.microsoft.com `/windows/win32/api/shellscalingapi/nf-shellscalingapi-setprocessdpiawareness` — Win8.1+, Shcore.dll, `HRESULT SetProcessDpiAwareness(PROCESS_DPI_AWARENESS)`, E_ACCESSDENIED if already set.
- learn.microsoft.com `/windows/win32/api/winuser/nf-winuser-setprocessdpiawarenesscontext` — **Win10 1703+** (absent on 14393), User32.dll, `BOOL SetProcessDpiAwarenessContext(DPI_AWARENESS_CONTEXT)`.
- learn.microsoft.com `/windows/win32/api/shellscalingapi/ne-shellscalingapi-process_dpi_awareness` — UNAWARE=0, SYSTEM_DPI_AWARE=1, PER_MONITOR_DPI_AWARE=2; DPI virtualization behavior table.
- learn.microsoft.com `/windows/security/.../applocker/understanding-applocker-default-rules` — default exe rules (ProgramFiles/Windows for Everyone; all for Administrators); no default standard-user user-writable-path rule.
- learn.microsoft.com `/windows/security/.../applocker/using-event-viewer-with-applocker` — Event ID 8004 = execution block.
- learn.microsoft.com `/troubleshoot/power-platform/.../uipi-issues` — UIPI: "Your application can only send commands to applications of the same or lower elevation."
- learn.microsoft.com `/windows/security/.../microsoft-defender-smartscreen/` — reputation-based (no reputation → warning); separate from internal/share files; integrated into Win10.
- autohotkey.com/docs/v2 — DllCall (GetProcAddress probe, error list, Buffer/Ptr types), Buffer, NumGet, NumPut, MouseMove (CoordMode, Speed, SetCursorPos note), SysGet (SM_ index table), Scripts (Ahk2Exe CLI, RCDATA `>AUTOHOTKEY SCRIPT<`, standalone exe), Ahk2ExeDirectives (Set/SetMainIcon/Base/AddResource + property names), Variables (`A_OSVersion` shim caveat).
- GitHub `api.github.com/repos/AutoHotkey/AutoHotkey/releases/latest` — v2.0.26, published 2026-05-04 (verified this session).

### Secondary (MEDIUM confidence)
- learn.microsoft.com RtlGetVersion / GetVersionEx — RtlGetVersion is the kernel equivalent; GetVersionEx is shim-affected ("reports the OS as it identifies itself" under compat mode). RtlGetVersion shim-resistance corroborated across the version-detection Q&A threads; treated as well-established practice.
- learn.microsoft.com MS-FSCC Zone.Identifier — MotW = `Zone.Identifier` NTFS ADS.

### Tertiary (LOW confidence — none load-bearing)
- Community corroboration of the silent SendInput-drop UIPI symptom (archived MSDN forum) — used only to reinforce the doc-confirmed Power Automate statement.

## Metadata

**Confidence breakdown:**
- Win32 DPI / UIPI / AppLocker / SmartScreen facts: HIGH — Microsoft Learn primary docs, min-version requirements explicit.
- AHK v2 API mechanics + Ahk2Exe: HIGH — official v2 docs fetched verbatim this session.
- On-target launch outcome & exact pixel round-trip: correctly **not** assigned a confidence — by design these are operator-verified, not researchable from Linux.
- AHK current version: HIGH — GitHub releases API verified 2026-05-18 (v2.0.26).

**Research date:** 2026-05-18
**Valid until:** ~2026-06-17 (30 days; Win32/UIPI facts are effectively permanent for build 14393; only the AHK release version moves — re-check `releases/latest` if planning slips a month).
