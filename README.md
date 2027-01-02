# VarAC QSY-CAT Proxy for IC-9700 by HBØTR V6.00

**English** | [Deutsch](README.de.md)

A Windows CAT/PTT proxy for **VarAC + VARA SAT + Icom IC-9700** in a QO-100 transverter setup. V6.00 adds an optional graphical interface. It keeps the optional TX follow and the 10 Hz CAT transport for QO-100 RF frequencies, the native SATELLITE/full-duplex and automatic D0/D1 band mapping.

**Author:** HBØTR Stefan Franz  
**QRZ:** https://www.qrz.com/db/HB0TR  
**Version:** V6.00

> This is an independent amateur-radio project. It is not affiliated with or endorsed by VarAC, Icom, Kuhne electronic, or the VARA software author.

## What's new in V6.00

- **Graphical interface:** `Start_Proxy_GUI.bat` opens a window in English and German to start and stop the proxy, with a start check, all settings, the log, a guide and updates from GitHub after a click. See [Graphical interface](#graphical-interface).
- **Clean stop from outside:** the proxy switches the transmitter off first and then ends.
- **USB SEND is checked:** the proxy reads the setting from the radio at every start and refuses to start if it could key the transmitter.

> **Tested:** the window has run on an IC-9700 with VarAC 17.1.9 and VARA SAT 4.4.5, also while transmitting. The classic IF/1-Hz mode was used, not the 10 GHz mode. The start from VarAC, the entry by button, the guide and the note about SAT tracking were added afterwards. So far they have run only in the automatic test. The update from the window worked with a real release.

### V5.07 features retained

- **TX follow without VarAC readback:** with `TX_FOLLOWS_RX_VFO=1`, the proxy now reads the VFO itself about once per second. Until V5.06 it noticed a knob turn only when VarAC polled the frequency, so nothing happened with **Read frequency** OFF. See [TX follow](#optional-d1tx-follows-the-vfo-knob).
- **Visible status:** the log and the proxy window now show whether TX follow is ON or OFF, and a wrong value produces a warning.
- **Auto QSY documented:** the format of VarAC's `VarAC_auto_qsy_allowed_frequencies.conf` is described in [Unattended auto QSY](#unattended-auto-qsy).

> **Tested:** Lutz confirmed on 2027-01-01 with V5.07 that TX follow works on an IC-9700 at Lutz's station, with SAT tracking REV. Make your first test without transmitting. Reports are welcome in [issue #2](https://github.com/HB0TR/VarAC-QSY-CAT-Proxy-for-IC-9700/issues/2).

### Radio test (with V5.05)

**Radio test (2026-12-31):** V5.05 ran on an IC-9700 in receive only, with a small test client in place of VarAC.

- **VFO-knob readback:** the proxy followed the knob and rounded to 10 Hz, for example 433.596077 MHz to 433.596080 MHz, without an `FA` answer or a lost connection.
- **TX follow:** with SAT tracking on REV, the proxy set D1/TX to 144.097000 MHz for D0/RX 433.597000 MHz, about 2 to 4 seconds after the knob stopped.
- **QSY, log, `LOG_ENABLED=0` and shutdown** worked.
- **New finding:** with SAT tracking on **NOR**, the IC-9700 moves D1/TX itself when you turn the knob. See [TX follow](#optional-d1tx-follows-the-vfo-knob).

> **Still not tested on the radio:** the TX-follow lock while transmitting, TX follow with VarAC/VARA itself, the limits of the frequency windows, and log rotation.

### V5.05 features retained

- **VFO-knob readback:** in RF/10-Hz mode, the frequency reported to VarAC is rounded to the nearest 10 Hz, so a VFO position between two steps is no longer rejected.
- **TX follow (optional, default off):** with `TX_FOLLOWS_RX_VFO=1`, D1/TX follows when D0/RX is tuned with the radio's VFO knob.
- **Log control:** the log file is rotated by size, and `LOG_ENABLED=0` turns it off.

### V5.04 RF/10-Hz CAT mode retained

The optional `VARAC_CAT_RF_10HZ=1` mode lets VarAC display and QSY at 10,489 MHz while the proxy tunes the IC-9700 at the 433 MHz RX IF and corresponding 144 MHz TX IF. Use the matching [VarAC CAT section](docs/VarAC-QO100-RF10Hz-CAT.ini) and set VarAC **Offset Hz to 0**. Its 10 Hz CAT resolution divides the 11-digit RF frequency before fitting it in Icom's five BCD bytes; the proxy restores Hz and subtracts `RX_CONVERTER_LO_HZ`.

The setting defaults to `0` for V5.03-compatible 1 Hz IF control. The new mode rejects malformed or out-of-window RF CAT commands instead of forwarding them to the IC-9700. Offline tests cover conversion, readback and safety bounds.

**Field-test update (2026-09-28):** Lutz confirmed RF/10-Hz QSY on VarAC 15.0.18 / IC-9700 1.50 after selecting the saved 10,489.595 MHz QO-100 frequency once at VarAC startup. With readback OFF, the log records a valid absolute `25 00` write, then a one-slot-up write; the proxy set D0/RX to 433.597550 MHz and D1/TX to 144.097550 MHz, each acknowledged by the radio. Screenshots show 10,489.595 MHz initially and 10,489.597550 MHz after QSY. The operator also reports that enabling **Load last frequency** avoids the manual startup selection and that periodic readback works with dropdown/slot QSY once VarAC has a starting frequency. Turning the radio VFO knob then stopped VarAC frequency readback. The proxy now rounds the displayed frequency to the nearest 10 Hz instead of rejecting a VFO position between 10 Hz steps, the suspected cause. On 2026-12-31 this worked on an IC-9700 with a test client; confirmation with VarAC itself is pending. See [issue #2](https://github.com/HB0TR/VarAC-QSY-CAT-Proxy-for-IC-9700/issues/2).

### V5.03 CAT compatibility and shutdown retained

V5.03 is a compatibility and lifecycle release based on field feedback from a Windows 10 / VarAC 15.0.18 / IC-9700 1.50 station.

### CAT/QSY compatibility

The proxy now logs every incoming VarAC CAT frame and recognizes these Icom frequency-set forms:

- `25 00 + 5-byte BCD`
- `25 01 + 5-byte BCD`
- classic `05 + 5-byte BCD`
- CI-V send-frequency `00 + 5-byte BCD`

Recognized frequency changes inside the configured 433 MHz RX window are converted into the tested native SAT sequence that sets D0/RX and D1/TX together. Unknown CAT frames are logged before passthrough, making future VarAC rig-definition differences visible in `QSY-CAT_Proxy.log`.

Frequency readback supports `03` plus `25 00` / `25 01` query forms. In the new RF/10-Hz mode it reports the QO-100 RF in 10 Hz units; in the legacy mode it reports the SAT D0/RX IF in 1 Hz units.

### VarAC-coupled shutdown

V5.03 is intentionally hard-wired to exit after VarAC closes the CAT connection. There is no INI switch for this behavior.

On CAT disconnect the proxy:

1. closes the VarAC CAT socket;
2. sends a fail-safe native SAT `PTT OFF` (`1C 00 00`);
3. stops the proxy loop;
4. closes CAT/PTT listeners and the IC-9700 serial port;
5. allows the launcher window to close normally.

The batch launcher pauses only after an error; a normal VarAC-triggered shutdown closes without waiting for a keypress.

### Existing V5.02 SAT initialization retained

Before changing mode or frequency, the proxy still probes SAT D0/D1. If D0 is 2 m and D1 is 70 cm, it exchanges MAIN/SUB once with `07 B0`, reads both sides again, and continues only when D0 is the 70 cm RX side and D1 is the 2 m TX side.

## Data flow

```text
VarAC QO-100 downlink frequency
        |
        | RF / 10 Hz in five CAT BCD bytes
        v
QO-100 RF/10-Hz CAT units
        |
        v
+------------------------------------------------+
| VarAC QSY-CAT Proxy V6.00                      |
|                                                |
| CAT/QSY: TCP 127.0.0.1:9701                   |
| PTT:     Hamlib-compatible TCP 127.0.0.1:4532 |
|                                                |
| SAT D0 / RX = RF - converter LO (433 MHz IF)   |
| SAT D1 / TX = D0 - 289.500 MHz                 |
| PTT = native CI-V 1C 00 01 / 1C 00 00         |
+------------------------------------------------+
        |
        v
COM5 / 115200 / CI-V A2h
        |
        v
Icom IC-9700 in SATELLITE mode
        |
        +--> D0: 433 MHz downlink receive
        |
        +--> D1: 144 MHz uplink transmit
             while D0 remains active
```

## Tested full-duplex behavior

The native SAT full-duplex design used by V5.03 was validated on the HBØTR IC-9700 station with these behaviors:

- `16 5A 01` enables native SATELLITE mode.
- `07 D0` addresses the 433 MHz downlink/RX SAT side.
- `07 D1` addresses the 144 MHz uplink/TX SAT side.
- V5.03 probes D0/D1 before initialization and uses `07 B0` only when the two SAT bands are reversed.
- Both SAT sides can be set to USB-D with:
  - `06 01 01` — USB
  - `1A 06 01 02` — DATA ON / filter 2
- CI-V command `05` sets the D0 and D1 frequencies independently.
- PTT uses only `1C 00 01` / `1C 00 00`.
- During TX on 144 MHz, the 433 MHz downlink remained active and the own QO-100 downlink was audible.

## Requirements

- Windows 10 or Windows 11
- VarAC with VARA SAT
- Icom IC-9700 connected by USB and visible as a Windows COM port
- IC-9700 CI-V address `A2h`
- USB CI-V at 115200 baud
- QO-100 converter chain using approximately 433 MHz RX IF and 144 MHz TX IF
- Local TCP port `9701` for CAT/QSY
- Local TCP port `4532` for Hamlib-compatible PTT

No virtual COM-port pair is required.

## Quick start

The easiest way is the window: download the ZIP of the latest version from the page [Releases](https://github.com/HB0TR/VarAC-QSY-CAT-Proxy-for-IC-9700/releases/latest), unpack it completely and start `Start_Proxy_GUI.bat`. The page **Guide** leads you through the setup. Without the window, proceed like this:

1. Download the same ZIP and unpack it.
2. Set `RADIO_PORT` in `proxy_config.ini` if the IC-9700 is not on `COM5` ([find the port](#finding-the-right-com-port)).
3. Review the converter values and `QO100_DL_RF_HZ` in `proxy_config.ini`.
4. Start `Start_VarAC_QSY-CAT_Proxy.bat`.
5. The proxy opens the radio, enables SATELLITE mode if needed, probes the D0/D1 band assignment, exchanges MAIN/SUB with `07 B0` if the 2 m / 70 cm sides are reversed, initializes both SAT sides to USB-D, optionally applies the configured startup frequencies, and verifies the resulting state.
6. Only after successful initialization are CAT port `9701` and PTT port `4532` opened.
7. Start VarAC / VARA SAT.
8. For 10 GHz RF display and QSY, configure the matching RF/10-Hz CAT section and proxy option below before enabling VarAC frequency readback.
9. For the first transmit test, use minimum safe drive power and verify the complete converter chain.

When VarAC later closes its CAT connection, V6.00 shuts itself down automatically.

## Graphical interface

`Start_Proxy_GUI.bat` opens a window for the proxy. Nothing has to be installed: it uses Windows PowerShell 5.1, which the proxy needs anyway. The window is in English and German.

<img src="docs/images/gui-operation.png" alt="Window of the proxy with frequencies, connections and recent events" width="80%">

*Automatic test with a simulated radio, therefore with other network ports.*

- **Operation:** starts and stops the proxy, starts VarAC while it is not running, and shows the frequencies, the connections to the radio and VarAC, and whether the radio is transmitting. The proxy reads RX about once per second while not transmitting. If you turn RX on the radio, the radio may move TX itself (SAT tracking). Once RX has stayed the same for two seconds, the proxy reads TX once. For that it briefly selects the TX side, which is visible on the radio's display. If TX cannot be read, the window asks you to read it on the radio. The proxy's range check before transmitting uses the value it has read. This was tested on an IC-9700, also with VarAC connected.
- **Start check:** checks Windows PowerShell, the settings, the COM port, the network ports, the frequencies, the rig definition in VarAC, the settings in VarAC and the start order. VarAC's files are only read for the check of the settings. You get a note if VarAC still starts another proxy, or if address, port, rig or offset do not fit. Where possible, a button fixes the problem. It does not open the COM port. The proxy reads **USB SEND** from the radio itself when it starts.
- **Settings:** all options of `proxy_config.ini`: radio, frequencies, behavior, log file, connection to VarAC and allowed frequency range. The Lightning address for voluntary donations is at the very bottom, also as a QR code. A link at the bottom left of the window leads to this project page. Wrong entries are refused. If you like, the program also starts VarAC automatically as soon as the radio is ready. For that you choose VarAC.exe or a shortcut. Comments in the file stay as they are.
- **Log:** the messages of the proxy with a filter, a button for the program folder and a package for a bug report. The package is only saved, not sent.
- **Guide:** how to use the program step by step, from the setup to help with problems. It needs no internet.

**Desktop:** **Create desktop shortcut** in the settings puts a shortcut to `Start_Proxy_GUI.bat` on the desktop, also if OneDrive manages it. If there is one already, it is renewed. It still fits after an update. If you move the program folder, create it again.

**SAT tracking:** if TX did not move along when you turned the knob, a note below the frequencies asks you to set the tracking on the radio to **NOR**. It cannot be read or set remotely, Icom's CI-V Reference Guide (October 2019 edition) has no command for it. With `TX_FOLLOWS_RX_VFO=1` the note does not appear, because the proxy then corrects TX itself. The note has been tested only automatically.

**At the top right:** the button **DE** or **EN** changes the language. **Minimize** puts the window into the taskbar, the proxy keeps running.

**Stopping:** before the proxy ends, it switches the transmitter off (`1C 00 00`) and waits for the confirmation. This also happens when you close the window. It asks first only if VarAC is connected. If VarAC closes its CAT connection, the proxy still ends by itself; the window stays open.

**Updates:** at the start, the window asks GitHub for a newer version, which you can switch off. It installs one only after a click. If the proxy is running, it first switches the transmitter off and stops. If VarAC is still connected, the window asks before that. The download is compared with the published checksum, the previous files are saved in `_OLD`, and `proxy_config.ini` stays unchanged. Before replacing anything, the program checks that the new version starts on your computer. The new version then starts by itself. The entry in VarAC still fits, because the folder stays the same. An open window asks again every twelve hours.

You can still use `Start_VarAC_QSY-CAT_Proxy.bat` without the window.

> **Tested on 2027-01-01 on an IC-9700 with VarAC 17.1.9 and VARA SAT 4.4.5 (IF/1-Hz mode, `VARAC_CAT_RF_10HZ=0`):** start check, starting VarAC with the button and automatically, 25 frequency changes from VarAC, 4 transmissions, RX and TX display while turning the VFO, and the end of the proxy when VarAC closes. Not tested yet: the window with the 10 GHz mode and with `TX_FOLLOWS_RX_VFO=1`. The update from the window from V5.08-beta to V5.08-beta2 worked with the real release on 2027-01-02. Added later and tested only automatically: the start from VarAC's Application Launcher and **Enter in VarAC**. Make your first test without transmitting.

## VarAC configuration

### Application Launcher

Use **VARA SAT** as the modem application.

With the window there are two ways. You can also set up both, nothing starts twice:

1. **The window starts VarAC:** with the button **Start VarAC** or automatically (settings).
2. **VarAC starts the window:** enter the file `Start_Proxy_GUI_from_VarAC.bat` with its full path in the Application Launcher. You can copy the path in the settings of the window. Set **Wait time** to 5 seconds and tick **Enable** and, at the top, **Enable applications launcher**. Leave **Restart if active** clear. The window opens and the proxy starts without a click. If it is open already, only the proxy starts there.

   The program can also make the entry for you: the button **Enter in VarAC** first shows what changes in which file. It writes only after **Yes, enter it**, only while VarAC is closed, and with a backup of each changed file beside it. An older proxy is replaced, other entries stay. With **Open in the editor** you do it by hand.

An older proxy must no longer be listed in the Application Launcher. The picture shows operation without the window.

<a href="docs/images/application-launcher.jpg"><img src="docs/images/application-launcher.jpg" alt="VarAC Application Launcher configuration" width="100%"></a>

### Frequency control: QO-100 RF/10-Hz mode (recommended for 10 GHz display)

1. Append the section in [`docs/VarAC-QO100-RF10Hz-CAT.ini`](docs/VarAC-QO100-RF10Hz-CAT.ini) to the **installed** VarAC `VarAC_cat_commands.ini`. Keep its existing rig sections.
2. In `proxy_config.ini`, set `VARAC_CAT_RF_10HZ=1` and keep `RX_CONVERTER_LO_HZ=10056000000` for this converter.
3. In VarAC, select the new rig name and these settings:

```text
Frequency control: CAT
Rig:               IC-9700 QO-100 Proxy RF 10Hz
CAT connection:    TCP
Host:              127.0.0.1
Port:              9701
Mode:              USB-D
Offset Hz:         0
Load last frequency: ON, or choose the QO-100 preset once after VarAC starts
Read frequency:    ON every 2 seconds for normal use; VFO knob confirmed with a test client
```

Enter/display the **RF** downlink frequency, for example 10,489.595 MHz. The new VarAC CAT section uses `SetFreqVfoA_hz_res=10` and `ReadFreqVfoA_Result_hz_res=10`: both directions carry 10 Hz units inside the ten-digit Icom BCD payload. The proxy performs the frequency translation:

```text
VarAC RF 10,489.595 MHz / 10 Hz = 1,048,959,500 CAT units
Proxy RX IF = 10,489.595 MHz - 10,056.000 MHz = 433.595 MHz
Proxy TX IF = 433.595 MHz - 289.500 MHz = 144.095 MHz
```

Do not enter `-10056000000` in VarAC Offset Hz for this mode. VarAC's help warns against simultaneous offset and frequency readback, and field logs showed invalid BCD QSY bytes with the legacy 10-digit/1-Hz CAT definition. The proxy's `RX_CONVERTER_LO_HZ` handles the converter LO. `QO100_DL_RF_HZ` independently defines the startup frequency before VarAC connects.

The 10 GHz display needs **both** parts: `VARAC_CAT_RF_10HZ=1` in `proxy_config.ini` and the matching section in `VarAC_cat_commands.ini`, selected as the rig. Lutz confirmed this combination with V5.06.

### Unattended auto QSY

VarAC accepts a QSY invitation without your intervention only if auto QSY is allowed in VarAC and the target frequency lies in a range listed in `VarAC_auto_qsy_allowed_frequencies.conf`. Otherwise VarAC rejects the invitation or no countdown appears. The proxy is not involved in this check.

Each frequency must be written in full down to Hz, with a dot after every three digits:

| Entry | Result |
|---|---|
| `10.489.540.000` | correct: 10,489.540 MHz |
| `10.489.540` | wrong: the last three digits are missing |

With these ranges, unattended operation worked at Lutz's station (RF/10-Hz mode):

```text
10.489.540.000-10.489.740.000
10.489.760.000-10.489.845.000
10.489.875.000-10.489.985.000
```

They leave out the beacons and the segment around the emergency frequency. They are an example, not a band plan: check them against the current [AMSAT-DL guidelines](https://amsat-dl.org/en/p4-a-nb-transponder-bandplan-and-operating-guidelines) and your licence. The values are dial frequencies, and according to the comment in the file VARA occupies another 1.75 kHz above them. A dial frequency at the upper end of a range therefore reaches beyond it, so end your ranges lower if needed.

Unattended operation means that the station transmits without you. Check first that QSY, TX frequency and PTT work correctly while you are present.

### Legacy V5.03-compatible IF/1-Hz mode

With `VARAC_CAT_RF_10HZ=0`, keep the original `Icom IC-9700` VarAC CAT section. It carries 433 MHz IF in 1 Hz units. This mode does **not** translate RF in the CAT path; VarAC must issue an actual IF frequency. The legacy VarAC Offset Hz setting at 10 GHz was not validated for reliable Slot-QSY and should not be used as a substitute for the RF/10-Hz section.

### PTT control

```text
PTT configuration: Hamlib
Host:              localhost
Port:              4532
```

The proxy accepts the Hamlib-style `T 1` / `T 0` PTT commands.

<a href="docs/images/varac-rig-control.jpg"><img src="docs/images/varac-rig-control.jpg" alt="VarAC RIG Control configuration for the IC-9700 proxy" width="100%"></a>

## IC-9700 operation in V6.00

V6.00 is designed for **native SATELLITE mode**.

```text
SATELLITE mode:        ON
D0 / Downlink / RX:    433 MHz IF, USB-D
D1 / Uplink / TX:      144 MHz IF, USB-D
CI-V address:          A2h
USB CI-V baud rate:    115200
```

The proxy initializes SATELLITE mode and USB-D automatically. It opens the serial port with:

```text
Data:      8N1
Handshake: none
DTR, RTS:  LOW, and HIGH after USB SEND has been checked
```

> **USB SEND:** the IC-9700 can use DTR or RTS of a USB port to key the transmitter. The proxy therefore opens its port with both lines LOW and reads **USB SEND** by CI-V (`1A 05 01 20`). If it is set to USB (A), the port of the proxy, the proxy stops and tells you to change it. If the radio does not report the setting, both lines stay LOW. OFF is the safest choice; the proxy keys the radio by CI-V and does not need USB SEND. Whether the Windows driver moves the lines briefly while opening a port has not been measured, so set USB SEND to OFF if you do not need it. This check has run only against a simulated radio so far.

### Finding the right COM port

Over USB, the IC-9700 appears in Windows as two COM ports. The proxy needs the CI-V port, normally USB (A). In Device Manager, open the properties of each port and look at **Details > Device instance path**: the path of USB (A) ends in `_A`. Enter that COM number as `RADIO_PORT`.

## Proxy configuration

Default `proxy_config.ini`:

```ini
LISTEN_HOST=127.0.0.1
LISTEN_PORT=9701

HAMLIB_HOST=127.0.0.1
HAMLIB_PORT=4532

RADIO_PORT=COM5
BAUD=115200
CIV_ADDRESS=A2

RX_TX_DELTA_HZ=289500000

STARTUP_SET_FREQUENCIES=1
QO100_DL_RF_HZ=10489595000
RX_CONVERTER_LO_HZ=10056000000
VARAC_CAT_RF_10HZ=0
TX_FOLLOWS_RX_VFO=0

RX_IF_MIN_HZ=433000000
RX_IF_MAX_HZ=434000000
TX_IF_MIN_HZ=144000000
TX_IF_MAX_HZ=146000000

IGNORE_VARAC_MODE_COMMANDS=1
LOG_ENABLED=1
LOG_FILE=QSY-CAT_Proxy.log
LOG_MAX_SIZE_MB=10
LOG_BACKUP_COUNT=5
```

### Startup frequency calculation

When:

```ini
STARTUP_SET_FREQUENCIES=1
```

the proxy calculates:

```text
D0/RX IF = QO100_DL_RF_HZ - RX_CONVERTER_LO_HZ
D1/TX IF = D0/RX IF - RX_TX_DELTA_HZ
```

With the defaults:

```text
QO100_DL_RF_HZ      = 10,489.595 MHz
RX_CONVERTER_LO_HZ  = 10,056.000 MHz
D0/RX IF             =    433.595 MHz
RX_TX_DELTA_HZ       =    289.500 MHz
D1/TX IF             =    144.095 MHz
```

The RF value is stored as **integer Hz** (`10489595000`) to avoid decimal-separator ambiguity.

Set:

```ini
STARTUP_SET_FREQUENCIES=0
```

to retain the IC-9700's existing SAT frequencies at startup. Safety-window and USB-D checks still apply.

The helper `tools/Test_QO100_Startup_Frequency_Config_HB0TR.ps1` validates the INI calculation without opening the COM port or changing the radio.

## QSY sequence

For each valid VarAC QSY mapped to the configured 433 MHz RX window, V6.00 performs:

```text
07 D0       select SAT D0/RX
05 ...      set requested RX IF
07 D1       select SAT D1/TX
05 ...      set RX IF - 289.500 MHz
07 D0       return selection to D0/RX
```

The D0 and D1 frequency writes were tested independently in SATELLITE mode; setting one side did not move the other side.

### Optional: D1/TX follows the VFO knob

By default, only startup and a VarAC QSY set D1/TX. What happens when you turn the IC-9700 VFO knob depends on the radio's SAT tracking (**NOR/REV** on the display):

- **NOR:** the radio moves D1/TX together with D0/RX. You normally do not need this option.
- **REV:** the radio moves D1/TX in the opposite direction, so the uplink no longer matches.

If tracking is not on NOR, let the proxy correct D1/TX with:

```ini
TX_FOLLOWS_RX_VFO=1
```

- The proxy reads the VFO itself about once per second while VarAC CAT is connected and no PTT from VarAC is active. VarAC **Read frequency** may be ON or OFF; you need it only for the display in VarAC.
- At startup the log must show `TX FOLLOW: ON`. If it shows `OFF`, the option is missing from the `proxy_config.ini` in the proxy folder or has a different value.
- D1/TX moves after two identical readings, so about 1 to 3 seconds after you stop turning. **Wait for the `TX FOLLOW: SAT D0/RX ...` log line before transmitting**; until then D1/TX is still on the old frequency.
- Nothing is written if D1/TX already matches, if either frequency is outside its safety window, or if the radio reports that it is transmitting or does not answer the TX-state query (`1C 00`).
- If you select D1/TX (SUB) at the radio, the proxy's own readback leaves the selection alone. VarAC's readback (**Read frequency** ON) always switches back to D0/RX.
- With `STARTUP_SET_FREQUENCIES=0`, a retained D1/TX that does not match `RX - RX_TX_DELTA_HZ` is also aligned.

This option was confirmed on an IC-9700 in receive only, in V5.05 and with a test client that polled the frequency. The proxy's own readback and the lock while transmitting have been tested only against a simulated radio; make the first test without transmitting.

### VarAC CAT commands accepted by V6.00

In legacy IF mode, V6.00 accepts the same modern and classic Icom frequency commands as V5.03. In RF/10-Hz mode, only well-formed commands mapped inside the RX safety window are accepted:

```text
25 00 <5 BCD bytes>   set VFO/frequency
25 01 <5 BCD bytes>   alternate VFO selector
05    <5 BCD bytes>   classic set-frequency
00    <5 BCD bytes>   CI-V send-frequency form
03                    read current D0/RX frequency
25 00                 read VFO/frequency
25 01                 alternate read selector
```

Every incoming CAT frame is logged with `VARAC CAT RX:`. A recognized QSY is additionally logged as `VARAC CAT SET FREQ ...` before the normal five-step SAT QSY sequence.


## PTT sequence

Native SAT full-duplex PTT is intentionally simple:

```text
PTT ON:   1C 00 01
PTT OFF:  1C 00 00
```

No `07 D0/D1` selection and no `07 B0` XCHG are used for PTT.

## USB-D initialization and VarAC mode commands

V6.00 initializes both SAT sides to USB-D using the tested classic CI-V sequence:

```text
06 01 01
1A 06 01 02
```

The proxy then verifies USB and DATA ON by readback.

Keep:

```ini
IGNORE_VARAC_MODE_COMMANDS=1
```

VarAC Icom mode command `0x26` is acknowledged locally rather than forwarded to the radio. This keeps the verified USB-D state intact and avoids relying on `0x26` in IC-9700 SATELLITE mode.

## Startup safety / fail-closed behavior

Before opening CAT/PTT listeners, V6.00 verifies:

- SATELLITE mode is ON;
- D0/D1 contain the expected 70 cm / 2 m band pair, with automatic `07 B0` correction if initially reversed;
- D0/RX is USB-D;
- D1/TX is USB-D;
- D0/RX lies inside the configured RX IF safety window;
- D1/TX lies inside the configured TX IF safety window;
- when startup frequency setting is enabled, the requested values read back exactly;
- D0/RX is checked again after D1/TX is written.

If initialization fails, CAT/PTT listeners are not started.

## Expected log output

A successful startup with the default QO-100 frequency includes lines similar to:

```text
INIT OK: SATELLITE = ON
INIT BAND MAP PROBE: D0/MAIN 433.595000 MHz | D1/SUB 144.095000 MHz
INIT BAND MAP OK: D0/MAIN is 70 cm RX and D1/SUB is 2 m TX; no exchange required.
INIT START FREQUENCIES: ON | D0/RX 433.595000 MHz | D1/TX 144.095000 MHz
INIT OK: D0/RX = USB-D
INIT OK: D0/RX = 433.595000 MHz
INIT OK: D1/TX = USB-D
INIT OK: D1/TX = 144.095000 MHz
RADIO INIT COMPLETE: SATELLITE ON | D0/RX 433.595000 MHz USB-D | D1/TX 144.095000 MHz USB-D | D0 selected.
```

A successful QSY looks similar to:

```text
SAT QSY 1/5 select D0/RX (07 D0) ... OK (FB)
SAT QSY 2/5 set D0/RX frequency (05) ... OK (FB)
SAT QSY 3/5 select D1/TX (07 D1) ... OK (FB)
SAT QSY 4/5 set D1/TX frequency (05) ... OK (FB)
SAT QSY 5/5 select D0/RX again (07 D0) ... OK (FB)
FREQ: SAT D0/RX 433.595000 MHz | SAT D1/TX 144.095000 MHz
```

A successful PTT cycle looks similar to:

```text
HAMLIB RX: T 1
PTT TX ON (1C 00 01) ... OK (FB)
PTT = TX | native SAT full-duplex active.

HAMLIB RX: T 0
PTT TX OFF (1C 00 00) ... OK (FB)
PTT = RX | D0/downlink remains the receive side.
```

## Upgrade from V5.04, V5.05 or V5.06

An existing `proxy_config.ini` keeps working. Without the new options, TX follow stays off and logging stays on with rotation at 10 MB. Copy the new options from the supplied `proxy_config.ini` if you want to change them.

## Upgrade from V5.03

V6.00 retains the V5.03 SAT band-map, full-duplex control and CAT shutdown. Existing configurations without `VARAC_CAT_RF_10HZ` continue in legacy IF/1-Hz mode. To display and QSY at 10 GHz, use the matching RF/10-Hz CAT section and set the new INI option to `1`.

Changes to be aware of:

- In RF/10-Hz mode, VarAC Offset Hz must be `0`; load a saved frequency at startup or select the QO-100 preset once. Periodic readback works for preset and slot QSY in the field report. VFO-knob readback (display rounded to 10 Hz) was confirmed on an IC-9700 with a test client, not yet with VarAC itself.
- The proxy validates RF/10-Hz writes against both IF safety windows and rejects unknown frequency forms.
- The launcher and configuration headers identify V6.00.

Users upgrading directly from V5.00 or V5.01 should also review the native SATELLITE-mode configuration described above.

## Safety

The proxy controls real radio hardware and can key the transmitter.

Before the first transmit test:

- check that USB SEND is not set to DTR or RTS of USB (A), best set it to OFF;
- reduce IC-9700 drive power to a safe level for the upconverter;
- verify the 144 MHz TX IF and converter input-power requirements;
- verify the 433 MHz downlink remains correctly mapped;
- use a dummy load or suitable test arrangement where appropriate;
- confirm PTT OFF reliably returns the transmitter to receive state;
- comply with local amateur-radio regulations and RF-safety requirements.

## Troubleshooting

See [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md).

The proxy writes `QSY-CAT_Proxy.log` next to the script. This file is intentionally ignored by Git.

### Turning the log file off

Set `LOG_ENABLED=0` to write no log file. Messages still appear in the proxy window, and existing log files are left untouched. The default is `1`. Turn the log back on before reproducing a problem you want to report.

### Log rotation

When the log reaches `LOG_MAX_SIZE_MB` (default 10), it is renamed to `QSY-CAT_Proxy.1.log` and a new log is started. Older files move up to `.2.log`, `.3.log` and so on; `LOG_BACKUP_COUNT` (default 5) old files are kept and the oldest is deleted. The defaults use about 60 MB at most, which is roughly four days of continuous 2-second frequency readback (estimated from the log line lengths).

Rotation does not filter or shorten log lines. Set `LOG_MAX_SIZE_MB=0` to turn it off. Existing `proxy_config.ini` files without these options use the defaults. If a file is locked by another program, the proxy keeps logging to the current file and tries again after one minute.

## Project files

```text
.
├── VarAC_QSY-CAT_Proxy_IC-9700_HB0TR.ps1
├── Start_VarAC_QSY-CAT_Proxy.bat
├── Start_Proxy_GUI.bat
├── Start_Proxy_GUI_from_VarAC.bat
├── proxy_config.ini
├── README.md
├── README.de.md
├── CHANGELOG.md
├── CHANGELOG.de.md
├── LICENSE
├── NOTICE
├── CITATION.cff
├── CONTRIBUTING.md
├── CONTRIBUTING.de.md
├── SECURITY.md
├── SECURITY.de.md
├── gui/
│   ├── App.ico
│   ├── Gui.ps1
│   ├── Core.ps1
│   ├── Guide.de.txt
│   ├── Guide.en.txt
│   └── Window.xaml
├── tools/
│   ├── Test_QO100_Startup_Frequency_Config_HB0TR.ps1
│   ├── Test_Cat_Rf10Hz_Offline.ps1
│   ├── Test_TxFollow_Offline.ps1
│   ├── Test_Log_Rotation_Offline.ps1
│   └── Test_Gui_Offline.ps1
├── docs/
│   ├── ARCHITECTURE.md
│   ├── ARCHITECTURE.de.md
│   ├── TROUBLESHOOTING.md
│   ├── TROUBLESHOOTING.de.md
│   ├── VarAC-QO100-RF10Hz-CAT.ini
│   ├── LICENSE-OPTIONS.md
│   ├── LICENSE-OPTIONS.de.md
│   └── images/
└── .github/
```

Files ending in `.de.md` are the German versions. If the two differ, the English version applies.

## License

MIT License. See `LICENSE`.

## Author

**HBØTR Stefan Franz**  
https://www.qrz.com/db/HB0TR

## References

- VarAC: https://www.varac-hamradio.com/
- VarAC CAT customization guide: https://www.varac-hamradio.com/post/rig-control-cat-command-file-cat-customization-guide
- Icom IC-9700 CI-V Reference Guide: https://www.icomjapan.com/support/manual/2161/
- Icom IC-9700 product page: https://www.icomjapan.com/lineup/products/IC-9700/
- Kuhne electronic: https://www.kuhne-electronic.com/

## Disclaimer

Amateur-radio operation is subject to your local regulations and station licence. You are responsible for RF safety, frequency accuracy, drive levels, occupied bandwidth, and lawful operation. This software is supplied without warranty; test it carefully with your own station before relying on it.
