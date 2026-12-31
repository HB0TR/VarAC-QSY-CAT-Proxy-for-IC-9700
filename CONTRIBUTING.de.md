# Mitmachen

[English](CONTRIBUTING.md) | **Deutsch**

Beiträge sind willkommen, besonders von Funkamateuren, die mit einem IC-9700 und QO-100-Technik testen können. Issues und Pull Requests kannst du auf Deutsch oder Englisch schreiben.

## Bevor du einen Pull Request eröffnest

1. Beschreibe deine Station und den Grund für die Änderung.
2. Beschränke dich auf das Wesentliche und vermeide reine Formatierungsänderungen.
3. Ändere die Standardwerte der Sicherheitsfenster nicht, ohne den Anwendungsfall zu erklären.
4. Lass Autor-, Copyright- und Lizenzhinweise stehen.
5. Lade nie echte Logdateien hoch, die Angaben enthalten, die nicht öffentlich werden sollen.
6. Änderst du eine Anleitung, passe nach Möglichkeit beide Sprachen an (`NAME.md` und `NAME.de.md`). Kannst du nur eine davon, schreib das in den Pull Request.

## Fehler melden

Bitte gib an:

- Version des VarAC QSY-CAT Proxy
- VarAC-Version
- Windows-Version
- Firmware-Version des IC-9700
- die betreffenden Zeilen aus `QSY-CAT_Proxy.log`
- ob CAT/QSY, PTT oder beides betroffen ist
- deine RX-ZF, TX-ZF und den Konverter-LO, falls sie vom Aufbau bei HBØTR abweichen

## Code-Stil

V5.00 ist ein PowerShell-Starter mit eingebettetem C#-Code. Bevorzuge klare Kommentare und vorsichtige Änderungen, denn die Software steuert echte Sendetechnik.
