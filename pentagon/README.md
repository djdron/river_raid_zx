# River Raid for the Pentagon 128

English | [Русский](README.ru.md) | [Українська](README.uk.md) | [Deutsch](README.de.md) | [Polski](README.pl.md) | [Italiano](README.it.md) | [Español](README.es.md) | [中文](README.zh.md) | [日本語](README.ja.md)

The port to the Pentagon 128: a Z80 at 3.5 MHz, 128K, one AY, TR-DOS. Its own files, Makefile
and build are in `src/pentagon/`. The game itself (its logic, display, river generator, the
panel's characters, the sound driver) is the code it shares with the ZX Spectrum Next's and
TS-Conf's ports in `src/` ([the main page](../README.md)), shown the Pentagon's way: on the
Spectrum's own screen, in colour (by the attributes) or black and white. 50 Hz: the machine's
frame.

Two builds of it: the 128K build (3.5 MHz: the Pentagon 128, the ZX Spectrum 128K and +2) draws
its picture into the one screen behind the beam; the turbo build (7 or 14 MHz: the Pentagon 1024
SL, the Scorpion ZS 256 Turbo+, the ZX Evolution) draws into the screen not shown and shows it at
the next INT, a picture every frame (below). Both are on the disk and on the tape: a speed test
at the start loads the one that fits. Switch the turbo on before you load.

One disk, `river_raid.scl` (TR-DOS): `RUN "RIVERRAI"`. BASIC loads `RIVERRAS`, the speed test
(a frame counted at $8000), and then `RIVERRAT` (the turbo build) at 7 MHz or more, else
`RIVERRAI` (the 128K build). The program finds your cartridge itself: the file `RIVERRAI.D` on
drive A or B (below).

One tape, `river_raid.tap`, for the ZX Spectrum 128K and +2 (the 128 menu's Tape Loader) and the
turbo machines: the speed test first, then the 128K build, then the turbo build, loaded over it
at 7 MHz or more (an emulator's fast loading, or a board loading with its turbo on); at 3.5 MHz
the 128K build passes the turbo build's block over (on a real 128K about 100 s more of tape). The
128K build tells the machine at the start by its frame's length and draws the picture by its
beam. The cartridge goes on the tape after the game as a CODE file (`tools/rom2tap.py` adds it;
`tools/rom2trd.py` puts it on a disk).

A third build, for the ZX Spectrum 48K, is under way (work in progress): `river_raid48.tap`
(`make tap48`), in colour (by the attributes; C black and white), with the AY's sound where
there is one. `LOAD ""` loads it, and it asks for the cartridge on the tape after it, as the
128K's does. With no paging and one screen it draws each picture again from a ring of the river
lines' code (each line made once into code that pushes it, shorter than the 128K's: the
commonest words in registers), behind the beam, two rows at a time, each sprite's two rows right
after the river's (each sprite on its own small stack), so a sprite never flickers in pieces:
the beam can catch at most two of its rows missing (about one row a picture, for a frame). The
river's top 16 rows stay black (as in colour on the 128K), each line made as it comes to row 16.
A picture is longer than a frame, so the bottom rows are sometimes shown a frame late; the game
keeps nearly the Atari's speed: 49.5-49.6 of its frames a second, 20.4, 16.5, 14.9 and 12.5
pictures (the start, the made-up player from bridges 1, 20 and 50; [NOTES.md](NOTES.md), *The ZX
Spectrum 48K build*).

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
  speed. The turbo build: a picture every frame, 50 a second (a late one shown a frame later,
  the next not drawn).
- The 128K build has no second screen: each picture is drawn into the screen shown, behind the
  beam (a row only after the beam has read it, and done before the beam reads it again a frame
  later), with the interrupts off: first the colours' rows, then the river's, then the sprites.
  No tearing, no flicker.
- The turbo build has two: the picture goes into the one not shown (screen B, bank 7, while A is
  shown, then A), the same order, first in the cycle, right after the INT, with the interrupts
  off, and is shown from the next INT; no wait for the beam. The panel is drawn into A and
  copied to B by the characters that changed.
- The river: each line is made once, when the game makes it, into code that pushes its 30 bytes
  (`LD DE,nn` / `PUSH DE`, black by `PUSH BC`), kept in a ring (bank 6; the turbo build's in the
  page $8000, seen whichever screen is at $C000). A picture runs the 160 lines' code, one row
  each. The colours' rows (8 lines each) are code made the same way.
- The objects, the plane, its bullet, the tank and the missiles go over the river by OR (the
  jets by XOR, the tank by its mask: seen on any pattern). Their pictures are made wide at the
  start; the 128K build makes them moved right 0-7 dots too (banks 7, 3 and 4) and draws them row
  by row, left to right and back in turn; the turbo build keeps them unmoved by screen B in bank 7
  and moves each row while drawing it (in registers, read by `POP`), nothing past the screen's
  edges. The fuel depot and the plane always by their thicker picture, the balloon by
  one with thin ropes on both sides, the bullet always 2 dots wide, the bridge dithered (darker
  than the road; the pattern moves with the bridge's picture, the same on all three builds), not
  black.
- The decorations (houses, roads, mountains) are in the river line's picture itself.
- The panel: the score, the fuel gauge and its needle, the lives and the bridge, 3 rows of
  characters, written when they change (the player's left out while they blink on the Atari: while
  the plane waits or the river refills). No scrolling line and no rainbow logo.
- The sound: everything on the AY. The pure tones (the start's beep, the engine, firing, the
  missiles) as on the other machines; POKEY's noises (the engine's rumble, a crash,
  explosions, the shell's burst) by the AY's noise through a low tone, the helicopter's missile
  a buzz (a tone and the noise). The same code plays TS-Conf's and the Next's sound at 3.5 MHz.
- The controls: Q A O P, Space or M to fire, Enter START, G SELECT, H pause, C colour or black
  and white, T the frame's work on the border (white the INT's and the preparing, green the
  panel, cyan the sound and the sprites over the picture, red the display, yellow the picture,
  blue the logic, magenta a river line, black the waits); a Kempston joystick (port $1F).

Speed of the 128K build, on Xpeccy+'s Pentagon and ZX Spectrum 128K, in colour (the game's
frames a second, of the Atari's 50; pictures a second, of 25; the start's time counts in the
first two; the made-up player cannot crash):

| run | Pentagon: game | pictures | 128K: game | pictures |
|---|---|---|---|---|
| the attract mode, 3 000 frames | 47.5 | 24.8 | 47.3 | 24.9 |
| full speed, always firing, from the start (`-stress`), 3 000 frames | 47.4 | 24.7 | 47.1 | 24.1 |
| the made-up player from bridge 1, 9 000 frames | 49.1 | 24.8 | 49.0 | 24.6 |
| the made-up player from bridge 5, 15 000 frames | 49.4 | 24.7 | 49.3 | 23.9 |
| the made-up player from bridge 80, 30 000 frames | 49.6 | 23.1 | 49.5 | 21.1 |
| `-stress` from bridge 80, 30 000 frames | 49.3 | 19.5 | 49.5 | 17.6 |

When a picture's work does not fit into 2 frames, the next cycles take 3 frames each while the
work stays heavy: the game keeps the Atari's speed, and fewer pictures are drawn. Over 24 routes
of bridges 1-20 (the made-up player's seeds 1-24, 18 500 frames each): on the Pentagon 3 828
cycles of 3 of 220 211, 173 of the game's frames lost in all; on the 128K 13 240 and 603. Of a
cycle's work the river's lines' code is a quarter (~37 000 ticks), drawing the sprites ~13 400.

The turbo build (pictures a second, of 50; the made-up player cannot crash; 3 000 frames, the
start's time counted in the game's 49.1-49.5; from bridge 80 20 000 frames):

| run | Pentagon 1024 SL, 7 MHz | at 14 MHz | Scorpion ZS 256 Turbo+, 7 MHz |
|---|---|---|---|
| the attract mode | 50.0 | 50.0 | 50.0 |
| the made-up player from bridge 1 | 50.0 | 50.0 | 50.0 |
| the made-up player from bridge 20 | 50.0 | 50.0 | 49.9 |
| `-stress` from bridge 20 | 50.0 | 50.0 | 50.0 |
| `-stress` from bridge 50 | 50.0 | 50.0 | 48.1 |
| the made-up player from bridge 80 | 50.0 | 50.0 | 49.0 |

On the Pentagon 1024 SL at 7 MHz no cycle is late: a frame's work is ~82 000-107 000 ticks of
143 360 on average, the heaviest of 60 000 frames at full speed from bridge 80 (to bridge 136)
139 700. The Scorpion's turbo waits on every RAM access while the beam is on the screen (its
PLD: below), so its work is ~12% heavier and its heaviest frames do not fit: 157 late cycles of 1
in 20 000 frames from bridge 80. A late cycle's picture is shown a frame later and the next cycle
draws none, so the game keeps its speed: 49.8 of its frames a second from bridge 80, 48.9 with
`-stress` from bridge 50 (the start's time counted; 44.6 before, when the late INT came in the
sprites' drawing and was lost).

The 48K build (work in progress) on Xpeccy+'s ZX Spectrum 48K, with the sound (the made-up
player cannot crash from bridges 50 and 80; the pictures torn: the bottom ones shown a frame
later):

| run | game | pictures | torn | torn from row (average) |
|---|---|---|---|---|
| the attract mode, 3 000 frames | 42.8 | 16.0 | 39% | 141 |
| the made-up player from the start, 9 000 frames | 43.2 | 17.8 | 59% | 141 |
| `-stress` from the start, 20 000 frames | 43.3 | 17.7 | 48% | 140 |
| the made-up player from bridge 80, 20 000 frames | 35.0 | 14.8 | 99% | 130 |
| `-stress` from bridge 50, 20 000 frames | 35.1 | 12.9 | 98% | 130 |

A picture there is ~93 000-111 000 ticks on average, up to ~131 000 (the river's 144 rows ~556
each, the sprites the rest), the frame 69 888: it is drawn with the interrupts off, so the INTs
in it are lost and the game is slower than the Atari's. On the Pentagon's timing the same build
from bridge 80: 15.2 pictures a second, the game 35.2.

The speed is measured at the start, again once in each reset (a crash, a new game), when cycles
of 2 (at 14 MHz cycles of 1) keep running late: the turbo switched down or from 7 to 14 is seen
within a few frames, switched on from 3.5 MHz at the next crash. The turbo build keeps to cycles
of 1: a late one's picture is shown at the next INT, and 3 late ones running measure the speed
again.

"7 MHz" is not the same on every machine: the Pentagon 1024 SL (as Xpeccy+ has it) runs its turbo
with no waits; the Scorpion ZS 256 Turbo+ (its PLD `turbo.jed`, 15.3) holds WAIT on a RAM access
till the video leaves the memory free: one dot in four on the screen's lines, one in two on the
border; the ATM Turbo 2+ (v7.10's schematic) waits for its memory's next cycle (every 2 dots),
how many ticks the gates' delays decide (`PNMACHINE=ATMTP`, below); its frame is also the
shortest, 69 888 ticks at 3.5 MHz. The frames: the Pentagon 71 680, the Scorpion Turbo+ 70 784
(316 lines).

Memory (the 128K build): $4000 screen A, the variables and the stack; $6000 the Atari's RAM
($0000-$1FFF of it) with the port's tables in its holes; $8000 the program (bank 2; the code the
start does not need copied over the start's code at its end, the sprites' drawing at $A000, the
cartridge at $A000-$BFFF, its data used from $B48D); at $C000 the game (bank 0), the river lines'
code and the colours' rows (bank 6), the sprites' pictures (banks 7 and 3), the tank's frames and
the code copied at the start (bank 4), the decorations (bank 1). The turbo build: the IM 2 table
at $5B00; the river lines' ring in the page $8000 ($8A77-$B3FF) beside the program; bank 7 screen
B, the sprites' pictures and maps, the tank's frames, the sprites' drawing, the colours' code
(its rows' blocks twice, one set a screen);
bank 4 the line builder, bank 3 the panel's code and characters, bank 1 the decorations. The 48K
build: no paging (banks 5, 2, 0 at $4000, $8000, $C000); the program in the page $8000 and bank 0;
the river lines' pictures in 172 slots of 32 bytes wherever there is room (the page $8000 up to
the cartridge's data at $B48D, over the start's code; bank 0's end; $5B00; the Atari's RAM's
$6F40); the cartridge's 6502 code at $A000-$B48C not used, the program over it.

These commands run in `src/pentagon/` (from the top: `make -C src/pentagon …`; `make deps` at
the top):

    make            build/river_raid.scl: the game on a TR-DOS disk image (RUN "RIVERRAI"), both
                    builds and the speed test, no cartridge on it; and make tap's tape
    make trd-rom    build/river_raid_rom.trd: the same with your ROM on it (RIVERRAI.D): yours
                    only, keep it to yourself
    make check      runs the test build on Xpeccy+'s Pentagon and compares it with the C++
                    port after every frame (FRAMES=... how many, 3000 by default), then boots
                    the disk with your ROM on it (Xpeccy+'s Pentagon ROMs and TR-DOS 5.04T), on
                    the Pentagon and on the Pentagon 1024 SL at 7 MHz (the turbo build's)
    make tap        build/river_raid.tap: the game on tape (the ZX Spectrum 128K, +2, and the
                    turbo machines), no cartridge on it
    make tap-rom    build/river_raid_rom.tap: the same with your ROM on it: yours only
    make check128   the test build on Xpeccy+'s ZX Spectrum 128K against the C++ port, then
                    the tape with your ROM played there (its 128K ROMs), then fast loaded at
                    7 MHz (the turbo build's)
    make turbo      the turbo build alone and its test build (build/turbo/build)
    make check-turbo  its run on Xpeccy+'s Pentagon 1024 SL and Scorpion ZS 256 Turbo+ at 7 MHz,
                    its pictures against the 128K's on the same runs (the start, bridge 2)
    make tap48      build/river_raid48.tap: the 48K build on tape (LOAD ""), no cartridge on it
    make tap48-rom  build/river_raid48_rom.tap: the same with your ROM on it: yours only
    make z48        the 48K build's test build (build/z48/build)
    make check48    its run on Xpeccy+'s ZX Spectrum 48K against the C++ port, its pictures
                    against the 128K's on the same runs (the start, bridge 2: each row's dots
                    and colours as seen), then the 48K tape with your ROM played there
                    (LOAD "" typed)

The .scl is also built on GitHub (the workflow `build`: its artifact). The cartridge: put
River_Raid.rom (8192 bytes) on the disk in drive A or B as the file `RIVERRAI.D` (its name and
type in any case; `make trd-rom` does it). Without it: a message ("Put the cartridge file
River_Raid.rom onto disk A or B as RIVERRAI.D"), and after a key the drives are looked at
again. Until the first picture the screen is black.

`build/tools/pncheck` also plays: `-bot N` (the made-up player), `-stress`, `-start N`; PNBRIDGE=n
(every game from bridge n), PNGHOST=1 (the plane cannot crash), NXGAME=n; PNPROF, PNSLOW,
PNOVER=file (where the time goes: `tools/slow.py`, `tools/over.py`; PNLONG=n: the cycles longer
than n frames, 1 for the turbo build), PNCYC=file (each cycle's frames and work: `tools/cycles.py`
compares two builds cycle by cycle), PNBEAM=file (each picture's writes against the beam:
`tools/beam.py`), PNCOLOUR=n (colour and black and white in turn every n frames), PNLINES=file,
PNWAV/PNWAVCPP=file (the AY's sound and the C++ port's, to listen to), PNSPR (the sprites' entries
at the end). `pncheck -trd disk build frames out.ppm` boots a disk. `PNMACHINE=ZX128` runs it all
on the 128K; `pncheck -tap tape build frames out.ppm` plays a tape there (PNTAPEFLASH=1: loaded
at once, the turbo on from the start).

PNTURBO=2: the turbo on (the processor twice as fast, the frame the same; 4: 14 MHz);
PNTURBOAT=f:m: switched to m at the game's frame f, the speed and the cycles as the program sees
them printed when they change. PNMACHINE=P1024 or SCORPTP: Xpeccy+'s Pentagon 1024 SL or Scorpion
ZS 256 Turbo+, their turbo the board's (set after the reset); PNMACHINE=ATMTP: the ATM Turbo 2+'s
frame and turbo waits on the Pentagon's core (PNATMWAIT=bv: b 0 or 1 waits more an access, v 1
the video keeping one cycle in four on the screen's lines; n none). With the turbo build pncheck
also checks that every sprite's store is in its place and that screen B's panel is A's when it is
shown.

Each frame's work: PNFRAMES=file (a line a frame: the work, the lines' code's ticks, pictures,
cycles; PNCOUNT=name@bank,...: the calls of each too), PNHEAVY=n with PNFRAMEPROF=file (the ticks
at each address in the frames of n or more apart from the rest; PNFRAMEFROM=n from frame n on).
The screens: PNSHOT=prefix (the screen shown every PNSHOTN frames), PNSHOTHASH=file (each frame
its hash; PNHASH31=1: but column 31, under black), PNTAPSHOT=prefix (while a tape loads).

PNOVLO/PNOVHI (more pictures in PNOVER), PNPHASE=1 (PNOVER's ticks by the cycle's part too),
PNSPRB=1, PNSND=1, PNSKIP=1 (what leaving work out could save at best: the sprites' bytes over
empty ones, the AY when POKEY is as before, the words already on the screen); `tools/routes.sh`
(FRAMES=n) plays the made-up player's seeds 1-27 from bridge 1 and counts the slow pictures of
all of them.

The 48K build: `PNMACHINE=ZX48` (Xpeccy+'s ZX Spectrum 48K core: its layout, $4000-$7FFF
contended, no paging; `-tap` with it plays the 48K tape, `LOAD ""` typed); pncheck checks each
line's slot and every row of every picture against its line by the picture's bands, and the beam
by rows (the pictures torn, the row they tear at). PNSPAN=a,b (the ticks from the INT to label a
and from a to label b), PNSPR=1 (the sprites' time by their kind, their setup and their rows),
PNSHOTTANK=1 (PNSHOT only where the tank meets an object), PNBMDBG=1 (the first torn row's
times), PNWATCH=hex (a byte's changes and the PC), PNROWS=1 (the wrong rows, the sprites over
them), PNDUMP=file (the 64K at the end), PNSTART=1 (the first river row's start after the INT, by
1000s). Any build: PNFREE=a-b,c-d (hex; those bytes noise at frame 30, at the end the runs of
them never written: memory the game does not use, if the run is still the same), PNSPLOW=1 (the
stack's lowest above $5C00), PNBORDER=file (T on, each change of the border's colour and each
INT, by tick).
