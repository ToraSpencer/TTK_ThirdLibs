@echo off
setlocal

rem Build and install GLFW 3.4.0 (x64, Debug, static lib) into <repo>\debug_install\glfw
rem
rem Consumed by TTTML 的 libigl 3D 查看器（igl::opengl::glfw::Viewer 需要链接 glfw3）。
rem Examples/tests/docs 全部关闭以压缩构建面；并行度 2：本机 8GB 内存上限（2026-12-01 教训）。

for %%I in ("%~dp0..\..") do set "ROOT=%%~fI"
for %%I in ("%~dp0glfw3.4.0") do set "SRC=%%~fI"
set "BUILD=%ROOT%\build\glfw-debug"
set "PREFIX=%ROOT%\debug_install\glfw"
set "CONFIG=Debug"

where cmake >nul 2>nul
if errorlevel 1 (
  echo [ERROR] cmake was not found in PATH.
  exit /b 1
)
if not exist "%SRC%\CMakeLists.txt" (
  echo [ERROR] GLFW source not found: "%SRC%"
  echo         Fetch submodules first - see repo README section 2.
  exit /b 1
)

rem The install step creates include\ and lib\ on success; do not pre-create them,
rem so a failed build leaves no misleading empty install directory.

echo [1/2] Configuring GLFW 3.4.0 (%CONFIG%, x64, static)...
cmake -S "%SRC%" -B "%BUILD%" -G "Visual Studio 17 2022" -A x64 ^
  -DCMAKE_INSTALL_PREFIX="%PREFIX%" ^
  -DCMAKE_CXX_FLAGS="/utf-8 /DWIN32" ^
  -DGLFW_BUILD_EXAMPLES=OFF ^
  -DGLFW_BUILD_TESTS=OFF ^
  -DGLFW_BUILD_DOCS=OFF ^
  -DGLFW_VULKAN_STATIC=OFF ^
  -DGLFW_INSTALL=ON
if errorlevel 1 exit /b 1

echo [2/2] Building and installing GLFW 3.4.0 (%CONFIG%)...
cmake --build "%BUILD%" --config %CONFIG% --parallel 2 --target install
if errorlevel 1 exit /b 1

rem GLFW installs libraries below "lib" (GNUInstallDirs); normalize to "libs"
rem to keep the layout consistent with the other libraries in this repository.
if exist "%PREFIX%\lib" (
  xcopy /E /I /Y "%PREFIX%\lib" "%PREFIX%\libs" >nul
  rmdir /S /Q "%PREFIX%\lib"
)

echo [OK] GLFW 3.4.0 %CONFIG% installed to "%PREFIX%"
endlocal
