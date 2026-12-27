// Writes src/palette.inc: Atari colour code -> the Next's colour as nextreg $41 takes it; and
// palettes.inc: the four the C++ port's C and V give (pal_sel: bit 0 NTSC's colours, bit 1
// atari800's model), 256 each, the first palette.inc's.
//
// usage: mkpalette <out.inc> [palettes.inc]
#include <cstdio>

#include "next_palette.h"

int main(int argc, char **argv) {
	if (argc < 2) {
		std::fprintf(stderr, "usage: %s <out.inc>\n", argv[0]);
		return 2;
	}
	FILE *f = std::fopen(argv[1], "w");
	if (!f) {
		std::fprintf(stderr, "cannot write %s\n", argv[1]);
		return 1;
	}
	std::fprintf(f, "; Atari colour code (hue << 4 | luminance) -> the Next's colour as nextreg $41 takes it\n"
		"; (RRRGGGBB): PAL colours of the C++ port's Altirra model. Made by tools/mkpalette.\n");
	for (int code = 0; code < 256; code += 8) {
		std::fprintf(f, "\tdb ");
		for (int i = 0; i < 8; i++) std::fprintf(f, "$%02X%s", rrzx::nextColour8(uint8_t(code + i)), i < 7 ? "," : "");
		std::fprintf(f, "\t; $%02X\n", code);
	}
	std::fclose(f);
	if (argc >= 3) {
		FILE *g = std::fopen(argv[2], "w");
		if (!g) {
			std::fprintf(stderr, "cannot write %s\n", argv[2]);
			return 1;
		}
		std::fprintf(g, "; The four palettes (as palette.inc), pal_sel's: bit 0 NTSC's colours, bit 1 the\n"
			"; atari800 model (the C++ port's C, V). Made by tools/mkpalette.\n");
		for (int k = 0; k < 4; k++)
			for (int code = 0; code < 256; code += 8) {
				std::fprintf(g, "\tdb ");
				for (int i = 0; i < 8; i++)
					std::fprintf(g, "$%02X%s", rrzx::nextColour8(uint8_t(code + i), !(k & 1), k & 2 ? rr::PaletteModel::Atari800 : rr::PaletteModel::Altirra), i < 7 ? "," : "");
				std::fprintf(g, "\t; %d: $%02X\n", k, code);
			}
		std::fclose(g);
	}
	return 0;
}
