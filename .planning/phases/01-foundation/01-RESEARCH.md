# Phase 1: Foundation - Research

**Researched:** 2026-05-19
**Domain:** AutoHotkey v2 portable-build pipeline, compiled-exe path resolution, atomic file persistence, JSON sidecar (cJson.ahk v2), Linux static-gate substitution
**Confidence:** HIGH (compiled-path semantics, FileMove non-atomicity, Ahk2Exe directives, cJson v2 API — all verified against official docs / canonical source); MEDIUM (cJson `pretty` indent character — inferred from source structure, exact whitespace emitted by the embedded C is not documented and must be operator-confirmed)

<user_constraints>
## User Constraints (from CONTEXT.md)

### Locked Decisions

**Config Store Schema & Persistence**
- Top-level config is a **versioned envelope**: `{ "version": 1, "bindings": [] }` so later schema changes are non-breaking (a future loader migrates on `version`). The `bindings` array is empty/opaque in this phase.
- JSON parser: vendor **`cJson.ahk`** (G33kDude, AHK v2 branch) as a single `#Include`d file — CLAUDE.md primary "Always" choice; degrades to pure AHK, no DLL.
- On-disk format is **pretty-printed (2-space indent)** — config is hand-editable by QA engineers.
- **Lazy write:** start with in-memory empty defaults; do **not** create the config file just by launching. File is written only on the first save.
- Config path resolves from the **executable's own directory**, never the current working directory. Filename: `winmouse.config.json`.
- Writes are **atomic**: write to a temp file in the same directory, then rename over the target.

**Failure Handling & Error Surfacing (pre-UI)**
- No tray/UI until Phase 6 — startup error surfaced via a **modal `MsgBox` at startup**. Tray balloon deferred to Phase 6.
- **Corrupt config preservation:** on parse/read failure, rename the bad file to `winmouse.config.corrupt-<UTC-timestamp>.json` beside it, surface via startup MsgBox, then start with empty in-memory defaults. Original user data never destroyed/overwritten.
- After corrupt-rename + empty start, the **next save is allowed** to write a fresh good config atomically.
- **Read-only / unwritable config location:** the tool still launches and runs. Any *save* attempt fails **loudly** with a clear `MsgBox` naming the path and reason — bindings never silently lost. The tool does not refuse to launch.

**Portable Build Pipeline & Layout**
- **Evolve the existing single `build.bat`** (Phase 0) to emit the real `WinMouse.exe` — one reproducible command. No separate release script. Keep Phase 0 conventions: AHK install path from env var with documented default, pinned `AutoHotkey64.exe` base, version-metadata directives.
- Vendored single-file libraries live in **`lib/`** at repo root, `#Include`d from the main script. `FindText.ahk` is *not* vendored yet (Phase 5).
- Main source file: **`src/WinMouse.ahk`** — parallels `src/spike/feasibility.ahk`; `build.bat` compiles it to `WinMouse.exe`.
- **DPI awareness:** lift the proven Phase 0 `ApplyBestDpiAwareness()` probe-and-fallback (`SetProcessDpiAwarenessContext` → `SetProcessDpiAwareness` → `SetProcessDPIAware`) into Foundation startup as the **first executable lines**, before any window/coordinate API. Runtime `DllCall`, never a static Ahk2Exe manifest directive.

### Claude's Discretion
- Internal module/function decomposition, the exact atomic-write helper, temp filename scheme, MsgBox wording/formatting, config-path resolution helper (`A_ScriptDir` vs `GetModuleFileName`-based — pick the one correct for a compiled Ahk2Exe binary), and how the empty in-memory model is represented — all at Claude's discretion within the decisions above.

### Deferred Ideas (OUT OF SCOPE)
- Binding/step element schema inside `bindings[]` — later phases.
- Tray balloon / non-modal error surfacing — Phase 6.
- Vendoring `FindText.ahk` — Phase 5.
- Config schema migration logic for `version > 1` — only when a v2 schema exists.
- On-target verification of the portable build — inherits the Phase 0 operator-run dependency (DPI-path / AV-acceptability resolved by the Phase 0 operator run, not this phase).
</user_constraints>

<phase_requirements>
## Phase Requirements

| ID | Description | Research Support |
|----|-------------|------------------|
| PKG-02 | Tool stores bindings in a sidecar config file beside the `.exe` and reloads them on startup | §"Compiled-Exe Directory Resolution" (use `A_ScriptDir` — verified to point at the .exe's folder in a compiled binary, independent of working directory); §"cJson.ahk v2 API" (load on startup, dump on save); §"Atomic Write on Windows" (persist beside exe) |
| PKG-03 | Tool handles a missing or corrupt config file gracefully (starts cleanly instead of crashing) | §"Corrupt vs Missing Detection" (FileExist gate + cJson `try/catch` on the throwing `JSON.Load`); §"UTC Timestamp for Corrupt-Backup Filename" (`A_NowUTC`); §"Common Pitfalls" P2/P3 (lazy-write + read-only loud-fail) |
</phase_requirements>

## Summary

This phase is almost entirely a *correctness-of-substrate* problem in AutoHotkey v2, not an exploratory one — every WHAT is locked by CONTEXT.md/CLAUDE.md, so the research resolves the HOWs and surfaces three reliability conflicts the planner/user must rule on before locking the plan.

The four load-bearing technical facts, all verified against official AHK v2 docs / canonical source:

1. **Compiled-exe directory: use `A_ScriptDir`.** In an Ahk2Exe-compiled v2 binary, `A_ScriptDir`/`A_ScriptFullPath`/`A_ScriptName` *reference the executable file, not the source `.ahk`*, and are derived from the module path — **not** the (launcher-controlled) working directory. `A_ScriptDir . "\winmouse.config.json"` is the correct, documented expression. No `GetModuleFileNameW` DllCall is needed; it is the equivalent fallback only.
2. **AHK's built-in `FileMove` is NOT atomic when overwriting.** With `Overwrite:=1` it *deletes the destination first, then moves* — leaving a window where `winmouse.config.json` does not exist (a crash there loses the config). The locked decision says "atomic". The correct atomic same-volume replace is a direct `DllCall("MoveFileExW", ..., "UInt", 0x1)` (`MOVEFILE_REPLACE_EXISTING`) — a single OS-level rename that atomically swaps the temp file over the live config. **Use MoveFileExW, not FileMove, for the commit step.**
3. **cJson.ahk v2's `pretty` is a boolean, not a width.** `JSON.Dump(obj, pretty := 0)` — `!!pretty` is passed to embedded C; there is no 2-space-indent parameter. The library's published roadmap explicitly lists configurable indent as *not yet implemented*. This conflicts with the locked "pretty-printed (2-space indent)" decision (RESEARCH NOTE 1).
4. The Linux static gate can assert the Foundation source contract by anchoring grep to *executable* AHK lines (the Phase 0 `check-spike.sh` pattern), but cannot prove atomicity/round-trip — that remains operator-verified, exactly like Phase 0.

**Primary recommendation:** Build `src/WinMouse.ahk` as: (1) the verbatim Phase 0 DPI block first; (2) `CfgPath := A_ScriptDir "\winmouse.config.json"`; (3) load via `try { data := JSON.Load(FileRead(CfgPath, "UTF-8")) }` gated by `FileExist`, corrupt → `MoveFileExW`-rename to `winmouse.config.corrupt-<A_NowUTC>.json` + MsgBox + empty defaults; (4) save via temp-file-in-same-dir + `MoveFileExW(..., 0x1)` atomic replace, with a writability pre-check that fails loudly. Vendor the **`Dist/JSON.ahk` single-file release asset (cJson 2.1.0)** to `lib/cJson.ahk`. Surface the three RESEARCH NOTES below to the planner/user before the plan is locked.

---

## RESEARCH NOTES — locked decisions vs. known AHK pitfalls (DO NOT silently override)

These are places where a locked CONTEXT.md decision meets an AHK reliability fact. Per the researcher contract, they are surfaced, not overridden. The planner/discuss-phase must resolve them before execution.

### RESEARCH NOTE 1 — "2-space indent" is not achievable with cJson.ahk v2 as a library parameter `[VERIFIED: github.com/G33kDude/cJson.ahk/blob/v2/Dist/JSON.ahk]`

CONTEXT.md locks: *"On-disk format is pretty-printed (2-space indent)"* AND *"JSON parser: vendor cJson.ahk (G33kDude, AHK v2 branch)"*.

cJson v2's serializer is `static Dump(obj, pretty := 0)`. The value is collapsed to a boolean (`!!pretty`) and handed to embedded compiled C (`dumps`); **there is no indent-width parameter**. The library README's roadmap explicitly lists *"Allow changing the indent style for pretty print mode"* as a **planned, not-yet-implemented** feature (confirmed in both the `v2` source and the README). The exact whitespace the embedded C emits when `pretty=1` (tab vs N spaces) is **not documented anywhere** and cannot be determined from the AHK source (it lives in the precompiled `dumps.c` MCode blob).

**Implication:** "cJson.ahk v2 + literal 2-space indent" cannot both be satisfied as written. Options for the planner/user to choose from:
- **(A) Accept cJson's native pretty output** as the on-disk format (whatever indent it emits — likely tab; operator must confirm by inspecting a real round-trip file). Relax the "2-space" specific.
- **(B) Post-process** `JSON.Dump(obj, true)` output in AHK to re-indent to 2 spaces before write (extra code; brittle if the parser is whitespace-sensitive — it is not, JSON is whitespace-insensitive on read, so this is safe but is hand-rolled formatting).
- **(C) Substitute the parser** with `thqby/JSON.ahk` (CLAUDE.md names it as the explicit acceptable substitute: *"a small pure-AHK JSON lib (e.g. JSON.ahk by thqby) is an acceptable substitute"*) **if** it exposes a configurable indent. *This is a parser swap — it touches the locked "cJson.ahk" decision and must be a user decision, not Claude's.*

This note exists because choosing silently would either violate "2-space" or violate "use cJson.ahk". **Recommended for the discuss/plan-check: pick (A) and amend CONTEXT.md to "pretty-printed (cJson native indent)"** — least code, no hand-rolled formatter, no parser swap — but this is the user's call.

### RESEARCH NOTE 2 — "atomic write = temp file + rename" requires `MoveFileExW`, NOT AHK `FileMove` `[VERIFIED: doggy8088.github.io/AutoHotkeyDocs/docs/lib/FileMove.htm + AHK source behavior, autohotkey.com community]`

CONTEXT.md locks: *"Writes are atomic: write to a temp file in the same directory, then rename over the target"* and SC-5: *"Config writes are atomic (temp file + rename)"*.

AHK's built-in `FileMove(Src, Dest, Overwrite)` with `Overwrite:=1` is **not atomic over an existing destination**: its underlying implementation deletes the existing `Dest` *first*, then calls Win32 `MoveFile()`. Between the delete and the move there is a window where `winmouse.config.json` **does not exist**; a crash/power-loss there loses the live config entirely — the exact failure SC-5 exists to prevent.

**Resolution (this is an implementation HOW, inside Claude's discretion — "the exact atomic-write helper"):** commit the temp file with a direct DllCall:
`DllCall("MoveFileExW", "WStr", tmpPath, "WStr", cfgPath, "UInt", 0x1)` where `0x1 = MOVEFILE_REPLACE_EXISTING`. On the same NTFS volume this is a single atomic metadata rename that *replaces* the existing file with no intermediate non-existence — the genuine atomic-replace SC-5 requires. This honors the locked decision; it just selects the correct primitive. Documented here so the planner does not naively wire `FileMove` and silently fail SC-5.

### RESEARCH NOTE 3 — cJson v2 is single-file *only via the release/Dist asset*, not the `Src/` tree `[VERIFIED: api.github.com/repos/G33kDude/cJson.ahk]`

CLAUDE.md/CONTEXT.md lock: *"vendor cJson.ahk as a single #Include'd file … needs no DLL, so it does not break the single-exe constraint."*

The `Src/JSON.ahk` on the `v2` branch is **NOT** single-file: it ends with `#Include %A_LineFile%\..\Lib\MCL.ahk\MCL.ahk` and calls `MCL.FromC(...)` to compile `dumps.c`/`loads.c` **at runtime via a C toolchain helper** — that would break the constraint and the build.

The correct artifact is the **release/Dist single file**: `https://github.com/G33kDude/cJson.ahk/releases/download/2.1.0/JSON.ahk` (29,633 bytes, release tag `2.1.0`, published 2025-02-01). In that built file the MCode is **pre-baked as base64 blobs** (separate U64/U32 blobs, `RtlDecompressBuffer`-decompressed and `VirtualProtect`-marked executable at load) — `#Requires AutoHotkey v2.0`, **no `#Include`, no `.dll`, no C compiler**. It is fully self-contained and Ahk2Exe-safe (the MCode is data inside the script, embedded into the PE like any other source). **Vendor this exact release asset to `lib/cJson.ahk`** — not the `Src/` file. The constraint holds *only* for the Dist build; this distinction is invisible from the repo's default file view and would be an easy, fatal mis-vendor.

---

## Standard Stack

This phase adds **one** vendored dependency to the Phase 0 stack. Everything else is AHK v2 built-ins.

### Core
| Component | Version | Purpose | Why Standard |
|-----------|---------|---------|--------------|
| AutoHotkey v2 (Ahk2Exe + AutoHotkey64 base) | 2.0.x (build box: 2.0.26-class, released 2026-05-04) | Language/runtime + compiler; established in Phase 0 | CLAUDE.md locked stack; `build.bat`/`feasibility.ahk` already use it `[CITED: CLAUDE.md]` |
| `cJson.ahk` (G33kDude) — **Dist/release single-file build** | **2.1.0** (release `2.1.0`, published 2025-02-01) | JSON parse/serialize for the sidecar config | CLAUDE.md primary "Always" choice; release build is a single self-contained `.ahk` (MCode baked as base64, no DLL, no C compiler, Ahk2Exe-safe) `[VERIFIED: github.com release asset 2.1.0/JSON.ahk]` |

### Supporting (AHK v2 built-ins — no vendor)
| Built-in | Purpose | Notes |
|----------|---------|-------|
| `A_ScriptDir` | Resolve config dir = the `.exe`'s own directory | In compiled mode references the exe, not the source; not the working dir `[VERIFIED: AHK v2 Variables docs]` |
| `FileExist(path)` | Distinguish "config absent" from "present" | Returns "" (falsey) when absent; gate the load on this `[CITED: AHK v2 docs]` |
| `FileRead(path, "UTF-8")` | Read config bytes for parsing | Use explicit `"UTF-8"` encoding option `[CITED: AHK v2 docs]` |
| `FileOpen(path, "w", "UTF-8")` | Write the temp file | Throws `OSError` if location unwritable — the read-only loud-fail signal `[VERIFIED: AHK v2 FileOpen docs]` |
| `DllCall("MoveFileExW", …, 0x1)` | Atomic same-volume replace (temp → live) | The genuine atomic primitive; **not** `FileMove` (RESEARCH NOTE 2) `[VERIFIED]` |
| `FileGetAttrib` / `DirExist` | Optional pre-flight read-only detection | Detect `R` attribute / missing dir before attempting save |
| `A_NowUTC` | UTC timestamp for corrupt-backup filename | `YYYYMMDDHH24MISS` format, UTC `[VERIFIED: AHK v2 Variables docs]` |
| `MsgBox` | Modal startup error surface (no UI until Phase 6) | CONTEXT.md-locked surface `[CITED: CONTEXT.md]` |
| Ahk2Exe `;@Ahk2Exe-Set*` directives | Embed exe version metadata (SmartScreen/AV friction) | Already used in `feasibility.ahk`; extend `[VERIFIED: Ahk2Exe/Directives.ahk]` |

### Alternatives Considered
| Instead of | Could Use | Tradeoff |
|------------|-----------|----------|
| cJson.ahk (Dist) | `thqby/JSON.ahk` (pure AHK) | CLAUDE.md names it the *explicit acceptable substitute*; relevant **only** if RESEARCH NOTE 1 is resolved by swapping the parser for configurable indent — a user decision (touches the locked parser choice) |
| `MoveFileExW` DllCall | AHK `FileMove(…, 1)` | `FileMove` is non-atomic on overwrite (delete-then-move) → fails SC-5; rejected (RESEARCH NOTE 2) |
| `A_ScriptDir` | `GetModuleFileNameW` DllCall + dir-split | Functionally equivalent in a compiled exe (`A_ScriptFullPath`/`A_AhkPath` are *derived from* the module path); `A_ScriptDir` is the documented, simpler path. DllCall is a redundant fallback only |

**Installation (dev/build box only — target needs none of this):**
```bash
# 1. AHK v2 already required by Phase 0 (build box only).
# 2. Vendor the cJson v2 *release* single file (NOT Src/JSON.ahk — RESEARCH NOTE 3):
#    download https://github.com/G33kDude/cJson.ahk/releases/download/2.1.0/JSON.ahk
#    -> commit as ./lib/cJson.ahk   (single file, no submodule, no .dll)
# 3. #Include it from src/WinMouse.ahk:  #Include %A_ScriptDir%\..\lib\cJson.ahk
#    (compile-time include path; resolves relative to the source at BUILD time)
```

**Version verification (run on build box before locking):**
- AHK: `AutoHotkey64.exe` is pinned in `build.bat` via `AHK_HOME` — confirm it is a **v2** base (Phase 0 already enforces this; the existing `build.bat` `if not exist` guard catches a v1 layout).
- cJson: release tag `2.1.0`, asset `JSON.ahk`, 29,633 bytes, `static version := "2.1.0-git-built"`, `#Requires AutoHotkey v2.0` `[VERIFIED: GitHub API + asset bytes]`. Pin the release tag in a vendoring note/comment so a future bump is deliberate.

## Architecture Patterns

### Recommended Source Structure
```
src/
  WinMouse.ahk        # main module; later phases extend it. Build target.
  spike/
    feasibility.ahk   # Phase 0, unchanged (still gated by check-spike.sh)
lib/
  cJson.ahk           # vendored cJson v2 Dist/release single file (RESEARCH NOTE 3)
scripts/
  check-spike.sh      # Phase 0 gate (unchanged)
  check-foundation.sh # NEW — Foundation static contract gate (same pattern)
build.bat             # EVOLVED to also/instead emit WinMouse.exe
docs/                 # Phase 0 protocol/findings (unchanged)
```

### `src/WinMouse.ahk` startup order (the load-bearing contract)
```text
1. #Requires AutoHotkey v2.0
2. #SingleInstance Force
3. ;@Ahk2Exe-Set* version-metadata directives  (NO dpiAware directive)
4. ApplyBestDpiAwareness()  <-- FIRST EXECUTABLE LINES (verbatim Phase 0 block)
5. #Include the vendored lib\cJson.ahk
6. CfgPath := A_ScriptDir "\winmouse.config.json"
7. LoadConfig(CfgPath)  -> in-memory model (lazy: no write here)
8. (later phases hook in below this line)
```
**Rule:** the DPI block must be the first *executable* code (matching the Phase 0 invariant the static gate anchors to). `#Include` and directives are not executable and may sit above it; the **first runtime statement** must be the DPI probe before any window/coordinate/`A_Screen*` access.

### Pattern 1: Compiled-safe config path
**What:** Resolve the sidecar from the exe's own directory, never the working directory.
**When:** Always — every config read/write in this and every later phase.
```autohotkey
; Source: AHK v2 Variables docs — A_ScriptDir references the .exe in compiled mode,
; derived from the module path, independent of the launcher's working directory.
CfgPath := A_ScriptDir "\winmouse.config.json"
```
`A_ScriptDir` is correct for: USB launch, a shortcut with a different "Start in", the Run dialog, launch-from-another-tool. (`A_WorkingDir`/`A_InitialWorkingDir`/relative paths are the bug — they follow the launcher.)

### Pattern 2: Load — distinguish absent vs corrupt
```autohotkey
; Source: AHK v2 FileExist + cJson.ahk v2 Load (throws Error on parse failure).
LoadConfig(path) {
    global Cfg := { version: 1, bindings: [] }      ; empty in-memory defaults
    if !FileExist(path)
        return                                      ; ABSENT -> clean empty start (lazy: no write)
    try {
        raw  := FileRead(path, "UTF-8")
        data := JSON.Load(raw)                       ; throws Error on bad JSON
    } catch as e {
        BackupCorrupt(path, e)                        ; rename + MsgBox, then empty defaults
        return
    }
    ; minimal envelope validation (opaque bindings this phase)
    if !(IsObject(data) && data.Has("version"))
        return BackupCorrupt(path, Error("Config missing 'version' envelope"))
    Cfg := data
}
```
`JSON.Load` **throws** `Error("Failed to parse JSON (...)")` on malformed input (verified in cJson v2 source) — a `try/catch` is the robust corrupt-detector. Treat *unreadable* (FileRead OSError, e.g. a locked file) the same as corrupt-preserve-and-warn, since the user data is intact on disk and must not be destroyed.

### Pattern 3: Corrupt-backup with UTC timestamp
```autohotkey
; Source: AHK v2 A_NowUTC (YYYYMMDDHH24MISS, UTC) + MoveFileExW.
BackupCorrupt(path, err) {
    bak := A_ScriptDir "\winmouse.config.corrupt-" A_NowUTC ".json"
    ; Preserve original: move (not copy/delete). No REPLACE flag — bak must be new.
    if !DllCall("MoveFileExW", "WStr", path, "WStr", bak, "UInt", 0)
        bak := "(could not move corrupt file: " OsError().Message ")"
    MsgBox("WinMouse: the config file could not be read and was preserved as:`n"
         . bak "`n`nReason: " err.Message "`n`nStarting with empty settings.",
           "WinMouse — config error", 0x10)
}
```
Use `A_NowUTC` (not `A_Now`) so backup filenames are unambiguous across machines/timezones. `MoveFileExW` with flags `0` (no `REPLACE`) for the backup move — a collision would be an unexpected pre-existing backup and should fail rather than clobber.

### Pattern 4: Atomic save (temp in same dir + MoveFileExW replace) + loud read-only fail
```autohotkey
; Source: RESEARCH NOTE 2 — MoveFileExW(MOVEFILE_REPLACE_EXISTING) is the
; genuine atomic same-volume replace; AHK FileMove(,1) is delete-then-move.
SaveConfig(path) {
    global Cfg
    dir := A_ScriptDir
    tmp := dir "\winmouse.config." A_NowUTC "." DllCall("GetCurrentProcessId","UInt") ".tmp"
    try {
        f := FileOpen(tmp, "w", "UTF-8")             ; OSError here = read-only/denied
        f.Write(JSON.Dump(Cfg, true))                ; pretty=true (see RESEARCH NOTE 1)
        f.Close()
    } catch as e {
        MsgBox("WinMouse: could not save settings.`n`nLocation:`n" path
             . "`n`nReason: " e.Message
             . "`n`nThe folder may be read-only (USB write-protect / locked path)."
             . " Your bindings were NOT saved.",
               "WinMouse — save failed", 0x10)
        try FileDelete(tmp)                           ; best-effort temp cleanup
        return false
    }
    if !DllCall("MoveFileExW", "WStr", tmp, "WStr", path, "UInt", 0x1) {  ; REPLACE_EXISTING
        err := OsError()
        try FileDelete(tmp)
        MsgBox("WinMouse: could not finalize the settings file (atomic replace failed).`n`n"
             . path "`n`nReason: " err.Message, "WinMouse — save failed", 0x10)
        return false
    }
    return true
}
```
**Why temp in the *same* directory:** `MoveFileExW` is only an atomic rename when source and destination are on the **same volume**; a temp in `%TEMP%` could be a different volume → silent copy+delete (non-atomic). The temp **must** sit beside the target. The filename uses `A_NowUTC` + PID to avoid collisions and to be obviously a stray temp if a crash leaves one.
**Loud read-only fail (SC-5):** opening the temp for write on a read-only location throws `OSError` *before any destructive step* — caught and surfaced via MsgBox naming the path and reason; the live config is untouched. The tool keeps running (CONTEXT.md: "does not refuse to launch").

### Anti-Patterns to Avoid
- **`FileMove(tmp, cfg, 1)` for the commit** — non-atomic (delete-then-move); fails SC-5 (RESEARCH NOTE 2). Use `MoveFileExW(...,0x1)`.
- **Temp file in `%TEMP%`/`A_Temp`** — cross-volume → `MoveFileExW` degrades to non-atomic copy+delete. Temp must be in `A_ScriptDir`.
- **Relative path / `A_WorkingDir` / `A_InitialWorkingDir` for the config** — follows the launcher, not the exe; the exact portable-launch bug PITFALLS.md P11 describes. Use `A_ScriptDir`.
- **Vendoring `Src/JSON.ahk` from the v2 branch** — pulls the `MCL.ahk` submodule + C compile; breaks single-file/Ahk2Exe (RESEARCH NOTE 3). Vendor the release/Dist asset.
- **Static `;@Ahk2Exe-…dpiAware`/manifest DPI directive** — sets awareness before the script runs and defeats the runtime probe (Phase 0 decision; `check-spike.sh` check #5 already forbids this; the Foundation gate must keep the same check).
- **Creating `winmouse.config.json` on launch** — violates lazy-write + breaks read-only-media launch. Write only on first explicit save.
- **Treating `JSON.Load`'s throw as fatal** — a corrupt file must *preserve + warn + empty-start*, never crash or overwrite.
- **`A_Now` (local time) in the backup filename** — ambiguous across DST/timezones; use `A_NowUTC`.

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---------|-------------|-------------|-----|
| JSON parse/serialize | A hand-written AHK JSON tokenizer | vendored `cJson.ahk` (Dist) | CLAUDE.md-locked; correct escaping/Unicode/edge cases; throws on malformed input (free corrupt-detector) |
| Atomic file replace | delete-then-rename / copy-over | `DllCall("MoveFileExW",…,0x1)` | OS-level atomic same-volume swap; hand-rolled delete-then-move has the exact crash window SC-5 forbids |
| Exe directory resolution | parse `A_AhkPath`/cmdline / DllCall plumbing | `A_ScriptDir` | Documented to point at the exe in compiled mode; DllCall is redundant |
| UTC timestamp | manual `FormatTime` arithmetic / TZ math | `A_NowUTC` | Built-in, already UTC, `YYYYMMDDHH24MISS` |
| Read-only detection | poll attributes then write (TOCTOU race) | `FileOpen(tmp,"w")` `try/catch OSError` | The write attempt *is* the authoritative check; no race; `FileGetAttrib` is an optional friendly pre-flight only |
| Version metadata in exe | external resource editor / post-build patch | `;@Ahk2Exe-Set*` directives in-script | Single reproducible `build.bat`; self-describing artifact (Phase 0 pattern) |

**Key insight:** Every "deceptively simple" piece here (atomic replace, exe-dir, JSON, UTC) has a correct AHK/Win32 primitive whose *naive substitute introduces exactly the silent failure this phase exists to prevent*. The phase's whole value is choosing the right primitive, not writing more code.

## Common Pitfalls

### Pitfall 1: Config path resolves to the working directory (PITFALLS.md P11)
**What goes wrong:** Bindings save/load in dev but vanish or fail to persist when launched from USB, a shortcut with a different "Start in", or the Run dialog.
**Why:** Using a relative path / `A_WorkingDir` / `A_InitialWorkingDir` — these follow the *launcher*, not the exe.
**How to avoid:** `CfgPath := A_ScriptDir "\winmouse.config.json"`. In a compiled exe `A_ScriptDir` is derived from the module path, not the working dir `[VERIFIED]`.
**Warning signs:** any relative path for config; config "resets" when launched a different way; only ever launched by double-click from the build folder.

### Pitfall 2: Non-atomic "atomic" write loses the config on a crash (RESEARCH NOTE 2)
**What goes wrong:** A crash/power-loss during save leaves `winmouse.config.json` deleted or truncated — all bindings gone, the exact data-loss SC-5 forbids.
**Why:** `FileMove(tmp,cfg,1)` deletes the destination then moves (non-atomic); or writing in-place truncates then writes.
**How to avoid:** Always write a *new temp in the same directory*, then `MoveFileExW(tmp, cfg, 0x1)` for a single atomic same-volume replace. Never write in place; never delete the live file first.
**Warning signs:** `FileMove`/`FileDelete` on the live config in the save path; temp in `%TEMP%`; in-place `FileOpen(cfg,"w")`.

### Pitfall 3: Lazy-write violated — file created just by launching
**What goes wrong:** Launching from read-only/USB media throws on startup (can't create the file), or a fresh launch silently writes an empty config over nothing useful but breaks the read-only-launch promise.
**Why:** Eagerly persisting defaults at startup instead of keeping them in memory.
**How to avoid:** `LoadConfig` only *reads*; absent file → in-memory defaults, **no write**. The first disk write is the first explicit `SaveConfig` (a later-phase action). SC-4 ("missing config starts cleanly with empty defaults") is satisfied purely in memory.
**Warning signs:** any write/`FileOpen("w")`/`SaveConfig` call reachable from startup before a user save action.

### Pitfall 4: Corrupt config destroyed instead of preserved
**What goes wrong:** A bad/hand-edited config is overwritten with empty defaults; the user's data (recoverable by fixing a typo) is gone forever.
**Why:** Catching the parse error and immediately saving fresh defaults to the same path.
**How to avoid:** On parse/read failure, **move** the bad file to `winmouse.config.corrupt-<A_NowUTC>.json` (preserve, don't copy-then-delete, don't overwrite), MsgBox the path+reason, then run on empty in-memory defaults. The *next* explicit save may then write a fresh good file (allowed by CONTEXT.md).
**Warning signs:** `SaveConfig`/`FileDelete` on the original path inside the corrupt branch; no timestamped backup; backup uses local time (`A_Now`).

### Pitfall 5: Static gate gives false confidence (Phase 0 lesson, reinforced)
**What goes wrong:** Linux `check-foundation.sh` passes; team assumes the phase's behavioral criteria (atomic replace, round-trip, read-only loud-fail, exe-dir resolution) are proven.
**Why:** No AHK toolchain/Wine on the Linux box — grep/structure only, never execution.
**How to avoid:** Carry the Phase 0 banner verbatim into the Foundation gate: static green ≠ on-target proof; SC-1/SC-3/SC-4/SC-5 behavior is **operator-verified** on the real target and stays `human_needed` until the filled results template returns (inherits the Phase 0 operator-protocol pattern; build/run of the exe cannot happen on the dev box).
**Warning signs:** treating green static gate as phase completion; no operator protocol/results template for Foundation behavioral criteria.

### Pitfall 6: cJson `pretty` indent assumption (RESEARCH NOTE 1)
**What goes wrong:** Plan assumes `JSON.Dump(obj, 2)` or a 2-space param exists; produces wrong/garbage indent or a code error.
**Why:** `pretty` is `!!pretty` (boolean); indent width is fixed in precompiled C and undocumented.
**How to avoid:** `JSON.Dump(Cfg, true)` (boolean). Resolve the "2-space" specific via RESEARCH NOTE 1 options before locking the plan; do not invent an indent parameter.
**Warning signs:** any numeric/string indent argument to `JSON.Dump`; plan text asserting "2-space" without addressing NOTE 1.

## Code Examples

Verified patterns (sources inline). The four functions in *Architecture Patterns* (`LoadConfig`, `BackupCorrupt`, `SaveConfig`, plus the `CfgPath` line and the lifted `ApplyBestDpiAwareness()` block from `src/spike/feasibility.ahk` lines 53–111) are the complete config-store + bootstrap surface for this phase. The DPI block is **lifted verbatim** from Phase 0 (already HIGH-confidence-verified there) — do not re-derive it.

### Ahk2Exe directives for `WinMouse.exe` (extend Phase 0's set)
```autohotkey
; Source: AutoHotkey/Ahk2Exe Directives.ahk (master) — verified directive names.
; NO dpiAware/manifest DPI directive (Phase 0 decision; runtime probe must run).
;@Ahk2Exe-Set Description, WinMouse — QA hotkey input automation
;@Ahk2Exe-Set ProductName, WinMouse
;@Ahk2Exe-Set CompanyName, WinMouse
;@Ahk2Exe-Set Version,     0.1.0          ; SetVersion = file + product version
;@Ahk2Exe-SetCopyright    (c) 2026
;@Ahk2Exe-SetMainIcon      assets\winmouse.ico   ; OPTIONAL — only if an icon is added this phase
```
Verified available directives: `Set`, `SetDescription`, `SetProductName`, `SetCompanyName`, `SetVersion`, `SetFileVersion`, `SetProductVersion`, `SetCopyright`, `SetMainIcon`, `SetName`, `SetInternalName`, `SetOrigFilename`, `SetLegalTrademarks`, `SetLanguage`, `AddResource`, `ResourceID`, `UpdateManifest`, `PostExec`. **There is no DPI-awareness directive** in Ahk2Exe — confirming the runtime-probe approach is the only path (and that the "no static dpiAware directive" invariant cannot be accidentally violated by a metadata directive; `UpdateManifest` only controls admin/uiaccess, not DPI) `[VERIFIED: github.com/AutoHotkey/Ahk2Exe/blob/master/Directives.ahk]`.

### `build.bat` evolution (extend, don't replace — keep Phase 0 conventions)
```bat
:: Keep: AHK_HOME env var + documented default, pinned AutoHotkey64 base,
::       /compress 0, delete-prior-artifact guard, v1-layout guard.
:: Change vs Phase 0: /in src\WinMouse.ahk  /out WinMouse.exe
"%AHK2EXE%" /in "src\WinMouse.ahk" /out "WinMouse.exe" /base "%BASE%" /compress 0
```
Verified Ahk2Exe CLI flags: `/in`, `/out`, `/base`, `/icon`, `/compress {0|1|2}`, `/resourceid`, `/cp`, `/silent`, `/gui` `[VERIFIED: AutoHotkey/Ahk2Exe + AHK v2 Program docs]`. Reuse the existing `if errorlevel 1` + `if not exist "WinMouse.exe"` guards (Phase 0 pattern) so a v1 base or a silent non-emit is caught. Phase 0's `build.bat` may either be parameterized for both targets or replaced to emit `WinMouse.exe` (CONTEXT.md says "evolve … to emit the real `WinMouse.exe`"; whether `feasibility.ahk` remains buildable is a planner call — the Phase 0 spike artifact's *source* + `check-spike.sh` remain regardless).

### Static gate extension (`scripts/check-foundation.sh`, Phase 0 pattern)
Anchor every assertion to **executable AHK lines**, not prose (the Phase 0 `check-spike.sh` discipline — STATE.md decision: "anchors … to executable lines, not free prose, to avoid false-fail on correct source"). Concrete anchors:
- DPI block present **and first executable code**: the `ApplyBestDpiAwareness()` *call site* line number < the first `A_Screen`/`Gui`/`MouseMove`/`CoordMode`/config line. (Reuse the Phase 0 `HasExport(...)` ordered-probe assertions for the fallback order: `…"user32.dll", "SetProcessDpiAwarenessContext"` < `…"shcore.dll", "SetProcessDpiAwareness"` < `…"user32.dll", "SetProcessDPIAware"`.)
- Config path from exe dir: a line matching `A_ScriptDir` adjacent to `winmouse.config.json` (and **assert absence** of `A_WorkingDir`/`A_InitialWorkingDir`/relative-path forms for the config).
- Atomic-write helper: `grep -F 'MoveFileExW'` **present** AND `0x1`/`MOVEFILE_REPLACE_EXISTING` present; **assert `FileMove` is NOT used** on the config commit path.
- Corrupt-rename: `winmouse.config.corrupt-` literal AND `A_NowUTC` present (assert `A_Now` is *not* used for the backup name).
- Lazy-write: no `FileOpen(... "w"` / `SaveConfig(` reachable above the `; later phases hook in` marker (structural — assert the save function is defined but not *called* in the startup region).
- No static DPI directive: reuse `check-spike.sh` check #5 verbatim (`! grep -qiE 'Ahk2Exe-.*dpiAware'`).
- cJson vendored: `lib/cJson.ahk` exists AND contains `static version := "2.1.0` AND does **not** contain `#Include` of `MCL` (guards RESEARCH NOTE 3 mis-vendor) AND `src/WinMouse.ahk` `#Include`s it.
- Carry the verbatim "STATIC ≠ on-target proof / human_needed" banner.

## State of the Art

| Old Approach | Current Approach | When Changed | Impact |
|--------------|------------------|--------------|--------|
| AHK v1 `IfExist`/legacy commands, v1 cJson branch | AHK v2 `FileExist()`/expression syntax, **cJson v2 branch** | AHK v2.0 GA (2022) | Use the v2 cJson release asset; v1 syntax/branch is incompatible |
| cJson v2 `Src/` = pure-AHK single file (assumption) | cJson v2 `Src/` = AHK + `MCL.ahk` submodule + runtime C compile; **only the release/Dist `JSON.ahk` is the self-contained single file** (MCode pre-baked base64) | cJson 2.x MCode rework | Must vendor the *release asset*, not `Src/` (RESEARCH NOTE 3) |
| `FileMove(src,dst,1)` "rename" | `MoveFileExW(src,dst,MOVEFILE_REPLACE_EXISTING)` for atomic replace | always (AHK behavior) | The only atomic-replace primitive; `FileMove` overwrite is delete-then-move (NOTE 2) |

**Deprecated/outdated for this phase:**
- AHK v1 anything (locked to v2).
- `Src/JSON.ahk` (v2 branch) as a vendor target — not single-file (NOTE 3).
- Static `dpiAware` Ahk2Exe directive — never existed for DPI in the first place, and is forbidden by the Phase 0 decision regardless.

## Assumptions Log

| # | Claim | Section | Risk if Wrong |
|---|-------|---------|---------------|
| A1 | When `pretty=1`, cJson v2's embedded C emits **tab** indentation (community/`dumps.c` convention), not spaces | RESEARCH NOTE 1 | If it emits spaces, NOTE-1 option (A) is even closer to "2-space"; if tab, (A) means amending the "2-space" wording. Either way the *fact that it's not configurable* is VERIFIED — only the exact whitespace char is ASSUMED. Operator inspects one real round-trip file to confirm; low risk (whitespace is read-insensitive). |
| A2 | `MoveFileExW(tmp,cfg,0x1)` is atomic on the target's NTFS volume for a same-directory rename | Pattern 4 / NOTE 2 | `MOVEFILE_REPLACE_EXISTING` atomic-replace is a documented Win32 NTFS guarantee; risk only if config dir is on FAT/exFAT (USB). Mitigation: temp is same-dir (same volume) so it degrades to copy+delete *only* off-NTFS — still no worse than `FileMove`, and SC-5 intent (no silent loss) is met by the loud-fail path. Worth an operator note for FAT USB media. |
| A3 | The build box's `AutoHotkey64.exe` base is 2.0.x-class as Phase 0 assumes | Standard Stack | Phase 0's `build.bat` v1-layout guard + `#Requires AutoHotkey v2.0` in source already catch a wrong base at build time; low risk |

## Open Questions

1. **cJson `pretty` exact whitespace + the "2-space" lock (RESEARCH NOTE 1).**
   - Known: `pretty` is boolean; indent is fixed in precompiled C; not configurable; library roadmap lists configurable indent as not-yet-done.
   - Unclear: exact char emitted (tab vs N spaces) — undocumented, in the MCode blob.
   - Recommendation: planner/discuss picks NOTE-1 option (A) (accept native, amend CONTEXT wording), (B) (post-process re-indent), or (C) (swap parser — user-only decision); operator confirms the actual on-disk indent on the first real round-trip and records it in the Foundation findings doc.

2. **Does `feasibility.ahk` stay buildable after `build.bat` evolves?**
   - Known: CONTEXT.md says evolve the single `build.bat` to emit `WinMouse.exe`; STATE.md keeps the Phase 0 *source* + `check-spike.sh` regardless.
   - Unclear: whether the operator still needs to rebuild the spike (Phase 0 verification is still `human_needed`).
   - Recommendation: planner decides — either a parameterized `build.bat` (target arg) or accept that the spike is rebuilt from git history if re-needed. Note: the spike's gate (`check-spike.sh`) is independent of build.bat shape, so source/protocol integrity is preserved either way.

3. **Envelope validation strictness this phase.**
   - Known: bindings are opaque; only `{version, bindings}` must round-trip.
   - Unclear: how strict to be (e.g., reject `version != 1`? treat unknown `version` as corrupt or migrate-later?).
   - Recommendation: minimal — require `version` present and `bindings` an array; do **not** add migration logic (CONTEXT.md defers `version > 1` handling). An unparseable or envelope-missing file → corrupt-preserve path; a parseable file with `version: 2` → out of scope this phase (treat as "unknown — start empty + warn" is the conservative default, but this is a planner call within discretion).

## Environment Availability

This phase is **source + build-script + static-gate authoring on the Linux dev box**; the exe cannot be built or run here (no AHK toolchain, no Wine — confirmed in CONTEXT.md/STATE.md). The build/run dependencies live on the operator's Windows build box and target (Phase 0 operator-protocol pattern).

| Dependency | Required By | Available on Linux dev box | Version | Fallback |
|------------|------------|----------------------------|---------|----------|
| AutoHotkey v2 + Ahk2Exe + AutoHotkey64 base | Building `WinMouse.exe` | ✗ (by design) | — | Operator builds on the Windows build box via `build.bat` (Phase 0 substitute: source + build.bat + static gate + operator protocol) |
| Wine | Running/building the exe on Linux | ✗ (by design) | — | None — explicitly out (CONTEXT.md); on-target run is human-verified |
| `bash` + coreutils (`grep`/`find`/`file`) | `scripts/check-foundation.sh` static gate | ✓ | system | — |
| `curl`/`git` | Vendoring `lib/cJson.ahk` (one-time, build/dev) | ✓ | system | Manual download of the release asset |
| cJson release asset `2.1.0/JSON.ahk` | The JSON sidecar | ✓ to vendor (network), then committed | 2.1.0 | thqby/JSON.ahk *only via RESEARCH NOTE 1 option C (user decision)* |

**Missing dependencies with no fallback:** none that block *this phase's deliverable* (source + build.bat + gate). The exe build/run is intentionally operator-deferred (same model Phase 0 established and the gate banner states).
**Missing with fallback:** AHK toolchain → operator build + protocol (the established Phase 0 substitute).

## Validation Architecture

`workflow.nyquist_validation` is `true` in `.planning/config.json` → this section applies. **There is no executable test on the Linux dev box** (no AHK runtime, no Wine). "Validation" here = the Phase 0 model: a **static contract gate** (fast, every commit) + **operator on-target verification** (the behavioral truth, `human_needed`). This is the honest framework for this environment; a unit-test framework would be theater (nothing can execute `.ahk` here).

### Test Framework
| Property | Value |
|----------|-------|
| Framework | Shell static-contract gate (`bash`), substituting for an unavailable AHK linter/runtime — Phase 0 `check-spike.sh` pattern |
| Config file | none — `scripts/check-foundation.sh` (new, Wave 0) |
| Quick run command | `bash scripts/check-foundation.sh` |
| Full suite command | `bash scripts/check-spike.sh && bash scripts/check-foundation.sh` (Phase 0 gate must stay green too) |

### Phase Requirements → Test Map
| Req ID | Behavior | Test Type | Automated Command | File Exists? |
|--------|----------|-----------|-------------------|-------------|
| PKG-02 | Config path derived from exe dir (`A_ScriptDir`, not working dir) | static (source anchor) | `bash scripts/check-foundation.sh` (asserts `A_ScriptDir`+`winmouse.config.json`; asserts NO `A_WorkingDir`/relative for config) | ❌ Wave 0 |
| PKG-02 | cJson vendored as the single-file release (not `Src/`+MCL) and `#Include`d | static | `bash scripts/check-foundation.sh` (lib/cJson.ahk has `2.1.0`, no MCL `#Include`; main `#Include`s it) | ❌ Wave 0 |
| PKG-02 | Reads config on startup; round-trips the envelope | **manual/operator** | Phase 0-style operator protocol on target (save → relaunch from USB/shortcut → bindings persist) | ❌ Wave 0 (protocol doc) |
| PKG-03 | Missing config → clean empty start, no file created (lazy) | static + operator | gate: no `SaveConfig`/`FileOpen "w"` reachable at startup; operator: launch with no config from read-only media | ❌ Wave 0 |
| PKG-03 | Corrupt config → preserved as `…corrupt-<A_NowUTC>.json` + MsgBox + empty start | static + operator | gate: `winmouse.config.corrupt-`+`A_NowUTC` present, `A_Now` absent for backup; operator: feed a bad file, verify backup + dialog + clean start |❌ Wave 0 |
| PKG-03 / SC-5 | Atomic write (`MoveFileExW` REPLACE), read-only → loud MsgBox not silent loss | static + operator | gate: `MoveFileExW`+`0x1` present, `FileMove` absent on commit; operator: save to a write-protected folder → explicit MsgBox, live config intact | ❌ Wave 0 |
| (invariant) | DPI block is the first executable code; no static DPI directive | static | `bash scripts/check-foundation.sh` (DPI call-site line < first window/coord/config line; reuse check #5) | ❌ Wave 0 |

### Sampling Rate
- **Per task commit:** `bash scripts/check-foundation.sh`
- **Per wave merge:** `bash scripts/check-spike.sh && bash scripts/check-foundation.sh` (both gates green; Phase 0 contract must not regress)
- **Phase gate:** both static gates green **and** the Foundation operator protocol results template returned (behavioral SC-1/SC-3/SC-4/SC-5 stay `human_needed` until then — Phase 0 precedent; static green is explicitly *not* the gate)

### Wave 0 Gaps
- [ ] `scripts/check-foundation.sh` — covers PKG-02, PKG-03, SC-5, DPI-first invariant (new; Phase 0 `check-spike.sh` pattern + banner)
- [ ] `lib/cJson.ahk` — vendored cJson **2.1.0 release/Dist** single file (RESEARCH NOTE 3 — exact asset)
- [ ] Foundation operator protocol + results template (e.g. `docs/PHASE1-TEST-PROTOCOL.md`) for the on-target behavioral criteria (USB/shortcut/Run-dialog launch, read-only folder, corrupt file, missing file) — same substitute model as Phase 0; behavioral truth is `human_needed`
- [ ] No AHK test framework to install — none can run `.ahk` on this box; do not add one (would be validation theater)

## Security Domain

`security_enforcement` is absent from `.planning/config.json` (absent = enabled). This phase has a narrow but real security surface (it reads/writes a file resolved from a path and surfaces errors), so the relevant controls:

### Applicable ASVS Categories
| ASVS Category | Applies | Standard Control |
|---------------|---------|-----------------|
| V2 Authentication | no | No auth surface |
| V3 Session Management | no | No sessions |
| V4 Access Control | partial | File is in the exe's own dir, standard-user perms; no privilege escalation (UIPI boundary already documented Phase 0) |
| V5 Input Validation | **yes** | Config is untrusted input (hand-editable / carried on USB between machines). Parse via cJson (`try/catch`); validate the envelope shape before use; never `eval`/execute config content; opaque `bindings` not interpreted this phase |
| V6 Cryptography | no | No secrets/crypto in scope (no signing this phase — Phase 0 escape path only) |
| V12 File/Resource | **yes** | Path is `A_ScriptDir`-anchored (not attacker-controlled cwd); atomic replace prevents truncation/partial-write corruption; corrupt file preserved not executed; temp file same-dir with non-predictable-collision name |

### Known Threat Patterns for AHK v2 portable config tool
| Pattern | STRIDE | Standard Mitigation |
|---------|--------|---------------------|
| Malformed/hostile config crashes the tool (DoS) | Denial of Service | `try/catch` cJson parse → corrupt-preserve + empty-start; never crash on bad input |
| Config carries org data between machines (PITFALLS.md security row) | Information Disclosure | Documented as a known property; do not add secret storage; opaque bindings not introspected this phase |
| Working-dir path hijack (drop a malicious `winmouse.config.json` in cwd) | Tampering | `A_ScriptDir` anchoring (not cwd) — the same fix that satisfies PKG-02 also closes this |
| Silent partial write corrupts config (data integrity) | Tampering | Atomic `MoveFileExW` replace; never in-place write/delete-then-move |
| Symlink/temp-file race on the temp name | Tampering | Temp in the exe's own (standard-user-owned) dir with `A_NowUTC`+PID name; not in world-writable `%TEMP%` |

No new attack surface beyond the file I/O is introduced this phase (no network, no hooks, no input synthesis until later phases).

## Sources

### Primary (HIGH confidence)
- AHK v2 Built-in Variables docs (via doggy8088 AutoHotkeyDocs mirror) — `A_ScriptDir`/`A_ScriptFullPath`/`A_ScriptName` reference the exe in compiled mode; `A_WorkingDir`/`A_InitialWorkingDir` are launcher-determined; `A_NowUTC` = UTC `YYYYMMDDHH24MISS`: https://doggy8088.github.io/AutoHotkeyDocs/docs/Variables.htm
- AHK v2 `FileMove` docs (same mirror) — `Overwrite` 0/1, throws `Error` on failure, same-volume = fast rename: https://doggy8088.github.io/AutoHotkeyDocs/docs/lib/FileMove.htm
- AHK v2 `FileOpen` docs (same mirror) — `"w"` overwrites; **`OSError` thrown if the file cannot be opened** (the read-only/denied signal): https://doggy8088.github.io/AutoHotkeyDocs/docs/lib/FileOpen.htm
- cJson.ahk canonical source `v2` branch `Src/JSON.ahk` — `Dump(obj, pretty:=0)` (`!!pretty`, no indent param), `Load` **throws** `Error("Failed to parse JSON …")`, `#Include …MCL.ahk` (Src not single-file): https://github.com/G33kDude/cJson.ahk/blob/v2/Src/JSON.ahk
- cJson.ahk **release 2.1.0** asset `JSON.ahk` — single self-contained file, MCode pre-baked base64 (U64/U32), `#Requires AutoHotkey v2.0`, `static version := "2.1.0-git-built"`, no `#Include`/no DLL, 29,633 bytes: https://github.com/G33kDude/cJson.ahk/releases/download/2.1.0/JSON.ahk (GitHub releases API verified tag/asset/date)
- AutoHotkey/Ahk2Exe `Directives.ahk` (master) — verified directive set; **no DPI directive** exists; `UpdateManifest` = admin/uiaccess only: https://github.com/AutoHotkey/Ahk2Exe/blob/master/Directives.ahk
- Phase 0 in-repo artifacts (HIGH — proven last phase): `src/spike/feasibility.ahk` (`ApplyBestDpiAwareness()` lines 53–111 — verbatim lift), `build.bat`, `scripts/check-spike.sh` (gate pattern + banner)
- Project docs: `CLAUDE.md`, `.planning/phases/01-foundation/01-CONTEXT.md`, `.planning/REQUIREMENTS.md`, `.planning/STATE.md`, `.planning/research/PITFALLS.md` (P11 config-path-portable, security/UX rows)

### Secondary (MEDIUM confidence)
- AHK community + docs cross-references confirming `FileMove` overwrite = delete-then-`MoveFile()` (non-atomic) and the `MoveFileEx`+`MOVEFILE_REPLACE_EXISTING` DllCall pattern as the atomic substitute: autohotkey.com community threads on `FileMove`/rename, cross-checked with the AHK v2 `FileMove` doc text
- WebSearch corroboration that in a compiled exe `A_AhkPath` == `A_ScriptFullPath` == the exe path (autohotkey.com board) — reinforces the `A_ScriptDir` recommendation

### Tertiary (LOW confidence — flagged)
- Exact whitespace cJson emits when `pretty=1` (tab vs spaces): **not found in any source** — lives in the precompiled `dumps.c` MCode. ASSUMED tab (A1); operator-confirm on first real round-trip.

## Metadata

**Confidence breakdown:**
- Compiled-exe path resolution (`A_ScriptDir`): HIGH — official AHK v2 docs + corroborating community source; unambiguous
- Atomic write (`MoveFileExW` vs `FileMove`): HIGH — AHK v2 `FileMove` doc + consistent community confirmation of delete-then-move; `MOVEFILE_REPLACE_EXISTING` is a documented Win32 NTFS atomic guarantee
- cJson v2 API (signatures, throw-on-parse, single-file *release* artifact): HIGH — read from canonical source + release asset bytes + GitHub API
- cJson `pretty` exact indent character: LOW — undocumented MCode; surfaced as RESEARCH NOTE 1 + Assumption A1 (decision deferred to discuss/plan-check, not silently made)
- Ahk2Exe directives / no DPI directive: HIGH — read from the official compiler source
- Static-gate approach: HIGH — directly extends the proven, in-repo Phase 0 pattern
- Behavioral correctness on the real target: NOT verifiable here by design — operator-deferred (`human_needed`), exactly as Phase 0

**Research date:** 2026-05-19
**Valid until:** ~2026-06-18 (stable: AHK v2.0.x and cJson 2.1.0 are mature/slow-moving; re-verify only on an AHK base bump or a cJson release past 2.1.0)
