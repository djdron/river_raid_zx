#!/usr/bin/env python3
"""A TR-DOS disk with the Pentagon port: a TRD (the disk's every sector: 80 cylinders, 2 sides,
16 sectors of 256 bytes) or, when the name ends in .scl, an SCL (only the files: "SINCLAIR",
their count, their catalog entries without the sector and track, their sectors, then the sum
of all the bytes before, 4 bytes).

usage: mktrd.py <build dir> [<turbo build dir>] <out.trd | out.scl> [River_Raid.rom]

Its files: RIVERRAI.B (BASIC: loads the one below and starts it: RUN "RIVERRAI" in TR-DOS;
no boot: an emulator puts its own there, Xpeccy+'s a menu), RIVERRAI.C (build/pn_packed.bin
at build/game.sym's unpack: the program and the game packed, unpack.asm); with a turbo
build also RIVERRAS.C (pndetect.py's speed test) and RIVERRAT.C (the turbo build's), BASIC
loading the test first, then RIVERRAT at 7 MHz or more, else RIVERRAI;
with a ROM also RIVERRAI.D (8192 bytes), which the program looks for (load_rom.asm). A disk
with the ROM is yours only: keep it to yourself.
"""
import os
import struct
import sys

from pndetect import DETECT, DETECT_AT, TURBO_COUNT

SECTOR = 256
TRACKS = 160  # logical: cylinders x sides


def basic_number(n):
    """A number as BASIC keeps it after its digits: 0x0E and the 5-byte small integer."""
    return b"\x0e\x00\x00" + struct.pack("<H", n) + b"\x00"


def basic_line(num, body):
    body += b"\x0d"
    return struct.pack(">H", num) + struct.pack("<H", len(body)) + body


def trdos_load(name):
    """RANDOMIZE USR 15619: REM: LOAD "name" CODE (TR-DOS's command: the rest of the line)."""
    RANDOMIZE, USR, REM, LOAD, CODE = 0xF9, 0xC0, 0xEA, 0xEF, 0xAF
    return (bytes([RANDOMIZE, USR]) + b"15619" + basic_number(15619) + b":" + bytes([REM])
            + b":" + bytes([LOAD]) + b'"' + name + b'"' + bytes([CODE]))


def boot_program(start, turbo_start=None):
    CLEAR, RANDOMIZE, USR, IF, THEN, GOTO = 0xFD, 0xF9, 0xC0, 0xFA, 0xCB, 0xEC
    prog = basic_line(10, bytes([CLEAR]) + b"24575" + basic_number(24575))
    if turbo_start is not None:   # the speed test: 7 MHz or more the turbo build
        prog += basic_line(12, trdos_load(b"RIVERRAS"))
        prog += basic_line(14, bytes([IF, USR]) + str(DETECT_AT).encode() + basic_number(DETECT_AT) + b"<"
                           + str(TURBO_COUNT).encode() + basic_number(TURBO_COUNT) + bytes([THEN, GOTO])
                           + b"20" + basic_number(20))
        prog += basic_line(16, trdos_load(b"RIVERRAT"))
        prog += basic_line(18, bytes([RANDOMIZE, USR]) + str(turbo_start).encode() + basic_number(turbo_start))
    prog += basic_line(20, trdos_load(b"RIVERRAI"))
    prog += basic_line(30, bytes([RANDOMIZE, USR]) + str(start).encode() + basic_number(start))
    return prog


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
    files = []
    unpack = symbol(build, "unpack")
    turbo_unpack = symbol(turbo, "unpack") if turbo else None
    prog = boot_program(unpack, turbo_unpack)
    files.append((b"RIVERRAI", b"B", len(prog), len(prog), prog + b"\x80\xaa" + struct.pack("<H", 10)))
    packed = open(f"{build}/pn_packed.bin", "rb").read()
    files.append((b"RIVERRAI", b"C", unpack, len(packed), packed))
    if turbo:
        files.append((b"RIVERRAS", b"C", DETECT_AT, len(DETECT), DETECT))
        packed = open(f"{turbo}/pn_packed.bin", "rb").read()
        files.append((b"RIVERRAT", b"C", turbo_unpack, len(packed), packed))
    if args:
        rom = open(args[0], "rb").read()[:0x2000]
        files.append((b"RIVERRAI", b"D", 0xA000, len(rom), rom))

    if out.lower().endswith(".scl"):
        scl = bytearray(b"SINCLAIR") + bytes([len(files)])
        for name, typ, start, length, data in files:
            scl += name + typ + struct.pack("<HHB", start, length, (len(data) + SECTOR - 1) // SECTOR)
        for name, typ, start, length, data in files:
            scl += data + bytes(-len(data) % SECTOR)
        scl += struct.pack("<I", sum(scl) & 0xFFFFFFFF)
        open(out, "wb").write(scl)
        return

    disk = bytearray(TRACKS * 16 * SECTOR)
    pos = 16  # the first free sector (logical): track 1, sector 0
    for i, (name, typ, start, length, data) in enumerate(files):
        sectors = (len(data) + SECTOR - 1) // SECTOR
        entry = name + typ + struct.pack("<HHB", start, length, sectors) + bytes([pos % 16, pos // 16])
        disk[i * 16:(i + 1) * 16] = entry
        disk[pos * SECTOR:pos * SECTOR + len(data)] = data
        pos += sectors
    info = 8 * SECTOR  # the disk's sector: track 0, sector 8
    disk[info + 0xE1] = pos % 16
    disk[info + 0xE2] = pos // 16
    disk[info + 0xE3] = 0x16  # 80 cylinders, 2 sides
    disk[info + 0xE4] = len(files)
    struct.pack_into("<H", disk, info + 0xE5, TRACKS * 16 - pos)
    disk[info + 0xE7] = 0x10  # TR-DOS
    disk[info + 0xEA:info + 0xF3] = b" " * 9
    disk[info + 0xF5:info + 0xFD] = b"RIVERRAI"
    open(out, "wb").write(disk)


if __name__ == "__main__":
    main()
