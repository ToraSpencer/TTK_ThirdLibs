@echo off
setlocal

rem Build and install all third-party libraries (Release, x64) into <repo>\install.

cd /d "%~dp0"
set "FAILED=0"

rem Do not name the exit-code variable "RC": every child process inherits it,
rem and CMake treats the RC environment variable as the Windows resource
rem compiler path ("Could not find the compiler specified in the environment
rem variable RC"), so every library after the first would fail to configure.

echo ========================================
echo Building all third-party libraries
echo Configuration: Release, x64
echo ========================================
echo.

echo [1/8] Boost 1.89.0 ...
call third_party\boost\build_release1.89.0.bat
set "EXIT_CODE=%errorlevel%"
if not "%EXIT_CODE%"=="0" (
  echo [WARN] Boost 1.89.0 failed with exit code %EXIT_CODE%
  set "FAILED=1"
)
echo.

echo [2/8] Eigen 3.4.0 ...
call third_party\eigen\build_release3.4.0.bat
set "EXIT_CODE=%errorlevel%"
if not "%EXIT_CODE%"=="0" (
  echo [WARN] Eigen 3.4.0 failed with exit code %EXIT_CODE%
  set "FAILED=1"
)
echo.

echo [3/8] OpenMesh 7.0 ...
call third_party\openmesh\build_release7.0.bat
set "EXIT_CODE=%errorlevel%"
if not "%EXIT_CODE%"=="0" (
  echo [WARN] OpenMesh 7.0 failed with exit code %EXIT_CODE%
  set "FAILED=1"
)
echo.

echo [4/8] Google Test 1.5.0 ...
call third_party\gtest\build_release1.5.0.bat
set "EXIT_CODE=%errorlevel%"
if not "%EXIT_CODE%"=="0" (
  echo [WARN] Google Test 1.5.0 failed with exit code %EXIT_CODE%
  set "FAILED=1"
)
echo.

echo [5/8] Dear ImGui 1.93.0 ...
call third_party\imgui\build_release1.93.0.bat
set "EXIT_CODE=%errorlevel%"
if not "%EXIT_CODE%"=="0" (
  echo [WARN] Dear ImGui 1.93.0 failed with exit code %EXIT_CODE%
  set "FAILED=1"
)
echo.

echo [6/8] GLFW 3.4.0 ...
call third_party\glfw\build_release.bat
set "EXIT_CODE=%errorlevel%"
if not "%EXIT_CODE%"=="0" (
  echo [WARN] GLFW 3.4.0 failed with exit code %EXIT_CODE%
  set "FAILED=1"
)
echo.

echo [7/8] glad (libigl-glad @ 651a4251) ...
call third_party\glad\build_release.bat
set "EXIT_CODE=%errorlevel%"
if not "%EXIT_CODE%"=="0" (
  echo [WARN] glad failed with exit code %EXIT_CODE%
  set "FAILED=1"
)
echo.

echo [8/8] libigl 2.6.4 ...
call third_party\libigl\build_release2.6.4.bat
set "EXIT_CODE=%errorlevel%"
if not "%EXIT_CODE%"=="0" (
  echo [WARN] libigl 2.6.4 failed with exit code %EXIT_CODE%
  set "FAILED=1"
)
echo.

if "%FAILED%"=="1" (
  echo [FAILED] Some libraries failed to build. Scroll up for the CMake/MSBuild error.
  echo   Common causes: CMake too old or too new, missing Visual Studio 2022
  echo   "Desktop development with C++" workload, or an unfetched submodule.
  pause
  exit /b 1
)

echo [OK] All libraries installed to "%~dp0install"
endlocal

pause
