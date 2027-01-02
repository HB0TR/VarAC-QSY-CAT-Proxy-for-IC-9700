# VarAC QSY-CAT Proxy für den IC-9700 von HBØTR V6.00

[English](README.md) | **Deutsch**

Ein CAT/PTT-Proxy für Windows, für **VarAC + VARA SAT + Icom IC-9700** in einer QO-100-Station mit Transverter. V6.00 bringt eine wählbare grafische Oberfläche. Die wählbare TX-Nachführung, der CAT-Modus mit 10 Hz Auflösung für QO-100-HF-Frequenzen, der native SATELLITE-/Vollduplex-Betrieb und die automatische Bandzuordnung D0/D1 bleiben erhalten.

**Autor:** HBØTR Stefan Franz  
**QRZ:** https://www.qrz.com/db/HB0TR  
**Version:** V6.00

> Dies ist ein unabhängiges Amateurfunkprojekt. Es steht in keiner Verbindung zu VarAC, Icom, Kuhne electronic oder dem Autor der VARA-Software und wird von diesen nicht unterstützt.

## Neu in V6.00

- **Grafische Oberfläche:** `Start_Proxy_GUI.bat` öffnet ein Fenster auf Deutsch und Englisch, um den Proxy zu starten und zu stoppen, mit Startprüfung, allen Einstellungen, Log, Anleitung und Updates von GitHub nach einem Klick. Siehe [Grafische Oberfläche](#grafische-oberfläche).
- **Sauberer Stopp von aussen:** Der Proxy schaltet zuerst den Sender aus und beendet sich dann.
- **USB SEND wird geprüft:** Der Proxy liest die Einstellung bei jedem Start am Funkgerät aus und startet nicht, wenn sie den Sender tasten könnte.

> **Getestet:** Das Fenster lief an einem IC-9700 mit VarAC 17.1.9 und VARA SAT 4.4.5, auch beim Senden. Verwendet wurde der klassische IF/1-Hz-Modus, nicht der 10-GHz-Modus. Danach kamen der Start aus VarAC, der Eintrag per Knopf, die Anleitung und der Hinweis zum SAT-Tracking dazu. Diese liefen bisher nur im automatischen Test. Das Update aus dem Fenster hat mit einem echten Release geklappt.

### Funktionen aus V5.07 bleiben erhalten

- **TX-Nachführung ohne Rücklesen durch VarAC:** Mit `TX_FOLLOWS_RX_VFO=1` liest der Proxy den VFO jetzt selbst etwa einmal pro Sekunde aus. Bis V5.06 bemerkte er das Drehen nur, wenn VarAC die Frequenz abfragte. Bei ausgeschaltetem **Read frequency** passierte deshalb nichts. Siehe [TX-Nachführung](#wählbar-d1tx-folgt-dem-vfo-knopf).
- **Sichtbarer Zustand:** Log und Proxy-Fenster zeigen jetzt, ob die TX-Nachführung ON oder OFF ist, und ein falscher Wert führt zu einer Warnung.
- **Auto-QSY beschrieben:** Das Format der VarAC-Datei `VarAC_auto_qsy_allowed_frequencies.conf` steht unter [Unbeaufsichtigtes Auto-QSY](#unbeaufsichtigtes-auto-qsy).

> **Getestet:** Die TX-Nachführung funktioniert an der Station von Lutz mit einem IC-9700, bestätigt am 1.1.2027 mit V5.07, mit SAT-Tracking REV. Mach deinen ersten Test, ohne zu senden. Rückmeldungen sind in [Issue #2](https://github.com/HB0TR/VarAC-QSY-CAT-Proxy-for-IC-9700/issues/2) willkommen.

### Test am Funkgerät (mit V5.05)

**Test am Funkgerät (31.12.2026):** V5.05 lief an einem IC-9700, nur auf Empfang und mit einem kleinen Test-Client anstelle von VarAC.

- **Anzeige beim Drehen am VFO-Knopf:** Der Proxy folgte dem Knopf und rundete auf 10 Hz, zum Beispiel 433,596077 MHz auf 433,596080 MHz, ohne `FA`-Antwort und ohne Abbruch.
- **TX-Nachführung:** Mit SAT-Tracking auf REV setzte der Proxy D1/TX bei D0/RX 433,597000 MHz auf 144,097000 MHz, etwa 2 bis 4 Sekunden nach dem Drehen.
- **QSY, Log, `LOG_ENABLED=0` und Beenden** funktionierten.
- **Neue Erkenntnis:** Mit SAT-Tracking auf **NOR** führt der IC-9700 D1/TX beim Drehen selbst nach. Siehe [TX-Nachführung](#wählbar-d1tx-folgt-dem-vfo-knopf).

> **Am Funkgerät weiterhin nicht getestet:** die Sperre der Nachführung während des Sendens, die Nachführung mit VarAC/VARA selbst, die Grenzen der Frequenzfenster und die Log-Rotation.

### Funktionen aus V5.05 bleiben erhalten

- **Anzeige beim Drehen am VFO-Knopf:** Im RF/10-Hz-Modus wird die an VarAC gemeldete Frequenz auf die nächsten 10 Hz gerundet. Eine VFO-Stellung zwischen zwei Schritten wird deshalb nicht mehr abgelehnt.
- **TX-Nachführung (wählbar, standardmässig aus):** Mit `TX_FOLLOWS_RX_VFO=1` folgt D1/TX, wenn du D0/RX mit dem VFO-Knopf des Funkgeräts verstellst.
- **Logdatei:** Sie wird nach Grösse rotiert, und `LOG_ENABLED=0` schaltet sie ab.

### RF/10-Hz-CAT-Modus aus V5.04 bleibt erhalten

Mit der Option `VARAC_CAT_RF_10HZ=1` kann VarAC bei 10'489 MHz anzeigen und QSY machen, während der Proxy den IC-9700 auf die RX-ZF bei 433 MHz und die zugehörige TX-ZF bei 144 MHz abstimmt. Verwende dazu den passenden [VarAC-CAT-Abschnitt](docs/VarAC-QO100-RF10Hz-CAT.ini) und setze in VarAC **Offset Hz auf 0**. Die CAT-Auflösung von 10 Hz teilt die elfstellige HF-Frequenz, damit sie in die fünf BCD-Bytes von Icom passt. Der Proxy rechnet sie wieder in Hz um und zieht `RX_CONVERTER_LO_HZ` ab.

Standard ist `0`, also die V5.03-kompatible ZF-Steuerung mit 1 Hz. Der neue Modus lehnt fehlerhafte HF-CAT-Befehle und solche ausserhalb des Fensters ab, statt sie an den IC-9700 weiterzugeben. Offline-Tests decken Umrechnung, Rücklesen und Sicherheitsgrenzen ab.

**Stand der Praxistests (28.09.2026):** Lutz hat das QSY im RF/10-Hz-Modus mit VarAC 15.0.18 und IC-9700 1.50 bestätigt, nachdem er beim Start von VarAC einmal die gespeicherte QO-100-Frequenz 10'489,595 MHz gewählt hatte. Bei ausgeschaltetem Rücklesen zeigt das Log einen gültigen absoluten Schreibbefehl `25 00` und danach einen Befehl für einen Slot höher. Der Proxy setzte D0/RX auf 433,597550 MHz und D1/TX auf 144,097550 MHz, beides vom Funkgerät bestätigt. Screenshots zeigen zuerst 10'489,595 MHz und nach dem QSY 10'489,597550 MHz. Lutz berichtet ausserdem, dass **Load last frequency** die manuelle Auswahl beim Start erspart und dass das regelmässige Rücklesen mit QSY über Auswahlliste und Slots funktioniert, sobald VarAC eine Startfrequenz hat. Wurde danach am VFO-Knopf des Funkgeräts gedreht, blieb die Frequenzanzeige in VarAC stehen. Der Proxy rundet die angezeigte Frequenz jetzt auf die nächsten 10 Hz, statt eine VFO-Stellung zwischen zwei 10-Hz-Schritten abzulehnen. Das ist die vermutete Ursache. Am 31.12.2026 funktionierte das an einem IC-9700 mit einem Test-Client; die Bestätigung mit VarAC selbst steht noch aus. Siehe [Issue #2](https://github.com/HB0TR/VarAC-QSY-CAT-Proxy-for-IC-9700/issues/2).

### CAT-Kompatibilität und Beenden aus V5.03 bleiben erhalten

V5.03 verbessert Kompatibilität und Programmablauf. Grundlage war die Rückmeldung einer Station mit Windows 10, VarAC 15.0.18 und IC-9700 1.50.

### CAT/QSY-Kompatibilität

Der Proxy protokolliert jedes eingehende CAT-Telegramm von VarAC und erkennt diese Icom-Formen zum Setzen der Frequenz:

- `25 00 + 5 BCD-Bytes`
- `25 01 + 5 BCD-Bytes`
- klassisch `05 + 5 BCD-Bytes`
- CI-V-Sendefrequenz `00 + 5 BCD-Bytes`

Erkannte Frequenzänderungen innerhalb des eingestellten RX-Fensters bei 433 MHz werden in den getesteten nativen SAT-Ablauf umgesetzt, der D0/RX und D1/TX gemeinsam setzt. Unbekannte CAT-Telegramme werden vor dem Weiterleiten protokolliert. So sind künftige Unterschiede in der Rig-Definition von VarAC in `QSY-CAT_Proxy.log` sichtbar.

Das Rücklesen der Frequenz unterstützt `03` sowie die Abfragen `25 00` und `25 01`. Im neuen RF/10-Hz-Modus wird die QO-100-HF in Einheiten von 10 Hz gemeldet, im bisherigen Modus die SAT-ZF von D0/RX in Einheiten von 1 Hz.

### Beenden zusammen mit VarAC

V5.03 beendet sich absichtlich immer, sobald VarAC die CAT-Verbindung schliesst. Dafür gibt es keinen INI-Schalter.

Bei einer CAT-Trennung macht der Proxy Folgendes:

1. Er schliesst den CAT-Socket von VarAC.
2. Er sendet zur Sicherheit ein natives SAT-`PTT OFF` (`1C 00 00`).
3. Er beendet die Hauptschleife.
4. Er schliesst die CAT/PTT-Ports und die serielle Schnittstelle zum IC-9700.
5. Das Startfenster kann sich normal schliessen.

Die Batch-Datei wartet nur nach einem Fehler auf eine Taste. Nach einem normalen Ende durch VarAC schliesst sich das Fenster von selbst.

### SAT-Initialisierung aus V5.02 bleibt erhalten

Bevor der Proxy Betriebsart oder Frequenz ändert, prüft er weiterhin SAT D0/D1. Liegt D0 auf 2 m und D1 auf 70 cm, tauscht er MAIN/SUB einmal mit `07 B0`, liest beide Seiten erneut und fährt nur fort, wenn D0 die RX-Seite auf 70 cm und D1 die TX-Seite auf 2 m ist.

## Datenfluss

```text
QO-100-Downlinkfrequenz in VarAC
        |
        | HF / 10 Hz in fünf CAT-BCD-Bytes
        v
QO-100-CAT-Einheiten RF/10 Hz
        |
        v
+------------------------------------------------+
| VarAC QSY-CAT Proxy V6.00                       |
|                                                |
| CAT/QSY: TCP 127.0.0.1:9701                    |
| PTT:     Hamlib-kompatibel TCP 127.0.0.1:4532  |
|                                                |
| SAT D0 / RX = HF - Konverter-LO (433 MHz ZF)   |
| SAT D1 / TX = D0 - 289.500 MHz                 |
| PTT = natives CI-V 1C 00 01 / 1C 00 00         |
+------------------------------------------------+
        |
        v
COM5 / 115200 / CI-V A2h
        |
        v
Icom IC-9700 im SATELLITE-Modus
        |
        +--> D0: 433 MHz Downlink, Empfang
        |
        +--> D1: 144 MHz Uplink, Senden,
             während D0 aktiv bleibt
```

## Getestetes Vollduplex-Verhalten

Der native SAT-Vollduplex-Betrieb von V5.03 wurde am IC-9700 der Station HBØTR mit diesem Verhalten bestätigt:

- `16 5A 01` schaltet den nativen SATELLITE-Modus ein.
- `07 D0` spricht die SAT-Seite Downlink/RX bei 433 MHz an.
- `07 D1` spricht die SAT-Seite Uplink/TX bei 144 MHz an.
- V5.03 prüft D0/D1 vor der Initialisierung und verwendet `07 B0` nur, wenn die beiden SAT-Bänder vertauscht sind.
- Beide SAT-Seiten lassen sich auf USB-D setzen:
  - `06 01 01`: USB
  - `1A 06 01 02`: DATA ein, Filter 2
- Der CI-V-Befehl `05` setzt die Frequenzen von D0 und D1 unabhängig voneinander.
- PTT verwendet nur `1C 00 01` und `1C 00 00`.
- Beim Senden auf 144 MHz blieb der Downlink bei 433 MHz aktiv, und das eigene Signal über QO-100 war hörbar.

## Was du brauchst

- Windows 10 oder Windows 11
- VarAC mit VARA SAT
- Icom IC-9700, per USB angeschlossen und in Windows als COM-Port sichtbar
- CI-V-Adresse `A2h` am IC-9700
- USB-CI-V mit 115200 Baud
- QO-100-Konverter mit rund 433 MHz RX-ZF und 144 MHz TX-ZF
- freien lokalen TCP-Port `9701` für CAT/QSY
- freien lokalen TCP-Port `4532` für Hamlib-kompatibles PTT

Ein virtuelles COM-Port-Paar ist nicht nötig.

## Schnellstart

Am einfachsten geht es mit dem Fenster: Lade das ZIP der neuesten Version von der Seite [Releases](https://github.com/HB0TR/VarAC-QSY-CAT-Proxy-for-IC-9700/releases/latest) herunter, entpacke es ganz und starte `Start_Proxy_GUI.bat`. Die Seite **Anleitung** führt dich durch die Einrichtung. Ohne Fenster gehst du so vor:

1. Lade dasselbe ZIP herunter und entpacke es.
2. Passe `RADIO_PORT` in `proxy_config.ini` an, falls der IC-9700 nicht an `COM5` hängt ([Port finden](#den-richtigen-com-port-finden)).
3. Prüfe in `proxy_config.ini` die Konverterwerte und `QO100_DL_RF_HZ`.
4. Starte `Start_VarAC_QSY-CAT_Proxy.bat`.
5. Der Proxy öffnet das Funkgerät, schaltet bei Bedarf den SATELLITE-Modus ein und prüft die Bandzuordnung D0/D1. Sind 2 m und 70 cm vertauscht, tauscht er MAIN/SUB mit `07 B0`. Dann setzt er beide SAT-Seiten auf USB-D, stellt auf Wunsch die Startfrequenzen ein und prüft das Ergebnis.
6. Erst nach erfolgreicher Initialisierung öffnet er den CAT-Port `9701` und den PTT-Port `4532`.
7. Starte VarAC / VARA SAT.
8. Für Anzeige und QSY bei 10 GHz richte zuerst den unten beschriebenen RF/10-Hz-CAT-Abschnitt und die Proxy-Option ein. Schalte erst danach in VarAC das Rücklesen der Frequenz ein.
9. Verwende für den ersten Sendetest die kleinste sichere Steuerleistung und prüfe die ganze Konverterkette.

Schliesst VarAC später die CAT-Verbindung, beendet sich V6.00 von selbst.

## Grafische Oberfläche

`Start_Proxy_GUI.bat` öffnet ein Fenster für den Proxy. Installieren musst du nichts: Es verwendet Windows PowerShell 5.1, das der Proxy ohnehin braucht. Das Fenster gibt es auf Deutsch und Englisch.

<img src="docs/images/gui-betrieb.png" alt="Fenster des Proxys mit Frequenzen, Verbindungen und letzten Ereignissen" width="80%">

*Automatischer Test mit simuliertem Funkgerät, darum mit anderen Netzwerkports.*

- **Betrieb:** startet und stoppt den Proxy, startet VarAC, solange es nicht läuft, und zeigt die Frequenzen, die Verbindungen zu Funkgerät und VarAC und ob das Funkgerät sendet. RX liest der Proxy etwa einmal pro Sekunde aus, solange nicht gesendet wird. Drehst du RX am Funkgerät, kann dieses TX selbst mitführen (SAT-Tracking). Bleibt RX danach zwei Sekunden gleich, liest der Proxy TX einmal aus. Dafür wählt er kurz die TX-Seite, was am Display des Funkgeräts zu sehen ist. Klappt das Auslesen nicht, bittet dich das Fenster, TX am Funkgerät abzulesen. Die Bereichsprüfung des Proxys vor dem Senden verwendet den ausgelesenen Wert. Das ist am IC-9700 getestet, auch mit verbundenem VarAC.
- **Startprüfung:** prüft Windows PowerShell, Einstellungen, COM-Port, Netzwerkports, Frequenzen, die Rig-Definition in VarAC, die Einstellungen in VarAC und die Startreihenfolge. Die Dateien von VarAC werden für die Prüfung der Einstellungen nur gelesen. Du bekommst einen Hinweis, wenn VarAC noch einen anderen Proxy startet oder wenn Adresse, Port, Rig oder Offset nicht passen. Wo es geht, behebt ein Knopf das Problem. Der COM-Port wird dabei nicht geöffnet. **USB SEND** liest der Proxy beim Start selbst am Funkgerät aus.
- **Einstellungen:** alle Optionen aus `proxy_config.ini`: Funkgerät, Frequenzen, Verhalten, Logdatei, Verbindung zu VarAC und erlaubter Frequenzbereich. Ganz unten steht die Lightning-Adresse für freiwillige Spenden, auch als QR-Code. Unten links im Fenster führt ein Link auf diese Projektseite. Falsche Eingaben werden abgelehnt. Auf Wunsch startet das Programm auch VarAC automatisch, sobald das Funkgerät bereit ist. Dafür wählst du VarAC.exe oder eine Verknüpfung aus. Kommentare in der Datei bleiben stehen.
- **Log:** die Meldungen des Proxys mit Filter, dazu ein Knopf für den Programmordner und ein Paket für eine Fehlermeldung. Das Paket wird nur gespeichert, nicht verschickt.
- **Anleitung:** die Bedienung Schritt für Schritt, von der Einrichtung bis zur Hilfe bei Problemen. Sie braucht kein Internet.

**Desktop:** **Symbol auf Desktop anlegen** in den Einstellungen legt eine Verknüpfung zu `Start_Proxy_GUI.bat` auf den Desktop, auch wenn OneDrive ihn verwaltet. Ist schon eine da, wird sie erneuert. Nach einem Update passt sie weiterhin. Verschiebst du den Programmordner, leg sie neu an.

**SAT-Tracking:** Ist TX nach dem Drehen nicht mitgelaufen, steht unter den Frequenzen der Hinweis, das Tracking am Funkgerät auf **NOR** zu stellen. Auslesen oder setzen lässt es sich nicht, im CI-V Reference Guide von Icom (Ausgabe Oktober 2019) steht dafür kein Befehl. Mit `TX_FOLLOWS_RX_VFO=1` erscheint der Hinweis nicht, weil der Proxy TX dann selbst nachführt. Der Hinweis ist nur automatisch getestet.

**Oben rechts:** Der Knopf **EN** oder **DE** wechselt die Sprache. **Minimieren** legt das Fenster in die Taskleiste, der Proxy läuft weiter.

**Stoppen:** Bevor der Proxy endet, schaltet er den Sender aus (`1C 00 00`) und wartet auf die Bestätigung. Das geschieht auch, wenn du das Fenster schliesst. Nachgefragt wird dabei nur, wenn VarAC verbunden ist. Beendet VarAC die CAT-Verbindung, stoppt der Proxy wie bisher von selbst; das Fenster bleibt offen.

**Updates:** Beim Start fragt das Fenster auf GitHub nach einer neueren Version, das lässt sich ausschalten. Eingesetzt wird sie nur nach einem Klick. Läuft der Proxy, schaltet er zuerst den Sender aus und stoppt. Ist VarAC noch verbunden, fragt das Fenster vorher nach. Der Download wird mit der veröffentlichten Prüfsumme verglichen, die bisherigen Dateien werden in `_OLD` gesichert, und `proxy_config.ini` bleibt unverändert. Vor dem Ersetzen prüft das Programm, ob die neue Version auf deinem Computer startet. Danach startet sie von selbst. Der Eintrag in VarAC stimmt weiterhin, weil der Ordner gleich bleibt. Ein offenes Fenster fragt alle zwölf Stunden erneut nach.

`Start_VarAC_QSY-CAT_Proxy.bat` funktioniert weiterhin, ganz ohne Fenster.

> **Am 1.1.2027 an einem IC-9700 mit VarAC 17.1.9 und VARA SAT 4.4.5 getestet (IF/1-Hz-Modus, `VARAC_CAT_RF_10HZ=0`):** Startprüfung, Start von VarAC mit dem Knopf und automatisch, 25 Frequenzwechsel aus VarAC, 4 Aussendungen, RX- und TX-Anzeige beim Drehen am VFO und das Ende des Proxys beim Schliessen von VarAC. Noch nicht getestet: das Fenster mit dem 10-GHz-Modus und mit `TX_FOLLOWS_RX_VFO=1`. Das Update aus dem Fenster von V5.08-beta auf V5.08-beta2 hat am 2.1.2027 mit dem echten Release geklappt. Später dazugekommen und nur automatisch getestet: der Start aus dem Applications Launcher von VarAC und **In VarAC eintragen**. Mach deinen ersten Test, ohne zu senden.

## VarAC einrichten

Die Menü- und Feldnamen stehen hier so, wie VarAC sie auf Englisch anzeigt.

### Application Launcher

Wähle **VARA SAT** als Modem-Anwendung.

Mit dem Fenster gibt es zwei Wege. Beide kannst du auch zusammen einrichten, doppelt startet nichts:

1. **Das Fenster startet VarAC:** mit dem Knopf **VarAC starten** oder automatisch (Einstellungen).
2. **VarAC startet das Fenster:** Trag im Applications Launcher die Datei `Start_Proxy_GUI_from_VarAC.bat` mit dem ganzen Pfad ein. Den Pfad kannst du in den Einstellungen des Fensters kopieren. Setze **Wait time** auf 5 Sekunden und die Haken **Enable** und oben **Enable applications launcher**. **Restart if active** bleibt leer. Das Fenster öffnet sich, und der Proxy startet ohne Klick. Ist es schon offen, startet dort nur der Proxy.

   Das Programm kann den Eintrag auch selbst machen: Der Knopf **In VarAC eintragen** zeigt zuerst, was sich in welcher Datei ändert. Geschrieben wird erst nach **Ja, eintragen**, nur bei geschlossenem VarAC und mit einer Sicherung jeder geänderten Datei daneben. Ein älterer Proxy wird dabei ersetzt, andere Einträge bleiben. Mit **Im Editor öffnen** machst du es von Hand.

Ein älterer Proxy darf im Applications Launcher nicht mehr eingetragen sein. Die Abbildung zeigt den Betrieb ohne Fenster.

<a href="docs/images/application-launcher.jpg"><img src="docs/images/application-launcher.jpg" alt="Einstellungen im Application Launcher von VarAC" width="100%"></a>

### Frequenzsteuerung: QO-100-Modus RF/10 Hz (empfohlen für die 10-GHz-Anzeige)

1. Hänge den Abschnitt aus [`docs/VarAC-QO100-RF10Hz-CAT.ini`](docs/VarAC-QO100-RF10Hz-CAT.ini) an die `VarAC_cat_commands.ini` deiner **installierten** VarAC-Version an. Die vorhandenen Rig-Abschnitte bleiben stehen.
2. Setze in `proxy_config.ini` `VARAC_CAT_RF_10HZ=1` und lass für diesen Konverter `RX_CONVERTER_LO_HZ=10056000000`.
3. Wähle in VarAC den neuen Rig-Namen und diese Einstellungen:

```text
Frequency control: CAT
Rig:               IC-9700 QO-100 Proxy RF 10Hz
CAT connection:    TCP
Host:              127.0.0.1
Port:              9701
Mode:              USB-D
Offset Hz:         0
Load last frequency: ON, oder nach dem Start von VarAC einmal die QO-100-Voreinstellung wählen
Read frequency:    ON, alle 2 Sekunden; VFO-Knopf mit Test-Client bestätigt
```

Eingegeben und angezeigt wird die Downlinkfrequenz als **HF**, zum Beispiel 10'489,595 MHz. Der neue CAT-Abschnitt verwendet `SetFreqVfoA_hz_res=10` und `ReadFreqVfoA_Result_hz_res=10`. In beiden Richtungen stehen also Einheiten von 10 Hz in den zehn BCD-Ziffern von Icom. Die Umrechnung macht der Proxy:

```text
VarAC HF 10,489.595 MHz / 10 Hz = 1,048,959,500 CAT-Einheiten
Proxy RX-ZF = 10,489.595 MHz - 10,056.000 MHz = 433.595 MHz
Proxy TX-ZF = 433.595 MHz - 289.500 MHz = 144.095 MHz
```

Trag in diesem Modus in VarAC bei Offset Hz nicht `-10056000000` ein. Die Hilfe von VarAC warnt davor, Offset und Rücklesen gleichzeitig zu verwenden. Logs aus der Praxis zeigten zudem ungültige BCD-Bytes beim QSY mit der bisherigen CAT-Definition (10 Stellen, 1 Hz). Den LO des Konverters berücksichtigt der Proxy über `RX_CONVERTER_LO_HZ`. `QO100_DL_RF_HZ` legt unabhängig davon die Startfrequenz fest, bevor sich VarAC verbindet.

Für die 10-GHz-Anzeige braucht es **beides**: `VARAC_CAT_RF_10HZ=1` in `proxy_config.ini` und den passenden Abschnitt in `VarAC_cat_commands.ini`, der als Rig gewählt ist. Lutz hat diese Kombination mit V5.06 bestätigt.

### Unbeaufsichtigtes Auto-QSY

VarAC nimmt eine QSY-Einladung nur dann ohne dein Zutun an, wenn Auto-QSY in VarAC erlaubt ist und die Zielfrequenz in einem Bereich aus `VarAC_auto_qsy_allowed_frequencies.conf` liegt. Sonst lehnt VarAC die Einladung ab, oder es erscheint kein Countdown. Der Proxy ist an dieser Prüfung nicht beteiligt.

Jede Frequenz muss vollständig bis auf 1 Hz dastehen, mit einem Punkt nach jeweils drei Stellen:

| Eintrag | Ergebnis |
|---|---|
| `10.489.540.000` | richtig: 10'489,540 MHz |
| `10.489.540` | falsch: Die letzten drei Stellen fehlen |

Mit diesen Bereichen funktionierte der unbeaufsichtigte Betrieb an der Station von Lutz (RF/10-Hz-Modus):

```text
10.489.540.000-10.489.740.000
10.489.760.000-10.489.845.000
10.489.875.000-10.489.985.000
```

Sie lassen die Baken und den Bereich um die Notfunkfrequenz aus. Sie sind ein Beispiel und kein Bandplan: Vergleiche sie mit den aktuellen [Richtlinien der AMSAT-DL](https://amsat-dl.org/en/p4-a-nb-transponder-bandplan-and-operating-guidelines) und mit deiner Lizenz. Die Werte sind Dial-Frequenzen, und laut Kommentar in der Datei belegt VARA darüber weitere 1,75 kHz. Eine Dial-Frequenz am oberen Ende eines Bereichs reicht also darüber hinaus. Setze das obere Ende bei Bedarf tiefer.

Unbeaufsichtigt heisst, dass die Station ohne dich sendet. Prüfe zuerst in deiner Anwesenheit, ob QSY, TX-Frequenz und PTT richtig funktionieren.

### Bisheriger ZF/1-Hz-Modus, kompatibel mit V5.03

Mit `VARAC_CAT_RF_10HZ=0` behältst du den ursprünglichen CAT-Abschnitt `Icom IC-9700` von VarAC. Er überträgt die ZF bei 433 MHz in Einheiten von 1 Hz. Dieser Modus rechnet die HF im CAT-Weg **nicht** um, VarAC muss also die tatsächliche ZF senden. Die bisherige Einstellung Offset Hz bei 10 GHz ist für zuverlässiges Slot-QSY nicht bestätigt und kein Ersatz für den RF/10-Hz-Abschnitt.

### PTT-Steuerung

```text
PTT configuration: Hamlib
Host:              localhost
Port:              4532
```

Der Proxy nimmt die Hamlib-Befehle `T 1` und `T 0` entgegen.

<a href="docs/images/varac-rig-control.jpg"><img src="docs/images/varac-rig-control.jpg" alt="RIG Control in VarAC für den IC-9700-Proxy" width="100%"></a>

## IC-9700 mit V6.00

V6.00 ist für den **nativen SATELLITE-Modus** gebaut.

```text
SATELLITE-Modus:       ON
D0 / Downlink / RX:    433 MHz ZF, USB-D
D1 / Uplink / TX:      144 MHz ZF, USB-D
CI-V-Adresse:          A2h
USB-CI-V-Baudrate:     115200
```

Der Proxy stellt SATELLITE-Modus und USB-D selbst ein. Die serielle Schnittstelle öffnet er so:

```text
Data:      8N1
Handshake: none
DTR, RTS:  LOW, nach der Prüfung von USB SEND dann HIGH
```

> **USB SEND:** Der IC-9700 kann DTR oder RTS eines USB-Ports zum Tasten des Senders verwenden. Der Proxy öffnet seinen Port deshalb mit beiden Leitungen auf LOW und liest **USB SEND** über CI-V aus (`1A 05 01 20`). Steht es auf USB (A), also auf dem Port des Proxys, stoppt er und sagt dir, was du umstellen musst. Meldet das Funkgerät die Einstellung nicht, bleiben beide Leitungen LOW. Am sichersten ist OFF; der Proxy schaltet den Sender über CI-V und braucht USB SEND nicht. Ob der Windows-Treiber die Leitungen beim Öffnen kurz bewegt, ist nicht gemessen. Stell USB SEND darum auf OFF, wenn du es nicht brauchst. Diese Prüfung lief bisher nur mit simuliertem Funkgerät.

### Den richtigen COM-Port finden

Über USB erscheint der IC-9700 in Windows als zwei COM-Ports. Der Proxy braucht den CI-V-Port, normalerweise USB (A). Öffne im Geräte-Manager die Eigenschaften der beiden Ports und schau unter **Details > Geräteinstanzpfad** nach: Der Pfad von USB (A) endet auf `_A`. Trage diese COM-Nummer als `RADIO_PORT` ein.

## Proxy einstellen

Standardinhalt von `proxy_config.ini`:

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

Die Kommentare in der Datei selbst sind englisch. Das bedeuten die Einstellungen:

| Einstellung | Bedeutung |
|---|---|
| `LISTEN_HOST`, `LISTEN_PORT` | Adresse und Port für CAT/QSY von VarAC |
| `HAMLIB_HOST`, `HAMLIB_PORT` | Adresse und Port für PTT von VarAC |
| `RADIO_PORT`, `BAUD`, `CIV_ADDRESS` | COM-Port, Baudrate und CI-V-Adresse des IC-9700 |
| `RX_TX_DELTA_HZ` | Abstand zwischen RX-ZF und TX-ZF |
| `STARTUP_SET_FREQUENCIES` | `1` stellt beim Start die Frequenzen ein, `0` lässt sie unverändert |
| `QO100_DL_RF_HZ` | QO-100-Downlinkfrequenz beim Start, in Hz |
| `RX_CONVERTER_LO_HZ` | LO des Empfangskonverters, in Hz |
| `VARAC_CAT_RF_10HZ` | `1` für den RF/10-Hz-Modus, `0` für den bisherigen ZF/1-Hz-Modus |
| `TX_FOLLOWS_RX_VFO` | `1` führt D1/TX dem VFO-Knopf nach, `0` nicht |
| `RX_IF_MIN_HZ`, `RX_IF_MAX_HZ` | Sicherheitsfenster der RX-ZF |
| `TX_IF_MIN_HZ`, `TX_IF_MAX_HZ` | Sicherheitsfenster der TX-ZF |
| `IGNORE_VARAC_MODE_COMMANDS` | `1` gibt Betriebsart-Befehle von VarAC nicht ans Funkgerät weiter |
| `LOG_ENABLED`, `LOG_FILE` | Logdatei ein oder aus, und ihr Name |
| `LOG_MAX_SIZE_MB`, `LOG_BACKUP_COUNT` | Grösse, ab der rotiert wird, und Anzahl alter Dateien |

### Berechnung der Startfrequenz

Mit dieser Einstellung:

```ini
STARTUP_SET_FREQUENCIES=1
```

rechnet der Proxy:

```text
D0/RX-ZF = QO100_DL_RF_HZ - RX_CONVERTER_LO_HZ
D1/TX-ZF = D0/RX-ZF - RX_TX_DELTA_HZ
```

Mit den Standardwerten:

```text
QO100_DL_RF_HZ      = 10,489.595 MHz
RX_CONVERTER_LO_HZ  = 10,056.000 MHz
D0/RX-ZF             =    433.595 MHz
RX_TX_DELTA_HZ       =    289.500 MHz
D1/TX-ZF             =    144.095 MHz
```

Die HF steht als **ganze Zahl in Hz** in der Datei (`10489595000`). So gibt es keine Verwechslung beim Dezimaltrennzeichen.

Mit dieser Einstellung:

```ini
STARTUP_SET_FREQUENCIES=0
```

behält der IC-9700 beim Start seine vorhandenen SAT-Frequenzen. Sicherheitsfenster und USB-D werden trotzdem geprüft.

Das Hilfsskript `tools/Test_QO100_Startup_Frequency_Config_HB0TR.ps1` prüft die Berechnung aus der INI-Datei, ohne den COM-Port zu öffnen oder das Funkgerät zu verstellen.

## QSY-Ablauf

Für jedes gültige QSY von VarAC innerhalb des eingestellten RX-Fensters bei 433 MHz sendet V6.00:

```text
07 D0       SAT D0/RX wählen
05 ...      gewünschte RX-ZF setzen
07 D1       SAT D1/TX wählen
05 ...      RX-ZF - 289.500 MHz setzen
07 D0       zurück auf D0/RX
```

Das Setzen von D0 und D1 wurde im SATELLITE-Modus einzeln getestet. Die jeweils andere Seite verstellte sich dabei nicht.

### Wählbar: D1/TX folgt dem VFO-Knopf

Standardmässig setzt der Proxy D1/TX nur beim Start und bei einem QSY von VarAC. Was beim Drehen am VFO-Knopf des IC-9700 passiert, hängt vom SAT-Tracking des Funkgeräts ab (**NOR/REV** auf dem Display):

- **NOR:** Das Funkgerät bewegt D1/TX zusammen mit D0/RX. Du brauchst diese Option normalerweise nicht.
- **REV:** Das Funkgerät bewegt D1/TX in die Gegenrichtung, und der Uplink passt nicht mehr.

Steht das Tracking nicht auf NOR, lass den Proxy D1/TX korrigieren:

```ini
TX_FOLLOWS_RX_VFO=1
```

- Der Proxy liest den VFO selbst etwa einmal pro Sekunde aus, solange das CAT von VarAC verbunden ist und VarAC kein PTT aktiviert hat. **Read frequency** darf in VarAC ein- oder ausgeschaltet sein; du brauchst es nur für die Anzeige in VarAC.
- Beim Start muss im Log `TX FOLLOW: ON` stehen. Steht dort `OFF`, fehlt die Option in der `proxy_config.ini` im Ordner des Proxys, oder sie hat einen anderen Wert.
- D1/TX folgt nach zwei gleichen Messungen, also etwa 1 bis 3 Sekunden nach dem Drehen. **Warte vor dem Senden auf die Logzeile `TX FOLLOW: SAT D0/RX ...`.** Bis dahin steht D1/TX noch auf der alten Frequenz.
- Es wird nichts geschrieben, wenn D1/TX bereits passt, wenn eine der beiden Frequenzen ausserhalb ihres Sicherheitsfensters liegt oder wenn das Funkgerät gerade sendet oder die Abfrage des Sendezustands (`1C 00`) nicht beantwortet.
- Wählst du am Funkgerät D1/TX (SUB), lässt das eigene Auslesen des Proxys diese Auswahl stehen. Das Rücklesen durch VarAC (**Read frequency** ON) schaltet immer auf D0/RX zurück.
- Bei `STARTUP_SET_FREQUENCIES=0` wird auch ein beibehaltenes D1/TX angeglichen, das nicht zu `RX - RX_TX_DELTA_HZ` passt.

Diese Option wurde an einem IC-9700 bestätigt, aber nur auf Empfang, mit V5.05 und mit einem Test-Client, der die Frequenz abfragte. Das eigene Auslesen des Proxys und die Sperre während des Sendens wurden bisher nur mit einem simulierten Funkgerät getestet. Mach den ersten Test, ohne zu senden.

### CAT-Befehle von VarAC, die V6.00 annimmt

Im bisherigen ZF-Modus nimmt V6.00 dieselben neuen und klassischen Icom-Frequenzbefehle an wie V5.03. Im RF/10-Hz-Modus werden nur korrekt aufgebaute Befehle angenommen, die im RX-Sicherheitsfenster liegen:

```text
25 00 <5 BCD-Bytes>   VFO/Frequenz setzen
25 01 <5 BCD-Bytes>   andere VFO-Auswahl
05    <5 BCD-Bytes>   Frequenz setzen, klassisch
00    <5 BCD-Bytes>   CI-V-Form «Frequenz senden»
03                    aktuelle D0/RX-Frequenz lesen
25 00                 VFO/Frequenz lesen
25 01                 andere Auswahl zum Lesen
```

Jedes eingehende CAT-Telegramm steht im Log mit `VARAC CAT RX:`. Ein erkanntes QSY wird zusätzlich als `VARAC CAT SET FREQ ...` protokolliert, danach folgt der normale SAT-QSY-Ablauf in fünf Schritten.

## PTT-Ablauf

Die PTT-Steuerung im nativen SAT-Vollduplex ist bewusst einfach:

```text
PTT ON:   1C 00 01
PTT OFF:  1C 00 00
```

Für PTT werden weder `07 D0/D1` noch der Tausch `07 B0` (XCHG) verwendet.

## USB-D und Betriebsart-Befehle von VarAC

V6.00 setzt beide SAT-Seiten mit dem getesteten klassischen CI-V-Ablauf auf USB-D:

```text
06 01 01
1A 06 01 02
```

Danach prüft der Proxy durch Rücklesen, ob USB und DATA eingeschaltet sind.

Lass diese Einstellung stehen:

```ini
IGNORE_VARAC_MODE_COMMANDS=1
```

Den Icom-Betriebsartbefehl `0x26` von VarAC bestätigt der Proxy selbst, statt ihn ans Funkgerät weiterzugeben. So bleibt der geprüfte USB-D-Zustand erhalten, und der Proxy ist nicht darauf angewiesen, dass `0x26` im SATELLITE-Modus des IC-9700 funktioniert.

## Sicherheit beim Start

Bevor V6.00 die CAT/PTT-Ports öffnet, prüft es:

- Der SATELLITE-Modus ist eingeschaltet.
- D0/D1 enthalten das erwartete Bandpaar 70 cm / 2 m. War es vertauscht, wird es mit `07 B0` korrigiert.
- D0/RX steht auf USB-D.
- D1/TX steht auf USB-D.
- D0/RX liegt im eingestellten Sicherheitsfenster der RX-ZF.
- D1/TX liegt im eingestellten Sicherheitsfenster der TX-ZF.
- Ist das Setzen der Startfrequenz eingeschaltet, werden genau die gewünschten Werte zurückgelesen.
- D0/RX wird nach dem Schreiben von D1/TX nochmals geprüft.

Schlägt die Initialisierung fehl, bleiben die CAT/PTT-Ports geschlossen.

## Erwartete Log-Ausgabe

Der Proxy schreibt seine Meldungen auf Englisch. Ein erfolgreicher Start mit der Standardfrequenz enthält ähnliche Zeilen wie:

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

Ein erfolgreiches QSY sieht etwa so aus:

```text
SAT QSY 1/5 select D0/RX (07 D0) ... OK (FB)
SAT QSY 2/5 set D0/RX frequency (05) ... OK (FB)
SAT QSY 3/5 select D1/TX (07 D1) ... OK (FB)
SAT QSY 4/5 set D1/TX frequency (05) ... OK (FB)
SAT QSY 5/5 select D0/RX again (07 D0) ... OK (FB)
FREQ: SAT D0/RX 433.595000 MHz | SAT D1/TX 144.095000 MHz
```

Ein erfolgreicher PTT-Zyklus sieht etwa so aus:

```text
HAMLIB RX: T 1
PTT TX ON (1C 00 01) ... OK (FB)
PTT = TX | native SAT full-duplex active.

HAMLIB RX: T 0
PTT TX OFF (1C 00 00) ... OK (FB)
PTT = RX | D0/downlink remains the receive side.
```

## Update von V5.04, V5.05 oder V5.06

Eine vorhandene `proxy_config.ini` funktioniert weiter. Ohne die neuen Optionen bleibt die TX-Nachführung aus, und das Log bleibt eingeschaltet, mit Rotation bei 10 MB. Möchtest du das ändern, kopiere die neuen Optionen aus der mitgelieferten `proxy_config.ini`.

## Update von V5.03

V6.00 behält die SAT-Bandzuordnung, die Vollduplex-Steuerung und das Beenden über CAT aus V5.03. Vorhandene Konfigurationen ohne `VARAC_CAT_RF_10HZ` laufen im bisherigen ZF/1-Hz-Modus weiter. Für Anzeige und QSY bei 10 GHz verwende den passenden RF/10-Hz-CAT-Abschnitt und setze die neue INI-Option auf `1`.

Darauf solltest du achten:

- Im RF/10-Hz-Modus muss Offset Hz in VarAC `0` sein. Lade beim Start eine gespeicherte Frequenz oder wähle einmal die QO-100-Voreinstellung. Laut Praxisbericht funktioniert das regelmässige Rücklesen mit QSY über Voreinstellung und Slots. Die Anzeige beim Drehen am VFO-Knopf (auf 10 Hz gerundet) wurde an einem IC-9700 mit einem Test-Client bestätigt, noch nicht mit VarAC selbst.
- Der Proxy prüft RF/10-Hz-Schreibbefehle gegen beide ZF-Sicherheitsfenster und lehnt unbekannte Frequenzformen ab.
- Startdatei und Konfiguration tragen im Kopf V6.00.

Kommst du direkt von V5.00 oder V5.01, lies auch die oben beschriebene Einrichtung des nativen SATELLITE-Modus.

## Sicherheit

Der Proxy steuert ein echtes Funkgerät und kann den Sender einschalten.

Vor dem ersten Sendetest:

- Prüfe, dass USB SEND nicht auf DTR oder RTS von USB (A) steht, am besten stellst du es auf OFF.
- Reduziere die Steuerleistung des IC-9700 auf einen Wert, der für den Aufwärtskonverter sicher ist.
- Prüfe die TX-ZF bei 144 MHz und die zulässige Eingangsleistung des Konverters.
- Prüfe, ob der Downlink bei 433 MHz weiterhin richtig zugeordnet ist.
- Verwende wo sinnvoll einen Dummyload oder einen geeigneten Testaufbau.
- Vergewissere dich, dass PTT OFF den Sender zuverlässig wieder auf Empfang schaltet.
- Halte die örtlichen Amateurfunkvorschriften und die Regeln zur HF-Sicherheit ein.

## Fehlersuche

Siehe [docs/TROUBLESHOOTING.de.md](docs/TROUBLESHOOTING.de.md).

Der Proxy schreibt `QSY-CAT_Proxy.log` in den Ordner des Skripts. Git ignoriert diese Datei absichtlich.

### Logdatei ausschalten

Mit `LOG_ENABLED=0` wird keine Logdatei geschrieben. Die Meldungen erscheinen weiterhin im Proxy-Fenster, und vorhandene Logdateien bleiben unverändert. Standard ist `1`. Schalte das Log wieder ein, bevor du einen Fehler nachstellst, den du melden möchtest.

### Log-Rotation

Erreicht das Log `LOG_MAX_SIZE_MB` (Standard 10), wird es in `QSY-CAT_Proxy.1.log` umbenannt und ein neues begonnen. Ältere Dateien rücken weiter auf `.2.log`, `.3.log` und so fort. `LOG_BACKUP_COUNT` (Standard 5) alte Dateien bleiben erhalten, die älteste wird gelöscht. Mit den Standardwerten belegt das Log höchstens rund 60 MB. Das entspricht etwa vier Tagen Dauerbetrieb mit Rücklesen alle 2 Sekunden, geschätzt aus der Länge der Logzeilen.

Beim Rotieren werden keine Logzeilen gefiltert oder gekürzt. `LOG_MAX_SIZE_MB=0` schaltet die Rotation aus. Fehlen diese Optionen in einer vorhandenen `proxy_config.ini`, gelten die Standardwerte. Ist eine Datei durch ein anderes Programm gesperrt, schreibt der Proxy in die aktuelle Datei weiter und versucht es nach einer Minute erneut.

## Projektdateien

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

Dateien mit der Endung `.de.md` sind die deutschen Fassungen. Bei Abweichungen gilt die englische Fassung.

## Lizenz

MIT-Lizenz, siehe [LICENSE](LICENSE).

## Autor

**HBØTR Stefan Franz**  
https://www.qrz.com/db/HB0TR

## Quellen

- VarAC: https://www.varac-hamradio.com/
- Anleitung zu den CAT-Befehlen in VarAC (englisch): https://www.varac-hamradio.com/post/rig-control-cat-command-file-cat-customization-guide
- Icom IC-9700 CI-V Reference Guide (englisch): https://www.icomjapan.com/support/manual/2161/
- Produktseite des Icom IC-9700 (englisch): https://www.icomjapan.com/lineup/products/IC-9700/
- Kuhne electronic: https://www.kuhne-electronic.com/

## Haftungsausschluss

Für den Amateurfunkbetrieb gelten deine örtlichen Vorschriften und deine Lizenz. Du bist selbst verantwortlich für HF-Sicherheit, Frequenzgenauigkeit, Steuerleistung, belegte Bandbreite und rechtmässigen Betrieb. Diese Software wird ohne Gewährleistung bereitgestellt. Teste sie sorgfältig an deiner eigenen Station, bevor du dich darauf verlässt.
