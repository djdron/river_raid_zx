# River Raid für TS-Conf

[English](README.md) | [Русский](README.ru.md) | [Українська](README.uk.md) | Deutsch | [Polski](README.pl.md) | [Italiano](README.it.md) | [Español](README.es.md) | [中文](README.zh.md) | [日本語](README.ja.md)

Der Port auf TS-Conf (ZX Evolution / Pentevo): eigene Dateien, Makefile und Build hier in
`src/tsconf/`, das Spiel selbst (Spiellogik, Anzeige, Flussgenerator, die Zeichen des Panels,
der Soundtreiber) der Code, den es mit dem Port für den ZX Spectrum Next in `src/` teilt
([src/next/README.de.md](../next/README.de.md); beide: [die Hauptseite](../../README.de.md)), auf die Art des TS-Conf gezeigt.
Nur 50 Hz (PAL): das Bild der Platine.

Zwei Builds, beide für den Wild Commander (SPG 1.0):

- `river_raid_gs.spg`: der Ton auf einer General Sound (der originalen Karte oder einer NeoGS);
  ohne sie die reinen Töne auf den AYs von TurboSound. 14, 7 oder 3,5 MHz (CAPS + 3).
- `river_raid_covox.spg`: der Ton auf einem Covox (Port $FB) und den AYs, ohne General Sound.
  Immer 14 MHz.

Wie es auf beiden Maschinen funktioniert, für alle: [docs/HOW_IT_WORKS.de.md](../../docs/HOW_IT_WORKS.de.md).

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
  dort die Sprites des Flusses); Nadel und Logo als Sprites darüber.
- Tile-Ebene 0 auch schwarz über dem Fluss.
- Steuerung: Q A O P, Leertaste oder M feuern, Enter START, G SELECT, H Pause, T die Arbeit des Frames am Rand (eine Farbe je Teil, wie auf dem Next), CAPS + 3 (der General-Sound-Build) der Takt der CPU: 14, 7, 3,5 MHz im Wechsel; Kempston.
- Der Ton: alles auf einer General Sound (der ursprünglichen Karte oder einer NeoGS), wenn eine
  da ist: Der eigene Z80 der Karte spielt POKEY wie der DAC des Next (`gs/`, `pokey_frame` des
  Next und seine Impulse, die Bits des 17-Bit-Zählers macht die Karte selbst aus ihrer
  Rekursion), in Mono (dieselben Samples in alle vier Kanäle: 1 und 2 links, 3 und 4 rechts), mit 15 820
  Samples pro Sekunde (ihr INT, 37 500 pro Sekunde, nimmt 108 von 256). Der Start legt das
  Programm über die Firmware der Karte hinein (`gs_load.asm`; erneut gestartet, findet er es
  noch dort); danach schickt das Apply einmal pro Bild die Register des POKEY (`sound_gs.asm`).
  Ohne Karte (oder wenn sie nicht antwortet): nur die reinen Töne (Motor, Pieptöne, Schießen,
  Bonus, das Pfeifen der Granate) auf den zwei AYs des TurboSound, wie sie der Next spielt
  (`sound_ay.asm`): POKEY-Kanäle 1 und 2 auf A und B des zweiten Chips, 3 und 4 auf B und C
  des ersten. In Xpeccy: General Sound einschalten (und TurboSound NedoPC für die AYs).
- Der Covox-Build: die Haupt-CPU lässt den Code der Karte (`../pokey_ring.asm`, derselbe wie im
  Programm der Karte) einmal pro Bild in einen Ring an $F800 laufen, und der Zeilen-INT der
  Platine gibt an jeder Zeile (320 pro Bild) das nächste Sample an Port $FB aus: 15 812 pro
  Sekunde, verdoppelt, damit sie neben den AYs genauso laut klingen (bei 255 gehalten). Die
  reinen Töne bleiben auf den AYs von TurboSound (`sound_ay.asm`). Der INT braucht ~20% eines
  Bildes bei 14 MHz, deshalb hat dieser Build kein CAPS + 3 (`sound_covox.asm`). In Xpeccy:
  den Covox einschalten (und TurboSound NedoPC für die AYs).

Bei 14 MHz braucht die Arbeit eines Bildes im Attract-Modus ~30 000 Takte im Schnitt (~43 000
höchstens), ~56 000 bei voller Geschwindigkeit und Dauerfeuer ab Brücke 80 (-stress), ~78 000
höchstens, von ~287 000; bei 7 MHz -stress ab Brücke 80 ~46 000 / ~61 000 von ~143 400; bei 3,5
MHz (CAPS + 3) ~46 000 / ~66 000 von ~71 700. Bei keiner Geschwindigkeit kommt ein Bild zu
spät, nicht einmal bei voller Geschwindigkeit ab Brücke 80 mit allen Slots belegt. Der Covox-Build bei 14 MHz, mit seinen INTs: ~72 000 / ~92 000 im Attract-Modus, ~127 000 / ~175 000 bei voller Geschwindigkeit ab Brücke 80.

Speicher (16K-Fenster): $0000 das RAM des Atari (Seite 1; die Arbeit des Starts, Seite 3,
während er läuft), $4000 Puffer, der OS-Zeichensatz bei $7D00 (Seite 5; `render_line` legt beim
Zeichnen eine Seite des Bildes dorthin), $8000 das Programm und das Modul bei $A000 (Seite 2),
$C000 das Programm, Puffer und der Stack (Seite 6); das Bild des Flusses ab Seite 32, die
Tile-Map in Seite 7, die Punkte der Tiles in Seite 8, die der Sprites ab 24.

Diese Befehle laufen hier, in `src/tsconf/` (von oben: `make -C src/tsconf …`; `make deps` oben):

    make            build/river_raid_gs.spg und build/river_raid_covox.spg: die Programme für
                    den Wild Commander (SPG 1.0); sie finden River_Raid.rom selbst auf der SD-Karte (unten)
    make sna        build/river_raid.sna: ein 128K-Snapshot mit deinem ROM darin (../../rom/River_Raid.rom)
    make check      lässt den Test-Build auf dem TSConf-Kern von Xpeccy+ laufen und vergleicht
                    ihn Bild für Bild mit dem C++-Port: den Zustand und das Bild jedes Frames
                    (FRAMES=... wie viele, standardmäßig 3000), und mit einer General Sound (der
                    von Xpeccy+, ihre Firmware gs105b.rom) die Register, die die Karte bekommt;
                    das Entpacken beider .spg
    make check-covox  die Testseiten des Covox-Builds ebenso, und seine Samples: so viele, wie der
                    INT nimmt, und ihre Lautstärke gegen den POKEY des C++-Ports ohne die Töne
    make palette    schreibt palette_ts.inc neu (die Farben des C++-Ports in den Stufen der Platine)

`build/tools/tscheck` spielt auch: `-bot N` (der erfundene Spieler von nxcheck), `-stress`,
`-start N`; TSBRIDGE, TSGHOST, NXGAME wie bei nxcheck; TSSPEED=1 mit 7 MHz; TSBORDER=1 T an (TSFULL=1 mit TSSHOT=k: die Frames mit Rand); TSGS=neo eine
NeoGS, TSGS=0 keine Karte (die Töne des AY werden geprüft); TSWAV=Datei, TSWAVCPP=Datei die
Samples der Karte und der POKEY des C++-Ports mit dieser Rate (WAVs zum Anhören). TSCOVOX=1 mit `build/covox`: der Covox-Build (seine Samples; TSWAV und TSWAVCPP auch für sie).

Beide .spg werden auch auf GitHub gebaut (der Workflow `build`: seine Artefakte). Lege
River_Raid.rom (das Cartridge-Abbild, 8192 Bytes) irgendwo auf die SD-Karte: Das Programm
durchsucht die Karte beim Start (`load_rom.asm`: ihre erste Partition oder die ganze Karte,
FAT16 oder FAT32, zuerst das Hauptverzeichnis, dann seine Ordner, 8 tief; der lange Name in
beliebiger Schreibung oder der kurze RIVER_~1.ROM). Ohne es: eine Meldung in der Mitte des
Bildschirms bis zu einem Tastendruck, dann wird die Karte erneut durchsucht. Während der Start
arbeitet, ist der Bildschirm schwarz (`screen_black`: das ganze CRAM auf einmal schwarz, egal
welchen Modus der Wild Commander hinterlassen hat: Sein ZX-Bildschirm in Seite 5 ist genau
dort, wo der Start seine Puffer anlegt).

`build/tools/tscheck -spg build/river_raid_gs.spg 600 out.ppm -sd Ordner` lässt die .spg mit einem
Ordner des Hosts als SD-Karte laufen (`-img Datei`: ein Kartenabbild); `-sna
build/river_raid.sna 600 out.ppm` den Snapshot.
