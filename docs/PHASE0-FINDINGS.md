# Phase 0 — Findings & Go/No-Go Decision

> **SKELETON — fill on operator-result return.** This document is the
> permanent home of the Phase 0 hard-gate decision. It is a skeleton until a
> human operator runs `docs/PHASE0-TEST-PROTOCOL.md` on the real Win10 1607
> LTSB build-14393 target and returns the filled RESULTS TEMPLATE.

---

## 1. Status

> **🟧 PENDING OPERATOR RESULTS — Phase 0 verification is `human_needed`**
> until the filled results template from `docs/PHASE0-TEST-PROTOCOL.md` is
> pasted into the **Raw Results** section (§4) below.
>
> SC-1 (the unsigned portable exe launches as a standard user on build 14393
> under the corporate AppLocker / SmartScreen / AV policy) and SC-2 (the DPI
> path + ≤1px coordinate round-trip on the real display) are **operator-
> verified on the physical target** — they are **not** claimed verified here
> and **must not** be assumed. An assumed or fabricated pass is explicitly
> rejected: it would defeat the purpose of this hard gate, which gates the
> entire roadmap.

---

## 2. Go/No-Go Decision

**The Go bar (verbatim — from CONTEXT.md):**
> GO (stay on AHK) **iff** the exe launches as a standard user **with
> Mark-of-the-Web intact OR unblockable via a no-admin path**, **AND** the
> coordinate round-trip is **≤1px at all 5 points (4 corners + center)**,
> **AND** it is **not hard-blocked** by AppLocker / SmartScreen / AV.
> Any hard, unrecoverable failure → **NO-GO** → adopt the pre-researched
> pure-Go zero-CGO fallback.

**Decision (fill on operator-result return):**

```
Decision:  ⬜ GO (stay on AHK)        ⬜ NO-GO (adopt pure-Go fallback)
Date:      ____________________
Operator:  ____________________
Rationale (tie each clause of the Go bar to the raw evidence in §4):
  - launched std user, MotW intact OR unblockable: ____________________
  - round-trip ≤1px at all 5 points:               ____________________
  - not hard-blocked (AppLocker/SmartScreen/AV):    ____________________
```

This same decision is **also** recorded as a dated row in the
`.planning/PROJECT.md` Key Decisions table (see §6).

---

## 3. Escape-Path Ladder

Attempted **in order** only if the portable exe is blocked. Each rung records
its outcome from the operator run (write `not needed` if the exe launched
without it):

1. **right-click → Unblock / `Unblock-File`** (standard user, no admin)
   — outcome: `____________________`
2. **request an IT AppLocker allow-rule** by path / publisher
   — outcome: `____________________`
3. **code-sign the exe**
   — outcome: `____________________`
4. **switch to the pure-Go zero-CGO fallback** (pre-researched in CLAUDE.md)
   — outcome: `____________________`

> Mapping reminder: AppLocker / WDAC hard-block (no "Run anyway", Event ID
> 8004) is **not** user-dismissible → rungs (2)→(3)→(4). SmartScreen ("Windows
> protected your PC", "Run anyway" present) is dismissible / suppressed by
> rung (1). AV (file vanishes / quarantine) → IT AV exclusion, else rung (4).

---

## 4. Raw Results

> Paste the **completed RESULTS TEMPLATE** from `docs/PHASE0-TEST-PROTOCOL.md`
> here **verbatim** — every field filled (or `N/A` with a reason). This block
> is the evidence the Go/No-Go decision (§2) and the PROJECT.md row (§6) cite.

```text
(EMPTY — awaiting the operator-filled results template.
 Paste it here verbatim on return. Do NOT pre-fill or simulate.)
```

---

## 5. UIPI — Permanent Product Constraint

**Architectural fact (not a bug):** WinMouse runs as a **standard user**, i.e.
a **medium-integrity** process. Windows **User Interface Privilege Isolation
(UIPI)** prevents a medium-integrity process from sending synthetic input (or
window messages) to a **higher-integrity / elevated (administrator) window**.
The `SendInput` call **returns success but the input is silently dropped** —
neither the return value nor `GetLastError` indicates UIPI as the cause. The
**only** bypass is running with **UIAccess** integrity, which Windows gates
behind a mandatory code-signature + secure-location check and is therefore
**unavailable to an unsigned standard-user portable exe**. Running elevated
would also bypass UIPI but is **excluded by the project's hard "standard user,
no admin" constraint**. Therefore: **WinMouse cannot drive elevated /
administrator windows. This is a permanent product boundary.**

**Verbatim user-facing message (FIXED — reused verbatim by later phases):**

> WinMouse can't send input to this window because it's running as administrator. Run the target app without elevation, or ask IT to allow-list WinMouse.

**Runtime detection of this condition is DEFERRED to a later phase — Phase 0
records the constraint and the fixed message string only.** A later phase will
detect an ineffective `SendInput` to a foreground elevated window and surface
exactly the message string above.

---

## 6. PROJECT.md Cross-Reference

The decision and constraint above are **also** permanently recorded in
`.planning/PROJECT.md`:

- **Key Decisions table** — a dated **"Stack Go/No-Go (AHK v2 vs pure-Go
  fallback)"** row (placeholder `— Pending Phase 0 on-target operator test`
  until the operator returns results; the dated GO/NO-GO + escape path is
  written back when §2 above is filled).
- **Constraints** — a **UIPI / integrity boundary** bullet (permanent product
  constraint: standard-user medium-IL process cannot drive elevated / admin
  windows).
- **Out of Scope** — a clarifying entry tying "driving elevated / administrator
  windows" to the UIPI block, noting runtime detection is deferred and the
  fixed user-facing message lives in this document.
