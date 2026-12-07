# River Raid on the Pentagon 128 — notes

English | [Русский](NOTES.ru.md) | [Українська](NOTES.uk.md) | [Deutsch](NOTES.de.md) | [Polski](NOTES.pl.md) | [Italiano](NOTES.it.md) | [Español](NOTES.es.md) | [中文](NOTES.zh.md) | [日本語](NOTES.ja.md)

How the Pentagon port is done and what was found on the way, with numbers. The game (its logic,
the river's generator, the objects' placement and collisions, the sound driver) is the code all
the ports share in `src/`: what was learned about it is in the Next's
[next/NOTES.md](../next/NOTES.md). Here: what is the Pentagon's own (`src/pentagon/`). The
routines one by one are in [CODE.md](CODE.md).

## The machine as it is used
- **Processor**: a Z80 at 3.5 MHz, 71 680 ticks a frame (320 lines of 224). No contention on
  the Pentagon: every bank is as fast as any other. No Z80N instructions.
- **Memory**: $4000-$7FFF is always bank 5 (screen A, then the variables, the stack and the
  Atari's RAM at $6000), $8000-$BFFF always bank 2 (the program, the cartridge at $A000);
  only $C000-$FFFF changes: bank 0 (the game), 3 (the river lines' code), 7 (the objects'
  pictures and their maps), 6 (the players' pictures, the panel's characters). A bank is put in
  by writing its whole $7FFD value in place (`BANK n`: the 48K ROM, screen A, bank n): nothing
  remembers which bank is in.
- **The screen**: only screen A. Screen B (bank 7) is never shown: its memory holds sprites.
- **Interrupts**: IM 2 (the table at $5B00, a JP at $5C5C). They are off all the time but at
  the `EI` / `HALT` that starts each picture's cycle; the INT only ends that HALT (`irq` is a
  `RET`).

## The cycle (`main_frame`)
A picture each 2 of the game's frames:

1. `EI`, `HALT`: the INT that starts the cycle.
2. The last picture's frame's rest (`gf_c`: `vbi`, `pn_frame` the panel, `ay_frame` the tones).
3. The next frame's start (`gf_a`: `read_input`, `prepare`, `display`).
4. `pic_sort` (the sprites by their rows), a wait (below), then `pic_draw`: the picture of the
   frame before, into screen A, the interrupts off. It ends past the next INT, which is not
   taken.
5. That frame's rest (`gf_b`: `main_loop`; `gf_c`).
6. The next picture's frame (`gf_a`: its `display` sets the sprites' entries, `spr_on`; `gf_b`),
   then `pic_start`: the picture is ready.

When the work takes longer than 2 frames, the HALT waits for the INT after: the picture took 3
frames and the game goes that much slower.

## Drawing behind the beam
On Xpeccy+'s Pentagon the beam reads screen row r from 17 990 + 224 r ticks after the INT, for
128 ticks. A row can be written once the beam has read it, and must be done before the beam
reads it a frame later: each row has a window of one frame. The river is drawn from the top
down (~290 ticks a row: slower than the beam's 224, so it never catches up), then the sprites,
sorted by their first rows (unsorted, a sprite high up drawn last can miss its row's
deadline). `PNBEAM` writes each picture's writes by row and `tools/beam.py` works out which
start times fit: every picture of the runs fits a start from ~21 100 to ~37 600 ticks after
the INT.

Nothing tells the time on a Spectrum, so the wait before drawing is worked out from what came
before it: `display` costs about 9 500 + 1 750 ticks per sprite of the picture (its sprites),
and the wait makes up the rest to `PIC_AT` (24 000 ticks; an all-black picture 2 500 more: its
rows are quicker than the beam, so the last row decides). In a reset's frame no sprites are
counted: its display does none of their work (the players' entries are left as they were). An
all-black picture has no sprites, and after it a loop makes it longer than a frame
(`PIC_BLACK_PAD`), so it passes the next INT as the others do: a reset's cycles take 2 frames
too, not 1 (the game no quicker while the screen is black). Outside its window: 0 of 1 499
pictures in the attract mode, 0 of 7 499 from bridge 5 and of 14 999 from bridge 80 unable to
crash, 1 of 7 499 from bridge 80 crashing often (a heavy frame: its picture 141 ticks late). In
the slow pictures the wait is ~2 200 ticks on average; in the heavy ones none.

## The river
- **A line's picture** (`render_line`, at `push_line`): `rl_make` takes the line's numbers (its
  water and bank gaps, spans.asm, as TS-Conf's) and its patterns by its place (`drot`: the bank,
  the edge, the water); `rl_draw` draws its 30 bytes into `rl_buf` in one pass from the left,
  run by run (`rl_run`: a run's whole bytes and its masked ends); a decoration's row goes over it
  (`pn_deco`, `rd_c0`-`rd_c3`).
- **Its code** (`cl_line`): from the right, a word as the one in DE: `PUSH DE`; $FFFF (black):
  `PUSH BC` (BC is $FFFF while the picture is drawn); else `LD DE,nn` / `PUSH DE`. Then
  `LD HL` with the line before's code (the next row's) and `JP (IY)`. At most 65 bytes.
- **The ring**: bank 3, $C000-$FEFF (16 128 bytes); each line's code after the one before
  (from the start again where the longest would not fit), its place in `ln_lo` / `ln_hi` by its
  number. A picture needs the 161 newest; a new line takes the place of one ~256 old.
- **The picture** (`pic_draw`): bank 3 in, BC $FFFF; the top row black; rows 1-159 a block
  each (`pp_rows`, made at the start: `LD SP` with the row's end in screen A, `LD IY` with the
  next block, `JP (HL)`), the line's code pushes the row and jumps back. Then `spr_draw`.
- **Cost**: in a slow picture the lines' code ~38 600 ticks and the blocks ~4 500; 15 `PUSH` a
  row alone would be ~26 400. `PUSH BC` for black took the lines' code from ~40 200 down.

## Sprites
- **Entries** (`sprites.asm`): one per object slot (`ds_obj`, from `display`), one per player
  (`spr_players`: the plane, its bullet, the tank, the helicopter's missile, the shell), set
  only in the picture's frame (`spr_on`): the first row, the rows, the byte, the shift (0-7),
  the width and the picture.
- **Their pictures** (`shapes_make`, at the start): every row 1.5 times as wide and moved right
  0-7 dots, a byte more a row. Single-size: 12 dots, by the parity of the first clock (2, 1, 2,
  1… or 1, 2, 1, 2…), 3 bytes; double-size 4 bytes; quadruple 7. The objects' rows by size
  (sm_map1, sm_map2, sm_map4: row r of the cartridge's shapes to j) in bank 7: 168 single rows
  × 16 blocks × 3 bytes, 40 double × 8 × 4, 80 quadruple × 8 × 7. The players' frames, but
  their empty rows above and below (`pl_make`, `pl_trim`), in bank 6: 207 rows × 16 × 3, the
  missile × 8 × 4. The bullet's single row 16 ways in `bl_tab`.
- **Drawing** (`spr_draw`, bank 2 at $9E00): per sprite by its rows (`sd_order`): its bank in
  (an object's 7: its picture by its map, `.place`; a player's 6), then 3, 4 or 7 bytes a row
  by OR, or 3 by XOR; the bullet's 3 bytes from registers. ~155 ticks a single row.
- **Before**: the singles were shifted by registers (~225 ticks a row), the doubles and the
  quadruples by the collisions' tables (HT); with two screens only 52 bytes of bank 7 were left
  for pictures. One screen freed bank 7, and moving every picture took spr_draw from ~21 400 to
  ~18 300 ticks in a slow picture.

## The panel
`pn_frame` (after each of the game's frames): the positions the game changed (`pf_dirty`), and
all of them 10 a frame after a reset; `char_put` puts a character 12 dots wide (its glyph made
wide at the start in bank 6, `pn_widen`) at its place in screen A, an odd one from a byte's
middle; `needle_put` the fuel's needle. In rows 160-191; no scrolling line, no logo.

## Sound
The pure tones on the AY (`sound_ay.asm`, the code shared with the Next and TS-Conf in
`src/ay_tones.asm`): POKEY's channel 1 (the start's beep, the events, the low-fuel beep, the
engine) on A, 3 (firing, a bonus life) on C, 2 (the helicopter's missile) and 4 (the tank's
shell) on B. After each of the game's frames, out at once. Noise is left out: the explosions,
the river's hiss.

## The start and the disk
- **The disk** (`tools/mktrd.py`): `RIVERRAI.B` (BASIC: loads the next file and starts it),
  `RIVERRAI.C` (the program and bank 0 packed by `lz_pack.lua`: ~12 000 bytes), and with your
  ROM `RIVERRAI.D`. `.scl` or `.trd`.
- **Unpacking** (`unpack.asm`): RIVERRAI.C is loaded 4K before the program's end; the unpacker
  copies itself to $6000 and unpacks bank 0 first, then the program over the file.
- **The cartridge** (`load_rom.asm`): through TR-DOS (#3D13): drive A, then B, the catalog read,
  RIVERRAI.D (in any case) to $A000. A disk error (no disk, not formatted) comes back without
  TR-DOS's question (its way to BASIC hooked). Without it: a message, then again after a key.
- **The screen**: screen A's attributes black from the start until the first picture
  (`pic_draw`); meanwhile the sprites' pictures are made.

## Speed
Ticks of the slow pictures (taking 3 frames), the made-up player from bridge 5, unable to crash
(`PNOVER`, `tools/over.py`): ~151 700 a picture against 143 360 in 2 frames.

| part | ticks |
|---|---|
| the lines' code (the river) | 38 100 |
| `spr_draw` | 18 000 |
| `dh_pf` (the players against the river) | 9 500 |
| `display` | 9 900 |
| `cl_line` + `rl_run` + `rl_make` + `rl_draw` (making new lines) | 17 700 |
| `ds_edge_test` | 5 800 |
| the blocks between rows | 4 500 |
| `sp_set` | 4 300 |
| `pic_sort` | 2 700 |
| the wait before the picture | 2 200 |

## Tried and dropped
- **Two screens** (drawn into B while A is shown, swapped at an INT): what the port had
  before. From bridge 5: 23.1 pictures and 45.9 game frames a second; one screen with all the
  above: 23.2 and 46.1.
- **Drawing in the INT** after a fixed wait of ~25 000 ticks: 21.8 and 43.4.
- **Making the new lines' code in the wait**: a line takes 4 000-9 500 ticks, and nothing tells
  how many have passed, so at most 2 lines fit with ~10 000 still waited.
- **spr_draw's preparation in the wait** (each sprite's address, picture and bank into a list):
  6 100 ticks for 3 100 less drawing, and the heavy pictures started too late: 1 617 of 14 999
  outside their windows.
- **Sorting the sprites from the last entry**: dearer (4 000 against 2 600): the slots are
  mostly in order from the first.
