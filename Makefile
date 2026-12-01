# River Raid for the ZX Spectrum Next and TS-Conf. The code both share is in src/, each one's own
# (with its Makefile, tools and build/) in src/next/ and src/tsconf/.
#
# make            both: src/next/build/river_raid.nex, src/tsconf/build/river_raid_gs.spg and
#                 river_raid_covox.spg
# make check      both checks (needs your ROM at rom/River_Raid.rom)
# make deps       fetches and builds sjasmplus, the C++ port and Xpeccy+ into deps/

all:
	$(MAKE) -C src/next
	$(MAKE) -C src/tsconf

check:
	$(MAKE) -C src/next check
	$(MAKE) -C src/tsconf check

deps:
	sh tools/get_deps.sh

clean:
	$(MAKE) -C src/next clean
	$(MAKE) -C src/tsconf clean

.PHONY: all check deps clean
