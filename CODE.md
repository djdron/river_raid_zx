# The shared code's assembly source, file by file

English | [Русский](CODE.ru.md) | [Українська](CODE.uk.md) | [Deutsch](CODE.de.md) | [Polski](CODE.pl.md) | [Italiano](CODE.it.md) | [Español](CODE.es.md) | [中文](CODE.zh.md) | [日本語](CODE.ja.md)

For Z80 programmers who want to read the code or make it faster: the code the ports share, in `src/` (the game's logic, the river's generator, the objects' placement and collisions, the panel's characters, the sound driver and POKEY's samples). For each file: what is in it, each routine's job, who calls it and when, how it works, and what it costs (the Next's ticks, A / B as in [next/CODE.md](next/CODE.md)). What differs between the machines is under `ifdef NEXTBUILD` / `TSBUILD` / `PNBUILD`; each machine's own files are in [next/CODE.md](next/CODE.md), [tsconf/CODE.md](tsconf/CODE.md) and [pentagon/CODE.md](pentagon/CODE.md). The why behind the design is in [next/NOTES.md](next/NOTES.md) and [HANDOFF.md](HANDOFF.md); the plain-words picture in [docs/HOW_IT_WORKS.md](docs/HOW_IT_WORKS.md).

## The order in a frame

What is worked out when in a frame. This part is the same in all ports (`main_frame` in each port's river_raid.asm; a reset has its own short path, described there):

1. The snapshot for the picture, `read_input`, `prepare` (the tank and shell below the screen, lives, bridges, score).
2. `display`: `dh_lists`, `obj_off`, `dh_sprites` (`dh_pf`: the plane, bullets, missile and tank against the bank; `dh_pair`: the sprites against each other). Then for each object slot: `ds_obj` (its sprite, each port's own), `ds_edge_test` (touching the bank, for turning), `dh_obj` (hits with the bullet, shell and plane). The Pentagon's frame with no picture runs `collide`: the same without `obj_off` and `ds_obj`.
3. `build_sprites`: the plane, bullets, missile, the bank's decorations.
4. `main_loop`: `random_read`, `drive_tank`, `move_objects` (step, animation and turning by the touch flag from 2), then `fly_plane` (`crash` or `explode` by the collisions from 2, `steer`, `change_speed`, firing) or the explosion and a new life. Then `main_loop_end`: `move_missile`, `move_shell`, `scroll_river`. For each new river line `push_line`: `next_line` (`count_lines`, `change_island`, `move_bank`, `start_decoration`, `draw_line` with `place_object`, `scroll_objects`), then `render_line` draws the line into the picture.
5. `vbi`: `sound_driver` (the POKEY registers for the next frame), `bank_colour`, `scroller_step`, `random_step`, the frame counter.
6. `wait_frame`, then each port's own part (below), and back to 1.

The collisions of 2 are worked out on the picture already shown, and 4 reads them in the same frame. So it was on the Atari too: the hardware caught collisions while it drew the frame, and the game read them after.

Each port's own:

- **Next** ("The frame" in [next/CODE.md](next/CODE.md)): `wait_frame` polls the beam's line (208 NTSC, 220 PAL); `apply` makes it all live at once (Layer 2's scroll and colours, the sprites' attributes, the panel's tiles, the Copper's list); `pokey_frame` puts the frame's samples into the DAC's ring and its tones to the AY.
- **TS-Conf** ("The frame" in [tsconf/CODE.md](tsconf/CODE.md)): `wait_frame` HALTs until the frame INT below the panel; then `apply`, `panel_draw`, `snd_frame`. With the General Sound `apply` sends the card its registers, and `snd_frame` plays only the AY tones. With the Covox `snd_frame` makes the samples itself, and the line INT plays them ~320 times a frame.
- **Pentagon** ("The cycle" in [pentagon/CODE.md](pentagon/CODE.md)): a picture every 2 frames, or every 3 while 2 do not fit (`gf_extra`, `gf_mode`). `main_frame` HALTs, finishes the last frame (`gf_c`: `vbi`, the panel, the AY's sound), starts the next (`gf_a`: `read_input`, `prepare`; `collide`, the display's game part alone), draws the previous picture behind the beam with the interrupts off (`pic_draw`), then the rest of that frame and the whole next one (`gf_b`, `gf_c`; `gf_a`, `display` with the sprites' entries, `gf_b`).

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
| `read_input` | `main_frame` (not in test builds) | The keyboard (Q A O P, Space/M, Enter, G, H, CAPS + 1/2; on the Next and TS-Conf C and V, the palette: `pal_toggle`), Kempston 1 and 2 and the Mega Drive pad, into the Atari's stick, trigger and console bytes. T (on press) toggles `tm_show`, off: the fallback colour black. On TS-Conf and the Pentagon: no CAPS + 1/2, one Kempston for both players, no Mega Drive pad. CAPS + 3 the CPU's speed in turn: the Next's 28, 14, 7, 3.5 MHz (`cpu_down`), TS-Conf's 14, 7, 3.5 (`cpu_spd`). C on the Pentagon: colour or black and white (`colour_on`). | — |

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
| `move_objects` | `main_loop` | A26C–A2ED: the objects in the slots animate and move (ships and helicopters turn at the edge: the slot's edge flag from the display). | 1 200 / 2 300 |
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

## display_simple.asm: the objects placed, their collisions

As the C++ port's `collide` (its only display, on the branch `main`): no DLI. Each
object stands at its slot's y, cut to the river, and its collisions are plain geometry. What
it leaves: each object's two sprites in its slot's place (`ds_obj`), the collision results in
HIT and the slots' edge flags.

`display` (~4 500 / 8 700 of its own), one loop assembled twice (`DS_LOOP`): `display` and the Pentagon's `collide` (its frame with no picture: the same loop without the sprites' calls, `obj_off` and `ds_obj`; the C++ port's `collide`, its objects' rows drawn later by `drawRiver`):

1. `dh_lists` (the other sprites' descriptors), `dh_sprites` (HIT = $FF, then the other sprites with the bank and each other).
2. `.slot`, per slot from FIRST_SLOT: IY at the slot's kind (page 5: type, X, size at IY + 11, + 22, + 33, read there, no copies; its low byte the slot's number, `SLOT_KIND` starting a page), Y, the flags and the kind kept (C, D, E; `ds_flags`); the start = max(y, $5D); the first row = y + height[type] − start (≥ $80: gone above, the next); X = start + 3 (past 255: the end); rows = min(row + 1, 256 − X); `ds_rowp` the first row's byte; `ds_obj` (its sprites). The shape's first row is worked out in place (`ds_rowp`; the colours' row is not needed: the sprites' pictures carry them). The ROM's tables (height, shape) are read by 8-bit sums (`ROM_SHAPES` starts a page). An empty slot (kinds 0 and 1: the ROM's empty shape) is skipped whole: no sprites, no tests. No copy of the slot's number is kept: `ds_obj` and `ds_edge_test` read IYL.
3. The edge (P3PF) for kinds 8–$0D (IY + 0: helicopters, balloons, ships turn at it): `ds_edge_test`, then the slot's flags (bit 0); only where `move_objects` reads it in this frame (the object's alternate frames: (slot ^ FRAME_COUNT ^ SLOT_PARITY) bit 0 clear; awake, or every 16 frames, when one may be woken), and every frame while the object is cut at the river's end (`ds_cut`: the last one drawn; after it it is read as its last drawn frame left it); else the bit as it was (the C++ port's). The frame's part of that test (FRAME_COUNT ^ SLOT_PARITY, FRAME_COUNT's low 4 bits) is worked out once a call and put into the code (`.parity`, `.woken`).
4. Against the bullet, the shell (not a bridge) and the plane: `dh_obj`; a touch stores the slot (HIT_BULLET_OBJECT, HIT_SHELL_OBJECT, HIT_PLANE_OBJECT), so the last one down the screen stays. An explosion (kinds 2–6, its kind looked at before each `dh_obj`) is not tested: the game acts on none, and the original's one over an enemy let the plane through it (the C++ port's). An object whose last line is above all three's first lines (worked out once a call after `dh_sprites` and put into the code, `.lmin`) meets none of them: no test at all.
5. `.end`: `test_ghost` (test builds).

| routine | called | what and how | A / B |
|---|---|---|---|
| `ds_edge_test` | `display`, per object of kinds 8–$0D | A = $02 if a row's span (its first dot to its last) meets the edge on its line (the C++ port's `rowTouches`). The object rides with the river, so its lines stay the same: per slot `es_tab` (8 bytes, moved with the slots by `scroll_objects`, emptied by `place_object` and at a restart) keeps its last line's record, the narrowest water of gap 1 over its lines (the greatest start, the least end) and, looked for only when the box is not inside that, gap 2's, each with how many of its lines are in it (only the new ones, coming in at the top, are added), and its width (set by `place_object` from its size). Cut at the river's end (its first line the entry's first, its rows no more) the entry stays as it is: its lines are among the entry's, their narrowest gaps no wider (gap 2's only if it has all of them, else made again from the lines seen). The box (X to X + the width; none past clock 255) inside either: no edge on any line, at once. Else per row against the line's water gaps (`eg_*`, the line's index stepping by one); inside one, the next row; after a row inside the second gap the next rows try it first (`.row2`). Else the row's first and last dots (the row's byte: `ds_rowp` less the rows gone) (`edge_lo`/`edge_hi` scaled by the size, plus X) against the line's numbers (`ln_edge`), no dot by dot. | 2 000 / 6 300 |

## display_hits.asm: the collisions as geometry

No collision registers and no reads: a collision counts if it happens anywhere on the
sprites' rows. Five other sprites are described by 9-byte descriptors in `dh_desc` (what stays copied from `dh_template` once at the start, `dh_init`; `dh_lists` fills in the rest each frame): the rows' base (low, high), the end of its rows (the line after the last; past 255, 255), x, size,
sprite number, first line, rows, clock width (`DH_SIZE` = 9; `DH_SHELL`,
`DH_TANK`, `DH_PLANE`, `DH_MISSILE`, `DH_BULLET`). A row of line L is the byte at base + L:
the ROM's shape for the frame (base = its address − the first line, `dh_shape`, `dh_base`);
the missile's and the bullet's rows are their dots already (`dh_mrow` $C0, `dh_brow` $80: the Atari's player-missile memory's masks, which kept the missiles sharing a byte apart, are not needed), so no row is masked or turned. After a reset (`pm_empty`, until the next `prepare`) no rows. An empty frame (the ROM's empty shape at $B900: the plane in attract, no tank) has no rows (`dh_shape`) and touches nothing: `dh_pf` and `dh_pair` return at once.

| routine | called | what and how | A / B |
|---|---|---|---|
| `dh_lists` | start of `display` | The descriptors' rows, positions and bases; then each one's end (field 2). | 1 300 / 1 300 |
| `dh_sprites` | `display` | HIT = $FF (by words), then HIT 0 where: the tank meets the edge (P1PF; only the tank on the bank road, `TANK_FIRES` bit 7: the one on a bridge never reads it), the plane the bank (P2PF), the missile and the bullet the bank or the edge (M0PF, M2PF): `dh_pf`; the plane and the shell (P2PL bit 0), the missile and the plane (M0PL): `dh_pair`. | |
| `tk_edge` | `dh_sprites` | The tank's touch of the edge kept while it stands: by its X (`tk_result`: its kind's first row that touches, + 1, or $FE none), on the same lines of the river (it rides with it), the same picture. Cut at the river's end (its top rows seen, the rest on no line: none there) it touches if that row is seen; cut at its start not kept. Else `dh_pf` (the row that touches from its B'). | |
| `dh_pf` | `dh_sprites`, `tk_edge` | In page 12 on the Next (`dh_pf.asm`). An empty sprite (no rows): nothing. A: 1 the tank (the edge: on a bank's gap and not inside the water), 2 the plane (the bank: not inside a bank's gap), 3 the missile or the bullet (either: not inside the water; B their dots' table). The missile's and the bullet's rows are all the same: their row's dots as a box against the water on every line (`DH_GAP1`), and that is the answer. The plane's and the tank's: first the box against the gaps on all the sprite's lines at once (the tank's bank gaps kept while it rides with the river, `tk_cache`; the bank first, the tank being mostly on it), inside on every one: nothing; else line by line from the line where it left them, a short loop of each one's own (`.lp`, `.lt`: the rows in HL', B', the line's record in B, X in C): the row's first dot and past its last (`edge_lo`, `edge_hi`, plus X, 8 bits, not cut to the playfield) against the line's gaps; the C++ port's `rowTouches`. NZ at the first touch. | 2 300 / 4 900 |
| `dh_pair` | `dh_sprites` | NZ: two sprites' rows meet: `hit_setup` on their boxes (IX: any size, the missile's double; IY: single), then on the lines both have their bits into `hit_test`: IX and IY pointing at the two rows (IX, IY spent). | |
| `dh_bits`, `dh_end` | `dh_obj`, `dh_lists` | Sprite IX's bits on line A: the row's byte, at the top already (Z: none); the line after its last row (`dh_lists` puts it in field 2 once a frame). | 70 / 60 |
| `dh_obj` | `display`, per object (bullet, shell, plane) | NZ: sprite IX touches the current object's rows (`ds_rowp`, from the line of X = `ds_counter`, `ds_rows` of them, at the slot's X and size: IY + 22, + 33). The lines both have first (`ds_l1`, `ds_l2` from `display`, the sprite's end: most objects share none with it), then `hit_setup` on the object's box (8, 16 or 32 clocks) and the sprite's; per line the object's row byte (zero: the next) and the sprite's bits into `hit_test`. | 300 / 800 |
| `hit_setup` | `dh_obj`, `dh_pair` | Z: the boxes (A from B, C wide, size A; B from D, E wide) do not meet; else `hit_test` set for them: B's byte shifted right D = (B's X − A's X) & 7 (pages `HT_LO` + D and `HT_HI` + D; D = 0: `HT_IDENT`, `HT_ZERO`), A's bytes K and K + 1 (K = that difference >> 3: the byte itself, `ov_exp2`'s or `ov_exp4`'s pages, past them `HT_ZERO`). No cut to the playfield: the sprites stay on it (the ghost's plane is held to clocks 33–215). | 100 / 300 |
| `hit_test` | `dh_obj`, `dh_pair` | NZ: A's byte L and B's byte C meet: four lookups and ANDs, nothing worked out (~100 ticks). | |
| `hit_init` | `tv_setup` | The tables in the Atari's RAM nothing else uses: zeros at $0A00, a byte as it is at $1800, shifted right D at $1100 + D × 256 and what it leaves for the next byte at $1800 + D × 256 (D 1–7); `start_attract` leaves them. | once |

## display.asm

`RIVER_FIRST` and `display_simple.asm`. The old cycle model of the DLI (the C++ port's Beam)
is gone: the C++ port is the reference the checks compare with.


## panel.asm (page 6): the panel's characters

| routine | called | what and how |
|---|---|---|
| `panel_put`, `panel_put_de` | the panel's writers | A character into the panel at HL (DE): nothing if it is there already; else written and its position listed in `pf_dirty` (60 or more: all). |
| `panel_colours` (`panel_colours.asm`) | each port's panel code | The panel's colours this frame (DLI B67F-B6AA): E the player's (0 PF0; 1 PF1, player 2 once a plane of the game is lost: PF2 $8E then), D the colour blinking off (E while the plane waits or the river refills, not in the attract mode, in the frames whose bits 5-4 of $18 are 0; else $FF). |
| `print_bcd` | `show_score`, `show_other_score`, `show_high_score`, `show_bridges`, the game over | B BCD bytes at HL as digits at DE, '0' = C, leading zeros blank; nothing in the attract mode. Per place (score, high or other score, bridges, other bridges) it keeps the digits' base and the bytes it printed (`pb_cache`) and returns at once when they are the same. |
| `show_lives` | `prepare` and others | The lives' symbols; nothing when their number is the one printed last (`sl_last`). |
| `pb_forget` | `start_attract` | The numbers printed last forgotten (all printed again). |

The places that overlap forget each other's: the lives and the other player's bridges, the
game-over text in the lives' place.

## sound.asm: the sound driver and POKEY's samples

| routine | called | what and how | A / B |
|---|---|---|---|
| `sound_driver` | `vbi` | B2A5–B3D8: the original's driver: channel 1 the start beep, event sounds, the low-fuel beep or the engine; 2 an explosion or the missile; 3 firing or a bonus life; 4 the shell. Writes POKEY's AUDF/AUDC (`pokey_audf`, `pokey_audc`). | 770 / 930 |
| `sound_init` | `restart` | The DACs on (NR $08), the ring and channels quiet, `sound_init7` (page 7: the AY, POKEY's tables, the DMA programmed), then, page 12 mapped back, the DMA enabled ($87) at the frame's line (`wait_frame`): its samples stand to the frames the same way however long the start took. | |
| `pokey_frame` | `main_frame`, right after `apply` | The samples of the frame now shown (as TS-Conf's). At 3.5 MHz (`cpu_down` 3) none: `pn_frame`, all the sound on the first AY (`ay_one.asm`; the ring quiet once, the AYs quiet on the way in and out: `pn_leave`). Else `ay_frame` (the pure tones to the AY, out at once; all four there: the ring made quiet once, `snd_idle`, and done), then how many: where the DMA is (its address read back), up to `SND_LEAD` (640, 2 frames) ahead, at most `SND_CAP` (700); if the DMA has passed them, from where it is. Then: `snd_fill` (the stretch to 0), each channel not on the AY: volume × the frame's gain (`snd_gain_set`: 8, or 7–4 when the volumes add up past 31, `mul d,e`) as a constant level (volume only, or AUDF ≤ 4: half) or `pk_channel` (its turns as + and − into the ring), then `snd_sum` (the running sum makes the levels). Pages 14–15 at $0000 meanwhile (the 17-bit counter). | 1 400 / 1 500 |
| `snd_fill` | `pokey_frame` | DE bytes of A from HL in the ring (two stretches at the wrap), each by PUSH from its end down (SP saved). | 2 800 / 2 400 |
| `snd_sum` | `pokey_frame` | The running sum over DE samples: `add a,(hl) / ld (hl),a / inc l`, 8 unrolled, entered at the right point for the remainder (self-modified `jp`), page by page in the ring. ~8 400 ticks for ~270 samples: about 31 a sample. | 8 600 / 7 300 |
| `snd_gain_set` | `pokey_frame` | `snd_gain`: 8 a volume step, or the most that keeps the levels at 255 or below when the DAC's channels' volumes add up past 31 (7 to 36, 6 to 42, 5 to 51, else 4). | ~150 |
| `sound_random` | `sound_driver` | RANDOM for a noise's pitch (not `random_read`, which the checks count). | |

The ring: 1024 bytes at $7C00 (page 12), 1K-aligned, sent to port $DF by the zxnDMA in
burst mode with prescaler 55 (15 909 Hz), restarting at its end. Levels 0–240.

## sound_pulses.asm, sound_handlers.asm: one channel's turns

| routine | called | what and how | A / B |
|---|---|---|---|
| `pk_channel` | `pokey_frame`, per channel with AUDF ≥ 5 | Sets up: the volume's partial values (× 0–3 of 4, for a turn inside a sample), the period's steps for the 4- and 5-bit counters (`snd_mod15/31`), the period as samples and ticks × 64 patched into the loops; the first pulse (`CH_D`, `CH_F`); K = pulses this frame (a 12-bit division, unrolled: the ticks are below 4 × SND_CAP < 4096; on the TS-Conf's Covox read from a table instead, `DIV_TABLE`); then the loop for its kind. | 1 200 / 2 800 |
| `pk_tone` | `pk_channel` | A tone: the output turns at every pulse. | |
| `pk_noise` | `pk_channel` | Noise: the 17-bit counter's bits in turn (mapped at $0000), a byte's turns at once: its bits xor the bits before them (the first against the output), shifted out of C (the alternate registers only for the next byte) a pulse, a set bit above them taking the next byte; D what the next turn adds (C off, −C on). Turns at the sample's start (no part over two samples). | 3 900 / 10 800 |
| `pk_g4` | `pk_channel` | The 4-bit counter let through by the 5-bit (AUDC 010: the helicopter's missile): both counters as one number m (`g4_crt`: m = b + 31 ((e − b) mod 15)), a pulse m + s, `g4_tab` per m ($FF not let through, else the bit); a loop for the output off (a 1 turns it) and one for on (a 0), going on in the other at a turn; the counters back from m at the end. Turns at the sample's start. | 0 / 1 200 |
| `pk_other` + `pk_handlers` (`adv31`, `adv15`) | `pk_channel` | The other kinds through handlers. | |
| `pk_on`, `pk_off`, `pk_part*` | the loops | A tone's or the rest's turn at a pulse: the sample gets the change less the part before the turn, the next sample that part (no buzz from whole samples; the noise and the missile turn at the sample's start instead). | |
| `pk_done` | the loops | The rest of the frame's ticks into `CH_D`, `CH_F`, the output kept. | |

## ay_tones.asm: the pure tones on the AYs (all ports)

| routine | called | what and how | A / B |
|---|---|---|---|
| `ay_tables` | the start | N's fraction by AUDF into the port's `ay_fpal`, `ay_fntsc` (256 bytes each): round((AUDF + 1) × f / 256), f 116 PAL, 108 NTSC; N = 3 (AUDF + 1) + it (= (AUDF + 1) × 3.454 / 3.422). | once |
| `ay_frame` (macro `AY_FRAME KEEP`) | `pokey_frame` (Next), `snd_frame` (TS-Conf), `gf_c` (Pentagon) | Each port makes it after its channels' places (KEEP 1: one chip, POKEY's 2 and 4 on one AY channel, 2 first). The mixers $3F (each of `AY_X1`–`AY_X4` once), then each POKEY channel playing a pure tone (AUDC bits 7-4 1010 or 1110), unrolled (`ay_c1`–`ay_c4`, macro `AY_CH`): its AY channel's period from the table, the volume by `ay_vol`, the mixer's tone bit, its bit in `ay_mask` (the DAC or the card leaves it out); else volume 0. Then `ay_done`: the port's `ay_out`, only the registers the four channels use (15 on the Next, 14 on TS-Conf, 10 on one AY). | 600 / 600 |
| `ay_off` | sound off, the start | All the chips ($FF down to `AY_LAST`) quiet: mixers $3F, volumes 0. | |
| `ay_vol` | `ay_frame` | POKEY's linear volume to the AY's nearest (the Next's YM table; from 8, the game's usual, the top). | |

Each port says which AY channel each POKEY channel is and where its registers are in `ay_regs` (`AY_Pn`, `AY_Vn`, `AY_Xn`, `AY_Bn`): `src/next/sound_ay_run.asm`, `src/tsconf/sound_ay.asm`, and for one AY `src/ay_one.asm`.

## ay_one.asm, sound_ay_noise.asm: all the sound on one AY

The Pentagon's sound, and TS-Conf's (on the Covox) and the Next's at 3.5 MHz, where there is no
time for samples (there in module `pn`, beside the port's own AY code; its first chip).

| routine | called | what and how |
|---|---|---|
| `ay_frame` | as above | `AY_FRAME 1`: POKEY's 1 on A, 3 on C, 2 and 4 on B (2 first); then `ay_noise`. |
| `ay_noise` | `ay_done` | POKEY's noise (AUDC bits 7-4 1000: its 17-bit counter) as the AY's noise (period 31) through a low tone of 16 × (AUDF + 1), both on in the mixer (the noise only while the tone is high): 1's on A (the engine, a crash), 2's on B (an explosion), else 2's 4-bit counter (0100: the missile) as a tone of 27 × (AUDF + 1) with the noise, else 4's (the shell's burst) when 2 is not a tone there. Then `ay_out`. |
| `ay_out` | `ay_noise` | The 10 registers used, each only when not as on the chip (`ay_shown`). |
| `ay_resend` | the start, the way into 3.5 MHz | None shown: every register out. |

## The machine-side code the ports share

What the ports did each their own way but alike is one file now, included by each port in the
page where it has room (the shared code may sit in any page); what a port does its own way it
gives as a routine of the same name (a hook), not by `ifdef`:

| file | ports | what |
|---|---|---|
| `vars_shared.asm` | all | the shared code's variables in one block (the Pentagon's in the Atari's RAM's page 4, $6400: the game never uses it, and no bank switches there) |
| `macros.inc`, `tables.inc` | all | small repeated pieces as macros: `TM_COLOUR`, `RL_N` (a line's 8 numbers), `RND_START`, `RESTART_CLEAR`, `L2_WAIT`, `SHOW_FRAME`, `PF_DIRTY`, `TEXT_X0`, `PN_ENTER`, `AY_FIRST`, `BULLET_DE`, the samples' makers' `SND_AHEAD`, `SND_N`, `SND_SUM`, `SND_W_NEXT`, `SND_CHANNELS` (the Next's level by `NEXTBUILD`); the page-sized tables' groups (`OV_TABLES`, `EG_TABLES`, `BG_TABLES`, `EDGE_TABLES`, `SND_TABLES`), each placed where a port has room |
| `checks.asm` | all | what the checks set and read (`rnd_init` … `test_ghost`) |
| `lz_unpack.asm` | all | `lz_stream`: a stream of `lz_pack.lua`'s from HL to DE, up to BC |
| `lr_msg.asm` | all | the no-cartridge message (`lr_lines`; each port's `lr_msg` sets its screen and falls into it) |
| `dh_tables.asm` | all | the collisions' tables (`ov_exp2`, `ov_exp4`, `edge_lo`/`edge_hi`, `edge2_*`) |
| `game_frame.asm` | Next, TS-Conf | a game's frame (the Pentagon's `gf_a`, `gf_b`, `gf_c` are its parts) |
| `pics.asm`, `vars_pics.asm` | Next, TS-Conf | the objects' and players' pictures from the ROM's shapes (`obj_pics`, `op_index`, `pl_frames`, `obj_lookup`, `op_row`, `dp_widths`; the port's `op_start`, `op_draw`, `op_pal`, `pl_write`, `dp_one`) |
| `pl_sprites.asm` | Next, TS-Conf | the players' sprites in `drawRiver`'s order (`pl_sprites`, `pl_pattern`; the port's `pl_sprite`) |
| `line_bank.asm` | Next, TS-Conf | the bank's colour by line (`line_bank`, `bank_init`; the port's `bank_new`, `bank_done`) |
| `char_sets.asm`, `ds_obj.inc` | Next, TS-Conf | the character sets' copy at the start; `ds_obj`'s line and picture (`DS_LINE`, `DS_PIC`) |
| `pokey_make.asm`, `snd_sum.asm`, `pokey_ch.inc` | Next, TS-Conf, the General Sound's program | POKEY's counter and tables (`poly_make`, `tables_make`, `snd_tables_init`), the levels' sum, a channel's fields (`CH_*`) |

Before moving a table, see how it is read: some code takes its page alone (`cr_body`'s
`ld h,high cr_masks / ld l,d` needs it from a page's start) or counts on two tables side by side
(the Next's `sound_init` clears `pokey_audf`, `pokey_audc` and `snd_ch` at once); both are
asserted now.

## Includes

- `vars.inc`: the Atari RAM addresses of the game's variables (the original's names).
- `palette.inc`: the Atari palette as Next colours (made by `src/next/tools/mkpalette`).
- `random.inc`: the RANDOM step's columns (`src/next/tools/mkrandom`).
- `font.inc`: the OS font (`src/next/tools/mkfont`, AltirraOS's, with its notice).
- `poly.inc`: POKEY's 4- and 5-bit sequences (`src/next/tools/mkpoly`); the 17-bit one the program makes at the start (`poly_make`).

## Conventions worth knowing before changing code

- **Self-modifying code** is common in hot loops: patched immediates and jump targets (`ds_edge_test`'s `.ex1/.ex2`; `dh_pf`'s `.q/.bx0/.bx1/.tb3`; `snd_sum`'s `.jp`; `pk_*`'s `.pf/.pq`). A variant must be checked byte by byte (a leftover `add a,a` once doubled the sound).
- **Unrolled entry points**: `snd_sum` jumps into the middle of a `rept` block for the remainder.
- **Tables are page-aligned** so that `ld h,high table / ld l,index` is the lookup: `edge_lo/edge_hi`, `edge2_lo/edge2_hi`, `obj_head`, `ov_exp2`/`ov_exp4`, `eg_*`, `bg_*`, the palette.
- **The checks**: after any change, `nxcheck` compares the state, each river line in Layer 2 with the C++ port's line's shores, the bank colour per line, the Copper's list and memory, and the whole picture of every frame, against the C++ port. The full set takes ~25 minutes on 2 cores (HANDOFF.md, *Method*). A failed assembly leaves the old pages: check the build output first.
- **A rewrite** is quickest made sure of by a test build that runs the new way beside the old one every frame and counts where they differ (done for the collision rows, the placement, the cursors), then dropping the old.
