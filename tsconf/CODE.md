# The TS-Conf port's assembly source, file by file

English | [Русский](CODE.ru.md) | [Українська](CODE.uk.md) | [Deutsch](CODE.de.md) | [Polski](CODE.pl.md) | [Italiano](CODE.it.md) | [Español](CODE.es.md) | [中文](CODE.zh.md) | [日本語](CODE.ja.md)

For Z80 programmers who want to read the TS-Conf port's code or make it faster. The game itself (its logic, the river's generator, the objects' placement and collisions, the sound driver) is the code both ports share in `src/`; [../CODE.md](../CODE.md) describes those routines, and this document only says what differs here. What is TS-Conf's own, in `src/tsconf/` (the picture, the bank colour by line, the sprites, the panel, the sound on a General Sound or a Covox, the start from an SD card), is described here routine by routine, with what it costs. The overview is in [README.md](README.md).

## The two machines side by side

The same game, two ways of showing it. What differs, and where it shows in the code:

| | ZX Spectrum Next | TS-Conf (ZX Evolution) |
|---|---|---|
| CPU | Z80N at 28 MHz (3.5 / 7 / 14 / 28), interrupts off: the frame by polling the raster line | Z80 at 14 MHz (3.5 / 7 / 14), the cache on; the frame INT, IM 2, moved down the frame from event to event |
| Z80N instructions | `nextreg`, `mul`, `outinb`… | none: a register is `ld bc,port / out (c),a`; `mul` not needed |
| Memory | 8K slots (MMU, NR $50–$57) | 16K windows (PAGE0–PAGE3); window 0 RAM written (MEMCONFIG), so the Atari's RAM lives at $0000 |
| The river | Layer 2, 320×256, 8 bits, stored by columns: a line is 320 writes down the columns, 10 pages in turn | 16 colours, 320×240, a line of 256 bytes a row (2 dots a byte): a line is 160 bytes along the row, one page, filled mostly by the DMA |
| Scrolling | NR $17, a ring of 256 lines | GYOFFS, a ring of 512 lines (`scroll` 9 bits) |
| The bank's colour by line | Layer 2's entries 1 and 4–10, set once; a line's bank dots in its colour's entry (`line_bank`) | CRAM entries 1 and 9–15 of one palette (PALSEL 0), set once; a line's bank dots in its colour's entry (`line_bank`) |
| Sprites | 128 patterns of 16×16, 4 or 8 bits, scale ×2 ×4; an object is a sprite per 16 rows, a decoration 6 sprites; the list's places fixed | one 512×512 4-bit picture memory (SGPAGE), any size to 64×64, no scale: each picture kept at 16, 32 and 64 dots across; an object is one sprite, a decoration two; the SFILE's entries fixed |
| Colours | NR $41 etc., 9 bits | CRAM through the FM window at $E000 (`CRAM_SHADOW`): the colours, and the sprites' list (SFILE) at $E200, are plain memory writes |
| The panel and the scrolling line | the tilemap over everything, its Y and X scroll by the Copper; the scrolling line a ring of tiles + one sprite at the wrap | tile layer 1: the characters as tiles drawn once (a character two tiles), the game writes only the map; its Y never changes (T1YOFFS 6), its X the panel's, from the scrolling line's row the line's (T1XOFFS by the frame INT); the scrolling line a ring of 32 characters across the map's 512 dots; tile layer 0 the grey under the characters and the black above and below the river |
| Sound | the noises POKEY makes into a ring, the zxnDMA to the DAC (`pokey_frame` on the main CPU right after `apply`, ~22 000–34 000 of its 28 MHz ticks a frame); pure tones on 3 AYs | pure tones on 2 AYs (the same code, `src/ay_tones.asm`); the rest on a General Sound's own Z80 (`src/tsconf/gs/`): the main CPU sends 8 bytes a frame (~5 000 with the driver and the AYs). Without a card, on the Covox: the main CPU runs `pokey_frame` into a ring, the line INT puts it out to port $FB (~48 000 ticks a frame the INT; the ring's fills by the DMA). |
| The cartridge | esxDOS: River_Raid.rom from the program's folder | the program's own SD and FAT16/FAT32 code: the card searched (Wild Commander gives no folder) |
| TV | 50 or 60 Hz (CAPS + 1) | 50 Hz only: the board's frame |
| Clearing the picture | PUSH, two Layer 2 pages a frame | the DMA's fill, half the picture a frame |
| Tools | `nxcheck` (Next core), `NXHISTALL` + `tools/prof.py` | `tscheck` (TSConf core), `TSHISTALL` + `src/next/tools/prof.py` |

## The numbers

Times are the TSConf core's ticks at 14 MHz (the CPU's clock), a frame has ~286 800. From
tscheck's histogram (`TSHISTALL=file`, then `python3 src/next/tools/prof.py build/test.sym file 60`,
divided by the frames), on the check's build (`-DTEST`: the game's code; there is no screen
memory in either). With a General Sound, so the noises cost the main CPU nothing. Two runs:

- **A**: bot 1, 3 000 frames from the start: the work ~35 900 a frame on average, ~54 500 at
  most;
- **B**: `-stress` from bridge 80, 6 000 frames (`TSBRIDGE=80 TSGHOST=1 NXGAME=1 … -bot 1
  -stress`: all slots taken, full speed, always firing): ~58 800 on average, ~77 900 at most.

The work is from the start of `apply` (after `wait_frame`) to `frame_done`: all but the wait for the frame INT. The parts below come from the histogram, which counts every instruction: `apply` and the INTs too.

By part (A / B):

| part | A | B |
|---|---|---|
| the display: objects' placement and collisions, the objects' sprites (`display`, `ds_*`, `dh_*`, `hit_*`, `obj_off`) | 15 000 | 29 400 |
| new river lines (`river_gen`, `render_line`, `line_done`, `push_line`) | 4 200 | 9 800 |
| the other sprites (`build_sprites`, `pl_*`, `deco_*`, `sfile_put`) | 2 600 | 3 400 |
| `apply`, the panel and the INTs (`apply`, `panel_frame`, `panel_draw`, `irq`, the panel's printing) | 5 100 | 5 200 |
| sound (`sound_driver`, `snd_*`, `gs_*`, `ay_*`) | 4 900 | 5 200 |
| the game logic and the rest (`move_objects`, `main_loop`, `random_step`, `vbi`, …) | 5 600 | 7 200 |

The most expensive routines (A / B):

| routine | A | B | file |
|---|---|---|---|
| `display` (own code) | 4 400 | 8 600 | display_simple |
| `ds_obj` | 2 400 | 5 700 | display_objs |
| `ds_edge_test` | 1 700 | 5 400 | display_simple |
| `dh_pf` | 2 100 | 4 500 | dh_pf |
| `render_line` | 1 600 | 3 800 | render |
| `move_objects` | 1 100 | 2 100 | game |
| `gs_send` + `gs_wait_c` + `gs_wait_d` | 2 200 | 2 100 | sound_gs |
| `panel_frame` | 1 600 | 1 600 | panel_ts |
| `dh_lists` | 1 400 | 1 400 | display_hits |
| `scroll_objects` | 500 | 1 100 | river_gen |
| `ay_out` | 1 300 | 1 300 | sound_ay |
| `draw_line` | 500 | 1 200 | river_gen |
| `build_sprites` | 900 | 1 000 | sprites |
| `apply` (own code) | 1 000 | 1 000 | river_raid |
| `pl_sprite` | 500 | 1 000 | sprites |
| `dh_sprites` | 1 000 | 1 000 | display_hits |
| `dh_obj` | 300 | 800 | display_hits |
| `irq` | 800 | 800 | river_raid |
| `deco_frame` | 600 | 800 | sprites |
| `ay_frame` + `ay_c1`–`ay_c4` | 600 | 800 | ay_tones |
| `obj_off` | 400 | 400 | sprites |
| `hit_setup` | 100 | 300 | display_hits |
| `sfile_put` | 300 | 300 | river_raid |
| `panel_draw` | 200 | 200 | panel_ts |

At 7 MHz (`TSSPEED=1`, ~143 400 ticks a frame) the work is the same instructions: `-stress`
from bridge 80 ~47 600 on average, ~66 400 at most, none late; at 3.5 MHz (`TSSPEED=0`, ~71 700
a frame) bot 1 ~28 000 / ~43 100 and `-stress` from the start ~27 200 / ~42 500, none of 3 000
late; `-stress` from bridge 80 ~47 200 / ~65 800 over 6 000 frames, none late either.

(`prof.py` takes a routine's name from the nearest global label below the address. Addresses
below $4000 are the start's work in INIT_PAGE: leave them out.)

## Memory while the code runs

16K windows and the pages in them (the board's 16K pages):

| window | address | normally | remapped by |
|---|---|---|---|
| 0 | $0000–$3FFF | 1 (`ATARI_PAGE`): the Atari's RAM at the original's addresses | at the start: 3 (`INIT_PAGE`: `sprite_pics.asm`, `gs_load.asm`, `load_rom.asm` run there) |
| 1 | $4000–$7FFF | 5 (`WORK_PAGE`): $4000 free (`SPANS`: load_rom's sector buffer at the start), buffers at $6000 (`ov_exp2/4`, `eg_*`, `bg_*`, `edge_lo/hi`, `edge2_*`, `rnd_tab`), the OS font at $7D00 | `render_line`: a page of the river's picture (32–47); `panel_draw`: the tile map (7); at the start also the tiles (8) and the sprites' pictures (24–31); always put back to 5 |
| 2 | $8000–$BFFF | 2 (`CODE_PAGE`): code to ~$9C35, the cartridge at $A000 | — |
| 3 | $C000–$FFFF | 6 (`HIGH_PAGE`): code to ~$DFF5, then at $E000 the FM window (`CRAM_SHADOW`: CRAM $E000–$E1FF, the SFILE $E200–$E3FF; the writes also go to the RAM under it), tables and variables to ~$F59A, `spans.asm` after them (no room left for code below $E000), the stack, the IM 2 vectors at $FE00 | — |

The pictures: the river from page 32 (`VID_PAGE`, 16 pages: 512 lines of 512 bytes, 320 dots of
each shown), the tile map (both layers) in page 7, the tiles' dots (layer 0's and the panel's
characters) from page 8, the sprites' 512×512 dots in pages 24–31 (`SGPAGE`), `pk_channel`'s quotients on the Covox in pages 48–79 (`DIV_PAGE`). The INIT_PAGE's
code ends at ~$0D68, the work page's buffers at $7600. The FM window is on for good: nothing
else may use $E000–$E3FF, and $E400–$E4FF are its registers (`palette_lo` is there, read only).

## The frame

`main_frame` (river_raid.asm), every frame:

1. Snapshots what this frame's picture shows (`scroll`, the edge and water colours, the player), `read_input`.
2. Normally: `prepare` → `display` → `build_sprites` → `main_loop` → `vbi`. During a reset (`busy`): `display` → `build_sprites` → `clear_layer2_page` → (`finish_reset` in the last) → `vbi`.
3. `wait_frame`: HALT until the frame INT has come (`frame_flag`), at `FRAME_LINE`, below the panel.
4. `apply`: everything built goes live (the scroll, the sound, the colours, the SFILE and the
   INT's event for the frame to come).
5. `panel_draw`: the panel's characters that changed and the scrolling line's new ones, into
   tile layer 1's map, right after `apply`: the map is the one shown and the frame INT comes just
   above the panel, so they must be written before the beam gets there (at 3.5 MHz the Covox's
   samples, made first, took it past).
6. `snd_frame`: the sound of the frame now shown, as the Next's `pokey_frame` right after its `apply`: the AYs' tones out at once; on the Covox its samples too (`cvx_frame`); a card makes its own when `apply` sends it the registers.

While the picture is drawn the INT comes twice, at the events of the list `apply` armed
(`ev_panel`): EV_T1X at the scrolling line's row (tile layer 1's X, T1XOFFS), then the frame's
(EV_END) below the panel. Each comes at the right border of the line before (HSINT = 208), and
T1XOFFS is taken from the line after the next, so the line is in place at any CPU speed and
wherever the work is. The panel needs no other INT: tile layer 1's Y never changes and its X is
the panel's from the frame's top (`river_regs`). The bank's colours need none either: each
line's dots are in its colour's entry of the one palette.

### Sound and INTs in a frame

The frame's common order is in "The order in a frame" in [../CODE.md](../CODE.md). TS-Conf's own:

- All the time, on top of the frame's code, the INT comes at the events: the scrolling line (EV_T1X), then the frame's (EV_END) below the panel. On the Covox also `line_int`: ~320 times a frame it plays the next sample from the ring (off at 3.5 MHz).
- `apply`, right after `wait_frame`: `river_regs` (the frame's scroll and colours), `panel_frame` (the panel's numbers, the scrolling line), `sfile_put` (the sprites into the SFILE by DMA); with the General Sound also `snd_out` (the card's registers).
- `panel_draw`: the changed characters into the map shown, before the beam gets there.
- `snd_frame`. On the General Sound only the AY tones. On the Covox `cvx_frame` → `pokey_frame`: the POKEY channels (`pk_channel`, then `pk_noise` or `pk_g4`) put their steps into the ring; DMA clears a piece of the ring while the AY tones are worked out (`ay_frame`); `snd_sum` turns the steps into levels.

---

## The shared files (`src/`)

The game's code, one file for both machines; what differs is under `ifdef NEXTBUILD` (the Next) or `ifndef NEXTBUILD`:

- `river_gen.asm`, `panel.asm`, `display.asm`, `display_simple.asm`, `display_hits.asm`, `dh_pf.asm`, `spans.asm`, `vars.inc`, `font.inc`, `random.inc`, `poly.inc`: the same for both.
- `game.asm`: `tm_colour` writes BORDER here (a CRAM entry: `TM_*` are group 11's free entries from 2, their colours set by `tm_cram`), and `TM_COLOUR` calls it only while T is on; `push_line` moves `scroll` in a ring of 512 lines (9 bits) and draws into the picture's line `scroll + RIVER_TOP`.
- `play.asm`: `clear_layer2_page` is each machine's own (here in river_raid.asm, the DMA); `read_input` here without CAPS + 1 (no 60 Hz), CAPS + 2 (sound off), the second Kempston and the Mega Drive pad; its CAPS + 3 goes round three speeds (14, 7, 3.5 MHz), on the Covox too (`cpu_spd`: at 3.5 `cvx_frame` makes no samples, all the sound on the first AY).
- `sound.asm`: here only `sound_driver` and `sound_random`; the Next's `pokey_frame` and the DMA are `ifdef NEXTBUILD`.
- `sound_pulses.asm`, `sound_handlers.asm`, `pokey_ring.asm`: POKEY's samples on another processor: the General Sound's program (`src/tsconf/gs/gs_pokey.asm`, `-DGSBUILD`) and the Covox's sound (`sound_covox.asm`) both include `pokey_ring.asm`; no `mul` (adds), and the 17-bit counter's pointer wraps at $C0 on the card (its 16K at $C000), at $0000 elsewhere.
- `display_objs.asm`, `render.asm`, `sprites.asm`, `load_rom.asm`, `unpack.asm`, `river_raid.asm`: each machine has its own (here in `src/tsconf/`, below), with the Next's names where they do the same job; `ds_obj` writes its slot's one SFILE entry (`spr_obj`) from `obj_pic` (the Next's writes the slot's two sprites).
- `vars_shared.asm`, `macros.inc`, `tables.inc`, `checks.asm`, `lz_unpack.asm`, `lr_msg.asm`, `dh_tables.asm`, `game_frame.asm`, `pics.asm`, `vars_pics.asm`, `pl_sprites.asm`, `line_bank.asm`, `char_sets.asm`, `ds_obj.inc`, `pokey_make.asm`, `snd_sum.asm`, `pokey_ch.inc`: what the Next and TS-Conf (some of it the Pentagon too) did alike, one file each, here wherever a page has room ([../CODE.md](../CODE.md), *The machine-side code the ports share*).

The shared routines are described in [../CODE.md](../CODE.md); their costs here are in the table above.

## river_raid.asm: the frame, the start, the INT, the colours

The top file: the board's ports, memory, the pages, `include`s, the frame, the INT, `apply`,
the river's palettes, variables and buffers.

| routine | called | what and how | A / B |
|---|---|---|---|
| `start` | at load | 14 MHz and the cache (SYSCONFIG $06), window 0 RAM (MEMCONFIG $0E), the pages, `screen_black`, `load_rom` (SPG builds), `init_tables`, `init_video`, the sprites' pictures (`obj_pics`, `pl_pics`, `panel_pics`, `deco_pics`), `gs_load`, then the Atari's RAM in window 0, `panel_init`, `ay_off`, `ay_tables`, RANDOM's seed, IM 2 (vectors at $FE00), `restart`. | once |
| `restart` | `start` | `tv_setup`, the picture cleared (both halves by the DMA, waited for), the frame INT at `FRAME_LINE`, `deco_clear`, `start_attract`, the panel drawn whole, falls into `main_frame`. | once |
| `main_frame` | every frame | See *The frame*. | 630 / 630 |
| `wait_frame` | `main_frame` | HALT until the next frame INT (`frame_flag` cleared first: one that came during the work is too late for `apply`; one just before the HALT sends it back to the test, `irq.frame`): idle time, not work. | — |
| `irq` | the INT | The event at `ev_ptr`: EV_T1X T1XOFFS (the scrolling line's X); the frame's (EV_END) `frame_flag`. At the frame's event it also puts apply's registers and events back (`river_regs`, `ap_pal`, `ev_go` from `ap_list`): a late frame shows the last one again. Each event record holds the next one's VSINT line. EV_T1X writes its port first (latched for the line after the next: at 3.5 MHz just in time), then VSINT, EI before the pops. At 3.5 MHz (a line 224 ticks) nothing is lost or late. Two a frame. | 800 / 800 |
| `vsint_set` | `irq`, `apply`, `restart` | VSINT = HL (9 bits). | 140 / 140 |
| `apply` | after `wait_frame` | GYOFFS = `show_scroll` and tile layer 1's X the panel's (`river_regs`); `snd_out` (the card's frame); `panel_frame` (the scrolling line's X into `ev_panel`); the shell's and the plane's colours into CRAM; `sfile_put`; PALSEL `PAL_RIVER` with this frame's edge and water in its entries 2 and 3 (and the decorations', `DECO_PAL`), or `PAL_BLACK` while the picture is cleared after a reset (from its second frame) or the colours are off (`show_bank` 0); the INT armed at `ev_panel`'s first event (DI around it). | 1 000 / 1 000 |
| `sfile_put` | `apply` | The SFILE's entries are always the same (`spr_list`, see *sprites.asm*); the DMA copies them all (DMACTRL $85, RAM to SFILE, one burst; the CPU only programs it). While the DMA is busy (a reset's clearing) the CPU copies them through the FM window at $E200. | 300 / 300 |
| `clear_layer2_page` | `main_frame` during `busy`, `restart` | Half of the river's picture (256 lines × 160 bytes, 4 pages) a frame by the DMA's fill (DMACTRL $14, 80 words × 256 lines from `dma_zero`); none in the reset's first frame (`l2_wait`); nothing while the DMA is busy. The CPU only programs it (~150 ticks). | |
| `dma_wait` | `restart`, `init_video` | Until the DMA is free (DMACTRL bit 7). | |
| `init_tables` | `start` | As the Next's (`ov_exp2/4`, `edge_lo/hi`, `edge2_*`, `dh_init`). | once |
| `init_video` | `start` | The river's mode (VPAGE 32, VCONFIG $81, PALSEL 0); the tile map (page 7: layer 0's rows 0–23 tile 1 black, 184 tile 3 a black line over grey, 185–223 tile 2 grey, 224–239 black, the river's rows none) and its tiles' dots (page 8); T1YOFFS 6, T1XOFFS the panel's; the sprites' 128K cleared by the DMA; TSCONFIG $E0 (tile layers 0 and 1 and the sprites on); the FM window on for good, CRAM and SFILE zeroed; `bank_init`; the tank's colour; HSINT, the frame INT only (INTMASK 1). | once |
| `screen_black` | first in `start` | TSCONFIG 0, BORDER 0, all 1K of CRAM and SFILE zeroed through the FM window: black whatever mode Wild Commander left (its ZX screen in page 5 is where the start's buffers go). | once |
| `tv_setup` | `restart` | PAL only: `init_line_tables`, RANDOM's PAL columns, `rnd_tables`. | |
| `test_ghost` | test builds | tscheck's TSGHOST, as the Next's. | |


## render.asm: a line into the picture

| routine | called | what and how | A / B |
|---|---|---|---|
| `render_line` | `line_done` | `line_bank` first. Colour clocks 20–179 of the line into the picture's line HL (0–511): page `VID_PAGE` + line / 64 into window 1, the line at $4000 + (line & 63) × 256. By the line's numbers (`eg_*`, `bg_*` at `span_top`, as `draw_line` wrote them, copied to `rl_n`): the whole line the bank's value (its colour's entry; the edge's on a flashing line), then the water's gaps over it, both by the DMA's fill (DMACTRL $04 from `rl_word`, in words: a byte more either side goes under an edge); then by the CPU the edges (4 dots either side of each water gap) and a small island's inside. The decorations are sprites. If the DMA is busy (a reset's clearing, the SFILE) it waits first. WORK_PAGE back at the end. | 1 600 / 3 800 |
| `line_bank` | `render_line` | The C++ port's `lineBankColour`, worked out only when it can change: past a bridge's road (`road_row` $7F) nothing; on the first line past it (`road_row` $7E) the new green (`bank_colour`) once; on a road row its colour from the table at $B4E5; before the road (`road_row` negative) `bank_colour`. A colour other than the line before's (`rl_colour`): its entry (1 or 9–15, by its place in `bank_cols`) in both nibbles into `rl_sub`. `road_row` is set to $FF when the bridge is placed (`place_object`) or put back (`restore_checkpoint`: $4A + height − $5E) and moved a line on in `scroll_objects` up to the bridge's height. | 50 / 90 |
| `bank_init` | `init_video` | The bank's colours, each once: $D2, $D6, then the 20 road rows' (`bank_cols`, `bank_n`, at most 8); their CRAM entries in group 0: 1, then 9–15 (`cram_set`). | once |

## sprites.asm: the river's sprites

The TS-Conf's sprites have no scale, so every picture is kept at 16, 32 and 64 dots across (an
Atari pixel is 2 dots; a player 8 pixels at size ×1, ×2, ×4). An object is a single sprite up
to 24 rows (the Next makes two per slot). Palettes: objects 14 and 15 (`OBJ_PAL_A`,
`OBJ_PAL_B`, the row colours at places 1–15), shell and missile 8, tank 9, plane and bullet 10,
decorations 13 (`DECO_PAL`: 1 black, 2 the edge, 3 the water). The SFILE's entries (6 bytes
each: Y with YS and ACT, X with XS and the flip bits, the tile and the palette) are always the
same, in `spr_list`: the decorations (`spr_deco`, two each, `DECO_MAX` 6), the objects by slot
(`spr_obj`, written by `ds_obj`), the plane, its bullet, the tank, the helicopter's missile and
the shell (`spr_pl`), an end entry, then the panel's needle and logo (`spr_s1`); a hidden one
has ACT off. `apply` copies them all.

| routine | called | what and how | A / B |
|---|---|---|---|
| `build_sprites` | `main_frame` | `deco_frame`; the players' entries off, then the plane, its bullet, the tank, the helicopter's missile, the shell (the order `drawRiver` draws them) by `pl_pattern` + `pl_sprite`. During a reset nothing: the entries stay as they were. | 900 / 1 000 |
| `obj_off` | `display` (at its start) | The objects' entries' ACT off (`ds_obj` puts in those drawn). | 400 / 400 |
| `deco_add` | `dl_deco` (a decoration's first row) | The next two entries (the oldest's, when all 6 are taken) become the new decoration's: its pictures from `deco_pic` by its width (64 dots, then the rest; the second off if none), X from its byte, Y its top row's place above the line, less the scroll the last frame showed. | ~20 |
| `deco_frame` | `build_sprites` | Each decoration's Y on by the lines the river moved since the last frame (`deco_scroll`, 9 bits: above the river they are under tile layer 0), both entries; the oldest dropped once wholly below the river (Y 184 on). | 600 / 800 |
| `deco_clear` | `restart`, a reset's end | No decoration (gone with the picture). | |
| `pl_pattern`, `pl_sprite` | `build_sprites` | The frame's picture from its table ($FF: none); a 16-dot sprite at line D (none below the river), position E, palette C. | ~100 a sprite |
| `cram_set` | the start, `init_video` | CRAM entry A × 16 + B = Atari colour E (`palette_lo`). | |

## sprite_pics.asm (INIT_PAGE, at the start): the sprites' pictures

Into the 512×512-dot picture memory (SGPAGE, 4 bits a dot, a line of 256 bytes) through
window 1; a picture's tiles are 8×8, numbered (line / 8) × 64 + x / 8.

| routine | called | what and how |
|---|---|---|
| `gfx_alloc` | `pic_set`, `pl_pics`, `panel_pics`, `deco_pics` | A place for a picture BC dots across, A rows (a multiple of 8): along the lines while they hold it, then the next lines (`gfx_cx`, `gfx_cy`, `gfx_rh`). |
| `gfx_tile` | | The tile number of a dot. |
| `gfx_row` | | Row C of a picture: byte D's dots (bit 7 first) in colour E at the three widths (2, 4, 8 dots a bit), or only the first (B 1). |
| `obj_pics` | `start` | As the Next's `obj_pics`: for types 7–15 the kinds they can have (their own, `ROM_NEXT_KIND`'s below $0C, the explosion's), each mirrored too, height + 1 rows as the DLI draws them; each picture once at the three widths; a dot's value its row colour's place in palette 14 or 15 (made when new: `cram_set`); `obj_pic` (by kind + 16 mirrored and type: the picture, bit 7 the palette) for `ds_obj`. |
| `obj_lookup` | `obj_pics` | A picture made already, by its top row's shape byte ($B900 + E) and colour byte ($B700 + D): `obj_head` (by the shape byte) then its chain in `obj_e`. |
| `pic_set` | `obj_pics` | Picture `op_p`'s three tiles (at gfx_x, + 16, + 48) and its YS. |
| `pl_pics` | `start` | The plane's 10 frames, the tank's 8, the shell's 7 (from their ROM pointer tables, as `prepare` copies them), the bullet and the helicopter's missile: 16 dots across, colour 1; one picture per address, $FF for an empty frame. |
| `panel_pics` | `start` | The needle (missile 1: 2 colour clocks, 10 rows) and the logo: player 3 at 64 dots (data $FC), player 2 (data $FF) a clock further left each row (7 rows in 32 dots). |
| `deco_pics` | `start` | The decorations' pictures, once for each width drawn (3, 4, 5, 6, 8, 10 bytes): their rows from the ROM's bitmaps, 64 dots a picture at most (10 bytes: 64 + 16); a bank dot none (the bank's colour under it), the background's 1 (black), the edge's 2, the water's 3 (`DECO_PAL`); `deco_pic` by the width. |

## panel_ts.asm: the panel and the scrolling line

The characters are tile layer 1: each 8×8 character two tiles (an Atari pixel is 2 dots), drawn
once at the start; the game writes only the map, as the Atari's character mode: a character's
code, its colour bits (7–6) the tiles' palette (CRAM groups 4–7: the panel's PF0–PF3, the
scrolling line's in group 4). Its Y never changes (T1YOFFS 6): the second and third rows are on
the tiles' grid, the first row (4 dots lower in its tiles) and the scrolling line (1 lower)
have tiles drawn that much lower, two map rows each. Its X is the panel's (8) from the frame's
top, the scrolling line's from that row (EV_T1X). Under it tile layer 0: the grey on rows
185–223, black on the others, which also hides the river's sprites there (S0); the needle and
the logo are sprites over it (S1). The scrolling line is a ring of 32 characters across the
map's 512 dots.

| routine | called | what and how | A / B |
|---|---|---|---|
| `panel_init` | `start` | The Atari's two character sets into its RAM where the game builds them (A0FB–A143: the scrolling line's at $0600, the panel's at $0800); the colours (CRAM: the characters' groups 4–7, the needle's, the logo's rows from $B48D, the tiles' black and grey); the characters' tiles (`pt_set`: the panel's on the grid and 4 dots lower, the scrolling line's 1 lower); all of it marked to be written at the first frame. | once |
| `panel_frame` | `apply` | The scrolling line's X (`pf_gx` = 16 TEXT_LO + 38 − 2 FINE_SCROLL, 9 bits) for the INT's EV_T1X; the needle (missile 1 at fuel / 8 + $5C) and the logo's two sprites into `spr_s1` (`.spr`). | 1 600 / 1 600 |
| `pf_colours` | `panel_frame` | The panel's colours this frame (`panel_colours`, src/panel_colours.asm): CRAM groups 4-6 colour 1: PF0 $1E, PF1 $8E (the panel's grey $06 for the player's while it blinks), PF2 $1E ($8E for the marked player 2). | |
| `pal_switch` | `main_frame` (C, V: `pal_toggle`) | pal_switch.asm, in the work page's room before the font: the palette `pal_sel` from `pal_tables` (the start's page) into `palette_lo` by the DMA (RAM to RAM, one burst of 256 words), then the CRAM entries set from it at the start (`.list`: the panel's, the tank's; the logo's rows, the objects' by `op_bankc`, the bank's by `bank_cols`). | once |
| `panel_draw` | after `apply` | Into the map (page 7 in window 1): the characters `panel_put` listed (`pf_dirty`, all 60 after a copy) by `panel_frame.char` (two entries a character, two rows of them for the first row); the scrolling line: when TEXT_LO moved on by one, its character 24 on; when it jumped, all 25 (`panel_frame.text`: character t at the ring's column t mod 32). | 200 / 200 |
| `pt_set` | `panel_init` | 128 tiles (a set's 64 characters, each its left and right halves) into the tiles' page from a tile row, the glyph's rows moved by C (none outside 0–7), its set dots in colour B. | once |

## sound.asm, sound_gs.asm, gs_load.asm and src/tsconf/gs/: the sound on a General Sound

The Next's `pokey_frame` (its samples, the pulses, the 17-bit counter) runs on the card's own
Z80 at 12 MHz; the main CPU sends POKEY's registers once a frame. The pure tones are the AYs' (`sound_ay.asm`), with a card or without.

| routine | called | what and how | A / B |
|---|---|---|---|
| `sound_driver` | `vbi` | The original's driver (as the Next's). | 840 / 1 000 |
| `snd_frame` | `main_frame`, after `apply` and `panel_draw` | `ay_frame` (the AYs' tones; a card makes its samples itself); on the Covox (`cv_on`) `cvx_frame`. | |
| `snd_out` | `apply` | With a card `gs_send`; else nothing. | |
| `ay_frame` | `snd_frame`, `cvx_frame` | `src/ay_tones.asm` ([../CODE.md](../CODE.md)): POKEY's channel 1 the second chip's A, 2 its B, 3 the first's B, 4 its C; out at once (`ay_done`: `ay_out`). | 600 / 800 |
| `ay_out` | `ay_frame` | `sound_ay.asm`: the 14 registers the four channels use, from `ay_regs`: the second chip's 0–3, 7–9, the first's 2–5, 7, 9, 10 (the first left selected). | 1 300 / 1 300 |
| `gs_send` | `snd_out` | Command `GS_FRAME` ($A5) to port $BB, then AUDF1–4 and AUDC1–4 to $B3, each once the card has read the one before (`gs_wait_c`: bit 0 of $BB clear; `gs_wait_d`: bit 7). A timeout (~0.2 s): the card is dropped (`gs_on` 0), no sound from then on. Most of its time is waiting for the card. | 2 400 / 2 400 |
| `gs_load` | `start` (INIT_PAGE) | Command $F0 (the firmware's status): no answer, no card; `GS_READY` ($5A) the program is there from a run before, go on with it. Else through the firmware: #12 page 2 at $8000, #18 the address, #19/#1B the program's bytes (`gs_prog`: `build/gs_pokey.bin` incbin'd), #13 a jump to `GS_ORG` ($8400), then wait for `GS_READY` (the program makes its tables first). `gs_on` = 1. | once |

The card's program, `src/tsconf/gs/gs_pokey.asm` (built separately into `build/gs_pokey.bin`; its POKEY part is `src/pokey_ring.asm`, which the main CPU runs too on the Covox):

| routine | what and how |
|---|---|
| `gs_start` | IM 2 (all vectors to `INT_AT` $4141, the handler copied there), the variables cleared, $6000–$63FF a byte's own value (a read at $6000 + 256 (n − 1) + v latches v into DAC n), all four volumes at 63; `poly_make`, `tables_make`, the ring quiet, `GS_READY` out. |
| `main` | Waits for a command: $F4 (`GS_RESET`) DI, IM 1, JP 0 (the firmware again); $F0 (`GS_STATE`) `GS_READY` back; any other the 8 data bytes into `pokey_audf`/`pokey_audc`, then `pokey_frame`. |
| `gs_int` | The card's INT, 37 500 a second: a DDA (`DDA_STEP` 108 of 256) takes a sample from the ring 15 820 times a second, latches it into all four DACs (`ld a,(hl)` from $6000, $6100, $6200, $6300 + level): 1 and 2 left, 3 and 4 right, each side the sum of its two. As the Covox's `line_int`: the DDA's fraction (`.f`) and the ring's place (`.p`, `SND_RP` = `gs_int.p` + 1) are its LDs' operands, only AF and HL; once in 256 samples (`.page`) the ring's next page and the lease (`LEASE_PAGES` past the last registers, then its `jr` turned off: silence). |
| `poly_make` | POKEY's 17-bit counter's bits into $C000–$FFFF (16K), from the recurrence q(k) = q(k−9) ^ q(k−11) ^ q(k−12) ^ q(k−17) and its seeds; the Next makes them the same way (`poly_make`). |
| `tables_make` | `snd_tables`, `snd_mod15/31`, `g4_tab` (as the Next's `sound_init7`). |
| `pokey_frame`, `snd_fill`, `snd_sum` | The Next's, without the AY and the zxnDMA, at 4 a volume step, not 8 (up to 60 × 4 = 240: at 8 four channels wrapped past 255 when explosions met, a hiss), the two DACs a side making it as loud; the pure tones always left out (the ZX's AYs play them). Also: the samples ahead of the INT's place (`SND_RP`) up to `SND_LEAD` (640, 2 frames), at most `SND_CAP`. With `SND_SKIP` (the Covox: 480) a frame that wants more (a late one) makes `SND_FRAME` (320), the last level before them; with `SND_DMA` (the Covox) the fills are the includer's `snd_dma_fill` (`fill_ring`), not waited for: `SND_WHILE` (the AYs' tones) runs meanwhile, then `dma_wait`; the samples an even number a frame; on the card both 0. |
| `src/sound_pulses.asm`, `src/sound_handlers.asm` | The Next's, through `pokey_ring.asm`: the 17-bit counter's pointer wraps to $C0 here (its 16K at $C000, `GSBUILD`), and no `mul`. |

Its memory: $4000 the vectors, $4141 the handler, $4200 on the variables, `snd_tables` at
$4300, `snd_mod15/31` at $4400/$4500, `g4_tab` ending at $4800, the stack below $6000; page 2
at $8000: the ring $8000–$83FF, the program from $8400; $C000 the 17-bit bits.

## sound_covox.asm: the sound on the Covox, with no card

The General Sound's work done by the main CPU when the start finds no card: `pokey_frame` (`src/pokey_ring.asm`) once a frame into a ring, played by the line INT.

| routine | called | what and how |
|---|---|---|
| `covox_init` | `start`, when `gs_load` found no card | Page 4 at $0000: `poly_make` (the 17-bit counter's 16K), `tables_make` (`snd_tables`, `snd_mod15/31`, `g4_tab` in page 5); the ring ($F800–$FBFF) and the channels quiet; `snd_w` and the INT's place at the ring's start; `cv_on` 1. |
| `div_make` | `covox_init` | `pk_channel`'s quotients D / P for every dividend 0–1919 (4 × `SND_SKIP` samples at most, less the first pulse's tick, 0–255) and period 6–255 (AUDF 5–254): page 48 + P / 8 (`DIV_PAGE`) through window 1, $4000 + (P & 7) × $800 + D the quotient's low byte (its bit 8: D's high byte not below P, worked out when read). Written by PUSH from the top down, the INTs off: each quotient's run of P bytes, two a push (~0.34 s at 14 MHz). | |
| `line_int` | the line INT (vector $FD), every line | The ring's sample to port $FB (`ld a,(nn)`: its operand `SND_RP`); a DDA (`DDA_STEP` 253 of 256) steps the place by its carry (`adc a,0`, no jump): the operand's low byte, the high one a time in 256, wrapped round the 1K ring by `and $FB`. ~145 ticks, 320 a frame. |
| `cvx_frame` | `snd_frame` (with `cv_on`) | At 3.5 MHz (`cpu_spd` 0) `ay_frame35`, the line INT off (INTMASK 1, `cv_live` 0) the first time; back from it `ay_leave35`, `cvx_start` first. Else page 4 at $0000, `pokey_frame` (the samples from `snd_w`, up to `SND_LEAD` (640) ahead of the INT; the tones left out), the Atari's page back. |
| `ay_frame35`, `ay_leave35` | `cvx_frame` | At 3.5 MHz the Pentagon's sound on the first AY (`src/ay_one.asm`, `src/sound_ay_noise.asm` in module `pn`: [../CODE.md](../CODE.md)): on the way in `ay_off`, the noise's period 31, `pn.ay_resend`; then `pn.ay_frame`. On the way out `ay_off`. |
| `cvx_start` | `restart`, `cvx_frame` | Right after a frame's INT: the ring, `snd_w`, `SND_RP` and the DDA from their start, `cv_live` 1, INTMASK 3 (the line INT too): the samples stand to the frames the same way however long the start took. | |
| `snd_dma_fill` | `pokey_frame` (its `fill_ring`, `SND_DMA`) | DE bytes of A from HL (even) in the ring by the DMA's fill (mode $04, its word `cv_word`): one burst, two over the ring's end (256 words at most: `SND_SKIP` keeps a frame under); waits for the DMA before, not after: `pokey_frame` makes the AYs' tones meanwhile (`SND_WHILE`) and then waits. Each frame's stretch zeroed: ~17 000 ticks a frame less than `snd_fill`'s loop (~49 a byte). |

`restart` sets INTMASK 1 (the frame INT); with `cv_on`, after the next frame INT (`wait_frame`), `cvx_start`; the vector table has `line_int` at $FD always. `read_input`'s CAPS + 3 goes round 14, 7 and 3.5 MHz on the Covox too: at 3.5 the line INT alone would take ~60% of the frame, so `cvx_frame` turns it off there and plays all the sound on the first AY instead. Memory: page 4 the 17-bit counter (at $0000 only during `pokey_frame`), page 5 the tables (`g4_tab` ending at $6200, `snd_tables`, `snd_mod15/31` after `rnd_tab`), page 6 the ring at $F800 with the stack above it (400 bytes at least, asserted). Checked by `make check`'s run without a card (`TSGS=0`).

## load_rom.asm (INIT_PAGE, SPG builds): the cartridge from the SD card

Wild Commander starts the .spg with no folder and no DOS, so the program reads the card
itself through the Z-controller (port $77 bit 1 its /CS, port $57 a byte each way). The
sector buffer is SPANS (free after the start).

| routine | what and how |
|---|---|
| `load_rom` | `sd_init`, the MBR's first partition (or the card itself without a partition table: `lr_bpb`), the FAT volume's numbers, `lr_search` from the root; the file's clusters read into $A000 (8192 bytes). Without it `lr_fail`: `lr_msg` (a message on a ZX screen in page 5, in the Atari's font and colours) until a key, then `load_rom` again. |
| `sd_init`, `sd_cmd`, `sd_read` | SPI mode (CMD0, CMD8, CMD55 + ACMD41, CMD58: SDHC block addresses, else CMD16 512 and byte addresses, `lr_hc`), a sector of 512 bytes. |
| `lr_bpb` | A boot sector: FAT16 or FAT32, sectors a cluster, FAT, root and data addresses. |
| `lr_search`, `lr_get`, `lr_advance`, `lr_rewind` | A folder's entries in turn (FAT16's fixed root or a cluster chain); the files first, then the folders, depth first, 8 deep (`lr_save`/`lr_restore` put the walk aside). |
| `lr_lfn`, `lr_name`, `lr_upper` | The long name from its LFN entries (13 characters each), compared with RIVER_RAID.ROM in any case; else the short name RIVER_~1.ROM. |
| `lr_next`, `lr_clus_lba` | The cluster chain from the FAT (16 or 32 bits); a cluster's first sector. |

## Includes and tools

- `palette_ts.inc`: Atari colour → CRAM word (5 bits a component, levels 0–24), the C++ port's PAL colours (`make palette`: `tools/mkpalette_ts`).
- `src/vars.inc`, `src/font.inc`, `src/random.inc`: shared.
- `src/poly.inc`: POKEY's 4- and 5-bit sequences (`src/next/tools/mkpoly`).
- `src/tsconf/tools/mkspg.py`: the SPG 1.0 file from two blocks: page 3 (`spg_page3.bin`, the INIT_PAGE's code) and page 4 (`spg_page4.bin`, its zeros at the end dropped: `unpack.asm` and $7C00–$FFFF of pages 5, 2, 6 packed by `lz_pack.lua`, the Next's); the header maps page 4 at $C000 and starts at `unpack` there, which maps page 4 at $0000 too, unpacks into windows 1–3 and jumps to `start`.
- `src/tsconf/tools/tscheck.cpp`: Xpeccy+'s TSConf core (and its General Sound) beside the C++ port, every frame. `TSGS=0`: no card, the Covox's samples from the ring in main RAM.

## Conventions worth knowing before changing code

- **The shared code**: a change to the game (logic, generator, display, collisions) goes into the C++ port first, then into `src/`, and both ports are checked; what only TS-Conf needs goes under `ifndef NEXTBUILD` there, or into `src/tsconf/`. A change to how TS-Conf shows it stays here.
- **Window 1** is WORK_PAGE except while `render_line`, `panel_draw` or the start map another page there; each puts WORK_PAGE back (the buffers live there).
- **The FM window** at $E000 is on all the time: writes to $E000–$E3FF go to CRAM and the SFILE (and to the RAM under them, which is how `apply` reads them back); never put anything else there.
- **The INT's list** is one (`ev_panel`): `apply` writes the scrolling line's X into it and arms it under DI; its INTs come after that, in the frame shown.
- **Registers taken at a line's end** (GYOFFS, T1XOFFS): set them in the INT of the line
  before; the INT comes at HSINT 208 (the right border), so there is time at 3.5–14 MHz.
- **The DMA** is shared by the picture's clearing (`clear_layer2_page`), the SFILE's copy
  (`sfile_put`, by the CPU while the DMA is busy) and a new line's fills (`render_line`, which
  waits for it).
- **The checks**: `make check` (3 000 frames; `FRAMES=`), and with a bot, `-stress`, TSBRIDGE, TSSPEED=1 (7 MHz) or 0 (3.5: `cpu_spd` too), TSGS=neo or 0, as in [README.md](README.md). After any change: the state, the bank colour by line, the General Sound's registers and the machine's picture of every frame pixel for pixel.
- **Measuring**: `TSHISTALL=file` (every instruction's time over the run, the start, the INTs
  and the wait included), then `python3 src/next/tools/prof.py build/test.sym file 60`; the work's
  average and maximum are in tscheck's last lines. `TSMSHOT=k` writes each machine frame from
  frame k (32 of them: a late frame's second too); `TSBORDER=1` turns T on; `TSSHOT=k` with
  `TSFULL=1` writes frames k.. with the border (the run's last picture shows only one colour on
  the border: it stops at `apply_done`). `TSTIME=N` prints the work of frames N−2..N+2.
  `TSVOL=1`: the frames' sums of POKEY's volumes and the card's highest level (it must stay at
  most 255). `TSHISTMIN=n` with `TSHISTALL`: only the frames with n ticks of work or more (the
  heavy ones; their number printed). `TSHISTN=file` (with `TSHISTALL`): how many times each
  instruction ran. `TSPAGES=1`: the writes to PAGE0–3 a frame and where from. `TSTRACE=n`: each instruction's tick and PC over frames n − 1 and n and the DMA's transfers then (`D start length ctrl src dst len num`), the frame's ends (`E`), to `TSTRACEOUT` (default /tmp/tstrace.txt): a frame's timeline, the DMA beside the CPU.
