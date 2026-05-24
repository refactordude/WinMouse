---
phase: 02-hook-engine
reviewed: 2026-05-19T00:00:00Z
depth: standard
iteration: 3
files_reviewed: 3
files_reviewed_list:
  - src/WinMouse.ahk
  - scripts/check-foundation.sh
  - docs/PHASE2-TEST-PROTOCOL.md
findings:
  critical: 0
  warning: 0
  info: 1
  total: 1
status: clean
---

# Phase 2: Code Review Report (Re-review — iteration 3, final --auto pass)

**Reviewed:** 2026-05-19T00:00:00Z
**Depth:** standard
**Files Reviewed:** 3
**Status:** clean

## Summary

Final --auto re-review confirming the iteration-2 fixes for **WR-03R**
(check-foundation.sh check-17 awk extractor) and **WR-01R** (RegisterTriggers
per-binding diagnostic), and re-confirming no regression to any locked contract
or prior fix. Scope is the Phase-2 additions only (diff base `e35895d^..HEAD`);
the Phase-1 region (`src/WinMouse.ahk` lines 1-295) is byte-frozen and out of
scope. Linux box, no AHK runtime — static evaluation plus executing the gate
script and its negative tests.

**Both WR-03R and WR-01R are fully resolved.** No Critical and no Warning
findings remain. One Info item carried forward (documentation cross-reference,
non-blocking). Status is `clean`.

## Prior-finding disposition

### WR-03R — RESOLVED (scripts/check-foundation.sh check 17, awk line 368)

The awk body extractor now `print c` — the SANITIZED buffer — instead of the
prior raw `$0`. The downstream forbidden-token grep (`check-foundation.sh:381`)
therefore scans the comment/string-stripped handler bodies, matching the WR-03
documented contract (lines 326-333). Verified by execution + injection:

- **False-PASS direction still CLOSED:** a real `Sleep 100` *statement*
  injected into `PanicHandler` makes check 17 HARD-FAIL
  (`FAIL 17. FORBIDDEN blocking token inside a hook-fired handler body`) and the
  script exits 1. A genuine `Sleep`/`Send`/`MsgBox`/`FileRead`/`FileOpen`/
  `FileAppend`/`JSON.`/`KeyWait` statement survives `sanitize()` (which blanks
  only `"..."` and strips the trailing `;` comment) and still trips the grep.
- **False-FAIL direction now FIXED:** the forbidden words injected only into a
  handler comment AND into a `"..."` string literal leave check 17 PASSING and
  all 20 checks green — `sanitize()` removes comment text and blanks the string
  before the buffer is emitted, so a token confined to a comment/string is no
  longer a false-FAIL (the iteration-2 WR-03R defect — `print $0` scanning raw
  source — is eliminated).
- **All 20 checks PASS on the correct unmodified source, exit 0.** Negative
  tests valid in both directions.

### WR-01R — RESOLVED (src/WinMouse.ahk RegisterTriggers, lines 435-459)

Both interpolated untrusted fields are coerced to a display-only safe string
before being placed in any throw message:

- `rawNm`/`nm` (lines 435-437): a non-string/non-number JSON `name`
  (Array/Map/Object) takes the `: "(invalid name type)"` branch; `String()` is
  invoked only on the `String||Number` branch, so no `TypeError`
  ("No object to string conversion") can be thrown while building the
  per-binding diagnostic. `nm` is a guaranteed string at all consumers
  (439, 442, 458, 470, 481).
- `modDisp` (lines 455-456): identical safe coercion for a non-string/non-number
  `mod`; the throw at 458-459 interpolates only the guaranteed-string `nm` and
  `modDisp`, never the raw `mod` object.
- **Raw `mod` still drives the real logic:** the `==` guard (line 457 —
  object-vs-string is a defined non-throwing `false` in AHK v2) and
  `HkPrefix(mod)` (line 464, reached only after validation) use raw `mod`, not
  the display copy.
- **Cfg/`b` not mutated:** `rawNm`, `nm`, `modDisp` are locals; the WR-02
  corrupt-preserve stance is upheld. The iteration-2 WR-01R defect (Array `name`
  forcing an object→string `TypeError` while constructing the diagnostic) is
  eliminated for ANY JSON value shape of `name` and `mod`.

## Regression re-confirmation (no regression to any locked contract / prior fix)

- **Phase-1 byte-freeze intact:** `md5(src/WinMouse.ahk lines 1-295) ==
  9268f2bf9db99dc28534cb4b6dc83a7d` (exact match; both fixes are below line 295).
- **CR-01 heartbeat:** `State.Heartbeat := A_TickCount` precedes every
  early-return — `TriggerHandler` line 513 before the auto-repeat return (516),
  single-flight return (520) and job handoff (521); `TriggerUpHandler` 532;
  `PanicHandler` 561 before `State.Abort := true` (562). "Hook RAN" semantics
  preserved; no false-`HooksLost` re-coupling (Watchdog 650-668 consistent).
- **WR-02 element-shape validation** (`b is Map`, `b.Has("mod")&&b.Has("key")`,
  lines 438-442) intact and throw-safe.
- **WR-04 duplicate/collision detection** (`seen` Map; `onHk` 469-472, OFF-alias
  `offHk` 480-483) intact, uses guaranteed-string `nm`; aggregated `MsgBox`
  off-hook at startup (493-496).
- **Hook handlers forbidden-token clean + `Critical -1` first:** all three
  handlers open `Critical -1` then a single `State.Heartbeat` member write; the
  check-17 awk extractor (now scanning sanitized bodies) finds no forbidden
  token in any handler body.
- **$-forced triggers, no `~`/`*`/`#HotIf`/`#MaxThreadsPerHotkey>1`** (checks
  13/15/19 PASS); `HkPrefix` emits literal `$^`/`$!`/`$+`.
- **Both NumLock families** bound via `NumpadOffAlias` (check 14 PASS).
- **Up-edge guard / check 20 PASS:** paired `" up"` → `TriggerUpHandler`;
  `State.Pressed[k] := true` (518, down) / `:= false` (533, up).
- **`$Pause` + `$CtrlBreak` synchronous abort, no NumLock disambiguation**
  (check 16 PASS, lines 550-551, 562) — accepted fail-safe edge per
  02-CONTEXT.md.
- **Exception-safe single-flight + `ReleaseHeldModifiers_Stub` in `finally`**
  (`WorkerTick` 589-610) intact.
- **Unconditional `InstallKeybdHook true, true` first in `Watchdog`** (line 636)
  intact; bare `InstallKeybdHook` at column 0 (line 342) intact (check 12 PASS).
- **No new `#Include`** — exactly 1 (cJson, line 133); `build.bat` untouched and
  single-exe invariant intact (`/in src\WinMouse.ahk /out WinMouse.exe`).
- **Gate:** `scripts/check-foundation.sh` exits 0 — all static checks 1-20 PASS
  (foundation 20/20).

Phase-2 behavioral SCs remain `human_needed` via
`docs/PHASE2-TEST-PROTOCOL.md` by design (not a finding — static green is
explicitly not the Phase-2 gate).

## Info

### IN-01: PHASE2-TEST-PROTOCOL.md still carries a stale TODO for the binding schema

**File:** `docs/PHASE2-TEST-PROTOCOL.md:99-104`
**Issue:** The protocol still says *"TODO — binding schema: see Plan 02 SUMMARY
... Whoever executes Plan 02 MUST update this example to the actual schema
`RegisterTriggers` consumes."* `RegisterTriggers` (`src/WinMouse.ahk:401`) now
consumes a JSON object per binding with `name`, `mod` (one of `^`/`!`/`+`), and
`key` (a NumLock-ON numpad name). The example JSON at line 96 already matches
this shape, but the TODO note above it is now stale and could confuse the
on-target operator about whether the example is authoritative. Documentation
only — no impact on correctness, the static gate, or any success criterion.
Carried from iteration 1/2; non-blocking, does not affect `clean` status.
**Fix:** Replace the TODO block (lines 99-104) with a confirmation that the
shown shape is the finalized schema, e.g.:
```text
> Binding schema (finalized by Plan 02 RegisterTriggers): each binding is a
> JSON object with "name" (string), "mod" (exactly one of "^" "!" "+"),
> "key" (a NumLock-ON numpad name e.g. "Numpad1"), and "steps": [] (empty —
> the Phase-2 worker is a stub). The example above is authoritative.
```

---

_Reviewed: 2026-05-19T00:00:00Z_
_Reviewer: Claude (gsd-code-reviewer)_
_Depth: standard (re-review iteration 3, final --auto pass)_
