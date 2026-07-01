$ErrorActionPreference = 'Stop'
Import-Module "$PSScriptRoot\env-path-tools.psm1" -Force

$opts = Parse-CommonArgs -Args $args
$target = Get-TargetScope -Machine:$opts.g
$added = @()
$duplicate = @()

foreach ($item in $opts.values) {
    if ($item -notmatch '^[^=]+=.+' ) {
        Write-Warning "Skipping invalid entry: $item"
        continue
    }

    $name, $value = $item.Split('=', 2)
    $existing = Get-EnvValue -Name $name -Target $target
    if ($null -ne $existing) {
        $duplicate += $name
    }
    else {
        $added += $name
        if ($opts.s) {
            Set-EnvValue -Name $name -Value $value -Target $target
        }
    }
}

Write-Host 'Added:'
$added | ForEach-Object { "  $_" }
Write-Host 'Duplicate:'
$duplicate | ForEach-Object { "  $_" }
