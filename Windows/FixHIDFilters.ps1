#Requires -RunAsAdministrator

<#
.SYNOPSIS
    Fixes HID device filters and reinstalls specific HID drivers.

.DESCRIPTION
    This script removes the 'mshidkmdf' filter from HIDClass devices in the registry,
    reinstalls a specified HID driver (defaulting to ITE8353, common in Lenovo Legion laptops),
    and disables automatic driver updates.

    It performs the following actions:
    1. Checks for Administrator privileges.
    2. Backs up the relevant registry key.
    3. Takes ownership of the HIDClass registry key.
    4. Removes 'mshidkmdf' from UpperFilters and LowerFilters.
    5. Reinstalls the specified HID device driver.
    6. Disables automatic driver searching (Windows Update).
    7. Prompts for a restart.

.PARAMETER DeviceInstanceId
    The Instance ID substring of the device to reinstall. Defaults to "ITE8353".

.EXAMPLE
    .\FixHIDFilters.ps1
    Runs with default settings.

.EXAMPLE
    .\FixHIDFilters.ps1 -DeviceInstanceId "USB\VID_1234&PID_5678"
    Targets a specific device ID.
#>

param (
    [string]$DeviceInstanceId = "ITE8353"
)

# Function to check for Admin privileges
function Test-IsAdmin {
    $currentPrincipal = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
    return $currentPrincipal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

if (-not (Test-IsAdmin)) {
    Write-Warning "This script requires Administrator privileges. Please run as Administrator."
    exit
}

$ErrorActionPreference = "Stop"

# Define the HIDClass GUID and Registry Path
$HIDClassGUID = "{745a17a0-74d3-11d0-b6fe-00a0c90f57da}"
$registryPath = "HKLM:\SYSTEM\CurrentControlSet\Control\Class\$HIDClassGUID"
$filterToRemove = "mshidkmdf"

# Get the Administrators group name using SID (S-1-5-32-544) for localization compatibility
$adminSid = New-Object System.Security.Principal.SecurityIdentifier("S-1-5-32-544")
$adminGroup = $adminSid.Translate([System.Security.Principal.NTAccount])

# Function to take ownership of a registry key
function Take-Ownership {
    param (
        [string]$keyPath
    )

    Write-Host "Taking ownership of $keyPath..."
    try {
        $acl = Get-Acl -Path $keyPath
        $acl.SetOwner($adminGroup)
        Set-Acl -Path $keyPath -AclObject $acl

        # Grant full control to Administrators
        $rule = New-Object System.Security.AccessControl.RegistryAccessRule(
            $adminGroup,
            "FullControl",
            "ContainerInherit,ObjectInherit",
            "None",
            "Allow"
        )
        $acl.SetAccessRule($rule)
        Set-Acl -Path $keyPath -AclObject $acl
        Write-Host "Ownership taken and FullControl granted." -ForegroundColor Green
    }
    catch {
        Write-Error "Failed to take ownership of $keyPath. Error: $_"
    }
}

# Function to remove filters from a registry key
function Remove-Filters {
    param (
        [string]$keyPath
    )

    if (Test-Path $keyPath) {
        Take-Ownership -keyPath $keyPath

        try {
            $upperFilters = (Get-ItemProperty -Path $keyPath -Name "UpperFilters" -ErrorAction SilentlyContinue).UpperFilters
            $lowerFilters = (Get-ItemProperty -Path $keyPath -Name "LowerFilters" -ErrorAction SilentlyContinue).LowerFilters

            # Remove specified filter from UpperFilters
            if ($upperFilters) {
                $newUpperFilters = $upperFilters | Where-Object { $_ -ne $filterToRemove }
                if ($newUpperFilters.Count -eq 0) {
                    Remove-ItemProperty -Path $keyPath -Name "UpperFilters" -ErrorAction SilentlyContinue
                    Write-Host "Removed all UpperFilters from $keyPath (was only '$filterToRemove')" -ForegroundColor Cyan
                } elseif ($newUpperFilters.Length -ne $upperFilters.Length) {
                    Set-ItemProperty -Path $keyPath -Name "UpperFilters" -Value $newUpperFilters
                    Write-Host "Removed '$filterToRemove' from UpperFilters in $keyPath" -ForegroundColor Cyan
                }
            }

            # Remove specified filter from LowerFilters
            if ($lowerFilters) {
                $newLowerFilters = $lowerFilters | Where-Object { $_ -ne $filterToRemove }
                if ($newLowerFilters.Count -eq 0) {
                    Remove-ItemProperty -Path $keyPath -Name "LowerFilters" -ErrorAction SilentlyContinue
                    Write-Host "Removed all LowerFilters from $keyPath (was only '$filterToRemove')" -ForegroundColor Cyan
                } elseif ($newLowerFilters.Length -ne $lowerFilters.Length) {
                    Set-ItemProperty -Path $keyPath -Name "LowerFilters" -Value $newLowerFilters
                    Write-Host "Removed '$filterToRemove' from LowerFilters in $keyPath" -ForegroundColor Cyan
                }
            }
        }
        catch {
            Write-Warning "Failed to modify filters in $keyPath. Error: $_"
        }
    }
}

# Function to reinstall the HID driver
function Reinstall-HIDDriver {
    Write-Host "Searching for device with ID containing '$DeviceInstanceId'..."
    try {
        $device = Get-PnpDevice | Where-Object { $_.InstanceId -like "*$DeviceInstanceId*" } | Select-Object -First 1
        if ($device) {
            $deviceId = $device.InstanceId
            Write-Host "Found device: $deviceId" -ForegroundColor Green
            Write-Host "Removing device..."
            pnputil /remove-device $deviceId
            Write-Host "Scanning for hardware changes..."
            pnputil /scan-devices
            Write-Host "HID driver reinstalled." -ForegroundColor Green
        } else {
            Write-Warning "Device with ID matching '$DeviceInstanceId' not found."
        }
    }
    catch {
        Write-Error "Error reinstalling HID driver: $_"
    }
}

# Main script logic
Write-Host "Starting script to fix HID device issues..." -ForegroundColor Cyan

# Backup Registry
$backupFile = "$env:TEMP\HIDRegistryBackup_$(Get-Date -Format 'yyyyMMdd_HHmmss').reg"
Write-Host "Backing up registry key to $backupFile..."
try {
    # Convert PSPath to standard path for reg.exe
    $regPathString = $registryPath -replace "HKLM:", "HKLM"
    & reg export $regPathString $backupFile /y
    if ($LASTEXITCODE -eq 0) {
        Write-Host "Backup successful." -ForegroundColor Green
    } else {
        Write-Warning "Backup failed. Proceeding with caution."
    }
}
catch {
    Write-Warning "Backup failed: $_"
}

# Step 1: Take ownership of the main registry key
Take-Ownership -keyPath $registryPath

# Step 2: Remove mshidkmdf from UpperFilters or LowerFilters recursively
Write-Host "Scanning for '$filterToRemove' in registry..."
Get-ChildItem -Path $registryPath -Recurse | ForEach-Object {
    Remove-Filters -keyPath $_.PSPath
}

# Step 3: Reinstall the HID driver
Reinstall-HIDDriver

# Step 4: Disable automatic driver updates (Optional, but kept as per original functionality)
Write-Host "Disabling automatic driver updates (SearchOrderConfig = 0)..."
try {
    $driverSearchPath = "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\DriverSearching"
    if (-not (Test-Path $driverSearchPath)) {
        New-Item -Path $driverSearchPath -Force | Out-Null
    }
    Set-ItemProperty -Path $driverSearchPath -Name "SearchOrderConfig" -Value 0
    Write-Host "Automatic driver updates disabled." -ForegroundColor Green
}
catch {
    Write-Error "Failed to disable automatic driver updates: $_"
}

# Step 5: Restart the computer
Write-Host "Script completed." -ForegroundColor Cyan
$restart = Read-Host "Do you want to restart now? (Y/N)"
if ($restart -eq "Y" -or $restart -eq "y") {
    Restart-Computer -Force
}
