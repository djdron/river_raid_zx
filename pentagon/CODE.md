# The Pentagon port's assembly source, file by file

English | [Русский](CODE.ru.md) | [Українська](CODE.uk.md) | [Deutsch](CODE.de.md) | [Polski](CODE.pl.md) | [Italiano](CODE.it.md) | [Español](CODE.es.md) | [中文](CODE.zh.md) | [日本語](CODE.ja.md)

For Z80 programmers who want to read the Pentagon port's code or make it faster. The game
itself (its logic, the river's generator, the objects' placement and collisions, the sound
driver, the AY's sound) is the code all the ports share in `src/`; [../CODE.md](../CODE.md)
describes those routines, and this document only says what differs here. What is the
Pentagon's own, in `src/pentagon/` (the picture drawn behind the beam, the river lines' code,
the colours, the sprites, the panel, the start from a TR-DOS disk), is described here routine
by routine, with what it costs. Two builds share these files (`cfg.inc` picks the modules): the
128K build (one screen, behind the beam) and the turbo build (`BUILD_TURBO`: two screens, 7/14
MHz; *The turbo build*, below). The overview is in [README.md](README.md), the why in
[NOTES.md](NOTES.md).

## The Pentagon beside the Next and TS-Conf

| | ZX Spectrum Next / TS-Conf | Pentagon 128 |
|---|---|---|
| CPU | 28 / 14 MHz | Z80 at 3.5 MHz, 71 680 ticks a frame, no contention; the ZX Spectrum 128K: 70 908, slowed (contention) |
| The frame | a game's frame each frame, the picture made live at once (`apply`) | 2 game frames a picture (3 while 2 do not fit): HALT, the work, the picture drawn behind the beam with the interrupts off (`main_frame`) |
| Memory | 8K or 16K slots anywhere | $4000 bank 5 and $8000 bank 2 fixed; only $C000 changes (`BANK n`: $7FFD's value put out in place) |
| The river | hardware-scrolled colour layer, a new line written into its row | the Spectrum's screen: each line made once into code that pushes its 30 bytes (bank 6); a picture runs 160 of them |
| The bank's colour by line | a palette entry per colour | the attributes, a row per 8 lines, made into code as the lines (colour; C: black and white) |
| Sprites | hardware sprites | put over the river by OR / XOR / a mask, their pictures made wide and moved at the start (banks 7, 3, 4) |
| The panel | the tilemap / tile layer 1, the scrolling line, the logo | the 3 rows of characters in the screen's rows 160-191, written when they change; no scrolling line, no logo |
| Sound | POKEY emulated (DAC, General Sound, Covox), the tones on the AY(s) | all on the one AY: the tones, the noises through a low tone (`src/ay_one.asm`, `src/sound_ay_noise.asm`) |
| The cartridge | esxDOS / the SD card | TR-DOS: RIVERRAI.D on drive A or B; the tape: the next block (`load_tap.asm`) |
| Tools | `nxcheck`, `tscheck` | `pncheck` (Xpeccy+'s Pentagon core), `tools/over.py`, `tools/slow.py`, `tools/cycles.py`, `tools/beam.py`; `PNMACHINE=ZX128`, `-tap`: on Xpeccy+'s 128K; `P1024`, `SCORPTP`, `ATMTP`: the turbo machines |

## The numbers

Ticks at 3.5 MHz; a picture has 2 frames, 143 360 ticks. `pncheck`'s `the work` is the ticks
not halted a frame, in colour: ~51 000 in the attract mode, ~56 100 for the made-up player from
bridge 1 unable to crash, ~61 000 from bridge 80 and at `-stress` from bridge 80. The slow
pictures (taking 3 frames) of 24 routes of the made-up player from bridge 1 to ~20, unable to
crash (`PNOVER=file`, then `tools/over.py file build/test.sym`): ~145 600 ticks a picture; the
average picture beside them.

| routine | slow | average | file |
|---|---|---|---|
| the lines' code (the river's rows) | 38 700 | 37 000 | (bank 6) |
| `spr_draw` | 17 500 | 13 400 | spr_draw |
| `display` | 11 300 | 7 900 | display_simple (shared) |
| `dh_pf` | 5 200 | 4 400 | dh_pf (shared) |
| the blocks between rows (`pp_rows`) | 4 000 | 4 000 | (bank 5) |
| `cq_body` | 3 500 | 500 | render_late |
| `sp_set` | 3 400 | 2 400 | sprites |
| `move_objects` | 3 400 | 2 800 | game (shared) |
| `cq_bank` | 3 100 | 700 | render_late |
| `dh_obj` | 2 400 | 700 | display_hits (shared) |
| `ds_obj` | 2 200 | 1 500 | sprites |
| `dh_lists` | 2 100 | 2 100 | display_hits (shared) |
| `draw_line` | 2 100 | 1 100 | river_gen (shared) |
| `rl_make` | 1 900 | 900 | render |
| `at_build` | 1 700 | 600 | colour_a |
| `cq_make` | 1 700 | 800 | render_late |
| `ds_edge_test` | 1 700 | 500 | display_simple (shared) |
| `sound_driver` | 1 500 | 1 500 | sound (shared) |
| `scroll_objects` | 1 500 | 900 | game (shared) |
| `dk_find` | 1 200 | 200 | render |
| `cl_line` | 1 200 | 700 | render |
| `dk_putb` | 1 000 | 100 | render |

(`over.py` names a routine by the nearest global label below the address; the code in bank
6 is "the lines' code", that in the blocks "(pic_draw blocks)". The late code sits where the
start's was: `symmap.py` leaves out the start's labels there (but render_late.asm's) and names
the images' ranges as data. The start's work counts in the first picture: leave it out.)
`PNCYC=file` writes each cycle's frames, work and wait, and `tools/cycles.py old new` compares
two builds cycle by cycle on the same game: the slow cycles, their work, how much each change
saved.

`PNOVLO`/`PNOVHI` put more pictures into PNOVER, `PNPHASE=1` its ticks by the cycle's part (each
frame's display, logic and rest, the picture); `tools/routes.sh` counts the slow pictures over the
made-up player's seeds 1-27: one route shows only its own.

## Memory while the code runs (the 128K build)

| address | bank | what |
|---|---|---|
| $4000-$5AFF | 5 | screen A |
| $5B00-$5C5B | 5 | free (the IM 2 table is at $9C00); the INT's JP at $5C5C |
| $5C01-$5EBF | 5 | `rl_mask2`, `rl_mask` (in `rl_buf`'s page), `rl_buf`, the variables, `ay_regs`, `ay_fpal`, `pl_trim`, `spr_tab` (at $5E00), `bl_tab` |
| $5F00-$5FFF | 5 | the stack |
| $6000-$7FFF | 5 | the Atari's RAM ($0000-$1FFF of it); in its holes `ln_lo`, `ln_hi` ($0100, $0200), `rl_dots` ($0300), the shared code's variables (`vars_shared.asm`, $0400-$04BF), `ov_exp4` ($0600), the collisions' tables (HT, $0A00, $1000-$1FFF), `PP_BUILD` ($0B00-$0FFF) |
| $8000-$92F7 | 2 | the program: the frame, the picture, the lines, the variables; `ov_exp2` ($8C00), `cq_pieces` ($8F00) |
| $92F8-$9ADA | 2 | the late code (`render_late.asm`, copied from bank 4 at the start's end) |
| $92F8-$9CE1 | 2 | the start's code and tables (before the late code goes over it) |
| $9C00-$9D00 | 2 | the IM 2 table (257 bytes of $5C), put in after the start (`int_init`) |
| $9E00-$9FFF | 2 | `sd_rlo`, `sd_rhi`: each screen row's first byte |
| $A000-$A333 | 2 | `spr_draw`, then the colours' code (`colour_a.asm`) and `at_rows` ($A45E) to $A4FF |
| $A500-$A7FF | 2 | `sx_dot` (a clock's dot), `ay_noise` ($A600), `dk_tab` ($A700) |
| $A800-$B3FF | 2 | `cq_road`: the shores' pieces by the bank's shade (the start's tables before) |
| $B400-$B48C | 2 | the colours' variables and their stack, `ay_shown` |
| $B48D-$BFFF | 2 | the cartridge's data |
| $C000-$FFCA | 0 | the line tables first, none of the bank lost to aligning them (`eg_*` with the OS font under them at the start, `bg_*`, `edge_*` with `load_rom` under them, `rnd_tab`, `pd_*` with `pn_font` under them at the start), the game from $D000, the variables, `int_init` ($FBDF), `collide` ($FDAC), `ds_obj` ($FF18) |
| $C000-$FEFF | 6 | the river lines' code (the ring, to $EFFF), `pp_rows` ($F000), the colours' rows' code (`AT_SLOTS`, $F500) |
| $C000-$FBFF | 7 | `sm_map1/2/4`, the objects' pictures `o1`, `o2`, `o4` |
| $C000-$EEEF | 3 | `pn_wfont` (the panel's characters made wide), the players' pictures `pl`, `pl_missile`, `pn_wofont` (the characters moved 4 dots) |
| $C000-$E6FF, $F000-$FF41 | 4 | the tank's frames with their mask; the code put in place at the start (`colour.asm`, and the images of `spr_draw`, the colours' code, `ay_noise`, the late code) |
| $C000-$F91B | 1 | the decorations made moved and put over the bank's 5 patterns (`dk_gen`) |

## Memory while the code runs (the turbo build)

| address | bank | what |
|---|---|---|
| $4000-$5AFF | 5 | screen A |
| $5B00-$5C00 | 5 | the IM 2 table (no snow on the turbo machines); the INT's JP at $5C5C |
| $5C01-$5FFF | 5 | the variables and the stack, as the 128K build's |
| $6000-$7FFF | 5 | the Atari's RAM, its holes as the 128K build's; `pp_rows` made and run at $6B00 ($0B00-$0FFF of it) |
| $8000-$89CD | 2 | the program: `char_put` ($83C3), `pic_flip` ($835A), `pd_rows` ($8444), `pd_end`; `ov_exp2` ($8500); `pn_bits`, `sd_sp` and `spr_draw7`'s tables ($87C4); `sx_dot` ($8800), `ay_noise` ($8900) |
| $89CE-$8A76 | 2 | the late code |
| $8A77-$B3FF | 2 | the river lines' code (the ring, `ln_ring`, 10 633 bytes); the start's code and tables there before ($89CE-$9344) |
| $B400-$B48C | 2 | the colours' variables (`AT_V`) |
| $B48D-$BFFF | 2 | the cartridge's data |
| $C000-$FFC0 | 0 | the game, as the 128K build's: `gf_mid` ($FAFD), `int_init` ($FBA3), `collide` ($FD71), `ds_obj` ($FEDD), `sp_tank` ($FF90) |
| $C000-$DAFF | 7 | screen B |
| $DB00-$EB17 | 7 | `sm_map1/2/4` (each row's v), the pictures not moved: `u1` ($DE00), `u2`, `u4`, `ppl`, `pmis`, the tank's frames (`TK_AT`, $E638: 6 bytes a row, both parities) |
| $EB18-$FF79 | 7 | `spr_draw7` (`spr_plain.asm`), the colours' code (`AT_CODE` $F3A9, `at_rows`, `at_rows_b`), `pic_draw7` ($F60C, `pp_end`), `pn_copy` ($F6AF), `AT_SLOTS` ($F75A, 32 × 65) |
| $C000-$DDFF, $F000- | 4 | the line builder (`lm_*.asm`, `late_*.asm`: `cl_line` $C61A, `cq_pieces` $CE00, `cq_road` $D100, `dk_tab` $DD00); the colours' and start's code (`at_make` $F000) |
| $C000- | 3 | `pn_wfont`, `pn_wofont`, the panel's code (`panel_put.asm`: `pc_char` $C800) |
| $C000-$F91B | 1 | the decorations, as the 128K build's |

## The cycle

`main_frame` (river_raid.asm):

1. `EI`, `HALT`: the cycle starts at an INT (`irq` counts it in `ints`, the interrupts left
   off); `ints` back to 0.
2. `gf_c` of the last picture's frame (after the first cycle, `gf_due`): `vbi`, `pn_frame`,
   `ay_frame`, `step_done` (the checks compare the game there).
3. `gf_a` of the next frame (`read_input`, `prepare`), then `collide`: the display's game part
   alone, no picture of this frame.
4. A picture ready (`pic_phase`): the sprites on counted, the wait, `pic_draw`. The wait:
   (24 000 − 8 440 − 1 100 × the sprites) ticks, 2 500 more for an all-black picture, none at
   0 or below; 26 ticks a step. In a reset's frame (`gf_busy`) no sprites are counted.
5. `gf_b` (`main_loop`, or during a reset `clear_layer2_page` and `finish_reset`) and `gf_c`.
6. In a cycle of 3 frames (`gf_three`), `gf_extra`: a frame with no picture (`gf_a`,
   `collide`, the interrupts on, `gf_b`, `gf_c`; `gf_fit` the INTs counted by its end).
7. The next picture's frame: `gf_a`, `display` (the game's part and the sprites' entries in one
   loop), `display_done` (the top line `rd_top`, the players' entries), the interrupts on,
   `gf_b`; `pic_start`; `gf_mode` (the interrupts off) sets the next cycle's frames.

`gf_mode`: a cycle of 2 whose counted INTs show it passed its second INT makes the next
`GF_THREE` (16) cycles of 3; that count starts again while the middle frame of 3 ends past their
second INT (`gf_fit`); a cycle of 3 done before its second INT waits for it (`EI`, `HALT`): the
game never quicker than the Atari's. The INTs are counted only from the second frame's logic
on: a picture can end before the first INT, which must not count.

Faster than 3.5 MHz (`gf_fast`: `int_init`'s count from one INT to the next 5 900 or more, 1: 7
MHz, a Pentagon's 7 964, a 128K's 7 878; 13 900 or more, 2: 14 MHz, 15 928 and 15 756) cycles of
1 frame (`gf_one`): `gf_pre` works the whole frame out with the interrupts on (`gf_a`,
`display`, `display_done`, `gf_b`, `pic_start`), then the wait (`PIC1_AT` or `PIC4_AT`, less
`PIC1_SPRITE` or `PIC4_SPRITE` a sprite: the frame's work grows with them) and that frame's
picture; `gf_mid` counts to the next INT (35 ticks a count): an INT before the picture, or 2 200
counts or more at 7 MHz, 4 400 at 14 (that INT the second), makes the cycle late. At 7 MHz
`GF_TWO` cycles of 2 follow (their picture after the first frame, `PIC2_AT`; the interrupts on
but in the picture; late with an INT before the picture or two after it), and 4 400 counts or
more (longer than its frame) mean the turbo went up; at 14 MHz cycles of 1 only. `GF_LATE` late
cycles running (of 2, at 14 MHz of 1), and once in each reset (`gf_calq`: its frames 3 to 1),
`gf_speed` measures the speed again: from an INT to the next (~2 000 counts at 3.5 MHz, ~4 000
at 7, ~8 000 at 14; 3 000 and 7 000 the lines), then the cycle starts at that INT. Faster than
3.5 MHz the first INT is still held when the counting starts (its pulse longer than the
handler): under 256 counts it is not taken for the next. `pn_waits` sets the waits (`pic_at`,
`pic_atb`, `pic_spr`) and the black picture's padding (`pd_pad`: none faster) by the machine,
the speed and the cycle. At 7 MHz the wait is also shorter by `PIC1_LINE` for each new river
line of the frame (`gf_pre`: `scroll`'s low byte before the frame and after it); a 7 MHz
128K-like frame, the Scorpion ZS 256 Turbo+'s, has its own (`PIC1_128`, `PIC1_128_SPRITE`,
`PIC1_128_LINE`). The late cycles of 1 and of 2 and the speed's measurings are counted all along
(`gf_n1`, `gf_n2`, `gf_ns`, wrapping), to be read from a debugger (bank 0, `$3ACB`-`$3ACD`);
`pncheck` prints them.

Where cycles of 1 are late again and again (the user's Scorpion ZS 256 Turbo+ at 7 MHz: 41 in about 1.5 screens) a picture every frame and every other in turn judders worse than 3.5 MHz. So the cycles of 2 after a late one are doubled each time (up to `GF_BACK`, 64) while fewer than `GF_OK` (32) cycles of 1 came on time since the last stretch, and back to `GF_TWO` after that. The Pentagon 1024 at 7 MHz, the made-up player from bridge 50: 97 late, 196 changes of the cycle, 48.4 pictures a second before; 30, 88, 45.3 now. The Scorpion with its work 6 000 ticks heavier, `-stress` from bridge 50: 248, 498, 45.8 before; 38, 133, 34.5 now.

In the turbo build (two screens) the cycle starts with the picture: at the INT (`main_frame`:
`EI`, `HALT`, `pic_flip`) the picture of the cycle before into the screen not shown (`pic_draw7`,
bank 7, the interrupts off), unless the one before is still to be shown (`pic_show`: a late
cycle's); then `EI` (the INTs counted from there), `gf_c`, the frame's work (`gf_pre`), `gf_mid`:
an INT come already makes the cycle late (no wait: the next cycle at once, its picture none, the
late one shown at its INT); else `DI`, the INTs checked, `EI`, `HALT`, `pic_flip` (the panel's
changed characters copied to B first: `pn_copy`). Late cycles of 1 bring no cycles of 2: `GF_LATE`
(3) of them running measure the speed again (`gf_speed`). A cycle of 2 done before its first INT
waits for it. The one-screen builds' count to the INT and its speed check are theirs only.

## The shared files (`src/`)

The same for all the machines but where `PNBUILD` says:

- `river_gen.asm`: `dl_deco` calls `pn_deco` (a decoration's row into the line's picture).
- `spans.asm`: `spans_clear` calls `img_clear` (every line's code black).
- `play.asm`: `read_input` as TS-Conf's (no CAPS + 1, CAPS + 2, second Kempston, Mega Drive
  pad), and C: colour or black and white (`colour_on`); its CAPS + 3 does nothing here.
- `game.asm`: `tm_colour` writes the border (port $FE).
- `vars.inc`: the Atari's RAM at $6000 (`ATARI_BASE`), `TEXT_LO` moved up into it, `SLOT_Y`
  and `SLOT_FLAGS` by `SLOT_KIND` (IY + d in `display`).
- `ay_one.asm`, `sound_ay_noise.asm`: the Pentagon's sound, shared with TS-Conf's and the
  Next's at 3.5 MHz.
- `vars_shared.asm`: the shared code's variables, here in the Atari's RAM's page 4
  ($6400-$64BF: the game never uses it), cleared at the start; no bank switches there, so
  `render_line` reads `span_top` and `road_row` with any bank in. `pokey_audf`, `pokey_audc`
  beside it (the Next's and TS-Conf's must be before `snd_ch`).
- `macros.inc`, `tables.inc`, `checks.asm`, `lz_unpack.asm` (in `unpack.asm`), `lr_msg.asm` (in
  `load_rom.asm`), `dh_tables.asm`: as on the other machines ([../CODE.md](../CODE.md)).

## river_raid.asm: the start, the cycle, the INT

| routine | called | what and how |
|---|---|---|
| `start` | RIVERRAI.C, after `unpack` | `load_rom` (the disk builds), DI, screen A's attributes black, the border black at an INT, the stack, IM 2; `init_tables`, `screens_init`, `shapes_make`, `bd_make`, `pp_make`, `rl_masks`, `pn_init`, `pn_widen`, `pd_init`, `dk_gen`, `cq_roads`, `tk_make`, `zz_make`, `rl_cache`, `ay_tables`, `ay_off`, `at_install`, `ay_resend`, `at_init_slots`, `at_make_rows`, `at_clear`, RANDOM's seed, then `lt_install`. |
| `lt_install` | `start`'s end | The late code (`render_late.asm`, kept in bank 4) over the start's own code, then `restart`. `int_init` (bank 0): the IM 2 table, I; the machine by its frame (`PIC_AT_128`; the speed: `pn_speed`). |
| `restart` | `lt_install`, a reset | `tv_setup`, `img_clear`, the variables, `start_attract`; falls into `main_frame`. |
| `main_frame` | — | The cycle above. |
| `gf_a`, `gf_b`, `gf_c` | `main_frame` | A game's frame in three parts (the Next's and TS-Conf's `main_frame` but their pictures): its start (`read_input`, `prepare`; the display after it `main_frame`'s: `collide` or `display`), the main loop, the rest. `gf_busy`: the frame's reset path, taken in `gf_a` and kept for `gf_b`. |
| `gf_extra` | `main_frame` | A cycle of 3's middle frame, with no picture: `gf_a`, `collide`, `EI`, `gf_b`, `gf_c`; `gf_fit` = `ints`. |
| `gf_mode` | `main_frame` | At the cycle's end, the interrupts off: the next cycle's frames (`gf_three`; faster `gf_one`, `gf_two`), above. |
| `gf_pre`, `gf_mid` | `main_frame` | Before the picture, after it: above (a cycle of 2 or 3: `gf_a`, `collide`; `gf_b`, `gf_c`, `gf_extra`). |
| `pn_speed`, `pn_waits` | `int_init`, `gf_speed`; `gf_mid`, `gf_mode` | The speed, the cycle of 1 or 2 faster; the waits by them (`pn_tab`). |
| `gf_speed`, `gf_calq` | `gf_mid`, `gf_mode` | The speed measured again; whether it is due (a reset's). |
| `irq` | the INT | `ints` + 1, AF kept, `RET` (`irq_copy`, the same: for the checks); the interrupts left off. |
| `clear_layer2_page` | `gf_b` during `busy` | TS-Conf's two frames of a black picture, counted down (`l2_clear`, `l2_wait`): `pic_start` draws them black. |
| `BANK n`, `BANK_BC n`, `B4_CALL l` (macros) | everywhere | Bank n at $C000: `LD A,n | ROM_48` / `LD BC,$7FFD` / `OUT (C),A` (BANK_BC keeps BC); B4_CALL: bank 4 in, the call, bank 0 back. |

## render.asm: the river's lines, the picture, the panel

| routine | called | what and how | ticks |
|---|---|---|---|
| `display_done` | `main_frame` | In the picture's frame: `rd_top` = `span_top`, `spr_players`. | |
| `img_clear` | `spans_clear` | Every line's code `black_code`, the ring from its start. | |
| `render_line` | `push_line` | `rl_make` (bank 0 in: the line's numbers, how it is made); at a block's middle line `at_make` (bank 4); bank 6 in: `cl_line`, then `at_build` when a block's colours are new; bank 0 again. | |
| `rl_make` | `render_line` | The line's 8 numbers (its water's and bank's gaps: `eg_*`, `bg_*` at `span_top`) into `rl_n`; its patterns (`rl_banks`: the bank's by its shade and place, the edge's by the place's bit 0; the water clear). No decoration on the river: `rl_lines`. Else (`dk_find`) a simple line whose decoration lies in its banks (`cq_make`, `cq_deco`; its words by `dk_putb`, over a shore's piece's word `dk_putbx`) or `rl_draw` into `rl_buf`, and its row put on (`dk_put`). | 1 900 |
| `rl_lines` | `rl_make` | A line with no decoration: `cq_make` (a simple one), else `rr_make` (its runs). | |
| `rr_make`, `rr_add` | `rl_lines` | The line's runs (bank, edge, water) in order: each one's pattern (`rr_pat`) and the dot it ends at (`rr_end`). | |
| `cr_body`, `cw_emit` | `cl_line` | The line's code from its runs, from the right: the whole words one `LD DE,nn` (unless DE has it) and a `PUSH DE` each (`PUSH BC` $FFFF); a word with runs' ends in it the patterns put in by `cr_masks`. | |
| `rl_banks`, `rl_cache` | `rl_make` | The bank's pattern by the line's colour's brightness (the Atari's: the greens, the bridge's road's: `rd_pats`, the darker the more dots), its `PUSH` (`PUSH BC` $FFFF; the water's `PUSH AF`, 0) and its shores' pieces (`cq_pieces`, `cq_road`'s 4 sets); worked out again only when the colour changes. | |
| `rl_draw` | `rl_make` | The line's 30 bytes in one pass from the left: the bank, the edge's 4 clocks either side of each water gap, the water, each run up to its end (`rl_run`). | |
| `rl_run` | `rl_draw` | A run of one pattern from the last one's end to clock A (`rl_dots`: its dot): the first byte under a mask (`rl_mask`, `rl_mask2`), the whole bytes between by a jump into an unrolled fill, the last one's dots kept for the next run. | |
| `dk_find`, `dk_put` | `rl_make` | A decoration's row on the line: its blocks in bank 1 (`dk_tab`: by width and its first dot's place, an odd shift the next even one's, 2 dots to the left); the last one kept (`dkc_*`): the next line's row is the next block when its place is the one expected (`dkc_next`; its byte and width by one 16-bit compare), else its row by (its bytes' place − its first's) / W; its words on the river (`cq_w0`, `cq_w1`, `dk_n`) and the LDIs' jump (`dk_jp`). Then (`dk_put`) on `rl_buf`'s words: each OR its picture, AND its $FF's row (its mask OR its picture). | 1 200 |
| `dk_putb` | `rl_make` | A simple line's decoration's words (`cq_w0` to `cq_w1`) into `rl_buf`: its row put over the bank's pattern (`rl_bank`: $FF, $DD, $77, $AA) copied by LDIs (`dk_jp`, into 10 of them; bank 1 left in, `render_line` puts bank 6 in); another pattern (a flashing line's $55): it OR the picture, AND the $FF's row. | 1 000 |
| `dk_putbx` | `rl_make` | `dk_putb`, then the word of the shore's piece under it (`cq_ovw`) the same way into `cq_ovm`, that word left out of the bank's run (`cq_w0` or `cq_w1` moved). | |
| `cl_line` | `render_line` | The line's code at the ring's next place (from the start where the longest would not fit), its place into `ln_lo` / `ln_hi` by its number. Made by `cq_body` (a simple line), `cr_body` (from its runs) or from `rl_buf`'s words (a decoration on it): from the right, the word in DE: `PUSH DE`; $FFFF: `PUSH BC`; 0 (the water): `PUSH AF`; else `LD DE,nn` / `PUSH DE`; then `LD HL` with the line before's code, `JP (IY)`. | 1 200 |
| `sp_tank`, `sp_tk` | `spr_players`, `sp_set` | The tank's entry: its frame with its mask (bank 4), drawn by it (SE_W 5). | |
| `row_addr` | `pp_make` | Row B's first river byte in screen A. | |
| `pic_start` | `main_frame` | All black (`pc_black`: the reset's two frames) or not, in colour or not (`pc_colour`); `pc_code` the top row's line's code (`ln_lo` at `rd_top`, or `black_code`); `PIC_READY`. | |
| `pic_draw` | `main_frame` | Bank 6 in; `at_pic`; its first jump (`pd_go`, set by `at_kind`): in colour `at_go` (the colours' rows, then `pd_rows`), else `pd_rows`: HL the top row's code, BC $FFFF, AF 0 (`pd_af` by POP), `JP pp_rows`; at `pp_end` the stack back, `spr_draw` (not over an all-black picture), bank 0. The first picture sets screen A's attributes (`screen_attrs`). After an all-black picture a loop to past a frame (`PIC_BLACK_PAD`), so that it passes the next INT too. | 43 000 |
| `black_code` | `pic_draw` | 15 `PUSH BC`, `JP (IY)`: a black row. | |
| `char_put` | `pn_char` | Panel position A's character, glyph L (`panel_put.asm`, its code included here; the turbo build's in bank 3, `pc_char`, this its way in): its rows' 12 dots at its byte in screen A, 8 rows without a loop, each the next by `INC D`, the character row's end at its known place (`PN_CROSS`; the rows' places constants `PN_AT0`-`PN_AT2`, `PN_ATN`) (`CP_EVEN`: a byte and the next's left half from `pn_wfont`; `CP_ODD`: a byte's right half and the next from `pn_wofont`, the glyphs moved 4 dots at the start; bank 3 in). The turbo build marks the position in `pn_bits` (`PN_MARK`). | ~820 |
| `needle_put` | `pn_frame` | The fuel's needle (3 dots, 10 rows) at clock A by OR, the 20 bytes under it kept (`pn_under`, from `pn_uaddr`). | |
| `needle_off` | `pn_frame` | The needle off: the bytes it was over back. | |
| `screen_attrs` | `pic_draw` | B rows' attributes from HL: the river's and the panel's columns white paper, black ink, the rest black (the first picture: the panel's rows; the river's by `at_kind`). | |

The sprites' pictures' places (`SHAPES_FROM`, `O1_N`, `O2_N`, `O4_N`, `PL_N`, `SPR_BANK`,
`PL_BANK`, `TK_BANK`, `sm_map*`, `o1`, `o2`, `o4`, `pn_wfont`, `pn_wofont`, `pl`, `pl_missile`) are here too.

## render_late.asm: the code the start does not need

Assembled for $93F8 (past the resident code), kept in bank 4's image, copied over the start's
code by `lt_install`.

| routine | called | what and how |
|---|---|---|
| `cq_make` | `rl_lines`, `rl_make` | A simple line (as the original's line, $AA8C: runs of whole bytes, the edges' pieces from a table by their place in the byte): its shores' first dots (`cq_x`), 2 or 4 (`cq_k`), the patterns' pieces' page by the phase (`cq_hi4`, `rl_cache`'s); `cq_on` 0 if not simple (flashing, a small island, an edge at the river's end, two shores in a word but a narrow island's), 1 simple, 2 a decoration over a shore's piece's word (`cq_deco`), 3 a narrow island (its two shores in one word). |
| `cq_body` | `cl_line` | The simple line's code from the right: each shore's run of whole words (`CQ_RUN`: `LD DE,nn` and a `PUSH DE` each), its piece (1 or 2 words of `cq_pieces`), the bank to the line's start (`cq_bank`). |
| `cq_bank` | `cq_body` | A bank's run of whole words, a decoration's words in it from `rl_buf` (`cq_w0` to `cq_w1`, each `LD DE,nn` / `PUSH DE`), the run's words either side of them in place (`CQ_RUN`, no call). |
| `cq_bodyx`, `cq_fix` | `cl_line` (`cq_on` 2) | `cq_body` with the shore's piece's word under the decoration patched in `cq_pieces` (`cq_ovp`, `cq_ovm`), put back after (`cq_fix`, by `cq_body`'s end patched); an island's twin shores: `cq_bankb`. |
| `cq_bankb` | `cq_body`'s middle run (`cq_ova`) | The piece patched for one pair of an island's shores, put back for the other, then `cq_bank`. |
| `cq_bodyj`, `cq_join` | `cl_line` (`cq_on` 3) | A narrow island: shore 3, the word of shores 2 and 1 made by `cq_join` (`cr_masks`: the water's dots between them), shore 1's left word when there is one, shore 0, the bank. |
| `pn_deco` | `dl_deco` | A decoration's row on the line being made (its byte, width, bitmap) for `rl_make` (the registers by EXX). |
| `cq_deco` | `rl_make` | Whether the decoration's words lie in a simple line's banks (then `cq_bank` puts them in), its last or first word a shore's piece's (`.ovr`, `.ovl`: `cq_on` 2, the piece's word kept in `cq_ovw`, its place in `cq_ovp`), else not simple. |
| `sd_base` | `spr_draw` | An object's picture's block by its size, parity and shift (64 words, in a page). |
| `pl_base` | `sp_set` | A player's frames' block by its parity and shift (16 words). |

## colour.asm (bank 4), colour_a.asm (at $A334): the colours

| routine | called | what and how |
|---|---|---|
| `at_make` | `render_line` (a block's middle line) | The block's row of attributes (`at_buf`): the bank's cells `AT_LAND` (green), those with water `AT_MIXED`, all water `AT_WATER` (cyan), the road's `AT_ROAD` (white); unrolled. |
| `at_build` | `render_line` | Block k's row into code (`AT_SLOTS + 80 k`, bank 6) as a line's: `PUSH BC` green, `PUSH AF` cyan, `LD DE,nn` / `PUSH DE`, then `LD HL` with the next block's, `JP (IY)`. |
| `at_pic` | `pic_draw` | The picture's kind (black, black and white, colour: `at_state`) changed: `at_kind`; in colour the first block's code (`at_first`, by `rd_top`). |
| `at_kind` | `at_pic` | The river's attributes once (0, or white paper), and `pic_draw`'s first jump (`pd_go`: `at_go` in colour, else `pd_rows`). |
| `at_go` | `pic_draw` | BC green, AF cyan, `JP at_rows`: 18 blocks (`LD SP`, `LD IY`, `JP (HL)`, made by `at_make_rows`), the last jumping to `pd_rows`. |
| `at_install` | `start` | The colours' code to `AT_CODE`, `spr_draw` to $A000, `ay_noise` to $A600; the noise's period 31; `sd_rlo`, `sd_rhi`. |
| `pp_make` | `start` | `pp_rows`: rows 0-159, 8 bytes each: `LD SP` with the row's end in screen A, `LD IY` with the next block (the last's `pp_end`), `JP (HL)`. |
| `cq_roads` | `start` | `cq_road`: `cq_pieces` with the bank's 4 lighter shades. |
| `at_init_slots`, `at_make_rows`, `at_clear` | `start` | The blocks' code black, `at_rows`, nothing made yet. |

## render_init.asm: the start's work

| routine | called | what and how |
|---|---|---|
| `screens_init` | `start` | Screen A's bitmap cleared (its attributes black until the first picture). |
| `shapes_make` | `start` | Bank 7 in. The tables: `S1_EVEN`, `S1_ODD` (a byte's 8 dots as 12, by the first clock's parity), `D3` (each dot 3). The objects' rows marked in `sm_map1/2/4` by type (their kinds, both ways, and the explosions'); `.map` gives each marked row its j and makes it: `.s1` (both parities, 8 shifts: `o1 + 3 j` in 16 blocks of `O1_N` × 3; the balloon's mixed, `.mix`), `.s2` (`o2 + 4 j`), `.s4` (`o4 + 7 j`), each by `.moved` (the bytes, then 7 times one dot more to the right); `.words` the maps' offsets (3 j, 4 j, 7 j). Bank 3 in: `pl_make`, the missile (`pl_missile`, 8 × 4 bytes), the bullet's row (`bl_tab`, `.bl8`; at an odd clock its dot and the next). |
| `stretch` | `shapes_make` | A byte's 8 dots, each as wide as a list says, into 24 bits. |
| `pl_make` | `shapes_make` | The plane's 10 frames, the tank's 8 and the shell's 7 (the cartridge's shape pointers): each frame's rows from the first not empty to the last made moved into `pl` (`.single`); in `pl_trim` the first's k, the empty rows above, the rows. |
| `bd_make` | `start` | The bridge's rows (kind 14's, `o4`, every shift) ANDed with $77 and $DD in turn, the pattern moved with the picture (shift s: rotated s dots), as the 48K's and the turbo's `u4` (moved as drawn): the same on the three builds. |
| `rl_masks` | `start` | `rl_dots` (a clock's dot), `rl_mask`, `rl_mask2`. |
| `pn_widen` | `start` | The panel's 64 characters (`pn_font`) 12 dots wide into `pn_wfont` (bank 3). |
| `dk_gen` | `start` | The decorations' rows made moved in bank 1 (`dk_tab`: by width and first dot's place): per width and 4 shifts (its first dot 0, 4, 8, 12 in its word), per row its mask and picture worked out, then kept as 5 rows of its words, each over a pattern (`dg_pats`: $FF, 0, the bank's $DD, $77, $AA; the pattern AND the mask, OR the picture): 14 620 bytes. |
| `tk_make` | `start` | The tank's frames from `pl`'s rows with a mask (its dots and those next to them, a row more above and below), moved, in bank 4: 4 bytes a row (`TK_ROW` 8, `TK_N` 77 rows), the first the byte left of it (its mask only: the dot left of a dot at bit 7, as the 48K's and the turbo's). |
| `zz_make` | `start`, after `tk_make` | The pictures' odd rows the other way round (`o1`, `o2`, `pl`, `pl_missile`: by the row's address), for `spr_draw`'s rows in turn. |

## spr_draw.asm: the sprites over the picture

`spr_draw` (bank 4's image, put at $A000 by `at_install`) goes through `spr_tab` in its order,
the entries that are on: its row's first byte by `sd_rlo` / `sd_rhi`; an object's picture (bank 7
in: its map's offset + `sd_base` by the size, parity and shift); a player's (bank 3, or 4 for the
tank). Then by its width (`SE_W` in IYH): `.w3` (3 bytes a row by `POP`, OR), `.w4` (4 by `POP`),
`.x3` (3 by XOR: the jets), `.m3` (the tank: its mask and picture by `POP DE`, AND then OR),
`.w7` (7, OR), `.b1` (the bullet: its 3 bytes from the entry, every row). `.x3`, `.w3`, `.w4`
draw the rows left to right and back in turn (`.a3f`, `.b3r`, `.a3r`, `.b3f`; `.a4f`, `.a4r`: the
first row's way by the picture's address's bit 0, 2 for 4 bytes); `SD_CNT` the rows to the
character's end, `SD_NX` the next character (as from the row's first byte: `SD_ROW`, `SD_NX`'s
K), `SD_ROW` a line down. The interrupts are off: `POP` reads the picture (`sd_sp` the stack).

## sprites.asm: the sprites' entries

An entry (8 bytes, `SE_*`): its first row on the river ($FF: off), its rows, its byte, its
shift (0-7), the bullet's, its width (3, 4, 7; 1: single by XOR; 2: the bullet; 5: by its
mask), its picture (an object's: its row and size; a player's: the address). `SPR_N` = 16 in
the order drawn: the bullet, the missile, the shell, the 11 slots, the tank, the plane.

| routine | called | what and how |
|---|---|---|
| `obj_off` | `display` | The slots' entries off (unrolled). |
| `ds_obj` | `display`, per object (`render_late.asm`) | Its entry in one pass, the values in registers: the rows on the river (`ds_rowp`'s low byte: its picture's row), its size's map (0, 1, 2; + 4 the odd clock's: a single one's by X's parity, a fuel depot's never, a balloon's always), the width (3, 4, 7; 1 a jet's by XOR), X's dot (`sx_dot`). |
| `spr_players` | `display_done` | The players' entries: the plane (its frame by `pl_trim`, `sp_seta`), the bullet (8 rows; its row from `bl_tab`), the tank (`sp_tank`), the helicopter's missile, the shell. |
| `sp_set` | `ds_obj`, `spr_players` | The screen's dot (`sx_dot` by DE: its byte and shift), a single's parity (+4); the rows above the river left out, none past it; a player's picture `pl_base` + 3 k; the missile's `pl_missile + 4 s`; the tank's `sp_tk`. |
| `sp_seta` | `spr_players` | `sp_set` with the even clocks' picture always (the thicker one). |

## panel_pn.asm: the panel, the decorations

| routine | called | what and how |
|---|---|---|
| `pn_init` | `start` | The panel's character set as the game builds it at $0800 (the OS font and the cartridge's symbols) into `pn_font`; all of it to be drawn. |
| `pn_frame` | `gf_c` | `panel_colours` (src/panel_colours.asm), `pn_reblink`; the changed positions (`pf_dirty`), or all of them 10 a frame (`pn_rest`; the needle off first); the needle where the fuel is now (moved: `needle_off`, `needle_put`). |
| `pn_char` | `pn_frame` | A position's character code to `char_put` (the 128K's, `PN_GLYPH_BANK0`: the glyph here, 0 for the colour blinking off; the others' in `char_put`). |
| `pn_reblink` | `pn_frame` | `panel_reblink.asm` (the 128K's in the late code, the turbo's in bank 3 by `panel_put.asm`, the 48K's there too): the colour blinking off changed (`pn_blink`): the needle off, that colour's characters drawn again (off: not seen). |
| `pd_init` | `start` | Per byte of a decoration's 4 clocks: its 6 dots' black, bank and edge masks (`pd_black`, `pd_bank`, `pd_edge`). |

## sound_ay.asm, load_rom.asm, unpack.asm

- `sound_ay.asm`: `src/ay_tones.asm` and `src/ay_one.asm` (the one AY: POKEY's 1 on A, 3 on C,
  2 and 4 on B, 2 before 4; `ay_out` only the registers changed, `ay_shown`; `ay_resend` all of
  them); `ay_noise` (`src/sound_ay_noise.asm`) in bank 4's image, at $A600.
- `load_rom.asm`: the cartridge through TR-DOS (#3D13): drive A, then B; the catalog read into
  the Atari's RAM's place, RIVERRAI.D (any case) found and read to $A000; a disk error comes
  back through `lr_derr` (TR-DOS's way to BASIC hooked: `lr_hook`); without it `lr_msg` and a
  key.
- `load_tap.asm` (`-DTAPE`, the tape's build): the cartridge from the tape by the ROM's LD-BYTES:
  the next block 8192 bytes long (a header before it passed over). Meanwhile the message on blue (`lr_msg`, no key waited for: `LR_NO_KEYS`), the border blue between the stripes; loaded, black at once.
- `unpack.asm`: RIVERRAI.C's unpacker (copied to $6000) and the streams packed by
  `lz_pack.lua` while assembling: bank 0, the program, bank 4's code.

## The turbo build's own files

| file | what |
|---|---|
| `cfg.inc` | The build's modules: `PN_ONE_SCREEN` / `PN_TWO_SCREENS`, `PN_RING_C000` / `PN_RING_8000`, `PN_SPR_MOVED` / `PN_SPR_PLAIN`, `PN_DECO_MOVED`, `PN_COLOUR`; `BUILD_TURBO` picks the turbo build's. |
| `pic_two.asm` (bank 7) | `pic_draw7`: the picture into the screen not shown (B while A is shown, else A), the interrupts off all through: `pt_hi` and `spr_draw7.scr` by the screen, `at_go`'s jump to `at_rows` or `at_rows_b` (the colours' rows' 18 blocks, one set a screen), `at_pic`, the rows (`pd_rows`); at `pp_end` `spr_draw7`, `pic_show`. `pic_flip` (at the INT: `pn_copy`, the screen shown by `pn_7ffd`). `pn_copy`, `pn_char2`, `pn_cp2`: the needle's place in B then (`pn_bwas`) and now, the marked positions, each from A into B in two plain loops round the character row's end. |
| `render.asm` (`PN_RING_8000`) | `pd_rows` (the page $8000): bank 5 at $C000 for screen A's rows, bank 7 kept for B's; `pd_end` (the last block's: its stack `pd_af`'s guard, bank 7, `pp_end`). |
| `spr_plain.asm` (bank 7, `SPR_DRAW_AT`) | `spr_draw7`: `spr_tab`'s entries, the pictures not moved, the interrupts off (`.ei`: put back as they were), SP saved in `sd_sp`. `.scr`: the row's first byte in the screen drawn; `.fits`: the code by the width and shift, B and C the rows to the character's end and after, SP the picture. Singles and jets `SP_ROW2` (`POP DE`, moved in E, D, A: right by n < 5, left by 8 − n), doubles `SP_ROW3` (`POP DE`, `DEC SP`, `POP AF`; AF' the third's part), quadruples `.w6` (3 `POP BC`, each byte through `HT` by `SP_QB`), the rows by `INC H`, `DJNZ`, `.nx` (the next character, back through `.nxj`), `.nxe` the stack back. The tank `.tk`: its rows by `POP` (mask m0-m2, picture p0-p2), right (`.tkr`) or left (`.tkl`) by the step chains `.tsrm`, `.tsrp`, `.tslm`, `.tslp` (7 bytes a step, one page, entered by their low byte), their ends (`.tsrmj` …) to the stores by its place (`.tktab`: all on the screen, past the left edge bytes 1-3, past the right one 1-3 bytes from column 31 back); `.tkd` the next row. `.redge` an object past the right edge, `.rbe` the bullet's. ~26 300 ticks a picture (the full-speed player from bridge 50). |
| `spr_plain_init.asm` | The pictures made 1.5 times as wide at the start, not moved: `shapes_make`, `pl_make` (into `u1`, `u2`, `u4`, `ppl`, `pmis`), `tk_make` (6 bytes a row: its mask and picture, both parities, a dot right; drawn a byte left where the mask's dot left of bit 7 needs it, `.tklm`), the maps' v. |
| `sp_tank.asm` (bank 0) | `sp_tank`: the tank's entry (its frame in bank 7). |
| `panel_put.asm` | `char_put` (`pc_char`), `needle_put` (`pc_needle`), `needle_off` (`pc_noff`): both builds; the turbo build's in bank 3 with its glyphs, its positions marked in `pn_bits`, the needle in `pn_any`. |
| `lm_rl.asm`, `lm_drot.asm`, `lm_runs.asm`, `lm_draw.asm`, `lm_emit.asm`, `lm_tables.asm`, `late_cq.asm`, `late_deco.asm`, `late_emit.asm` | The line builder split by part, each included where it was in the 128K build (that build the same byte for byte); the turbo build assembles them into bank 4 at $C000 (`lm_image`), `render_line` its way in. |

## The 48K build's own files (`BUILD_48K`, work in progress)

| file | what |
|---|---|
| `render48.asm` | The 48K's picture: a ring of the lines' code. `render_line` (`rq_make`: the newest line's colour and decoration into `rq_new`; the line 16 older (`rl_line`) from its `rq` entry: its 30 bytes into `rl_buf`, its decoration by `pd_put`, then `cl_gen`: its code from the right, 15 `PUSH`es and `JP (IY)`: $0000 by `PUSH AF`, $FFFF by `PUSH BC`, the first other word into DE once and `PUSH DE`, the rest by HL with `LD HL,nn`, or `LD H,n` / `LD L,n` where one byte changed; the word in B, C, DE's and HL's words in its own `CP`s, their loads' `JR`s patched once loaded), `cl_make` (the code at the ring's next place, `rv_regs`' pieces in 32-byte units, through `cl_tmp` where the piece lacks `CL_MAX`), `cl_drop` (the oldest lines whose code was written over: `cl_black`; `CL_AGE` keeps fewer than 256), `pic_draw` (black, or `rv_draw`; the river's attributes from row `RV_TOP`), `rv_draw` (the sprites onto `CO_LST` in the 128K's order: `spr_tab`'s, the bullet, missile, shell and tank by their keys, the plane last; `co_sort`: them in `co_sq` by their first rows' pairs; then main48.asm's `co_run`: the river's rows two at a time from an even one (`rv_rows.two`), then `co_mrow`: the sprites on (`co_tab`, by their places, $FF after) each its two rows (`co_resume`), those starting there (`co_nk`, `co_nkp`) among them (`co_start`, on a free stack of `CO_STK`); the rows with none in one go), `rv_rows` (rows from `rv_r1` to A, its loop in the other registers: HL' the row's end in the screen (`rv_ix`), DE' its line in `ln_lo` (`rv_ln`), B' the rows left; each the line's code by `JP (IX)`, SP from HL', back by `JP (IY)`; AF' holds $0000), `sx_get`, `river_attrs`, `screen_attrs`. The INT (`int48.asm`) puts back only the 2 screen bytes under SP; `co_yield`, `co_resume`, `co_done` there (a sprite's BC, HL, IX, IY on its stack); `ih_ahead`: a frame m48 ran before its INT (that INT runs none). |
| `spr_plain.asm` (`PN_48K`) | `spr_one`: one entry drawn (SP saved, `.drawn`); `.ei` a NOP; the players' pictures told from the objects' maps by $80 (they are in the page $8000). |
| `spr_plain_init.asm`, `sprites.asm`, `ds_obj.asm` (`PN_48K`) | `pl_make`: the plane's even rows and the shell's in `ppl`, the tank's in the screen (`PL_TMP`) for `tk_make`; `sp_set`, `sp_seta`, `ds_obj` by `sx_get`. |
| `unpack.asm` (`PN_48K`) | At $6000: bank 0's stream, `load_rom`, the program's stream, `start`. |

Memory (the 48K build): $4000 the screen; $5B00 8 slots (at the start `ay_fntsc`, not used);
$5C00 the variables (`ay_fpal` $5C8F), `spr_tab` $5E00, the AY's noise's code `ay_noise` $5EC0,
the stack's 128 bytes below $6000; $6000 the Atari's RAM (a slot at $60E0, `ln_lo`, `ln_hi`
$6100, `rl_dots` $6300, `rq`'s variables $64C8, a slot at $64E0, one at $6560, `rq` $6580, the
panel's glyphs `pn_wfont` $6B00, `pn_gmap` $6F00, 6 slots at $6F40, 5 at $7040 past the panel's
characters, the collisions' tables $7100); $8000 the program (`render_line` $8291, `rv_draw`
$87AC, `spr_draw7` $8F70) to $97B2, 2 slots, `sm_map1` $9800, `INT_TABLE` $9B00, `u1` $9C01,
`ppl` $A0F9, `TK_AT` $A273, 115 slots from $A620 (the start's code there till it has run) to
$B47F; $B48D the cartridge's data; $C000 the game (bank 0: `ay_frame` $F780, `gf_mid` $FA22,
`collide` $FCBD), 8 slots from $FF00. 147 slots in all, 146 needed.

## The tools (`src/pentagon/tools/`)

- `pncheck.cpp`: runs the test build (`-DTEST`) on Xpeccy+'s Pentagon beside the C++ port: the
  game's state, the river generator and the panel after every frame; every river line's code
  decoded against the line it was made from, every picture's rows against their lines; the ring
  never taking a line a picture still needs. Its options are in the file's header.
- `mktrd.py`: the disk (TRD or SCL) with RIVERRAI.B, RIVERRAS (the speed test), RIVERRAI.C (the
  128K build), RIVERRAT (the turbo build) and, with a ROM, RIVERRAI.D.
- `mktap.py`: the tape with the BASIC loader, "Speed", the 128K build, the turbo build and, with a
  ROM, the cartridge; `rom2tap.py`, `rom2trd.py`: your ROM added to a tape, to a disk.
- `pndetect.py`: the speed test (a frame counted at $8000, 35 ticks a count; 3 000 or more: 7 MHz
  and up), for the disk and the tape.
- `over.py`, `slow.py`, `symmap.py`: `PNOVER` / `PNSLOW` by routine (`symmap.py`: the address
  and the bank at $C000 to a routine's name).
- `cycles.py`: two `PNCYC` files compared: the cycles' frames and work, the slow ones.
- `beam.py`: `PNBEAM`'s pictures against the beam: each one's window and its own start (counted
  from the INT's handler, 20-23 ticks after the INT; the beam's 17 989 is Xpeccy+'s Pentagon
  layout). `PNMACHINE=ZX128`: the 128K's 14 365 and 228 a line. `PNTURBO=2`: in the processor's ticks, twice the beam's.
- `routes.sh`: the slow pictures over the made-up player's seeds 1-27 from bridge 1 (FRAMES of
  the game's: 8 600 to about bridge 10, 18 500 to about 20), each seed's, their count, sum and
  worst: a change's gain is measured over all of them, not one route.
- `pncheck` with the turbo build: PNMACHINE=P1024, SCORPTP, ATMTP (PNATMWAIT); its sprites'
  stores checked to be in their places, B's panel A's when shown; PNFRAMES (PNCOUNT), PNHEAVY
  with PNFRAMEPROF (PNFRAMEFROM), PNLONG, PNSHOT/PNSHOTN, PNSHOTHASH (PNHASH31).
- `pncheck`'s measuring options: PNOVLO/PNOVHI (more pictures into PNOVER), PNPHASE (its ticks by
  the cycle's part), PNSPRB, PNSND, PNSKIP (a line a picture: what leaving work out could save at
  best: the sprites' bytes over empty ones, the AY when POKEY is as before, the words already on
  the screen).
