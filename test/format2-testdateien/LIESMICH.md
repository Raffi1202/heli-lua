# Testdateien Lua-Studio-Format 2

Stand 20.11.2026, Sitzung «Lua Suite». Gehört zu `Lua-Studio-Format 2.md` (Abschnitt 9, Pflichttests) und zur Referenz
`Lua-Studio-Format 2 - Referenz studio_symbole.lua`.

## Einbau zum Testen

- Studio-Dateien `p*.lua`: reine Daten (`return { format = …, … }`), Texte als Dezimal-Escapes, eine Zeile wie in v1. Alle bestehen `studioLaden` aus v1.
- Ordner `symbole/` nach `SCRIPTS:/studio/symbole/` kopieren (am X18RS: `scripts/studio/symbole/` auf der SD-Karte).
- Die Studio-Datei wird wie sonst über `studioLaden` und die Feldprüfung des Luas gelesen, danach `S.start(daten)` und `S.schritt()` bis `true`.
- «geladen / fehlend / verworfen» = Rückgabe von `S.zaehler()` bei Displaybreite 800 (X18RS, X20S).

## Studio-Dateien

| Datei | Pflichttest | Inhalt | Erwartet (geladen / fehlend / verworfen) |
|---|---|---|---|
| `p00_bild.lua` | – (Bildschirmfoto) | 6 Symbole (24–64 px), fette Einheit mit und ohne Symbol, Schmuck aus allen vier Arten | 6 / 0 / 0; Bild wie `Selbsttest Simulator.png` |
| `p01_kaputte_png.lua` | 1, 2, 3, 4, 5, 15 | 10 Einträge: `nichtda_48` (keine Datei), `abgeschnitten_48`, `leer_48`, `text_48`, `riesig_48`, `fremdkante_48`, `rgba_48`, `zugross_64`, dazu gültig `akku_48`, `uhr_48` | 2 / 8 / 0. Je kaputter Datei eine Zeile `print`, Hinweis «Studio: 8 Symbole fehlen», kein Absturz, `lcd.loadMask` nur für `akku_48` und `uhr_48` |
| `p06_100_symbole.lua` | 6 | 100 gültige, verschiedene Einträge (44 × 24 px, 44 × 32 px, 12 × 48 px), 16 Plätze mit Symbol | 20 / 0 / 80. Geladen werden die ersten 20 (alle `_24`), je `paint` höchstens 4 Masken zum ersten Mal |
| `p07_namen.lua` | 7 | Namen `../akku`, `/akku`, `akku/../uhr`, `Akku`, 25 × `a`, `höhe`, `_akku`, `1akku`, leer; dazu gültig 24 × `a` (Datei gibt es nicht) und `akku` | 1 / 1 / 9. `io.open` nur für `SCRIPTS:/studio/symbole/aaaaaaaaaaaaaaaaaaaaaaaa_48.png` und `…/akku_48.png` |
| `p08_px.lua` | 8 | `px` = 0, 25, 128, −48, 48.5000, dazu 48.0000 (keine ganze Zahl) und `"48"` (Text); gültig `akku` 48 | 1 / 0 / 7 |
| `p09_deko.lua` | 9 | 30 Schmuck-Elemente in einer Ansicht 800 × 480: Nr. 2–13 ungültig (unbekannte `art`, ausserhalb, Linie ohne Länge, Endpunkt ausserhalb, `h = 0`, Symbol nicht in `symbole`, Symbol passt nicht, Name ungültig, `text` fehlt, `b` keine ganze Zahl); Nr. 14 mit ungültiger Farbe (→ Standardfarbe, gültig); Nr. 15 Text über 24 Byte (gekürzt, gültig); Nr. 25–30 überzählig | 1 / 0 / 18 (12 ungültige + 6 überzählige). Gezeichnet: 8 Rahmen, 2 Texte, 1 Linie, 1 Symbol |
| `p10_symbol_ohne_eintrag.lua` | 10 | `symbole` nur `akku` 48. Plätze: `uhr` 48, `akku` 32, `akku` 48, `akku` ohne `symbolPx` (Standard 24) | 1 / 0 / 3. Nur Platz 3 zeigt das Symbol, die anderen Titel rücken nicht ein |
| `p11_format1.lua` | 11 | `format = 1` mit `symbole`, `symbol`, `einheitZeigen = "fett"` und `deko` | 0 / 0 / 0. Nichts geladen, kein Schmuck, `S.platz` gibt `0, true` zurück (Einheit wie v1 neben dem Wert) |
| `p12_voll.lua` | 12 (und 13) | Format 2 an den Studio-Grenzen: 11 136 Byte, 1100 Elemente, 94 Tabellen; 20 Symbole zu 64 px, 2 Ansichten (800 × 480 und 784 × 316) mit je 16 Plätzen (Symbol + fette Einheit), Schmuck 24 + 8 | 20 / 0 / 0. Befehle je Aufruf unter 5000 (siehe unten) |
| `p16_wertanpassungen.lua` | 16 | Format 2 mit 100 Wert-Anpassungen, 48 Grenzen, 48 Einstellungen; 13 706 Byte, 1088 Elemente, 152 Tabellen | 0 / 0 / 0 für die Referenz. Prüft die Feldprüfung des Luas (Regel 7.1, höchstens 8 Einträge je Aufruf), nicht die Referenz |
| `p17_schmaltexte.lua` | 17 | Format 2, 24 Schmucktexte zu 24 Byte in Feldern mit `b = 10`, `h = 16` (nach der Prüfung der Referenz 20.11.) | 0 / 0 / 0; je `paint` höchstens 2 Texte neu gemessen, alle Texte nach 12 Bildern da, Befehle je `paint` rund 1000 (Mac-Prüfstand) |

Test 13 (Modellwechsel 10 × hin und her): abwechselnd `p12_voll.lua` (20 × 64 px) und `p06_100_symbole.lua` (20 × 24 px) laden,
alle Masken zeichnen, dann `S.freigeben()`. Weder `luaRamAvailable` noch `luaBitmapsRamAvailable` dürfen dauerhaft abnehmen.

Test 14 (zwei Luas zeigen dasselbe Symbol) braucht zwei Luas mit der Referenz und eine beliebige Datei mit Symbol, z. B. `p00_bild.lua` in beiden.

Test 15 zusätzlich mit einer anderen Displaybreite: Mit `S.B = 640` (X14, Kante 38 statt 48) muss die Kopfprüfung alle 48-px-Dateien abweisen
ausser `fremdkante_48.png` (38 × 38). Erwartet 1 / 9 / 0.

## Ordner `symbole/`

- 176 gültige Masken: 44 Symbole × 24, 32, 48, 64 px, unverändert aus `Symbolsatz Entwurf/Masken/` (Graustufen, Farbtyp 0, 8 Bit, ohne Alpha).
- Kaputte Dateien unter gültigen Namen:

| Datei | Fall | Erwartet |
|---|---|---|
| (keine) `nichtda_48.png` | Test 1: Datei fehlt | «fehlt», kein Symbol, Hinweis |
| `abgeschnitten_48.png` | Test 2: die ersten 100 Byte von `akku_48.png` (Kopf gültig, Rest fehlt) | «abgeschnitten», kein `loadMask` |
| `leer_48.png` | Test 3: 0 Byte | «keine PNG», kein `loadMask` |
| `text_48.png` | Test 4: Text mit Endung `.png` | «keine PNG», kein `loadMask` |
| `riesig_48.png` | Test 5: gültige Graustufen-PNG 800 × 480 | «Kante 800x480 statt 48», kein `loadMask` |
| `fremdkante_48.png` | Test 15: gültige Graustufen-PNG 38 × 38 (X14-Grösse von 48 px) | bei 800 px Breite «Kante 38x38 statt 48» |
| `rgba_48.png` | Zusatz: 48 × 48, Farbtyp 6 (RGBA) | «nicht Graustufen 8 Bit» |
| `zugross_64.png` | Zusatz: 64 × 64 Graustufen mit Rauschen, über 4 KB | «grösser als 4 KB» |

## Selbsttest

`Selbsttest Simulator.png`: `p00_bild.lua` im fensterlosen Simulator (X18RS, Ethos 26.2.0) mit der Referenz. Zu sehen: Symbole 64/48/32/24 px
in der Farbe des Werts, fette Einheit neben dem Symbol (`%`, `m`) und ohne Symbol (`V`), keine Einheit beim Wert, wo sie fett oben steht,
Schmuck (Rahmen, Linien, Texte auf 24 Byte gekürzt, zwei Symbole unten rechts).
