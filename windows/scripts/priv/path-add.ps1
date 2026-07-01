$ErrorActionPreference = 'Stop'
Import-Module "$PSScriptRoot\env-path-tools.psm1" -Force

$opts = Parse-CommonArgs -Args $args
$target = Get-TargetScope -Machine:$opts.g
$entries = Get-PathEntries -Target $target
$added = @()
$duplicate = @()

foreach ($item in $opts.values) {
    if ($entries -contains $item) {
        $duplicate += $item
    }
    else {
        $added += $item
        $entries += $item
    }
}

Write-Host 'Added:'
$added | ForEach-Object { "  $_" }
Write-Host 'Duplicate:'
$duplicate | ForEach-Object { "  $_" }

if ($opts.s) {
    Set-PathEntries -Target $target -Entries $entries
}
