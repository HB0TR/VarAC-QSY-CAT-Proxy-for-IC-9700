# Graphical interface for the VarAC QSY-CAT Proxy for IC-9700 by HBØTR
# Copyright (c) 2026-2027 Stefan Franz, HBØTR
# SPDX-License-Identifier: MIT
#
# The proxy stays a separate process. This window starts it, reads its output and
# asks it to stop, so the radio control itself is the same as without the window.

param(
    [string]$Root = (Split-Path -Parent $PSScriptRoot),
    [switch]$FromVarAC,   # started by the applications launcher of VarAC
    [switch]$NoShow   # only defines everything, for the automatic tests
)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'Core.ps1')
$script:CallName = 'Local\VarAC_QSY-CAT_Proxy_GUI_Call'
if ($FromVarAC) {
    # A window that is already open starts the proxy itself, no second window.
    try { $call = [Threading.EventWaitHandle]::OpenExisting($script:CallName); [void]$call.Set(); exit 0 } catch [Threading.WaitHandleCannotBeOpenedException] { }
}
Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase, System.Windows.Forms

if (-not ('QsyCatGui.ProxyHost' -as [type])) {
    Add-Type -Language CSharp -TypeDefinition @'
using System;
using System.Collections.Concurrent;
using System.Diagnostics;

namespace QsyCatGui
{
    // Runs the proxy without a window. Output arrives on other threads, the window fetches it with a timer.
    public sealed class ProxyHost
    {
        private Process process;
        private readonly ConcurrentQueue<string> lines = new ConcurrentQueue<string>();
        public bool Running { get { return process != null && !process.HasExited; } }
        public int ExitCode { get { return process.ExitCode; } }

        public void Start(string file, string arguments, string folder)
        {
            string old; while (lines.TryDequeue(out old)) { }
            ProcessStartInfo info = new ProcessStartInfo(file, arguments);
            info.WorkingDirectory = folder; info.UseShellExecute = false; info.CreateNoWindow = true;
            info.RedirectStandardOutput = true; info.RedirectStandardError = true;
            process = new Process(); process.StartInfo = info;
            process.OutputDataReceived += delegate(object s, DataReceivedEventArgs e) { if (e.Data != null) lines.Enqueue(e.Data); };
            process.ErrorDataReceived += delegate(object s, DataReceivedEventArgs e) { if (!String.IsNullOrEmpty(e.Data)) lines.Enqueue("STDERR " + e.Data); };
            process.Start(); process.BeginOutputReadLine(); process.BeginErrorReadLine();
        }
        public string Next() { string line; return lines.TryDequeue(out line) ? line : null; }
        public void WaitForOutput() { process.WaitForExit(); } // after the exit: also waits for the last lines
        public void Kill() { process.Kill(); }
    }

    public sealed class Row
    {
        public string Id { get; set; } public string Time { get; set; } public string Name { get; set; } public string Text { get; set; }
        public string Label { get; set; } public string Color { get; set; } public string Category { get; set; } public string Action { get; set; }
        public string ActionVisibility { get { return String.IsNullOrEmpty(Action) ? "Collapsed" : "Visible"; } }
    }

    public sealed class RowFilter
    {
        public string Category = "All";
        public Predicate<object> Match { get { return delegate(object o) { return Category == "All" || ((Row)o).Category == Category; }; } }
    }
}
'@
}

# ---- Texts ------------------------------------------------------------------

$script:Texts = @{
    TabRun = 'Betrieb', 'Operation'; TabCheck = 'Startprüfung', 'Start check'; TabSettings = 'Einstellungen', 'Settings'; TabLog = 'Log', 'Log'; TabGuide = 'Anleitung', 'Guide'
    Close = 'Schliessen', 'Close'; Minimize = 'Minimieren', 'Minimize'; StartProxy = 'Proxy starten', 'Start proxy'; StopProxy = 'Proxy stoppen', 'Stop proxy'; StartVarAc = 'VarAC starten', 'Start VarAC'; VarAcWait = 'Geht, sobald der Proxy läuft und das Funkgerät bereit ist.', 'Possible as soon as the proxy is running and the radio is ready.'
    Stopped = 'Proxy gestoppt', 'Proxy stopped'; Starting = 'Proxy startet', 'Proxy starting'; Running = 'Proxy läuft', 'Proxy running'; Stopping = 'Proxy stoppt', 'Proxy stopping'
    TitleStopped = 'Der Proxy ist gestoppt', 'The proxy is stopped'; TitleStarting = 'Der Proxy startet', 'The proxy is starting'
    TitleRunning = 'Der Proxy läuft', 'The proxy is running'; TitleStopping = 'Der Proxy wird gestoppt', 'The proxy is being stopped'
    SubStopped = 'Starte zuerst den Proxy, danach VarAC.', 'Start the proxy first, then VarAC.'
    SubStarting = 'Das Funkgerät wird eingestellt und geprüft.', 'The radio is being set up and checked.'
    SubWaiting = 'Das Funkgerät ist bereit. Jetzt kannst du VarAC starten.', 'The radio is ready. You can start VarAC now.'
    SubFirstQsy = 'VarAC läuft. Die Frequenz verbindet es oft erst beim ersten Frequenzwechsel.', 'VarAC is running. It often connects the frequency only at the first frequency change.'
    SubRunning = 'Funkgerät und VarAC sind verbunden.', 'Radio and VarAC are connected.'
    SubStopping = 'Zuerst wird der Sender ausgeschaltet.', 'The transmitter is switched off first.'
    Downlink = 'QO-100-Downlink', 'QO-100 downlink'; RxIf = 'RX am IC-9700', 'RX at the IC-9700'
    TxPlan = 'TX am IC-9700', 'TX at the IC-9700'
    TxReading = 'wird gelesen …', 'being read …'
    TrackHint = 'TX ist beim Drehen nicht mitgelaufen. Stell das SAT-Tracking am Funkgerät auf NOR. Danach stellt ein Frequenzwechsel in VarAC oder ein Neustart des Proxys TX wieder richtig.', 'TX did not move along when you turned the knob. Set SAT tracking on the radio to NOR. After that, a frequency change in VarAC or a restart of the proxy corrects TX.'
    TxUnknown = 'Bitte am Funkgerät ablesen', 'Please read it on the radio'
    Receiving = 'Empfang', 'Receiving'; Sending = 'SENDET', 'TRANSMITTING'; NoRadio = 'Keine Verbindung zum Funkgerät', 'Not connected to the radio'
    FollowOn = 'TX folgt dem VFO-Knopf: ein', 'TX follows the VFO knob: on'; FollowOff = 'TX folgt dem VFO-Knopf: aus', 'TX follows the VFO knob: off'
    Radio = 'Funkgerät', 'Radio'; VarAcCat = 'VarAC, Frequenz (CAT)', 'VarAC, frequency (CAT)'; VarAcPtt = 'VarAC, Senden (PTT)', 'VarAC, transmit (PTT)'
    Connected = 'Verbunden', 'Connected'; Waiting = 'Wartet auf VarAC', 'Waiting for VarAC'; Disconnected = 'Getrennt', 'Disconnected'
    Events = 'Letzte Ereignisse', 'Recent events'
    EvReady = 'Funkgerät bereit: Satellitenmodus, beide Seiten USB-D', 'Radio ready: satellite mode, both sides USB-D'
    EvCat = 'VarAC ist verbunden (Frequenz)', 'VarAC connected (frequency)'; EvHam = 'VarAC ist verbunden (PTT)', 'VarAC connected (PTT)'
    EvQsy = 'QSY von VarAC ausgeführt, RX und TX bestätigt', 'QSY from VarAC done, RX and TX confirmed'; EvFollow = 'TX dem VFO-Knopf nachgeführt', 'TX followed the VFO knob'
    EvTx = 'Senden', 'Transmit'; EvRx = 'Empfang', 'Receive'
    EvInitFailed = 'Das Funkgerät liess sich nicht einstellen. Einzelheiten stehen im Log.', 'The radio could not be set up. See the log for details.'
    EvUsbSend = 'USB SEND am IC-9700 steht auf dem Port des Proxys, darum startet er nicht. Stell es auf OFF: SET > Connectors > USB SEND/Keying > USB SEND.', 'USB SEND on the IC-9700 is set to the port of the proxy, so it does not start. Set it to OFF: SET > Connectors > USB SEND/Keying > USB SEND.'
    EvWindow = 'Frequenz ausserhalb des erlaubten Bereichs, nichts gesendet oder verstellt', 'Frequency outside the allowed range, nothing sent or changed'
    EvPttOff = 'Das Funkgerät hat PTT OFF nicht bestätigt. Prüfe, ob es noch sendet.', 'The radio did not confirm PTT OFF. Check whether it is still transmitting.'
    EvVarAcGone = 'VarAC hat die Verbindung beendet, der Proxy stoppt mit', 'VarAC closed the connection, the proxy stops too'
    EvVarAcStart = 'VarAC wird gestartet', 'Starting VarAC'; VarAcFailed = 'VarAC liess sich nicht starten. Starte es selbst oder wähle es in den Einstellungen neu aus. {0}', 'VarAC could not be started. Start it yourself or choose it again in the settings. {0}'
    EvStopped = 'Proxy gestoppt', 'Proxy stopped'; EvFailed = 'Der Proxy hat mit einem Fehler geendet. Einzelheiten stehen im Log.', 'The proxy ended with an error. See the log for details.'
    CheckIntro = 'Läuft bei jedem Programmstart. Das Funkgerät wird dabei weder verstellt noch angesprochen.', 'Runs at every program start. It neither changes nor contacts the radio.'
    CheckAgain = 'Erneut prüfen', 'Check again'; AllGood = 'Alles bereit.', 'Everything is ready.'; ToDo = 'Vor dem Start noch offen: {0}', 'Still open before the start: {0}'
    Ok = 'In Ordnung', 'OK'; Hint = 'Hinweis', 'Note'; Bad = 'Fehler', 'Problem'; Wait = 'Prüft ...', 'Checking ...'
    CkVersion = 'Programmversion', 'Program version'; CkSystem = 'Windows PowerShell', 'Windows PowerShell'; CkConfig = 'Einstellungen', 'Settings'
    CkUsb = 'Funkgerät am USB', 'Radio on USB'; CkNet = 'Netzwerkports', 'Network ports'; CkFreq = 'Frequenzen', 'Frequencies'
    CkCat = 'Rig-Definition in VarAC', 'Rig definition in VarAC'; CkOrder = 'Reihenfolge', 'Order'; CkVarAc = 'Einstellungen in VarAC', 'Settings in VarAC'
    VerOk = 'V{0} ist die neueste Version', 'V{0} is the latest version'; VerOff = 'V{0}. Die Suche nach Updates ist ausgeschaltet', 'V{0}. Looking for updates is switched off'
    VerNoNet = 'V{0}. GitHub ist nicht erreichbar, der Proxy läuft auch ohne', 'V{0}. GitHub cannot be reached, the proxy works without it'
    VerNew = 'V{0} ist auf GitHub verfügbar. Deine Einstellungen bleiben erhalten.', 'V{0} is available on GitHub. Your settings are kept.'
    VerPre = 'V{0} ist als Vorabversion auf GitHub verfügbar. Deine Einstellungen bleiben erhalten.', 'V{0} is available on GitHub as a pre-release. Your settings are kept.'
    UpdateNow = 'Jetzt aktualisieren', 'Update now'; UpdateStopFirst = 'V{0} ist auf GitHub verfügbar. Beim Aktualisieren stoppt der Proxy zuerst.', 'V{0} is available on GitHub. When you update, the proxy stops first.'
    AskUpdate = 'VarAC ist noch verbunden. Zum Aktualisieren schaltet der Proxy den Sender aus und stoppt. Ein laufendes QSO bricht ab. Trotzdem aktualisieren?', 'VarAC is still connected. To update, the proxy switches the transmitter off and stops. A QSO in progress is cut off. Update anyway?'
    UpdateLoading = 'V{0} wird geladen ...', 'Downloading V{0} ...'; UpdateFailed = "Die Aktualisierung hat nicht geklappt, die bisherige Version bleibt. {0}", "The update did not work, the current version stays. {0}"
    SysOk = 'Version {0} vorhanden, der Programmordner ist beschreibbar', 'Version {0} present, the program folder is writable'
    SysOld = 'Version {0} ist zu alt, nötig ist 5.1', 'Version {0} is too old, 5.1 is required'; SysFolder = 'Der Programmordner ist schreibgeschützt. Verschiebe ihn zum Beispiel nach Dokumente.', 'The program folder is read-only. Move it, for example to Documents.'
    CfgOk = 'proxy_config.ini gelesen, alle Werte gültig', 'proxy_config.ini read, all values valid'; CfgBad = 'Ungültige Werte: {0}', 'Invalid values: {0}'; CfgMissing = 'proxy_config.ini lässt sich nicht lesen: {0}', 'proxy_config.ini cannot be read: {0}'
    OpenSettings = 'Öffnen', 'Open'; UsbOk = 'IC-9700 gefunden, {0} ist der CI-V-Port', 'IC-9700 found, {0} is the CI-V port'
    UsbWrong = 'Eingestellt ist {0}, der CI-V-Port des IC-9700 ist aber {1}.', 'The setting is {0}, but the CI-V port of the IC-9700 is {1}.'; UsbTake = '{0} übernehmen', 'Use {0}'
    UsbUnknown = '{0} ist vorhanden. Ob es der CI-V-Port des IC-9700 ist, lässt sich nicht erkennen.', '{0} is present. Whether it is the CI-V port of the IC-9700 cannot be detected.'
    UsbMissing = '{0} ist nicht vorhanden. Ist das Funkgerät eingeschaltet, per USB verbunden und der Icom-USB-Treiber installiert?', '{0} is not present. Is the radio switched on, connected by USB, and the Icom USB driver installed?'
    UsbDriver = 'USB-Treiber', 'USB driver'; NetOk = '{0} und {1} sind frei', '{0} and {1} are free'; NetOwn = '{0} und {1} gehören dem laufenden Proxy', '{0} and {1} belong to the running proxy'
    NetBusy = 'Ein anderes Programm belegt Port {0}.', 'Another program uses port {0}.'; NetProxy = 'Es läuft schon ein Proxy, der nicht von diesem Fenster gestartet wurde.', 'A proxy that was not started by this window is already running.'
    FreqOk = 'RX {0} MHz und TX {1} MHz liegen im erlaubten Bereich', 'RX {0} MHz and TX {1} MHz are within the allowed range'; FreqBad = 'RX {0} MHz oder TX {1} MHz liegt ausserhalb des erlaubten Bereichs', 'RX {0} MHz or TX {1} MHz is outside the allowed range'
    FreqKeep = 'Das Funkgerät behält beim Start seine Frequenzen', 'The radio keeps its frequencies at the start'
    CatOk = 'Abschnitt für den 10-GHz-Modus vorhanden. In VarAC muss das Rig «{0}» gewählt sein.', 'Section for the 10 GHz mode present. The rig "{0}" must be selected in VarAC.'
    CatNotNeeded = 'Nicht nötig, der 10-GHz-Modus ist ausgeschaltet', 'Not needed, the 10 GHz mode is switched off'
    CatMissing = 'Der Abschnitt für den 10-GHz-Modus fehlt in VarAC_cat_commands.ini.', 'The section for the 10 GHz mode is missing in VarAC_cat_commands.ini.'; CatAdd = 'Eintragen', 'Add'
    CatNoFile = 'VarAC_cat_commands.ini wurde nicht gefunden. Die Datei liegt im Ordner von VarAC.', 'VarAC_cat_commands.ini was not found. The file is in the VarAC folder.'; CatPick = 'Datei wählen', 'Choose file'
    CatAdded = 'Der Abschnitt ist eingetragen, die alte Datei ist gesichert als {0}. Starte VarAC neu und wähle dort das Rig «{1}».', 'The section was added, the old file is saved as {0}. Restart VarAC and select the rig "{1}" there.'
    VaOk = '{0} passt zum Proxy', '{0} fits the proxy'; VaNone = 'VarAC wurde nicht gefunden. Wähle es aus, dann werden seine Einstellungen geprüft.', 'VarAC was not found. Choose it to have its settings checked.'
    VaLauncher = 'VarAC startet selbst einen Proxy: {0}. Ersetze ihn unter Einstellungen mit «In VarAC eintragen» oder nimm in VarAC unter «Applications launcher» den Haken «Enable» weg, sonst laufen zwei Proxys gegeneinander.', 'VarAC starts a proxy itself: {0}. Replace it in the settings with "Enter in VarAC", or clear "Enable" in the "Applications launcher" of VarAC, otherwise two proxies get in each other''s way.'
    VaNoCat = 'Die Frequenzsteuerung in VarAC steht auf «{0}», nötig ist CAT.', 'Frequency control in VarAC is set to "{0}", CAT is required.'; VaNoPtt = 'Die PTT in VarAC steht auf «{0}», nötig ist Hamlib.', 'PTT in VarAC is set to "{0}", Hamlib is required.'
    VaCatAddress = 'VarAC sucht die Frequenzsteuerung bei {0}, der Proxy ist bei {1}.', 'VarAC looks for frequency control at {0}, the proxy is at {1}.'; VaPttAddress = 'VarAC sucht die PTT bei {0}, der Proxy ist bei {1}.', 'VarAC looks for PTT at {0}, the proxy is at {1}.'
    VaRigRf = 'In VarAC ist das Rig «{0}» gewählt, für den 10-GHz-Modus muss es «{1}» sein.', 'The rig "{0}" is selected in VarAC, the 10 GHz mode needs "{1}".'; VaRigIf = 'In VarAC ist das Rig «{0}» gewählt, das nur zum 10-GHz-Modus passt. Dieser ist im Proxy ausgeschaltet.', 'The rig "{0}" is selected in VarAC. It fits only the 10 GHz mode, which is switched off in the proxy.'
    VaOffset = 'In VarAC steht der Offset auf {0} Hz, für den 10-GHz-Modus muss er 0 sein.', 'The offset in VarAC is {0} Hz, the 10 GHz mode needs 0.'
    OrderOk = 'VarAC ist noch nicht gestartet, der Proxy kommt zuerst', 'VarAC is not running yet, the proxy comes first'; OrderLate = 'VarAC läuft schon. Verbinde es nach dem Start des Proxys neu oder starte es neu.', 'VarAC is already running. Reconnect or restart it after the proxy has started.'
    OrderCalled = 'VarAC hat dieses Programm gestartet und verbindet sich danach', 'VarAC has started this program and connects afterwards'
    OrderRun = 'Der Proxy läuft', 'The proxy is running'
    ComPort = 'COM-Port', 'COM port'; Baud = 'Baudrate', 'Baud rate'; Civ = 'CI-V-Adresse (hex)', 'CI-V address (hex)'; FreqTitle = 'Frequenzen in MHz', 'Frequencies in MHz'
    StartDownlink = 'Downlink beim Start', 'Downlink at the start'; Lo = 'LO des RX-Konverters', 'LO of the RX converter'; Delta = 'Abstand RX zu TX', 'RX to TX offset'; Behavior = 'Verhalten', 'Behavior'
    PlanOk = 'Ergibt RX {0} MHz und TX {1} MHz, beides im erlaubten Bereich.', 'Gives RX {0} MHz and TX {1} MHz, both within the allowed range.'; PlanBad = 'Ergibt RX {0} MHz und TX {1} MHz, ausserhalb des erlaubten Bereichs.', 'Gives RX {0} MHz and TX {1} MHz, outside the allowed range.'
    PlanUnclear = 'Bitte alle Frequenzfelder in MHz ausfüllen, zum Beispiel 10489,595.', 'Please fill in all frequency fields in MHz, for example 10489.595.'
    OptStartFreq = 'Startfrequenz am Funkgerät setzen', 'Set the start frequency on the radio'; OptRf = 'VarAC zeigt 10 GHz (RF/10-Hz-Modus)', 'VarAC shows 10 GHz (RF/10-Hz mode)'; OptFollow = 'TX folgt dem VFO-Knopf', 'TX follows the VFO knob'
    OptMode = 'Betriebsart-Befehle von VarAC ignorieren', 'Ignore mode commands from VarAC'; OptLog = 'Logdatei schreiben', 'Write a log file'; OptAuto = 'Proxy nach bestandener Prüfung starten', 'Start the proxy after a passed check'
    OptVarAc = 'VarAC automatisch starten', 'Start VarAC automatically'; VarAcFile = 'VarAC-Programm oder Verknüpfung', 'VarAC program or shortcut'; VarAcPick = 'Auswählen', 'Choose'
    VarAcNote = 'VarAC startet, sobald der Proxy läuft und das Funkgerät bereit ist. Läuft VarAC schon, wird es nicht noch einmal gestartet.', 'VarAC starts as soon as the proxy is running and the radio is ready. If VarAC is already running, it is not started again.'
    VarAcCall = 'Umgekehrt geht es auch: Füge diesen Pfad in VarAC in den Einstellungen unter «Applications launcher» bei «Application full path» ein. Stell «Wait time» auf 5 Sekunden und setz die Haken «Enable» und oben «Enable applications launcher». «Restart if active» bleibt leer. VarAC öffnet dann dieses Fenster, und der Proxy startet ohne Klick. Mit «In VarAC eintragen» übernimmt das Programm den Eintrag.', 'It also works the other way round: paste this path into "Application full path" in the "Applications launcher" in the settings of VarAC. Set "Wait time" to 5 seconds and tick "Enable" and, at the top, "Enable applications launcher". Leave "Restart if active" clear. VarAC then opens this window, and the proxy starts without a click. With "Enter in VarAC" the program makes the entry for you.'; Copy = 'Kopieren', 'Copy'
    CallEnter = 'In VarAC eintragen', 'Enter in VarAC'; CallYes = 'Ja, eintragen', 'Yes, enter it'; CallEditor = 'Im Editor öffnen', 'Open in the editor'; CallNo = 'Abbrechen', 'Cancel'
    LpLine = 'Die Zeile unten kommt in {0}.', 'The line below goes into {0}.'
    LpReplaced = 'Sie ersetzt den bisherigen Proxy: {0}.', 'It replaces the previous proxy: {0}.'
    LpSwitchOn = 'In {0} wird ApplicationsLauncherEnabled auf ON gestellt.', 'In {0}, ApplicationsLauncherEnabled is set to ON.'
    LpKeep = 'Alles andere bleibt, und von jeder geänderten Datei entsteht daneben eine Sicherung. VarAC muss dafür geschlossen sein.', 'Everything else stays, and a backup of each changed file is made beside it. VarAC must be closed for this.'
    LpEditor = 'Lieber selbst eintragen: VarAC schliessen, Zeile kopieren, im Editor einfügen und speichern. Den Haken «Enable applications launcher» setzt du danach in VarAC.', 'To do it yourself: close VarAC, copy the line, paste it in the editor and save. Then tick "Enable applications launcher" in VarAC.'
    LpThere = 'Der Eintrag steht schon in VarAC.', 'The entry is in VarAC already.'; LpDone = 'Eingetragen. VarAC öffnet beim nächsten Start dieses Fenster. Sicherung: {0}', 'Entered. VarAC opens this window at its next start. Backup: {0}'
    LpRunning = 'VarAC läuft noch. Schliess es zuerst, dann klick nochmals auf «Ja, eintragen».', 'VarAC is still running. Close it first, then click "Yes, enter it" again.'
    LpNoProfile = 'Im VarAC-Ordner fehlt die Einstellungsdatei. Starte VarAC einmal oder trag den Pfad dort selbst ein.', 'The settings file is missing in the VarAC folder. Start VarAC once or enter the path there yourself.'
    LpEncoding = 'Der Pfad oder eine Datei von VarAC enthält besondere Zeichen. Trag den Pfad bitte in VarAC selbst ein.', 'The path or a file of VarAC contains special characters. Please enter the path in VarAC yourself.'
    LpFull = 'In VarAC sind schon alle zehn Plätze belegt. Mach dort zuerst einen frei.', 'All ten places in VarAC are taken. Free one there first.'
    LpSwitch = 'Dieses VarAC-Profil kennt den Schalter für den «Applications launcher» nicht. Trag den Pfad bitte in VarAC selbst ein.', 'This VarAC profile has no switch for the "Applications launcher". Please enter the path in VarAC yourself.'
    Support = 'Gefällt dir das Programm? Projekt unterstützen', 'Like this program? Support the project'
    ProjectPage = 'Projekt auf GitHub', 'Project on GitHub'
    Donate = 'Projekt unterstützen', 'Support the project'; DonateNote = 'Freiwillig, mit Bitcoin über Lightning. Scanne den QR-Code mit der Wallet am Handy oder kopiere die Adresse. Schreib als Notiz gern «VarAC-Proxy» dazu.', 'Voluntary, with Bitcoin over Lightning. Scan the QR code with the wallet on your phone or copy the address. Feel free to add "VarAC-Proxy" as a note.'
    DonateOpen = 'In Wallet öffnen', 'Open in wallet'; DonateNoWallet = 'Auf diesem Computer ist keine Lightning-Wallet eingerichtet. Kopiere die Adresse in deine Wallet.', 'No Lightning wallet is set up on this computer. Copy the address into your wallet.'
    ViewGitHub = 'Auf GitHub ansehen', 'View on GitHub'; Later = 'Später', 'Later'; UpdateProbe = 'Sie startet auf diesem Computer nicht.', 'It does not start on this computer.'
    VarAcBad = 'Für den automatischen Start von VarAC fehlt das Programm. Wähle VarAC.exe oder eine Verknüpfung zu VarAC aus.', 'The program is missing for starting VarAC automatically. Choose VarAC.exe or a shortcut to VarAC.'
    OptUpdates = 'Beim Start nach Updates suchen', 'Look for updates at the start'; OptPre = 'Auch Vorabversionen anbieten', 'Also offer pre-releases'
    Program = 'Programm', 'Program'; DesktopAdd = 'Symbol auf Desktop anlegen', 'Create desktop shortcut'; DesktopNote = 'Startet dieses Programm mit einem Doppelklick. Einmal anlegen genügt, auch für spätere Updates.', 'Starts this program with a double-click. You only need to create it once, also for later updates.'
    DesktopDone = 'Auf dem Desktop liegt jetzt das Symbol «{0}».', 'The shortcut "{0}" is now on the desktop.'; DesktopFailed = 'Das Symbol liess sich nicht anlegen. {0}', 'The shortcut could not be created. {0}'
    LogFileTitle = 'Logdatei', 'Log file'; LogFileName = 'Dateiname', 'File name'; LogSize = 'Neue Datei ab MB (0 = nie)', 'New file from MB (0 = never)'; LogCount = 'Alte Dateien behalten (1 bis 99)', 'Old files to keep (1 to 99)'
    NetTitle = 'Verbindung zu VarAC', 'Connection to VarAC'; CatHost = 'Frequenz: Adresse', 'Frequency: address'; CatPort = 'Frequenz: Port', 'Frequency: port'; PttHost = 'Senden: Adresse', 'Transmit: address'; PttPort = 'Senden: Port', 'Transmit: port'
    NetNote = 'In VarAC müssen dieselben Adressen und Ports stehen. 127.0.0.1 heisst: nur auf diesem PC erreichbar.', 'VarAC must use the same addresses and ports. 127.0.0.1 means: reachable on this PC only.'
    LimitTitle = 'Erlaubter Bereich am IC-9700 in MHz', 'Allowed range at the IC-9700 in MHz'; RxMin = 'RX von', 'RX from'; RxMax = 'RX bis', 'RX to'; TxMin = 'TX von', 'TX from'; TxMax = 'TX bis', 'TX to'
    LimitNote = 'Schutz vor falschen Frequenzen: Ausserhalb stellt der Proxy nichts ein und sendet nicht. Nur ändern, wenn deine Konverter einen anderen Bereich brauchen.', 'Protection against wrong frequencies: outside this range the proxy sets nothing and does not transmit. Change it only if your converters need another range.'
    NotSaved = 'Nicht gespeichert.', 'Not saved.'; Save = 'Speichern', 'Save'; SaveNote = 'Gespeichert wird in proxy_config.ini. Änderungen gelten ab dem nächsten Start des Proxys.', 'Stored in proxy_config.ini. Changes apply from the next start of the proxy.'; Saved = 'Gespeichert. Gilt ab dem nächsten Start des Proxys.', 'Saved. Applies from the next start of the proxy.'
    LogAll = 'Alles', 'All'; LogStart = 'Start', 'Start'; LogLink = 'Verbindung', 'Connection'; LogQSY = 'QSY', 'QSY'; LogPTT = 'PTT', 'PTT'; LogError = 'Fehler', 'Errors'
    OpenFolder = 'Ordner öffnen', 'Open folder'; Report = 'Paket für Fehlermeldung', 'Package for a bug report'
    LogNote = 'Das Paket enthält Log, Einstellungen und Ergebnis der Startprüfung. Es wird nur gespeichert, nicht verschickt.', 'The package contains the log, the settings and the result of the start check. It is only saved, not sent.'
    ReportSaved = 'Gespeichert: {0}', 'Saved: {0}'; AskQuit = 'VarAC ist noch verbunden. Wenn du schliesst, schaltet der Proxy den Sender aus und stoppt. Ein laufendes QSO bricht ab. Trotzdem schliessen?', 'VarAC is still connected. If you close, the proxy switches the transmitter off and stops. A QSO in progress is cut off. Close anyway?'
    AskKill = "Der Proxy reagiert nicht. Prüfe am Funkgerät, ob es noch sendet.`n`nProxy zwangsweise beenden?", "The proxy does not respond. Check on the radio whether it is still transmitting.`n`nForce the proxy to end?"
    AlreadyOpen = 'Das Programm ist schon offen.', 'The program is already open.'; StopNoAccess = 'Der laufende Proxy liess sich nicht erreichen. Schliesse sein Fenster oder beende VarAC.', 'The running proxy could not be reached. Close its window or quit VarAC.'
}
function T([string]$Key) {
    $pair = $script:Texts[$Key]
    if (-not $pair) { throw "Text '$Key' is missing." }
    $text = $pair[[int]($script:Prefs.Language -ne 'de')]
    if ($args.Count -gt 0) { return $text -f $args }
    return $text
}

# ---- Preferences of the window (not of the proxy) ---------------------------

$script:ConfigPath = Join-Path $Root 'proxy_config.ini'
$script:PrefsPath  = Join-Path $Root 'gui_settings.json'
$script:ProxyScript = Join-Path $Root 'VarAC_QSY-CAT_Proxy_IC-9700_HB0TR.ps1'
$script:Prefs = @{
    Language = $(if ([Globalization.CultureInfo]::CurrentUICulture.TwoLetterISOLanguageName -eq 'de') { 'de' } else { 'en' })
    CheckUpdates = $true; Prerelease = $true; AutoStart = $false; CatFile = ''; StartVarAc = $false; VarAcFile = ''
}
if (Test-Path -LiteralPath $script:PrefsPath) {
    try {
        $saved = [IO.File]::ReadAllText($script:PrefsPath) | ConvertFrom-Json
        foreach ($key in @($script:Prefs.Keys)) { if ($null -ne $saved.$key) { $script:Prefs[$key] = $saved.$key } }
    } catch { }   # a damaged file only loses preferences
}
function Save-Prefs { Write-FileSafely $script:PrefsPath ($script:Prefs | ConvertTo-Json) (New-Object Text.UTF8Encoding $false) }

# ---- Window and state -------------------------------------------------------

$reader = [Xml.XmlReader]::Create((Join-Path $PSScriptRoot 'Window.xaml'))
try { $script:Window = [Windows.Markup.XamlReader]::Load($reader) } finally { $reader.Close() }
$script:UI = @{}
foreach ($node in ([xml][IO.File]::ReadAllText((Join-Path $PSScriptRoot 'Window.xaml'))).SelectNodes('//*')) {
    $name = $node.GetAttribute('Name', 'http://schemas.microsoft.com/winfx/2006/xaml')
    if ($name -and $name -ne 'B') { $script:UI[$name] = $script:Window.FindName($name) }
}
$icon = Join-Path $PSScriptRoot 'App.ico'
if (Test-Path -LiteralPath $icon) { $script:Window.Icon = [Windows.Media.Imaging.BitmapFrame]::Create([Uri]$icon, 'None', 'OnLoad') }   # OnLoad: the file stays free for an update
$script:Window.Height = [Math]::Min(800, [Windows.SystemParameters]::WorkArea.Height - 20)

$script:Config    = $null
$script:Installed = Get-InstalledVersion $Root
$script:ProxyHost = New-Object QsyCatGui.ProxyHost
$script:State     = 'Stopped'      # Stopped, Starting, Running, Stopping
$script:Status    = $null          # last @STATUS of the proxy
$script:CallFile = Join-Path $Root 'Start_Proxy_GUI_from_VarAC.bat'   # for the applications launcher of VarAC
$script:CallEvent = $null; $script:CalledByVarAc = [bool]$FromVarAC; $script:StartWanted = [bool]$FromVarAC
$script:VarAcRuns = $true; $script:VarAcChecked = [Diagnostics.Stopwatch]::StartNew()   # looked up about once per second
$script:StopSince = $null
$script:StartedFollow = $false
$script:StartedDelta = [long]0; $script:TxOffset = $null; $script:TxLeftBehind = $false
$script:CloseWhenStopped = $false
$script:Update = $null; $script:UpdateState = 'Off'   # Off, Wait, Ok, NoNet, New, Loading
$script:UpdateWanted = $false; $script:UpdateLater = $null; $script:UpdateLooked = [Diagnostics.Stopwatch]::StartNew()
$script:LauncherPlan = $null
$script:Background = $null
$script:Checks = @()
$script:LogRows   = New-Object 'System.Collections.ObjectModel.ObservableCollection[object]'
$script:EventRows = New-Object 'System.Collections.ObjectModel.ObservableCollection[object]'
$UI.DonateQrCode.Data = [Windows.Media.Geometry]::Parse($script:LightningQr)
$script:LogFilter = New-Object QsyCatGui.RowFilter
$script:LogView   = [Windows.Data.CollectionViewSource]::GetDefaultView($script:LogRows)
$script:LogView.Filter = $script:LogFilter.Match
$UI.LogList.ItemsSource = $script:LogView
$UI.EventList.ItemsSource = $script:EventRows
$Green = '#4CD4A0'; $Yellow = '#FFD166'; $Red = '#FF8F8F'; $Dim = '#A9B4D0'; $White = '#E8ECF6'

function Show-Notice([string]$Text, [switch]$Good) {
    $UI.NoticeText.Text = $Text; $UI.Notice.Visibility = 'Visible'
    $UI.Notice.Background = $(if ($Good) { '#12382E' } else { '#3A1620' }); $UI.Notice.BorderBrush = $(if ($Good) { '#2F8F6D' } else { '#8F2530' })
}
function Show-LogEnd { $n = $UI.LogList.Items.Count; if ($n -gt 0) { $UI.LogList.ScrollIntoView($UI.LogList.Items[$n - 1]) } }
# Every handler runs through this, so that an error is shown instead of closing the window.
function Invoke-Safely([scriptblock]$Action) { try { & $Action } catch { Show-Notice $_.Exception.Message } }

function Set-TaggedTexts($Element) {
    foreach ($child in [Windows.LogicalTreeHelper]::GetChildren($Element)) {
        if ($child -isnot [Windows.DependencyObject]) { continue }
        if ($child -is [Windows.FrameworkElement] -and $child.Tag -is [string]) {
            if ($child -is [Windows.Controls.TextBlock]) { $child.Text = T $child.Tag }
            elseif ($child -is [Windows.Controls.ContentControl]) { $child.Content = T $child.Tag }
        }
        Set-TaggedTexts $child
    }
}
function Show-Page([string]$Name) {
    foreach ($page in 'Run', 'Check', 'Settings', 'Log', 'Guide') {
        $UI["Page$page"].Visibility = $(if ($page -eq $Name) { 'Visible' } else { 'Collapsed' })
    }
    $UI["Tab$Name"].IsChecked = $true
    if ($Name -eq 'Log') { Show-LogEnd }
}

# One row of the guide for every line of its file.
function Show-Guide {
    $UI.GuideBody.Children.Clear()
    $new = { param($text, $color, $margin) New-Object Windows.Controls.TextBlock -Property @{ Text = $text; Foreground = $color; Margin = $margin; TextWrapping = 'Wrap' } }
    foreach ($row in @(Read-Guide (Join-Path $PSScriptRoot "Guide.$($script:Prefs.Language).txt"))) {
        if ($row.Kind -eq 'Heading') { $block = & $new $row.Text $Yellow '0,20,0,4'; $block.FontSize = 18; $block.FontWeight = 'SemiBold' }
        elseif ($row.Kind -eq 'Text') { $block = & $new $row.Text $White '0,4' }
        elseif ($row.Kind -eq 'Term') {
            $block = New-Object Windows.Controls.StackPanel -Property @{ Margin = '0,5' }
            $name = & $new $row.Mark $White '0'; $name.FontWeight = 'SemiBold'
            [void]$block.Children.Add($name); [void]$block.Children.Add((& $new $row.Text $Dim '0,1,0,0'))
        } else {
            $block = New-Object Windows.Controls.DockPanel -Property @{ Margin = '0,4' }
            $mark = & $new $row.Mark $Yellow '0'; $mark.Width = 26
            [void]$block.Children.Add($mark); [void]$block.Children.Add((& $new $row.Text $White '0'))
        }
        [void]$UI.GuideBody.Children.Add($block)
    }
    $UI.PageGuide.ScrollToTop()
}

# With SAT tracking on NOR the radio moves TX along with RX, the distance between them stays. No CI-V command
# reads the tracking, so the window compares: the distance has changed and does not match the settings.
# A distance that was different from the start is the user's choice.
function Update-Tracking($Status) {
    if ($Status.TxRead -ne 1 -or $Status.Rx -le 0 -or $Status.Tx -le 0) { return }
    $offset = $Status.Rx - $Status.Tx
    if ([Math]::Abs($offset - $script:StartedDelta) -lt 100) { $script:TxLeftBehind = $false }
    elseif ($null -ne $script:TxOffset -and [Math]::Abs($offset - $script:TxOffset) -ge 100) { $script:TxLeftBehind = $true }
    $script:TxOffset = $offset
}

# Closing cuts off VarAC only if it is connected. Otherwise there is nothing to ask.
function Test-AskBeforeClosing { return $script:State -eq 'Running' -and $script:Status -and ($script:Status.Cat -or $script:Status.Ham) }

# ---- Main page --------------------------------------------------------------

function Update-RunPage {
    $state = $script:State; $status = $script:Status; $live = $state -eq 'Running' -and $status
    $UI.LampText.Text = T $state
    $UI.Lamp.Fill = @{ Stopped = $Dim; Starting = $Yellow; Running = $Green; Stopping = $Yellow }[$state]
    $UI.RunTitle.Text = T "Title$state"
    $UI.RunText.Text = T $(if ($state -eq 'Running' -and -not ($live -and $status.Cat)) { if ($live -and ($script:VarAcRuns -or $status.Ham)) { 'SubFirstQsy' } else { 'SubWaiting' } } else { "Sub$state" })
    $stop = $state -ne 'Stopped'
    $UI.RunButton.Content = T $(if ($stop) { 'StopProxy' } else { 'StartProxy' })
    $UI.RunButton.IsEnabled = $state -in 'Stopped', 'Running'
    $UI.RunButton.Background = $(if ($stop) { '#8F2530' } else { $Yellow })
    $UI.RunButton.BorderBrush = $(if ($stop) { '#C9414E' } else { $Yellow })
    $UI.RunButton.Foreground = $(if ($stop) { '#FFFFFF' } else { '#1B1500' })
    # VarAC is never closed from here: it may be in a QSO.
    $UI.VarAcButton.Visibility = $(if ($script:VarAcRuns -or ($live -and $status.Cat)) { 'Collapsed' } else { 'Visible' })
    $ready = $live -and -not $script:CloseWhenStopped   # the proxy waits for VarAC
    $UI.VarAcButton.IsEnabled = $ready; $UI.VarAcButton.Background = $(if ($ready) { $Yellow } else { '#232D4E' }); $UI.VarAcButton.BorderBrush = $(if ($ready) { $Yellow } else { '#36446F' }); $UI.VarAcButton.Foreground = $(if ($ready) { '#1B1500' } else { $White })
    $UI.VarAcButton.ToolTip = $(if ($ready) { $null } else { T VarAcWait })
    $UI.CheckStart.IsEnabled = $state -eq 'Stopped' -and $script:UpdateState -ne 'Loading' -and @($script:Checks | Where-Object Blocks).Count -eq 0 -and $script:Checks.Count -gt 0

    $rx = [long]-1; $tx = [long]-1
    if ($status) { $rx = $status.Rx; $tx = $status.Tx }
    elseif ($script:Config -and $script:Config.STARTUP_SET_FREQUENCIES -ne '0' -and (Get-InvalidOptions $script:Config).Count -eq 0) { $plan = Get-FrequencyPlan $script:Config; $rx = $plan.Rx; $tx = $plan.Tx }
    $show = { param($hz) if ($hz -gt 0) { (ConvertTo-MHzText $hz $script:Prefs.Language) + ' MHz' } else { [string][char]0x2013 } }
    $UI.RfText.Text = & $show $(if ($rx -gt 0 -and $script:Config) { $rx + [long]$script:Config.RX_CONVERTER_LO_HZ } else { -1 })
    $UI.RxText.Text = & $show $rx
    # The radio may move TX itself when RX is turned (SAT tracking): an old value is not shown.
    $known = -not $status -or $tx -le 0 -or $status.TxRead -eq 1
    $UI.TxText.Text = $(if ($known) { & $show $tx } elseif ($status.TxRead -eq 2) { T TxUnknown } else { T TxReading })
    $UI.TxText.FontSize = $(if ($known) { 25 } else { 17 }); $UI.TxText.Foreground = $(if ($known) { $Yellow } else { $Dim })
    $UI.TxLabel.Text = T TxPlan
    $UI.TrackText.Visibility = $(if ($live -and $script:TxLeftBehind -and -not $script:StartedFollow) { 'Visible' } else { 'Collapsed' })

    $sending = $live -and $status.Ptt
    $UI.PttText.Text = T $(if ($sending) { 'Sending' } elseif ($live) { 'Receiving' } else { 'NoRadio' })
    $UI.PttBox.Background = $(if ($sending) { '#B3261E' } else { 'Transparent' })
    $follow = if ($state -eq 'Stopped') { $script:Config -and $script:Config.TX_FOLLOWS_RX_VFO -eq '1' } else { $script:StartedFollow }
    $UI.FollowText.Text = T $(if ($follow) { 'FollowOn' } else { 'FollowOff' })

    $set = { param($block, $key, $color) $block.Text = T $key; $block.Foreground = $color }
    if ($live) { & $set $UI.RadioState 'Connected' $Green } else { & $set $UI.RadioState 'Disconnected' $Dim }
    foreach ($pair in @($UI.CatState, $(if ($live) { $status.Cat })), @($UI.HamState, $(if ($live) { $status.Ham }))) {
        if ($pair[1]) { & $set $pair[0] 'Connected' $Green } elseif ($live) { & $set $pair[0] 'Waiting' $Yellow } else { & $set $pair[0] 'Disconnected' $Dim }
    }
    if ($script:Config) {
        $c = $script:Config
        $UI.RadioInfo.Text = "$($c.RADIO_PORT), $($c.BAUD) Baud"; $UI.CatInfo.Text = "$($c.LISTEN_HOST):$($c.LISTEN_PORT)"; $UI.HamInfo.Text = "$($c.HAMLIB_HOST):$($c.HAMLIB_PORT)"
    }
    $UI.UpdateBar.Visibility = $(if ($script:Update -and ($script:UpdateState -eq 'Loading' -or $script:Update.Version -ne $script:UpdateLater)) { 'Visible' } else { 'Collapsed' })
    if ($script:Update) {
        $v = Format-Version $script:Update.Version
        $UI.UpdateText.Text = $(if ($script:UpdateState -eq 'Loading') { T UpdateLoading $v } elseif ($stop) { T UpdateStopFirst $v } elseif ($script:Update.Prerelease) { T VerPre $v } else { T VerNew $v })
        $UI.UpdateButton.Visibility = $(if ($script:UpdateState -eq 'Loading') { 'Collapsed' } else { 'Visible' })
        $UI.UpdateButton.IsEnabled = $state -in 'Stopped', 'Running'
        $UI.UpdateLater.Visibility = $(if ($script:UpdateState -eq 'Loading') { 'Collapsed' } else { 'Visible' })
    }
}

function Add-Event([string]$Key, [string]$Time = (Get-Date).ToString('HH:mm:ss')) {
    if ($Key -eq 'EvUsbSend') { $script:FailText = $Key }
    $color = if ($Key -in 'EvUsbSend', 'EvInitFailed', 'EvWindow', 'EvPttOff', 'EvFailed') { $Red } else { $White }
    $row = New-Object QsyCatGui.Row -Property @{ Id = $Key; Time = $Time; Text = (T $Key); Color = $color }
    $script:EventRows.Insert(0, $row)
    while ($script:EventRows.Count -gt 6) { $script:EventRows.RemoveAt(6) }
}

function Add-ProxyLine([string]$Line) {
    $status = ConvertFrom-StatusLine $Line
    if ($status) {
        $script:Status = $status; Update-Tracking $status; return
    }
    if ($Line.Trim() -eq '') { return }
    $time = ''; $text = $Line
    if ($Line -match '^(\d\d:\d\d:\d\d\.\d{3})  (.*)$') { $time = $Matches[1]; $text = $Matches[2] }
    $category = Get-LogCategory $text
    $script:LogRows.Add((New-Object QsyCatGui.Row -Property @{ Time = $time; Text = $text; Category = $category; Color = $(if ($category -eq 'Error') { $Red } else { $White }) }))
    while ($script:LogRows.Count -gt 3000) { $script:LogRows.RemoveAt(0) }
    if ($time -eq '') { return }
    $key = Get-EventKey $text
    $ready = $key -eq 'EvReady' -and $script:State -eq 'Starting'
    if ($ready) { $script:State = 'Running' }
    if ($key) { Add-Event $key $time.Substring(0, 8) }
    if ($ready -and $script:Prefs.StartVarAc -and -not $script:CloseWhenStopped) { Start-VarAc }
}

# ---- Start and stop ---------------------------------------------------------

# Only after the proxy has set up the radio and waits for VarAC.
function Start-VarAc {
    $file = $script:Prefs.VarAcFile
    try {
        if (-not (Test-VarAcProgram $file)) { throw $file }
        if (Test-VarAcRunning $file) { return }
        Show-VarAcProblems
        Start-Process -FilePath $file -WorkingDirectory (Split-Path -Parent $file)
        Add-Event 'EvVarAcStart'
        $script:VarAcRuns = $true; $script:VarAcChecked.Restart(); Update-RunPage
    } catch { Show-Notice (T VarAcFailed $_.Exception.Message) }
}
# The folder of the chosen VarAC comes first, then the one of a chosen VarAC_cat_commands.ini.
function Get-KnownVarAcFiles { return @($script:Prefs.VarAcFile, $script:Prefs.CatFile | Where-Object { $_ }) }

function Get-VarAcFolder {
    if ($script:Prefs.VarAcFile) { return Split-Path -Parent (Resolve-VarAcProgram $script:Prefs.VarAcFile) }
    $program = Find-VarAcFile (Get-KnownVarAcFiles) 'VarAC.exe'
    return $(if ($program) { Split-Path -Parent $program } else { '' })
}
function Get-VarAcHints {
    $folder = Get-VarAcFolder
    $settings = $(if ($folder) { Read-VarAcSettings $folder $script:CallFile })
    if (-not $settings) { return $null }
    return [pscustomobject]@{ File = Split-Path -Leaf $settings.File; Texts = @(Get-VarAcProblems $settings $script:Config | ForEach-Object { $values = $_.Values; T $_.Key @values }) }
}
function Show-VarAcProblems {
    $hints = Get-VarAcHints
    if ($hints -and $hints.Texts.Count -gt 0) { Show-Notice ($hints.Texts -join ' ') }
}
# Shows what would be entered in VarAC. Only Save-LauncherEntry writes, after "Yes, enter it".
function Show-LauncherPlan {
    $UI.CallPanel.Visibility = 'Collapsed'; $script:LauncherPlan = $null
    $folder = Get-VarAcFolder
    if (-not $folder) { Show-Notice (T VaNone); return }
    $plan = Get-LauncherPlan $folder $script:CallFile
    if (-not $plan.Problem -and $plan.Files.Count -eq 0) { Show-Notice (T LpThere) -Good; return }
    $text = @()
    if ($plan.Problem) { $text += T $plan.Problem }
    else {
        $paths = @($plan.Files | ForEach-Object { $_.Path })
        if ($paths -contains $plan.Launcher) { $text += T LpLine $plan.Launcher }
        if ($plan.Replaced.Count -gt 0) { $text += T LpReplaced ($plan.Replaced -join ', ') }
        if ($paths -contains $plan.Profile) { $text += T LpSwitchOn $plan.Profile }
        $text += T LpKeep
    }
    $script:LauncherPlan = $plan
    $UI.CallText.Text = $text -join ' '; $UI.CallLine.Text = New-LauncherLine $script:CallFile
    $UI.CallYes.IsEnabled = -not $plan.Problem
    $UI.CallPanel.Visibility = 'Visible'; $UI.CallPanel.UpdateLayout(); $UI.CallPanel.BringIntoView()
}
function Save-LauncherEntry {
    if (-not $script:LauncherPlan -or $script:LauncherPlan.Problem) { return }
    if (Test-VarAcRunning $script:Prefs.VarAcFile) { Show-Notice (T LpRunning); return }
    $backups = @(Save-LauncherPlan $script:LauncherPlan)
    $UI.CallPanel.Visibility = 'Collapsed'; $script:LauncherPlan = $null
    Invoke-Checks
    Show-Notice (T LpDone $(if ($backups.Count -gt 0) { $backups -join ', ' } else { '-' })) -Good
}
function Select-VarAcProgram {
    $dialog = New-Object Microsoft.Win32.OpenFileDialog -Property @{ Filter = 'VarAC|*.exe;*.lnk'; DereferenceLinks = $false }
    $folder = @(Get-VarAcFolders (Get-KnownVarAcFiles) | Where-Object { $_ -and (Test-Path -LiteralPath $_) })
    if ($folder.Count -gt 0) { $dialog.InitialDirectory = $folder[0] }
    if ($dialog.ShowDialog($script:Window)) { return $dialog.FileName }
    return ''
}
# The button on the main page. It asks for the program only if VarAC is not found.
function Invoke-VarAcButton {
    if ($script:State -ne 'Running') { return }
    if (-not (Test-VarAcProgram $script:Prefs.VarAcFile)) {
        $file = Find-VarAcFile (Get-KnownVarAcFiles) 'VarAC.exe'
        if (-not $file) { $file = Select-VarAcProgram }
        if (-not $file) { return }
        $script:Prefs.VarAcFile = $file; Save-Prefs
    }
    Start-VarAc
}

function Start-Proxy {
    if ($script:State -ne 'Stopped' -or $script:UpdateState -eq 'Loading') { return }
    Invoke-Checks
    if (@($script:Checks | Where-Object Blocks).Count -gt 0) { Show-Page 'Check'; return }
    $UI.Notice.Visibility = 'Collapsed'; Show-VarAcProblems
    $script:FailText = 'EvFailed'
    $script:Status = $null; $script:StartedFollow = $script:Config.TX_FOLLOWS_RX_VFO -eq '1'
    $script:StartedDelta = [long]$script:Config.RX_TX_DELTA_HZ; $script:TxOffset = $null; $script:TxLeftBehind = $false
    $exe = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
    $arguments = '-NoProfile -NonInteractive -ExecutionPolicy Bypass -File "{0}" -StatusLines' -f $script:ProxyScript
    $script:ProxyHost.Start($exe, $arguments, $Root)
    $script:State = 'Starting'
    Show-Page 'Run'; Update-RunPage
}

function Stop-Proxy {
    if ($script:State -ne 'Running') { return }
    $script:State = 'Stopping'; $script:StopSince = Get-Date
    [void](Send-ProxyStop)
    Update-RunPage
}

# Called about seven times per second.
function Step-Window {
    $changed = $false
    for ($i = 0; $i -lt 300; $i++) {
        $line = $script:ProxyHost.Next()
        if ($null -eq $line) { break }
        Add-ProxyLine $line; $changed = $true
    }
    if ($script:VarAcChecked.ElapsedMilliseconds -ge 1000) {
        $script:VarAcChecked.Restart()
        $runs = Test-VarAcRunning $script:Prefs.VarAcFile
        if ($runs -ne $script:VarAcRuns) { $script:VarAcRuns = $runs; $changed = $true }
        if (-not $runs) { $script:CalledByVarAc = $false }
    }
    # VarAC was started and wants the proxy. If the proxy is just stopping, it starts again afterwards.
    if ($script:CallEvent -and $script:CallEvent.WaitOne(0)) { $script:CalledByVarAc = $true; $script:StartWanted = $true }
    if ($script:StartWanted -and $script:UpdateState -ne 'Loading' -and -not $script:CloseWhenStopped) {
        if ($script:State -in 'Starting', 'Running') { $script:StartWanted = $false }
        elseif ($script:State -eq 'Stopped') {
            $script:StartWanted = $false; Start-Proxy
            if ($script:State -eq 'Stopped') { $script:Window.WindowState = 'Normal'; [void]$script:Window.Activate() }   # a problem to solve first
        }
    }
    if ($script:State -ne 'Stopped' -and -not $script:ProxyHost.Running) {
        $script:ProxyHost.WaitForOutput()
        while ($null -ne ($line = $script:ProxyHost.Next())) { Add-ProxyLine $line }
        $script:State = 'Stopped'; $changed = $true
        Add-Event $(if ($script:ProxyHost.ExitCode -eq 0) { 'EvStopped' } else { 'EvFailed' })
        if ($script:ProxyHost.ExitCode -ne 0) { Show-Notice (T $script:FailText) }
        $script:StopSince = $null
        if ($script:CloseWhenStopped) { $script:Window.Close(); return }
        if ($script:UpdateWanted) { $script:UpdateWanted = $false; if ($script:ProxyHost.ExitCode -eq 0) { Start-Update } }
    }
    # Closing during the start: the proxy listens for a stop only after the radio setup.
    if ($script:CloseWhenStopped -and $script:State -eq 'Running') { Stop-Proxy }
    if ($script:StopSince -and ((Get-Date) - $script:StopSince).TotalSeconds -gt 15) {
        $script:StopSince = $null
        if ([Windows.MessageBox]::Show($script:Window, (T AskKill), $script:Window.Title, 'YesNo', 'Warning') -eq 'Yes') {
            if ($script:ProxyHost.Running) { $script:ProxyHost.Kill() }
        } else { $script:StopSince = Get-Date }
    }
    if ($script:UpdateState -in 'Ok', 'NoNet' -and $script:UpdateLooked.Elapsed.TotalHours -ge 12) { Find-Update }
    Step-Background
    if ($changed) {
        Update-RunPage
        if ($UI.PageLog.IsVisible -and $UI.LogList.SelectedIndex -lt 0) { Show-LogEnd }
    }
}

# ---- Background work (GitHub) -----------------------------------------------

function Start-Background([scriptblock]$Script, [object[]]$Arguments, [scriptblock]$Done) {
    if ($script:Background) { return $false }
    $ps = [PowerShell]::Create().AddScript($Script.ToString())
    foreach ($a in $Arguments) { [void]$ps.AddArgument($a) }
    $script:Background = @{ Shell = $ps; Handle = $ps.BeginInvoke(); Done = $Done }
    return $true
}
function Step-Background {
    $job = $script:Background
    if (-not $job -or -not $job.Handle.IsCompleted) { return }
    $script:Background = $null
    $result = $null; $failure = ''
    try { $result = $job.Shell.EndInvoke($job.Handle) } catch { $failure = $_.Exception.GetBaseException().Message } finally { $job.Shell.Dispose() }
    & $job.Done $result $failure
    Show-Checks; Update-RunPage
}

function Find-Update {
    if (-not $script:Prefs.CheckUpdates) { $script:Update = $null; $script:UpdateState = 'Off'; return }
    $script:UpdateLooked.Restart()
    if (-not (Start-Background $script:GetReleases @($script:ReleasesUrl) {
        param($result, $failure)
        if ($failure) { $script:UpdateState = 'NoNet'; return }
        try { $script:Update = Select-Update ($result[0] | ConvertFrom-Json) $script:Installed $script:Prefs.Prerelease }
        catch { $script:UpdateState = 'NoNet'; return }
        $script:UpdateState = $(if ($script:Update) { 'New' } else { 'Ok' })
    })) { return }
    $script:Update = $null; $script:UpdateState = 'Wait'
}

function Confirm-Update { return [Windows.MessageBox]::Show($script:Window, (T AskUpdate), $script:Window.Title, 'YesNo', 'Question') -eq 'Yes' }
# The button: a running proxy stops first, Step-Window then starts the update.
function Request-Update {
    if ($script:State -eq 'Stopped') { Start-Update; return }
    if ($script:State -ne 'Running' -or $script:UpdateState -ne 'New') { return }
    if ((Test-AskBeforeClosing) -and -not (Confirm-Update)) { return }
    $script:UpdateWanted = $true; $script:StartWanted = $false
    if ($script:State -eq 'Running') { Stop-Proxy }   # it may have ended during the question, then Step-Window goes on
    if ($script:State -eq 'Stopped') { $script:UpdateWanted = $false; Start-Update }
}
function Start-Update {
    if ($script:State -ne 'Stopped' -or -not $script:Update -or $script:UpdateState -ne 'New') { return }
    $script:UpdateFolder = Join-Path ([IO.Path]::GetTempPath()) ('qsycat-update-' + [guid]::NewGuid().ToString('N'))
    if (-not (Start-Background $script:DownloadUpdate @($script:Update.ZipUrl, $script:Update.SumsUrl, $script:UpdateFolder) {
        param($result, $failure)
        $script:UpdateState = 'New'
        try {
            if ($failure) { throw $failure }
            if ($script:State -ne 'Stopped' -or (Test-ProxyRunning)) { throw (T NetProxy) }
            $expanded = Expand-Update $script:UpdateFolder $script:Update
            if (-not (Test-UpdateStarts $expanded.Stage)) { throw (T UpdateProbe) }
            [void](Install-Update $Root $expanded $script:Installed)
        } catch { Show-Notice (T UpdateFailed $_.Exception.Message); return }
        finally { Remove-Item -LiteralPath $script:UpdateFolder -Recurse -Force -ErrorAction SilentlyContinue }
        if ($script:CallEvent) { $script:CallEvent.Dispose(); $script:CallEvent = $null }
        if ($script:Mutex) { $script:Mutex.ReleaseMutex(); $script:Mutex.Dispose(); $script:Mutex = $null }
        Start-Process -FilePath (Join-Path $Root 'Start_Proxy_GUI.bat') -WorkingDirectory $Root -WindowStyle Hidden
        $script:Window.Close()
    })) { return }
    $script:UpdateState = 'Loading'
    Show-Checks; Update-RunPage
}

# ---- Start check ------------------------------------------------------------

function New-Check([string]$Id, [string]$Result, [string]$Text, [string]$Action = '', [bool]$Blocks = $false) {
    [pscustomobject]@{ Id = $Id; Result = $Result; Text = $Text; Action = $Action; Blocks = $Blocks }
}

function Get-VersionCheck {
    $v = Format-Version $script:Installed
    switch ($script:UpdateState) {
        'Off'     { New-Check 'Version' 'Ok' (T VerOff $v) }
        'Wait'    { New-Check 'Version' 'Wait' "V$v" }
        'Ok'      { New-Check 'Version' 'Ok' (T VerOk $v) }
        'NoNet'   { New-Check 'Version' 'Hint' (T VerNoNet $v) }
        'Loading' { New-Check 'Version' 'Wait' (T UpdateLoading (Format-Version $script:Update.Version)) }
        'New'     { New-Check 'Version' 'Hint' (T $(if ($script:Update.Prerelease) { 'VerPre' } else { 'VerNew' }) (Format-Version $script:Update.Version)) (T UpdateNow) }
    }
}

function Get-SystemCheck {
    $v = $PSVersionTable.PSVersion
    if ($v -lt [version]'5.1') { return New-Check 'System' 'Bad' (T SysOld $v) '' $true }
    $probe = Join-Path $Root ('.write-test-' + [guid]::NewGuid().ToString('N'))
    try { [IO.File]::WriteAllText($probe, ''); [IO.File]::Delete($probe) } catch { return New-Check 'System' 'Bad' (T SysFolder) '' $true }
    New-Check 'System' 'Ok' (T SysOk "$($v.Major).$($v.Minor)")
}

function Get-UsbCheck {
    $want = $script:Config.RADIO_PORT
    $script:Ports = @(ConvertTo-PortList (Get-SerialDevices))
    $civ = @($script:Ports | Where-Object Side -eq 'A')
    $current = @($script:Ports | Where-Object Port -eq $want)
    if ($current.Count -gt 0 -and $current[0].Side -eq 'A') { return New-Check 'Usb' 'Ok' (T UsbOk $want) }
    if ($civ.Count -eq 1) { $script:CivPort = $civ[0].Port; return New-Check 'Usb' 'Bad' (T UsbWrong $want $civ[0].Port) (T UsbTake $civ[0].Port) $true }
    if ($current.Count -gt 0) { return New-Check 'Usb' 'Hint' (T UsbUnknown $want) }
    $script:CivPort = ''
    New-Check 'Usb' 'Bad' (T UsbMissing $want) (T UsbDriver) $true
}

function Get-NetCheck {
    $c = $script:Config
    if ($script:State -ne 'Stopped') { return New-Check 'Net' 'Ok' (T NetOwn $c.LISTEN_PORT $c.HAMLIB_PORT) }
    if (Test-ProxyRunning) { return New-Check 'Net' 'Bad' (T NetProxy) (T StopProxy) $true }
    foreach ($pair in @($c.LISTEN_HOST, $c.LISTEN_PORT), @($c.HAMLIB_HOST, $c.HAMLIB_PORT)) {
        if (-not (Test-TcpPortFree $pair[0] $pair[1])) { return New-Check 'Net' 'Bad' (T NetBusy $pair[1]) '' $true }
    }
    New-Check 'Net' 'Ok' (T NetOk $c.LISTEN_PORT $c.HAMLIB_PORT)
}

function Get-FreqCheck {
    if ($script:Config.STARTUP_SET_FREQUENCIES -eq '0') { return New-Check 'Freq' 'Ok' (T FreqKeep) }
    $plan = Get-FrequencyPlan $script:Config
    $rx = ConvertTo-MHzText $plan.Rx $script:Prefs.Language -Short; $tx = ConvertTo-MHzText $plan.Tx $script:Prefs.Language -Short
    if ($plan.Ok) { New-Check 'Freq' 'Ok' (T FreqOk $rx $tx) } else { New-Check 'Freq' 'Bad' (T FreqBad $rx $tx) (T OpenSettings) $true }
}

function Get-CatCheck {
    if ($script:Config.VARAC_CAT_RF_10HZ -ne '1') { return New-Check 'Cat' 'Ok' (T CatNotNeeded) }
    $script:CatFile = Find-VarAcFile @($script:Prefs.CatFile, $script:Prefs.VarAcFile | Where-Object { $_ }) 'VarAC_cat_commands.ini'
    if (-not $script:CatFile) { return New-Check 'Cat' 'Hint' (T CatNoFile) (T CatPick) }
    if (Test-CatSection $script:CatFile) { New-Check 'Cat' 'Ok' (T CatOk $script:CatSection) } else { New-Check 'Cat' 'Hint' (T CatMissing) (T CatAdd) }
}

function Get-VarAcCheck {
    $hints = Get-VarAcHints
    if (-not $hints) { New-Check 'VarAc' 'Hint' (T VaNone) (T VarAcPick) }
    elseif ($hints.Texts.Count -gt 0) { New-Check 'VarAc' 'Hint' ($hints.Texts -join "`n") }
    else { New-Check 'VarAc' 'Ok' (T VaOk $hints.File) }
}

function Get-OrderCheck {
    if ($script:State -ne 'Stopped') { return New-Check 'Order' 'Ok' (T OrderRun) }
    if ($script:CalledByVarAc) { return New-Check 'Order' 'Ok' (T OrderCalled) }
    if (Get-Process -Name 'VarAC' -ErrorAction SilentlyContinue) { New-Check 'Order' 'Hint' (T OrderLate) } else { New-Check 'Order' 'Ok' (T OrderOk) }
}


function Invoke-Checks {
    $script:Ports = @(); $script:CatFile = ''; $script:CivPort = ''
    $list = @((Get-VersionCheck), (Get-SystemCheck))
    $readable = $false
    try {
        $script:Config = Read-ProxyConfig $script:ConfigPath
        $bad = Get-InvalidOptions $script:Config
        if ($bad.Count -gt 0) { $list += New-Check 'Config' 'Bad' (T CfgBad ($bad -join ', ')) (T OpenSettings) $true }
        else { $list += New-Check 'Config' 'Ok' (T CfgOk); $readable = $true }
    } catch { $list += New-Check 'Config' 'Bad' (T CfgMissing $_.Exception.Message) '' $true }
    if ($readable) {
        # A single failing check, for example a blocked device list, must not stop the others.
        foreach ($pair in @('Usb', ${function:Get-UsbCheck}), @('Net', ${function:Get-NetCheck}), @('Freq', ${function:Get-FreqCheck}), @('Cat', ${function:Get-CatCheck}), @('VarAc', ${function:Get-VarAcCheck}), @('Order', ${function:Get-OrderCheck})) {
            try { $list += & $pair[1] } catch { $list += New-Check $pair[0] 'Hint' $_.Exception.Message }
        }
    }
    $script:Checks = $list
    Show-Checks; Update-RunPage
}

function Show-Checks {
    if ($script:Checks.Count -eq 0) { return }
    $script:Checks = @(Get-VersionCheck) + @($script:Checks | Where-Object Id -ne 'Version')
    $color = @{ Ok = $Green; Hint = $Yellow; Bad = $Red; Wait = $Dim }
    $UI.CheckList.ItemsSource = @($script:Checks | ForEach-Object {
        New-Object QsyCatGui.Row -Property @{ Id = $_.Id; Label = (T $_.Result); Color = $color[$_.Result]; Name = (T "Ck$($_.Id)"); Text = $_.Text; Action = $_.Action }
    })
    $open = @($script:Checks | Where-Object Blocks | ForEach-Object { T "Ck$($_.Id)" })
    $UI.CheckSummary.Text = $(if ($open.Count -gt 0) { T ToDo ($open -join ', ') } else { T AllGood })
}

function Invoke-CheckAction([string]$Id) {
    switch ($Id) {
        'Version' { Request-Update; return }
        'Config'  { Show-Settings; return }
        'Freq'    { Show-Settings; return }
        'Usb'     {
            if (-not $script:CivPort) { Start-Process 'https://www.icomamerica.com/support/firmware_driver/1974/'; return }
            Save-ProxyConfig $script:ConfigPath @{ RADIO_PORT = $script:CivPort }
        }
        'Net'     {
            if (-not (Send-ProxyStop)) { Show-Notice (T StopNoAccess); return }
            for ($i = 0; $i -lt 30 -and (Test-ProxyRunning); $i++) { Start-Sleep -Milliseconds 100 }
        }
        'VarAc'   {
            $file = Select-VarAcProgram
            if (-not $file) { return }
            $script:Prefs.VarAcFile = $file; Save-Prefs
        }
        'Cat'     {
            if ($script:CatFile) { Show-Notice (T CatAdded (Add-CatSection $script:CatFile (Join-Path $Root 'docs\VarAC-QO100-RF10Hz-CAT.ini')) $script:CatSection) -Good }
            else {
                $dialog = New-Object Microsoft.Win32.OpenFileDialog -Property @{ Filter = 'VarAC_cat_commands.ini|VarAC_cat_commands.ini' }
                if (-not $dialog.ShowDialog($script:Window)) { return }
                $script:Prefs.CatFile = $dialog.FileName; Save-Prefs
            }
        }
    }
    Invoke-Checks
}

# ---- Settings ---------------------------------------------------------------

$script:OptionKeys = @{ OptStartFreq = 'STARTUP_SET_FREQUENCIES'; OptRf = 'VARAC_CAT_RF_10HZ'; OptFollow = 'TX_FOLLOWS_RX_VFO'; OptMode = 'IGNORE_VARAC_MODE_COMMANDS'; OptLog = 'LOG_ENABLED' }
$script:TextKeys   = @{ BaudBox = 'BAUD'; CivBox = 'CIV_ADDRESS'; CatHostBox = 'LISTEN_HOST'; CatPortBox = 'LISTEN_PORT'; PttHostBox = 'HAMLIB_HOST'; PttPortBox = 'HAMLIB_PORT'
                        LogFileBox = 'LOG_FILE'; LogSizeBox = 'LOG_MAX_SIZE_MB'; LogCountBox = 'LOG_BACKUP_COUNT' }
$script:MHzKeys    = @{ DlBox = 'QO100_DL_RF_HZ'; LoBox = 'RX_CONVERTER_LO_HZ'; DeltaBox = 'RX_TX_DELTA_HZ'
                        RxMinBox = 'RX_IF_MIN_HZ'; RxMaxBox = 'RX_IF_MAX_HZ'; TxMinBox = 'TX_IF_MIN_HZ'; TxMaxBox = 'TX_IF_MAX_HZ' }
# Label in the window for every option above, for messages about wrong values.
$script:OptionLabels = @{ BAUD = 'Baud'; CIV_ADDRESS = 'Civ'; RADIO_PORT = 'ComPort'; LISTEN_HOST = 'CatHost'; LISTEN_PORT = 'CatPort'; HAMLIB_HOST = 'PttHost'; HAMLIB_PORT = 'PttPort'
                          LOG_FILE = 'LogFileName'; LOG_MAX_SIZE_MB = 'LogSize'; LOG_BACKUP_COUNT = 'LogCount'; QO100_DL_RF_HZ = 'StartDownlink'; RX_CONVERTER_LO_HZ = 'Lo'; RX_TX_DELTA_HZ = 'Delta'
                          RX_IF_MIN_HZ = 'RxMin'; RX_IF_MAX_HZ = 'RxMax'; TX_IF_MIN_HZ = 'TxMin'; TX_IF_MAX_HZ = 'TxMax' }
$script:PrefKeys   = @{ OptAuto = 'AutoStart'; OptUpdates = 'CheckUpdates'; OptPre = 'Prerelease'; OptVarAc = 'StartVarAc' }

function Show-Settings {
    $script:Config = Read-ProxyConfig $script:ConfigPath
    $c = $script:Config
    $UI.PortBox.Items.Clear()
    $ports = @($script:Ports)
    if (@($ports | Where-Object Port -eq $c.RADIO_PORT).Count -eq 0) { $ports += [pscustomobject]@{ Port = $c.RADIO_PORT; Side = '' } }
    foreach ($p in $ports) {
        $label = $p.Port + $(if ($p.Side -eq 'A') { ' (IC-9700, CI-V)' } elseif ($p.Side -eq 'B') { ' (IC-9700, USB B)' })
        $item = New-Object Windows.Controls.ComboBoxItem -Property @{ Content = $label; Tag = [pscustomobject]@{ Port = $p.Port } }
        [void]$UI.PortBox.Items.Add($item)
        if ($p.Port -eq $c.RADIO_PORT) { $UI.PortBox.SelectedItem = $item }
    }
    foreach ($box in $script:TextKeys.Keys) { $UI[$box].Text = $c[$script:TextKeys[$box]] }
    foreach ($box in $script:MHzKeys.Keys) {
        $hz = [long]0; $value = $c[$script:MHzKeys[$box]]
        $UI[$box].Text = $(if ([long]::TryParse($value, [ref]$hz)) { ConvertTo-MHzText $hz $script:Prefs.Language -Short } else { $value })
    }
    # Same reading as in the proxy: these two need exactly 1, the others are on unless 0.
    foreach ($key in $script:OptionKeys.Keys) { $value = $c[$script:OptionKeys[$key]]; $UI[$key].IsChecked = $(if ($key -in 'OptRf', 'OptFollow') { $value -eq '1' } else { $value -ne '0' }) }
    foreach ($key in $script:PrefKeys.Keys) { $UI[$key].IsChecked = [bool]$script:Prefs[$script:PrefKeys[$key]] }
    $UI.VarAcBox.Text = $(if ($script:Prefs.VarAcFile) { $script:Prefs.VarAcFile } else { Find-VarAcFile (Get-KnownVarAcFiles) 'VarAC.exe' })
    $UI.DonateBox.Text = $script:Lightning; $UI.DonateSponsors.Visibility = $(if ($script:Sponsors) { 'Visible' } else { 'Collapsed' })
    $UI.CallBox.Text = $script:CallFile; $UI.CallPanel.Visibility = 'Collapsed'
    $UI.SaveText.Text = T SaveNote
    Update-Plan; Show-Page 'Settings'
}

# Reads the form. Frequencies that are unclear stay $null.
function Get-FormConfig {
    $form = $script:Config.Clone()
    foreach ($box in $script:MHzKeys.Keys) { $form[$script:MHzKeys[$box]] = ConvertFrom-MHzText $UI[$box].Text }
    return $form
}
function Update-Plan {
    if (-not $script:Config) { return }
    $form = Get-FormConfig
    $unclear = @($script:MHzKeys.Values | Where-Object { $null -eq $form[$_] })
    if ($unclear.Count -gt 0) { $UI.PlanText.Text = T PlanUnclear; $UI.PlanText.Foreground = $Red; return }
    $plan = Get-FrequencyPlan $form
    $UI.PlanText.Text = T $(if ($plan.Ok) { 'PlanOk' } else { 'PlanBad' }) (ConvertTo-MHzText $plan.Rx $script:Prefs.Language) (ConvertTo-MHzText $plan.Tx $script:Prefs.Language)
    $UI.PlanText.Foreground = $(if ($plan.Ok) { $Green } else { $Red })
}

function Save-Settings {
    $UI.SaveText.Text = T NotSaved   # stays if one of the checks below refuses the values
    $form = Get-FormConfig
    foreach ($key in @($script:MHzKeys.Values)) { if ($null -eq $form[$key]) { Show-Notice (T PlanUnclear); return } else { $form[$key] = [string]$form[$key] } }
    $form.RADIO_PORT = $UI.PortBox.SelectedItem.Tag.Port; foreach ($box in $script:TextKeys.Keys) { $form[$script:TextKeys[$box]] = $UI[$box].Text.Trim() }; $form.CIV_ADDRESS = $form.CIV_ADDRESS.ToUpperInvariant()
    foreach ($key in $script:OptionKeys.Keys) { $form[$script:OptionKeys[$key]] = $(if ($UI[$key].IsChecked) { '1' } else { '0' }) }
    # An unusual log option that was already in the file must not keep the others from being saved.
    $bad = @(Get-InvalidFormOptions $form | ForEach-Object { $_ } | Where-Object { $_ -notlike 'LOG_*' -or $form[$_] -ne $script:Config[$_] })
    if ($bad.Count -gt 0) { Show-Notice (T CfgBad (($bad | ForEach-Object { '«' + (T $script:OptionLabels[$_]) + '»' }) -join ', ')); return }
    $varAc = $UI.VarAcBox.Text.Trim().Trim('"')
    if ($UI.OptVarAc.IsChecked -and -not (Test-VarAcProgram $varAc)) { Show-Notice (T VarAcBad); return }
    $changes = @{}
    foreach ($key in $form.Keys) { if ($form[$key] -ne $script:Config[$key]) { $changes[$key] = $form[$key] } }
    if ($changes.Count -gt 0) { Save-ProxyConfig $script:ConfigPath $changes }
    $updatesBefore = "$($script:Prefs.CheckUpdates) $($script:Prefs.Prerelease)"
    foreach ($key in $script:PrefKeys.Keys) { $script:Prefs[$script:PrefKeys[$key]] = [bool]$UI[$key].IsChecked }
    $script:Prefs.VarAcFile = $varAc; $UI.VarAcBox.Text = $varAc; Save-Prefs
    if ($script:UpdateState -ne 'Loading' -and $updatesBefore -ne "$($script:Prefs.CheckUpdates) $($script:Prefs.Prerelease)") { Find-Update }
    $UI.Notice.Visibility = 'Collapsed'
    Invoke-Checks
    $UI.SaveText.Text = T Saved
}

# ---- Log --------------------------------------------------------------------

function Save-Report {
    $folder = Join-Path ([IO.Path]::GetTempPath()) ('qsycat-report-' + [guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path $folder | Out-Null
    try {
        $log = Join-Path $Root $script:Config.LOG_FILE
        foreach ($file in $script:ConfigPath, $log, ([IO.Path]::ChangeExtension($log, '.1.log'))) { if (Test-Path -LiteralPath $file) { Copy-Item -LiteralPath $file -Destination $folder } }
        $info = @("VarAC QSY-CAT Proxy V$(Format-Version $script:Installed)", "Windows $([Environment]::OSVersion.Version), PowerShell $($PSVersionTable.PSVersion)", '') + @($script:Checks | ForEach-Object { '{0,-8} {1,-5} {2}' -f $_.Id, $_.Result, $_.Text })
        [IO.File]::WriteAllLines((Join-Path $folder 'check.txt'), [string[]]$info)
        [IO.File]::WriteAllLines((Join-Path $folder 'window-log.txt'), [string[]]@($script:LogRows | ForEach-Object { "$($_.Time)  $($_.Text)" }))
        $target = Join-Path $Root ('QSY-CAT_Report_{0}.zip' -f (Get-Date).ToString('yyyy-MM-dd_HHmmss'))
        Compress-Archive -Path (Join-Path $folder '*') -DestinationPath $target
        $UI.LogNote.Text = T ReportSaved $target
    } finally { Remove-Item -LiteralPath $folder -Recurse -Force }
}

# ---- Language and events ----------------------------------------------------

function Set-Language([string]$Language) {
    $script:Prefs.Language = $Language
    Set-TaggedTexts $script:Window; Show-Guide
    $UI.VersionText.Text = "V$(Format-Version $script:Installed)"
    $UI.LanguageButton.Content = $(if ($Language -eq 'de') { 'EN' } else { 'DE' })
    $events = @($script:EventRows); $script:EventRows.Clear()
    foreach ($row in $events) { $row.Text = T $row.Id; $script:EventRows.Add($row) }
}

$UI.TabRun.Add_Click({ Invoke-Safely { Show-Page 'Run' } })
$UI.TabCheck.Add_Click({ Invoke-Safely { Show-Page 'Check' } })
$UI.TabSettings.Add_Click({ Invoke-Safely { Show-Settings } })
$UI.TabLog.Add_Click({ Invoke-Safely { Show-Page 'Log' } })
$UI.TabGuide.Add_Click({ Invoke-Safely { Show-Page 'Guide' } })
$UI.NoticeClose.Add_Click({ $UI.Notice.Visibility = 'Collapsed' })
$UI.RunButton.Add_Click({ Invoke-Safely { if ($script:State -eq 'Running') { Stop-Proxy } else { Start-Proxy } } })
$UI.CheckStart.Add_Click({ Invoke-Safely { Start-Proxy } })
$UI.CheckAgain.Add_Click({ Invoke-Safely { if ($script:UpdateState -in 'NoNet', 'Ok') { Find-Update }; Invoke-Checks } })
$UI.UpdateButton.Add_Click({ Invoke-Safely { Request-Update } })
$UI.CheckList.AddHandler([Windows.Controls.Button]::ClickEvent, [Windows.RoutedEventHandler]{ param($s, $e) $id = $e.OriginalSource.Tag; Invoke-Safely { Invoke-CheckAction $id } })
foreach ($box in @($script:MHzKeys.Keys)) { $UI[$box].Add_TextChanged({ Invoke-Safely { Update-Plan } }) }
$UI.VarAcPick.Add_Click({ Invoke-Safely {
    $file = Select-VarAcProgram
    if ($file) { $UI.VarAcBox.Text = $file }
} })
$UI.CallCopy.Add_Click({ Invoke-Safely { [Windows.Clipboard]::SetText($script:CallFile) } })
$UI.CallEnter.Add_Click({ Invoke-Safely { Show-LauncherPlan } })
$UI.CallLineCopy.Add_Click({ Invoke-Safely { [Windows.Clipboard]::SetText($UI.CallLine.Text) } })
$UI.CallYes.Add_Click({ Invoke-Safely { Save-LauncherEntry } })
$UI.CallEditor.Add_Click({ Invoke-Safely { Start-Process notepad.exe -ArgumentList "`"$($script:LauncherPlan.Launcher)`"" } })
$UI.CallNo.Add_Click({ $UI.CallPanel.Visibility = 'Collapsed' })
$UI.ProjectLink.Add_Click({ Invoke-Safely { Start-Process $script:ProjectUrl } })
$UI.SupportLink.Add_Click({ Invoke-Safely {
    if (-not $UI.PageSettings.IsVisible) { Show-Settings }   # on the page already: keep what is typed in
    $UI.SettingsScroll.UpdateLayout(); $UI.SettingsScroll.ScrollToEnd()
} })
$UI.DesktopButton.Add_Click({
    try { Show-Notice (T DesktopDone ([IO.Path]::GetFileNameWithoutExtension((Save-DesktopShortcut $Root $script:DesktopFolder)))) -Good }
    catch { Show-Notice (T DesktopFailed $_.Exception.Message) }
})
$UI.DonateCopy.Add_Click({ Invoke-Safely { [Windows.Clipboard]::SetText($script:Lightning) } })
$UI.DonateOpen.Add_Click({ try { Start-Process "lightning:$($script:Lightning)" } catch { Show-Notice (T DonateNoWallet) } })
$UI.DonateSponsors.Add_Click({ Invoke-Safely { Start-Process $script:Sponsors } })
$UI.UpdateView.Add_Click({ Invoke-Safely { Start-Process "$($script:ProjectUrl)/releases" } })
$UI.UpdateLater.Add_Click({ Invoke-Safely { $script:UpdateLater = $script:Update.Version; Update-RunPage } })
$UI.VarAcButton.Add_Click({ Invoke-Safely { Invoke-VarAcButton } })
$UI.SaveButton.Add_Click({ Invoke-Safely { Save-Settings } })
foreach ($name in 'All', 'Start', 'Link', 'QSY', 'PTT', 'Error') {
    $UI["Log$name"].Add_Click({ param($s, $e) $script:LogFilter.Category = $s.Name.Substring(3); $script:LogView.Refresh() })
}
$UI.FolderButton.Add_Click({ Invoke-Safely { Start-Process explorer.exe -ArgumentList "`"$Root`"" } })
$UI.MinimizeButton.Add_Click({ $script:Window.WindowState = 'Minimized' })
$UI.ReportButton.Add_Click({ Invoke-Safely { Save-Report } })
$UI.LanguageButton.Add_Click({ Invoke-Safely {
    Set-Language $(if ($script:Prefs.Language -eq 'de') { 'en' } else { 'de' }); Save-Prefs
    Invoke-Checks; if ($UI.PageSettings.IsVisible) { Show-Settings }
} })

$script:Timer = New-Object Windows.Threading.DispatcherTimer
$script:Timer.Interval = [TimeSpan]::FromMilliseconds(150)
$script:Timer.Add_Tick({ Invoke-Safely { Step-Window } })

$script:Window.Add_ContentRendered({ Invoke-Safely {
    Find-Update; Invoke-Checks; $script:Timer.Start()
    if (@($script:Checks | Where-Object Blocks).Count -gt 0) { Show-Page 'Check' } elseif ($script:Prefs.AutoStart -and -not $script:StartWanted) { Start-Proxy }
} })
$script:Window.Add_Closing({
    param($s, $e)
    if ($script:UpdateState -eq 'Loading') { $e.Cancel = $true; return }   # never leave a half-finished update
    if ($script:State -eq 'Stopped') { return }
    $e.Cancel = $true
    if ($script:CloseWhenStopped) { return }
    if ((Test-AskBeforeClosing) -and [Windows.MessageBox]::Show($script:Window, (T AskQuit), $script:Window.Title, 'YesNo', 'Question') -ne 'Yes') { return }
    $script:CloseWhenStopped = $true
    if ($script:State -eq 'Starting') { $script:StopSince = (Get-Date).AddSeconds(45) }   # the radio setup may take a while
    Invoke-Safely { Stop-Proxy }
})
Set-Language $script:Prefs.Language
Update-RunPage
if ($NoShow) { return }

$script:Mutex = New-Object Threading.Mutex $false, 'Local\VarAC_QSY-CAT_Proxy_GUI'
$free = $false
try { $free = $script:Mutex.WaitOne(3000) } catch [Threading.AbandonedMutexException] { $free = $true }
if (-not $free -and $FromVarAC) { exit 0 }
if (-not $free) { [void][Windows.MessageBox]::Show((T AlreadyOpen), $script:Window.Title); exit 0 }
$script:CallEvent = New-Object Threading.EventWaitHandle $false, 'AutoReset', $script:CallName
[void]$script:Window.ShowDialog()
$script:Timer.Stop()
if ($script:Mutex) { $script:Mutex.ReleaseMutex() }
exit 0
