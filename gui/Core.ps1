# Logic of the graphical interface without any window code, so that
# tools/Test_Gui_Offline.ps1 can check it. Never opens a COM port.

$script:Repository    = 'HB0TR/VarAC-QSY-CAT-Proxy-for-IC-9700'
$script:StopEventName = 'Local\VarAC_QSY-CAT_Proxy_Stop'   # same name as in the proxy
$script:CatSection    = 'IC-9700 QO-100 Proxy RF 10Hz'
$script:Invariant     = [Globalization.CultureInfo]::InvariantCulture

# Defaults of the proxy itself, for options missing in an older proxy_config.ini.
$script:ConfigDefaults = [ordered]@{
    LISTEN_HOST='127.0.0.1'; LISTEN_PORT='9701'; HAMLIB_HOST='127.0.0.1'; HAMLIB_PORT='4532'
    RADIO_PORT='COM5'; BAUD='115200'; CIV_ADDRESS='A2'
    RX_TX_DELTA_HZ='289500000'; STARTUP_SET_FREQUENCIES='1'; QO100_DL_RF_HZ='10489595000'
    RX_CONVERTER_LO_HZ='10056000000'; VARAC_CAT_RF_10HZ='0'; TX_FOLLOWS_RX_VFO='0'
    RX_IF_MIN_HZ='433000000'; RX_IF_MAX_HZ='434000000'; TX_IF_MIN_HZ='144000000'; TX_IF_MAX_HZ='146000000'
    IGNORE_VARAC_MODE_COMMANDS='1'; LOG_ENABLED='1'; LOG_FILE='QSY-CAT_Proxy.log'
    LOG_MAX_SIZE_MB='10'; LOG_BACKUP_COUNT='5'
}

# ---- Settings file ----------------------------------------------------------

function Read-ProxyConfig([string]$Path) {
    $cfg = @{}
    foreach ($key in $script:ConfigDefaults.Keys) { $cfg[$key] = $script:ConfigDefaults[$key] }
    foreach ($raw in [IO.File]::ReadAllLines($Path)) {
        $line = $raw.Trim()
        if ($line -eq '' -or $line.StartsWith('#') -or $line.StartsWith(';')) { continue }
        $p = $line.IndexOf('=')
        if ($p -lt 1) { continue }
        $value = $line.Substring($p + 1).Trim()
        if ($value -ne '') { $cfg[$line.Substring(0, $p).Trim()] = $value }
    }
    return $cfg
}

# Changes only the given options. Comments, order and unknown options stay.
function Save-ProxyConfig([string]$Path, [hashtable]$Values) {
    $left = @{}
    foreach ($key in $Values.Keys) { $left[$key] = [string]$Values[$key] }
    $written = @{}
    $lines = New-Object System.Collections.Generic.List[string]
    foreach ($raw in [IO.File]::ReadAllLines($Path)) {
        $line = $raw.Trim()
        $p = $line.IndexOf('=')
        if ($p -ge 1 -and -not $line.StartsWith('#') -and -not $line.StartsWith(';')) {
            $key = $line.Substring(0, $p).Trim()
            if ($left.ContainsKey($key)) { $lines.Add("$key=$($left[$key])"); $written[$key] = $true; continue }
        }
        $lines.Add($raw)
    }
    foreach ($key in ($left.Keys | Sort-Object)) { if (-not $written[$key]) { $lines.Add("$key=$($left[$key])") } }
    Write-FileSafely $Path (($lines -join "`r`n") + "`r`n") (New-Object Text.UTF8Encoding $true)
}

# Writes a temporary file first, so that a full disk never leaves half a file.
function Write-FileSafely([string]$Path, [string]$Text, [Text.Encoding]$Encoding) {
    $temp = "$Path.new"
    [IO.File]::WriteAllText($temp, $Text, $Encoding)
    try {
        if (Test-Path -LiteralPath $Path) { [IO.File]::Replace($temp, $Path, [NullString]::Value) }
        else { [IO.File]::Move($temp, $Path) }
    } finally { if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Force } }
}

# ---- Frequencies ------------------------------------------------------------

# Accepts 10'489,595 and 10,489.595 and 10489.595 (MHz). Returns $null if unclear.
function ConvertFrom-MHzText([string]$Text) {
    $t = $Text -replace "[\s'\u2019\u00A0]", ''
    if ($t -notmatch '^[0-9][0-9.,]*$') { return $null }
    $comma = $t.LastIndexOf(','); $dot = $t.LastIndexOf('.')
    if ($comma -ge 0 -and $dot -ge 0) {
        if ($comma -gt $dot) { $t = $t.Replace('.', '').Replace(',', '.') } else { $t = $t.Replace(',', '') }
    } else { $t = $t.Replace(',', '.') }
    $value = [decimal]0
    if (-not [decimal]::TryParse($t, [Globalization.NumberStyles]::AllowDecimalPoint, $script:Invariant, [ref]$value)) { return $null }
    if ($value -gt 1000000) { return $null }
    $hz = $value * 1000000
    if ($hz -ne [decimal]::Truncate($hz)) { return $null }
    return [long]$hz
}

function ConvertTo-MHzText([long]$Hz, [string]$Language, [switch]$Short) {
    $text = ([decimal]$Hz / 1000000).ToString('#,##0.000000', $script:Invariant)
    if ($Short) { $text = $text -replace '(\.\d{3}\d*?)0+$', '$1' }
    if ($Language -eq 'de') { $text = $text.Replace(',', "'").Replace('.', ',') }
    return $text
}

# Same calculation and limits as in the proxy.
function Get-FrequencyPlan([hashtable]$Config) {
    $rx = [long]$Config.QO100_DL_RF_HZ - [long]$Config.RX_CONVERTER_LO_HZ
    $tx = $rx - [long]$Config.RX_TX_DELTA_HZ
    $ok = $rx -ge [long]$Config.RX_IF_MIN_HZ -and $rx -le [long]$Config.RX_IF_MAX_HZ -and
          $tx -ge [long]$Config.TX_IF_MIN_HZ -and $tx -le [long]$Config.TX_IF_MAX_HZ
    return [pscustomobject]@{ Rx = $rx; Tx = $tx; Ok = $ok }
}

# Names of options the proxy could not use.
function Get-InvalidOptions([hashtable]$Config) {
    $bad = @(); $n = [long]0; $ip = $null
    foreach ($key in 'LISTEN_PORT', 'HAMLIB_PORT') {
        if (-not [long]::TryParse($Config[$key], [ref]$n) -or $n -lt 1 -or $n -gt 65535) { $bad += $key }
    }
    foreach ($key in 'BAUD', 'RX_TX_DELTA_HZ', 'QO100_DL_RF_HZ', 'RX_CONVERTER_LO_HZ', 'RX_IF_MIN_HZ', 'RX_IF_MAX_HZ', 'TX_IF_MIN_HZ', 'TX_IF_MAX_HZ') {
        if (-not [long]::TryParse($Config[$key], [ref]$n) -or $n -lt 0) { $bad += $key }
    }
    foreach ($key in 'LISTEN_HOST', 'HAMLIB_HOST') {
        if (-not [Net.IPAddress]::TryParse($Config[$key], [ref]$ip)) { $bad += $key }
    }
    if ($Config.CIV_ADDRESS -notmatch '^(0x)?[0-9A-Fa-f]{1,2}h?$') { $bad += 'CIV_ADDRESS' }
    if ($Config.RADIO_PORT -notmatch '^COM[0-9]{1,3}$') { $bad += 'RADIO_PORT' }
    if ($bad -notcontains 'RX_CONVERTER_LO_HZ' -and $Config.VARAC_CAT_RF_10HZ -eq '1' -and [long]$Config.RX_CONVERTER_LO_HZ % 10 -ne 0) { $bad += 'RX_CONVERTER_LO_HZ' }
    return ,$bad
}

# More checks for values typed into the window. The proxy itself would start with them
# and use defaults, or stop with a less clear message.
function Get-InvalidFormOptions([hashtable]$Config) {
    $bad = @(Get-InvalidOptions $Config | ForEach-Object { $_ }); $n = 0
    if (-not [int]::TryParse($Config.LOG_MAX_SIZE_MB, [ref]$n) -or $n -lt 0 -or $n -gt 1024) { $bad += 'LOG_MAX_SIZE_MB' }
    if (-not [int]::TryParse($Config.LOG_BACKUP_COUNT, [ref]$n) -or $n -lt 1 -or $n -gt 99) { $bad += 'LOG_BACKUP_COUNT' }
    # The ending keeps the log from being written into another file of the program.
    if ($Config.LOG_FILE -notmatch '^[^\\/:*?"<>|]+\.(log|txt)$') { $bad += 'LOG_FILE' }
    if ($bad -notcontains 'LISTEN_PORT' -and $bad -notcontains 'HAMLIB_PORT' -and [int]$Config.LISTEN_PORT -eq [int]$Config.HAMLIB_PORT) { $bad += 'HAMLIB_PORT' }
    foreach ($side in 'RX', 'TX') {
        $min = "${side}_IF_MIN_HZ"; $max = "${side}_IF_MAX_HZ"
        if ($bad -notcontains $min -and $bad -notcontains $max -and [long]$Config[$min] -ge [long]$Config[$max]) { $bad += $max }
    }
    return ,$bad
}

# ---- Radio, network, VarAC --------------------------------------------------

# All serial ports with Windows name and device path. Only reads the device list.
function Get-SerialDevices {
    Get-CimInstance Win32_PnPEntity -Filter "Name LIKE '%(COM%'" -ErrorAction Stop |
        ForEach-Object { [pscustomobject]@{ Name = $_.Name; DeviceId = $_.PNPDeviceID } }
}

# Side: A = CI-V port, B = second port of the IC-9700, '' = another or unknown device.
function ConvertTo-PortList($Devices) {
    foreach ($d in $Devices) {
        if ($d.Name -notmatch '\((COM\d+)\)') { continue }
        $port = $Matches[1]; $side = ''
        if ($d.DeviceId -match 'IC-?9700') {
            if ($d.DeviceId -match '[_ ]A$') { $side = 'A' } elseif ($d.DeviceId -match '[_ ]B$') { $side = 'B' }
        }
        [pscustomobject]@{ Port = $port; Side = $side; Name = $d.Name }
    }
}

function Test-TcpPortFree([string]$Address, [int]$Port) {
    $listener = $null
    try {
        $listener = New-Object Net.Sockets.TcpListener ([Net.IPAddress]::Parse($Address)), $Port
        $listener.ExclusiveAddressUse = $true
        $listener.Start()
        return $true
    } catch { return $false }
    finally { if ($listener) { $listener.Stop() } }
}

function Test-ProxyRunning {
    $handle = $null
    try { $handle = [Threading.EventWaitHandle]::OpenExisting($script:StopEventName); return $true }
    catch [Threading.WaitHandleCannotBeOpenedException] { return $false }
    catch { return $true }   # exists, but belongs to another user or an elevated proxy
    finally { if ($handle) { $handle.Close() } }
}

function Send-ProxyStop {
    $handle = $null
    try { $handle = [Threading.EventWaitHandle]::OpenExisting($script:StopEventName); return $handle.Set() }
    catch { return $false }
    finally { if ($handle) { $handle.Close() } }
}

function Get-VarAcFolders([string]$Saved) {
    $folders = @()
    if ($Saved) { $folders += Split-Path -Parent $Saved }
    foreach ($p in @(Get-Process -Name 'VarAC' -ErrorAction SilentlyContinue)) { if ($p.Path) { $folders += Split-Path -Parent $p.Path } }
    $folders += 'C:\VarAC'
    foreach ($base in $env:ProgramFiles, ${env:ProgramFiles(x86)}, $env:LOCALAPPDATA) { if ($base) { $folders += Join-Path $base 'VarAC' } }
    return $folders
}
function Find-VarAcFile([string]$Saved, [string]$Name) {
    foreach ($folder in @(Get-VarAcFolders $Saved)) {
        $file = Join-Path $folder $Name
        if (Test-Path -LiteralPath $file) { return $file }
    }
    return ''
}
function Find-VarAcCatFile([string]$Saved) { return Find-VarAcFile $Saved 'VarAC_cat_commands.ini' }

# A shortcut is allowed too, because it can carry the options of a second VarAC.
function Test-VarAcProgram([string]$Path) {
    return $Path -match '\.(exe|lnk)$' -and (Test-Path -LiteralPath $Path -PathType Leaf)
}
function Test-VarAcRunning([string]$Path) {
    $names = @('VarAC'); $target = $Path
    if ($Path -like '*.lnk') { $target = (New-Object -ComObject WScript.Shell).CreateShortcut($Path).TargetPath }
    if ($target) { $names += [IO.Path]::GetFileNameWithoutExtension($target) }
    return @(Get-Process -Name $names -ErrorAction SilentlyContinue).Count -gt 0
}

function Test-CatSection([string]$Path) {
    foreach ($line in [IO.File]::ReadAllLines($Path)) { if ($line.Trim() -eq "[$script:CatSection]") { return $true } }
    return $false
}

# Appends the section byte by byte, so the existing content and its encoding stay untouched.
function Add-CatSection([string]$Path, [string]$SectionFile) {
    if (Test-CatSection $Path) { return '' }
    $section = @([IO.File]::ReadAllLines($SectionFile) | Where-Object { -not $_.StartsWith('#') }) -join "`r`n"
    $backup = '{0}.{1}.bak' -f $Path, (Get-Date).ToString('yyyyMMdd-HHmmss', $script:Invariant)
    Copy-Item -LiteralPath $Path -Destination $backup
    $bytes = [Text.Encoding]::ASCII.GetBytes("`r`n" + $section.Trim() + "`r`n")
    $stream = [IO.File]::Open($Path, 'Append', 'Write')
    try { $stream.Write($bytes, 0, $bytes.Length) } finally { $stream.Close() }
    return $backup
}

# ---- Proxy output -----------------------------------------------------------

function ConvertFrom-StatusLine([string]$Line) {
    if ($Line -notmatch '^@STATUS rx=(-?\d+) tx=(-?\d+) ptt=([01]) cat=([01]) ham=([01])(?: txread=([012]))?$') { return $null }
    return [pscustomobject]@{ Rx = [long]$Matches[1]; Tx = [long]$Matches[2]; Ptt = $Matches[3] -eq '1'; Cat = $Matches[4] -eq '1'; Ham = $Matches[5] -eq '1'; TxRead = [int]$Matches[6] }
}

function Get-LogCategory([string]$Message) {
    if ($Message -cmatch 'ERROR|SAFETY STOP|SAFETY WARNING|TIMEOUT|\| NG |exception|rejected|failed|FAILED|STDERR') { return 'Error' }
    if ($Message -cmatch '^(PTT|HAMLIB RX: T|EXIT SAFETY PTT)') { return 'PTT' }
    if ($Message -cmatch '^(FREQ|SAT |TX FOLLOW:|VARAC CAT SET)') { return 'QSY' }
    if ($Message -cmatch 'connected|connection|Waiting for|STOP requested|shutdown') { return 'Link' }
    if ($Message -cmatch '^(===|RADIO|INIT|COM port|PTT MODE|LIFECYCLE|CAT/)') { return 'Start' }
    return 'Other'
}

# Text key of a short message for the main page, or '' for lines without one.
function Get-EventKey([string]$Message) {
    switch -Regex -CaseSensitive ($Message) {
        '^RADIO READY'                       { return 'EvReady' }
        '^VarAC CAT connected'               { return 'EvCat' }
        '^VarAC Hamlib/PTT connected'        { return 'EvHam' }
        '^FREQ: '                            { return 'EvQsy' }
        '^TX FOLLOW: SAT'                    { return 'EvFollow' }
        '^PTT = TX|^PTT -> TX'               { return 'EvTx' }
        '^PTT = RX|^PTT -> RX'               { return 'EvRx' }
        '^SAFETY STOP: USB SEND'             { return 'EvUsbSend' }
        '^SAFETY STOP: radio'                { return 'EvInitFailed' }
        '^(SAFETY STOP|PTT SAFETY STOP|TX FOLLOW SAFETY STOP)' { return 'EvWindow' }
        '^PTT OFF ERROR|^EXIT SAFETY WARNING' { return 'EvPttOff' }
        'VarAC CAT connection closed|VarAC closed the CAT' { return 'EvVarAcGone' }
    }
    return ''
}

# ---- Updates ----------------------------------------------------------------

function Get-InstalledVersion([string]$Root) {
    $text = [IO.File]::ReadAllText((Join-Path $Root 'CITATION.cff'))
    if ($text -notmatch '(?m)^version:\s*"?([^"\s]+)"?\s*$' -or $null -eq ($version = ConvertTo-ProxyVersion $Matches[1])) { throw 'CITATION.cff contains no version.' }
    return $version
}

# 5.08-beta < 5.08-beta2 < 5.08. The third number of [version] holds the beta, 1000 is the final version.
function ConvertTo-ProxyVersion([string]$Text) {
    if ($Text -cnotmatch '^(\d{1,3}\.\d{1,3})(-beta(\d{0,2}))?$') { return $null }
    $beta = if (-not $Matches[2]) { 1000 } elseif ($Matches[3]) { [int]$Matches[3] } else { 1 }
    return [version]"$($Matches[1]).$beta"
}
# [version] drops leading zeros: 5.07 becomes 5.7. File names and texts need 5.07.
function Format-Version([version]$Version) {
    $beta = if ($Version.Build -eq 1000) { '' } elseif ($Version.Build -eq 1) { '-beta' } else { "-beta$($Version.Build)" }
    return '{0}.{1:00}{2}' -f $Version.Major, $Version.Minor, $beta
}

# Picks the newest release above $Installed. Returns $null if there is none.
function Select-Update($Releases, [version]$Installed, [bool]$Prerelease) {
    $best = $null
    foreach ($r in $Releases) {
        if ($r.draft -or ($r.prerelease -and -not $Prerelease) -or $r.tag_name -cnotmatch '^v(.+)$') { continue }
        $version = ConvertTo-ProxyVersion $Matches[1]
        if ($null -eq $version) { continue }
        if ($version -le $Installed -or ($best -and $version -le $best.Version)) { continue }
        $zipName = "VarAC_QSY-CAT_Proxy_IC-9700_HB0TR_V$(Format-Version $version).zip"
        $zip = @($r.assets | Where-Object { $_.name -eq $zipName }); $sums = @($r.assets | Where-Object { $_.name -eq 'SHA256SUMS.txt' })
        if ($zip.Count -ne 1 -or $sums.Count -ne 1) { continue }
        $best = [pscustomobject]@{ Version = $version; Prerelease = [bool]$r.prerelease; Page = $r.html_url
            ZipName = $zipName; ZipUrl = $zip[0].browser_download_url; SumsUrl = $sums[0].browser_download_url }
    }
    return $best
}

# The next two functions run in the background and therefore use nothing from this file.
$script:GetReleases = {
    param($Repository)
    $ErrorActionPreference = 'Stop'; $ProgressPreference = 'SilentlyContinue'
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    $json = Invoke-WebRequest -UseBasicParsing -TimeoutSec 20 -UserAgent 'QSY-CAT-Proxy' -Uri "https://api.github.com/repos/$Repository/releases?per_page=30"
    $json.Content
}
$script:DownloadUpdate = {
    param($ZipUrl, $SumsUrl, $Folder)
    $ErrorActionPreference = 'Stop'; $ProgressPreference = 'SilentlyContinue'
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    New-Item -ItemType Directory -Force -Path $Folder | Out-Null
    Invoke-WebRequest -UseBasicParsing -TimeoutSec 120 -UserAgent 'QSY-CAT-Proxy' -Uri $ZipUrl -OutFile (Join-Path $Folder 'update.zip')
    Invoke-WebRequest -UseBasicParsing -TimeoutSec 20 -UserAgent 'QSY-CAT-Proxy' -Uri $SumsUrl -OutFile (Join-Path $Folder 'SHA256SUMS.txt')
}

# Checks the download and unpacks it beside the program. Nothing is replaced yet.
function Expand-Update([string]$Folder, $Update) {
    $zipPath = Join-Path $Folder 'update.zip'
    $hash = (Get-FileHash -LiteralPath $zipPath -Algorithm SHA256).Hash
    $wanted = ''
    foreach ($line in [IO.File]::ReadAllLines((Join-Path $Folder 'SHA256SUMS.txt'))) {
        if ($line -match '^([0-9a-fA-F]{64})\s+(.+)$' -and $Matches[2].Trim() -eq $Update.ZipName) { $wanted = $Matches[1] }
    }
    if ($wanted -eq '' -or $wanted -ne $hash) { throw 'The checksum of the download does not match.' }

    $stage = Join-Path $Folder 'stage'
    if (Test-Path -LiteralPath $stage) { Remove-Item -LiteralPath $stage -Recurse -Force }
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $names = @(); $total = [long]0
    $archive = [IO.Compression.ZipFile]::OpenRead($zipPath)
    try {
        foreach ($entry in $archive.Entries) {
            $name = $entry.FullName.Replace('\', '/')
            if ($name.EndsWith('/')) { continue }
            if ($name -notmatch '^[\w\-][\w.\- ]*(/[\w\-][\w.\- ]*){0,2}$') { throw "Unexpected file in the download: $name" }
            $total += $entry.Length
            if ($total -gt 50MB) { throw 'The download is unexpectedly large.' }
            $target = Join-Path $stage $name
            New-Item -ItemType Directory -Force -Path (Split-Path -Parent $target) | Out-Null
            [IO.Compression.ZipFileExtensions]::ExtractToFile($entry, $target)
            $names += $name
        }
    } finally { $archive.Dispose() }

    foreach ($need in 'VarAC_QSY-CAT_Proxy_IC-9700_HB0TR.ps1', 'gui/Gui.ps1', 'gui/Core.ps1', 'gui/Window.xaml', 'Start_Proxy_GUI.bat') {
        if ($names -notcontains $need) { throw "The download is incomplete: $need" }
    }
    if ((Get-InstalledVersion $stage) -ne $Update.Version) { throw 'The download contains another version.' }
    foreach ($script in Get-ChildItem -LiteralPath $stage -Filter '*.ps1' -Recurse) {
        $tokens = $null; $errors = $null
        [void][Management.Automation.Language.Parser]::ParseFile($script.FullName, [ref]$tokens, [ref]$errors)
        if ($errors.Count -gt 0) { throw "The download contains a damaged file: $($script.Name)" }
    }
    return [pscustomobject]@{ Stage = $stage; Names = $names }
}

# Backs up to _OLD, then replaces the program files. On an error everything is put back.
# proxy_config.ini belongs to the user: the new one is stored as proxy_config.default.ini.
function Install-Update([string]$Root, $Expanded, [version]$Installed) {
    if (Test-Path -LiteralPath (Join-Path $Root '.git')) { throw 'This folder belongs to git. Please update it there.' }
    $backup = Join-Path $Root "_OLD\V$(Format-Version $Installed)"; $n = 2
    while (Test-Path -LiteralPath $backup) { $backup = Join-Path $Root "_OLD\V$(Format-Version $Installed)_$n"; $n++ }
    New-Item -ItemType Directory -Path $backup -Force | Out-Null

    $jobs = foreach ($name in $Expanded.Names) {
        $to = if ($name -eq 'proxy_config.ini') { 'proxy_config.default.ini' } else { $name }
        [pscustomobject]@{ From = Join-Path $Expanded.Stage $name; To = Join-Path $Root $to; Saved = Join-Path $backup $to; Existed = $false; Done = $false }
    }
    Copy-Item -LiteralPath (Join-Path $Root 'proxy_config.ini') -Destination $backup
    foreach ($job in $jobs) {
        if (Test-Path -LiteralPath $job.To) {
            New-Item -ItemType Directory -Force -Path (Split-Path -Parent $job.Saved) | Out-Null
            Copy-Item -LiteralPath $job.To -Destination $job.Saved
            $job.Existed = $true
        }
    }
    try {
        foreach ($job in $jobs) {
            New-Item -ItemType Directory -Force -Path (Split-Path -Parent $job.To) | Out-Null
            $job.Done = $true
            Copy-Item -LiteralPath $job.From -Destination $job.To -Force
        }
    } catch {
        $reason = $_
        foreach ($job in $jobs) {
            if (-not $job.Done) { continue }
            if ($job.Existed) { Copy-Item -LiteralPath $job.Saved -Destination $job.To -Force }
            elseif (Test-Path -LiteralPath $job.To) { Remove-Item -LiteralPath $job.To -Force }
        }
        throw $reason
    }
    return $backup
}
