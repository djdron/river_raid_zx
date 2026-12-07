# River Raid auf dem Pentagon 128 — Notizen

[English](NOTES.md) | [Русский](NOTES.ru.md) | [Українська](NOTES.uk.md) | Deutsch | [Polski](NOTES.pl.md) | [Italiano](NOTES.it.md) | [Español](NOTES.es.md) | [中文](NOTES.zh.md) | [日本語](NOTES.ja.md)

Wie der Pentagon-Port gemacht ist und was sich unterwegs gezeigt hat, mit Zahlen. Das Spiel
(seine Logik, der Flussgenerator, die Platzierung der Objekte und die Kollisionen, der
Soundtreiber) ist der Code, den alle Ports in `src/` teilen: was darüber herausgefunden wurde,
steht in [next/NOTES.de.md](../next/NOTES.de.md) des Next. Hier: was dem Pentagon eigen ist
(`src/pentagon/`). Die Routinen einzeln stehen in [CODE.de.md](CODE.de.md).

## Der Rechner, wie er benutzt wird
- **Prozessor**: ein Z80 mit 3,5 MHz, 71 680 Takte pro Bild (320 Zeilen zu 224). Keine
  Contention auf dem Pentagon: jede Bank ist so schnell wie jede andere. Keine Z80N-Befehle.
- **Speicher**: $4000-$7FFF ist immer Bank 5 (Bildschirm A, dann die Variablen, der Stack und das
  RAM des Atari bei $6000), $8000-$BFFF immer Bank 2 (das Programm, das Cartridge bei $A000);
  nur $C000-$FFFF wechselt: Bank 0 (das Spiel), 3 (der Code der Flusszeilen), 7 (die Bilder der
  Objekte und ihre Karten), 6 (die Bilder der Spieler, die Zeichen der Anzeige). Eine Bank wird
  eingeschaltet, indem ihr ganzer $7FFD-Wert an Ort und Stelle geschrieben wird (`BANK n`: das
  48K-ROM, Bildschirm A, Bank n): nichts merkt sich, welche Bank drin ist.
- **Der Bildschirm**: nur Bildschirm A. Bildschirm B (Bank 7) wird nie gezeigt: sein Speicher
  hält Sprites.
- **Interrupts**: IM 2 (die Tabelle bei $5B00, ein JP bei $5C5C). Sie sind die ganze Zeit aus,
  außer bei dem `EI` / `HALT`, mit dem der Zyklus jedes Bildes beginnt; der INT beendet nur
  diesen HALT (`irq` ist ein `RET`).

## Der Zyklus (`main_frame`)
Ein Bild alle 2 Bilder des Spiels:

1. `EI`, `HALT`: der INT, mit dem der Zyklus beginnt.
2. Der Rest des Bildes des letzten Bildes (`gf_c`: `vbi`, `pn_frame` die Anzeige, `ay_frame` die
   Töne).
3. Der Anfang des nächsten Bildes (`gf_a`: `read_input`, `prepare`, `display`).
4. `pic_sort` (die Sprites nach ihren Zeilen), eine Wartezeit (unten), dann `pic_draw`: das Bild
   des Bildes davor, in Bildschirm A, die Interrupts aus. Es endet nach dem nächsten INT, der
   nicht angenommen wird.
5. Der Rest dieses Bildes (`gf_b`: `main_loop`; `gf_c`).
6. Das Bild des nächsten Bildes (`gf_a`: sein `display` setzt die Einträge der Sprites, `spr_on`;
   `gf_b`), dann `pic_start`: das Bild ist fertig.

Dauert die Arbeit länger als 2 Bilder, wartet der HALT auf den INT danach: das Bild hat 3 Bilder
gebraucht, und das Spiel läuft entsprechend langsamer.

## Hinter dem Strahl zeichnen
Auf dem Pentagon von Xpeccy+ liest der Strahl die Bildschirmzeile r ab 17 990 + 224 r Takten
nach dem INT, 128 Takte lang. Eine Zeile darf geschrieben werden, sobald der Strahl sie gelesen
hat, und muss fertig sein, bevor er sie ein Bild später wieder liest: jede Zeile hat ein Fenster
von einem Bild. Der Fluss wird von oben nach unten gezeichnet (~290 Takte pro Zeile: langsamer
als die 224 des Strahls, er holt also nie auf), dann die Sprites, nach ihren ersten Zeilen
sortiert (unsortiert kann ein weit oben gezeichneter Sprite, der zuletzt kommt, die Frist seiner
Zeile verpassen). `PNBEAM` schreibt die Schreibvorgänge jedes Bildes nach Zeilen auf, und
`tools/beam.py` rechnet aus, welche Startzeiten passen: jedes Bild der Läufe passt zu einem Start
von ~21 100 bis ~37 600 Takten nach dem INT.

Auf einem Spectrum sagt nichts die Zeit an, also wird die Wartezeit vor dem Zeichnen aus dem
berechnet, was davor kam: `display` kostet etwa 9 500 + 1 750 Takte pro Sprite des Bildes
(seine Sprites), und die Wartezeit füllt den Rest bis `PIC_AT` auf (24 000 Takte; ein ganz
schwarzes Bild 2 500 mehr: seine Zeilen sind schneller als der Strahl, also entscheidet die
letzte Zeile). In einem Frame des Neustarts werden keine Sprites gezählt: seine Anzeige macht
keine ihrer Arbeit (die Einträge der Spieler bleiben, wie sie waren). Ein ganz schwarzes Bild
hat keine Sprites, und danach macht eine Schleife es länger als ein Frame (`PIC_BLACK_PAD`),
damit es wie die anderen den nächsten INT passiert: auch die Zyklen eines Neustarts dauern 2
Frames, nicht 1 (das Spiel wird nicht schneller, solange der Bildschirm schwarz ist). Außerhalb
seines Fensters: 0 von 1 499 Bildern im Attract-Modus, 0 von 7 499 ab Brücke 5 und von 14 999
ab Brücke 80 ohne Abstürze, 1 von 7 499 ab Brücke 80 mit häufigen Abstürzen (ein schweres
Frame: sein Bild 141 Takte zu spät). In den langsamen Bildern beträgt die Wartezeit im Schnitt
~2 200 Takte; in den schweren keine.

## Der Fluss
- **Das Bild einer Zeile** (`render_line`, bei `push_line`): `rl_make` nimmt die Zahlen der Zeile
  (ihre Wasser- und Uferlücken, spans.asm, wie bei TS-Conf) und ihre Muster nach ihrem Platz
  (`drot`: das Ufer, die Kante, das Wasser); `rl_draw` zeichnet ihre 30 Bytes in einem Durchgang
  von links in `rl_buf`, Abschnitt für Abschnitt (`rl_run`: die ganzen Bytes eines Abschnitts
  und seine maskierten Enden); die Zeile einer Dekoration kommt darüber (`pn_deco`,
  `rd_c0`-`rd_c3`).
- **Ihr Code** (`cl_line`): von rechts, ein Wort wie das in DE: `PUSH DE`; $FFFF (schwarz):
  `PUSH BC` (BC ist $FFFF, während das Bild gezeichnet wird); sonst `LD DE,nn` / `PUSH DE`. Dann
  `LD HL` mit dem Code der Zeile davor (der nächsten Bildschirmzeile) und `JP (IY)`. Höchstens 65
  Bytes.
- **Der Ring**: Bank 3, $C000-$FEFF (16 128 Bytes); der Code jeder Zeile nach dem davor (wieder
  vom Anfang, wo der längste nicht mehr passen würde), sein Platz in `ln_lo` / `ln_hi` nach ihrer
  Nummer. Ein Bild braucht die 161 neuesten; eine neue Zeile nimmt den Platz einer ~256 alten.
- **Das Bild** (`pic_draw`): Bank 3 drin, BC $FFFF; die oberste Zeile schwarz; die Zeilen 1-159
  je ein Block (`pp_rows`, beim Start gemacht: `LD SP` mit dem Ende der Zeile in Bildschirm A,
  `LD IY` mit dem nächsten Block, `JP (HL)`), der Code der Zeile schiebt die Zeile und springt
  zurück. Dann `spr_draw`.
- **Kosten**: in einem langsamen Bild der Code der Zeilen ~38 600 Takte und die Blöcke ~4 500;
  allein 15 `PUSH` pro Zeile wären ~26 400. `PUSH BC` für Schwarz brachte den Code der Zeilen von
  ~40 200 herunter.

## Sprites
- **Einträge** (`sprites.asm`): einer je Objekt-Slot (`ds_obj`, aus `display`), einer je Spieler
  (`spr_players`: das Flugzeug, sein Geschoss, der Panzer, die Rakete des Hubschraubers, die
  Granate), nur im Bild des Bildes gesetzt (`spr_on`): die erste Zeile, die Zeilen, das Byte, die
  Verschiebung (0-7), die Breite und das Bild.
- **Ihre Bilder** (`shapes_make`, beim Start): jede Zeile 1,5-mal so breit und um 0-7 Punkte nach
  rechts verschoben, ein Byte mehr pro Zeile. Einfache Größe: 12 Punkte, nach der Parität des
  ersten Takts (2, 1, 2, 1… oder 1, 2, 1, 2…), 3 Bytes; doppelte 4 Bytes; vierfache 7. Die Zeilen
  der Objekte nach Größe (sm_map1, sm_map2, sm_map4: Zeile r der Formen des Cartridge zu j) in
  Bank 7: 168 einfache Zeilen × 16 Blöcke × 3 Bytes, 40 doppelte × 8 × 4, 80 vierfache × 8 × 7.
  Die Bilder der Spieler ohne ihre leeren Zeilen oben und unten (`pl_make`, `pl_trim`) in Bank 6:
  207 Zeilen × 16 × 3, die Rakete × 8 × 4. Die eine Zeile des Geschosses auf 16 Arten in `bl_tab`.
- **Zeichnen** (`spr_draw`, Bank 2 bei $9E00): je Sprite nach ihren Zeilen (`sd_order`): seine
  Bank rein (die eines Objekts 7: sein Bild nach seiner Karte, `.place`; die eines Spielers 6),
  dann 3, 4 oder 7 Bytes pro Zeile per OR, oder 3 per XOR; die 3 Bytes des Geschosses aus
  Registern. ~155 Takte pro einfacher Zeile.
- **Vorher**: die einfachen wurden mit Registern verschoben (~225 Takte pro Zeile), die doppelten
  und vierfachen mit den Tabellen der Kollisionen (HT); mit zwei Bildschirmen blieben in Bank 7
  nur 52 Bytes für Bilder. Ein Bildschirm machte Bank 7 frei, und alle Bilder vorher zu
  verschieben brachte spr_draw von ~21 400 auf ~18 300 Takte in einem langsamen Bild.

## Die Anzeige
`pn_frame` (nach jedem Bild des Spiels): die Positionen, die das Spiel geändert hat
(`pf_dirty`), und nach einem Reset alle, 10 pro Bild; `char_put` setzt ein Zeichen von 12 Punkten
Breite (seine Glyphe beim Start in Bank 6 breit gemacht, `pn_widen`) an seinen Platz in
Bildschirm A, ein ungerades ab der Mitte eines Bytes; `needle_put` die Nadel des Treibstoffs. In
den Zeilen 160-191; keine Laufschrift, kein Logo.

## Ton
Die reinen Töne auf dem AY (`sound_ay.asm`, der mit Next und TS-Conf geteilte Code in
`src/ay_tones.asm`): POKEYs Kanal 1 (der Piepton beim Start, die Ereignisse, der Piepton bei
wenig Treibstoff, der Motor) auf A, 3 (Feuern, ein Bonusleben) auf C, 2 (die Rakete des
Hubschraubers) und 4 (die Granate des Panzers) auf B. Nach jedem Bild des Spiels, sofort hinaus.
Kein Rauschen: die Explosionen, das Rauschen des Flusses.

## Der Start und die Diskette
- **Die Diskette** (`tools/mktrd.py`): `RIVERRAI.B` (BASIC: lädt die nächste Datei und startet
  sie), `RIVERRAI.C` (das Programm und Bank 0, gepackt von `lz_pack.lua`: ~12 000 Bytes), und mit
  deinem ROM `RIVERRAI.D`. `.scl` oder `.trd`.
- **Entpacken** (`unpack.asm`): RIVERRAI.C wird 4K vor dem Ende des Programms geladen; der
  Entpacker kopiert sich nach $6000 und entpackt erst Bank 0, dann das Programm über die Datei.
- **Das Cartridge** (`load_rom.asm`): über TR-DOS (#3D13): Laufwerk A, dann B, der Katalog
  gelesen, RIVERRAI.D (in beliebiger Schreibweise) nach $A000. Ein Diskettenfehler (keine
  Diskette, nicht formatiert) kommt ohne die Frage von TR-DOS zurück (sein Weg zu BASIC
  abgefangen). Ohne: eine Meldung, dann nach einer Taste wieder.
- **Der Bildschirm**: die Attribute von Bildschirm A schwarz vom Start bis zum ersten Bild
  (`pic_draw`); inzwischen werden die Bilder der Sprites gemacht.

## Geschwindigkeit
Takte der langsamen Bilder (die 3 Bilder brauchen), der erfundene Spieler ab Brücke 5, kann
nicht abstürzen (`PNOVER`, `tools/over.py`): ~151 700 pro Bild gegen 143 360 in 2 Bildern.

| Teil | Takte |
|---|---|
| der Code der Zeilen (der Fluss) | 38 100 |
| `spr_draw` | 18 000 |
| `dh_pf` (die Spieler gegen den Fluss) | 9 500 |
| `display` | 9 900 |
| `cl_line` + `rl_run` + `rl_make` + `rl_draw` (neue Zeilen) | 17 700 |
| `ds_edge_test` | 5 800 |
| die Blöcke zwischen den Zeilen | 4 500 |
| `sp_set` | 4 300 |
| `pic_sort` | 2 700 |
| die Wartezeit vor dem Bild | 2 200 |

## Versucht und verworfen
- **Zwei Bildschirme** (in B gezeichnet, während A gezeigt wird, bei einem INT getauscht): was
  der Port vorher hatte. Ab Brücke 5: 23,1 Bilder und 45,9 Bilder des Spiels pro Sekunde; ein
  Bildschirm mit allem oben: 23,2 und 46,1.
- **Im INT zeichnen** nach einer festen Wartezeit von ~25 000 Takten: 21,8 und 43,4.
- **Den Code der neuen Zeilen in der Wartezeit machen**: eine Zeile braucht 4 000-9 500 Takte,
  und nichts sagt, wie viele vergangen sind, also passen höchstens 2 Zeilen, und ~10 000 werden
  noch gewartet.
- **Die Vorbereitung von spr_draw in der Wartezeit** (Adresse, Bild und Bank jedes Sprites in
  eine Liste): 6 100 Takte für 3 100 weniger Zeichnen, und die schweren Bilder fingen zu spät an:
  1 617 von 14 999 außerhalb ihrer Fenster.
- **Die Sprites vom letzten Eintrag an sortieren**: teurer (4 000 gegen 2 600): die Slots sind
  vom ersten an meist schon in Ordnung.
