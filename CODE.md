# The ZX Spectrum Next port's assembly source, file by file

English | [Русский](CODE.ru.md) | [Українська](CODE.uk.md) | [Deutsch](CODE.de.md) | [Polski](CODE.pl.md) | [Italiano](CODE.it.md) | [Español](CODE.es.md) | [中文](CODE.zh.md) | [日本語](CODE.ja.md)

For Z80 programmers who want to read the code or make it faster. For each file: what is in
it, each routine's job, who calls it and when, how it works, and what it costs. The why
behind the design is in [next/NOTES.md](next/NOTES.md) and [HANDOFF.md](HANDOFF.md); the plain-words
picture in [docs/HOW_IT_WORKS.md](docs/HOW_IT_WORKS.md).

This is the Next's code: its own files in `src/next/` and the code both ports share in `src/`. The TS-Conf port ([tsconf/CODE.md](tsconf/CODE.md)) runs the shared part too: `play.asm`, `game.asm`, `river_gen.asm`, `spans.asm`, `display*.asm`, `dh_pf.asm`, `panel.asm`, `sound.asm`, `sound_pulses.asm`, `sound_handlers.asm` are described here for both (what differs, under `ifdef NEXTBUILD` / `TSBUILD`, is listed there); the rest here, the picture, the sprites, the Copper, the panel, the DAC's sound, the start, is the Next's own. A table of how the two machines differ is at the top of tsconf/CODE.md. The Next's own hardware as this code uses it: Z80N instructions (`nextreg`, `mul`), 8K slots, Layer 2 stored by columns, the Copper, the tilemap, sprites with scale, the zxnDMA and DAC, three AYs, 50 and 60 Hz.

## The numbers

Times are the Next core's ticks at 28 MHz, per frame, averaged, from nxcheck's histogram
(`NXHISTALL=file`, then `python3 src/next/tools/prof.py build/test.sym file 60`, divided by the
frames), on the check's build (the game's code: there is no screen memory in either). Two
runs:

- **A**: PAL, bot 1, 3 000 frames from the start (the usual early game): ~69 900 a frame on average, ~144 400 at most;
- **B**: `-stress` from bridge 80, PAL, 6 000 frames (`NXBRIDGE=80 NXGHOST=1 NXGAME=1`: all slots taken, full speed, always firing): ~122 700 on average, ~161 900 at most (NTSC ~118 900 / ~153 700; at 14 MHz PAL ~100 700 / ~134 300 of ~283 500, NTSC ~97 600 / ~129 300 of ~240 000, two frames late at the start).

A frame has ~567 000 ticks on PAL and ~481 000 on NTSC (half that at 14 MHz). `apply` (and
so `panel_frame`) runs after the measured work (below the scrolling line) and is not in these
numbers: ~13 900 a frame (`NXHISTAPPLY`), half of it the sprites' list (315 bytes). A routine's time is its own instructions only: the routines it calls
are counted under their own names.

By part (A / B):

| part | A | B |
|---|---|---|
| the display: objects' placement and collisions (`display_simple`, `display_objs`, `display_hits`) | 16 900 | 34 700 |
| sound (`pokey_frame`, `snd_*`, `pk_*`, `ay_*`, `sound_driver`) | 25 500 | 37 900 |
| new river lines (`river_gen`, `render_line`, `rl_cols`, `rl_next`) | 15 300 | 35 300 |
| sprites and the Copper's list (`build_sprites`, `deco_frame`, `pl_*`, `build_copper`) | 2 900 | 3 300 |
| the game logic and the rest (`prepare`, `main_loop`, `move_objects`, `random_step`, the panel's printing, …) | 11 000 | 12 300 |

The most expensive routines (A / B):

| routine | A | B | file |
|---|---|---|---|
| `rl_cols` | 11 300 | 26 000 | render |
| `pk_noise` | 4 600 | 13 000 | sound_pulses |
| `display` (own code) | 4 800 | 9 400 | display_simple |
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
| `pk_g4` | 0 | 1 400 (~9 000 in a frame when the missile sounds) | sound_pulses |
| `dh_lists` | 1 300 | 1 300 | display_hits |
| `draw_line` | 500 | 1 200 | river_gen |
| `render_line` (own code) | 500 | 1 100 | render |
| `dh_sprites` | 1 000 | 1 000 | display_hits |
| `build_sprites` | 900 | 1 000 | sprites |
| `obj_off` | 900 | 900 | sprites |
| `dh_obj` | 300 | 800 | display_hits |
| `deco_frame` | 400 | 400 | sprites |

The heaviest frame of B (~161 900): the sound ~49 000 (the noise and the missile on the DAC: `pk_noise` ~13 800, `pk_g4` ~8 100), the river's new lines ~35 000 (`rl_cols` ~25 600), the placement and edge tests (`display`, `ds_obj`, `ds_edge_test`) ~36 000, the collisions (`dh_pf`, `dh_pair`, `dh_bits`, `dh_obj`) ~16 000. `rl_cols` is the dearest routine: it fills the whole row with the bank's colour and then the water over it.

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
| 6 | $C000–$DFFF | 6: code | — |
| 7 | $E000–$FFFF | 1: variables, tables (the bank's gaps `bg_*` among them), the stack (from $0000 down to above $FF00) | — |

Page 4 ends at ~$9B79 (of $A000), page 6 at ~$D4C0 (of $E000), page 7 at ~$6DDC (the build
prints these): the DLI's schedule, screen memory and the sprites' cache gone left room. Moving code between pages is how room was
found before (`display_objs.asm` sat in the gap before the palette's alignment in page 4, now at its end).

Interrupts are off all the time (`di` at start): the frame is paced by polling the raster
line (`wait_frame`), the sound by the DMA, the panel's colours and rows by the Copper.

## The frame

`main_frame` (river_raid.asm), every frame:

1. Snapshots what this frame's picture shows (`scroll`, the edge and water colours, the player), `read_input`, CAPS + 1 (`restart` in the other standard).
2. Normally: `prepare` → `display` → `build_sprites` → `main_loop` → `vbi`. During a reset (`busy`, the frames in which the original clears memory: 13 NTSC, 8 PAL): `display` → `build_sprites` → `clear_layer2_page` → (`finish_reset` in the last) → `vbi`.
3. `pokey_frame`: the frame's samples into the DAC's ring and the AY's tones.
4. `wait_frame`: polls the active video line (NR $1E/$1F) until `wait_line` (208 NTSC, 220 PAL), below the scrolling line, where nothing on screen changes.
5. `apply`: everything built goes live at once (Layer 2's scroll and colours, the sprites' attributes, the panel's tiles, the Copper's list).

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

## play.asm: the main loop (A197–A6EA)

The game logic the original runs in its main loop, as the C++ port has it. State lives at
the original's RAM addresses.

| routine | called | what and how | A / B |
|---|---|---|---|
| `main_loop` | `main_frame` (not during a reset) | A197–A6EA: reads RANDOM (`random_read`), the plane (`fly_plane`) or the explosion/respawn (`respawn_or_game_over`), `drive_tank`, `move_objects`, then `main_loop_end`. Returns early when a reset starts. | 620 / 620 |
| `main_loop_end` | `main_loop`, `finish_reset` | A5B7–A6EA: the missile and the shell (`move_missile`, `move_shell`), `scroll_river`, START/SELECT. | 180 / 170 |
| `scroll_river` | `main_loop_end` | A6FD: the speed added twice a frame to a fraction; each carry is one `push_line` (a new river line: the expensive part, see river_gen). | 140 / 160 |
| `fly_plane` | `main_loop` | A3E9–A5B4: fuel, steering (`steer`), speed (`change_speed`), firing, the bullet (`move_bullet`), the collisions' results: `explode` (an object shot or rammed: points), `crash`. | 290 / 480 |
| `steer`, `change_speed` | `fly_plane` | The plane's X with a sub-pixel fraction; the speed $40–$FE. | |
| `explode` | `fly_plane` | A4E0–A589: the slot becomes an explosion, the points (BCD), a bridge's bonus. | |
| `crash` | `fly_plane`, `explode` | sub $B1C0: the plane crashes, with an event sound; `section_checkpoint`. | |
| `move_bullet` | `fly_plane`, `crash` | BULLET_Y = A (the original also draws the bullet into missile 2's rows; `dh_lists` takes them from BULLET_Y). | |
| `new_game`, `reset` | START, game over, respawn | sub $B0F1: the river and the objects reset (`restore_checkpoint`), no line's numbers (`spans_clear`), `busy` = 13 or 8 frames. | |
| `clear_layer2_page` | `main_frame` during `busy`, `restart` | Two of Layer 2's 10 pages cleared a frame (`l2_clear` counts); none in the reset's first frame (`l2_wait`: its picture is still shown), and `apply` hides the river's rows meanwhile (`l2_hidden`). ~1 100 a frame on average over A, but one page is 8 KB of writes in the frames it runs. | 1 100 / 570 |
| `finish_reset`, `finish_respawn`, `respawn_or_game_over` | | After the reset: the decorations gone with the picture (`deco_clear`), the river continues from the checkpoint, the next player or game over. | |
| `swap_players`, `update_high_score`, `set_up_game`, `select_game` | | Two players, high score with its check bytes, the game number. | |
| `show_lives`, `show_score`, `show_bridges`, … | the loop, the VBI | The panel's characters in Atari RAM ($1000). | 620 / 720 |
| `print_bcd` | the `show_*` | B086: BCD bytes as digits, leading zeros blank. | 1 200 / 1 400 |
| `read_input` | `main_frame` (not in test builds) | The keyboard (Q A O P, Space/M, Enter, G, H, CAPS + 1/2), Kempston 1 and 2 and the Mega Drive pad, into the Atari's stick, trigger and console bytes. T (on press) toggles `tm_show`, off: the fallback colour black. | — |

## game.asm: per-frame game parts and the VBI

| routine | called | what and how | A / B |
|---|---|---|---|
| `random_read` | `main_loop` (A205) | POKEY's RANDOM: the 17-bit counter as it stands at the read point. The checks count these reads. | |
| `random_step` | `vbi` | The counter one frame on: a fixed linear map (17 columns in `random.inc`, NTSC or PAL), 4 bits at a time: for each of the 4 nibbles of bits 0–15 a 3-byte entry of `rnd_tab` (page 1, 256 bytes aligned: 64 k + 4 v) XORed in, bit 16's column (`rnd_col16`) if set. Was bit by bit, ~2 300. | 560 / 560 |
| `rnd_tables` | end of `tv_setup` | `rnd_tab` and `rnd_col16` from the standard's columns (`rnd_cols`): each entry the XOR of its value's columns. | |
| `bank_colour` | `vbi`, `start_attract` | sub $AFD0: the bank's shade (switches while a bridge is drawn in near the top). | 200 / 200 |
| `start_attract` | `restart` | The attract mode's state at its first line (game 1, no plane). | |
| `push_line` | `scroll_river`, `start_attract` | A new river line: `next_line` (river_gen) writes the line's numbers (`draw_line`), then at `line_done` the scroll moves a line and `render_line` draws it into Layer 2. | |
| `prepare` | `main_frame` | AE99–AF38 at the frame's top: the tank and the shell gone below the screen, the shell's colour, the panel's lives, bridges and score. The original also puts the shapes into player-missile memory; here the sprites and the collisions take them from the ROM. | ~2 000 (3 000 with the copies) |
| `drive_tank` | `main_loop` | A21B: the tank on the road drives, fires at the river's edge. | |
| `move_objects` | `main_loop` | A26C–A2ED: the objects in the slots animate and move (ships and helicopters turn at the edge: the slot's edge flag from the display). | 2 000 / 3 700 |
| `move_missile`, `move_shell` | `main_loop_end` | The helicopter's missile, the tank's shell. | |
| `vbi` | `main_frame` | B2A5–B43E: `sound_driver`, the frame counter, the colours of the next frame (`bank_colour`), `scroller_step`, `random_step`. On PAL at a game over it sees some values from before sub $B21A (`vbi_before`). | 420 / 430 |
| `scroller_step` | `vbi`, `start_attract` | B44B: the scrolling line a colour clock a frame in the attract mode, still in play. | |

## river_gen.asm: the river's generator (A711–AE93)

One river line at a time, as the original generates it: the 24-bit LFSR, sections and
blocks, bank and island widths, decorations (houses, mountains), roads and bridges, the
objects placed every 16 lines. Its output is the line's numbers (spans.asm: its water's gaps
and its bank's) and, when a decoration begins, its sprites (`deco_add`); nothing is drawn
into a line buffer.

| routine | called | what and how | A / B |
|---|---|---|---|
| `next_line` | `push_line` | One line: `count_lines`, `move_bank`, `change_island`, `scroll_objects`, `place_object`, then `draw_line`. | 210 / 290 |
| `count_lines` | `next_line` | A711: counts lines; at block and section starts sets up what comes (`choose_section_width`, `start_decoration`, checkpoints). | 160 / 210 |
| `move_bank` (+ `bank_hit_setup`, `bank_hits_left/right`) | `next_line` | A826: the bank's position for this line, without running into the object still being drawn in. | 350 / 570 |
| `change_island`, `choose_section_width` | | The island toward its target width. | |
| `draw_line` | `next_line` | AA8C–AB75 as the C++ port's `drawLine`: no bytes, only where the parts go. x the generator's position (BANK, + ISLAND_WIDTH without an island; WATER_WIDTH; an island's start x + WW / 2, its end x + 2·IW with the carry, then the right bank x + WW / 2); each shore's edge 4 clocks from x + 28 (a left one: the bank's end, then the water at x + 32) or x + 32 (a right one: the water's end, then the bank at x + 36), clocks = 32 + the pixel; into the line's numbers at `span_top` − 1: the water's gaps (`eg_*`) and the bank's (`bg_*`). An island narrower than 6 is water; one narrower than 8 has a single bank gap (`bg_s2` the right bank's start, `bg_e3` = $FF); a flashing line no bank (`bg_e1` = 32, `bg_s2` = 224). The decoration's row on a bank or a wide island: `dl_deco` (left bank and island from DECO_OFFSET, the right bank from 49 − offset − width). | 500 / 1 100 |
| `dl_deco` | `draw_line` | sub $B01A: the decoration's next row (its bitmap's address moved on); its first row (`deco_new`, set by `start_decoration`) puts its sprites in (`deco_add`, at byte D). | |
| `scroll_objects` | `next_line` | AB76: everything one line down; when the lowest slot leaves the screen, the slots shift. | 560 / 820 |
| `place_object`, `choose_enemy`, `position_object`, `place_tank` | `next_line` | Every 16 lines a new object in the next free slot; at a block's start maybe a tank on a road. | |
| `step_lfsr` | many | sub $B183: the 24-bit LFSR. | 140 / 200 |
| `section_checkpoint`, `restore_checkpoint`, `start_game` | | The restart point; a new game from bridge 1 (or `start_bridges_hi` in test builds). | |

The generator's cost is per new line: the speed is added twice a frame to a fraction and
each carry is a line, so 0–2 lines a frame, more the faster the plane flies.

## render.asm: a line into Layer 2

| routine | called | what and how | A / B |
|---|---|---|---|
| `render_line` | `line_done` | `line_bank` first. Colour clocks 20–179 (`WINDOW_FIRST`) of the line into Layer 2's row A, from its numbers: the whole row the bank's colour (its entry, `rl_sub`; on a flashing line, `bg_s2` = 224, the edge's), the water's gaps over it (`.gap`, colour 3), the edges (`.edges`: 4 clocks either side of each gap, colour 2), a small island's inside (one bank gap: colour 2). Each by `rl_cols` (colour A from clock B to clock C on row L). The decorations are sprites (sprites.asm). In page 6. | 500 / 1 100 |
| `rl_cols` | `render_line` | Colour A over clocks B to C − 1 of row L: 2 columns a clock, written down the columns (Layer 2 is stored by columns, byte x·256 + y, 32 columns an 8K page; `inc h` the next column), page by page mapped into slot 2 (`rl_next`). | 11 300 / 26 000 |
| `line_bank` | `render_line` | As TS-Conf's (tsconf/CODE.md): the C++ port's `lineBankColour`, worked out only when it can change, by a bridge (`road_row`, kept by `place_object`, `restore_checkpoint` and `scroll_objects`); a new colour sets `rl_sub`, its entry: 1, then 4–10. In bank_colours.asm (page 6). | 50 (past a bridge: 30) |
| `bank_init` | `start` (page 7, after `panel_init`) | The bank's colours, each once: $D2, $D6, the 20 road rows' (`bank_cols`, `bank_n`, at most 8), Layer 2's entries 1, then 4–10 (`bank_set`). | once |
| `bank_set` | `bank_init`, `apply` | Layer 2's bank entries: their colours (E = 1) or black (E = 0, the colours off: `apply` when `show_bank` changes, `ap_bank_on`). | |

## spans.asm: each river line's numbers for the playfield collisions

Each river line is a few numbers at its index in a ring of 256 (river line k from the top at
`span_top` + k): its water's gaps `eg_e1`–`eg_s2` and `eg_e3`–`eg_s4` (page 12; the second with
an island, else $FF $FF: an empty gap, as a missing second bank gap too) and its bank's gaps
`bg_e1`–`bg_s2`, `bg_e3`–`bg_s4` (page 1: between the runs of green; a flashing line, its bank
in the edge's colour, has none). Clocks 32–224. `draw_line` writes them straight from the
generator (above); the collisions read them, and `render_line` draws the line from them. The
edge is in a bank's gap outside the water, the bank outside the bank's gaps. A box inside a gap
touches nothing on the line.

| routine | called | what and how | A / B |
|---|---|---|---|
| `spans_clear` | `start_attract`, `new_game` | Nothing on any line: the first gap of each kind all of it (a page at a time; the second is never looked at then). | |
| `rl_next` | `rl_cols` | The next page of Layer 2 into slot 2 (here: page 4 is full). | 1 000 / 2 300 |

## display_simple.asm: the objects placed, their collisions

As the C++ port's `displayGeometry` (its only display, on the branch `oop`): no DLI. Each
object stands at its slot's y, cut to the river, and its collisions are plain geometry. What
it leaves: each object's two sprites in its slot's place (`ds_obj`), the collision results in
HIT and the slots' edge flags.

`display` (~4 800 / 9 400 of its own):

1. `dh_lists` (the other sprites' descriptors), `dh_sprites` (HIT = $FF, then the other sprites with the bank and each other).
2. `.slot`, per slot from FIRST_SLOT: IY at the slot's kind (page 5: type, X, size at IY + 11, + 22, + 33, read there, no copies), Y and the flags kept (C, D; `ds_flags`); the start = max(y, $5D); the first row = y + height[type] − start (≥ $80: gone above, the next); X = start + 3 (past 255: the end); rows = min(row + 1, 256 − X); `ds_rowp` the first row's byte; `ds_obj` (its sprites). The shape's and colours' first rows are worked out in place (DE, BC for `ds_obj`). The ROM's tables (height, shape, colours) are read by 8-bit sums (`ROM_SHAPES` and `ROM_COLOURS` start pages). An empty slot (kinds 0 and 1: the ROM's empty shape) is skipped whole: no sprites, no tests.
3. The edge (P3PF) for kinds 8–$0D (IY + 0: helicopters, balloons, ships turn at it): `ds_edge_test`, then the slot's flags (bit 0).
4. Against the bullet, the shell (not a bridge) and the plane: `dh_obj`; a touch stores the slot (HIT_BULLET_OBJECT, HIT_SHELL_OBJECT, HIT_PLANE_OBJECT), so the last one down the screen stays.
5. `.end`: `test_ghost` (test builds).

| routine | called | what and how | A / B |
|---|---|---|---|
| `ds_edge_test` | `display`, per object of kinds 8–$0D | A = $02 if a row's span (its first dot to its last) meets the edge on its line (the C++ port's `rowTouches`). The object's box (X to X + 8, 16 or 32 clocks; none past clock 255) per row against the line's water gaps (`eg_*`, the line's index stepping by one); inside one, the next row. Else the row's first and last dots (`edge_lo`/`edge_hi` scaled by the size, plus X) against the line's numbers (`ln_edge`), no dot by dot. | 2 400 / 7 800 |

## display_objs.asm

| routine | called | what and how | A / B |
|---|---|---|---|
| `ds_obj` | `display`, per object with rows | The object's two sprites, written whole into its slot's place (`spr_obj` + 10 × slot): its picture from `obj_pic` (by kind, type and mirroring: page + mirrored, kind × 16 + type; none: `ob_miss`, test builds, not drawn), X = 2·(x − 52) with the bank and X's bit 8, the scale (double or quadruple width), the first 16 rows from its first line, the next 16 (pattern + 1) when the type is taller than 16 rows, else hidden (byte 3 = $40); a sprite whose first row is below the river hidden. An object whose first line is at or above line 28 (above the river's top) is moved up by k = start − y rows, so its sprites are its whole shape and the sprites' clip window cuts it. At the end of page 4. | 3 400 / 7 700 |

## display_hits.asm: the collisions as geometry

No collision registers and no reads: a collision counts if it happens anywhere on the
sprites' rows. Five other sprites are described by 10-byte descriptors in `dh_desc` (what stays copied from `dh_template` once at the start, `dh_init`; `dh_lists` fills in the rest each frame): the rows' base (low), mask (turned to the dots' places already), the end of its rows (the line after the last; past 255, 255), x, size,
sprite number, first line, rows, clock width, the base (high) (`DH_SIZE` = 10; `DH_SHELL`,
`DH_TANK`, `DH_PLANE`, `DH_MISSILE`, `DH_BULLET`). A row of line L is the byte at base + L:
the ROM's shape for the frame (base = its address − the first line, `dh_shape`, `dh_base`);
the missile's and the bullet's rows are `dh_ones` (all set) under their masks, turned to the dots' places in the template ($03 turned 6: $C0; the bullet's bit 5 turned 2: $80), so no row is turned. After a reset (`pm_empty`, until the next `prepare`) no rows. An empty frame (the ROM's empty shape at $B900: the plane in attract, no tank) has no rows (`dh_shape`) and touches nothing: `dh_pf` and `dh_pair` return at once.

| routine | called | what and how | A / B |
|---|---|---|---|
| `dh_lists` | start of `display` | The descriptors' rows, positions and bases; then each one's end (field 2). | 1 300 / 1 300 |
| `dh_sprites` | `display` | HIT = $FF, then HIT 0 where: the tank meets the edge (P1PF), the plane the bank (P2PF), the missile and the bullet the bank or the edge (M0PF, M2PF): `dh_pf`; the plane and the shell (P2PL bit 0), the missile and the plane (M0PL): `dh_pair`. | |
| `dh_pf` | `dh_sprites` | In page 12 (`dh_pf.asm`, as the TS-Conf's). An empty sprite (no rows): nothing. First the box against the gaps on all the sprite's lines at once (`DH_GAP`; A: bit 0 the water's `eg_*`, bit 1 the bank's `bg_*`): inside on every one, nothing; else line by line: the row's byte under the mask (none: the next line), its first dot's clock and past its last from the ready tables (B: `edge_lo`, or `edge2_lo` for the missile's doubled dots; plus X, 8 bits, not cut to the playfield) into the test DE points at: `.tedge` (the tank: not inside the water and on a bank's gap), `.tbank` (the plane: not inside a bank's gap), `.tunder` (the missile, the bullet: not inside the water); the C++ port's `rowTouches`. NZ at the first touch. | 2 300 / 5 000 |
| `dh_pair` | `dh_sprites` | NZ: two sprites' rows meet: `hit_setup` on their boxes (IX: any size, the missile's double; IY: single), then per line both have their bits (`dh_bits`) into `hit_test`. | |
| `dh_bits`, `dh_end` | `dh_pf`, `dh_pair`, `dh_obj` | Sprite IX's bits on line A: the row's byte under the mask, at the top already (Z: none); the line after its last row (`dh_lists` puts it in field 2 once a frame). | 400 / 500 |
| `dh_obj` | `display`, per object (bullet, shell, plane) | NZ: sprite IX touches the current object's rows (`ds_rowp`, from the line of X = `ds_counter`, `ds_rows` of them, at the slot's X and size: IY + 22, + 33). The lines both have first (`ds_l1`, `ds_l2` from `display`, the sprite's end: most objects share none with it), then `hit_setup` on the object's box (8, 16 or 32 clocks) and the sprite's; per line the object's row byte (zero: the next) and the sprite's bits into `hit_test`. | 300 / 800 |
| `hit_setup` | `dh_obj`, `dh_pair` | Z: the boxes (A from B, C wide, size A; B from D, E wide) do not meet; else `hit_test` set for them: B's byte shifted right D = (B's X − A's X) & 7 (pages `HT_LO` + D and `HT_HI` + D; D = 0: `HT_IDENT`, `HT_ZERO`), A's bytes K and K + 1 (K = that difference >> 3: the byte itself, `ov_exp2`'s or `ov_exp4`'s pages, past them `HT_ZERO`). No cut to the playfield: the sprites stay on it (the ghost's plane is held to clocks 33–215). | 100 / 300 |
| `hit_test` | `dh_obj`, `dh_pair` | NZ: A's byte L and B's byte C meet: four lookups and ANDs, nothing worked out (~100 ticks). | |
| `hit_init` | `tv_setup` | The tables in the Atari's RAM nothing else uses: zeros at $0A00, a byte as it is at $1800, shifted right D at $1100 + D × 256 and what it leaves for the next byte at $1800 + D × 256 (D 1–7); `start_attract` leaves them. | once |

## display.asm

`RIVER_FIRST` and `display_simple.asm`. The old cycle model of the DLI (the C++ port's Beam)
is gone: the C++ port is the reference the checks compare with.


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

Data: `copper_start` (Layer 2's palette index 1, a NOP where NR $4A was (T's colour), the tilemap's Y and X scroll 0: its lines the screen's, nothing in the rows outside the panel), `copper_panel_ntsc`/`_pal` (in page 7, copper_panels.asm: `tv_setup` copies one into `copper_panel` through slot 2; the same layout, so the offsets hold for both: line 200: the tilemap's Y scroll for the panel's first row (`CP_PANEL_Y`, patched by `tv_setup`), Layer 2's colours 0–10 black (`CP_COLOURS`: the bank's entries too, as the rows under the panel show old river lines) and the sprites' window from line 215 down (`OBJ_LAST` + 1, below any object's rows; the needle and the logo lower); 201: grey (`COPPER_GREY`, patched by `tv_setup`); the tilemap's Y scroll per panel row; line 230 (240 PAL): colours 0–10 back (`CP_RESTORE`: the bank's by `build_copper`, the edge's and water's by `apply`, `CP_EDGE_BACK`); the scrolling line's Y and X scroll (`CP_XSCROLL_HI_BACK`, `CP_XSCROLL_BACK`); at `wait_line`: the sprites' window the river's again). `apply` sends the edge-to-X-scroll bytes (`.cp_send`) when the list is not sent whole.

## panel.asm (page 6): the panel's characters

| routine | called | what and how |
|---|---|---|
| `panel_put`, `panel_put_de` | the panel's writers | A character into the panel at HL (DE): nothing if it is there already; else written and its position listed in `pf_dirty` (60 or more: all). |
| `print_bcd` | `show_score`, `show_other_score`, `show_high_score`, `show_bridges`, the game over | B BCD bytes at HL as digits at DE, '0' = C, leading zeros blank; nothing in the attract mode. Per place (score, high or other score, bridges, other bridges) it keeps the digits' base and the bytes it printed (`pb_cache`) and returns at once when they are the same. |
| `show_lives` | `prepare` and others | The lives' symbols; nothing when their number is the one printed last (`sl_last`). |
| `pb_forget` | `start_attract` | The numbers printed last forgotten (all printed again). |

The places that overlap forget each other's: the lives and the other player's bridges, the
game-over text in the lives' place.

## sound.asm: the sound driver and POKEY's samples

| routine | called | what and how | A / B |
|---|---|---|---|
| `sound_driver` | `vbi` | B2A5–B3D8: the original's driver: channel 1 the start beep, event sounds, the low-fuel beep or the engine; 2 an explosion or the missile; 3 firing or a bonus life; 4 the shell. Writes POKEY's AUDF/AUDC (`pokey_audf`, `pokey_audc`). | 770 / 930 |
| `sound_init` | `restart` | The DACs on (NR $08), the ring and channels quiet, `sound_init7` (page 7: the AY, POKEY's tables, the DMA programmed), then the DMA enabled ($87) once page 12 is mapped back. | |
| `pokey_frame` | `main_frame` | `ay_frame` (the pure tones to the AY; all four there: the ring made quiet once, `snd_idle`, and done), then how many samples: the lines left before `wait_line` (NR $1E/$1F), where the DMA is (its address read back), up to `SND_LEAD` (760) ahead, at least `SND_MIN_LEAD` (200), at most `SND_CAP` (700). Then: `snd_fill` (the stretch to 0), each channel not on the AY: volume × the frame's gain (`snd_gain_set`: 8, or 7–4 when the volumes add up past 31, `mul d,e`) as a constant level (volume only, or AUDF ≤ 4: half) or `pk_channel` (its turns as + and − into the ring), then `snd_sum` (the running sum makes the levels). Pages 14–15 at $0000 meanwhile (the 17-bit counter). | 2 400 / 2 500 |
| `snd_fill` | `pokey_frame` | DE bytes of A from HL in the ring (two stretches at the wrap), each by PUSH from its end down (SP saved). | 2 800 / 2 400 |
| `snd_sum` | `pokey_frame` | The running sum over DE samples: `add a,(hl) / ld (hl),a / inc l`, 8 unrolled, entered at the right point for the remainder (self-modified `jp`), page by page in the ring. ~8 400 ticks for ~270 samples: about 31 a sample. | 8 600 / 7 300 |
| `snd_gain_set` | `pokey_frame` | `snd_gain`: 8 a volume step, or the most that keeps the levels at 255 or below when the DAC's channels' volumes add up past 31 (7 to 36, 6 to 42, 5 to 51, else 4). | ~150 |
| `sound_random` | `sound_driver` | RANDOM for a noise's pitch (not `random_read`, which the checks count). | |

The ring: 1024 bytes at $7C00 (page 12), 1K-aligned, sent to port $DF by the zxnDMA in
burst mode with prescaler 55 (15 909 Hz), restarting at its end. Levels 0–240.

## sound_pulses.asm, sound_handlers.asm: one channel's turns

| routine | called | what and how | A / B |
|---|---|---|---|
| `pk_channel` | `pokey_frame`, per channel with AUDF ≥ 5 | Sets up: the volume's partial values (× 0–3 of 4, for a turn inside a sample), the period's steps for the 4- and 5-bit counters (`snd_mod15/31`), the period as samples and ticks × 64 patched into the loops; the first pulse (`CH_D`, `CH_F`); K = pulses this frame (a 12-bit division, unrolled: the ticks are below 4 × SND_CAP < 4096); then the loop for its kind. | 1 200 / 2 800 |
| `pk_tone` | `pk_channel` | A tone: the output turns at every pulse. | |
| `pk_noise` | `pk_channel` | Noise: the 17-bit counter's next bit at every pulse (bits in turn, mapped at $0000); its turns at the sample's start (+ or − the volume, no part over two samples). | 4 600 / 12 900 |
| `pk_g4` | `pk_channel` | The 4-bit counter let through by the 5-bit (AUDC 010: the helicopter's missile): both counters as one number m (`g4_crt`: m = b + 31 ((e − b) mod 15)), a pulse m + s, `g4_tab` per m ($FF not let through, else the bit); the counters back from m at the end. Turns at the sample's start. | 0 / 1 400 |
| `pk_other` + `pk_handlers` (`adv31`, `adv15`) | `pk_channel` | The other kinds through handlers. | |
| `pk_on`, `pk_off`, `pk_part*` | the loops | A tone's or the rest's turn at a pulse: the sample gets the change less the part before the turn, the next sample that part (no buzz from whole samples; the noise and the missile turn at the sample's start instead). | |
| `pk_done` | the loops | The rest of the frame's ticks into `CH_D`, `CH_F`, the output kept. | |

## sound_ay.asm (page 7), sound_ay_run.asm (page 13): the pure tones on the AY

| routine | called | what and how | A / B |
|---|---|---|---|
| `ay_init` | `sound_init7` | TurboSound on, the first AY mono, tones only, quiet. | |
| `sound_init7` | `sound_init` | `ay_init`, POKEY's tables into page 1, `snd_mod15/31`, the DMA programmed (not enabled). | |
| `poly_make` | `start` | POKEY's 17-bit counter at the ticks into pages 14–15 (16K, mapped at $0000): from its recurrence q(k) = q(k−9) ^ q(k−11) ^ q(k−12) ^ q(k−17), 8 bits at a time from the 3 bytes before, seeds $CF, $37, $33 (as TS-Conf's General Sound); not kept in the .nex. | |
| `ay_frame` | `pokey_frame` | For each POKEY channel with a pure tone (AUDC 101x or 111x, not volume only, volume ≠ 0): its own AY channel (`ay_slot`: 1 the second AY's A, 2 the third's A, 3 the first's B, 4 the first's C), the period N = (AUDF + 1) × 3.454 (PAL) / 3.422 (NTSC) via `mul d,e`, the volume via `ay_vol`, the mixer's tone bit; `ay_mask` tells `pokey_frame` to skip them. This frame's registers into `ay_q` (3 frames × 33: the three chips' 0–10, in turn by `ay_qi`), out those of 2 frames ago. | 2 200 / 2 800 |
| `ay_out` | `ay_frame`, `ay_init`, `ay_quiet` | The three AYs' registers 0–10 from HL (the first left selected, B = $FF). | 3 400 / 3 400 |
| `ay_quiet` | `pokey_frame` (sound off), `ay_init` | All quiet (volumes 0, mixers $3F). | |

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

## Includes

- `vars.inc`: the Atari RAM addresses of the game's variables (the original's names).
- `palette.inc`: the Atari palette as Next colours (made by `tools/mkpalette`).
- `random.inc`: the RANDOM step's columns (`tools/mkrandom`).
- `font.inc`: the OS font (`tools/mkfont`, AltirraOS's, with its notice).
- `poly.inc`: POKEY's 4- and 5-bit sequences (`tools/mkpoly`); the 17-bit one the program makes at the start (`poly_make`).

## Conventions worth knowing before changing code

- **Self-modifying code** is common in hot loops: patched immediates and jump targets (`ds_edge_test`'s `.bx1/.be1/.bx2/.be2/.ex1/.ex2/.s1/.s2`; `dh_pf`'s `.q/.bx0/.bx1/.mask/.k/.tab/.xs/.xe/.test`; `snd_sum`'s `.jp`; `pk_*`'s `.pf/.pq`). A variant must be checked byte by byte (a leftover `add a,a` once doubled the sound).
- **Unrolled entry points**: `snd_sum` jumps into the middle of a `rept` block for the remainder.
- **Slot 2** is a scratch window: a routine that needs a page there maps it and does not restore it; the next user maps its own. **Slot 3** must stay page 12 while the sound plays.
- **Tables are page-aligned** so that `ld h,high table / ld l,index` is the lookup: `edge_lo/edge_hi`, `edge2_lo/edge2_hi`, `obj_head`, `ov_exp2`/`ov_exp4`, `eg_*`, `bg_*`, the palette.
- **The checks**: after any change, `nxcheck` compares the state, each river line in Layer 2 with the C++ port's line's shores, the bank colour per line, the Copper's list and memory, and the whole picture of every frame, against the C++ port. The full set takes ~25 minutes on 2 cores (HANDOFF.md, *Method*). A failed assembly leaves the old pages: check the build output first.
- **Measuring**: `NXHISTALL=file` (all frames) or `NXHIST=file` (one frame) and `src/next/tools/prof.py`; `NXSLOW=T` lists the frames over T ticks. `NXHISTAPPLY=file` does the same for `apply` (from the end of `wait_frame`) and prints its average and maximum; `src/next/tools/prof_local.py build/test.sym file frames [routine…]` splits the time by local labels too (`ds_edge_test.row`, `panel_frame.mod`, …). The heaviest frames: `-stress` with `NXBRIDGE=80 NXGHOST=1 NXGAME=1`.
- **apply** (~13 900 a frame, not in the tables above): the sprites' list ~6 600 (315 bytes: all 63 sprites every frame), the scrolling line ~1 700, the needle and logo ~1 400, the panel ~200 (only what changed), the Copper's list ~1 400.
- **A rewrite** is quickest made sure of by a test build that runs the new way beside the old one every frame and counts where they differ (done for the collision rows, the placement, the cursors), then dropping the old.
