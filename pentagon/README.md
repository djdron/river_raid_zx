# River Raid for the Pentagon 128

English | [Русский](README.ru.md) | [Українська](README.uk.md) | [Deutsch](README.de.md) | [Polski](README.pl.md) | [Italiano](README.it.md) | [Español](README.es.md) | [中文](README.zh.md) | [日本語](README.ja.md)

The port to the Pentagon 128: a Z80 at 3.5 MHz, 128K, one AY, TR-DOS. Its own files, Makefile
and build are in `src/pentagon/`. The game itself (its logic, display, river generator, the
panel's characters, the sound driver) is the code it shares with the ZX Spectrum Next's and
TS-Conf's ports in `src/` ([the main page](../README.md)), shown the Pentagon's way: black and
white, on the Spectrum's own screen. 50 Hz: the machine's frame.

One disk, `river_raid.scl` (TR-DOS): `RUN "RIVERRAI"`. The program finds your cartridge itself:
the file `RIVERRAI.D` on drive A or B (below).

How it is done and what was found, with numbers: [NOTES.md](NOTES.md). The source routine by
routine: [CODE.md](CODE.md). How the game works on all the machines, for everyone:
[docs/HOW_IT_WORKS.md](../docs/HOW_IT_WORKS.md).

- The picture: one screen (A), black and white: the bank black, the edge every other dot, the
  water white. The river is 240 dots wide (the Atari's 160 colour clocks 1.5 times as wide: a
  clock 2 dots, then 1) and 160 rows high; the panel's 32 rows are under it. A picture every 2
  of the game's frames: 25 a second.
- No second screen: each picture is drawn into the screen shown, behind the beam (a row only
  after the beam has read it, and done before the beam reads it again a frame later), with the
  interrupts off. No tearing, no flicker.
- The river: each line is made once, when the game makes it, into code that pushes its 30 bytes
  (`LD DE,nn` / `PUSH DE`, black by `PUSH BC`), kept in a ring in bank 3. A picture runs the 160
  lines' code, one row each.
- The objects, the plane, its bullet, the tank and the missiles go over the river by OR (the
  jets and the tank by XOR: white on the black bank). Their pictures are made at the start,
  already wide and moved right 0-7 dots (banks 7 and 6), and drawn from the top down by their
  rows.
- The decorations (houses, roads, mountains) are in the river line's picture itself.
- The panel: the score, the fuel gauge and its needle, the lives and the bridge, 3 rows of
  characters, written when they change. No scrolling line and no rainbow logo.
- The sound: the pure tones on the AY (the start's beep, the engine, firing, the missiles: one
  chip, three channels). The noises (the explosions, the river's hiss) are left out.
- The controls: Q A O P, Space or M to fire, Enter START, G SELECT, H pause, T the frame's work
  on the border; a Kempston joystick (port $1F).

Speed, on Xpeccy+'s Pentagon (the game's frames a second, of the Atari's 50; pictures a second,
of 25):

| run | game | pictures |
|---|---|---|
| the attract mode, 3 000 frames | 48.7 | 25.0 |
| the made-up player, from the start | 48.3 | 24.8 |
| full speed, always firing, from the start (`-stress`) | 47.8 | 24.6 |
| the made-up player from bridge 5, unable to crash, 15 000 frames | 44.9 | 22.6 |
| the made-up player from bridge 80, 15 000 frames | 44.5 | 22.4 |
| `-stress` from bridge 80, 15 000 frames | 43.6 | 21.9 |
| the made-up player from bridge 80, unable to crash, 30 000 frames (to bridge 106) | 36.8 | 18.4 |
| `-stress` from bridge 80, unable to crash, 30 000 frames (to bridge 125) | 33.7 | 16.9 |

When a picture's work takes longer than 2 frames, it takes 3, and the game goes that much
slower. From bridge 80 the made-up player crashes often (some 45 times in 15 000 frames), and a reset's pictures are light; unable to crash, with every slot full, it is the last two rows.

Memory: $4000 screen A, the variables and the stack; $6000 the Atari's RAM ($0000-$1FFF of
it) with the port's tables in its holes; $8000 the program (bank 2; the sprites' drawing at
$9E00, the cartridge at $A000, its data used from $B48D); at $C000 the game (bank 0), the river
lines' code (bank 3), the sprites' pictures (banks 7 and 6). Banks 1 and 4 are free.

These commands run in `src/pentagon/` (from the top: `make -C src/pentagon …`; `make deps` at
the top):

    make            build/river_raid.scl: the game on a TR-DOS disk image (RUN "RIVERRAI"),
                    no cartridge on it
    make trd-rom    build/river_raid_rom.trd: the same with your ROM on it (RIVERRAI.D): yours
                    only, keep it to yourself
    make check      runs the test build on Xpeccy+'s Pentagon and compares it with the C++
                    port after every frame (FRAMES=... how many, 3000 by default), then boots
                    the disk with your ROM on it (Xpeccy+'s Pentagon ROMs and TR-DOS 5.04T)

The .scl is also built on GitHub (the workflow `build`: its artifact). The cartridge: put
River_Raid.rom (8192 bytes) on the disk in drive A or B as the file `RIVERRAI.D` (its name and
type in any case; `make trd-rom` does it). Without it: a message ("Put the cartridge file
River_Raid.rom onto disk A or B as RIVERRAI.D"), and after a key the drives are looked at
again. Until the first picture the screen is black.

`build/tools/pncheck` also plays: `-bot N` (the made-up player), `-stress`, `-start N`;
PNBRIDGE=n (every game from bridge n), PNGHOST=1 (the plane cannot crash), NXGAME=n;
PNPROF, PNSLOW, PNOVER=file (where the time goes: `tools/slow.py`, `tools/over.py`), PNBEAM=file
(each picture's writes against the beam: `tools/beam.py`), PNLINES=file, PNWAV/PNWAVCPP=file
(the AY's tones and the C++ port's, to listen to). `pncheck -trd disk build frames out.ppm`
boots a disk.
