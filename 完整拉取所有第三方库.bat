@echo off
rem ============================================================
rem Double-click entry with a localized name. All logic lives in
rem fetch_all_submodules.bat - batch files must stay ASCII-only,
rem so the localized name cannot host the real script.
rem ============================================================
call "%~dp0fetch_all_submodules.bat" %*
exit /b %errorlevel%
