# intune-automation-toolkit

PowerShell scripts I use for day-to-day Microsoft Intune and endpoint
administration, built on the Microsoft Graph PowerShell SDK.

All scripts are **read-only by default** — they report and export, they never
delete, retire or modify devices. Anything destructive should be reviewed in
the Intune portal first.

## Scripts

| Script | What it does |
|--------|--------------|
| `scripts/Get-DeviceComplianceReport.ps1` | Exports all managed devices with compliance state to CSV |
| `scripts/Get-StaleDevices.ps1` | Finds devices that have not synced in X days |
| `scripts/Test-AppDeploymentStatus.ps1` | Shows install status counts for an app, lists failures |
| `scripts/Export-EndpointHealthSummary.ps1` | One-page health summary for weekly reporting |

## Prerequisites

- PowerShell 7+ (Windows PowerShell 5.1 also works)
- Microsoft Graph PowerShell SDK:

```powershell
Install-Module Microsoft.Graph -Scope CurrentUser
```

- An account with Intune read permissions. The scripts request these
  delegated Graph scopes on first run:
  - `DeviceManagementManagedDevices.Read.All`
  - `DeviceManagementApps.Read.All`

## Usage

```powershell
# Full compliance report
.\scripts\Get-DeviceComplianceReport.ps1

# Only non-compliant devices, custom output path
.\scripts\Get-DeviceComplianceReport.ps1 -NonCompliantOnly -OutputPath C:\Reports\noncompliant.csv

# Devices not synced in 45 days
.\scripts\Get-StaleDevices.ps1 -DaysInactive 45

# App deployment status
.\scripts\Test-AppDeploymentStatus.ps1 -AppName "Company Portal"

# Weekly health summary saved to a text file
.\scripts\Export-EndpointHealthSummary.ps1 -OutputPath .\weekly-summary.txt
```

Every script has comment-based help, so `Get-Help .\scripts\Get-StaleDevices.ps1 -Examples`
works as expected.

## Safety notes

- No tenant-specific data is hard-coded; the scripts work against whichever
  tenant you sign in to.
- Reports contain device names and user principal names — treat the CSV
  exports as internal data and store them accordingly.
- Stale-device lists are a starting point for review, not a delete list.
  Always confirm with the asset owner before retiring a device.
