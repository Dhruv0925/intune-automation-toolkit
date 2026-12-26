<#
.SYNOPSIS
    Checks the install status of an Intune app across devices.

.DESCRIPTION
    Looks up an Intune mobile app by display name and reports how many
    devices have it installed, pending, failed or not applicable, using
    the device install states from Microsoft Graph. Read-only.

.PARAMETER AppName
    Display name of the app as it appears in Intune, e.g. "Company Portal".
    Partial matches are supported; if more than one app matches, the
    script lists them and stops so you can be more specific.

.EXAMPLE
    .\Test-AppDeploymentStatus.ps1 -AppName "Company Portal"

.NOTES
    Requires the Microsoft.Graph PowerShell SDK.
    Required Graph permission: DeviceManagementApps.Read.All
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$AppName
)

$ErrorActionPreference = "Stop"

try {
    if (-not (Get-MgContext)) {
        Connect-MgGraph -Scopes "DeviceManagementApps.Read.All" -NoWelcome
    }

    $apps = Get-MgDeviceAppManagementMobileApp -All -Property "id,displayName" |
        Where-Object { $_.DisplayName -like "*$AppName*" }

    if (-not $apps) {
        Write-Warning "No app found matching '$AppName'."
        return
    }
    if (($apps | Measure-Object).Count -gt 1) {
        Write-Warning "Multiple apps match '$AppName'. Please be more specific:"
        $apps | ForEach-Object { Write-Host " - $($_.DisplayName)" }
        return
    }

    $app = $apps | Select-Object -First 1
    Write-Host "Checking install status for '$($app.DisplayName)'..."

    $uri = "https://graph.microsoft.com/beta/deviceAppManagement/mobileApps/$($app.Id)/deviceStatuses"
    $statuses = @()
    do {
        $response = Invoke-MgGraphRequest -Method GET -Uri $uri
        $statuses += $response.value
        $uri = $response.'@odata.nextLink'
    } while ($uri)

    if (-not $statuses) {
        Write-Host "No device install states reported yet. The app may not be assigned."
        return
    }

    $statuses |
        Group-Object installState |
        Sort-Object Count -Descending |
        ForEach-Object { Write-Host ("{0,-15} {1}" -f $_.Name, $_.Count) }

    $failed = $statuses | Where-Object { $_.installState -eq "failed" }
    if ($failed) {
        Write-Host "`nFailed devices:"
        $failed | ForEach-Object {
            Write-Host " - $($_.deviceName) ($($_.userName)) error: $($_.errorCode)"
        }
    }
}
catch {
    Write-Error "Failed to check app deployment status: $($_.Exception.Message)"
    exit 1
}
