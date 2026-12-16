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

echo [1/11] Boost 1.89.0 ...
call third_party\boost\build_release1.89.0.bat
set "EXIT_CODE=%errorlevel%"
if not "%EXIT_CODE%"=="0" (
  echo [WARN] Boost 1.89.0 failed with exit code %EXIT_CODE%
  set "FAILED=1"
)
echo.

echo [2/11] Eigen 3.4.0 ...
call third_party\eigen\build_release3.4.0.bat
set "EXIT_CODE=%errorlevel%"
if not "%EXIT_CODE%"=="0" (
  echo [WARN] Eigen 3.4.0 failed with exit code %EXIT_CODE%
  set "FAILED=1"
)
echo.

echo [3/11] OpenMesh 7.0 ...
call third_party\openmesh\build_release7.0.bat
set "EXIT_CODE=%errorlevel%"
if not "%EXIT_CODE%"=="0" (
  echo [WARN] OpenMesh 7.0 failed with exit code %EXIT_CODE%
  set "FAILED=1"
)
echo.

echo [4/11] Google Test 1.5.0 ...
call third_party\gtest\build_release1.5.0.bat
set "EXIT_CODE=%errorlevel%"
if not "%EXIT_CODE%"=="0" (
  echo [WARN] Google Test 1.5.0 failed with exit code %EXIT_CODE%
  set "FAILED=1"
)
echo.

echo [5/11] Dear ImGui 1.93.0 ...
call third_party\imgui\build_release1.93.0.bat
set "EXIT_CODE=%errorlevel%"
if not "%EXIT_CODE%"=="0" (
  echo [WARN] Dear ImGui 1.93.0 failed with exit code %EXIT_CODE%
  set "FAILED=1"
)
echo.

echo [6/11] GLFW 3.4.0 ...
call third_party\glfw\build_release.bat
set "EXIT_CODE=%errorlevel%"
if not "%EXIT_CODE%"=="0" (
  echo [WARN] GLFW 3.4.0 failed with exit code %EXIT_CODE%
  set "FAILED=1"
)
echo.

echo [7/11] glad (libigl-glad @ 651a4251) ...
call third_party\glad\build_release.bat
set "EXIT_CODE=%errorlevel%"
if not "%EXIT_CODE%"=="0" (
  echo [WARN] glad failed with exit code %EXIT_CODE%
  set "FAILED=1"
)
echo.

echo [8/11] libigl 2.6.4 ...
call third_party\libigl\build_release2.6.4.bat
set "EXIT_CODE=%errorlevel%"
if not "%EXIT_CODE%"=="0" (
  echo [WARN] libigl 2.6.4 failed with exit code %EXIT_CODE%
  set "FAILED=1"
)
echo.

echo [9/11] GMP 6.3.0 ...
call third_party\gmp\build_release6.3.0.bat
set "EXIT_CODE=%errorlevel%"
if not "%EXIT_CODE%"=="0" (
  echo [WARN] GMP 6.3.0 failed with exit code %EXIT_CODE%
  set "FAILED=1"
)
echo.

echo [10/11] MPFR 4.2.2 ...
call third_party\mpfr\build_release4.2.2.bat
set "EXIT_CODE=%errorlevel%"
if not "%EXIT_CODE%"=="0" (
  echo [WARN] MPFR 4.2.2 failed with exit code %EXIT_CODE%
  set "FAILED=1"
)
echo.

echo [11/11] CGAL 6.1.4 ...
call third_party\cgal\build_release6.1.4.bat
set "EXIT_CODE=%errorlevel%"
if not "%EXIT_CODE%"=="0" (
  echo [WARN] CGAL 6.1.4 failed with exit code %EXIT_CODE%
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
