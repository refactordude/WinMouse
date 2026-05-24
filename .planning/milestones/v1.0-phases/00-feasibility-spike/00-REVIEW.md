---
phase: 00-feasibility-spike
reviewed: 2026-05-18T00:00:00Z
depth: standard
iteration: 2
files_reviewed: 6
files_reviewed_list:
  - src/spike/feasibility.ahk
  - build.bat
  - scripts/check-spike.sh
  - docs/PHASE0-TEST-PROTOCOL.md
  - docs/PHASE0-FINDINGS.md
  - .gitignore
findings:
  critical: 0
  warning: 0
  info: 5
  total: 5
status: issues_found
---

# Phase 0: Code Review Report (Iteration 2 — post WR-01 / WR-02 fix verification)

**Reviewed:** 2026-05-18
**Depth:** standard
**Files Reviewed:** 6
**Status:** issues_found (Info only — no Critical, no Warning)

## Summary

Iteration-2 re-review after the two iteration-1 Warnings were fixed: WR-01 in
`src/spike/feasibility.ahk` (commit bc16cc4) and WR-02 in `build.bat` (commit
ab5061a). Verified statically against the documented Win32 / AHK v2 / batch
contract in `00-RESEARCH.md` and `00-CONTEXT.md` — no AHK toolchain or Wine on
this Linux box, which is the intended review model (the `.exe` is
operator-verified on the real Win10 1607 LTSB target).

**Both fixes are correct and introduce NO new Critical or Warning regressions.**

**WR-01 RESOLVED** (`feasibility.ahk:94-107`). The single
`if (user32Avail && DllCall("SetProcessDPIAware"))` is now split into a nested
`if (user32Avail) { if (DllCall("SetProcessDPIAware", "Int")) { ... } ... }`
with an outer `else`-equivalent fall-through, producing three distinct outcomes:
- success → `"SetProcessDPIAware (user32, system-DPI-aware)"`, returns Map with `user32:1`;
- export present but call returned 0 → `"FAILED -- SetProcessDPIAware present but call returned 0 (... GetLastError=<n>)"`, returns Map with `user32:1`;
- export ABSENT → `"FAILED -- SetProcessDPIAware export ABSENT (unexpected on Vista+)"`, returns Map with `user32:0`.

Validation against the contract:
- `A_LastError` (line 99) is the correct AHK v2 idiom — the built-in is
  populated from `GetLastError()` immediately after every `DllCall` returns, and
  there is **no intervening `DllCall`** between the failed call (line 95) and the
  read (line 99) that could clobber it. This is strictly better than the
  iteration-1 fix sketch which suggested a second `DllCall("GetLastError")`
  (that would itself observe/reset a stale thread error); the inline comment
  (lines 90-93) documents exactly this reasoning. Correct.
- Explicit `"Int"` return type (line 95) correctly types
  `BOOL SetProcessDPIAware(void)`; nonzero = success; the `if(...)` truthiness
  test is correct and matches the `RtlGetVersion` explicit-type style.
- Line-continuation string concat (lines 100-102, each continuation line
  beginning with the `.` operator after whitespace) is well-formed AHK v2;
  parentheses inside the message are string-literal characters, not code —
  paren/brace balance is correct.
- Every path through `ApplyBestDpiAwareness()` returns a Map (lines 97, 103,
  107) — no fall-off-the-end path, no unreachable code.
- The DPI fallback-probe order is **preserved unchanged**: `ctxAvail`
  (user32 `SetProcessDpiAwarenessContext`, line 73) → `shcoreAvail` (shcore
  `SetProcessDpiAwareness`, line 77) → `user32Avail` (user32
  `SetProcessDPIAware`, line 81). Still matches CONTEXT.md / RESEARCH.md and
  `check-spike.sh` check 2. All three Map returns still carry
  `ctxAvail`/`shcoreAvail` so the report shows all three APIs.

**WR-02 RESOLVED** (`build.bat:38-61`). `build.bat` now:
- pre-deletes a stale artifact, guarded: `if exist "WinMouse-spike.exe" del /q
  "WinMouse-spike.exe"` (line 38) — never errors when the file is absent;
- after a zero-exit Ahk2Exe run, asserts `if not exist "WinMouse-spike.exe"`
  (lines 43-49) with a distinct "returned 0 but no exe / check v1-vs-v2 layout"
  diagnostic and its own `exit /b 1`.

Control-flow validation:
- The success path ends at `exit /b 0` (line 55), which terminates the batch
  script **before** the `:failed` label (line 57). There is **no fallthrough**
  into `:failed` on success — the only entry to `:failed` is the explicit
  `goto :failed` on line 42 (`if errorlevel 1`).
- `if errorlevel 1` (line 42, true for exit code ≥ 1) correctly precedes the
  existence assertion, giving a clean two-tier diagnostic: nonzero exit →
  `:failed` (AHK_HOME path hint); zero exit but no artifact → the line 44-48
  block (v1-vs-v2 layout hint). The shared `:failed` label is reached only from
  line 42; the `if not exist` block intentionally does NOT share `:failed`
  because its failure cause and message differ — this is sound, not a defect.
- `exit /b 0` / `exit /b 1` exit the batch script with the right errorlevel for
  an operator- or CI-invoked build. `@echo off` unchanged.

The other four files are unchanged in substance and remain contract-consistent.
`check-spike.sh` checks 8/9/10 are intentionally RED until Plan 02 (the script
documents this itself, lines 107-126/136-138) — not a defect. The verbatim UIPI
message is still byte-identical across `check-spike.sh`,
`PHASE0-TEST-PROTOCOL.md`, and `PHASE0-FINDINGS.md`. `.gitignore` unchanged.

> Per the documented Linux/Windows split, "exe not built/tested here", "no
> automated AHK tests", and "behavioral SC-1/SC-2 unverified" are the intended
> model and are **not** reported as defects.

## Info

The 5 Info items below were intentionally out of the WR-01/WR-02 fix scope and
legitimately remain open. They carry forward iteration 1's Info findings
(re-reported at the same Info severity, IDs preserved/renumbered for
continuity). None is a bug or security risk; all are minor
maintainability/clarity suggestions safe to defer past the Phase 0 gate.

### IN-01: `check-spike.sh` Check 6 anchors the 5-point assertion to a comment phrase, not to executable structure

**File:** `scripts/check-spike.sh:88-94`
**Issue:** Check 6 passes if `dx <= 1 && dy <= 1` appears AND a prose phrase
(`5[ -]point` / `4 corners + center`) appears. Check 2 was deliberately anchored
to the executable `HasExport(...)` probe lines (the script itself explains why
at lines 49-52), but Check 6 is not given the same rigor: the
`points := [ ... ]` array (`feasibility.ahk:191-197`) could be trimmed to 3
points, or the `for pt in points` loop altered, and the gate would still pass as
long as the comment still says "5 test points … center" and the
`dx <= 1 && dy <= 1` literal survives. Low impact (the operator's 5-row results
table is the real proof) but the gate is weaker than it presents. Carries
forward iteration-1 IN-01.
**Fix:** Add a structural anchor counting the literal array entries (e.g. assert
the `points := [` region contains ≥5 `[..., ...]` rows, or grep the five
comment tags `top-left`/`top-right`/`bottom-left`/`bottom-right`/`center`
anchored to the array region) — mirroring the Check-2 rationale.

### IN-02: `check-spike.sh` Check 4 regex requires single-line `CoordMode "Mouse","Screen"`; a valid AHK v2 call-syntax variant would false-FAIL

**File:** `scripts/check-spike.sh:75`
**Issue:** `grep -qE 'CoordMode[[:space:]]+"Mouse"[[:space:]]*,[[:space:]]*"Screen"'`
matches the current source (`feasibility.ahk:165`) but is brittle: AHK v2 also
accepts the function-call form `CoordMode("Mouse","Screen")`. A future refactor
to the equally-correct call syntax would flip this check to FAIL despite
identical behavior, blocking the gate on a non-defect. Not a current bug — a
maintenance trap. Carries forward iteration-1 IN-02.
**Fix:** Loosen to tolerate the optional `(`, e.g.
`grep -qE 'CoordMode\(?[[:space:]]*"Mouse"[[:space:]]*,[[:space:]]*"Screen"'`.

### IN-03: Cursor is not restored if any `RoundTripPoint` throws mid-loop

**File:** `src/spike/feasibility.ahk:199-214`
**Issue:** `origin` is captured at line 199 and the cursor restored at line 214
(`MouseMove origin.x, origin.y, 0`). If a `MouseMove`/`GetCursorPos` inside the
`for pt in points` loop throws (unlikely under normal desktop conditions, but a
hostile/odd target could), the restore is skipped and the operator's cursor is
left at a screen edge. Impact is cosmetic — the script `ExitApp`s right after
the MsgBox; this is a one-shot spike. Additionally, if the initial
`GetCursorPos` failed, `origin` would hold the zero-initialized buffer (0,0) and
the restore would park the cursor at top-left. Info, not Warning: no
SC-1/SC-2 correctness impact. Carries forward iteration-1 IN-03.
**Fix:** Wrap the loop in `try { ... } finally { MouseMove origin.x, origin.y, 0 }`,
and/or check the `GetCursorPos` return in `GetCursor()` and skip the courtesy
restore if the origin read was unreliable.

### IN-04: `GetTrueBuild()` returns `maj.min.bld` while `GetRegBuild()` returns a bare build number — asymmetric formats

**File:** `src/spike/feasibility.ahk:123-142`
**Issue:** `GetTrueBuild()` returns `"10.0.14393"` (major.minor.build) whereas
`GetRegBuild()` returns just `"14393"` (registry `CurrentBuild` is the bare
build). The MsgBox labels each line (lines 248-250) and the protocol's results
template captures them as separate fields, so this is not a functional defect —
but the differing formats invite a future maintainer to "normalize" them
incorrectly, or an operator to record `10.0.14393` where `14393` is expected.
Carries forward iteration-1 IN-04.
**Fix:** Add a comment at `GetRegBuild()` clarifying it intentionally returns the
bare `CurrentBuild` (no `10.0.` prefix) to mirror what `winver`/Settings show,
complementing `GetTrueBuild()`'s normalized triplet.

### IN-05: `.gitignore` has a redundant explicit `WinMouse-spike.exe` entry already covered by `*.exe`

**File:** `.gitignore:4-5`
**Issue:** Line 4 (`WinMouse-spike.exe`) is fully subsumed by line 5 (`*.exe`).
Harmless and arguably intentional as self-documentation (the comment above
explains the artifact model), so this is purely informational, not a defect.
Carries forward iteration-1 IN-05.
**Fix:** Optional — keep as documented intent, or drop line 4 and rely on
`*.exe` plus the existing comment. No action required for correctness.

---

_Reviewed: 2026-05-18_
_Reviewer: Claude (gsd-code-reviewer)_
_Depth: standard (iteration 2 — WR-01/WR-02 fix verification)_
