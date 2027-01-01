# Aufbau

[English](ARCHITECTURE.md) | **Deutsch**

## Zweck

VarAC übergibt per CAT nur eine Frequenz, nämlich Empfang/Downlink. In der QO-100-Station von HBØTR muss der IC-9700 im Vollduplex zwei aufeinander abgestimmte ZF-Frequenzen halten:

- SAT `D0`: 433 MHz, Downlink / RX-ZF
- SAT `D1`: 144 MHz, Uplink / TX-ZF

V5.03 verwendet den nativen **SATELLITE-Modus** des IC-9700 und bringt die SAT-Bandzuordnung in Ordnung, bevor Betriebsart oder Frequenz geschrieben werden.

## Schnittstellen

### CAT/QSY-Server
- TCP: `127.0.0.1:9701`
- Client: VarAC, direktes CAT
- Erwartetes Rig-Profil: Icom IC-9700

Der Proxy erkennt die Icom-CI-V-Formen zum Setzen der Frequenz, die VarAC verwendet (`25 00` und klassisch `05`). Eine Frequenz innerhalb des eingestellten RX-ZF-Fensters gilt als D0/RX. Die TX-ZF für D1 ergibt sich daraus mit dem eingestellten Abstand.

### PTT-Server
- TCP: `127.0.0.1:4532`
- Client: Hamlib-PTT von VarAC
- Unterstützte PTT-Befehle: `T 1`, `T 0` sowie die kompatiblen langen rigctld-Befehlsnamen, die der Proxy kennt

### Schnittstelle zum Funkgerät
- Serieller Port aus `proxy_config.ini`
- Standard: `COM5`, 115200 Baud, 8N1
- CI-V-Adresse: `A2h`
- DTR und RTS LOW, bis USB SEND (`1A 05 01 20`) ausgelesen ist, danach HIGH; kein Start, wenn USB SEND auf USB (A) steht

## Ablauf beim Start

V5.03 öffnet zuerst das Funkgerät. Die CAT/PTT-Ports öffnet es erst nach erfolgreicher Initialisierung.

1. SATELLITE-Status lesen: `16 5A`.
2. Bei Bedarf SATELLITE einschalten: `16 5A 01`, und durch Rücklesen prüfen.
3. D0/MAIN mit `07 D0` + `03` und D1/SUB mit `07 D1` + `03` prüfen.
4. Ist D0 auf 70 cm und D1 auf 2 m, geht es weiter. Sind sie vertauscht, MAIN/SUB einmal mit `07 B0` tauschen, beide Seiten erneut lesen und D0 = 70 cm / D1 = 2 m verlangen.
5. D0/RX wählen: `07 D0`.
6. D0/RX auf USB-D setzen:
   - `06 01 01`
   - `1A 06 01 02`
   - mit `04` und `1A 06` prüfen.
7. Ist das Setzen der Startfrequenz eingeschaltet, D0/RX setzen und zurücklesen.
8. D1/TX wählen: `07 D1`.
9. D1/TX auf USB-D setzen und prüfen.
10. Ist das Setzen der Startfrequenz eingeschaltet, D1/TX setzen und zurücklesen.
11. Auf D0/RX zurückkehren und D0/RX nochmals prüfen.
12. Prüfen, ob SATELLITE eingeschaltet geblieben ist.
13. TCP-Ports öffnen.

Scheitert ein notwendiger Schritt, bleiben CAT und PTT geschlossen. Der Tausch mit `07 B0` dient nur der Korrektur beim Start und gehört nicht zu QSY oder PTT.

## Umrechnung von HF in ZF beim Start

Mit `STARTUP_SET_FREQUENCIES=1`:

```text
D0_RX_IF = QO100_DL_RF_HZ - RX_CONVERTER_LO_HZ
D1_TX_IF = D0_RX_IF - RX_TX_DELTA_HZ
```

Standardwerte der Station:

```text
10,489.595 MHz - 10,056.000 MHz = 433.595 MHz
433.595 MHz - 289.500 MHz       = 144.095 MHz
```

## CAT-Kompatibilität

V5.03 protokolliert jedes eingehende CAT-Telegramm von VarAC. Zum Setzen der Frequenz nimmt der Proxy an:

- `25 00` + 5 BCD-Frequenzbytes
- `25 01` + 5 BCD-Frequenzbytes
- klassisch `05` + 5 BCD-Frequenzbytes
- CI-V-Sendefrequenz `00` + 5 BCD-Frequenzbytes

Zum Rücklesen der Frequenz nimmt er `03`, `25 00` und `25 01` an und antwortet mit SAT D0/RX.

Unbekannte CAT-Telegramme werden vor dem Weiterleiten protokolliert.

## QSY-Ablauf

Für eine neue RX-ZF von VarAC:

1. `07 D0`: D0/RX wählen.
2. `05 ...`: D0/RX setzen.
3. `07 D1`: D1/TX wählen.
4. `05 ...`: `RX_IF - RX_TX_DELTA_HZ` setzen.
5. `07 D0`: auf D0/RX zurückkehren.

Dass sich D0 und D1 im nativen SAT-Modus unabhängig voneinander setzen lassen, wurde im Betrieb getestet.

## Wählbare TX-Nachführung (`TX_FOLLOWS_RX_VFO=1`)

Mit SAT-Tracking auf NOR führt der IC-9700 D1/TX beim Drehen am VFO-Knopf bereits selbst nach. Die Nachführung nützt vor allem, wenn das Tracking nicht auf NOR steht.

Der Proxy wertet jede Messung von D0/RX aus: nach einer Frequenzabfrage von VarAC und aus einer eigenen Abfrage (nur `03`, ohne eine Seite zu wählen), wenn es 1 Sekunde lang keine Messung gab. Er fragt nicht selbst ab, solange das CAT von VarAC getrennt ist, während eines PTT von VarAC, in den ersten 300 ms nach einem CAT-Telegramm von VarAC oder solange Daten vom Funkgerät anstehen. Liegt die Messung im TX-Fenster, ist am Funkgerät D1 gewählt, und der Proxy übergeht sie.

Er vergleicht `D0/RX - RX_TX_DELTA_HZ` mit dem zuletzt gesetzten Wert von D1/TX. Weichen sie in zwei aufeinanderfolgenden, gleichen Messungen im Abstand von mindestens 0,8 Sekunden ab und sind beide Sicherheitsfenster eingehalten, folgt:

1. `1C 00`: Sendezustand lesen. Weiter geht es nur, wenn das Funkgerät Empfang meldet.
2. `07 D1`: D1/TX wählen.
3. `05 ...`: D1/TX setzen, nur wenn Schritt 2 bestätigt wurde.
4. `07 D0`: auf D0/RX zurückkehren, auch nach einem Fehler.

## PTT-Ablauf

Nativer SAT-Vollduplex:

```text
TX ON:  1C 00 01
TX OFF: 1C 00 00
```

Für PTT wird weder D0/D1 gewählt noch XCHG verwendet.

## Rücklesen der Frequenz

Die von VarAC zurückgelesene Frequenz entspricht dem Downlink, also der RX-ZF. Der Proxy wählt D0 und meldet dessen Frequenz.

## Umgang mit Betriebsart-Befehlen

Mit `IGNORE_VARAC_MODE_COMMANDS=1` bestätigt der Proxy den CI-V-Befehl `0x26` von VarAC selbst, statt ihn weiterzugeben.

Die Betriebsart des Funkgeräts stellt der Proxy ein, mit dem getesteten USB-D-Ablauf `06 01 01` + `1A 06 01 02`.

## Sicherheitsfenster

Standard:

```text
D0/RX: 433000000 .. 434000000 Hz
D1/TX: 144000000 .. 146000000 Hz
```

PTT wird abgelehnt, wenn die zuletzt bekannte D1/TX-Frequenz ausserhalb des TX-Sicherheitsfensters liegt.

## Keine virtuellen COM-Ports

Zu VarAC hin verwendet der Proxy TCP. Den COM-Port des IC-9700 belegt er selbst.

## Beenden zusammen mit VarAC

Hat sich VarAC einmal per CAT verbunden, wertet V5.03 das Schliessen dieses CAT-Sockets als Aufforderung, sich zu beenden. Der Proxy fragt den Socket laufend ab, weil ein ordentliches TCP-Ende beim Lesen nicht immer einen Fehler auslöst.

Ablauf beim Beenden:

1. CAT-Socket von VarAC schliessen.
2. Zur Sicherheit natives SAT-`PTT OFF` (`1C 00 00`) senden.
3. Hauptschleife des Proxys beenden.
4. CAT/PTT-Ports freigeben.
5. Serielle Schnittstelle zum IC-9700 schliessen.

Dieses Verhalten ist in V5.03 fest eingebaut und hat keine INI-Einstellung.

## Grafische Oberfläche und Stopp von aussen

`gui/Gui.ps1` startet den Proxy als eigenen Prozess mit `-StatusLines` und liest seine Konsolenausgabe. Das Funkgerät spricht es selbst nicht an.

Zum Stoppen löst es das benannte Ereignis `Local\VarAC_QSY-CAT_Proxy_Stop` aus. Der Proxy prüft das Ereignis in der Hauptschleife, sendet `1C 00 00` bis zu dreimal, bis das Funkgerät es bestätigt, und endet. Während der Initialisierung wirkt ein Stopp erst danach. Der Name ist fest, deshalb kann ein neu gestartetes Fenster auch einen Proxy stoppen, der von einem früheren übrig ist.
