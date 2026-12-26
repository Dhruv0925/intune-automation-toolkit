<#
.SYNOPSIS
    Exports a one-page endpoint health summary from Intune.

.DESCRIPTION
    Pulls managed device data from Microsoft Graph and produces a small
    summary: total devices, compliant vs non-compliant, breakdown by
    operating system, and devices that have not synced in 7 days.
    The summary is printed to the console and optionally saved as a
    text file that can be attached to a weekly status mail. Read-only.

.PARAMETER OutputPath
    Optional path for a .txt copy of the summary.

.EXAMPLE
    .\Export-EndpointHealthSummary.ps1
    Prints the summary to the console.

.EXAMPLE
    .\Export-EndpointHealthSummary.ps1 -OutputPath .\weekly-summary.txt

.NOTES
    Requires the Microsoft.Graph PowerShell SDK.
    Required Graph permission: DeviceManagementManagedDevices.Read.All
#>
[CmdletBinding()]
param(
    [string]$OutputPath
)

$ErrorActionPreference = "Stop"

try {
    if (-not (Get-MgContext)) {
        Connect-MgGraph -Scopes "DeviceManagementManagedDevices.Read.All" -NoWelcome
    }

    $devices = Get-MgDeviceManagementManagedDevice -All -Property `
        "deviceName,complianceState,operatingSystem,lastSyncDateTime"

    $total        = ($devices | Measure-Object).Count
    $compliant    = ($devices | Where-Object { $_.ComplianceState -eq "compliant" } | Measure-Object).Count
    $nonCompliant = $total - $compliant
    $percent      = if ($total -gt 0) { [math]::Round(($compliant / $total) * 100, 1) } else { 0 }
    $cutoff       = (Get-Date).ToUniversalTime().AddDays(-7)
    $notSynced    = ($devices | Where-Object { $_.LastSyncDateTime -lt $cutoff } | Measure-Object).Count

    $lines = @()
    $lines += "Endpoint Health Summary - $(Get-Date -Format 'yyyy-MM-dd HH:mm')"
    $lines += ("-" * 50)
    $lines += "Total managed devices : $total"
    $lines += "Compliant             : $compliant ($percent%)"
    $lines += "Non-compliant         : $nonCompliant"
    $lines += "Not synced in 7 days  : $notSynced"
    $lines += ""
    $lines += "Devices by operating system:"
    $devices | Group-Object OperatingSystem | Sort-Object Count -Descending |
        ForEach-Object { $lines += ("  {0,-20} {1}" -f $_.Name, $_.Count) }

    $summary = $lines -join "`n"
    Write-Host $summary

    if ($OutputPath) {
        $summary | Out-File -FilePath $OutputPath -Encoding UTF8
        Write-Host "`nSaved to $OutputPath"
    }
}
catch {
    Write-Error "Failed to build health summary: $($_.Exception.Message)"
    exit 1
}
