---
phase: 01-foundation
fixed_at: 2026-05-19T00:00:00Z
review_path: .planning/phases/01-foundation/01-REVIEW.md
iteration: 1
findings_in_scope: 3
fixed: 3
skipped: 0
status: all_fixed
---

# Phase 1: Code Review Fix Report

**Fixed at:** 2026-05-19T00:00:00Z
**Source review:** .planning/phases/01-foundation/01-REVIEW.md
**Iteration:** 1

**Summary:**
- Findings in scope: 3 (fix_scope: critical_warning -> 0 Critical + 3 Warning; 5 Info out of scope)
- Fixed: 3
- Skipped: 0

All three Warning findings were applied to `src/WinMouse.ahk` and committed
atomically. Both static contract gates (`scripts/check-foundation.sh` and
`scripts/check-spike.sh`) exit 0 after every fix — the regression guard stayed
green throughout and all locked Phase 1 contracts (lazy-write at startup,
verbatim first DPI block, temp-in-`A_ScriptDir` + `MoveFileExW 0x1` atomic
replace, corrupt-preserve path) are intact and unregressed.

## Fixed Issues

### WR-01: Short / partial `f.Write` is not detected before the atomic replace overwrites the good config

**Files modified:** `src/WinMouse.ahk`
**Commit:** 0f700ac
**Applied fix:** Serialized the payload once into a local `data :=
JSON.Dump(Cfg, true)` (hoisted above the `try`), captured the `f.Write(data)`
return as `written`, and added `if (written != StrLen(data)) throw
OSError("short write: ...")` immediately after `f.Close()`. A disk-full /
quota / write-protected-media short write now `throw`s into the *existing*
loud-fail `catch` (modal MsgBox + `try FileDelete(tmp)` + `return false`) and
control never reaches the `MoveFileExW(..., 0x1)` commit — a silently
truncated config can no longer replace a known-good one. With the `"UTF-8"`
flag `File.Write` returns the character count, so comparing against
`StrLen(data)` is the correct invariant (per the review note). This is the
highest-value data-integrity fix and was applied exactly as the locked
constraint required (compare written count to StrLen; on mismatch close
handle, FileDelete temp, loud MsgBox, return false — never replace).

### WR-02: Config envelope validation is too weak for untrusted, hand-edited input

**Files modified:** `src/WinMouse.ahk`
**Commit:** 54c3a4e
**Applied fix:** Tightened the `LoadConfig` envelope assertion from
`IsObject(data) && data.Has("version") && data.Has("bindings")` to also
require `data["version"] == 1 && data["bindings"] is Array`. A parseable JSON
file with the wrong shape — a non-array `bindings`, or an unexpected
`version` (e.g. `2`, for which no migration logic exists this phase) — now
routes through the existing `BackupCorrupt(path, ...)` preserve-the-file path
(rename + modal MsgBox + empty in-memory defaults) instead of propagating a
half-valid model into the global `Cfg` that every later phase iterates. This
keeps the phase scope (no migration) and is consistent with the existing
"missing envelope -> BackupCorrupt" line.

### WR-03: `f.Write` exception leaves the temp file handle open before cleanup

**Files modified:** `src/WinMouse.ahk`
**Commit:** 6434b05
**Applied fix:** Added `if (IsSet(f)) try f.Close()` at the top of the
`SaveConfig` `catch` block, before `try FileDelete(tmp)`. If `FileOpen`
succeeds but `f.Write` (or the new WR-01 short-write check) throws, the OS
handle on `tmp` is now released before the delete, so a stray
`winmouse.config.<utc>.<pid>.tmp` is no longer left beside the exe on
Windows. The `IsSet(f)` guard correctly handles the case where `FileOpen`
itself threw (so `f` was never assigned). Atomicity and the live config were
never at risk; this is the robustness/quality close-out of the save path.

---

_Fixed: 2026-05-19T00:00:00Z_
_Fixer: Claude (gsd-code-fixer)_
_Iteration: 1_
