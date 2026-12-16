@echo off
setlocal EnableExtensions
cd /d "%~dp0"
title Setup: fetch submodules and build libigl tutorials

rem ============================================================
rem One-shot bootstrap for a fresh clone on a new machine:
rem   [1/2] fetch every submodule (reuses fetch_all_submodules.bat)
rem   [2/2] build the libigl tutorials (reuses build_all_tutorial.bat)
rem
rem Prerequisites, checked below:
rem   - Git for Windows (git + bash)
rem   - CMake in PATH
rem   - Visual Studio 2022 with the MSVC x64 toolset
rem The first run downloads the submodules from the network.
rem
rem Optional argument: MSVC compile parallelism for the tutorial
rem build. build_all_tutorial.bat defaults to 2 because a full-core
rem compile exhausted an 8 GB machine; on a machine with more RAM
rem run e.g.:   setup_and_build_tutorial.bat 8
rem ============================================================

rem ---------- Preflight: git + cmake ----------
where git >nul 2>nul
if errorlevel 1 (
  echo [FAILED] git was not found. Install Git for Windows and re-run.
  goto :fail
)
where cmake >nul 2>nul
if errorlevel 1 (
  echo [FAILED] cmake was not found. Install CMake and re-run.
  goto :fail
)

rem ---------- Preflight: VS2022 with the MSVC x64 toolset ----------
set "VSWHERE=%ProgramFiles(x86)%\Microsoft Visual Studio\Installer\vswhere.exe"
if not exist "%VSWHERE%" (
  echo [FAILED] vswhere.exe not found - Visual Studio 2022 is required
  echo   with the "Desktop development with C++" workload (MSVC x64).
  goto :fail
)
set "VSDIR="
"%VSWHERE%" -latest -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath > "%TEMP%\ttk_vswhere.txt" 2>nul
if errorlevel 1 goto :vs_fail
for /f "usebackq delims=" %%P in ("%TEMP%\ttk_vswhere.txt") do set "VSDIR=%%P"
del "%TEMP%\ttk_vswhere.txt" >nul 2>nul
if not defined VSDIR goto :vs_fail
echo     VS2022 found: %VSDIR%

rem ---------- Optional parallelism argument ----------
if not "%~1"=="" (
  echo %~1| findstr /r /c:"^[0-9][0-9]*$" >nul
  if errorlevel 1 (
    echo [FAILED] Argument "%~1" is not a number - expected the MSVC
    echo   compile parallelism, e.g. 8.
    goto :fail
  )
  set "TUTORIAL_PARALLEL=%~1"
)

rem ---------- Fetch, then build ----------
set "TTK_NO_PAUSE=1"

echo.
echo [1/2] Fetching all submodules ...
echo ============================================================
call "%~dp0fetch_all_submodules.bat"
if errorlevel 1 (
  echo.
  echo [FAILED] Submodule fetch failed - see the output above.
  goto :fail
)

echo.
echo [2/2] Building libigl tutorials ...
echo ============================================================
call "%~dp0build_all_tutorial.bat"
if errorlevel 1 (
  echo.
  echo [FAILED] Tutorial build failed - see the output above.
  goto :fail
)

echo.
echo ============================================================
echo [OK] All submodules fetched and the libigl tutorials are built
echo      into %~dp0tutorial\libigl_tutorial\bin
echo ============================================================
set "EXIT_CODE=0"
goto :done

:vs_fail
echo [FAILED] No Visual Studio 2022 with the MSVC x64 toolset found.
echo   Install VS2022 with the "Desktop development with C++" workload
echo   and re-run this script.
goto :done

:fail
echo.
echo ============================================================
echo [FAILED] Setup failed - fix the issue reported above and re-run.
echo ============================================================
set "EXIT_CODE=1"
goto :done

:done
echo.
echo Press any key to close this window ...
pause >nul
endlocal & exit /b %EXIT_CODE%
