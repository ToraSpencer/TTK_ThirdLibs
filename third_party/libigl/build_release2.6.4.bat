@echo off
setlocal

rem Build and install libigl 2.6.4 (x64, Release, core+opengl+glfw) into <repo>\install\libigl
rem
rem Core+OpenGL+GLFW build: enables igl::opengl and igl::glfw modules so that
rem igl::opengl::glfw::Viewer (3D mesh viewer) is available downstream. glad and
rem GLFW are redirected to the pinned submodules, Eigen (header-only) as well,
rem so the configure step performs no network access.
rem Parallelism is capped at 2: a full-core MSVC compile exceeds this machine's
rem 8 GB RAM (the build shell was killed by memory pressure on 2026-12-01).

for %%I in ("%~dp0..\..") do set "ROOT=%%~fI"
for %%I in ("%~dp0libigl2.6.4") do set "SRC=%%~fI"
set "BUILD=%ROOT%\build\libigl-release"
set "PREFIX=%ROOT%\install\libigl"
set "CONFIG=Release"

where cmake >nul 2>nul
if errorlevel 1 (
  echo [ERROR] cmake was not found in PATH.
  exit /b 1
)
if not exist "%SRC%\CMakeLists.txt" (
  echo [ERROR] libigl source not found: "%SRC%"
  echo         Fetch submodules first - see repo README section 2.
  exit /b 1
)

rem The install step creates include/ and libs/ on success; do not pre-create them,
rem so a failed build leaves no misleading empty install directory.

echo [1/2] Configuring libigl 2.6.4 (%CONFIG%, x64, core+opengl+glfw)...
cmake -S "%SRC%" -B "%BUILD%" -G "Visual Studio 17 2022" -A x64 ^
  -DCMAKE_INSTALL_PREFIX="%PREFIX%" ^
  -DCMAKE_CXX_FLAGS="/utf-8 /DWIN32" ^
  -DLIBIGL_BUILD_TUTORIALS=OFF ^
  -DLIBIGL_BUILD_TESTS=OFF ^
  -DLIBIGL_GLFW=ON ^
  -DLIBIGL_GLFW_TESTS=OFF ^
  -DLIBIGL_IMGUI=OFF ^
  -DLIBIGL_OPENGL=ON ^
  -DLIBIGL_EMBREE=OFF ^
  -DLIBIGL_STB=OFF ^
  -DLIBIGL_XML=OFF ^
  -DLIBIGL_SPECTRA=OFF ^
  -DLIBIGL_PREDICATES=OFF ^
  -DLIBIGL_CYCODEBASE=OFF ^
  -DLIBIGL_COPYLEFT_CORE=OFF ^
  -DLIBIGL_COPYLEFT_CGAL=OFF ^
  -DLIBIGL_COPYLEFT_COMISO=OFF ^
  -DLIBIGL_COPYLEFT_TETGEN=OFF ^
  -DLIBIGL_RESTRICTED_TRIANGLE=OFF ^
  -DLIBIGL_RESTRICTED_MATLAB=OFF ^
  -DLIBIGL_RESTRICTED_MOSEK=OFF ^
  "-DFETCHCONTENT_SOURCE_DIR_EIGEN=%ROOT%\third_party\eigen\eigen5.0.1" ^
  "-DFETCHCONTENT_SOURCE_DIR_GLAD=%ROOT%\third_party\glad\glad-651a4251" ^
  "-DFETCHCONTENT_SOURCE_DIR_GLFW=%ROOT%\third_party\glfw\glfw3.4.0"
if errorlevel 1 exit /b 1

echo [2/2] Building and installing libigl 2.6.4 (%CONFIG%)...
cmake --build "%BUILD%" --config %CONFIG% --parallel 2 --target install
if errorlevel 1 exit /b 1

rem libigl installs libraries below "lib" (GNUInstallDirs); normalize to "libs"
rem to keep the layout consistent with the other libraries in this repository.
if exist "%PREFIX%\lib" (
  xcopy /E /I /Y "%PREFIX%\lib" "%PREFIX%\libs" >nul
  rmdir /S /Q "%PREFIX%\lib"
)

rem Upstream only registers install rules for igl_core; igl_opengl / igl_glfw
rem (and the glad / glfw3 built via FetchContent) stay in the build directory.
rem Copy them into the prefix so install\libigl is self-contained: downstream
rem links igl + igl_opengl + igl_glfw + glad + glfw3 + OpenGL32 and includes
rem igl/opengl/glfw headers without needing the build tree.
xcopy /Y "%BUILD%\lib\%CONFIG%\igl_opengl.lib" "%PREFIX%\libs\" >nul || exit /b 1
xcopy /Y "%BUILD%\lib\%CONFIG%\igl_glfw.lib" "%PREFIX%\libs\" >nul || exit /b 1
xcopy /Y "%BUILD%\lib\%CONFIG%\glad.lib" "%PREFIX%\libs\" >nul || exit /b 1
xcopy /Y "%BUILD%\lib\%CONFIG%\glfw3.lib" "%PREFIX%\libs\" >nul || exit /b 1
rem libigl 2.6.4 has no include\igl\glfw directory: the GLFW module headers
rem live under include\igl\opengl\glfw and are copied by the xcopy below.
xcopy /E /I /Y "%SRC%\include\igl\opengl" "%PREFIX%\include\igl\opengl" >nul || exit /b 1

echo [OK] libigl 2.6.4 %CONFIG% installed to "%PREFIX%"
endlocal
