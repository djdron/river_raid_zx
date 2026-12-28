# River Raid on the Pentagon 128 — notes

English | [Русский](NOTES.ru.md) | [Українська](NOTES.uk.md) | [Deutsch](NOTES.de.md) | [Polski](NOTES.pl.md) | [Italiano](NOTES.it.md) | [Español](NOTES.es.md) | [中文](NOTES.zh.md) | [日本語](NOTES.ja.md)

How the Pentagon port is done and what was found on the way, with numbers. The game (its logic,
the river's generator, the objects' placement and collisions, the sound driver) is the code all
the ports share in `src/`: what was learned about it is in the Next's
[next/NOTES.md](../next/NOTES.md). Here: what is the Pentagon's own (`src/pentagon/`). The
routines one by one are in [CODE.md](CODE.md).

## The machine as it is used
- **Processor**: a Z80 at 3.5 MHz, 71 680 ticks a frame (320 lines of 224). No contention on the
  Pentagon: every bank is as fast as any other. No Z80N instructions. The ZX Spectrum 128K (+2)
  runs the same program: 70 908 ticks a frame (311 lines of 228), banks 1, 3, 5, 7 and $4000-$7FFF
  slowed while the beam draws the screen (contention).
- **Memory**: $4000-$7FFF is always bank 5 (screen A, then the variables, the stack and the
  Atari's RAM at $6000), $8000-$BFFF always bank 2 (the program, the cartridge at $A000);
  only $C000-$FFFF changes: bank 0 (the game), 6 (the river lines' code, the colours' rows'
  code), 7 (the objects' pictures and their maps), 3 (the players' pictures, the panel's
  characters), 4 (the tank's frames, the code copied at the start), 1 (the decorations). A bank
  is put in by writing its whole $7FFD value in place (`BANK n`: the 48K ROM, screen A, bank n):
  nothing remembers which bank is in.
- **The screen**: the 128K build only screen A: screen B (bank 7) is never shown, its memory holds
  sprites. The turbo build both (*The turbo build*, below).
- **Interrupts**: IM 2 (the table at $9C00, the turbo build's at $5B00; a JP at $5C5C). Off but at the `EI` / `HALT` that
  starts each cycle and from the second frame's logic to the cycle's end, where `irq` counts them
  (`ints`, for `gf_mode`). The table (257 bytes of $5C) is put in after the start, over its code
  (`int_init`); till then I stays as BASIC left it (the interrupts are off): an I of $40-$7F makes
  the 128K's ULA snow.

## The cycle (`main_frame`)
A picture each 2 of the game's frames, or each 3 while 2 do not fit:

1. `EI`, `HALT`: the INT that starts the cycle.
2. The last picture's frame's rest (`gf_c`: `vbi`, `pn_frame` the panel, `ay_frame` the sound).
3. The next frame's start (`gf_a`: `read_input`, `prepare`) and its collisions alone (`collide`:
   no picture of that frame).
4. A wait (below), then `pic_draw`: the picture of the frame before, into screen A, the
   interrupts off. It ends past the next INT, which is not taken.
5. That frame's rest (`gf_b`: `main_loop`; `gf_c`).
6. In a cycle of 3 (`gf_three`): one more frame with no picture (`gf_extra`).
7. The next picture's frame (`gf_a`; `display`: the collisions and the sprites' entries in one
   loop; `display_done`; `gf_b`), then `pic_start`: the picture is ready.

From the second frame's logic on the interrupts are on and counted (`irq`, `ints`). When a cycle
of 2 has passed its second INT (more than 2 frames of work: fast flight on the late bridges, 4
new lines a cycle at ~5 300 ticks each), the next cycles take 3 frames (`gf_mode`,
`GF_THREE`): the game keeps the Atari's speed, the pictures are 16.7 a second instead of 25
while it is heavy. They stay of 3 while the middle frame ends past the second INT, then 16
cycles more; a cycle of 3 done before its second INT waits for it. Before, a cycle that did not
fit took 3 frames for 2 of the game's: the game slower (27 routes from bridge 50: 48.6 of its
frames a second, now 49.8; pictures 24.3 a second, now 23.0).

## Drawing behind the beam
On Xpeccy+'s Pentagon the beam reads screen row r from 17 990 + 224 r ticks after the INT, for
128 ticks. A row can be written once the beam has read it, and must be done before the beam
reads it a frame later: each row has a window of one frame. In colour the colours' rows are put
first (their code, 18 rows of 30 attributes), then the river from the top down (~290 ticks a
row: slower than the beam's 224, so it never catches up), then the sprites in a fixed order,
the top ones first (the bullet, the missile, the shell, the objects' slots from the top down,
the tank, the plane at the bottom): the sprites are drawn sooner, further from the beam.
`PNBEAM` writes each picture's writes by row and `tools/beam.py` works out which start times
fit: with the river's order and the sprites' as drawn, every picture of the attract mode fits a
start from ~20 500 to ~31 100 ticks after the INT, of the made-up player from bridge 80 unable
to crash from ~21 500 to ~22 600. The beam's start was checked against Xpeccy+'s layout of the
Pentagon's frame (448 × 320 dots: the INT at line 287, dot 384; the screen from line 48, dot 74:
17 989 ticks); `beam.py` counts from the INT's handler (`INT_AT`), 20-23 ticks later, so its
windows are that much too careful.

Nothing tells the time on a Spectrum, so the wait before drawing is worked out from what came
before it: (`PIC_AT` 24 000 − `PIC_BASE` 8 440 − `PIC_SPRITE` 1 100 a sprite of the picture) ticks,
26 a step, none at 0 or below (a count of exactly 0 once made it 65 536 steps, ~24 frames); an
all-black picture 2 500 more (its rows are quicker than the beam, so the last row decides). In a
reset's frame no sprites are counted. The work before the picture varies with the same sprites, so
the formula is a compromise: a picture that starts too early has its top rows written before the
beam has read them (a seam: the river's top a frame early) or a sprite's row read with the river
new and the sprite not yet drawn (that frame the sprite is missing: the objects flicker); one that
starts late makes the cycle longer. Only the work after the picture's start shortens the cycle;
work saved before it goes into the wait. 27 routes from bridge 50: 423 pictures with a seam, 292
with a sprite missing, of ~110 000; on bridges 1-10 none. `PNBEAM` and `tools/beam.py` measure it,
`PNCYC`'s fourth column is each cycle's wait. An all-black picture has no sprites, and after it a
loop makes it longer than a frame (`PIC_BLACK_PAD`), so it passes the next INT as the others do
(the game no quicker while the screen is black). On the 128K the beam is ~3 600 ticks earlier and a
line 228 ticks long, so there `PIC_AT` is 19 000 (`PIC_AT_128`): at the start `int_init` counts
from one INT to the next (18 ticks a count: a Pentagon ~3 982, a 128K ~3 939) and below 3 960 sets
the 128K's wait.

## The ZX Spectrum 128K
The same program runs on the ZX Spectrum 128K and +2, from tape (`river_raid.tap`). Measured on
Xpeccy+'s 128K (`PNMACHINE=ZX128`: its layout ULA.128, its contention), 27 routes from bridge 50:

- With the Pentagon's timing: 8 020 seams (the Pentagon's 423). There the beam reads row r at
  14 365 + 228 r ticks after the INT; the picture, slowed, took a median 73 000 ticks (the
  Pentagon's 61 300).
- Most of the slowing was the lines' code run from bank 3: moved to bank 6 (the players'
  pictures to bank 3, read far less), with `PIC_AT` 19 000: 2 879 seams; `pp_rows` moved from
  $6B00 into the ring's bank: 2 124. The rest is the writes into the screen, slowed on any 128K.
- Now: the game 49.8 of its frames a second, 21.2 pictures a second (the Pentagon's 23.0), 2 081
  seams, 288 sprites missing.
- The ULA's snow: with the IM 2 table at $5B00 (I $5B) every refresh read the slowed memory, 8.2
  million of them in a game; with the table at $9C00 none.

## Faster than 3.5 MHz
On the turbo machines the disk and the tape load the turbo build (*The turbo build*, below); the
128K build still keeps up when the turbo is switched on under it, as this section tells.
Xpeccy+'s Pentagon 1024 has a 7 MHz turbo (Alt+T): the processor twice as fast, the frame and
the beam the same. Before, the program did not know: a cycle of 2 frames ended before the first
INT, the HALT took that one, and the game ran up to 95 of its frames a second.

A picture every frame does not fit in the old order (the picture, then the frame's work): behind
the beam the river's last row can be written only after the beam has read it, ~107 000 of the
processor's 143 360 ticks after the INT, so the picture ends at ~130 000 and the work (20 000-55
000) passes the next INT. So in a cycle of 1 the work comes first and the picture after it: its
start is then the work's time plus the wait. The work was measured by part (`PNLSEG`, `PNLSYM`):
it grows with the sprites (2 250 a sprite: `PIC1_SPRITE`) and with each new river line (0-2 a
frame, 6 000 each: `PIC1_LINE`); what is left varies by ~2 600 ticks (by the sprites alone ~3
300-4 000), spread over the river's decorations. `PIC1_AT` (77 000) and these were fitted to
`PNBEAM` (bridges 1, 20 and 50, `-stress` and the made-up player: every picture in its window
with ~1 800 ticks to spare, the fewest late). Before, with the sprites alone, the made-up player
from bridge 50 had 97 pictures of 2 790 start before their window (torn); none now. A late cycle
of 1 is followed by `GF_TWO` (1) cycle of 2 (2: 47.0 pictures a second with `-stress` from
bridge 50, 4: 45.6; none at all: the game slowed to 45 of its frames a second and the speed was
measured again).

Where cycles of 1 are late again and again (the user's Scorpion ZS 256 Turbo+ at 7 MHz: 41 in about 1.5 screens) a picture every frame and every other in turn judders worse than 3.5 MHz. So the cycles of 2 after a late one are doubled each time (up to `GF_BACK`, 64) while fewer than `GF_OK` (32) cycles of 1 came on time since the last stretch, and back to `GF_TWO` after that. The Pentagon 1024 at 7 MHz, the made-up player from bridge 50: 97 late, 196 changes of the cycle, 48.4 pictures a second before; 30, 88, 45.3 now. The Scorpion with its work 6 000 ticks heavier, `-stress` from bridge 50: 248, 498, 45.8 before; 38, 133, 34.5 now.

The start was then moved 2 000 ticks earlier (`PIC1_AT` 77 000; the Scorpion's 1 000: `PIC1_AT` less 19 200). What the sprites and the new lines leave of the work's spread is shared by many routines (the score's digits, the river's decorations, collisions, the banks), none of them a tenth of it, so a few counts give no better guess of the work; with as few torn pictures (0.2%) the start can be no earlier. Late cycles of 1 at 7 MHz, the made-up player from bridge 50 (3 000 frames): the Pentagon 1024 30 → 17, the Scorpion 19 → 14.

The speed cannot be told from a cycle's ticks: a cycle of 2 at 3.5 MHz and one of 1 at 7 have
the same ticks to their INT, and the first INT of a cycle of 2 is lost in the picture (the
interrupts off). So it is measured: a frame counted from one INT to the next, at the start
(`int_init`), once in each reset (one frame lost, the screen black then) and after `GF_LATE` (3)
late cycles of 2 running (the turbo off: seen in ~10 frames, `PNTURBOAT=500:1`). The turbo
switched on mid-game is seen at the next crash (`PNTURBOAT=500:2`: at the crash 526 frames
later).

At 14 MHz (`PNTURBO=4`, the ZX Evolution's turbo) the beam has passed the river's last row only
~214 000 of the frame's 286 720 ticks after the INT, but the frame's work and the picture
(together under 130 000) fit after it with room: cycles of 1 only, `PIC4_AT` fitted as above
(every picture in its window with ~8 800 ticks to spare, the last ending ~11 000 before the next
INT), none late in any run measured. Two things showed only there: the INT's pulse outlasts
`int_init`'s handler and the measuring's HALT, so the same INT was taken twice and the count
came out ~0 (now under 256 counts it is not taken); and from 7 to 14 MHz a cycle of 1 came out
"late" (its count past 2 200) and cycles of 2 then ran 2 frames in 1, until a count over 4 400
at 7 MHz was made the sign of a faster turbo.

The Scorpion ZS 256 Turbo+ (`PNMACHINE=SCORPTP`): 316 lines a frame, its beam on screen 14 404
ticks after the INT, as the 128K's (its count from INT to INT is a 128K's: its waits are those).
Its turbo waits on every RAM access while the beam is on the screen (*Memory waits*, below), so
the work is longer: its own fit
(`PIC1_128`: `PIC1_AT` less 19 200; 2 500 a sprite, 7 000 a line), 49.4-50.0 pictures a second
at 7 MHz, before 35.9-45.5. Its turbo switched on before a game starts is taken at that game's
reset.

## The turbo build (two screens)
Behind the beam a picture every frame at 7 MHz has its river's last row written only ~107 000 of
the frame's 143 360 ticks after the INT, and the start of the picture must be guessed from the
work before it. The turbo build (`BUILD_TURBO`, `cfg.inc`: `PN_TWO_SCREENS`, `PN_RING_8000`,
`PN_SPR_PLAIN`) draws into the screen not shown (screen B, bank 7 at $C000, while A is shown,
then A) and shows it from the next INT (`pic_flip`, in `gf_mid`'s wait): no beam, no wait,
never torn. The picture is drawn first in the cycle, right after the INT, with the interrupts off:
a whole frame for it, and no INT can come in it.

- **Room.** Screen B is bank 7, seen only at $C000, where the 128K build keeps the lines' code
  (bank 6) and the sprites' pictures (banks 7, 3, 4: ~27 KB made moved). So whatever a picture
  needs went elsewhere: the lines' ring to the page $8000 ($8A77-$B3FF, 10 633 bytes, over the
  start's code; the IM 2 table to $5B00: the turbo machines have no snow), the line builder to
  bank 4 (`lm_*.asm`, `late_*.asm`), the panel's code to bank 3 (`panel_put.asm`), the colours'
  code (`colour_a.asm`, `AT_SLOTS` 32 × 65) and the sprites' drawing (`spr_draw7`) into bank 7
  past screen B. Bank 7: screen B $C000-$DAFF, the maps $DB00, the pictures unmoved (`u1`, `u2`,
  `u4`, `ppl`, `pmis`), the tank's frames, `spr_draw7` ($EB18), the colours' code, ~90 bytes free.
- **The river's rows** are pushed through $C000 for both screens: `pd_rows` (in the page $8000)
  puts bank 5, screen A, at $C000 for A's rows and keeps bank 7 for B's; the blocks' `LD SP` are
  $C000 and on; the last block goes to `pd_end` (bank 7 again, `pp_end`). The colours' rows' 18 blocks are there twice, one set for each screen (`at_rows`, `at_rows_b`: `at_go` jumps into the one of the screen drawn; switching their stack instead, `pt_swap`, cost ~800 ticks a picture).
  The interrupts are off in the whole picture (before, they were on in the rows: `irq_pic`
  pushed only its return into the row being pushed, and the colours' rows' border was made black
  again after; with the picture first in the cycle neither is needed: the work on the Pentagon
  1024 SL from bridge 80 90 018 → 89 082 ticks a frame).
- **The sprites** are kept as they are and moved while drawn (`spr_plain.asm`, the interrupts off
  in it, `POP` on the pictures): a single's row (2 bytes, the jets' too) by `POP DE` moved in E,
  D, A (right by n < 5, else left by 8 − n), a double's (3) by `POP DE`, `DEC SP`, `POP AF`
  (AF' the third's part), a quadruple's (6) by 3 `POP BC` through the shift tables (`HT`), the
  tank's (its mask and picture, 3 bytes each) by `POP`, moved in E, D, C, A by a step chain
  entered at its shift, AND NOT then OR. The rows go down by `INC H` and are counted by the
  character (`DJNZ`, `.nx` at its end). Nothing past the screen's edges: an object past the
  right one `.redge`, the tank by its bytes on the screen only (its row's stores entered and left
  where the edge is: `.tktab`), the bullet `.rbe`. `spr_draw7` with the full-speed player from
  bridge 50: 29 400 ticks a picture with the shift tables, 26 300 now.
- **The panel** is drawn into screen A (`panel_put.asm`, both builds: each character's rows by
  `INC D`, the rows' places constants); the positions changed are marked in `pn_bits` (8 bytes,
  a bit each; the needle a bit of `pn_any`) and copied to B by `pn_copy` (bank 7), before B is
  shown (`pic_flip`). Copying the whole panel (~24 500 ticks) was most of the late cycles.
- **The cycle**: at the INT the picture of the cycle before into the screen not shown (the
  interrupts off), then the interrupts on and the frame's work; `gf_mid` waits for the next INT
  by `HALT` and shows the picture (`pic_flip`). A late cycle of 1 (an INT come before its end)
  does not wait: the next cycle starts at once, draws no picture (the one before is not shown
  yet) and shows it at its INT; cycles of 1 go on. 3 late ones running (`GF_LATE`) measure the
  speed again. Before, the picture came after the work: a late cycle's INT could come while the
  sprites were drawn with the interrupts off and be lost, and late cycles of 1 brought cycles of
  2 (the back-off, past `GF_TWOS` of them for good, `GF_STAY`); on the Scorpion from bridge 80
  the game 48.0 of its frames a second, now 49.6.
- **Heavy frames** (the full-speed made-up player from bridge 80, 60 000 frames; work of 130 000
  ticks or more against the rest): +27 000 ticks, of it the sprites +10 400 (14-16 on the screen
  against 10, the tank in nearly all of them, often past an edge), the objects' entries and tests
  +4 800, the new river lines +3 300 (two a frame, both with a decoration), the colours' rows
  +1 500. A tank costs ~5 200 ticks (~10 rows on the screen, ~440 each: its stores ~270, its
  moving ~130); past an edge its rows went through a buffer (+268 a row), now its bytes on the
  screen only: the heaviest frame 141 500 → 139 700 ticks. The decorated lines' runs (~140 ticks
  a line through `cq_bank` for nothing) and `ds_obj` (~370 a slot) leave ~0.2K each to win.
- **On the Pentagon 1024 SL at 7 MHz** no cycle late in 110 000 frames from bridge 80 at full
  speed; 50.0 pictures a second in every run measured (README.md), at 14 MHz too.

## Memory waits on the turbo machines
"7 MHz" runs as fast as its memory lets it:

- **Pentagon 1024 SL** (Xpeccy+'s): no waits at 7 MHz.
- **Scorpion ZS 256 Turbo+**: its memory (41256, screen included) is shared with the video,
  4 cycles of the memory to 8 dots. Its turbo's PLD (`turbo.jed`, TURBO 15.3, in
  [romychs/Scorpion256TPlus](https://github.com/romychs/Scorpion256TPlus)) runs the processor
  off the 7 MHz dot clock and holds WAIT on a RAM access (not the ROM's) till `RAS_` is in its
  free phase, and on the screen's lines `H1` too: one dot in four there, one in two on the border;
  each I/O access waits too, and while INT is up the turbo is off. At 3.5 MHz the processor's
  accesses fall into its free phases by themselves. Xpeccy+ models it from that repository
  (`hardware/scorpion.c`, `scotp_cont`). The turbo build's work there is ~12% more than on the
  Pentagon 1024 and the frame 70 784 × 2 ticks: 49.0 pictures a second from bridge 80 (157 late
  cycles in 20 000 frames), the game 49.8 of its frames a second.
- **ATM Turbo 2+** (v7.10's schematic): its memory is 16 bits wide (two rows of 8 565RU7, `WE0`,
  `WE1`, their data latched by D40-D44), a cycle every 4 ticks of 14 MHz (D15 from `F1`), the
  processor's clock (`FZ`) from the same register. In turbo a RAM access (`RAMCS`, not a refresh)
  sets D69, which holds WAIT; the request is taken at the next cycle's boundary (D68 by `R`), that
  cycle is the processor's (`DIS`), and `WRES` (`R` OR `DIS`) clears it; refreshes go to the video.
  So it waits only for its memory's next cycle, 0-1 ticks or 1-2 (the gates' delays decide; one
  polarity was taken by what the circuit must do). The frame is 69 888 × 2 ticks. Measured on the
  Pentagon's core with its frame and waits (`PNMACHINE=ATMTP`, the full-speed player from bridge
  80, 20 000 frames): no waits 50.0 pictures a second; 0-1 ticks (0.34 an access, 8% of the
  ticks) 29.7, the program choosing cycles of 2 at its start; the video keeping one cycle in four
  besides 46.5; 1-2 ticks (29%) ~24, the speed taken for a slower class and the game too quick
  (69-73 of its frames a second). The speed's measuring is not steady with memory waits: for
  later. Xpeccy+'s ATM Turbo 2+ has no turbo waits. The program does not switch any turbo on:
  the user does, before loading.

## The river
- **A line's picture** (`render_line`, at `push_line`): `rl_make` takes the line's numbers (its
  water and bank gaps, spans.asm, as TS-Conf's), its patterns by its shade and its place (the
  bank's few dots, the edge every other dot, the water clear); a simple line (two or four shores,
  no decoration: `cq_make`) is made straight into code from its shores (`cq_body`: the runs of
  whole words, each shore's edge a ready piece, `cq_pieces`, `cq_road` by the bank's shade);
  else `rl_draw` draws its 30 bytes into `rl_buf` run by run (`rl_run`), a decoration's row over
  it (`pn_deco`, `dk_put` from the decorations made moved at the start in bank 1).
- **Its code** (`cl_line`): from the right, a word as the one in DE: `PUSH DE`; $FFFF (black):
  `PUSH BC` (BC is $FFFF while the picture is drawn); 0 (the water): `PUSH AF`; else
  `LD DE,nn` / `PUSH DE`. Then `LD HL` with the line before's code (the next row's) and
  `JP (IY)`. At most 65 bytes.
- **The ring**: bank 6, $C000-$EFFF; each line's code after the one before (from the start
  again where the longest would not fit), its place in `ln_lo` / `ln_hi` by its number. A
  picture needs the 161 newest; a new line takes the place of one ~256 old.
- **The colours** (in colour: `colour_on`, the C key): a block of 8 lines has one row of
  attributes, worked out at its middle line (`at_make`: the bank's cells green, those with water
  cyan, the road's white) and made into code as a line's (`at_build`: `PUSH BC` green, `PUSH AF`
  cyan, `LD DE,nn` / `PUSH DE`), 32 places at $F500 of bank 6. A picture runs them first
  (`at_go`, `at_rows`: their own blocks), the river's top 16 rows black.
- **The picture** (`pic_draw`): bank 6 in; its first jump set when the picture's kind changes
  (`at_kind`: in colour the colours' rows, else straight to the river's); BC $FFFF, AF 0; rows
  0-159 a block each (`pp_rows`, made at the start: `LD SP` with the row's end in screen A, `LD IY`
  with the next block, `JP (HL)`), the line's code pushes the row and jumps back. Then `spr_draw`.
  The blocks are made at $6B00 and copied to $F000 of bank 6, where they run (the 128K's
  $4000-$7FFF is slowed).
- **The decorations** (`dk_gen`, at the start, in bank 1): per width (3, 4, 5, 6, 8, 10 bytes)
  and 4 shifts (its first dot 0, 4, 8, 12 in its word; an odd shift is the next even one's, 2 dots
  to the left: `dk_find`), per row its words already put over each of the bank's patterns ($FF, 0,
  $DD, $77, $AA: the pattern AND its mask, OR its picture), 14 620 bytes. A simple line's
  decoration is then a copy by LDIs into `rl_buf` (`dk_putb`), another pattern (a flashing line's
  $55) worked out from the $FF and 0 rows. `dk_find` keeps the last decoration's row (`dkc_*`):
  the next line's is the next block, found by its place.
- **Simple lines** (`cq_make`, `cq_body`): two shores or four (an island), the decoration's
  words in a bank's run (`cq_deco`, `dk_putb`; `cq_bank` puts them in as `LD DE,nn` / `PUSH DE`,
  the run's words either side of them in place, no call), or over a shore's piece's word
  (`dk_putbx`, `cq_bodyx`: that word patched in `cq_pieces` while the line's code is made,
  `cq_fix` puts it back; an island's twin shores by `cq_bankb`), and a narrow island whose two
  shores share a word (`cq_bodyj`, `cq_join`: the word made from both by `cr_masks`, which must
  start a page). The pieces' page by the line's phase (`cq_hi4`, by `rl_cache`).
- **Cost**: in a slow picture the lines' code ~38 700 ticks and the blocks ~4 000; 15 `PUSH` a
  row alone would be ~26 400. Making a new line ~5 300 ticks with the game's part in a slow
  picture (~4 100 on average): those have 4 new lines, nearly always all with a decoration (its
  words through `rl_buf`: the decorations' bank and the ring's are both at $C000; each
  `LD DE,nn` / `PUSH DE` in the code), and the colours' row again.

## Sprites
- **Entries** (`sprites.asm`): one per object slot (`ds_obj`, from `display`), one per player
  (`spr_players`: the plane, its bullet, the tank, the helicopter's missile, the shell), set
  only in the picture's frame (`display`), in the order they are drawn: the first row, the rows,
  the byte, the shift (0-7), the width and the picture.
- **Their pictures** (`shapes_make`, at the start): every row 1.5 times as wide and moved right
  0-7 dots, a byte more a row. Single-size: 12 dots, by the parity of the first clock (2, 1, 2,
  1… or 1, 2, 1, 2…), 3 bytes; double-size 4 bytes; quadruple 7. The objects' rows by size
  (sm_map1, sm_map2, sm_map4: row r of the cartridge's shapes to j) in bank 7: 168 single rows
  × 16 blocks × 3 bytes, 40 double × 8 × 4, 80 quadruple × 8 × 7. The players' frames, but
  their empty rows above and below (`pl_make`, `pl_trim`), in bank 3: 207 rows × 16 × 3, the
  missile × 8 × 4. The tank's frames with a mask (its dots and those next to them) in bank 4
  (`tk_make`). The bullet's row 16 ways in `bl_tab`, 2 dots wide at either parity.
- **By the picture**: the fuel depot and the player's plane always by their even clocks'
  picture (the thicker one), the balloon by a mixed one (its ropes thin on both sides:
  `sp_seta`, `ds_obj`); the bridge's rows dithered $77 / $DD (`bd_make`), darker than the road.
- **Drawing** (`spr_draw`, at $A000, copied from bank 4 at the start): per entry its row's
  address in screen A by `sd_rlo` / `sd_rhi`, its bank in (an object's 7: its picture by its map
  and `sd_base`; a player's 6), then by its width: 3 or 4 bytes a row by `POP` and OR, 7 by OR,
  the jets 3 by XOR, the tank by its mask (AND, then OR), the bullet's 3 bytes from registers.
  The rows go left to right and back in turn (the odd rows of the pictures stored the other way
  round at the start, `zz_make`; the first row's way by its address's bit): no `DEC L` back to
  a row's start.
- **Before**: the singles were shifted by registers (~225 ticks a row), the doubles and the
  quadruples by the collisions' tables; then all pictures made moved (~18 300 ticks in a slow
  picture), `POP` and the rows' addresses by table, no sorting (the order fixed), and the rows
  in turn: ~16 500 now in a slow picture (~13 200 counted before was the profile naming part
  of it by the start's labels: `tools/symmap.py` now leaves those out).

## The panel
`pn_frame` (after each of the game's frames): the positions the game changed (`pf_dirty`), and
all of them 10 a frame after a reset; `char_put` puts a character 12 dots wide at its place in
screen A, 8 rows without a loop: an even one from a byte (`pn_wfont`, made wide at the start in
bank 3, `pn_widen`, each dot by 2, 1, 2, 1…), an odd one from a byte's middle (`pn_wofont`: the
same moved 4 dots at the start), each of its rows the next by `INC D`, the character row's end
at its known place (`panel_put.asm`, `PN_CROSS`; the rows' places constants): ~820 ticks (~950
with a row's address worked out, ~1 900 before the characters were made wide). `needle_put` the fuel's needle by
OR, keeping the 20 bytes under it (`pn_under`); when it moves `needle_off` puts them back (the
gauge's characters were drawn again before: ~1 200 ticks a move less, ~3 400 at a character's
edge). The needle is drawn again only when it moves and after all the panel is drawn (taken
off first): the characters that change (the score, the bridge) are never under it. In rows
160-191; no scrolling line, no logo.

## Sound
Everything on the AY (`src/ay_one.asm`, `src/sound_ay_noise.asm`, shared with TS-Conf's and the
Next's sound at 3.5 MHz; the pure tones by `src/ay_tones.asm` as on every machine): POKEY's
channel 1 (the start's beep, the events, the low-fuel beep, the engine) on A, 3 (firing, a bonus
life) on C, 2 (the helicopter's missile, explosions) and 4 (the tank's shell) on B, 2 before 4.
POKEY's noise (the 17-bit counter: the engine's rumble, a crash, explosions, the shell's burst)
is the AY's noise (its slowest, period 31) through a low tone of 16 × (AUDF + 1): the noise
only while the tone is high, so it rumbles at about the pitch the Atari's does. The missile
(POKEY's 4-bit counter) is a tone of 27 × (AUDF + 1) with the noise: a buzz. After each of the
game's frames, only the registers that changed are put out (`ay_out`, `ay_shown`).

## The start and the disk
- **The disk** (`tools/mktrd.py`): `RIVERRAI.B` (BASIC), `RIVERRAS` (the speed test,
  `tools/pndetect.py`: a frame counted at $8000, 35 ticks a count), `RIVERRAI.C` (the 128K
  build: the program, bank 0 and bank 4's code packed by `lz_pack.lua`), `RIVERRAT` (the turbo
  build, packed the same way), and with your ROM `RIVERRAI.D`. BASIC runs the test: a count of
  3 000 or more (7 MHz and up) loads `RIVERRAT`, else `RIVERRAI.C`. `.scl` or `.trd`.
- **Unpacking** (`unpack.asm`): RIVERRAI.C is loaded below the program's end; the unpacker
  copies itself to $6000 and unpacks bank 0 first, then the program over the file.
- **The cartridge** (`load_rom.asm`): through TR-DOS (#3D13): drive A, then B, the catalog read,
  RIVERRAI.D (in any case) to $A000. A disk error (no disk, not formatted) comes back without
  TR-DOS's question (its way to BASIC hooked). Without it: a message, then again after a key.
  The OS font it needs is loaded over tables filled only once the river runs.
- **The tape** (`tools/mktap.py`, built with `-DTAPE`): the BASIC loader (`CLEAR`, `LOAD "" CODE`,
  `RANDOMIZE USR`), "Speed" (the test), the 128K build's packed program, the turbo build's
  (`-DTAPE -DBUILD_TURBO`), loaded over it at 7 MHz or more, else passed over by the 128K
  build's cartridge loading; the cartridge from the tape
  (`load_tap.asm`: the ROM's LD-BYTES, the next block 8192 bytes long, a header before it passed
  over). `tools/rom2tap.py` adds your ROM to a tape, `tools/rom2trd.py` to a disk (TRD or SCL). While the program loads all is black (`BORDER 0`, `PAPER 0`, `INK 0`, `CLS`, `POKE 23624,0`: the "Bytes:" unseen too); while it waits for the cartridge, a message on blue ("Insert the cassette with the cartridge River_Raid.rom"), then black again till the first picture (`pncheck`'s `PNTAPSHOT=prefix`: the screen every 100 frames).
- **The start's work**: the sprites' pictures, the panel's characters, the decorations made
  moved, the tank's frames, the pictures' odd rows turned, the bridge dithered; then bank 4's
  code is put in place (`at_install`: `spr_draw`, the colours' code, the AY's noise), and last
  `lt_install` copies the code the start does not need (`render_late.asm`: the simple lines'
  code, the decorations on a line, `sd_base`, `pl_base`) over the start's own code. Screen A's
  attributes are black until the first picture, which sets the panel's rows (white paper); the
  river's are `at_kind`'s from the next one (in colour the 16 rows above the river stay black).

## Speed
In colour, on Xpeccy+'s Pentagon and ZX Spectrum 128K (`pncheck`: the game's frames a second of
50, pictures a second of 25; the made-up player unable to crash; the start's time counts too):

| run | Pentagon: game | pictures | cycles of 3 | 128K: game | pictures | cycles of 3 |
|---|---|---|---|---|---|---|
| the attract mode, 3 000 frames | 47.5 | 24.8 | 24 of 1 482 | 47.3 | 24.9 | 17 of 1 488 |
| from bridge 1, 9 000 frames | 49.1 | 24.9 | 46 of 4 479 | 49.0 | 24.6 | 153 of 4 428 |
| from bridge 5, 15 000 frames | 49.4 | 24.7 | 157 of 7 427 | 49.3 | 24.1 | 557 of 7 235 |
| from bridge 80, 30 000 frames | 49.6 | 23.1 | 2 286 of 13 907 | 49.5 | 21.4 | 4 375 of 12 877 |
| `-stress` from bridge 80, 30 000 frames | 49.3 | 19.5 | 6 610 of 11 818 | 49.5 | 17.6 | 8 938 of 10 589 |

The game keeps the Atari's speed: what does not fit into 2 frames goes into cycles of 3 (*The
cycle*, above). What is lost are the frames of the cycles of 2 that do not fit before the cycles
of 3 start. 24 routes of bridges 1-20 (seeds 1-24, 18 500 frames each), the Pentagon: the game
50.0 frames a second (173 lost), 24.8 pictures a second, 3 828 cycles of 3 of 220 211, 30
pictures with a seam and 18 with a sprite missing; the 128K: 49.9 (603 lost), 24.3, 13 240, 470
and 222. `tools/routes.sh` plays seeds 1-27 from bridge 1: a change is measured over all of
them, not one route.

A cycle of 3 comes where the river is at full speed (4 new lines a cycle), with decorations and
many objects at once; its work is ~158 700 ticks (three of the game's frames and one picture),
a cycle's on average ~145 900 with the wait before the picture. By routine (`PNOVER`, `PNPROF`,
the Pentagon, the 24 routes above):

| routine | a cycle of 3 | on average |
|---|---|---|
| the lines' code (the river) | 38 000 | 37 000 |
| `spr_draw` | 15 600 | 13 400 |
| `collide` | 8 300 | 3 700 |
| the wait before the picture | 7 800 | 9 000 |
| `dh_pf` (the players against the river) | 6 800 | 4 500 |
| `cq_bodyp` | 5 000 | 2 200 |
| `display` | 4 400 | 3 700 |
| the blocks between rows (`pp_rows`) | 4 000 | 4 000 |
| `move_objects` | 4 000 | 2 500 |
| `dh_lists` | 3 100 | 2 200 |
| `draw_line` | 2 600 | 1 100 |
| `ds_obj` | 2 500 | 2 000 |
| `sound_driver` | 2 200 | 1 500 |
| `scroll_objects` | 2 200 | 900 |
| `cq_make` | 2 200 | 800 |
| `rl_make` | 2 100 | 900 |

The test build's `test_ghost` is ~340 ticks a picture the game has not. `PNCYC` (each cycle's
frames, work and wait) and `tools/cycles.py` compare two builds cycle by cycle on the same game.

What made it quicker since the first version (the shared code's parts in [../CODE.md](../CODE.md)):
an object's edge test keeps its lines' narrowest water per slot (`es_tab`: both gaps, its width),
also while cut at the river's end, and is done only where the game reads it (`moveObjects`: an
object's alternate frames, awake; the C++ port's too), the tank on the bank road keeps its lines'
bank gaps and its result while it stands (as its first row that touches, so also while cut at
the river's end), no collisions with explosions (the game acts on none; the C++ port's too),
the plane's and the tank's rows against the river by a short loop of their own, the missile's
and the bullet's by their box alone, objects above all three sprites skip their collision tests
(`.lmin`), the sprites' rows in turn (above), the colours' rows before the river's; the
decorations' rows found from the last one and put into a simple line's words (over a shore's
piece's word too), narrow islands as simple lines, the panel's characters made moved and the
needle off by the bytes under it.

Since then: the decorations' rows kept over the bank's patterns and copied by LDIs, the next
one found from the last one's place, the bank's runs beside them without a call; the water's
words by `PUSH AF` (0); the panel's numbers checked against what is shown before anything else;
the colours' rows' loop by DJNZ; `dh_lists`' sprites' ends unrolled.

## The ZX Spectrum 48K build (work in progress)
`BUILD_48K` (`cfg.inc`: `PN_48K`, `PN_ONE_SCREEN`, `PN_SPR_PLAIN`, `PN_DECO_PLAIN`; `make z48`,
`make tap48`): the turbo build's sprites (unmoved, moved while drawn) and the 128K build's one
screen, in 48K with no paging: banks 5, 2 and 0 for good, the `BANK` macros empty. In colour as
on the 128K (the attributes by blocks of 8 lines: `colour48.asm`; C black and white, the river's
paper white), the AY's sound as on the 128K.

- **Memory.** The page $8000 holds the program (`render48.asm`, `panel_put.asm`,
  `spr_plain.asm`, the late code), the objects' maps, the IM 2 table, the sprites' pictures
  (`u1`, `u2`, `u4`, `ppl`, `pmis`, the tank's frames); bank 0 the game. Data kept twice went:
  the plane's odd rows (it is always even), the tank's rows (built in the screen for `tk_make`),
  the slack of the tank's frames (77 rows), `sx_dot` (worked out from `rl_dots`: `sx_get`), the
  IM 2 table's alignment gap. The AY's sound (~1 000 bytes: its code ~530, `ay_fpal` 256, the
  noise's code 168) came back when the ring needed 16 slots fewer (below): `ay_fpal` in the low
  variables, the noise's code past them ($5EC0, copied there by `start`; the stack's room 128
  bytes, 64 the most seen: PNSPLOW, PNFREE), `ay_fntsc` (not used) made over the $5B00 slots
  before they are. Free after it: 13 bytes and a slot. The Atari's RAM's bits never written in
  the long runs (PNFREE: $60CC-$60FF, $64C6-$64FF, $6557-$65FF, $7040-$70FE) hold 8 slots, `rq`
  and its variables; `start_attract` clears the pages $6000, $6500 and $7000
  (`clear_atari_vars`, the panel's), before `spans_clear`, so nothing kept there may be needed
  after it (the AY's noise's code there was lost). The colours' code (`colour48.asm`, with
  `main48.asm`'s) is copied at the start into the cartridge's data the game never reads
  ($B500-$B7F3), their table `AK` at $B800.
- **The picture.** A ring of the lines' code, as on the 128K but shorter (`cl_gen`, from
  `rl_buf` after `rl_draw` and `pd_put`): from the right 15 `PUSH`es, then `JP (IY)`; $0000 by
  `PUSH AF`, $FFFF by `PUSH BC` (AF, BC so while the picture is drawn), the line's first other
  word into DE once and `PUSH DE`, the rest by HL: `LD HL,nn`, or `LD H,n` / `LD L,n` where one
  byte changed. Counted on 718 lines in play: 207.9 ticks a line against 225.5 in the 128K's
  code (`LD DE,nn` / `PUSH DE` and its `LD HL,nn` / `JP (IY)`); the gain is mostly the room.
  `cl_gen` ~165 ticks a word (the word in B, C, DE's and HL's words in its own `CP`s, their
  loads' `JR`s patched once loaded: as fast as with them in variables, 8 slots more; a short way
  for a word as the one before was slower: few are). `cl_make` puts it at the ring's next place
  (`rv_regs`' pieces, 32-byte units: the page $8000 up to the cartridge's data, the freed
  `ov_exp4` at $6600, the `pd_edge` page, bank 0's end, $5B00, the Atari's RAM's free bits),
  through `cl_tmp` where the piece lacks `CL_MAX` (62) bytes; `cl_drop` turns the oldest lines
  whose code was written over into `cl_black` (15 `PUSH BC`), and `CL_AGE` (240) keeps them
  fewer than 256. The river's rows from `RV_TOP` (16) only, the top 16 black; a line made into
  code 16 lines late (`RQ_LAG`), its colour and decoration kept in `rq` (16 entries of 8 bytes).
  `pic_draw` → `rv_draw` → `rv_rows`: its loop in the other registers (the lines' code uses
  neither): HL' the row's end in the screen, DE' its line in `ln_lo`/`ln_hi`, B' the rows left;
  each row the line's code by `JP (IX)`, SP from HL', back by `JP (IY)` (AF' holds $0000): 116
  ticks a row's step (131 with the screen in IX and the line in the loop's own code); the INT
  (`int48.asm`) puts back only the 2 screen bytes under SP. The collisions' shifted pages
  (`HT_LO`, `HT_HI`) are `spr_plain`'s quadruple pictures' (the bridge) too: given to the ring
  once, they drew the bridges black; they are not in the ring.
- **The sprites** are drawn two rows at a time right after the river's two (main48.asm's
  `co_run`): each sprite (`spr_one`) on its own small stack (`CO_STK`, `CO_SN` 3 at once, a
  fourth waits for one), handing back before an even row (`co_yield`, in `spr_plain.asm`'s row
  steps; on again by `co_resume`), so the beam can catch at most two of its rows between the
  river's and its own, never a piece of it. Their order is the 128K's (`rv_draw` lists them in
  `CO_LST`: the objects' slots in `spr_tab`'s order, the bullet, the missile and the shell
  before the first object not above them, the tank after the last not below it, the plane last),
  and each pair of rows draws those on in that order (`co_tab`, by their places), those starting
  there among them, so where they overlap the same one is on top (the 128K's pictures: 0
  unlike). `co_sort` puts them in `co_sq` by their first rows' pairs once a picture (`co_scan`,
  looking for the next at each start: 2 600 ticks a picture, now 1 200). Row by row:
  15.0/12.3/11.2/9.4 pictures a second (the start, bridges 1, 20, 50), two at a time
  18.6/15.3/13.9/11.6, now 20.4/16.5/14.9/12.5; each sprite after the river's rows down to its
  last (a whole piece of it missing when the beam came between: 3.9 rows a picture at bridge 20)
  25.0/22.1/19.9/17.1. Now ~1 row a picture missing for a frame (1.9-2.3% of the sprites' rows).
  At bridge 20 the list's work ~14 000 ticks a picture (the next to start 1 700, the walk 4 000,
  the starts 2 600, the ends 900, `co_run` 3 500, `co_sort` 1 200), the stacks' switches ~3 700.
- **The beam.** The picture starts after the game's part of the frame (the 128K build's wait,
  shortened by the sprites, `PIC_TOPW` (16 lines) later), its first row ~16 700-35 700 ticks
  after the INT; the beam reads row r at 14 340 + 224 r (row 16 at 17 924).
  A row must be written after the beam has read it and before it reads it again: the picture's
  end at ~119 600 ticks after the INT at most. A picture is ~93 000-111 000 ticks on average, up
  to ~131 000 (the river ~80 000, the sprites the rest: ~2 400 each, ~730 of it before the first
  row; `rv_draw`'s order ~2 600), so the beam catches the heavy ones up near the bottom, which is
  shown a frame later (torn): 39-59% of the pictures in the first bridges, 98-99% from bridges
  50-80, from row ~130-141 on average (with the river from row 0: 74-99%; all these with the
  lines' slots, before the lines' code). With the interrupts off in the picture the INTs in it
  were lost: the game ~35-43 of its frames a second then; with the lines' code 49.1-49.6, 25.7-27.1
  pictures a second (the start, bridges 1 and 20). The sound (`ay_frame`, before the picture)
  starts it ~1 000 ticks later.
- **No wait after a picture.** A picture's display (`spr_tab`, `rd_top`: a copy for drawing,
  made by `display`; the frames in the picture run only `collide`) is made by the game's frame
  after it (`PIC_NEED`): one copy, read while the picture is drawn. The frames came only from
  the INTs, so when the last INT's frame had run m48 waited for the next (~6 000 ticks a
  picture). Now m48 runs that frame at once (none due, none ahead) and the INT after runs none
  (`ih_ahead`): the game at most a frame before its INTs, as many frames as INTs (582 pictures
  in 1 500 frames at bridge 20, now 594). In the short runs the game shows slower (48.3 in 1 500
  frames): the start's init, ~54 frames, has the interrupts off (PNMISS).
- **Looked at, not taken** (bridge 20, ticks a picture). The game's frames ~50 000 (by time:
  49.6 a second whatever the pictures), spread wide: the collisions ~15 000 (`collide`'s slot
  loop ~5 800, `dh_lists`, `dh_pf`, `dh_sprites`, `dh_obj`), no instruction past ~250 of them;
  the shape's pointer (`ds_rowp`) made only where it is read saved ~150 (and cost a ring slot).
  The colours (`ak_batch`, at each block moved, ~15 000 then): 4 800 with its runs inline into
  `ak_wfill` by `JP (IY)` (6 100 with a call and self-modified jumps a run); `PUSH`es would
  halve only the cells' 330 of a row's ~900 (the 5 runs the rest), a code a block as on the 128K
  1-2K bytes. A sprite's switch (~200 ticks) keeps BC, HL, IX, IY: all four live after it but
  the bullet's IX. No line made is all land (the rows on `cl_black`: the river's refill after a
  crash and the start). The ring's room (PNRING, 3 000 frames): the oldest line drawn 158 lines
  old, the youngest dropped 176/176/162 from bridges 1/20/50: 4 lines to spare.
- **Checked against the 128K's pictures** (`check48`): the 128K run writes each picture's 144
  rows (each dot's colour as seen: the ink where a dot is on, the paper where it is off, none in a
  cell whose ink is its paper) and its frame (`PNPICROWS`), the 48K run compares the same frames
  (`PNPICCMP`; `PNPICALL`, `PNPICDIFF`, `PNPICAT`: the frames unlike, their pictures); the turbo's
  too (`check-turbo`). It found the bridge's dither: the 128K's pattern was the screen's, the 48K's
  and the turbo's moved with the picture (2 dots off on the bridges at an odd clock: `bd_make`
  now moves it), and the tank's mask: the 128K's stopped at its 3 bytes, the dot left of bit 7
  not cleared (now 4 bytes, the first the byte left of it). 0 frames unlike now.
- **Tried first:** the river kept on the screen and scrolled there (the newest 8 lines in
  `rcl`, the sprites' backgrounds saved and put back): ~545 ticks a row with the screen read and
  written, ~10 pictures a second, torn at mid-screen; the lines packed in the ring (runs of bank
  and water words): up to 3 278 bytes for 161 lines, no room with the AY. A picture drawn first
  at a fixed time after the INT: the tear ~10 rows lower, but 5-8% fewer pictures (the wait idle).
  The picture started 1 000 or 2 000 ticks sooner (`PIC_TOPW` less): 2 911 or 2 684 of 7 300
  torn, not 3 286, but 86 or 1 377 started before the beam had passed row 16 (the wait's guess
  wrong by up to ~5 000). The plane drawn right after its rows, as the tank: as many torn.
  The rows already on the screen (a picture against the one before): 12% of them only.
- **Counted, not built:** the next line's slot kept in the slot's 2 spare bytes, not looked up:
  506 ticks a row, not 502 (its pointer saved and loaded by memory); a row's loop unrolled by
  the character (`INC IXH`, `INC IYH` only): ~19 ticks a row, ~2 500 a picture, but ~500 bytes of
  code; the sprites' setup and `rv_draw`'s order shorter: ~1 000 a picture. The IM 2 table in
  the ROM ($FF from $386E, I $39, a JR at $FFFF): 257 bytes, but not on the clones' ROMs.
- **The tape** (`unpack.asm`'s 48K part): BASIC loads the file at $6000; bank 0's stream is
  unpacked first, then `load_rom` loads the cartridge at $A000, then the program's stream (below
  $8000 in the file, its own output never reaching it) is unpacked over the cartridge's 6502 code.

## Tried and dropped
- **Two screens at 3.5 MHz** (drawn into B while A is shown, swapped at an INT): what the port had
  before. From bridge 5: 23.1 pictures and 45.9 game frames a second; one screen then: 23.2 and
  46.1. The turbo build has them (above): at 7 MHz the beam is the bigger cost.
- **Drawing in the INT** after a fixed wait of ~25 000 ticks: 21.8 and 43.4.
- **Making the new lines' code in the wait**: a line takes 4 000-9 500 ticks, and nothing tells
  how many have passed, so at most 2 lines fit with ~10 000 still waited.
- **spr_draw's preparation in the wait** (each sprite's address, picture and bank into a list):
  6 100 ticks for 3 100 less drawing, and the heavy pictures started too late.
- **Sorting the sprites by their rows**: the fixed order (the top ones first) fits the beam as
  well and costs nothing.
- **Smearing the work over the next frames** (drawing a part of a picture later): not wanted;
  the work itself must be less.
- **A line's code reused** from a line made before: lines in a row differ by the bank's
  pattern, the same as 2-4 lines before only 13-20% of the time.
- **The runs' `PUSH`es unrolled** (entered by a computed `JR`): most runs are 1-3 words, so it
  was slower.
- **Trimming the sprites' empty rows** for the collisions, per frame or by their biggest
  frame: slower than testing them.
- **The wait formula made tighter**: the slow pictures already have the least wait; it would
  only make the early starts (above) fewer, and the quick pictures quicker.
- **Lines made in the wait**, a part of one: the wait in a slow picture is ~3 500 on average
  (840-1 360 in most), a line ~5 500.
- **The decorations' rows as code** (`LD DE,nn` / `PUSH DE` ready, copied by LDIs into the
  line's code, not built): from bank 1 into the ring in bank 6 it cannot go straight, so the ring
  was moved to the page $8000 (below). Width 10's alone (the mountain's): the slowest picture of
  one route on bridges 1-10 2 012 → 1 718 over; all the widths (only the $FF and 0 rows kept as
  data: 14 620 → 5 848 bytes): within the noise. In the slow pictures the decoration is mostly
  width 3, 2 words a line: its copy cost little.
- **`cq_deco`'s answer kept for the next line**: ~230 ticks a line, and its key (the words of
  the decoration and of the shores) the same for only 44% of them: the island's shores go
  aslant.
- **`ds_edge_test` trying first the gap the object was in last**, each gap's narrowest worked
  out only when needed: gap 1's lines then fell behind, and the cut-at-the-end case (which
  counts on them) was missed: slower.
- **The water blue** (paper 1): the attributes' steps along the shore showed too much.
- **The lines' ring in the page $8000** (the lines' factory, its tables and the colours' code in
  bank 6, the panel's code in bank 3, `spr_draw` in banks 4, 3 and 7 at the same place): the bank
  switches and the way to bank 0's tables cost 200-300 ticks a new line; over 27 routes of bridges
  1-10 33 slow pictures against 27, over by 100 100 ticks in all against 83 400. Undone.
- **A decoration's row read from bank 1 straight** into the line's code: the copy into `rl_buf`
  is 32 ticks a word; the bank switches and the place worked out cost more a line.
- **`cq_make`'s answer kept for the next line**: in bridges 1-10's heaviest pictures not one line
  of 71 had the last one's numbers (the shores go aslant).
- **`cq_body` quicker** (the runs unrolled, the pattern and the pieces' page put into its code once
  a line, tables for its arithmetic): in the slow pictures its runs are 0-1 words (the decoration
  fills the bank), and what a line saves, setting it up costs.
- **LDIs in `cq_bank`** (the words' code laid out ahead): ~300-450 ticks in the heaviest picture,
  and a shore piece's word under the decoration moves the words' bounds a line.
- **The sprites' bytes over empty ones stored, not ORed**: 77% of them are, but only 3.3 sprites
  of 8.3 in a slow picture lie all over empty bytes: ~1 100 ticks at best, less the test.
- **The AY's registers worked out only when POKEY's change**: they change in 96% of the slow
  pictures' frames.
- **Work the first of the two frames does for the picture alone**: none: the sprites' entries are
  made only in the second, the first frame's display is the collisions alone, a colours' row is
  made once a block.
- **The collisions** (`display`, `dh_pf`, `dh_obj`, `dh_lists`: a quarter of a slow picture) and
  **`ds_edge_test`**: even code, its time by the objects and their rows (+4 200 in one picture:
  an object against the bank, its narrowest gaps worked out for its new rows, then each row by
  the line's numbers): nothing to cut.
- **Not putting the words already on the screen** (a second code for each line: the words that
  differ from the line 4 before): 67% of a slow picture's words are there already (13 700 ticks at
  best), but a skip costs 27 ticks (`LD HL,-n` / `ADD HL,SP` / `LD SP,HL`: a line's code does not
  know its place), the rows the sprites touch (half of them) go whole (5 100 left), and making the
  second code, marking the sprites' rows and choosing ~4 600-6 600: nothing left, and no room for
  its 4-7K.
- **A picture every 3 frames where it does not fit, the game not waiting**: the game would run
  ahead of the picture, and it could not catch up.
