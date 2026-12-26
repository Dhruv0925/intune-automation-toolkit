<#
.SYNOPSIS
    Finds Intune managed devices that have not synced recently.

.DESCRIPTION
    Lists managed devices whose last sync time is older than the given
    number of days. Useful for spotting retired, lost or broken devices
    before a cleanup. Read-only: nothing is deleted or retired. Review
    the list manually before taking any action in the Intune portal.

.PARAMETER DaysInactive
    A device is considered stale if it has not synced in this many days.
    Default is 30.

.PARAMETER OutputPath
    Optional CSV path. If not given, results are only shown on screen.

.EXAMPLE
    .\Get-StaleDevices.ps1 -DaysInactive 45
    Shows devices that have not synced in the last 45 days.

.EXAMPLE
    .\Get-StaleDevices.ps1 -DaysInactive 90 -OutputPath .\stale.csv
    Exports devices inactive for 90+ days to a CSV file.

.NOTES
    Requires the Microsoft.Graph PowerShell SDK.
    Required Graph permission: DeviceManagementManagedDevices.Read.All
#>
[CmdletBinding()]
param(
    [int]$DaysInactive = 30,
    [string]$OutputPath
)

$ErrorActionPreference = "Stop"

try {
    if (-not (Get-MgContext)) {
        Connect-MgGraph -Scopes "DeviceManagementManagedDevices.Read.All" -NoWelcome
    }

    $cutoff = (Get-Date).ToUniversalTime().AddDays(-$DaysInactive)
    Write-Host "Looking for devices not synced since $($cutoff.ToString('yyyy-MM-dd'))..."

    $devices = Get-MgDeviceManagementManagedDevice -All -Property `
        "deviceName,lastSyncDateTime,operatingSystem,userPrincipalName,complianceState"

    $stale = $devices |
        Where-Object { $_.LastSyncDateTime -lt $cutoff } |
        Sort-Object LastSyncDateTime |
        Select-Object `
            @{ Name = "DeviceName";      Expression = { $_.DeviceName } },
            @{ Name = "LastSync";        Expression = { $_.LastSyncDateTime } },
            @{ Name = "DaysSinceSync";   Expression = { [math]::Round(((Get-Date).ToUniversalTime() - $_.LastSyncDateTime).TotalDays) } },
            @{ Name = "OperatingSystem"; Expression = { $_.OperatingSystem } },
            @{ Name = "PrimaryUser";     Expression = { $_.UserPrincipalName } },
            @{ Name = "ComplianceState"; Expression = { $_.ComplianceState } }

    if (-not $stale) {
        Write-Host "No stale devices found. All devices synced within $DaysInactive days."
        return
    }

    $stale | Format-Table -AutoSize
    Write-Host "$(($stale | Measure-Object).Count) stale device(s) found."

    if ($OutputPath) {
        $stale | Export-Csv -Path $OutputPath -NoTypeInformation -Encoding UTF8
        Write-Host "Exported to $OutputPath"
    }
}
catch {
    Write-Error "Failed to query stale devices: $($_.Exception.Message)"
    exit 1
}
