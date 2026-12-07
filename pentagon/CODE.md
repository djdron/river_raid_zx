# The Pentagon port's assembly source, file by file

English | [Русский](CODE.ru.md) | [Українська](CODE.uk.md) | [Deutsch](CODE.de.md) | [Polski](CODE.pl.md) | [Italiano](CODE.it.md) | [Español](CODE.es.md) | [中文](CODE.zh.md) | [日本語](CODE.ja.md)

For Z80 programmers who want to read the Pentagon port's code or make it faster. The game
itself (its logic, the river's generator, the objects' placement and collisions, the sound
driver) is the code all the ports share in `src/`; [../CODE.md](../CODE.md) describes those
routines, and this document only says what differs here. What is the Pentagon's own, in
`src/pentagon/` (the picture drawn behind the beam, the river lines' code, the sprites, the
panel, the AY's tones, the start from a TR-DOS disk), is described here routine by routine,
with what it costs. The overview is in [README.md](README.md), the why in [NOTES.md](NOTES.md).

## The Pentagon beside the Next and TS-Conf

| | ZX Spectrum Next / TS-Conf | Pentagon 128 |
|---|---|---|
| CPU | 28 / 14 MHz | Z80 at 3.5 MHz, 71 680 ticks a frame, no contention |
| The frame | a game's frame each frame, the picture made live at once (`apply`) | 2 game frames a picture: HALT, the work, the picture drawn behind the beam with the interrupts off (`main_frame`) |
| Memory | 8K or 16K slots anywhere | $4000 bank 5 and $8000 bank 2 fixed; only $C000 changes (`BANK n`: $7FFD's value put out in place) |
| The river | hardware-scrolled colour layer, a new line written into its row | the Spectrum's screen, black and white: each line made once into code that pushes its 30 bytes (bank 3); a picture runs 160 of them |
| The bank's colour by line | a palette entry per colour | none: black, the edge every other dot, the water white |
| Sprites | hardware sprites | put over the river by OR / XOR, their pictures made wide and moved at the start (banks 7, 6) |
| The panel | the tilemap / tile layer 1, the scrolling line, the logo | the 3 rows of characters in the screen's rows 160-191, written when they change; no scrolling line, no logo |
| Sound | POKEY emulated (DAC, General Sound, Covox), the tones on the AY(s) | the pure tones on the AY only |
| The cartridge | esxDOS / the SD card | TR-DOS: RIVERRAI.D on drive A or B |
| Tools | `nxcheck`, `tscheck` | `pncheck` (Xpeccy+'s Pentagon core), `tools/over.py`, `tools/slow.py`, `tools/beam.py` |

## The numbers

Ticks at 3.5 MHz; a picture has 2 frames, 143 360 ticks. `pncheck`'s `the work` is the
ticks not halted a frame: ~56 900 in the attract mode, ~58 600 for the made-up player from
bridge 80, ~59 400 at `-stress` from bridge 80. The slow pictures (taking 3 frames) of the
made-up player from bridge 5, unable to crash (`PNOVER=file`, then `tools/over.py file
build/test.sym`): ~151 700 ticks a picture.

| routine | ticks | file |
|---|---|---|
| the lines' code (the river's rows) | 38 100 | (bank 3) |
| `spr_draw` | 18 000 | render_init |
| `dh_pf` | 9 500 | dh_pf (shared) |
| `display` | 9 900 | display_simple (shared) |
| `cl_line` | 6 900 | render |
| `rl_run` | 6 800 | render |
| `ds_edge_test` | 5 800 | display_simple (shared) |
| the blocks between rows (`pp_rows`) | 4 500 | (bank 5) |
| `sp_set` | 4 300 | sprites |
| `move_objects` | 3 000 | game (shared) |
| `pic_sort` | 2 700 | render |
| `rl_make` | 2 400 | render |
| `dh_lists` | 2 200 | display_hits (shared) |
| the wait before the picture (`main_frame`) | 2 200 | river_raid |
| `ds_obj` | 1 800 | sprites |
| `rl_draw` | 1 600 | render |
| `sound_driver` | 1 500 | sound (shared) |
| `ay_out` | 1 200 | sound_ay |

(`over.py` names a routine by the nearest global label below the address; the code in bank
3 is "the lines' code", that in the blocks "(pic_draw blocks)". The start's work counts in the
first picture: leave it out.)

## Memory while the code runs

| address | bank | what |
|---|---|---|
| $4000-$5AFF | 5 | screen A |
| $5B00-$5C00 | 5 | the IM 2 table (257 bytes of $5C), the INT's JP at $5C5C |
| $5C01-$5EEF | 5 | `rl_mask2`, `rl_mask` (in `rl_buf`'s page), `rl_buf`, the variables, `ay_fpal`, `pl_trim`, `spr_tab` (at $5E00), `bl_tab`, `sd_order`, `sd_rows` |
| $5F00-$5FFF | 5 | the stack |
| $6000-$7FFF | 5 | the Atari's RAM ($0000-$1FFF of it); in its holes `ln_lo`, `ln_hi` ($0100, $0200), `rl_dots` ($0300), `ov_exp4` ($0600), the collisions' tables (HT, $0A00, $1000-$1FFF), `pp_rows` ($0B00-$0FFF) |
| $8000-$8A2B | 2 | the program: the frame, the picture, the variables; `ov_exp2` at $8800 |
| $8A2C-$9DFF | 2 | the start's code and tables (`S1_ODD`, `D3`, `S1_EVEN`): free once it has run |
| $9E00-$9FF1 | 2 | `spr_draw`, copied there at the start |
| $A000-$BFFF | 2 | the cartridge; its data used from $B48D |
| $C000-$FFFF | 0 | the game (to $ECF6), the line tables (`eg_*`, `bg_*`, `edge_*`, ...), the variables, `pn_font` (the start's only) |
| $C000-$FEFF | 3 | the river lines' code (the ring) |
| $C000-$F8FF | 7 | `sm_map1/2/4`, the objects' pictures `o1`, `o2`, `o4` |
| $C000-$EAEF | 6 | `pn_wfont` (the panel's characters made wide), the players' pictures `pl`, `pl_missile` |

Banks 1 and 4 are free, and so are $F900-$FFFF of bank 7 and $EAF0-$FFFF of bank 6.

## The cycle

`main_frame` (river_raid.asm):

1. `EI`, `HALT`: the cycle starts at an INT; the INT only ends the HALT (`irq`: `RET`, the
   interrupts left off).
2. `gf_c` of the last picture's frame (after the first cycle, `gf_due`): `vbi`, `pn_frame`,
   `ay_frame`, `step_done` (the checks compare the game there).
3. `gf_a` of the next frame (`spr_on` 0): `read_input`, `prepare`, `display`, `display_done`.
4. A picture ready (`pic_phase`): `pic_sort`, the wait, `pic_draw`. The wait: (24 000 −
   9 500 − 1 750 × the sprites) ticks, 2 500 more for an all-black picture, none below 0; 26
   ticks a step. In a reset's frame (`gf_busy`) no sprites are counted.
5. `gf_b` (`main_loop`, or during a reset `clear_layer2_page` and `finish_reset`) and `gf_c`.
6. The next picture's frame (`spr_on` 1): `gf_a` (its `display` sets the sprites' entries,
   `display_done` the top line `rd_top` and the players' entries), `gf_b`; `pic_start`.

## The shared files (`src/`)

The same for all the machines but where `PNBUILD` says:

- `river_gen.asm`: `dl_deco` calls `pn_deco` (a decoration's row into the line's picture).
- `spans.asm`: `spans_clear` calls `img_clear` (every line's code black).
- `play.asm`: `read_input` as TS-Conf's (no CAPS + 1, CAPS + 2, second Kempston, Mega Drive pad);
  its CAPS + 3 does nothing here.
- `game.asm`: `tm_colour` writes the border (port $FE).
- `vars.inc`: the Atari's RAM at $6000 (`ATARI_BASE`), `TEXT_LO` moved up into it.

## river_raid.asm: the start, the cycle, the INT

| routine | called | what and how |
|---|---|---|
| `start` | RIVERRAI.C, after `unpack` | `load_rom` (the disk builds), DI, screen A's attributes black, the border black at an INT, the stack, IM 2; `init_tables`, `screens_init`, `shapes_make`, `spr_install`, `pp_make`, `rl_masks`, `pn_init`, `pn_widen`, `pd_init`, `ay_tables`, `ay_off`, RANDOM's seed, then `restart`. |
| `restart` | `start`, a reset | `tv_setup`, `img_clear`, the variables, `start_attract`; falls into `main_frame`. |
| `main_frame` | — | The cycle above. |
| `gf_a`, `gf_b`, `gf_c` | `main_frame` | A game's frame in three parts (the Next's and TS-Conf's `main_frame` but their pictures): the start to the display, the main loop, the rest. `gf_busy`: the frame's reset path, taken in `gf_a` and kept for `gf_b`. |
| `irq` | the INT | `RET` (`irq_copy`, the same: for the checks). |
| `clear_layer2_page` | `gf_b` during `busy` | TS-Conf's two frames of a black picture, counted down (`l2_clear`, `l2_wait`): `pic_start` draws them black. |
| `BANK n`, `BANK_BC n` (macros) | everywhere | Bank n at $C000: `LD A,n | ROM_48` / `LD BC,$7FFD` / `OUT (C),A` (BANK_BC keeps BC). |

## render.asm: the river's lines, the picture, the panel

| routine | called | what and how | ticks |
|---|---|---|---|
| `display_done` | `gf_a` | In the picture's frame: `rd_top` = `span_top`, `spr_players`. | |
| `img_clear` | `spans_clear` | Every line's code `black_code`, the ring from its start. | |
| `render_line` | `push_line` | `rl_make` (bank 0 in: the line's numbers), then bank 3 in for `cl_line`, bank 0 again. | |
| `rl_make` | `render_line` | The line's 8 numbers (its water's and bank's gaps: `eg_*`, `bg_*` at `span_top`) into `rl_n`; its patterns by its place's last 2 bits (`drot`: bank, edge, water); `rl_draw` into `rl_buf`; a decoration's row (`pd_on`: `pn_deco` set it) over it through `rd_c0`-`rd_c3` (their constants set for the line: what the bank, the edge, black change in the water's pattern). | 1 200 a line |
| `rl_draw` | `rl_make` | The line's 30 bytes in one pass from the left: the bank, the edge's 4 clocks either side of each water gap, the water, each run up to its end (`rl_run`). | |
| `rl_run` | `rl_draw` | A run of one pattern from the last one's end to clock A (`rl_dots`: its dot): the first byte under a mask (`rl_mask`, `rl_mask2`), the whole bytes between by a jump into an unrolled fill (`.fill`, 2 bytes of code a byte), the last one's dots kept for the next run. | |
| `cl_line` | `render_line` | The line's code at the ring's next place (from the start where the longest would not fit), its place into `ln_lo` / `ln_hi` by its number. From the right: the word in DE: `PUSH DE`; $FFFF: `PUSH BC`; else `LD DE,nn` / `PUSH DE`; then `LD HL` with the line before's code, `JP (IY)`. | 3 500 a line |
| `row_addr` | the panel, `pp_make` | Row B's first river byte in screen A. | |
| `pic_start` | `main_frame` | All black (`pc_black`: the reset's two frames, the colours off) or not; `pc_code` the second row's line's code (`ln_lo` at `rd_top + 1`, or `black_code`); `PIC_READY`. | |
| `pic_sort` | `main_frame`, before the wait | The sprites' entries that are on, by their first rows (an insertion, stable), into `sd_order`, then $FF; their rows in `sd_rows` (32 on), how many at `sd_order + 31` (for the wait). | 2 700 |
| `pic_draw` | `main_frame` | Bank 3 in; the top row black; BC $FFFF; the stack kept; `JP pp_rows` (row 1's block); at `pp_end` the stack back, `spr_draw`, bank 0. The first picture sets screen A's attributes (`screen_attrs`). No sprites over an all-black picture; after it a loop to past a frame (`PIC_BLACK_PAD`), so that it passes the next INT too. | 43 000 |
| `black_code` | `pic_draw` | 15 `PUSH BC`, `JP (IY)`: a black row. | |
| `char_put` | `pn_char` | Panel position A's character, glyph L: its rows' 12 dots (`pn_wfont`, bank 6 in) at its byte in screen A (an odd one from a byte's middle), 8 rows. | |
| `needle_put` | `pn_frame` | The fuel's needle (3 dots, 10 rows) at clock A by OR. | |
| `screen_attrs` | `pic_draw` | The attributes: the river's and the panel's columns white paper, black ink, the rest black. | |

The sprites' pictures' places (`SHAPES_FROM`, `O1_N`, `O2_N`, `O4_N`, `PL_N`, `SPR_BANK`,
`PL_BANK`, `sm_map*`, `o1`, `o2`, `o4`, `pn_wfont`, `pl`, `pl_missile`) and `sd_list`'s are
here too.

## render_init.asm: the start's work, and spr_draw

| routine | called | what and how |
|---|---|---|
| `screens_init` | `start` | Screen A's bitmap cleared (its attributes black until the first picture). |
| `shapes_make` | `start` | Bank 7 in. The tables: `S1_EVEN`, `S1_ODD` (a byte's 8 dots as 12, by the first clock's parity), `D3` (each dot 3). The objects' rows marked in `sm_map1/2/4` by type (their kinds, both ways, and the explosions'); `.map` gives each marked row its j and makes it: `.s1` (`.single`: both parities, 8 shifts: `o1 + 3 j` in 16 blocks of `O1_N` × 3), `.s2` (`o2 + 4 j`), `.s4` (`o4 + 7 j`: `ov_exp2`'s two bytes, D3's of each), each by `.moved` (the bytes, then 7 times one dot more to the right). Bank 6 in: `pl_make`, the missile (`pl_missile`, 8 × 4 bytes), the bullet's row (`bl_tab`, `.bl8`). |
| `stretch` | `shapes_make` | A byte's 8 dots, each as wide as a list says, into 24 bits. |
| `pl_make` | `shapes_make` | The plane's 10 frames, the tank's 8 and the shell's 7 (the cartridge's shape pointers): each frame's rows from the first not empty to the last made moved into `pl` (one after another, k from 0, `.single`); in `pl_trim` the first's k, the empty rows above, the rows. |
| `pp_make` | `start` | `pp_rows`: rows 1-159, 8 bytes each: `LD SP` with the row's end in screen A, `LD IY` with the next block (the last's `pp_end`), `JP (HL)`. |
| `rl_masks` | `start` | `rl_dots` (a clock's dot), `rl_mask`, `rl_mask2`. |
| `pn_widen` | `start` | The panel's 64 characters (`pn_font`) 12 dots wide into `pn_wfont` (bank 6). |
| `spr_install` | `start` | `spr_draw` to $9E00 (past the start's tables). |
| `spr_draw` | `pic_draw` | Per entry in `sd_order`: its row's address in screen A worked out in place; its fields (`spr_tab`, a page); an object's picture: bank 7 in, `.place` (its map's j, then `o1 + 3 j` by the parity and the shift, `o2 + 4 j`, `o4 + 7 j` by the shift: the tables `.t1`, `.t2`, `.t4`); a player's: bank 6 in, the picture from its entry. Then by its width: `.w3` (3 bytes by OR), `.x3` (3 by XOR), `.w4`, `.w7`, `.b1` (the bullet: its 3 bytes from the entry, every row); a line down (`SD_ROW`). |

## sprites.asm: the sprites' entries

An entry (8 bytes, `SE_*`): its first row on the river ($FF: off), its rows, its byte, its
shift (0-7), the bullet's, its width (3, 4, 7; 1: single by XOR; 2: the bullet), its picture
(an object's: its row and size; a player's: the address in bank 6). `SPR_N` = 16: 11 slots, 5
players.

| routine | called | what and how |
|---|---|---|
| `obj_off` | `display` | In the picture's frame: the slots' entries off. |
| `ds_obj` | `display`, per object | Its entry: the row (`ds_rowp`), its size's map (0, 1, 2), the width (3, 4, 7), `sp_set`; a jet's by XOR (`sp_xor`). |
| `spr_players` | `display_done` | The players' entries: the plane (its frame by `pl_trim`), the bullet (8 rows; its row from `bl_tab` into the entry), the tank (XOR), the helicopter's missile, the shell. |
| `sp_set` | `ds_obj`, `spr_players` | The screen's dot (the river's: 8 + k + (k + 1) / 2, k = X − 48), its byte and shift; a single's parity (+4); the rows above the river left out, none past it; a player's picture: `pl + (8 p + s) PL_N 3 + 3 k`; the missile's `pl_missile + 4 s`. |

## panel_pn.asm: the panel, the decorations

| routine | called | what and how |
|---|---|---|
| `pn_init` | `start` | The panel's character set as the game builds it at $0800 (the OS font and the cartridge's symbols) into `pn_font`; all of it to be drawn. |
| `pn_frame` | `gf_c` | The changed positions (`pf_dirty`), or all of them 10 a frame (`pn_rest`); the needle where the fuel is now. |
| `pn_char` | `pn_frame` | A position's character code to its glyph, `char_put`. |
| `pn_deco` | `dl_deco` | A decoration's row on the line being made (its byte, width, bitmap) for `rl_make`. |
| `pd_init` | `start` | Per byte of a decoration's 4 clocks: its 6 dots' black, bank and edge masks (`pd_black`, `pd_bank`, `pd_edge`). |

## sound_ay.asm, load_rom.asm, unpack.asm

- `sound_ay.asm`: the AY's registers for `ay_tones.asm` (one chip: POKEY's 1 on A, 3 on C, 2
  and 4 on B, 2 before 4); `ay_out` (the 10 registers used), `ay_off`; `ay_fpal`, the tones' table.
- `load_rom.asm`: the cartridge through TR-DOS (#3D13): drive A, then B; the catalog read into
  the Atari's RAM's place, RIVERRAI.D (any case) found and read to $A000; a disk error comes
  back through `lr_derr` (TR-DOS's way to BASIC hooked: `lr_hook`); without it `lr_msg` and a
  key.
- `unpack.asm`: RIVERRAI.C's unpacker (copied to $6000) and the streams packed by
  `lz_pack.lua` while assembling: bank 0, then the program.

## The tools (`src/pentagon/tools/`)

- `pncheck.cpp`: runs the test build (`-DTEST`) on Xpeccy+'s Pentagon beside the C++ port: the
  game's state, the river generator and the panel after every frame; every river line's code
  decoded against the line it was made from, every picture's rows against their lines; the ring
  never taking a line a picture still needs. Its options are in the file's header.
- `mktrd.py`: the disk (TRD or SCL) with RIVERRAI.B, RIVERRAI.C and, with a ROM, RIVERRAI.D.
- `over.py`, `slow.py`, `symmap.py`: `PNOVER` / `PNSLOW` by routine (`symmap.py`: the address
  and the bank at $C000 to a routine's name).
- `beam.py`: `PNBEAM`'s pictures against the beam: each one's window and its own start.
