# Logic of the graphical interface without any window code, so that
# tools/Test_Gui_Offline.ps1 can check it. Never opens a COM port.

$script:ProjectUrl    = 'https://github.com/HB0TR/VarAC-QSY-CAT-Proxy-for-IC-9700'
$script:Lightning     = 'hb0tr@bitbox.cash'   # Lightning address for donations
# QR code of exactly this address, 25 by 25 modules. Make a new one if the address changes.
$script:LightningQr   = 'M0,0h7v1h-7zM8,0h1v1h-1zM10,0h2v1h-2zM13,0h2v1h-2zM18,0h7v1h-7zM0,1h1v1h-1zM6,1h1v1h-1zM13,1h2v1h-2zM18,1h1v1h-1zM24,1h1v1h-1zM0,2h1v1h-1zM2,2h3v1h-3zM6,2h1v1h-1zM9,2h3v1h-3zM15,2h2v1h-2zM18,2h1v1h-1zM20,2h3v1h-3zM24,2h1v1h-1zM0,3h1v1h-1zM2,3h3v1h-3zM6,3h1v1h-1zM8,3h2v1h-2zM16,3h1v1h-1zM18,3h1v1h-1zM20,3h3v1h-3zM24,3h1v1h-1zM0,4h1v1h-1zM2,4h3v1h-3zM6,4h1v1h-1zM8,4h1v1h-1zM10,4h1v1h-1zM14,4h3v1h-3zM18,4h1v1h-1zM20,4h3v1h-3zM24,4h1v1h-1zM0,5h1v1h-1zM6,5h1v1h-1zM8,5h1v1h-1zM11,5h2v1h-2zM16,5h1v1h-1zM18,5h1v1h-1zM24,5h1v1h-1zM0,6h7v1h-7zM8,6h1v1h-1zM10,6h1v1h-1zM12,6h1v1h-1zM14,6h1v1h-1zM16,6h1v1h-1zM18,6h7v1h-7zM8,7h6v1h-6zM16,7h1v1h-1zM0,8h1v1h-1zM4,8h1v1h-1zM6,8h3v1h-3zM10,8h1v1h-1zM13,8h1v1h-1zM16,8h6v1h-6zM24,8h1v1h-1zM2,9h1v1h-1zM5,9h1v1h-1zM7,9h1v1h-1zM9,9h2v1h-2zM13,9h4v1h-4zM20,9h1v1h-1zM23,9h1v1h-1zM0,10h3v1h-3zM4,10h1v1h-1zM6,10h1v1h-1zM8,10h1v1h-1zM10,10h1v1h-1zM12,10h1v1h-1zM15,10h1v1h-1zM17,10h1v1h-1zM21,10h3v1h-3zM1,11h5v1h-5zM10,11h2v1h-2zM14,11h6v1h-6zM22,11h3v1h-3zM0,12h2v1h-2zM3,12h1v1h-1zM6,12h1v1h-1zM13,12h2v1h-2zM17,12h2v1h-2zM21,12h2v1h-2zM24,12h1v1h-1zM0,13h1v1h-1zM3,13h1v1h-1zM8,13h3v1h-3zM12,13h1v1h-1zM15,13h2v1h-2zM20,13h2v1h-2zM5,14h2v1h-2zM9,14h1v1h-1zM11,14h5v1h-5zM18,14h2v1h-2zM21,14h2v1h-2zM2,15h1v1h-1zM5,15h1v1h-1zM7,15h1v1h-1zM9,15h3v1h-3zM13,15h1v1h-1zM16,15h1v1h-1zM18,15h1v1h-1zM20,15h1v1h-1zM22,15h2v1h-2zM0,16h2v1h-2zM4,16h3v1h-3zM8,16h3v1h-3zM12,16h2v1h-2zM16,16h7v1h-7zM8,17h1v1h-1zM13,17h2v1h-2zM16,17h1v1h-1zM20,17h1v1h-1zM0,18h7v1h-7zM8,18h1v1h-1zM16,18h1v1h-1zM18,18h1v1h-1zM20,18h2v1h-2zM0,19h1v1h-1zM6,19h1v1h-1zM10,19h1v1h-1zM12,19h1v1h-1zM14,19h1v1h-1zM16,19h1v1h-1zM20,19h1v1h-1zM22,19h1v1h-1zM0,20h1v1h-1zM2,20h3v1h-3zM6,20h1v1h-1zM8,20h1v1h-1zM10,20h2v1h-2zM13,20h2v1h-2zM16,20h5v1h-5zM24,20h1v1h-1zM0,21h1v1h-1zM2,21h3v1h-3zM6,21h1v1h-1zM10,21h1v1h-1zM12,21h1v1h-1zM16,21h4v1h-4zM23,21h2v1h-2zM0,22h1v1h-1zM2,22h3v1h-3zM6,22h1v1h-1zM11,22h4v1h-4zM18,22h2v1h-2zM21,22h3v1h-3zM0,23h1v1h-1zM6,23h1v1h-1zM9,23h3v1h-3zM13,23h1v1h-1zM15,23h1v1h-1zM17,23h2v1h-2zM20,23h1v1h-1zM22,23h2v1h-2zM0,24h7v1h-7zM8,24h3v1h-3zM12,24h2v1h-2zM18,24h3v1h-3zM22,24h3v1h-3z'
$script:Sponsors      = ''   # https://github.com/sponsors/HB0TR once GitHub has approved the page; no button while empty
$script:ReleasesUrl   = 'https://api.github.com/repos/HB0TR/VarAC-QSY-CAT-Proxy-for-IC-9700/releases?per_page=30'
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

# ---- Desktop ----------------------------------------------------------------

# Windows names the folder: with OneDrive the desktop is often not below the user's own folder.
$script:DesktopFolder = [Environment]::GetFolderPath('DesktopDirectory')
# Puts a shortcut to this program on the desktop. One that is there already is renewed, there is never a second one.
# It starts the .bat file, which keeps its name and place in an update.
function Save-DesktopShortcut([string]$Root, [string]$Desktop) {
    $target = Join-Path $Root 'Start_Proxy_GUI.bat'
    $shell = New-Object -ComObject WScript.Shell
    $file = Join-Path $Desktop 'QSY-CAT Proxy.lnk'
    foreach ($link in @(Get-ChildItem -LiteralPath $Desktop -Filter '*.lnk')) {
        if ($shell.CreateShortcut($link.FullName).TargetPath -eq $target) { $file = $link.FullName; break }
    }
    $shortcut = $shell.CreateShortcut($file)
    $shortcut.TargetPath = $target; $shortcut.WorkingDirectory = $Root
    $shortcut.IconLocation = (Join-Path $Root 'gui\App.ico') + ',0'
    $shortcut.Description = 'VarAC QSY-CAT Proxy for IC-9700'; $shortcut.WindowStyle = 7   # the black window of the .bat file stays small
    $shortcut.Save()
    if ($shell.CreateShortcut($file).TargetPath -ne $target) { throw $target }
    return $file
}

# ---- Guide ------------------------------------------------------------------

# Guide.de.txt and Guide.en.txt: '# ' heading, '1. ' step, '- ' point, 'name :: text', anything else is a paragraph.
function Read-Guide([string]$Path) {
    $step = 0
    foreach ($line in [IO.File]::ReadAllLines($Path)) {
        if ($line.Trim() -eq '') { $step = 0; continue }
        if ($line -match '^# (.+)$') { [pscustomobject]@{ Kind = 'Heading'; Mark = ''; Text = $Matches[1] } }
        elseif ($line -match '^1\. (.+)$') { $step++; [pscustomobject]@{ Kind = 'Step'; Mark = "$step."; Text = $Matches[1] } }
        elseif ($line -match '^- (.+)$') { [pscustomobject]@{ Kind = 'Point'; Mark = [string][char]0x2022; Text = $Matches[1] } }
        elseif ($line -match '^(.+?) :: (.+)$') { [pscustomobject]@{ Kind = 'Term'; Mark = $Matches[1]; Text = $Matches[2] } }
        else { [pscustomobject]@{ Kind = 'Text'; Mark = ''; Text = $line } }
    }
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

# The program behind a shortcut, otherwise the path itself.
function Resolve-VarAcProgram([string]$Path) {
    if ($Path -like '*.lnk' -and (Test-Path -LiteralPath $Path)) { return (New-Object -ComObject WScript.Shell).CreateShortcut($Path).TargetPath }
    return $Path
}

# Folders that may hold VarAC: the files known already, a running VarAC, shortcuts, usual places.
function Get-VarAcFolders([string[]]$Saved) {
    $folders = @()
    foreach ($file in $Saved) { $file = Resolve-VarAcProgram $file; if ($file) { $folders += Split-Path -Parent $file } }
    foreach ($p in @(Get-Process -Name 'VarAC' -ErrorAction SilentlyContinue)) { if ($p.Path) { $folders += Split-Path -Parent $p.Path } }
    foreach ($place in 'Desktop', 'CommonDesktopDirectory', 'Programs', 'CommonPrograms') {
        $path = [Environment]::GetFolderPath($place)
        if (-not $path) { continue }
        foreach ($link in @(Get-ChildItem -LiteralPath $path -Filter '*VarAC*.lnk' -Recurse:($place -like '*Programs') -ErrorAction SilentlyContinue)) {
            $target = Resolve-VarAcProgram $link.FullName
            if ($target -like '*\VarAC.exe') { $folders += Split-Path -Parent $target }
        }
    }
    $folders += 'C:\VarAC'
    foreach ($base in $env:ProgramFiles, ${env:ProgramFiles(x86)}, $env:LOCALAPPDATA) { if ($base) { $folders += Join-Path $base 'VarAC' } }
    return $folders
}
function Find-VarAcFile([string[]]$Saved, [string]$Name) {
    foreach ($folder in @(Get-VarAcFolders $Saved)) {
        $file = Join-Path $folder $Name
        if (Test-Path -LiteralPath $file) { return $file }
    }
    return ''
}

# A shortcut is allowed too, because it can carry the options of a second VarAC.
function Test-VarAcProgram([string]$Path) {
    return $Path -match '\.(exe|lnk)$' -and (Test-Path -LiteralPath $Path -PathType Leaf)
}
function Test-VarAcRunning([string]$Path) {
    $names = @('VarAC'); $target = Resolve-VarAcProgram $Path
    if ($target) { $names += [IO.Path]::GetFileNameWithoutExtension($target) }
    return @(Get-Process -Name $names -ErrorAction SilentlyContinue).Count -gt 0
}

# Reads the settings of VarAC that matter for the proxy.
# VarAC.ini.default names the profile VarAC uses; without it, that is VarAC.ini.
# $Own is the file of this program for the applications launcher. Any other proxy there is reported.
function Read-VarAcSettings([string]$Folder, [string]$Own = '') {
    $name = 'VarAC.ini'; $default = Join-Path $Folder 'VarAC.ini.default'
    if (Test-Path -LiteralPath $default) {
        $line = @([IO.File]::ReadAllLines($default) | Where-Object { $_.Trim() })[0]
        if ($line -and (Test-Path -LiteralPath (Join-Path $Folder (Split-Path -Leaf $line.Trim())) -PathType Leaf)) { $name = Split-Path -Leaf $line.Trim() }
    }
    $file = Join-Path $Folder $name
    if (-not (Test-Path -LiteralPath $file)) { return $null }
    $settings = @{ File = $file; ProxyEntry = '' }; $section = ''
    foreach ($line in [IO.File]::ReadAllLines($file)) {
        if ($line -match '^\s*\[(.+)\]\s*$') { $section = $Matches[1] }
        elseif ($line -match '^\s*([^=;#]+?)\s*=\s*(.*?)\s*$') { $settings["$section/$($Matches[1])"] = $Matches[2] }
    }
    # Applications launcher: path|arguments|wait|restart if active|skip if active|close on exit|enable
    $launcher = Join-Path $Folder 'VarAC_applications_launcher.conf'
    if ($settings['OTHER/ApplicationsLauncherEnabled'] -eq 'ON' -and (Test-Path -LiteralPath $launcher)) {
        foreach ($line in [IO.File]::ReadAllLines($launcher)) {
            $field = $line.Split('|')
            if ($field.Count -ge 7 -and $field[6].Trim() -ne '0' -and "$($field[0]) $($field[1])" -match 'QSY-?CAT|Start_Proxy_GUI' -and $field[0].Trim().Trim('"') -ne $Own) { $settings.ProxyEntry = $field[0].Trim(); break }
        }
    }
    return $settings
}

# The entry for this program: wait 5 seconds, the switches as in docs/images/application-launcher.jpg.
function New-LauncherLine([string]$Own) { return "$Own||5|0|1|1|1" }

# One character per byte, so that everything that is not changed keeps its encoding.
function Read-Bytes([string]$Path) {
    if (-not (Test-Path -LiteralPath $Path)) { return $null }
    return [Text.Encoding]::GetEncoding(28591).GetString([IO.File]::ReadAllBytes($Path))
}

# What has to change in VarAC so that it opens this program. Nothing is written yet.
# Problem is a text key if this cannot be done safely. Files is empty if the entry is there already.
function Get-LauncherPlan([string]$Folder, [string]$Own) {
    $launcher = Join-Path $Folder 'VarAC_applications_launcher.conf'
    $plan = [pscustomobject]@{ Problem = ''; Launcher = $launcher; Profile = ''; Replaced = @(); Files = @() }
    $settings = Read-VarAcSettings $Folder $Own
    if (-not $settings) { $plan.Problem = 'LpNoProfile'; return $plan }
    $plan.Profile = $settings.File
    $before = [string](Read-Bytes $launcher); $ini = Read-Bytes $settings.File
    if ($Own -match '[^\x20-\x7E]' -or $before.Contains([char]0) -or $ini.Contains([char]0)) { $plan.Problem = 'LpEncoding'; return $plan }

    # Each row keeps its own line end. A proxy is replaced, otherwise the first empty row or a new one is used.
    $rows = @([regex]::Split($before, '(?<=\n)') | Where-Object { $_ -ne '' })
    $proxies = @(); $free = -1; $used = 0
    for ($i = 0; $i -lt $rows.Count; $i++) {
        $field = ($rows[$i].TrimEnd("`r", "`n") -replace '^\xEF\xBB\xBF').Split('|')
        if ($field.Count -lt 7) { continue }
        $path = $field[0].Trim().Trim('"')
        if ($path) { $used++ } elseif ($free -lt 0) { $free = $i }
        if ($path -eq $Own -or "$($field[0]) $($field[1])" -match 'QSY-?CAT|Start_Proxy_GUI') { $proxies += [pscustomobject]@{ Row = $i; Path = $path; On = $field[6].Trim() -ne '0' } }
    }
    if ($proxies.Count -ne 1 -or $proxies[0].Path -ne $Own -or -not $proxies[0].On) {
        $line = New-LauncherLine $Own
        $target = $(if ($proxies.Count -gt 0) { $proxies[0].Row } else { $free })
        if ($target -lt 0 -and $used -ge 10) { $plan.Problem = 'LpFull'; return $plan }
        $plan.Replaced = @($proxies | Where-Object Path -ne $Own | ForEach-Object { $_.Path })
        $after = ''
        for ($i = 0; $i -lt $rows.Count; $i++) {
            if ($i -eq $target) { $after += [regex]::Match($rows[$i], '^(\xEF\xBB\xBF)?').Value + $line + [regex]::Match($rows[$i], '\r?\n$').Value }
            elseif (@($proxies | Where-Object Row -eq $i).Count -eq 0) { $after += $rows[$i] }
        }
        if ($target -lt 0) {
            $nl = $(if ($before.Contains("`n") -and -not $before.Contains("`r`n")) { "`n" } else { "`r`n" })
            if ($after -ne '' -and -not $after.EndsWith("`n")) { $after += $nl }
            $after += $line + $nl
        }
        $plan.Files += [pscustomobject]@{ Path = $launcher; Before = $before; After = $after }
    }

    # The switch of the launcher in the profile VarAC uses.
    $section = ''; $found = $false; $after = ''
    foreach ($row in [regex]::Split($ini, '(?<=\n)')) {
        if ($row -match '^\s*\[(.+)\]\s*$') { $section = $Matches[1] }
        elseif ($section -eq 'OTHER' -and $row -match '^(\s*ApplicationsLauncherEnabled\s*=[ \t]*)([^\r\n]*?)(\s*)$') {
            $found = $true
            if ($Matches[2] -ne 'ON') { $row = $Matches[1] + 'ON' + $Matches[3] }
        }
        $after += $row
    }
    if (-not $found) { $plan.Problem = 'LpSwitch'; return $plan }
    if ($after -cne $ini) { $plan.Files += [pscustomobject]@{ Path = $settings.File; Before = $ini; After = $after } }
    return $plan
}

# Writes exactly what was shown. Returns the backups. On an error everything is put back.
function Save-LauncherPlan($Plan) {
    foreach ($file in $Plan.Files) { if ([string](Read-Bytes $file.Path) -cne $file.Before) { throw "$($file.Path) has changed in the meantime." } }
    $stamp = (Get-Date).ToString('yyyyMMdd-HHmmss', $script:Invariant); $done = @(); $backups = @()
    try {
        foreach ($file in $Plan.Files) {
            $backup = ''
            if (Test-Path -LiteralPath $file.Path) { $backup = '{0}.{1}.bak' -f $file.Path, $stamp; Copy-Item -LiteralPath $file.Path -Destination $backup; $backups += $backup }
            $done += [pscustomobject]@{ Path = $file.Path; Backup = $backup }
            Write-FileSafely $file.Path $file.After ([Text.Encoding]::GetEncoding(28591))
        }
    } catch {
        $reason = $_
        foreach ($file in $done) {
            if ($file.Backup) { Copy-Item -LiteralPath $file.Backup -Destination $file.Path -Force }
            elseif (Test-Path -LiteralPath $file.Path) { Remove-Item -LiteralPath $file.Path -Force }
        }
        throw $reason
    }
    return $backups
}

function Test-SameAddress([string]$Client, [string]$Server) {
    $local = 'localhost', '127.0.0.1', '::1'
    return $Server -eq '0.0.0.0' -or $Client -eq $Server -or ($Client -in $local -and $Server -in $local)
}

# What does not fit the proxy: text key and values for it. Settings that are missing are not judged.
function Get-VarAcProblems([hashtable]$VarAc, [hashtable]$Config) {
    if ($VarAc.ProxyEntry) { [pscustomobject]@{ Key = 'VaLauncher'; Values = @($VarAc.ProxyEntry) } }
    $type = $VarAc['RIG_CONTROL/RigFreqControlType']
    if ($type -and $type -ne 'CAT') { [pscustomobject]@{ Key = 'VaNoCat'; Values = @($type) } }
    elseif ($VarAc['RIG_COM_CONFIGS/TCPPort'] -and ($VarAc['RIG_COM_CONFIGS/TCPPort'] -ne $Config.LISTEN_PORT -or -not (Test-SameAddress $VarAc['RIG_COM_CONFIGS/TCPHost'] $Config.LISTEN_HOST))) {
        [pscustomobject]@{ Key = 'VaCatAddress'; Values = @("$($VarAc['RIG_COM_CONFIGS/TCPHost']):$($VarAc['RIG_COM_CONFIGS/TCPPort'])", "$($Config.LISTEN_HOST):$($Config.LISTEN_PORT)") }
    }
    $type = $VarAc['RIG_CONTROL/RigPTTControlType']
    if ($type -and $type -notlike 'HAMLIB*') { [pscustomobject]@{ Key = 'VaNoPtt'; Values = @($type) } }
    elseif ($VarAc['RIG_HAMLIB_CONFIG/HamlibRigctldPort'] -and ($VarAc['RIG_HAMLIB_CONFIG/HamlibRigctldPort'] -ne $Config.HAMLIB_PORT -or -not (Test-SameAddress $VarAc['RIG_HAMLIB_CONFIG/HamlibRigctldHost'] $Config.HAMLIB_HOST))) {
        [pscustomobject]@{ Key = 'VaPttAddress'; Values = @("$($VarAc['RIG_HAMLIB_CONFIG/HamlibRigctldHost']):$($VarAc['RIG_HAMLIB_CONFIG/HamlibRigctldPort'])", "$($Config.HAMLIB_HOST):$($Config.HAMLIB_PORT)") }
    }
    $rig = $VarAc['RIG_COM_CONFIGS/RigFreqControl']; $rf = $Config.VARAC_CAT_RF_10HZ -eq '1'
    if ($rig -and $rf -ne ($rig -eq $script:CatSection)) { [pscustomobject]@{ Key = $(if ($rf) { 'VaRigRf' } else { 'VaRigIf' }); Values = @($rig, $script:CatSection) } }
    $offset = $VarAc['RIG_CONTROL/FrequencyOffsetHZ']
    if ($rf -and $offset -and $offset -ne '0') { [pscustomobject]@{ Key = 'VaOffset'; Values = @($offset) } }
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
    param($Url)
    $ErrorActionPreference = 'Stop'; $ProgressPreference = 'SilentlyContinue'
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    $json = Invoke-WebRequest -UseBasicParsing -TimeoutSec 20 -UserAgent 'QSY-CAT-Proxy' -Uri $Url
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

    foreach ($need in 'VarAC_QSY-CAT_Proxy_IC-9700_HB0TR.ps1', 'gui/Gui.ps1', 'gui/Core.ps1', 'gui/Window.xaml', 'gui/Guide.de.txt', 'gui/Guide.en.txt', 'Start_Proxy_GUI.bat', 'Start_Proxy_GUI_from_VarAC.bat') {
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

# Loads the new window without showing it, before anything is replaced.
function Test-UpdateStarts([string]$Stage) {
    $info = New-Object Diagnostics.ProcessStartInfo 'powershell.exe', "-NoProfile -STA -ExecutionPolicy Bypass -File `"$(Join-Path $Stage 'gui\Gui.ps1')`" -NoShow"
    $info.UseShellExecute = $false; $info.CreateNoWindow = $true
    $process = [Diagnostics.Process]::Start($info)
    try {
        if (-not $process.WaitForExit(60000)) { $process.Kill(); return $false }
        return $process.ExitCode -eq 0
    } finally { $process.Dispose() }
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
