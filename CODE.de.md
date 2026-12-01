# Der Assembler-Quelltext des Ports für den ZX Spectrum Next, Datei für Datei

[English](CODE.md) | [Русский](CODE.ru.md) | [Українська](CODE.uk.md) | Deutsch | [Polski](CODE.pl.md) | [Italiano](CODE.it.md) | [Español](CODE.es.md) | [中文](CODE.zh.md) | [日本語](CODE.ja.md)

Für Z80-Programmierer, die den Code lesen oder schneller machen wollen. Zu jeder Datei: was
darin steht, was jede Routine tut, wer sie wann aufruft, wie sie funktioniert und was sie
kostet. Das Warum hinter dem Entwurf steht in [next/NOTES.de.md](next/NOTES.de.md) und
[HANDOFF.de.md](HANDOFF.de.md); das Bild in einfachen Worten in [docs/HOW_IT_WORKS.de.md](docs/HOW_IT_WORKS.de.md).

Das ist der Code des Next: seine eigenen Dateien in `src/next/` und der Code, den beide Ports teilen, in `src/`. Der TS-Conf-Port ([tsconf/CODE.de.md](tsconf/CODE.de.md)) verwendet den gemeinsamen Teil ebenfalls: `play.asm`, `game.asm`, `river_gen.asm`, `spans.asm`, `display*.asm`, `dh_pf.asm`, `panel.asm`, `sound.asm`, `sound_pulses.asm`, `sound_handlers.asm` werden hier für beide beschrieben (was sich unterscheidet, unter `ifdef NEXTBUILD` / `TSBUILD`, ist dort aufgezählt); der Rest hier, das Bild, die Sprites, der Copper, das Panel, der Ton über den DAC, der Start, gehört dem Next. Eine Tabelle, wie sich die beiden Maschinen unterscheiden, steht am Anfang von tsconf/CODE.de.md. Die eigene Hardware des Next, wie dieser Code sie nutzt: Z80N-Befehle (`nextreg`, `mul`), 8K-Slots, Layer 2 spaltenweise, der Copper, die Tilemap, Sprites mit Skalierung, zxnDMA und DAC, drei AYs, 50 und 60 Hz.

## Die Zahlen

Die Zeiten sind Takte des Next-Kerns bei 28 MHz pro Bild, gemittelt, aus dem Histogramm von
nxcheck (`NXHISTALL=Datei`, dann `python3 src/next/tools/prof.py build/test.sym Datei 60`, geteilt durch
die Bilder), auf dem Build der Prüfung (der Code des Spiels: Bildschirmspeicher gibt es in
keinem). Zwei Läufe:

- **A**: PAL, Bot 1, 3 000 Bilder vom Start (das übliche frühe Spiel): ~69 900 pro Bild im Schnitt, ~144 400 höchstens;
- **B**: `-stress` ab Brücke 80, PAL, 6 000 Bilder (`NXBRIDGE=80 NXGHOST=1 NXGAME=1`: alle Slots belegt, volle Geschwindigkeit, Dauerfeuer): ~122 700 im Schnitt, ~161 900 höchstens (NTSC ~118 900 / ~153 700; bei 14 MHz PAL ~100 700 / ~134 300 von ~283 500, NTSC ~97 600 / ~129 300 von ~240 000, zwei Bilder am Anfang zu spät).

Ein Bild hat ~567 000 Takte bei PAL und ~481 000 bei NTSC (halb so viel bei 14 MHz). `apply`
(und damit `panel_frame`) läuft nach der gemessenen Arbeit (unter der Laufschrift) und ist
nicht in diesen Zahlen: ~13 900 pro Bild (`NXHISTAPPLY`), die Hälfte davon die Liste der
Sprites (315 Bytes). Die Zeit einer Routine sind nur ihre eigenen Befehle: die aufgerufenen
Routinen werden unter ihren eigenen Namen gezählt.

Nach Teilen (A / B):

| Teil | A | B |
|---|---|---|
| die Anzeige: Platzieren der Objekte und Kollisionen (`display_simple`, `display_objs`, `display_hits`) | 16 900 | 34 700 |
| Ton (`pokey_frame`, `snd_*`, `pk_*`, `ay_*`, `sound_driver`) | 25 500 | 37 900 |
| neue Flusszeilen (`river_gen`, `render_line`, `rl_cols`, `rl_next`) | 15 300 | 35 300 |
| Sprites und die Liste des Copper (`build_sprites`, `deco_frame`, `pl_*`, `build_copper`) | 2 900 | 3 300 |
| die Spiellogik und der Rest (`prepare`, `main_loop`, `move_objects`, `random_step`, das Drucken der Anzeige, …) | 11 000 | 12 300 |

Die teuersten Routinen (A / B):

| Routine | A | B | Datei |
|---|---|---|---|
| `rl_cols` | 11 300 | 26 000 | render |
| `pk_noise` | 4 600 | 13 000 | sound_pulses |
| `display` (eigener Code) | 4 800 | 9 400 | display_simple |
| `snd_sum` | 8 600 | 8 600 | sound |
| `ds_edge_test` | 2 400 | 7 800 | display_simple |
| `ds_obj` | 3 400 | 7 700 | display_objs |
| `dh_pf` | 2 300 | 5 000 | dh_pf |
| `move_objects` | 2 000 | 3 900 | game |
| `ay_out` | 3 400 | 3 400 | sound_ay_run |
| `snd_fill` | 2 800 | 2 800 | sound |
| `pk_channel` | 1 200 | 2 800 | sound_pulses |
| `ay_frame` | 2 200 | 2 800 | sound_ay_run |
| `rl_next` | 1 000 | 2 300 | spans |
| `scroll_objects` | 600 | 1 400 | river_gen |
| `pk_g4` | 0 | 1 400 (~9 000 in einem Bild, wenn die Rakete klingt) | sound_pulses |
| `dh_lists` | 1 300 | 1 300 | display_hits |
| `draw_line` | 500 | 1 200 | river_gen |
| `render_line` (eigener Code) | 500 | 1 100 | render |
| `dh_sprites` | 1 000 | 1 000 | display_hits |
| `build_sprites` | 900 | 1 000 | sprites |
| `obj_off` | 900 | 900 | sprites |
| `dh_obj` | 300 | 800 | display_hits |
| `deco_frame` | 400 | 400 | sprites |

Das schwerste Bild von B (~161 900): der Ton ~49 000 (das Rauschen und die Rakete auf dem DAC: `pk_noise` ~13 800, `pk_g4` ~8 100), die neuen Flusszeilen ~35 000 (`rl_cols` ~25 600), das Platzieren und die Kantentests (`display`, `ds_obj`, `ds_edge_test`) ~36 000, die Kollisionen (`dh_pf`, `dh_pair`, `dh_bits`, `dh_obj`) ~16 000. `rl_cols` ist die teuerste Routine: sie füllt die ganze Zeile mit der Farbe des Ufers und dann das Wasser darüber.

(`prof.py` nimmt den Namen einer Routine vom nächsten globalen Label unterhalb der Adresse,
also kann ein Daten-Label direkt vor Code dessen Zeit bekommen; die Symbole von Seite 12 bei
$6000-$7FFF stehen für `panel_init` in Seite 7 an denselben Adressen, das einmal beim Start
läuft.)

## Speicher, während der Code läuft

8K-Slots ($0000, $2000, … $E000) und die Seiten darin:

| Slot | Adresse | normalerweise | umgemappt von |
|---|---|---|---|
| 0–1 | $0000–$3FFF | 30–31: das RAM des Atari an den Adressen des Originals | `pokey_frame`: 14–15, POKEYs 17-Bit-Zähler (`poly_make`), während es Samples macht |
| 2 | $4000–$5FFF | wechselnd: keine feste Seite | `render_line`: 18–27 (Layer 2, eine Seite pro 32 Spalten); `panel_frame`: 11 (die Karte der Tilemap); `panel_init`: 10, 11; `pokey_frame` und was es ruft: 13 (`SOUND_PAGE`, der Code des Tons; auch `sound_init`, für `ay_quiet`) |
| 3 | $6000–$7FFF | 12: Puffer (`sprite_list`: `spr_deco`, `spr_obj`, `spr_pl`; `copper_list`, `ov_exp2`/`ov_exp4` (die Punkte eines Bytes verbreitert, `dh_obj`), die Lücken des Randes `eg_*` (`ds_edge_test`), der Ring des DAC bei $7C00); `dh_pf` bei $7A00 (`P12_CODE`, beim Start aus Seite 7 kopiert: kein Platz in Seite 6) | nur beim Start: 7 (`panel_init`, `sound_init7`, `load_rom`). **Nie, während der Ton spielt**: der DMA liest den Ring über diesen Slot |
| 4 | $8000–$9FFF | 4: Code | — |
| 5 | $A000–$BFFF | 5: die Cartridge, aus River_Raid.rom gelesen | — |
| 6 | $C000–$DFFF | 6: Code | — |
| 7 | $E000–$FFFF | 1: Variablen, Tabellen (darunter die Lücken des Ufers `bg_*`), der Stack (von $0000 abwärts bis über $FF00) | — |

Seite 4 endet bei ~$9B79 (von $A000), Seite 6 bei ~$D4C0 (von $E000), Seite 7 bei ~$6DDC (der
Build gibt sie aus): der Fahrplan des DLI, der Bildschirmspeicher und der Cache der Sprites,
die weg sind, haben Platz gelassen. Code zwischen Seiten zu verschieben ist, wie früher Platz
gefunden wurde (`display_objs.asm` stand in der Lücke vor der Ausrichtung der Palette in Seite
4, jetzt an ihrem Ende).

Interrupts sind die ganze Zeit aus (`di` beim Start): das Bild wird durch Abfragen der
Rasterzeile getaktet (`wait_frame`), der Ton durch den DMA, die Farben und Zeilen des Panels
durch den Copper.

## Das Frame

`main_frame` (river_raid.asm), jedes Frame:

1. Hält fest, was das Bild dieses Frames zeigt (`scroll`, die Farben von Kante und Wasser, den Spieler), `read_input`, CAPS + 1 (`restart` in der anderen Norm).
2. Normalerweise: `prepare` → `display` → `build_sprites` → `main_loop` → `vbi`. Während eines Resets (`busy`, die Frames, in denen das Original den Speicher löscht: 13 NTSC, 8 PAL): `display` → `build_sprites` → `clear_layer2_page` → (`finish_reset` im letzten) → `vbi`.
3. `pokey_frame`: die Samples des Frames in den Ring des DAC und die Töne des AY.
4. `wait_frame`: fragt die aktive Videozeile ab (NR $1E/$1F) bis `wait_line` (208 NTSC, 220 PAL), unter der Laufschrift, wo sich auf dem Bildschirm nichts ändert.
5. `apply`: Alles Gebaute wird auf einmal wirksam (Scroll und Farben von Layer 2, die Attribute der Sprites, die Kacheln des Panels, die Liste des Coppers).

Mit eingeschaltetem T (`tm_show`) setzt jeder dieser Teile zuerst die Farbe des Rands (`TM_COLOUR`: es ruft `tm_colour` nur bei eingeschaltetem T; aus kostet es ~30 Takte pro Teil): orange `apply`, grau `prepare` (und `clear_layer2_page` während eines Resets), rot `display`, gelb `build_sprites`, blau `main_loop`, magenta `push_line` (eine neue Flusszeile, innerhalb von `main_loop`), weiß `vbi`, cyan `pokey_frame`, schwarz die übrige Zeit. `push_line` setzt magenta und zurück auf blau.

Die Reihenfolge zählt: `display` nutzt den Zustand, den `main_loop` des vorigen Frames
hinterließ (so wie der DLI des Atari den Zustand des vorigen Frames zeigt), und `build_sprites`
nutzt, was `display` hinterließ.

---

## river_raid.asm: das Frame, der Start, der Speicher

Die oberste Datei: Speicheraufteilung, `include`s, Zusammenbau der Seiten (`mmu`/`org`),
Variablen von Seite 1 und Puffer von Seite 12, Haken für Test-Builds.

| Routine | aufgerufen | was und wie |
|---|---|---|
| `start` | beim Laden | `load_rom` (nicht in Test-Builds), RANDOM aus R gesät, 28 MHz, Seiten gemappt, `init_tables`, `init_video`, `panel_init` (Seite 7 gemappt), dann `restart`. |
| `restart` | `start`; CAPS + 1 | Die Maschine „eingeschaltet“ in der Norm von `tv_pal`: `tv_setup`, Layer 2 gelöscht (alle 10 Seiten auf einmal), `sound_init`, `start_attract`, fällt in `main_frame`. |
| `main_frame` | jedes Frame | Siehe *Das Frame*. ~340 eigene Takte. |
| `wait_frame` | `main_frame` | Wartet aktiv auf NR $1F gegen `wait_line`. Seine Zeit ist Leerlauf, keine Arbeit. |
| `unpack` | der NEX-Lader (Bank 9 bei $C000) | Zuerst: die Seiten 4–7, 12–13 bei $0000–$BFFF eingeblendet und dorthin aus `packed` entpackt (Flag-Bits in B, Längen Elias-Gamma, Abstände in einem oder zwei Bytes, bis $C000), Interrupts solange aus; die Speicherbelegung des Laders zurück (ROM, Bank 5, Seiten 4, 5); `entry`. `start` blendet dann die Seiten 0 und 1 bei $C000 ein. ~322 000 Befehle; `nxcheck -nex` lässt es auf dem Kern laufen und vergleicht die Seiten. |
| `init_tables` | `start` | Einmal: die Deskriptoren der Kollisionen (`dh_init`), die verbreiterten Bytes (`ov_exp2`, `ov_exp4`), die Liste der Sprites ohne gezeigte (`obj_off`, `deco_clear`, die Spieler verborgen), eine leere Liste des Copper. |
| `tv_setup` | `restart` | Die Einstellungen der Norm: NR $05 50/60 Hz, `wait_line`, die Zufallskarte, der Panel-Teil des Coppers (`copper_panel_ntsc`/`_pal` kopiert, das Grau hineingepatcht, `COPPER_GREY`), der erste Y-Scroll der Tilemap, Clip-Fenster (Layer 2 bis zur letzten grauen Zeile des Panels, Sprites, Tilemap). |
| `init_video` | `start` | Schwarzer Rand, keine ULA, globale Transparenz $E3, Layer 2 320×256×8 in Bank 9, Ebenenreihenfolge (Tilemap über Sprites über Layer 2), die Paletten: die 4 Einträge von Layer 2, die 128–255 der Sprites = die Farben des Atari, NR $15 mit dem Clip der Sprites im Modus über dem Rand. |
| `test_ghost` | Test-Builds, nach `display`, wenn `test_ghost_on` | NXGHOST von nxcheck: die Kollisionen des Flugzeugs und der Treibstoff so gesetzt, dass es nicht abstürzen kann. |

Außerdem: die
`palette` (Atari-Farbe → Next-Farbe, 256 Byte) und `random_columns`, die `TEST`-Variablen
(`start_bridges_hi`, `snd_passed`, `test_ghost_on`).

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
| `read_input` | `main_frame` (nicht in Test-Builds) | Die Tastatur (Q A O P, Space/M, Enter, G, H, CAPS + 1/2), Kempston 1 und 2 und das Mega-Drive-Pad in die Joystick-, Feuer- und Konsolen-Bytes des Atari. T (beim Drücken) schaltet `tm_show` um, aus: die Ausweichfarbe schwarz. | — |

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
| `move_objects` | `main_loop` | A26C–A2ED: Die Objekte in den Slots werden animiert und bewegt (Schiffe und Hubschrauber wenden an der Kante: das Kantenflag des Slots aus dem Display). | 2 000 / 3 700 |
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

## render.asm: eine Zeile in Layer 2

| Routine | aufgerufen | was und wie | A / B |
|---|---|---|---|
| `render_line` | `line_done` | Zuerst `line_bank`. Die Farbtakte 20–179 (`WINDOW_FIRST`) der Zeile in die Zeile A von Layer 2, nach ihren Zahlen: die ganze Zeile in der Uferfarbe (ihr Eintrag, `rl_sub`; bei einer blinkenden Zeile, `bg_s2` = 224, in der des Randes), darüber die Lücken des Wassers (`.gap`, Farbe 3), die Ränder (`.edges`: je 4 Takte zu beiden Seiten jeder Lücke, Farbe 2), das Innere einer kleinen Insel (eine Uferlücke: Farbe 2). Jedes mit `rl_cols` (Farbe A von Takt B bis Takt C auf Zeile L). Die Dekorationen sind Sprites (sprites.asm). In Seite 6. | 500 / 1 100 |
| `rl_cols` | `render_line` | Farbe A über die Takte B bis C − 1 der Zeile L: 2 Spalten pro Takt, die Spalten hinunter geschrieben (Layer 2 ist spaltenweise gespeichert, Byte x·256 + y, 32 Spalten eine 8K-Seite; `inc h` die nächste Spalte), Seite für Seite in Slot 2 (`rl_next`). | 11 300 / 26 000 |
| `line_bank` | `render_line` | Wie bei TS-Conf (tsconf/CODE.de.md): `lineBankColour` des C++-Ports, nur berechnet, wenn es sich ändern kann, an einer Brücke (`road_row`, geführt von `place_object`, `restore_checkpoint` und `scroll_objects`); eine neue Farbe setzt `rl_sub`, ihren Eintrag: 1, dann 4–10. In bank_colours.asm (Seite 6). | 50 (nach einer Brücke: 30) |
| `bank_init` | `start` (Seite 7, nach `panel_init`) | Die Farben des Ufers, jede einmal: $D2, $D6, die der 20 Straßenzeilen (`bank_cols`, `bank_n`, höchstens 8), die Einträge 1, dann 4–10 von Layer 2 (`bank_set`). | einmal |
| `bank_set` | `bank_init`, `apply` | Die Ufereinträge von Layer 2: ihre Farben (E = 1) oder schwarz (E = 0, die Farben aus: `apply`, wenn sich `show_bank` ändert, `ap_bank_on`). | |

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
| `rl_next` | `rl_cols` | Die nächste Seite von Layer 2 in Slot 2 (hier: Seite 4 ist voll). | 1 000 / 2 300 |


## display_simple.asm: die platzierten Objekte, ihre Kollisionen

Wie `displayGeometry` des C++-Ports (seine einzige Anzeige, auf dem Zweig `oop`): kein DLI.
Jedes Objekt steht beim y seines Slots, auf den Fluss zugeschnitten, und seine Kollisionen sind
schlichte Geometrie. Was es hinterlässt: die zwei Sprites jedes Objekts am Platz seines Slots
(`ds_obj`), die Ergebnisse der Kollisionen in HIT und die Randflags der Slots.

`display` (~4 800 / 9 400 eigene):

1. `dh_lists` (die Deskriptoren der anderen Sprites), `dh_sprites` (HIT = $FF, dann die anderen Sprites mit dem Ufer und untereinander).
2. `.slot`, pro Slot ab FIRST_SLOT: IY auf der Art des Slots (Seite 5: Typ, X, Größe bei IY + 11, + 22, + 33, dort gelesen, keine Kopien), Y und die Flags behalten (C, D; `ds_flags`); der Anfang = max(y, $5D); die erste Zeile = y + height[type] − Anfang (≥ $80: nach oben verschwunden, der nächste); X = Anfang + 3 (über 255: das Ende); Zeilen = min(Zeile + 1, 256 − X); `ds_rowp` das Byte der ersten Zeile; `ds_obj` (seine Sprites). Die ersten Zeilen von Form und Farben werden an Ort und Stelle ermittelt (DE, BC für `ds_obj`). Die Tabellen des ROM (Höhe, Form, Farben) werden mit 8-Bit-Summen gelesen (`ROM_SHAPES` und `ROM_COLOURS` beginnen am Seitenanfang). Ein leerer Slot (Arten 0 und 1: die leere Form des ROM) wird ganz übersprungen: keine Sprites, keine Tests.
3. Die Kante (P3PF) für die Arten 8–$0D (IY + 0: Hubschrauber, Ballons, Schiffe wenden an ihr): `ds_edge_test`, dann die Flags des Slots (Bit 0).
4. Gegen die Kugel, die Granate (keine Brücke) und das Flugzeug: `dh_obj`; eine Berührung speichert den Slot (HIT_BULLET_OBJECT, HIT_SHELL_OBJECT, HIT_PLANE_OBJECT), also bleibt der letzte den Bildschirm hinunter.
5. `.end`: `test_ghost` (Test-Builds).

| Routine | aufgerufen | was und wie | A / B |
|---|---|---|---|
| `ds_edge_test` | `display`, pro Objekt der Arten 8–$0D | A = $02, wenn die Spanne einer Zeile (vom ersten Punkt zum letzten) die Kante auf ihrer Flusszeile trifft (das `rowTouches` des C++-Ports). Das Rechteck des Objekts (X bis X + 8, 16 oder 32 Takte; nichts über Takt 255) pro Zeile gegen die Wasserlücken der Zeile (`eg_*`, der Index der Zeile um eins weiter); darin: die nächste Zeile. Sonst erster und letzter Punkt der Zeile (`edge_lo`/`edge_hi` nach der Größe, plus X) gegen die Zahlen der Zeile (`ln_edge`), kein Punkt für Punkt. | 2 400 / 7 800 |

## display_objs.asm

| Routine | aufgerufen | was und wie | A / B |
|---|---|---|---|
| `ds_obj` | `display`, pro Objekt mit Zeilen | Die zwei Sprites des Objekts, ganz an den Platz seines Slots geschrieben (`spr_obj` + 10 × Slot): sein Bild aus `obj_pic` (nach Art, Typ und Spiegelung: Seite + gespiegelt, Art × 16 + Typ; keins: `ob_miss`, Test-Builds, nicht gezeichnet), X = 2·(x − 52) mit der Bank und Bit 8 von X, die Skalierung (doppelte oder vierfache Breite), die ersten 16 Zeilen ab seiner ersten Zeile, die nächsten 16 (Muster + 1), wenn der Typ höher als 16 Zeilen ist, sonst verborgen (Byte 3 = $40); ein Sprite, dessen erste Zeile unter dem Fluss liegt, verborgen. Ein Objekt, dessen erste Zeile auf oder über Zeile 28 liegt (über dem oberen Rand des Flusses), wird um k = start − y Zeilen nach oben gerückt, sodass seine Sprites seine ganze Form sind und das Clip-Fenster der Sprites sie beschneidet. Am Ende von Seite 4. | 3 400 / 7 700 |

## display_hits.asm: die Kollisionen als Geometrie

Keine Kollisionsregister und keine Lesezugriffe: Eine Kollision zählt, wenn sie irgendwo auf den
Zeilen der Sprites geschieht. Fünf andere Sprites werden durch 10-Byte-Deskriptoren in `dh_desc`
beschrieben (was bleibt, einmal beim Start aus `dh_template` kopiert, `dh_init`; den Rest füllt `dh_lists` jedes Frame aus): die Basis der Zeilen (low), Maske (schon auf die Plätze der Punkte gedreht), das Ende der Zeilen (die Zeile nach der letzten; über 255 255), x, Größe, Spritenummer, erste Zeile, Zeilen, Breite in Takten, die Basis
(high) (`DH_SIZE` = 10; `DH_SHELL`, `DH_TANK`, `DH_PLANE`, `DH_MISSILE`, `DH_BULLET`). Eine Zeile
auf Zeile L ist das Byte bei Basis + L: die Form des Frames aus dem ROM (Basis = ihre Adresse −
die erste Zeile, `dh_shape`, `dh_base`); die Zeilen von Rakete und Kugel sind `dh_ones` (alle
gesetzt) unter ihren Masken, schon in der Vorlage auf die Plätze der Punkte gedreht ($03 um 6: $C0; Bit 5 der Kugel um 2: $80), also wird keine Zeile gedreht. Nach einem Reset (`pm_empty`, bis zum nächsten
`prepare`) keine Zeilen. Ein leeres Bild (die leere Form des ROM bei $B900: das Flugzeug im Demo, kein Panzer) hat keine Zeilen (`dh_shape`) und berührt nichts: `dh_pf` und `dh_pair` kehren sofort zurück.

| Routine | aufgerufen | was und wie | A / B |
|---|---|---|---|
| `dh_lists` | Anfang von `display` | Zeilen, Positionen und Basen der Deskriptoren; dann das Ende jedes (Feld 2). | 1 300 / 1 300 |
| `dh_sprites` | `display` | HIT = $FF, dann HIT 0, wo: der Panzer die Kante trifft (P1PF), das Flugzeug das Ufer (P2PF), Rakete und Kugel Ufer oder Kante (M0PF, M2PF): `dh_pf`; das Flugzeug und die Granate (P2PL Bit 0), die Rakete und das Flugzeug (M0PL): `dh_pair`. | |
| `dh_pf` | `dh_sprites` | In Seite 12 (`dh_pf.asm`, wie beim TS-Conf). Ein leeres Sprite (keine Zeilen): nichts. Zuerst das Rechteck gegen die Lücken auf allen Zeilen des Sprites auf einmal (`DH_GAP`; A: Bit 0 die des Wassers `eg_*`, Bit 1 die des Ufers `bg_*`): auf jeder darin, nichts; sonst Zeile für Zeile: das Byte der Zeile unter der Maske (keins: die nächste Zeile), der Takt seines ersten Punkts und hinter seinem letzten aus den fertigen Tabellen (B: `edge_lo`, oder `edge2_lo` für die verdoppelten Punkte der Rakete; plus X, 8 Bit, nicht aufs Playfield beschnitten) in den Test, auf den DE zeigt: `.tedge` (der Panzer: nicht im Wasser und auf einer Lücke des Ufers), `.tbank` (das Flugzeug: nicht in einer Lücke des Ufers), `.tunder` (Rakete, Geschoss: nicht im Wasser); das `rowTouches` des C++-Ports. NZ bei der ersten Berührung. | 2 300 / 5 000 |
| `dh_pair` | `dh_sprites` | NZ: die Zeilen zweier Sprites treffen sich: `hit_setup` auf ihren Rechtecken (IX: jede Größe, die Rakete doppelt; IY: einfach), dann pro gemeinsamer Zeile ihre Bits (`dh_bits`) in `hit_test`. | |
| `dh_bits`, `dh_end` | `dh_pf`, `dh_pair`, `dh_obj` | Die Bits von Sprite IX auf Zeile A: das Byte der Zeile unter der Maske, schon oben (Z: keine); die Zeile nach seiner letzten (`dh_lists` legt sie einmal pro Frame in Feld 2). | 400 / 500 |
| `dh_obj` | `display`, pro Objekt (Geschoss, Granate, Flugzeug) | NZ: Sprite IX berührt die Zeilen des aktuellen Objekts (`ds_rowp`, ab der Zeile von X = `ds_counter`, `ds_rows` davon, bei X und Größe des Slots: IY + 22, + 33). Zuerst die gemeinsamen Zeilen (`ds_l1`, `ds_l2` aus `display`, das Ende des Sprites: die meisten Objekte haben keine), dann `hit_setup` auf dem Rechteck des Objekts (8, 16 oder 32 Takte) und dem des Sprites; pro Zeile das Zeilenbyte des Objekts (null: die nächste) und die Bits des Sprites in `hit_test`. | 300 / 800 |
| `hit_setup` | `dh_obj`, `dh_pair` | Z: die Rechtecke (A ab B, C breit, Größe A; B ab D, E breit) treffen sich nicht; sonst `hit_test` für sie eingerichtet: das Byte von B um D = (X von B − X von A) & 7 nach rechts verschoben (Seiten `HT_LO` + D und `HT_HI` + D; D = 0: `HT_IDENT`, `HT_ZERO`), die Bytes K und K + 1 von A (K = dieser Abstand >> 3: das Byte selbst, die Seiten von `ov_exp2` oder `ov_exp4`, dahinter `HT_ZERO`). Kein Beschneiden aufs Playfield: die Sprites bleiben darauf (das Flugzeug im Geistmodus wird in den Takten 33–215 gehalten). | 100 / 300 |
| `hit_test` | `dh_obj`, `dh_pair` | NZ: Byte L von A und Byte C von B treffen sich: vier Tabellenzugriffe und UNDs, nichts berechnet (~100 Takte). | |
| `hit_init` | `tv_setup` | Die Tabellen im Atari-RAM, das sonst niemand nutzt: Nullen bei $0A00, ein Byte wie es ist bei $1800, um D nach rechts verschoben bei $1100 + D × 256 und was es für das nächste Byte übrig lässt bei $1800 + D × 256 (D 1–7); `start_attract` lässt sie stehen. | einmal |

## display.asm

`RIVER_FIRST` und `display_simple.asm`. Das alte Taktmodell des DLI (der Beam des C++-Ports)
ist weg: die Referenz der Prüfungen ist der C++-Port.


## sprites.asm: Sprites, der Copper, `apply`, das Panel

| Routine | aufgerufen | was und wie | A / B |
|---|---|---|---|
| `build_sprites` | `main_frame` | Nicht während eines Resets (die Sprites so, wie das letzte Bild sie ließ). `deco_frame`; die Spieler verborgen, dann das Flugzeug, seine Kugel, der Panzer, die Rakete des Hubschraubers, die Granate (in der Reihenfolge, in der `drawRiver` sie zeichnet, die letzte oben): jedes das beim Start gemachte Muster seines Bildes (`pl_plane`, `pl_tank`, `pl_shell`, `pl_bullet`, `pl_missile`) an seiner Position in seinen eigenen Eintrag (`spr_pl` + 5 k), `pl_sprite`; `build_copper`. | 900 / 1 000 |
| `pl_sprite` | `build_sprites` | Muster A ($FF: keins) auf Zeile D (keins unter dem Fluss), Position E, Paletten-Versatz C: die 5 Attribut-Bytes bei HL (X = 2·(x − 52), 9 Bit; Y; der Versatz; das Muster; 4 Bit, das halbe Muster). | ~100 pro Sprite |
| `obj_off` | `display` (an seinem Anfang), `init_tables` | Die Sprites der Objekte keiner gezeigt (Byte 3 = $40 in jedem der 2 × 11; `ds_obj` setzt die gezeichneten). | 900 / 900 |
| `deco_add` | `dl_deco` (die erste Zeile einer Dekoration) | Die 6 Sprites der nächsten Dekoration, reihum (`deco_next`, `DECO_MAX` = 6): ihre oberste Zeile in Layer 2 (scroll + RIVER_TOP − Zeilen, `deco_row`), der Anker (X = 8 × ihr Byte − 40, 9 Bit; Palettenbank `DECO_BANK` 7; ihr erstes Muster; Anker eines zusammengesetzten, doppelte Breite) und 5 relativ zu ihm (32 Punkte nach rechts, 16 Zeilen nach unten: X-, Y-Versatz; ihre Muster aus `deco_pic` nach der Breite, keins: verborgen); dann `deco_frame` für ihr Y. HL und BC bleiben. | |
| `deco_frame` | `build_sprites`, `deco_add` | Pro gezeigter Dekoration (`DECO_Y`, ausgerollt): das Y des Ankers = ihre oberste Zeile − `show_scroll`; hinter dem Ende des Flusses (Y ≥ 200) der Anker verborgen (alle sechs mit ihm); ihre zweite Zeile unter dem Fluss verborgen (keine Zeilen eines Sprites reichen über `OBJ_LAST`, wo das Clip-Fenster der Sprites das des Panels wird). | 400 / 400 |
| `deco_clear` | `init_tables`, `finish_reset` | Keine Dekoration: alle 36 Sprites verborgen, `deco_next` 0. | |
| `build_copper` | `build_sprites` | Nur wenn die Norm gewechselt hat (`cp_built` 0, `tv_setup`) oder die Farben aus- oder angingen (`colour_bank` 0 oder nicht, gegen `cp_bank_on`): die nach dem Grau der Anzeige wiederhergestellten Ufereinträge (`CP_RESTORE`: ihre Farben, schwarz solange die Farben aus sind), dann `copper_start` und der Teil der Anzeige (`copper_panel`) in die Liste, das End-WAIT. `cp_full` = 1. In bank_colours.asm. | 100 / 100 |
| `apply` | nach `wait_frame` | Das Scrollen von Layer 2 (NR $17), die Liste der Sprites ab Sprite 0 ganz (Port $57: 315 Bytes, zwei OTIR), die Farben von Rand und Wasser der Dekorationen (Sprite-Palettenbank 7: schwarz, während die Zeilen des Flusses verborgen sind), die Farben von Granate, Panzer und Flugzeug (Sprite-Palette), die Farben 0, 2, 3 von Layer 2, sein Clip-Fenster (während Layer 2 nach einem Reset gelöscht wird, ab seinem zweiten Bild: nur die Zeilen des Panels, `l2_hidden`; `l2_clip_y2` die letzte Zeile des Fensters aus `tv_setup`), `panel_frame`, der Copper: angehalten, die ganze Liste gesendet, wenn `cp_full`, sonst nur das X-Scroll-Byte der Laufschrift, neu gestartet (Modus %11). Der Bildschirm aus nach langer Untätigkeit (IDLE_TIME). Nicht in den Zahlen oben. | — |
| `panel_frame` | `apply` | Das Panel: nur die Positionen, die `panel_put` aufgelistet hat (`pf_dirty`; alle nach der Kopie von `start_attract` und `tv_setup`), jede aus `.cells` (die Zelle ihrer linken Hälfte; das erste Zeichen der Zeile nur seine rechte Hälfte), 2 Zellen der Kachel 2·Code + Hälfte und die Farbbits als Paletten-Offset. Die Laufschrift (Hälfte h bei 8h − X0, X0 = 16·TEXT_LO + 38 − 2·FINE_SCROLL): ein Ring in Kartenzeile 26 (Hälfte h in Spalte h mod 40; nur die seit dem letzten Frame neuen Hälften geschrieben, `.ring_write`; alle 40 nach einem Sprung), der X-Scroll X0 mod 320 (9 Bit: `CP_XSCROLL_HI_BACK`, `CP_XSCROLL_BACK`); das Clip-Fenster der Tilemap rechts S = X0 & 7 Punkte kürzer (die Spalte, die umläuft); Sprite 70 (Muster 20, Paletten-Offset 6) bei X 320 − S mit Hälfte h0 + 40 (seine 64 Byte geschrieben, wenn sie sich ändert: `.spr_pattern`). Die Sprites von Nadel und Logo. | ~1 700 die Laufschrift, ~200 das Panel, ~1 400 Nadel und Logo |

Daten: `copper_start` (Index 1 der Palette von Layer 2, ein NOP, wo NR $4A war (die Farbe von T), Y- und X-Scroll der Tilemap 0: ihre Zeilen die des Bildschirms, nichts in den Reihen außerhalb der Anzeige), `copper_panel_ntsc`/`_pal` (in Seite 7, copper_panels.asm: `tv_setup` kopiert einen über Slot 2 nach `copper_panel`; derselbe Aufbau, also gelten die Abstände für beide: Zeile 200: der Y-Scroll der Tilemap für die erste Reihe der Anzeige (`CP_PANEL_Y`, von `tv_setup` gesetzt), die Farben 0–10 von Layer 2 schwarz (`CP_COLOURS`: auch die Ufereinträge, da die Reihen unter der Anzeige alte Flusszeilen zeigen) und das Fenster der Sprites ab Zeile 215 abwärts (`OBJ_LAST` + 1, unter den Zeilen jedes Objekts; Nadel und Logo tiefer); 201: grau (`COPPER_GREY`, von `tv_setup` gesetzt); der Y-Scroll der Tilemap pro Reihe der Anzeige; Zeile 230 (240 PAL): die Farben 0–10 zurück (`CP_RESTORE`: die des Ufers durch `build_copper`, die von Kante und Wasser durch `apply`, `CP_EDGE_BACK`); Y- und X-Scroll der Laufschrift (`CP_XSCROLL_HI_BACK`, `CP_XSCROLL_BACK`); bei `wait_line`: das Fenster der Sprites wieder das des Flusses). `apply` schickt die Bytes von der Kante bis zum X-Scroll (`.cp_send`), wenn die Liste nicht ganz geschickt wird.

## panel.asm (Seite 6): die Zeichen des Panels

| Routine | aufgerufen | was und wie |
|---|---|---|
| `panel_put`, `panel_put_de` | die Schreiber des Panels | Ein Zeichen ins Panel bei HL (DE): nichts, wenn es schon da ist; sonst geschrieben und seine Position in `pf_dirty` aufgelistet (60 oder mehr: alle). |
| `print_bcd` | `show_score`, `show_other_score`, `show_high_score`, `show_bridges`, das Spielende | B BCD-Bytes bei HL als Ziffern bei DE, '0' = C, führende Nullen leer; nichts im Attract-Modus. Pro Stelle (Punkte, Rekord oder Punkte des anderen, Brücken, Brücken des anderen) behält es die Basis der Ziffern und die gedruckten Bytes (`pb_cache`) und kehrt sofort zurück, wenn sie gleich sind. |
| `show_lives` | `prepare` und andere | Die Symbole der Leben; nichts, wenn ihre Zahl die zuletzt gedruckte ist (`sl_last`). |
| `pb_forget` | `start_attract` | Die zuletzt gedruckten Zahlen vergessen (alle neu gedruckt). |

Die Stellen, die sich überlappen, vergessen die der anderen: die Leben und die Brücken des
anderen Spielers, der Text des Spielendes an der Stelle der Leben.

## sound.asm: der Soundtreiber und POKEYs Samples

| Routine | aufgerufen | was und wie | A / B |
|---|---|---|---|
| `sound_driver` | `vbi` | B2A5–B3D8: der Treiber des Originals: Kanal 1 der Startpiep, Ereignisgeräusche, der Piep bei wenig Treibstoff oder der Motor; 2 eine Explosion oder die Rakete; 3 Schießen oder ein Bonusleben; 4 die Granate. Schreibt AUDF/AUDC von POKEY (`pokey_audf`, `pokey_audc`). | 770 / 930 |
| `sound_init` | `restart` | Die DACs an (NR $08), Ring und Kanäle still, `sound_init7` (Seite 7: der AY, POKEYs Tabellen, der DMA programmiert), dann der DMA eingeschaltet ($87), sobald Seite 12 wieder gemappt ist. | |
| `pokey_frame` | `main_frame` | `ay_frame` (die reinen Töne zum AY; alle vier dort: der Ring einmal still gemacht, `snd_idle`, und fertig), dann wie viele Samples: die Zeilen bis `wait_line` (NR $1E/$1F), wo der DMA ist (seine Adresse zurückgelesen), bis `SND_LEAD` (760) voraus, mindestens `SND_MIN_LEAD` (200), höchstens `SND_CAP` (700). Dann: `snd_fill` (der Abschnitt auf 0), jeder Kanal, der nicht auf dem AY ist: Lautstärke × die Verstärkung des Frames (`snd_gain_set`: 8, oder 7–4, wenn die Lautstärken zusammen über 31 liegen, `mul d,e`) als konstanter Pegel (nur Lautstärke, oder AUDF ≤ 4: die Hälfte) oder `pk_channel` (seine Wechsel als + und − in den Ring), dann `snd_sum` (die laufende Summe macht die Pegel). Seiten 14–15 währenddessen bei $0000 (der 17-Bit-Zähler). | 2 400 / 2 500 |
| `snd_gain_set` | `pokey_frame` | `snd_gain`: 8 pro Lautstärkestufe, oder das Höchste, das die Pegel bei 255 oder darunter hält, wenn die Lautstärken der Kanäle am DAC zusammen über 31 liegen (7 bis 36, 6 bis 42, 5 bis 51, sonst 4). | ~150 |
| `snd_fill` | `pokey_frame` | DE Bytes von A ab HL im Ring (zwei Abschnitte am Umlauf), jeder per PUSH von seinem Ende abwärts (SP gesichert). | 2 800 / 2 400 |
| `snd_sum` | `pokey_frame` | Die laufende Summe über DE Samples: `add a,(hl) / ld (hl),a / inc l`, 8-fach abgerollt, für den Rest an der richtigen Stelle betreten (selbstmodifizierter `jp`), Seite für Seite im Ring. ~8 400 Takte für ~270 Samples: etwa 31 pro Sample. | 8 600 / 7 300 |
| `sound_random` | `sound_driver` | RANDOM für die Tonhöhe eines Rauschens (nicht `random_read`, das die Prüfungen zählen). | |

Der Ring: 1024 Byte bei $7C00 (Seite 12), auf 1K ausgerichtet, vom zxnDMA im Burst-Modus mit
Vorteiler 55 (15 909 Hz) an Port $DF gesendet, an seinem Ende neu startend. Pegel 0–240.

## sound_pulses.asm, sound_handlers.asm: die Wechsel eines Kanals

| Routine | aufgerufen | was und wie | A / B |
|---|---|---|---|
| `pk_channel` | `pokey_frame`, pro Kanal mit AUDF ≥ 5 | Bereitet vor: die Teilwerte der Lautstärke (× 0–3 von 4, für einen Wechsel innerhalb eines Samples), die Schritte der Periode für die 4- und 5-Bit-Zähler (`snd_mod15/31`), die Periode als Samples und Takte × 64 in die Schleifen gepatcht; der erste Impuls (`CH_D`, `CH_F`); K = Impulse in diesem Frame (eine 12-Bit-Division, abgerollt: die Ticks liegen unter 4 × SND_CAP < 4096); dann die Schleife für seine Art. | 1 200 / 2 800 |
| `pk_tone` | `pk_channel` | Ein Ton: Der Ausgang wechselt bei jedem Impuls. | |
| `pk_noise` | `pk_channel` | Rauschen: das nächste Bit des 17-Bit-Zählers bei jedem Impuls (die Bits der Reihe nach, bei $0000 gemappt); seine Wechsel am Anfang des Samples (+ oder − die Lautstärke, kein Anteil über zwei Samples). | 4 600 / 12 900 |
| `pk_g4` | `pk_channel` | Der 4-Bit-Zähler, vom 5-Bit-Zähler durchgelassen (AUDC 010: die Rakete des Hubschraubers): beide Zähler als eine Zahl m (`g4_crt`: m = b + 31 ((e − b) mod 15)), ein Impuls m + s, `g4_tab` pro m ($FF nicht durchgelassen, sonst das Bit); die Zähler am Ende aus m zurückgewonnen. Wechsel am Anfang des Samples. | 0 / 1 400 |
| `pk_other` + `pk_handlers` (`adv31`, `adv15`) | `pk_channel` | Die anderen Arten über Handler. | |
| `pk_on`, `pk_off`, `pk_part*` | die Schleifen | Der Wechsel eines Tons oder des Rests bei einem Impuls: Das Sample bekommt den Wechsel abzüglich des Teils vor dem Wechsel, das nächste Sample diesen Teil (kein Brummen durch ganze Samples; Rauschen und Rakete wechseln stattdessen am Anfang des Samples). | |
| `pk_done` | die Schleifen | Der Rest der Ticks des Frames in `CH_D`, `CH_F`, der Ausgang behalten. | |

## sound_ay.asm (Seite 7), sound_ay_run.asm (Seite 13): die reinen Töne auf dem AY

| Routine | aufgerufen | was und wie | A / B |
|---|---|---|---|
| `ay_init` | `sound_init7` | TurboSound an, der erste AY mono, nur Töne, still. | |
| `sound_init7` | `sound_init` | `ay_init`, POKEYs Tabellen in Seite 1, `snd_mod15/31`, der DMA programmiert (nicht eingeschaltet). | |
| `poly_make` | `start` | Der 17-Bit-Zähler des POKEY an den Ticks in die Seiten 14–15 (16K, bei $0000): aus seiner Rekursion q(k) = q(k−9) ^ q(k−11) ^ q(k−12) ^ q(k−17), 8 Bits auf einmal aus den 3 Bytes davor, Startwerte $CF, $37, $33 (wie die General Sound des TS-Conf); nicht in der .nex gespeichert. | |
| `ay_frame` | `pokey_frame` | Für jeden POKEY-Kanal mit reinem Ton (AUDC 101x oder 111x, nicht nur Lautstärke, Lautstärke ≠ 0): sein eigener AY-Kanal (`ay_slot`: 1 A des zweiten AY, 2 A des dritten, 3 B des ersten, 4 C des ersten), die Periode N = (AUDF + 1) × 3,454 (PAL) / 3,422 (NTSC) über `mul d,e`, die Lautstärke über `ay_vol`, das Tonbit des Mixers; `ay_mask` sagt `pokey_frame`, sie zu überspringen. Die Register dieses Frames in `ay_q` (3 Frames × 33: die 0–10 der drei Chips, der Reihe nach über `ay_qi`), hinaus die von vor 2 Frames. | 2 200 / 2 800 |
| `ay_out` | `ay_frame`, `ay_init`, `ay_quiet` | Die Register 0–10 der drei AYs ab HL (der erste bleibt ausgewählt, B = $FF). | 3 400 / 3 400 |
| `ay_quiet` | `pokey_frame` (Ton aus), `ay_init` | Alles still (Lautstärken 0, Mixer $3F). | |

`sound_ay_run.asm` liegt in Seite 13 ($4000), nicht 7, damit `pokey_frame` nie Seite 7 über den Ring
mappt (siehe NOTES: das Knistern).

## panel_init.asm (Seite 7, beim Start)

| Routine | aufgerufen | was und wie |
|---|---|---|
| `panel_init` | `start` (Seite 7 bei $6000) | Die Zeichensätze des Atari dort gebaut, wo das Spiel sie baut (OS-Schrift aus `font.inc`, die Symbole der Cartridge), jedes Zeichen als zwei Kacheln (Kacheln 0–127 die des Panels, 128–255 die der Laufschrift) in Seiten 10–11, die Palette und die Register der Tilemap (NR $6B/$6C/$6E/$6F, Clip), die Sprite-Muster von Nadel und Logo, `edge_lo`/`edge_hi` (der erste und letzte gesetzte Punkt jedes Bytes, für den Kantentest); `edge2_lo`/`edge2_hi`: dasselbe, verdoppelt (die Punkte eines Sprites der Größe 1, für `dh_pf`). |
| `pl_pics` | `panel_init`, vor `obj_pics` (Seite 7) | Die 10 Frames des Flugzeugs (14 Zeilen), die 8 des Panzers (11 Zeilen) und die 7 der Granate (16 Zeilen) aus ihren Zeigertabellen im ROM, wie `prepare` sie in den Player-Missile-Speicher kopiert: je ein 4-Bit-Muster (ein Punkt: 2 Pixel mit Wert 1), geteilt von Frames mit einer Adresse, keines für ein ganz leeres ($FF); die Kugel (8 Zeilen zu einem Punkt) und die Rakete des Hubschraubers (eine Zeile zu 4 Punkten). Muster ab 0 (20 davon). |
| `obj_pics` | `panel_init` (Seite 7) | Die Bilder der Objekte: für die Typen 7–15 die Arten, die sie haben können (ihre eigene, die von `ROM_NEXT_KIND` unter $0C, die der Explosion ab 2 und 3), jede auch gespiegelt, height + 1 Zeilen; 58 Bilder als 4-Bit-Muster ab 24 (ein Muster pro 16 Zeilen), der Wert eines Punkts der Platz der Farbe seiner Zeile in Palettenbank 14 (Typen 12, 15) oder 15 (die anderen); `obj_lookup` (`obj_head`/`obj_e`) hält jedes Bild einmal; `obj_pic` (2 Seiten: gerade, gespiegelt; Art × 16 + Typ) das Muster mit seiner Bank in Bit 7, für `ds_obj`. |
| `deco_pics` | `panel_init`, nach `obj_pics` | Die Bilder der Dekorationen für jede Breite (3, 4, 5, 6, 8, 10 Bytes): ihr Bitmap als bis zu 3 × 2 Sprites (16 Punkte = 4 Bytes nach rechts, in doppelter Breite; 16 Zeilen nach unten), die erste Zeile des Bitmaps die unterste; der Wert eines Punkts: das Ufer durchsichtig (0), schwarz 1, der Rand 2, das Wasser 3 (Palettenbank 7; 1 schwarz hier, 2 und 3 von `apply`); 18 Muster nach denen der Objekte, `deco_pic` (6 × Breite + 3 × Zeile + Spalte, $FF keins). |

## load_rom.asm (Seite 7)

| Routine | aufgerufen | was und wie |
|---|---|---|
| `load_rom` | `start` (nicht in Test-Builds) | Öffnet River_Raid.rom im Ordner des Programms über esxDOS (F_OPEN, F_READ, F_CLOSE; über den Kurznamen, wo lange Namen nicht sichtbar sind) und liest seine 8192 Byte nach $A000 (Seite 5). Ohne sie: `lr_msg` (eine Meldung in der Mitte des ULA-Bildschirms, in Schrift und Farben des Atari) bis zu einem Tastendruck, dann erneut. Unter NextZXOS werden die Karten zuerst neu eingebunden (IDE_MOUNT über M_P3DOS, wie REMOUNT: was es vorher von der Karte gelesen hat, wird nicht behalten), zurück in Laufwerk und Ordner des Programms (M_GETSETDRV, F_GETCWD, F_CHDIR). Nur auf einem echten Next geprüft. |

## Includes

- `vars.inc`: die RAM-Adressen der Spielvariablen im Atari (die Namen des Originals).
- `palette.inc`: die Atari-Palette als Next-Farben (von `tools/mkpalette` gemacht).
- `random.inc`: die Spalten des RANDOM-Schritts (`tools/mkrandom`).
- `font.inc`: die OS-Schrift (`tools/mkfont`, die von AltirraOS, mit ihrem Hinweis).
- `poly.inc`: POKEYs 4- und 5-Bit-Folgen (`tools/mkpoly`); die 17-Bit-Folge macht das Programm beim Start (`poly_make`).

## Was man wissen sollte, bevor man Code ändert

- **Selbstmodifizierender Code** ist in heißen Schleifen üblich: gepatchte Direktwerte und Sprungziele (`.bx1/.be1/.bx2/.be2/.ex1/.ex2/.s1/.s2` von `ds_edge_test`; `.q/.bx0/.bx1/.mask/.k/.tab/.xs/.xe/.test` von `dh_pf`; `.jp` von `snd_sum`; `.pf/.pq` der `pk_*`). Eine Variante muss Byte für Byte geprüft werden (ein übrig gebliebenes `add a,a` hat einmal den Ton verdoppelt).
- **Abgerollte Einsprungpunkte**: `snd_sum` springt für den Rest in die Mitte eines `rept`-Blocks.
- **Slot 2** ist ein Arbeitsfenster: Eine Routine, die dort eine Seite braucht, mappt sie und stellt nichts zurück; der nächste Benutzer mappt seine eigene. **Slot 3** muss Seite 12 bleiben, solange der Ton spielt.
- **Tabellen sind seitenausgerichtet**, damit `ld h,high table / ld l,index` der Zugriff ist: `edge_lo/edge_hi`, `edge2_lo/edge2_hi`, `obj_head`, `ov_exp2`/`ov_exp4`, `eg_*`, `bg_*`, die Palette.
- **Die Prüfungen**: nach jeder Änderung vergleicht `nxcheck` jedes Bild mit dem C++-Port: den
  Zustand, jede Flusszeile in Layer 2 mit den Ufern der Zeile des Ports, die Uferfarbe je
  Zeile, Liste und Speicher des Copper und das ganze Bild jedes Bildes. Der volle Satz dauert
  ~25 Minuten auf 2 Kernen (HANDOFF.de.md, *Methode*). Ein gescheitertes Assemblieren lässt die
  alten Seiten stehen: zuerst die Ausgabe des Builds ansehen.
- **Messen**: `NXHISTALL=Datei` (alle Frames) oder `NXHIST=Datei` (ein Frame) und `src/next/tools/prof.py`; `NXSLOW=T` listet die Frames über T Takten. `NXHISTAPPLY=Datei` tut dasselbe für `apply` (ab dem Ende von `wait_frame`) und druckt dessen Mittel und Maximum; `src/next/tools/prof_local.py build/test.sym Datei Frames [Routine…]` teilt die Zeit auch nach lokalen Labels auf (`ds_edge_test.row`, `panel_frame.mod`, …). Die schwersten Frames: `-stress` mit `NXBRIDGE=80 NXGHOST=1 NXGAME=1`.
- **apply** (~13 900 pro Bild, nicht in den Tabellen oben): die Liste der Sprites ~6 600 (315
  Bytes: alle 63 Sprites jedes Bild), die Laufschrift ~1 700, Nadel und Logo ~1 400, das Panel
  ~200 (nur was sich änderte), die Liste des Copper ~1 400.
- **Eine Neufassung** stellt man am schnellsten durch einen Test-Build sicher, der den neuen Weg jedes Frame neben dem alten ausführt und zählt, wo sie sich unterscheiden (so gemacht für die Kollisionszeilen, das Platzieren, die Cursor), und lässt dann den alten fallen.
