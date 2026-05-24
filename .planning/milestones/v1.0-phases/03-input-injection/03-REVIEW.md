---
phase: 03-input-injection
reviewed: 2026-05-21T00:00:00Z
depth: standard
files_reviewed: 3
files_reviewed_list:
  - docs/PHASE2-TEST-PROTOCOL.md
  - scripts/check-foundation.sh
  - src/WinMouse.ahk
findings:
  critical: 1
  warning: 6
  info: 5
  total: 12
status: issues_found
---

# Phase 3: Code Review Report

**Reviewed:** 2026-05-21T00:00:00Z
**Depth:** standard
**Files Reviewed:** 3
**Status:** issues_found

## Summary

Phase 3 (Input Injection) adds the `SendInput`-based injection chokepoint (Inject* primitives), the AHK-native SendLevel/InputLevel self-injection sentinel via per-hotkey `"I1"`, the `State.HeldMods` counter machinery + `ReleaseHeldModifiers`, and an absolute virtual-desktop mouse path with a commented `MOUSEINPUT VIRTUALDESK` fallback. The Phase-2 hook handlers stay token-clean; the Phase-1 region is preserved.

The Phase-3 additions land cleanly and are well-aligned with the locked decisions (SendInput backend, per-hotkey "I1", counter-based release, MouseMove primary + commented MOUSEINPUT fallback). However, I found **one Critical correctness bug** that pre-dates Phase 3 but is reachable via Phase-3 dispatch (Cfg property vs Map indexing inconsistency that would crash on any non-empty config), **two Warning-class hazards** in `InjectChord` (counter inc-before-try means a panic in the inter-loop gap leaves phantom-held modifier counters; and absent `mods`-symbol validation lets a typo'd modifier throw mid-loop after a partial counter increment), and several Info-level documentation/correctness notes.

The static check gate (`scripts/check-foundation.sh`) and the test protocol (`docs/PHASE2-TEST-PROTOCOL.md`) are correct in shape; minor robustness gaps and one expectation-text quirk noted as Info.

## Critical Issues

### CR-01: `Cfg.bindings` property access on a Map throws after `LoadConfig` replaces `Cfg`

**File:** `src/WinMouse.ahk:159, 204, 557`

**Issue:** `Cfg` is initialized as an Object literal (`global Cfg := { version: 1, bindings: [] }`, line 159), so `Cfg.bindings` works for the empty default. But `LoadConfig` calls `Cfg := data` (line 204) where `data` is the result of `JSON.Load`. cJson (`lib/cJson.ahk` line 103-104, `fnGetMap := ObjPtr(Map)` / `fnGetArray := ObjPtr(Array)`) returns a **Map** for JSON objects and an **Array** for JSON arrays.

In AHK v2, dot-access on a `Map` instance is a *property* lookup — it does **not** delegate to `__Item`. So after a valid config is loaded, `Cfg` is a Map and `Cfg.bindings` (line 557, `for b in Cfg.bindings`) throws `PropertyError: This value of type "Map" has no property named "bindings"`. The same envelope validation at line 200 correctly uses bracket syntax (`data["bindings"]`), confirming the author knew it was Map; the inconsistency is the bug.

Why this hasn't been caught: the only operator behavior already exercised is Phase 2 SC-1 with the example one-binding config, and SC-1..SC-6 / SC-7 a-e are explicitly `human_needed` and unreturned. Any non-empty config would crash startup on `RegisterTriggers()` (the per-binding `try` is INSIDE the `for`, so the throw on the `for` itself is uncaught).

**Fix:** Use Map indexing consistently in `RegisterTriggers` (and anywhere else `Cfg.bindings` appears):

```autohotkey
RegisterTriggers() {
    global Cfg, NumpadOffAlias, TriggerIndex
    bad := ""
    seen := Map()
    ; CR-01: Cfg is a Map after LoadConfig replaces it; use bracket access.
    for b in Cfg["bindings"] {
        try {
            ; ... unchanged ...
```

Also normalize the empty default at line 159 to a Map so the type is invariant before and after load:

```autohotkey
global Cfg := Map("version", 1, "bindings", [])
```

This eliminates the property-vs-item ambiguity across the file.

## Warnings

### WR-01: `InjectChord` increments `State.HeldMods` before `try`; a panic in the inter-loop gap leaves phantom-held counters → spurious release of user-held modifier on the next abort

**File:** `src/WinMouse.ahk:902-913`

**Issue:** The counter inc loop runs BEFORE the `try` block:

```autohotkey
loop parse mods                              ; (1) inc counters
    State.HeldMods[A_LoopField] += 1
try {
    SendInput mods "{" key "}"               ; (2) actually press
} finally {
    loop parse mods                          ; (3) dec counters
        State.HeldMods[A_LoopField] -= 1
}
```

The comment in the source (line 899-901) claims "Counter inc-BEFORE / dec-IN-finally so a panic in the inter-call gap finds the counter accurate." But this is exactly wrong for the WINDOW between (1) and (2): if execution were interrupted between the inc loop and the SendInput call (e.g., an exception during `mods "{" key "}"` string construction, or any future code added between the loop and try), counters say modifiers are held that were never injected. The next `ReleaseHeldModifiers` would then `SendInput "{Ctrl up}"` for a Ctrl that no synthetic key-down ever pressed — releasing the user's PHYSICALLY-held Ctrl (the exact SC-7c reverse failure mode, Pitfall 4).

In current AHK v2 cooperative scheduling the gap is empirically zero (no yield point between loop and try), so this is latent rather than immediately exploitable. But the comment's claim of correctness depends on a fragile invariant.

**Fix:** Move the inc loop inside `try` so any throw before SendInput unwinds cleanly:

```autohotkey
InjectChord(mods, key) {
    global State
    SendLevel 0
    try {
        loop parse mods
            State.HeldMods[A_LoopField] += 1
        SendInput mods "{" key "}"
    } finally {
        loop parse mods
            State.HeldMods[A_LoopField] -= 1
    }
}
```

Note: if SendInput itself throws AFTER pressing some modifier keys, the finally still decrements them — under the "no spurious release of user-held Ctrl" SC-3 invariant this is the correct, conservative behavior because the counters reflect the injector's *intent*, and any partial chord is best cleaned up by releasing every modifier the chord declared.

### WR-02: `InjectChord` does not validate `mods`; a non-`^!+#` character throws a Map KeyError mid-loop, leaving an asymmetric counter state

**File:** `src/WinMouse.ahk:902-913`

**Issue:** `loop parse mods` iterates every character of `mods`. `State.HeldMods` is initialized only for `"^"`, `"!"`, `"+"`, `"#"` (line 864). If `mods` contains anything else (e.g., a Phase-4 step parser bug passes `"^x"`), `State.HeldMods["x"] += 1` throws on the unknown key. If the throw happens AFTER `State.HeldMods["^"] += 1` already ran (i.e., the bad char is not the first), Ctrl's counter is now 1 with no matching dec (since the throw bypasses the finally's `loop parse mods` decrement loop — wait, the finally still runs but it parses the SAME `mods` string, so it would attempt the same `["x"] -= 1` and throw again, leaving "^" stuck at +1).

This is a defense-in-depth gap: the Inject* layer is the documented chokepoint, but it trusts caller-provided `mods` without checking the canonical alphabet. A `Ctrl+x_unknown` chord would leave a stuck phantom Ctrl counter and a thrown exception.

**Fix:** Validate `mods` against the canonical alphabet at the function entry, then proceed:

```autohotkey
InjectChord(mods, key) {
    global State
    if !RegExMatch(mods, "^[\^!+#]*$")
        throw ValueError("InjectChord: invalid mods '" mods
            . "' (only ^/!/+/# allowed)")
    SendLevel 0
    try {
        loop parse mods
            State.HeldMods[A_LoopField] += 1
        SendInput mods "{" key "}"
    } finally {
        loop parse mods
            State.HeldMods[A_LoopField] -= 1
    }
}
```

Combined with WR-01, this gives a clean atomic chord primitive.

### WR-03: `InjectKey` silently double-braces if caller passes an already-braced key name

**File:** `src/WinMouse.ahk:891-894`

**Issue:** `InjectKey(key)` does `SendInput "{" key "}"`. If a Phase-4 step (or a maintainer) passes `"{Enter}"` (already braced), the result is `"{{Enter}}"`, which AHK Send treats as: send literal `{`, then `Enter}}`, then `}` literally — broken. The comment (line 889-890) says "without surrounding braces", but there's no validation.

**Fix:** Strip optional outer braces or assert:

```autohotkey
InjectKey(key) {
    if (SubStr(key, 1, 1) == "{" && SubStr(key, -1) == "}")
        key := SubStr(key, 2, -1)        ; tolerate either calling form
    SendLevel 0
    SendInput "{" key "}"
}
```

### WR-04: `HasExport` leaks a `LoadLibrary` ref-count if the module wasn't already loaded

**File:** `src/WinMouse.ahk:68-75`

**Issue:** `HasExport` calls `LoadLibrary` when `GetModuleHandle` returns null, but never calls `FreeLibrary`. Each `HasExport` call against an unloaded DLL increments its ref-count by 1 with no decrement. In practice the three probed DLLs (`user32.dll`, `shcore.dll`) are always already loaded on Windows 10, so this never actually leaks in production — but the function would leak if called against an arbitrary DLL by future code.

**Fix:** Pair `LoadLibrary` with `FreeLibrary` on the path where you actually loaded it:

```autohotkey
HasExport(dll, func) {
    hMod := DllCall("GetModuleHandle", "Str", dll, "Ptr")
    loaded := 0
    if !hMod {
        hMod := DllCall("LoadLibrary", "Str", dll, "Ptr")
        loaded := 1
    }
    if !hMod
        return 0
    ok := DllCall("GetProcAddress", "Ptr", hMod, "AStr", func, "Ptr") ? 1 : 0
    if (loaded)
        DllCall("FreeLibrary", "Ptr", hMod)
    return ok
}
```

### WR-05: `scripts/check-foundation.sh` sanitize function declares unused local `out` and the `started==0 { }` action block is dead

**File:** `scripts/check-foundation.sh:383-415` (and the parallel awks at 557-574 and 777-792, 809-825)

**Issue:** In the `function sanitize(line, out)` block, the local variable `out` is set to `""` (line 388) and never read; the regex substitution mutates `line` directly. Additionally, the rule `NR > s && started==0 { }` at line 397 is an empty action — entirely dead. Neither affects correctness, but they obscure intent and waste a maintainer's read budget on a load-bearing static gate.

Also the quoted-string sanitizer `gsub(/"[^"]*"/, "\"\"", line)` does not handle AHK's `""`-as-escaped-quote convention inside string literals. For handler bodies this is OK (the test protocol explicitly constrains handler bodies to be brace-trivial per the comment block at 367-369), but if a future handler ever embeds a string with `""` escape, the brace-depth walk could go wrong silently.

**Fix:** Drop the dead local and dead action; document the escaped-quote constraint as a hard invariant in the banner above check 17:

```bash
function sanitize(line) {
    gsub(/"[^"]*"/, "\"\"", line)
    if (match(line, /(^|[ \t])+;.*/))
        line = substr(line, 1, RSTART - 1)
    return line
}
# (drop line 397 entirely)
```

### WR-06: `docs/PHASE2-TEST-PROTOCOL.md` SC-7a step 3 has an inconsistent expected outcome

**File:** `docs/PHASE2-TEST-PROTOCOL.md:356-360`

**Issue:** Step 3 instructs the operator to "trigger the binding that injects `{NumpadEnter}` then `{Right}` then `{Right}` then types the literal character `X`. Confirm Notepad now contains a single newline followed by two right-arrow-equivalent cursor movements ending in `X` at column 2 of the second line".

After `{NumpadEnter}` the cursor is at column 1 of an EMPTY line 2. Two `{Right}` presses on an empty line in Notepad do NOT move the cursor (end-of-line). The expected text would therefore be `X` at column 1 of line 2, not column 2. If the operator interprets the expected outcome literally as "column 2", they will record a FAIL on a behaviorally correct chord delivery.

**Fix:** Either (a) change the expected outcome to "Notepad contains a single newline followed by `X` at column 1 of line 2 (the two `{Right}` presses are no-ops on an empty line; this still proves the extended-key Right scancode was delivered because the chord did not error)", or (b) change the test sequence to insert some characters before the arrows so movement is observable, e.g. `Type ABC, then {Right}, then X` and expect `ABCX` (the right-arrow moves past end of line, then X appends).

## Info

### IN-01: `InjectMouseMove` comment claim about `MouseMove` and `MOUSEEVENTF_ABSOLUTE`

**File:** `src/WinMouse.ahk:923-925`

**Issue:** "PRIMARY path: AHK MouseMove which under SendMode `Input` internally calls SendInput with MOUSEEVENTF_ABSOLUTE." This is true, but it omits the very thing the operator will be testing in SC-7d — AHK `MouseMove` does NOT set `MOUSEEVENTF_VIRTUALDESK`, so screen coordinates are interpreted relative to the primary monitor's coordinate origin. On a secondary monitor at negative X this is exactly what fails. The commented fallback exists precisely to add `VIRTUALDESK`. The comment is technically accurate but elides the failure mode it's hedging against.

**Fix:** Tighten the comment to make the limitation explicit:

```
; PRIMARY path: AHK MouseMove (under SendMode "Input" -> SendInput
; MOUSEEVENTF_ABSOLUTE *without* MOUSEEVENTF_VIRTUALDESK, so coordinates
; are interpreted relative to the primary monitor; SC-7d on a multi-monitor
; layout with a secondary at negative X is the empirical check). The
; commented fallback below adds MOUSEEVENTF_VIRTUALDESK + 0-65535
; normalization for the negative-X case.
```

### IN-02: `for sym, name in ModNames` enumeration order is correct but undocumented as load-bearing

**File:** `src/WinMouse.ahk:995-1000`

**Issue:** `ReleaseHeldModifiers` releases modifiers in the order they enumerate from `ModNames`. AHK v2 Map preserves insertion order, and `ModNames` is constructed `Map("^", "Ctrl", "!", "Alt", "+", "Shift", "#", "LWin")` (line 871) — same canonical "^!+#" order. The function comment (line 990) claims "Iterate ModNames in the canonical "^!+#" order" but doesn't state that this depends on AHK Map's insertion-order guarantee. If a future maintainer ever reconstructs `ModNames` from a different source (e.g., a config), the deterministic-release contract could silently break.

**Fix:** Add a one-line comment at the `Map(...)` construction or above the `for`:

```
; AHK v2 Map preserves insertion order; the canonical "^!+#" release
; order in ReleaseHeldModifiers depends on this. Preserve insertion order
; if this Map is ever reconstructed.
```

### IN-03: `RegisterTriggers` `nm := (rawNm is String || rawNm is Number) ? String(rawNm) : "(invalid name type)"` coerces silently

**File:** `src/WinMouse.ahk:579-581`

**Issue:** This silently replaces a structurally-invalid `name` (e.g., a JSON array or object) with the placeholder `"(invalid name type)"` and continues. The binding is still validated by `ClassifyAndValidate`, so an invalid-named binding might still register if its `mod`/`key` are valid. The operator-facing diagnostic would then list `(invalid name type)` in the skip message, with no hint about WHICH binding (by index) was malformed.

**Fix:** Include the array index in the synthetic name:

```autohotkey
nm := (rawNm is String || rawNm is Number)
    ? String(rawNm)
    : "(invalid name type, index " A_Index ")"
```

This gives the operator a positional anchor.

### IN-04: `check-foundation.sh` check 25's MD5 freeze (`9268f2bf9db99dc28534cb4b6dc83a7d`) is brittle to whitespace edits

**File:** `scripts/check-foundation.sh:579-582`

**Issue:** Any trivial edit to lines 1-295 (trailing whitespace, CRLF flip, comment typo) silently fails check 25, with the diagnostic showing `got md5=<new hash>` but giving no hint about WHAT changed. This is intentional defense-in-depth, but the failure mode is opaque.

**Fix:** Augment the fail diagnostic with a hint:

```bash
fail "25. handler-body unclean OR Phase-1 md5 != 9268f2bf9db99dc28534cb4b6dc83a7d (MUST-PASS as of Plan 02.1-03 — Phase-2.1 source delivered; got md5=$p1md5). To diff: 'sed -n 1,295p $MAIN | md5sum' vs the frozen value; check trailing whitespace/CRLF + comment edits."
```

### IN-05: `scripts/check-foundation.sh` checks 27/29 use `grep -c ... || true` then numeric compare; an empty file or grep parse error gives `0` rather than failing loudly

**File:** `scripts/check-foundation.sh:653, 761, 763`

**Issue:** `i_opt_count=$(grep -cE '...' "$MAIN" || true)` masks any grep error. With `set -e` active, this is the explicit "don't fail the script on no-match" idiom, which is fine — but if `$MAIN` were unreadable for any reason (permissions, race), `grep` would print an error to stderr and return non-zero; `|| true` masks that and the count becomes empty string → the `-ge 6` test would then break with an integer-comparison error. Belt-and-braces.

**Fix:** Initialize to 0 explicitly:

```bash
i_opt_count=$(grep -cE 'Hotkey[[:space:]].*"I[0-9]+"' "$MAIN" 2>/dev/null || echo 0)
```

---

_Reviewed: 2026-05-21T00:00:00Z_
_Reviewer: Claude (gsd-code-reviewer)_
_Depth: standard_
