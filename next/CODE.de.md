# Der Assembler-Quelltext des Ports für den ZX Spectrum Next, Datei für Datei

[English](CODE.md) | [Русский](CODE.ru.md) | [Українська](CODE.uk.md) | Deutsch | [Polski](CODE.pl.md) | [Italiano](CODE.it.md) | [Español](CODE.es.md) | [中文](CODE.zh.md) | [日本語](CODE.ja.md)

Für Z80-Programmierer: der eigene Code des ZX Spectrum Next in `src/next/` (der Speicher, das Frame, der Start, Layer 2, die Sprites und der Copper, die Vorbereitung des Panels, der AY und der DAC, das Laden der Cartridge) und die auf dem Next gemessenen Zahlen für alles. Der Code, den beide Ports teilen, steht in [../CODE.de.md](../CODE.de.md), der eigene von TS-Conf in [../tsconf/CODE.de.md](../tsconf/CODE.de.md). Die eigene Hardware des Next, wie dieser Code sie nutzt: Z80N-Befehle (`nextreg`, `mul`), 8K-Slots, Layer 2 spaltenweise, der Copper, die Tilemap, Sprites mit Skalierung, zxnDMA und DAC, drei AYs, 50 und 60 Hz.

## Die Zahlen

Die Zeiten sind Takte des Next-Kerns bei 28 MHz pro Bild, gemittelt, aus dem Histogramm von
nxcheck (`NXHISTALL=Datei`, dann `python3 src/next/tools/prof.py build/test.sym Datei 60`, geteilt durch
die Bilder), auf dem Build der Prüfung (der Code des Spiels: Bildschirmspeicher gibt es in
keinem). Zwei Läufe:

- **A**: PAL, Bot 1, 3 000 Bilder vom Start (das übliche frühe Spiel): ~65 100 pro Bild im Schnitt, ~159 200 höchstens;
- **B**: `-stress` ab Brücke 80, PAL, 6 000 Bilder (`NXBRIDGE=80 NXGHOST=1 NXGAME=1`: alle Slots belegt, volle Geschwindigkeit, Dauerfeuer): ~97 200 im Schnitt, ~158 800 höchstens (NTSC ~93 900 / ~157 000; bei 14 MHz PAL ~79 800 / ~141 500 von ~283 500, NTSC ~77 100 / ~139 900 von ~240 000, keines zu spät).

Ein Bild hat ~567 000 Takte bei PAL und ~481 000 bei NTSC (halb so viel bei 14 MHz). Die Arbeit eines Bildes reicht vom Beginn von `apply` (nach `wait_frame`) bis `frame_done`: alles außer dem Warten. `apply` (und damit `panel_frame`) ist ~13 900 davon (`NXHISTAPPLY`), die Hälfte davon die Liste der Sprites (315 Bytes); das Histogramm unten beginnt danach. Die Zeit einer Routine sind nur ihre eigenen Befehle: Die Routinen, die sie aufruft, zählen unter ihren eigenen Namen.

Nach Teilen (A / B):

| Teil | A | B |
|---|---|---|
| die Anzeige: Platzieren der Objekte und Kollisionen (`display_simple`, `display_objs`, `display_hits`) | 16 000 | 32 000 |
| Ton (`pokey_frame`, `snd_*`, `pk_*`, `ay_*`, `sound_driver`) | 21 000 | 31 500 |
| neue Flusszeilen (`river_gen`, `render_line`, `rl_row`) | 7 700 | 17 700 |
| Sprites und die Liste des Copper (`build_sprites`, `deco_frame`, `pl_*`, `build_copper`) | 2 900 | 3 300 |
| die Spiellogik und der Rest (`prepare`, `main_loop`, `move_objects`, `random_step`, das Drucken der Anzeige, …) | 10 200 | 10 700 |

Die teuersten Routinen (A / B):

| Routine | A | B | Datei |
|---|---|---|---|
| `pk_noise` | 3 900 | 10 800 | sound_pulses |
| `rl_row` | 4 800 | 10 600 | render |
| `display` (eigener Code) | 4 200 | 8 100 | display_simple |
| `snd_sum` | 8 600 | 8 600 | sound |
| `ds_obj` | 3 200 | 7 200 | display_objs |
| `ds_edge_test` | 2 000 | 6 300 | display_simple |
| `dh_pf` | 2 300 | 4 900 | dh_pf |
| `move_objects` | 1 200 | 2 300 | game |
| `snd_fill` | 2 800 | 2 800 | sound |
| `pk_channel` | 1 200 | 2 800 | sound_pulses |
| `scroll_objects` | 400 | 1 000 | river_gen |
| `dh_lists` | 1 300 | 1 300 | display_hits |
| `draw_line` | 500 | 1 200 | river_gen |
| `ay_out` | 1 200 | 1 200 | sound_ay_run |
| `pk_g4` | 0 | 1 200 (~11 000 in einem Bild, wenn die Rakete klingt) | sound_pulses |
| `render_line` (eigener Code) | 700 | 1 600 | render |
| `dh_sprites` | 1 000 | 1 000 | display_hits |
| `build_sprites` | 900 | 1 000 | sprites |
| `obj_off` | 900 | 900 | sprites |
| `dh_obj` | 300 | 800 | display_hits |
| `ay_frame` + `ay_c1`–`ay_c4` | 600 | 600 | ay_tones |
| `deco_frame` | 400 | 400 | sprites |

Das schwerste Bild von B (~165 000, vor den letzten Änderungen an Anzeige und Objekten): der Ton ~43 000 (das Rauschen und die Rakete auf dem DAC: `pk_noise` ~10 600, `pk_g4` ~11 400), die neuen Flusszeilen ~35 000 (`rl_cols` ~25 600), das Platzieren und die Kantentests (`display`, `ds_obj`, `ds_edge_test`) ~36 000, die Kollisionen (`dh_pf`, `dh_pair`, `dh_bits`, `dh_obj`) ~14 000. Das war, als `rl_cols` die ganze Zeile mit der Farbe des Ufers füllte und dann das Wasser darüber; jetzt wird die Zeile in einem Durchgang geschrieben (`rl_row`), in B im Schnitt ~10 600 (vorher ~28 000).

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
| 6 | $C000–$DFFF | 6: Code; $DE00–$DFFF die Plätze der Zeile nach Takt (`rl_slo`, render.asm) | — |
| 7 | $E000–$FFFF | 1: Variablen, Tabellen (darunter die Lücken des Ufers `bg_*`), der Stack (von $0000 abwärts bis über $FF00) | — |

Seite 4 endet bei ~$9A2C (von $A000), Seite 6 bei ~$DAF4 (von $DE00), Seite 7 bei ~$6DF5 (der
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
3. `wait_frame`: fragt die aktive Videozeile ab (NR $1E/$1F) bis `wait_line` (208 NTSC, 220 PAL), unter der Laufschrift, wo sich auf dem Bildschirm nichts ändert.
4. `apply`: Alles Gebaute wird auf einmal wirksam (Scroll und Farben von Layer 2, die Attribute der Sprites, die Kacheln des Panels, die Liste des Coppers).
5. `pokey_frame` (Seite 13 bei $4000), gleich nach `apply` (wie bei TS-Conf): die Samples des jetzt gezeigten Frames in den Ring des DAC und seine Töne zum AY (bei 3,5 MHz stattdessen der ganze Ton auf dem ersten AY).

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

## render.asm: eine Zeile in Layer 2

| Routine | aufgerufen | was und wie | A / B |
|---|---|---|---|
| `render_line` | `line_done` | Zuerst `line_bank`. Die Farbtakte 20–179 (`WINDOW_FIRST`) der Zeile in die Zeile A von Layer 2, nach ihren Zahlen, in einem Durchgang (`rl_row`): wo ein Stück beginnt, wird der Platz seines Takts zu `ld a,r` seiner Farbe (B die des Ufers: ihr Eintrag, `rl_sub`, bei einer blinkenden Zeile, `bg_s2` = 224, die des Randes; C die des Randes, 2; D die des Wassers, 3; E die des Ufers nach der ersten Lücke, bei einer kleinen Insel die des Randes), die Adresse aus `rl_slo` nach Takt (vor der Zeile: ihr Anfang; danach: ihr Ende); danach werden die Plätze wieder nops (ihre Adressen auf dem Stack). Die Stücke: das Ufer bis 4 Takte vor der ersten Lücke des Wassers, der Rand 4 Takte, das Wasser, der Rand 4 Takte; mit einer zweiten Lücke dasselbe noch einmal, die Insel dazwischen; das Ufer bis zum Ende der Zeile. Die Dekorationen sind Sprites (sprites.asm). In Seite 6. | 700 / 1 600 |
| `rl_row` | `render_line` | Die ganze Zeile, Farbe A: je 8K-Seite von Layer 2 (`nextreg $52`, `ld h,$40`) 16 Takte, jeder ein Platz (`nop` oder `ld a,r`) und seine 2 Spalten hinunter (`ld (hl),a`, `inc h` zweimal: Layer 2 ist spaltenweise gespeichert, Byte x·256 + y). 26 Prozessortakte pro Takt. | 4 800 / 10 600 |
| `line_bank` | `render_line` | Wie bei TS-Conf (tsconf/CODE.de.md): `lineBankColour` des C++-Ports, nur berechnet, wenn es sich ändern kann, an einer Brücke (`road_row`, geführt von `place_object`, `restore_checkpoint` und `scroll_objects`); eine neue Farbe setzt `rl_sub`, ihren Eintrag: 1, dann 4–10. In bank_colours.asm (Seite 6). | 50 (nach einer Brücke: 30) |
| `bank_init` | `start` (Seite 7, nach `panel_init`) | Die Farben des Ufers, jede einmal: $D2, $D6, die der 20 Straßenzeilen (`bank_cols`, `bank_n`, höchstens 8), die Einträge 1, dann 4–10 von Layer 2 (`bank_set`). | einmal |
| `bank_set` | `bank_init`, `apply` | Die Ufereinträge von Layer 2: ihre Farben (E = 1) oder schwarz (E = 0, die Farben aus: `apply`, wenn sich `show_bank` ändert, `ap_bank_on`). | |

## display_objs.asm

| Routine | aufgerufen | was und wie | A / B |
|---|---|---|---|
| `ds_obj` | `display`, pro Objekt mit Zeilen | Die zwei Sprites des Objekts, ganz an den Platz seines Slots geschrieben (`spr_obj` + 10 × Slot): sein Bild aus `obj_pic` (nach Art, Typ und Spiegelung: Seite + gespiegelt, Art × 16 + Typ; keins: `ob_miss`, Test-Builds, nicht gezeichnet), X = 2·(x − 52) mit der Bank und Bit 8 von X, die Skalierung (doppelte oder vierfache Breite), die ersten 16 Zeilen ab seiner ersten Zeile, die nächsten 16 (Muster + 1), wenn der Typ höher als 16 Zeilen ist, sonst verborgen (Byte 3 = $40); ein Sprite, dessen erste Zeile unter dem Fluss liegt, verborgen. Ein Objekt, dessen erste Zeile auf oder über Zeile 28 liegt (über dem oberen Rand des Flusses), wird um k = start − y Zeilen nach oben gerückt, sodass seine Sprites seine ganze Form sind und das Clip-Fenster der Sprites sie beschneidet. Am Ende von Seite 4. | 3 200 / 7 300 |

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
| `pf_colours` | `panel_frame` | PF0-PF2 des Panels in diesem Frame (`panel_colours`, src/panel_colours.asm): PF0 $1E, PF1 $8E (das Grau des Panels $06 für die des Spielers, solange sie blinkt), PF2 $1E ($8E für den markierten Spieler 2), in die Palette der Tilemap (Offsets 0-2, Pixel 1); danach wieder die Palette von Layer 2 gewählt. | |
| `pal_switch` | `main_frame` (C, V: `pal_toggle`) | Die Palette `pal_sel` (Bit 0 NTSC-Farben, Bit 1 Modell atari800) aus `pal_tables` (Seite 16 solange bei $4000) nach `palette`; dann die 128-255 der Sprites, die Bänke der Objekte (`op_bankn`, `op_bankc`), die Sprites des Panels, PF3 der Tiles und die Laufschrift, das Grau des Copper (`cp_built` 0) und `bank_set`. In bank_colours.asm. | einmal |

Daten: `copper_start` (Index 1 der Palette von Layer 2, ein NOP, wo NR $4A war (die Farbe von T), Y- und X-Scroll der Tilemap 0: ihre Zeilen die des Bildschirms, nichts in den Reihen außerhalb der Anzeige), `copper_panel_ntsc`/`_pal` (in Seite 7, copper_panels.asm: `tv_setup` kopiert einen über Slot 2 nach `copper_panel`; derselbe Aufbau, also gelten die Abstände für beide: Zeile 200: der Y-Scroll der Tilemap für die erste Reihe der Anzeige (`CP_PANEL_Y`, von `tv_setup` gesetzt), die Farben 0–10 von Layer 2 schwarz (`CP_COLOURS`: auch die Ufereinträge, da die Reihen unter der Anzeige alte Flusszeilen zeigen) und das Fenster der Sprites ab Zeile 215 abwärts (`OBJ_LAST` + 1, unter den Zeilen jedes Objekts; Nadel und Logo tiefer); 201: grau (`COPPER_GREY`, von `tv_setup` gesetzt); der Y-Scroll der Tilemap pro Reihe der Anzeige; Zeile 230 (240 PAL): die Farben 0–10 zurück (`CP_RESTORE`: die des Ufers durch `build_copper`, die von Kante und Wasser durch `apply`, `CP_EDGE_BACK`); Y- und X-Scroll der Laufschrift (`CP_XSCROLL_HI_BACK`, `CP_XSCROLL_BACK`); bei `wait_line`: das Fenster der Sprites wieder das des Flusses). `apply` schickt die Bytes von der Kante bis zum X-Scroll (`.cp_send`), wenn die Liste nicht ganz geschickt wird.

## sound_ay.asm (Seite 7), sound_ay_run.asm (Seite 13): die reinen Töne auf dem AY

| Routine | aufgerufen | was und wie | A / B |
|---|---|---|---|
| `ay_init` | `sound_init7` | TurboSound an, die AYs mono, `ay_tables` (die für PAL und NTSC, in Seite 13), `ay_quiet`. | |
| `sound_init7` | `sound_init` | `ay_init`, POKEYs Tabellen in Seite 1, `snd_mod15/31`, der DMA programmiert (nicht eingeschaltet). | |
| `poly_make` | `start` | Der 17-Bit-Zähler des POKEY an den Ticks in die Seiten 14–15 (16K, bei $0000): aus seiner Rekursion q(k) = q(k−9) ^ q(k−11) ^ q(k−12) ^ q(k−17), 8 Bits auf einmal aus den 3 Bytes davor, Startwerte $CF, $37, $33 (wie die General Sound des TS-Conf); nicht in der .nex gespeichert. | |
| `ay_frame` | `pokey_frame` | `src/ay_tones.asm` ([../CODE.de.md](../CODE.de.md)): POKEYs Kanal 1 das A des zweiten AY, 2 das A des dritten, 3 das B des ersten, 4 das C des ersten; `ay_mask` sagt `pokey_frame`, sie auszulassen; sofort ausgegeben (`ay_done`: `ay_out`). | 600 / 600 |
| `ay_out` | `ay_frame` | Die 15 Register, die die vier Kanäle benutzen, aus `ay_regs`: des ersten AY 2–5, 7, 9, 10, des zweiten und dritten 0, 1, 7, 8 (der erste bleibt ausgewählt). | 1 200 / 1 200 |
| `ay_quiet` | `pokey_frame` (Ton aus), `ay_init` | `ay_regs` genullt, die Mixer $3F, `ay_off` (alle drei Chips still). | |
| `pn_frame`, `pn_leave` | `pokey_frame` bei 3,5 MHz (`cpu_down` 3) | Der ganze Ton auf dem ersten AY, keine Samples: `src/ay_one.asm` und `src/sound_ay_noise.asm` im Modul `pn` (Seite 13; [../CODE.de.md](../CODE.de.md)); beim Hinein der Ring still, `ay_off`, die Periode des Rauschens 31, `pn.ay_resend`; beim Hinaus (`pn_leave`) `ay_off`. | |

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

## Was man wissen sollte, bevor man Code ändert

- **Slot 2** ist ein Arbeitsfenster: Eine Routine, die dort eine Seite braucht, mappt sie und stellt nichts zurück; der nächste Benutzer mappt seine eigene. **Slot 3** muss Seite 12 bleiben, solange der Ton spielt.
- **Messen**: `NXHISTALL=Datei` (alle Frames) oder `NXHIST=Datei` (ein Frame) und `src/next/tools/prof.py`; `NXSLOW=T` listet die Frames über T Takten. `NXHISTAPPLY=Datei` tut dasselbe für `apply` (ab dem Ende von `wait_frame`) und druckt dessen Mittel und Maximum; `src/next/tools/prof_local.py build/test.sym Datei Frames [Routine…]` teilt die Zeit auch nach lokalen Labels auf (`ds_edge_test.row`, `panel_frame.mod`, …). Die schwersten Frames: `-stress` mit `NXBRIDGE=80 NXGHOST=1 NXGAME=1`.
- **apply** (~13 900 pro Bild, nicht in den Tabellen oben): die Liste der Sprites ~6 600 (315
