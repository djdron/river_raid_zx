#!/usr/bin/env python3
"""The cartridge onto the 128K's tape: River_Raid.rom (its first 8192 bytes) as a CODE file
"River_Raid" (40960,8192), added at the end of the tape (river_raid_128.tap: the program loads
it from there itself, load_tap.asm), or, when the tape is not there yet, a tape of it alone
(to be played after the game's). A tape with the ROM on it already is left as it is.

usage: rom2tap.py <River_Raid.rom> <tape.tap> [out.tap]
       (no out.tap: the tape itself changed)
"""
import os
import struct
import sys

NAME = "River_Raid"


def block(flag, data):
    x = flag
    for b in data:
        x ^= b
    return struct.pack("<H", len(data) + 2) + bytes([flag]) + data + bytes([x])


def blocks(tap):
    """The tape's blocks: their flag and bytes (no checksum)."""
    pos = 0
    while pos + 2 <= len(tap):
        n = struct.unpack_from("<H", tap, pos)[0]
        if n < 2 or pos + 2 + n > len(tap):
            sys.exit(f"not a .tap: a block at {pos} {n} bytes long")
        yield tap[pos + 2], tap[pos + 3:pos + 1 + n]
        pos += 2 + n


def main():
    if len(sys.argv) < 3:
        sys.exit(__doc__)
    rom_path, tap_path = sys.argv[1], sys.argv[2]
    out_path = sys.argv[3] if len(sys.argv) > 3 else tap_path
    rom = open(rom_path, "rb").read()
    if len(rom) < 0x2000:
        sys.exit(f"{rom_path}: {len(rom)} bytes, not 8192")
    rom = rom[:0x2000]
    tap = open(tap_path, "rb").read() if os.path.exists(tap_path) else b""
    for flag, data in blocks(tap):
        if flag == 0 and len(data) == 17 and data[0] == 3 and data[1:11].rstrip(b" ") == NAME.encode():
            sys.exit(f"{tap_path}: the cartridge is on it already")
    header = bytes([3]) + NAME.ljust(10).encode() + struct.pack("<HHH", len(rom), 0xA000, 32768)
    open(out_path, "wb").write(tap + block(0, header) + block(0xFF, rom))
    print(f"{out_path}: {'the cartridge added' if tap else 'the cartridge alone'}")


if __name__ == "__main__":
    main()
