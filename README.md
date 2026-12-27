# River Raid for modern ZX Spectrums

English | [Русский](README.ru.md) | [Українська](README.uk.md) | [Deutsch](README.de.md) | [Polski](README.pl.md) | [Italiano](README.it.md) | [Español](README.es.md) | [中文](README.zh.md) | [日本語](README.ja.md)

River Raid (Activision, Atari 8-bit, 1983, by Carol Shaw) on today's ZX Spectrum machines:
the **ZX Spectrum Next** and **TS-Conf** (ZX Evolution / Pentevo), and on the **Pentagon 128** and the **ZX Spectrum 128K** and **48K**.
All are built on the C++
port in [djdron/river_raid](https://github.com/djdron/river_raid), which works out how the
original does everything and is checked against it frame by frame. The game's logic is the
original's, frame by frame, in the same RAM at the same addresses; each machine shows it with
its own hardware.

An unofficial fan project for educational purposes, not affiliated with Activision or
Microsoft. No part of the game is included: the program reads your own cartridge image at
run time.

## The ports

| | [ZX Spectrum Next](next/README.md) | [TS-Conf](tsconf/README.md) (ZX Evolution / Pentevo) | [Pentagon 128 / ZX Spectrum 128K](pentagon/README.md) | [ZX Spectrum 48K](pentagon/README.md) (work in progress) |
|---|---|---|---|---|
| File | `river_raid.nex` (opened in the Browser) | `river_raid.spg` (started from Wild Commander) | `river_raid.scl`, a TR-DOS disk (`RUN "RIVERRAI"`); `river_raid.tap` on the 128K (Tape Loader); both hold the 128K build and the turbo build, a speed test picks | `river_raid48.tap` (`LOAD ""`) |
| The ROM | `River_Raid.rom` in the same folder as the .nex | `River_Raid.rom` anywhere on the SD card (FAT16/32) | `RIVERRAI.D` on the disk in drive A or B; on the tape, a CODE file after the game | on the tape, a CODE file after the game |
| The river | Layer 2, each line's bank dots drawn in its colour's entry (one palette) | the 16-colour mode scrolled by the hardware, each line's bank dots drawn in its colour's entry (one palette) | the Spectrum's screen, in colour by its attributes (or black and white, C): each line made once into code that pushes it, a picture every 2 frames (3 while 2 do not fit) drawn behind the beam; in the turbo build every frame, into the screen not shown | the Spectrum's screen, black and white: each line made once into code that pushes it (shorter than the 128K's), every picture drawn again behind the beam, each sprite's rows two at a time right after the river's |
| Enemies, plane, missiles | sprites | sprites | drawn over the river (their pictures made at the start; the 128K build makes them moved, the turbo build moves them while drawing) | drawn over the river, moved while drawing (as the turbo build) |
| The panel, scrolling line | the tilemap | tile layer 1 (as the Next's tilemap), sprites | the panel's characters; no scrolling line or logo | the panel's characters |
| The sound | POKEY emulated by the program into the DAC (zxnDMA), the pure tones on the AY | the pure tones on the AYs, the rest (noise, explosions, the missile) on a General Sound when there is one (POKEY emulated by the card's own Z80), else on the Covox (by the main CPU, as on the card); mono | all on the AY: the pure tones, the noises by the AY's noise through a low tone | all on the AY, as the 128K (where there is one) |
| CPU | 28 MHz (fits in 14, nearly in 7; at 3.5 all the sound on the first AY, as the Pentagon's) | 14 MHz (fits in 7 on the Covox too, in 3.5 with a General Sound; on the Covox at 3.5 all the sound on the first AY, as the Pentagon's) | 3.5 MHz: 25 pictures a second, 21–24 in the busiest places (from bridge 80); the turbo build at 7 or 14 MHz (the Pentagon 1024 SL, the Scorpion ZS 256 Turbo+, the ZX Evolution): two screens, 50 pictures a second | 3.5 MHz: 12-20 pictures a second, the game at the Atari's speed |
| TV | PAL 50 Hz or NTSC 60 Hz (CAPS + 1) | PAL 50 Hz | PAL 50 Hz | PAL 50 Hz |
| Details | [next/README.md](next/README.md) | [tsconf/README.md](tsconf/README.md) | [pentagon/README.md](pentagon/README.md) | [pentagon/README.md](pentagon/README.md) |

The game is complete on all three: the attract mode, games 1-8 (starting at bridge 1, 5, 20 or
50; one player or two taking turns), the plane, fuel and depots, enemies, tanks, helicopters'
missiles, bridges, score, lives, high score, pause, the panel; on the Next and TS-Conf also the
scrolling line with the rainbow logo. All three are in colour and play all the sounds. None has been run on
real hardware yet: all are checked on the emulator
[Xpeccy+](https://github.com/dotkoval/xpeccy-plus) (its Next, TSConf and Pentagon cores). The 48K build (in the Pentagon port, work in progress) is black and white.

## Getting it

The programs are built on GitHub at every push:
[Actions](https://github.com/djdron/river_raid_zx/actions), the workflow `build`, its four artifacts: `river_raid.nex`,
`river_raid.spg`, `river_raid.scl` and `river_raid.tap`. You need your own `River_Raid.rom`: the
cartridge image, 8192 bytes, no header (as the C++ port uses). Without it a message asks for
it, and after a key the program looks again.

## Controls

| | Keyboard | Joystick |
|---|---|---|
| fly | Q A O P | Kempston |
| fire | Space or M | fire |
| START | Enter | (Next: START on a Mega Drive pad) |
| SELECT (the game, 1-8) | G | (Next: A on a Mega Drive pad) |
| pause | H | |

The Next has a few more keys (PAL/NTSC, the sound, the CPU's speed, the frame's time on the
border): [next/README.md](next/README.md). On TS-Conf and the Pentagon T shows the frame's work
on the border; on TS-Conf CAPS + 3 the CPU's speed; on the Next and TS-Conf C the NTSC or PAL colours and V the
Altirra or atari800 colour model, as in the C++ port; on the Pentagon C colour or black and white.

## How it is checked

Anything that changes what the game does is done first in the C++ port, then in the code the
ports share (`src/`). Each port has a check that runs the program on Xpeccy+'s core with no
window, beside the C++ port with the same input and the same POKEY counter, and compares them
after every frame: the game's state, the river generator, the panel, and the picture pixel by
pixel (`make check` for all, or `make -C src/next check`, `make -C src/tsconf check`,
`make -C src/pentagon check`; a
made-up player plays hundreds of thousands of frames). The Next's program is also compared
with the original cartridge itself, run on libatari800 (`make -C src/next check-original`).

## Building

```
make deps          # sjasmplus, the C++ port and Xpeccy+ into deps/ (git, a C/C++ compiler, make, cmake, zlib)
make               # all: src/next/build/river_raid.nex, src/tsconf/build/river_raid.spg, src/pentagon/build/river_raid.scl, river_raid.tap
make -C src/next   # only the Next's (make -C src/tsconf, make -C src/pentagon: only theirs)
```

Building needs only sjasmplus; the checks need the rest and your ROM at `rom/River_Raid.rom`.

## The repository

| Path | What |
|---|---|
| `src/` | the code the ports share: the game's logic, the river generator, the objects' placement and collisions, the panel's characters, the sound driver and POKEY's emulation (what differs between the machines under `ifdef NEXTBUILD` / `TSBUILD` / `PNBUILD`) |
| `src/next/` | the ZX Spectrum Next's own code, its Makefile, tools and checks ([next/README.md](next/README.md)) |
| `src/tsconf/` | TS-Conf's own code, its Makefile, tools and checks, the General Sound's program in `gs/` ([tsconf/README.md](tsconf/README.md)) |
| `src/pentagon/` | the Pentagon's own code, its Makefile, tools and checks ([pentagon/README.md](pentagon/README.md)) |
| `Makefile`, `tools/` | `make` and `make check` for all the ports, `make deps` (`tools/get_deps.sh`), `tools/doc_languages.py` |
| `.github/workflows/build.yml` | the build on GitHub: the .nex, the .spg, the .scl, the .tap and the 48K's .tap |
| [docs/HOW_IT_WORKS.md](docs/HOW_IT_WORKS.md) | how the Atari's picture, collisions and sound are made on the Next, on TS-Conf and on the Pentagon, for everyone |
| [next/NOTES.md](next/NOTES.md) | how the Next's program is done and what was found, with numbers |
| [tsconf/NOTES.md](tsconf/NOTES.md) | the TS-Conf port's own: the board, the INT, the General Sound and the Covox, the start, with numbers |
| [pentagon/NOTES.md](pentagon/NOTES.md) | the Pentagon port's own: the picture drawn behind the beam, the river lines' code, the sprites, the disk, with numbers |
| [CODE.md](CODE.md) | the code the ports share, routine by routine: the game, the river, the collisions, the sound |
| [next/CODE.md](next/CODE.md) | the Next's own files routine by routine, with the numbers measured on it |
| [tsconf/CODE.md](tsconf/CODE.md) | the TS-Conf port's assembly source routine by routine, and how the two machines differ |
| [pentagon/CODE.md](pentagon/CODE.md) | the Pentagon port's assembly source routine by routine |
| [HANDOFF.md](HANDOFF.md) | the project's state, for picking the work up |

## Licence

The project's own code and documentation are under the MIT licence, see [LICENSE](LICENSE).
`src/next/palette.inc`, `palettes.inc`, `src/tsconf/palette_ts.inc` and `palettes_ts.inc` are made from the palette model of the
C++ port (MIT). `src/font.inc` is the font of AltirraOS (Copyright (C) 2008-2018 Avery Lee;
free to copy and distribute with its notice, which the file keeps), as the C++ port has it:
the Atari OS ROM is not part of the cartridge. The checks use [Xpeccy+](https://github.com/dotkoval/xpeccy-plus) (MIT) and the assembler
[sjasmplus](https://github.com/z00m128/sjasmplus) (BSD-3); neither is included, `make deps` fetches them. River Raid itself (the ROM, its
code, graphics and sound) belongs to its right holders and is not covered by this licence.
