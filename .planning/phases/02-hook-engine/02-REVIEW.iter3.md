---
phase: 02-hook-engine
reviewed: 2026-05-19T00:00:00Z
depth: standard
iteration: 2
files_reviewed: 3
files_reviewed_list:
  - src/WinMouse.ahk
  - scripts/check-foundation.sh
  - docs/PHASE2-TEST-PROTOCOL.md
findings:
  critical: 0
  warning: 2
  info: 3
  total: 5
status: issues_found
---

# Phase 2: Code Review Report (Re-review — iteration 2)

**Reviewed:** 2026-05-19T00:00:00Z
**Depth:** standard
**Files Reviewed:** 3
**Status:** issues_found

## Summary

Re-review of the Phase-2 fix pass (commits `1bfb224`, `0dfa15f`, `3d054e7`)
against the prior iteration-1 findings (CR-01 + WR-01..04 + 4 Info). Scope is
the Phase-2 additions only (diff base `e35895d^..HEAD`); the Phase-1 region
(`src/WinMouse.ahk` lines 1-295) was treated as byte-frozen.

**Regression / contract state (all green):**

- Phase-1 byte-freeze intact: `md5(lines 1-295) == 9268f2bf9db99dc28534cb4b6dc83a7d` (unchanged).
- `scripts/check-foundation.sh` 20/20 PASS, exit 0; `scripts/check-spike.sh` exit 0.
- Exactly one `#Include` (Phase-1 cJson, line 133) — no new include. `build.bat` not in the Phase-2 diff (untouched).
- All three hook handlers (`TriggerHandler` 479, `TriggerUpHandler` 506, `PanicHandler` 535) open with `Critical -1` then a single `State.Heartbeat := A_TickCount` member write before any work; no forbidden token (Sleep/Send/MsgBox/FileRead/FileOpen/FileAppend/JSON./KeyWait) appears in any handler body in any form (verified via the awk extractor against current source — clean).
- No `~` / `*` on any `Hotkey`; `#HotIf` and `#MaxThreadsPerHotkey>1` absent (the only `#HotIf` text is inside a comment). `$`-forced triggers via `HkPrefix` literal `$^`/`$!`/`$+`. Both NumLock families bound (`NumpadOffAlias`). Up-edge guard present: paired `" up"` → `TriggerUpHandler`, `State.Pressed[k] := true` (495, down) / `:= false` (510, up). Check 20 PASSes.
- `$Pause` + `$CtrlBreak` → `PanicHandler` with synchronous `State.Abort := true`; no NumLock disambiguation guard (accepted fail-safe edge, per 02-CONTEXT.md). `WorkerTick` single-flight is exception-safe (`try/finally`); `ReleaseHeldModifiers_Stub()` is called in the `finally`. `InstallKeybdHook true, true` is the first statement in `Watchdog` (613), unconditional.

**Prior-finding disposition:**

- **CR-01 — RESOLVED.** Heartbeat is now bumped on every hook invocation before any early-return (lines 490/509/538). No false `HooksLost` path remains for either the long-running-sequence case (the `State.Running` return at 497 is *after* the 490 bump; `TriggerUpHandler`/`PanicHandler` also bump unconditionally) or the watchdog-staleness consumer (627-645) which is consistent with the new "hook RAN" semantics and explicitly documented at 620-626 to prevent re-coupling. The normal-armed-idle-with-no-trigger case is a known, documented best-effort heuristic limitation (the heartbeat only advances on a *registered hotkey* fire, not arbitrary keystrokes), gated by `A_TimeIdle`/debounce and backed by unconditional re-arm — accepted by design, not a regression.
- **WR-01 — RESOLVED (one residual edge → WR-01R below).** The guarded ternary at 426 prevents an unguarded `b["name"]` when `name` is absent or `b` is not a `Map`. The remaining gap is the non-string-`name` case.
- **WR-02 — RESOLVED.** `b is Map` and `b.Has("mod") && b.Has("key")` are checked before any indexing; malformed entries are skipped + diagnosed; `Cfg` is not mutated.
- **WR-03 — PARTIALLY RESOLVED.** The dangerous false-PASS direction is closed (a real forbidden token in a hook handler hard-fails, verified by injection tests; comment/string braces no longer truncate the depth walk early). The documented false-FAIL guarantee is **not** implemented (see WR-03R below).
- **WR-04 — RESOLVED.** Duplicate `onHk` (446) / colliding `offHk` (457) throw → diagnosed with the prior owner's name; the aggregated `MsgBox` is at startup in `RegisterTriggers()` (called module-level at 513, off-hook — an allowed surface), not inside a hook handler.

No new Critical findings. Two Warnings (one carried-residual WR-03 contract gap, one new WR-01 edge), three Info carried/folded from iteration 1.

## Warnings

### WR-03R: Check-17 forbidden-token scan runs on the RAW line, not the sanitized body — documented false-FAIL guarantee unmet

**File:** `scripts/check-foundation.sh:347-373` (specifically `368`, `373`)
**Issue:** The WR-03 hardening comment (lines 326-333) states: *"The
forbidden-token scan runs on the SAME sanitized body so a token mentioned only
in a comment is not a false-FAIL."* This is **not** what the code does. The
`awk` `sanitize()` result `c` is used only for brace counting
(`n = gsub(/{/...,c); m = gsub(/}/...,c)`); the body is emitted with a bare
`print` (line 368), which prints the **raw, unsanitized `$0`**. The downstream
`grep -qE "($forbidden)"` (line 373) therefore scans raw source. A forbidden
token appearing **only in a comment or string literal inside a hook handler
body** (e.g. `; never call Sleep here`) would wrongly fail check 17 and force
the whole gate to exit 1 — contradicting the stated WR-03 contract.

Verified by injection: a `Sleep` token placed only in a comment line inside
`PanicHandler`, and only in a string literal inside `TriggerUpHandler`, both
produce a (false) FAIL. The safety-critical *false-PASS* direction is correctly
closed (a genuine forbidden statement still hard-fails — brace-sanitization
prevents early scan truncation), so this is **not** a gate-bypass and the gate
is currently green only because the three real handler bodies happen to be
comment/string clean. It is a latent correctness defect in the WR-03 fix vs.
its own documented guarantee that will mis-fire as soon as any future hook
handler carries a forbidden word in a comment.

**Fix:** Scan the sanitized body, not the raw lines. Emit the sanitized line:
```awk
{
    if (NR > s && $0 ~ /^[A-Za-z_][A-Za-z0-9_]*\(/) exit
    c = sanitize($0)
    n = gsub(/{/, "{", c); m = gsub(/}/, "}", c)
    depth += n - m
    print c                       # emit SANITIZED, not raw $0
    if (started && depth <= 0) exit
    if (n > 0) started = 1
}
```
Then the existing `printf '%s\n' "$body" | grep -qE "($forbidden)"` operates
on the comment/string-stripped body, matching the documented contract. Re-run
the injection cases (real token in handler → FAIL; token only in comment/string
→ PASS) and confirm all 20 checks still exit 0 on the unmodified source.

### WR-01R: Diagnostic message can still throw when `name` is a non-string JSON value

**File:** `src/WinMouse.ahk:426` (consumed at `428`, `431`, `435`, `447`, `458`)
**Issue:** `nm := (b is Map && b.Has("name")) ? b["name"] : "<unnamed>"`
resolves WR-01 for the *missing-name* and *not-a-Map* cases. But cJson maps a
JSON array/object/number `name` to an AHK Array/Map/Number. If the untrusted,
hand-edited config contains `{ "name": [1,2], "mod": "^", "key": "Numpad1" }`,
then `nm` is an `Array`, and the subsequent `ValueError("binding '" nm "': ...")`
string concatenation forces an object→string conversion. In AHK v2 concatenating
an `Array`/`Map`/`Object` with a string throws a `TypeError`
("No object to string conversion") — i.e. the diagnostic itself throws while
being constructed, which is the exact WR-01 failure class (a malformed binding
making the per-binding error path itself throw). The `try/catch` at 414/466
still catches it, so registration is not aborted, but the operator-facing
message degrades from the actionable field-name text to an opaque
`TypeError: No object to string conversion` with no binding identity — the
WR-01 intent (actionable per-binding diagnostic) is lost for this input shape.
**Fix:** Coerce `name` to a safe display string before use:
```ahk
rawNm := (b is Map && b.Has("name")) ? b["name"] : "<unnamed>"
nm := (rawNm is String || rawNm is Number) ? String(rawNm) : "<unnamed>"
```
This keeps the message constructible for any JSON value of `name`.

## Info

### IN-01: Magic-number thresholds (`120000`, `60000`, `25`, `3000`) are inline literals

**File:** `src/WinMouse.ahk:627-629`, `642`, `652-653`
**Issue:** The watchdog staleness window (`> 120000`), the active-user window
(`A_TimeIdle < 60000`), and the two `SetTimer` periods (`25`, `3000`) are bare
literals. They are documented in adjacent comments and explicitly "Claude's
discretion / tunable (A3)" per 02-CONTEXT.md, so this is acceptable for the
phase, but named constants (e.g. `WATCHDOG_STALE_MS := 120000`) would make the
A3-soak tuning a single-site edit.
**Fix:** Optional — extract to named globals near `global State` if a future
tuning pass touches them. No behavioral change; not gating.

### IN-02: `TriggerIndex` is populated but not yet read (forward-contract stub)

**File:** `src/WinMouse.ahk:356`, `463`, `465`
**Issue:** `TriggerIndex[onHk]`/`[offHk]` map a hotkey string → source binding
for an O(1) lookup off `A_ThisHotkey`, but no Phase-2 code reads it
(`WorkerTick` consumes `State.Job` as the raw hotkey string only). This is a
deliberate forward contract for Phase 4 step dispatch (documented at 355), not
dead code — flagged only so a future reader does not mistake it for an unused
write. No action this phase.

### IN-03: `PressKey` strips a trailing ` up` case-insensitively but AHK only emits lowercase ` up`

**File:** `src/WinMouse.ahk:367`
**Issue:** `RegExReplace(k, "i)[ \t]+up$", "")` uses a case-insensitive flag.
AHK's `A_ThisHotkey` for a key-up hotkey always carries a lowercase ` up`
suffix, so the `i)` flag is harmless but unnecessary breadth — it would also
strip a (non-existent) ` UP`. Pure string op, not a forbidden token, no
correctness impact. Cosmetic only.
**Fix:** Optional — drop the `i)` flag for an exact-contract match
(`"[ \t]+up$"`); no behavioral change.

---

_Reviewed: 2026-05-19T00:00:00Z_
_Reviewer: Claude (gsd-code-reviewer)_
_Depth: standard (re-review iteration 2)_
