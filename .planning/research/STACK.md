# Stack Research

**Domain:** Portable Windows background hotkey-macro / input-automation tool for QA (locked-down Win10 LTSB 2016, standard user, single self-contained .exe)
**Researched:** 2026-05-18
**Confidence:** HIGH (core language/runtime + Win32 APIs); MEDIUM (image-matching reliability tuning — inherently empirical)

---

## TL;DR Recommendation

**Build it in AutoHotkey v2 (v2.0.26), compiled to a single `.exe` with the official `Ahk2Exe` compiler using the AutoHotkey64 base, plus a hand-editable JSON sidecar config.**

This is the single best fit for *every* hard constraint simultaneously:

- The compiled `.exe` embeds the interpreter — **zero runtime to pre-install** (no .NET, no Python, no VC++ redist). It is a self-contained Win32 PE.
- Runs fine as a **standard user** with **no installer** and **no admin** — `RegisterHotKey`, low-level hooks, `SendInput`, GDI screen capture, and `ImageSearch` are all standard-user APIs.
- AutoHotkey is a mature Win32 application that runs on Windows 7+ — **Windows 10 1607 LTSB 2016 is comfortably in range**.
- Global hotkeys, the panic key, synthetic input (mouse/keyboard/text), numpad+modifier handling, system tray, and a GUI window are all **first-class, built-in language features** — this domain is literally what AHK was built for. No glue code against raw Win32.
- Image-based click is built in (`ImageSearch`) with a robust community library (`FindText`) as a reliability upgrade — **no OpenCV / no native runtime needed**.

The realistic runner-up is **Go (pure-Go, no CGO) calling Win32 via `golang.org/x/sys/windows`**. It also produces a single dependency-free `.exe` that runs on Win10 1607, but you write substantially more low-level code (hooks, tray, GUI, message loops, template matching) yourself. Recommended only if a strong reason to avoid AHK emerges (see "Stack Patterns by Variant").

**.NET (even Native AOT) and Python are not recommended** — see "What NOT to Use" for the specific constraint each one breaks.

---

## Recommended Stack

### Core Technologies

| Technology | Version | Purpose | Why Recommended |
|------------|---------|---------|-----------------|
| **AutoHotkey v2** | **2.0.26** (released 2026-05-04; use latest 2.0.x) | Language + runtime for hotkeys, input synthesis, tray, GUI | Purpose-built for global-hotkey input automation on Windows. Built-in `Hotkey`, `Send`/`SendInput`, `Click`, `ImageSearch`, `TraySetIcon`/tray menu, and `Gui`. Compiled exe bundles the interpreter — meets no-runtime/no-installer/standard-user constraints. Runs on Windows 7+ → covers Win10 1607 LTSB. v2 (not v1) for a clean, maintainable, strongly-structured codebase. |
| **Ahk2Exe** | Bundled with AutoHotkey v2 install (official compiler repo `AutoHotkey/Ahk2Exe`) | Compile `.ahk` → single self-contained `.exe` | Official compiler. Embeds the `.bin` interpreter base + script as an RCDATA resource (`>AUTOHOTKEY SCRIPT<`) into one PE. Output requires nothing pre-installed on the target. Use the **AutoHotkey64.exe** base file (64-bit; matches modern x64 LTSB images). |
| **FindText** (AHK v2 library) | Latest v2 release (≥ v9.7; single-file `FindText.ahk`) | Reliable on-screen image/template location for the image-click step | Pure-AHK, no native deps. Tunable fault tolerance (`err0` background / `err1` text), dilation algorithm (v9.7+) for slightly deformed/anti-aliased targets, and can be set to near-exact (`0.00001`) when reliability must trump flexibility. Vendored as a single `.ahk` file `#Include`d at compile time — nothing extra to ship. |
| **JSON sidecar config** | Format only (see Supporting Libraries for parser) | Hand-editable persistence for bindings/sequences beside the exe | Bindings are nested/structured (a list of bindings, each with an ordered list of typed steps). JSON expresses nesting cleanly, is universally understood by QA engineers, and has a solid pure-AHK parser. INI cannot represent nested arrays without ugly conventions; TOML has no mature AHK parser. |

### Supporting Libraries

| Library | Version | Purpose | When to Use |
|---------|---------|---------|-------------|
| **cJson.ahk** (G33kDude/cJson) | Latest (AHK v2 branch) | Parse/serialize the JSON sidecar config | Always — read config on startup, write on edit/save. Fast C-backed-where-available but degrades to pure AHK; ships as a single `#Include`d `.ahk` (no DLL). If a zero-dependency-file preference is strict, a small pure-AHK JSON lib (e.g. `JSON.ahk` by `thqby`) is an acceptable substitute. |
| **FindText.ahk** | ≥ v9.7 (v2) | Image template matching (listed in Core; restated as the implementation of the image-click feature) | The image-click step. Prefer over built-in `ImageSearch` for reliability (tolerance + dilation). Keep built-in `ImageSearch` as a documented fallback path. |
| Built-in `ImageSearch` | n/a (language built-in) | Simple/fast exact-ish screen image search | Fallback / sanity comparison only. Use when the template is a crisp, unscaled, opaque UI element. Not the primary path because it requires near-exact size/shade match and is fragile to anti-aliasing/DPI. |
| Built-in `Gui` | n/a (language built-in) | Tray popup management window (view/add/edit/delete bindings + step builder) | Always — the management/popup UI. No external GUI toolkit needed. |
| Built-in tray API (`A_TrayMenu`, `TraySetIcon`, `#NoTrayIcon` control) | n/a (language built-in) | System-tray presence + context menu | Always — the persistent background tray UI. |

### Development Tools

| Tool | Purpose | Notes |
|------|---------|-------|
| **AutoHotkey v2 install (dev machine only)** | Provides `AutoHotkey64.exe`, the `Ahk2Exe` compiler, and `.bin` base files | Install on the build machine only. The *target* LTSB machine never needs AHK installed — it only ever sees the compiled `.exe`. |
| **VS Code + "AutoHotkey v2 Language Support" extension** (thqby) | Editing, IntelliSense, syntax, debugging | De-facto standard AHK v2 dev environment in 2025/2026. Optional but strongly recommended. |
| **Ahk2Exe CLI** | Scriptable single-file build | `Ahk2Exe.exe /in WinMouse.ahk /out WinMouse.exe /base "<path>\AutoHotkey64.exe"` — drive from a one-line `build.bat` so the portable artifact is reproducible. |
| **A signed/icon resource (optional)** | Embed tray/app icon + version info into the exe | Use `;@Ahk2Exe-SetMainIcon` and `;@Ahk2Exe-Set*` compiler directives in-script so the single artifact is self-describing. No code signing required for standard-user execution, but corporate AV/SmartScreen friction is reduced by version metadata. |

## Installation

```bash
# --- DEV MACHINE ONLY (target LTSB machine needs NONE of this) ---

# 1. Install AutoHotkey v2 (provides interpreter + Ahk2Exe compiler + .bin bases)
#    Download AutoHotkey v2.0.26 from autohotkey.com and run the standard install,
#    OR use the portable zip (no admin needed even to develop).

# 2. Vendor single-file libraries into the repo (no package manager in AHK):
#    - FindText.ahk        (>= v9.7, AHK v2)   -> ./lib/FindText.ahk
#    - cJson.ahk           (AHK v2 branch)     -> ./lib/cJson.ahk
#    Commit these into the project; #Include them from the main script.

# 3. Build the single portable artifact:
"C:\Program Files\AutoHotkey\Compiler\Ahk2Exe.exe" ^
  /in  WinMouse.ahk ^
  /out WinMouse.exe ^
  /base "C:\Program Files\AutoHotkey\v2\AutoHotkey64.exe" ^
  /compress 0

# Result: WinMouse.exe  (single self-contained PE, ~1-2 MB)
# Ship:   WinMouse.exe + winmouse.config.json   (copy both to any LTSB machine)
```

There is no `npm`/`pip` step — AHK has no package manager. Dependencies are **vendored single `.ahk` files** committed to the repo and `#Include`d, so they are compiled *into* the exe. This is a feature for this domain: nothing to resolve, nothing to ship, nothing to break offline.

## Win32 API Strategy (applies regardless of language choice)

This section is prescriptive for the implementation phases. In AHK these are wrapped by language features; the rationale still matters because the *behavior* must be correct.

| Concern | Recommendation | Rationale |
|---------|----------------|-----------|
| **Global hotkeys (trigger bindings)** | Use **`RegisterHotKey`** semantics (AHK `Hotkey()` / `::` use this where possible). | Cleanest, lowest-overhead, OS-arbitrated. Works for standard user, fires while other apps focused. AHK's `Hotkey` abstracts `RegisterHotKey` and falls back to the keyboard hook automatically when a binding needs hook semantics (e.g. `~`, custom combos). |
| **Numpad + modifier without clobbering normal numpad typing** | Bind to the **explicit numpad scancodes** (`Numpad0..Numpad9`, `NumpadDot`, etc.) **with the per-binding modifier required** (`^Numpad1`, `!Numpad1`, `+Numpad1`). In AHK, `NumpadX` (NumLock-on names) vs `NumpadEnd/Home/...` (NumLock-off names) are distinct — bind the **NumLock-ON names** and document that NumLock must be on, OR bind both name families to the same handler for NumLock-state independence. | The modifier requirement (a Key Decision in PROJECT.md) is exactly what prevents clobbering bare numpad typing. NumLock state changes which "key name" the numpad emits at the OS level — handling **both** name families is the robust path and a known downstream implementation concern. |
| **Panic / abort hotkey** | Register as a **low-level hook hotkey** (AHK: prefix with `$` or it's promoted automatically) so it cannot be swallowed by the app under test and fires even during a running send. Make the abort flag checked between every step and abort `SendInput` mid-sequence. | The panic key must win unconditionally. A hook-based hotkey + cooperative cancellation flag is the reliable pattern. `SendInput` is atomic per call — keep per-step sends small so abort latency stays low. |
| **Synthetic input (clicks, typing, key combos)** | Use **`SendInput`** (AHK `Send`/`SendInput`/`Click` default to this). For absolute-coordinate clicks use `MouseMove`/`Click` with `CoordMode "Mouse", "Screen"`. | `SendInput` is the modern, fastest, most reliable injection API; not blocked for standard users; injects an atomic batch the target app can't interleave. `SendEvent`/`SendPlay` are fallbacks only if a specific target rejects `SendInput`. |
| **Absolute screen coordinates** | Always set `CoordMode "Mouse","Screen"` and `CoordMode "Pixel","Screen"`. Capture coordinates with the same CoordMode used to replay them. | Eliminates window-relative drift — QA determinism requirement. |
| **DPI** | Compile/declare the process **DPI-unaware** (or per-monitor handled consistently) and capture + replay coordinates and templates under the *same* DPI context. Document the assumption. | Mixed DPI awareness is the #1 cause of "click lands in the wrong place" and "image not found" — must be pinned for QA reliability (see PITFALLS.md from sibling research). |

## Image-Matching Approach (reliability is a hard requirement)

Prescriptive decision: **Primary = `FindText` (tuned toward exact); Fallback/diagnostic = built-in `ImageSearch`. Do NOT bundle OpenCV.**

- **Why not OpenCV / GoCV / opencv-ahk:** OpenCV is the gold standard for normalized-cross-correlation template matching and *is* faster (~30 ms vs ~300 ms for naive search), but it requires shipping `opencv_world*.dll` (tens of MB) alongside the exe and frequently a VC++ runtime — which **breaks the single-self-contained-exe and no-preinstalled-runtime constraints**. The performance gain is irrelevant here: a per-trigger image-click that takes 100-300 ms is perfectly acceptable for QA macro use; correctness matters, latency does not.
- **Why `FindText` over built-in `ImageSearch`:** built-in `ImageSearch` requires the on-screen region to match the template's size and (within a 0-255 shade tolerance) color almost exactly; it is fragile against anti-aliasing, sub-pixel rendering, and any DPI scaling. `FindText` converts target + screen to a tolerant binary representation with separate text/background fault tolerances and a left/right dilation algorithm (v9.7+) that markedly improves matching of slightly deformed/anti-aliased targets — far more robust for real UI.
- **Honoring "a wrong click is worse than no click":** set `FindText` tolerances *tight* (e.g. `err0`/`err1` very small, near `0.00001`) so it behaves close to exact-match and **returns not-found rather than a loose false positive**, then **abort the sequence immediately on not-found** (matches the PROJECT.md hard requirement). Optionally require the match score/region to be unambiguous (single hit) before clicking.
- **DPI/anti-aliasing tolerance:** mitigated primarily by pinning DPI awareness (above) and capturing templates on the target resolution; `FindText`'s tolerance/dilation absorbs residual anti-aliasing. This is inherently empirical — flag image-click as a phase needing a dedicated reliability test pass (see Confidence note).

## Alternatives Considered

| Recommended | Alternative | When to Use Alternative |
|-------------|-------------|-------------------------|
| AutoHotkey v2 (2.0.x) | AutoHotkey v1.1 | Only if reusing a large existing v1 codebase. For greenfield, **v2** — cleaner scoping/error handling/maintainability; equally compilable and runtime-free. No reason to start new work in v1. |
| AutoHotkey v2 | **Go 1.26 (pure Go, `CGO_ENABLED=0`) + `golang.org/x/sys/windows`** | Choose if the team strongly prefers Go, needs heavier non-input logic, or distrusts AHK's maintainability for a larger codebase. Still produces a single dependency-free static `.exe` that runs on Win10 1607 (Go min target = Win10). **Caveat:** you implement WH_KEYBOARD_LL hooks, `RegisterHotKey`, `SendInput`, tray (`Shell_NotifyIcon`), a Win32 message-loop GUI, and template matching by hand. Use a **pure-Go zero-CGO** tray (e.g. `lutischan-ferenc/systray`-style) — **avoid `getlantern/systray`, `fyne.io/systray`, `energye/systray`: they require CGO**, which pulls a C toolchain and can introduce runtime/redist concerns. |
| AutoHotkey v2 | Rust + `windows`/`windows-sys` crate | Viable single static `.exe`, runs on Win10 1607, no runtime. Most engineering effort of all options for this specific feature set with the least domain leverage. Pick only for long-term maintainability of a much larger product than v1 scope. |
| AutoHotkey v2 | C/C++ Win32 (MSVC, static CRT `/MT`) | Smallest, zero-runtime exe if `/MT` static-links the CRT. Maximum control, maximum effort, no domain shortcuts. Justifiable only with strong existing C++ Win32 expertise and a need this AHK can't meet. |
| `FindText` | Built-in `ImageSearch` | Use for crisp, opaque, unscaled UI elements where speed/simplicity matters and the target is pixel-stable. Keep as documented fallback. |
| `FindText` | OpenCV (opencv-ahk / GoCV) | Only if a future milestone *relaxes* the single-exe/no-runtime constraint AND sub-30 ms matching or scale/rotation invariance becomes a real requirement. Not for v1. |
| JSON sidecar | INI | Use INI only if the config can be flattened to non-nested key/value (it cannot here — ordered typed step lists are inherently nested). |
| JSON sidecar | TOML | Would be more comment-friendly for hand editing, but there is no mature, single-file AHK v2 TOML parser. Not worth the risk for v1. |

## What NOT to Use

| Avoid | Why | Use Instead |
|-------|-----|-------------|
| **.NET (framework-dependent)** | Requires the .NET runtime pre-installed — **violates no-preinstalled-runtime** on a locked-down LTSB box where you cannot guarantee/installation it. | AutoHotkey v2 compiled exe |
| **.NET self-contained / single-file (non-AOT)** | Produces a large exe that on launch extracts the runtime to a temp/app dir; works *technically* without preinstall, but: big footprint, antivirus/extraction friction in locked-down envs, and JIT. Heavier and riskier than needed. | AutoHotkey v2 compiled exe |
| **.NET Native AOT** | *Closest* .NET option (true native single exe, runs on Win10 1607-E per .NET 8 supported-OS list, depends only on the in-box Universal C Runtime which ships with Win10). But: **build requires Visual Studio 2022 + Desktop C++ workload**, you still hand-write all Win32 interop (hooks/tray/SendInput/GUI), no domain leverage, and any unannotated reflection/COM dependency breaks at runtime. High effort for zero domain benefit vs AHK. | AutoHotkey v2 (or pure-Go if .NET ecosystem is mandated) |
| **Python + PyInstaller/Nuitka** (PyAutoGUI, keyboard, pynput) | "Onefile" builds self-extract to temp on every launch (slow start, AV flags, fails on locked-down temp policies). `keyboard`/global-hook libs often **need admin**. Heavy. **Violates no-installer-spirit + reliability + standard-user constraints in practice.** | AutoHotkey v2 |
| **getlantern/systray, fyne.io/systray, energye/systray** | All **require `CGO_ENABLED=1`** → need a C toolchain at build and risk runtime/redist coupling; defeats the clean single-static-exe rationale for the Go path. | If Go path: a pure-Go zero-CGO Win32 tray, or just call `Shell_NotifyIcon` directly via `golang.org/x/sys/windows`. |
| **Electron / Tauri / any web-UI shell** | Massive footprint, bundled browser/runtime, overkill for a tray + small management window; portability and "just run on LTSB" suffer. | AutoHotkey v2 `Gui` |
| **OpenCV bundled as DLL (opencv-ahk, GoCV, EmguCV)** | Tens-of-MB native DLL(s) + often VC++ redist → **breaks single-exe + no-runtime**. Perf benefit irrelevant for per-trigger QA macros. | `FindText.ahk` (pure AHK) |
| **AutoHotkey v1 for greenfield** | Legacy syntax, weaker structure/error handling, harder to maintain a growing codebase. No runtime/packaging advantage over v2. | AutoHotkey v2 |
| **32-bit (AutoHotkey32) base unless required** | Modern Win10 LTSB images are x64; 64-bit avoids edge cases with 64-bit target apps and is the default. | AutoHotkey64.exe base (fall back to 32-bit only if a 32-bit-only LTSB image is confirmed) |

## Stack Patterns by Variant

**If the team accepts AutoHotkey (default / recommended):**
- AHK v2.0.26 + `Ahk2Exe` (AutoHotkey64 base) + vendored `FindText.ahk` + vendored `cJson.ahk`, JSON sidecar.
- Because it satisfies every hard constraint with the *least* code and the most domain-native primitives — fastest path to a reliable v1.

**If AutoHotkey is rejected (corporate policy bans AHK exes / AV blocklists it):**
- Go 1.26, `CGO_ENABLED=0`, `golang.org/x/sys/windows` for all Win32 (RegisterHotKey, WH_KEYBOARD_LL via `SetWindowsHookExW`, `SendInput`, `Shell_NotifyIcon`, GDI `BitBlt` screen capture), pure-Go zero-CGO tray, pure-Go template matching (capture via `kbinani/screenshot` or direct GDI; implement normalized-cross-correlation/SAD over `image.RGBA`), JSON sidecar via stdlib `encoding/json`.
- Build: `set CGO_ENABLED=0 && go build -ldflags "-H=windowsgui -s -w"` → single static exe, runs on Win10 1607, no runtime, no admin.
- Because it is the only other option that produces a truly self-contained dependency-free exe on Win10 1607 without a preinstalled runtime — at the cost of writing the Win32 plumbing yourself. **Verify AHK exes aren't AV-blocklisted in the target corp BEFORE committing to AHK** (common real-world failure mode).

**If a smaller binary / deep control is required and C++ expertise exists:**
- C/C++ Win32 + MSVC, link CRT statically (`/MT`), no MFC. Smallest zero-runtime exe. Highest effort, no domain shortcuts — only with a concrete justification beyond v1 scope.

## Version Compatibility

| Component | Compatible With | Notes |
|-----------|-----------------|-------|
| AutoHotkey v2.0.26 | Windows 7 → Windows 11; **Windows 10 1607 LTSB 2016 ✅** | AHK is a native Win32 app; 1607 is well within support. Verify on the actual LTSB image during the first hardware phase. |
| Ahk2Exe (bundled) | AutoHotkey v2 base files | Must compile with a **v2** base (`AutoHotkey64.exe`), not a v1 base, or a v2 script won't run. Pin the base path in `build.bat`. |
| FindText.ahk ≥ v9.7 | AutoHotkey v2 | Use the **v2** branch of FindText (a v1 branch also exists — do not mix). Single file, `#Include`d. |
| cJson.ahk (v2 branch) | AutoHotkey v2 | Single file, no DLL required for core JSON; degrades to pure AHK. |
| Compiled WinMouse.exe | Win10 1607 LTSB, **standard user, no admin, no installer, no runtime** ✅ | The whole point: ship `WinMouse.exe` + `winmouse.config.json`, copy between machines, run. |
| .NET 8 / .NET 9 (reference only) | Win10 1607 listed as supported (1607 **E**) | Confirms .NET *could* run on the OS, but framework-dependent needs preinstall and AOT needs hand-written interop — still not recommended (see What NOT to Use). |
| Go 1.26 (reference, alt path) | Min target Windows 10 / Server 2016 | Win10 1607 is the floor of Go's support — acceptable, but no older. Use `CGO_ENABLED=0`. |

## Sources

- AutoHotkey GitHub Releases API (`AutoHotkey/AutoHotkey`) — **latest = v2.0.26, 2026-05-04** — HIGH
- AutoHotkey v2 docs: Ahk2Exe / Script Compiler Directives / "Using the Program" / Scripts (Definition & Usage — RCDATA `>AUTOHOTKEY SCRIPT<` single-file mechanism) — HIGH
- AutoHotkey v2 docs: ImageSearch (size/shade tolerance, anti-alias/translucency limits, `*n` / `*Trans` options) — HIGH
- AutoHotkey Community + the-Automator: FindText library v2 (`err0`/`err1` fault tolerance, v9.7 dilation algorithm, near-exact `0.00001` setting) — MEDIUM (community-maintained library; behavior corroborated across multiple threads)
- Microsoft Learn — `dotnet/core` `release-notes/8.0/supported-os.md`: **Windows 10 1607 (E) is a supported .NET 8 OS** — HIGH
- Microsoft Learn — Native AOT deployment overview (self-contained native exe; build prereq = VS2022 + Desktop C++; .NET 8 Win x64/Arm64, .NET 9+ adds x86; limitations: no dynamic load/Reflection.Emit/built-in COM) — HIGH
- go.dev — Minimum Requirements wiki (**Go 1.21+ min = Windows 10 / Server 2016**) and release page (**Go 1.26.0, 2026-02-10; 1.26.3, 2026-05-07**) — HIGH
- pkg.go.dev / GitHub — Go tray libraries CGO status: `getlantern/systray`, `fyne.io/systray`, `energye/systray` **require CGO**; pure-Go zero-CGO Windows tray options exist — HIGH (CGO requirement stated in each library's own docs)
- GitHub — `vova616/screenshot` (pure-Go cross-platform capture), `kbinani/screenshot` (pure-Go desktop capture) for the Go alt-path image pipeline — MEDIUM
- Win32 API guidance (RegisterHotKey vs WH_KEYBOARD_LL, SendInput, numpad/NumLock name families) — corroborated via Microsoft Learn Hooks Overview + AutoHotkey docs/community — MEDIUM-HIGH

---
*Stack research for: portable Win10-LTSB standard-user background hotkey/input-automation tool (single self-contained exe)*
*Researched: 2026-05-18*
