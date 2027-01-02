# Offline checks for the graphical interface. Never opens a COM port and never contacts GitHub.
# On Windows it also opens the real window and runs the real proxy script, in a temporary
# folder, with its SerialPort replaced by a simulated IC-9700.
param([string]$ScreenshotFolder = '')
$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
. (Join-Path $repo 'gui/Core.ps1')
$onWindows = $env:OS -eq 'Windows_NT'

function Assert([bool]$Condition, [string]$Name) { if (-not $Condition) { throw "FAILED: $Name" }; Write-Host "OK: $Name" }
function Assert-Throws([scriptblock]$Action, [string]$Name) { $thrown = $false; try { & $Action } catch { $thrown = $true }; Assert $thrown $Name }

$temp = Join-Path ([IO.Path]::GetTempPath()) ('qsycat-gui-test-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $temp | Out-Null
$children = @()
try {
    # ---- Frequencies and settings file
    foreach ($text in "10'489,595", '10,489.595', '10489.595', '10489,595', "10$([char]0x2019)489,595") { Assert ((ConvertFrom-MHzText $text) -eq 10489595000) "MHz text $text" }
    foreach ($text in '', 'abc', '10.489.595.000', '433,5950001', '-5', '1,2,3') { Assert ($null -eq (ConvertFrom-MHzText $text)) "unclear MHz text '$text' is refused" }
    Assert ((ConvertTo-MHzText 10489597550 'de') -eq "10'489,597550") 'German frequency text'
    Assert ((ConvertTo-MHzText 433595000 'en' -Short) -eq '433.595') 'short frequency text'
    Assert ((ConvertTo-MHzText 433597550 'en' -Short) -eq '433.59755') 'short text keeps every digit that counts'

    $ini = Join-Path $temp 'proxy_config.ini'
    Copy-Item -LiteralPath (Join-Path $repo 'proxy_config.ini') -Destination $ini
    [IO.File]::WriteAllText($ini, ([IO.File]::ReadAllText($ini) -replace '(?m)^RADIO_PORT=\w+', 'RADIO_PORT=COM5'))   # the user's file may already say COM4
    $before = [IO.File]::ReadAllLines($ini)
    Save-ProxyConfig $ini @{ RADIO_PORT = 'COM4'; NEW_OPTION = '7' }
    $after = [IO.File]::ReadAllLines($ini)
    Assert ($after.Count -eq $before.Count + 1 -and $after[-1] -eq 'NEW_OPTION=7') 'a missing option is appended'
    Assert (@(Compare-Object $before $after).Count -eq 3) 'only the changed line differs, comments stay'
    $cfg = Read-ProxyConfig $ini
    Assert ($cfg.RADIO_PORT -eq 'COM4' -and (Get-InvalidOptions $cfg).Count -eq 0) 'saved settings are valid'
    $plan = Get-FrequencyPlan $cfg
    Assert ($plan.Rx -eq 433595000 -and $plan.Tx -eq 144095000 -and $plan.Ok) 'frequency plan'
    $cfg.LISTEN_PORT = '70000'; $cfg.CIV_ADDRESS = 'XY'; $cfg.QO100_DL_RF_HZ = 'abc'
    Assert (((Get-InvalidOptions $cfg) -join ',') -eq 'LISTEN_PORT,QO100_DL_RF_HZ,CIV_ADDRESS') 'invalid options are named'
    $cfg = Read-ProxyConfig $ini
    Assert ((Get-InvalidFormOptions $cfg).Count -eq 0) 'the delivered settings pass the checks of the window'
    $cfg.LOG_FILE = 'proxy_config.ini'; $cfg.LOG_BACKUP_COUNT = '0'; $cfg.HAMLIB_PORT = $cfg.LISTEN_PORT; $cfg.TX_IF_MIN_HZ = $cfg.TX_IF_MAX_HZ
    Assert (((Get-InvalidFormOptions $cfg) -join ',') -eq 'LOG_BACKUP_COUNT,LOG_FILE,HAMLIB_PORT,TX_IF_MAX_HZ') 'wrong entries in the window are named'

    # ---- Ports of the radio
    $devices = @(
        [pscustomobject]@{ Name = 'Silicon Labs CP210x USB to UART Bridge (COM4)'; DeviceId = 'USB\VID_10C4&PID_EA60\IC-9700_12345678_A' },
        [pscustomobject]@{ Name = 'Silicon Labs CP210x USB to UART Bridge (COM3)'; DeviceId = 'USB\VID_10C4&PID_EA60\IC-9700_12345678_B' },
        [pscustomobject]@{ Name = 'USB Serial Port (COM7)'; DeviceId = 'FTDIBUS\VID_0403+PID_6001+ABCDA\0000' })
    Assert (((ConvertTo-PortList $devices | ForEach-Object { $_.Port + $_.Side }) -join ',') -eq 'COM4A,COM3B,COM7') 'CI-V port is recognized'

    # ---- Proxy output
    $status = ConvertFrom-StatusLine '@STATUS rx=433595000 tx=-1 ptt=1 cat=0 ham=1 txread=1'
    Assert ($status.Rx -eq 433595000 -and $status.Tx -eq -1 -and $status.Ptt -and -not $status.Cat -and $status.Ham -and $status.TxRead -eq 1) 'status line'
    Assert ((Get-LogCategory 'PTT TX ON (1C 00 01) | TX FE FE') -eq 'PTT' -and (Get-LogCategory 'PTT OFF ERROR: radio did not acknowledge TX OFF.') -eq 'Error') 'log categories'
    # The window depends on these log lines; a renamed line must fail here.
    $proxyText = [IO.File]::ReadAllText((Join-Path $repo 'VarAC_QSY-CAT_Proxy_IC-9700_HB0TR.ps1'))
    foreach ($line in 'RADIO READY', 'VarAC CAT connected.', 'VarAC Hamlib/PTT connected.', 'FREQ: SAT', 'TX FOLLOW: SAT', 'PTT = TX', 'PTT = RX', 'PTT -> TX', 'SAFETY STOP: USB SEND', 'SAFETY STOP: radio', 'PTT OFF ERROR', 'EXIT SAFETY WARNING', 'VarAC CAT connection closed.') {
        Assert ($proxyText.Contains('"' + $line) -and (Get-EventKey $line) -ne '') "proxy log line '$line' is known"
    }
    Assert ($proxyText.Contains('@"' + $script:StopEventName + '"')) 'same stop signal name in proxy and window'

    # ---- Guide: both languages have the same rows, and every name in quotes is in the window
    $guide = @{}; foreach ($language in 'de', 'en') { $guide[$language] = @(Read-Guide (Join-Path $repo "gui/Guide.$language.txt")) }
    Assert ($guide.de.Count -gt 50 -and (($guide.de | ForEach-Object { $_.Kind + $_.Mark.Length * ($_.Kind -ne 'Term') }) -join ',') -eq (($guide.en | ForEach-Object { $_.Kind + $_.Mark.Length * ($_.Kind -ne 'Term') }) -join ',')) 'the guide has the same rows in both languages'
    $ast = [Management.Automation.Language.Parser]::ParseFile((Join-Path $repo 'gui/Gui.ps1'), [ref]$null, [ref]$null)
    $texts = $ast.Find({ param($n) $n -is [Management.Automation.Language.AssignmentStatementAst] -and $n.Left.Extent.Text -eq '$script:Texts' }, $true).Right.Expression.SafeGetValue()
    $inVarAc = 'USB SEND', 'Frequency control', 'IC-9700 QO-100 Proxy RF 10Hz', 'Icom IC-9700', 'Offset Hz', 'Load last frequency', 'Applications launcher'   # names in VarAC and on the radio
    $open = [string][char]0xAB; $close = [string][char]0xBB; $unknown = @()
    for ($i = 0; $i -lt $guide.de.Count; $i++) {
        $names = @([regex]::Matches($guide.de[$i].Text, "$open([^$close]+)$close") | ForEach-Object { $_.Groups[1].Value })
        $english = @([regex]::Matches($guide.en[$i].Text, '"([^"]+)"') | ForEach-Object { $_.Groups[1].Value })
        if ($names.Count -ne $english.Count) { $unknown += "row $i" }
        foreach ($name in $names) {
            $pairs = @($texts.Values | Where-Object { $_[0] -ceq $name } | ForEach-Object { $_[1] }) + @($inVarAc | Where-Object { $_ -ceq $name })
            if (@($pairs | Where-Object { $english -ccontains $_ }).Count -eq 0) { $unknown += $name }
        }
    }
    # The other way round: every button, tick, field and check of the window is explained in both languages.
    $keys = @([regex]::Matches([IO.File]::ReadAllText((Join-Path $repo 'gui/Window.xaml')), '<(?:Button|RadioButton|CheckBox) [^>]*Tag="(\w+)"') | ForEach-Object { $_.Groups[1].Value } | Where-Object { $_ -notin 'Close', 'Support', 'TabGuide' }) +
        'StopProxy', 'ComPort', 'Baud', 'Civ', 'StartDownlink', 'Lo', 'Delta', 'LogFileName', 'LogSize', 'LogCount', 'CatHost', 'CatPort', 'PttHost', 'PttPort', 'RxMin', 'RxMax', 'TxMin', 'TxMax', 'CatAdd', 'CatPick', 'UsbDriver' +
        @($texts.Keys | Where-Object { $_ -cmatch '^Ck[A-Z]' })
    $missing = @(foreach ($key in $keys | Select-Object -Unique) {
        $names = $texts[$key]
        if (-not ($guide.de | Where-Object { $_.Mark -ceq $names[0] -or $_.Text.Contains("$open$($names[0])$close") })) { "$key (de)" }
        if (-not ($guide.en | Where-Object { $_.Mark -ceq $names[1] -or $_.Text.Contains('"' + $names[1] + '"') })) { "$key (en)" }
    })
    Assert ($keys.Count -gt 50 -and $missing.Count -eq 0) "the guide explains all $($keys.Count) names of the window $($missing -join ', ')"
    Assert ($unknown.Count -eq 0) "names in the guide match the window in both languages $($unknown -join ', ')"

    # ---- VarAC rig definition
    $cat = Join-Path $temp 'VarAC_cat_commands.ini'
    $original = [byte[]](0x5B, 0x41, 0x5D, 0x0D, 0x0A, 0xE4)   # "[A]" and an ANSI umlaut without a line end
    [IO.File]::WriteAllBytes($cat, $original)
    $section = Join-Path $repo 'docs/VarAC-QO100-RF10Hz-CAT.ini'
    $backup = Add-CatSection $cat $section
    Assert (Test-CatSection $cat) 'rig definition is added'
    Assert ((([IO.File]::ReadAllBytes($cat))[0..5] -join ',') -eq ($original -join ',') -and ([IO.File]::ReadAllBytes($backup) -join ',') -eq ($original -join ',')) 'existing content stays, backup is identical'
    $size = (Get-Item -LiteralPath $cat).Length; [void](Add-CatSection $cat $section)
    Assert ((Get-Item -LiteralPath $cat).Length -eq $size) 'rig definition is never added twice'

    # ---- Updates
    function New-Release([string]$Version, [bool]$Pre, [bool]$Complete = $true) {
        $assets = @([pscustomobject]@{ name = "VarAC_QSY-CAT_Proxy_IC-9700_HB0TR_V$Version.zip"; browser_download_url = 'zip' })
        if ($Complete) { $assets += [pscustomobject]@{ name = 'SHA256SUMS.txt'; browser_download_url = 'sums' } }
        [pscustomobject]@{ tag_name = "v$Version"; prerelease = $Pre; draft = $false; html_url = ''; assets = $assets }
    }
    $releases = @((New-Release '5.03' $false), (New-Release '9.01' $false), (New-Release '9.10' $true), (New-Release '9.02' $true), (New-Release '9.50' $true $false))
    Assert ((Select-Update $releases (ConvertTo-ProxyVersion '9.00') $true).Version -eq (ConvertTo-ProxyVersion '9.10')) 'newest complete release is offered'
    Assert ((Select-Update $releases (ConvertTo-ProxyVersion '9.00') $false).Version -eq (ConvertTo-ProxyVersion '9.01')) 'pre-releases can be left out'
    $order = '5.07', '5.08-beta', '5.08-beta2', '5.08-beta10', '5.08', '5.09-beta' | ForEach-Object { ConvertTo-ProxyVersion $_ }
    for ($i = 1; $i -lt $order.Count; $i++) { if ($order[$i] -le $order[$i - 1]) { throw 'FAILED: order of beta and final versions' } }
    Assert ((($order | ForEach-Object { Format-Version $_ }) -join ' ') -eq '5.07 5.08-beta 5.08-beta2 5.08-beta10 5.08 5.09-beta') 'beta versions sort before the final version and keep their name'
    $betas = @((New-Release '9.20-beta' $true), (New-Release '9.20-beta2' $true))
    Assert ((Format-Version (Select-Update $betas (ConvertTo-ProxyVersion '9.20-beta') $true).Version) -eq '9.20-beta2') 'a beta gets the next beta'
    Assert ((Format-Version (Select-Update ($betas + (New-Release '9.20' $false)) (ConvertTo-ProxyVersion '9.20-beta2') $false).Version) -eq '9.20') 'a beta gets the final version'
    Assert ((Format-Version (Get-InstalledVersion $repo)) -eq ([regex]::Match([IO.File]::ReadAllText((Join-Path $repo 'CITATION.cff')), '(?m)^version:\s*"?([^"\s]+)').Groups[1].Value)) 'version keeps its leading zero'
    Assert ($null -eq (Select-Update $releases (ConvertTo-ProxyVersion '9.10') $true)) 'no older release is ever offered'

    $root = Join-Path $temp 'installed'; $download = Join-Path $temp 'download'; $source = Join-Path $temp 'source'
    foreach ($folder in $root, $download, $source) { New-Item -ItemType Directory -Path $folder | Out-Null }
    foreach ($name in 'VarAC_QSY-CAT_Proxy_IC-9700_HB0TR.ps1', 'Start_Proxy_GUI.bat', 'Start_Proxy_GUI_from_VarAC.bat', 'proxy_config.ini', 'CITATION.cff', 'gui') {
        Copy-Item -LiteralPath (Join-Path $repo $name) -Destination $root -Recurse
        Copy-Item -LiteralPath (Join-Path $repo $name) -Destination $source -Recurse
    }
    $installed = Get-InstalledVersion $root
    $cff = Join-Path $source 'CITATION.cff'
    [IO.File]::WriteAllText($cff, ([IO.File]::ReadAllText($cff) -replace '(?m)^version:.*$', 'version: "9.10"'))
    [IO.File]::WriteAllText((Join-Path $source 'new.txt'), 'new'); [IO.File]::WriteAllText((Join-Path $root 'proxy_config.ini'), 'MINE=1')
    $update = [pscustomobject]@{ Version = (ConvertTo-ProxyVersion '9.10'); ZipName = 'u.zip' }
    Compress-Archive -Path (Join-Path $source '*') -DestinationPath (Join-Path $download 'update.zip')
    $sums = Join-Path $download 'SHA256SUMS.txt'
    [IO.File]::WriteAllText($sums, ('0' * 64) + '  u.zip')
    Assert-Throws { Expand-Update $download $update } 'wrong checksum is refused'
    [IO.File]::WriteAllText($sums, (Get-FileHash -LiteralPath (Join-Path $download 'update.zip') -Algorithm SHA256).Hash.ToLowerInvariant() + '  u.zip')
    Assert-Throws { Expand-Update $download ([pscustomobject]@{ Version = (ConvertTo-ProxyVersion '9.11'); ZipName = 'u.zip' }) } 'another version is refused'
    $expanded = Expand-Update $download $update
    if ($env:OS -eq 'Windows_NT') {
    Assert (Test-UpdateStarts $expanded.Stage) 'the new version starts in a trial run'
    $stageGui = Join-Path $expanded.Stage 'gui\Gui.ps1'; $good = [IO.File]::ReadAllText($stageGui)
    [IO.File]::WriteAllText($stageGui, $good.Replace('if ($NoShow) { return }', 'throw "does not start"'), (New-Object Text.UTF8Encoding $true))
    Assert (-not (Test-UpdateStarts $expanded.Stage)) 'a version that does not start is found before anything is replaced'
    [IO.File]::WriteAllText($stageGui, $good, (New-Object Text.UTF8Encoding $true))
    }
    $broken = [pscustomobject]@{ Stage = $expanded.Stage; Names = @($expanded.Names) + 'missing.txt' }
    Assert-Throws { Install-Update $root $broken $installed } 'a failing installation is reported'
    Assert ((Get-InstalledVersion $root) -eq $installed -and -not (Test-Path -LiteralPath (Join-Path $root 'new.txt'))) 'a failing installation is undone'
    $saved = Install-Update $root $expanded $installed
    Assert ((Get-InstalledVersion $root) -eq (ConvertTo-ProxyVersion '9.10') -and (Test-Path -LiteralPath (Join-Path $root 'new.txt'))) 'update is installed'
    Assert ([IO.File]::ReadAllText((Join-Path $root 'proxy_config.ini')) -eq 'MINE=1' -and (Test-Path -LiteralPath (Join-Path $root 'proxy_config.default.ini'))) 'own settings are kept'
    Assert ((Get-InstalledVersion $saved) -eq $installed) 'previous version is in _OLD'

    # ---- Settings of VarAC, as VarAC writes them
    $varAc = Join-Path $temp 'varac'; New-Item -ItemType Directory -Path $varAc | Out-Null
    $profileText = "[RIG_CONTROL]`r`nRigFreqControlType=CAT`r`nRigPTTControlType=HAMLIB-RIGCTLD`r`nFrequencyOffsetHZ=-10056000000`r`n[RIG_COM_CONFIGS]`r`nRigFreqControl=Icom IC-9700`r`nTCPHost=127.0.0.1`r`nTCPPort=9701`r`n[RIG_HAMLIB_CONFIG]`r`nHamlibRigctldHost=localhost`r`nHamlibRigctldPort=4532`r`n[OTHER]`r`nApplicationsLauncherEnabled=ON`r`n"
    $launcherLine = 'C:\HAM\VarAC\VarAC_QSY-CAT_Proxy\Start_VarAC_QSY-CAT_Proxy.bat||5|0|1|1|'
    Assert ($null -eq (Read-VarAcSettings $varAc)) 'a folder without VarAC settings is not judged'
    [IO.File]::WriteAllText((Join-Path $varAc 'VarAC.ini'), $profileText.Replace('9701', '1111'))
    [IO.File]::WriteAllText((Join-Path $varAc 'Sat.ini'), $profileText); [IO.File]::WriteAllText((Join-Path $varAc 'VarAC.ini.default'), "Sat.ini`r`n")
    [IO.File]::WriteAllText((Join-Path $varAc 'VarAC_applications_launcher.conf'), "C:\Log\Logger.exe||5|0|1|1|1`r`n${launcherLine}1`r`n")
    $ifMode = @{ LISTEN_HOST = '127.0.0.1'; LISTEN_PORT = '9701'; HAMLIB_HOST = '127.0.0.1'; HAMLIB_PORT = '4532'; VARAC_CAT_RF_10HZ = '0' }
    function Get-ProblemKeys($Config) { (@(Get-VarAcProblems (Read-VarAcSettings $varAc) $Config | ForEach-Object { $_.Key }) -join ' ') }
    Assert ((Get-ProblemKeys $ifMode) -eq 'VaLauncher') 'an old proxy in the launcher of VarAC is found, the active profile fits'
    [IO.File]::WriteAllText((Join-Path $varAc 'VarAC_applications_launcher.conf'), "C:\Log\Logger.exe||5|0|1|1|1`r`n${launcherLine}0`r`n")
    Assert ((Get-ProblemKeys $ifMode) -eq '') 'a disabled launcher entry is fine'

    # The entry for VarAC, written to copies only.
    $conf = Join-Path $varAc 'VarAC_applications_launcher.conf'; $own = 'C:\HAM\New proxy\Start_Proxy_GUI_from_VarAC.bat'; $ownLine = New-LauncherLine $own
    $latin = [Text.Encoding]::GetEncoding(28591); $sat = Join-Path $varAc 'Sat.ini'; $umlaut = [string][char]0xE4
    [IO.File]::WriteAllText($conf, "C:\L${umlaut}rm\Logger.exe|-a|5|0|1|1|1`n${launcherLine}1`nC:\Other\App.exe||9|1|0|0|0", $latin)
    [IO.File]::WriteAllText($sat, $profileText.Replace('Enabled=ON', 'Enabled=OFF') + "Name=L${umlaut}rm`r`n", $latin)
    $confBefore = [IO.File]::ReadAllText($conf, $latin)
    $plan = Get-LauncherPlan $varAc $own
    Assert ($plan.Problem -eq '' -and $plan.Files.Count -eq 2 -and ($plan.Replaced -join '') -eq $launcherLine.Split('|')[0] -and [IO.File]::ReadAllText($conf, $latin) -ceq $confBefore) 'the plan names the old proxy and writes nothing'
    $backups = @(Save-LauncherPlan $plan)
    Assert ([IO.File]::ReadAllText($conf, $latin) -ceq "C:\L${umlaut}rm\Logger.exe|-a|5|0|1|1|1`n$ownLine`nC:\Other\App.exe||9|1|0|0|0") 'only the row of the old proxy is replaced'
    Assert ([IO.File]::ReadAllText($sat, $latin) -ceq ($profileText + "Name=L${umlaut}rm`r`n")) 'only the switch changes in the active profile'
    Assert ($backups.Count -eq 2 -and [IO.File]::ReadAllText($backups[0], $latin) -ceq $confBefore) 'both files have a backup'
    Assert ((Get-LauncherPlan $varAc $own).Files.Count -eq 0) 'a second time there is nothing to do'
    [IO.File]::WriteAllText($conf, "$own||12|0|1|1|1`r`n"); Assert ((Get-LauncherPlan $varAc $own).Files.Count -eq 0) 'an own entry with another wait time is kept'
    [IO.File]::WriteAllText($conf, "$own||5|0|1|1|0`r`n${launcherLine}1`r`n"); Assert ((Get-LauncherPlan $varAc $own).Files[0].After -ceq "$ownLine`r`n") 'several proxies become one'
    [IO.File]::WriteAllText($conf, "C:\A.exe||5|0|1|1|1"); Assert ((Get-LauncherPlan $varAc $own).Files[0].After -ceq "C:\A.exe||5|0|1|1|1`r`n$ownLine`r`n") 'a new entry goes below the others'
    $plan = Get-LauncherPlan $varAc $own; [IO.File]::WriteAllText($conf, 'changed'); Assert-Throws { Save-LauncherPlan $plan } 'a file that has changed in the meantime is not overwritten'
    [IO.File]::WriteAllText($conf, "C:\A.exe||5|0|1|1|1`r`n" * 10); Assert ((Get-LauncherPlan $varAc $own).Problem -eq 'LpFull') 'a full list is reported'
    Assert ((Get-LauncherPlan $varAc "C:\L${umlaut}rm\Start_Proxy_GUI_from_VarAC.bat").Problem -eq 'LpEncoding') 'a path with special characters is left to the user'
    [IO.File]::Delete($conf); [void](Save-LauncherPlan (Get-LauncherPlan $varAc $own)); Assert ([IO.File]::ReadAllText($conf) -ceq "$ownLine`r`n") 'a missing list is created'
    Assert ((Read-VarAcSettings $varAc $own).ProxyEntry -eq '') 'the own entry is no old proxy'
    [IO.File]::WriteAllText($sat, $profileText.Replace('ApplicationsLauncherEnabled', 'Something')); [IO.File]::Delete($conf); Assert ((Get-LauncherPlan $varAc $own).Problem -eq 'LpSwitch') 'a profile without the switch is left alone'

    $rfMode = $ifMode.Clone(); $rfMode.VARAC_CAT_RF_10HZ = '1'; $rfMode.LISTEN_PORT = '9702'; $rfMode.HAMLIB_HOST = '192.168.1.5'
    Assert ((Get-ProblemKeys $rfMode) -eq 'VaCatAddress VaPttAddress VaRigRf VaOffset') 'wrong addresses, rig and offset are found'
    [IO.File]::WriteAllText((Join-Path $varAc 'Sat.ini'), $profileText.Replace('Type=CAT', 'Type=OMNIRIG').Replace('HAMLIB-RIGCTLD', 'RTS').Replace('Icom IC-9700', $script:CatSection))
    Assert ((Get-ProblemKeys $ifMode) -eq 'VaNoCat VaNoPtt VaRigIf') 'wrong kinds of control are found'

    if (-not $onWindows) { Write-Host 'Window tests skipped, they need Windows.'; return }

    # ---- Real window, real proxy script, simulated radio
    $live = Join-Path $temp 'live (test)'
    New-Item -ItemType Directory -Path (Join-Path $live 'docs') -Force | Out-Null
    Copy-Item -LiteralPath (Join-Path $repo 'CITATION.cff') -Destination $live
    Copy-Item -LiteralPath $section -Destination (Join-Path $live 'docs')
    Copy-Item -LiteralPath (Join-Path $repo 'proxy_config.ini') -Destination $live
    $liveIni = Join-Path $live 'proxy_config.ini'
    Save-ProxyConfig $liveIni @{ LISTEN_PORT = '19701'; HAMLIB_PORT = '14532'; VARAC_CAT_RF_10HZ = '1' }
    $simulator = @'

namespace QsyCatSimulation
{
    using System; using System.Collections.Generic; using System.IO.Ports;
    public sealed class SimulatedRadio : IDisposable
    {
        private long d0 = 144000000, d1 = 433000000; // MAIN/SUB reversed: the proxy must exchange them
        private byte selected = 0xD0, sat = 0; private readonly Queue<byte> rx = new Queue<byte>();
        public SimulatedRadio(string port, int baud, Parity parity, int bits, StopBits stop) { PortName = port; BaudRate = baud; }
        public string PortName; public int BaudRate; public Handshake Handshake; public bool DtrEnable, RtsEnable, IsOpen;
        public int ReadTimeout, WriteTimeout, ReadBufferSize, WriteBufferSize;
        public void Open() { if (DtrEnable || RtsEnable) throw new Exception("DTR and RTS must be LOW when the port opens."); IsOpen = true; } public void Close() { IsOpen = false; } public void Dispose() { }
        public int BytesToRead { get { return rx.Count; } }
        public int Read(byte[] b, int offset, int count) { int n = 0; while (n < count && rx.Count > 0) b[offset + n++] = rx.Dequeue(); return n; }
        // The test turns the knob with a file. The radio moves TX along, as with SAT tracking NOR.
        private bool turned;
        private void TurnKnob()
        {
            string knob = Environment.GetEnvironmentVariable("QSYCAT_TEST_KNOB");
            if (!System.IO.File.Exists(knob)) return;
            System.IO.File.Delete(knob); d0 += 2000; d1 += 2000; turned = true;
        }
        public void Write(byte[] f, int offset, int count)
        {
            TurnKnob();
            for (int i = 0; i < count; i++) rx.Enqueue(f[offset + i]);
            string p = BitConverter.ToString(f, 4, count - 5).Replace("-", " ");
            if (p == "1A 05 01 20")
            {
                if (DtrEnable || RtsEnable) throw new Exception("DTR and RTS must be LOW until USB SEND is known.");
                string send = Environment.GetEnvironmentVariable("QSYCAT_TEST_USB_SEND");
                if (send == "FA") Reply(0xFA); else Reply(0x1A, 0x05, 0x01, 0x20, Byte.Parse(send));
            }
            else if (DtrEnable != (Environment.GetEnvironmentVariable("QSYCAT_TEST_USB_SEND") != "FA") || RtsEnable != DtrEnable)
            {
                // PTT OFF is always allowed: the proxy sends it at the end, also after a refused start.
                if (p != "1C 00 00") throw new Exception("Wrong state of DTR and RTS."); Reply(0xFB);
            }
            else if (p == "16 5A") Reply(0x16, 0x5A, sat);
            else if (p == "16 5A 01") { sat = 1; Reply(0xFB); }
            else if (p == "07 B0") { long t = d0; d0 = d1; d1 = t; Reply(0xFB); }
            else if (p == "07 D1" && turned && !DtrEnable) Reply(0xFA);
            else if (p.StartsWith("07 ")) { selected = f[5]; Reply(0xFB); }
            else if (p == "04") Reply(0x04, 0x01, 0x02);
            else if (p == "1A 06") Reply(0x1A, 0x06, 0x01, 0x02);
            else if (p == "1C 00") Reply(0x1C, 0x00, 0x00);
            else if (p == "03")
            {
                long hz = selected == 0xD0 ? d0 : d1; byte[] o = new byte[6]; o[0] = 0x03;
                for (int i = 1; i < 6; i++) { o[i] = (byte)(((hz / 10 % 10) << 4) | (hz % 10)); hz /= 100; }
                Reply(o);
            }
            else if (p.StartsWith("05 "))
            {
                long hz = 0; for (int i = 9; i >= 5; i--) hz = hz * 100 + (f[i] >> 4) * 10 + (f[i] & 15);
                if (selected == 0xD0) d0 = hz; else d1 = hz; Reply(0xFB);
            }
            else Reply(0xFB);
        }
        private void Reply(params byte[] payload)
        {
            rx.Enqueue(0xFE); rx.Enqueue(0xFE); rx.Enqueue(0xE0); rx.Enqueue(0xA2); foreach (byte b in payload) rx.Enqueue(b); rx.Enqueue(0xFD);
        }
    }
}
'@
    $simulated = [regex]::Replace($proxyText, '\bSerialPort\b', 'QsyCatSimulation.SimulatedRadio')
    $end = $simulated.IndexOf("`n'@", $simulated.IndexOf("`$source = @'"))
    $liveProxy = Join-Path $live 'VarAC_QSY-CAT_Proxy_IC-9700_HB0TR.ps1'
    [IO.File]::WriteAllText($liveProxy, $simulated.Substring(0, $end) + $simulator + $simulated.Substring($end), (New-Object Text.UTF8Encoding $true))
    [IO.File]::WriteAllText((Join-Path $live 'gui_settings.json'), (@{ Language = 'de'; CheckUpdates = $false; CatFile = $cat } | ConvertTo-Json))
    [IO.File]::WriteAllBytes($cat, $original)

    . (Join-Path $repo 'gui/Gui.ps1') -Root $live -NoShow
    function Get-SerialDevices { $devices }

    function Step-Ui([int]$Milliseconds = 50) {
        $frame = New-Object Windows.Threading.DispatcherFrame
        $timer = New-Object Windows.Threading.DispatcherTimer -Property @{ Interval = [TimeSpan]::FromMilliseconds($Milliseconds) }
        $timer.Add_Tick({ $timer.Stop(); $frame.Continue = $false }.GetNewClosure()); $timer.Start()
        [Windows.Threading.Dispatcher]::PushFrame($frame)
    }
    function Wait-Ui([scriptblock]$Until, [string]$Name, [int]$Seconds = 40) {
        $limit = (Get-Date).AddSeconds($Seconds)
        while (-not (& $Until)) {
            if ((Get-Date) -gt $limit) { $script:LogRows | ForEach-Object { Write-Host "  $($_.Time) $($_.Text)" }; throw "FAILED: $Name (notice: $($UI.NoticeText.Text))" }
            Step-Ui
        }
        Write-Host "OK: $Name"
    }
    function Save-Screenshot([string]$Name) {
        if (-not $ScreenshotFolder) { return }
        New-Item -ItemType Directory -Force -Path $ScreenshotFolder | Out-Null
        Step-Ui 200
        $content = $script:Window.Content; $w = [int]$content.ActualWidth; $h = [int]$content.ActualHeight
        $bitmap = New-Object Windows.Media.Imaging.RenderTargetBitmap $w, $h, 96, 96, ([Windows.Media.PixelFormats]::Pbgra32); $bitmap.Render($content)
        $encoder = New-Object Windows.Media.Imaging.PngBitmapEncoder; $encoder.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($bitmap))
        $stream = [IO.File]::Create((Join-Path $ScreenshotFolder "$Name.png")); try { $encoder.Save($stream) } finally { $stream.Close() }
    }
    function Get-Check([string]$Id) { $script:Checks | Where-Object Id -eq $Id }
    function Connect-Tcp([int]$Port) { $c = New-Object Net.Sockets.TcpClient; $c.Connect('127.0.0.1', $Port); $script:clients += $c; return $c }
    function Send-Ham($Client, [string]$Text) {
        $stream = $Client.GetStream(); $b = [Text.Encoding]::ASCII.GetBytes($Text); $stream.Write($b, 0, $b.Length)
    }
    $script:clients = @()

    foreach ($key in $script:Texts.Keys) { if (@($script:Texts[$key]).Count -ne 2) { throw "Text '$key' needs German and English." } }
    $script:Window.Show(); $script:Window.Height = 800
    Wait-Ui { $script:Checks.Count -eq 9 } 'window opens and the start check runs'
    Assert ((Get-Check 'Usb').Blocks -and (Get-Check 'Cat').Result -eq 'Hint' -and $UI.CheckSummary.Text.Contains((T CkUsb))) 'wrong COM port and missing rig definition are reported'
    Assert ($UI.PageCheck.IsVisible -and -not $UI.CheckStart.IsEnabled) 'an open problem blocks the start'
    Save-Screenshot '1_Startpruefung_offen'
    Start-Proxy; Assert ($script:State -eq 'Stopped') 'start is refused while a problem is open'
    foreach ($id in 'Usb', 'Cat') { Invoke-CheckAction $id }
    Assert ((Read-ProxyConfig $liveIni).RADIO_PORT -eq 'COM4' -and (Test-CatSection $cat)) 'the buttons repair COM port and rig definition'
    Assert (@($script:Checks | Where-Object Blocks).Count -eq 0 -and $UI.CheckStart.IsEnabled) 'start is allowed afterwards'
    Save-Screenshot '2_Startpruefung_bereit'

    Show-Settings; $UI.DlBox.Text = "10'489,700"; $UI.OptFollow.IsChecked = $true; Save-Settings
    $cfg = Read-ProxyConfig $liveIni
    Assert ($cfg.QO100_DL_RF_HZ -eq '10489700000' -and $cfg.TX_FOLLOWS_RX_VFO -eq '1') 'settings are saved'
    $UI.OptVarAc.IsChecked = $true; $UI.VarAcBox.Text = Join-Path $temp 'missing.exe'; Save-Settings
    Assert ($UI.NoticeText.Text -eq (T VarAcBad) -and -not $script:Prefs.StartVarAc) 'starting VarAC needs an existing program'
    # A small program stands in for VarAC. It counts its starts, opens the file of its applications launcher, and keeps running.
    $fakeFolder = Join-Path $temp 'Fake VarAC'; $fake = Join-Path $fakeFolder 'QsyCat Fake VarAC.exe'; $starts = Join-Path $fakeFolder 'starts.txt'
    New-Item -ItemType Directory -Path $fakeFolder | Out-Null
    [IO.File]::WriteAllText((Join-Path $fakeFolder 'VarAC.ini'), $profileText.Replace('9701', '19701').Replace('4532', '14532').Replace('Icom IC-9700', $script:CatSection).Replace('-10056000000', '0'))
    [IO.File]::WriteAllText((Join-Path $fakeFolder 'VarAC_applications_launcher.conf'), "${launcherLine}1`r`n")
    Add-Type -OutputAssembly $fake -OutputType WindowsApplication -TypeDefinition 'public static class FakeVarAc { public static void Main() { System.IO.File.AppendAllText("starts.txt", "x"); if (System.IO.File.Exists("launch.txt")) System.Diagnostics.Process.Start(System.IO.File.ReadAllText("launch.txt")); System.Threading.Thread.Sleep(120000); } }'
    $link = Join-Path $temp 'VarAC link.lnk'; $shortcut = (New-Object -ComObject WScript.Shell).CreateShortcut($link); $shortcut.TargetPath = $fake; $shortcut.WorkingDirectory = $fakeFolder; $shortcut.Save()
    $UI.VarAcBox.Text = "`"$link`""; Save-Settings
    Assert ($script:Prefs.StartVarAc -and $script:Prefs.VarAcFile -eq $link -and -not (Test-VarAcRunning $link)) 'program for starting VarAC is saved'
    Assert ((Get-Check 'VarAc').Result -eq 'Hint' -and (Get-Check 'VarAc').Text.Contains('Start_VarAC_QSY-CAT_Proxy.bat') -and -not (Get-Check 'VarAc').Blocks) 'the start check warns that VarAC starts an old proxy'
    Show-Page 'Check'; Save-Screenshot '2_Startpruefung_VarAC'; Show-Page 'Settings'
    Show-VarAcProblems; Assert ($UI.Notice.IsVisible) 'the warning is also shown when the proxy or VarAC is started'; $UI.Notice.Visibility = 'Collapsed'
    Assert ($UI.DonateBox.Text -ceq 'hb0tr@bitbox.cash' -and ($UI.DonateSponsors.Visibility -eq 'Visible') -eq [bool]$script:Sponsors) 'the address for donations is shown, GitHub Sponsors only with a page'
    Assert ($UI.DonateQrCode.Data.Bounds.Width -eq 25 -and $UI.DonateQrCode.Data.Bounds.Height -eq 25) 'the QR code of the address is complete'
    # The shortcut goes into a folder that stands in for the desktop.
    $script:DesktopFolder = Join-Path $temp 'Desktop (OneDrive)'; New-Item -ItemType Directory -Path $script:DesktopFolder | Out-Null
    Copy-Item -LiteralPath (Join-Path $repo 'Start_Proxy_GUI.bat') -Destination $live
    New-Item -ItemType Directory -Path (Join-Path $live 'gui') | Out-Null; Copy-Item -LiteralPath (Join-Path $repo 'gui/App.ico') -Destination (Join-Path $live 'gui')
    $UI.DesktopButton.RaiseEvent((New-Object Windows.RoutedEventArgs ([Windows.Controls.Button]::ClickEvent)))
    $links = @(Get-ChildItem -LiteralPath $script:DesktopFolder); $made = (New-Object -ComObject WScript.Shell).CreateShortcut($links[0].FullName)
    Assert ($links.Count -eq 1 -and $links[0].Name -eq 'QSY-CAT Proxy.lnk' -and $made.TargetPath -eq (Join-Path $live 'Start_Proxy_GUI.bat') -and $made.WorkingDirectory -eq $live -and (Test-Path -LiteralPath $made.IconLocation.Split(',')[0]) -and $UI.NoticeText.Text.Contains('QSY-CAT Proxy')) 'the button puts a shortcut with an icon on the desktop'
    Rename-Item -LiteralPath $links[0].FullName -NewName 'My proxy.lnk'; [void](Save-DesktopShortcut $live $script:DesktopFolder)
    Assert ((@(Get-ChildItem -LiteralPath $script:DesktopFolder) -join ',') -like '*My proxy.lnk' -and @(Get-ChildItem -LiteralPath $script:DesktopFolder).Count -eq 1) 'a renamed shortcut is renewed, not doubled'
    Assert ($null -ne $script:Window.Icon) 'the window has its own icon'
    Step-Ui 200; $UI.SettingsScroll.ScrollToVerticalOffset(420); Save-Screenshot '3_Desktop'; $UI.Notice.Visibility = 'Collapsed'; $UI.SettingsScroll.ScrollToHome()
    # The button in the settings replaces the old proxy, but only after "Yes, enter it".
    $entry = Join-Path $fakeFolder 'VarAC_applications_launcher.conf'; $entryBefore = [IO.File]::ReadAllText($entry)
    function Push($Button) { $Button.RaiseEvent((New-Object Windows.RoutedEventArgs ([Windows.Controls.Button]::ClickEvent))) }
    Push $UI.CallEnter; Step-Ui 300; Save-Screenshot '3_Einstellungen_eintragen'
    Assert ($UI.CallPanel.IsVisible -and $UI.CallText.Text.Contains('Start_VarAC_QSY-CAT_Proxy.bat') -and $UI.CallLine.Text.StartsWith($script:CallFile) -and [IO.File]::ReadAllText($entry) -ceq $entryBefore) 'the change in VarAC is shown before anything is written'
    Push $UI.CallNo; Assert (-not $UI.CallPanel.IsVisible -and [IO.File]::ReadAllText($entry) -ceq $entryBefore) 'cancel writes nothing'
    Push $UI.CallEnter; Push $UI.CallYes
    Assert ([IO.File]::ReadAllText($entry) -ceq "$(New-LauncherLine $script:CallFile)`r`n" -and (Get-Check 'VarAc').Result -eq 'Ok' -and @(Get-ChildItem -LiteralPath $fakeFolder -Filter '*.bak').Count -eq 1) 'after the click the entry is in VarAC, with a backup'
    Push $UI.CallEnter; Assert (-not $UI.CallPanel.IsVisible -and $UI.NoticeText.Text -eq (T LpThere)) 'an entry that exists is not written again'
    $UI.Notice.Visibility = 'Collapsed'
    [IO.File]::WriteAllText((Join-Path $fakeFolder 'VarAC_applications_launcher.conf'), "${launcherLine}0`r`n"); Invoke-Checks
    Assert ((Get-Check 'VarAc').Result -eq 'Ok') 'the warning goes away once the entry is disabled'
    Save-Screenshot '3_Einstellungen'
    $before = [IO.File]::ReadAllText($liveIni); Show-Settings; Save-Settings
    Assert ([IO.File]::ReadAllText($liveIni) -ceq $before) 'saving without a change leaves the file as it is'
    $UI.LogSizeBox.Text = '20'; $UI.LogCountBox.Text = '7'; $UI.LogFileBox.Text = 'Test.log'; $UI.CatHostBox.Text = '127.0.0.2'; $UI.TxMaxBox.Text = '145,5'; $UI.RxMinBox.Text = '433,1'; Save-Settings
    $cfg = Read-ProxyConfig $liveIni
    Assert ($cfg.LOG_MAX_SIZE_MB -eq '20' -and $cfg.LOG_BACKUP_COUNT -eq '7' -and $cfg.LOG_FILE -eq 'Test.log' -and $cfg.LISTEN_HOST -eq '127.0.0.2' -and $cfg.TX_IF_MAX_HZ -eq '145500000' -and $cfg.RX_IF_MIN_HZ -eq '433100000') 'log, network and allowed range are saved'
    $UI.PageSettings.Children[1].ScrollToEnd(); Save-Screenshot '3_Einstellungen_unten'; $UI.PageSettings.Children[1].ScrollToHome()
    $UI.CatPortBox.Text = '99999'; $UI.LogCountBox.Text = '0'; Save-Settings
    Assert ($UI.Notice.IsVisible -and $UI.SaveText.Text -eq (T NotSaved) -and [IO.File]::ReadAllText($liveIni) -notmatch '99999') 'wrong entries are refused'
    Save-Screenshot '3_Einstellungen_Fehler'
    [IO.File]::WriteAllText($liveIni, $before, (New-Object Text.UTF8Encoding $true)); Show-Settings
    $UI.DlBox.Text = '12'; Save-Settings
    Assert ((Get-Check 'Freq').Blocks) 'a frequency outside the window blocks the start'
    Show-Settings; $UI.DlBox.Text = '10489.595'; Save-Settings

    $env:QSYCAT_TEST_KNOB = Join-Path $temp 'knob'
    $env:QSYCAT_TEST_USB_SEND = '2'; Start-Proxy
    Wait-Ui { $script:State -eq 'Stopped' } 'proxy ends when USB SEND is set to its port'
    Assert ($script:ProxyHost.ExitCode -ne 0 -and $UI.NoticeText.Text -eq (T EvUsbSend)) 'the window says what to change'
    Wait-Ui { $UI.VarAcButton.IsVisible -and -not $UI.VarAcButton.IsEnabled } 'the button for VarAC is visible but not ready while the proxy is stopped'
    Save-Screenshot '4_Betrieb_USB_SEND'
    Assert (-not (Test-Path -LiteralPath $starts)) 'VarAC is not started if the proxy does not start'
    $env:QSYCAT_TEST_USB_SEND = 'FA'; Start-Proxy
    Wait-Ui { $script:State -eq 'Running' } 'without an answer about USB SEND the proxy works with DTR and RTS LOW'
    Wait-Ui { (Test-Path -LiteralPath $starts) -and (Test-VarAcRunning $link) } 'VarAC is started through the shortcut when the radio is ready'
    Assert (-not $UI.VarAcButton.IsVisible) 'no button while VarAC is running'
    Assert ($UI.RunText.Text -eq (T SubFirstQsy)) 'the window explains that VarAC may connect later'
    [IO.File]::WriteAllText($env:QSYCAT_TEST_KNOB, '')
    Wait-Ui { $UI.RxText.Text -eq '433,597000 MHz' -and $UI.TxText.Text -eq (T TxUnknown) } 'RX follows the knob, an old TX value is not shown if TX cannot be read'
    Stop-Proxy; Wait-Ui { $script:State -eq 'Stopped' } 'and stops'
    $env:QSYCAT_TEST_USB_SEND = '4'; $script:EventRows.Clear(); Start-Proxy
    Wait-Ui { $script:State -eq 'Running' } 'proxy starts and reports the radio ready'
    Wait-Ui { $script:Status -and $script:Status.Rx -eq 433595000 -and $script:Status.Tx -eq 144095000 } 'frequencies arrive in the window'
    Assert ((Get-Check 'Net').Result -eq 'Ok' -and (Test-ProxyRunning)) 'running proxy is recognized'
    [IO.File]::WriteAllText($env:QSYCAT_TEST_KNOB, '')
    Wait-Ui { $UI.RxText.Text -eq '433,597000 MHz' -and $UI.TxText.Text -eq '144,097000 MHz' } 'RX and TX follow the knob, also without VarAC'
    $varac = Connect-Tcp 19701; $ham = Connect-Tcp 14532
    Wait-Ui { $script:Status.Cat -and $script:Status.Ham } 'VarAC connections are shown'
    $qsy = [byte[]](0xFE,0xFE,0xA2,0xE0,0x25,0x00,0x55,0x97,0x95,0x48,0x10,0xFD)   # 10489.597550 MHz in 10 Hz units
    $varac.GetStream().Write($qsy, 0, $qsy.Length)
    Wait-Ui { $script:Status.Rx -eq 433597550 -and $script:Status.Tx -eq 144097550 -and $script:Status.TxRead -eq 1 } 'QSY is shown'
    Save-Screenshot '4_Betrieb_Empfang'
    Set-Language 'en'; Update-RunPage; Save-Screenshot '4_Operation_receive'; Set-Language 'de'; Update-RunPage
    Assert ($UI.TxText.Text -eq '144,097550 MHz' -and (Test-AskBeforeClosing)) 'TX is shown after a QSY, closing asks while VarAC is connected'
    Add-ProxyLine '@STATUS rx=433599550 tx=144097550 ptt=0 cat=1 ham=1 txread=0'; Update-RunPage   # RX turned on the radio
    Assert ($UI.TxText.Text -eq (T TxReading) -and $UI.RxText.Text -eq '433,599550 MHz') 'an old TX value is not shown after RX was turned'
    Save-Screenshot '4_Betrieb_RX_gedreht'
    Add-ProxyLine '@STATUS rx=433599550 tx=144099550 ptt=0 cat=1 ham=1 txread=1'; Update-RunPage
    Assert ($UI.TxText.Text -eq '144,099550 MHz') 'TX is shown again when the proxy knows it'
    Add-ProxyLine '@STATUS rx=433597550 tx=144097550 ptt=0 cat=1 ham=1 txread=1'; Update-RunPage
    # SAT tracking: the radio moves TX the other way (REV), then the next QSY corrects it.
    $script:StartedFollow = $false
    Add-ProxyLine '@STATUS rx=433598550 tx=144098550 ptt=0 cat=1 ham=1 txread=1'; Update-RunPage
    Assert (-not $UI.TrackText.IsVisible) 'no note while TX moves along'
    Add-ProxyLine '@STATUS rx=433599550 tx=144098550 ptt=0 cat=1 ham=1 txread=0'; Update-RunPage
    Assert (-not $UI.TrackText.IsVisible) 'no note before TX has been read'
    Add-ProxyLine '@STATUS rx=433599550 tx=144097550 ptt=0 cat=1 ham=1 txread=1'; Update-RunPage; Step-Ui
    Assert ($UI.TrackText.IsVisible -and $UI.TrackText.Text.Contains('NOR')) 'the window says to set SAT tracking to NOR when TX did not move along'
    Save-Screenshot '4_Betrieb_Tracking'
    $script:StartedFollow = $true; Update-RunPage; Assert (-not $UI.TrackText.IsVisible) 'no note when the proxy corrects TX itself'; $script:StartedFollow = $false
    Add-ProxyLine '@STATUS rx=433597550 tx=144097550 ptt=0 cat=1 ham=1 txread=1'; Update-RunPage
    Assert (-not $UI.TrackText.IsVisible) 'the note goes away when TX fits again'
    $script:TxOffset = $null; foreach ($hz in 0, 1000) { Add-ProxyLine "@STATUS rx=$(433597550 + $hz) tx=$(144000000 + $hz) ptt=0 cat=1 ham=1 txread=1" }; Update-RunPage
    Assert (-not $UI.TrackText.IsVisible) 'no note for another distance that stays the same'
    Add-ProxyLine '@STATUS rx=433597550 tx=144097550 ptt=0 cat=1 ham=1 txread=1'; $script:StartedFollow = $true; Update-RunPage
    $UI.MinimizeButton.RaiseEvent((New-Object Windows.RoutedEventArgs ([Windows.Controls.Button]::ClickEvent)))
    Assert ($script:Window.WindowState -eq 'Minimized') 'button minimizes the window'
    Send-Ham $ham "T 1`n"
    Wait-Ui { $script:Status.Ptt } 'transmit is shown, also while minimized'
    $script:Window.WindowState = 'Normal'; Step-Ui 300
    Assert ($script:State -eq 'Running') 'the proxy keeps running while minimized'
    Save-Screenshot '5_Betrieb_Senden'
    Stop-Proxy
    Wait-Ui { $script:State -eq 'Stopped' } 'proxy stops on request'
    Assert ($script:ProxyHost.ExitCode -eq 0) 'proxy ends without an error'
    $log = [IO.File]::ReadAllText((Join-Path $live 'QSY-CAT_Proxy.log'))
    Assert ($log -match '(?s)STOP requested.*EXIT SAFETY PTT OFF \(1C 00 00\) \| OK \(FB\).*stop requested; proxy is exiting') 'PTT OFF is sent and confirmed before the end'
    Assert ([regex]::Matches($log, 'TX DISPLAY 1/2 .*TX FE').Count -eq 2 -and [regex]::Matches($log, 'TX DISPLAY 2/2 .*TX FE').Count -eq 2) 'TX is read once after each turn, and D0 is selected again'
    Assert (-not $log.Contains('@STATUS')) 'status lines are not in the log file'
    Show-Page 'Log'; Save-Screenshot '6_Log'
    $UI.TabGuide.RaiseEvent((New-Object Windows.RoutedEventArgs ([Windows.Controls.Primitives.ButtonBase]::ClickEvent))); Step-Ui
    Assert ($UI.PageGuide.IsVisible -and -not $UI.PageLog.IsVisible -and $UI.GuideBody.Children.Count -eq $guide.de.Count) 'the guide opens with every row'
    $script:opened = ''; function Start-Process { $script:opened = "$args" }
    Push $UI.ProjectLink; Remove-Item function:Start-Process
    Assert ($UI.ProjectLink.IsVisible -and $UI.ProjectLink.Content -ceq 'Projekt auf GitHub' -and $script:opened -ceq 'https://github.com/HB0TR/VarAC-QSY-CAT-Proxy-for-IC-9700') 'the link opens the project page on GitHub'
    $place = New-Object Windows.Point 0, 0; $left = $UI.ProjectLink.TranslatePoint($place, $script:Window.Content); $right = $UI.SupportLink.TranslatePoint($place, $script:Window.Content)
    Assert ($left.X -lt 40 -and $left.Y -eq $right.Y -and $right.X + $UI.SupportLink.ActualWidth -gt $script:Window.Content.ActualWidth - 40) 'GitHub is at the bottom left, donations at the bottom right'
    Push $UI.SupportLink; Step-Ui 200
    Assert ($UI.PageSettings.IsVisible -and $UI.SettingsScroll.VerticalOffset -eq $UI.SettingsScroll.ScrollableHeight -and $UI.SettingsScroll.ScrollableHeight -gt 0) 'the link at the bottom right leads to the donations'
    $typed = $UI.BaudBox.Text; $UI.BaudBox.Text = '1'; $UI.SettingsScroll.ScrollToHome(); Push $UI.SupportLink; Assert ($UI.BaudBox.Text -eq '1') 'the link keeps what is typed in'; $UI.BaudBox.Text = $typed
    Save-Screenshot '6_Spenden_unten'; Show-Page 'Guide'
    Save-Screenshot '6_Anleitung'; $UI.PageGuide.ScrollToVerticalOffset(900); Save-Screenshot '6_Anleitung_weiter'
    Set-Language 'en'; Assert ($UI.GuideBody.Children[0].Text -ceq $guide.en[0].Text) 'the guide changes with the language'; Save-Screenshot '6_Guide'; Set-Language 'de'; Show-Page 'Log'
    Save-Report; Assert (@(Get-ChildItem -LiteralPath $live -Filter 'QSY-CAT_Report_*.zip').Count -eq 1) 'package for a bug report is saved'

    # VarAC opens the program through its applications launcher while the window is open.
    $script:CallEvent = New-Object Threading.EventWaitHandle $false, 'AutoReset', $script:CallName
    $own = (Resolve-Path -LiteralPath (Join-Path $repo 'Start_Proxy_GUI_from_VarAC.bat')).Path
    $info = New-Object Diagnostics.ProcessStartInfo 'cmd.exe', "/c `"`"$own`"`""; $info.UseShellExecute = $false; $info.CreateNoWindow = $true
    [Diagnostics.Process]::Start($info).WaitForExit()
    Wait-Ui { $script:State -eq 'Running' } 'the call from VarAC starts the proxy in the open window without a click'
    Assert ($script:CalledByVarAc -and -not $script:StartWanted -and [IO.File]::ReadAllText($starts) -eq 'x') 'VarAC is not opened a second time'
    Stop-Proxy; [void]$script:CallEvent.Set()
    Wait-Ui { $script:State -eq 'Starting' } 'a call while the proxy is stopping starts it again afterwards'
    Wait-Ui { $script:State -eq 'Running' } 'and it runs'
    [void]$script:CallEvent.Set(); Step-Ui 500; Assert ($script:State -eq 'Running' -and -not $script:StartWanted) 'a call while the proxy is running changes nothing'
    Stop-Proxy; Wait-Ui { $script:State -eq 'Stopped' } 'and stops again'
    $script:Config = Read-ProxyConfig $liveIni
    $entry = Join-Path $fakeFolder 'VarAC_applications_launcher.conf'; [IO.File]::WriteAllText($entry, "$($script:CallFile)||15|0|0|0|1`r`n"); Invoke-Checks
    Assert ((Get-Check 'VarAc').Result -eq 'Ok' -and (Get-Check 'Order').Text -eq (T OrderCalled)) 'the own entry in the launcher is fine'
    [IO.File]::WriteAllText($entry, "C:\Old\Start_Proxy_GUI.bat||5|0|1|1|1`r`n"); Invoke-Checks
    Assert ((Get-Check 'VarAc').Text.Contains('C:\Old\Start_Proxy_GUI.bat')) 'another proxy is still reported'
    [IO.File]::Delete($entry)

    # VarAC ends the connection: the proxy still stops by itself.
    Start-Proxy; Wait-Ui { $script:State -eq 'Running' } 'proxy starts again'
    Assert (-not (Test-AskBeforeClosing)) 'closing does not ask without VarAC'
    Assert ([IO.File]::ReadAllText($starts) -eq 'x') 'VarAC is not started again while it is running'
    Get-Process -Name 'QsyCat Fake VarAC' | Stop-Process -Force; $script:Prefs.VarAcFile = $fake
    Wait-Ui { $UI.VarAcButton.IsVisible -and $UI.VarAcButton.IsEnabled } 'the button to start VarAC is ready when VarAC is not running'
    Save-Screenshot '4_Betrieb_VarAC_starten'
    # Full circle: the window starts VarAC, and VarAC starts the program again, here even from another folder.
    $script:CalledByVarAc = $false; [IO.File]::WriteAllText((Join-Path $fakeFolder 'launch.txt'), $own)
    $UI.VarAcButton.RaiseEvent((New-Object Windows.RoutedEventArgs ([Windows.Controls.Button]::ClickEvent)))
    Wait-Ui { [IO.File]::ReadAllText($starts) -eq 'xx' -and -not $UI.VarAcButton.IsVisible } 'the button starts VarAC.exe in its own folder and disappears'
    Wait-Ui { $script:CalledByVarAc } 'VarAC calls the program through its applications launcher'
    Wait-Ui { @(Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" | Where-Object { $_.CommandLine -like '*-FromVarAC*' }).Count -eq 0 } 'the second start ends by itself'
    Step-Ui 1500; Assert (-not $UI.VarAcButton.IsVisible -and $script:State -eq 'Running' -and -not $script:StartWanted -and [IO.File]::ReadAllText($starts) -eq 'xx') 'full circle: one window, one proxy, one VarAC'
    [IO.File]::WriteAllText($entry, "${launcherLine}1`r`n"); Show-LauncherPlan; Push $UI.CallYes
    Assert ([IO.File]::ReadAllText($entry) -ceq "${launcherLine}1`r`n" -and $UI.NoticeText.Text -eq (T LpRunning)) 'nothing is written while VarAC is running'
    [IO.File]::Delete($entry); $UI.CallPanel.Visibility = 'Collapsed'; $UI.Notice.Visibility = 'Collapsed'
    $varac = Connect-Tcp 19701; Wait-Ui { $script:Status -and $script:Status.Cat } 'VarAC connects again'
    $varac.Close(); Wait-Ui { $script:State -eq 'Stopped' } 'proxy stops together with VarAC'

    # The window disappears while transmitting: PTT OFF must still work, and a new window can stop the proxy.
    $info = New-Object Diagnostics.ProcessStartInfo 'powershell.exe', "-NoProfile -ExecutionPolicy Bypass -File `"$liveProxy`" -StatusLines"
    $info.UseShellExecute = $false; $info.RedirectStandardOutput = $true; $info.CreateNoWindow = $true
    $orphan = [Diagnostics.Process]::Start($info); $children += $orphan
    while (($line = $orphan.StandardOutput.ReadLine()) -notmatch 'Waiting for VarAC') { if ($null -eq $line) { throw 'FAILED: the proxy without a window did not start' } }
    $ham = Connect-Tcp 14532; $ham.ReceiveTimeout = 5000; $answer = New-Object IO.StreamReader $ham.GetStream()
    Send-Ham $ham "T 1`n"; Assert ($answer.ReadLine() -eq 'RPRT 0') 'PTT on without a window'
    $orphan.StandardOutput.Close()
    Send-Ham $ham "T 0`n"; Assert ($answer.ReadLine() -eq 'RPRT 0') 'PTT off works after the window has gone'
    Invoke-Checks; Assert ((Get-Check 'Net').Blocks) 'the remaining proxy is found'
    Invoke-CheckAction 'Net'
    Assert ($orphan.WaitForExit(10000)) 'the remaining proxy can be stopped'
    Invoke-Checks; Assert (-not (Get-Check 'Net').Blocks) 'the ports are free again'

    Set-Language 'en'; Invoke-Checks; Show-Page 'Check'; Save-Screenshot '7_English_start_check'
    $script:Update = [pscustomobject]@{ Version = (ConvertTo-ProxyVersion '9.10'); Prerelease = $false }; $script:UpdateState = 'New'
    Update-RunPage; Show-Page 'Run'; Save-Screenshot '8_English_update'
    Assert ($UI.UpdateBar.IsVisible -and $UI.UpdateButton.IsVisible) 'an update is offered while the proxy is stopped'
    # Update while the proxy is running: it asks only with VarAC connected, stops the proxy and then starts the update.
    $script:updates = 0; $script:asked = 0; $script:answer = $false
    $realUpdate = ${function:Start-Update}; function Start-Update { $script:updates++ }; function Confirm-Update { $script:asked++; return $script:answer }
    Start-Proxy; Wait-Ui { $script:State -eq 'Running' } 'proxy runs while an update is offered'
    Assert ($UI.UpdateButton.IsVisible -and $UI.UpdateButton.IsEnabled -and $UI.UpdateText.Text.Contains('stops first')) 'the update button stays while the proxy is running'
    $varac = Connect-Tcp 19701; Wait-Ui { $script:Status -and $script:Status.Cat } 'VarAC is connected during the offer'
    Push $UI.UpdateButton; Step-Ui 300; Assert ($script:asked -eq 1 -and $script:State -eq 'Running' -and $script:updates -eq 0) 'No keeps the proxy running'
    $script:answer = $true; Push $UI.UpdateButton; Assert ($script:State -eq 'Stopping' -and $script:updates -eq 0) 'Yes stops the proxy first'
    Wait-Ui { $script:updates -eq 1 } 'the update starts after the proxy has stopped'
    Assert ($script:State -eq 'Stopped' -and $script:ProxyHost.ExitCode -eq 0 -and -not $script:UpdateWanted) 'PTT OFF was sent, the proxy has ended'
    Start-Proxy; Wait-Ui { $script:State -eq 'Running' } 'proxy runs without VarAC'
    Push $UI.UpdateButton; Wait-Ui { $script:updates -eq 2 } 'without VarAC the update starts without a question'; Assert ($script:asked -eq 2) 'no further question'
    ${function:Start-Update} = $realUpdate
    # Closing without VarAC: no question, the proxy ends first and then the window.
    $script:Update = $null; $script:UpdateState = 'Off'; $script:closed = $false; $script:Window.Add_Closed({ $script:closed = $true })
    Start-Proxy; Wait-Ui { $script:State -eq 'Running' } 'proxy starts for the last test'
    $script:Window.Close()
    Wait-Ui { $script:closed } 'closing stops the proxy and then closes the window'
    Assert (-not $script:ProxyHost.Running -and $script:ProxyHost.ExitCode -eq 0) 'the proxy has ended without an error'
    $script:Timer.Stop()

    # The whole update in a real window: find, download, compare, try, save, replace, restart. A small web server stands in for GitHub.
    $old = Join-Path $temp 'update (test)'; New-Item -ItemType Directory -Path $old | Out-Null
    foreach ($name in 'VarAC_QSY-CAT_Proxy_IC-9700_HB0TR.ps1', 'Start_Proxy_GUI.bat', 'Start_Proxy_GUI_from_VarAC.bat', 'proxy_config.ini', 'CITATION.cff', 'gui') { Copy-Item -LiteralPath (Join-Path $repo $name) -Destination $old -Recurse }
    $ownIni = [IO.File]::ReadAllText((Join-Path $old 'proxy_config.ini')).Replace('RADIO_PORT=', "# mine`r`nRADIO_PORT="); [IO.File]::WriteAllText((Join-Path $old 'proxy_config.ini'), $ownIni)
    $ownPrefs = @{ Language = 'en'; CheckUpdates = $false; VarAcFile = $fake } | ConvertTo-Json; [IO.File]::WriteAllText((Join-Path $old 'gui_settings.json'), $ownPrefs)
    $port = 19799; $web = "http://localhost:$port"; $zipName = 'VarAC_QSY-CAT_Proxy_IC-9700_HB0TR_V9.10.zip'
    $assets = @(@{ name = $zipName; browser_download_url = "$web/update.zip" }, @{ name = 'SHA256SUMS.txt'; browser_download_url = "$web/SHA256SUMS.txt" })
    [IO.File]::WriteAllText((Join-Path $download 'releases'), (ConvertTo-Json -Depth 5 @(@{ tag_name = 'v9.10'; draft = $false; prerelease = $true; html_url = $web; assets = $assets }, @{ tag_name = 'v1.00'; draft = $false; prerelease = $false; html_url = $web; assets = @() })))
    $hash = (Get-FileHash -LiteralPath (Join-Path $download 'update.zip') -Algorithm SHA256).Hash.ToLowerInvariant()
    [IO.File]::WriteAllText((Join-Path $download 'SHA256SUMS.txt'), ('0' * 64) + "  $zipName")
    $listener = New-Object Net.HttpListener; $listener.Prefixes.Add("$web/"); $listener.Start()
    $server = [PowerShell]::Create().AddScript({
        param($Listener, $Folder)
        while ($Listener.IsListening) {
            $context = $Listener.GetContext(); $bytes = [IO.File]::ReadAllBytes((Join-Path $Folder $context.Request.Url.AbsolutePath.Trim('/')))
            $context.Response.ContentType = $(if ($context.Request.Url.AbsolutePath -eq '/releases') { 'application/json; charset=utf-8' } else { 'application/octet-stream' })
            $context.Response.OutputStream.Write($bytes, 0, $bytes.Length); $context.Response.Close()
        }
    }).AddArgument($listener).AddArgument($download)
    [void]$server.BeginInvoke()

    . (Join-Path $repo 'gui/Gui.ps1') -Root $old -NoShow
    $script:ReleasesUrl = "$web/releases"; $script:Prefs.CheckUpdates = $true
    $script:closed = $false; $script:Window.Add_Closed({ $script:closed = $true }); $script:Window.Show(); $script:Window.Height = 800
    Wait-Ui { $script:UpdateState -eq 'New' } 'the window finds the newer version'
    Show-Page 'Run'; Update-RunPage; Save-Screenshot '9_Update'
    Push $UI.UpdateLater; Assert (-not $UI.UpdateBar.IsVisible) 'the offer can be put off'
    $script:UpdateLater = $null; Update-RunPage
    Push $UI.UpdateButton; Wait-Ui { $script:UpdateState -eq 'New' -and $UI.Notice.IsVisible } 'a download with a wrong checksum is refused'
    Assert ((Get-InstalledVersion $old) -eq $installed -and -not (Test-Path -LiteralPath (Join-Path $old '_OLD'))) 'the current version stays'
    [IO.File]::WriteAllText((Join-Path $download 'SHA256SUMS.txt'), "$hash  $zipName")
    $plan = Get-LauncherPlan $fakeFolder $script:CallFile; [void](Save-LauncherPlan $plan)
    Push $UI.UpdateButton; Wait-Ui { $script:closed } 'the update closes the old window' 90
    Assert ((Get-InstalledVersion $old) -eq (ConvertTo-ProxyVersion '9.10') -and (Get-InstalledVersion (Join-Path $old "_OLD\V$(Format-Version $installed)")) -eq $installed) 'the new version is in place, the previous one is in _OLD'
    Assert ([IO.File]::ReadAllText((Join-Path $old 'proxy_config.ini')) -ceq $ownIni -and [IO.File]::ReadAllText((Join-Path $old 'gui_settings.json')) -ceq $ownPrefs) 'all own settings are kept'
    $listed = [IO.File]::ReadAllText($entry).Split('|')[0]
    Assert ($listed -eq $script:CallFile -and (Test-Path -LiteralPath $listed) -and (Get-LauncherPlan $fakeFolder $script:CallFile).Files.Count -eq 0) 'the entry in the launcher of VarAC still fits after the update'
    $next = $null; $limit = (Get-Date).AddSeconds(40)
    while (-not $next -and (Get-Date) -lt $limit) {
        Start-Sleep -Milliseconds 300
        $ids = @(Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" | Where-Object { $_.CommandLine -like "*$old*" } | ForEach-Object { $_.ProcessId })
        if ($ids.Count -gt 0) { $next = Get-Process -Id $ids -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowTitle -like '*QSY-CAT*' } | Select-Object -First 1 }
    }
    Assert ($null -ne $next) 'the new version has opened its window'
    $children += $next; Start-Sleep -Seconds 2; [void]$next.CloseMainWindow()
    Assert ($next.WaitForExit(20000)) 'and closes normally'
    Write-Host 'Offline window test OK; no radio port opened.'
}
finally {
    $env:QSYCAT_TEST_USB_SEND = $null; $env:QSYCAT_TEST_KNOB = $null
    if ($listener) { $listener.Close() }
    foreach ($c in $script:clients) { $c.Close() }
    foreach ($p in $children) { if (-not $p.HasExited) { $p.Kill() } }
    if ($script:ProxyHost -and $script:ProxyHost.Running) { $script:ProxyHost.Kill() }
    Get-Process -Name 'QsyCat Fake VarAC' -ErrorAction SilentlyContinue | Stop-Process -Force
    Remove-Item -LiteralPath $temp -Recurse -Force -ErrorAction SilentlyContinue
}
