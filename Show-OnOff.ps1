<#
.SYNOPSIS
    Shows recorded power-on and power-off events for a specified day.

.DESCRIPTION
    Reads System event IDs 6005 and 6006 and returns them in chronological order.
    The selected day uses local time; any time component in Date is ignored.

.PARAMETER Date
    The day to query. Use yyyy-MM-dd, for example 2026-12-03.
    If omitted, prompts for a date. Press Enter to use yesterday.

.EXAMPLE
    .\Show-OnOff.ps1

.EXAMPLE
    .\Show-OnOff.ps1 -Date '2026-12-03'

.NOTES
    Events 6005 and 6006 record the Event Log service starting and stopping.
    They indicate normal startup and shutdown; unexpected shutdowns, sleep,
    and hibernation may not be represented.
#>

[CmdletBinding()]
param (
    [Parameter(Position = 0)]
    [datetime] $Date
)

if (-not $PSBoundParameters.ContainsKey('Date')) {
    $defaultDate = (Get-Date).Date.AddDays(-1)
    while ($true) {
        $dateInput = Read-Host "Enter date (yyyy-MM-dd) [$($defaultDate.ToString('yyyy-MM-dd'))]"
        if ([string]::IsNullOrWhiteSpace($dateInput)) {
            $Date = $defaultDate
            break
        }

        $parsedDate = [datetime]::MinValue
        if ([datetime]::TryParseExact($dateInput.Trim(), 'yyyy-MM-dd', [Globalization.CultureInfo]::InvariantCulture, [Globalization.DateTimeStyles]::None, [ref]$parsedDate)) {
            $Date = $parsedDate
            break
        }

        Write-Warning 'Invalid date. Please enter a valid date in yyyy-MM-dd format.'
    }
}

$startTime = $Date.Date
$endTime = $startTime.AddDays(1)

try {
    $events = Get-WinEvent -FilterHashtable @{
        LogName   = 'System'
        ID        = 6005, 6006
        StartTime = $startTime
        EndTime   = $endTime
    } -ErrorAction Stop
}
catch {
    if ($_.FullyQualifiedErrorId -like 'NoMatchingEventsFound*') {
        Write-Verbose "No power-on or power-off events found for $($startTime.ToString('yyyy-MM-dd'))."
        return
    }

    throw
}

$events |
    Where-Object { $_.TimeCreated -lt $endTime } |
    Sort-Object TimeCreated |
    Select-Object TimeCreated, @{
        Name = 'Action'
        Expression = {
            if ($_.Id -eq 6005) { 'Powered on' }
            else { 'Powered off' }
        }
    }
