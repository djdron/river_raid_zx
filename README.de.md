# River Raid für moderne ZX Spectrums

[English](README.md) | [Русский](README.ru.md) | [Українська](README.uk.md) | Deutsch | [Polski](README.pl.md) | [Italiano](README.it.md) | [Español](README.es.md) | [中文](README.zh.md) | [日本語](README.ja.md)

River Raid (Activision, Atari 8-bit, 1983, von Carol Shaw) auf den heutigen ZX-Spectrum-
Rechnern: dem **ZX Spectrum Next** und **TS-Conf** (ZX Evolution / Pentevo), und auf dem **Pentagon 128** und dem **ZX Spectrum 128K** und **48K**. Alle beruhen auf
dem C++-Port in [djdron/river_raid](https://github.com/djdron/river_raid), der ermittelt, wie
das Original alles macht, und Bild für Bild mit ihm abgeglichen ist. Die Spiellogik ist die des
Originals, Bild für Bild, im selben RAM an denselben Adressen; jeder Rechner zeigt sie mit
seiner eigenen Hardware.

Ein inoffizielles Fanprojekt zu Lernzwecken, ohne Verbindung zu Activision oder Microsoft. Das
Spiel ist nicht enthalten: Das Programm liest zur Laufzeit dein eigenes Cartridge-Abbild.

## Die Ports

| | [ZX Spectrum Next](next/README.de.md) | [TS-Conf](tsconf/README.de.md) (ZX Evolution / Pentevo) | [Pentagon 128 / ZX Spectrum 128K](pentagon/README.de.md) | [ZX Spectrum 48K](pentagon/README.de.md) (in Arbeit) |
|---|---|---|---|---|
| Datei | `river_raid.nex` (im Browser geöffnet) | `river_raid.spg` (aus Wild Commander gestartet) | `river_raid.scl`, eine TR-DOS-Diskette (`RUN "RIVERRAI"`); `river_raid.tap` auf dem 128K (Tape Loader); beide enthalten den 128K-Build und den Turbo-Build, ein Geschwindigkeitstest wählt | `river_raid48.tap` (`LOAD ""`) |
| Das ROM | `River_Raid.rom` im selben Ordner wie die .nex | `River_Raid.rom` irgendwo auf der SD-Karte (FAT16/32) | `RIVERRAI.D` auf der Diskette in Laufwerk A oder B; auf dem Band eine CODE-Datei hinter dem Spiel | auf dem Band eine CODE-Datei nach dem Spiel |
| Der Fluss | Layer 2, die Uferpunkte jeder Zeile im Eintrag ihrer Farbe gezeichnet (eine Palette) | der 16-Farben-Modus, per Hardware gescrollt, die Uferpunkte jeder Zeile im Eintrag ihrer Farbe gezeichnet (eine Palette) | der Spectrum-Bildschirm, in Farbe durch die Attribute (oder schwarzweiß, C): jede Zeile einmal in Code verwandelt, der sie ausgibt; alle 2 Bilder ein Bild (alle 3, solange 2 nicht reichen), hinter dem Strahl gezeichnet; im Turbo-Build in jedem Frame, in den nicht gezeigten Bildschirm | der Bildschirm des Spectrum, schwarzweiß: jede Zeile einmal in Code verwandelt, der sie pusht (kürzer als der des 128K), jedes Bild hinter dem Strahl neu gezeichnet, die Reihen jedes Sprites zwei auf einmal gleich nach denen des Flusses |
| Gegner, Flugzeug, Raketen | Sprites | Sprites | über den Fluss gezeichnet (ihre Bilder beim Start gemacht; der 128K-Build macht sie schon verschoben, der Turbo-Build verschiebt sie beim Zeichnen) | über den Fluss gezeichnet, beim Zeichnen verschoben (wie im Turbo-Build) |
| Anzeige, Laufschrift | die Tilemap | Tile-Ebene 1 (wie die Tilemap des Next), Sprites | die Zeichen der Anzeige; keine Laufschrift, kein Logo | die Zeichen des Panels |
| Ton | POKEY vom Programm emuliert in den DAC (zxnDMA), die reinen Töne auf dem AY | die reinen Töne auf den AYs, der Rest (Rauschen, Explosionen, die Rakete) auf einer General Sound, wenn eine da ist (POKEY vom eigenen Z80 der Karte emuliert), sonst auf dem Covox (von der Haupt-CPU, wie auf der Karte); mono | alles auf dem AY: die reinen Töne, die Geräusche durch das Rauschen des AY über einen tiefen Ton | alles auf dem AY, wie beim 128K (wo einer da ist) |
| CPU | 28 MHz (reicht auch mit 14, fast mit 7; bei 3,5 der ganze Ton auf dem ersten AY, wie beim Pentagon) | 14 MHz (reicht auf dem Covox auch mit 7, mit einer General Sound mit 3,5; auf dem Covox bei 3,5 der ganze Ton auf dem ersten AY, wie beim Pentagon) | 3,5 MHz: 25 Bilder in der Sekunde, 21–24 an den vollsten Stellen (ab Brücke 80); der Turbo-Build bei 7 oder 14 MHz (Pentagon 1024 SL, Scorpion ZS 256 Turbo+, ZX Evolution): zwei Bildschirme, 50 Bilder in der Sekunde | 3,5 MHz: 12–20 Bilder pro Sekunde, das Spiel in der Geschwindigkeit des Atari |
| TV | PAL 50 Hz oder NTSC 60 Hz (CAPS + 1) | PAL 50 Hz | PAL 50 Hz | PAL 50 Hz |
| Einzelheiten | [next/README.de.md](next/README.de.md) | [tsconf/README.de.md](tsconf/README.de.md) | [pentagon/README.de.md](pentagon/README.de.md) | [pentagon/README.de.md](pentagon/README.de.md) |

Das Spiel ist auf allen dreien vollständig: der Attract-Modus, die Spiele 1-8 (Start an Brücke
1, 5, 20 oder 50; ein Spieler oder zwei abwechselnd), das Flugzeug, Treibstoff und Depots,
Gegner, Panzer, die Raketen der Hubschrauber, Brücken, Punkte, Leben, Rekord, Pause, die
Anzeige; auf dem Next und TS-Conf auch die Laufschrift mit dem Regenbogenlogo. Alle drei sind
in Farbe und spielen alle Töne. Auf echter Hardware lief noch keiner: Alle werden auf dem Emulator
[Xpeccy+](https://github.com/dotkoval/xpeccy-plus) geprüft (seinen Next-, TSConf- und
Pentagon-Kernen). Der 48K-Build (im Pentagon-Port, in Arbeit) ist schwarzweiß.

## Bezugsquelle

Die Programme werden bei jedem Push auf GitHub gebaut:
[Actions](https://github.com/djdron/river_raid_zx/actions), der Workflow `build`, seine vier Artefakte: `river_raid.nex`,
`river_raid.spg`, `river_raid.scl` und `river_raid.tap`. Du brauchst dein eigenes `River_Raid.rom`: das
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
Rand): [next/README.de.md](next/README.de.md). Auf TS-Conf und dem Pentagon zeigt T die Arbeit
des Bildes am Rand; auf TS-Conf CAPS + 3 die Geschwindigkeit der CPU; auf dem Pentagon C Farbe oder schwarzweiß.
Auf dem Next und TS-Conf schaltet C zwischen den NTSC- und PAL-Farben und V zwischen den Farbmodellen Altirra und atari800, wie im C++-Port.

## Wie geprüft wird

Alles, was das Verhalten des Spiels ändert, wird zuerst im C++-Port gemacht, dann im Code,
den alle Ports teilen (`src/`). Jeder Port hat eine Prüfung, die das Programm auf dem Kern
von Xpeccy+ ohne Fenster laufen lässt, neben dem C++-Port mit derselben Eingabe und demselben
POKEY-Zähler, und beide nach jedem Bild vergleicht: den Zustand des Spiels, den
Flussgenerator, die Anzeige und das Bild Pixel für Pixel (`make check` für alle, oder
`make -C src/next check`, `make -C src/tsconf check`, `make -C src/pentagon check`; ein erfundener Spieler spielt
Hunderttausende Bilder). Das Programm für den Next ist außerdem mit der Original-Cartridge
selbst verglichen, auf libatari800 (`make -C src/next check-original`).

## Bauen

```
make deps          # sjasmplus, den C++-Port und Xpeccy+ nach deps/ (git, ein C/C++-Compiler, make, cmake, zlib)
make               # alle: src/next/build/river_raid.nex, src/tsconf/build/river_raid.spg, src/pentagon/build/river_raid.scl, river_raid.tap
make -C src/next   # nur den des Next (make -C src/tsconf, make -C src/pentagon: nur deren)
```

Zum Bauen genügt sjasmplus; die Prüfungen brauchen den Rest und dein ROM unter `rom/River_Raid.rom`.

## Das Repository

| Pfad | Was |
|---|---|
| `src/` | der Code, den alle Ports teilen: die Spiellogik, der Flussgenerator, die Platzierung der Objekte und die Kollisionen, die Zeichen der Anzeige, der Soundtreiber und die Emulation von POKEY (was sich zwischen den Maschinen unterscheidet, unter `ifdef NEXTBUILD` / `TSBUILD` / `PNBUILD`) |
| `src/next/` | der eigene Code des ZX Spectrum Next, sein Makefile, Werkzeuge und Prüfungen ([next/README.de.md](next/README.de.md)) |
| `src/tsconf/` | der eigene Code von TS-Conf, sein Makefile, Werkzeuge und Prüfungen, das Programm für die General Sound in `gs/` ([tsconf/README.de.md](tsconf/README.de.md)) |
| `src/pentagon/` | der eigene Code des Pentagon, sein Makefile, Werkzeuge und Prüfungen ([pentagon/README.de.md](pentagon/README.de.md)) |
| `Makefile`, `tools/` | `make` und `make check` für alle Ports, `make deps` (`tools/get_deps.sh`), `tools/doc_languages.py` |
| `.github/workflows/build.yml` | der Build auf GitHub: die .nex, die .spg, die .scl, die .tap und die .tap des 48K |
| [docs/HOW_IT_WORKS.de.md](docs/HOW_IT_WORKS.de.md) | wie Bild, Kollisionen und Ton des Atari auf dem Next, auf TS-Conf und auf dem Pentagon entstehen, für alle |
| [next/NOTES.de.md](next/NOTES.de.md) | wie das Programm für den Next gemacht ist und was sich gezeigt hat, mit Zahlen |
| [tsconf/NOTES.de.md](tsconf/NOTES.de.md) | das Eigene des TS-Conf-Ports: die Platine, der INT, die General Sound und der Covox, der Start, mit Zahlen |
| [pentagon/NOTES.de.md](pentagon/NOTES.de.md) | das Eigene des Pentagon-Ports: das Bild hinter dem Strahl, der Code der Flusszeilen, die Sprites, die Diskette, mit Zahlen |
| [CODE.de.md](CODE.de.md) | der Code, den alle Ports teilen, Routine für Routine: das Spiel, der Fluss, die Kollisionen, der Ton |
| [next/CODE.de.md](next/CODE.de.md) | die eigenen Dateien des Next Routine für Routine, mit den auf ihm gemessenen Zahlen |
| [tsconf/CODE.de.md](tsconf/CODE.de.md) | der Assembler-Quelltext des TS-Conf-Ports Routine für Routine, und wie sich die beiden Maschinen unterscheiden |
| [pentagon/CODE.de.md](pentagon/CODE.de.md) | der Assembler-Quelltext des Pentagon-Ports Routine für Routine |
| [HANDOFF.de.md](HANDOFF.de.md) | der Stand des Projekts, um die Arbeit fortzusetzen |

## Lizenz

Der eigene Code und die Dokumentation des Projekts stehen unter der MIT-Lizenz, siehe
[LICENSE](LICENSE). `src/next/palette.inc`, `palettes.inc` und `src/tsconf/palette_ts.inc`, `palettes_ts.inc` sind aus dem
Palettenmodell des C++-Ports (MIT) erzeugt. `src/font.inc` ist der Zeichensatz von AltirraOS
(Copyright (C) 2008-2018 Avery Lee; frei zu kopieren und zu verbreiten mit seinem Hinweis, den
die Datei behält), wie ihn der C++-Port hat: das ROM des Atari-OS ist nicht Teil der Cartridge.
Die Prüfungen verwenden [Xpeccy+](https://github.com/dotkoval/xpeccy-plus) (MIT) und den Assembler [sjasmplus](https://github.com/z00m128/sjasmplus) (BSD-3); keines davon ist enthalten,
`make deps` holt sie. River Raid selbst (das ROM, sein Code, Grafik und Ton) gehört seinen
Rechteinhabern und fällt nicht unter diese Lizenz.
