$ErrorActionPreference = 'Stop'
Import-Module "$PSScriptRoot\env-path-tools.psm1" -Force

$opts = Parse-CommonArgs -Args $args
$target = Get-TargetScope -Machine:$opts.g
$entries = Get-PathEntries -Target $target
$removed = @()
$notFound = @()

foreach ($item in $opts.values) {
    if ($entries -contains $item) {
        $removed += $item
        $entries = @($entries | Where-Object { $_ -ne $item })
    }
    else {
        $notFound += $item
    }
}

Write-Host 'Removed:'
$removed | ForEach-Object { "  $_" }
Write-Host 'NotFound:'
$notFound | ForEach-Object { "  $_" }

if ($opts.s) {
    Set-PathEntries -Target $target -Entries $entries
}
