$paths = $env:Path -split ';' |
Where-Object { $_ } |
ForEach-Object { $_.TrimEnd('\') } |
Select-Object -Unique

$result = for ($i = 0; $i -lt $paths.Count; $i++) {
    $p = $paths[$i]

    if (Test-Path $p) {
        Get-ChildItem $p -Filter *.exe -ErrorAction SilentlyContinue |
        Select-Object Name, FullName, @{Name="PathIndex";Expression={$i}}
    }
}

$result |
Group-Object Name |
Where-Object Count -gt 1 |
ForEach-Object {
    "`n=== $($_.Name) ==="
    $_.Group |
    Sort-Object PathIndex |
    Select-Object -ExpandProperty FullName |
    Select-Object -Unique
}