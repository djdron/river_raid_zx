#!/usr/bin/env python3
"""A tape (.tap) with the ZX Spectrum 128K's build (-DTAPE): each block its length (2 bytes),
its flag (0 a header, $FF data), its bytes, their XOR with the flag.

usage: mktap.py <build dir> [<turbo build dir>] <out.tap> [River_Raid.rom]

Its files: "RiverRaid" (BASIC, LINE 10: CLEAR 24575: BORDER 0: POKE 23624,0: PAPER 0: INK 0:
CLS: LOAD "" CODE: RANDOMIZE USR unpack: all black while the program loads, its "Bytes:" too),
"RiverRaid" (CODE: the build dir's pn_packed.bin at game.sym's unpack: the program and the
game packed, unpack.asm); with a ROM also "River_Raid" (CODE 40960,8192), which the program
loads itself (load_tap.asm: the next block 8192 bytes long, with a header or without). With a
turbo build (its -DTAPE too) also "Speed" (pndetect.py's test) before the program and the turbo
build's after it: BASIC runs the test, then at 7 MHz or more (the turbo on: an emulator's fast
loading, or a board that loads with it) loads the 128K's over and the turbo build's, else the
128K's alone (the cartridge's loading passes the turbo build's block over). A tape
with the ROM is yours only: keep it to yourself. To put the ROM on the tape without this, add
a CODE file of it (any name) after the others with a tape tool.
"""
import os
import struct
import sys

from pndetect import DETECT, DETECT_AT, TURBO_COUNT


def basic_number(n):
    """A number as BASIC keeps it after its digits: 0x0E and the 5-byte small integer."""
    return b"\x0e\x00\x00" + struct.pack("<H", n) + b"\x00"


def basic_line(num, body):
    body += b"\x0d"
    return struct.pack(">H", num) + struct.pack("<H", len(body)) + body


def loader(start, turbo_start=None):
    CLEAR, RANDOMIZE, USR, LOAD, CODE = 0xFD, 0xF9, 0xC0, 0xEF, 0xAF
    BORDER, POKE, PAPER, INK, CLS, IF, THEN = 0xE7, 0xF4, 0xDA, 0xD9, 0xFB, 0xFA, 0xCB
    zero = b"0" + basic_number(0)
    load = bytes([LOAD]) + b'""' + bytes([CODE]) + b":"
    usr = lambda n: bytes([RANDOMIZE, USR]) + str(n).encode() + basic_number(n)
    line = (bytes([CLEAR]) + b"24575" + basic_number(24575) + b":"
            + bytes([BORDER]) + zero + b":"
            + bytes([POKE]) + b"23624" + basic_number(23624) + b"," + zero + b":"
            + bytes([PAPER]) + zero + b":" + bytes([INK]) + zero + b":" + bytes([CLS]) + b":")
    if turbo_start is None:
        return basic_line(10, line + load + usr(start))
    line += load + bytes([IF, USR]) + str(DETECT_AT).encode() + basic_number(DETECT_AT) + b"<" \
        + str(TURBO_COUNT).encode() + basic_number(TURBO_COUNT) + bytes([THEN]) + load + usr(start)
    return basic_line(10, line) + basic_line(20, load + load + usr(turbo_start))


def block(flag, data):
    x = flag
    for b in data:
        x ^= b
    return struct.pack("<H", len(data) + 2) + bytes([flag]) + data + bytes([x])


def header(kind, name, length, p1, p2):
    return block(0, bytes([kind]) + name.ljust(10)[:10].encode() + struct.pack("<HHH", length, p1, p2))


def symbol(build, name):
    for line in open(f"{build}/game.sym"):
        if line.startswith(name + ":"):
            return int(line.split("0x")[1], 16)
    sys.exit(f"no {name} in {build}/game.sym")


def main():
    if len(sys.argv) < 3:
        sys.exit(__doc__)
    args = sys.argv[1:]
    build = args.pop(0)
    turbo = args.pop(0) if len(args) > 1 and os.path.isdir(args[0]) else None
    out = args.pop(0)
    unpack = symbol(build, "unpack")
    turbo_unpack = symbol(turbo, "unpack") if turbo else None
    prog = loader(unpack, turbo_unpack)
    tap = header(0, "RiverRaid", len(prog), 10, len(prog)) + block(0xFF, prog)
    if turbo:
        tap += header(3, "Speed", len(DETECT), DETECT_AT, 32768) + block(0xFF, DETECT)
    packed = open(f"{build}/pn_packed.bin", "rb").read()
    tap += header(3, "RiverRaid", len(packed), unpack, 32768) + block(0xFF, packed)
    if turbo:
        packed = open(f"{turbo}/pn_packed.bin", "rb").read()
        tap += header(3, "RiverRaidT", len(packed), turbo_unpack, 32768) + block(0xFF, packed)
    if args:
        rom = open(args[0], "rb").read()[:0x2000]
        tap += header(3, "River_Raid", len(rom), 0xA000, 32768) + block(0xFF, rom)
    open(out, "wb").write(tap)


if __name__ == "__main__":
    main()
