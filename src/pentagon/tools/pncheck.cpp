#include <fstream>
// pncheck: runs the Pentagon port (the test build) on Xpeccy+'s Pentagon, with no window, and
// compares it with the C++ port (rr::Game::frame, the attract mode, the same POKEY counter)
// after each of the game's frames: the river generator's state (RiverGen::diffWithRam), the
// game's state (the fields of game_ram.cpp), the panel's characters. And the time: the game's
// frames waiting for their turn (one a frame INT: none should wait long), how many of the
// machine's frames each cycle took (a picture each), the work (the ticks not halted) a frame on average; the
// last picture written as a PPM.
//
// usage: pncheck <River_Raid.rom> <build dir> <frames> [picture.ppm] [-seed N] [-start N | -bot N | -stress]
//   frames: the game's (one a frame INT); -start N: START pressed in frame N; -bot N: tscheck's
//   made-up player plays (its choices from N), -stress: at full speed, always firing (the bot
//   of seed 1 if no -bot)
//   PNBRIDGE=n: every game starts at bridge n; PNGHOST=1: the plane cannot crash, the fuel
//   stays full; NXGAME=n (the made-up player's): game n, started at once; PNPROF=file: the
//   ticks spent at each address (each bank's $C000- apart, as PNSLOW's); PNSLOW=file: the
//   same for the cycles (a picture each) of 2 frames and those longer (tools/slow.py: by
//   function, a cycle's average; each bank's $C000- apart); PNOVER=file: each cycle longer
//   than 2 frames, its ticks at each address (tools/over.py: by function; its picture line: the
//   frame, the frames, its sprites by kind, 16 counts, then their rows, 16, then the new
//   river lines made in its cycle: tools/kinds.py;
//   PNOVLO, PNOVHI: the pictures from PNOVLO to PNOVHI as well, numbered by their count;
//   PNPHASE=1: by the cycle's part too, a third number); PNLONG=n: for PNSLOW, PNOVER the cycles
//   longer than n frames, not 2 (1: the turbo's late ones); PNFRAMES, PNHEAVY, PNFRAMEPROF: each
//   INT's frame's work (below; PNCOUNT=name@bank,...: its calls of each too); PNFREE=a-b,c-d
//   (hex): those bytes noise at frame 30, at the end the runs still so (never written); PNSTART=1:
//   the 48K's first river row's start after the INT, by 1000s; PNSPRB=1, PNSND=1, PNSKIP=1: a line a picture (SPR, SND, SKIP)
//   on what leaving work out could save at best: spr_draw's bytes over empty ones, the AY's
//   registers when POKEY's are as before, the lines' words on the screen already (each one's
//   comment says its columns); PNLINES=file: each river line
//   made (its 30 bytes, from its code: two builds' to compare); PNALL=1: all of a
//   frame's differences; PNWAV=file: the AY's tones (its registers after each of the game's
//   frames, as square waves), PNWAVCPP=file: the C++ port's pure tones (POKEY's channels
//   playing one; the rest left out), 16-bit WAVs at 44 100 a second to listen to
//        pncheck -trd <disk.trd | disk.scl> <build dir> <frames> <picture.ppm>: the disk booted on a Pentagon
//                with its ROMs (Xpeccy+'s: 128p-0, 128p-1, gluk661, trdos504t), reset into
//                as Xpeccy+'s F3 opens it: its boot.$B added, reset into 48 BASIC, RANDOMIZE USR
//                15619: REM: RUN typed (its autostart), its fast disk access on: so many of the
//                machine's frames, then where
//                the program is (PNTRDB=disk: drive B's, blank: one not formatted; PNTRDKEY=n: Space pressed at frame n;
//                PNTRDLOG=1: where it is every 25 frames)
//        pncheck -tap <game.tap> <build dir> <frames> <picture.ppm>: the 128K's tape (make tap-rom); PNTAPEFLASH=1: its blocks read at once (an emulator's fast loading: LD-BYTES at $0556 answered), PNTURBO on from the start
//                played on the ZX Spectrum 128K (its ROMs, the 128 menu's Tape Loader); the
//                other modes with PNMACHINE=ZX128: on the 128K (its frame, its contention)
#include <filesystem>
#include <algorithm>
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <string>
#include <tuple>
#include <vector>
#include <map>
#include <algorithm>

#include "spectrum.h"
#include "cpu/Z80/z80.h"
#include "sound/ayym.h"
#include "filetypes/filetypes.h"

#include "game.h"
#include "pokey_sound.h"
#include "pokey_counter.h"
#include "pokey_random.h"
#include "palette.h"

namespace {

constexpr int kCodeBank = 2, kGameBank = 0;
// PNMACHINE=ZX128: the Sinclair 128K's core (its frame 70 908 ticks; the memory at $4000 and
// banks 1, 3, 5, 7 contended) for the Pentagon's
const bool kZx128 = std::getenv("PNMACHINE") && !std::strcmp(std::getenv("PNMACHINE"), "ZX128");
// PNMACHINE=ZX48: the Sinclair 48K's core (its frame 69 888 ticks; $4000-$7FFF contended, no paging:
// $4000 bank 5, $8000 bank 2, $C000 bank 0 for good, as Xpeccy+'s ZX48 maps them)
const bool kZx48 = std::getenv("PNMACHINE") && !std::strcmp(std::getenv("PNMACHINE"), "ZX48");
// PNTURBO=2: the processor twice as fast (the Pentagon 1024's 7 MHz turbo), the frame the same
int kTurbo = std::getenv("PNTURBO") ? std::atoi(std::getenv("PNTURBO")) : 1;
// PNMACHINE=ATMTP: the ATM Turbo 2+'s timing (v7.10's schematic) on the Pentagon's core: its frame
// 312 lines of 224 ticks, its turbo's waits (atmCont); PNATMWAIT=bv: b extra waits each RAM access
// besides the RAS grid's (0 or 1: the gates' delays), v=1 the video's cycle one in four on the screen
const bool kAtm = std::getenv("PNMACHINE") && !std::strcmp(std::getenv("PNMACHINE"), "ATMTP");
long kFrameTicks = (kZx128 ? 70908 : kZx48 ? 69888 : kAtm ? 69888 : (std::getenv("PNMACHINE") && !std::strcmp(std::getenv("PNMACHINE"), "SCORPTP")) ? 70784 : 71680) * kTurbo;   // the machine's frame, in the processor's ticks
// PNMACHINE=P1024: Xpeccy+'s Pentagon 1024 SL core (its turbo: PNTURBO=2 as the board's, port $EFF7);
// PNMACHINE=SCORPTP: its Scorpion ZS 256 Turbo+ (the frame 316 lines: kFrameTicks 70784)
static const char *machineCore() {
	const char *m = std::getenv("PNMACHINE");
	if (kZx128) return "ZX128";
	if (kZx48) return "ZX48";
	if (m && !std::strcmp(m, "P1024")) return "Pentagon1024SL";
	if (m && !std::strcmp(m, "SCORPTP")) return "ScorpionTP";   // the Scorpion ZS 256 Turbo+: 316 lines
	return "Pentagon";
}
const char *const kCore = machineCore();
// The Scorpion ZS 256 Turbo+ as Xpeccy+'s (res/machines/scorptp.conf): its ULA.ScorpionTP layout
// (res/layouts.conf: 316 lines), not the Pentagon's that the core starts with
void setScorpTP(Computer *comp) {
	if (std::strcmp(kCore, "ScorpionTP")) return;
	vLayout lay = {};
	lay.full.x = 448; lay.full.y = 316; lay.bord.x = 56; lay.bord.y = 64; lay.blank.x = 80; lay.blank.y = 16;
	lay.intSize = 64; lay.intpos.y = 16; lay.intpos.x = 128; lay.scr.x = 256; lay.scr.y = 192;
	comp_set_layout(comp, &lay);
}
// The ATM Turbo 2+ (v7.10): its memory 16 bits wide (two rows of 565RU7, WE0/WE1), a RAS cycle every
// 4 ticks of 14 MHz (D15 from F1): 2 dots. In turbo a RAM access (RAMCS, not the refresh: D69) holds
// WAIT till a cycle is the processor's (WRES = R | DIS: D98, D68); the ROM does not wait. Which
// cycles the video keeps and the gates' delays are not read from the schematic: PNATMWAIT
long long atmWaits = 0, atmAccesses = 0;
int atmBase = 0, atmVideo = 1; bool atmNone = false;   // (PNATMWAIT=n: no waits, the frame only)
void atmCont(Computer *comp, int mreq) {
	if (!mreq || comp->hwMul < 2 || atmNone) return;
	if (mem_get_page(comp->mem, comp->cpu->adr)->type != MEM_RAM) return;
	Video *vid = comp->vid;
	vid_unlazy(vid);
	const int d = vid->ray.x - vid->bord.x + 1;   // (WAIT sampled in T2)
	int w = d & 1;   // to the grid (a cycle: 2 dots)
	if (atmVideo && !(vid->hbrd || vid->vbrd) && ((d + w) & 7) == 0) w += 2;   // the video's cycle: the next
	w += atmBase;   // (the gates' delays: a wait more)
	comp->cpu->t += w;
	atmWaits += w; atmAccesses++;
}
HardWare atmHw;
void setAtm(Computer *comp) {
	if (!kAtm) return;
	if (const char *w = std::getenv("PNATMWAIT")) { atmBase = w[0] - '0'; atmVideo = w[0] && w[1] == '1'; atmNone = w[0] == 'n'; }
	vLayout lay = {};
	lay.full.x = 448; lay.full.y = 312; lay.bord.x = 64; lay.bord.y = 56; lay.blank.x = 64; lay.blank.y = 16;
	lay.intSize = 64; lay.intpos.y = 8; lay.intpos.x = 32; lay.scr.x = 256; lay.scr.y = 192;
	comp_set_layout(comp, &lay);
	atmHw = *comp->hw;
	atmHw.cont = atmCont;
	comp->hw = &atmHw;
	comp_set_cont(comp, comp->flgCNTM);
}
// The 128K's as Xpeccy+'s "ZX Spectrum 128K" (res/machines/zx128.conf): the ULA.128 layout
// (res/layouts.conf), the memory and ports contended, its pattern, the early timing
void setZx128(Computer *comp, bool on = kZx128) {
	if (!on) return;
	vLayout lay = {};
	lay.full.x = 456; lay.full.y = 311; lay.bord.x = 48; lay.bord.y = 48; lay.blank.x = 104; lay.blank.y = 23;
	lay.intSize = 72; lay.intpos.y = 8; lay.intpos.x = 148; lay.scr.x = 256; lay.scr.y = 192;
	comp_set_layout(comp, &lay);
	comp->flgCNTI = 1;
	comp_set_cont(comp, 1);
	comp_set_cont_pattern(comp, 1);
	comp->vid->ula->early = 1;
	comp_set_snow(comp, 1);   // (its snow: the refresh's reads while I is a slowed page's)
	compSetBaseFrq(comp, 3.5469);
}
// The 48K's as Xpeccy+'s "ZX Spectrum 48K" (res/machines/zx48.conf): the ULA.48 layout, $4000-$7FFF
// and the ULA's ports contended, its pattern, the early timing, its snow
void setZx48(Computer *comp) {
	if (!kZx48) return;
	vLayout lay = {};
	lay.full.x = 448; lay.full.y = 312; lay.bord.x = 64; lay.bord.y = 56; lay.blank.x = 64; lay.blank.y = 16;
	lay.intSize = 64; lay.intpos.y = 8; lay.intpos.x = 120; lay.scr.x = 256; lay.scr.y = 192;
	comp_set_layout(comp, &lay);
	comp->flgCNTI = 1;
	comp_set_cont(comp, 1);
	comp_set_cont_pattern(comp, 1);
	comp->vid->ula->early = 1;
	comp_set_snow(comp, 1);
	compSetBaseFrq(comp, 3.5);
}


uint8_t *at(Computer *comp, uint16_t addr) {
	const MemPage &pg = comp->mem->map[addr >> 8];
	return comp->mem->ramData + ((size_t(pg.num) << 8) & (MEM_4M - 1)) + (addr & 0xFF);
}
uint8_t readZ80(Computer *comp, uint16_t addr) { return *at(comp, addr); }

bool readFile(const std::string &path, std::vector<uint8_t> &data) {
	FILE *f = std::fopen(path.c_str(), "rb");
	if (!f) return false;
	std::fseek(f, 0, SEEK_END);
	data.resize(size_t(std::ftell(f)));
	std::fseek(f, 0, SEEK_SET);
	const bool ok = std::fread(data.data(), 1, data.size(), f) == data.size();
	std::fclose(f);
	return ok;
}

const char *symFile = "/test.sym";
uint16_t symbol(const std::string &dir, const char *name) {
	FILE *f = std::fopen((dir + symFile).c_str(), "r");
	if (!f) return 0;
	char line[256];
	uint16_t a = 0;
	const size_t n = std::strlen(name);
	while (std::fgets(line, sizeof line, f))
		if (!std::strncmp(line, name, n) && line[n] == ':') {
			const char *x = std::strstr(line, "0x");
			if (x) a = uint16_t(std::strtoul(x, nullptr, 16));
			break;
		}
	std::fclose(f);
	return a;
}

// The game's state (river_raid/port/src/game_ram.cpp), at the Atari's addresses
const struct { const char *name; uint16_t addr; } kGameFields[] = {
	{"frameCount", 0x18}, {"attractFlags", 0x29}, {"attractTimer", 0x2A}, {"planeState", 0x76},
	{"idleTime", 0x78}, {"speed", 0x59}, {"scrollFrac", 0x30}, {"shellFrame", 0x3B}, {"shellX", 0x3C},
	{"shellXFrac", 0x3D}, {"missileStep", 0xC0}, {"planeX", 0x57}, {"planeFrame", 0x5E},
	{"soundExplosion", 0x7C}, {"soundMissile", 0x7F}, {"bridgeFlash", 0x31}, {"fuel", 0x5B},
	{"joystick", 0x19}, {"joystickPrev", 0xB9}, {"startBeep", 0xC6}, {"pauseState", 0x24},
	{"selectDelay", 0x25}, {"gameNumber", 0x09}, {"player", 0x77}, {"fuelFrac", 0x5C},
	{"eventSound", 0x7A}, {"eventSoundTime", 0x7B}, {"soundFire", 0x7D}, {"soundBonus", 0x7E},
	{"crashPitch", 0x052C}, {"hit.bulletHitBank", 0x1A}, {"hit.planeHitBank", 0x1B},
	{"hit.bulletHitObject", 0x1C}, {"hit.planeHitObject", 0x1D}, {"hit.planeHitShell", 0x1E},
	{"hit.shellHitObject", 0x1F}, {"hit.tankAtEdge", 0x20}, {"hit.missileHitPlane", 0x21},
	{"hit.missileHitBank", 0x22}, {"planeXFrac", 0x58}, {"planeAccel", 0x2B}, {"bulletY", 0x56},
	{"bridges0", 0x61}, {"bridges1", 0x62}, {"score0", 0x63}, {"score1", 0x64}, {"score2", 0x65},
	{"lives", 0x6A}, {"other.level", 0x6B}, {"other.bridges0", 0x6C}, {"other.bridges1", 0x6D},
	{"other.score0", 0x6E}, {"other.score1", 0x6F}, {"other.score2", 0x70},
	{"other.checkpoint0", 0x71}, {"other.checkpoint1", 0x72}, {"other.checkpoint2", 0x73},
	{"other.checkpoint3", 0x74}, {"other.lives", 0x75}, {"respawned", 0x79}, {"powerOnDone", 0x28},
	{"screenOn", 0xC7},
	{"scroller.textLo", 0x3FB3}, {"scroller.fineScroll", 0x26}, {"scroller.logoX", 0x27},
};
const struct { const char *name; uint16_t addr; int size; } kGameArrays[] = {
	{"highScore", 0x80, 16}, {"highScoreCheck", 0x90, 16}, {"panel", 0x1000, 60},
};

// tscheck's made-up player (the same choices from the same seed)
class Bot {
public:
	explicit Bot(uint32_t seed) : s_(seed ? seed : 1) {}
	bool stress = false;
	rr::Input next(const rr::Game &game) {
		rr::Input in;
		if (pause_ > 0) {
			pause_--;
			in.key = pause_ == 60 || pause_ == 1;
			return in;
		}
		if (game.plane().state == 0xFF || game.busy()) {
			if (const char *want = getenv("NXGAME")) {
				if (game.busy()) return in;
				if ((game.match().gameNumber & 7) + 1 != std::atoi(want)) { in.select = true; return in; }
				in.start = true;
				return in;
			}
			if (wait_ < 0) wait_ = 30 + int(rnd() % 400);
			if (wait_ > 0) {
				wait_--;
				if (selecting_ > 0) {
					selecting_--;
					in.select = true;
				} else if (wait_ == 20 && rnd() % 3 == 0) {
					selecting_ = 1 + int(rnd() % 80);
				}
				return in;
			}
			wait_ = -1;
			in.start = true;
			return in;
		}
		wait_ = -1;
		if (!stress && rnd() % 4000 == 0) {
			pause_ = 62 + int(rnd() % 100);
			in.key = true;
			return in;
		}
		uint8_t stick = 0x0F;
		if (!stress && randomFor_ > 0) {
			randomFor_--;
			stick = randomStick_;
		} else {
			if (!stress && rnd() % 400 == 0) {
				randomFor_ = 5 + int(rnd() % 40);
				randomStick_ = uint8_t(0x0F & ~(1u << (rnd() % 4)) & ~((rnd() % 3 == 0) ? 1u << (rnd() % 4) : 0));
			}
			const int at = game.plane().x - 28;
			const int ahead = 100 + int(rnd() % 40);
			if (size_t(ahead) < game.river().lines.size()) {
				const rr::Shores &sh = game.river().lines[size_t(ahead)].shores;
				int best = -1, bestDist = 1 << 30;
				for (int i = 0; i < sh.waters; i++) {
					const int p = sh.water[i].a, e = sh.water[i].b;
					const int mid = (p + e) / 2;
					const int d = std::abs(mid - at) - (e - p) / 4;
					if (d < bestDist) { bestDist = d; best = mid; }
				}
				if (best >= 0) {
					if (best < at - 2) stick &= ~0x04;
					else if (best > at + 2) stick &= ~0x08;
				}
			}
			for (const rr::Slot &o : game.world().objects.slot)
				if (o.kind >= rr::object::kJet && o.kind < rr::object::kBridge && o.y >= 0x80 && o.y < 0xF0) {
					const int w = o.size == 1 ? 16 : 8, plane = game.plane().x + 4;
					if (plane > o.x - 6 && plane < o.x + w + 6) {
						stick = uint8_t((stick | 0x0C) & ~(plane < o.x + w / 2 ? 0x04 : 0x08));
						break;
					}
				}
			depot_ = false;
			if (game.plane().fuel < 0xA0) {
				for (const rr::Slot &o : game.world().objects.slot)
					if (o.kind == rr::object::kFuel && o.y >= 0x98 && o.y < 0xF0) {
						const int to = o.x + 4, plane = game.plane().x + 4;
						stick = 0x0F;
						if (to < plane - 1) stick &= ~0x04;
						else if (to > plane + 1) stick &= ~0x08;
						depot_ = true;
						break;
					}
			}
			if (speedFor_ > 0) speedFor_--;
			else {
				speedFor_ = 20 + int(rnd() % 120);
				speed_ = uint8_t(rnd() % 3);
			}
			if (stress) speed_ = 1;
			if (speed_ == 1) stick &= ~0x01;
			else if (speed_ == 2) stick &= ~0x02;
		}
		if (std::getenv("PNUP")) stick = uint8_t((stick | 0x03) & ~0x01);   // PNUP: the stick up (full speed) all the time
		in.stick[0] = in.stick[1] = stick;
		const bool fire = stress || (!depot_ && rnd() % 4 != 0);
		in.trigger[0] = in.trigger[1] = fire;
		return in;
	}

private:
	uint32_t s_;
	int wait_ = -1, selecting_ = 0, pause_ = 0, randomFor_ = 0, speedFor_ = 0;
	uint8_t randomStick_ = 0x0F, speed_ = 0;
	bool depot_ = false;
	uint32_t rnd() {
		s_ ^= s_ << 13;
		s_ ^= s_ >> 17;
		s_ ^= s_ << 5;
		return s_;
	}
};

void putInput(uint8_t *p, const rr::Input &in) {
	p[0] = in.stick[0];
	p[1] = in.stick[1];
	p[2] = uint8_t((in.trigger[0] ? 1 : 0) | (in.trigger[1] ? 2 : 0));
	p[3] = uint8_t((in.start ? 1 : 0) | (in.select ? 2 : 0) | (in.option ? 4 : 0));
	p[4] = in.key ? 1 : 0;
}

// The screen of bank `bank` as a 256 x 192 PPM (the attributes' ink and paper, bright ignored)
void writeScreen(const uint8_t *ram, int bank, const char *path) {
	FILE *o = std::fopen(path, "wb");
	if (!o) return;
	std::fprintf(o, "P6\n256 192\n255\n");
	const uint8_t *s = ram + bank * 0x4000;
	for (int y = 0; y < 192; y++)
		for (int x = 0; x < 256; x++) {
			const int a = ((y & 0xC0) << 5) | ((y & 7) << 8) | ((y & 0x38) << 2) | (x >> 3);
			const uint8_t attr = s[0x1800 + (y >> 3) * 32 + (x >> 3)];
			const bool ink = s[a] & (0x80 >> (x & 7));
			const int c = ink ? attr & 7 : (attr >> 3) & 7;
			const uint8_t v = attr & 0x40 ? 255 : 205;   // (BRIGHT)
			const uint8_t rgb[3] = {uint8_t(c & 2 ? v : 0), uint8_t(c & 4 ? v : 0), uint8_t(c & 1 ? v : 0)};
			std::fwrite(rgb, 1, 3, o);
		}
	std::fclose(o);
}

}  // namespace

// The disk booted: TR-DOS runs its boot, which loads the program, which loads the cartridge
int runDisk(int argc, char **argv) {
	if (argc < 6) { std::fprintf(stderr, "usage: pncheck -trd <disk.trd | disk.scl> <build dir> <frames> <picture.ppm>\n"); return 2; }
	const std::string dir = argv[3];
	symFile = "/game.sym";
	Computer *comp = compCreate();
	if (!compSetHardware(comp, kCore)) { std::fprintf(stderr, "no %s core\n", kCore); return 1; }
	compSetBaseFrq(comp, 3.5);
	if ((std::strcmp(kCore, "Pentagon") || kAtm) && !kZx128 && !kZx48) compSetHwTurbo(comp, kTurbo); else compSetTurbo(comp, kTurbo);   // (a board's own turbo: its waits)
	memSetSize(comp->mem, MEM_128K, MEM_64K);
	setZx128(comp);
	setScorpTP(comp);
	const char *roms[4] = {"128p-0.rom", "128p-1.rom", "gluk661.rom", "trdos504t.rom"};
	for (int i = 0; i < 4; i++) {
		std::vector<uint8_t> r;
		const std::string path = std::string("../../deps/xpeccy-plus/config/roms/") + roms[i];
		if (!readFile(path, r) || r.size() < 0x4000) { std::fprintf(stderr, "cannot read %s\n", path.c_str()); return 2; }
		std::memcpy(comp->mem->romData + i * 0x4000, r.data(), 0x4000);
	}
	difSetHW(comp->dif, DIF_BDI);
	kbd_set_type(comp->keyb, KBD_SPECTRUM);
	for (int i = 0; i < 8; i++) comp->keyb->map[i] = -1;   // (no key down)
	auto loadDisk = [&](const char *path, int drive) {   // a TRD or an SCL
		const std::string p = path;
		const bool scl = p.size() > 4 && (p.compare(p.size() - 4, 4, ".scl") == 0 || p.compare(p.size() - 4, 4, ".SCL") == 0);
		if ((scl ? loadSCL(comp, path, drive) : loadTRD(comp, path, drive)) == ERR_OK) return true;
		std::fprintf(stderr, "cannot read %s\n", path);
		return false;
	};
	if (!loadDisk(argv[2], 0)) return 2;
	// as Xpeccy+'s F3 (filer.cpp's disk_boot, its option addboot on by default): a TR-DOS disk
	// with no boot gets its config/boot.$B
	loadBoot(comp, "../../deps/xpeccy-plus/config/boot.$B", 0);
	if (const char *b = std::getenv("PNTRDB")) {   // drive B's disk ("blank": one not formatted)
		if (!std::strcmp(b, "blank")) flp_insert(comp->dif->flp[1], nullptr);
		else if (!loadDisk(b, 1)) return 2;
	}
	fdcFlag |= FDC_FAST;   // Xpeccy+'s "Fast disk access": no seeks' and turns' delays
	compReset(comp, RES_48);
	if ((std::strcmp(kCore, "Pentagon") || kAtm) && !kZx128 && !kZx48) compSetHwTurbo(comp, kTurbo);   // (the reset turns a board's turbo off: on again, as switched on before the disk is booted)
	comp->keyb->scanmask = 0;
	// the keys typed (map row: 0 Space-B (A15) ... 7 Caps-V (A8); the key's bit)
	auto key = [](char c) -> std::pair<int, int> {
		static const char *rows[8] = {" $mnb", "\nlkjh", "poiuy", "09876", "12345", "qwert", "asdfg", "^zxcv"};
		for (int r = 0; r < 8; r++)
			for (int b = 0; b < 5; b++)
				if (rows[r][b] == c) return {r, 1 << b};
		return {0, 0};
	};
	const std::pair<int, int> caps = {7, 1}, sym = {0, 2};
	std::vector<std::vector<std::pair<int, int>>> typed;
	for (const char *s = "t"; *s; s++) typed.push_back({key(*s)});   // RANDOMIZE
	typed.push_back({caps, sym});   // extended mode: USR
	typed.push_back({key('l')});
	for (const char *s = "15619"; *s; s++) typed.push_back({key(*s)});
	typed.push_back({sym, key('z')});   // :
	typed.push_back({key('e')});   // REM
	typed.push_back({sym, key('z')});
	typed.push_back({key('r')});   // RUN (boot)
	typed.push_back({key('\n')});   // Enter
	const uint16_t shownAt = symbol(dir, "pic_draw"), loadAt = symbol(dir, "load_rom"), startAt = symbol(dir, "start");
	const uint16_t errAt = symbol(dir, "lr_derr");
	long diskErrors = 0;
	const long frames = std::atol(argv[4]);
	const long long end = comp->tickTotal + frames * kFrameTicks;
	long loads = 0, starts = 0, shows = 0;
	long long firstShown = -1;
	long long nextLog = 0;
	while (comp->tickTotal < end) {
		if (std::getenv("PNTRDLOG") && comp->tickTotal >= nextLog) {
			std::printf("t %lld: PC %04X rom page %d dos %d 7ffd %02X\n", comp->tickTotal / kFrameTicks, comp->cpu->regPC, comp->mem->map[0].num >> 6, comp->flgDOS, comp->p7FFD);
			nextLog += 25 * kFrameTicks;
		}
		{   // 48 BASIC: RANDOMIZE USR 15619: REM: RUN, Enter (Xpeccy+'s autostart, autostart.cpp's
			// as_trdos_basic: from 150 frames after the ROM first scans the whole keyboard, a key
			// held 4 frames, 8 between them); later Space at PNTRDKEY's frame
			const long fr = long(comp->tickTotal / kFrameTicks);
			static long typeFrom = -1;
			if (typeFrom < 0 && comp->keyb->scanmask == 0xFF) typeFrom = fr + 150;
			for (int i = 0; i < 8; i++) comp->keyb->map[i] = -1;
			const long k = typeFrom < 0 ? -1 : (fr - typeFrom) / 12;
			if (typeFrom >= 0 && fr >= typeFrom && k < long(typed.size()) && (fr - typeFrom) % 12 < 4)
				for (const auto &key : typed[size_t(k)]) comp->keyb->map[key.first] &= ~key.second;
			static const long keyAt = std::getenv("PNTRDKEY") ? std::atol(std::getenv("PNTRDKEY")) : -100;
			if (fr >= keyAt && fr < keyAt + 20) comp->keyb->map[0] &= ~0x01;
		}
		compExec(comp);
		const uint16_t pc = comp->cpu->regPC;
		const bool ram8 = comp->mem->map[0x80].type == MEM_RAM;
		if (ram8 && pc == loadAt && (comp->mem->map[0xC0].num >> 6) == kGameBank) loads++;   // (bank 0's, not the ring's)
		if (std::getenv("PNTRDLOG") && pc == 0x5CC2 && starts) {   // TR-DOS's way to BASIC: where to
			const uint16_t sp = comp->cpu->regSP;
			std::printf("frame %lld: TR-DOS calls BASIC's %04X\n", comp->tickTotal / kFrameTicks, readZ80(comp, sp) | readZ80(comp, uint16_t(sp + 1)) << 8);
		}
		if (std::getenv("PNTRDLOG") && pc == 0x3D13 && starts)
			std::printf("frame %lld: #3D13 C=%02X A=%02X\n", comp->tickTotal / kFrameTicks, comp->cpu->regC, comp->cpu->regA);
		if (ram8 && pc == errAt && (comp->mem->map[0xC0].num >> 6) == kGameBank && !diskErrors++ && std::getenv("PNTRDLOG"))
			std::printf("frame %lld: a disk error (ERR_NR %02X)\n", comp->tickTotal / kFrameTicks, readZ80(comp, 0x5C3A));
		// (not a line's code that is there later: its stack in the screen)
		if (ram8 && pc == startAt && comp->cpu->regSP < 0xC000 && !starts++ && std::getenv("PNTRDLOG")) std::printf("frame %lld: the program starts\n", comp->tickTotal / kFrameTicks);
		if (ram8 && pc == shownAt) { if (!shows++) firstShown = comp->tickTotal; }
	}
	std::printf("the disk: the program started %ld times, load_rom %ld (disk errors %ld); %ld pictures shown", starts, loads, diskErrors, shows);
	if (firstShown >= 0) std::printf(", the first after %lld of the machine's frames", firstShown / kFrameTicks);
	std::printf("; PC %04X\n", comp->cpu->regPC);
	{ const uint16_t at = uint16_t(symbol(dir, "pic_at") + 1);
	  const int w = readZ80(comp, at) | readZ80(comp, uint16_t(at + 1)) << 8;
	  std::printf("the picture's wait: %d (PIC_AT %s)\n", w, w == (19000 - 8440) / 26 ? "the 128K's" : "the Pentagon's"); }
	writeScreen(comp->mem->ramData, (comp->p7FFD & 8) ? 7 : 5, argv[5]);   // (the screen shown)
	return shows ? 0 : 1;
}

// The 128K's tape (tools/mktap.py's) played on Xpeccy+'s "ZX Spectrum 128K" (its ROMs): the
// menu's Tape Loader (Enter), the program loading the cartridge from the tape itself
int runTape(int argc, char **argv) {
	if (argc < 6) { std::fprintf(stderr, "usage: pncheck -tap <game.tap> <build dir> <frames> <picture.ppm>\n"); return 2; }
	const std::string dir = argv[3];
	symFile = "/game.sym";
	// PNMACHINE=ZX48: the 48K's tape (make tap48-rom) on Xpeccy+'s ZX Spectrum 48K, LOAD "" typed
	const long frameTicks = kZx48 ? 69888 : 70908;
	Computer *comp = compCreate();
	if (!compSetHardware(comp, kZx48 ? "ZX48" : "ZX128")) { std::fprintf(stderr, "no %s core\n", kZx48 ? "ZX48" : "ZX128"); return 1; }
	compSetBaseFrq(comp, 3.5);
	memSetSize(comp->mem, MEM_128K, MEM_32K);
	if (kZx48) setZx48(comp); else setZx128(comp, true);
	const char *roms[2] = {"128-0.rom", "128-1.rom"};
	if (kZx48) roms[0] = "48.rom";
	for (int i = 0; i < (kZx48 ? 1 : 2); i++) {
		std::vector<uint8_t> r;
		const std::string path = std::string("../../deps/xpeccy-plus/config/roms/") + roms[i];
		if (!readFile(path, r) || r.size() < 0x4000) { std::fprintf(stderr, "cannot read %s\n", path.c_str()); return 2; }
		std::memcpy(comp->mem->romData + i * 0x4000, r.data(), 0x4000);
	}
	kbd_set_type(comp->keyb, KBD_SPECTRUM);
	for (int i = 0; i < 8; i++) comp->keyb->map[i] = -1;
	if (loadTAP(comp, argv[2], 0) != ERR_OK) { std::fprintf(stderr, "cannot read %s\n", argv[2]); return 2; }
	compReset(comp, kZx48 ? RES_DEFAULT : RES_128);
	comp->keyb->scanmask = 0;
	// PNTAPEFLASH: the ROM's loading trapped (an emulator's fast loading: the blocks read at
	// once), the turbo (PNTURBO) on from the start: the tape's speed test sees it
	const bool flash = std::getenv("PNTAPEFLASH") != nullptr;
	std::vector<std::vector<uint8_t>> flashBlocks;   // (the .tap's blocks: flag, bytes, parity)
	size_t flashNext = 0;
	if (flash) {
		compSetTurbo(comp, kTurbo);
		std::vector<uint8_t> t;
		readFile(argv[2], t);
		for (size_t i = 0; i + 2 <= t.size();) { const size_t n = t[i] | t[i + 1] << 8; flashBlocks.emplace_back(t.begin() + long(i + 2), t.begin() + long(std::min(t.size(), i + 2 + n))); i += 2 + n; }
	}
	const uint16_t shownAt = symbol(dir, "pic_draw"), loadAt = symbol(dir, "load_rom"), startAt = symbol(dir, "start"), ltAt = symbol(dir, "lt_install");
	const long frames = std::atol(argv[4]);
	const long long end = comp->tickTotal + frames * frameTicks;
	long loads = 0, starts = 0, shows = 0, playing = 0, snow = 0, snowStart = 0;
	long long firstShown = -1;
	long typeFrom = -1;
	while (comp->tickTotal < end) {
		const long fr = long(comp->tickTotal / frameTicks);
		if (typeFrom < 0 && comp->keyb->scanmask == 0xFF) typeFrom = fr + 100;
		for (int i = 0; i < 8; i++) comp->keyb->map[i] = -1;
		if (kZx48 && typeFrom >= 0) {   // LOAD "" Enter: J, Symbol Shift + P twice, Enter (a key a while each)
			const long k = fr - typeFrom;
			if (k >= 0 && k < 4) comp->keyb->map[1] &= ~0x08;
			if ((k >= 10 && k < 14) || (k >= 20 && k < 24)) { comp->keyb->map[0] &= ~0x02; comp->keyb->map[2] &= ~0x01; }
			if (k >= 30 && k < 34) comp->keyb->map[1] &= ~0x01;
		}
		else if (typeFrom >= 0 && fr >= typeFrom && fr < typeFrom + 4) comp->keyb->map[1] &= ~0x01;   // Enter: Tape Loader
		if (typeFrom >= 0 && fr == typeFrom + (kZx48 ? 40 : 30) && !playing++) tapPlay(comp->tape);
		compExec(comp);
		const uint16_t pc = comp->cpu->regPC;
		const bool ram8 = comp->mem->map[0x80].type == MEM_RAM;
		if (flash && pc == 0x0556 && (comp->mem->map[0].num >> 6) == 1 && flashNext < flashBlocks.size()) {   // LD-BYTES (the 48 BASIC's ROM): the next block at once
			const std::vector<uint8_t> &b = flashBlocks[flashNext++];
			if (std::getenv("PNTRDLOG")) std::printf("frame %ld: LD-BYTES A %02X DE %u IX %04X: block %zu (flag %02X, %zu bytes)\n", fr, comp->cpu->regA, comp->cpu->regDE, comp->cpu->regIX, flashNext - 1, b.empty() ? 0 : b[0], b.size() - 2);
			bool ok = !b.empty() && b[0] == comp->cpu->regA;
			if (ok) {
				const size_t have = b.size() - 2, want = comp->cpu->regDE, n = std::min(have, want);
				for (size_t k = 0; k < n; k++) memWr(comp->mem, uint16_t(comp->cpu->regIX + k), b[1 + k]);
				comp->cpu->regIX = uint16_t(comp->cpu->regIX + n);
				comp->cpu->regDE = uint16_t(want - n);
				ok = have == want;
			}
			comp->cpu->flgC = ok ? 1 : 0;   // (the core keeps its flags apart)
			const uint16_t sp = comp->cpu->regSP;
			comp->cpu->regPC = uint16_t(readZ80(comp, sp) | readZ80(comp, uint16_t(sp + 1)) << 8);
			comp->cpu->regSP = uint16_t(sp + 2);
			comp->cpu->flgIFF1 = comp->cpu->flgIFF2 = 1;
			continue;
		}
		if (ram8 && pc == loadAt && (comp->mem->map[0xC0].num >> 6) == kGameBank && !loads++ && std::getenv("PNTRDLOG"))
			std::printf("frame %ld: load_rom\n", fr);
		if (ram8 && pc == startAt && comp->cpu->regSP < 0xC000 && !starts++ && std::getenv("PNTRDLOG")) std::printf("frame %ld: the program starts\n", fr);
		if (ram8 && pc == shownAt) { if (!shows++) firstShown = comp->tickTotal; }
		// PNTURBO with the tape: the turbo on once the cartridge is loaded (lt_install), as a
		// loading trapped at any speed leaves it; ROM loading itself needs 3.5 MHz here
		if (!flash && kTurbo > 1 && ram8 && pc == ltAt && comp->frqMul == 1) { compSetTurbo(comp, kTurbo); std::printf("frame %ld: the turbo x%d\n", fr, kTurbo); }
		if (const char *dbf = std::getenv("PNRVDBG"); dbf && fr >= std::atol(dbf) - 1 && fr <= std::atol(dbf)) {   // rv_rows' calls, gf48's, img_clear's, pic_draw's around a frame
			static const uint16_t rr = symbol(dir, "rv_rows"), g = symbol(dir, "gf48"), ic = symbol(dir, "img_clear"), pd = symbol(dir, "pic_draw"), r1 = symbol(dir, "rv_r1"), rt = symbol(dir, "rd_top"), lp = uint16_t(symbol(dir, "rv_rows.lp") + 1), dd = symbol(dir, "display_done"), ps = symbol(dir, "pic_phase"), go = symbol(dir, "m48.go");
			if (pc == rr || pc == g || pc == ic || pc == pd || pc == dd)
				std::printf("  frame %ld +%lld: HL %04X [%02X %02X %02X %02X] %s A %02X rv_r1 %02X rd_top %02X lp %02X phase %02X\n", fr, comp->tickTotal - fr * frameTicks, comp->cpu->regHL, readZ80(comp, comp->cpu->regHL), readZ80(comp, uint16_t(comp->cpu->regHL + 1)), readZ80(comp, uint16_t(comp->cpu->regHL + 2)), readZ80(comp, uint16_t(comp->cpu->regHL + 3)), pc == rr ? "rv_rows" : pc == g ? "gf48" : pc == ic ? "img_clear" : pc == pd ? "pic_draw" : "display_done", comp->cpu->regA, readZ80(comp, r1), readZ80(comp, rt), readZ80(comp, lp), readZ80(comp, ps));
			(void)go;
		}
		if (std::getenv("PNROW160") && shows) {   // (the tape's: row 160's dots changed after the first picture, the PC)
			static uint8_t last[32]; static bool init = false; static int nrep = 0;
			for (int i = 0; i < 32; i++) { const uint8_t v = uint8_t(readZ80(comp, uint16_t(0x5080 + i))); if (init && v != last[i] && nrep < 20) { std::printf("PNROW160 %04X: %02X -> %02X at PC %04X, frame %ld (SP %04X)\n", 0x5080 + i, last[i], v, pc, fr, comp->cpu->regSP); nrep++; } last[i] = v; }
			init = true;
		}
		if (const char *shot = std::getenv("PNTAPSHOT")) {   // PNTAPSHOT=prefix: the screen shown every 100 frames, prefix<frame>_b<border>.ppm (PNTAPSTEP, PNTAPFROM)
			static long last = -1;
			static const long step = std::getenv("PNTAPSTEP") ? std::atol(std::getenv("PNTAPSTEP")) : 100;   // PNTAPSTEP=n: every n frames,
			static const long from = std::getenv("PNTAPFROM") ? std::atol(std::getenv("PNTAPFROM")) : 0;      // PNTAPFROM=frame: from it on
			if (fr >= from && fr % step == 0 && fr != last) {
				last = fr;
				const std::string path = std::string(shot) + std::to_string(fr) + "_b" + std::to_string(comp->vid->brdcol) + ".ppm";
				writeScreen(comp->mem->ramData, (comp->p7FFD & 8) ? 7 : 5, path.c_str());
			}
		}
		if (shows) snow += comp->snowHits;
		else if (starts) snowStart += comp->snowHits;
		comp->snowHits = 0;
	}
	std::printf("the tape: the program started %ld times, load_rom %ld; %ld pictures shown (the ULA's snow: %ld refreshes from the program's start to the first, %ld from there)", starts, loads, shows, snowStart, snow);
	if (firstShown >= 0) std::printf(", the first after %lld of the machine's frames", firstShown / frameTicks);
	std::printf("; PC %04X\n", comp->cpu->regPC);
	{   // the IM 2 table at the end: the 257 bytes from I's page, as many the same as its first
		const int i = comp->cpu->regI;
		int same = 0;
		for (int a = 0; a < 257; a++) same += readZ80(comp, uint16_t(i << 8 | 0) + a) == readZ80(comp, uint16_t(i << 8));
		std::printf("IM 2: I %02X, its table %d of 257 bytes %02X\n", i, same, readZ80(comp, uint16_t(i << 8)));
		const uint16_t at = uint16_t(symbol(dir, "pic_at") + 1);   // (int_init's: by the frame)
		std::printf("the picture's wait: %d (PIC_AT %s)\n", readZ80(comp, at) | readZ80(comp, uint16_t(at + 1)) << 8,
			(readZ80(comp, at) | readZ80(comp, uint16_t(at + 1)) << 8) == (19000 - 8440) / 26 ? "the 128K's" : "the Pentagon's");
	}
	writeScreen(comp->mem->ramData, (comp->p7FFD & 8) ? 7 : 5, argv[5]);
	return shows ? 0 : 1;
}

int main(int argc, char **argv) {
	if (argc > 1 && !std::strcmp(argv[1], "-trd")) return runDisk(argc, argv);
	if (argc > 1 && !std::strcmp(argv[1], "-tap")) return runTape(argc, argv);
	if (argc < 4) {
		std::fprintf(stderr, "usage: %s <River_Raid.rom> <build dir> <frames> [picture.ppm] [-seed N] [-start N | -bot N | -stress]\n", argv[0]);
		return 2;
	}
	uint32_t seed = 12345, botSeed = 0;
	int startAt = -1;
	bool stressBot = false;
	const char *ppm = nullptr;
	for (int i = 4; i < argc; i++) {
		if (!std::strcmp(argv[i], "-seed") && i + 1 < argc) seed = uint32_t(std::strtoul(argv[++i], nullptr, 0));
		else if (!std::strcmp(argv[i], "-start") && i + 1 < argc) startAt = std::atoi(argv[++i]);
		else if (!std::strcmp(argv[i], "-bot") && i + 1 < argc) botSeed = uint32_t(std::strtoul(argv[++i], nullptr, 0));
		else if (!std::strcmp(argv[i], "-stress")) stressBot = true;
		else ppm = argv[i];
	}
	if (stressBot && !botSeed) botSeed = 1;
	const std::string dir = argv[2];
	std::vector<uint8_t> romData, code, game0;
	rr::Rom rom;
	if (!rom.load(argv[1]) || !readFile(argv[1], romData) || romData.size() < 0x2000) { std::fprintf(stderr, "cannot read %s\n", argv[1]); return 2; }
	if (!readFile(dir + "/pn_page2.bin", code) || code.size() != 0x2000 || !readFile(dir + "/pn_page0.bin", game0) || game0.size() != 0x4000) {
		std::fprintf(stderr, "cannot read %s/pn_page2.bin, pn_page0.bin\n", dir.c_str());
		return 2;
	}
	const int frames = std::atoi(argv[3]);
	const uint16_t stepHook = uint16_t(code[5] | code[6] << 8), shownHook = uint16_t(code[7] | code[8] << 8);
	const uint16_t intsAt = symbol(dir, "ints");
	const uint32_t first = rrzx::pokeyFirstRead(seed, true);
	code[9] = uint8_t(first);
	code[10] = uint8_t(first >> 8);
	code[11] = uint8_t(first >> 16);

	Computer *comp = compCreate();
	if (!compSetHardware(comp, kCore)) { std::fprintf(stderr, "no %s core\n", kCore); return 1; }
	compSetBaseFrq(comp, std::getenv("PNFRQ") ? std::atof(std::getenv("PNFRQ")) : 3.5);   // PNFRQ=7: the machine set to 7 MHz itself (its frame in twice the ticks: with PNTURBO=1 kFrameTicks is wrong)
	if ((std::strcmp(kCore, "Pentagon") || kAtm) && !kZx128 && !kZx48) compSetHwTurbo(comp, kTurbo); else compSetTurbo(comp, kTurbo);   // (a board's own turbo: its waits)
	memSetSize(comp->mem, MEM_128K, -1);
	setZx128(comp);
	setZx48(comp);
	setScorpTP(comp);
	setAtm(comp);
	compReset(comp, RES_DEFAULT);
	if ((std::strcmp(kCore, "Pentagon") || kAtm) && !kZx128 && !kZx48) compSetHwTurbo(comp, kTurbo);   // (the reset turns a board's turbo off)
	if (kAtm) comp_set_cont(comp, comp->flgCNTM);
	uint8_t *ram = comp->mem->ramData;
	std::memset(ram, 0, MEM_128K);
	std::memcpy(ram + kCodeBank * 0x4000, code.data(), 0x2000);
	{ std::vector<uint8_t> b4;   // bank 4's code (colour.asm: at $F000)
		if (!readFile(dir + "/pn_page4.bin", b4) || b4.size() != 0x1000) { std::fprintf(stderr, "cannot read %s/pn_page4.bin\n", dir.c_str()); return 2; }
		std::memcpy(ram + 4 * 0x4000 + 0x3000, b4.data(), 0x1000); }
	{ std::vector<uint8_t> b7;   // (a build with its sprites not moved, cfg.inc's PN_SPR_PLAIN) bank 7's spr_draw at SPR_DRAW_AT
		if (readFile(dir + "/pn_page7.bin", b7)) {
			const uint16_t at = symbol(dir, "SPR_DRAW_AT");
			if (at < 0xC000 || at + b7.size() > 0x10000) { std::fprintf(stderr, "pn_page7.bin: SPR_DRAW_AT %04X\n", at); return 2; }
			std::memcpy(ram + 7 * 0x4000 + (at - 0xC000), b7.data(), b7.size());
		} }
	for (const auto &f : std::filesystem::directory_iterator(dir)) {   // pn_bank<n>_<at, hex>.bin: bank n's image at $at ($C000-$FFFF)
		unsigned bk, at;
		char tail[8];
		if (std::sscanf(f.path().filename().string().c_str(), "pn_bank%u_%4X.%3s", &bk, &at, tail) != 3 || std::strcmp(tail, "bin") || bk > 7 || at < 0xC000) continue;
		std::vector<uint8_t> b;
		if (!readFile(f.path().string(), b) || at + b.size() > 0x10000) { std::fprintf(stderr, "%s: wrong\n", f.path().string().c_str()); return 2; }
		std::memcpy(ram + bk * 0x4000 + (at - 0xC000), b.data(), b.size());
	}
	std::memcpy(ram + kCodeBank * 0x4000 + 0x2000, romData.data(), 0x2000);   // the cartridge at $A000
	{ std::vector<uint8_t> z;   // (the 48K's) its code and data at $A000-$B48C, over the cartridge's 6502 code
		if (readFile(dir + "/pn_z48a.bin", z) && z.size() == 0x148D) std::memcpy(ram + kCodeBank * 0x4000 + 0x2000, z.data(), z.size()); }
	std::memcpy(ram + kGameBank * 0x4000, game0.data(), 0x4000);
	comp->cpu->regPC = 0x8000;

	rr::Game game(rom);
	const bool ghost = std::getenv("PNGHOST") != nullptr;
	if (const char *sb = std::getenv("PNBRIDGE")) {   // every game from bridge n (tscheck's TSBRIDGE)
		const int startBridge = std::atoi(sb);
		game.setRiver(0, startBridge);
		uint8_t *romCopy = ram + kCodeBank * 0x4000 + 0x2000;
		const int b = startBridge % 10000;
		for (int n = 0; n < 4; n++) {
			const rr::RiverGen::Start &st = game.world().gen.start(n);
			for (int i = 0; i < 4; i++) romCopy[0xB494 + 4 * i + n - 0xA000] = st.checkpoint[i];
			romCopy[0xB4A4 + n - 0xA000] = st.level;
			romCopy[0xB4A8 + n - 0xA000] = uint8_t((b / 10 % 10) << 4 | b % 10);
		}
		ram[kCodeBank * 0x4000 + (symbol(dir, "start_bridges_hi") - 0x8000)] = uint8_t((b / 1000) << 4 | b / 100 % 10);
	}
	if (ghost) ram[kCodeBank * 0x4000 + (symbol(dir, "test_ghost_on") - 0x8000)] = 1;
	rr::PokeyRandom random(seed, rr::tvSystem(true));
	game.startAttract(true);
	random.nextFrame();
	game.afterDisplay = [&] { if (ghost) game.ghost(); };

	const uint16_t atari = symbol(dir, "ATARI"), textLoAt = symbol(dir, "TEXT_LO");
	// the pictures: the first and last drawn, the cycles' frames (a picture each); the ticks not
	// halted; the frames waiting most
	long long lastShown = -1, busyTicks = 0, firstShown = -1, lastCycle = -1;
	long pictures = 0;
	int curFrame = 0, waitMax = 0, waitMaxFrame = 0;
	static uint16_t g_spLow = 0;   // (PNSPLOW)
	long tvFrames[16] = {};
	// PNPROF=file: the ticks spent at each instruction (by its address, + $10000 n for bank n's
	// $C000-, n > 0: tools/symmap.py)
	const char *profPath = std::getenv("PNPROF");
	const char *slowPath = std::getenv("PNSLOW");
	const char *overPath = std::getenv("PNOVER");
	static long sprCur[16][2], sprSum[2][16][2];   // by kind: entries, rows (the picture being drawn)
	const uint16_t sprTabAt = symbol(dir, "spr_tab");
	FILE *overFile = overPath ? std::fopen(overPath, "w") : nullptr;
	static long long slowCur[0x80000], slowSum[2][0x80000];   // (+ $10000 n: bank n's $C000-, n > 0)
	// PNFRAMES=file: each frame's work (its ticks but the HALT's and gf_mid's wait for the INT), of it the lines'
	// code's (ln_ring-AT_V), pic_draw's calls, main_frame's cycles: a line a frame, from frame to frame by the INT's frame; PNHEAVY=n: frames with n ticks of work
	// or more apart in PNFRAMEPROF=file (from frame PNFRAMEFROM=n on; "frames <normal> <heavy>", then each address: its ticks in
	// the normal ones, in the heavy ones; as PNSLOW's, tools/heavy.py)
	FILE *framesFile = std::getenv("PNFRAMES") ? std::fopen(std::getenv("PNFRAMES"), "w") : nullptr;
	const char *frameProfPath = std::getenv("PNFRAMEPROF");
	const long frameFrom = std::getenv("PNFRAMEFROM") ? std::atol(std::getenv("PNFRAMEFROM")) : 0;   // (PNFRAMEPROF from this frame on)
	const long long heavyAt = std::getenv("PNHEAVY") ? std::atoll(std::getenv("PNHEAVY")) : 1LL << 60;
	static long long fpCur[0x80000], fpSum[2][0x80000];
	static std::vector<int> fpTouched;
	long fpN[2] = {0, 0};
	long long frameWork = 0, frameRing = 0;
	int framePics = 0, frameCycles = 0;
	long frameAt = -1;
	const uint16_t waitLo = symbol(dir, "gf_mid.count"), waitHi = symbol(dir, "gf_mid.ontime");
	static std::vector<int> slowTouched;
	// PNPHASE=1: PNOVER's ticks by the cycle's part too (a third number a line): 0 the last
	// frame's rest (gf_c), 1 the first frame's display (gf_a), 2 the wait and the picture, 3 its
	// logic (gf_b), 4 its rest, 5 the second frame's display (the sprites' entries too), 6 its
	// logic, 7 pic_start
	// PNSPRB=1: spr_draw's bytes put by OR or XOR over an empty byte (a plain store would do), by
	// picture kind (2 frames, longer): the bytes, the empty ones, the entries all of whose bytes
	// are (the plane's, a ship's on the water), the ticks a store would save in those (OR, XOR
	// (HL): 7; LD A,r before it: 4 more)
	const bool sprOn = std::getenv("PNSPRB") != nullptr;
	const uint16_t drawLineAt = symbol(dir, "draw_line");
	long lnCnt = 0;   // the new river lines this cycle (PNOVER's picture line, last)
	const uint16_t sdLo = symbol(dir, "spr_draw"), sdHi = symbol(dir, "spr_draw_end"), sdOnAt = symbol(dir, "spr_draw.drawn") ? symbol(dir, "spr_draw.drawn") : symbol(dir, "spr_draw7.drawn");   // (an entry drawn)
	long long spB[2] = {0, 0}, spE[2] = {0, 0}, spN[2] = {0, 0}, spCleanN[2] = {0, 0}, spSave[2] = {0, 0}, spSaveByte[2] = {0, 0}, spMask[2] = {0, 0};
	long long curB = 0, curE = 0, curS = 0, picB = 0, picE = 0, picN = 0, picCleanN = 0, picSave = 0, picSaveByte = 0, picMask = 0;
	auto sprEntryEnd = [&] { if (curB) { picN++; picB += curB; picE += curE; if (curB == curE) { picCleanN++; picSave += curS; } } curB = curE = curS = 0; };
	// PNSND=1: ay_frame (POKEY's registers into the AY's, out) each frame: its ticks, and whether
	// pokey_audf, pokey_audc are as the frame before (the AY's the same then: nothing to do); a
	// picture a line: its ay_frames, those the same, all their ticks, the same ones' ticks
	const bool sndOn = std::getenv("PNSND") != nullptr;
	const uint16_t ihAt = symbol(dir, "irq48"), ihNestAt = symbol(dir, "ih_nest"), ihRetAt = symbol(dir, "ih_ret");
	long ihInSpr = 0, ihLines = 0, ihFrame = -1, ihLost = 0, ihLostLog = 0, ihN = 0, ihNested = 0, ihHist[16] = {}; bool ihSeen = false, ihStarted = false; uint16_t ihPcAt = 0;
	long long ihT0 = -1, ihSum = 0, ihMax = 0;
	const bool ayJit = std::getenv("PNAYJIT") != nullptr;   // PNAYJIT: when ay_frame runs (the AY's tones out), its gaps' spread
	std::vector<long long> ayTimes;
	const uint16_t ayFrameAt = symbol(dir, symbol(dir, "ay_send") && std::getenv("PNAYJIT") ? "ay_send" : "ay_frame"),   // (PNAYJIT: the 48K's registers out, ay_send)
		stepDoneAt = symbol(dir, "step_done"), pokeyAt = symbol(dir, "pokey_audf");
	uint8_t sndLast[8] = {0xFF}; long long sndT0 = -1; bool sndSame = false;
	long long sndN = 0, sndSameN = 0, sndTicks = 0, sndSameTicks = 0;
	// PNSKIP=1: the picture's lines' PUSHes (pic_draw to spr_draw) whose word is on the screen
	// already (the water's, the bank's pattern 4 lines on: not the last picture's sprites'), a
	// picture a line: its lines, those with no word to put, its words, those there already, the
	// ticks not putting them would save at best (11 a word; 10 back for an LD SP past each run of
	// them between words put)
	const bool skipOn = std::getenv("PNSKIP") != nullptr;
	bool skPic = false; uint16_t skSp = 0; std::vector<char> skLine;
	long long skLines = 0, skLinesNone = 0, skWords = 0, skSame = 0, skSave = 0;
	long long skHist[16] = {0};   // (a picture's lines by their words to put)
	const uint16_t skRenderAt = symbol(dir, "render_line"); int skNew = 0;   // (the picture's new lines: how far it scrolled)
	// (a model nearer what the lines' code could do: a run of words left out costs 27 ticks (LD
	// HL,-n: ADD HL,SP: LD SP,HL), so only runs of 3 or more, the last one free; skModW: any
	// line; skModR: only the rows the last picture's sprites did not touch (skDirty of them did),
	// those whole)
	bool skTouched[2][192] = {{false}}; int skY = 0, skDirty = 0; long long skModW = 0, skModR = 0;
	auto skRow = [](uint16_t a) { a -= 0x4000; return ((a >> 5) & 0xC0) | ((a >> 8) & 7) | ((a >> 2) & 0x38); };
	auto skLineEnd = [&] {
		if (skLine.empty()) return;
		const int n = int(skLine.size());
		int first = -1, last = -1, same = 0;
		for (int i = 0; i < n; i++) { if (!skLine[i]) { if (first < 0) first = i; last = i; } else same++; }
		skLines++; skWords += n; skSame += same;
		skHist[std::min(n - same, 15)]++;
		{ long long m = 0;
		  if (first < 0) m = 11 * n;
		  else {
			if (first >= 3) m += 11 * first - 27;
			m += 11 * (n - 1 - last);
			for (int i = first; i <= last; ) {
				if (!skLine[i]) { i++; continue; }
				int j = i; while (skLine[j]) j++;
				if (j - i >= 3) m += 11 * (j - i) - 27;
				i = j;
			}
		  }
		  skModW += m;
		  if (!skTouched[0][skY]) skModR += m; else skDirty++; }
		if (first < 0) { skLinesNone++; skSave += 11 * n; }
		else {
			skSave += 11 * (first + n - 1 - last);
			for (int i = first; i <= last; ) {
				if (!skLine[i]) { i++; continue; }
				int j = i; while (skLine[j]) j++;
				if (11 * (j - i) > 10) skSave += 11 * (j - i) - 10;
				i = j;
			}
		}
		skLine.clear();
	};
	const bool phaseOn = std::getenv("PNPHASE") != nullptr;
	static std::vector<long long> phCur(phaseOn ? 8 * 0x80000 : 1);
	static std::vector<int> phTouched;
	int phase = 0, phA = 0, phB = 0;
	const uint16_t gfaAt = symbol(dir, "gf_a"), gfbAt = symbol(dir, "gf_b"), gfcAt = symbol(dir, "gf_c"), phWaitAt = symbol(dir, "main_frame.wait"), picStartAt = symbol(dir, "pic_start");
	long slowN[2] = {};
	static long long prof[0x80000];
	const uint16_t lineHook = uint16_t(code[3] | code[4] << 8), irqAt = symbol(dir, "irq");
	long linesNow = 0;
	// The river lines' code (render.asm: cl_line's ring): each new line's decoded and checked
	// against the line it was made from (rl_buf) and its LD HL against the line before's place;
	// the youngest line its place took over (none a picture could still need); each picture's
	// river rows the lines'
	const uint16_t clDoneAt = symbol(dir, "cl_done"), imgClearAt = symbol(dir, "img_clear"), ppEndAt = symbol(dir, "pp_end");
	const uint16_t lnLoAt = symbol(dir, "ln_lo"), lnHiAt = symbol(dir, "ln_hi"), rlBufAt = symbol(dir, "rl_buf"), spanTopAt = symbol(dir, "span_top");
	const uint16_t rdTopAt = symbol(dir, "rd_top");
	const uint16_t rvBandAt = symbol(dir, "rv_band"), rvR0At = symbol(dir, "rv_r0"), rvStartAt = symbol(dir, "rv_rows") ? symbol(dir, "rv_rows") : symbol(dir, "rv_draw.band"), rvBendAt = symbol(dir, "rv_bend");
	uint16_t spanA = 0, spanB = 0; long long spanIA[3] = { 1LL << 40, 0, 0 }, spanAB[3] = { 1LL << 40, 0, 0 }; long spanN = 0;
	if (const char *sp = std::getenv("PNSPAN")) { std::string v(sp); const size_t c = v.find(','); spanA = symbol(dir, v.substr(0, c).c_str()); spanB = symbol(dir, v.substr(c + 1).c_str()); }
	const uint16_t sdStartAt = symbol(dir, "spr_draw7"), sdDrawnAt = symbol(dir, "spr_draw7.drawn"), sdEntry7At = symbol(dir, "spr_draw7.entry"),
		sdEiAt = symbol(dir, "spr_draw7.ei"), sdEndAt = uint16_t(symbol(dir, "spr_draw7.ei") + 1), rvDrawAt = symbol(dir, "rv_draw");
	double sprKindT[10] = {}, sprKindSet[10] = {}, sprKindRows[10] = {}; long sprKindN[10] = {}, sprCalls = 0, sprLists = 0; double sprCallOwn = 0, sprListT = 0;
	long flkSprites = 0, flkBad = 0, flkPics = 0, flkPicsBad = 0, flkInt = 0, flkRows = 0, flkRowsAll = 0;   // (the 48K's sprites shown a frame without them)
	long bmBands = 0, bmPics = 0, bmBad = 0, bmTear = 0, bmTearFrame = -1; int bmTearRow = -1; double bmTearRowSum = 0; long bmBadFrame = -1, bmRowN = 0; int bmBadRow = -1; double bmRowSum = 0; double bmSprSum = 0, bmLenSum = 0; long long bmRowMax = 0, bmFromMin = 1 << 30, bmFromMax = 0, bmLenMax = 0;
	const uint16_t pcBlackAt = symbol(dir, "pc_black"), blackCodeAt = symbol(dir, "black_code");
	const uint16_t pcColourAt = symbol(dir, "pc_colour"), colourOnAt = symbol(dir, "colour_on");
	const int clTop = symbol(dir, "CL_TOP"), clEnd = symbol(dir, "CL_END");
	const int colourEvery = std::getenv("PNCOLOUR") ? std::atoi(std::getenv("PNCOLOUR")) : 0;   // colour_on: in turn every n frames, black and white first (0: as the program has it)
	const uint16_t irqCopyAt = symbol(dir, "irq_copy");
	const int ringSize = symbol(dir, "ln_ring_end") - symbol(dir, "ln_ring");
	const int ringBank = symbol(dir, "RING_BANK");
	auto codeAt = [&](uint16_t a) -> uint8_t {   // the lines' code: the ring's bank at $C000
		return a >= 0xC000 ? ram[ringBank * 0x4000 + (a & 0x3FFF)] : ram[(a < 0x8000 ? 5 : kCodeBank) * 0x4000 + (a & 0x3FFF)];
	};
	auto memAt = [&](uint16_t a) -> uint8_t {   // bank 5, 2 at $4000, $8000; the game's at $C000
		const int bank = a < 0x8000 ? 5 : a < 0xC000 ? kCodeBank : kGameBank;
		return ram[bank * 0x4000 + (a & 0x3FFF)];
	};
	static uint8_t lineBytes[256][30];
	static uint16_t lineAt[256];
	static int lineLen[256];   // (0: black, none in the ring)
	auto linesBlack = [&] { std::memset(lineBytes, 0xFF, sizeof lineBytes); for (int i = 0; i < 256; i++) { lineAt[i] = blackCodeAt; lineLen[i] = 0; } };
	linesBlack();
	int slotErrors = 0, oldestDrawn = 0, codeMax = 0, youngestTaken = 256;
	static long scrollHist[41];
	static int packLen[256], packMax = 0, packSumMax = 0; static long packSumTotal = 0, packN = 0;
	static long glyphUsed[64];
	int ringSumMax = 0; long ringSumTotal = 0, ringSumN = 0, ringOver8k = 0, ringOver7k = 0;
	// The cells' rows' code (colour_a.asm's at_build, at its return in render_line) against
	// at_buf: from the right PUSH BC (AT_LAND's), PUSH AF (AT_WATER's), LD DE,nn and PUSH DE
	const uint16_t atBuildAt = symbol(dir, "at_build"), atBufAt = symbol(dir, "at_buf"), atSlotAt = symbol(dir, "at_slot");
	const uint8_t atLand = uint8_t(symbol(dir, "AT_LAND")), atWater = uint8_t(symbol(dir, "AT_WATER"));
	uint16_t atAfter = 0;
	for (uint16_t a = symbol(dir, "render_line"); a < clDoneAt; a++)
		if (memAt(a) == 0xCD && memAt(uint16_t(a + 1)) == (atBuildAt & 255) && memAt(uint16_t(a + 2)) == atBuildAt >> 8) atAfter = uint16_t(a + 3);
	int atBlock = -1, atErrors = 0;
	long atChecked = 0;
	auto checkAt = [&] {
		const uint16_t slot = uint16_t(codeAt(uint16_t(atSlotAt + 2 * (atBlock & 31))) | codeAt(uint16_t(atSlotAt + 2 * (atBlock & 31) + 1)) << 8);   // (at_slot: colour_a.asm's, page $8000's or PN_RING_8000's bank RING_BANK)
		uint16_t p = slot, de = 0;
		bool ok = true, loaded = false;
		for (int w = 0; w < 15 && ok; w++) {
			uint8_t d, e;
			uint8_t op = codeAt(p++);
			if (op == 0xC5) d = e = atLand;
			else if (op == 0xF5) d = e = atWater;
			else {
				if (op == 0x11) { de = uint16_t(codeAt(p) | codeAt(uint16_t(p + 1)) << 8); p = uint16_t(p + 2); loaded = true; op = codeAt(p++); }
				if (op != 0xD5 || !loaded) { ok = false; break; }
				d = uint8_t(de >> 8); e = uint8_t(de);
			}
			ok = d == memAt(uint16_t(atBufAt + 29 - 2 * w)) && e == memAt(uint16_t(atBufAt + 28 - 2 * w));
		}
		ok = ok && codeAt(p) == 0x21;
		atChecked++;
		if (!ok && atErrors++ < 10) std::printf("frame %d: the cells' rows' code (block %d) not at_buf's\n", curFrame, atBlock);
	};
	// the code at a: its 30 bytes; its length (-1: not as cl_line makes it, its LD HL not before)
	auto decode = [&](uint16_t a, uint16_t before, uint8_t *out) -> int {
		uint16_t p = a;
		int d = -1, e = -1;
		for (int w = 0; w < 15; w++) {
			if (codeAt(p) == 0xC5) { p++; out[29 - 2 * w] = 0xFF; out[28 - 2 * w] = 0xFF; continue; }   // (PUSH BC: $FFFF)
			if (codeAt(p) == 0xF5) { p++; out[29 - 2 * w] = 0; out[28 - 2 * w] = 0; continue; }   // (PUSH AF: 0, the water)
			if (codeAt(p) == 0x11) { e = codeAt(uint16_t(p + 1)); d = codeAt(uint16_t(p + 2)); p += 3; }
			if (codeAt(p) != 0xD5 || d < 0) return -1;
			p++;
			out[29 - 2 * w] = uint8_t(d);
			out[28 - 2 * w] = uint8_t(e);
		}
		if (codeAt(p) != 0x21 || (codeAt(uint16_t(p + 1)) | codeAt(uint16_t(p + 2)) << 8) != before) return -1;
		if (codeAt(uint16_t(p + 3)) != 0xFD || codeAt(uint16_t(p + 4)) != 0xE9) return -1;
		return p + 5 - a;
	};
	auto decode48 = [&](uint16_t a, uint8_t *out) -> int {   // (the 48K's ring code: LD DE / LD HL / LD H,n / LD L,n, PUSH AF ($0000) BC ($FFFF) DE HL, JP (IY))
		uint16_t p = a;
		int d = -1, e = -1, h = -1, l = -1;
		for (int w = 0; w < 15; w++) {
			for (;;) {
				const uint8_t op = codeAt(p);
				if (op == 0x11) { e = codeAt(uint16_t(p + 1)); d = codeAt(uint16_t(p + 2)); p += 3; }
				else if (op == 0x21) { l = codeAt(uint16_t(p + 1)); h = codeAt(uint16_t(p + 2)); p += 3; }
				else if (op == 0x26) { h = codeAt(uint16_t(p + 1)); p += 2; }
				else if (op == 0x2E) { l = codeAt(uint16_t(p + 1)); p += 2; }
				else break;
			}
			const uint8_t op = codeAt(p++);
			int hi, lo;
			if (op == 0xF5) hi = lo = 0;
			else if (op == 0xC5) hi = lo = 0xFF;
			else if (op == 0xD5 && d >= 0) { hi = d; lo = e; }
			else if (op == 0xE5 && h >= 0 && l >= 0) { hi = h; lo = l; }
			else return -1;
			out[29 - 2 * w] = uint8_t(hi);
			out[28 - 2 * w] = uint8_t(lo);
		}
		if (codeAt(p) != 0xFD || codeAt(uint16_t(p + 1)) != 0xE9) return -1;
		return p + 2 - a;
	};
	// A line's 30 bytes from its numbers (rl_n) and patterns, as rl_draw draws them: runs of the
	// bank, the edge, the water, each from the last one's end to clock A's dot (rl_dots)
	const uint16_t rlPdAt = symbol(dir, "rl_pd"), rlNAt = symbol(dir, "rl_n"), rlDotsAt = symbol(dir, "rl_dots");
	const bool rpOwn = symbol(dir, "rp_byte") != 0;   // (the 48K's: the line drawn by m48, its decoration its own: rp_*)
	const uint16_t pdByteAt = symbol(dir, rpOwn ? "rp_byte" : "pd_byte"), pdWidthAt = symbol(dir, rpOwn ? "rp_width" : "pd_width"), pdBitmapAt = symbol(dir, rpOwn ? "rp_bitmap" : "pd_bitmap");
	const uint16_t rlBankAt = symbol(dir, "rl_bank"), rlEdgeAt = symbol(dir, "rl_edge"), rlWaterAt = symbol(dir, "rl_water");
	auto lineFromNumbers = [&](uint8_t out[30]) {
		uint8_t nn[8];
		for (int i = 0; i < 8; i++) nn[i] = memAt(uint16_t(rlNAt + i));
		const uint8_t bank = memAt(rlBankAt), edge = memAt(rlEdgeAt), water = memAt(rlWaterAt);
		uint8_t dot[240] = {};
		int cur = 0;
		auto run = [&](int clock, uint8_t pat) {
			const int d = memAt(uint16_t(rlDotsAt + (clock & 255)));
			for (; cur < d; cur++) dot[cur] = pat >> (7 - (cur & 7)) & 1;
		};
		run(nn[0] - 4, bank);
		run(nn[0], edge);
		run(nn[2] != 0xFF && uint8_t(nn[2] - 4) < nn[1] ? nn[2] - 4 : nn[1], water);
		run(nn[1] + 4, edge);
		if (nn[2] != 0xFF) {
			run(nn[2] - 4, nn[6] == 0xFF ? edge : bank);
			run(nn[2], edge);
			run(nn[3], water);
			run(nn[3] + 4, edge);
		}
		run(255, bank);
		for (int i = 0; i < 30; i++) { out[i] = 0; for (int k = 0; k < 8; k++) out[i] |= dot[8 * i + k] << (7 - k); }
	};
	auto slotError = [&](const char *what) {
		if (slotErrors++ < 10) std::printf("frame %d: the lines' code: %s\n", curFrame, what);
	};
	auto checkSlots = [&](uint16_t pc) {
		static bool clearedInPic = false, clearedInBand = false;   // (the 48K's: the river cleared in the picture, the game's frames in the INTs: its colours not checked)
		static int spanAtPic = -1;   // (the 48K's: the lines made in the picture none of its slots': m48's rl_catch between the pictures only)
		{ static const uint16_t pdAt = symbol(dir, "pic_draw"); if (pc == pdAt) { clearedInPic = false; if (symbol(dir, "rl_catch")) spanAtPic = memAt(spanTopAt); } }
		if (pc == imgClearAt) { linesBlack(); clearedInPic = clearedInBand = true; }
		else if (pc == clDoneAt) {
			static const uint16_t rlLineAt = symbol(dir, "rl_line");   // (the 48K's: the line drawn RQ_LAG late)
			const int top = rlLineAt ? memAt(rlLineAt) : memAt(spanTopAt), lag = uint8_t(top - memAt(spanTopAt));
			static const bool ring48 = symbol(dir, "cl_make") != 0;   // (the 48K's: its code in the ring, decode48)
			static const bool slots = symbol(dir, "rv_regs") != 0 && !ring48;   // (the 48K's before: its slot's 30 bytes, ln_lo, ln_hi)
			static const bool noCode = symbol(dir, "rcl") != 0 || slots;   // (the 48K's: no lines' code, the line's 30 bytes in rl_buf)
			const uint16_t a = noCode && !slots && !ring48 ? 0 : uint16_t(memAt(uint16_t(lnLoAt + top)) | memAt(uint16_t(lnHiAt + top)) << 8);
			uint8_t got[30];
			int n = 30;
			static const bool inSlot = symbol(dir, "rl_dst") != 0 && !ring48;   // (the 48K's before: drawn straight into its slot, no rl_buf)
			if (noCode) for (int i = 0; i < 30; i++) got[i] = memAt(uint16_t((inSlot ? a : rlBufAt) + i));
			static const bool half16 = symbol(dir, "RV_SLOT") == 32 && !symbol(dir, "RV_PAD");   // (bytes 14-29 at +16; RV_PAD: the 30 in a row past it)
			if (slots && !inSlot) { for (int i = 0; i < 30; i++) if (memAt(uint16_t(a + i + (half16 && i >= 14 ? 2 : 0))) != got[i]) { slotError("a line's slot not its picture"); break; } }
			else if (ring48) n = decode48(a, got);
			else if (!noCode) n = decode(a, lineAt[uint8_t(top + 1)], got);
			codeMax = std::max(codeMax, n);
			uint8_t want[30];
			lineFromNumbers(want);   // a decoration's row over it (its bytes' 4 clocks: 0 black, 1 the bank (the line's), 2 the edge, 3 the water (the patterns by its row, dk_gen's); 2, 1, 2, 1 dots from dot 6 c, by 4 dots: 2 to the left at odd c (dk_gen's 4 shifts), those on the river)
			if (memAt(rlPdAt)) {
				const int c0 = memAt(pdByteAt) - 5, w = memAt(pdWidthAt);
				const uint16_t bm = uint16_t(memAt(pdBitmapAt) | memAt(uint16_t(pdBitmapAt + 1)) << 8);
				const uint16_t first = uint16_t(memAt(uint16_t(0xBBF0 + 2 * w)) | memAt(uint16_t(0xBBF1 + 2 * w)) << 8);
				const int row = (bm - first) / w;
				const uint8_t pat[4] = {0, memAt(rlBankAt), uint8_t(row & 1 ? 0x55 : 0xAA), uint8_t((row & 3) == 1 ? 0x22 : (row & 3) == 3 ? 0x88 : 0x00)};   // (its water dotted: a shade of its own)
				for (int j = 0; j < w; j++) {
					const uint8_t b = memAt(uint16_t(bm + j));
					int x = 6 * (c0 + j) - (c0 & 1) * 2;
					for (int q = 0; q < 4; q++) {
						const int v = b >> (6 - 2 * q) & 3;
						for (int k = 0; k < (q & 1 ? 1 : 2); k++, x++) {
							if (v == 1 || x < 0 || x >= 240) continue;   // (the bank's: the line's)
							const int bit = v == 0 ? 1 : pat[v] >> (7 - (x & 7)) & 1;
							want[x / 8] = uint8_t((want[x / 8] & ~(0x80 >> (x & 7))) | bit << (7 - (x & 7)));
						}
					}
				}
			}
			bool same = n > 0;
			for (int i = 0; i < 30 && same; i++) same = got[i] == want[i];
			if (!same) slotError("a line's code not its picture");
			for (int k = 1; k < 256 && (!noCode || slots); k++) {   // the lines whose code it took the place of
				const int o = uint8_t(top + k);
				if (lineLen[o] > 0 && a < lineAt[o] + lineLen[o] && lineAt[o] < a + std::max(n, 1)) {
					youngestTaken = std::min(youngestTaken, k + lag);
					lineLen[o] = 0;
					lineAt[o] = 0;
				}
			}
			if (const char *lp = std::getenv("PNLINES")) { static FILE *lf = std::fopen(lp, "w"); for (int i = 0; i < 30; i++) std::fprintf(lf, "%02X", got[i]); std::fprintf(lf, "\n"); }
			if (const char *df = std::getenv("PNDUMPLINES")) { static FILE *f = std::fopen(df, "wb"); if (f) { std::fputc(top, f); std::fwrite(got, 1, 30, f); } }   // each new line: its number, its 30 bytes
			if (std::getenv("PNCODESZ")) {   // the 128K's ring code (cl_line's) for this line: its bytes
				static long n = 0, sum = 0, mx = 0, by[100] = {}; static bool reg = false;
				int sz = 6; int d = -1, e = -1;
				for (int i = 29; i > 0; i -= 2) { int hi = got[i], lo = got[i - 1];
					if (hi == 0 && lo == 0) sz += 1; else if (hi == 255 && lo == 255) sz += 1; else if (hi == d && lo == e) sz += 1; else if (hi == d || lo == e) { sz += 3; d = hi; e = lo; } else { sz += 4; d = hi; e = lo; } }
				n++; sum += sz; if (sz > mx) mx = sz; by[sz < 99 ? sz : 99]++;
				static int win[155]; static long ws = 0, wmax = 0; ws += sz - win[n % 155]; win[n % 155] = sz; if (n >= 155 && ws > wmax) wmax = ws; static long *wm = &wmax;
				if (!reg) { reg = true; std::atexit([] { std::printf("PNCODESZ: %ld lines, %.1f bytes on average, the longest %ld, 155 in a row the most %ld; by size:", n, double(sum) / n, mx, *wm); for (int k = 0; k < 100; k++) if (by[k]) std::printf(" %d:%ld", k, by[k]); std::printf("\n"); }); }
			}
			if (std::getenv("PNLINESAME")) {   // a new line the same as one of the 16 made before it (its bytes): how many, how far back
				static uint8_t hist[16][30]; static int hn = 0; static long same = 0, all = 0, by[17] = {}; static bool reg = false;
				int found = 0; for (int k = 1; k <= 16 && k <= hn; k++) if (!std::memcmp(hist[(hn - k) & 15], got, 30)) { found = k; break; }
				all++; if (found) { same++; by[found]++; } std::memcpy(hist[hn & 15], got, 30); hn++;
				if (!reg) { reg = true; std::atexit([] { std::printf("PNLINESAME: %ld of %ld lines (%.0f%%) as one of the 16 before; by how far back:", same, all, 100.0 * same / (all ? all : 1)); for (int k = 1; k <= 16; k++) if (by[k]) std::printf(" %d: %ld", k, by[k]); std::printf("\n"); }); }
			}
			std::memcpy(lineBytes[top], got, 30);
			lineAt[top] = a;
			lineLen[top] = std::max(n, 1);
			{   // (the line packed: its bank's byte, then by its 15 words runs of the bank's, of the water's (0), the
			    // rest as they are, a byte each run (up to 15 words) and the words as they are: packLen, the newest 161's)
				static const uint16_t rlBankAt = symbol(dir, "rl_bank");
				const uint8_t bk = memAt(rlBankAt);
				int len = 1, w = 0;
				while (w < 15) {
					auto kind = [&](int i) { const uint8_t a = got[2 * i], b = got[2 * i + 1]; return a == bk && b == bk ? 1 : a == 0 && b == 0 ? 2 : 0; };
					const int k = kind(w); int m = 1;
					while (w + m < 15 && kind(w + m) == k) m++;
					len += 1 + (k == 0 ? 2 * m : 0); w += m;
				}
				packLen[top] = len; packMax = std::max(packMax, len);
				int sum = 0; for (int k = 0; k <= 160; k++) sum += packLen[uint8_t(top + k)];
				packSumMax = std::max(packSumMax, sum); packSumTotal += sum; packN++;
			}
			{ int sum = 0; for (int k = 0; k <= 160; k++) sum += lineLen[uint8_t(top + k)] > 1 ? lineLen[uint8_t(top + k)] : 0;   // (PNRING: the newest 161 lines' code)
			  ringSumMax = std::max(ringSumMax, sum); ringSumTotal += sum; ringSumN++; if (sum >= 8192) ringOver8k++; if (sum >= 7168) ringOver7k++; }
		}
		else if (pc == ppEndAt || (rvBandAt && pc == rvBandAt)) {   // the river drawn (the 48K's: a band of it, rv_band)
			const bool band = rvBandAt && pc == rvBandAt;
			int rFrom = symbol(dir, "RV_TOP"), rTo = 160;   // (the 48K's: from RV_TOP)
			if (band) { rFrom = memAt(rvR0At); rTo = std::min(symbol(dir, "rv_r1") ? int(memAt(uint16_t(rvR0At + 1))) : rFrom + int(symbol(dir, "RV_BAND")), 160); }   // (rv_r0, rv_r1)
			else if (rvBandAt) rTo = 0;   // (the 48K's: its rows checked by bands, the sprites over them now)
			if (overFile && !band) {   // the sprites drawn after it: by kind, their rows
				std::memset(sprCur, 0, sizeof sprCur);
				for (int e = 0; e < 16; e++) {
					const uint16_t at = uint16_t(sprTabAt + 8 * e);
					if (memAt(at) == 0xFF) continue;
					int k;
					// (spr_tab's order: the bullet, the missile, the shell, the 11 slots, the tank, the plane)
					if (e >= 3 && e < 14) { const int kind = memAt(uint16_t(atari + 0x0500 + e - 3)); k = kind >= 2 && kind <= 6 ? 0 : kind >= 7 && kind <= 15 ? kind - 6 : 15; }
					else { static const int pk[16] = {11, 13, 14, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 12, 10}; k = pk[e]; }
					sprCur[k][0]++;
					sprCur[k][1] += memAt(uint16_t(at + 1));
				}
			}
			const int rdTop = memAt(rdTopAt), end = 160;
			if (!band && rvBandAt && memAt(pcColourAt) && !memAt(pcBlackAt) && !clearedInPic) {   // the 48K in colour: rows 2-19's attributes by their blocks (AK: rd_top / 8 + cy's)
				static const uint16_t akAt = symbol(dir, "AK"); static int akErrors = 0;
				for (int cy = 2; cy < 20 && akAt; cy++) {
					const uint16_t e = uint16_t(akAt + 8 * ((rdTop / 8 + cy) & 31));
					uint8_t want[30]; for (int i = 0; i < 30; i++) want[i] = memAt(e);
					for (int g = 0; g < 2; g++) for (int i = memAt(uint16_t(e + 1 + 2 * g)); i < memAt(uint16_t(e + 2 + 2 * g)) && i < 30; i++) want[i] = 0x28;
					for (int i = 0; i < 30; i++) if (ram[5 * 0x4000 + 0x1800 + 32 * cy + 1 + i] != want[i]) { if (akErrors++ < 10) { std::printf("frame %d: the colours: row %d column %d %02X, its block's %02X (rd_top %02X, its entry", curFrame, cy, i, ram[5 * 0x4000 + 0x1800 + 32 * cy + 1 + i], want[i], rdTop); for (int b = 0; b < 8; b++) std::printf(" %02X", memAt(uint16_t(e + b))); std::printf(")\n"); } slotErrors++; break; }
				}
			}
			if (!band) { static int prevTop = -1; const bool blk = memAt(pcBlackAt) != 0;   // (the lines new since the picture before: scrollHist)
			  if (!blk && prevTop >= 0) scrollHist[std::min(uint8_t(prevTop - rdTop), uint8_t(40))]++;
			  prevTop = blk ? -1 : rdTop; }
			static const uint16_t ptHiAt = symbol(dir, "pt_hi");
			const bool scrB = ptHiAt >= 0xC000 && ram[7 * 0x4000 + (ptHiAt & 0x3FFF)] == 0x80;
			if (!band) oldestDrawn = std::max(oldestDrawn, int(uint8_t(rdTop + 159 - (spanAtPic >= 0 ? spanAtPic : memAt(spanTopAt)))));   // the bottom row's line (its age as the picture starts: the 48K's)
			const bool black = memAt(pcBlackAt) != 0;
			const bool colour = memAt(pcColourAt) != 0;   // (in colour: rows CL_TOP to CL_END only)
			const bool skipRows = clearedInBand; clearedInBand = false;   // (the 48K's: the river cleared as the band was drawn: its rows before it the old lines')
			for (int r = colour && !rvBandAt ? clTop : rFrom; r < (skipRows ? 0 : colour && !rvBandAt ? clEnd : rTo); r++) {   // (the 48K: by its bands, in colour too)
				const uint16_t row = uint16_t((0x4000 | (r & 0xC0) << 5 | (r & 7) << 8 | (r & 0x38) << 2) + 1);
				for (int i = 0; i < 30; i++) {
					const uint8_t want = black ? 0xFF : lineBytes[uint8_t(rdTop + r)][i];
					const uint16_t a = uint16_t(row + i);
					const uint8_t have = ram[(scrB ? 7 : 5) * 0x4000 + (a & 0x3FFF)];   // (screen A; a two screens' build's pt_hi $80: B)
					if (have != want) {
						char b[96];
						std::snprintf(b, sizeof b, "the picture's row %d byte %d: %02X, its line's %02X%s", r, i, have, want, scrB ? " (screen B)" : "");
						slotError(b);
						if (std::getenv("PNROWS")) { static int shown = 0; if (shown++ < 1) { std::printf("rows wrong:"); for (int q = 0; q < end; q++) { const uint16_t rw = uint16_t((0x4000 | (q & 0xC0) << 5 | (q & 7) << 8 | (q & 0x38) << 2) + 1); bool ok = true; for (int k = 0; k < 30; k++) ok = ok && ram[5 * 0x4000 + ((rw + k) & 0x3FFF)] == lineBytes[uint8_t(rdTop + q)][k]; if (!ok) { std::printf(" %d", q); for (int z = 0; z < 160; z++) { bool m = true; for (int k = 0; k < 30; k++) m = m && ram[5 * 0x4000 + ((rw + k) & 0x3FFF)] == lineBytes[uint8_t(rdTop + z)][k]; if (m) { std::printf("(=line row %d)", z); break; } } } } std::printf(" rdTop %02X span_top %02X\n", rdTop, memAt(spanTopAt)); static const uint16_t sbN = symbol(dir, "sb_n"), sbBuf = symbol(dir, "sb_buf"); std::printf("sprites (row rows col lo hi w):"); for (int e = 0; e < 16; e++) { const uint16_t at = uint16_t(sprTabAt + 8 * e); if (memAt(at) != 0xFF) std::printf(" [%d: %d %d %d %02X %02X %d]", e, memAt(at), memAt(uint16_t(at+1)), memAt(uint16_t(at+2)), memAt(uint16_t(at+3)), memAt(uint16_t(at+4)), memAt(uint16_t(at+5))); } std::printf("\nkept %d:", memAt(sbN)); { uint16_t p = sbBuf; for (int k = 0; k < memAt(sbN); k++) { const int a2 = memAt(p) | memAt(uint16_t(p+1)) << 8, rr = memAt(uint16_t(p+2)), bb = memAt(uint16_t(p+3)); std::printf(" [%04X %d x %d]", a2, rr, bb); p = uint16_t(p + 4 + rr * bb); } } std::printf("\n"); } }
						r = end;
						break;
					}
				}
			}
		}
	};
	// PNBEAM: each picture's writes by row (the river's rows by pic_draw's blocks, the sprites'
	// by spr_draw's entries, their rows spread over the entry's time), against the beam: the
	// row r read from kBeam0 + 224 r for 128 ticks after the INT (Pentagon: 80 lines, 69 dots)
	const char *beamPath = std::getenv("PNBEAM");
	const uint16_t ppRowsAt = symbol(dir, "pp_rows"), sdEntryAt = symbol(dir, "spr_draw.drawn") ? symbol(dir, "spr_draw.drawn") : symbol(dir, "spr_draw7.drawn"), picDrawAt = symbol(dir, "pic_draw");
	// PNCOUNT=name@bank,...: PNFRAMES's more columns, each frame's calls of each (bank: $C000's, for one there)
	std::vector<std::pair<uint16_t, int>> frCountAt;
	if (const char *pc = std::getenv("PNCOUNT")) {
		std::string all(pc);
		for (size_t i = 0; i < all.size();) {
			size_t j = all.find(',', i); if (j == std::string::npos) j = all.size();
			std::string one = all.substr(i, j - i), nm = one; int bk = -1;
			const size_t at = one.find('@'); if (at != std::string::npos) { nm = one.substr(0, at); bk = std::atoi(one.c_str() + at + 1); }
			frCountAt.push_back({symbol(dir, nm.c_str()), bk});
			i = j + 1;
		}
	}
	std::vector<int> frCount(frCountAt.size());
	const uint16_t frRingLo = symbol(dir, "ln_ring"), frRingHi = symbol(dir, "AT_V"), frPicAt = picDrawAt, frCycleAt = symbol(dir, "main_frame.cycle");   // (PNFRAMES: the lines' code, pictures, cycles)
	uint16_t sdRetAt = 0;
	for (uint16_t a = ppEndAt; a < ppEndAt + 64; a++)
		if ((memAt(a) == 0xCD || memAt(a) == 0xCC) && (memAt(uint16_t(a + 1)) | memAt(uint16_t(a + 2)) << 8) == symbol(dir, "spr_draw")) { sdRetAt = uint16_t(a + 3); break; }
	struct BeamW { int row, rows; long long a, b; bool spr; };
	static std::vector<BeamW> beamW;
	static long long beamT0 = -1, beamRowT = -1, beamSprT = -1, beamIntT = 0;
	static int beamS = 0, beamPad = 0, beamSpr = 0;
	const uint16_t waitAt = beamPath || std::getenv("PNCYC") ? symbol(dir, "main_frame.wait") : 0;
	static long long beamPadT = 0;
	static int beamRow = -1, beamSprRow = 0, beamSprRows = 0;
	static FILE *beamFile = beamPath ? std::fopen(beamPath, "w") : nullptr;
	const uint16_t gfOneAt = symbol(dir, "gf_one");
	const uint16_t cycleAt = symbol(dir, "main_frame.cycle");
	// The Atari's variables a build may keep elsewhere than the Atari's RAM's place (the
	// Pentagon's SLOT_Y, SLOT_FLAGS: by SLOT_KIND, for display's IY): each NAME_HOME symbol (vars.inc)
	// its place there, NAME_SIZE its bytes (1 without), NAME where the build keeps it
	struct Moved { uint16_t addr; int at, n; };
	std::vector<Moved> moved;
	if (FILE *sf = std::fopen((dir + symFile).c_str(), "r")) {
		char line[256];
		while (std::fgets(line, sizeof line, sf)) {
			const char *c = std::strchr(line, ':');
			if (!c || c - line < 6 || std::strncmp(c - 5, "_HOME", 5) || std::memchr(line, '.', size_t(c - line))) continue;
			const std::string name(line, size_t(c - line - 5));
			const char *x = std::strstr(c, "0x"); if (!x) continue;
			const int home = int(std::strtoul(x, nullptr, 16));
			const int n = symbol(dir, (name + "_SIZE").c_str()); const uint16_t a = symbol(dir, name.c_str());
			if (a && a != atari + home) moved.push_back({a, home, n ? n : 1});
		}
		std::fclose(sf);
	}
	if (std::getenv("PNMOVED")) for (const Moved &m : moved) std::printf("PNMOVED: $%04X (%d bytes) from %04X\n", m.at, m.n, m.addr);
	// PNCYC=file: each cycle (a picture's): its number, its frames, its work's ticks (not the HALT's,
	// not main_frame's wait), the wait's (work + wait: past 2 frames' ticks, 3 frames): the same
	// game, cycle by cycle, for two builds (tools/cycles.py)
	FILE *cycFile = std::getenv("PNCYC") ? std::fopen(std::getenv("PNCYC"), "w") : nullptr;
	long cycN = 0; long long cycWork = 0, cycWaitT = -1, cycWait = 0;
	// A hook at $C000- counts in its own bank only (the turbo build's code in banks 3, 4, 7 at
	// addresses bank 0's code has too): by the build's images' places, else bank 0's
	const uint16_t hkB7Lo = symbol(dir, "AT_CODE") >= 0xC000 ? symbol(dir, "SPR_DRAW_AT") : 0, hkB7Hi = hkB7Lo ? uint16_t(std::min(0xFFFF, symbol(dir, "AT_SLOTS") + 32 * 65)) : 0;
	const uint16_t hkB4Lo = symbol(dir, "LM_AT"), hkB4Hi = symbol(dir, "lm_late_end"), hkB3Lo = symbol(dir, "P3_AT"), hkB3Hi = symbol(dir, "p3_late_end");
	auto on = [&](uint16_t pcNow, uint16_t hook, int bank) {
		if (pcNow != hook) return false;
		if (hook < 0xC000) return true;
		const int want = hook >= hkB7Lo && hook < hkB7Hi ? 7 : hkB4Lo && hook >= hkB4Lo && hook < hkB4Hi ? 4 : hkB3Lo && hook >= hkB3Lo && hook < hkB3Hi ? 3 : -1;
		return bank == (want < 0 ? kGameBank : want);
	};
	// (PN_TWO_SCREENS) spr_draw7's stores past a sprite's place, B's panel unlike A's when shown
	const uint16_t sprPlace = symbol(dir, "spr_draw7"), sprPlaceEnd = symbol(dir, "spr_draw7_end"), sprPlaceAt = symbol(dir, "spr_draw7.drawn"),
		sdNextAt = symbol(dir, "sd_next"), pn7ffdAt = symbol(dir, "pn_7ffd");
	long sprOutside = 0, panelUnlike = 0;
	auto runTo = [&](uint16_t hook) {
		for (long n = 0; n < 50000000L; n++) {
			const uint16_t pc0 = comp->cpu->regPC;
			const long long t0 = comp->tickTotal;
			const int bank0 = comp->mem->map[0xC0].num >> 6;   // (the bank at $C000 it ran in)
			if (skipOn) {
				if (on(pc0, skRenderAt, bank0)) skNew++;
				if (on(pc0, picDrawAt, bank0)) skPic = true;
				else if (pc0 == sdLo) { skLineEnd(); skPic = false; }
				else if (skPic) {
					const uint8_t op = pc0 >= 0xC000 ? ram[bank0 * 0x4000 + (pc0 & 0x3FFF)] : memAt(pc0);
					const uint16_t sp = comp->cpu->regSP;
					if ((op == 0xC5 || op == 0xD5 || op == 0xE5 || op == 0xF5) && sp > 0x4001 && sp <= 0x5800) {
						const uint16_t v = op == 0xC5 ? comp->cpu->regBC : op == 0xD5 ? comp->cpu->regDE : op == 0xE5 ? comp->cpu->regHL : 0;   // (AF: the water's 0)
						if (sp != skSp) { skLineEnd(); skY = skRow(uint16_t(sp - 1)); }
						skLine.push_back(v == uint16_t(memAt(uint16_t(sp - 2)) | memAt(uint16_t(sp - 1)) << 8));
						skSp = uint16_t(sp - 2);
					}
				}
			}
			if (skipOn && pc0 >= sdLo && pc0 < sdHi) {   // (the rows this picture's sprites touch)
				const uint8_t op = memAt(pc0);
				const uint16_t hl = comp->cpu->regHL;
				if ((op == 0xB6 || op == 0xAE || op == 0xA6) && hl >= 0x4000 && hl < 0x5800) skTouched[1][skRow(hl)] = true;
			}
			if (sprPlace) {   // (spr_draw7: its stores to the screen in the sprite's place, none past its edges)
				static int eRow, eRows, eCol, eW;
				if (bank0 == 7 && pc0 == sprPlaceAt) { const uint16_t e = uint16_t(sprTabAt + memAt(sdNextAt) - 8); eRow = memAt(e); eRows = memAt(uint16_t(e + 1)); eCol = memAt(uint16_t(e + 2)); eW = memAt(uint16_t(e + 5)); }
				if (bank0 == 7 && pc0 >= sprPlace && pc0 < sprPlaceEnd && ram[7 * 0x4000 + (pc0 & 0x3FFF)] == 0x77) {
					const uint16_t a = comp->cpu->regHL & 0x7FFF;
					if (a >= 0x4000 && a < 0x5800) {
						const int y = ((a >> 8) & 7) | ((a >> 2) & 0x38) | ((a >> 5) & 0xC0), c = a & 31;
						if (!(y >= eRow - 1 && y <= eRow + eRows && c >= eCol - 1 && c <= eCol + (eW == 7 ? 7 : 4) && y < 160) && ++sprOutside < 6)
							std::printf("ERROR: a sprite's store past its place: SE_W %d, row %d, rows %d, column %d: row %d, column %d (frame %ld)\n", eW, eRow, eRows, eCol, y, c, long(comp->tickTotal / kFrameTicks));
					}
				}
				static uint8_t shownWas = 0;
				const uint8_t shownNow = pn7ffdAt ? memAt(pn7ffdAt) & 8 : 0;   // (none on the 48K)
				const bool toB = shownNow && !shownWas;
				shownWas = shownNow;
				if (toB) {   // (B shown from now: its panel A's)
					int bad = 0;
					for (int l = 0; l < 8; l++) for (int o = 0x80; o < 0x100; o++) bad += ram[5 * 0x4000 + 0x1000 + l * 256 + o] != ram[7 * 0x4000 + 0x1000 + l * 256 + o];
					for (int o = 0x1A80; o < 0x1B00; o++) bad += ram[5 * 0x4000 + o] != ram[7 * 0x4000 + o];
					if (bad && ++panelUnlike < 6) std::printf("ERROR: screen B's panel unlike A's at its showing: %d bytes (frame %ld)\n", bad, long(comp->tickTotal / kFrameTicks));
				}
			}
			if (on(pc0, drawLineAt, bank0) && (comp->mem->map[0xC0].num >> 6) == kGameBank) lnCnt++;
			if (sprOn && pc0 >= sdLo && pc0 < sdHi) {
				const uint8_t op = memAt(pc0);
				if (op == 0xB6 || op == 0xAE) {
					const uint8_t before = memAt(uint16_t(pc0 - 1));
					const int save = 7 + (before >= 0x78 && before <= 0x7D ? 4 : 0);
					curB++;
					if (!memAt(uint16_t(comp->cpu->regHL))) { curE++; curS += save; picSaveByte += save; }
				}
				else if (op == 0xA6) { picMask++; curB++; }   // (a mask's AND: never a store)
			}
			compExec(comp);
			if (sprOn && comp->cpu->regPC == sdOnAt) sprEntryEnd();
			if (ayJit && comp->cpu->regPC == ayFrameAt && (comp->mem->map[0xC0].num >> 6) == kGameBank) ayTimes.push_back(comp->tickTotal);
			if (std::getenv("PNSNDT")) {   // PNSNDT: ay_frame to ay_out (the sound's sums), ay_out to step_done (its registers out)
				static const uint16_t f0 = symbol(dir, "ay_frame"), o0 = symbol(dir, "ay_out"), sd = symbol(dir, "step_done");
				static long long t0 = -1, t1 = -1, n = 0, s1 = 0, s2 = 0, m1 = 0, m2 = 0; const uint16_t pc = comp->cpu->regPC;
				if (pc == f0) t0 = comp->tickTotal;
				else if (pc == o0 && t0 >= 0) t1 = comp->tickTotal;
				else if (pc == sd && t0 >= 0 && t1 >= 0) { const long long a1 = t1 - t0, a2 = comp->tickTotal - t1; s1 += a1; s2 += a2; m1 = std::max(m1, a1); m2 = std::max(m2, a2); if (++n % 3000 == 0) std::printf("the sound: its sums %lld on average (up to %lld), out %lld (up to %lld)\n", s1 / n, m1, s2 / n, m2); t0 = t1 = -1; }
			}
			if (const char *ad = std::getenv("PNAYDUMP")) {   // PNAYDUMP=file: the AY's registers 0-13 as the chip has them after each of the game's frames (step_done), its clock
				static FILE *af = std::fopen(ad, "w"); static const uint16_t sdAt = symbol(dir, "step_done");
				if (comp->cpu->regPC == sdAt && comp->ts && comp->ts->chipA) { for (int i = 0; i < 14; i++) std::fprintf(af, "%02X ", comp->ts->chipA->reg[i]); std::fprintf(af, "%.4f\n", comp->ts->chipA->frq); }
			}
			if (ihAt) {   // (the 48K's INT: irq48, ih_nest each frame; its length; the frames with none, the PC at their start)
				const uint16_t p = comp->cpu->regPC;
				if (std::getenv("PNEDGE")) {   // the rows 156-161 as the beam reads them (the 48K's: line y at 14336 + 224 y after the INT): their dots, colours
					static long long seen[6] = {}; static long hits[6] = {}, frames = 0; static bool reg = false; static long lastF = -1;
					static std::vector<std::string> keep;
					const long long t = comp->tickTotal % kFrameTicks, fr = comp->tickTotal / kFrameTicks;
					if (fr != lastF) { lastF = long(fr); frames++; for (int i = 0; i < 6; i++) seen[i] = 0; }
					for (int i = 0; i < 6; i++) {
						const int y = 156 + i; const long long ty = 14336 + 224LL * y;
						if (!seen[i] && t >= ty) { seen[i] = 1;
							const uint16_t bm = uint16_t(0x4000 | ((y & 0xC0) << 5) | ((y & 7) << 8) | ((y & 0x38) << 2)), at = uint16_t(0x5800 + (y >> 3) * 32);
							int bad = 0; std::string line; for (int c = 1; c < 31; c++) { const int b = memAt(uint16_t(bm + c)), a = memAt(uint16_t(at + c)); if (y >= 160 && b) bad = 1; if (y < 160 && (a & 0x38) == (memAt(uint16_t(0x5800 + 20 * 32 + c)) & 0x38) && b && ((a >> 3) & 7) != ((a & 7))) {} char h[8]; std::snprintf(h, sizeof h, "%02X/%02X ", b, a); line += h; }
							if (bad) { hits[i]++; if (keep.size() < 6) keep.push_back("frame " + std::to_string(fr) + " row " + std::to_string(y) + " PC " + std::to_string(comp->cpu->regPC) + ": " + line); }
						}
					}
					if (!reg) { reg = true; std::atexit([] { std::printf("PNEDGE over %ld frames: rows 160-161 with dots as the beam read them: %ld, %ld\n", frames, hits[4], hits[5]); for (auto &k : keep) std::printf("  %s\n", k.c_str()); }); }
				}
				if (std::getenv("PNBANDS")) {   // rv_draw's bands: rv_rows' calls (rows from rv_r1 to A) a picture, their rows
					static const uint16_t rr = symbol(dir, "rv_rows"), r1 = symbol(dir, "rv_r1"), pd = symbol(dir, "pic_draw"), so = symbol(dir, "spr_one");
					struct B { long hb[40] = {}, hr[200] = {}, pics = 0, bands = 0, rows = 0, spr = 0, srows = 0, curS = 0, curR = 0, maxS = 0, maxR = 0, hs[20] = {}; ~B() { if (!pics) return; std::printf("PNBANDS: %ld pictures, %.1f bands a picture (with rows), %.1f sprites (%.1f rows), %.1f rows a band\nbands a picture:", pics, double(bands) / pics, double(spr) / pics, double(srows) / pics, double(rows) / bands); for (int i = 0; i < 40; i++) if (hb[i]) std::printf(" %d: %ld", i, hb[i]); std::printf("\nthe most a picture: %ld sprites, %ld of their rows; sprites a picture:", maxS, maxR); for (int i = 0; i < 20; i++) if (hs[i]) std::printf(" %d: %ld", i, hs[i]); std::printf("\nrows a band:"); for (int i = 0; i < 200; i++) if (hr[i]) std::printf(" %d: %ld", i, hr[i]); std::printf("\n"); } };
					static B b; static int cur = -1;
					if (p == pd) { if (cur >= 0) { b.hb[cur < 39 ? cur : 39]++; if (b.curS > b.maxS) b.maxS = b.curS; if (b.curR > b.maxR) b.maxR = b.curR; b.hs[b.curS < 19 ? b.curS : 19]++; } b.curS = b.curR = 0; cur = 0; b.pics++; }
					if (p == pd) {   // the sprites on one row at once: their most a picture
						static const uint16_t st = symbol(dir, "spr_tab"); static long hov[17] = {}, rowsAt[17] = {}; static long np = 0; static bool reg = false;
						int cnt[256] = {}; for (int e = 0; e < 16; e++) { const uint16_t at = uint16_t(st + 8 * e); const int r = memAt(at), n = memAt(uint16_t(at + 1)); if (r == 0xFF) continue; for (int y = r; y < r + n && y < 256; y++) if (y >= 16 && y < 160) cnt[y]++; }
						int mx = 0; for (int y = 0; y < 256; y++) { if (cnt[y] > mx) mx = cnt[y]; rowsAt[cnt[y] < 16 ? cnt[y] : 16]++; } hov[mx]++; np++;
						if (!reg) { reg = true; std::atexit([] { std::printf("PNBANDS: the most sprites on one row, pictures:"); for (int i = 0; i < 17; i++) if (hov[i]) std::printf(" %d: %ld", i, hov[i]); std::printf("\nrows with n sprites:"); for (int i = 1; i < 17; i++) if (rowsAt[i]) std::printf(" %d: %ld", i, rowsAt[i]); std::printf("\n"); }); }
					}
					if (p == so) { b.spr++; b.srows += memAt(uint16_t(comp->cpu->regHL + 1)); b.curS++; b.curR += memAt(uint16_t(comp->cpu->regHL + 1)); }
					if (p == rr && cur >= 0) { const int n = int(comp->cpu->regA) - int(memAt(r1)); if (n > 0) { cur++; b.bands++; b.rows += n; b.hr[n < 199 ? n : 199]++; } }
				}
				{   // PNSPRT: the ticks in the sprites' code, in ih_spr's waits (its .ahead loop, rv_rows apart), in the rows ahead
					static const uint16_t s0 = symbol(dir, "spr_one"), s1 = symbol(dir, "spr_draw7_end"), d0 = symbol(dir, "spr_draw7"), w0 = symbol(dir, "ih_spr.ahead"), w1 = symbol(dir, "ih_tab"), i0 = symbol(dir, "ih_spr");
					struct T { long long spr = 0, wait = 0, calc = 0, n = 0; long long last = -1; int cat = 0; uint16_t spMin = 0xFFFF; ~T() { if (std::getenv("PNSPRT") && n) std::printf("PNSPRT over %lld frames: sprites %lld ticks a frame; SP down to %04X\n", n, spr / n, spMin); } };
					static T t; static long fr = -1;
					if (t.last >= 0) { const long long d = comp->tickTotal - t.last; if (t.cat == 1) t.spr += d; else if (t.cat == 2) t.wait += d; else if (t.cat == 3) t.calc += d; }
					if (comp->cpu->regSP >= 0x5E00 && comp->cpu->regSP < 0x6000 && comp->cpu->regSP < t.spMin) t.spMin = comp->cpu->regSP;
					static uint16_t mainMin = 0xFFFF; static long mainF = 0; static bool regm = false; if (comp->cpu->regSP >= 0x5FA0 && comp->cpu->regSP < 0x5FEC && comp->cpu->regSP < mainMin) { mainMin = comp->cpu->regSP; mainF = curFrame; }
					if (!regm) { regm = true; std::atexit([] { std::printf("PNSPRT: the main stack down to %04X (frame %ld)\n", mainMin, mainF); }); }
					t.last = comp->tickTotal; t.cat = (p >= s0 && p < s0 + 16) || (p >= d0 && p < s1) ? 1 : p >= w0 && p < w1 ? 2 : p >= i0 && p < w0 ? 3 : 0;
					const long ff = long(comp->tickTotal / kFrameTicks); if (ff != fr) { fr = ff; t.n++; }
				}
				const long f = long(comp->tickTotal / kFrameTicks);
				if (f != ihFrame) {
					if (ihFrame >= 0 && !ihSeen && ihStarted) { ihLost++; if (ihLostLog < 8) { ihLostLog++; std::printf("frame %ld: no INT taken (PC %04X at its start; the INT's frame %s, from %lld ticks before the frame)\n", ihFrame, ihPcAt, ihT0 >= 0 ? "on" : "off", ihT0 >= 0 ? ihFrame * (long long)kFrameTicks - ihT0 : 0LL); } }
					ihFrame = f; ihSeen = false; ihPcAt = p;
				}
				if (std::getenv("PNCATDBG")) { static const uint16_t c1 = symbol(dir, "m48.c1"), ca = symbol(dir, "m48.catch"), rc = symbol(dir, "rl_catch"); static const long only = std::atol(std::getenv("PNCATDBG")); if (f == only && (p == c1 || p == ca || p == rc || p == ihAt)) std::printf("  frame %ld +%lld: PC %04X B %02X imm %02X rl_line %02X\n", f, comp->tickTotal - f * (long long)kFrameTicks, p, (comp->cpu->regBC >> 8) & 0xFF, memAt(uint16_t(c1 + 1)), memAt(symbol(dir, "rl_line"))); }
				if (std::getenv("PNINTDBG") && (p == ihAt || p == ihNestAt || (comp->cpu->intrq & 1))) { static long long lastq = -1; const long long ft = comp->tickTotal - f * (long long)kFrameTicks; if (f >= std::atol(std::getenv("PNINTDBG")) - 2 && f <= std::atol(std::getenv("PNINTDBG")) + 1 && (p == ihAt || p == ihNestAt || comp->tickTotal - lastq > 100)) { std::printf("  frame %ld +%lld: %s PC %04X inten %X\n", f, ft, p == ihAt ? "irq48" : p == ihNestAt ? "ih_nest" : "intrq", p, comp->cpu->inten); } if (comp->cpu->intrq & 1) lastq = comp->tickTotal; }
				if (const char *lf = std::getenv("PNINTDBG")) { static const long fr = std::atol(lf); const long long ft = comp->tickTotal - f * (long long)kFrameTicks; if (f == fr && ft < 300) std::printf("  +%lld PC %04X inten %X intrq %X\n", ft, p, comp->cpu->inten, comp->cpu->intrq); }
				if (p == ihAt || p == ihNestAt) { ihSeen = true; ihStarted = true; if (p == ihNestAt) ihNested++; else { ihN++; ihT0 = comp->tickTotal; } }
				{   // PNIHSPR: each sprite (spr_one, the interrupts off): its real work since the INT's frame and its own vs ih_spr's guess
					static const uint16_t soAt = symbol(dir, "spr_one"), soEnd = symbol(dir, "spr_draw7.ei"), wkAt = symbol(dir, "ih_wk"), r0At = symbol(dir, "ih_row0"), lpAt = uint16_t(symbol(dir, "rv_rows.lp") + 1);
					static long long tExit = -1, tSpr = -1, lastL = 0; static long guess = 0; static long hist[2][40]; static bool on = std::getenv("PNIHSPR") != nullptr;
					static uint16_t retTo = 0;
					static long long tIn = -1; if (p == ihAt) tIn = comp->tickTotal;
					if (p == ihRetAt && tIn >= 0) { tExit = comp->tickTotal; lastL = comp->tickTotal - tIn; tIn = -1; static const uint16_t rr = uint16_t(symbol(dir, "ih_ret") + 1); retTo = uint16_t(memAt(rr) | memAt(uint16_t(rr + 1)) << 8); }
					static int sprW = 0, sprRows = 0, sprLo = 0, sprRows0 = 0, sprWk0 = 0;
					{   // (PNIHSPRDBG: rl_one's and ak_pre's lengths, by 1000s)
						static const uint16_t r1 = symbol(dir, "rl_one"), r2 = symbol(dir, "cl_done"), a1 = symbol(dir, "ak_pre"), a2 = symbol(dir, "ak_batch.p1"); static long long t1 = -1, t2 = -1; static long h1[80], h2[80]; static long long m1 = 0, m2 = 0;
						if (on) {
							if (p == r1) t1 = comp->tickTotal;
							if (p == r2 && t1 >= 0) { const long long d = comp->tickTotal - t1; h1[std::min(79LL, d / 1000)]++; m1 = std::max(m1, d); t1 = -1; }
							if (p == a1) t2 = comp->tickTotal;
							if (t2 >= 0 && (p == uint16_t(a1 + 3) || p == a2)) {}
							if (f == 5999 && p == ihAt && h1[0] + h1[1] + h1[2] + h1[3] + h1[4] + h1[5] + h1[6] + h1[7] > 0) { std::printf("rl_one by 1000s:"); for (int q = 0; q < 80; q++) if (h1[q]) std::printf(" %d: %ld", q, h1[q]); std::printf(" (up to %lld)\n", m1); h1[0] = h1[1] = h1[2] = h1[3] = h1[4] = h1[5] = h1[6] = h1[7] = 0; }
						}
					}
					static long long tAk0 = 0, tAk1 = 0, tPd = 0, tGo = 0; static int wkGo = 0, wkPd = 0;
					{   // PNIHCAL: ak_pre's ticks a row put, rv_rows' a row (no INT in them)
						static const uint16_t akA = symbol(dir, "ak_pre"), pdA = symbol(dir, "pic_draw"), cntA = symbol(dir, "ak_cnt"), rvA = symbol(dir, "rv_rows"), rvD = symbol(dir, "rv_rows.d1"), r0A = symbol(dir, "rv_r0");
						static long long ta = -1, tr = -1; static long cA = -1, cR = -1; static double akMax = 0, rvMax = 0, akSum = 0, rvSum = 0; static long akN = 0, rvN = 0; static long ihSeen0 = 0;
						if (std::getenv("PNIHCAL")) {
							if (p == akA) { ta = comp->tickTotal; cA = ihN; }
							if (p == pdA && ta >= 0) { const int n = memAt(cntA); if (n > 0 && cA == ihN) { const double v = double(comp->tickTotal - ta) / n; akMax = std::max(akMax, v); akSum += v; akN++; } ta = -1; }
							if (p == rvA) { tr = comp->tickTotal; cR = ihN; }
							if (p == rvD && tr >= 0) { const int n = memAt(uint16_t(r0A + 1)) - memAt(r0A); if (n > 0 && cR == ihN) { const double v = double(comp->tickTotal - tr) / n; if (n >= 4) { rvMax = std::max(rvMax, v); rvSum += v; rvN++; } } tr = -1; }
							if (f == 5999 && p == ihAt && !ihSeen0++) std::printf("ak_pre a row put: %.0f on average, up to %.0f; rv_rows a row: %.0f, up to %.0f\n", akSum / std::max(akN, 1L), akMax, rvSum / std::max(rvN, 1L), rvMax);
						}
					}
					{ static std::string tr; static long long last = 0; static int dumps = 0; if (on && std::getenv("PNIHTRACE") && dumps < 3) { if (p == ihRetAt) { tr.clear(); last = 0; } else if (tExit > 0 && comp->tickTotal - tExit < 14000 && comp->tickTotal - last > 300) { char b[16]; std::snprintf(b, sizeof b, " %04X", p); tr += b; last = comp->tickTotal; } static const uint16_t g0 = symbol(dir, "m48.go"); if (p == g0 && comp->tickTotal - tExit > 4000 && (!std::getenv("PNIHSPRF") || f == std::atol(std::getenv("PNIHSPRF")))) { std::printf("trace to .go (%lld):%s\n", comp->tickTotal - tExit, tr.c_str()); dumps++; } } } { static const uint16_t ak0 = symbol(dir, "ak_pre"), pd0 = symbol(dir, "pic_draw"), go0 = symbol(dir, "m48.go"); if (p == ak0) tAk0 = comp->tickTotal; if (p == go0) { tGo = comp->tickTotal; wkGo = memAt(wkAt) | memAt(uint16_t(wkAt + 1)) << 8; } if (p == pd0) wkPd = memAt(wkAt) | memAt(uint16_t(wkAt + 1)) << 8; if (p == pd0) { tPd = comp->tickTotal; tAk1 = tPd; } }
					if (on && soAt && p == soAt) { tSpr = comp->tickTotal; const uint16_t hl = uint16_t(comp->cpu->regHL); sprRows = memAt(uint16_t(hl + 1)); sprW = memAt(uint16_t(hl + 5)); sprLo = memAt(uint16_t(hl + 3)); sprRows0 = uint8_t(memAt(lpAt) - memAt(r0At)); sprWk0 = memAt(wkAt) | memAt(uint16_t(wkAt + 1)) << 8; guess = (uint8_t(memAt(lpAt) - memAt(r0At)) * 37 + (memAt(wkAt) | memAt(uint16_t(wkAt + 1)) << 8)) * 16; guess += (memAt(uint16_t(hl + 1)) * 10 + 43) * 16; }
					if (on && soAt && p == soEnd && tSpr >= 0) {
						const long long real = comp->tickTotal - tExit, d = comp->tickTotal - tSpr;
						const long err = long(real - guess);
						if (err > 8000 && std::getenv("PNIHSPRDBG")) { static int n = 0; static const long only = std::getenv("PNIHSPRF") ? std::atol(std::getenv("PNIHSPRF")) : -1; if (only >= 0 ? f == only : n++ < 12) std::printf("frame %ld: sprite at %lld after the INT's frame (guess %ld: rows %d, wk %d), its own %lld; wk %d, %d; READY seen at %lld, ak_pre at %lld-%lld, pic_draw at %lld, the picture's first sprite? %d, the INT's frame back to %04X\n", f, tSpr - tExit, guess, sprRows0, sprWk0, d, wkGo, wkPd, tGo - tExit, tAk0 - tExit, tAk1 - tExit, tPd - tExit, int(tPd > tExit), retTo); }
						hist[0][std::min(39L, std::max(0L, (err + 40000) / 2000))]++;
						if (std::getenv("PNIHSPRLOG")) { static FILE *lf = std::fopen(std::getenv("PNIHSPRLOG"), "w"); std::fprintf(lf, "%d %d %d %lld\n", sprW, sprRows, sprLo, d); }
						if (real > kFrameTicks - lastL - 500) std::printf("frame %ld: a sprite till %lld after the INT's frame (its %lld long, the frame %lld; guessed %ld)\n", f, real, d, lastL, guess);
						tSpr = -1;
					}
					if (on && f == 19999 && p == ihAt) { std::printf("real - guess, by 2000s from -40000:"); for (int q = 0; q < 40; q++) if (hist[0][q]) std::printf(" %d: %ld", q * 2000 - 40000, hist[0][q]); std::printf("\n"); }
				}
				if (p == ihAt) {   // (its return address: in the sprites' code, SP on their pictures: those spoilt)
					static const uint16_t s0 = symbol(dir, "spr_draw7"), s1 = symbol(dir, "spr_draw7_end");
					const uint16_t sp = comp->cpu->regSP, ret = uint16_t(memAt(sp) | memAt(uint16_t(sp + 1)) << 8);
					static const uint16_t coStk = symbol(dir, "CO_STK"), coLst = symbol(dir, "CO_LST");
				if (s0 && ret >= s0 && ret < s1 && (sp + 2 < 0x5E00 || sp + 2 > 0x6000) && !(coStk && sp + 2 >= coStk && sp + 2 <= coLst)) { ihInSpr++; if (ihInSpr <= 5) std::printf("frame %ld: the INT in the sprites' code (%04X, SP %04X)\n", f, ret, sp + 2); }
				}
				{ static const uint16_t cdAt = symbol(dir, "cl_done"), dsAt = symbol(dir, "display_done"); if (p == cdAt && ihT0 >= 0) ihLines++; if (p == dsAt && ihT0 >= 0) ihLines += 100; static const uint16_t frAt = symbol(dir, "finish_reset"), icAt = symbol(dir, "img_clear"); if (ihT0 >= 0 && (p == frAt || p == icAt)) ihLines += p == frAt ? 1000 : 10000; }
				if (p == ihRetAt && ihT0 >= 0 && std::getenv("PNIHLONG") && comp->tickTotal - ihT0 >= std::atol(std::getenv("PNIHLONG"))) { static const uint16_t gbAt = symbol(dir, "gf_busy"), prAt = symbol(dir, "pn_rest"), ppAt = symbol(dir, "pic_phase"); std::printf("the INT's frame %ld: %lld ticks, busy %d, lines %ld, pn_rest %d, pic_phase %d\n", f, comp->tickTotal - ihT0, memAt(gbAt), ihLines, memAt(prAt), memAt(ppAt)); }
				if (p == ihAt) ihLines = 0;
				if (p == ihRetAt && ihT0 >= 0) { const long long d = comp->tickTotal - ihT0; ihSum += d; ihMax = std::max(ihMax, d); ihHist[std::min<long long>(d / 5000, 15)]++; ihT0 = -1; }
			}
			if (sndOn) {
				if (comp->cpu->regPC == ayFrameAt && sndT0 < 0 && (comp->mem->map[0xC0].num >> 6) == kGameBank) {   // (bank 0's)
					uint8_t now[8];
					for (int i = 0; i < 8; i++) now[i] = memAt(uint16_t(pokeyAt + i));
					sndSame = !std::memcmp(now, sndLast, 8);
					std::memcpy(sndLast, now, 8);
					sndT0 = comp->tickTotal;
				}
				else if (comp->cpu->regPC == stepDoneAt && sndT0 >= 0) {
					const long long d = comp->tickTotal - sndT0;
					sndN++; sndTicks += d;
					if (sndSame) { sndSameN++; sndSameTicks += d; }
					sndT0 = -1;
				}
			}
			if (profPath) prof[pc0 + (pc0 >= 0xC000 ? bank0 * 0x10000 : 0)] += comp->tickTotal - t0;
			if (framesFile || frameProfPath) {
				const long fr = long(t0 / kFrameTicks);
				if (fr != frameAt) {
					if (frameAt >= 0) {
						if (framesFile) {
							std::fprintf(framesFile, "%lld %lld %d %d", frameWork, frameRing, framePics, frameCycles);
							for (int &c : frCount) { std::fprintf(framesFile, " %d", c); c = 0; }
							std::fprintf(framesFile, "\n");
						}
						const int w = frameWork >= heavyAt;
						const bool from = frameAt >= frameFrom;
						if (from) fpN[w]++;
						for (int i : fpTouched) { if (from) fpSum[w][i] += fpCur[i]; fpCur[i] = 0; }
						fpTouched.clear();
					}
					frameAt = fr;
					frameWork = frameRing = 0;
					framePics = frameCycles = 0;
				}
				if (!comp->cpu->flgHALT && !(bank0 == kGameBank && pc0 >= waitLo && pc0 < waitHi && waitLo)) {
					const long long d = comp->tickTotal - t0;
					frameWork += d;
					if (pc0 >= frRingLo && pc0 < frRingHi) frameRing += d;
					if (on(pc0, frPicAt, bank0)) framePics++;
					if (on(pc0, frCycleAt, bank0)) frameCycles++;
					for (size_t k = 0; k < frCountAt.size(); k++)
						if (pc0 == frCountAt[k].first && (frCountAt[k].second < 0 || pc0 < 0xC000 || bank0 == frCountAt[k].second)) frCount[k]++;
					if (frameProfPath) {
						const int i = pc0 + (pc0 >= 0xC000 ? bank0 * 0x10000 : 0);
						if (!fpCur[i]) fpTouched.push_back(i);
						fpCur[i] += d;
					}
				}
			}
			if ((slowPath || overFile) && !comp->cpu->flgHALT) {
				const int i = pc0 + (pc0 >= 0xC000 ? bank0 * 0x10000 : 0);
				if (!slowCur[i]) slowTouched.push_back(i);
				slowCur[i] += comp->tickTotal - t0;
				if (phaseOn) {
					if (on(pc0, gfaAt, bank0)) phase = phA++ ? 5 : 1;
					else if (on(pc0, phWaitAt, bank0)) phase = 2;
					else if (on(pc0, gfbAt, bank0)) phase = phB++ ? 6 : 3;
					else if (on(pc0, gfcAt, bank0) && phA) phase = 4;
					else if (on(pc0, picStartAt, bank0)) phase = 7;
					const int j = i + phase * 0x80000;
					if (!phCur[j]) phTouched.push_back(j);
					phCur[j] += comp->tickTotal - t0;
				}
			}
			const uint16_t pc = comp->cpu->regPC;
			const int bankNow = comp->mem->map[0xC0].num >> 6;
			if (g_spLow && curFrame > 30) { const uint16_t sp = comp->cpu->regSP; if (sp >= (std::getenv("PNSPFROM") ? uint16_t(std::strtol(std::getenv("PNSPFROM"), nullptr, 16)) : 0x5C00) && sp < g_spLow) g_spLow = sp; }   // (PNSPLOW: the stack's lowest)
			// (the INT's return to a hook is not a second visit: an INT that came just as the
			// program got there)
			static const uint16_t ihRetAt = symbol(dir, "ih_ret");   // (the 48K's irq48: back by its JP ih_ret)
			const bool fromInt = (pc0 >= irqAt && pc0 < irqAt + 32) || (pc0 >= irqCopyAt && pc0 < irqCopyAt + 32) || (ihRetAt && pc0 == ihRetAt);
			if (fromInt && pc != cycleAt) continue;   // (the cycle's end: always from the INT)
			if (beamFile) {
				const long long t = comp->tickTotal;
				auto rowEnd = [&] { if (beamRow >= 0) beamW.push_back({beamRow, 1, beamRowT - beamT0, t - beamT0, false}); beamRow = -1; };
				auto sprEnd = [&] { if (beamSprT >= 0 && beamSprRows > 0) beamW.push_back({beamSprRow, beamSprRows, beamSprT - beamT0, t - beamT0, true}); beamSprT = -1; };
				if (pc == 0x5C5C && beamT0 < 0) beamIntT = t;   // (INT_AT: the INT's JP)
				if (on(pc, waitAt, bankNow)) beamPadT = t;
				if (on(pc, picDrawAt, bankNow)) { beamSpr = int(comp->cpu->regBC & 0xFF); beamPad = int(t - beamPadT); beamW.clear(); beamT0 = t; beamS = int(t - beamIntT); beamW.push_back({0, 1, 0, 0, false}); }
				else if (beamT0 >= 0 && pc >= ppRowsAt && pc < ppRowsAt + 8 * 160 && (pc - ppRowsAt) % 8 == 0) { rowEnd(); beamRow = (pc - ppRowsAt) / 8; beamRowT = t; }
				else if (beamT0 >= 0 && on(pc, ppEndAt, bankNow)) rowEnd();
				else if (beamT0 >= 0 && on(pc, sdEntryAt, bankNow)) {
					sprEnd();
					const uint16_t e = uint16_t(comp->cpu->regHL);
					if (memAt(e) != 0xFF) { beamSprRow = memAt(e); beamSprRows = memAt(uint16_t(e + 1)); beamSprT = t; }
				}
				else if (beamT0 >= 0 && on(pc, sdRetAt, bankNow)) {
					sprEnd();
					std::fprintf(beamFile, "P %d %d %d %d %d\n", curFrame, beamS, beamPad, beamSpr, ram[kGameBank * 0x4000 + (gfOneAt & 0x3FFF)]);   // (its cycle: of 1 or not; bank 0's)
					for (const BeamW &w : beamW) std::fprintf(beamFile, "%c %d %d %lld %lld\n", w.spr ? 'S' : 'R', w.row, w.rows, w.a, w.b);
					beamT0 = -1;
				}
			}
			if (static FILE *segFile = std::getenv("PNLSEG") ? std::fopen(std::getenv("PNLSEG"), "w") : nullptr; segFile) {
				// PNLSEG=file: a cycle's work before its picture by part, from the INT (the cycle's
				// start): gf_c, gf_a, display, display_done, gf_b, pic_start, the wait, the picture's sprites
				static const uint16_t marks[7] = {symbol(dir, "gf_c"), symbol(dir, "gf_a"), symbol(dir, "display"), symbol(dir, "display_done"), symbol(dir, "gf_b"), symbol(dir, "pic_start"), symbol(dir, "main_frame.wait")};
				static const uint16_t cycAt = symbol(dir, "main_frame.cycle"), pdAt = symbol(dir, "pic_draw");
				static long long seg0 = -1, segT[7];
				static int segSeen = 0, segN[4];
				static const uint16_t cnt[4] = {symbol(dir, "render_line"), symbol(dir, "ds_obj"), symbol(dir, "draw_line"), symbol(dir, "pk_noise")};
				if (on(pc, cycAt, bankNow)) { seg0 = comp->tickTotal; segSeen = 0; for (int &x : segN) x = 0; }
				else if (seg0 >= 0) {
					for (int k = 0; k < 4; k++) if (pc == cnt[k]) segN[k]++;
					// (PNLSYM=file: gf_b's ticks by routine, the nearest label before the PC)
					static FILE *symOut = std::getenv("PNLSYM") ? std::fopen(std::getenv("PNLSYM"), "w") : nullptr;
					static std::vector<std::pair<uint16_t, std::string>> syms;
					static std::map<int, long long> symT;
					if (symOut && syms.empty()) {
						FILE *sf = std::fopen((dir + symFile).c_str(), "r"); char ln[256];
						while (sf && std::fgets(ln, sizeof ln, sf)) { const char *x = std::strstr(ln, ": EQU 0x"); if (!x || std::strchr(ln, '.') < x && std::strchr(ln, '.')) continue; std::string nm(ln, x - ln); if (nm.empty() || isupper((unsigned char)nm[0])) continue; syms.push_back({uint16_t(std::strtoul(x + 8, nullptr, 16)), nm}); }
						if (sf) std::fclose(sf);
						std::sort(syms.begin(), syms.end());
					}
					static const bool symAll = std::getenv("PNLSYMALL") != nullptr;   // (PNLSYMALL: the whole work before the wait)
					if (symOut && (symAll ? (segSeen & 1) && !(segSeen & (1 << 6)) : (segSeen & (1 << 4)) && !(segSeen & (1 << 5)))) {
						auto it = std::upper_bound(syms.begin(), syms.end(), std::make_pair(pc0, std::string("\xff")));
						if (it != syms.begin()) symT[int(std::prev(it) - syms.begin())] += comp->tickTotal - t0;
					}
					if (symOut && on(pc, pdAt, bankNow)) {
						std::fprintf(symOut, "%d", curFrame);
						for (auto &kv : symT) std::fprintf(symOut, " %s:%lld", syms[size_t(kv.first)].second.c_str(), kv.second);
						std::fprintf(symOut, "\n"); symT.clear();
					}
					for (int k = 0; k < 7; k++) if (pc == marks[k] && !(segSeen & (1 << k))) { segSeen |= 1 << k; segT[k] = comp->tickTotal - seg0; }
					if (on(pc, pdAt, bankNow)) {
						std::fprintf(segFile, "%d %d", curFrame, int(comp->cpu->regBC & 0xFF));
						for (int k = 0; k < 7; k++) std::fprintf(segFile, " %lld", (segSeen & (1 << k)) ? segT[k] : -1LL);
						std::fprintf(segFile, " %lld %d %d %d %d %d\n", comp->tickTotal - seg0, ram[kGameBank * 0x4000 + (gfOneAt & 0x3FFF)], segN[0], segN[1], segN[2], segN[3]);
						seg0 = -1;
					}
				}
			}
			if (!comp->cpu->flgHALT) { busyTicks += comp->tickTotal - t0; cycWork += comp->tickTotal - t0; }
			if (cycFile) {   // (PNCYC) the wait before the picture is not work
				if (on(pc, waitAt, bankNow)) cycWaitT = comp->tickTotal;
				else if (on(pc, picDrawAt, bankNow) && cycWaitT >= 0) { cycWork -= comp->tickTotal - cycWaitT; cycWait += comp->tickTotal - cycWaitT; cycWaitT = -1; }
			}
			if (pc == shownHook) {   // a picture drawn
				if (firstShown < 0) firstShown = comp->tickTotal;
				lastShown = comp->tickTotal;
				pictures++;
			}
			if (on(pc, cycleAt, bankNow)) {   // a cycle's end (the INT its HALT waited for): its frames
				const long long t = comp->tickTotal;
				const int k = lastCycle >= 0 ? int((t - lastCycle + kFrameTicks / 2) / kFrameTicks) : 0;
				if (lastCycle >= 0) tvFrames[std::min(k, 15)]++;
				if (sprOn && lastCycle >= 0) {
					sprEntryEnd();
					const int w = k > 2;
					spB[w] += picB; spE[w] += picE; spN[w] += picN; spCleanN[w] += picCleanN; spSave[w] += picSave; spSaveByte[w] += picSaveByte; spMask[w] += picMask;
					std::printf("SPR %d %d %lld %lld %lld %lld %lld %lld\n", curFrame, k, picB, picE, picN, picCleanN, picSave, picSaveByte);
				}
				picB = picE = picN = picCleanN = picSave = picSaveByte = picMask = 0;
				if (skipOn) {
					skLineEnd(); skPic = false;
					if (lastCycle >= 0) {
						std::printf("SKIP %d %d %lld %lld %lld %lld %lld %d %lld %lld %d", curFrame, k, skLines, skLinesNone, skWords, skSame, skSave, skNew, skModW, skModR, skDirty);
						for (long long h : skHist) std::printf(" %lld", h);
						std::printf("\n");
					}
					for (long long &h : skHist) h = 0;
					skNew = 0; skModW = skModR = 0; skDirty = 0;
					std::memcpy(skTouched[0], skTouched[1], sizeof skTouched[0]);
					std::memset(skTouched[1], 0, sizeof skTouched[1]);
					skLines = skLinesNone = skWords = skSame = skSave = 0;
				}
				if (sndOn && lastCycle >= 0) std::printf("SND %d %d %lld %lld %lld %lld\n", curFrame, k, sndN, sndSameN, sndTicks, sndSameTicks);
				sndN = sndSameN = sndTicks = sndSameTicks = 0;
				if ((slowPath || overFile) && lastCycle >= 0) {
					static const int longer = std::getenv("PNLONG") ? std::atoi(std::getenv("PNLONG")) : 2;
					const int w = k > longer;
					slowN[w]++;
					for (int k2 = 0; k2 < 16; k2++) { sprSum[w][k2][0] += sprCur[k2][0]; sprSum[w][k2][1] += sprCur[k2][1]; }
					static long cn = 0;   // (PNOVLO, PNOVHI: the pictures cn of them too, the longer or
					cn++;                 // not, numbered by their count)
					static const char *ovLo = std::getenv("PNOVLO");
					static const long lo = ovLo ? std::atol(ovLo) : 0, hi = std::getenv("PNOVHI") ? std::atol(std::getenv("PNOVHI")) : -1;
					if (overFile && (w || (cn >= lo && cn <= hi))) {   // this picture's frames, at each address
						std::fprintf(overFile, "picture %ld %d", ovLo ? cn : long(curFrame), k);
						for (int k2 = 0; k2 < 16; k2++) std::fprintf(overFile, " %ld", sprCur[k2][0]);   // the sprites by kind: entries, rows
						for (int k2 = 0; k2 < 16; k2++) std::fprintf(overFile, " %ld", sprCur[k2][1]);
						std::fprintf(overFile, " %ld\n", lnCnt);
						if (phaseOn) for (int j : phTouched) std::fprintf(overFile, "%05X %lld %d\n", j % 0x80000, phCur[j], j / 0x80000);
						else for (int i : slowTouched) std::fprintf(overFile, "%05X %lld\n", i, slowCur[i]);
					}
					if (phaseOn) { for (int j : phTouched) phCur[j] = 0; phTouched.clear(); phase = 0; phA = phB = 0; }
					for (int i : slowTouched) { slowSum[w][i] += slowCur[i]; slowCur[i] = 0; }
					slowTouched.clear();
				}
				if (cycFile && lastCycle >= 0) std::fprintf(cycFile, "%ld %d %lld %lld\n", cycN, k, cycWork, cycWait);
				cycN++; cycWork = 0; cycWaitT = -1; cycWait = 0;
				lastCycle = t; lnCnt = 0;
			}
			if (pc == lineHook) linesNow++;
			if (on(pc, clDoneAt, bankNow) || on(pc, imgClearAt, bankNow) || on(pc, ppEndAt, bankNow) || (rvBandAt && on(pc, rvBandAt, bankNow))) checkSlots(pc);
			if (spanA) {   // PNSPAN=a,b: the ticks from the INT to a, from a to the next b (min, average, max)
				static long long intT = -1, tA = -1;
				const long long t = comp->tickTotal;
				if (on(pc, irqAt, bankNow) || (ihAt && pc == ihAt)) intT = t;   // (the 48K's INT: irq48)
				if (on(pc, spanA, bankNow) && intT >= 0) { tA = t; const long long d = t - intT; spanIA[0] = std::min(spanIA[0], d); spanIA[1] += d; spanIA[2] = std::max(spanIA[2], d); }
				if (on(pc, spanB, bankNow) && tA >= 0) { const long long d = t - tA; spanAB[0] = std::min(spanAB[0], d); spanAB[1] += d; spanAB[2] = std::max(spanAB[2], d); spanN++; tA = -1; }
			}
			if (std::getenv("PNSPR") && sdDrawnAt) {   // PNSPR=1: spr_draw7's time by the sprite's kind (from .drawn to the
				// next .entry or .ei), its calls' own (the rest of them), rv_draw's lists' (its start to its first band)
				static long long tCall = -1, tEnt = -1, tRv = -1; static int kind = -1, rows = 0; static bool rowSeen = false;
				static std::vector<uint16_t> rowAt;   // the rows' code's starts: the setup before the first
				if (rowAt.empty()) { for (const char *n : { "or", "xor", "d" }) for (int k = 0; k < 8; k++) rowAt.push_back(symbol(dir, ("spr_draw7." + std::string(n) + std::to_string(k)).c_str()));
					for (const char *n : { "w6", "rb", "tkr", "tkl" }) rowAt.push_back(symbol(dir, ("spr_draw7." + std::string(n)).c_str())); }
				if (tEnt >= 0 && !rowSeen) for (uint16_t a : rowAt) if (a && on(pc, a, bankNow)) { rowSeen = true; sprKindSet[kind] += comp->tickTotal - tEnt; break; }
				const long long t = comp->tickTotal;
				auto endEntry = [&]() { if (tEnt >= 0) { sprKindT[kind] += t - tEnt; sprKindN[kind]++; sprKindRows[kind] += rows; sprCallOwn -= t - tEnt; tEnt = -1; } };
				if (on(pc, sdStartAt, bankNow)) { tCall = t; sprCalls++; }
				if (on(pc, sdEntry7At, bankNow) || on(pc, sdEiAt, bankNow)) endEntry();
				if (on(pc, sdDrawnAt, bankNow)) {
					const uint16_t e = comp->cpu->regHL;
					const int w = memAt(uint16_t(e + 5)), hi = memAt(uint16_t(e + 7));   // (SE_W, SE_PTR's high)
					rows = memAt(uint16_t(e + 1));
					kind = w == 2 ? 0 : w == 5 ? 1 : hi >= 0x80 ? 2 : 3 + std::min(w, 6);
					tEnt = t; rowSeen = false;
				}
				if (on(pc, sdEndAt, bankNow) && tCall >= 0) { sprCallOwn += t - tCall; tCall = -1; }
				if (on(pc, rvDrawAt, bankNow)) tRv = t;
				if (on(pc, rvStartAt, bankNow) && tRv >= 0) { sprListT += t - tRv; sprLists++; tRv = -1; }
			}
			if (rvStartAt) {   // the 48K's beam: each band's rows (rv_r0 to rv_r1) written from its start to its sprites'; a
				// row's done once the sprites over it are (each sprite drawn after the band its last row is in); the
				// beam (row r from row0 + line r ticks after the INT, 128 of them) not on it in between
				static const int rvR1Fixed = symbol(dir, "rv_r1") ? 0 : int(symbol(dir, "RV_BAND"));   // (fixed bands: RV_BAND rows)
				static long long intT = -1, ta[200], tr[200], te[200]; static int r0s[200], r1s[200]; static int nb = 0;
				// the screen's row 0 after the INT, a line: the core's layout (res/layouts.conf: the border's,
				// the blank's less the INT's place, two dots a tick)
				static const long long row0 = kZx48 ? 14340 : kZx128 ? 14366 : !std::strcmp(kCore, "Pentagon") ? 17987 : 14340;
				static const long long line = kZx128 ? 228 : 224, frame = kFrameTicks;
				const long long t = comp->tickTotal;
				if (on(pc, irqAt, bankNow) || (ihAt && pc == ihAt)) intT = t;   // (the 48K's INT: irq48)
				static long long sprDone[16]; static int sprCur = -1;   // each sprite's end (spr_draw7: .drawn to .entry or .ei)
				if (on(pc, picDrawAt, bankNow)) { nb = 0; for (long long &d : sprDone) d = -1; sprCur = -1; }
				if ((on(pc, sdEntry7At, bankNow) || on(pc, sdEiAt, bankNow)) && sprCur >= 0) { sprDone[sprCur] = t; sprCur = -1; }
				if (on(pc, sdDrawnAt, bankNow)) sprCur = (comp->cpu->regHL & 0xFF) / 8;
				// (the 48K's: each row's own end, rv_rows.r1: a sprite flickers if the beam shows one of its rows between the
				// row's river and the sprite)
				static const uint16_t r1At = symbol(dir, "rv_rows.row"), lpAt1 = uint16_t(symbol(dir, "rv_rows.lp") + 1), rdTopAt1 = symbol(dir, "rd_top");
				static long long rowT[160]; static long long anyInt = -1;
				if (on(pc, picDrawAt, bankNow)) for (long long &d : rowT) d = -1;
				if (intT >= 0) anyInt = intT;
				if (r1At && pc == r1At) { const int r = uint8_t((symbol(dir, "rv_ln") ? (comp->cpu->regDEa & 0xFF) : memAt(lpAt1)) - 1 - memAt(rdTopAt1)); if (r < 160) rowT[r] = t; }   // (rv_ln: the line in E', the other registers')
				// (co_run's: each row's sprites done at their co_yield, co_done there: co_y)
				static const uint16_t cyAt = symbol(dir, "co_yield"), cdAt = symbol(dir, "co_done"), coYAt = symbol(dir, "co_run.y") + 1, coY1At = symbol(dir, "co_y1");   // (co_y1: 2 rows at a time, its second)
				static long long rowS[160];
				if (on(pc, picDrawAt, bankNow)) for (long long &d : rowS) d = -1;
				if (cyAt && (pc == cyAt || pc == cdAt)) { const int r = coY1At ? memAt(coY1At) - 1 : memAt(coYAt); for (int k = 0; k < (coY1At || std::getenv("PNCO2") ? 2 : 1); k++) if (r + k < 160) rowS[r + k] = t; }
				if (r1At && on(pc, ppEndAt, bankNow) && anyInt >= 0) {
					bool any = false;
					for (int k = 0; k < 16; k++) {
						const uint16_t e = uint16_t(sprTabAt + 8 * k);
						const int row = memAt(e), rows = memAt(uint16_t(e + 1));
						if (row == 0xFF || !rows || sprDone[k] < 0) continue;
						flkSprites++;
						bool f = false;
						for (int r = row; r <= std::min(row + rows - 1, 159); r++) {
							if (rowT[r] < 0) continue;
							flkRowsAll++;
							long long q = anyInt + row0 + line * r;
							while (q > rowT[r]) q -= frame;
							while (q <= rowT[r]) q += frame;   // the beam's first time on it after its river
							const long long dn = cyAt && rowS[r] >= 0 ? rowS[r] : sprDone[k];
							if (q < dn) { flkRows++; if (f) continue; f = true; long long i = anyInt; while (i > rowT[r]) i -= frame; i += frame; if (i < dn) flkInt++; }
						}
						if (f) { flkBad++; any = true; }
					}
					flkPics++; if (any) flkPicsBad++;
				}
				if (on(pc, rvStartAt, bankNow) && nb < 200) ta[nb] = t;
				if (on(pc, rvBandAt, bankNow) && nb < 200) { tr[nb] = t; r0s[nb] = memAt(rvR0At); r1s[nb] = rvR1Fixed ? std::min(r0s[nb] + rvR1Fixed, 160) : memAt(uint16_t(rvR0At + 1)); }
				if (on(pc, rvBendAt, bankNow) && nb < 200) te[nb++] = t;
				if (on(pc, ppEndAt, bankNow) && nb > 0 && intT >= 0) {
					bmPics++;
					long long w0[160], s[160];
					for (int b = 0; b < nb; b++) {
						const int n = r1s[b] - r0s[b];
						bmRowSum += double(tr[b] - ta[b]); bmSprSum += double(te[b] - tr[b]); bmRowN += n;
						if (n > 0) bmRowMax = std::max(bmRowMax, (tr[b] - ta[b]) / n);
						for (int r = r0s[b]; r < r1s[b] && r < 160; r++) { w0[r] = ta[b] + (tr[b] - ta[b]) * (r - r0s[b]) / std::max(n, 1); s[r] = ta[b] + (tr[b] - ta[b]) * (r + 1 - r0s[b]) / std::max(n, 1); }
					}
					for (int k = 0; k < 16; k++) {   // each sprite on: its rows done once its band's sprites are
						const uint16_t e = uint16_t(sprTabAt + 8 * k);
						const int row = memAt(e), rows = memAt(uint16_t(e + 1));
						if (row == 0xFF || !rows) continue;
						const int last = std::min(row + rows - 1, 159);
						int b = 0; while (b < nb - 1 && r1s[b] <= last) b++;
						const long long done = sprDone[k] >= 0 ? sprDone[k] : te[b];
						for (int r = std::max(row - 1, 0); r <= last; r++) s[r] = std::max(s[r], done);
					}
					bool bad = false, tear = false; int firstF = -1;
					static const int rvTop = symbol(dir, "RV_TOP");
					for (int r = rvTop; r < 160; r++) {
						long long p = intT + row0 + line * r;
						while (p + 128 <= w0[r]) p += frame;
						if (p <= s[r] && !bad) { bad = true; if (bmBadFrame < 0) { bmBadFrame = curFrame; bmBadRow = r; } }
						if (p <= s[r] && std::getenv("PNBMDBG") && bmBadFrame == curFrame && r == bmBadRow) { std::printf("bad row %d: w0 %lld s %lld p %lld (from the INT); bands:", r, w0[r] - intT, s[r] - intT, p - intT); for (int b = 0; b < nb; b++) std::printf(" [%d-%d %lld %lld %lld]", r0s[b], r1s[b], ta[b] - intT, tr[b] - intT, te[b] - intT); std::printf("\n"); }
						while (p < s[r]) p += frame;
						const int f = int((p - intT) / frame);
						if (firstF < 0) firstF = f;
						else if (f != firstF && !tear) { tear = true; bmTear++; bmTearRowSum += r; if (bmTearFrame < 0) { bmTearFrame = curFrame; bmTearRow = r; } }
					}
					if (bad) bmBad++;
					bmFromMin = std::min(bmFromMin, ta[0] - intT); bmFromMax = std::max(bmFromMax, ta[0] - intT);
					if (std::getenv("PNSTART")) { static long hs[64], hn = 0; hs[std::min((ta[0] - intT) / 1000, 63LL)]++; if (++hn % 1000 == 0) { std::printf("PNSTART (the first row's start, by 1000s):"); for (int q = 0; q < 64; q++) if (hs[q]) std::printf(" %d:%ld", q, hs[q]); std::printf("\n"); } }
					long long endT = te[nb - 1]; for (long long d : sprDone) endT = std::max(endT, d);
					bmLenMax = std::max(bmLenMax, endT - ta[0]); bmLenSum += double(endT - ta[0]);
					bmBands += nb;
					nb = 0;
				}
			}
			if (const char *bp = std::getenv("PNBORDER")) {   // PNBORDER=file: T on (tm_show), each change of the border's colour: its tick, the colour; the INTs ("I tick")
				static FILE *bf = std::fopen(bp, "w"); static int last = -1; static const uint16_t tmAt = symbol(dir, "tm_show"), irqB = symbol(dir, "irq");
				if (tmAt) memWr(comp->mem, tmAt, 1);
				if (comp->vid->brdcol != last) { last = comp->vid->brdcol; std::fprintf(bf, "%lld %d\n", comp->tickTotal, last); }
				if (on(pc, irqB, bankNow)) std::fprintf(bf, "I %lld\n", comp->tickTotal);
			}
			if (std::getenv("PNCODBG")) { static const uint16_t cr = symbol(dir, "co_resume"), cs = symbol(dir, "co_start"), cy = symbol(dir, "co_yield"), cd = symbol(dir, "co_done"), crn = symbol(dir, "co_run"); static int rep = 0; const long fa = std::atol(std::getenv("PNCODBG"));
				if (curFrame >= fa && rep < 200 && (pc == cr || pc == cs || pc == cy || pc == cd || pc == crn)) { rep++; std::printf("  f%d %s HL %04X DE %04X SP %04X co_y %d act %d nx %02X sp0 %04X sp1 %04X sp2 %04X sp3 %04X\n", curFrame, pc == cr ? "resume" : pc == cs ? "start" : pc == cy ? "yield" : pc == cd ? "done" : "RUN", comp->cpu->regHL, comp->cpu->regDE, comp->cpu->regSP, readZ80(comp, symbol(dir, "co_run.y") + 1), readZ80(comp, symbol(dir, "co_act")), readZ80(comp, symbol(dir, "co_nx")), readZ80(comp, 0x64E0) | readZ80(comp, 0x64E1) << 8, readZ80(comp, 0x64E2) | readZ80(comp, 0x64E3) << 8, readZ80(comp, 0x64E4) | readZ80(comp, 0x64E5) << 8, readZ80(comp, 0x64E6) | readZ80(comp, 0x64E7) << 8); } }
			if (const char *ic = std::getenv("PNINCL")) {   // ticks a picture inside each named call (from its entry till SP above it: returned), and in the lines' code (rv_rows' jp (hl) to .row)
				struct C { uint16_t a; std::string n; long long t = 0, from = -1, k = 0; uint16_t sp = 0; }; static std::vector<C> cs; static long pics = 0; static bool init = false; static long long lineT = 0, lineFrom = -1, last = -1;
				static uint16_t jpAt = 0, rowAt = 0;
				if (!init) { init = true; std::string all(ic); size_t i = 0; while (i < all.size()) { size_t j = all.find(',', i); if (j == std::string::npos) j = all.size(); C c; c.n = all.substr(i, j - i); c.a = symbol(dir, c.n.c_str()); cs.push_back(c); i = j + 1; }
					rowAt = symbol(dir, "rv_rows.row"); for (uint16_t a = symbol(dir, "rv_rows.lp"); a < rowAt + 80; a++) if (readZ80(comp, a) == 0xE9) { jpAt = readZ80(comp, uint16_t(a - 1)) == 0xDD ? uint16_t(a - 1) : a; break; }
					std::atexit([] { if (!pics) return; std::printf("PNINCL a picture (%ld): lines' code %lld", pics, lineT / pics); for (auto &c : cs) std::printf(", %s %lld (%.1f calls)", c.n.c_str(), c.t / pics, double(c.k) / pics); std::printf("\n"); }); }
				static const uint16_t pdr = symbol(dir, "pic_draw"); if (pc == pdr) pics++;
				const long long now = comp->tickTotal; const uint16_t sp = comp->cpu->regSP;
				if (lineFrom >= 0 && pc == rowAt) { lineT += now - lineFrom; lineFrom = -1; }
				if (pc == jpAt) lineFrom = now;
				for (auto &c : cs) { if (c.from >= 0 && sp > c.sp && pc != c.a) { c.t += now - c.from; c.from = -1; } if (c.from < 0 && pc == c.a) { c.from = now; c.sp = sp; c.k++; } }
				(void)last;
			}
			if (std::getenv("PNMISS")) {   // the 48K: the machine's frames' starts with the interrupts off (an INT missed): where (by symbol, the nearest below)
				static long long lastF = -1; static std::map<uint16_t, long> at; static bool reg = false; static std::string d; d = dir;
				const long long f = comp->tickTotal / kFrameTicks;
				if (lastF >= 0 && f != lastF && !comp->cpu->flgIFF1) at[pc]++;
				lastF = f;
				if (!reg) { reg = true; std::atexit([] { long n = 0; for (auto &e : at) n += e.second; std::printf("PNMISS: %ld frames' starts with the interrupts off\n", n); for (auto &e : at) std::printf("  %04X %ld\n", e.first, e.second); }); }
			}
			if (std::getenv("PNINTCNT")) {   // the 48K: the INTs taken, the game's frames (gf48's), the machine's frames
				static const uint16_t ia = symbol(dir, "irq48"), ga = symbol(dir, "gf48"); static long ni = 0, ng = 0; static bool reg = false; static Computer *cc = nullptr; cc = comp;
				if (pc == ia) ni++; if (pc == ga) ng++;
				if (!reg) { reg = true; std::atexit([] { std::printf("PNINTCNT: %ld INTs, %ld game's frames, %.1f machine's frames\n", ni, ng, double(cc->tickTotal) / kFrameTicks); }); }
			}
			if (const char *ip = std::getenv("PNINSIDE")) {   // ticks a picture by symbol (the nearest below the PC) while inside the named call (its entry till SP above it)
				static uint16_t ea = 0; static long long from = -1, last = -1; static uint16_t sp0 = 0; static long pics = 0; static std::map<std::string, long long> t; static std::vector<std::pair<uint16_t, std::string>> syms; static bool init = false; static std::string cur;
				if (!init) { init = true; ea = symbol(dir, ip); if (FILE *sf = std::fopen((dir + symFile).c_str(), "r")) { char line[256]; while (std::fgets(line, sizeof line, sf)) { const char *c = std::strchr(line, ':'); const char *x = std::strstr(line, "0x"); if (c && x && (std::getenv("PNINSIDELOC") || !std::memchr(line, '.', size_t(c - line))) && std::strstr(line, "EQU")) syms.push_back({uint16_t(std::strtoul(x, nullptr, 16)), std::string(line, size_t(c - line))}); } std::fclose(sf); } std::sort(syms.begin(), syms.end());
					std::atexit([] { if (!pics) return; std::vector<std::pair<long long, std::string>> v; for (auto &e : t) v.push_back({e.second, e.first}); std::sort(v.rbegin(), v.rend()); std::printf("PNINSIDE a picture (%ld):", pics); for (size_t i = 0; i < v.size() && i < 25; i++) std::printf(" %s %lld,", v[i].second.c_str(), v[i].first / pics); std::printf("\n"); }); }
				static const uint16_t pdr = symbol(dir, "pic_draw"); if (pc == pdr) pics++;
				const long long now = comp->tickTotal; const uint16_t sp = comp->cpu->regSP;
				if (from >= 0) { if (last >= 0) t[cur] += now - last; if (sp > sp0 && pc != ea) from = -1; }
				if (from < 0 && pc == ea) { from = now; sp0 = sp; }
				last = now;
				if (from >= 0) { auto it = std::upper_bound(syms.begin(), syms.end(), std::make_pair(pc, std::string("\xff"))); cur = it == syms.begin() ? "?" : (it - 1)->second; }
			}
			if (const char *ar = std::getenv("PNADDR")) {   // PNADDR=sym1:sym2: ticks a picture by the PC in [sym1, sym2) (each instruction's address)
				static uint16_t a0 = 0, a1 = 0; static std::map<uint16_t, long long> t; static long long last = -1; static int cur = -1; static long pics = 0; static bool init = false;
				if (!init) { init = true; std::string s(ar); const size_t c = s.find(':'); a0 = symbol(dir, s.substr(0, c).c_str()); a1 = symbol(dir, s.substr(c + 1).c_str());
					std::atexit([] { if (!pics) return; std::printf("PNADDR a picture (%ld):\n", pics); for (auto &e : t) if (e.second / pics >= 20) std::printf("  %04X %lld\n", e.first, e.second / pics); }); }
				static const uint16_t pdr = symbol(dir, "pic_draw"); if (pc == pdr) pics++;
				if (last >= 0 && cur >= 0) t[uint16_t(cur)] += comp->tickTotal - last;
				last = comp->tickTotal; cur = (pc >= a0 && pc < a1) ? pc : -1;
			}
			if (std::getenv("PNRING")) {   // the 48K: the ring's room: each line dropped (its code written over: cl_drop.drop), its age in lines (B - rl_line), against the oldest a picture draws (its row 159's line)
				static const uint16_t dr = symbol(dir, "cl_drop.drop"), pdr = symbol(dir, "pic_draw"), rl = symbol(dir, "rl_line"), rdt = symbol(dir, "rd_top"); static std::map<int, long> drops; static int need = 0; static long pics = 0; static bool reg = false;
				if (!reg) { reg = true; std::atexit([] { long n = 0; for (auto &e : drops) n += e.second; std::printf("PNRING: %ld pictures, the oldest line drawn %d lines old at most; %ld lines dropped, the youngest %d old;", pics, need, n, drops.empty() ? -1 : drops.begin()->first); long c = 0; for (auto &e : drops) { c += e.second; if (c * 100 >= n * 1 && c - e.second < n / 100 + 1) std::printf(" 1%%: %d,", e.first); if (c * 2 >= n && (c - e.second) * 2 < n) std::printf(" median %d,", e.first); } std::printf("\n"); }); }
				if (pc == dr) drops[uint8_t((comp->cpu->regBC >> 8) - readZ80(comp, rl))]++;
				if (pc == pdr) { pics++; const int a = uint8_t(readZ80(comp, rdt) + 159 - readZ80(comp, rl)); if (a < 200 && a > need) need = a; }
			}
			if (std::getenv("PNCHAIN")) {   // the 48K: at each picture, the river rows whose line's code ends (JP (IY)) right where the next row's line's begins; the code's lengths
				static const uint16_t pdr = symbol(dir, "pic_draw"), lnl = symbol(dir, "ln_lo"), rdt = symbol(dir, "rd_top"), clb = symbol(dir, "cl_black"); static long pics = 0, rows = 0, adj = 0, len = 0, black = 0, same = 0; static bool reg = false;
				if (!reg) { reg = true; std::atexit([] { if (pics) std::printf("PNCHAIN: %ld pictures, %ld rows: %ld (%.1f%%) the next row's code right after, the code %.1f bytes a row on average (%ld cl_black: not made yet or dropped); %ld (%.1f%%) the same code as the next row's\n", pics, rows, adj, 100. * adj / std::max(rows, 1L), double(len) / std::max(rows, 1L), black, same, 100. * same / std::max(rows, 1L)); }); }
				if (pc == pdr) {
					pics++; const uint8_t top = readZ80(comp, rdt);
					for (int r = 16; r < 160; r++) {
						const uint8_t L = uint8_t(top + r); const uint16_t a = uint16_t(readZ80(comp, uint16_t(lnl + L)) | readZ80(comp, uint16_t(lnl + 256 + L)) << 8);
						uint16_t e = a; int n = 0; while (n < 80 && !(readZ80(comp, e) == 0xFD && readZ80(comp, uint16_t(e + 1)) == 0xE9)) { e++; n++; }
						if (n >= 80) continue; e += 2; rows++; len += e - a; if (a == clb) black++;
						if (r < 159) { const uint8_t L2 = uint8_t(L + 1); const uint16_t a2 = uint16_t(readZ80(comp, uint16_t(lnl + L2)) | readZ80(comp, uint16_t(lnl + 256 + L2)) << 8); if (a2 == e) adj++; bool eq = true; for (int q = 0; q < e - a && eq; q++) eq = readZ80(comp, uint16_t(a + q)) == readZ80(comp, uint16_t(a2 + q)); if (eq) same++; }
					}
				}
			}
			if (std::getenv("PNPAGES")) {   // ticks a picture (pic_draw's) by the PC's 256-byte page
				static long long t[256] = {}, last = -1; static int cat = -1; static long pics = 0; static bool init = false;
				if (!init) { init = true; std::atexit([] { if (!pics) return; std::printf("PNPAGES a picture (%ld):\n", pics); for (int k = 0; k < 256; k++) if (t[k] / pics >= 200) std::printf("  %02X00 %lld\n", k, t[k] / pics); }); }
				static const uint16_t pdr = symbol(dir, "pic_draw"); if (pc == pdr) pics++;
				if (last >= 0 && cat >= 0) t[cat] += comp->tickTotal - last;
				last = comp->tickTotal; cat = pc >> 8;
			}
			if (const char *rg = std::getenv("PNRANGES")) {   // ticks a picture (pic_draw's) by PC: "a:b,c:d" symbols' ranges [a, b), the first that holds it; the rest last
				struct R { uint16_t a, b; std::string n; }; static std::vector<R> rs; static std::vector<long long> t; static long long last = -1; static int cat = -1; static long pics = 0; static bool init = false;
				if (!init) { init = true; std::string all(rg); size_t i = 0; while (i < all.size()) { size_t j = all.find(',', i); if (j == std::string::npos) j = all.size(); const std::string it = all.substr(i, j - i); const size_t c = it.find(':'); rs.push_back({symbol(dir, it.substr(0, c).c_str()), symbol(dir, it.substr(c + 1).c_str()), it}); i = j + 1; } t.assign(rs.size() + 1, 0);
					std::atexit([] { if (!pics) return; std::printf("PNRANGES a picture (%ld):", pics); for (size_t k = 0; k < rs.size(); k++) std::printf(" %s %lld", rs[k].n.c_str(), t[k] / pics); std::printf(" rest %lld\n", t[rs.size()] / pics); }); }
				static const uint16_t pdr = symbol(dir, "pic_draw"); if (pc == pdr) pics++;
				if (last >= 0 && cat >= 0) t[cat] += comp->tickTotal - last;
				last = comp->tickTotal; cat = int(rs.size()); for (size_t k = 0; k < rs.size(); k++) if (pc >= rs[k].a && pc < rs[k].b) { cat = int(k); break; }
			}
			if (std::getenv("PNPROF")) {   // ticks by code: rv_rows, the co_ routines, co_run, the sprites', lg48's check, the rest
				static const uint16_t rr0 = symbol(dir, "rv_rows"), rr1 = symbol(dir, "rv_bend"), cr0 = symbol(dir, "co_run"), cr1 = symbol(dir, "lg48"), ch0 = symbol(dir, "co_res"), ch1 = symbol(dir, "rv_rows"), cy0 = symbol(dir, "co_yield"), cy1 = symbol(dir, "ih_sp"), sp0 = symbol(dir, "spr_one"), sp1 = symbol(dir, "spr_draw7_end"), lg0 = symbol(dir, "lg48"), g0 = symbol(dir, "gf48");
				static long long last = -1, t[8] = {}; static int cat = 0; static bool reg = false; static long long *tp = t;
				if (last >= 0) t[cat] += comp->tickTotal - last;
				last = comp->tickTotal;
				static const uint16_t cnA[6] = {symbol(dir, "co_yield"), symbol(dir, "co_scan"), symbol(dir, "rv_rows"), symbol(dir, "co_res"), symbol(dir, "co_start"), symbol(dir, "pic_draw")}; static long cnN[6] = {}; static bool reg2 = false;
				for (int i = 0; i < 6; i++) if (cnA[i] && pc == cnA[i]) cnN[i]++;
				if (!reg2) { reg2 = true; std::atexit([] { const double p = cnN[5] ? double(cnN[5]) : 1.0; std::printf("PNPROF a picture: co_yield %.1f, co_scan %.1f, rv_rows %.1f, co_res %.1f, co_start %.1f\n", cnN[0] / p, cnN[1] / p, cnN[2] / p, cnN[3] / p, cnN[4] / p); }); }
				cat = (pc >= rr0 && pc < rr1) ? 1 : (pc >= cr0 && pc < cr1) ? 2 : (pc >= ch0 && pc < ch1) ? 3 : (pc >= cy0 && pc < cy1) ? 3 : (pc >= sp0 && pc < sp1) ? 4 : (pc >= lg0 && pc < lg0 + 12) ? 5 : 0;
				(void)g0; (void)tp;
				if (!reg) { reg = true; std::atexit([] { long long all = 0; for (int i = 0; i < 6; i++) all += t[i]; std::printf("PNPROF: rv_rows %.1f%%, co_run %.1f%%, co_ helpers %.1f%%, sprites %.1f%%, lg48's check %.1f%%, the rest %.1f%%\n", 100.0 * t[1] / all, 100.0 * t[2] / all, 100.0 * t[3] / all, 100.0 * t[4] / all, 100.0 * t[5] / all, 100.0 * t[0] / all); }); }
			}
			if (std::getenv("PNCOEXEC")) { static const uint16_t c0 = symbol(dir, "CO_STK"), c1 = symbol(dir, "resident_end"); static uint16_t prev[24]; static uint16_t psp[24]; static int pi = 0, rep = 0; if (pc >= c0 && pc < c1 && rep < 1) { rep++; std::printf("PNCOEXEC frame %d: PC %04X SP %04X; before (PC/SP):", curFrame, pc, comp->cpu->regSP); for (int i = 0; i < 24; i++) std::printf(" %04X/%04X", prev[(pi + i) % 24], psp[(pi + i) % 24]); std::printf("\n"); } prev[pi % 24] = pc; psp[pi % 24] = comp->cpu->regSP; pi++; }
			if (std::getenv("PNPDPROF")) {   // pd_put's ticks: its start to .g, .g to .rj (the masks), .rj to .put's calls, .put, the rest; .g's count
				static const uint16_t p0 = symbol(dir, "pd_put"), pg = symbol(dir, "pd_put.g"), prj = symbol(dir, "pd_put.rj"), pp = symbol(dir, "pd_put.put"), pn = symbol(dir, "pd_put.n"); static long long last = -1, t[6] = {}; static int cat = -1; static long calls = 0, gs = 0; static bool reg = false;
				if (last >= 0 && cat >= 0) t[cat] += comp->tickTotal - last;
				last = comp->tickTotal;
				if (pc == p0) { cat = 0; calls++; } else if (pc == pg) { cat = 1; gs++; } else if (pc == prj) cat = 2; else if (pc == pp) cat = 3; else if (pc == pn) cat = 4; else if (cat == 3 && pc >= pg && pc < pp && pc != pp) cat = 2;
				if (cat >= 0 && (pc < p0 || pc > pp + 60)) cat = -1;
				if (!reg) { reg = true; std::atexit([] { if (calls) std::printf("PNPDPROF: %ld calls, %.1f bytes each; a call: start %lld, masks %lld, shifts and calls %lld, .put %lld, the rest %lld\n", calls, double(gs) / calls, t[0] / calls, t[1] / calls, t[2] / calls, t[3] / calls, t[4] / calls); }); }
			}
			if (std::getenv("PNLINET")) {   // rl_one's ticks a line (its call to its return: SP back), by 2K, and the line's kind (rl_line's slot: its first bytes)
				static const uint16_t ro = symbol(dir, "rl_one"); static long long t0 = -1; static uint16_t sp0 = 0; static long h[40] = {}, n = 0; static bool reg = false; static long long tot = 0;
				// (each line's parts: rl_cache, rl_banks, rl_banks.col, rl_draw, pd_put, by their calls; the lines from 10K apart)
				static const uint16_t pa[5] = {symbol(dir, "rl_cache"), symbol(dir, "rl_banks"), symbol(dir, "rl_banks.col"), symbol(dir, "rl_draw"), symbol(dir, "pd_put")}; static long long ps[5] = {}, pt0[5] = {-1, -1, -1, -1, -1}; static uint16_t psp[5]; static long long acc[2][6] = {}; static long cntH[2] = {}; static long long cur[5] = {};
				for (int i = 0; i < 5; i++) { if (pa[i] && pc == pa[i] && pt0[i] < 0 && t0 >= 0) { pt0[i] = comp->tickTotal; psp[i] = comp->cpu->regSP; } else if (pt0[i] >= 0 && comp->cpu->regSP == uint16_t(psp[i] + 2)) { cur[i] += comp->tickTotal - pt0[i]; pt0[i] = -1; } }
				if (pc == ro && t0 < 0) { t0 = comp->tickTotal; sp0 = comp->cpu->regSP; for (auto &c : cur) c = 0; }
				else if (t0 >= 0 && comp->cpu->regSP == uint16_t(sp0 + 2)) { const long long d = comp->tickTotal - t0; h[d / 2000 < 39 ? d / 2000 : 39]++; n++; tot += d; t0 = -1; const int k = d >= 10000; cntH[k]++; for (int i = 0; i < 5; i++) acc[k][i] += cur[i]; acc[k][5] += d;
					static bool reg3 = false; if (!reg3) { reg3 = true; std::atexit([] { for (int k = 0; k < 2; k++) if (cntH[k]) std::printf("PNLINET %s 10K: %ld lines, on average %lld: rl_cache %lld, rl_banks %lld, .col %lld, rl_draw %lld, pd_put %lld\n", k ? "from" : "below", cntH[k], acc[k][5] / cntH[k], acc[k][0] / cntH[k], acc[k][1] / cntH[k], acc[k][2] / cntH[k], acc[k][3] / cntH[k], acc[k][4] / cntH[k]); }); } }
				(void)ps;
				if (!reg) { reg = true; std::atexit([] { std::printf("PNLINET: %ld lines, %lld ticks on average; by 2K:", n, n ? tot / n : 0); for (int i = 0; i < 40; i++) if (h[i]) std::printf(" %d: %ld", i * 2, h[i]); std::printf("\n"); }); }
			}
			if (std::getenv("PNBLINK")) {   // the panel's blinking (the C++ port's panelColours): at each pn_frame, the last one's characters of the colour off blank in screen A, the others not all blank when their glyph has dots
				static const uint16_t pf = symbol(dir, "pn_frame"), at = symbol(dir, "ATARI") ; static int lastD = -1, lastM = 0; static long frames = 0, off = 0, bad = 0, badShown = 0; static uint8_t lastPanel[60]; static bool reg = false;
				if (!reg) { reg = true; std::atexit([] { std::printf("PNBLINK: %ld frames, %ld with a colour off, %ld cells wrong\n", frames, off, bad); }); }
				static const uint16_t prA = symbol(dir, "pn_rest"); static bool lastAll = false;
				if (pc == pf) {
					const bool all = memAt(prA) >= 60;
					if (lastD >= 0 && lastAll && all) {
						frames++; if (lastD != 0xFF) off++;
						static const int rows[3] = { 164, 176, 184 };
						for (int i = 0; i < 60; i++) {
							const int cls = lastPanel[i] >> 6, r = rows[i / 20], c = 6 + i % 20; bool blank = true;
							for (int k = 0; k < 8; k++) { const int y = r + k; if (memAt(uint16_t(0x4000 | ((y & 0xC0) << 5) | ((y & 7) << 8) | ((y & 0x38) << 2) | c))) blank = false; }
							const bool dots = (lastPanel[i] & 0x3F) != 0;   // (glyph 0 the space)
							const bool want = cls == lastD;
							static int seen[60]; if (!want && !blank) seen[i] = lastPanel[i] + 1;
							if ((want && dots && !blank) || (!want && cls == lastM && dots && blank && seen[i] == lastPanel[i] + 1)) { bad++; if (badShown++ < 10) std::printf("PNBLINK frame %d: position %d code %02X colour %d (off %d) %s\n", curFrame, i, lastPanel[i], cls, lastD, blank ? "blank" : "shown"); }
						}
					}
					const uint8_t resp = memAt(uint16_t(at + 0x79)), pl = memAt(uint16_t(at + 0x77)), st = memAt(uint16_t(at + 0x76)), af = memAt(uint16_t(at + 0x29)), fc = memAt(uint16_t(at + 0x18));
					const int marked = resp && pl ? 1 : 0;
					lastD = (st && !((st | af) & 0x80) && !(fc & 0x30)) ? marked : 0xFF; lastM = marked;
					for (int i = 0; i < 60; i++) lastPanel[i] = memAt(uint16_t(at + 0x1000 + i));
					lastAll = all;
				}
			}
			if (std::getenv("PNIDLE")) {   // the 128K's cycles (pic_draw to pic_draw): their frames, and their work (ticks less the HALT's, main_frame..mf_c, and the beam's wait, pic_at..pic_now)
				static const uint16_t i0 = symbol(dir, "main_frame"), i1 = symbol(dir, "mf_c"), w0 = symbol(dir, "pic_at"), w1 = symbol(dir, "pic_now"), pd = symbol(dir, "pic_draw");
				static long long last = -1, cyc0 = -1, idle = 0; static long f0 = 0; static bool wasIdle = false; static std::vector<std::pair<int, long long>> v; static bool reg = false;
				if (!reg) { reg = true; std::atexit([] {
					std::map<int, long> nf; for (auto &x : v) nf[x.first]++;
					std::printf("PNIDLE: cycles by frames:"); for (auto &x : nf) std::printf(" %d: %ld,", x.first, x.second); std::printf("\n");
					const long long b2 = 2LL * 70908; std::vector<long long> over; for (auto &x : v) if (x.first >= 3) over.push_back(x.second - b2);
					std::sort(over.begin(), over.end()); std::printf("PNIDLE: the cycles of 3+ frames: their work past 2 frames' (%lld):", b2);
					for (double q : { 0.0, 0.1, 0.25, 0.5, 0.75, 0.9, 1.0 }) if (!over.empty()) std::printf(" %d%% %lld,", int(q * 100), over[size_t(q * (over.size() - 1))]);
					long n500 = 0, n2k = 0, n5k = 0; for (auto o : over) { if (o < 500) n500++; if (o < 2000) n2k++; if (o < 5000) n5k++; } std::printf(" under 500: %ld, 2000: %ld, 5000: %ld\n", n500, n2k, n5k); std::vector<long long> w2; for (auto &x : v) if (x.first == 2) w2.push_back(x.second - b2); std::sort(w2.begin(), w2.end()); if (!w2.empty()) std::printf("PNIDLE: the cycles of 2: their work past 2 frames\x27: the most %lld, 99%% %lld, 90%% %lld\n", w2.back(), w2[size_t(0.99 * (w2.size() - 1))], w2[size_t(0.9 * (w2.size() - 1))]); }); }
				static long gfn = 0, g16 = 0, frSeen = 0; frSeen = curFrame; static int g3prev = 0; static const uint16_t gfa = symbol(dir, "gf_a"), g3a = symbol(dir, "gf_three"); static bool reg2 = false;
				if (pc == gfa) gfn++;
				{ static const uint16_t irqA = symbol(dir, "irq"), gmA = symbol(dir, "gf_mode"), intsA = symbol(dir, "ints"); static long long iT = -1;
				  if (pc == irqA) iT = comp->tickTotal;
				  if (pc == gmA && memAt(intsA) && memAt(g3a) == 0 && iT >= 0) std::printf("PNIDLELATE frame %d: gf_mode %lld ticks past the INT (ints %d)\n", curFrame, comp->tickTotal - iT, memAt(intsA)); }
				{ const int g = memAt(g3a); if (g == 16 && g3prev != 16) g16++; g3prev = g; }
				if (!reg2) { reg2 = true; std::atexit([] { std::printf("PNIDLE: the game's frames %ld in %d frames; cycles of 3 set going %ld times\n", gfn, int(frSeen), g16); }); }
				if (last >= 0 && wasIdle) idle += comp->tickTotal - last;
				if (pc == pd) { static const uint16_t g3 = symbol(dir, "gf_three"); if (cyc0 >= 0 && std::getenv("PNIDLELOG")) std::printf("PNIDLELOG frame %ld: %d frames, work %lld, idle %lld, gf_three %d\n", f0, int(curFrame - f0), comp->tickTotal - cyc0 - idle, idle, memAt(g3)); if (cyc0 >= 0) v.push_back({ int(curFrame - f0), comp->tickTotal - cyc0 - idle }); cyc0 = comp->tickTotal; f0 = curFrame; idle = 0; }
				wasIdle = (pc >= i0 && pc < i1) || (pc >= w0 && pc < w1); last = comp->tickTotal;
			}
			if (const char *fp = std::getenv("PNFRPROF")) {   // PNFRPROF=from-to: each frame's ticks by code: the lines (rl_catch..), the drawing (pic_draw..$9FFF), A ($B500-$BEED), the INT, bank 0 ($C000-), the rest
				static long f0 = std::atol(fp), f1 = std::atol(std::strchr(fp, '-') ? std::strchr(fp, '-') + 1 : fp); static long long last = -1, t[6] = {}; static int cat = 0; static long fr = -1;
				static const uint16_t rl0 = symbol(dir, "rl_catch"), dr0 = symbol(dir, "pic_draw");
				if (curFrame >= f0 && curFrame <= f1) {
					if (fr != curFrame) { if (fr >= 0) std::printf("PNFRPROF frame %ld: lines %lld, drawing %lld, A %lld, INT %lld, bank 0 %lld, rest %lld\n", fr, t[0], t[1], t[2], t[3], t[4], t[5]); for (auto &x : t) x = 0; fr = curFrame; }
					if (last >= 0) t[cat] += comp->tickTotal - last;
				}
				last = comp->tickTotal;
				cat = (pc >= rl0 && pc < dr0) ? 0 : (pc >= dr0 && pc < 0xA000) ? 1 : (pc >= 0xB500 && pc < 0xBEEE) ? 2 : (pc >= 0xBEEE && pc < 0xC000) ? 3 : pc >= 0xC000 ? 4 : 5;
			}
			if (std::getenv("PNRLJUMP")) {   // rl_line changed by other than 1 down (rl_catch's jump: lines left unmade), the frame
				static const uint16_t rl = symbol(dir, "rl_line"); static int prev = -1, rep = 0; static long n = 0; static bool reg = false;
				const int v = memAt(rl); if (prev >= 0 && v != prev && ((prev - v) & 255) != 1 && curFrame > 50) { n++; if (rep++ < 10) std::printf("PNRLJUMP frame %d: rl_line %02X -> %02X (PC %04X)\n", curFrame, prev, v, pc); } prev = v;
				if (!reg) { reg = true; std::atexit([] { std::printf("PNRLJUMP: %ld jumps\n", n); }); }
			}
			if (std::getenv("PNAKSAME")) {   // ak_batch's rows: put, and of them the same as on the screen before it (by the next pic_draw)
				static const uint16_t ab = symbol(dir, "ak_batch"), pd = symbol(dir, "pic_draw"), cn = symbol(dir, "ak_cnt"); static uint8_t old[24][32]; static bool armed = false; static long put = 0, same = 0, calls = 0, all2 = 0; static bool reg = false;
				if (pc == ab) { armed = true; calls++; if (memAt(symbol(dir, "ak_go")) == 2) all2++; for (int r = 2; r < 20; r++) for (int c = 0; c < 32; c++) old[r][c] = memAt(uint16_t(0x5800 + 32 * r + c)); }
				if (pc == pd && armed) { armed = false; put += memAt(cn); for (int r = 2; r < 20; r++) { bool eq = true; for (int c = 0; c < 32; c++) eq = eq && old[r][c] == memAt(uint16_t(0x5800 + 32 * r + c)); same += eq; } }
				if (!reg) { reg = true; std::atexit([] { std::printf("PNAKSAME: %ld batches (%ld all rows), %ld rows put, %ld rows of %ld unchanged\n", calls, all2, put, same, calls * 18); }); }
			}
			if (std::getenv("PNCAT")) {   // each tick to the innermost of: the game's frame (gf_a, gf_b, gf_c, display, collide, display_done), the picture (pic_draw), the lines (rl_catch), the decorations (pd_put), the colours (ak_pre), the INT (irq, irq48); the rest
				static const char *nm[24] = {"the game's frames", "the picture", "the lines", "their decorations", "the colours", "the INT", "the rest", "the beam's wait", "128K: the rows' code (past $C000)", "128K: the sprites' code ($A000-)", "the picture's rows (rv_rows)", "the picture's sprites (spr_one)", "gf_a", "gf_b", "gf_c", "display", "collide", "display_done", "pic_start", "dh_lists", "dh_sprites", "dh_obj", "ds_edge_test", ""};
				static const bool gfs = std::getenv("PNCATGF") != nullptr;
				struct E { const char *n; int c; }; static const E es[] = {{"gf_a", gfs ? 12 : 0}, {"gf_b", gfs ? 13 : 0}, {"gf_c", gfs ? 14 : 0}, {"display", gfs ? 15 : 0}, {"collide", gfs ? 16 : 0}, {"display_done", gfs ? 17 : 0}, {"pic_start", gfs ? 18 : 0}, {"dh_lists", gfs ? 19 : 0}, {"dh_sprites", gfs ? 20 : 0}, {"dh_obj", gfs ? 21 : 0}, {"ds_edge_test", gfs ? 22 : 0}, {"rv_draw", 1}, {"rl_catch", 2}, {"rl_make", 2}, {"render_line", 2}, {"pd_put", 3}, {"ak_pre", 4}, {"irq", 5}, {"irq48", 5}, {"rv_rows", 10}, {"spr_one", 11}};
				constexpr int NE = sizeof es / sizeof es[0];
				static uint16_t at[NE]; static bool init = false; if (!init) { init = true; for (int i = 0; i < NE; i++) at[i] = symbol(dir, es[i].n); }
				static const uint16_t w0 = symbol(dir, "mf_post.wait"), w1 = symbol(dir, "pic_at"), is48 = symbol(dir, "irq48");
				static int stCat[64]; static uint16_t stSp[64]; static int depth = 0; static long long last = -1, t[24] = {}; static long pics = 0, frames0 = -1, frames1 = 0; static bool reg = false; static int cat0 = 6;
				const uint16_t sp = comp->cpu->regSP;
				if (last >= 0) t[depth ? stCat[depth - 1] : cat0] += comp->tickTotal - last;
				if (const char *hc = std::getenv("PNHOT")) {   // PNHOT=n: category n's ticks by the nearest label at or before the PC
					static std::vector<std::pair<uint16_t, std::string>> syms; static std::map<std::string, long long> hot; static uint16_t lpc = 0; static int lbank = 0; static bool rg = false;
					if (syms.empty()) { std::ifstream f(std::string(dir) + "/test.sym"); std::string ln; while (std::getline(f, ln)) { auto c = ln.find(": EQU 0x"); if (c == std::string::npos) continue; unsigned v = std::stoul(ln.substr(c + 8), nullptr, 16); std::string nmz = ln.substr(0, c); if (v >= 0x4000 && v < 0x10000 && (std::getenv("PNHOTDOT") || nmz.find('.') == std::string::npos)) syms.push_back({uint16_t(v), nmz}); } std::sort(syms.begin(), syms.end()); }
					if (last >= 0 && (*hc == 'a' || (depth && stCat[depth - 1] == std::atoi(hc)))) {   // (PNHOT=a: all ticks)
						 auto it = std::upper_bound(syms.begin(), syms.end(), std::make_pair(lpc, std::string("\xff"))); if (it != syms.begin()) hot[(lpc >= 0xC000 && *hc == 'a' ? "b" + std::to_string(lbank) + ":" : std::string()) + std::prev(it)->second] += comp->tickTotal - last; }
					lpc = pc; lbank = comp->mem->map[0xC0].num >> 6;
					if (!rg) { rg = true; std::atexit([] { std::vector<std::pair<long long, std::string>> v; for (auto &x : hot) v.push_back({x.second, x.first}); std::sort(v.rbegin(), v.rend()); std::printf("PNHOT:"); for (size_t i = 0; i < v.size() && i < 40; i++) std::printf(" %s %lld,", v[i].second.c_str(), v[i].first); std::printf("\n"); }); }
				}
				cat0 = w0 && pc >= w0 && pc < w1 ? 7 : !is48 && pc >= 0xC000 ? 8 : !is48 && pc >= 0xA000 ? 9 : 6;
				last = comp->tickTotal;
				while (depth && sp > stSp[depth - 1] && sp - stSp[depth - 1] < 64) depth--;   // (returned: SP just above the entry's; SP far off: the rows' PUSHes, POPs)
				for (int i = 0; i < NE; i++) if (at[i] && pc == at[i] && depth < 64) { stCat[depth] = es[i].c; stSp[depth] = sp; depth++; break; }
				static const uint16_t pdA = symbol(dir, "pic_draw"); if (pc == pdA) pics++;
				if (frames0 < 0) frames0 = curFrame; frames1 = curFrame;
				if (!reg) { reg = true; std::atexit([] { long long all = 0; for (auto x : t) all += x; const long fr = frames1 - frames0; std::printf("PNCAT over %ld frames, %ld pictures; ticks a picture:", fr, pics); for (int i = 0; i < 24; i++) if (t[i]) std::printf(" %s %lld (%.0f%%),", nm[i], pics ? t[i] / pics : 0, 100.0 * t[i] / all); std::printf("\n"); }); }
			}
			if (std::getenv("PNFPS")) {   // pictures a second: by 50 frames windows (the fewest, how many below 5), the longest gap between pictures
				static const uint16_t pd = symbol(dir, "pic_draw"); static long last = -1, maxGap = 0, cnt[100000 / 50] = {}; static bool reg = false;
				static const uint16_t ro = symbol(dir, "rl_one"), ic = symbol(dir, "img_clear"), gf = symbol(dir, "gf48"), ap = symbol(dir, "ak_pre"); static long nLines = 0, nClr = 0, nGf = 0, nAk = 0; static int rep = 0;
				if (pc == ro) nLines++; if (pc == ic) nClr++; if (pc == gf) nGf++; if (pc == ap) nAk++;
				if (pc == pd) { const long f = curFrame; if (last >= 0 && f - last >= 15 && rep < 12) { rep++; std::printf("PNFPS gap %ld frames to frame %ld: %ld lines made, %ld river clears, %ld game frames, ak_pre %ld\n", f - last, f, nLines, nClr, nGf, nAk); } nLines = nClr = nGf = nAk = 0; if (last >= 0 && f - last > maxGap) maxGap = f - last; last = f; if (f / 50 < 2000) cnt[f / 50]++; }
				if (!reg) { reg = true; std::atexit([] { long mn = 1 << 30, below5 = 0, below3 = 0, n = 0; for (int i = 2; i < 2000 && i * 50 < last; i++) { n++; if (cnt[i] < mn) mn = cnt[i]; if (cnt[i] < 5) below5++; if (cnt[i] < 3) below3++; } long tot = 0; for (int i = 0; i < 2000; i++) tot += cnt[i]; std::printf("PNFPS: %ld pictures in %ld frames (%.2f a second at 50 frames); by seconds: the fewest %ld pictures, %ld of %ld seconds below 5, %ld below 3; the longest gap %ld frames\n", tot, last, last > 0 ? 50.0 * tot / last : 0.0, mn, below5, n, below3, maxGap); }); }
			}
			if (std::getenv("PNROMJMP")) { static uint16_t prev[8]; static int pi = 0, rep = 0; if (pc < 0x3D00 && curFrame > 10 && rep < 1) { rep++; std::printf("PNROMJMP frame %d: PC %04X SP %04X, before:", curFrame, pc, comp->cpu->regSP); for (int i = 0; i < 8; i++) std::printf(" %04X", prev[(pi + i) & 7]); std::printf("; stack:"); for (int i = 0; i < 8; i++) std::printf(" %02X", readZ80(comp, uint16_t(comp->cpu->regSP + i))); std::printf("\n"); } prev[pi++ & 7] = pc; }
			if (std::getenv("PNIRQPC") && pc == symbol(dir, "irq48") && curFrame < std::atoi(std::getenv("PNIRQPC"))) { const uint16_t sp = comp->cpu->regSP; std::printf("PNIRQPC frame %d: from %04X (SP %04X)\n", curFrame, readZ80(comp, sp) | (readZ80(comp, uint16_t(sp + 1)) << 8), sp); }
			if (std::getenv("PNEDGES") && curFrame > 50) {   // columns 0 and 31 of rows 16-191 all dots on (scr_edges'), each frame's end: those off
				static long bad = 0, frames = 0; static int lastF = -1, rep = 0; static bool reg = false;
				if (curFrame != lastF) { lastF = curFrame; frames++;
					for (int y = 16; y < 192; y++) { const uint16_t ad = uint16_t(0x4000 | ((y & 0xC0) << 5) | ((y & 7) << 8) | ((y & 0x38) << 2));
						for (int c : {0, 31}) if (readZ80(comp, uint16_t(ad + c)) != 0xFF) { bad++; if (rep < 10) { std::printf("PNEDGES frame %d row %d column %d: %02X\n", curFrame, y, c, readZ80(comp, uint16_t(ad + c))); rep++; } } } }
				if (!reg) { reg = true; std::atexit([] { std::printf("PNEDGES: %ld bytes off over %ld frames\n", bad, frames); }); }
			}
			if (std::getenv("PNROW160")) {   // any change of row 160's dots ($5080-$509F) or row 159's ($5760-$577F) after the start, the PC
				static uint8_t last[64]; static bool init = false; static int nrep = 0; static long chg = 0;
				for (int i = 0; i < 64; i++) { const uint16_t ad = uint16_t((i < 32 ? 0x5080 : 0x5760 - 32) + i); const uint8_t v = uint8_t(readZ80(comp, ad));
					if (init && v != last[i] && curFrame > 200 && ad < 0x5100) { chg++; if (nrep < 30) { std::printf("PNROW160 %04X: %02X -> %02X at PC %04X (before %04X), frame %d\n", ad, last[i], v, pc, pc0, curFrame); nrep++; } }
					last[i] = v; }
				init = true;
				static bool reg = false; if (!reg) { reg = true; std::atexit([] { std::printf("PNROW160: %ld changes\n", chg); }); }
			}
			if (std::getenv("PNPICROWS") || std::getenv("PNPICCMP")) {   // each picture drawn (pic_phase: PIC_READY at its frame's end, PIC_NEED again when drawn): its frame, each river row's hash (16-159; the 48K's rows whose line's code is cl_black "-", by the timing), each of their colours' rows' (2-19); the screen drawn (two screens: the one not shown yet, pic_show). PNPICROWS=file: written there; PNPICCMP=file: against those of the same frame there (another build's: row by row, PNPICOFF=n: its frame + n)
				static const uint16_t ph = symbol(dir, "pic_phase"), rt = symbol(dir, "rd_top"), lo = symbol(dir, "ln_lo"), hi = symbol(dir, "ln_hi"), bk = symbol(dir, "cl_black"), shw = symbol(dir, "pic_show"), p7 = symbol(dir, "pn_7ffd");
				struct Pic { uint32_t row[144]; bool has[144]; uint32_t at[18]; };
				static int last = -1, picG = -1; static FILE *out = nullptr; static std::map<int, Pic> ref; static long cmp = 0, bad = 0, badRows = 0, badAt = 0, onlyAt = 0; static bool init = false;
				static const int off = std::getenv("PNPICOFF") ? std::atoi(std::getenv("PNPICOFF")) : 0;
				if (!init) {
					init = true;
					if (const char *o = std::getenv("PNPICROWS")) out = std::fopen(o, "w");
					if (const char *r = std::getenv("PNPICCMP")) { if (FILE *rf = std::fopen(r, "r")) { char tok[16]; int g; while (std::fscanf(rf, "%d", &g) == 1) { Pic pc{}; for (int k = 0; k < 144; k++) { std::fscanf(rf, "%15s", tok); pc.has[k] = tok[0] != '-'; pc.row[k] = pc.has[k] ? uint32_t(std::strtoul(tok, nullptr, 16)) : 0; } for (int k = 0; k < 18; k++) { std::fscanf(rf, "%15s", tok); pc.at[k] = uint32_t(std::strtoul(tok, nullptr, 16)); } ref[g] = pc; } std::fclose(rf); } }
					std::atexit([] { if (out) std::fclose(out); if (std::getenv("PNPICCMP")) { std::printf("pictures against the other build's: %ld of the same frames compared, %ld differ (%ld rows' dots, %ld colours' rows; %ld in their colours alone)\n", cmp, bad, badRows, badAt, onlyAt); if (!cmp) std::printf("FAIL: no picture of the other build's frames\n"); if (bad) std::printf("FAIL: %ld pictures unlike the other build's\n", bad); std::fflush(stdout); if (bad || !cmp) std::_Exit(1); } });
				}
				const int v = ph ? readZ80(comp, ph) : -1;
				if (v != last) {
					if (v == 1) picG = curFrame;
					else if (v == 0 && last == 1 && picG >= 0) {
						const int bank = shw && p7 && (readZ80(comp, p7) & 8) == 0 ? 7 : 5;   // (two screens: the one not shown)
						const uint8_t *sc = ram + bank * 0x4000;
						const int top = rt ? readZ80(comp, rt) : 0;
						Pic pc{};
						for (int r = 16; r < 160; r++) {
							const int ln = (top + r) & 255;
							pc.has[r - 16] = !(bk && lo && (readZ80(comp, uint16_t(lo + ln)) | readZ80(comp, uint16_t(hi + ln)) << 8) == bk);
							uint32_t h = 2166136261u; const int sa = (r & 0xC0) << 5 | (r & 7) << 8 | (r & 0x38) << 2;
							for (int k = 0; k < 32; k++) {   // (what is seen: the dots, the ink where one is on, the paper where one is off, bright)
								const uint8_t at = sc[0x1800 + (r >> 3) * 32 + k], d = (at & 7) == (at >> 3 & 7) ? 0 : sc[sa + k];   // (ink as paper: no dots seen)
								const uint32_t key = d | (d ? (at & 7u) : 8u) << 8 | (d != 0xFF ? (at >> 3 & 7u) : 8u) << 12 | (at & 0x40u) << 10;
								h = (h ^ key) * 16777619u;
							}
							pc.row[r - 16] = h;
						}
						for (int c = 2; c < 20; c++) { uint32_t h = 2166136261u; for (int k = 0; k < 32; k++) h = (h ^ sc[0x1800 + c * 32 + k]) * 16777619u; pc.at[c - 2] = h; }
						if (out) { std::fprintf(out, "%d", picG); for (int k = 0; k < 144; k++) { if (pc.has[k]) std::fprintf(out, " %x", pc.row[k]); else std::fprintf(out, " -"); } for (int k = 0; k < 18; k++) std::fprintf(out, " %x", pc.at[k]); std::fprintf(out, "\n"); }
						auto it = ref.find(picG + off);
						if (it != ref.end()) {
							cmp++; int dr = 0, da = 0, first = -1;
							for (int k = 0; k < 144; k++) if (pc.has[k] && it->second.has[k] && pc.row[k] != it->second.row[k]) { dr++; if (first < 0) first = k + 16; }
							(void)da;   // (the colours: in the rows' keys, as seen; the attributes themselves not compared, a black row's any)
							if (dr || da) {
								bad++; badRows += dr; badAt += da; if (!dr) onlyAt++;
								if (bad <= (std::getenv("PNPICALL") ? 100000 : 5)) std::printf("frame %d: its picture (of frame %d) unlike the other build's: %d rows' dots (the first %d), %d colours' rows\n", curFrame, picG, dr, first, da);
								if (const char *pd = std::getenv("PNPICDIFF"); pd && bad <= 3) writeScreen(ram, bank, (std::string(pd) + std::to_string(picG) + ".ppm").c_str());
							}
							if (const char *pw = std::getenv("PNPICAT"); pw && std::to_string(picG) == pw) {   // (PNPICAT=frame, PNPICDIFF=prefix: that frame's picture saved, like or not)
								if (const char *pd = std::getenv("PNPICDIFF")) writeScreen(ram, bank, (std::string(pd) + std::to_string(picG) + ".ppm").c_str());
							}
						}
						picG = -1;
					}
					last = v;
				}
			}
			if (std::getenv("PNPEND")) {   // the 48K: an INT with ih_pend at its cap (a game's frame lost): the frame, the PC it stopped
				static const uint16_t ia = symbol(dir, "irq48"), ip = symbol(dir, "ih_pend"); static int n = 0; static long lost = 0; static bool reg = false;
				if (ia && pc == ia && readZ80(comp, ip) >= 3) { lost++; if (n++ < 20) std::printf("PNPEND: frame %d, ih_pend %d, the INT at PC %04X\n", curFrame, readZ80(comp, ip), pc0); }
				if (!reg) { reg = true; std::atexit([] { std::printf("PNPEND: %ld INTs at the cap\n", lost); }); }
			}
			if (const char *w = std::getenv("PNWATCH")) {   // PNWATCH=hex: each change of that byte, the PC before it
				static std::vector<uint16_t> was; static std::vector<int> wvs; static int wn = 0;   // (PNWATCH=hex,hex,...)
				if (was.empty()) for (const char *c = w; c && *c; ) { was.push_back(uint16_t(std::strtoul(c, nullptr, 16))); wvs.push_back(-1); c = std::strchr(c, ','); if (c) c++; }
				static const long wf = std::getenv("PNWATCHFROM") ? std::atol(std::getenv("PNWATCHFROM")) : 0;   // (PNWATCHFROM=frame: from it on, 400 at most)
				for (size_t k = 0; k < was.size(); k++) { const int v = readZ80(comp, was[k]); if (v != wvs[k] && curFrame >= wf && wn < (wf ? 400 : 40)) { std::printf("PNWATCH %04X: %02X -> %02X at PC %04X (before %04X), frame %d\n", was[k], wvs[k] & 0xFF, v, pc, pc0, curFrame); wn++; } wvs[k] = v; } }
			{ static const uint16_t cpAt = symbol(dir, "char_put"); if (pc == cpAt) glyphUsed[comp->cpu->regL & 63]++; }   // (the panel's glyphs drawn)
			if (on(pc, atBuildAt, bankNow)) atBlock = comp->cpu->regA;
			else if (pc == atAfter && atBlock >= 0) { checkAt(); atBlock = -1; }
			if (pc == hook) return true;
		}
		return false;
	};

	static uint8_t ref[0x4000], mine[0x4000];
	int errors = 0;
	Bot bot(botSeed);
	const char *wavPath = std::getenv("PNWAV"), *wavCppPath = std::getenv("PNWAVCPP");
	constexpr int kWavRate = 44100;
	std::vector<int16_t> wavAy, wavCpp;
	rr::PokeySound cppPokey(kWavRate, rr::kPal.clock);
	double ayPhase[3] = {}, wavPos = 0;
	// the AY's volumes (a logarithmic step of 3 dB; 15 the top)
	auto ayLevel = [](int v) { return v ? 3000.0 * std::pow(10.0, (v - 15) * 3.0 / 20.0) : 0.0; };
	bot.stress = stressBot;
	long games = 0, crashes = 0, gameOvers = 0, maxBridge = 0;
	uint8_t lastState = 0xFF;
	// PNTURBOAT=f:m: the turbo switched to m at the game's frame f (as Xpeccy+'s Alt+T); the
	// cycles of 1 and the speed as the program sees them printed when they change
	int turboAt = 0, turboTo = 1, lastFast = -1, lastOne = -1;
	if (const char *ta = std::getenv("PNTURBOAT")) std::sscanf(ta, "%d:%d", &turboAt, &turboTo);
	g_spLow = std::getenv("PNSPLOW") ? 0xFFFF : 0;
	for (int f = 1; f <= frames; f++) {
		curFrame = f;
		if (g_spLow && f == frames) std::printf("PNSPLOW: the stack down to %04X\n", g_spLow);
		static std::vector<std::pair<int,int>> frR; static uint8_t frV[0x10000];   // PNFREE=a-b,c-d (hex): at frame 30 filled with noise; at the end the bytes still so
		if (f == 30) if (const char *fr = std::getenv("PNFREE")) { uint32_t r = 12345; for (const char *c = fr; c && *c; ) { int a, b; if (std::sscanf(c, "%x-%x", &a, &b) != 2) break; frR.push_back({a, b}); for (int q = a; q < b; q++) { r = r * 1103515245 + 12345; frV[q] = uint8_t(r >> 16); memWr(comp->mem, uint16_t(q), frV[q]); } c = std::strchr(c, ','); if (c) c++; } }
		if (f == frames) for (auto &rg : frR) { int st = -1; for (int q = rg.first; q <= rg.second; q++) { const bool k = q < rg.second && readZ80(comp, uint16_t(q)) == frV[q]; if (k && st < 0) st = q; if (!k && st >= 0) { if (q - st >= (std::getenv("PNFREEMIN") ? std::atoi(std::getenv("PNFREEMIN")) : 16)) std::printf("PNFREE: %04X-%04X (%d) never written\n", st, q - 1, q - st); st = -1; } } }
		if (f == turboAt) {
			kFrameTicks = kFrameTicks / kTurbo * turboTo; kTurbo = turboTo; if (std::strcmp(kCore, "Pentagon") || kAtm) compSetHwTurbo(comp, kTurbo); else compSetTurbo(comp, kTurbo);
			std::printf("frame %d: the turbo x%d\n", f, kTurbo);
		}
		if (turboAt) {
			const int fast = ram[kGameBank * 0x4000 + (symbol(dir, "gf_fast") & 0x3FFF)], one = ram[kGameBank * 0x4000 + (symbol(dir, "gf_one") & 0x3FFF)];
			if (fast != lastFast || one != lastOne) std::printf("frame %d: faster %d, cycles of 1 %d\n", f, fast != 0, one != 0);
			lastFast = fast; lastOne = one;
		}
		rr::Input input;
		if (botSeed) input = bot.next(game);
		else input.start = f == startAt;
		putInput(ram + kCodeBank * 0x4000 + 12, input);
		auto tankOver = [&]() {   // PNSHOTTANK=1: only where the tank's rows and an object's meet (spr_tab's entries)
			const uint16_t t = uint16_t(symbol(dir, "se_tank")); if (!t) return false;
			const int tr = readZ80(comp, t), tn = readZ80(comp, uint16_t(t + 1)); if (tr == 0xFF) return false;
			for (uint16_t e = uint16_t(symbol(dir, "se_objs")); e < t; e += 8) { const int r = readZ80(comp, e), n = readZ80(comp, uint16_t(e + 1)); if (r != 0xFF && r < tr + tn && tr < r + n) return true; }
			return false; };
		if (const char *vs = std::getenv("PNVID")) {   // PNVID=from: the emulator's own picture (scrimg, by the beam) each frame from it on, /tmp/vid<frame>.raw (bytesPerLine a line)
			if (f >= std::atol(vs) && f < std::atol(vs) + (std::getenv("PNVIDN") ? std::atol(std::getenv("PNVIDN")) : 1)) { FILE *o = std::fopen(("/tmp/vid" + std::to_string(f) + ".raw").c_str(), "wb"); std::fwrite(scrimg, 1, size_t(bytesPerLine) * 700, o); std::fclose(o); std::printf("PNVID %ld: bytesPerLine %d\n", long(f), bytesPerLine); }
		}
		if (const char *shot = std::getenv("PNSHOT"); shot && f % (std::getenv("PNSHOTN") ? std::atoi(std::getenv("PNSHOTN")) : 100) == 0 && (!std::getenv("PNSHOTTANK") || tankOver())) {   // PNSHOT=prefix: the screen shown every PNSHOTN frames (100), prefix<frame>.ppm
			static const uint16_t at7 = symbol(dir, "pn_7ffd");
			writeScreen(ram, at7 && (readZ80(comp, at7) & 8) ? 7 : 5, (std::string(shot) + std::to_string(f) + ".ppm").c_str());
			if (std::getenv("PNBLK")) {   // the 48K's ring: the rows (16-159) whose line's code is the black one (rd_top's)
				static const uint16_t rt = symbol(dir, "rd_top"), lo = symbol(dir, "ln_lo"), hi = symbol(dir, "ln_hi"), bk = symbol(dir, "cl_black");
				const int top = readZ80(comp, rt); std::string rows; int n = 0;
				for (int r = 16; r < 160; r++) { const int ln = (top + r) & 255; if ((readZ80(comp, uint16_t(lo + ln)) | readZ80(comp, uint16_t(hi + ln)) << 8) == bk) { n++; if (rows.size() < 200) rows += " " + std::to_string(r); } }
				std::printf("PNBLK: frame %d: %d black rows:%s\n", f, n, rows.c_str());
				if (std::getenv("PNBLKROWS")) for (int r = 60; r < 100; r++) {   // each row: its line, code's place, first code bytes, its screen bytes 12-19
					const int ln = (top + r) & 255; const uint16_t ad = uint16_t(readZ80(comp, uint16_t(lo + ln)) | readZ80(comp, uint16_t(hi + ln)) << 8);
					const uint16_t sa = uint16_t(0x4000 | (r & 0xC0) << 5 | (r & 7) << 8 | (r & 0x38) << 2);
					std::printf("  row %3d line %3d code %04X:", r, ln, ad); for (int k = 0; k < 8; k++) std::printf(" %02X", readZ80(comp, uint16_t(ad + k))); std::printf("  screen:"); for (int k = 12; k < 20; k++) std::printf(" %02X", readZ80(comp, uint16_t(sa + k))); std::printf("\n"); }
			}
		}
		if (const char *hp = std::getenv("PNSHOTHASH")) {   // PNSHOTHASH=file: each frame the screen shown's dots' hash (a line each; PNHASH31=1: but column 31's, under black)
			static FILE *hf = std::fopen(hp, "w");
			static const uint16_t at7 = symbol(dir, "pn_7ffd");
			const uint8_t *scr = ram + (at7 && (readZ80(comp, at7) & 8) ? 7 : 5) * 0x4000;
			uint32_t h = 2166136261u;
			for (int i = 0; i < 6144; i++) if (!std::getenv("PNHASH31") || (i & 31) != 31) h = (h ^ scr[i]) * 16777619u;
			std::fprintf(hf, "%d %08X\n", f, h);
		}
		if (colourEvery > 0) ram[(colourOnAt < 0xC000 ? kCodeBank : kGameBank) * 0x4000 + (colourOnAt & 0x3FFF)] = uint8_t(f / colourEvery & 1);   // in_stick, in_trig, in_console, in_key
		if (!runTo(stepHook)) { std::printf("frame %d: the program never got to step_done (PC %04X)\n", f, comp->cpu->regPC); return 1; }
		if (const int w = readZ80(comp, intsAt); w > waitMax) { waitMax = w; waitMaxFrame = f; }
		int reads = 0;
		if (input.start && !game.busy()) games++;
		game.frame(input, [&] { return reads++ ? random.read(249, 13) : random.read(191, 24); });
		{
			const uint8_t planeState = game.plane().state, attractFlags = game.console().attractFlags;
			const uint8_t *bridges = game.match().bridges.d;
			if (planeState == 0xFE && lastState != 0xFE) crashes++;
			if (planeState == 0xFF && lastState != 0xFF && !(attractFlags & 0x80)) gameOvers++;
			lastState = planeState;
			if (!(attractFlags & 0x80)) {
				const long br = (bridges[0] >> 4) * 1000 + (bridges[0] & 15) * 100 + (bridges[1] >> 4) * 10 + (bridges[1] & 15);
				if (br > maxBridge) maxBridge = br;
			}
		}
		random.nextFrame();
		if (wavPath) {   // this frame's time (the Pentagon's: 71 680 ticks at 3.5 MHz) of the AY's
			const uint8_t *r = comp->ts->chipA->reg;   // registers as the program left them
			wavPos += kWavRate * double(kFrameTicks) / (3500000.0 * kTurbo);
			for (; wavPos >= 1; wavPos--) {
				double v = 0;
				for (int c = 0; c < 3; c++) {
					const int tp = (r[2 * c] | (r[2 * c + 1] & 15) << 8);
					if ((r[7] >> c & 1) || !tp) continue;
					ayPhase[c] += 1750000.0 / 16 / tp / kWavRate;
					ayPhase[c] -= int(ayPhase[c]);
					v += (ayPhase[c] < 0.5 ? 1 : -1) * ayLevel(r[8 + c] & 15);
				}
				wavAy.push_back(int16_t(v));
			}
		}
		if (wavCppPath) {   // the C++ port's pure tones: POKEY's channels playing one, the rest quiet
			const rr::PokeyRegs &pk = game.pokey();
			for (int c = 0; c < 4; c++) {
				const bool tone = (pk.audc[c] & 0xB0) == 0xA0;
				cppPokey.write(2 * c, pk.audf[c]);
				cppPokey.write(2 * c + 1, tone ? pk.audc[c] : uint8_t(pk.audc[c] & 0xF0));
			}
			cppPokey.run(312L * 114, wavCpp);
		}
		std::memset(mine, 0, sizeof mine);
		for (int a = 0; a < 0x2000; a++) mine[a] = readZ80(comp, uint16_t(atari + a));
		// (the Atari's variables a build keeps elsewhere: by their symbols, back to the Atari's places)
		for (const Moved &m : moved)
			for (int i = 0; i < m.n; i++) { mine[m.at + i] = readZ80(comp, uint16_t(m.addr + i)); mine[m.addr - atari + i] = 0; }
		mine[0x3FB3] = readZ80(comp, textLoAt);
		std::memset(ref, 0, sizeof ref);
		game.saveToRam(ref);
		std::vector<std::string> diffs = game.world().diffWithRam(mine, true);
		char b[120];
		for (const auto &fd : kGameFields)
			if (mine[fd.addr] != ref[fd.addr]) {
				std::snprintf(b, sizeof b, "%s $%02X: z80=%02X c++=%02X", fd.name, fd.addr, mine[fd.addr], ref[fd.addr]);
				diffs.push_back(b);
			}
		for (const auto &ar : kGameArrays)
			for (int i = 0; i < ar.size; i++)
				if (mine[ar.addr + i] != ref[ar.addr + i]) {
					std::snprintf(b, sizeof b, "%s[%d] $%04X: z80=%02X c++=%02X", ar.name, i, ar.addr + i, mine[ar.addr + i], ref[ar.addr + i]);
					diffs.push_back(b);
				}
		linesNow = 0;
		if (!diffs.empty()) {
			if (errors++ < 5) {
				std::printf("frame %d differs:", f);
				for (size_t i = 0; i < diffs.size() && i < (std::getenv("PNALL") ? 99 : 8); i++) std::printf(" %s;", diffs[i].c_str());
				std::printf("\n");
			}
		}
	}
	std::printf("%d frames, %ld pictures; the machine's frames a cycle took (a picture each):", frames, pictures);
	long long tvSum = 0, tvN = 0;
	for (int k = 0; k < 16; k++) if (tvFrames[k]) { std::printf(" %d: %ld", k, tvFrames[k]); tvSum += k * tvFrames[k]; tvN += tvFrames[k]; }
	std::printf(" (%.1f a second)\n", tvN ? 50.0 * tvN / tvSum : 0.0);
	std::printf("the work: %lld ticks a frame on average (of %ld); the game's frames waiting: at most %d (frame %d)\n",
		firstShown >= 0 && lastShown > firstShown ? busyTicks * kFrameTicks / (comp->tickTotal) : 0, kFrameTicks, waitMax, waitMaxFrame);
	std::printf("the game: %.1f of its frames a second (50: as fast as the Atari's)\n", frames * 50.0 * kFrameTicks / double(comp->tickTotal));
	{ const uint16_t at = uint16_t(symbol(dir, "pic_at") + 1);   // (pn_times': by the machine and its speed)
	  std::printf("the picture's wait: %d; cycles of 1: %s; the speed's class %d; the frame a %s's\n", readZ80(comp, at) | readZ80(comp, uint16_t(at + 1)) << 8, readZ80(comp, symbol(dir, "gf_one")) ? "yes" : "no", readZ80(comp, symbol(dir, "gf_fast")), readZ80(comp, symbol(dir, "pn_128")) ? "128K" : "Pentagon");
	  std::printf("late: cycles of 1 %d, of 2 %d; the speed measured %d times (gf_n1, gf_n2, gf_ns: mod 256)\n", readZ80(comp, symbol(dir, "gf_n1")), readZ80(comp, symbol(dir, "gf_n2")), readZ80(comp, symbol(dir, "gf_ns"))); }
	if (kAtm && atmAccesses) std::printf("ATM waits: %.2f ticks a RAM access, %.1f%% of the ticks\n", double(atmWaits) / atmAccesses, 100.0 * atmWaits / double(comp->tickTotal));
	std::printf("played: %ld games started, %ld crashes, %ld games over, up to bridge %ld\n", games, crashes, gameOvers, maxBridge);
	if (const char *d = std::getenv("PNDUMPRAM")) {   // PNDUMPRAM=file: the 128K's banks at the end (bank b at b 16K)
		if (FILE *f = std::fopen(d, "wb")) { std::fwrite(comp->mem->ramData, 1, 8 * 0x4000, f); std::fclose(f); }
	}
	if (const char *d = std::getenv("PNDUMP")) {   // PNDUMP=file: the 64K the processor sees at the end
		if (FILE *f = std::fopen(d, "wb")) { for (int i = 0; i < 0x10000; i++) std::fputc(readZ80(comp, uint16_t(i)), f); std::fclose(f); }
	}
	std::printf("%d frames compared: %s\n", frames, errors ? "with differences" : "the same");
	std::printf("the lines' code: %s; the longest %d bytes; a picture needed lines up to %d old; the youngest line whose code a new one\n"
		"  took the place of: %d old (the ring: %d bytes)\n", slotErrors ? "ERRORS" : "right", codeMax, oldestDrawn, youngestTaken, ringSize);
	if (packN) std::printf("the lines packed: a line up to %d bytes; the newest 161 up to %d bytes, on average %ld\n", packMax, packSumMax, packSumTotal / packN);
	{ int n = 0; std::printf("the panel's glyphs drawn:"); for (int i = 0; i < 64; i++) if (glyphUsed[i]) { n++; std::printf(" %02X", i); } std::printf(" (%d)\n", n); }
	{ std::printf("the lines new since the picture before:"); for (int i = 0; i <= 40; i++) if (scrollHist[i]) std::printf(" %d%s: %ld", i, i == 40 ? "+" : "", scrollHist[i]); std::printf("\n"); }
	if (ringSumN) std::printf("the newest 161 lines' code: up to %d bytes, on average %ld; %ld of %ld new lines at 7K or more, %ld at 8K or more\n", ringSumMax, ringSumTotal / ringSumN, ringOver7k, ringSumN, ringOver8k);
	if (spanN) std::printf("PNSPAN: from the INT to a %lld-%lld (%lld on average), a to b %lld-%lld (%lld on average), %ld times\n", spanIA[0], spanIA[2], spanIA[1] / spanN, spanAB[0], spanAB[2], spanAB[1] / spanN, spanN);
	if (sprCalls || sprKindN[0] + sprKindN[1] + sprKindN[2] + sprKindN[4] + sprKindN[6] + sprKindN[7] + sprKindN[9]) {
		static const char *const names[10] = { "the bullet", "the tank", "a player's (plane, shell, missile)", "", "an object 1 byte wide", "", "an object 3 wide", "an object 4 wide", "", "" };
		{ double all = 0, n = 0; for (int k = 0; k < 10; k++) { all += sprKindT[k]; n += sprKindN[k]; }
			std::printf("the sprites: %.1f a picture, %.0f ticks a picture (.drawn to the next); spr_draw7: %ld calls, %.0f ticks each of their own; rv_draw's lists %.0f a picture\n", bmPics ? n / bmPics : 0., bmPics ? all / bmPics : 0., sprCalls, sprCalls ? sprCallOwn / sprCalls : 0., sprLists ? sprListT / sprLists : 0.); }
		for (int k = 0; k < 10; k++) if (sprKindN[k]) std::printf("  %s: %ld, %.0f ticks each (%.0f before its first row), %.1f rows, %.0f a row\n", names[k][0] ? names[k] : ("width " + std::to_string(k - 3)).c_str(), sprKindN[k], sprKindT[k] / sprKindN[k], sprKindSet[k] / sprKindN[k], sprKindRows[k] / sprKindN[k], (sprKindT[k] - sprKindSet[k]) / std::max(sprKindRows[k], 1.));
	}
	if (ihAt && ihN) {
 		if (ihInSpr) std::printf("the INT in the sprites' code: %ld times\n", ihInSpr), errors++;
		std::printf("the INT's frames: %ld (%ld more in them), %ld frames with none; %lld ticks on average, up to %lld (by 5000s:", ihN, ihNested, ihLost, ihSum / ihN, ihMax);
		for (int q = 0; q < 16; q++) if (ihHist[q]) std::printf(" %d: %ld", q, ihHist[q]);
		std::printf(")\n");
	}
	if (ayJit && ayTimes.size() > 2) {   // (in quarters of a frame: a steady 50 a second all at 4)
		long hist[16] = {};
		for (size_t i = 1; i < ayTimes.size(); i++) { long q = long((ayTimes[i] - ayTimes[i - 1]) * 4 / kFrameTicks); hist[q > 15 ? 15 : q]++; }
		std::printf("ay_frame's gaps (quarters of a frame):");
		for (int q = 0; q < 16; q++) if (hist[q]) std::printf(" %d: %ld", q, hist[q]);
		std::printf("\n");
	}
	if (flkPics) std::printf("the sprites flickering (the beam on a row of theirs between its river and them): %ld of %ld (%.1f%%), in %ld of %ld pictures; %ld with an INT between\n", flkBad, flkSprites, 100. * flkBad / std::max(flkSprites, 1L), flkPicsBad, flkPics, flkInt); if (flkPics) std::printf("  their rows missing for a frame: %ld of %ld (%.2f%%), %.2f a picture\n", flkRows, flkRowsAll, 100. * flkRows / std::max(flkRowsAll, 1L), double(flkRows) / flkPics);
	if (bmPics) std::printf("the beam (by bands): %ld pictures, %ld torn (the bottom from row %.0f on average, shown a frame later%s), %ld with a row changed as the beam showed it%s;\n  a row %.0f ticks on average, a band's up to %lld a row;\n"
		"  the picture from %lld-%lld ticks after the INT, %.0f long on average (the sprites' %.0f), up to %lld; %.1f bands a picture\n", bmPics, bmTear, bmTear ? bmTearRowSum / bmTear : 0., bmTear ? ("; the first: frame " + std::to_string(bmTearFrame) + ", row " + std::to_string(bmTearRow)).c_str() : "", bmBad, bmBad ? (" (the first: frame " + std::to_string(bmBadFrame) + ", row " + std::to_string(bmBadRow) + ")").c_str() : "", bmRowSum / std::max(bmRowN, 1L), bmRowMax, bmFromMin, bmFromMax, bmLenSum / bmPics, bmSprSum / bmPics, bmLenMax, double(bmBands) / bmPics);
	if (youngestTaken <= oldestDrawn && !symbol(dir, "rl_catch")) std::printf("the lines' ring: too small (a line still needed taken over)\n"), errors++;   // (the 48K's: its lines drawn between the pictures by m48, the ages then and at the picture's start not the same; its rows checked as drawn)
	if (slotErrors) errors++;
	std::printf("the cells' rows' code: %s (%ld made)\n", atErrors ? "ERRORS" : "right", atChecked);
	if (atErrors || (!atAfter && symbol(dir, "at_make"))) errors++;   // (no colours: the 48K's for now)
	if (sprPlace) {
		std::printf("the sprites' stores: %s; screen B's panel: %s\n", sprOutside ? "ERRORS (past their places)" : "in their places", panelUnlike ? "ERRORS (unlike A's)" : "A's");
		if (sprOutside || panelUnlike) errors++;
	}
	if (overFile) {
		std::fclose(overFile);
		static const char *kn[16] = {"explosion", "jet", "helicopter", "helicopter", "shooter", "shooter", "balloon", "ship", "bridge", "fuel",
			"plane", "bullet", "tank", "missile", "shell", "?"};
		std::printf("the sprites a picture on average (in 2 frames: %ld pictures, later: %ld): entries, rows\n", slowN[0], slowN[1]);
		for (int k = 0; k < 16; k++) {
			if (k == 3 || k == 5) continue;   // (2 kinds each: with the next)
			long e0 = sprSum[0][k][0], r0 = sprSum[0][k][1], e1 = sprSum[1][k][0], r1 = sprSum[1][k][1];
			if (k == 2 || k == 4) { e0 += sprSum[0][k + 1][0]; r0 += sprSum[0][k + 1][1]; e1 += sprSum[1][k + 1][0]; r1 += sprSum[1][k + 1][1]; }
			if (!e0 && !e1) continue;
			std::printf("  %-11s %5.2f %6.1f   %5.2f %6.1f\n", kn[k], double(e0) / std::max(slowN[0], 1L), double(r0) / std::max(slowN[0], 1L),
				double(e1) / std::max(slowN[1], 1L), double(r1) / std::max(slowN[1], 1L));
		}
	}
	if (slowPath) {
		FILE *sf = std::fopen(slowPath, "w");
		std::fprintf(sf, "pictures %ld %ld\n", slowN[0], slowN[1]);
		for (int a = 0; a < 0x80000; a++) if (slowSum[0][a] || slowSum[1][a]) std::fprintf(sf, "%05X %lld %lld\n", a, slowSum[0][a], slowSum[1][a]);
		std::fclose(sf);
	}
	if (frameProfPath) {
		FILE *ff = std::fopen(frameProfPath, "w");
		std::fprintf(ff, "frames %ld %ld\n", fpN[0], fpN[1]);
		for (int i = 0; i < 0x80000; i++) if (fpSum[0][i] || fpSum[1][i]) std::fprintf(ff, "%05X %lld %lld\n", i, fpSum[0][i], fpSum[1][i]);
		std::fclose(ff);
	}
	if (framesFile) std::fclose(framesFile);
	if (profPath) {
		FILE *pf = std::fopen(profPath, "w");
		for (int a = 0; a < 0x80000; a++) if (prof[a]) std::fprintf(pf, "%05X %lld\n", a, prof[a]);
		std::fclose(pf);
	}
	if (std::getenv("PNDUMP")) {   // the river's lines: the program's numbers (at the display's top) and C++ shores
		const uint16_t eg = symbol(dir, "eg_e1"), topAt = symbol(dir, "span_top"), rdTop = symbol(dir, "rd_top");
		const int top = readZ80(comp, topAt), rtop = readZ80(comp, rdTop);
		std::printf("span_top %d rd_top %d\n", top, rtop);
		for (int k = 0; k < 160; k += 16) {
			std::printf("row %3d z80:", k);
			for (int j = 0; j < 8; j++) std::printf(" %3d", readZ80(comp, uint16_t(eg + j * 256 + uint8_t(top + k))));
			std::printf("  c++:");
			const rr::Shores *sh = game.river().shoresAt(k);
			if (sh) { for (int i = 0; i < sh->waters; i++) std::printf(" w%d-%d", sh->water[i].a, sh->water[i].b); for (int i = 0; i < sh->banks; i++) std::printf(" b%d-%d", sh->bank[i].a, sh->bank[i].b); }
			std::printf("\n");
		}
	}
	if (std::getenv("PNSPR")) {   // the sprites' entries (sprites.asm: SE_*), and the slots' kinds
		const uint16_t tab = symbol(dir, "spr_tab");
		for (int e = 0; e < 16; e++) {
			const uint16_t a = uint16_t(tab + 8 * e);
			if (readZ80(comp, a) == 0xFF) continue;
			std::printf("entry %2d: row %3d rows %2d col %2d bytes %d picture %04X", e, readZ80(comp, a), readZ80(comp, a + 1),
				readZ80(comp, a + 2), readZ80(comp, a + 5), readZ80(comp, a + 6) | readZ80(comp, a + 7) << 8);
			if (e >= 3 && e < 14) std::printf("  slot kind %02X", readZ80(comp, uint16_t(atari + 0x0500 + e - 3)));
			std::printf("\n");
		}
	}
	if (const char *refPath = std::getenv("PNREF")) {   // the C++ port's picture of the last frame
		static uint8_t pic[240][rr::kRowWidth];
		game.drawRiver(pic);
		FILE *o = std::fopen(refPath, "wb");
		std::fprintf(o, "P6\n%d 240\n255\n", int(rr::kRowWidth));
		for (int y = 0; y < 240; y++)
			for (int x = 0; x < int(rr::kRowWidth); x++) {
				uint8_t rgb[3];
				rr::atariRgb(pic[y][x], rgb);
				std::fwrite(rgb, 1, 3, o);
			}
		std::fclose(o);
	}
	auto writeWav = [&](const char *path, const std::vector<int16_t> &v) {
		FILE *wf = std::fopen(path, "wb");
		if (!wf) return;
		auto u32 = [&](uint32_t x) { std::fwrite(&x, 4, 1, wf); };
		auto u16 = [&](uint16_t x) { std::fwrite(&x, 2, 1, wf); };
		std::fwrite("RIFF", 1, 4, wf); u32(uint32_t(36 + 2 * v.size())); std::fwrite("WAVEfmt ", 1, 8, wf);
		u32(16); u16(1); u16(1); u32(kWavRate); u32(kWavRate * 2); u16(2); u16(16);
		std::fwrite("data", 1, 4, wf); u32(uint32_t(2 * v.size()));
		std::fwrite(v.data(), 2, v.size(), wf);
		std::fclose(wf);
	};
	if (wavPath) writeWav(wavPath, wavAy);
	if (wavCppPath) writeWav(wavCppPath, wavCpp);
	if (ppm) {   // the screen shown (a two screens' build's pn_7ffd bit 3: B), else A
		const uint16_t at = symbol(dir, "pn_7ffd");
		writeScreen(ram, at && (readZ80(comp, at) & 8) ? 7 : 5, ppm);
	}
	return errors ? 1 : 0;
}
