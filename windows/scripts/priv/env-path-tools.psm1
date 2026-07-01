Set-StrictMode -Version Latest

function Parse-CommonArgs {
    param([string[]]$Args)

    $options = [ordered]@{
        g = $false
        s = $false
        sa = $false
        sd = $false
        f = $null
        values = @()
    }

    for ($i = 0; $i -lt $Args.Count; $i++) {
        switch ($Args[$i]) {
            '-g' { $options.g = $true }
            '-s' { $options.s = $true }
            '--sa' { $options.sa = $true }
            '--sd' { $options.sd = $true }
            '--sort-asc' { $options.sa = $true }
            '--sort-desc' { $options.sd = $true }
            '-f' {
                if ($i + 1 -ge $Args.Count) {
                    throw 'Missing value for -f'
                }
                $options.f = $Args[$i + 1]
                $i++
            }
            '--' {
                if ($i + 1 -lt $Args.Count) {
                    $options.values = $Args[($i + 1)..($Args.Count - 1)]
                }
                break
            }
            default {
                $options.values += $Args[$i]
            }
        }
    }

    return [pscustomobject]$options
}

function Get-TargetScope {
    param([bool]$Machine)

    if ($Machine) {
        return [System.EnvironmentVariableTarget]::Machine
    }

    return [System.EnvironmentVariableTarget]::User
}

function Get-EnvEntries {
    param([System.EnvironmentVariableTarget]$Target)

    $dict = [System.Environment]::GetEnvironmentVariables($Target)
    $result = @()
    foreach ($key in $dict.Keys) {
        $result += [pscustomobject]@{
            Name = [string]$key
            Value = [string]$dict[$key]
        }
    }

    return $result
}

function Get-EnvValue {
    param([string]$Name, [System.EnvironmentVariableTarget]$Target)

    return [System.Environment]::GetEnvironmentVariable($Name, $Target)
}

function Set-EnvValue {
    param([string]$Name, [string]$Value, [System.EnvironmentVariableTarget]$Target)

    [System.Environment]::SetEnvironmentVariable($Name, $Value, $Target)
}

function Remove-EnvValue {
    param([string]$Name, [System.EnvironmentVariableTarget]$Target)

    [System.Environment]::SetEnvironmentVariable($Name, $null, $Target)
}

function Get-PathEntries {
    param([System.EnvironmentVariableTarget]$Target)

    $value = [System.Environment]::GetEnvironmentVariable('Path', $Target)
    if ([string]::IsNullOrWhiteSpace($value)) {
        return @()
    }

    return @($value -split ';' | ForEach-Object { $_.Trim() } | Where-Object { -not [string]::IsNullOrWhiteSpace($_) })
}

function Set-PathEntries {
    param([System.EnvironmentVariableTarget]$Target, [string[]]$Entries)

    $clean = @($Entries | ForEach-Object { $_.Trim() } | Where-Object { -not [string]::IsNullOrWhiteSpace($_) })
    $joined = $clean -join ';'
    [System.Environment]::SetEnvironmentVariable('Path', $joined, $Target)
}

function Sort-PathEntries {
    param([string[]]$Entries, [switch]$Descending)

    if ($Descending) {
        return @($Entries | Sort-Object -Descending)
    }

    return @($Entries | Sort-Object)
}
