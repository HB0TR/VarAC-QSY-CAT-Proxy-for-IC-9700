# Changelog

**English** | [Deutsch](CHANGELOG.de.md)

All notable changes to this project will be documented in this file.

## V6.00 - 2027-01-02

V6.00 is the finished version of the V5.08 betas and works like V5.08-beta5. The guide in the window now explains every button, every setting and every check. The sections on V5.08-beta to V5.08-beta5 list every change.

### New since V5.07
- Graphical interface in English and German, started with `Start_Proxy_GUI.bat`: start and stop, frequencies, connections, start check, settings, log and guide. Nothing has to be installed. The proxy still works without the window.
- The window can start VarAC, or VarAC can start the window.
- Updates from GitHub after a click, with a check and a backup of the previous version.
- The proxy reads USB SEND from the radio at every start and does not start if this setting could key the transmitter.
- Clean stop: the transmitter is switched off first, then the proxy ends.

### Tested
- On an IC-9700 with VarAC 17.1.9 and VARA SAT 4.4.5 (IF/1-Hz mode): window, start check, starting VarAC, 25 frequency changes, 4 transmissions, RX and TX display, end together with VarAC. This was before V5.08-beta.
- Only automatically, with a simulated radio: start from VarAC's Application Launcher, **Enter in VarAC**, protection against a second window, the note about SAT tracking.
- Not tested on the radio yet: the window with the 10 GHz mode and with `TX_FOLLOWS_RX_VFO=1`. Make the first test without transmitting.

## V5.08-beta5 - 2027-01-02

**Beta.** The proxy itself works as in V5.08-beta4.

### Added
- Link "Project on GitHub" at the bottom left of the window.

### Changed
- The text for the Lightning address asks for "VarAC-Proxy" as a note.

## V5.08-beta4 - 2027-01-02

**Beta.** The proxy itself works as in V5.08-beta3. The change in the window has so far been tested only automatically.

### Changed
- "Update now" is also shown while the proxy is running. After the click the proxy stops first, then the update runs. If VarAC is still connected, the program asks before that.

## V5.08-beta3 - 2027-01-02

**Beta.** The proxy itself works as in V5.08-beta2. Only the window has something new, so far tested only automatically.

### Added
- Page "Guide" in the window, in English and German: setup, VarAC, operation, all pages of the program, updates and help with problems.
- Note in the window if TX did not move along when the knob was turned: set SAT tracking on the radio to NOR.
- Button "Create desktop shortcut" in the settings. The program now has its own icon.
- The Lightning address in the settings is also shown as a QR code. A small link at the bottom right of the window leads there.

### Tested
- The update from the window from V5.08-beta to V5.08-beta2 worked with the real release on 2027-01-02.

## V5.08-beta2 - 2027-01-02

**Beta.** The functions are the same as in V5.08-beta, only the version number is new. This version serves to test the update from the window with a real release. The section on V5.08-beta says what was tested on the IC-9700 and what only automatically.

## V5.08-beta - 2027-01-02

**Beta.** Tested on an IC-9700 with VarAC 17.1.9 and VARA SAT 4.4.5 (IF/1-Hz mode): window, start check, starting VarAC by button and automatically, 25 frequency changes, 4 transmissions, RX and TX display, end together with VarAC.

**Tested only automatically, with a simulated radio and copies of VarAC's files:** start from VarAC's Application Launcher, protection against a second window, **Enter in VarAC**, and the update with restart. **Not tested on the radio yet:** the window with the 10 GHz mode and with `TX_FOLLOWS_RX_VFO=1`. Make the first test without transmitting.

### Added
- Graphical interface in Windows PowerShell, started with `Start_Proxy_GUI.bat`, in English and German: start and stop, frequencies, connections, start check, settings, log and updates from GitHub after a click. Nothing has to be installed. Tested on an IC-9700 with VarAC 17.1.9 in IF/1-Hz mode, also while transmitting.
- The window can start VarAC as soon as the proxy is running and the radio is ready: with a button or automatically. The automatic start is off by default.
- The other way round, VarAC can open the window through its Application Launcher (`Start_Proxy_GUI_from_VarAC.bat`). The proxy then starts without a click. If the window is open already, no second one opens. The path is in the settings for copying, or the program enters it in VarAC after asking, with a backup.
- Updates: the new version is loaded as a trial before anything is replaced. There are also "View on GitHub", "Later" and a new search every twelve hours.
- Lightning address for voluntary donations at the bottom of the settings.
- The start check reads the settings of VarAC without changing them. It reports if VarAC still starts another proxy, or if address, port, rig or offset do not fit. The same note appears when the proxy or VarAC is started from the window.
- The proxy can be asked to stop from outside. It then sends PTT OFF, up to three times until the radio confirms it, and ends.
- The proxy reads USB SEND from the radio at every start, with DTR and RTS LOW. It does not start if USB SEND is set to USB (A), because DTR or RTS could then key the transmitter.
- With `-StatusLines`, so also in the window, the proxy reads RX about once per second, and TX once after RX was turned, also without VarAC but never while transmitting.
- `-StatusLines` prints machine-readable `@STATUS` lines to the console, never to the log file.
- Offline test of the real window and the real proxy script with a simulated radio.

### Fixed
- If the program reading the proxy's output disappears, a failing console message can no longer prevent the command after it, for example PTT OFF.

## V5.07 - 2027-01-01

**Tested only offline.** The new readback has run against a simulated radio, not on an IC-9700. Make the first test without transmitting. Reports are welcome in [issue #2](https://github.com/HB0TR/VarAC-QSY-CAT-Proxy-for-IC-9700/issues/2).

### Changed
- `TX_FOLLOWS_RX_VFO=1` no longer depends on VarAC's **Read frequency**. The proxy reads the selected side itself about once per second while VarAC CAT is connected. It does not do so while PTT from VarAC is active or directly after a VarAC CAT command. The existing checks (two identical readings, both safety windows, TX state, return to D0/RX) are unchanged, and the two readings must now be at least 0.8 seconds apart.
- The log and the proxy window show whether TX follow is ON or OFF. An invalid `TX_FOLLOWS_RX_VFO` value produces a warning and counts as `0`.

### Added
- Documentation of VarAC's `VarAC_auto_qsy_allowed_frequencies.conf` for unattended auto QSY, including the required frequency format. Reported by Lutz.
- Offline tests for the proxy's own readback.

### Fixed
- `tools/Test_QO100_Startup_Frequency_Config_HB0TR.ps1` looked for `proxy_config.ini` in the `tools` folder and stopped with an error.

### Background
- Lutz reported that TX follow did not work at his station with V5.06. The dependency on VarAC's readback is a possible cause; no log has confirmed it yet. He confirmed the RF/10-Hz display with `VARAC_CAT_RF_10HZ=1` and the matching CAT section, and unattended auto QSY after correcting the frequency format.

## V5.06 - 2026-12-31

The CAT and radio logic is unchanged from V5.05. This release documents a test of V5.05 on a real IC-9700 and adds German documentation.

### Tested on an IC-9700 (receive only, with a test client in place of VarAC)
- VFO-knob readback follows the knob and rounds to 10 Hz (433.596077 MHz was reported as 433.596080 MHz), without an `FA` answer.
- `TX_FOLLOWS_RX_VFO=1` with SAT tracking on REV set D1/TX to 144.097000 MHz for D0/RX 433.597000 MHz, about 2 to 4 seconds after the knob stopped.
- QSY, logging, `LOG_ENABLED=0` and shutdown work.

### Not tested on the radio
- The TX-follow lock while transmitting, operation with VarAC/VARA itself, the limits of the frequency windows, and log rotation. Make the first test without transmitting. Reports are welcome in [issue #2](https://github.com/HB0TR/VarAC-QSY-CAT-Proxy-for-IC-9700/issues/2).

### Added
- German versions of the README, guides and changelog, with a language switch at the top of each page. The issue forms and the pull request template are bilingual.
- The release package contains both languages, and the release notes include a German part.
- Safety note: USB SEND on the IC-9700 must not be set to DTR or RTS of the proxy's COM port, because the radio could then transmit as soon as the proxy starts.
- How to find the CI-V COM port in Windows.

### Fixed
- The documentation said that the VFO knob moves D0/RX alone. With SAT tracking on NOR, the IC-9700 moves D1/TX itself; `TX_FOLLOWS_RX_VFO=1` is mainly useful when tracking is not on NOR.

## V5.05 - 2026-12-31

**Tested only offline at the time of release** (radio test: see V5.06). The VFO-knob changes in this release (readback rounding and `TX_FOLLOWS_RX_VFO`) had passed only offline tests without an IC-9700. Make the first test without transmitting. Reports are welcome in [issue #2](https://github.com/HB0TR/VarAC-QSY-CAT-Proxy-for-IC-9700/issues/2).

### Added
- Opt-in `TX_FOLLOWS_RX_VFO=1`: when D0/RX is tuned with the IC-9700 VFO knob, D1/TX follows at `RX - RX_TX_DELTA_HZ`. It is driven by VarAC frequency readback, waits for two identical readings, checks both safety windows and the radio's TX state, and returns to D0/RX. The default `0` keeps the existing behavior.
- Offline tests for TX follow with a simulated radio. Validation on a real IC-9700 is pending.
- `LOG_ENABLED` (default 1): `0` writes no log file; messages still appear in the proxy window. Suggested by Lutz.
- Size-based log rotation: `LOG_MAX_SIZE_MB` (default 10, `0` = off) and `LOG_BACKUP_COUNT` (default 5). Log content is unchanged, and a failed rotation never stops the proxy.
- Offline log rotation test in GitHub Actions.

### Fixed
- RF/10-Hz readback rounds the reported frequency to the nearest 10 Hz instead of answering `FA` when the IC-9700 VFO is between 10 Hz steps. This is the suspected cause of VarAC losing the frequency after the VFO knob is turned (issue #2); a test on the radio is pending. Safety windows and set commands are unchanged.

### Upgrade
- An existing `proxy_config.ini` keeps working. Without the new options, TX follow stays off and logging stays on with rotation at 10 MB.

## V5.04 - 2026-09-27

### Added
- Opt-in QO-100 RF/10-Hz CAT transport (`VARAC_CAT_RF_10HZ=1`) with a matching VarAC rig section. VarAC divides the 10.489 GHz RF by 10 to fit five BCD bytes; the proxy converts back to Hz, subtracts the RX converter LO, and applies its established D0/RX and D1/TX safety windows.
- RF/10-Hz readback translates the 433 MHz IF back to the 10 GHz RF in 10 Hz units. The original IF/1-Hz behavior is the default when the new option is unset.
- Offline conversion and safety checks in GitHub Actions, in addition to PowerShell parsing and embedded C# compilation.

### Safety and compatibility
- Malformed, unsupported, out-of-window and nonrepresentable frequency requests in RF/10-Hz mode are rejected rather than forwarded to the radio.
- The legacy V5.03 CAT mode remains available unchanged.
- Field logs from VarAC 15.0.18 / IC-9700 1.50 confirmed SAT ON, D0/RX and D1/TX initialization, and correct IF readback, but showed invalid BCD for QSY with the stock 1-Hz/10-digit CAT definition and a large VarAC offset. Live validation of the new RF/10-Hz VarAC rig section is pending.

## V5.03 - 2026-09-24

### Added
- Full logging of every incoming VarAC CAT frame with `VARAC CAT RX:`.
- Broader Icom frequency-set compatibility: `25 00`, `25 01`, classic `05`, and CI-V send-frequency `00`.
- Frequency readback compatibility for `03`, `25 00`, and `25 01`.
- Fail-safe `PTT OFF` during VarAC-triggered proxy shutdown.

### Changed
- Proxy lifecycle is now hard-wired to VarAC CAT: after VarAC has connected once, closing that CAT connection stops the proxy instead of leaving it waiting for reconnection.
- The launcher exits normally after a clean VarAC-triggered shutdown and pauses only on an error.
- README now recommends VarAC CAT frequency readback ON so the current D0/RX frequency is displayed.

### Fixed
- Corrected stale V5.01 labels in the Windows batch launcher and default `proxy_config.ini`.
- Corrected stale V5.01 wording in the V5.02 documentation.
- Added explicit logging for previously silent/unhandled CAT frames, addressing the diagnostic gap seen in field testing with VarAC 15.0.18.

### Field-feedback basis
- A Windows 10 / VarAC 15.0.18 / IC-9700 firmware 1.50 report confirmed that V5.02 radio initialization and PTT worked while frequency display/QSY behavior required improved CAT compatibility and diagnostics.

## V5.02 - 2026-09-20

### Added
- Automatic SAT D0/D1 band-map probe before any startup mode or frequency writes.
- Automatic CI-V `07 B0` MAIN/SUB exchange when startup detects D0 on 2 m and D1 on 70 cm.
- Post-exchange D0/D1 frequency readback and verification before initialization continues.
- Reproducible GitHub release workflow that builds the Windows ZIP and `SHA256SUMS.txt` from the tagged source.

### Changed
- Startup no longer assumes that native SATELLITE mode always enters with 70 cm on D0 and 2 m on D1.
- Fail-closed initialization now rejects an unrecognized SAT band pair before USB-D or startup frequencies are written.
- The V5.01 native SATELLITE/full-duplex QSY and PTT model remains unchanged after the band mapping has been normalized.

### Station validation
- Confirmed on the HBØTR IC-9700 with the previously failing startup state D0/MAIN = 144 MHz and D1/SUB = 433 MHz.
- V5.02 detected the reversed assignment, exchanged MAIN/SUB with `07 B0`, verified D0 = 70 cm / D1 = 2 m, and then completed the normal USB-D and 433.595 / 144.095 MHz startup sequence.
- CAT/QSY and native SAT full-duplex PTT remained operational after the corrected initialization.

## V5.01 - 2026-08-16

### Changed
- Reworked the IC-9700 control model around native **SATELLITE mode** instead of the V5.00 normal-VFO layout.
- Native SAT mapping is now `D0 = downlink/RX` and `D1 = uplink/TX`.
- PTT now uses native SAT full-duplex CI-V only: `1C 00 01` / `1C 00 00`.
- Removed the V5.00 PTT-side switching requirement; no XCHG is used.
- Startup now initializes and verifies USB-D on both SAT sides.
- QSY sets D0/RX and D1/TX independently with CI-V command `05`.
- VarAC `0x26` mode commands remain intercepted by default.

### Added
- Automatic SATELLITE ON initialization with readback.
- Fail-closed startup checks before CAT/PTT listeners open.
- Optional defined QO-100 startup frequency:
  - `STARTUP_SET_FREQUENCIES=1`
  - `QO100_DL_RF_HZ=10489595000`
  - `RX_CONVERTER_LO_HZ=10056000000`
- Automatic derivation:
  - `D0/RX IF = QO100_DL_RF_HZ - RX_CONVERTER_LO_HZ`
  - `D1/TX IF = D0/RX IF - RX_TX_DELTA_HZ`
- Exact startup frequency readback and safety-window checks.
- Non-radio helper script for validating the QO-100 startup-frequency calculation.

### Station validation
- Native SAT full-duplex PTT was confirmed with TX on the 144 MHz uplink IF while the 433 MHz downlink remained active.
- The own QO-100 downlink remained audible during TX.
- USB-D was confirmed on both D0 and D1 using `06 01 01` plus `1A 06 01 02`.
- Independent D0/D1 frequency writes and readback were confirmed at 433.595 MHz / 144.095 MHz.

## V5.00 - 2026-08-16

### Added
- Coordinated QSY for the IC-9700 QO-100 IF arrangement used by HBØTR.
- VarAC CAT/QSY endpoint on TCP `127.0.0.1:9701`.
- Separate Hamlib-compatible PTT endpoint on TCP `127.0.0.1:4532`.
- CI-V selection of MAIN for 433 MHz RX and SUB for 144 MHz TX.
- Fixed 289.500 MHz RX/TX IF delta mapping.
- Frequency readback from RX/MAIN.
- Safety windows for RX and TX IF ranges.
- Optional interception of VarAC mode command `0x26`.
- Author identification: HBØTR Stefan Franz.
- IC-9700 operating requirement: normal VFO mode with SATELLITE mode OFF.
