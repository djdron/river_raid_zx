# Der gemeinsame Assembler-Quelltext, Datei für Datei

[English](CODE.md) | [Русский](CODE.ru.md) | [Українська](CODE.uk.md) | Deutsch | [Polski](CODE.pl.md) | [Italiano](CODE.it.md) | [Español](CODE.es.md) | [中文](CODE.zh.md) | [日本語](CODE.ja.md)

Für Z80-Programmierer, die den Code lesen oder schneller machen wollen: der Code, den alle Ports in `src/` teilen (die Spiellogik, der Flussgenerator, die Platzierung der Objekte und die Kollisionen, die Zeichen des Panels, der Soundtreiber und POKEYs Samples). Für jede Datei: was darin ist, die Aufgabe jeder Routine, wer sie wann aufruft, wie sie arbeitet und was sie kostet (die Takte des Next, A / B wie in [next/CODE.de.md](next/CODE.de.md)). Was sich zwischen den Maschinen unterscheidet, steht unter `ifdef NEXTBUILD` / `TSBUILD` / `PNBUILD`; die eigenen Dateien jeder Maschine stehen in [next/CODE.de.md](next/CODE.de.md), [tsconf/CODE.de.md](tsconf/CODE.de.md) und [pentagon/CODE.de.md](pentagon/CODE.de.md). Das Warum hinter dem Entwurf steht in [next/NOTES.de.md](next/NOTES.de.md) und [HANDOFF.de.md](HANDOFF.de.md); das Bild in einfachen Worten in [docs/HOW_IT_WORKS.de.md](docs/HOW_IT_WORKS.de.md).

## Die Reihenfolge im Frame

Was im Frame wann berechnet wird. Dieser Teil ist in allen Ports gleich (`main_frame` in der river_raid.asm jedes Ports; ein Reset hat seinen eigenen kurzen Weg, dort beschrieben):

1. Der Schnappschuss für das Bild, `read_input`, `prepare` (Panzer und Granate unter dem Bildschirm, Leben, Brücken, Punkte).
2. `display`: `dh_lists`, `obj_off`, `dh_sprites` (`dh_pf`: Flugzeug, Kugeln, Rakete und Panzer gegen das Ufer; `dh_pair`: die Sprites untereinander). Dann für jeden Objekt-Slot: `ds_obj` (sein Sprite, je Port eigen), `ds_edge_test` (Berührung des Ufers, zum Wenden), `dh_obj` (Treffer von Kugel, Granate und Flugzeug). Im Frame ohne Bild führt der Pentagon `collide` aus: dasselbe ohne `obj_off` und `ds_obj`.
3. `build_sprites`: Flugzeug, Kugeln, Rakete, die Dekorationen des Ufers.
4. `main_loop`: `random_read`, `drive_tank`, `move_objects` (Schritt, Animation und Wenden nach dem Berührungsflag aus 2), dann `fly_plane` (`crash` oder `explode` nach den Kollisionen aus 2, `steer`, `change_speed`, Schuss) oder die Explosion und ein neues Leben. Dann `main_loop_end`: `move_missile`, `move_shell`, `scroll_river`. Für jede neue Flusszeile `push_line`: `next_line` (`count_lines`, `change_island`, `move_bank`, `start_decoration`, `draw_line` mit `place_object`, `scroll_objects`), dann zeichnet `render_line` die Zeile ins Bild.
5. `vbi`: `sound_driver` (die POKEY-Register für den nächsten Frame), `bank_colour`, `scroller_step`, `random_step`, der Framezähler.
6. `wait_frame`, dann der eigene Teil des Ports (unten), und wieder 1.

Die Kollisionen aus 2 werden am schon gezeigten Bild berechnet, und 4 liest sie im selben Frame. So war es auch auf dem Atari: Die Hardware fing Kollisionen, während sie den Frame zeichnete, und das Spiel las sie danach.

Das Eigene der Ports:

- **Next** („Das Frame“ in [next/CODE.de.md](next/CODE.de.md)): `wait_frame` fragt die Zeile des Strahls ab (208 NTSC, 220 PAL); `apply` schaltet alles auf einmal (Scroll und Farben von Layer 2, Attribute der Sprites, Kacheln des Panels, die Liste des Coppers); `pokey_frame` legt die Samples des Frames in den Ring des DAC und seine Töne auf den AY.
- **TS-Conf** („Das Frame“ in [tsconf/CODE.de.md](tsconf/CODE.de.md)): `wait_frame` wartet per HALT auf den Frame-INT unter dem Panel; dann `apply`, `panel_draw`, `snd_frame`. Mit dem General Sound schickt `apply` der Karte die Register, und `snd_frame` gibt nur die AY-Töne aus. Mit dem Covox macht `snd_frame` die Samples selbst, und der Zeilen-INT gibt sie ~320-mal pro Frame aus.
- **Pentagon** („Der Zyklus“ in [pentagon/CODE.de.md](pentagon/CODE.de.md)): ein Bild alle 2 Frames, oder alle 3, solange 2 nicht reichen (`gf_extra`, `gf_mode`). `main_frame` macht HALT, beendet den letzten Frame (`gf_c`: `vbi`, die Anzeige, der Ton des AY), beginnt den nächsten (`gf_a`: `read_input`, `prepare`; `collide`, nur der Spielteil der Anzeige), zeichnet das vorige Bild hinter dem Strahl mit ausgeschalteten Interrupts (`pic_draw`), dann den Rest dieses Frames und den ganzen nächsten (`gf_b`, `gf_c`; `gf_a`, `display` mit den Sprite-Einträgen, `gf_b`).

## play.asm: die Hauptschleife (A197–A6EA)

Die Spiellogik, die das Original in seiner Hauptschleife ausführt, wie der C++-Port sie hat. Der
Zustand liegt an den RAM-Adressen des Originals.

| Routine | aufgerufen | was und wie | A / B |
|---|---|---|---|
| `main_loop` | `main_frame` (nicht während eines Resets) | A197–A6EA: liest RANDOM (`random_read`), das Flugzeug (`fly_plane`) oder die Explosion/Wiederkehr (`respawn_or_game_over`), `drive_tank`, `move_objects`, dann `main_loop_end`. Kehrt früher zurück, wenn ein Reset beginnt. | 620 / 620 |
| `main_loop_end` | `main_loop`, `finish_reset` | A5B7–A6EA: die Rakete und die Granate (`move_missile`, `move_shell`), `scroll_river`, START/SELECT. | 180 / 170 |
| `scroll_river` | `main_loop_end` | A6FD: die Geschwindigkeit zweimal pro Frame zu einem Bruch addiert; jeder Übertrag ist ein `push_line` (eine neue Flusszeile: der teure Teil, siehe river_gen). | 140 / 160 |
| `fly_plane` | `main_loop` | A3E9–A5B4: Treibstoff, Steuern (`steer`), Geschwindigkeit (`change_speed`), Schießen, die Kugel (`move_bullet`), die Folgen der Kollisionen: `explode` (ein Objekt abgeschossen oder gerammt: Punkte), `crash`. | 290 / 480 |
| `steer`, `change_speed` | `fly_plane` | Das X des Flugzeugs mit einem Bruchteil unter einem Pixel; die Geschwindigkeit $40–$FE. | |
| `explode` | `fly_plane` | A4E0–A589: Der Slot wird eine Explosion, die Punkte (BCD), der Bonus einer Brücke. | |
| `crash` | `fly_plane`, `explode` | sub $B1C0: Das Flugzeug stürzt ab, mit einem Ereignisgeräusch; `section_checkpoint`. | |
| `move_bullet` | `fly_plane`, `crash` | BULLET_Y = A (das Original zeichnet das Geschoss auch in die Zeilen von Missile 2; `dh_lists` nimmt sie aus BULLET_Y). | |
| `new_game`, `reset` | START, Game Over, neues Leben | sub $B0F1: Fluss und Objekte zurückgesetzt (`restore_checkpoint`), keine Zahlen einer Zeile (`spans_clear`), `busy` = 13 oder 8 Bilder. | |
| `clear_layer2_page` | `main_frame` während `busy`, `restart` | Zwei der 10 Seiten von Layer 2 pro Frame gelöscht (`l2_clear` zählt); keine im ersten Frame des Resets (`l2_wait`: sein Bild wird noch gezeigt), und `apply` versteckt währenddessen die Zeilen des Flusses (`l2_hidden`). ~1 100 pro Frame im Mittel über A, aber eine Seite sind 8 KB Schreibzugriffe in den Frames, in denen es läuft. | 1 100 / 570 |
| `finish_reset`, `finish_respawn`, `respawn_or_game_over` | | Nach dem Reset: die Dekorationen weg mit dem Bild (`deco_clear`), der Fluss geht ab dem Kontrollpunkt weiter, der nächste Spieler oder Game Over. | |
| `swap_players`, `update_high_score`, `set_up_game`, `select_game` | | Zwei Spieler, Rekord mit seinen Prüfbytes, die Spielnummer. | |
| `show_lives`, `show_score`, `show_bridges`, … | die Schleife, der VBI | Die Zeichen des Panels im RAM des Atari ($1000). | 620 / 720 |
| `print_bcd` | die `show_*` | B086: BCD-Bytes als Ziffern, führende Nullen leer. | 1 200 / 1 400 |
| `read_input` | `main_frame` (nicht in Test-Builds) | Die Tastatur (Q A O P, Space/M, Enter, G, H, CAPS + 1/2; auf dem Next und TS-Conf C und V, die Palette: `pal_toggle`), Kempston 1 und 2 und das Mega-Drive-Pad in die Joystick-, Feuerknopf- und Konsolenbytes des Atari. T (beim Drücken) schaltet `tm_show` um, aus: die Fallback-Farbe schwarz. Auf TS-Conf und dem Pentagon: kein CAPS + 1/2, ein Kempston für beide Spieler, kein Mega-Drive-Pad. CAPS + 3 die Geschwindigkeit der CPU reihum: beim Next 28, 14, 7, 3,5 MHz (`cpu_down`), bei TS-Conf 14, 7, 3,5 (`cpu_spd`). C auf dem Pentagon: Farbe oder schwarzweiß (`colour_on`). | — |

## game.asm: Spielteile pro Frame und der VBI

| Routine | aufgerufen | was und wie | A / B |
|---|---|---|---|
| `random_read` | `main_loop` (A205) | POKEYs RANDOM: der 17-Bit-Zähler, wie er am Lesepunkt steht. Die Prüfungen zählen diese Lesezugriffe. | |
| `random_step` | `vbi` | Der Zähler ein Frame weiter: eine feste lineare Abbildung (17 Spalten in `random.inc`, NTSC oder PAL), 4 Bit auf einmal: für jedes der 4 Nibbles der Bits 0–15 ein 3-Byte-Eintrag von `rnd_tab` (Seite 1, 256 Byte ausgerichtet: 64 k + 4 v) per XOR, die Spalte von Bit 16 (`rnd_col16`), wenn gesetzt. War Bit für Bit, ~2 300. | 560 / 560 |
| `rnd_tables` | Ende von `tv_setup` | `rnd_tab` und `rnd_col16` aus den Spalten der Norm (`rnd_cols`): jeder Eintrag das XOR der Spalten seines Werts. | |
| `bank_colour` | `vbi`, `start_attract` | sub $AFD0: der Farbton des Ufers (wechselt, während oben eine Brücke hereingezeichnet wird). | 200 / 200 |
| `start_attract` | `restart` | Der Zustand des Attract-Modus an seiner ersten Zeile (Spiel 1, kein Flugzeug). | |
| `push_line` | `scroll_river`, `start_attract` | Eine neue Flusszeile: `next_line` (river_gen) schreibt die Zahlen der Zeile (`draw_line`), dann bei `line_done` rückt das Scrollen eine Zeile weiter und `render_line` zeichnet sie in Layer 2. | |
| `prepare` | `main_frame` | AE99–AF38 am Anfang des Frames: Panzer und Granate unten aus dem Bild verschwunden, die Farbe der Granate, Leben, Brücken und Punkte im Panel. Das Original legt die Formen auch in den Player-Missile-Speicher; hier nehmen Sprites und Kollisionen sie aus dem ROM. | ~2 000 (3 000 mit den Kopien) |
| `drive_tank` | `main_loop` | A21B: Der Panzer auf der Straße fährt, schießt an der Flusskante. | |
| `move_objects` | `main_loop` | A26C–A2ED: Die Objekte in den Slots werden animiert und bewegt (Schiffe und Hubschrauber wenden an der Kante: das Kantenflag des Slots aus dem Display). | 1 200 / 2 300 |
| `move_missile`, `move_shell` | `main_loop_end` | Die Rakete des Hubschraubers, die Granate des Panzers. | |
| `vbi` | `main_frame` | B2A5–B43E: `sound_driver`, der Framezähler, die Farben des nächsten Frames (`bank_colour`), `scroller_step`, `random_step`. Bei PAL sieht es am Spielende einige Werte von vor sub $B21A (`vbi_before`). | 420 / 430 |
| `scroller_step` | `vbi`, `start_attract` | B44B: die Laufschrift einen Farbtakt pro Frame im Attract-Modus, still im Spiel. | |

## river_gen.asm: der Flussgenerator (A711–AE93)

Eine Flusszeile nach der anderen, wie das Original sie erzeugt: der 24-Bit-LFSR, Abschnitte und
Blöcke, Ufer- und Inselbreiten, Dekorationen (Häuser, Berge), Straßen und Brücken, die Objekte
alle 16 Zeilen. Seine Ausgabe sind die Zahlen der Zeile (spans.asm: die Lücken ihres Wassers
und ihres Ufers) und, wenn eine Dekoration beginnt, ihre Sprites (`deco_add`); nichts wird in
einen Zeilenpuffer gezeichnet.

| Routine | aufgerufen | was und wie | A / B |
|---|---|---|---|
| `next_line` | `push_line` | Eine Zeile: `count_lines`, `move_bank`, `change_island`, `scroll_objects`, `place_object`, dann `draw_line`. | 210 / 290 |
| `count_lines` | `next_line` | A711: zählt Zeilen; an Block- und Abschnittsanfängen bereitet es vor, was kommt (`choose_section_width`, `start_decoration`, Checkpoints). | 160 / 210 |
| `move_bank` (+ `bank_hit_setup`, `bank_hits_left/right`) | `next_line` | A826: die Position des Ufers für diese Zeile, ohne in das Objekt zu laufen, das noch hereingezeichnet wird. | 350 / 570 |
| `change_island`, `choose_section_width` | | Die Insel zur Zielbreite. | |
| `draw_line` | `next_line` | AA8C–AB75 wie `drawLine` des C++-Ports: keine Bytes, nur wo die Teile hinkommen. x die Position des Generators (BANK, + ISLAND_WIDTH ohne Insel; WATER_WIDTH; der Beginn einer Insel x + WW / 2, ihr Ende x + 2·IW mit dem Übertrag, dann das rechte Ufer x + WW / 2); der Rand jedes Ufers 4 Takte ab x + 28 (ein linkes: das Ende des Ufers, dann das Wasser ab x + 32) oder x + 32 (ein rechtes: das Ende des Wassers, dann das Ufer ab x + 36), Takte = 32 + das Pixel; in die Zahlen der Zeile bei `span_top` − 1: die Lücken des Wassers (`eg_*`) und des Ufers (`bg_*`). Eine Insel schmaler als 6 ist Wasser; eine schmaler als 8 hat eine einzige Uferlücke (`bg_s2` der Beginn des rechten Ufers, `bg_e3` = $FF); eine blinkende Zeile kein Ufer (`bg_e1` = 32, `bg_s2` = 224). Die Zeile einer Dekoration auf einem Ufer oder einer breiten Insel: `dl_deco` (linkes Ufer und Insel ab DECO_OFFSET, das rechte Ufer ab 49 − Versatz − Breite). | 500 / 1 100 |
| `dl_deco` | `draw_line` | sub $B01A: die nächste Zeile der Dekoration (die Adresse ihres Bitmaps rückt weiter); ihre erste Zeile (`deco_new`, gesetzt von `start_decoration`) setzt ihre Sprites (`deco_add`, bei Byte D). | |
| `scroll_objects` | `next_line` | AB76: alles eine Zeile tiefer; wenn der unterste Slot den Bildschirm verlässt, rücken die Slots. | 560 / 820 |
| `place_object`, `choose_enemy`, `position_object`, `place_tank` | `next_line` | Alle 16 Zeilen ein neues Objekt im nächsten freien Slot; am Anfang eines Blocks vielleicht ein Panzer auf einer Straße. | |
| `step_lfsr` | viele | sub $B183: das 24-Bit-LFSR. | 140 / 200 |
| `section_checkpoint`, `restore_checkpoint`, `start_game` | | Der Neustartpunkt; ein neues Spiel ab Brücke 1 (oder `start_bridges_hi` in Test-Builds). | |

Die Kosten des Generators fallen pro neuer Zeile an: Die Geschwindigkeit wird zweimal pro Frame
zu einem Bruch addiert, und jeder Übertrag ist eine Zeile, also 0–2 Zeilen pro Frame, mehr, je
schneller das Flugzeug fliegt.

## spans.asm: die Zahlen jeder Flusszeile für die Kollisionen mit dem Playfield

Jede Flusszeile sind ein paar Zahlen an ihrem Index in einem Ring von 256 (Flusszeile k von
oben bei `span_top` + k): die Lücken ihres Wassers `eg_e1`–`eg_s2` und `eg_e3`–`eg_s4` (Seite
12; die zweite mit einer Insel, sonst $FF $FF: eine leere Lücke, wie auch eine fehlende zweite
Uferlücke) und die Lücken ihres Ufers `bg_e1`–`bg_s2`, `bg_e3`–`bg_s4` (Seite 1: zwischen den
Grünstreifen; eine blinkende Zeile, deren Ufer die Farbe des Randes hat, hat keine). Takte
32–224. `draw_line` schreibt sie direkt aus dem Generator (oben); die Kollisionen lesen sie,
und `render_line` zeichnet die Zeile danach. Der Rand liegt in einer Uferlücke außerhalb des
Wassers, das Ufer außerhalb der Uferlücken. Ein Rechteck in einer Lücke berührt auf der Zeile
nichts.

| Routine | aufgerufen | was und wie | A / B |
|---|---|---|---|
| `spans_clear` | `start_attract`, `new_game` | Auf keiner Zeile etwas: die erste Lücke jeder Art die ganze Zeile (seitenweise; die zweite wird dann nie angesehen). | |


## display_simple.asm: die platzierten Objekte, ihre Kollisionen

Wie `collide` des C++-Ports (seine einzige Anzeige, auf dem Zweig `main`): kein DLI.
Jedes Objekt steht beim y seines Slots, auf den Fluss zugeschnitten, und seine Kollisionen sind
schlichte Geometrie. Was es hinterlässt: die zwei Sprites jedes Objekts am Platz seines Slots
(`ds_obj`), die Ergebnisse der Kollisionen in HIT und die Randflags der Slots.

`display` (~4 500 / 8 700 eigene), eine zweimal assemblierte Schleife (`DS_LOOP`): `display` und das `collide` des Pentagon (sein Frame ohne Bild: dieselbe Schleife ohne die Aufrufe der Sprites, `obj_off` und `ds_obj`; im C++-Port ist das `collide`, die Zeilen seiner Objekte zeichnet danach `drawRiver`):

1. `dh_lists` (die Deskriptoren der anderen Sprites), `dh_sprites` (HIT = $FF, dann die anderen Sprites mit dem Ufer und untereinander).
2. `.slot`, pro Slot ab FIRST_SLOT: IY auf der Art des Slots (Seite 5: Typ, X, Größe bei IY + 11, + 22, + 33, dort gelesen, keine Kopien; sein Low-Byte die Nummer des Slots, `SLOT_KIND` am Anfang einer Seite), Y, die Flags und die Art behalten (C, D, E; `ds_flags`); der Anfang = max(y, $5D); die erste Zeile = y + height[Typ] − Anfang (≥ $80: oben hinaus, der nächste); X = Anfang + 3 (über 255: das Ende); Zeilen = min(row + 1, 256 − X); `ds_rowp` das Byte der ersten Zeile; `ds_obj` (seine Sprites). Die erste Zeile der Form wird an Ort und Stelle errechnet (`ds_rowp`; die Farbzeile wird nicht gebraucht: die Bilder der Sprites tragen sie). Die Tabellen des ROM (Höhe, Form) werden über 8-Bit-Summen gelesen (`ROM_SHAPES` am Anfang einer Seite). Ein leerer Slot (Arten 0 und 1: die leere Form des ROM) wird ganz übersprungen: keine Sprites, keine Tests. Keine Kopie der Nummer des Slots wird gehalten: `ds_obj` und `ds_edge_test` lesen IYL.
3. Die Kante (P3PF) für die Arten 8–$0D (IY + 0: Hubschrauber, Ballons, Schiffe wenden an ihr): `ds_edge_test`, dann die Flags des Slots (Bit 0). Nur dort, wo `move_objects` sie in diesem Frame liest (jeden zweiten Frame des Objekts: Bit 0 von (Slot ^ FRAME_COUNT ^ SLOT_PARITY) gelöscht; wach, oder alle 16 Frames, wenn es geweckt werden kann), und jeden Frame, solange das Objekt am Ende des Flusses abgeschnitten ist (`ds_cut`: das zuletzt gezeichnete; danach wird das Bit gelesen, das sein letzter gezeichneter Frame hinterließ); sonst bleibt das Bit (wie im C++-Port). Der vom Frame abhängige Teil dieses Tests (FRAME_COUNT ^ SLOT_PARITY, die unteren 4 Bits von FRAME_COUNT) wird einmal je Aufruf errechnet und in den Code gesetzt (`.parity`, `.woken`).
4. Gegen die Kugel, die Granate (keine Brücke) und das Flugzeug: `dh_obj`; eine Berührung speichert den Slot (HIT_BULLET_OBJECT, HIT_SHELL_OBJECT, HIT_PLANE_OBJECT), also bleibt der letzte den Bildschirm hinab. Ein Objekt, dessen letzte Zeile über den ersten Zeilen aller drei liegt (einmal je Aufruf nach `dh_sprites` errechnet und in den Code gesetzt, `.lmin`), trifft keinen von ihnen: gar kein Test. Eine Explosion (Arten 2–6, ihre Art vor jedem `dh_obj` angesehen) wird nicht geprüft: das Spiel reagiert auf keine, und beim Original ließ eine Explosion über einem Feind das Flugzeug durch ihn hindurch (wie im C++-Port).
5. `.end`: `test_ghost` (Test-Builds).

| Routine | aufgerufen | was und wie | A / B |
|---|---|---|---|
| `ds_edge_test` | `display`, pro Objekt der Arten 8–$0D | A = $02, wenn die Spanne einer Zeile (ihr erster bis letzter Punkt) die Kante auf ihrer Flusszeile trifft (`rowTouches` des C++-Ports). Das Objekt fährt mit dem Fluss, also bleiben seine Zeilen dieselben: pro Slot hält `es_tab` (8 Bytes, von `scroll_objects` mit den Slots verschoben, von `place_object` und bei einem Neustart geleert) den Eintrag seiner letzten Zeile, das schmalste Wasser von Lücke 1 über seine Zeilen (der größte Anfang, das kleinste Ende) und, nur gesucht, wenn das Rechteck nicht darin liegt, das von Lücke 2, jeweils mit der Zahl seiner Zeilen darin (nur die neuen, oben hereinkommenden werden hinzugefügt), und seine Breite (von `place_object` nach seiner Größe gesetzt). Das Rechteck (X bis X + Breite; über Takt 255 keins) in einem davon: keine Kante auf irgendeiner Zeile, sofort. Sonst pro Zeile gegen die Wasserlücken der Zeile (`eg_*`, der Index der Zeile um eins weiter); in einer davon die nächste Zeile; nach einer Zeile in der zweiten Lücke probieren die nächsten Zeilen sie zuerst (`.row2`). Sonst der erste und letzte Punkt der Zeile (das Byte der Zeile: `ds_rowp` minus die vergangenen Zeilen) (`edge_lo`/`edge_hi` nach der Größe skaliert, plus X) gegen die Zahlen der Zeile (`ln_edge`), nicht Punkt für Punkt. Am Ende des Flusses abgeschnitten (seine erste Zeile die erste des Eintrags, nicht mehr Zeilen) bleibt der Eintrag wie er ist: seine Zeilen sind unter denen des Eintrags, ihr schmalstes Wasser nicht breiter (der von Lücke 2 nur, wenn er alle hat, sonst neu aus den sichtbaren Zeilen). | 2 000 / 6 300 |

## display_hits.asm: die Kollisionen als Geometrie

Keine Kollisionsregister und keine Lesezugriffe: Eine Kollision zählt, wenn sie irgendwo auf den
Zeilen der Sprites geschieht. Fünf andere Sprites werden durch 9-Byte-Deskriptoren in `dh_desc` beschrieben (was bleibt, einmal beim Start aus `dh_template` kopiert, `dh_init`; den Rest füllt `dh_lists` jedes Frame aus): die Basis der Zeilen (low, high), das Ende der Zeilen (die Zeile nach der letzten; über 255 255), x, Größe, Spritenummer, erste Zeile, Zeilen, Breite in Takten (`DH_SIZE` = 9; `DH_SHELL`, `DH_TANK`, `DH_PLANE`, `DH_MISSILE`, `DH_BULLET`). Eine Zeile
auf Zeile L ist das Byte bei Basis + L: die Form des Frames aus dem ROM (Basis = ihre Adresse −
die erste Zeile, `dh_shape`, `dh_base`); die Zeilen von Rakete und Kugel sind schon ihre Punkte (`dh_mrow` $C0, `dh_brow` $80: die Masken des Player-Missile-Speichers des Atari, die die Raketen in einem Byte trennten, werden nicht gebraucht), also wird keine Zeile maskiert oder gedreht. Nach einem Reset (`pm_empty`, bis zum nächsten
`prepare`) keine Zeilen. Ein leeres Bild (die leere Form des ROM bei $B900: das Flugzeug im Demo, kein Panzer) hat keine Zeilen (`dh_shape`) und berührt nichts: `dh_pf` und `dh_pair` kehren sofort zurück.

| Routine | aufgerufen | was und wie | A / B |
|---|---|---|---|
| `dh_lists` | Anfang von `display` | Zeilen, Positionen und Basen der Deskriptoren; dann das Ende jedes (Feld 2). | 1 300 / 1 300 |
| `dh_sprites` | `display` | HIT = $FF (wortweise), dann HIT 0, wo: der Panzer die Kante trifft (P1PF; nur der Panzer auf der Uferstraße, Bit 7 von `TANK_FIRES`: der auf einer Brücke liest es nie), das Flugzeug das Ufer (P2PF), Rakete und Kugel Ufer oder Kante (M0PF, M2PF): `dh_pf`; Flugzeug und Granate (P2PL Bit 0), Rakete und Flugzeug (M0PL): `dh_pair`. | |
| `tk_edge` | `dh_sprites` | Die Berührung der Kante durch den Panzer gehalten, solange er steht: nach seinem X (`tk_result`: je Art seine erste berührende Zeile + 1 oder $FE keine), auf denselben Zeilen des Flusses (er fährt mit ihm), dasselbe Bild. Am Ende des Flusses abgeschnitten (seine oberen Zeilen sichtbar, der Rest auf keiner Zeile: dort keine Berührung) berührt er, wenn diese Zeile sichtbar ist; am Anfang abgeschnitten nicht gehalten. Sonst `dh_pf` (die berührende Zeile aus seinem B'). | |
| `dh_pf` | `dh_sprites`, `tk_edge` | Beim Next in Seite 12 (`dh_pf.asm`). Ein leeres Sprite (keine Zeilen): nichts. A: 1 der Panzer (die Kante: auf einer Uferlücke und nicht im Wasser), 2 das Flugzeug (das Ufer: nicht in einer Uferlücke), 3 Rakete oder Kugel (beides: nicht im Wasser; B die Tabelle ihrer Punkte). Die Zeilen von Rakete und Kugel sind alle gleich: die Punkte ihrer Zeile als Rechteck gegen das Wasser auf jeder Zeile (`DH_GAP1`), und das ist die Antwort. Die von Flugzeug und Panzer: zuerst das Rechteck gegen die Lücken auf allen Zeilen des Sprites zugleich (die Uferlücken des Panzers gehalten, solange er mit dem Fluss fährt, `tk_cache`; das Ufer zuerst, da der Panzer meist darauf steht), auf jeder drin: nichts; sonst Zeile für Zeile ab der Zeile, wo es sie verlassen hat, in einer kurzen eigenen Schleife für jeden (`.lp`, `.lt`: die Zeilen in HL', B', der Eintrag der Zeile in B, X in C): der erste Punkt der Zeile und hinter ihrem letzten (`edge_lo`, `edge_hi`, plus X, 8 Bit, nicht aufs Spielfeld beschnitten) gegen die Lücken der Zeile; `rowTouches` des C++-Ports. NZ bei der ersten Berührung. | 2 300 / 4 900 |
| `dh_pair` | `dh_sprites` | NZ: die Zeilen zweier Sprites treffen sich: `hit_setup` auf ihren Rechtecken (IX: jede Größe, die Rakete doppelt; IY: einfach), dann auf den Zeilen, die beide haben, ihre Bits in `hit_test`: IX und IY zeigen auf die beiden Zeilen (IX, IY verbraucht). | |
| `dh_bits`, `dh_end` | `dh_obj`, `dh_lists` | Die Bits von Sprite IX auf Zeile A: das Byte der Zeile, schon oben (Z: keine); die Zeile nach seiner letzten (`dh_lists` legt sie einmal pro Frame in Feld 2). | 70 / 60 |
| `dh_obj` | `display`, pro Objekt (Geschoss, Granate, Flugzeug) | NZ: Sprite IX berührt die Zeilen des aktuellen Objekts (`ds_rowp`, ab der Zeile von X = `ds_counter`, `ds_rows` davon, bei X und Größe des Slots: IY + 22, + 33). Zuerst die gemeinsamen Zeilen (`ds_l1`, `ds_l2` aus `display`, das Ende des Sprites: die meisten Objekte haben keine), dann `hit_setup` auf dem Rechteck des Objekts (8, 16 oder 32 Takte) und dem des Sprites; pro Zeile das Zeilenbyte des Objekts (null: die nächste) und die Bits des Sprites in `hit_test`. | 300 / 800 |
| `hit_setup` | `dh_obj`, `dh_pair` | Z: die Rechtecke (A ab B, C breit, Größe A; B ab D, E breit) treffen sich nicht; sonst `hit_test` für sie eingerichtet: das Byte von B um D = (X von B − X von A) & 7 nach rechts verschoben (Seiten `HT_LO` + D und `HT_HI` + D; D = 0: `HT_IDENT`, `HT_ZERO`), die Bytes K und K + 1 von A (K = dieser Abstand >> 3: das Byte selbst, die Seiten von `ov_exp2` oder `ov_exp4`, dahinter `HT_ZERO`). Kein Beschneiden aufs Playfield: die Sprites bleiben darauf (das Flugzeug im Geistmodus wird in den Takten 33–215 gehalten). | 100 / 300 |
| `hit_test` | `dh_obj`, `dh_pair` | NZ: Byte L von A und Byte C von B treffen sich: vier Tabellenzugriffe und UNDs, nichts berechnet (~100 Takte). | |
| `hit_init` | `tv_setup` | Die Tabellen im Atari-RAM, das sonst niemand nutzt: Nullen bei $0A00, ein Byte wie es ist bei $1800, um D nach rechts verschoben bei $1100 + D × 256 und was es für das nächste Byte übrig lässt bei $1800 + D × 256 (D 1–7); `start_attract` lässt sie stehen. | einmal |

## display.asm

`RIVER_FIRST` und `display_simple.asm`. Das alte Taktmodell des DLI (der Beam des C++-Ports)
ist weg: die Referenz der Prüfungen ist der C++-Port.


## panel.asm (Seite 6): die Zeichen des Panels

| Routine | aufgerufen | was und wie |
|---|---|---|
| `panel_put`, `panel_put_de` | die Schreiber des Panels | Ein Zeichen ins Panel bei HL (DE): nichts, wenn es schon da ist; sonst geschrieben und seine Position in `pf_dirty` aufgelistet (60 oder mehr: alle). |
| `panel_colours` (`panel_colours.asm`) | der Panel-Code jedes Ports | Die Farben des Panels in diesem Frame (DLI B67F-B6AA): E die des Spielers (0 PF0; 1 PF1, Spieler 2, sobald ein Flugzeug des Spiels verloren ist: dann PF2 $8E), D die Farbe, die ausgeht (E, solange das Flugzeug wartet oder der Fluss sich füllt, nicht im Attract-Modus, in den Frames, in denen die Bits 5-4 von $18 null sind; sonst $FF). |
| `print_bcd` | `show_score`, `show_other_score`, `show_high_score`, `show_bridges`, das Spielende | B BCD-Bytes bei HL als Ziffern bei DE, '0' = C, führende Nullen leer; nichts im Attract-Modus. Pro Stelle (Punkte, Rekord oder Punkte des anderen, Brücken, Brücken des anderen) behält es die Basis der Ziffern und die gedruckten Bytes (`pb_cache`) und kehrt sofort zurück, wenn sie gleich sind. |
| `show_lives` | `prepare` und andere | Die Symbole der Leben; nichts, wenn ihre Zahl die zuletzt gedruckte ist (`sl_last`). |
| `pb_forget` | `start_attract` | Die zuletzt gedruckten Zahlen vergessen (alle neu gedruckt). |

Die Stellen, die sich überlappen, vergessen die der anderen: die Leben und die Brücken des
anderen Spielers, der Text des Spielendes an der Stelle der Leben.

## sound.asm: der Soundtreiber und POKEYs Samples

| Routine | aufgerufen | was und wie | A / B |
|---|---|---|---|
| `sound_driver` | `vbi` | B2A5–B3D8: der Treiber des Originals: Kanal 1 der Startpiep, Ereignisgeräusche, der Piep bei wenig Treibstoff oder der Motor; 2 eine Explosion oder die Rakete; 3 Schießen oder ein Bonusleben; 4 die Granate. Schreibt AUDF/AUDC von POKEY (`pokey_audf`, `pokey_audc`). | 770 / 930 |
| `sound_init` | `restart` | Die DACs an (NR $08), Ring und Kanäle still, `sound_init7` (Seite 7: der AY, POKEYs Tabellen, der DMA programmiert), dann, Seite 12 wieder eingeblendet, der DMA eingeschaltet ($87) an der Zeile des Bildes (`wait_frame`): Seine Samples stehen zu den Bildern gleich, wie lange der Start auch dauerte. | |
| `pokey_frame` | `main_frame`, gleich nach `apply` | Die Samples des jetzt gezeigten Frames (wie bei TS-Conf). Bei 3,5 MHz (`cpu_down` 3) keine: `pn_frame`, der ganze Ton auf dem ersten AY (`ay_one.asm`; der Ring einmal still, die AYs still beim Hinein und Hinaus: `pn_leave`). Sonst `ay_frame` (die reinen Töne zum AY, sofort ausgegeben; alle vier dort: der Ring einmal still gemacht, `snd_idle`, fertig), dann wie viele: wo der DMA ist (seine Adresse zurückgelesen), bis `SND_LEAD` (640, 2 Frames) voraus, höchstens `SND_CAP` (700); hat der DMA sie überholt, ab dort, wo er ist. Dann: `snd_fill` (die Strecke auf 0), jeder Kanal nicht auf dem AY: Lautstärke × die Verstärkung des Frames (`snd_gain_set`: 8, oder 7–4, wenn die Lautstärken über 31 summieren, `mul d,e`) als konstanter Pegel (nur Lautstärke, oder AUDF ≤ 4: die Hälfte) oder `pk_channel` (seine Wechsel als + und − in den Ring), dann `snd_sum` (die laufende Summe macht die Pegel). Seiten 14–15 bei $0000 inzwischen (der 17-Bit-Zähler). | 1 400 / 1 500 |
| `snd_gain_set` | `pokey_frame` | `snd_gain`: 8 pro Lautstärkestufe, oder das Höchste, das die Pegel bei 255 oder darunter hält, wenn die Lautstärken der Kanäle am DAC zusammen über 31 liegen (7 bis 36, 6 bis 42, 5 bis 51, sonst 4). | ~150 |
| `snd_fill` | `pokey_frame` | DE Bytes von A ab HL im Ring (zwei Abschnitte am Umlauf), jeder per PUSH von seinem Ende abwärts (SP gesichert). | 2 800 / 2 400 |
| `snd_sum` | `pokey_frame` | Die laufende Summe über DE Samples: `add a,(hl) / ld (hl),a / inc l`, 8-fach abgerollt, für den Rest an der richtigen Stelle betreten (selbstmodifizierter `jp`), Seite für Seite im Ring. ~8 400 Takte für ~270 Samples: etwa 31 pro Sample. | 8 600 / 7 300 |
| `sound_random` | `sound_driver` | RANDOM für die Tonhöhe eines Rauschens (nicht `random_read`, das die Prüfungen zählen). | |

Der Ring: 1024 Byte bei $7C00 (Seite 12), auf 1K ausgerichtet, vom zxnDMA im Burst-Modus mit
Vorteiler 55 (15 909 Hz) an Port $DF gesendet, an seinem Ende neu startend. Pegel 0–240.

## sound_pulses.asm, sound_handlers.asm: die Wechsel eines Kanals

| Routine | aufgerufen | was und wie | A / B |
|---|---|---|---|
| `pk_channel` | `pokey_frame`, pro Kanal mit AUDF ≥ 5 | Bereitet vor: die Teilwerte der Lautstärke (× 0–3 von 4, für einen Wechsel innerhalb eines Samples), die Schritte der Periode für die 4- und 5-Bit-Zähler (`snd_mod15/31`), die Periode als Samples und Takte × 64 in die Schleifen gepatcht; der erste Impuls (`CH_D`, `CH_F`); K = Impulse in diesem Frame (eine 12-Bit-Division, abgerollt: die Ticks liegen unter 4 × SND_CAP < 4096; auf dem Covox des TS-Conf stattdessen aus einer Tabelle, `DIV_TABLE`); dann die Schleife für seine Art. | 1 200 / 2 800 |
| `pk_tone` | `pk_channel` | Ein Ton: Der Ausgang wechselt bei jedem Impuls. | |
| `pk_noise` | `pk_channel` | Rauschen: die Bits des 17-Bit-Zählers der Reihe nach (bei $0000), die Wechsel eines Bytes auf einmal: seine Bits xor die Bits davor (das erste gegen den Ausgang), je Impuls eins aus C (die Zweitregister nur für das nächste Byte) geschoben, ein gesetztes Bit darüber holt das nächste Byte; D was der nächste Wechsel addiert (C aus, −C an). Wechsel am Beginn des Samples (kein Teil über zwei Samples). | 3 900 / 10 800 |
| `pk_g4` | `pk_channel` | Der 4-Bit-Zähler, vom 5-Bit durchgelassen (AUDC 010: die Rakete des Hubschraubers): beide Zähler als eine Zahl m (`g4_crt`: m = b + 31 ((e − b) mod 15)), ein Impuls m + s, `g4_tab` je m ($FF nicht durchgelassen, sonst das Bit); eine Schleife für den Ausgang aus (eine 1 wechselt ihn) und eine für an (eine 0), bei einem Wechsel weiter in der anderen; am Ende die Zähler aus m zurück. Wechsel am Beginn des Samples. | 0 / 1 200 |
| `pk_other` + `pk_handlers` (`adv31`, `adv15`) | `pk_channel` | Die anderen Arten über Handler. | |
| `pk_on`, `pk_off`, `pk_part*` | die Schleifen | Der Wechsel eines Tons oder des Rests bei einem Impuls: Das Sample bekommt den Wechsel abzüglich des Teils vor dem Wechsel, das nächste Sample diesen Teil (kein Brummen durch ganze Samples; Rauschen und Rakete wechseln stattdessen am Anfang des Samples). | |
| `pk_done` | die Schleifen | Der Rest der Ticks des Frames in `CH_D`, `CH_F`, der Ausgang behalten. | |

## ay_tones.asm: die reinen Töne auf den AYs (alle Ports)

| Routine | aufgerufen | was und wie | A / B |
|---|---|---|---|
| `ay_tables` | der Start | Der Bruchteil von N nach AUDF in `ay_fpal`, `ay_fntsc` des Ports (je 256 Bytes): round((AUDF + 1) × f / 256), f 116 PAL, 108 NTSC; N = 3 (AUDF + 1) + er (= (AUDF + 1) × 3,454 / 3,422). | einmal |
| `ay_frame` (Makro `AY_FRAME KEEP`) | `pokey_frame` (Next), `snd_frame` (TS-Conf), `gf_c` (Pentagon) | Jeder Port macht es nach den Plätzen seiner Kanäle (KEEP 1: ein Chip, die POKEY-Kanäle 2 und 4 auf einem AY-Kanal, 2 zuerst). Die Mixer $3F (jeder von `AY_X1`–`AY_X4` einmal), dann jeder POKEY-Kanal mit einem reinen Ton (AUDC Bits 7-4 1010 oder 1110), ausgerollt (`ay_c1`–`ay_c4`, Makro `AY_CH`): die Periode seines AY-Kanals aus der Tabelle, die Lautstärke über `ay_vol`, das Tonbit des Mixers, sein Bit in `ay_mask` (der DAC oder die Karte lässt ihn aus); sonst Lautstärke 0. Dann `ay_done`: das `ay_out` des Ports, nur die Register, die die vier Kanäle benutzen (15 beim Next, 14 bei TS-Conf, 10 auf einem AY). | 600 / 600 |
| `ay_off` | Ton aus, der Start | Alle Chips ($FF abwärts bis `AY_LAST`) still: Mixer $3F, Lautstärken 0. | |
| `ay_vol` | `ay_frame` | POKEYs lineare Lautstärke auf die nächste des AY (die YM-Tabelle des Next; ab 8, der üblichen im Spiel, das Maximum). | |

Jeder Port sagt, welcher AY-Kanal jeder POKEY-Kanal ist und wo seine Register in `ay_regs` liegen (`AY_Pn`, `AY_Vn`, `AY_Xn`, `AY_Bn`): `src/next/sound_ay_run.asm`, `src/tsconf/sound_ay.asm`, und für einen AY `src/ay_one.asm`.

## ay_one.asm, sound_ay_noise.asm: der ganze Ton auf einem AY

Der Ton des Pentagon, und der von TS-Conf (auf dem Covox) und dem Next bei 3,5 MHz, wo keine Zeit
für Samples ist (dort im Modul `pn`, neben dem eigenen AY-Code des Ports; sein erster Chip).

| Routine | gerufen | was und wie |
|---|---|---|
| `ay_frame` | wie oben | `AY_FRAME 1`: POKEY 1 auf A, 3 auf C, 2 und 4 auf B (2 zuerst); dann `ay_noise`. |
| `ay_noise` | `ay_done` | Das Rauschen des POKEY (AUDC Bits 7-4 1000: sein 17-Bit-Zähler) als das Rauschen des AY (Periode 31) über einen tiefen Ton von 16 × (AUDF + 1), beide im Mixer an (das Rauschen nur, solange der Ton oben ist): das von 1 auf A (der Motor, ein Absturz), von 2 auf B (eine Explosion), sonst der 4-Bit-Zähler von 2 (0100: die Rakete) als Ton von 27 × (AUDF + 1) mit dem Rauschen, sonst das von 4 (das Platzen der Granate), wenn 2 dort kein Ton ist. Dann `ay_out`. |
| `ay_out` | `ay_noise` | Die 10 benutzten Register, jedes nur, wenn es nicht wie auf dem Chip ist (`ay_shown`). |
| `ay_resend` | der Start, der Weg in 3,5 MHz | Nichts gezeigt: jedes Register ausgegeben. |

## Der maschinenseitige Code, den die Ports teilen

Was die Ports jeder für sich, aber gleich gemacht haben, steht jetzt in einer Datei; jeder Port
bindet sie in die Seite ein, wo Platz ist (gemeinsamer Code kann in jeder Seite stehen); was ein
Port anders macht, liefert er als Prozedur mit demselben Namen (einen Hook), nicht über `ifdef`:

| Datei | Ports | was |
|---|---|---|
| `vars_shared.asm` | alle | die Variablen des gemeinsamen Codes in einem Block (beim Pentagon in Seite 4 des Atari-RAMs, $6400: das Spiel berührt sie nicht, und die Bank wird dort nicht umgeschaltet) |
| `macros.inc`, `tables.inc` | alle | kleine Wiederholungen als Makros: `TM_COLOUR`, `RL_N` (die 8 Zahlen einer Zeile), `RND_START`, `RESTART_CLEAR`, `L2_WAIT`, `SHOW_FRAME`, `PF_DIRTY`, `TEXT_X0`, `PN_ENTER`, `AY_FIRST`, `BULLET_DE`, die Teile der Sample-Erzeugung `SND_AHEAD`, `SND_N`, `SND_SUM`, `SND_W_NEXT`, `SND_CHANNELS` (der Pegel des Next per `NEXTBUILD`); die Tabellen in Gruppen je Seite (`OV_TABLES`, `EG_TABLES`, `BG_TABLES`, `EDGE_TABLES`, `SND_TABLES`), jede setzt der Port dorthin, wo Platz ist |
| `checks.asm` | alle | was die Prüfungen setzen und lesen (`rnd_init` … `test_ghost`) |
| `lz_unpack.asm` | alle | `lz_stream`: der Strom von `lz_pack.lua` aus HL nach DE, bis BC |
| `lr_msg.asm` | alle | die Meldung ohne Cartridge (`lr_lines`; `lr_msg` jedes Ports bereitet seinen Bildschirm vor und fällt hinein) |
| `dh_tables.asm` | alle | die Kollisionstabellen (`ov_exp2`, `ov_exp4`, `edge_lo`/`edge_hi`, `edge2_*`) |
| `game_frame.asm` | Next, TS-Conf | der Spiel-Frame (`gf_a`, `gf_b`, `gf_c` beim Pentagon sind seine Teile) |
| `pics.asm`, `vars_pics.asm` | Next, TS-Conf | die Bilder der Objekte und Spieler aus den Formen des ROMs (`obj_pics`, `op_index`, `pl_frames`, `obj_lookup`, `op_row`, `dp_widths`; vom Port `op_start`, `op_draw`, `op_pal`, `pl_write`, `dp_one`) |
| `pl_sprites.asm` | Next, TS-Conf | die Sprites der Spieler in der Reihenfolge von `drawRiver` (`pl_sprites`, `pl_pattern`; vom Port `pl_sprite`) |
| `line_bank.asm` | Next, TS-Conf | die Uferfarbe je Zeile (`line_bank`, `bank_init`; vom Port `bank_new`, `bank_done`) |
| `char_sets.asm`, `ds_obj.inc` | Next, TS-Conf | die Kopie der Zeichensätze beim Start; Zeile und Bild von `ds_obj` (`DS_LINE`, `DS_PIC`) |
| `pokey_make.asm`, `snd_sum.asm`, `pokey_ch.inc` | Next, TS-Conf, das General-Sound-Programm | Zähler und Tabellen des POKEY (`poly_make`, `tables_make`, `snd_tables_init`), die Summe der Pegel, die Felder eines Kanals (`CH_*`) |

Bevor man eine Tabelle verschiebt, prüfen, wie sie gelesen wird: mancher Code nimmt nur ihre
Seite (`ld h,high cr_masks / ld l,d` in `cr_body` verlangt, dass sie an einem Seitenanfang
beginnt) oder rechnet mit zwei Tabellen hintereinander (`sound_init` beim Next löscht
`pokey_audf`, `pokey_audc` und `snd_ch` zusammen); beide Fälle prüft jetzt ein assert.

## Includes

- `vars.inc`: die RAM-Adressen der Spielvariablen im Atari (die Namen des Originals).
- `palette.inc`: die Atari-Palette als Next-Farben (von `src/next/tools/mkpalette` gemacht).
- `random.inc`: die Spalten des RANDOM-Schritts (`src/next/tools/mkrandom`).
- `font.inc`: die OS-Schrift (`src/next/tools/mkfont`, die von AltirraOS, mit ihrem Hinweis).
- `poly.inc`: POKEYs 4- und 5-Bit-Folgen (`src/next/tools/mkpoly`); die 17-Bit-Folge macht das Programm beim Start (`poly_make`).

## Was man wissen sollte, bevor man Code ändert

- **Selbstmodifizierender Code** ist in heißen Schleifen üblich: gepatchte Direktwerte und Sprungziele (`.ex1/.ex2` von `ds_edge_test`; `.q/.bx0/.bx1/.tb3` von `dh_pf`; `.jp` von `snd_sum`; `.pf/.pq` der `pk_*`). Eine Variante muss Byte für Byte geprüft werden (ein übrig gebliebenes `add a,a` hat einmal den Ton verdoppelt).
- **Abgerollte Einsprungpunkte**: `snd_sum` springt für den Rest in die Mitte eines `rept`-Blocks.
- **Tabellen sind seitenausgerichtet**, damit `ld h,high table / ld l,index` der Zugriff ist: `edge_lo/edge_hi`, `edge2_lo/edge2_hi`, `obj_head`, `ov_exp2`/`ov_exp4`, `eg_*`, `bg_*`, die Palette.
- **Die Prüfungen**: nach jeder Änderung vergleicht `nxcheck` jedes Bild mit dem C++-Port: den
- **Eine Neufassung** stellt man am schnellsten durch einen Test-Build sicher, der den neuen Weg jedes Frame neben dem alten ausführt und zählt, wo sie sich unterscheiden (so gemacht für die Kollisionszeilen, das Platzieren, die Cursor), und lässt dann den alten fallen.
