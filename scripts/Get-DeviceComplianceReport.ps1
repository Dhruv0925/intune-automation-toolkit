<#
.SYNOPSIS
    Exports a device compliance report from Microsoft Intune.

.DESCRIPTION
    Connects to Microsoft Graph and lists all managed devices with their
    compliance state, operating system, last sync time and primary user.
    Results are written to a CSV file and a short summary is printed to
    the console. This script is read-only; it does not change anything
    in the tenant.

.PARAMETER OutputPath
    Path of the CSV file to write. Defaults to .\ComplianceReport.csv

.PARAMETER NonCompliantOnly
    Only include devices whose compliance state is not "compliant".

.EXAMPLE
    .\Get-DeviceComplianceReport.ps1
    Exports all managed devices to .\ComplianceReport.csv

.EXAMPLE
    .\Get-DeviceComplianceReport.ps1 -NonCompliantOnly -OutputPath C:\Reports\noncompliant.csv
    Exports only non-compliant devices to the given path.

.NOTES
    Requires the Microsoft.Graph PowerShell SDK:
        Install-Module Microsoft.Graph -Scope CurrentUser
    Required Graph permission: DeviceManagementManagedDevices.Read.All
#>
[CmdletBinding()]
param(
    [string]$OutputPath = ".\ComplianceReport.csv",
    [switch]$NonCompliantOnly
)

$ErrorActionPreference = "Stop"

try {
    if (-not (Get-MgContext)) {
        Connect-MgGraph -Scopes "DeviceManagementManagedDevices.Read.All" -NoWelcome
    }

    Write-Host "Fetching managed devices from Intune..."
    $devices = Get-MgDeviceManagementManagedDevice -All -Property `
        "deviceName,complianceState,operatingSystem,osVersion,lastSyncDateTime,userPrincipalName,model,manufacturer"

    if ($NonCompliantOnly) {
        $devices = $devices | Where-Object { $_.ComplianceState -ne "compliant" }
    }

    $report = $devices | Select-Object `
        @{ Name = "DeviceName";       Expression = { $_.DeviceName } },
        @{ Name = "ComplianceState";  Expression = { $_.ComplianceState } },
        @{ Name = "OperatingSystem";  Expression = { $_.OperatingSystem } },
        @{ Name = "OSVersion";        Expression = { $_.OsVersion } },
        @{ Name = "LastSync";         Expression = { $_.LastSyncDateTime } },
        @{ Name = "PrimaryUser";      Expression = { $_.UserPrincipalName } },
        @{ Name = "Model";            Expression = { $_.Model } },
        @{ Name = "Manufacturer";     Expression = { $_.Manufacturer } }

    $report | Export-Csv -Path $OutputPath -NoTypeInformation -Encoding UTF8

    $total = ($report | Measure-Object).Count
    $nonCompliant = ($report | Where-Object { $_.ComplianceState -ne "compliant" } | Measure-Object).Count
    Write-Host "Done. $total device(s) exported to $OutputPath ($nonCompliant non-compliant)."
}
catch {
    Write-Error "Failed to build compliance report: $($_.Exception.Message)"
    exit 1
}
