# The ZX Spectrum Next port's assembly source, file by file

English | [Русский](CODE.ru.md) | [Українська](CODE.uk.md) | [Deutsch](CODE.de.md) | [Polski](CODE.pl.md) | [Italiano](CODE.it.md) | [Español](CODE.es.md) | [中文](CODE.zh.md) | [日本語](CODE.ja.md)

For Z80 programmers: the ZX Spectrum Next's own code, in `src/next/` (the memory, the frame, the start, Layer 2, the sprites and the Copper, the panel's set-up, the AY and the DAC, loading the cartridge), and the numbers measured on the Next for all of it. The code both ports share is in [../CODE.md](../CODE.md), TS-Conf's own in [../tsconf/CODE.md](../tsconf/CODE.md). The Next's own hardware as this code uses it: Z80N instructions (`nextreg`, `mul`), 8K slots, Layer 2 stored by columns, the Copper, the tilemap, sprites with scale, the zxnDMA and DAC, three AYs, 50 and 60 Hz.

## The numbers

Times are the Next core's ticks at 28 MHz, per frame, averaged, from nxcheck's histogram
(`NXHISTALL=file`, then `python3 src/next/tools/prof.py build/test.sym file 60`, divided by the
frames), on the check's build (the game's code: there is no screen memory in either). Two
runs:

- **A**: PAL, bot 1, 3 000 frames from the start (the usual early game): ~65 100 a frame on average, ~159 200 at most;
- **B**: `-stress` from bridge 80, PAL, 6 000 frames (`NXBRIDGE=80 NXGHOST=1 NXGAME=1`: all slots taken, full speed, always firing): ~97 200 on average, ~158 800 at most (NTSC ~93 900 / ~157 000; at 14 MHz PAL ~79 800 / ~141 500 of ~283 500, NTSC ~77 100 / ~139 900 of ~240 000, none late).

A frame has ~567 000 ticks on PAL and ~481 000 on NTSC (half that at 14 MHz). A frame's work is from the start of `apply` (after `wait_frame`) to `frame_done`: all but the wait. `apply` (and so `panel_frame`) is ~13 900 of it (`NXHISTAPPLY`), half of it the sprites' list (315 bytes); the histogram below starts after it. A routine's time is its own instructions only: the routines it calls are counted under their own names.

By part (A / B):

| part | A | B |
|---|---|---|
| the display: objects' placement and collisions (`display_simple`, `display_objs`, `display_hits`) | 16 000 | 32 000 |
| sound (`pokey_frame`, `snd_*`, `pk_*`, `ay_*`, `sound_driver`) | 21 000 | 31 500 |
| new river lines (`river_gen`, `render_line`, `rl_row`) | 7 700 | 17 700 |
| sprites and the Copper's list (`build_sprites`, `deco_frame`, `pl_*`, `build_copper`) | 2 900 | 3 300 |
| the game logic and the rest (`prepare`, `main_loop`, `move_objects`, `random_step`, the panel's printing, …) | 10 200 | 10 700 |

The most expensive routines (A / B):

| routine | A | B | file |
|---|---|---|---|
| `pk_noise` | 3 900 | 10 800 | sound_pulses |
| `rl_row` | 4 800 | 10 600 | render |
| `display` (own code) | 4 200 | 8 100 | display_simple |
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
| `pk_g4` | 0 | 1 200 (~11 000 in a frame when the missile sounds) | sound_pulses |
| `render_line` (own code) | 700 | 1 600 | render |
| `dh_sprites` | 1 000 | 1 000 | display_hits |
| `build_sprites` | 900 | 1 000 | sprites |
| `obj_off` | 900 | 900 | sprites |
| `dh_obj` | 300 | 800 | display_hits |
| `ay_frame` + `ay_c1`–`ay_c4` | 600 | 600 | ay_tones |
| `deco_frame` | 400 | 400 | sprites |

A heavy frame of B (~165 000, before the latest display and object work): the sound ~43 000 (the noise and the missile on the DAC: `pk_noise` ~10 600, `pk_g4` ~11 400), the river's new lines ~35 000 (`rl_cols` ~25 600), the placement and edge tests (`display`, `ds_obj`, `ds_edge_test`) ~36 000, the collisions (`dh_pf`, `dh_pair`, `dh_bits`, `dh_obj`) ~14 000. That was when `rl_cols` filled the whole row with the bank's colour and then the water over it; now the row is written in one pass (`rl_row`), ~10 600 in B on average (was ~28 000).

(`prof.py` takes a routine's name from the nearest global label below the address, so a
data label right in front of code can take its time; the symbols of page 12 at $6000-$7FFF
stand for `panel_init` in page 7 at the same addresses, which runs once at the start.)

## Memory while the code runs

8K slots ($0000, $2000, … $E000) and the pages in them:

| slot | address | normally | remapped by |
|---|---|---|---|
| 0–1 | $0000–$3FFF | 30–31: the Atari's RAM at the original's addresses | `pokey_frame`: 14–15, POKEY's 17-bit counter (`poly_make`), while it makes samples |
| 2 | $4000–$5FFF | varies: there is no fixed page | `render_line`: 18–27 (Layer 2, one page per 32 columns); `panel_frame`: 11 (the tilemap's map); `panel_init`: 10, 11; `pokey_frame` and what it calls: 13 (`SOUND_PAGE`, the sound's code; `sound_init` too, for `ay_quiet`) |
| 3 | $6000–$7FFF | 12: buffers (`sprite_list`: `spr_deco`, `spr_obj`, `spr_pl`; `copper_list`, `ov_exp2`/`ov_exp4` (a byte's dots widened, `dh_obj`), the edge's gaps `eg_*` (`ds_edge_test`), the DAC's ring at $7C00); `dh_pf` at $7A00 (`P12_CODE`, copied from page 7 at the start: no room in page 6) | only at the start: 7 (`panel_init`, `sound_init7`, `load_rom`). **Never while the sound plays**: the DMA reads the ring through this slot |
| 4 | $8000–$9FFF | 4: code | — |
| 5 | $A000–$BFFF | 5: the cartridge, read from River_Raid.rom | — |
| 6 | $C000–$DFFF | 6: code; $DE00–$DFFF the row's slots by clock (`rl_slo`, render.asm) | — |
| 7 | $E000–$FFFF | 1: variables, tables (the bank's gaps `bg_*` among them), the stack (from $0000 down to above $FF00) | — |

Page 4 ends at ~$9A2C (of $A000), page 6 at ~$DAF4 (of $DE00), page 7 at ~$6DF5 (the build
prints these): the DLI's schedule, screen memory and the sprites' cache gone left room. Moving code between pages is how room was
found before (`display_objs.asm` sat in the gap before the palette's alignment in page 4, now at its end).

Interrupts are off all the time (`di` at start): the frame is paced by polling the raster
line (`wait_frame`), the sound by the DMA, the panel's colours and rows by the Copper.

## The frame

`main_frame` (river_raid.asm), every frame:

1. Snapshots what this frame's picture shows (`scroll`, the edge and water colours, the player), `read_input`, CAPS + 1 (`restart` in the other standard).
2. Normally: `prepare` → `display` → `build_sprites` → `main_loop` → `vbi`. During a reset (`busy`, the frames in which the original clears memory: 13 NTSC, 8 PAL): `display` → `build_sprites` → `clear_layer2_page` → (`finish_reset` in the last) → `vbi`.
3. `wait_frame`: polls the active video line (NR $1E/$1F) until `wait_line` (208 NTSC, 220 PAL), below the scrolling line, where nothing on screen changes.
4. `apply`: everything built goes live at once (Layer 2's scroll and colours, the sprites' attributes, the panel's tiles, the Copper's list).
5. `pokey_frame` (page 13 at $4000), right after `apply` (as TS-Conf's): the samples of the frame now shown into the DAC's ring and its tones to the AY (at 3.5 MHz all the sound on the first AY instead).

With T on (`tm_show`), each of these parts sets the border's colour first (`TM_COLOUR`: it calls `tm_colour` only while T is on; off, ~30 ticks a part): orange `apply`, grey `prepare` (and `clear_layer2_page` during a reset), red `display`, yellow `build_sprites`, blue `main_loop`, magenta `push_line` (a new river line, inside `main_loop`), white `vbi`, cyan `pokey_frame`, black the time left. `push_line` sets magenta and back to blue.

Order matters: `display` uses the state the previous frame's `main_loop` left (as the
Atari's DLI shows the previous frame's state), and `build_sprites` uses what `display` left.

---

## river_raid.asm: the frame, the start, memory

The top file: memory layout, `include`s, page assembly (`mmu`/`org`), variables of page 1
and buffers of page 12, test-build hooks.

| routine | called | what and how |
|---|---|---|
| `start` | at load | `load_rom` (not in test builds), seeds RANDOM from R, 28 MHz, maps pages, `init_tables`, `init_video`, `panel_init` (page 7 mapped), then `restart`. |
| `restart` | `start`; CAPS + 1 | The machine "switched on" in `tv_pal`'s standard: `tv_setup`, Layer 2 cleared (all 10 pages at once), `sound_init`, `start_attract`, falls into `main_frame`. |
| `main_frame` | every frame | See *The frame*. ~340 ticks of its own. |
| `wait_frame` | `main_frame` | Busy-waits on NR $1F against `wait_line`. Its time is idle time, not work. |
| `unpack` | the NEX loader (bank 9 at $C000) | First: pages 4–7, 12–13 mapped at $0000–$BFFF and unpacked there from `packed` (bit flags in B, lengths Elias gamma, offsets of one or two bytes, until $C000), interrupts off meanwhile; the loader's map back (ROM, bank 5, pages 4, 5); `entry`. `start` then maps pages 0 and 1 at $C000. ~322 000 instructions; `nxcheck -nex` runs it on the core against the pages. |
| `init_tables` | `start` | Once: the collisions' descriptors (`dh_init`), the widened bytes (`ov_exp2`, `ov_exp4`), the sprites' list with nothing shown (`obj_off`, `deco_clear`, the players hidden), an empty Copper list. |
| `tv_setup` | `restart` | The standard's settings: NR $05 50/60 Hz, `wait_line`, the random map, the Copper's panel part (`copper_panel_ntsc`/`_pal` copied, the grey patched into it, `COPPER_GREY`), the tilemap's first Y scroll, clip windows (Layer 2 down to the panel's last grey line, sprites, tilemap). |
| `init_video` | `start` | Black border, no ULA, global transparency $E3, Layer 2 320×256×8 at bank 9, layer order (tilemap over sprites over Layer 2), the palettes: Layer 2's 4 entries, the sprites' 128–255 = the Atari's colours, NR $15 with the sprites' clip in over-border mode. |
| `test_ghost` | test builds, after `display` when `test_ghost_on` | nxcheck's NXGHOST: the plane's collisions and the fuel set so that it cannot crash. |

Also: the
`palette` (Atari colour → Next colour, 256 bytes) and `random_columns`, the `TEST`
variables (`start_bridges_hi`, `snd_passed`, `test_ghost_on`).

## render.asm: a line into Layer 2

| routine | called | what and how | A / B |
|---|---|---|---|
| `render_line` | `line_done` | `line_bank` first. Colour clocks 20–179 (`WINDOW_FIRST`) of the line into Layer 2's row A, from its numbers, in one pass (`rl_row`): where each run starts, its clock's slot made `ld a,r` for its colour (B the bank's: its entry, `rl_sub`, the edge's on a flashing line, `bg_s2` = 224; C the edge's, 2; D the water's, 3; E the bank's after the first gap, a small island's the edge's), the address from `rl_slo` by clock (before the row: its first; past it: its end); the slots are nops again after it (their addresses on the stack). The runs: the bank to 4 clocks before the first water gap, the edge 4 clocks, the water, the edge 4 clocks; with a second gap the same again, the island between; the bank to the row's end. The decorations are sprites (sprites.asm). In page 6. | 700 / 1 600 |
| `rl_row` | `render_line` | The whole row, colour A: per 8K page of Layer 2 (`nextreg $52`, `ld h,$40`) 16 clocks, each a slot (`nop`, or `ld a,r`) and its 2 columns down (`ld (hl),a`, `inc h` twice: Layer 2 is stored by columns, byte x·256 + y). 26 ticks a clock. | 4 800 / 10 600 |
| `line_bank` | `render_line` | As TS-Conf's (tsconf/CODE.md): the C++ port's `lineBankColour`, worked out only when it can change, by a bridge (`road_row`, kept by `place_object`, `restore_checkpoint` and `scroll_objects`); a new colour sets `rl_sub`, its entry: 1, then 4–10. In bank_colours.asm (page 6). | 50 (past a bridge: 30) |
| `bank_init` | `start` (page 7, after `panel_init`) | The bank's colours, each once: $D2, $D6, the 20 road rows' (`bank_cols`, `bank_n`, at most 8), Layer 2's entries 1, then 4–10 (`bank_set`). | once |
| `bank_set` | `bank_init`, `apply` | Layer 2's bank entries: their colours (E = 1) or black (E = 0, the colours off: `apply` when `show_bank` changes, `ap_bank_on`). | |

## display_objs.asm

| routine | called | what and how | A / B |
|---|---|---|---|
| `ds_obj` | `display`, per object with rows | The object's two sprites, written whole into its slot's place (`spr_obj` + 10 × slot): its picture from `obj_pic` (by kind, type and mirroring: page + mirrored, kind × 16 + type; none: `ob_miss`, test builds, not drawn), X = 2·(x − 52) with the bank and X's bit 8, the scale (double or quadruple width), the first 16 rows from its first line, the next 16 (pattern + 1) when the type is taller than 16 rows, else hidden (byte 3 = $40); a sprite whose first row is below the river hidden. An object whose first line is at or above line 28 (above the river's top) is moved up by k = start − y rows, so its sprites are its whole shape and the sprites' clip window cuts it. At the end of page 4. | 3 200 / 7 300 |

## sprites.asm: sprites, the Copper, `apply`, the panel

| routine | called | what and how | A / B |
|---|---|---|---|
| `build_sprites` | `main_frame` | Not during a reset (the sprites as the last frame left them). `deco_frame`; the players hidden, then the plane, its bullet, the tank, the helicopter's missile, the shell (in the order `drawRiver` draws them, the last on top): each its frame's pattern made at the start (`pl_plane`, `pl_tank`, `pl_shell`, `pl_bullet`, `pl_missile`) at its position into its own entry (`spr_pl` + 5 k), `pl_sprite`; `build_copper`. | 900 / 1 000 |
| `pl_sprite` | `build_sprites` | Pattern A ($FF: none) at line D (none below the river), position E, palette offset C: the 5 attribute bytes at HL (X = 2·(x − 52), 9 bits; Y; the offset; the pattern; 4-bit, the half pattern). | ~100 a sprite |
| `obj_off` | `display` (at its start), `init_tables` | The objects' sprites none shown (byte 3 = $40 in each of the 2 × 11; `ds_obj` puts in those drawn). | 900 / 900 |
| `deco_add` | `dl_deco` (a decoration's first row) | The next decoration's 6 sprites, in turn (`deco_next`, `DECO_MAX` = 6): its top row in Layer 2 (scroll + RIVER_TOP − rows, `deco_row`), the anchor (X = 8 × its byte − 40, 9 bits; palette bank `DECO_BANK` 7; its first pattern; anchor of a composite, double width) and 5 relative to it (32 dots across, 16 rows down: X, Y offsets; their patterns from `deco_pic` by the width, none: hidden); then `deco_frame` for its Y. HL and BC kept. | |
| `deco_frame` | `build_sprites`, `deco_add` | Per shown decoration (`DECO_Y`, unrolled): the anchor's Y = its top row − `show_scroll`; past the river's end (Y ≥ 200) the anchor hidden (all six with it); its second row below the river hidden (no sprite's lines reach past `OBJ_LAST`, where the sprites' clip window becomes the panel's). | 400 / 400 |
| `deco_clear` | `init_tables`, `finish_reset` | No decoration: all 36 sprites hidden, `deco_next` 0. | |
| `build_copper` | `build_sprites` | Only when the standard changed (`cp_built` 0, `tv_setup`) or the colours went off or on (`colour_bank` 0 or not, against `cp_bank_on`): the bank's entries restored after the panel's grey (`CP_RESTORE`: their colours, black while the colours are off), then `copper_start` and the panel's part (`copper_panel`) into the list, the end WAIT. `cp_full` = 1. In bank_colours.asm. | 100 / 100 |
| `apply` | after `wait_frame` | Layer 2's scroll (NR $17), the sprites' list from sprite 0 whole (port $57: 315 bytes, two OTIRs), the decorations' edge and water colours (sprite palette bank 7: black while the river's rows are hidden), the colours of the shell, the tank and the plane (sprite palette), Layer 2's colours 0, 2, 3, its clip window (while Layer 2 is cleared after a reset, from its second frame: only the panel's rows, `l2_hidden`; `l2_clip_y2` the window's last row from `tv_setup`), `panel_frame`, the Copper: stopped, the whole list sent if `cp_full`, else only the scrolling line's X-scroll byte, restarted (mode %11). The screen off after a long idle (IDLE_TIME). Not in the numbers above. | — |
| `panel_frame` | `apply` | The panel: only the positions `panel_put` listed (`pf_dirty`; all after `start_attract`'s copy and `tv_setup`), each from `.cells` (its left half's cell; the row's first character its right half only), 2 cells of tile 2·code + half and the colour bits as the palette offset. The scrolling line (half h at 8h − X0, X0 = 16·TEXT_LO + 38 − 2·FINE_SCROLL): a ring in map row 26 (half h in column h mod 40; only the halves new since the last frame written, `.ring_write`; all 40 after a jump), the X scroll X0 mod 320 (9 bits: `CP_XSCROLL_HI_BACK`, `CP_XSCROLL_BACK`); the tilemap's clip window S = X0 & 7 dots short on the right (the column that wraps); sprite 70 (pattern 20, palette offset 6) at X 320 − S with half h0 + 40 (its 64 bytes written when it changes: `.spr_pattern`). The needle's and the logo's sprites. | ~1 700 the scrolling line, ~200 the panel, ~1 400 needle and logo |
| `pf_colours` | `panel_frame` | The panel's PF0-PF2 this frame (`panel_colours`, src/panel_colours.asm): PF0 $1E, PF1 $8E (the panel's grey $06 for the player's while it blinks), PF2 $1E ($8E for the marked player 2), into the tilemap's palette (offsets 0-2, pixel 1); Layer 2's palette selected again. | |
| `pal_switch` | `main_frame` (C, V: `pal_toggle`) | The palette `pal_sel` (bit 0 NTSC's colours, bit 1 atari800's model) from `pal_tables` (page 16 at $4000 meanwhile) into `palette`; then the sprites' 128-255, the objects' banks (`op_bankn`, `op_bankc`), the panel's sprites, the tiles' PF3 and scrolling line, the Copper's grey (`cp_built` 0) and `bank_set`. In bank_colours.asm. | once |

Data: `copper_start` (Layer 2's palette index 1, a NOP where NR $4A was (T's colour), the tilemap's Y and X scroll 0: its lines the screen's, nothing in the rows outside the panel), `copper_panel_ntsc`/`_pal` (in page 7, copper_panels.asm: `tv_setup` copies one into `copper_panel` through slot 2; the same layout, so the offsets hold for both: line 200: the tilemap's Y scroll for the panel's first row (`CP_PANEL_Y`, patched by `tv_setup`), Layer 2's colours 0–10 black (`CP_COLOURS`: the bank's entries too, as the rows under the panel show old river lines) and the sprites' window from line 215 down (`OBJ_LAST` + 1, below any object's rows; the needle and the logo lower); 201: grey (`COPPER_GREY`, patched by `tv_setup`); the tilemap's Y scroll per panel row; line 230 (240 PAL): colours 0–10 back (`CP_RESTORE`: the bank's by `build_copper`, the edge's and water's by `apply`, `CP_EDGE_BACK`); the scrolling line's Y and X scroll (`CP_XSCROLL_HI_BACK`, `CP_XSCROLL_BACK`); at `wait_line`: the sprites' window the river's again). `apply` sends the edge-to-X-scroll bytes (`.cp_send`) when the list is not sent whole.

## sound_ay.asm (page 7), sound_ay_run.asm (page 13): the pure tones on the AY

| routine | called | what and how | A / B |
|---|---|---|---|
| `ay_init` | `sound_init7` | TurboSound on, the AYs mono, `ay_tables` (PAL's and NTSC's, in page 13), `ay_quiet`. | |
| `sound_init7` | `sound_init` | `ay_init`, POKEY's tables into page 1, `snd_mod15/31`, the DMA programmed (not enabled). | |
| `poly_make` | `start` | POKEY's 17-bit counter at the ticks into pages 14–15 (16K, mapped at $0000): from its recurrence q(k) = q(k−9) ^ q(k−11) ^ q(k−12) ^ q(k−17), 8 bits at a time from the 3 bytes before, seeds $CF, $37, $33 (as TS-Conf's General Sound); not kept in the .nex. | |
| `ay_frame` | `pokey_frame` | `src/ay_tones.asm` ([../CODE.md](../CODE.md)): POKEY's channel 1 the second AY's A, 2 the third's A, 3 the first's B, 4 the first's C; `ay_mask` tells `pokey_frame` to skip them; out at once (`ay_done`: `ay_out`). | 600 / 600 |
| `ay_out` | `ay_frame` | The 15 registers the four channels use, from `ay_regs`: the first AY's 2–5, 7, 9, 10, the second's and the third's 0, 1, 7, 8 (the first left selected). | 1 200 / 1 200 |
| `ay_quiet` | `pokey_frame` (sound off), `ay_init` | `ay_regs` zeroed, the mixers $3F, `ay_off` (all three chips quiet). | |
| `pn_frame`, `pn_leave` | `pokey_frame` at 3.5 MHz (`cpu_down` 3) | All the sound on the first AY, no samples: `src/ay_one.asm` and `src/sound_ay_noise.asm` in module `pn` (page 13; [../CODE.md](../CODE.md)); on the way in the ring quiet, `ay_off`, the noise's period 31, `pn.ay_resend`; on the way out (`pn_leave`) `ay_off`. | |

`sound_ay_run.asm` is in page 13 ($4000), not 7, so that `pokey_frame` never maps page 7 over the
ring (see NOTES: the crackle).

## panel_init.asm (page 7, at the start)

| routine | called | what and how |
|---|---|---|
| `panel_init` | `start` (page 7 at $6000) | The Atari's character sets built where the game builds them (OS font from `font.inc`, the cartridge's symbols), each character as two tiles (tiles 0–127 the panel's, 128–255 the scrolling line's) in pages 10–11, the tilemap's palette and registers (NR $6B/$6C/$6E/$6F, clip), the needle's and the logo's sprite patterns, `edge_lo`/`edge_hi` (the first and last set dot of each byte, for the edge test); `edge2_lo`/`edge2_hi`: the same, doubled (a size 1 sprite's dots, for `dh_pf`). |
| `pl_pics` | `panel_init`, before `obj_pics` (page 7) | The plane's 10 frames (14 rows), the tank's 8 (11 rows) and the shell's 7 (16 rows) from their ROM pointer tables, as `prepare` copies them into player-missile memory: a 4-bit pattern each (a dot: 2 pixels of value 1), shared by frames with one address, none for an all-empty one ($FF); the bullet (8 rows of one dot) and the helicopter's missile (one row of 4 dots). Patterns from 0 (20 of them). |
| `obj_pics` | `panel_init` (page 7) | The objects' pictures: for types 7–15 the kinds they can have (their own, `ROM_NEXT_KIND`'s below $0C, the explosion's from 2 and 3), each mirrored too, height + 1 rows; 58 pictures as 4-bit patterns from 24 (a pattern per 16 rows), a dot's value its row colour's place in palette bank 14 (types 12, 15) or 15 (the others); `obj_lookup` (`obj_head`/`obj_e`) keeps each picture once; `obj_pic` (2 pages: plain, mirrored; kind × 16 + type) the pattern with its bank in bit 7, for `ds_obj`. |
| `deco_pics` | `panel_init`, after `obj_pics` | The decorations' pictures for each width (3, 4, 5, 6, 8, 10 bytes): its bitmap as up to 3 × 2 sprites (16 dots = 4 bytes across, at double width; 16 rows down), the bitmap's first row the lowest; a dot's value: the bank transparent (0), black 1, the edge 2, the water 3 (palette bank 7; 1 black here, 2 and 3 by `apply`); 18 patterns after the objects', `deco_pic` (6 × width + 3 × row + column, $FF none). |

## load_rom.asm (page 7)

| routine | called | what and how |
|---|---|---|
| `load_rom` | `start` (not test builds) | Opens River_Raid.rom in the program's folder through esxDOS (F_OPEN, F_READ, F_CLOSE; by its short name where long names are not seen) and reads its 8192 bytes into $A000 (page 5). Without it: `lr_msg` (a message in the middle of the ULA screen, in the Atari's font and colours) until a key, then again. Under NextZXOS the cards are mounted again first (IDE_MOUNT through M_P3DOS, as REMOUNT: what it read of the card before is not kept), back in the program's drive and folder (M_GETSETDRV, F_GETCWD, F_CHDIR). Tested only on a real Next. |

## Conventions worth knowing before changing code

- **Slot 2** is a scratch window: a routine that needs a page there maps it and does not restore it; the next user maps its own. **Slot 3** must stay page 12 while the sound plays.
- **Measuring**: `NXHISTALL=file` (all frames) or `NXHIST=file` (one frame) and `src/next/tools/prof.py`; `NXSLOW=T` lists the frames over T ticks. `NXHISTAPPLY=file` does the same for `apply` (from the end of `wait_frame`) and prints its average and maximum; `src/next/tools/prof_local.py build/test.sym file frames [routine…]` splits the time by local labels too (`ds_edge_test.row`, `panel_frame.mod`, …). The heaviest frames: `-stress` with `NXBRIDGE=80 NXGHOST=1 NXGAME=1`.
- **apply** (~13 900 a frame, not in the tables above): the sprites' list ~6 600 (315 bytes: all 63 sprites every frame), the scrolling line ~1 700, the needle and logo ~1 400, the panel ~200 (only what changed), the Copper's list ~1 400.
