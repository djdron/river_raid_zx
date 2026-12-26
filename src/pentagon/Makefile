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
#                 the disk with your ROM on it (Xpeccy+'s Pentagon ROMs and TR-DOS 5.04T; then
#                 on the Pentagon 1024 SL at 7 MHz: the turbo build's): needs
#                 your ROM at ../../rom/River_Raid.rom; FRAMES=... how many (the game's), 3000
#                 by default
# make tap        build/river_raid.tap: the same game on tape (-DTAPE: its loader
#                 alone the tape's; the beam's timing by the machine, found at the start), for
#                 the ZX Spectrum 128K (+2): the 128 menu's Tape Loader loads it, then it loads
#                 the cartridge from the tape itself: put River_Raid.rom after it as a CODE file
#                 (8192 bytes)
# make tap-rom    build/river_raid_rom.tap: the same with your ROM on it: yours only
#                 (tools/rom2tap.py River_Raid.rom river_raid.tap: the ROM added to a tape)
# make tap48      build/river_raid48.tap: the ZX Spectrum 48K's (work in progress: black and white,
#                 no sound): LOAD "", then the cartridge from the tape as make tap's (unpack.asm's
#                 48K part); make tap48-rom: with your ROM on it, yours only
# make check48    the 48K's run on Xpeccy+'s ZX Spectrum 48K, then its tape with your ROM played
#                 there
# make check128   check's run on Xpeccy+'s ZX Spectrum 128K (its contention), then the tape with
#                 your ROM played there (its 128K ROMs), then fast loaded at 7 MHz (the turbo
#                 build's)

SJASMPLUS ?= ../../deps/sjasmplus/sjasmplus
ROM ?= ../../rom/River_Raid.rom
FRAMES ?= 3000
SOURCES := $(wildcard ../*.asm ../*.inc ../*.lua *.asm *.inc)

Z128 := build/tape/build
Z128_ASM = $(SJASMPLUS) --nologo --msg=war -i. -i.. -DTAPE --outprefix=build/tape/
# the turbo build (cfg.inc: BUILD_TURBO; 7/14 MHz, two screens)
TURBO := build/turbo/build
TURBO_ASM = $(SJASMPLUS) --nologo --msg=war -i. -i.. -DBUILD_TURBO --outprefix=build/turbo/
TURBO_TAPE := build/turbo_tape/build
TURBO_TAPE_ASM = $(SJASMPLUS) --nologo --msg=war -i. -i.. -DTAPE -DBUILD_TURBO --outprefix=build/turbo_tape/

# the 48K build (cfg.inc: BUILD_48K; work in progress), its check's banks
Z48 := build/z48/build
Z48_TAPE := build/z48_tape/build
Z48_TAPE_ASM = $(SJASMPLUS) --nologo --msg=war -i. -i.. -DBUILD_48K -DTAPE --outprefix=build/z48_tape/
Z48_ASM = $(SJASMPLUS) --nologo --msg=war -i. -i.. -DBUILD_48K -DTEST --outprefix=build/z48/

all: build/river_raid.scl tap tap48

z48: $(SOURCES)
	@mkdir -p $(Z48)
	$(Z48_ASM) --sym=$(Z48)/test.sym river_raid.asm
.PHONY: z48

build/pn_packed.bin: $(SOURCES)
	@mkdir -p build
	$(SJASMPLUS) --nologo --msg=war -i. -i.. --sym=build/game.sym river_raid.asm

build/river_raid.scl: build/pn_packed.bin $(TURBO)/pn_packed.bin tools/mktrd.py tools/pndetect.py
	python3 tools/mktrd.py build $(TURBO) $@

trd-rom: build/pn_packed.bin $(TURBO)/pn_packed.bin tools/mktrd.py tools/pndetect.py $(ROM)
	python3 tools/mktrd.py build $(TURBO) build/river_raid_rom.trd $(ROM)

$(TURBO)/pn_packed.bin: $(SOURCES)
	@mkdir -p $(TURBO)
	$(TURBO_ASM) --sym=$(TURBO)/game.sym river_raid.asm

$(Z128)/pn_packed.bin: $(SOURCES)
	@mkdir -p $(Z128)
	$(Z128_ASM) --sym=$(Z128)/game.sym river_raid.asm

tap: $(Z128)/pn_packed.bin $(TURBO_TAPE)/pn_packed.bin tools/mktap.py tools/pndetect.py
	python3 tools/mktap.py $(Z128) $(TURBO_TAPE) build/river_raid.tap

tap48: $(Z48_TAPE)/pn_packed.bin tools/mktap.py
	python3 tools/mktap.py $(Z48_TAPE) build/river_raid48.tap

tap48-rom: $(Z48_TAPE)/pn_packed.bin tools/mktap.py $(ROM)
	python3 tools/mktap.py $(Z48_TAPE) build/river_raid48_rom.tap $(ROM)

$(Z48_TAPE)/pn_packed.bin: $(SOURCES)
	@mkdir -p $(Z48_TAPE)
	$(Z48_TAPE_ASM) --sym=$(Z48_TAPE)/game.sym river_raid.asm

tap-rom: $(Z128)/pn_packed.bin $(TURBO_TAPE)/pn_packed.bin tools/mktap.py tools/pndetect.py $(ROM)
	python3 tools/mktap.py $(Z128) $(TURBO_TAPE) build/river_raid_rom.tap $(ROM)

$(TURBO_TAPE)/pn_packed.bin: $(SOURCES)
	@mkdir -p $(TURBO_TAPE)
	$(TURBO_TAPE_ASM) --sym=$(TURBO_TAPE)/game.sym river_raid.asm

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
	PNMACHINE=P1024 PNTURBO=2 build/tools/pncheck -trd build/river_raid_rom.trd $(TURBO) 1000 build/check_trd_turbo.ppm

check128: build/pn_page2.bin build/tools/pncheck tap-rom
	PNMACHINE=ZX128 build/tools/pncheck $(ROM) build $(FRAMES) build/check128.ppm
	build/tools/pncheck -tap build/river_raid_rom.tap $(Z128) 16000 build/check_tap.ppm
	PNTAPEFLASH=1 PNTURBO=2 build/tools/pncheck -tap build/river_raid_rom.tap $(TURBO_TAPE) 1500 build/check_tap_turbo.ppm

# check48's pictures: each picture's river (its sprites too), row by row as seen (each dot's
# colour), against the same frame's of the 128K (build/pictures128_*.txt: written first, on
# the same runs); a picture unlike its: build/picdiff48_<frame>.ppm. check-turbo's the same,
# the turbo's against the 128K's
PICS128_START := build/pictures128_start.txt
PICS128_BRIDGE := build/pictures128_bridge.txt
PIC_BRIDGE := PNBRIDGE=2 PNGHOST=1

$(PICS128_START): build/pn_page2.bin build/tools/pncheck
	PNMACHINE=ZX128 PNPICROWS=$@ build/tools/pncheck $(ROM) build $(FRAMES) build/pictures128_start.ppm

$(PICS128_BRIDGE): build/pn_page2.bin build/tools/pncheck
	$(PIC_BRIDGE) PNMACHINE=ZX128 PNPICROWS=$@ build/tools/pncheck $(ROM) build 1500 build/pictures128_bridge.ppm -bot 3

check48: z48 build/tools/pncheck tap48-rom $(PICS128_START) $(PICS128_BRIDGE)
	PNMACHINE=ZX48 PNPICCMP=$(PICS128_START) PNPICDIFF=build/picdiff48_ build/tools/pncheck $(ROM) $(Z48) $(FRAMES) build/check48.ppm
	$(PIC_BRIDGE) PNMACHINE=ZX48 PNPICCMP=$(PICS128_BRIDGE) PNPICDIFF=build/picdiff48_ build/tools/pncheck $(ROM) $(Z48) 1500 build/check48_bridge.ppm -bot 3
	PNMACHINE=ZX48 build/tools/pncheck -tap build/river_raid48_rom.tap $(Z48_TAPE) 9000 build/check_tap48.ppm

# make turbo: the turbo build (on make's disk too: RIVERRAT, loaded at 7 MHz or more) and its
# check's banks;
# make check-turbo: its run on Xpeccy+'s Pentagon 1024 SL and Scorpion ZS 256 Turbo+ at 7 MHz
turbo: $(TURBO)/pn_page2.bin $(TURBO)/pn_packed.bin

$(TURBO)/pn_page2.bin: $(SOURCES)
	@mkdir -p $(TURBO)
	$(TURBO_ASM) -DTEST --sym=$(TURBO)/test.sym river_raid.asm

check-turbo: $(TURBO)/pn_page2.bin build/tools/pncheck $(PICS128_START) $(PICS128_BRIDGE)
	PNMACHINE=P1024 PNTURBO=2 PNPICCMP=$(PICS128_START) PNPICDIFF=build/turbo/picdiff_ build/tools/pncheck $(ROM) $(TURBO) $(FRAMES) build/turbo/check_p1024.ppm
	$(PIC_BRIDGE) PNMACHINE=P1024 PNTURBO=2 PNPICCMP=$(PICS128_BRIDGE) PNPICDIFF=build/turbo/picdiff_ build/tools/pncheck $(ROM) $(TURBO) 1500 build/turbo/check_p1024_bridge.ppm -bot 3
	PNMACHINE=SCORPTP PNTURBO=2 build/tools/pncheck $(ROM) $(TURBO) $(FRAMES) build/turbo/check_scorp.ppm

clean:
	rm -rf build

.PHONY: all trd-rom check tap tap-rom tap48 tap48-rom check48 check128 turbo check-turbo clean
