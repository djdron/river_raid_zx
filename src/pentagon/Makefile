# River Raid for the Pentagon 128, its own build. The code shared with the Next and TS-Conf in
# ../, the Pentagon's here. Uses the repository's deps/ (make deps at the top: sjasmplus, the
# C++ port, Xpeccy+).
#
# make            build/river_raid.scl: the game on a TR-DOS disk (RUN "RIVERRAI"); it finds
#                 the cartridge on drive A or B itself (RIVERRAI.D, 8192 bytes); and make tap's
# make trd-rom    build/river_raid_rom.trd: the same with your ROM on it (RIVERRAI.D): yours
#                 only, keep it to yourself (tools/rom2trd.py River_Raid.rom disk.trd | disk.scl:
#                 the ROM added to a disk)
# make check      runs it on Xpeccy+'s Pentagon and compares it with the C++ port, then boots
#                 the disk with your ROM on it (Xpeccy+'s Pentagon ROMs and TR-DOS 5.04T): needs
#                 your ROM at ../../rom/River_Raid.rom; FRAMES=... how many (the game's), 3000
#                 by default
# make tap        build/zx128/river_raid_128.tap: the ZX Spectrum 128K's (+2's) build (-DZX128: the
#                 beam's timing the 128K's, the lines' code in a bank not slowed by the screen):
#                 the 128 menu's Tape Loader loads it, then it loads the cartridge from the tape
#                 itself: put River_Raid.rom after it as a CODE file (8192 bytes)
# make tap-rom    build/zx128/river_raid_128_rom.tap: the same with your ROM on it: yours only
#                 (tools/rom2tap.py River_Raid.rom river_raid_128.tap: the ROM added to a tape)
# make check128   the check on Xpeccy+'s ZX Spectrum 128K (its contention), then the tape with
#                 your ROM played there (its 128K ROMs)

SJASMPLUS ?= ../../deps/sjasmplus/sjasmplus
ROM ?= ../../rom/River_Raid.rom
FRAMES ?= 3000
SOURCES := $(wildcard ../*.asm ../*.inc ../*.lua *.asm *.inc)

Z128 := build/zx128/build
Z128_ASM = $(SJASMPLUS) --nologo --msg=war -i. -i.. -DZX128 --outprefix=build/zx128/

all: build/river_raid.scl tap

build/pn_packed.bin: $(SOURCES)
	@mkdir -p build
	$(SJASMPLUS) --nologo --msg=war -i. -i.. --sym=build/game.sym river_raid.asm

build/river_raid.scl: build/pn_packed.bin tools/mktrd.py
	python3 tools/mktrd.py build $@

trd-rom: build/pn_packed.bin tools/mktrd.py $(ROM)
	python3 tools/mktrd.py build build/river_raid_rom.trd $(ROM)

$(Z128)/pn_packed.bin: $(SOURCES)
	@mkdir -p $(Z128)
	$(Z128_ASM) --sym=$(Z128)/game.sym river_raid.asm

$(Z128)/pn_page2.bin: $(SOURCES)
	@mkdir -p $(Z128)
	$(Z128_ASM) -DTEST --sym=$(Z128)/test.sym river_raid.asm

tap: $(Z128)/pn_packed.bin tools/mktap.py
	python3 tools/mktap.py $(Z128) build/zx128/river_raid_128.tap

tap-rom: $(Z128)/pn_packed.bin tools/mktap.py $(ROM)
	python3 tools/mktap.py $(Z128) build/zx128/river_raid_128_rom.tap $(ROM)

# the check's build: the program's banks (the check puts the cartridge in and starts it)
build/pn_page2.bin: $(SOURCES)
	@mkdir -p build
	$(SJASMPLUS) --nologo --msg=war -i. -i.. -DTEST --sym=build/test.sym river_raid.asm

# (the C++ port's sources too: the checks compare with it)
build/tools/pncheck: tools/*.cpp tools/CMakeLists.txt ../tsconf/tools/*.h \
		$(wildcard ../../deps/river_raid/port/src/*.cpp ../../deps/river_raid/port/src/*.h)
	cmake -S tools -B build/tools -DCMAKE_BUILD_TYPE=Release
	cmake --build build/tools -j8

check: build/pn_page2.bin build/tools/pncheck trd-rom
	build/tools/pncheck $(ROM) build $(FRAMES) build/check.ppm
	build/tools/pncheck -trd build/river_raid_rom.trd build 1000 build/check_trd.ppm

check128: $(Z128)/pn_page2.bin build/tools/pncheck tap-rom
	PNMACHINE=ZX128 build/tools/pncheck $(ROM) $(Z128) $(FRAMES) build/zx128/check.ppm
	build/tools/pncheck -tap build/zx128/river_raid_128_rom.tap $(Z128) 9000 build/zx128/check_tap.ppm

clean:
	rm -rf build

.PHONY: all trd-rom check tap tap-rom check128 clean
