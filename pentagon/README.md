# River Raid for the Pentagon 128

English | [Русский](README.ru.md) | [Українська](README.uk.md) | [Deutsch](README.de.md) | [Polski](README.pl.md) | [Italiano](README.it.md) | [Español](README.es.md) | [中文](README.zh.md) | [日本語](README.ja.md)

The port to the Pentagon 128: a Z80 at 3.5 MHz, 128K, one AY, TR-DOS. Its own files, Makefile
and build are in `src/pentagon/`. The game itself (its logic, display, river generator, the
panel's characters, the sound driver) is the code it shares with the ZX Spectrum Next's and
TS-Conf's ports in `src/` ([the main page](../README.md)), shown the Pentagon's way: on the
Spectrum's own screen, in colour (by the attributes) or black and white. 50 Hz: the machine's
frame.

One disk, `river_raid.scl` (TR-DOS): `RUN "RIVERRAI"`. The program finds your cartridge itself:
the file `RIVERRAI.D` on drive A or B (below).

One tape, `river_raid.tap`, for the ZX Spectrum 128K and +2 (the 128 menu's Tape Loader): the
same program, which tells the machine at the start by its frame's length and draws the picture
by its beam. The cartridge goes on the tape after the game as a CODE file (`tools/rom2tap.py`
adds it; `tools/rom2trd.py` puts it on a disk).

How it is done and what was found, with numbers: [NOTES.md](NOTES.md). The source routine by
routine: [CODE.md](CODE.md). How the game works on all the machines, for everyone:
[docs/HOW_IT_WORKS.md](../docs/HOW_IT_WORKS.md).

- The picture: one screen (A). Its dots are the same in colour and in black and white: the bank a
  few dots (by its shade), the edge every other dot, the water clear. In colour (C switches; the
  program starts in colour) the attributes give the paper: the bank's cells green, those with water
  cyan, the bridge's road white, the ink black; none BRIGHT; the river's top 16 rows stay black.
  The river is 240 dots wide (the Atari's 160 colour clocks 1.5 times as wide: a clock 2 dots,
  then 1) and 160 rows high; the panel's 32 rows are under it. A picture every 2 of the game's
  frames, 25 a second, or every 3 while 2 do not fit (16.7 a second): the game keeps the Atari's
  speed.
  Faster than 3.5 MHz (the Pentagon 1024's 7 MHz turbo, the ZX Evolution's 14) a picture every frame, 50 a second, and
  every 2 while 1 does not fit.
- No second screen: each picture is drawn into the screen shown, behind the beam (a row only
  after the beam has read it, and done before the beam reads it again a frame later), with the
  interrupts off: first the colours' rows, then the river's, then the sprites. No tearing, no
  flicker.
- The river: each line is made once, when the game makes it, into code that pushes its 30 bytes
  (`LD DE,nn` / `PUSH DE`, black by `PUSH BC`), kept in a ring in bank 6. A picture runs the 160
  lines' code, one row each. The colours' rows (8 lines each) are code made the same way.
- The objects, the plane, its bullet, the tank and the missiles go over the river by OR (the
  jets by XOR, the tank by its mask: seen on any pattern). Their pictures are made at the start,
  already wide and moved right 0-7 dots (banks 7, 3 and 4), and drawn row by row, left to right
  and back in turn. The fuel depot and the plane always by their thicker picture, the balloon by
  one with thin ropes on both sides, the bullet always 2 dots wide, the bridge dithered (darker
  than the road), not black.
- The decorations (houses, roads, mountains) are in the river line's picture itself.
- The panel: the score, the fuel gauge and its needle, the lives and the bridge, 3 rows of
  characters, written when they change. No scrolling line and no rainbow logo.
- The sound: everything on the AY. The pure tones (the start's beep, the engine, firing, the
  missiles) as on the other machines; POKEY's noises (the engine's rumble, a crash,
  explosions, the shell's burst) by the AY's noise through a low tone, the helicopter's missile
  a buzz (a tone and the noise). The same code plays TS-Conf's and the Next's sound at 3.5 MHz.
- The controls: Q A O P, Space or M to fire, Enter START, G SELECT, H pause, C colour or black
  and white, T the frame's work on the border; a Kempston joystick (port $1F).

Speed, on Xpeccy+'s Pentagon and ZX Spectrum 128K, in colour (the game's frames a second, of the
Atari's 50; pictures a second, of 25; the start's time counts in the first two; the made-up
player cannot crash):

| run | Pentagon: game | pictures | 128K: game | pictures |
|---|---|---|---|---|
| the attract mode, 3 000 frames | 47.5 | 24.8 | 47.3 | 24.9 |
| full speed, always firing, from the start (`-stress`), 3 000 frames | 47.5 | 24.7 | 47.3 | 24.7 |
| the made-up player from bridge 1, 9 000 frames | 49.1 | 24.9 | 49.0 | 24.6 |
| the made-up player from bridge 5, 15 000 frames | 49.4 | 24.7 | 49.3 | 24.1 |
| the made-up player from bridge 80, 30 000 frames | 49.6 | 23.1 | 49.5 | 21.4 |
| `-stress` from bridge 80, 30 000 frames | 49.3 | 19.5 | 49.5 | 17.6 |

When a picture's work does not fit into 2 frames, the next cycles take 3 frames each while the
work stays heavy: the game keeps the Atari's speed, and fewer pictures are drawn. Over 24 routes
of bridges 1-20 (the made-up player's seeds 1-24, 18 500 frames each): on the Pentagon 3 828
cycles of 3 of 220 211, 173 of the game's frames lost in all; on the 128K 13 240 and 603. Of a
cycle's work the river's lines' code is a quarter (~37 000 ticks), drawing the sprites ~13 400.

At 7 MHz (Xpeccy+'s Pentagon with the turbo on, `PNTURBO=2`), 3 000 frames each, pictures a
second of 50: the attract mode 50.0; the made-up player from bridge 1 49.8, from bridge 20 49.3;
`-stress` from bridge 20 49.2, from bridge 50 47.8; the game 48.6 in all (the start's time
counted). At 14 MHz (`PNTURBO=4`) 50.0 on all of these, `-stress` from bridge 50 too (the
made-up player's 49.8-49.9: a frame each reset to measure the speed); the game 49.1-49.3. Every
picture behind the beam, on the 128K too. The speed is measured at the start, again once in each
reset (a crash, a new game), when cycles of 2 (at 14 MHz cycles of 1) keep running late, and at
7 MHz when a cycle of 1 is longer than its frame: the turbo switched down or from 7 to 14 is
seen within a few frames, switched on from 3.5 MHz at the next crash. On Xpeccy+'s Scorpion ZS
256 Turbo+ at 7 MHz (`PNMACHINE=SCORPTP`) 49.4-50.0 on all of these.

Memory: $4000 screen A, the variables and the stack; $6000 the Atari's RAM ($0000-$1FFF of
it) with the port's tables in its holes; $8000 the program (bank 2; the code the start does
not need copied over the start's code at its end, the sprites' drawing at $A000, the cartridge
at $A000-$BFFF, its data used from $B48D); at $C000 the game (bank 0), the river lines' code
and the colours' rows (bank 6), the sprites' pictures (banks 7 and 3), the tank's frames and
the code copied at the start (bank 4), the decorations (bank 1).

These commands run in `src/pentagon/` (from the top: `make -C src/pentagon …`; `make deps` at
the top):

    make            build/river_raid.scl: the game on a TR-DOS disk image (RUN "RIVERRAI"),
                    no cartridge on it
    make trd-rom    build/river_raid_rom.trd: the same with your ROM on it (RIVERRAI.D): yours
                    only, keep it to yourself
    make check      runs the test build on Xpeccy+'s Pentagon and compares it with the C++
                    port after every frame (FRAMES=... how many, 3000 by default), then boots
                    the disk with your ROM on it (Xpeccy+'s Pentagon ROMs and TR-DOS 5.04T)
    make tap        build/river_raid.tap: the game on tape (the ZX Spectrum 128K, +2), no
                    cartridge on it
    make tap-rom    build/river_raid_rom.tap: the same with your ROM on it: yours only
    make check128   the test build on Xpeccy+'s ZX Spectrum 128K against the C++ port, then
                    the tape with your ROM played there (its 128K ROMs)

The .scl is also built on GitHub (the workflow `build`: its artifact). The cartridge: put
River_Raid.rom (8192 bytes) on the disk in drive A or B as the file `RIVERRAI.D` (its name and
type in any case; `make trd-rom` does it). Without it: a message ("Put the cartridge file
River_Raid.rom onto disk A or B as RIVERRAI.D"), and after a key the drives are looked at
again. Until the first picture the screen is black.

`build/tools/pncheck` also plays: `-bot N` (the made-up player), `-stress`, `-start N`; PNBRIDGE=n
(every game from bridge n), PNGHOST=1 (the plane cannot crash), NXGAME=n; PNPROF, PNSLOW,
PNOVER=file (where the time goes: `tools/slow.py`, `tools/over.py`), PNCYC=file (each cycle's
frames and work: `tools/cycles.py` compares two builds cycle by cycle), PNBEAM=file (each picture's
writes against the beam: `tools/beam.py`), PNCOLOUR=n (colour and black and white in turn every n
frames), PNLINES=file, PNWAV/PNWAVCPP=file (the AY's sound and the C++ port's, to listen to), PNSPR
(the sprites' entries at the end). `pncheck -trd disk build frames out.ppm` boots a disk.
`PNMACHINE=ZX128` runs it all on the 128K; `pncheck -tap tape build frames out.ppm` plays a tape
there.

PNTURBO=2: the turbo on (the processor twice as fast, the frame the same); PNTURBOAT=f:m:
switched to m at the game's frame f, the speed and the cycles as the program sees them printed
when they change. PNMACHINE=P1024 or SCORPTP: Xpeccy+'s Pentagon 1024 SL or Scorpion ZS 256
Turbo+, their turbo the board's (set after the reset).

PNOVLO/PNOVHI (more pictures in PNOVER), PNPHASE=1 (PNOVER's ticks by the cycle's part too),
PNSPRB=1, PNSND=1, PNSKIP=1 (what leaving work out could save at best: the sprites' bytes over
empty ones, the AY when POKEY is as before, the words already on the screen); `tools/routes.sh`
(FRAMES=n) plays the made-up player's seeds 1-27 from bridge 1 and counts the slow pictures of
all of them.
