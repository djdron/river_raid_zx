# River Raid für moderne ZX Spectrums

[English](README.md) | [Русский](README.ru.md) | [Українська](README.uk.md) | Deutsch | [Polski](README.pl.md) | [Italiano](README.it.md) | [Español](README.es.md) | [中文](README.zh.md) | [日本語](README.ja.md)

River Raid (Activision, Atari 8-bit, 1983, von Carol Shaw) auf den heutigen ZX-Spectrum-
Rechnern: dem **ZX Spectrum Next** und **TS-Conf** (ZX Evolution / Pentevo). Beide beruhen auf
dem C++-Port in [djdron/river_raid](https://github.com/djdron/river_raid), der ermittelt, wie
das Original alles macht, und Bild für Bild mit ihm abgeglichen ist. Die Spiellogik ist die des
Originals, Bild für Bild, im selben RAM an denselben Adressen; jeder Rechner zeigt sie mit
seiner eigenen Hardware.

Ein inoffizielles Fanprojekt zu Lernzwecken, ohne Verbindung zu Activision oder Microsoft. Das
Spiel ist nicht enthalten: Das Programm liest zur Laufzeit dein eigenes Cartridge-Abbild.

## Die Ports

| | [ZX Spectrum Next](next/README.de.md) | [TS-Conf](tsconf/README.de.md) (ZX Evolution / Pentevo) |
|---|---|---|
| Datei | `river_raid.nex` (im Browser geöffnet) | `river_raid_gs.spg` oder `river_raid_covox.spg` (aus Wild Commander gestartet) |
| Das ROM | `River_Raid.rom` im selben Ordner wie die .nex | `River_Raid.rom` irgendwo auf der SD-Karte (FAT16/32) |
| Der Fluss | Layer 2, die Uferpunkte jeder Zeile im Eintrag ihrer Farbe gezeichnet (eine Palette) | der 16-Farben-Modus, per Hardware gescrollt, die Uferpunkte jeder Zeile im Eintrag ihrer Farbe gezeichnet (eine Palette) |
| Gegner, Flugzeug, Raketen | Sprites | Sprites |
| Anzeige, Laufschrift | die Tilemap | Tile-Ebene 1 (wie die Tilemap des Next), Sprites |
| Ton | POKEY vom Programm emuliert in den DAC (zxnDMA), die reinen Töne auf dem AY | `_gs`: alles auf einem General Sound (POKEY vom eigenen Z80 der Karte emuliert, mono), ohne Karte die reinen Töne auf den AYs von TurboSound; `_covox`: POKEYs Rauschen von der Haupt-CPU auf einen Covox emuliert, die reinen Töne auf den AYs |
| CPU | 28 MHz (reicht auch mit 14) | 14 MHz (der General-Sound-Build reicht auch mit 7, der Covox-Build braucht 14) |
| TV | PAL 50 Hz oder NTSC 60 Hz (CAPS + 1) | PAL 50 Hz |
| Einzelheiten | [next/README.de.md](next/README.de.md) | [tsconf/README.de.md](tsconf/README.de.md) |

Das Spiel ist auf beiden vollständig: der Attract-Modus, die Spiele 1-8 (Start an Brücke 1, 5,
20 oder 50; ein Spieler oder zwei abwechselnd), das Flugzeug, Treibstoff und Depots, Gegner,
Panzer, die Raketen der Hubschrauber, Brücken, Punkte, Leben, Rekord, Pause, die Anzeige und
die Laufschrift mit dem Regenbogenlogo. Auf echter Hardware lief noch keiner: Beide werden auf
dem Emulator [Xpeccy+](https://github.com/dotkoval/xpeccy-plus) geprüft (seinen Next- und
TSConf-Kernen).

## Bezugsquelle

Die Programme werden bei jedem Push auf GitHub gebaut:
[Actions](https://github.com/djdron/river_raid_zx/actions), der Workflow `build`, seine drei Artefakte: `river_raid.nex`,
`river_raid_gs.spg` und `river_raid_covox.spg`. Du brauchst dein eigenes `River_Raid.rom`: das
Cartridge-Abbild, 8192 Bytes, ohne Header (wie es der C++-Port verwendet). Ohne es bittet eine
Meldung darum, und nach einem Tastendruck sucht das Programm erneut.

## Steuerung

| | Tastatur | Joystick |
|---|---|---|
| fliegen | Q A O P | Kempston |
| feuern | Leertaste oder M | Feuer |
| START | Enter | (Next: START auf einem Mega-Drive-Pad) |
| SELECT (das Spiel, 1-8) | G | (Next: A auf einem Mega-Drive-Pad) |
| Pause | H | |

Der Next hat noch ein paar Tasten mehr (PAL/NTSC, Ton, CPU-Takt, die Zeit des Bildes am
Rand): [next/README.de.md](next/README.de.md).

## Wie geprüft wird

Alles, was das Verhalten des Spiels ändert, wird zuerst im C++-Port gemacht, dann im Code,
den beide Ports teilen (`src/`). Jeder Port hat eine Prüfung, die das Programm auf dem Kern
von Xpeccy+ ohne Fenster laufen lässt, neben dem C++-Port mit derselben Eingabe und demselben
POKEY-Zähler, und beide nach jedem Bild vergleicht: den Zustand des Spiels, den
Flussgenerator, die Anzeige und das Bild Pixel für Pixel (`make check` für beide, oder
`make -C src/next check`, `make -C src/tsconf check`; ein erfundener Spieler spielt
Hunderttausende Bilder). Das Programm für den Next ist außerdem mit der Original-Cartridge
selbst verglichen, auf libatari800 (`make -C src/next check-original`).

## Bauen

```
make deps          # sjasmplus, den C++-Port und Xpeccy+ nach deps/ (git, ein C/C++-Compiler, make, cmake, zlib)
make               # beide: src/next/build/river_raid.nex, src/tsconf/build/river_raid_gs.spg und river_raid_covox.spg
make -C src/next   # nur den des Next (make -C src/tsconf: nur den von TS-Conf)
```

Zum Bauen genügt sjasmplus; die Prüfungen brauchen den Rest und dein ROM unter `rom/River_Raid.rom`.

## Das Repository

| Pfad | Was |
|---|---|
| `src/` | der Code, den beide Ports teilen: die Spiellogik, der Flussgenerator, die Platzierung der Objekte und die Kollisionen, die Zeichen der Anzeige, der Soundtreiber und die Emulation von POKEY (was sich zwischen den Maschinen unterscheidet, unter `ifdef NEXTBUILD` / `TSBUILD`) |
| `src/next/` | der eigene Code des ZX Spectrum Next, sein Makefile, Werkzeuge und Prüfungen ([next/README.de.md](next/README.de.md)) |
| `src/tsconf/` | der eigene Code von TS-Conf, sein Makefile, Werkzeuge und Prüfungen, das Programm für die General Sound in `gs/` ([tsconf/README.de.md](tsconf/README.de.md)) |
| `Makefile`, `tools/` | `make` und `make check` für beide Ports, `make deps` (`tools/get_deps.sh`), `tools/doc_languages.py` |
| `.github/workflows/build.yml` | der Build auf GitHub: die .nex und beide .spg |
| [docs/HOW_IT_WORKS.de.md](docs/HOW_IT_WORKS.de.md) | wie Bild, Kollisionen und Ton des Atari auf dem Next und auf TS-Conf entstehen, für alle |
| [next/NOTES.de.md](next/NOTES.de.md) | wie das Programm für den Next gemacht ist und was sich gezeigt hat, mit Zahlen |
| [tsconf/NOTES.de.md](tsconf/NOTES.de.md) | das Eigene des TS-Conf-Ports: die Platine, der INT, die General Sound und der Covox, der Start, mit Zahlen |
| [CODE.de.md](CODE.de.md) | der Code, den beide Ports teilen, Routine für Routine: das Spiel, der Fluss, die Kollisionen, der Ton |
| [next/CODE.de.md](next/CODE.de.md) | die eigenen Dateien des Next Routine für Routine, mit den auf ihm gemessenen Zahlen |
| [tsconf/CODE.de.md](tsconf/CODE.de.md) | der Assembler-Quelltext des TS-Conf-Ports Routine für Routine, und wie sich die beiden Maschinen unterscheiden |
| [HANDOFF.de.md](HANDOFF.de.md) | der Stand des Projekts, um die Arbeit fortzusetzen |

## Lizenz

Der eigene Code und die Dokumentation des Projekts stehen unter der MIT-Lizenz, siehe
[LICENSE](LICENSE). `src/next/palette.inc` und `src/tsconf/palette_ts.inc` sind aus dem
Palettenmodell des C++-Ports (MIT) erzeugt. `src/font.inc` ist der Zeichensatz von AltirraOS
(Copyright (C) 2008-2018 Avery Lee; frei zu kopieren und zu verbreiten mit seinem Hinweis, den
die Datei behält), wie ihn der C++-Port hat: das ROM des Atari-OS ist nicht Teil der Cartridge.
Die Prüfungen verwenden [Xpeccy+](https://github.com/dotkoval/xpeccy-plus) (MIT) und den Assembler [sjasmplus](https://github.com/z00m128/sjasmplus) (BSD-3); keines davon ist enthalten,
`make deps` holt sie. River Raid selbst (das ROM, sein Code, Grafik und Ton) gehört seinen
Rechteinhabern und fällt nicht unter diese Lizenz.
