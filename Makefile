# River Raid for the ZX Spectrum Next, TS-Conf and the Pentagon 128. The code they share is in
# src/, each one's own (with its Makefile, tools and build/) in src/next/, src/tsconf/ and
# src/pentagon/.
#
# make            all three: src/next/build/river_raid.nex, src/tsconf/build/river_raid.spg,
#                 src/pentagon/build/river_raid.scl (no cartridge on it), and the ZX Spectrum
#                 128K's src/pentagon/build/zx128/river_raid_128.tap (none on it either)
# make check      their checks (needs your ROM at rom/River_Raid.rom)
# make deps       fetches and builds sjasmplus, the C++ port and Xpeccy+ into deps/

all:
	$(MAKE) -C src/next
	$(MAKE) -C src/tsconf
	$(MAKE) -C src/pentagon

check:
	$(MAKE) -C src/next check
	$(MAKE) -C src/tsconf check
	$(MAKE) -C src/pentagon check check128

deps:
	sh tools/get_deps.sh

clean:
	$(MAKE) -C src/next clean
	$(MAKE) -C src/tsconf clean
	$(MAKE) -C src/pentagon clean

.PHONY: all check deps clean
