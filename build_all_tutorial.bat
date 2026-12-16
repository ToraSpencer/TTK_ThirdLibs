@echo off
setlocal

rem Build libigl 2.6.4 official tutorials (all chapters, Release, x64) into
rem <repo>\tutorial\libigl_tutorial.
rem
rem Every FetchContent dependency is redirected to a pinned submodule under
rem third_party\, so the configure step never downloads anything from the
rem network. Tests are disabled so that catch2 and the tests-data repository
rem are never fetched.
rem
rem Boost: the Boost superproject stores its boost\ header directory as a set
rem of git symlinks, which are never materialized on a Windows checkout. libigl
rem points CGAL's find_package(Boost) straight at the source tree, so this
rem script merges every library's public headers into a real boost\ directory
rem first - the same merge used by build_all_release.bat for install\boost.
rem Parallelism is capped at 2 by default: a full-core MSVC compile exceeds
rem this machine's 8 GB RAM (the build shell was killed by memory pressure
rem on 2026-12-01). Pre-set TUTORIAL_PARALLEL to override (more RAM allows
rem a higher value), e.g. "set TUTORIAL_PARALLEL=8" before running.

cd /d "%~dp0"

where cmake >nul 2>nul
if errorlevel 1 (
  echo [ERROR] cmake was not found in PATH.
  pause
  exit /b 1
)

set "SRC=%~dp0third_party\libigl\libigl2.6.4"
set "BUILD=%~dp0tutorial\libigl_tutorial"
set "BOOST_SRC=%~dp0third_party\boost\boost1.89.0"
set "SHIM=%~dp0third_party\boost\tutorial-fetch-shim"

if not exist "%SRC%\CMakeLists.txt" (
  echo [ERROR] libigl source not found: "%SRC%"
  echo         Fetch submodules first - see repo README section 2.
  pause
  exit /b 1
)

rem Materialize the boost\ header tree that a Windows checkout misses - see
rem the comment at the top. The merge is additive and idempotent; it does not
rem touch any tracked file in the submodule.
if not exist "%BOOST_SRC%\boost\version.hpp" (
  echo [1/3] Merging Boost public headers into the source tree...
  for /d %%L in ("%BOOST_SRC%\libs\*") do if exist "%%L\include\boost" xcopy /E /I /Y "%%L\include\boost" "%BOOST_SRC%\boost\" >nul
  for /d %%L in ("%BOOST_SRC%\libs\numeric\*") do if exist "%%L\include\boost" xcopy /E /I /Y "%%L\include\boost" "%BOOST_SRC%\boost\" >nul
  echo       done
)

rem The shim's CMakeLists backs libigl's boost recipe - see its header comment.
rem Expose the merged header tree under the shim root through a junction.
if not exist "%SHIM%\boost" mklink /J "%SHIM%\boost" "%BOOST_SRC%\boost"
if not exist "%SHIM%\boost\version.hpp" (
  echo [ERROR] Failed to create the shim junction "%SHIM%\boost".
  echo         Remove the stale junction manually and re-run this script.
  pause
  exit /b 1
)

echo [2/3] Configuring libigl tutorials (Release, x64)...
cmake -S "%SRC%" -B "%BUILD%" -G "Visual Studio 17 2022" -A x64 ^
  -DCMAKE_CXX_FLAGS="/utf-8 /DWIN32" ^
  -DLIBIGL_BUILD_TESTS=OFF ^
  -DLIBIGL_GLFW_TESTS=OFF ^
  "-DFETCHCONTENT_SOURCE_DIR_BOOST=%SHIM%" ^
  "-DFETCHCONTENT_SOURCE_DIR_CGAL=%~dp0third_party\cgal\cgal6.1.4" ^
  "-DFETCHCONTENT_SOURCE_DIR_CYCODEBASE=%~dp0third_party\cycodebase\cycodebase-e36f3cff" ^
  "-DFETCHCONTENT_SOURCE_DIR_EIGEN=%~dp0third_party\eigen\eigen5.0.1" ^
  "-DFETCHCONTENT_SOURCE_DIR_EMBREE=%~dp0third_party\embree\embree4.4.0" ^
  "-DFETCHCONTENT_SOURCE_DIR_GLAD=%~dp0third_party\glad\glad-651a4251" ^
  "-DFETCHCONTENT_SOURCE_DIR_GLFW=%~dp0third_party\glfw\glfw3.4.0" ^
  "-DFETCHCONTENT_SOURCE_DIR_IMGUI=%~dp0third_party\imgui\imgui1.85.0" ^
  "-DFETCHCONTENT_SOURCE_DIR_IMGUIZMO=%~dp0third_party\imguizmo\imguizmo-a2356726" ^
  "-DFETCHCONTENT_SOURCE_DIR_LIBIGL_IMGUI_FONTS=%~dp0third_party\libigl-imgui\libigl-imgui-7e1053e7" ^
  "-DFETCHCONTENT_SOURCE_DIR_LIBIGL_TUTORIAL_DATA=%~dp0third_party\libigl-tutorial-data\libigl-tutorial-data-644dd410" ^
  "-DFETCHCONTENT_SOURCE_DIR_PREDICATES=%~dp0third_party\predicates\predicates-decb7bc1" ^
  "-DFETCHCONTENT_SOURCE_DIR_SPECTRA=%~dp0third_party\spectra\spectra-bbdc521b" ^
  "-DFETCHCONTENT_SOURCE_DIR_STB=%~dp0third_party\stb\stb-f67165c2" ^
  "-DFETCHCONTENT_SOURCE_DIR_TETGEN=%~dp0third_party\tetgen\tetgen-e05aca7d" ^
  "-DFETCHCONTENT_SOURCE_DIR_TINYXML2=%~dp0third_party\tinyxml2\tinyxml2-d175e9de" ^
  "-DFETCHCONTENT_SOURCE_DIR_TRIANGLE=%~dp0third_party\triangle\triangle-62f02db9"
if errorlevel 1 (
  pause
  exit /b 1
)

echo [3/3] Building tutorials (Release)...
if not defined TUTORIAL_PARALLEL set "TUTORIAL_PARALLEL=2"
cmake --build "%BUILD%" --config Release --parallel %TUTORIAL_PARALLEL%
if errorlevel 1 (
  pause
  exit /b 1
)

echo [OK] libigl tutorials built into "%BUILD%\bin"
endlocal

rem Skip the pause when orchestrated by another script (TTK_NO_PAUSE=1);
rem keep it for the double-click entry so the window stays open.
if not defined TTK_NO_PAUSE pause
