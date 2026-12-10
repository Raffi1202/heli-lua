🇬🇧 [English](../en/Changelog.md) · 🇩🇪 [Deutsch](../de/Versionen.md)

# Versionen

Alle Einzelheiten: [CHANGELOG.md](../../CHANGELOG.md).

| Version | Wichtigste Änderungen |
|---|---|
| Unveröffentlicht | Empfang: Hat die Suche RSSI eingetragen, weil VFR fehlte, merkt sich Heli das (Format 9, steckt im Platz von `sprache`); beim Einrichten und bei «Suchen» nimmt Heli VFR (0xF010, sonst 0xF011) statt dessen, im Betrieb wechselt die Quelle nie (die automatische Suche füllt nur leere Felder); eine von Hand gewählte Quelle bleibt. Gelöschte Sensoren: Ist ein Telemetriesensor in Ethos gelöscht, leert Heli sein Feld (Anzeige `--`, Menü «---»); Telemetrieverlust leert nie ein Feld; «Suchen» füllt es wieder. Gelöschte Quelle (Wert 0, Name «---») gilt sofort als «kein Wert»: kein Alarm, keine Ansage, MAX/MIN des Feldes zurückgesetzt. Empfangssensor 0xF010/0xF011 zeigt immer «VFR … %», ausserhalb 0 … 100 % ein Strich. Anzeige «VFR 97 %» bzw. «RSSI 80 dB» in Kachel, Kompaktleiste und Kopfleiste. Suche: keine Meldung «0 neu zugewiesen» mehr, automatische Suche wird nach Läufen ohne Fund langsamer und endet, wenn alle Felder belegt sind. Tests nach `test/simulator/`, Docs: Installation aus dem Quellcode, Empfangsregel. |
| 1.20.0 | Kopfleiste wählbar: Menü «Anzeige und Flugzähler» › «Kopfleiste Pille 1–3» und «Kopfleiste Feld 1–3» (ab Werk Zustand · Governor · Motor \| VFR · Senderakku). Einstellungen bleiben. |
| 1.19.0 | Bauart 1 wie Glider: oben eine Statusleiste mit Pillen (OK/WARNUNG/ALARM, Flugmodus, SCHARF/SICHER), rechts Modellname, Empfang und Seitenzähler «Seite 1/2» (antippen = andere Seite); bei Warnung oder Alarm darunter eine eigene Meldezeile mit dem Grund (orange bzw. rot). Kompaktansicht mit der Leiste wie Glider. Rundinstrumente, Balken und Kacheln bleiben. Flugliste wird sicher gespeichert (erst in eine neue Datei, dann umbenannt), ein Abbruch beim Speichern verliert nichts mehr. Menü: «Wie Sender» statt «Wie Funke». |
| 1.18.0 | Einheitliches Erscheinungsbild: Farben wie Ethos 26.2 in Hell und Dunkel (kein Blau und Gelb mehr, Akzentfarbe orange-gelb bzw. orange, Max/Min-Texte und Überschriften grau, Schrift auf Grün/Orange schwarz); «TIEF» heisst «MIN», «U/MIN» heisst «U/min»; Werte mit Leerzeichen vor der Einheit, Tausendertrennung mit Apostroph ab 10'000; bei Alarm steht im roten Kopf der Grund (z. B. «ALARM ZELLE»), betroffene Kachel rot umrandet; Menü neu geordnet (Drehzahlansage nach «Flüge ohne Berührung», Sprache vor Design). Gespeicherte Einstellungen bleiben. |
| 1.17.4 | Helles Design: kleine Beschriftungen und Nebentext (Flugdetails, Listenkopf, «n gesamt», Zeile in Rückfragen) nutzen die neue Rolle «neben» R(84,94,108) statt Grau (besserer Kontrast); Grau heisst nur noch «kein Wert». Akzentstreifen hell R(84,94,108). Dunkles Design unverändert. Anleitung: eigener Abschnitt «Design». |
| 1.17.3 | Helles Design: Schrift auf farbigen Flächen nach gemeinsamer Regel – dunkel auf Grün/Orange/Gelb/Grau (Pille SCHARF/SICHER, JA-Knopf, «!»), weiss auf Rot/Blau (blinkende Alarm-Kopfzeile). Besserer Kontrast; dunkles Design unverändert. |
| 1.17.2 | Helles Design, Plätze mit eigener Hintergrundfarbe aus der Studio-Datei: ihre Schriftfarben bleiben wie in der Datei; auf dunklem eigenem Hintergrund (Helligkeit < 0,5) nutzen Titel und Nebentext die dunklen Farben. Gemeinsame Regel aller Widgets. |
| 1.17.1 | Helles Design: Farben aus Studio-Dateien werden angepasst (gemeinsame Regel aller Widgets): fast Weiss oder Grau wird Textfarbe, andere helle Farben (Helligkeit ≥ 0,6) im gleichen Farbton abgedunkelt, dunklere bleiben. Behebt unsichtbare weisse Werte (z. B. BEC, Verbraucht, Flüge in der Lua-Studio-Vorlage «Original») auf weisser Kachel. Dunkles Design unverändert. |
| 1.17.0 | Design hell/dunkel: neue Einstellung «Design» (Menü «Anzeige und Flugzähler»): «Wie Funke» (ab Werk) / «Hell» / «Dunkel». «Wie Funke» folgt System › Allgemein › Design der Funke innert etwa 1 s. Dunkel sieht aus wie bisher, hell nutzt die gemeinsame helle Farbtabelle aller Widgets. Gespeichert im Platz der Sprache (Speicherformat 8), Einstellungen älterer Versionen bleiben, Design steht danach auf «Wie Funke». |
| 1.16.0 | Ein Layout für alle Modelle: `Standard.heli.lua` (gleiche Orte wie bisher) gilt für jedes Modell ohne eigene Datei. Reihenfolge: Wahl im Widget-Menü, dann `<Kennung>.heli.lua` des Modells, dann `Standard.heli.lua`, sonst die eingebaute Anzeige. Menüeintrag «Standard (alle Modelle)»; «automatisch» zeigt in Klammern, was gilt. Änderungen am Sender bleiben pro Modell (`<Kennung>.heli.funke.lua`). Ein Modell mit dem Namen «Standard» nutzt die Datei als eigene Modelldatei. |
| 1.15.1 | Aufräumen nach der Schlussprüfung: unbenutzter Hinweis «Symbole fehlen» entfernt, Referenz studio_symbole.lua wie Electric 0.8.1, Doku «Mit Symbolen» nur bis 1.14.4. Keine Funktionsänderung. |
| 1.15.0 | Symbole ganz entfernt, Menüzeile «Symbole anzeigen» weg; alte Symbole und «symbole=» still überlesen. |
| 1.14.4 | Symbole so gross wie der Text (kleinere Masken 12/16 px aus Lua-Studio 0.10.6), Titel normal gross; Menüzeile «Symbole anzeigen» (Werk ein, in der Datendatei). |
| 1.14.3 | «Einheit steht schon im Titel» zählt nur als eigenes Wort (Grenzen: Anfang/Ende, Leerzeichen, Klammer, %), «A» in «Akku» blendet die Einheit nicht mehr aus. |
| 1.14.2 | Platzkopf: keine grosse, fette Einheit mehr («fett» wie «Einheit am Wert»), Einheit entfällt, wenn sie schon im Titel steht; Titel so hoch wie das Symbol (höchstens ein Drittel des Platzes). Wie Electric 0.7.3. |
| 1.14.1 | Studio-Hinweise stehen in der eigenen Kopfzeile statt unten und verdecken keine Werte mehr. Info-Datei: «hinweis» enthält auch den Anpass-Text; Systemnamen aus Kommentaren und Testnamen entfernt. |
| 1.14.0 | Studio-Layout wird immer gefunden: Suche in `SCRIPTS:/studio/`, `SD:/scripts/studio/` und `RADIO:/scripts/studio/`; passt der Dateiname nicht zum Modell, im Widget-Menü unter «Studio-Layout» die Datei wählen (die Wahl gewinnt). Passt keine Ansicht genau zur Fenstergrösse, wird die mit dem ähnlichsten Seitenverhältnis umgerechnet (5 s Hinweis «Studio: Ansicht 800x480 angepasst»); der Schmuck fällt in einer umgerechneten Ansicht weg, zu kleine Plätze werden Zahl oder entfallen. Kaputte Datei oder fehlende Ansicht: Hinweiszeile unten. |
| 1.13.1 | Governor-Feld zeigt ohne Governor-Telemetrie «kein Governor»; Doku für jeden Heli mit Telemetrie. |
| 1.13.0 | Umbenannt von «Heli RF» in «Heli» (Schlüssel und Ordner `heli`, Studio-Datei `<Kennung>.heli.lua`), nicht rückwärtskompatibel, siehe [Umstieg](Installation.md#umstieg-von-heli-rf). |
| 1.12.0 | «Auch bei Motor aus» je Alarm (Menü und Lua-Studio), Speicher wird nach dem Modellwechsel frei, ein Studio-Eintrag ohne Schwellen schaltet keinen Alarm mehr ab. |
| 1.11.0 | Lua-Studio-Format 2: Symbole, fette Einheit, Schmuck. |
| 1.10.1 | Sensoren der Studio-Datei am Sender, grosse Studio-Dateien in Stücken. |
| 1.10.0 | Studio-Datei aus Lua-Studio. |
| 1.9.1 | Governor und Arming Flags direkt gelesen. |
| 1.9.0 | Kompaktansicht, Feld Governor mit SCHARF/SICHER. |

---
[← Start](../Home.md) | [Zurück](Fehlerbehebung.md) | Weiter →
