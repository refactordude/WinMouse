---
phase: 02-hook-engine
reviewed: 2026-05-19T00:00:00Z
depth: standard
files_reviewed: 3
files_reviewed_list:
  - src/WinMouse.ahk
  - scripts/check-foundation.sh
  - docs/PHASE2-TEST-PROTOCOL.md
findings:
  critical: 1
  warning: 4
  info: 4
  total: 9
status: issues_found
---

# Phase 2: Code Review Report

**Reviewed:** 2026-05-19T00:00:00Z
**Depth:** standard
**Files Reviewed:** 3
**Status:** issues_found

## Summary

Reviewed only the Phase-2 additions (diff base `e35895d^..HEAD`): the Hook
Engine appended to `src/WinMouse.ahk` (lines ~297-610), Phase-2 checks 12-20
in `scripts/check-foundation.sh`, and the new `docs/PHASE2-TEST-PROTOCOL.md`.
The Phase-1 region (lines 1-295) was treated as byte-frozen and out of scope.

Overall the hook-discipline contract is implemented well: all three hook
handlers (`TriggerHandler`, `TriggerUpHandler`, `PanicHandler`) are correctly
sub-millisecond — `Critical -1` + atomic flag/one-slot handoff only, with no
forbidden blocking token. `$`-forced hook hotkeys with neutral single
modifiers, both NumLock name families, the paired ` up` hotkey + `State.Pressed`
up-edge guard, `$Pause`+`$CtrlBreak` panic, the exception-safe single-flight
gate (`try/finally` around `ReleaseHeldModifiers_Stub()` + `State.Running`
reset), and the unconditional `InstallKeybdHook true, true` as the first
statement of `Watchdog()` all match the locked RESEARCH/CONTEXT contracts.

One **Critical** correctness defect was found: the watchdog liveness
inference (`State.Heartbeat`) is bumped from a code path that is unreachable
during exactly the conditions SC-5 exercises, producing a **false** "hooks
lost" alarm during normal armed operation and during a long-running sequence
— a direct, machine-observable violation of the SC-5 invariant the watchdog
exists to satisfy. The remaining findings are correctness-adjacent warnings
(error-path masking, gate-script fragility, unvalidated binding element shape)
and informational items.

## Critical Issues

### CR-01: Heartbeat is only bumped on a *dispatched* trigger down-edge, so the watchdog raises a FALSE "hooks lost" alarm during normal use and during a long sequence (SC-5 violation)

**File:** `src/WinMouse.ahk:464` (write site), `src/WinMouse.ahk:583-597` (consumer)

**Issue:**
`State.Heartbeat := A_TickCount` is the *only* heartbeat write, and it lives
at the very bottom of `TriggerHandler` — *after* two early `return`s:

```
457   if (State.Pressed.Has(k) && State.Pressed[k])
458       return                      ; OS AUTO-REPEAT down: heartbeat NOT bumped
461   if (State.Running)              ; SINGLE-FLIGHT
462       return                      ; while a sequence runs: heartbeat NOT bumped
463   State.Job := ThisHotkey
464   State.Heartbeat := A_TickCount  ; ONLY reached on a fresh dispatched down-edge
```

The watchdog then infers hook loss from heartbeat staleness:

```
584   sysActive := (A_TimeIdle < 60000)            ; user active in last 60s
585   if (State.Heartbeat != 0 && sysActive && silentMs > 120000) {
...       State.HooksLost := true ; MsgBox "the global keyboard hook appears to have been dropped"
```

`State.Heartbeat` therefore measures *"time since the last successfully
dispatched trigger press"*, **not** *"time since the hook last ran"*. The
hook fires on every keystroke and mouse event system-wide; the heartbeat
does not. Two concrete, in-spec scenarios produce a **false positive**:

1. **Normal armed idle-of-triggers use (the common case):** a tester arms
   WinMouse and works in another app for >2 minutes without pressing a bound
   trigger (typing, clicking — `A_TimeIdle` stays low, so `sysActive` is
   true). `silentMs` exceeds 120000 even though the hook is perfectly alive →
   spurious `HooksLost := true` + the modal "hook appears to have been
   dropped … restart WinMouse" MsgBox. This **directly fails** the SC-5
   RESULTS-TEMPLATE line *"HooksLost NEVER falsely set during normal
   operation? [ ] yes [ ] no (FAIL)"* (`docs/PHASE2-TEST-PROTOCOL.md:303`)
   and contradicts CONTEXT.md / RESEARCH NOTE 3 ("best-effort inference",
   not a heuristic that fires on ordinary inactivity-of-triggers).

2. **During a long-running sequence (explicitly an SC-5 condition):** once a
   sequence is running, every trigger down-edge hits the `if (State.Running)
   return` at line 462, so the heartbeat *cannot* advance for the entire
   sequence duration. SC-5 requires "hotkeys AND panic still fire … during a
   long running sequence"; a sequence (or held key) spanning >120s of active
   use trips the false alarm mid-run.

The hook is genuinely alive in both cases — the inference signal is wired to
the wrong event. The `Watchdog` re-arm itself is still correct (it is
unconditional), so recovery is unaffected; but the `HooksLost` *signal* — a
Phase-2 deliverable consumed by the Phase-6 tray and surfaced via MsgBox now
— is broken.

**Fix:** Bump the heartbeat on *every* hook invocation, before any
early-return, so it reflects hook liveness rather than dispatch success.
Move the write above the guards in `TriggerHandler` and add the same
one-line bump to `TriggerUpHandler` and `PanicHandler` (still a single
`A_TickCount` member write — no I/O, no forbidden token, gate-17 safe):

```ahk
TriggerHandler(ThisHotkey) {
    global State
    Critical -1
    State.Heartbeat := A_TickCount          ; liveness = hook RAN, not dispatched
    k := PressKey(ThisHotkey)
    if (State.Pressed.Has(k) && State.Pressed[k])
        return
    State.Pressed[k] := true
    if (State.Running)
        return
    State.Job := ThisHotkey
}

TriggerUpHandler(ThisHotkey) {
    global State
    Critical -1
    State.Heartbeat := A_TickCount
    State.Pressed[PressKey(ThisHotkey)] := false
}

PanicHandler(ThisHotkey) {
    global State
    Critical -1
    State.Heartbeat := A_TickCount
    State.Abort := true
}
```

Note this still only advances when a *registered hotkey* fires (bare keys are
not hooked by AHK unless a hotkey needs them), so the inference remains
heuristic — but it no longer false-positives on the dominant
"armed-but-not-triggering" and "sequence-running" paths. If a stronger
liveness signal is wanted, a non-`~` low-cost catch-all is out of Phase-2
scope; the above is the minimal correctness fix for the stated SC-5
invariant. (Consider also raising `silentMs` semantics in a comment so a
future maintainer does not re-introduce the dispatch coupling.)

## Warnings

### WR-01: A binding object missing `mod`/`key`/`name` throws KeyError, and the diagnostic `throw` itself can throw — the per-binding error message is masked

**File:** `src/WinMouse.ahk:406-409`

**Issue:**
`Cfg` becomes the parsed cJson value, where JSON objects are AHK `Map`s
(`Cfg := data` at line 204). Indexing a missing key on an AHK Map throws
(an `UnsetItemError`/KeyError-class `Error`), **not** the intended
`ValueError`:

```
406   mod := b["mod"]    ; binding lacks "mod"  -> THROWS here (KeyError), never reaches the ValueError
408   if !(mod == ...)
409       throw ValueError("binding '" b["name"] "': mod must be ^ ! or +")
```

Two problems: (a) a binding with a typo'd/absent `mod` or `key` surfaces as
a generic `"Item has no value"`-style message in the aggregated MsgBox
rather than the intended actionable "binding 'X': mod must be ^ ! or +";
(b) on the line-409 throw, `b["name"]` is evaluated to build the message —
if the malformed binding also lacks `name` (a likely correlate of a
malformed binding), that index throws a *secondary* KeyError that replaces
the diagnostic entirely. The per-binding `try/catch` (line 440) does prevent
startup abort (Pitfall 6 satisfied — good), but the operator gets an opaque
reason instead of the field name to fix. Hand-edited, USB-carried config is
explicitly untrusted input (the Phase-1 contract), so element-shape
robustness matters here.

**Fix:** Read fields defensively and build the diagnostic without a second
unguarded index:

```ahk
nm  := (b is Map && b.Has("name")) ? b["name"] : "<unnamed>"
if !(b is Map && b.Has("mod") && b.Has("key"))
    throw ValueError("binding '" nm "': missing 'mod' or 'key'")
mod := b["mod"]
on  := b["key"]
if !(mod == "^" || mod == "!" || mod == "+")
    throw ValueError("binding '" nm "': mod must be ^ ! or + (got '" mod "')")
```

### WR-02: `Cfg.bindings` element shape is never validated before `RegisterTriggers` iterates it

**File:** `src/WinMouse.ahk:200-204` (envelope check) → `src/WinMouse.ahk:404`

**Issue:**
`LoadConfig` validates only the *envelope* (`version==1`, `bindings is
Array`) and then `Cfg := data`. `RegisterTriggers` then iterates
`Cfg.bindings` and assumes each element is a Map with `mod`/`key`. A
parseable config whose `bindings` is `[1, 2, 3]`, `["x"]`, or
`[{"mod":"^"}]` (no `key`) is accepted by the envelope gate and only fails
element-by-element inside the loop. With WR-01 unfixed this compounds into
opaque errors; even with WR-01 fixed, a non-object element (e.g. a bare
string) makes `b is Map` false and the binding is reported invalid — which
is acceptable behavior, but it should be a deliberate, tested path rather
than incidental. This is untrusted input by the Phase-1 contract.

**Fix:** Either (a) extend WR-01's defensive read to explicitly handle
non-Map elements with a clear message (minimum), or (b) add a shallow
per-element shape assertion. The WR-01 snippet (`b is Map && b.Has(...)`)
covers the non-Map case; ensure the Phase-2 operator config example
(`docs/PHASE2-TEST-PROTOCOL.md:96`) and at least one malformed-element case
are exercised so the path is real, not theoretical.

### WR-03: check-17's awk body extractor counts braces inside comments and strings — a brittle gate that can false-pass / false-fail on legitimate future edits

**File:** `scripts/check-foundation.sh:327-332`

**Issue:**
The load-bearing Pitfall-1 guard extracts each handler body by naive
brace-depth counting:

```sh
body=$(awk -v s="$start" 'NR>=s {
    n=gsub(/{/,"{"); m=gsub(/}/,"}");
    depth+=n-m; print;
    if (started && depth<=0) exit;
    if (n>0) started=1;
}' "$MAIN")
```

`gsub(/{/...)` counts every `{`/`}` including those inside line comments
(`; ... { ...`), strings (`"a{b}"`), or AHK fat-arrow/Map literals. The
current handler bodies happen to be brace-balanced in code and comment-free
of stray braces, so the gate passes correctly today — but this is
incidental. A future maintainer adding e.g. `; guard {flag}` as a comment
inside `PanicHandler`, or a `Map("a", "{")` literal, shifts `depth` and
makes the extractor either truncate early (missing a real forbidden token →
**false PASS**, the dangerous direction for a hook-discipline gate) or
over-capture into the next function (pulling `WorkerTick`'s legitimate
`Sleep` into the scan → **false FAIL**). The review guidance explicitly
calls out this check as a false-pass/false-fail risk. The `^[[:space:]]*${fn}\\(`
start anchor is also a substring-prefix risk in general (here safe because
`TriggerHandler` vs `TriggerUpHandler` are distinct names and anchored at
column ≤ indent, but worth noting).

**Fix:** This is a Linux-side static substitute (no AHK linter), so a perfect
parser is out of scope, but reduce the false-pass surface: strip trailing
line comments before counting (`sub(/;.*/,"")` *after* protecting
quoted-string `;`), and bound the scan to the next top-level
`^<ident>(` definition as a sanity ceiling. Minimum: add a comment in the
gate documenting that the awk extractor assumes no `{`/`}` inside
comments/strings within a handler body, and that handler bodies must stay
brace-trivial — so the constraint is explicit rather than silently relied
upon.

### WR-04: `RegisterTriggers` aggregates errors but does not detect duplicate/colliding hotkey registrations

**File:** `src/WinMouse.ahk:401-443`

**Issue:**
Two bindings with the same `mod`+`key` (or one binding's NumLock-OFF alias
colliding with another binding's NumLock-ON name) both call
`Hotkey "$^Numpad1", TriggerHandler` and overwrite
`TriggerIndex["$^Numpad1"] := b`. AHK's `Hotkey()` re-registering the same
key string does not throw — the second silently wins, so the first binding
becomes unreachable with no diagnostic. Since `Cfg.bindings` is untrusted
hand-edited input, a duplicate is a realistic authoring mistake that
produces silent, confusing "my binding does nothing" behavior — adjacent to
the QA-reliability bar (a trigger that silently never fires). Not Critical
because it does not crash, mis-fire, or drop the hook; but it is a
correctness gap in the "surface binding problems once at startup" contract
(Pitfall 6 spirit).

**Fix:** Track registered key strings in a `Set`/Map during the loop and
add a collision to the aggregated `bad` diagnostic:

```ahk
seen := Map()
...
key := "$^" on
if seen.Has(key)
    throw ValueError("binding '" nm "': duplicate trigger " key
        . " (already bound by '" seen[key] "')")
seen[key] := nm
```

(Also applies to the NumLock-OFF alias registrations.)

## Info

### IN-01: `TriggerIndex` is fully populated but never read in Phase 2

**File:** `src/WinMouse.ahk:356, 418/427/436, 439`

`TriggerIndex` maps the normalized `$<mod><name>` string → source binding
for the documented O(1) `A_ThisHotkey` lookup, but no Phase-2 code consumes
it (the worker stub uses only `State.Job` as an opaque token). This is
acceptable as a deliberate Phase-3/4 contract seam (the comment says so),
but it is currently dead state. Recommend a one-line comment at the
declaration explicitly stating "populated in Phase 2, first *read* in
Phase 4 (step dispatch)" so it is not mistaken for an unused-variable
oversight in a later review.

### IN-02: `WorkerTick` captures `job := State.Job` then never uses `job`

**File:** `src/WinMouse.ahk:527-528`

`job` is assigned and `State.Job` cleared (correct one-slot drain), but the
stub loop never references `job`. Expected for a Phase-2 contract stub
(Phase 4 dispatches by it), but a stray `local job` unused would draw a
linter flag if one existed. Leave as-is for the contract seam; optionally
add `; job consumed by Phase 4 step dispatch` to make intent explicit.

### IN-03: `PressKey` strips a trailing ` up`/` Up` via regex but not other AHK key-up spellings

**File:** `src/WinMouse.ahk:363-369`

`RegExReplace(k, "i)[ \t]+up$", "")` correctly normalizes the registered
`"$^Numpad1 up"` form (case-insensitive, what AHK passes for the paired
key-up hotkey) so down/up map to the same `State.Pressed` slot — this is
correct for how `RegisterTriggers` registers them (` up` with a single
space). Noting only that it is tightly coupled to the exact registration
spelling; if a future phase ever registers a key-up via a different syntax
the normalization would silently diverge (down and up land in different
`State.Pressed` slots → the up-edge guard would never clear → trigger fires
once then never again). Not a current bug; flag as a coupling to keep in
mind when Phase 3/4 touches registration.

### IN-04: Watchdog `silentMs` thresholds (120000) and `A_TimeIdle` (60000) are unexplained magic numbers

**File:** `src/WinMouse.ahk:584-585, 598`

The 120000 ms staleness window and 60000 ms `A_TimeIdle` activity window
are inline literals. CONTEXT.md leaves these to Claude's discretion (fine),
but they are correctness-relevant tuning constants (and central to the
CR-01 false-alarm behavior). Recommend hoisting to named `global` constants
(e.g. `HEARTBEAT_STALE_MS`, `USER_ACTIVE_MS`) with a one-line rationale, so
the operator-soak feedback loop has an obvious single place to tune and the
CR-01 fix's interaction with them is self-documenting.

---

_Reviewed: 2026-05-19T00:00:00Z_
_Reviewer: Claude (gsd-code-reviewer)_
_Depth: standard_
