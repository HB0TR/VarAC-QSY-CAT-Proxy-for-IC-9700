# Offline checks for log rotation. Works in a temporary folder; never opens a COM port.
$ErrorActionPreference = 'Stop'
$scriptPath = Join-Path $PSScriptRoot '..\VarAC_QSY-CAT_Proxy_IC-9700_HB0TR.ps1'
$text = Get-Content -LiteralPath $scriptPath -Raw
$start = $text.IndexOf("`$source = @'")
if ($start -lt 0) { throw 'Embedded C# source was not found.' }
$bodyStart = $text.IndexOf("`n", $start) + 1
$end = $text.IndexOf("`n'@", $bodyStart)
if ($bodyStart -le 0 -or $end -lt 0) { throw 'Embedded C# source markers are incomplete.' }
Add-Type -TypeDefinition $text.Substring($bodyStart, $end - $bodyStart) -Language CSharp -ReferencedAssemblies 'System.dll'

$flags = [System.Reflection.BindingFlags]'Instance,NonPublic'
$logMethod = [QO100CatProxyV505.Proxy].GetMethod('Log', $flags)
$retryField = [QO100CatProxyV505.Proxy].GetField('logRotateRetryUtc', $flags)
$root = Join-Path ([System.IO.Path]::GetTempPath()) ('qsycat-log-test-' + [guid]::NewGuid().ToString('N'))

function Assert([bool]$Condition, [string]$Message) { if (-not $Condition) { throw "FAILED: $Message" } }
function New-TestProxy([string]$Name, [long]$MaxBytes, [int]$Backups, [switch]$NoFile) {
    $script:dir = Join-Path $root $Name
    New-Item -ItemType Directory -Path $script:dir | Out-Null
    $path = if ($NoFile) { '' } else { Join-Path $script:dir 'proxy.log' }
    $p = New-Object -TypeName QO100CatProxyV505.Proxy -ArgumentList @(
        '127.0.0.1', 9701, '127.0.0.1', 4532, 'COM1', 115200, [byte]0xA2,
        [long]289500000, [long]433000000, [long]434000000, [long]144000000, [long]146000000,
        $false, [long]433595000, [long]144095000, $true, $false, [long]10056000000, $path)
    $p.ConfigureLogRotation($MaxBytes, $Backups)
    return $p
}
function Write-TestLines($Proxy, [int]$From, [int]$To) {
    foreach ($n in $From..$To) { [void]$logMethod.Invoke($Proxy, [object[]]@(('LINE {0:D4}' -f $n))) }
}
# Line numbers of all log files, oldest file first.
function Read-TestLines([int]$Backups) {
    $names = @()
    for ($i = $Backups; $i -ge 1; $i--) { $names += "proxy.$i.log" }
    foreach ($name in $names + 'proxy.log') {
        $path = Join-Path $script:dir $name
        if (Test-Path -LiteralPath $path) {
            foreach ($line in Get-Content -LiteralPath $path) { if ($line -match 'LINE (\d{4})$') { [int]$Matches[1] } }
        }
    }
}
function Assert-Range([int[]]$Actual, [int]$From, [int]$To, [string]$Message) {
    Assert (($Actual -join ',') -eq (($From..$To) -join ',')) "$Message (got $($Actual -join ','))"
}

$console = [Console]::Out
[Console]::SetOut([System.IO.TextWriter]::Null)
$proxies = @()
try {
    # Log switched off: no file, messages still reach the console.
    $p = New-TestProxy 'disabled' 500 2 -NoFile; $proxies += $p
    $capture = New-Object System.IO.StringWriter
    [Console]::SetOut($capture)
    Write-TestLines $p 1 100
    [Console]::SetOut([System.IO.TextWriter]::Null)
    Assert (@(Get-ChildItem -LiteralPath $dir).Count -eq 0) 'LOG_ENABLED=0 must not write a file'
    Assert ($capture.ToString() -match 'LINE 0100' -and $capture.ToString() -notmatch 'LOG ROTATION') 'LOG_ENABLED=0 keeps clean console output'

    # Rotation off: one file, every line kept.
    $p = New-TestProxy 'off' 0 2; $proxies += $p
    Write-TestLines $p 1 100
    Assert (@(Get-ChildItem -LiteralPath $dir).Count -eq 1) 'size 0 must disable rotation'
    Assert-Range (Read-TestLines 2) 1 100 'rotation off keeps every line'

    # Rotation without exceeding the backup count: nothing lost or reordered.
    $p = New-TestProxy 'complete' 500 9; $proxies += $p
    Write-TestLines $p 1 100
    Assert (Test-Path -LiteralPath (Join-Path $dir 'proxy.2.log')) 'log must rotate more than once'
    Assert-Range (Read-TestLines 9) 1 100 'rotation keeps every line in order'

    # Bounded size and count; only the oldest lines are dropped.
    $p = New-TestProxy 'bounded' 500 2; $proxies += $p
    Write-TestLines $p 1 200
    $files = @(Get-ChildItem -LiteralPath $dir)
    Assert ($files.Count -eq 3) "expected 3 files, got $($files.Count)"
    foreach ($file in $files) { Assert ($file.Length -le 503) "$($file.Name) has $($file.Length) bytes" } # 3 = UTF-8 BOM
    $kept = @(Read-TestLines 2)
    Assert-Range $kept $kept[0] 200 'the newest lines stay complete'

    # A log locked against renaming must not stop logging or eat old files.
    if ($env:OS -eq 'Windows_NT') {
        $p = New-TestProxy 'locked' 500 2; $proxies += $p
        Write-TestLines $p 1 200
        $middle = Get-Content -LiteralPath (Join-Path $dir 'proxy.1.log') -Raw
        $lock = [System.IO.File]::Open((Join-Path $dir 'proxy.log'), 'Open', 'Read', 'ReadWrite')
        try {
            foreach ($round in 0..2) {
                $retryField.SetValue($p, [datetime]::MinValue)
                Write-TestLines $p (201 + 50 * $round) (250 + 50 * $round)
            }
        } finally { $lock.Dispose() }
        $current = Get-Content -LiteralPath (Join-Path $dir 'proxy.log') -Raw
        Assert ($current -match 'LOG ROTATION failed') 'a failed rotation is reported in the log'
        Assert ((Get-Content -LiteralPath (Join-Path $dir 'proxy.2.log') -Raw) -eq $middle) 'retries must not discard old files'
        $retryField.SetValue($p, [datetime]::MinValue)
        Write-TestLines $p 351 351
        Assert (Test-Path -LiteralPath (Join-Path $dir 'proxy.1.log')) 'rotation resumes after the lock is gone'
        $kept = @(Read-TestLines 2)
        Assert-Range $kept $kept[0] 351 'no line is lost while the log is locked'
    }
} finally {
    [Console]::SetOut($console)
    foreach ($p in $proxies) { $p.Dispose() }
    Remove-Item -LiteralPath $root -Recurse -Force -ErrorAction SilentlyContinue
}

# INI values: missing or invalid settings fall back to the default.
$tokens = $null; $errors = $null
$ast = [System.Management.Automation.Language.Parser]::ParseInput($text, [ref]$tokens, [ref]$errors)
$ast.FindAll({ param($n) $n -is [System.Management.Automation.Language.FunctionDefinitionAst] }, $false) |
    ForEach-Object { . ([scriptblock]::Create($_.Extent.Text)) }
foreach ($case in @(@($null, 10), @('0', 0), @('25', 25), @('abc', 10), @('-1', 10), @('1.5', 10), @('99999999999', 10))) {
    $cfg = @{}
    if ($null -ne $case[0]) { $cfg['LOG_MAX_SIZE_MB'] = $case[0] }
    $got = Get-LogCfgInt $cfg 'LOG_MAX_SIZE_MB' 10 0 1024 3>$null
    Assert ($got -eq $case[1]) "LOG_MAX_SIZE_MB=$($case[0]) gave $got, expected $($case[1])"
}
$shipped = Read-SimpleIni (Join-Path $PSScriptRoot '..\proxy_config.ini')
Assert ($shipped['LOG_ENABLED'] -eq '1') 'the log must be on by default'
Assert ($shipped['LOG_MAX_SIZE_MB'] -eq '10' -and $shipped['LOG_BACKUP_COUNT'] -eq '5') 'proxy_config.ini must contain the documented defaults'
Write-Host 'Offline log rotation OK; no radio port opened.'
