# River Raid für TS-Conf

[English](README.md) | [Русский](README.ru.md) | [Українська](README.uk.md) | Deutsch | [Polski](README.pl.md) | [Italiano](README.it.md) | [Español](README.es.md) | [中文](README.zh.md) | [日本語](README.ja.md)

Der Port auf TS-Conf (ZX Evolution / Pentevo): eigene Dateien, Makefile und Build in
`src/tsconf/`, das Spiel selbst (Spiellogik, Anzeige, Flussgenerator, die Zeichen des Panels,
der Soundtreiber) der Code, den es mit dem Port für den ZX Spectrum Next in `src/` teilt
([next/README.de.md](../next/README.de.md); beide: [die Hauptseite](../README.de.md)), auf die Art des TS-Conf gezeigt.
Nur 50 Hz (PAL): das Bild der Platine.

Ein Programm, `river_raid.spg`, für Wild Commander (SPG 1.0). Die reinen Töne auf den AYs des
TurboSound; die Geräusche auf einer General Sound (der Originalkarte oder einer NeoGS), wenn der
Start eine findet: 14, 7 oder 3,5 MHz (CAPS + 3). Ohne sie die Geräusche auf dem Covox (Port
$FB), die Samples macht die Haupt-CPU: 14 oder 7 MHz (bei 3,5 der ganze Ton auf dem ersten AY, wie beim Pentagon).

Wie es auf beiden Maschinen funktioniert, für alle: [docs/HOW_IT_WORKS.de.md](../docs/HOW_IT_WORKS.de.md).

Wie es auf dieser Platine gemacht ist und was sich zeigte, mit Zahlen: [NOTES.de.md](NOTES.de.md).

Der Quelltext Routine für Routine, was am gemeinsamen Code des Next geändert ist, und eine Tabelle, wie sich die beiden Maschinen unterscheiden: [CODE.de.md](CODE.de.md).

- Der Fluss: der 16-Farben-Modus, 320x240, eine Bildzeile 256 Bytes (160 an ihrem Anfang), 512
  Zeilen als Ring, von der Hardware gescrollt (GYOFFS); eine neue Flusszeile wird direkt in
  ihre Reihe geschrieben (`render.asm`), ohne Kopien.
- Die Uferfarbe pro Zeile: eine Palette (PALSEL 0) hält die Uferfarben, die zwei Grüntöne
  und die Straßenfarben an der Brücke (Einträge 1 und 9-15, einmal beim Start gesetzt), dazu 2
  und 3 Kante und Wasser; die Uferpunkte jeder neuen Zeile werden im Eintrag ihrer Farbe
  gezeichnet (`line_bank`, nur an einer Brücke ausgerechnet; pro Zeile wird nichts umgeschaltet), so geht die Farbe mit der Zeile:
  kein INT pro Wechsel, nichts zu setzen, während das Bild gezeigt wird.
- Die Objekte, das Flugzeug, seine Kugel, der Panzer, die Raketen und die Dekorationen (Häuser,
  Straßen, Berge an den Ufern): Sprites (`sprites.asm`), jeder mit seinem eigenen Eintrag im
  SFILE, jedes Bild geschrieben und vom DMA kopiert; ihre Bilder beim Start aus den Formen des
  Moduls gemacht, jedes Objekt in 16, 32 und 64 Punkten Breite (die Sprites haben keine
  Skalierung), jede Dekoration als zwei Sprites (64 Punkte und der Rest).
- Das Panel und die Laufschrift (`panel_ts.asm`): die Zeilen 184-239 sind Tile-Ebene 1, wie die
  Tilemap des Next: jedes Zeichen zwei Tiles, einmal beim Start gezeichnet (die erste Zeile und
  die Laufschrift auch als Tiles, 4 und 1 Punkte tiefer gezeichnet, sodass sich der Y-Versatz
  der Ebene nie ändert); das Spiel schreibt nur die Map, die Farbbits als Palette der Tiles.
  Die Laufschrift ist ein Ring von 32 Zeichen über die 512 Punkte der Map, gezeigt ab T1XOFFS,
  das der Bild-INT an ihrer Zeile setzt; Tile-Ebene 0 das Grau unter den Zeichen (sie verdeckt
  dort die Sprites des Flusses); Nadel und Logo als Sprites darüber. Die Zeichen des Spielers blinken, solange das Flugzeug wartet oder der Fluss sich füllt, wie auf dem Atari (ihre Farben werden jeden Frame gesetzt).
- Tile-Ebene 0 auch schwarz über dem Fluss.
- Steuerung: Q A O P, Leertaste oder M feuern, Enter START, G SELECT, H Pause, T die Arbeit des Frames am Rand (eine Farbe je Teil, wie auf dem Next), CAPS + 3 der Takt der CPU: 14, 7, 3,5 MHz im Wechsel (auf dem Covox bei 3,5 der ganze Ton auf dem ersten AY); Kempston. C die NTSC- oder PAL-Farben, V das Farbmodell Altirra oder atari800 (wie im C++-Port; beim Start PAL und Altirra).
- Der Ton: die reinen Töne auf den zwei AYs des TurboSound, wie auf dem Next (`sound_ay.asm`;
  der mit dem Next geteilte AY-Code, `src/ay_tones.asm`); der Rest (Rauschen, Explosionen, die
  Rakete) auf einer General Sound (der Originalkarte oder einer NeoGS), wenn eine da ist: Der
  eigene Z80 der Karte spielt ihn, wie der DAC des Next es tut (`src/tsconf/gs/`, `pokey_frame`
  des Next und seine Impulse, die Bits des 17-Bit-Zählers macht die Karte aus ihrer Rekursion),
  in Mono (dieselben Samples in alle vier Kanäle: 1 und 2 links, 3 und 4 rechts), mit 15 820
  Samples pro Sekunde (ihr INT, 37 500 pro Sekunde, nimmt 108 von 256). Der Start legt das
  Programm über ihre Firmware in die Karte (`gs_load.asm`; ein zweiter Lauf findet das Programm
  noch dort); dann schickt das apply einmal pro Bild die Register des POKEY (`sound_gs.asm`),
  und die Karte macht die Samples dieses Bildes, 2 Bilder vor ihrem INT; gleich nach dem apply
  bekommen die AYs die Töne des Bildes. Ohne Karte: der Covox (unten); eine Karte, die nicht
  mehr antwortet: kein Ton. In Xpeccy: die General Sound einschalten.
- Ohne General Sound (`covox_init` beim Start): Die Haupt-CPU führt den Code der Karte aus
  (`src/pokey_ring.asm`, derselbe wie im Programm der Karte), gleich nach dem apply in einen Ring
  bei $F800, 2 Bilder voraus, die Töne auf den AYs wie mit der Karte; der Zeilen-INT der Platine
  gibt an jeder Zeile (320 pro Bild) das nächste Sample auf Port $FB aus: 15 812 pro Sekunde. Der
  INT braucht ~16% eines 14-MHz-Bildes und ~31% eines 7-MHz-Bildes: beide passen, keins zu spät,
  auch nicht mit voller Geschwindigkeit ab Brücke 80; bei 3,5 MHz bräuchte er ~60%, also hören dort
  die Samples auf und der ganze Ton spielt auf dem ersten AY, wie beim Pentagon: die Geräusche über
  einen tiefen Ton (`ay_frame35` in `sound_covox.asm`, `src/ay_one.asm`, `src/sound_ay_noise.asm`). Den Ring füllt der DMA der
  Platine. In Xpeccy: den Covox einschalten (der Covox von Xpeccy+ war neben den AYs ein Viertel so
  laut, wie er sein sollte: sein Issue 24, behoben). Die Pulse eines Kanals pro Bild kommen aus einer Tabelle von Quotienten (Seiten 48-79, beim Start erstellt: ~0,3 s), ohne Division.

Bei 14 MHz braucht die Arbeit eines Bildes (vom apply bis das nächste gebaut ist, alles außer dem
Warten) im Attract-Modus im Schnitt ~36 500 Takte (~50 300 höchstens), ~58 800 mit voller
Geschwindigkeit und Dauerfeuer ab Brücke 80 (-stress), ~77 900 höchstens, von ~287 000; bei 7 MHz
-stress ab Brücke 80 ~47 600 / ~66 400 von ~143 400; bei 3,5 MHz (CAPS + 3) ~47 200 / ~65 800 von
~71 700. Bei keiner Geschwindigkeit kommt ein Bild zu spät, nicht einmal mit voller Geschwindigkeit
ab Brücke 80 mit allen Plätzen belegt. Auf dem Covox, seine INTs mitgezählt: bei 14 MHz ~53 500 /
~69 800 im Attract-Modus, ~101 000 / ~131 500 mit voller Geschwindigkeit ab Brücke 80; bei 7 MHz
~101 700 / ~135 400 von ~143 400; bei 3,5 MHz (ohne Samples) ~46 400 / ~60 200. Keins zu spät.

Speicher (16K-Fenster): $0000 das RAM des Atari (Seite 1; die Arbeit des Starts, Seite 3,
während er läuft), $4000 Puffer, der OS-Zeichensatz bei $7D00 (Seite 5; `render_line` legt beim
Zeichnen eine Seite des Bildes dorthin), $8000 das Programm und das Modul bei $A000 (Seite 2),
$C000 das Programm, Puffer und der Stack (Seite 6); das Bild des Flusses ab Seite 32, die
Tile-Map in Seite 7, die Punkte der Tiles in Seite 8, die der Sprites ab 24.

Diese Befehle laufen in `src/tsconf/` (von oben: `make -C src/tsconf …`; `make deps` oben):

    make            build/river_raid.spg: das Programm für den Wild Commander (SPG 1.0); es
                    findet River_Raid.rom selbst auf der SD-Karte (unten)
    make sna        build/river_raid.sna: ein 128K-Snapshot mit deinem ROM darin (rom/River_Raid.rom)
    make check      lässt den Test-Build auf dem TSConf-Kern von Xpeccy+ laufen und vergleicht
                    ihn Bild für Bild mit dem C++-Port: den Zustand und das Bild jedes Frames
                    (FRAMES=... wie viele, standardmäßig 3000); zweimal: mit einer General Sound
                    (der von Xpeccy+, Firmware gs105b.rom: die Register, die die Karte bekommt)
                    und ohne (der Covox: seine Samples, so viele, wie der INT nimmt, ihre
                    Lautstärke gegen den POKEY des C++-Ports); und das Entpacken der .spg
    make palette    schreibt palette_ts.inc, palettes_ts.inc neu (die Farben des C++-Ports in den Stufen der Platine)

`build/tools/tscheck` spielt auch: `-bot N` (der erfundene Spieler von nxcheck), `-stress`,
`-start N`; TSBRIDGE, TSGHOST, NXGAME wie bei nxcheck; TSSPEED=1 mit 7 MHz, 0 mit 3,5; TSTRACE=n Takt und PC jedes Befehls über die Bilder n − 1 und n und die Übertragungen des DMA (die Zeitachse eines Bildes, nach TSTRACEOUT oder /tmp/tstrace.txt); TSBORDER=1 T an (TSFULL=1 mit TSSHOT=k: die Frames mit Rand); TSGS=neo eine
NeoGS, TSGS=0 keine Karte (der Covox: seine Samples); TSWAV=Datei, TSWAVCPP=Datei die
Samples der Karte und der POKEY des C++-Ports mit dieser Rate (WAVs zum Anhören).

Die .spg wird auch auf GitHub gebaut (der Workflow `build`: sein Artefakt). Lege
River_Raid.rom (das Cartridge-Abbild, 8192 Bytes) irgendwo auf die SD-Karte: Das Programm
durchsucht die Karte beim Start (`load_rom.asm`: ihre erste Partition oder die ganze Karte,
FAT16 oder FAT32, zuerst das Hauptverzeichnis, dann seine Ordner, 8 tief; der lange Name in
beliebiger Schreibung oder der kurze RIVER_~1.ROM). Ohne es: eine Meldung in der Mitte des
Bildschirms bis zu einem Tastendruck, dann wird die Karte erneut durchsucht. Während der Start
arbeitet, ist der Bildschirm schwarz (`screen_black`: das ganze CRAM auf einmal schwarz, egal
welchen Modus der Wild Commander hinterlassen hat: Sein ZX-Bildschirm in Seite 5 ist genau
dort, wo der Start seine Puffer anlegt).

`build/tools/tscheck -spg build/river_raid.spg 600 out.ppm -sd Ordner` lässt die .spg mit einem
Ordner des Hosts als SD-Karte laufen (`-img Datei`: ein Kartenabbild); `-sna
build/river_raid.sna 600 out.ppm` den Snapshot.
