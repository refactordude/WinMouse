---
phase: 02-hook-engine
fixed_at: 2026-05-19T00:00:00Z
review_path: .planning/phases/02-hook-engine/02-REVIEW.md
iteration: 2
findings_in_scope: 2
fixed: 2
skipped: 0
status: all_fixed
---

# Phase 2: Code Review Fix Report (Iteration 2)

**Fixed at:** 2026-05-19T00:00:00Z
**Source review:** .planning/phases/02-hook-engine/02-REVIEW.md
**Iteration:** 2

**Summary:**
- Findings in scope: 2 (2 Warnings; 0 Critical; 3 Info out of scope per `fix_scope: critical_warning`)
- Fixed: 2
- Skipped: 0

> A prior iteration-2 fix pass landed commits `980b13d` (WR-03R) and
> `0bb5c3c` (WR-01R `name` half). This run independently **re-verified**
> both with injection/negative tests and static reasoning, and **closed a
> residual WR-01R gap** the prior pass missed: the review + task explicitly
> scoped *"the `name` **and any other interpolated untrusted field**"*, but
> the analogous untrusted `mod` field was still interpolated raw into the
> per-binding throw message — that gap is fixed here in commit `4523f35`.

## Fixed Issues

### WR-03R: Check-17 forbidden-token scan runs on the RAW line, not the sanitized body

**Files modified:** `scripts/check-foundation.sh`
**Commit:** `980b13d` (prior iteration-2 pass) — **independently re-verified
correct & complete this run** (5 injection/negative cases below).
**Applied fix:** In the check-17 handler-body extractor `awk` block, the bare
`print` (which emitted the raw, unsanitized `$0`) was changed to `print c` —
emitting the SAME sanitized buffer the brace walk uses (double-quoted string
literals blanked, trailing `;` line comment stripped). The downstream
`printf '%s\n' "$body" | grep -qE "($forbidden)"` (line 381) now scans the
comment/string-stripped body, matching the documented WR-03 contract. An
inline note records that the closed false-PASS direction is preserved.

**Verification (5 cases — exact awk+grep logic from the fixed script, run
against temporary copies of `src/WinMouse.ahk`):**

- Baseline (clean current source): check-17 **PASS** (gate 20/20, exit 0).
- NEG-A — real `Sleep 100` statement injected into `PanicHandler` body
  (line 547, confirmed via diff): check-17 **FAIL** — safety-critical
  *false-PASS* direction STILL closed.
- NEG-B — `; never call Sleep here` (Sleep only in a **comment**) inside
  `PanicHandler` (line 547, confirmed via diff): check-17 **PASS** —
  false-FAIL eliminated (was a false FAIL before the WR-03R fix).
- NEG-C — `dummy := "do not Send anything"` (Send only in a **string
  literal**) inside `TriggerUpHandler`: check-17 **PASS** — string token
  no longer false-fails.
- NEG-D — real `Send "{Enter}"` statement inside `TriggerHandler`: check-17
  **FAIL** — a genuine forbidden statement still hard-fails.
- NEG-E — `; do not MsgBox from a hook thread` (MsgBox only in a comment)
  inside `TriggerHandler`: check-17 **PASS** — comment token no longer
  false-fails.

Both directions of the WR-03 contract are provably correct: comment/string-
only forbidden tokens no longer false-FAIL; a real `Sleep`/`Send`/`MsgBox`/...
statement inside any handler body still hard-FAILs.

### WR-01R: Per-binding diagnostic can throw when an interpolated untrusted field is a non-string JSON value

**Files modified:** `src/WinMouse.ahk`
**Commits:** `0bb5c3c` (prior pass — `name` field) + `4523f35` (this run —
`mod` field, the residual gap).
**Applied fix:**

- *`name` field (commit `0bb5c3c`, re-verified this run):* in
  `RegisterTriggers()` the guarded ternary was split into a raw fetch
  (`rawNm := (b is Map && b.Has("name")) ? b["name"] : "<unnamed>"`) plus a
  type-guarded display coercion (`nm := (rawNm is String || rawNm is Number)
  ? String(rawNm) : "(invalid name type)"`). A JSON array/object/number
  `name` (cJson → AHK Array/Map/Number) now yields a literal placeholder
  instead of forcing an object→string conversion that would throw
  `TypeError: No object to string conversion` while constructing the
  diagnostic. All consumers (439/442/446/458/460/469/471) concatenate only
  the safe `nm`, never `rawNm`.

- *`mod` field (commit `4523f35`, this run — closes the residual gap):* the
  validation throw `ValueError("binding '" nm "': mod must be ^ ! or + (got
  '" mod "')")` still interpolated the **raw** untrusted `mod`. A
  hand-edited JSON array/object/number `mod` makes `mod` an AHK
  Array/Map/Object; the `==` guard is throw-safe (AHK v2 object-vs-string is
  `false`, no conversion, no throw), but interpolating that object into the
  message would itself `TypeError` while the diagnostic is being **built** —
  the identical WR-01R failure class for the other interpolated untrusted
  field. Added a display-only coercion `modDisp := (mod is String || mod is
  Number) ? String(mod) : "(invalid mod type)"` and switched the throw to
  interpolate `modDisp`. The raw `mod` is still used for the throw-safe `==`
  comparison and for `HkPrefix(mod)` (unreachable with a non-`^/!/+` value
  because the throw fires first). `Cfg`/`b` is **not** mutated — only the
  local display copy is normalized (WR-02 corrupt-preserve stance, kept
  consistent).

**Net effect:** for **any** JSON value shape of **both** `name` and `mod`
(String/Number/Array/Map/Object/missing), the per-binding diagnostic is
always constructible and never throws while being built; the actionable
binding-identity text is preserved. WR-01R intent fully met for every
interpolated untrusted field.

**Verification:** Tier 1 re-read (fix present, surrounding code intact,
parens balanced 10/10 in the edited block). Static structural verification
via both gates (no AHK runtime on this Linux box — static verify only, per
hard constraint). Semantic walk-through over all JSON value shapes confirms
no throw-while-building path remains for either field. **Logic-class flag:**
this finding is untrusted-input-handling semantics verified by static
reasoning + the foundation gate (no AHK interpreter on the Linux box);
operator-facing diagnostic behavior for the array/object-typed `mod`/`name`
input shapes should be confirmed on-target during the human-needed Phase-2
SC pass (`docs/PHASE2-TEST-PROTOCOL.md`) — structurally and by AHK v2
semantics it is sound.

## Skipped Issues

None — both in-scope Warnings were fixed.

(IN-01, IN-02, IN-03 are Info findings, out of scope under
`fix_scope: critical_warning`; not attempted.)

---

## Constraint Confirmation (post-fix, all three commits applied)

- **Foundation gate:** `bash scripts/check-foundation.sh` → **exit 0, ALL
  20/20 PASS, 0 FAIL** (check 17 hook-discipline GREEN — proven by the 5
  injection cases; check 20 TRIG-04 up-edge guard GREEN). Re-confirmed
  after the `4523f35` commit. No regression to CR-01 (unconditional
  heartbeat bump), WR-02 (shape-probe + corrupt-preserve), WR-04
  (duplicate/collision detection), the up-edge guard, or the unconditional
  `InstallKeybdHook true, true` Watchdog re-arm.
- **Spike gate:** `bash scripts/check-spike.sh` → **exit 0**, ALL static
  checks PASS. Re-confirmed after the `4523f35` commit.
- **Phase-1 byte-freeze:** `md5(src/WinMouse.ahk lines 1–295)` =
  **`9268f2bf9db99dc28534cb4b6dc83a7d`** — unchanged (the WR-01R `mod` edit
  is at lines 443–459, well outside the frozen region).
- **No new `#Include`** (still exactly one — Phase-1 cJson at line 133).
- **`build.bat` untouched** (not in any iteration-2 fix diff).
- **Hook/up/panic handlers** remain forbidden-token-clean and open with
  `Critical -1` — check 17 still PASSes on the real source.
- No source files left uncommitted. Atomic `fix(02): ...` commits (normal
  git commit, no `--no-verify`), sequential on `master`:
  `980b13d` (WR-03R), `0bb5c3c` (WR-01R name), `4523f35` (WR-01R mod).

_Fixed: 2026-05-19T00:00:00Z_
_Fixer: Claude (gsd-code-fixer)_
_Iteration: 2_
