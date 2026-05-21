# Phase 4: Sequence Engine - Discussion Log

> **Audit trail only.** Do not use as input to planning, research, or execution agents.
> Decisions are captured in CONTEXT.md — this log preserves the alternatives considered.

**Date:** 2026-05-21
**Phase:** 04-sequence-engine
**Areas discussed:** Step Schema, Interruptible Wait + Abort Latency, Click Step Shape, Inter-step Gap & Malformed-Step Handling
**Mode:** Single-shot — user selected "go with recommended" across all areas.

---

## Gray Area Selection

| Option | Description | Selected |
|--------|-------------|----------|
| Step schema (Recommended) | On-disk JSON + in-memory shape for click/type/wait steps. Locks the contract Phase 5 (image steps) and Phase 6 (UI builder) extend. Strongly recommended — hardest to change later. | ✓ (recommended-default) |
| Interruptible wait + abort latency (Recommended) | How ACT-05's wait polls State.Abort, wait chunk size (5ms vs 25ms vs 50ms), and the concrete latency target for SC-3 ('acceptable latency' needs a number). Recommended — success-criterion driver. | ✓ (recommended-default) |
| Click step shape & semantics | Is 'double' a count field, boolean, or separate step type? Move-then-click (two Inject calls) vs one atomic Click x,y batch? Affects ACT-01 contract + step schema. | ✓ (recommended-default) |
| Inter-step gap & malformed-step handling | Default tiny delay between steps for OS settling (none vs 10–30ms)? On a malformed step, skip with diagnostic / abort the whole sequence / fail the binding registration at load time? | ✓ (recommended-default) |

**User's choice:** "no need just go with recommended"
**Notes:** All four areas resolved on Claude's recommended choice in one shot. Decisions captured in CONTEXT.md.

---

## Step Schema

| Option | Description | Selected |
|--------|-------------|----------|
| Discriminated-union Map per step `{type, …type-fields}` in `binding.steps[]` | cJson-native Map per step with `type` discriminator (`click`/`type`/`wait`); type-specific fields stay local; Phase 5 extends with `"image"`; mirrors Phase 2.1's `b["key"]`/`b["mod"]` access pattern | ✓ (recommended) |
| Flat shape with all fields nullable | Single object shape with every possible field nullable; Phase 5/6 just adds more nullable fields | |
| Separate top-level arrays per type | `binding.clicks[]`, `binding.types[]`, `binding.waits[]` interleaved by an `order` field | |

**User's choice:** Recommended (discriminated union).
**Rationale captured in CONTEXT.md (D-01..D-04):** Phase 1 deferred binding-element schema to "later phases" = this one; cJson maps JSON object → AHK Map natively; discriminator enables Phase 5/6 forward compat with no re-decode; per-type fields keep the schema readable for hand editors; legacy bindings without `steps` are valid (zero-step execution, warning surfaced).

---

## Interruptible Wait + Abort Latency

| Option | Description | Selected |
|--------|-------------|----------|
| `Sleep 10` chunk + `A_TickCount` deadline; ≤50 ms in-wait / ≤25 ms between-steps abort target | 100 Hz poll inside any wait; final clamped `Sleep` so wait does not overshoot; targets human-imperceptible | ✓ (recommended) |
| `Sleep 50` chunks | Lower CPU, but 50 ms abort floor equals stub's current observable-but-loose latency | |
| `Sleep 5` chunks | 200 Hz, even tighter, but diminishing returns vs CPU on a long-running idle worker | |

**User's choice:** Recommended (10 ms chunks; ≤50 ms in-wait / ≤25 ms between-steps).
**Rationale captured in CONTEXT.md (D-05..D-07):** 100 Hz polling is well below human perception (~100 ms just-noticeable); `A_TickCount` is the documented monotonic ms clock; final clamped `Sleep` prevents overshoot by more than chunk size; tightens stub's 50 ms → 10 ms (5× faster panic response); operator-protocol thresholds anchored in SC-8b/SC-8c.

---

## Click Step Shape & Semantics

| Option | Description | Selected |
|--------|-------------|----------|
| `{type:"click", button, count, x, y}` with two `Inject*` calls (move then button); `count==2 → "Double"` | Decouples click count from type discriminator; respects Phase-3 "abort between Inject* calls" discipline; forward-compatible | ✓ (recommended) |
| Separate types per variant (`clickLeft`, `doubleClickLeft`, …) | Explicit but combinatorial; 6 type values (left/right/middle × 1/2); Phase 6 UI becomes a dropdown rather than a number input | |
| Single `Click x, y, button, count` batch | Hides move/button split from abort cadence; changes Phase-3 chokepoint contract (every step type must call Inject*, not bypass it) | |

**User's choice:** Recommended (count field; two `Inject*` calls).
**Rationale captured in CONTEXT.md (D-08..D-10):** Phase-3 region comment at line 840 locks "abort poll BETWEEN Inject* calls"; splitting move/button respects that cadence (a panic between move and button is harmless — cursor at target, no click); `count` decouples cleanly for Phase 6 UI; `count==2 → "Double"` matches existing `InjectMouseButton` action set (line 974); v1 = `{left,right,middle} × {1,2}` per PROJECT.md scope.

---

## Inter-step Gap & Malformed-Step Handling

| Option | Description | Selected |
|--------|-------------|----------|
| No default gap (0 ms); load-time rejection via existing Phase-2.1 `bad .=` aggregation; worker-time anomaly = self-abort | Determinism over magic; author adds explicit `wait` step if needed; reuses existing aggregated-MsgBox pattern from line 635 | ✓ (recommended) |
| 10–30 ms default settle | Smoother for OS-sensitive apps but hides failure-step indices; surprises QA scripts | |
| Skip malformed steps at runtime | Hides config errors instead of surfacing them; violates "wrong action worse than no action" | |

**User's choice:** Recommended (no gap; load-time rejection extends existing aggregation; worker-time self-abort).
**Rationale captured in CONTEXT.md (D-14..D-18):** Determinism is the CLAUDE.md reliability principle; load-time rejection matches the WR-02 corrupt-preserve stance Phase-2.1 already established for untrusted hand-edited input; aggregated MsgBox is the established error surface (no new error path); worker-time anomalies (defence-in-depth) trigger self-abort with full `finally` cleanup — never a silent skip; per-step failure-reporting UX (STEP-04) is Phase 5's job, not Phase 4's.

---

## Claude's Discretion

(See CONTEXT.md Claude's Discretion section — function decomposition, wave decomposition, exact gate-check numbers, lowercase↔title-case button helper, validator function names, exact log/MsgBox wording for worker-time anomalies.)

## Deferred Ideas

(See CONTEXT.md deferred section — Phase 5 image steps, Phase 6 enable/disable + dry-run + tray running indicator, mid-string `type` abort, triple-click / X1 / X2, repeat-N, user-configurable panic key, mid-sequence config reload, default inter-step settle delay.)
