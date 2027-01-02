# VarAC QSY-CAT Proxy for IC-9700 by HBØTR V5.08-beta5 SAT AUTO BAND-MAP
# Author: HBØTR Stefan Franz | https://www.qrz.com/db/HB0TR
# Copyright (c) 2026 Stefan Franz, HBØTR
# SPDX-License-Identifier: MIT
#
# See README.md for setup, safety notes, and supported IF mapping.

param(
    [string]$ConfigPath = "$PSScriptRoot\proxy_config.ini",
    # Used by the graphical interface: prints machine-readable @STATUS lines to the console.
    [switch]$StatusLines
)

$ErrorActionPreference = 'Stop'

function Read-SimpleIni([string]$Path) {
    $cfg = @{}
    if (-not (Test-Path -LiteralPath $Path)) { throw "Configuration file not found: $Path" }
    foreach ($raw in Get-Content -LiteralPath $Path) {
        $line = $raw.Trim()
        if ($line.Length -eq 0 -or $line.StartsWith('#') -or $line.StartsWith(';')) { continue }
        $p = $line.IndexOf('=')
        if ($p -lt 1) { continue }
        $cfg[$line.Substring(0,$p).Trim()] = $line.Substring($p+1).Trim()
    }
    return $cfg
}
function Get-Cfg([hashtable]$Cfg,[string]$Key,[string]$Default) {
    if ($Cfg.ContainsKey($Key) -and $Cfg[$Key] -ne '') { return [string]$Cfg[$Key] }
    return $Default
}
# These options must never prevent the proxy from starting: warn and use the default.
function Get-CfgInt([hashtable]$Cfg,[string]$Key,[int]$Default,[int]$Min,[int]$Max) {
    $text = Get-Cfg $Cfg $Key ([string]$Default)
    $value = 0
    if ([int]::TryParse($text,[ref]$value) -and $value -ge $Min -and $value -le $Max) { return $value }
    Write-Warning "$Key=$text is invalid (allowed: $Min..$Max); using $Default."
    return $Default
}

$cfg       = Read-SimpleIni $ConfigPath
$listenHost= Get-Cfg $cfg 'LISTEN_HOST' '127.0.0.1'
$listenPort= [int](Get-Cfg $cfg 'LISTEN_PORT' '9701')
$hamHost   = Get-Cfg $cfg 'HAMLIB_HOST' '127.0.0.1'
$hamPort   = [int](Get-Cfg $cfg 'HAMLIB_PORT' '4532')
$radioPort = Get-Cfg $cfg 'RADIO_PORT' 'COM5'
$baud      = [int](Get-Cfg $cfg 'BAUD' '115200')
$civText   = (Get-Cfg $cfg 'CIV_ADDRESS' 'A2').Replace('0x','').Replace('h','')
$civAddr   = [Convert]::ToByte($civText,16)
$rxTxDelta = [Int64](Get-Cfg $cfg 'RX_TX_DELTA_HZ' '289500000')
$rxMin     = [Int64](Get-Cfg $cfg 'RX_IF_MIN_HZ' '433000000')
$rxMax     = [Int64](Get-Cfg $cfg 'RX_IF_MAX_HZ' '434000000')
$txMin     = [Int64](Get-Cfg $cfg 'TX_IF_MIN_HZ' '144000000')
$txMax     = [Int64](Get-Cfg $cfg 'TX_IF_MAX_HZ' '146000000')
$startupSetFreq = ((Get-Cfg $cfg 'STARTUP_SET_FREQUENCIES' '1') -ne '0')

# Human/station-level startup setting: actual QO-100 downlink RF frequency.
# Use integer Hz in the INI to avoid locale-dependent decimal parsing.
$qo100DlRfHz    = [Int64](Get-Cfg $cfg 'QO100_DL_RF_HZ' '10489595000')
$rxConverterLoHz = [Int64](Get-Cfg $cfg 'RX_CONVERTER_LO_HZ' '10056000000')
$varacRf10Hz = ((Get-Cfg $cfg 'VARAC_CAT_RF_10HZ' '0') -eq '1')
if ($varacRf10Hz -and ($rxConverterLoHz -lt 0 -or $rxConverterLoHz % 10 -ne 0)) {
    throw 'VARAC_CAT_RF_10HZ requires a nonnegative RX_CONVERTER_LO_HZ divisible by 10.'
}

# Derive the IC-9700 IFs from the QO-100 RF frequency.
$startupRxHz    = $qo100DlRfHz - $rxConverterLoHz
$startupTxHz    = $startupRxHz - $rxTxDelta

# Opt-in: let D1/TX follow D0/RX when the operator turns the radio's VFO knob.
$txFollowsRxVfo = (Get-CfgInt $cfg 'TX_FOLLOWS_RX_VFO' 0 0 1) -eq 1

$ignoreMode= ((Get-Cfg $cfg 'IGNORE_VARAC_MODE_COMMANDS' '1') -ne '0')
$logPath   = Join-Path $PSScriptRoot (Get-Cfg $cfg 'LOG_FILE' 'QSY-CAT_Proxy.log')
$logEnabled= (Get-CfgInt $cfg 'LOG_ENABLED' 1 0 1) -eq 1
if (-not $logEnabled) { $logPath = '' }  # empty path = no log file, console output only
$logMaxMb  = Get-CfgInt $cfg 'LOG_MAX_SIZE_MB' 10 0 1024
$logBackups= Get-CfgInt $cfg 'LOG_BACKUP_COUNT' 5 1 99

$source = @'
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Globalization;
using System.IO;
using System.IO.Ports;
using System.Net;
using System.Net.Sockets;
using System.Text;
using System.Threading;

namespace QO100CatProxyV508
{
    public sealed class Proxy : IDisposable
    {
        private readonly TcpListener listener;
        private readonly TcpListener hamListener;
        private TcpClient client;
        private NetworkStream app;
        private TcpClient hamClient;
        private NetworkStream hamStream;
        private readonly SerialPort radio;
        private readonly byte civ;
        private readonly long delta, rxMin, rxMax, txMin, txMax;
        private readonly bool startupSetFreq;
        private readonly long startupRxHz, startupTxHz;
        private readonly bool ignoreMode;
        private readonly bool varacRf10Hz;
        private readonly long rxConverterLoHz;
        private readonly string logFile;
        private long logMaxBytes = 0;      // 0 = no rotation
        private int logBackupCount = 1;
        private DateTime logRotateRetryUtc = DateTime.MinValue;
        private readonly List<byte> appBuffer = new List<byte>();
        private readonly StringBuilder hamBuffer = new StringBuilder();
        private long lastRxHz = -1;
        private bool pttState = false;
        private long lastTxHz = -1;
        private long txReadAtRx = -1;      // D0/RX for which lastTxHz is known to be right
        private bool txReadFailed = false; // TX could not be read at txReadAtRx
        private long shownPendingRxHz = -1;
        private long displayStableMs = 2000; // RX must stay the same this long before D1/TX is read
        private readonly Stopwatch sinceShownRx = Stopwatch.StartNew(), shownPendingAge = Stopwatch.StartNew();
        private bool stopRequested = false;
        private bool catWasConnected = false;

        // External stop (graphical interface). The name is fixed, so a restarted
        // interface can also stop a proxy that it did not start itself.
        public const string StopEventName = @"Local\VarAC_QSY-CAT_Proxy_Stop";
        private EventWaitHandle stopEvent;
        private string stopReason = "VarAC CAT disconnected";

        // Optional @STATUS lines on the console, never in the log file. Set before Run().
        public bool StatusLines = false;
        private string lastStatus = "";

        // Optional VFO tracking (TX_FOLLOWS_RX_VFO). Set before Run().
        public bool TxFollowsRxVfo = false;
        private long freshRxHz = -1;        // last D0 value actually read; -1 if that read failed
        private long followPendingRxHz = -1; // RX value waiting for a second, identical readback
        private long followRejectedRxHz = -1;
        private long followStableMs = 800;  // minimum age of the first of two identical readings
        private long followPollMs = 1000;   // own readback if there was none for this long
        private long followCatQuietMs = 300; // no own readback this soon after a VarAC CAT frame
        private bool followPollFailed = false;
        private bool catPttOn = false;      // PTT passed through from VarAC CAT
        private readonly Stopwatch followPendingAge = new Stopwatch();
        private readonly Stopwatch sinceReadback = Stopwatch.StartNew();
        private readonly Stopwatch sinceCatFrame = Stopwatch.StartNew();

        public Proxy(string host, int port, string hamHost, int hamPort, string radioPort, int baud, byte civAddress,
                     long deltaHz, long rxIfMinHz, long rxIfMaxHz, long txIfMinHz, long txIfMaxHz,
                     bool startupSetFrequencies, long startupRxFrequencyHz, long startupTxFrequencyHz,
                     bool ignoreModeCommands, bool rf10Hz, long converterLoHz, string logPath)
        {
            listener = new TcpListener(IPAddress.Parse(host), port);
            hamListener = new TcpListener(IPAddress.Parse(hamHost), hamPort);
            civ = civAddress; delta = deltaHz; rxMin = rxIfMinHz; rxMax = rxIfMaxHz;
            txMin = txIfMinHz; txMax = txIfMaxHz;
            startupSetFreq = startupSetFrequencies;
            startupRxHz = startupRxFrequencyHz;
            startupTxHz = startupTxFrequencyHz;
            ignoreMode = ignoreModeCommands; varacRf10Hz = rf10Hz;
            rxConverterLoHz = converterLoHz; logFile = logPath;
            radio = new SerialPort(radioPort, baud, Parity.None, 8, StopBits.One);
            radio.Handshake = Handshake.None;
            // LOW until CheckUsbSend has read that these lines cannot key the radio.
            radio.DtrEnable = false;
            radio.RtsEnable = false;
            radio.ReadTimeout = 30;
            radio.WriteTimeout = 1000;
            radio.ReadBufferSize = 16384;
            radio.WriteBufferSize = 4096;
        }

        public void ConfigureLogRotation(long maxBytes, int backupCount)
        {
            logMaxBytes = Math.Max(0,maxBytes); logBackupCount = Math.Max(1,backupCount);
        }

        public void Run()
        {
            Log("=== VarAC QSY-CAT Proxy for IC-9700 by HBØTR V5.08-beta5 SAT AUTO BAND-MAP started ===");
            Log("Author HBØTR Stefan Franz | https://www.qrz.com/db/HB0TR");
            Log("RADIO INIT: native SATELLITE FULL-DUPLEX; auto-detect D0/D1 band mapping; exchange MAIN/SUB if reversed; QO-100 startup frequencies; USB-D.");
            Log("PTT MODE: native SAT PTT only (1C 00 01 / 1C 00 00); no XCHG.");
            Log("LIFECYCLE: V5.08-beta5 exits automatically when the VarAC CAT connection closes.");
            Log(varacRf10Hz ? "VARAC CAT: QO-100 RF in 10 Hz BCD units; proxy translates RF to RX IF." :
                "VARAC CAT: IC-9700 IF in 1 Hz BCD units (V5.03 compatible).");
            Log(String.Format("CAT/Frequency: {0} | Hamlib/PTT: {1} | Radio: {2} | {3} baud | CI-V {4:X2}h",
                ((IPEndPoint)listener.LocalEndpoint), ((IPEndPoint)hamListener.LocalEndpoint), radio.PortName, radio.BaudRate, civ));

            Log(TxFollowsRxVfo ? "TX FOLLOW: ON | D1/TX follows D0/RX VFO changes; independent of VarAC Read frequency." :
                "TX FOLLOW: OFF | To enable it, set TX_FOLLOWS_RX_VFO=1 in proxy_config.ini and restart.");

            OpenStopEvent();

            radio.Open();
            Log("COM port to the IC-9700 is open.");
            CheckUsbSend();

            // Fail closed: VarAC CAT and Hamlib/PTT listeners are started only
            // after the radio initialization has been acknowledged and verified.
            if (!InitializeRadio())
            {
                Log("SAFETY STOP: radio initialization failed. CAT/PTT listeners were NOT started.");
                throw new InvalidOperationException("IC-9700 startup initialization failed.");
            }

            listener.Start();
            hamListener.Start();
            Log("RADIO READY: SATELLITE ON | D0/RX USB-D | D1/TX USB-D | native FULL-DUPLEX | D0 selected.");
            Log("Waiting for VarAC CAT and Hamlib/PTT connections ...");

            while (!stopRequested)
            {
                try
                {
                    // First, so that a stop also works when a connection keeps failing.
                    if (StopWasRequested()) { StopOnRequest(); continue; }
                    WriteStatus();

                    if (client == null && listener.Pending())
                    {
                        client = listener.AcceptTcpClient();
                        client.NoDelay = true;
                        app = client.GetStream();
                        app.ReadTimeout = 50;
                        app.WriteTimeout = 1000;
                        appBuffer.Clear();
                        catWasConnected = true;
                        Log("VarAC CAT connected.");
                    }

                    if (hamClient == null && hamListener.Pending())
                    {
                        hamClient = hamListener.AcceptTcpClient();
                        hamClient.NoDelay = true;
                        hamStream = hamClient.GetStream();
                        hamStream.ReadTimeout = 50;
                        hamStream.WriteTimeout = 1000;
                        hamBuffer.Clear();
                        Log("VarAC Hamlib/PTT connected.");
                    }

                    PumpApp();
                    PumpHamlib();
                    PumpRadioRaw();
                    PollRxVfoForFollow();
                    PollForDisplay();

                    // V5.03: VarAC's Application Launcher may close the CAT socket
                    // without generating a read exception. Poll it explicitly so the
                    // proxy exits together with VarAC instead of waiting forever.
                    if (client != null && !IsSocketAlive(client))
                    {
                        DisconnectClient("VarAC CAT connection closed.");
                        continue;
                    }

                    Thread.Sleep(2);
                }
                catch (IOException)
                {
                    // One of the TCP connections ended. Check and reconnect each one independently.
                    if (client != null && !IsSocketAlive(client)) DisconnectClient("CAT TCP connection closed.");
                    if (hamClient != null && !IsSocketAlive(hamClient)) DisconnectHam("Hamlib/PTT connection closed.");
                }
                catch (SocketException)
                {
                    if (client != null && !IsSocketAlive(client)) DisconnectClient("CAT TCP connection closed.");
                    if (hamClient != null && !IsSocketAlive(hamClient)) DisconnectHam("Hamlib/PTT connection closed.");
                }
            }

            WriteStatus();
            Log("V5.08-beta5 shutdown complete: " + stopReason + "; proxy is exiting.");
        }

        private void OpenStopEvent()
        {
            try
            {
                stopEvent = new EventWaitHandle(false,EventResetMode.AutoReset,StopEventName);
                stopEvent.Reset(); // ignore a signal that was meant for an earlier proxy
            }
            catch (Exception ex) { Log("External stop is not available: " + ex.Message); }
        }

        private bool StopWasRequested()
        {
            return stopEvent != null && stopEvent.WaitOne(0);
        }

        // Same fail-safe as on a VarAC disconnect: TX off first, then exit.
        private void StopOnRequest()
        {
            stopRequested = true;
            stopReason = "stop requested";
            Log("STOP requested by the user interface.");
            for (int attempt=1;attempt<=3;attempt++)
            {
                if (SafetyPttOff()) return;
            }
            Log("EXIT SAFETY WARNING: the radio did not confirm PTT OFF. Check that it is receiving.");
        }

        private bool SafetyPttOff()
        {
            try
            {
                bool rxOk = SendAckCommand(BuildCommand(new byte[]{0x1C,0x00,0x00}),700,
                    "EXIT SAFETY PTT OFF (1C 00 00)");
                if (rxOk) { pttState = false; catPttOn = false; }
                return rxOk;
            }
            catch (Exception ex)
            {
                Log("EXIT SAFETY PTT OFF exception: " + ex.Message);
                return false;
            }
        }

        private void WriteStatus()
        {
            if (!StatusLines) return;
            string status = String.Format(CultureInfo.InvariantCulture,
                "@STATUS rx={0} tx={1} ptt={2} cat={3} ham={4} txread={5}",
                lastRxHz,lastTxHz,(pttState || catPttOn) ? 1 : 0,client != null ? 1 : 0,hamClient != null ? 1 : 0,
                lastRxHz != txReadAtRx ? 0 : txReadFailed ? 2 : 1); // TX: 0 not read yet, 1 known, 2 not readable
            if (status == lastStatus) return;
            lastStatus = status;
            WriteConsole(status);
        }

        // USB SEND (1A 05 01 20) can make DTR or RTS key the transmitter. Only the USB (A)
        // values concern this port, because the IC-9700 answers CI-V there and not on USB (B).
        private void CheckUsbSend()
        {
            byte[] query = BuildCommand(new byte[]{0x1A,0x05,0x01,0x20});
            byte[] r = SendQuery(query,0x1A,700);
            if (r == null) r = SendQuery(query,0x1A,700);
            bool valid = r != null && r.Length == 10 && r[5] == 0x05 && r[6] == 0x01 && r[7] == 0x20 && r[8] <= 0x04;
            if (!valid)
            {
                Log("USB SEND: the radio did not report the setting. DTR and RTS stay LOW, so they cannot key the radio.");
                return;
            }
            string value = new string[]{"OFF","USB (A) DTR","USB (A) RTS","USB (B) DTR","USB (B) RTS"}[r[8]];
            if (r[8] == 0x01 || r[8] == 0x02)
            {
                Log("SAFETY STOP: USB SEND is set to " + value + ", the port of this proxy. Set it to OFF: SET > Connectors > USB SEND/Keying > USB SEND.");
                throw new InvalidOperationException("USB SEND of the IC-9700 is set to the port of this proxy.");
            }
            // Matches DTR=H / RTS=H from the working direct CAT test.
            radio.DtrEnable = true;
            radio.RtsEnable = true;
            Log("USB SEND: " + value + " | does not concern the port of this proxy.");
        }

        private bool InitializeRadio()
        {
            Log("RADIO INIT START: native SATELLITE full-duplex");

            // 1) Native SATELLITE mode must be ON.
            int sat = ReadBinaryFunction(0x5A,"SATELLITE");
            if (sat < 0) return false;
            if (sat != 1)
            {
                if (!SendAckCommand(BuildCommand(new byte[]{0x16,0x5A,0x01}),900,
                    "INIT SATELLITE ON (16 5A 01)")) return false;
                Thread.Sleep(300);
                sat = ReadBinaryFunction(0x5A,"SATELLITE");
                if (sat != 1)
                {
                    Log("INIT ERROR: SATELLITE ON readback failed.");
                    return false;
                }
            }
            Log("INIT OK: SATELLITE = ON");

            // 2) Before changing mode or frequency, verify which physical band is on
            //    SAT D0/MAIN and SAT D1/SUB. The IC-9700 can enter SAT mode with
            //    MAIN/SUB reversed relative to the proxy's QO-100 mapping.
            //    V5.03 detects that state and exchanges MAIN/SUB once with 07 B0.
            if (!EnsureSatBandMapping()) return false;

            // Optional defined QO-100 start frequency.
            if (startupSetFreq)
            {
                if (startupRxHz < rxMin || startupRxHz > rxMax)
                {
                    Log(String.Format("INIT SAFETY STOP: configured startup D0/RX {0} Hz outside RX window {1}..{2}.",
                        startupRxHz,rxMin,rxMax));
                    return false;
                }

                if (startupTxHz < txMin || startupTxHz > txMax)
                {
                    Log(String.Format("INIT SAFETY STOP: calculated startup D1/TX {0} Hz outside TX window {1}..{2}.",
                        startupTxHz,txMin,txMax));
                    return false;
                }

                Log(String.Format("INIT START FREQUENCIES: ON | D0/RX {0:F6} MHz | D1/TX {1:F6} MHz",
                    startupRxHz/1000000.0,startupTxHz/1000000.0));
            }
            else
            {
                Log("INIT START FREQUENCIES: OFF | existing IC-9700 SAT frequencies will be retained.");
            }

            // 3) D0 = RX/downlink.
            if (!SendAckCommand(BuildCommand(new byte[]{0x07,0xD0}),900,
                "INIT select SAT D0/RX (07 D0)")) return false;
            if (!SetSelectedUsbD("D0/RX","INIT D0")) return false;

            if (startupSetFreq)
            {
                if (!SendAckCommand(BuildSetFreq05(startupRxHz),900,
                    "INIT set D0/RX startup frequency (05)")) return false;
                Thread.Sleep(200);
            }

            long d0Hz = ReadSelectedFrequencyInit("D0/RX");
            if (d0Hz < rxMin || d0Hz > rxMax)
            {
                Log(String.Format("INIT SAFETY STOP: D0/RX {0} Hz outside RX window {1}..{2}.",
                    d0Hz,rxMin,rxMax));
                return false;
            }
            if (startupSetFreq && d0Hz != startupRxHz)
            {
                Log(String.Format("INIT ERROR: D0/RX startup readback mismatch. Wanted {0}, got {1} Hz.",
                    startupRxHz,d0Hz));
                return false;
            }

            lastRxHz = d0Hz;
            Log(String.Format("INIT OK: D0/RX = {0:F6} MHz",d0Hz/1000000.0));

            // 4) D1 = TX/uplink.
            if (!SendAckCommand(BuildCommand(new byte[]{0x07,0xD1}),900,
                "INIT select SAT D1/TX (07 D1)")) return false;
            if (!SetSelectedUsbD("D1/TX","INIT D1")) return false;

            if (startupSetFreq)
            {
                if (!SendAckCommand(BuildSetFreq05(startupTxHz),900,
                    "INIT set D1/TX startup frequency (05)")) return false;
                Thread.Sleep(200);
            }

            long d1Hz = ReadSelectedFrequencyInit("D1/TX");
            if (d1Hz < txMin || d1Hz > txMax)
            {
                Log(String.Format("INIT SAFETY STOP: D1/TX {0} Hz outside TX window {1}..{2}.",
                    d1Hz,txMin,txMax));
                return false;
            }
            if (startupSetFreq && d1Hz != startupTxHz)
            {
                Log(String.Format("INIT ERROR: D1/TX startup readback mismatch. Wanted {0}, got {1} Hz.",
                    startupTxHz,d1Hz));
                return false;
            }

            lastTxHz = d1Hz;
            Log(String.Format("INIT OK: D1/TX = {0:F6} MHz",d1Hz/1000000.0));

            // 5) Return to D0 and verify D0 did not move after the D1 write.
            if (!SendAckCommand(BuildCommand(new byte[]{0x07,0xD0}),900,
                "INIT select SAT D0/RX final (07 D0)")) return false;

            long d0FinalHz = ReadSelectedFrequencyInit("D0/RX final");
            if (d0FinalHz < rxMin || d0FinalHz > rxMax)
            {
                Log("INIT SAFETY STOP: final D0/RX readback outside RX window.");
                return false;
            }

            if (startupSetFreq && d0FinalHz != startupRxHz)
            {
                Log(String.Format("INIT ERROR: D0/RX moved after D1 write. Wanted {0}, got {1} Hz.",
                    startupRxHz,d0FinalHz));
                return false;
            }

            lastRxHz = d0FinalHz; txReadAtRx = d0FinalHz; txReadFailed = false;

            if (ReadBinaryFunction(0x5A,"SATELLITE") != 1)
            {
                Log("INIT ERROR: final SATELLITE state is not ON.");
                return false;
            }

            Log(String.Format(
                "RADIO INIT COMPLETE: SATELLITE ON | D0/RX {0:F6} MHz USB-D | D1/TX {1:F6} MHz USB-D | D0 selected.",
                lastRxHz/1000000.0,lastTxHz/1000000.0));
            return true;
        }

        private long ReadSelectedFrequencyInit(string name)
        {
            byte[] response = SendInitQuery(
                BuildCommand(new byte[]{0x03}),
                0x03,-1,900,
                "INIT READ " + name + " frequency (03)");

            long hz=-1;
            if (response == null || response.Length < 11 ||
                !TryDecodeBcdFrequency(response,5,out hz))
            {
                Log("INIT ERROR: " + name + " frequency readback failed.");
                return -1;
            }

            return hz;
        }

        private bool EnsureSatBandMapping()
        {
            Log("INIT BAND MAP CHECK: probing SAT D0/MAIN and D1/SUB before any mode/frequency write.");

            long d0Hz = ReadSatSideFrequency(0xD0,"D0/MAIN probe");
            if (d0Hz <= 0) return false;

            long d1Hz = ReadSatSideFrequency(0xD1,"D1/SUB probe");
            if (d1Hz <= 0) return false;

            Log(String.Format("INIT BAND MAP PROBE: D0/MAIN {0:F6} MHz | D1/SUB {1:F6} MHz",
                d0Hz/1000000.0,d1Hz/1000000.0));

            if (Is70cmBandFamily(d0Hz) && Is2mBandFamily(d1Hz))
            {
                if (!SendAckCommand(BuildCommand(new byte[]{0x07,0xD0}),900,
                    "INIT BAND MAP select D0/RX final (07 D0)")) return false;

                Log("INIT BAND MAP OK: D0/MAIN is 70 cm RX and D1/SUB is 2 m TX; no exchange required.");
                return true;
            }

            if (Is2mBandFamily(d0Hz) && Is70cmBandFamily(d1Hz))
            {
                Log("INIT BAND MAP: reversed assignment detected (D0=2 m, D1=70 cm). Exchanging MAIN/SUB with 07 B0.");

                if (!SendAckCommand(BuildCommand(new byte[]{0x07,0xB0}),900,
                    "INIT BAND MAP exchange MAIN/SUB (07 B0)")) return false;

                Thread.Sleep(300);

                long d0AfterHz = ReadSatSideFrequency(0xD0,"D0/MAIN after exchange");
                if (d0AfterHz <= 0) return false;

                long d1AfterHz = ReadSatSideFrequency(0xD1,"D1/SUB after exchange");
                if (d1AfterHz <= 0) return false;

                Log(String.Format("INIT BAND MAP AFTER EXCHANGE: D0/MAIN {0:F6} MHz | D1/SUB {1:F6} MHz",
                    d0AfterHz/1000000.0,d1AfterHz/1000000.0));

                if (!Is70cmBandFamily(d0AfterHz) || !Is2mBandFamily(d1AfterHz))
                {
                    Log("INIT SAFETY STOP: MAIN/SUB exchange did not produce D0=70 cm and D1=2 m.");
                    return false;
                }

                if (!SendAckCommand(BuildCommand(new byte[]{0x07,0xD0}),900,
                    "INIT BAND MAP select D0/RX after exchange (07 D0)")) return false;

                Log("INIT BAND MAP OK: MAIN/SUB exchanged; D0/MAIN is now 70 cm RX and D1/SUB is 2 m TX.");
                return true;
            }

            Log(String.Format(
                "INIT SAFETY STOP: cannot identify expected SAT band pair. D0={0:F6} MHz, D1={1:F6} MHz; expected one 70 cm side and one 2 m side.",
                d0Hz/1000000.0,d1Hz/1000000.0));
            return false;
        }

        private long ReadSatSideFrequency(byte selector,string name)
        {
            string selectorHex = selector.ToString("X2",CultureInfo.InvariantCulture);
            if (!SendAckCommand(BuildCommand(new byte[]{0x07,selector}),900,
                "INIT BAND MAP select " + name + " (07 " + selectorHex + ")")) return -1;

            return ReadSelectedFrequencyInit(name);
        }

        private static bool Is2mBandFamily(long hz)
        {
            // Deliberately broader than the configured TX safety window: this is only
            // used to identify which IC-9700 SAT side contains the 2 m band.
            return hz >= 140000000L && hz < 150000000L;
        }

        private static bool Is70cmBandFamily(long hz)
        {
            // Deliberately broader than the configured RX safety window: this is only
            // used to identify which IC-9700 SAT side contains the 70 cm band.
            return hz >= 400000000L && hz < 500000000L;
        }

        private int ReadBinaryFunction(byte subCommand,string name)
        {
            byte[] response = SendInitQuery(
                BuildCommand(new byte[]{0x16,subCommand}),
                0x16,subCommand,900,
                "INIT READ " + name + " (16 " + subCommand.ToString("X2",CultureInfo.InvariantCulture) + ")");

            if (response == null || response.Length < 8)
            {
                Log("INIT ERROR: " + name + " readback missing.");
                return -1;
            }

            byte value = response[6];
            if (value != 0x00 && value != 0x01)
            {
                Log("INIT ERROR: " + name + " unexpected value " + value.ToString("X2",CultureInfo.InvariantCulture));
                return -1;
            }

            Log("INIT READBACK: " + name + " = " + (value == 0x01 ? "ON" : "OFF"));
            return value;
        }

        private bool SetSelectedUsbD(string vfoName,string step)
        {
            // Tested IC-9700 path:
            // 06 01 01       -> USB, filter 1
            // 1A 06 01 02    -> DATA ON, filter 2 (USB-D)
            // Do not use 0x26 for startup mode setting.
            if (!SendAckCommand(BuildCommand(new byte[]{0x06,0x01,0x01}),900,
                step + "a " + vfoName + " -> USB/filter 1 (06 01 01)")) return false;

            if (!SendAckCommand(BuildCommand(new byte[]{0x1A,0x06,0x01,0x02}),900,
                step + "b " + vfoName + " -> DATA ON/filter 2 (1A 06 01 02)")) return false;

            Thread.Sleep(250);

            byte[] mode = SendInitQuery(
                BuildCommand(new byte[]{0x04}),
                0x04,-1,900,
                step + "c " + vfoName + " base-mode readback (04)");

            if (mode == null || mode.Length < 8 || mode[5] != 0x01 || mode[6] != 0x02)
            {
                Log("INIT ERROR: " + vfoName + " base-mode readback is not USB/filter 2.");
                return false;
            }

            byte[] data = SendInitQuery(
                BuildCommand(new byte[]{0x1A,0x06}),
                0x1A,0x06,900,
                step + "d " + vfoName + " DATA readback (1A 06)");

            if (data == null || data.Length < 9 || data[6] != 0x01 || data[7] != 0x02)
            {
                Log("INIT ERROR: " + vfoName + " DATA readback is not ON/filter 2.");
                return false;
            }

            Log("INIT OK: " + vfoName + " = USB-D");
            return true;
        }

        private byte[] SendInitQuery(byte[] command,byte expectedCmd,int expectedSubCmd,
                                     int timeoutMs,string label)
        {
            DrainRadioToApp();
            Log(label + " | TX " + Hex(command));
            radio.Write(command,0,command.Length);

            Stopwatch sw=Stopwatch.StartNew();
            List<byte> buf=new List<byte>();

            while (sw.ElapsedMilliseconds < timeoutMs)
            {
                ReadInto(radio,buf);
                byte[] f;

                while (TryExtractFrame(buf,out f))
                {
                    Log(label + " | RX " + Hex(f));

                    // Ignore local CI-V echo.
                    if (f.Length >= 6 && f[2] == civ && f[3] == 0xE0) continue;

                    if (f.Length >= 6 && f[4] == 0xFA)
                    {
                        Log(label + " | NG (FA)");
                        return null;
                    }

                    if (f.Length < 6 || f[4] != expectedCmd) continue;
                    if (expectedSubCmd >= 0)
                    {
                        if (f.Length < 7 || f[5] != (byte)expectedSubCmd) continue;
                    }

                    return f;
                }

                Thread.Sleep(2);
            }

            Log(label + " | TIMEOUT after " + timeoutMs + " ms");
            return null;
        }

        private static bool IsSocketAlive(TcpClient c)
        {
            try
            {
                if (c == null || c.Client == null) return false;
                return !(c.Client.Poll(1, SelectMode.SelectRead) && c.Client.Available == 0);
            }
            catch { return false; }
        }

        private void DisconnectClient(string reason)
        {
            bool shouldExit = catWasConnected;

            try { if (app != null) app.Close(); } catch { }
            try { if (client != null) client.Close(); } catch { }
            app = null; client = null; appBuffer.Clear();

            if (shouldExit)
            {
                Log(reason + " V5.08-beta5 hard-wired behavior: stopping proxy with VarAC.");

                // Fail safe: never leave TX asserted when the controlling CAT client exits.
                SafetyPttOff();

                stopRequested = true;
                return;
            }

            Log(reason + " Waiting for VarAC CAT connection ...");
        }

        private void DisconnectHam(string reason)
        {
            Log(reason + " Waiting for Hamlib/PTT reconnection ...");
            try { if (hamStream != null) hamStream.Close(); } catch { }
            try { if (hamClient != null) hamClient.Close(); } catch { }
            hamStream = null; hamClient = null; hamBuffer.Clear();
        }

        private void PumpHamlib()
        {
            if (hamStream == null || !hamStream.DataAvailable) return;
            byte[] buf = new byte[2048];
            int got = hamStream.Read(buf,0,buf.Length);
            if (got == 0) { DisconnectHam("VarAC closed the Hamlib/PTT connection."); return; }
            hamBuffer.Append(Encoding.ASCII.GetString(buf,0,got));
            string line;
            while (TryExtractHamLine(out line)) HandleHamlibLine(line);
        }

        private bool TryExtractHamLine(out string line)
        {
            line = null;
            for (int i=0;i<hamBuffer.Length;i++)
            {
                char ch = hamBuffer[i];
                if (ch == '\r' || ch == '\n')
                {
                    line = hamBuffer.ToString(0,i);
                    int remove = i + 1;
                    while (remove < hamBuffer.Length && (hamBuffer[remove] == '\r' || hamBuffer[remove] == '\n')) remove++;
                    hamBuffer.Remove(0,remove);
                    return true;
                }
            }
            return false;
        }

        private void HandleHamlibLine(string raw)
        {
            string line = (raw ?? "").Trim();
            if (line.Length == 0) return;
            Log("HAMLIB RX: " + line);

            if (line.StartsWith("+")) line = line.Substring(1).TrimStart();
            string[] p = line.Split(new char[]{' ','\t'}, StringSplitOptions.RemoveEmptyEntries);
            if (p.Length == 0) return;
            string cmd = p[0];

            if (String.Equals(cmd,"T",StringComparison.Ordinal) ||
                String.Equals(cmd,"set_ptt",StringComparison.OrdinalIgnoreCase) ||
                String.Equals(cmd,"\\set_ptt",StringComparison.OrdinalIgnoreCase))
            {
                int v;
                if (p.Length < 2 || !Int32.TryParse(p[1],NumberStyles.Integer,CultureInfo.InvariantCulture,out v))
                {
                    HamWrite("RPRT -1\n"); return;
                }
                bool ok = SetPtt(v != 0);
                HamWrite(ok ? "RPRT 0\n" : "RPRT -1\n");
                return;
            }

            if (String.Equals(cmd,"t",StringComparison.Ordinal) ||
                String.Equals(cmd,"get_ptt",StringComparison.OrdinalIgnoreCase) ||
                String.Equals(cmd,"\\get_ptt",StringComparison.OrdinalIgnoreCase))
            {
                HamWrite(pttState ? "1\n" : "0\n"); return;
            }

            // Some programs query the frequency when connecting. This is only a reply;
            // the actual VarAC frequency control remains exclusively on CAT port 9701.
            if (String.Equals(cmd,"f",StringComparison.Ordinal) ||
                String.Equals(cmd,"get_freq",StringComparison.OrdinalIgnoreCase) ||
                String.Equals(cmd,"\\get_freq",StringComparison.OrdinalIgnoreCase))
            {
                HamWrite((lastRxHz > 0 ? lastRxHz : 0).ToString(CultureInfo.InvariantCulture) + "\n"); return;
            }

            if (String.Equals(cmd,"q",StringComparison.OrdinalIgnoreCase) ||
                String.Equals(cmd,"quit",StringComparison.OrdinalIgnoreCase) ||
                String.Equals(cmd,"\\quit",StringComparison.OrdinalIgnoreCase))
            {
                HamWrite("RPRT 0\n"); DisconnectHam("Hamlib/PTT client disconnected."); return;
            }

            // Explicitly reject unknown rigctld commands.
            HamWrite("RPRT -1\n");
        }

        private void HamWrite(string text)
        {
            if (hamStream == null) return;
            try
            {
                byte[] b = Encoding.ASCII.GetBytes(text);
                hamStream.Write(b,0,b.Length);
                hamStream.Flush();
            }
            catch { DisconnectHam("Hamlib/PTT write failed."); }
        }

        private bool SetPtt(bool on)
        {
            if (on)
            {
                if (pttState)
                {
                    Log("PTT ON requested while already transmitting -> no action.");
                    return true;
                }

                // Native IC-9700 SATELLITE full-duplex was confirmed operational:
                // D0 remains the 433 MHz downlink receiver while D1 transmits on 144 MHz.
                // No D0/D1 selection and no XCHG are required for PTT.
                if (lastTxHz < txMin || lastTxHz > txMax)
                {
                    Log(String.Format("PTT SAFETY STOP: cached D1/TX {0} Hz is outside TX window.",lastTxHz));
                    return false;
                }

                Log(String.Format("PTT ON: native SAT full-duplex | D1/TX {0:F6} MHz | D0/RX remains active.",
                    lastTxHz/1000000.0));

                if (!SendAckCommand(BuildCommand(new byte[]{0x1C,0x00,0x01}),700,
                    "PTT TX ON (1C 00 01)"))
                {
                    // Fail safe: explicitly request RX if TX ON was not cleanly acknowledged.
                    SendAckCommand(BuildCommand(new byte[]{0x1C,0x00,0x00}),700,
                        "PTT ROLLBACK TX OFF (1C 00 00)");
                    pttState = false;
                    return false;
                }

                pttState = true;
                Log("PTT = TX | native SAT full-duplex active.");
                return true;
            }
            else
            {
                if (!pttState)
                {
                    // Duplicate OFF: still send the confirmed native SAT PTT OFF command.
                    bool duplicateOff = SendAckCommand(BuildCommand(new byte[]{0x1C,0x00,0x00}),700,
                        "PTT OFF duplicate (1C 00 00)");
                    Log("PTT OFF requested while already receiving.");
                    return duplicateOff;
                }

                Log("PTT OFF: native SAT full-duplex -> RX.");

                bool ok = SendAckCommand(BuildCommand(new byte[]{0x1C,0x00,0x00}),700,
                    "PTT TX OFF (1C 00 00)");

                if (ok)
                {
                    pttState = false;
                    Log("PTT = RX | D0/downlink remains the receive side.");
                }
                else
                {
                    Log("PTT OFF ERROR: radio did not acknowledge TX OFF.");
                }

                return ok;
            }
        }

        private void PumpApp()
        {
            if (app == null || !app.DataAvailable) return;
            byte[] buf = new byte[4096];
            int got = app.Read(buf,0,buf.Length);
            if (got == 0) { DisconnectClient("VarAC closed the CAT connection."); return; }
            for (int i=0;i<got;i++) appBuffer.Add(buf[i]);
            byte[] frame;
            while (TryExtractFrame(appBuffer,out frame)) ProcessAppFrame(frame);
        }

        private void PumpRadioRaw()
        {
            if (app == null) return;
            int n = radio.BytesToRead;
            if (n <= 0) return;
            byte[] b = new byte[Math.Min(n,4096)];
            int got = radio.Read(b,0,b.Length);
            if (got > 0) AppWrite(b);
        }

        private void ProcessAppFrame(byte[] f)
        {
            sinceCatFrame.Restart();
            if (!IsCiv(f))
            {
                Log("VARAC CAT RX non-CI-V -> passthrough: " + Hex(f));
                Forward(f);
                return;
            }

            Log("VARAC CAT RX: " + Hex(f));
            byte cmd = f[4];

            // Modern Icom VFO frequency-set forms used by VarAC.
            // Accept both VFO selectors. In native IC-9700 SAT mode the radio itself
            // may reject command 25, therefore the proxy consumes it and performs
            // the tested D0/D1 command-05 sequence instead.
            if (cmd == 0x25 && f.Length == 12 && (f[5] == 0x00 || f[5] == 0x01))
            {
                long hz;
                if (!TryDecodeBcdFrequency(f,6,out hz))
                {
                    Log("VARAC CAT set-frequency 25 decode failed.");
                    ReplyAck(f,false);
                    return;
                }
                long rawHz = hz;
                if (!TryMapVaracFrequency(rawHz,out hz))
                {
                    Log(String.Format("VARAC CAT set-frequency 25 rejected: {0} CAT units outside RX IF window.",rawHz));
                    ReplyAck(f,false);
                    return;
                }
                Log(String.Format("VARAC CAT SET FREQ via 25 {0:X2}: {1} Hz",f[5],hz));
                HandleSetFrequency(f,hz,true);
                return;
            }

            // Classic Icom set-frequency command.
            if (cmd == 0x05 && f.Length == 11)
            {
                long hz;
                if (!TryDecodeBcdFrequency(f,5,out hz))
                {
                    Log("VARAC CAT set-frequency 05 decode failed.");
                    ReplyAck(f,false);
                    return;
                }
                long rawHz = hz;
                if (!TryMapVaracFrequency(rawHz,out hz))
                {
                    Log(String.Format("VARAC CAT set-frequency 05 rejected: {0} CAT units outside RX IF window.",rawHz));
                    ReplyAck(f,false);
                    return;
                }
                Log(String.Format("VARAC CAT SET FREQ via 05: {0} Hz",hz));
                HandleSetFrequency(f,hz,true);
                return;
            }

            // CI-V transceive/send-frequency form. Some CAT definition files use
            // command 00 instead of 05/25. Command 00 normally has no ACK contract,
            // so V5.03 coordinates D0/D1 but does not inject an FB response.
            if (cmd == 0x00 && f.Length == 11)
            {
                long hz;
                if (!TryDecodeBcdFrequency(f,5,out hz))
                {
                    Log("VARAC CAT set-frequency 00 decode failed.");
                    return;
                }
                long rawHz = hz;
                if (!TryMapVaracFrequency(rawHz,out hz))
                {
                    Log(String.Format("VARAC CAT set-frequency 00 rejected: {0} CAT units outside RX IF window.",rawHz));
                    return;
                }
                Log(String.Format("VARAC CAT SET FREQ via 00: {0} Hz",hz));
                HandleSetFrequency(f,hz,false);
                return;
            }

            // SAT auto band-map initializes D0/RX and D1/TX to USB-D using
            // the tested 06 + 1A 06 path. VarAC 0x26 mode commands remain
            // acknowledged locally and are NOT sent to the radio.
            if (ignoreMode && cmd == 0x26)
            {
                Log("VarAC mode command 26 intercepted (radio mode remains unchanged).");
                ReplyAck(f,true);
                return;
            }

            // Frequency readback: always return SAT D0/RX. Support both 25 00 and
            // 25 01 query forms and mirror the requested selector in the reply.
            if (cmd == 0x25 && f.Length == 7 && (f[5] == 0x00 || f[5] == 0x01))
            {
                long hz = QueryRxFrequency();
                long catHz;
                if (hz > 0 && TryMapRxToVarac(hz,out catHz)) ReplyFrequency25(f,catHz);
                else ReplyAck(f,false);
                FollowRxVfo();
                return;
            }
            if (cmd == 0x03 && f.Length == 6)
            {
                long hz = QueryRxFrequency();
                long catHz;
                if (hz > 0 && TryMapRxToVarac(hz,out catHz)) ReplyFrequency03(f,catHz);
                else ReplyAck(f,false);
                FollowRxVfo();
                return;
            }

            // In RF/10-Hz mode never forward an unrecognized frequency command
            // to the IC-9700: its payload describes RF, not an IC-9700 IF.
            if (varacRf10Hz && (cmd == 0x25 || cmd == 0x05 || cmd == 0x00))
            {
                Log("VARAC CAT unsupported frequency frame rejected in RF/10-Hz mode.");
                if (cmd != 0x00) ReplyAck(f,false);
                return;
            }

            // Direct CAT PTT 1C 00 01/00 is native SAT-safe; Hamlib/PTT remains
            // the primary configured path.
            Log("VARAC CAT passthrough (unhandled by proxy): " + Hex(f));
            Forward(f);
        }

        private void HandleSetFrequency(byte[] request,long rxHz,bool replyAck)
        {
            if (rxHz < rxMin || rxHz > rxMax)
            {
                Log(String.Format("Frequency {0} Hz is outside the 433 MHz proxy window -> forwarded unchanged.",rxHz));
                Forward(request); return;
            }
            long txHz = rxHz - delta;
            if (txHz < txMin || txHz > txMax)
            {
                Log(String.Format("SAFETY STOP: RX {0} -> invalid TX IF {1}.",rxHz,txHz));
                if (replyAck) ReplyAck(request,false);
                return;
            }
            bool ok = SetBothFrequencies(rxHz,txHz);
            if (ok)
            {
                lastRxHz = rxHz;
                Log(String.Format("FREQ: SAT D0/RX {0:F6} MHz | SAT D1/TX {1:F6} MHz",
                    rxHz/1000000.0, txHz/1000000.0));
            }
            else Log("ERROR while setting RX/TX.");
            if (replyAck) ReplyAck(request,ok);
        }

        private bool SetBothFrequencies(long rxHz,long txHz)
        {
            // Confirmed native IC-9700 SATELLITE mapping:
            //   D0 = 433 MHz RX/downlink IF
            //   D1 = 144 MHz TX/uplink IF
            // Command 05 sets each selected SAT side independently; the other side did not track.
            Log(String.Format("SAT SET START: D0/RX {0:F6} MHz | D1/TX {1:F6} MHz",
                rxHz/1000000.0, txHz/1000000.0));

            if (!SendAckCommand(BuildCommand(new byte[]{0x07,0xD0}),700,
                "SAT QSY 1/5 select D0/RX (07 D0)")) return false;

            if (!SendAckCommand(BuildSetFreq05(rxHz),700,
                "SAT QSY 2/5 set D0/RX frequency (05)")) return false;

            if (!SendAckCommand(BuildCommand(new byte[]{0x07,0xD1}),700,
                "SAT QSY 3/5 select D1/TX (07 D1)")) return false;

            if (!SendAckCommand(BuildSetFreq05(txHz),700,
                "SAT QSY 4/5 set D1/TX frequency (05)")) return false;

            if (!SendAckCommand(BuildCommand(new byte[]{0x07,0xD0}),700,
                "SAT QSY 5/5 select D0/RX again (07 D0)")) return false;

            lastRxHz = rxHz;
            lastTxHz = txHz; txReadAtRx = rxHz; txReadFailed = false;

            Log("SAT SET OK: D0/RX and D1/TX acknowledged with FB; D0/RX selected.");
            return true;
        }

        private long QueryRxFrequency()
        {
            sinceReadback.Restart();
            freshRxHz = -1;
            if (!SendAckCommand(BuildCommand(new byte[]{0x07,0xD0}),700,"RX read: select SAT D0/RX")) return lastRxHz;
            byte[] response = SendQuery(BuildCommand(new byte[]{0x03}),0x03,900);
            long hz=-1;
            if (response != null && response.Length >= 11) TryDecodeBcdFrequency(response,5,out hz);
            if (hz > 0) { lastRxHz = hz; freshRxHz = hz; }
            return hz > 0 ? hz : lastRxHz;
        }

        // VarAC polls the frequency only with "Read frequency" ON. So that TX follow does
        // not depend on that setting, read the selected side here when VarAC has not done so.
        // Only 03 is sent: a side the operator selected at the radio stays selected.
        private void PollRxVfoForFollow()
        {
            if (!TxFollowsRxVfo || app == null || pttState || catPttOn) return;
            if (sinceReadback.ElapsedMilliseconds < (followPollFailed ? 5*followPollMs : followPollMs)) return;
            // Leave time for the answer to a passed-through VarAC command.
            if (sinceCatFrame.ElapsedMilliseconds < followCatQuietMs) return;
            if (appBuffer.Count > 0 || app.DataAvailable || radio.BytesToRead > 0) return;

            sinceReadback.Restart();
            freshRxHz = -1;
            byte[] response = SendQuery(BuildCommand(new byte[]{0x03}),0x03,300,false);
            long hz=-1;
            if (response != null && response.Length >= 11) TryDecodeBcdFrequency(response,5,out hz);
            if ((hz <= 0) != followPollFailed)
            {
                followPollFailed = hz <= 0;
                Log(followPollFailed ? "TX FOLLOW: no frequency answer from the radio; retrying every 5 seconds." :
                    "TX FOLLOW: the radio answers frequency queries again.");
            }
            if (hz <= 0) return;
            // D1/TX is selected at the radio: this is not the D0/RX frequency.
            if (hz >= txMin && hz <= txMax) { followPendingRxHz = -1; return; }
            lastRxHz = hz; freshRxHz = hz;
            FollowRxVfo();
        }

        // Only for the window. RX is read about once per second with 03, which selects nothing.
        // TX can only be read by selecting D1, and the display of the radio shows that briefly
        // (1C 03 returns the RX frequency in SAT mode while receiving). So TX is read once
        // after RX has changed and then stayed the same.
        private void PollForDisplay()
        {
            if (!StatusLines || lastTxHz <= 0 || pttState || catPttOn) return;
            if (sinceShownRx.ElapsedMilliseconds < followPollMs) return;
            if (sinceCatFrame.ElapsedMilliseconds < followCatQuietMs || radio.BytesToRead > 0) return;
            if (app != null && (appBuffer.Count > 0 || app.DataAvailable)) return;
            // With VarAC and TX follow, the proxy reads RX and sets TX itself.
            if (TxFollowsRxVfo && app != null && lastRxHz != followRejectedRxHz) return;

            sinceShownRx.Restart();
            long hz = ReadSelectedForDisplay();
            if (hz <= 0) return;
            if (hz >= txMin && hz <= txMax)
            {
                // The operator has selected D1/TX at the radio. Leave it selected.
                lastTxHz = hz; txReadAtRx = lastRxHz; txReadFailed = false;
                return;
            }
            if (hz != lastRxHz || hz != shownPendingRxHz)
            {
                lastRxHz = hz; shownPendingRxHz = hz; shownPendingAge.Restart();
                return;
            }
            if (hz == txReadAtRx || shownPendingAge.ElapsedMilliseconds < displayStableMs) return;

            // CAT, microphone and front-panel transmit also block selecting D1.
            byte[] state = SendQuery(BuildCommand(new byte[]{0x1C,0x00}),0x1C,300,false);
            if (state == null || state.Length != 8 || state[5] != 0x00 || state[6] != 0x00) return;

            long txHz = -1;
            if (SendAckCommand(BuildCommand(new byte[]{0x07,0xD1}),700,"TX DISPLAY 1/2 select D1/TX (07 D1)"))
                txHz = ReadSelectedForDisplay();
            // Always return to D0/RX, even if selecting or reading D1/TX failed.
            if (!SendAckCommand(BuildCommand(new byte[]{0x07,0xD0}),700,"TX DISPLAY 2/2 select D0/RX again (07 D0)") &&
                !SendAckCommand(BuildCommand(new byte[]{0x07,0xD0}),700,"TX DISPLAY 2/2 retry select D0/RX (07 D0)"))
                Log("TX DISPLAY ERROR: D0/RX was not acknowledged; check the selected side at the radio.");

            // The same value as RX means that the side did not change. Do not try again before
            // RX moves, so that the display of the radio does not keep switching.
            txReadFailed = txHz <= 0 || txHz == hz;
            txReadAtRx = hz;
            if (txReadFailed) { Log("TX DISPLAY: TX could not be read from the radio."); return; }
            lastTxHz = txHz; // the range check before PTT uses this value, too
            Log(String.Format("TX DISPLAY: SAT D0/RX {0:F6} MHz | SAT D1/TX {1:F6} MHz",hz/1000000.0,txHz/1000000.0));
        }

        private long ReadSelectedForDisplay()
        {
            byte[] f = SendQuery(BuildCommand(new byte[]{0x03}),0x03,300,false);
            long hz = -1;
            return f != null && f.Length >= 11 && TryDecodeBcdFrequency(f,5,out hz) ? hz : -1;
        }

        // Called after each D0/RX readback, by VarAC or by the proxy itself. Retunes D1/TX
        // only when the operator has moved D0/RX and stopped turning the knob.
        private void FollowRxVfo()
        {
            if (!TxFollowsRxVfo) return;

            // QueryRxFrequency falls back to a cached value; never retune on that.
            long rxHz = freshRxHz;
            long txHz = rxHz - delta;
            if (rxHz <= 0 || txHz == lastTxHz) { followPendingRxHz = -1; return; }

            // The knob acts on the selected side. Wait for two identical readbacks so
            // that D1 is not selected while the operator is still turning D0. They must be
            // some time apart, because a VarAC poll can come right after the proxy's own.
            if (rxHz != followPendingRxHz)
            {
                followPendingRxHz = rxHz; followPendingAge.Restart();
                return;
            }
            if (followPendingAge.ElapsedMilliseconds < followStableMs) return;

            if (rxHz < rxMin || rxHz > rxMax || txHz < txMin || txHz > txMax)
            {
                if (rxHz != followRejectedRxHz)
                    Log(String.Format("TX FOLLOW SAFETY STOP: D0/RX {0} Hz -> D1/TX {1} Hz is outside a safety window; D1/TX unchanged.",
                        rxHz,txHz));
                followRejectedRxHz = rxHz;
                return;
            }
            followRejectedRxHz = -1;

            // pttState only knows Hamlib PTT. Ask the radio as well, so that CAT,
            // microphone and front-panel transmit also block retuning.
            if (pttState) return;
            byte[] tx = SendQuery(BuildCommand(new byte[]{0x1C,0x00}),0x1C,700);
            if (tx == null || tx.Length != 8 || tx[5] != 0x00 || tx[6] != 0x00)
            {
                Log("TX FOLLOW: radio is transmitting or its TX state is unknown; D1/TX unchanged.");
                return;
            }

            bool ok = SendAckCommand(BuildCommand(new byte[]{0x07,0xD1}),700,
                "TX FOLLOW 1/3 select D1/TX (07 D1)");
            if (ok) ok = SendAckCommand(BuildSetFreq05(txHz),700,
                "TX FOLLOW 2/3 set D1/TX frequency (05)");
            if (ok) { lastTxHz = txHz; txReadAtRx = rxHz; txReadFailed = false; }

            // Always return to D0/RX, even if selecting or setting D1/TX failed.
            bool d0Ok = SendAckCommand(BuildCommand(new byte[]{0x07,0xD0}),700,
                "TX FOLLOW 3/3 select D0/RX again (07 D0)");
            if (!d0Ok) d0Ok = SendAckCommand(BuildCommand(new byte[]{0x07,0xD0}),700,
                "TX FOLLOW 3/3 retry select D0/RX (07 D0)");

            if (ok) Log(String.Format("TX FOLLOW: SAT D0/RX {0:F6} MHz | SAT D1/TX {1:F6} MHz",
                rxHz/1000000.0,txHz/1000000.0));
            else Log("TX FOLLOW ERROR: D1/TX was not acknowledged; retrying at the next readback.");
            if (!d0Ok) Log("TX FOLLOW ERROR: D0/RX could not be selected again.");
        }

        private void Forward(byte[] f)
        {
            radio.Write(f,0,f.Length);
            if (f.Length >= 8 && f[4] == 0x1C && f[5] == 0x00)
            {
                catPttOn = f[6] == 0x01;
                Log(f[6] == 0x01 ? "PTT -> TX (from VarAC)" : "PTT -> RX (from VarAC)");
            }
        }

        private bool SendAckCommand(byte[] command,int timeoutMs,string label)
        {
            DrainRadioToApp();
            Log(label + " | TX " + Hex(command));
            radio.Write(command,0,command.Length);
            Stopwatch sw=Stopwatch.StartNew(); List<byte> buf=new List<byte>();
            while (sw.ElapsedMilliseconds < timeoutMs)
            {
                ReadInto(radio,buf); byte[] f;
                while (TryExtractFrame(buf,out f))
                {
                    Log(label + " | RX " + Hex(f));
                    if (f.Length >= 6 && f[2] == civ && f[3] == 0xE0) continue; // local echo
                    if (f.Length >= 6 && f[4] == 0xFB) { Log(label + " | OK (FB)"); return true; }
                    if (f.Length >= 6 && f[4] == 0xFA) { Log(label + " | NG (FA)"); return false; }
                }
                Thread.Sleep(2);
            }
            Log(label + " | TIMEOUT after " + timeoutMs + " ms");
            return false;
        }

        private static string Hex(byte[] data)
        {
            if (data == null) return "<null>";
            StringBuilder sb = new StringBuilder(data.Length*3);
            for (int i=0;i<data.Length;i++)
            {
                if (i>0) sb.Append(' ');
                sb.Append(data[i].ToString("X2",CultureInfo.InvariantCulture));
            }
            return sb.ToString();
        }

        private byte[] SendQuery(byte[] command,byte expectedCmd,int timeoutMs,bool log = true)
        {
            DrainRadioToApp();
            if (log) Log("QUERY | TX " + Hex(command));
            radio.Write(command,0,command.Length);
            Stopwatch sw=Stopwatch.StartNew(); List<byte> buf=new List<byte>();
            while (sw.ElapsedMilliseconds < timeoutMs)
            {
                ReadInto(radio,buf); byte[] f;
                while (TryExtractFrame(buf,out f))
                {
                    if (log) Log("QUERY | RX " + Hex(f));
                    if (f.Length >= 6 && f[2] == civ && f[3] == 0xE0) continue;
                    if (f.Length >= 6 && f[4] == 0xFA) return null;
                    if (f.Length >= 6 && f[4] == expectedCmd) return f;
                }
                Thread.Sleep(2);
            }
            return null;
        }

        private static void ReadInto(SerialPort p,List<byte> target)
        {
            int n=p.BytesToRead; if (n<=0) return;
            byte[] tmp=new byte[Math.Min(n,4096)]; int got=p.Read(tmp,0,tmp.Length);
            for (int i=0;i<got;i++) target.Add(tmp[i]);
        }

        private void DrainRadioToApp()
        {
            int loops=0;
            while (radio.BytesToRead > 0 && loops++ < 20)
            {
                int n=Math.Min(radio.BytesToRead,4096); byte[] b=new byte[n];
                int got=radio.Read(b,0,b.Length); if (got>0 && app!=null) AppWrite(b);
                Thread.Sleep(1);
            }
        }

        private void AppWrite(byte[] b)
        {
            if (app == null) return;
            app.Write(b,0,b.Length); app.Flush();
        }

        private byte[] BuildCommand(byte[] payload)
        {
            byte[] f=new byte[4+payload.Length+1];
            f[0]=0xFE; f[1]=0xFE; f[2]=civ; f[3]=0xE0;
            Buffer.BlockCopy(payload,0,f,4,payload.Length); f[f.Length-1]=0xFD; return f;
        }

        private byte[] BuildSetFreq05(long hz)
        {
            byte[] bcd=EncodeBcdFrequency(hz); byte[] payload=new byte[1+bcd.Length];
            payload[0]=0x05; Buffer.BlockCopy(bcd,0,payload,1,bcd.Length); return BuildCommand(payload);
        }

        private static byte[] EncodeBcdFrequency(long hz)
        {
            string s=hz.ToString("D10",CultureInfo.InvariantCulture);
            if (s.Length>10) throw new ArgumentOutOfRangeException("hz");
            byte[] o=new byte[5];
            for (int pair=0;pair<5;pair++)
            {
                int src=8-(pair*2); int hi=s[src]-'0'; int lo=s[src+1]-'0';
                o[pair]=(byte)((hi<<4)|lo);
            }
            return o;
        }

        private static bool TryDecodeBcdFrequency(byte[] data,int offset,out long hz)
        {
            hz=-1; if (data==null || offset<0 || offset+5>data.Length) return false;
            StringBuilder s=new StringBuilder(10);
            for (int i=4;i>=0;i--)
            {
                byte b=data[offset+i]; int hi=(b>>4)&0x0F; int lo=b&0x0F;
                if (hi>9 || lo>9) return false;
                s.Append((char)('0'+hi)); s.Append((char)('0'+lo));
            }
            return Int64.TryParse(s.ToString(),NumberStyles.None,CultureInfo.InvariantCulture,out hz);
        }

        // The optional VarAC profile divides its displayed 10 GHz RF by 10 before
        // packing five BCD bytes. Convert back to Hz and then to the 433 MHz IF.
        // Its RF/10-Hz units are never sent directly to the radio.
        private bool TryMapVaracFrequency(long catUnits,out long rxHz)
        {
            rxHz=-1;
            if (!varacRf10Hz) { rxHz=catUnits; return true; }
            if (catUnits < 0 || rxConverterLoHz < 0 ||
                catUnits > (Int64.MaxValue-rxConverterLoHz)/10) return false;
            long rfHz=catUnits*10;
            rxHz=rfHz-rxConverterLoHz;
            return rxHz>=rxMin && rxHz<=rxMax;
        }

        // Display only: the VFO knob can leave the IF between 10 Hz steps, so round
        // to the nearest CAT unit. The window check uses the exact radio frequency,
        // and the rounded value is never written to the radio by this readback.
        private bool TryMapRxToVarac(long rxHz,out long catUnits)
        {
            catUnits=-1;
            if (!varacRf10Hz) { catUnits=rxHz; return true; }
            if (rxHz<rxMin || rxHz>rxMax || rxConverterLoHz<0 ||
                rxHz>Int64.MaxValue-rxConverterLoHz) return false;
            long rfHz=rxHz+rxConverterLoHz;
            long units=rfHz/10+(rfHz%10>=5?1:0);
            if (units>9999999999L)
            {
                Log("VARAC CAT RF/10-Hz readback rejected: RF exceeds 10 BCD digits.");
                return false;
            }
            catUnits=units;
            return true;
        }

        private void ReplyAck(byte[] request,bool ok)
        {
            byte controller=request.Length>3?request[3]:(byte)0xE0;
            byte target=request.Length>2?request[2]:civ;
            AppWrite(new byte[]{0xFE,0xFE,controller,target,ok?(byte)0xFB:(byte)0xFA,0xFD});
        }

        private void ReplyFrequency25(byte[] request,long hz)
        {
            byte[] bcd=EncodeBcdFrequency(hz); byte[] r=new byte[12];
            r[0]=0xFE;r[1]=0xFE;r[2]=request[3];r[3]=request[2];r[4]=0x25;r[5]=request[5];
            Buffer.BlockCopy(bcd,0,r,6,5);r[11]=0xFD;AppWrite(r);
        }
        private void ReplyFrequency03(byte[] request,long hz)
        {
            byte[] bcd=EncodeBcdFrequency(hz); byte[] r=new byte[11];
            r[0]=0xFE;r[1]=0xFE;r[2]=request[3];r[3]=request[2];r[4]=0x03;
            Buffer.BlockCopy(bcd,0,r,5,5);r[10]=0xFD;AppWrite(r);
        }

        private static bool IsCiv(byte[] f)
        { return f!=null && f.Length>=6 && f[0]==0xFE && f[1]==0xFE && f[f.Length-1]==0xFD; }
        private static bool TryExtractFrame(List<byte> buffer,out byte[] frame)
        {
            frame=null; if (buffer.Count<3) return false;
            int start=-1;
            for (int i=0;i<buffer.Count-1;i++) if (buffer[i]==0xFE && buffer[i+1]==0xFE) {start=i;break;}
            if (start<0)
            {
                byte last=buffer[buffer.Count-1]; buffer.Clear(); if (last==0xFE) buffer.Add(last); return false;
            }
            if (start>0) buffer.RemoveRange(0,start);
            int end=-1; for (int i=2;i<buffer.Count;i++) if (buffer[i]==0xFD) {end=i;break;}
            if (end<0) return false;
            frame=buffer.GetRange(0,end+1).ToArray(); buffer.RemoveRange(0,end+1); return true;
        }

        private void Log(string msg)
        {
            string line=DateTime.Now.ToString("HH:mm:ss.fff",CultureInfo.InvariantCulture)+"  "+msg;
            WriteConsole(line);
            RotateLogIfNeeded(Encoding.UTF8.GetByteCount(line)+Environment.NewLine.Length);
            AppendLogLine(line);
        }

        // Must never throw: if the program reading the output is gone, an exception here
        // would otherwise skip the command after it, in the worst case PTT OFF.
        private static void WriteConsole(string line)
        {
            try { Console.WriteLine(line); } catch { }
        }

        private void AppendLogLine(string line)
        {
            if (String.IsNullOrEmpty(logFile)) return; // LOG_ENABLED=0
            try { File.AppendAllText(logFile,line+Environment.NewLine,Encoding.UTF8); } catch { }
        }

        // QSY-CAT_Proxy.log -> QSY-CAT_Proxy.1.log (newest) ... .N.log (oldest).
        private string LogBackupPath(int number)
        {
            string extension = Path.GetExtension(logFile);
            return logFile.Substring(0,logFile.Length-extension.Length) + "." +
                number.ToString(CultureInfo.InvariantCulture) + extension;
        }

        // Never throws. If a file is locked, logging continues in the current
        // file and rotation is retried after one minute.
        private void RotateLogIfNeeded(int nextBytes)
        {
            if (String.IsNullOrEmpty(logFile) || logMaxBytes <= 0 || DateTime.UtcNow < logRotateRetryUtc) return;
            try
            {
                FileInfo current = new FileInfo(logFile);
                if (!current.Exists || current.Length == 0 || current.Length + nextBytes <= logMaxBytes) return;

                // Shift only up to the first free number. A retry after a partly
                // failed rotation therefore does not discard another old file.
                int free = 1;
                while (free <= logBackupCount && File.Exists(LogBackupPath(free))) free++;
                if (free > logBackupCount)
                {
                    free = logBackupCount;
                    File.Delete(LogBackupPath(free));
                }
                for (int i=free;i>1;i--) File.Move(LogBackupPath(i-1),LogBackupPath(i));
                File.Move(logFile,LogBackupPath(1));
            }
            catch (Exception ex)
            {
                logRotateRetryUtc = DateTime.UtcNow.AddMinutes(1);
                string line = DateTime.Now.ToString("HH:mm:ss.fff",CultureInfo.InvariantCulture)+
                    "  LOG ROTATION failed; continuing in the current file, retry in 1 min: "+ex.Message;
                WriteConsole(line); AppendLogLine(line);
            }
        }

        public void Dispose()
        {
            try { if (stopEvent!=null) stopEvent.Close(); } catch { }
            try { if (app!=null) app.Close(); } catch { }
            try { if (client!=null) client.Close(); } catch { }
            try { listener.Stop(); } catch { }
            try { hamListener.Stop(); } catch { }
            try { if (hamStream!=null) hamStream.Close(); } catch { }
            try { if (hamClient!=null) hamClient.Close(); } catch { }
            try { if (radio!=null && radio.IsOpen) radio.Close(); } catch { }
            try { if (radio!=null) radio.Dispose(); } catch { }
        }
    }
}
'@

Add-Type -TypeDefinition $source -Language CSharp -ReferencedAssemblies 'System.dll'

Write-Host ''
Write-Host 'VarAC QSY-CAT Proxy for IC-9700 by HBØTR V5.08-beta5 SAT AUTO BAND-MAP' -ForegroundColor Cyan
Write-Host 'Author HBØTR Stefan Franz | https://www.qrz.com/db/HB0TR'
Write-Host ('CAT/Frequency: {0}:{1}   Hamlib/PTT: {2}:{3}' -f $listenHost,$listenPort,$hamHost,$hamPort)
Write-Host ('Radio: {0}   Baud: {1}' -f $radioPort,$baud)
Write-Host ('RX/TX offset: {0} Hz' -f $rxTxDelta)
Write-Host ('VarAC CAT frequency: {0}' -f $(if ($varacRf10Hz) {'QO-100 RF / 10 Hz'} else {'IC-9700 IF / 1 Hz'}))
Write-Host ('Log file: {0}' -f $(if ($logEnabled) {$logPath} else {'OFF (LOG_ENABLED=0)'}))
Write-Host ('TX follow: {0}' -f $(if ($txFollowsRxVfo) {'ON'} else {'OFF (TX_FOLLOWS_RX_VFO=0)'}))
Write-Host ('Startup frequencies: {0}' -f $(if ($startupSetFreq) {'ON'} else {'OFF'}))
if ($startupSetFreq) {
    Write-Host ('  QO-100 DL RF:   {0:F6} MHz' -f ($qo100DlRfHz/1000000.0))
    Write-Host ('  RX converter LO:{0:F6} MHz' -f ($rxConverterLoHz/1000000.0))
    Write-Host ('  D0/RX IF:       {0:F6} MHz' -f ($startupRxHz/1000000.0))
    Write-Host ('  D1/TX IF:       {0:F6} MHz' -f ($startupTxHz/1000000.0))
}
Write-Host ''
Write-Host 'V5.08-beta5: TX follow independent of VarAC Read frequency; automatic exit when VarAC CAT disconnects.' -ForegroundColor Yellow
Write-Host ''

$proxy = New-Object -TypeName QO100CatProxyV508.Proxy -ArgumentList @(
    $listenHost,$listenPort,$hamHost,$hamPort,$radioPort,$baud,$civAddr,
    $rxTxDelta,$rxMin,$rxMax,$txMin,$txMax,
    $startupSetFreq,$startupRxHz,$startupTxHz,
    $ignoreMode,$varacRf10Hz,$rxConverterLoHz,$logPath
)
$proxy.TxFollowsRxVfo = $txFollowsRxVfo
$proxy.StatusLines = [bool]$StatusLines
$proxy.ConfigureLogRotation([long]$logMaxMb * 1MB, $logBackups)
try { $proxy.Run() } finally { $proxy.Dispose() }
