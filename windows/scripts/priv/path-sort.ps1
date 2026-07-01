$ErrorActionPreference = 'Stop'
Import-Module "$PSScriptRoot\env-path-tools.psm1" -Force

$opts = Parse-CommonArgs -Args $args
$target = Get-TargetScope -Machine:$opts.g
$entries = Get-PathEntries -Target $target

if ($opts.sa) {
    $entries = Sort-PathEntries -Entries $entries
}
elseif ($opts.sd) {
    $entries = Sort-PathEntries -Entries $entries -Descending
}
else {
    $entries = Sort-PathEntries -Entries $entries
}

$entries

if ($opts.s) {
    Set-PathEntries -Target $target -Entries $entries
}
