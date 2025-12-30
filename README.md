# System Fixes and Utilities

This repository contains a collection of utility scripts for Windows and Linux to fix common issues, optimize performance, and manage system settings.

## 📂 Directory Structure

- **Windows/**: Scripts related to Windows fixes (HID filters, Policy resets).
- **Linux/**: Scripts for Linux system management.

---

## 🪟 Windows Utilities

### 1. Fix HID Filters (`Windows/FixHIDFilters.ps1`)

**Purpose:**
Fixes issues with HID (Human Interface Device) drivers, specifically targeting the "inaccessible boot device" error or keyboard malfunctions on Lenovo Legion laptops (and others using similar controllers). It removes the `mshidkmdf` filter and reinstalls the specific HID driver.

**Features:**
- Checks for Administrator privileges.
- Backs up the relevant registry key before modification.
- Removes `mshidkmdf` filter from `UpperFilters` and `LowerFilters`.
- Reinstalls the HID driver (Default target: `ITE8353`).
- Disables automatic driver updates to prevent Windows from reverting the fix.

**Usage:**
Run PowerShell as Administrator:
```powershell
.\Windows\FixHIDFilters.ps1
```
*Note: You can specify a different device ID if needed:*
```powershell
.\Windows\FixHIDFilters.ps1 -DeviceInstanceId "YourDeviceID"
```

### 2. Reset Windows Policies (`Windows/ResetWindowsPolicies.bat`)

**Purpose:**
Resets **all** Local Group Policy settings to their default state. This is useful for removing restrictions set by malware or correcting "Managed by your organization" errors on personal devices.

**⚠️ WARNING:**
This script deletes registry keys associated with Group Policies. It is irreversible and requires a system restart.

**Usage:**
Right-click the file and select **"Run as administrator"**. Follow the on-screen prompts to confirm the reset.

---

## 🐧 Linux Utilities

### 1. Run LinUtil (`Linux/run_linutil.sh`)

**Purpose:**
Downloads and executes [Chris Titus Tech's Linux Utility (linutil)](https://github.com/ChrisTitusTech/linutil). This tool provides a TUI (Text User Interface) for installing software, tweaking system settings, and performance optimizations.

**Features:**
- Detects system architecture (x86_64, aarch64).
- Downloads the latest binary release.
- Executes it safely in a temporary location.

**Usage:**
```bash
chmod +x Linux/run_linutil.sh
./Linux/run_linutil.sh
```

---

## ⚠️ Disclaimer

These scripts modify system settings and registry keys. While every effort has been made to ensure safety (backups, confirmations), **use them at your own risk**. Always backup your important data before running system maintenance scripts.
