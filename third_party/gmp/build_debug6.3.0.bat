@echo off
setlocal

rem Configure, build and install GMP 6.3.0 as a shared library into
rem <repo>\debug_install\gmp (bin\libgmp-10.dll + libs\libgmp.dll.a).
rem
rem GMP is an autotools project, so MSVC cannot build it. This script drives
rem Git Bash (POSIX sh) with the repo-vendored MinGW-w64 gcc from
rem tools\mingw64 - see tools\SOURCE.md for the toolchain provenance.
rem The import library (.dll.a) is COFF; MSVC link.exe consumes it directly.
rem
rem Debug build: CFLAGS are overridden to -g -O0; configure still appends the
rem ABI/architecture flags it detects. The install step creates include\ and
rem libs\ on success; do not pre-create them, so a failed build leaves no
rem misleading empty install directory.

for %%I in ("%~dp0..\..") do set "ROOT=%%~fI"
for %%I in ("%~dp0gmp6.3.0") do set "SRC=%%~fI"
set "BUILD=%ROOT%\build\gmp-debug"
set "PREFIX=%ROOT%\debug_install\gmp"
set "TOOLBIN=%ROOT%\tools\mingw64\bin"
set "CFLAGS_EXTRA=-g -O0"
set "CONFIG=Debug"

if not exist "%SRC%\configure" (
  echo [FAILED] GMP source not found: "%SRC%"
  echo   Fetch the tarball first - see tools\SOURCE.md for URL and SHA256.
  exit /b 1
)
if not exist "%TOOLBIN%\gcc.exe" (
  echo [FAILED] Repo toolchain not found: "%TOOLBIN%\gcc.exe"
  echo   tools\mingw64 is required - see tools\SOURCE.md.
  exit /b 1
)
rem Locate a usable bash + cygpath pair. A default Git for Windows install
rem only adds Git\cmd to PATH, so bash may be absent even though git works;
rem the script therefore derives bash from the git.exe location. WSL's
rem System32\bash.exe lacks cygpath and is skipped.
set "FOUND_BASH="
set "PF86=%ProgramFiles(x86)%"
for /f "delims=" %%I in ('where bash 2^>nul') do (
  if not defined FOUND_BASH if exist "%%~dpIcygpath.exe" set "FOUND_BASH=%%~dpI"
)
if not defined FOUND_BASH for /f "delims=" %%I in ('where git 2^>nul') do (
  if not defined FOUND_BASH for %%J in ("%%~dpI..\usr\bin") do (
    if exist "%%~fJ\bash.exe" if exist "%%~fJ\cygpath.exe" set "FOUND_BASH=%%~fJ\"
  )
)
if not defined FOUND_BASH for %%D in ("%ProgramFiles%\Git" "%PF86%\Git" "%LOCALAPPDATA%\Programs\Git") do (
  if not defined FOUND_BASH if exist "%%~D\usr\bin\bash.exe" if exist "%%~D\usr\bin\cygpath.exe" set "FOUND_BASH=%%~D\usr\bin\"
)
if not defined FOUND_BASH (
  echo [FAILED] bash.exe/cygpath.exe not found. Git for Windows is required
  echo   to drive this autotools build. The script auto-locates bash from
  echo   git.exe, so a default Git install suffices. If git.exe is missing
  echo   from PATH too, install Git for Windows: https://git-scm.com/download/win
  exit /b 1
)
set "PATH=%FOUND_BASH%;%PATH%"

rem Forward-slash forms for bash; backslashes inside the quoted command would
rem be eaten by the shell.
set "BUILD_UX=%BUILD:\=/%"
set "PREFIX_UX=%PREFIX:\=/%"
set "TOOLBIN_UX=%TOOLBIN:\=/%"

if not exist "%BUILD%" mkdir "%BUILD%"

echo [1/2] Configuring and building GMP 6.3.0 (%CONFIG%)...
rem --disable-assembly: assembly paths require m4, which is absent from a
rem plain Git for Windows install; the pure-C build needs no extra tool
rem (GMP 6.3.0's configure is patched in the vendored tree - see
rem tools\SOURCE.md section 4).
rem --libdir=.../libs: autotools defaults to lib\; the repo-wide convention
rem is libs\ (matching the MSVC-built libraries).
rem mingw32-make: MAKE=mingw32-make covers the recursive "make" invocations
rem inside the autotools Makefiles; the 8.3 short form of /usr/bin
rem (cygpath -d) must come first in PATH so make finds sh.exe at a
rem space-free path for the libtool scripts.
bash -e -c "set -e; TB=$(cygpath -u '%TOOLBIN_UX%'); SHB=$(cygpath -u \"$(cygpath -d /usr/bin)\"); export PATH=\"$SHB:$TB:$PATH\"; cd '%BUILD_UX%'; ../../third_party/gmp/gmp6.3.0/configure CC=gcc CFLAGS='%CFLAGS_EXTRA%' --disable-static --enable-shared --disable-assembly --libdir='%PREFIX_UX%/libs' --prefix='%PREFIX_UX%' > configure.log 2>&1; tail -n 12 configure.log"
if errorlevel 1 (
  echo [FAILED] GMP configure failed. Full log: %BUILD%\configure.log
  exit /b 1
)
rem "set -o pipefail" keeps the make failure visible through the " | tail"
rem pipeline. LIBGMP_LDFLAGS=-no-undefined: without it libtool silently
rem skips the shared build on mingw ("can't build shared library unless
rem -no-undefined is specified") and only the static archive gets produced.
bash -e -c "set -e -o pipefail; TB=$(cygpath -u '%TOOLBIN_UX%'); SHB=$(cygpath -u \"$(cygpath -d /usr/bin)\"); export PATH=\"$SHB:$TB:$PATH\"; cd '%BUILD_UX%'; mingw32-make -j4 MAKE=mingw32-make LIBGMP_LDFLAGS=-no-undefined 2>&1 | tail -n 15"
if errorlevel 1 (
  echo [FAILED] GMP build failed. Scroll up for the gcc error.
  exit /b 1
)

echo [2/2] Installing GMP 6.3.0 (%CONFIG%)...
bash -e -c "set -e; TB=$(cygpath -u '%TOOLBIN_UX%'); SHB=$(cygpath -u \"$(cygpath -d /usr/bin)\"); export PATH=\"$SHB:$TB:$PATH\"; cd '%BUILD_UX%'; mingw32-make install MAKE=mingw32-make LIBGMP_LDFLAGS=-no-undefined > install.log 2>&1; rm -f '%PREFIX_UX%/libs/libgmp.la'"
if errorlevel 1 (
  echo [FAILED] GMP install failed. Full log: %BUILD%\install.log
  exit /b 1
)

if not exist "%PREFIX%\bin\libgmp-10.dll" (
  echo [FAILED] GMP install finished but %PREFIX%\bin\libgmp-10.dll is missing.
  exit /b 1
)
if not exist "%PREFIX%\libs\libgmp.dll.a" (
  echo [FAILED] GMP install finished but %PREFIX%\libs\libgmp.dll.a is missing.
  exit /b 1
)

echo [OK] GMP 6.3.0 %CONFIG% installed to "%PREFIX%"
endlocal
