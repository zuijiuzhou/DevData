$ErrorActionPreference = 'Stop'
Import-Module "$PSScriptRoot\env-path-tools.psm1" -Force

$opts = Parse-CommonArgs -Args $args
$target = Get-TargetScope -Machine:$opts.g

if (-not $opts.f) {
    throw 'Missing -f for env-import'
}

$path = Resolve-Path $opts.f -ErrorAction Stop
$lines = Get-Content -LiteralPath $path

$selectedNames = @($opts.values)

foreach ($line in $lines) {
    if ([string]::IsNullOrWhiteSpace($line)) { continue }
    $name, $value = $line.Split('=', 2)
    if (-not $name) { continue }
    if ($selectedNames.Count -gt 0 -and $selectedNames -notcontains $name) { continue }

    $existing = Get-EnvValue -Name $name -Target $target
    if ($null -ne $existing) {
        if ($opts.sd) {
            Set-EnvValue -Name $name -Value $value -Target $target
            Write-Host "replace $name"
        }
        elseif ($opts.sa) {
            Set-EnvValue -Name $name -Value $value -Target $target
            Write-Host "replace $name"
        }
        else {
            Write-Host "skip $name"
        }
    }
    else {
        Set-EnvValue -Name $name -Value $value -Target $target
        Write-Host "add $name"
    }
}
