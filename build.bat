@echo off
REM ==========================================================================
REM  WinMouse Feasibility Spike -- single-command build  (Phase 0, PKG-01)
REM --------------------------------------------------------------------------
REM  Runs on a WINDOWS BUILD BOX only. The locked-down Win10 1607 LTSB target
REM  needs NONE of this toolchain -- it only ever receives the compiled exe.
REM  This cannot be built on the Linux dev box (no AHK, no Wine).
REM
REM  AHK_HOME = the AutoHotkey v2 install directory. Override it for a
REM  portable-zip AHK layout (same relative structure: AutoHotkey64.exe in
REM  the root, Ahk2Exe.exe under Compiler\). Default below is the standard
REM  installer path.
REM
REM    set "AHK_HOME=D:\portable\AutoHotkey_2.0.26" && build.bat
REM
REM  Ahk2Exe embeds the v2 interpreter + this script as an RCDATA resource
REM  into the AutoHotkey64 base, producing a single self-contained PE that
REM  requires nothing pre-installed (the PKG-01 evidence).
REM
REM  /compress 0  -> NO MPRESS/UPX packer. Packers raise AV heuristics; we
REM  keep the spike binary plain so an AppLocker/SmartScreen/AV policy block
REM  is not misread as a packer false-positive.
REM
REM  The /base AutoHotkey64.exe MAJOR VERSION MUST match the v2 script -- use
REM  the v2 (not v1) AutoHotkey64.exe base.
REM ==========================================================================

if "%AHK_HOME%"=="" set "AHK_HOME=C:\Program Files\AutoHotkey"

set "AHK2EXE=%AHK_HOME%\Compiler\Ahk2Exe.exe"
set "BASE=%AHK_HOME%\AutoHotkey64.exe"

REM  Delete any prior artifact first so a stale exe can never be misreported
REM  as a fresh "BUILD OK" if Ahk2Exe exits 0 without regenerating it (or
REM  writes to a different path because of an unexpected base layout). The
REM  operator transfers and runs THIS exact file -- a stale binary silently
REM  invalidates the on-target Phase-0 evidence.
if exist "WinMouse-spike.exe" del /q "WinMouse-spike.exe"

"%AHK2EXE%" /in "src\spike\feasibility.ahk" /out "WinMouse-spike.exe" /base "%BASE%" /compress 0

if errorlevel 1 goto :failed
if not exist "WinMouse-spike.exe" (
    echo.
    echo BUILD FAILED. Ahk2Exe returned 0 but WinMouse-spike.exe was not
    echo produced ^(check %%AHK_HOME%% points at a v2 install, not v1 -- a v1
    echo layout has a different base/compiler path^).
    exit /b 1
)

echo.
echo BUILD OK -- emitted WinMouse-spike.exe
echo Transfer it to the target via the realistic channel ^(download/USB^) so
echo Mark-of-the-Web is realistic, then follow docs\PHASE0-TEST-PROTOCOL.md.
exit /b 0

:failed
echo.
echo BUILD FAILED. Check that AHK_HOME points at an AutoHotkey v2 install
echo ^(expected: "%AHK2EXE%" and "%BASE%"^).
exit /b 1
