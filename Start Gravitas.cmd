@echo off
setlocal EnableExtensions DisableDelayedExpansion
title Gravitas Multiplayer
cd /d "%~dp0" || exit /b 1
rem Use the Bash bundled with Git for Windows. No PowerShell policy changes.
set "GIT_BASH="
for /f "delims=" %%G in ('where.exe git.exe') do if not defined GIT_BASH if exist "%%~dpG..\bin\bash.exe" set "GIT_BASH=%%~dpG..\bin\bash.exe"
if not defined GIT_BASH (
    echo Cannot find Git for Windows. Check that Git is installed and on PATH.
    pause
    exit /b 1
)
"%GIT_BASH%" --noprofile --norc tools/gravitas-live.sh
if errorlevel 1 pause
