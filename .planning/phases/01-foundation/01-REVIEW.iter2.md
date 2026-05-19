---
phase: 01-foundation
reviewed: 2026-05-19T00:00:00Z
depth: standard
files_reviewed: 6
files_reviewed_list:
  - src/WinMouse.ahk
  - build.bat
  - scripts/check-foundation.sh
  - scripts/check-spike.sh
  - docs/PHASE1-TEST-PROTOCOL.md
  - lib/cJson.ahk
findings:
  critical: 0
  warning: 3
  info: 5
  total: 8
status: issues_found
---

# Phase 1: Code Review Report

**Reviewed:** 2026-05-19T00:00:00Z
**Depth:** standard
**Files Reviewed:** 6
**Status:** issues_found

## Summary

Phase 1 (Foundation) was reviewed against the locked correctness contracts in
`01-CONTEXT.md` / `01-RESEARCH.md` and the QA-reliability bar in `CLAUDE.md`
("a wrong click is worse than no click"; corrupting user config = top severity).

The core contracts are met and correctly implemented:

- The DPI probe-and-fallback block is the **first executable code**, lifted
  verbatim from the Phase 0 spike (byte-for-byte match confirmed against
  `src/spike/feasibility.ahk` lines 53–111), runtime `DllCall` only, with **no**
  static Ahk2Exe `dpiAware`/manifest directive.
- Config path is anchored to `A_ScriptDir` (the exe's own directory); no
  `A_WorkingDir` / `A_InitialWorkingDir` / relative form appears.
- The corrupt path **preserves** user data via `MoveFileExW(..., 0)` (no
  `MOVEFILE_REPLACE_EXISTING`, so a pre-existing backup is not clobbered),
  uses `A_NowUTC` (not `A_Now`), surfaces a modal `MsgBox`, and starts on
  empty in-memory defaults — never overwriting the original.
- The save commit is a genuine atomic same-volume replace via
  `DllCall("MoveFileExW", ..., "UInt", 0x1)`; AHK `FileMove` does **not** appear
  anywhere. The temp file is created in `A_ScriptDir` (same volume), never
  `%TEMP%`/`A_Temp`.
- Lazy-write holds: `SaveConfig` is defined but **not called** in the startup
  path; nothing is written merely by launching.
- `lib/cJson.ahk` is the correct **Dist/release single-file** asset (no `#Include`
  of MCL, `static version := "2.1.0-git-built"`), and its prepended provenance
  comment correctly pins tag `2.1.0`, names the source URL, and warns
  Dist-not-Src.
- `build.bat` keeps the Phase 0 conventions and guards (`if errorlevel 1`,
  `if not exist`, delete-prior-artifact) and correctly emits `WinMouse.exe`.
- The static gates anchor to executable lines; the gate regexes were re-run
  against the actual source and do **not** false-pass or false-fail on the
  current (correct) source.

No Critical defects were found: there is no path that silently destroys the
user's on-disk config. The findings below are one genuine data-integrity gap on
the save path (a short write is not detected before the atomic swap), one
untrusted-input validation gap at the config envelope boundary, and quality /
robustness items.

## Warnings

### WR-01: Short / partial `f.Write` is not detected before the atomic replace overwrites the good config

**File:** `src/WinMouse.ahk:243-245` (`SaveConfig`)
**Issue:** The save path writes the serialized config to the temp file with
`f.Write(JSON.Dump(Cfg, true))`, then `f.Close()`, then atomically replaces the
live config with that temp via `MoveFileExW(..., 0x1)`. The return value of
`f.Write()` (the byte/char count actually written) is never compared to the
length of the serialized payload, and `f.Close()` is not checked either. If the
volume fills (write-protected USB with a tiny quota, near-full disk, quota
limit) **mid-write**, AHK's `File.Write` can write fewer characters *without
throwing* — `f.Close()` then succeeds and the atomic `MoveFileExW` happily
replaces a known-good config with a **silently truncated / invalid-JSON** file.
That is precisely the QA-reliability failure this phase exists to prevent ("a
wrong click is worse than no click" → a silently corrupt config is worse than a
loud save failure). The loud read-only path (SC-5) only covers the case where
`FileOpen` itself throws; it does not cover a successful open followed by a
short write.
**Fix:** Verify the full payload was written before committing, and fail loudly
(same MsgBox + `return false` + temp cleanup) if not:
```autohotkey
data := JSON.Dump(Cfg, true)
try {
    f := FileOpen(tmp, "w", "UTF-8")
    written := f.Write(data)
    f.Close()
    if (written != StrLen(data))
        throw OSError("short write: " written "/" StrLen(data) " chars (disk full / quota?)")
} catch as e {
    ; existing loud MsgBox + try FileDelete(tmp) + return false
}
```
(Note: with the `"UTF-8"` flag `File.Write` returns the count of *characters*
written, which equals `StrLen(data)` on success; comparing against `StrLen` is
the correct invariant. Do not commit the rename if the write was short.)

### WR-02: Config envelope validation is too weak for untrusted, hand-edited input

**File:** `src/WinMouse.ahk:192-194` (`LoadConfig`)
**Issue:** The envelope check is
`IsObject(data) && data.Has("version") && data.Has("bindings")`. The config is
explicitly untrusted input (hand-editable, carried on USB — stated in the
review guidance and `01-RESEARCH.md`). This check accepts:
(a) `"bindings"` that is **not an array** (e.g. a string, number, or object) —
which is then stored into the global `Cfg` and handed to every later phase that
will iterate `Cfg.bindings`, producing a type fault far from the source of the
bad data; and (b) any `version` value, including `version: 2` — `01-RESEARCH.md`
Open Question 3 explicitly calls out that an unknown future `version` should go
down the corrupt-preserve path this phase (no migration logic exists), but the
current code silently accepts it as valid. A hand-edited config that parses as
JSON but has the wrong shape therefore bypasses the corrupt-preserve safety net
and propagates a malformed in-memory model.
**Fix:** Tighten the envelope assertion to the documented contract and route a
failure through the existing `BackupCorrupt` path (which preserves the file):
```autohotkey
if !(IsObject(data) && data.Has("version") && data.Has("bindings")
     && data["version"] == 1 && data["bindings"] is Array)
    return BackupCorrupt(path, Error("Config envelope invalid"
        . " (need version==1 and bindings array)"))
```
This keeps the phase scope (no migration), preserves the user's file rather
than running on a half-valid model, and is consistent with the existing
"missing envelope → BackupCorrupt" line directly above it.

### WR-03: `f.Write` exception leaves the temp file handle open before cleanup

**File:** `src/WinMouse.ahk:243-253` (`SaveConfig`)
**Issue:** If `f := FileOpen(tmp, "w", "UTF-8")` succeeds but `f.Write(...)`
throws (e.g. an I/O error part-way through), control jumps to the `catch`
without ever calling `f.Close()`. The `catch` then does
`try FileDelete(tmp)` while the OS file handle on `tmp` is still open. On
Windows a delete of an open file is not guaranteed to take effect, so a stray
`winmouse.config.<utc>.<pid>.tmp` can be left beside the exe (cluttering the
portable folder and confusing the operator following the test protocol, which
explicitly tells the operator to check for stray temps). The live config is
*not* at risk (atomicity is preserved — good), so this is robustness/quality,
not data loss.
**Fix:** Ensure the handle is always closed before cleanup, e.g. close in a
`finally`, or null-check and close inside the `catch` before `FileDelete`:
```autohotkey
} catch as e {
    try f.Close()          ; release the handle before deleting
    ; ... existing MsgBox ...
    try FileDelete(tmp)
    return false
}
```

## Info

### IN-01: `DllCall("MoveFileExW", ...)` omits the explicit return type

**File:** `src/WinMouse.ahk:207, 255`
**Issue:** Both `MoveFileExW` calls rely on AHK v2's implicit default return
type. The default is `Int`, which is correct for the Win32 `BOOL` return, so
this is **not a bug**. However, the DPI block in the same file (line 106) goes
out of its way to make the return type explicit (`DllCall("SetProcessDPIAware",
"Int")`) and its comment praises doing so to "remove BOOL ambiguity for a
future maintainer." The two `MoveFileExW` calls are inconsistent with that
stated convention on the most safety-critical primitive in the file.
**Fix:** Add the explicit return type for self-documentation and consistency:
`DllCall("MoveFileExW", "WStr", path, "WStr", bak, "UInt", 0, "Int")` and
likewise for the commit call.

### IN-02: `HasExport` calls `LoadLibrary` without a matching `FreeLibrary`

**File:** `src/WinMouse.ahk:71`
**Issue:** When the module is not already loaded, `HasExport` does
`LoadLibrary(dll)` and never `FreeLibrary`s it. In practice `user32.dll` and
`shcore.dll` are loaded for the lifetime of any GUI process, so the reference
count never drops to a meaningful release and there is no real leak. This code
is also lifted verbatim from the Phase-0-proven spike (intentionally not
re-derived). Flagged only for completeness as a benign technical handle
reference.
**Fix:** None required (verbatim Phase 0 block; system DLLs are pinned for
process lifetime). If ever generalized to arbitrary DLLs, pair with
`FreeLibrary`.

### IN-03: Temp filename can collide on two saves within the same UTC second

**File:** `src/WinMouse.ahk:241`
**Issue:** The temp name is
`winmouse.config.<A_NowUTC>.<PID>.tmp`. `A_NowUTC` has one-second resolution
and the PID is constant within the single instance (`#SingleInstance Force`).
Two `SaveConfig` calls inside the same second would target the same temp path.
Practically saves are human-paced (a later-phase UI action) and serialized on
the single UI thread, so this is very unlikely; the second open would just
truncate/rewrite a fresh temp (the live config is still protected by the atomic
rename). Low risk, noted for the later phase that wires the save trigger.
**Fix:** Add a finer-grained uniquifier if rapid programmatic saves ever become
possible, e.g. append `A_TickCount` or a monotonic counter to the temp name.

### IN-04: `check-foundation.sh` check 5 `Gui(` anchor requires a leading space

**File:** `scripts/check-foundation.sh:104`
**Issue:** `grep -nE 'A_Screen|CoordMode|MouseMove| Gui\('` — the `Gui(`
alternative has a leading space, so a later-phase line that begins with `Gui(`
at column 1 (or `myGui := Gui(`) would not be detected as a "coordinate/window"
line and the DPI-must-precede-it ordering assertion would not cover it. For
Phase 1 this is harmless (no `Gui`/coord call exists yet — verified: the regex
matches nothing, and the script correctly guards the empty `coord_ln`), but the
anchor is weaker than intended for the phases this gate is meant to keep
honest.
**Fix:** Broaden to a word-boundary match, e.g.
`grep -nE 'A_Screen|CoordMode|MouseMove|\bGui\('` so a `Gui(` at line start or
after `:=` is also anchored.

### IN-05: `BackupCorrupt` MsgBox reports the move-failure reason but the original error is then less prominent

**File:** `src/WinMouse.ahk:206-211`
**Issue:** If `MoveFileExW` fails in `BackupCorrupt`, `bak` is reassigned to the
string `"(could not move corrupt file: <OSError>)"` and the MsgBox still prints
`"Reason: " err.Message`. This is functionally fine (both pieces of information
are shown) and the user data is still untouched on disk under its original
name. Minor: in the move-failed sub-case the original file was *not* renamed,
so the message "the config file ... was preserved as: (could not move ...)" is
slightly self-contradictory to an operator (the file is preserved — just under
its original name, not the backup name).
**Fix:** In the move-failed branch, state explicitly that the file remains at
its original path, e.g. append: `"Original left in place at: " path`.

---

_Reviewed: 2026-05-19T00:00:00Z_
_Reviewer: Claude (gsd-code-reviewer)_
_Depth: standard_
