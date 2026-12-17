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

echo [1/3] Configuring and building GMP 6.3.0 (%CONFIG%)...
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
rem pipeline. No LIBGMP_LDFLAGS injection: GMP's configure already emits the
rem right DLL link flags (-no-undefined, --export-all-symbols, --output-def);
rem overriding them broke the shared build.
bash -e -c "set -e -o pipefail; TB=$(cygpath -u '%TOOLBIN_UX%'); SHB=$(cygpath -u \"$(cygpath -d /usr/bin)\"); export PATH=\"$SHB:$TB:$PATH\"; cd '%BUILD_UX%'; mingw32-make -j4 MAKE=mingw32-make 2>&1 | tail -n 15"
if errorlevel 1 (
  echo [FAILED] GMP build failed. Scroll up for the gcc error.
  exit /b 1
)

echo [2/3] Linking GMP DLL (bypassing libtool)...
rem GMP's vendored libtool 2.4.6 mis-handles mingw-w64 here: every .lo gets
rem marked non-PIC (pic_object=none, the disable-static tag wipes pic_flag),
rem so the libtool-driven "gcc -shared" runs with an EMPTY object list and
rem produces a shell DLL with no exports. x86_64 PE objects are
rem position-independent by nature, so the full .o set links directly into
rem the DLL. --export-all-symbols restores the export table.
bash -e -c "set -e -o pipefail; TB=$(cygpath -u '%TOOLBIN_UX%'); SHB=$(cygpath -u \"$(cygpath -d /usr/bin)\"); export PATH=\"$SHB:$TB:$PATH\"; cd '%BUILD_UX%'; OBJS=$(find . -name '*.o' ! -path '*/cxx/*' ! -path '*/demos/*' ! -path '*/tune/*' ! -path '*/tests/*' ! -path '*/.libs/*' | sed 's|^\./||' | sort); gcc -shared -o .libs/libgmp-10.dll $OBJS -Wl,--export-all-symbols -Wl,--out-implib,.libs/libgmp.dll.a -Wl,--output-def,.libs/libgmp.def -O2 -m64 2>&1 | tail -n 5"
if errorlevel 1 (
  echo [FAILED] GMP DLL link failed.
  exit /b 1
)

echo [3/3] Installing GMP 6.3.0 (%CONFIG%)...
rem make install copies include\ and (stale) static libs but no DLL: the .la
rem records no shared library (dlname empty). The DLL and import library from
rem step 2 are copied explicitly; the static archive is removed.
bash -e -c "set -e; TB=$(cygpath -u '%TOOLBIN_UX%'); SHB=$(cygpath -u \"$(cygpath -d /usr/bin)\"); export PATH=\"$SHB:$TB:$PATH\"; cd '%BUILD_UX%'; mingw32-make install MAKE=mingw32-make > install.log 2>&1; mkdir -p '%PREFIX_UX%/bin' '%PREFIX_UX%/libs'; rm -f '%PREFIX_UX%/libs/libgmp.la' '%PREFIX_UX%/libs/libgmp.a'; cp -f .libs/libgmp-10.dll '%PREFIX_UX%/bin/'; cp -f .libs/libgmp.dll.a '%PREFIX_UX%/libs/'; tail -n 5 install.log"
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
