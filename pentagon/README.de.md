# River Raid für den Pentagon 128

[English](README.md) | [Русский](README.ru.md) | [Українська](README.uk.md) | Deutsch | [Polski](README.pl.md) | [Italiano](README.it.md) | [Español](README.es.md) | [中文](README.zh.md) | [日本語](README.ja.md)

Der Port für den Pentagon 128: ein Z80 mit 3,5 MHz, 128K, ein AY, TR-DOS. Seine eigenen Dateien,
sein Makefile und Build liegen in `src/pentagon/`. Das Spiel selbst (seine Logik, die Anzeige,
der Flussgenerator, die Zeichen der Anzeige, der Soundtreiber) ist der Code, den es mit den Ports
für den ZX Spectrum Next und TS-Conf in `src/` teilt ([die Hauptseite](../README.de.md)), auf die
Art des Pentagon gezeigt: schwarzweiß, auf dem gewöhnlichen Spectrum-Bildschirm. 50 Hz: das
Bild des Rechners.

Eine Diskette, `river_raid.scl` (TR-DOS): `RUN "RIVERRAI"`. Das Programm findet dein Cartridge
selbst: die Datei `RIVERRAI.D` in Laufwerk A oder B (unten).

Wie es gemacht ist und was sich gezeigt hat, mit Zahlen: [NOTES.de.md](NOTES.de.md). Der
Quelltext Routine für Routine: [CODE.de.md](CODE.de.md). Wie das Spiel auf allen Rechnern
funktioniert, für alle: [docs/HOW_IT_WORKS.de.md](../docs/HOW_IT_WORKS.de.md).

- Das Bild: ein Bildschirm (A), schwarzweiß: das Ufer schwarz, die Kante jeder zweite Punkt, das
  Wasser weiß. Der Fluss ist 240 Punkte breit (die 160 Farbtakte des Atari 1,5-mal so breit: ein
  Takt 2 Punkte, dann 1) und 160 Zeilen hoch; die 32 Zeilen der Anzeige darunter. Ein Bild alle
  2 Bilder des Spiels: 25 pro Sekunde.
- Kein zweiter Bildschirm: jedes Bild wird in den gezeigten Bildschirm gezeichnet, hinter dem
  Strahl (eine Zeile erst, wenn der Strahl sie gelesen hat, und fertig, bevor er sie ein Bild
  später wieder liest), mit abgeschalteten Interrupts. Kein Reißen, kein Flimmern.
- Der Fluss: jede Zeile wird einmal, wenn das Spiel sie macht, in Code verwandelt, der ihre 30
  Bytes ausgibt (`LD DE,nn` / `PUSH DE`, schwarz mit `PUSH BC`), aufbewahrt in einem Ring in
  Bank 3. Ein Bild führt den Code der 160 Zeilen aus, einen je Zeile.
- Die Objekte, das Flugzeug, sein Geschoss, der Panzer und die Raketen kommen per OR über den
  Fluss (die Jets und der Panzer per XOR: weiß auf dem schwarzen Ufer). Ihre Bilder werden beim
  Start gemacht, schon breit und um 0-7 Punkte nach rechts verschoben (Banks 7 und 6), und von
  oben nach unten nach ihren Zeilen gezeichnet.
- Die Dekorationen (Häuser, Straßen, Berge) sind im Bild der Flusszeile selbst.
- Die Anzeige: die Punkte, die Treibstoffanzeige und ihre Nadel, die Leben und die Brücke, 3
  Zeilen Zeichen, geschrieben, wenn sie sich ändern. Keine Laufschrift und kein Regenbogenlogo.
- Der Ton: die reinen Töne auf dem AY (der Piepton beim Start, der Motor, das Feuern, die
  Raketen: ein Chip, drei Kanäle). Das Rauschen (die Explosionen, das Rauschen des Flusses)
  fehlt.
- Die Steuerung: Q A O P, Space oder M zum Feuern, Enter START, G SELECT, H Pause, T die Arbeit
  des Bildes am Rand; ein Kempston-Joystick (Port $1F).

Geschwindigkeit, auf dem Pentagon von Xpeccy+ (Bilder des Spiels pro Sekunde, von den 50 des
Atari; Bilder pro Sekunde, von 25):

| Lauf | Spiel | Bilder |
|---|---|---|
| der Attract-Modus, 3 000 Bilder | 48,7 | 25,0 |
| der erfundene Spieler, vom Anfang | 48,3 | 24,8 |
| volle Geschwindigkeit, immer feuernd, vom Anfang (`-stress`) | 47,8 | 24,6 |
| der erfundene Spieler ab Brücke 5, kann nicht abstürzen, 15 000 Bilder | 44,9 | 22,6 |
| der erfundene Spieler ab Brücke 80, 15 000 Bilder | 44,5 | 22,4 |
| `-stress` ab Brücke 80, 15 000 Bilder | 43,6 | 21,9 |
| der erfundene Spieler ab Brücke 80, kann nicht abstürzen, 30 000 Bilder (bis Brücke 106) | 36,8 | 18,4 |
| `-stress` ab Brücke 80, kann nicht abstürzen, 30 000 Bilder (bis Brücke 125) | 33,7 | 16,9 |

Braucht die Arbeit eines Bildes länger als 2 Bilder, braucht sie 3, und das Spiel läuft
entsprechend langsamer. Ab Brücke 80 stürzt der erfundene Spieler oft ab (etwa 45-mal in 15 000 Bildern), und die Bilder eines Neustarts sind leicht; ohne Abstürze, mit allen Slots belegt, sind es die letzten zwei Zeilen.

Speicher: $4000 Bildschirm A, die Variablen und der Stack; $6000 das RAM des Atari (sein
$0000-$1FFF) mit den Tabellen des Ports in seinen Lücken; $8000 das Programm (Bank 2; das
Zeichnen der Sprites bei $9E00, das Cartridge bei $A000, seine Daten ab $B48D benutzt); bei $C000
das Spiel (Bank 0), der Code der Flusszeilen (Bank 3), die Bilder der Sprites (Banks 7 und 6).
Die Banks 1 und 4 sind frei.

Diese Befehle laufen in `src/pentagon/` (von oben: `make -C src/pentagon …`; `make deps` oben):

    make            build/river_raid.scl: das Spiel auf einem TR-DOS-Diskettenabbild
                    (RUN "RIVERRAI"), ohne Cartridge darauf
    make trd-rom    build/river_raid_rom.trd: dasselbe mit deinem ROM darauf (RIVERRAI.D): nur
                    deins, behalte es für dich
    make check      lässt den Test-Build auf dem Pentagon von Xpeccy+ laufen und vergleicht ihn
                    nach jedem Bild mit dem C++-Port (FRAMES=... wie viele, standardmäßig 3000),
                    bootet dann die Diskette mit deinem ROM darauf (die Pentagon-ROMs von Xpeccy+
                    und TR-DOS 5.04T)

Die .scl wird auch auf GitHub gebaut (der Workflow `build`: sein Artefakt). Das Cartridge: lege
River_Raid.rom (8192 Bytes) als Datei `RIVERRAI.D` auf die Diskette in Laufwerk A oder B (Name
und Typ in beliebiger Schreibweise; `make trd-rom` macht das). Ohne: eine Meldung ("Put the
cartridge file River_Raid.rom onto disk A or B as RIVERRAI.D"), und nach einer Taste werden die
Laufwerke wieder angesehen. Bis zum ersten Bild ist der Bildschirm schwarz.

`build/tools/pncheck` spielt auch: `-bot N` (der erfundene Spieler), `-stress`, `-start N`;
PNBRIDGE=n (jedes Spiel ab Brücke n), PNGHOST=1 (das Flugzeug kann nicht abstürzen), NXGAME=n;
PNPROF, PNSLOW, PNOVER=Datei (wohin die Zeit geht: `tools/slow.py`, `tools/over.py`), PNBEAM=Datei
(die Schreibvorgänge jedes Bildes gegen den Strahl: `tools/beam.py`), PNLINES=Datei,
PNWAV/PNWAVCPP=Datei (die Töne des AY und des C++-Ports, zum Anhören). `pncheck -trd Diskette
build Bilder out.ppm` bootet eine Diskette.
