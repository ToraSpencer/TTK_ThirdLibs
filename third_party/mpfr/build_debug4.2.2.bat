@echo off
setlocal

rem Configure, build and install MPFR 4.2.2 as a static library into
rem <repo>\debug_install\mpfr (include\ + bin\libmpfr-*.dll + libs\libmpfr.dll.a).
rem
rem MPFR is an autotools project, so MSVC cannot build it. This script drives
rem Git Bash (POSIX sh) with the repo-vendored MinGW-w64 gcc from
rem tools\mingw64 - see tools\SOURCE.md for the toolchain provenance.
rem MPFR builds against the installed GMP (debug_install\gmp); build GMP
rem (Debug) first. The resulting .a is a COFF archive; MSVC link.exe consumes
rem it directly.
rem
rem Debug build: CFLAGS are overridden to -g -O0; configure still appends the
rem ABI/architecture flags it detects. The install step creates include\ and
rem libs\ on success; do not pre-create them, so a failed build leaves no
rem misleading empty install directory.

for %%I in ("%~dp0..\..") do set "ROOT=%%~fI"
for %%I in ("%~dp0mpfr4.2.2") do set "SRC=%%~fI"
set "BUILD=%ROOT%\build\mpfr-debug"
set "PREFIX=%ROOT%\debug_install\mpfr"
set "GMP_PREFIX=%ROOT%\debug_install\gmp"
set "TOOLBIN=%ROOT%\tools\mingw64\bin"
set "CFLAGS_EXTRA=-g -O0"
set "CONFIG=Debug"

if not exist "%SRC%\configure" (
  echo [FAILED] MPFR source not found: "%SRC%"
  echo   Fetch the tarball first - see tools\SOURCE.md for URL and SHA256.
  exit /b 1
)
if not exist "%GMP_PREFIX%\libs\libgmp.dll.a" (
  echo [FAILED] GMP is not installed at "%GMP_PREFIX%".
  echo   - run third_party\gmp\build_debug6.3.0.bat first.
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
set "GMP_PREFIX_UX=%GMP_PREFIX:\=/%"
set "TOOLBIN_UX=%TOOLBIN:\=/%"

if not exist "%BUILD%" mkdir "%BUILD%"

echo [1/2] Configuring and building MPFR 4.2.2 (%CONFIG%)...
rem --libdir=.../libs: autotools defaults to lib\; the repo-wide convention
rem is libs\ (matching the MSVC-built libraries).
rem mingw32-make: MAKE=mingw32-make covers the recursive "make" invocations
rem inside the autotools Makefiles; the 8.3 short form of /usr/bin
rem (cygpath -d) must come first in PATH so make finds sh.exe at a
rem space-free path for the libtool scripts.
bash -e -c "set -e; TB=$(cygpath -u '%TOOLBIN_UX%'); SHB=$(cygpath -u \"$(cygpath -d /usr/bin)\"); export PATH=\"$SHB:$TB:$PATH\"; cd '%BUILD_UX%'; ../../third_party/mpfr/mpfr4.2.2/configure CC=gcc CFLAGS='%CFLAGS_EXTRA%' --disable-static --enable-shared --disable-dependency-tracking --with-gmp-include='%GMP_PREFIX_UX%/include' --with-gmp-lib='%GMP_PREFIX_UX%/libs' --libdir='%PREFIX_UX%/libs' --prefix='%PREFIX_UX%' > configure.log 2>&1; tail -n 12 configure.log"
if errorlevel 1 (
  echo [FAILED] MPFR configure failed. Full log: %BUILD%\configure.log
  echo   Common causes: GMP not installed at "%GMP_PREFIX%"
  echo   - run third_party\gmp\build_debug6.3.0.bat first.
  exit /b 1
)
rem "set -o pipefail" keeps the make failure visible through the " | tail"
rem pipeline. The sed strips -DLT_OBJDIR from src/Makefile: this macro is the
rem only one carrying escaped quotes, which trip a known libtool quoting bug
rem under Git Bash's sh (gcc then reports "no input files").
bash -e -c "set -e -o pipefail; TB=$(cygpath -u '%TOOLBIN_UX%'); SHB=$(cygpath -u \"$(cygpath -d /usr/bin)\"); export PATH=\"$SHB:$TB:$PATH\"; cd '%BUILD_UX%'; sed -i 's/-DLT_OBJDIR=[^ ]*//' src/Makefile; mingw32-make -j4 MAKE=mingw32-make LIBMPFR_LDFLAGS=-no-undefined 2>&1 | tail -n 15"
if errorlevel 1 (
  echo [FAILED] MPFR build failed. Scroll up for the gcc error.
  exit /b 1
)

echo [2/2] Installing MPFR 4.2.2 (%CONFIG%)...
bash -e -c "set -e; TB=$(cygpath -u '%TOOLBIN_UX%'); SHB=$(cygpath -u \"$(cygpath -d /usr/bin)\"); export PATH=\"$SHB:$TB:$PATH\"; cd '%BUILD_UX%'; mingw32-make install MAKE=mingw32-make LIBMPFR_LDFLAGS=-no-undefined > install.log 2>&1; rm -f %PREFIX_UX%/libs/*.la"
if errorlevel 1 (
  echo [FAILED] MPFR install failed. Full log: %BUILD%\install.log
  exit /b 1
)

if not exist "%PREFIX%\bin\libmpfr-*.dll" (
  echo [FAILED] MPFR install finished but no libmpfr-*.dll in %PREFIX%\bin.
  exit /b 1
)
if not exist "%PREFIX%\libs\libmpfr.dll.a" (
  echo [FAILED] MPFR install finished but %PREFIX%\libs\libmpfr.dll.a is missing.
  exit /b 1
)

echo [OK] MPFR 4.2.2 %CONFIG% installed to "%PREFIX%"
endlocal
