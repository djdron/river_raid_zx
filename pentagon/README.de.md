# River Raid für den Pentagon 128

[English](README.md) | [Русский](README.ru.md) | [Українська](README.uk.md) | Deutsch | [Polski](README.pl.md) | [Italiano](README.it.md) | [Español](README.es.md) | [中文](README.zh.md) | [日本語](README.ja.md)

Der Port für den Pentagon 128: ein Z80 mit 3,5 MHz, 128K, ein AY, TR-DOS. Seine eigenen Dateien,
sein Makefile und Build liegen in `src/pentagon/`. Das Spiel selbst (seine Logik, die Anzeige,
der Flussgenerator, die Zeichen der Anzeige, der Soundtreiber) ist der Code, den es mit den Ports
für den ZX Spectrum Next und TS-Conf in `src/` teilt ([die Hauptseite](../README.de.md)), auf die
Art des Pentagon gezeigt: auf dem gewöhnlichen Spectrum-Bildschirm, in Farbe (durch die
Attribute) oder schwarzweiß. 50 Hz: das Bild des Rechners.

Eine Diskette, `river_raid.scl` (TR-DOS): `RUN "RIVERRAI"`. Das Programm findet dein Cartridge
selbst: die Datei `RIVERRAI.D` in Laufwerk A oder B (unten).

Ein Band, `river_raid.tap`, für den ZX Spectrum 128K und +2 (Tape Loader im 128-Menü): dasselbe
Programm, das beim Start die Maschine an der Länge ihres Frames erkennt und das Bild nach ihrem
Strahl zeichnet. Das Cartridge kommt hinter dem Spiel als CODE-Datei aufs Band
(`tools/rom2tap.py` hängt es an; `tools/rom2trd.py` legt es auf eine Diskette).

Wie es gemacht ist und was sich gezeigt hat, mit Zahlen: [NOTES.de.md](NOTES.de.md). Der
Quelltext Routine für Routine: [CODE.de.md](CODE.de.md). Wie das Spiel auf allen Rechnern
funktioniert, für alle: [docs/HOW_IT_WORKS.de.md](../docs/HOW_IT_WORKS.de.md).

- Das Bild: ein Bildschirm (A). Die Punkte sind in Farbe und schwarzweiß dieselben: das Ufer wenige
  Punkte (nach seinem Farbton), die Kante jeder zweite Punkt, das Wasser leer. In Farbe (C schaltet
  um; das Programm startet in Farbe) geben die Attribute das Papier: die Felder des Ufers grün, die
  mit Wasser cyan, die Straße der Brücke weiß, die Tinte schwarz; kein BRIGHT; die obersten 16
  Zeilen des Flusses bleiben schwarz. Der Fluss ist 240 Punkte breit (die 160 Farbtakte des Atari
  1,5-mal so breit: ein Takt 2 Punkte, der nächste 1) und 160 Zeilen hoch; darunter 32 Zeilen
  Anzeige. Ein Bild alle 2 Spiel-Frames, 25 in der Sekunde, oder alle 3, solange 2 nicht reichen
  (16,7 in der Sekunde): das Spiel hält das Tempo des Atari.
  Schneller als 3,5 MHz (der 7-MHz-Turbo des Pentagon 1024, die 14 des ZX Evolution) ein Bild jeden Frame, 50 in der
  Sekunde, und alle 2, solange 1 nicht reicht.
- Kein zweiter Bildschirm: jedes Bild wird direkt in den gezeigten Bildschirm hinter dem Strahl
  gezeichnet (eine Zeile erst, nachdem der Strahl sie gelesen hat, und bevor er sie ein Bild
  später liest), mit abgeschalteten Interrupts: zuerst die Farbzeilen, dann die Flusszeilen,
  dann die Sprites. Kein Reißen, kein Flackern.
- Der Fluss: jede Zeile wird einmal, wenn das Spiel sie macht, zu Code, der ihre 30 Bytes
  schreibt (`LD DE,nn` / `PUSH DE`, Schwarz `PUSH BC`); er liegt in einem Ring in Bank 6. Ein
  Bild sind 160 solcher Codes, einer pro Bildschirmzeile. Die Farbzeilen (eine pro 8 Zeilen)
  sind Code derselben Art.
- Die Objekte, das Flugzeug, sein Geschoss, der Panzer und die Raketen werden per OR über den
  Fluss gelegt (die Jets per XOR, der Panzer durch eine Maske: auf jedem Muster sichtbar). Ihre
  Bilder werden beim Start gemacht, schon gestreckt und um 0-7 Punkte nach rechts verschoben
  (Bänke 7, 3 und 4), und Zeile für Zeile gezeichnet, abwechselnd von links nach rechts und
  zurück. Das Tanklager und das Flugzeug immer in der dickeren Fassung, der Ballon mit dünnen
  Seilen auf beiden Seiten, das Geschoss immer 2 Punkte breit, die Brücke gerastert (dunkler als
  die Straße) statt schwarz.
- Die Dekorationen (Häuser, Straßen, Berge) sind einfach im Bild der Flusszeile.
- Die Anzeige: Punkte, Tankanzeige und ihre Nadel, Leben und Brücke, 3 Zeichenzeilen, geschrieben,
  wenn sie sich ändern. Ohne Laufschrift und Regenbogen-Logo.
- Der Ton: alles auf dem AY. Die reinen Töne (Startsignal, Motor, Schüsse, Raketen) wie auf den
  anderen Rechnern; die POKEY-Geräusche (das Brummen des Motors, ein Absturz, Explosionen, das
  Platzen einer Granate) durch das Rauschen des AY über einen tiefen Ton, die Rakete des
  Hubschraubers summt (Ton und Rauschen). Derselbe Code spielt den Ton von TS-Conf und dem Next
  bei 3,5 MHz.
- Steuerung: Q A O P, Leertaste oder M Feuer, Enter START, G SELECT, H Pause, C Farbe oder
  schwarzweiß, T die Arbeit des Frames am Rand; Kempston-Joystick (Port $1F).

Geschwindigkeit auf Xpeccy+s Pentagon und ZX Spectrum 128K, in Farbe (Spiel-Frames pro Sekunde,
von 50 des Atari; Bilder pro Sekunde, von 25; die Zeit des Starts zählt in den ersten beiden
Zeilen mit; der erfundene Spieler kann nicht abstürzen):

| Lauf | Pentagon: Spiel | Bilder | 128K: Spiel | Bilder |
|---|---|---|---|---|
| der Attract-Modus, 3 000 Frames | 47,5 | 24,8 | 47,3 | 24,9 |
| volle Geschwindigkeit, immer feuernd, ab dem Start (`-stress`), 3 000 Frames | 47,5 | 24,7 | 47,3 | 24,7 |
| der erfundene Spieler ab Brücke 1, 9 000 Frames | 49,1 | 24,9 | 49,0 | 24,6 |
| der erfundene Spieler ab Brücke 5, 15 000 Frames | 49,4 | 24,7 | 49,3 | 24,1 |
| der erfundene Spieler ab Brücke 80, 30 000 Frames | 49,6 | 23,1 | 49,5 | 21,4 |
| `-stress` ab Brücke 80, 30 000 Frames | 49,3 | 19,5 | 49,5 | 17,6 |

Wenn die Arbeit eines Bilds nicht in 2 Frames passt, dauern die nächsten Zyklen je 3 Frames,
solange die Arbeit schwer bleibt: das Spiel hält das Tempo des Atari, und es werden weniger
Bilder gezeichnet. Über 24 Strecken der Brücken 1-20 (die Seeds 1-24 des erfundenen Spielers, je
18 500 Frames): auf dem Pentagon 3 828 Zyklen von 3 von 220 211, insgesamt 173 Spiel-Frames
verloren; auf dem 128K 13 240 und 603. Von der Arbeit eines Zyklus ist der Code der Flusszeilen
ein Viertel (~37 000 Takte), das Zeichnen der Sprites ~13 400.

Bei 7 MHz (der Pentagon von Xpeccy+ mit eingeschaltetem Turbo, `PNTURBO=2`), je 3 000 Frames,
Bilder pro Sekunde von 50: der Attract-Modus 50,0; der erfundene Spieler ab Brücke 1 49,8, ab
Brücke 20 49,3; `-stress` ab Brücke 20 49,2, ab Brücke 50 47,8; das Spiel überall 48,6 (mit der
Zeit des Starts). Bei 14 MHz (`PNTURBO=4`) 50,0 in all diesen Läufen, auch `-stress` ab Brücke
50 (beim erfundenen Spieler 49,8–49,9: ein Frame je Reset für die Messung des Tempos); das Spiel
49,1–49,3. Jedes Bild hinter dem Strahl, auch auf dem 128K. Das Tempo des Prozessors wird beim
Start gemessen, noch einmal in jedem Reset (ein Absturz, ein neues Spiel), wenn Zyklen von 2
(bei 14 MHz von 1) immer wieder zu spät kommen, und bei 7 MHz, wenn ein Zyklus von 1 länger als
sein Frame ist: ein heruntergeschalteter Turbo oder einer von 7 auf 14 wird nach wenigen Frames
erkannt, einer von 3,5 MHz aus eingeschaltet beim nächsten Absturz. Auf dem Scorpion ZS 256
Turbo+ von Xpeccy+ bei 7 MHz (`PNMACHINE=SCORPTP`) 49,4–50,0 in all diesen Läufen.

Speicher: $4000 Bildschirm A, Variablen und Stack; $6000 der RAM des Atari ($0000-$1FFF) mit den
Tabellen des Ports in seinen Lücken; $8000 das Programm (Bank 2; Code, den der Start nicht
braucht, wird am Ende des Starts über den Startcode kopiert, das Zeichnen der Sprites bei $A000,
das Cartridge bei $A000-$BFFF, seine Daten ab $B48D benutzt); bei $C000 das Spiel (Bank 0), der
Code der Fluss- und Farbzeilen (Bank 6), die Bilder der Sprites (Bänke 7 und 3), die Frames des
Panzers und der beim Start kopierte Code (Bank 4), die Dekorationen (Bank 1).

Diese Befehle laufen in `src/pentagon/` (von oben: `make -C src/pentagon …`; `make deps` im
Wurzelverzeichnis):

    make            build/river_raid.scl: das Spiel auf einem TR-DOS-Diskettenabbild
                    (RUN "RIVERRAI"), ohne das Cartridge
    make trd-rom    build/river_raid_rom.trd: dasselbe mit deinem ROM auf der Diskette
                    (RIVERRAI.D): nur deins, nicht weitergeben
    make check      startet den Test-Build auf dem Pentagon in Xpeccy+ und vergleicht ihn nach
                    jedem Frame mit dem C++-Port (FRAMES=... wie viele, Vorgabe 3000), dann
                    bootet es die Diskette mit deinem ROM (Pentagon-ROM aus Xpeccy+ und TR-DOS
                    5.04T)
    make tap        build/river_raid.tap: das Spiel auf Band (ZX Spectrum 128K, +2), ohne
                    Cartridge
    make tap-rom    build/river_raid_rom.tap: dasselbe mit deinem ROM: nur für dich
    make check128   der Test-Build auf Xpeccy+s ZX Spectrum 128K gegen den C++-Port, dann
                    das Band mit deinem ROM dort abgespielt (seine 128K-ROMs)

Die .scl wird auch auf GitHub gebaut (Workflow `build`: sein Artefakt). Das Cartridge: lege
River_Raid.rom (8192 Bytes) als Datei `RIVERRAI.D` auf die Diskette in Laufwerk A oder B (Name
und Typ in beliebiger Schreibweise; `make trd-rom` tut das). Ohne sie eine Meldung ("Put the
cartridge file River_Raid.rom onto disk A or B as RIVERRAI.D"), und nach einer Taste werden die
Laufwerke erneut durchsucht. Bis zum ersten Bild ist der Bildschirm schwarz.

`build/tools/pncheck` spielt auch: `-bot N` (der erfundene Spieler), `-stress`, `-start N`;
PNBRIDGE=n (jedes Spiel ab Brücke n), PNGHOST=1 (das Flugzeug stürzt nicht ab), NXGAME=n; PNPROF,
PNSLOW, PNOVER=file (wohin die Zeit geht: `tools/slow.py`, `tools/over.py`), PNCYC=file (Frames und
Arbeit jedes Zyklus: `tools/cycles.py` vergleicht zwei Builds Zyklus für Zyklus), PNBEAM=file (die
Schreibvorgänge jedes Bildes gegenüber dem Strahl: `tools/beam.py`), PNCOLOUR=n (Farbe und
schwarzweiß im Wechsel alle n Frames), PNLINES=file, PNWAV/PNWAVCPP=file (der Ton des AY und des
C++-Ports, zum Anhören), PNSPR (die Sprite-Einträge am Ende). `pncheck -trd disk build frames
out.ppm` bootet eine Diskette. `PNMACHINE=ZX128` lässt alles auf dem 128K laufen; `pncheck -tap
band build frames out.ppm` spielt dort ein Band ab.

PNTURBO=2: der Turbo an (der Prozessor doppelt so schnell, der Frame derselbe); PNTURBOAT=f:m:
auf m umgeschaltet beim Spiel-Frame f, das Tempo und die Zyklen, wie das Programm sie sieht, bei
jeder Änderung ausgegeben. PNMACHINE=P1024 oder SCORPTP: der Pentagon 1024 SL oder der Scorpion
ZS 256 Turbo+ von Xpeccy+, ihr Turbo der der Platine (nach dem Reset gesetzt).

PNOVLO/PNOVHI (mehr Bilder in PNOVER), PNPHASE=1 (die Takte von PNOVER auch nach Teilen des
Zyklus), PNSPRB=1, PNSND=1, PNSKIP=1 (was ein Weglassen von Arbeit bestenfalls brächte:
Sprite-Bytes über leeren, AY bei unverändertem POKEY, Wörter, die schon auf dem Bildschirm
stehen); `tools/routes.sh` (FRAMES=n) spielt die Seeds 1-27 des erfundenen Spielers ab Brücke 1
und zählt die langsamen Bilder über alle.
