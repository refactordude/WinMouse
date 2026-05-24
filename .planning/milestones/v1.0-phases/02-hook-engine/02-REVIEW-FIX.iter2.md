---
phase: 02-hook-engine
fixed_at: 2026-05-19T00:00:00Z
review_path: .planning/phases/02-hook-engine/02-REVIEW.md
iteration: 1
findings_in_scope: 5
fixed: 5
skipped: 0
status: all_fixed
---

# Phase 2: Code Review Fix Report

**Fixed at:** 2026-05-19T00:00:00Z
**Source review:** .planning/phases/02-hook-engine/02-REVIEW.md
**Iteration:** 1

**Summary:**
- Findings in scope (Critical + Warning): 5
- Fixed: 5
- Skipped: 0
- The 4 Info findings (IN-01..IN-04) were out of scope this pass
  (`fix_scope: critical_warning`) and were not touched.

Regression guard held throughout: `bash scripts/check-foundation.sh`
(20/20 checks) and `bash scripts/check-spike.sh` both exited 0 after
**every** fix, and the Phase-1 byte-frozen region (src/WinMouse.ahk
lines 1-295) md5 stayed `9268f2bf9db99dc28534cb4b6dc83a7d` (no new
`#Include`, build.bat untouched). No AHK runtime on this Linux box —
verified statically via the gate scripts (the project's contracted
proof substitute) plus per-handler re-read; bash syntax of the modified
gate verified with `bash -n`.

## Fixed Issues

### CR-01: Heartbeat only bumped on a dispatched trigger down-edge (SC-5 false "hooks lost")

**Files modified:** `src/WinMouse.ahk`
**Commit:** 1bfb224
**Status:** fixed: requires human verification (heartbeat-semantics /
watchdog-staleness logic change — confirm on-target via the SC-5 soak in
docs/PHASE2-TEST-PROTOCOL.md before the phase gate clears)

**Applied fix:** Moved the single `State.Heartbeat := A_TickCount`
member write in `TriggerHandler` to ABOVE both early-returns (the
auto-repeat suppress and the `State.Running` single-flight return), and
added the identical one-line `A_TickCount` write to `TriggerUpHandler`
and `PanicHandler`. The heartbeat now measures "the hook RAN" (liveness)
rather than "a trigger was dispatched", so the watchdog can no longer
infer a false `HooksLost` during normal armed-but-not-triggering use
(>120 s with no bound trigger pressed) or during a long-running sequence
(`State.Running` previously blocked the bump for the whole run) —
satisfying the SC-5 invariant "HooksLost NEVER falsely set during normal
operation". Re-verified the `Watchdog` staleness logic
(`silentMs := A_TickCount - State.Heartbeat`, `> 120000` +
`A_TimeIdle < 60000` debounced) is now consistent with the
hook-liveness semantics and added an explicit comment at the consumer
documenting the new semantics so a future maintainer does not
re-couple the bump to the dispatch path. All three writes are single
atomic member assignments (no I/O, no forbidden token) — gate check 17
re-verified GREEN, `Critical -1` discipline unchanged, no other work
added to any handler.

### WR-01: Missing mod/key/name throws KeyError; diagnostic throw can itself throw

**Files modified:** `src/WinMouse.ahk`
**Commit:** 0dfa15f
**Applied fix:** In `RegisterTriggers`, the per-binding name is now read
defensively once (`nm := (b is Map && b.Has("name")) ? b["name"] :
"<unnamed>"`) BEFORE any other index, and all diagnostic `throw`
messages use `nm` instead of a second unguarded `b["name"]`. A binding
missing `mod`/`key` now throws an actionable
`binding '<name>': missing 'mod' or 'key'` (and the modifier message
includes the offending value) instead of an opaque "Item has no value".

### WR-02: Cfg.bindings element shape never validated before RegisterTriggers iterates

**Files modified:** `src/WinMouse.ahk`
**Commit:** 0dfa15f
**Applied fix:** Extended WR-01's defensive read with an explicit
non-object guard: a `bindings` element that is not a Map (bare string /
number / array) now throws a deliberate, diagnosed
`binding '<name>': not an object` and is skipped (caught by the
existing per-binding `try/catch`, aggregated into the single startup
MsgBox) rather than crashing registration with an incidental KeyError.
The config file is NOT mutated (corrupt-preserve philosophy, consistent
with the Phase-1 "config is untrusted" stance) — malformed entries are
defensively skipped and recorded only.

### WR-03: check-17 awk body extractor counts braces inside comments/strings

**Files modified:** `scripts/check-foundation.sh`
**Commit:** 3d054e7
**Applied fix:** Hardened the check-17 awk handler-body extractor so
braces inside double-quoted string literals (blanked via
`gsub(/"[^"]*"/,...)`) and inside trailing AHK line comments (stripped
at a `;` that starts the line or follows whitespace) can no longer shift
brace depth and truncate the scan early (the dangerous false-PASS
direction) or over-capture into the next function (false-FAIL pulling
WorkerTick's legitimate `Sleep` in). Added a defence-in-depth hard
ceiling: the walk stops if it reaches a later column-0 `<ident>(`
definition before depth returns to 0, so an unbalanced body can never
run away into an adjacent function. The forbidden-token scan runs on
the same sanitized body (a token mentioned only in a comment is not a
false-FAIL). The brace-trivial-handler constraint is now explicitly
documented in the gate rather than silently relied upon. Verified:
`bash -n` clean; check 17 still PASS on the correct current source
(all 20 checks GREEN); a negative test injecting a real `Sleep` into
`PanicHandler` correctly HARD-FAILS check 17; a negative test adding
`; guard {flag} and "a{b}" string-y { comment` to a clean handler does
NOT false-FAIL (the old extractor would have).

### WR-04: RegisterTriggers does not detect duplicate/colliding hotkey registrations

**Files modified:** `src/WinMouse.ahk`
**Commit:** 0dfa15f
**Applied fix:** Refactored the three-arm modifier switch into a single
prefix-driven registration that reuses the already-validated
`HkPrefix(mod)` helper (keeps the canonical literal `$^`/`$!`/`$+`
Pattern-1 shape that gate checks 13/15 anchor to — both re-verified
PASS) and added a `seen := Map()` collision tracker. Every registered
NumLock-ON key string AND its NumLock-OFF alias is recorded; a duplicate
ON trigger or an OFF-alias colliding with another binding's ON name /
OFF alias now throws a diagnostic naming the prior owner
(`duplicate trigger ... (already bound by '<name>')` /
`NumLock-OFF alias ... collides with '<name>'`) and is aggregated into
the startup MsgBox instead of silently overwriting and making the
earlier binding unreachable. Registration runs at startup (NOT in a hook
callback), so the MsgBox surface is allowed there.

## Commit-Split Note

WR-01, WR-02 and WR-04 all modify the single `RegisterTriggers`
function and are logically interdependent (WR-04's collision messages
reuse WR-01's guarded `nm`; WR-02's shape guard is the precondition for
WR-01/WR-04's safe field reads — the reviewer explicitly noted WR-02's
fix "extends WR-01's defensive read"). They land in one contiguous diff
hunk; splitting it would require interactive staging (unsupported here)
and a partial commit of the hunk would not parse/run. They were
therefore committed as one atomic, self-contained, correct commit
(`0dfa15f`) covering all three IDs. CR-01 (`1bfb224`) and WR-03
(`3d054e7`) are independent and committed separately.

---

_Fixed: 2026-05-19T00:00:00Z_
_Fixer: Claude (gsd-code-fixer)_
_Iteration: 1_
