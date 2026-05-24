# Dev box setup

Build prerequisites for compiling `WinMouse.exe` on a Windows dev box.
The target Win10 1607 LTSB machine needs NONE of this — it only ever
receives the compiled exe + the sidecar `winmouse.config.json`.

## Install AutoHotkey v2

```powershell
winget install --id AutoHotkey.AutoHotkey -e
```

Default install lands at `C:\Program Files\AutoHotkey\` (admin install)
or `%LOCALAPPDATA%\Programs\AutoHotkey\` (user-scope install, e.g.
when winget falls back). `build.bat` reads `AHK_HOME`; set it to point
at the directory that contains `AutoHotkey64.exe`:

```powershell
$env:AHK_HOME = 'C:\Users\<you>\AppData\Local\Programs\AutoHotkey\v2'
```

## Install the Ahk2Exe compiler

The AHK v2 installer does NOT bundle `Ahk2Exe.exe` by default. Either:

- Launch AutoHotkey Dash → "Install Ahk2Exe", or
- Download the zip from
  https://github.com/AutoHotkey/Ahk2Exe/releases/latest
  and extract `Ahk2Exe.exe` into `%AHK_HOME%\Compiler\`.

Microsoft Defender frequently flags the `Ahk2Exe*.zip` as
"potentially unwanted software" (false positive — Ahk2Exe is a PE
patcher). Add a folder exclusion for `%AHK_HOME%` before downloading:

```powershell
Add-MpPreference -ExclusionPath "$env:AHK_HOME"
```

## Build

```powershell
.\build.bat
```

## Known `build.bat` issues (workarounds)

1. **`AddResource` paths resolve script-relative.** The
   `;@Ahk2Exe-AddResource icons\…` directives in `src\WinMouse.ahk`
   are resolved relative to the script's directory (`src\`), not
   project root. Create a junction so the icons can be found:

   ```powershell
   New-Item -ItemType Junction -Path src\icons -Target icons
   ```

2. **Output lands in `src\`.** Ahk2Exe writes `/out "WinMouse.exe"`
   relative to the script's directory, so the binary appears at
   `src\WinMouse.exe`. `build.bat` then reports "BUILD FAILED" because
   it checks for the exe at project root. Move it after each build:

   ```powershell
   Move-Item src\WinMouse.exe WinMouse.exe -Force
   ```

## ARM64 Windows note

The compiled `WinMouse.exe` is x64. On ARM64 Windows 11 it runs via
x64 emulation, which is fine for editing/syntax-checking but is NOT
authoritative for hook timing, `SendInput` behavior, or `FindText`
reliability. Final QA must run on the real x64 Win10 LTSB target via
`docs\PHASE*-TEST-PROTOCOL.md`.
