# Pitfalls Research

**Domain:** Portable Windows background hotkey-macro / input-automation tool for QA (standard user, no admin, Win10 Enterprise 2016 LTSB / 1607-era)
**Researched:** 2026-05-18
**Confidence:** HIGH for OS/API behavior (Microsoft Learn + dotnet/core release notes verified); MEDIUM-HIGH for image-match and macro-engine pitfalls (OpenCV docs + AutoHotkey community post-mortems, cross-referenced)

This domain has an unusually hostile constraint set: a standard user on a *locked-down LTSB* box, shipping an *unsigned portable* binary, doing *synthetic input* and *global hooks*, with *"reliable" as a hard requirement*. The dangerous pitfalls here are not coding bugs — they are silent, environment-dependent failures that pass on the dev machine and fail on the deployment machine, or that produce *wrong clicks* (worse than no click, per PROJECT.md). Every critical pitfall below is one that a naive implementation will not notice until it's running against the target.

## Critical Pitfalls

### Pitfall 1: The unsigned portable .exe never launches on the target (AppLocker / SmartScreen / AV)

**What goes wrong:**
The tool works perfectly on the dev machine, gets copied to the locked-down LTSB box, and either (a) is silently blocked by AppLocker ("This program is blocked by group policy"), (b) is quarantined/deleted by corporate AV before it runs, or (c) when copied from a USB stick or network share carries Mark-of-the-Web and is held by SmartScreen / blocked outright. The whole product value is "copy it and it just runs" — this pitfall makes the product *zero percent functional* while every unit test passes.

**Why it happens:**
Developers test by building locally and double-clicking on a machine where they are admin and where the binary has no Mark-of-the-Web. Locked-down corporate Enterprise images frequently enforce AppLocker executable rules. AppLocker rules apply to *all PE files regardless of extension*, publisher rules can't be used for unsigned binaries, and standard users have no write access to trusted (whitelisted) locations like `Program Files`. A single self-contained .NET file also self-extracts native libraries to `%TEMP%\.net` on first run — if AppLocker has an executable/DLL rule that the user-writable temp path doesn't satisfy, the *extracted* DLLs get blocked even if the launcher itself slipped through.

**How to avoid:**
- Treat "will it run on the target at all" as **Phase 0 / spike**, before any feature work. Get the actual target machine (or an accurate clone of the corporate image) and try to launch a hello-world build *from the same folder a tester will use* (a USB path, a Downloads folder), copied the same way (so it carries MotW).
- Decide the runtime/packaging strategy from this spike, not from convenience. Prefer a build that does **not** extract native code to temp: .NET single-file with `IncludeNativeLibrariesForSelfExtract=false` (in-place execution where supported) or NativeAOT, *or* a non-.NET stack — but validate the chosen one on the locked-down image, not in theory.
- Strip Mark-of-the-Web friction: document that the tester runs `Unblock-File` / clears the Zone.Identifier ADS, or ship via a path/medium that doesn't tag MotW. Have a documented fallback (request an AppLocker path/hash allow-rule from IT for a specific folder).
- Consider a code-signing certificate even though admin isn't required to run — a signed binary changes AppLocker (publisher rule possible), SmartScreen, and AV behavior dramatically.

**Warning signs:**
- "Works on my machine" is the only place it's ever been launched.
- No one has identified what application-control policy the target enforces.
- First-run latency or a `%TEMP%\.net` folder appearing — indicates self-extraction, the AppLocker DLL-rule risk.
- AV "real-time protection" flags the binary as a generic input-injection / keylogger heuristic (synthetic-input tools trip these constantly).

**Phase to address:**
Phase 0 (feasibility spike) — *must* gate the entire roadmap. Re-verify at the packaging/release phase and on every runtime version bump.

---

### Pitfall 2: Synthetic input silently does nothing against elevated / higher-integrity windows (UIPI)

**What goes wrong:**
The tester binds a sequence aimed at an application that runs elevated (admin), or a higher-integrity window (UAC consent UI, an installer, some enterprise security/EDR agent UI, Task Manager, certain LOB apps launched as admin). `SendInput` returns success, the hook fires, nothing happens in the target window. Because QA testers frequently test installers and admin tools, this is not an edge case — it's a routine scenario that produces *silent dead sequences*.

**Why it happens:**
User Interface Privilege Isolation blocks a medium-integrity (standard-user) process from injecting input into a higher-integrity process. The tool is required to run as standard user with no admin — so it can *never* drive an elevated target. Critically, **`SendInput` does not report this failure**: neither the return value nor `GetLastError` indicates UIPI blocked the input. The only escape (UIAccess=true) requires a signed binary in a secure location (`%ProgramFiles%`/`System32`) — both impossible for an unsigned portable tool run by a standard user. There is no workaround within the project constraints.

**How to avoid:**
- Accept and *document this as a hard product boundary*, decided in Phase 0, not discovered in QA: "cannot drive elevated/admin windows; standard-integrity targets only."
- Build a detection/diagnostic: before/around an injected sequence, compare the integrity level of the target foreground window (`GetWindowThreadProcessId` → open process token → `TokenIntegrityLevel`) to the tool's own. If the target is higher integrity, **fail the sequence loudly with a specific message** ("target window is elevated — cannot send input") rather than running a sequence that does nothing.
- Make the image-click "fail immediately" rule cover this too: a no-op click on an elevated window must surface as an explicit abort, never a silent success.

**Warning signs:**
- Sequences "work for some apps, not others" with no pattern the tester can see.
- It fails specifically on installers, UAC dialogs, Task Manager, or anything launched "Run as administrator."
- `SendInput` return value is always success but observable effect is absent.

**Phase to address:**
Phase 0 (state the boundary). Detection/diagnostic logic: the input-injection phase and the image-click reliability phase.

---

### Pitfall 3: The low-level hook is silently dropped because callbacks are too slow

**What goes wrong:**
Triggers and the panic key stop working after some time — sometimes immediately under load, sometimes after minutes/hours. The app is still running, the tray icon is fine, but no hotkey fires and **the panic key is dead**, which is a safety failure (a runaway sequence can no longer be aborted). The user has no indication the hook is gone.

**Why it happens:**
A `WH_KEYBOARD_LL` / `WH_MOUSE_LL` callback that does real work in the hook proc (image matching, file I/O, running the macro, blocking on a UI thread, GC pause) exceeds `LowLevelHooksTimeout`. On Windows 10 the system caps this at 1000 ms and **silently removes the hook with no notification** after it times out. Doing the macro work, or any blocking call, *inside* the hook callback guarantees this under realistic conditions. A self-contained .NET app's first-call JIT/GC and single-file extraction make early callbacks especially slow.

**How to avoid:**
- The hook callback must do *nothing but* identify the keystroke, decide pass/swallow, post the work to another thread (e.g., a concurrent queue / dedicated worker), and return immediately. **No image matching, no macro execution, no synchronous UI, no file I/O, no logging-to-disk in the callback.**
- Run hooks on a dedicated thread with its own message loop; never on the UI thread. Macro execution runs on a separate worker so a long sequence cannot starve the hook thread.
- Add a watchdog: periodically verify the hook is alive (e.g., expected synthetic test or a heartbeat) and **automatically re-register** if dropped, plus surface a visible "hooks lost / re-armed" state in the tray.
- Pre-JIT / warm up the hook path at startup so the first real keystroke isn't the slow one.

**Warning signs:**
- Hotkeys/panic work right after launch then "randomly stop."
- Stops correlating with heavy sequences, screen captures, or system load.
- Any real logic visible inside the hook callback in code review.

**Phase to address:**
The global-hook engine phase (architecture decision: callback-thin + worker). Watchdog/re-arm in the same phase. Verify under sustained load and during a running sequence.

---

### Pitfall 4: Re-entrancy / feedback loop — the hook reacts to the tool's own SendInput

**What goes wrong:**
A bound sequence types text or presses keys via `SendInput`; the global keyboard hook sees those *synthetic* events, matches a trigger inside them, and fires another sequence — recursive amplification, stuck inputs, or a sequence that retriggers itself. Or the panic key's own injected "release modifiers" gets re-processed. Result: runaway behavior the user can't stop and corrupted test runs.

**Why it happens:**
Low-level hooks see *all* input including synthetic. Developers test sequences that don't contain trigger keys, so the loop never manifests until a tester binds a sequence that types a character that collides with a trigger, or holds a modifier the tool also injects.

**How to avoid:**
- Tag/recognize self-injected input: set a sentinel in `dwExtraInfo` on every `SendInput` event and have the hook **ignore any event carrying that sentinel** (also check `LLKHF_INJECTED`/`LLMHF_INJECTED`, but the sentinel is the reliable discriminator since other injectors also set INJECTED).
- Gate the trigger detector while a sequence is executing: ignore trigger matches during playback (one sequence at a time; per PROJECT.md it runs once per press anyway).
- The panic path must not depend on logic that the panic path itself perturbs.

**Warning signs:**
- A sequence that types text "sometimes triggers itself."
- Input "echoes" or escalates.
- Trigger detection still active during playback in code review.

**Phase to address:**
The input-injection phase and the trigger-detection phase (must be designed together — the sentinel contract spans both).

---

### Pitfall 5: False-positive image click — clicks the wrong place instead of aborting

**What goes wrong:**
The image-click step finds a "match" that isn't actually the target (or is the right target at the wrong location) and **clicks somewhere wrong in the application under test**. Per PROJECT.md this is explicitly *worse than no click* — it silently corrupts a QA run, and the tester may not notice until results are wrong.

**Why it happens:**
`matchTemplate`-style matching *always returns a best location*; it does not return "not found." If code uses the argmax without a strict score threshold, it will click the closest-but-wrong region every time the target is absent. Even with a threshold, naive normalized-correlation is fooled by repeated UI chrome, similar buttons, gradients/backgrounds, and is sensitive to anti-aliasing, sub-pixel rendering, ClearType, color-profile, and theme differences between the machine where the PNG was captured and the machine where it runs.

**How to avoid:**
- Require an explicit, *conservative* match-score threshold and treat "below threshold" as **abort the sequence** (the PROJECT.md hard rule). Default the threshold strict; make it per-binding tunable.
- Add ambiguity rejection: if the second-best match is close to the best (multiple plausible matches), treat as *not confidently found* → abort, don't click the best. This is the single most effective guard against confident-but-wrong clicks.
- Use a matching method robust to brightness/contrast (normalized methods) and consider masking/alpha so transparent PNG regions are excluded from scoring.
- Click the *matched region's anchor* (e.g., center) computed from the match, never a stored absolute coordinate, so a found-but-moved target is still clicked correctly.
- Ship a diagnostic mode that reports the actual match score and the runner-up score so testers can calibrate thresholds against their real environment, not the dev's.

**Warning signs:**
- Code takes `minMaxLoc` argmax without a threshold branch.
- No "runner-up" / ambiguity check.
- Tests only ever use screenshots taken on the same machine, same theme, same scaling as the dev box.
- "It found it" with no score logged.

**Phase to address:**
The image-click phase — this is *the* reliability-defining feature per Core Value. Threshold + ambiguity rejection + abort-on-miss are acceptance criteria, not enhancements.

---

### Pitfall 6: DPI / display-scaling and multi-monitor coordinate mismatch

**What goes wrong:**
Captured coordinates and template matches are off by a scale factor or land on the wrong monitor. Clicks land near-but-not-on the target, or on a different screen entirely. Image search scans a virtual desktop that doesn't match the captured PNG's pixel space. Frequently the dev machine is single-monitor at 100% scaling and the tester's is multi-monitor at 125%/150%.

**Why it happens:**
If the process is DPI-unaware or system-DPI-aware, Windows *virtualizes and bitmap-stretches* coordinates and screen captures, so what the app "sees" is not the real pixel grid. `MOUSEEVENTF_ABSOLUTE` coordinates are normalized 0–65535 over the *primary monitor only* unless `MOUSEEVENTF_VIRTUALDESK` is set, so on multi-monitor the click silently lands on the primary screen. Screen capture APIs return scaled bitmaps under the wrong awareness mode, so the template (captured in real pixels) won't match.

**How to avoid:**
- Declare the process **Per-Monitor-V2 DPI aware** explicitly (manifest / `SetProcessDpiAwarenessContext`) so capture, matching, and injection all operate in true pixels.
- For absolute mouse moves spanning monitors, use `MOUSEEVENTF_ABSOLUTE | MOUSEEVENTF_VIRTUALDESK` and compute against `SM_XVIRTUALSCREEN/CXVIRTUALSCREEN`, not the primary metrics.
- Capture, match, and click must all use the *same* coordinate space and DPI awareness — verify by round-tripping (capture a point → move there → re-capture).
- Store enough context (which monitor, virtual-desktop offset) with captured coordinates to detect environment drift at run time and abort rather than click blindly.

**Warning signs:**
- No DPI awareness declared (default = system aware → silent virtualization).
- Clicks are consistently off by ~1.25×/1.5× or always land on the primary monitor.
- Image search "never finds" a template that visually clearly exists (scaled-capture mismatch).
- Only ever tested at 100% scaling, single monitor.

**Phase to address:**
Set DPI awareness in the foundational/bootstrap phase (it must be set before any window/capture). Multi-monitor coordinate handling in the click-capture and image-click phases.

---

### Pitfall 7: Absolute-coordinate fragility (capture vs playback environment drift)

**What goes wrong:**
A binding captured on one layout (resolution, window position, taskbar size, monitor arrangement) fires later when the app-under-test window is in a different place, the resolution changed, or it's a different machine — and the recorded absolute X,Y now points at empty desktop, the wrong control, or another app. Sequences "rot" silently.

**Why it happens:**
Per PROJECT.md, v1 deliberately uses captured absolute screen coordinates for the click step. Absolute coords encode the *entire environment state* implicitly. QA machines and windows move; the coordinate doesn't. Developers capture and replay in one sitting on one layout, so drift never appears in dev.

**How to avoid:**
- Make the limitation explicit in UX: absolute-coordinate steps are environment-bound; surface the resolution/monitor layout the coordinate was captured under and warn (or refuse) when the current environment differs.
- Prefer/encourage the *image-click* step for anything that must survive layout changes; position it in docs/UI as the robust path and absolute-click as the fragile convenience.
- Optionally store coordinates relative to a target window/monitor rather than the raw desktop, so window moves don't invalidate them (scope per v1 budget — at minimum, record the context for drift detection).
- Never silently click an absolute coord whose capture context no longer matches; bias toward abort (consistent with the image-click reliability principle).

**Warning signs:**
- Bindings work the day they're made, fail later "for no reason."
- Failures correlate with resolution change, RDP/console session switch, or moved windows.
- No capture-context metadata stored with coordinates.

**Phase to address:**
Click-capture phase (capture context + drift warning). Reinforced in the image-click phase as the recommended robust alternative.

---

### Pitfall 8: Panic key does not actually preempt a runaway sequence

**What goes wrong:**
A sequence is misbehaving (wrong target, fast loop of clicks/keys, long delay). The tester slams the panic key — and nothing stops, because the panic keypress is queued behind the very work it's meant to cancel, or the hook is busy/dropped, or the running sequence is mid-`SendInput` and the abort flag is only checked between steps (so a long single step or a long `Sleep` ignores it). This is the highest-severity safety failure: an automation tool that can't be stopped, by definition, in the worst moment.

**Why it happens:**
Naive designs run the sequence on a thread that also services aborts, or check a `cancelled` flag only at step boundaries, or run the panic key through the same hook/queue that's saturated by the sequence and self-injected input. A long delay step implemented as a single blocking sleep is uninterruptible.

**How to avoid:**
- Panic detection must live on the lean hook thread (Pitfall 3) and set an abort signal *immediately* — independent of the worker running the sequence and not behind the work queue.
- The sequence worker must check the abort signal *frequently and within steps*: chunk delays into small interruptible slices (e.g., poll every ~10–20 ms), check before every injected event, and check inside image-search loops.
- On abort, the engine must **release any keys/modifiers it injected as down** (explicit key-up for every modifier/key it pressed) to avoid leaving the system with a stuck Ctrl/Alt/Shift — a known macro-tool failure mode.
- Make panic robust to a dropped hook: also support an alternate abort path and have the watchdog re-arm hooks.
- Test the panic path specifically against the *worst* sequence (tight click loop, long delay, image-search loop), not a benign one.

**Warning signs:**
- Abort flag checked only between steps; delays are single blocking sleeps.
- Panic key shares the work queue / thread with sequence execution.
- After an aborted sequence, modifier keys are stuck (everything types as if Ctrl held).
- Panic only ever tested against a short, well-behaved sequence.

**Phase to address:**
Macro-execution-engine phase and panic-key phase — must be designed together; "panic preempts the worst case" and "no stuck modifiers after abort" are acceptance criteria.

---

### Pitfall 9: NumLock state silently changes numpad scancodes / clobbers normal numpad typing

**What goes wrong:**
A binding on numpad keys works with NumLock on but not off (or vice versa), or the trigger only fires sometimes. Worse, the numpad trigger eats the tester's normal numpad digit entry, so typing `1000` into the app-under-test inserts a macro instead. Both are real per PROJECT.md's explicit "numpad coexistence" concern.

**Why it happens:**
NumLock changes what numpad keys produce: with NumLock on they're digits (VK_NUMPAD0–9, scancodes for digits); with NumLock off they're navigation (Home/End/arrows/etc.). The extended-key flag and scancodes differ, and VK alone is ambiguous between numpad and the main row / arrow cluster. Detecting by VK only, or not normalizing NumLock state, makes triggers state-dependent and makes it easy to swallow legitimate numpad input.

**How to avoid:**
- Distinguish numpad keys precisely using **scancode + extended-key flag**, not VK alone, so a numpad key is unambiguously the numpad key regardless of NumLock and regardless of the main number row.
- Normalize/account for NumLock state in trigger matching so a binding fires consistently in both states (or is explicitly defined for one).
- Rely on the per-binding modifier requirement (Ctrl/Alt/Shift + numpad) as the primary coexistence guard, and **only swallow the keystroke when the full modifier+numpad combo matches** — pass through bare numpad keys untouched so normal numpad typing is never clobbered.
- Decide and document whether the tool should temporarily not interfere when an app-under-test field expects numpad input.

**Warning signs:**
- Trigger detection switches on VK code only.
- Behavior changes when NumLock is toggled.
- Tester reports numpad digits "disappearing" or being replaced while typing.
- Bare numpad keys are being swallowed rather than passed through.

**Phase to address:**
Trigger-detection phase — scancode/extended-flag matching and selective swallow are core acceptance criteria, called out explicitly in PROJECT.md.

---

### Pitfall 10: LTSB 1607 runtime/API incompatibility discovered at deployment, not dev

**What goes wrong:**
The build runs on the modern dev machine but on the LTSB 2016 (build 14393, 1607) target it crashes on launch, throws a missing-API/DLL error, or a specific feature (a DPI API, a newer Win32 entry point, an OS-version-gated runtime feature) fails silently or hard. Because nothing earlier than the target was tested, this surfaces only on the locked-down box where it's hardest to diagnose.

**Why it happens:**
.NET 8 *does* list Windows 10 1607 (Enterprise) as supported, but: NativeAOT/single-file/runtime features and some Win32 APIs were introduced after 1607 and may be no-ops, return errors, or require functions absent from build 14393. `SetProcessDpiAwarenessContext` (Per-Monitor-V2) needs Creators Update (1703); some high-DPI APIs need 1703+. The C runtime / Universal CRT version on a never-updated LTSB image may be older than what a self-contained build assumes. Developers validate against their machine's OS and assume "supported" means "identical behavior."

**How to avoid:**
- Pin a target runtime version and stack decision in Phase 0 against the *actual 1607 image*, including the DPI-awareness API path (have a fallback: `SetProcessDpiAwarenessContext` if present, else manifest-based / `SetProcessDpiAwareness`/`SetProcessDPIAware` for 1607).
- Maintain an explicit "minimum OS = 1607 / build 14393" rule and check every Win32 API used against its minimum supported build before adopting it; prefer APIs available in 1607 or feature-detect (`GetProcAddress`) and degrade.
- Test on a clean, *unpatched-representative* LTSB 1607 VM as a CI/release gate — not just the dev OS. A patched dev box hides missing-CRT/missing-API problems.
- Be wary of single-file self-extraction interacting with a locked-down/old temp environment (ties to Pitfall 1).

**Warning signs:**
- Only ever run on the developer's current Windows build.
- Use of any DPI/Win32 API without checking its minimum OS build.
- Crash/missing-entry-point only on the target; fine in dev.
- Assuming "1607 is supported by .NET 8" implies behavioral parity.

**Phase to address:**
Phase 0 feasibility spike (stack + DPI API path) and a recurring release gate. Re-check on any dependency or runtime upgrade.

---

### Pitfall 11: Config / sidecar path resolves wrong when run from USB / a different folder

**What goes wrong:**
Bindings save and load fine in dev, but when run from a USB stick, a different folder, via a shortcut with a different "Start in", or from a write-protected location, the tool reads/writes the config in the wrong place: bindings vanish, silently reset to empty, or fail to persist. The core promise "bindings persist beside the .exe and reload on startup" breaks exactly in the portable scenario the product exists for.

**Why it happens:**
Using `Environment.CurrentDirectory` / relative paths / `GetCurrentDirectory` resolves against the *working directory*, which is not the exe's folder when launched from a shortcut, Run dialog, or another tool. In single-file .NET, `Assembly.Location` is empty and some path APIs point at the temp extraction dir, not the real exe folder. USB/read-only media or a write-protected folder makes saving silently fail or throw.

**How to avoid:**
- Resolve the sidecar path from the **executable's own directory** using a single-file-safe API (`AppContext.BaseDirectory` / the process main-module path), never `CurrentDirectory` or `Assembly.Location`.
- On startup, *verify writability* of that directory; if it's read-only (USB write-protected, locked folder), fail with a clear message or fall back to a defined user-writable location — and tell the user where the config lives. Never silently lose bindings.
- Handle missing/corrupt/locked config explicitly (first-run create, corrupt → back up and warn, not silently empty).
- Test launch from: USB path, a shortcut with a different "Start in", the Run dialog, and a read-only folder — these are the real deployment modes.

**Warning signs:**
- Any use of relative paths or `CurrentDirectory` for the config.
- Config "resets" when launched a different way or from a different location.
- No write-permission check at startup; save failures swallowed.
- Only ever launched by F5/double-click from the build output folder.

**Phase to address:**
Config-persistence phase (path resolution + writability check + corrupt-handling). Verify in the packaging/portability test pass alongside Pitfall 1.

---

## Technical Debt Patterns

| Shortcut | Immediate Benefit | Long-term Cost | When Acceptable |
|----------|-------------------|----------------|-----------------|
| Do macro work / image match inside the hook callback | Less threading code | Hook silently dropped under load → panic key dies (safety failure) | **Never** |
| Image match takes argmax without a strict threshold + ambiguity check | Faster to demo "it clicks" | Confident wrong clicks corrupt QA runs — violates the product's hard rule | **Never** |
| Check abort flag only between steps; delays as one blocking sleep | Simpler engine loop | Runaway long-step/long-delay sequence cannot be panicked | **Never** |
| Relative / `CurrentDirectory` config path | Trivial to write | Bindings vanish when run portably (the entire use case) | Never for the real config; only throwaway prototypes |
| Default/system DPI awareness (don't declare it) | No manifest fiddling | Silent coordinate virtualization → off-by-scale clicks, broken image search | Never — set awareness before any window/capture |
| Detect numpad triggers by VK only | Less keyboard plumbing | NumLock-state-dependent triggers; clobbers normal numpad typing | Never (explicit PROJECT.md concern) |
| Test only on dev machine / dev OS build | Fast iteration | Pitfalls 1, 2, 6, 7, 10 all hide here and surface only on the locked-down target | Early prototyping only — must gate releases on a 1607 locked-down image |
| Single-file with native self-extract to %TEMP% | Easiest packaging | AppLocker DLL-rule block; slow first call; old-CRT/temp issues on LTSB | Only if validated on the actual locked-down image |

## Integration Gotchas

| Integration | Common Mistake | Correct Approach |
|-------------|----------------|------------------|
| `SetWindowsHookEx` (LL keyboard/mouse) | Real work in callback; assume it stays registered | Thin callback → worker; watchdog + auto re-arm; visible "hooks lost" state |
| `SendInput` | Treat success as "input delivered"; ignore UIPI | Tag with `dwExtraInfo` sentinel; detect higher-integrity target and abort loudly; success ≠ delivered |
| Win32 high-DPI APIs | Call `SetProcessDpiAwarenessContext` unconditionally on 1607 | Feature-detect; fall back to 1607-available DPI API; declare awareness before any UI |
| OpenCV/template match | Use best-match location unconditionally | Strict threshold + runner-up ambiguity rejection + abort-on-miss; click matched region's anchor |
| .NET single-file packaging | `Assembly.Location` / `CurrentDirectory` for sidecar; native self-extract | `AppContext.BaseDirectory`; avoid temp self-extraction or validate it on target |
| Corporate AppLocker / AV / SmartScreen | Assume "copy and run"; test as admin without MotW | Validate on locked-down image with MotW; signing/allow-rule strategy decided in Phase 0 |

## Performance Traps

| Trap | Symptoms | Prevention | When It Breaks |
|------|----------|------------|----------------|
| Hook callback exceeds `LowLevelHooksTimeout` | Hotkeys/panic "randomly stop"; correlates with load | Callback only enqueues; everything else off-thread | Under any real macro/image work, or first-call JIT/GC |
| Full-screen image search every step / large templates | Sluggish sequences; slow callback if (wrongly) in hook | Limit search region; size templates sensibly; search off the hook thread | Big screens / multi-monitor / many image steps |
| Continuous background polling instead of event-driven hooks | High idle CPU; battery/thermal; tester closes the tool | Event-driven hooks; idle near-zero (tool runs all day per constraints) | Always-on all-day usage (the stated usage pattern) |
| First-keystroke latency (JIT/single-file extract) | First trigger after launch slow or missed; early hook timeout | Warm up hook/macro/image path at startup | Right after launch — exactly when a tester first tests a binding |

## Security Mistakes

| Mistake | Risk | Prevention |
|---------|------|------------|
| Behaving like (and being flagged as) a keylogger/injector | Corporate AV/EDR quarantine; the tool can't run; possible policy violation for the user | Validate AV/EDR behavior on the target early; document intended use; consider signing; no broad keystroke logging |
| Logging captured keystrokes / typed text to disk | Sensitive data (passwords typed during QA) written to a portable, possibly USB-resident file | Don't persist captured input; if diagnostics needed, redact and make opt-in/ephemeral |
| Sidecar config on USB carrying bindings/text between machines | Config (incl. typed-text steps) leaks org data across machines | Treat config as potentially sensitive; document; avoid storing secrets in steps |
| Assuming standard-user = safe to ignore integrity boundaries | Misleads users into thinking it can drive admin tools; UIPI silently no-ops | Explicit integrity detection + loud abort (Pitfall 2); document the boundary |

## UX Pitfalls

| Pitfall | User Impact | Better Approach |
|---------|-------------|-----------------|
| Silent failure (UIPI no-op, dropped hook, sub-threshold image, drifted coord) | Tester trusts a sequence that did nothing or the wrong thing; corrupted QA results | Fail *loudly and specifically*; never "succeed" silently on a non-effect |
| No visible hook/armed status in tray | Tester can't tell the tool is dead or hooks were dropped | Tray state: armed / hooks-lost / running / aborted, with re-arm |
| Image-click abort without a reason | Tester thinks the feature is flaky, not that the target was absent/ambiguous | Report match score + runner-up + "not found vs ambiguous"; calibratable threshold |
| Bare numpad trigger eats normal typing | Tester can't type numbers into the app under test | Per-binding modifier required; only swallow on full combo match; pass bare numpad through |
| Panic key doesn't visibly confirm the abort | Tester keeps mashing it, unsure if it worked; may keep panicking into next action | Immediate, visible "ABORTED" feedback + guaranteed modifier release |
| Absolute-coordinate steps presented as reliable | Sequences silently rot across layouts; trust erodes | Position image-click as the robust path; warn on capture-context drift |

## "Looks Done But Isn't" Checklist

- [ ] **Launch:** Often missing — *never tested on the locked-down LTSB 1607 image, copied with MotW, from a USB path*. Verify it launches there, not just in dev.
- [ ] **Hooks:** Often missing — *survival under sustained load and during a long sequence*. Verify hotkeys/panic still fire after heavy use and that a dropped hook auto-re-arms.
- [ ] **Panic:** Often missing — *preemption of the worst case (tight loop / long delay / image-search loop) and modifier release on abort*. Verify against a deliberately runaway sequence; verify no stuck Ctrl/Alt/Shift afterward.
- [ ] **Image-click:** Often missing — *abort on absent target and on ambiguous (close runner-up) match*. Verify it does NOT click when the target is gone or when two regions match similarly.
- [ ] **DPI/multimon:** Often missing — *correctness at 125%/150% scaling and on a non-primary monitor*. Verify capture→click round-trips on a scaled, multi-monitor setup.
- [ ] **Numpad:** Often missing — *consistency with NumLock off, and bare numpad typing passes through untouched*. Verify both NumLock states and that `1000` still types into the app.
- [ ] **UIPI:** Often missing — *behavior against an elevated/admin target*. Verify it aborts loudly, not silently no-ops.
- [ ] **Config:** Often missing — *persistence when run from USB / shortcut / read-only folder*. Verify bindings survive and a read-only location fails clearly.
- [ ] **Runtime:** Often missing — *clean 1607 VM run with no preinstalled runtime/updates*. Verify no missing-API/missing-CRT/missing-DLL on first launch.

## Recovery Strategies

| Pitfall | Recovery Cost | Recovery Steps |
|---------|---------------|----------------|
| Unsigned exe blocked on target (P1) | HIGH | Obtain real target image; pursue signing cert and/or IT allow-rule; switch packaging to avoid temp self-extract; re-validate |
| UIPI silent no-op (P2) | LOW–MEDIUM | Add integrity-level detection + loud abort; document boundary (no code path can bypass within constraints) |
| Hook silently dropped (P3) | MEDIUM | Refactor callback to thin+worker; add watchdog/re-arm; pre-warm — touches hook architecture if found late |
| Feedback loop (P4) | LOW–MEDIUM | Add `dwExtraInfo` sentinel + gate detection during playback |
| False-positive click (P5) | MEDIUM | Add strict threshold + runner-up ambiguity rejection + abort-on-miss; recalibrate on target; audit any corrupted QA runs already produced |
| DPI/coord mismatch (P6/P7) | MEDIUM | Declare Per-Monitor-V2 (or 1607 fallback); unify coordinate space; add capture-context drift detection |
| Panic doesn't preempt (P8) | MEDIUM–HIGH | Move panic to lean hook thread; intra-step abort checks; guaranteed modifier release — engine rework if found late |
| NumLock/numpad clobber (P9) | LOW–MEDIUM | Switch to scancode+extended-flag matching; selective swallow on full combo only |
| Runtime/API on 1607 (P10) | MEDIUM–HIGH | Feature-detect/fallback APIs; re-pin runtime; add 1607 VM release gate (stack change if found late) |
| Config path wrong portably (P11) | LOW | Switch to `AppContext.BaseDirectory`; add writability check + clear failure/fallback |

## Pitfall-to-Phase Mapping

| Pitfall | Prevention Phase | Verification |
|---------|------------------|--------------|
| P1 Unsigned exe blocked | Phase 0 spike + packaging/release | Hello-world launches on real locked-down 1607 image, MotW-tagged, from USB |
| P2 UIPI silent no-op | Phase 0 (boundary) + input-injection / image-click | Sequence aimed at an elevated app aborts loudly with a specific message |
| P3 Hook silently dropped | Global-hook engine | Hotkeys/panic still fire after sustained load & during a long sequence; auto re-arm proven |
| P4 Feedback loop | Input-injection + trigger-detection (jointly) | A sequence that types a trigger character does not retrigger itself |
| P5 False-positive click | Image-click | Does not click when target absent; aborts on close runner-up; score logged |
| P6 DPI/multimon mismatch | Bootstrap (awareness) + capture/image-click | Capture→click round-trip correct at 150% scaling on non-primary monitor |
| P7 Absolute-coord drift | Click-capture + image-click | Drift warning fires when resolution/layout differs from capture context |
| P8 Panic no preempt | Macro-engine + panic-key (jointly) | Panic stops a tight-loop / long-delay sequence within ms; no stuck modifiers |
| P9 NumLock/numpad clobber | Trigger-detection | Trigger fires in both NumLock states; bare numpad typing passes through |
| P10 1607 runtime/API | Phase 0 spike + release gate | Clean unpatched 1607 VM runs build with no missing API/CRT/DLL |
| P11 Config path portable | Config-persistence | Bindings persist from USB/shortcut launch; read-only folder fails clearly |

## Sources

- Microsoft Learn — LowLevelKeyboardProc / LowLevelMouseProc (hook timeout, silent removal, Win10 1000 ms cap, dedicated-thread guidance): https://learn.microsoft.com/en-us/windows/win32/winmsg/lowlevelkeyboardproc , https://learn.microsoft.com/en-us/windows/win32/winmsg/lowlevelmouseproc — HIGH
- Microsoft Learn / MSDN forums — SendInput fails due to UIPI/integrity; failure not reported by return value or GetLastError; UIAccess requires signing + secure location: https://learn.microsoft.com/en-us/archive/msdn-technet-forums/b68a77e7-cd00-48d0-90a6-d6a4a46a95aa ; UIPI in UI automation: https://learn.microsoft.com/en-us/troubleshoot/power-platform/power-automate/desktop-flows/ui-automation/uipi-issues — HIGH
- .NET 8 supported OS (Windows 10 1607 Enterprise listed as minimum-tier; behavioral parity not guaranteed): https://github.com/dotnet/core/blob/main/release-notes/8.0/supported-os.md — HIGH
- Microsoft Learn — single-file deployment / use `AppContext.BaseDirectory`, native self-extract to `%TEMP%\.net`: https://learn.microsoft.com/en-us/dotnet/core/deploying/single-file/overview ; extraction path issues: https://github.com/dotnet/core/issues/8670 — HIGH
- Microsoft Learn — AppLocker rules apply to all PE files regardless of extension; no publisher rule for unsigned; standard users lack write to trusted locations: https://learn.microsoft.com/en-us/windows/security/application-security/application-control/app-control-for-business/applocker/working-with-applocker-rules — HIGH
- Microsoft Learn — High-DPI desktop development; Per-Monitor-V2 / `SetProcessDpiAwarenessContext`; coordinate virtualization under wrong awareness; multi-monitor virtual desktop: https://learn.microsoft.com/en-us/windows/win32/hidpi/high-dpi-desktop-application-development-on-windows ; 1703 high-DPI improvements (API minimum-build context): https://blogs.windows.com/windowsdeveloper/2017/04/04/high-dpi-scaling-improvements-desktop-applications-windows-10-creators-update/ — HIGH
- PyImageSearch / OpenCV Q&A — matchTemplate always returns a best location; needs explicit threshold; false positives from similar regions / background / no rotation-scale invariance: https://pyimagesearch.com/2021/03/22/opencv-template-matching-cv2-matchtemplate/ ; https://forum.opencv.org/t/false-positive-in-template-matching/525 — MEDIUM-HIGH
- AutoHotkey community — stuck modifiers after Send/abort, dedicated panic/release hotkey, hook interruption: https://www.autohotkey.com/boards/viewtopic.php?t=81667 ; https://www.autohotkey.com/board/topic/48908-how-do-i-stop-a-runaway-script-panic-button/ — MEDIUM (community post-mortems, cross-referenced with Win32 hook docs)
- Microsoft Learn — global hooks getting lost / unhooked after repeated timeouts: https://www.sysadmins.lv/retired-msft-blogs/alejacma/global-hooks-getting-lost-on-windows-7.aspx — MEDIUM-HIGH

---
*Pitfalls research for: portable Windows background hotkey-macro / input-automation tool for QA (standard user, no admin, Win10 Enterprise 2016 LTSB / 1607)*
*Researched: 2026-05-18*
