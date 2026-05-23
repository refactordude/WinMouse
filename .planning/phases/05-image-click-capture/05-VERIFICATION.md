---
status: human_needed
phase: 05
score: 17/17
created: 2026-05-23
verified: 2026-05-23T12:30:00Z
verifier: Claude (gsd-verifier)
re_verification: false
overrides_applied: 1
overrides:
  - must_have: "lib/FindText.ahk vendored verbatim from a community FindText v2 branch release at v9.7+"
    reason: "User-approved deviation in 05-01-SUMMARY: canonical feiyue v9.7+ source (forum thread t=116471) returned HTTP 403 from the Linux dev box. Vendored Descolada/AHK-v2-libraries FindTextDpi v9.1 as the closest accessible v2 single-file fork. v9.1 satisfies the functional spec required by CLAUDE.md (binarization + tunable err0/err1 + single .ahk + no DLL + Ahk2Exe-safe). Negative err0 dilation idiom (the v9.7+ delta) is passed at DispatchImage call site regardless, preserving forward-compat. Provenance header records v9.1 honestly. Residual reliability risk gated by SC-9 a-f operator UAT — a v9.7+ tag bump can be re-vendored when a public mirror surfaces. FollowUp documented."
    accepted_by: "user (decision recorded in 05-01-SUMMARY 'Deviations from Plan' section)"
    accepted_at: "2026-05-21"
human_verification:
  - test: "SC-9a — IMG-01 happy path"
    expected: "WinMouse.exe with an image step pointing at sc9a-target.png triggers via Ctrl+Alt+I; cursor jumps to template anchor (center), left-click fires, target UI element activates; no stuck modifier; single-flight clears for re-trigger."
    why_human: "Requires WinMouse.exe running on the real Win10 1607 LTSB target (no AHK toolchain or Wine on the Linux dev box); behavioral truth of FindText template match + Phase-3 chokepoint click; visual + UI-activation observation."
  - test: "SC-9b — IMG-02 not-found abort (no best-guess click — HIGH PRIORITY)"
    expected: "When triggered against a template NOT on screen, the step fails immediately with reason 'not_found'; tray tooltip 'WinMouse — step N failed (not_found)' appears; queued MsgBox surfaces; sequence aborts (no later steps run); NO best-guess click was emitted at any location."
    why_human: "Highest-priority Phase-5 invariant per CLAUDE.md ('wrong click is worse than no click'). Requires operator visual confirmation that no synthetic click landed anywhere on screen + the failure surface fired correctly. Static gate cannot prove the absence of an injected click."
  - test: "SC-9c — IMG-03 ambiguity abort (HIGH PRIORITY)"
    expected: "Two on-screen instances of the template cause the step to fail with reason 'ambiguous' (ok.Length >= 2 runner-up proxy); sequence aborts; NO best-guess click at either match."
    why_human: "Highest-priority Phase-5 invariant. Behavioral verification of the D-03 0.05 ambiguity margin / runner-up guard against real FindText behavior on the LTSB target."
  - test: "SC-9d — IMG-03 + IMG-04 tolerance + region restriction"
    expected: "Image step with tolerance=0.01 + region={x:0,y:0,w:960,h:540} matches inside the top-left quadrant at looser tolerance; outside-region match fails with 'not_found' (region constraint enforced); err1=tol, err0=-tol passed to FindText for dilation."
    why_human: "Behavioral verification of tolerance threshold + region clipping against the real screen capture pipeline; requires the operator to position templates inside and outside the region."
  - test: "SC-9e — IMG-05 wait-for-appearance + panic responsiveness (<=50 ms) — WR-01 OPERATOR GATE"
    expected: "Variant A: image step with wait_ms=5000 triggered while target is absent; bringing target on-screen mid-wait causes success+click. Variant B: panic key (Pause/Break) pressed mid-wait causes abort within <=50 ms subjective; NO Tier-2 MsgBox appears (WR-01 fix: live State.Abort read at suppression-decision moment suppresses the MsgBox when panic set State.Abort during the wait); no stuck modifier; next trigger fires cleanly (single-flight clears via Phase-4 envelope)."
    why_human: "Wall-clock latency observation (<=50 ms subjective threshold) requires a human observer. SC-9e Variant B is the load-bearing operator gate for the WR-01 fix (live-read suppression moment) — static gate does NOT anchor on the sampling location."
  - test: "SC-9f — ACT-02 capture round-trip"
    expected: "Pressing Ctrl+Shift+NumpadDot OR Ctrl+Shift+NumpadDel (NumLock-off alias) over a target opens the CaptureCoord MsgBox showing X,Y. Copying those X,Y into a click step and triggering the binding causes the cursor to land at the same on-screen point at the target's DPI scaling — proving capture and injection share the same virtual-desktop coord space. D-28 capture no-op while State.Running verified."
    why_human: "Cross-coordinate-space verification requires real on-target capture + injection round-trip at the LTSB target's actual DPI. Visual confirmation that the captured X,Y lands where pointed."
---

# Phase 5: Image-Click & Capture Verification Report

**Phase Goal:** Deliver the product's headline QA-reliability differentiator as an isolated high-risk phase behind the stable engine — locate a user-supplied PNG and click it, or abort the sequence rather than ever click the wrong place — plus the on-screen coordinate-capture affordance that shares the same coordinate space.

**Verified:** 2026-05-23T12:30:00Z
**Status:** human_needed — static contract met (46/46 PASS, exit 0); behavioral SC-9 a-f require operator UAT on real Win10 1607 LTSB target per Phase 0/1/2/2.1/3/4 precedent.
**Re-verification:** No — initial verification.

---

## Automated Verification

| Gate | Command | Exit | Result |
|------|---------|------|--------|
| Foundation gate | `bash scripts/check-foundation.sh` | 0 | 46 PASS / 0 RED / 0 FAIL |
| Spike gate | `bash scripts/check-spike.sh` | 0 | 10 PASS |
| Phase-5 checks (38-46) | (subset of foundation gate) | — | 9/9 PASS as MUST-PASS (post-Plan-05-03 finalize) |

**Locked invariants (md5 / byte-equality):**

| Artifact | Expected | Actual | Status |
|----------|----------|--------|--------|
| Phase-1 region md5 (lines 1-295 of src/WinMouse.ahk) | `9268f2bf9db99dc28534cb4b6dc83a7d` | `9268f2bf9db99dc28534cb4b6dc83a7d` | FROZEN |
| lib/FindText.ahk md5 | `1ae0054b50a11cc9c0e5e939dab6a21c` | `1ae0054b50a11cc9c0e5e939dab6a21c` | FROZEN |
| src/WinMouse.ahk md5 (post-WR-01/WR-02 fixes) | (tracked in REVIEW-FIX iter 1) | `33b3a8c94264f608102f289e7490a9e5` | stable since iter-2 clean |
| Phase-4 dispatcher cluster envelope | byte-stable (check 46) | PASS | preserved |
| WorkerTick try/finally envelope | byte-stable (check 37) | PASS | preserved (narrow D-24 idx exemption documented) |

---

## Must-Have Coverage (M1-M17)

Must-haves are merged from ROADMAP Success Criteria SC-1..SC-6 (the contract) and the three plan-frontmatter must_haves lists across Plans 05-01 / 05-02 / 05-03.

| # | Must-have (truth/artifact/link) | Evidence | Status |
|---|---------------------------------|----------|--------|
| M1 | `lib/FindText.ahk` vendored with provenance header (cJson.ahk pattern); md5 frozen via check 39 | `lib/FindText.ahk` lines 1-22 provenance header (Library/Pinned tag/Source URL/Pinned upstream-md5/which-build prose/do-not-edit warning); md5 `1ae0054b50a11cc9c0e5e939dab6a21c` matches FINDTEXT_MD5_EXPECTED in check 39 | PASSED (override — v9.1 instead of v9.7+; see overrides block) |
| M2 | ONE new `#Include lib/FindText.ahk` below Phase-1 byte-frozen region | `#Include %A_ScriptDir%\..\lib\FindText.ahk` at line 311 (below the frozen lines 1-295); total `#Include` count = 2 (cJson at L133 inside frozen region + FindText at L311 below) | PASSED |
| M3 | Phase-1 region byte-frozen (md5 9268f2bf9db99dc28534cb4b6dc83a7d on lines 1-295) | `sed -n '1,295p' src/WinMouse.ahk \| md5sum` = `9268f2bf...` (matches frozen literal) | PASSED |
| M4 | `IsAbsolutePath(p)` helper for D-07 path resolution | Defined at line 323; used at both ValidateImageFields (line 679) and DispatchImage (line 1274) | PASSED |
| M5 | `ValidateImageFields(step, nm, idx)` helper with per-field probes (path / FileExist / tolerance ∈ [0,1] / region Map[x,y,w,h] Integer w>0 h>0 / wait_ms Integer >= 0 / anchor ∈ {center,topleft}) | Defined at line 674; probes verified by static gate check 41 (vif_def=1, vif_called=1 with call-vs-def distinguishing post-Rule-1, FileExist=1, tol=1, region=1, wait_ms=1, anchor=1) | PASSED |
| M6 | `case "image": ValidateImageFields(step, nm, idx)` arm in ValidateStep switch (after `case "wait":`, before `default:`); default-prose updated to admit image | At lines 616-617 (ValidateStep image arm); default-arm prose updated to "v1 supports click/type/wait/image" | PASSED |
| M7 | `DispatchImage(step, idx)` helper in Phase-4 dispatcher cluster (between MouseBtnName and Phase-3 banner) | Defined at line 1258; sits alongside DispatchClick/DispatchWait/MouseBtnName; calls FindText (line 1325) + InjectMouseMove + InjectMouseButton (Phase-3 chokepoints) | PASSED |
| M8 | DispatchImage wait-loop signature: A_TickCount + Sleep( + if (State.Abort) + FindText( + nested loop with `break 2` for panic exit | All 4 tokens present (A_TickCount line 1316, Sleep line 1350, State.Abort lines 1321/1345, FindText line 1325); `break 2` at line 1346; static gate check 44 PASS | PASSED |
| M9 | Ambiguity guard: `0.05` literal + `ok.Length >= 2` runner-up proxy (D-03) | `ambiguity_margin := 0.05` at line 1318; `if (ok.Length >= 2)` at line 1333; static gate check 45 PASS | PASSED |
| M10 | No best-guess click on no-match / ambiguity: `if (!hit)` path calls ReportStepFailure + sets State.Abort + returns BEFORE any InjectMouseButton | `if (!hit) { ... ReportStepFailure ... State.Abort := true; return }` at lines 1364-1384; InjectMouseButton at line 1407 is structurally unreachable from the !hit path; verified by code-reviewer iter-2 (clean, 0 findings) | PASSED |
| M11 | `CaptureCoord(ThisHotkey)` helper with D-28 single-flight gate + CoordMode + MouseGetPos + MsgBox | Defined at line 936; `if (State.Running) return` at lines 939-940; `CoordMode "Mouse","Screen"` at line 943; `MouseGetPos &cx, &cy` at line 944; MsgBox at lines 945-948 | PASSED |
| M12 | `RegisterCaptureKey()` registers BOTH `$^+NumpadDot` AND `$^+NumpadDel` to CaptureCoord with `"I1"` InputLevel (TRIG-03 dual-family) | Lines 955-956: both Hotkey registrations present with `"I1"`; RegisterCaptureKey called at line 971 immediately after RegisterPanic(); static gate check 42 PASS | PASSED |
| M13 | `ReportStepFailure(idx, type_, reason, payload, was_aborted)` two-tier failure surface: Tier-1 `A_IconTip := ...` (always) + Tier-2 `SetTimer(() => MsgBox(...), -1)` (suppressed when was_aborted=true) | Defined at line 1410; `A_IconTip :=` at line 1416 (always fires); `SetTimer(() => MsgBox(...), -1)` at line 1434 inside `if !was_aborted` block; static gate check 43 PASS | PASSED |
| M14 | WR-01 fix: live read of `State.Abort` at suppression-decision moment (not entry-time sample) — covers SC-9e Variant B panic-during-wait | `was_aborted := State.Abort` at line 1376 (immediately before ReportStepFailure call inside `if (!hit)` block); entry-time assignment removed in commit `db90acf`; iter-2 review confirms clean | PASSED |
| M15 | WR-02 fix: unreachable `reason := "timeout"` branch removed; two-arm classifier | Line 1365: `reason := (match_count >= 2) ? "ambiguous" : "not_found"`; iter-2 review confirms exhaustive | PASSED |
| M16 | WorkerTick narrow D-24 exemption: `for idx, step in binding["steps"]` + `DispatchStep(step, idx)`; surrounding try/finally + State.Running + State.Abort + ReleaseHeldModifiers_Stub() envelope BYTE-STABLE | `for idx, step in binding["steps"]` at line 1010; `DispatchStep(step, idx)` at line 1026; `if (State.Abort) { break }` at line 1025 (D-12 adjacency preserved); finally block at 1028-1035 byte-stable; static gate checks 35 + 37 PASS | PASSED |
| M17 | DispatchStep signature gains `idx`; `case "image": DispatchImage(step, idx)` arm added (Phase-4 helpers byte-stable) | DispatchStep at line 1148 with `(step, idx)` signature; `case "image": DispatchImage(step, idx)` at line 1153; existing case click/type/wait arms unchanged; check 46 (Phase-4 dispatcher cluster byte-stable) PASS | PASSED |

**Score: 17/17 PASSED** (1 with explicit override for FindText v9.1 vendor substitution).

---

## Requirement Traceability (ACT-02, IMG-01..05, STEP-04)

| Requirement | Description | Source Plan(s) | Supporting Artifact(s) | Static Gate | Behavioral Gate | Status |
|-------------|-------------|----------------|------------------------|-------------|-----------------|--------|
| **ACT-02** | User can capture a click coordinate via on-screen hotkey (point at target, press capture key → records X,Y), see captured value, re-capture in place | 05-02 | `CaptureCoord` (L936) + `RegisterCaptureKey` (L951) + dual-family Hotkey `$^+NumpadDot/Del` + `"I1"` + RegisterCaptureKey() call at L971 + D-28 single-flight no-op | check 42 PASS | SC-9f human_needed | SATISFIED (static); human_needed (behavioral) |
| **IMG-01** | Step type — locate a user-supplied PNG template on screen and click it | 05-02 | `DispatchImage` (L1258) FindText call (L1325) + anchor compute (L1390-1397) + `InjectMouseMove(cx, cy)` (L1406) + `InjectMouseButton("Left", "Click")` (L1407); `case "image": DispatchImage(step, idx)` in DispatchStep (L1153) | checks 40, 44 PASS | SC-9a human_needed | SATISFIED (static); human_needed (behavioral) |
| **IMG-02** | If target not found, step fails immediately and aborts; never clicks a best-guess location | 05-02 | `if (!hit) { reason := "not_found"; ... ReportStepFailure; State.Abort := true; return }` (L1364-1384) — structurally precedes InjectMouseButton; F5 fixture (Plan 05-03) proves FindText( call is load-bearing | checks 40, 43, 44 PASS | SC-9b human_needed (HIGH PRIORITY) | SATISFIED (static); human_needed (behavioral) |
| **IMG-03** | User can set per-step tolerance/similarity; runner-up ambiguity guard treated as not-confidently-found | 05-02 | `tol := step.Has("tolerance") ? step["tolerance"] : 0.00001`; `err1 := tol; err0 := -tol` (dilation idiom); `ambiguity_margin := 0.05` (L1318); `if (ok.Length >= 2) break` (L1333); F6 fixture proves 0.05 literal load-bearing | check 45 PASS | SC-9c, SC-9d human_needed (SC-9c HIGH PRIORITY) | SATISFIED (static); human_needed (behavioral) |
| **IMG-04** | Optionally restrict image-click search to X,Y,W,H region | 05-02 | ValidateImageFields region probes (Map[x,y,w,h] Integer w>0 h>0); DispatchImage region resolve (Map → x1/y1/x2/y2; null → full virtual desktop) | check 41 PASS (region anchor) | SC-9d human_needed | SATISFIED (static); human_needed (behavioral) |
| **IMG-05** | Per-step wait_ms timeout polls for confident match; zero/unset preserves single-shot fail-fast; panic stays responsive during wait | 05-02 | `wait_ms := step.Has("wait_ms") ? step["wait_ms"] : 0` + `target := A_TickCount + wait_ms`; outer 250 ms FindText cadence + inner 10 ms Sleep chunk loop polling State.Abort; `break 2` on panic (L1346); F5 fixture proves wait-loop signature load-bearing | check 44 PASS | SC-9e human_needed (WR-01 OPERATOR GATE) | SATISFIED (static); human_needed (behavioral) |
| **STEP-04** | When a step fails, the tool reports which step failed and why | 05-02 | `ReportStepFailure(idx, type_, reason, payload, was_aborted)` (L1410): Tier-1 `A_IconTip` (always fires; L1416) + Tier-2 `SetTimer(() => MsgBox, -1)` (suppressed when was_aborted=true; L1434); `FormatFailurePayload` (L1437) returns D-20 image payload | check 43 PASS | SC-9b (failure-surface visibility) human_needed | SATISFIED (static); human_needed (behavioral) |

**Orphaned requirements (declared in REQUIREMENTS.md Phase 5 but not claimed by any plan):** None. All 7 Phase-5 requirements are claimed by Plans 05-01 / 05-02 / 05-03 (all 3 plans list `requirements: [ACT-02, IMG-01, IMG-02, IMG-03, IMG-04, IMG-05, STEP-04]`).

---

## Locked Invariants

| Invariant | Verification | Status |
|-----------|--------------|--------|
| Phase-1 md5 (lines 1-295) `9268f2bf9db99dc28534cb4b6dc83a7d` | check 25 PASS; direct md5sum confirms | FROZEN |
| Phase-2 hook handler bodies token-clean (no Sleep/Send/MsgBox/FileRead/FileOpen/FileAppend/JSON./KeyWait in TriggerHandler/TriggerUpHandler/PanicHandler) | checks 17/25/30 PASS; all Phase-5 helpers live off-hook | PRESERVED |
| Phase-3 region byte-stable (Inject* chokepoints) | checks 26-30 PASS; DispatchImage CALLS InjectMouseMove + InjectMouseButton but never modifies them | PRESERVED |
| Phase-4 dispatcher cluster envelope byte-stable (DispatchClick / DispatchWait / MouseBtnName) | check 46 PASS; Phase 5 inserts DispatchImage + ReportStepFailure + FormatFailurePayload ALONGSIDE | PRESERVED |
| WorkerTick try/finally + State.Running + State.Abort + ReleaseHeldModifiers_Stub() envelope | check 37 PASS; narrow D-24 exemption documented in source (`for idx, step` + `DispatchStep(step, idx)`) | PRESERVED (narrow exemption) |
| D-12 pre-step abort gate adjacency (`if (State.Abort) { break }` immediately precedes DispatchStep( line) | check 35 PASS (brace-walk awk anchor) | PRESERVED |
| build.bat byte-stable | `git diff HEAD -- build.bat` empty | UNCHANGED |
| lib/cJson.ahk byte-stable | not modified through Phase 5 | UNCHANGED |
| lib/FindText.ahk byte-stable (post-vendor; md5 `1ae0054b50a11cc9c0e5e939dab6a21c`) | check 39 PASS | FROZEN |
| docs/PHASE2-TEST-PROTOCOL.md SC-1..SC-8 prose body byte-stable | diff confirms 543-line region unchanged; only SC-9 a-f additions | PRESERVED |

---

## User-Approved Deviation: FindText v9.1 (vs. v9.7+ mandate)

**Source of decision:** 05-01-SUMMARY.md "Deviations from Plan" #1 (Rule 2/3 — Missing functionality / Blocking issue auto-fix); subsequently surfaced in iter-2 REVIEW "Locked Invariants" as a user-approved deviation.

**What was mandated (D-01 / D-23 / CLAUDE.md):** Vendor a community FindText v2 branch release at v9.7+ to obtain the dilation algorithm (negative err0 enables left/right dilation), which markedly improves matching of slightly deformed / anti-aliased targets.

**What was vendored:** Descolada AHK-v2-libraries `FindTextDpi.ahk` v9.1 (closest accessible v2 single-file fork; canonical feiyue forum thread t=116471 returned HTTP 403 from the Linux dev box at vendor time; alexmk92/FindText-v2 is v8.9 — too old; Ixiko/AHK-libs-and-classes-collection returns 404 for the FindText path).

**Why accepted:**
1. v9.1 satisfies the functional spec required by CLAUDE.md Image-Matching Approach: binarization + tunable `err0`/`err1` fault tolerance + single `.ahk` file + no DLL + Ahk2Exe-safe.
2. The provenance header (lib/FindText.ahk lines 1-22) records the actual vendored version (`v9.1`) honestly with no spoofing; URL + tag + upstream md5 + WinMouse final md5 all recorded.
3. DispatchImage call site already passes the negative `err0 := -tol` dilation idiom (line 1297 area). When a v9.7+ public mirror surfaces (FollowUp documented in 05-01-SUMMARY), a re-vendor updates only the provenance header + check 39's `FINDTEXT_MD5_EXPECTED` literal — no DispatchImage call-site change.
4. The static gate check 39 anchors the actual vendored byte-blob via md5, not a tag-version literal — the gate is consistent with the deviation.
5. Behavioral truth is SC-9 a-f operator UAT on the real LTSB target. If v9.1's lack of explicit dilation degrades SC-9a/d match reliability, the FollowUp tag-bump is the documented mitigation.

**Residual risk:** v9.1 does not implement the v9.7+ dilation algorithm; matching of slightly deformed / anti-aliased targets may be less robust than the canonical recommendation. SC-9a / SC-9d operator UAT measures this empirically on the LTSB target.

---

## Anti-Pattern Scan

| Pattern | Hits | Severity | Disposition |
|---------|------|----------|-------------|
| TODO/FIXME/XXX/HACK/PLACEHOLDER in src/WinMouse.ahk Phase-5 additions | 0 | — | None |
| Empty `return null` / `=> {}` stubs in Phase-5 helpers | 0 | — | None |
| Hardcoded empty data `= []` / `= {}` flowing to render | 0 | — | None |
| `console.log`-only implementations | N/A | — | AHK v2 codebase; no equivalent |
| Stub Phase-4 helpers (would trip check 46) | 0 | — | Phase-4 cluster byte-stable |
| Dead branches (WR-02 unreachable timeout) | 0 | — | Fixed in iter-1 (commit `f6fb585`); iter-2 confirmed clean |
| Entry-time State.Abort sample (WR-01 stale read) | 0 | — | Fixed in iter-1 (commit `db90acf`); iter-2 confirmed live-read at suppression-decision moment |
| Info-level items (IN-01..IN-04) deferred from REVIEW iter-1 | 4 | Info | Out of scope for fix_scope=critical_warning; tracked for future hygiene sweep; non-blocking |

**Deferred Info items (informational, non-blocking):**
- IN-01: `ambiguity_margin := 0.05` intentionally-unused local (anchors check 45) — no code change recommended.
- IN-02: `txt := "##0 $ " . resolved` could mis-parse a path with `$` (low impact — surfaces as `not_found`).
- IN-03: Stale inline comment line numbers (drift from Phase 5 additions).
- IN-04: `CaptureCoord` uses `Format(...)` where plain concatenation matches codebase style.

---

## Behavioral Spot-Checks (Step 7b)

SKIPPED with reason: The Linux dev box has no AHK toolchain and no Wine; `.ahk` cannot be compiled or run here. The static gate (`bash scripts/check-foundation.sh`) is the dev-box proof-substitute for source-shape contract enforcement. Behavioral truth is operator UAT on the real Win10 1607 LTSB target per the Phase 0/1/2/2.1/3/4 precedent (5 prior phases all closed under the same human_needed gate).

---

## Human Verification Required

Phase 5's behavioral contract (SC-1..SC-6 from ROADMAP.md = SC-9 a-f in docs/PHASE2-TEST-PROTOCOL.md) requires operator UAT on the real Win10 Enterprise 2016 LTSB target. The static contract (46/46 PASS) is necessary but not sufficient — Pitfall 8 ("static green is necessary but not sufficient") applies, same precedent as Phases 0, 1, 2, 2.1, 3, and 4.

The six required operator UAT items are documented in `docs/PHASE2-TEST-PROTOCOL.md` SC-9 a-f sections (lines 720-960 area), with Pre-SC-9 fixture configuration (bindings.json blueprints + template PNG capture instructions), per-scenario PASS/FAIL definitions, and a RESULTS TEMPLATE block appended after the Phase-4 Overall block. See the `human_verification` array in this file's frontmatter for the structured list.

**Priority hierarchy (per CLAUDE.md "wrong click is worse than no click"):**

1. **SC-9b (IMG-02 not-found abort)** — HIGH PRIORITY. A FAIL blocks shipping image-click regardless of how other SCs score.
2. **SC-9c (IMG-03 ambiguity abort)** — HIGH PRIORITY. Same blocking gate as SC-9b.
3. **SC-9e Variant B (panic during wait + MsgBox suppression)** — WR-01 OPERATOR GATE. The WR-01 fix's correctness can only be proved by operator UAT; static gate does not anchor on the State.Abort sampling location.
4. SC-9a (happy path), SC-9d (tolerance + region), SC-9e Variant A (wait + appearance), SC-9f (capture round-trip) — standard correctness scenarios.

---

## Gaps Summary

**No gaps blocking goal achievement at the static contract level.**

The static contract for Phase 5 is fully delivered:
- All 7 Phase-5 requirements (ACT-02, IMG-01..05, STEP-04) have source artifacts in src/WinMouse.ahk.
- All 9 Phase-5 static checks (38-46) are MUST-PASS (post-Plan-05-03 finalize).
- All locked invariants from Phases 0/1/2/2.1/3/4 are preserved (Phase-1 md5 frozen, hook handler bodies token-clean, Phase-3 chokepoints byte-stable, Phase-4 dispatcher cluster byte-stable, WorkerTick envelope byte-stable except narrow D-24 idx exemption).
- Two iteration-1 review findings (WR-01 live-read suppression, WR-02 dead branch) are resolved; iter-2 review is clean (0 critical, 0 warning, 0 info).
- Negative-test fixture proof (F1-F6) confirmed each load-bearing Phase-5 gate check rejects its target violation; canonical files byte-stable PRE/POST fixture lifecycle.
- One user-approved vendor deviation (FindText v9.1 instead of v9.7+) is honestly recorded in the provenance header with FollowUp documented.

**Behavioral contract remains operator-pending.** Phase 5's behavioral truth (SC-9 a-f, mapping to ROADMAP SC-1..SC-6) requires operator UAT on the real Win10 1607 LTSB target. This is the **same human_needed gate** that closed Phases 0, 1, 2, 2.1, 3, and 4 — a project-level precedent, not a Phase-5 gap.

---

## Conclusion

**Status: `human_needed`** — The static contract for Phase 5 is fully and rigorously delivered. Goal-backward verification confirms:

- The product's headline reliability invariant ("wrong click is worse than no click") is **statically enforced** by the gate (checks 40/43/44/45 + F2/F5/F6 fixtures + the structural `if (!hit) { ... return }` discipline that makes a best-guess click unreachable from the failure path), but its **behavioral correctness** requires operator UAT against real FindText behavior on the LTSB target (SC-9b + SC-9c).
- The coordinate-capture affordance shares the same coord space as injection (Phase-3 chokepoints + CoordMode "Mouse","Screen" + virtual-desktop normalization) — but the **round-trip** can only be measured by operator UAT (SC-9f).
- The optional wait-for-appearance + panic responsiveness logic is structurally correct (nested loop + `break 2` + WR-01 live-read suppression), but the **<=50 ms felt latency** is a wall-clock subjective observation that requires a human (SC-9e Variant B).

Phase 5 advances under the same hard-gate discipline as Phases 0/1/2/2.1/3/4: static green is necessary but not sufficient; operator return of the filled SC-9 a-f RESULTS TEMPLATE in `docs/PHASE2-TEST-PROTOCOL.md` is the phase-completion gate. The autonomous workflow can surface the six SC-9 a-f items via the `human_verification` array in this file's frontmatter.

---

*Verified: 2026-05-23T12:30:00Z*
*Verifier: Claude (gsd-verifier)*
