# River Raid auf dem Pentagon 128 — Notizen

[English](NOTES.md) | [Русский](NOTES.ru.md) | [Українська](NOTES.uk.md) | Deutsch | [Polski](NOTES.pl.md) | [Italiano](NOTES.it.md) | [Español](NOTES.es.md) | [中文](NOTES.zh.md) | [日本語](NOTES.ja.md)

Wie der Port für den Pentagon gemacht ist und was sich unterwegs gezeigt hat, mit Zahlen. Das
Spiel (seine Logik, der Flussgenerator, das Setzen der Objekte und die Kollisionen, der
Soundtreiber) ist Code, den alle Ports teilen, in `src/`: was man darüber gelernt hat, steht in
[next/NOTES.de.md](../next/NOTES.de.md) beim Next. Hier das Eigene des Pentagon
(`src/pentagon/`). Die Routinen einzeln: [CODE.de.md](CODE.de.md).

## Der Rechner, wie er benutzt wird
- **CPU**: Z80 mit 3,5 MHz, 71 680 Takte pro Frame (320 Zeilen zu 224). Der Pentagon hat keine
  Bremsung: jede Bank ist so schnell wie die anderen. Keine Z80N-Befehle. Der ZX Spectrum 128K (+2)
  führt dasselbe Programm aus: 70 908 Takte pro Frame (311 Zeilen zu 228), die Bänke 1, 3, 5, 7 und
  $4000-$7FFF gebremst, während der Strahl den Bildschirm zeichnet (Contention).
- **Speicher**: $4000-$7FFF immer Bank 5 (Bildschirm A, dann Variablen, Stack und der RAM des
  Atari bei $6000), $8000-$BFFF immer Bank 2 (das Programm, das Cartridge bei $A000); nur
  $C000-$FFFF wechselt: Bank 0 (das Spiel), 6 (der Code der Fluss- und Farbzeilen), 7 (die Bilder
  der Objekte und ihre Karten), 3 (die Bilder der Spieler, die Zeichen der Anzeige), 4 (die
  Frames des Panzers, beim Start kopierter Code), 1 (die Dekorationen). Eine Bank wird durch
  Schreiben des ganzen $7FFD-Werts an Ort und Stelle eingeschaltet (`BANK n`: ROM 48K,
  Bildschirm A, Bank n): welche Bank an ist, wird nirgends gespeichert.
- **Bildschirm**: der 128K-Build nur Bildschirm A: Bildschirm B (Bank 7) wird nie gezeigt, in seinem
  Speicher liegen Sprites. Der Turbo-Build beide (*Der Turbo-Build*, unten).
- **Interrupts**: IM 2 (Tabelle bei $9C00, beim Turbo-Build bei $5B00; ein JP bei $5C5C). Aus außer beim `EI` / `HALT` am
  Anfang jedes Zyklus und von der Logik des zweiten Frames bis zum Ende des Zyklus, wo `irq` sie
  zählt (`ints`, für `gf_mode`). Die Tabelle (257 Bytes $5C) wird nach dem Start eingesetzt, über
  seinen Code (`int_init`); bis dahin bleibt I, wie BASIC es ließ (die Interrupts sind aus): ein I
  von $40-$7F macht auf dem 128K den Schnee der ULA.

## Der Zyklus (`main_frame`)
Ein Bild alle 2 Frames des Spiels, oder alle 3, solange 2 nicht reichen:

1. `EI`, `HALT`: der INT, mit dem der Zyklus beginnt.
2. Der Rest des Frames des letzten Bildes (`gf_c`: `vbi`, `pn_frame` die Anzeige, `ay_frame`
   der Ton).
3. Der Anfang des nächsten Frames (`gf_a`: `read_input`, `prepare`) und nur seine Kollisionen
   (`collide`: kein Bild dieses Frames).
4. Ein Warten (unten), dann `pic_draw`: das Bild des Frames davor in Bildschirm A, die
   Interrupts aus. Es endet nach dem nächsten INT, der nicht angenommen wird.
5. Der Rest dieses Frames (`gf_b`: `main_loop`; `gf_c`).
6. In einem Zyklus aus 3 (`gf_three`): noch ein Frame ohne Bild (`gf_extra`).
7. Der Frame des nächsten Bildes (`gf_a`; `display`: die Kollisionen und die Sprite-Einträge in
   einer Schleife; `display_done`; `gf_b`), dann `pic_start`: das Bild ist bereit.

Ab der Logik des zweiten Frames sind die Interrupts an und werden gezählt (`irq`, `ints`). Hat
ein Zyklus aus 2 seinen zweiten INT überschritten (Arbeit für mehr als 2 Frames: schneller Flug
auf den späten Brücken, 4 neue Zeilen je Zyklus zu je ~5 300 Takten), sind die nächsten Zyklen
aus 3 Frames (`gf_mode`, `GF_THREE`): das Spiel behält die Geschwindigkeit des Atari, die Bilder
sind 16,7 pro Sekunde statt 25, solange es schwer ist. Sie bleiben aus 3, solange der mittlere
Frame nach dem zweiten INT endet, dann noch 16 Zyklen; ein Zyklus aus 3, der vor seinem zweiten
INT fertig ist, wartet auf ihn. Vorher brauchte ein Zyklus, der nicht passte, 3 Frames für 2
des Spiels: das Spiel langsamer (27 Routen ab Brücke 50: 48,6 seiner Frames pro Sekunde, jetzt
49,8; Bilder 24,3 pro Sekunde, jetzt 23,0).

## Zeichnen hinter dem Strahl
Auf dem Pentagon in Xpeccy+ liest der Strahl Bildschirmzeile r ab 17 990 + 224 r Takten nach dem
INT, 128 Takte lang. Eine Zeile darf geschrieben werden, wenn der Strahl sie schon gelesen hat,
und muss fertig sein, bevor er sie ein Bild später liest: jede Zeile hat ein Fenster von einem
Frame. In Farbe kommen zuerst die Farbzeilen (ihr Code, 18 Zeilen zu 30 Attributen), dann der
Fluss von oben nach unten (~290 Takte pro Zeile: langsamer als der Strahl mit seinen 224, so dass
er ihn nie einholt), dann die Sprites in fester Reihenfolge, die oberen zuerst (Geschoss, Rakete,
Granate, die Objekt-Slots von oben nach unten, Panzer, Flugzeug unten): die Sprites werden früher
gezeichnet, weiter vom Strahl weg. `PNBEAM` schreibt die Schreibvorgänge jedes Bildes nach Zeilen
auf, und `tools/beam.py` rechnet aus, welche Startzeitpunkte passen: mit der Reihenfolge von Fluss
und Sprites wie jetzt passt jedes Bild des Attract-Modus zu einem Start von ~20 500 bis ~31 100
Takten nach dem INT, das des erfundenen Spielers ab Brücke 80, unzerstörbar, von ~21 500 bis
~22 600.
Der Beginn des Strahls ist an Xpeccy+s Aufteilung des Pentagon-Frames geprüft (448 × 320
Punkte: der INT in Zeile 287, Punkt 384; der Bildschirm ab Zeile 48, Punkt 74: 17 989 Takte);
`beam.py` zählt ab dem INT-Handler (`INT_AT`), 20-23 Takte später, seine Fenster sind also um so
viel vorsichtiger als nötig.

Auf einem Spectrum sagt nichts die Zeit, also wird das Warten vor dem Zeichnen aus dem errechnet,
was davor kam: (`PIC_AT` 24 000 − `PIC_BASE` 8 440 − `PIC_SPRITE` 1 100 je Sprite des Bildes)
Takte, 26 ein Schritt, bei 0 und darunter keins (ein Zähler von genau 0 machte daraus einmal 65 536
Schritte, ~24 Frames); ein ganz schwarzes Bild 2 500 mehr (seine Zeilen sind schneller als der
Strahl, also entscheidet die letzte). Im Frame eines Resets werden keine Sprites gezählt. Die
Arbeit vor dem Bild schwankt bei denselben Sprites, also ist die Formel ein Kompromiss: bei einem
zu früh begonnenen Bild werden die oberen Zeilen geschrieben, bevor der Strahl sie gelesen hat
(eine Naht: der obere Fluss einen Frame zu früh), oder die Zeile eines Sprites wird mit dem neuen
Fluss gelesen, der Sprite noch nicht gezeichnet (in dem Frame fehlt er: die Objekte flackern); ein
spät begonnenes macht den Zyklus länger. Nur die Arbeit nach dem Beginn des Bildes verkürzt den
Zyklus; davor Gespartes geht ins Warten. 27 Routen ab Brücke 50: 423 Bilder mit Naht, 292 mit
fehlendem Sprite von ~110 000; auf den Brücken 1-10 keine. `PNBEAM` und `tools/beam.py` messen es,
die vierte Spalte von `PNCYC` ist das Warten jedes Zyklus. Ein ganz schwarzes Bild hat keine
Sprites, und danach macht eine Schleife es länger als einen Frame (`PIC_BLACK_PAD`), damit es wie
die anderen den nächsten INT überschreitet (das Spiel nicht schneller, solange der Bildschirm
schwarz ist). Auf dem 128K kommt der Strahl ~3 600 Takte früher und eine Zeile dauert 228 Takte,
darum ist `PIC_AT` dort 19 000 (`PIC_AT_128`): beim Start zählt `int_init` von einem INT zum
nächsten (18 Takte pro Zählung: ein Pentagon ~3 982, ein 128K ~3 939) und setzt unter 3 960 die
Wartezeit des 128K.

Gemessen ist die Arbeit vor dem Bild ~7 300 + 1 000-1 150 Takte je Sprite, und bei denselben
Sprites schwankt sie um ±5 000: die Formel ist für wenige Sprites zu lang (2 500-4 000 werden
umsonst gewartet; solche Bilder sind ohnehin schnell) und gibt ab 8 Sprites gar kein Warten. Ein
langsames Bild beginnt spät wegen seiner Arbeit davor (`gf_c`, `gf_a`: vor allem `display`),
nicht wegen des Wartens, das bei fast allen am kleinsten ist (842 Takte: das Zählen der Sprites).
Das Warten kann nicht wissen, wie lange diese Arbeit dauerte: manche Bilder beginnen zu früh,
ihre oberen Zeilen geschrieben, bevor der Strahl sie gelesen hat (ab Brücke 80, unzerstörbar,
407 von 15 000, um ~470 Takte, höchstens ~2 400, 10 Zeilen; auf den Brücken 1-10 133 von 4 500).
Die vierte Spalte von `PNCYC` ist das Warten jedes Zyklus.

## Der ZX Spectrum 128K
Dasselbe Programm läuft auf dem ZX Spectrum 128K und +2, vom Band (`river_raid.tap`). Gemessen
auf Xpeccy+s 128K (`PNMACHINE=ZX128`: sein Layout ULA.128, seine Contention), 27 Strecken ab
Brücke 50:

- Mit dem Timing des Pentagon: 8 020 Nähte (der Pentagon 423). Dort liest der Strahl Zeile r
  14 365 + 228 r Takte nach dem INT; das gebremste Bild brauchte im Median 73 000 Takte (der
  Pentagon 61 300).
- Am meisten bremste der Code der Zeilen, aus Bank 3 ausgeführt: nach Bank 6 verlegt (die Bilder
  der Spieler nach Bank 3, viel seltener gelesen), mit `PIC_AT` 19 000: 2 879 Nähte; `pp_rows`
  von $6B00 in die Bank des Rings verlegt: 2 124. Der Rest sind die Schreibzugriffe in den
  Bildschirm, auf jedem 128K gebremst.
- Jetzt: das Spiel 49,8 Frames pro Sekunde, 21,2 Bilder pro Sekunde (der Pentagon 23,0), 2 081
  Nähte, 288 fehlende Sprites.
- Der Schnee der ULA: mit der IM-2-Tabelle bei $5B00 (I $5B) las jeder Refresh den gebremsten
  Speicher, 8,2 Millionen in einem Spiel; mit der Tabelle bei $9C00 keiner.

## Schneller als 3,5 MHz
Auf den Turbo-Rechnern laden Diskette und Band den Turbo-Build (*Der Turbo-Build*, unten); der
128K-Build kommt trotzdem mit, wenn der Turbo unter ihm eingeschaltet wird, wie dieser Abschnitt
erzählt.
Der Pentagon 1024 von Xpeccy+ hat einen 7-MHz-Turbo (Alt+T): der Prozessor doppelt so schnell,
Frame und Strahl dieselben. Früher wusste das Programm davon nichts: ein Zyklus von 2 Frames
endete vor dem ersten INT, das HALT nahm diesen, und das Spiel lief mit bis zu 95 seiner Frames
pro Sekunde.

Ein Bild jeden Frame passt nicht in die alte Reihenfolge (das Bild, dann die Arbeit des Frames):
hinter dem Strahl kann die letzte Zeile des Flusses erst geschrieben werden, nachdem der Strahl
sie gelesen hat, ~107 000 der 143 360 Prozessortakte nach dem INT, also endet das Bild bei ~130
000, und die Arbeit (20 000–55 000) geht über den nächsten INT. Darum kommt in einem Zyklus von
1 die Arbeit zuerst und das Bild danach: sein Beginn ist dann die Zeit der Arbeit plus das
Warten. Die Arbeit wurde nach Teilen gemessen (`PNLSEG`, `PNLSYM`): sie wächst mit den Sprites
(2 250 pro Sprite: `PIC1_SPRITE`) und mit jeder neuen Flusszeile (0–2 pro Frame, je 6 000:
`PIC1_LINE`); der Rest schwankt um ~2 600 Takte (nach den Sprites allein ~3 300–4 000), verteilt
auf die Dekorationen des Flusses. `PIC1_AT` (77 000) und diese wurden an `PNBEAM` angepasst
(Brücken 1, 20 und 50, `-stress` und der erfundene Spieler: jedes Bild in seinem Fenster mit ~1
800 Takten Reserve, die wenigsten verspätet). Vorher, nach den Sprites allein, begannen beim
erfundenen Spieler ab Brücke 50 97 von 2 790 Bildern vor ihrem Fenster (zerrissen); jetzt
keines. Auf einen verspäteten Zyklus von 1 folgt `GF_TWO` (1) Zyklus von 2 (bei 2: 47,0 Bilder
pro Sekunde mit `-stress` ab Brücke 50, bei 4: 45,6; ganz ohne: das Spiel wurde auf 45 seiner
Frames pro Sekunde langsamer und das Tempo wurde neu gemessen).

Wo Zyklen von 1 immer wieder verspätet sind (der Scorpion ZS 256 Turbo+ des Nutzers bei 7 MHz: 41 in etwa 1,5 Bildschirmen), ruckelt ein Bild abwechselnd jeden und jeden zweiten Frame stärker als bei 3,5 MHz. Daher werden die Zyklen von 2 nach einem verspäteten jedes Mal verdoppelt (bis `GF_BACK`, 64), solange seit der letzten Folge weniger als `GF_OK` (32) Zyklen von 1 pünktlich waren, danach wieder `GF_TWO`. Pentagon 1024 bei 7 MHz, der gedachte Spieler ab Brücke 50: vorher 97 verspätet, 196 Zykluswechsel, 48,4 Bilder pro Sekunde; jetzt 30, 88, 45,3. Der Scorpion mit 6 000 Takten mehr Arbeit, `-stress` ab Brücke 50: vorher 248, 498, 45,8; jetzt 38, 133, 34,5.

Danach wurde der Beginn 2 000 Takte vorverlegt (`PIC1_AT` 77 000; beim Scorpion 1 000: `PIC1_AT` weniger 19 200). Was Sprites und neue Zeilen von der Streuung der Arbeit übrig lassen, verteilt sich auf viele Routinen (die Ziffern der Punkte, die Dekorationen des Flusses, Kollisionen, die Ufer), keine davon ein Zehntel, so dass einige Zähler keine bessere Schätzung der Arbeit geben; bei ebenso wenigen zerrissenen Bildern (0,2 %) kann der Beginn nicht früher liegen. Verspätete Zyklen von 1 bei 7 MHz, der gedachte Spieler ab Brücke 50 (3 000 Frames): Pentagon 1024 30 → 17, Scorpion 19 → 14.

Das Tempo lässt sich an den Takten eines Zyklus nicht ablesen: ein Zyklus von 2 bei 3,5 MHz und
einer von 1 bei 7 haben gleich viele Takte bis zu ihrem INT, und der erste INT eines Zyklus von
2 geht im Bild verloren (die Interrupts aus). Also wird es gemessen: ein Frame, gezählt von
einem INT zum nächsten, beim Start (`int_init`), einmal in jedem Reset (ein Frame verloren, der
Bildschirm dann schwarz) und nach `GF_LATE` (3) verspäteten Zyklen von 2 in Folge (der Turbo
aus: nach ~10 Frames erkannt, `PNTURBOAT=500:1`). Ein mitten im Spiel eingeschalteter Turbo wird
beim nächsten Absturz erkannt (`PNTURBOAT=500:2`: beim Absturz 526 Frames später).

Bei 14 MHz (`PNTURBO=4`, der Turbo des ZX Evolution) hat der Strahl die letzte Zeile des Flusses
erst ~214 000 der 286 720 Takte des Frames nach dem INT passiert, aber die Arbeit des Frames und
das Bild (zusammen unter 130 000) passen danach mit Reserve hinein: nur Zyklen von 1, `PIC4_AT`
wie oben angepasst (jedes Bild in seinem Fenster mit ~8 800 Takten Reserve, das letzte endet ~11
000 vor dem nächsten INT), in keinem gemessenen Lauf eins verspätet. Zwei Dinge zeigten sich nur
dort: der Impuls des INT dauert länger als der Handler von `int_init` und das HALT der Messung,
also wurde derselbe INT zweimal genommen und die Zählung ergab ~0 (jetzt wird er unter 256
Zählschritten nicht genommen); und von 7 auf 14 MHz kam ein Zyklus von 1 "verspätet" heraus
(seine Zählung über 2 200), und Zyklen von 2 liefen dann 2 Frames in 1, bis eine Zählung über 4
400 bei 7 MHz zum Zeichen eines schnelleren Turbos wurde.

Der Scorpion ZS 256 Turbo+ (`PNMACHINE=SCORPTP`): 316 Zeilen pro Frame, sein Strahl auf dem
Bildschirm 14 404 Takte nach dem INT, wie beim 128K (seine Zählung von INT zu INT ist die eines
128K: dessen Wartezeiten gelten). Sein Turbo wartet bei jedem RAM-Zugriff, solange der Strahl auf
dem Bildschirm ist (*Speicherwartezeiten*, unten), also ist die Arbeit länger: eine eigene
Anpassung (`PIC1_128`: `PIC1_AT` minus 19 200; 2 500 pro Sprite, 7 000 pro Zeile), 49,4–50,0
Bilder pro Sekunde bei 7 MHz, vorher 35,9–45,5. Sein Turbo, eingeschaltet bevor ein Spiel
beginnt, wird beim Reset dieses Spiels erkannt.

## Der Turbo-Build (zwei Bildschirme)
Hinter dem Strahl kann bei einem Bild jeden Frame bei 7 MHz die letzte Flusszeile erst ~107 000
der 143 360 Takte des Frames nach dem INT geschrieben werden, und der Beginn des Bildes muss aus
der Arbeit davor geschätzt werden. Der Turbo-Build (`BUILD_TURBO`, `cfg.inc`: `PN_TWO_SCREENS`,
`PN_RING_8000`, `PN_SPR_PLAIN`) zeichnet in den nicht gezeigten Bildschirm (Bildschirm B, Bank 7
bei $C000, solange A gezeigt wird, dann A) und zeigt ihn ab dem nächsten INT (`pic_flip`, in der
Wartezeit von `gf_mid`): kein Strahl, keine Wartezeit, nie zerrissen. Das Bild wird als
Erstes im Zyklus gezeichnet, gleich nach dem INT, bei abgeschalteten Interrupts: ein ganzer
Frame dafür, und kein INT kann hineinkommen.

- **Platz.** Bildschirm B ist Bank 7, nur bei $C000 sichtbar, wo der 128K-Build den Code der Zeilen
  (Bank 6) und die Bilder der Sprites hält (Bänke 7, 3, 4: ~27 KB, vorab verschoben). Also zog alles,
  was ein Bild braucht, um: der Ring der Zeilen in die Seite $8000 ($8A77-$B3FF, 10 633 Bytes, über
  den Startcode; die IM-2-Tabelle nach $5B00: die Turbo-Rechner haben keinen Schnee), der
  Zeilenbauer in Bank 4 (`lm_*.asm`, `late_*.asm`), der Code der Anzeige in Bank 3
  (`panel_put.asm`), der Farbcode (`colour_a.asm`, `AT_SLOTS` 32 × 65) und das Zeichnen der Sprites
  (`spr_draw7`) in Bank 7 hinter Bildschirm B. Bank 7: Bildschirm B $C000-$DAFF, die Karten $DB00,
  die unverschobenen Bilder (`u1`, `u2`, `u4`, `ppl`, `pmis`), die Frames des Panzers, `spr_draw7`
  ($EB18), der Farbcode, ~90 Bytes frei.
- **Die Flusszeilen** werden für beide Bildschirme über $C000 geschrieben: `pd_rows` (in der Seite
  $8000) legt Bank 5, Bildschirm A, für die Zeilen von A nach $C000 und lässt Bank 7 für die von B;
  das `LD SP` der Blöcke ist $C000 und höher; der letzte Block geht nach `pd_end` (wieder Bank 7,
  `pp_end`). Die 18 Blöcke der Farbzeilen gibt es zweimal, einen Satz je Bildschirm (`at_rows`, `at_rows_b`: `at_go` springt in den des gezeichneten Bildschirms; ihren Stack umzuschalten, `pt_swap`, kostete ~800 Takte pro Bild). Die Interrupts sind im ganzen Bild aus (vorher
  waren sie in den Zeilen an: `irq_pic` legte nur seine Rücksprungadresse in die gerade
  geschriebene Zeile, und der Rand der Farbzeilen wurde danach wieder schwarz; mit dem Bild als
  Erstem im Zyklus braucht es beides nicht: die Arbeit auf dem Pentagon 1024 SL ab Brücke 80
  90 018 → 89 082 Takte pro Frame).
- **Die Sprites** bleiben, wie sie sind, und werden beim Zeichnen verschoben (`spr_plain.asm`, die
  Interrupts darin aus, `POP` auf den Bildern): die Zeile eines einfachen (2 Bytes, die der Jets
  auch) per `POP DE`, in E, D, A verschoben (rechts um n < 5, sonst links um 8 − n), die eines
  doppelten (3) per `POP DE`, `DEC SP`, `POP AF` (AF' der Teil des dritten), die eines vierfachen
  (6) per 3 `POP BC` über die Schiebetabellen (`HT`), die des Panzers (Maske und Bild, je 3 Bytes)
  per `POP`, in E, D, C, A verschoben von einer Schrittkette, die bei seiner Verschiebung betreten
  wird, AND NOT, dann OR. Die Zeilen gehen per `INC H` nach unten und werden nach dem Zeichenfeld
  gezählt (`DJNZ`, `.nx` an seinem Ende). Nichts über die Ränder des Bildschirms hinaus: ein Objekt
  über den rechten `.redge`, der Panzer nur mit seinen Bytes auf dem Bildschirm (sein Schreiben
  betreten und verlassen, wo der Rand ist: `.tktab`), das Geschoss `.rbe`. `spr_draw7` beim
  Spieler mit voller Geschwindigkeit ab Brücke 50: 29 400 Takte pro Bild mit den Schiebetabellen,
  jetzt 26 300.
- **Die Anzeige** wird in Bildschirm A gezeichnet (`panel_put.asm`, beide Builds: die Zeilen eines
  Zeichens per `INC D`, die Plätze der Zeilen Konstanten); die geänderten Positionen werden in
  `pn_bits` markiert (8 Bytes, je ein Bit; die Nadel ein Bit von `pn_any`) und von `pn_copy` (Bank 7)
  nach B kopiert, bevor B gezeigt wird (`pic_flip`). Das Kopieren der ganzen Anzeige (~24 500
  Takte) war der größte Teil der verspäteten Zyklen.
- **Der Zyklus**: beim INT das Bild des vorigen Zyklus in den nicht gezeigten Bildschirm (die
  Interrupts aus), dann die Interrupts an und die Arbeit des Frames; `gf_mid` wartet per `HALT`
  auf den nächsten INT und zeigt das Bild (`pic_flip`). Ein verspäteter Zyklus von 1 (ein INT
  vor seinem Ende gekommen) wartet nicht: der nächste Zyklus beginnt sofort, zeichnet kein Bild
  (das vorige ist noch nicht gezeigt) und zeigt es bei seinem INT; die Zyklen von 1 gehen weiter.
  3 verspätete hintereinander (`GF_LATE`) messen die Geschwindigkeit neu. Vorher kam das Bild
  nach der Arbeit: der INT eines verspäteten Zyklus konnte kommen, während die Sprites bei
  abgeschalteten Interrupts gezeichnet wurden, und verloren gehen, und verspätete Zyklen von 1
  brachten Zyklen von 2 (das Zurückweichen, nach `GF_TWOS` davon für immer, `GF_STAY`); auf dem
  Scorpion ab Brücke 80 das Spiel 48,0 Frames pro Sekunde, jetzt 49,6.
- **Schwere Frames** (der Spieler mit voller Geschwindigkeit ab Brücke 80, 60 000 Frames; Arbeit
  von 130 000 Takten oder mehr gegenüber dem Rest): +27 000 Takte, davon die Sprites +10 400
  (14-16 auf dem Bildschirm gegen 10, der Panzer in fast allen, oft am Rand), die Einträge und Tests
  der Objekte +4 800, die neuen Flusszeilen +3 300 (zwei pro Frame, beide mit einer Dekoration), die
  Farbzeilen +1 500. Ein Panzer kostet ~5 200 Takte (~10 Zeilen auf dem Bildschirm, je ~440: sein
  Schreiben ~270, sein Verschieben ~130); am Rand gingen seine Zeilen durch einen Puffer (+268 pro
  Zeile), jetzt nur seine Bytes auf dem Bildschirm: der schwerste Frame 141 500 → 139 700 Takte. Die
  Uferläufe der dekorierten Zeilen (~140 Takte pro Zeile umsonst durch `cq_bank`) und `ds_obj`
  (~370 pro Slot) lassen je ~0,2K zu gewinnen.
- **Auf dem Pentagon 1024 SL bei 7 MHz** kein verspäteter Zyklus in 110 000 Frames ab Brücke 80 bei
  voller Geschwindigkeit; 50,0 Bilder pro Sekunde in jedem gemessenen Lauf (README.de.md), bei
  14 MHz auch.

## Speicherwartezeiten auf den Turbo-Rechnern
„7 MHz“ läuft so schnell, wie der Speicher es zulässt:

- **Pentagon 1024 SL** (der von Xpeccy+): bei 7 MHz keine Wartezyklen.
- **Scorpion ZS 256 Turbo+**: sein Speicher (41256, der Bildschirm darin) wird mit dem Video
  geteilt, 4 Speicherzyklen auf 8 Punkte. Das PLD seines Turbos (`turbo.jed`, TURBO 15.3, in
  [romychs/Scorpion256TPlus](https://github.com/romychs/Scorpion256TPlus)) taktet den Prozessor vom
  7-MHz-Punkttakt und hält WAIT bei einem RAM-Zugriff (nicht beim ROM), bis `RAS_` in seiner freien
  Phase ist, und auf den Zeilen des Bildschirms auch `H1`: ein Punkt von vier dort, einer von zwei
  auf dem Rand; jeder I/O-Zugriff wartet auch, und solange INT anliegt, ist der Turbo aus. Bei
  3,5 MHz fallen die Zugriffe des Prozessors von selbst in die freien Phasen. Xpeccy+ bildet das
  nach demselben Repository nach (`hardware/scorpion.c`, `scotp_cont`). Die Arbeit des Turbo-Builds
  ist dort ~12% größer als auf dem Pentagon 1024 und der Frame 70 784 × 2 Takte: 49,0 Bilder pro
  Sekunde ab Brücke 80 (157 verspätete Zyklen in 20 000 Frames), das Spiel 49,8 Frames pro Sekunde.
- **ATM Turbo 2+** (Schaltplan v7.10): sein Speicher ist 16 Bit breit (zwei Reihen zu 8 565RU7,
  `WE0`, `WE1`, ihre Daten in D40-D44 gelatcht), ein Zyklus alle 4 Takte von 14 MHz (D15 aus `F1`),
  der Takt des Prozessors (`FZ`) aus demselben Register. Im Turbo setzt ein RAM-Zugriff (`RAMCS`,
  kein Refresh) D69, das WAIT hält; die Anforderung wird an der Grenze des nächsten Zyklus
  übernommen (D68 per `R`), dieser Zyklus gehört dem Prozessor (`DIS`), und `WRES` (`R` ODER `DIS`)
  löscht sie; Refreshes gehen an das Video. Er wartet also nur auf den nächsten Zyklus seines
  Speichers, 0-1 Takte oder 1-2 (die Verzögerungen der Gatter entscheiden; eine Polarität wurde
  danach angenommen, was die Schaltung tun muss). Der Frame ist 69 888 × 2 Takte. Gemessen auf dem
  Kern des Pentagon mit seinem Frame und seinen Wartezyklen (`PNMACHINE=ATMTP`, der Spieler mit
  voller Geschwindigkeit ab Brücke 80, 20 000 Frames): ohne Wartezyklen 50,0 Bilder pro Sekunde;
  0-1 Takte (0,34 pro Zugriff, 8% der Takte) 29,7, das Programm wählte beim Start Zyklen von 2;
  wenn das Video zusätzlich einen Zyklus von vier behält 46,5; 1-2 Takte (29%) ~24, das Tempo für
  eine langsamere Klasse gehalten und das Spiel zu schnell (69-73 seiner Frames pro Sekunde). Die
  Messung des Tempos ist bei Speicherwartezyklen nicht stabil: für später. Der ATM Turbo 2+ von
  Xpeccy+ hat keine Turbo-Wartezyklen. Das Programm schaltet keinen Turbo ein: das tut der
  Benutzer vor dem Laden.

## Der Fluss
- **Das Bild einer Zeile** (`render_line`, in `push_line`): `rl_make` nimmt die Zahlen der Zeile
  (die Lücken von Wasser und Ufer, spans.asm, wie bei TS-Conf), ihre Muster nach Farbton und
  Ort (wenige Punkte für das Ufer, die Kante jeder zweite Punkt, das Wasser leer); eine einfache
  Zeile (zwei oder vier Ufer, keine Dekoration: `cq_make`) wird direkt aus ihren Ufern zu Code
  (`cq_body`: Abschnitte ganzer Wörter, die Kante jedes Ufers ein fertiges Stück, `cq_pieces`,
  `cq_road` nach dem Farbton des Ufers); sonst zeichnet `rl_draw` ihre 30 Bytes in `rl_buf`,
  Abschnitt für Abschnitt (`rl_run`), darüber die Dekorationszeile (`pn_deco`, `dk_put` aus den
  beim Start verschobenen Dekorationen in Bank 1).
- **Ihr Code** (`cl_line`): von rechts nach links, ein Wort wie das in DE: `PUSH DE`; $FFFF
  (schwarz): `PUSH BC` (BC = $FFFF, solange das Bild gezeichnet wird); 0 (Wasser): `PUSH AF`;
  sonst `LD DE,nn` / `PUSH DE`. Dann `LD HL` mit dem Code der vorigen Zeile (der nächsten Zeile
  des Bildschirms) und `JP (IY)`. Höchstens 65 Bytes.
- **Der Ring**: Bank 6, $C000-$EFFF; der Code jeder Zeile nach dem vorigen (wieder von vorn, wo
  die längste nicht mehr passen würde), sein Platz in `ln_lo` / `ln_hi` nach der Zeilennummer.
  Ein Bild braucht die 161 neuesten; eine neue Zeile nimmt den Platz einer ~256 Zeilen alten.
- **Die Farbe** (in Farbe: `colour_on`, Taste C): ein Block von 8 Zeilen hat eine Zeile
  Attribute, an seiner mittleren Zeile errechnet (`at_make`: Ufer-Felder grün, Felder mit Wasser
  cyan, die Straße weiß) und wie eine Zeile zu Code gemacht (`at_build`: `PUSH BC` grün,
  `PUSH AF` cyan, `LD DE,nn` / `PUSH DE`), 32 Plätze bei $F500 in Bank 6. Ein Bild führt sie
  zuerst aus (`at_go`, `at_rows`: eigene Blöcke); die obersten 16 Zeilen des Flusses sind schwarz.
- **Ein Bild** (`pic_draw`): Bank 6 an; sein erster Sprung wird gesetzt, wenn sich die Art des
  Bildes ändert (`at_kind`: in Farbe die Farbzeilen, sonst gleich der Fluss); BC $FFFF, AF 0; die
  Zeilen 0-159 über einen Block (`pp_rows`, beim Start gemacht: `LD SP` mit dem Ende der Zeile in
  Bildschirm A, `LD IY` mit dem nächsten Block, `JP (HL)`), der Code der Zeile schreibt sie und
  springt zurück. Dann `spr_draw`. Die Blöcke werden bei $6B00 gemacht und nach $F000 der Bank 6
  kopiert, wo sie laufen ($4000-$7FFF ist auf dem 128K gebremst).
- **Dekorationen** (`dk_gen`, beim Start, in Bank 1): für jede Breite (3, 4, 5, 6, 8, 10 Bytes)
  und 4 Verschiebungen (erster Punkt 0, 4, 8, 12 in seinem Wort; eine ungerade Verschiebung wird
  wie die nächste gerade genommen, 2 Punkte weiter links: `dk_find`) wird jede Reihe als Wörter
  gespeichert, schon auf jedes Ufermuster gelegt ($FF, 0, $DD, $77, $AA: das Muster AND die Maske,
  OR das Bild), 14 620 Bytes. Die Dekoration einer einfachen Zeile ist dann eine LDI-Kopie nach
  `rl_buf` (`dk_putb`), ein anderes Muster (das der blinkenden Zeile, $55) wird aus den Reihen
  $FF und 0 gerechnet. `dk_find` merkt sich die Reihe der letzten Dekoration (`dkc_*`): die Reihe
  der nächsten Zeile ist der nächste Block, gefunden über ihren Platz.
- **Einfache Zeilen** (`cq_make`, `cq_body`): zwei Ufer oder vier (eine Insel), die Wörter einer
  Dekoration in einem Uferabschnitt (`cq_deco`, `dk_putb`; `cq_bank` setzt sie als
  `LD DE,nn` / `PUSH DE`, die Wörter des Abschnitts zu beiden Seiten an Ort und Stelle, ohne
  Aufruf), oder über dem Wort eines Uferstücks (`dk_putbx`, `cq_bodyx`: dieses Wort wird in
  `cq_pieces` ersetzt, solange der Code der Zeile entsteht, `cq_fix` stellt es zurück; die geraden
  Ufer einer Insel `cq_bankb`), und eine schmale Insel, deren zwei Ufer in einem Wort liegen
  (`cq_bodyj`, `cq_join`: das Wort aus beiden nach `cr_masks`, das an einem Seitenanfang beginnen
  muss). Die Seite der Stücke nach der Phase der Zeile (`cq_hi4`, nach `rl_cache`).
- **Kosten**: in einem langsamen Bild der Code der Zeilen ~38 700 Takte und die Blöcke ~4 000;
  allein 15 `PUSH` je Zeile wären ~26 400. Eine neue Zeile ~5 300 Takte samt ihrem Teil des Spiels
  in einem langsamen Bild (~4 100 im Mittel): dort 4 neue Zeilen, fast immer alle mit Dekoration
  (ihre Wörter über `rl_buf`: die Bank der Dekorationen und die Bank des Rings liegen beide auf
  $C000; jedes ein `LD DE,nn` / `PUSH DE` im Code), und wieder eine Farbzeile.

## Sprites
- **Einträge** (`sprites.asm`): einer pro Objekt-Slot (`ds_obj`, aus `display`), einer pro
  Spieler (`spr_players`: Flugzeug, sein Geschoss, Panzer, Rakete des Hubschraubers, Granate),
  nur im Frame eines Bildes gefüllt (`display`), in der Reihenfolge des Zeichnens: erste Zeile,
  Zahl der Zeilen, Byte, Verschiebung (0-7), Breite und Bild.
- **Ihre Bilder** (`shapes_make`, beim Start): jede Zeile 1,5-mal so breit und um 0-7 Punkte
  nach rechts verschoben, ein Byte mehr pro Zeile. Einfache: 12 Punkte, nach der Parität des
  ersten Takts (2, 1, 2, 1… oder 1, 2, 1, 2…), 3 Bytes; doppelte 4 Bytes; vierfache 7. Die
  Zeilen der Objekte nach Größe (sm_map1, sm_map2, sm_map4: Zeile r der Formen des Cartridge auf
  j) in Bank 7: 168 einfache Zeilen × 16 Blöcke × 3 Bytes, 40 doppelte × 8 × 4, 80 vierfache × 8 × 7.
  Die Frames der Spieler ohne leere Zeilen oben und unten (`pl_make`, `pl_trim`) in Bank 3:
  207 Zeilen × 16 × 3, die Rakete × 8 × 4. Die Frames des Panzers mit Maske (seine Punkte und
  ihre Nachbarn) in Bank 4 (`tk_make`). Die Zeile des Geschosses auf 16 Arten in `bl_tab`, 2
  Punkte breit bei jeder Parität.
- **Nach Bild**: das Tanklager und das Flugzeug des Spielers immer nach dem Bild der geraden
  Takte (dem dickeren), der Ballon nach einem gemischten (die Seile dünn auf beiden Seiten:
  `sp_seta`, `ds_obj`); die Zeilen der Brücke gerastert mit $77 / $DD (`bd_make`), dunkler
  als die Straße.
- **Zeichnen** (`spr_draw`, bei $A000, beim Start aus Bank 4 kopiert): jeder Eintrag die Adresse
  seiner Zeile in Bildschirm A über `sd_rlo` / `sd_rhi`, seine Bank eingeschaltet (ein Objekt 7:
  das Bild über die Karte und `sd_base`; ein Spieler 6), dann nach Breite: 3 oder 4 Bytes pro
  Zeile über `POP` und OR, 7 per OR, die Jets 3 per XOR, der Panzer durch die Maske (AND, dann
  OR), die 3 Bytes des Geschosses aus Registern. Die Zeilen abwechselnd von links nach rechts und
  zurück (die ungeraden Zeilen der Bilder beim Start umgekehrt gespeichert, `zz_make`; die
  Richtung der ersten Zeile nach einem Bit ihrer Adresse): kein `DEC L` zurück zum Zeilenanfang.
- **Früher**: einfache wurden mit Registern verschoben (~225 Takte pro Zeile), doppelte und
  vierfache mit den Kollisionstabellen; dann wurden alle Bilder fertig verschoben (~18 300
  Takte in einem langsamen Bild), `POP` und Zeilenadressen aus einer Tabelle, keine Sortierung
  (die Reihenfolge ist fest), und die Zeilen abwechselnd: jetzt ~16 500 in einem langsamen Bild (die früher gezählten ~13 200 waren das Profil, das einen
  Teil davon mit den Labels des Starts benannte: `tools/symmap.py` lässt diese jetzt weg).

## Die Anzeige
`pn_frame` (nach jedem Frame des Spiels): die Positionen, die das Spiel geändert hat
(`pf_dirty`), nach einem Reset alle zu 10 je Frame; `char_put` setzt ein Zeichen von 12 Punkten
Breite an seine Stelle in Bildschirm A, 8 Zeilen ohne Schleife: ein gerades ab einem Byte
(`pn_wfont`, beim Start in Bank 3 breit gemacht, `pn_widen`, jeder Punkt zu 2, 1, 2, 1…), ein
ungerades ab der Mitte eines Bytes (`pn_wofont`: dasselbe, beim Start um 4 Punkte verschoben):
jede seiner Zeilen die nächste per `INC D`, das Ende des Zeichenfelds an seiner bekannten Stelle
(`panel_put.asm`, `PN_CROSS`; die Plätze der Zeilen Konstanten): ~820 Takte (~950 mit
berechneter Zeilenadresse, ~1 900 vor den gestreckten Zeichen). `needle_put` setzt die Tankanzeige-Nadel per OR und merkt sich die
20 Bytes darunter (`pn_under`); bewegt sie sich, setzt `needle_off` sie zurück (vorher wurden die
Zeichen der Skala neu gezeichnet: ~1 200 Takte weniger je Bewegung, ~3 400 am Rand eines
Zeichens). Die Nadel wird nur neu gezeichnet, wenn sie sich bewegt hat und nachdem das ganze
Panel gezeichnet ist (vorher abgenommen): die Zeichen, die sich ändern (Punkte, Brücke), liegen
nie darunter. In den Zeilen 160-191; keine Laufschrift, kein Logo.

## Der Ton
Alles auf dem AY (`src/ay_one.asm`, `src/sound_ay_noise.asm`, gemeinsam mit dem Ton von TS-Conf
und dem Next bei 3,5 MHz; die reinen Töne über `src/ay_tones.asm`, wie auf allen Rechnern):
POKEY-Kanal 1 (Startsignal, Ereignisse, Signal für wenig Treibstoff, Motor) auf A, 3 (Schüsse,
Bonusleben) auf C, 2 (Rakete des Hubschraubers, Explosionen) und 4 (Granate des Panzers) auf B,
2 vor 4. Das Rauschen des POKEY (der 17-Bit-Zähler: das Brummen des Motors, ein Absturz,
Explosionen, das Platzen einer Granate) ist das Rauschen des AY (das langsamste, Periode 31) über
einen tiefen Ton von 16 × (AUDF + 1): Rauschen nur, solange der Ton oben ist, so dass es etwa in
derselben Höhe brummt wie beim Atari. Die Rakete (der 4-Bit-Zähler des POKEY) ein Ton von 27 ×
(AUDF + 1) mit dem Rauschen: ein Summen. Nach jedem Spiel-Frame werden nur die geänderten
Register ausgegeben (`ay_out`, `ay_shown`).

## Start und Diskette
- **Die Diskette** (`tools/mktrd.py`): `RIVERRAI.B` (BASIC), `RIVERRAS` (der Tempotest,
  `tools/pndetect.py`: ein Frame, bei $8000 gezählt, 35 Takte pro Zählschritt), `RIVERRAI.C` (der
  128K-Build: das Programm, Bank 0 und der Code von Bank 4, gepackt von `lz_pack.lua`), `RIVERRAT`
  (der Turbo-Build, ebenso gepackt) und mit deinem ROM `RIVERRAI.D`. BASIC startet den Test: ein
  Zählerstand von 3 000 oder mehr (7 MHz und darüber) lädt `RIVERRAT`, sonst `RIVERRAI.C`. `.scl`
  oder `.trd`. Auf dem Band dasselbe: "Speed" (der Test), der 128K-Build, dann der Turbo-Build
  (`-DTAPE -DBUILD_TURBO`), bei 7 MHz oder mehr darüber geladen, sonst vom Laden des Cartridges
  des 128K-Builds übersprungen.
- **Entpacken** (`unpack.asm`): RIVERRAI.C wird unterhalb des Programmendes geladen; der
  Entpacker kopiert sich nach $6000 und entpackt zuerst Bank 0, dann das Programm über die Datei.
- **Das Cartridge** (`load_rom.asm`): über TR-DOS (#3D13): Laufwerk A, dann B, das Verzeichnis
  lesen, RIVERRAI.D (in beliebiger Schreibweise) nach $A000. Ein Diskettenfehler (keine
  Diskette, nicht formatiert) kommt ohne die Frage von TR-DOS zurück (sein Rücksprung ins BASIC
  wird abgefangen). Ohne die Datei eine Meldung, dann nach einer Taste noch einmal. Die
  Schrift des Betriebssystems, die es braucht, wird über Tabellen geladen, die erst gefüllt
  werden, wenn der Fluss läuft.
- **Das Band** (`tools/mktap.py`, gebaut mit `-DTAPE`): der BASIC-Lader (`CLEAR`,
  `LOAD "" CODE`, `RANDOMIZE USR`) und das gepackte Programm, wie auf der Diskette; das
  Cartridge vom Band (`load_tap.asm`: LD-BYTES des ROMs, der nächste Block 8192 Bytes lang, ein
  Header davor übersprungen). `tools/rom2tap.py` hängt dein ROM an ein Band, `tools/rom2trd.py` Während das Programm lädt, ist alles schwarz (`BORDER 0`, `PAPER 0`, `INK 0`, `CLS`, `POKE 23624,0`: auch das "Bytes:" unsichtbar); während es auf das Cartridge wartet, eine Meldung auf Blau ("Insert the cassette with the cartridge River_Raid.rom"), dann wieder schwarz bis zum ersten Bild (`PNTAPSHOT=Präfix` von `pncheck`: der Bildschirm alle 100 Frames).
  an eine Diskette (TRD oder SCL).
- **Die Arbeit des Starts**: die Bilder der Sprites, die Zeichen der Anzeige, die verschobenen
  Dekorationen, die Frames des Panzers, die umgedrehten ungeraden Zeilen der Bilder, die
  gerasterte Brücke; dann wird der Code von Bank 4 an seinen Platz gesetzt (`at_install`:
  `spr_draw`, der Farbcode, das AY-Rauschen), und zuletzt kopiert `lt_install` den Code, den der
  Start nicht braucht (`render_late.asm`: der Code der einfachen Zeilen, die Dekorationen auf
  einer Zeile, `sd_base`, `pl_base`), über den eigenen Code des Starts. Die Attribute von
  Bildschirm A sind bis zum ersten Bild schwarz.
  Das erste Bild setzt die Zeilen des Panels (weißes Papier); die des Flusses setzt `at_kind`
  ab dem nächsten (in Farbe bleiben die 16 Zeilen über dem Fluss schwarz).

## Geschwindigkeit
In Farbe, auf Xpeccy+s Pentagon und ZX Spectrum 128K (`pncheck`: Spiel-Frames pro Sekunde von 50,
Bilder pro Sekunde von 25; der erfundene Spieler kann nicht abstürzen; die Zeit des Starts zählt
mit):

| Lauf | Pentagon: Spiel | Bilder | Zyklen von 3 | 128K: Spiel | Bilder | Zyklen von 3 |
|---|---|---|---|---|---|---|
| der Attract-Modus, 3 000 Frames | 47,5 | 24,8 | 24 von 1 482 | 47,3 | 24,9 | 17 von 1 488 |
| ab Brücke 1, 9 000 Frames | 49,1 | 24,9 | 46 von 4 479 | 49,0 | 24,6 | 153 von 4 428 |
| ab Brücke 5, 15 000 Frames | 49,4 | 24,7 | 157 von 7 427 | 49,3 | 24,1 | 557 von 7 235 |
| ab Brücke 80, 30 000 Frames | 49,6 | 23,1 | 2 286 von 13 907 | 49,5 | 21,4 | 4 375 von 12 877 |
| `-stress` ab Brücke 80, 30 000 Frames | 49,3 | 19,5 | 6 610 von 11 818 | 49,5 | 17,6 | 8 938 von 10 589 |

Das Spiel hält das Tempo des Atari: was nicht in 2 Frames passt, geht in Zyklen von 3 (*Der
Zyklus*, oben). Verloren gehen die Frames der Zyklen von 2, die vor dem Wechsel zu Zyklen von 3
nicht passen. 24 Strecken der Brücken 1-20 (Seeds 1-24, je 18 500 Frames), der Pentagon: das
Spiel 50,0 Frames pro Sekunde (173 verloren), 24,8 Bilder pro Sekunde, 3 828 Zyklen von 3 von
220 211, 30 Bilder mit Naht und 18 mit fehlendem Sprite; der 128K: 49,9 (603 verloren), 24,3,
13 240, 470 und 222. `tools/routes.sh` spielt die Seeds 1-27 ab Brücke 1: eine Änderung wird über
alle gemessen, nicht über eine Strecke.

Ein Zyklus von 3 kommt, wo der Fluss mit voller Geschwindigkeit läuft (4 neue Zeilen pro
Zyklus), mit Dekorationen und vielen Objekten zugleich; seine Arbeit sind ~158 700 Takte (drei
Spiel-Frames und ein Bild), ein Zyklus im Mittel ~145 900 samt der Wartezeit vor dem Bild. Nach
Routine (`PNOVER`, `PNPROF`, der Pentagon, dieselben 24 Strecken):

| Routine | ein Zyklus von 3 | im Mittel |
|---|---|---|
| der Code der Zeilen (der Fluss) | 38 000 | 37 000 |
| `spr_draw` | 15 600 | 13 400 |
| `collide` | 8 300 | 3 700 |
| die Wartezeit vor dem Bild | 7 800 | 9 000 |
| `dh_pf` (die Spieler gegen den Fluss) | 6 800 | 4 500 |
| `cq_bodyp` | 5 000 | 2 200 |
| `display` | 4 400 | 3 700 |
| die Blöcke zwischen den Zeilen (`pp_rows`) | 4 000 | 4 000 |
| `move_objects` | 4 000 | 2 500 |
| `dh_lists` | 3 100 | 2 200 |
| `draw_line` | 2 600 | 1 100 |
| `ds_obj` | 2 500 | 2 000 |
| `sound_driver` | 2 200 | 1 500 |
| `scroll_objects` | 2 200 | 900 |
| `cq_make` | 2 200 | 800 |
| `rl_make` | 2 100 | 900 |

`test_ghost` des Test-Builds sind ~340 Takte je Bild, die das Spiel nicht hat. `PNCYC` (Frames,
Arbeit und Warten jedes Zyklus) und `tools/cycles.py` vergleichen zwei Builds Zyklus für Zyklus
im selben Spiel.

[../CODE.de.md](../CODE.de.md)): die Kantenprüfung eines Objekts hält pro Slot das schmalste
Wasser auf seinen Zeilen (`es_tab`: beide Lücken, seine Breite), auch während es am Ende des
Flusses abgeschnitten ist, und läuft nur dort, wo das Spiel sie liest (`moveObjects`: jeden
zweiten Frame eines Objekts, wach; so auch der C++-Port), der Panzer auf der Uferstraße hält die
Uferlücken auf seinen Zeilen und sein Ergebnis, solange er steht (als seine erste berührende
Zeile, also auch am Ende des Flusses abgeschnitten), keine Kollisionen mit Explosionen (das Spiel
reagiert auf keine; so auch der C++-Port), die Zeilen von Flugzeug und Panzer gegen den Fluss in
einer eigenen kurzen Schleife, Raketen und Geschosse als ein Rechteck, Objekte über allen drei
Sprites überspringen ihre Kollisionstests (`.lmin`), die Zeilen der Sprites abwechselnd (oben),
die Farbzeilen vor den Flusszeilen; die Reihen der Dekorationen aus der letzten gefunden und in
die Wörter einer einfachen Zeile gesetzt (auch über das Wort eines Uferstücks), schmale Inseln
als einfache Zeilen, die Zeichen des Panels vorab verschoben und die Nadel über die Bytes unter
ihr abgenommen.

Seitdem: die Reihen der Dekorationen werden auf die Ufermuster gelegt gespeichert und per LDI
kopiert, die nächste wird über den Platz der letzten gefunden, die Uferabschnitte daneben ohne
Aufruf; die Wörter des Wassers sind `PUSH AF` (0); die Zahlen der Leiste werden erst mit dem
verglichen, was schon auf dem Bildschirm steht; die Schleife der Farbzeilen über DJNZ; die Enden
der Sprites in `dh_lists` ausgerollt.

## Der Build für den ZX Spectrum 48K (in Arbeit)
`BUILD_48K` (`cfg.inc`: `PN_48K`, `PN_ONE_SCREEN`, `PN_SPR_PLAIN`, `PN_DECO_PLAIN`; `make z48`,
`make tap48`): die Sprites des Turbo-Builds (unverschoben, beim Zeichnen verschoben) und der
eine Bildschirm des 128K-Builds, in 48K ohne Paging: die Bänke 5, 2 und 0 fest, die
`BANK`-Makros leer. In Farbe wie auf dem 128K (die Attribute in Blöcken zu 8 Zeilen:
`colour48.asm`; C schwarzweiß, das Papier des Flusses weiß), der Ton des AY wie auf dem 128K.

- **Speicher.** Die Seite $8000 hält das Programm (`render48.asm`, `panel_put.asm`,
  `spr_plain.asm`, der späte Code), die Karten der Objekte, die IM-2-Tabelle, die Bilder der
  Sprites (`u1`, `u2`, `u4`, `ppl`, `pmis`, die Frames des Panzers); Bank 0 das Spiel. Doppelt
  gehaltene Daten fielen weg: die ungeraden Zeilen des Flugzeugs (es ist immer gerade), die
  Zeilen des Panzers (im Bildschirm für `tk_make` gebaut), der Überhang der Frames des Panzers
  (77 Zeilen), `sx_dot` (aus `rl_dots` berechnet: `sx_get`), die Ausrichtungslücke der
  IM-2-Tabelle. Der Ton des AY (~1 000 Bytes: sein Code ~530, `ay_fpal` 256, der Code des
  Rauschens 168) kam zurück, als der Ring 16 Slots weniger brauchte (unten): `ay_fpal` in den
  unteren Variablen, der Code des Rauschens dahinter ($5EC0, von `start` dorthin kopiert; der
  Platz des Stacks 128 Bytes, 64 die meisten gesehenen: PNSPLOW, PNFREE), `ay_fntsc` (nicht
  benutzt) über den Slots bei $5B00 gebaut, bevor es sie gibt. Danach frei: 13 Bytes und ein
  Slot. Die in den langen Läufen nie beschriebenen Stücke des Atari-RAMs (PNFREE: $60CC-$60FF,
  $64C6-$64FF, $6557-$65FF, $7040-$70FE) halten 8 Slots, `rq` und seine Variablen;
  `start_attract` löscht die Seiten $6000, $6500 und $7000 (`clear_atari_vars`, die des Panels)
  vor `spans_clear`, also darf nichts, was dort liegt, danach noch gebraucht werden (der Code
  des Rauschens ging dort verloren). Der Code der Farben (`colour48.asm`, mit dem von
  `main48.asm`) wird beim Start in die Daten der Cartridge kopiert, die das Spiel nie liest
  ($B500-$B7F3), ihre Tabelle `AK` bei $B800.
- **Das Bild.** Ein Ring des Codes der Zeilen, wie auf dem 128K, aber kürzer (`cl_gen`, aus
  `rl_buf` nach `rl_draw` und `pd_put`): von rechts 15 `PUSH`, dann `JP (IY)`; $0000 per
  `PUSH AF`, $FFFF per `PUSH BC` (AF, BC so, solange das Bild gezeichnet wird), das erste andere
  Wort der Zeile einmal in DE und `PUSH DE`, der Rest über HL: `LD HL,nn` oder `LD H,n` /
  `LD L,n`, wo sich ein Byte änderte. Gezählt an 718 Zeilen im Spiel: 207,9 Takte pro Zeile
  gegen 225,5 im Code des 128K (`LD DE,nn` / `PUSH DE` und sein `LD HL,nn` / `JP (IY)`); der
  Gewinn ist vor allem der Platz. `cl_gen` ~165 Takte pro Wort (das Wort in B, C, die Wörter von
  DE und HL in seinen eigenen `CP`s, die `JR`s zu ihren Ladern nach dem Laden umgestellt: so
  schnell wie mit ihnen in Variablen, 8 Plätze mehr; ein kurzer Weg für ein Wort wie das vorige
  war langsamer: es gibt wenige). `cl_make` legt ihn an die nächste Stelle des Rings (die Stücke
  von `rv_regs`, 32-Byte-Einheiten: die Seite $8000 bis zu den Daten der Cartridge, das
  freigewordene `ov_exp4` bei $6600, die Seite von `pd_edge`, das Ende von Bank 0, $5B00, die
  freien Bits des Atari-RAM), über `cl_tmp`, wo dem Stück `CL_MAX` (62) Bytes fehlen; `cl_drop`
  macht aus den ältesten Zeilen, deren Code überschrieben wurde, `cl_black` (15 `PUSH BC`), und
  `CL_AGE` (240) hält sie unter 256. Die Reihen des Flusses nur ab `RV_TOP` (16), die oberen 16
  schwarz; eine Zeile 16 Zeilen später zu Code gemacht (`RQ_LAG`), ihre Farbe und Dekoration in
  `rq` behalten (16 Einträge zu 8 Bytes). `pic_draw` → `rv_draw` → `rv_rows`: seine Schleife in
  den anderen Registern (der Code der Zeilen benutzt sie nicht): HL' das Ende der Reihe im
  Bildschirm, DE' ihre Zeile in `ln_lo`/`ln_hi`, B' die übrigen Reihen; jede Reihe der Code
  ihrer Zeile per `JP (IX)`, SP aus HL', zurück per `JP (IY)` (AF' hält $0000): 116 Takte pro
  Reihenschritt (131 mit dem Bildschirm in IX und der Zeile im Code der Schleife selbst); der
  INT (`int48.asm`) stellt nur die 2 Bildschirmbytes unter SP wieder her. Die verschobenen
  Seiten der Kollisionen (`HT_LO`, `HT_HI`) sind auch die vierfachen Bilder von `spr_plain` (die
  Brücke): einmal dem Ring gegeben, zeichneten sie die Brücken schwarz; sie sind nicht im Ring.
- **Die Sprites** werden zwei Reihen auf einmal gleich nach den zwei des Flusses gezeichnet
  (`co_run` in main48.asm): jeder Sprite (`spr_one`) auf seinem eigenen kleinen Stack (`CO_STK`,
  `CO_SN` 3 zugleich, ein vierter wartet auf einen), gibt vor einer geraden Reihe zurück
  (`co_yield`, in den Reihenschritten von `spr_plain.asm`; weiter per `co_resume`), so dass der
  Strahl zwischen den Reihen des Flusses und seinen eigenen höchstens zwei seiner Reihen
  erwischen kann, nie ein Stück davon. Ihre Reihenfolge ist die des 128K (`rv_draw` listet sie
  in `CO_LST`: die Plätze der Objekte in der Reihenfolge von `spr_tab`, Kugel, Rakete und
  Granate vor dem ersten Objekt nicht über ihnen, der Panzer nach dem letzten nicht unter ihm,
  das Flugzeug zuletzt), und jedes Reihenpaar zeichnet die eingeschalteten in dieser Reihenfolge
  (`co_tab`, nach ihren Plätzen), die dort startenden darunter, so dass dort, wo sie sich
  überdecken, derselbe oben ist (die Bilder des 128K: 0 abweichend). `co_sort` legt sie einmal
  pro Bild in `co_sq` nach den Paaren ihrer ersten Reihen (`co_scan`, das bei jedem Start den
  nächsten suchte: 2 600 Takte pro Bild, jetzt 1 200). Reihe für Reihe: 15,0/12,3/11,2/9,4
  Bilder pro Sekunde (der Start, die Brücken 1, 20, 50), zwei auf einmal 18,6/15,3/13,9/11,6,
  jetzt 20,4/16,5/14,9/12,5; jeder Sprite nach den Reihen des Flusses bis zu seiner letzten (ein
  ganzes Stück fehlte, wenn der Strahl dazwischen kam: 3,9 Reihen pro Bild bei Brücke 20)
  25,0/22,1/19,9/17,1. Jetzt fehlt ~1 Reihe pro Bild ein Frame lang (1,9–2,3 % der Reihen der
  Sprites). Bei Brücke 20 die Arbeit der Liste ~14 000 Takte pro Bild (der nächste startende 1
  700, der Gang 4 000, die Starts 2 600, die Enden 900, `co_run` 3 500, `co_sort` 1 200), die
  Stack-Wechsel ~3 700.
- **Der Strahl.** Das Bild beginnt nach dem Spielteil des Frames (das Warten des 128K-Builds,
  um die Sprites verkürzt, `PIC_TOPW` (16 Zeilen) später), seine erste Zeile ~16 700–35 700 Takte
  nach dem INT; der Strahl liest Zeile r bei 14 340 + 224 r (Zeile 16 bei 17 924). Eine Zeile muss
  geschrieben werden, nachdem der Strahl sie gelesen hat und bevor er sie wieder liest: das Ende
  des Bildes höchstens ~119 600 Takte nach dem INT. Ein Bild dauert im Mittel ~93 000–111 000
  Takte, bis ~131 000 (der Fluss ~80 000, die Sprites der Rest: ~2 400 je Sprite, ~730 davon vor
  der ersten Zeile; die Reihenfolge von `rv_draw` ~2 600), also holt der Strahl die schweren unten
  ein, das wird einen Frame später gezeigt (zerrissen): 39–59% der Bilder auf den ersten Brücken,
  98–99% ab den Brücken 50–80, im Mittel ab Zeile ~130–141 (mit dem Fluss ab Zeile 0: 74–99%). Mit
  abgeschalteten Interrupts im Bild gehen die INTs darin verloren: das Spiel ~35–43 seiner Frames
  pro Sekunde. Der Ton (`ay_frame`, vor dem Bild) lässt es ~1 000 Takte später beginnen: ~7% mehr
  Bilder zerrissen. All das mit den Slots der Zeilen, vor dem Code der Zeilen; mit dem Code der Zeilen das Spiel 49,1-49,6 seiner Frames pro Sekunde, 25,7-27,1 Bilder (der Start, Brücken 1 und 20).
- **Kein Warten nach einem Bild.** Die Daten eines Bildes (`spr_tab`, `rd_top`: eine Kopie zum
  Zeichnen, gemacht von `display`; die Frames während des Bildes führen nur `collide` aus) macht
  das Frame des Spiels danach (`PIC_NEED`): eine Kopie, gelesen, solange das Bild gezeichnet
  wird. Die Frames kamen nur von den INTs, deshalb wartete m48, wenn das Frame des letzten INT
  schon gelaufen war, auf den nächsten (~6 000 Takte pro Bild). Jetzt führt m48 dieses Frame
  sofort aus (keines fällig, keines im Voraus), und der INT danach führt keines aus
  (`ih_ahead`): das Spiel höchstens ein Frame vor seinen INTs, so viele Frames wie INTs (582
  Bilder in 1 500 Frames bei Brücke 20, jetzt 594). In den kurzen Läufen wirkt das Spiel
  langsamer (48,3 in 1 500 Frames): die Initialisierung beim Start, ~54 Frames, läuft mit
  abgeschalteten Interrupts (PNMISS).
- **Angesehen, nicht übernommen** (Brücke 20, Takte pro Bild). Die Frames des Spiels ~50 000
  (nach der Zeit: 49,6 pro Sekunde, wie viele Bilder auch immer), breit verteilt: die
  Kollisionen ~15 000 (die Slot-Schleife von `collide` ~5 800, `dh_lists`, `dh_pf`,
  `dh_sprites`, `dh_obj`), kein Befehl über ~250; der Zeiger der Form (`ds_rowp`) nur dort
  gemacht, wo er gelesen wird, sparte ~150 (und kostete einen Platz im Ring). Die Farben
  (`ak_batch`, bei jedem verschobenen Block, dann ~15 000): 4 800 mit den Stücken direkt in
  `ak_wfill` per `JP (IY)` (6 100 mit einem Aufruf und selbstmodifizierten Sprüngen pro Stück);
  `PUSH`s halbierten nur die 330 Takte der Zellen von ~900 einer Reihe (der Rest die 5 Stücke),
  ein Code pro Block wie auf dem 128K 1–2K Bytes. Ein Sprite-Wechsel (~200 Takte) behält BC, HL,
  IX, IY: alle vier leben danach, außer IX bei der Kugel. Keine gemachte Zeile ist ganz Land
  (die Reihen auf `cl_black`: das Auffüllen des Flusses nach einem Absturz und beim Start). Der
  Spielraum des Rings (PNRING, 3 000 Frames): die älteste gezeichnete Zeile 158 Zeilen alt, die
  jüngste überschriebene 176/176/162 ab den Brücken 1/20/50: 4 Zeilen Spielraum.
- **Gegen die Bilder des 128K geprüft** (`check48`): der Lauf des 128K schreibt die 144 Zeilen
  jedes Bildes (die Farbe jedes Punktes, wie sie zu sehen ist: die Tinte, wo ein Punkt an ist, das
  Papier, wo er aus ist, keiner in einer Zelle, deren Tinte ihr Papier ist) und seinen Frame
  (`PNPICROWS`), der Lauf des 48K vergleicht dieselben Frames (`PNPICCMP`; `PNPICALL`,
  `PNPICDIFF`, `PNPICAT`: die verschiedenen Frames, ihre Bilder); der des Turbo-Builds auch
  (`check-turbo`). Er fand das Muster der Brücke: das des 128K war das des Bildschirms, das des 48K
  und des Turbo-Builds bewegte sich mit dem Bild (2 Punkte daneben bei Brücken auf einem
  ungeraden Takt: jetzt verschiebt es `bd_make`), und die Maske des Panzers: die des 128K endete
  an seinen 3 Bytes, der Punkt links von Bit 7 nicht gelöscht (jetzt 4 Bytes, das erste das Byte
  links davon). Jetzt 0 verschiedene Frames.
- **Zuerst versucht:** der Fluss auf dem Bildschirm gehalten und dort verschoben (die neuesten 8
  Zeilen in `rcl`, die Hintergründe der Sprites gesichert und zurückgelegt): ~545 Takte pro Zeile
  mit Lesen und Schreiben des Bildschirms, ~10 Bilder pro Sekunde, zerrissen in der Mitte; die
  Zeilen gepackt im Ring (Läufe von Ufer- und Wasserwörtern): bis 3 278 Bytes für 161 Zeilen, kein
  Platz mit dem AY. Ein Bild zuerst zu fester Zeit nach dem INT: der Riss ~10 Zeilen tiefer, aber
  5–8% weniger Bilder (die Wartezeit leer).
  Das Bild 1 000 oder 2 000 Takte früher begonnen (`PIC_TOPW` kleiner): 2 911 oder 2 684 von
  7 300 zerrissen statt 3 286, aber 86 oder 1 377 begannen, bevor der Strahl Zeile 16 passiert
  hatte (die Schätzung des Wartens liegt bis ~5 000 daneben). Das Flugzeug gleich nach seinen
  Zeilen, wie der Panzer: genauso viele zerrissen. Die Zeilen, die schon auf dem Bildschirm stehen
  (ein Bild gegen das davor): nur 12%.
- **Gezählt, nicht gebaut:** der Slot der nächsten Zeile in den 2 freien Bytes des Slots statt
  nachgeschlagen: 506 Takte pro Zeile statt 502 (sein Zeiger über den Speicher gesichert und
  geladen); die Schleife der Zeilen nach Zeichenzeilen ausgerollt (nur `INC IXH`, `INC IYH`): ~19
  Takte pro Zeile, ~2 500 pro Bild, aber ~500 Bytes Code; das Vorbereiten der Sprites und die
  Reihenfolge von `rv_draw` kürzer: ~1 000 pro Bild. Die IM-2-Tabelle im ROM ($FF ab $386E, I $39,
  ein JR bei $FFFF): 257 Bytes, aber nicht auf den ROMs der Klone.
- **Das Band** (der 48K-Teil von `unpack.asm`): BASIC lädt die Datei bei $6000; der Strom von
  Bank 0 wird zuerst entpackt, dann lädt `load_rom` das Modul bei $A000, dann wird der Strom des
  Programms (in der Datei unter $8000, seine eigene Ausgabe erreicht ihn nie) über den 6502-Code
  des Moduls entpackt.

## Versucht und verworfen
- **Zwei Bildschirme** (in B zeichnen, während A gezeigt wird, Umschalten beim INT): so war der
  Port früher. Ab Brücke 5: 23,1 Bilder und 45,9 Spiel-Frames in der Sekunde; ein Bildschirm
  damals: 23,2 und 46,1. Das war bei 3,5 MHz; der
  Turbo-Build hat zwei Bildschirme (oben): bei 7 MHz kostet der Strahl mehr.
- **Zeichnen im INT** nach einem festen Warten von ~25 000 Takten: 21,8 und 43,4.
- **Den Code neuer Zeilen während des Wartens machen**: eine Zeile braucht 4 000-9 500 Takte,
  und nichts sagt, wie viel vergangen ist, also passen höchstens 2 Zeilen, und ~10 000 werden
  trotzdem gewartet.
- **spr_draw während des Wartens vorbereiten** (Adresse, Bild und Bank jedes Sprites in eine
  Liste): 6 100 Takte für 3 100 weniger Zeichnen, und schwere Bilder begannen zu spät.
- **Die Sprites nach Zeilen sortieren**: die feste Reihenfolge (die oberen zuerst) passt genauso
  zum Strahl und kostet nichts.
- **Die Arbeit über die nächsten Frames verteilen** (ein Teil des Bildes später gezeichnet):
  nicht nötig; die Arbeit selbst muss weniger werden.
- **Den Code einer schon früher gemachten Zeile wiederverwenden**: benachbarte Zeilen
  unterscheiden sich im Muster des Ufers; gleiche wie 2-4 Zeilen davor nur in 13-20% der Fälle.
- **Ausgerollte `PUSH` der Abschnitte** (Einsprung über ein berechnetes `JR`): die meisten
  Abschnitte sind 1-3 Wörter, also wurde es langsamer.
- **Leere Zeilen der Sprites für die Kollisionen abschneiden**, pro Frame oder nach dem größten
  Frame: langsamer, als sie zu prüfen.
- **Blaues Wasser** (Papier 1): die Stufen der Attribute entlang des Ufers fallen zu sehr auf.
- **Die Warte-Formel enger**: die langsamen Bilder haben schon das kleinste Warten; sie würde nur
  die zu frühen Starts (oben) seltener und die schnellen Bilder schneller machen.
- **Die Reihen der Dekorationen als Code** (fertige `LD DE,nn` / `PUSH DE`, per LDI in den Code
  der Zeile kopiert statt gebaut): aus Bank 1 in den Ring in Bank 6 lässt sich nicht direkt
  kopieren, darum wurde der Ring in Seite $8000 verlegt (unten). Nur Breite 10 (ein Berg): das
  langsamste Bild einer Route auf den Brücken 1-10 von 2 012 auf 1 718 Takte darüber; alle Breiten
  (als Daten nur die Reihen $FF und 0: 14 620 → 5 848 Bytes): im Rauschen. In den langsamen
  Bildern ist die Dekoration meist Breite 3, 2 Wörter je Zeile: ihre Kopie kostete wenig.
- **Eine Dekoration für jedes der 3 Ufermuster fertig gehalten** (ihre Wörter oder ihr Code):
  18 000 oder 36 000 Bytes statt der 12 000 aus Masken und Bildern jetzt (in Bank 1 sind ~4 300
  frei).
- **Die Antwort von `cq_deco` für die nächste Zeile behalten**: ~230 Takte je Zeile, und ihr
  Schlüssel (die Wörter der Dekoration und der Ufer) nur bei 44% gleich: die Ufer der Insel
  verlaufen schräg.
- **`ds_edge_test` probiert zuerst die Lücke, in der das Objekt zuletzt war**, das schmalste
  Wasser jeder Lücke erst wenn nötig: die Zeilen von Lücke 1 blieben zurück, und der Fall am Ende
  des Flusses abgeschnitten (der auf sie baut) ging verloren: langsamer.
- **Der Ring der Zeilen in Seite $8000** (die Fabrik der Zeilen, ihre Tabellen und der Farbcode in
  Bank 6, der Code der Leiste in Bank 3, `spr_draw` in den Banken 4, 3 und 7 an derselben
  Adresse): Bankwechsel und der Weg zu den Tabellen der Bank 0 kosten 200-300 Takte je neue
  Zeile; über 27 Routen der Brücken 1-10 33 langsame Bilder gegen 27, zusammen 100 100 Takte
  darüber gegen 83 400. Zurückgenommen.
- **Die Reihe einer Dekoration direkt aus Bank 1** in den Code der Zeile: die Kopie nach `rl_buf`
  kostet 32 Takte je Wort; Bankwechsel und die Platzrechnung je Zeile kosten mehr.
- **Die Antwort von `cq_make` für die nächste Zeile**: in den schwersten Bildern der Brücken 1-10
  hat keine von 71 Zeilen die Zahlen der vorigen wiederholt (die Ufer laufen schräg).
- **`cq_body` beschleunigen** (Abschnitte ausrollen, Muster und Seite der Stücke einmal je Zeile in
  den Code schreiben, Tabellen statt Arithmetik): in den langsamen Bildern haben seine Abschnitte
  0-1 Wort (die Dekoration nimmt das Ufer ein), und was eine Zeile gewinnt, kostet die
  Vorbereitung.
- **LDI in `cq_bank`** (der Code der Wörter vorab ausgelegt): ~300-450 Takte im schwersten Bild,
  und das Wort eines Uferstücks unter einer Dekoration verschiebt die Wortgrenzen je Zeile.
- **Sprite-Bytes über leeren schreiben statt OR**: 77 % sind es, aber ganz über leeren Bytes liegen
  nur 3,3 Sprites von 8,3 in einem langsamen Bild: ~1 100 Takte bestenfalls, ohne die Prüfung.
- **Die AY-Register nur bei geändertem POKEY rechnen**: er ändert sich in 96 % der Frames der
  langsamen Bilder.
- **Arbeit des ersten der zwei Frames nur fürs Bild**: es gibt keine: die Sprite-Einträge entstehen
  nur im zweiten, display des ersten Frames sind nur Kollisionen, die Farbzeile entsteht einmal je
  Block.
- **Kollisionen** (`display`, `dh_pf`, `dh_obj`, `dh_lists`: ein Viertel eines langsamen Bilds) und
  **`ds_edge_test`**: gleichmäßiger Code, Zeit nach der Zahl der Objekte und ihrer Zeilen (+4 200
  in einem Bild: ein Objekt am Ufer, seine engsten Lücken werden über die neuen Zeilen
  nachgerechnet, dann jede Zeile nach den Zahlen der Linie): nichts zu streichen.
- **Wörter nicht ausgeben, die schon auf dem Bildschirm stehen** (ein zweiter Code je Zeile: die
  Wörter, die sich von der Zeile 4 früher unterscheiden): 67 % der Wörter eines langsamen Bilds
  stehen schon (13 700 Takte bestenfalls), aber ein Sprung kostet 27 Takte
  (`LD HL,-n` / `ADD HL,SP` / `LD SP,HL`: der Code einer Zeile kennt seinen Platz nicht), Zeilen,
  die Sprites berühren (die Hälfte), gehen ganz (bleiben 5 100), und der zweite Code, das Markieren
  der Sprite-Zeilen und die Wahl kosten ~4 600-6 600: es bleibt nichts, und für seine 4-7K ist
  kein Platz.
- **Ein Bild alle 3 Frames, wo es nicht reicht, das Spiel wartet nicht**: das Spiel liefe dem Bild
  davon, und das holte es nicht mehr ein.
