# Der Assembler-Quelltext des Pentagon-Ports, Datei für Datei

[English](CODE.md) | [Русский](CODE.ru.md) | [Українська](CODE.uk.md) | Deutsch | [Polski](CODE.pl.md) | [Italiano](CODE.it.md) | [Español](CODE.es.md) | [中文](CODE.zh.md) | [日本語](CODE.ja.md)

Für Z80-Programmierer, die den Code des Pentagon-Ports lesen oder schneller machen wollen. Das
Spiel selbst (seine Logik, der Flussgenerator, die Platzierung der Objekte und die Kollisionen,
der Soundtreiber) ist der Code, den alle Ports in `src/` teilen; [../CODE.de.md](../CODE.de.md)
beschreibt diese Routinen, und dieses Dokument sagt nur, was hier anders ist. Was dem Pentagon
eigen ist, in `src/pentagon/` (das Bild hinter dem Strahl, der Code der Flusszeilen, die Sprites,
die Anzeige, die Töne des AY, der Start von einer TR-DOS-Diskette), wird hier Routine für Routine
beschrieben, mit seinen Kosten. Der Überblick steht in [README.de.md](README.de.md), das Warum in
[NOTES.de.md](NOTES.de.md).

## Der Pentagon neben dem Next und TS-Conf

| | ZX Spectrum Next / TS-Conf | Pentagon 128 |
|---|---|---|
| CPU | 28 / 14 MHz | Z80 mit 3,5 MHz, 71 680 Takte pro Bild, keine Contention |
| Das Bild | ein Bild des Spiels je Bild, das Bild auf einmal gültig (`apply`) | 2 Bilder des Spiels je Bild: HALT, die Arbeit, das Bild hinter dem Strahl mit abgeschalteten Interrupts (`main_frame`) |
| Speicher | 8K- oder 16K-Fenster überall | $4000 Bank 5 und $8000 Bank 2 fest; nur $C000 wechselt (`BANK n`: der Wert von $7FFD an Ort und Stelle ausgegeben) |
| Der Fluss | per Hardware gescrollte Farbebene, eine neue Zeile in ihre Reihe geschrieben | der Spectrum-Bildschirm, schwarzweiß: jede Zeile einmal in Code verwandelt, der ihre 30 Bytes ausgibt (Bank 3); ein Bild führt 160 davon aus |
| Die Uferfarbe nach Zeilen | ein Paletteneintrag je Farbe | keine: schwarz, die Kante jeder zweite Punkt, das Wasser weiß |
| Sprites | Hardware-Sprites | per OR / XOR über den Fluss gelegt, ihre Bilder beim Start breit gemacht und verschoben (Banks 7, 6) |
| Die Anzeige | die Tilemap / Tile-Ebene 1, die Laufschrift, das Logo | die 3 Zeichenzeilen in den Bildschirmzeilen 160-191, geschrieben, wenn sie sich ändern; keine Laufschrift, kein Logo |
| Ton | POKEY emuliert (DAC, General Sound, Covox), die Töne auf dem/den AY | nur die reinen Töne auf dem AY |
| Das Cartridge | esxDOS / die SD-Karte | TR-DOS: RIVERRAI.D in Laufwerk A oder B |
| Werkzeuge | `nxcheck`, `tscheck` | `pncheck` (der Pentagon-Kern von Xpeccy+), `tools/over.py`, `tools/slow.py`, `tools/beam.py` |

## Die Zahlen

Takte bei 3,5 MHz; ein Bild hat 2 Bilder, 143 360 Takte. `the work` von `pncheck` sind die Takte
ohne HALT pro Bild: ~56 900 im Attract-Modus, ~58 600 für den erfundenen Spieler ab Brücke 80,
~59 400 bei `-stress` ab Brücke 80. Die langsamen Bilder (die 3 Bilder brauchen) des erfundenen
Spielers ab Brücke 5, kann nicht abstürzen (`PNOVER=Datei`, dann `tools/over.py Datei
build/test.sym`): ~151 700 Takte pro Bild.

| Routine | Takte | Datei |
|---|---|---|
| der Code der Zeilen (die Zeilen des Flusses) | 38 100 | (Bank 3) |
| `spr_draw` | 18 000 | render_init |
| `dh_pf` | 9 500 | dh_pf (geteilt) |
| `display` | 9 900 | display_simple (geteilt) |
| `cl_line` | 6 900 | render |
| `rl_run` | 6 800 | render |
| `ds_edge_test` | 5 800 | display_simple (geteilt) |
| die Blöcke zwischen den Zeilen (`pp_rows`) | 4 500 | (Bank 5) |
| `sp_set` | 4 300 | sprites |
| `move_objects` | 3 000 | game (geteilt) |
| `pic_sort` | 2 700 | render |
| `rl_make` | 2 400 | render |
| `dh_lists` | 2 200 | display_hits (geteilt) |
| die Wartezeit vor dem Bild (`main_frame`) | 2 200 | river_raid |
| `ds_obj` | 1 800 | sprites |
| `rl_draw` | 1 600 | render |
| `sound_driver` | 1 500 | sound (geteilt) |
| `ay_out` | 1 200 | sound_ay |

(`over.py` benennt eine Routine nach dem nächsten globalen Label unter der Adresse; der Code in
Bank 3 ist „the lines' code", der in den Blöcken „(pic_draw blocks)". Die Arbeit des Starts
zählt ins erste Bild: lass sie weg.)

## Speicher, während der Code läuft

| Adresse | Bank | was |
|---|---|---|
| $4000-$5AFF | 5 | Bildschirm A |
| $5B00-$5C00 | 5 | die IM-2-Tabelle (257 Bytes $5C), der JP des INT bei $5C5C |
| $5C01-$5EEF | 5 | `rl_mask2`, `rl_mask` (in der Seite von `rl_buf`), `rl_buf`, die Variablen, `ay_fpal`, `pl_trim`, `spr_tab` (bei $5E00), `bl_tab`, `sd_order`, `sd_rows` |
| $5F00-$5FFF | 5 | der Stack |
| $6000-$7FFF | 5 | das RAM des Atari (sein $0000-$1FFF); in seinen Lücken `ln_lo`, `ln_hi` ($0100, $0200), `rl_dots` ($0300), `ov_exp4` ($0600), die Tabellen der Kollisionen (HT, $0A00, $1000-$1FFF), `pp_rows` ($0B00-$0FFF) |
| $8000-$8A2B | 2 | das Programm: das Bild, das Zeichnen, die Variablen; `ov_exp2` bei $8800 |
| $8A2C-$9DFF | 2 | der Code und die Tabellen des Starts (`S1_ODD`, `D3`, `S1_EVEN`): frei, sobald er gelaufen ist |
| $9E00-$9FF1 | 2 | `spr_draw`, beim Start dorthin kopiert |
| $A000-$BFFF | 2 | das Cartridge; seine Daten ab $B48D benutzt |
| $C000-$FFFF | 0 | das Spiel (bis $ECF6), die Tabellen der Zeilen (`eg_*`, `bg_*`, `edge_*`, ...), die Variablen, `pn_font` (nur für den Start) |
| $C000-$FEFF | 3 | der Code der Flusszeilen (der Ring) |
| $C000-$F8FF | 7 | `sm_map1/2/4`, die Bilder der Objekte `o1`, `o2`, `o4` |
| $C000-$EAEF | 6 | `pn_wfont` (die breit gemachten Zeichen der Anzeige), die Bilder der Spieler `pl`, `pl_missile` |

Die Banks 1 und 4 sind frei, ebenso $F900-$FFFF von Bank 7 und $EAF0-$FFFF von Bank 6.

## Der Zyklus

`main_frame` (river_raid.asm):

1. `EI`, `HALT`: der Zyklus beginnt bei einem INT; der INT beendet nur den HALT (`irq`: `RET`,
   die Interrupts bleiben aus).
2. `gf_c` des Bildes des letzten Bildes (nach dem ersten Zyklus, `gf_due`): `vbi`, `pn_frame`,
   `ay_frame`, `step_done` (dort vergleichen die Prüfungen das Spiel).
3. `gf_a` des nächsten Bildes (`spr_on` 0): `read_input`, `prepare`, `display`, `display_done`.
4. Ein Bild fertig (`pic_phase`): `pic_sort`, die Wartezeit, `pic_draw`. Die Wartezeit: (24 000 −
   9 500 − 1 750 × die Sprites) Takte, 2 500 mehr für ein ganz schwarzes Bild, nie unter 0; 26
   Takte pro Schritt. In einem Frame des Neustarts (`gf_busy`) werden keine Sprites gezählt.
5. `gf_b` (`main_loop`, oder während eines Resets `clear_layer2_page` und `finish_reset`) und
   `gf_c`.
6. Das Bild des nächsten Bildes (`spr_on` 1): `gf_a` (sein `display` setzt die Einträge der
   Sprites, `display_done` die oberste Zeile `rd_top` und die Einträge der Spieler), `gf_b`;
   `pic_start`.

## Die geteilten Dateien (`src/`)

Für alle Rechner gleich, außer wo `PNBUILD` es sagt:

- `river_gen.asm`: `dl_deco` ruft `pn_deco` (die Zeile einer Dekoration ins Bild der Zeile).
- `spans.asm`: `spans_clear` ruft `img_clear` (der Code jeder Zeile schwarz).
- `play.asm`: `read_input` wie bei TS-Conf (kein CAPS + 1, CAPS + 2, zweiter Kempston,
  Mega-Drive-Pad); sein CAPS + 3 tut hier nichts.
- `game.asm`: `tm_colour` schreibt den Rand (Port $FE).
- `vars.inc`: das RAM des Atari bei $6000 (`ATARI_BASE`), `TEXT_LO` hinauf hinein verschoben.

## river_raid.asm: der Start, der Zyklus, der INT

| Routine | aufgerufen | was und wie |
|---|---|---|
| `start` | RIVERRAI.C, nach `unpack` | `load_rom` (die Disketten-Builds), DI, die Attribute von Bildschirm A schwarz, der Rand schwarz bei einem INT, der Stack, IM 2; `init_tables`, `screens_init`, `shapes_make`, `spr_install`, `pp_make`, `rl_masks`, `pn_init`, `pn_widen`, `pd_init`, `ay_tables`, `ay_off`, der Startwert von RANDOM, dann `restart`. |
| `restart` | `start`, ein Reset | `tv_setup`, `img_clear`, die Variablen, `start_attract`; fällt in `main_frame`. |
| `main_frame` | — | Der Zyklus oben. |
| `gf_a`, `gf_b`, `gf_c` | `main_frame` | Ein Bild des Spiels in drei Teilen (`main_frame` von Next und TS-Conf ohne ihre Bilder): der Anfang bis zum Display, die Hauptschleife, der Rest. `gf_busy`: der Reset-Weg des Bildes, in `gf_a` gewählt und für `gf_b` behalten. |
| `irq` | der INT | `RET` (`irq_copy`, dasselbe: für die Prüfungen). |
| `clear_layer2_page` | `gf_b` während `busy` | Die zwei Bilder eines schwarzen Bildes von TS-Conf, heruntergezählt (`l2_clear`, `l2_wait`): `pic_start` zeichnet sie schwarz. |
| `BANK n`, `BANK_BC n` (Makros) | überall | Bank n bei $C000: `LD A,n | ROM_48` / `LD BC,$7FFD` / `OUT (C),A` (BANK_BC behält BC). |

## render.asm: die Zeilen des Flusses, das Bild, die Anzeige

| Routine | aufgerufen | was und wie | Takte |
|---|---|---|---|
| `display_done` | `gf_a` | Im Bild des Bildes: `rd_top` = `span_top`, `spr_players`. | |
| `img_clear` | `spans_clear` | Der Code jeder Zeile `black_code`, der Ring von seinem Anfang. | |
| `render_line` | `push_line` | `rl_make` (Bank 0 drin: die Zahlen der Zeile), dann Bank 3 für `cl_line`, wieder Bank 0. | |
| `rl_make` | `render_line` | Die 8 Zahlen der Zeile (ihre Wasser- und Uferlücken: `eg_*`, `bg_*` bei `span_top`) nach `rl_n`; ihre Muster nach den letzten 2 Bits ihres Platzes (`drot`: Ufer, Kante, Wasser); `rl_draw` nach `rl_buf`; die Zeile einer Dekoration (`pd_on`: `pn_deco` hat sie gesetzt) darüber durch `rd_c0`-`rd_c3` (ihre Konstanten für die Zeile gesetzt: was Ufer, Kante, Schwarz im Muster des Wassers ändern). | 1 200 pro Zeile |
| `rl_draw` | `rl_make` | Die 30 Bytes der Zeile in einem Durchgang von links: das Ufer, die 4 Takte Kante beiderseits jeder Wasserlücke, das Wasser, jeder Abschnitt bis zu seinem Ende (`rl_run`). | |
| `rl_run` | `rl_draw` | Ein Abschnitt eines Musters vom Ende des letzten bis Takt A (`rl_dots`: sein Punkt): das erste Byte unter einer Maske (`rl_mask`, `rl_mask2`), die ganzen Bytes dazwischen per Sprung in ein ausgerolltes Füllen (`.fill`, 2 Bytes Code pro Byte), die Punkte des letzten für den nächsten Abschnitt behalten. | |
| `cl_line` | `render_line` | Der Code der Zeile an der nächsten Stelle des Rings (vom Anfang, wo der längste nicht passen würde), sein Platz nach `ln_lo` / `ln_hi` nach ihrer Nummer. Von rechts: das Wort in DE: `PUSH DE`; $FFFF: `PUSH BC`; sonst `LD DE,nn` / `PUSH DE`; dann `LD HL` mit dem Code der Zeile davor, `JP (IY)`. | 3 500 pro Zeile |
| `row_addr` | die Anzeige, `pp_make` | Das erste Flussbyte der Zeile B in Bildschirm A. | |
| `pic_start` | `main_frame` | Ganz schwarz (`pc_black`: die zwei Bilder des Resets, die Farben aus) oder nicht; `pc_code` der Code der Zeile der zweiten Reihe (`ln_lo` bei `rd_top + 1`, oder `black_code`); `PIC_READY`. | |
| `pic_sort` | `main_frame`, vor der Wartezeit | Die eingeschalteten Einträge der Sprites nach ihren ersten Zeilen (Einfügen, stabil) nach `sd_order`, dann $FF; ihre Zeilen in `sd_rows` (32 weiter), wie viele bei `sd_order + 31` (für die Wartezeit). | 2 700 |
| `pic_draw` | `main_frame` | Bank 3 rein; die oberste Zeile schwarz; BC $FFFF; der Stack gemerkt; `JP pp_rows` (der Block von Zeile 1); bei `pp_end` der Stack zurück, `spr_draw`, Bank 0. Das erste Bild setzt die Attribute von Bildschirm A (`screen_attrs`). Über einem ganz schwarzen Bild keine Sprites; danach eine Schleife bis über ein Frame hinaus (`PIC_BLACK_PAD`), damit auch es den nächsten INT passiert. | 43 000 |
| `black_code` | `pic_draw` | 15 `PUSH BC`, `JP (IY)`: eine schwarze Zeile. | |
| `char_put` | `pn_char` | Das Zeichen der Anzeigeposition A, Glyphe L: die 12 Punkte seiner Zeilen (`pn_wfont`, Bank 6 drin) an seinem Byte in Bildschirm A (ein ungerades ab der Mitte eines Bytes), 8 Zeilen. | |
| `needle_put` | `pn_frame` | Die Nadel des Treibstoffs (3 Punkte, 10 Zeilen) bei Takt A per OR. | |
| `screen_attrs` | `pic_draw` | Die Attribute: die Spalten des Flusses und der Anzeige weißes Papier, schwarze Tinte, der Rest schwarz. | |

Die Plätze der Bilder der Sprites (`SHAPES_FROM`, `O1_N`, `O2_N`, `O4_N`, `PL_N`, `SPR_BANK`,
`PL_BANK`, `sm_map*`, `o1`, `o2`, `o4`, `pn_wfont`, `pl`, `pl_missile`) und der von `sd_list`
stehen auch hier.

## render_init.asm: die Arbeit des Starts, und spr_draw

| Routine | aufgerufen | was und wie |
|---|---|---|
| `screens_init` | `start` | Die Bitmap von Bildschirm A gelöscht (seine Attribute schwarz bis zum ersten Bild). |
| `shapes_make` | `start` | Bank 7 drin. Die Tabellen: `S1_EVEN`, `S1_ODD` (die 8 Punkte eines Bytes als 12, nach der Parität des ersten Takts), `D3` (jeder Punkt 3). Die Zeilen der Objekte in `sm_map1/2/4` nach Typ markiert (ihre Arten, in beide Richtungen, und die der Explosionen); `.map` gibt jeder markierten Zeile ihr j und macht sie: `.s1` (`.single`: beide Paritäten, 8 Verschiebungen: `o1 + 3 j` in 16 Blöcken von `O1_N` × 3), `.s2` (`o2 + 4 j`), `.s4` (`o4 + 7 j`: die zwei Bytes von `ov_exp2`, D3 von jedem), jede durch `.moved` (die Bytes, dann 7-mal einen Punkt weiter nach rechts). Bank 6 drin: `pl_make`, die Rakete (`pl_missile`, 8 × 4 Bytes), die Zeile des Geschosses (`bl_tab`, `.bl8`). |
| `stretch` | `shapes_make` | Die 8 Punkte eines Bytes, jeder so breit, wie eine Liste sagt, in 24 Bits. |
| `pl_make` | `shapes_make` | Die 10 Bilder des Flugzeugs, die 8 des Panzers und die 7 der Granate (die Formzeiger des Cartridge): die Zeilen jedes Bildes von der ersten nicht leeren bis zur letzten verschoben nach `pl` (eine nach der anderen, k ab 0, `.single`); in `pl_trim` das k der ersten, die leeren Zeilen darüber, die Zeilen. |
| `pp_make` | `start` | `pp_rows`: die Zeilen 1-159, je 8 Bytes: `LD SP` mit dem Ende der Zeile in Bildschirm A, `LD IY` mit dem nächsten Block (der letzte `pp_end`), `JP (HL)`. |
| `rl_masks` | `start` | `rl_dots` (der Punkt eines Takts), `rl_mask`, `rl_mask2`. |
| `pn_widen` | `start` | Die 64 Zeichen der Anzeige (`pn_font`) 12 Punkte breit nach `pn_wfont` (Bank 6). |
| `spr_install` | `start` | `spr_draw` nach $9E00 (hinter die Tabellen des Starts). |
| `spr_draw` | `pic_draw` | Je Eintrag in `sd_order`: die Adresse seiner Zeile in Bildschirm A an Ort und Stelle ausgerechnet; seine Felder (`spr_tab`, eine Seite); das Bild eines Objekts: Bank 7 rein, `.place` (das j seiner Karte, dann `o1 + 3 j` nach Parität und Verschiebung, `o2 + 4 j`, `o4 + 7 j` nach der Verschiebung: die Tabellen `.t1`, `.t2`, `.t4`); das eines Spielers: Bank 6 rein, das Bild aus seinem Eintrag. Dann nach seiner Breite: `.w3` (3 Bytes per OR), `.x3` (3 per XOR), `.w4`, `.w7`, `.b1` (das Geschoss: seine 3 Bytes aus dem Eintrag, jede Zeile); eine Zeile tiefer (`SD_ROW`). |

## sprites.asm: die Einträge der Sprites

Ein Eintrag (8 Bytes, `SE_*`): seine erste Zeile auf dem Fluss ($FF: aus), seine Zeilen, sein
Byte, seine Verschiebung (0-7), das des Geschosses, seine Breite (3, 4, 7; 1: einfach per XOR; 2:
das Geschoss), sein Bild (das eines Objekts: seine Zeile und Größe; das eines Spielers: die
Adresse in Bank 6). `SPR_N` = 16: 11 Slots, 5 Spieler.

| Routine | aufgerufen | was und wie |
|---|---|---|
| `obj_off` | `display` | Im Bild des Bildes: die Einträge der Slots aus. |
| `ds_obj` | `display`, je Objekt | Sein Eintrag: die Zeile (`ds_rowp`), die Karte seiner Größe (0, 1, 2), die Breite (3, 4, 7), `sp_set`; der eines Jets per XOR (`sp_xor`). |
| `spr_players` | `display_done` | Die Einträge der Spieler: das Flugzeug (sein Bild nach `pl_trim`), das Geschoss (8 Zeilen; seine Zeile aus `bl_tab` in den Eintrag), der Panzer (XOR), die Rakete des Hubschraubers, die Granate. |
| `sp_set` | `ds_obj`, `spr_players` | Der Punkt des Bildschirms (der des Flusses: 8 + k + (k + 1) / 2, k = X − 48), sein Byte und seine Verschiebung; die Parität eines einfachen (+4); die Zeilen über dem Fluss weggelassen, keine darunter; das Bild eines Spielers: `pl + (8 p + s) PL_N 3 + 3 k`; das der Rakete `pl_missile + 4 s`. |

## panel_pn.asm: die Anzeige, die Dekorationen

| Routine | aufgerufen | was und wie |
|---|---|---|
| `pn_init` | `start` | Der Zeichensatz der Anzeige, wie das Spiel ihn bei $0800 baut (der OS-Font und die Symbole des Cartridge), nach `pn_font`; die ganze Anzeige zu zeichnen. |
| `pn_frame` | `gf_c` | Die geänderten Positionen (`pf_dirty`) oder alle, 10 pro Bild (`pn_rest`); die Nadel, wo der Treibstoff jetzt ist. |
| `pn_char` | `pn_frame` | Der Zeichencode einer Position zu seiner Glyphe, `char_put`. |
| `pn_deco` | `dl_deco` | Die Zeile einer Dekoration auf der Zeile, die gemacht wird (ihr Byte, ihre Breite, ihre Bitmap), für `rl_make`. |
| `pd_init` | `start` | Je Byte der 4 Takte einer Dekoration: die Masken von Schwarz, Ufer und Kante ihrer 6 Punkte (`pd_black`, `pd_bank`, `pd_edge`). |

## sound_ay.asm, load_rom.asm, unpack.asm

- `sound_ay.asm`: die Register des AY für `ay_tones.asm` (ein Chip: POKEYs 1 auf A, 3 auf C, 2 und
  4 auf B, 2 vor 4); `ay_out` (die 10 benutzten Register), `ay_off`; `ay_fpal`, die Tabelle der
  Töne.
- `load_rom.asm`: das Cartridge über TR-DOS (#3D13): Laufwerk A, dann B; der Katalog an die
  Stelle des Atari-RAM gelesen, RIVERRAI.D (beliebige Schreibweise) gefunden und nach $A000
  gelesen; ein Diskettenfehler kommt über `lr_derr` zurück (der Weg von TR-DOS zu BASIC
  abgefangen: `lr_hook`); ohne `lr_msg` und eine Taste.
- `unpack.asm`: der Entpacker von RIVERRAI.C (nach $6000 kopiert) und die beim Assemblieren von
  `lz_pack.lua` gepackten Ströme: Bank 0, dann das Programm.

## Die Werkzeuge (`src/pentagon/tools/`)

- `pncheck.cpp`: lässt den Test-Build (`-DTEST`) auf dem Pentagon von Xpeccy+ neben dem C++-Port
  laufen: der Zustand des Spiels, der Flussgenerator und die Anzeige nach jedem Bild; der Code
  jeder Flusszeile dekodiert und gegen die Zeile geprüft, aus der er gemacht wurde, die Zeilen
  jedes Bildes gegen ihre Zeilen; der Ring nimmt nie eine Zeile, die ein Bild noch braucht. Seine
  Optionen stehen im Kopf der Datei.
- `mktrd.py`: die Diskette (TRD oder SCL) mit RIVERRAI.B, RIVERRAI.C und, mit einem ROM,
  RIVERRAI.D.
- `over.py`, `slow.py`, `symmap.py`: `PNOVER` / `PNSLOW` nach Routine (`symmap.py`: die Adresse
  und die Bank bei $C000 zum Namen einer Routine).
- `beam.py`: die Bilder von `PNBEAM` gegen den Strahl: das Fenster jedes einzelnen und sein
  eigener Start.
