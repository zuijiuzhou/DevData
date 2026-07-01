$ErrorActionPreference = 'Stop'
Import-Module "$PSScriptRoot\env-path-tools.psm1" -Force

$opts = Parse-CommonArgs -Args $args
$target = Get-TargetScope -Machine:$opts.g
$entries = Get-EnvEntries -Target $target

if ($opts.sa -and $opts.sd) {
    $opts.sd = $false
}

if ($opts.sa) {
    $entries = $entries | Sort-Object Name
}
elseif ($opts.sd) {
    $entries = $entries | Sort-Object Name -Descending
}

if ($opts.values.Count -gt 0) {
    $selected = $entries | Where-Object { $opts.values -contains $_.Name }
}
else {
    $selected = $entries
}

$content = $selected | ForEach-Object { "{0}={1}" -f $_.Name, $_.Value }

if ($opts.f) {
    $outPath = $opts.f
    [System.IO.File]::WriteAllLines((Resolve-Path (Split-Path $outPath -Parent) -ErrorAction SilentlyContinue).Path, $content)
}
else {
    $content
}
