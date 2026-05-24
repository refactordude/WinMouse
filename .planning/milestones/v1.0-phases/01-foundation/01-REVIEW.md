---
phase: 01-foundation
reviewed: 2026-05-19T00:00:00Z
depth: standard
iteration: 2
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
  warning: 0
  info: 4
  total: 4
status: clean
---

# Phase 1: Code Review Report (Re-Review — Iteration 2)

**Reviewed:** 2026-05-19T00:00:00Z
**Depth:** standard
**Files Reviewed:** 6
**Status:** clean (no Critical/Warning findings remain)

## Summary

This is a re-review (iteration 2) after fixes were applied for the prior pass's
three Warnings: WR-01 (short-write check before atomic replace), WR-02 (envelope
validation: `version==1` + `bindings` Array → corrupt-preserve), and WR-03
(close the temp handle before `FileDelete` on the write-exception path).

**All three prior Warnings are RESOLVED and the fixes are correct and complete:**

- **WR-01 — RESOLVED.** `SaveConfig` (`src/WinMouse.ahk:255-267`) now captures
  `written := f.Write(data)`, and after `f.Close()` performs
  `if (written != StrLen(data)) throw OSError("short write: ...")`. The throw is
  caught by the existing `catch` (loud MsgBox + `try FileDelete(tmp)` +
  `return false`) which executes **before** the commit `MoveFileExW`, so a
  disk-full / quota / write-protected-media short write can no longer silently
  replace a known-good config with truncated JSON. With the `"UTF-8"` open mode
  `File.Write` returns the character count, so `!= StrLen(data)` is the correct
  invariant. Complete.

- **WR-02 — RESOLVED.** `LoadConfig` (`src/WinMouse.ahk:200-203`) now asserts
  `IsObject(data) && data.Has("version") && data.Has("bindings") &&
  data["version"] == 1 && data["bindings"] is Array`, and on failure routes to
  `BackupCorrupt(path, Error("Config envelope invalid ..."))` — the same
  preserve-the-file path as malformed JSON. A hand-edited config that parses as
  JSON but has a non-array `bindings` or a `version != 1` (the deferred-migration
  case) is now treated as corrupt and the user's file is preserved, never
  propagated into the global `Cfg`. Matches the documented contract and the
  no-migration phase scope. Complete.

- **WR-03 — RESOLVED.** The `catch` in `SaveConfig` (`src/WinMouse.ahk:277-278`)
  now does `if (IsSet(f)) try f.Close()` as its first action, before the
  `try FileDelete(tmp)` cleanup at line 284. The `IsSet(f)` guard correctly
  handles the case where `FileOpen` itself threw (so `f` was never assigned),
  and the inner `try` absorbs a double-`Close()` (benign on an already-closed
  handle when the short-write branch threw after `f.Close()` already ran). The
  handle is released before delete, so a stray `.tmp` is no longer left beside
  the exe on a mid-write I/O failure. The live config remains untouched on this
  path (atomicity preserved). Complete.

**No regressions and no new Critical/Warning issues were introduced.** All
locked correctness contracts still hold on the current source:

- DPI probe-and-fallback is the **first executable code** (call site
  `src/WinMouse.ahk:122`), runtime `DllCall` only, **no** static Ahk2Exe
  `dpiAware`/manifest directive; fallback order Context → Awareness → DPIAware
  is intact.
- Config path is `A_ScriptDir "\winmouse.config.json"` (the exe's own
  directory); no `A_WorkingDir` / `A_InitialWorkingDir` / relative form appears.
- Corrupt path preserves user data via `MoveFileExW(..., 0)` (no
  `MOVEFILE_REPLACE_EXISTING` — a pre-existing backup is not clobbered), uses
  `A_NowUTC` (not `A_Now`), surfaces a modal `MsgBox`, then starts on empty
  in-memory defaults.
- Save commit is a genuine atomic same-volume replace via
  `DllCall("MoveFileExW", ..., "UInt", 0x1)`; AHK `FileMove` appears nowhere;
  the temp file is created in `A_ScriptDir`, never `%TEMP%`/`A_Temp`.
- Lazy-write holds: only `LoadConfig(CfgPath)` runs at startup;
  `SaveConfig` is defined-but-uncalled — nothing is written merely by launching.
- `lib/cJson.ahk` provenance comment correctly pins tag `2.1.0`, names the
  release-asset source URL, and warns Dist-not-Src; `static version :=
  "2.1.0-git-built"` satisfies the gate's `2.1.0` prefix guard (verified). The
  embedded MCode blob was not reviewed per scope (pinned third-party Dist asset).
- `build.bat` and the static gates (`check-foundation.sh`,
  `check-spike.sh`) are unchanged in substance and still anchor to executable
  lines; the gate regexes do not false-pass/false-fail on the corrected source
  (gate check 7 still matches: `A_NowUTC` present, no standalone
  `corrupt-" A_Now[^U]`).

The only remaining findings are pre-existing Info-level items carried forward
from iteration 1 (none introduced by the fixes; none blocking). IN-05 from the
prior pass is retained; the prior IN-01 (explicit `MoveFileExW` return type) and
prior IN-04 (`check-foundation.sh` `Gui(` anchor) are retained and renumbered.

## Info

### IN-01: `DllCall("MoveFileExW", ...)` omits the explicit return type

**File:** `src/WinMouse.ahk:217, 287`
**Issue:** Both `MoveFileExW` calls rely on AHK v2's implicit default return
type. The default is `Int`, which is correct for the Win32 `BOOL` return, so
this is **not a bug**. However, the DPI block in the same file (line 106)
deliberately makes the return type explicit (`DllCall("SetProcessDPIAware",
"Int")`) and its comment praises doing so to "remove BOOL ambiguity for a
future maintainer." The two `MoveFileExW` calls are inconsistent with that
stated convention on the most safety-critical primitive in the file.
**Fix:** Add the explicit return type for self-documentation and consistency:
`DllCall("MoveFileExW", "WStr", path, "WStr", bak, "UInt", 0, "Int")` and
likewise for the `0x1` commit call.

### IN-02: `HasExport` calls `LoadLibrary` without a matching `FreeLibrary`

**File:** `src/WinMouse.ahk:71`
**Issue:** When the module is not already loaded, `HasExport` does
`LoadLibrary(dll)` and never `FreeLibrary`s it. In practice `user32.dll` and
`shcore.dll` are loaded for the lifetime of any GUI process, so the reference
count never drops to a meaningful release and there is no real leak. This block
is lifted verbatim from the Phase-0-proven spike (intentionally not re-derived).
Flagged only for completeness as a benign technical handle reference.
**Fix:** None required (verbatim Phase 0 block; system DLLs are pinned for
process lifetime). If ever generalized to arbitrary DLLs, pair with
`FreeLibrary`.

### IN-03: `check-foundation.sh` check 5 `Gui(` anchor requires a leading space

**File:** `scripts/check-foundation.sh:104`
**Issue:** `grep -nE 'A_Screen|CoordMode|MouseMove| Gui\('` — the `Gui(`
alternative has a leading space, so a later-phase line that begins with `Gui(`
at column 1 (or `myGui := Gui(`) would not be detected as a "coordinate/window"
line and the DPI-must-precede-it ordering assertion would not cover it. For
Phase 1 this is harmless (no `Gui`/coord call exists yet — the regex matches
nothing and the script correctly guards the empty `coord_ln`), but the anchor
is weaker than intended for the later phases this gate is meant to keep honest.
**Fix:** Broaden to a word-boundary match, e.g.
`grep -nE 'A_Screen|CoordMode|MouseMove|\bGui\('` so a `Gui(` at line start or
after `:=` is also anchored.

### IN-04: `BackupCorrupt` move-failed MsgBox is slightly self-contradictory

**File:** `src/WinMouse.ahk:215-222`
**Issue:** If `MoveFileExW` fails in `BackupCorrupt`, `bak` is reassigned to the
string `"(could not move corrupt file: <OSError>)"` and the MsgBox still prints
`"... was preserved as:`n" bak`. This is functionally fine (the user data is
still untouched on disk under its original name and the reason is shown), but in
the move-failed sub-case the message reads "the config file ... was preserved
as: (could not move ...)", which is slightly self-contradictory to an operator —
the file *is* preserved, just under its original name, not a backup name.
**Fix:** In the move-failed branch, state explicitly that the file remains at
its original path, e.g. append `"`n`nOriginal left in place at: " path` to the
message so the operator knows recovery is still possible.

---

_Reviewed: 2026-05-19T00:00:00Z (iteration 2 — re-review after WR-01/02/03 fixes)_
_Reviewer: Claude (gsd-code-reviewer)_
_Depth: standard_
