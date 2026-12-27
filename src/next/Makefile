# The ZX Spectrum Next's build (the code shared with TS-Conf in ../, the Next's own here).
#
# make            build/river_raid.nex (needs ../../deps/: make deps at the top)
# make check      runs the program on Xpeccy+'s Next core and compares it with the C++ port
#                 (needs your ROM at ../../rom/River_Raid.rom; FRAMES=... how many, 3000 by default)
# make profile    where the time of one frame goes on the Next (FRAMES=... which one)
# make palette    writes palette.inc, ../random.inc, ../font.inc, ../poly.inc again (the C++ port's palette
#                 model, POKEY's counter)

SJASMPLUS ?= ../../deps/sjasmplus/sjasmplus
ROM ?= ../../rom/River_Raid.rom
FRAMES ?= 3000
SOURCES := $(wildcard ../*.asm ../*.inc ../*.lua *.asm *.inc)

all: build/river_raid.nex

build/river_raid.nex: $(SOURCES)
	@mkdir -p build
	$(SJASMPLUS) --nologo --msg=war -i. -i.. river_raid.asm

build/test_page4.bin: $(SOURCES)
	@mkdir -p build
	$(SJASMPLUS) --nologo --msg=war -i. -i.. -DTEST --sym=build/test.sym river_raid.asm

# (the C++ port's sources too: the checks compare with it)
build/tools/nxcheck build/tools/mkpalette build/tools/mkrandom build/tools/mkfont build/tools/mkpoly: tools/*.cpp tools/*.h tools/CMakeLists.txt \
		$(wildcard ../../deps/river_raid/port/src/*.cpp ../../deps/river_raid/port/src/*.h)
	cmake -S tools -B build/tools -DCMAKE_BUILD_TYPE=Release
	cmake --build build/tools

check: build/test_page4.bin build/river_raid.nex build/tools/nxcheck
	build/tools/nxcheck -nex build/river_raid.nex build/nex_pages.bin
	build/tools/nxcheck $(ROM) build $(FRAMES) build/check_frame.ppm -pal
	build/tools/nxcheck $(ROM) build $(FRAMES) build/check_frame_ntsc.ppm -ntsc

# against the original cartridge (rr_oracle, from the C++ port's repository; builds it)
check-original: build/test_page4.bin build/tools/nxcheck
	sh tools/check_original.sh $(ROM)

# where a frame's time goes (the frame after FRAMES), per routine
profile: build/test_page4.bin build/tools/nxcheck
	NXHIST=build/profile.txt build/tools/nxcheck $(ROM) build $(FRAMES) > /dev/null
	python3 tools/prof.py build/test.sym build/profile.txt

palette: build/tools/mkpalette build/tools/mkrandom build/tools/mkfont build/tools/mkpoly
	build/tools/mkpalette palette.inc palettes.inc
	build/tools/mkrandom ../random.inc
	build/tools/mkfont ../font.inc
	build/tools/mkpoly ../poly.inc

clean:
	rm -rf build

.PHONY: all check profile palette clean
