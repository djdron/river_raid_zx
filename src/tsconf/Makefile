# River Raid for TS-Conf (ZX Evolution / Pentevo), its own build, apart from the Next's.
# The code shared with the Next in ../, TS-Conf's own here. Uses the repository's deps/
# (../../deps: make deps at the top: sjasmplus, the C++ port, Xpeccy+).
#
# make            build/river_raid.spg: the game for Wild Commander; it reads River_Raid.rom
#                 from the SD card itself (anywhere on it); its sound on a General Sound, else
#                 on the Covox
# make sna        build/river_raid.sna: a 128K snapshot with your ROM in (../../rom/River_Raid.rom)
# make check      runs it on Xpeccy+'s TSConf core and compares it with the C++ port, with a
#                 General Sound and without one (the Covox): needs your ROM at
#                 ../../rom/River_Raid.rom; FRAMES=... how many, 3000 by default
# make palette    writes palette_ts.inc again (the C++ port's palette model)

SJASMPLUS ?= ../../deps/sjasmplus/sjasmplus
ROM ?= ../../rom/River_Raid.rom
FRAMES ?= 3000
SOURCES := $(wildcard ../*.asm ../*.inc ../*.lua *.asm *.inc) build/gs_pokey.bin
GS_SOURCES := $(wildcard gs/*.asm gs/*.inc ../*.asm ../*.inc)

all: build/river_raid.spg

build/river_raid.spg: $(SOURCES) tools/mkspg.py
	@mkdir -p build
	$(SJASMPLUS) --nologo --msg=war -i. -i.. -ibuild -DSPG --sym=build/spg.sym river_raid.asm
	python3 tools/mkspg.py build $@

sna: build/river_raid.sna

build/river_raid.sna: $(SOURCES) $(ROM)
	@mkdir -p build
	$(SJASMPLUS) --nologo --msg=war -i. -i.. -ibuild -DROM_FILE='"$(ROM)"' river_raid.asm

# the General Sound's program (gs/: the card's Z80; the start puts it in the card)
build/gs_pokey.bin: $(GS_SOURCES)
	@mkdir -p build
	$(SJASMPLUS) --nologo --msg=war -igs -i.. $(GSFLAGS) --sym=build/gs.sym gs/gs_pokey.asm

# the check's build: the program's pages (the check puts the cartridge in and starts it)
build/ts_page2.bin: $(SOURCES)
	@mkdir -p build
	$(SJASMPLUS) --nologo --msg=war -i. -i.. -ibuild -DTEST --sym=build/test.sym river_raid.asm

# (the C++ port's sources too: the checks compare with it)
build/tools/tscheck build/tools/mkpalette_ts: tools/*.cpp tools/*.h tools/CMakeLists.txt \
		$(wildcard ../../deps/river_raid/port/src/*.cpp ../../deps/river_raid/port/src/*.h)
	cmake -S tools -B build/tools -DCMAKE_BUILD_TYPE=Release
	cmake --build build/tools -j8

check: build/ts_page2.bin build/river_raid.spg build/tools/tscheck
	TSPAGES=build/spg_pages.bin build/tools/tscheck -spg build/river_raid.spg 1 build/check_spg.ppm
	build/tools/tscheck $(ROM) build $(FRAMES) build/check_frame.ppm
	TSGS=0 build/tools/tscheck $(ROM) build $(FRAMES) build/check_covox_frame.ppm

palette: build/tools/mkpalette_ts
	build/tools/mkpalette_ts palette_ts.inc palettes_ts.inc

clean:
	rm -rf build

.PHONY: all sna check palette clean
