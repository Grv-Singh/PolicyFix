@echo off
setlocal

:: =================================================================================================
:: Script Name: ResetWindowsPolicies.bat
:: Description: Resets Windows Group Policy settings (Local Machine and Current User) to defaults.
::              Useful for fixing issues caused by malware, corrupted policies, or restrictive GPOs.
:: Warning:     This action is irreversible and requires a system restart.
:: =================================================================================================

:: Check for Administrator privileges
net session >nul 2>&1
if %errorlevel% neq 0 (
    echo.
    echo ===========================================================================
    echo Error: Administrator privileges required.
    echo Please right-click this script and select "Run as administrator".
    echo ===========================================================================
    echo.
    pause
    exit /b
)

echo.
echo ===========================================================================
echo WARNING: This script will reset all Local Group Policy settings to default.
echo This includes both Computer Configuration and User Configuration.
echo.
echo This is often used to fix "Managed by your organization" errors on personal
echo computers or to remove restrictions set by malware.
echo.
echo Your computer will need to be restarted after this process.
echo ===========================================================================
echo.

set /p choice="Are you sure you want to continue? (Y/N): "
if /i not "%choice%"=="Y" (
    echo Operation cancelled by user.
    pause
    exit /b
)

echo.
echo Resetting Group Policy settings...
echo.

:: Reset Local Machine Policies
echo Deleting HKLM Policies...
reg delete "HKLM\Software\Microsoft\Windows\CurrentVersion\Policies" /f >nul 2>&1
reg delete "HKLM\Software\Microsoft\WindowsSelfHost" /f >nul 2>&1
reg delete "HKLM\Software\Policies" /f >nul 2>&1
reg delete "HKLM\Software\WOW6432Node\Microsoft\Policies" /f >nul 2>&1
reg delete "HKLM\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Policies" /f >nul 2>&1

:: Reset Windows Defender Policy (often targeted by malware)
echo Resetting Windows Defender Policies...
reg delete "HKLM\SOFTWARE\Policies\Microsoft\Windows Defender" /v DisableAntiSpyware /f >nul 2>&1

:: Reset Current User Policies
echo Deleting HKCU Policies...
reg delete "HKCU\Software\Microsoft\Windows\CurrentVersion\Policies" /f >nul 2>&1
reg delete "HKCU\Software\Microsoft\WindowsSelfHost" /f >nul 2>&1
reg delete "HKCU\Software\Policies" /f >nul 2>&1

:: Reset Local Machine Microsoft Policies
reg delete "HKLM\Software\Microsoft\Policies" /f >nul 2>&1

echo.
echo Group Policies have been reset.
echo You must restart your computer for these changes to take full effect.
echo.

set /p restart="Do you want to restart now? (Y/N): "
if /i "%restart%"=="Y" (
    shutdown /r /t 0
) else (
    echo Please remember to restart your computer manually.
    pause
)

endlocal
