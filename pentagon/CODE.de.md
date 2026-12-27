# Der Assembler-Quelltext des Pentagon-Ports, Datei für Datei

[English](CODE.md) | [Русский](CODE.ru.md) | [Українська](CODE.uk.md) | Deutsch | [Polski](CODE.pl.md) | [Italiano](CODE.it.md) | [Español](CODE.es.md) | [中文](CODE.zh.md) | [日本語](CODE.ja.md)

Für Z80-Programmierer, die den Code des Pentagon-Ports lesen oder schneller machen wollen. Das
Spiel selbst (seine Logik, der Flussgenerator, die Platzierung der Objekte und die Kollisionen,
der Soundtreiber, der Ton auf dem AY) ist der Code, den alle Ports in `src/` teilen;
[../CODE.de.md](../CODE.de.md) beschreibt diese Routinen, und dieses Dokument sagt nur, was hier
anders ist. Was dem Pentagon eigen ist, in `src/pentagon/` (das Bild hinter dem Strahl, der Code
der Flusszeilen, die Farbe, die Sprites, die Anzeige, der Start von einer TR-DOS-Diskette), wird
hier Routine für Routine beschrieben, mit seinen Kosten. Der Überblick steht in
[README.de.md](README.de.md), das Warum in [NOTES.de.md](NOTES.de.md).

Zwei Builds teilen sich diese Dateien (`cfg.inc` wählt die Module): der 128K-Build (ein Bildschirm,
hinter dem Strahl) und der Turbo-Build (`BUILD_TURBO`: zwei Bildschirme, 7/14 MHz; *Die eigenen
Dateien des Turbo-Builds*, unten).

## Der Pentagon neben dem Next und TS-Conf

| | ZX Spectrum Next / TS-Conf | Pentagon 128 |
|---|---|---|
| CPU | 28 / 14 MHz | Z80 mit 3,5 MHz, 71 680 Takte pro Frame, ohne Bremsung; der ZX Spectrum 128K: 70 908, gebremst (Contention) |
| Frame | ein Spiel-Frame pro Frame, das Bild sofort eingeschaltet (`apply`) | 2 Spiel-Frames pro Bild (3, solange 2 nicht reichen): HALT, Arbeit, das Bild hinter dem Strahl mit abgeschalteten Interrupts (`main_frame`) |
| Speicher | 8K- oder 16K-Fenster überall | $4000 Bank 5 und $8000 Bank 2 fest; nur $C000 wechselt (`BANK n`: der $7FFD-Wert an Ort und Stelle ausgegeben) |
| Der Fluss | eine Farbschicht, von der Hardware gescrollt, eine neue Zeile in ihre Zeile geschrieben | der Spectrum-Bildschirm: jede Zeile einmal zu Code gemacht, der ihre 30 Bytes schreibt (Bank 6); ein Bild führt 160 davon aus |
| Die Farbe des Ufers zeilenweise | ein Paletteneintrag pro Farbe | Attribute, eine Zeile pro 8 Zeilen, wie die Zeilen zu Code gemacht (in Farbe; C: schwarzweiß) |
| Sprites | Hardware-Sprites | per OR / XOR / Maske über den Fluss gelegt, ihre Bilder beim Start gestreckt und verschoben (Bänke 7, 3, 4) |
| Die Anzeige | Tilemap / Tile-Schicht 1, Laufschrift, Logo | 3 Zeichenzeilen in den Bildschirmzeilen 160-191, bei Änderung geschrieben; ohne Laufschrift und Logo |
| Ton | POKEY emuliert (DAC, General Sound, Covox), die Töne auf dem AY | alles auf einem AY: die Töne, die Geräusche über einen tiefen Ton (`src/ay_one.asm`, `src/sound_ay_noise.asm`) |
| Cartridge | esxDOS / SD-Karte | TR-DOS: RIVERRAI.D in Laufwerk A oder B; das Band: der nächste Block (`load_tap.asm`) |
| Werkzeuge | `nxcheck`, `tscheck` | `pncheck` (der Pentagon-Kern aus Xpeccy+), `tools/over.py`, `tools/slow.py`, `tools/cycles.py`, `tools/beam.py`; `PNMACHINE=ZX128`, `-tap`: auf Xpeccy+s 128K; `P1024`, `SCORPTP`, `ATMTP`: die Turbo-Maschinen |

## Zahlen

Takte bei 3,5 MHz; ein Bild hat 2 Frames, 143 360 Takte. `the work` von `pncheck` sind die
Takte eines Frames außerhalb von HALT, in Farbe: ~51 000 im Attract-Modus, ~56 100 beim
erfundenen Spieler ab Brücke 1, unzerstörbar, ~61 000 ab Brücke 80 und bei `-stress` ab Brücke 80.
Die langsamen Bilder (3 Frames) von 24 Routen des erfundenen Spielers ab Brücke 1 bis ~20,
unzerstörbar (`PNOVER=file`, dann `tools/over.py file build/test.sym`): ~145 600 Takte je Bild;
daneben das mittlere Bild.

| Prozedur | langsam | Mittel | Datei |
|---|---|---|---|
| der Code der Zeilen (die Zeilen des Flusses) | 38 700 | 37 000 | (Bank 6) |
| `spr_draw` | 17 500 | 13 400 | spr_draw |
| `display` | 11 300 | 7 900 | display_simple (gemeinsam) |
| `dh_pf` | 5 200 | 4 400 | dh_pf (gemeinsam) |
| Blöcke zwischen den Zeilen (`pp_rows`) | 4 000 | 4 000 | (Bank 5) |
| `cq_body` | 3 500 | 500 | render_late |
| `sp_set` | 3 400 | 2 400 | sprites |
| `move_objects` | 3 400 | 2 800 | game (gemeinsam) |
| `cq_bank` | 3 100 | 700 | render_late |
| `dh_obj` | 2 400 | 700 | display_hits (gemeinsam) |
| `ds_obj` | 2 200 | 1 500 | sprites |
| `dh_lists` | 2 100 | 2 100 | display_hits (gemeinsam) |
| `draw_line` | 2 100 | 1 100 | river_gen (gemeinsam) |
| `rl_make` | 1 900 | 900 | render |
| `at_build` | 1 700 | 600 | colour_a |
| `cq_make` | 1 700 | 800 | render_late |
| `ds_edge_test` | 1 700 | 500 | display_simple (gemeinsam) |
| `sound_driver` | 1 500 | 1 500 | sound (gemeinsam) |
| `scroll_objects` | 1 500 | 900 | game (gemeinsam) |
| `dk_find` | 1 200 | 200 | render |
| `cl_line` | 1 200 | 700 | render |
| `dk_putb` | 1 000 | 100 | render |

(`over.py` benennt eine Routine nach dem nächsten globalen Label unter der Adresse; der Code in
Bank 6 ist „the lines' code“, der in den Blöcken „(pic_draw blocks)“. Der späte Code liegt, wo der
des Starts war: `symmap.py` lässt dort die Labels des Starts weg (außer denen von
render_late.asm) und nennt die Bereiche der Abbilder Daten. Die Arbeit des Starts zählt im ersten
Bild: weglassen.) `PNCYC=file` schreibt Frames, Arbeit und Warten jedes Zyklus, und
`tools/cycles.py old new` vergleicht zwei Builds Zyklus für Zyklus im selben Spiel: die langsamen
Zyklen, ihre Arbeit, was jede Änderung gespart hat.

`PNOVLO`/`PNOVHI` nehmen Bilder in PNOVER auf, `PNPHASE=1` teilt seine Takte nach Teilen des
Zyklus (display, Logik und Rest jedes Frames, das Bild); `tools/routes.sh` zählt die langsamen
Bilder über die Seeds 1-27 des erfundenen Spielers: eine Route zeigt nur ihre eigenen.

## Der Speicher im Lauf (der 128K-Build)

| Adresse | Bank | was |
|---|---|---|
| $4000-$5AFF | 5 | Bildschirm A |
| $5B00-$5C5B | 5 | frei (die IM-2-Tabelle liegt bei $9C00); der JP des INT bei $5C5C |
| $5C01-$5EBF | 5 | `rl_mask2`, `rl_mask` (auf der Seite von `rl_buf`), `rl_buf`, Variablen, `ay_regs`, `ay_fpal`, `pl_trim`, `spr_tab` (bei $5E00), `bl_tab` |
| $5F00-$5FFF | 5 | der Stack |
| $6000-$7FFF | 5 | das RAM des Atari (sein $0000-$1FFF); in seinen Lücken `ln_lo`, `ln_hi` ($0100, $0200), `rl_dots` ($0300), die Variablen des gemeinsamen Codes (`vars_shared.asm`, $0400-$04BF), `ov_exp4` ($0600), Kollisionstabellen (HT, $0A00, $1000-$1FFF), `PP_BUILD` ($0B00-$0FFF) |
| $8000-$92F7 | 2 | das Programm: Frame, Bild, Zeilen, Variablen; `ov_exp2` ($8C00), `cq_pieces` ($8F00) |
| $92F8-$9ADA | 2 | später Code (`render_late.asm`, am Ende des Starts aus Bank 4 kopiert) |
| $92F8-$9CE1 | 2 | Code und Tabellen des Starts (bis der späte Code darüber kommt) |
| $9C00-$9D00 | 2 | die IM-2-Tabelle (257 Bytes $5C), nach dem Start eingesetzt (`int_init`) |
| $9E00-$9FFF | 2 | `sd_rlo`, `sd_rhi`: das erste Byte jeder Bildschirmzeile |
| $A000-$A333 | 2 | `spr_draw`, dann der Farbcode (`colour_a.asm`) und `at_rows` ($A45E) bis $A4FF |
| $A500-$A7FF | 2 | `sx_dot` (der Punkt eines Takts), `ay_noise` ($A600), `dk_tab` ($A700) |
| $A800-$B3FF | 2 | `cq_road`: die Uferstücke nach dem Farbton des Ufers (vorher Tabellen des Starts) |
| $B400-$B48C | 2 | die Variablen der Farbe und ihr Stack, `ay_shown` |
| $B48D-$BFFF | 2 | die Daten des Cartridge |
| $C000-$FFCA | 0 | zuerst die Tabellen der Zeilen, nichts von der Bank fürs Ausrichten verloren (`eg_*` mit dem Font des OS darunter beim Start, `bg_*`, `edge_*` mit `load_rom` darunter, `rnd_tab`, `pd_*` mit `pn_font` darunter beim Start), das Spiel ab $D000, die Variablen, `int_init` ($FBDF), `collide` ($FDAC), `ds_obj` ($FF18) |
| $C000-$FEFF | 6 | der Code der Flusszeilen (der Ring, bis $EFFF), `pp_rows` ($F000), der Code der Farbzeilen (`AT_SLOTS`, $F500) |
| $C000-$FBFF | 7 | `sm_map1/2/4`, die Bilder der Objekte `o1`, `o2`, `o4` |
| $C000-$EEEF | 3 | `pn_wfont` (gestreckte Zeichen der Leiste), Spielerbilder `pl`, `pl_missile`, `pn_wofont` (um 4 Punkte verschobene Zeichen) |
| $C000-$E6FF, $F000-$FF41 | 4 | Frames des Panzers mit Maske; Code, der beim Start verteilt wird (`colour.asm` und die Abbilder von `spr_draw`, Farbcode, `ay_noise`, spätem Code) |
| $C000-$F91B | 1 | verschobene Dekorationen, auf 5 Ufermuster gelegt (`dk_gen`) |

## Der Speicher im Lauf (der Turbo-Build)

| Adresse | Bank | was |
|---|---|---|
| $4000-$5AFF | 5 | Bildschirm A |
| $5B00-$5C00 | 5 | die IM-2-Tabelle (kein Schnee auf den Turbo-Maschinen); das JP des INT bei $5C5C |
| $5C01-$5FFF | 5 | die Variablen und der Stack, wie im 128K-Build |
| $6000-$7FFF | 5 | das RAM des Atari, seine Lücken wie im 128K-Build; `pp_rows` gebaut und ausgeführt bei $6B00 (sein $0B00-$0FFF) |
| $8000-$89CD | 2 | das Programm: `char_put` ($83C3), `pic_flip` ($835A), `pd_rows` ($8444), `pd_end`; `ov_exp2` ($8500); `pn_bits`, `sd_sp` und die Tabellen von `spr_draw7` ($87C4); `sx_dot` ($8800), `ay_noise` ($8900) |
| $89CE-$8A76 | 2 | der späte Code |
| $8A77-$B3FF | 2 | der Code der Flusszeilen (der Ring, `ln_ring`, 10 633 Bytes); davor dort Code und Tabellen des Starts ($89CE-$9344) |
| $B400-$B48C | 2 | die Variablen der Farbe (`AT_V`) |
| $B48D-$BFFF | 2 | die Daten des Moduls |
| $C000-$FFC0 | 0 | das Spiel, wie im 128K-Build: `gf_mid` ($FAFD), `int_init` ($FBA3), `collide` ($FD71), `ds_obj` ($FEDD), `sp_tank` ($FF90) |
| $C000-$DAFF | 7 | Bildschirm B |
| $DB00-$EB17 | 7 | `sm_map1/2/4` (das v jeder Zeile), die nicht verschobenen Bilder: `u1` ($DE00), `u2`, `u4`, `ppl`, `pmis`, die Frames des Panzers (`TK_AT`, $E638: 6 Bytes je Zeile, beide Paritäten) |
| $EB18-$FF79 | 7 | `spr_draw7` (`spr_plain.asm`), der Code der Farbe (`AT_CODE` $F3A9, `at_rows`, `at_rows_b`), `pic_draw7` ($F60C, `pp_end`), `pn_copy` ($F6AF), `AT_SLOTS` ($F75A, 32 × 65) |
| $C000-$DDFF, $F000- | 4 | der Zeilenbauer (`lm_*.asm`, `late_*.asm`: `cl_line` $C61A, `cq_pieces` $CE00, `cq_road` $D100, `dk_tab` $DD00); der Code der Farbe und des Starts (`at_make` $F000) |
| $C000- | 3 | `pn_wfont`, `pn_wofont`, der Code der Anzeige (`panel_put.asm`: `pc_char` $C800) |
| $C000-$F91B | 1 | die Dekorationen, wie im 128K-Build |

Im Turbo-Build (zwei Bildschirme) beginnt der Zyklus mit dem Bild: beim INT (`main_frame`: `EI`,
`HALT`, `pic_flip`) das Bild des vorigen Zyklus in den nicht gezeigten Bildschirm (`pic_draw7`,
Bank 7, die Interrupts aus), außer das vorige wartet noch aufs Zeigen (`pic_show`: das eines
verspäteten Zyklus); dann `EI` (die INTs ab hier gezählt), `gf_c`, die Arbeit des Frames
(`gf_pre`), `gf_mid`: ein schon gekommener INT macht den Zyklus verspätet (kein Warten: der
nächste Zyklus sofort, sein Bild keins, das verspätete bei seinem INT gezeigt); sonst `DI`, die
INTs geprüft, `EI`, `HALT`, `pic_flip` (vorher die geänderten Zeichen der Anzeige nach B kopiert:
`pn_copy`). Verspätete Zyklen von 1 bringen keine Zyklen von 2: `GF_LATE` (3) hintereinander
messen die Geschwindigkeit neu (`gf_speed`). Ein Zyklus von 2, der vor seinem ersten INT fertig
ist, wartet auf ihn. Das Zählen bis zum INT und seine Geschwindigkeitsprüfung gehören nur den
Builds mit einem Bildschirm.

## Der Zyklus

`main_frame` (river_raid.asm):

1. `EI`, `HALT`: der Zyklus beginnt beim INT (`irq` zählt ihn in `ints`, die Interrupts
   bleiben aus); `ints` wieder 0.
2. `gf_c` des Frames des letzten Bildes (nach dem ersten Zyklus, `gf_due`): `vbi`, `pn_frame`,
   `ay_frame`, `step_done` (dort vergleichen die Prüfungen das Spiel).
3. `gf_a` des nächsten Frames (`read_input`, `prepare`), dann `collide`: nur der Spielteil der
   Anzeige, kein Bild dieses Frames.
4. Ein Bild bereit (`pic_phase`): die eingeschalteten Sprites gezählt, das Warten, `pic_draw`.
   Das Warten: (24 000 − 8 440 − 1 100 × die Sprites) Takte, 2 500 mehr für ein ganz schwarzes
   Bild, bei 0 und darunter keins; 26 Takte ein Schritt. Im Frame eines Resets (`gf_busy`)
   werden keine Sprites gezählt.
5. `gf_b` (`main_loop`, oder während eines Resets `clear_layer2_page` und `finish_reset`) und
   `gf_c`.
6. In einem Zyklus aus 3 Frames (`gf_three`) `gf_extra`: ein Frame ohne Bild (`gf_a`,
   `collide`, die Interrupts an, `gf_b`, `gf_c`; `gf_fit` die bis zu seinem Ende gezählten INTs).
7. Der Frame des nächsten Bildes: `gf_a`, `display` (der Spielteil und die Sprite-Einträge in
   einer Schleife), `display_done` (die oberste Zeile `rd_top`, die Einträge der Spieler), die
   Interrupts an, `gf_b`; `pic_start`; `gf_mode` (die Interrupts aus) legt die Frames des
   nächsten Zyklus fest.

`gf_mode`: zeigen die gezählten INTs, dass ein Zyklus aus 2 seinen zweiten INT überschritten
hat, sind die nächsten `GF_THREE` (16) Zyklen aus 3; die Zählung beginnt neu, solange der
mittlere Frame von 3 nach ihrem zweiten INT endet (`gf_fit`); ein Zyklus aus 3, der vor seinem
zweiten INT fertig ist, wartet auf ihn (`EI`, `HALT`): das Spiel nie schneller als das des
Atari. Die INTs werden erst ab der Logik des zweiten Frames gezählt: ein Bild kann vor dem
ersten INT enden, und der darf nicht zählen.

Schneller als 3,5 MHz (`gf_fast`: die Zählung von `int_init` von einem INT zum nächsten 5 900
oder mehr, 1: 7 MHz, beim Pentagon 7 964, beim 128K 7 878; 13 900 oder mehr, 2: 14 MHz, 15 928
und 15 756) Zyklen von 1 Frame (`gf_one`): `gf_pre` rechnet den ganzen Frame mit eingeschalteten
Interrupts aus (`gf_a`, `display`, `display_done`, `gf_b`, `pic_start`), dann das Warten
(`PIC1_AT` oder `PIC4_AT`, weniger `PIC1_SPRITE` oder `PIC4_SPRITE` pro Sprite: die Arbeit des
Frames wächst mit ihnen) und das Bild dieses Frames; `gf_mid` zählt bis zum nächsten INT (35
Takte pro Zählschritt): ein INT vor dem Bild oder 2 200 Zählschritte und mehr bei 7 MHz, 4 400
bei 14 (jener INT der zweite) machen den Zyklus verspätet. Bei 7 MHz folgen `GF_TWO` Zyklen von
2 (ihr Bild nach dem ersten Frame, `PIC2_AT`; die Interrupts an außer im Bild; verspätet mit
einem INT vor dem Bild oder zweien danach), und 4 400 Zählschritte oder mehr (länger als sein
Frame) heißen, der Turbo wurde hochgeschaltet; bei 14 MHz nur Zyklen von 1. Nach `GF_LATE`
verspäteten Zyklen in Folge (von 2, bei 14 MHz von 1) und einmal in jedem Reset (`gf_calq`:
seine Frames 3 bis 1) misst `gf_speed` das Tempo neu: von einem INT zum nächsten (~2 000
Zählschritte bei 3,5 MHz, ~4 000 bei 7, ~8 000 bei 14; die Grenzen 3 000 und 7 000), dann
beginnt der Zyklus mit diesem INT. Schneller als 3,5 MHz liegt der erste INT noch an, wenn das
Zählen beginnt (sein Impuls länger als der Handler): unter 256 Zählschritten wird er nicht für
den nächsten genommen. `pn_waits` setzt die Wartezeiten (`pic_at`, `pic_atb`, `pic_spr`) und das
Auffüllen des schwarzen Bildes (`pd_pad`: schneller keines) nach Maschine, Tempo und Zyklus. Bei
7 MHz ist das Warten außerdem um `PIC1_LINE` pro neuer Flusszeile des Frames kürzer (`gf_pre`:
das untere Byte von `scroll` vor dem Frame und danach); ein 128K-artiger Frame bei 7 MHz, der
des Scorpion ZS 256 Turbo+, hat eigene (`PIC1_128`, `PIC1_128_SPRITE`, `PIC1_128_LINE`). Die
verspäteten Zyklen von 1 und von 2 und die Messungen des Tempos werden durchgehend gezählt
(`gf_n1`, `gf_n2`, `gf_ns`, umlaufend), zum Lesen mit einem Debugger (Bank 0, `$3ACB`–`$3ACD`);
`pncheck` gibt sie aus.

Wo Zyklen von 1 immer wieder verspätet sind (der Scorpion ZS 256 Turbo+ des Nutzers bei 7 MHz: 41 in etwa 1,5 Bildschirmen), ruckelt ein Bild abwechselnd jeden und jeden zweiten Frame stärker als bei 3,5 MHz. Daher werden die Zyklen von 2 nach einem verspäteten jedes Mal verdoppelt (bis `GF_BACK`, 64), solange seit der letzten Folge weniger als `GF_OK` (32) Zyklen von 1 pünktlich waren, danach wieder `GF_TWO`. Pentagon 1024 bei 7 MHz, der gedachte Spieler ab Brücke 50: vorher 97 verspätet, 196 Zykluswechsel, 48,4 Bilder pro Sekunde; jetzt 30, 88, 45,3. Der Scorpion mit 6 000 Takten mehr Arbeit, `-stress` ab Brücke 50: vorher 248, 498, 45,8; jetzt 38, 133, 34,5.

## Die gemeinsamen Dateien (`src/`)

Für alle Rechner gleich, bis auf die Stellen unter `PNBUILD`:

- `river_gen.asm`: `dl_deco` ruft `pn_deco` (die Dekorationszeile ins Bild der Zeile).
- `spans.asm`: `spans_clear` ruft `img_clear` (der Code aller Zeilen schwarz).
- `play.asm`: `read_input` wie bei TS-Conf (ohne CAPS + 1, CAPS + 2, den zweiten Kempston, das
  Mega-Drive-Pad), und C: Farbe oder schwarzweiß (`colour_on`); sein CAPS + 3 tut hier nichts.
- `game.asm`: `tm_colour` schreibt den Rand (Port $FE).
- `vars.inc`: der RAM des Atari bei $6000 (`ATARI_BASE`), `TEXT_LO` dorthin verlegt, `SLOT_Y` und
  `SLOT_FLAGS` nach `SLOT_KIND` (IY + d in `display`).
- `ay_one.asm`, `sound_ay_noise.asm`: der Ton des Pentagon, gemeinsam mit dem von TS-Conf und dem
  Next bei 3,5 MHz.
- `vars_shared.asm`: die Variablen des gemeinsamen Codes, hier in Seite 4 des Atari-RAMs
  ($6400-$64BF: das Spiel berührt sie nicht), beim Start gelöscht; die Bank wird dort nicht
  umgeschaltet, darum liest `render_line` `span_top` und `road_row` bei jeder Bank.
  `pokey_audf`, `pokey_audc` daneben (bei Next und TS-Conf müssen sie vor `snd_ch` stehen).
- `macros.inc`, `tables.inc`, `checks.asm`, `lz_unpack.asm` (in `unpack.asm`), `lr_msg.asm` (in
  `load_rom.asm`), `dh_tables.asm`: wie auf den anderen Maschinen ([../CODE.de.md](../CODE.de.md)).

## river_raid.asm: Start, Zyklus, INT

| Routine | von | was und wie |
|---|---|---|
| `start` | RIVERRAI.C, nach `unpack` | `load_rom` (Disketten-Builds), DI, die Attribute von Bildschirm A schwarz, der Rand schwarz beim INT, Stack, IM 2; `init_tables`, `screens_init`, `shapes_make`, `bd_make`, `pp_make`, `rl_masks`, `pn_init`, `pn_widen`, `pd_init`, `dk_gen`, `cq_roads`, `tk_make`, `zz_make`, `rl_cache`, `ay_tables`, `ay_off`, `at_install`, `ay_resend`, `at_init_slots`, `at_make_rows`, `at_clear`, der Keim von RANDOM, dann `lt_install`. |
| `lt_install` | Ende von `start` | Der späte Code (`render_late.asm`, in Bank 4 gehalten) über den eigenen Code des Starts, dann `restart`. `int_init` (Bank 0): die IM-2-Tabelle, I; die Maschine an ihrem Frame (`PIC_AT_128`; das Tempo: `pn_speed`). |
| `restart` | `lt_install`, Reset | `tv_setup`, `img_clear`, Variablen, `start_attract`; fällt in `main_frame`. |
| `main_frame` | — | Der Zyklus oben. |
| `gf_a`, `gf_b`, `gf_c` | `main_frame` | Ein Spiel-Frame in drei Teilen (das `main_frame` von Next und TS-Conf ohne ihre Bilder): sein Anfang (`read_input`, `prepare`; die Anzeige danach ruft `main_frame`: `collide` oder `display`), die Hauptschleife, der Rest. `gf_busy`: der Weg eines Resets für den Frame, in `gf_a` gewählt und für `gf_b` behalten. |
| `gf_extra` | `main_frame` | Der mittlere Frame eines Zyklus aus 3, ohne Bild: `gf_a`, `collide`, `EI`, `gf_b`, `gf_c`; `gf_fit` = `ints`. |
| `gf_mode` | `main_frame` | Am Ende des Zyklus, die Interrupts aus: die Frames des nächsten Zyklus (`gf_three`; schneller `gf_one`, `gf_two`), siehe oben. |
| `gf_pre`, `gf_mid` | `main_frame` | Vor dem Bild, danach: oben (ein Zyklus von 2 oder 3: `gf_a`, `collide`; `gf_b`, `gf_c`, `gf_extra`). |
| `pn_speed`, `pn_waits` | `int_init`, `gf_speed`; `gf_mid`, `gf_mode` | Das Tempo, schneller der Zyklus von 1 oder 2; die Wartezeiten danach (`pn_tab`). |
| `gf_speed`, `gf_calq` | `gf_mid`, `gf_mode` | Das Tempo neu gemessen; ob es fällig ist (in einem Reset). |
| `irq` | INT | `ints` + 1, AF bleibt, `RET` (`irq_copy`, dasselbe: für die Prüfungen); die Interrupts bleiben aus. |
| `clear_layer2_page` | `gf_b` während `busy` | Die zwei Frames schwarzes Bild von TS-Conf, gezählt (`l2_clear`, `l2_wait`): `pic_start` zeichnet sie schwarz. |
| `BANK n`, `BANK_BC n`, `B4_CALL l` (Makros) | überall | Bank n bei $C000: `LD A,n | ROM_48` / `LD BC,$7FFD` / `OUT (C),A` (BANK_BC bewahrt BC); B4_CALL: Bank 4, Aufruf, zurück zu Bank 0. |

## render.asm: Flusszeilen, Bild, Anzeige

| Routine | von | was und wie | Takte |
|---|---|---|---|
| `display_done` | `main_frame` | Im Frame eines Bildes: `rd_top` = `span_top`, `spr_players`. | |
| `img_clear` | `spans_clear` | Der Code jeder Zeile `black_code`, der Ring von vorn. | |
| `render_line` | `push_line` | `rl_make` (Bank 0: die Zahlen der Zeile, wie sie zu machen ist); an der mittleren Zeile eines Blocks `at_make` (Bank 4); Bank 6: `cl_line`, dann `at_build`, wenn die Farben des Blocks neu sind; wieder Bank 0. | |
| `rl_make` | `render_line` | Die 8 Zahlen der Zeile (Lücken von Wasser und Ufer: `eg_*`, `bg_*` nach `span_top`) in `rl_n`; ihre Muster (`rl_banks`: die des Ufers nach Farbton und Platz, die der Kanten nach Bit 0 des Platzes; Wasser leer). Keine Dekoration auf dem Fluss: `rl_lines`. Sonst (`dk_find`) eine einfache Zeile, deren Dekoration auf ihren Ufern liegt (`cq_make`, `cq_deco`; die Wörter `dk_putb`, über dem Wort eines Uferstücks `dk_putbx`), oder `rl_draw` nach `rl_buf` und darüber ihre Reihe (`dk_put`). | 1 900 |
| `rl_lines` | `rl_make` | Eine Zeile ohne Dekoration: `cq_make` (einfach), sonst `rr_make` (ihre Abschnitte). | |
| `rr_make`, `rr_add` | `rl_lines` | Die Abschnitte der Zeile (Ufer, Kante, Wasser) der Reihe nach: das Muster jedes (`rr_pat`) und der Punkt, an dem er endet (`rr_end`). | |
| `cr_body`, `cw_emit` | `cl_line` | Der Code einer Zeile nach ihren Abschnitten, von rechts: ganze Wörter ein `LD DE,nn` (wenn DE nicht schon dasselbe hat) und je ein `PUSH DE` (`PUSH BC` $FFFF); ein Wort mit Abschnittsenden: die Muster nach `cr_masks` eingesetzt. | |
| `rl_banks`, `rl_cache` | `rl_make` | Das Ufermuster nach der Helligkeit der Zeilenfarbe (wie beim Atari: die Grüntöne, die Straße der Brücke: `rd_pats`, je dunkler, desto mehr Punkte), sein `PUSH` (`PUSH BC` $FFFF; beim Wasser `PUSH AF`, 0) und die Stücke seiner Ufer (`cq_pieces`, 4 Sätze `cq_road`); nur bei geänderter Farbe neu gerechnet. | |
| `rl_draw` | `rl_make` | Die 30 Bytes der Zeile in einem Durchgang von links: Ufer, Kante von 4 Takten auf beiden Seiten jeder Wasserlücke, Wasser, jeder Abschnitt bis zu seinem Ende (`rl_run`). | |
| `rl_run` | `rl_draw` | Ein Abschnitt eines Musters vom Ende des letzten bis Takt A (`rl_dots`: sein Punkt): das erste Byte unter einer Maske (`rl_mask`, `rl_mask2`), die ganzen Bytes dazwischen per Sprung in ein ausgerolltes Füllen, die Punkte des letzten für den nächsten Abschnitt gehalten. | |
| `dk_find`, `dk_put` | `rl_make` | Die Reihe einer Dekoration auf der Zeile: ihre Blöcke in Bank 1 (`dk_tab`: nach Breite und Platz des ersten Punkts, eine ungerade Verschiebung wie die nächste gerade, 2 Punkte weiter links); die letzte wird gemerkt (`dkc_*`): die Reihe der nächsten Zeile ist der nächste Block, wenn der Platz der erwartete ist (`dkc_next`; Byte und Breite in einem 16-Bit-Vergleich), sonst ihre Reihe nach (Platz ihrer Bytes − Platz des ersten) / W; ihre Wörter auf dem Fluss (`cq_w0`, `cq_w1`, `dk_n`) und der Sprung ins LDI (`dk_jp`). Dann (`dk_put`) auf die Wörter von `rl_buf`: jedes OR ihr Bild, AND ihre Reihe $FF (Maske OR Bild). | 1 200 |
| `dk_putb` | `rl_make` | Die Wörter einer Dekoration auf einer einfachen Zeile (`cq_w0` bis `cq_w1`) in `rl_buf`: ihre Reihe, aufs Ufermuster gelegt (`rl_bank`: $FF, $DD, $77, $AA), per LDI kopiert (`dk_jp`, zu 10 Stück; Bank 1 bleibt, Bank 6 setzt `render_line`); ein anderes Muster (das der blinkenden Zeile, $55): es OR das Bild, AND die Reihe $FF. | 1 000 |
| `dk_putbx` | `rl_make` | `dk_putb`, dann ebenso das Wort des Uferstücks darunter (`cq_ovw`) nach `cq_ovm`, dieses Wort aus dem Uferstück genommen (`cq_w0` oder `cq_w1` verschoben). | |
| `cl_line` | `render_line` | Der Code der Zeile an der nächsten Stelle des Rings (von vorn, wenn der längste nicht passt), sein Platz in `ln_lo` / `ln_hi` nach Nummer. Ihn bauen `cq_body` (eine einfache Zeile), `cr_body` (nach Abschnitten) oder nach den Wörtern von `rl_buf` (eine Dekoration darauf): von rechts nach links, das Wort in DE: `PUSH DE`; $FFFF: `PUSH BC`; 0 (Wasser): `PUSH AF`; sonst `LD DE,nn` / `PUSH DE`; dann `LD HL` mit dem Code der vorigen Zeile, `JP (IY)`. | 1 200 |
| `sp_tank`, `sp_tk` | `spr_players`, `sp_set` | Der Eintrag des Panzers: sein Frame mit Maske (Bank 4), durch sie gezeichnet (SE_W 5). | |
| `row_addr` | `pp_make` | Das erste Flussbyte der Zeile B in Bildschirm A. | |
| `pic_start` | `main_frame` | Alles schwarz (`pc_black`: die zwei Frames eines Resets) oder nicht, in Farbe oder nicht (`pc_colour`); `pc_code` der Code der obersten Zeile (`ln_lo` bei `rd_top` oder `black_code`); `PIC_READY`. | |
| `pic_draw` | `main_frame` | Bank 6; `at_pic`; sein erster Sprung (`pd_go`, setzt `at_kind`): in Farbe `at_go` (die Farbzeilen, dann `pd_rows`), sonst `pd_rows`: HL der Code der obersten Zeile, BC $FFFF, AF 0 (`pd_af` per POP), `JP pp_rows`; bei `pp_end` der Stack zurück, `spr_draw` (nicht über einem ganz schwarzen Bild), Bank 0. Das erste Bild setzt die Attribute von Bildschirm A (`screen_attrs`). Nach einem ganz schwarzen Bild eine Schleife bis zum Ende des Frames (`PIC_BLACK_PAD`), damit auch es den nächsten INT passiert. | 43 000 |
| `black_code` | `pic_draw` | 15 `PUSH BC`, `JP (IY)`: eine schwarze Zeile. | |
| `char_put` | `pn_char` | Das Zeichen der Panel-Position A, Glyphe L (`panel_put.asm`, sein Code hier eingebunden; beim Turbo-Build in Bank 3, `pc_char`, dies sein Eingang): die 12 Punkte seiner Zeilen an seinem Byte in Bildschirm A, 8 Zeilen ohne Schleife, jede die nächste per `INC D`, das Ende der Zeichenzeile an bekannter Stelle (`PN_CROSS`; die Stellen der Zeilen Konstanten `PN_AT0`-`PN_AT2`, `PN_ATN`) (`CP_EVEN`: ein Byte und die linke Hälfte des nächsten aus `pn_wfont`; `CP_ODD`: die rechte Hälfte eines Bytes und das nächste aus `pn_wofont`, die Glyphen beim Start um 4 Punkte verschoben; Bank 3 eingeblendet). Der Turbo-Build markiert die Position in `pn_bits` (`PN_MARK`). | ~820 |
| `needle_put` | `pn_frame` | Die Tank-Nadel (3 Punkte, 10 Zeilen) bei Takt A per OR, die 20 Bytes darunter gemerkt (`pn_under`, ab `pn_uaddr`). | |
| `needle_off` | `pn_frame` | Die Nadel abnehmen: die Bytes, über denen sie lag, zurück. | |
| `screen_attrs` | `pic_draw` | Die Attribute von B Zeilen ab HL: die Spalten von Fluss und Panel weißes Papier, schwarze Tinte, der Rest schwarz (das erste Bild: die Zeilen des Panels; die des Flusses `at_kind`). | |

Die Orte der Bilder der Sprites (`SHAPES_FROM`, `O1_N`, `O2_N`, `O4_N`, `PL_N`, `SPR_BANK`,
`PL_BANK`, `TK_BANK`, `sm_map*`, `o1`, `o2`, `o4`, `pn_wfont`, `pn_wofont`, `pl`, `pl_missile`) stehen auch hier.

## render_late.asm: Code, den der Start nicht braucht

Für $93F8 assembliert (nach dem festen Code), im Abbild von Bank 4 gehalten, von `lt_install`
über den Code des Starts kopiert.

| Routine | von | was und wie |
|---|---|---|
| `cq_make` | `rl_lines`, `rl_make` | Eine einfache Zeile (wie die Zeile des Originals, $AA8C: Abschnitte aus ganzen Bytes, Kantenstücke aus einer Tabelle nach ihrem Ort im Byte): die ersten Punkte ihrer Ufer (`cq_x`), 2 oder 4 (`cq_k`), die Stücke der Muster (`cq_hi4`); `cq_on` 0, wenn nicht einfach (blinkend, eine kleine Insel, eine Kante am Ende des Flusses, zwei Ufer in einem Wort). `cq_on`: 0 nicht einfach (zwei Kanten in einem Wort, außer einer schmalen Insel), 1 einfach, 2 eine Dekoration über dem Wort eines Uferstücks (`cq_deco`), 3 eine schmale Insel (ihre zwei Ufer in einem Wort). |
| `cq_body` | `cl_line` | Der Code einer einfachen Zeile von rechts: der Abschnitt ganzer Wörter jedes Ufers (`CQ_RUN`: `LD DE,nn` und je ein `PUSH DE`), sein Stück (1 oder 2 Wörter `cq_pieces`), das Ufer bis zum Anfang der Zeile (`cq_bank`). |
| `cq_bank` | `cq_body` | Ein Uferabschnitt aus ganzen Wörtern, die Wörter einer Dekoration darin aus `rl_buf` (`cq_w0` bis `cq_w1`, jedes `LD DE,nn` / `PUSH DE`), die Wörter des Abschnitts zu beiden Seiten an Ort und Stelle (`CQ_RUN`, ohne Aufruf). |
| `cq_bodyx`, `cq_fix` | `cl_line` (`cq_on` 2) | `cq_body` mit dem Wort des Uferstücks unter der Dekoration in `cq_pieces` ersetzt (`cq_ovp`, `cq_ovm`), danach zurückgesetzt (`cq_fix`, über das gepatchte Ende von `cq_body`); die Zwillingsufer einer Insel: `cq_bankb`. |
| `cq_bankb` | der mittlere Abschnitt von `cq_body` (`cq_ova`) | Das Stück für ein Paar der Inselufer ersetzt, für das andere zurückgesetzt, dann `cq_bank`. |
| `cq_bodyj`, `cq_join` | `cl_line` (`cq_on` 3) | Eine schmale Insel: Ufer 3, das Wort der Ufer 2 und 1 von `cq_join` (`cr_masks`: die Wasserpunkte dazwischen), das linke Wort von Ufer 1, wenn es eines gibt, Ufer 0, das Ufer bis zum Zeilenanfang. |
| `pn_deco` | `dl_deco` | Die Dekorationszeile auf der entstehenden Zeile (ihr Byte, ihre Breite, ihr Bitmap) für `rl_make` (Register über EXX). |
| `cq_deco` | `rl_make` | Ob die Wörter der Dekoration auf den Ufern einer einfachen Zeile liegen (dann setzt `cq_bank` sie ein). Ihr letztes oder erstes Wort das eines Uferstücks (`.ovr`, `.ovl`: `cq_on` 2, das Wort des Stücks in `cq_ovw`, sein Platz in `cq_ovp`), sonst nicht einfach. |
| `sd_base` | `spr_draw` | Der Block der Bilder eines Objekts nach Größe, Parität und Verschiebung (64 Wörter, in einer Seite). |
| `pl_base` | `sp_set` | Der Block der Frames eines Spielers nach Parität und Verschiebung (16 Wörter). |

## colour.asm (Bank 4), colour_a.asm (bei $A334): die Farbe

| Routine | von | was und wie |
|---|---|---|
| `at_make` | `render_line` (die mittlere Zeile eines Blocks) | Die Attributzeile des Blocks (`at_buf`): Ufer-Felder `AT_LAND` (grün), mit Wasser `AT_MIXED`, ganz Wasser `AT_WATER` (cyan), die Straße `AT_ROAD` (weiß); ausgerollt. |
| `at_build` | `render_line` | Die Zeile von Block k zu Code (`AT_SLOTS + 80 k`, Bank 6) wie eine Flusszeile: `PUSH BC` grün, `PUSH AF` cyan, `LD DE,nn` / `PUSH DE`, dann `LD HL` mit dem nächsten Block, `JP (IY)`. |
| `at_pic` | `pic_draw` | Die Art des Bildes (schwarz, schwarzweiß, farbig: `at_state`) hat sich geändert: `at_kind`; in Farbe der Code des ersten Blocks (`at_first`, nach `rd_top`). |
| `at_kind` | `at_pic` | Die Attribute des Flusses einmal (0 oder weißes Papier) und der erste Sprung von `pic_draw` (`pd_go`: `at_go` in Farbe, sonst `pd_rows`). |
| `at_go` | `pic_draw` | BC grün, AF cyan, `JP at_rows`: 18 Blöcke (`LD SP`, `LD IY`, `JP (HL)`, von `at_make_rows` gemacht), der letzte springt nach `pd_rows`. |
| `at_install` | `start` | Der Farbcode bei `AT_CODE`, `spr_draw` bei $A000, `ay_noise` bei $A600; die Periode des Rauschens 31; `sd_rlo`, `sd_rhi`. |
| `pp_make` | `start` | `pp_rows`: die Zeilen 0-159, je 8 Bytes: `LD SP` mit dem Ende der Zeile in Bildschirm A, `LD IY` mit dem nächsten Block (beim letzten `pp_end`), `JP (HL)`. |
| `cq_roads` | `start` | `cq_road`: `cq_pieces` mit den 4 helleren Farbtönen des Ufers. |
| `at_init_slots`, `at_make_rows`, `at_clear` | `start` | Der Code der Blöcke schwarz, `at_rows`, noch nichts gemacht. |

## render_init.asm: die Arbeit des Starts

| Routine | von | was und wie |
|---|---|---|
| `screens_init` | `start` | Das Bitmap von Bildschirm A gelöscht (die Attribute schwarz bis zum ersten Bild). |
| `shapes_make` | `start` | Bank 7. Tabellen: `S1_EVEN`, `S1_ODD` (die 8 Punkte eines Bytes als 12, nach der Parität des ersten Takts), `D3` (jeder Punkt dreifach). Die Zeilen der Objekte werden in `sm_map1/2/4` nach Typ markiert (ihre Arten, in beide Richtungen, und die Explosionen); `.map` gibt jeder markierten Zeile ihr j und macht sie: `.s1` (beide Paritäten, 8 Verschiebungen: `o1 + 3 j` in 16 Blöcken zu `O1_N` × 3; der Ballon gemischt, `.mix`), `.s2` (`o2 + 4 j`), `.s4` (`o4 + 7 j`), jeweils über `.moved` (die Bytes, dann 7-mal einen Punkt weiter rechts); `.words` die Versätze der Karten (3 j, 4 j, 7 j). Bank 3: `pl_make`, die Rakete (`pl_missile`, 8 × 4 Bytes), die Zeile des Geschosses (`bl_tab`, `.bl8`; bei ungeradem Takt sein Punkt und der nächste). |
| `stretch` | `shapes_make` | Die 8 Punkte eines Bytes, jeder so breit wie in einer Liste, in 24 Bits. |
| `pl_make` | `shapes_make` | Die 10 Frames des Flugzeugs, 8 des Panzers und 7 der Granate (Zeiger auf die Formen des Cartridge): die Zeilen jedes Frames von der ersten nicht leeren bis zur letzten, verschoben, in `pl` (`.single`); in `pl_trim` das k der ersten, die leeren Zeilen oben, die Zahl der Zeilen. |
| `bd_make` | `start` | Die Zeilen der Brücke (Art 14, `o4`, jede Verschiebung) abwechselnd per AND mit $77 und $DD, das Muster mit dem Bild verschoben (Verschiebung s: um s Punkte rotiert), wie das `u4` des 48K und des Turbo-Builds (beim Zeichnen verschoben): in den drei Builds gleich. |
| `rl_masks` | `start` | `rl_dots` (der Punkt eines Takts), `rl_mask`, `rl_mask2`. |
| `pn_widen` | `start` | Die 64 Zeichen der Anzeige (`pn_font`) 12 Punkte breit in `pn_wfont` (Bank 3). |
| `dk_gen` | `start` | Die verschobenen Reihen der Dekorationen in Bank 1 (`dk_tab`: nach Breite und Platz des ersten Punkts): für jede Breite und 4 Verschiebungen (erster Punkt 0, 4, 8, 12 im Wort) werden Maske und Bild jeder Reihe gerechnet, dann wird sie als 5 Reihen Wörter gespeichert, jede auf ihr Muster (`dg_pats`: $FF, 0, die Ufermuster $DD, $77, $AA; das Muster AND die Maske, OR das Bild): 14 620 Bytes. |
| `tk_make` | `start` | Die Frames des Panzers aus den Zeilen von `pl` mit einer Maske (seine Punkte und die daneben, eine Zeile mehr oben und unten), verschoben, in Bank 4: 4 Bytes pro Zeile (`TK_ROW` 8, `TK_N` 77 Zeilen), das erste das Byte links davon (nur seine Maske: der Punkt links von einem Punkt in Bit 7, wie beim 48K und Turbo-Build). |
| `zz_make` | `start`, nach `tk_make` | Die ungeraden Zeilen der Bilder umgekehrt (`o1`, `o2`, `pl`, `pl_missile`: nach der Adresse der Zeile), damit `spr_draw` die Zeilen abwechselnd zeichnet. |

## spr_draw.asm: die Sprites über dem Bild

`spr_draw` (das Abbild in Bank 4, von `at_install` nach $A000 gesetzt) geht `spr_tab` in seiner
Reihenfolge durch, über die eingeschalteten Einträge: das erste Byte seiner Zeile über `sd_rlo` /
`sd_rhi`; das Bild eines Objekts (Bank 7: der Versatz nach der Karte + `sd_base` nach Größe,
Parität und Verschiebung); eines Spielers (Bank 3, oder 4 beim Panzer). Dann nach Breite (`SE_W`
in IYH): `.w3` (3 Bytes pro Zeile über `POP`, OR), `.w4` (4 über `POP`), `.x3` (3 per XOR: die
Jets), `.m3` (der Panzer: Maske und Bild über `POP DE`, AND, dann OR), `.w7` (7, OR), `.b1` (das
Geschoss: seine 3 Bytes aus dem Eintrag, jede Zeile). `.x3`, `.w3`, `.w4` zeichnen die Zeilen
abwechselnd von links nach rechts und zurück (`.a3f`, `.b3r`, `.a3r`, `.b3f`; `.a4f`, `.a4r`: die
Richtung der ersten Zeile nach Bit 0 der Adresse des Bildes, Bit 2 bei 4 Bytes); `SD_CNT` die
Zeilen bis zum Ende einer Zeichenzelle, `SD_NX` die nächste Zeichenzelle (wie vom ersten Byte der
Zeile aus: K von `SD_ROW`, `SD_NX`), `SD_ROW` eine Zeile tiefer. Die Interrupts sind aus: `POP`
liest das Bild (`sd_sp` der Stack).

## sprites.asm: die Sprite-Einträge

Ein Eintrag (8 Bytes, `SE_*`): seine erste Zeile auf dem Fluss ($FF: aus), die Zahl der Zeilen,
Byte, Verschiebung (0-7), beim Geschoss seine, Breite (3, 4, 7; 1: einfach per XOR; 2: das
Geschoss; 5: per Maske), Bild (bei einem Objekt seine Zeile und Größe; bei einem Spieler eine
Adresse). `SPR_N` = 16 in der Reihenfolge des Zeichnens: Geschoss, Rakete, Granate, 11 Slots,
Panzer, Flugzeug.

| Routine | von | was und wie |
|---|---|---|
| `obj_off` | `display` | Die Einträge der Slots aus (ausgerollt). |
| `ds_obj` | `display`, je Objekt (`render_late.asm`) | Sein Eintrag in einem Durchgang, die Werte in Registern: die Zeilen auf dem Fluss (das niedrige Byte von `ds_rowp`: die Zeile seines Bildes), die Karte nach Größe (0, 1, 2; + 4 die des ungeraden Taktes: bei einem einfachen nach der Parität von X, beim Tanklager nie, beim Ballon immer), die Breite (3, 4, 7; 1 beim Jet per XOR), der Punkt von X (`sx_dot`). |
| `spr_players` | `display_done` | Die Einträge der Spieler: das Flugzeug (Frame nach `pl_trim`, `sp_seta`), das Geschoss (8 Zeilen; seine Zeile aus `bl_tab`), der Panzer (`sp_tank`), die Rakete des Hubschraubers, die Granate. |
| `sp_set` | `ds_obj`, `spr_players` | Der Punkt auf dem Bildschirm (`sx_dot` über DE: sein Byte und seine Verschiebung), die Parität eines einfachen (+4); Zeilen über dem Fluss verworfen, unter ihm gibt es keine; das Bild eines Spielers `pl_base` + 3 k; der Rakete `pl_missile + 4 s`; des Panzers `sp_tk`. |
| `sp_seta` | `spr_players` | `sp_set` immer mit dem Bild der geraden Takte (dem dickeren). |

## panel_pn.asm: die Anzeige, die Dekorationen

| Routine | von | was und wie |
|---|---|---|
| `pn_init` | `start` | Der Zeichensatz der Anzeige, wie das Spiel ihn bei $0800 baut (die Schrift des Betriebssystems und die Zeichen des Cartridge), in `pn_font`; alles zeichnen. |
| `pn_frame` | `gf_c` | `panel_colours` (src/panel_colours.asm), `pn_reblink`; die geänderten Positionen (`pf_dirty`) oder alle 10 pro Frame (`pn_rest`; zuerst die Nadel weg); die Nadel, wo der Treibstoff jetzt ist (verschoben: `needle_off`, `needle_put`). |
| `pn_char` | `pn_frame` | Der Zeichencode einer Position an `char_put` (beim 128K, `PN_GLYPH_BANK0`: die Glyphe hier, 0 für die Farbe, die ausgeht; bei den anderen in `char_put`). |
| `pn_reblink` | `pn_frame` | `panel_reblink.asm` (beim 128K im späten Code, beim Turbo-Build in Bank 3 über `panel_put.asm`, beim 48K ebenda): die Farbe, die ausgeht, hat gewechselt (`pn_blink`): die Nadel weg, die Zeichen dieser Farbe neu gezeichnet (ausgegangen: nicht zu sehen). |
| `pd_init` | `start` | Für jedes Byte aus 4 Takten einer Dekoration: die Masken ihrer 6 Punkte, schwarz, Ufer und Kante (`pd_black`, `pd_bank`, `pd_edge`). |

## sound_ay.asm, load_rom.asm, unpack.asm

- `sound_ay.asm`: `src/ay_tones.asm` und `src/ay_one.asm` (ein AY: POKEY 1 auf A, 3 auf C, 2 und 4
  auf B, 2 vor 4; `ay_out` nur die geänderten Register, `ay_shown`; `ay_resend` alle);
  `ay_noise` (`src/sound_ay_noise.asm`) im Abbild von Bank 4, bei $A600.
- `load_rom.asm`: das Cartridge über TR-DOS (#3D13): Laufwerk A, dann B; das Verzeichnis wird an
  den Platz des Atari-RAMs gelesen, RIVERRAI.D (in beliebiger Schreibweise) gefunden und nach
  $A000 gelesen; ein Diskettenfehler kommt über `lr_derr` zurück (der Rücksprung von TR-DOS ins
  BASIC abgefangen: `lr_hook`); ohne die Datei `lr_msg` und eine Taste.
- `load_tap.asm` (`-DTAPE`, der Build fürs Band): das Cartridge vom Band über LD-BYTES des ROMs:
  der nächste Block 8192 Bytes lang (ein Header davor übersprungen). Währenddessen die Meldung auf Blau (`lr_msg`, ohne auf eine Taste zu warten: `LR_NO_KEYS`), der Rand blau zwischen den Streifen; geladen, sofort schwarz.
- `unpack.asm`: der Entpacker von RIVERRAI.C (nach $6000 kopiert) und die beim Build von
  `lz_pack.lua` gepackten Ströme: Bank 0, das Programm, der Code von Bank 4.

## Die eigenen Dateien des Turbo-Builds

| Datei | was |
|---|---|
| `cfg.inc` | Die Module des Builds: `PN_ONE_SCREEN` / `PN_TWO_SCREENS`, `PN_RING_C000` / `PN_RING_8000`, `PN_SPR_MOVED` / `PN_SPR_PLAIN`, `PN_DECO_MOVED`, `PN_COLOUR`; `BUILD_TURBO` wählt die des Turbo-Builds. |
| `pic_two.asm` (Bank 7) | `pic_draw7`: das Bild in den nicht gezeigten Bildschirm (B, solange A gezeigt wird, sonst A): `pt_hi` und `spr_draw7.scr` nach dem Bildschirm, der Sprung von `at_go` nach `at_rows` oder `at_rows_b` (die 18 Blöcke der Farbzeilen, ein Satz je Bildschirm), `at_pic`, die Zeilen (`pd_rows`), die Interrupts die ganze Zeit aus; bei `pp_end` `spr_draw7`, `pic_show`. `pic_flip` (beim INT: `pn_copy`, der gezeigte Bildschirm per `pn_7ffd`). `pn_copy`, `pn_char2`, `pn_cp2`: die Stelle der Nadel in B damals (`pn_bwas`) und jetzt, die markierten Positionen, jede aus A nach B in zwei einfachen Schleifen um das Ende der Zeichenzeile. |
| `render.asm` (`PN_RING_8000`) | `pd_rows` (die Seite $8000): Bank 5 bei $C000 für die Zeilen von Bildschirm A, Bank 7 bleibt für die von B; `pd_end` (der des letzten Blocks: sein Stack der Wächter `pd_af`, Bank 7, `pp_end`). |
| `spr_plain.asm` (Bank 7, `SPR_DRAW_AT`) | `spr_draw7`: die Einträge von `spr_tab`, die Bilder nicht verschoben, die Interrupts aus (`.ei`: wie sie waren zurückgesetzt), SP in `sd_sp` gesichert. `.scr`: das erste Byte der Zeile im gezeichneten Bildschirm; `.fits`: der Code nach Breite und Verschiebung, B und C die Zeilen bis zum Ende des Zeichens und danach, SP das Bild. Einzelne und Jets `SP_ROW2` (`POP DE`, verschoben in E, D, A: rechts um n < 5, links um 8 − n), Doppelte `SP_ROW3` (`POP DE`, `DEC SP`, `POP AF`; AF' ein Teil des dritten), Vierfache `.w6` (3 `POP BC`, jedes Byte über `HT` per `SP_QB`), die Zeilen per `INC H`, `DJNZ`, `.nx` (das nächste Zeichen, zurück über `.nxj`), `.nxe` stellt den Stack zurück. Der Panzer `.tk`: seine Zeilen per `POP` (Maske m0-m2, Bild p0-p2), rechts (`.tkr`) oder links (`.tkl`) über die Schrittketten `.tsrm`, `.tsrp`, `.tslm`, `.tslp` (7 Bytes je Schritt, eine Seite, über ihr Low-Byte betreten), ihre Enden (`.tsrmj` …) zu den Schreibzugriffen nach seiner Stelle (`.tktab`: alles auf dem Bildschirm; jenseits des linken Rands die Bytes 1-3; jenseits des rechten 1-3 Bytes ab Spalte 31 rückwärts); `.tkd` die nächste Zeile. `.redge` ein Objekt jenseits des rechten Rands, `.rbe` das der Kugel. ~26 300 Takte je Bild (der Spieler mit voller Geschwindigkeit ab Brücke 50). |
| `spr_plain_init.asm` | Die Bilder beim Start 1,5-mal so breit gemacht, nicht verschoben: `shapes_make`, `pl_make` (nach `u1`, `u2`, `u4`, `ppl`, `pmis`), `tk_make` (6 Bytes je Zeile: seine Maske und sein Bild, beide Paritäten, einen Punkt nach rechts), das v der Karten. |
| `sp_tank.asm` (Bank 0) | `sp_tank`: der Eintrag des Panzers (sein Frame in Bank 7). |
| `panel_put.asm` | `char_put` (`pc_char`), `needle_put` (`pc_needle`), `needle_off` (`pc_noff`): beide Builds; beim Turbo-Build in Bank 3 mit seinen Glyphen, die Positionen in `pn_bits` markiert, die Nadel in `pn_any`. |
| `lm_rl.asm`, `lm_drot.asm`, `lm_runs.asm`, `lm_draw.asm`, `lm_emit.asm`, `lm_tables.asm`, `late_cq.asm`, `late_deco.asm`, `late_emit.asm` | Der Zeilenbauer in Teile zerlegt, jeder dort eingebunden, wo er im 128K-Build stand (dieser Build Byte für Byte derselbe); der Turbo-Build assembliert sie in Bank 4 bei $C000 (`lm_image`), `render_line` sein Eingang. |

## Die eigenen Dateien des 48K-Builds (`BUILD_48K`, in Arbeit)

| Datei | was |
|---|---|
| `render48.asm` | Das Bild des 48K: ein Ring des Codes der Zeilen. `render_line` (`rq_make`: Farbe und Dekoration der neuesten Zeile in `rq_new`; die 16 Zeilen ältere (`rl_line`) aus ihrem Eintrag in `rq`: ihre 30 Bytes in `rl_buf`, ihre Dekoration per `pd_put`, dann `cl_gen`: ihr Code von rechts, 15 `PUSH` und `JP (IY)`: $0000 per `PUSH AF`, $FFFF per `PUSH BC`, das erste andere Wort einmal in DE und `PUSH DE`, der Rest über HL mit `LD HL,nn` oder `LD H,n` / `LD L,n`, wo sich ein Byte änderte; das Wort in B, C, die Wörter von DE und HL in seinen eigenen `CP`s, die `JR`s zu ihren Ladern nach dem Laden umgestellt), `cl_make` (der Code an die nächste Stelle des Rings, die Stücke von `rv_regs` in 32-Byte-Einheiten, über `cl_tmp`, wo dem Stück `CL_MAX` fehlt), `cl_drop` (die ältesten Zeilen, deren Code überschrieben wurde: `cl_black`; `CL_AGE` hält sie unter 256), `pic_draw` (schwarz oder `rv_draw`; die Attribute des Flusses ab Reihe `RV_TOP`), `rv_draw` (die Sprites in `CO_LST` in der Reihenfolge des 128K: der von `spr_tab`, Kugel, Rakete, Granate und Panzer nach ihren Schlüsseln, das Flugzeug zuletzt; `co_sort`: sie in `co_sq` nach den Paaren ihrer ersten Reihen; dann `co_run` in main48.asm: die Reihen des Flusses zwei auf einmal ab einer geraden (`rv_rows.two`), dann `co_mrow`: die eingeschalteten Sprites (`co_tab`, nach ihren Plätzen, $FF danach) je ihre zwei Reihen (`co_resume`), die dort startenden (`co_nk`, `co_nkp`) darunter (`co_start`, auf einem freien Stack von `CO_STK`); die Reihen ohne Sprites in einem Zug), `rv_rows` (Reihen von `rv_r1` bis A, seine Schleife in den anderen Registern: HL' das Ende der Reihe im Bildschirm (`rv_ix`), DE' ihre Zeile in `ln_lo` (`rv_ln`), B' die übrigen Reihen; in jeder der Code der Zeile per `JP (IX)`, SP aus HL', zurück per `JP (IY)`; AF' hält $0000), `sx_get`, `river_attrs`, `screen_attrs`. Der INT (`int48.asm`) stellt nur die 2 Bildschirmbytes unter SP wieder her; dort auch `co_yield`, `co_resume`, `co_done` (BC, HL, IX, IY eines Sprites auf seinem Stack); `ih_ahead`: ein Frame, das m48 vor seinem INT ausgeführt hat (dieser INT führt keines aus). |
| `spr_plain.asm` (`PN_48K`) | `spr_one`: ein Eintrag gezeichnet (SP gesichert, `.drawn`); `.ei` ein NOP; die Bilder der Spieler von den Karten der Objekte an $80 unterschieden (sie liegen in der Seite $8000). |
| `spr_plain_init.asm`, `sprites.asm`, `ds_obj.asm` (`PN_48K`) | `pl_make`: die geraden Zeilen des Flugzeugs und die der Granate in `ppl`, die des Panzers im Bildschirm (`PL_TMP`) für `tk_make`; `sp_set`, `sp_seta`, `ds_obj` per `sx_get`. |
| `unpack.asm` (`PN_48K`) | Bei $6000: der Strom von Bank 0, `load_rom`, der Strom des Programms, `start`. |

Speicher (der 48K-Build): $4000 der Bildschirm; $5B00 8 Fächer (beim Start `ay_fntsc`, nicht
benutzt); $5C00 die Variablen (`ay_fpal` $5C8F), `spr_tab` $5E00, der Code des AY-Rauschens
`ay_noise` $5EC0, die 128 Bytes des Stacks unter $6000; $6000 das RAM des Atari (ein Fach bei
$60E0, `ln_lo`, `ln_hi` $6100, `rl_dots` $6300, die Variablen von `rq` $64C8, ein Fach bei
$64E0, eines bei $6560, `rq` $6580, die Glyphen des Panels `pn_wfont` $6B00, `pn_gmap` $6F00, 6
Fächer bei $6F40, 5 bei $7040 hinter den Zeichen des Panels, die Kollisionstabellen $7100); $8000
das Programm (`render_line` $8291, `rv_draw` $87AC, `spr_draw7` $8F70) bis $97B2, 2 Fächer,
`sm_map1` $9800, `INT_TABLE` $9B00, `u1` $9C01, `ppl` $A0F9, `TK_AT` $A273, 115 Fächer ab $A620
(dort der Startcode, bis er gelaufen ist) bis $B47F; $B48D die Daten des Moduls; $C000 das Spiel
(Bank 0: `ay_frame` $F780, `gf_mid` $FA22, `collide` $FCBD), 8 Fächer ab $FF00. 147 Fächer in
allem, 146 nötig.

## Werkzeuge (`src/pentagon/tools/`)

- `pncheck.cpp`: startet den Test-Build (`-DTEST`) auf dem Pentagon aus Xpeccy+ neben dem
  C++-Port: der Zustand des Spiels, der Flussgenerator und die Anzeige nach jedem Frame; der Code
  jeder Flusszeile wird dekodiert und mit der Zeile verglichen, aus der er gemacht ist, die
  Zeilen jedes Bildes mit ihren Zeilen; der Ring belegt nie eine Zeile, die ein Bild noch
  braucht. Seine Optionen stehen im Kopf der Datei.
- `mktrd.py`: die Diskette (TRD oder SCL) mit RIVERRAI.B, RIVERRAS (der Geschwindigkeitstest),
  RIVERRAI.C (der 128K-Build), RIVERRAT (der Turbo-Build) und, mit einem ROM, RIVERRAI.D.
- `mktap.py`: das Band mit dem BASIC-Lader, "Speed", dem 128K-Build, dem Turbo-Build und, mit einem
  ROM, dem Modul; `rom2tap.py`, `rom2trd.py`: Ihr ROM auf ein Band, auf eine Diskette gebracht.
- `pndetect.py`: der Geschwindigkeitstest (ein Frame bei $8000 gezählt, 35 Takte je Zählschritt;
  3 000 oder mehr: 7 MHz und darüber), für Diskette und Band.
- `over.py`, `slow.py`, `symmap.py`: `PNOVER` / `PNSLOW` nach Routinen (`symmap.py`: Adresse und
  Bank bei $C000 zum Namen einer Routine).
- `cycles.py`: zwei `PNCYC`-Dateien im Vergleich: Frames und Arbeit der Zyklen, die langsamen.
- `beam.py`: die Bilder von `PNBEAM` gegenüber dem Strahl: das Fenster jedes Bildes und sein
  (gezählt ab dem INT-Handler, 20-23 Takte nach dem INT; die 17 989 des Strahls sind Xpeccy+s
  Pentagon-Aufteilung). eigener Start. `PNMACHINE=ZX128`: die 14 365 des 128K und 228 pro Zeile. `PNTURBO=2`: in den Takten des Prozessors, doppelt so viele wie die des Strahls.
- `routes.sh`: die langsamen Bilder über die Seeds 1-27 des erfundenen Spielers ab Brücke 1 (FRAMES
  Spiel-Frames: 8 600 bis etwa Brücke 10, 18 500 bis etwa Brücke 20), je Seed, ihre Zahl, Summe
  und das schlimmste: den Gewinn einer Änderung misst man über alle, nicht über eine Route.
- `pncheck` mit dem Turbo-Build: PNMACHINE=P1024, SCORPTP, ATMTP (PNATMWAIT); die Schreibzugriffe
  der Sprites werden auf ihre Stellen geprüft, die Anzeige von B auf die von A, wenn B gezeigt wird;
  PNFRAMES (PNCOUNT), PNHEAVY mit PNFRAMEPROF (PNFRAMEFROM), PNLONG, PNSHOT/PNSHOTN, PNSHOTHASH (PNHASH31).
- Die Messoptionen von `pncheck`: PNOVLO/PNOVHI (mehr Bilder in PNOVER), PNPHASE (seine Takte nach
  Teilen des Zyklus), PNSPRB, PNSND, PNSKIP (eine Zeile je Bild: was ein Weglassen von Arbeit
  bestenfalls brächte: Sprite-Bytes über leeren, AY bei unverändertem POKEY, Wörter, die schon auf
  dem Bildschirm stehen).
