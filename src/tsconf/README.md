# River Raid for TS-Conf

English | [Русский](README.ru.md) | [Українська](README.uk.md) | [Deutsch](README.de.md) | [Polski](README.pl.md) | [Italiano](README.it.md) | [Español](README.es.md) | [中文](README.zh.md) | [日本語](README.ja.md)

The port to TS-Conf (ZX Evolution / Pentevo): its own files, Makefile and build here in
`src/tsconf/`, the game itself (its logic, display, river generator, the panel's characters,
the sound driver) the code it shares with the ZX Spectrum Next's port in `src/`
([src/next/README.md](../next/README.md); both: [the main page](../../README.md)), shown the TS-Conf's way. 50 Hz
(PAL) only: the board's frame.

Two builds, both for Wild Commander (SPG 1.0):

- `river_raid_gs.spg`: the sound on a General Sound (the original card or a NeoGS); without one,
  the pure tones on TurboSound's AYs. 14, 7 or 3.5 MHz (CAPS + 3).
- `river_raid_covox.spg`: the sound on a Covox (port $FB) and the AYs, no General Sound. 14 MHz
  always.

How it works on both machines, for everyone: [docs/HOW_IT_WORKS.md](../../docs/HOW_IT_WORKS.md).

How it is done on this board and what was found, with numbers: [NOTES.md](NOTES.md).

The source routine by routine, what changed in the Next's shared code, and a table of how the two machines differ: [CODE.md](CODE.md).

- The river: the 16-colour mode, 320x240, a picture line of 256 bytes (160 at its start), 512
  lines a ring scrolled by the hardware (GYOFFS); a new river line is written straight into
  its row (`render.asm`), no copies.
- The bank's colour by line: one palette (PALSEL 0) holds the bank's colours, the two greens
  and the bridge road's (entries 1 and 9-15, set once at the start), with 2 and 3 the edge and
  the water; each new line's bank dots are drawn in its own colour's entry (`line_bank`, worked
  out only by a bridge; nothing switched per line), so the colour goes with the line: no INT per change, nothing to
  set while the picture is shown.
- The objects, the plane, its bullet, the tank, the missiles and the decorations (houses,
  roads, mountains on the banks): sprites (`sprites.asm`), each its own entry of the SFILE,
  written each frame and copied by the DMA; their pictures made at the start from the
  cartridge's shapes, each object at 16, 32 and 64 dots across (the sprites have no scale),
  each decoration as two sprites (64 dots and the rest).
- The panel and the scrolling line (`panel_ts.asm`): rows 184-239 are tile layer 1, as the
  Next's tilemap: each character two tiles, drawn once at the start (the first row and the
  scrolling line also as tiles drawn 4 and 1 dots lower, so the layer's Y offset never
  changes); the game writes only the map, the colour bits as the tiles' palette. The scrolling
  line is a ring of 32 characters across the map's 512 dots, shown from T1XOFFS, which the
  frame INT sets at its row; tile layer 0 the grey under the characters (it hides the river's
  sprites there); the needle and the logo sprites over it.
- Tile layer 0 also black above the river.
- The controls: Q A O P, Space or M to fire, Enter START, G SELECT, H pause, T the frame's work on the border (a colour per part, as on the Next), CAPS + 3 (the General Sound build) the CPU's speed: 14, 7, 3.5 MHz in turn; Kempston.
- The sound: all of it on a General Sound (the original card or a NeoGS), when there is one:
  the card's own Z80 plays POKEY as the Next's DAC does (`gs/`, the Next's `pokey_frame` and
  its pulses, the 17-bit counter's bits made by the card from their recurrence), in mono (the same samples to all four channels: 1 and 2 left, 3 and 4 right), at 15 820 samples a second (its INT, 37 500
  a second, takes 108 of 256). The start puts the program into the card through its firmware
  (`gs_load.asm`; run again, it finds the program still there); then the apply sends POKEY's
  registers once a frame (`sound_gs.asm`). Without a card (or one that does not answer): the
  pure tones only (the engine, the beeps, firing, the bonus, the shell's whistle) on
  TurboSound's two AYs, as the Next plays them (`sound_ay.asm`): POKEY's channels 1 and 2 the
  second chip's A and B, 3 and 4 the first's B and C. On Xpeccy: turn the General Sound on
  (and TurboSound NedoPC for the AYs).
- The Covox build: the main CPU runs the card's code (`../pokey_ring.asm`, the same as the
  card's program) once a frame into a ring at $F800, and the board's line INT, at every line
  (320 a frame), puts the next sample out to port $FB: 15 812 a second, doubled to sound as loud
  next to the AYs (held at 255). The pure tones stay on TurboSound's AYs (`sound_ay.asm`). The
  INT takes ~20% of a 14 MHz frame, so this build has no CAPS + 3 (`sound_covox.asm`). On
  Xpeccy: turn the Covox on (and TurboSound NedoPC for the AYs).

At 14 MHz a frame's work takes ~30 000 ticks on average in the attract mode (~43 000 at most),
~56 000 at full speed always firing from bridge 80 (-stress), ~78 000 at most, of ~287 000; at
7 MHz -stress from bridge 80 ~46 000 / ~61 000 of ~143 400; at 3.5 MHz (CAPS + 3) ~46 000 / ~66
000 of ~71 700. No frame comes late at any speed, not even at full speed from bridge 80 with
all slots taken. The Covox build at 14 MHz, its INTs included: ~72 000 / ~92 000 in the attract mode, ~127 000 / ~175 000 at full speed from bridge 80.

Memory (16K windows): $0000 the Atari's RAM (page 1; the start's work, page 3, while it runs),
$4000 buffers, the OS font at $7D00 (page 5; `render_line` puts a page of the picture there
while it draws), $8000 the program and the cartridge at $A000 (page 2), $C000 the program,
buffers and the stack (page 6); the river's picture from page 32, the tile map in page 7, the
tiles' dots in page 8, the sprites' from 24.

These commands run here, in `src/tsconf/` (from the top: `make -C src/tsconf …`; `make deps` at the top):

    make            build/river_raid_gs.spg and build/river_raid_covox.spg: the programs for
                    Wild Commander (SPG 1.0); they find River_Raid.rom on the SD card themselves (below)
    make sna        build/river_raid.sna: a 128K snapshot with your ROM in (../../rom/River_Raid.rom)
    make check      runs the test build on Xpeccy+'s TSConf core and compares it with the C++
                    port frame by frame: the state, and the picture of every frame (FRAMES=...
                    how many, 3000 by default), and with a General Sound (Xpeccy+'s, its
                    firmware gs105b.rom) the registers the card gets; both .spg's unpacking
    make check-covox  the Covox build's test pages the same way, and its samples: as many as the
                    INT takes, and their loudness against the C++ port's POKEY without the tones
    make palette    writes palette_ts.inc again (the C++ port's colours at the board's levels)

`build/tools/tscheck` also plays: `-bot N` (nxcheck's made-up player), `-stress`, `-start N`;
TSBRIDGE, TSGHOST, NXGAME as nxcheck's; TSSPEED=1 at 7 MHz; TSBORDER=1 T on (TSFULL=1 with TSSHOT=k: the frames with the border); TSGS=neo a NeoGS, TSGS=0 no card
(the AY's tones checked); TSWAV=file, TSWAVCPP=file the card's samples and the C++ port's
POKEY at that rate (WAVs to listen to). TSCOVOX=1 with `build/covox`: the Covox build (its samples; TSWAV and TSWAVCPP for them too).

Both .spg are also built on GitHub (the workflow `build`: its artifacts). Put River_Raid.rom (the
cartridge image, 8192 bytes) anywhere on the SD card: the program searches the card at the
start (`load_rom.asm`: its first partition or the whole card, FAT16 or FAT32, the root first,
then its folders, 8 deep; the long name in any case, or the short RIVER_~1.ROM). Without it: a
message in the middle of the screen until a key, then the card is searched again. While the
start works the screen is black (`screen_black`: all of CRAM black at once, whatever mode Wild
Commander left: its ZX screen in page 5 is where the start's buffers go).

`build/tools/tscheck -spg build/river_raid_gs.spg 600 out.ppm -sd folder` runs the .spg with a
host folder as the SD card (`-img file`: a card's image); `-sna build/river_raid.sna 600
out.ppm` the snapshot.
