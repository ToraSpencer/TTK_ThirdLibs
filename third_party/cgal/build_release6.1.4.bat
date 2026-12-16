@echo off
setlocal

rem Install CGAL 6.1.4 (header-only) into <repo>\install\cgal.
rem
rem CGAL 6.x core is header-only; "install" means merging every package's
rem headers into one include\CGAL tree plus the CGALConfig.cmake machinery
rem into libs\cmake\CGAL. No compilation happens here - the configure step
rem only validates that the dependencies (GMP, MPFR, Boost, Eigen) resolve,
rem so consumers can find_package(CGAL) against install\cgal later.
rem
rem GMP/MPFR are MinGW-built DLLs; their import libraries live under libs\
rem as libgmp.dll.a / libmpfr.dll.a, and the MSVC generator's find_library
rem does not recognize the .dll.a suffix, so the CGAL FindGMP/FindMPFR
rem cache variables are preset explicitly.
rem
rem Requires: install\gmp, install\mpfr, install\boost, install\eigen
rem (run their build scripts first - build_all_release.bat does this).

for %%I in ("%~dp0..\..") do set "ROOT=%%~fI"
for %%I in ("%~dp0cgal6.1.4") do set "SRC=%%~fI"
set "BUILD=%ROOT%\build\cgal-release"
set "PREFIX=%ROOT%\install\cgal"
set "GMP_PREFIX=%ROOT%\install\gmp"
set "MPFR_PREFIX=%ROOT%\install\mpfr"
set "BOOST_INC=%ROOT%\install\boost\include"
set "EIGEN_DIR=%ROOT%\install\eigen\share\eigen3\cmake"
set "CONFIG=Release"

if not exist "%SRC%\CMakeLists.txt" (
  echo [FAILED] CGAL source not found: "%SRC%"
  echo   Fetch submodules first - see repo README section 2.
  exit /b 1
)
if not exist "%GMP_PREFIX%\libs\libgmp.dll.a" (
  echo [FAILED] GMP is not installed at "%GMP_PREFIX%".
  echo   - run third_party\gmp\build_release6.3.0.bat first.
  exit /b 1
)
if not exist "%MPFR_PREFIX%\libs\libmpfr.dll.a" (
  echo [FAILED] MPFR is not installed at "%MPFR_PREFIX%".
  echo   - run third_party\mpfr\build_release4.2.2.bat first.
  exit /b 1
)
if not exist "%BOOST_INC%\boost\version.hpp" (
  echo [FAILED] Boost headers not found at "%BOOST_INC%".
  echo   Run third_party\boost\build_release1.89.0.bat first.
  exit /b 1
)
where cmake >nul 2>nul
if errorlevel 1 (
  echo [FAILED] cmake was not found in PATH.
  exit /b 1
)

echo [1/2] Configuring CGAL 6.1.4 (%CONFIG%)...
cmake -S "%SRC%" -B "%BUILD%" -G "Visual Studio 17 2022" -A x64 ^
  -DCMAKE_INSTALL_PREFIX="%PREFIX%" ^
  -DCGAL_INSTALL_LIB_DIR="libs" ^
  -DGMP_INCLUDE_DIR="%GMP_PREFIX%\include" ^
  -DGMP_LIBRARY_RELEASE="%GMP_PREFIX%\libs\libgmp.dll.a" ^
  -DGMP_LIBRARY_DEBUG="%GMP_PREFIX%\libs\libgmp.dll.a" ^
  -DMPFR_INCLUDE_DIR="%MPFR_PREFIX%\include" ^
  -DMPFR_LIBRARIES="%MPFR_PREFIX%\libs\libmpfr.dll.a" ^
  -DBOOST_INCLUDEDIR="%BOOST_INC%" ^
  -DBOOST_NO_SYSTEM_PATHS=ON ^
  -DEigen3_DIR="%EIGEN_DIR%"
if errorlevel 1 (
  echo [FAILED] CGAL configure failed. Scroll up for the CMake error.
  exit /b 1
)

echo [2/2] Installing CGAL 6.1.4 headers and CMake config (%CONFIG%)...
cmake --build "%BUILD%" --config %CONFIG% --target install
if errorlevel 1 (
  echo [FAILED] CGAL install failed.
  exit /b 1
)

if not exist "%PREFIX%\include\CGAL" (
  echo [FAILED] CGAL install finished but %PREFIX%\include\CGAL is missing.
  exit /b 1
)
if not exist "%PREFIX%\libs\cmake\CGAL\CGALConfig.cmake" (
  echo [FAILED] CGALConfig.cmake not found at %PREFIX%\libs\cmake\CGAL.
  exit /b 1
)

echo [OK] CGAL 6.1.4 %CONFIG% installed to "%PREFIX%"
endlocal
