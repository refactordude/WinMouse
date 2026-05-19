---
phase: 01-foundation
verified: 2026-05-19T04:00:00Z
status: human_needed
score: 11/11 static must-haves verified; 5/5 roadmap success criteria statically met; behavioral SC-1/SC-3/SC-4/SC-5 operator-gated by design
overrides_applied: 0
human_verification:
  - test: "SC-1 (build + launch): On a Windows build box, run build.bat to produce WinMouse.exe (SC-1 build half). Transfer via browser download or USB so Mark-of-the-Web is intact. On the real Win10 Enterprise 2016 LTSB build-14393 target as a standard user (no admin), double-click WinMouse.exe. Follow docs/PHASE1-TEST-PROTOCOL.md steps Pre, Build, SC-1 in order. Record launch Y/N, dialog text, AppLocker Event ID 8004, AV quarantine, and confirm no installer or preinstalled runtime was required."
    expected: "WinMouse.exe launches as a standard user (no installer, no runtime, MotW intact or resolved via standard-user Unblock). The process runs without a startup error. No unrecoverable AppLocker/SmartScreen/AV block."
    why_human: "The exe cannot be built on Linux (no AHK toolchain, no Wine). The portable-launch property requires the physical Win10 1607 LTSB build-14393 target and a realistic transfer channel (browser download or USB) so Zone.Identifier ADS is present. No reproduction is possible on Linux."
  - test: "SC-3 (portable launch, 3 sub-steps): Place winmouse.config.json with a sentinel value beside the exe. Launch (a) from USB, (b) via a Windows shortcut whose 'Start in' differs from the exe folder, (c) via the Win+R Run dialog. Confirm the same sentinel config is read in all three channels. Follow docs/PHASE1-TEST-PROTOCOL.md steps SC-3a/b/c."
    expected: "The same sentinel-bearing config is read in all three launch channels — config resolves from the exe's own directory regardless of the launcher-controlled working directory."
    why_human: "The working-directory portability property (A_ScriptDir vs cwd) can only be verified by running the compiled exe under those launch conditions on the physical target. Static analysis confirms A_ScriptDir is used and A_WorkingDir is absent, but the OS behavior for a compiled exe must be confirmed in vivo."
  - test: "SC-4a (missing config lazy-write): With no winmouse.config.json beside the exe (including from read-only/USB media), launch WinMouse.exe. Confirm the tool starts cleanly with empty defaults AND no winmouse.config.json is created merely by launching. Follow docs/PHASE1-TEST-PROTOCOL.md step SC-4a."
    expected: "Clean start, empty in-memory defaults, no config file created by launch (lazy-write confirmed). Launch succeeds even from read-only/USB media."
    why_human: "Requires running the compiled exe and inspecting the filesystem state afterward on the physical target. On-target filesystem observation cannot be replicated on Linux."
  - test: "SC-4b (corrupt config preserve): Place a deliberately malformed winmouse.config.json beside the exe. Launch WinMouse.exe. Confirm: (i) a modal MsgBox surfaces the error, (ii) the bad file is RENAMED to winmouse.config.corrupt-<UTC timestamp>.json (original bytes preserved), (iii) the tool starts cleanly on empty defaults. Follow docs/PHASE1-TEST-PROTOCOL.md step SC-4b."
    expected: "Modal MsgBox with error text appears. Timestamped backup exists beside exe with original malformed bytes. Tool continues on empty defaults without crashing."
    why_human: "Requires running the compiled exe and observing MsgBox behavior and filesystem rename on the physical target."
  - test: "SC-5 (read-only loud fail — run once a save trigger exists in Phase 6): Place WinMouse.exe + config in a write-protected folder. Trigger a save. Confirm: a modal MsgBox names the path and reason; the live config is intact; the tool keeps running. Follow docs/PHASE1-TEST-PROTOCOL.md step SC-5. Note: the static gate (check-foundation.sh checks 8+9) already proves MoveFileExW/0x1 present and FileMove absent; this verifies the runtime behavior."
    expected: "Save fails with an explicit MsgBox naming path+reason. Live config untouched. Tool continues running (does not refuse to launch or crash on read-only location)."
    why_human: "Requires the physical target, a write-protected folder, and a save trigger (the save-triggering UI lands in Phase 6; static proof of the MoveFileExW/loud-fail path is in place now)."
---

# Phase 1: Foundation Verification Report

**Phase Goal:** Establish the substrate every later phase sits on — a reproducible single-command portable build, DPI awareness declared at process startup before any coordinate/window call, and a config store that resolves beside the `.exe` and survives crashes and bad files.
**Verified:** 2026-05-19T04:00:00Z
**Status:** human_needed
**Re-verification:** No — initial verification

---

## Verification Model

This phase follows the same bimodal model established in Phase 0 and explicitly designed into Phase 1 (documented in `01-VALIDATION.md`). The dev environment is Linux with no AutoHotkey toolchain and no Wine:

- **Statically verifiable in-repo** — source contract, build contract, library contract, and documentation contract are all grep-assertable on Linux. These are verified below via `bash scripts/check-foundation.sh` (all 11 checks PASS, exit 0) and `bash scripts/check-spike.sh` (all 10 checks PASS, exit 0 — Phase 0 regression guard).
- **Operator-verified on the Windows target (human_needed by design)** — SC-1 (build + launch), SC-3 (portable-launch portability across USB/shortcut/Run-dialog), SC-4 (missing config lazy-write; corrupt config preserve), and SC-5 (atomic write/read-only loud fail on real NTFS/FAT-USB) require the physical Win10 1607 LTSB target. Their absence from the in-repo evidence is NOT a gap — it is the hard-gate model the phase exists to enforce (documented in `docs/PHASE1-TEST-PROTOCOL.md` with a verbatim HARD GATE banner).

`status: human_needed` is the correct and expected outcome until the operator returns the filled RESULTS TEMPLATE from `docs/PHASE1-TEST-PROTOCOL.md`.

---

## Goal Achievement

### Observable Truths (Roadmap Success Criteria)

The roadmap defines 5 success criteria for Phase 1. SC-1, SC-3, SC-4, SC-5 are operator-verified by design; SC-2 (DPI) is fully statically verifiable against the source.

| # | Truth (Roadmap Success Criterion) | Status | Evidence |
|---|-----------------------------------|--------|----------|
| SC-1 | A one-command `build.bat` produces a single self-contained `.exe` (correct v2 base, no external dependency) that runs on the target with no installer and no preinstalled runtime | HUMAN NEEDED | `build.bat` statically verified: `AHK_HOME`, `AutoHotkey64` base, `/in src\WinMouse.ahk`, `/out WinMouse.exe`, `/compress 0`, both error guards, `PHASE1-TEST-PROTOCOL.md` reference. Static proof complete; behavioral launch on-target requires operator. |
| SC-2 | DPI awareness is set at process startup (using the API path confirmed in Phase 0) before any window or coordinate API is called | VERIFIED | `src/WinMouse.ahk` line 122: `DpiApis := ApplyBestDpiAwareness()` is the first executable statement (line 122 < first config reference line 147). Verbatim Phase 0 DPI block lifted (lines 64-122): `HasExport("user32.dll","SetProcessDpiAwarenessContext")` at line 84 < `HasExport("shcore.dll","SetProcessDpiAwareness")` at line 88 < `HasExport("user32.dll","SetProcessDPIAware")` at line 92 — correct fallback order. No static `Ahk2Exe-.*dpiAware` directive. `check-foundation.sh` checks 5+10 PASS. |
| SC-3 | The tool reads and writes its config file resolved from the executable's own directory (never the working directory), so bindings persist when launched from USB, a shortcut, or the Run dialog | HUMAN NEEDED | `CfgPath := A_ScriptDir "\winmouse.config.json"` at line 147. No `A_WorkingDir`/`A_InitialWorkingDir`/relative forms anywhere in the file. `check-foundation.sh` check 6 PASS. Static proof complete; runtime behavior across launch channels requires operator. |
| SC-4 | A missing config file starts the tool cleanly with empty defaults; a corrupt config file is preserved (not overwritten) and the tool starts cleanly with a surfaced error instead of crashing | HUMAN NEEDED | `LoadConfig`: `if !FileExist(path) return` (missing → no write). `try { FileRead + JSON.Load } catch as e { BackupCorrupt ... }`. `BackupCorrupt`: `MoveFileExW(path, "winmouse.config.corrupt-" A_NowUTC ".json", 0)` (flags 0 = no clobber) + modal `MsgBox`. `check-foundation.sh` check 7 PASS. Static proof complete; runtime MsgBox + rename behavior requires operator. |
| SC-5 | Config writes are atomic (temp file + rename) and a read-only config location fails with a clear message rather than silently losing bindings | HUMAN NEEDED | `SaveConfig`: temp under `A_ScriptDir` (same volume), `FileOpen(tmp,"w","UTF-8")` throws `OSError` before any destructive step on read-only → loud MsgBox naming path+reason + `return false`. Commit via `DllCall("MoveFileExW",...,"UInt",0x1)`. No `FileMove`, no `%TEMP%`/`A_Temp`. Short-write check (`written != StrLen(data)`) prevents silently truncated replace. `check-foundation.sh` checks 8+9 PASS. Static proof complete; runtime behavior on real NTFS/FAT-USB requires operator. |

**Static Score:** 1/1 statically verifiable roadmap SC (SC-2) verified.
**Operator-gated:** 4/4 behavioral SCs pending operator return (SC-1, SC-3, SC-4, SC-5).

---

### Must-Have Truths (from PLAN frontmatter — all 3 plans)

#### Plan 01-01 Must-Haves

| # | Truth | Status | Evidence |
|---|-------|--------|----------|
| 1 | A static contract gate (scripts/check-foundation.sh) runs on the Linux dev box and asserts the Foundation source contract by anchoring to executable AHK lines | VERIFIED | `bash scripts/check-foundation.sh` exits 0 with 11/11 PASS. `bash -n scripts/check-foundation.sh` syntax-valid. Banner: "not proof of on-target" + "human_needed" present. Gate anchors to executable AHK lines, not prose (ordered-probe technique from check-spike.sh). |
| 2 | lib/cJson.ahk is the self-contained 2.1.0 release/Dist single file (MCode base64), NOT the Src/ tree that #Includes MCL | VERIFIED | `grep -qF 'static version := "2.1.0' lib/cJson.ahk` PASS. `! grep -qiE '#Include[[:space:]].*MCL' lib/cJson.ahk` PASS. `grep -qF 'release tag 2.1.0' lib/cJson.ahk` PASS. `grep -qF '#Requires AutoHotkey v2.0' lib/cJson.ahk` PASS. 497 lines (provenance header + 29,633-byte upstream Dist asset). |
| 3 | An operator on-target test protocol exists with a fillable results template for the behavioral criteria (SC-1/SC-3/SC-4/SC-5) | VERIFIED | `docs/PHASE1-TEST-PROTOCOL.md` exists (333 lines). Contains: HARD GATE banner, `human_needed`, RESULTS TEMPLATE, SC-1/SC-3a-c/SC-4a-b/SC-5/A1 steps, `winmouse.config.corrupt-` scenario, "Start in" shortcut sub-step, read-only sub-step. All 8 acceptance greps from plan pass. |

#### Plan 01-02 Must-Haves

| # | Truth | Status | Evidence |
|---|-------|--------|----------|
| 4 | DPI awareness is set at process startup (verbatim Phase 0 ApplyBestDpiAwareness path) before any window/coordinate/config API | VERIFIED | Call site line 122 (`DpiApis := ApplyBestDpiAwareness()`) precedes first config reference line 147. Fallback order: Context(84) < Awareness(88) < DPIAware(92). First line `#Requires AutoHotkey v2.0`. Verbatim Phase 0 block confirmed (HasExport + SetProcessDPIAware). |
| 5 | The config path resolves from the executable's own directory via A_ScriptDir, never the working directory | VERIFIED | Line 147: `CfgPath := A_ScriptDir "\winmouse.config.json"`. `! grep -qiE 'A_WorkingDir|A_InitialWorkingDir'` PASS. No relative form used. |
| 6 | A missing config starts the tool cleanly with empty in-memory defaults and no file is created by merely launching (lazy-write) | VERIFIED (static) | `LoadConfig` line 182-183: `if !FileExist(path) return`. No `SaveConfig(` or `FileOpen(..."w"` call between `LoadConfig(CfgPath)` at line 160 and the marker at line 162. The startup region is 2 lines: `LoadConfig` call then immediately the marker — no save path reachable at startup. HUMAN NEEDED (runtime confirmation). |
| 7 | A corrupt/unreadable config is preserved (renamed to winmouse.config.corrupt-<A_NowUTC>.json), surfaced via a modal MsgBox, then the tool starts on empty defaults | VERIFIED (static) | `BackupCorrupt`: `bak := A_ScriptDir "\winmouse.config.corrupt-" A_NowUTC ".json"` (line 216). `MoveFileExW(..., 0)` (no REPLACE — pre-existing backup not clobbered). `MsgBox` with error text. `JSON.Load` in `try/catch`. No standalone `A_Now` in backup name. `check-foundation.sh` check 7 PASS. HUMAN NEEDED (runtime MsgBox confirmation). |
| 8 | build.bat is one command that emits a single self-contained WinMouse.exe from src/WinMouse.ahk on the AutoHotkey64 v2 base | VERIFIED (static) | Line 44: `"%AHK2EXE%" /in "src\WinMouse.ahk" /out "WinMouse.exe" /base "%BASE%" /compress 0`. `AHK_HOME` env var + documented default. Both guards (`if errorlevel 1` + `if not exist "WinMouse.exe"`). `PHASE1-TEST-PROTOCOL.md` reference. No `feasibility.ahk` reference. HUMAN NEEDED (actual build+launch). |

#### Plan 01-03 Must-Haves

| # | Truth | Status | Evidence |
|---|-------|--------|----------|
| 9 | A config save writes a temp file in the SAME directory as the config, then atomically replaces the live config via MoveFileExW with MOVEFILE_REPLACE_EXISTING (0x1) — never delete-then-move, never in-place truncate | VERIFIED (static) | `SaveConfig` line 250-251: `dir := A_ScriptDir`, `tmp := dir "\winmouse.config." A_NowUTC "." DllCall("GetCurrentProcessId","UInt") ".tmp"`. Commit line 287: `DllCall("MoveFileExW","WStr",tmp,"WStr",path,"UInt",0x1)`. `! grep -qF 'FileMove'` PASS. No `%TEMP%`/`A_Temp`. `check-foundation.sh` checks 8+9 PASS. |
| 10 | Saving to a read-only / unwritable location fails LOUDLY with a modal MsgBox naming the path and the reason; the live config is untouched; bindings are never silently lost | VERIFIED (static) | `FileOpen(tmp,"w","UTF-8")` in `try` — throws `OSError` before any destructive step. `catch` block: `if (IsSet(f)) try f.Close()`, MsgBox("...Your bindings were NOT saved.",...), `try FileDelete(tmp)`, `return false`. Live config untouched (no destructive step before failure). `check-foundation.sh` check 8 PASS. |
| 11 | AHK FileMove is NOT used on the config commit path (it is non-atomic delete-then-move — the exact SC-5 failure) | VERIFIED | `! grep -qF 'FileMove' src/WinMouse.ahk` PASS confirmed. Gate check 8 asserts absence. |

---

### Code Review Warnings Verified (WR-01/WR-02/WR-03)

Per `01-REVIEW.md` (iteration 1) and `01-REVIEW-FIX.md` (all_fixed), three Warning findings were raised and fixed. Verified against current `src/WinMouse.ahk`:

| Warning | Description | Status | Evidence |
|---------|-------------|--------|---------|
| WR-01 | Short-write check before atomic replace | RESOLVED | `written := f.Write(data)` captured; `if (written != StrLen(data)) throw OSError("short write: ...")` at line 265-267. Throw lands in the existing catch — MsgBox + temp cleanup + return false — before `MoveFileExW` commit. |
| WR-02 | Config envelope validation too weak | RESOLVED | `LoadConfig` line 200-203: `IsObject(data) && data.Has("version") && data.Has("bindings") && data["version"] == 1 && data["bindings"] is Array`. Non-array `bindings` or `version != 1` routes to `BackupCorrupt`. |
| WR-03 | Temp handle left open on write-exception path | RESOLVED | `catch` block line 277-278: `if (IsSet(f)) try f.Close()` before `try FileDelete(tmp)`. `IsSet(f)` guards when `FileOpen` itself threw. |

---

### Required Artifacts

| Artifact | Expected | Lines | Status | Details |
|----------|----------|-------|--------|---------|
| `lib/cJson.ahk` | cJson v2 2.1.0 Dist single-file, MCode base64, no MCL #Include | 497 | VERIFIED | Exists; provenance header + 29,633-byte upstream asset. `static version := "2.1.0` present. `#Requires AutoHotkey v2.0` present. No MCL `#Include`. `release tag 2.1.0` provenance comment. |
| `scripts/check-foundation.sh` | Static contract gate, 11 checks, Phase 0 banner pattern | 242 | VERIFIED | Exists; executable; `bash -n` valid; all 11 checks PASS on `bash scripts/check-foundation.sh` (exit 0); "not proof of on-target" + "human_needed" banner; "no EXPECTED-RED checks remaining" summary. |
| `docs/PHASE1-TEST-PROTOCOL.md` | Operator on-target protocol + fillable RESULTS TEMPLATE | 333 | VERIFIED | Exists; HARD GATE banner; RESULTS TEMPLATE with SC-1/SC-3a-c/SC-4a-b/SC-5/A1 rows; "Start in" sub-step; read-only sub-step; `winmouse.config.corrupt-` scenario; `human_needed` discipline reminder. |
| `src/WinMouse.ahk` | Foundation bootstrap: DPI-first, exe-dir config, lazy load + corrupt-preserve + atomic save | 295 | VERIFIED | Exists; `#Requires AutoHotkey v2.0` first line; verbatim Phase 0 DPI block; `#Include %A_ScriptDir%\..\lib\cJson.ahk`; `A_ScriptDir`-anchored `CfgPath`; lazy `LoadConfig`; `BackupCorrupt` (A_NowUTC + MoveFileExW flags 0); full atomic `SaveConfig` (MoveFileExW 0x1 + short-write check + read-only loud-fail); marker; no static dpiAware directive. |
| `build.bat` | One-command portable build emitting WinMouse.exe | 67 | VERIFIED | Exists; `AHK_HOME` env + default; `AutoHotkey64` base; `/in "src\WinMouse.ahk" /out "WinMouse.exe"` `/compress 0`; both error guards; `PHASE1-TEST-PROTOCOL.md` reference; no `feasibility.ahk`. |

---

### Key Link Verification

| From | To | Via | Status | Details |
|------|----|-----|--------|---------|
| `scripts/check-foundation.sh` | `lib/cJson.ahk` | `grep -qF 'cJson.ahk'` + `grep 'static version := "2.1.0'` + no MCL `#Include` | WIRED | check-foundation.sh check 1 asserts cJson 2.1.0 Dist and MCL-absence on every run. |
| `scripts/check-foundation.sh` | `src/WinMouse.ahk` | 9 grep assertions (checks 4-11) for DPI, A_ScriptDir, corrupt, MoveFileExW, etc. | WIRED | check-foundation.sh checks 4-11 all PASS against current src/WinMouse.ahk. |
| `src/WinMouse.ahk` | `lib/cJson.ahk` | `#Include %A_ScriptDir%\..\lib\cJson.ahk` compile-time directive | WIRED | Line 133: `#Include %A_ScriptDir%\..\lib\cJson.ahk`. `grep -qE '#Include[[:space:]].*cJson\.ahk'` PASS. |
| `src/WinMouse.ahk` | `winmouse.config.json beside the exe` | `CfgPath := A_ScriptDir "\winmouse.config.json"` | WIRED | Line 147: `CfgPath := A_ScriptDir "\winmouse.config.json"`. No `A_WorkingDir` present. |
| `src/WinMouse.ahk SaveConfig` | `winmouse.config.json (atomic replace)` | `DllCall("MoveFileExW", "WStr", tmp, "WStr", path, "UInt", 0x1)` | WIRED | Line 287: explicit `MoveFileExW` with `0x1` (REPLACE_EXISTING). `FileMove` absent. |
| `src/WinMouse.ahk SaveConfig temp file` | `A_ScriptDir (same volume as config)` | `dir := A_ScriptDir` then `tmp := dir "\winmouse.config.<utc>.<pid>.tmp"` | WIRED | Lines 250-251: `dir := A_ScriptDir`, `tmp := dir "\winmouse.config." A_NowUTC "." DllCall(...) ".tmp"`. No `%TEMP%`/`A_Temp`. |
| `build.bat` | `WinMouse.exe` | `Ahk2Exe /in src\WinMouse.ahk /out WinMouse.exe /base AutoHotkey64` | WIRED | Line 44: `"%AHK2EXE%" /in "src\WinMouse.ahk" /out "WinMouse.exe" /base "%BASE%" /compress 0`. |
| `docs/PHASE1-TEST-PROTOCOL.md` | Operator on-target verification | HARD GATE banner + fillable RESULTS TEMPLATE | WIRED | Protocol exists with 5 test sections (SC-1/SC-3/SC-4a/SC-4b/SC-5) and fillable template that feeds back into Phase 1 findings. |

---

### Data-Flow Trace (Level 4)

Not applicable: Phase 1 produces no components that render dynamic data from a live source to a user-visible surface. `src/WinMouse.ahk` loads config into the global `Cfg` object (`LoadConfig`), writes it atomically (`SaveConfig`), and defines extension hooks for later phases. No GUI, no tray icon, no display pipeline exists yet (those land in Phase 6). The data-flow is: filesystem → `Cfg` (read) and `Cfg` → filesystem (write) — both paths are verified structurally above (Level 2 + Level 3).

---

### Behavioral Spot-Checks

| Behavior | Command | Result | Status |
|----------|---------|--------|--------|
| check-foundation.sh exits 0, all 11 checks PASS | `bash scripts/check-foundation.sh` | All 11 PASS, exit 0 | PASS |
| check-spike.sh exits 0, all 10 checks PASS (Phase 0 regression guard) | `bash scripts/check-spike.sh` | All 10 PASS, exit 0 | PASS |
| check-foundation.sh syntax valid | `bash -n scripts/check-foundation.sh` | exit 0 | PASS |
| lib/cJson.ahk >= 80 lines (min_lines per plan) | `wc -l lib/cJson.ahk` | 497 lines | PASS |
| scripts/check-foundation.sh >= 80 lines (min_lines per plan) | `wc -l scripts/check-foundation.sh` | 242 lines | PASS |
| docs/PHASE1-TEST-PROTOCOL.md >= 60 lines (min_lines per plan) | `wc -l docs/PHASE1-TEST-PROTOCOL.md` | 333 lines | PASS |
| src/WinMouse.ahk >= 90 lines (min_lines per plan) | `wc -l src/WinMouse.ahk` | 295 lines | PASS |
| DPI call site precedes config reference | `grep -n 'ApplyBestDpiAwareness()'` (call site line 122) vs `grep -n 'winmouse.config.json'` (line 147) | 122 < 147 | PASS |
| DPI fallback order: Context(84) < Awareness(88) < DPIAware(92) | `grep -n 'HasExport'` | 84 < 88 < 92 | PASS |
| No FileMove in src/WinMouse.ahk | `! grep -qF 'FileMove' src/WinMouse.ahk` | no match | PASS |
| No %TEMP%/A_Temp in src/WinMouse.ahk | `! grep -qiE 'A_Temp|%TEMP%|EnvGet\("TEMP"\)'` | no match | PASS |
| SaveConfig stub replaced | `! grep -qF 'SaveConfig not implemented'` | no match | PASS |
| WR-01 short-write check present | `grep -qF 'written != StrLen(data)'` | PASS | PASS |
| WR-02 envelope validation present | `grep -qF 'data["version"] == 1' && grep -qF 'data["bindings"] is Array'` | both PASS | PASS |
| WR-03 IsSet(f) handle-close guard | `grep -qF 'IsSet(f)'` | PASS | PASS |
| SC-1 build+launch on real Win10 1607 LTSB | Requires physical Win10 1607 LTSB target | Not runnable on Linux | SKIP (human_needed) |
| SC-3 portable launch (USB/shortcut/Run dialog) | Requires physical target + compiled exe | Not runnable on Linux | SKIP (human_needed) |
| SC-4 missing + corrupt config behavior | Requires physical target + compiled exe | Not runnable on Linux | SKIP (human_needed) |
| SC-5 atomic write + read-only loud fail | Requires physical target + compiled exe + write-protected folder | Not runnable on Linux | SKIP (human_needed) |

---

### Requirements Coverage

| Requirement | Source Plans | Description | Status | Evidence |
|-------------|-------------|-------------|--------|---------|
| PKG-02 | 01-01-PLAN.md, 01-02-PLAN.md, 01-03-PLAN.md | Tool stores bindings in a sidecar config file beside the `.exe` and reloads them on startup | PARTIALLY SATISFIED — static evidence complete; behavioral confirmation pending operator | `CfgPath := A_ScriptDir "\winmouse.config.json"` + `LoadConfig(CfgPath)` at startup; cJson vendored for parse/serialize; `SaveConfig` atomic write implemented. Static proof: A_ScriptDir-anchored config, lazy load, cJson 2.1.0 Dist. Behavioral round-trip from USB/shortcut/Run-dialog is SC-3, operator-gated. |
| PKG-03 | 01-01-PLAN.md, 01-02-PLAN.md, 01-03-PLAN.md | Tool handles a missing or corrupt config file gracefully (starts cleanly instead of crashing) | PARTIALLY SATISFIED — static evidence complete; behavioral confirmation pending operator | `LoadConfig`: `if !FileExist(path) return` (missing → no write). `try/catch` routes parse/read failure to `BackupCorrupt` (MoveFileExW rename + MsgBox + empty start). Envelope validation: `version==1 && bindings is Array`. Behavioral MsgBox + rename on-target is SC-4, operator-gated. |

No orphaned requirements: REQUIREMENTS.md maps only PKG-02 and PKG-03 to Phase 1. All three plans declare `requirements: [PKG-02, PKG-03]`. Traceability is consistent.

---

### Anti-Patterns Found

| File | Pattern | Severity | Assessment |
|------|---------|----------|------------|
| `docs/PHASE1-TEST-PROTOCOL.md` | Fill-in `____` placeholders; `[ ] yes/no` checkboxes | INFO | Intentional and plan-mandated — these are the designed operator-fill-in slots for the RESULTS TEMPLATE. Not stubs. A pre-filled result would defeat the hard-gate intent (same as Phase 0 FINDINGS.md skeleton). |
| `src/WinMouse.ahk` | `; ─── later phases hook in below this line ───` marker, nothing below it | INFO | Intentional design — the marker is the extension point for Phases 2-6. The blank region is the defined hook site, not a placeholder for missing Phase 1 content. All Phase 1 functions are above it. |

No blockers. No warnings. No TODO/FIXME/placeholder patterns. No `return null`/`return {}`/`return []` stub patterns. No `SaveConfig not implemented` stub (replaced). No hardcoded empty data flowing to any rendering surface.

---

### Human Verification Required

Phase 1 behavioral verification stays `human_needed` until all 5 items below are completed and the filled RESULTS TEMPLATE is transcribed into the Phase 1 findings. The protocol is `docs/PHASE1-TEST-PROTOCOL.md`.

#### 1. SC-1 — Build the Exe + Launch as Standard User

**Test:** On a Windows build box, install AutoHotkey v2.0.26, run `build.bat` in the repo root, confirm a single `WinMouse.exe` is emitted. Transfer to the Win10 Enterprise 2016 LTSB build-14393 target via browser download or USB (so Mark-of-the-Web / Zone.Identifier ADS is intact). As a standard user (no admin), double-click `WinMouse.exe`. Follow `docs/PHASE1-TEST-PROTOCOL.md` steps Pre, Build, SC-1.

**Expected:** exe launches as a standard user with no installer and no pre-installed runtime. No unrecoverable AppLocker/SmartScreen/AV block. Any SmartScreen prompt resolved via standard-user Unblock or "Run anyway."

**Why human:** The exe cannot be built on Linux (no AHK toolchain, no Wine). Portable launch under corporate policy requires the physical Win10 1607 LTSB build-14393 machine with a standard-user account and the realistic MotW-bearing transfer channel.

---

#### 2. SC-3 — Config Resolves from Exe Dir Across 3 Launch Channels

**Test:** Place `winmouse.config.json` with a sentinel value beside the exe. Follow `docs/PHASE1-TEST-PROTOCOL.md` steps SC-3a (USB launch), SC-3b (shortcut whose "Start in" differs from exe folder), SC-3c (Win+R Run dialog). Confirm the same sentinel config is read in all three channels.

**Expected:** The sentinel-bearing config is read in all three launch channels — the exe finds the config beside itself regardless of the launcher-controlled working directory.

**Why human:** The `A_ScriptDir`-vs-cwd portability property requires running the compiled exe under each launch condition on the physical target. Static analysis confirms the code path but the OS-level behavior in a compiled Ahk2Exe binary must be confirmed in vivo.

---

#### 3. SC-4a — Missing Config Starts Cleanly, No File Created (Lazy-Write)

**Test:** With no `winmouse.config.json` beside the exe (including from read-only/USB media), launch `WinMouse.exe`. Check: (i) clean start, empty defaults; (ii) no `winmouse.config.json` created by launch alone. Follow `docs/PHASE1-TEST-PROTOCOL.md` step SC-4a.

**Expected:** Clean start with empty in-memory defaults. No config file created. Launch succeeds even from read-only/USB media (lazy-write confirmed).

**Why human:** Requires running the compiled exe and inspecting the filesystem state afterward on the physical target. Filesystem observation cannot be replicated on Linux.

---

#### 4. SC-4b — Corrupt Config Preserved, MsgBox Surfaced, Clean Empty Start

**Test:** Place a deliberately malformed `winmouse.config.json` (e.g. truncated JSON) beside the exe. Launch `WinMouse.exe`. Confirm: (i) a modal MsgBox surfaces the error; (ii) bad file renamed to `winmouse.config.corrupt-<UTC timestamp>.json` beside it (original bytes preserved); (iii) tool starts cleanly on empty defaults. Follow `docs/PHASE1-TEST-PROTOCOL.md` step SC-4b.

**Expected:** All three confirmations. Timestamped backup contains original malformed bytes. Tool continues on empty defaults without crashing.

**Why human:** Requires running the compiled exe and observing MsgBox text + rename result on the physical target. Cannot replicate on Linux.

---

#### 5. SC-5 — Read-Only Location Fails Loudly, No Silent Data Loss (Once Phase 6 Save Trigger Exists)

**Test:** Place `WinMouse.exe` + a valid `winmouse.config.json` in a write-protected folder (or write-protected USB). Trigger a save (available in Phase 6). Confirm: a modal MsgBox names the path and reason; live config intact; tool keeps running. Follow `docs/PHASE1-TEST-PROTOCOL.md` step SC-5. Note: static gate already proves `MoveFileExW`/`0x1` present and `FileMove` absent (check-foundation.sh checks 8+9).

**Expected:** Explicit MsgBox with path+reason text. Live config untouched. Tool continues running (does not refuse to launch on a read-only location — read-only operation is allowed).

**Why human:** Requires the physical target, a write-protected folder, and a save trigger. The save-triggering UI lands in Phase 6; the static proof of the `MoveFileExW`/loud-fail path is in place now.

---

### Gaps Summary

No gaps. All statically verifiable must-haves pass (11/11 gate checks, all PLAN artifact greps, all key-link checks, all code-review warning fixes). The phase's static contract is fully and correctly met.

The 5 human-verification items (SC-1, SC-3, SC-4a, SC-4b, SC-5) are pending operator verification by the design of this phase's bimodal validation model — they are not failures, they are the hard gate this phase exists to enforce. The `docs/PHASE1-TEST-PROTOCOL.md` protocol with its fillable RESULTS TEMPLATE is the mechanism for collecting and returning those results.

The correct next action is: a human operator follows `docs/PHASE1-TEST-PROTOCOL.md` on the real Win10 Enterprise 2016 LTSB build-14393 target and returns the filled RESULTS TEMPLATE. Once transcribed into Phase 1 findings and all rows pass, Phase 1 behavioral verification clears and Phase 2 (Hook Engine) may begin.

---

_Verified: 2026-05-19T04:00:00Z_
_Verifier: Claude (gsd-verifier)_
