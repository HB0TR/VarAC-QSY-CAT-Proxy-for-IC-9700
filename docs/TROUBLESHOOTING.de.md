# Fehlersuche

[English](TROUBLESHOOTING.md) | **Deutsch**

Die Meldungen des Proxys und die Feldnamen in VarAC sind englisch und stehen hier im Original.

## Der COM-Port fehlt oder ist belegt

- Prüfe `RADIO_PORT` in `proxy_config.ini`. Der CI-V-Port ist normalerweise USB (A); sein Geräteinstanzpfad im Geräte-Manager endet auf `_A`.
- Schliesse RS-BA1, OmniRig, WSJT-X, Logbuchprogramme, Testskripte und alles andere, was den COM-Port des IC-9700 verwendet.
- Prüfe im Geräte-Manager von Windows, ob der IC-9700 per USB verbunden ist.

## Der Start bricht ab, bevor Port 9701 / 4532 geöffnet ist

V5.08-beta4 öffnet die Ports absichtlich nur, wenn alles stimmt. Schau in `QSY-CAT_Proxy.log` nach.

Typische Ursachen:

- Der SATELLITE-Modus liess sich nicht einschalten oder nicht zurücklesen.
- Die Prüfung der Bandzuordnung D0/D1 fand nicht je eine Seite auf 70 cm und auf 2 m.
- Ein nötiger MAIN/SUB-Tausch mit `07 B0` wurde nicht bestätigt oder ergab nicht D0 = 70 cm / D1 = 2 m.
- USB-D liess sich auf D0 oder D1 nicht zurücklesen.
- D0/RX liegt ausserhalb von `RX_IF_MIN_HZ .. RX_IF_MAX_HZ`.
- D1/TX liegt ausserhalb von `TX_IF_MIN_HZ .. TX_IF_MAX_HZ`.
- Eine eingestellte Startfrequenz wurde nicht genau so zurückgelesen.

## Beim Start sind die Bänder von D0/D1 vertauscht

V5.08-beta4 prüft die SAT-Bandzuordnung, bevor es Betriebsarten oder Frequenzen schreibt.

Erscheint gelegentlich `INIT ERROR: SATELLITE readback missing`, hat der IC-9700 eine erste Abfrage `16 5A` nicht beantwortet. Das hat nichts mit der CAT-Frequenzcodierung von VarAC zu tun. Prüfe die COM-Verbindung sowie CI-V-Baudrate und -Adresse. Ein weiterer Start kann SAT ON und beide Bänder bestätigen, ohne dass am QSY etwas geändert wurde.

Bei vertauschten Bändern sieht der Start so aus:

```text
INIT BAND MAP PROBE: D0/MAIN 144.xxx MHz | D1/SUB 433.xxx MHz
INIT BAND MAP: reversed assignment detected (D0=2 m, D1=70 cm). Exchanging MAIN/SUB with 07 B0.
INIT BAND MAP AFTER EXCHANGE: D0/MAIN 433.xxx MHz | D1/SUB 144.xxx MHz
INIT BAND MAP OK: MAIN/SUB exchanged; D0/MAIN is now 70 cm RX and D1/SUB is 2 m TX.
```

Zeigt das Rücklesen nach dem Tausch immer noch nicht 70 cm auf D0 und 2 m auf D1, stoppt der Proxy, bevor er CAT/PTT öffnet.

## Falsche Startfrequenz

Prüfe:

```ini
STARTUP_SET_FREQUENCIES=1
QO100_DL_RF_HZ=10489595000
RX_CONVERTER_LO_HZ=10056000000
RX_TX_DELTA_HZ=289500000
```

Die Standardwerte ergeben:

```text
10,489.595 MHz - 10,056.000 MHz = 433.595 MHz D0/RX
433.595 MHz - 289.500 MHz       = 144.095 MHz D1/TX
```

Führe aus:

```powershell
powershell -ExecutionPolicy Bypass -File .\tools\Test_QO100_Startup_Frequency_Config_HB0TR.ps1
```

Dieses Hilfsskript greift nicht auf das Funkgerät zu.

## Der Proxy soll beim Start keine Frequenzen ändern

Setze:

```ini
STARTUP_SET_FREQUENCIES=0
```

Die vorhandenen SAT-Frequenzen bleiben erhalten. Sicherheitsfenster und USB-D-Initialisierung gelten weiterhin.

## Frequenzänderungen in VarAC bewirken nichts

V5.08-beta4 protokolliert jedes CAT-Telegramm von VarAC. Suche nach einem Slotwechsel oder einer manuellen Frequenzeingabe diese Zeilen:

```text
VARAC CAT RX: ...
VARAC CAT SET FREQ via ...
SAT SET START: ...
```

Erscheint `VARAC CAT RX`, aber nicht `VARAC CAT SET FREQ`, prüfe im Log die BCD-Decodierung oder die Ablehnung durch das HF-Fenster. V5.08-beta4 erkennt die Icom-Formen `25 00`, `25 01`, `05` und `00` zum Setzen der Frequenz.

Für Anzeige und QSY bei 10 GHz verwende den eigenen [RF/10-Hz-CAT-Abschnitt für VarAC](VarAC-QO100-RF10Hz-CAT.ini). Hänge ihn an die installierte `VarAC_cat_commands.ini` an, wähle in VarAC den neuen Rig-Namen und stelle ein:

```text
Frequency control: CAT / IC-9700 QO-100 Proxy RF 10Hz
Connection:        TCP
Host:              127.0.0.1
Port:              9701
Mode:              USB-D
Offset Hz:         0
Load last frequency: ON, oder nach dem Start einmal die QO-100-Voreinstellung wählen
Read frequency:    ON / 2 Sekunden; VFO-Knopf mit Test-Client bestätigt
```

Setze in `proxy_config.ini` `VARAC_CAT_RF_10HZ=1` und lass den richtigen Wert für `RX_CONVERTER_LO_HZ` stehen. Eine HF von 10'489,595 MHz ergibt 1'048'959'500 CAT-Einheiten und eine RX-ZF von 433,595 MHz. Im Log sollten alle fünf SAT-QSY-Schritte stehen. Lass PTT ausgeschaltet, während du die ersten Slotwechsel prüfst.

Der mitgelieferte CAT-Abschnitt `Icom IC-9700` hat `SetFreqVfoA_param_length=10` mit Einheiten von 1 Hz. 10'489'595'000 Hz passen so nicht in fünf BCD-Bytes. Logs aus der Praxis mit VarAC 15.0.18 zeigten Werte wie `25 00 B0 FB 00 FA 00`. Das ist kein gültiges BCD und wird auch durch eine weniger strenge Prüfung nicht sicher. Die Hilfe zu Offset Hz in VarAC warnt selbst davor, dass der Offset zusammen mit dem Rücklesen der Frequenz den Betrieb stört. Verwende stattdessen das eigene RF/10-Hz-Profil mit Offset Hz `0`.

## RF/10 Hz: Auswahl beim Start und Rücklesen des VFO

Bei einem ersten Test mit VarAC 15.0.18 war die Frequenz beim Start leer. Ein Slotwechsel sendete `25 00 55 02 00 00 00` (255 CAT-Einheiten = 2'550 Hz) ohne absolute Ausgangsfrequenz. Der Proxy lehnte diese Anfrage ausserhalb des Fensters sicher ab. Im nächsten Test mit ausgeschaltetem Rücklesen erzeugte die Auswahl der gespeicherten QO-100-Voreinstellung nach dem Start von VarAC einen absoluten Schreibbefehl `25 00` für 10'489,595 MHz HF. Ein Slot höher schrieb danach 10'489,597550 MHz HF. Der Proxy stellte D0/RX auf 433,597550 MHz und D1/TX auf 144,097550 MHz, beides mit `FB` bestätigt. Screenshots bestätigten Anzeige und Slotwechsel in VarAC. Wähle beim Start einmal die QO-100-Voreinstellung oder schalte **Load last frequency** ein. Laut Rückmeldung funktioniert nach diesem Schritt das Rücklesen alle 2 Sekunden mit QSY über Auswahlliste und Slots.

**Rücklesen beim Drehen am VFO-Knopf (an einem IC-9700 mit einem Test-Client bestätigt, noch nicht mit VarAC selbst):** Laut Rückmeldung erschien die geänderte Frequenz nicht in VarAC, wenn am VFO-Knopf des IC-9700 gedreht wurde, auch nach erfolgreichem Start. Die vermutete, noch nicht durch ein Log bestätigte Ursache: Der Proxy antwortete mit `FA`, sobald der VFO nicht genau auf einem 10-Hz-Schritt stand. Jetzt rundet er die gemeldete Frequenz auf die nächsten 10 Hz. Die Anzeige in VarAC kann deshalb um bis zu 5 Hz vom Funkgerät abweichen. Das Auslesen verstellt das Funkgerät nicht, und Sicherheitsfenster und Setzbefehle sind unverändert.

So prüfst du es:

1. Schalte das Rücklesen alle 2 Sekunden ein. Lass das RF/10-Hz-Rig, Offset Hz `0` und **Load last frequency** ON eingestellt, oder wähle einmal die gespeicherte Voreinstellung.
2. Prüfe die Anzeige beim Start.
3. Drehe den VFO von D0/RX um einen kleinen Schritt innerhalb des eingestellten RX-ZF-Fensters, ohne zu senden.
4. Notiere die RX-Frequenz des IC-9700 samt Hz und warte mindestens drei Abfragen ab.
5. Schliesse VarAC, ohne nochmals etwas aus der Auswahlliste zu wählen.
6. Sende das vollständige Proxy-Log und einen Screenshot der VarAC-Anzeige.

Bleibt die Anzeige weiterhin stehen, suche nach Abfrage- oder CI-V-Fehlern und prüfe, ob die genaue D0/RX-Frequenz im eingestellten RX-ZF-Fenster liegt. Ein VFO ausserhalb dieses Fensters wird weiterhin mit `FA` beantwortet. Siehe [Issue #2](https://github.com/HB0TR/VarAC-QSY-CAT-Proxy-for-IC-9700/issues/2).

Für eine kontrollierte Diagnose ohne Senden verwende den mitgelieferten CAT-Abschnitt `Icom IC-9700` mit `VARAC_CAT_RF_10HZ=0`, Offset Hz `0` in VarAC, Rücklesen alle 2 Sekunden und der manuellen Eingabe von **433,595 MHz ZF**. Ein gültiger Wechsel um einen Slot nach oben sollte die BCD-Daten `50 75 59 33 04` (433'597'550 Hz) enthalten und das normale SAT-QSY in fünf Schritten auslösen. VarAC zeigt dabei die ZF und nicht die HF bei 10 GHz an.

## D0/RX ändert sich, D1/TX aber nicht

Erwartetes QSY-Log:

```text
SAT QSY 2/5 set D0/RX frequency (05) ... OK (FB)
SAT QSY 4/5 set D1/TX frequency (05) ... OK (FB)
```

Prüfe, ob das Funkgerät im nativen SATELLITE-Modus ist, und suche in den CI-V-Antworten nach `FA` oder Zeitüberschreitungen.

Tritt das beim Drehen am VFO-Knopf auf, prüfe das SAT-Tracking am Funkgerät (**NOR/REV**). Mit NOR führt der IC-9700 D1/TX selbst nach. Setze sonst `TX_FOLLOWS_RX_VFO=1`.

Folgt D1/TX auch mit `TX_FOLLOWS_RX_VFO=1` nicht, schau ins Log:

| Log | Bedeutung |
|---|---|
| `TX FOLLOW: OFF` beim Start | Die Option fehlt in der `proxy_config.ini` im Ordner des Proxys, steht auf `0` oder hat einen ungültigen Wert. Starte den Proxy nach einer Änderung neu. |
| `TX FOLLOW: ON`, nach dem Drehen `TX FOLLOW: SAT D0/RX ...` | D1/TX wurde gesetzt. Prüfe die Frequenz am Funkgerät. |
| `TX FOLLOW SAFETY STOP` | RX oder TX läge ausserhalb des Frequenzfensters. |
| `radio is transmitting or its TX state is unknown` | D1/TX folgt, sobald das Funkgerät Empfang meldet. |
| `no frequency answer from the radio` | Prüfe die CI-V-Verbindung. |
| `TX FOLLOW: ON`, aber nichts nach dem Drehen | Das CAT von VarAC muss verbunden und D0/RX (MAIN) gewählt sein. Lass den Knopf danach etwa 3 Sekunden in Ruhe. Sende bitte das vollständige Log. |

Bis V5.06 musste in VarAC zusätzlich **Read frequency** eingeschaltet sein.

## Bei einer QSY-Einladung fehlen Countdown oder automatische Annahme

VarAC prüft die Zielfrequenz anhand von `VarAC_auto_qsy_allowed_frequencies.conf`. Schreib die Frequenzen vollständig bis auf 1 Hz, zum Beispiel `10.489.540.000` statt `10.489.540`. Siehe [Unbeaufsichtigtes Auto-QSY](../README.de.md#unbeaufsichtigtes-auto-qsy).

## Das Funkgerät sendet schon beim Start des Proxys

Beende den Proxy und stell **USB SEND** am IC-9700 auf OFF: **SET > Connectors > USB SEND/Keying > USB SEND**. Seit V5.08-beta liest der Proxy diese Einstellung selbst aus und startet nicht, wenn sie auf USB (A) steht, also auf dem Port des Proxys. PTT schaltet der Proxy über CI-V, er braucht USB SEND nicht. Andere Programme, die den Port öffnen, können das Funkgerät weiterhin tasten.

## PTT funktioniert nicht

Prüfe in VarAC:

```text
PTT configuration: Hamlib
Host:              localhost
Port:              4532
```

Erwartetes Log:

```text
HAMLIB RX: T 1
PTT TX ON (1C 00 01) ... OK (FB)
```

PTT wechselt in V5.08-beta4 nicht zwischen D0/D1 und verwendet kein XCHG. `07 B0` kommt nur beim Start vor, wenn die SAT-Bänder vertauscht sind.

## Beim Senden ist der Downlink nicht zu hören

V5.08-beta4 baut auf dem nativen SAT-Vollduplex des IC-9700 auf. Prüfe:

- Der SATELLITE-Modus ist eingeschaltet.
- D0 ist die Seite Downlink/RX bei 433 MHz.
- D1 ist die Seite Uplink/TX bei 144 MHz.
- Beide Seiten stehen auf USB-D.
- Konverterkette und Tonweg lassen den Empfänger bei 433 MHz auch beim Senden hörbar.

## Das Funkgerät wechselt unerwartet die Betriebsart

Lass diese Einstellung stehen:

```ini
IGNORE_VARAC_MODE_COMMANDS=1
```

V5.08-beta4 stellt USB-D selbst ein. Den VarAC-Befehl `0x26` bestätigt es standardmässig selbst, statt ihn ans Funkgerät weiterzugeben.

## VarAC zeigt keine Frequenz an

Schalte in VarAC das Rücklesen der Frequenz per CAT ein. Mit `RigCatFreqRead=OFF` ist die regelmässige Abfrage absichtlich ausgeschaltet. Lade nach dem Start von VarAC zuerst die gespeicherte Frequenz oder schalte **Load last frequency** ein.

Empfohlen für den RF/10-Hz-Modus:

```text
Read frequency: ON
Read interval:  2 seconds
```

Der Proxy beantwortet die Abfragen `03`, `25 00` und `25 01` im RF-Modus mit der QO-100-HF in CAT-Einheiten von 10 Hz, im bisherigen Modus mit der SAT-ZF von D0/RX. Vom Rücklesen mit einem grossen Offset Hz rät die Hilfe von VarAC selbst ab. Früher zeigte VarAC damit die ZF an, während die QSY-Telegramme fehlerhaft blieben.

## Der Proxy schliesst sich nicht mit VarAC

V5.08-beta4 beendet sich immer, wenn VarAC den CAT-Socket trennt. Am Ende des Logs sollten ähnliche Meldungen stehen:

```text
VarAC CAT connection closed. V5.08-beta4 hard-wired behavior: stopping proxy with VarAC.
EXIT SAFETY PTT OFF (1C 00 00) ... OK (FB)
V5.08-beta4 shutdown complete: VarAC CAT disconnected; proxy is exiting.
```

Nach einem normalen Ende schliesst sich das Startfenster von selbst. Es bleibt nur offen, wenn PowerShell einen Fehlercode meldet.

## VarAC zeigt eine falsche QO-100-Frequenz

Verwende für den RF/10-Hz-Modus:

```text
Offset Hz = 0
VARAC_CAT_RF_10HZ=1
RX_CONVERTER_LO_HZ=10056000000
```

Der Proxy rechnet die Downlink-HF in seine RX-ZF bei 433 MHz um. Auch mit `FrequencyOffsetHZ=-10056000000` in der VarAC.INI passt eine elfstellige HF-Frequenz nicht in das mitgelieferte Format mit fünf BCD-Bytes und 1 Hz.

`QO100_DL_RF_HZ` ist die davon unabhängige Startfrequenz des Proxys.

## Port 9701 oder 4532 ist bereits belegt

Ändere den betreffenden Port in `proxy_config.ini` und verwende in VarAC denselben. Lass die Adresse auf `127.0.0.1`, ausser du brauchst bewusst Zugriff von aussen und sicherst ihn ab.

## Logdatei

Standard:

```text
QSY-CAT_Proxy.log
```

Gibt es keine Logdatei, prüfe, ob in `proxy_config.ini` `LOG_ENABLED=1` steht.

Ältere Einträge stehen in `QSY-CAT_Proxy.1.log` (neueste) bis `QSY-CAT_Proxy.5.log` (älteste). Siehe [Log-Rotation](../README.de.md#log-rotation).

Gib bei einer Fehlermeldung an:

- Version des Proxys
- den betreffenden Ausschnitt aus dem Log
- `proxy_config.ini` ohne private Angaben
- Firmware-Version des IC-9700
- VarAC-Version
- ob der Fehler beim Start, bei CAT/QSY, bei PTT oder beim Vollduplex-Empfang auftritt
