# River Raid für den Pentagon 128

[English](README.md) | [Русский](README.ru.md) | [Українська](README.uk.md) | Deutsch | [Polski](README.pl.md) | [Italiano](README.it.md) | [Español](README.es.md) | [中文](README.zh.md) | [日本語](README.ja.md)

Der Port für den Pentagon 128: ein Z80 mit 3,5 MHz, 128K, ein AY, TR-DOS. Seine eigenen Dateien,
sein Makefile und Build liegen in `src/pentagon/`. Das Spiel selbst (seine Logik, die Anzeige,
der Flussgenerator, die Zeichen der Anzeige, der Soundtreiber) ist der Code, den es mit den Ports
für den ZX Spectrum Next und TS-Conf in `src/` teilt ([die Hauptseite](../README.de.md)), auf die
Art des Pentagon gezeigt: auf dem gewöhnlichen Spectrum-Bildschirm, in Farbe (durch die
Attribute) oder schwarzweiß. 50 Hz: das Bild des Rechners.

Es gibt zwei Builds: der 128K-Build (3,5 MHz: der Pentagon 128, der ZX Spectrum 128K und +2)
zeichnet sein Bild in den einen Bildschirm hinter dem Strahl; der Turbo-Build (7 oder 14 MHz: der
Pentagon 1024 SL, der Scorpion ZS 256 Turbo+, der ZX Evolution) zeichnet in den nicht gezeigten
Bildschirm und zeigt ihn ab dem nächsten INT, ein Bild jeden Frame (unten). Beide sind auf der
Diskette und auf dem Band: ein Tempotest beim Start lädt den passenden. Schalte den Turbo vor dem
Laden ein.

Eine Diskette, `river_raid.scl` (TR-DOS): `RUN "RIVERRAI"`. BASIC lädt `RIVERRAS`, den Tempotest
(ein Frame, bei $8000 gezählt), und dann bei 7 MHz oder mehr `RIVERRAT` (den Turbo-Build), sonst
`RIVERRAI` (den 128K-Build). Das Programm findet dein Cartridge selbst: die Datei `RIVERRAI.D` in
Laufwerk A oder B (unten).

Ein Band, `river_raid.tap`, für den ZX Spectrum 128K und +2 (Tape Loader im 128-Menü) und die
Turbo-Rechner: zuerst der Tempotest, dann der 128K-Build, dann der Turbo-Build, der bei 7 MHz oder
mehr darüber geladen wird (das schnelle Laden eines Emulators oder eine Platine, die mit
eingeschaltetem Turbo lädt); bei 3,5 MHz überspringt der 128K-Build den Block des Turbo-Builds (auf
einem echten 128K etwa 100 s Band mehr). Der 128K-Build erkennt beim Start die Maschine an der
Länge ihres Frames und zeichnet das Bild nach ihrem Strahl. Das Cartridge kommt hinter dem Spiel
als CODE-Datei aufs Band (`tools/rom2tap.py` hängt es an; `tools/rom2trd.py` legt es auf eine
Diskette).

Ein dritter Build, für den ZX Spectrum 48K, ist in Arbeit: `river_raid48.tap` (`make tap48`), in
Farbe (durch die Attribute; C schwarzweiß), mit dem Ton des AY, wo einer da ist. `LOAD ""` lädt
ihn, und er fragt wie der des 128K nach der Cartridge auf dem Band dahinter. Ohne Paging und mit
einem Bildschirm zeichnet er jedes Bild neu aus einem Ring des Codes der Flusszeilen (jede Zeile
einmal in Code verwandelt, der sie pusht, kürzer als der des 128K: die häufigsten Wörter in
Registern), hinter dem Strahl, zwei Reihen auf einmal, die zwei Reihen jedes Sprites gleich nach
denen des Flusses (jeder Sprite auf seinem eigenen kleinen Stack), so dass ein Sprite nie in
Stücken flackert: der Strahl kann höchstens zwei seiner Reihen ohne ihn erwischen (etwa eine
Reihe pro Bild, für ein Frame). Die oberen 16 Reihen des Flusses bleiben schwarz (wie in Farbe
auf dem 128K), jede Zeile wird gemacht, wenn sie zu Reihe 16 kommt. Ein Bild ist länger als ein
Frame, deshalb werden die unteren Reihen manchmal ein Frame später gezeigt; das Spiel hält fast
die Geschwindigkeit des Atari: 49,5–49,6 seiner Frames pro Sekunde, 20,4, 16,5, 14,9 und 12,5
Bilder (der Start, der ausgedachte Spieler ab den Brücken 1, 20 und 50;
[NOTES.de.md](NOTES.de.md), *Der Build für den ZX Spectrum 48K*).

Wie es gemacht ist und was sich gezeigt hat, mit Zahlen: [NOTES.de.md](NOTES.de.md). Der
Quelltext Routine für Routine: [CODE.de.md](CODE.de.md). Wie das Spiel auf allen Rechnern
funktioniert, für alle: [docs/HOW_IT_WORKS.de.md](../docs/HOW_IT_WORKS.de.md).

- Das Bild: die Punkte sind in Farbe und schwarzweiß dieselben: das Ufer wenige Punkte (nach
  seinem Farbton), die Kante jeder zweite Punkt, das Wasser leer. In Farbe (C schaltet um; das
  Programm startet in Farbe) geben die Attribute das Papier: die Felder des Ufers grün, die mit
  Wasser cyan, die Straße der Brücke weiß, die Tinte schwarz; kein BRIGHT; die obersten 16 Zeilen
  des Flusses bleiben schwarz. Der Fluss ist 240 Punkte breit (die 160 Farbtakte des Atari
  1,5-mal so breit: ein Takt 2 Punkte, der nächste 1) und 160 Zeilen hoch; darunter 32 Zeilen
  Anzeige. Ein Bild alle 2 Spiel-Frames, 25 in der Sekunde, oder alle 3, solange 2 nicht reichen
  (16,7 in der Sekunde): das Spiel hält das Tempo des Atari. Der Turbo-Build: ein Bild jeden
  Frame, 50 in der Sekunde (ein verspätetes einen Frame später gezeigt, das nächste nicht
  gezeichnet).
- Der 128K-Build hat keinen zweiten Bildschirm: jedes Bild wird direkt in den gezeigten Bildschirm
  hinter dem Strahl gezeichnet (eine Zeile erst, nachdem der Strahl sie gelesen hat, und bevor er
  sie ein Bild später liest), mit abgeschalteten Interrupts: zuerst die Farbzeilen, dann die
  Flusszeilen, dann die Sprites. Kein Reißen, kein Flackern.
- Der Turbo-Build hat zwei: das Bild geht in den nicht gezeigten (Bildschirm B, Bank 7, solange A
  gezeigt wird, dann A), in derselben Reihenfolge, als Erstes im Zyklus, gleich nach dem INT, bei
  abgeschalteten Interrupts, und wird ab dem nächsten INT gezeigt; kein Warten auf den Strahl. Die Anzeige wird in A gezeichnet und nach den geänderten Zeichen nach B
  kopiert.
- Der Fluss: jede Zeile wird einmal, wenn das Spiel sie macht, zu Code, der ihre 30 Bytes
  schreibt (`LD DE,nn` / `PUSH DE`, Schwarz `PUSH BC`); er liegt in einem Ring (in Bank 6; beim
  Turbo-Build in der Seite $8000, sichtbar, welcher Bildschirm auch bei $C000 liegt). Ein Bild
  sind 160 solcher Codes, einer pro Bildschirmzeile. Die Farbzeilen (eine pro 8 Zeilen) sind Code
  derselben Art.
- Die Objekte, das Flugzeug, sein Geschoss, der Panzer und die Raketen werden per OR über den
  Fluss gelegt (die Jets per XOR, der Panzer durch eine Maske: auf jedem Muster sichtbar). Ihre
  Bilder werden beim Start gestreckt gemacht; der 128K-Build macht sie auch schon um 0-7 Punkte
  nach rechts verschoben (Bänke 7, 3 und 4) und zeichnet sie Zeile für Zeile, abwechselnd von
  links nach rechts und zurück; der Turbo-Build hält sie unverschoben neben Bildschirm B in Bank 7
  und verschiebt jede Zeile beim Zeichnen (in Registern, per `POP` gelesen), nichts über die Ränder
  des Bildschirms hinaus. Das Tanklager und das Flugzeug immer in der dickeren Fassung, der Ballon
  mit dünnen Seilen auf beiden Seiten, das Geschoss immer 2 Punkte breit, die Brücke gerastert
  (dunkler als die Straße) statt schwarz. Das Muster der Brücke bewegt sich mit ihrem Bild, in allen drei Builds gleich.
- Die Dekorationen (Häuser, Straßen, Berge) sind einfach im Bild der Flusszeile.
- Die Anzeige: Punkte, Tankanzeige und ihre Nadel, Leben und Brücke, 3 Zeichenzeilen, geschrieben,
  wenn sie sich ändern. Ohne Laufschrift und Regenbogen-Logo. Die Zeichen des Spielers werden weggelassen, solange sie auf dem Atari blinken (solange das Flugzeug wartet oder der Fluss sich füllt).
- Der Ton: alles auf dem AY. Die reinen Töne (Startsignal, Motor, Schüsse, Raketen) wie auf den
  anderen Rechnern; die POKEY-Geräusche (das Brummen des Motors, ein Absturz, Explosionen, das
  Platzen einer Granate) durch das Rauschen des AY über einen tiefen Ton, die Rakete des
  Hubschraubers summt (Ton und Rauschen). Derselbe Code spielt den Ton von TS-Conf und dem Next
  bei 3,5 MHz.
- Steuerung: Q A O P, Leertaste oder M Feuer, Enter START, G SELECT, H Pause, C Farbe oder
  schwarzweiß, T die Arbeit des Frames am Rand (weiß der INT und das Vorbereiten, grün das Panel,
  cyan der Ton und die Sprites über dem Bild, rot die Anzeige, gelb das Bild, blau die Logik,
  magenta eine Flusszeile, schwarz das Warten); Kempston-Joystick (Port $1F).

Geschwindigkeit des 128K-Builds auf Xpeccy+s Pentagon und ZX Spectrum 128K, in Farbe
(Spiel-Frames pro Sekunde, von 50 des Atari; Bilder pro Sekunde, von 25; die Zeit des Starts
zählt in den ersten beiden Zeilen mit; der erfundene Spieler kann nicht abstürzen):

| Lauf | Pentagon: Spiel | Bilder | 128K: Spiel | Bilder |
|---|---|---|---|---|
| der Attract-Modus, 3 000 Frames | 47,5 | 24,8 | 47,3 | 24,9 |
| volle Geschwindigkeit, immer feuernd, ab dem Start (`-stress`), 3 000 Frames | 47,4 | 24,7 | 47,1 | 24,1 |
| der erfundene Spieler ab Brücke 1, 9 000 Frames | 49,1 | 24,8 | 49,0 | 24,6 |
| der erfundene Spieler ab Brücke 5, 15 000 Frames | 49,4 | 24,7 | 49,3 | 23,9 |
| der erfundene Spieler ab Brücke 80, 30 000 Frames | 49,6 | 23,1 | 49,5 | 21,1 |
| `-stress` ab Brücke 80, 30 000 Frames | 49,3 | 19,5 | 49,5 | 17,6 |

Wenn die Arbeit eines Bilds nicht in 2 Frames passt, dauern die nächsten Zyklen je 3 Frames,
solange die Arbeit schwer bleibt: das Spiel hält das Tempo des Atari, und es werden weniger
Bilder gezeichnet. Über 24 Strecken der Brücken 1-20 (die Seeds 1-24 des erfundenen Spielers, je
18 500 Frames): auf dem Pentagon 3 828 Zyklen von 3 von 220 211, insgesamt 173 Spiel-Frames
verloren; auf dem 128K 13 240 und 603. Von der Arbeit eines Zyklus ist der Code der Flusszeilen
ein Viertel (~37 000 Takte), das Zeichnen der Sprites ~13 400.

Der Turbo-Build (Bilder pro Sekunde, von 50; der erfundene Spieler kann nicht abstürzen; je
3 000 Frames, das Spiel mit der Zeit des Starts 49,1–49,5; ab Brücke 80 20 000 Frames):

| Lauf | Pentagon 1024 SL, 7 MHz | bei 14 MHz | Scorpion ZS 256 Turbo+, 7 MHz |
|---|---|---|---|
| der Attract-Modus | 50,0 | 50,0 | 50,0 |
| der erfundene Spieler ab Brücke 1 | 50,0 | 50,0 | 50,0 |
| der erfundene Spieler ab Brücke 20 | 50,0 | 50,0 | 50,0 |
| `-stress` ab Brücke 20 | 50,0 | 50,0 | 50,0 |
| `-stress` ab Brücke 50 | 50,0 | 50,0 | 48,1 |
| der erfundene Spieler ab Brücke 80 | 50,0 | 50,0 | 49,0 |

Auf dem Pentagon 1024 SL bei 7 MHz kommt kein Zyklus zu spät: die Arbeit eines Frames ist im
Mittel ~82 000–107 000 Takte von 143 360, der schwerste von 60 000 Frames bei voller
Geschwindigkeit ab Brücke 80 (bis Brücke 136) 139 700. Der Turbo des Scorpion wartet bei jedem
Zugriff auf den RAM, während der Strahl auf dem Bildschirm ist (sein PLD: unten), daher ist die
Arbeit dort ~12% größer und seine schwersten Frames passen nicht: 157 zu späte Zyklen von 1 in
20 000 Frames ab Brücke 80. Das Bild eines zu späten Zyklus wird einen Frame später gezeigt und
der nächste Zyklus zeichnet keins, so hält das Spiel sein Tempo: 49,8 Spiel-Frames pro Sekunde
ab Brücke 80, 48,9 mit `-stress` ab Brücke 50 (die Zeit des Starts mitgezählt; vorher 44,6, als
der späte INT während des Zeichnens der Sprites kam und verloren ging).

Der 48K-Build (in Arbeit) auf dem ZX Spectrum 48K von Xpeccy+, mit Ton (der erfundene Spieler
kann ab Brücke 50 und 80 nicht abstürzen; zerrissene Bilder: die unteren Zeilen einen Frame
später gezeigt):

| Lauf | Spiel | Bilder | zerrissen | ab Zeile (im Mittel) |
|---|---|---|---|---|
| der Attract-Modus, 3 000 Frames | 42,8 | 16,0 | 39% | 141 |
| der erfundene Spieler vom Start, 9 000 Frames | 43,2 | 17,8 | 59% | 141 |
| `-stress` vom Start, 20 000 Frames | 43,3 | 17,7 | 48% | 140 |
| der erfundene Spieler ab Brücke 80, 20 000 Frames | 35,0 | 14,8 | 99% | 130 |
| `-stress` ab Brücke 50, 20 000 Frames | 35,1 | 12,9 | 98% | 130 |

Ein Bild dauert dort im Mittel ~93 000–111 000 Takte, bis ~131 000 (die 144 Zeilen des Flusses je
~556, die Sprites der Rest), der Frame 69 888: es wird mit abgeschalteten Interrupts gezeichnet,
deshalb gehen die INTs darin verloren und das Spiel ist langsamer als das des Atari. Mit dem Timing
des Pentagon derselbe Build ab Brücke 80: 15,2 Bilder pro Sekunde, das Spiel 35,2.

Das Tempo des Prozessors wird beim Start gemessen, noch einmal in jedem Reset (ein Absturz, ein
neues Spiel) und wenn Zyklen von 2 (bei 14 MHz von 1) immer wieder zu spät kommen: ein
heruntergeschalteter Turbo oder einer von 7 auf 14 wird nach wenigen Frames erkannt, einer von
3,5 MHz aus eingeschaltet beim nächsten Absturz. Der Turbo-Build bleibt bei Zyklen von 1: das
Bild eines verspäteten wird beim nächsten INT gezeigt, und 3 verspätete hintereinander messen die
Geschwindigkeit neu.

„7 MHz“ ist nicht auf jedem Rechner dasselbe: der Pentagon 1024 SL (wie Xpeccy+ ihn hat) läuft im
Turbo ohne Wartezyklen; der Scorpion ZS 256 Turbo+ (sein PLD `turbo.jed`, 15.3) hält WAIT bei
einem RAM-Zugriff, bis das Video den Speicher freigibt: ein Punkt von vier auf den Zeilen des
Bildschirms, einer von zwei auf dem Rand; der ATM Turbo 2+ (nach dem Schaltplan v7.10) wartet auf
den nächsten Zyklus seines Speichers (alle 2 Punkte), wie viele Takte, entscheiden die
Verzögerungen der Gatter (`PNMACHINE=ATMTP`, unten); sein Frame ist zudem der kürzeste, 69 888
Takte bei 3,5 MHz. Die Frames: der Pentagon 71 680, der Scorpion Turbo+ 70 784 (316 Zeilen).

Speicher (der 128K-Build): $4000 Bildschirm A, Variablen und Stack; $6000 der RAM des Atari
($0000-$1FFF) mit den Tabellen des Ports in seinen Lücken; $8000 das Programm (Bank 2; Code, den
der Start nicht braucht, wird am Ende des Starts über den Startcode kopiert, das Zeichnen der
Sprites bei $A000, das Cartridge bei $A000-$BFFF, seine Daten ab $B48D benutzt); bei $C000 das
Spiel (Bank 0), der Code der Fluss- und Farbzeilen (Bank 6), die Bilder der Sprites (Bänke 7 und
3), die Frames des Panzers und der beim Start kopierte Code (Bank 4), die Dekorationen (Bank 1).
Der Turbo-Build: die IM-2-Tabelle bei $5B00; der Ring der Flusszeilen in der Seite $8000
($8A77-$B3FF) neben dem Programm; Bank 7 Bildschirm B, die Bilder der Sprites und ihre Karten,
die Frames des Panzers, das Zeichnen der Sprites, der Farbcode (die Blöcke seiner Zeilen zweimal, ein Satz je
Bildschirm); Bank 4 der Zeilenbauer, Bank 3
der Code und die Zeichen der Anzeige, Bank 1 die Dekorationen.
Der 48K-Build: keine Bankumschaltung (Bänke 5, 2, 0 bei $4000, $8000, $C000); das Programm in der
Seite $8000 und in Bank 0; die Bilder der Flusszeilen in 172 Fächern zu 32 Bytes, wo Platz ist (die
Seite $8000 bis zu den Daten des Moduls bei $B48D, über dem Code des Starts; das Ende von Bank 0;
$5B00; $6F40 im RAM des Atari); der 6502-Code des Moduls bei $A000-$B48C ungenutzt, das Programm
darüber.

Diese Befehle laufen in `src/pentagon/` (von oben: `make -C src/pentagon …`; `make deps` im
Wurzelverzeichnis):

    make            build/river_raid.scl: das Spiel auf einem TR-DOS-Diskettenabbild
                    (RUN "RIVERRAI"), beide Builds und der Tempotest, ohne das Cartridge; und
                    das Band von make tap
    make trd-rom    build/river_raid_rom.trd: dasselbe mit deinem ROM auf der Diskette
                    (RIVERRAI.D): nur deins, nicht weitergeben
    make check      startet den Test-Build auf dem Pentagon in Xpeccy+ und vergleicht ihn nach
                    jedem Frame mit dem C++-Port (FRAMES=... wie viele, Vorgabe 3000), dann
                    bootet es die Diskette mit deinem ROM (Pentagon-ROM aus Xpeccy+ und TR-DOS
                    5.04T), auf dem Pentagon und auf dem Pentagon 1024 SL bei 7 MHz (der
                    Turbo-Build)
    make tap        build/river_raid.tap: das Spiel auf Band (ZX Spectrum 128K, +2 und die
                    Turbo-Rechner), ohne Cartridge
    make tap-rom    build/river_raid_rom.tap: dasselbe mit deinem ROM: nur für dich
    make check128   der Test-Build auf Xpeccy+s ZX Spectrum 128K gegen den C++-Port, dann
                    das Band mit deinem ROM dort abgespielt (seine 128K-ROMs), dann schnell
                    geladen bei 7 MHz (der Turbo-Build)
    make turbo      nur der Turbo-Build und sein Test-Build (build/turbo/build)
    make check-turbo  sein Lauf auf Xpeccy+s Pentagon 1024 SL und Scorpion ZS 256 Turbo+ bei 7 MHz
                    seine Bilder gegen die des 128K in denselben Läufen (der Start, Brücke 2)
    make tap48      build/river_raid48.tap: der 48K-Build auf Band (LOAD ""), ohne Modul
    make tap48-rom  build/river_raid48_rom.tap: dasselbe mit Ihrem ROM: nur für Sie
    make z48        der Prüf-Build des 48K-Builds (build/z48/build)
    make check48    sein Lauf auf dem ZX Spectrum 48K von Xpeccy+ gegen den C++-Port, dann das
                    48K-Band mit Ihrem ROM dort abgespielt (LOAD "" getippt)
                    seine Bilder gegen die des 128K in denselben Läufen (der Start, Brücke 2)

Die .scl wird auch auf GitHub gebaut (Workflow `build`: sein Artefakt). Das Cartridge: lege
River_Raid.rom (8192 Bytes) als Datei `RIVERRAI.D` auf die Diskette in Laufwerk A oder B (Name
und Typ in beliebiger Schreibweise; `make trd-rom` tut das). Ohne sie eine Meldung ("Put the
cartridge file River_Raid.rom onto disk A or B as RIVERRAI.D"), und nach einer Taste werden die
Laufwerke erneut durchsucht. Bis zum ersten Bild ist der Bildschirm schwarz.

`build/tools/pncheck` spielt auch: `-bot N` (der erfundene Spieler), `-stress`, `-start N`;
PNBRIDGE=n (jedes Spiel ab Brücke n), PNGHOST=1 (das Flugzeug stürzt nicht ab), NXGAME=n; PNPROF,
PNSLOW, PNOVER=file (wohin die Zeit geht: `tools/slow.py`, `tools/over.py`; PNLONG=n: die Zyklen
länger als n Frames, 1 für den Turbo-Build), PNCYC=file (Frames und Arbeit jedes Zyklus:
`tools/cycles.py` vergleicht zwei Builds Zyklus für Zyklus), PNBEAM=file (die Schreibvorgänge
jedes Bildes gegenüber dem Strahl: `tools/beam.py`), PNCOLOUR=n (Farbe und schwarzweiß im Wechsel
alle n Frames), PNLINES=file, PNWAV/PNWAVCPP=file (der Ton des AY und des C++-Ports, zum Anhören),
PNSPR (die Sprite-Einträge am Ende). `pncheck -trd disk build frames out.ppm` bootet eine
Diskette. `PNMACHINE=ZX128` lässt alles auf dem 128K laufen; `pncheck -tap band build frames
out.ppm` spielt dort ein Band ab (PNTAPEFLASH=1: sofort geladen, der Turbo von Anfang an an).

PNTURBO=2: der Turbo an (der Prozessor doppelt so schnell, der Frame derselbe; 4: 14 MHz);
PNTURBOAT=f:m: auf m umgeschaltet beim Spiel-Frame f, das Tempo und die Zyklen, wie das Programm
sie sieht, bei jeder Änderung ausgegeben. PNMACHINE=P1024 oder SCORPTP: der Pentagon 1024 SL oder
der Scorpion ZS 256 Turbo+ von Xpeccy+, ihr Turbo der der Platine (nach dem Reset gesetzt);
PNMACHINE=ATMTP: der Frame und die Turbo-Wartezyklen des ATM Turbo 2+ auf dem Kern des Pentagon
(PNATMWAIT=bv: b 0 oder 1 Wartezyklen mehr pro Zugriff, v 1: das Video behält einen Zyklus von
vier auf den Zeilen des Bildschirms; n keine). Mit dem Turbo-Build prüft pncheck auch, dass jeder
Schreibzugriff eines Sprites an seinem Platz liegt und dass die Anzeige von Bildschirm B die von A
ist, wenn er gezeigt wird.

Die Arbeit jedes Frames: PNFRAMES=file (eine Zeile pro Frame: die Arbeit, die Takte des Codes der
Flusszeilen, Bilder, Zyklen; PNCOUNT=name@bank,...: auch die Aufrufe von jedem), PNHEAVY=n mit
PNFRAMEPROF=file (die Takte an jeder Adresse in den Frames ab n Takten getrennt vom Rest;
PNFRAMEFROM=n ab Frame n). Die Bildschirme: PNSHOT=präfix (der gezeigte Bildschirm alle PNSHOTN
Frames), PNSHOTHASH=file (sein Hash jeden Frame; PNHASH31=1: ohne Spalte 31, unter Schwarz),
PNTAPSHOT=präfix (während ein Band lädt).

PNOVLO/PNOVHI (mehr Bilder in PNOVER), PNPHASE=1 (die Takte von PNOVER auch nach Teilen des
Zyklus), PNSPRB=1, PNSND=1, PNSKIP=1 (was ein Weglassen von Arbeit bestenfalls brächte:
Sprite-Bytes über leeren, AY bei unverändertem POKEY, Wörter, die schon auf dem Bildschirm
stehen); `tools/routes.sh` (FRAMES=n) spielt die Seeds 1-27 des erfundenen Spielers ab Brücke 1
und zählt die langsamen Bilder über alle.

Der 48K-Build: `PNMACHINE=ZX48` (der ZX-Spectrum-48K-Kern von Xpeccy+: sein Layout, $4000-$7FFF
gebremst, keine Bankumschaltung; `-tap` spielt damit das 48K-Band ab, `LOAD ""` getippt); pncheck
prüft das Fach jeder Zeile und jede Zeile jedes Bildes gegen ihre Zeile nach den Bändern des
Bildes, den Strahl nach Zeilen (die zerrissenen Bilder, die Zeile des Risses). PNSPAN=a,b (die Takte
vom INT bis Marke a und von a bis Marke b), PNSPR=1 (die Zeit der Sprites nach Art, ihre
Vorbereitung und ihre Zeilen), PNSHOTTANK=1 (PNSHOT nur, wo der Panzer ein Objekt trifft),
PNBMDBG=1 (die Zeiten der ersten zerrissenen Zeile), PNWATCH=hex (die Änderungen eines Bytes und
der PC), PNROWS=1 (die falschen Zeilen und die Sprites darüber), PNDUMP=file (die 64K am Ende). PNSTART=1 (der Beginn der ersten Flusszeile nach dem INT, in Tausendern). Jeder Build:
PNFREE=a-b,c-d (hex; diese Bytes bei Frame 30 mit Rauschen gefüllt, am Ende die Stücke, die nie
beschrieben wurden: Speicher, den das Spiel nicht nutzt, wenn der Lauf noch derselbe ist),
PNSPLOW=1 (der tiefste Stand des Stacks über $5C00), PNBORDER=file (T an, jeder Wechsel der
Randfarbe und jeder INT, nach Takten).
