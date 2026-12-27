# Der Assembler-Quelltext des TS-Conf-Ports, Datei für Datei

[English](CODE.md) | [Русский](CODE.ru.md) | [Українська](CODE.uk.md) | Deutsch | [Polski](CODE.pl.md) | [Italiano](CODE.it.md) | [Español](CODE.es.md) | [中文](CODE.zh.md) | [日本語](CODE.ja.md)

Für Z80-Programmierer, die den Code des TS-Conf-Ports lesen oder schneller machen wollen. Das Spiel selbst (seine Logik, der Flussgenerator, die Platzierung der Objekte und die Kollisionen, der Soundtreiber) ist der Code, den beide Ports in `src/` teilen; [../CODE.de.md](../CODE.de.md) beschreibt diese Routinen, und dieses Dokument sagt nur, was hier anders ist. Das Eigene von TS-Conf, in `src/tsconf/` (das Bild, die Uferfarbe je Zeile, die Sprites, das Panel, der Ton auf einer General Sound oder einem Covox, der Start von einer SD-Karte), ist hier Routine für Routine beschrieben, mit dem, was es kostet. Der Überblick steht in [README.de.md](README.de.md).

## Die beiden Maschinen nebeneinander

Dasselbe Spiel, zwei Arten, es zu zeigen. Was sich unterscheidet und wo es sich im Code zeigt:

| | ZX Spectrum Next | TS-Conf (ZX Evolution) |
|---|---|---|
| Prozessor | Z80N mit 28 MHz (3,5 / 7 / 14 / 28), Interrupts aus: das Frame durch Abfragen der Rasterzeile | Z80 mit 14 MHz (3,5 / 7 / 14), Cache an; der Frame-Interrupt, IM 2, von Ereignis zu Ereignis das Frame hinunter verschoben |
| Z80N-Befehle | `nextreg`, `mul`, `outinb`… | keine: ein Register ist `ld bc,port / out (c),a`; `mul` nicht nötig |
| Speicher | 8K-Slots (MMU, NR $50–$57) | 16K-Fenster (PAGE0–PAGE3); Fenster 0 beschreibbares RAM (MEMCONFIG), also liegt das RAM des Atari bei $0000 |
| Der Fluss | Layer 2, 320×256, 8 Bit, spaltenweise: eine Zeile sind 320 Schreibzugriffe die Spalten hinunter, 10 Seiten der Reihe nach | 16 Farben, 320×240, eine Bildzeile 256 Byte (2 Punkte pro Byte): eine Zeile sind 160 Byte entlang der Zeile, eine Seite, meist vom DMA gefüllt |
| Scrollen | NR $17, ein Ring von 256 Zeilen | GYOFFS, ein Ring von 512 Zeilen (`scroll` 9 Bit) |
| Die Uferfarbe pro Zeile | die Einträge 1 und 4–10 von Layer 2, einmal gesetzt; die Uferpunkte einer Zeile im Eintrag ihrer Farbe (`line_bank`) | die Einträge 1 und 9–15 einer Palette (PALSEL 0, CRAM), einmal gesetzt; die Uferpunkte einer Zeile im Eintrag ihrer Farbe (`line_bank`) |
| Sprites | 128 Muster zu 16×16, 4 oder 8 Bit, Skalierung ×2 ×4; ein Objekt ist ein Sprite pro 16 Zeilen, eine Dekoration 6 Sprites; die Plätze der Liste fest | ein Bildspeicher von 512×512 zu 4 Bit (SGPAGE), jede Größe bis 64×64, keine Skalierung: jedes Bild 16, 32 und 64 Punkte breit gehalten; ein Objekt ist ein Sprite, eine Dekoration zwei; die Einträge des SFILE fest |
| Farben | NR $41 usw., 9 Bit | CRAM über das FM-Fenster bei $E000 (`CRAM_SHADOW`): die Farben und die Liste der Sprites (SFILE) bei $E200 sind einfache Speicherzugriffe |
| Das Panel und die Laufschrift | die Tilemap über allem, ihr Y- und X-Scroll per Copper; die Laufschrift ein Ring aus Kacheln + ein Sprite an der Nahtstelle | Tile-Ebene 1: die Zeichen als einmal gezeichnete Tiles (ein Zeichen zwei Tiles), das Spiel schreibt nur die Map; ihr Y ändert sich nie (T1YOFFS 6), ihr X das des Panels, ab der Zeile der Laufschrift deren (T1XOFFS durch den Frame-Interrupt); die Laufschrift ein Ring aus 32 Zeichen über die 512 Punkte der Map; Tile-Ebene 0 das Grau unter den Zeichen und das Schwarz über und unter dem Fluss |
| Ton | die Geräusche des POKEY in einen Ring, der zxnDMA in den DAC (`pokey_frame` auf der Haupt-CPU gleich nach `apply`, ~22 000–34 000 ihrer 28-MHz-Takte pro Bild); reine Töne auf 3 AYs | reine Töne auf 2 AYs (derselbe Code, `src/ay_tones.asm`); der Rest auf dem eigenen Z80 einer General Sound (`src/tsconf/gs/`): Die Haupt-CPU schickt 8 Bytes pro Bild (~5 000 mit dem Treiber und den AYs). Ohne Karte, auf dem Covox: Die Haupt-CPU führt `pokey_frame` in einen Ring aus, der Zeilen-INT gibt ihn auf Port $FB aus (~48 000 Takte pro Bild der INT; den Ring füllt der DMA). |
| Die Cartridge | esxDOS: River_Raid.rom aus dem Ordner des Programms | eigener Code für SD und FAT16/FAT32: die Karte wird durchsucht (Wild Commander gibt keinen Ordner) |
| TV | 50 oder 60 Hz (CAPS + 1) | nur 50 Hz: das Frame der Platine |
| Das Bild löschen | PUSH, zwei Seiten von Layer 2 pro Frame | die Füllung des DMA, ein halbes Bild pro Frame |
| Werkzeuge | `nxcheck` (Next-Kern), `NXHISTALL` + `tools/prof.py` | `tscheck` (TSConf-Kern), `TSHISTALL` + `src/next/tools/prof.py` |

## Die Zahlen

Zeiten sind Takte des TSConf-Kerns bei 14 MHz (dem Takt der CPU), ein Frame hat ~286 800. Aus
dem Histogramm von tscheck (`TSHISTALL=Datei`, dann `python3 src/next/tools/prof.py build/test.sym
Datei 60`, geteilt durch die Frames), auf dem Build der Prüfung (`-DTEST`: der Code des Spiels;
einen Bildschirmspeicher gibt es in keinem von beiden). Mit einem General Sound, die Geräusche
kosten die Haupt-CPU also nichts. Zwei Läufe:

- **A**: Bot 1, 3 000 Frames vom Start: die Arbeit ~35 900 pro Frame im Mittel, ~54 500
  höchstens;
- **B**: `-stress` ab Brücke 80, 6 000 Frames (`TSBRIDGE=80 TSGHOST=1 NXGAME=1 … -bot 1
  -stress`: alle Slots belegt, volle Geschwindigkeit, Dauerfeuer): ~58 800 im Mittel, ~77 900
  höchstens.

Die Arbeit reicht vom Beginn von `apply` (nach `wait_frame`) bis `frame_done`: alles außer dem Warten auf den Bild-INT. Die Teile unten stammen aus dem Histogramm, das jeden Befehl zählt: auch `apply` und die INTs.

Nach Teilen (A / B):

| Teil | A | B |
|---|---|---|
| das Display: Platzierung der Objekte und Kollisionen, die Sprites der Objekte (`display`, `ds_*`, `dh_*`, `hit_*`, `obj_off`) | 15 000 | 29 400 |
| neue Flusszeilen (`river_gen`, `render_line`, `line_done`, `push_line`) | 4 200 | 9 800 |
| die übrigen Sprites (`build_sprites`, `pl_*`, `deco_*`, `sfile_put`) | 2 600 | 3 400 |
| `apply`, das Panel und die Interrupts (`apply`, `panel_frame`, `panel_draw`, `irq`, die Ausgabe des Panels) | 5 100 | 5 200 |
| Ton (`sound_driver`, `snd_*`, `gs_*`, `ay_*`) | 4 900 | 5 200 |
| die Spiellogik und der Rest (`move_objects`, `main_loop`, `random_step`, `vbi`, …) | 5 600 | 7 200 |

Die teuersten Routinen (A / B):

| Routine | A | B | Datei |
|---|---|---|---|
| `display` (eigener Code) | 4 400 | 8 600 | display_simple |
| `ds_obj` | 2 400 | 5 700 | display_objs |
| `ds_edge_test` | 1 700 | 5 400 | display_simple |
| `dh_pf` | 2 100 | 4 500 | dh_pf |
| `render_line` | 1 600 | 3 800 | render |
| `move_objects` | 1 100 | 2 100 | game |
| `gs_send` + `gs_wait_c` + `gs_wait_d` | 2 200 | 2 100 | sound_gs |
| `panel_frame` | 1 600 | 1 600 | panel_ts |
| `dh_lists` | 1 400 | 1 400 | display_hits |
| `scroll_objects` | 500 | 1 100 | river_gen |
| `ay_out` | 1 300 | 1 300 | sound_ay |
| `draw_line` | 500 | 1 200 | river_gen |
| `build_sprites` | 900 | 1 000 | sprites |
| `apply` (eigener Code) | 1 000 | 1 000 | river_raid |
| `pl_sprite` | 500 | 1 000 | sprites |
| `dh_sprites` | 1 000 | 1 000 | display_hits |
| `dh_obj` | 300 | 800 | display_hits |
| `irq` | 800 | 800 | river_raid |
| `deco_frame` | 600 | 800 | sprites |
| `ay_frame` + `ay_c1`–`ay_c4` | 600 | 800 | ay_tones |
| `obj_off` | 400 | 400 | sprites |
| `hit_setup` | 100 | 300 | display_hits |
| `sfile_put` | 300 | 300 | river_raid |
| `panel_draw` | 200 | 200 | panel_ts |

Bei 7 MHz (`TSSPEED=1`, ~143 400 Takte pro Frame) ist die Arbeit dieselben Befehle: `-stress`
ab Brücke 80 ~47 600 im Mittel, ~66 400 höchstens, keiner zu spät; bei 3,5 MHz (`TSSPEED=0`,
~71 700 pro Frame) Bot 1 ~28 000 / ~43 100 und `-stress` vom Start ~27 200 / ~42 500, von 3 000
keiner zu spät; `-stress` ab Brücke 80 ~47 200 / ~65 800 über 6 000 Frames, auch keiner zu
spät.

(`prof.py` nimmt den Namen einer Routine vom nächsten globalen Label unterhalb der Adresse.
Adressen unter $4000 sind die Arbeit des Starts in INIT_PAGE: weglassen.)

## Speicher, während der Code läuft

16K-Fenster und die Seiten darin (die 16K-Seiten der Platine):

| Fenster | Adresse | normalerweise | umgemappt von |
|---|---|---|---|
| 0 | $0000–$3FFF | 1 (`ATARI_PAGE`): das RAM des Atari an den Adressen des Originals | beim Start: 3 (`INIT_PAGE`: dort laufen `sprite_pics.asm`, `gs_load.asm`, `load_rom.asm`) |
| 1 | $4000–$7FFF | 5 (`WORK_PAGE`): $4000 frei (`SPANS`: der Sektorpuffer von load_rom beim Start), Puffer ab $6000 (`ov_exp2/4`, `eg_*`, `bg_*`, `edge_lo/hi`, `edge2_*`, `rnd_tab`), der OS-Zeichensatz bei $7D00 | `render_line`: eine Seite des Flussbilds (32–47); `panel_draw`: die Tilemap (7); beim Start auch die Tiles (8) und die Bilder der Sprites (24–31); immer zurück auf 5 |
| 2 | $8000–$BFFF | 2 (`CODE_PAGE`): Code bis ~$9C35, das Modul bei $A000 | — |
| 3 | $C000–$FFFF | 6 (`HIGH_PAGE`): Code bis ~$DFF5, dann bei $E000 das FM-Fenster (`CRAM_SHADOW`: CRAM $E000–$E1FF, das SFILE $E200–$E3FF; die Schreibzugriffe gehen auch ins RAM darunter), Tabellen und Variablen bis ~$F59A, danach `spans.asm` (unter $E000 kein Platz mehr für Code), der Stack, die IM-2-Vektoren bei $FE00 | — |

Die Bilder: der Fluss ab Seite 32 (`VID_PAGE`, 16 Seiten: 512 Zeilen zu 512 Byte, von jeder 320
Punkte sichtbar), die Tilemap (beide Ebenen) in Seite 7, die Punkte der Tiles (die der Ebene 0
und die Zeichen des Panels) ab Seite 8, die 512×512 Punkte der Sprites in den Seiten 24–31
(`SGPAGE`), die Quotienten von `pk_channel` auf dem Covox in den Seiten 48–79 (`DIV_PAGE`). Der Code der INIT_PAGE endet bei ~$0D68, die Puffer der Arbeitsseite bei $7600. Das
FM-Fenster ist dauerhaft an: nichts anderes darf $E000–$E3FF benutzen, und $E400–$E4FF sind
seine Register (`palette_lo` liegt dort, nur gelesen).

## Das Frame

`main_frame` (river_raid.asm), jedes Frame:

1. Hält fest, was das Bild dieses Frames zeigt (`scroll`, die Farben von Kante und Wasser, den Spieler), `read_input`.
2. Normalerweise: `prepare` → `display` → `build_sprites` → `main_loop` → `vbi`. Während eines Resets (`busy`): `display` → `build_sprites` → `clear_layer2_page` → (`finish_reset` im letzten) → `vbi`.
3. `wait_frame`: HALT, bis der Frame-Interrupt gekommen ist (`frame_flag`), bei `FRAME_LINE`, unter dem Panel.
4. `apply`: alles Gebaute wird wirksam (der Scroll, der Ton, die Farben, das SFILE und das
   Ereignis des Interrupts für das kommende Frame).
5. `panel_draw`: die geänderten Zeichen des Panels und die neuen der Laufschrift in die Map der
   Tile-Ebene 1, gleich nach `apply`: Die Map ist die gezeigte und der Bild-INT kommt direkt über
   dem Panel, also müssen sie geschrieben sein, bevor der Strahl dort ist (bei 3,5 MHz ließen die
   zuerst gemachten Samples des Covox ihn vorbei).
6. `snd_frame`: der Ton des jetzt gezeigten Bildes, wie `pokey_frame` des Next gleich nach seinem `apply`: die Töne der AYs sofort ausgegeben; auf dem Covox auch seine Samples (`cvx_frame`); eine Karte macht ihre eigenen, wenn `apply` ihr die Register schickt.

Während das Bild gezeichnet wird, kommt der Interrupt zweimal, bei den Ereignissen der Liste,
die `apply` scharf gemacht hat (`ev_panel`): EV_T1X in der Zeile der Laufschrift (das X der
Tile-Ebene 1, T1XOFFS), dann der des Frames (EV_END) unter dem Panel. Jeder kommt am rechten
Rand der Zeile davor (HSINT = 208), und T1XOFFS wird ab der übernächsten Zeile übernommen, so
ist die Laufschrift bei jedem CPU-Takt an ihrem Platz, wo auch immer die Arbeit gerade ist. Das
Panel braucht keinen weiteren Interrupt: das Y der Tile-Ebene 1 ändert sich nie und ihr X ist
ab dem oberen Rand des Frames das des Panels (`river_regs`). Die Uferfarben brauchen auch
keinen: die Punkte jeder Zeile stehen im Eintrag ihrer Farbe der einen Palette.

### Ton und INTs im Frame

Die gemeinsame Reihenfolge des Frames steht in „Die Reihenfolge im Frame“ in [../CODE.de.md](../CODE.de.md). Das Eigene von TS-Conf:

- Die ganze Zeit, über dem Code des Frames, kommt der INT an den Ereignissen: die Laufschrift (EV_T1X), dann der des Frames (EV_END) unter dem Panel. Beim Covox noch `line_int`: ~320-mal pro Frame gibt er das nächste Sample aus dem Ring aus (bei 3,5 MHz aus).
- `apply`, gleich nach `wait_frame`: `river_regs` (Scroll und Farben des Frames), `panel_frame` (Zahlen des Panels, Laufschrift), `sfile_put` (die Sprites per DMA ins SFILE); mit dem General Sound noch `snd_out` (die Register der Karte).
- `panel_draw`: die geänderten Zeichen in die gezeigte Map, bevor der Strahl dort ist.
- `snd_frame`. Beim General Sound nur die AY-Töne. Beim Covox `cvx_frame` → `pokey_frame`: die POKEY-Kanäle (`pk_channel`, dann `pk_noise` oder `pk_g4`) legen ihre Sprünge in den Ring; DMA löscht ein Stück des Rings, während die AY-Töne berechnet werden (`ay_frame`); `snd_sum` macht aus den Sprüngen Pegel.

---

## Die gemeinsamen Dateien (`src/`)

Der Code des Spiels, eine Datei für beide Maschinen; was sich unterscheidet, steht unter `ifdef NEXTBUILD` (der Next) oder `ifndef NEXTBUILD`:

- `river_gen.asm`, `panel.asm`, `display.asm`, `display_simple.asm`, `display_hits.asm`, `dh_pf.asm`, `spans.asm`, `vars.inc`, `font.inc`, `random.inc`, `poly.inc`: für beide gleich.
- `game.asm`: `tm_colour` schreibt hier BORDER (ein CRAM-Eintrag: `TM_*` sind die freien Einträge von Gruppe 11 ab 2, ihre Farben setzt `tm_cram`), und `TM_COLOUR` ruft es nur, solange T an ist; `push_line` bewegt `scroll` in einem Ring von 512 Zeilen (9 Bits) und zeichnet in die Bildzeile `scroll + RIVER_TOP`.
- `play.asm`: `clear_layer2_page` hat jede Maschine für sich (hier in river_raid.asm, der DMA); `read_input` hier ohne CAPS + 1 (kein 60 Hz), CAPS + 2 (Ton aus), den zweiten Kempston und das Mega-Drive-Pad; sein CAPS + 3 geht reihum durch drei Takte (14, 7, 3,5 MHz), auch auf dem Covox (`cpu_spd`: bei 3,5 macht `cvx_frame` keine Samples, der ganze Ton auf dem ersten AY).
- `sound.asm`: hier nur `sound_driver` und `sound_random`; das `pokey_frame` des Next und der DMA stehen unter `ifdef NEXTBUILD`.
- `sound_pulses.asm`, `sound_handlers.asm`, `pokey_ring.asm`: POKEYs Samples auf einem anderen Prozessor: das Programm der General Sound (`src/tsconf/gs/gs_pokey.asm`, `-DGSBUILD`) und der Ton auf dem Covox (`sound_covox.asm`) binden beide `pokey_ring.asm` ein; kein `mul` (Additionen), und der Zeiger des 17-Bit-Zählers läuft auf der Karte bei $C0 um (seine 16K an $C000), sonst bei $0000.
- `display_objs.asm`, `render.asm`, `sprites.asm`, `load_rom.asm`, `unpack.asm`, `river_raid.asm`: jede Maschine hat ihre eigenen (hier in `src/tsconf/`, unten), mit den Namen des Next, wo sie dieselbe Arbeit tun; `ds_obj` schreibt den einen SFILE-Eintrag seines Slots (`spr_obj`) aus `obj_pic` (das des Next die beiden Sprites des Slots).
- `vars_shared.asm`, `macros.inc`, `tables.inc`, `checks.asm`, `lz_unpack.asm`, `lr_msg.asm`, `dh_tables.asm`, `game_frame.asm`, `pics.asm`, `vars_pics.asm`, `pl_sprites.asm`, `line_bank.asm`, `char_sets.asm`, `ds_obj.inc`, `pokey_make.asm`, `snd_sum.asm`, `pokey_ch.inc`: was Next und TS-Conf (manches auch der Pentagon) gleich gemacht haben, eine Datei je Sache, hier in irgendeiner Seite mit Platz ([../CODE.de.md](../CODE.de.md), *Der maschinenseitige Code, den die Ports teilen*).

Die gemeinsamen Routinen sind in [../CODE.de.md](../CODE.de.md) beschrieben; ihre Kosten hier stehen in der Tabelle oben.

## river_raid.asm: das Frame, der Start, der Interrupt, die Farben

Die oberste Datei: die Ports der Platine, Speicher, die Seiten, `include`s, das Frame, der
Interrupt, `apply`, die Paletten des Flusses, Variablen und Puffer.

| Routine | aufgerufen | was und wie | A / B |
|---|---|---|---|
| `start` | beim Laden | 14 MHz und der Cache (SYSCONFIG $06), Fenster 0 RAM (MEMCONFIG $0E), die Seiten, `screen_black`, `load_rom` (SPG-Builds), `init_tables`, `init_video`, die Bilder der Sprites (`obj_pics`, `pl_pics`, `panel_pics`, `deco_pics`), `gs_load`, dann das RAM des Atari in Fenster 0, `panel_init`, `ay_off`, `ay_tables`, der Startwert von RANDOM, IM 2 (Vektoren bei $FE00), `restart`. | einmal |
| `restart` | `start` | `tv_setup`, das Bild gelöscht (beide Hälften per DMA, abgewartet), der Frame-Interrupt bei `FRAME_LINE`, `deco_clear`, `start_attract`, das Panel ganz gezeichnet, fällt in `main_frame`. | einmal |
| `main_frame` | jedes Frame | Siehe *Das Frame*. | 630 / 630 |
| `wait_frame` | `main_frame` | HALT bis zum nächsten Frame-INT (`frame_flag` zuerst gelöscht: einer während der Arbeit kommt für `apply` zu spät; einer kurz vor dem HALT schickt es zum Test zurück, `irq.frame`): Leerlauf, keine Arbeit. | — |
| `irq` | der Interrupt | Das Ereignis bei `ev_ptr`: EV_T1X T1XOFFS (das X der Laufschrift); das des Frames (EV_END) `frame_flag`. Beim Frame-Ereignis setzt er auch die Register und Ereignisse von apply wieder (`river_regs`, `ap_pal`, `ev_go` aus `ap_list`): ein spätes Frame zeigt das letzte noch einmal. Jeder Ereignis-Datensatz enthält die VSINT-Zeile des nächsten. EV_T1X schreibt zuerst seinen Port (für die übernächste Zeile übernommen: bei 3,5 MHz gerade rechtzeitig), dann VSINT, EI vor den Pops. Bei 3,5 MHz (eine Zeile 224 Takte) geht nichts verloren oder kommt zu spät. Zwei pro Frame. | 800 / 800 |
| `vsint_set` | `irq`, `apply`, `restart` | VSINT = HL (9 Bit). | 140 / 140 |
| `apply` | nach `wait_frame` | GYOFFS = `show_scroll` und das X der Tile-Ebene 1 das des Panels (`river_regs`); `snd_out` (das Frame der Karte); `panel_frame` (das X der Laufschrift in `ev_panel`); die Farben der Granate und des Flugzeugs ins CRAM; `sfile_put`; PALSEL `PAL_RIVER` mit dem Rand und dem Wasser dieses Frames in seinen Einträgen 2 und 3 (und denen der Dekorationen, `DECO_PAL`), oder `PAL_BLACK`, solange das Bild nach einem Reset gelöscht wird (ab dessen zweitem Frame) oder die Farben aus sind (`show_bank` 0); der Interrupt auf das erste Ereignis von `ev_panel` gestellt (DI darum herum). | 1 000 / 1 000 |
| `sfile_put` | `apply` | Die Einträge des SFILE sind immer dieselben (`spr_list`, siehe *sprites.asm*); der DMA kopiert sie alle (DMACTRL $85, RAM ins SFILE, ein Burst; die CPU programmiert ihn nur). Solange der DMA belegt ist (das Löschen bei einem Reset), kopiert die CPU sie durch das FM-Fenster bei $E200. | 300 / 300 |
| `clear_layer2_page` | `main_frame` während `busy`, `restart` | Ein halbes Flussbild (256 Zeilen × 160 Byte, 4 Seiten) pro Frame per DMA-Füllung (DMACTRL $14, 80 Wörter × 256 Zeilen aus `dma_zero`); keines im ersten Frame des Resets (`l2_wait`); nichts, solange der DMA beschäftigt ist. Der Prozessor programmiert ihn nur (~150 Takte). | |
| `dma_wait` | `restart`, `init_video` | Bis der DMA frei ist (DMACTRL Bit 7). | |
| `init_tables` | `start` | Wie beim Next (`ov_exp2/4`, `edge_lo/hi`, `edge2_*`, `dh_init`). | einmal |
| `init_video` | `start` | Der Modus des Flusses (VPAGE 32, VCONFIG $81, PALSEL 0); die Tilemap (Seite 7: die Zeilen der Ebene 0 0–23 Tile 1 schwarz, 184 Tile 3 eine schwarze Linie über Grau, 185–223 Tile 2 grau, 224–239 schwarz, die Zeilen des Flusses keine) und die Punkte ihrer Tiles (Seite 8); T1YOFFS 6, T1XOFFS das des Panels; die 128K der Sprites per DMA gelöscht; TSCONFIG $E0 (Tile-Ebenen 0 und 1 und die Sprites an); das FM-Fenster dauerhaft an, CRAM und SFILE genullt; `bank_init`; die Farbe des Panzers; HSINT, nur der Frame-Interrupt (INTMASK 1). | einmal |
| `screen_black` | als Erstes in `start` | TSCONFIG 0, BORDER 0, das ganze 1K von CRAM und SFILE über das FM-Fenster genullt: schwarz, welchen Modus Wild Commander auch hinterlassen hat (sein ZX-Bildschirm in Seite 5 ist dort, wohin die Puffer des Starts gehen). | einmal |
| `tv_setup` | `restart` | Nur PAL: `init_line_tables`, die PAL-Spalten von RANDOM, `rnd_tables`. | |
| `test_ghost` | Test-Builds | TSGHOST von tscheck, wie beim Next. | |


## render.asm: eine Zeile ins Bild

| Routine | aufgerufen | was und wie | A / B |
|---|---|---|---|
| `render_line` | `line_done` | Zuerst `line_bank`. Farbtakte 20–179 der Zeile in die Bildzeile HL (0–511): Seite `VID_PAGE` + Zeile / 64 in Fenster 1, die Zeile bei $4000 + (Zeile & 63) × 256. Nach den Zahlen der Zeile (`eg_*`, `bg_*` bei `span_top`, wie `draw_line` sie schrieb, nach `rl_n` kopiert): die ganze Zeile im Wert des Ufers (der Eintrag seiner Farbe; auf einer blinkenden Zeile der des Rands), dann die Lücken des Wassers darüber, beides per Füllung des DMA (DMACTRL $04 aus `rl_word`, in Wörtern: ein Byte mehr auf jeder Seite liegt unter einem Rand); dann per CPU die Ränder (4 Punkte beiderseits jeder Wasserlücke) und das Innere einer kleinen Insel. Die Dekorationen sind Sprites. Ist der DMA belegt (das Löschen bei einem Reset, das SFILE), wartet es zuerst. Am Ende WORK_PAGE zurück. | 1 600 / 3 800 |
| `line_bank` | `render_line` | `lineBankColour` des C++-Ports, nur ausgerechnet, wenn es sich ändern kann: hinter der Straße einer Brücke (`road_row` $7F) nichts; auf der ersten Zeile danach (`road_row` $7E) einmal das neue Grün (`bank_colour`); auf einer Straßenzeile ihre Farbe aus der Tabelle bei $B4E5; vor der Straße (`road_row` negativ) `bank_colour`. Eine andere Farbe als die der Zeile davor (`rl_colour`): ihr Eintrag (1 oder 9–15, nach ihrem Platz in `bank_cols`) in beiden Nibbles nach `rl_sub`. `road_row` wird auf $FF gesetzt, wenn die Brücke platziert (`place_object`) oder zurückgesetzt wird (`restore_checkpoint`: $4A + Höhe − $5E), und in `scroll_objects` bis zur Höhe der Brücke eine Zeile weiter gezählt. | 50 / 90 |
| `bank_init` | `init_video` | Die Farben des Ufers, jede einmal: $D2, $D6, dann die der 20 Straßenzeilen (`bank_cols`, `bank_n`, höchstens 8); ihre CRAM-Einträge in Gruppe 0: 1, dann 9–15 (`cram_set`). | einmal |

## sprites.asm: die Sprites des Flusses

Die Sprites des TS-Conf haben keine Skalierung, also wird jedes Bild 16, 32 und 64 Punkte breit
gehalten (ein Atari-Pixel sind 2 Punkte; ein Player 8 Pixel bei Größe ×1, ×2, ×4). Ein Objekt
ist ein einzelnes Sprite bis 24 Zeilen (der Next macht zwei pro Slot). Paletten: Objekte 14 und
15 (`OBJ_PAL_A`, `OBJ_PAL_B`, die Zeilenfarben auf den Plätzen 1–15), Granate und Rakete 8,
Panzer 9, Flugzeug und Kugel 10, Dekorationen 13 (`DECO_PAL`: 1 schwarz, 2 der Rand, 3 das
Wasser). Die Einträge des SFILE (je 6 Byte: Y mit YS und ACT, X mit XS und den Spiegelbits, das
Tile und die Palette) sind immer dieselben, in `spr_list`: die Dekorationen (`spr_deco`, je
zwei, `DECO_MAX` 6), die Objekte nach Slot (`spr_obj`, von `ds_obj` geschrieben), das Flugzeug,
seine Kugel, der Panzer, die Rakete des Hubschraubers und die Granate (`spr_pl`), ein
End-Eintrag, dann Nadel und Logo des Panels (`spr_s1`); ein verborgener hat ACT aus. `apply`
kopiert sie alle.

| Routine | aufgerufen | was und wie | A / B |
|---|---|---|---|
| `build_sprites` | `main_frame` | `deco_frame`; die Einträge der Player aus, dann das Flugzeug, seine Kugel, der Panzer, die Rakete des Hubschraubers, die Granate (die Reihenfolge, in der `drawRiver` sie zeichnet) über `pl_pattern` + `pl_sprite`. Während eines Resets nichts: die Einträge bleiben, wie sie waren. | 900 / 1 000 |
| `obj_off` | `display` (an seinem Anfang) | ACT der Einträge der Objekte aus (`ds_obj` schaltet die gezeichneten ein). | 400 / 400 |
| `deco_add` | `dl_deco` (die erste Zeile einer Dekoration) | Die nächsten zwei Einträge (die der ältesten, wenn alle 6 belegt sind) werden die der neuen Dekoration: ihre Bilder aus `deco_pic` nach ihrer Breite (64 Punkte, dann der Rest; der zweite aus, wenn es keinen gibt), X aus ihrem Byte, Y der Platz ihrer obersten Zeile über der Zeile, abzüglich des Scrolls, den das letzte Frame zeigte. | ~20 |
| `deco_frame` | `build_sprites` | Das Y jeder Dekoration um die Zeilen weiter, die der Fluss seit dem letzten Frame gewandert ist (`deco_scroll`, 9 Bit: über dem Fluss liegen sie unter Tile-Ebene 0), beide Einträge; die älteste fällt weg, sobald sie ganz unter dem Fluss ist (Y ab 184). | 600 / 800 |
| `deco_clear` | `restart`, das Ende eines Resets | Keine Dekoration (mit dem Bild verschwunden). | |
| `pl_pattern`, `pl_sprite` | `build_sprites` | Das Bild des Frames aus seiner Tabelle ($FF: keines); ein 16 Punkte breites Sprite auf Zeile D (keines unter dem Fluss), Position E, Palette C. | ~100 pro Sprite |
| `cram_set` | der Start, `init_video` | CRAM-Eintrag A × 16 + B = Atari-Farbe E (`palette_lo`). | |

## sprite_pics.asm (INIT_PAGE, beim Start): die Bilder der Sprites

In den Bildspeicher von 512×512 Punkten (SGPAGE, 4 Bit pro Punkt, eine Zeile 256 Byte) über
Fenster 1; die Kacheln eines Bilds sind 8×8, nummeriert (Zeile / 8) × 64 + x / 8.

| Routine | aufgerufen | was und wie |
|---|---|---|
| `gfx_alloc` | `pic_set`, `pl_pics`, `panel_pics`, `deco_pics` | Ein Platz für ein Bild BC Punkte breit, A Zeilen (ein Vielfaches von 8): entlang der Zeilen, solange es passt, dann die nächsten Zeilen (`gfx_cx`, `gfx_cy`, `gfx_rh`). |
| `gfx_tile` | | Die Kachelnummer eines Punkts. |
| `gfx_row` | | Zeile C eines Bilds: die Punkte von Byte D (Bit 7 zuerst) in Farbe E in den drei Breiten (2, 4, 8 Punkte pro Bit), oder nur der ersten (B 1). |
| `obj_pics` | `start` | Wie `obj_pics` des Next: für die Typen 7–15 die Arten, die sie haben können (die eigene, die von `ROM_NEXT_KIND` unter $0C, die der Explosion), jede auch gespiegelt, Höhe + 1 Zeilen, wie die DLI sie zeichnet; jedes Bild einmal in den drei Breiten; der Wert eines Punkts der Platz der Farbe seiner Zeile in Palette 14 oder 15 (angelegt, wenn neu: `cram_set`); `obj_pic` (nach Art + 16 gespiegelt und Typ: das Bild, Bit 7 die Palette) für `ds_obj`. |
| `obj_lookup` | `obj_pics` | Ein schon gemachtes Bild, nach dem Formbyte seiner obersten Zeile ($B900 + E) und dem Farbbyte ($B700 + D): `obj_head` (nach dem Formbyte), dann seine Kette in `obj_e`. |
| `pic_set` | `obj_pics` | Die drei Kacheln von Bild `op_p` (bei gfx_x, + 16, + 48) und sein YS. |
| `pl_pics` | `start` | Die 10 Frames des Flugzeugs, die 8 des Panzers, die 7 der Granate (aus ihren Zeigertabellen im ROM, wie `prepare` sie kopiert), die Kugel und die Rakete des Hubschraubers: 16 Punkte breit, Farbe 1; ein Bild pro Adresse, $FF für ein leeres Frame. |
| `panel_pics` | `start` | Die Nadel (Missile 1: 2 Farbtakte, 10 Zeilen) und das Logo: Player 3 mit 64 Punkten (Daten $FC), Player 2 (Daten $FF) jede Zeile einen Takt weiter links (7 Zeilen in 32 Punkten). |
| `deco_pics` | `start` | Die Bilder der Dekorationen, einmal für jede gezeichnete Breite (3, 4, 5, 6, 8, 10 Byte): ihre Zeilen aus den Bitmaps des ROM, höchstens 64 Punkte pro Bild (10 Byte: 64 + 16); ein Punkt des Ufers keiner (darunter die Uferfarbe), einer des Hintergrunds 1 (schwarz), des Rands 2, des Wassers 3 (`DECO_PAL`); `deco_pic` nach der Breite. |

## panel_ts.asm: das Panel und die Laufschrift

Die Zeichen sind Tile-Ebene 1: jedes 8×8-Zeichen zwei Tiles (ein Atari-Pixel sind 2 Punkte),
einmal beim Start gezeichnet; das Spiel schreibt nur die Map, wie im Zeichenmodus des Atari:
der Code eines Zeichens, seine Farbbits (7–6) die Palette der Tiles (CRAM-Gruppen 4–7: PF0–PF3
des Panels, die der Laufschrift in Gruppe 4). Ihr Y ändert sich nie (T1YOFFS 6): die zweite und
dritte Zeile des Panels liegen im Raster der Tiles, für die erste Zeile (in ihren Tiles 4
Punkte tiefer) und die Laufschrift (1 tiefer) sind Tiles entsprechend tiefer gezeichnet, je
zwei Zeilen der Map. Ihr X ist ab dem oberen Rand des Frames das des Panels (8), ab der Zeile
der Laufschrift deren (EV_T1X). Darunter Tile-Ebene 0: das Grau auf den Zeilen 185–223, Schwarz
auf den anderen, das dort auch die Sprites des Flusses verdeckt (S0); Nadel und Logo sind
Sprites darüber (S1). Die Laufschrift ist ein Ring aus 32 Zeichen über die 512 Punkte der Map.

| Routine | aufgerufen | was und wie | A / B |
|---|---|---|---|
| `panel_init` | `start` | Die zwei Zeichensätze des Atari in sein RAM, wo das Spiel sie aufbaut (A0FB–A143: der der Laufschrift bei $0600, der des Panels bei $0800); die Farben (CRAM: die Gruppen 4–7 der Zeichen, die der Nadel, die Zeilen des Logos aus $B48D, Schwarz und Grau der Tiles); die Tiles der Zeichen (`pt_set`: die des Panels im Raster und 4 Punkte tiefer, die der Laufschrift 1 tiefer); alles zum Schreiben im ersten Frame vorgemerkt. | einmal |
| `panel_frame` | `apply` | Das X der Laufschrift (`pf_gx` = 16 TEXT_LO + 38 − 2 FINE_SCROLL, 9 Bit) für das Ereignis EV_T1X des Interrupts; die Nadel (Missile 1 bei Treibstoff / 8 + $5C) und die zwei Sprites des Logos in `spr_s1` (`.spr`). | 1 600 / 1 600 |
| `pf_colours` | `panel_frame` | Die Farben des Panels in diesem Frame (`panel_colours`, src/panel_colours.asm): CRAM-Gruppen 4-6, Farbe 1: PF0 $1E, PF1 $8E (das Grau des Panels $06 für die des Spielers, solange sie blinkt), PF2 $1E ($8E für den markierten Spieler 2). | |
| `pal_switch` | `main_frame` (C, V: `pal_toggle`) | pal_switch.asm, im Platz der Arbeitsseite vor der Schrift: die Palette `pal_sel` aus `pal_tables` (der Seite des Starts) per DMA nach `palette_lo` (RAM zu RAM, ein Burst von 256 Wörtern), dann die CRAM-Einträge, die beim Start daraus gesetzt wurden (`.list`: die des Panels, des Panzers; die Zeilen des Logos, die Objekte nach `op_bankc`, das Ufer nach `bank_cols`). | einmal |
| `panel_draw` | nach `apply` | In die Map (Seite 7 in Fenster 1): die Zeichen, die `panel_put` aufgelistet hat (`pf_dirty`, nach einer Kopie alle 60), über `panel_frame.char` (zwei Einträge pro Zeichen, für die erste Zeile zwei Reihen davon); die Laufschrift: wenn TEXT_LO um eins weiter ist, ihr Zeichen 24 weiter; wenn es gesprungen ist, alle 25 (`panel_frame.text`: Zeichen t in der Spalte t mod 32 des Rings). | 200 / 200 |
| `pt_set` | `panel_init` | 128 Tiles (die 64 Zeichen eines Satzes, jedes mit linker und rechter Hälfte) in die Seite der Tiles ab einer Tile-Zeile, die Zeilen der Glyphe um C verschoben (außerhalb 0–7 leer), ihre gesetzten Punkte in Farbe B. | einmal |

## sound.asm, sound_gs.asm, gs_load.asm und src/tsconf/gs/: der Ton auf einer General Sound

`pokey_frame` des Next (seine Samples, die Impulse, der 17-Bit-Zähler) läuft auf dem eigenen Z80
der Karte mit 12 MHz; der Hauptprozessor sendet einmal pro Frame POKEYs Register. Die reinen Töne spielen die AYs (`sound_ay.asm`), mit Karte oder ohne.

| Routine | aufgerufen | was und wie | A / B |
|---|---|---|---|
| `sound_driver` | `vbi` | Der Treiber des Originals (wie beim Next). | 840 / 1 000 |
| `snd_frame` | `main_frame`, nach `apply` und `panel_draw` | `ay_frame` (die Töne der AYs; eine Karte macht ihre Samples selbst); auf dem Covox (`cv_on`) `cvx_frame`. | |
| `snd_out` | `apply` | Mit Karte `gs_send`; sonst nichts. | |
| `ay_frame` | `snd_frame`, `cvx_frame` | `src/ay_tones.asm` ([../CODE.de.md](../CODE.de.md)): POKEYs Kanal 1 das A des zweiten Chips, 2 sein B, 3 das B des ersten, 4 sein C; sofort ausgegeben (`ay_done`: `ay_out`). | 600 / 800 |
| `ay_out` | `ay_frame` | `sound_ay.asm`: die 14 Register, die die vier Kanäle benutzen, aus `ay_regs`: des zweiten Chips 0–3, 7–9, des ersten 2–5, 7, 9, 10 (der erste bleibt ausgewählt). | 1 300 / 1 300 |
| `gs_send` | `snd_out` | Kommando `GS_FRAME` ($A5) an Port $BB, dann AUDF1–4 und AUDC1–4 an $B3, jedes, sobald die Karte das vorige gelesen hat (`gs_wait_c`: Bit 0 von $BB gelöscht; `gs_wait_d`: Bit 7). Eine Zeitüberschreitung (~0,2 s): Die Karte wird fallen gelassen (`gs_on` 0), ab dann kein Ton. Die meiste Zeit ist Warten auf die Karte. | 2 400 / 2 400 |
| `gs_load` | `start` (INIT_PAGE) | Kommando $F0 (der Status der Firmware): keine Antwort, keine Karte; `GS_READY` ($5A) das Programm ist von einem früheren Lauf da, damit weiter. Sonst über die Firmware: #12 Seite 2 bei $8000, #18 die Adresse, #19/#1B die Bytes des Programms (`gs_prog`: `build/gs_pokey.bin` per incbin), #13 ein Sprung nach `GS_ORG` ($8400), dann auf `GS_READY` warten (das Programm macht zuerst seine Tabellen). `gs_on` = 1. | einmal |

Das Programm der Karte, `src/tsconf/gs/gs_pokey.asm` (getrennt nach `build/gs_pokey.bin` gebaut; sein POKEY-Teil ist `src/pokey_ring.asm`, den auf dem Covox auch die Haupt-CPU ausführt):

| Routine | was und wie |
|---|---|
| `gs_start` | IM 2 (alle Vektoren auf `INT_AT` $4141, der Handler dorthin kopiert), die Variablen gelöscht, $6000–$63FF jedes Byte sein eigener Wert (ein Lesezugriff bei $6000 + 256 (n − 1) + v übernimmt v in DAC n), alle vier Lautstärken auf 63; `poly_make`, `tables_make`, der Ring still, `GS_READY` hinaus. |
| `main` | Wartet auf ein Kommando: $F4 (`GS_RESET`) DI, IM 1, JP 0 (wieder die Firmware); $F0 (`GS_STATE`) `GS_READY` zurück; jedes andere die 8 Datenbytes in `pokey_audf`/`pokey_audc`, dann `pokey_frame`. |
| `gs_int` | Der INT der Karte, 37 500 pro Sekunde: Ein DDA (`DDA_STEP` 108 von 256) nimmt 15 820 Mal pro Sekunde ein Sample aus dem Ring und latcht es in alle vier DACs (`ld a,(hl)` aus $6000, $6100, $6200, $6300 + Pegel): 1 und 2 links, 3 und 4 rechts, jede Seite die Summe ihrer zwei. Wie `line_int` des Covox: der Bruchteil des DDA (`.f`) und die Stelle im Ring (`.p`, `SND_RP` = `gs_int.p` + 1) sind die Operanden seiner LDs, nur AF und HL; einmal in 256 Samples (`.page`) die nächste Seite des Rings und die Frist (`LEASE_PAGES` über die letzten Register hinaus, dann sein `jr` abgeschaltet: Stille). |
| `poly_make` | Die Bits des 17-Bit-Zählers von POKEY in $C000–$FFFF (16K), aus der Rekursion q(k) = q(k−9) ^ q(k−11) ^ q(k−12) ^ q(k−17) und ihren Startwerten; der Next macht sie genauso (`poly_make`). |
| `tables_make` | `snd_tables`, `snd_mod15/31`, `g4_tab` (wie `sound_init7` des Next). |
| `pokey_frame`, `snd_fill`, `snd_sum` | Die des Next, ohne den AY und den zxnDMA, mit 4 je Lautstärkestufe statt 8 (bis 60 × 4 = 240: bei 8 liefen vier Kanäle über 255, wenn Explosionen zusammenkamen, ein Zischen), die zwei DACs je Seite machen es gleich laut; die reinen Töne immer ausgelassen (die AYs des ZX spielen sie). Außerdem: die Samples vor der Stelle des INT (`SND_RP`) bis `SND_LEAD` (640, 2 Bilder), höchstens `SND_CAP`. Mit `SND_SKIP` (der Covox: 480) macht ein Bild, das mehr will (ein verspätetes), `SND_FRAME` (320), davor den letzten Pegel; mit `SND_DMA` (der Covox) sind die Füllungen `snd_dma_fill` des Einbindenden (`fill_ring`), ohne darauf zu warten: derweil läuft `SND_WHILE` (die Töne der AYs), dann `dma_wait`; die Samples pro Bild eine gerade Zahl; auf der Karte beide 0. |
| `src/sound_pulses.asm`, `src/sound_handlers.asm` | Die des Next, über `pokey_ring.asm`: der Zeiger des 17-Bit-Zählers läuft hier bei $C0 um (seine 16K an $C000, `GSBUILD`), und kein `mul`. |

Ihr Speicher: $4000 die Vektoren, $4141 der Handler, ab $4200 die Variablen, `snd_tables` bei
$4300, `snd_mod15/31` bei $4400/$4500, `g4_tab` endet bei $4800, der Stack unter $6000; Seite 2
bei $8000: der Ring $8000–$83FF, das Programm ab $8400; $C000 die Bits des 17-Bit-Zählers.

## sound_covox.asm: der Ton auf dem Covox, ohne Karte

Die Arbeit der General Sound, von der Haupt-CPU getan, wenn der Start keine Karte findet: `pokey_frame` (`src/pokey_ring.asm`) einmal pro Bild in einen Ring, den der Zeilen-INT spielt.

| Routine | aufgerufen | was und wie |
|---|---|---|
| `covox_init` | `start`, wenn `gs_load` keine Karte fand | Seite 4 an $0000: `poly_make` (die 16K des 17-Bit-Zählers), `tables_make` (`snd_tables`, `snd_mod15/31`, `g4_tab` in Seite 5); der Ring ($F800–$FBFF) und die Kanäle still; `snd_w` und die Stelle des INT an den Anfang des Rings; `cv_on` 1. |
| `div_make` | `covox_init` | Die Quotienten D / P von `pk_channel` für jeden Dividenden 0–1919 (höchstens 4 × `SND_SKIP` Samples, weniger dem Takt des ersten Pulses, 0–255) und jede Periode 6–255 (AUDF 5–254): Seite 48 + P / 8 (`DIV_PAGE`) über Fenster 1, $4000 + (P & 7) × $800 + D das niedrige Byte des Quotienten (sein Bit 8: das hohe Byte von D nicht unter P, beim Lesen ermittelt). Mit PUSH von oben nach unten geschrieben, die INTs aus: jedes Quotienten Lauf von P Bytes, zwei pro PUSH (~0,34 s bei 14 MHz). | |
| `line_int` | der Zeilen-INT (Vektor $FD), jede Zeile | Das Sample des Rings an Port $FB (`ld a,(nn)`: sein Operand `SND_RP`); ein DDA (`DDA_STEP` 253 von 256) rückt die Stelle mit seinem Übertrag weiter (`adc a,0`, ohne Sprung): das Low-Byte des Operanden, das High-Byte einmal in 256, im Ring von 1K mit `and $FB`. ~145 Takte, 320 pro Bild. |
| `cvx_frame` | `snd_frame` (mit `cv_on`) | Bei 3,5 MHz (`cpu_spd` 0) `ay_frame35`, beim ersten Mal der Zeilen-INT aus (INTMASK 1, `cv_live` 0); zurück davon zuerst `ay_leave35`, `cvx_start`. Sonst Seite 4 bei $0000, `pokey_frame` (die Samples ab `snd_w`, bis `SND_LEAD` (640) vor dem INT; die Töne ausgelassen), die Seite des Atari zurück. |
| `ay_frame35`, `ay_leave35` | `cvx_frame` | Bei 3,5 MHz der Ton des Pentagon auf dem ersten AY (`src/ay_one.asm`, `src/sound_ay_noise.asm` im Modul `pn`: [../CODE.de.md](../CODE.de.md)): beim Hinein `ay_off`, die Periode des Rauschens 31, `pn.ay_resend`; dann `pn.ay_frame`. Beim Hinaus `ay_off`. |
| `cvx_start` | `restart`, `cvx_frame` | Gleich nach einem Bild-INT: Ring, `snd_w`, `SND_RP` und DDA von vorn, `cv_live` 1, INTMASK 3 (auch der Zeilen-INT): Die Samples stehen zu den Bildern gleich, wie lange der Start auch dauerte. | |
| `snd_dma_fill` | `pokey_frame` (sein `fill_ring`, `SND_DMA`) | DE Bytes mit A ab HL (gerade) im Ring per Fill des DMA (Modus $04, sein Wort `cv_word`): in einem Burst, in zweien über das Ende des Rings (höchstens 256 Wörter: `SND_SKIP` hält ein Bild darunter); wartet vorher auf den DMA, nicht danach: `pokey_frame` macht derweil die Töne der AYs (`SND_WHILE`) und wartet dann. Der Abschnitt jedes Bildes genullt: ~17 000 Takte pro Bild weniger als die Schleife von `snd_fill` (~49 pro Byte). |

`restart` setzt INTMASK 1 (der Bild-INT); mit `cv_on` nach dem nächsten Bild-INT (`wait_frame`) `cvx_start`; die Vektortabelle hat `line_int` immer an $FD. CAPS + 3 in `read_input` geht auch auf dem Covox durch 14, 7 und 3,5 MHz: bei 3,5 nähme der Zeilen-INT allein ~60% des Bildes, also schaltet `cvx_frame` ihn dort ab und spielt stattdessen den ganzen Ton auf dem ersten AY. Speicher: Seite 4 der 17-Bit-Zähler (an $0000 nur während `pokey_frame`), Seite 5 die Tabellen (`g4_tab` endet an $6200, `snd_tables`, `snd_mod15/31` nach `rnd_tab`), Seite 6 der Ring an $F800 mit dem Stack darüber (mindestens 400 Bytes, per assert geprüft). Geprüft vom Lauf von `make check` ohne Karte (`TSGS=0`).

## load_rom.asm (INIT_PAGE, SPG-Builds): die Cartridge von der SD-Karte

Wild Commander startet die .spg ohne Ordner und ohne DOS, also liest das Programm die Karte selbst
über den Z-Controller (Port $77 Bit 1 sein /CS, Port $57 ein Byte in jede Richtung). Der
Sektorpuffer ist SPANS (nach dem Start frei).

| Routine | was und wie |
|---|---|
| `load_rom` | `sd_init`, die erste Partition des MBR (oder die Karte selbst ohne Partitionstabelle: `lr_bpb`), die Werte des FAT-Volumes, `lr_search` ab der Wurzel; die Cluster der Datei nach $A000 gelesen (8192 Byte). Ohne sie `lr_fail`: `lr_msg` (eine Meldung auf einem ZX-Bildschirm in Seite 5, in Schrift und Farben des Atari) bis zu einem Tastendruck, dann erneut `load_rom`. |
| `sd_init`, `sd_cmd`, `sd_read` | SPI-Modus (CMD0, CMD8, CMD55 + ACMD41, CMD58: SDHC-Blockadressen, sonst CMD16 512 und Byteadressen, `lr_hc`), ein Sektor von 512 Byte. |
| `lr_bpb` | Ein Bootsektor: FAT16 oder FAT32, Sektoren pro Cluster, die Adressen von FAT, Wurzel und Daten. |
| `lr_search`, `lr_get`, `lr_advance`, `lr_rewind` | Die Einträge eines Ordners der Reihe nach (die feste Wurzel von FAT16 oder eine Clusterkette); zuerst die Dateien, dann die Ordner, in die Tiefe, 8 tief (`lr_save`/`lr_restore` legen den Durchlauf beiseite). |
| `lr_lfn`, `lr_name`, `lr_upper` | Der lange Name aus seinen LFN-Einträgen (je 13 Zeichen), mit RIVER_RAID.ROM in beliebiger Schreibung verglichen; sonst der Kurzname RIVER_~1.ROM. |
| `lr_next`, `lr_clus_lba` | Die Clusterkette aus der FAT (16 oder 32 Bit); der erste Sektor eines Clusters. |

## Includes und Werkzeuge

- `palette_ts.inc`: Atari-Farbe → CRAM-Wort (5 Bit pro Komponente, Stufen 0–24), die PAL-Farben des C++-Ports (`make palette`: `tools/mkpalette_ts`).
- `src/vars.inc`, `src/font.inc`, `src/random.inc`: gemeinsam.
- `src/poly.inc`: POKEYs 4- und 5-Bit-Folgen (`src/next/tools/mkpoly`).
- `src/tsconf/tools/mkspg.py`: die SPG-1.0-Datei aus zwei Blöcken: Seite 3 (`spg_page3.bin`, der Code der INIT_PAGE) und Seite 4 (`spg_page4.bin` ohne die Nullen am Ende: `unpack.asm` und $7C00–$FFFF der Seiten 5, 2, 6, gepackt von `lz_pack.lua`, dem des Next); der Header blendet Seite 4 bei $C000 ein und startet dort bei `unpack`, das Seite 4 auch bei $0000 einblendet, in die Fenster 1–3 entpackt und nach `start` springt.
- `src/tsconf/tools/tscheck.cpp`: der TSConf-Kern von Xpeccy+ (und seine General Sound) neben dem C++-Port, jedes Frame. `TSGS=0`: keine Karte, die Samples des Covox aus dem Ring im Hauptspeicher.

## Was man wissen sollte, bevor man Code ändert

- **Der gemeinsame Code**: eine Änderung am Spiel (Logik, Generator, Anzeige, Kollisionen) kommt zuerst in den C++-Port, dann nach `src/`, und beide Ports werden geprüft; was nur TS-Conf braucht, kommt dort unter `ifndef NEXTBUILD` oder nach `src/tsconf/`. Eine Änderung daran, wie TS-Conf es zeigt, bleibt hier.
- **Fenster 1** ist WORK_PAGE, außer während `render_line`, `panel_draw` oder der Start dort eine andere Seite mappen; jede stellt WORK_PAGE zurück (die Puffer liegen dort).
- **Das FM-Fenster** bei $E000 ist die ganze Zeit an: Schreibzugriffe auf $E000–$E3FF gehen in CRAM und SFILE (und ins RAM darunter, so liest `apply` sie zurück); nie etwas anderes dorthin legen.
- **Die Liste des Interrupts** ist eine (`ev_panel`): `apply` schreibt das X der Laufschrift hinein und stellt sie unter DI; ihre Interrupts kommen danach, im gezeigten Frame.
- **Register, die am Zeilenende übernommen werden** (GYOFFS, T1XOFFS): im Interrupt der Zeile
  davor setzen; der Interrupt kommt bei HSINT 208 (der rechte Rand), so ist bei 3,5–14 MHz
  Zeit.
- **Den DMA** teilen sich das Löschen des Bilds (`clear_layer2_page`), die Kopie des SFILE
  (`sfile_put`, per CPU, solange der DMA belegt ist) und die Füllungen einer neuen Zeile
  (`render_line`, das auf ihn wartet).
- **Die Prüfungen**: `make check` (3 000 Frames; `FRAMES=`), und mit einem Bot, `-stress`, TSBRIDGE, TSSPEED=1 (7 MHz) oder 0 (3,5: auch `cpu_spd`), TSGS=neo oder 0, wie in [README.de.md](README.de.md). Nach jeder Änderung: der Zustand, die Uferfarbe pro Zeile, die Register der General Sound und das Bild der Maschine jedes Frames Pixel für Pixel.
- **Messen**: `TSHISTALL=Datei` (die Zeit jedes Befehls über den Lauf, Start, Interrupts und
  Warten eingeschlossen), dann `python3 src/next/tools/prof.py build/test.sym Datei 60`; Mittel und
  Maximum der Arbeit stehen in den letzten Zeilen von tscheck. `TSMSHOT=k` schreibt jedes Frame der Maschine ab Frame k (32 davon: auch das zweite eines späten Frames); `TSBORDER=1`
  schaltet T ein; `TSSHOT=k` mit `TSFULL=1` schreibt die Frames k.. mit dem Rand (das letzte
  Bild des Laufs zeigt nur eine Farbe am Rand: er hält bei `apply_done`). `TSTIME=N` gibt die
  Arbeit der Frames N−2..N+2 aus. `TSVOL=1`: die Summen der POKEY-Lautstärken pro Frame und der
  höchste Pegel der Karte (er muss höchstens 255 bleiben). `TSHISTMIN=n` mit `TSHISTALL`: nur
  die Frames mit n Takten Arbeit oder mehr (die schweren; ihre Zahl wird ausgegeben).
  `TSHISTN=Datei` (mit `TSHISTALL`): wie oft jeder Befehl lief. `TSPAGES=1`: die
  Schreibzugriffe auf PAGE0–3 pro Frame und woher. `TSTRACE=n`: Takt und PC jedes Befehls über die Bilder n − 1 und n und die Übertragungen des DMA darin (`D Anfang Dauer ctrl src dst len num`), die Enden des Bildes (`E`), nach `TSTRACEOUT` (Standard /tmp/tstrace.txt): die Zeitachse eines Bildes, der DMA neben der CPU.
