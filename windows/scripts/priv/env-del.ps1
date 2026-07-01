$ErrorActionPreference = 'Stop'
Import-Module "$PSScriptRoot\env-path-tools.psm1" -Force

$opts = Parse-CommonArgs -Args $args
$target = Get-TargetScope -Machine:$opts.g
$removed = @()
$notFound = @()

foreach ($name in $opts.values) {
    $existing = Get-EnvValue -Name $name -Target $target
    if ($null -ne $existing) {
        $removed += $name
        if ($opts.s) {
            Remove-EnvValue -Name $name -Target $target
        }
    }
    else {
        $notFound += $name
    }
}

Write-Host 'Removed:'
$removed | ForEach-Object { "  $_" }
Write-Host 'NotFound:'
$notFound | ForEach-Object { "  $_" }
