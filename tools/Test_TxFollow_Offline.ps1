# Offline checks for TX_FOLLOWS_RX_VFO. Never opens a COM port.
# The embedded proxy source is compiled with its SerialPort type replaced by a
# simulated IC-9700, so the real CI-V frames and their order are checked.
$ErrorActionPreference = 'Stop'
$scriptPath = Join-Path $PSScriptRoot '..\VarAC_QSY-CAT_Proxy_IC-9700_HB0TR.ps1'
$text = Get-Content -LiteralPath $scriptPath -Raw
$start = $text.IndexOf("`$source = @'")
if ($start -lt 0) { throw 'Embedded C# source was not found.' }
$bodyStart = $text.IndexOf("`n", $start) + 1
$end = $text.IndexOf("`n'@", $bodyStart)
if ($bodyStart -le 0 -or $end -lt 0) { throw 'Embedded C# source markers are incomplete.' }
$csharp = $text.Substring($bodyStart, $end - $bodyStart)
$csharp = [regex]::Replace($csharp, '\bSerialPort\b', 'SimulatedRadio')
$csharp = $csharp.Replace('namespace QO100CatProxyV505', 'namespace TxFollowTest')
$csharp += @'

namespace TxFollowTest
{
    public sealed class SimulatedRadio : IDisposable
    {
        public long D0 = 433595000, D1 = 144095000;
        public byte Selected = 0xD0;
        public bool Transmitting = false;
        public string Reject = "";   // comma-separated payload prefixes answered with FA
        public string Silent = "";   // payload prefix that gets no answer
        public List<string> Writes = new List<string>(); // state-changing commands only
        private readonly Queue<byte> rx = new Queue<byte>();

        public SimulatedRadio(string port, int baud, Parity parity, int bits, StopBits stop) { PortName = port; BaudRate = baud; }
        public string PortName; public int BaudRate;
        public Handshake Handshake; public bool DtrEnable, RtsEnable, IsOpen;
        public int ReadTimeout, WriteTimeout, ReadBufferSize, WriteBufferSize;
        public void Open() { throw new InvalidOperationException("The offline test must not open a port."); }
        public void Close() { }
        public void Dispose() { }
        public int BytesToRead { get { return rx.Count; } }
        public int Read(byte[] b, int offset, int count)
        {
            int n = 0;
            while (n < count && rx.Count > 0) b[offset + n++] = rx.Dequeue();
            return n;
        }

        public void Write(byte[] f, int offset, int count)
        {
            for (int i = 0; i < count; i++) rx.Enqueue(f[offset + i]); // CI-V echo
            string p = BitConverter.ToString(f, 4, count - 5).Replace("-", " ");
            bool query = p == "03" || p == "1C 00";
            if (!query && p != "07 D0") Writes.Add(p);
            if (Silent != "" && p.StartsWith(Silent)) return;
            foreach (string r in Reject.Split(','))
                if (r != "" && p.StartsWith(r)) { Reply(0xFA); return; }

            if (p == "03")
            {
                byte[] b = Bcd(Selected == 0xD0 ? D0 : D1);
                Reply(0x03, b[0], b[1], b[2], b[3], b[4]);
            }
            else if (p == "1C 00") Reply(0x1C, 0x00, (byte)(Transmitting ? 1 : 0));
            else if (p.StartsWith("07 ")) { Selected = f[5]; Reply(0xFB); }
            else if (p.StartsWith("1C 00 ")) { Transmitting = f[6] == 1; Reply(0xFB); }
            else if (p.StartsWith("05 "))
            {
                long hz = 0;
                for (int i = 9; i >= 5; i--) hz = hz * 100 + (f[i] >> 4) * 10 + (f[i] & 15);
                if (Selected == 0xD0) D0 = hz; else D1 = hz;
                Reply(0xFB);
            }
            else Reply(0xFA);
        }

        private void Reply(params byte[] payload)
        {
            rx.Enqueue(0xFE); rx.Enqueue(0xFE); rx.Enqueue(0xE0); rx.Enqueue(0xA2);
            foreach (byte b in payload) rx.Enqueue(b);
            rx.Enqueue(0xFD);
        }

        private static byte[] Bcd(long hz)
        {
            byte[] o = new byte[5];
            for (int i = 0; i < 5; i++) { o[i] = (byte)(((hz / 10 % 10) << 4) | (hz % 10)); hz /= 100; }
            return o;
        }
    }
}
'@
Add-Type -TypeDefinition $csharp -Language CSharp -ReferencedAssemblies 'System.dll'

$flags = [System.Reflection.BindingFlags]'Instance,NonPublic'
$type = [TxFollowTest.Proxy]
$logPath = Join-Path ([IO.Path]::GetTempPath()) 'tx-follow-offline-test.log'

function New-TestProxy([bool]$follow, [bool]$rfMode = $false) {
    $p = New-Object -TypeName TxFollowTest.Proxy -ArgumentList @(
        '127.0.0.1', 9701, '127.0.0.1', 4532, 'SIMULATED', 115200, [byte]0xA2,
        [long]289500000, [long]433000000, [long]434000000, [long]144000000, [long]144400000,
        $false, [long]433595000, [long]144095000, $true, $rfMode, [long]10056000000, $logPath)
    $p.TxFollowsRxVfo = $follow
    $type.GetField('lastRxHz', $flags).SetValue($p, [long]433595000)
    $type.GetField('lastTxHz', $flags).SetValue($p, [long]144095000)
    return $p
}
function Get-Radio($p) { return ,$type.GetField('radio', $flags).GetValue($p) }
function Invoke-Poll($p, [int]$count = 1, [byte[]]$frame = @(0xFE,0xFE,0xA2,0xE0,0x25,0x00,0xFD)) {
    $method = $type.GetMethod('ProcessAppFrame', $flags)
    for ($i = 0; $i -lt $count; $i++) { [void]$method.Invoke($p, [object[]]@(,$frame)) }
}
function Set-Ptt($p, [bool]$on) {
    if (-not $type.GetMethod('SetPtt', $flags).Invoke($p, [object[]]@($on))) { throw 'SetPtt failed.' }
}
function Assert-Radio([string]$name, $radio, [long]$tx, [string]$writes) {
    $actual = $radio.Writes -join ' | '
    if ($radio.D1 -ne $tx) { throw "${name}: D1/TX is $($radio.D1), expected $tx" }
    if ($actual -ne $writes) { throw "${name}: writes were '$actual', expected '$writes'" }
    if ($radio.Selected -ne 0xD0) { throw "${name}: D0/RX is not selected" }
    Write-Host "OK: $name"
}
$follow1 = '07 D1 | 05 00 60 09 44 01'   # 144.096000 MHz

# Option off: existing behavior.
$p = New-TestProxy $false; $r = Get-Radio $p
$r.D0 = 433596000; Invoke-Poll $p 3
Assert-Radio 'option off leaves TX unchanged' $r 144095000 ''

# No VFO change, then one change: exactly one write.
$p = New-TestProxy $true; $r = Get-Radio $p
Invoke-Poll $p 3
Assert-Radio 'no change, no write' $r 144095000 ''
$r.D0 = 433596000; Invoke-Poll $p
Assert-Radio 'first new reading waits' $r 144095000 ''
Invoke-Poll $p 4
Assert-Radio 'stable reading is followed once' $r 144096000 $follow1

# Knob still moving.
$p = New-TestProxy $true; $r = Get-Radio $p
foreach ($hz in 433596000, 433597000, 433598000) { $r.D0 = $hz; Invoke-Poll $p }
Assert-Radio 'moving knob is not followed' $r 144095000 ''

# Command 03 readback, and RF/10-Hz mode with an IF off the 10 Hz grid.
$p = New-TestProxy $true; $r = Get-Radio $p
$r.D0 = 433596000; Invoke-Poll $p 2 ([byte[]]@(0xFE,0xFE,0xA2,0xE0,0x03,0xFD))
Assert-Radio 'readback by command 03' $r 144096000 $follow1
$p = New-TestProxy $true $true; $r = Get-Radio $p
$r.D0 = 433596001; Invoke-Poll $p 2
Assert-Radio 'RF/10-Hz mode' $r 144096001 '07 D1 | 05 01 60 09 44 01'

# Safety windows. This test uses a narrow TX window (up to 144.400 MHz).
foreach ($hz in 432999999, 434000001, 433950000) {
    $p = New-TestProxy $true; $r = Get-Radio $p
    $r.D0 = $hz; Invoke-Poll $p 3
    Assert-Radio "D0/RX $hz is outside a safety window" $r 144095000 ''
}

# Hamlib PTT: blocked while transmitting, followed afterwards.
$p = New-TestProxy $true; $r = Get-Radio $p
Set-Ptt $p $true; $r.D0 = 433596000; Invoke-Poll $p 3
Assert-Radio 'Hamlib PTT blocks' $r 144095000 '1C 00 01'
Set-Ptt $p $false; Invoke-Poll $p
Assert-Radio 'followed after PTT' $r 144096000 "1C 00 01 | 1C 00 00 | $follow1"

# Transmit started at the radio itself, and an unanswered TX-state query.
$p = New-TestProxy $true; $r = Get-Radio $p
$r.Transmitting = $true; $r.D0 = 433596000; Invoke-Poll $p 3
Assert-Radio 'transmit at the radio blocks' $r 144095000 ''
$p = New-TestProxy $true; $r = Get-Radio $p
$r.Silent = '1C 00'; $r.D0 = 433596000; Invoke-Poll $p 2
Assert-Radio 'unknown TX state blocks' $r 144095000 ''

# Failed reads return a cached value and must not cause a write.
$p = New-TestProxy $true; $r = Get-Radio $p
$type.GetField('lastRxHz', $flags).SetValue($p, [long]433596000)
$r.Reject = '03'; Invoke-Poll $p 3
Assert-Radio 'failed readback is not followed' $r 144095000 ''

# D1 failures: never write 05 without D1 selected, always return to D0, then retry.
$p = New-TestProxy $true; $r = Get-Radio $p
$r.Reject = '07 D1'; $r.D0 = 433596000; Invoke-Poll $p 2
Assert-Radio 'D1 select rejected' $r 144095000 '07 D1'
if ($r.D0 -ne 433596000) { throw 'D0/RX was changed after a rejected D1 select.' }
$p = New-TestProxy $true; $r = Get-Radio $p
$r.Reject = '05'; $r.D0 = 433596000; Invoke-Poll $p 2
Assert-Radio 'D1 write rejected' $r 144095000 $follow1
$r.Reject = ''; Invoke-Poll $p
Assert-Radio 'D1 write retried' $r 144096000 "$follow1 | $follow1"

Remove-Item -LiteralPath $logPath -ErrorAction SilentlyContinue
Write-Host 'Offline TX follow OK; no radio port opened.'
