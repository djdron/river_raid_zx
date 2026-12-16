#!/usr/bin/env python3
"""The cartridge onto the Pentagon's disk: River_Raid.rom (its first 8192 bytes) as the file
RIVERRAI.D (CODE 40960,8192), which the program looks for on drive A or B (load_rom.asm),
added to a TR-DOS disk image: a TRD (the disk's every sector) or an SCL (by the name's end);
when the image is not there yet, a disk with it alone (to put in drive B, or to copy from).
A disk with RIVERRAI.D on it already is left as it is.

usage: rom2trd.py <River_Raid.rom> <disk.trd | disk.scl> [out.trd | out.scl]
       (no out: the image itself changed; out of the same kind as the image)
"""
import os
import struct
import sys

SECTOR = 256
NAME, TYPE, START = b"RIVERRAI", b"D", 0xA000
# TR-DOS's disk kinds (the disk's sector 8, $E3): cylinders, sides
KINDS = {0x16: (80, 2), 0x17: (40, 2), 0x18: (80, 1), 0x19: (40, 1)}


def is_scl(path):
    return path.lower().endswith(".scl")


def ours(entry):
    return entry[0:8] == NAME and entry[8:9] == TYPE


def blank_trd():
    disk = bytearray(160 * 16 * SECTOR)
    info = 8 * SECTOR
    disk[info + 0xE1], disk[info + 0xE2] = 0, 1   # the first free sector: track 1, sector 0
    disk[info + 0xE3] = 0x16
    struct.pack_into("<H", disk, info + 0xE5, 160 * 16 - 16)
    disk[info + 0xE7] = 0x10
    disk[info + 0xEA:info + 0xF3] = b" " * 9
    disk[info + 0xF5:info + 0xFD] = b"RIVERRAI"
    return disk


def add_trd(disk, rom):
    disk = bytearray(disk)
    info = 8 * SECTOR
    if len(disk) < 9 * SECTOR or disk[info + 0xE7] != 0x10:
        sys.exit("not a TR-DOS disk image (its sector 8's $E7 not $10)")
    count = disk[info + 0xE4]
    for i in range(count):
        if ours(disk[i * 16:i * 16 + 16]):
            return None
    if count >= 128:
        sys.exit("the catalog is full (128 files)")
    sectors = len(rom) // SECTOR
    free = struct.unpack_from("<H", disk, info + 0xE5)[0]
    if free < sectors:
        sys.exit(f"{free} sectors free, {sectors} needed")
    sec, trk = disk[info + 0xE1], disk[info + 0xE2]
    pos = trk * 16 + sec
    cyl, sides = KINDS.get(disk[info + 0xE3], (80, 2))
    need = (pos + sectors) * SECTOR
    if need > cyl * sides * 16 * SECTOR:
        sys.exit("past the disk's end")
    if len(disk) < need:   # (an image cut short after its last file)
        disk += bytes(need - len(disk))
    disk[count * 16:count * 16 + 16] = NAME + TYPE + struct.pack("<HHB", START, len(rom), sectors) + bytes([sec, trk])
    disk[pos * SECTOR:pos * SECTOR + len(rom)] = rom
    pos += sectors
    disk[info + 0xE1], disk[info + 0xE2] = pos % 16, pos // 16
    disk[info + 0xE4] = count + 1
    struct.pack_into("<H", disk, info + 0xE5, free - sectors)
    return disk


def add_scl(scl, rom):
    if scl[:8] != b"SINCLAIR" or len(scl) < 13:
        sys.exit("not an SCL (no SINCLAIR at its start)")
    count = scl[8]
    entries = [scl[9 + i * 14:23 + i * 14] for i in range(count)]
    if any(ours(e) for e in entries):
        return None
    if count >= 128:
        sys.exit("the catalog is full (128 files)")
    data = scl[9 + count * 14:-4]
    entry = NAME + TYPE + struct.pack("<HHB", START, len(rom), len(rom) // SECTOR)
    out = bytearray(b"SINCLAIR") + bytes([count + 1]) + b"".join(entries) + entry + data + rom
    out += struct.pack("<I", sum(out) & 0xFFFFFFFF)
    return out


def main():
    if len(sys.argv) < 3:
        sys.exit(__doc__)
    rom_path, disk_path = sys.argv[1], sys.argv[2]
    out_path = sys.argv[3] if len(sys.argv) > 3 else disk_path
    if is_scl(disk_path) != is_scl(out_path):
        sys.exit("the image and out: both TRD or both SCL")
    rom = open(rom_path, "rb").read()
    if len(rom) < 0x2000:
        sys.exit(f"{rom_path}: {len(rom)} bytes, not 8192")
    rom = rom[:0x2000]
    there = os.path.exists(disk_path)
    if is_scl(disk_path):
        out = add_scl(open(disk_path, "rb").read() if there else b"SINCLAIR\x00\x00\x00\x00\x00", rom)
    else:
        out = add_trd(open(disk_path, "rb").read() if there else blank_trd(), rom)
    if out is None:
        sys.exit(f"{disk_path}: RIVERRAI.D is on it already")
    open(out_path, "wb").write(out)
    print(f"{out_path}: {'RIVERRAI.D added' if there else 'RIVERRAI.D alone'}")


if __name__ == "__main__":
    main()
