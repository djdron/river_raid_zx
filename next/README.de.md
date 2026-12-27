# River Raid für den ZX Spectrum Next

[English](README.md) | [Русский](README.ru.md) | [Українська](README.uk.md) | Deutsch | [Polski](README.pl.md) | [Italiano](README.it.md) | [Español](README.es.md) | [中文](README.zh.md) | [日本語](README.ja.md)

Teil von [River Raid für moderne ZX Spectrums](../README.de.md); der andere Port: [TS-Conf](../tsconf/README.de.md). Die Lizenz: [README.de.md](../README.de.md#lizenz).

Ein Port von River Raid (Activision, Atari 8-bit, 1983, von Carol Shaw) auf den ZX Spectrum
Next, auf Grundlage des C++-Ports in [djdron/river_raid](https://github.com/djdron/river_raid),
der ermittelt, wie das Original alles macht, und Bild für Bild mit ihm abgeglichen ist.

Ein inoffizielles Fanprojekt zu Lernzwecken, ohne Verbindung zu Activision oder Microsoft. Das
Spiel ist nicht enthalten: Das Programm liest zur Laufzeit dein eigenes Cartridge-Abbild.

Wie es auf dem Next funktioniert, für alle: [docs/HOW_IT_WORKS.de.md](../docs/HOW_IT_WORKS.de.md). Um die Arbeit fortzusetzen: [HANDOFF.de.md](../HANDOFF.de.md); wie es gemacht ist, mit Zahlen: [NOTES.de.md](NOTES.de.md); der Assembler-Quelltext Routine für Routine: [CODE.de.md](CODE.de.md).

## Stand

Das Spiel, mit Ton. Beim Start läuft der Attract-Modus; START beginnt ein Spiel: Das Flugzeug
fliegt, lenkt, beschleunigt und bremst, schießt, verbraucht Treibstoff und tankt über den
Depots; Gegner, Brücken und Depots explodieren und bringen Punkte; Panzer schießen auf das
Flugzeug, Hubschrauber feuern Raketen; Abstürze, neue Flugzeuge ab der letzten Brücke, ein
Extraflugzeug alle 10 000 Punkte, Spielende und Rekord; SELECT wechselt das Spiel (1-8: vier
Startbrücken, ein Spieler oder zwei abwechselnd), jede Taste pausiert. Unter dem Fluss die
Anzeige (Punkte, Spielnummer, Tankanzeige, Leben, Rekord oder die Punkte des anderen
Spielers, Brücke) und die Laufschrift mit dem Regenbogenlogo, die den Abspann zeigt, solange
kein Spiel läuft. Jedes Bild tut, was das Original tut (die Spiellogik, der Flussgenerator
und was der Display-List-Interrupt zeigt und welche Kollisionen er liest, ermittelt, ohne ihn
abzuspielen), und wird Bild für Bild mit dem C++-Port abgeglichen.

Der Ton: Der Soundtreiber des Originals setzt in jedem Bild die vier Kanäle des POKEY
(abgeglichen mit dem C++-Port); der POKEY selbst wird in Software emuliert, seine Ausgabe in
einen Ring von Samples geschrieben, den der zxnDMA selbstständig an den DAC schickt (15 909
pro Sekunde). Auf einem echten Next noch nicht gehört: Auf dem Kern von Xpeccy+ spielt er,
und die Prüfungen schreiben ihn in eine WAV (`-wav`). In Xpeccy+ die Lautstärken von DAC und
PSG auf 100 stellen (standardmäßig 80): Der DAC spielt die Geräusche, der PSG (AY) die reinen
Töne.

PAL oder NTSC: Das Programm startet als PAL-Atari (der Next mit 50 Hz), CAPS + 1 schaltet auf
einen NTSC-Atari (60 Hz) und zurück, als würde der Rechner neu eingeschaltet. Sie
unterscheiden sich wie die Originale: Das NTSC-Spiel läuft 17% schneller (60 Bilder pro
Sekunde statt 50), Anzeige und Laufschrift liegen höher, das Löschen des Speichers nach einem
Absturz dauert 13 Bilder statt 8, Depots sind auf PAL ab Level $2F etwas seltener und so
weiter (die PAL- und NTSC-Varianten des C++-Ports).

Geschwindigkeit: Bei 28 MHz braucht die Arbeit eines Bildes (vom Sichtbarwerden des Bildes bis das nächste gebaut ist, alles außer dem Warten) am Anfang eines Spiels im Schnitt etwa 14% eines 50-Hz-Bildes, höchstens etwa 30% in den schwersten Szenen (alle Plätze der Gegner belegt, volle Geschwindigkeit, Dauerfeuer, ab Brücke 80); kein Bild kommt zu spät, weder bei PAL noch bei NTSC. Also läuft es auch mit 14 MHz: Selbst die schwersten Bilder brauchen etwa 50% eines 50-Hz-Bildes und 58% eines 60-Hz-Bildes. Der Ton macht davon etwa 22 000 Takte aus (4% eines Bildes), bis ~51 000 mit Explosionen und der Rakete des Hubschraubers; er entsteht gleich, wenn das Bild sichtbar wird, für dieses Bild.

## Starten

Lege `build/river_raid.nex` und dein `River_Raid.rom` (das Cartridge-Abbild: 8192 Bytes, ohne
Header, wie es der C++-Port verwendet) in denselben Ordner der SD-Karte des Next und öffne die
.nex im Browser. Ohne das ROM (oder mit einer Datei, die nicht die Cartridge ist) bittet eine
Meldung darum (in den Ordner der .nex), und nach einem Tastendruck sucht das Programm erneut.
Das ROM wird unter seinem langen Namen gesucht, dann unter dem kurzen `RIVER_~1.ROM`.

| | Tastatur | Joystick |
|---|---|---|
| fliegen | Q A O P | Kempston 1 (der zweite Spieler in einem Zweispielerspiel: Kempston 2 oder derselbe) |
| feuern | Leertaste oder M | Feuer |
| START | Enter | START auf einem Mega-Drive-Pad |
| SELECT (das Spiel, 1-8) | G | A auf einem Mega-Drive-Pad |
| Pause | H (drücken und loslassen; noch einmal zum Weitermachen) | |
| PAL / NTSC | CAPS + 1 (startet neu) | |
| Ton aus / an | CAPS + 2 | |
| die Farben: NTSC oder PAL, Modell Altirra oder atari800, wie C und V im C++-Port (beim Start PAL und Altirra) | C, V | |
| 28, 14, 7, 3,5 MHz reihum (das Spieltempo bleibt gleich, solange es mithält: bei 7 und 3,5 MHz kommen nur die wenigen Bilder des Starts zu spät; bei 3,5 hören die Samples des DAC auf und der ganze Ton spielt auf dem ersten AY, wie beim Pentagon) | CAPS + 3 | |
| die Arbeit des Bildes am Rand, eine Farbe pro Teil: orange apply, grau prepare (und clear_layer2_page während eines Resets), rot display, gelb build_sprites, blau main_loop, magenta push_line (eine neue Flusszeile, innerhalb von main_loop), weiß vbi, cyan pokey_frame, schwarz die übrige Zeit | T (an / aus) | |

Die Spiele 1-8 wie auf dem Atari: Start an Brücke 1, 5, 20 oder 50, ungerade Nummern ein
Spieler, gerade zwei (sie wechseln sich ab; die Tastatur fliegt für beide).

Der Zähler des POKEY, der entscheidet, welcher Gegner wann erwacht, beginnt bei jedem Start
mit einem anderen Wert, wie auf der echten Maschine.

## Bauen

Diese Befehle laufen in `src/next/` (von oben: `make -C src/next …`); `make deps` läuft oben, und das `make` oben baut beide Ports.

```
make deps    # sjasmplus, der C++-Port und Xpeccy+ nach deps/ (git, ein C/C++-Compiler, make, cmake, zlib)
make         # build/river_raid.nex
```

`make` allein braucht nur sjasmplus (`make SJASMPLUS=...` für eins, das woanders installiert
ist). `palette.inc`, `palettes.inc` (das Palettenmodell des C++-Ports), `src/random.inc`, `src/font.inc`
und `src/poly.inc` (das Rauschen des POKEY) erzeugt `make palette`.

## Prüfungen

```
make check     # FRAMES=... Bilder (standardmäßig 3000); dein ROM unter rom/River_Raid.rom
make profile   # wohin die Zeit eines Bildes geht (das Bild nach FRAMES)
```

`make check-original` vergleicht das Programm mit dem Original-Modul selbst, so wie der
C++-Port verglichen wurde: `rr_oracle` (aus dem Repository des C++-Ports, vom Ziel gebaut: das
Original auf libatari800, braucht git, einen C-Compiler, make, autoconf, automake) zeichnet
Läufe des Originals auf (sein RAM nach jedem Bild, was seine Spiellogik aus RANDOM las, die
Eingabe), und `nxcheck -oracle DIR` lässt das Programm mit derselben Eingabe und denselben
RANDOM-Werten laufen und vergleicht nach jedem Bild sein RAM mit dem des Originals
(`Game::diffWithRam`: der Flussgenerator, die Objekte, der Spielzustand, die Kollisionen, der
Player-Missile-Speicher, die oberste Zeile des Bildschirms), nach einem Unterschied weiter ab
dem Zustand des Originals. Acht Läufe, 37 000 Bilder: der Attract-Modus, ein Bot-Spiel bis Game
Over und ein neuer Start, ein Spiel zu zweit, Fliegen, Tanken, NTSC und PAL. Gleich, bis auf
das Bild eines Game Over in zwei NTSC-Läufen: dort setzt das Original den Bildzähler kurz vor
oder kurz nach seinem VBI, je nachdem, wie lange die Arbeit dieses Bildes dauert (der C++-Port
und so das Programm nimmt den üblicheren Fall).

`make check` lässt es mit PAL und mit NTSC laufen (`-pal`, `-ntsc`; `-switch N`: CAPS + 1 vor
Bild N). `tools/nxcheck` lässt das Programm auf dem ZX-Spectrum-Next-Kern von
[Xpeccy+](https://github.com/dotkoval/xpeccy-plus) ohne Fenster laufen und den C++-Port daneben
(`rr::Game::frame`, mit demselben POKEY-Zähler und derselben Steuerung). Die Steuerung kommt
von einem ausgedachten Spieler: er wartet im Attract-Modus, wählt manchmal ein anderes Spiel,
drückt START, fliegt zur Mitte des Wassers, weicht Feinden voraus aus, fliegt bei wenig
Treibstoff über Depots, feuert, pausiert ab und zu (`-bot N` für andere Entscheidungen,
`-stress` mit voller Geschwindigkeit und Dauerfeuer, `-seed N` für einen anderen POKEY-Zähler,
`-attract` ohne Spieler). Nach jedem Bild vergleicht er den Zustand des Flussgenerators
(`RiverGen::diffWithRam`), den Spielzustand (auch den der Laufschrift), die Highscores und die
Zeichen der Anzeige, jede Flusszeile in Layer 2 gegen die Ufer der Zeile des C++-Ports, den
Ufereintrag jeder Zeile gegen `lineBank` des C++-Ports, den Speicher des Copper gegen seine
Liste und das ganze Bild jedes Bildes Pixel für Pixel: den Fluss, die Sprites, die Anzeige und
die Laufschrift (`Game::drawRiver` und `drawStatusBar` in den Farben des Next, das Bild, das
der Next zwei Bilder später zeigt). Er meldet auch, was gespielt wurde und wie lange die Bilder
dauern. 4 x 40 000 Bilder mit verschiedenen Spielern (Spiele 1-8, etwa 70 Spiele und 300
Abstürze) sind gleich. Eine Änderung, die etwas kaputt macht, zeigt das erste abweichende Bild
und die Felder.

## Wie es funktioniert

| Z80 | 8K-Seite | Was |
|---|---|---|
| $0000-$3FFF | 30, 31 | das RAM des Atari: der Spielzustand an den Adressen des Originals, die Tabellen der Kollisionen ($0A00, $1100–$1FFF; weder Player-Missile-Speicher noch Bildschirmspeicher wird geschrieben); ein Abzug vergleicht sich Byte für Byte mit dem Original und dem C++-Port |
| $4000-$5FFF | 18-27 | ein Fenster auf Layer 2 |
| $6000-$7FFF | 12 | die Liste der Sprites, Tabellen, die Liste des Copper, die Zahlen jeder Flusszeile |
| $8000-$9FFF | 4 | das Programm: das Bild, der Flussgenerator, die Hauptschleife des Spiels |
| $A000-$BFFF | 5 | das Cartridge-Abbild an seinen eigenen Adressen: Die Tabellen werden dort gelesen, wo das Original sie liest |
| $C000-$DFFF | 6 | das Programm: das Spiel, das Display, die Sprites, die Anzeige |
| ($6000-$7FFF) | 7 | nur beim Start: die Zeichensätze, die Tiles, die Sprites der Nadel und des Logos |
| $E000-$FFFF | 1 | Puffer, Tabellen und der Stack |

Jedes Bild (`river_raid.asm`):

1. `src/game.asm`, `prepare`: der Panzer und seine Granate unten aus dem Bild verschwunden, die
   Farbe der Granate, die Leben, Brücken und Punkte in die Zeichen der Anzeige
   (`Game::prepare`). Der Next schreibt keinen Player-Missile-Speicher: Die Bilder der Sprites
   und die Zeilen der Kollisionen kommen aus den Formen im ROM.
2. `src/display_simple.asm`, `src/display_hits.asm`: die Arbeit des DLI, ohne den DLI
   (`Game::collide`, die einzige Anzeige des C++-Ports). Jedes Objekt steht auf der
   Höhe seines Slots, auf den Fluss zugeschnitten; seine zwei Sprites werden an den Platz
   seines Slots geschrieben (`ds_obj`). Die Kollisionen, die das Spiel liest, sind schlichte
   Geometrie: zuerst Rechtecke (gegen die Wasserlücken jeder Zeile, gegeneinander), dann die
   Punkte, wo immer sie sich berühren. Das Original liest sie in Fenstern, Objekt für Objekt:
   0,01–0,25 % der Bilder entscheiden anders, eine Berührung ein Bild früher.
3. `sprites.asm`: was der Atari zeigt, wird zu Next-Hardware. Die Liste der Sprites ist
   immer dieselben Sprites, jeder an seinem Platz: die Dekorationen (Häuser, Straßen, Berge: je
   6, ein Anker und 5 relativ zu ihm), die Objekte (2 pro Slot), das Flugzeug, seine Kugel, der
   Panzer, die Rakete, die Granate; ein verborgener ist unsichtbar. Jedes Objekt (Player 3,
   dessen Farbe sich jede Zeile ändert) ist ein fertiger Sprite mit seinen Zeilen in ihren
   Farben, nach Art, Typ und Spiegelung gewählt. Alle Bilder sind 4-Bit-Muster, einmal beim
   Start aus den Formen im ROM gemacht (`obj_pics.asm`), sodass ein Bild nur die Attribute
   der Sprites schreibt (ein Atari-Pixel sind zwei Sprite-Pixel; doppelte und vierfache Breite
   sind die Skalierung des Sprites). Die Uferfarbe ändert sich an einer Brücke: das Ufer jeder
   neuen Zeile wird im Eintrag seiner Farbe in der Palette von Layer 2 gezeichnet.
4. `src/play.asm`, `main_loop`: die Hauptschleife (`Game::mainLoop`): die Steuerung (Tastatur
   und Joysticks, gelesen wie die des Atari), Pause, ein Gegner, der alle 16 Bilder durch das
   RANDOM des POKEY geweckt wird, der Panzer, die Objekte, das Flugzeug (Treibstoff, Lenken,
   Geschwindigkeit, das Geschoss, was es getroffen hat), die Rakete, die Granate, START und
   SELECT, neue Spiele, Abstürze und neue Flugzeuge, und die Flusszeilen für die
   Geschwindigkeit (`src/river_gen.asm`, `river_gen.cpp` Zeile für Zeile), nach Layer 2
   geschrieben. Während das Original nach einem Absturz oder START den Speicher löscht (13
   Bilder), laufen nur das Display und der VBI, und Layer 2 wird zwei Seiten pro Bild
   gelöscht, ab dem zweiten Bild des Resets und verborgen, solange das dauert (sein
   Clip-Fenster enthält nur die Reihen der Anzeige): Der Fluss wird sofort schwarz, wie im
   C++-Port, ohne einen Wisch über den Bildschirm.
5. `src/game.asm`, `vbi`: der Soundtreiber (`src/sound.asm`: die Register des POKEY), der
   Bildzähler, die Farben des nächsten Bildes (das Wasser blitzt rot, wenn eine Brücke getroffen
   ist), der Zähler des POKEY ein Bild weiter (eine Matrix, `src/random.inc`).
6. Unter der Laufschrift (Rasterzeile 208) wird das neue Bild aktiv: Scroll und Farben von
   Layer 2, die Attribute der Sprites, das Panel und die Laufschrift, die Liste des Copper. Gleich
   danach macht `pokey_frame` (`sound_frame.asm`) die Samples der Ausgabe des POKEY dieses Bildes
   für den DMA und seine Töne für den AY.

Die Anzeige und die Laufschrift sind die Tilemap (40 x 32, 8x8-Tiles mit 4 Bit pro Pixel):
Jedes Atari-Zeichen (8x8, ein Farbtakt pro Pixel) sind zwei Tiles, beim Start aus den
Zeichensätzen gemacht, die das Spiel beim Einschalten aufbaut (die Buchstaben und Ziffern des
OS-Zeichensatzes, die eigenen Symbole der Cartridge); nur die Zeichen, die sich ändern, werden
geschrieben. Der Copper verschiebt die Tilemap zu jeder Zeichenreihe; die Laufschrift ist ein
Ring in ihrer Kartenreihe, seitlich durch den X-Scroll bewegt, und das halbe Zeichen, das an
beiden Rändern zu sehen ist, wird rechts vom Clip-Fenster der Tilemap abgeschnitten und dort
von einem Sprite gezeigt. Das Grau der Anzeige ist das von Layer 2 (seine Farben vom Copper
auf den Zeilen der Anzeige grau gemacht), daher liegt die Tankanzeige (ein Sprite) darüber
und unter den Zeichen, wie auf dem Atari. Das Logo besteht aus fünf Sprites.

Layer 2 (320x256, 256 Farben) hält die 2-Bit-Farbindizes des Playfields; 160 der 192 Farbtakte
einer Zeile werden gezeigt (ab dem 20.; das Wasser kommt den Rändern nie näher), je zwei
Punkte, daher stimmen die Proportionen mit denen des Atari auf 2% überein. Die Farben sind
die PAL-Farben des C++-Ports (Altirras Modell) als 8-Bit-Paletteneinträge des Next. C und V schalten auf die NTSC-Farben und auf das Modell atari800, wie im C++-Port. Die Zeichen des Spielers im Panel blinken, solange das Flugzeug wartet oder der Fluss sich füllt, wie auf dem Atari (die Farben des Panels werden jeden Frame gesetzt).
