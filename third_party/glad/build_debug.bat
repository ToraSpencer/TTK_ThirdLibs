@echo off
setlocal

rem Build and install glad (libigl-glad @ 651a4251, x64, Debug, static lib) into <repo>\debug_install\glad

for %%I in ("%~dp0..\..") do set "ROOT=%%~fI"
for %%I in ("%~dp0glad-651a4251") do set "SRC=%%~fI"
set "BUILD=%ROOT%\build\glad-debug"
set "PREFIX=%ROOT%\debug_install\glad"
set "CONFIG=Debug"

where cmake >nul 2>nul
if errorlevel 1 (
  echo [ERROR] cmake was not found in PATH.
  exit /b 1
)
if not exist "%SRC%\CMakeLists.txt" (
  echo [ERROR] glad source not found.
  exit /b 1
)

cmake -S "%SRC%" -B "%BUILD%" -G "Visual Studio 17 2022" -A x64 -DCMAKE_CXX_FLAGS="/utf-8 /DWIN32"
if errorlevel 1 exit /b 1
cmake --build "%BUILD%" --config %CONFIG% --parallel 2 --target glad
if errorlevel 1 exit /b 1

if not exist "%PREFIX%\include" mkdir "%PREFIX%\include"
if not exist "%PREFIX%\libs" mkdir "%PREFIX%\libs"
xcopy /E /I /Y "%SRC%\include\glad" "%PREFIX%\include\glad" >nul
xcopy /E /I /Y "%SRC%\include\KHR" "%PREFIX%\include\KHR" >nul
copy /Y "%BUILD%\%CONFIG%\glad.lib" "%PREFIX%\libs\glad.lib" >nul
if errorlevel 1 (
  echo [ERROR] failed to copy glad.lib
  exit /b 1
)

echo [OK] glad %CONFIG% installed to "%PREFIX%"
endlocal
