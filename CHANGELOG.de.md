# Änderungen

[English](CHANGELOG.md) | **Deutsch**

Hier stehen alle wichtigen Änderungen an diesem Projekt.

## V6.00 - 2027-01-02

V6.00 ist die fertige Version der Betas von V5.08 und arbeitet wie V5.08-beta5. Die Anleitung im Fenster erklärt jetzt jeden Knopf, jede Einstellung und jede Prüfung. Alle Änderungen stehen in den Abschnitten zu V5.08-beta bis V5.08-beta5.

### Neu seit V5.07
- Grafische Oberfläche auf Deutsch und Englisch, Start mit `Start_Proxy_GUI.bat`: Start und Stopp, Frequenzen, Verbindungen, Startprüfung, Einstellungen, Log und Anleitung. Installieren muss man nichts. Der Proxy läuft weiterhin auch ohne das Fenster.
- Das Fenster kann VarAC starten, oder VarAC startet das Fenster.
- Updates von GitHub nach einem Klick, mit Prüfung und Sicherung der bisherigen Version.
- Der Proxy liest USB SEND bei jedem Start am Funkgerät aus und startet nicht, wenn diese Einstellung den Sender tasten könnte.
- Sauberer Stopp: Zuerst geht der Sender aus, dann endet der Proxy.

### Getestet
- An einem IC-9700 mit VarAC 17.1.9 und VARA SAT 4.4.5 (IF/1-Hz-Modus): Fenster, Startprüfung, Start von VarAC, 25 Frequenzwechsel, 4 Aussendungen, RX- und TX-Anzeige, Ende mit VarAC. Das war vor V5.08-beta.
- Nur automatisch mit simuliertem Funkgerät: Start aus dem Applications Launcher von VarAC, **In VarAC eintragen**, Schutz gegen ein zweites Fenster, Hinweis zum SAT-Tracking.
- Noch nicht am Gerät getestet: das Fenster mit dem 10-GHz-Modus und mit `TX_FOLLOWS_RX_VFO=1`. Mach den ersten Test, ohne zu senden.

## V5.08-beta5 - 2027-01-02

**Beta.** Der Proxy selbst arbeitet wie in V5.08-beta4.

### Neu
- Link «Projekt auf GitHub» unten links im Fenster.

### Geändert
- Der Text zur Lightning-Adresse bittet darum, als Notiz «VarAC-Proxy» anzugeben.

## V5.08-beta4 - 2027-01-02

**Beta.** Der Proxy selbst arbeitet wie in V5.08-beta3. Die Änderung im Fenster ist bisher nur automatisch geprüft.

### Geändert
- «Jetzt aktualisieren» ist auch bei laufendem Proxy zu sehen. Beim Klick stoppt zuerst der Proxy, dann läuft das Update. Ist VarAC noch verbunden, fragt das Programm vorher nach.

## V5.08-beta3 - 2027-01-02

**Beta.** Der Proxy selbst arbeitet wie in V5.08-beta2. Neu ist nur etwas im Fenster, und das ist bisher nur automatisch geprüft.

### Neu
- Seite «Anleitung» im Fenster, auf Deutsch und Englisch: Einrichtung, VarAC, Betrieb, alle Seiten des Programms, Updates und Hilfe bei Problemen.
- Hinweis im Fenster, wenn TX beim Drehen nicht mitgelaufen ist: SAT-Tracking am Funkgerät auf NOR stellen.
- Knopf «Symbol auf Desktop anlegen» in den Einstellungen. Das Programm hat jetzt ein eigenes Symbol.
- Die Lightning-Adresse steht in den Einstellungen auch als QR-Code. Ein kleiner Link unten rechts im Fenster führt dorthin.

### Getestet
- Das Update aus dem Fenster von V5.08-beta auf V5.08-beta2 hat am 2.1.2027 mit dem echten Release geklappt.

## V5.08-beta2 - 2027-01-02

**Beta.** Die Funktionen sind dieselben wie in V5.08-beta, neu ist nur die Versionsnummer. Diese Version dient dazu, das Update aus dem Fenster mit einem echten Release zu testen. Was am IC-9700 und was nur automatisch geprüft wurde, steht im Abschnitt zu V5.08-beta.

## V5.08-beta - 2027-01-02

**Beta.** Am IC-9700 mit VarAC 17.1.9 und VARA SAT 4.4.5 geprüft (IF/1-Hz-Modus): Fenster, Startprüfung, Start von VarAC mit Knopf und automatisch, 25 Frequenzwechsel, 4 Aussendungen, RX- und TX-Anzeige, Ende mit VarAC.

**Nur automatisch mit simuliertem Funkgerät und Kopien der VarAC-Dateien geprüft:** Start aus dem Applications Launcher von VarAC, Schutz gegen ein zweites Fenster, **In VarAC eintragen** und das Update mit Neustart. **Noch nicht am Gerät geprüft:** das Fenster mit dem 10-GHz-Modus und mit `TX_FOLLOWS_RX_VFO=1`. Mach den ersten Test, ohne zu senden.

### Neu
- Grafische Oberfläche in Windows PowerShell, Start mit `Start_Proxy_GUI.bat`, auf Deutsch und Englisch: Start und Stopp, Frequenzen, Verbindungen, Startprüfung, Einstellungen, Log und Updates von GitHub nach einem Klick. Installieren muss man nichts. An einem IC-9700 mit VarAC 17.1.9 im IF/1-Hz-Modus getestet, auch beim Senden.
- Das Fenster kann VarAC starten, sobald der Proxy läuft und das Funkgerät bereit ist: mit einem Knopf oder automatisch. Der automatische Start ist ab Werk ausgeschaltet.
- Umgekehrt kann VarAC das Fenster über den Applications Launcher öffnen (`Start_Proxy_GUI_from_VarAC.bat`). Der Proxy startet dann ohne Klick. Ist das Fenster schon offen, geht kein zweites auf. Der Pfad steht zum Kopieren in den Einstellungen, oder das Programm trägt ihn nach Rückfrage in VarAC ein, mit Sicherung.
- Updates: Die neue Version wird vor dem Ersetzen probeweise geladen. Dazu kommen «Auf GitHub ansehen», «Später» und eine neue Suche alle zwölf Stunden.
- Lightning-Adresse für freiwillige Spenden unten in den Einstellungen.
- Die Startprüfung liest die Einstellungen von VarAC, ohne sie zu ändern. Sie meldet, wenn VarAC noch einen anderen Proxy startet oder wenn Adresse, Port, Rig oder Offset nicht passen. Derselbe Hinweis kommt, wenn der Proxy oder VarAC aus dem Fenster gestartet wird.
- Der Proxy lässt sich von aussen stoppen. Er sendet dann PTT OFF, bis zu dreimal, bis das Funkgerät es bestätigt, und endet.
- Der Proxy liest USB SEND bei jedem Start am Funkgerät aus, mit DTR und RTS auf LOW. Er startet nicht, wenn USB SEND auf USB (A) steht, weil DTR oder RTS dann den Sender tasten könnten.
- Mit `-StatusLines`, also auch im Fenster, liest der Proxy RX etwa einmal pro Sekunde und TX einmal nach jedem Drehen von RX aus, auch ohne VarAC, aber nie beim Senden.
- `-StatusLines` gibt maschinenlesbare Zeilen mit `@STATUS` in der Konsole aus, nie in der Logdatei.
- Offline-Test mit dem echten Fenster, dem echten Proxy-Skript und einem simulierten Funkgerät.

### Behoben
- Verschwindet das Programm, das die Ausgabe des Proxys liest, kann eine fehlgeschlagene Konsolenmeldung den Befehl danach nicht mehr verhindern, zum Beispiel PTT OFF.

## V5.07 - 2027-01-01

**Nur offline getestet.** Das neue Auslesen lief mit einem simulierten Funkgerät, nicht an einem IC-9700. Mach den ersten Test, ohne zu senden. Rückmeldungen sind in [Issue #2](https://github.com/HB0TR/VarAC-QSY-CAT-Proxy-for-IC-9700/issues/2) willkommen.

### Geändert
- `TX_FOLLOWS_RX_VFO=1` hängt nicht mehr von **Read frequency** in VarAC ab. Der Proxy liest die gewählte Seite selbst etwa einmal pro Sekunde aus, solange das CAT von VarAC verbunden ist. Während eines PTT von VarAC und direkt nach einem CAT-Befehl von VarAC liest er nicht. Die bisherigen Prüfungen (zwei gleiche Messungen, beide Sicherheitsfenster, Sendezustand, Rückkehr auf D0/RX) bleiben, und zwischen den beiden Messungen müssen jetzt mindestens 0,8 Sekunden liegen.
- Log und Proxy-Fenster zeigen, ob die TX-Nachführung ON oder OFF ist. Ein ungültiger Wert bei `TX_FOLLOWS_RX_VFO` führt zu einer Warnung und gilt als `0`.

### Neu
- Beschreibung der VarAC-Datei `VarAC_auto_qsy_allowed_frequencies.conf` für unbeaufsichtigtes Auto-QSY, samt dem nötigen Frequenzformat. Hinweis von Lutz.
- Offline-Tests für das eigene Auslesen des Proxys.

### Behoben
- `tools/Test_QO100_Startup_Frequency_Config_HB0TR.ps1` suchte die `proxy_config.ini` im Ordner `tools` und brach mit einem Fehler ab.

### Hintergrund
- Lutz hat gemeldet, dass die TX-Nachführung an seiner Station mit V5.06 nicht funktionierte. Die Abhängigkeit vom Rücklesen durch VarAC ist eine mögliche Ursache, aber noch durch kein Log bestätigt. Bestätigt hat er die RF/10-Hz-Anzeige mit `VARAC_CAT_RF_10HZ=1` und dem passenden CAT-Abschnitt sowie das unbeaufsichtigte Auto-QSY, nachdem er das Frequenzformat korrigiert hatte.

## V5.06 - 2026-12-31

Die CAT- und Funkgerätesteuerung ist gegenüber V5.05 unverändert. Dieses Release dokumentiert einen Test von V5.05 an einem echten IC-9700 und bringt die deutsche Dokumentation.

### Am IC-9700 getestet (nur Empfang, mit einem Test-Client anstelle von VarAC)
- Die Anzeige folgt dem VFO-Knopf und wird auf 10 Hz gerundet (433,596077 MHz wurde als 433,596080 MHz gemeldet), ohne `FA`-Antwort.
- `TX_FOLLOWS_RX_VFO=1` setzte D1/TX mit SAT-Tracking auf REV bei D0/RX 433,597000 MHz auf 144,097000 MHz, etwa 2 bis 4 Sekunden nach dem Drehen.
- QSY, Log, `LOG_ENABLED=0` und Beenden funktionieren.

### Nicht am Funkgerät getestet
- Die Sperre der Nachführung während des Sendens, der Betrieb mit VarAC/VARA selbst, die Grenzen der Frequenzfenster und die Log-Rotation. Mach den ersten Test, ohne zu senden. Rückmeldungen sind in [Issue #2](https://github.com/HB0TR/VarAC-QSY-CAT-Proxy-for-IC-9700/issues/2) willkommen.

### Neu
- Deutsche Fassungen von README, Anleitungen und Änderungsliste, mit Sprachumschalter oben auf jeder Seite. Die Issue-Formulare und die Pull-Request-Vorlage sind zweisprachig.
- Das Release-Paket enthält beide Sprachen, und die Release-Notizen haben einen deutschen Teil.
- Sicherheitshinweis: USB SEND am IC-9700 darf nicht auf DTR oder RTS des COM-Ports stehen, den der Proxy verwendet. Das Funkgerät könnte sonst schon beim Start des Proxys senden.
- Anleitung, wie du in Windows den CI-V-COM-Port findest.

### Behoben
- In der Dokumentation stand, dass der VFO-Knopf nur D0/RX bewegt. Mit SAT-Tracking auf NOR führt der IC-9700 D1/TX selbst nach. `TX_FOLLOWS_RX_VFO=1` nützt vor allem, wenn das Tracking nicht auf NOR steht.

## V5.05 - 2026-12-31

**Bei der Veröffentlichung nur offline getestet** (Test am Funkgerät: siehe V5.06). Die Änderungen rund um den VFO-Knopf in diesem Release (Rundung beim Rücklesen und `TX_FOLLOWS_RX_VFO`) hatten nur Offline-Tests ohne IC-9700 bestanden. Mach den ersten Test, ohne zu senden. Rückmeldungen sind in [Issue #2](https://github.com/HB0TR/VarAC-QSY-CAT-Proxy-for-IC-9700/issues/2) willkommen.

### Neu
- Wählbar mit `TX_FOLLOWS_RX_VFO=1`: Wird D0/RX mit dem VFO-Knopf des IC-9700 verstellt, folgt D1/TX mit `RX - RX_TX_DELTA_HZ`. Auslöser ist das Rücklesen der Frequenz durch VarAC. Der Proxy wartet auf zwei gleiche Messungen, prüft beide Sicherheitsfenster und den Sendezustand des Funkgeräts und kehrt auf D0/RX zurück. Der Standard `0` behält das bisherige Verhalten.
- Offline-Tests für die TX-Nachführung mit einem simulierten Funkgerät. Der Test an einem echten IC-9700 steht noch aus.
- `LOG_ENABLED` (Standard 1): `0` schreibt keine Logdatei, die Meldungen erscheinen weiterhin im Proxy-Fenster. Vorschlag von Lutz.
- Log-Rotation nach Grösse: `LOG_MAX_SIZE_MB` (Standard 10, `0` = aus) und `LOG_BACKUP_COUNT` (Standard 5). Der Inhalt des Logs bleibt gleich, und eine fehlgeschlagene Rotation stoppt den Proxy nie.
- Offline-Test der Log-Rotation in GitHub Actions.

### Behoben
- Beim Rücklesen im RF/10-Hz-Modus wird die gemeldete Frequenz auf die nächsten 10 Hz gerundet, statt mit `FA` zu antworten, wenn der VFO des IC-9700 zwischen zwei 10-Hz-Schritten steht. Das ist die vermutete Ursache dafür, dass VarAC nach dem Drehen am VFO-Knopf die Frequenz verliert (Issue #2). Der Test am Funkgerät steht noch aus. Sicherheitsfenster und Setzbefehle sind unverändert.

### Update
- Eine vorhandene `proxy_config.ini` funktioniert weiter. Ohne die neuen Optionen bleibt die TX-Nachführung aus, und das Log bleibt eingeschaltet, mit Rotation bei 10 MB.

## V5.04 - 2026-09-27

### Neu
- Wählbarer QO-100-CAT-Modus RF/10 Hz (`VARAC_CAT_RF_10HZ=1`) mit passendem Rig-Abschnitt für VarAC. VarAC teilt die HF bei 10,489 GHz durch 10, damit sie in fünf BCD-Bytes passt. Der Proxy rechnet sie in Hz zurück, zieht den LO des RX-Konverters ab und wendet die bestehenden Sicherheitsfenster für D0/RX und D1/TX an.
- Das Rücklesen im RF/10-Hz-Modus rechnet die ZF bei 433 MHz in die HF bei 10 GHz um, in Einheiten von 10 Hz. Ohne die neue Option gilt das ursprüngliche ZF/1-Hz-Verhalten.
- Offline-Prüfungen von Umrechnung und Sicherheit in GitHub Actions, zusätzlich zur PowerShell-Syntaxprüfung und zum Kompilieren des eingebetteten C#-Codes.

### Sicherheit und Kompatibilität
- Fehlerhafte, nicht unterstützte, nicht darstellbare oder ausserhalb des Fensters liegende Frequenzanfragen werden im RF/10-Hz-Modus abgelehnt, statt sie ans Funkgerät weiterzugeben.
- Der bisherige CAT-Modus von V5.03 bleibt unverändert verfügbar.
- Logs aus der Praxis mit VarAC 15.0.18 und IC-9700 1.50 bestätigten SAT ON, die Initialisierung von D0/RX und D1/TX und das richtige Rücklesen der ZF. Sie zeigten aber ungültiges BCD beim QSY mit der mitgelieferten CAT-Definition (1 Hz, 10 Stellen) und einem grossen VarAC-Offset. Der Praxistest des neuen RF/10-Hz-Abschnitts steht noch aus.

## V5.03 - 2026-09-24

### Neu
- Vollständige Protokollierung jedes eingehenden CAT-Telegramms von VarAC mit `VARAC CAT RX:`.
- Mehr Icom-Formen zum Setzen der Frequenz: `25 00`, `25 01`, klassisch `05` und CI-V-Sendefrequenz `00`.
- Rücklesen der Frequenz für `03`, `25 00` und `25 01`.
- Sicherheits-`PTT OFF`, wenn VarAC das Beenden des Proxys auslöst.

### Geändert
- Der Proxy ist jetzt fest an das CAT von VarAC gekoppelt: Hat sich VarAC einmal verbunden, beendet das Schliessen dieser CAT-Verbindung den Proxy, statt dass er auf eine neue Verbindung wartet.
- Das Startfenster schliesst sich nach einem sauberen Ende durch VarAC normal und wartet nur bei einem Fehler.
- Die README empfiehlt jetzt, das Rücklesen der Frequenz per CAT in VarAC einzuschalten, damit die aktuelle D0/RX-Frequenz angezeigt wird.

### Behoben
- Veraltete V5.01-Angaben in der Windows-Startdatei und in der Standard-`proxy_config.ini` korrigiert.
- Veraltete V5.01-Formulierungen in der Dokumentation zu V5.02 korrigiert.
- Bisher stillschweigend übergangene CAT-Telegramme werden ausdrücklich protokolliert. Das schliesst die Diagnoselücke aus dem Praxistest mit VarAC 15.0.18.

### Grundlage aus der Praxis
- Ein Bericht mit Windows 10, VarAC 15.0.18 und IC-9700-Firmware 1.50 bestätigte, dass Initialisierung und PTT mit V5.02 funktionierten, während Frequenzanzeige und QSY eine bessere CAT-Kompatibilität und Diagnose brauchten.

## V5.02 - 2026-09-20

### Neu
- Automatische Prüfung der SAT-Bandzuordnung D0/D1, bevor beim Start Betriebsart oder Frequenz geschrieben werden.
- Automatischer MAIN/SUB-Tausch mit CI-V `07 B0`, wenn beim Start D0 auf 2 m und D1 auf 70 cm liegt.
- Rücklesen und Prüfen der Frequenzen von D0/D1 nach dem Tausch, bevor die Initialisierung weitergeht.
- Reproduzierbarer Release-Workflow in GitHub, der das Windows-ZIP und `SHA256SUMS.txt` aus dem markierten Quellstand baut.

### Geändert
- Der Start setzt nicht mehr voraus, dass der native SATELLITE-Modus immer mit 70 cm auf D0 und 2 m auf D1 beginnt.
- Die Initialisierung bricht bei einem unbekannten SAT-Bandpaar ab, bevor USB-D oder Startfrequenzen geschrieben werden.
- Das native SATELLITE-/Vollduplex-Modell von V5.01 für QSY und PTT bleibt nach der Korrektur der Bandzuordnung unverändert.

### Test an der Station
- Am IC-9700 von HBØTR mit dem zuvor fehlerhaften Startzustand D0/MAIN = 144 MHz und D1/SUB = 433 MHz bestätigt.
- V5.02 erkannte die vertauschte Zuordnung, tauschte MAIN/SUB mit `07 B0`, prüfte D0 = 70 cm / D1 = 2 m und schloss dann den normalen Start mit USB-D und 433,595 / 144,095 MHz ab.
- CAT/QSY und PTT im nativen SAT-Vollduplex funktionierten nach der korrigierten Initialisierung weiterhin.

## V5.01 - 2026-08-16

### Geändert
- Die Steuerung des IC-9700 baut neu auf dem nativen **SATELLITE-Modus** auf statt auf der normalen VFO-Anordnung von V5.00.
- Die native SAT-Zuordnung ist jetzt `D0 = Downlink/RX` und `D1 = Uplink/TX`.
- PTT verwendet nur noch den nativen SAT-Vollduplex per CI-V: `1C 00 01` / `1C 00 00`.
- Das Umschalten der Seite für PTT aus V5.00 entfällt, XCHG wird nicht verwendet.
- Beim Start wird USB-D auf beiden SAT-Seiten gesetzt und geprüft.
- QSY setzt D0/RX und D1/TX unabhängig voneinander mit dem CI-V-Befehl `05`.
- Die Betriebsart-Befehle `0x26` von VarAC werden standardmässig weiterhin abgefangen.

### Neu
- SATELLITE wird automatisch eingeschaltet und durch Rücklesen geprüft.
- Sicherheitsprüfungen beim Start, bevor die CAT/PTT-Ports geöffnet werden.
- Wählbare feste QO-100-Startfrequenz:
  - `STARTUP_SET_FREQUENCIES=1`
  - `QO100_DL_RF_HZ=10489595000`
  - `RX_CONVERTER_LO_HZ=10056000000`
- Automatische Berechnung:
  - `D0/RX IF = QO100_DL_RF_HZ - RX_CONVERTER_LO_HZ`
  - `D1/TX IF = D0/RX IF - RX_TX_DELTA_HZ`
- Genaues Rücklesen der Startfrequenz und Prüfung der Sicherheitsfenster.
- Hilfsskript ohne Zugriff auf das Funkgerät, das die Berechnung der QO-100-Startfrequenz prüft.

### Test an der Station
- PTT im nativen SAT-Vollduplex bestätigt: Senden auf der Uplink-ZF bei 144 MHz, während der Downlink bei 433 MHz aktiv blieb.
- Der eigene QO-100-Downlink blieb beim Senden hörbar.
- USB-D auf D0 und D1 mit `06 01 01` und `1A 06 01 02` bestätigt.
- Unabhängiges Setzen und Rücklesen von D0/D1 bei 433,595 MHz / 144,095 MHz bestätigt.

## V5.00 - 2026-08-16

### Neu
- Abgestimmtes QSY für die QO-100-ZF-Anordnung des IC-9700 bei HBØTR.
- CAT/QSY-Zugang für VarAC auf TCP `127.0.0.1:9701`.
- Eigener Hamlib-kompatibler PTT-Zugang auf TCP `127.0.0.1:4532`.
- CI-V-Auswahl von MAIN für RX bei 433 MHz und SUB für TX bei 144 MHz.
- Fester Abstand von 289,500 MHz zwischen RX-ZF und TX-ZF.
- Rücklesen der Frequenz von RX/MAIN.
- Sicherheitsfenster für die Bereiche von RX-ZF und TX-ZF.
- Wählbares Abfangen des VarAC-Betriebsartbefehls `0x26`.
- Autorenangabe: HBØTR Stefan Franz.
- Voraussetzung am IC-9700: normaler VFO-Betrieb mit ausgeschaltetem SATELLITE-Modus.
